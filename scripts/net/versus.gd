## 1v1 em rede (protótipo 0.9). Dez rodadas: nas 5 primeiras o anfitrião defende e o convidado ataca; nas 5 últimas trocam.
## Quem defende roda a partida no próprio computador (sem atraso para quem constrói). Quem ataca vê a vila ao vivo por
## "fotos" enviadas 10 vezes por segundo, compra monstros com ouro durante o dia e escolhe onde cada um nasce.
## Placar da rodada: quem defende ganha a parte da vila que ficou de pé (x1000; zero se o Centro cair);
## quem ataca ganha a parte destruída (x1000) e +300 se derrubar o Centro. Vence a maior soma das 10 rodadas.
extends Node

signal changed

const PORT := 7777
const RELAY_URL := "wss://last-ember-ponte.onrender.com" ## ponte grátis no Render (repositório Matheussmaced/last-ember-ponte)
const RING := [14.0, 40.0] ## onde o atacante pode pôr monstros (distância ao Centro, em casas)

var rounds_per_half := 5
var day_len := 90.0 ## teto do dia: se os dois confirmarem antes, anoitece na hora
var night_max := 150.0

var main: Node
var active := false ## partida 1v1 em andamento
var is_host := false
var role := "" ## "defend" ou "attack"
var half := 0
var round_i := 1
var scores := [0, 0] ## [anfitrião, convidado]
var history: Array = []
var status := "Desconectado"
var last_ip := ""
var seeds := [0, 0]
var phase := "day" ## day, night, result, end
var clock := 0.0
var result_left := 0.0
var last_result := {}
var finished := false
var connected := false
var online := false ## partida pela ponte (código de sala) em vez de IP
var room_code := ""
var relay_url := RELAY_URL

# atacante
var gold := 0
var orders: Array = [] ## [id, x, y]
var ghosts: Array = []
var pick := ""
var pack := 1
var mirror_b := {}
var mirror_e := {}
var mirror_u := {}
var targets := {}
var ring: Node2D

# defensor
var night_orders: Array = []
var ready_me := false ## eu já confirmei que pode anoitecer
var ready_rival := false
var night_start_integ := 1.0
var shot_events: Array = []
var snap_t := 0.0
var bsnap_t := 0.0

var saved_path := ""
var hud: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(func(): _on_peer_gone(1))
	Events.night_ended.connect(_on_night_ended)
	changed.connect(func():
		if main and main.ui and main.ui.window_name == "versus":
			main.ui.open.call_deferred("versus"))
	_auto.call_deferred()

# ---------------------------------------------------------------- teste automático
# --vs-host | --vs-join=IP, --vs-fast (dia 8 s, noite até 40 s), --vs-rounds=N, --vs-bot (atacante compra sozinho)
var bot := false
var bot_t := 0.0
var bot_angle := randf() * TAU ## o robô atacante concentra a horda num lado, como um jogador faria
var bot_level := 1 ## 0 fácil, 1 normal, 2 difícil

func _notification(what: int) -> void:
	if (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE) and bot_pid > 0:
		OS.kill(bot_pid)
		bot_pid = 0
var bot_child := false ## esta cópia é o robô
var bot_pid := 0 ## processo do robô (no jogador)
var vs_bot := false ## partida contra o robô
const BOT_NAMES := ["Fácil", "Normal", "Difícil"]

## Partida contra o robô: abre uma sala só na própria máquina e liga uma cópia invisível do jogo como rival.
func play_bot(level: int) -> String:
	leave_net()
	var p := ENetMultiplayerPeer.new()
	p.set_bind_ip("127.0.0.1")
	var port := 0
	for tryp in [7781, 7782, 7783, 7784]:
		if p.create_server(tryp, 1) == OK:
			port = tryp
			break
		p = ENetMultiplayerPeer.new()
		p.set_bind_ip("127.0.0.1")
	if port == 0:
		return "Não deu para abrir a partida local."
	multiplayer.multiplayer_peer = p
	is_host = true
	vs_bot = true
	bot_level = level
	var args := PackedStringArray()
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--headless", "--", "--vs-join-bot=%d" % port, "--vs-level=%d" % level])
	bot_pid = OS.create_process(OS.get_executable_path(), args)
	if bot_pid <= 0:
		leave_net()
		return "Não deu para iniciar o robô."
	status = "Preparando o robô (%s)..." % BOT_NAMES[level]
	changed.emit()
	return ""

func _auto() -> void:
	var args := OS.get_cmdline_user_args()
	bot = args.has("--vs-bot")
	for a in args:
		if a.begins_with("--vs-level="):
			bot_level = clampi(int(a.get_slice("=", 1)), 0, 2)
		if a.begins_with("--vs-join-bot="): # cópia invisível que joga como robô contra o jogador
			bot = true
			bot_child = true
			var p := ENetMultiplayerPeer.new()
			p.create_client("127.0.0.1", int(a.get_slice("=", 1)))
			multiplayer.multiplayer_peer = p
			is_host = false
			get_tree().create_timer(30.0).timeout.connect(func(): if not connected: get_tree().quit())
	if args.has("--vs-fast"):
		day_len = 8.0
		night_max = 40.0
	for a in args:
		if a.begins_with("--vs-rounds="):
			rounds_per_half = int(a.get_slice("=", 1))
		if a.begins_with("--vs-day="):
			day_len = float(a.get_slice("=", 1))
	for a in args:
		if a.begins_with("--vs-shot="): # --vs-shot=pasta:seg1,seg2 (fotos da tela para conferência)
			var spec := a.get_slice("=", 1)
			var dir := spec.rsplit(":", true, 1)[0]
			for s in spec.rsplit(":", true, 1)[1].split(","):
				get_tree().create_timer(float(s), true).timeout.connect(func():
					get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, "host" if is_host else "guest", s]))
		if a == "--vs-select": # seleciona a primeira torre, para as fotos
			get_tree().create_timer(9.0, true).timeout.connect(func():
				if main.world == null: return
				for b in main.world.buildings.list:
					if b.data.is_tower():
						main.world.selected = b
						Events.selection_changed.emit()
						break)
		if a.begins_with("--vs-open="): # --vs-open=janela:seg (abre uma janela, para as fotos)
			var spec2 := a.get_slice("=", 1)
			get_tree().create_timer(float(spec2.get_slice(":", 1)), true).timeout.connect(func(): main.ui.open(spec2.get_slice(":", 0)))
	await get_tree().create_timer(1.0).timeout
	# pela ponte: --vs-host-online / --vs-join-online=CÓDIGO; --vs-codefile=arquivo passa o código entre os dois testes
	var codefile := ""
	for a in args:
		if a.begins_with("--vs-relay="):
			relay_url = a.get_slice("=", 1)
		elif a.begins_with("--vs-codefile="):
			codefile = a.get_slice("=", 1)
	if args.has("--vs-lobby") and main: # espera a abertura terminar
		get_tree().create_timer(9.0).timeout.connect(func(): main.ui.open("versus"))
	for a in args:
		if a.begins_with("--vs-play-bot="): # teste: partida contra o robô
			bot_level = int(a.get_slice("=", 1))
			print("VS robo: ", play_bot(bot_level))
		if a == "--vs-host-online":
			if codefile != "":
				changed.connect(func():
					if room_code != "" and not FileAccess.file_exists(codefile):
						FileAccess.open(codefile, FileAccess.WRITE).store_string(room_code))
			print("VS host online: ", host_online())
		elif a == "--vs-join-online":
			while not FileAccess.file_exists(codefile):
				await get_tree().create_timer(0.5).timeout
			await get_tree().create_timer(0.3).timeout
			print("VS join online: ", join_online(FileAccess.get_file_as_string(codefile).strip_edges()))
		elif a.begins_with("--vs-join-online="):
			print("VS join online: ", join_online(a.get_slice("=", 1)))
	for a in args:
		if a == "--vs-host":
			print("VS host: ", host())
		elif a.begins_with("--vs-join="):
			print("VS join: ", join(a.get_slice("=", 1)))

## Robô de quem ataca. Fácil: gasta parte dos pontos e espalha a horda. Normal: gasta tudo e concentra num lado.
## Difícil: prefere os mais fortes, concentra bem e funde pares.
func _bot_tick(w: World, delta: float) -> void:
	bot_t -= delta
	if bot_t > 0.0 or phase != "day":
		return
	bot_t = 0.3
	var budget: int = points(round_i)
	var spent: int = budget - gold
	var list := shop(mini(round_i, rounds_per_half)).filter(func(d): return buy_error(d.id) == "")
	var done := list.is_empty() or (bot_level == 0 and spent >= int(budget * 0.7))
	if done:
		if not ready_me:
			if bot_level == 2:
				for k in 3:
					if not ghosts.is_empty():
						fuse_near(ghosts[randi() % ghosts.size()].grid_pos)
			press_ready()
		return
	if bot_level == 2:
		list.sort_custom(func(a, b): return cost_of(a.id) > cost_of(b.id))
		pick = list[randi() % mini(2, list.size())].id
	else:
		pick = list[randi() % list.size()].id
	pack = 1
	var spread: float = [PI, 0.6, 0.25][bot_level]
	var c: Vector2 = w.villages.capital().center()
	for i in 20:
		var cell := Vector2i((c + Vector2.from_angle(bot_angle + randf_range(-spread, spread)) * randf_range(RING[0] + 1.0, RING[0] + 5.0)).floor())
		if spot_error(cell) == "":
			place(cell)
			return

## Robô de quem defende. Fácil: 1 torre de arqueiro por dia, sem melhorias. Normal: usa as cotas com torres sorteadas.
## Difícil: reergue ruínas, prefere as torres mais novas, cerca as torres com muros e melhora tudo.
func _defend_bot(w: World, delta: float) -> void:
	bot_t -= delta
	if bot_t > 0.0:
		return
	bot_t = 0.5
	var c := Vector2i(w.villages.capital().center())
	if bot_level == 2:
		for b in w.buildings.list:
			if b.ruined and repair_lock(b) == "" and w.buildings.try_repair(b) == "":
				return
	var towers_today: int = 1 if bot_level == 0 else QUOTA.tower
	if quota_left("tower") > QUOTA.tower - towers_today:
		var open: Array = TOWER_UNLOCK.keys().filter(func(k): return int(TOWER_UNLOCK[k]) <= round_i)
		var kind: String = "archer_tower"
		if bot_level == 1:
			kind = open[randi() % open.size()]
		elif bot_level == 2:
			open.sort_custom(func(a, b): return int(TOWER_UNLOCK[a]) > int(TOWER_UNLOCK[b]))
			kind = open[randi() % mini(2, open.size())]
		for i in 30:
			var cell := c + Vector2i((Vector2.from_angle(randf() * TAU) * randf_range(4.0, 8.0)).round())
			if w.buildings.try_build(kind, cell) == "":
				return
	if bot_level == 2 and quota_left("wall") > 0:
		for i in 30:
			var cell := c + Vector2i((Vector2.from_angle(randf() * TAU) * randf_range(9.0, 10.5)).round())
			if w.buildings.try_build("wall", cell) == "":
				return
	if bot_level > 0 and quota_left("upgrade") > 0:
		for b in w.buildings.list:
			if b.data.is_tower() and w.buildings.try_upgrade(b) == "":
				return
	press_ready()

# ---------------------------------------------------------------- conexão

static func local_ips() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	# placas virtuais (Hyper-V/WSL/Docker usam 172.16-31.x) só confundem: some com elas se houver um IP de rede real
	var real := PackedStringArray()
	for a in out:
		var b := int(a.get_slice(".", 1))
		if not (a.begins_with("172.") and b >= 16 and b <= 31):
			real.append(a)
	if not real.is_empty():
		return real
	return out

func host() -> String:
	leave_net()
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, 1) != OK:
		return "Não deu para abrir a porta %d (outro jogo já está hospedando?)" % PORT
	multiplayer.multiplayer_peer = p
	is_host = true
	var ips := local_ips()
	status = "Esperando o rival entrar pela rede local. Seu IP: %s" % (", ".join(ips) if not ips.is_empty() else "(sem rede)")
	changed.emit()
	return ""

func join(ip: String) -> String:
	leave_net()
	ip = ip.strip_edges()
	if ip == "":
		return "Digite o IP de quem está hospedando."
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, PORT) != OK:
		return "IP inválido."
	multiplayer.multiplayer_peer = p
	is_host = false
	status = "Conectando a %s..." % ip
	changed.emit()
	return ""

func host_online() -> String:
	leave_net()
	var p := RelayPeer.new()
	p.room_ready.connect(func(c: String):
		room_code = c
		status = "Sala criada! Passe este código para o seu amigo: %s" % c
		print("VS sala ", c)
		changed.emit())
	p.failed.connect(_on_relay_failed)
	if p.open(relay_url, true) != OK:
		return "Não foi possível abrir a conexão."
	multiplayer.multiplayer_peer = p
	is_host = true
	online = true
	lobby = "room"
	status = "Criando a sala..."
	changed.emit()
	return ""

## Partida rápida: entra na fila da ponte; o primeiro que chegar vira o rival.
const QUEUE_WAIT := 40.0
var searching := false
var search_t := -1.0 ## segundos na fila (-1 = ainda falando com o servidor)
var queue_ask := false ## ninguém apareceu: perguntar se quer o robô
var queue_online := 0
var connect_t := 0.0 ## tempo esperando o servidor responder à fila

func queue_online_match() -> String:
	leave_net()
	lobby = ""
	var p := RelayPeer.new()
	p.queued.connect(func(n: int):
		queue_online = n
		search_t = 0.0
		status = "Procurando um rival..."
		changed.emit())
	p.matched.connect(func(h: bool):
		is_host = h
		searching = false
		queue_ask = false
		status = "Rival encontrado! Começando...")
	p.failed.connect(_on_relay_failed)
	if p.open(relay_url, false, "", true) != OK:
		return "Não foi possível abrir a conexão."
	multiplayer.multiplayer_peer = p
	is_host = false
	online = true
	searching = true
	search_t = -1.0
	connect_t = 0.0
	queue_ask = false
	status = "Conectando ao servidor..."
	changed.emit()
	return ""

## Continua na fila depois da pergunta do robô.
func keep_searching() -> void:
	queue_ask = false
	connect_t = 0.0
	search_t = 0.0
	changed.emit()

func join_online(c: String) -> String:
	leave_net()
	c = c.strip_edges()
	if c.length() != 4 or not c.is_valid_int():
		return "O código da sala tem 4 números."
	var p := RelayPeer.new()
	p.failed.connect(_on_relay_failed)
	if p.open(relay_url, false, c) != OK:
		return "Não foi possível abrir a conexão."
	multiplayer.multiplayer_peer = p
	is_host = false
	online = true
	room_code = c
	lobby = "room"
	status = "Entrando na sala %s..." % c
	changed.emit()
	return ""

func _on_relay_failed(msg: String) -> void:
	if active and not finished:
		return # a queda no meio da partida é tratada em _on_peer_gone
	leave_net()
	status = msg
	changed.emit()
	if main:
		main.ui.toast(msg)

func leave_net() -> void:
	if bot_pid > 0:
		OS.kill(bot_pid)
		bot_pid = 0
	vs_bot = false
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	connected = false
	online = false
	searching = false
	queue_ask = false
	room_code = ""
	status = "Desconectado"

func _on_peer_connected(_id: int) -> void:
	connected = true
	if is_host:
		if lobby == "room":
			status = "Seu amigo entrou na sala!"
			_lobby_map.rpc(map_pick)
			changed.emit()
			if main: Sound.play("holy")
			return
		start_match()

func _on_connected() -> void:
	connected = true
	status = "Conectado! Esperando o anfitrião começar..."
	changed.emit()

func _on_failed() -> void:
	if online:
		return # a ponte avisa o motivo por _on_relay_failed
	leave_net()
	status = "Não foi possível conectar. Tente de novo em instantes."
	changed.emit()

func _on_peer_gone(_id: int) -> void:
	if bot_child: # o robô fecha junto com a partida do jogador
		get_tree().quit()
		return
	connected = false
	if active and not finished:
		leave()
		if main:
			main.ui.toast("O rival saiu da partida.")
	elif lobby == "room":
		leave_net()
		lobby = ""
		status = "Seu amigo saiu da sala."
		changed.emit()
		if main:
			main.ui.toast(status)
	else:
		status = "O rival desconectou."
		changed.emit()

# ---------------------------------------------------------------- lobby
## Antes da partida com amigo ou com o robô: escolher o mapa (o bioma do vale) ou sortear.
var lobby := "" ## "", "room" (sala com amigo) ou "bot"
var map_pick := -1 ## -1 = sorteado; senão o índice em MapGenerator.START_BIOMES

func open_bot_lobby() -> void:
	leave_net()
	lobby = "bot"
	status = ""
	changed.emit()

func close_lobby() -> void:
	leave_net()
	lobby = ""
	changed.emit()

func set_map(m: int) -> void:
	if online and not is_host:
		return # quem escolhe o mapa é o dono da sala
	map_pick = m
	if online and connected:
		_lobby_map.rpc(m)
	changed.emit()

@rpc("authority", "call_remote", "reliable")
func _lobby_map(m: int) -> void:
	map_pick = m
	changed.emit()

## O dono da sala (ou quem joga contra o robô) aperta Começar.
func lobby_start() -> String:
	if lobby == "bot":
		var keep := lobby
		var err := play_bot(bot_level)
		lobby = keep
		return err
	if lobby == "room" and is_host and connected:
		start_match()
		return ""
	return "Espere seu amigo entrar na sala."

## Sorteia as duas sementes no bioma escolhido (o mesmo bioma nas duas metades, para ser justo).
func start_match() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var b := map_pick if map_pick >= 0 else rng.randi() % MapGenerator.START_BIOMES.size()
	_begin_half.rpc(0, _seed_in(b, rng), _seed_in(b, rng))

func _seed_in(b: int, rng: RandomNumberGenerator) -> int:
	for k in 2000:
		var s := rng.randi_range(100, 999999)
		if MapGenerator.biome_of(s) == b:
			return s
	return rng.randi_range(100, 999999)

# ---------------------------------------------------------------- partida

func watching() -> bool:
	return active and role == "attack"

func defending() -> bool:
	return active and role == "defend"

## ---- regras do 1v1 (0.9.1) ----
## Quem ataca não tem ouro: cada rodada dá PONTOS DE HORDA (não acumulam) e cada tipo de monstro tem um limite.
## Ex.: rodada 2 = 21 pontos -> 9 esqueletos (1) + 4 aranhas (3), ou 12 esqueletos + 3 aranhas.
const TIERS := {
	1: {"cost": 1, "max": 16, "from": 1, "ids": ["goblin", "slime", "wolf", "bat", "skeleton", "zombie"]},
	2: {"cost": 3, "max": 5, "from": 2, "ids": ["dark_archer", "spider", "orc", "barbarian"]},
	3: {"cost": 6, "max": 2, "from": 4, "ids": ["dark_mage", "spectral", "golem", "demon"]},
	4: {"cost": 14, "max": 1, "from": 5, "ids": ["black_knight", "elder_golem", "lich"]},
}
const HORDE := [22, 27, 31, 35, 39] ## pontos por rodada (1 a 5): começo mais forte, fim mais contido
## Quem defende não depende de trabalhadores: obra e melhoria saem na hora, de graça, mas com limite por dia.
const QUOTA := {"tower": 2, "wall": 6, "upgrade": 2}
## Torres liberam por dia, no mesmo ritmo dos monstros de quem ataca.
const TOWER_UNLOCK := {"archer_tower": 1, "frost_tower": 2, "ballista_tower": 3, "mage_tower": 3, "cannon_tower": 4, "fire_tower": 5}
const UPGRADES := [0, 1, 2, 2, 3] ## melhorias por dia; o nível máximo de uma torre é o número do dia

var used := {"tower": 0, "wall": 0, "upgrade": 0}
var quota := QUOTA.duplicate()

static func tier_of(id: String) -> int:
	for t in TIERS:
		if id in TIERS[t].ids:
			return t
	return 0

static func points(r: int) -> int:
	return HORDE[clampi(r, 1, HORDE.size()) - 1]

static func cost_of(id: String) -> int:
	var t := tier_of(id)
	return TIERS[t].cost if t > 0 else 99

## Monstros disponíveis na rodada r, do mais fraco ao mais forte.
func shop(r: int) -> Array:
	var out: Array = []
	for t in TIERS:
		if r >= TIERS[t].from:
			for id in TIERS[t].ids:
				if Db.enemies.has(id):
					out.append(Db.enemies[id])
	return out

func count_of(id: String) -> int:
	var n := 0
	for o in orders:
		if o[0] == id:
			n += 1
	return n

## Por que não dá para pôr mais um desse monstro ("" = pode).
func buy_error(id: String) -> String:
	var t := tier_of(id)
	if t == 0 or round_i < TIERS[t].from:
		return "Ainda bloqueado"
	if count_of(id) >= tier_max(t):
		return "Limite: %d por rodada" % tier_max(t)
	if gold < TIERS[t].cost:
		return "Sem pontos de horda"
	return ""

## Força dos monstros na rodada (cresce devagar; o limite por tipo segura o resto).
func night_plan(ids: Array) -> Dictionary:
	var r := round_i
	return {"wave": r, "waves": 1, "pack": 8, "units": ids, "mods": [], "sides": ["Norte"],
		"hp_mult": 1.0 + 0.06 * (r - 1), "gear_mult": 1.0, "dmg_mult": 0.95 + 0.03 * (r - 1),
		"speed_mult": 1.0, "armor": 0.0, "reward_mult": 1.0}

## ---- confirmação para anoitecer: só vira a noite quando os dois aceitarem (ou o tempo do dia acabar) ----
func press_ready() -> void:
	if not active or phase != "day" or ready_me:
		return
	ready_me = true
	_ready_sync.rpc()
	changed.emit()
	_try_night()

@rpc("any_peer", "reliable")
func _ready_sync() -> void:
	ready_rival = true
	if main:
		main.ui.toast("O rival está pronto para a noite.")
	_try_night()

func _try_night() -> void:
	if defending() and ready_me and ready_rival and main.world and not main.world.is_night:
		main.world.start_night()

## Chamado pelo mundo de quem defende antes de anoitecer.
func may_start_night(w: World) -> bool:
	return w.time_left <= 0.0 or (ready_me and ready_rival)

## ---- cotas de quem defende ----
static func quota_kind(d: BuildingData) -> String:
	if d.is_tower():
		return "tower"
	if d.id in ["wall", "gate"]:
		return "wall"
	return ""

func quota_left(kind: String) -> int:
	return int(quota[kind]) - int(used[kind])

func reset_quota(r: int) -> void:
	used = {"tower": 0, "wall": 0, "upgrade": 0}
	quota = QUOTA.duplicate()
	quota.upgrade = UPGRADES[clampi(r, 1, UPGRADES.size()) - 1]

## Limite por tipo na rodada (os fortes: 1 na rodada 4, 2 na 5).
func tier_max(t: int) -> int:
	if t == 3 and round_i < 5:
		return 1
	return TIERS[t].max

## Trava de construção no 1v1 ("" = pode).
func build_lock(d: BuildingData) -> String:
	var k := quota_kind(d)
	if k == "":
		return "Fora do 1v1"
	if d.is_tower() and int(TOWER_UNLOCK.get(d.id, 1)) > round_i:
		return "Libera no dia %d" % int(TOWER_UNLOCK.get(d.id, 1))
	if quota_left(k) <= 0:
		return "Limite do dia"
	return ""

func repair_lock(b: Building) -> String:
	if not b.ruined:
		return "Já está intacta" if b.hp >= b.max_hp() - 0.5 else "Ela se conserta sozinha ao amanhecer"
	if main.world.is_night:
		return "Só de dia"
	var k := quota_kind(b.data)
	if k == "":
		return "Fora do 1v1"
	if quota_left(k) <= 0:
		return "Sem crédito de %s hoje" % ("torre" if k == "tower" else "muro")
	return ""

func upgrade_lock(b: Building) -> String:
	if b.data.id == "town_hall" or quota_kind(b.data) == "":
		return "Fora do 1v1"
	if b.level >= round_i:
		return "Hoje o máximo é o nível %d" % round_i
	if quota_left("upgrade") <= 0:
		return "Limite de melhorias do dia"
	return ""

func defender_index() -> int:
	return 0 if half == 0 else 1

func my_index() -> int:
	return 0 if is_host else 1

@rpc("authority", "call_local", "reliable")
func _begin_half(h: int, s0: int, s1: int) -> void:
	seeds = [s0, s1]
	half = h
	round_i = 1
	finished = false
	if h == 0:
		scores = [0, 0]
		history = []
	role = "defend" if is_host == (h == 0) else "attack"
	_start_world(seeds[h])

func _start_world(seed_value: int) -> void:
	lobby = ""
	if not active:
		saved_path = Game.saver.path
	active = true
	Game.saver.path = "user://versus_%s.json" % ("bot" if bot_child else ("host" if is_host else "guest"))
	main.ui.close(true)
	main.seed_text = str(seed_value)
	main.start_game(false)
	main.ui.close(true)
	var w: World = main.world
	mirror_b = {}
	mirror_e = {}
	mirror_u = {}
	targets = {}
	ghosts = []
	orders = []
	night_orders = []
	shot_events = []
	phase = "day"
	ready_me = false
	ready_rival = false
	w.time_left = day_len
	clock = day_len
	if role == "defend":
		reset_quota(1)
	else:
		gold = points(round_i)
		_setup_mirror(w)
	effects = {}
	_deal(true)
	if hud and is_instance_valid(hud):
		hud.queue_free()
	hud = VersusHud.new()
	main.ui.root.add_child(hud)
	main.ui.toast("1v1: você %s nas próximas %d rodadas!" % ["DEFENDE" if role == "defend" else "ATACA", rounds_per_half])

func _setup_mirror(w: World) -> void:
	w.speed = 0
	w.follow = false
	for u in w.units.list.duplicate():
		if u != w.units.hero:
			w.units.remove(u)
	for b in w.buildings.list:
		mirror_b[b.cell] = b
	for e in w.enemies.active.duplicate():
		w.enemies.release(e)
	w.waves.plan = night_plan([])
	if main.ui.hud:
		main.ui.hud.visible = false
		main.ui.hud.process_mode = Node.PROCESS_MODE_DISABLED
	w.exploration.reveal(Vector2(World.START_HALL), RING[1] + 8.0)
	ring = SpawnRing.new()
	w.add_child(ring)

func _process(delta: float) -> void:
	if searching and search_t < 0.0 and not queue_ask:
		connect_t += delta
		if connect_t > 75.0:
			queue_ask = true
			changed.emit()
	if searching and search_t >= 0.0 and not connected:
		var before := int(search_t)
		search_t += delta
		if search_t >= QUEUE_WAIT and not queue_ask:
			queue_ask = true
			changed.emit()
		elif int(search_t) != before and not queue_ask:
			changed.emit()
	if not active or main == null or main.world == null:
		return
	var w: World = main.world
	if phase == "result":
		result_left -= delta
		if result_left <= 0.0:
			phase = "night" if w.is_night else "day"
	if role == "defend":
		_defend_tick(w, delta)
	else:
		_watch_tick(w, delta)

func _defend_tick(w: World, delta: float) -> void:
	_effects_tick(delta)
	clock = w.time_left if not w.is_night else maxf(0.0, night_max - w.night_time)
	if phase != "result" and phase != "end":
		phase = "night" if w.is_night else "day"
	if w.is_night and w.night_time > night_max:
		Events.message.emit("O sol nasceu: os monstros fogem.")
		w.enemies.clear_raiders()
		w.end_night(true)
	if bot and phase == "day":
		_defend_bot(w, delta)
	if bot:
		_bot_cards(delta)
	snap_t -= delta
	if snap_t <= 0.0:
		snap_t = 0.1
		_snap_fast.rpc(_pack_fast(w))
	bsnap_t -= delta
	if bsnap_t <= 0.0:
		bsnap_t = 0.5
		_snap_build.rpc(_pack_build(w))

func _pack_fast(w: World) -> Array:
	var en: Array = []
	for e in w.enemies.active:
		if e.alive and e.camp < 0:
			en.append([e.get_instance_id(), e.data.id, e.grid_pos.x, e.grid_pos.y, e.hp / maxf(1.0, e.hp_max), e.facing, e.strike, e.elite, int(e.get_meta("rank", 1))])
	var un: Array = []
	for u in w.units.list:
		if u.alive:
			un.append([0 if u == w.units.hero else u.get_instance_id(), u.data.id, str(u.champ.get("class", "")), u.grid_pos.x, u.grid_pos.y, u.hp / maxf(1.0, u.max_hp()), u.visible, u.strike])
	var shots := shot_events
	shot_events = []
	var dmg := dmg_events
	dmg_events = []
	return [w.time_left, w.is_night, w.night_time, en, un, shots, dmg, effects]

func _pack_build(w: World) -> Array:
	var out: Array = []
	for b in w.buildings.list:
		out.append([b.cell.x, b.cell.y, b.data.id, b.level, b.hp / maxf(1.0, b.max_hp()), b.progress, 1 if b.ruined else 0])
	return out

## Chamado pelo combate do defensor: cada projétil vira um efeito na tela do atacante.
func on_shot(from: Vector2, to: Vector2, tex: String, duration: float, arc: float) -> void:
	if defending() and shot_events.size() < 60:
		shot_events.append([from.x, from.y, to.x, to.y, tex, duration, arc])

# ---------------------------------------------------------------- atacante: espelho

@rpc("any_peer", "unreliable_ordered")
func _snap_fast(d: Array) -> void:
	if not watching() or main.world == null:
		return
	var w: World = main.world
	var night: bool = d[1]
	if night and not w.is_night:
		_clear_ghosts(w)
	w.is_night = night
	w.time_left = d[0]
	w.night_time = d[2]
	w._update_light()
	clock = float(d[0]) if not night else maxf(0.0, night_max - float(d[2]))
	if phase != "result" and phase != "end":
		phase = "night" if night else "day"
	# monstros
	var seen := {}
	for r in d[3]:
		var k: int = r[0]
		seen[k] = true
		var e: Enemy = mirror_e.get(k)
		var at := Vector2(r[2], r[3])
		if e == null or not is_instance_valid(e) or not e.alive:
			e = w.enemies.spawn(r[1], at)
			if r[7]:
				e.make_elite()
			if r.size() > 8 and int(r[8]) > 1:
				_dress_ghost(e, int(r[8]))
			mirror_e[k] = e
		e.hp = float(r[4]) * e.hp_max
		e.facing = r[5]
		if float(r[6]) > e.strike + 0.05:
			e.strike = r[6]
		targets[e] = at
	for k in mirror_e.keys():
		if not seen.has(k):
			var e: Enemy = mirror_e[k]
			if is_instance_valid(e) and e.alive:
				w.fx.burst(e.position + Vector2(0, -14), Color("c03a3a"), 9)
				targets.erase(e)
				w.enemies.release(e)
			mirror_e.erase(k)
	# gente da vila e heróis
	seen = {}
	for r in d[4]:
		var k: int = r[0]
		seen[k] = true
		var u: Unit = w.units.hero if k == 0 else mirror_u.get(k)
		var at := Vector2(r[3], r[4])
		if u == null or not is_instance_valid(u):
			var cell := Vector2i(at)
			if str(r[2]) != "":
				u = w.champions.create(Champions.fresh(r[2]), cell, w.villages.capital())
			elif Db.units.has(r[1]):
				u = w.units.spawn(r[1], cell, w.villages.capital())
			else:
				continue
			mirror_u[k] = u
		u.hp = float(r[5]) * u.max_hp()
		u.set_meta("vs_on", r[6]) # a névoa decide se aparece
		if float(r[7]) > u.strike + 0.05:
			u.strike = r[7]
		targets[u] = at
	for k in mirror_u.keys():
		if not seen.has(k):
			var u: Unit = mirror_u[k]
			if is_instance_valid(u):
				targets.erase(u)
				w.units.remove(u)
			mirror_u.erase(k)
	for s in d[5]:
		w.combat.visual_arc(Vector2(s[0], s[1]), Vector2(s[2], s[3]), s[4], s[5], s[6])
	if d.size() > 7:
		_show_damage(w, d[6])
		effects = d[7]
	_fog(w)

@rpc("any_peer", "reliable")
func _snap_build(list: Array) -> void:
	if not watching() or main.world == null:
		return
	var w: World = main.world
	var seen := {}
	for r in list:
		var c := Vector2i(r[0], r[1])
		seen[c] = true
		var b: Building = mirror_b.get(c)
		if b == null or not is_instance_valid(b) or b.data.id != r[2]:
			if b and is_instance_valid(b):
				w.buildings.remove(b)
			if not Db.buildings.has(r[2]):
				continue
			b = w.buildings.add(Db.buildings[r[2]], c, r[3], r[5])
			mirror_b[c] = b
		if b.level != int(r[3]):
			b.level = r[3]
			b.refresh()
		b.progress = r[5]
		var was := b.ruined
		b.ruined = int(r[6]) == 1
		b.hp = float(r[4]) * b.max_hp()
		if was != b.ruined:
			b.refresh()
		b.queue_redraw()
	for c in mirror_b.keys():
		if not seen.has(c):
			var b: Building = mirror_b[c]
			if is_instance_valid(b):
				w.buildings.remove(b)
			mirror_b.erase(c)
	_fog(w) # na mesma hora: obra nova nunca aparece nem por um quadro

var fog_t := 0.0
const SIGHT := 6.5 ## até onde os monstros de quem ataca enxergam, em casas

## Névoa de guerra de quem ataca: de dia só o Centro aparece; de noite, só o que os monstros dele estão vendo.
func _fog(w: World) -> void:
	var eyes: Array = []
	if w.is_night:
		for e in mirror_e.values():
			if is_instance_valid(e) and e.alive:
				eyes.append(e.grid_pos)
	var seen := func(p: Vector2, pad: float) -> bool:
		for q in eyes:
			if q.distance_squared_to(p) < (SIGHT + pad) * (SIGHT + pad):
				return true
		return false
	for b in w.buildings.list:
		b.visible = b.data.id == "town_hall" or seen.call(b.center(), b.data.size * 0.5)
	for u in w.units.list:
		if u.alive:
			u.visible = bool(u.get_meta("vs_on", true)) and seen.call(u.grid_pos, 0.0)

func _watch_tick(w: World, delta: float) -> void:
	for node in targets.keys():
		if not is_instance_valid(node) or not node.visible and node is Enemy:
			targets.erase(node)
			continue
		var goal: Vector2 = targets[node]
		var before: Vector2 = node.grid_pos
		var now := goal if before.distance_to(goal) > 4.0 else before.lerp(goal, minf(1.0, delta * 9.0))
		node.grid_pos = now
		node.position = Iso.to_screen(now)
		node.moving = before.distance_to(now) > 0.004
		if node is Unit and node.moving:
			node.facing = (now - before).normalized()
		node.animate(delta)
	for g in ghosts:
		if is_instance_valid(g):
			g.animate(delta)
	w.combat.tick_shots(delta)
	fog_t -= delta
	if fog_t <= 0.0:
		fog_t = 0.2
		_fog(w)
	# as setas o próprio mundo já move; aqui entra o WASD (que no jogo normal anda com o herói)
	w.follow = false
	var pan := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if pan != Vector2.ZERO and main.ui.window == null:
		w.cam_pos += pan.normalized() * 640.0 * delta
	if bot:
		_bot_tick(w, delta)
		_bot_cards(delta)
	if ring:
		ring.visible = phase == "day" or (phase == "result" and not w.is_night)

## Por que não dá para pôr monstro nessa casa ("" = pode).
func spot_error(c: Vector2i) -> String:
	var w: World = main.world
	# construções escondidas não contam: senão o clique entregaria onde estão as torres
	if not MapGenerator.inside(c) or (w.is_solid(c) and not w.buildings.occupied.has(c)):
		return "Lugar bloqueado."
	var dist := Vector2(c).distance_to(w.villages.capital().center())
	if dist < RING[0]:
		return "Perto demais da vila: fique fora do anel interno."
	if dist > RING[1]:
		return "Longe demais: fique dentro do anel externo."
	return ""

func place(c: Vector2i) -> void:
	var w: World = main.world
	if phase != "day" or pick == "":
		return
	var err := spot_error(c)
	if err != "":
		main.ui.toast(err)
		Sound.play("click")
		return
	var taken := {}
	for i in pack:
		var why := buy_error(pick)
		if why != "":
			if i == 0:
				main.ui.toast(why)
			break
		var cell := w.free_near(c, taken)
		taken[cell] = true
		gold -= cost_of(pick)
		orders.append([pick, cell.x, cell.y])
		var g := w.enemies.spawn(pick, Vector2(cell) + Vector2(0.5, 0.5))
		g.camp = 100000
		g.sprite.self_modulate.a = 0.6
		ghosts.append(g)
	Sound.play("order")
	_set_orders.rpc(orders)

func remove_near(at: Vector2) -> void:
	if phase != "day":
		return
	var best := -1
	var bd := 1.6
	for i in ghosts.size():
		var dd: float = ghosts[i].grid_pos.distance_to(at)
		if dd < bd:
			bd = dd
			best = i
	if best < 0:
		return
	gold += cost_of(orders[best][0]) * int(pow(2, _rank(orders[best]) - 1)) # um fundido devolve os pontos de todos
	main.world.enemies.release(ghosts[best])
	ghosts.remove_at(best)
	orders.remove_at(best)
	Sound.play("click")
	_set_orders.rpc(orders)

func _clear_ghosts(w: World) -> void:
	for g in ghosts:
		if is_instance_valid(g) and g.alive:
			w.enemies.release(g)
	ghosts = []

## Entrada do atacante (o resto da interface do jogo fica de fora).
func handle_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			main.change_zoom(1)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			main.change_zoom(-1)
			return
		var g := Iso.to_grid(main.ui.to_world(event.position))
		if event.button_index == MOUSE_BUTTON_LEFT and event.shift_pressed:
			fuse_near(g)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			place(Vector2i(g.floor()))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			remove_near(g)

@rpc("any_peer", "reliable")
func _set_orders(list: Array) -> void:
	if defending() and main.world and not main.world.is_night:
		night_orders = list

# ---------------------------------------------------------------- rodadas

## Defensor ao anoitecer: no lugar da onda normal, solta os monstros que o rival comprou onde ele escolheu.
func spawn_night(w: World) -> void:
	var ids: Array = []
	for o in night_orders:
		ids.append(o[0])
	var plan := night_plan(ids)
	var wm := w.waves
	wm.plan = plan
	wm.queue = []
	wm.spawned = 0
	wm.pending = 0
	wm.leva = 1
	wm.packs = 0
	wm.timer = 2.0
	wm.running = true
	night_start_integ = _integrity(w)
	var v: Village = w.villages.capital()
	var center := v.center()
	for o in night_orders:
		if not Db.enemies.has(o[0]):
			continue
		var cell := Vector2i(o[1], o[2])
		var at := Vector2(cell) + Vector2(0.5, 0.5)
		if w.is_solid(cell) or not v.flow.reaches(cell):
			at = w.villages.spawn_point(v, (Vector2(cell) - center).angle())
		var e := w.enemies.spawn(o[0], at, plan.hp_mult, plan.dmg_mult, plan.speed_mult, plan.armor)
		e.village = v
		apply_rank(e, _rank(o))
	Events.message.emit("%d monstros do rival avançam!" % night_orders.size() if not night_orders.is_empty() else "O rival não mandou ninguém esta noite.")

static func _integrity(w: World) -> float:
	var hp := 0.0
	var total := 0.0
	for b in w.buildings.list:
		hp += b.hp
		total += b.max_hp()
	return hp / maxf(1.0, total)

func _on_night_ended(report: Dictionary) -> void:
	if not defending():
		return
	effects.clear()
	var integrity: float = report.get("integrity", 0.0)
	var won: bool = report.victory
	var dp := int(round(integrity * 1000.0)) if won else 0
	var ap := int(round(maxf(0.0, night_start_integ - integrity) * 1000.0)) + (0 if won else 300)
	var w: World = main.world
	w.time_left = day_len
	# amanhecer: o que está de pé volta inteiro; ruína fica ruína (reerguer gasta um crédito do dia)
	for b in w.buildings.list:
		if b.ruined:
			if b.data.id == "town_hall":
				w.buildings.rebuild(b, 1.0)
		elif b.progress >= 1.0:
			b.heal(b.max_hp())
	reset_quota(round_i + 1)
	_round_done.rpc(dp, ap, int(report.get("kills", 0)), int(report.get("lost", 0)), won)

@rpc("any_peer", "call_local", "reliable")
func _round_done(dp: int, ap: int, kills: int, lost: int, won: bool) -> void:
	var di := defender_index()
	scores[di] += dp
	scores[1 - di] += ap
	last_result = {"round": half * rounds_per_half + round_i, "dp": dp, "ap": ap, "kills": kills, "lost": lost, "won": won, "i_defended": role == "defend"}
	print("VS rodada %d %s: defesa +%d ataque +%d mortos %d destruidas %d placar %s" % [last_result.round, role, dp, ap, kills, lost, scores])
	history.append(last_result)
	phase = "result"
	result_left = 7.0
	round_i += 1
	night_orders = []
	ready_me = false
	ready_rival = false
	orders = []
	if round_i > rounds_per_half:
		if half == 0:
			if is_host:
				get_tree().create_timer(7.0, true).timeout.connect(func():
					if active:
						_begin_half.rpc(1, seeds[0], seeds[1]))
		else:
			finished = true
			print("VS FIM placar ", scores)
			phase = "end"
			result_left = 0.0
			if main.world:
				main.world.speed = 0
	elif role == "attack":
		gold = points(round_i) # os pontos não acumulam
	if round_i <= rounds_per_half:
		_deal(false)

func total_rounds() -> int:
	return rounds_per_half * 2

## Volta ao menu e devolve as configurações da campanha.
func leave() -> void:
	var was := active
	active = false
	finished = false
	leave_net()
	if hud and is_instance_valid(hud):
		hud.queue_free()
	hud = null
	if main and main.world:
		main._clear_world()
	restore()
	if was and main:
		main.ui.show_main_menu()

func restore() -> void:
	if saved_path != "":
		Game.saver.erase()
		Game.saver.path = saved_path
		saved_path = ""

## Anel onde o atacante pode posicionar os monstros (só de dia).
class SpawnRing extends Node2D:
	func _ready() -> void:
		z_index = 30
	func _draw() -> void:
		var w: World = get_parent()
		var c: Vector2 = w.villages.capital().center()
		for k in 2:
			var pts := PackedVector2Array()
			for i in 97:
				pts.append(Iso.to_screen(c + Vector2.from_angle(TAU * i / 96.0) * Versus.RING[k]))
			draw_polyline(pts, Color(1.0, 0.35, 0.3, 0.8) if k == 0 else Color(1.0, 0.8, 0.4, 0.7), 2.0)

# ================================================================ 0.9.2: dano na tela, fusão e cartas

# ---- números de dano ----
var dmg_events: Array = []

## Chamado pelo jogo de quem defende sempre que um monstro ou construção leva dano.
func damage_number(at: Vector2, amount: float, on_building: bool) -> void:
	if not defending() or main == null or main.world == null or amount < 0.5:
		return
	var txt := str(int(round(amount)))
	var col := Color("ff6a5a") if on_building else Color("ffe9a0")
	main.world.fx.text(at + Vector2(randf_range(-10, 10), 0), txt, col, 34)
	if dmg_events.size() < 50:
		dmg_events.append([at.x, at.y, txt, 1 if on_building else 0])

func _show_damage(w: World, list: Array) -> void:
	for r in list:
		var at := Vector2(r[0], r[1])
		# a névoa vale para os números também: só aparecem perto dos monstros de quem ataca
		var g := Iso.to_grid(at)
		var near := false
		for e in mirror_e.values():
			if is_instance_valid(e) and e.alive and e.grid_pos.distance_squared_to(g) < SIGHT * SIGHT:
				near = true
				break
		if near:
			w.fx.text(at + Vector2(randf_range(-10, 10), 0), r[2], Color("ff6a5a") if r[3] == 1 else Color("ffe9a0"), 34)

# ---- fusão: dois monstros iguais do mesmo nível viram um só, mais forte ----
const MAX_RANK := 3
const RANK_HP := [1.0, 2.3, 5.0]
const RANK_DMG := [1.0, 1.6, 2.4]
const RANK_SCALE := [1.0, 1.18, 1.35]

## Junta o monstro mais perto do clique com outro igual e do mesmo nível. Libera uma vaga do limite daquele tipo.
func fuse_near(at: Vector2) -> void:
	if phase != "day":
		return
	var a := _ghost_near(at, -1)
	if a < 0:
		main.ui.toast("Clique com Shift em cima de um dos seus monstros.")
		return
	var id: String = orders[a][0]
	var rank: int = _rank(orders[a])
	if rank >= MAX_RANK:
		main.ui.toast("Esse já está no nível máximo de fusão.")
		return
	var b := -1
	var bd := INF
	for i in orders.size():
		if i != a and orders[i][0] == id and _rank(orders[i]) == rank:
			var dd: float = ghosts[i].grid_pos.distance_squared_to(ghosts[a].grid_pos)
			if dd < bd:
				bd = dd
				b = i
	if b < 0:
		main.ui.toast("Precisa de outro %s de nível %d para fundir." % [Db.enemies[id].display_name, rank])
		return
	orders[a] = [id, orders[a][1], orders[a][2], rank + 1]
	_dress_ghost(ghosts[a], rank + 1)
	main.world.fx.ring(ghosts[a].position, 30.0, Color("c070ff"))
	main.world.enemies.release(ghosts[b])
	ghosts.remove_at(b)
	orders.remove_at(b)
	Sound.play("upgrade")
	main.ui.toast("Fusão! %s nível %d." % [Db.enemies[id].display_name, rank + 1])
	print("VS fusao ", id, " ", rank + 1)
	_set_orders.rpc(orders)

static func _rank(o: Array) -> int:
	return int(o[3]) if o.size() > 3 else 1

func _ghost_near(at: Vector2, _unused: int) -> int:
	var best := -1
	var bd := 1.6
	for i in ghosts.size():
		var dd: float = ghosts[i].grid_pos.distance_to(at)
		if dd < bd:
			bd = dd
			best = i
	return best

static func _dress_ghost(e: Enemy, rank: int) -> void:
	e.sprite.scale = Vector2.ONE * RANK_SCALE[rank - 1]
	e.elite = rank > 1
	e.queue_redraw()

## Força extra da fusão num monstro de verdade (lado de quem defende).
static func apply_rank(e: Enemy, rank: int) -> void:
	if rank <= 1:
		return
	e.hp_max *= RANK_HP[rank - 1]
	e.hp = e.hp_max
	e.dmg *= RANK_DMG[rank - 1]
	e.set_meta("rank", rank)
	_dress_ghost(e, rank)

# ---- efeitos de batalha (rodam no jogo de quem defende) ----
var effects := {} ## nome -> segundos restantes

func fx_on(name: String) -> bool:
	return active and effects.get(name, 0.0) > 0.0

func tower_blocked(b: Building) -> bool:
	return fx_on("chuva") and b.data.id in ["fire_tower", "cannon_tower"]

## Ajusta os números de uma torre conforme as cartas em jogo.
func tower_mods(s: Dictionary) -> void:
	if not active:
		return
	if fx_on("chuva"):
		s.interval *= 1.8
	if fx_on("furia_torres"):
		s.interval *= 0.7
	if fx_on("nevoa"):
		s.range *= 0.55
	if fx_on("bencao"):
		s.damage *= 1.3

func enemy_speed(e: Enemy) -> float:
	if not active or e.camp >= 0:
		return 1.0
	return (1.6 if fx_on("furia") else 1.0) * (0.7 if fx_on("gelo") else 1.0)

func armor_bonus(e: Enemy) -> float:
	return 8.0 if active and e.camp < 0 and fx_on("ossos") else 0.0

# ---- cartas e cristais ----
const CRYSTAL_START := 3
const CRYSTAL_MAX := 6
const CRYSTAL_GAIN := 2 ## por rodada
const HAND_MAX := 4
const CARDS := {
	# quem ataca
	"chuva": {"side": "attack", "name": "Chuva", "cost": 2, "text": "Molha as torres por 10 s: as de fogo e os canhões param de atirar; as outras atiram 80% mais devagar."},
	"furia": {"side": "attack", "name": "Fúria", "cost": 2, "text": "Seus monstros ficam 60% mais rápidos por 8 s."},
	"ossos": {"side": "attack", "name": "Escudo de Ossos", "cost": 2, "text": "Seus monstros ganham +8 de armadura por 12 s."},
	"nevoa": {"side": "attack", "name": "Névoa Sombria", "cost": 1, "text": "As torres enxergam 45% menos longe por 10 s."},
	"reforcos": {"side": "attack", "name": "Reforços", "cost": 3, "text": "Oito esqueletos surgem junto do seu monstro mais avançado."},
	"tremor": {"side": "attack", "name": "Tremor", "cost": 3, "text": "A terra treme: tira 30% da vida de toda construção a até 6 casas do Centro."},
	# quem defende
	"rio": {"side": "defend", "name": "Rio Transbordante", "cost": 3, "text": "Um rio cerca a vila: monstros a até 9 casas do Centro ficam presos por 2,5 s."},
	"flechas": {"side": "defend", "name": "Chuva de Flechas", "cost": 3, "text": "Atinge todos os monstros a até 10 casas do Centro (28 de dano, cresce por rodada)."},
	"furia_torres": {"side": "defend", "name": "Torres em Fúria", "cost": 2, "text": "As torres atiram 30% mais rápido por 6 s."},
	"gelo": {"side": "defend", "name": "Inverno", "cost": 2, "text": "Os monstros ficam 30% mais lentos por 6 s."},
	"reparo": {"side": "defend", "name": "Pedreiros", "cost": 1, "text": "Conserta 20% da vida das construções de pé (ruínas não)."},
	"bencao": {"side": "defend", "name": "Bênção", "cost": 3, "text": "As torres causam +30% de dano por 6 s."},
}
const DURATION := {"chuva": 10.0, "furia": 8.0, "ossos": 12.0, "nevoa": 10.0, "furia_torres": 6.0, "gelo": 6.0, "bencao": 6.0}

var crystals := CRYSTAL_START
var hand: Array = []
var card_rng := RandomNumberGenerator.new()

func _deal(first: bool) -> void:
	if first:
		crystals = CRYSTAL_START
		hand = []
		card_rng.randomize()
	else:
		crystals = mini(CRYSTAL_MAX, crystals + CRYSTAL_GAIN)
	var deck: Array = []
	for k in CARDS:
		if CARDS[k].side == role:
			deck.append(k)
	var draw := 2 if not first else 3
	for i in draw:
		if hand.size() < HAND_MAX:
			hand.append(deck[card_rng.randi() % deck.size()])
	changed.emit()

func card_error(i: int) -> String:
	if i < 0 or i >= hand.size():
		return "Sem carta"
	if phase != "night":
		return "Só de noite"
	var c: Dictionary = CARDS[hand[i]]
	if crystals < int(c.cost):
		return "Faltam cristais"
	return ""

func play_card(i: int) -> void:
	var err := card_error(i)
	if err != "":
		main.ui.toast(err)
		return
	var id: String = hand[i]
	crystals -= int(CARDS[id].cost)
	hand.remove_at(i)
	Sound.play("magic")
	if defending():
		_apply_card(id, false)
	else:
		_card_from_attacker.rpc(id)
	_card_announce.rpc(id)
	main.ui.toast("Você usou %s!" % CARDS[id].name)
	changed.emit()

@rpc("any_peer", "reliable")
func _card_from_attacker(id: String) -> void:
	if defending() and CARDS.has(id) and CARDS[id].side == "attack":
		_apply_card(id, true)

@rpc("any_peer", "reliable")
func _card_announce(id: String) -> void:
	if main and CARDS.has(id):
		main.ui.toast("O rival usou %s: %s" % [CARDS[id].name, CARDS[id].text])
		Sound.play("dark" if CARDS[id].side == "attack" else "holy")

func _apply_card(id: String, _from_rival: bool) -> void:
	print("VS carta ", id)
	var w: World = main.world
	if w == null or not w.is_night:
		return
	var center: Vector2 = w.villages.capital().center()
	if DURATION.has(id):
		effects[id] = DURATION[id]
	match id:
		"reforcos":
			var front: Enemy = null
			var fd := INF
			for e in w.enemies.active:
				if e.alive and e.camp < 0:
					var dd := e.grid_pos.distance_squared_to(center)
					if dd < fd:
						fd = dd
						front = e
			var at: Vector2 = front.grid_pos if front else w.villages.spawn_point(w.villages.capital(), randf() * TAU)
			var plan := night_plan([])
			for k in 8:
				var p := at + Vector2.from_angle(TAU * k / 8.0) * 1.2
				if w.is_solid(Vector2i(p.floor())):
					p = at
				var s := w.enemies.spawn("skeleton", p, plan.hp_mult, plan.dmg_mult)
				s.village = w.villages.capital()
			w.fx.ring(Iso.to_screen(at), 50.0, Color("b080ff"))
		"tremor":
			for b in w.buildings.list:
				if b.is_alive() and not b.is_site() and b.center().distance_to(center) <= 6.0:
					b.take_damage(b.max_hp() * 0.3)
			w.fx.ring(Iso.to_screen(center), 120.0, Color("a08060"))
		"rio":
			for e in w.enemies.active:
				if e.alive and e.camp < 0 and e.grid_pos.distance_to(center) <= 9.0:
					e.stun_time = maxf(e.stun_time, 2.5)
			w.fx.ring(Iso.to_screen(center), 220.0, Color("4aa8ff"))
		"flechas":
			var dmg := 28.0 * (1.0 + 0.15 * (round_i - 1))
			for e in w.enemies.in_radius(center, 10.0).duplicate():
				if e.alive and e.camp < 0:
					w.combat.visual(Iso.to_screen(center) + Vector2(0, -160), e.position, "arrow", 0.35)
					w.enemies.hit(e, dmg, "physical", true)
		"reparo":
			for b in w.buildings.list:
				if b.is_alive() and not b.is_site():
					b.heal(b.max_hp() * 0.2)
			w.fx.ring(Iso.to_screen(center), 90.0, Color("8ae070"))
		_:
			w.fx.ring(Iso.to_screen(center), 140.0, Color("ffd04a") if CARDS[id].side == "defend" else Color("8060c0"))

func _effects_tick(delta: float) -> void:
	for k in effects.keys():
		effects[k] -= delta
		if effects[k] <= 0.0:
			effects.erase(k)

## Texto curto com os efeitos que estão valendo agora (mostrado aos dois).
func effects_text() -> String:
	var parts := PackedStringArray()
	for k in effects:
		parts.append("%s %ds" % [CARDS[k].name, ceili(effects[k])])
	return " · ".join(parts)

# ---- fichas (números mostrados antes de comprar ou construir) ----
static func _range_text(r: float, ranged: bool) -> String:
	return ("%.1f casas" % r) if ranged else "corpo a corpo"

## Ficha de um monstro com a força desta rodada.
func monster_sheet(id: String) -> String:
	var d: EnemyData = Db.enemies[id]
	var p := night_plan([])
	var t := tier_of(id)
	var lines := PackedStringArray()
	lines.append("%s · %d ponto(s) · até %d por rodada" % [d.display_name, cost_of(id), tier_max(t) if t > 0 else 0])
	lines.append("Vida %d · Dano %d a cada %.1f s (%s)" % [int(d.hp * p.hp_mult), int(d.damage * p.dmg_mult), d.attack_interval, "mágico" if d.damage_type == "magic" else "físico"])
	lines.append("Velocidade %.1f · Alcance %s" % [d.speed, _range_text(d.attack_range, d.projectile != "")])
	var extra := PackedStringArray()
	if d.armor > 0.0:
		extra.append("armadura %d" % int(d.armor))
	if d.magic_resist > 0.0:
		extra.append("resiste %d%% à magia" % int(d.magic_resist * 100.0))
	if d.flying:
		extra.append("voa (canhão não acerta)")
	if d.structure_multiplier != 1.0:
		extra.append("x%.1f contra construções" % d.structure_multiplier)
	if d.splits > 0:
		extra.append("divide-se em %d ao morrer" % d.splits)
	if not extra.is_empty():
		lines.append(", ".join(extra))
	return "\n".join(lines)

## Ficha de uma torre num nível.
static func tower_sheet(d: BuildingData, level := 1) -> String:
	var dmg := d.damage * (1.0 + 0.24 * (level - 1))
	var interval := d.attack_interval / (1.0 + 0.03 * (level - 1))
	var rng := d.attack_range * (1.0 + 0.035 * (level - 1))
	var lines := PackedStringArray()
	lines.append("%s (nível %d)" % [d.display_name, level])
	lines.append("Dano %d (%s) · 1 tiro a cada %.1f s" % [int(dmg), "mágico" if d.damage_type == "magic" else "físico", interval])
	lines.append("Alcance %.1f casas" % rng)
	var extra := PackedStringArray()
	if d.splash > 0.0:
		extra.append("dano em área (%.1f casas)" % d.splash)
	if d.slow > 0.0:
		extra.append("deixa %d%% mais lento" % int(d.slow * 100.0))
	if d.id == "cannon_tower":
		extra.append("não acerta voadores")
	if d.id == "ballista_tower":
		extra.append("atravessa armadura")
	if d.id == "fire_tower":
		extra.append("põe fogo (dano contínuo)")
	if not extra.is_empty():
		lines.append(", ".join(extra))
	if TOWER_UNLOCK.has(d.id):
		lines.append("Libera no dia %d" % int(TOWER_UNLOCK[d.id]))
	return "\n".join(lines)

var bot_card_t := 3.0
## Robô (testes): de noite usa uma carta a cada poucos segundos, se tiver cristal.
func _bot_cards(delta: float) -> void:
	if phase != "night":
		bot_card_t = 3.0
		return
	bot_card_t -= delta
	if bot_card_t > 0.0:
		return
	bot_card_t = [12.0, 6.0, 3.0][bot_level]
	for i in hand.size():
		if card_error(i) == "":
			play_card(i)
			return

# ---- bestiário ----
const TIPS := {
	"goblin": "Barato e rápido. Bom para encher a horda e gastar as flechas das torres.",
	"slime": "Ao morrer vira dois menores: torres de área limpam, flechas sofrem.",
	"wolf": "Caçador veloz: persegue moradores e heróis em vez de construções.",
	"bat": "Voa por cima dos muros e o canhão não acerta. Frágil.",
	"skeleton": "Armadura 4: flechas fracas perdem muito dano. Ótimo para fundir.",
	"zombie": "Lento e resistente. Segura as torres enquanto outros passam.",
	"dark_archer": "Atira de longe: derruba muros e moradores sem encostar.",
	"spider": "Caçadora rápida e firme. Vai atrás das unidades da vila.",
	"orc": "Tanque de linha de frente, bate forte em construções (x1,5).",
	"barbarian": "Ignora unidades e corre para as construções (x2).",
	"dark_mage": "Dano mágico à distância e aura que fortalece quem está perto.",
	"spectral": "Voa e tem armadura 10: só magia e balista resolvem bem.",
	"golem": "Muralha ambulante: vida enorme, armadura 8 e x2,5 contra construções.",
	"demon": "Voa e lança bolas de fogo. Resiste à magia.",
	"black_knight": "Chefe: golpe em área e muita vida. Abre caminho no meio da vila.",
	"elder_golem": "Chefe de cerco: destrói construções em área (x3). Muito lento.",
	"lich": "Chefe mágico: orbe em área, aura forte e resiste à magia.",
}

static func monster_icon(id: String) -> Texture2D:
	return UI.sprite(Db.tex("units/" + id), int(Db.sprites[id].frames))

## Maiores valores entre os monstros do 1v1, para as barras da ficha.
func stat_max() -> Dictionary:
	var m := {"hp": 1.0, "dps": 1.0, "speed": 1.0, "range": 1.0}
	for t in TIERS:
		for id in TIERS[t].ids:
			var d: EnemyData = Db.enemies[id]
			m.hp = maxf(m.hp, d.hp)
			m.dps = maxf(m.dps, d.damage / d.attack_interval)
			m.speed = maxf(m.speed, d.speed)
			m.range = maxf(m.range, d.attack_range)
	return m

func monster_traits(d: EnemyData) -> PackedStringArray:
	var extra := PackedStringArray()
	if d.flying:
		extra.append("Voador")
	if d.behavior == "siege":
		extra.append("Cerco")
	elif d.behavior == "hunter":
		extra.append("Caçador")
	if d.projectile != "":
		extra.append("À distância")
	if d.armor > 0.0:
		extra.append("Armadura %d" % int(d.armor))
	if d.magic_resist > 0.0:
		extra.append("Resiste %d%% magia" % int(d.magic_resist * 100.0))
	if d.structure_multiplier != 1.0:
		extra.append("x%s em obras" % str(d.structure_multiplier).replace(".", ","))
	if d.area_radius > 0.0:
		extra.append("Golpe em área")
	if d.aura > 0.0:
		extra.append("Aura")
	if d.splits > 0:
		extra.append("Divide-se")
	return extra

var best_tab := "monsters" ## aba aberta no bestiário
var best_pick := "goblin"

## Dados do modo "Guardião da Brasa": mapas com rota fixa, torres de 4 níveis, ondas, dificuldades,
## talentos permanentes e o progresso salvo (estrelas, brasas, recorde do infinito).
class_name GuardiaoData
extends RefCounted

const N := 34 ## lado do mapa, em células
const WAVES := 15 ## ondas por fase; a última traz o chefe

## Rotas como cantos do meio da estrada (3 células de largura). Começam fora do mapa e terminam na Brasa.
## As 20 regiões (5 mundos), com bioma, zonas, altares, clima e monstros próprios, ficam em guardiao_maps.gd.
const MAPS := GuardiaoMaps.MAPS

const DIFFS := [
	{"id": "facil", "name": "Fácil", "hp": 0.75, "lives": 25, "gold": 1.25, "reward": 1.0, "speed": 1.0},
	{"id": "normal", "name": "Normal", "hp": 1.0, "lives": 20, "gold": 1.0, "reward": 2.0, "speed": 1.0},
	{"id": "dificil", "name": "Difícil", "hp": 1.25, "lives": 15, "gold": 1.05, "reward": 3.0, "speed": 1.1},
]
const START_GOLD := 260

## Torres do modo. Dano e alcance (células) do nível 1; cada nível soma um poder (perks).
const TOWERS := {
	"archer_tower": {"name": "Arqueiros", "cost": 70, "damage": 7.0, "interval": 0.75, "range": 3.8, "tex": "arrow",
		"text": "Barata e rápida. Bom contra muitos inimigos fracos.",
		"perks": ["", "Disparo duplo", "Flechas que furam armadura", "Três flechas"]},
	"ballista_tower": {"name": "Balista", "cost": 110, "damage": 50.0, "interval": 2.2, "range": 5.6, "tex": "bolt", "pierce": true,
		"text": "Alcance longo. Fura armadura e derruba alvos grandes.",
		"perks": ["", "Dardo reforçado", "Atordoa o alvo", "Dois dardos"]},
	"frost_tower": {"name": "Gelo", "cost": 90, "damage": 4.0, "interval": 1.1, "range": 3.4, "tex": "frost", "type": "magic", "splash": 1.0, "slow": 0.4,
		"text": "Deixa os inimigos lentos em área. Ajuda as outras torres.",
		"perks": ["", "Nevasca ampla", "Frio intenso", "Congela de vez em quando"]},
	"fire_tower": {"name": "Fogo", "cost": 120, "damage": 6.0, "interval": 1.3, "range": 3.2, "tex": "flame", "type": "magic", "splash": 1.0, "burn": 13.0,
		"text": "Queima em área ao longo do tempo. Forte contra grupos.",
		"perks": ["", "Brasas longas", "Labaredas largas", "Fogo de dragão"]},
	"cannon_tower": {"name": "Canhão", "cost": 140, "damage": 46.0, "interval": 2.3, "range": 4.0, "tex": "ball", "splash": 1.2, "ground": true,
		"text": "Dano alto em área. Não acerta voadores.",
		"perks": ["", "Pólvora forte", "Atordoa a área", "Dois tiros"]},
	"mage_tower": {"name": "Magos", "cost": 150, "damage": 27.0, "interval": 1.5, "range": 3.6, "tex": "orb", "type": "magic", "splash": 0.6,
		"text": "Dano mágico: ignora armadura. Bom contra cavaleiros e esqueletos.",
		"perks": ["", "Explosão ampliada", "Gelo arcano", "Corrente arcana"]},
	# torres novas: regras em guardiao_towers.gd (GuardiaoTowers.level_stats)
	"storm_tower": {"name": "Raios", "cost": 130, "damage": 18.0, "interval": 1.4, "range": 3.5, "tex": "spark", "type": "magic", "jumps": 2,
		"text": "Raio que salta entre inimigos próximos. Cada salto gasta uma carga de escudo.",
		"perks": ["", "Mais um salto", "Sobrecarga: atordoa", "Tempestade"]},
	"poison_tower": {"name": "Veneno", "cost": 100, "damage": 3.0, "interval": 1.0, "range": 3.4, "tex": "venom", "type": "magic", "splash": 0.7, "poison": 3.0,
		"text": "Cargas de veneno que se acumulam e ardem com o tempo. Envenenados não regeneram.",
		"perks": ["", "Mais cargas", "Corrosão: tira armadura", "Praga"]},
	"wind_tower": {"name": "Vento", "cost": 110, "damage": 12.0, "interval": 2.0, "range": 3.2, "tex": "gust", "type": "magic", "splash": 1.3, "push": 2.5,
		"text": "Rajadas que empurram os inimigos para trás na estrada. Chefes quase não se mexem.",
		"perks": ["", "Rajada forte", "Redemoinho largo", "Ciclone"]},
	"banner_tower": {"name": "Estandarte", "cost": 120, "damage": 0.0, "interval": 1.0, "range": 3.2, "tex": "spark", "aura": 0.22,
		"text": "Não ataca. Torres no alcance causam +22% de dano (dois estandartes não somam).",
		"perks": ["", "Tambores: +12% de velocidade", "Comando: +30% de dano e +0,3 de alcance", "Grito de guerra"]},
}
const TOWER_ORDER := ["archer_tower", "frost_tower", "ballista_tower", "fire_tower", "cannon_tower", "mage_tower", "storm_tower", "poison_tower", "wind_tower", "banner_tower"]
const LEVELS := 4
const UPGRADE := [0.0, 0.8, 1.2, 1.8] ## custo do nível seguinte, em múltiplos do preço da torre
const SPRITE_LV := [1, 4, 7, 10] ## desenho de cada nível
const SELL := 0.7

## Teia de talentos (estilo árvore passiva): um centro, quatro braços e um anel que liga os braços.
## Só se compra um nó ligado a outro já aprendido. Nós pequenos são baratos e fracos; os notáveis valem mais;
## as pedras-chave na ponta de cada braço são fortes e cobram um preço.
## ARMS: [nome, ângulo, efeitos dos pequenos de dentro, notável 1, notável 2, efeito dos pequenos de fora, pedra-chave]
const ARMS := [
	["Ataque", PI, ["Força", "+3% de dano de todas as torres.", {"dmg_all": 0.03}],
		["Mira de Caçador", "Arqueiros e Balista: +12% de dano.", {"dmg_arrow": 0.12}],
		["Tomo Antigo", "Magos: +15% de dano.", {"dmg_magic": 0.15}],
		["Prontidão", "Torres atiram 3% mais rápido.", {"rate": 0.03}],
		["Mão de Ferro", "+20% de dano de todas as torres, mas a Brasa tem 4 vidas a menos.", {"dmg_all": 0.2, "lives": -4}]],
	["Defesa", -PI / 2, ["Vigor", "+1 vida da Brasa.", {"lives": 1}],
		["Chama Teimosa", "+4 vidas da Brasa.", {"lives": 4}],
		["Muralha de Pedra", "Chefes que chegam à Brasa apagam 3 vidas em vez de 5.", {"boss_leak": 2}],
		["Vigor", "+1 vida da Brasa.", {"lives": 1}],
		["Coração de Brasa", "+10 vidas da Brasa, mas começa com 15% menos ouro.", {"lives": 10, "gold_pct": -0.15}]],
	["Economia", 0.0, ["Bolsa", "+10 de ouro inicial.", {"gold_start": 10}],
		["Cofre da Brasa", "+40 de ouro inicial.", {"gold_start": 40}],
		["Rota Comercial", "Mercados rendem 20% a mais.", {"market": 0.2}],
		["Saque", "+3% de ouro por monstro derrotado.", {"bounty": 0.03}],
		["Avareza", "+25% de ouro por monstro, mas torres e mercados custam 10% a mais.", {"bounty": 0.25, "cost_pct": 0.1}]],
	["Controle", PI / 2, ["Frio", "Gelo: lentidão 3% mais forte.", {"slow": 0.03}],
		["Inverno Longo", "Gelo: lentidão 8% mais forte.", {"slow": 0.08}],
		["Queimadura Funda", "Fogo: queimadura 25% mais forte. O fogo já atravessa escudos.", {"burn": 0.25}],
		["Vista", "+0,05 de alcance de todas as torres.", {"range": 0.05}],
		["Olho de Águia", "+0,5 de alcance de todas as torres, mas atiram 8% mais devagar.", {"range": 0.5, "rate": -0.08}]],
]
## Anel entre braços vizinhos (Ataque-Defesa, Defesa-Economia, Economia-Controle, Controle-Ataque).
const RING := [["Disciplina", "+2% de dano e +1 vida da Brasa.", {"dmg_all": 0.02, "lives": 1}],
	["Engenharia", "Melhorias 8% mais baratas.", {"upgrade": 0.08}],
	["Pólvora Seca", "Canhão e Fogo: +10% de dano.", {"dmg_blast": 0.1}],
	["Vista Aguçada", "+0,1 de alcance de todas as torres.", {"range": 0.1}]]
const COST := {"small": 2, "notable": 5, "ring": 4, "key": 10}

static var _web := {}
static var _bonus := {}

## Monta a teia: id -> {name, text, kind, cost, pos (unidades de -1 a 1), fx, links}.
static func web() -> Dictionary:
	if not _web.is_empty():
		return _web
	var w := {}
	var add := func(id: String, def: Array, kind: String, r: float, a: float) -> void:
		w[id] = {"id": id, "name": def[0], "text": def[1], "fx": def[2], "kind": kind, "cost": int(COST[kind]), "pos": Vector2(cos(a), sin(a)) * r, "links": []}
	var link := func(a: String, b: String) -> void:
		w[a].links.append(b)
		w[b].links.append(a)
	add.call("centro", ["Brasa", "O começo da teia.", {}], "small", 0.0, 0.0)
	w.centro.cost = 0
	for i in ARMS.size():
		var arm: Array = ARMS[i]
		var a: float = arm[1]
		var p := "a%d_" % i
		add.call(p + "s1", arm[2], "small", 0.2, a)
		add.call(p + "s2", arm[2], "small", 0.36, a)
		add.call(p + "n1", arm[3], "notable", 0.52, a)
		add.call(p + "s3", arm[2], "small", 0.68, a - 0.22)
		add.call(p + "n2", arm[4], "notable", 0.86, a - 0.3)
		add.call(p + "s4", arm[5], "small", 0.68, a + 0.22)
		add.call(p + "s5", arm[5], "small", 0.84, a + 0.27)
		add.call(p + "k", arm[6], "key", 1.0, a + 0.2)
		link.call("centro", p + "s1")
		for pair in [["s1", "s2"], ["s2", "n1"], ["n1", "s3"], ["s3", "n2"], ["n1", "s4"], ["s4", "s5"], ["s5", "k"]]:
			link.call(p + pair[0], p + pair[1])
	for i in ARMS.size():
		var a: float = ARMS[i][1]
		var b: float = ARMS[(i + 1) % ARMS.size()][1]
		var mid := atan2(sin(a) + sin(b), cos(a) + cos(b))
		add.call("r%d" % i, RING[i], "ring", 0.6, mid)
		link.call("r%d" % i, "a%d_n1" % i)
		link.call("r%d" % i, "a%d_n1" % ((i + 1) % ARMS.size()))
	_web = w
	return w

static func owned(id: String) -> bool:
	return id == "centro" or int(progress.get("talents", {}).get(id, 0)) > 0

## Pode comprar: ainda não tem e está ligado a um nó já aprendido.
static func reachable(id: String) -> bool:
	if owned(id):
		return false
	for l in web()[id].links:
		if owned(l):
			return true
	return false

## Soma de um efeito em todos os nós aprendidos (guardada até a próxima compra).
static func bonus(key: String) -> float:
	if _bonus.is_empty():
		_bonus["_"] = 0.0
		for id in web():
			if owned(id):
				for k in web()[id].fx:
					_bonus[k] = float(_bonus.get(k, 0.0)) + float(web()[id].fx[k])
	return float(_bonus.get(key, 0.0))

static func spent() -> int:
	var n := 0
	for id in progress.get("talents", {}):
		if web().has(id):
			n += int(web()[id].cost)
	return n

static func buy_talent(id: String) -> bool:
	if not web().has(id) or not reachable(id) or int(progress.brasas) < int(web()[id].cost):
		return false
	progress.brasas = int(progress.brasas) - int(web()[id].cost)
	progress.talents[id] = 1
	_bonus = {}
	save_progress()
	return true

## Devolve todas as brasas gastas na teia.
static func reset_talents() -> void:
	progress.brasas = int(progress.brasas) + spent()
	progress.talents = {}
	_bonus = {}
	save_progress()

## Variações dos monstros, como nos balões: cada uma pede uma resposta diferente.
## cost: quanto pesa no orçamento da onda; bounty: ouro em relação ao monstro comum.
## TRAITS junta estas variações com os monstros novos (GuardiaoFoes.KINDS), que entram nas ondas do mesmo jeito.
static var TRAITS: Dictionary = BASE_TRAITS.merged(GuardiaoFoes.KINDS)
const BASE_TRAITS := {
	"miudo": {"name": "Miúdos", "first": 2, "cost": 1.0, "bounty": 0.34, "tint": "ffffff", "text": "Vêm em enxame (3 vezes mais), mas morrem com um tiro. Dano em área limpa rápido."},
	"veloz": {"name": "Velozes", "first": 4, "cost": 1.0, "bounty": 1.0, "tint": "ffe27a", "text": "Correm 60% mais, com 60% da vida. Gelo segura."},
	"blindado": {"name": "Blindados", "first": 5, "cost": 1.5, "bounty": 1.4, "tint": "8f9cb4", "armor": 12.0, "text": "Armadura pesada: flechas quase não ferem. Use magia, balista ou canhão."},
	"escudo": {"name": "Com escudo", "first": 7, "cost": 1.4, "bounty": 1.3, "tint": "9ad0ff", "shield": 3, "text": "Escudo de 3 cargas: cada golpe gasta uma carga. Tiros rápidos ou fogo quebram."},
	"regenera": {"name": "Regeneram", "first": 9, "cost": 1.3, "bounty": 1.3, "tint": "a8f090", "text": "Se curam quando ninguém ataca por 1,5 s. Mantenha o fogo sobre eles."},
	"tesouro": {"name": "Goblin do tesouro", "first": 3, "cost": 0.0, "bounty": 0.0, "tint": "ffcc40", "shield": 2, "text": "Passa correndo com um saco de ouro. Não tira vidas se escapar; derrubá-lo paga 30 + 4 por onda."},
}
const TRAIT_ORDER := ["miudo", "veloz", "blindado", "escudo", "regenera"]

## Mercado: não ataca, rende ouro a cada onda chamada. Caro de propósito: só compensa se a defesa aguentar.
const MARKET := {"name": "Mercado", "cost": 200, "income": [25, 45, 70], "upgrade": [0, 180, 260], "max": 3,
	"text": "Não ataca. Rende ouro a cada onda chamada. Se paga em umas 8 ondas: quem gasta cedo demais aqui perde a defesa."}

## Cartas de defesa (as mesmas artes do 1v1): cristais entram 1 por onda; a mão guarda até 4 cartas.
const CRYSTAL_START := 2
const CRYSTAL_MAX := 6
const HAND_MAX := 4
const CARDS := {
	"flechas": {"side": "defend", "name": "Chuva de Flechas", "cost": 3, "text": "Atinge todos os monstros do mapa: 20 de dano + 6 por onda (fura armadura)."},
	"rio": {"side": "defend", "name": "Rio Transbordante", "cost": 3, "text": "Monstros a até 8 casas da Brasa ficam presos por 2,5 s (chefes só ficam lentos)."},
	"furia_torres": {"side": "defend", "name": "Torres em Fúria", "cost": 2, "text": "As torres atiram 30% mais rápido por 8 s."},
	"gelo": {"side": "defend", "name": "Inverno", "cost": 2, "text": "Os monstros andam 35% mais devagar por 8 s."},
	"bencao": {"side": "defend", "name": "Bênção", "cost": 3, "text": "As torres causam +30% de dano por 8 s."},
	"reparo": {"side": "defend", "name": "Pedreiros", "cost": 2, "text": "Remendam a Brasa: +2 vidas (sem passar do máximo)."},
}
const CARD_TIME := 8.0

## Monstros por onda: [id, primeira onda, peso]. O custo vem de EnemyData.cost.
const POOL := [["goblin", 1, 3.0], ["wolf", 2, 2.0], ["skeleton", 3, 2.0], ["zombie", 3, 1.5], ["bat", 4, 1.5], ["slime", 5, 1.2],
	["spider", 6, 1.5], ["dark_archer", 6, 1.0], ["orc", 7, 2.0], ["barbarian", 9, 1.5], ["dark_mage", 10, 1.2], ["spectral", 12, 1.2],
	["golem", 13, 1.0], ["demon", 16, 1.0]]

static var path := "user://guardiao.json"
static var progress := {}

static func map(id: String) -> Dictionary:
	for m in MAPS:
		if m.id == id:
			return m
	return MAPS[0]

static func diff(i: int) -> Dictionary:
	return DIFFS[clampi(i, 0, DIFFS.size() - 1)]

# ---------- torres ----------
static func tower_stats(id: String, level: int) -> Dictionary:
	var t: Dictionary = TOWERS[id]
	var k := level - 1
	var s := {"damage": float(t.damage) * (1.0 + 0.5 * k), "interval": float(t.interval) * (1.0 - 0.04 * k), "range": float(t.range) + 0.25 * k,
		"type": t.get("type", "physical"), "splash": float(t.get("splash", 0.0)), "slow": float(t.get("slow", 0.0)), "burn": float(t.get("burn", 0.0)),
		"burn_time": 3.0, "pierce": t.get("pierce", false), "ground": t.get("ground", false), "stun": 0.0, "shots": 1, "chain": 0, "freeze": 0, "tex": t.tex}
	match id:
		"archer_tower":
			s.shots = 3 if level >= 4 else (2 if level >= 2 else 1)
			s.pierce = level >= 3
		"ballista_tower":
			if level >= 2: s.damage *= 1.2
			if level >= 3: s.stun = 0.6
			if level >= 4: s.shots = 2
		"frost_tower":
			if level >= 2: s.splash = 1.4
			if level >= 3: s.slow = 0.55
			if level >= 4: s.freeze = 4 # a cada 4 disparos congela
		"fire_tower":
			if level >= 2: s.burn_time = 5.0
			if level >= 3: s.splash = 1.5
			if level >= 4: s.burn *= 1.8
			s.burn *= 1.0 + 0.5 * k
		"cannon_tower":
			if level >= 2: s.damage *= 1.3
			if level >= 3: s.stun = 0.5
			if level >= 4: s.shots = 2
		"mage_tower":
			if level >= 2: s.splash = 1.0
			if level >= 3: s.slow = 0.35
			if level >= 4: s.chain = 3
		_:
			GuardiaoTowers.level_stats(id, level, s)
	# teia de talentos
	s.damage *= 1.0 + bonus("dmg_all")
	if id in ["archer_tower", "ballista_tower"]: s.damage *= 1.0 + bonus("dmg_arrow")
	if id in ["cannon_tower", "fire_tower"]:
		s.damage *= 1.0 + bonus("dmg_blast")
		s.burn *= 1.0 + bonus("dmg_blast")
	if id == "mage_tower": s.damage *= 1.0 + bonus("dmg_magic")
	if id == "frost_tower": s.slow = minf(0.8, s.slow + bonus("slow"))
	if id == "fire_tower": s.burn *= 1.0 + bonus("burn")
	s.interval *= 1.0 - bonus("rate")
	s.range += bonus("range")
	return s

static func build_cost(id: String) -> int:
	var base := float(MARKET.cost) if id == "market" else float(TOWERS[id].cost)
	return int(round(base * (1.0 + bonus("cost_pct")) / 5.0) * 5)

static func max_level(id: String) -> int:
	return MARKET.income.size() if id == "market" else LEVELS

static func upgrade_cost(id: String, level: int) -> int:
	if level >= max_level(id):
		return 0
	var base: float = float(MARKET.upgrade[level]) if id == "market" else float(TOWERS[id].cost) * UPGRADE[level]
	return int(round(base * (1.0 + bonus("cost_pct")) * (1.0 - bonus("upgrade")) / 5.0) * 5)

# ---------- ondas ----------
## Lista de grupos [{id, n, gap, trait}] da onda. Determinística por mapa e número.
static func wave_plan(map_id: String, wave: int, endless := false) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map_id) + wave * 7919
	var budget := 10.0 + 6.0 * wave + 0.45 * wave * wave
	var out: Array = []
	var boss_wave := (wave == WAVES and not endless) or (endless and wave % 10 == 0)
	if boss_wave:
		var b: String = map(map_id).boss if wave <= WAVES else ["black_knight", "frost_titan", "dragon", "lich", "hydra", "infernal_minotaur"][(wave / 10) % 6]
		out.append({"id": b, "n": 1 + maxi(0, (wave - 20) / 20), "gap": 3.0, "trait": ""})
		budget *= 0.55
	# monstros novos da região (e o segundo chefe): saem do orçamento, com gerador próprio (guardiao_foes.gd)
	var extra := GuardiaoFoes.extra(map(map_id), wave, endless, budget)
	budget -= GuardiaoFoes.cost_of(extra)
	# um tema dominante e um secundário, para pedir torres diferentes
	# mapas mais fáceis liberam os monstros fortes mais tarde
	var late := int(map(map_id).get("late", 0)) if wave <= WAVES else 0
	var pool: Array = map(map_id).get("pool", POOL) # cada bioma tem seus monstros comuns
	var open: Array = pool.filter(func(p): return p[1] + late <= wave or p[1] == 1)
	var picks: Array = []
	for k in 2:
		var total := 0.0
		for p in open: total += p[2] * (1.0 + 0.15 * p[1])
		var roll := rng.randf() * total
		for p in open:
			roll -= p[2] * (1.0 + 0.15 * p[1])
			if roll <= 0.0:
				picks.append(p[0])
				break
	if picks.is_empty():
		picks = ["goblin"]
	var shares := [0.65, 0.35] if picks.size() > 1 and picks[0] != picks[1] else [1.0]
	for i in shares.size():
		var id: String = picks[i]
		var c := maxf(1.0, float(Db.enemies[id].cost))
		# variação: nenhuma na onda 1; depois cada vez mais comum (até 3 em 4 grupos)
		var tr := ""
		if wave >= 2 and rng.randf() < clampf(0.12 * (wave - 1), 0.0, 0.7) * (1.0 if i == 0 else 0.8):
			var can: Array = TRAIT_ORDER.filter(func(x): return int(TRAITS[x].first) + late <= wave and not (x == "miudo" and Db.enemies[id].splits > 0))
			if not can.is_empty():
				tr = can[rng.randi() % can.size()]
		var mult: float = TRAITS[tr].cost if tr != "" else 1.0
		var n := maxi(1, int(budget * shares[i] / (c * mult)))
		var gap := clampf(0.42 * c, 0.75, 2.2)
		if tr == "miudo":
			n *= 3
			gap *= 0.35
		elif tr == "veloz":
			gap *= 0.8
		out.append({"id": id, "n": n, "gap": gap, "trait": tr})
	for k in extra.size(): # no meio da onda, para o xamã e o tamboreiro andarem junto do bando
		out.insert(mini(out.size(), (2 if boss_wave else 1) + k), extra[k])
	# a cada 4 ondas passa um goblin do tesouro: ouro extra para quem estiver forte (escapar não custa vidas)
	if wave % 4 == 3 and not boss_wave:
		out.append({"id": "goblin", "n": 1, "gap": 0.0, "trait": "tesouro"})
	return out

## Vida extra da dificuldade: entra aos poucos nas primeiras ondas (o começo não vira um muro).
static func diff_hp(d: int, wave: int) -> float:
	return 1.0 + (float(diff(d).hp) - 1.0) * clampf(float(wave) / 10.0, 0.3, 1.0)

## Vida dos monstros pela onda (o infinito acelera depois da 15).
static func hp_scale(wave: int) -> float:
	var s := 1.0 + 0.12 * (wave - 1) + 0.004 * pow(wave - 1, 2)
	if wave > WAVES:
		s *= pow(1.045, wave - WAVES)
	return s

## Vida base dos chefes neste modo (voadores menos, porque cortam caminho).
static func boss_hp(d: EnemyData) -> float:
	return (380.0 if d.flying else 560.0) / d.hp

static func bounty(id: String) -> int:
	var d: EnemyData = Db.enemies[id]
	return int(round((1.0 + float(d.cost) * 0.75) * (3.0 if d.boss else 1.0)))

static func wave_bonus(wave: int) -> int:
	return 15 + 3 * wave

# ---------- progresso ----------
static func load_progress() -> Dictionary:
	progress = {"brasas": 0, "talents": {}, "stars": {}, "best": {}, "baralho": {}} # baralho: cartas e poderes (GuardiaoCards)
	_bonus = {}
	if FileAccess.file_exists(path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary:
			for k in progress:
				if d.has(k) and d[k] is Dictionary and progress[k] is Dictionary:
					progress[k] = d[k]
				elif d.has(k) and (d[k] is float or d[k] is int):
					progress[k] = int(d[k]) # o JSON devolve números como decimais
	# talentos da versão de colunas: devolve as brasas (5 por nível) e limpa
	var old := 0
	for id in progress.talents.keys():
		if not web().has(id):
			old += 5 * int(progress.talents[id])
			progress.talents.erase(id)
	if old > 0:
		progress.brasas = int(progress.brasas) + old
		save_progress()
	return progress

static func save_progress() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(progress, " "))

static func stars(map_id: String, d: int) -> int:
	return int(progress.get("stars", {}).get("%s_%d" % [map_id, d], 0))

static func unlocked(map_id: String) -> bool:
	var i := MAPS.find(map(map_id))
	if i <= 0:
		return true
	for d in DIFFS.size():
		if stars(MAPS[i - 1].id, d) > 0:
			return true
	return false

static func endless_open(map_id: String) -> bool:
	for d in DIFFS.size():
		if stars(map_id, d) > 0:
			return true
	return false

static func market_income(level: int) -> int:
	return int(round(float(MARKET.income[level - 1]) * (1.0 + bonus("market"))))

## Fim de fase: estrelas (90% e 50% das vidas) e brasas. A primeira vitória em cada dificuldade paga cheio.
static func finish(map_id: String, d: int, won: bool, lives: int, lives_max: int, waves_done: int, endless: bool) -> Dictionary:
	var m := map(map_id)
	var got := 0
	var st := 0
	var first := false
	if endless:
		var key: String = map_id
		var before := int(progress.best.get(key, 0))
		progress.best[key] = maxi(before, waves_done)
		got = int(waves_done / 5) * int(ceil(float(m.reward) * 0.3 * float(diff(d).reward)))
	elif won:
		st = 3 if lives >= lives_max * 0.9 else (2 if lives >= lives_max * 0.5 else 1)
		var key := "%s_%d" % [map_id, d]
		first = stars(map_id, d) == 0
		progress.stars[key] = maxi(stars(map_id, d), st)
		got = int(round(float(m.reward) * float(diff(d).reward) * (1.0 if first else 0.34)))
	else:
		got = int(waves_done / 5) # um pouco pelo esforço
	progress.brasas = int(progress.brasas) + got
	save_progress()
	return {"stars": st, "brasas": got, "first": first}

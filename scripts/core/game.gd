## Estado persistente da partida (GameManager). O mundo apenas o apresenta.
extends Node

const SETTINGS_PATH := "user://settings.json"

var stock: ResourceStock
var inventory: Inventory
var stats: PlayerStats
var saver := SaveManager.new()
## Versão demo (exportação "Windows Demo", recurso "demo"): um só personagem e partes do jogo travadas.
var demo := OS.has_feature("demo")
const DEMO_WAVES := 7 ## noites jogáveis na demo
const DEMO_HALL := 2 ## nível máximo do Centro da Vila
const DEMO_LEVEL := 3 ## nível máximo das outras construções
const DEMO_LOOK := 1 ## única aparência do explorador ("Lenço azul")
const DEMO_LOCKED := "Só no jogo completo"

func demo_over() -> bool:
	return demo and wave > DEMO_WAVES
var wave := 1
var day := 1
var best_wave := 0
var kills := 0
var bosses_killed := 0
var milestones: Array = []
var villages_founded := 0
var population_record := 0
var fish_caught := 0
var best_stage := 0
var requests_done := 0
var regions_found: Array = [0]
var tasks_done := 0 ## tarefas do HUD concluídas (-1: save antigo, recalcula sem recompensa)
var look: Dictionary = {}
var world_data: Dictionary = {}
## Semente do mundo: escolhida na criação ou sorteada.
var seed_value := 0
## Geração do mapa (MapGenerator.gen): mundos novos usam 2 (biomas novos); saves sem o campo ficam em 1.
var world_gen := 2
var gear: Array = [] ## equipamentos guardados
var mount := 0 ## melhor montaria comprada (0 = a pé)
var riding := false
## 0.8
var gear_pity := 0 ## peças seguidas sem Épico (garantia em Gear.PITY)
var defeats := 0 ## derrotas seguidas na mesma onda (perda em degraus)
var blessing := false ## Bênção do Templo aceita para a próxima noite
var elites := 0 ## elites "Marcado pela Brasa" abatidos
var shrines: Array = [] ## santuários acesos (índice do bioma)
var dreams: Array = [] ## sonhos da Brasa já contados
## Montarias em ordem; cada uma exige a anterior.
const MOUNTS := [
	{"name": "Burro", "speed": 1.3, "cost": {"gold": 60}, "level": 2, "hall": 1},
	{"name": "Cavalo", "speed": 1.6, "cost": {"gold": 220, "food": 80}, "level": 5, "hall": 3},
	{"name": "Corcel de guerra", "speed": 1.95, "cost": {"gold": 600, "iron": 40}, "level": 9, "hall": 5},
]
var settings := {"day_seconds": 300, "fullscreen": true, "show_hints": true, "edge_pan": true, "zoom": 0, "music": 70, "effects": 80, "mute": false, "hud_size": 0, "hud_folded": [], "slot": 1}
## Tamanhos do HUD nas configurações: [nome, fator sobre a escala automática].
const HUD_SIZES := [["Pequeno", 0.7], ["Menor", 0.85], ["Normal", 1.0], ["Grande", 1.15]]

const MILESTONES := [
	{"id": "wave5", "text": "Sobreviver a 5 ondas", "stat": "best_wave", "goal": 5, "reward": {"gold": 40}},
	{"id": "wave15", "text": "Sobreviver a 15 ondas", "stat": "best_wave", "goal": 15, "reward": {"gold": 150, "iron": 40}},
	{"id": "wave50", "text": "Sobreviver a 50 ondas", "stat": "best_wave", "goal": 50, "reward": {"gold": 800}},
	{"id": "kills200", "text": "Derrotar 200 inimigos", "stat": "kills", "goal": 200, "reward": {"gold": 100}},
	{"id": "boss1", "text": "Derrotar um chefe", "stat": "bosses_killed", "goal": 1, "reward": {"gold": 120, "stone": 60}},
	{"id": "level10", "text": "Herói nível 10", "stat": "level", "goal": 10, "reward": {"gold": 100}},
	{"id": "village2", "text": "Fundar uma segunda vila", "stat": "villages_founded", "goal": 1, "reward": {"gold": 120, "food": 100}},
	{"id": "village4", "text": "Fundar quatro vilas", "stat": "villages_founded", "goal": 3, "reward": {"gold": 400}},
	{"id": "pop40", "text": "Reunir 40 habitantes", "stat": "population_record", "goal": 40, "reward": {"gold": 150, "food": 150}},
	{"id": "stage3", "text": "Virar uma Vila", "stat": "best_stage", "goal": 3, "reward": {"gold": 150, "iron": 30}},
	{"id": "stage6", "text": "Virar Capital do reino", "stat": "best_stage", "goal": 6, "reward": {"gold": 1000}},
	{"id": "fish10", "text": "Pescar 10 vezes", "stat": "fish_caught", "goal": 10, "reward": {"food": 120}},
	{"id": "ask10", "text": "Atender 10 pedidos", "stat": "requests_done", "goal": 10, "reward": {"gold": 200}},
	{"id": "regions9", "text": "Descobrir as 9 regiões", "stat": "regions", "goal": 9, "reward": {"gold": 300}},
]
## 0.8: marcos de onda a cada 5 noites até a 100 (sem repetir os de 5, 15 e 50), elites e santuários.
const EXTRA_MILESTONES := [
	{"id": "elite1", "text": "Abater um Marcado pela Brasa", "stat": "elites", "goal": 1, "reward": {"gold": 60}},
	{"id": "elite10", "text": "Abater 10 Marcados pela Brasa", "stat": "elites", "goal": 10, "reward": {"gold": 300, "iron": 40}},
	{"id": "kills1000", "text": "Derrotar 1000 inimigos", "stat": "kills", "goal": 1000, "reward": {"gold": 400}},
	{"id": "boss5", "text": "Derrotar 5 chefes", "stat": "bosses_killed", "goal": 5, "reward": {"gold": 300, "iron": 50}},
	{"id": "boss10", "text": "Derrotar 10 chefes", "stat": "bosses_killed", "goal": 10, "reward": {"gold": 700}},
	{"id": "shrine6", "text": "Acender os seis santuários", "stat": "shrine_count", "goal": 6, "reward": {"gold": 600}},
	{"id": "level20", "text": "Herói nível 20", "stat": "level", "goal": 20, "reward": {"gold": 400}},
]

func all_milestones() -> Array:
	var out: Array = MILESTONES + EXTRA_MILESTONES
	for w in range(10, 101, 5):
		if not w in [15, 50]:
			out.append({"id": "wave%d" % w, "text": "Sobreviver a %d ondas" % w, "stat": "best_wave", "goal": w, "reward": {"gold": 30 + w * 8}})
	return out

func _enter_tree() -> void:
	_load_settings()
	saver.use(int(settings.slot))
	new_state()

func new_state() -> void:
	stock = ResourceStock.new()
	inventory = Inventory.new()
	stats = PlayerStats.new()
	wave = 1
	day = 1
	best_wave = 0
	kills = 0
	bosses_killed = 0
	milestones = []
	villages_founded = 0
	population_record = 0
	fish_caught = 0
	best_stage = 0
	requests_done = 0
	regions_found = [0]
	tasks_done = 0
	if look.is_empty():
		look = HeroClass.defaults()
	seed_value = randi_range(1000000, 999999999)
	world_gen = 2
	world_data = {}
	gear = []
	mount = 0
	riding = false
	gear_pity = 0
	defeats = 0
	blessing = false
	elites = 0
	shrines = []
	dreams = []

## Motivo para não comprar a próxima montaria, ou "".
func mount_error(hall: int) -> String:
	if demo and mount >= 1:
		return DEMO_LOCKED
	if mount >= MOUNTS.size():
		return "Você já tem a melhor montaria"
	var m: Dictionary = MOUNTS[mount]
	if stats.level < m.level:
		return "Explorador nível %d" % m.level
	if hall < m.hall:
		return "Centro nível %d" % m.hall
	if not stock.can_pay(m.cost):
		return "Falta: " + stock.missing_text(m.cost)
	return ""

func buy_mount(hall: int) -> String:
	var err := mount_error(hall)
	if err != "":
		return err
	stock.pay(MOUNTS[mount].cost)
	mount += 1
	riding = true
	Sound.play("upgrade")
	return ""

## Texto digitado pelo jogador vira semente; vazio sorteia.
func set_seed_text(text: String) -> void:
	text = text.strip_edges()
	if text == "":
		return
	seed_value = int(text) if text.is_valid_int() else text.hash()

func stat_value(name: String) -> int:
	if name == "regions":
		return regions_found.size()
	if name == "shrine_count":
		return shrines.size()
	return stats.level if name == "level" else int(get(name))

func check_milestones() -> void:
	for m in all_milestones():
		if not milestones.has(m.id) and stat_value(m.stat) >= m.goal:
			milestones.append(m.id)
			for k in m.reward:
				stock.add(k, m.reward[k])
			Events.message.emit("Marco alcançado: %s (+%s)" % [m.text, ResourceStock.cost_text(m.reward)])

func to_dict() -> Dictionary:
	return {"stock": stock.to_dict(), "inventory": inventory.to_array(), "stats": stats.to_dict(), "wave": wave, "day": day,
		"best_wave": best_wave, "kills": kills, "bosses_killed": bosses_killed, "milestones": milestones, "look": look, "villages_founded": villages_founded,
		"population_record": population_record, "fish_caught": fish_caught, "best_stage": best_stage, "requests_done": requests_done, "regions": regions_found, "world": world_data, "seed": seed_value, "gen": world_gen, "gear": gear, "mount": mount, "riding": riding, "tasks": tasks_done,
		"pity": gear_pity, "defeats": defeats, "blessing": blessing, "elites": elites, "shrines": shrines, "dreams": dreams}

func from_dict(d: Dictionary) -> void:
	new_state()
	stock.from_dict(d.get("stock", {}))
	inventory.from_array(d.get("inventory", []))
	stats.from_dict(d.get("stats", {}))
	wave = maxi(1, int(d.get("wave", 1)))
	day = maxi(1, int(d.get("day", 1)))
	best_wave = int(d.get("best_wave", 0))
	kills = int(d.get("kills", 0))
	bosses_killed = int(d.get("bosses_killed", 0))
	milestones = d.get("milestones", [])
	look = HeroClass.clean(d.get("look", {}))
	villages_founded = int(d.get("villages_founded", 0))
	population_record = int(d.get("population_record", 0))
	fish_caught = int(d.get("fish_caught", 0))
	best_stage = int(d.get("best_stage", 0))
	requests_done = int(d.get("requests_done", 0))
	tasks_done = int(d.get("tasks", -1))
	regions_found = []
	for r in d.get("regions", [0]):
		regions_found.append(int(r))
	world_data = d.get("world", {})
	mount = clampi(int(d.get("mount", 0)), 0, MOUNTS.size())
	riding = bool(d.get("riding", false)) and mount > 0
	gear = d.get("gear", []).map(func(g): return Gear.fix(g)).filter(func(g): return not g.is_empty())
	seed_value = int(d.get("seed", MapGenerator.LEGACY_SEED))
	world_gen = int(d.get("gen", 1))
	gear_pity = int(d.get("pity", 0))
	defeats = int(d.get("defeats", 0))
	blessing = bool(d.get("blessing", false))
	elites = int(d.get("elites", 0))
	shrines = Array(d.get("shrines", [])).map(func(x): return int(x))
	dreams = Array(d.get("dreams", [])).map(func(x): return int(x))

func load_game() -> bool:
	var d := saver.read()
	if d.is_empty():
		return false
	from_dict(d)
	return true

func apply_settings() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))
	apply_settings()

func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if d is Dictionary:
			for k in settings:
				if d.has(k):
					settings[k] = d[k]

## Vida e progresso das vilas: passeios e conversas, felicidade, estágios e pedidos dos moradores.
class_name VillageLife
extends Node

## Cada estágio pede metas; alcançá-lo dá recompensa e um bônus permanente.
const STAGES := [
	{"name": "Acampamento", "needs": {}, "bonus": ""},
	{"name": "Povoado", "needs": {"pop": 4, "house": 1, "farm": 1}, "reward": {"wood": 80, "food": 60}, "bonus": "Coleta +5%"},
	{"name": "Aldeia", "needs": {"pop": 7, "house": 3, "sawmill": 1, "hall": 2}, "reward": {"stone": 120, "gold": 40}, "bonus": "Coleta +10%"},
	{"name": "Vila", "needs": {"pop": 11, "hall": 3, "barracks": 1, "tavern": 1, "towers": 3, "mood": 55}, "reward": {"iron": 40, "gold": 80}, "bonus": "Coleta +15% e resistência +10%"},
	{"name": "Vila fortificada", "needs": {"pop": 16, "hall": 5, "market": 1, "blacksmith": 1, "towers": 5, "wall": 12}, "reward": {"iron": 80, "gold": 150}, "bonus": "Coleta +20% e resistência +20%"},
	{"name": "Cidade", "needs": {"pop": 23, "hall": 7, "towers": 8, "house": 7, "mood": 65}, "reward": {"iron": 150, "gold": 300}, "bonus": "Coleta +25% e resistência +30%"},
	{"name": "Capital do reino", "needs": {"pop": 32, "hall": 9, "barracks": 2, "towers": 12, "mood": 75}, "reward": {"gold": 800}, "bonus": "Coleta +30% e resistência +40%"},
]
const SLOTS := [0, 0, 0, 0, 0, 0, 0] ## vagas extras por estágio (hoje as vagas vêm só das casas)
const TOUGH := [0.0, 0.0, 0.0, 0.1, 0.2, 0.3, 0.4]
const NAMES := ["Anselmo", "Beatriz", "Caio", "Dalva", "Elias", "Flora", "Gaspar", "Helena", "Inácio", "Joana", "Lauro", "Marta", "Nuno", "Olívia", "Pedro", "Rute", "Saulo", "Teresa", "Ulisses", "Vera", "Bento", "Celeste", "Duarte", "Íris"]
const REQUESTS := [
	{"kind": "give", "what": "wood", "need": 60, "text": "Madeira para consertar telhados"},
	{"kind": "give", "what": "stone", "need": 50, "text": "Pedra para calçar a rua"},
	{"kind": "give", "what": "food", "need": 60, "text": "Comida para o festival"},
	{"kind": "give", "what": "iron", "need": 15, "text": "Ferro para ferramentas novas"},
	{"kind": "fish", "need": 3, "text": "Pesque para o jantar"},
	{"kind": "kill", "need": 12, "text": "Acabe com os monstros da região"},
	{"kind": "talk", "need": 4, "text": "Converse com os moradores"},
	{"kind": "build", "need": 2, "text": "Erga novas construções"},
	{"kind": "poi", "need": 1, "text": "Traga notícias de um local distante"},
]
## O explorador é o prefeito: o título sobe com o estágio da vila e abre vagas de decretos.
const TITLES := ["Líder do acampamento", "Chefe do povoado", "Prefeito da aldeia", "Prefeito", "Governador", "Grão-governador", "Lorde do reino"]
const DECREES := {
	"taxes": {"name": "Impostos", "text": "Cada morador paga ouro durante o dia. Felicidade -8.", "stage": 0, "mood": -8.0},
	"effort": {"name": "Mutirão", "text": "Coleta e fazendas +15%. Felicidade -5.", "stage": 0, "mood": -5.0},
	"doors": {"name": "Portas abertas", "text": "Moradores chamados chegam 40% mais rápido. Felicidade +3.", "stage": 1, "mood": 3.0},
	"feast": {"name": "Festa na praça", "text": "Gasta 1 de comida a cada 4 s de dia. Felicidade +12.", "stage": 1, "mood": 12.0},
	"watch": {"name": "Guarda noturna", "text": "Torres +15% de dano à noite. Felicidade -3.", "stage": 2, "mood": -3.0},
	"craft": {"name": "Guildas de ofício", "text": "Obras e melhorias 20% mais baratas. Felicidade -2.", "stage": 3, "mood": -2.0},
}

var world: World
var requests: Array = []
var ask_timer := 25.0
var social := 2.0
var slow := 0.0

func _ready() -> void:
	Events.progress.connect(_on_progress)
	Events.enemy_killed.connect(_on_kill)
	Events.night_ended.connect(_on_night_ended)

func _on_kill(_a = null, _b = null, _c = null) -> void:
	_on_progress("kill", 1)

func _on_night_ended(report: Dictionary) -> void:
	for v in world.villages.list:
		v.memory = clampf(v.memory + (8.0 if report.victory else -22.0), -30.0, 16.0)

func tick(delta: float) -> void:
	for u in world.units.list:
		u.cheer = maxf(0.0, u.cheer - delta)
	social -= delta
	if social <= 0.0 and not world.is_night:
		social = 1.1
		_socialize()
	slow -= delta
	if slow <= 0.0:
		slow = 1.0
		for v in world.villages.list:
			if v.standing():
				_update_mood(v)
				_check_stage(v)
				_market(v)
				_decree_tick(v)
	if requests.size() < 3 and not world.is_night:
		ask_timer -= delta
		if ask_timer <= 0.0:
			ask_timer = 50.0
			_new_request()

# ---------- felicidade ----------
func mood_parts(v: Village) -> Array:
	var pop := maxi(1, world.villages.population())
	var own := world.villages.population(v)
	var t := level_of(v, "tavern")
	var out := [["Vida simples", 38.0],
		["Comida guardada", clampf(Game.stock.get_amount("food") * 1.6 / pop, 0.0, 16.0)],
		["Moradia livre", 6.0] if own < v.housing else ["Casas lotadas", -6.0],
		["Taverna", 10.0 + 1.5 * t if t > 0 else 0.0],
		["Templo", 8.0 if level_of(v, "temple") > 0 else 0.0],
		["Beleza da vila", v.stage * 2.5],
		["Defesas", minf(8.0, 2.0 * towers(v))],
		["Últimas noites", v.memory],
		["Sua atenção", v.goodwill]]
	for id in v.decrees:
		out.append(["Decreto: " + DECREES[id].name, DECREES[id].mood])
	return out.filter(func(p): return absf(p[1]) >= 0.5)

func _update_mood(v: Village) -> void:
	v.goodwill = maxf(0.0, v.goodwill - 0.02)
	v.memory = move_toward(v.memory, 0.0, 0.02)
	var goal := 0.0
	for p in mood_parts(v):
		goal += p[1]
	v.mood = move_toward(v.mood, clampf(goal, 0.0, 100.0), 0.6)

static func mood_name(m: float) -> String:
	return "Revoltados" if m < 25 else ("Tristes" if m < 42 else ("Tranquilos" if m < 60 else ("Felizes" if m < 80 else "Radiantes")))

## Multiplicadores usados por coleta e crescimento.
func work_bonus(v: Village) -> float:
	return lerpf(0.85, 1.2, v.mood / 100.0) * (1.0 + 0.05 * v.stage) * (1.15 if v and v.decrees.has("effort") else 1.0) if v else 1.0

func growth_bonus(v: Village) -> float:
	return lerpf(0.55, 1.6, v.mood / 100.0)

func level_of(v: Village, id: String) -> int:
	var n := 0
	for b in world.buildings.list:
		if b.village == v and b.data.id == id and b.working():
			n = maxi(n, b.level)
	return n

func towers(v: Village) -> int:
	var n := 0
	for b in world.buildings.list:
		if b.village == v and b.data.is_tower() and b.working():
			n += 1
	return n

# ---------- estágios ----------
func have(v: Village, need: String) -> int:
	match need:
		"pop": return world.villages.population(v)
		"hall": return v.hall.level if v.hall else 0
		"towers": return towers(v)
		"mood": return int(v.mood)
	var n := 0
	for b in world.buildings.list:
		if b.village == v and b.data.id == need and b.working():
			n += 1
	return n

static func need_name(need: String) -> String:
	var fixed := {"pop": "Habitantes", "hall": "Nível do Centro", "towers": "Torres", "mood": "Felicidade"}
	return fixed[need] if fixed.has(need) else Db.buildings[need].display_name

func next_stage(v: Village) -> Dictionary:
	return STAGES[v.stage + 1] if v.stage + 1 < STAGES.size() else {}

func _check_stage(v: Village) -> void:
	var s := next_stage(v)
	if s.is_empty():
		return
	for k in s.needs:
		if have(v, k) < s.needs[k]:
			return
	var health := {}
	for b in world.buildings.list:
		if b.village == v:
			health[b] = b.hp / b.max_hp()
	v.stage += 1
	for b in health:
		b.hp = health[b] * b.max_hp()
	for k in s.reward:
		Game.stock.add(k, s.reward[k])
	Game.stats.gain_xp(40 * v.stage)
	Game.best_stage = maxi(Game.best_stage, v.stage)
	world.villages.recount()
	world.villages.decorate_stage(v)
	Sound.play("victory")
	var colors := [Color("ffe27a"), Color("ff8a6a"), Color("9be8ff")]
	for a in 6:
		world.fx.burst(v.hall.position + Vector2(cos(a) * 70, sin(a) * 40 - 30), colors[a % 3], 14)
	for u in world.units.list:
		if u.village == v and u.data.civilian and u.sheltered_in == null:
			u.pose = "wave"
			u.pose_time = -1.5
	Events.message.emit("%s agora é: %s!" % [v.name, s.name])
	Game.check_milestones()

# ---------- prefeitura ----------
static func title(v: Village) -> String:
	return TITLES[clampi(v.stage, 0, TITLES.size() - 1)]

## Quantos decretos o prefeito pode manter ao mesmo tempo.
static func decree_slots(v: Village) -> int:
	return 1 + (1 if v.stage >= 3 else 0) + (1 if v.stage >= 5 else 0)

func decree_error(v: Village, id: String) -> String:
	if v.decrees.has(id):
		return ""
	if v.stage < DECREES[id].stage:
		return "Exige a vila em: %s" % STAGES[DECREES[id].stage].name
	if v.decrees.size() >= decree_slots(v):
		return "Sem vaga de decreto: revogue um ou faça a vila crescer"
	return ""

## Liga ou revoga um decreto.
func toggle_decree(v: Village, id: String) -> String:
	if v.decrees.has(id):
		v.decrees.erase(id)
		Events.message.emit("Decreto revogado: %s." % DECREES[id].name)
		return ""
	var err := decree_error(v, id)
	if err != "":
		return err
	v.decrees.append(id)
	Sound.play("upgrade")
	Events.message.emit("Novo decreto em %s: %s." % [v.name, DECREES[id].name])
	return ""

## Discurso na praça: uma vez por dia, anima a vila e reúne os moradores.
func speech_error(v: Village) -> String:
	if world.is_night:
		return "Ninguém vem à praça à noite"
	if v.speech_day == Game.wave:
		return "Já discursou hoje"
	return ""

func speech(v: Village) -> String:
	var err := speech_error(v)
	if err != "":
		return err
	v.speech_day = Game.wave
	v.goodwill = minf(v.goodwill + 10.0 + 2.0 * v.stage, 24.0)
	for u in world.units.list:
		if u.village == v and u.data.civilian and u.sheltered_in == null:
			u.cheer = 40.0
			u.pose = "wave"
			u.pose_time = -1.0
	world.fx.ring(v.hall.position, 90.0, Color("ffe27a"))
	Sound.play("victory")
	Events.message.emit("%s discursa na praça de %s. Os moradores trabalham com mais vontade!" % [Game.look.name, v.name])
	return ""

func _decree_tick(v: Village) -> void:
	if world.is_night:
		return
	if v.decrees.has("taxes"):
		v.taxes += world.villages.population(v) * 0.03
		if v.taxes >= 5.0:
			var n := int(v.taxes)
			v.taxes -= n
			Game.stock.add("gold", n)
			world.fx.text(v.hall.position + Vector2(0, -90), "+%d Ouro (impostos)" % n, Color("ffe27a"))
	if v.decrees.has("feast") and int(Time.get_ticks_msec() / 1000) % 4 == 0:
		if not Game.stock.pay({"food": 1}):
			v.decrees.erase("feast")
			Events.message.emit("Acabou a comida: a festa na praça terminou.")

# ---------- mercado ----------
func _market(v: Village) -> void:
	var lvl := level_of(v, "market")
	if lvl > 0 and not world.is_night:
		v.coins += world.villages.population(v) * (0.012 + 0.004 * lvl)
		if v.coins >= 5.0:
			var n := int(v.coins)
			v.coins -= n
			Game.stock.add("gold", n)
			for b in world.buildings.list:
				if b.village == v and b.data.id == "market":
					world.fx.text(b.position + Vector2(0, -60), "+%d Ouro" % n, Color("ffe27a"))
					Sound.at("coin", b.position)

static func price(kind: String, level: int) -> int:
	return int({"wood": 7, "stone": 9, "food": 7, "iron": 22}[kind] * (1.0 + 0.08 * (level - 1)))

func sell(kind: String, level: int) -> String:
	if not Game.stock.pay({kind: 50}):
		return "Precisa de 50 de %s" % Db.items[kind].display_name.to_lower()
	Game.stock.add("gold", price(kind, level))
	Sound.play("coin")
	return ""

# ---------- pedidos ----------
func _new_request() -> void:
	var open := requests.map(func(r): return r.text)
	var pool := REQUESTS.filter(func(r): return not open.has(r.text) and (r.get("what", "") != "iron" or Game.best_stage >= 2) and (r.kind != "kill" or Game.wave > 1))
	if pool.is_empty():
		return
	var r: Dictionary = pool.pick_random().duplicate()
	var grow := 1.0 + 0.35 * Game.best_stage
	if r.kind in ["give", "kill"]:
		r.need = int(ceil(r.need * grow))
	r.have = 0
	r.gold = int(14 * grow)
	var folk := world.units.list.filter(func(u): return u.data.civilian)
	r.who = folk.pick_random().nick if not folk.is_empty() else "Conselho"
	requests.append(r)
	Events.message.emit("Pedido de %s: %s (V)" % [r.who, r.text.to_lower()])
	Sound.play("talk")

func _on_progress(kind: String, n: int) -> void:
	for r in requests.duplicate():
		if r.kind == kind:
			r.have = mini(r.need, r.have + n)
			if r.have >= r.need:
				finish(r)

func deliver(r: Dictionary) -> String:
	if not Game.stock.pay({r.what: r.need}):
		return "Falta: " + Game.stock.missing_text({r.what: r.need})
	finish(r)
	return ""

func finish(r: Dictionary) -> void:
	requests.erase(r)
	Game.stock.add("gold", r.gold)
	Game.stats.gain_xp(25)
	Game.requests_done += 1
	for v in world.villages.list:
		v.goodwill = minf(12.0, v.goodwill + 4.0)
	Sound.play("done")
	Events.message.emit("%s agradece! +%d Ouro" % [r.who, r.gold])
	Game.check_milestones()

# ---------- vida social ----------
func _socialize() -> void:
	var idle := world.units.idle_villagers().filter(func(u): return not u.selected and u.path_i >= u.path.size() and u.sheltered_in == null and u.pose != "wave")
	if idle.is_empty():
		return
	var u: Unit = idle.pick_random()
	var hero := world.units.hero
	if hero.alive and hero.grid_pos.distance_to(u.grid_pos) < 3.0 and randf() < 0.5:
		u.face(hero.grid_pos - u.grid_pos)
		u.pose = "wave"
		u.pose_time = 0.0
		return
	var roll := randf()
	var pals := idle.filter(func(o): return o != u and o.village == u.village and o.grid_pos.distance_to(u.grid_pos) < 9.0)
	if roll < 0.35 and not pals.is_empty():
		var o: Unit = pals.pick_random()
		u.pose = ""
		if o.grid_pos.distance_to(u.grid_pos) < 2.2:
			u.face(o.grid_pos - u.grid_pos)
			o.face(u.grid_pos - o.grid_pos)
			world.fx.say(u, ["Bom dia!", "Viu o lago?", "Que sol!", "E a colheita?", "Haha!", "Dormiu bem?"].pick_random(), 1.8)
			o.pose = "wave"
			o.pose_time = 0.0
		else:
			_stroll(u, o.cell() + Vector2i(1, 0))
	elif u.village and u.village.standing():
		u.pose = ""
		_stroll(u, Vector2i(u.village.center()) + Vector2i(randi_range(-5, 6), randi_range(3, 7)))

func _stroll(u: Unit, c: Vector2i) -> void:
	u.set_path(world.find_path(u.cell(), world.free_near(c)))

func line_for(u: Unit) -> String:
	var v := u.village
	for r in requests:
		if r.who == u.nick:
			return r.text + "?"
	var options: Array = []
	if Game.stock.get_amount("food") < 25:
		options.append("Estamos quase sem comida...")
	if world.villages.population(v) >= v.housing:
		options.append("Faltam casas para mais gente.")
	if v.mood < 42:
		options.append("O povo anda desanimado.")
	if towers(v) < 2:
		options.append("Mais uma torre me faria dormir melhor.")
	if world.time_left < 60.0:
		options.append("Já vai escurecer. Cuidado!")
	if u.job == Unit.Job.GATHER:
		options.append({"wood": "Esta árvore é das boas!", "food": "Frutas fresquinhas!", "gold": "Olha como brilha!"}.get(u.res_kind, "Pedra dura, braço forte!"))
	elif u.job == Unit.Job.FARM:
		options.append("A terra está generosa.")
	elif u.job == Unit.Job.BUILD:
		options.append("Logo fica pronto!")
	else:
		options.append("Tem trabalho para mim?")
	if v.mood >= 60:
		options.append("Nunca vivi num lugar tão bom!")
	options.append("Que bom ver você, %s!" % Game.look.name)
	return options.pick_random()

func to_dict() -> Dictionary:
	return {"requests": requests, "villages": world.villages.list.map(func(v): return {"mood": v.mood, "stage": v.stage, "goodwill": v.goodwill, "memory": v.memory, "decrees": v.decrees, "speech": v.speech_day})}

func from_dict(d: Dictionary) -> void:
	requests = []
	for r in d.get("requests", []):
		if r is Dictionary and r.has_all(["kind", "need", "have", "text", "gold", "who"]):
			for k in ["need", "have", "gold"]:
				r[k] = int(r[k])
			requests.append(r)
	var saved: Array = d.get("villages", [])
	for i in mini(saved.size(), world.villages.list.size()):
		var v: Village = world.villages.list[i]
		v.mood = float(saved[i].get("mood", 50))
		v.stage = clampi(int(saved[i].get("stage", 0)), 0, STAGES.size() - 1)
		v.goodwill = float(saved[i].get("goodwill", 0))
		v.memory = float(saved[i].get("memory", 0))
		v.decrees.clear()
		for id in saved[i].get("decrees", []):
			if DECREES.has(str(id)) and not v.decrees.has(str(id)):
				v.decrees.append(str(id))
		v.speech_day = int(saved[i].get("speech", -1))
		world.villages.decorate_stage(v)
	world.villages.recount()

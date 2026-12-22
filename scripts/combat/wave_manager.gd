## Geração escalável de ondas e controle do surgimento.
class_name WaveManager
extends Node

const MAX_ALIVE := 160
const MODIFIERS := {
	"horde": {"name": "Horda", "text": "Mais inimigos, porém frágeis"},
	"swift": {"name": "Ventania", "text": "Inimigos 25% mais rápidos"},
	"armored": {"name": "Couraçados", "text": "+4 de armadura (use magia)"},
	"bloodmoon": {"name": "Lua de Sangue", "text": "Mais dano, recompensa maior"},
}
const SIDES := {"Norte": -PI * 0.75, "Leste": -PI * 0.25, "Sul": PI * 0.25, "Oeste": PI * 0.75}
const BOSSES := ["black_knight", "elder_golem", "lich", "dragon"]

var world: World
var queue: Array = []
var plan: Dictionary = {}
var timer := 0.0
var running := false
var leva := 0 ## leva atual da noite, a partir de 1
var pending := 0 ## quantos ainda faltam surgir nesta leva
var packs := 0 ## bandos já soltos nesta noite (alterna os lados)

## Determinístico por onda: a tela de preparação mostra exatamente o que virá.
static func make_plan(wave: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * wave + 13
	var mods: Array = []
	if wave >= 6 and wave % 3 == 0:
		var keys := MODIFIERS.keys()
		mods.append(keys[rng.randi() % keys.size()])
		if wave >= 24:
			var second: String = keys[rng.randi() % keys.size()]
			if not mods.has(second):
				mods.append(second)
	# torres baratas: em compensação, mais monstros, divididos em levas
	var budget := (27.0 + 9.0 * wave + 0.2 * wave * wave) * 1.7
	if mods.has("horde"):
		budget *= 1.35
	var pool: Array = []
	for id in Db.enemies:
		var d: EnemyData = Db.enemies[id]
		if not d.boss and d.min_wave <= wave:
			pool.append(d)
	pool.sort_custom(func(a, b): return a.id < b.id)
	var units: Array = []
	var guard := 0
	while budget >= 2.0 and units.size() < 400 and guard < 2000:
		guard += 1
		var d: EnemyData = pool[rng.randi() % pool.size()]
		if d.cost <= budget:
			units.append(d.id)
			budget -= d.cost
	if wave % 5 == 0:
		for i in 1 + wave / 25:
			units.append(BOSSES[(wave / 5 - 1 + i) % 4])
	var sides := SIDES.keys()
	var n_sides := clampi(2 + (wave - 1) / 4, 2, 4) # desde a primeira noite, mais de uma frente
	var start_side := rng.randi() % 4
	var chosen: Array = []
	for i in n_sides:
		chosen.append(sides[(start_side + i) % 4])
	# monstros chegam em bandos: vários de uma vez pelo mesmo lado
	var pack := clampi(6 + wave / 2, 6, 14)
	return {"wave": wave, "waves": mini(4, 2 + wave / 6), "pack": pack, "units": units, "mods": mods, "sides": chosen,
		"hp_mult": (1.15 + 0.07 * (wave - 1)) * (0.7 if mods.has("horde") else 1.0),
		"dmg_mult": (1.1 + 0.045 * (wave - 1)) * (1.3 if mods.has("bloodmoon") else 1.0),
		"speed_mult": 1.25 if mods.has("swift") else 1.0,
		"armor": 4.0 if mods.has("armored") else 0.0,
		"reward_mult": 1.5 if mods.has("bloodmoon") else 1.0}

## Divide a onda entre as vilas de pé; a capital recebe sempre a maior parte.
func start(wave: int) -> void:
	plan = make_plan(wave)
	queue = []
	var targets := world.villages.list.filter(func(v): return v.standing())
	var i := 0
	for id in plan.units:
		var v: Village = targets[0]
		if targets.size() > 1 and i % 5 < 2 and not Db.enemies[id].boss:
			v = targets[1 + (i / 5) % (targets.size() - 1)]
		queue.append([id, v])
		i += 1
	timer = 2.0
	running = true
	leva = 1
	packs = 0
	pending = _leva_size()

func _leva_size() -> int:
	return ceili(float(queue.size()) / maxi(1, plan.waves - leva + 1))

func tick(delta: float) -> void:
	if not running:
		return
	timer -= delta
	if pending <= 0 and not queue.is_empty():
		# respiro: a próxima leva vem depois de 14 s, ou logo que o campo estiver limpo
		if world.enemies.raiders() == 0:
			timer = minf(timer, 4.0)
		if timer <= 0.0:
			leva += 1
			pending = _leva_size()
			Sound.play("bell")
			Events.message.emit("Leva %d de %d!" % [leva, plan.waves])
		return
	if timer <= 0.0 and not queue.is_empty() and world.enemies.raiders() < MAX_ALIVE:
		# um bando inteiro surge junto, do mesmo lado, e o próximo vem em poucos segundos
		timer = 3.5
		var side: String = plan.sides[packs % plan.sides.size()]
		packs += 1
		var spread := randf_range(-0.12, 0.12)
		for k in mini(int(plan.get("pack", 1)), pending):
			if queue.is_empty() or world.enemies.raiders() >= MAX_ALIVE:
				break
			pending -= 1
			var entry: Array = queue.pop_front()
			var v: Village = entry[1]
			if not v.standing():
				v = world.villages.capital()
			var base := world.villages.spawn_point(v, SIDES[side] + spread)
			var at := base + Vector2(randf_range(-1.2, 1.2), randf_range(-1.2, 1.2))
			if world.is_solid(Vector2i(at.floor())) or not v.flow.reaches(Vector2i(at.floor())):
				at = base
			var e := world.enemies.spawn(entry[0], at, plan.hp_mult, plan.dmg_mult, plan.speed_mult, plan.armor)
			e.village = v
		if pending <= 0:
			timer = 14.0

func finished() -> bool:
	return running and queue.is_empty() and world.enemies.raiders() == 0

func stop() -> void:
	running = false
	queue.clear()

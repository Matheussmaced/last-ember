## Vilas: fundação, moradores que chegam com as casas, abrigo noturno e rotas dos invasores.
class_name VillageManager
extends Node

const GROWTH_TIME := 14.0
const FOOD_PER_VILLAGER := 15
const STARTERS := 4
const SETTLERS := 2
const NAMES := ["Brasaforte", "Pedravale", "Ventobravo", "Lumiar", "Corvoalto", "Salgueiral", "Ferronegro", "Alvorada", "Monteclaro"]
## Enfeites da praça: [sprite, deslocamento a partir da célula do Centro]
const DECOR := [["well", Vector2i(1, 6)], ["stall_red", Vector2i(-2, 4)], ["stall_blue", Vector2i(4, 6)], ["lamp", Vector2i(-1, 5)], ["lamp", Vector2i(5, 4)], ["lamp", Vector2i(4, -1)], ["barrels", Vector2i(-2, 0)], ["sign", Vector2i(6, 6)]]
var world: World
var list: Array[Village] = []
var shelter_on := true
var roads_ready := false

func capital() -> Village:
	return list[0] if not list.is_empty() else null

func nearest(p: Vector2) -> Village:
	var best: Village = null
	var bd := INF
	for v in list:
		var d := v.center().distance_squared_to(p)
		if d < bd:
			bd = d
			best = v
	return best

func found(hall: Building) -> void:
	var v := Village.new()
	v.id = list.size()
	v.name = NAMES[list.size() % NAMES.size()]
	v.hall = hall
	v.capital = list.is_empty()
	hall.village = v
	list.append(v)

func on_built(b: Building, silent: bool) -> void:
	recount()
	if b.data.id == "town_hall":
		_pave(b)
		_decorate(b.village)
		world.exploration.reveal(b.center(), 16.0)
		if not silent and not b.village.capital:
			for k in SETTLERS:
				world.units.spawn("villager", world.free_near(b.cell + Vector2i(k, 5)), b.village)
			Events.message.emit("Nova vila fundada: %s!" % b.village.name)
			Game.stats.gain_xp(120)
			Game.villages_founded += 1
			Game.check_milestones()
	elif roads_ready and not b.data.id in ["wall", "gate"]:
		road_to(b)
		world.refresh_ground()

func _pave(b: Building) -> void:
	for y in range(-3, 8):
		for x in range(-3, 8):
			var c := b.cell + Vector2i(x, y)
			if Vector2(x - 1.5, y - 2.0).length() < 5.2 + 0.5 * sin(x * 2.0 + y) and MapGenerator.inside(c) and not world.map.tile(c) in [MapGenerator.T.WATER, MapGenerator.T.BRIDGE] and not world.map.cliffs.has(c):
				world.map.put(c, MapGenerator.T.COBBLE)
	world.refresh_ground()

## Enfeites que chegam com cada estágio da vila.
const STAGE_DECOR := [[], [["campfire", Vector2i(2, 7)], ["flowers", Vector2i(-1, 7)], ["flowers", Vector2i(5, 1)]],
	[["lamp", Vector2i(-3, 2)], ["shrub", Vector2i(5, -1)], ["shrub", Vector2i(-2, 6)], ["barrels", Vector2i(6, 3)]],
	[["stall_red", Vector2i(6, 1)], ["lamp", Vector2i(1, 8)], ["flowers", Vector2i(3, -2)], ["flowers", Vector2i(0, -2)]],
	[["lamp", Vector2i(-3, -2)], ["lamp", Vector2i(7, -2)], ["stall_blue", Vector2i(-4, 4)], ["shrub", Vector2i(4, 8)]],
	[["well", Vector2i(7, 5)], ["lamp", Vector2i(8, 3)], ["flowers", Vector2i(-3, 7)], ["stall_red", Vector2i(-1, 9)]],
	[["crystal", Vector2i(-4, -1)], ["lamp", Vector2i(3, 10)], ["flowers", Vector2i(8, 8)], ["flowers", Vector2i(-4, 8)]]]

func decorate_stage(v: Village) -> void:
	while v.decorated < v.stage:
		v.decorated += 1
		_place_decor(v, STAGE_DECOR[v.decorated])

func _decorate(v: Village) -> void:
	_place_decor(v, DECOR)

func _place_decor(v: Village, items: Array) -> void:
	for d in items:
		var c: Vector2i = v.hall.cell + d[1]
		var s := Sprite2D.new()
		Db.dress(s, d[0])
		s.position = Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5))
		s.set_meta("cell", c)
		s.set_meta("solid", d[0] != "flowers")
		if d[0] in ["lamp", "campfire"]:
			var l := PointLight2D.new()
			l.texture = Db.tex("light")
			l.color = Color(1.0, 0.76, 0.42)
			l.position = Vector2(6, -32) if d[0] == "lamp" else Vector2(0, -8)
			l.texture_scale = 1.5
			l.enabled = false
			s.add_child(l)
		world.entities.add_child(s)
		v.decor.append(s)
	refresh_decor(v)

func refresh_decor(v: Village) -> void:
	for s in v.decor:
		var c: Vector2i = s.get_meta("cell")
		var covered: bool = world.buildings.occupied.has(c) or world.nodes.has(c) or world.map.cliffs.has(c) or world.map.tile(c) == MapGenerator.T.WATER
		if s.visible == covered or not s.has_meta("placed"):
			s.set_meta("placed", true)
			s.visible = not covered
			if s.get_meta("solid"):
				world.block_prop(c, not covered)

## Liga a construção à praça com uma estrada de terra.
func road_to(b: Building) -> void:
	if b.village == null or b.village.hall == b:
		return
	var door := world.free_near(b.cell + Vector2i(b.data.size / 2, b.data.size))
	var p := world.find_path(door, world.free_near(b.village.hall.cell + Vector2i(1, 4)))
	if p.size() > 40:
		return
	for q in p:
		var c := Vector2i(q)
		if world.map.tile(c) in [MapGenerator.T.PATH, MapGenerator.T.COBBLE, MapGenerator.T.BRIDGE, MapGenerator.T.WATER]:
			return # encontrou a malha que já existe
		world.map.put(c, MapGenerator.T.PATH)

func recount() -> void:
	for v in list:
		v.housing = 0
		v.barracks_level = 0
	for b in world.buildings.list:
		if b.village and b.working():
			if b.data.housing > 0:
				b.village.housing += b.data.housing + b.data.housing_per_level * (b.level - 1)
			if b.data.id == "barracks":
				b.village.barracks_level = maxi(b.village.barracks_level, b.level)
	for v in list:
		v.housing += VillageLife.SLOTS[v.stage]
		refresh_decor(v)

func population(v: Village = null) -> int:
	var n := 0
	for u in world.units.list:
		# heróis promovidos não ocupam moradia
		if not u.is_hero and u.champ.is_empty() and (v == null or u.village == v):
			n += 1
	return n

func queued(v: Village) -> int:
	var n := 0
	for b in world.buildings.list:
		if b.village == v:
			n += b.queue.size()
	return n

func total_housing() -> int:
	var n := 0
	for v in list:
		n += v.housing
	return n

func tick(delta: float) -> void:
	for v in list:
		if not v.standing():
			continue
		if not world.is_night and population(v) + queued(v) < v.housing and population() < World.MAX_POPULATION and Game.stock.get_amount("food") >= FOOD_PER_VILLAGER:
			v.growth += delta
			if v.growth >= GROWTH_TIME / world.life.growth_bonus(v):
				v.growth = 0.0
				Game.stock.pay({"food": FOOD_PER_VILLAGER})
				var u := world.units.spawn("villager", world.free_near(v.hall.cell + Vector2i(1, 4)), v)
				Sound.at("villager", u.position)
				world.fx.text(u.position + Vector2(0, -50), "Novo morador!", Color("b8f08a"))
				Events.population_changed.emit()
		if world.is_night:
			v.flow.poll()
			v.flow_wait -= delta
			if v.flow_dirty and v.flow_wait <= 0.0 and not v.flow.busy():
				update_flow(v)

## Pontos finais do campo: a vila inteira custa mais para atravessar do que contornar.
func update_flow(v: Village, now := false) -> void:
	v.flow_dirty = false
	v.flow_wait = 0.8
	var w := FlowField.W
	var o := Vector2i(v.center()) - Vector2i(w / 2, w / 2)
	o = o.clamp(Vector2i.ZERO, Vector2i.ONE * (MapGenerator.SIZE - w))
	var cost := PackedInt32Array()
	cost.resize(w * w)
	for y in w:
		var row := (o.y + y) * MapGenerator.SIZE + o.x
		for x in w:
			cost[y * w + x] = 0 if world.terrain_block[row + x] else 1
	for b in world.buildings.list:
		if b.ruined:
			continue
		var c := 100 if b.is_site() else mini(100, 4 + int(b.hp / 25.0))
		for p in b.cells():
			var q := p - o
			if q.x >= 0 and q.y >= 0 and q.x < w and q.y < w:
				cost[q.y * w + q.x] = c
	var goals := PackedInt32Array()
	for p in v.hall.cells():
		var q := p - o
		goals.append(q.y * w + q.x)
	v.flow.origin = o
	v.flow.request(cost, goals, now)

## Célula alcançável na borda da janela, na direção pedida.
func spawn_point(v: Village, angle: float) -> Vector2:
	for k in 40:
		var a := angle + (k / 2 + k % 2) * 0.16 * (1 if k % 2 == 0 else -1)
		for r in [34.0, 31.0, 28.0, 25.0]:
			var c := Vector2i(v.center() + Vector2.from_angle(a) * r)
			if MapGenerator.inside(c) and v.flow.reaches(c) and not world.is_solid(c):
				return Vector2(c) + Vector2(0.5, 0.5)
	return Vector2(world.free_near(Vector2i(v.center()) + Vector2i(0, 20)))

func finish_tasks() -> void:
	for v in list:
		v.flow.finish()

func call_to_shelter() -> void:
	for u in world.units.list:
		if u.data.civilian:
			world.units.shelter(u)

func release_all() -> void:
	for u in world.units.list:
		if u.job == Unit.Job.SHELTER:
			world.units.leave_shelter(u)
	# nenhuma obra fica esquecida depois da noite
	for b in world.buildings.list:
		if b.is_site() and not world.units.list.any(func(u): return u.job == Unit.Job.BUILD and u.target == b):
			world.units.send_builders(b)

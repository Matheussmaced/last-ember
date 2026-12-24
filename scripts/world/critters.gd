## Bichos da vila (pacote "mundo vivo"): ovelhas perto das fazendas, galinhas entre as casas e patos na
## água perto do Centro. Só enfeite: não entram no save nem nas regras e usam um sorteio próprio.
class_name Critters
extends Node

const SPEED := {"novo_ovelha": 7.0, "novo_galinha": 11.0, "novo_pato": 6.0}
const MAX_PER_VILLAGE := 14
var world: World
var rng := RandomNumberGenerator.new()
## [{"s": Sprite2D, "id": String, "home": Vector2 (grade), "goal": Vector2, "wait": float, "pos": Vector2, "water": bool}]
var list: Array = []
var refresh_t := 0.0

func setup(w: World) -> void:
	world = w
	rng.seed = 7171
	Events.buildings_changed.connect(func(): refresh_t = 0.5)
	refresh_t = 0.2

func _want(v: Village) -> Array:
	var out := []
	for b in world.buildings.list:
		if b.village != v or b.progress < 1.0 or b.ruined:
			continue
		if b.data.id == "farm":
			for k in 2:
				out.append(["novo_ovelha", b.center(), false])
		elif b.data.id == "house" and out.size() < MAX_PER_VILLAGE:
			out.append(["novo_galinha", b.center(), false])
	var hall := Vector2(v.center())
	out.append(["novo_galinha", hall + Vector2(2, 3), false])
	var pond := _water_near(Vector2i(hall), 14)
	if pond.x >= 0:
		for k in 2:
			out.append(["novo_pato", Vector2(pond) + Vector2(0.5, 0.5), true])
	return out.slice(0, MAX_PER_VILLAGE)

func _water_near(c: Vector2i, r: int) -> Vector2i:
	for d in range(3, r):
		for k in 16:
			var p := c + Vector2i((Vector2.from_angle(k * TAU / 16.0) * d).round())
			if MapGenerator.inside(p) and world.map.tile(p) == MapGenerator.T.WATER:
				return p
	return Vector2i(-1, -1)

func _rebuild() -> void:
	for c in list:
		c.s.queue_free()
	list.clear()
	for v in world.villages.list:
		if v.hall == null or v.hall.ruined:
			continue
		for w in _want(v):
			var s := Sprite2D.new()
			world.entities.add_child(s)
			Db.dress(s, w[0])
			var at: Vector2 = w[1] + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
			if not _ok(at, w[2]):
				at = w[1]
			list.append({"s": s, "id": w[0], "home": w[1], "goal": at, "wait": rng.randf_range(0.0, 4.0), "pos": at, "water": w[2]})
			s.position = Iso.to_screen(at)

func _ok(g: Vector2, water: bool) -> bool:
	var c := Vector2i(g.floor())
	if not MapGenerator.inside(c):
		return false
	if water:
		return world.map.tile(c) == MapGenerator.T.WATER
	return not world.is_solid(c) and world.map.tile(c) != MapGenerator.T.WATER

func _process(delta: float) -> void:
	if world == null:
		return
	if refresh_t > 0.0:
		refresh_t -= delta
		if refresh_t <= 0.0:
			_rebuild()
	for c in list:
		var s: Sprite2D = c.s
		# de noite as galinhas e ovelhas se recolhem
		var hide: bool = world.is_night and not c.water
		s.visible = not hide
		if hide or not world.on_screen(s.position):
			continue
		if c.wait > 0.0:
			c.wait -= delta
			continue
		var to: Vector2 = c.goal - c.pos
		if to.length() < 0.05:
			c.wait = rng.randf_range(2.0, 7.0)
			var g: Vector2 = c.home + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
			if _ok(g, c.water):
				c.goal = g
			continue
		var step: float = SPEED[c.id] / 48.0 * delta
		c.pos += to.limit_length(step)
		s.position = Iso.to_screen(c.pos)
		var sx := to.x - to.y
		if absf(sx) > 0.01:
			s.flip_h = sx < 0.0

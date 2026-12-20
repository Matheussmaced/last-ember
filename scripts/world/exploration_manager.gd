## Névoa, descoberta de regiões, pontos de interesse e seus guardiões.
class_name ExplorationManager
extends Node2D

var world: World
var revealed := PackedByteArray()
var claimed: Array = []
## Locais cujos guardiões já foram vencidos.
var cleared: Array = []
var poi_sprites: Array = []
var fog_texture: ImageTexture
var changed := true
var version := 0

func setup(w: World) -> void:
	world = w
	revealed.resize(MapGenerator.SIZE * MapGenerator.SIZE)

func build_pois() -> void:
	for i in world.map.pois.size():
		var p: Dictionary = world.map.pois[i]
		var at: Vector2i = p.cell
		var s := _prop(p.kind, at)
		poi_sprites.append(s)
		if p.kind == "crystal":
			var l := PointLight2D.new()
			l.texture = Db.tex("light")
			l.color = Color(0.55, 0.5, 1.0)
			l.energy = 0.5
			l.position = Vector2(0, -30)
			l.texture_scale = 2.0
			s.add_child(l)
		if p.kind == "ruin":
			_prop("bones", at + Vector2i(2, 1))
		else:
			_prop("tent", at + Vector2i(-2, -1))
			_prop("campfire", at + Vector2i(2, 2))
	_refresh_pois()

func _prop(id: String, c: Vector2i) -> Sprite2D:
	var s := Sprite2D.new()
	Db.dress(s, id)
	s.position = Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5))
	world.entities.add_child(s)
	if id != "bones":
		world.block_prop(c, true)
	return s

func spawn_guards() -> void:
	for i in world.map.pois.size():
		if claimed.has(i) or cleared.has(i):
			continue
		var p: Dictionary = world.map.pois[i]
		for k in p.guards.size():
			var at := Vector2(world.free_near(p.cell + Vector2i(Vector2.from_angle(k * 2.1) * 2.2))) + Vector2(0.5, 0.5)
			var e := world.enemies.spawn(p.guards[k], at, 1.0 + 0.18 * p.level, 1.0 + 0.12 * p.level)
			e.camp = i

func guards_left(i: int) -> int:
	var n := 0
	for e in world.enemies.active:
		if e.camp == i:
			n += 1
	return n

func _refresh_pois() -> void:
	for i in poi_sprites.size():
		poi_sprites[i].modulate = Color(0.55, 0.55, 0.6) if claimed.has(i) else Color.WHITE

func is_revealed(c: Vector2i) -> bool:
	return MapGenerator.inside(c) and revealed[c.y * MapGenerator.SIZE + c.x] > 0

func reveal(g: Vector2, radius: float) -> void:
	var r := int(ceil(radius))
	var c := Vector2i(g)
	var r2 := radius * radius
	for y in range(maxi(0, c.y - r), mini(MapGenerator.SIZE, c.y + r + 1)):
		for x in range(maxi(0, c.x - r), mini(MapGenerator.SIZE, c.x + r + 1)):
			var i := y * MapGenerator.SIZE + x
			if revealed[i] == 0 and (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y) <= r2:
				revealed[i] = 255
				changed = true

func sync_texture() -> bool:
	if not changed:
		return false
	changed = false
	version += 1
	var img := Image.create_from_data(MapGenerator.SIZE, MapGenerator.SIZE, false, Image.FORMAT_L8, revealed)
	if fog_texture == null:
		fog_texture = ImageTexture.create_from_image(img)
	else:
		fog_texture.update(img)
	return true

func explored_fraction() -> float:
	return 1.0 - float(revealed.count(0)) / revealed.size()

## Chamado periodicamente para cada unidade.
func visit(u: Unit) -> void:
	reveal(u.grid_pos, 11.0 if u.is_hero else 7.0)
	var c := u.cell()
	if not MapGenerator.inside(c):
		return
	var r: int = world.map.region_map[c.y * MapGenerator.SIZE + c.x]
	if not Game.regions_found.has(r):
		Game.regions_found.append(r)
		Game.stats.gain_xp(50 + 30 * int(MapGenerator.REGIONS[r].level))
		Sound.play("discover")
		Events.message.emit("Região descoberta: %s" % MapGenerator.REGIONS[r].name)
		Game.check_milestones()

func nearby_poi(g: Vector2, dist := 2.6) -> int:
	for i in world.map.pois.size():
		if not claimed.has(i) and g.distance_to(Vector2(world.map.pois[i].cell) + Vector2(0.5, 0.5)) < dist:
			return i
	return -1

func claim(i: int) -> void:
	var left := guards_left(i)
	if left > 0:
		Sound.play("error")
		Events.message.emit("Derrote os guardiões primeiro (%d)" % left)
		return
	var p: Dictionary = world.map.pois[i]
	claimed.append(i)
	Events.progress.emit("poi", 1)
	var got := PackedStringArray()
	for id in p.loot:
		var n: int = p.loot[id]
		if ResourceStock.KINDS.has(id):
			Game.stock.add(id, n)
		elif Game.inventory.add(id, n) > 0:
			Events.message.emit("Mochila cheia: parte do tesouro se perdeu.")
		got.append("%d %s" % [n, Db.items[id].display_name])
	_refresh_pois()
	Game.stats.gain_xp(60 + 25 * int(p.level))
	Sound.play("treasure")
	world.fx.burst(poi_sprites[i].position, Color("ffe27a"), 30)
	Events.message.emit("%s: %s" % [p.name, ", ".join(got)])

func to_dict() -> Dictionary:
	var done := []
	for i in world.map.pois.size():
		if not claimed.has(i) and guards_left(i) == 0:
			done.append(i)
	return {"revealed": Marshalls.raw_to_base64(revealed.compress(FileAccess.COMPRESSION_DEFLATE)), "claimed": claimed, "cleared": done}

func from_dict(d: Dictionary) -> void:
	var raw := Marshalls.base64_to_raw(d.get("revealed", ""))
	if not raw.is_empty():
		raw = raw.decompress(revealed.size(), FileAccess.COMPRESSION_DEFLATE)
		if raw.size() == revealed.size():
			revealed = raw
	for k in ["claimed", "cleared"]:
		var a := []
		for i in d.get(k, []):
			a.append(int(i))
		set(k, a)
	changed = true

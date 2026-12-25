## Mapa em losango: terreno explorado, vilas, unidades e monstros. Clique move a câmera.
class_name Minimap
extends Control

const COLORS := ["6ba443", "3f7a35", "8f8a84", "3f7cc8", "c4935a", "66733f", "dcb878", "e6eef6", "a8a29a", "c8c0b0", "57495e"]
static var cache: ImageTexture
static var cache_key := ""
var world: World
var big := false
var timer := 0.0

func _init(w: World, px: Vector2, is_big := false) -> void:
	world = w
	big = is_big
	clip_contents = true
	custom_minimum_size = px
	size = px
	tooltip_text = "" if is_big else "Clique para mover a câmera"

func _refresh() -> void:
	var key := "%d|%d|%d" % [world.get_instance_id(), world.exploration.version, world.ground_version]
	if key == cache_key:
		return
	cache_key = key
	var n := MapGenerator.SIZE
	var lut := PackedByteArray()
	for c in COLORS + Biomes.minimap_colors():
		var k := Color(c)
		lut.append_array([k.r8, k.g8, k.b8])
	var data := PackedByteArray()
	data.resize(n * n / 4 * 3)
	var seen := world.exploration.revealed
	var tiles := world.map.tiles
	var o := 0
	for y in range(0, n, 2):
		for x in range(0, n, 2):
			var i := y * n + x
			if seen[i]:
				var t := tiles[i] * 3
				data[o] = lut[t]
				data[o + 1] = lut[t + 1]
				data[o + 2] = lut[t + 2]
			else:
				data[o] = 92
				data[o + 1] = 102
				data[o + 2] = 116
			o += 3
	cache = ImageTexture.create_from_image(Image.create_from_data(n / 2, n / 2, false, Image.FORMAT_RGB8, data))

## O mapa grande mostra tudo; o pequeno acompanha a câmera.
func _scale() -> float:
	return size.x / (MapGenerator.SIZE * 2.0 if big else 120.0)

func _origin() -> Vector2:
	return Vector2.ONE * MapGenerator.SIZE / 2.0 if big else Iso.to_grid(world.cam_pos)

## Célula do mapa -> ponto no controle.
func at(g: Vector2) -> Vector2:
	var s := _scale()
	var d := g - _origin()
	return Vector2((d.x - d.y) * s + size.x / 2.0, (d.x + d.y) * s / 2.0 + size.y / 2.0)

func _process(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		timer = 0.2
		_refresh()
		queue_redraw()

func _draw() -> void:
	if cache == null:
		_refresh()
	var s := _scale() * 2.0
	draw_rect(Rect2(Vector2.ZERO, size), Color8(92, 102, 116))
	draw_set_transform_matrix(Transform2D(Vector2(s, s / 2.0), Vector2(-s, s / 2.0), at(Vector2.ZERO)))
	draw_texture_rect(cache, Rect2(0, 0, MapGenerator.SIZE / 2.0, MapGenerator.SIZE / 2.0), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var ex := world.exploration
	for i in world.map.pois.size():
		var p: Dictionary = world.map.pois[i]
		if ex.is_revealed(p.cell):
			_dot(at(p.cell), Color("8a8492") if ex.claimed.has(i) else Color("ff70d8"), 3 if big else 2)
	if world.shrines:
		for k in world.shrines.cells.size():
			if ex.is_revealed(world.shrines.cells[k]):
				_dot(at(world.shrines.cells[k]), Color("ffb040") if Shrines.is_lit(k) else Color("7fb0ff"), 3 if big else 2)
	for e in world.enemies.active:
		if ex.is_revealed(Vector2i(e.grid_pos)) and e.camp < 0:
			_dot(at(e.grid_pos), Color("ff4a3a"), 2)
	for u in world.units.list:
		if u.visible:
			draw_rect(Rect2(at(u.grid_pos).round(), Vector2(2, 2)), Color("d8ffb0"))
	if world.routes.visible:
		for p in world.routes.paths:
			var line := PackedVector2Array()
			for g: Vector2 in p.points:
				line.append(at(g))
			if line.size() > 1:
				draw_polyline(line, Color("ff4a3a"), 1.0)
				_dot(line[0], Color("ff4a3a"), 3)
	for v in world.villages.list:
		_dot(at(v.center()), UITheme.GOLD if not v.hall.ruined else Color("8a3a3a"), 4)
	_dot(at(world.units.hero.grid_pos), Color.WHITE, 3)
	var a := at(Iso.to_grid(world.view.position))
	var b := at(Iso.to_grid(world.view.end))
	draw_rect(Rect2(a, b - a), Color(1, 1, 1, 0.8), false, 1.0)

func _dot(p: Vector2, c: Color, n: int) -> void:
	draw_rect(Rect2((p - Vector2.ONE * (n / 2.0 + 1.0)).round(), Vector2.ONE * (n + 2)), UITheme.INK)
	draw_rect(Rect2((p - Vector2.ONE * n / 2.0).round(), Vector2.ONE * n), c)

func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var s := _scale()
		var q: Vector2 = event.position - size / 2.0
		world.move_camera(Iso.to_screen(_origin() + Vector2(q.x / s + q.y * 2.0 / s, q.y * 2.0 / s - q.x / s) / 2.0))
		accept_event()

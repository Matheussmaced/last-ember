## Enfeites miúdos do chão dos biomas novos (lascas de cristal, folhas caídas, capim seco, cogumelinhos,
## lascas de gelo, seixos). Não são objetos: cada célula visível decide pelo próprio número se tem enfeite,
## e o nó só redesenha quando a câmera anda ou o terreno muda.
class_name BiomeDecor
extends Node2D

const DENSITY := 0.07
var world: World
var tex: Texture2D
var _key := ""

func setup(w: World) -> void:
	world = w
	tex = load("res://assets/biome_decor.png")
	z_index = -9
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(_delta: float) -> void:
	var vp := get_viewport()
	var xf := vp.get_canvas_transform()
	var key := "%s|%s|%d|%d" % [xf.origin.round(), xf.x.x, world.ground_version, world.buildings.list.size()]
	if key != _key:
		_key = key
		queue_redraw()

static func _h(x: int, y: int, k: int) -> float:
	var n := (x * 73856093) ^ (y * 19349663) ^ (k * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

func _draw() -> void:
	var vp := get_viewport()
	var view := vp.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	view = view.grow(40.0)
	# cantos da tela na grade: percorre só o losango visível
	var corners := [Iso.to_grid(view.position), Iso.to_grid(view.end), Iso.to_grid(Vector2(view.end.x, view.position.y)), Iso.to_grid(Vector2(view.position.x, view.end.y))]
	var lo := Vector2(INF, INF)
	var hi := -lo
	for c: Vector2 in corners:
		lo = lo.min(c)
		hi = hi.max(c)
	var x0 := maxi(0, int(lo.x))
	var y0 := maxi(0, int(lo.y))
	var x1 := mini(MapGenerator.SIZE - 1, int(hi.x) + 1)
	var y1 := mini(MapGenerator.SIZE - 1, int(hi.y) + 1)
	var map := world.map
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var hv := _h(x, y, 3)
			if hv > DENSITY:
				continue
			var t: int = map.tiles[y * MapGenerator.SIZE + x]
			if not Biomes.is_new(t):
				continue
			var c := Vector2i(x, y)
			if world.nodes.has(c) or map.cliffs.has(c) or world.buildings.occupied.has(c):
				continue
			var p := Iso.to_screen(Vector2(x + 0.2 + _h(x, y, 5) * 0.6, y + 0.2 + _h(x, y, 6) * 0.6)).round()
			if not view.has_point(p):
				continue
			var pick: Array = Biomes.INFO[t].decor
			var idx: int = pick[int(_h(x, y, 7) * pick.size()) % pick.size()]
			draw_texture_rect_region(tex, Rect2(p - Vector2(16, 27), Vector2(32, 32)), Rect2(idx * 32, 0, 32, 32))

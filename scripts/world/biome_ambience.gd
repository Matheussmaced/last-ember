## Ambientação dos biomas novos, no mesmo esquema de Ambience (grades que rolam com o tempo, só o que
## está na tela é desenhado): névoa colorida de cada bioma, folhas vermelhas caindo, poeira da savana e do
## cânion, esporos do brejo de cogumelos, pó de diamante e auroras na tundra, centelhas no bosque de cristal.
class_name BiomeAmbience
extends Node2D

const T := MapGenerator.T
var world: World
## true: camada que brilha (soma de luz, sem o escurecimento da noite).
var glow := false
var t := 0.0
var _acc := 0.0
var present := {}

func setup(w: World, is_glow: bool) -> void:
	world = w
	glow = is_glow
	z_index = 31
	if glow:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

func _process(delta: float) -> void:
	t += delta
	_acc += delta
	if _acc >= 1.0 / 30.0:
		_acc = 0.0
		queue_redraw()

static func _h(a: int, b: int, k: int) -> float:
	var n := (a * 73856093) ^ (b * 19349663) ^ (k * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

func _tile(p: Vector2) -> int:
	var g := Vector2i(Iso.to_grid(p).floor())
	if not MapGenerator.inside(g) or not world.exploration.is_revealed(g):
		return -1
	return world.map.tile(g)

func _grid(view: Rect2, size: float, vel: Vector2, n: int, fn: Callable) -> void:
	if n <= 0:
		return
	var shift := vel * t
	var x0 := int(floor((view.position.x - shift.x) / size)) - 1
	var y0 := int(floor((view.position.y - shift.y) / size)) - 1
	var x1 := int(ceil((view.end.x - shift.x) / size)) + 1
	var y1 := int(ceil((view.end.y - shift.y) / size)) + 1
	for gy in range(y0, y1):
		for gx in range(x0, x1):
			for k in n:
				var h := _h(gx, gy, k)
				var p := Vector2((gx + _h(gx, gy, k + 7)) * size, (gy + _h(gx, gy, k + 13)) * size) + shift
				fn.call(p, h)

func _has(kind: int) -> int:
	return 1 if present.has(kind) else 0

func _draw() -> void:
	if world == null:
		return
	var vp := get_viewport()
	var view := vp.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	present.clear()
	for j in 7:
		for i in 11:
			var tl := _tile(view.position + view.size * Vector2((i + 0.5) / 11.0, (j + 0.5) / 7.0))
			if Biomes.is_new(tl):
				present[tl] = true
	if present.is_empty():
		return
	var dark := world.darkness()
	if glow:
		_draw_glow(view, dark)
	else:
		_draw_air(view, dark)

func _draw_air(view: Rect2, dark: float) -> void:
	# névoa baixa com a cor de cada bioma
	_grid(view, 130.0, Vector2(5.0, 1.2), 1, func(p: Vector2, h: float) -> void:
		var tl := _tile(p)
		if not Biomes.is_new(tl) or h > 0.7:
			return
		var c: Color = Biomes.INFO[tl].haze
		draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 54.0 + h * 40.0 + sin(t * 0.6 + h * 7.0) * 6.0, c)
		draw_set_transform(Vector2.ZERO))
	# folhas vermelhas caindo na Floresta Rubra
	_grid(view, 80.0, Vector2(14.0, 22.0), _has(T.AUTUMN), func(p: Vector2, h: float) -> void:
		var r := t * 2.4 + h * 30.0
		p += Vector2(sin(r) * 9.0, sin(r * 1.6) * 3.0)
		if _tile(p) != T.AUTUMN:
			return
		var c: Color = [Color("c8401c"), Color("e06a20"), Color("eca030"), Color("9a2c18")][int(h * 1000.0) % 4]
		draw_rect(Rect2(p.floor(), Vector2(3, 2) if int(r) % 2 == 0 else Vector2(2, 2)), c))
	# poeira levada pelo vento na savana e no cânion
	_grid(view, 70.0, Vector2(46.0, 8.0), maxi(_has(T.SAVANNA), _has(T.CANYON)), func(p: Vector2, h: float) -> void:
		if h > 0.55:
			return
		p.y += sin(t * 1.7 + h * 20.0) * 4.0
		var tl := _tile(p)
		if tl != T.SAVANNA and tl != T.CANYON:
			return
		var c := Color(0.92, 0.82, 0.55, 0.55) if tl == T.SAVANNA else Color(0.85, 0.5, 0.35, 0.55)
		draw_rect(Rect2(p.floor(), Vector2(2, 1)), c)
		if h < 0.08:
			draw_rect(Rect2(p.floor() + Vector2(-5, 1), Vector2(4, 1)), Color(c, 0.3)))
	# neve fina e cristais de gelo soprando na tundra
	_grid(view, 52.0, Vector2(18.0, 24.0), _has(T.TUNDRA), func(p: Vector2, h: float) -> void:
		p.x += sin(t * 1.2 + h * 9.0) * 7.0
		if _tile(p) == T.TUNDRA:
			draw_rect(Rect2(p.floor(), Vector2(2, 2) if h > 0.7 else Vector2(1, 1)), Color(0.95, 0.98, 1.0, 0.8)))
	if dark > 0.5:
		return
	# de dia, esporos claros subindo no brejo de cogumelos
	_grid(view, 90.0, Vector2(2.0, -9.0), _has(T.FUNGAL), func(p: Vector2, h: float) -> void:
		p.x += sin(t * 0.8 + h * 15.0) * 6.0
		if _tile(p) == T.FUNGAL and h < 0.6:
			draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(0.9, 0.75, 0.95, 0.7) if h < 0.3 else Color(0.7, 1.0, 0.9, 0.7)))

func _draw_glow(view: Rect2, dark: float) -> void:
	var night := clampf((dark - 0.2) / 0.6, 0.0, 1.0)
	# centelhas de cristal: sobem devagar e piscam (de dia fracas, de noite fortes)
	_grid(view, 60.0, Vector2(1.5, -12.0), _has(T.CRYSTAL), func(p: Vector2, h: float) -> void:
		p.x += sin(t * 1.1 + h * 21.0) * 6.0
		if _tile(p) != T.CRYSTAL:
			return
		var a := maxf(0.0, sin(t * 2.6 + h * 40.0)) * (0.35 + 0.65 * night)
		if a <= 0.02:
			return
		var c := Color(0.45, 0.9, 1.0) if h < 0.5 else Color(0.8, 0.55, 1.0)
		draw_circle(p, 7.0, Color(c, 0.18 * a))
		draw_rect(Rect2(p.floor() - Vector2.ONE, Vector2(2, 2)), Color(c, a))
		if h < 0.12:
			draw_rect(Rect2(p.floor() + Vector2(-3, 0), Vector2(7, 1)), Color(c, a * 0.6))
			draw_rect(Rect2(p.floor() + Vector2(0, -3), Vector2(1, 7)), Color(c, a * 0.6)))
	# pó de diamante: pontos parados no gelo que cintilam ao sol e à lua
	_grid(view, 40.0, Vector2.ZERO, _has(T.TUNDRA), func(p: Vector2, h: float) -> void:
		if h > 0.5 or _tile(p) != T.TUNDRA:
			return
		var a := pow(maxf(0.0, sin(t * 1.9 + h * 60.0)), 8.0)
		if a > 0.05:
			draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(0.9, 0.97, 1.0, a))
			if a > 0.6:
				draw_rect(Rect2(p.floor() + Vector2(-1, 0), Vector2(3, 1)), Color(0.9, 0.97, 1.0, a * 0.5)))
	if night <= 0.0:
		return
	# esporos luminosos à noite no brejo de cogumelos
	_grid(view, 64.0, Vector2(2.0, -8.0), _has(T.FUNGAL), func(p: Vector2, h: float) -> void:
		var s := t * 0.4 + h * 20.0
		p += Vector2(sin(s) * 14.0, cos(s * 1.3) * 6.0)
		if _tile(p) != T.FUNGAL or h > 0.7:
			return
		var a := (0.4 + 0.6 * maxf(0.0, sin(t * 1.7 + h * 33.0))) * night
		var c := Color(0.45, 1.0, 0.85) if h < 0.35 else Color(0.95, 0.5, 0.9)
		draw_circle(p, 7.0, Color(c, 0.16 * a))
		draw_rect(Rect2(p.floor(), Vector2(2, 2)), Color(c, 0.8 * a)))
	# aurora: faixas verdes e violeta que ondulam sobre a tundra à noite
	if present.has(T.TUNDRA):
		_grid(view, 420.0, Vector2(6.0, 0.0), 1, func(p: Vector2, h: float) -> void:
			if h > 0.65:
				return
			var step := 5.0
			for i in 90:
				var x := p.x - 225.0 + i * step
				var wave := sin(x * 0.012 + t * 0.35 + h * 9.0) * 34.0 + sin(x * 0.031 - t * 0.6) * 10.0
				var y := p.y + wave
				if _tile(Vector2(x, y + 40.0)) != T.TUNDRA:
					continue
				var edge := sin(float(i) / 89.0 * PI)
				var pulse := 0.6 + 0.4 * sin(t * 0.9 + x * 0.02 + h * 5.0)
				var a := 0.28 * edge * pulse * night
				var len := 70.0 + 30.0 * sin(x * 0.02 + t * 0.5)
				draw_rect(Rect2(Vector2(x, y), Vector2(step, len * 0.45)), Color(0.3, 1.0, 0.6, a))
				draw_rect(Rect2(Vector2(x, y + len * 0.45), Vector2(step, len * 0.35)), Color(0.35, 0.8, 0.9, a * 0.7))
				draw_rect(Rect2(Vector2(x, y - len * 0.2), Vector2(step, len * 0.2)), Color(0.7, 0.4, 1.0, a * 0.6)))

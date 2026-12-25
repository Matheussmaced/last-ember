## Ambientação por bioma (pacote "mundo vivo"): neve, brasas, névoa, folhas ao vento, borboletas,
## vaga-lumes e sombras de nuvem. Nada disso é objeto: cada efeito é uma grade que rola com o tempo e
## só as células na tela são desenhadas. O terreno sob cada ponto decide o que aparece ali.
class_name Ambience
extends Node2D

var world: World
## true: desenha o que brilha (vaga-lumes, brasas), sem o escurecimento da noite.
var glow := false
var t := 0.0

func setup(w: World, is_glow: bool) -> void:
	world = w
	glow = is_glow
	z_index = 30
	if glow:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

var _acc := 0.0
## Terrenos presentes na tela (amostra grossa), para não varrer efeitos de biomas ausentes.
var present := {}

func _process(delta: float) -> void:
	t += delta
	_acc += delta
	if _acc >= 1.0 / 30.0:
		_acc = 0.0
		queue_redraw()

func _sample(view: Rect2) -> void:
	present.clear()
	for j in 7:
		for i in 11:
			var tl := _tile(view.position + view.size * Vector2((i + 0.5) / 11.0, (j + 0.5) / 7.0))
			if tl >= 0:
				present[tl] = true

static func _h(a: int, b: int, k: int) -> float:
	var n := (a * 73856093) ^ (b * 19349663) ^ (k * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

func _tile(p: Vector2) -> int:
	var g := Vector2i(Iso.to_grid(p).floor())
	if not MapGenerator.inside(g):
		return -1
	if not world.exploration.is_revealed(g):
		return -1
	return world.map.tile(g)

## Percorre uma grade de células de tamanho size que se desloca com a velocidade vel; cada célula tem n pontos.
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

func _draw() -> void:
	if world == null:
		return
	var vp := get_viewport()
	var view := vp.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	var dark := world.darkness()
	_sample(view)
	if glow:
		_draw_glow(view, dark)
	else:
		_draw_air(view, dark)

func _draw_air(view: Rect2, dark: float) -> void:
	# sombras de nuvem (de dia), grandes e lentas
	if dark < 0.6:
		var a := 0.07 * (1.0 - dark / 0.6)
		_grid(view, 520.0, Vector2(9.0, 4.0), 1, func(p: Vector2, h: float) -> void:
			if h < 0.45:
				draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
				draw_circle(Vector2.ZERO, 120.0 + h * 160.0, Color(0.05, 0.08, 0.12, a))
				draw_circle(Vector2(90, 30), 80.0 + h * 90.0, Color(0.05, 0.08, 0.12, a))
				draw_set_transform(Vector2.ZERO))
	# neve caindo nos picos gelados
	_grid(view, 46.0, Vector2(8.0, 31.0), 1 if present.has(MapGenerator.T.SNOW) else 0, func(p: Vector2, h: float) -> void:
		p.x += sin(t * 1.4 + h * 9.0) * 8.0
		if _tile(p) == MapGenerator.T.SNOW:
			var s := 2.5 if h > 0.6 else 1.5
			draw_rect(Rect2(p, Vector2(s, s)), Color(1, 1, 1, 0.85)))
	# névoa no pântano e nas terras de cinza
	_grid(view, 120.0, Vector2(6.0, 1.5), 1 if present.has(MapGenerator.T.MARSH) or present.has(MapGenerator.T.ASH) else 0, func(p: Vector2, h: float) -> void:
		var tl := _tile(p)
		if tl == MapGenerator.T.MARSH or tl == MapGenerator.T.ASH:
			var c := Color(0.75, 0.85, 0.8, 0.10) if tl == MapGenerator.T.MARSH else Color(0.45, 0.4, 0.5, 0.10)
			draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 50.0 + h * 40.0 + sin(t * 0.7 + h * 6.0) * 6.0, c)
			draw_set_transform(Vector2.ZERO))
	# peixes saltando na água
	_grid(view, 150.0, Vector2.ZERO, 1 if present.has(MapGenerator.T.WATER) else 0, func(p: Vector2, h: float) -> void:
		if h > 0.5:
			return
		var per := 5.0 + h * 6.0
		var k := fposmod(t + h * 31.0, per)
		if k > 0.9 or _tile(p) != MapGenerator.T.WATER:
			return
		var u := k / 0.9
		if u < 0.6:
			var v := u / 0.6
			var q := p + Vector2(v * 14.0, -sin(v * PI) * 12.0)
			draw_rect(Rect2(q - Vector2(4, 2), Vector2(8, 4)), Color("26384e"))
			draw_rect(Rect2(q - Vector2(3, 1), Vector2(6, 2)), Color("e8894a"))
		draw_set_transform(p + Vector2(14.0 if u > 0.6 else 0.0, 0), 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 2.0 + u * 10.0, 0.0, TAU, 16, Color(0.84, 0.95, 0.98, 1.0 - u), 1.0)
		draw_set_transform(Vector2.ZERO))
	# bandos de pássaros de dia, morcegos à noite
	_grid(view, 700.0, Vector2(70.0, -24.0) if dark < 0.5 else Vector2(-40.0, 18.0), 1, func(p: Vector2, h: float) -> void:
		if h > 0.3:
			return
		var bats := dark >= 0.5
		var col := Color(0.12, 0.1, 0.14, 0.85) if not bats else Color(0.16, 0.1, 0.2, 0.9)
		for i in 5:
			var o := Vector2(-i * 9.0, (i % 2) * 6.0 + i * 3.0) if not bats else Vector2(sin(t * 3.0 + i * 2.1) * 14.0 - i * 8.0, cos(t * 4.0 + i) * 8.0)
			var flap := sin(t * (11.0 if not bats else 18.0) + i * 1.3 + h * 20.0) * 2.5
			var q := p + o
			draw_line(q, q + Vector2(-4, -flap), col, 1.0)
			draw_line(q, q + Vector2(4, -flap), col, 1.0))
	# flocos de cinza caindo devagar nas terras profanas (de dia e de noite)
	_grid(view, 58.0, Vector2(-6.0, 18.0), 1 if present.has(MapGenerator.T.ASH) else 0, func(p: Vector2, h: float) -> void:
		if h > 0.55:
			return
		p.x += sin(t * 0.9 + h * 17.0) * 10.0
		if _tile(p) == MapGenerator.T.ASH:
			var c := Color(0.62, 0.58, 0.6, 0.7) if h < 0.4 else Color(0.32, 0.28, 0.3, 0.8)
			draw_rect(Rect2(p, Vector2(2, 1) if int(t * 2.0 + h * 9.0) % 2 == 0 else Vector2(1, 2)), c))
	if dark > 0.5:
		return
	# rajadas de areia nas dunas: riscos claros que correm rente ao chão
	_grid(view, 170.0, Vector2(120.0, 26.0), 1 if present.has(MapGenerator.T.SAND) else 0, func(p: Vector2, h: float) -> void:
		if h > 0.35 or _tile(p) != MapGenerator.T.SAND:
			return
		var a := 0.22 * (1.0 - dark / 0.5) * (0.5 + 0.5 * sin(t * 1.3 + h * 20.0))
		for i in 3:
			var q := p + Vector2(i * 7.0 - 10.0, i * 4.0 + sin(t * 2.0 + i) * 1.5)
			draw_line(q, q + Vector2(10.0 + h * 12.0, 2.2), Color(0.97, 0.89, 0.7, a), 1.0))
	# libélulas sobre o pântano: param no ar e disparam para outro ponto
	_grid(view, 130.0, Vector2.ZERO, 1 if present.has(MapGenerator.T.MARSH) else 0, func(p: Vector2, h: float) -> void:
		if h > 0.4 or _tile(p) != MapGenerator.T.MARSH:
			return
		var per := 2.5 + h * 3.0
		var step := floorf((t + h * 50.0) / per)
		var k := fmod(t + h * 50.0, per) / per
		var from := Vector2(_h(int(step), int(h * 999.0), 3) - 0.5, _h(int(step), int(h * 999.0), 4) - 0.5) * Vector2(70, 36)
		var to := Vector2(_h(int(step) + 1, int(h * 999.0), 3) - 0.5, _h(int(step) + 1, int(h * 999.0), 4) - 0.5) * Vector2(70, 36)
		var q := p + from.lerp(to, smoothstep(0.75, 1.0, k)) + Vector2(0, sin(t * 9.0 + h * 30.0) * 1.0) - Vector2(0, 14)
		var body := Color("3fb8c8") if h < 0.2 else Color("c8603f")
		var flap := absf(sin(t * 40.0 + h * 77.0))
		draw_rect(Rect2(q, Vector2(5, 1)), body)
		draw_rect(Rect2(q + Vector2(1, -1), Vector2(1, 1)), Color(0.9, 0.95, 1.0, 0.5 + 0.4 * flap))
		draw_rect(Rect2(q + Vector2(3, -1), Vector2(1, 1)), Color(0.9, 0.95, 1.0, 0.5 + 0.4 * flap))
		draw_rect(Rect2(q + Vector2(1, 1), Vector2(1, 1)), Color(0.9, 0.95, 1.0, 0.3 + 0.3 * flap))
		draw_rect(Rect2(q + Vector2(3, 1), Vector2(1, 1)), Color(0.9, 0.95, 1.0, 0.3 + 0.3 * flap)))
	# folhas ao vento e borboletas sobre a grama e a floresta, de dia
	_grid(view, 150.0, Vector2(22.0, 9.0), 1 if present.has(MapGenerator.T.GRASS) or present.has(MapGenerator.T.FOREST) else 0, func(p: Vector2, h: float) -> void:
		var tl := _tile(p)
		if tl != MapGenerator.T.GRASS and tl != MapGenerator.T.FOREST:
			return
		if h < 0.5:
			var r := t * 3.0 + h * 20.0
			p += Vector2(sin(r) * 6.0, sin(r * 1.7) * 4.0)
			var c := Color(0.85, 0.62, 0.2) if h < 0.25 else Color(0.55, 0.72, 0.25)
			draw_rect(Rect2(p, Vector2(3, 2) if int(r) % 2 == 0 else Vector2(2, 3)), c)
		elif h > 0.85:
			# borboleta: vai e volta perto do próprio ponto
			var q := p - Vector2(22.0, 9.0) * t + Vector2(sin(t * 0.9 + h * 30.0) * 30.0, cos(t * 1.3 + h * 11.0) * 14.0)
			var flap := absf(sin(t * 14.0 + h * 50.0))
			var c: Color = [Color("f2d64a"), Color("f6f2ea"), Color("e07ab0"), Color("7ab8f0")][int(h * 1000.0) % 4]
			draw_rect(Rect2(q + Vector2(-1.0 - 2.0 * flap, -1), Vector2(2.0 * flap + 1.0, 2)), c)
			draw_rect(Rect2(q + Vector2(1, -1), Vector2(2.0 * flap + 1.0, 2)), c))

func _draw_glow(view: Rect2, dark: float) -> void:
	# brasas subindo das terras de cinza (a qualquer hora)
	_grid(view, 64.0, Vector2(3.0, -26.0), 1 if present.has(MapGenerator.T.ASH) else 0, func(p: Vector2, h: float) -> void:
		p.x += sin(t * 2.0 + h * 12.0) * 5.0
		if _tile(p) == MapGenerator.T.ASH and h < 0.6:
			var a := 0.5 + 0.5 * sin(t * 6.0 + h * 40.0)
			draw_rect(Rect2(p, Vector2(2, 2)), Color(1.0, 0.45 + h * 0.3, 0.1, 0.6 * a)))
	if dark < 0.3:
		return
	# vaga-lumes à noite sobre a vegetação e o pântano
	var night := clampf((dark - 0.3) / 0.5, 0.0, 1.0)
	_grid(view, 110.0, Vector2.ZERO, 1 if present.has(MapGenerator.T.GRASS) or present.has(MapGenerator.T.FOREST) or present.has(MapGenerator.T.MARSH) else 0, func(p: Vector2, h: float) -> void:
		var tl := _tile(p)
		if tl != MapGenerator.T.GRASS and tl != MapGenerator.T.FOREST and tl != MapGenerator.T.MARSH:
			return
		if h > 0.55:
			return
		var s := t * 0.5 + h * 20.0
		p += Vector2(sin(s) * 25.0, cos(s * 1.4) * 15.0)
		var a := maxf(0.0, sin(t * 2.2 + h * 37.0)) * night
		if a <= 0.0:
			return
		var c := Color(0.85, 1.0, 0.45) if tl != MapGenerator.T.MARSH else Color(0.55, 1.0, 0.85)
		draw_circle(p, 6.0, Color(c, 0.12 * a))
		draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), Color(c, a)))

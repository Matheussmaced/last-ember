extends SceneTree
# Seta do cursor em estilo cartoon: contorno grosso, face dourada em degradê, brilho na borda e lateral em relevo.
# Uso: godot --headless --script tools/make_cursor_arrow.gd -- saida.png [cor: gold|red]
const SS := 1 ## sem suavizar: pixel art
const PIX := 2 ## cada pixel da arte vira 2x2 na tela
const W := 19
const H := 22
const BASE := [Vector2(0, 0), Vector2(0, 26), Vector2(7, 20), Vector2(12, 31), Vector2(17, 29), Vector2(12, 18), Vector2(21, 18)]
const SCALE := 0.6
const OFF := Vector2(2, 1.5)
const DEPTH := Vector2(1.2, 1.4)
const LINE := 1.1 ## espessura do contorno (px da arte)
const BEVEL := 1.4

var poly := PackedVector2Array()
var pal := {}

func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Distância até a borda e a normal para fora da borda mais próxima.
func _edge(p: Vector2, pts: PackedVector2Array) -> Array:
	var best := INF
	var n := Vector2.ZERO
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var d := _seg_dist(p, a, b)
		if d < best:
			best = d
			var e := (b - a).normalized()
			n = Vector2(e.y, -e.x) # polígono em sentido anti-horário na tela: normal para fora
	return [best, n]

func _color(p: Vector2) -> Color:
	var shifted := PackedVector2Array()
	for q in poly:
		shifted.append(q + DEPTH)
	var in_face := Geometry2D.is_point_in_polygon(p, poly)
	var in_depth := Geometry2D.is_point_in_polygon(p, shifted)
	var ef: Array = _edge(p, poly)
	var ed: Array = _edge(p, shifted)
	if in_face:
		if ef[0] < LINE * 0.45:
			return pal.ink
		var t := clampf((p.y - OFF.y) / (31.0 * SCALE), 0.0, 1.0)
		var c: Color = pal.top.lerp(pal.bottom, t)
		if ef[0] < BEVEL:
			var lit: float = (ef[1] as Vector2).dot(Vector2(-0.6, -0.8))
			if lit > 0.25:
				c = c.lerp(pal.shine, 0.75)
			elif lit < -0.25:
				c = c.lerp(pal.side, 0.45)
		# reflexo no meio da face
		var k := (p - OFF).dot(Vector2(0.7, 0.7).normalized())
		if k > 6.5 * SCALE and k < 9.0 * SCALE and ef[0] > BEVEL:
			c = c.lerp(pal.shine, 0.35)
		return c
	if in_depth:
		if ed[0] < LINE * 0.45:
			return pal.ink
		return pal.side
	if minf(ef[0], ed[0]) < LINE:
		return pal.ink
	return Color(0, 0, 0, 0)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var kind := args[1] if args.size() > 1 else "gold"
	pal = {"gold": {"top": Color("ffe46a"), "bottom": Color("f5a020"), "shine": Color("fff8d0"), "side": Color("b05e14"), "ink": Color("2a1608")},
		"red": {"top": Color("ff8a6a"), "bottom": Color("d8302a"), "shine": Color("ffe0d0"), "side": Color("7a1410"), "ink": Color("2a0808")}}[kind]
	for q in BASE:
		poly.append(q * SCALE + OFF)
	var big := Image.create(W * SS, H * SS, false, Image.FORMAT_RGBA8)
	for y in H * SS:
		for x in W * SS:
			big.set_pixel(x, y, _color(Vector2(x + 0.5, y + 0.5) / SS))
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var acc := Color(0, 0, 0, 0)
			var a := 0.0
			for j in SS:
				for i in SS:
					var c := big.get_pixel(x * SS + i, y * SS + j)
					acc += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
					a += c.a
			var n := float(SS * SS)
			img.set_pixel(x, y, Color(acc.r / a, acc.g / a, acc.b / a, a / n) if a > 0.0 else Color(0, 0, 0, 0))
	img.resize(W * PIX, H * PIX, Image.INTERPOLATE_NEAREST)
	img.save_png(args[0])
	print("TIP ", OFF)
	quit()

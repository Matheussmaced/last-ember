extends SceneTree
# Manopla dourada desenhada por formas: cada parte com sombreado metálico e contorno próprio, inclinada como ponteiro.
const W := 25
const H := 32
const OFF := Vector2(3, 2)
const ANG := -0.55 ## aponta na diagonal, para cima e à esquerda
const PIV := Vector2(10, 13)
const RAMP := [Color("1c2024"), Color("353b42"), Color("566069"), Color("808a94"), Color("aeb7c0"), Color("d8dee4"), Color("f6f4f2")]
const INK := Color("0e0f12")
var img: Image

func cap(a: Vector2, b: Vector2, r: float) -> Dictionary:
	return {"k": "cap", "a": a, "b": b, "r": r}

func _normal(part: Dictionary, p: Vector2) -> Variant:
	if part.k == "cap":
		var ab: Vector2 = part.b - part.a
		var t := clampf((p - part.a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q: Vector2 = part.a + ab * t
		var d: Vector2 = (p - q) / float(part.r)
		return d if d.length() <= 1.0 else null
	if part.k == "ell":
		var d: Vector2 = (p - (part.c as Vector2)) / (part.r as Vector2)
		return d if d.length() <= 1.0 else null
	if part.k == "poly":
		if Geometry2D.is_point_in_polygon(p, part.pts):
			return Vector2(0, (p.y - part.y0) / part.h * 2.0 - 1.0) * 0.6
		return null
	return null

func _hand(p: Vector2) -> Vector2:
	return (p - OFF - PIV).rotated(-ANG) + PIV

func draw(part: Dictionary, tint := 1.0, seam := 1) -> void:
	var inside := {}
	for y in H:
		for x in W:
			var n = _normal(part, _hand(Vector2(x + 0.5, y + 0.5)))
			if n != null:
				inside[Vector2i(x, y)] = n
	var light := Vector2(-0.55, -0.85).normalized()
	for c in inside:
		var n: Vector2 = inside[c]
		var edge := false
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not inside.has(c + o):
				edge = true
		if edge and seam >= 0:
			img.set_pixelv(c, RAMP[seam])
			continue
		var z := sqrt(maxf(0.0, 1.0 - n.length_squared()))
		var s := clampf(0.3 + 0.45 * n.rotated(ANG).dot(light) + 0.45 * pow(z, 3.0), 0.0, 1.0) * tint
		img.set_pixelv(c, RAMP[clampi(int(s * (RAMP.size() - 0.01)), 0, RAMP.size() - 1)])

func _init() -> void:
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# braçadeira comprida, costas da mão, massa dos dedos com frestas finas, polegar
	draw(cap(Vector2(10.8, 17.5), Vector2(11.6, 25.0), 4.3), 1.0, 0)
	draw({"k": "ell", "c": Vector2(10.2, 14.0), "r": Vector2(4.4, 4.2)}, 1.0, 0)
	draw(cap(Vector2(13.4, 8.6), Vector2(13.0, 13.5), 1.9), 0.9, 2)
	draw(cap(Vector2(11.6, 6.8), Vector2(11.3, 13.0), 2.0), 0.95, 2)
	draw(cap(Vector2(9.7, 5.4), Vector2(9.6, 12.5), 2.0), 1.0, 2)
	draw(cap(Vector2(5.8, 15.0), Vector2(4.6, 10.5), 1.5), 0.8, 1)
	# indicador esticado, comprido e separado dos outros
	draw(cap(Vector2(6.8, 0.8), Vector2(7.4, 11.5), 1.95), 1.12, 0)
	# contorno só por fora da silhueta
	var src := img.duplicate()
	for y in H:
		for x in W:
			if src.get_pixel(x, y).a == 0.0:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + o
				if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or src.get_pixelv(q).a == 0.0:
					img.set_pixel(x, y, INK)
	var tip := (Vector2(6.8, -0.8) - PIV).rotated(ANG) + PIV + OFF
	print("TIP ", tip.round())
	img.resize(W * 2, H * 2, Image.INTERPOLATE_NEAREST)
	print("TIP2 ", (tip * 2.0).round())
	img.save_png(OS.get_cmdline_user_args()[0])
	quit()

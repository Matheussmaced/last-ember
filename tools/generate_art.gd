## Gera ícones de recursos e imagens de efeitos em res://assets (PNG).
## Uso: godot --headless --path . --script res://tools/generate_art.gd
extends SceneTree

const OUT := "res://assets/"
const OUTLINE := Color("1b1420")
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed = 20261220
	DirAccess.make_dir_recursive_absolute(OUT)
	_icons()
	_misc()
	_tools()
	print("ART_OK")
	quit()

# ---------- primitivas ----------
func img(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)

func save(i: Image, name: String) -> void:
	var err := i.save_png(OUT + name + ".png")
	if err != OK:
		push_error("falha ao salvar " + name)

func px(i: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < i.get_width() and y < i.get_height():
		i.set_pixel(x, y, c)

func rect(i: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(i, xx, yy, c)

func poly(i: Image, pts: PackedVector2Array, c: Color, grain := 0.0) -> void:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	for y in range(int(r.position.y), int(r.end.y) + 1):
		for x in range(int(r.position.x), int(r.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				var col := c
				if grain > 0.0 and rng.randf() < 0.3:
					col = c.darkened(grain) if rng.randf() < 0.5 else c.lightened(grain)
				px(i, x, y, col)

func ellipse(i: Image, cx: float, cy: float, rx: float, ry: float, c: Color, grain := 0.0) -> void:
	for y in range(int(cy - ry), int(cy + ry) + 1):
		for x in range(int(cx - rx), int(cx + rx) + 1):
			var d := Vector2((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry)
			if d.length_squared() <= 1.0:
				var col := c
				if grain > 0.0 and rng.randf() < 0.35:
					col = c.darkened(grain) if d.y > -0.2 else c.lightened(grain)
				px(i, x, y, col)

func outline(i: Image) -> Image:
	var o: Image = i.duplicate()
	for y in i.get_height():
		for x in i.get_width():
			if i.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < i.get_width() and n.y < i.get_height() and i.get_pixel(n.x, n.y).a > 0.9:
					o.set_pixel(x, y, OUTLINE)
					break
	return o

# Caixa isométrica. (cx, by) = vértice inferior; hw = meia largura; h = altura.
func box(i: Image, cx: float, by: float, hw: float, h: float, col: Color, grain := 0.08, brick := false) -> void:
	var hh := hw / 2.0
	var b := Vector2(cx, by)
	var l := Vector2(cx - hw, by - hh)
	var r := Vector2(cx + hw, by - hh)
	var t := Vector2(cx, by - hw)
	var up := Vector2(0, -h)
	poly(i, PackedVector2Array([l, b, b + up, l + up]), col.darkened(0.12), grain)
	poly(i, PackedVector2Array([b, r, r + up, b + up]), col.darkened(0.32), grain)
	poly(i, PackedVector2Array([l + up, b + up, r + up, t + up]), col.lightened(0.15), grain)
	if brick:
		var row := 3
		while row < h:
			for x in range(int(-hw) + 1, int(hw)):
				var yy := int(by - absf(x) * 0.5 - row) if true else 0
				yy = int(by - (absf(x) / hw) * hh - row)
				px(i, int(cx) + x, yy, col.darkened(0.4))
				if (x + int(row / 4) * 3) % 7 == 0:
					px(i, int(cx) + x, yy - 1, col.darkened(0.4))
					px(i, int(cx) + x, yy - 2, col.darkened(0.4))
			row += 4

# Telhado em pirâmide sobre o topo de uma caixa.
func roof(i: Image, cx: float, by: float, hw: float, h: float, col: Color) -> void:
	var hh := hw / 2.0
	var l := Vector2(cx - hw, by - hh)
	var b := Vector2(cx, by)
	var r := Vector2(cx + hw, by - hh)
	var apex := Vector2(cx, by - hh - h)
	var t := Vector2(cx, by - hw)
	poly(i, PackedVector2Array([l, t, apex]), col.darkened(0.2), 0.1)
	poly(i, PackedVector2Array([t, r, apex]), col.darkened(0.3), 0.1)
	poly(i, PackedVector2Array([l, b, apex]), col.lightened(0.05), 0.12)
	poly(i, PackedVector2Array([b, r, apex]), col.darkened(0.18), 0.12)
	for k in range(1, int(h), 4):
		var f := float(k) / h
		var a := l.lerp(apex, f)
		var m := b.lerp(apex, f)
		var c := r.lerp(apex, f)
		_line(i, a, m, col.darkened(0.3))
		_line(i, m, c, col.darkened(0.45))

func _line(i: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(a.distance_to(b)) + 1
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		px(i, int(p.x), int(p.y), c)

# ---------- terreno ----------
func _icon(name: String, painter: Callable) -> void:
	var i := img(16, 16)
	painter.call(i)
	save(outline(i), "icon_" + name)

func _icons() -> void:
	_icon("wood", func(i):
		for y in [4, 9]:
			rect(i, 2, y, 11, 4, Color("8a5a30"))
			ellipse(i, 13, y + 2, 2, 2, Color("e0b880")))
	_icon("stone", func(i):
		ellipse(i, 8, 9, 6, 5, Color("9a9aa4"), 0.2))
	_icon("iron", func(i):
		poly(i, PackedVector2Array([Vector2(2, 12), Vector2(5, 6), Vector2(12, 6), Vector2(15, 12)]), Color("c8ccd8"))
		rect(i, 5, 7, 6, 1, Color("ffffff")))
	_icon("food", func(i):
		ellipse(i, 7, 9, 5, 4, Color("c0703a"), 0.15)
		rect(i, 11, 5, 3, 3, Color("f0ead8")))
	_icon("gold", func(i):
		ellipse(i, 8, 8, 6, 6, Color("e8b82e"))
		ellipse(i, 8, 8, 3, 3, Color("ffe27a")))
	_icon("potion", func(i):
		ellipse(i, 8, 10, 5, 5, Color("d83a50"))
		rect(i, 6, 2, 4, 4, Color("c0d8e8"))
		rect(i, 6, 1, 4, 2, Color("8a5a30")))
	_icon("repair_kit", func(i):
		rect(i, 3, 2, 8, 5, Color("9a9aa4"))
		rect(i, 6, 6, 3, 9, Color("8a5a30")))
	_icon("crystal_shard", func(i):
		poly(i, PackedVector2Array([Vector2(8, 1), Vector2(13, 8), Vector2(8, 15), Vector2(3, 8)]), Color("8a7cff"), 0.2))
	_icon("boss_trophy", func(i):
		ellipse(i, 8, 9, 5, 5, Color("6f9a78"))
		for x in [4, 8, 12]:
			rect(i, x - 1, 2, 2, 4, Color("e8c14a")))
	_icon("ancient_tome", func(i):
		rect(i, 3, 2, 10, 12, Color("5a2a68"))
		rect(i, 5, 4, 6, 2, Color("e8c14a")))

func _misc() -> void:
	var arrow := img(8, 8)
	_line(arrow, Vector2(1, 6), Vector2(6, 1), Color("f0ead8"))
	save(outline(arrow), "arrow")
	var orb := img(9, 9)
	ellipse(orb, 4.5, 4.5, 3.5, 3.5, Color("7ad8ff"))
	ellipse(orb, 3.5, 3.5, 1.5, 1.5, Color("ffffff"))
	save(orb, "orb")
	var ball := img(9, 9)
	ellipse(ball, 4.5, 4.5, 3.5, 3.5, Color("34343c"))
	px(ball, 3, 3, Color("9a9aa4"))
	save(outline(ball), "ball")
	var light := img(128, 128)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 64, (y - 64)).length() / 64.0
			light.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	save(light, "light")
	var icon := img(32, 32)
	box(icon, 16, 30, 11, 17, Color("9b978c"), 0.1, true)
	roof(icon, 16, 13, 13, 8, Color("b0463a"))
	var big := outline(icon)
	big.resize(256, 256, Image.INTERPOLATE_NEAREST)
	save(big, "app_icon")

## Ferramentas na vertical, com o punho embaixo; a lâmina aponta para a direita.
func _tools() -> void:
	var wood := Color("9a6a3a")
	var steel := Color("c8ccd8")
	var shine := Color("f4f6ff")
	var fns := {
		"axe": func(i):
			rect(i, 6, 3, 2, 17, wood)
			poly(i, PackedVector2Array([Vector2(8, 3), Vector2(13, 1), Vector2(14, 10), Vector2(8, 8)]), steel)
			rect(i, 12, 2, 1, 7, shine),
		"pick": func(i):
			rect(i, 7, 3, 2, 17, wood)
			poly(i, PackedVector2Array([Vector2(1, 6), Vector2(8, 1), Vector2(15, 6), Vector2(8, 4)]), steel),
		"hammer": func(i):
			rect(i, 6, 5, 2, 14, wood)
			rect(i, 3, 2, 9, 5, steel)
			rect(i, 11, 2, 1, 5, shine),
		"hoe": func(i):
			rect(i, 6, 1, 2, 20, wood)
			rect(i, 8, 1, 5, 2, steel)
			rect(i, 11, 3, 2, 4, steel),
		"sword": func(i):
			rect(i, 6, 1, 3, 13, steel)
			rect(i, 8, 1, 1, 13, shine)
			rect(i, 4, 14, 7, 2, Color("e8b82e"))
			rect(i, 6, 16, 3, 4, Color("5a3a28")),
		"dagger": func(i):
			rect(i, 6, 7, 2, 8, steel)
			rect(i, 7, 7, 1, 8, shine)
			rect(i, 5, 15, 5, 1, Color("5a3a28"))
			rect(i, 6, 16, 2, 4, Color("5a3a28")),
	}
	for id in fns:
		var i := img(16, 22)
		fns[id].call(i)
		save(outline(i), "tool_" + id)
	var rod := img(30, 30)
	for k in 27:
		px(rod, 1 + k, 28 - k, wood if k < 16 else Color("d8b078"))
		if k < 10:
			px(rod, 2 + k, 28 - k, wood)
	save(outline(rod), "tool_rod")
	var floater := img(7, 7)
	ellipse(floater, 3.5, 3.5, 2.4, 2.4, Color("e8443a"))
	rect(floater, 2, 1, 3, 2, Color("fff4e8"))
	save(outline(floater), "bobber")
	var fish := img(16, 10)
	ellipse(fish, 9, 5, 5, 3, Color("6ab0d8"), 0.1)
	poly(fish, PackedVector2Array([Vector2(1, 1), Vector2(5, 5), Vector2(1, 9)]), Color("4a88b8"))
	px(fish, 12, 4, Color("1b1420"))
	save(outline(fish), "icon_fish")

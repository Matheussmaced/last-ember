## Gera assets/details.png + assets/details.json: os detalhes do chão (tufos, flores, pedrinhas, folhas,
## rachaduras, ondulações de areia, montinhos de neve, poças...), os enfeites baixos com contorno (troncos,
## tocos, cogumelos, juncos, crânios, cristais de gelo, blocos de ruína) e os bichinhos (coelho, lebre da neve,
## lagarto). Tudo desenhado pixel a pixel com a paleta dos biomas do jogo; luz vindo do alto à esquerda.
## godot --headless --path . --script res://tools/generate_details.gd
extends SceneTree

const OUT := "res://assets/details.png"
const META := "res://assets/details.json"

var rng := RandomNumberGenerator.new()
var items: Array = [] ## [nome, Image, origem]

static func hx(s: String) -> Array:
	var out := []
	for c in s.split(" "):
		out.append(Color("#" + c))
	return out

# paletas (escuro -> claro), tiradas do pacote "mundo vivo"
var GRASS := hx("2f5a2c 3a6b35 47803b 579544 6aa94c 82bd58 9fd06a")
var FOREST := hx("1f3d20 2a4f2a 35602f 41733a 548a45")
var DIRT := hx("4a3324 5e4230 7d5c3c 94704a a9845a")
var STONE := hx("3c3a40 55535a 6d6a70 85838a 9c9aa0 b9b7bc")
var SAND := hx("9c7744 b08850 c09a5c d2ad6c e0c07e ecd092 f7e2ae")
var SNOW := hx("8ea8c4 a9c3dc c3d8ea d8e7f3 e8f2fa ffffff")
var ICE := hx("5f8fb8 7fb3d6 9fd0ee c9e8f7 eef8ff")
var MARSH := hx("1d2b1f 2f4430 3a5236 47603a 566f40 6b8148 86a05a")
var MUD := hx("2a2119 3b3022 4a3c2a 5c4b34")
var ASH := hx("1a1418 2a1f28 382830 473138 583c40 6b4a48 8a8088 a59ba0")
var BARK := hx("2a1a12 4a3020 5e3d26 7a5032 94693f b08550")
var WOOD := hx("8a6a44 b08a5a c9a06a e0bd86")
var BONE := hx("6b5a48 a8987e d8ccb4 f2ead8")
var FLOWER := hx("f6f2ea ffe27a f48fb1 b99cff e86a5a 7ab8f0")

func _init() -> void:
	rng.seed = 2412
	_decals()
	_props()
	_critters()
	_pack()
	quit()

# ---------------- utilidades de pintura ----------------
func canvas(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img

func put(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if c.a >= 1.0:
		img.set_pixel(x, y, c)
	else:
		var b := img.get_pixel(x, y)
		img.set_pixel(x, y, b.blend(c) if b.a > 0.0 else c)

func pal(p: Array, v: float) -> Color:
	return p[clampi(int(floor(v * p.size())), 0, p.size() - 1)]

## Mancha achatada (perspectiva isométrica): sombreada pela luz do alto à esquerda, borda irregular.
func blob(img: Image, cx: float, cy: float, rx: float, ry: float, p: Array, lift := 0.0, rough := 0.25, alpha := 1.0) -> void:
	var seed_off := rng.randf() * 100.0
	for y in range(int(cy - ry - 2), int(cy + ry + 3)):
		for x in range(int(cx - rx - 2), int(cx + rx + 3)):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			var ang := atan2(dy, dx)
			var edge := 1.0 + rough * (sin(ang * 3.0 + seed_off) * 0.5 + sin(ang * 5.0 + seed_off * 1.7) * 0.5)
			var d := sqrt(dx * dx + dy * dy)
			if d > edge:
				continue
			var light := -(dx * 0.6 + dy * 0.8) * 0.5 + 0.5 + lift
			light += (1.0 - d / edge) * 0.15
			var c: Color = pal(p, clampf(light, 0.0, 0.999))
			if d > edge - 0.18 and alpha < 1.0:
				c.a = alpha * 0.6
			else:
				c.a = alpha
			put(img, x, y, c)

## Contorno escuro em volta do que já foi pintado (como nos sprites do jogo).
func outline(img: Image, c: Color) -> void:
	var src := img.duplicate()
	for y in img.get_height():
		for x in img.get_width():
			if src.get_pixel(x, y).a > 0.5:
				continue
			var near := false
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and src.get_pixel(q.x, q.y).a > 0.5:
					near = true
			if near:
				img.set_pixel(x, y, c)

## Sombra macia no chão sob o objeto.
func shadow(img: Image, cx: float, cy: float, rx: float, ry: float) -> void:
	for y in range(int(cy - ry - 1), int(cy + ry + 2)):
		for x in range(int(cx - rx - 1), int(cx + rx + 2)):
			var d := Vector2((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry).length()
			if d < 1.0:
				put(img, x, y, Color(0.05, 0.04, 0.08, 0.28 if d < 0.7 else 0.16))

func line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		put(img, int(floor(p.x)), int(floor(p.y)), c)

## Tufo de capim: folhas finas em leque, base escura e ponta clara.
func tuft(img: Image, bx: float, by: float, p: Array, blades: int, tall: float, spread := 1.0) -> void:
	for k in blades:
		var f := (float(k) / maxf(1.0, blades - 1)) - 0.5
		var lean := f * 2.2 * spread + rng.randf_range(-0.6, 0.6)
		var hgt := tall * rng.randf_range(0.65, 1.0) * (1.0 - absf(f) * 0.45)
		var x0 := bx + f * 3.0 * spread
		var steps := int(ceil(hgt))
		for s in steps:
			var u := float(s) / maxf(1.0, steps - 1)
			var x := x0 + lean * u * u
			var y := by - s
			var c: Color = p[clampi(int(u * (p.size() - 1) + 0.5), 0, p.size() - 1)]
			put(img, int(floor(x)), int(floor(y)), c)

func pixmap(rows: Array, colors: Dictionary) -> Image:
	var img := canvas(rows[0].length(), rows.size())
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if colors.has(ch):
				img.set_pixel(x, y, colors[ch])
	return img

func add(name: String, img: Image, origin: Vector2i) -> void:
	items.append([name, img, origin])

# ---------------- detalhes chatos do chão ----------------
func _decals() -> void:
	for v in 4:
		# grama: tufos, trevos, flores, pedrinhas, terra, folhas
		var a := canvas(16, 10)
		for k in 2 + v % 2:
			tuft(a, 4 + k * 4 + rng.randf_range(-1, 1), 9, [GRASS[0], GRASS[2], GRASS[4], GRASS[5], GRASS[6]], 4 + rng.randi() % 3, rng.randf_range(5.0, 8.0))
		add("grass_tuft_%d" % v, a, Vector2i(8, 9))
		var f := canvas(18, 12)
		for k in 3:
			tuft(f, 3 + k * 6 + rng.randf_range(-1, 1), 11, [GRASS[1], GRASS[2], GRASS[4], GRASS[5]], 3, rng.randf_range(3.0, 5.0))
		var fc: Color = FLOWER[v % FLOWER.size()]
		var fc2: Color = FLOWER[(v + 2) % FLOWER.size()]
		for k in 4 + rng.randi() % 3:
			var px := rng.randi_range(2, 15)
			var py := rng.randi_range(3, 9)
			var col := fc if k % 3 != 2 else fc2
			put(f, px, py + 1, GRASS[1])
			for o in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				put(f, px + o.x, py + o.y, col.darkened(0.12) if o.y > 0 else col)
			put(f, px, py, FLOWER[1] if col != FLOWER[1] else Color("e8894a"))
		add("grass_flowers_%d" % v, f, Vector2i(9, 10))
		var p := canvas(14, 8)
		for k in 2 + v % 3:
			var cx := rng.randf_range(3, 11)
			var cy := rng.randf_range(3, 6)
			var r := rng.randf_range(1.2, 2.4)
			shadow(p, cx + 0.5, cy + 1.2, r + 0.4, r * 0.5)
			blob(p, cx, cy, r, r * 0.75, STONE.slice(1, 6), 0.05, 0.15)
		add("pebbles_%d" % v, p, Vector2i(7, 5))
		var d := canvas(26, 14)
		blob(d, 13, 7, rng.randf_range(9, 11.5), rng.randf_range(4, 5.5), DIRT.slice(1, 5), 0.0, 0.35, 0.82)
		for k in 6:
			put(d, rng.randi_range(6, 20), rng.randi_range(4, 10), DIRT[4] if k % 2 else DIRT[0])
		add("dirt_%d" % v, d, Vector2i(13, 7))
		var l := canvas(18, 10)
		for k in 7 + v:
			var lx := rng.randi_range(1, 16)
			var ly := rng.randi_range(1, 8)
			var lc: Color = [Color("c8742e"), Color("d89a3a"), Color("a0522a"), Color("e0b84a"), GRASS[4]][rng.randi() % 5]
			put(l, lx, ly, lc)
			put(l, lx + 1, ly, lc.darkened(0.25))
		add("leaves_%d" % v, l, Vector2i(9, 5))
		# floresta: musgo, gravetos, broto de samambaia
		var m := canvas(20, 10)
		blob(m, 10, 5, rng.randf_range(7, 9), rng.randf_range(3, 4), [FOREST[3], FOREST[4], GRASS[4], GRASS[5]], 0.0, 0.4, 0.75)
		add("moss_%d" % v, m, Vector2i(10, 5))
		var t := canvas(16, 10)
		for k in 2 + v % 2:
			var s := Vector2(rng.randf_range(1, 6), rng.randf_range(2, 8))
			var e := s + Vector2(rng.randf_range(6, 10), rng.randf_range(-3, 3))
			line(t, s + Vector2(0, 1), e + Vector2(0, 1), Color(0.05, 0.04, 0.06, 0.25))
			line(t, s, e, BARK[3])
			var mid := s.lerp(e, 0.5)
			line(t, mid, mid + Vector2(2, -2), BARK[2])
		add("twigs_%d" % v, t, Vector2i(8, 5))
		var fs := canvas(16, 10)
		tuft(fs, 8, 9, [FOREST[0], FOREST[2], FOREST[4], GRASS[4], GRASS[5]], 6, 7.0, 1.4)
		add("forest_tuft_%d" % v, fs, Vector2i(8, 9))
		# rocha: cascalho, rachadura, líquen
		var g := canvas(20, 10)
		for k in 22:
			var gx := 10.0 + rng.randfn(0.0, 4.0)
			var gy := 5.0 + rng.randfn(0.0, 1.8)
			put(g, int(gx), int(gy), STONE[rng.randi_range(1, 5)])
		add("gravel_%d" % v, g, Vector2i(10, 5))
		var c := canvas(22, 12)
		_crack(c, Vector2(2, 6 + rng.randf_range(-2, 2)), STONE[0], Color(0, 0, 0, 0))
		add("crack_%d" % v, c, Vector2i(11, 6))
		var li := canvas(14, 8)
		for k in 3:
			blob(li, rng.randf_range(4, 10), rng.randf_range(3, 5), rng.randf_range(1.5, 2.8), rng.randf_range(1.0, 1.8), hx("6f7a3a 8a9c4a b8b84a"), 0.0, 0.4)
		add("lichen_%d" % v, li, Vector2i(7, 4))
		# areia: ondulações, capim seco, ossinhos
		var rp := canvas(26, 12)
		var amp := rng.randf_range(1.0, 1.8)
		for k in 3:
			var y0 := 3.0 + k * 3.0
			var x0 := 2 + k * 2 + rng.randi() % 3
			var x1 := 24 - (2 - k) * 2 - rng.randi() % 3
			for x in range(x0, x1):
				var yy := y0 + sin(x * 0.45 + k) * amp
				put(rp, x, int(yy), Color(SAND[6], 0.75))
				put(rp, x, int(yy) + 1, Color(SAND[1], 0.55))
		add("ripple_%d" % v, rp, Vector2i(13, 6))
		var dg := canvas(16, 10)
		tuft(dg, 8, 9, hx("6b5230 8a6d3a b99a5a d8bd7a"), 5 + rng.randi() % 3, rng.randf_range(4.0, 6.5), 1.3)
		add("drygrass_%d" % v, dg, Vector2i(8, 9))
		var bb := canvas(16, 8)
		var b0 := Vector2(rng.randf_range(3, 6), rng.randf_range(3, 5))
		line(bb, b0 + Vector2(0, 1), b0 + Vector2(6, 2), Color(0, 0, 0, 0.2))
		line(bb, b0, b0 + Vector2(6, 1), BONE[2])
		put(bb, int(b0.x) - 1, int(b0.y), BONE[3])
		put(bb, int(b0.x) + 7, int(b0.y) + 1, BONE[3])
		for k in 3:
			put(bb, 10 + k * 2, 4, BONE[2])
			put(bb, 10 + k * 2, 5, BONE[1])
		add("bonebits_%d" % v, bb, Vector2i(8, 4))
		# neve: montinho, gelo, capim congelado, pegadas
		var dr := canvas(24, 12)
		blob(dr, 12, 6, rng.randf_range(8, 10.5), rng.randf_range(3.2, 4.5), SNOW.slice(1, 6), 0.15, 0.3)
		add("drift_%d" % v, dr, Vector2i(12, 7))
		var ic := canvas(24, 12)
		blob(ic, 12, 6, rng.randf_range(7.5, 10), rng.randf_range(3, 4.2), ICE.slice(0, 4), 0.0, 0.3, 0.9)
		for k in 2:
			var sx := rng.randi_range(6, 14)
			line(ic, Vector2(sx, 6), Vector2(sx + 3, 4), Color(ICE[4], 0.9))
		add("ice_%d" % v, ic, Vector2i(12, 6))
		var ft := canvas(16, 10)
		tuft(ft, 8, 9, hx("4a5a3a 6b7a50 c3d8ea ffffff"), 5, rng.randf_range(4.0, 6.0), 1.2)
		add("frosttuft_%d" % v, ft, Vector2i(8, 9))
		var tr := canvas(28, 14)
		var dir := Vector2(1, 0.45).normalized()
		for k in 5:
			var at := Vector2(3, 3) + dir * (k * 5.0) + Vector2(0, (k % 2) * 3.0)
			put(tr, int(at.x), int(at.y), SNOW[1])
			put(tr, int(at.x) + 1, int(at.y), SNOW[1])
			put(tr, int(at.x), int(at.y) + 1, SNOW[0])
		add("tracks_%d" % v, tr, Vector2i(14, 7))
		# pântano: poça, lama, juncos baixos
		var pu := canvas(24, 12)
		blob(pu, 12, 7, rng.randf_range(7, 9), rng.randf_range(3, 3.8), MUD.slice(1, 4), 0.0, 0.3)
		blob(pu, 12, 6.5, rng.randf_range(5.5, 7), rng.randf_range(2.2, 2.8), hx("142622 1f3a35 2a4a40 3a5e50"), -0.1, 0.2)
		line(pu, Vector2(8, 5), Vector2(11, 5), Color("9fc0b0"))
		if v % 2 == 0:
			blob(pu, 15, 7, 1.8, 1.0, [MARSH[4], MARSH[5], MARSH[6]], 0.0, 0.1)
		add("puddle_%d" % v, pu, Vector2i(12, 7))
		var mu := canvas(22, 12)
		blob(mu, 11, 6, rng.randf_range(7, 9), rng.randf_range(3, 4.2), MUD, 0.0, 0.35, 0.85)
		add("mud_%d" % v, mu, Vector2i(11, 6))
		var rl := canvas(16, 10)
		tuft(rl, 8, 9, [MARSH[2], MARSH[4], MARSH[5], MARSH[6]], 6, rng.randf_range(5.0, 7.0), 1.0)
		add("marshtuft_%d" % v, rl, Vector2i(8, 9))
		# cinzas: monte de cinza, rachadura de brasa, carvão, enxofre
		var ap := canvas(22, 12)
		blob(ap, 11, 6, rng.randf_range(7, 9), rng.randf_range(3, 4), ASH.slice(4, 8), 0.1, 0.4, 0.9)
		add("ashpile_%d" % v, ap, Vector2i(11, 6))
		var ec := canvas(22, 12)
		_crack(ec, Vector2(2, 6 + rng.randf_range(-2, 2)), Color("3a1a18"), Color("e8601f"))
		add("embercrack_%d" % v, ec, Vector2i(11, 6))
		var ch := canvas(16, 8)
		for k in 3:
			var s2 := Vector2(rng.randf_range(1, 7), rng.randf_range(2, 6))
			line(ch, s2, s2 + Vector2(rng.randf_range(4, 7), rng.randf_range(-2, 2)), Color("1a1216"))
			put(ch, int(s2.x) + 2, int(s2.y), Color("4a3a3a"))
		add("charcoal_%d" % v, ch, Vector2i(8, 4))
		var su := canvas(12, 8)
		for k in 4:
			var sx2 := rng.randi_range(2, 9)
			var sy2 := rng.randi_range(3, 6)
			put(su, sx2, sy2, Color("f2d64a"))
			put(su, sx2, sy2 - 1, Color("fff0a0"))
			put(su, sx2 + 1, sy2, Color("c9a227"))
		add("sulfur_%d" % v, su, Vector2i(6, 4))

func _crack(img: Image, from: Vector2, dark: Color, core: Color) -> void:
	var p := from
	var w := img.get_width()
	while p.x < w - 2:
		var q := p + Vector2(rng.randf_range(2.0, 4.0), rng.randf_range(-1.6, 1.6))
		q.y = clampf(q.y, 2, img.get_height() - 3)
		line(img, p, q, dark)
		if core.a > 0.0:
			line(img, p + Vector2(0, -1), q + Vector2(0, -1), Color(core, 0.0))
			put(img, int(p.x), int(p.y), core)
		if rng.randf() < 0.3:
			line(img, q, q + Vector2(rng.randf_range(1, 3), rng.randf_range(-3, 3)), dark)
		p = q

# ---------------- enfeites com contorno ----------------
func _props() -> void:
	for v in 2:
		# tronco caído (diagonal isométrica), com anéis na ponta
		var lg := canvas(30, 16)
		shadow(lg, 15, 11, 12, 3)
		var a := Vector2(5, 10 - v)
		var dirv := Vector2(1, -0.5).normalized() if v == 0 else Vector2(1, 0.5).normalized()
		if v == 1:
			a = Vector2(5, 5)
		var len := 18.0
		for k in int(len * 2):
			var c := a + dirv * (k * 0.5)
			for r in range(-2, 3):
				var col: Color = BARK[[2, 3, 4, 4, 3][r + 2] as int]
				put(lg, int(c.x), int(c.y) + r, col)
		var end := a + dirv * len
		blob(lg, end.x + 0.5, end.y + 0.5, 2.6, 2.8, WOOD, 0.1, 0.05)
		put(lg, int(end.x), int(end.y), WOOD[0])
		if v == 0:
			blob(lg, a.x + 6, a.y - 4, 2.2, 1.2, [GRASS[3], GRASS[4], GRASS[5]], 0.1, 0.2)
		outline(lg, BARK[0])
		add("log_%d" % v, lg, Vector2i(15, 12))
		# toco com raízes
		var st := canvas(18, 18)
		shadow(st, 9, 14, 7, 2.5)
		for y in range(7, 14):
			for x in range(4, 14):
				var u := (x - 4) / 9.0
				put(st, x, y, BARK[1 + int(u * 3.0)] if u < 0.85 else BARK[2])
		blob(st, 9, 7, 5, 2.2, WOOD, 0.1, 0.05)
		put(st, 9, 7, WOOD[0])
		put(st, 8, 7, WOOD[1])
		for side in [-1, 1]:
			line(st, Vector2(9 + side * 4, 12), Vector2(9 + side * 7, 14), BARK[2])
		if v == 1:
			blob(st, 6, 6, 2.0, 1.0, SNOW.slice(3, 6), 0.2, 0.1) # neve no toco (variante fria)
			blob(st, 11, 6, 2.6, 1.1, SNOW.slice(3, 6), 0.2, 0.1)
		outline(st, BARK[0])
		add("stump_%d" % v, st, Vector2i(9, 14))
		# cogumelos (vermelho na floresta, roxo no pântano)
		var ms := canvas(18, 14)
		shadow(ms, 9, 11, 7, 2)
		var cap := hx("6a1a1a a8302a d84a38 f07a5a") if v == 0 else hx("3a1e52 5e3a86 8a5ab8 b88ae0")
		for k in 3:
			var mx := 4 + k * 5 + rng.randi_range(-1, 1)
			var mh: int = [5, 7, 4][k]
			for y in range(11 - mh, 12):
				put(ms, mx, y, BONE[3] if y < 11 else BONE[1])
			blob(ms, mx + 0.5, 11 - mh, float([3.0, 3.6, 2.6][k]), float([1.8, 2.2, 1.6][k]), cap, 0.1, 0.05)
			put(ms, mx - 1, 11 - mh - 1, BONE[3])
			put(ms, mx + 1, 11 - mh, BONE[3])
		outline(ms, cap[0].darkened(0.4))
		add("mushrooms_%d" % v, ms, Vector2i(9, 11))
	# pedregulhos: com musgo (grama), com neve, de arenito, de basalto
	var kinds := {"boulder_moss": [STONE.slice(1, 6), [GRASS[3], GRASS[4], GRASS[5]]], "boulder_snow": [STONE.slice(1, 6), SNOW.slice(3, 6)], "boulder_sand": [SAND.slice(0, 6), []], "boulder_ash": [hx("1e1820 2e2530 3e3242 524458 6a5a70"), []]}
	for id in kinds:
		var pp: Array = kinds[id][0]
		var top: Array = kinds[id][1]
		var b := canvas(24, 18)
		shadow(b, 12, 14, 10, 2.8)
		blob(b, 9, 10, 5.5, 4.5, pp, 0.05, 0.12)
		blob(b, 15.5, 12, 4, 3.2, pp, 0.0, 0.12)
		if not top.is_empty():
			blob(b, 8, 7, 3.4, 1.6, top, 0.1, 0.25)
			blob(b, 15, 10, 2.2, 1.0, top, 0.1, 0.2)
		outline(b, (pp[0] as Color).darkened(0.45))
		add(id, b, Vector2i(12, 14))
	# juncos / taboas do pântano
	for v in 2:
		var rd := canvas(16, 22)
		shadow(rd, 8, 19, 6, 2)
		for k in 7:
			var x := 3 + k * 1.6 + rng.randf_range(-0.4, 0.4)
			var hgt := rng.randi_range(10, 17)
			var lean := rng.randf_range(-1.5, 1.5)
			for s in hgt:
				var u := float(s) / hgt
				put(rd, int(x + lean * u * u), 19 - s, MARSH[3] if u < 0.5 else MARSH[5])
			if k % 2 == 0:
				var tx := int(x + lean)
				for s in 3:
					put(rd, tx, 19 - hgt - s + 2, Color("6b4428"))
					put(rd, tx + 1, 19 - hgt - s + 2, Color("8a5a34"))
		outline(rd, MARSH[0])
		add("reeds_%d" % v, rd, Vector2i(8, 19))
	# moita seca (deserto, rocha, cinzas)
	for v in 2:
		var db := canvas(20, 16)
		shadow(db, 10, 13, 8, 2)
		var cols := hx("5a3e24 7a5a34 9c7a48") if v == 0 else hx("2a2024 3e3034 5a4448")
		for k in 9:
			var s := Vector2(10, 13)
			var ang := -PI * rng.randf_range(0.1, 0.9)
			var e := s + Vector2.from_angle(ang) * rng.randf_range(5, 9)
			line(db, s, e, cols[1])
			var m := s.lerp(e, 0.6)
			line(db, m, m + Vector2.from_angle(ang + rng.randf_range(-0.9, 0.9)) * 3.0, cols[2])
		outline(db, cols[0].darkened(0.3))
		add("drybush_%d" % v, db, Vector2i(10, 13))
	# crânio com chifres (deserto)
	var o := Color("4a3a2a")
	var skull := pixmap([
		"oo..........oo",
		"obo........obo",
		".obo..oo..obo.",
		"..obooccoobo..",
		"...occcccco...",
		"...ocdccdco...",
		"...occccccl...",
		"....occcco....",
		"....oclclo....",
		".....oooo.....",
	], {"o": o, "b": BONE[1], "c": BONE[2], "l": BONE[3], "d": Color("2a2018")})
	var sk := canvas(18, 14)
	shadow(sk, 9, 11, 7, 2)
	sk.blend_rect(skull, Rect2i(0, 0, 14, 10), Vector2i(2, 1))
	add("skull", sk, Vector2i(9, 11))
	# cristais de gelo e de obsidiana
	for id in ["iceshards", "obsidian"]:
		var cp := ICE if id == "iceshards" else hx("140c18 241830 3a2a4a 5a4670 8a7aa8")
		var sh := canvas(20, 22)
		shadow(sh, 10, 19, 8, 2.2)
		for spec in [[7, 19, 3, 12], [12, 19, 3, 16], [15, 19, 2, 8]]:
			var bx: int = spec[0]
			var by: int = spec[1]
			var hw: int = spec[2]
			var hh: int = spec[3]
			for y in range(by - hh, by + 1):
				var u := float(by - y) / hh
				var half := hw if u < 0.75 else int(ceil(hw * (1.0 - u) / 0.25))
				for x in range(bx - half, bx + half + 1):
					put(sh, x, y, cp[3] if x < bx else (cp[2] if x == bx else cp[1]))
			put(sh, bx - 1, by - hh + 2, cp[4])
		outline(sh, (cp[0] as Color).darkened(0.3))
		add(id, sh, Vector2i(10, 19))
	# arbusto com neve
	var sb := canvas(20, 16)
	shadow(sb, 10, 13, 8, 2.2)
	blob(sb, 10, 9, 7, 4.5, FOREST, 0.0, 0.25)
	blob(sb, 9, 6.5, 5.5, 2.4, SNOW.slice(2, 6), 0.2, 0.3)
	outline(sb, FOREST[0].darkened(0.4))
	add("snowbush", sb, Vector2i(10, 13))
	# capim alto (grama), em touceira
	for v in 2:
		var tg := canvas(18, 16)
		shadow(tg, 9, 13, 7, 2)
		for k in 3:
			tuft(tg, 5 + k * 4, 13, [GRASS[1], GRASS[2], GRASS[4], GRASS[5], GRASS[6]], 5, rng.randf_range(8.0, 11.0), 0.8)
		add("tallgrass_%d" % v, tg, Vector2i(9, 13))
	# pequenas ruínas: bloco de pedra lavrada e base de coluna quebrada
	for v in 2:
		var rb := canvas(22, 20)
		shadow(rb, 11, 16, 9, 2.5)
		_cube(rb, Vector2(11, 17), 5, 8, STONE)
		if v == 1:
			blob(rb, 9, 5, 2.4, 1.1, [GRASS[3], GRASS[4], GRASS[5]], 0.1, 0.3)
		outline(rb, STONE[0].darkened(0.4))
		add("ruinblock_%d" % v, rb, Vector2i(11, 16))
	var col := canvas(18, 24)
	shadow(col, 9, 21, 7, 2.2)
	for y in range(9, 21):
		for x in range(4, 14):
			var u := (x - 4) / 9.0
			put(col, x, y, STONE[1 + int(u * 3.99)] if u < 0.8 else STONE[2])
			if (x - 4) % 3 == 0 and y > 10:
				put(col, x, y, STONE[1])
	for x in range(4, 14):
		put(col, x, 9 + int(absf(sin(x * 1.3)) * 2.0), Color(0, 0, 0, 0))
	blob(col, 9, 9, 4.6, 2.0, STONE.slice(2, 6), 0.2, 0.25)
	blob(col, 6, 19, 2.6, 1.2, [GRASS[3], GRASS[4], GRASS[5]], 0.1, 0.3)
	outline(col, STONE[0].darkened(0.4))
	add("ruincolumn", col, Vector2i(9, 21))

## Bloco isométrico: tampa clara, face esquerda média, face direita escura.
func _cube(img: Image, base: Vector2, half: int, hgt: int, p: Array) -> void:
	var bx := int(base.x)
	var by := int(base.y) - half
	for x in range(-half * 2, half * 2 + 1):
		var edge := half - int(absf(x) / 2.0)
		# faces laterais: da borda de baixo da tampa até o chão
		for y in range(edge - hgt, edge + 1):
			var c: Color = p[3] if x < 0 else p[1]
			if y == edge:
				c = c.darkened(0.18)
			elif (y - edge + hgt) % 4 == 0 and absi(x) > 1:
				c = c.darkened(0.08)
			put(img, bx + x, by + y, c)
		# tampa
		for y in range(-edge - hgt, edge - hgt + 1):
			put(img, bx + x, by + y, p[5] if (x * 3 + y * 7) % 11 == 0 else p[4])

# ---------------- bichinhos (2 quadros: parado e pulando) ----------------
func _critters() -> void:
	var rabbit_sit := [
		"........oo..",
		".......opo..",
		".......obo..",
		".......obo..",
		"....ooobbbo.",
		"...obbbbbebo",
		"..obbbbbbbbn",
		"wobbbbbbbbo.",
		".obblbbllo..",
		"..oo.oooo...",
	]
	var rabbit_hop := [
		"..........oo..",
		".........opo..",
		"..........obo.",
		"......oooobbo.",
		"..oooobbbbbebo",
		"wobbbbbbbbbbbn",
		".obbbllbbbboo.",
		"..oo......oo..",
	]
	for kind in ["rabbit", "hare"]:
		var cols := {"o": Color("3a2a22"), "b": Color("9a7a5a"), "l": Color("c8aa86"), "w": Color("f4efe6"), "e": Color("1a1010"), "p": Color("d89a9a"), "n": Color("c87878")}
		if kind == "hare":
			cols = {"o": Color("5a6a80"), "b": Color("eef4fa"), "l": Color("ffffff"), "w": Color("ffffff"), "e": Color("1a1010"), "p": Color("e8b0b8"), "n": Color("d89a9a")}
		for k in 2:
			var rows: Array = rabbit_sit if k == 0 else rabbit_hop
			var w := 0
			for r in rows:
				w = maxi(w, r.length())
			var fixed := []
			for r in rows:
				fixed.append(r.rpad(w, "."))
			var img := canvas(16, 13)
			shadow(img, 7, 11, 5, 1.4)
			img.blend_rect(pixmap(fixed, cols), Rect2i(0, 0, w, fixed.size()), Vector2i(1, 2 if k == 0 else 0))
			add("%s_%d" % [kind, k], img, Vector2i(7, 11))
	var lizard := [
		["......ooooo....", "oo..oogggggooo.", ".ooogggggggggeo", "....ogoo.ogo..."],
		["......ooooo....", "...ooogggggooo.", "oooogggggggggeo", "...ogo..ogoo..."],
	]
	for k in 2:
		var img := canvas(17, 7)
		shadow(img, 8, 5, 6, 1)
		img.blend_rect(pixmap(lizard[k], {"o": Color("4a3a1a"), "g": Color("b0904a"), "e": Color("1a1010")}), Rect2i(0, 0, 15, 4), Vector2i(1, 1))
		add("lizard_%d" % k, img, Vector2i(8, 5))

# ---------------- empacota em um atlas ----------------
func _pack() -> void:
	var width := 512
	var x := 1
	var y := 1
	var row := 0
	var rects := {}
	for it in items:
		var img: Image = it[1]
		if x + img.get_width() + 1 > width:
			x = 1
			y += row + 1
			row = 0
		rects[it[0]] = [x, y, img.get_width(), img.get_height(), it[2].x, it[2].y]
		x += img.get_width() + 1
		row = maxi(row, img.get_height())
	var atlas := canvas(width, y + row + 1)
	for it in items:
		var r: Array = rects[it[0]]
		atlas.blend_rect(it[1], Rect2i(0, 0, r[2], r[3]), Vector2i(r[0], r[1]))
	atlas.save_png(ProjectSettings.globalize_path(OUT))
	var f := FileAccess.open(META, FileAccess.WRITE)
	f.store_string(JSON.stringify(rects, "\t"))
	print("details: %d peças, atlas %dx%d" % [items.size(), width, atlas.get_height()])

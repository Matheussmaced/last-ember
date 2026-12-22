## Recorta os trabalhadores da folha do autor (art_src/trabalhadores2.webp): a fileira de cima dá a frente
## de cada um; as costas vêm do desenho de costas em "Detalhes Extras", com chapéu e calça na cor de cada um.
## Gera assets/units/<id>.png (9 quadros de 60x48: 0 frente, 1 costas, 2..8 frente) e apaga máscaras antigas.
## Uso: godot --headless --path . --script res://tools/extract_workers.gd
extends SceneTree

const W := 60
const H := 48
const OUT := "res://assets/units/"
const TALL := 40
const TOP := Vector2i(58, 238)
const COLS := {
	"padrao": Vector2i(62, 238), "aventureiro": Vector2i(266, 440), "cacador": Vector2i(466, 640), "lenhador": Vector2i(662, 836),
	"minerador": Vector2i(856, 1030), "arqueiro_civil": Vector2i(1046, 1222), "construtor": Vector2i(1236, 1402), "campones": Vector2i(1406, 1534),
}
const BACK := Rect2i(24, 845, 92, 120)

func _initialize() -> void:
	var src := Image.new()
	src.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://art_src/trabalhadores2.webp"))
	src.convert(Image.FORMAT_RGBA8)
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "sprites.json"))
	var tpl := src.get_region(BACK)
	_clear(tpl)
	tpl = _keep_main(tpl)
	tpl = tpl.get_region(tpl.get_used_rect())
	for id in COLS:
		var c: Vector2i = COLS[id]
		var fig := src.get_region(Rect2i(c.x, TOP.x, c.y - c.x, TOP.y - TOP.x))
		_clear(fig)
		fig = _keep_main(fig)
		fig = fig.get_region(fig.get_used_rect())
		var small := _drop_specks(_scale_to(fig, TALL))
		var front := Image.create(W, H, false, Image.FORMAT_RGBA8)
		_place(front, small)
		var back := _back_from(front, tpl)
		var sheet := Image.create(W * 9, H, false, Image.FORMAT_RGBA8)
		for f in 9:
			sheet.blit_rect(back if f == 1 else front, Rect2i(0, 0, W, H), Vector2i(f * W, 0))
		sheet.save_png(OUT + id + ".png")
		meta[id] = {"frames": 9, "w": W, "h": H}
		for old in [OUT + id + "_mask.png", OUT + id + "_mask.png.import"]:
			if FileAccess.file_exists(old):
				DirAccess.remove_absolute(old)
	for gone in ["ferreiro", "pescador", "armeiro", "carpinteiro"]:
		if FileAccess.file_exists(OUT + gone + ".png"):
			DirAccess.remove_absolute(OUT + gone + ".png")
		meta.erase(gone)
	var f := FileAccess.open(OUT + "sprites.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	print("WORKERS_OK ", COLS.size())
	quit()

func _scale_to(i: Image, out_h: int) -> Image:
	var s := float(i.get_height()) / out_h
	var out_w := int(round(i.get_width() / s))
	var o := Image.create(out_w, out_h, false, Image.FORMAT_RGBA8)
	for y in out_h:
		for x in out_w:
			var sum := Vector3.ZERO
			var a := 0.0
			var total := 0.0
			var darkest := Color(1, 1, 1)
			for sy in range(int(y * s), maxi(int(y * s) + 1, int((y + 1) * s))):
				for sx in range(int(x * s), maxi(int(x * s) + 1, int((x + 1) * s))):
					var c := i.get_pixel(mini(sx, i.get_width() - 1), mini(sy, i.get_height() - 1))
					total += 1.0
					if c.a > 0.5:
						sum += Vector3(c.r, c.g, c.b)
						a += 1.0
						if c.v < darkest.v:
							darkest = c
			if a >= total * 0.5:
				var c := Color(sum.x / a, sum.y / a, sum.z / a)
				if darkest.v < 0.1 and c.v < 0.32:
					c = darkest
				c.s = minf(1.0, c.s * 1.06)
				c.v = clampf((c.v - 0.45) * 1.08 + 0.46, 0.0, 1.0)
				o.set_pixel(x, y, c)
	return o

func _lum(c: Color) -> float:
	return 0.3 * c.r + 0.59 * c.g + 0.11 * c.b

func _avg(img: Image, r: Rect2i) -> Color:
	var sum := Vector3.ZERO
	var n := 0
	for y in range(maxi(0, r.position.y), mini(img.get_height(), r.end.y)):
		for x in range(maxi(0, r.position.x), mini(img.get_width(), r.end.x)):
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.v > 0.2 and not _is_skin(c):
				sum += Vector3(c.r, c.g, c.b)
				n += 1
	return Color(sum.x / n, sum.y / n, sum.z / n) if n > 0 else Color(0.5, 0.35, 0.2)

## Costas: o desenho de costas do autor, com chapéu (topo) e calça (faixa de baixo) na cor da frente.
func _back_from(front: Image, tpl: Image) -> Image:
	var fu := front.get_used_rect()
	var t := _scale_to(tpl, fu.size.y)
	var tw := t.get_width()
	var th := t.get_height()
	var hat := _avg(front, Rect2i(fu.position.x, fu.position.y, fu.size.x, int(fu.size.y * 0.2)))
	var pants := _avg(front, Rect2i(fu.position.x + fu.size.x / 2 - 4, fu.position.y + int(fu.size.y * 0.7), 8, int(fu.size.y * 0.12)))
	var parts := [[0.0, 0.36, hat], [0.72, 0.87, pants]]
	for p in parts:
		var y0 := int(th * p[0])
		var y1 := int(th * p[1])
		var ref := 0.0
		var n := 0
		var pick := func(c: Color) -> bool:
			return c.a > 0.5 and c.v > 0.15 and not _is_skin(c)
		for y in range(y0, y1):
			for x in tw:
				if pick.call(t.get_pixel(x, y)):
					ref += _lum(t.get_pixel(x, y))
					n += 1
		ref /= maxi(1, n)
		var base: Color = p[2]
		for y in range(y0, y1):
			for x in tw:
				var c := t.get_pixel(x, y)
				if pick.call(c):
					var k := clampf(_lum(c) / maxf(0.05, ref), 0.4, 1.6)
					t.set_pixel(x, y, Color(clampf(base.r * k, 0, 1), clampf(base.g * k, 0, 1), clampf(base.b * k, 0, 1)))
	var b := Image.create(W, H, false, Image.FORMAT_RGBA8)
	_place(b, t)
	return b

func _clear(i: Image) -> void:
	var w := i.get_width()
	var h := i.get_height()
	var bg := i.get_pixel(1, 1)
	var seen := PackedByteArray()
	seen.resize(w * h)
	var st := PackedInt32Array()
	for x in w:
		st.append(x)
		st.append((h - 1) * w + x)
	for y in h:
		st.append(y * w)
		st.append(y * w + w - 1)
	while not st.is_empty():
		var k := st[st.size() - 1]
		st.remove_at(st.size() - 1)
		if seen[k]:
			continue
		seen[k] = 1
		var x := k % w
		var y := k / w
		var c := i.get_pixel(x, y)
		var d := Vector3(c.r - bg.r, c.g - bg.g, c.b - bg.b).length()
		# fundo azul-marinho (com degradê e moldura) e a sombra sob os pés
		var navy := c.b - c.r > 0.07 and c.v < 0.42 and c.s < 0.62
		var shadow := y > h - 24 and c.v < 0.26 and c.b - c.r > 0.05
		if d > 0.1 and not shadow and not navy:
			continue
		i.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0: st.append(k - 1)
		if x < w - 1: st.append(k + 1)
		if y > 0: st.append(k - w)
		if y < h - 1: st.append(k + w)

func _keep_main(i: Image) -> Image:
	var w := i.get_width()
	var h := i.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	var sizes := [0]
	var side := [false]
	for s in w * h:
		if label[s] != 0 or i.get_pixel(s % w, s / w).a < 0.5:
			continue
		var id := sizes.size()
		sizes.append(0)
		side.append(false)
		var st := PackedInt32Array([s])
		label[s] = id
		while not st.is_empty():
			var k := st[st.size() - 1]
			st.remove_at(st.size() - 1)
			sizes[id] += 1
			if k % w == 0 or k % w == w - 1 or k / w == 0 or k / w == h - 1:
				side[id] = true
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := k % w + d.x
				var ny := k / w + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var j := ny * w + nx
				if label[j] == 0 and i.get_pixel(nx, ny).a >= 0.5:
					label[j] = id
					st.append(j)
	var best: int = sizes.max()
	# linhas da moldura: componentes com no máximo 3 px de largura
	var x0 := []
	var x1 := []
	for n in sizes.size():
		x0.append(w)
		x1.append(-1)
	for s in w * h:
		if label[s] != 0:
			x0[label[s]] = mini(x0[label[s]], s % w)
			x1[label[s]] = maxi(x1[label[s]], s % w)
	var thin := []
	for n in sizes.size():
		thin.append(x1[n] - x0[n] <= 3)
	for s in w * h:
		if label[s] != 0 and sizes[label[s]] < best and (sizes[label[s]] < 60 or side[label[s]] or thin[label[s]]):
			i.set_pixel(s % w, s / w, Color(0, 0, 0, 0))
	return i

func _drop_specks(i: Image) -> Image:
	var w := i.get_width()
	var h := i.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	for s in w * h:
		if seen[s] or i.get_pixel(s % w, s / w).a < 0.5:
			continue
		var group := PackedInt32Array()
		var st := PackedInt32Array([s])
		seen[s] = 1
		while not st.is_empty():
			var k := st[st.size() - 1]
			st.remove_at(st.size() - 1)
			group.append(k)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				var nx := k % w + d.x
				var ny := k / w + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var j := ny * w + nx
				if not seen[j] and i.get_pixel(nx, ny).a >= 0.5:
					seen[j] = 1
					st.append(j)
		var gx0 := w
		var gx1 := -1
		for k in group:
			gx0 = mini(gx0, k % w)
			gx1 = maxi(gx1, k % w)
		# pontinhos soltos e linhas finas da moldura da folha
		if group.size() < 12 or gx1 - gx0 <= 1:
			for k in group:
				i.set_pixel(k % w, k / w, Color(0, 0, 0, 0))
	return i

func _place(cell: Image, s: Image) -> void:
	var u := s.get_used_rect()
	var sum := 0.0
	var n := 0
	for y in range(u.end.y - maxi(3, u.size.y / 6), u.end.y):
		for x in range(u.position.x, u.end.x):
			if s.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	var foot := int(round(sum / maxi(1, n)))
	var dx := clampi(W / 2 - foot, -u.position.x, W - u.end.x)
	cell.blit_rect(s, u, Vector2i(u.position.x + dx, H - 1 - u.size.y))

func _is_skin(c: Color) -> bool:
	return c.a > 0.5 and c.h > 0.02 and c.h < 0.11 and c.s > 0.22 and c.s < 0.62 and c.v > 0.6

## Costas: espelha a frente e cobre o rosto puxando, coluna a coluna, a cor de cima (cabelo ou capacete).

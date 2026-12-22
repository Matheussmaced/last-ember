## Recorta natureza e objetos da folha do autor (art_src/cenario.webp) para assets/scenery.
## Cada item: id no jogo, retângulo na folha (com folga) e altura final em pixels.
## A âncora (pé do objeto) vai para scenery.json; estes objetos não têm versão noturna acesa.
## Uso: godot --headless --path . --script res://tools/extract_scenery.gd
extends SceneTree

const OUT := "res://assets/scenery/"
const ITEMS := [
	["oak_0", Rect2i(22, 452, 102, 152), 62], ["oak_1", Rect2i(132, 452, 116, 156), 76], ["oak_2", Rect2i(252, 452, 138, 156), 88],
	["pine_0", Rect2i(394, 455, 100, 152), 70], ["pine_1", Rect2i(394, 455, 100, 152), 86],
	["shrub", Rect2i(496, 498, 84, 96), 30], ["fern", Rect2i(582, 500, 92, 94), 26], ["flowers", Rect2i(676, 512, 84, 78), 22],
	["rock_0", Rect2i(758, 508, 88, 86), 28], ["rock_1", Rect2i(846, 462, 134, 136), 44], ["pillar", Rect2i(982, 470, 78, 128), 40],
	["barrels", Rect2i(36, 740, 76, 92), 24], ["crate", Rect2i(146, 740, 90, 92), 22], ["chest", Rect2i(266, 740, 84, 92), 22],
	["hay", Rect2i(376, 744, 100, 86), 20], ["campfire", Rect2i(492, 730, 102, 104), 28], ["sign", Rect2i(616, 730, 78, 108), 30],
	["lamp", Rect2i(740, 726, 76, 118), 38], ["banner", Rect2i(856, 726, 60, 118), 36],
	["barricade", Rect2i(22, 876, 106, 102), 30], ["fence", Rect2i(136, 880, 118, 94), 26], ["cart", Rect2i(398, 866, 106, 112), 36],
	["tent", Rect2i(506, 866, 114, 112), 50], ["totem", Rect2i(750, 862, 70, 120), 40], ["statue", Rect2i(840, 862, 96, 126), 44],
	["ruin", Rect2i(996, 750, 134, 118), 64], ["bones", Rect2i(1140, 766, 104, 88), 18],
]
## Torres: id, retângulo; cada uma vira 10 níveis que crescem, e do 7 em diante ganham contorno dourado.
const TOWERS := [
	["archer_tower", Rect2i(20, 84, 132, 206)], ["mage_tower", Rect2i(158, 84, 130, 206)], ["cannon_tower", Rect2i(288, 84, 134, 206)],
	["ballista_tower", Rect2i(552, 84, 130, 206)], ["frost_tower", Rect2i(686, 84, 128, 206)], ["fire_tower", Rect2i(812, 84, 130, 206)],
]
## Construções: id, retângulo, largura final dos três estágios.
const BUILDINGS := [
	["barracks", Rect2i(1090, 80, 158, 146), [118, 128, 140]], ["blacksmith", Rect2i(1248, 80, 140, 144), [84, 92, 100]],
	["market", Rect2i(1384, 256, 134, 148), [82, 88, 94]], ["town_hall", Rect2i(1090, 252, 158, 156), [130, 140, 150]],
]

func _initialize() -> void:
	var src := Image.new()
	src.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://art_src/cenario.webp"))
	src.convert(Image.FORMAT_RGBA8)
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "scenery.json"))
	for it in ITEMS:
		var id: String = it[0]
		var fig := src.get_region(it[1])
		_clear(fig)
		fig = _keep_big(fig)
		fig = fig.get_region(fig.get_used_rect())
		var out := _quantize(_scale_to(fig, it[2]), 24)
		out = out.get_region(out.get_used_rect())
		out.save_png(OUT + id + ".png")
		var w := out.get_width()
		var h := out.get_height()
		meta[id] = {"lit": false, "x": float(_foot_x(out)), "y": float(h - maxi(2, int(w * 0.16)))}
		for old in [OUT + id + "_lit.png", OUT + id + "_lit.png.import"]:
			if FileAccess.file_exists(old):
				DirAccess.remove_absolute(old)
	for tw in TOWERS:
		var fig := _cut(src, tw[1])
		for lv in range(1, 11):
			var out := _pixel2(fig, int(round(fig.get_height() * (0.56 + 0.04 * lv))))
			out = out.get_region(out.get_used_rect())
			if lv >= 7:
				out = _trim(out, Color("ffd65a") if lv == 10 else Color("c9a24a"))
			_save(meta, "%s_lv%d" % [tw[0], lv], out, 0.23)
	for b in BUILDINGS:
		var fig := _cut(src, b[1])
		for st in 3:
			var wid: int = b[2][st]
			var out := _pixel2(fig, int(round(fig.get_height() * float(wid) / fig.get_width())))
			_save(meta, "%s_%d" % [b[0], st], out.get_region(out.get_used_rect()), 0.24)
	var f := FileAccess.open(OUT + "scenery.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t", true))
	f.close()
	print("SCENERY_OK ", ITEMS.size())
	quit()

## Desenho grande nítido: reduz para metade da altura final (a grade real do desenho), limita a paleta
## e dobra cada pixel. Assim as bordas ficam retas em vez de borradas.
func _pixel2(fig: Image, out_h: int) -> Image:
	var small := _quantize(_scale_to(fig, out_h / 2), 32)
	small.resize(small.get_width() * 2, small.get_height() * 2, Image.INTERPOLATE_NEAREST)
	return small

## Paleta limitada (k-médias nas cores opacas): tira os tons lamacentos da redução.
func _quantize(i: Image, k: int) -> Image:
	var cols: Array[Vector3] = []
	for y in i.get_height():
		for x in i.get_width():
			var c := i.get_pixel(x, y)
			if c.a > 0.5:
				cols.append(Vector3(c.r, c.g, c.b))
	if cols.size() <= k:
		return i
	var sorted := cols.duplicate()
	sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x * 0.3 + a.y * 0.59 + a.z * 0.11 < b.x * 0.3 + b.y * 0.59 + b.z * 0.11)
	var cent: Array[Vector3] = []
	for n in k:
		cent.append(sorted[int((n + 0.5) * sorted.size() / k)])
	var near := func(c: Vector3) -> int:
		var best := 0
		var bd := 99.0
		for n in cent.size():
			var d := c.distance_squared_to(cent[n])
			if d < bd:
				bd = d
				best = n
		return best
	for it in 6:
		var sum: Array[Vector3] = []
		var cnt: Array[int] = []
		for n in k:
			sum.append(Vector3.ZERO)
			cnt.append(0)
		for c in cols:
			var n: int = near.call(c)
			sum[n] += c
			cnt[n] += 1
		for n in k:
			if cnt[n] > 0:
				cent[n] = sum[n] / cnt[n]
	var o: Image = i.duplicate()
	for y in i.get_height():
		for x in i.get_width():
			var c := i.get_pixel(x, y)
			if c.a > 0.5:
				var p: Vector3 = cent[near.call(Vector3(c.r, c.g, c.b))]
				o.set_pixel(x, y, Color(p.x, p.y, p.z))
	return o

func _cut(src: Image, r: Rect2i) -> Image:
	var fig := src.get_region(r)
	_clear(fig)
	fig = _keep_big(fig)
	return fig.get_region(fig.get_used_rect())

func _save(meta: Dictionary, id: String, out: Image, base: float) -> void:
	out.save_png(OUT + id + ".png")
	meta[id] = {"lit": false, "x": float(_foot_x(out)), "y": float(out.get_height() - int(out.get_width() * base))}
	for old in [OUT + id + "_lit.png", OUT + id + "_lit.png.import"]:
		if FileAccess.file_exists(old):
			DirAccess.remove_absolute(old)

## Contorno de 1 pixel em volta do desenho, para os níveis altos das torres.
func _trim(i: Image, col: Color) -> Image:
	var o := Image.create(i.get_width() + 2, i.get_height() + 2, false, Image.FORMAT_RGBA8)
	o.blit_rect(i, Rect2i(Vector2i.ZERO, i.get_size()), Vector2i(1, 1))
	var src: Image = o.duplicate()
	for y in o.get_height():
		for x in o.get_width():
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p := Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < o.get_width() and p.y < o.get_height() and src.get_pixel(p.x, p.y).a > 0.5 and p.y < o.get_height() * 0.75:
					o.set_pixel(x, y, col)
					break
	return o

## Fundo azul-marinho da folha (e as molduras dos painéis) viram transparente, a partir das bordas.
func _clear(i: Image) -> void:
	var w := i.get_width()
	var h := i.get_height()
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
		var navy := c.b > c.r + 0.04 and c.b >= c.g and c.v < 0.3 and c.s < 0.6
		if not navy:
			continue
		i.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0: st.append(k - 1)
		if x < w - 1: st.append(k + 1)
		if y > 0: st.append(k - w)
		if y < h - 1: st.append(k + w)

## Mantém os pedaços grandes (flores e cercas têm partes soltas); tira letras e riscos das molduras.
func _keep_big(i: Image) -> Image:
	var w := i.get_width()
	var h := i.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	var sizes := [0]
	var boxes := [Rect2i()]
	for s in w * h:
		if label[s] != 0 or i.get_pixel(s % w, s / w).a < 0.5:
			continue
		var id := sizes.size()
		sizes.append(0)
		var box := Rect2i(s % w, s / w, 1, 1)
		var st := PackedInt32Array([s])
		label[s] = id
		while not st.is_empty():
			var k := st[st.size() - 1]
			st.remove_at(st.size() - 1)
			sizes[id] += 1
			box = box.merge(Rect2i(k % w, k / w, 1, 1))
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var nx := k % w + d.x
				var ny := k / w + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var j := ny * w + nx
				if label[j] == 0 and i.get_pixel(nx, ny).a >= 0.5:
					label[j] = id
					st.append(j)
		boxes.append(box)
	var best: int = sizes.max()
	for s in w * h:
		var l := label[s]
		if l == 0:
			continue
		var b: Rect2i = boxes[l]
		var thin := b.size.x <= 3 or b.size.y <= 3
		if sizes[l] < best * 0.06 or thin:
			i.set_pixel(s % w, s / w, Color(0, 0, 0, 0))
	return i

func _scale_to(i: Image, out_h: int) -> Image:
	var s := float(i.get_height()) / out_h
	var out_w := maxi(1, int(round(i.get_width() / s)))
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
				if darkest.v < 0.1 and c.v < 0.3:
					c = darkest
				c.s = minf(1.0, c.s * 1.05)
				c.v = clampf((c.v - 0.45) * 1.06 + 0.46, 0.0, 1.0)
				o.set_pixel(x, y, c)
	return o

## Centro horizontal da base (último quarto do desenho).
func _foot_x(i: Image) -> int:
	var sum := 0.0
	var n := 0
	var h := i.get_height()
	for y in range(h - maxi(2, h / 4), h):
		for x in i.get_width():
			if i.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	return int(round(sum / maxi(1, n)))

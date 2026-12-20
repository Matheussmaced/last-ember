## Recorta as folhas enviadas pelo autor (art_src/9.webp e 10.webp) em folhas de jogo.
## Uso: godot --headless --path . --script res://tools/extract_sprites.gd
extends SceneTree

const OUT := "res://assets/units/"
const UNIT_W := 60
const UNIT_H := 48
const ROWS_A := [[203, 293], [294, 381], [382, 474]]
const ROWS_B := [[714, 809], [812, 903], [906, 998]]
const PEOPLE := {
	"guerreiro": [ROWS_A, [[38, 112], [118, 200], [208, 278]], [85, 66, 205, 202]],
	"arqueiro": [ROWS_A, [[310, 392], [393, 470], [470, 552]], [360, 73, 467, 202]],
	"mago": [[[203, 300], [302, 384], [385, 475]], [[572, 640], [645, 716], [722, 804]], [610, 69, 730, 202]],
	"sacerdote": [ROWS_A, [[824, 882], [895, 959], [968, 1040]], [874, 73, 979, 202]],
	"assassino": [ROWS_A, [[1068, 1136], [1137, 1198], [1199, 1258]], [1111, 70, 1214, 202]],
	"campones": [ROWS_B, [[44, 106], [130, 188], [212, 266]], [112, 582, 224, 710]],
	"construtor": [ROWS_B, [[316, 378], [390, 456], [470, 544]], [376, 583, 476, 710]],
	"lenhador": [ROWS_B, [[577, 648], [655, 716], [728, 794]], [626, 577, 730, 706]],
	"minerador": [ROWS_B, [[826, 882], [898, 956], [968, 1040]], [877, 581, 993, 710]],
	"guerreira": [ROWS_B, [[1076, 1137], [1143, 1199], [1209, 1264]], [1116, 576, 1215, 712]],
}
## id: [tolerância do fundo, retângulos]
const MONSTERS := {
	"goblin": [0.04, [[45, 68, 62, 76], [122, 63, 70, 80], [203, 73, 70, 70], [45, 157, 72, 72], [128, 150, 70, 80], [216, 158, 76, 72]]],
	"skeleton": [0.04, [[331, 64, 86, 84], [440, 64, 86, 84], [339, 151, 84, 82], [447, 151, 80, 82]]],
	"orc": [0.04, [[585, 59, 87, 86], [690, 64, 112, 82], [605, 145, 86, 91], [705, 148, 96, 85]]],
	"wolf": [0.03, [[850, 64, 100, 80], [963, 63, 112, 82], [880, 146, 110, 86], [1001, 147, 104, 84]]],
	"spider": [0.03, [[1172, 64, 130, 96], [1320, 64, 130, 93], [1246, 150, 122, 86], [1389, 149, 113, 83]]],
	"zombie": [0.035, [[43, 292, 62, 86], [128, 290, 60, 88], [211, 291, 62, 88], [41, 378, 62, 86], [128, 378, 60, 86], [213, 378, 60, 86]]],
	"bat": [0.035, [[345, 299, 103, 63], [450, 299, 104, 64], [339, 392, 104, 60], [450, 394, 106, 64]]],
	"golem": [0.04, [[592, 291, 118, 98], [728, 292, 106, 98], [626, 384, 115, 96], [754, 396, 76, 78]]],
	"dark_mage": [0.055, [[876, 292, 80, 90], [971, 293, 84, 90], [1067, 293, 78, 88], [877, 382, 88, 90], [978, 383, 70, 88], [1072, 383, 70, 88]]],
	"demon": [0.04, [[1190, 292, 104, 96], [1309, 306, 88, 82], [1405, 305, 84, 80], [1222, 396, 86, 78], [1322, 392, 80, 82], [1407, 385, 96, 86]]],
	"spectral": [0.15, [[32, 530, 80, 94], [124, 532, 82, 96], [214, 530, 74, 100], [32, 627, 80, 92], [128, 628, 76, 94], [222, 628, 80, 98]]],
	"slime": [0.05, [[368, 547, 70, 60], [456, 534, 60, 74], [417, 594, 56, 66], [372, 659, 64, 58], [464, 660, 64, 56]]],
	"dark_archer": [0.04, [[599, 537, 78, 94], [687, 536, 78, 95], [774, 536, 74, 94], [610, 633, 84, 93], [720, 631, 92, 93]]],
	"barbarian": [0.04, [[898, 534, 98, 96], [1002, 530, 136, 101], [924, 632, 80, 97], [1022, 631, 86, 97]]],
	"black_knight": [0.035, [[1240, 520, 232, 210]]],
	"dragon": [0.04, [[50, 772, 436, 232]]],
	"lich": [0.06, [[608, 757, 304, 243]]],
	"elder_golem": [0.04, [[1086, 779, 330, 230]]],
}
## Brilhos: fundo tingido em volta dos orbes sai com tolerância maior; -1 apaga (rótulo).
const HOT := [[Rect2i(1022, 318, 36, 62), 0.3], [Rect2i(928, 395, 38, 60), 0.3], [Rect2i(842, 755, 70, 84), 0.34], [Rect2i(600, 750, 242, 26), -1.0], [Rect2i(1252, 779, 52, 12), 0.2]]
var meta := {}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var people := _load("9.webp")
	for id in PEOPLE:
		_person(people, id)
	var monsters := _load("10.webp")
	for id in MONSTERS:
		_monster(monsters, id)
	var f := FileAccess.open(OUT + "sprites.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	print("SPRITES_OK")
	quit()

func _load(name: String) -> Image:
	var i := Image.new()
	i.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://art_src/" + name))
	i.convert(Image.FORMAT_RGBA8)
	return i

func _person(src: Image, id: String) -> void:
	var spec: Array = PEOPLE[id]
	var sheet := Image.create(UNIT_W * 9, UNIT_H, false, Image.FORMAT_RGBA8)
	var mask := Image.create(UNIT_W * 9, UNIT_H, false, Image.FORMAT_RGBA8)
	for r in 3:
		for c in 3:
			var rows: Array = spec[0][r]
			var cols: Array = spec[1][c]
			var cell := src.get_region(Rect2i(cols[0], rows[0], cols[1] - cols[0], rows[1] - rows[0]))
			var small := _shrink(_keep_main(cell, 25))
			_place(sheet, small, (r * 3 + c) * UNIT_W, UNIT_W, UNIT_H)
	_mask(sheet, mask, id, UNIT_W)
	sheet.save_png(OUT + id + ".png")
	mask.save_png(OUT + id + "_mask.png")
	meta[id] = {"frames": 9, "w": UNIT_W, "h": UNIT_H}
	var p: Array = spec[2]
	var big := _keep_main(src.get_region(Rect2i(p[0], p[1], p[2] - p[0], p[3] - p[1])), 25)
	big = _shrink(big)
	var pm := Image.create(big.get_width(), big.get_height(), false, Image.FORMAT_RGBA8)
	_mask(big, pm, id, big.get_width())
	big.save_png(OUT + id + "_big.png")
	pm.save_png(OUT + id + "_big_mask.png")

func _monster(src: Image, id: String) -> void:
	var rects: Array = MONSTERS[id][1]
	var parts: Array[Image] = []
	var w := 0
	var h := 0
	for r in rects:
		var cell := src.get_region(Rect2i(r[0], r[1], r[2], r[3]))
		var s := _shrink(_keep_main(_clear_bg(cell, MONSTERS[id][0], Vector2i(r[0], r[1])), 60))
		var u := s.get_used_rect()
		s = s.get_region(u)
		parts.append(s)
		w = maxi(w, u.size.x + 14)
		h = maxi(h, u.size.y + 3)
	var sheet := Image.create(w * parts.size(), h, false, Image.FORMAT_RGBA8)
	for k in parts.size():
		_place(sheet, parts[k], k * w, w, h)
	sheet.save_png(OUT + id + ".png")
	meta[id] = {"frames": parts.size(), "w": w, "h": h}

## Centraliza pelos pés e alinha na base.
func _place(sheet: Image, s: Image, x0: int, w: int, h: int) -> void:
	var u := s.get_used_rect()
	if u.size.x == 0:
		push_error("quadro vazio")
		return
	var sum := 0.0
	var n := 0
	for y in range(u.end.y - maxi(4, u.size.y / 6), u.end.y):
		for x in range(u.position.x, u.end.x):
			if s.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	var foot := int(round(sum / maxi(1, n))) - u.position.x
	var dx := clampi(w / 2 - foot, 1, maxi(1, w - u.size.x - 1))
	sheet.blit_rect(s, u, Vector2i(x0 + dx, h - 1 - u.size.y))

func _clear_bg(i: Image, base_thr: float, origin: Vector2i) -> Image:
	var w := i.get_width()
	var h := i.get_height()
	var va := Vector3(0.2196, 0.1961, 0.2275)
	var vb := Vector3(0.1569, 0.1412, 0.1804)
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
		var v := Vector3(c.r, c.g, c.b)
		var t := clampf((v - vb).dot(va - vb) / (va - vb).length_squared(), -0.5, 1.3)
		var thr := base_thr
		for spot in HOT:
			if spot[0].has_point(origin + Vector2i(x, y)):
				thr = 9.0 if spot[1] < 0.0 else spot[1]
		if v.distance_to(vb.lerp(va, t)) > thr:
			continue
		i.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0: st.append(k - 1)
		if x < w - 1: st.append(k + 1)
		if y > 0: st.append(k - w)
		if y < h - 1: st.append(k + w)
	return i

## Mantém o maior componente e os que tenham ao menos min_px (descarta sobras).
func _keep_main(i: Image, min_px: int) -> Image:
	var w := i.get_width()
	var h := i.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	var sizes := [0]
	var touches := [false]
	for s in w * h:
		if label[s] != 0 or i.get_pixel(s % w, s / w).a < 0.5:
			continue
		var id := sizes.size()
		sizes.append(0)
		touches.append(false)
		var st := PackedInt32Array([s])
		label[s] = id
		while not st.is_empty():
			var k := st[st.size() - 1]
			st.remove_at(st.size() - 1)
			sizes[id] += 1
			var x := k % w
			var y := k / w
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				touches[id] = true
			for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var nx: int = x + d[0]
				var ny: int = y + d[1]
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var j := ny * w + nx
				if label[j] == 0 and i.get_pixel(nx, ny).a >= 0.5:
					label[j] = id
					st.append(j)
	var best: int = sizes.max()
	for s in w * h:
		var id := label[s]
		if id == 0 or (sizes[id] < best and (sizes[id] < min_px or touches[id])):
			i.set_pixel(s % w, s / w, Color(0, 0, 0, 0))
	return i

## Reduz 2x (o "pixel" da folha original tem 2 px) com bordas duras.
func _shrink(i: Image) -> Image:
	var w := i.get_width() / 2
	var h := i.get_height() / 2
	var o := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var r := 0.0
			var g := 0.0
			var b := 0.0
			var a := 0.0
			for d in [[0, 0], [1, 0], [0, 1], [1, 1]]:
				var c := i.get_pixel(x * 2 + d[0], y * 2 + d[1])
				r += c.r * c.a
				g += c.g * c.a
				b += c.b * c.a
				a += c.a
			if a >= 2.0:
				var c := Color(r / a, g / a, b / a)
				c.s = minf(1.0, c.s * 1.06)
				# leve contraste para recuperar a nitidez
				c.v = clampf((c.v - 0.45) * 1.12 + 0.46, 0.0, 1.0)
				o.set_pixel(x, y, c)
	return o

## Máscara de recoloração: R = roupa, G = cabelo, B = pele.
func _mask(s: Image, m: Image, id: String, cell: int) -> void:
	for y in s.get_height():
		for x in s.get_width():
			var c := s.get_pixel(x, y)
			if c.a < 0.5 or c.v < 0.16:
				continue
			var fy := float(y) / s.get_height()
			var fx := float(x % cell) / cell
			var red := (c.h < 0.035 or c.h > 0.93) and c.s > 0.5
			var skin := c.h > 0.02 and c.h < 0.12 and c.s > 0.2 and c.s < 0.68 and c.v > 0.62
			var brown := c.h < 0.1 and c.s > 0.25 and c.v < 0.56
			var out := Color(0, 0, 0, 1)
			match id:
				"guerreiro":
					if fy < 0.5 and brown: out.g = 1.0
					elif skin: out.b = 1.0
					elif red and fy > 0.4: out.r = 1.0
				"guerreira":
					if fy < 0.56 and (red or (c.h < 0.06 and c.s > 0.55)): out.g = 1.0
					elif skin: out.b = 1.0
					elif c.h > 0.55 and c.h < 0.78 and fy > 0.4 and fx < 0.6: out.r = 1.0
				"arqueiro":
					if c.h > 0.18 and c.h < 0.48 and c.s > 0.25: out.r = 1.0
					elif skin and fy < 0.7: out.b = 1.0
				"mago":
					if fx > 0.72: pass
					elif c.h > 0.62 and c.h < 0.88 and c.s > 0.2: out.r = 1.0
					elif c.s < 0.22 and c.v > 0.5 and fy < 0.75: out.g = 1.0
					elif skin and fy < 0.6: out.b = 1.0
				"sacerdote":
					if c.h > 0.07 and c.h < 0.16 and c.s > 0.5 and c.v > 0.5: out.r = 1.0
					elif skin and c.s > 0.32 and fy < 0.5 and fx > 0.3: out.b = 1.0
				"assassino":
					if red: out.r = 1.0
					elif skin: out.b = 1.0
			m.set_pixel(x, y, out)

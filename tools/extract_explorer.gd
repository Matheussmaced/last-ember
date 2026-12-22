## Recorta as 18 aparências do explorador da folha enviada pelo autor (art_src/explorador.webp).
## Gera assets/units/explorer_looks.png (por aparência: frente e costas, 60x48 cada),
## explorer_skin.png (máscara da pele, mesma disposição) e explorer_faces.png (rostos 40x40, mais detalhados).
## Uso: godot --headless --path . --script res://tools/extract_explorer.gd
extends SceneTree

const W := 60
const H := 48
const FACE := 40
const BG := Color("2b2f40")
## Faixas das duas linhas de "Variedades de Aparência" na folha.
const ROWS := [Vector2i(58, 205), Vector2i(205, 352)]
const PANEL_X := Vector2i(318, 1222)
const OUT := "res://assets/units/"

func _initialize() -> void:
	var src := Image.new()
	src.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://art_src/explorador.webp"))
	src.convert(Image.FORMAT_RGBA8)
	var looks := Image.create(W * 36, H, false, Image.FORMAT_RGBA8)
	var skin := Image.create(W * 36, H, false, Image.FORMAT_RGBA8)
	var faces := Image.create(FACE * 18, FACE, false, Image.FORMAT_RGBA8)
	var n := 0
	for band: Vector2i in ROWS:
		var region := src.get_region(Rect2i(PANEL_X.x, band.x, PANEL_X.y - PANEL_X.x, band.y - band.x))
		_clear(region)
		for col in 9:
			var span := Vector2i(col * 100 + 2, col * 100 + 102)
			if n >= 18:
				break
			var fig := region.get_region(Rect2i(span.x, 0, span.y - span.x, region.get_height()))
			fig = _keep_main(fig)
			var u := fig.get_used_rect()
			fig = fig.get_region(u)
			var small := _drop_specks(_shrink(fig, 3))
			var front := Image.create(W, H, false, Image.FORMAT_RGBA8)
			_place(front, small)
			var back := _back_from(front, n)
			looks.blit_rect(front, Rect2i(0, 0, W, H), Vector2i(n * 2 * W, 0))
			looks.blit_rect(back, Rect2i(0, 0, W, H), Vector2i((n * 2 + 1) * W, 0))
			for k in 2:
				var img := front if k == 0 else back
				for y in H:
					for x in W:
						if _is_skin(img.get_pixel(x, y)) and y < H * 0.62:
							skin.set_pixel((n * 2 + k) * W + x, y, Color.WHITE)
			# rosto: a mesma figura reduzida só pela metade, recortada na cabeça
			var mid := _shrink(fig, 2)
			var mu := mid.get_used_rect()
			var head := Rect2i(mu.position.x + mu.size.x / 2 - FACE / 2 + 2, mu.position.y, FACE, FACE)
			faces.blit_rect(mid, head, Vector2i(n * FACE, 0))
			n += 1
	looks.save_png(OUT + "explorer_looks.png")
	skin.save_png(OUT + "explorer_skin.png")
	faces.save_png(OUT + "explorer_faces.png")
	print("EXPLORER_OK ", n)
	quit()

## Fundo e sombra pintada: apagados a partir das bordas, sem atravessar o contorno do boneco.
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
		if not _is_bg(c, y > h - 26):
			continue
		i.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0: st.append(k - 1)
		if x < w - 1: st.append(k + 1)
		if y > 0: st.append(k - w)
		if y < h - 1: st.append(k + w)

func _is_bg(c: Color, near_feet: bool) -> bool:
	var d := Vector3(c.r - BG.r, c.g - BG.g, c.b - BG.b).length()
	if d < 0.05:
		return true
	# sombra azulada sob os pés
	return near_feet and c.v >= 0.075 and c.v < 0.24 and c.b - c.r >= 0.05 and c.b >= c.g

## Colunas ocupadas, separadas por vãos.
func _columns(i: Image) -> Array:
	var used := []
	for x in i.get_width():
		var n := 0
		for y in i.get_height():
			if i.get_pixel(x, y).a > 0.5:
				n += 1
		used.append(n > 1)
	var spans := []
	var start := -1
	for x in used.size():
		if used[x] and start < 0:
			start = x
		elif not used[x] and start >= 0:
			if x - start > 30:
				spans.append(Vector2i(start, x))
			start = -1
	return spans

## Mantém o maior pedaço e os que tenham tamanho razoável (descarta sobras do vizinho).
func _keep_main(i: Image) -> Image:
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
			if x == 0 or x == w - 1:
				touches[id] = true
			var y := k / w
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var j := ny * w + nx
				if label[j] == 0 and i.get_pixel(nx, ny).a >= 0.5:
					label[j] = id
					st.append(j)
	var best: int = sizes.max()
	for s in w * h:
		var sx := s % w
		if label[s] != 0 and sizes[label[s]] < best and (sizes[label[s]] < 40 or touches[label[s]]):
			i.set_pixel(s % w, s / w, Color(0, 0, 0, 0))
	return i

## Reduz por k: média dos pontos opacos, com leve contraste para manter a nitidez.
func _shrink(i: Image, k: int) -> Image:
	var w := i.get_width() / k
	var h := i.get_height() / k
	var o := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var sum := Vector3.ZERO
			var a := 0.0
			var darkest := Color(1, 1, 1)
			for dy in k:
				for dx in k:
					var c := i.get_pixel(x * k + dx, y * k + dy)
					if c.a > 0.5:
						sum += Vector3(c.r, c.g, c.b)
						a += 1.0
						if c.v < darkest.v:
							darkest = c
			if a >= k * k * 0.5:
				var c := Color(sum.x / a, sum.y / a, sum.z / a)
				# contorno: se a célula tem um ponto quase preto, ele vence (linhas finas não somem)
				if darkest.v < 0.09 and c.v < 0.3:
					c = darkest
				c.s = minf(1.0, c.s * 1.08)
				c.v = clampf((c.v - 0.45) * 1.1 + 0.46, 0.0, 1.0)
				o.set_pixel(x, y, c)
	return o

## Centra pelos pés, na base do quadro.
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

## Costas: espelha a frente, cobre o rosto com a cor do cabelo (ou do capuz) e põe a mochila no meio das costas.
func _back(front: Image) -> Image:
	var b := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			b.set_pixel(W - 1 - x, y, front.get_pixel(x, y))
	var u := b.get_used_rect()
	var tall := u.size.y
	var face := Rect2i()
	var cx0 := 0.0
	var cn := 0
	for y in range(u.end.y - 4, u.end.y):
		for x in W:
			if b.get_pixel(x, y).a > 0.5:
				cx0 += x
				cn += 1
	var fc := int(cx0 / maxi(1, cn))
	for y in range(u.position.y + int(tall * 0.2), u.position.y + int(tall * 0.42)):
		for x in range(fc - 9, fc + 9):
			if _is_skin(b.get_pixel(x, y)):
				face = Rect2i(x, y, 1, 1) if face.size == Vector2i.ZERO else face.merge(Rect2i(x, y, 1, 1))
	var neck := u.position.y + int(tall * 0.45)
	if face.size != Vector2i.ZERO:
		face = face.grow(1)
		neck = face.end.y
		# nuca: cada coluna do rosto puxa para baixo a cor de cabelo (ou capuz) mais próxima acima dela,
		# escurecendo aos poucos; o contorno da cabeça fica
		var orig: Image = b.duplicate()
		for x in range(face.position.x, face.end.x):
			var hair := Color(0.32, 0.2, 0.14)
			for y in range(face.position.y - 1, u.position.y, -1):
				var c: Color = orig.get_pixel(x, y)
				if c.a > 0.5 and c.v > 0.2 and not _is_skin(c):
					hair = c
					break
			for y in range(face.position.y, face.end.y):
				var c: Color = orig.get_pixel(x, y)
				if c.a < 0.5:
					continue
				var edge: bool = orig.get_pixel(x - 1, y).a < 0.5 or orig.get_pixel(x + 1, y).a < 0.5 or y == face.end.y - 1
				if edge and c.v < 0.15:
					continue
				var k := float(y - face.position.y) / maxf(1.0, face.size.y)
				b.set_pixel(x, y, hair.darkened(0.04 + 0.3 * k))
	# mochila no meio das costas
	var cx := 0.0
	var m := 0
	for y in range(u.end.y - 4, u.end.y):
		for x in W:
			if b.get_pixel(x, y).a > 0.5:
				cx += x
				m += 1
	var mid := int(round(cx / maxi(1, m)))
	var pw := 11
	var ph := 11
	var top := neck + 2
	var pack := [Color("1d1420"), Color("5a3a22"), Color("7c5430"), Color("9c6c3c"), Color("c9a25a")]
	for y in ph:
		for x in pw:
			var px := mid - pw / 2 + x
			var py := top + y
			var c: Color
			if x == 0 or x == pw - 1 or y == 0 or y == ph - 1:
				c = pack[0]
			elif y == 4:
				c = pack[1]
			elif y < 4:
				c = pack[3] if x < pw - 3 else pack[2]
			else:
				c = pack[2] if x < pw - 3 else pack[1]
			if y == 5 and (x == pw / 2):
				c = pack[4]
			b.set_pixel(px, py, c)
	# saco de dormir enrolado em cima
	for y in 4:
		for x in pw + 2:
			var px := mid - pw / 2 - 1 + x
			var py := top - 3 + y
			var c := Color("8a8274") if y == 1 else Color("b4ab96")
			if x == 0 or x == pw + 1 or y == 0 or y == 3:
				c = Color("1d1420")
			elif x == 3 or x == pw - 2:
				c = Color("6a4a2c")
			b.set_pixel(px, py, c)
	return b

## Apaga pontinhos soltos (menos de 12 pontos ligados), sobras da sombra ou do fundo.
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
		if group.size() < 12:
			for k in group:
				i.set_pixel(k % w, k / w, Color(0, 0, 0, 0))
	return i

## ---- costas a partir do desenho do autor (art_src/explorador_costas.png, quinto quadro) ----
## Por aparência: "hair" recolore o cabelo; "hood" troca a cabeça por capuz; "hat" põe o chapéu da frente por cima.
## "coat" pinta a roupa visível atrás da mochila (manto, casaco). Cores em hex quando a amostra da frente engana.
const BACKS := [
	{"head": "hair"}, {"head": "hair"}, {"head": "hair"}, {"head": "hair"},
	{"head": "hood", "coat": true}, {"head": "hood", "coat": true}, {"head": "hat", "hair": "2a2630"}, {"head": "hat", "hair": "6b3a22"},
	{"head": "hood", "coat": true}, {"head": "hood", "coat": true}, {"head": "hood", "coat": true}, {"head": "hood", "coat": true},
	{"head": "hood", "coat": true}, {"head": "hat", "hair": "5a3a24", "coat": true, "cloth": "7a5232"}, {"head": "hair", "coat": true, "cloth": "8a5a34"},
	{"head": "hair", "coat": true, "cloth": "2f4a7a"}, {"head": "hood", "coat": true}, {"head": "hood", "coat": true},
]
var _template: Image

func _back_template() -> Image:
	if _template == null:
		var src := Image.load_from_file("res://art_src/explorador_costas.png")
		src.convert(Image.FORMAT_RGBA8)
		var t := src.get_region(Rect2i(298, 40, 84, 105))
		var bg := t.get_pixel(2, 2)
		var w := t.get_width()
		var h := t.get_height()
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
			var c := t.get_pixel(k % w, k / w)
			var d := Vector3(c.r - bg.r, c.g - bg.g, c.b - bg.b).length()
			var shadow := c.b - c.r > 0.06 and c.v < 0.3 and k / w > h - 22
			if d > 0.07 and not shadow:
				continue
			t.set_pixel(k % w, k / w, Color(0, 0, 0, 0))
			var x := k % w
			var y := k / w
			if x > 0: st.append(k - 1)
			if x < w - 1: st.append(k + 1)
			if y > 0: st.append(k - w)
			if y < h - 1: st.append(k + w)
		t = _keep_main(t)
		_template = t.get_region(t.get_used_rect())
	return _template

## Redução por fator fracionário: média dos pontos de cada caixa; contorno quase preto vence.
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

## Média das cores opacas e não escuras de um retângulo do desenho.
func _avg(img: Image, r: Rect2i, skip_skin := true) -> Color:
	var sum := Vector3.ZERO
	var n := 0
	for y in range(maxi(0, r.position.y), mini(img.get_height(), r.end.y)):
		for x in range(maxi(0, r.position.x), mini(img.get_width(), r.end.x)):
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.v > 0.2 and not (skip_skin and _is_skin(c)):
				sum += Vector3(c.r, c.g, c.b)
				n += 1
	return Color(sum.x / maxi(1, n), sum.y / maxi(1, n), sum.z / maxi(1, n)) if n > 0 else Color(0.4, 0.3, 0.25)

## Troca a cor mantendo o sombreado do desenho original.
func _tint(c: Color, base: Color, ref: float) -> Color:
	var k := clampf(_lum(c) / maxf(0.05, ref), 0.35, 1.7)
	return Color(clampf(base.r * k, 0, 1), clampf(base.g * k, 0, 1), clampf(base.b * k, 0, 1), c.a)

func _back_from(front: Image, n: int) -> Image:
	var cfg: Dictionary = BACKS[n]
	var fu := front.get_used_rect()
	var t := _scale_to(_back_template(), fu.size.y)
	var tw := t.get_width()
	var th := t.get_height()
	# linha do pescoço: primeira linha com o rolo da mochila (creme)
	var neck := int(th * 0.45)
	for y in th:
		var found := false
		for x in tw:
			var c := t.get_pixel(x, y)
			if c.a > 0.5 and c.v > 0.62 and c.s < 0.4:
				found = true
				break
		if found:
			neck = y
			break
	# cores da frente
	var top := fu.position.y
	var head_col := _avg(front, Rect2i(fu.position.x + fu.size.x / 2 - 6, top + 1, 12, maxi(3, fu.size.y / 8)))
	var hair_col: Color = Color(cfg.hair) if cfg.has("hair") else head_col
	var cloth_col: Color = Color(cfg.cloth) if cfg.has("cloth") else _avg(front, Rect2i(fu.position.x + fu.size.x / 2 - 2, top + int(fu.size.y * 0.52), 8, int(fu.size.y * 0.22)))
	if cfg.head == "hood" and not cfg.has("cloth"):
		cloth_col = head_col
	# luminância média de referência de cada parte do molde
	var ref_head := 0.0
	var nh := 0
	var ref_body := 0.0
	var nb := 0
	for y in th:
		for x in tw:
			var c := t.get_pixel(x, y)
			if c.a < 0.5 or c.v < 0.12:
				continue
			if y < neck:
				ref_head += _lum(c)
				nh += 1
			elif _is_cloth(c) and not _in_pack(x, y, tw, th, neck):
				ref_body += _lum(c)
				nb += 1
	ref_head /= maxi(1, nh)
	ref_body /= maxi(1, nb)
	var head_base := head_col if cfg.head == "hood" else hair_col
	for y in th:
		for x in tw:
			var c := t.get_pixel(x, y)
			if c.a < 0.5 or c.v < 0.12:
				continue
			if y < neck:
				t.set_pixel(x, y, _tint(c, head_base, ref_head))
			elif cfg.get("coat", false) and _is_cloth(c) and not _in_pack(x, y, tw, th, neck, c) and y < th - 3:
				t.set_pixel(x, y, _tint(c, cloth_col, ref_body))
	if cfg.head == "hood":
		return _hood_back(front, n)
	var b := Image.create(W, H, false, Image.FORMAT_RGBA8)
	_place(b, t)
	if cfg.head == "hat":
		_hat(b, front)
	return b

## Mochila no molde: o miolo das costas, do pescoço até perto do quadril.
func _in_pack(x: int, y: int, w: int, h: int, neck: int, c := Color(0, 0, 0, 0)) -> bool:
	return x >= w * 0.36 and x <= w * 0.77 and y >= neck and y <= h * 0.72

## Roupa do molde: tudo que não é mochila (marrom/creme), bota (base) nem contorno.
func _is_cloth(c: Color) -> bool:
	var pack := c.h > 0.045 and c.h < 0.13 and c.s > 0.35
	var roll := c.v > 0.6 and c.s < 0.4
	return not pack and not roll

## Capuz liso no lugar do cabelo espetado: elipse com contorno, luz no alto e sombra embaixo.
func _hood(t: Image, neck: int, col: Color) -> void:
	# Capuz visto de trás (como no exemplo do autor): cúpula cheia, um pouco mais larga que a cabeça,
	# luz no alto à esquerda, sombra à direita, e a barra emendando no manto sobre os ombros.
	var box := Rect2i()
	for y in neck:
		for x in t.get_width():
			if t.get_pixel(x, y).a > 0.5:
				box = Rect2i(x, y, 1, 1) if box.size == Vector2i.ZERO else box.merge(Rect2i(x, y, 1, 1))
	if box.size == Vector2i.ZERO:
		return
	var cx := box.position.x + box.size.x * 0.5
	var rx := box.size.x * 0.5
	var top := box.position.y + 1
	var tall := float(neck + 1 - top)
	for y in range(0, neck):
		for x in t.get_width():
			t.set_pixel(x, y, Color(0, 0, 0, 0))
	var ink := Color("1a1420")
	var shape := {}
	for y in range(top, neck + 1):
		var k: float = (y - top) / tall
		var half: float
		if k < 0.6:
			var d: float = 1.0 - k / 0.6
			half = rx * sqrt(maxf(0.0, 1.0 - d * d * 0.92))
		else:
			half = rx * (1.0 + 0.12 * (k - 0.6) / 0.4)
		shape[y] = [int(round(cx - half)), int(round(cx + half - 1.0))]
	for y in shape:
		var l: int = shape[y][0]
		var r: int = shape[y][1]
		var k: float = (y - top) / tall
		for x in range(l, r + 1):
			if x < 0 or x >= t.get_width():
				continue
			var edge: bool = x == l or x == r or not shape.has(y - 1) or x < shape[y - 1][0] or x > shape[y - 1][1]
			if edge and y < neck:
				t.set_pixel(x, y, ink)
				continue
			if y == neck and t.get_pixel(x, y).a > 0.5:
				continue # a linha do ombro fica com o manto e o rolo da mochila
			var across: float = (x - l) / maxf(1.0, r - l)
			var shade: float = 1.0 - 0.32 * across - 0.12 * k
			# reflexo grande no alto à esquerda
			var spot := Vector2((across - 0.32) / 0.3, (k - 0.3) / 0.22)
			if spot.length() < 1.0:
				shade += 0.2
			# sombra na barra do capuz, sobre os ombros
			if k > 0.85:
				shade -= 0.12
			t.set_pixel(x, y, Color(clampf(col.r * shade, 0, 1), clampf(col.g * shade, 0, 1), clampf(col.b * shade, 0, 1)))

## Chapéu visto de trás: copa arredondada, fita e aba na cor do chapéu da frente; o cabelo aparece embaixo.
func _hat(b: Image, front: Image) -> void:
	var fu := front.get_used_rect()
	# aba: a linha mais larga no alto da figura da frente
	var brim_row := fu.position.y
	var brim_w := 0
	for y in range(fu.position.y, fu.position.y + int(fu.size.y * 0.34)):
		var l := -1
		var r := -1
		for x in range(fu.position.x, fu.end.x):
			if front.get_pixel(x, y).a > 0.5:
				if l < 0: l = x
				r = x
		if r - l + 1 > brim_w:
			brim_w = r - l + 1
			brim_row = y
	var hat_col := _avg(front, Rect2i(fu.position.x, fu.position.y, fu.size.x, maxi(2, brim_row - fu.position.y)))
	var bu := b.get_used_rect()
	var head_top := bu.position.y
	var by := head_top + (brim_row - fu.position.y)
	# centro da cabeça nas costas
	var sum := 0.0
	var n := 0
	for y in range(head_top, by + 3):
		for x in W:
			if b.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	var cx := sum / maxi(1, n)
	var ink := Color("1a1420")
	var bw := brim_w * 0.5
	var cw := brim_w * 0.33
	# apaga o cabelo que ficaria acima da aba, fora da copa
	for y in range(0, by):
		for x in W:
			if absf(x + 0.5 - cx) > cw:
				b.set_pixel(x, y, Color(0, 0, 0, 0))
	# copa
	for y in range(head_top, by):
		var k: float = float(y - head_top) / maxf(1.0, by - head_top)
		var half: float = cw * (0.8 + 0.2 * minf(1.0, k * 3.0))
		for x in range(int(round(cx - half)), int(round(cx + half))):
			var across: float = (x - (cx - half)) / maxf(1.0, half * 2.0)
			var c := hat_col * (1.12 - 0.35 * across)
			if y == head_top or x == int(round(cx - half)) or x == int(round(cx + half)) - 1:
				c = ink
			elif y >= by - 2:
				c = hat_col.darkened(0.35) # fita
			c.a = 1.0
			b.set_pixel(x, y, c)
	# aba: elipse achatada
	for y in range(by - 1, by + 2):
		for x in range(int(round(cx - bw)), int(round(cx + bw))):
			var e := Vector2((x + 0.5 - cx) / bw, (y - by) / 1.6)
			if e.length() > 1.0:
				continue
			var c := hat_col * (1.05 - 0.3 * (x - (cx - bw)) / (bw * 2.0))
			if e.length() > 0.8 or y == by + 1:
				c = ink if y != by - 1 else hat_col.darkened(0.2)
			c.a = 1.0
			b.set_pixel(x, y, c)

## Costas das aparências de capuz, a partir do exemplo do autor (art_src/explorador_capuz.png):
## capuz e manto creme ganham a cor da aparência; mochila, rolo e botas ficam como desenhados.
var _hood_tpl: Image

func _hood_template() -> Image:
	if _hood_tpl == null:
		var t := Image.load_from_file("res://art_src/explorador_capuz.png")
		t.convert(Image.FORMAT_RGBA8)
		var bg := t.get_pixel(4, 4)
		var w := t.get_width()
		var h := t.get_height()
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
			var c := t.get_pixel(x, y)
			if Vector3(c.r - bg.r, c.g - bg.g, c.b - bg.b).length() > 0.08 and not (c.v < 0.16 and c.b > c.r and y > h * 0.7):
				continue
			t.set_pixel(x, y, Color(0, 0, 0, 0))
			if x > 0: st.append(k - 1)
			if x < w - 1: st.append(k + 1)
			if y > 0: st.append(k - w)
			if y < h - 1: st.append(k + w)
		t = _keep_main(t)
		_hood_tpl = t.get_region(t.get_used_rect())
	return _hood_tpl

func _hood_back(front: Image, n: int) -> Image:
	var fu := front.get_used_rect()
	var col := _avg(front, Rect2i(fu.position.x + fu.size.x / 2 - 6, fu.position.y + 1, 12, maxi(3, fu.size.y / 8))).darkened(0.1)
	var t := _scale_to(_hood_template(), fu.size.y)
	var tw := t.get_width()
	var th := t.get_height()
	var pick := func(x: int, y: int, c: Color) -> bool:
		if c.a < 0.5 or c.v < 0.15:
			return false
		var fx := float(x) / tw
		var fy := float(y) / th
		if fy < 0.29:
			return true # capuz
		if fy > 0.88:
			return false # botas
		var pack := fx < 0.6 and fy < 0.64
		if pack:
			return false
		return c.v > 0.42 and not (c.s < 0.3 and c.v < 0.72) # manto, sem a manga cinza
	var ref := 0.0
	var cnt := 0
	for y in th:
		for x in tw:
			var c := t.get_pixel(x, y)
			if pick.call(x, y, c):
				ref += _lum(c)
				cnt += 1
	ref /= maxi(1, cnt)
	for y in th:
		for x in tw:
			var c := t.get_pixel(x, y)
			if pick.call(x, y, c):
				t.set_pixel(x, y, _tint(c, col, ref))
	var b := Image.create(W, H, false, Image.FORMAT_RGBA8)
	_place(b, t)
	return b

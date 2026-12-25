## Gera a arte das torres novas do Guardião da Brasa a partir das torres que já existem no jogo:
## recolore partes, apaga o enfeite do topo quando precisa e desenha por cima, quadro a quadro, o efeito
## próprio de cada uma (raios, bolhas de veneno, redemoinho de vento, estandarte). Mantém o tamanho, o
## ponto de apoio e as 24 imagens (6x4) das folhas originais, inclusive a camada de luz (_lit) e o disparo.
## Uso: godot --headless --path . --script res://tools/generate_guardiao_towers.gd [-- torre1,torre2]
extends SceneTree

const DIR := "res://assets/anim/scenery/"
const OUT_JSON := "res://assets/anim/scenery/guardiao_towers_anim.json"
## torre nova -> torre de onde vem o corpo
const BASE := {"storm_tower": "mage_tower", "poison_tower": "fire_tower", "wind_tower": "frost_tower", "banner_tower": "fire_tower"}
## espaço extra no alto do quadro (o efeito passa do desenho original)
const PAD := {"storm_tower": 14, "poison_tower": 6, "wind_tower": 8, "banner_tower": 34}
## onde acaba o enfeite do topo, em fração da altura do desenho
const CUT := {"mage_tower": 0.40, "fire_tower": 0.43, "frost_tower": 0.40}

var anim: Dictionary
var out := {}

func _initialize() -> void:
	anim = JSON.parse_string(FileAccess.get_file_as_string(DIR + "scenery_anim.json"))
	if FileAccess.file_exists(OUT_JSON):
		out = JSON.parse_string(FileAccess.get_file_as_string(OUT_JSON))
	var args := OS.get_cmdline_user_args()
	var only: Array = Array(args[0].split(",")) if args.size() > 0 else BASE.keys()
	for id in only:
		for lv in range(1, 11):
			for atk in [false, true]:
				_make(id, lv, atk)
	var f := FileAccess.open(OUT_JSON, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " ", true))
	print("torres novas: ", out.size(), " folhas")
	quit()

func _make(id: String, lv: int, atk: bool) -> void:
	var src_key := "%s_lv%d%s" % [BASE[id], lv, "_attack" if atk else ""]
	var key := "%s_lv%d%s" % [id, lv, "_attack" if atk else ""]
	var m: Dictionary = anim[src_key]
	var w := int(m.w)
	var h := int(m.h)
	var pad: int = PAD[id]
	var base := Image.load_from_file(ProjectSettings.globalize_path(DIR + src_key + ".png"))
	var lit := Image.load_from_file(ProjectSettings.globalize_path(DIR + src_key + "_lit.png"))
	base.convert(Image.FORMAT_RGBA8)
	lit.convert(Image.FORMAT_RGBA8)
	var nb := Image.create(w * 6, (h + pad) * 4, false, Image.FORMAT_RGBA8)
	var nl := Image.create(w * 6, (h + pad) * 4, false, Image.FORMAT_RGBA8)
	# linhas do desenho no quadro 0 (mesmo corte para os 24 quadros: nada pula)
	var top := h
	var bottom := 0
	var left := w
	var right := 0
	var f0 := base.get_region(Rect2i(0, 0, w, h))
	for y in h:
		for x in w:
			if f0.get_pixel(x, y).a > 0.5:
				top = mini(top, y)
				bottom = maxi(bottom, y)
				left = mini(left, x)
				right = maxi(right, x)
	var box := {"top": top + pad, "bottom": bottom + pad, "left": left, "right": right,
		"cut": pad + top + int((bottom - top) * float(CUT[BASE[id]])), "pad": pad}
	if id == "banner_tower":
		box.zone = _flame_zone(BASE[id], lv, w, h, pad, box.cut)
	for f in 24:
		var at := Vector2i((f % 6) * w, (f / 6) * h)
		var cb := Image.create(w, h + pad, false, Image.FORMAT_RGBA8)
		var cl := Image.create(w, h + pad, false, Image.FORMAT_RGBA8)
		cb.blit_rect(base, Rect2i(at, Vector2i(w, h)), Vector2i(0, pad))
		cl.blit_rect(lit, Rect2i(at, Vector2i(w, h)), Vector2i(0, pad))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key) + f * 131
		call("_" + id, cb, cl, lv, f, atk, box, rng)
		nb.blit_rect(cb, Rect2i(0, 0, w, h + pad), Vector2i((f % 6) * w, (f / 6) * (h + pad)))
		nl.blit_rect(cl, Rect2i(0, 0, w, h + pad), Vector2i((f % 6) * w, (f / 6) * (h + pad)))
	nb.save_png(ProjectSettings.globalize_path(DIR + key + ".png"))
	nl.save_png(ProjectSettings.globalize_path(DIR + key + "_lit.png"))
	out[key] = {"w": w, "h": h + pad, "x": int(m.x), "y": int(m.y) + pad, "frames": 24, "cols": 6, "lit": true}

## Onde fica a fogueira: tudo acima do corte que se mexe entre os quadros (parado e disparo) ou que brilha,
## dentro da largura do braseiro. O corpo da torre não se mexe, então sobra inteiro.
func _flame_zone(src: String, lv: int, w: int, h: int, pad: int, cut: int) -> Dictionary:
	var zone := {}
	var lo := w
	var hi := 0
	var sheets: Array[Image] = []
	for suf in ["", "_attack"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + "%s_lv%d%s.png" % [src, lv, suf]))
		img.convert(Image.FORMAT_RGBA8)
		sheets.append(img)
		var l := Image.load_from_file(ProjectSettings.globalize_path(DIR + "%s_lv%d%s_lit.png" % [src, lv, suf]))
		l.convert(Image.FORMAT_RGBA8)
		for f in 24:
			var at := Vector2i((f % 6) * w, (f / 6) * h)
			for y in cut - pad:
				for x in w:
					if l.get_pixel(at.x + x, at.y + y).a > 0.05:
						zone[Vector2i(x, y + pad)] = true
						lo = mini(lo, x)
						hi = maxi(hi, x)
	for y in cut - pad:
		for x in range(maxi(0, lo - 3), mini(w, hi + 4)):
			var first := sheets[0].get_pixel(x, y)
			for img in sheets:
				for f in 24:
					var c := img.get_pixel((f % 6) * w + x, (f / 6) * h + y)
					if absf(c.a - first.a) > 0.1 or (c.a > 0.1 and (absf(c.r - first.r) + absf(c.g - first.g) + absf(c.b - first.b)) > 0.12):
						zone[Vector2i(x, y + pad)] = true
	# um pixel a mais em volta pega o contorno escuro da chama
	var grown := zone.duplicate()
	for p in zone:
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var q: Vector2i = p + o
			if q.x >= lo - 3 and q.x <= hi + 3 and q.y < cut:
				grown[q] = true
	return grown

# ---------- ajudas de pixel ----------
func _put(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if c.a >= 0.99:
		img.set_pixel(x, y, c)
	else:
		var d := img.get_pixel(x, y)
		var a := c.a + d.a * (1.0 - c.a)
		if a <= 0.0:
			return
		var rgb := (Color(c.r, c.g, c.b) * c.a + Color(d.r, d.g, d.b) * d.a * (1.0 - c.a)) / a
		img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, a))

## Só pinta onde está vazio (o que fica atrás da torre).
func _behind(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a < 0.4:
		_put(img, x, y, c)

func _line(img: Image, a: Vector2i, b: Vector2i, c: Color, glow := Color(0, 0, 0, 0), lit: Image = null) -> void:
	var pts: Array[Vector2i] = []
	var d := b - a
	var n := maxi(absi(d.x), absi(d.y))
	for i in n + 1:
		pts.append(a + Vector2i(roundi(d.x * float(i) / maxf(1, n)), roundi(d.y * float(i) / maxf(1, n))))
	if glow.a > 0.0:
		for p in pts:
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				_put(img, p.x + o.x, p.y + o.y, glow)
	for p in pts:
		_put(img, p.x, p.y, c)
		if lit:
			_put(lit, p.x, p.y, c)

func _hsv(c: Color, h: float, s_mul := 1.0, v_mul := 1.0) -> Color:
	return Color.from_hsv(fposmod(h, 1.0), clampf(c.s * s_mul, 0.0, 1.0), clampf(c.v * v_mul, 0.0, 1.0), c.a)

func _hue_in(c: Color, a: float, b: float) -> bool:
	return c.h >= a and c.h <= b

# ---------- Torre de Raios (corpo dos Magos) ----------
func _storm_tower(cb: Image, cl: Image, lv: int, f: int, atk: bool, box: Dictionary, rng: RandomNumberGenerator) -> void:
	var sum := Vector2.ZERO
	var n := 0
	for y in cb.get_height():
		for x in cb.get_width():
			var c := cb.get_pixel(x, y)
			var l := cl.get_pixel(x, y)
			# roxo dos Magos vira azul-tempestade
			if c.a > 0.0 and c.s > 0.22 and _hue_in(c, 0.68, 0.88):
				cb.set_pixel(x, y, _hsv(c, 0.6, 1.05, 0.95))
			if l.a > 0.0 and l.s > 0.22 and _hue_in(l, 0.68, 0.88):
				cl.set_pixel(x, y, _hsv(l, 0.6))
			# o orbe vira um núcleo de raio, branco-amarelado
			if y < box.cut and l.a > 0.05 and _hue_in(l, 0.45, 0.66):
				cl.set_pixel(x, y, _hsv(l, 0.14, 0.7, 1.15))
				if c.a > 0.0:
					cb.set_pixel(x, y, _hsv(c, 0.14, 0.75, 1.12))
				sum += Vector2(x, y)
				n += 1
	if n == 0:
		return
	var mid := sum / n
	var r := sqrt(n / PI)
	# arcos: dois parados, até seis no disparo (o pico fica no meio da folha)
	var power := 0.0
	if atk:
		power = clampf(1.0 - absf(f - 13.0) / 8.0, 0.0, 1.0)
	var arcs := 2 + int(lv >= 7) + int(power * 4.0)
	for k in arcs:
		var ang := rng.randf() * TAU
		var p := mid + Vector2(cos(ang), sin(ang)) * r * 0.7
		var length := r * (0.9 + rng.randf() * 0.7) * (1.0 + power * 1.3)
		var segs := 3 + int(power * 2.0)
		for s in segs:
			var dir := Vector2(cos(ang), sin(ang)).rotated(rng.randf_range(-0.9, 0.9))
			var q := p + dir * length / segs
			_line(cb, Vector2i(p.round()), Vector2i(q.round()), Color(1.0, 1.0, 0.86), Color(0.5, 0.85, 1.0, 0.55), cl)
			p = q
	# faíscas soltas
	for k in 2 + int(power * 6.0):
		var a := rng.randf() * TAU
		var q := mid + Vector2(cos(a), sin(a)) * r * rng.randf_range(1.1, 2.0 + power)
		_put(cb, int(q.x), int(q.y), Color(0.85, 0.95, 1.0))
		_put(cl, int(q.x), int(q.y), Color(0.85, 0.95, 1.0))

# ---------- Torre de Veneno (corpo do Fogo) ----------
func _toxic(c: Color) -> Color:
	var h := c.h * 360.0
	if h > 300.0:
		h -= 360.0
	return Color.from_hsv((140.0 - clampf(h, -20.0, 60.0)) / 360.0, clampf(c.s * 0.95, 0.0, 1.0), c.v * 0.95, c.a)

func _poison_tower(cb: Image, cl: Image, lv: int, f: int, atk: bool, box: Dictionary, rng: RandomNumberGenerator) -> void:
	var sum := Vector2.ZERO
	var n := 0
	var top_flame := 9999
	for y in cb.get_height():
		for x in cb.get_width():
			var c := cb.get_pixel(x, y)
			var l := cl.get_pixel(x, y)
			if y < box.cut and l.a > 0.05:
				cl.set_pixel(x, y, _toxic(l))
				if c.a > 0.0:
					cb.set_pixel(x, y, _toxic(c))
				sum += Vector2(x, y)
				n += 1
				top_flame = mini(top_flame, y)
			elif y < box.cut and c.a > 0.0 and c.s < 0.2 and c.v < 0.6:
				# fumaça vira névoa verde-escura
				cb.set_pixel(x, y, Color(c.r * 0.6 + 0.08, c.g * 0.6 + 0.2, c.b * 0.6 + 0.08, c.a))
			elif y >= box.cut and c.a > 0.0 and l.a < 0.05 and ((c.s > 0.5 and (c.h < 0.03 or c.h > 0.93)) or (c.s > 0.6 and c.v > 0.78 and c.h < 0.1)):
				# estandartes vermelhos e laranja viram roxo
				cb.set_pixel(x, y, _hsv(c, 0.79, 0.9, 0.85))
	if n == 0:
		return
	var mid := sum / n
	var r := sqrt(n / PI)
	# bolhas que sobem do caldeirão (mais e maiores no disparo)
	var power := clampf(1.0 - absf(f - 10.0) / 8.0, 0.0, 1.0) if atk else 0.0
	for k in 3 + int(lv >= 5) + int(power * 4.0):
		var seed_x := rng.randf_range(-1.0, 1.0)
		var life := fposmod(float(f) / 24.0 + float(k) * 0.37, 1.0)
		var x := int(mid.x + seed_x * r * 0.9)
		var y := int(mid.y + r * 0.3 - life * (r * 2.2 + 10.0 * power))
		var big := 1 + int(rng.randf() < 0.3 + power * 0.5)
		var col := Color(0.55, 0.95, 0.3, 0.95 - life * 0.5)
		for dx in range(-big + 1, big):
			for dy in range(-big + 1, big):
				_put(cb, x + dx, y + dy, col)
		_put(cb, x - big + 1, y - big + 1, Color(0.9, 1.0, 0.75, col.a))
		_put(cl, x, y, Color(0.5, 1.0, 0.3, col.a * 0.8))

# ---------- Torre de Vento (corpo do Gelo) ----------
func _wind_tower(cb: Image, cl: Image, lv: int, f: int, atk: bool, box: Dictionary, rng: RandomNumberGenerator) -> void:
	for y in cb.get_height():
		for x in cb.get_width():
			var c := cb.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			if _hue_in(c, 0.48, 0.68):
				if y < box.cut and c.s >= 0.38:
					cb.set_pixel(x, y, _hsv(c, 0.46, 0.85, 0.95)) # cristais de jade
				elif c.s < 0.38:
					cb.set_pixel(x, y, Color.from_hsv(0.09, 0.1 + c.s * 0.3, c.v * 0.93, c.a)) # gelo vira arenito claro
				else:
					cb.set_pixel(x, y, _hsv(c, 0.44, 0.95, 0.85)) # estandarte verde-mar
	var l2: Image = cl.duplicate()
	for y in cl.get_height():
		for x in cl.get_width():
			var l := l2.get_pixel(x, y)
			if l.a > 0.0 and _hue_in(l, 0.48, 0.68):
				cl.set_pixel(x, y, _hsv(l, 0.46))
	# redemoinho em volta do topo: metade de trás passa atrás da torre
	var cx: float = (box.left + box.right) / 2.0
	var cy: float = box.top + (box.cut - box.top) * 0.62
	var power := clampf(1.0 - absf(f - 11.0) / 9.0, 0.0, 1.0) if atk else 0.0
	var rx: float = (box.right - box.left) * (0.44 + 0.22 * power)
	var ry: float = rx * 0.32
	var streaks := 3 + int(lv >= 7) + int(power > 0.4)
	var turn := float(f) / 24.0 * TAU * (1.0 + power)
	for k in streaks:
		var a0 := turn + TAU * k / streaks
		var steps := 22 + int(power * 10.0)
		for i in steps:
			var a := a0 + i * 0.05
			var rise := (k % 2) * 4.0 - i * 0.12
			var p := Vector2(cx + cos(a) * rx, cy + sin(a) * ry + rise)
			var alpha := 0.15 + 0.8 * float(i) / steps
			var col := Color(0.93, 1.0, 1.0, alpha)
			var under := Color(0.3, 0.5, 0.6, alpha * 0.75) # sombra azulada embaixo: lê sobre a pedra clara
			if sin(a) < 0.0:
				_behind(cb, int(p.x), int(p.y) + 1, under)
				_behind(cb, int(p.x), int(p.y), col)
			else:
				_put(cb, int(p.x), int(p.y) + 1, under)
				_put(cb, int(p.x), int(p.y), col)
				if i > steps / 4:
					_put(cb, int(p.x), int(p.y) - 1, col) # cabeça do sopro mais grossa
	# folhas carregadas pelo vento no disparo
	for k in int(power * 6.0):
		var a := turn * 1.5 + rng.randf() * TAU
		var p := Vector2(cx + cos(a) * rx * 1.2, cy + sin(a) * ry * 1.2 - rng.randf() * 6.0)
		_put(cb, int(p.x), int(p.y), Color(0.45, 0.75, 0.3))
		_put(cb, int(p.x) + 1, int(p.y), Color(0.3, 0.55, 0.22))

# ---------- Estandarte de Guerra (corpo do Fogo, sem a fogueira) ----------
func _banner_tower(cb: Image, cl: Image, lv: int, f: int, atk: bool, box: Dictionary, rng: RandomNumberGenerator) -> void:
	var w := cb.get_width()
	var gone := {}
	var bowl_y := 0
	var zone: Dictionary = box.zone
	for y in box.cut:
		for x in w:
			if zone.has(Vector2i(x, y)) or cl.get_pixel(x, y).a > 0.05:
				# apaga a fogueira, as faíscas e a fumaça
				cb.set_pixel(x, y, Color(0, 0, 0, 0))
				cl.set_pixel(x, y, Color(0, 0, 0, 0))
				gone[Vector2i(x, y)] = true
				bowl_y = maxi(bowl_y, y)
	# o buraco que sobra dentro da borda vira o fundo de madeira do braseiro (de baixo para cima)
	var order := gone.keys()
	order.sort_custom(func(a, b): return a.y > b.y)
	for p in order:
		var x: int = p.x
		var y: int = p.y
		var l_ok := false
		var r_ok := false
		for d in range(1, 30):
			if x - d >= 0 and cb.get_pixel(x - d, y).a > 0.5 and not gone.has(Vector2i(x - d, y)): l_ok = true
			if x + d < w and cb.get_pixel(x + d, y).a > 0.5 and not gone.has(Vector2i(x + d, y)): r_ok = true
		var below := y + 1 < cb.get_height() and cb.get_pixel(x, y + 1).a > 0.5
		if l_ok and r_ok and below:
			cb.set_pixel(x, y, Color("4a3424") if (x + y) % 5 else Color("3a281c"))
	var cx := int((box.left + box.right) / 2.0)
	var foot := bowl_y if bowl_y > 0 else int(box.cut) - 6
	var tall := 24 + lv * 2
	var top := foot - tall
	# mastro
	for y in range(top, foot + 1):
		_put(cb, cx, y, Color("4a2e1c"))
		_put(cb, cx + 1, y, Color("7a5434"))
	for o in [Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, -2), Vector2i(1, -2)]:
		_put(cb, cx + o.x, top + o.y, Color("ffd860"))
		_put(cl, cx + o.x, top + o.y, Color("ffd860"))
	# bandeira ondulando para a direita
	var fw := 12 + lv
	var fh := 8 + lv / 2
	var power := clampf(1.0 - absf(f - 12.0) / 9.0, 0.0, 1.0) if atk else 0.0
	var phase := float(f) / 24.0 * TAU * (1.0 + power)
	var flag := Image.create(w, cb.get_height(), false, Image.FORMAT_RGBA8)
	for i in fw:
		var dy := int(round(sin(phase - i * 0.45) * (1.0 + 1.6 * float(i) / fw) * (1.0 + power * 0.6)))
		var h := fh - int(float(i) / fw * 2.0) # a ponta afina
		for j in h:
			var col := Color("b02a30")
			if j == 0: col = Color("d8484a")
			elif j >= h - 2: col = Color("7a1c24")
			if lv >= 4 and j == h - 1: col = Color("f0c048") # barra dourada
			if sin(phase - i * 0.45) > 0.55 and j > 0 and j < h - 2: col = col.lightened(0.12)
			flag.set_pixel(cx + 2 + i, top + 1 + j + dy, col)
	# emblema: uma chama dourada no meio (brilha à noite)
	var ex := cx + 2 + fw / 2
	var edy := int(round(sin(phase - fw / 2 * 0.45) * (1.0 + 0.8)))
	var ey := top + 1 + fh / 2 + edy
	var shape := [Vector2i(0, -2), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
	if lv >= 7:
		shape += [Vector2i(1, -1), Vector2i(-2, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(-1, 2), Vector2i(1, 2)]
	for o in shape:
		var col := Color("ffd860") if o.y >= 0 else Color("ff9a30")
		flag.set_pixel(ex + o.x, ey + o.y, col)
		_put(cl, ex + o.x, ey + o.y, col)
	# contorno escuro, como no resto do desenho
	var edge := Color("2a1414")
	var shape_src: Image = flag.duplicate()
	for y in flag.get_height():
		for x in w:
			if flag.get_pixel(x, y).a > 0.0:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < flag.get_height() and shape_src.get_pixel(q.x, q.y).a > 0.0 and q.x > cx + 1:
					flag.set_pixel(x, y, edge)
					break
	cb.blend_rect(flag, Rect2i(0, 0, w, flag.get_height()), Vector2i.ZERO)
	# no disparo (o grito de guerra) sobem faíscas douradas em volta do mastro
	for k in int(power * 10.0):
		var a := rng.randf() * TAU
		var p := Vector2(cx + cos(a) * rng.randf_range(6, 16 + lv), foot - rng.randf() * (tall + 6))
		_put(cb, int(p.x), int(p.y), Color("ffe080"))
		_put(cl, int(p.x), int(p.y), Color("ffe080"))

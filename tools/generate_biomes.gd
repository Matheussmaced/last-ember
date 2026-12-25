## Arte dos biomas novos (0.9): chão (atlas próprio, separado do ground.png), árvores, rochas,
## frutos e miudezas de cada bioma. Tudo desenhado por script no estilo do jogo: chão em manchas
## posterizadas com pontilhado e tufos; sprites com contorno escuro, luz vinda do alto à esquerda e
## 24 quadros (6x4) de balanço leve, no mesmo formato das folhas do pacote "mundo vivo".
## Parte das árvores é recolorida a partir das árvores do próprio jogo (carvalho, pinheiro, árvore seca).
## Uso: godot --headless --path . --script res://tools/generate_biomes.gd
extends SceneTree

const N := 128
const SC := "res://assets/anim/scenery/"
const FRAMES := 24
var rng := RandomNumberGenerator.new()
var anim := {}

func _initialize() -> void:
	rng.seed = 909
	_ground()
	_trees()
	_rocks()
	_berries()
	_decor()
	var f := FileAccess.open(SC + "biomes_anim.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(anim, "\t", true))
	f.close()
	print("BIOMES_OK %d sprites" % anim.size())
	quit()

# =====================================================================  chão

## Ordem = Biomes.TILES (T.CRYSTAL em diante).
func _ground() -> void:
	var kinds := ["crystal", "autumn", "savanna", "fungal", "tundra", "canyon"]
	var atlas := Image.create(N * kinds.size(), N, false, Image.FORMAT_RGBA8)
	for k in kinds.size():
		atlas.blit_rect(_tile(kinds[k]), Rect2i(0, 0, N, N), Vector2i(k * N, 0))
	atlas.save_png("res://assets/ground_biomes.png")

func _noise(seed_v: int, freq: float, cellular := false) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	if cellular:
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
	return n.get_seamless_image(N, N)

## Manchas grandes posterizadas em 5 tons, com borda pontilhada (como a grama do jogo).
func _base(pal: Array, seed_v: int, freq := 0.035) -> Image:
	var i := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var big := _noise(seed_v, freq)
	var fine := _noise(seed_v + 50, 0.16)
	for y in N:
		for x in N:
			var v := big.get_pixel(x, y).r * 0.78 + fine.get_pixel(x, y).r * 0.22
			v += (rng.randf() - 0.5) * 0.12
			i.set_pixel(x, y, Color(pal[clampi(int(v * pal.size()), 0, pal.size() - 1)]))
	return i

func _p(i: Image, x: int, y: int, c: Color) -> void:
	i.set_pixel(posmod(x, N), posmod(y, N), c)

func _tufts(i: Image, n: int, hi: Color, lo: Color) -> void:
	for k in n:
		var x := rng.randi() % N
		var y := rng.randi() % N
		_p(i, x, y, hi)
		_p(i, x + 1, y - 1, hi)
		_p(i, x - 1, y - 1, hi)
		_p(i, x, y + 1, lo)
		_p(i, x + 1, y + 1, lo)

## Caminho aleatório de 1 px (rachaduras, micélio).
func _walk(i: Image, n: int, len_min: int, len_max: int, c: Color, side := Color(0, 0, 0, 0)) -> void:
	for k in n:
		var p := Vector2(rng.randi() % N, rng.randi() % N)
		var a := rng.randf() * TAU
		for s in rng.randi_range(len_min, len_max):
			a += rng.randf_range(-0.6, 0.6)
			p += Vector2.from_angle(a)
			_p(i, int(p.x), int(p.y), c)
			if side.a > 0.0:
				_p(i, int(p.x), int(p.y) + 1, side)

func _tile(k: String) -> Image:
	var i: Image
	match k:
		"crystal":
			# musgo violeta-escuro com lascas de cristal e reflexos
			i = _base(["2e2a4c", "38345c", "443f6c", "504b7c", "5e5a8c"], 31)
			_tufts(i, 110, Color("6e6aa8"), Color("25213e"))
			for q in 26:
				var x := rng.randi() % N
				var y := rng.randi() % N
				var c := [Color("62d8e8"), Color("b48af0"), Color("8fb0ff")][q % 3] as Color
				_p(i, x, y, c.lightened(0.45))
				_p(i, x, y + 1, c)
				_p(i, x + 1, y + 1, c.darkened(0.35))
				_p(i, x, y + 2, c.darkened(0.2))
				_p(i, x + 1, y + 2, c.darkened(0.5))
			for q in 30: _p(i, rng.randi() % N, rng.randi() % N, Color("d8f6ff"))
		"autumn":
			# chão de folhas caídas sobre grama seca
			i = _base(["5a4a26", "6a5a2c", "7a6630", "8a7036", "9a7a3c"], 32)
			_tufts(i, 60, Color("9e8a44"), Color("4a3c20"))
			var leaf := [Color("b8401c"), Color("d8641e"), Color("e89a2c"), Color("f0c040"), Color("8e2a18"), Color("c25a22")]
			for q in 420:
				var x := rng.randi() % N
				var y := rng.randi() % N
				var c: Color = leaf[rng.randi() % leaf.size()]
				_p(i, x, y, c)
				_p(i, x + 1, y, c)
				if q % 3 == 0:
					_p(i, x, y + 1, c.darkened(0.3))
				if q % 5 == 0:
					_p(i, x + 1, y - 1, c.lightened(0.2))
		"savanna":
			# capim dourado, manchas de terra ocre e talos secos
			i = _base(["a08c3c", "b09a44", "bea84c", "ccb656", "d8c264"], 33, 0.03)
			var dirt := _noise(77, 0.05)
			for y in N:
				for x in N:
					var d := dirt.get_pixel(x, y).r + (rng.randf() - 0.5) * 0.08
					if d > 0.66:
						i.set_pixel(x, y, Color("b6844a") if d < 0.74 else Color("a5763f"))
			for q in 240:
				var x := rng.randi() % N
				var y := rng.randi() % N
				var tall := rng.randi_range(2, 4)
				for s in tall:
					_p(i, x, y - s, Color("e6d47c") if s > 0 else Color("8a7832"))
			for q in 20: _p(i, rng.randi() % N, rng.randi() % N, Color("7a5a2e"))
		"fungal":
			# solo esponjoso azul-esverdeado, fios de micélio e esporos coloridos
			i = _base(["1e2c30", "25363a", "2e4245", "384f50", "435d5c"], 34)
			_tufts(i, 70, Color("4e6e68"), Color("17221f"))
			_walk(i, 12, 8, 18, Color("5e8078"))
			for q in 34:
				var x := rng.randi() % N
				var y := rng.randi() % N
				var c := [Color("e07ab8"), Color("7ae8d0"), Color("c8a0f0")][q % 3] as Color
				_p(i, x, y, c)
				if q % 2 == 0:
					_p(i, x + 1, y, c.darkened(0.3))
		"tundra":
			# gelo azul rachado com placas de neve fofa
			i = _base(["6f98c4", "82aad2", "96bce0", "aacbea", "bcd8f2"], 35, 0.03)
			var snow := _noise(81, 0.045)
			for y in N:
				for x in N:
					var s := snow.get_pixel(x, y).r + (rng.randf() - 0.5) * 0.1
					if s > 0.64:
						i.set_pixel(x, y, Color("eaf4fc") if s > 0.7 else Color("d6e8f6"))
			_walk(i, 18, 14, 34, Color("4f78a6"), Color("e4f4ff"))
			for q in 40: _p(i, rng.randi() % N, rng.randi() % N, Color("ffffff"))
		"canyon":
			# rocha vermelha em estratos, poeira e seixos
			i = _base(["7c3a24", "8e4529", "a05030", "b05c36", "be6a40"], 36, 0.03)
			# estratos ondulados e interrompidos (periódicos no ladrilho: sem emenda)
			var mask := _noise(88, 0.05)
			for y in N:
				for x in N:
					var wy := y + 3.0 * sin(TAU * x / N * 2.0)
					var band := sin(TAU * wy / N * 9.0)
					if band > 0.9 and mask.get_pixel(x, y).r > 0.42 and rng.randf() < 0.9:
						i.set_pixel(x, y, i.get_pixel(x, y).darkened(0.14))
					elif band < -0.95 and mask.get_pixel(x, y).r > 0.5:
						i.set_pixel(x, y, i.get_pixel(x, y).lightened(0.06))
			for q in 70:
				var x := rng.randi() % N
				var y := rng.randi() % N
				_p(i, x, y, Color("d68a5a"))
				_p(i, x + 1, y, Color("d68a5a"))
				_p(i, x, y + 1, Color("5e2a1a"))
				_p(i, x + 1, y + 1, Color("5e2a1a"))
	return i

# =====================================================================  sprites (folhas 6x4)

func _sheet(id: String, frames: Array[Image], ax: int, ay: int) -> void:
	var w := frames[0].get_width()
	var h := frames[0].get_height()
	var s := Image.create(w * 6, h * 4, false, Image.FORMAT_RGBA8)
	for f in FRAMES:
		s.blit_rect(frames[f], Rect2i(0, 0, w, h), Vector2i((f % 6) * w, (f / 6) * h))
	s.save_png(SC + id + ".png")
	anim[id] = {"w": w, "h": h, "x": ax, "y": ay, "frames": FRAMES, "cols": 6, "lit": false}

## Contorno escuro de 1 px em volta de tudo que é opaco (como os sprites do jogo).
func _outline(img: Image, c: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixel(q.x, q.y).a > 0.5:
					img.set_pixel(x, y, c)
					break

## Balanço ao vento: linhas acima de "from" deslocam até 1-2 px, mais no topo.
func _sway(base: Image, f: int, from: int, amp := 1.2) -> Image:
	var w := base.get_width()
	var h := base.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var ph := sin(f / float(FRAMES) * TAU)
	for y in h:
		var k := clampf(float(from - y) / maxf(1.0, from), 0.0, 1.0)
		var dx := int(round(ph * amp * k))
		for x in w:
			var sx := x - dx
			if sx >= 0 and sx < w:
				out.set_pixel(x, y, base.get_pixel(sx, y))
	return out

func _frames_of(base: Image, from: int, amp := 1.2) -> Array[Image]:
	var out: Array[Image] = []
	for f in FRAMES:
		out.append(_sway(base, f, from, amp))
	return out

## Recolore uma folha existente: tons verdes vão para "leaf", marrons para "bark", cinzas para "grey".
## O tom novo sai da luminância original (mantém a luz e as folhagens desenhadas).
func _recolor(src: String, dst: String, leaf: Array, bark: Array, grey := [], accent := [], sparkle := Color(0, 0, 0, 0)) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(SC + src + ".png"))
	img.convert(Image.FORMAT_RGBA8)
	var lo := 1.0
	var hi := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.s > 0.15 and c.h > 0.15 and c.h < 0.5:
				lo = minf(lo, c.get_luminance())
				hi = maxf(hi, c.get_luminance())
	var leafy := PackedVector2Array()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var l := c.get_luminance()
			var pal: Array = []
			var t := 0.0
			if c.s > 0.15 and c.h > 0.15 and c.h < 0.5:
				pal = leaf
				t = (l - lo) / maxf(0.01, hi - lo)
				leafy.append(Vector2(x, y))
			elif not accent.is_empty() and c.s > 0.3 and (c.h > 0.85 or c.h < 0.03):
				pal = accent
				t = clampf(l * 1.4, 0.0, 1.0)
			elif c.s > 0.12 and c.h < 0.15:
				pal = bark
				t = clampf(l * 1.8, 0.0, 1.0)
			elif not grey.is_empty():
				pal = grey
				t = clampf(l * 1.5, 0.0, 1.0)
			else:
				continue
			var nc := Color(pal[clampi(int(t * pal.size()), 0, pal.size() - 1)])
			if l < 0.1:
				nc = Color(pal[0]).darkened(0.45)
			nc.a = c.a
			img.set_pixel(x, y, nc)
	# brilhos que aparecem e somem (cada um dura 6 quadros)
	if sparkle.a > 0.0 and not leafy.is_empty():
		var w: int = anim_w(src)
		var h: int = anim_h(src)
		var r := RandomNumberGenerator.new()
		r.seed = dst.hash()
		for f in FRAMES:
			r.seed = dst.hash() + f / 6
			for k in 3:
				var p := leafy[r.randi() % leafy.size()]
				var lx := int(p.x) % w
				var ly := int(p.y) % h
				var ox := (f % 6) * w
				var oy := (f / 6) * h
				for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(lx, ly) + d
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and img.get_pixel(ox + q.x, oy + q.y).a > 0.5:
						img.set_pixel(ox + q.x, oy + q.y, sparkle if d == Vector2i.ZERO else sparkle.lerp(Color(leaf[3]), 0.5))
	img.save_png(SC + dst + ".png")
	var e: Dictionary = _src_meta(src).duplicate()
	anim[dst] = e

var _meta := {}
func _src_meta(id: String) -> Dictionary:
	if _meta.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SC + "scenery_anim.json"))
		_meta = d if d is Dictionary else {}
	var m: Dictionary = _meta[id]
	return {"w": int(m.w), "h": int(m.h), "x": m.x, "y": m.y, "frames": FRAMES, "cols": 6, "lit": false}
func anim_w(id: String) -> int: return _src_meta(id).w
func anim_h(id: String) -> int: return _src_meta(id).h

## Pinta por pixel com luz do alto à esquerda: fn(x, y) devolve [dentro?, nx, ny, extra].
func _shade(pal: Array, nx: float, ny: float, grain: float) -> Color:
	var lit := clampf(0.55 - nx * 0.35 - ny * 0.45 + grain, 0.0, 0.999)
	return Color(pal[int(lit * pal.size())])

func _trees() -> void:
	# --- Bosque de Cristal: copas de cristal translúcido (carvalhos do jogo recoloridos) e brilhos
	_recolor("oak_0", "bio_crystree_0", ["2a2a5e", "3e4a96", "4f78c4", "6fb2e4", "a8ecf8"], ["241e34", "3a3050", "564a70"], [], [], Color("f4ffff"))
	_recolor("oak_1", "bio_crystree_1", ["3a215e", "5a3290", "8050c0", "a87ee0", "dcb8f8"], ["241e34", "3a3050", "564a70"], [], [], Color("fff4ff"))
	# --- Floresta Rubra: outono em vermelho, laranja e ouro; lariços cor de ferrugem
	_recolor("oak_0", "bio_autumn_0", ["4a1410", "7a2016", "a8341c", "d0522a", "ec8a3c"], ["2e1c12", "4a2e1c", "6a4228"])
	_recolor("oak_1", "bio_autumn_1", ["5a2410", "8e3e14", "c4601c", "e48a2a", "f6bc4a"], ["2e1c12", "4a2e1c", "6a4228"])
	_recolor("oak_2", "bio_autumn_2", ["5a3a10", "8e6216", "c4921e", "e6bc34", "f8e070"], ["2e1c12", "4a2e1c", "6a4228"])
	_recolor("pine_0", "bio_larch", ["3e2410", "6a3a14", "9a561a", "c47a26", "e4a640"], ["2e1c12", "4a2e1c", "6a4228"])
	# --- Tundra das Auroras: pinheiros de gelo e árvores secas cobertas de geada
	_recolor("snowpine_0", "bio_icepine_0", ["1e3a5e", "2e5a8a", "4a86b8", "7ab4dc", "c4e8fa"], ["24303e", "3a4a5c", "566a7e"], ["2e5a8a", "4a7aa8", "6e9ccc", "9cc4e6", "c4e0f4"])
	_recolor("snowpine_1", "bio_icepine_1", ["1e3a5e", "2e5a8a", "4a86b8", "7ab4dc", "c4e8fa"], ["24303e", "3a4a5c", "566a7e"], ["2e5a8a", "4a7aa8", "6e9ccc", "9cc4e6", "c4e0f4"])
	_recolor("dead_1", "bio_frostdead", ["4a6a8e"], ["3a4a62", "56708e", "7c98b8", "b0cce6", "e6f4ff"], ["3a4a62", "56708e", "7c98b8", "b0cce6", "e6f4ff"])
	# --- Savana: acácias de copa chata
	for v in 2:
		_acacia(v)
	# --- Brejo dos Cogumelos: cogumelos gigantes
	for v in 3:
		_shroom(v)
	# --- Cânion Escarlate: árvore seca avermelhada
	_recolor("dead_0", "bio_canyondead", ["6a3a22"], ["3a1e14", "5e3020", "84482c", "a8643c", "c88a5a"], ["3a1e14", "5e3020", "84482c", "a8643c", "c88a5a"])

## Acácia: tronco que se divide em galhos e copa larga e achatada em duas camadas.
func _acacia(v: int) -> void:
	var w := 78 if v == 0 else 64
	var h := 66 if v == 0 else 58
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 400 + v
	var bark := ["2e1e12", "4a3220", "6a4a2e", "8a6640"]
	var leaf := ["2e3a14", "48561c", "667626", "86963a", "a8b452"]
	var base := Vector2(w / 2.0, h - 4.0)
	var top_y := 22.0 if v == 0 else 20.0
	# galhos: do pé até a copa, abrindo em leque
	var tips: Array[Vector2] = []
	for b in (3 if v == 0 else 2):
		var tip := Vector2(w / 2.0 + (b - (1.0 if v == 0 else 0.5)) * (w * 0.28) + r.randf_range(-3, 3), top_y + 4.0 + r.randf_range(-2, 2))
		tips.append(tip)
		var fork := base.lerp(Vector2(w / 2.0, top_y), 0.45)
		for s in 40:
			var t := s / 39.0
			var p := base.lerp(fork, t * 2.0) if t < 0.5 else fork.lerp(tip, (t - 0.5) * 2.0)
			var th := 3.4 - t * 2.2
			for dx in range(int(-th), int(th) + 1):
				var px := int(p.x) + dx
				if px >= 0 and px < w:
					var shade := 3 if dx < -th * 0.3 else (2 if dx < th * 0.3 else 1)
					img.set_pixel(px, int(p.y), Color(bark[shade]))
	# copa: elipses achatadas sobre as pontas
	var blobs: Array = []
	for tip in tips:
		blobs.append([tip + Vector2(0, -3), 15.0 + r.randf_range(0, 4), 6.0])
	blobs.append([Vector2(w / 2.0, top_y - 4.0), w * 0.42, 7.5])
	blobs.append([Vector2(w / 2.0 + r.randf_range(-6, 6), top_y - 9.0), w * 0.28, 5.0])
	var grain := _noise(500 + v, 0.35)
	for y in h:
		for x in w:
			var best := 9.0
			var nrm := Vector2.ZERO
			for bl in blobs:
				var c: Vector2 = bl[0]
				var d := Vector2((x - c.x) / bl[1], (y - c.y) / bl[2])
				if d.length() < best:
					best = d.length()
					nrm = d
			if best < 1.0:
				# borda serrilhada: folhas soltas na beira
				var g := grain.get_pixel(x % N, y % N).r
				if best > 0.82 and g < 0.45:
					continue
				var col := _shade(leaf, nrm.x, nrm.y, (g - 0.5) * 0.5)
				# fundo da copa mais escuro (sombra própria)
				if nrm.y > 0.55:
					col = Color(leaf[0]) if nrm.y > 0.8 else Color(leaf[1])
				img.set_pixel(x, y, col)
	_outline(img, Color("1a2008"))
	_sheet("bio_acacia_%d" % v, _frames_of(img, int(top_y + 6.0), 1.4), int(base.x), int(base.y))

## Cogumelo gigante: pé claro e chapéu em cúpula com lamelas e pintas.
func _shroom(v: int) -> void:
	var specs := [
		{"w": 64, "h": 78, "cap": ["2a1440", "4a2270", "6e36a0", "9658c8", "c088e8"], "dots": Color("b8fff0"), "capw": 27.0, "caph": 15.0, "stem": 34.0},
		{"w": 52, "h": 84, "cap": ["123a40", "1c5a60", "2a7e7e", "46a49a", "78ccbc"], "dots": Color("f2ecd0"), "capw": 20.0, "caph": 13.0, "stem": 48.0},
		{"w": 70, "h": 70, "cap": ["4a1214", "781e1e", "a8302a", "d05440", "ee8a6a"], "dots": Color("fff4e8"), "capw": 22.0, "caph": 12.0, "stem": 26.0},
	]
	var s: Dictionary = specs[v]
	var w: int = s.w
	var h: int = s.h
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var stem := ["5e5246", "8a7c6a", "b8aa92", "e0d4bc"]
	var gill := ["3a2a2a", "5a4440", "7a605a"]
	var r := RandomNumberGenerator.new()
	r.seed = 700 + v
	var caps: Array = [[Vector2(w / 2.0, h - 4.0 - float(s.stem)), float(s.capw), float(s.caph), Vector2(w / 2.0, h - 4.0)]]
	if v == 2:
		# o vermelho vem em par: um pequeno ao lado
		caps.append([Vector2(w * 0.24, h - 4.0 - 14.0), 11.0, 7.0, Vector2(w * 0.26, h - 3.0)])
	for cp in caps:
		var top: Vector2 = cp[0]
		var cw: float = cp[1]
		var ch: float = cp[2]
		var foot: Vector2 = cp[3]
		# pé levemente curvo, mais largo embaixo
		var sw := maxf(3.0, cw * 0.26)
		for y in range(int(top.y), int(foot.y) + 1):
			var t := (y - top.y) / maxf(1.0, foot.y - top.y)
			var cx := lerpf(top.x, foot.x, t) + sin(t * PI) * (2.0 if v != 1 else 3.0)
			var half := sw * (0.8 + 0.5 * t * t)
			for x in range(int(cx - half), int(cx + half) + 1):
				var u := (x - cx) / half
				img.set_pixel(clampi(x, 0, w - 1), y, Color(stem[3 if u < -0.45 else (2 if u < 0.2 else (1 if u < 0.7 else 0))]))
		# lamelas: faixa escura sob o chapéu
		for y in range(int(top.y), int(top.y + ch * 0.35) + 1):
			for x in range(int(top.x - cw * 0.92), int(top.x + cw * 0.92) + 1):
				var d := Vector2((x - top.x) / (cw * 0.92), (y - top.y) / (ch * 0.35))
				if d.length() < 1.0 and x >= 0 and x < w:
					img.set_pixel(x, y, Color(gill[0 if d.length() > 0.7 else (1 if int(x) % 2 == 0 else 2)]))
		# chapéu: meia cúpula
		var cap: Array = s.cap
		for y in range(int(top.y - ch), int(top.y) + 2):
			for x in range(int(top.x - cw), int(top.x + cw) + 1):
				var d := Vector2((x - top.x) / cw, (y - top.y - 1.0) / ch)
				if d.length() < 1.0 and d.y <= 0.08 and x >= 0 and x < w and y >= 0:
					var g := r.randf() * 0.12 - 0.06
					img.set_pixel(x, y, _shade(cap, d.x, d.y + 0.35, g))
		# pintas
		for k in int(cw / 3.0):
			var a := r.randf_range(PI * 1.08, PI * 1.92)
			var rr := r.randf_range(0.25, 0.8)
			var p := top + Vector2(cos(a) * cw * rr, sin(a) * ch * rr)
			var big := r.randf() < 0.4
			for d in ([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)] if big else [Vector2i(0, 0), Vector2i(1, 0)]):
				var q: Vector2i = Vector2i(p) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and img.get_pixel(q.x, q.y).a > 0.5:
					img.set_pixel(q.x, q.y, s.dots if d.y == 0 else (s.dots as Color).darkened(0.25))
		# brilho na borda de cima
		for x in range(int(top.x - cw * 0.6), int(top.x - cw * 0.1)):
			var y := int(top.y - ch * sqrt(maxf(0.0, 1.0 - pow((x - top.x) / cw, 2.0)))) + 1
			if x >= 0 and y >= 0 and img.get_pixel(x, y).a > 0.5:
				img.set_pixel(x, y, Color(cap[4]).lightened(0.25))
	# capim/musgo no pé
	for k in 14:
		var x := int(w / 2.0 + r.randf_range(-9, 9))
		var y := h - 3 - r.randi() % 2
		img.set_pixel(clampi(x, 0, w - 1), y, Color("3e6a5a") if k % 2 else Color("5a8a70"))
	_outline(img, Color("120a14"))
	_sheet("bio_shroom_%d" % v, _frames_of(img, int(caps[0][0].y + 4.0), 1.0), w / 2, h - 4)

## Prismas (cristal e gelo): colunas facetadas com ponta, sobre pedrinhas.
func _prisms(id: String, w: int, h: int, cols: Array, pal: Array, pebbles: Array, glint: Color) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base_y := h - 5.0
	# pedrinhas na base
	for k in 9:
		var c := Vector2(w / 2.0 + (k - 4) * 3.2, base_y + 1.0 + (k % 3))
		for y in range(-2, 3):
			for x in range(-3, 4):
				if Vector2(x / 3.0, y / 2.0).length() < 1.0:
					var px := int(c.x) + x
					var py := int(c.y) + y
					if px >= 0 and px < w and py < h:
						img.set_pixel(px, py, Color(pebbles[0 if y > 0 else (2 if x < 0 else 1)]))
	for col in cols:
		var cx: float = col[0]
		var cw: float = col[1]
		var ch: float = col[2]
		var tilt: float = col[3]
		var ax := Vector2(sin(tilt), -cos(tilt))
		var side := Vector2(cos(tilt), sin(tilt))
		var foot := Vector2(w / 2.0 + cx, base_y)
		for y in h:
			for x in w:
				var d := Vector2(x + 0.5, y + 0.5) - foot
				var v := d.dot(ax) / ch
				var u := d.dot(side) / cw
				if v < 0.0 or v > 1.0 or absf(u) > 1.0:
					continue
				var tip := 0.72
				if v > tip and (v - tip) / (1.0 - tip) > 1.0 - absf(u):
					continue
				var i := 2
				if u < -0.35:
					i = 3
				elif u > 0.4:
					i = 1
				if v > tip:
					i = mini(i + 1, 4) if u < 0.0 else i
				if absf(u + 0.35) < 0.12 and v < tip:
					i = 4
				if v < 0.12:
					i = maxi(i - 1, 0)
				img.set_pixel(x, y, Color(pal[i]))
	_outline(img, Color(pal[0]).darkened(0.5))
	# brilho que corre pelos prismas
	var frames: Array[Image] = []
	for f in FRAMES:
		var fr := img.duplicate() as Image
		var gy := int(lerpf(base_y, 4.0, fmod(f / float(FRAMES) * 1.5, 1.0)))
		for x in w:
			var c := fr.get_pixel(x, gy)
			if c.a > 0.5 and c != Color(pal[0]).darkened(0.5):
				fr.set_pixel(x, gy, c.lerp(glint, 0.55))
		if f % 8 < 3:
			var sp := Vector2i(int(w / 2.0 + cols[0][0]), int(base_y - cols[0][2] * 0.86))
			for d in [Vector2i(0, -2), Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(2, 0)]:
				var q: Vector2i = sp + d + Vector2i(-3, -2)
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
					fr.set_pixel(q.x, q.y, glint)
		frames.append(fr)
	_sheet(id, frames, w / 2, int(base_y))

func _rocks() -> void:
	_prisms("bio_crystals", 40, 44, [[0.0, 5.0, 34.0, 0.05], [-8.0, 4.0, 22.0, -0.45], [8.0, 4.0, 24.0, 0.42], [3.0, 3.0, 14.0, 0.9]],
		["241a4a", "3a3a8a", "4f7ac8", "7ab8ea", "c8f4ff"], ["4a4458", "6a6478", "8a8498"], Color("ffffff"))
	_prisms("bio_icerock", 42, 40, [[-2.0, 6.0, 30.0, -0.12], [9.0, 5.0, 22.0, 0.38], [-11.0, 4.0, 16.0, -0.6]],
		["2a4a72", "5a8ab8", "8ebce0", "c2e2f6", "f4fcff"], ["8aa0b8", "aabed2", "cad8e6"], Color("ffffff"))
	_recolor("rock_0", "bio_mossrock", ["2e5a4a", "3e7a5e", "5a9a72"], ["1e2a30", "2e3e44", "445a5e", "5e7676", "7a9290"], ["1e2a30", "2e3e44", "445a5e", "5e7676", "7a9290"])
	_recolor("sandrock", "bio_redrock", ["6a3a22"], ["3a1e14", "5e3020", "84482c", "a8643c", "c88a5a"], ["3a1e14", "5e3020", "84482c", "a8643c", "c88a5a"])

func _berries() -> void:
	# cristal: arbusto violeta com frutos azuis que brilham; savana: arbusto seco de frutos dourados
	_recolor("berry", "bio_glowberry", ["24204e", "3a3480", "5450b0", "7a7ad0"], ["2e2440", "4a3a60"], [], ["2a8ab8", "48c8e8", "a8f4ff"])
	_recolor("berry", "bio_dryberry", ["4a4418", "6a6422", "8a8030", "aa9a40"], ["3a2a18", "5a4428"], [], ["b86a18", "e89a28", "f8d060"])
	_pumpkins()
	_glowcaps()

## Abóboras da Floresta Rubra: três gomos laranja com rama.
func _pumpkins() -> void:
	var w := 44
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var pal := ["6a2a0a", "a8460e", "d8701a", "f09a30", "fcc860"]
	var leaf := ["1e3a14", "2e5a1c", "4a7e2a"]
	# ramas e folhas
	for k in 30:
		var a := k * 0.7
		var p := Vector2(w / 2.0 + cos(a) * (8 + k % 9), h - 8.0 + sin(a) * 4.0)
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			var q: Vector2i = Vector2i(p) + d
			if q.x >= 0 and q.x < w and q.y >= 0 and q.y < h:
				img.set_pixel(q.x, q.y, Color(leaf[k % 3]))
	for pk in [[Vector2(14, 21), 8.0, 6.0], [Vector2(30, 22), 7.0, 5.5], [Vector2(22, 15), 9.0, 7.0]]:
		var c: Vector2 = pk[0]
		for y in h:
			for x in w:
				var d := Vector2((x - c.x) / pk[1], (y - c.y) / pk[2])
				if d.length() < 1.0:
					var col := _shade(pal, d.x, d.y, 0.0)
					# gomos: sulcos verticais
					if absf(fmod(absf(x - c.x) + 0.5, pk[1] * 0.5)) < 0.8 and absf(d.x) > 0.15:
						col = col.darkened(0.22)
					img.set_pixel(x, y, col)
		# talo
		for y in range(int(c.y - pk[2] - 2), int(c.y - pk[2] + 1)):
			img.set_pixel(int(c.x), y, Color("4a3a1a"))
			img.set_pixel(int(c.x) + 1, y, Color("6a5a2a"))
	_outline(img, Color("1e0c06"))
	_sheet("bio_pumpkin", _frames_of(img, 12, 0.6), w / 2, h - 6)

## Cogumelinhos luminosos (comida do Brejo dos Cogumelos).
func _glowcaps() -> void:
	var w := 42
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var pal := ["1a5a5a", "2a8a84", "48b8a8", "84e4cc", "d0fff0"]
	for k in 7:
		var c := Vector2(9 + k * 4.0 + r.randf_range(-2, 2), h - 6.0 - r.randf_range(0, 6))
		var cw := r.randf_range(3.5, 6.0)
		var stem_h := r.randf_range(4.0, 9.0)
		for y in range(int(c.y - stem_h), int(c.y) + 1):
			img.set_pixel(int(c.x), y, Color("d8ccb4"))
			img.set_pixel(int(c.x) + 1, y, Color("a8987e"))
		var top := c - Vector2(0, stem_h)
		for y in range(int(top.y - cw * 0.7), int(top.y) + 1):
			for x in range(int(top.x - cw), int(top.x + cw) + 2):
				var d := Vector2((x - top.x - 0.5) / cw, (y - top.y) / (cw * 0.7))
				if d.length() < 1.0 and x >= 0 and x < w and y >= 0:
					img.set_pixel(x, y, _shade(pal, d.x, d.y + 0.3, 0.0))
	_outline(img, Color("0a1a1c"))
	_sheet("bio_glowcap", _frames_of(img, 14, 0.6), w / 2, h - 6)

# =====================================================================  miudezas do chão

## Atlas de enfeites pequenos (sem colisão), 32x32 por peça, na ordem de Biomes.DECOR.
func _decor() -> void:
	var pieces: Array[Image] = []
	var names: Array[String] = []
	var add := func(n: String, img: Image) -> void:
		names.append(n)
		pieces.append(img)
	# cristal
	add.call("shard_a", _mini_prisms([[0.0, 2.5, 12.0, 0.1], [-4.0, 2.0, 8.0, -0.5]], ["241a4a", "3a3a8a", "4f7ac8", "7ab8ea", "c8f4ff"]))
	add.call("shard_b", _mini_prisms([[0.0, 2.0, 9.0, -0.2], [3.0, 2.0, 7.0, 0.5], [-3.0, 1.5, 5.0, -0.7]], ["3a1a5a", "5a2e8e", "8050c0", "b080e8", "f0d0ff"]))
	# outono
	add.call("leaves_a", _leaf_pile(1))
	add.call("leaves_b", _leaf_pile(2))
	# savana
	add.call("tuft_a", _grass_tuft(3, ["6a5a24", "a08c3c", "cdb85a", "eadc8a"]))
	add.call("tuft_b", _grass_tuft(4, ["7a5a2a", "b08848", "d0aa64", "ecd290"]))
	# cogumelos
	add.call("mini_a", _mini_shrooms(5, ["4a2270", "6e36a0", "9658c8", "c088e8", "e8c8ff"]))
	add.call("mini_b", _mini_shrooms(6, ["1a5a5a", "2a8a84", "48b8a8", "84e4cc", "d0fff0"]))
	# tundra
	add.call("ice_a", _mini_prisms([[0.0, 2.5, 10.0, 0.15], [4.0, 2.0, 6.0, 0.7]], ["2a4a72", "5a8ab8", "8ebce0", "c2e2f6", "f4fcff"]))
	add.call("ice_b", _grass_tuft(7, ["5a7a9a", "8aaccc", "c0dcf0", "f4fcff"]))
	# cânion
	add.call("pebble_a", _pebbles(8, ["4e2216", "7a3a24", "a85a36", "cc8456"]))
	add.call("tuft_c", _grass_tuft(9, ["5a4a22", "8a7432", "b09848", "d0bc6a"]))
	var atlas := Image.create(32 * pieces.size(), 32, false, Image.FORMAT_RGBA8)
	for k in pieces.size():
		atlas.blit_rect(pieces[k], Rect2i(0, 0, 32, 32), Vector2i(k * 32, 0))
	atlas.save_png("res://assets/biome_decor.png")
	print("DECOR ", names)

func _mini_prisms(cols: Array, pal: Array) -> Image:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for col in cols:
		var ax := Vector2(sin(col[3]), -cos(col[3]))
		var side := Vector2(cos(col[3]), sin(col[3]))
		var foot := Vector2(16.0 + col[0], 27.0)
		for y in 32:
			for x in 32:
				var d := Vector2(x + 0.5, y + 0.5) - foot
				var v := d.dot(ax) / float(col[2])
				var u := d.dot(side) / float(col[1])
				if v < 0.0 or v > 1.0 or absf(u) > 1.0:
					continue
				if v > 0.7 and (v - 0.7) / 0.3 > 1.0 - absf(u):
					continue
				img.set_pixel(x, y, Color(pal[3 if u < -0.3 else (1 if u > 0.4 else 2)]))
	_outline(img, Color(pal[0]).darkened(0.5))
	return img

func _leaf_pile(seed_v: int) -> Image:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var leaf := [Color("8e2a18"), Color("b8401c"), Color("d8641e"), Color("e89a2c"), Color("f0c040")]
	for k in 70:
		var a := r.randf() * TAU
		var rr := sqrt(r.randf())
		var p := Vector2(16, 25) + Vector2(cos(a) * 9.0, sin(a) * 4.0) * rr
		var c: Color = leaf[r.randi() % leaf.size()]
		if rr > 0.7:
			c = c.darkened(0.2)
		img.set_pixel(int(p.x), int(p.y), c)
		img.set_pixel(int(p.x) + 1, int(p.y), c.lightened(0.1))
	return img

func _grass_tuft(seed_v: int, pal: Array) -> Image:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	for k in 11:
		var x := 16.0 + r.randf_range(-6, 6)
		var hgt := r.randf_range(5, 11)
		var lean := r.randf_range(-0.35, 0.35)
		for s in int(hgt):
			var t := s / hgt
			var c := Color(pal[clampi(int(t * pal.size()), 0, pal.size() - 1)])
			img.set_pixel(clampi(int(x + lean * s), 0, 31), 27 - s, c)
	_outline(img, Color(pal[0]).darkened(0.55))
	return img

func _mini_shrooms(seed_v: int, pal: Array) -> Image:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	for k in 3:
		var c := Vector2(16 + (k - 1) * 6 + r.randf_range(-1, 1), 27 - r.randf_range(0, 2))
		var cw := r.randf_range(2.5, 4.0)
		var sh := r.randf_range(3, 6)
		for y in range(int(c.y - sh), int(c.y) + 1):
			img.set_pixel(int(c.x), y, Color("d8ccb4"))
		var top := c - Vector2(0, sh)
		for y in range(int(top.y - cw * 0.7), int(top.y) + 1):
			for x in range(int(top.x - cw), int(top.x + cw) + 2):
				var d := Vector2((x - top.x - 0.5) / cw, (y - top.y) / (cw * 0.7))
				if d.length() < 1.0:
					img.set_pixel(x, y, _shade(pal, d.x, d.y + 0.3, 0.0))
	_outline(img, Color(pal[0]).darkened(0.6))
	return img

func _pebbles(seed_v: int, pal: Array) -> Image:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	for k in 4:
		var c := Vector2(16 + r.randf_range(-8, 8), 25 + r.randf_range(-2, 2))
		var s := r.randf_range(1.5, 3.2)
		for y in range(-3, 4):
			for x in range(-4, 5):
				var d := Vector2(x / s, y / (s * 0.7))
				if d.length() < 1.0:
					img.set_pixel(int(c.x) + x, int(c.y) + y, _shade(pal, d.x, d.y, 0.0))
	_outline(img, Color(pal[0]).darkened(0.5))
	return img

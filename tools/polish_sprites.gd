## Acabamento das folhas para o corpo articulado (rodar depois de extract_sprites.gd e back_frames.gd):
## 1) apaga a sombra pintada sob os pés (o jogo desenha a sua, e a pintada andava junto com as pernas);
## 2) deixa o desenho de costas com a mesma altura do de frente, para o boneco não encolher ao virar.
## Pode ser repetido sem estragar o resultado.
extends SceneTree

const PEOPLE := {"guerreiro": [0, 5], "guerreira": [3, 2], "arqueiro": [1, 5], "mago": [1, 2], "sacerdote": [0, 5], "assassino": [0, 7],
	"campones": [0, 1], "construtor": [1, 2], "lenhador": [0, 6], "minerador": [0, 1]}

func _initialize() -> void:
	for id in PEOPLE:
		var art := _load(id)
		var mask := _load(id + "_mask") if FileAccess.file_exists("res://assets/units/%s_mask.png" % id) else null
		var w := art.get_width() / 9
		for k in 9:
			_clean(art, mask, k * w, w)
		var a := _bounds(art, PEOPLE[id][0] * w, w)
		var b := _bounds(art, PEOPLE[id][1] * w, w)
		if a.size.y - b.size.y >= 2:
			for img: Image in [art, mask]:
				if img:
					_grow(img, PEOPLE[id][1] * w, w, b, a)
		art.save_png("res://assets/units/%s.png" % id)
		if mask:
			mask.save_png("res://assets/units/%s_mask.png" % id)
		print(id, " ", a.size.y, " ", b.size.y)
	print("POLISH_OK")
	quit()

func _load(id: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/units/%s.png" % id))
	img.convert(Image.FORMAT_RGBA8)
	return img

func _bounds(img: Image, x0: int, w: int) -> Rect2i:
	return img.get_region(Rect2i(x0, 0, w, img.get_height())).get_used_rect()

## Remove pixels quase pretos das últimas linhas que não são contorno de algo claro.
func _clean(img: Image, mask: Image, x0: int, w: int) -> void:
	var r := _bounds(img, x0, w)
	var src := img.get_region(Rect2i(x0, 0, w, img.get_height()))
	for y in range(r.end.y - 6, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := src.get_pixel(x, y)
			if c.a < 0.5 or c.v > 0.17:
				continue
			var edge := false
			for o: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < src.get_height():
					var n := src.get_pixelv(q)
					edge = edge or (n.a > 0.5 and n.v > 0.22)
			if not edge:
				img.set_pixel(x0 + x, y, Color.TRANSPARENT)
				if mask:
					mask.set_pixel(x0 + x, y, Color(0, 0, 0, 1))

	_dust(img, mask, x0, w)

## Apaga restos escuros soltos do corpo.
func _dust(img: Image, mask: Image, x0: int, w: int) -> void:
	var seen := {}
	for y in img.get_height():
		for x in w:
			if seen.has(Vector2i(x, y)) or img.get_pixel(x0 + x, y).a < 0.5:
				continue
			var part: Array[Vector2i] = [Vector2i(x, y)]
			seen[part[0]] = true
			var light := 0.0
			var i := 0
			while i < part.size():
				var p := part[i]
				i += 1
				light = maxf(light, img.get_pixel(x0 + p.x, p.y).v)
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q := p + Vector2i(dx, dy)
						if q.x >= 0 and q.y >= 0 and q.x < w and q.y < img.get_height() and not seen.has(q) and img.get_pixel(x0 + q.x, q.y).a > 0.5:
							seen[q] = true
							part.append(q)
			if part.size() < 16 and light < 0.4:
				for p in part:
					img.set_pixel(x0 + p.x, p.y, Color.TRANSPARENT)
					if mask:
						mask.set_pixel(x0 + p.x, p.y, Color(0, 0, 0, 1))

## Estica o quadro (vizinho mais próximo) até a altura do quadro de frente, com os pés no mesmo lugar.
func _grow(img: Image, x0: int, w: int, b: Rect2i, a: Rect2i) -> void:
	var part := img.get_region(Rect2i(x0 + b.position.x, b.position.y, b.size.x, b.size.y))
	var wide := roundi(b.size.x * float(a.size.y) / b.size.y)
	part.resize(wide, a.size.y, Image.INTERPOLATE_NEAREST)
	var black := img.get_pixel(x0, 0)
	img.fill_rect(Rect2i(x0, 0, w, img.get_height()), black)
	var x := clampi(b.position.x - (wide - b.size.x) / 2, 0, w - wide)
	img.blit_rect(part, Rect2i(0, 0, wide, a.size.y), Vector2i(x0 + x, a.position.y))

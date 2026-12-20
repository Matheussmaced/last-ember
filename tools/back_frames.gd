## Completa as folhas que não têm desenho de costas: copia um quadro e cobre o rosto com cabelo.
## Uso (depois de extract_sprites.gd): godot --headless --path . --script res://tools/back_frames.gd
extends SceneTree

## Opcional: passe nomes após "--" para refazer só alguns (refazer guerreira/mago exige extrair de novo).
const JOBS := {"minerador": {"from": 0, "to": 1, "face": Rect2i(22, 20, 15, 7), "lamp": Rect2i(28, 10, 9, 8)}}
## Quem não tem costas desenhadas: cabeça e costas repintadas com sombreado liso.
const PAINTED := {
	"guerreira": {"from": 3, "to": 2, "head": ["5a1410", "8e2418", "b93524", "d9523a"], "cloak": ["241c3e", "342a5a", "463a78", "5b4d94"], "tail": true},
	"mago": {"from": 1, "to": 2, "head": ["8c8a9e", "b4b2c4", "d8d6e2", "efeef6"], "cloak": ["2a1a5c", "3c2880", "4f37a0", "6549ba"], "hat": true},
}

func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for id in JOBS:
		if not only.is_empty() and not only.has(id):
			continue
		var j: Dictionary = JOBS[id]
		var art := Image.load_from_file("res://assets/units/%s.png" % id)
		var mask := Image.load_from_file("res://assets/units/%s_mask.png" % id)
		var w := art.get_width() / 9
		var h := art.get_height()
		var src := art.get_region(Rect2i(j.from * w, 0, w, h))
		var sm := mask.get_region(Rect2i(j.from * w, 0, w, h))
		# caixa do rosto: pele na metade de cima
		var box := Rect2i()
		for y in h * 11 / 20:
			for x in w:
				if sm.get_pixel(x, y).b > 0.5:
					box = box.merge(Rect2i(x, y, 1, 1)) if box.size != Vector2i.ZERO else Rect2i(x, y, 1, 1)
		box = j.get("face", box.grow(1))
		var hairs: Array[Color] = []
		for y in h * 12 / 20:
			for x in w:
				if sm.get_pixel(x, y).g > 0.5:
					hairs.append(src.get_pixel(x, y))
		if hairs.size() < 8:
			hairs = [Color("2a1812"), Color("3a2218"), Color("4a2c1e"), Color("5c3826")]
		hairs.sort_custom(func(a, b): return a.v < b.v)
		var out := src.duplicate()
		var om := sm.duplicate()
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var c := src.get_pixel(x, y)
				var m := sm.get_pixel(x, y)
				if c.a < 0.5 or m.r > 0.5 or (m.g > 0.5 and not (j.has("full") and box.grow(-1).has_point(Vector2i(x, y)))):
					continue
				# mechas verticais, mais escuras embaixo
				var k := 0.72 - 0.4 * float(y - box.position.y) / box.size.y + (0.1 if x % 4 < 2 else 0.0)
				out.set_pixel(x, y, hairs[clampi(int(k * hairs.size()), 0, hairs.size() - 1)])
				om.set_pixel(x, y, Color(0, 1, 0, 1))
		if j.has("lamp"): # apaga a lanterna: repete o metal do lado esquerdo do capacete
			var l: Rect2i = j.lamp
			for y in range(l.position.y, l.end.y):
				for x in range(l.position.x, l.end.x):
					out.set_pixel(x, y, src.get_pixel(25 + x % 2, y).darkened(0.05 * ((x - l.position.x) / 3)))
		if j.has("cover"): # manto liso no lugar da barba e do enfeite do peito
			var r: Rect2i = j.cover
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					var c: Color = out.get_pixel(x, y)
					if c.a > 0.5 and not (c.h > 0.64 and c.h < 0.8 and c.s > 0.35) and c.v > 0.3:
						out.set_pixel(x, y, [Color("4a2f96"), Color("5a3cb4"), Color("4f34a2")][(x / 2) % 3])
						om.set_pixel(x, y, Color(1, 0, 0, 1))
		art.blit_rect(out, Rect2i(0, 0, w, h), Vector2i(j.to * w, 0))
		mask.blit_rect(om, Rect2i(0, 0, w, h), Vector2i(j.to * w, 0))
		art.save_png("res://assets/units/%s.png" % id)
		mask.save_png("res://assets/units/%s_mask.png" % id)
	for id in PAINTED:
		if only.is_empty() or only.has(id):
			_paint_back(id, PAINTED[id])
	print("BACK_OK")
	quit()

func _ramp(list: Array, k: float) -> Color:
	return Color(list[clampi(int(k * list.size()), 0, list.size() - 1)])

func _paint_back(id: String, j: Dictionary) -> void:
	var art := Image.load_from_file("res://assets/units/%s.png" % id)
	var mask := Image.load_from_file("res://assets/units/%s_mask.png" % id)
	var w := art.get_width() / 9
	var h := art.get_height()
	var src := art.get_region(Rect2i(j.from * w, 0, w, h))
	var sm := mask.get_region(Rect2i(j.from * w, 0, w, h))
	var out := src.duplicate()
	var om := sm.duplicate()
	var used := src.get_used_rect()
	var face := Rect2i()
	for y in h * 7 / 10:
		for x in w:
			if sm.get_pixel(x, y).b > 0.5 and y < used.position.y + used.size.y * (0.5 if j.has("hat") else 0.6):
				face = face.merge(Rect2i(x, y, 1, 1)) if face.size != Vector2i.ZERO else Rect2i(x, y, 1, 1)
	var cx := face.position.x + face.size.x / 2 - 2
	var neck: int = mini(face.end.y, used.position.y + int(used.size.y * 0.55))
	var hip := used.end.y - int(used.size.y * 0.22)
	if j.has("hat"):
		_paint_robe(out, om, src, j, cx, neck)
		_save_back(id, art, mask, out, om, j, w, h)
		return
	# costas: capa que abre para baixo, com duas dobras; some o que aparecia na frente (espada, barba)
	for y in range(neck, hip + 1):
		var t := float(y - neck) / maxf(1.0, hip - neck)
		var half := int(lerpf(5.0, 8.0, t))
		for x in w:
			var dx := x - cx
			if absi(dx) > half:
				if not j.has("hat"):
					out.set_pixel(x, y, Color.TRANSPARENT)
				continue
			var k := 0.62 - 0.035 * dx - 0.2 * t
			if absi(dx) == 3 and t > 0.3:
				k -= 0.3
			var c := _ramp(j.cloak, k)
			if absi(dx) == half or y == hip:
				c = Color("1a1024")
			out.set_pixel(x, y, c)
			om.set_pixel(x, y, Color(1, 0, 0, 1))
	# nuca: cabelo redondo, claro em cima e à esquerda
	var top: int = used.position.y if not j.has("hat") else neck - 6
	for y in range(top, neck + 2):
		for x in w:
			var c: Color = out.get_pixel(x, y)
			var dx := x - cx
			if j.has("hat"):
				# sob a aba do chapéu, só o contorno arredondado da nuca
				if absi(dx) > (5 if y < neck - 1 else 3):
					continue
			elif src.get_pixel(x, y).a < 0.5:
				continue
			var edge := false
			for o: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var q := Vector2i(x, y) + o
				edge = edge or q.x < 0 or q.x >= w or q.y < 0 or src.get_pixel(q.x, q.y).a < 0.5
			var k := 0.95 - 0.55 * float(y - top) / maxf(1.0, neck - top) - 0.02 * dx
			if not j.has("hat") and dx == 4 and y > top + 3:
				k -= 0.25
			out.set_pixel(x, y, Color("1a1024") if edge and not j.has("hat") else _ramp(j.head, k))
			om.set_pixel(x, y, Color(0, 1, 0, 1))
	if j.has("tail"): # rabo de cavalo caindo pelo meio das costas
		var widths := [2, 3, 3, 3, 3, 2, 2, 2, 1, 1, 0]
		var start := neck - 6
		for i in widths.size():
			var y := start + i
			for dx in range(-widths[i] - 1, widths[i] + 2):
				var x := cx + dx
				var side: bool = absi(dx) == widths[i] + 1
				out.set_pixel(x, y, Color("2a0c0a") if side else _ramp(j.head, 0.85 - 0.06 * i - 0.08 * dx))
				om.set_pixel(x, y, Color(0, 0 if side else 1, 0, 1))
		for dx in range(-1, 2):
			out.set_pixel(cx + dx, start, Color("d8a83a"))
			om.set_pixel(cx + dx, start, Color(0, 0, 0, 1))
	_save_back(id, art, mask, out, om, j, w, h)

func _save_back(id: String, art: Image, mask: Image, out: Image, om: Image, j: Dictionary, w: int, h: int) -> void:
	art.blit_rect(out, Rect2i(0, 0, w, h), Vector2i(j.to * w, 0))
	mask.blit_rect(om, Rect2i(0, 0, w, h), Vector2i(j.to * w, 0))
	art.save_png("res://assets/units/%s.png" % id)
	mask.save_png("res://assets/units/%s_mask.png" % id)

## Manto visto por trás: mesma silhueta, sem barba nem enfeites, com cabelo sob a aba.
func _paint_robe(out: Image, om: Image, src: Image, j: Dictionary, cx: int, neck: int) -> void:
	var w := src.get_width()
	var end := src.get_used_rect().end.y
	for y in range(neck - 4, end):
		for x in w:
			var c := src.get_pixel(x, y)
			var dx := x - cx
			if c.a < 0.5 or (absi(dx) > 7 and c.h < 0.12 and c.s > 0.4): # cajado fica
				continue
			var edge := false
			for o: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var q := Vector2i(x, y) + o
				edge = edge or q.x < 0 or q.x >= w or q.y >= src.get_height() or src.get_pixel(q.x, q.y).a < 0.5
			var t := float(y - neck) / maxf(1.0, end - neck)
			var k := 0.66 - 0.03 * dx - 0.2 * t - (0.25 if absi(dx) == 3 and t > 0.25 else 0.0)
			out.set_pixel(x, y, Color("1a1024") if edge else _ramp(j.cloak, k))
			om.set_pixel(x, y, Color(1, 0, 0, 1))
	# cinto dourado com fivela, barra bordada e uma gola que separa o manto do cabelo
	var belt := neck + int((end - neck) * 0.42)
	for y in range(neck, end):
		for x in w:
			if om.get_pixel(x, y).r < 0.5 or out.get_pixel(x, y).v < 0.15:
				continue
			var gold := y == belt or y == end - 3 or (y == belt + 1 and absi(x - cx) <= 1)
			if gold:
				out.set_pixel(x, y, Color("e0b44a") if x <= cx else Color("a87c2c"))
				om.set_pixel(x, y, Color(0, 0, 0, 1))
			elif y == belt + 2 or y == neck + 1 or (y > belt + 2 and absi(x - cx) == 0):
				out.set_pixel(x, y, _ramp(j.cloak, 0.05))
	var widths := [5, 5, 4, 3, 1]
	for i in widths.size():
		var y: int = neck - 4 + i
		for dx in range(-widths[i], widths[i] + 1):
			if src.get_pixel(cx + dx, y).a < 0.5:
				continue
			out.set_pixel(cx + dx, y, _ramp(j.head, 0.9 - 0.12 * i - 0.04 * dx))
			om.set_pixel(cx + dx, y, Color(0, 1, 0, 1))

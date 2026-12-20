## Desenha o ícone do LAST EMBER (chama sobre a vila) e grava assets/app_icon.png e assets/app_icon.ico.
## godot --headless --path . --script res://tools/make_icon.gd
extends SceneTree

const N := 32
var g: Image

func _initialize() -> void:
	g = Image.create(N, N, false, Image.FORMAT_RGBA8)
	_tile()
	_castle()
	_flame()
	_sparks()
	var big := g.duplicate()
	big.resize(256, 256, Image.INTERPOLATE_NEAREST)
	big.save_png("res://assets/app_icon.png")
	_ico(big)
	print("ICON_OK")
	quit()

func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < N and y < N:
		g.set_pixel(x, y, c)

func _tile() -> void:
	for y in N:
		for x in N:
			var corner := Vector2(minf(x, N - 1 - x), minf(y, N - 1 - y))
			if corner.x < 3 and corner.y < 3 and corner.length() < 2.2 - (0.0 if corner.x + corner.y > 1 else -1.0):
				continue
			var k := float(y) / N
			var c := Color("1a1226").lerp(Color("4a1c1c"), pow(k, 1.8)).lerp(Color("8a3416"), pow(k, 6.0))
			var edge := minf(corner.x, corner.y)
			if edge < 1.0:
				c = Color("0e0a14")
			elif edge < 2.0:
				c = c.darkened(0.25)
			_px(x, y, c)

func _castle() -> void:
	var ink := Color("0e0a14")
	for x in range(3, 29):
		for y in range(25, 30):
			_px(x, y, ink)
	for t in [[5, 19, 3], [13, 16, 6], [24, 20, 3]]:
		for x in range(t[0], t[0] + t[2]):
			for y in range(t[1], 25):
				_px(x, y, ink)
		for x in range(t[0], t[0] + t[2], 2):
			_px(x, t[1] - 1, ink)
	for y in range(21, 25):
		_px(16, y, Color("ffb43a")) # janela acesa

func _flame() -> void:
	# gota de fogo: ponta torta no alto, barriga embaixo; cada camada menor e mais clara
	for layer in [[0.0, 25.0, 9.5, Color("c8321c")], [6.0, 24.0, 7.2, Color("f0781e")], [11.0, 23.0, 4.8, Color("ffd24a")], [16.0, 22.0, 2.6, Color("fff2b0")]]:
		var top: float = layer[0] + 3.0
		var bottom: float = layer[1]
		for y in range(int(top), int(bottom) + 1):
			var t := (y - top) / (bottom - top)
			var width: float = layer[2] * pow(t, 0.85) * sqrt(maxf(0.0, 1.0 - pow(t, 5.0)))
			var cx := 16.0 + 4.5 * pow(1.0 - t, 2.2) * (1.0 if layer[0] < 7.0 else 0.6)
			for x in range(int(cx - width), int(cx + width) + 1):
				if absf(x - cx) <= width:
					_px(x, y, layer[3])

func _sparks() -> void:
	for p in [[8, 9], [24, 8], [6, 14], [26, 15], [11, 5], [21, 4]]:
		_px(p[0], p[1], Color("ffb43a"))

func _ico(big: Image) -> void:
	var sizes := [256, 128, 64, 48, 32, 24, 16]
	var blobs: Array = []
	for s in sizes:
		var im := big.duplicate()
		im.resize(s, s, Image.INTERPOLATE_NEAREST)
		blobs.append(im.save_png_to_buffer())
	var out := PackedByteArray()
	out.append_array(PackedByteArray([0, 0, 1, 0, sizes.size(), 0]))
	var offset := 6 + 16 * sizes.size()
	for i in sizes.size():
		var s: int = sizes[i]
		var d := PackedByteArray()
		d.resize(16)
		d[0] = 0 if s == 256 else s
		d[1] = 0 if s == 256 else s
		d.encode_u16(4, 1)
		d.encode_u16(6, 32)
		d.encode_u32(8, blobs[i].size())
		d.encode_u32(12, offset)
		out.append_array(d)
		offset += blobs[i].size()
	for b in blobs:
		out.append_array(b)
	var f := FileAccess.open("res://assets/app_icon.ico", FileAccess.WRITE)
	f.store_buffer(out)
	f.close()

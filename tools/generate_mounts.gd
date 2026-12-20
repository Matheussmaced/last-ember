## Desenha o ícone do botão de montaria (os quadros das montarias vêm de render_mounts.gd).
## Uso: godot --headless --path . --script res://tools/generate_mounts.gd
extends SceneTree

var img: Image

func _initialize() -> void:
	_icon()
	print("MOUNTS_OK")
	quit()

func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

func _icon() -> void:
	img = Image.create(12, 12, false, Image.FORMAT_RGBA8)
	var c := Color("f0dcae")
	for row: Array in [[1, 6, 7], [2, 6, 9], [3, 5, 10], [4, 4, 10], [5, 4, 11], [6, 3, 7], [6, 9, 11], [7, 3, 7], [8, 3, 7], [9, 2, 8], [10, 2, 9]]:
		for x in range(row[1], row[2]):
			_px(x, row[0], c)
	_px(6, 0, c)
	_px(8, 3, OUT)
	img.save_png("res://assets/ui/i_horse.png")

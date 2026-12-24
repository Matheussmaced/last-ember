## Cobre de neve o topo de uma folha de cenário (24 quadros, 6x4): gera a variante de inverno.
## godot --headless --path . -s res://tools/snow_dust.gd -- <id origem> <id novo> [cinza]
## Com "cinza", em vez de neve, as folhas ficam secas e cobertas de cinza (bioma de cinzas).
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ua: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/anim/scenery/scenery_anim.json"))
	var info: Dictionary = ua[a[0]]
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/anim/scenery/%s.png" % a[0]))
	img.convert(Image.FORMAT_RGBA8)
	var out := img.duplicate()
	var fh := int(info.h)
	var snow := [Color("f4f8fc"), Color("e4ecf5"), Color("c6d2e2")]
	if a.size() > 2 and a[2] == "cinza":
		for y in img.get_height():
			for x in img.get_width():
				var q := img.get_pixel(x, y)
				if q.a < 0.5 or (q.r > 0.55 and q.r > q.g * 1.4):
					continue
				var l := q.get_luminance()
				var dry := Color(l * 1.05 + 0.04, l * 0.92 + 0.03, l * 0.72, q.a)
				out.set_pixel(x, y, q.lerp(dry, 0.72))
		snow = [Color("8d8389"), Color("756c72"), Color("5e565c")]
		img = out.duplicate()
	for f0 in range(0, img.get_height(), fh):
		for x in img.get_width():
			# capa: depois do contorno escuro do topo, três pixels de neve
			var y := f0
			while y < f0 + fh and img.get_pixel(x, y).a < 0.5:
				y += 1
			y += 2 if y + 1 < f0 + fh and img.get_pixel(x, y + 1).get_luminance() < 0.18 else 1 # o contorno fica
			for k in 3:
				if y + k >= f0 + fh or img.get_pixel(x, y + k).a < 0.5:
					break
				var q := img.get_pixel(x, y + k)
				if q.r > 0.55 and q.r > q.g * 1.4:
					break
				var c: Color = snow[k] if k < 2 or (x % 2) == 0 else img.get_pixel(x, y + k)
				out.set_pixel(x, y + k, c)
			# no meio da copa, um fio de neve sobre cada folha (logo abaixo de um traço escuro)
			for yy in range(y + 3, f0 + fh - 1):
				var p := img.get_pixel(x, yy)
				var up := img.get_pixel(x, yy - 1)
				if p.a >= 0.5 and p.get_luminance() > 0.25 and up.a >= 0.5 and up.get_luminance() < 0.2 and (x + yy) % 3 != 0 and yy - f0 < fh * 0.6:
					out.set_pixel(x, yy, snow[2])
	out.save_png(ProjectSettings.globalize_path("res://assets/anim/scenery/%s.png" % a[1]))
	print("ok ", a[1])
	quit()

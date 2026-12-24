## Gera o desenho parado (assets/units/<id>.png, 1 quadro) dos chefes que só existem no pacote "mundo vivo",
## a partir do quadro "idle" da folha de andar, na escala do jogo (metade). Registra em sprites.json.
## Uso: godot --headless --path . --script res://tools/make_boss_stills.gd
extends SceneTree

const NEW := ["slime_king", "spider_queen", "ancient_ent", "hydra", "infernal_minotaur", "frost_titan"]

func _initialize() -> void:
	var anim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/anim/units/units_anim.json"))
	var path := "res://assets/units/sprites.json"
	var sprites: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for id in NEW:
		var d: Dictionary = anim[id + "_walk"]
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/anim/units/%s_walk.png" % id))
		var f := int(d.idle)
		var fr := img.get_region(Rect2i((f % 6) * int(d.w), (f / 6) * int(d.h), int(d.w), int(d.h)))
		fr.resize(int(d.w) / 2, int(d.h) / 2, Image.INTERPOLATE_NEAREST)
		fr.save_png(ProjectSettings.globalize_path("res://assets/units/%s.png" % id))
		sprites[id] = {"frames": 1, "w": fr.get_width(), "h": fr.get_height()}
		print(id, " ", fr.get_size())
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(sprites, "\t", true))
	quit()

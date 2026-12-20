## Carrega dados, texturas e metadados de sprites. Somente leitura.
extends Node

var buildings: Dictionary = {}
var enemies: Dictionary = {}
var items: Dictionary = {}
var talents: Dictionary = {}
var units: Dictionary = {}
var scenery: Dictionary = {}
var sprites: Dictionary = {}
## Mantém as texturas vivas: comandos de _draw() não seguram referência.
var _textures: Dictionary = {}

func _enter_tree() -> void:
	buildings = _load_folder("buildings")
	enemies = _load_folder("enemies")
	items = _load_folder("items")
	talents = _load_folder("talents")
	units = _load_folder("units")
	scenery = _json("res://assets/scenery/scenery.json")
	sprites = _json("res://assets/units/sprites.json")

func _json(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}

func _load_folder(folder: String) -> Dictionary:
	var out := {}
	var path := "res://data/%s/" % folder
	for f in ResourceLoader.list_directory(path):
		if f.ends_with(".tres"):
			var r: Resource = load(path + f)
			out[r.get("id")] = r
	return out

func tex(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load("res://assets/%s.png" % name)
	return _textures[name]

## Aplica um sprite de cenário com a base alinhada à origem do nó.
func dress(s: Sprite2D, id: String) -> void:
	s.centered = false
	s.texture = tex("scenery/" + id)
	s.offset = -Vector2(scenery[id].x, scenery[id].y)

var _rigs: Dictionary = {}
## Articulações de um quadro (centro x, pescoço, quadril, pé), medidas no próprio desenho.
func rig(sheet: String, frame: int) -> Vector4:
	var key := "%s|%d" % [sheet, frame]
	if not _rigs.has(key):
		if not _images.has(sheet):
			_images[sheet] = tex("units/" + sheet).get_image()
			if _images[sheet].is_compressed():
				_images[sheet].decompress()
		var img: Image = _images[sheet]
		var w := int(sprites[sheet].w)
		var top := -1
		var foot := 0
		for y in img.get_height():
			var n := 0
			for x in w:
				if img.get_pixel(frame * w + x, y).a > 0.5:
					n += 1
			if n > 2:
				if top < 0: top = y
				foot = y
		var tall := foot - top
		var hip := foot - roundi(tall * 0.24)
		var sum := 0.0
		var count := 0.0
		for y in range(hip - 2, foot):
			for x in w:
				var c := img.get_pixel(frame * w + x, y)
				if c.a > 0.5 and c.v > 0.14:
					sum += x
					count += 1.0
		_rigs[key] = Vector4(roundf(sum / count) if count > 0.0 else w / 2.0, top + roundi(tall * 0.47), hip, foot)
	return _rigs[key]
var _images: Dictionary = {}
var _legs: Dictionary = {}

## Cor média da calça e das botas de um quadro, para desenhar as pernas em movimento.
func leg_colors(sheet: String, frame: int) -> Array:
	var key := "%s|%d" % [sheet, frame]
	if not _legs.has(key):
		var r := rig(sheet, frame)
		var img: Image = _images[sheet]
		var w := int(sprites[sheet].w)
		var out := []
		for band: Vector2i in [Vector2i(int(r.z) + 1, int(r.w) - 3), Vector2i(int(r.w) - 2, int(r.w))]:
			var sum := Vector3.ZERO
			var n := 0
			for y in range(band.x, band.y + 1):
				for x in range(maxi(0, int(r.x) - 6), mini(w, int(r.x) + 7)):
					var c := img.get_pixel(frame * w + x, y)
					if c.a > 0.5 and c.v > 0.2 and c.v < 0.95:
						sum += Vector3(c.r, c.g, c.b)
						n += 1
			sum = sum / n if n > 0 else Vector3(0.28, 0.2, 0.18)
			out.append(Color(sum.x, sum.y, sum.z))
		_legs[key] = out
	return _legs[key]

## Registra uma folha de sprites montada em tempo de execução.
func add_sheet(name: String, img: Image, frames: int) -> void:
	sprites[name] = {"w": img.get_width() / frames, "h": img.get_height(), "frames": frames}
	_textures["units/" + name] = ImageTexture.create_from_image(img)
	_images[name] = img
	for cache: Dictionary in [_rigs, _legs]:
		for key: String in cache.keys():
			if key.begins_with(name + "|"):
				cache.erase(key)

## Material articulado para um sprite sem troca de cores.
func body_material(sheet: String, robe := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/units/body.gdshader")
	m.set_shader_parameter("cell", Vector2(sprites[sheet].w, sprites[sheet].h))
	m.set_shader_parameter("robe", 1.0 if robe else 0.0)
	if ResourceLoader.exists("res://assets/units/%s_mask.png" % sheet):
		m.set_shader_parameter("mask", tex("units/%s_mask" % sheet))
	return m

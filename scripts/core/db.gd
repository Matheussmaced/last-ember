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
	anim = _json("res://assets/anim/scenery/scenery_anim.json")
	anim.merge(_json("res://assets/anim/scenery/guardiao_towers_anim.json")) # torres novas do Guardião (tools/generate_guardiao_towers.gd)
	anim.merge(_json("res://assets/anim/scenery/biomes_anim.json")) # árvores e rochas dos biomas novos (tools/generate_biomes.gd)
	units_anim = _json("res://assets/anim/units/units_anim.json")
	for id in anim:
		if not id.ends_with("_lit"):
			scenery[id] = {"x": anim[id].x, "y": anim[id].y, "w": anim[id].w, "h": anim[id].h, "lit": anim[id].get("lit", false)}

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

## Folhas animadas do pacote "mundo vivo" (24 quadros, 6x4). Mesmos ids de assets/scenery.
var anim: Dictionary = {}
var units_anim: Dictionary = {}
const ANIM_FPS := 12.0
## Sprites de cenário animados vivos: um relógio só para todos.
var _animated: Dictionary = {}
var _clock := 0.0
var _last_frame := -1

func tex(name: String) -> Texture2D:
	if not _textures.has(name):
		var id := name.trim_prefix("scenery/")
		if name.begins_with("scenery/") and anim.has(id):
			# miniaturas e interface: o primeiro quadro da folha animada
			var a := AtlasTexture.new()
			a.atlas = load("res://assets/anim/scenery/%s.png" % id)
			a.region = Rect2(0, 0, anim[id].w, anim[id].h)
			_textures[name] = a
		else:
			_textures[name] = load("res://assets/%s.png" % name)
	return _textures[name]

func _sheet_tex(id: String) -> Texture2D:
	var key := "anim/" + id
	if not _textures.has(key):
		_textures[key] = load("res://assets/anim/scenery/%s.png" % id)
	return _textures[key]

## Aplica um sprite de cenário com a base alinhada à origem do nó. Se houver folha animada, ela entra
## no lugar e o sprite passa a seguir o relógio comum.
func dress(s: Sprite2D, id: String) -> void:
	s.centered = false
	if anim.has(id):
		s.texture = _sheet_tex(id)
		s.hframes = 6
		s.vframes = 4
		s.offset = -Vector2(anim[id].x, anim[id].y)
		s.set_meta("ph", -1)
		s.remove_meta("play")
		_animated[s.get_instance_id()] = s
	else:
		_animated.erase(s.get_instance_id())
		s.hframes = 1
		s.vframes = 1
		s.frame = 0
		s.texture = tex("scenery/" + id)
		s.offset = -Vector2(scenery[id].x, scenery[id].y)

## A camada de luz (janelas, fogo) com os mesmos quadros do sprite.
func dress_lit(s: Sprite2D, id: String) -> void:
	if anim.has(id) and anim[id].get("lit", false):
		s.centered = false
		s.texture = _sheet_tex(id + "_lit")
		s.hframes = 6
		s.vframes = 4
		s.offset = -Vector2(anim[id].x, anim[id].y)
		s.set_meta("ph", -1)
		s.remove_meta("play")
		_animated[s.get_instance_id()] = s
	else:
		_animated.erase(s.get_instance_id())
		s.hframes = 1
		s.vframes = 1
		s.frame = 0
		s.centered = false
		s.texture = tex("scenery/%s_lit" % id)
		s.offset = -Vector2(scenery[id].x, scenery[id].y)

## Toca uma folha uma vez (o disparo da torre) a partir de um quadro, e volta para a folha parada.
func play_once(s: Sprite2D, id: String, back: String, fps: float, from := 0) -> void:
	if not anim.has(id):
		return
	dress(s, id)
	s.set_meta("play", [_clock - from / fps, fps, back])
	s.frame = from

func _process(delta: float) -> void:
	_clock += delta
	var f := int(_clock * ANIM_FPS)
	var vp := get_viewport()
	var view := vp.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	view = view.grow(160.0)
	var fast := f != _last_frame
	_last_frame = f
	for key in _animated.keys():
		var o: Variant = _animated[key]
		if not is_instance_valid(o):
			_animated.erase(key)
			continue
		var s: Sprite2D = o
		if s.has_meta("play"):
			var play: Array = s.get_meta("play")
			# disparo: 24 quadros por segundo, depois volta à folha parada
			var k := int((_clock - play[0]) * play[1])
			if k >= 24:
				dress(s, play[2])
			else:
				s.frame = k
			continue
		if not fast or not s.visible or not view.has_point(s.global_position):
			continue
		var ph: int = s.get_meta("ph", -1)
		if ph < 0:
			var p := s.global_position
			ph = int(absf(p.x * 0.37 + p.y * 1.13)) % 24
			s.set_meta("ph", ph)
		s.frame = (f + ph) % 24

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

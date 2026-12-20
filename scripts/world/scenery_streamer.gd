## Cria sprites de recursos e penhascos apenas nos blocos visíveis do mapa (com pool).
class_name SceneryStreamer
extends RefCounted

const CHUNK := 16
var world: World
var by_chunk: Dictionary = {}
var live: Dictionary = {}
var sprites: Dictionary = {}
var pool: Array[Sprite2D] = []

func setup(w: World) -> void:
	world = w
	for c in world.map.cliffs:
		_list(c).append(c)
	for c in world.nodes:
		_list(c).append(c)

func _list(c: Vector2i) -> Array:
	var k := Vector2i(c.x / CHUNK, c.y / CHUNK)
	if not by_chunk.has(k):
		by_chunk[k] = []
	return by_chunk[k]

func _make(c: Vector2i) -> void:
	var id: String
	if world.map.cliffs.has(c):
		var d: Array = world.map.cliffs[c]
		id = "cliff_%s_%d" % [d[1], d[0]]
	else:
		id = MapGenerator.node_sprite(world.nodes[c], world.map.tile(c), c)
	var s: Sprite2D
	if pool.is_empty():
		s = Sprite2D.new()
		world.entities.add_child(s)
	else:
		s = pool.pop_back()
		s.visible = true
	Db.dress(s, id)
	s.rotation = 0.0
	s.position = Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5))
	sprites[c] = s

func _drop(c: Vector2i) -> void:
	if sprites.has(c):
		sprites[c].visible = false
		pool.append(sprites[c])
		sprites.erase(c)

func update(view: Rect2) -> void:
	var want := {}
	for k in by_chunk:
		var mid := Iso.to_screen(Vector2(k) * CHUNK + Vector2.ONE * CHUNK / 2.0)
		if Rect2(mid - Vector2(CHUNK * 24, CHUNK * 12 + 20), Vector2(CHUNK * 48, CHUNK * 24 + 130)).intersects(view):
			want[k] = true
	for k in live.keys():
		if not want.has(k):
			for c in by_chunk[k]:
				_drop(c)
			live.erase(k)
	for k in want:
		if not live.has(k):
			live[k] = true
			for c in by_chunk[k]:
				_make(c)

func removed(c: Vector2i) -> void:
	_list(c).erase(c)
	_drop(c)

func added(c: Vector2i) -> void:
	_list(c).append(c)
	if live.has(Vector2i(c.x / CHUNK, c.y / CHUNK)):
		_make(c)

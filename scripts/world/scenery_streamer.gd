## Cria sprites de recursos e o relevo das montanhas apenas nos blocos visíveis do mapa (com pool).
class_name SceneryStreamer
extends RefCounted

const CHUNK := 16
## Subdivisões da malha de cada célula de montanha (lado).
const MESH_N := 8
const KIND := {"grass": 0.0, "snow": 1.0, "sand": 2.0, "rock": 3.0}
var world: World
var by_chunk: Dictionary = {}
var live: Dictionary = {}
var sprites: Dictionary = {}
var pool: Array[Sprite2D] = []
var hills: Array[MeshInstance2D] = []
var hill_mat: ShaderMaterial
static var hill_mesh: ArrayMesh

func setup(w: World) -> void:
	world = w
	for c in world.map.cliffs:
		_list(c).append(c)
	for c in world.nodes:
		_list(c).append(c)
	hill_mat = mountain_material(world.map)

## Campo de altura das montanhas (uma textura 256x256: altura base e bioma por célula).
static func mountain_material(map: MapGenerator) -> ShaderMaterial:
	var n := MapGenerator.SIZE
	var depth := {}
	var queue: Array[Vector2i] = []
	for c: Vector2i in map.cliffs:
		for y in range(-1, 2):
			for x in range(-1, 2):
				if not depth.has(c) and not map.cliffs.has(c + Vector2i(x, y)):
					depth[c] = 1
					queue.append(c)
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		for y in range(-1, 2):
			for x in range(-1, 2):
				var o := c + Vector2i(x, y)
				if map.cliffs.has(o) and not depth.has(o):
					depth[o] = depth[c] + 1
					queue.append(o)
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.09
	var data := PackedFloat32Array()
	data.resize(n * n * 2)
	for k in n * n:
		data[k * 2] = -30.0
	for c: Vector2i in map.cliffs:
		var d: int = depth.get(c, 3)
		var v: Array = map.cliffs[c]
		var h := 44.0 + 30.0 * minf(d - 1, 3) + (10.0 if v[0] == 2 else 0.0)
		h *= 0.85 + 0.35 * (noise.get_noise_2d(c.x, c.y) * 0.5 + 0.5)
		data[(c.y * n + c.x) * 2] = h
		data[(c.y * n + c.x) * 2 + 1] = 4.0 if map.tile(c) == MapGenerator.T.ASH else KIND.get(v[1], Biomes.mountain_kind(v[1]) if Biomes.mountain_kind(v[1]) >= 0.0 else 3.0)
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGF, data.to_byte_array())
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/world/mountains.gdshader")
	m.set_shader_parameter("cells", ImageTexture.create_from_image(img))
	m.set_shader_parameter("map_size", float(n))
	return m

## Malha de uma célula em coordenadas locais (origem no centro da célula), triângulos de trás para a frente.
static func cell_mesh() -> ArrayMesh:
	if hill_mesh:
		return hill_mesh
	var verts := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in MESH_N + 1:
		for i in MESH_N + 1:
			verts.append(Iso.to_screen(Vector2(float(i) / MESH_N, float(j) / MESH_N) - Vector2(0.5, 0.5)))
	for s in 2 * MESH_N - 1:
		for j in MESH_N:
			var i := s - j
			if i < 0 or i >= MESH_N:
				continue
			var a := j * (MESH_N + 1) + i
			idx.append_array([a, a + 1, a + MESH_N + 1, a + 1, a + MESH_N + 2, a + MESH_N + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	hill_mesh = ArrayMesh.new()
	hill_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	hill_mesh.custom_aabb = AABB(Vector3(-26, -230, -1), Vector3(52, 256, 2))
	return hill_mesh

func _list(c: Vector2i) -> Array:
	var k := Vector2i(c.x / CHUNK, c.y / CHUNK)
	if not by_chunk.has(k):
		by_chunk[k] = []
	return by_chunk[k]

func _make(c: Vector2i) -> void:
	if world.map.cliffs.has(c):
		var h: MeshInstance2D
		if hills.is_empty():
			h = MeshInstance2D.new()
			h.mesh = cell_mesh()
			h.material = hill_mat
			world.entities.add_child(h)
		else:
			h = hills.pop_back()
			h.visible = true
		h.position = Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5))
		sprites[c] = h
		return
	var id := MapGenerator.node_sprite(world.nodes[c], world.map.tile(c), c)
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
		var s: Node2D = sprites[c]
		s.visible = false
		if s is MeshInstance2D:
			hills.append(s)
		else:
			pool.append(s)
		sprites.erase(c)

func update(view: Rect2) -> void:
	var want := {}
	for k in by_chunk:
		var mid := Iso.to_screen(Vector2(k) * CHUNK + Vector2.ONE * CHUNK / 2.0)
		if Rect2(mid - Vector2(CHUNK * 24, CHUNK * 12 + 20), Vector2(CHUNK * 48, CHUNK * 24 + 200)).intersects(view):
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

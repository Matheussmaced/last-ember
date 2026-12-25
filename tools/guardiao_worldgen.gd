## Desenha as ilhas dos mundos 2 a 5 do mapa de mundo do Guardião com o próprio chão do jogo
## (ground.gdshader, biomas misturados de forma orgânica, barrancos na costa) e os enfeites de cenário.
## Grava assets/guardiao/world_N.png (636x439, como a ilha do mundo 1) e world_N.json com os pontos de cada
## região, onde o explorador descansa e a trilha entre elas (em pixels da imagem).
## Uso (com janela): godot --path . res://tools/guardiao_worldgen.tscn [-- 2 3 4 5]
extends Node

const T := MapGenerator.T
const OUT := Vector2i(636, 439) ## tamanho final da imagem
const K := 2 ## a cena é desenhada no dobro e reduzida
const G := 70 ## lado da grade isométrica (cobre a imagem inteira)

## Por mundo: ilha (centro, raios em pixels da imagem final) e cada região (ponto, chão, enfeites).
const LAYOUT := {
	2: {"seed": 21, "center": Vector2(318, 226), "radius": Vector2(282, 182), "nodes": [
		["bosque", Vector2(140, 286), T.FOREST, ["oak_0", "oak_1", "oak_2", "pine_0", "pine_1"], 0.3, "campfire"],
		["brejo", Vector2(236, 160), T.MARSH, ["dark_0", "dark_1", "dead_1", "mushroom"], 0.2, "tent"],
		["teia", Vector2(404, 128), T.FOREST, ["dark_0", "dark_1", "dead_0", "pine_1"], 0.3, "totem"],
		["cachoeira", Vector2(486, 288), T.GRASS, ["oak_1", "oak_2", "shrub", "flowers"], 0.18, "well"]]},
	3: {"seed": 33, "center": Vector2(318, 222), "radius": Vector2(286, 180), "nodes": [
		["mina", Vector2(132, 272), T.ROCK, ["rock_1", "rubble_1", "pine_0", "rubble_2"], 0.16, "cart"],
		["garganta", Vector2(256, 140), T.ROCK, ["pine_0", "pine_1", "rock_0", "snowpine_0"], 0.22, "banner"],
		["geleira", Vector2(436, 100), T.SNOW, ["snowpine_0", "snowpine_1", "snowrock"], 0.3, "snowrock"],
		["fortaleza", Vector2(476, 292), T.ROCK, ["ruin", "pillar", "rubble_3", "dead_0"], 0.14, "ruin"]]},
	4: {"seed": 47, "center": Vector2(318, 224), "radius": Vector2(284, 180), "nodes": [
		["cemiterio", Vector2(140, 168), T.MARSH, ["dead_0", "dead_1", "statue", "pillar"], 0.22, "statue"],
		["cinzas", Vector2(222, 306), T.ASH, ["dead_0", "dead_1", "rock_1", "bones"], 0.14, "campfire"],
		["lava", Vector2(416, 256), T.ASH, ["dead_1", "rubble_4", "rock_1"], 0.12, "pillar"],
		["catedral", Vector2(496, 150), T.ROCK, ["pillar", "ruin", "statue", "dead_0"], 0.16, "temple_0"]]},
	5: {"seed": 59, "center": Vector2(318, 224), "radius": Vector2(288, 182), "nodes": [
		["cristais", Vector2(106, 248), T.FOREST, ["crystal", "pine_1", "oak_1", "crystal"], 0.3, "crystal"],
		["espelho", Vector2(214, 124), T.SNOW, ["snowpine_0", "snowpine_1", "snowrock"], 0.24, "snowrock"],
		["vidro", Vector2(320, 296), T.SAND, ["palm", "cactus", "sandrock"], 0.14, "tent"],
		["portoes", Vector2(436, 176), T.ASH, ["dead_0", "dead_1", "rock_1"], 0.16, "gate_2"],
		["trono", Vector2(526, 292), T.ASH, ["dead_1", "pillar", "rubble_4", "bones"], 0.12, "statue"]]},
}

var view: SubViewport
var root: Node2D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var worlds: Array = Array(args).map(func(a): return int(a)) if not args.is_empty() else [2, 3, 4, 5]
	for w in worlds:
		await _make(int(w))
	get_tree().quit()

## Ponto da imagem final -> ponto da cena (que é desenhada em K vezes, com a grade centrada).
func _scene(p: Vector2) -> Vector2:
	return (p - Vector2(OUT) / 2.0) * K + Iso.to_screen(Vector2(G, G) / 2.0)

func _img(s: Vector2) -> Vector2:
	return (s - Iso.to_screen(Vector2(G, G) / 2.0)) / K + Vector2(OUT) / 2.0

func _make(w: int) -> void:
	var lay: Dictionary = LAYOUT[w]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(lay.seed)
	var noise := FastNoiseLite.new()
	noise.seed = int(lay.seed)
	noise.frequency = 0.012
	var nodes: Array = lay.nodes
	# trilhas entre regiões vizinhas: curvas suaves (em pixels da imagem)
	var links: Array = []
	for i in nodes.size() - 1:
		var a: Vector2 = nodes[i][1]
		var b: Vector2 = nodes[i + 1][1]
		var side := (b - a).orthogonal().normalized() * (22.0 if i % 2 == 0 else -22.0)
		var pts: Array = []
		for k in 9:
			var u := k / 8.0
			pts.append(a.lerp(b, u) + side * sin(u * PI) + Vector2(noise.get_noise_2d(u * 90.0, i * 40.0), noise.get_noise_2d(i * 40.0, u * 90.0)) * 10.0 * sin(u * PI))
		links.append(pts)
	# chão: água fora da ilha, bioma da região mais próxima (com ruído na fronteira), trilha de terra
	var tiles := PackedByteArray()
	tiles.resize(G * G)
	var center: Vector2 = lay.center
	var rad: Vector2 = lay.radius
	for y in G:
		for x in G:
			var p := _img(Iso.to_screen(Vector2(x, y) + Vector2(0.5, 0.5)))
			var q := (p - center) / rad
			var ang := atan2(q.y, q.x)
			var edge := 1.0 + noise.get_noise_2d(cos(ang) * 60.0, sin(ang) * 60.0) * 0.32 + noise.get_noise_2d(p.x * 3.0, p.y * 3.0) * 0.05
			var t: int = T.WATER
			if q.length() < edge:
				var warp := Vector2(noise.get_noise_2d(p.x, p.y + 300.0), noise.get_noise_2d(p.x + 300.0, p.y)) * 46.0
				var best := INF
				for n in nodes:
					var d: float = (p + warp).distance_to(n[1])
					if d < best:
						best = d
						t = n[2]
			tiles[y * G + x] = t
	# lagos pequenos e a trilha
	for k in 3:
		var lake := center + Vector2(rng.randf_range(-0.6, 0.6) * rad.x, rng.randf_range(-0.5, 0.5) * rad.y)
		for y in G:
			for x in G:
				var p := _img(Iso.to_screen(Vector2(x, y) + Vector2(0.5, 0.5)))
				if p.distance_to(lake) < 13.0 and _far_from_nodes(p, nodes, 40.0) and _far_from_links(p, links, 20.0):
					tiles[y * G + x] = T.WATER
	for y in G:
		for x in G:
			var p := _img(Iso.to_screen(Vector2(x, y) + Vector2(0.5, 0.5)))
			if tiles[y * G + x] != T.WATER and not _far_from_links(p, links, 8.5):
				tiles[y * G + x] = T.PATH
	# cena
	view = SubViewport.new()
	view.size = OUT * K
	view.transparent_bg = false
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	root = Node2D.new()
	view.add_child(root)
	var back := ColorRect.new()
	back.color = Color("1f4f86")
	back.size = Vector2(OUT * K) * 3.0
	back.position = Iso.to_screen(Vector2(G, G) / 2.0) - Vector2(OUT * K) * 1.5
	root.add_child(back)
	var ground := Polygon2D.new()
	ground.material = ShaderMaterial.new()
	ground.material.shader = load("res://scripts/world/ground.gdshader")
	ground.material.set_shader_parameter("map_size", float(G))
	ground.material.set_shader_parameter("atlas", Db.tex("ground"))
	ground.material.set_shader_parameter("map_tex", ImageTexture.create_from_image(Image.create_from_data(G, G, false, Image.FORMAT_L8, tiles)))
	ground.polygon = PackedVector2Array([Iso.to_screen(Vector2(0, 0)), Iso.to_screen(Vector2(G, 0)), Iso.to_screen(Vector2(G, G)), Iso.to_screen(Vector2(0, G))])
	root.add_child(ground)
	var ents := Node2D.new()
	ents.y_sort_enabled = true
	root.add_child(ents)
	var cam := Camera2D.new()
	cam.position = Iso.to_screen(Vector2(G, G) / 2.0)
	root.add_child(cam)
	cam.make_current()
	# enfeites: cada região com os seus, longe das trilhas e dos selos
	for y in G:
		for x in G:
			var c := Vector2(x, y) + Vector2(0.5, 0.5)
			var t: int = tiles[y * G + x]
			if t == T.WATER or t == T.PATH:
				continue
			var p := _img(Iso.to_screen(c))
			if p.x < 6 or p.y < 22 or p.x > OUT.x - 6 or p.y > OUT.y - 4:
				continue
			if not _far_from_nodes(p, nodes, 34.0) or not _far_from_links(p, links, 11.0):
				continue
			# não cobre a beira do barranco
			if tiles[mini(G - 1, y + 1) * G + x] == T.WATER or tiles[y * G + mini(G - 1, x + 1)] == T.WATER:
				continue
			var reg: Array = _nearest(p, nodes)
			if rng.randf() < float(reg[4]):
				var props: Array = reg[3]
				var id: String = props[rng.randi() % props.size()]
				var s := Sprite2D.new()
				Db.dress(s, id)
				s.position = Iso.to_screen(c + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))).round()
				if id == "crystal":
					s.scale = Vector2.ONE * rng.randf_range(0.45, 0.7)
				ents.add_child(s)
	# marco de cada região, ao lado do selo
	for n in nodes:
		var s := Sprite2D.new()
		Db.dress(s, n[5])
		s.position = _scene(n[1] + Vector2(24, -4)).round()
		ents.add_child(s)
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := _deep_sea(view.get_texture().get_image(), tiles, cam.position - Vector2(OUT * K) / 2.0)
	img.resize(OUT.x, OUT.y, Image.INTERPOLATE_CUBIC)
	img.save_png(ProjectSettings.globalize_path("res://assets/guardiao/world_%d.png" % w))
	var data := {"nodes": [], "rest": [], "links": []}
	for n in nodes:
		data.nodes.append([n[1].x, n[1].y])
		data.rest.append([n[1].x - 26.0, n[1].y - 6.0])
	for i in links.size():
		var l: Array = [data.rest[i]]
		for p in links[i]:
			l.append([snappedf(p.x, 0.5), snappedf(p.y, 0.5)])
		l.append(data.rest[i + 1])
		data.links.append(l)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://assets/guardiao/world_%d.json" % w), FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	print("mundo %d salvo" % w)
	view.queue_free()

func _nearest(p: Vector2, nodes: Array) -> Array:
	var best: Array = nodes[0]
	for n in nodes:
		if p.distance_to(n[1]) < p.distance_to(best[1]):
			best = n
	return best

func _far_from_nodes(p: Vector2, nodes: Array, r: float) -> bool:
	for n in nodes:
		if p.distance_to(n[1]) < r:
			return false
	return true

func _far_from_links(p: Vector2, links: Array, r: float) -> bool:
	for l in links:
		for k in range(1, l.size()):
			var a: Vector2 = l[k - 1]
			var b: Vector2 = l[k]
			var ab := b - a
			var u := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
			if p.distance_to(a + ab * u) < r:
				return false
	return true

## Mar aberto mais escuro e liso, como na ilha desenhada: a água perto da costa fica clara (com o barranco
## do próprio chão) e escurece conforme se afasta da terra.
func _deep_sea(img: Image, tiles: PackedByteArray, origin: Vector2) -> Image:
	var dist := PackedFloat32Array()
	dist.resize(G * G)
	for i in G * G:
		dist[i] = 0.0 if tiles[i] != T.WATER else 99.0
	for pass_i in 6: # distância aproximada até a terra, em células
		for y in G:
			for x in G:
				var i := y * G + x
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < G and q.y < G:
						dist[i] = minf(dist[i], dist[q.y * G + q.x] + 1.0)
	var navy := Color("17375f")
	for py in img.get_height():
		for px in img.get_width():
			var g := Iso.to_grid(origin + Vector2(px, py))
			var c := Vector2i(floori(g.x), floori(g.y))
			if c.x < 0 or c.y < 0 or c.x >= G or c.y >= G:
				continue
			var dd := dist[c.y * G + c.x]
			if dd < 1.5:
				continue
			var k := clampf((dd - 1.5) / 3.0, 0.0, 1.0)
			var col := img.get_pixel(px, py)
			img.set_pixel(px, py, col.lerp(navy, 0.45 + 0.4 * k))
	return img

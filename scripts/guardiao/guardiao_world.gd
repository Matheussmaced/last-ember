## Mapa de mundo do Guardião: uma ilha por mundo (5 mundos, 20 regiões), com os selos, placas, estrelas e o
## explorador desenhados por cima. O mundo 1 é a ilha desenhada à mão (assets/guardiao/world_map.png); os
## outros vêm de tools/guardiao_worldgen.gd (world_N.png + world_N.json com os pontos). As setas do topo
## (ou Q/E, PgUp/PgDn) trocam de mundo; clicar numa região a inspeciona; o explorador anda pela trilha
## até as regiões abertas (também com as setas do teclado). Pontos em pixels da imagem (636x439).
class_name GuardiaoWorld
extends Control

signal picked(i: int)

const ART := Vector2(636, 439)
const SIZE := Vector2(345, 238)
## Mundo 1 (ilha desenhada): selo, descanso do explorador e trilha de uma região para a seguinte.
const NODES := [Vector2(191, 338), Vector2(383, 198), Vector2(551, 316)]
const REST := [Vector2(126, 304), Vector2(352, 190), Vector2(520, 300)]
const LINKS := [[Vector2(126, 304), Vector2(160, 296), Vector2(196, 268), Vector2(222, 240), Vector2(232, 196), Vector2(262, 160), Vector2(300, 140), Vector2(345, 150), Vector2(352, 190)],
	[Vector2(352, 190), Vector2(400, 172), Vector2(432, 190), Vector2(440, 236), Vector2(462, 280), Vector2(500, 300), Vector2(520, 300)]]
## largura mínima de cada placa do mundo 1 (cobre a placa que vinha na imagem)
const PLATE_MIN := [66.0, 62.0, 46.0]

static var at := 0 ## região (índice global) onde o explorador está
static var looking := 0 ## região inspecionada (índice global)
static var page := -1 ## mundo mostrado (-1 = o da região inspecionada)
var walker := Vector2.ZERO ## em pixels da imagem
var walking: Array = []
var t := 0.0
var hero: Texture2D
var arts := {}
var spots := {} ## mundo -> {nodes, rest, links} em Vector2

func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var n := GuardiaoData.MAPS.size()
	at = clampi(at, 0, n - 1)
	looking = clampi(looking, 0, n - 1)
	if page < 0 or page >= GuardiaoMaps.WORLDS.size():
		page = GuardiaoMaps.world_of(GuardiaoData.MAPS[looking].id)
	if GuardiaoMaps.world_of(GuardiaoData.MAPS[at].id) != page:
		at = _first(page)
	var last := Game.saver.peek(Game.saver.slot)
	hero = ExplorerArt.full(HeroClass.clean(last.get("look", {})) if not last.is_empty() else HeroClass.clean(HeroClass.defaults()), 1)
	_load_world(page)
	walker = _rest(at)

## Imagem e pontos de um mundo (carrega uma vez).
func _load_world(w: int) -> void:
	if spots.has(w):
		return
	var def: Dictionary = GuardiaoMaps.WORLDS[w]
	arts[w] = load(def.art) if ResourceLoader.exists(def.art) else null
	if w == 0:
		spots[w] = {"nodes": NODES, "rest": REST, "links": LINKS}
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(def.art).replace(".png", ".json")))
	var out := {"nodes": [], "rest": [], "links": []}
	if d is Dictionary:
		for p in d.nodes: out.nodes.append(Vector2(p[0], p[1]))
		for p in d.rest: out.rest.append(Vector2(p[0], p[1]))
		for l in d.links: out.links.append(l.map(func(p): return Vector2(p[0], p[1])))
	spots[w] = out

## Índices globais das regiões do mundo.
func _maps_of(w: int) -> Array:
	return GuardiaoMaps.WORLDS[w].maps.map(func(id): return GuardiaoMaps.index(id))

func _first(w: int) -> int:
	return GuardiaoMaps.index(GuardiaoMaps.WORLDS[w].maps[0])

## Posição (no mundo dele) de uma região.
func _local(i: int) -> int:
	return GuardiaoMaps.WORLDS[GuardiaoMaps.world_of(GuardiaoData.MAPS[i].id)].maps.find(GuardiaoData.MAPS[i].id)

func _rest(i: int) -> Vector2:
	var w := GuardiaoMaps.world_of(GuardiaoData.MAPS[i].id)
	_load_world(w)
	var r: Array = spots[w].rest
	return r[_local(i)] if _local(i) < r.size() else ART / 2.0

func open(i: int) -> bool:
	if OS.has_feature("demo") and i > 0:
		return false
	return GuardiaoData.unlocked(GuardiaoData.MAPS[i].id)

func world_open(w: int) -> bool:
	return open(_first(w))

func go(i: int) -> void:
	looking = i
	picked.emit(i)
	var w := GuardiaoMaps.world_of(GuardiaoData.MAPS[i].id)
	if w != page:
		show_world(w, false)
	if i == at or not open(i) or not walking.is_empty():
		return
	var links: Array = spots[page].links
	var path: Array = []
	var a := _local(at)
	var b := _local(i)
	var step := 1 if b > a else -1
	var k := a
	while k != b:
		var l: Array = (links[k if step > 0 else k - 1] as Array).duplicate()
		if step < 0:
			l.reverse()
		path.append_array(l.slice(1))
		k += step
	walking = path
	at = i

## Mostra outro mundo; com pick, inspeciona a última região aberta dele (ou a primeira).
func show_world(w: int, pick := true) -> void:
	page = clampi(w, 0, GuardiaoMaps.WORLDS.size() - 1)
	_load_world(page)
	walking = []
	var list := _maps_of(page)
	var best: int = list[0]
	for i in list:
		if open(i):
			best = i
	at = best
	walker = _rest(at)
	Sound.play("click")
	if pick:
		looking = best
		picked.emit(best)
	queue_redraw()

func _k() -> float:
	return SIZE.x / ART.x

## ponto da imagem -> ponto na tela do controle
func _s(p: Vector2) -> Vector2:
	return (_o() + p * _k()).floor()

func _o() -> Vector2:
	return ((size - SIZE) / 2.0).floor()

## Setas de troca de mundo, no topo.
func _arrow_rect(dir: int) -> Rect2:
	var o := _o()
	return Rect2(o + Vector2(4 if dir < 0 else SIZE.x - 22, 4), Vector2(18, 15))

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for dir in [-1, 1]:
			var w: int = page + dir
			if _arrow_rect(dir).has_point(ev.position) and w >= 0 and w < GuardiaoMaps.WORLDS.size():
				show_world(w)
				accept_event()
				return
		var nodes: Array = spots[page].nodes
		var list := _maps_of(page)
		for k in mini(nodes.size(), list.size()):
			if Rect2(_s(nodes[k]) - Vector2(36, 14), Vector2(72, 40)).has_point(ev.position):
				Sound.play("click")
				go(list[k])
				accept_event()

func _unhandled_key_input(ev: InputEvent) -> void:
	if not (ev.pressed and not ev.echo and is_visible_in_tree()):
		return
	var n := GuardiaoData.MAPS.size()
	if ev.keycode in [KEY_RIGHT, KEY_D] and looking + 1 < n:
		go(looking + 1)
	elif ev.keycode in [KEY_LEFT, KEY_A] and looking > 0:
		go(looking - 1)
	elif ev.keycode in [KEY_E, KEY_PAGEDOWN] and page + 1 < GuardiaoMaps.WORLDS.size():
		show_world(page + 1)
	elif ev.keycode in [KEY_Q, KEY_PAGEUP] and page > 0:
		show_world(page - 1)

func _process(delta: float) -> void:
	t += delta
	if not walking.is_empty():
		var to: Vector2 = walking[0]
		walker = walker.move_toward(to, delta * 150.0)
		if walker.distance_to(to) < 0.5:
			walking.pop_front()
	queue_redraw()

func _plate(center: Vector2, text: String, col: Color, border: Color, min_w := 0.0, h := 12.0) -> void:
	var font := get_theme_default_font()
	var w := maxf(min_w, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10.0)
	var r := Rect2((center - Vector2(w, h) / 2.0).floor(), Vector2(w, h))
	draw_rect(r.grow(1.0), Color("0e0a12"))
	draw_rect(r, Color("1c1622"))
	draw_rect(r, border, false, 1.0)
	draw_string(font, Vector2(r.position.x, r.position.y + h / 2.0 + 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, 8, col)

func _draw() -> void:
	var o := _o()
	var font := get_theme_default_font()
	var wopen := world_open(page)
	var art: Texture2D = arts.get(page)
	if art:
		draw_texture_rect(art, Rect2(o, SIZE), false, Color.WHITE if wopen else Color(0.45, 0.42, 0.5))
	else:
		draw_rect(Rect2(o, SIZE), Color("1f4f86"))
	var sp: Dictionary = spots[page]
	var nodes: Array = sp.nodes
	var links: Array = sp.links
	var list := _maps_of(page)
	# trilha: nos mundos novos, pedrinhas claras quando aberta; trancada, pedrinhas apagadas
	for i in links.size():
		var lit := open(list[mini(i + 1, list.size() - 1)])
		if lit and page == 0:
			continue # a ilha desenhada já tem a estrada
		var l: Array = links[i]
		for k in range(1, l.size()):
			var a: Vector2 = l[k - 1]
			var b: Vector2 = l[k]
			var n := maxi(1, int(a.distance_to(b) / 12.0))
			for s in n:
				var col := Color(0.96, 0.86, 0.62, 0.9) if lit else Color(0.1, 0.08, 0.12, 0.45)
				draw_rect(Rect2(_s(a.lerp(b, (s + 0.5) / n)) - Vector2(1, 1), Vector2(3, 3)), col)
	for k in mini(nodes.size(), list.size()):
		var i: int = list[k]
		var p := _s(nodes[k])
		var m: Dictionary = GuardiaoData.MAPS[i]
		var ok := open(i)
		var best := 0
		for d in GuardiaoData.DIFFS.size():
			best = maxi(best, GuardiaoData.stars(m.id, d))
		var face := Color("e8a030") if (ok and best > 0) else (Color("e05a4a") if ok else Color("3a3640"))
		if i == looking:
			var pulse := 0.6 + 0.4 * sin(t * 4.0)
			draw_rect(Rect2(p - Vector2(38, 12), Vector2(76, 36)), Color(0.94, 0.75, 0.38, pulse), false, 1.0)
		var badge := Rect2(p - Vector2(8, 8), Vector2(16, 16))
		draw_rect(badge.grow(1.0), Color("0e0a12"))
		draw_rect(badge, face)
		draw_rect(Rect2(badge.position, Vector2(16, 2)), face.lightened(0.3))
		draw_rect(Rect2(badge.position + Vector2(0, 14), Vector2(16, 2)), face.darkened(0.3))
		if ok:
			draw_string(font, badge.position + Vector2(0, 12), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 16, 8, Color("2a1408"))
		else:
			draw_rect(Rect2(p + Vector2(-3, -1), Vector2(6, 5)), Color("d8d8e0"))
			draw_arc(p + Vector2(0, -1), 2.5, PI, TAU, 8, Color("d8d8e0"), 1.0)
		var label: String = String(m.name).to_upper() if ok else ("VERSÃO COMPLETA" if OS.has_feature("demo") and i > 0 else "TRANCADA")
		_plate(p + Vector2(0, 17), label, Color("f4e8d0") if ok else Color(0.75, 0.73, 0.78), Color("e8a030") if ok else Color(0.4, 0.38, 0.44), PLATE_MIN[k] if page == 0 else 0.0)
		for s in 3:
			draw_rect(Rect2(p + Vector2(-8 + s * 6, -13), Vector2(4, 3)), Color("ffd860") if s < best else Color(0, 0, 0, 0.4))
	if GuardiaoMaps.world_of(GuardiaoData.MAPS[at].id) == page and wopen:
		var bob := absf(sin(t * 12.0)) * 2.0 if not walking.is_empty() else 0.0
		var hs := hero.get_size() * 0.62
		var foot := _s(walker)
		draw_texture_rect(hero, Rect2((foot - Vector2(hs.x / 2.0, hs.y + bob)).floor(), hs), false)
	# topo: setas e nome do mundo, com as chamas (estrelas) somadas
	var def: Dictionary = GuardiaoMaps.WORLDS[page]
	var got := 0
	for i in list:
		for d in GuardiaoData.DIFFS.size():
			got += GuardiaoData.stars(GuardiaoData.MAPS[i].id, d)
	var title := "MUNDO %d/%d · %s" % [page + 1, GuardiaoMaps.WORLDS.size(), String(def.name).to_upper()]
	_plate(o + Vector2(SIZE.x / 2.0, 11), title, Color("f4e8d0") if wopen else Color(0.75, 0.73, 0.78), Color("e8a030") if wopen else Color(0.4, 0.38, 0.44), 180.0, 15.0)
	var sub := ("%s · %d/%d chamas" % [def.sub, got, list.size() * 9]) if wopen else "TRANCADO: vença o mundo anterior"
	_plate(o + Vector2(SIZE.x / 2.0, 26), sub, Color(0.85, 0.83, 0.88) if wopen else Color("e05a4a"), Color(0.4, 0.38, 0.44), 150.0, 11.0)
	for dir in [-1, 1]:
		var w: int = page + dir
		if w < 0 or w >= GuardiaoMaps.WORLDS.size():
			continue
		var r := _arrow_rect(dir)
		var hot := r.has_point(get_local_mouse_position())
		draw_rect(r.grow(1.0), Color("0e0a12"))
		draw_rect(r, Color("3a2a1c") if hot else Color("1c1622"))
		draw_rect(r, Color("e8a030") if world_open(w) else Color(0.4, 0.38, 0.44), false, 1.0)
		var c := r.get_center()
		var tri := PackedVector2Array([c + Vector2(4 * dir, 0), c + Vector2(-3 * dir, -4), c + Vector2(-3 * dir, 4)])
		draw_colored_polygon(tri, Color("f4e8d0") if world_open(w) else Color(0.6, 0.58, 0.64))
	# bolinhas dos mundos, embaixo
	var n := GuardiaoMaps.WORLDS.size()
	for w in n:
		var c := o + Vector2(SIZE.x / 2.0 + (w - (n - 1) / 2.0) * 10.0, SIZE.y - 7)
		draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)).grow(1.0), Color("0e0a12"))
		draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), Color("ffd860") if w == page else (Color("e8a030") if world_open(w) else Color("3a3640")))

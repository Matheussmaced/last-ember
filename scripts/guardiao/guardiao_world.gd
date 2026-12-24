## Mapa de mundo do Guardião: a ilha desenhada (assets/guardiao/world_map.png, 636x439) com os selos, placas,
## estrelas e o explorador desenhados por cima. Clicar numa região a inspeciona; o explorador anda pela
## trilha até as regiões abertas (também com as setas). Pontos abaixo em pixels da imagem.
class_name GuardiaoWorld
extends Control

signal picked(i: int)

const ART := Vector2(636, 439)
const SIZE := Vector2(345, 238)
const NODES := [Vector2(191, 338), Vector2(383, 198), Vector2(551, 316)]
## onde o explorador descansa em cada região
const REST := [Vector2(126, 304), Vector2(352, 190), Vector2(520, 300)]
## trilha de uma região para a seguinte (segue a estrada de terra da imagem)
const LINKS := [[Vector2(126, 304), Vector2(160, 296), Vector2(196, 268), Vector2(222, 240), Vector2(232, 196), Vector2(262, 160), Vector2(300, 140), Vector2(345, 150), Vector2(352, 190)],
	[Vector2(352, 190), Vector2(400, 172), Vector2(432, 190), Vector2(440, 236), Vector2(462, 280), Vector2(500, 300), Vector2(520, 300)]]
## largura mínima de cada placa (cobre a placa que vinha na imagem)
const PLATE_MIN := [66.0, 62.0, 46.0]

static var at := 0
static var looking := 0
var walker := Vector2.ZERO ## em pixels da imagem
var walking: Array = []
var t := 0.0
var hero: Texture2D
var art: Texture2D

func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	at = clampi(at, 0, NODES.size() - 1)
	looking = clampi(looking, 0, NODES.size() - 1)
	walker = REST[at]
	art = load("res://assets/guardiao/world_map.png")
	var last := Game.saver.peek(Game.saver.slot)
	hero = ExplorerArt.full(HeroClass.clean(last.get("look", {})) if not last.is_empty() else HeroClass.clean(HeroClass.defaults()), 1)

func open(i: int) -> bool:
	if OS.has_feature("demo") and i > 0:
		return false
	return GuardiaoData.unlocked(GuardiaoData.MAPS[i].id)

func go(i: int) -> void:
	looking = i
	picked.emit(i)
	if i == at or not open(i) or not walking.is_empty():
		return
	var path: Array = []
	var step := 1 if i > at else -1
	var k := at
	while k != i:
		var l: Array = LINKS[k if step > 0 else k - 1].duplicate()
		if step < 0:
			l.reverse()
		path.append_array(l.slice(1))
		k += step
	walking = path
	at = i

func _k() -> float:
	return SIZE.x / ART.x

## ponto da imagem -> ponto na tela do controle
func _s(p: Vector2) -> Vector2:
	return (_o() + p * _k()).floor()

func _o() -> Vector2:
	return ((size - SIZE) / 2.0).floor()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for i in NODES.size():
			if Rect2(_s(NODES[i]) - Vector2(36, 14), Vector2(72, 40)).has_point(ev.position):
				Sound.play("click")
				go(i)
				accept_event()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and not ev.echo and is_visible_in_tree():
		if ev.keycode in [KEY_RIGHT, KEY_D] and looking + 1 < NODES.size():
			go(looking + 1)
		elif ev.keycode in [KEY_LEFT, KEY_A] and looking > 0:
			go(looking - 1)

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
	draw_texture_rect(art, Rect2(o, SIZE), false)
	var font := get_theme_default_font()
	# trilha ainda trancada: pedrinhas apagadas por cima da estrada
	for i in LINKS.size():
		if not open(i + 1):
			var l: Array = LINKS[i]
			for k in range(1, l.size()):
				var a: Vector2 = l[k - 1]
				var b: Vector2 = l[k]
				var n := maxi(1, int(a.distance_to(b) / 12.0))
				for s in n:
					draw_rect(Rect2(_s(a.lerp(b, (s + 0.5) / n)) - Vector2(1, 1), Vector2(3, 3)), Color(0.1, 0.08, 0.12, 0.45))
	for i in NODES.size():
		var p := _s(NODES[i])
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
		_plate(p + Vector2(0, 17), label, Color("f4e8d0") if ok else Color(0.75, 0.73, 0.78), Color("e8a030") if ok else Color(0.4, 0.38, 0.44), PLATE_MIN[i])
		for s in 3:
			draw_rect(Rect2(p + Vector2(-8 + s * 6, -13), Vector2(4, 3)), Color("ffd860") if s < best else Color(0, 0, 0, 0.4))
	var bob := absf(sin(t * 12.0)) * 2.0 if not walking.is_empty() else 0.0
	var hs := hero.get_size() * 0.62
	var foot := _s(walker)
	draw_texture_rect(hero, Rect2((foot - Vector2(hs.x / 2.0, hs.y + bob)).floor(), hs), false)
	var tip := "CLIQUE EM UMA REGIÃO PARA INSPECIONAR"
	var tw := maxf(156.0, font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10.0)
	_plate(o + Vector2(4 + tw / 2.0, 13), tip, Color(0.85, 0.83, 0.88), Color(0.4, 0.38, 0.44), 156.0, 19.0)

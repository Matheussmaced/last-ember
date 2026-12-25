## Ícone de um poder do Guardião: fundo na cor do poder, desenho em pixels feito por script, nível em
## pedrinhas, tecla no canto e a recarga como uma pizza escura com os segundos. Usado na partida e no arsenal.
class_name GuardiaoPowerIcon
extends Control

signal clicked

const INK := Color("1a1320")
const BG := {"fogo": ["3a1010", "9a3418"], "inverno": ["14304a", "4a90b8"], "raio": ["2a2410", "8a7a28"],
	"grito": ["3a2a08", "a07a18"], "milicia": ["1a2a18", "4a6a34"], "martelo": ["2a1a10", "6a4020"]}

var id := "fogo"
var lv := 1
var key := ""
var cd := 0.0
var cd_max := 1.0
var aiming := false
var chosen := false
var locked := false
var hover := false
var t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): hover = true)
	mouse_exited.connect(func(): hover = false)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()
		accept_event()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var s := size
	var r := Rect2(Vector2.ZERO, s)
	var cols: Array = BG.get(id, ["222222", "444444"])
	var top := Color(cols[0])
	var bottom := Color(cols[1])
	draw_rect(Rect2(1, 2, s.x, s.y), Color(0, 0, 0, 0.35))
	draw_rect(r, INK)
	var inner := r.grow(-2)
	for i in 5:
		var h := inner.size.y / 5.0
		draw_rect(Rect2(inner.position.x, inner.position.y + i * h, inner.size.x, ceilf(h)), top.lerp(bottom, i / 4.0))
	_glyph(inner)
	# nível: pedrinhas embaixo
	for k in lv:
		var p := Vector2(inner.position.x + 3 + k * 5, inner.end.y - 4)
		draw_rect(Rect2(p, Vector2(3, 3)), INK)
		draw_rect(Rect2(p + Vector2(0.5, 0.5), Vector2(2, 2)), Color("ffd04a"))
	var font := get_theme_default_font()
	if key != "":
		draw_rect(Rect2(s.x - 10, 1, 9, 10), INK)
		draw_string(font, Vector2(s.x - 10, 9), key, HORIZONTAL_ALIGNMENT_CENTER, 9, PixelFont.SIZE, Color("f2ead8"))
	if cd > 0.0:
		var c := s / 2.0
		var k2 := clampf(cd / maxf(0.01, cd_max), 0.0, 1.0)
		var pts := PackedVector2Array([c])
		var steps := 24
		for i in steps + 1:
			var a := -PI / 2.0 + TAU * k2 * i / steps
			pts.append(c + Vector2.from_angle(a) * s.length())
		# a pizza é recortada no quadrado do ícone
		var box := PackedVector2Array([Vector2(2, 2), Vector2(s.x - 2, 2), Vector2(s.x - 2, s.y - 2), Vector2(2, s.y - 2)])
		for poly in Geometry2D.intersect_polygons(pts, box):
			draw_colored_polygon(poly, Color(0.03, 0.02, 0.05, 0.68))
		draw_string(font, Vector2(0, c.y + 4), str(ceili(cd)), HORIZONTAL_ALIGNMENT_CENTER, s.x, PixelFont.SIZE, Color("f2ead8"))
	if locked:
		draw_rect(r, Color(0.05, 0.04, 0.08, 0.6))
		var lp := s / 2.0
		draw_rect(Rect2(lp + Vector2(-5, -1), Vector2(10, 8)), Color("c8a060"))
		draw_arc(lp + Vector2(0, -2), 3.5, PI, TAU, 8, Color("c8a060"), 2.0)
	var edge := Color("ffd04a") if (aiming or chosen) else (Color("f2ead8") if hover else Color(0, 0, 0, 0))
	if aiming:
		edge.a = 0.6 + 0.4 * sin(t * 8.0)
	if edge.a > 0.0:
		draw_rect(r.grow(-0.5), edge, false, 2.0)
	if cd <= 0.0 and not locked and key != "":
		# pronto: um brilho passa pelo ícone
		var x := fmod(t * 30.0, s.x * 3.0) - s.x
		if x > 0.0 and x < s.x - 4:
			draw_rect(Rect2(x, 2, 2, s.y - 4), Color(1, 1, 1, 0.18))

func _glyph(r: Rect2) -> void:
	var c := r.get_center()
	match id:
		"fogo":
			for k in 3:
				var p := c + Vector2(-6 + k * 6, -5 + k * 4)
				var k2 := fmod(t * 1.2 + k * 0.33, 1.0)
				p += Vector2(4, 6) * (k2 - 0.5)
				draw_line(p, p - Vector2(5, 6), Color(1.0, 0.7, 0.2, 0.6), 2.0)
				draw_circle(p, 2.5, Color("ff8a30"))
				draw_circle(p + Vector2(-0.5, -0.5), 1.2, Color("ffe080"))
		"inverno":
			var col := Color("e8f8ff")
			for k in 3:
				var a := k * PI / 3.0 + t * 0.4
				var d := Vector2.from_angle(a) * 8.0
				draw_line(c - d, c + d, col, 1.5)
				draw_line(c + d * 0.6, c + d * 0.6 + d.rotated(0.8) * 0.3, col, 1.0)
				draw_line(c - d * 0.6, c - d * 0.6 - d.rotated(0.8) * 0.3, col, 1.0)
		"raio":
			var pts := PackedVector2Array([c + Vector2(2, -10), c + Vector2(-3, 0), c + Vector2(2, 0), c + Vector2(-2, 10)])
			draw_polyline(pts, Color(1.0, 0.95, 0.6, 0.5), 4.0)
			draw_polyline(pts, Color.WHITE, 1.5)
		"grito":
			draw_texture_rect(Db.tex("scenery/crystal"), Rect2(c - Vector2(5, 8), Vector2(10, 14)), false)
			for k in 2:
				var rr := 7.0 + fmod(t * 8.0 + k * 4.0, 8.0)
				draw_arc(c, rr, 0, TAU, 16, Color(1.0, 0.85, 0.3, 1.0 - rr / 15.0), 1.0)
		"milicia":
			var tex := UI.sprite(Db.tex("units/lenhador"), int(Db.sprites["lenhador"].frames))
			var ts := tex.get_size()
			var k3 := minf(r.size.y / ts.y, r.size.x / ts.x) * 1.1
			draw_texture_rect(tex, Rect2(c - ts * k3 / 2.0 + Vector2(0, 1), ts * k3), false)
		"martelo":
			draw_texture_rect(Db.tex("tool_hammer"), Rect2(c - Vector2(8, 8), Vector2(16, 16)), false)
			for k in 4:
				var a2 := t * 3.0 + k * TAU / 4.0
				draw_rect(Rect2((c + Vector2.from_angle(a2) * 10.0).round(), Vector2(1, 1)), Color("ffd060"))

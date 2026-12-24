## Teia de talentos do Guardião, no estilo de árvore passiva: nós quadrados de pixel sobre uma grade,
## quatro braços com a cor do ramo e um anel que os liga. Clicar num nó o inspeciona (o painel ao lado compra).
class_name GuardiaoWeb
extends Control

signal picked(id: String)

const SIZE := Vector2(392, 250)
const RADIUS := Vector2(172, 92) ## raio da teia na tela (elipse)
const ARM_COLORS := [Color("f06a5a"), Color("5aa8f0"), Color("f0c040"), Color("a070f0")]
const TAGS := [["ATAQUE", "ui/i_sword"], ["DEFESA", "icon_crystal_shard"], ["ECONOMIA", "icon_gold"], ["CONTROLE", "ui/i_fast"]]
const ICONS := {"centro": "scenery/crystal", "a0_n1": "ui/i_sword", "a0_n2": "ui/i_talents", "a0_k": "ui/i_skull",
	"a1_n1": "icon_crystal_shard", "a1_n2": "ui/i_repair", "a1_k": "ui/i_moon", "a2_n1": "icon_gold", "a2_n2": "ui/i_bag", "a2_k": "ui/i_up",
	"a3_n1": "ui/i_idle", "a3_n2": "ui/i_fast", "a3_k": "ui/i_map"}

static var selected := "centro"
var hover := ""
var t := 0.0

func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP

static func arm(id: String) -> int:
	return int(id.substr(1, 1)) if id.begins_with("a") else -1

static func tint(id: String) -> Color:
	if id == "centro":
		return Color("f0a040")
	if id.begins_with("r"):
		return Color("b8b0a8")
	return ARM_COLORS[arm(id)]

func pos(id: String) -> Vector2:
	return (size / 2.0 + GuardiaoData.web()[id].pos * RADIUS).floor()

func half(id: String) -> float:
	return {"small": 5.0, "ring": 6.0, "notable": 10.0, "key": 13.0}[GuardiaoData.web()[id].kind] + (2.0 if id == "centro" else 0.0)

func _at(p: Vector2) -> String:
	for id in GuardiaoData.web():
		var h := half(id) + 3.0
		if absf(p.x - pos(id).x) <= h and absf(p.y - pos(id).y) <= h:
			return id
	return ""

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		hover = _at(ev.position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover != "" else Control.CURSOR_ARROW
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and hover != "":
		selected = hover
		Sound.play("click")
		picked.emit(hover)
		accept_event()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var n := int(a.distance_to(b) / 6.0)
	for k in n:
		if k % 2 == 0:
			draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col, 1.5)

func _tag(at: Vector2, text: String, icon: String, col: Color) -> void:
	var font := get_theme_default_font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 22.0
	var r := Rect2(at, Vector2(w, 13)).abs()
	draw_rect(r, Color("1a1622"))
	draw_rect(r, col, false, 1.0)
	draw_texture_rect(Db.tex(icon), Rect2(r.position + Vector2(3, 2), Vector2(9, 9)), false)
	draw_string(font, r.position + Vector2(15, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)

func _draw() -> void:
	var w := GuardiaoData.web()
	# grade de fundo
	draw_rect(Rect2(Vector2.ZERO, size), Color("16131c"))
	var g := 0.0
	while g < size.x:
		draw_line(Vector2(g, 0), Vector2(g, size.y), Color(1, 1, 1, 0.035), 1.0)
		g += 12.0
	g = 0.0
	while g < size.y:
		draw_line(Vector2(0, g), Vector2(size.x, g), Color(1, 1, 1, 0.035), 1.0)
		g += 12.0
	# elipses tracejadas
	for r in [0.42, 0.75]:
		var n := 64
		for k in n:
			if k % 2 == 0:
				var a1 := TAU * k / n
				var a2 := TAU * (k + 1) / n
				draw_line(size / 2.0 + Vector2(cos(a1), sin(a1)) * RADIUS * r, size / 2.0 + Vector2(cos(a2), sin(a2)) * RADIUS * r, Color(1, 1, 1, 0.12), 1.0)
	# ligações: sólidas e douradas entre aprendidos, tracejadas no resto
	var done := {}
	for id in w:
		for l in w[id].links:
			var key: String = id + l if id < l else l + id
			if done.has(key):
				continue
			done[key] = true
			var a := GuardiaoData.owned(id)
			var b := GuardiaoData.owned(l)
			if a and b:
				draw_line(pos(id), pos(l), Color("f0a030"), 3.0)
			elif a or b:
				_dashed(pos(id), pos(l), Color(0.75, 0.68, 0.55, 0.8))
			else:
				_dashed(pos(id), pos(l), Color(0.4, 0.38, 0.44, 0.7))
	# nós quadrados
	var cash := int(GuardiaoData.progress.get("brasas", 0))
	for id in w:
		var n: Dictionary = w[id]
		var p := pos(id)
		var h := half(id)
		var got := GuardiaoData.owned(id)
		var can := GuardiaoData.reachable(id)
		var c := tint(id)
		var box := Rect2(p - Vector2(h, h), Vector2(h, h) * 2.0)
		if id == selected:
			draw_rect(box.grow(3.0), Color("f0c060"), false, 1.5)
		elif can and cash >= int(n.cost):
			draw_rect(box.grow(2.0 + absf(sin(t * 3.0)) * 1.5), Color(1, 0.85, 0.4, 0.5), false, 1.0)
		draw_rect(box.grow(1.0), Color("0e0c12"))
		draw_rect(box, Color("2a2532") if got else Color("1e1a24"))
		draw_rect(box, c if (got or can) else Color(0.35, 0.33, 0.38), false, 1.5 if got else 1.0)
		if ICONS.has(id):
			var tx := Db.tex(ICONS[id])
			var s := h * 1.25
			draw_texture_rect(tx, Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color.WHITE if got else (Color(1, 1, 1, 0.75) if can else Color(0.5, 0.5, 0.55, 0.6)))
		else:
			draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), c if got else Color(0.55, 0.52, 0.58))
		if id == hover and id != selected:
			draw_rect(box.grow(2.0), Color(1, 1, 1, 0.6), false, 1.0)
	# etiquetas dos ramos nos cantos
	_tag(Vector2(6, 6), TAGS[0][0], TAGS[0][1], ARM_COLORS[0])
	_tag(Vector2(size.x / 2.0 - 30, 6), TAGS[1][0], TAGS[1][1], ARM_COLORS[1])
	_tag(Vector2(size.x - 72, 6), TAGS[2][0], TAGS[2][1], ARM_COLORS[2])
	_tag(Vector2(size.x - 84, size.y - 19), TAGS[3][0], TAGS[3][1], ARM_COLORS[3])
	_tag(Vector2(6, size.y - 19), "CLIQUE NUM NÓ PARA VER", "ui/i_tip", Color(0.7, 0.68, 0.72))

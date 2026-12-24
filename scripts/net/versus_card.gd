## Carta do 1v1 desenhada em pixel art: moldura da cor do lado, gema de cristal com o custo,
## janela com arte do jogo e placa com o nome. Sobe e cresce quando o mouse passa por cima.
class_name VersusCard
extends Control

const W := 70
const H := 90
const SHORT := {"chuva": "Chuva", "furia": "Fúria", "ossos": "Ossos", "nevoa": "Névoa", "reforcos": "Reforços",
	"tremor": "Tremor", "rio": "Rio", "flechas": "Flechas", "furia_torres": "Fúria", "gelo": "Inverno",
	"reparo": "Pedreiros", "bencao": "Bênção"}
const INK := Color("1a1320")

var id := ""
var cost := 0
var side := "attack"
var enabled := true
var hover := false
var base_y := 0.0
var lift := 0.0
var t := 0.0
signal played

func setup(card_id: String, card: Dictionary, can: bool, tip: String) -> void:
	id = card_id
	cost = int(card.cost)
	side = card.side
	enabled = can
	tooltip_text = tip
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)
	pivot_offset = Vector2(W / 2.0, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): hover = true; z_index = 10; Sound.play("click") if enabled else null)
	mouse_exited.connect(func(): hover = false; z_index = 0)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and enabled:
		played.emit()
		accept_event()

func _process(delta: float) -> void:
	t += delta
	var goal := 16.0 if hover else 0.0
	lift = move_toward(lift, goal, delta * 120.0)
	position.y = base_y - lift
	scale = Vector2.ONE * (1.0 + lift / 16.0 * 0.12)
	queue_redraw()

func _frame_color() -> Color:
	return Color("9a2c3c") if side == "attack" else Color("2e6aa6")

func _draw() -> void:
	var dim := 1.0 if enabled else 0.5
	var fc := _frame_color()
	# sombra, contorno e moldura
	draw_rect(Rect2(2, 3, W, H), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(0, 0, W, H), INK)
	draw_rect(Rect2(1, 1, W - 2, H - 2), fc.darkened(0.15))
	draw_rect(Rect2(1, 1, W - 2, 1), fc.lightened(0.35))
	draw_rect(Rect2(1, 1, 1, H - 2), fc.lightened(0.2))
	draw_rect(Rect2(3, 3, W - 6, H - 6), INK)
	# janela da arte
	var art := Rect2(5, 5, W - 10, 50)
	_draw_bg(art)
	_draw_art(art)
	draw_rect(Rect2(art.position.x, art.end.y, art.size.x, 1), INK)
	# placa do nome
	var plate := Rect2(5, 57, W - 10, 28)
	draw_rect(plate, Color("e9dcc0"))
	draw_rect(Rect2(plate.position.x, plate.position.y, plate.size.x, 1), Color("fff4dc"))
	draw_rect(Rect2(plate.position.x, plate.end.y - 1, plate.size.x, 1), Color("b8a78a"))
	var font := get_theme_default_font()
	draw_string(font, Vector2(plate.position.x, plate.position.y + 13), SHORT.get(id, id), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, PixelFont.SIZE, INK)
	var tag := "ataque" if side == "attack" else "defesa"
	draw_string(font, Vector2(plate.position.x, plate.position.y + 25), tag, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, PixelFont.SIZE, fc.darkened(0.2))
	# gema com o custo
	var g := Vector2(10, 10)
	var gem := PackedVector2Array([g + Vector2(0, -8), g + Vector2(8, 0), g + Vector2(0, 8), g + Vector2(-8, 0)])
	draw_colored_polygon(gem, INK)
	var gin := PackedVector2Array([g + Vector2(0, -6), g + Vector2(6, 0), g + Vector2(0, 6), g + Vector2(-6, 0)])
	draw_colored_polygon(gin, Color("5cc8f0") if enabled else Color("6a7080"))
	draw_colored_polygon(PackedVector2Array([g + Vector2(0, -6), g + Vector2(6, 0), g]), Color("a8ecff") if enabled else Color("8a90a0"))
	draw_string(font, g + Vector2(-6, 4), str(cost), HORIZONTAL_ALIGNMENT_CENTER, 12, PixelFont.SIZE, INK)
	if not enabled:
		draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.04, 0.08, 0.45))
	modulate.a = 1.0 if enabled else 0.95
	if dim < 1.0:
		pass

func _draw_bg(r: Rect2) -> void:
	var top: Color
	var bottom: Color
	match id:
		"chuva", "rio", "gelo": top = Color("1f3550"); bottom = Color("2f5a7a")
		"furia", "furia_torres", "tremor": top = Color("3a1418"); bottom = Color("7a2a1e")
		"nevoa": top = Color("221a33"); bottom = Color("40305a")
		"bencao": top = Color("4a3a18"); bottom = Color("8a6a28")
		"reparo": top = Color("2a2a22"); bottom = Color("5a5040")
		_: top = Color("1e1a24"); bottom = Color("3a3040")
	var bands := 6
	for i in bands:
		var h := r.size.y / bands
		draw_rect(Rect2(r.position.x, r.position.y + i * h, r.size.x, ceilf(h)), top.lerp(bottom, float(i) / (bands - 1)))
	# chão
	draw_rect(Rect2(r.position.x, r.end.y - 8, r.size.x, 8), bottom.darkened(0.35))

func _unit(uid: String) -> Texture2D:
	return UI.sprite(Db.tex("units/" + uid), int(Db.sprites[uid].frames))

## Desenha uma textura na janela, em escala inteira, pousada no chão.
func _put(tex: Texture2D, r: Rect2, center_x: float, max_h: float, tint := Color.WHITE) -> void:
	if tex == null:
		return
	var ts := tex.get_size()
	var k := maxf(1.0, floorf(max_h / ts.y)) if ts.y < max_h else max_h / ts.y
	var s := ts * k
	var pos := Vector2(roundf(center_x - s.x / 2.0), roundf(r.end.y - 4 - s.y))
	draw_texture_rect(tex, Rect2(pos, s), false, tint)

func _draw_art(r: Rect2) -> void:
	var cx := r.position.x + r.size.x / 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	match id:
		"chuva":
			_put(Db.tex("scenery/fire_tower_lv1"), r, cx, 44)
			for i in 22:
				var x := r.position.x + rng.randf() * r.size.x
				var y := r.position.y + fmod(rng.randf() * r.size.y + t * 40.0, r.size.y - 4)
				draw_rect(Rect2(roundf(x), roundf(y), 1, 3), Color("9fd8ff"))
		"furia":
			_put(_unit("wolf"), r, cx, 40, Color(1.4, 0.7, 0.6))
			for i in 6:
				var y := r.position.y + 10 + i * 6
				draw_rect(Rect2(r.position.x + 2 + fmod(t * 30 + i * 9, 12), y, 6, 1), Color("ffb070"))
		"ossos":
			_put(_unit("skeleton"), r, cx, 42)
			draw_arc(Vector2(cx, r.end.y - 22), 18, 0, TAU, 20, Color(0.9, 0.9, 0.8, 0.6), 1.0)
		"nevoa":
			_put(_unit("spectral"), r, cx, 42)
			for i in 5:
				var x := r.position.x + fmod(i * 13 + t * 8, r.size.x)
				draw_rect(Rect2(roundf(x) - 6, r.end.y - 12 - i % 3 * 4, 12, 3), Color(0.7, 0.6, 0.9, 0.45))
		"reforcos":
			for i in 3:
				_put(_unit("skeleton"), r, cx - 14 + i * 14, 26 if i != 1 else 32)
		"tremor":
			_put(_unit("elder_golem"), r, cx, 44)
			var y0 := r.end.y - 6
			for i in 5:
				draw_rect(Rect2(r.position.x + 4 + i * 10, y0 + (i % 2), 6, 1), Color("1a0e08"))
		"rio":
			for i in 4:
				var y := r.position.y + 18 + i * 8
				draw_rect(Rect2(r.position.x, y, r.size.x, 6), Color("2f7fc0").lightened(i * 0.05))
				for j in 4:
					var x := r.position.x + fmod(j * 15 + i * 7 + t * 14.0, r.size.x)
					draw_rect(Rect2(roundf(x), y, 5, 1), Color("d8f2ff"))
			_put(Db.tex("ui/i_village"), Rect2(r.position, Vector2(r.size.x, 22)), cx, 18)
		"flechas":
			_put(Db.tex("scenery/archer_tower_lv1"), r, cx, 40)
			for i in 7:
				var x := r.position.x + 4 + rng.randf() * (r.size.x - 8)
				var y := r.position.y + fmod(rng.randf() * 30 + t * 50.0, 30)
				draw_line(Vector2(x, y), Vector2(x + 3, y + 7), Color("e8d6b0"), 1.0)
				draw_rect(Rect2(x + 3, y + 7, 1, 1), Color("ffffff"))
		"furia_torres":
			_put(Db.tex("scenery/cannon_tower_lv1"), r, cx, 44)
			for i in 8:
				var a := rng.randf() * TAU
				var p := Vector2(cx, r.position.y + 16) + Vector2.from_angle(a) * (10 + fmod(t * 20 + i * 3, 10))
				draw_rect(Rect2(p.round(), Vector2(1, 1)), Color("ffd060"))
		"gelo":
			_put(Db.tex("scenery/frost_tower_lv1"), r, cx, 44)
			for i in 14:
				var x := r.position.x + rng.randf() * r.size.x
				var y := r.position.y + fmod(rng.randf() * r.size.y + t * 12.0, r.size.y - 4)
				draw_rect(Rect2(roundf(x), roundf(y), 1, 1), Color.WHITE)
		"reparo":
			_put(Db.tex("icon_stone"), r, cx - 12, 24)
			_put(Db.tex("tool_hammer"), Rect2(r.position, r.size - Vector2(0, 6)), cx + 8, 36)
		"bencao":
			for i in 7:
				var x := r.position.x + 2 + i * (r.size.x - 4) / 6.0
				draw_line(Vector2(cx, r.position.y + 1), Vector2(x, r.end.y - 9), Color(1, 0.9, 0.5, 0.22 + 0.1 * sin(t * 3.0 + i)), 2.0)
			_put(Db.tex("scenery/mage_tower_lv1"), r, cx, 44)

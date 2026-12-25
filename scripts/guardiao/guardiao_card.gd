## Carta do Guardião da Brasa: a mesma moldura da carta do 1v1 (VersusCard), com a raridade na placa,
## a gema mostrando o custo real e a arte das cartas novas desenhada por script no mesmo estilo pixel.
## No arsenal (pick = true) o clique vale mesmo com a carta trancada, para ver o que falta.
class_name GuardiaoCard
extends VersusCard

var pick := false ## modo arsenal: clique sempre avisa
var chosen := false ## está no baralho (contorno dourado e selo)
var locked := false
var cost_tag := "" ## texto da gema quando não é só um número (Pacto: "3+")

func setup(card_id: String, card: Dictionary, can: bool, tip: String) -> void:
	super(card_id, card, can, tip)
	if card_id == "pacto":
		cost_tag = "%d+" % int(card.cost)

func _gui_input(e: InputEvent) -> void:
	if pick and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		played.emit()
		accept_event()
		return
	super(e)

func _draw() -> void:
	super()
	var c := GuardiaoCards.card(id)
	var rar: Dictionary = GuardiaoCards.RARITY.get(c.get("rarity", "comum"), GuardiaoCards.RARITY.comum)
	var font := get_theme_default_font()
	# placa refeita: nome curto e a raridade no lugar de "defesa"
	var plate := Rect2(5, 57, W - 10, 28)
	draw_rect(plate, Color("e9dcc0"))
	draw_rect(Rect2(plate.position.x, plate.position.y, plate.size.x, 1), Color("fff4dc"))
	draw_rect(Rect2(plate.position.x, plate.end.y - 1, plate.size.x, 1), Color("b8a78a"))
	draw_string(font, Vector2(plate.position.x, plate.position.y + 13), String(c.get("short", c.name)), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, PixelFont.SIZE, INK)
	var rc := Color(rar.color)
	draw_string(font, Vector2(plate.position.x, plate.position.y + 25), String(rar.name).to_lower(), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, PixelFont.SIZE, rc.darkened(0.45))
	# pedrinhas de raridade nos cantos da janela da arte
	var n := int(rar.order) + 1
	for k in n:
		var p := Vector2(W - 10 - k * 6, 8)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), INK)
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), rc)
	if cost_tag != "":
		var g := Vector2(10, 10)
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -8), g + Vector2(8, 0), g + Vector2(0, 8), g + Vector2(-8, 0)]), INK)
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -6), g + Vector2(6, 0), g + Vector2(0, 6), g + Vector2(-6, 0)]), Color("ffb43a") if enabled else Color("6a7080"))
		draw_string(font, g + Vector2(-8, 4), cost_tag, HORIZONTAL_ALIGNMENT_CENTER, 16, PixelFont.SIZE, INK)
	if not enabled:
		draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.04, 0.08, 0.45))
	if chosen:
		draw_rect(Rect2(-1, -1, W + 2, H + 2), Color("ffd04a"), false, 2.0)
		var s := Vector2(W - 9, H - 9)
		draw_circle(s, 7.0, INK)
		draw_circle(s, 5.5, Color("4fae3a"))
		draw_polyline(PackedVector2Array([s + Vector2(-3, 0), s + Vector2(-1, 2), s + Vector2(3, -2)]), Color.WHITE, 1.5)
	if locked:
		var lp := Vector2(W / 2.0, 30)
		draw_rect(Rect2(lp + Vector2(-8, -2), Vector2(16, 12)), INK)
		draw_rect(Rect2(lp + Vector2(-7, -1), Vector2(14, 10)), Color("c8a060"))
		draw_arc(lp + Vector2(0, -3), 5.0, PI, TAU, 10, INK, 3.0)
		draw_string(font, Vector2(0, 52), "%d estrelas" % int(c.get("stars", 0)), HORIZONTAL_ALIGNMENT_CENTER, W, PixelFont.SIZE, Color("ffd04a"))

func _draw_bg(r: Rect2) -> void:
	if not GuardiaoCards.NEW.has(id):
		super(r)
		return
	var top: Color
	var bottom: Color
	match id:
		"raizes": top = Color("16301a"); bottom = Color("2f5a26")
		"sobrecarga", "forja": top = Color("3a2410"); bottom = Color("8a5020")
		"saque": top = Color("3a3010"); bottom = Color("7a6420")
		"chuva_brasas", "meteoro": top = Color("2a1018"); bottom = Color("8a3418")
		"marca": top = Color("301018"); bottom = Color("5a2030")
		"muralha": top = Color("2a2622"); bottom = Color("5a5248")
		"pergaminho": top = Color("2c2418"); bottom = Color("5a4a30")
		"portal", "eco": top = Color("1c1030"); bottom = Color("40246a")
		"guardioes": top = Color("1a2a3a"); bottom = Color("3a5a6a")
		"escudo": top = Color("3a3018"); bottom = Color("8a7030")
		"pacto": top = Color("1a0a0a"); bottom = Color("5a1a10")
		"tempestade": top = Color("101828"); bottom = Color("2a3a5a")
		_: top = Color("1e1a24"); bottom = Color("3a3040")
	var bands := 6
	for i in bands:
		var h := r.size.y / bands
		draw_rect(Rect2(r.position.x, r.position.y + i * h, r.size.x, ceilf(h)), top.lerp(bottom, float(i) / (bands - 1)))
	draw_rect(Rect2(r.position.x, r.end.y - 8, r.size.x, 8), bottom.darkened(0.35))

## Arte das cartas novas: sprites do jogo e pixels simples, animados como as do 1v1.
func _draw_art(r: Rect2) -> void:
	if not GuardiaoCards.NEW.has(id):
		super(r)
		return
	var cx := r.position.x + r.size.x / 2.0
	var floor_y := r.end.y - 6
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	match id:
		"raizes":
			_put(_unit("goblin"), r, cx, 30, Color(0.85, 1.0, 0.85))
			for i in 7:
				var x := r.position.x + 6 + i * 9
				var h := 10.0 + 6.0 * sin(t * 2.0 + i)
				draw_line(Vector2(x, floor_y + 2), Vector2(x + 3, floor_y - h), Color("5a3a18"), 2.0)
				draw_rect(Rect2(x + 2, floor_y - h - 2, 3, 3), Color("6fd05a"))
		"sobrecarga":
			_put(Db.tex("scenery/archer_tower_lv1"), r, cx, 44)
			var pts := PackedVector2Array([Vector2(cx + 14, r.position.y + 4), Vector2(cx + 8, r.position.y + 18), Vector2(cx + 14, r.position.y + 18), Vector2(cx + 6, r.position.y + 32)])
			draw_polyline(pts, Color(1, 0.9, 0.3, 0.6 + 0.4 * sin(t * 8.0)), 2.0)
		"saque":
			_put(Db.tex("icon_gold"), r, cx - 10, 22)
			_put(Db.tex("icon_gold"), Rect2(r.position, r.size - Vector2(0, 8)), cx + 8, 22)
			for i in 6:
				var y := r.position.y + fmod(rng.randf() * 40 + t * 30.0, 40)
				draw_rect(Rect2(r.position.x + 4 + rng.randf() * (r.size.x - 8), y, 2, 2), Color("ffe070"))
			draw_rect(Rect2(cx - 3, r.position.y + 4, 6, 6), Color("ff5040"))
		"chuva_brasas":
			_put(Db.tex("scenery/campfire"), r, cx, 22)
			for i in 18:
				var x := r.position.x + rng.randf() * r.size.x
				var y := r.position.y + fmod(rng.randf() * r.size.y + t * 26.0, r.size.y - 8)
				draw_rect(Rect2(roundf(x), roundf(y), 1, 2), Color("ffb040") if i % 2 else Color("ff6020"))
		"marca":
			_put(_unit("orc"), r, cx, 38)
			var c := Vector2(cx, r.position.y + 22)
			draw_arc(c, 13, 0, TAU, 20, Color(1, 0.3, 0.25, 0.9), 1.0)
			draw_line(c + Vector2(-17, 0), c + Vector2(17, 0), Color(1, 0.3, 0.25), 1.0)
			draw_line(c + Vector2(0, -17), c + Vector2(0, 17), Color(1, 0.3, 0.25), 1.0)
		"meteoro":
			var k := fmod(t * 0.7, 1.0)
			var p := Vector2(r.position.x + 8, r.position.y + 4).lerp(Vector2(cx + 6, floor_y - 8), k)
			for j in 4:
				draw_circle(p - Vector2(5, 6) * (j + 1) * 0.8, 4.0 - j * 0.7, Color(1.0, 0.55, 0.2, 0.6 - 0.12 * j))
			draw_circle(p, 5, Color("5a3020"))
			draw_circle(p + Vector2(-1, -1), 3, Color("ff9a40"))
			draw_rect(Rect2(cx - 10, floor_y - 2, 26, 3), Color(0.1, 0.05, 0.03, 0.5 * k))
		"muralha":
			_put(Db.tex("scenery/barricade"), r, cx, 30)
			_put(_unit("zombie"), Rect2(r.position, r.size - Vector2(0, 2)), cx + 18, 24, Color(0.8, 0.8, 0.8))
		"pergaminho":
			_put(Db.tex("icon_ancient_tome"), r, cx, 30)
			for i in 2:
				var y := r.position.y + 8 + i * 5 + sin(t * 3.0 + i) * 2.0
				draw_rect(Rect2(cx - 22 + i * 30, y, 10, 13), Color("e9dcc0"))
				draw_rect(Rect2(cx - 22 + i * 30, y, 10, 13), INK, false, 1.0)
		"portal":
			var c2 := Vector2(cx, r.position.y + 26)
			for k2 in 4:
				var rr := 6.0 + k2 * 5.0 + fmod(t * 6.0, 5.0)
				draw_set_transform(c2, 0.0, Vector2(1.0, 0.6))
				draw_arc(Vector2.ZERO, rr, 0, TAU, 20, Color(0.75, 0.45, 1.0, 0.9 - 0.2 * k2), 1.0)
				draw_set_transform(Vector2.ZERO)
			draw_set_transform(c2, 0.0, Vector2(1.0, 0.6))
			draw_circle(Vector2.ZERO, 6.0, Color("12051e"))
			draw_set_transform(Vector2.ZERO)
			_put(_unit("bat"), Rect2(r.position, r.size - Vector2(0, 30)), cx + 14 - fmod(t * 10.0, 10.0), 12, Color(1, 1, 1, 0.8))
		"guardioes":
			_put(_unit("guerreira"), r, cx - 16, 30)
			_put(_unit("guerreiro"), r, cx, 34)
			_put(_unit("arqueiro"), r, cx + 16, 30)
		"eco":
			for k3 in 3:
				var a := 1.0 - 0.3 * k3
				var off := k3 * 6.0
				draw_rect(Rect2(cx - 12 + off, r.position.y + 10 + off * 0.5, 18, 24), Color(0.75, 0.55, 1.0, 0.25 * a))
				draw_rect(Rect2(cx - 12 + off, r.position.y + 10 + off * 0.5, 18, 24), Color(0.85, 0.7, 1.0, a), false, 1.0)
			var wave := sin(t * 4.0) * 2.0
			draw_arc(Vector2(cx + 2, r.position.y + 24), 22 + wave, -0.6, 0.6, 8, Color(0.85, 0.7, 1.0, 0.7), 1.0)
		"escudo":
			_put(Db.tex("scenery/crystal"), r, cx, 32)
			var c3 := Vector2(cx, floor_y - 10)
			draw_arc(c3, 22, PI, TAU, 20, Color(1.0, 0.85, 0.4, 0.6 + 0.3 * sin(t * 4.0)), 2.0)
		"forja":
			_put(Db.tex("scenery/blacksmith_0"), r, cx, 40)
			for i in 8:
				var a2 := rng.randf() * PI + PI
				var p2 := Vector2(cx + 6, r.position.y + 22) + Vector2.from_angle(a2) * (6 + fmod(t * 18 + i * 4, 14))
				draw_rect(Rect2(p2.round(), Vector2(1, 1)), Color("ffd060"))
		"pacto":
			_put(Db.tex("scenery/crystal"), r, cx, 30, Color(1.0, 0.55, 0.4))
			for i in 10:
				var a3 := t * 1.5 + i * TAU / 10.0
				var p3 := Vector2(cx, r.position.y + 26) + Vector2(cos(a3) * 24, sin(a3) * 10)
				draw_rect(Rect2(p3.round(), Vector2(2, 2)), Color("ff6a30") if i % 2 else Color("ffb43a"))
		"tempestade":
			for i in 3:
				draw_rect(Rect2(r.position.x + 4 + i * 20, r.position.y + 3 + (i % 2) * 2, 22, 7), Color("4a5468"))
			var flash := fmod(t * 1.3, 1.0) < 0.18
			var pts2 := PackedVector2Array([Vector2(cx + 4, r.position.y + 10), Vector2(cx - 4, r.position.y + 24), Vector2(cx + 3, r.position.y + 24), Vector2(cx - 6, floor_y)])
			draw_polyline(pts2, Color(1, 1, 0.8, 1.0 if flash else 0.45), 2.0)
			_put(_unit("skeleton"), Rect2(r.position, r.size), cx + 16, 22)

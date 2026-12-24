## Fundo do LAST EMBER: vila escura, brasas subindo e título em pixels. Serve de carregamento (com barra),
## de abertura e de fundo do menu. Ocupa a janela inteira, de qualquer tamanho.
class_name LoadingScreen
extends Control

const TIPS := [
	"O explorador não luta: recolha as moedas e chame os heróis com R.",
	"Torres, muralhas e portões podem ir em qualquer lugar já explorado.",
	"Aperte P para ver por onde os monstros chegam esta noite.",
	"Cada nível de uma torre muda o seu desenho. Melhore as da frente primeiro.",
	"Digite a mesma semente para jogar de novo no mesmo mundo.",
	"Um burro é barato e já dobra o seu alcance de exploração.",
]
const SKYLINE := [["archer_tower_lv9", -250], ["house_b_1", -190], ["house_1", -130], ["town_hall_2", 0], ["house_1", 130], ["mage_tower_lv6", 200], ["house_b_1", 255]]

var embers: Array = [] ## [x (0..1), y (0..1), velocidade, tamanho, fase]
var progress := 0.0
var shown := 0.0 ## preenchimento mostrado na barra (alcança o alvo aos poucos)
var status: Label
var bar: ProgressBar
var tip: Label
var t := 0.0
var animated := true
var show_title := true

func _init(with_bar := true, seed_value := 7, title := true) -> void:
	show_title = title
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 80:
		embers.append([rng.randf(), rng.randf(), rng.randf_range(8.0, 30.0), rng.randi_range(1, 2), rng.randf() * TAU])
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP if with_bar else Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(640, 360)
	if with_bar:
		var column := UI.column([], 3)
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		column.offset_top = -62
		column.offset_bottom = -4
		status = UI.label("Preparando", UITheme.PARCH)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar = UI.bar(220, "gold")
		bar.max_value = 1.0
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tip = UI.para(TIPS.pick_random(), 420, UITheme.DIM)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for c in [status, bar, tip]:
			column.add_child(c)
		add_child(column)

func set_progress(v: float, text: String) -> void:
	progress = v
	if status:
		status.text = text

func _process(delta: float) -> void:
	if animated:
		t += delta
		shown = move_toward(shown, progress, delta * 0.55)
		if bar:
			bar.value = shown
		queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var ground := h * 0.8
	# céu: do roxo-noite ao marrom-brasa
	var bands := 40
	for i in bands:
		var k := float(i) / (bands - 1)
		var c := Color("120c1c").lerp(Color("3a1620"), pow(k, 1.6)).lerp(Color("7a2a18"), pow(k, 5.0))
		draw_rect(Rect2(0, h * i / bands, w, h / bands + 1.0), c)
	# brilho da brasa atrás da vila, que respira devagar
	var glow := 1.0 + 0.06 * sin(t * 1.3)
	for r in range(24, 0, -1):
		draw_circle(Vector2(w / 2.0, ground - 40.0), 12.0 * r * glow * (h / 360.0), Color(1.0, 0.45, 0.12, 0.014))
	# silhueta da vila
	var ink := Color(0.035, 0.02, 0.05)
	for s in SKYLINE:
		var id: String = s[0]
		if Db.scenery.has(id):
			draw_texture(Db.tex("scenery/" + id), Vector2(w / 2.0 + s[1], ground - 8.0) - Vector2(Db.scenery[id].x, Db.scenery[id].y), ink)
	draw_rect(Rect2(0, ground - 8.0, w, h - ground + 8.0), ink)
	# janelas que piscam como tochas
	for k in 9:
		var wx := floorf(w / 2.0 + (k - 4) * 62.0 + sin(k * 7.0) * 14.0)
		var flicker := 0.5 + 0.5 * sin(t * 2.6 + k * 1.9)
		draw_rect(Rect2(wx, ground - 30.0 - (k % 3) * 12.0, 2, 3), Color(1.0, 0.7, 0.25, 0.25 + 0.5 * flicker))
	# brasas
	for e in embers:
		var y: float = fposmod(e[1] * h - t * e[2], h + 10.0)
		var x: float = e[0] * w + sin(t * 0.8 + e[4]) * 6.0
		var k: float = clampf(1.0 - y / h, 0.0, 1.0)
		draw_rect(Rect2(floorf(x), floorf(y), e[3], e[3]), Color(1.0, 0.55 + 0.15 * sin(t * 3.0 + e[4]), 0.18, 0.35 + 0.65 * (1.0 - k)))
	if show_title:
		draw_title()
	# escurece as bordas
	for i in 8:
		draw_rect(Rect2(0, 0, w, 6.0 * (8 - i)), Color(0, 0, 0, 0.05))
		draw_rect(Rect2(0, h - 6.0 * (8 - i), w, 6.0 * (8 - i)), Color(0, 0, 0, 0.05))

## LAST EMBER em pixels, com o subtítulo.
func draw_title() -> void:
	var h := size.y
	var w := size.x
	var k := maxi(1, int(h / 360.0 * 3.0 + 0.5) if h < 700.0 else 3)
	_title("LAST", k, h * 0.11, Color("f0e2c0"))
	_title("EMBER", k * 2 + 1, h * 0.11 + 36.0 * k / 3.0 + 8.0, Color("ffc83a").lerp(Color("ff9a2a"), 0.5 + 0.5 * sin(t * 2.2)))
	var sub := "DEMO  ·  Defenda a última brasa da vila" if Game.demo else "Defenda a última brasa da vila"
	draw_string(get_theme_default_font(), Vector2(0, h * 0.11 + 36.0 * k / 3.0 + 14.0 + 7.0 * (k * 2 + 1) + 20.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w, get_theme_default_font_size(), Color(0.78, 0.7, 0.62, 0.8))

## Texto em pixels grandes, centrado, com sombra: cada ponto do glifo vira um quadrado inteiro.
func _title(text: String, k: int, y: float, color: Color) -> void:
	var width := 0
	var cols: Array = []
	for ch in text:
		if ch == " ": # espaço: só avança
			cols.append([[], 2])
			width += 3
			continue
		var rows := PixelFont._rows(ch)
		var wide := 0
		for r: int in rows:
			for x in 5:
				if r & (16 >> x):
					wide = maxi(wide, x + 1)
		cols.append([rows, wide])
		width += wide + 1
	var x0 := floorf((size.x - (width - 1) * k) / 2.0)
	var pen := 0
	for c in cols:
		if c[0].is_empty():
			pen += c[1] + 1
			continue
		for row in 13:
			for x in 5:
				if c[0][row] & (16 >> x):
					var p := Vector2(x0 + (pen + x) * k, y + (row - PixelFont.TOP) * k)
					draw_rect(Rect2(p + Vector2(k, k) * 0.6, Vector2(k, k)), Color(0.07, 0.03, 0.06, 0.85))
					draw_rect(Rect2(p, Vector2(k, k)), color)
					if row > 0 and not (c[0][row - 1] & (16 >> x)):
						draw_rect(Rect2(p, Vector2(k, maxf(1.0, k * 0.28))), color.lightened(0.35))
		pen += c[1] + 1

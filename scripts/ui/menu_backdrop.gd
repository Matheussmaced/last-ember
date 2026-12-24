## Fundo animado do menu: paisagem em camadas de paralaxe desenhada em pixels. O céu passa do entardecer
## à noite, ao amanhecer e ao dia (um ciclo a cada 2 min). Há estrelas, sol, lua, nuvens, quatro cadeias
## de montanhas, uma floresta com as árvores do jogo e, na frente, a vila com a brasa acesa.
## A câmera balança devagar de um lado para o outro e segue um pouco o mouse.
class_name MenuBackdrop
extends LoadingScreen

const CYCLE := 120.0 ## segundos de um dia inteiro
## [fase, cor do alto, cor do horizonte]: entardecer, noite, amanhecer, dia
const SKY := [[0.0, "2a2050", "d0603a"], [0.25, "0a0818", "201a3c"], [0.5, "34366c", "e8905a"], [0.75, "3f86c8", "b8e0f0"], [1.0, "2a2050", "d0603a"]]
## [profundidade, altura da base (fração da tela), amplitude, frequência, semente, cor de noite, cor de dia]
const RIDGES := [[0.12, 0.50, 0.16, 0.006, 1.0, "26244a", "9ab2d0"], [0.22, 0.58, 0.12, 0.010, 4.0, "1e1a3a", "7896b8"],
	[0.36, 0.65, 0.09, 0.016, 9.0, "171430", "5a7c8a"], [0.52, 0.71, 0.06, 0.024, 13.0, "120f24", "45664a"]]
const TREES := ["pine_0", "pine_1", "oak_0", "oak_1", "oak_2"]

var stars: Array = [] ## [x, y (fração), fase, tamanho]
var clouds: Array = [] ## [x (px de mundo), y (fração), largura, velocidade, profundidade]
var forest: Array = [] ## [x, árvore, escala]
var flies: Array = [] ## vaga-lumes: [x, y, fase]
var mouse := Vector2.ZERO

static var clock := CYCLE * 0.02 ## o dia continua ao trocar de tela no menu (abre no entardecer)

func _init(title := true, with_bar := false) -> void:
	super(with_bar, 7, title)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 140:
		stars.append([rng.randf(), rng.randf() * 0.55, rng.randf() * TAU, 1 if rng.randf() < 0.85 else 2])
	for i in 9:
		clouds.append([rng.randf_range(0, 2400), rng.randf_range(0.06, 0.4), rng.randi_range(5, 12), rng.randf_range(3.0, 7.0), rng.randf_range(0.15, 0.4)])
	var x := -400.0
	while x < 2400.0:
		forest.append([x, TREES[rng.randi() % TREES.size()], rng.randf_range(0.8, 1.15)])
		x += rng.randf_range(14.0, 30.0)
	for i in 26:
		flies.append([rng.randf(), rng.randf_range(0.72, 0.92), rng.randf() * TAU])
	embers = embers.slice(0, 30)
	t = clock

func _process(delta: float) -> void:
	t += delta
	clock = t
	shown = move_toward(shown, progress, delta * 0.55)
	if bar:
		bar.value = shown
	var m := get_local_mouse_position() / maxf(1.0, size.x) - Vector2(0.5, 0.5)
	mouse = mouse.lerp(m, minf(1.0, delta * 2.0))
	queue_redraw()

## Fase do dia (0 = entardecer, 0.25 = noite, 0.5 = amanhecer, 0.75 = dia) e quanto há de luz.
func phase() -> float:
	return fposmod(t / CYCLE, 1.0)

func light() -> float:
	return 0.5 + 0.5 * cos(TAU * (phase() - 0.75))

func _sky(s: float) -> Array:
	for i in range(1, SKY.size()):
		if s <= SKY[i][0]:
			var k: float = smoothstep(0.0, 1.0, (s - SKY[i - 1][0]) / (SKY[i][0] - SKY[i - 1][0]))
			return [Color(SKY[i - 1][1]).lerp(Color(SKY[i][1]), k), Color(SKY[i - 1][2]).lerp(Color(SKY[i][2]), k)]
	return [Color(SKY[0][1]), Color(SKY[0][2])]

## Câmera: balança devagar e segue um pouco o mouse.
func cam() -> float:
	return sin(t * TAU / 90.0) * 160.0 + mouse.x * 60.0

func _draw() -> void:
	var w := size.x
	var h := size.y
	var px := maxf(1.0, roundf(h / 180.0)) ## tamanho do "pixel" da paisagem
	var s := phase()
	var lit := light()
	var night := clampf(1.0 - lit * 1.8, 0.0, 1.0)
	var sky := _sky(s)
	var horizon: Color = sky[1]
	# céu em faixas (degradê com degraus de pixel)
	var bands := int(h / px / 3.0)
	for i in bands:
		var k := float(i) / (bands - 1)
		draw_rect(Rect2(0, floorf(h * i / bands), w, ceilf(h / bands) + 1.0), Color(sky[0]).lerp(horizon, pow(k, 1.4)))
	# estrelas que piscam
	if night > 0.0:
		for st in stars:
			var a: float = night * (0.45 + 0.55 * sin(t * 1.7 + st[2]))
			var sx := fposmod(st[0] * w - cam() * 0.04, w)
			draw_rect(Rect2(floorf(sx / px) * px, floorf(st[1] * h / px) * px, px * st[3] * 0.5 + px * 0.5, px * st[3] * 0.5 + px * 0.5), Color(1, 0.96, 0.85, a))
	# sol de dia, lua de noite, num arco pelo céu
	var day_arc := fposmod(s - 0.5, 1.0) * 2.0 # 0..1 enquanto é dia (amanhecer -> entardecer)
	var sun_on := day_arc <= 1.0
	var arc := day_arc if sun_on else day_arc - 1.0
	var body := Vector2(w * (0.5 + 0.45 * arc), h * (0.6 - 0.42 * sin(arc * PI)))
	body = (body / px).floor() * px
	if sun_on:
		for r in range(6, 0, -1):
			draw_circle(body, px * (5.0 + r * 2.2), Color(1.0, 0.85, 0.5, 0.05))
		draw_circle(body, px * 5.0, Color("ffe7a0"))
	else:
		for r in range(4, 0, -1):
			draw_circle(body, px * (4.0 + r * 2.0), Color(0.75, 0.8, 1.0, 0.04))
		draw_circle(body, px * 4.0, Color("e8eaf4"))
		draw_circle(body + Vector2(px * 1.5, -px), px * 3.4, Color(sky[0]).lerp(horizon, 0.3)) # lua crescente
	# nuvens de pixel que andam com o vento
	var cloud_col := Color(1, 1, 1, 0.75).lerp(Color("ffb08a"), 0.5 * (1.0 - absf(lit - 0.5) * 2.0)).lerp(Color("2a2a48"), night * 0.85)
	for c in clouds:
		var cx := fposmod(c[0] + t * c[3] - cam() * c[4], w + 300.0) - 150.0
		var cy: float = floorf(c[1] * h / px) * px
		var n: int = c[2]
		for k in n:
			var bump := floorf((2.0 + 2.0 * sin(k * 1.3 + c[0])) * (1.0 - absf(k - n / 2.0) / (n / 2.0 + 1.0)) * 2.0)
			draw_rect(Rect2(floorf(cx / px) * px + k * px * 3.0, cy - bump * px, px * 3.0, (bump + 2.0) * px), cloud_col)
	# montanhas, do fundo para a frente, cada uma mais escura e mais rápida
	for r in RIDGES:
		var col := Color(r[5]).lerp(Color(r[6]), lit).lerp(horizon, 0.18 * (1.0 - r[0]))
		var shift: float = cam() * r[0] + t * 2.0 * r[0]
		var x := 0.0
		while x < w:
			var u := (x + shift) * float(r[3])
			var top: float = h * (r[1] - r[2] * (0.55 * sin(u + r[4]) + 0.3 * sin(u * 2.3 + r[4] * 1.7) + 0.15 * sin(u * 5.1 + r[4] * 3.1)))
			top = floorf(top / px) * px
			draw_rect(Rect2(x, top, px * 2.0, h - top), col)
			# neve nos picos mais altos das duas cadeias do fundo
			if r[0] < 0.25 and top < h * (r[1] - r[2] * 0.6):
				draw_rect(Rect2(x, top, px * 2.0, px * 2.0), Color(1, 1, 1, 0.55).lerp(col, night * 0.6))
			x += px * 2.0
	# névoa no pé das montanhas
	for i in 6:
		draw_rect(Rect2(0, h * 0.7 + i * px * 3.0, w, px * 3.0), Color(horizon, 0.06))
	# floresta (árvores do jogo, pintadas pela distância)
	var forest_col := Color("0d0c18").lerp(Color("3c5a34"), lit)
	var forest_shift := cam() * 0.7 + t * 1.4
	var ground_y := floorf(h * 0.83 / px) * px
	var span := 2800.0
	for f in forest:
		var fx := fposmod(f[0] - forest_shift, span) - 200.0
		if fx < -60.0 or fx > w + 60.0:
			continue
		var id: String = f[1]
		if not Db.scenery.has(id):
			continue
		var tx := Db.tex("scenery/" + id)
		var sc: float = f[2] * h / 360.0
		var at := Vector2(fx, ground_y + px * 2.0) - Vector2(Db.scenery[id].x, Db.scenery[id].y) * sc
		draw_texture_rect(tx, Rect2(at.floor(), tx.get_size() * sc), false, forest_col)
	draw_rect(Rect2(0, ground_y, w, h - ground_y), forest_col)
	# a vila na frente, com a brasa acesa
	var ink := Color("07050c").lerp(Color("1c2618"), lit * 0.8)
	var vx := w / 2.0 - cam() * 0.25
	var front := floorf(h * 0.9 / px) * px
	var glow := (1.0 + 0.06 * sin(t * 1.3)) * (0.5 + 0.5 * night)
	for r in range(20, 0, -1):
		draw_circle(Vector2(vx, front - 30.0), 11.0 * r * glow * (h / 360.0), Color(1.0, 0.45, 0.12, 0.012 + 0.006 * night))
	for sk in SKYLINE:
		var id: String = sk[0]
		if Db.scenery.has(id):
			var sc := h / 360.0
			var tx := Db.tex("scenery/" + id)
			var at := Vector2(vx + sk[1] * sc, front) - Vector2(Db.scenery[id].x, Db.scenery[id].y) * sc
			draw_texture_rect(tx, Rect2(at.floor(), tx.get_size() * sc), false, ink)
	# morro da frente: ondula um pouco e vai até a borda
	var x2 := 0.0
	while x2 < w:
		var u := (x2 + cam()) * 0.01
		var top := floorf((front - 6.0 * absf(sin(u)) * (h / 360.0) - 4.0) / px) * px
		draw_rect(Rect2(x2, top, px * 2.0, h - top), ink)
		x2 += px * 2.0
	# janelas acesas à noite
	for k in 9:
		var wx := floorf(vx + ((k - 4) * 62.0 + sin(k * 7.0) * 14.0) * h / 360.0)
		var flicker := 0.5 + 0.5 * sin(t * 2.6 + k * 1.9)
		draw_rect(Rect2(wx, front - (26.0 + (k % 3) * 12.0) * h / 360.0, px, px * 1.5), Color(1.0, 0.7, 0.25, (0.25 + 0.55 * flicker) * (0.3 + 0.7 * night)))
	# vaga-lumes à noite, brasas sempre
	for f in flies:
		var a: float = night * (0.4 + 0.6 * sin(t * 2.0 + f[2]))
		if a > 0.05:
			var p := Vector2(fposmod(f[0] * w + sin(t * 0.4 + f[2]) * 30.0 - cam() * 0.8, w), f[1] * h + sin(t * 0.9 + f[2] * 2.0) * 8.0)
			draw_rect(Rect2((p / px).floor() * px, Vector2(px, px)), Color(0.85, 1.0, 0.5, a))
	for e in embers:
		var y: float = fposmod(e[1] * h - t * e[2], h + 10.0)
		var x3: float = e[0] * w + sin(t * 0.8 + e[4]) * 6.0
		var k2: float = clampf(1.0 - y / h, 0.0, 1.0)
		draw_rect(Rect2(floorf(x3), floorf(y), e[3], e[3]), Color(1.0, 0.55 + 0.15 * sin(t * 3.0 + e[4]), 0.18, (0.3 + 0.6 * (1.0 - k2)) * (0.4 + 0.6 * night)))
	if show_title:
		draw_title()
	for i in 8:
		draw_rect(Rect2(0, h - 5.0 * (8 - i), w, 5.0 * (8 - i)), Color(0, 0, 0, 0.05))

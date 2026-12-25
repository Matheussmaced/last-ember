## Camada de cima da partida do Guardião: o clima da região (chuva, neblina, neve, brasas no ar, noite com
## luzes, vento) e as marcas das torres desligadas (fumaça, gelo, raízes) com o tempo que falta.
## Só existe com tela; a regra do clima fica em GuardiaoMaps.adjust_tower/speed_mul.
class_name GuardiaoOverlay
extends Node2D

var g: Guardiao
var mods: Array = []
var light: Texture2D
var glow: Node2D ## luzes somadas por cima da noite
var t := 0.0

func _init(guard: Guardiao) -> void:
	g = guard
	mods = guard.map_def.get("mods", [])
	z_index = 50
	light = load("res://assets/light.png")
	if "noite" in mods:
		glow = Node2D.new()
		glow.z_index = 1
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		glow.draw.connect(_draw_glow)
		add_child(glow)

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if glow:
		glow.queue_redraw()

## Retângulo do mundo que aparece na tela.
func _view() -> Rect2:
	var cam := g.camera
	var size := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size / 2.0, size).grow(40.0)

static func _h(i: int, k: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453, 1.0)

func _draw() -> void:
	var v := _view()
	for m in mods:
		match String(m):
			"chuva":
				draw_rect(v, Color(0.25, 0.32, 0.45, 0.12))
				for i in 160:
					var p := v.position + Vector2(_h(i, 1) * v.size.x, fposmod(_h(i, 2) * v.size.y + t * 520.0 * (0.8 + 0.4 * _h(i, 3)), v.size.y))
					draw_line(p, p + Vector2(-4, 13), Color(0.72, 0.82, 1.0, 0.38), 1.0)
			"neblina":
				for i in 16:
					var p := v.position + Vector2(fposmod(_h(i, 4) * v.size.x + t * (10.0 + 8.0 * _h(i, 5)), v.size.x), _h(i, 6) * v.size.y)
					var s := 260.0 + 220.0 * _h(i, 7)
					draw_texture_rect(light, Rect2(p - Vector2(s, s * 0.5) / 2.0, Vector2(s, s * 0.5)), false, Color(0.86, 0.89, 0.93, 0.32))
				draw_rect(v, Color(0.8, 0.84, 0.9, 0.1))
			"gelo":
				for i in 110:
					var p := v.position + Vector2(fposmod(_h(i, 8) * v.size.x + sin(t + i) * 14.0, v.size.x), fposmod(_h(i, 9) * v.size.y + t * 46.0 * (0.6 + _h(i, 10)), v.size.y))
					draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 1, 1, 0.75))
			"calor":
				draw_rect(v, Color(0.9, 0.35, 0.1, 0.06))
				for i in 70:
					var life := fposmod(t * (0.25 + 0.2 * _h(i, 11)) + _h(i, 12), 1.0)
					var p := v.position + Vector2(_h(i, 13) * v.size.x + sin(t * 2.0 + i) * 10.0, v.size.y * (1.0 - life))
					draw_rect(Rect2(p, Vector2(2, 2)), Color(1.0, 0.6 + 0.3 * _h(i, 14), 0.2, 0.8 * (1.0 - life)))
			"noite":
				draw_rect(v, Color(0.04, 0.05, 0.14, 0.42))
			"ventania":
				for i in 46:
					var p := v.position + Vector2(fposmod(_h(i, 15) * v.size.x + t * 420.0 * (0.7 + 0.5 * _h(i, 16)), v.size.x), _h(i, 17) * v.size.y)
					draw_line(p, p + Vector2(26 + 20 * _h(i, 18), 3), Color(0.92, 0.95, 1.0, 0.28), 1.0)
					if i % 5 == 0:
						draw_rect(Rect2(p + Vector2(30, 2 + sin(t * 8.0 + i) * 3.0), Vector2(3, 2)), Color("8ab04a"))
	# torres desligadas: marca por cima e o tempo que falta
	for c in g.towers:
		var tw: Dictionary = g.towers[c]
		if float(tw.get("off", 0.0)) <= 0.0:
			continue
		var at := Iso.to_screen(g.center(c)) + Vector2(0, -72)
		var kind: String = tw.get("off_kind", "fumaca")
		var col := Color("b0b0b8") if kind == "fumaca" else (Color("dff4ff") if kind == "gelo" else Color("8acf5a"))
		for k in 4:
			var a := t * 2.0 + k * TAU / 4.0
			var p := at + Vector2(cos(a) * 14.0, sin(a) * 6.0 + 20.0)
			if kind == "fumaca":
				draw_circle(p + Vector2(0, -fposmod(t * 12.0 + k * 5.0, 18.0)), 5.0, Color(col, 0.6))
			elif kind == "gelo":
				draw_rect(Rect2(p - Vector2(2, 4), Vector2(4, 8)), Color(col, 0.9))
			else:
				draw_line(p + Vector2(0, 30), p, Color(col, 0.9), 2.0)
		var left := float(tw.off) / maxf(0.1, float(tw.get("off_max", tw.off)))
		draw_arc(at, 9.0, -PI / 2.0, -PI / 2.0 + TAU * left, 20, col, 3.0)
		draw_arc(at, 9.0, 0, TAU, 20, Color(0, 0, 0, 0.35), 1.0)

## Noite: a Brasa, as torres e a lava acendem pontos de luz.
func _draw_glow() -> void:
	var core := Iso.to_screen(g.core) + Vector2(0, -20)
	var pulse := 0.85 + 0.15 * sin(t * 2.0)
	glow.draw_texture_rect(light, Rect2(core - Vector2(210, 110) * pulse, Vector2(420, 220) * pulse), false, Color(0.55, 0.35, 0.7, 0.55))
	for c in g.towers:
		var p := Iso.to_screen(g.center(c)) + Vector2(0, -30)
		glow.draw_texture_rect(light, Rect2(p - Vector2(80, 44), Vector2(160, 88)), false, Color(0.55, 0.42, 0.22, 0.42))
	for f in g.foes:
		if f.e.data.boss and f.e.visible:
			glow.draw_texture_rect(light, Rect2(f.e.position - Vector2(60, 50), Vector2(120, 70)), false, Color(0.6, 0.15, 0.1, 0.45))
	for z in g.map_def.get("zones", []):
		if z[0] == "lava":
			var r: Rect2i = z[1]
			var mid := Iso.to_screen(Vector2(r.position) + Vector2(r.size) / 2.0 + Vector2(Guardiao.PAD, Guardiao.PAD))
			var s := float(r.size.x + r.size.y) * 34.0
			glow.draw_texture_rect(light, Rect2(mid - Vector2(s, s * 0.5) / 2.0, Vector2(s, s * 0.5)), false, Color(0.7, 0.3, 0.05, 0.5))

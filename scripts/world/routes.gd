## Mostra no chão por onde os monstros da noite vão chegar: entrada de cada lado e o caminho até a vila.
class_name Routes
extends Node2D

var world: World
var paths: Array = [] ## {"side": nome, "points": PackedVector2Array em grade, "village": Village}
var timer := 0.0
var t := 0.0

func _init(w: World) -> void:
	world = w
	z_index = 50
	visible = false

func toggle(on: bool) -> void:
	visible = on
	if on:
		rebuild()

## Refaz os caminhos com as construções atuais: muralhas e torres mudam a rota.
func rebuild() -> void:
	timer = 1.0
	paths.clear()
	var plan: Dictionary = world.waves.plan if world.waves.running else WaveManager.make_plan(Game.wave)
	for v in world.villages.list:
		if not v.standing():
			continue
		if v.flow_dirty or not v.flow.ready:
			world.villages.update_flow(v, true)
		for side in plan.sides:
			var start := world.villages.spawn_point(v, WaveManager.SIDES[side])
			var points := PackedVector2Array([start])
			var c := Vector2i(start)
			for k in 160:
				var next: Vector2i = v.flow.next_cell(c)
				if next == c:
					break
				c = next
				points.append(Vector2(c) + Vector2(0.5, 0.5))
			paths.append({"side": side, "points": points, "village": v})
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	timer -= delta
	if timer <= 0.0:
		rebuild()
	else:
		queue_redraw()

func _draw() -> void:
	var red := Color(1.0, 0.3, 0.22, 0.85)
	var font := ThemeDB.fallback_font
	for p in paths:
		var screen := PackedVector2Array()
		for g in p.points:
			screen.append(Iso.to_screen(g))
		if screen.size() < 2:
			continue
		draw_polyline(screen, Color(0.12, 0.05, 0.08, 0.6), 7.0)
		draw_polyline(screen, Color(1.0, 0.3, 0.22, 0.35), 3.0)
		# setas que correm no sentido dos monstros
		var walked := fposmod(t * 26.0, 34.0)
		for i in screen.size() - 1:
			var a := screen[i]
			var b := screen[i + 1]
			var length := a.distance_to(b)
			var dir := (b - a) / maxf(0.01, length)
			while walked < length:
				var at := a + dir * walked
				var side := Vector2(-dir.y, dir.x)
				draw_polyline(PackedVector2Array([at - dir * 6.0 + side * 7.0, at, at - dir * 6.0 - side * 7.0]), red, 4.0)
				walked += 34.0
			walked -= length
		var start := screen[0]
		var pulse := 1.0 + 0.15 * sin(t * 5.0)
		draw_circle(start, 13.0 * pulse, Color(0.12, 0.05, 0.08, 0.9))
		draw_circle(start, 10.0 * pulse, red)
		draw_string(font, start + Vector2(-3, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		draw_string_outline(font, start + Vector2(-20, -18), str(p.side), HORIZONTAL_ALIGNMENT_CENTER, 40, 14, 5, Color("1d1622"))
		draw_string(font, start + Vector2(-20, -18), str(p.side), HORIZONTAL_ALIGNMENT_CENTER, 40, 14, Color("ffd0c0"))

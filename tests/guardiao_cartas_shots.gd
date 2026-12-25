## Fotos das cartas e poderes do Guardião: arsenal (baralho e poderes), resumo no quadro da região e a
## partida com zonas, muralha, guardiões, meteoro, raios, mira e a barra de poderes.
## godot --path . --resolution 1280x720 res://tests/guardiao_cartas_shots.tscn -- <pasta de saída> cartas
extends "res://tests/shots.gd"

func _cartas() -> void:
	GuardiaoData.path = "user://guardiao_shots_cartas.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	GuardiaoData.load_progress()
	GuardiaoData.progress.brasas = 30
	GuardiaoData.progress.stars = {"vale_0": 3, "vale_1": 3, "vale_2": 2, "passo_0": 3, "passo_1": 2}
	GuardiaoData.progress.baralho = {"deck": ["flechas", "rio", "raizes", "meteoro", "muralha", "guardioes", "portal", "sobrecarga"],
		"powers": ["fogo", "raio"], "lv": {"fogo": 2}}
	GuardiaoData.save_progress()
	Panels.guard_tab = "arsenal"
	GuardiaoArsenal.sel = "meteoro"
	main.ui.open("guardiao")
	await shot("c1_arsenal")
	GuardiaoArsenal.sel = "p:fogo"
	main.ui.open("guardiao")
	await shot("c2_arsenal_poder")
	GuardiaoArsenal.sel = "tempestade"
	main.ui.open("guardiao")
	await shot("c3_arsenal_trancada")
	Panels.guard_tab = "mapas"
	main.ui.open("guardiao")
	await shot("c4_mapas_resumo")
	main.start_guardiao("vale", 1, false)
	var g: Guardiao = main.guard
	main.guard_hud.overlay.queue_free()
	main.guard_hud.overlay = null
	g.paused = true
	g.gold = 2400
	var spots := []
	for y in GuardiaoData.N:
		for x in GuardiaoData.N:
			var c := Vector2i(x + Guardiao.PAD, y + Guardiao.PAD)
			if g.can_build(c) and g.road_dist(g.center(c)) < 2.8:
				spots.append(c)
	var kinds := GuardiaoData.TOWER_ORDER
	for k in mini(10, spots.size()):
		var c: Vector2i = spots[(k * 37) % spots.size()]
		if g.build(c, kinds[k % kinds.size()]):
			for u in k % 3: g.upgrade(c)
	for wv in 4:
		g.call_wave()
		while not g.queue.is_empty():
			g.step(0.05)
	for i in 40: g.step(0.05)
	# cartas novas na mão e efeitos em volta do monstro da frente
	g.crystals = 6
	var m := g.magic
	var front: Dictionary = {}
	for f in g.foes:
		if g.live(f) and (front.is_empty() or f.k > front.k):
			front = f
	var r: int = front.r if not front.is_empty() else 0
	var d0: float = front.d if not front.is_empty() else 30.0
	var along := func(dd: float) -> Vector2: return g._along(g.routes[r], clampf(dd, 1.0, g.route_len[r] - 3.0))
	m.play("raizes", along.call(d0 - 4.0), 2)
	m.play("chuva_brasas", along.call(d0 - 9.0), 3)
	m.play("marca", along.call(d0 - 1.0), 2)
	m.play("portal", along.call(d0 + 3.0), 3)
	m.play("muralha", along.call(d0 + 7.0), 3)
	m.play("guardioes", along.call(d0 + 11.0), 4)
	m.play("escudo", Vector2.INF, 3)
	m.play("sobrecarga", g.center(g.towers.keys()[0]), 1)
	m.powers[0].cd = 22.0
	for i in 8: g.step(0.05)
	m.play("meteoro", along.call(d0 - 6.0), 4)
	m.timers.tempestade = 3.0
	for i in 9: g.step(0.05)
	g.zoom_i = 3
	g._apply_zoom()
	g.camera.position = Iso.to_screen(along.call(d0 + 2.0)) + Vector2(0, -20)
	g._clamp_camera()
	g.hand = ["meteoro", "eco", "pacto", "pergaminho"]
	g.changed.emit()
	main.guard_hud.refresh()
	await shot("c5_partida_efeitos")
	# mira de uma carta de estrada com o mouse em cima da rota
	m.zones.clear()
	m.meteors.clear()
	g.hand = ["muralha", "raizes", "tempestade", "forja"]
	g.play_card(0)
	var target: Vector2 = along.call(d0 + 5.0)
	var vp := get_viewport()
	var screen: Vector2 = vp.get_canvas_transform() * Iso.to_screen(target)
	vp.warp_mouse(screen)
	main.guard_hud.refresh()
	await shot("c6_mira_muralha", 20)
	m.cancel_aim()
	m.timers.forja = 6.0
	m.timers.martelo = 5.0
	var alive: Array = g.foes.filter(func(f): return g.live(f))
	if not alive.is_empty():
		m.cast_power(1, alive[0].e.grid_pos) # Lança de Luz no da frente
	g.paused = false
	for i in 6: await get_tree().process_frame
	g.paused = true
	await shot("c7_forja_poderes")

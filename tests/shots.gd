## Abre o jogo de verdade e salva capturas de tela para conferência visual.
## godot --path . --resolution 1280x720 res://tests/shots.tscn -- <pasta de saída> <menu|vila|janelas|mundo>
extends Node

var out := ""
var main: Node
var w: World

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.saver.path = "user://shots_%s.json" % args[1]
	Game.saver.erase()
	Game.settings.merge({"fullscreen": false, "show_hints": false, "edge_pan": false, "zoom": 0, "day_seconds": 300}, true)
	main = load("res://scenes/main.tscn").instantiate()
	main.skip_intro = true
	add_child(main)
	await call("_" + args[1])
	Game.saver.erase()
	get_tree().quit()

func shot(name: String, frames := 12) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))

func start(cls := "guerreiro") -> void:
	Game.look = HeroClass.clean({"class": cls, "name": "Aldren", "cloth": "3a6fc8" if cls == "guerreiro" else "original"})
	main.seed_text = "1207"
	main.start_game(false)
	w = main.world

func grow(level: int) -> void:
	w.villages.capital().hall.level = level
	w.villages.capital().hall.refresh()
	Game.stock.amounts = {"wood": 900, "stone": 900, "iron": 190, "food": 390, "gold": 190}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for id in ["house", "house", "barracks", "farm", "archer_tower", "sawmill", "house", "blacksmith", "mage_tower", "house", "cannon_tower", "warehouse", "temple", "quarry", "house", "archer_tower", "house"]:
		for k in 400:
			var c := World.START_HALL + Vector2i(rng.randi_range(-13, 13), rng.randi_range(-13, 13))
			var d: BuildingData = Db.buildings[id]
			var gap := true
			for y in range(-1, d.size + 1):
				for x in range(-1, d.size + 1):
					gap = gap and not w.buildings.occupied.has(c + Vector2i(x, y))
			if gap and w.buildings.placement_error(d, c) == "":
				w.buildings.add(d, c, level)
				break
	for k in 12:
		w.units.spawn("villager", w.free_near(World.START_HALL + Vector2i(k % 6 - 2, 5)), w.villages.capital())
	for k in 8:
		w.units.spawn(["guerreiro", "arqueiro", "mago", "sacerdote"][k % 4], w.free_near(World.START_HALL + Vector2i(k, 8)), w.villages.capital())
	var v := w.units.idle_villagers()
	for k in v.size():
		w.units.assign(["wood", "food", "stone", "wood", "gold"][k % 5], [v[k]])

func _menu() -> void:
	await shot("01_menu", 20)
	main.ui.open("create")
	await shot("02_criar")
	Panels.draft = {"class": "guerreira", "name": "Lia", "cloth": "4f9a3a", "hair": "c83a28", "skin": "c88a5c"}
	main.ui.open("create")
	await shot("03_criar2")

func _vila() -> void:
	start()
	for i in 200: w.step(0.05)
	await shot("10_inicio", 20)
	grow(4)
	for i in 260: w.step(0.05)
	w.select_units(w.units.list.filter(func(u): return u.data.civilian).slice(0, 5))
	await shot("11_vila")
	w.select_building(w.buildings.list.filter(func(b): return b.data.id == "barracks")[0])
	main.change_zoom(1)
	await shot("12_quartel")
	main.change_zoom(-1)
	w.select_building(null)
	Game.wave = 15
	w.start_night()
	for i in 500:
		w.step(0.05)
	await shot("13_noite")

func _janelas() -> void:
	start("mago")
	grow(7)
	Game.stats.gain_xp(900)
	for i in 100: w.step(0.05)
	for p in ["build", "inventory", "character", "talents", "village", "prepare", "map", "help", "settings"]:
		main.ui.open(p)
		await shot("20_" + p, 6)
		main.ui.close()

func _mundo() -> void:
	start("arqueiro")
	for i in range(1, 9):
		w.exploration.reveal(Vector2(w.map.spots[i]), 40.0)
	for i in [6, 5, 8, 4, 3]:
		w.move_camera(Iso.to_screen(Vector2(w.map.spots[i]) + Vector2(6, 12)))
		await shot("30_regiao_%d" % i)
	w.exploration.reveal(Vector2(90, 235), 30.0)
	w.move_camera(Iso.to_screen(Vector2(90, 246)))
	await shot("31_borda")
	w.move_camera(Iso.to_screen(Vector2(w.map.pois[10].cell)))
	await shot("32_local")

## Mede quadros por segundo numa noite cheia, sem limite de vsync.
func _fps() -> void:
	start()
	grow(6)
	w.villages.capital().hall.level = 8
	for k in 40:
		w.units.spawn("guerreiro" if k % 2 else "arqueiro", w.free_near(World.START_HALL + Vector2i(k % 10 - 3, 9)), w.villages.capital())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for phase in ["dia", "noite"]:
		if phase == "noite":
			Game.wave = 20
			w.start_night()
			for i in 300: w.step(0.05)
		var worst := 0
		var t0 := Time.get_ticks_usec()
		var prev := t0
		var n := 0
		while Time.get_ticks_usec() - t0 < 8000000:
			await get_tree().process_frame
			n += 1
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - prev)
			prev = now
		print("FPS %s: %.0f quadros/s, pior quadro %.1f ms, %d unidades, %d monstros" % [phase, n / 8.0, worst / 1000.0, w.units.list.size(), w.enemies.active.size()])

## Tira de quadros: cada linha é uma animação, para conferir o movimento.
func _anim() -> void:
	Game.settings.zoom = 4
	start()
	for i in 6: w.step(0.05)
	var strip := Image.create(1440, 1520, false, Image.FORMAT_RGBA8)
	var row := 0
	var h := w.units.hero
	var home := w.free_near(World.START_HALL + Vector2i(3, 9))
	w.set_process(false)
	for spec in [["hero", Vector2(1, 1)], ["hero", Vector2(-1, -1)], ["hero_aim", Vector2(1, 1)], ["strike", Vector2(1, 0)], ["sit", Vector2(1, 0)], ["wood", Vector2(1, 0)], ["stone", Vector2(1, 0)], ["orc", Vector2(1, 0)]]:
		for u in w.units.list: u.visible = false
		var u: Node2D = h
		if spec[0] in ["wood", "stone"]:
			u = w.units.list[1]
			u.set_sheet(Unit.TOOL_SHEET[spec[0]])
			u.working = true
		elif spec[0] == "orc":
			u = w.enemies.spawn("orc", Vector2(home))
		u.visible = true
		u.position = Iso.to_screen(Vector2(home))
		h.pose = "sit" if spec[0] == "sit" else ""
		h.aim = Vector2(-1, 1) if spec[0] == "hero_aim" else Vector2.ZERO
		if spec[0] != "orc": u.facing = spec[1]
		for k in 8:
			if spec[0] in ["hero", "hero_aim", "orc"]:
				u.moving = true
			else:
				u.moving = false
			if spec[0] == "strike" and k == 0: u.strike = Unit.STRIKE
			for q in (3 if spec[0] == "strike" else (8 if spec[0] in ["wood", "stone"] else 3)):
				if u.moving: u.position += Iso.to_screen(spec[1]).normalized() * 1.15
				u.animate(0.0167)
			w.cam_pos = u.position
			w._update_view()
			w.camera.force_update_scroll()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			strip.blit_rect(img, Rect2i(560, 200, 180, 190), Vector2i(k * 180, row * 190))
		if spec[0] == "orc": w.enemies.release(u)
		row += 1
	strip.save_png(out.path_join("anim.png"))

## Atividades novas: conversa, barraca, pesca, vila desenvolvida e janelas do progresso.
func _novidades() -> void:
	Game.settings.zoom = 3
	start("guerreiro")
	grow(5)
	var h := w.units.hero
	var v := w.villages.capital()
	for i in 60: w.step(0.05)
	w.set_process(false)
	var folk := w.units.list.filter(func(u): return u.data.civilian)
	for k in 4:
		folk[k].clear_orders()
		folk[k].grid_pos = Vector2(World.START_HALL) + Vector2(1.5 + k * 1.1, 7.5 + (k % 2) * 0.9)
		folk[k].position = Iso.to_screen(folk[k].grid_pos)
	h.grid_pos = Vector2(World.START_HALL) + Vector2(2.6, 8.8)
	h.position = Iso.to_screen(h.grid_pos)
	w.step(0.02)
	w.actions.talk(folk[1])
	folk[3].pose = "sit"
	for k in 10: w.step(0.02)
	await _look("40_conversa", h.position)
	h.grid_pos = Vector2(w.free_near(World.START_HALL + Vector2i(14, 14))) + Vector2(0.5, 0.5)
	h.position = Iso.to_screen(h.grid_pos)
	w.step(0.02)
	print("ACAMPAR ", w.actions.camp())
	for k in 20: w.step(0.05)
	await _look("41_barraca", h.position)
	w.actions.stop()
	var c := Vector2i(-1, -1)
	for k in range(4, 60):
		for y in range(-k, k + 1):
			for x in [-k, k]:
				var q: Vector2i = World.START_HALL + Vector2i(x, y)
				if c.x < 0 and not w.is_solid(q) and w.map.tile(q) != MapGenerator.T.WATER and w.map.tile(q + Vector2i(1, 0)) == MapGenerator.T.WATER and w.map.tile(q + Vector2i(3, 0)) == MapGenerator.T.WATER:
					c = q
	h.grid_pos = Vector2(c) + Vector2(0.5, 0.5)
	h.position = Iso.to_screen(h.grid_pos)
	w.exploration.reveal(h.grid_pos, 14.0)
	w.step(0.02)
	print("PESCAR ", w.actions.fish(), " margem ", c, " herói ", h.grid_pos, " tela ", h.position, " esperado ", Iso.to_screen(h.grid_pos), " boia ", Iso.to_grid(w.actions.spot))
	for k in 400:
		w.step(0.02)
		if k == 60: await _look("42_pesca", h.position)
		if w.actions.biting: break
	for k in 5: w.step(0.02)
	await _look("43_fisgou", h.position)
	w.interact()
	for k in 12: w.step(0.02)
	await _look("44_peixe", h.position)
	w.actions.stop()
	for id in ["tavern", "market", "barracks", "house", "house"]:
		for k in range(4, 14):
			var done := false
			for a in 24:
				var q := World.START_HALL + Vector2i(Vector2.from_angle(a * TAU / 24.0) * k)
				if w.buildings.placement_error(Db.buildings[id], q) == "":
					w.buildings.add(Db.buildings[id], q, 4)
					done = true
					break
			if done: break
	v.stage = 4
	v.mood = 72.0
	w.villages.decorate_stage(v)
	w.villages.recount()
	Game.settings.zoom = 0
	main.apply_zoom() if main.has_method("apply_zoom") else null
	for k in 40: w.step(0.05)
	await _look("45_vila", v.hall.position + Vector2(0, 40))
	for b in w.buildings.list:
		if b.data.id in ["tavern", "market"]:
			w.select_building(b)
			await _look("46_" + b.data.id, b.position)
	w.select_building(null)
	w.life.ask_timer = 0.0
	for k in 3:
		w.life._new_request()
	for t in ["Progresso", "Pedidos", "Marcos"]:
		Panels.tab = t
		main.ui.open("village")
		await shot("47_" + t.to_lower(), 4)
	main.ui.close()

func _look(name: String, at: Vector2) -> void:
	w.cam_pos = at
	w._update_view()
	w.camera.force_update_scroll()
	w.fx.queue_redraw()
	w.actions.queue_redraw()
	await shot(name, 3)

## Passada de cada personagem (4 quadros de frente, 4 de costas) e dos monstros bípedes.
func _elenco() -> void:
	Game.settings.zoom = 3
	start()
	for i in 6: w.step(0.05)
	w.set_process(false)
	var home := Iso.to_screen(Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))))
	var people := ["campones", "padrao", "aventureiro", "cacador", "construtor", "lenhador", "minerador"]
	var foes := ["goblin", "skeleton", "zombie", "dark_mage", "lich", "golem", "orc_king"].filter(func(x): return Db.enemies.has(x))
	var strip := Image.create(8 * 110, (people.size() + foes.size()) * 110, false, Image.FORMAT_RGBA8)
	for u in w.units.list: u.visible = false
	var row := 0
	for id in people + foes:
		var foe: bool = id in foes
		var u: Node2D = w.enemies.spawn(id, Iso.to_grid(home)) if foe else w.units.list[1]
		if not foe:
			u.set_sheet(id)
			u.carry = 0.0
		u.visible = true
		for k in 8:
			if k % 4 == 0: u.position = home
			var dir := Vector2(1, 0.5) if k < 4 else Vector2(-1, -0.5)
			if foe: u.strike = 0.0
			else: u.facing = Iso.to_grid(dir)
			u.moving = true
			for q in 5:
				u.position += dir.normalized() * 1.25
				u.animate(0.0167)
			w.cam_pos = u.position
			w._update_view()
			w.camera.force_update_scroll()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			strip.blit_rect(get_viewport().get_texture().get_image(), Rect2i(585, 265, 110, 110), Vector2i(k * 110, row * 110))
		if foe: w.enemies.release(u)
		row += 1
	strip.save_png(out.path_join("elenco.png"))

## Trabalho e caminhada de perto: confere ferramenta na mão e costas.
func _trabalho() -> void:
	Game.settings.zoom = 3
	start()
	for i in 6: w.step(0.05)
	w.set_process(false)
	var home := Iso.to_screen(Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))))
	for u in w.units.list: u.visible = false
	var specs := [["lenhador", "wood"], ["minerador", "stone"], ["construtor", "build"], ["campones", "farm"]]
	for c in HeroClass.ORDER: specs.append([c, "up"])
	for c in HeroClass.ORDER: specs.append([c, "wood"])
	for c in ["guerreiro", "guerreira", "assassino"]: specs.append([c, "strike"])
	specs.append(["guerreiro", "fish"])
	specs.append(["guerreiro", "sit"])
	specs.append(["guerreiro", "north"])
	specs = specs.slice(0, 12) + specs.slice(16)
	var strip := Image.create(12 * 170, 13 * 150, false, Image.FORMAT_RGBA8)
	var row := 0
	for spec in specs:
		var hero: bool = spec[0] in HeroClass.ORDER
		var u: Unit = w.units.hero if hero else w.units.list[1]
		if hero:
			Game.look = HeroClass.clean({"class": spec[0], "visual": 11})
			u.dress_hero()
		else: u.set_sheet(spec[0])
		w.units.hero.visible = hero
		w.units.list[1].visible = not hero
		u.position = home
		u.aim = Vector2.ZERO
		u.pose = spec[1] if spec[1] in ["fish", "sit"] else ""
		u.working = spec[1] in ["wood", "stone", "build", "farm"]
		u.job = {"build": Unit.Job.BUILD, "farm": Unit.Job.FARM}.get(spec[1], Unit.Job.GATHER)
		u.res_kind = {"build": "", "farm": "food"}.get(spec[1], spec[1])
		var dir := {"up": Vector2(0.9, -0.45), "north": Vector2(0, -1)}.get(spec[1], Vector2(1, 0.4)) as Vector2
		u.facing = Iso.to_grid(dir)
		u.moving = spec[1] in ["up", "north"]
		u.anim = 0.0
		u.strike = Unit.STRIKE if spec[1] == "strike" else 0.0
		for k in 6:
			for q in (11 if u.working else (4 if spec[1] == "strike" else 5)):
				if u.moving: u.position += dir.normalized() * 1.2
				u.animate(0.0167)
			w.cam_pos = u.position
			w._update_view()
			w.camera.force_update_scroll()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			strip.blit_rect(get_viewport().get_texture().get_image(), Rect2i(565, 240, 170, 150), Vector2i(k * 170 + (row / 13) * 1020, (row % 13) * 150))
		row += 1
	strip.save_png(out.path_join("trabalho.png"))

## Capturas das novidades: criação, andar, montaria e rotas.
func _reino() -> void:
	Game.settings.zoom = 3
	Game.look = HeroClass.clean({"name": "Aldren"})
	main.seed_text = "1207"
	main.ui.open("create")
	await shot("60_criar")
	main.start_game(false)
	w = main.world
	for i in 6: w.step(0.05)
	var h := w.units.hero
	h.grid_pos = Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))) + Vector2(0.5, 0.5)
	h.position = Iso.to_screen(h.grid_pos)
	w.cam_pos = h.position
	await shot("61_boneco")
	w.set_process(false)
	for c in h.get_parent().get_children():
		if c != h and c is CanvasItem: c.visible = false
	var sheet := Image.create(8 * 110, 6 * 130, false, Image.FORMAT_RGBA8)
	var row := 0
	for spec in [[{}, Vector2(1, 0.45)], [{"visual": 7}, Vector2(0.9, -0.5)], [{"visual": 12}, Vector2(0.05, 1)], ["guerreiro", Vector2(1, 0.45)], ["guerreira", Vector2(-1, -0.45)], ["assassino", Vector2(1, 0.2)]]:
		var u := h
		if spec[0] is Dictionary:
			Game.look = HeroClass.clean(spec[0])
			h.dress_hero()
		else:
			h.set_sheet(spec[0])
		var dir: Vector2 = spec[1].normalized()
		u.aim = Vector2.ZERO
		for k in 8:
			for q in 4:
				u.facing = Iso.to_grid(dir)
				u.moving = true
				u.position += dir * 1.1
				u.animate(0.0167)
			w.cam_pos = u.position
			w._update_view()
			w.camera.force_update_scroll()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			sheet.blit_rect(get_viewport().get_texture().get_image(), Rect2i(585, 250, 110, 130), Vector2i(k * 110, row * 130))
		row += 1
	sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out.path_join("andar.png"))

func _cavalo() -> void:
	Game.settings.zoom = 3
	Game.look = HeroClass.clean({"name": "Aldren", "visual": 0})
	main.seed_text = "1207"
	main.start_game(false)
	w = main.world
	for i in 6: w.step(0.05)
	var h := w.units.hero
	h.grid_pos = Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))) + Vector2(0.5, 0.5)
	h.position = Iso.to_screen(h.grid_pos)
	w.set_process(false)
	for c in h.get_parent().get_children():
		if c != h and c is CanvasItem: c.visible = false
	Game.riding = true
	var sheet := Image.create(8 * 170, 3 * 230, false, Image.FORMAT_RGBA8)
	for tier in 3:
		Game.mount = tier + 1
		for k in 8:
			var dir := (Vector2.from_angle(k * PI / 4.0) * Vector2(1.0, 0.5)).normalized()
			for q in 7:
				h.moving = true
				h.position += dir * 1.6
				h.animate(0.03)
			w.cam_pos = h.position
			w._update_view()
			w.camera.force_update_scroll()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			sheet.blit_rect(get_viewport().get_texture().get_image(), Rect2i(555, 150, 170, 230), Vector2i(k * 170, tier * 230))
	sheet.save_png(out.path_join("montado.png"))

func _batalha() -> void:
	Game.settings.zoom = 1
	Game.look = HeroClass.clean({"name": "Aldren"})
	main.seed_text = "1207"
	main.start_game(false)
	w = main.world
	grow(5)
	Game.stats.level = 9
	for i in 6: w.step(0.05)
	for cls in ["arqueiro", "guerreira", "assassino"]:
		w.champions.promote(cls)
	main.ui.hud.hero_bar.select_all()
	main.ui.open("prepare")
	await shot("70_noite")
	main.ui.close()
	main.ui.toggle_routes()
	for i in 6: w.step(0.05)
	await shot("71_rota")
	Game.settings.zoom = 0
	w.set_zoom(0) if w.has_method("set_zoom") else null
	main.ui.open("help")
	await shot("72_ajuda")

func _carregando() -> void:
	Game.settings.zoom = 0
	Game.look = HeroClass.clean({"name": "Aldren"})
	main.seed_text = "1207"
	main.start_game(false, true)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(1.6).timeout
	await shot("80_carregando", 2)
	await get_tree().create_timer(1.9).timeout
	await shot("81_entrando", 2)
	await get_tree().create_timer(2.5).timeout
	await shot("82_jogo", 2)

func _menu2() -> void:
	await get_tree().create_timer(1.5).timeout
	await shot("90_menu_novo", 2)

## As 18 aparências do explorador coletando (pedra), 6 momentos do golpe cada.
func _coleta() -> void:
	Game.settings.zoom = 3
	start()
	for i in 6: w.step(0.05)
	w.set_process(false)
	var home := Iso.to_screen(Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))))
	for u in w.units.list: u.visible = false
	var u: Unit = w.units.hero
	u.visible = true
	var strip := Image.create(12 * 110, 9 * 120, false, Image.FORMAT_RGBA8)
	for v in 18:
		Game.look = HeroClass.clean({"class": Game.look["class"], "visual": v})
		u.dress_hero()
		u.position = home
		u.aim = Vector2.ZERO
		u.pose = ""
		u.moving = false
		u.working = true
		u.job = Unit.Job.GATHER
		u.res_kind = "stone"
		u.facing = Iso.to_grid(Vector2(1, 0.4))
		u.anim = 0.0
		for k in 6:
			for q in 11:
				u.animate(0.0167)
			w.cam_pos = u.position
			w._update_view()
			w.camera.force_update_scroll()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			strip.blit_rect(get_viewport().get_texture().get_image(), Rect2i(595, 250, 110, 120), Vector2i((v % 2) * 660 + k * 110, (v / 2) * 120))
	strip.save_png(out.path_join("coleta.png"))

## Virada do explorador quadro a quadro: andando para a direita, vira para a esquerda e depois sobe.
func _virada() -> void:
	Game.settings.zoom = 3
	start()
	for i in 6: w.step(0.05)
	w.set_process(false)
	var u: Unit = w.units.hero
	for o in w.units.list: o.visible = o == u
	Game.look = HeroClass.clean({"class": Game.look["class"], "visual": 11})
	u.dress_hero()
	var home := Iso.to_screen(Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))))
	u.position = home
	u.aim = Vector2.ZERO
	u.working = false
	var strip := Image.create(12 * 150, 3 * 170, false, Image.FORMAT_RGBA8)
	var dirs := [Vector2(1, 0.3), Vector2(-1, 0.3), Vector2(0.2, -1)]
	for r in 3:
		var dir: Vector2 = dirs[r]
		for k in 12:
			u.facing = Iso.to_grid(dir)
			u.moving = true
			u.position += dir.normalized() * 1.4
			u.animate(0.0167)
			w.cam_pos = home
			w._update_view()
			w.camera.force_update_scroll()
			await RenderingServer.frame_post_draw
			var c := w.get_viewport().get_screen_transform() * w.get_global_transform_with_canvas() * u.position
			strip.blit_rect(get_viewport().get_texture().get_image(), Rect2i(int(c.x) - 75, int(c.y) - 150, 150, 170), Vector2i(k * 150, r * 170))
	strip.save_png(out.path_join("virada.png"))

## Começo da vila em cada bioma (sementes escolhidas para cair em gelo, deserto, selva e pântano).
func _bioma_gelo() -> void: await _bioma("107")
func _bioma_deserto() -> void: await _bioma("102")
func _bioma_selva() -> void: await _bioma("106")
func _bioma_pantano() -> void: await _bioma("100")
func _bioma(seed: String) -> void:
	Game.look = HeroClass.clean({"class": "guerreiro", "name": "Aldren"})
	main.seed_text = seed
	main.start_game(false)
	w = main.world
	for i in 20: w.step(0.05)
	w.move_camera(Iso.to_screen(Vector2(World.START_HALL) + Vector2(1, 3)))
	await shot("bioma_" + seed, 20)

## Casa selecionada (chamar morador) e aba Prefeitura.
func _prefeitura() -> void:
	start()
	for i in 10: w.step(0.05)
	var house: Building = w.buildings.list.filter(func(b): return b.data.id == "house")[0]
	w.move_camera(house.position)
	w.select_building(house)
	await shot("casa_chamar", 20)
	main.ui.hud.armed = house
	main.ui.hud.selection_key = ""
	await shot("casa_demolir", 10)
	main.ui.hud.armed = null
	w.life.toggle_decree(w.villages.capital(), "taxes")
	Panels.tab = "Prefeitura"
	main.ui.open("village")
	await shot("prefeitura", 20)

## Tela de equipamentos de um herói, com peças de todos os tipos no baú.
func _equipamento() -> void:
	start()
	for i in 10: w.step(0.05)
	var hero: Unit = w.champions.all()[0]
	for k in 14:
		Gear.store(Gear.roll(40.0 + k * 3.0))
	for slot in ["weapon", "helmet", "chest", "ring", "boots"]:
		var g := Gear.roll(60.0)
		while g.slot != slot:
			g = Gear.roll(60.0)
		Gear.store(g)
		w.champions.equip(hero, Game.gear.size() - 1)
	Panels.hero_pick = hero
	Panels.gear_pick = 2
	main.ui.open("heroes")
	await shot("equipamento", 20)

## Arredores da vila antes e depois de vários dias de rebrota natural.
func _rebrota() -> void:
	start()
	for i in 10: w.step(0.05)
	w.move_camera(Iso.to_screen(Vector2(World.START_HALL) + Vector2(1, 3)))
	await shot("rebrota_antes", 15)
	for k in 14:
		w.spread_nodes(6)
	await shot("rebrota_depois", 15)

## HUD limpo: menu, relógio, tarefa e dica, sem nada selecionado.
func _hud() -> void:
	start()
	for i in 10: w.step(0.05)
	w.move_camera(Iso.to_screen(Vector2(World.START_HALL) + Vector2(1, 3)))
	Game.settings.show_hints = true
	main.ui.hud.tip_timer = 0.0
	await shot("hud", 20)
	w.speed = 0
	await shot("hud_pausa", 10)
	w.speed = 1

## Tamanho do HUD: pequeno e grande, mais a tela de configurações.
func _hud_tamanho() -> void:
	start()
	for i in 10: w.step(0.05)
	w.move_camera(Iso.to_screen(Vector2(World.START_HALL) + Vector2(1, 3)))
	for k in [0, 3]:
		Game.settings.hud_size = k
		main.apply_scale()
		await shot("hud_tam_%d" % k, 12)
	Game.settings.hud_size = 2
	main.apply_scale()
	main.ui.open("settings")
	await shot("config", 10)

## Pacote "mundo vivo": cada bioma de dia, ao entardecer e à noite, e a água mais próxima.
## godot ... res://tests/shots.tscn -- <saída> vivo_<semente>
func _vivo(seed: String) -> void:
	Game.look = HeroClass.clean({"class": "guerreiro", "name": "Aldren", "visual": 1})
	main.seed_text = seed
	main.start_game(false)
	w = main.world
	Game.settings.show_hints = false
	for i in 40: w.step(0.05)
	w.exploration.reveal(Vector2(World.START_HALL), 34.0)
	var at := Iso.to_screen(Vector2(World.START_HALL) + Vector2(1, 3))
	w.move_camera(at)
	await shot("vivo_%s_dia" % seed, 30)
	w.time_left = 18.0
	w.step(0.05)
	await shot("vivo_%s_tarde" % seed, 10)
	Game.wave = 3
	w.start_night()
	for i in 300: w.step(0.05)
	w.move_camera(at)
	await shot("vivo_%s_noite" % seed, 30)
	# água mais próxima do Centro
	var best := Vector2i(-1, -1)
	for r in range(4, 34):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var c := World.START_HALL + Vector2i(x, y)
				if best.x < 0 and MapGenerator.inside(c) and w.map.tile(c) == MapGenerator.T.WATER:
					best = c
	if best.x >= 0:
		w.move_camera(Iso.to_screen(Vector2(best)))
		await shot("vivo_%s_agua_noite" % seed, 20)
func _vivo_1207() -> void: await _vivo("1207")
func _vivo_107() -> void: await _vivo("107")
func _vivo_102() -> void: await _vivo("102")
func _vivo_106() -> void: await _vivo("106")
func _vivo_100() -> void: await _vivo("100")

## Os dez chefes lado a lado (quatro antigos e seis novos), andando e golpeando.
func _chefes() -> void:
	start()
	for i in 20: w.step(0.05)
	var ids := ["black_knight", "elder_golem", "lich", "dragon", "slime_king", "spider_queen", "ancient_ent", "hydra", "infernal_minotaur", "frost_titan"]
	var list := []
	for i in ids.size():
		var e: Enemy = w.enemies.spawn(ids[i], Vector2(World.START_HALL) + Vector2(-6 + (i % 5) * 5, 8 + (i / 5) * 6))
		e.moving = true
		list.append(e)
	w.move_camera(Iso.to_screen(Vector2(World.START_HALL) + Vector2(2, 12)))
	main.change_zoom(-1)
	for k in 30:
		for e in list:
			e.position += Vector2(0.6, 0.0)
			e.animate(0.05)
		await get_tree().process_frame
	await shot("chefes_andando", 2)
	for e in list:
		e.strike = 0.3
		e.animate(0.05)
	for k in 8:
		for e in list:
			e.animate(0.05)
		await get_tree().process_frame
	await shot("chefes_golpe", 2)

## Construtor andando e depois martelando, quadro a quadro (para caçar sprite quebrado na troca).
func _troca() -> void:
	Game.settings.zoom = 3
	start()
	for i in 6: w.step(0.05)
	w.set_process(false)
	for u in w.units.list: u.visible = false
	var u: Unit = w.units.list[1]
	u.visible = true
	u.set_sheet("construtor")
	var home := Iso.to_screen(Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))))
	u.position = home
	u.facing = Iso.to_grid(Vector2(1, 0.4))
	var strip := Image.create(8 * 120, 3 * 130, false, Image.FORMAT_RGBA8)
	for k in 24:
		var phase := "andar" if k < 8 else ("parar" if k < 12 else "martelar")
		u.moving = phase == "andar"
		u.working = phase == "martelar"
		u.job = Unit.Job.BUILD if u.working else Unit.Job.MOVE
		u.res_kind = ""
		for q in 5:
			if u.moving: u.position += Vector2(1, 0.4).normalized() * 1.0
			u.animate(0.033)
		w.cam_pos = u.position
		w._update_view()
		w.camera.force_update_scroll()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		strip.blit_rect(get_viewport().get_texture().get_image(), Rect2i(580, 250, 120, 130), Vector2i((k % 8) * 120, (k / 8) * 130))
	strip.save_png(out.path_join("troca.png"))

## Demo: título, criação travada e tela final.
func _demo() -> void:
	Game.demo = true
	main.ui.open("menu")
	await shot("demo_menu", 20)
	Game.look = HeroClass.clean({"name": "Aldren"})
	main.ui.open("create")
	await shot("demo_criar")
	start()
	for i in 6: w.step(0.05)
	Game.wave = Game.DEMO_WAVES + 1
	Game.kills = 214
	Panels.last_report = {"victory": true, "wave": Game.DEMO_WAVES, "kills": 61, "integrity": 0.82, "lost": 0, "fallen": 0, "reward": {}, "xp": 0}
	main.ui.open("demo_end")
	await shot("demo_fim", 10)

## Barras de vida sobre monstros com folhas novas.
func _barras() -> void:
	Game.settings.zoom = 2
	start()
	for i in 6: w.step(0.05)
	w.set_process(false)
	var home := Iso.to_screen(Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))))
	var i := 0
	for id in ["goblin", "orc", "lich", "dragon"]:
		var e: Enemy = w.enemies.spawn(id, Iso.to_grid(home + Vector2(-150 + i * 100, 40)))
		e.hp = e.hp_max * 0.5
		e.animate(0.016)
		e.queue_redraw()
		i += 1
	w.cam_pos = home
	w._update_view()
	await shot("barras", 8)

func _cavalo_azul() -> void:
	Game.settings.zoom = 3
	Game.look = HeroClass.clean({"name": "Aldren", "visual": 1})
	main.seed_text = "1207"
	main.start_game(false)
	w = main.world
	for i in 6: w.step(0.05)
	var h := w.units.hero
	h.grid_pos = Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))) + Vector2(0.5, 0.5)
	h.position = Iso.to_screen(h.grid_pos)
	w.set_process(false)
	for c in h.get_parent().get_children():
		if c != h and c is CanvasItem: c.visible = false
	Game.riding = true
	var sheet := Image.create(8 * 170, 3 * 230, false, Image.FORMAT_RGBA8)
	for tier in 3:
		Game.mount = tier + 1
		for k in 8:
			var dir := (Vector2.from_angle(k * PI / 4.0) * Vector2(1.0, 0.5)).normalized()
			for q in 7:
				h.moving = true
				h.position += dir * 1.6
				h.animate(0.03)
			w.cam_pos = h.position
			w._update_view()
			w.camera.force_update_scroll()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			sheet.blit_rect(get_viewport().get_texture().get_image(), Rect2i(555, 150, 170, 230), Vector2i(k * 170, tier * 230))
	sheet.save_png(out.path_join("montado_azul.png"))

## HUD aberto e com tudo recolhido.
func _hud_recolher() -> void:
	start()
	for i in 10: w.step(0.05)
	Game.settings.hud_folded = []
	main.ui.hud._apply_folds()
	await shot("hud_aberto", 10)
	main.ui.hud.toggle_all_folds()
	await shot("hud_recolhido", 10)
	Game.settings.hud_folded = []
	Game.save_settings()

## 0.8: santuário (apagado e aceso), fim de noite com o gancho e o sonho, e o relógio com o chefe.
func _v08() -> void:
	Game.settings.zoom = 2
	start()
	for i in 6: w.step(0.05)
	var sh := w.shrines
	var c: Vector2i = sh.cells[0]
	w.exploration.reveal(Vector2(c), 12.0)
	w.units.hero.position = Iso.to_screen(Vector2(c) + Vector2(2.5, 2.5))
	w.units.hero.grid_pos = Vector2(c) + Vector2(2.5, 2.5)
	w.cam_pos = Iso.to_screen(Vector2(c))
	await shot("v08_santuario_apagado", 10)
	Game.shrines = [0]
	sh.refresh()
	w.time_left = 20.0
	await shot("v08_santuario_aceso", 300)
	Game.wave = 6
	Game.dreams = []
	Panels.last_report = {"victory": true, "wave": 5, "kills": 74, "integrity": 0.71, "lost": 0, "fallen": 0, "reward": {"gold": 30, "wood": 25, "stone": 16}, "xp": 50, "dream": 0}
	Game.dreams = [0]
	main.ui.open("results")
	await shot("v08_amanhecer", 10)

## Herói nas aparências pedidas, a pé e nos três animais, parado e andando para os 4 lados (uma folha por aparência).
func _personagens() -> void:
	Game.settings.zoom = 3
	Game.look = HeroClass.clean({"name": "Aldren", "visual": 2})
	main.seed_text = "1207"
	main.start_game(false)
	w = main.world
	for i in 6: w.step(0.05)
	var h := w.units.hero
	w.set_process(false)
	for c in h.get_parent().get_children():
		if c != h and c is CanvasItem: c.visible = false
	var dirs := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)]
	for look in [2, 1, 6, 12, 17]:
		Game.look = HeroClass.clean({"name": "Aldren", "visual": look})
		h.dress_hero()
		var sheet := Image.create(5 * 170, 4 * 230, false, Image.FORMAT_RGBA8)
		for tier in 4:
			Game.riding = tier > 0
			Game.mount = tier
			for col in 5:
				h.grid_pos = Vector2(w.free_near(World.START_HALL + Vector2i(3, 9))) + Vector2(0.5, 0.5)
				h.position = Iso.to_screen(h.grid_pos)
				h.last_pos = Vector2.INF
				if col == 0:
					h.moving = false
					for q in 9: h.animate(0.05)
				else:
					var dir: Vector2 = (dirs[col - 1] * Vector2(1.0, 0.5)).normalized()
					h.facing = Iso.to_grid(dir)
					for q in 11:
						h.moving = true
						h.position += dir * 2.6
						h.animate(0.03)
				w.cam_pos = h.position
				w._update_view()
				w.camera.force_update_scroll()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				sheet.blit_rect(get_viewport().get_texture().get_image(), Rect2i(555, 150, 170, 230), Vector2i(col * 170, tier * 230))
		sheet.save_png(out.path_join("look_%02d.png" % look))
	Game.riding = false

var spots_last := []
## Guardião da Brasa: tela de mapas, talentos, história, partida em andamento e resultado.
func _guardiao() -> void:
	GuardiaoData.path = "user://guardiao_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	GuardiaoData.load_progress()
	GuardiaoData.progress.brasas = 14
	GuardiaoData.progress.stars = {"vale_0": 3, "vale_1": 2}
	GuardiaoData.progress.talents = {"a0_s1": 1, "a0_s2": 1, "a0_n1": 1, "r0": 1, "a2_s1": 1}
	GuardiaoData.save_progress()
	main.ui.open("guardiao")
	await shot("g1_mapas")
	Panels.guard_tab = "talentos"
	GuardiaoWeb.selected = "a0_n1"
	main.ui.open("guardiao")
	await shot("g2_talentos")
	Panels.guard_tab = "mapas"
	for pick in [["vale", 1], ["passo", 1], ["dunas", 2]]:
		main.start_guardiao(pick[0], pick[1], false)
		var g: Guardiao = main.guard
		if pick[0] == "vale":
			await shot("g3_historia_" + pick[0])
		main.guard_hud.overlay.queue_free()
		main.guard_hud.overlay = null
		g.paused = true
		g.gold = 2400
		# defesa de exemplo perto das curvas
		var spots := []
		for y in GuardiaoData.N:
			for x in GuardiaoData.N:
				var c := Vector2i(x + Guardiao.PAD, y + Guardiao.PAD)
				if g.can_build(c) and g.road_dist(g.center(c)) < 2.8:
					spots.append(c)
		var kinds := GuardiaoData.TOWER_ORDER
		for k in mini(16, spots.size()):
			var c: Vector2i = spots[(k * 37) % spots.size()]
			if g.build(c, kinds[k % kinds.size()]):
				for u in k % 4: g.upgrade(c)
		for w in 6:
			g.call_wave()
			for i in 120: g.step(0.05)
		g.paused = false
		for i in 40:
			g.step(0.05)
			await get_tree().process_frame
		g.selected = g.towers.keys()[2]
		g.paused = true
		main.guard_hud.refresh()
		await shot("g4_partida_" + pick[0])
		spots_last = spots
	var g2: Guardiao = main.guard
	g2.build_id = "mage_tower"
	for c in spots_last:
		if g2.can_build(c):
			g2.hover = c
			break
	g2.selected = Vector2i(-1, -1)
	main.guard_hud.refresh()
	Guardiao.auto = true
	main.guard_hud.refresh()
	await shot("g5_construir")
	Guardiao.auto = false
	g2.lives = 17
	g2.wave = 15
	g2.queue.clear()
	for f in g2.foes.duplicate(): g2._release(f)
	g2.paused = false
	await shot("g6_vitoria")

## Jogos salvos: só lê os slots, não grava nada.
func _slots() -> void:
	Panels.slot_mode = "new"
	main.ui.open("slots")
	await shot("s1_novo")
	Panels.slot_mode = "load"
	main.ui.open("slots")
	await shot("s2_carregar")

## Menu: fundo em paralaxe no entardecer, noite, amanhecer e dia.
func _menu_fundo() -> void:
	for p in [["m1_entardecer", 0.04], ["m2_noite", 0.25], ["m3_amanhecer", 0.5], ["m4_dia", 0.75]]:
		MenuBackdrop.clock = MenuBackdrop.CYCLE * p[1]
		main.ui.open("menu")
		await get_tree().create_timer(1.2).timeout
		await shot(p[0])

## Tela do 1v1: os três cartões, a fila procurando e a pergunta do robô (estado montado só para a foto).
func _versus_tela() -> void:
	main.ui.open("versus")
	await shot("v1_lobby")
	Versus.searching = true
	Versus.search_t = 14.0
	Versus.queue_online = 3
	main.ui.open("versus")
	await shot("v2_fila")
	Versus.queue_ask = true
	main.ui.open("versus")
	await shot("v3_robo")
	Versus.leave_net()
	Versus.lobby = "bot"
	Versus.bot_level = 1
	Versus.map_pick = 1
	main.ui.open("versus")
	await shot("v4_lobby_robo")
	Versus.lobby = "room"
	Versus.is_host = true
	Versus.room_code = "4821"
	Versus.map_pick = -1
	main.ui.open("versus")
	await shot("v5_lobby_sala")
	Versus.connected = true
	Versus.map_pick = 3
	main.ui.open("versus")
	await shot("v6_lobby_amigo")
	Versus.connected = false
	Versus.lobby = ""
	Versus.room_code = ""

## Partida de verdade contra o robô começada pelo lobby, no deserto.
func _versus_robo() -> void:
	Versus.open_bot_lobby()
	Versus.bot_level = 0
	Versus.set_map(2)
	main.ui.open("versus")
	var err := Versus.lobby_start()
	print("lobby_start: '", err, "'")
	for k in 40:
		await get_tree().create_timer(1.0).timeout
		if Versus.active and main.world:
			break
	await get_tree().create_timer(4.0).timeout
	print("ativo ", Versus.active, " bioma ", main.world.map.biome if main.world else -1, " papel ", Versus.role)
	await shot("v7_partida_deserto")
	Versus.leave()

## Montanhas: procura os maciços de penhasco de cada bioma e fotografa de perto.
func _montanhas() -> void:
	for seed in ["1207", "107"]:
		Game.look = HeroClass.clean({"class": "guerreiro", "name": "Aldren"})
		main.seed_text = seed
		main.start_game(false)
		w = main.world
		for i in 10: w.step(0.05)
		var best := {}
		for c: Vector2i in w.map.cliffs:
			var kind: String = w.map.cliffs[c][1]
			var n := 0
			for y in range(-3, 4):
				for x in range(-3, 4):
					n += 1 if w.map.cliffs.has(c + Vector2i(x, y)) else 0
			if not best.has(kind) or n > best[kind][1]:
				best[kind] = [c, n]
		for kind in best:
			var c: Vector2i = best[kind][0]
			w.exploration.reveal(Vector2(c), 26.0)
			w.move_camera(Iso.to_screen(Vector2(c)))
			await shot("mont_%s_%s" % [seed, kind], 20)
			main.change_zoom(1)
			await shot("mont_%s_%s_zoom" % [seed, kind], 8)
			main.change_zoom(-1)
		# herói atrás do maciço (vazado) e o mesmo lugar à noite
		var c0: Vector2i = best["rock"][0]
		var behind := c0
		while w.map.cliffs.has(behind):
			behind -= Vector2i(1, 1)
		w.units.hero.position = Iso.to_screen(Vector2(behind) + Vector2(0.5, 0.5))
		w.move_camera(Iso.to_screen(Vector2(c0)))
		await shot("mont_%s_atras" % seed, 10)
		Game.wave = 1
		w.start_night()
		for i in 60: w.step(0.05)
		w.move_camera(Iso.to_screen(Vector2(c0)))
		await shot("mont_%s_noite" % seed, 20)

## Quadros por segundo com a câmera afastada sobre o maior maciço de montanhas.
func _fps_montanha() -> void:
	start()
	for i in 10: w.step(0.05)
	var best := Vector2i.ZERO
	var most := 0
	for c: Vector2i in w.map.cliffs:
		var n := 0
		for y in range(-6, 7, 2):
			for x in range(-6, 7, 2):
				n += 1 if w.map.cliffs.has(c + Vector2i(x, y)) else 0
		if n > most:
			most = n
			best = c
	_sem_detalhes()
	w.exploration.reveal(Vector2(best), 60.0)
	w.move_camera(Iso.to_screen(Vector2(best)))
	main.change_zoom(-1)
	main.change_zoom(-1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await shot("fps_montanha", 10)
	var t0 := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t0 < 6000000:
		await get_tree().process_frame
		n += 1
	var vis := w.scenery.sprites.size()
	print("FPS montanha: %.0f quadros/s, %d objetos de cenário vivos" % [n / 6.0, vis])

## Cada monstro parado e andando em chão limpo, de perto (para revisar sprites, sombra e âncora).
func _monstros() -> void:
	start()
	for i in 10: w.step(0.05)
	var groups := [["goblin", "zombie", "skeleton", "orc", "barbarian", "dark_archer"], ["dark_mage", "demon", "spectral", "wolf", "bat", "slime"], ["spider", "golem", "black_knight", "slime_king"], ["spider_queen", "lich", "ancient_ent"], ["hydra", "infernal_minotaur", "frost_titan"], ["dragon", "elder_golem"]]
	var base := Vector2(World.START_HALL) + Vector2(14, 14)
	w.exploration.reveal(base, 30.0)
	for gi in groups.size():
		var ids: Array = groups[gi]
		var list := []
		var step := 2.5 if gi < 2 else 4.5
		for k in ids.size():
			var p := base + Vector2(k * step, -k * step)
			for c in range(-3, 4):
				for d in range(-3, 4):
					var cc := Vector2i(p) + Vector2i(c, d)
					if w.nodes.has(cc):
						w.nodes.erase(cc)
						w.scenery.removed(cc)
			var e: Enemy = w.enemies.spawn(ids[k], p)
			e.set_physics_process(false)
			e.set_process(false)
			list.append(e)
		w.move_camera(Iso.to_screen(base + Vector2(ids.size() - 1, -(ids.size() - 1)) * step * 0.5 + Vector2(0.5, 0.5)))
		if gi < 2:
			main.change_zoom(1)
		for e in list:
			e.moving = false
			e.animate(0.05)
		await shot("mon_%d_parado" % gi, 4)
		for e in list:
			e.moving = true
		for t in 9:
			for e in list:
				e.position += Vector2(1.0, 0.0)
				e.animate(0.05)
			await get_tree().process_frame
		await shot("mon_%d_andando" % gi, 1)
		for e in list:
			e.facing = -1.0
			e.strike = 0.3
			e.animate(0.05)
		for t in 6:
			for e in list:
				e.animate(0.05)
			await get_tree().process_frame
		await shot("mon_%d_golpe" % gi, 1)
		for e in list:
			e.visible = false
			e.position = Vector2(-99999, -99999)
		if gi < 2:
			main.change_zoom(-1)

## Áreas vazias: em cada bioma acha o trecho com menos objetos (longe da vila) e fotografa de dia e de noite.
## godot ... res://tests/shots.tscn -- <saída> vazio_<semente>
func _vazio(seed: String) -> void:
	Game.look = HeroClass.clean({"class": "guerreiro", "name": "Aldren"})
	main.seed_text = seed
	main.start_game(false)
	w = main.world
	Game.settings.show_hints = false
	for i in 10: w.step(0.05)
	var best := {}
	for y in range(12, MapGenerator.SIZE - 12, 3):
		for x in range(12, MapGenerator.SIZE - 12, 3):
			var c := Vector2i(x, y)
			var t := w.map.tile(c)
			if t in [MapGenerator.T.WATER, MapGenerator.T.PATH, MapGenerator.T.BRIDGE, MapGenerator.T.COBBLE]:
				continue
			if Vector2(c - World.START_HALL).length() < 24.0:
				continue
			var busy := 0
			var same := 0
			for dy in range(-7, 8):
				for dx in range(-7, 8):
					var o := c + Vector2i(dx, dy)
					busy += 1 if w.nodes.has(o) or w.map.cliffs.has(o) else 0
					same += 1 if w.map.tile(o) == t else 0
			if same < 180:
				continue
			if not best.has(t) or busy < best[t][1]:
				best[t] = [c, busy]
	var names := {0: "grama", 1: "floresta", 2: "rocha", 5: "pantano", 6: "areia", 7: "neve", 10: "cinzas"}
	for n in MapGenerator.T:
		if not MapGenerator.T[n] in names:
			names[MapGenerator.T[n]] = n.to_lower()
	var spots := []
	for t in best:
		var c: Vector2i = best[t][0]
		print("VAZIO %s %s: %d objetos em 15x15" % [names.get(t, str(t)), c, best[t][1]])
		w.exploration.reveal(Vector2(c), 30.0)
		spots.append([names.get(t, str(t)), c])
	for s in spots:
		w.move_camera(Iso.to_screen(Vector2(s[1])))
		await shot("vazio_%s_%s_dia" % [seed, s[0]], 30)
	Game.wave = 1
	w.start_night()
	for i in 200: w.step(0.05)
	for s in spots:
		w.move_camera(Iso.to_screen(Vector2(s[1])))
		await shot("vazio_%s_%s_noite" % [seed, s[0]], 20)
func _vazio_1207() -> void: await _vazio("1207")
func _vazio_107() -> void: await _vazio("107")

## Quadros por segundo com a câmera afastada sobre o campo aberto mais largo perto da vila.
func _fps_campo() -> void:
	start()
	for i in 10: w.step(0.05)
	var at := Vector2(World.START_HALL) + Vector2(26, 18)
	_sem_detalhes()
	w.exploration.reveal(at, 60.0)
	w.move_camera(Iso.to_screen(at))
	main.change_zoom(-1)
	main.change_zoom(-1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await shot("fps_campo", 10)
	var t0 := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t0 < 6000000:
		await get_tree().process_frame
		n += 1
	print("FPS campo: %.0f quadros/s, %d objetos de cenário vivos" % [n / 6.0, w.scenery.sprites.size()])
	var props := 0
	if w.details:
		for k in w.details.live:
			props += w.details.live[k].props.size() + w.details.live[k].critters.size()
	print("  desenho: %d chamadas, %d itens 2D, processo %.2f ms; enfeites: %d blocos, %d sprites" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, w.details.live.size() if w.details else 0, props])

## Com "sem" como terceiro argumento, desliga os enfeites do chão (para comparar o desempenho antes/depois).
func _sem_detalhes() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 2 and args[2] == "sem" and w.details:
		for k in w.details.live.keys():
			w.details._release(k)
		w.details.queue_free()
		w.details = null
		print("(enfeites do chão desligados)")

## Torres novas do Guardião (Raios, Veneno, Vento, Estandarte) em jogo, com sinergias, aura, caminhos do
## nível 4 e prioridade de alvo. As fotos saem como tw_*.png.
func _torres_novas() -> void:
	GuardiaoData.path = "user://guardiao_shots_tw.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	GuardiaoData.load_progress()
	main.start_guardiao("vale", 1, false)
	var g: Guardiao = main.guard
	if main.guard_hud.overlay:
		main.guard_hud.overlay.queue_free()
		main.guard_hud.overlay = null
	g.paused = true
	g.gold = 9000
	var spots := []
	for y in GuardiaoData.N:
		for x in GuardiaoData.N:
			var c := Vector2i(x + Guardiao.PAD, y + Guardiao.PAD)
			if g.can_build(c) and g.road_dist(g.center(c)) < 2.6 and g.road_dist(g.center(c)) > 1.9:
				spots.append(c)
	# pares que formam sinergia, lado a lado: [torre, nível, caminho]
	var plan := [[["storm_tower", 4, "a"], ["frost_tower", 3, ""]], [["poison_tower", 4, "a"], ["wind_tower", 2, ""]],
		[["banner_tower", 4, "b"], ["archer_tower", 3, ""]], [["fire_tower", 2, ""], ["wind_tower", 4, "b"]],
		[["storm_tower", 3, ""], ["mage_tower", 2, ""]], [["poison_tower", 2, ""], ["fire_tower", 4, "b"]]]
	var first: Array = []
	var k := 0
	for pair in plan:
		var placed := false
		while not placed and k < spots.size():
			var c: Vector2i = spots[k]
			k += 7
			if not g.can_build(c):
				continue
			for o in [Vector2i(2, 0), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(0, -2)]:
				if g.can_build(c + o) and g.road_dist(g.center(c + o)) < 3.0:
					g.build(c, pair[0][0])
					g.build(c + o, pair[1][0])
					for i in int(pair[0][1]) - 1: g.upgrade(c, pair[0][2])
					for i in int(pair[1][1]) - 1: g.upgrade(c + o, pair[1][2])
					first.append(c)
					placed = true
					break
	print("torres novas: ", g.towers.size(), " torres")
	g.towers[first[0]].prio = "forte"
	for wv in 7:
		g.call_wave()
		for i in 160: g.step(0.05)
	g.gold = 9000
	g.call_wave()
	for i in 40: g.step(0.05)
	g.zoom_i = 3
	g._apply_zoom()
	g.camera.position = Iso.to_screen(g.center(first[0]))
	g.selected = first[0]
	g.paused = false
	main.guard_hud.refresh()
	# espera um raio no ar para a foto
	for i in 240:
		await get_tree().process_frame
		if g.get_children().any(func(n): return n is Line2D):
			break
	g.paused = true
	for n in g.get_children():
		if n is Line2D:
			n.process_mode = Node.PROCESS_MODE_DISABLED # segura o raio na tela para a foto
			n.modulate.a = 1.0
	await shot("tw_raios", 2)
	g.paused = true
	await shot("tw_raios_ficha")
	g.selected = first[2]
	g.camera.position = Iso.to_screen(g.center(first[2]))
	main.guard_hud.refresh()
	await shot("tw_estandarte")
	g.selected = first[4]
	g.camera.position = Iso.to_screen(g.center(first[4]))
	main.guard_hud.refresh()
	await shot("tw_caminhos")
	g.selected = first[1]
	g.camera.position = Iso.to_screen(g.center(first[1]))
	g.paused = false
	main.guard_hud.refresh()
	for i in 50: await get_tree().process_frame
	g.paused = true
	await shot("tw_veneno_vento")
	g.selected = Vector2i(-1, -1)
	g.build_id = "cannon_tower"
	for c in spots:
		if g.can_build(c) and not GuardiaoTowers.synergies(g, c, "cannon_tower").is_empty():
			g.hover = c
			g.camera.position = Iso.to_screen(g.center(c))
			break
	main.guard_hud.refresh()
	await shot("tw_sinergia_construir")
	g.build_id = ""
	g.zoom_i = 1
	g._apply_zoom()
	g.camera.position = Iso.to_screen(Vector2(Guardiao.M, Guardiao.M) / 2.0)
	main.guard_hud.refresh()
	await shot("tw_mapa")

## Biomas novos (0.9): cada bioma novo de dia e à noite, e uma vila nascida num vale de bioma novo.
## godot ... res://tests/shots.tscn -- <saída> biomas
func _biomas() -> void:
	Game.look = HeroClass.clean({"class": "guerreiro", "name": "Aldren", "visual": 1})
	# acha sementes (Aventura, geração 2) em que cada bioma novo aparece fora do vale
	var found := {}
	var starts := {}
	for s in range(3001, 3400):
		var m := MapGenerator.new()
		m.gen = 2
		m.pick_regions(s)
		for i in range(1, MapGenerator.REGIONS.size()):
			var t := m.region_tile(i)
			if Biomes.is_new(t) and not found.has(t) and found.values().filter(func(e): return e[0] == s).size() < 3:
				found[t] = [s, i]
		if m.biome >= MapGenerator.START_BIOMES.size() and starts.size() < 2 and not starts.has(m.region_tile(0)):
			starts[m.region_tile(0)] = s
		if found.size() == Biomes.COUNT and starts.size() >= 2:
			break
	var by_seed := {}
	for t in found:
		by_seed.get_or_add(found[t][0], []).append([t, found[t][1]])
	print("BIOMAS sementes: ", by_seed, " vales: ", starts)
	for s in by_seed:
		main.seed_text = str(s)
		main.start_game(false)
		w = main.world
		Game.settings.show_hints = false
		for i in 20: w.step(0.05)
		for e in by_seed[s]:
			var at := Vector2(w.map.spots[e[1]])
			w.exploration.reveal(at, 44.0)
			w.move_camera(Iso.to_screen(at + Vector2(9, 9)))
			await shot("bio_%s_dia" % Biomes.INFO[e[0]].key, 24)
		Game.wave = 1
		w.start_night()
		for i in 80: w.step(0.05)
		for e in by_seed[s]:
			w.move_camera(Iso.to_screen(Vector2(w.map.spots[e[1]]) + Vector2(9, 9)))
			await shot("bio_%s_noite" % Biomes.INFO[e[0]].key, 24)
	for t in starts:
		main.seed_text = str(starts[t])
		main.start_game(false)
		w = main.world
		Game.settings.show_hints = false
		for i in 40: w.step(0.05)
		w.exploration.reveal(Vector2(World.START_HALL), 34.0)
		w.move_camera(Iso.to_screen(Vector2(World.START_HALL) + Vector2(1, 3)))
		await shot("bio_vale_%s" % Biomes.INFO[t].key, 30)
		main.ui.open("map")
		await shot("bio_vale_%s_mapa" % Biomes.INFO[t].key, 8)
		main.ui.close()

## Mesma medição de fps_montanha, mas num maciço dentro de um bioma novo (com enfeites e ambientação).
func _fps_biomas() -> void:
	Game.look = HeroClass.clean({"class": "guerreiro", "name": "Aldren", "visual": 1})
	main.seed_text = "3001"
	main.start_game(false)
	w = main.world
	for i in 10: w.step(0.05)
	var best := Vector2i.ZERO
	var most := 0
	for c: Vector2i in w.map.cliffs:
		if not Biomes.is_new(w.map.tile(c)):
			continue
		var n := 0
		for y in range(-6, 7, 2):
			for x in range(-6, 7, 2):
				n += 1 if w.map.cliffs.has(c + Vector2i(x, y)) else 0
		if n > most:
			most = n
			best = c
	w.exploration.reveal(Vector2(best), 60.0)
	w.move_camera(Iso.to_screen(Vector2(best)))
	main.change_zoom(-1)
	main.change_zoom(-1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await shot("fps_biomas", 10)
	var t0 := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t0 < 6000000:
		await get_tree().process_frame
		n += 1
	print("FPS biomas (%s): %.0f quadros/s, %d objetos de cenário vivos" % [w.map.region_name(w.map.region_map[best.y * MapGenerator.SIZE + best.x]), n / 6.0, w.scenery.sprites.size()])

## Bichinhos e enfeites de perto: acha um coelho/lebre/lagarto na tela e aproxima a câmera.
func _bichos() -> void:
	for seed in ["1207", "107"]:
		Game.look = HeroClass.clean({"class": "guerreiro", "name": "Aldren"})
		main.seed_text = seed
		main.start_game(false)
		w = main.world
		Game.settings.show_hints = false
		for i in 10: w.step(0.05)
		var seen := {}
		for y in range(20, MapGenerator.SIZE - 20, 16):
			for x in range(20, MapGenerator.SIZE - 20, 16):
				w.move_camera(Iso.to_screen(Vector2(x, y)))
				await get_tree().process_frame
				for k in w.details.live:
					for c in w.details.live[k].critters:
						if not seen.has(c.kind):
							seen[c.kind] = c.pos
		main.change_zoom(1)
		for kind in seen:
			w.exploration.reveal(seen[kind], 14.0)
			w.move_camera(Iso.to_screen(seen[kind]))
			await shot("bicho_%s_%s" % [seed, kind], 20)
		main.change_zoom(-1)

## Guardião: as ilhas dos 5 mundos no mapa de mundo (mundos 1 a 4 vencidos, o 5 aberto pela metade).
func _gmundos() -> void:
	GuardiaoData.path = "user://guardiao_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	GuardiaoData.load_progress()
	for i in 17:
		GuardiaoData.progress.stars["%s_1" % GuardiaoData.MAPS[i].id] = 1 + i % 3
	GuardiaoData.save_progress()
	Panels.guard_tab = "mapas"
	for w in GuardiaoMaps.WORLDS.size():
		GuardiaoWorld.page = w
		GuardiaoWorld.looking = GuardiaoMaps.index(GuardiaoMaps.WORLDS[w].maps[1])
		GuardiaoWorld.at = GuardiaoWorld.looking
		Panels.guard_diff = -2
		main.ui.open("guardiao")
		await shot("gw%d_mundo" % (w + 1), 20)

## Guardião: partidas nas regiões novas, no meio da onda em que os monstros novos aparecem.
## Uso: ... -- <pasta> gmapas [id:onda,id:onda]
func _gmapas() -> void:
	GuardiaoData.path = "user://guardiao_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	GuardiaoData.load_progress()
	var args := OS.get_cmdline_user_args()
	var picks: Array = Array(args[2].split(",")) if args.size() > 2 else ["bosque:6", "brejo:9", "mina:7", "garganta:5", "geleira:9", "cemiterio:7", "lava:10", "catedral:5", "espelho:4", "trono:15"]
	for pick in picks:
		var id: String = pick.split(":")[0]
		var wv := int(pick.split(":")[1])
		main.start_guardiao(id, 1, false)
		var g: Guardiao = main.guard
		main.guard_hud.overlay.queue_free()
		main.guard_hud.overlay = null
		g.paused = true
		g.gold = 5000
		var spots := []
		for y in GuardiaoData.N:
			for x in GuardiaoData.N:
				var c := Vector2i(x + Guardiao.PAD, y + Guardiao.PAD)
				if g.can_build(c) and g.road_dist(g.center(c)) < 2.8:
					spots.append(c)
		var kinds := GuardiaoData.TOWER_ORDER.slice(0, 6)
		for k in mini(14, spots.size()):
			var c: Vector2i = spots[(k * 37) % spots.size()]
			if g.build(c, kinds[k % kinds.size()]):
				for u in k % 3: g.upgrade(c)
		for a in GuardiaoMaps.altar_cells(g):
			if g.can_build(a[0]):
				g.build(a[0], "mage_tower")
				break
		g.wave = wv - 1
		g.call_wave()
		for i in 260: g.step(0.05)
		# chefe já ferido, para mostrar a fase
		for f in g.foes:
			if f.e.data.boss:
				f.e.hp = f.e.hp_max * 0.6
		g.paused = false
		for i in 50:
			g.step(0.05)
			await get_tree().process_frame
		g.paused = true
		main.guard_hud.refresh()
		await shot("gm_%s_%d" % [id, wv], 4)

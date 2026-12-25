## Testes automáticos. Argumento opcional após "--": nome de uma suíte (permite rodar em paralelo).
extends Node

const SUITES := ["data", "village", "night", "boss", "defeat", "save", "explore", "ui", "stress", "hero", "life", "sound", "bugs", "herois", "vivo", "demo", "auditoria", "demo_noite", "montaria", "hud", "v08"]
var world: World
var passed := 0
var failed := 0
var suite := ""

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FALHOU: ", what)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Game.settings.day_seconds = 300
	Game.settings.fullscreen = false
	Game.settings.edge_pan = false
	for s in (args if not args.is_empty() else SUITES):
		suite = s
		Game.saver.path = "user://teste_%s.json" % s
		Game.saver.erase()
		Game.look = HeroClass.defaults()
		Game.new_state()
		Game.seed_value = MapGenerator.LEGACY_SEED
		seed(42)
		await call("test_" + s)
		if world:
			world.free()
			world = null
		Game.saver.erase()
	print("RESULTADO %s: %d ok, %d falhas" % [" ".join(args), passed, failed])
	get_tree().quit(1 if failed > 0 else 0)

func new_world() -> void:
	if Game.world_data.is_empty():
		Game.seed_value = MapGenerator.LEGACY_SEED
	if world:
		world.free()
	world = World.new()
	add_child(world)
	world.set_process(false)
	await get_tree().process_frame

func rich() -> void:
	Game.stock.capacity = 99999
	Game.stock.amounts = {"wood": 20000, "stone": 20000, "iron": 5000, "food": 5000, "gold": 5000}

func run(seconds: float, until := Callable()) -> float:
	var t := 0.0
	while t < seconds:
		world.step(0.05)
		t += 0.05
		if until.is_valid() and until.call():
			break
	return t

func spot(id: String, around: Vector2i, r := 14) -> Vector2i:
	for k in range(3, r):
		for y in range(-k, k + 1):
			for x in range(-k, k + 1):
				var c := around + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == k and world.buildings.placement_error(Db.buildings[id], c) == "":
					return c
	return Vector2i(-1, -1)

func instant(id: String, level := 1) -> Building:
	var c := spot(id, World.START_HALL + Vector2i(1, 1))
	return world.buildings.add(Db.buildings[id], c, level) if c.x >= 0 else null

func test_data() -> void:
	ok(Db.buildings.size() == 19 and Db.enemies.size() == 24 and Db.units.size() == 5, "dados carregados")
	for id in Db.buildings:
		for t in 3:
			var key: String = "%s_lv%d" % [id, 1 + t * 4] if Db.buildings[id].is_tower() else "%s_%d" % [id, t]
			ok(Db.scenery.has(key), "sprite " + key)
	for id in Db.enemies:
		ok(Db.sprites.has(id), "sprite do monstro " + id)
	var font := UITheme.font()
	for ch in "ABCXYZabcxyz0189áàâãéêíóôõúçÁÉÍÓÚÃÕÇ.,:;!?+-()/%×":
		ok(font.has_char(ch.unicode_at(0)), "fonte tem " + ch)
	for w in [1, 5, 10, 15, 20, 30]:
		var p := WaveManager.make_plan(w)
		ok(p.units.size() > 0 and p == WaveManager.make_plan(w), "onda %d determinística" % w)
		ok(w % 5 != 0 or p.units.any(func(u): return Db.enemies[u].boss), "onda %d tem chefe" % w)
	var s := Game.stats
	s.gain_xp(s.xp_needed())
	ok(s.level == 2 and s.talents.points == 1 and s.attribute_points == 2, "subir de nível dá pontos")
	ok(not s.talents.learn("g_cleave"), "talento bloqueado sem pré-requisito")
	ok(s.talents.learn("e_aim") and s.talents.total("tower_dmg") > 0.0, "aprende talento raiz")
	var dmg := s.damage()
	ok(s.spend_attribute("strength") and s.damage() > dmg, "atributo altera dano")
	var c := HeroClass.clean({"class": "invalida", "name": "   ", "cloth": "zzz"})
	ok(c == HeroClass.defaults(), "aparência inválida vira padrão")

func test_village() -> void:
	await new_world()
	var u := world.units
	ok(u.hero != null and u.hero.is_hero and not u.hero.data.civilian, "herói existe")
	ok(world.villages.population() == VillageManager.STARTERS, "moradores iniciais")
	# Coleta de verdade com os dois moradores iniciais.
	var workers := u.idle_villagers()
	var before := Game.stock.amounts.duplicate()
	for k in 2:
		ok(u.assign(["wood", "stone"][k], [workers[k]]), "ordem de coleta %d" % k)
	run(70.0)
	ok(Game.stock.get_amount("wood") > before.wood, "madeira chega ao estoque")
	ok(Game.stock.get_amount("stone") > before.stone, "pedra chega ao estoque")
	ok(workers[0].sheet == "lenhador" and workers[1].sheet == "minerador", "roupa muda com o trabalho")
	ok(world.villages.population() == VillageManager.STARTERS, "ninguém brota sem ser chamado")
	# Chamar um morador: vem andando de fora da vila.
	var home: Building = world.buildings.list.filter(func(x): return x.data.id == "house")[0]
	ok(world.buildings.housing_of(home) == 1, "casa nível 1 abriga 1")
	ok(world.buildings.try_call(home) == "", "chama morador: " + world.buildings.call_error(home))
	ok(world.buildings.try_call(home) != "", "sem vaga para o segundo")
	run(world.buildings.queue_time(home, "villager") + 0.5, func(): return world.villages.population() > VillageManager.STARTERS)
	var comer: Unit = u.list.filter(func(x): return x.data.civilian and not x in workers)[0]
	ok(comer != null and comer.grid_pos.distance_to(home.center()) > 6.0 and comer.job == Unit.Job.MOVE, "morador novo chega andando de fora")
	run(30.0, func(): return comer.job != Unit.Job.MOVE)
	ok(comer.grid_pos.distance_to(home.center()) < 5.0, "morador chega à casa")
	var lv := home.level
	home.level = 3
	ok(world.buildings.housing_of(home) == 3, "cada nível abre mais uma vaga")
	home.level = 9
	ok(world.buildings.housing_of(home) == 4, "casa para em 4 moradores")
	home.level = lv
	# Construção por construtores e aumento da população.
	var room := world.villages.total_housing()
	var c := spot("house", World.START_HALL)
	ok(world.buildings.try_build("house", c) == "", "inicia casa")
	var site: Building = world.buildings.occupied[c]
	ok(site.progress == 0.0 and world.villages.total_housing() == room, "obra ainda não abriga")
	run(80.0, func(): return site.progress >= 1.0)
	ok(site.progress >= 1.0 and world.villages.total_housing() == room + 1, "casa pronta abre 1 vaga")
	run(3.0)
	var busy := workers.filter(func(x): return x.job == Unit.Job.GATHER or (x.job == Unit.Job.BUILD and x.target != site)).size()
	ok(busy >= 2, "construtores voltam ao trabalho (%d)" % busy)
	# Regras.
	rich()
	ok(world.buildings.try_build("archer_tower", World.START_HALL) != "", "não sobrepõe o Centro")
	ok(world.buildings.try_build("archer_tower", Vector2i(60, 60)) != "", "fora do território")
	ok(world.buildings.lock_reason(Db.buildings.mage_tower, world.villages.capital()) != "", "mago exige Centro 2")
	var hall := world.villages.capital().hall
	ok(world.buildings.try_upgrade(hall) == "" and hall.level == 1 and hall.upgrade_left > 0.0, "melhoria do Centro começa com barra")
	ok(world.buildings.try_upgrade(hall) != "", "não melhora duas vezes ao mesmo tempo")
	run(world.buildings.upgrade_time(hall) + 1.0, func(): return hall.level == 2)
	ok(hall.level == 2 and hall.upgrade_left == 0.0, "melhora o Centro ao fim da barra")
	# Fazenda.
	var farm := instant("farm")
	ok(farm != null, "há espaço para fazenda")
	u.order_farm(u.list.filter(func(x): return x.data.civilian), farm)
	ok(u.farmers(farm) == mini(3, u.list.filter(func(x): return x.data.civilian).size()), "fazenda tem 3 vagas")
	var food := Game.stock.get_amount("food")
	run(45.0)
	ok(Game.stock.get_amount("food") > food - 60, "fazenda produz")
	# Quartel treina tropas.
	var b := instant("barracks")
	world.buildings.add(Db.buildings.house, spot("house", World.START_HALL), 5)
	ok(world.buildings.try_train(b, "guerreiro") == "", "treina guerreiro: " + world.buildings.train_error(b, "guerreiro"))
	ok(world.buildings.try_train(b, "mago") != "", "mago exige Quartel 3")
	run(40.0, func(): return u.list.any(func(x): return x.data.id == "guerreiro" and not x.is_hero and x.champ.is_empty()))
	var war := u.list.filter(func(x): return x.data.id == "guerreiro" and not x.is_hero and x.champ.is_empty())
	ok(war.size() == 1, "guerreiro pronto")
	# Ordens e seleção.
	world.select_units(war)
	var goal := Vector2(world.free_near(World.START_HALL + Vector2i(10, 10))) + Vector2(0.5, 0.5)
	world.command(Iso.to_screen(goal))
	run(25.0, func(): return war[0].grid_pos.distance_to(goal) < 1.5)
	ok(war[0].grid_pos.distance_to(goal) < 2.0, "tropa obedece à ordem de mover")
	world.box_select(Rect2(war[0].position - Vector2(20, 60), Vector2(40, 80)))
	ok(world.selection.has(war[0]), "caixa de seleção")
	var at := world.units.hero.grid_pos
	for k in 50:
		world.step(0.05, Vector2(0, 1))
	ok(world.units.hero.grid_pos.distance_to(at) > 4.0, "herói anda com WASD")
	for k in ["blacksmith"]:
		ok(instant(k) != null, "espaço para " + k)
	ok(world.craft("potion") == "", "fabrica poção")

func run_night(max_seconds: float) -> Dictionary:
	var report := {}
	var grab := func(r): report.merge(r, true)
	Events.night_ended.connect(grab)
	world.start_night()
	var t := 0.0
	while world.is_night and t < max_seconds:
		world.step(0.05)
		t += 0.05
		if int(t * 20) % 20 == 0:
			await get_tree().process_frame
	await get_tree().process_frame
	Events.night_ended.disconnect(grab)
	return report

func test_night() -> void:
	await new_world()
	var people := world.villages.population()
	world.time_left = 12.0
	world.step(0.05)
	run(11.5)
	var hidden := world.units.list.filter(func(u): return u.sheltered_in != null).size()
	ok(hidden >= people - 1, "moradores se abrigam (%d de %d)" % [hidden, people])
	var v := world.villages.capital()
	world.villages.update_flow(v, true)
	for side in WaveManager.SIDES:
		ok(v.flow.reaches(Vector2i(world.villages.spawn_point(v, WaveManager.SIDES[side]))), "caminho do " + side)
	for w in 3:
		for b in world.buildings.list:
			if not b.ruined:
				b.hp = b.max_hp() # o jogador repara de dia
		if w == 1:
			# da segunda noite em diante a vila inicial sozinha já não basta
			instant("archer_tower", 1)
		if w == 2:
			instant("archer_tower", 2)
			for t in world.buildings.list.filter(func(x): return x.data.id == "archer_tower" and x.level == 1):
				t.level = 2
		var report: Dictionary = await run_night(200.0)
		print("onda %d: %s" % [w + 1, report])
		ok(not report.is_empty() and report.victory, "vence a onda %d %s" % [w + 1, ["só com a vila inicial", "com uma torre a mais", "com duas torres a mais e a inicial no nível 2"][w]])
	ok(world.units.list.all(func(u): return u.sheltered_in == null and u.visible), "todos saem ao amanhecer")
	ok(Game.wave == 4, "a onda avança")

func test_vivo() -> void:
	await new_world()
	# chefes: 5 a 20 como antes; da 25 em diante entram os seis novos
	ok(WaveManager.BOSSES == ["black_knight", "elder_golem", "lich", "dragon"], "chefes antigos mantidos")
	for id in ["slime_king", "spider_queen", "ancient_ent", "hydra", "infernal_minotaur", "frost_titan"]:
		ok(Db.enemies.has(id) and Db.enemies[id].boss and Db.enemies[id].min_wave >= 25 and Db.units_anim.has(id + "_walk"), "chefe novo " + id)
	var seen := {}
	for w in range(25, 80, 5):
		var plan: Dictionary = WaveManager.make_plan(w)
		for id in plan.get("units", []):
			if Db.enemies[id].boss:
				seen[id] = true
	ok(seen.size() >= 8 and seen.has("hydra") and seen.has("frost_titan"), "rodízio inclui os chefes novos depois da onda 20")
	var early := {}
	for w in [5, 10, 15, 20]:
		for id in WaveManager.make_plan(w).get("units", []):
			if Db.enemies[id].boss:
				early[id] = true
	ok(early.size() == 4 and not early.has("hydra"), "ondas 5 a 20 com os mesmos chefes de antes")
	# folhas animadas no cenário: o mesmo sprite avança de quadro com o relógio
	var tree: Sprite2D = Sprite2D.new()
	world.entities.add_child(tree)
	tree.position = world.camera.position
	Db.dress(tree, "oak_0")
	ok(tree.hframes == 6 and tree.vframes == 4, "árvore usa a folha animada")
	var f0 := tree.frame
	for i in 12:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	ok(tree.frame != f0, "árvore anima com o relógio comum")
	Db.dress(tree, "cliff_grass_2" if Db.scenery.has("cliff_grass_2") else "cliff_grass_0")
	ok(tree.hframes == 1, "sem folha nova continua o desenho atual")
	tree.queue_free()
	# monstro com variante sorteada entre as duas folhas
	var e := world.enemies.spawn("orc", Vector2(World.START_HALL) + Vector2(3, 3))
	ok(e.walk_sheet in ["orc_1_walk", "orc_2_walk"], "monstro usa uma das variantes novas")
	world.enemies.release(e)
	# torre: o disparo toca a folha de ataque e volta à parada
	var t: Building = instant("archer_tower", 3)
	Db.play_once(t.sprite, t.sprite_id() + "_attack", t.sprite_id(), 24.0, 12)
	ok(t.sprite.texture == Db._sheet_tex(t.sprite_id() + "_attack"), "torre troca para o disparo")
	await get_tree().create_timer(0.8).timeout
	ok(t.sprite.texture == Db._sheet_tex(t.sprite_id()) and not t.sprite.has_meta("play"), "torre volta à folha parada")

func test_boss() -> void:
	await new_world()
	rich()
	world.villages.capital().hall.level = 5
	world.villages.capital().hall.restore()
	for id in ["archer_tower", "archer_tower", "mage_tower", "cannon_tower", "archer_tower", "barracks", "house", "house"]:
		ok(instant(id, 6) != null, "espaço para " + id)
	for k in 4:
		world.units.spawn(["guerreiro", "arqueiro", "mago", "sacerdote"][k], world.free_near(World.START_HALL + Vector2i(5, 5)), world.villages.capital())
	for w in [5, 10]:
		Game.wave = w
		var bosses := Game.bosses_killed
		var report: Dictionary = await run_night(300.0)
		print("chefe %d: %s" % [w, report])
		ok(not report.is_empty() and report.victory and Game.bosses_killed > bosses, "vence o chefe da onda %d" % w)
	ok(Game.inventory.count("boss_trophy") >= 1, "chefe dá troféu")

func test_defeat() -> void:
	await new_world()
	Game.wave = 30
	Game.stock.amounts.wood = 100
	var people := world.villages.population()
	var report: Dictionary = await run_night(300.0)
	print("derrota: ", report)
	ok(not report.is_empty() and not report.victory, "vila fraca cai na onda 30")
	ok(Game.wave == 30 and not world.villages.capital().hall.ruined, "onda se repete e o Centro é reerguido")
	ok(Game.stock.get_amount("wood") == 85, "primeira derrota perde 15% do estoque")
	ok(Game.defeats == 1 and World.DEFEAT_LOSS[Game.defeats] < World.DEFEAT_LOSS[0], "a próxima derrota perde menos")
	ok(world.villages.population() <= people and world.enemies.raiders() == 0, "invasores somem")

func test_save() -> void:
	await new_world()
	rich()
	Game.look = HeroClass.clean({"name": "Íris", "visual": 7})
	Game.stats.gain_xp(200)
	var level := Game.stats.level
	world.units.assign("wood", world.units.idle_villagers())
	run(20.0)
	world.buildings.try_build("house", spot("house", World.START_HALL))
	world.exploration.claimed.append(3)
	var n := world.buildings.list.size()
	var m := world.units.list.size()
	level = Game.stats.level
	ok(world.save_game(), "salva")
	Game.new_state()
	Game.seed_value = MapGenerator.LEGACY_SEED
	Game.look = HeroClass.defaults()
	ok(Game.load_game(), "carrega")
	await new_world()
	ok(Game.look.name == "Íris" and Game.look.visual == 7 and world.units.hero.sheet == "explorer", "aparência preservada")
	ok(Game.stats.level == level and world.buildings.list.size() == n and world.units.list.size() == m, "herói, construções e povo preservados")
	ok(world.exploration.claimed.has(3), "exploração preservada")
	ok(world.units.list.filter(func(u): return u.job in [Unit.Job.GATHER, Unit.Job.BUILD]).size() >= 2, "moradores retomam o trabalho")
	# Arquivo principal corrompido: usa a cópia.
	world.save_game()
	var f := FileAccess.open(Game.saver.path, FileAccess.WRITE)
	f.store_string("{quebrado")
	f.close()
	ok(not Game.saver.read().is_empty(), "recupera pela cópia de segurança")
	# Salvamento da versão 1.
	f = FileAccess.open(Game.saver.path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "wave": 9, "day": 9, "stats": {"level": 7}, "stock": {"wood": 50}, "world": {"buildings": [{"id": "wall", "x": 1, "y": 1}]}}))
	f.close()
	ok(Game.load_game() and Game.stats.level == 7 and Game.wave == 1 and Game.world_data.is_empty(), "migra salvamento antigo")
	await new_world()
	ok(world.villages.capital() != null, "abre mundo novo após migrar")

func test_explore() -> void:
	await new_world()
	ok(MapGenerator.SIZE == 256 and world.map.pois.size() >= 24, "mapa 256x256 com %d locais" % world.map.pois.size())
	for i in MapGenerator.SIZE:
		for c in [Vector2i(i, 0), Vector2i(0, i), Vector2i(i, 255), Vector2i(255, i)]:
			if world.map.tile(c) != MapGenerator.T.WATER:
				ok(false, "borda do mapa é mar")
	var start := world.units.hero.cell()
	var slowest := 0
	for i in MapGenerator.REGIONS.size():
		var t := Time.get_ticks_usec()
		world.find_path(start, world.free_near(world.map.spots[i] + Vector2i(6, 6)))
		slowest = maxi(slowest, Time.get_ticks_usec() - t)
		ok(world.path_ok, "chega a " + MapGenerator.REGIONS[i].name)
	for p in world.map.pois:
		world.path_beside(start, [p.cell] as Array[Vector2i])
		ok(world.path_ok, "chega a %s %s" % [p.name, p.cell])
	print("caminho mais lento: %.1f ms" % (slowest / 1000.0))
	print("%d locais" % world.map.pois.size())
	# Descobre uma região, vence guardiões e pega o tesouro.
	var i := 3
	var hero := world.units.hero
	hero.grid_pos = Vector2(world.free_near(world.map.pois[i].cell + Vector2i(1, 1))) + Vector2(0.5, 0.5)
	hero.clear_orders()
	world.exploration.claim(i)
	ok(not world.exploration.claimed.has(i), "guardiões protegem o tesouro")
	for e in world.enemies.active.duplicate():
		if e.camp == i:
			world.enemies.hit(e, 99999.0, "physical", true)
	for e in world.enemies.active.duplicate():
		if e.camp == i:
			world.enemies.hit(e, 99999.0, "physical", true)
	world.step(0.5)
	ok(Game.regions_found.size() >= 2, "região descoberta")
	world.interact()
	ok(world.exploration.claimed.has(i), "tesouro obtido")
	# Funda uma segunda vila nas Planícies.
	rich()
	var at: Vector2i = world.map.spots[2] - Vector2i(2, 2)
	world.exploration.reveal(Vector2(at), 18.0)
	ok(world.buildings.placement_error(Db.buildings.town_hall, World.START_HALL + Vector2i(12, 12)) != "", "vila não pode ficar colada")
	ok(world.buildings.try_build("town_hall", at) == "", "funda vila: " + world.buildings.placement_error(Db.buildings.town_hall, at))
	var hall: Building = world.buildings.occupied[at]
	var t := run(220.0, func(): return hall.progress >= 1.0)
	print("vila nova em %.0f s" % t)
	ok(hall.progress >= 1.0 and world.villages.list.size() == 2, "segunda vila pronta")
	ok(world.villages.population(hall.village) >= 2 and Game.villages_founded == 1, "colonos chegam")
	ok(world.buildings.try_build("house", spot("house", at)) == "", "constrói na vila nova")
	Game.wave = 2
	world.start_night()
	ok(world.waves.queue.any(func(q): return q[1] == hall.village), "a onda também ataca a vila nova")
	hall.take_damage(999999.0)
	world.step(0.05)
	ok(world.is_night and hall.ruined, "perder vila secundária não encerra a noite")

func test_ui() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	for w in ["menu", "help", "settings", "create", "confirm_new"]:
		main.ui.open(w)
		await get_tree().process_frame
		ok(main.ui.window != null, "janela " + w)
	for c in [0, 9, 17]:
		Panels.draft["visual"] = c
		main.ui.open("create")
		await get_tree().process_frame
	Game.look = HeroClass.clean({"class": "arqueiro", "name": "Lia"})
	main.start_game(false)
	await get_tree().process_frame
	var w: World = main.world
	ok(w != null and w.units.hero.label() == "Lia", "começa com o herói criado")
	for n in ["help", "build", "inventory", "character", "talents", "map", "village", "craft", "prepare", "pause", "settings"]:
		main.ui.open(n)
		await get_tree().process_frame
		ok(get_tree().paused, "janela %s pausa" % n)
		main.ui.close()
	# Clique e arrasto reais pela camada de entrada.
	var villager: Unit = w.units.idle_villagers()[0]
	w.move_camera(villager.position)
	for k in 3: await get_tree().process_frame
	var p: Vector2 = w.get_canvas_transform() * (villager.position + Vector2(0, -15))
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		main.ui._unhandled_input(e)
	ok(w.selection.size() == 1 and w.selection[0].data.civilian, "clique seleciona morador")
	await get_tree().process_frame
	ok(main.ui.hud.selection.visible, "painel da seleção aparece")
	for b in w.buildings.list:
		w.select_building(b)
		await get_tree().process_frame
		ok(w.selected == b and main.ui.hud.selection_box.get_child_count() >= 2, "painel de " + b.data.id)
	main.ui.focus_hero()
	main.ui.use_skill()
	main.change_zoom(1)
	main.to_menu()
	await get_tree().process_frame
	ok(main.world == null and Game.saver.exists(), "volta ao menu salvando")
	# novo jogo com tela de carregamento e uma janela pausando a partida: o carregamento precisa terminar sozinho
	Game.look = HeroClass.clean({"name": "Lia"})
	main.start_game(false, true)
	while main.world == null:
		await get_tree().process_frame
	main.ui.open("help")
	var waited := 0.0
	while waited < 8.0 and main.get_children().any(func(n): return n is CanvasLayer and n.layer == 100):
		await get_tree().create_timer(0.25, true).timeout
		waited += 0.25
	ok(waited < 8.0, "carregamento fecha mesmo com a partida pausada (%.1f s)" % waited)
	main.ui.close()
	main.to_menu()
	await get_tree().process_frame
	main.queue_free()
	await get_tree().process_frame
	# HUD: pausa, velocidade e tarefas.
	await new_world()
	var t0 := world.time_left
	world.speed = 0
	world._process(0.05)
	ok(is_equal_approx(world.time_left, t0), "pausa congela o dia")
	world.speed = 3
	world._process(0.05)
	ok(absf((t0 - world.time_left) - 0.15) < 0.01, "velocidade x3 anda 3 vezes")
	world.speed = 1
	Game.tasks_done = 0
	var gold0 := Game.stock.get_amount("gold")
	ok(TaskGuide.have(world, 0) < 2, "primeira tarefa começa aberta")
	world.units.assign("wood", world.units.idle_villagers())
	run(3.0)
	TaskGuide.check(world)
	ok(Game.tasks_done >= 1 and Game.stock.get_amount("gold") >= gold0 + 10, "tarefa conclui sozinha e paga")
	ok(TaskGuide.TASKS.size() == 33, "lista de tarefas completa: 4 capítulos")
	Game.tasks_done = 4
	world.save_game()
	Game.tasks_done = 0
	Game.load_game()
	ok(Game.tasks_done == 4, "tarefas salvas")

func test_stress() -> void:
	await new_world()
	rich()
	world.villages.capital().hall.level = 8
	for k in 24:
		instant("archer_tower" if k % 3 else "mage_tower", 5)
	for k in 60:
		world.units.spawn("guerreiro" if k % 2 else "arqueiro", world.free_near(World.START_HALL + Vector2i(k % 12 - 4, 9)), world.villages.capital())
	for k in 40:
		var u := world.units.spawn("villager", world.free_near(World.START_HALL + Vector2i(k % 9 - 4, 6)), world.villages.capital())
		world.units.assign("wood", [u])
	world.villages.shelter_on = false
	Game.wave = 25
	world.start_night()
	var total := 0
	var worst := 0
	var peak := 0
	for k in 900:
		var t := Time.get_ticks_usec()
		world.step(0.05)
		t = Time.get_ticks_usec() - t
		total += t
		worst = maxi(worst, t)
		peak = maxi(peak, world.enemies.active.size())
		if not world.is_night:
			break
	print("carga: %d unidades, pico %d monstros, média %.2f ms, pior %.1f ms" % [world.units.list.size(), peak, total / 900.0 / 1000.0, worst / 1000.0])
	ok(total / 900.0 < 12000.0, "simulação média abaixo de 12 ms")

## Célula livre encostada na água, perto de um ponto.
func shore(from: Vector2i) -> Vector2i:
	for k in range(4, 60):
		for y in range(-k, k + 1):
			for x in range(-k, k + 1):
				var c := from + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == k and MapGenerator.inside(c) and not world.is_solid(c) and world.map.tile(c) != MapGenerator.T.WATER:
					for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if world.map.tile(c + o) == MapGenerator.T.WATER:
							return c
	return Vector2i(-1, -1)

func test_hero() -> void:
	await new_world()
	rich()
	var h := world.units.hero
	var a := world.actions
	# Olhar segue o mouse mesmo andando para outro lado.
	h.aim = Iso.to_grid(Vector2(-100, 30))
	for k in 20: world.step(0.05, Vector2(1, 0))
	ok(h.look_left and not h.back_view, "olha para a esquerda andando para a direita")
	ok(h.gait > 0.9, "passada ativa ao andar")
	h.aim = Iso.to_grid(Vector2(80, -100))
	for k in 10: world.step(0.05)
	ok(not h.look_left and h.back_view, "olha para cima, de costas")
	ok(h.gait < 0.1, "para de mover as pernas ao parar")
	# Sentar cura; andar levanta.
	h.hp = 10.0
	a.sit()
	run(5.0)
	ok(h.pose == "sit" and h.hp > 25.0 and h.crouch < 1.0, "descansar recupera vida sem agachar")
	world.step(0.05, Vector2(0, 1))
	world.step(0.05, Vector2(0, 1))
	ok(a.mode == "" and h.pose == "", "andar levanta")
	# Barraca.
	ok(a.camp().contains("praça"), "não acampa na praça")
	h.grid_pos = Vector2(world.free_near(World.START_HALL + Vector2i(14, 14))) + Vector2(0.5, 0.5)
	world.step(0.05)
	var e := world.enemies.spawn("goblin", h.grid_pos + Vector2(5, 0))
	ok(a.camp().contains("Perigo"), "não acampa com inimigo perto")
	world.enemies.release(e)
	world.step(0.05)
	h.hp = 10.0
	var wood := Game.stock.get_amount("wood")
	var err := a.camp()
	ok(err == "" and a.camp_props.size() == 2 and Game.stock.get_amount("wood") == wood - 10, "arma a barraca " + err)
	run(8.0)
	ok(h.rested > 100.0 and h.hp > 100.0, "fogueira descansa e cura (%d)" % h.hp)
	# Pescar: perde quem demora, ganha quem puxa na hora.
	var c := shore(World.START_HALL)
	ok(c.x >= 0, "há água alcançável")
	a.stop()
	h.clear_orders()
	h.grid_pos = Vector2(c) + Vector2(0.5, 0.5)
	h.aim = Vector2.ZERO
	world.step(0.05)
	ok(a.fish() == "" and a.mode == "fish", "lança a linha")
	a.reel()
	ok(Game.fish_caught == 0 and a.mode == "fish", "puxar cedo não pega nada")
	run(10.0, func(): return a.biting)
	ok(a.biting, "o peixe morde")
	run(3.0, func(): return not a.biting)
	ok(not a.biting and Game.fish_caught == 0, "demorar deixa escapar")
	var food := Game.stock.get_amount("food") + Game.stock.get_amount("gold")
	for k in 4:
		run(10.0, func(): return a.biting)
		world.interact()
	ok(Game.fish_caught == 4 and Game.stock.get_amount("food") + Game.stock.get_amount("gold") > food, "pesca rende recursos: %d peixes, %d -> %d (teto %d), modo %s" % [Game.fish_caught, food, Game.stock.get_amount("food") + Game.stock.get_amount("gold"), Game.stock.capacity, a.mode])
	ok(h.pose == "fish" and h.tool.visible, "vara na mão")
	e = world.enemies.spawn("goblin", h.grid_pos + Vector2(1, 0))
	h.take_damage(5.0)
	world.step(0.05)
	ok(a.mode == "", "levar dano interrompe")
	world.enemies.release(e)
	# Barraca e descanso no salvamento.
	var at := a.camp_cell
	world.save_game()
	Game.load_game()
	await new_world()
	ok(world.actions.camp_cell == at and world.units.hero.rested > 10.0 and Game.fish_caught == 4, "barraca, descanso e pesca salvos")

func test_life() -> void:
	await new_world()
	rich()
	var life := world.life
	var v := world.villages.capital()
	var h := world.units.hero
	# Conversa.
	var u: Unit = world.units.idle_villagers()[0]
	h.grid_pos = u.grid_pos + Vector2(1, 0)
	world.step(0.05)
	var before := v.goodwill
	var t := world.actions.talk_target()
	ok(t != null, "morador ao alcance da conversa")
	world.actions.talk(t)
	ok(t.cheer > 100.0 and v.goodwill > before and not world.fx.bubbles.is_empty() and t.nick != "", "conversa anima %s" % t.nick)
	# Moradores ociosos passeiam.
	h.grid_pos += Vector2(30, 0)
	var where := {}
	for x in world.units.idle_villagers(): where[x] = x.grid_pos
	run(40.0)
	ok(where.keys().any(func(x): return x.grid_pos.distance_to(where[x]) > 1.0), "ociosos passeiam")
	# Felicidade muda o ritmo.
	v.mood = 10.0
	var low := life.work_bonus(v)
	var slow := life.growth_bonus(v)
	v.mood = 90.0
	ok(life.work_bonus(v) > low * 1.2 and life.growth_bonus(v) > slow * 1.5, "gente feliz trabalha e cresce mais")
	# Pedidos.
	life.requests = [{"kind": "give", "what": "wood", "need": 60, "have": 0, "text": "Madeira", "gold": 14, "who": "Caio"}, {"kind": "kill", "need": 2, "have": 0, "text": "Monstros", "gold": 14, "who": "Vera"}]
	var gold := Game.stock.get_amount("gold")
	ok(life.deliver(life.requests[0]) == "" and Game.stock.get_amount("gold") == gold + 14, "entrega paga ouro")
	for k in 2: world.enemies.hit(world.enemies.spawn("goblin", h.grid_pos + Vector2(3, 0)), 9999.0, "physical", true)
	ok(life.requests.is_empty() and Game.requests_done == 2, "caçar conclui pedido")
	run(60.0, func(): return not life.requests.is_empty())
	ok(not life.requests.is_empty(), "novos pedidos chegam")
	# Estágios: do povoado à Vila, com metas reais.
	ok(v.stage == 0, "começa como acampamento")
	for id in ["house", "house", "house", "farm", "sawmill", "barracks", "archer_tower", "archer_tower", "archer_tower"]:
		ok(instant(id) != null, "ergue " + id)
	for k in 16: world.units.spawn("villager", world.free_near(World.START_HALL + Vector2i(k % 6, 6)), v)
	v.hall.level = 3
	world.villages.recount()
	run(4.0)
	ok(v.stage == 2, "chega a Aldeia e espera a Taverna (estágio %d)" % v.stage)
	var strong := v.hall.max_hp()
	instant("tavern")
	instant("market", 2)
	world.villages.recount()
	run(60.0, func(): return v.stage >= 3)
	ok(v.stage == 3 and v.mood >= 55.0, "a Taverna leva a Vila (humor %d)" % v.mood)
	ok(v.hall.max_hp() > strong and v.decorated == 3 and Game.best_stage == 3, "bônus e enfeites do estágio")
	gold = Game.stock.get_amount("gold")
	run(20.0)
	ok(Game.stock.get_amount("gold") > gold, "mercado rende ouro")
	gold = Game.stock.get_amount("gold")
	ok(life.sell("wood", 2) == "" and Game.stock.get_amount("gold") == gold + VillageLife.price("wood", 2), "vende madeira")
	# Salvamento.
	var mood := v.mood
	var nick := u.nick
	world.save_game()
	Game.load_game()
	await new_world()
	v = world.villages.capital()
	ok(v.stage == 3 and absf(v.mood - mood) < 1.0 and v.decorated == 3 and not world.life.requests.is_empty(), "estágio, humor e pedidos salvos")
	ok(world.units.list.any(func(x): return x.nick == nick), "nomes salvos")
	# Prefeitura: decretos, vagas e discurso.
	await new_world()
	var cv := world.villages.capital()
	cv.stage = 0
	cv.decrees.clear()
	ok(VillageLife.decree_slots(cv) == 1 and VillageLife.title(cv) == "Líder do acampamento", "começa com um decreto")
	ok(world.life.toggle_decree(cv, "taxes") == "" and cv.decrees.has("taxes"), "decreta impostos")
	ok(world.life.toggle_decree(cv, "effort") != "", "sem vaga para o segundo decreto")
	ok(world.life.toggle_decree(cv, "watch") != "", "guarda noturna exige estágio")
	var g0 := Game.stock.get_amount("gold")
	run(40.0)
	ok(Game.stock.get_amount("gold") > g0, "impostos rendem ouro")
	ok(world.life.mood_parts(cv).any(func(p): return p[0] == "Decreto: Impostos" and p[1] < 0.0), "impostos pesam na felicidade")
	ok(world.life.speech(cv) == "" and world.life.speech(cv) != "", "discursa uma vez por dia")
	world.life.toggle_decree(cv, "taxes")
	ok(cv.decrees.is_empty(), "revoga decreto")
	# Bioma do vale muda com a semente e mexe na coleta.
	var kinds := {}
	for s in [100, 102, 106, 107, 1207]:
		var m := MapGenerator.generate(s)
		kinds[m.biome] = m.region_tile(0)
	MapGenerator.lush = world.map.biome == 3
	ok(kinds.size() == 5, "cinco biomas para o vale (%d)" % kinds.size())
	ok(MapGenerator.START_BIOMES[2].rate.wood < 1.0 and MapGenerator.START_BIOMES[1].rate.food < 1.0, "deserto tem pouca madeira e gelo pouca comida")
	# Biomas novos (geração 2): aparecem nas regiões, às vezes no vale; a geração 1 não muda.
	var news := {}
	var new_starts := 0
	for s in range(500, 560):
		var pm := MapGenerator.new()
		pm.gen = 2
		pm.pick_regions(s)
		var count := 0
		for i in MapGenerator.REGIONS.size():
			if Biomes.is_new(pm.region_tile(i)):
				news[pm.region_tile(i)] = true
				count += 1
		ok(count >= Biomes.MIN_NEW, "semente %d: %d biomas novos" % [s, count])
		new_starts += 1 if pm.biome >= MapGenerator.START_BIOMES.size() else 0
	ok(news.size() == Biomes.COUNT, "todos os biomas novos aparecem (%d)" % news.size())
	ok(new_starts > 10 and new_starts < 40, "vale de bioma novo às vezes (%d de 60)" % new_starts)
	var g1 := MapGenerator.generate(106)
	var g2 := MapGenerator.generate(106, 2)
	ok(g1.biome == MapGenerator.biome_of(106) and not g1.region_tiles.any(func(t): return Biomes.is_new(t)), "geração 1 sem biomas novos")
	ok(g1.tiles.size() == g2.tiles.size() and MapGenerator.generate(106, 2).nodes == g2.nodes, "geração 2 determinística")
	ok(g2.nodes.keys().all(func(c): return Db.scenery.has(MapGenerator.node_sprite(g2.nodes[c], g2.tile(c), c))), "todo recurso tem sprite")
	# Demolir devolve chamados pagos.
	await new_world()
	rich()
	var dh := instant("house")
	dh.queue.append("villager")
	Game.stock.amounts["food"] = 0
	var food0 := Game.stock.get_amount("food")
	world.buildings.demolish(dh)
	ok(Game.stock.get_amount("food") >= food0 + VillageManager.FOOD_PER_VILLAGER, "demolir devolve o chamado")
	# Rebrota natural e nós maiores.
	await new_world()
	var hall_c := world.villages.capital().hall.cell
	var tree_c: Vector2i = world.nodes.keys().filter(func(c): return world.nodes[c] == "tree")[0]
	ok(world.node_amount(tree_c) >= 110.0, "árvore rende 110 ou mais")
	var before_n := world.nodes.size()
	var made := 0
	for k in 5:
		made += world.spread_nodes(6)
	ok(made > 0 and world.nodes.size() == before_n + made, "recursos se espalham (%d novos)" % made)
	var bad := world.nodes.keys().filter(func(c): return not world.map.original.has(c) and Vector2(c - hall_c).length() < 9.0)
	ok(bad.is_empty(), "nada brota no centro da vila")
	var walled := world.nodes.keys().filter(func(c):
		for b in world.buildings.list:
			if not world.map.original.has(c) and Vector2(c - b.cell).length() < 1.5:
				return true
		return false)
	ok(walled.is_empty(), "nada brota grudado em construções")
	var crowded := 0
	for k in 40:
		crowded += world.spread_nodes(6)
	var ring := 0
	var full := 0
	for y in range(-28, 29):
		for x in range(-28, 29):
			var d := Vector2(x, y).length()
			if d >= 9.0 and d <= 28.0:
				ring += 1
				if world.nodes.has(hall_c + Vector2i(x, y)):
					full += 1
	ok(float(full) / ring < 0.35, "a área não fica entupida (%d%%)" % (100 * full / ring))
	var cap := world.villages.capital()
	cap.stage = 3
	ok(world.node_full(tree_c) > 110.0, "estágio da vila aumenta o rendimento")
	cap.stage = 0

func test_sound() -> void:
	for id in ["cast", "splash", "talk", "coin", "chop", "pick", "hammer", "sword", "victory"]:
		Sound.counts.erase(id)
		Sound.play(id)
		ok(Sound.counts.get(id, 0) == 1, "som " + id)
	Game.settings.mute = true
	Sound.apply_volume()
	ok(AudioServer.is_bus_mute(0) or AudioServer.is_bus_mute(AudioServer.get_bus_index("Musica")), "silenciar")
	Game.settings.mute = false
	Game.settings.music = 35
	Sound.apply_volume()
	var low := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))
	Game.settings.music = 70
	Sound.apply_volume()
	ok(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")) > low, "volume da música")
	# O golpe da ferramenta toca na hora em que bate.
	await new_world()
	world.units.assign("wood", world.units.idle_villagers())
	Sound.counts.erase("chop")
	world.move_camera(world.units.idle_villagers()[0].position if not world.units.idle_villagers().is_empty() else world.units.list[1].position)
	var hits := 0
	for k in 1200:
		world.step(0.05)
		hits += world.units.list.filter(func(u): return u.hit_now and u.res_kind == "wood").size()
	ok(hits > 20, "machadadas sincronizadas (%d)" % hits)

## Erros relatados por quem jogou: cada um vira um teste.
func test_bugs() -> void:
	await new_world()
	rich()
	# 1. Obra do quartel atravessa a noite inteira, com monstros em volta, e é retomada de manhã.
	var at := spot("barracks", World.START_HALL + Vector2i(1, 1))
	ok(world.buildings.try_build("barracks", at) == "", "começa o quartel")
	var b: Building = world.buildings.occupied[at]
	run(8.0)
	var builder: Unit = world.units.list.filter(func(u): return u.job == Unit.Job.BUILD)[0]
	var done := b.progress
	b.build(1.0) if done == 0.0 else null
	done = b.progress
	ok(done < 1.0, "quartel ainda em obra ao anoitecer")
	world.start_night()
	for k in 6:
		var e := world.enemies.spawn("orc", b.center() + Vector2.from_angle(k) * 3.0)
		e.village = b.village
	b.take_damage(99999.0)
	run(400.0, func(): return not world.is_night)
	ok(is_instance_valid(b) and world.buildings.list.has(b) and not b.ruined and b.progress >= done, "obra sobrevive à noite")
	run(60.0, func(): return b.progress >= 1.0)
	ok(b.progress >= 1.0 and b.working(), "construtores retomam e terminam")
	ok(is_instance_valid(builder), "construtor vivo")
	# Salvamento antigo com obra arruinada volta como obra.
	var d := b.to_dict()
	d.progress = 0.4
	d.ruined = true
	world.save_game()
	Game.world_data.buildings = Game.world_data.buildings.filter(func(x): return x.id != "barracks") + [d]
	await new_world()
	var again := world.buildings.list.filter(func(x): return x.data.id == "barracks")
	ok(again.size() == 1 and not again[0].ruined, "obra perdida em jogo salvo é recuperada")
	run(5.0)
	# Construção pronta que cai vira escombros e pode ser reconstruída.
	rich()
	var h := instant("house")
	h.take_damage(99999.0)
	ok(h.ruined and world.buildings.list.has(h) and world.buildings.try_repair(h) == "" and h.working(), "escombros podem ser refeitos")
	# 2. Ninguém atravessa objetos: simula trabalho, obras e passeio por alguns minutos.
	var v := world.villages.capital()
	v.stage = 4
	world.villages.decorate_stage(v)
	var props := v.decor.filter(func(s): return s.visible and s.get_meta("solid"))
	ok(props.size() >= 6 and props.all(func(s): return world.is_solid(s.get_meta("cell"))), "poço, barracas e postes são sólidos")
	for k in 14:
		world.units.spawn("villager", world.free_near(World.START_HALL + Vector2i(k % 7 - 2, 6)), v)
	var folk := world.units.idle_villagers()
	for k in folk.size():
		if k % 3 < 2:
			world.units.assign(["wood", "stone", "food"][k % 3], [folk[k]])
	var bad := 0
	var checks := 0
	for k in 3600:
		world.step(0.05, Vector2.from_angle(k / 70.0) if k % 400 < 200 else Vector2.ZERO)
		if k % 300 == 10:
			for id in ["house", "wall", "farm"]:
				var c := spot(id, World.START_HALL + Vector2i(1, 1), 12)
				if c.x >= 0: world.buildings.try_build(id, c)
		for u in world.units.list:
			if u.sheltered_in == null and u.alive:
				checks += 1
				if world.is_solid(u.cell()):
					bad += 1
					if bad < 4: print("DENTRO ", u.label(), " ", u.job, " ", u.cell(), " ", world.buildings.occupied.get(u.cell()), " nó ", world.nodes.get(u.cell()))
	print("%d posições conferidas, %d dentro de algo" % [checks, bad])
	ok(bad == 0, "ninguém dentro de objeto sólido")
	# 3. A ferramenta fica no punho em todas as classes e direções.
	var hero := world.units.hero
	for c in HeroClass.ORDER:
		hero.set_sheet(c)
		for side in [Vector2(1, -1), Vector2(-1, 1)]:
			hero.aim = Vector2.ZERO
			hero.face(side)
			hero.pose = ""
			hero.working = true
			hero.res_kind = "wood"
			hero.job = Unit.Job.GATHER
			world.cam_pos = hero.position
			world._update_view()
			for k in 25:
				hero.animate(0.05)
				var arm: Dictionary = Unit.ARMS[c]
				var hand := hero._spot(arm.pivot + (arm.fist - arm.pivot).rotated(hero.sprite.material.get_shader_parameter("swing")))
				if not hero.tool.visible or hero.tool.position.distance_to(hand) > 1.0 or signf(hero.tool.scale.x) != (-1.0 if hero.sprite.flip_h else 1.0):
					ok(false, "ferramenta na mão de " + c)
					break
	ok(true, "ferramentas conferidas")
	# 4. Herói encostado em parede nunca trava.
	hero.working = false
	var stuck := 0
	for k in 60:
		var c := world.free_near(World.START_HALL + Vector2i(k % 12 - 4, k / 5 - 3))
		for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			hero.grid_pos = Vector2(c) + Vector2(0.01 + 0.98 * (k % 2), 0.02 + 0.96 * (k / 2 % 2))
			var from := hero.grid_pos
			world.units.hero_input = dir
			for q in 12: world.units._drive(hero, 0.05)
			stuck += int(hero.grid_pos.distance_to(from) < 0.1)
	ok(stuck == 0, "herói não trava encostado (%d)" % stuck)
	# 5. Cada semente gera um mundo diferente e sempre jogável.
	var layouts := {}
	for s in [11, 222, 3333, 44444]:
		var m := MapGenerator.generate(s)
		layouts[m.tiles.hex_encode().md5_text()] = true
		ok(m.pois.size() >= 20, "semente %d: %d locais" % [s, m.pois.size()])
		for y in range(-9, 10):
			for x in range(-9, 10):
				if m.tile(World.START_HALL + Vector2i(x, y)) == MapGenerator.T.WATER:
					ok(false, "água no início da semente %d" % s)
		var twin := MapGenerator.generate(s)
		ok(twin.tiles == m.tiles and twin.nodes == m.nodes, "semente %d repete o mesmo mundo" % s)
		Game.new_state()
		Game.seed_value = s
		await new_world()
		for i in MapGenerator.REGIONS.size():
			world.find_path(world.free_near(World.START_HALL + Vector2i(1, 6)), world.free_near(world.map.spots[i] + Vector2i(5, 5)))
			ok(world.path_ok, "semente %d: chega a %s" % [s, MapGenerator.REGIONS[i].name])
	ok(layouts.size() == 4, "mundos diferentes")
	# 6. Recursos perto da vila voltam depois de colhidos.
	for c in world.nodes.keys():
		if Vector2(c - World.START_HALL).length() < 25.0:
			world.harvest(c, 9999.0)
	world._replenish_nodes()
	var near := {}
	for c in world.nodes:
		if Vector2(c - World.START_HALL).length() < 25.0:
			near[world.nodes[c]] = near.get(world.nodes[c], 0) + 1
	for kind in World.NEARBY:
		ok(near.get(kind, 0) >= World.NEARBY[kind] * 3 / 4, "%s de volta: %d" % [kind, near.get(kind, 0)])

## Explorador não luta; heróis são chamados, evoluem, equipam e o saque só é dele.
func test_herois() -> void:
	await new_world()
	rich()
	var h := world.units.hero
	var champs := world.champions.all()
	ok(champs.size() == 1 and champs[0].champ["class"] == "guerreiro", "começa com um guerreiro")
	var war: Unit = champs[0]
	# O explorador apanha mas não revida.
	var e := world.enemies.spawn("goblin", h.grid_pos + Vector2(1, 0))
	war.visible = false
	war.alive = false
	war.revive = 999.0
	var full := e.hp
	for k in 60: world.units.tick(0.05)
	ok(e.hp == full, "explorador não ataca")
	world.enemies.release(e)
	war.alive = true
	war.visible = true
	war.hp = war.max_hp()
	# Chamar o herói para um inimigo distante.
	e = world.enemies.spawn("goblin", war.grid_pos + Vector2(9, 0))
	ok(world.champions.call_to(e) == "" and war.job == Unit.Job.ATTACK, "herói atende o chamado")
	run(20.0, func(): return not e.alive)
	ok(not e.alive, "herói mata o alvo")
	ok(world.loot.pending() > 0, "monstro larga moedas")
	var gold := Game.stock.get_amount("gold")
	var coins := world.loot.pending()
	h.grid_pos = world.loot.drops[0].at
	for k in 40: world.loot.tick(0.05)
	ok(Game.stock.get_amount("gold") > gold and world.loot.pending() < coins, "explorador recolhe as moedas")
	# Chamar um herói: precisa de Quartel e chega andando.
	var people := world.villages.population()
	ok(world.champions.promote_error("arqueiro") != "", "sem Quartel não chama herói")
	var qb := instant("barracks")
	ok(world.champions.promote("arqueiro") == "" and world.champions.coming() == 1, "arqueiro chamado ao Quartel")
	run(Champions.REVIVE + BuildingManager.HERO_TIME, func(): return world.champions.all().size() == 2)
	ok(world.champions.all().size() == 2 and world.villages.population() == people, "arqueiro chega sem gastar morador")
	ok(world.champions.promote("mago") != "", "mago exige Centro 3")
	# Nível, pontos e equipamento.
	var hp := war.max_hp()
	world.champions.gain_xp(war, 500)
	ok(war.champ.level > 3 and war.champ.points > 0 and war.max_hp() > hp, "herói sobe de nível")
	var dmg := world.champions.damage(war)
	ok(world.champions.spend(war, "power") and world.champions.damage(war) > dmg, "ponto em força aumenta o dano")
	Gear.store({"slot": "weapon", "rarity": 3, "stat": "dmg", "name": "Lâmina de teste"})
	dmg = world.champions.damage(war)
	world.champions.equip(war, Game.gear.size() - 1)
	ok(world.champions.damage(war) > dmg and war.champ.gear.weapon.name == "Lâmina de teste", "equipamento aumenta o dano")
	# Cair não é perder o herói.
	war.take_damage(999999.0)
	run(Champions.REVIVE + 2.0)
	ok(war.alive and war.visible, "herói volta depois de cair")
	# Salvamento.
	var level: int = war.champ.level
	world.loot.drop_coins(h.grid_pos + Vector2(6, 0), 7)
	var pend := world.loot.pending()
	world.save_game()
	Game.load_game()
	await new_world()
	var back := world.champions.all().filter(func(u): return u.champ["class"] == "guerreiro")
	ok(world.champions.all().size() == 2 and back.size() == 1 and back[0].champ.level == level and back[0].champ.gear.weapon.name == "Lâmina de teste", "heróis e equipamentos salvos")
	ok(world.loot.pending() == pend, "moedas no chão salvas")
	# Torres: baratas no começo, três novas, e a melhoria conta o que mudou.
	rich()
	world.villages.capital().hall.level = 3
	world.villages.capital().hall.restore()
	ok(world.buildings.build_cost(Db.buildings.archer_tower).wood <= 30 and Db.buildings.archer_tower.build_time <= 10.0, "torre básica barata e rápida")
	var got: Array = []
	var listen := func(_b, lines): got.assign(lines)
	Events.upgraded.connect(listen)
	for id in ["ballista_tower", "frost_tower", "fire_tower"]:
		var t := instant(id)
		ok(t != null and t.working(), "constrói " + id)
		var foe := world.enemies.spawn("orc", t.center() + Vector2(3, 0))
		foe.stun_time = 99.0
		var before := foe.hp
		for k in 60:
			world.combat.tick(0.05)
			world.enemies.tick(0.05)
		ok(foe.hp < before, id + " causa dano")
		if id == "frost_tower":
			ok(foe.slow_factor > 0.3, "gelo deixa lento")
		if id == "fire_tower":
			ok(foe.burn > 0.0, "fogo queima")
		if foe.alive:
			world.enemies.release(foe)
		world.buildings.try_upgrade(t)
		world.buildings.finish_upgrade(t)
		ok(t.level == 2 and got.size() >= 2, "melhoria de %s: %s" % [id, ", ".join(PackedStringArray(got))])
	Events.upgraded.disconnect(listen)
	ok(Sound.counts.get("upgrade", 0) > 0, "toca a fanfarra")
	ok(WaveManager.make_plan(1).waves >= 2 and WaveManager.make_plan(20).waves == 4, "noites em várias levas")
	# Montaria: comprada em ordem, deixa mais rápido e desce para pescar.
	await new_world()
	rich()
	var rider := world.units.hero
	Game.mount = 0
	Game.riding = false
	Game.stats.level = 1
	var walk := rider.move_speed()
	ok(Game.buy_mount(1) != "" and Game.mount == 0, "montaria exige nível")
	Game.stats.level = 9
	ok(Game.buy_mount(1) == "" and Game.mount == 1 and rider.move_speed() > walk * 1.25, "burro deixa mais rápido")
	ok(Game.buy_mount(1) != "", "cavalo exige Centro 3")
	var donkey := rider.move_speed()
	ok(Game.buy_mount(5) == "" and Game.buy_mount(5) == "" and rider.move_speed() > donkey * 1.4 and Game.mount_error(5) != "", "melhora até o corcel")
	rider.animate(0.05)
	ok(rider.saddle != null and rider.saddle.visible, "cavalo aparece")
	rider.pose = "sit"
	rider.animate(0.05)
	ok(not rider.steed.visible and rider.move_speed() < donkey, "desce para sentar")
	world.save_game()
	Game.load_game()
	ok(Game.mount == 3 and Game.riding, "montaria salva")
	# Rota visível e defesas longe da vila.
	await new_world()
	rich()
	world.routes.toggle(true)
	var v: Village = world.villages.capital()
	ok(not world.routes.paths.is_empty() and world.routes.paths.all(func(p): return p.points.size() > 10), "rota desenhada do ponto de entrada até a vila")
	var last: Vector2 = world.routes.paths[0].points[-1]
	ok(last.distance_to(v.center()) < 6.0, "rota termina na vila: %.1f" % last.distance_to(v.center()))
	world.routes.toggle(false)
	var limit := world.buildings.radius_of(v)
	var far := Vector2i(-1, -1)
	var path: PackedVector2Array = []
	world.routes.rebuild()
	for p: Vector2 in world.routes.paths[0].points:
		if p.distance_to(v.center()) > limit + 4.0:
			far = Vector2i(p)
	ok(far.x >= 0, "há rota fora do território")
	for y in range(-4, 6):
		for x in range(-4, 6):
			var c := far + Vector2i(x, y)
			if world.nodes.has(c): world.harvest(c, 9999.0)
			world.exploration.revealed[c.y * MapGenerator.SIZE + c.x] = 1
	var spot_far := Vector2i(-1, -1)
	for y in range(-3, 4):
		for x in range(-3, 4):
			if spot_far.x < 0 and world.buildings.placement_error(Db.buildings.archer_tower, far + Vector2i(x, y)) == "":
				spot_far = far + Vector2i(x, y)
	ok(spot_far.x >= 0, "torre longe da vila é permitida")
	ok(spot_far.x >= 0 and world.buildings.placement_error(Db.buildings.house, spot_far) == "Fora do território da vila", "casa continua só no território")
	# Barra de heróis e visual por nível de torre.
	await new_world()
	rich()
	instant("barracks")
	world.champions.promote("arqueiro")
	run(BuildingManager.HERO_TIME + 1.0, func(): return world.champions.all().size() == 2)
	var bar: HeroBar = HeroBar.new(preload("res://scripts/ui/ui_manager.gd").new())
	bar.ui.world = world
	bar.select_all()
	ok(world.selection.size() == 2, "Todos seleciona os dois heróis")
	bar.pick(world.champions.all()[0], false)
	ok(world.selection.size() == 1, "clique seleciona um")
	bar.pick(world.champions.all()[1], true)
	ok(world.selection.size() == 2, "Shift soma")
	var foe := world.enemies.spawn("goblin", world.villages.capital().center() + Vector2(10, 0))
	bar.attack()
	ok(world.champions.all().all(func(u): return u.job == Unit.Job.ATTACK and u.target == foe), "Atacar manda todos")
	world.units.order_move(world.champions.all(), Vector2(World.START_HALL) + Vector2(8, 8))
	ok(world.champions.all().all(func(u): return u.home == u.post), "herói fica onde foi mandado")
	bar.ui.free()
	bar.free()
	var seen := {}
	var tower := instant("archer_tower")
	for n in range(1, 11):
		tower.level = n
		tower.refresh()
		seen[tower.sprite_id()] = ResourceLoader.exists("res://assets/scenery/%s.png" % tower.sprite_id())
	ok(seen.size() == 10 and seen.values().all(func(x): return x), "um desenho diferente por nível")

## Demo: limites ligados pela bandeira, sem mexer no jogo completo.
func test_demo() -> void:
	await new_world()
	var w := world
	ok(Game.demo == OS.has_feature("demo"), "bandeira de demo segue a exportação")
	print("DEMO_FEATURE ", OS.has_feature("demo"))
	Game.demo = false
	ok(w.champions.promote_error("guerreiro") != Game.DEMO_LOCKED + ": a demo tem só o explorador", "jogo completo: heróis liberados")
	Game.demo = true
	ok(w.champions.promote_error("guerreiro").begins_with(Game.DEMO_LOCKED), "demo: não recruta heróis")
	var hall: Building = w.villages.capital().hall
	hall.level = Game.DEMO_HALL
	ok(w.buildings.upgrade_error(hall) == Game.DEMO_LOCKED, "demo: Centro para no nível %d" % Game.DEMO_HALL)
	hall.level = 1
	ok(w.buildings.upgrade_error(hall) != Game.DEMO_LOCKED, "demo: Centro melhora até o limite")
	Game.mount = 1
	ok(Game.mount_error(9) == Game.DEMO_LOCKED, "demo: só o burro")
	Game.mount = 0
	Game.tasks_done = 7
	TaskGuide.check(w)
	ok(Game.tasks_done != 7, "demo: pula a tarefa de chamar herói")
	for u in w.units.list:
		if u.data.civilian and u.alive:
			w.villages.call_to_shelter()
			break
	Game.wave = Game.DEMO_WAVES + 1
	var fired := [false]
	var on_end := func(): fired[0] = true
	Events.demo_finished.connect(on_end)
	w.start_night()
	ok(not w.is_night and fired[0], "demo: a noite %d não começa" % (Game.DEMO_WAVES + 1))
	ok(w.units.list.all(func(u): return not u.data.civilian or u.sheltered_in == null), "demo: o povo sai do abrigo quando a noite não vem")
	Events.demo_finished.disconnect(on_end)
	Game.demo = false
	Game.wave = Game.DEMO_WAVES + 1
	w.start_night()
	ok(w.is_night, "jogo completo: noite %d normal" % (Game.DEMO_WAVES + 1))
	Game.wave = 1

## Correções da auditoria 0.7.1.
func test_auditoria() -> void:
	Game.demo = true
	Game.world_data = {}
	await new_world()
	ok(world.champions.all().size() == 1, "demo: só o guerreiro inicial")
	Game.demo = false
	Game.world_data = {}
	await new_world()
	ok(world.champions.all().size() == 1, "jogo completo: começa com o guerreiro")
	var e: Enemy = world.enemies.spawn("lich", Iso.to_screen(world.villages.capital().hall.center()) + Vector2(60, 0))
	if e:
		var info: Dictionary = Db.units_anim[e.walk_sheet]
		e.facing = 1.0
		e.animate(0.016)
		var right := e.sprite.offset.x
		e.facing = -1.0
		e.animate(0.016)
		ok(is_equal_approx(right, -float(info.x)) and is_equal_approx(e.sprite.offset.x, -(float(info.w) - float(info.x))), "chefe virado espelha a âncora")
	else:
		ok(false, "não achei como criar um inimigo no teste")

## Demo: a primeira noite tem de ser vencível com a vila inicial.
func test_demo_noite() -> void:
	Game.demo = true
	Game.world_data = {}
	await new_world()
	world.time_left = 12.0
	world.step(0.05)
	run(11.5)
	var report: Dictionary = await run_night(200.0)
	print("demo onda 1: ", report)
	ok(not report.is_empty() and report.victory, "demo: vence a primeira noite")
	Game.demo = false

## Montaria com as folhas novas do pacote.
func test_montaria() -> void:
	await new_world()
	var h: Unit = world.units.hero
	Game.riding = true
	for look in [2, 1, 0, 17]:
		Game.look = HeroClass.clean({"visual": look})
		h.dress_hero()
		for tier in 3:
			Game.mount = tier + 1
			h.moving = true
			h.facing = Iso.to_grid(Vector2(1, 0.2))
			for k in 4:
				h.position += Vector2(2, 0)
				h.animate(0.03)
			var kind: String = Unit.MOUNT_SHEETS[tier]
			var want := "explorer_%02d_on_%s_walk" % [look, kind]
			ok(h.saddle != null and h.saddle.visible and h.saddle.texture == Db.tex("anim/units/" + want), "aparência %d monta com %s" % [look, want])
			ok(not h.steed.visible, "montaria antiga escondida (%s)" % kind)
			ok(h.sprite.self_modulate.a == 0.0, "corpo antigo escondido montado (%d)" % look)
			h.moving = false
			h.animate(0.03)
			var rest := "explorer_%02d_on_%s_idle" % [look, kind]
			ok(h.saddle.visible and h.saddle.texture == Db.tex("anim/units/" + rest), "parado montado usa %s" % rest)
	Game.riding = false
	h.animate(0.03)
	ok(not h.saddle.visible, "desmontado: folha da montaria some")
	Game.mount = 0

## HUD recolhível: cada painel, o atalho de todos e o estado salvo.
func test_hud() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	Game.look = HeroClass.clean({"name": "Lia"})
	main.start_game(false)
	await get_tree().process_frame
	var hud: Hud = main.ui.hud
	Game.settings.hud_folded = []
	hud._apply_folds()
	ok(hud.clock_controls.visible and hud.task_body.visible and hud.mini_map.visible, "tudo aberto no começo")
	hud.set_folded("clock", true)
	ok(not hud.clock_controls.visible and hud.clock_panel.visible, "relógio recolhe só os botões")
	ok("clock" in Game.settings.hud_folded, "estado vai para as configurações")
	hud.toggle_all_folds()
	ok(not hud.task_body.visible and not hud.mini_map.visible and hud.menu_buttons[0][0].text == "", "U recolhe todos")
	hud.toggle_all_folds()
	ok(hud.task_body.visible and hud.mini_map.visible and hud.menu_buttons[0][0].text != "" and Game.settings.hud_folded.is_empty(), "U abre todos")
	main.queue_free()
	await get_tree().process_frame

## 0.8: raridade, garantia, elites, noites-surpresa, bênção, santuários, sonhos e final.
func test_v08() -> void:
	await new_world()
	# raridade: 20000 peças comuns de onda 1
	var seen := [0, 0, 0, 0]
	Game.gear_pity = 0
	for i in 20000:
		seen[int(Gear.roll(1.0).rarity)] += 1
	print("raridade onda 1: ", seen)
	ok(seen[3] < 200 and seen[2] < 1000 and seen[1] < 3200, "itens bons são raros (lendário <1%, épico <5%)")
	Game.gear_pity = Gear.PITY - 1
	var forced := Gear.roll(0.0)
	ok(int(forced.rarity) >= 2 and Game.gear_pity == 0, "garantia: Épico depois de %d peças" % Gear.PITY)
	ok(int(Gear.roll(0.0, 1).rarity) >= 1, "chefe garante pelo menos Raro")
	ok(Loot.GEAR_CHANCE < 0.02, "monstros largam equipamento com menos frequência")
	# elite
	var e: Enemy = world.enemies.spawn("orc", Iso.to_screen(world.villages.capital().hall.center()) + Vector2(80, 0))
	var base_hp := e.hp_max
	e.make_elite()
	ok(e.elite and is_equal_approx(e.hp_max, base_hp * Enemy.ELITE_HP), "elite tem vida extra")
	var elites0 := Game.elites
	var gear0: int = world.loot.drops.filter(func(d): return not d.gear.is_empty()).size()
	world.enemies.hit(e, 999999.0, "physical", true)
	ok(Game.elites == elites0 + 1, "elite abatido conta")
	ok(world.loot.drops.filter(func(d): return not d.gear.is_empty()).size() > gear0, "elite larga equipamento")
	var fresh: Enemy = world.enemies.spawn("orc", Iso.to_screen(world.villages.capital().hall.center()) + Vector2(80, 0))
	ok(not fresh.elite and fresh.sprite.self_modulate == Color.WHITE, "inimigo reaproveitado volta a ser comum")
	world.enemies.release(fresh)
	# noites-surpresa
	var kinds := {}
	for w in range(4, 120):
		for m in WaveManager.make_plan(w).mods:
			kinds[m] = true
			if m == "redmoon":
				ok(WaveManager.make_plan(w).sides.size() == 1, "Lua Vermelha vem por um lado só (onda %d)" % w)
				break
	ok(kinds.has("calm") and kinds.has("redmoon") and kinds.has("embers"), "noites-surpresa aparecem: %s" % str(kinds.keys()))
	var a: Array = WaveManager.make_plan(13).mods
	ok(a == WaveManager.make_plan(13).mods, "presságio é o mesmo dentro da partida (a tela de preparação acerta)")
	var nb := WaveManager.next_boss(3)
	ok(nb[0] == 2 and Db.enemies[nb[1]].boss, "contador de chefe: 2 noites")
	# santuários
	ok(world.shrines.cells.size() == 6, "seis santuários no mapa")
	var g0 := Game.stats.talents.total("gather")
	world.shrines.use(0)
	ok(world.shrines.guards_left(0) > 0, "despertar solta guardiões")
	world.shrines.use(0)
	ok(not Shrines.is_lit(0), "não acende com guardiões vivos")
	for x in world.enemies.active.duplicate():
		if x.camp == Shrines.CAMP:
			world.enemies.hit(x, 999999.0, "physical", true)
	world.shrines.use(0)
	ok(Shrines.is_lit(0) and Game.stats.talents.total("gather") > g0, "santuário aceso dá bônus permanente")
	var d := Game.to_dict()
	Game.from_dict(d)
	ok(Game.shrines == [0], "santuários vão para o save")
	# sonhos e final
	Game.dreams = []
	ok(Shrines.dream_for(5) == 0 and Shrines.dream_for(5) == -1 and Shrines.dream_for(7) == -1, "um sonho a cada 5 noites, sem repetir")
	Game.shrines = [0, 1, 2, 3, 4, 5]
	Game.best_wave = 50
	ok(Shrines.finale_ready(), "seis santuários e a noite 50: a Brasa vai ao Farol")
	Game.shrines = []
	Game.best_wave = 0
	ok(Game.all_milestones().size() >= 35, "marcos até a noite 100")
	ok(not Panels.omens().is_empty(), "gancho do amanhecer tem linhas")

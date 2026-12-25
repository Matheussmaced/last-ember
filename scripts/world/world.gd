## Cena do continente: compõe os sistemas, controla seleção, câmera e o ciclo de dia e noite.
class_name World
extends Node2D

const START_HALL := Vector2i(126, 126)
const NODE_AMOUNT := {"tree": 110.0, "rock": 160.0, "iron": 120.0, "gold": 100.0, "berry": 130.0}
## Rebrota natural: a cada SPREAD_EVERY segundos de dia, recursos se espalham para casas vizinhas.
const SPREAD_EVERY := 40.0
## Chance de cada tipo se espalhar (minério é mais lento que floresta).
const SPREAD_CHANCE := {"tree": 1.0, "berry": 0.8, "rock": 0.45, "iron": 0.3, "gold": 0.25}
## Quantos vizinhos (raio 2) uma casa pode ter antes de parar de receber brotos.
const SPREAD_CROWD := 5
## Quanto de cada recurso cada vila sempre tem por perto (repõe ao amanhecer).
const NEARBY := {"tree": 34, "rock": 10, "iron": 6, "gold": 5, "berry": 8}
const RESPAWN_DAYS := 1
const MAX_POPULATION := 160

var map: MapGenerator
var nodes: Dictionary = {}
var node_left: Dictionary = {}
var depleted: Dictionary = {}
## Velocidade do jogo: 0 pausa o mundo (a câmera continua), 1 a 3 aceleram.
var speed := 1
var spread_timer := SPREAD_EVERY
var terrain_block := PackedByteArray()
var astar := AStarGrid2D.new()
var path_ok := true
var scenery := SceneryStreamer.new()
var entities: Node2D
var buildings: BuildingManager
var villages: VillageManager
var units: UnitManager
var enemies: EnemyManager
var waves: WaveManager
var combat: CombatManager
var exploration: ExplorationManager
var shrines: Shrines
var fx: Effects
var actions: HeroActions
var champions: Champions
var loot: Loot
var routes: Routes
var life: VillageLife
var ground: Polygon2D
var fog: Polygon2D
var vignette: Polygon2D ## acabamento de tela (vinheta e névoa de distância)
var map_texture: ImageTexture
var ground_dirty := true
var ground_version := 0
var critters: Critters
## Enfeites do chão vazio (tufos, troncos, ruínas, coelhos...): só visual.
var details: GroundDetail
var tint: CanvasModulate
var camera: Camera2D
var cam_pos := Vector2.ZERO
var follow := true
var view := Rect2(0, 0, 1280, 720)
var is_night := false
var dusk_called := false
var time_left := 300.0
var night_time := 0.0
var night_kills := 0
var night_gold := 0
var night_lost := 0
var night_fallen := 0
var build_id := ""
var ghost: Sprite2D
var hover := Vector2i.ZERO
var _cursor_t := 0.0
var selected: Building
var selection: Array[Unit] = []
var markers: Array = []
var new_game := false
var visit_timer := 0.0

func _ready() -> void:
	Sound.world = self
	map = MapGenerator.generate(Game.seed_value, 1 if Versus.active else Game.world_gen, not Versus.active)
	nodes = map.nodes
	_setup_paths()
	_setup_ground()
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	fx = Effects.new()
	add_child(fx)
	buildings = BuildingManager.new()
	villages = VillageManager.new()
	units = UnitManager.new()
	enemies = EnemyManager.new()
	waves = WaveManager.new()
	combat = CombatManager.new()
	life = VillageLife.new()
	actions = HeroActions.new()
	champions = Champions.new()
	routes = Routes.new(self)
	add_child(routes)
	loot = Loot.new()
	for m in [buildings, villages, units, enemies, waves, combat, life, actions, champions, loot]:
		m.world = self
		add_child(m)
	exploration = ExplorationManager.new()
	add_child(exploration)
	exploration.setup(self)
	tint = CanvasModulate.new()
	add_child(tint)
	for g in [false, true]:
		var a := Ambience.new()
		add_child(a)
		a.setup(self, g)
	critters = Critters.new()
	add_child(critters)
	critters.setup(self)
	ghost = Sprite2D.new()
	ghost.z_index = 40
	ghost.visible = false
	add_child(ghost)
	camera = Camera2D.new()
	add_child(camera)
	time_left = Game.settings.day_seconds
	if Game.world_data.is_empty():
		new_game = true
		_new_village()
	else:
		_restore(Game.world_data)
	scenery.setup(self)
	Biomes.attach(self)
	details = GroundDetail.new()
	add_child(details)
	details.setup(self)
	if Game.tasks_done < 0:
		Game.tasks_done = 0
		TaskGuide.catch_up(self)
	exploration.build_pois()
	exploration.spawn_guards()
	shrines = Shrines.new()
	add_child(shrines)
	shrines.setup(self)
	villages.roads_ready = true
	for b in buildings.list:
		if b.working() and not b.data.id in ["wall", "gate", "town_hall"]:
			villages.road_to(b)
	cam_pos = units.hero.position
	_on_talents_changed()
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.building_destroyed.connect(_on_building_destroyed)
	Events.level_up.connect(_on_level_up)
	Events.talents_changed.connect(_on_talents_changed)
	_update_light()
	_update_view()

func _setup_paths() -> void:
	var n := MapGenerator.SIZE
	terrain_block.resize(n * n)
	astar.region = Rect2i(0, 0, n, n)
	astar.cell_size = Vector2.ONE
	astar.offset = Vector2(0.5, 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for i in n * n:
		if map.tiles[i] == MapGenerator.T.WATER:
			_block_terrain(Vector2i(i % n, i / n), true)
	for c in map.cliffs:
		_block_terrain(c, true)
	for c in nodes:
		_block_terrain(c, true)

func _block_terrain(c: Vector2i, on: bool) -> void:
	terrain_block[c.y * MapGenerator.SIZE + c.x] = 1 if on else 0
	astar.set_point_solid(c, on)

func _setup_ground() -> void:
	ground = _quad("res://scripts/world/ground.gdshader", -10)
	ground.material.set_shader_parameter("atlas", Db.tex("ground"))
	fog = _quad("res://scripts/world/fog.gdshader", 50)
	vignette = _quad("res://scripts/world/vignette.gdshader", 60)

func _quad(shader: String, z: int) -> Polygon2D:
	var q := Polygon2D.new()
	q.z_index = z
	q.material = ShaderMaterial.new()
	q.material.shader = load(shader)
	q.material.set_shader_parameter("map_size", float(MapGenerator.SIZE))
	add_child(q)
	return q

func _new_village() -> void:
	var hall := buildings.add(Db.buildings["town_hall"], START_HALL, 1)
	buildings.add(Db.buildings["house"], START_HALL + Vector2i(-5, 1), 1)
	buildings.add(Db.buildings["archer_tower"], START_HALL + Vector2i(5, -1), 1)
	for k in VillageManager.STARTERS:
		units.spawn("villager", free_near(START_HALL + Vector2i(k - 1, 5)), hall.village)
	units.spawn("guerreiro", free_near(START_HALL + Vector2i(1, 6)), hall.village, true)
	_first_champion()
	exploration.reveal(hall.center(), 20.0)
	Game.inventory.add("potion", 2)
	var b: Dictionary = map.start_info()
	Events.message.emit("Sua vila nasceu em: %s. %s" % [b.name, b.text])

# ---------- terreno e caminhos ----------
func refresh_ground() -> void:
	ground_dirty = true

func _sync_ground() -> void:
	if not ground_dirty:
		return
	ground_dirty = false
	ground_version += 1
	var img := Image.create_from_data(MapGenerator.SIZE, MapGenerator.SIZE, false, Image.FORMAT_L8, map.tiles)
	if map_texture == null:
		map_texture = ImageTexture.create_from_image(img)
		ground.material.set_shader_parameter("map_tex", map_texture)
	else:
		map_texture.update(img)

## Objeto do cenário que ninguém atravessa (poço, barraca, tenda...).
func block_prop(c: Vector2i, on: bool) -> void:
	if not MapGenerator.inside(c) or nodes.has(c) or map.cliffs.has(c) or map.tile(c) == MapGenerator.T.WATER:
		return
	terrain_block[c.y * MapGenerator.SIZE + c.x] = 1 if on else 0
	var b: Building = buildings.occupied.get(c)
	astar.set_point_solid(c, on or (b != null and not b.ruined and b.data.id != "gate"))
	if on and units:
		units.reroute([c] as Array[Vector2i])
	for v in villages.list:
		v.flow_dirty = true

## Construções bloqueiam o povo da vila; portões não.
func set_solid(c: Vector2i, on: bool) -> void:
	astar.set_point_solid(c, on or terrain_block[c.y * MapGenerator.SIZE + c.x] == 1)

func is_solid(c: Vector2i) -> bool:
	return not MapGenerator.inside(c) or astar.is_point_solid(c)

func free_near(c: Vector2i, used := {}) -> Vector2i:
	for r in 14:
		var best := Vector2i(-1, -1)
		var bd := INF
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var p := c + Vector2i(x, y)
				if x * x + y * y < bd and not is_solid(p) and not used.has(p):
					bd = x * x + y * y
					best = p
		if best.x >= 0:
			return best
	return c

func find_path(a: Vector2i, b: Vector2i) -> PackedVector2Array:
	if not MapGenerator.inside(a) or not MapGenerator.inside(b):
		path_ok = false
		return PackedVector2Array()
	var p := astar.get_point_path(a, b, true)
	path_ok = a == b or (not p.is_empty() and Vector2i(p[-1]) == b)
	if p.size() > 1:
		p.remove_at(0)
	return p

## Caminho até uma célula livre encostada em um dos alvos.
func path_beside(from: Vector2i, targets: Array[Vector2i], slot := 0) -> PackedVector2Array:
	var seen := {}
	for c in targets:
		seen[c] = true
	var found: Array = []
	for c in targets:
		for y in range(-1, 2):
			for x in range(-1, 2):
				var p := c + Vector2i(x, y)
				if not seen.has(p) and not is_solid(p):
					seen[p] = true
					found.append([Vector2(p - from).length() + randf() * 0.9, p])
	var path := PackedVector2Array()
	path_ok = false
	found.sort_custom(func(a, b): return a[0] < b[0])
	for k in mini(3, found.size()):
		path = find_path(from, found[(k + slot * 3) % found.size()][1])
		if path_ok:
			return path
	return path

func has_free_side(c: Vector2i) -> bool:
	for y in range(-1, 2):
		for x in range(-1, 2):
			if not is_solid(c + Vector2i(x, y)):
				return true
	return false

func body_hits(p: Vector2) -> bool:
	for o in [Vector2(-0.22, -0.22), Vector2(0.22, -0.22), Vector2(-0.22, 0.22), Vector2(0.22, 0.22)]:
		if is_solid(Vector2i((p + o).floor())):
			return true
	return false

# ---------- recursos ----------
func node_amount(c: Vector2i) -> float:
	return node_left.get(c, node_full(c))

## Quanto um recurso cheio rende: cresce 8% por estágio da vila mais próxima.
func node_full(c: Vector2i) -> float:
	var v := villages.nearest(Vector2(c)) if villages else null
	return NODE_AMOUNT[nodes[c]] * (1.0 + 0.08 * (v.stage if v else 0))

func harvest(c: Vector2i, amount: float) -> float:
	var have := node_amount(c)
	var got := minf(have, amount)
	node_left[c] = have - got
	if have - got <= 0.01:
		fx.burst(Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5)) + Vector2(0, -12), Color("c8a060"), 12)
		depleted[c] = {"kind": nodes[c], "day": Game.day}
		_remove_node(c)
	return got

func _remove_node(c: Vector2i) -> void:
	nodes.erase(c)
	node_left.erase(c)
	_block_terrain(c, false)
	scenery.removed(c)
	var v := villages.nearest(Vector2(c))
	if v:
		v.flow_dirty = true

func shake_node(c: Vector2i) -> void:
	var s: Sprite2D = scenery.sprites.get(c)
	if s:
		var tw := s.create_tween()
		tw.tween_property(s, "rotation", randf_range(0.03, 0.06), 0.06)
		tw.tween_property(s, "rotation", 0.0, 0.1)

## Nenhuma vila fica sem recursos: brota o que faltar num anel em volta dela.
func _replenish_nodes() -> void:
	for v in villages.list:
		if not v.standing():
			continue
		var center := v.hall.cell
		var have := {}
		for y in range(-22, 23):
			for x in range(-22, 23):
				var c := center + Vector2i(x, y)
				if nodes.has(c):
					have[nodes[c]] = have.get(nodes[c], 0) + 1
		for kind in NEARBY:
			var missing: int = NEARBY[kind] - have.get(kind, 0)
			for attempt in 600:
				if missing <= 0:
					break
				var c := center + Vector2i(Vector2.from_angle(randf() * TAU) * randf_range(10.0, 21.0))
				if _can_sprout(c):
					_sprout(c, kind)
					missing -= 1

## Rebrota natural: em volta de cada vila, recursos existentes brotam em casas livres ao lado.
## Nunca no centro da vila (raio 9), nunca grudado em construções, e para quando a área fica cheia.
func spread_nodes(per_village: int) -> int:
	var made := 0
	for v in villages.list:
		if not v.standing():
			continue
		var center := v.hall.cell
		var around: Array[Vector2i] = []
		for c in nodes:
			var d := Vector2(c - center).length()
			if d >= 7.0 and d <= 28.0:
				around.append(c)
		if around.is_empty():
			continue
		var left := per_village + v.stage / 2
		for attempt in per_village * 12:
			if left <= 0:
				break
			var from: Vector2i = around.pick_random()
			var kind: String = nodes.get(from, "")
			if kind == "" or randf() > SPREAD_CHANCE.get(kind, 0.5):
				continue
			var c := from + Vector2i(randi_range(-2, 2), randi_range(-2, 2))
			if c == from or nodes.has(c) or Vector2(c - center).length() < 9.0 or not _can_sprout(c) or _crowd(c) >= SPREAD_CROWD:
				continue
			_sprout(c, kind)
			left -= 1
			made += 1
	return made

func _crowd(c: Vector2i) -> int:
	var n := 0
	for y in range(-2, 3):
		for x in range(-2, 3):
			if nodes.has(c + Vector2i(x, y)):
				n += 1
	return n

func _can_sprout(c: Vector2i) -> bool:
	if not MapGenerator.inside(c) or is_solid(c) or map.tile(c) in [MapGenerator.T.PATH, MapGenerator.T.COBBLE, MapGenerator.T.BRIDGE]:
		return false
	for y in range(-2, 3):
		for x in range(-2, 3):
			if buildings.occupied.has(c + Vector2i(x, y)):
				return false
	return not units.list.any(func(u): return u.cell() == c)

func _sprout(c: Vector2i, kind: String) -> void:
	nodes[c] = kind
	depleted.erase(c)
	_block_terrain(c, true)
	units.reroute([c] as Array[Vector2i])
	scenery.added(c)

func _respawn_nodes() -> void:
	for c in depleted.keys():
		if Game.day - int(depleted[c].day) < RESPAWN_DAYS or is_solid(c) or map.tile(c) in [MapGenerator.T.PATH, MapGenerator.T.COBBLE]:
			continue
		var crowded := false
		for y in range(-2, 3):
			for x in range(-2, 3):
				crowded = crowded or buildings.occupied.has(c + Vector2i(x, y))
		for u in units.list:
			crowded = crowded or u.cell() == c
		if not crowded:
			nodes[c] = depleted[c].kind
			depleted.erase(c)
			_block_terrain(c, true)
			units.reroute([c] as Array[Vector2i])
			scenery.added(c)

# ---------- itens ----------
func interact() -> void:
	actions.interact()

func use_item(id: String) -> void:
	if Game.inventory.count(id) == 0:
		Events.message.emit("Você não tem %s." % Db.items[id].display_name)
		return
	var hero := units.hero
	match id:
		"potion":
			if not hero.alive or hero.hp >= hero.max_hp() - 0.5:
				Events.message.emit("Vida já está cheia.")
				return
			hero.heal(70.0)
			Sound.play("potion")
		"repair_kit":
			var worst: Building
			var ratio := 0.999
			for b in buildings.list:
				var r := 0.0 if b.ruined else b.hp / b.max_hp()
				if b.progress >= 1.0 and r < ratio:
					ratio = r
					worst = b
			if worst == null:
				Events.message.emit("Nada precisa de reparo.")
				return
			buildings.rebuild(worst, 1.0)
			Sound.play("forge")
		"ancient_tome":
			Game.stats.talents.points += 1
			Events.talents_changed.emit()
		"crystal_shard":
			Game.stats.gain_xp(150)
		_:
			return
	Game.inventory.remove(id, 1)
	Events.stats_changed.emit()

func craft(id: String) -> String:
	var item: ItemData = Db.items[id]
	if buildings.count("blacksmith", null, true) == 0:
		return "Construa um Ferreiro"
	if not Game.stock.can_pay(item.recipe):
		return "Falta: " + Game.stock.missing_text(item.recipe)
	if Game.inventory.add(id, 1) > 0:
		return "Mochila cheia"
	Game.stock.pay(item.recipe)
	Sound.play("forge")
	return ""

## A vigília começa com um guerreiro (partidas antigas também ganham um).
func _first_champion() -> void:
	var champ := Champions.fresh("guerreiro")
	champions.create(champ, free_near(villages.capital().hall.cell + Vector2i(4, 5)), villages.capital())

# ---------- construção ----------
func start_build(id: String) -> void:
	build_id = id
	selected = null
	Events.selection_changed.emit()
	Db.dress(ghost, "%s_lv1" % id if Db.buildings[id].is_tower() else "%s_0" % id)
	ghost.visible = true

func cancel_build() -> void:
	build_id = ""
	ghost.visible = false

func _update_ghost(at: Vector2) -> void:
	var d: BuildingData = Db.buildings[build_id]
	var g := Iso.to_grid(at)
	hover = Vector2i((g - Vector2.ONE * (d.size / 2.0)).round())
	ghost.position = Iso.to_screen(Vector2(hover) + Vector2.ONE * (d.size / 2.0))
	var ok := buildings.placement_error(d, hover) == "" and Game.stock.can_pay(buildings.build_cost(d))
	ghost.modulate = Color(0.7, 1.0, 0.7, 0.85) if ok else Color(1.0, 0.45, 0.45, 0.75)

## Posiciona a construção em andamento. silent: arrasto de muralha.
func place_at(at: Vector2, silent := false) -> void:
	_update_ghost(at)
	var err := buildings.try_build(build_id, hover)
	if err != "":
		if not silent:
			Events.message.emit(err)
			Sound.play("error")
	else:
		Sound.play("place")
		if build_id != "wall":
			cancel_build()

# ---------- seleção e ordens ----------
func select_units(list: Array) -> void:
	for u in selection:
		if is_instance_valid(u):
			u.select(false)
	selection.assign(list)
	for u in selection:
		u.select(true)
	if not list.is_empty():
		selected = null
		Sound.play("select")
	Events.selection_changed.emit()

func select_building(b: Building) -> void:
	selected = b
	select_units([])

func ui_deselect(u: Unit) -> void:
	if selection.has(u):
		selection.erase(u)
		u.select(false)
		Events.selection_changed.emit()

func selected_villagers() -> Array:
	return selection.filter(func(u): return u.data.civilian)

func unit_at(p: Vector2) -> Unit:
	var best: Unit = null
	for u in units.list:
		if u.alive and u.visible and Rect2(u.position + Vector2(-13, -42), Vector2(26, 46)).has_point(p) and (best == null or u.position.y > best.position.y):
			best = u
	return best

func enemy_at(p: Vector2) -> Enemy:
	var best: Enemy = null
	for e in enemies.active:
		var w := float(Db.sprites[e.data.id].w)
		var h := float(Db.sprites[e.data.id].h)
		if Rect2(e.position + Vector2(-w * 0.4, -h - e.height()), Vector2(w * 0.8, h + 4)).has_point(p) and exploration.is_revealed(Vector2i(e.grid_pos)) and (best == null or e.position.y > best.position.y):
			best = e
	return best

## Seleciona pelo desenho (torres são altas), priorizando quem está na frente.
func building_at(p: Vector2) -> Building:
	var best: Building = null
	for b in buildings.list:
		var r := b.sprite.get_rect()
		r.position += b.position
		if r.has_point(p) and (best == null or b.position.y > best.position.y):
			if b.sprite.is_pixel_opaque(p - b.position):
				best = b
	return best if best else buildings.occupied.get(Vector2i(Iso.to_grid(p).floor()))

func node_at(p: Vector2) -> Vector2i:
	var g := Vector2i(Iso.to_grid(p).floor())
	for c in [g, g + Vector2i(1, 1), g + Vector2i(1, 0), g + Vector2i(0, 1), g + Vector2i(2, 2)]:
		if nodes.has(c) and exploration.is_revealed(c):
			var s: Sprite2D = scenery.sprites.get(c)
			if c == g or (s and Rect2(s.position + s.get_rect().position, s.get_rect().size).has_point(p)):
				return c
	return Vector2i(-1, -1)

func click_world(p: Vector2, add := false, double := false) -> void:
	if build_id != "":
		place_at(p)
		return
	var u := unit_at(p)
	if u:
		if double:
			select_units(units.list.filter(func(o): return o.alive and o.visible and o.data == u.data and o.is_hero == u.is_hero and view.has_point(o.position)))
		elif add:
			select_units(selection.filter(func(o): return o != u) if selection.has(u) else selection + [u])
		else:
			select_units([u])
	elif not add:
		select_building(building_at(p))

func box_select(r: Rect2, add := false) -> void:
	var hit := units.list.filter(func(u): return u.alive and u.visible and r.grow(6).has_point(u.position + Vector2(0, -14)))
	# Como nos clássicos de estratégia: havendo tropas na caixa, os moradores ficam de fora.
	var army := hit.filter(func(u): return not u.data.civilian)
	if army.size() > 1 or (army.size() == 1 and not army[0].is_hero):
		hit = army
	elif army.size() == 1 and hit.size() > 1:
		hit = hit.filter(func(u): return not u.is_hero)
	if add:
		for u in selection:
			if not hit.has(u):
				hit.append(u)
	select_units(hit)

## Botão direito: a ordem depende do que está sob o cursor.
func command(p: Vector2) -> void:
	var who: Array = selection.duplicate()
	if who.is_empty():
		who = [units.hero]
	who = who.filter(func(u): return is_instance_valid(u) and u.alive)
	if who.is_empty():
		return
	var foe := enemy_at(p)
	# o explorador não luta: apontar um inimigo chama um herói
	if foe and who.all(func(u): return u.is_hero):
		var err := champions.call_to(foe)
		if err != "":
			Events.message.emit(err)
		return
	var workers := who.filter(func(u): return u.data.civilian)
	if foe:
		units.order_attack(who, foe)
		mark(foe.position, Color("ff6a5a"))
		return
	var b := building_at(p)
	if b and not workers.is_empty() and not b.ruined:
		if b.progress < 1.0 or b.hp < b.max_hp() - 0.5:
			units.order_build(workers, b)
			mark(b.position, Color("ffd060"))
			return
		if b.data.id == "farm":
			units.order_farm(workers, b)
			mark(b.position, Color("8ef07a"))
			return
	var c := node_at(p)
	if c.x >= 0 and b == null:
		var hands := who.filter(func(u): return u.data.civilian or u.is_hero)
		if not hands.is_empty():
			units.order_gather(hands, c)
			mark(Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5)), Color("8ef07a"))
			return
	var g := Iso.to_grid(p)
	if not MapGenerator.inside(Vector2i(g.floor())):
		return
	units.order_move(who, g, who.any(func(u): return not u.is_hero and not u.data.civilian))
	mark(p, Color("fff0c0"))

func mark(at: Vector2, c: Color) -> void:
	markers.append([at, 0.5, c])
	Sound.play("order")

# ---------- ciclo ----------
func start_night() -> void:
	if is_night:
		return
	if Versus.defending() and not Versus.may_start_night(self):
		Versus.press_ready() # no 1v1 o botão de anoitecer vale como "estou pronto"
		return
	if Game.demo_over():
		time_left = Game.settings.day_seconds
		dusk_called = false
		villages.release_all() # o entardecer já chamou o povo ao abrigo
		Events.demo_finished.emit()
		return
	save_game()
	is_night = true
	cancel_build()
	night_time = 0.0
	night_kills = 0
	night_gold = 0
	night_lost = 0
	night_fallen = 0
	combat.damage_dealt = 0.0
	var unsupplied := buildings.pay_upkeep()
	if unsupplied > 0:
		Events.message.emit("%d torre(s) sem comida: disparam na metade da velocidade." % unsupplied)
	for v in villages.list:
		if v.standing():
			villages.update_flow(v, true)
	if villages.shelter_on:
		villages.call_to_shelter()
	if Versus.defending():
		Versus.spawn_night(self)
	else:
		waves.start(Game.wave)
	Events.night_started.emit(Game.wave)

## Perda do estoque na 1ª, 2ª e 3ª+ derrota seguida na mesma onda.
const DEFEAT_LOSS := [0.15, 0.10, 0.05]
## Depois de tanto tempo de noite, o sol nasce e os monstros que restam fogem (evita noite sem fim).
const NIGHT_LIMIT := 360.0

func end_night(victory: bool) -> void:
	if not is_night:
		return
	is_night = false
	dusk_called = false
	var plan: Dictionary = waves.plan
	waves.stop()
	enemies.clear_raiders()
	combat.clear()
	var integrity := 0.0
	var total := 0.0
	for b in buildings.list:
		integrity += b.hp
		total += b.max_hp()
	var report := {"victory": victory, "wave": Game.wave, "kills": night_kills, "time": night_time, "integrity": integrity / maxf(1.0, total),
		"damage": int(combat.damage_dealt), "lost": night_lost, "fallen": night_fallen, "reward": {}, "xp": 0}
	if victory:
		var mult: float = (1.0 + Game.stats.talents.total("reward")) * plan.reward_mult * (0.5 if Game.blessing else 1.0)
		report["blessed"] = Game.blessing
		Game.defeats = 0
		Game.blessing = false
		var gold_mult := mult * (1.05 if Game.inventory.count("boss_trophy") > 0 else 1.0)
		var reward := {"gold": int((10 + Game.wave * 2) * gold_mult), "wood": int((10 + Game.wave * 3) * mult), "stone": int((6 + Game.wave * 2) * mult)}
		for k in reward:
			reward[k] = Game.stock.add(k, reward[k])
		report.reward = reward
		report.xp = 20 + Game.wave * 6
		Game.stats.gain_xp(report.xp)
		# 0.8: peça ao amanhecer só a cada duas noites e nas de chefe (antes era toda noite)
		if Game.wave % 2 == 0 or Game.wave % 5 == 0:
			var prize := Gear.roll(Game.wave + (20.0 if Game.wave % 5 == 0 else 0.0))
			Gear.store(prize)
			report["gear"] = prize
		var dream := Shrines.dream_for(Game.wave)
		if dream >= 0:
			report["dream"] = dream
		Game.best_wave = maxi(Game.best_wave, Game.wave)
		if Shrines.finale_ready():
			Game.milestones.append("finale")
			report["finale"] = true
		Game.wave += 1
		var repair := Game.stats.talents.total("repair")
		if repair > 0.0:
			for b in buildings.list:
				if b.progress >= 1.0:
					b.heal(b.max_hp() * repair)
	else:
		# Derrota: perde parte do estoque e a onda se repete; herói, povo e construções permanecem.
		# 0.8: a perda diminui a cada derrota seguida (15%, 10%, 5%) e a Bênção do Templo fica disponível.
		var loss: float = DEFEAT_LOSS[mini(Game.defeats, DEFEAT_LOSS.size() - 1)]
		report["loss"] = loss
		Game.defeats += 1
		Game.blessing = false
		for k in Game.stock.amounts:
			Game.stock.amounts[k] = int(Game.stock.amounts[k] * (1.0 - loss))
		for b in buildings.list:
			if b.ruined:
				buildings.rebuild(b, 1.0 if b == villages.capital().hall else 0.35)
		Events.stock_changed.emit()
	Game.day += 1
	if not units.hero.alive:
		units.revive_hero()
	for u in champions.all():
		if not u.alive:
			champions.revive(u)
	villages.release_all()
	_respawn_nodes()
	_replenish_nodes()
	spread_nodes(6)
	time_left = Game.settings.day_seconds
	Game.check_milestones()
	Events.buildings_changed.emit()
	save_game()
	Events.night_ended.emit(report)

func _on_enemy_killed(d: EnemyData, at: Vector2, raider: bool) -> void:
	fx.burst(at + Vector2(0, -14), Color("c03a3a"), 30 if d.boss else 9)
	if raider:
		night_kills += 1
		night_gold += d.gold
	if d.boss:
		Game.bosses_killed += 1
		Game.inventory.add("boss_trophy", 1)
		Events.message.emit("%s foi derrotado!" % d.display_name)
		Game.check_milestones()

func _on_building_destroyed(b: Building) -> void:
	night_lost += 1
	buildings.on_destroyed(b)
	fx.burst(b.position, Color("8a7a6a"), 30)
	fx.text(b.position + Vector2(0, -60), "%s destruída!" % b.data.display_name, Color("ff7060"))
	Events.message.emit("%s foi destruída! Clique nos escombros para reconstruir." % b.data.display_name)
	if b.data.id == "town_hall":
		if b.village.capital:
			end_night.call_deferred(false)
		else:
			Events.message.emit("%s caiu! Reconstrua o Centro para retomá-la." % b.village.name)
			enemies.clear_raiders(b.village)

func _on_level_up(level: int) -> void:
	if units.hero and units.hero.alive:
		units.hero.hp = units.hero.max_hp()
		fx.text(units.hero.position + Vector2(0, -56), "Nível %d!" % level, Color("9be8ff"))
		fx.ring(units.hero.position, 60.0, Color("ffe27a"))
	Events.message.emit("Nível %d! +2 atributos, +1 talento." % level)

func _on_talents_changed() -> void:
	Game.inventory.resize(Inventory.BASE_SLOTS + int(Game.stats.talents.total("backpack")))
	buildings.changed(villages.capital().hall)
	Events.inventory_changed.emit()

# ---------- quadro ----------
func _key(k: int) -> float:
	return float(Input.is_physical_key_pressed(k))

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	var look := get_global_mouse_position() - units.hero.position - Vector2(0, -18)
	# no 1v1 quem ataca só assiste: o mouse dele não pode virar o herói de quem defende
	if not Versus.watching():
		units.hero.aim = Iso.to_grid(look) if look.length() > 6.0 else Vector2.ZERO
	var dir := Vector2(_key(KEY_D) - _key(KEY_A), _key(KEY_S) - _key(KEY_W))
	if dir != Vector2.ZERO and not Versus.watching():
		follow = true
	for k in speed:
		step(delta, dir)
	_cursor_t -= delta
	if _cursor_t <= 0.0:
		_cursor_t = 0.1
		var over := enemy_at(get_global_mouse_position()) != null # sobre o HUD cada controle mostra a seta
		Input.set_default_cursor_shape(Input.CURSOR_CROSS if over else Input.CURSOR_ARROW)
	_pan(delta)
	if build_id != "":
		_update_ghost(get_global_mouse_position())
	for m in markers:
		m[1] -= delta
	markers = markers.filter(func(m): return m[1] > 0.0)
	_fade_occluders()
	_update_view()
	queue_redraw()

func _pan(delta: float) -> void:
	var d := Vector2(_key(KEY_RIGHT) - _key(KEY_LEFT), _key(KEY_DOWN) - _key(KEY_UP))
	if Game.settings.edge_pan and Game.settings.fullscreen and get_window().has_focus():
		var m := get_viewport().get_mouse_position()
		var s := get_viewport_rect().size
		d += Vector2(float(m.x >= s.x - 2) - float(m.x <= 1), float(m.y >= s.y - 2) - float(m.y <= 1))
	if d != Vector2.ZERO:
		follow = false
		cam_pos += d.limit_length(1.0) * 620.0 * delta
	elif follow and units.hero.visible:
		cam_pos = cam_pos.lerp(units.hero.position, minf(1.0, delta * 7.0))

func move_camera(to: Vector2) -> void:
	follow = false
	cam_pos = to

func _update_view() -> void:
	var g := Iso.to_grid(cam_pos).clamp(Vector2.ONE * 4.0, Vector2.ONE * (MapGenerator.SIZE - 4.0))
	cam_pos = Iso.to_screen(g)
	var z: float = camera.zoom.x * get_window().content_scale_factor
	camera.position = (cam_pos * z).round() / z
	var size := get_viewport_rect().size / camera.zoom
	view = Rect2(camera.position - size / 2.0, size)
	var big := view.grow(32.0)
	vignette.material.set_shader_parameter("view_rect", Vector4(view.position.x, view.position.y, view.size.x, view.size.y))
	for q in [ground, fog, vignette]:
		q.position = big.position.floor()
		q.polygon = PackedVector2Array([Vector2.ZERO, Vector2(big.size.x, 0), big.size, Vector2(0, big.size.y)])
	_sync_ground()
	if exploration.sync_texture():
		fog.material.set_shader_parameter("fog_tex", exploration.fog_texture)
	scenery.update(view)
	if details:
		details.update(view)

func on_screen(p: Vector2) -> bool:
	return view.grow(120.0).has_point(p)

func _fade_occluders() -> void:
	var body := units.hero.position + Vector2(0, -14)
	if scenery.hill_mat:
		scenery.hill_mat.set_shader_parameter("focus", body if units.hero.visible else Vector2(-99999, -99999))
	for b in buildings.list:
		var r := b.sprite.get_rect()
		r.position += b.position
		b.sprite.self_modulate.a = 0.5 if units.hero.visible and b.position.y > units.hero.position.y and r.has_point(body) else 1.0

## Avança a simulação (usado também pelos testes, sem entrada de teclado).
func step(delta: float, input_dir := Vector2.ZERO) -> void:
	units.hero_input = input_dir
	enemies.tick(delta)
	units.tick(delta)
	buildings.tick(delta)
	villages.tick(delta)
	life.tick(delta)
	actions.tick(delta)
	combat.tick(delta)
	champions.tick(delta)
	loot.tick(delta)
	if not is_night:
		spread_timer -= delta
		if spread_timer <= 0.0:
			spread_timer = SPREAD_EVERY
			spread_nodes(2)
	visit_timer -= delta
	if visit_timer <= 0.0:
		visit_timer = 0.4
		for u in units.list:
			if u.alive and u.sheltered_in == null:
				exploration.visit(u)
		Game.population_record = maxi(Game.population_record, villages.population())
	if is_night:
		night_time += delta
		waves.tick(delta)
		for v in villages.list:
			var temple := buildings.temple_power(v)
			if temple > 0.0:
				for b in buildings.list:
					if b.village == v and b.progress >= 1.0:
						b.heal(temple * delta)
		if night_time > NIGHT_LIMIT and waves.queue.is_empty(): # a capital caída já encerra a noite antes
			Events.message.emit("O sol nasceu: os monstros que restavam fogem.")
			enemies.clear_raiders()
			end_night(true)
		elif waves.finished():
			end_night(true)
	else:
		time_left -= delta
		if time_left <= 14.0 and not dusk_called:
			dusk_called = true
			Sound.play("bell")
			Events.message.emit("O sol está se pondo...")
			if villages.shelter_on:
				villages.call_to_shelter()
		if time_left <= 0.0:
			start_night()
	_update_light()

## 0 = dia claro, 1 = noite fechada.
func darkness() -> float:
	if is_night:
		return 1.0
	var total: float = Game.settings.day_seconds
	var dusk := clampf(1.0 - time_left / 34.0, 0.0, 1.0)
	var dawn := clampf(1.0 - (total - time_left) / 16.0, 0.0, 1.0) if Game.day > 1 else 0.0
	return maxf(dusk, dawn)

## Cores do dia (pacote "mundo vivo"): amanhecer rosado, dia claro, pôr do sol alaranjado e noite azul.
const DAY_TINT := Color(1.0, 1.0, 0.98)
const NIGHT_TINT := Color(0.34, 0.38, 0.68)
const DUSK := [Color(1.0, 1.0, 0.98), Color(1.0, 0.81, 0.59), Color(0.84, 0.55, 0.59), NIGHT_TINT]
const DAWN := [NIGHT_TINT, Color(0.67, 0.55, 0.69), Color(1.0, 0.84, 0.75), Color(1.0, 0.96, 0.89), Color(1.0, 1.0, 0.98)]

static func _ramp(cols: Array, k: float) -> Color:
	k = clampf(k, 0.0, 1.0) * (cols.size() - 1)
	var i := mini(int(k), cols.size() - 2)
	return (cols[i] as Color).lerp(cols[i + 1], k - i)

func _update_light() -> void:
	var d := darkness()
	if is_night:
		tint.color = NIGHT_TINT
	elif time_left <= 34.0:
		tint.color = _ramp(DUSK, 1.0 - time_left / 34.0)
	elif Game.day > 1 and Game.settings.day_seconds - time_left < 16.0:
		tint.color = _ramp(DAWN, (Game.settings.day_seconds - time_left) / 16.0)
	else:
		tint.color = DAY_TINT
	fog.material.set_shader_parameter("tint", Vector3(0.80 * tint.color.r, 0.88 * tint.color.g, 0.92 * tint.color.b))
	# o chão precisa saber a luz do momento: lava e reflexos brilham por conta própria à noite
	ground.material.set_shader_parameter("light_tint", Vector3(tint.color.r, tint.color.g, tint.color.b))
	ground.material.set_shader_parameter("night", d)
	vignette.material.set_shader_parameter("strength", 0.16 + 0.3 * d)
	vignette.material.set_shader_parameter("haze_amount", 0.1 * (1.0 - d))
	var glow := clampf((d - 0.35) / 0.5, 0.0, 1.0)
	for b in buildings.list:
		b.set_glow(glow)
	for v in villages.list:
		for s in v.decor:
			if s.get_child_count() > 0:
				s.get_child(0).enabled = glow > 0.05 and s.visible
				s.get_child(0).energy = glow * (0.8 + 0.06 * sin(Time.get_ticks_msec() * 0.008 + s.position.x)) # chama tremula

func _draw() -> void:
	if build_id != "":
		for v in villages.list:
			if build_id != "town_hall":
				_circle(v.center(), buildings.radius_of(v), Color(1, 0.9, 0.5, 0.6))
			else:
				_circle(v.center(), BuildingManager.VILLAGE_GAP, Color(1, 0.4, 0.4, 0.6))
	if selected and is_instance_valid(selected):
		var a := Vector2(selected.cell)
		var n := float(selected.data.size)
		draw_polyline(PackedVector2Array([Iso.to_screen(a), Iso.to_screen(a + Vector2(n, 0)), Iso.to_screen(a + Vector2(n, n)), Iso.to_screen(a + Vector2(0, n)), Iso.to_screen(a)]), Color("ffe27a"), 2.0)
		if selected.data.is_tower() and selected.working():
			_circle(selected.center(), combat.tower_stats(selected).range, Color(0.6, 0.9, 1.0, 0.8))
	for m in markers:
		draw_set_transform(m[0], 0.0, Vector2(1, 0.5))
		draw_arc(Vector2.ZERO, 6.0 + 24.0 * m[1], 0, TAU, 24, m[2], 3.0)
		draw_set_transform(Vector2.ZERO)

func _circle(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 65:
		pts.append(Iso.to_screen(c + Vector2.from_angle(TAU * i / 64.0) * r))
	draw_polyline(pts, col, 2.0)

func _exit_tree() -> void:
	if Sound.world == self:
		Sound.world = null
	villages.finish_tasks()

# ---------- persistência ----------
func to_dict() -> Dictionary:
	var bs := []
	for b in buildings.list:
		var d := b.to_dict()
		d["queue"] = b.queue.duplicate()
		if b.upgrade_left > 0.0:
			d["upgrade"] = [b.upgrade_left, b.upgrade_total]
		bs.append(d)
	var dep := []
	for c in depleted:
		dep.append([c.x, c.y, depleted[c].kind, depleted[c].day])
	var part := []
	for c in node_left:
		part.append([c.x, c.y, snappedf(node_left[c], 0.1)])
	var us := []
	for u in units.list:
		var m: Dictionary = u.resume if not u.resume.is_empty() else units._job_memory(u)
		var job := {}
		if m.get("job", "") == "gather":
			job = {"job": "gather", "kind": m.kind, "x": m.cell.x, "y": m.cell.y}
		elif m.has("target") and is_instance_valid(m.target):
			job = {"job": m.job, "x": m.target.cell.x, "y": m.target.cell.y}
		us.append({"champ": u.champ, "id": u.data.id, "hero": u.is_hero, "x": snappedf(u.grid_pos.x, 0.01), "y": snappedf(u.grid_pos.y, 0.01), "v": u.village.id, "hp": u.hp, "job": job, "nick": u.nick})
	var sprouted := []
	for c in nodes:
		if not map.original.has(c):
			sprouted.append([c.x, c.y, nodes[c]])
	return {"loot": loot.to_array(), "sprouted": sprouted, "buildings": bs, "depleted": dep, "partial": part, "units": us, "exploration": exploration.to_dict(), "time_left": time_left, "shelter": villages.shelter_on, "life": life.to_dict(), "camp": [actions.camp_cell.x, actions.camp_cell.y], "rested": units.hero.rested}

func _restore(d: Dictionary) -> void:
	for e in d.get("sprouted", []):
		var c := Vector2i(int(e[0]), int(e[1]))
		if not nodes.has(c) and not is_solid(c):
			nodes[c] = str(e[2])
			_block_terrain(c, true)
	for e in d.get("depleted", []):
		var c := Vector2i(int(e[0]), int(e[1]))
		if nodes.has(c):
			nodes.erase(c)
			_block_terrain(c, false)
			depleted[c] = {"kind": e[2], "day": int(e[3])}
	for e in d.get("partial", []):
		var c := Vector2i(int(e[0]), int(e[1]))
		if nodes.has(c):
			node_left[c] = float(e[2])
	exploration.from_dict(d.get("exploration", {}))
	var saved: Array = d.get("buildings", []).filter(func(s): return Db.buildings.has(s.get("id", "")))
	var halls := saved.filter(func(s): return s.id == "town_hall")
	if halls.is_empty():
		halls = [{"id": "town_hall", "x": START_HALL.x, "y": START_HALL.y, "level": 1, "hp": 9999.0, "progress": 1.0, "ruined": false}]
	for s in halls + saved.filter(func(s): return s.id != "town_hall"):
		var b := buildings.add(Db.buildings[s.id], Vector2i(int(s.x), int(s.y)), int(s.level), float(s.get("progress", 1.0)))
		b.hp = clampf(float(s.hp), 0.0, b.max_hp())
		b.ruined = bool(s.ruined) and not b.is_site() # versões antigas arruinavam obras
		for q in s.get("queue", []):
			if Db.units.has(q) or (str(q).begins_with("hero:") and Champions.CLASSES.has(str(q).substr(5))):
				b.queue.append(q)
		if not b.queue.is_empty():
			b.train_left = buildings.queue_time(b, b.queue[0])
		var up: Array = s.get("upgrade", [])
		if up.size() == 2 and b.level < b.data.max_level:
			b.upgrade_left = float(up[0])
			b.upgrade_total = maxf(float(up[1]), b.upgrade_left)
		if b.ruined:
			buildings.on_destroyed(b)
		b.refresh()
	for s in d.get("units", []):
		var v: Village = villages.list[clampi(int(s.get("v", 0)), 0, villages.list.size() - 1)]
		var saved_champ: Dictionary = s.get("champ", {})
		if Champions.CLASSES.has(saved_champ.get("class", "")):
			var c := champions.create(_clean_champ(saved_champ), free_near(Vector2i(int(s.x), int(s.y))), v)
			c.hp = clampf(float(s.hp), 1.0, c.max_hp())
			continue
		if not Db.units.has(s.get("id", "")):
			continue
		var u := units.spawn(s.id, free_near(Vector2i(int(s.x), int(s.y))), v, bool(s.get("hero", false)))
		u.hp = clampf(float(s.hp), 1.0, u.max_hp())
		u.nick = str(s.get("nick", u.nick))
		var j: Dictionary = s.get("job", {})
		if not j.has("job"):
			continue
		var at := Vector2i(int(j.x), int(j.y))
		if j.job == "gather":
			u.resume = {"job": "gather", "kind": j.kind, "cell": at}
		elif buildings.occupied.has(at):
			u.resume = {"job": j.job, "target": buildings.occupied[at]}
	if units.hero == null:
		units.spawn("guerreiro", free_near(villages.capital().hall.cell + Vector2i(1, 5)), villages.capital(), true)
	if not d.has("loot"):
		_first_champion()
	loot.from_array(d.get("loot", []))
	for u in units.list:
		if not u.resume.is_empty():
			units.do_resume(u)
	time_left = clampf(float(d.get("time_left", time_left)), 5.0, 900.0)
	villages.shelter_on = bool(d.get("shelter", true))
	life.from_dict(d.get("life", {}))
	var camp: Array = d.get("camp", [-1, -1])
	if int(camp[0]) >= 0:
		actions.place_camp(Vector2i(int(camp[0]), int(camp[1])))
	units.hero.rested = float(d.get("rested", 0.0))

## O JSON devolve números com vírgula; volta tudo para o formato de jogo.
func _clean_champ(s: Dictionary) -> Dictionary:
	var c := Champions.fresh(s["class"])
	c.name = str(s.get("name", c.name))
	c.level = clampi(int(s.get("level", 1)), 1, Champions.MAX_LEVEL)
	c.xp = int(s.get("xp", 0))
	c.points = int(s.get("points", 0))
	for k in c.ups:
		c.ups[k] = int(s.get("ups", {}).get(k, 0))
	var saved: Dictionary = s.get("gear", {})
	for key in saved:
		var g := Gear.fix(saved[key])
		if not g.is_empty():
			c.gear[g.slot] = g
	return c

## Só salva de dia; sair à noite retorna ao anoitecer.
func save_game() -> bool:
	if is_night:
		return false
	Game.world_data = to_dict()
	return Game.saver.write(Game.to_dict())

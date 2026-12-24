## Decisões e ordens das unidades do jogador (moradores, tropas e herói).
class_name UnitManager
extends Node

const GATHER_RATE := 1.0
const NODE_ITEM := {"tree": "wood", "rock": "stone", "iron": "iron", "gold": "gold", "berry": "food"}
const ITEM_NODE := {"wood": "tree", "stone": "rock", "iron": "iron", "gold": "gold", "food": "berry"}
var world: World
var list: Array[Unit] = []
var hero: Unit
var hash_map: Dictionary = {}
var respawn := 0.0
var hero_input := Vector2.ZERO

func spawn(id: String, at: Vector2i, v: Village, as_hero := false) -> Unit:
	var u := Unit.new()
	u.setup(Db.units[id], Vector2(at) + Vector2(0.5, 0.5), v, as_hero)
	world.entities.add_child(u)
	list.append(u)
	if as_hero:
		hero = u
	return u

## Herói promovido (dados montados em código). Precisa estar na árvore antes de calcular a vida.
func spawn_data(d: UnitData, at: Vector2i, v: Village, champ: Dictionary) -> Unit:
	var u := Unit.new()
	world.entities.add_child(u)
	u.setup(d, Vector2(at) + Vector2(0.5, 0.5), v, false, champ)
	list.append(u)
	return u

func remove(u: Unit) -> void:
	list.erase(u)
	world.ui_deselect(u)
	u.queue_free()
	Events.population_changed.emit()

func in_radius(p: Vector2, r: float) -> Array[Unit]:
	var out: Array[Unit] = []
	var c := Vector2i(p)
	var k := int(ceil(r))
	for y in range(c.y - k, c.y + k + 1):
		for x in range(c.x - k, c.x + k + 1):
			for u in hash_map.get(Vector2i(x, y), []):
				if u.alive and u.grid_pos.distance_to(p) <= r:
					out.append(u)
	return out

func nearest(p: Vector2, r: float) -> Unit:
	var best: Unit = null
	var bd := r
	for u in in_radius(p, r):
		var d := u.grid_pos.distance_to(p)
		if d <= bd:
			bd = d
			best = u
	return best

func idle_villagers() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in list:
		if u.data.civilian and u.job == Unit.Job.IDLE:
			out.append(u)
	return out

func workers_on(item: String) -> int:
	var n := 0
	for u in list:
		if u.data.civilian and u.res_kind == item and u.job in [Unit.Job.GATHER, Unit.Job.FARM]:
			n += 1
	return n

# ---------- ordens ----------
func order_move(units: Array, to: Vector2, aggressive := false) -> void:
	var used := {}
	for u in units:
		var c := world.free_near(Vector2i(to), used)
		used[c] = true
		u.clear_orders()
		u.resume = {}
		u.job = Unit.Job.GUARD_MOVE if aggressive else Unit.Job.MOVE
		u.post = Vector2(c) + Vector2(0.5, 0.5)
		if not u.champ.is_empty():
			u.home = u.post # o herói fica de guarda onde for mandado
		u.set_path(world.find_path(u.cell(), c))

func order_attack(units: Array, e: Enemy) -> void:
	for u in units:
		if u.is_hero or u.data.civilian:
			continue
		u.clear_orders()
		u.resume = {}
		u.job = Unit.Job.ATTACK
		u.target = e
		u.repath = 0.0

func order_gather(units: Array, c: Vector2i) -> void:
	for u in units:
		if not world.nodes.has(c):
			continue
		_leave_building(u)
		u.clear_orders()
		u.resume = {}
		start_gather(u, c)

func start_gather(u: Unit, c: Vector2i) -> void:
	u.job = Unit.Job.GATHER
	u.res_cell = c
	u.res_kind = NODE_ITEM[world.nodes[c]]
	if u.carry_kind != u.res_kind:
		u.carry = 0.0
	u.carry_kind = u.res_kind
	u.returning = u.carry >= u.capacity()
	u.working = false
	u.target = null
	if not u.is_hero:
		u.set_sheet(Unit.TOOL_SHEET[u.res_kind])
	if u.returning:
		_go_deliver(u)
	else:
		u.set_path(world.path_beside(u.cell(), [c] as Array[Vector2i]))
		if not world.path_ok:
			_next_node(u)

func order_farm(units: Array, b: Building) -> void:
	for u in units:
		if not u.data.civilian:
			continue
		if farmers(b) >= b.data.workers:
			Events.message.emit("Fazenda cheia: %d moradores" % b.data.workers)
			return
		_leave_building(u)
		u.clear_orders()
		u.resume = {}
		start_farm(u, b)

func farmers(b: Building) -> int:
	var n := 0
	for u in list:
		if u.target == b and u.job == Unit.Job.FARM:
			n += 1
	return n

func start_farm(u: Unit, b: Building) -> void:
	u.job = Unit.Job.FARM
	u.target = b
	u.res_kind = "food"
	u.carry_kind = "food"
	u.carry = 0.0
	u.set_sheet("campones")
	u.set_path(world.path_beside(u.cell(), b.cells(), farmers(b)))

func order_build(units: Array, b: Building) -> void:
	for u in units:
		if u.data.civilian:
			_leave_building(u)
			if u.resume.is_empty():
				u.resume = _job_memory(u)
			var keep: Dictionary = u.resume
			u.clear_orders()
			u.resume = keep
			u.job = Unit.Job.BUILD
			u.target = b
			u.set_sheet("construtor")
			u.set_path(world.path_beside(u.cell(), b.cells()))

## Escolhe quem constrói: moradores selecionados ou os dois mais próximos (ociosos primeiro).
func send_builders(b: Building) -> void:
	var chosen: Array = world.selected_villagers()
	if chosen.is_empty():
		var pool := list.filter(func(u): return u.data.civilian and u.job != Unit.Job.SHELTER and u.grid_pos.distance_to(b.center()) < 140.0)
		pool.sort_custom(func(x, y): return _builder_score(x, b) < _builder_score(y, b))
		chosen = pool.slice(0, 1 if b.data.size == 1 else 2)
	if chosen.is_empty():
		Events.message.emit("Nenhum morador livre: mande alguém até a obra.")
	order_build(chosen, b)

func _builder_score(u: Unit, b: Building) -> float:
	return u.grid_pos.distance_to(b.center()) + {Unit.Job.IDLE: 0.0, Unit.Job.BUILD: 18.0}.get(u.job, 9.0)

## Envia moradores ociosos (ou um morador) ao recurso mais próximo.
func assign(item: String, units: Array) -> bool:
	var sent := false
	for u in units:
		if item == "food":
			var farm := _free_farm(u)
			if farm:
				order_farm([u], farm)
				sent = true
				continue
		var c := find_node_near(ITEM_NODE[item], u.grid_pos, 34)
		if c.x >= 0:
			order_gather([u], c)
			sent = true
	return sent

func _free_farm(u: Unit) -> Building:
	for b in world.buildings.list:
		if b.data.id == "farm" and b.working() and b.village == u.village and farmers(b) < b.data.workers:
			return b
	return null

func find_node_near(kind: String, from: Vector2, max_r: int, skip := {}) -> Vector2i:
	var o := Vector2i(from)
	for r in range(0, max_r + 1):
		var best := Vector2i(-1, -1)
		var bd := INF
		for k in range(-r, r + 1):
			for c in [o + Vector2i(k, -r), o + Vector2i(k, r), o + Vector2i(-r, k), o + Vector2i(r, k)]:
				if world.nodes.get(c, "") == kind and not skip.has(c) and world.exploration.is_revealed(c) and world.has_free_side(c):
					var d := from.distance_squared_to(Vector2(c))
					if d < bd:
						bd = d
						best = c
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)

# ---------- abrigo ----------
func _job_memory(u: Unit) -> Dictionary:
	if u.job == Unit.Job.GATHER:
		return {"job": "gather", "kind": u.res_kind, "cell": u.res_cell}
	if u.job == Unit.Job.FARM:
		return {"job": "farm", "target": u.target}
	if u.job == Unit.Job.BUILD and is_instance_valid(u.target):
		return {"job": "build", "target": u.target, "then": u.resume}
	return {}

func shelter(u: Unit) -> void:
	if u.job == Unit.Job.SHELTER or not u.alive:
		return
	if u.resume.is_empty() or u.job == Unit.Job.BUILD:
		u.resume = _job_memory(u)
	var keep: Dictionary = u.resume
	var best: Building = null
	var bd := INF
	for b in world.buildings.list:
		if b.data.housing > 0 and b.working():
			var d := b.center().distance_to(u.grid_pos) + (6.0 if b.data.id == "town_hall" else 0.0)
			if d < bd:
				bd = d
				best = b
	u.clear_orders()
	u.resume = keep
	if best == null:
		return
	u.job = Unit.Job.SHELTER
	u.target = best
	u.set_path(world.path_beside(u.cell(), best.cells()))

func leave_shelter(u: Unit) -> void:
	_leave_building(u)
	u.clear_orders()
	do_resume(u)

func _leave_building(u: Unit) -> void:
	if u.sheltered_in:
		u.sheltered_in = null
		u.visible = true

func do_resume(u: Unit) -> void:
	var r: Dictionary = u.resume
	u.resume = {}
	u.job = Unit.Job.IDLE
	match r.get("job", ""):
		"gather":
			u.res_cell = r.cell
			u.res_kind = r.kind
			u.job = Unit.Job.GATHER
			if world.nodes.has(r.cell):
				start_gather(u, r.cell)
			else:
				_next_node(u)
		"farm":
			if is_instance_valid(r.target) and r.target.working() and farmers(r.target) < r.target.data.workers:
				start_farm(u, r.target)
		"build":
			if is_instance_valid(r.target) and r.target.progress < 1.0:
				u.resume = r.get("then", {})
				order_build([u], r.target)
			elif not r.get("then", {}).is_empty():
				u.resume = r.then
				do_resume(u)
				return
	if u.job == Unit.Job.IDLE:
		u.set_sheet("campones")

## Uma construção sumiu ou virou ruína.
func forget(b: Building) -> void:
	for u in list:
		if u.resume.get("target") == b:
			u.resume = {}
		if u.sheltered_in == b:
			_leave_building(u)
			u.clear_orders()
			if world.is_night and world.villages.shelter_on:
				shelter(u)
		elif u.target == b:
			u.clear_orders()
			if u.data.civilian:
				do_resume(u)

func push_out(b: Building) -> void:
	if b.data.id == "gate":
		return
	reroute(b.cells())

## Células que ficaram sólidas: tira quem está dentro e refaz os caminhos que passavam por elas.
func reroute(cells: Array[Vector2i]) -> void:
	for u in list:
		if u.sheltered_in:
			continue
		var crosses := cells.has(u.cell())
		if crosses:
			u.grid_pos = Vector2(world.free_near(u.cell())) + Vector2(0.5, 0.5)
			u.position = Iso.to_screen(u.grid_pos)
		for k in range(u.path_i, u.path.size()):
			crosses = crosses or cells.has(Vector2i(u.path[k]))
		if crosses and u.path_i < u.path.size():
			u.set_path(world.find_path(u.cell(), world.free_near(Vector2i(u.path[-1]))))

# ---------- simulação ----------
func tick(delta: float) -> void:
	hash_map.clear()
	for u in list:
		if u.alive and u.sheltered_in == null:
			var c := u.cell()
			if not hash_map.has(c):
				hash_map[c] = []
			hash_map[c].append(u)
	if hero and not hero.alive:
		respawn -= delta
		if respawn <= 0.0:
			revive_hero()
	for u in list.duplicate():
		if not u.alive:
			if not u.champ.is_empty():
				# heróis não morrem de vez: descansam e voltam
				if u.visible:
					u.visible = false
					u.clear_orders()
					u.revive = Champions.REVIVE
					Sound.at("down", u.position)
					Events.message.emit("%s caiu! Volta em %d segundos." % [u.champ.name, int(Champions.REVIVE)])
				u.revive -= delta
				if u.revive <= 0.0:
					world.champions.revive(u)
			elif not u.is_hero:
				Sound.at("down", u.position)
				world.fx.burst(u.position + Vector2(0, -14), Color("c03a3a"), 12)
				if world.is_night:
					world.night_fallen += 1
				Events.message.emit("%s caiu em combate." % u.data.display_name)
				remove(u)
			elif u.visible:
				u.visible = false
				u.clear_orders()
				Sound.play("down")
				respawn = 8.0
				Events.message.emit("%s caiu! Retorna em 8 segundos." % Game.look.name)
			continue
		if u.sheltered_in:
			u.heal(delta * 3.0)
			continue
		u.cooldown -= delta
		u.think -= delta
		u.moving = false
		if u == hero and hero_input != Vector2.ZERO:
			_drive(u, delta)
		else:
			_act(u, delta)
		_spread(u, delta)
		u.animate(delta)

## Afasta de leve quem está no mesmo lugar, sem empurrar para dentro de nada.
func _spread(u: Unit, delta: float) -> void:
	if u.pose in ["sit", "fish"]:
		return
	var push := Vector2.ZERO
	for o in hash_map.get(u.cell(), []):
		if o != u and o.alive:
			var away: Vector2 = u.grid_pos - o.grid_pos
			var d := away.length()
			if d < 0.42:
				push += (away / d if d > 0.01 else Vector2.from_angle(u.get_instance_id() % 63 / 10.0)) * (0.42 - d)
	if push == Vector2.ZERO:
		return
	var to := u.grid_pos + push.limit_length(0.42) * 2.2 * delta
	if not world.body_hits(to):
		u.grid_pos = to
		u.position = Iso.to_screen(to)

func _drive(u: Unit, delta: float) -> void:
	if u.job != Unit.Job.IDLE or not u.path.is_empty():
		u.clear_orders()
	var g := Iso.to_grid(hero_input.normalized() * Vector2(1.0, 0.5)).normalized()
	var step := g * u.move_speed() * delta
	u.face(g)
	# encostado demais numa parede: escorrega para o meio da célula em vez de travar
	if world.body_hits(u.grid_pos):
		var mid := Vector2(u.cell()) + Vector2(0.5, 0.5)
		if world.is_solid(u.cell()):
			mid = Vector2(world.free_near(u.cell())) + Vector2(0.5, 0.5)
		u.grid_pos = u.grid_pos.move_toward(mid, u.move_speed() * delta)
	if not world.body_hits(u.grid_pos + Vector2(step.x, 0)):
		u.grid_pos.x += step.x
	if not world.body_hits(u.grid_pos + Vector2(0, step.y)):
		u.grid_pos.y += step.y
	u.position = Iso.to_screen(u.grid_pos)
	u.post = u.grid_pos
	u.moving = true

func _act(u: Unit, delta: float) -> void:
	_support(u, delta)
	match u.job:
		Unit.Job.IDLE:
			if not u.data.civilian and not u.is_hero:
				_guard(u, delta)
			elif u.path_i < u.path.size():
				u.follow_path(delta, u.move_speed() * 0.6)
				u.post = u.grid_pos
		Unit.Job.MOVE:
			if u.follow_path(delta, u.move_speed()):
				u.clear_orders()
				if u.is_hero and world.exploration.nearby_poi(u.grid_pos) >= 0:
					world.interact()
		Unit.Job.GUARD_MOVE:
			if not _guard(u, delta) and u.follow_path(delta, u.move_speed()):
				u.clear_orders()
		Unit.Job.ATTACK:
			if not is_instance_valid(u.target) or not u.target.alive:
				if u.champ.is_empty():
					u.clear_orders()
				else:
					world.champions.back_home(u)
			else:
				_fight(u, u.target, delta)
		Unit.Job.GATHER:
			_gather(u, delta)
		Unit.Job.FARM:
			_farm(u, delta)
		Unit.Job.BUILD:
			_build(u, delta)
		Unit.Job.SHELTER:
			if u.follow_path(delta, u.move_speed() * 1.25):
				if is_instance_valid(u.target) and u.target.working() and u.target.distance_to(u.grid_pos) < 1.6:
					u.sheltered_in = u.target
					u.visible = false
					world.ui_deselect(u)
				else:
					u.job = Unit.Job.IDLE

func _support(u: Unit, delta: float) -> void:
	var v := world.villages.nearest(u.grid_pos)
	var near := v != null and v.center().distance_to(u.grid_pos) < 14.0
	if near:
		var t := world.buildings.temple_power(v)
		if t > 0.0:
			u.heal(t * delta)
		if not world.is_night:
			u.heal((8.0 if u.is_hero else 3.0) * delta)
	if u.is_hero:
		u.heal(Game.stats.talents.total("regen") * delta)
	elif u.data.heal > 0.0:
		for o in in_radius(u.grid_pos, 4.0):
			if o != u and o.hp < o.max_hp():
				o.heal(u.data.heal * delta)
				if u.strike <= 0.0 and u.cooldown <= 0.0:
					u.strike = Unit.STRIKE
					u.cooldown = 1.0
					world.fx.text(o.position + Vector2(0, -44), "+", Color("b8ff9a"))

## Combate automático para quem está parado. Retorna true se está lutando.
func _guard(u: Unit, delta: float) -> bool:
	if u.is_hero:
		return false
	if u.target is Enemy and is_instance_valid(u.target) and u.target.alive and u.target.grid_pos.distance_to(u.post) < 14.0:
		_fight(u, u.target, delta)
		return true
	u.target = null
	if u.think <= 0.0:
		u.think = 0.4
		var sight := maxf(10.0 if world.is_night else 6.0, u.attack_range() + 1.5)
		var e := world.enemies.nearest(u.grid_pos, sight)
		if e:
			u.target = e
			u.repath = 0.0
			return true
		if u.job == Unit.Job.IDLE and u.grid_pos.distance_to(u.post) > 1.5 and u.path_i >= u.path.size():
			u.set_path(world.find_path(u.cell(), Vector2i(u.post)))
	if u.job == Unit.Job.IDLE:
		u.follow_path(delta, u.move_speed())
	return false

func _fight(u: Unit, e: Enemy, delta: float) -> void:
	var d := u.grid_pos.distance_to(e.grid_pos)
	if d <= u.attack_range() + e.reach():
		u.stop()
		u.face(e.grid_pos - u.grid_pos)
		if u.cooldown <= 0.0:
			_strike(u, e)
		return
	u.repath -= delta
	if u.repath <= 0.0:
		u.repath = 0.7
		u.set_path(world.find_path(u.cell(), world.free_near(Vector2i(e.grid_pos))))
	u.follow_path(delta, u.move_speed())

func _strike(u: Unit, e: Enemy) -> void:
	u.strike = Unit.STRIKE
	if Versus.active and e.camp < 0: # 1v1: quem bate vira o alvo do monstro
		e.set_meta("aggro", u)
		e.set_meta("aggro_until", Time.get_ticks_msec() + 5000)
	var dmg: float
	var crit := false
	if u.champ.is_empty():
		u.cooldown = u.data.attack_interval
		dmg = u.data.damage * (1.0 + Game.stats.talents.total("tower_dmg") + world.buildings.damage_bonus() + 0.08 * maxi(0, u.village.barracks_level - 1))
	else:
		u.cooldown = u.data.attack_interval / world.champions.haste(u)
		crit = randf() < world.champions.crit(u)
		dmg = world.champions.damage(u) * (2.0 if crit else 1.0)
		world.fx.text(e.position + Vector2(0, -44), str(int(dmg)) + ("!" if crit else ""), Color("ffd040") if crit else Color.WHITE)
	if u.data.projectile != "":
		world.combat.shoot(u.position + Vector2(0, -20), e, {"damage": dmg, "type": u.data.damage_type, "splash": u.data.splash, "tex": u.data.projectile})
	else:
		if not u.champ.is_empty() and Game.stats.talents.total("cleave") > 0.0:
			for o in world.enemies.in_radius(u.grid_pos, 1.9):
				world.enemies.hit(o, dmg, u.data.damage_type)
		else:
			world.enemies.hit(e, dmg, u.data.damage_type)
		Sound.at("sword", u.position)

func _gather(u: Unit, delta: float) -> void:
	if u.returning:
		if u.follow_path(delta, u.move_speed()):
			_deliver(u)
		return
	if not world.nodes.has(u.res_cell):
		u.working = false
		_next_node(u)
		return
	if not u.working:
		if u.follow_path(delta, u.move_speed()):
			if u.grid_pos.distance_to(Vector2(u.res_cell) + Vector2(0.5, 0.5)) < 1.6:
				u.working = true
				u.fails = 0
				u.face(Vector2(u.res_cell) + Vector2(0.5, 0.5) - u.grid_pos)
			else:
				_next_node(u)
		return
	var rate := GATHER_RATE * (1.0 + Game.stats.talents.total("gather") + _post_bonus(u)) * (1.6 if u.is_hero else world.life.work_bonus(u.village) * (1.25 if u.cheer > 0.0 else 1.0))
	rate *= world.map.biome_rate(u.res_kind)
	var got := world.harvest(u.res_cell, minf(rate * delta, u.capacity() - u.carry))
	u.carry += got
	if u.hit_now:
		world.shake_node(u.res_cell)
		Sound.at({"wood": "chop", "food": "leaves"}.get(u.res_kind, "pick"), u.position)
		world.fx.burst(Iso.to_screen(Vector2(u.res_cell) + Vector2(0.5, 0.5)) + Vector2(0, -10), {"wood": Color("c89a5a"), "food": Color("6ab04a"), "gold": Color("ffe27a")}.get(u.res_kind, Color("b8b4b0")), 4)
	if u.carry >= u.capacity() - 0.01:
		u.returning = true
		u.working = false
		_go_deliver(u)

func _post_bonus(u: Unit) -> float:
	var b := nearest_dropoff(u.grid_pos, u.res_kind)
	return b.data.gather_bonus * b.level if b else 0.0

func nearest_dropoff(p: Vector2, item: String) -> Building:
	var best: Building = null
	var bd := INF
	for b in world.buildings.list:
		if b.working() and b.data.dropoff.has(item):
			var d := b.distance_to(p)
			if d < bd:
				bd = d
				best = b
	return best

func _go_deliver(u: Unit) -> void:
	var b := nearest_dropoff(u.grid_pos, u.res_kind)
	if b == null:
		u.clear_orders()
		return
	u.target = b
	u.set_path(world.path_beside(u.cell(), b.cells()))

func _deliver(u: Unit) -> void:
	var n := int(round(u.carry))
	if is_instance_valid(u.target) and u.target is Building and u.target.distance_to(u.grid_pos) < 1.7:
		var fit := Game.stock.add(u.carry_kind, n)
		if fit > 0:
			Sound.at("drop", u.position)
			world.fx.text(u.position + Vector2(0, -46), "+%d %s" % [fit, Db.items[u.carry_kind].display_name], Color("ffe27a"))
			Game.stats.gain_xp(1)
	u.carry = 0.0
	u.returning = false
	u.target = null
	if world.nodes.has(u.res_cell):
		u.set_path(world.path_beside(u.cell(), [u.res_cell] as Array[Vector2i]))
	else:
		_next_node(u)

func _next_node(u: Unit) -> void:
	u.fails += 1
	if u.fails > 5:
		u.clear_orders()
		return
	var skip := {u.res_cell: true}
	for k in 3:
		var c := find_node_near(ITEM_NODE[u.res_kind], Vector2(u.res_cell), 16, skip)
		if c.x < 0:
			break
		u.set_path(world.path_beside(u.cell(), [c] as Array[Vector2i]))
		if world.path_ok:
			u.res_cell = c
			u.working = false
			return
		skip[c] = true
	if u.carry > 0.5:
		u.returning = true
		_go_deliver(u)
	else:
		u.clear_orders()
		if not u.is_hero:
			u.set_sheet("campones")

func _farm(u: Unit, delta: float) -> void:
	if not is_instance_valid(u.target) or not u.target.working():
		u.clear_orders()
		return
	if not u.working:
		if u.follow_path(delta, u.move_speed()):
			u.working = true
			u.face(u.target.center() - u.grid_pos)
		return
	if u.hit_now:
		Sound.at("leaves", u.position)
	u.carry += delta * 0.75 * world.life.work_bonus(u.village) * world.map.biome_rate("food") * (1.25 if u.cheer > 0.0 else 1.0) * (1.0 + Game.stats.talents.total("gather") + u.target.data.gather_bonus * (u.target.level - 1))
	if u.carry >= u.capacity():
		u.carry = 0.0
		var fit := Game.stock.add("food", int(u.capacity()))
		if fit > 0:
			world.fx.text(u.position + Vector2(0, -46), "+%d Comida" % fit, Color("ffe27a"))

func _build(u: Unit, delta: float) -> void:
	var b: Building = u.target if is_instance_valid(u.target) else null
	if b == null or b.ruined or (b.progress >= 1.0 and b.hp >= b.max_hp() - 0.5):
		_after_build(u, b)
		return
	if not u.working:
		if u.follow_path(delta, u.move_speed()):
			if b.distance_to(u.grid_pos) < 1.7:
				u.working = true
				u.face(b.center() - u.grid_pos)
			else:
				Events.message.emit("O construtor não alcança a obra.")
				u.resume = {}
				u.clear_orders()
		return
	if u.hit_now:
		Sound.at("hammer", u.position)
		world.fx.burst(u.position + Vector2(10 * signf(Iso.to_screen(u.facing).x), -12), Color("d8c8a8"), 3)
	if b.progress < 1.0:
		if b.build(delta):
			world.buildings.completed(b)
	else:
		b.heal(b.max_hp() * 0.03 * delta)

## Depois da obra: próxima obra por perto, ou o trabalho que o prédio sugere, ou o anterior.
func _after_build(u: Unit, b: Building) -> void:
	for o in world.buildings.list:
		if o.progress < 1.0 and not o.ruined and o.center().distance_to(u.grid_pos) < 20.0:
			order_build([u], o)
			return
	var memory: Dictionary = u.resume
	u.clear_orders()
	u.resume = {}
	if b and b.working():
		if b.data.id == "farm" and farmers(b) < b.data.workers:
			start_farm(u, b)
			return
		if b.data.id == "sawmill":
			if assign("wood", [u]): return
		if b.data.id == "quarry":
			if assign("stone", [u]): return
	u.resume = memory
	do_resume(u)

# ---------- herói ----------
func revive_hero() -> void:
	var v := world.villages.capital()
	hero.alive = true
	hero.visible = true
	hero.hp = hero.max_hp()
	hero.grid_pos = Vector2(world.free_near(v.hall.cell + Vector2i(1, 5))) + Vector2(0.5, 0.5)
	hero.position = Iso.to_screen(hero.grid_pos)
	hero.clear_orders()
	hero.queue_redraw()

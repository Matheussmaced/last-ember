## Pool, movimentação, separação e ataques dos monstros (invasores noturnos e guardiões de locais).
class_name EnemyManager
extends Node

const CAMP_WAKE := 16.0
var world: World
var active: Array[Enemy] = []
var pool: Array[Enemy] = []
var grid: Dictionary = {}
var aura_timer := 0.0

func spawn(id: String, at: Vector2, hp_mult := 1.0, dmg_mult := 1.0, speed_mult := 1.0, armor := 0.0, small := false) -> Enemy:
	var e: Enemy
	if pool.is_empty():
		e = Enemy.new()
		world.entities.add_child(e)
	else:
		e = pool.pop_back()
	e.spawn(Db.enemies[id], at, hp_mult, dmg_mult, speed_mult, armor, small)
	active.append(e)
	_index(e)
	return e

func _index(e: Enemy) -> void:
	var c := Vector2i(e.grid_pos)
	if not grid.has(c):
		grid[c] = []
	grid[c].append(e)

func release(e: Enemy) -> void:
	e.alive = false
	e.visible = false
	active.erase(e)
	pool.append(e)

func raiders() -> int:
	var n := 0
	for e in active:
		if e.camp < 0:
			n += 1
	return n

## Remove os invasores; guardiões de locais permanecem.
func clear_raiders(v: Village = null) -> void:
	for e in active.duplicate():
		if e.camp < 0 and (v == null or e.village == v):
			world.fx.burst(e.position + Vector2(0, -14), Color("6a5f7a"), 6)
			release(e)

func hit(e: Enemy, amount: float, type: String, pierce := false) -> void:
	if not e.alive:
		return
	if e.camp >= 0 and not e.is_prey_valid():
		e.think = 0.0
	if e.take_damage(amount, type, pierce):
		var d := e.data
		var at := e.position
		var raider := e.camp < 0
		var was_elite := e.elite
		if d.splits > 0 and not e.small:
			for k in d.splits:
				var s := spawn(d.id, e.grid_pos + Vector2(k * 0.5 - 0.25, 0.1), e.hp_max / d.hp, e.dmg / d.damage, 1.0, 0.0, true)
				s.village = e.village
				s.camp = e.camp
				s.home = e.home
		release(e)
		Game.kills += 1
		Game.stats.gain_xp(d.xp)
		Events.enemy_killed.emit(d, at, raider)
		if was_elite:
			Game.elites += 1
			Events.elite_killed.emit(at)

## Inimigos num raio, usando o hash espacial.
func in_radius(p: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var c := Vector2i(p)
	var k := int(ceil(r))
	for y in range(c.y - k, c.y + k + 1):
		for x in range(c.x - k, c.x + k + 1):
			for e in grid.get(Vector2i(x, y), []):
				if e.alive and e.grid_pos.distance_to(p) <= r:
					out.append(e)
	return out

func nearest(p: Vector2, r: float) -> Enemy:
	var best: Enemy = null
	var bd := r
	for e in in_radius(p, r):
		var d := e.grid_pos.distance_to(p)
		if d <= bd:
			bd = d
			best = e
	return best

func tick(delta: float) -> void:
	grid.clear()
	for e in active:
		_index(e)
	aura_timer -= delta
	if aura_timer <= 0.0:
		aura_timer = 0.5
		for e in active:
			e.buff = 0.0
		for e in active:
			if e.data.aura > 0.0:
				for other in in_radius(e.grid_pos, 3.0):
					if other != e:
						other.buff = e.data.aura
	for e in active.duplicate():
		if e.alive and e.burn_time > 0.0:
			e.burn_time -= delta
			world.combat.damage_dealt += minf(e.hp, e.burn * delta)
			hit(e, e.burn * delta, "magic")
			if randf() < delta * 5.0:
				world.fx.burst(e.position + Vector2(0, -14 - e.height()), Color("ff9a30"), 2)
		if e.alive:
			e.moving = false
			if e.camp >= 0:
				# Acampamentos longe de todos dormem.
				if e.prey == null and e.grid_pos.distance_to(e.home) < 1.0:
					e.think -= delta
					if e.think > 0.0:
						if world.on_screen(e.position):
							e.animate(delta)
						continue
			_update(e, delta)
			if e.alive and world.on_screen(e.position):
				e.animate(delta)

func _update(e: Enemy, delta: float) -> void:
	e.cooldown -= delta
	e.slow_time -= delta
	e.think -= delta
	e.shun_t -= delta
	if e.stun_time > 0.0:
		e.stun_time -= delta
		return
	if e.think <= 0.0:
		e.think = 0.35
		_choose_prey(e)
	var spd: float = e.speed * (1.0 + e.buff) * Versus.enemy_speed(e)
	if e.slow_time > 0.0:
		spd *= 1.0 - e.slow_factor
	if not e.is_prey_valid():
		e.prey = null
	if e.prey:
		var d := e.grid_pos.distance_to(e.prey.grid_pos)
		if d <= e.data.attack_range + e.reach():
			if e.stuck_t <= 0.0:
				e.stuck_hp = e.prey.hp
			e.stuck_t += delta
			if e.stuck_t > 20.0 and e.data.projectile != "":
				e.stuck_t = 0.0
				if e.prey.hp >= e.stuck_hp - 1.0 and e.camp < 0:
					e.prey = null
					e.shun_t = 10.0
					return
			_strike(e, e.prey, null)
			return
		if e.data.flying or _clear_line(e.grid_pos, e.prey.grid_pos) or _aggro_unit(e) == e.prey:
			_move(e, e.prey.grid_pos, spd, delta)
			return
		e.prey = null
	if e.camp >= 0:
		if e.grid_pos.distance_to(e.home) > 0.6:
			_move(e, e.home, spd, delta)
			e.hp = minf(e.hp_max, e.hp + e.hp_max * 0.1 * delta)
		return
	if is_instance_valid(e.prey_building) and not e.prey_building.ruined and e.prey_building.distance_to(e.grid_pos) <= e.data.attack_range + e.reach():
		_strike(e, null, e.prey_building)
		return
	var ab := _aggro_building(e)
	if ab and ab == e.prey_building: # 1v1: anda até a torre que está atirando nele
		var before := e.grid_pos
		_move(e, ab.center(), spd, delta)
		var stuck: float = e.get_meta("ab_stuck", 0.0)
		stuck = stuck + delta if e.grid_pos.distance_to(before) < spd * delta * 0.3 else 0.0
		e.set_meta("ab_stuck", stuck)
		if stuck > 1.2: # sem caminho até a torre (muro no meio): volta ao caminho normal
			e.set_meta("aggro_b_until", 0)
			e.set_meta("ab_stuck", 0.0)
			e.set_meta("ab_ignore", ab)
			e.set_meta("ab_ignore_until", Time.get_ticks_msec() + 6000)
		return
	if e.village == null or not e.village.standing():
		e.village = world.villages.capital()
	var hall := e.village.hall
	if e.data.flying:
		if hall.distance_to(e.grid_pos) < maxf(0.4, e.data.attack_range * 0.8):
			_strike(e, null, hall)
		else:
			_move(e, hall.center(), spd, delta)
		return
	var here := Vector2i(e.grid_pos)
	if not e.village.flow.reaches(here):
		_move(e, hall.center(), spd, delta)
		return
	var next := e.village.flow.next_cell(here)
	var blocker: Building = world.buildings.occupied.get(next)
	# só cruza uma obra quando não existe outro caminho
	e.squeeze = blocker != null and blocker.is_site()
	if blocker and not blocker.is_site() and not blocker.ruined and blocker.distance_to(e.grid_pos) < 0.55 + e.reach() * 0.5:
		_strike(e, null, blocker)
		return
	_move(e, Vector2(next) + Vector2(0.5, 0.5), spd, delta)

func _choose_prey(e: Enemy) -> void:
	e.prey_building = null
	var sight := maxf(e.data.attack_range + 0.5, 2.6)
	if e.camp >= 0:
		sight = 6.5
		if e.grid_pos.distance_to(e.home) > 11.0:
			e.prey = null
			return
	elif e.data.behavior == "hunter":
		sight = 7.0
	elif e.data.behavior == "siege":
		sight = 1.2
	e.prey = world.units.nearest(e.grid_pos, sight)
	if e.camp < 0 and e.has_meta("aggro") and Time.get_ticks_msec() < int(e.get_meta("aggro_until", 0)):
		var a = e.get_meta("aggro")
		if is_instance_valid(a) and a.alive and a.sheltered_in == null and a.grid_pos.distance_to(e.grid_pos) < 9.0:
			e.prey = a # revida em quem está batendo nele, em vez de seguir para o muro
			e.shun_t = 0.0
			return
	var ab := _aggro_building(e)
	if ab:
		e.prey = null
		e.prey_building = ab
		return
	if e.shun_t > 0.0 and e.camp < 0:
		e.prey = null
	elif e.prey == null:
		e.stuck_t = 0.0
	if e.camp < 0 and (e.data.projectile != "" or e.data.behavior == "siege" or e.data.boss):
		var bd := e.data.attack_range + e.reach()
		for k in 8:
			# Amostra ao redor em vez de varrer todas as construções.
			var b: Building = world.buildings.occupied.get(Vector2i(e.grid_pos + Vector2.from_angle(k * TAU / 8.0) * bd))
			if b and not b.ruined and not b.is_site() and (e.prey_building == null or b.data.is_tower()):
				e.prey_building = b

func _move(e: Enemy, goal: Vector2, spd: float, delta: float) -> void:
	var dir := goal - e.grid_pos
	if dir.length() < 0.05:
		return
	dir = dir.normalized()
	for o in grid.get(Vector2i(e.grid_pos), []):
		if o != e:
			var away: Vector2 = e.grid_pos - o.grid_pos
			if away.length_squared() < 0.16:
				dir += away.normalized() * 0.35 if away != Vector2.ZERO else Vector2(randf() - 0.5, randf() - 0.5)
	var step := dir.limit_length(1.0) * spd * delta
	var np := e.grid_pos + step
	if e.data.flying or _walkable(Vector2i(np), e):
		e.grid_pos = np
	elif _walkable(Vector2i(Vector2(np.x, e.grid_pos.y)), e):
		e.grid_pos.x = np.x
	elif _walkable(Vector2i(Vector2(e.grid_pos.x, np.y)), e):
		e.grid_pos.y = np.y
	else:
		e.grid_pos = e.grid_pos.move_toward(Vector2(Vector2i(e.grid_pos)) + Vector2(0.5, 0.5), spd * delta)
	e.position = Iso.to_screen(e.grid_pos)
	e.moving = true
	var sx := step.x - step.y
	if absf(sx) > 0.002:
		e.facing = signf(sx)

func _walkable(c: Vector2i, e: Enemy = null) -> bool:
	if not MapGenerator.inside(c) or world.terrain_block[c.y * MapGenerator.SIZE + c.x]:
		return false
	var b: Building = world.buildings.occupied.get(c)
	return b == null or b.ruined or (e != null and b.is_site() and (e.squeeze or world.buildings.occupied.get(Vector2i(e.grid_pos)) == b))

func _strike(e: Enemy, u: Unit, b: Building) -> void:
	var at := u.grid_pos if u else b.center()
	var sx := (at - e.grid_pos).x - (at - e.grid_pos).y
	if absf(sx) > 0.05:
		e.facing = signf(sx)
	if e.cooldown > 0.0:
		return
	e.cooldown = e.data.attack_interval
	e.strike = 0.3
	if e.data.projectile != "":
		world.combat.enemy_shoot(e, u, b)
	else:
		Sound.at("boom" if e.data.area_radius > 0.0 else "thud", e.position)
		land(e.data, e.dmg * (1.0 + e.buff), at if u else e.grid_pos, u, b)
		if b and b.data.id == "wall" and b.tier() == 2:
			hit(e, 3.0, "physical", true)

## Aplica o golpe (corpo a corpo ou chegada do projétil).
func land(d: EnemyData, amount: float, at: Vector2, u: Unit, b: Building) -> void:
	if d.area_radius > 0.0:
		world.fx.ring(Iso.to_screen(at), d.area_radius * 34.0, Color("d8a860") if d.damage_type == "physical" else Color("c07af0"))
		var seen := {}
		var k := int(ceil(d.area_radius))
		for y in range(-k, k + 1):
			for x in range(-k, k + 1):
				var o: Building = world.buildings.occupied.get(Vector2i(at) + Vector2i(x, y))
				if o and not seen.has(o):
					seen[o] = true
					o.take_damage(amount * d.structure_multiplier)
		if b and not seen.has(b):
			b.take_damage(amount * d.structure_multiplier)
		for o in world.units.in_radius(at, d.area_radius):
			o.take_damage(amount)
	elif b:
		if is_instance_valid(b):
			b.take_damage(amount * d.structure_multiplier)
	elif is_instance_valid(u) and u.sheltered_in == null:
		u.take_damage(amount)

func _clear_line(a: Vector2, b: Vector2) -> bool:
	var steps := int(a.distance_to(b) * 2.5) + 1
	for i in steps:
		if not _walkable(Vector2i(a.lerp(b, float(i) / steps))):
			return false
	return true

## 1v1: unidade que bateu neste monstro nos últimos segundos (ele revida nela).
func _aggro_unit(e: Enemy) -> Unit:
	if not Versus.active or not e.has_meta("aggro") or Time.get_ticks_msec() >= int(e.get_meta("aggro_until", 0)):
		return null
	var a = e.get_meta("aggro")
	return a if is_instance_valid(a) and a.alive else null

## 1v1: torre que atirou neste monstro nos últimos segundos (ele vai até ela).
func _aggro_building(e: Enemy) -> Building:
	if not Versus.active or e.camp >= 0 or not e.has_meta("aggro_b") or Time.get_ticks_msec() >= int(e.get_meta("aggro_b_until", 0)):
		return null
	var b = e.get_meta("aggro_b")
	if not is_instance_valid(b) or b.ruined or b.distance_to(e.grid_pos) > 10.0:
		return null
	if e.get_meta("ab_ignore", null) == b and Time.get_ticks_msec() < int(e.get_meta("ab_ignore_until", 0)):
		return null
	return b

## Disparo das torres e projéteis de todos os lados (com pool).
class_name CombatManager
extends Node

const LOOK := {"arrow": ["arrow", Color.WHITE], "ball": ["ball", Color.WHITE], "orb": ["orb", Color.WHITE], "holy": ["orb", Color(1.6, 1.3, 0.5)], "dark_orb": ["orb", Color(1.1, 0.45, 1.5)], "fireball": ["orb", Color(1.8, 0.7, 0.25)], "bolt": ["arrow", Color(1.4, 1.2, 0.9)], "frost": ["orb", Color(0.8, 1.5, 1.8)], "flame": ["orb", Color(1.9, 0.9, 0.2)]}
const SOUNDS := {"arrow": "arrow", "ball": "cannon", "orb": "magic", "holy": "holy", "dark_orb": "dark", "fireball": "fire", "bolt": "arrow", "frost": "magic", "flame": "fire"}
var world: World
var shots: Array = []
var pool: Array[Sprite2D] = []
var damage_dealt := 0.0

func tower_stats(b: Building) -> Dictionary:
	var d := b.data
	var t := Game.stats.talents
	var dmg := d.damage * (1.0 + 0.24 * (b.level - 1)) * (1.0 + t.total("tower_dmg") + world.buildings.damage_bonus())
	if world.is_night and b.village and b.village.decrees.has("watch"):
		dmg *= 1.15
	if d.damage_type == "magic":
		dmg *= 1.0 + 0.01 * (Game.stats.attributes.intelligence - 1)
	if d.id in ["cannon_tower", "ballista_tower"] and b.level >= 4:
		dmg *= 1.2
	var interval := d.attack_interval / (1.0 + 0.03 * (b.level - 1) + t.total("tower_speed"))
	if not b.supplied:
		interval *= 2.0
	var splash := d.splash * (1.35 if (d.id == "mage_tower" or d.id == "frost_tower") and b.level >= 4 else (1.4 if d.id == "fire_tower" and b.level >= 7 else 1.0))
	var shots_n := 1
	if d.id == "archer_tower":
		shots_n = 3 if b.level >= 10 else (2 if b.level >= 4 else 1)
	elif d.id in ["cannon_tower", "ballista_tower"] and b.level >= 10:
		shots_n = 2
	elif d.id == "mage_tower" and b.level >= 10:
		shots_n = 3
	var s := {"damage": dmg, "interval": interval, "splash": splash, "shots": shots_n, "type": d.damage_type, "tex": d.projectile,
		"range": d.attack_range * (1.0 + 0.035 * (b.level - 1) + t.total("tower_range")),
		"slow": 0.55 if d.id == "mage_tower" and b.level >= 7 else (0.65 if d.id == "frost_tower" and b.level >= 7 else d.slow),
		"stun": 0.7 if d.id in ["cannon_tower", "ballista_tower"] and b.level >= 7 else (0.6 if d.id == "frost_tower" and b.level >= 10 else 0.0),
		"burn": dmg * (0.9 if b.level >= 10 else 0.5) if d.id == "fire_tower" else 0.0,
		"burn_time": 5.0 if b.level >= 4 else 3.0,
		"pierce": d.id == "ballista_tower" or (d.id == "archer_tower" and b.level >= 7)}
	Versus.tower_mods(s) # cartas do 1v1 (chuva, fúria, névoa, bênção)
	return s

func tick(delta: float) -> void:
	for b in world.buildings.list:
		if not b.data.is_tower() or not b.working() or Versus.tower_blocked(b):
			continue
		b.cooldown -= delta
		if b.cooldown > 0.0:
			# meio segundo antes do tiro a torre arma o disparo; a flecha sai no quadro 12 da folha
			if b.cooldown < 0.5 and not b.winding:
				b.winding = true
				if not world.enemies.in_radius(b.center(), tower_stats(b).range).is_empty():
					Db.play_once(b.sprite, b.sprite_id() + "_attack", b.sprite_id(), 24.0, clampi(int((0.5 - b.cooldown) * 24.0), 0, 11))
			continue
		b.winding = false
		var s := tower_stats(b)
		var targets: Array = world.enemies.in_radius(b.center(), s.range)
		if b.data.id == "cannon_tower":
			targets = targets.filter(func(e): return not e.data.flying)
		if targets.is_empty():
			b.cooldown = 0.15
			continue
		b.cooldown = s.interval
		if not b.sprite.has_meta("play"):
			Db.play_once(b.sprite, b.sprite_id() + "_attack", b.sprite_id(), 24.0, 12)
		var hall := b.village.center()
		targets.sort_custom(func(a, c): return a.grid_pos.distance_squared_to(hall) < c.grid_pos.distance_squared_to(hall))
		for i in s.shots:
			shoot(b.position + Vector2(index_offset(i), b.sprite.offset.y + 34.0), targets[i % targets.size()], s)
			if Versus.active: # 1v1: o monstro atingido vai atrás da torre que atirou nele
				var t: Enemy = targets[i % targets.size()]
				if t.camp < 0 and not t.data.flying:
					t.set_meta("aggro_b", b)
					t.set_meta("aggro_b_until", Time.get_ticks_msec() + 5000)
	tick_shots(delta)

## Move os projéteis (no 1v1 quem ataca só roda esta parte, com os tiros que vêm de quem defende).
func tick_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var p: Dictionary = shots[i]
		p.t += delta / p.duration
		if p.target and is_instance_valid(p.target) and p.target.alive:
			p.to = p.target.position + Vector2(0, -16 - (p.target.height() if p.target is Enemy else 0.0))
			p.at = p.target.grid_pos
		var node: Sprite2D = p.node
		var before := node.position
		node.position = p.from.lerp(p.to, minf(p.t, 1.0)) + Vector2(0, -sin(minf(p.t, 1.0) * PI) * p.arc)
		if p.tex in ["arrow", "bolt"] and node.position != before:
			node.rotation = (node.position - before).angle()
		if p.t >= 1.0:
			shots.remove_at(i)
			node.visible = false
			pool.append(node)
			p.done.call(p)

func index_offset(i: int) -> float:
	return [0.0, -8.0, 8.0][i % 3]

func _launch(from: Vector2, to: Vector2, tex: String, duration: float, arc: float, target: Node2D, done: Callable) -> Dictionary:
	var node: Sprite2D
	if pool.is_empty():
		node = Sprite2D.new()
		node.z_index = 20
		world.add_child(node)
	else:
		node = pool.pop_back()
	var look: Array = LOOK[tex]
	node.texture = Db.tex(look[0])
	node.self_modulate = look[1]
	node.scale = Vector2.ONE * (1.6 if tex == "fireball" else (2.0 if tex == "bolt" else 1.3))
	node.rotation = (to - from).angle() if tex in ["arrow", "bolt"] else 0.0
	node.position = from
	node.visible = true
	var p := {"node": node, "from": from, "to": to, "at": Iso.to_grid(to), "target": target, "t": 0.0, "tex": tex, "duration": duration, "arc": arc, "done": done}
	shots.append(p)
	Versus.on_shot(from, to, tex, duration, arc)
	return p

func shoot(from: Vector2, target: Enemy, s: Dictionary) -> void:
	Sound.at(SOUNDS[s.tex], from)
	var heavy: bool = s.tex == "ball"
	var p := _launch(from, target.position, s.tex, 0.5 if heavy else 0.28, 40.0 if heavy else 8.0, target, _impact)
	p.stats = s

## Projétil vindo da rede (1v1): só aparência, sem alvo.
func visual_arc(from: Vector2, to: Vector2, tex: String, duration: float, arc: float) -> void:
	if LOOK.has(tex):
		_launch(from, to, tex, duration, arc, null, func(_p): pass)

## Projétil apenas visual (habilidades).
func visual(from: Vector2, to: Vector2, tex: String, duration: float) -> void:
	_launch(from, to, tex, duration, 0.0, null, func(_p): pass)

func enemy_shoot(e: Enemy, u: Unit, b: Building) -> void:
	var d := e.data
	var amount := e.dmg * (1.0 + e.buff)
	var to := u.position if u else b.position + Vector2(0, -14)
	var from := e.position + Vector2(e.facing * 14.0, -22.0 - e.height())
	Sound.at(SOUNDS[d.projectile], from)
	_launch(from, to, d.projectile, 0.4, 10.0, u, func(p): world.enemies.land(d, amount, p.at, u if is_instance_valid(u) else null, b if is_instance_valid(b) else null))

func _impact(p: Dictionary) -> void:
	var s: Dictionary = p.stats
	var splash: float = s.splash
	if s.tex == "ball":
		Sound.at("boom", p.to)
	var victims: Array = []
	if splash > 0.0:
		victims = world.enemies.in_radius(p.at, splash)
		world.fx.ring(p.to, splash * 30.0, Color("9be8ff") if s.type == "magic" else Color("ffb050"))
		if s.tex == "ball":
			victims = victims.filter(func(e): return not e.data.flying)
	elif p.target.alive:
		victims = [p.target]
	for e in victims:
		if s.get("slow", 0.0) > 0.0:
			e.slow_factor = s.slow
			e.slow_time = 1.8
		if s.get("burn", 0.0) > 0.0:
			e.burn = maxf(e.burn, s.burn)
			e.burn_time = s.burn_time
		if s.get("stun", 0.0) > 0.0 and not e.data.boss:
			e.stun_time = s.stun
		damage_dealt += minf(e.hp, s.damage)
		world.enemies.hit(e, s.damage, s.type, s.get("pierce", false))

func clear() -> void:
	for p in shots:
		p.node.visible = false
		pool.append(p.node)
	shots.clear()

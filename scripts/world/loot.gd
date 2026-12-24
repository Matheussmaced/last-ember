## Moedas e equipamentos que os monstros largam. Só o explorador recolhe.
class_name Loot
extends Node

const REACH := 0.8
const MAGNET := 2.6
const MAX_DROPS := 220
const GEAR_CHANCE := 0.018 ## 0.8: metade da chance antiga

var world: World
var drops: Array = [] ## {"at": Vector2, "coins": int, "gear": Dictionary, "node": Sprite2D, "t": float}
var pool: Array[Sprite2D] = []

func _ready() -> void:
	Events.enemy_killed.connect(_on_kill)
	Events.elite_killed.connect(_on_elite)

## Elite: um anel de moedas e uma peça de pelo menos Raro.
func _on_elite(at: Vector2) -> void:
	var g := Iso.to_grid(at)
	for k in 6:
		drop_coins(g + Vector2.from_angle(k * TAU / 6.0) * 0.9, 3 + Game.wave / 4)
	drop_gear(g, Gear.roll(Game.wave + 10.0, 1))
	Events.message.emit("Um Marcado pela Brasa caiu!")

func _on_kill(d: EnemyData, at: Vector2, _raider: bool) -> void:
	var g := Iso.to_grid(at)
	if d.boss:
		for k in 10:
			drop_coins(g + Vector2.from_angle(k * TAU / 10.0) * 1.2, maxi(2, d.gold / 8))
		drop_gear(g, Gear.roll(Game.wave + 25.0, 1)) # chefe: pelo menos Raro
	else:
		drop_coins(g, maxi(1, d.gold))
		var night_mult: float = world.waves.plan.get("gear_mult", 1.0) if world.is_night else 1.0
		if randf() < GEAR_CHANCE * night_mult * (1.0 + Game.stats.talents.total("reward") + 0.03 * (Game.stats.attributes.luck - 1)):
			drop_gear(g, Gear.roll(Game.wave))

func _land(at: Vector2) -> Vector2:
	var c := Vector2i(at)
	if world.is_solid(c):
		return Vector2(world.free_near(c)) + Vector2(0.5, 0.5)
	return at

func drop_coins(at: Vector2, n: int) -> void:
	at = _land(at + Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)))
	# moedas demais no chão viram montes maiores
	if drops.size() >= MAX_DROPS:
		for d in drops:
			if d.coins > 0:
				d.coins += n
				return
	_add(at, n, {})

func drop_gear(at: Vector2, g: Dictionary) -> void:
	_add(_land(at), 0, g)

func _add(at: Vector2, coins: int, g: Dictionary) -> void:
	var s: Sprite2D
	if pool.is_empty():
		s = Sprite2D.new()
		world.entities.add_child(s)
	else:
		s = pool.pop_back()
	s.texture = Db.tex("icon_gold") if coins > 0 else Gear.icon(g)
	s.modulate = Color.WHITE
	s.offset = Vector2(0, -6)
	s.position = Iso.to_screen(at)
	s.visible = true
	drops.append({"at": at, "coins": coins, "gear": g, "node": s, "t": randf() * 6.0})

func pending() -> int:
	var n := 0
	for d in drops:
		n += d.coins
	return n

func tick(delta: float) -> void:
	var h := world.units.hero
	var alive: bool = h != null and h.alive and h.visible
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		d.t += delta
		var node: Sprite2D = d.node
		node.offset.y = -7.0 + roundf(sin(d.t * 3.0) * 1.5)
		if not alive or d.t < 0.35:
			continue
		var dist: float = h.grid_pos.distance_to(d.at)
		if dist < REACH:
			_take(d)
			node.visible = false
			pool.append(node)
			drops.remove_at(i)
		elif dist < MAGNET:
			d.at = d.at.move_toward(h.grid_pos, delta * 7.0)
			node.position = Iso.to_screen(d.at)

func _take(d: Dictionary) -> void:
	var h := world.units.hero
	if d.coins > 0:
		Game.stock.add("gold", d.coins)
		world.fx.text(h.position + Vector2(0, -48), "+%d" % d.coins, Color("ffe27a"))
		Sound.play("coin")
		Events.progress.emit("coin", d.coins)
	else:
		var g: Dictionary = d.gear
		Gear.store(g)
		world.fx.text(h.position + Vector2(0, -56), g.name, Gear.color(g))
		world.fx.burst(h.position + Vector2(0, -20), Gear.color(g), 18)
		Sound.play("treasure")
		Events.message.emit("%s encontrado: %s (%s). Equipe em Heróis (K)." % [Gear.RARITY[int(g.rarity)][0], g.name, Gear.text(g)])

func to_array() -> Array:
	return drops.map(func(d): return [snappedf(d.at.x, 0.1), snappedf(d.at.y, 0.1), d.coins, d.gear])

func from_array(a: Array) -> void:
	for e in a:
		var at := Vector2(float(e[0]), float(e[1]))
		if int(e[2]) > 0:
			_add(at, int(e[2]), {})
		elif Gear.valid(e[3]):
			_add(at, 0, Gear.fix(e[3]))

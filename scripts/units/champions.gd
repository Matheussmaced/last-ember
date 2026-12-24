## Heróis da vila: promovidos a partir de moradores, sobem de nível, usam equipamentos e
## atacam o que o explorador apontar.
class_name Champions
extends Node2D

## Atributos base por classe; "hall" é o nível do Centro que libera a classe.
const CLASSES := {
	"guerreiro": {"hp": 135.0, "dmg": 11.0, "range": 0.8, "interval": 0.9, "speed": 2.8, "armor": 4.0, "proj": "", "type": "physical", "splash": 0.0, "heal": 0.0, "hall": 1},
	"arqueiro": {"hp": 75.0, "dmg": 10.0, "range": 5.6, "interval": 1.0, "speed": 2.9, "armor": 0.0, "proj": "arrow", "type": "physical", "splash": 0.0, "heal": 0.0, "hall": 1},
	"guerreira": {"hp": 115.0, "dmg": 13.0, "range": 0.8, "interval": 0.8, "speed": 3.0, "armor": 2.0, "proj": "", "type": "physical", "splash": 0.0, "heal": 0.0, "hall": 2},
	"assassino": {"hp": 80.0, "dmg": 18.0, "range": 0.8, "interval": 0.7, "speed": 3.4, "armor": 0.0, "proj": "", "type": "physical", "splash": 0.0, "heal": 0.0, "hall": 2},
	"mago": {"hp": 65.0, "dmg": 13.0, "range": 5.2, "interval": 1.3, "speed": 2.6, "armor": 0.0, "proj": "orb", "type": "magic", "splash": 0.9, "heal": 0.0, "hall": 3},
	"sacerdote": {"hp": 85.0, "dmg": 6.0, "range": 4.5, "interval": 1.2, "speed": 2.7, "armor": 1.0, "proj": "holy", "type": "magic", "splash": 0.0, "heal": 4.0, "hall": 3},
}
## Pontos ganhos a cada nível: [nome, efeito por ponto, texto].
const UPS := {"power": ["Força", 0.08, "+8% dano"], "vigor": ["Vigor", 0.10, "+10% vida"], "haste": ["Rapidez", 0.07, "+7% ataque e passo"], "aim": ["Precisão", 0.06, "+6% crítico"]}
const MAX_LEVEL := 20
const SKILL_LEVEL := 3
const REVIVE := 25.0
const NAMES := ["Bram", "Lia", "Orin", "Sela", "Tavo", "Nara", "Ciro", "Isa", "Ulric", "Mira", "Dante", "Yara", "Kael", "Rosa", "Ivo", "Brisa"]

var world: World
var marked: Enemy
var mark_time := 0.0

func _ready() -> void:
	z_index = 35
	Events.enemy_killed.connect(_on_kill)

func all() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in world.units.list:
		if not u.champ.is_empty():
			out.append(u)
	return out

func limit() -> int:
	return mini(8, 1 + world.villages.capital().hall.level * 1)

func cost() -> Dictionary:
	var n := all().size()
	return {"gold": 15 + 25 * n, "food": 25 + 15 * n}

static func unit_data(cls: String) -> UnitData:
	var k: Dictionary = CLASSES[cls]
	var d := UnitData.new()
	d.id = cls
	d.display_name = HeroClass.CLASSES[cls].name
	d.hp = k.hp
	d.speed = k.speed
	d.damage = k.dmg
	d.attack_range = k.range
	d.attack_interval = k.interval
	d.damage_type = k.type
	d.projectile = k.proj
	d.splash = k.splash
	d.armor = k.armor
	d.heal = k.heal
	return d

static func fresh(cls: String) -> Dictionary:
	return {"class": cls, "name": NAMES.pick_random(), "level": 1, "xp": 0, "points": 0,
		"ups": {"power": 0, "vigor": 0, "haste": 0, "aim": 0}, "gear": empty_gear()}

func create(champ: Dictionary, at: Vector2i, v: Village) -> Unit:
	var u := world.units.spawn_data(unit_data(champ["class"]), at, v, champ)
	u.home = u.grid_pos
	return u

## Motivo para não promover, ou "".
func promote_error(cls: String) -> String:
	if Game.demo:
		return Game.DEMO_LOCKED + ": a demo não recruta heróis"
	if world.villages.capital().hall.level < CLASSES[cls].hall:
		return "Centro nível %d" % CLASSES[cls].hall
	if barracks() == null:
		return "Construa um Quartel: os heróis chegam por lá"
	if all().size() + coming() >= limit():
		return "Limite de heróis: %d (melhore o Centro)" % limit()
	if barracks().queue.size() >= 3:
		return "Fila do Quartel cheia"
	if not Game.stock.can_pay(cost()):
		return "Falta: " + Game.stock.missing_text(cost())
	return ""

## O morador selecionado, ou um parado, ou qualquer um.
func _recruit() -> Unit:
	var chosen: Array = world.selected_villagers()
	if not chosen.is_empty():
		return chosen[0]
	var idle := world.units.idle_villagers()
	if not idle.is_empty():
		return idle[0]
	for u in world.units.list:
		if u.data.civilian and u.alive and u.sheltered_in == null:
			return u
	return null

func promote(cls: String) -> String:
	var err := promote_error(cls)
	if err != "":
		return err
	Game.stock.pay(cost())
	var b := barracks()
	b.queue.append("hero:" + cls)
	if b.queue.size() == 1:
		b.train_left = world.buildings.queue_time(b, b.queue[0])
	Sound.play("upgrade")
	Events.message.emit("Um %s foi chamado ao Quartel." % HeroClass.CLASSES[cls].name.to_lower())
	return ""

## Quartel da capital que recebe os heróis (o de maior nível).
func barracks() -> Building:
	var best: Building = null
	for b in world.buildings.list:
		if b.data.id == "barracks" and b.village == world.villages.capital() and b.working() and (best == null or b.level > best.level):
			best = b
	return best

## Heróis chamados que ainda não chegaram.
func coming() -> int:
	var n := 0
	for b in world.buildings.list:
		for q in b.queue:
			if str(q).begins_with("hero:"):
				n += 1
	return n

# ---------- atributos ----------
func gear_bonus(u: Unit, stat: String) -> float:
	var total := 0.0
	for slot in u.champ.gear:
		var g: Dictionary = u.champ.gear[slot]
		if not g.is_empty() and g.stat == stat:
			total += Gear.value(g)
	return total

static func _growth(champ: Dictionary) -> float:
	return 1.0 + 0.06 * (champ.level - 1)

func max_hp(u: Unit) -> float:
	return u.data.hp * _growth(u.champ) * (1.0 + UPS.vigor[1] * u.champ.ups.vigor + gear_bonus(u, "hp"))

func haste(u: Unit) -> float:
	return 1.0 + UPS.haste[1] * u.champ.ups.haste + gear_bonus(u, "haste")

func damage(u: Unit) -> float:
	# A liderança do explorador (Força e talentos) fortalece todos os heróis.
	var lead: float = 1.0 + 0.02 * (Game.stats.attributes.strength - 1) + Game.stats.talents.total("player_dmg") + world.buildings.damage_bonus()
	return u.data.damage * _growth(u.champ) * (1.0 + UPS.power[1] * u.champ.ups.power + gear_bonus(u, "dmg")) * lead

func crit(u: Unit) -> float:
	return 0.05 + UPS.aim[1] * u.champ.ups.aim + gear_bonus(u, "crit") + Game.stats.talents.total("crit")

func speed(u: Unit) -> float:
	return u.data.speed * (1.0 + 0.5 * (haste(u) - 1.0) + gear_bonus(u, "speed"))

static func xp_needed(level: int) -> int:
	return int(PlayerStats.slow(level) * (40 + 28 * level + 2 * level * level)) # 0.8: mais lento a partir do nível 4

func gain_xp(u: Unit, amount: int) -> void:
	if u.champ.level >= MAX_LEVEL:
		return
	u.champ.xp += amount
	while u.champ.xp >= xp_needed(u.champ.level) and u.champ.level < MAX_LEVEL:
		u.champ.xp -= xp_needed(u.champ.level)
		u.champ.level += 1
		u.champ.points += 1
		u.hp = max_hp(u)
		world.fx.text(u.position + Vector2(0, -56), "%s: nível %d!" % [u.champ.name, u.champ.level], Color("9be8ff"))
		world.fx.ring(u.position, 50.0, Color("9be8ff"))
		if u.champ.level == SKILL_LEVEL:
			Events.message.emit("%s aprendeu %s!" % [u.champ.name, HeroClass.CLASSES[u.champ["class"]].skill])
		u.queue_redraw()
	Events.gear_changed.emit()

func _on_kill(d: EnemyData, at: Vector2, _raider: bool) -> void:
	var g := Iso.to_grid(at)
	for u in all():
		if u.alive and u.grid_pos.distance_to(g) < 9.0:
			gain_xp(u, d.xp)

func spend(u: Unit, up: String) -> bool:
	if u.champ.points <= 0 or not UPS.has(up):
		return false
	u.champ.points -= 1
	u.champ.ups[up] += 1
	if up == "vigor":
		u.hp = max_hp(u)
	Sound.play("upgrade")
	Events.gear_changed.emit()
	return true

## Veste o item do baú; o que estava equipado volta para o baú.
func equip(u: Unit, index: int) -> void:
	if index < 0 or index >= Game.gear.size():
		return
	var g: Dictionary = Game.gear[index]
	Game.gear.remove_at(index)
	var old: Dictionary = u.champ.gear.get(g.slot, {})
	u.champ.gear[g.slot] = g
	if not old.is_empty():
		Game.gear.append(old)
	u.hp = minf(u.hp, max_hp(u))
	Sound.play("forge")
	Events.gear_changed.emit()

## Tira a peça do herói e guarda no baú.
func unequip(u: Unit, slot: String) -> void:
	var g: Dictionary = u.champ.gear.get(slot, {})
	if g.is_empty():
		return
	u.champ.gear[slot] = {}
	Gear.store(g)
	u.hp = minf(u.hp, max_hp(u))
	Sound.play("drop")

static func empty_gear() -> Dictionary:
	var out := {}
	for slot in Gear.SLOTS:
		out[slot] = {}
	return out

func sell(index: int) -> void:
	if index >= 0 and index < Game.gear.size():
		Game.stock.add("gold", Gear.price(Game.gear[index]))
		Game.gear.remove_at(index)
		Sound.play("coin")
		Events.gear_changed.emit()

# ---------- chamar os heróis ----------
## O inimigo visível mais próximo do ponto (grade).
func enemy_near(p: Vector2, r: float) -> Enemy:
	var e := world.enemies.nearest(p, r)
	return e if e and world.exploration.is_revealed(Vector2i(e.grid_pos)) else null

## Manda o herói livre mais próximo (dois, contra chefes) cuidar do inimigo. Retorna o motivo da falha.
func call_to(e: Enemy) -> String:
	if e == null:
		return "Nenhum inimigo à vista"
	var free := all().filter(func(u): return u.alive and u.visible and not (u.job == Unit.Job.ATTACK and is_instance_valid(u.target) and u.target.alive))
	if free.is_empty():
		return "Nenhum herói livre. Promova um morador (K)."
	free.sort_custom(func(a, b): return a.grid_pos.distance_squared_to(e.grid_pos) < b.grid_pos.distance_squared_to(e.grid_pos))
	var send := free.slice(0, 3 if e.data.boss else 1)
	for u in send:
		var home: Vector2 = u.home
		world.units.order_attack([u], e)
		u.home = home
		world.fx.text(u.position + Vector2(0, -52), "Deixa comigo!", Color("ffe27a"))
	marked = e
	mark_time = 30.0
	Sound.play("order")
	return ""

func back_home(u: Unit) -> void:
	u.clear_orders()
	u.post = u.home
	u.set_path(world.find_path(u.cell(), world.free_near(Vector2i(u.home))))

func revive(u: Unit) -> void:
	var v := world.villages.capital()
	u.alive = true
	u.visible = true
	u.hp = max_hp(u)
	u.grid_pos = Vector2(world.free_near(v.hall.cell + Vector2i(-1, 4))) + Vector2(0.5, 0.5)
	u.position = Iso.to_screen(u.grid_pos)
	u.home = u.grid_pos
	u.clear_orders()
	Events.message.emit("%s voltou à luta." % u.champ.name)

# ---------- habilidades (automáticas a partir do nível 3) ----------
func tick(delta: float) -> void:
	mark_time -= delta
	if marked and (not is_instance_valid(marked) or not marked.alive or mark_time <= 0.0):
		marked = null
	for u in all():
		u.skill_cd = maxf(0.0, u.skill_cd - delta)
		if u.alive and u.visible and u.champ.level >= SKILL_LEVEL and u.skill_cd <= 0.0:
			_cast(u)
	queue_redraw()

func _cast(u: Unit) -> void:
	var cls: String = u.champ["class"]
	var dmg := damage(u)
	if cls == "sacerdote":
		var hurt := world.units.in_radius(u.grid_pos, 5.0).filter(func(o): return o.hp < o.max_hp() * 0.6)
		if hurt.is_empty():
			return
		world.fx.ring(u.position, 110.0, Color("ffe27a"))
		for o in world.units.in_radius(u.grid_pos, 5.0):
			o.heal(30.0 + dmg * 3.0)
	else:
		var e := world.enemies.nearest(u.grid_pos, 2.2 if u.data.projectile == "" else u.data.attack_range)
		if e == null:
			return
		match cls:
			"guerreiro":
				_blast(u.grid_pos, 2.4, dmg * 2.0, "physical", Color("f0e6d0"))
			"guerreira":
				_blast(u.grid_pos, 2.2, dmg * 1.6, "physical", Color("ffb050"), 1.2)
			"arqueiro":
				for n in 10:
					var p := e.position + Vector2(randf_range(-45, 45), randf_range(-22, 22))
					world.combat.visual(p + Vector2(-40, -200), p, "arrow", 0.25 + n * 0.03)
				_blast(e.grid_pos, 2.3, dmg * 2.0, "physical", Color("b8f08a"))
			"mago":
				_blast(e.grid_pos, 2.6, dmg * 2.0, "magic", Color("9be8ff"), 0.0, 0.6)
			"assassino":
				world.enemies.hit(e, dmg * 3.5, "physical", true)
				world.fx.text(e.position + Vector2(0, -50), str(int(dmg * 3.5)) + "!", Color("ff6a6a"))
	u.strike = Unit.STRIKE
	u.skill_cd = HeroClass.CLASSES[cls].cooldown
	Sound.at({"mago": "magic", "sacerdote": "holy", "arqueiro": "arrow"}.get(cls, "sword"), u.position)

func _blast(at: Vector2, r: float, dmg: float, type: String, c: Color, stun := 0.0, slow := 0.0) -> void:
	world.fx.ring(Iso.to_screen(at), r * 34.0, c)
	for e in world.enemies.in_radius(at, r):
		if stun > 0.0 and not e.data.boss:
			e.stun_time = stun
		if slow > 0.0:
			e.slow_factor = slow
			e.slow_time = 3.0
		world.enemies.hit(e, dmg, type)

## Seta sobre o inimigo apontado.
func _draw() -> void:
	if marked == null or not is_instance_valid(marked) or not marked.alive:
		return
	var p := marked.position + Vector2(0, -float(Db.sprites[marked.data.id].h) - marked.height() - 10.0 + sin(mark_time * 6.0) * 2.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -8), p + Vector2(7, -8), p + Vector2(0, 2)]), Color("1d1622"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -7), p + Vector2(5, -7), p + Vector2(0, 0)]), Color("ff5a48"))

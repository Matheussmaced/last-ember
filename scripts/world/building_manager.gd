## Construção, melhoria, reparo e treinamento.
class_name BuildingManager
extends Node

const VILLAGE_GAP := 40.0
var world: World
var list: Array[Building] = []
var occupied: Dictionary = {}

func hall_level(v: Village) -> int:
	return v.hall.level if v else 1

func radius_of(v: Village) -> float:
	return 13.0 + (hall_level(v) - 1) * 1.2 + Game.stats.talents.total("build_radius")

func max_of(d: BuildingData, v: Village) -> int:
	return 3 + hall_level(v) * 2 if d.is_tower() else d.max_count

func count(id: String, v: Village = null, only_working := false) -> int:
	var n := 0
	for b in list:
		if b.data.id == id and (v == null or b.village == v) and (not only_working or b.working()):
			n += 1
	return n

## Decreto "Guildas de ofício" na capital: obras e melhorias mais baratas.
func _guilds() -> float:
	var cap := world.villages.capital() if world.villages else null
	return 0.8 if cap and cap.decrees.has("craft") else 1.0

func build_cost(d: BuildingData) -> Dictionary:
	if Versus.defending():
		return {} # 1v1: de graça, o limite é a cota do dia
	return _scaled(d.base_cost, (1.0 - Game.stats.talents.total("build_cost")) * _guilds())

func upgrade_cost(b: Building) -> Dictionary:
	if Versus.defending():
		return {}
	var c := _scaled(b.data.base_cost, (0.8 + 0.6 * b.level) * (1.0 - Game.stats.talents.total("build_cost")) * _guilds())
	if b.level >= 3 and not c.has("iron"):
		c["iron"] = 4 * (b.level - 2)
	return c

func repair_cost(b: Building) -> Dictionary:
	if Versus.defending():
		return {} # 1v1: reerguer uma ruína gasta um crédito do dia
	var missing := 1.0 if b.ruined else 1.0 - b.hp / b.max_hp()
	return _scaled(b.data.base_cost, missing * 0.4 * (1.0 + 0.3 * (b.level - 1)))

func _scaled(c: Dictionary, f: float) -> Dictionary:
	var out := {}
	for k in c:
		out[k] = maxi(1, int(ceil(c[k] * f)))
	return out

## Motivo de bloqueio na vila v, ou "".
func lock_reason(d: BuildingData, v: Village) -> String:
	if Versus.defending():
		return Versus.build_lock(d)
	if d.id == "town_hall":
		return ""
	if hall_level(v) < d.required_hall:
		return "Centro nível %d" % d.required_hall
	if d.required_talent != "" and Game.stats.talents.rank(d.required_talent) == 0:
		return "Talento: %s" % Db.talents[d.required_talent].display_name
	if count(d.id, v) >= max_of(d, v):
		return "Limite da vila: %d" % max_of(d, v)
	return ""

## Defesas vão em qualquer lugar explorado, para fechar o caminho dos monstros.
func anywhere(d: BuildingData) -> bool:
	return d.is_tower() or d.id in ["wall", "gate"]

func placement_error(d: BuildingData, c: Vector2i) -> String:
	var mid := Vector2(c) + Vector2.ONE * (d.size / 2.0)
	var v := world.villages.nearest(mid)
	if d.id == "town_hall":
		if v and v.center().distance_to(mid) < VILLAGE_GAP:
			return "Muito perto de %s" % v.name
	elif v == null or (v.center().distance_to(mid) > radius_of(v) and not anywhere(d)):
		return "Fora do território da vila"
	for y in d.size:
		for x in d.size:
			var p := c + Vector2i(x, y)
			if not MapGenerator.inside(p):
				return "Fora do mapa"
			if not world.exploration.is_revealed(p):
				return "Explore o local antes"
			if occupied.has(p):
				return "Espaço ocupado"
			if world.map.tile(p) in [MapGenerator.T.WATER, MapGenerator.T.BRIDGE]:
				return "Não dá para construir na água"
			if world.map.cliffs.has(p):
				return "Terreno muito íngreme"
			if world.nodes.has(p):
				return "Colete o recurso antes"
	return ""

func try_build(id: String, c: Vector2i) -> String:
	var d: BuildingData = Db.buildings[id]
	var err := placement_error(d, c)
	if err == "":
		err = lock_reason(d, world.villages.nearest(Vector2(c)))
	if err != "":
		return err
	if Versus.defending(): # 1v1: sem trabalhadores, a obra sai pronta
		Versus.used[Versus.quota_kind(d)] += 1
		add(d, c, 1, 1.0)
		Sound.play("done")
		return ""
	var cost := build_cost(d)
	if not Game.stock.pay(cost):
		return "Falta: " + Game.stock.missing_text(cost)
	var b := add(d, c, 1, 0.0)
	world.units.send_builders(b)
	return ""

func add(d: BuildingData, c: Vector2i, level: int, progress := 1.0) -> Building:
	var b := Building.new()
	b.setup(d, c, level, progress)
	world.entities.add_child(b)
	list.append(b)
	for p in b.cells():
		occupied[p] = b
		if d.id != "gate":
			world.set_solid(p, true)
	if d.id == "town_hall":
		world.villages.found(b)
	else:
		b.village = world.villages.nearest(b.center())
	world.units.push_out(b)
	if progress >= 1.0:
		completed(b, true)
	else:
		changed(b)
	return b

## Chamado quando a obra termina.
func completed(b: Building, silent := false) -> void:
	if not silent:
		Sound.play("done")
		Events.message.emit("%s concluída!" % b.data.display_name)
		Game.stats.gain_xp(8)
		Events.progress.emit("build", 1)
		world.fx.burst(b.position, Color("f0d890"), 20)
	world.villages.on_built(b, silent)
	changed(b)

func upgrade_error(b: Building) -> String:
	if b.ruined:
		return "Repare antes de melhorar"
	if b.progress < 1.0:
		return "Em construção"
	if b.upgrade_left > 0.0:
		return "Já está melhorando"
	if b.level >= b.data.max_level:
		return "Nível máximo"
	if Versus.defending():
		return Versus.upgrade_lock(b)
	if Game.demo and b.level >= (Game.DEMO_HALL if b.data.id == "town_hall" else Game.DEMO_LEVEL):
		return Game.DEMO_LOCKED
	if b.data.id != "town_hall" and b.level >= hall_level(b.village) + 1:
		return "Melhore o Centro da Vila"
	var cost := upgrade_cost(b)
	if not Game.stock.can_pay(cost):
		return "Falta: " + Game.stock.missing_text(cost)
	return ""

func try_upgrade(b: Building) -> String:
	var err := upgrade_error(b)
	if err != "":
		return err
	if Versus.defending(): # 1v1: sem custo, mas a melhoria leva tempo e conta na cota
		Versus.used.upgrade += 1
		b.upgrade_total = 15.0 + 7.0 * b.level
		b.upgrade_left = b.upgrade_total
		Sound.play("hammer")
		Events.message.emit("%s: melhoria para o nível %d começou (%d s)." % [b.data.display_name, b.level + 1, int(b.upgrade_total)])
		return ""
	Game.stock.pay(upgrade_cost(b))
	b.upgrade_total = upgrade_time(b)
	b.upgrade_left = b.upgrade_total
	Sound.play("hammer")
	Events.message.emit("%s: melhoria para o nível %d começou (%d s)." % [b.data.display_name, b.level + 1, int(b.upgrade_total)])
	return ""

## Quanto tempo uma melhoria leva: cresce com o nível; o Centro demora mais.
func upgrade_time(b: Building) -> float:
	var t := 20.0 + 12.0 * b.level
	if b.data.id == "town_hall":
		t *= 1.6
	return t / (1.15 if b.village and b.village.decrees.has("effort") else 1.0)

## Fim da barra de melhoria: o nível sobe de verdade.
func finish_upgrade(b: Building) -> void:
	b.upgrade_left = 0.0
	var before := facts(b)
	b.level += 1
	b.hp = b.max_hp()
	b.refresh()
	world.fx.burst(b.position, Color("ffe27a"), 24)
	Game.stats.gain_xp(8 + 4 * b.level)
	changed(b)
	Sound.play("upgrade")
	Events.upgraded.emit(b, improvements(b, before))

## Números que uma melhoria pode mudar, na ordem em que são mostrados.
func facts(b: Building) -> Dictionary:
	var d := b.data
	var out := {"Resistência": int(b.max_hp())}
	if d.is_tower():
		var s: Dictionary = world.combat.tower_stats(b)
		out["Dano"] = int(s.damage)
		out["Disparos por segundo"] = snappedf(1.0 / s.interval, 0.01)
		out["Alcance"] = snappedf(s.range, 0.1)
		if s.shots > 1:
			out["Alvos por vez"] = s.shots
		if s.splash > 0.0:
			out["Área do impacto"] = snappedf(s.splash, 0.1)
		if s.burn > 0.0:
			out["Queimadura por segundo"] = int(s.burn)
	if d.housing > 0:
		out["Vagas de moradia"] = d.housing + d.housing_per_level * (b.level - 1)
	if d.gather_bonus > 0.0:
		out["Bônus de coleta (%)"] = int(d.gather_bonus * b.level * 100)
	if d.id == "town_hall":
		out["Raio do território"] = snappedf(radius_of(b.village), 0.1)
		out["Limite de torres"] = 3 + b.level * 2
		out["Limite de heróis"] = mini(8, 1 + b.level)
	if d.id == "warehouse":
		out["Espaço no estoque"] = 200 + 120 * (b.level - 1)
	if d.id == "blacksmith":
		out["Bônus de dano (%)"] = 3 * b.level
	return out

## Linhas "antes → depois" e o poder novo liberado, se houver.
func improvements(b: Building, before: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	var now := facts(b)
	for k in now:
		if str(now[k]) != str(before.get(k, 0)):
			lines.append("%s: %s → %s" % [k, before.get(k, 0), now[k]])
	if b.data.perks.has(b.level):
		lines.append("NOVO: %s" % b.data.perks[b.level])
	if b.tier() != clampi((b.level - 2) / 3, 0, 2):
		lines.append("NOVO visual")
	return lines

func try_repair(b: Building) -> String:
	if b.progress < 1.0:
		return "Em construção"
	if Versus.defending():
		var why := Versus.repair_lock(b)
		if why != "":
			return why
		Versus.used[Versus.quota_kind(b.data)] += 1
		rebuild(b, 1.0)
		return ""
	if not b.ruined and b.hp >= b.max_hp() - 0.5:
		return "Já está intacta"
	var cost := repair_cost(b)
	if not Game.stock.pay(cost):
		return "Falta: " + Game.stock.missing_text(cost)
	rebuild(b, 1.0)
	return ""

func rebuild(b: Building, fraction: float) -> void:
	b.restore()
	b.hp = b.max_hp() * fraction
	for p in b.cells():
		if b.data.id != "gate":
			world.set_solid(p, true)
	world.units.push_out(b)
	changed(b)

func demolish(b: Building) -> String:
	if b.data.id == "town_hall":
		return "O Centro não pode ser demolido"
	if not b.ruined:
		var refund := _scaled(b.data.base_cost, 0.5 * b.hp / b.max_hp() if b.progress >= 1.0 else 1.0)
		for k in refund:
			Game.stock.add(k, refund[k])
	_refund_queue(b)
	remove(b)
	return ""

## Quem ainda estava a caminho não vem mais: devolve o que foi pago.
func _refund_queue(b: Building) -> void:
	for id in b.queue:
		var paid: Dictionary
		if id == "villager":
			paid = {"food": VillageManager.FOOD_PER_VILLAGER}
		elif id.begins_with("hero:"):
			paid = world.champions.cost()
		elif Db.units.has(id):
			paid = Db.units[id].cost
		for k in paid:
			Game.stock.add(k, paid[k])
	if not b.queue.is_empty():
		Events.message.emit("Chamados cancelados: o custo foi devolvido.")
	b.queue.clear()

func remove(b: Building) -> void:
	list.erase(b)
	for p in b.cells():
		occupied.erase(p)
		world.set_solid(p, false)
	world.units.forget(b)
	b.queue_free()
	changed(b)

func on_destroyed(b: Building) -> void:
	for p in b.cells():
		world.set_solid(p, false)
	world.units.forget(b)
	changed(b)

func changed(b: Building) -> void:
	world.villages.recount()
	if b.village:
		b.village.flow_dirty = true
	var cap := 500.0
	for x in list:
		if x.working():
			if x.data.id == "warehouse":
				cap += 200.0 + 120.0 * (x.level - 1)
			elif x.data.id == "town_hall":
				cap += 150.0 * (x.level - 1)
	Game.stock.capacity = int(cap * (1.0 + Game.stats.talents.total("storage")))
	Events.buildings_changed.emit()

func damage_bonus() -> float:
	var f := 0.0
	for b in list:
		if b.data.id == "blacksmith" and b.working():
			f = maxf(f, 0.03 * b.level)
	return f

func temple_power(v: Village) -> float:
	for b in list:
		if b.data.id == "temple" and b.village == v and b.working():
			return 1.0 + 0.5 * b.level
	return 0.0

## Vagas que esta construção oferece agora.
func housing_of(b: Building) -> int:
	return mini(b.data.housing + b.data.housing_per_level * (b.level - 1), b.data.housing_cap) if b.data.housing > 0 else 0

const CALL_TIME := 24.0
const HERO_TIME := 35.0

## Segundos até chegar quem está na frente da fila.
func queue_time(b: Building, id: String) -> float:
	if id == "villager":
		return CALL_TIME / world.life.growth_bonus(b.village) * (0.6 if b.village.decrees.has("doors") else 1.0)
	if id.begins_with("hero:"):
		return HERO_TIME
	return Db.units[id].train_time

static func queue_name(id: String) -> String:
	if id == "villager":
		return "Morador"
	if id.begins_with("hero:"):
		return HeroClass.CLASSES[id.substr(5)].name
	return Db.units[id].display_name

## Motivo para não chamar um morador nesta casa, ou "".
func call_error(b: Building) -> String:
	if housing_of(b) <= 0:
		return "Aqui não mora ninguém"
	if not b.working():
		return "Termine a obra primeiro"
	if b.queue.size() >= 2:
		return "Já há moradores a caminho"
	if world.villages.population(b.village) + world.villages.queued(b.village) >= b.village.housing:
		return "Sem vaga: melhore ou construa casas"
	if world.villages.population() >= World.MAX_POPULATION:
		return "Reino cheio"
	var price := {"food": VillageManager.FOOD_PER_VILLAGER}
	if not Game.stock.can_pay(price):
		return "Falta: " + Game.stock.missing_text(price)
	return ""

func try_call(b: Building) -> String:
	var err := call_error(b)
	if err != "":
		return err
	Game.stock.pay({"food": VillageManager.FOOD_PER_VILLAGER})
	b.queue.append("villager")
	if b.queue.size() == 1:
		b.train_left = queue_time(b, "villager")
	Sound.play("ready")
	return ""

## Quem foi chamado chega andando de fora da vila até a porta.
func _arrive(b: Building, id: String) -> void:
	var door := world.free_near(Vector2i(b.cell + Vector2i(b.data.size / 2, b.data.size)))
	var from := far_point(b.village, door)
	var u: Unit
	if id.begins_with("hero:"):
		var champ := Champions.fresh(id.substr(5))
		u = world.champions.create(champ, from, b.village)
		Events.message.emit("%s, %s, chegou à vila." % [champ.name, u.data.display_name.to_lower()])
	else:
		u = world.units.spawn(id, from, b.village)
		Events.message.emit("Um morador chegou à vila." if id == "villager" else "%s chegou para lutar!" % Db.units[id].display_name)
	world.units.order_move([u], Vector2(door))
	if id == "villager":
		u.job = Unit.Job.MOVE
	Sound.play("ready")
	Events.population_changed.emit()

## Ponto alcançável fora da vila, de onde os recém-chegados vêm andando.
func far_point(v: Village, door: Vector2i) -> Vector2i:
	var c0 := Vector2i(v.center())
	var a0 := randf() * TAU
	for r in [22.0, 18.0, 14.0, 10.0]:
		for k in 8:
			var c := world.free_near(c0 + Vector2i(Vector2.from_angle(a0 + k * TAU / 8.0) * r))
			if MapGenerator.inside(c) and not world.is_solid(c):
				world.find_path(c, door)
				if world.path_ok:
					return c
	return door

func train_error(b: Building, id: String) -> String:
	var u: UnitData = Db.units[id]
	if b.level < u.required_level:
		return "Quartel nível %d" % u.required_level
	if b.queue.size() >= 5:
		return "Fila cheia"
	if world.villages.population(b.village) + world.villages.queued(b.village) >= b.village.housing:
		return "Construa mais casas"
	if not Game.stock.can_pay(u.cost):
		return "Falta: " + Game.stock.missing_text(u.cost)
	return ""

func try_train(b: Building, id: String) -> String:
	var err := train_error(b, id)
	if err != "":
		return err
	Game.stock.pay(Db.units[id].cost)
	b.queue.append(id)
	if b.queue.size() == 1:
		b.train_left = queue_time(b, id)
	return ""

func tick(delta: float) -> void:
	for b in list:
		if b.upgrade_left > 0.0 and not b.ruined:
			b.upgrade_left -= delta
			if b.upgrade_left <= 0.0:
				finish_upgrade(b)
		if not b.queue.is_empty() and b.working():
			# ninguém viaja à noite: o chamado espera o dia
			if world.is_night:
				continue
			b.train_left -= delta
			if b.train_left <= 0.0:
				var id: String = b.queue.pop_front()
				_arrive(b, id)
				if not b.queue.is_empty():
					b.train_left = queue_time(b, b.queue[0])

## Manutenção ao anoitecer; torres sem comida disparam mais devagar.
func pay_upkeep() -> int:
	var unsupplied := 0
	for b in list:
		b.supplied = true
		if b.data.upkeep_food > 0 and b.working():
			b.supplied = Game.stock.pay({"food": b.data.upkeep_food})
			if not b.supplied:
				unsupplied += 1
	return unsupplied

## Robô que joga o Guardião da Brasa sem tela, para conferir o equilíbrio de cada mapa e dificuldade.
## Uso: godot --headless --path . res://tests/guardiao_sim.tscn -- [bom|fraco] [mapa] [infinito]
extends Node

var dps_cache := {}

func _ready() -> void:
	GuardiaoData.path = "user://guardiao_sim.json"
	var args := OS.get_cmdline_user_args()
	var skills: Array = Array(args[0].split(",")) if args.size() > 0 and args[0] != "todos" else ["fraco", "medio", "bom"]
	var maps: Array = [args[1]] if args.size() > 1 and args[1] != "todos" else ["vale", "passo", "dunas"]
	var inf := args.size() > 2 and args[2] == "infinito"
	for skill in skills:
		for m in maps:
			var line := "%-6s %-6s" % [skill, m]
			for d in (([1]) if inf else [0, 1, 2]):
				var r := await play(m, d, skill, inf)
				line += "  %s: %s onda %2d vidas %2d/%2d ouro %4d" % [GuardiaoData.DIFFS[d].name, "VENCE" if r.won else "perde", r.wave, r.lives, r.max, r.gold]
			print(line)
	get_tree().quit()

func play(map_id: String, d: int, skill: String, inf: bool) -> Dictionary:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	var g := Guardiao.new()
	g.setup(map_id, d, inf)
	add_child(g)
	var cover := _coverage(g)
	var think := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var limit := 60 if inf else 999
	while g.result.is_empty() and g.wave <= limit:
		think -= 0.05
		if think <= 0.0:
			think = 0.5
			_act(g, skill, cover, rng)
			if g.queue.is_empty() and g.foes.is_empty() and g.can_call():
				g.call_wave()
				if OS.has_environment("SIMLOG"): print("  onda ", g.wave, " t=", int(g.clock), " ouro=", g.gold, " vidas=", g.lives, " torres=", g.towers.size(), " ms=", Time.get_ticks_msec())
		g.step(0.05)
	if OS.has_environment("SIMLOG"):
		var lv := {}
		for c in g.towers: lv[g.towers[c].id + str(g.towers[c].level)] = lv.get(g.towers[c].id + str(g.towers[c].level), 0) + 1
		var free := 0
		for id in cover: free = maxi(free, cover[id].keys().filter(func(c): return g.can_build(c) and cover[id][c] > 0).size())
		print("  torres ", lv, " livres com alcance ", free)
	var out := {"won": g.result.get("won", false), "wave": g.waves_done(), "lives": g.lives, "max": g.lives_max, "gold": g.gold}
	g.queue_free()
	await get_tree().process_frame
	return out

## Quantas células da rota cada célula livre alcança, por alcance de torre.
func _coverage(g: Guardiao) -> Dictionary:
	var out := {}
	var path: Array = []
	for r in g.routes:
		var total: float = g.route_len[g.routes.find(r)]
		var d := 0.0
		while d < total:
			var p := g._along(r, d)
			if g._inside(Vector2i(p)):
				path.append(p)
			d += 1.0
	# linha de voo: os voadores vão direto da entrada à Brasa
	var air: Array = []
	for r in g.routes:
		for k in 12:
			air.append(r[0].lerp(g.core, k / 11.0))
	for id in GuardiaoData.TOWER_ORDER:
		var rr: float = GuardiaoData.tower_stats(id, 1).range
		var m := {}
		for y in GuardiaoData.N:
			for x in GuardiaoData.N:
				var c := Vector2i(x + Guardiao.PAD, y + Guardiao.PAD)
				if not g.can_build(c):
					continue
				var mid := g.center(c)
				var n := 0
				for p in path:
					if mid.distance_to(p) <= rr:
						n += 1
				if id != "cannon_tower":
					for p in air:
						if mid.distance_to(p) <= rr:
							n += 1
				m[c] = n
		out[id] = m
	return out

var armor := 0.0 ## armadura média das próximas ondas (o robô olha o que vem)
var flyers := 0.0 ## fração de voadores

func _value(id: String, level: int) -> float:
	var s := GuardiaoData.tower_stats(id, level)
	var hit: float = s.damage
	if s.type != "magic" and not s.pierce:
		hit = maxf(hit * 0.25, hit - armor)
	var v: float = hit * s.shots / s.interval
	if s.ground:
		v *= 1.0 - flyers
	v *= 1.0 + s.splash * 1.4
	v += s.burn * (1.0 + s.splash) * 0.8
	if s.slow > 0.0:
		v += 18.0 * s.slow * level
	if s.chain > 0:
		v *= 1.8
	return v

func _act(g: Guardiao, skill: String, cover: Dictionary, rng: RandomNumberGenerator) -> void:
	if skill != "fraco":
		var total := 0.0
		var arm := 0.0
		var fly := 0.0
		for w in [g.wave, g.wave + 1, g.wave + 2]:
			for grp in GuardiaoData.wave_plan(g.map_id, maxi(1, w), g.endless):
				var d: EnemyData = Db.enemies[grp.id]
				var hp: float = d.hp * float(grp.n)
				total += hp
				arm += (d.armor + (12.0 if String(grp.get("trait", "")) == "blindado" else 0.0)) * hp
				if d.flying: fly += hp
		armor = arm / maxf(1.0, total)
		flyers = fly / maxf(1.0, total)
	for guard in 6:
		var best := {}
		var best_v := 0.0
		var cheap := {}
		var cheap_v := 0.0
		var kinds: Array = ["archer_tower"] if skill == "fraco" else GuardiaoData.TOWER_ORDER
		for id in kinds:
			var cost := GuardiaoData.build_cost(id)
			var count := g.towers.values().filter(func(t): return t.id == id).size()
			if skill != "fraco" and id == "frost_tower" and count >= 2 + g.towers.size() / 5:
				continue
			var cell := Vector2i(-1, -1)
			var cv := 0
			if skill == "fraco":
				var free: Array = cover[id].keys().filter(func(c): return g.can_build(c) and cover[id][c] > 0)
				if not free.is_empty():
					cell = free[rng.randi() % free.size()]
					cv = cover[id][cell]
			else:
				for c in cover[id]:
					if g.can_build(c) and cover[id][c] > cv:
						cv = cover[id][c]
						cell = c
			if cell.x < 0:
				continue
			var v: float = _value(id, 1) * cv / cost * (1.0 / (1.0 + 0.12 * count))
			if cost <= g.gold and v > cheap_v:
				cheap_v = v
				cheap = {"do": "build", "id": id, "c": cell, "cost": cost}
			if v > best_v:
				best_v = v
				best = {"do": "build", "id": id, "c": cell, "cost": cost}
		var up_k := 0.25 if skill == "fraco" else (0.8 if skill == "medio" else 1.0)
		for c in g.towers:
			var t: Dictionary = g.towers[c]
			if t.level >= GuardiaoData.LEVELS:
				continue
			var cost := GuardiaoData.upgrade_cost(t.id, t.level)
			var v: float = (_value(t.id, t.level + 1) - _value(t.id, t.level)) * cover[t.id].get(c, 1) / cost * up_k
			if cost <= g.gold and v > cheap_v:
				cheap_v = v
				cheap = {"do": "up", "c": c, "cost": cost}
			if v > best_v:
				best_v = v
				best = {"do": "up", "c": c, "cost": cost}
		# sob ataque não fica guardando ouro para a torre cara
		if not best.is_empty() and g.gold < best.cost and skill != "fraco" and not cheap.is_empty() and (not g.foes.is_empty() or cheap_v > best_v * 0.6):
			best = cheap
		if best.is_empty() or g.gold < best.cost:
			return
		if skill == "medio" and rng.randf() < 0.3:
			return # hesita: guarda ouro de vez em quando
		if best.do == "build":
			g.build(best.c, best.id)
		else:
			g.upgrade(best.c)

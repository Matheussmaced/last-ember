## Equilíbrio das torres do Guardião: cada torre joga a campanha "sozinha" (as de controle e o Estandarte
## jogam junto com Arqueiros, que dão o dano), com o mesmo robô guloso. Mostra até onde cada uma chega e
## quanto dano faz por moeda gasta. Serve para ver se alguma torre domina ou ficou inútil.
## Uso: godot --headless --path . res://tests/guardiao_towers_sim.tscn -- [mapa|todos] [torre,torre|todas] [a|b] [dificuldade]
extends Node

const HELPER := {"frost_tower": "archer_tower", "wind_tower": "archer_tower", "banner_tower": "archer_tower"}

func _ready() -> void:
	GuardiaoData.path = "user://guardiao_towers_sim.json"
	var args := OS.get_cmdline_user_args()
	var maps: Array = ["vale", "passo", "dunas"] if args.size() < 1 or args[0] == "todos" else Array(args[0].split(","))
	var ids: Array = GuardiaoData.TOWER_ORDER if args.size() < 2 or args[1] == "todas" else Array(args[1].split(","))
	var branch: String = args[2] if args.size() > 2 else "a"
	var d := int(args[3]) if args.size() > 3 else 1
	for id in ids:
		var line := "%-15s %s" % [id, branch]
		for m in maps:
			var r := await play(m, d, id, branch)
			line += "  %s: %s onda %2d vidas %2d dano/ouro %5.2f" % [m, "VENCE" if r.won else "perde", r.wave, r.lives, r.eff]
		print(line)
	get_tree().quit()

func play(map_id: String, d: int, id: String, branch: String) -> Dictionary:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	var g := Guardiao.new()
	g.setup(map_id, d, false)
	add_child(g)
	var kinds: Array = [id] if not HELPER.has(id) else [HELPER[id], id]
	var cover := _coverage(g, kinds)
	var think := 0.0
	var turn := 0
	while g.result.is_empty():
		think -= 0.05
		if think <= 0.0:
			think = 0.5
			turn = _act(g, kinds, cover, branch, turn)
			if g.queue.is_empty() and g.foes.is_empty() and g.can_call():
				g.call_wave()
				if OS.has_environment("SIMLOG"):
					print("  onda %d ouro %d vidas %d torres %s" % [g.wave, g.gold, g.lives, str(g.towers.values().map(func(t): return "%s%d" % [t.id.left(4), t.level]))])
		g.step(0.05)
	var dmg := 0.0
	var spent := 0.0
	for c in g.towers:
		if g.towers[c].id == id:
			dmg += g.towers[c].dmg
			spent += g.towers[c].spent
	var out := {"won": g.result.get("won", false), "wave": g.waves_done(), "lives": g.lives, "eff": dmg / maxf(1.0, spent)}
	g.queue_free()
	await get_tree().process_frame
	return out

## Casas da estrada (e da linha dos voadores) ao alcance de cada casa livre.
func _coverage(g: Guardiao, kinds: Array) -> Dictionary:
	var path: Array = []
	for i in g.routes.size():
		var d := 0.0
		while d < g.route_len[i]:
			var p := g._along(g.routes[i], d)
			if g._inside(Vector2i(p)):
				path.append(p)
			d += 1.0
	var out := {}
	for id in kinds:
		var rr: float = GuardiaoData.tower_stats(id, 1).range
		var m := {}
		for y in GuardiaoData.N:
			for x in GuardiaoData.N:
				var c := Vector2i(x + Guardiao.PAD, y + Guardiao.PAD)
				if not g.can_build(c):
					continue
				var n := 0
				for p in path:
					if g.center(c).distance_to(p) <= rr:
						n += 1
				m[c] = n
		out[id] = m
	return out

## Guloso: alterna as torres da lista; constrói na casa de maior alcance (o Estandarte, onde fortalece mais
## torres) ou melhora a torre de menor nível quando há poucas casas boas sobrando.
func _act(g: Guardiao, kinds: Array, cover: Dictionary, branch: String, turn: int) -> int:
	for k in 4:
		# com ajudante: uma torre de apoio para cada 2 Arqueiros (o Estandarte, uma para cada 3)
		var id: String = kinds[0]
		if kinds.size() > 1:
			var mains := g.towers.values().filter(func(t): return t.id == kinds[0]).size()
			var sups := g.towers.values().filter(func(t): return t.id == kinds[1]).size()
			# o Estandarte só entra com 4 Arqueiros por perto (é um multiplicador, não dá dano sozinho)
			if mains >= (4 if kinds[1] == "banner_tower" else 2) * (sups + 1):
				id = kinds[1]
		var low := {}
		for c in g.towers:
			var t: Dictionary = g.towers[c]
			# melhora primeiro a torre mais alta (chega ao nível 4 e ao caminho escolhido)
			if t.level < GuardiaoData.LEVELS and (low.is_empty() or t.level > g.towers[low.c].level):
				low = {"c": c}
		var cell := Vector2i(-1, -1)
		var best := 0
		for c in cover[id]:
			if g.can_build(c):
				var n := GuardiaoTowers.sim_cover(g, id, c, cover[id][c])
				if id != "banner_tower" and kinds.has("banner_tower") and not GuardiaoTowers.aura(g, c).is_empty():
					n = int(n * 1.3) # junta as torres em volta do Estandarte, como um jogador faria
				if n > best:
					best = n
					cell = c
		var count := g.towers.size()
		var want_up := not low.is_empty() and (cell.x < 0 or count >= 4 + g.wave / 2)
		if want_up:
			var t: Dictionary = g.towers[low.c]
			if g.gold < GuardiaoData.upgrade_cost(t.id, t.level):
				return turn
			g.upgrade(low.c, branch)
		elif cell.x >= 0:
			if g.gold < GuardiaoData.build_cost(id):
				return turn
			g.build(cell, id)
		# sem casa útil (o Estandarte antes de haver torres): passa a vez para a outra torre
		turn += 1
	return turn

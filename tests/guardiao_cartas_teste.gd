## Teste das cartas e poderes do Guardião sem tela: joga cada carta e cada poder numa partida de verdade
## e confere o efeito principal. Também confere baralho, limites e o salvamento antigo.
## godot --headless --path . res://tests/guardiao_cartas_teste.tscn
extends Node

var fails := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FALHOU: ", what)

func _ready() -> void:
	GuardiaoData.path = "user://guardiao_teste_cartas.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	# salvamento antigo (sem baralho) abre com o padrão
	var f := FileAccess.open(GuardiaoData.path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"brasas": 40, "talents": {}, "stars": {"vale_0": 3}, "best": {}}))
	f = null
	GuardiaoData.load_progress()
	check(GuardiaoCards.deck() == GuardiaoCards.DEFAULT_DECK, "baralho padrão no salvamento antigo")
	check(GuardiaoCards.loadout() == ["fogo", "inverno"], "poderes padrão")
	check(not GuardiaoCards.unlocked("pergaminho") and GuardiaoCards.unlocked("meteoro"), "desbloqueio por estrelas (3)")
	check(GuardiaoCards.toggle_block("pergaminho").begins_with("Trancada"), "carta trancada não entra")
	check(GuardiaoCards.toggle_block("saque") != "", "baralho cheio barra a nona carta")
	check(GuardiaoCards.toggle("raizes") and not GuardiaoCards.in_deck("raizes"), "tirar carta")
	check(GuardiaoCards.toggle("saque") and GuardiaoCards.in_deck("saque"), "pôr carta")
	check(GuardiaoCards.buy_power_level("fogo") and GuardiaoCards.power_level("fogo") == 2 and int(GuardiaoData.progress.brasas) == 34, "evoluir poder com brasas")
	GuardiaoData.load_progress()
	check(GuardiaoCards.in_deck("saque") and GuardiaoCards.power_level("fogo") == 2, "baralho e nível salvos")
	GuardiaoData.progress.stars = {"vale_0": 3, "vale_1": 3, "vale_2": 3, "passo_0": 3, "passo_1": 3, "dunas_0": 3}
	check(GuardiaoCards.slots() == 3 and GuardiaoCards.unlocked("tempestade"), "18 estrelas abrem tudo")
	var d := GuardiaoCards.deck()
	for id in ["meteoro", "portal", "guardioes"]:
		if not d.has(id) and d.size() >= GuardiaoCards.DECK_MAX: GuardiaoCards.toggle(d[0]); d = GuardiaoCards.deck()
		GuardiaoCards.toggle(id)
		d = GuardiaoCards.deck()
	if d.size() >= GuardiaoCards.DECK_MAX: GuardiaoCards.toggle(d[0])
	check(GuardiaoCards.toggle_block("eco").contains("épicas"), "limite de épicas")
	# partida: todas as cartas e poderes
	GuardiaoCards.force = {"deck": GuardiaoCards.ORDER, "powers": ["fogo", "inverno", "raio"], "lv": {}}
	var g := Guardiao.new()
	g.setup("vale", 1, false)
	add_child(g)
	check(g.hand.size() == 3, "mão inicial 3")
	var spots := 0
	for y in GuardiaoData.N:
		for x in GuardiaoData.N:
			var c := Vector2i(x + Guardiao.PAD, y + Guardiao.PAD)
			if spots < 6 and g.can_build(c) and g.road_dist(g.center(c)) < 2.8:
				g.gold = 9999
				if g.build(c, "archer_tower"): spots += 1
	for w in 3:
		g.call_wave()
		while not g.queue.is_empty(): g.step(0.05)
	for i in 20: g.step(0.05)
	var alive := func(): return g.foes.filter(func(x): return g.live(x))
	check(not alive.call().is_empty(), "há monstros vivos para o teste")
	var spot: Vector2 = alive.call()[0].e.grid_pos
	var road := g._along(g.routes[0], 30.0)
	for id in GuardiaoCards.ORDER:
		if alive.call().is_empty():
			g.call_wave()
			while not g.queue.is_empty(): g.step(0.05)
		if not alive.call().is_empty():
			spot = alive.call()[0].e.grid_pos
		g.crystals = 6
		g.hand = [id]
		var at := Vector2.INF
		match GuardiaoCards.needs_aim(id):
			"area": at = spot
			"road": at = road
			"tower": at = g.center(g.towers.keys()[0])
		var gold := g.gold
		var lives := g.lives
		var hp := 0.0
		for x in alive.call(): hp += x.e.hp
		if id == "eco":
			g.magic.last = "flechas"
		if GuardiaoCards.needs_aim(id) != "":
			check(not g.play_card(0) and g.magic.aim.get("id", "") == id, "%s entra na mira" % id)
		var ok := g.play_card(0, at)
		check(ok, "%s jogada" % id)
		for i in 30: g.step(0.05)
		var hp2 := 0.0
		for x in alive.call(): hp2 += x.e.hp
		match id:
			"saque": check(g.gold >= gold + 50 and g.lives == lives - 1, "saque dá ouro e tira 1 vida")
			"muralha": check(g.magic.walls.size() == 1 and not g.magic.walls[0].ds.is_empty(), "muralha na estrada")
			"guardioes": check(g.magic.guards.size() == 3, "três guardiões")
			"pergaminho": check(g.hand.size() == 2, "pergaminho compra 2")
			"escudo": check(g.magic.leak(5) == 2 and g.magic.leak(1) == 0, "escudo corta vidas")
			"forja": check(g.magic.forge() == 1, "forja sobe um nível")
			"meteoro", "flechas", "tempestade", "pacto", "eco": check(hp2 < hp or hp == 0.0, "%s causa dano" % id)
			"sobrecarga": check(not g.magic.overcharge.is_empty(), "sobrecarga marca a torre")
	# poderes
	for i in g.magic.powers.size():
		if alive.call().is_empty():
			g.call_wave()
			while not g.queue.is_empty(): g.step(0.05)
		var target: Vector2 = alive.call()[0].e.grid_pos if not alive.call().is_empty() else spot
		var pid: String = g.magic.powers[i].id
		check(g.magic.cast_power(i, target), "poder %s usado" % pid)
		check(g.magic.powers[i].cd > 0.0 and not g.magic.cast_power(i, target), "poder %s em recarga" % pid)
	# a recarga não corre entre ondas
	g.queue.clear()
	for x in g.foes.duplicate(): g._release(x)
	var cd0: float = g.magic.powers[0].cd
	for i in 40: g.step(0.05)
	check(is_equal_approx(g.magic.powers[0].cd, cd0), "recarga parada entre ondas")
	GuardiaoCards.force = {}
	g.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GuardiaoData.path))
	print("TESTE CARTAS: ", "OK" if fails == 0 else "%d falhas" % fails)
	get_tree().quit()

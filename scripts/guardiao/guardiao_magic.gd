## Cartas novas e poderes em jogo no Guardião da Brasa: baralho da partida, mira no mapa, zonas (raízes,
## brasas, portal, gelo), meteoros, muralhas, guardiões, marcas, raios e os efeitos de tempo nas torres.
## Vive como filho do Guardiao. A regra roda em tick() (chamado pelo step do Guardiao), então o robô de
## equilíbrio joga sem tela; os desenhos só acontecem quando há tela.
class_name GuardiaoMagic
extends Node2D

var g: Guardiao
var deck: Array = [] ## baralho desta partida
var pile: Array = [] ## monte de compra (embaralhado; quando acaba, volta o baralho menos a mão)
var last := "" ## última carta jogada (para o Eco)
var last_at := Vector2.INF
var aim := {} ## mira em andamento: {kind: "card"|"power", id, i}
var zones: Array = [] ## {kind, at, r, t, dur, hit}
var meteors: Array = [] ## {at, r, t, dur, dmg, stun, small}
var walls: Array = [] ## {at, ds, hp, hp_max, t, nodes}
var guards: Array = [] ## {at, ds, hp, hp_max, t, dmg, reach, cd, n, id, node}
var timers := {} ## efeito -> segundos (escudo, forja, pacto, tempestade, martelo)
var overcharge := {} ## célula da torre -> segundos de Sobrecarga
var pact := 0.0 ## bônus de dano do Pacto enquanto dura
var martelo := 1.5
var storm_cd := 0.0
var bolts: Array = [] ## raios para desenhar {to, l, big}
var scorch: Array = [] ## marcas de queimado no chão {at, r, l}
var powers: Array = [] ## {id, lv, cd}
var serial := 0
var top: Node2D ## camada de cima: meteoros, raios, barras de vida
var t := 0.0

func setup(guard: Guardiao) -> void:
	g = guard
	name = "Magia"
	z_index = -4 # zonas no chão: acima da estrada, abaixo de torres e monstros
	top = Node2D.new()
	top.z_index = 40
	top.z_as_relative = false
	top.draw.connect(_draw_top)
	add_child(top)
	deck = GuardiaoCards.deck()
	for id in GuardiaoCards.loadout():
		powers.append({"id": id, "lv": GuardiaoCards.power_level(id), "cd": 0.0})

func _process(_d: float) -> void:
	# com o jogo pausado o tick não roda: a mira e as zonas continuam acompanhando o mouse
	if g and g.visual and (not aim.is_empty() or g.paused):
		queue_redraw()
		top.queue_redraw()

func wave_n() -> int:
	return maxi(1, g.wave)

# ---------- baralho ----------
func next_card() -> String:
	if pile.is_empty():
		pile = deck.filter(func(x): return not g.hand.has(x))
		if pile.is_empty():
			pile = deck.duplicate()
		for i in range(pile.size() - 1, 0, -1): # embaralha com o sorteio da partida (repetível)
			var j := g.card_rng.randi() % (i + 1)
			var tmp = pile[i]
			pile[i] = pile[j]
			pile[j] = tmp
	return pile.pop_back() if not pile.is_empty() else "flechas"

## Regras extras de cada carta além dos cristais.
func playable(id: String) -> bool:
	match id:
		"eco": return last != "" and last != "pacto"
		"saque": return g.lives > 1
		"sobrecarga": return g.towers.values().any(func(x): return x.id != "market")
	return true

## Carta com mira e sem alvo ainda: entra no modo de mira em vez de jogar.
func aim_first(i: int, at: Vector2) -> bool:
	var id: String = g.hand[i]
	if at != Vector2.INF or GuardiaoCards.needs_aim(id) == "":
		return false
	_start_aim({"kind": "card", "id": id, "i": i})
	return true

func _start_aim(a: Dictionary) -> void:
	aim = a
	g.build_id = ""
	g.selected = Vector2i(-1, -1)
	if g.visual:
		Sound.play("click")
	g.changed.emit()

func cancel_aim() -> void:
	if not aim.is_empty():
		aim = {}
		g.changed.emit()

## Efeito das cartas novas. Para as antigas só anota a última jogada e devolve false (o Guardiao resolve).
func play(id: String, at: Vector2, spent: int) -> bool:
	aim = {}
	if id != "eco":
		last = id
		last_at = at
	if not GuardiaoCards.NEW.has(id):
		return false
	var w := wave_n()
	var sp := Iso.to_screen(at) if at != Vector2.INF else Vector2.ZERO
	match id:
		"raizes":
			zones.append({"kind": "raizes", "at": at, "r": 2.5, "t": 4.0, "dur": 4.0, "hit": {}})
			_sfx("magic", sp, Color("6fd05a"))
		"sobrecarga":
			var c := _tower_near(at)
			if c.x >= 0:
				overcharge[c] = 10.0
				g.towers[c].cd = 0.0
				if g.visual and g.towers[c].node:
					g.fx.ring(g.towers[c].node.position + Vector2(0, -30), 26.0, Color("ffe060"))
					g.fx.text(g.towers[c].node.position + Vector2(0, -70), "Sobrecarga!", Color("ffe060"), 12)
			_sfx("upgrade")
		"saque":
			var gold := 50 + 8 * w
			g.gold += gold
			g.lives = maxi(1, g.lives - 1)
			if g.visual:
				g.fx.text(g.crystal.position + Vector2(0, -90), "+%d de ouro · -1 vida" % gold, Color("ffd860"), 12)
				g.fx.burst(g.crystal.position + Vector2(0, -40), Color("ffd040"), 14)
			_sfx("coin")
		"chuva_brasas":
			zones.append({"kind": "brasas", "at": at, "r": 2.8, "t": 5.0, "dur": 5.0, "hit": {}})
			_sfx("fire", sp, Color("ff9040"))
		"marca":
			for f in g.foes:
				if g.live(f) and f.e.grid_pos.distance_to(at) <= 2.5:
					f.mark = g.clock + 8.0
			zones.append({"kind": "marca", "at": at, "r": 2.5, "t": 0.7, "dur": 0.7, "hit": {}})
			_sfx("arrow", sp, Color("ff5050"))
		"meteoro":
			meteors.append({"at": at, "r": 2.2, "t": 0.8, "dur": 0.8, "dmg": 70.0 + 16.0 * w, "stun": 1.0, "small": false})
			_sfx("fire")
		"muralha":
			_add_wall(at, 150.0 + 30.0 * w, 12.0)
			_sfx("hammer", sp, Color("c8b090"))
		"pergaminho":
			for k in 2:
				g._draw_card()
			_sfx("click")
		"portal":
			zones.append({"kind": "portal", "at": at, "r": 1.6, "t": 6.0, "dur": 6.0, "hit": {}})
			_sfx("magic", sp, Color("b070ff"))
		"guardioes":
			_add_guards(at, ["guerreiro", "guerreira", "arqueiro"], 60.0 + 12.0 * w, 10.0 + 3.0 * w, 15.0)
			_sfx("bell")
		"eco":
			var rep := last
			var back := GuardiaoCards.cost(g, rep)
			g.crystals += back
			g.hand.insert(0, rep)
			if g.play_card(0, last_at):
				if g.visual:
					g.fx.text(g.crystal.position + Vector2(0, -110), "Eco: " + String(GuardiaoCards.card(rep).name), Color("c8a0ff"), 12)
			else:
				# a carta repetida não pôde valer agora (ex.: nenhuma torre): o Eco se perde, nada mais
				if not g.hand.is_empty() and g.hand[0] == rep:
					g.hand.remove_at(0)
				g.crystals -= back
				aim = {}
		"escudo":
			timers.escudo = 10.0
			_sfx("holy", g.crystal.position if g.visual else Vector2.ZERO, Color("ffe08a"))
		"forja":
			timers.forja = 10.0
			_sfx("upgrade")
		"pacto":
			pact = 0.08 * spent
			timers.pacto = 10.0
			var dmg := (15.0 + 5.0 * w) * spent
			for f in g.foes.duplicate():
				if g.live(f):
					if g.visual:
						g.fx.burst(f.e.position + Vector2(0, -12), Color("ff6a30"), 4)
					hit(f, dmg)
			if g.visual:
				g.fx.ring(g.crystal.position + Vector2(0, -30), 120.0, Color("ff6a30"))
				g.fx.text(g.crystal.position + Vector2(0, -110), "Pacto: %d cristais" % spent, Color("ffb43a"), 16)
			_sfx("boom")
		"tempestade":
			timers.tempestade = 6.0
			storm_cd = 0.0
			_sfx("magic")
	g.changed.emit()
	return true

func _sfx(snd: String, at := Vector2.ZERO, col := Color.TRANSPARENT) -> void:
	if not g.visual:
		return
	Sound.play(snd)
	if col.a > 0.0:
		g.fx.ring(at, 50.0, col)

# ---------- poderes ----------
func use_power(i: int) -> bool:
	if i < 0 or i >= powers.size() or not g.result.is_empty():
		return false
	var p: Dictionary = powers[i]
	if p.cd > 0.0:
		if g.visual: Sound.play("down")
		return false
	if String(GuardiaoCards.POWERS[p.id].aim) != "":
		if aim.get("kind", "") == "power" and aim.get("i", -1) == i:
			cancel_aim()
		else:
			_start_aim({"kind": "power", "id": p.id, "i": i})
		return false
	return cast_power(i, Vector2.INF)

func cast_power(i: int, at: Vector2) -> bool:
	var p: Dictionary = powers[i]
	if p.cd > 0.0 or not g.result.is_empty():
		return false
	if String(GuardiaoCards.POWERS[p.id].aim) != "" and not valid_target("power", p.id, at):
		return false
	aim = {}
	var w := wave_n()
	var v := GuardiaoCards.power_value(p.id, p.lv)
	match p.id:
		"fogo":
			var rng := RandomNumberGenerator.new()
			rng.seed = int(g.clock * 100.0)
			for k in 3:
				var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 1.3) if k > 0 else Vector2.ZERO
				meteors.append({"at": at + off, "r": 1.4, "t": 0.45 + 0.35 * k, "dur": 0.45 + 0.35 * k, "dmg": v + 9.0 * w, "stun": 0.4, "small": true})
			_sfx("fire")
		"inverno":
			for f in g.foes:
				if g.live(f) and f.e.grid_pos.distance_to(at) <= 3.0:
					if f.e.data.boss:
						f.e.slow_factor = 0.6
						f.e.slow_time = v
					else:
						f.e.stun_time = maxf(f.e.stun_time, v)
					f.frozen = g.clock + v
			zones.append({"kind": "gelo", "at": at, "r": 3.0, "t": v, "dur": v, "hit": {}})
			_sfx("magic", Iso.to_screen(at) if at != Vector2.INF else Vector2.ZERO, Color("bff0ff"))
		"raio":
			var best: Dictionary = {}
			for f in g.foes:
				if g.live(f) and f.e.grid_pos.distance_to(at) <= 1.4 and (best.is_empty() or f.e.hp > best.e.hp):
					best = f
			if not best.is_empty():
				bolts.append({"to": best.e.grid_pos, "l": 0.5, "big": true})
				hit(best, v + 25.0 * w)
				if g.visual:
					g.fx.ring(Iso.to_screen(best.e.grid_pos), 30.0, Color("fff6c0"))
					g.fx.burst(Iso.to_screen(best.e.grid_pos) + Vector2(0, -16), Color("fff0a0"), 14)
			_sfx("holy")
		"grito":
			for f in g.foes:
				if g.live(f) and f.e.grid_pos.distance_to(g.core) <= 7.0:
					f.d = maxf(0.0, f.d - v)
					if not f.e.data.boss:
						f.e.stun_time = maxf(f.e.stun_time, 0.8)
			if g.visual:
				for k in 3:
					g.fx.ring(g.crystal.position + Vector2(0, -20), 70.0 + 70.0 * k, Color("ffd04a"))
			_sfx("bell")
		"milicia":
			var kinds: Array = []
			for k in int(v):
				kinds.append(["campones", "lenhador", "cacador", "minerador"][k % 4])
			_add_guards(at, kinds, 50.0 + 10.0 * w, 8.0 + 2.5 * w, 12.0)
			_sfx("hammer")
		"martelo":
			for c in g.towers:
				if g.towers[c].id != "market":
					g.towers[c].cd = 0.0
					if g.visual and g.towers[c].node:
						g.fx.burst(g.towers[c].node.position + Vector2(0, -30), Color("ffd060"), 6)
			timers.martelo = v
			_sfx("upgrade")
	p.cd = GuardiaoCards.power_cd(p.id, p.lv)
	g.changed.emit()
	return true

# ---------- mira ----------
func aim_radius() -> float:
	if aim.is_empty():
		return 0.0
	var d: Dictionary = GuardiaoCards.POWERS[aim.id] if aim.kind == "power" else GuardiaoCards.card(aim.id)
	return float(d.get("radius", 1.0))

func aim_kind() -> String:
	if aim.is_empty():
		return ""
	return String(GuardiaoCards.POWERS[aim.id].aim) if aim.kind == "power" else GuardiaoCards.needs_aim(aim.id)

func valid_target(kind: String, id: String, at: Vector2) -> bool:
	if at == Vector2.INF:
		return false
	var mode: String = String(GuardiaoCards.POWERS[id].aim) if kind == "power" else GuardiaoCards.needs_aim(id)
	match mode:
		"road":
			return g.road_dist(at) <= 1.3 and at.distance_to(g.core) > 1.8
		"tower":
			return _tower_near(at).x >= 0
		"area":
			if kind == "power" and id == "raio":
				return g.foes.any(func(f): return g.live(f) and f.e.grid_pos.distance_to(at) <= 1.4)
			return at.x > 0.0 and at.y > 0.0 and at.x < Guardiao.M and at.y < Guardiao.M
	return true

func _tower_near(at: Vector2) -> Vector2i:
	if at == Vector2.INF:
		return Vector2i(-1, -1)
	var c := Vector2i(floori(at.x), floori(at.y))
	if g.occ.has(c) and g.towers[g.occ[c]].id != "market":
		return g.occ[c]
	# perto o bastante também vale (a torre é alta e o clique cai um pouco acima)
	var best := Vector2i(-1, -1)
	var bd := 1.6
	for k in g.towers:
		if g.towers[k].id != "market" and g.center(k).distance_to(at) < bd:
			bd = g.center(k).distance_to(at)
			best = k
	return best

func mouse_grid() -> Vector2:
	return Iso.to_grid(g.get_global_mouse_position())

## Entrada do jogador: mira (clique esquerdo lança, direito ou Esc cancela) e teclas Z, X, C dos poderes.
func input(ev: InputEvent) -> bool:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k := [KEY_Z, KEY_X, KEY_C].find(ev.keycode)
		if k >= 0 and k < powers.size():
			use_power(k)
			return true
		if ev.keycode == KEY_ESCAPE and not aim.is_empty():
			cancel_aim()
			return true
		return false
	if aim.is_empty() or not (ev is InputEventMouseButton) or not ev.pressed:
		return false
	if ev.button_index == MOUSE_BUTTON_RIGHT:
		cancel_aim()
		return true
	if ev.button_index != MOUSE_BUTTON_LEFT:
		return false
	if g.build_id != "": # escolheu uma torre no meio da mira: a construção vale
		cancel_aim()
		return false
	var at := mouse_grid()
	if not valid_target(aim.kind, aim.id, at):
		if g.visual: Sound.play("down")
		return true
	if aim.kind == "power":
		cast_power(int(aim.i), at)
	else:
		var i: int = aim.i
		if i < g.hand.size() and g.hand[i] == aim.id:
			g.play_card(i, at)
		else:
			cancel_aim()
	return true

# ---------- regra por quadro ----------
func tick(delta: float) -> void:
	t += delta
	var w := wave_n()
	for k in timers.keys():
		timers[k] -= delta
		if timers[k] <= 0.0:
			timers.erase(k)
			if k == "pacto": pact = 0.0
			g.changed.emit()
	for c in overcharge.keys():
		overcharge[c] -= delta
		if overcharge[c] <= 0.0 or not g.towers.has(c):
			overcharge.erase(c)
	# a recarga só corre com a onda em andamento: esperar entre ondas não enche os poderes
	if not g.foes.is_empty() or not g.queue.is_empty():
		for p in powers:
			p.cd = maxf(0.0, p.cd - delta)
	# zonas
	for i in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z.t -= delta
		match z.kind:
			"raizes":
				for f in g.foes:
					if not f.fly and g.live(f) and not z.hit.has(f.n) and f.e.grid_pos.distance_to(z.at) <= z.r:
						z.hit[f.n] = true
						if f.e.data.boss:
							f.e.slow_factor = maxf(f.e.slow_factor, 0.5)
							f.e.slow_time = maxf(f.e.slow_time, 2.0)
						else:
							f.e.stun_time = maxf(f.e.stun_time, 1.5)
						f.rooted = g.clock + 1.5
			"brasas":
				for f in g.foes:
					if g.live(f) and f.e.grid_pos.distance_to(z.at) <= z.r:
						f.e.burn = maxf(f.e.burn, 15.0 + 4.0 * w)
						f.e.burn_time = maxf(f.e.burn_time, 0.6)
			"portal":
				for f in g.foes.duplicate():
					if g.live(f) and not f.e.data.boss and not f.has("ported") and f.e.grid_pos.distance_to(z.at) <= z.r:
						f.ported = true
						var from: Vector2 = f.e.position
						f.d = maxf(0.0, f.d - 8.0)
						var to := g._along(g.routes[f.r], f.d)
						f.e.grid_pos = to
						f.e.position = Iso.to_screen(to)
						if g.visual:
							g.fx.ring(from + Vector2(0, -10), 18.0, Color("c080ff"))
							g.fx.ring(f.e.position + Vector2(0, -10), 18.0, Color("c080ff"))
							g.fx.burst(f.e.position + Vector2(0, -10), Color("b070ff"), 5)
		if z.t <= 0.0:
			zones.remove_at(i)
	# meteoros
	for i in range(meteors.size() - 1, -1, -1):
		var m: Dictionary = meteors[i]
		m.t -= delta
		if m.t <= 0.0:
			meteors.remove_at(i)
			_meteor_hit(m)
	# muralhas
	for i in range(walls.size() - 1, -1, -1):
		var wl: Dictionary = walls[i]
		wl.t -= delta
		if wl.t <= 0.0 or wl.hp <= 0.0:
			if g.visual:
				g.fx.burst(Iso.to_screen(wl.at) + Vector2(0, -10), Color("b0a080"), 14)
				Sound.play("crumble", "Efeitos", -6.0)
			for n in wl.nodes:
				n.queue_free()
			walls.remove_at(i)
	# guardiões
	for i in range(guards.size() - 1, -1, -1):
		var gd: Dictionary = guards[i]
		gd.t -= delta
		gd.n = 0
		if gd.t <= 0.0 or gd.hp <= 0.0:
			if g.visual:
				g.fx.burst(Iso.to_screen(gd.at) + Vector2(0, -16), Color("d0c8b0") if gd.hp > 0.0 else Color("a02820"), 8)
			if gd.node:
				gd.node.queue_free()
			guards.remove_at(i)
			continue
		gd.cd -= delta
		if gd.cd <= 0.0:
			var target: Dictionary = {}
			var bd: float = gd.reach
			for f in g.foes:
				if g.live(f) and (not f.fly or gd.reach > 2.0):
					var dd: float = f.e.grid_pos.distance_to(gd.at)
					if dd <= bd:
						bd = dd
						target = f
			if not target.is_empty():
				gd.cd = 0.8
				if g.visual:
					if gd.reach > 2.0:
						bolts.append({"to": target.e.grid_pos, "from": gd.at, "l": 0.15, "big": false, "arrow": true})
					else:
						g.fx.burst(target.e.position + Vector2(0, -12), Color("ffe0c0"), 3)
					if gd.node:
						gd.node.flip_h = target.e.position.x < gd.node.position.x
				hit(target, gd.dmg, "physical", false)
			else:
				gd.cd = 0.2
	# tempestade
	if timers.has("tempestade"):
		storm_cd -= delta
		if storm_cd <= 0.0:
			storm_cd = 0.35
			var alive: Array = g.foes.filter(func(f): return g.live(f))
			if not alive.is_empty():
				var f: Dictionary = alive[g.card_rng.randi() % alive.size()]
				bolts.append({"to": f.e.grid_pos, "l": 0.3, "big": false})
				if g.visual:
					g.fx.burst(f.e.position + Vector2(0, -12), Color("d8f0ff"), 6)
					Sound.play("magic", "Efeitos", -10.0)
				hit(f, 45.0 + 9.0 * w)
	for b in bolts:
		b.l -= delta
	bolts = bolts.filter(func(b): return b.l > 0.0)
	for s in scorch:
		s.l -= delta
	scorch = scorch.filter(func(s): return s.l > 0.0)
	if g.visual:
		queue_redraw()
		top.queue_redraw()

func _meteor_hit(m: Dictionary) -> void:
	for f in g.foes.duplicate():
		if g.live(f) and f.e.grid_pos.distance_to(m.at) <= m.r:
			if not f.e.data.boss:
				f.e.stun_time = maxf(f.e.stun_time, m.stun)
			hit(f, m.dmg)
	scorch.append({"at": m.at, "r": m.r * 0.7, "l": 3.0})
	if g.visual:
		var p := Iso.to_screen(m.at)
		g.fx.ring(p, m.r * 34.0, Color("ffb050"))
		g.fx.ring(p, m.r * 22.0, Color("ff6020"))
		g.fx.burst(p + Vector2(0, -6), Color("ff8030"), 10 if m.small else 18)
		g.fx.burst(p + Vector2(0, -6), Color("4a3020"), 6)
		Sound.play("boom", "Efeitos", -4.0 if not m.small else -8.0)

## Dano de carta ou poder: passa pela marca; mágico fura armadura.
func hit(f: Dictionary, dmg: float, type := "magic", pierce := true) -> void:
	if not g.live(f):
		return
	if f.e.take_damage(dmg * taken(f), type, pierce):
		g._killed(f)

# ---------- ganchos chamados pelo Guardiao ----------
## Multiplicador de dano recebido (Marca do Caçador).
func taken(f: Dictionary) -> float:
	return 1.35 if float(f.get("mark", 0.0)) > g.clock else 1.0

## Bônus nas torres enquanto duram Sobrecarga, Pacto e Martelo.
func buff(c: Vector2i, s: Dictionary) -> void:
	if overcharge.has(c):
		s.interval /= 2.0
	if timers.has("martelo"):
		s.interval /= martelo
	if pact > 0.0:
		s.damage *= 1.0 + pact
		s.burn *= 1.0 + pact

## Níveis a mais nas torres (Forja Ardente).
func forge() -> int:
	return 1 if timers.has("forja") else 0

## Vidas que um monstro apaga ao chegar (Escudo da Brasa corta).
func leak(n: int) -> int:
	return n / 2 if timers.has("escudo") else n

## Monstro do chão parado por muralha ou guardião (e batendo neles). true = não anda neste quadro.
func holds(f: Dictionary, delta: float) -> bool:
	if f.fly:
		return false
	var hurt := (6.0 + 1.5 * wave_n()) * (4.0 if f.e.data.boss else 1.0) * (0.5 if f.e.small else 1.0) * delta
	for wl in walls:
		if wl.hp > 0.0 and wl.ds.has(f.r):
			var wd: float = wl.ds[f.r]
			if f.d <= wd and f.d >= wd - 0.8:
				wl.hp -= hurt
				return true
	for gd in guards:
		if gd.hp > 0.0 and gd.ds.has(f.r):
			var gdd: float = gd.ds[f.r]
			if f.d <= gdd and f.d >= gdd - 0.8 and (gd.n < 2 or f.get("held_by", -1) == gd.id):
				if f.get("held_by", -1) != gd.id:
					f.held_by = gd.id
				gd.n += 1
				gd.hp -= hurt
				return true
	return false

## Textos dos efeitos ativos para o HUD.
func active_texts() -> Array:
	var names := {"escudo": "Escudo", "forja": "Forja", "pacto": "Pacto", "tempestade": "Tempestade", "martelo": "Martelo"}
	var out: Array = []
	for k in timers:
		out.append("%s %ds" % [names.get(k, k), ceili(timers[k])])
	if not walls.is_empty():
		out.append("Muralha %d%%" % int(100.0 * walls[0].hp / walls[0].hp_max))
	if not guards.is_empty():
		out.append("Guarda x%d" % guards.size())
	return out

# ---------- muralha e guardiões ----------
## Distância ao longo de cada rota do ponto da estrada mais perto (só rotas que passam ali).
func _route_ds(at: Vector2) -> Dictionary:
	var ds := {}
	for r in g.routes.size():
		var pts: PackedVector2Array = g.routes[r]
		var acc := 0.0
		var best := INF
		var best_d := 0.0
		for k in range(1, pts.size()):
			var a := pts[k - 1]
			var b := pts[k]
			var ab := b - a
			var u := clampf((at - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
			var dist := at.distance_to(a + ab * u)
			if dist < best:
				best = dist
				best_d = acc + ab.length() * u
			acc += ab.length()
		if best <= 1.6:
			ds[r] = best_d
	return ds

## Ponto da estrada mais perto e a direção dela ali.
func _road_point(at: Vector2) -> Array:
	var ds := _route_ds(at)
	if ds.is_empty():
		return [at, Vector2.RIGHT, ds]
	var r: int = ds.keys()[0]
	var p := g._along(g.routes[r], ds[r])
	var dir := (g._along(g.routes[r], ds[r] + 0.5) - p).normalized()
	return [p, dir if dir != Vector2.ZERO else Vector2.RIGHT, ds]

func _add_wall(at: Vector2, hp: float, dur: float) -> void:
	var rp := _road_point(at)
	var wl := {"at": rp[0], "ds": rp[2], "hp": hp, "hp_max": hp, "t": dur, "nodes": []}
	if g.visual:
		var side: Vector2 = Vector2(rp[1]).orthogonal()
		for k in [-1, 0, 1]:
			var s := Sprite2D.new()
			Db.dress(s, "barricade")
			s.position = Iso.to_screen(Vector2(rp[0]) + side * k * 0.95).round()
			g.ents.add_child(s)
			wl.nodes.append(s)
		g.fx.burst(Iso.to_screen(rp[0]), Color("c8b090"), 16)
	walls.append(wl)

func _add_guards(at: Vector2, kinds: Array, hp: float, dmg: float, dur: float) -> void:
	var rp := _road_point(at)
	var side: Vector2 = Vector2(rp[1]).orthogonal()
	var back: Vector2 = -Vector2(rp[1])
	for k in kinds.size():
		var archer: bool = kinds[k] in ["arqueiro", "cacador"]
		var spot: Vector2 = Vector2(rp[0]) + side * (k - (kinds.size() - 1) / 2.0) * 0.8 + (back * 0.9 if archer else Vector2.ZERO)
		serial += 1
		var gd := {"at": spot, "ds": _route_ds(spot) if not archer else {}, "hp": hp, "hp_max": hp, "t": dur, "dmg": dmg * (0.8 if archer else 1.0),
			"reach": 3.5 if archer else 1.4, "cd": 0.3 * k, "n": 0, "id": serial, "node": null, "kind": kinds[k]}
		if gd.ds.is_empty() and not archer:
			gd.ds = rp[2]
		if g.visual:
			var s := Sprite2D.new()
			s.texture = UI.sprite(Db.tex("units/" + kinds[k]), int(Db.sprites[kinds[k]].frames))
			s.offset = Vector2(0, -s.texture.get_height() / 2.0 + 4.0)
			s.position = Iso.to_screen(spot).round()
			g.ents.add_child(s)
			gd.node = s
			g.fx.burst(s.position + Vector2(0, -10), Color("fff0c0"), 8)
		guards.append(gd)

# ---------- desenho ----------
func _ellipse(ci: CanvasItem, at: Vector2, r: float, fill: Color, line := Color.TRANSPARENT, width := 2.0) -> void:
	var rad := r * Iso.HW * sqrt(2.0)
	ci.draw_set_transform(Iso.to_screen(at), 0.0, Vector2(1.0, 0.5))
	if fill.a > 0.0:
		ci.draw_circle(Vector2.ZERO, rad, fill)
	if line.a > 0.0:
		ci.draw_arc(Vector2.ZERO, rad, 0, TAU, 48, line, width)
	ci.draw_set_transform(Vector2.ZERO)

## Camada do chão: zonas, queimados, marcas, raízes, sombras dos meteoros e a mira.
func _draw() -> void:
	for s in scorch:
		_ellipse(self, s.at, s.r, Color(0.08, 0.05, 0.04, 0.45 * minf(1.0, s.l)))
	for z in zones:
		var fade := clampf(z.t * 2.0, 0.0, 1.0) * clampf((z.dur - z.t) * 4.0 + 0.3, 0.0, 1.0)
		match z.kind:
			"raizes":
				_ellipse(self, z.at, z.r, Color(0.2, 0.45, 0.12, 0.28 * fade), Color(0.45, 0.8, 0.3, 0.8 * fade))
				var rng := RandomNumberGenerator.new()
				rng.seed = int(z.at.x * 97.0 + z.at.y * 13.0)
				for k in 14:
					var a := rng.randf() * TAU
					var d: float = sqrt(rng.randf()) * z.r * 0.9
					var p := Iso.to_screen(z.at + Vector2.from_angle(a) * d)
					var h := (6.0 + rng.randf() * 6.0) * fade
					draw_line(p, p + Vector2(-2, -h), Color(0.35, 0.22, 0.1, fade), 2.0)
					draw_line(p + Vector2(-2, -h), p + Vector2(1, -h - 4.0 * fade), Color(0.4, 0.75, 0.25, fade), 2.0)
			"brasas":
				_ellipse(self, z.at, z.r, Color(0.9, 0.35, 0.05, 0.22 * fade), Color(1.0, 0.55, 0.2, 0.8 * fade))
			"portal":
				var sp := Iso.to_screen(z.at)
				for k in 4:
					var rr: float = (0.4 + 0.3 * k + fmod(t * 0.8, 0.3)) * z.r / 1.6
					_ellipse(self, z.at, rr, Color(0, 0, 0, 0), Color(0.7, 0.4, 1.0, (0.9 - 0.18 * k) * fade), 2.0)
				_ellipse(self, z.at, z.r * 0.35, Color(0.12, 0.02, 0.2, 0.8 * fade))
				for k in 6:
					var a := t * 3.0 + k * TAU / 6.0
					draw_rect(Rect2((sp + Vector2(cos(a) * 26.0, sin(a) * 13.0)).round(), Vector2(2, 2)), Color(0.85, 0.65, 1.0, fade))
			"gelo":
				_ellipse(self, z.at, z.r, Color(0.7, 0.92, 1.0, 0.3 * fade), Color(0.85, 0.97, 1.0, 0.9 * fade))
				var rng2 := RandomNumberGenerator.new()
				rng2.seed = int(z.at.x * 31.0 + z.at.y * 7.0)
				for k in 10:
					var p := Iso.to_screen(z.at + Vector2.from_angle(rng2.randf() * TAU) * sqrt(rng2.randf()) * z.r * 0.85)
					draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 0), p + Vector2(0, -10 * fade), p + Vector2(3, 0)]), Color(0.85, 0.97, 1.0, 0.85 * fade))
			"marca":
				_ellipse(self, z.at, z.r * (1.2 - z.t), Color(0, 0, 0, 0), Color(1.0, 0.3, 0.25, z.t / z.dur), 3.0)
	# monstros marcados: runa vermelha nos pés; presos por raízes: cipós
	for f in g.foes:
		if not f.e.visible:
			continue
		if float(f.get("mark", 0.0)) > g.clock:
			var p: Vector2 = f.e.position
			draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
			draw_arc(Vector2.ZERO, 12.0, t * 2.0, t * 2.0 + TAU * 0.8, 16, Color(1.0, 0.25, 0.2, 0.9), 2.0)
			draw_set_transform(Vector2.ZERO)
		if float(f.get("rooted", 0.0)) > g.clock:
			var p2: Vector2 = f.e.position
			for k in 4:
				var x := -9.0 + k * 6.0
				draw_line(p2 + Vector2(x, 2), p2 + Vector2(x + 2, -10), Color(0.4, 0.75, 0.25), 2.0)
	for m in meteors:
		var k: float = 1.0 - m.t / m.dur
		_ellipse(self, m.at, m.r * (0.3 + 0.7 * k), Color(0.05, 0.02, 0.02, 0.35 * k), Color(1.0, 0.5, 0.2, 0.6 * k))
	for wl in walls:
		_ellipse(self, wl.at, 1.4, Color(0.2, 0.15, 0.1, 0.25))
	if timers.has("escudo") and g.crystal:
		var c := g.crystal.position + Vector2(0, -10)
		draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 64.0, Color(1.0, 0.85, 0.4, 0.12))
		draw_set_transform(Vector2.ZERO)
	_draw_aim()

func _draw_aim() -> void:
	if aim.is_empty() or not g.visual:
		return
	var at := mouse_grid()
	var ok := valid_target(aim.kind, aim.id, at)
	var col := Color("8ef07a") if ok else Color("ff6050")
	match aim_kind():
		"tower":
			var c := _tower_near(at)
			if c.x >= 0:
				var base := Vector2(c)
				var pts := PackedVector2Array([Iso.to_screen(base), Iso.to_screen(base + Vector2(2, 0)), Iso.to_screen(base + Vector2(2, 2)), Iso.to_screen(base + Vector2(0, 2))])
				draw_colored_polygon(pts, Color(col, 0.35))
			else:
				_ellipse(self, at, 0.8, Color(col, 0.15), col)
		"road":
			var rp := _road_point(at)
			var p: Vector2 = rp[0] if ok else at
			var side: Vector2 = Vector2(rp[1]).orthogonal()
			draw_line(Iso.to_screen(p - side * 1.5), Iso.to_screen(p + side * 1.5), Color(col, 0.9), 4.0)
			_ellipse(self, p, aim_radius(), Color(col, 0.12), col)
		_:
			_ellipse(self, at, aim_radius(), Color(col, 0.14), col)
			# monstros que a mira pega ficam marcados
			for f in g.foes:
				if g.live(f) and f.e.visible and f.e.grid_pos.distance_to(at) <= aim_radius():
					draw_set_transform(f.e.position, 0.0, Vector2(1.0, 0.5))
					draw_arc(Vector2.ZERO, 10.0, 0, TAU, 12, Color(col, 0.9), 1.5)
					draw_set_transform(Vector2.ZERO)

## Camada de cima: meteoros caindo, raios, brasas caindo, faíscas nas torres e barras de vida.
func _draw_top() -> void:
	for m in meteors:
		var k: float = 1.0 - m.t / m.dur
		var land := Iso.to_screen(m.at)
		var from := land + Vector2(-140.0, -320.0)
		var p := from.lerp(land, k * k)
		var size := 5.0 if m.small else 9.0
		for j in 5:
			var q := p.lerp(from, 0.05 * (j + 1))
			top.draw_circle(q, size * (1.0 - 0.15 * j), Color(1.0, 0.5 + 0.08 * j, 0.15, 0.55 - 0.1 * j))
		top.draw_circle(p, size, Color("5a3020"))
		top.draw_circle(p + Vector2(-1, -1), size * 0.6, Color("ff9a40"))
	for b in bolts:
		var to := Iso.to_screen(b.to) + Vector2(0, -12)
		if b.get("arrow", false):
			var fr := Iso.to_screen(b.from) + Vector2(0, -20)
			top.draw_line(fr.lerp(to, 0.6), to, Color("e8d6b0"), 2.0)
			continue
		var from2 := to + Vector2(0, -260)
		var pts := PackedVector2Array()
		var rng := RandomNumberGenerator.new()
		rng.seed = int(b.to.x * 1000.0 + b.to.y)
		for j in 8:
			pts.append(from2.lerp(to, j / 7.0) + Vector2(rng.randf_range(-10, 10) if j > 0 and j < 7 else 0.0, 0))
		var a := clampf(b.l * 4.0, 0.0, 1.0)
		top.draw_polyline(pts, Color(1.0, 0.95, 0.6, 0.5 * a), 8.0 if b.big else 5.0)
		top.draw_polyline(pts, Color(1, 1, 1, a), 3.0 if b.big else 2.0)
	for z in zones:
		if z.kind == "brasas":
			var rng3 := RandomNumberGenerator.new()
			rng3.seed = int(z.at.x * 53.0 + z.at.y)
			for k in 26:
				var off: Vector2 = Vector2.from_angle(rng3.randf() * TAU) * sqrt(rng3.randf()) * z.r
				var fall := fmod(rng3.randf() + t * 1.6, 1.0)
				var gp := Iso.to_screen(z.at + off) + Vector2(fall * 18.0 - 9.0, -90.0 * (1.0 - fall))
				top.draw_rect(Rect2(gp.round(), Vector2(2, 3)), Color(1.0, 0.45 + 0.4 * fall, 0.1, minf(1.0, z.t)))
	# faíscas nas torres reforçadas
	for c in g.towers:
		var tw: Dictionary = g.towers[c]
		if tw.node == null or tw.id == "market":
			continue
		var boosted := overcharge.has(c) or timers.has("forja") or timers.has("martelo") or pact > 0.0
		if not boosted:
			continue
		var col := Color("ffe060") if overcharge.has(c) or timers.has("martelo") else (Color("ff7a30") if timers.has("forja") else Color("ff4a30"))
		var base: Vector2 = tw.node.position + Vector2(0, -40)
		for k in 5:
			var a: float = t * 4.0 + k * TAU / 5.0 + c.x
			top.draw_rect(Rect2((base + Vector2(cos(a) * 18.0, sin(a) * 9.0 - fmod(t * 20.0 + k * 7.0, 26.0))).round(), Vector2(2, 2)), col)
	# barras de vida da muralha e dos guardiões
	for wl in walls:
		_hp_bar(Iso.to_screen(wl.at) + Vector2(0, -46), 34.0, wl.hp / wl.hp_max, Color("e0c080"))
	for gd in guards:
		if gd.node:
			_hp_bar(gd.node.position + Vector2(0, -44), 18.0, gd.hp / gd.hp_max, Color("8ef07a"))
	if timers.has("escudo") and g.crystal:
		var c2 := g.crystal.position + Vector2(0, -40)
		top.draw_arc(c2, 46.0, PI, TAU, 24, Color(1.0, 0.85, 0.4, 0.5 + 0.3 * sin(t * 5.0)), 3.0)

func _hp_bar(at: Vector2, w: float, k: float, col: Color) -> void:
	var r := Rect2((at - Vector2(w / 2.0, 0)).round(), Vector2(w, 4))
	top.draw_rect(r.grow(1), Color(0.08, 0.05, 0.08, 0.9))
	top.draw_rect(Rect2(r.position, Vector2(w * clampf(k, 0.0, 1.0), 4)), col)

## Torres novas e mecânicas de torre do Guardião da Brasa: Raios, Veneno, Vento e Estandarte; os dois caminhos
## de cada torre no nível 4; as sinergias entre torres vizinhas; a aura do Estandarte; e a prioridade de alvo.
## Toda a regra é estática e recebe a partida (Guardiao), para o robô de equilíbrio jogar sem tela.
class_name GuardiaoTowers
extends RefCounted

const NEW := ["storm_tower", "poison_tower", "wind_tower", "banner_tower"]
## Projéteis próprios (desenho reaproveitado com outra cor) e o som de cada um.
const LOOK := {"spark": ["orb", Color(1.7, 1.7, 1.0)], "venom": ["orb", Color(0.75, 1.8, 0.45)], "gust": ["orb", Color(1.5, 1.8, 1.75)]}
const SOUNDS := {"spark": "magic", "venom": "potion", "gust": "leaves"}
const NEAR := 3.2 ## distância entre centros para duas torres 2x2 serem vizinhas (encostadas ou com 1 casa de folga)

## Os dois caminhos do nível 4. "a" é o poder que a torre já tinha; "b" é o outro jeito de jogar.
const BRANCHES := {
	"archer_tower": {"a": ["Três Flechas", "Atira em três alvos de uma vez. Para enxames."],
		"b": ["Atiradores de Elite", "Duas flechas com +60% de dano e +1 de alcance. Para alvos fortes."]},
	"ballista_tower": {"a": ["Dois Dardos", "Dispara dois dardos por vez."],
		"b": ["Arpão Pesado", "Um dardo com +80% de dano que atordoa por 1 s."]},
	"frost_tower": {"a": ["Congelar", "A cada 4 disparos congela a área por 1 s."],
		"b": ["Geada Eterna", "Lentidão de 70% numa área bem maior, sem congelar."]},
	"fire_tower": {"a": ["Fogo de Dragão", "Queimadura 80% mais forte."],
		"b": ["Napalm", "Área enorme e a queimadura dura 8 s."]},
	"cannon_tower": {"a": ["Dois Tiros", "Dispara duas balas por vez."],
		"b": ["Morteiro", "+2,5 de alcance, explosão maior e +40% de dano, um pouco mais lento."]},
	"mage_tower": {"a": ["Corrente Arcana", "A explosão ricocheteia em mais três alvos."],
		"b": ["Desintegrar", "Sem área nem ricochete: +120% de dano num alvo só."]},
	"storm_tower": {"a": ["Tempestade", "O raio salta em até 6 inimigos."],
		"b": ["Raio Concentrado", "Não salta: dano x3,2 e atordoa 0,5 s. Para chefes."]},
	"poison_tower": {"a": ["Praga", "Quem morre envenenado passa metade das cargas aos vizinhos."],
		"b": ["Toxina Concentrada", "No máximo 4 cargas, mas cada uma fere 2,2 vezes mais."]},
	"wind_tower": {"a": ["Ciclone", "Empurra 3,5 casas e atordoa por 0,6 s."],
		"b": ["Vendaval Cortante", "Empurra pouco, mas fere 5 vezes mais e sopra mais rápido."]},
	"banner_tower": {"a": ["Grito de Guerra", "Vizinhas: +40% de dano e +15% de velocidade."],
		"b": ["Caçada", "Vizinhas: +25% de dano e +50% contra chefes e Blindados."]},
}

## Sinergias entre torres vizinhas: [torre A, torre B, nome, texto, bônus de A, bônus de B].
## Cada par conta uma vez por torre, mesmo com várias vizinhas do mesmo tipo.
const SYNERGIES := [
	["frost_tower", "cannon_tower", "Gelo Quebradiço", "Canhão vizinho do Gelo: +20% de dano.", {}, {"dmg": 0.2}],
	["frost_tower", "storm_tower", "Supercondutor", "Raios vizinho do Gelo: o raio salta em +1 alvo.", {}, {"jumps": 1}],
	["fire_tower", "wind_tower", "Fole", "Fogo e Vento vizinhos: queimadura +30% e rajada com +0,3 de área.", {"burn": 0.3}, {"splash": 0.3}],
	["poison_tower", "fire_tower", "Gás Inflamável", "Veneno e Fogo vizinhos: Fogo +15% de dano, Veneno +1 carga máxima.", {"stacks": 1}, {"dmg": 0.15}],
	["archer_tower", "ballista_tower", "Linha de Tiro", "Arqueiros e Balista vizinhos: as duas com +0,4 de alcance.", {"range": 0.4}, {"range": 0.4}],
	["mage_tower", "storm_tower", "Ressonância", "Magos e Raios vizinhos: as duas com +12% de dano.", {"dmg": 0.12}, {"dmg": 0.12}],
	["poison_tower", "wind_tower", "Nuvem Tóxica", "Veneno vizinho do Vento: área do veneno +0,5.", {"splash": 0.5}, {}],
]

## Prioridade de alvo: [id, nome, explicação].
const PRIOS := [["primeiro", "Primeiro", "O mais adiantado na estrada (padrão)."],
	["ultimo", "Último", "O que acabou de entrar no alcance."],
	["forte", "Mais forte", "O que tem mais vida agora."],
	["rapido", "Mais rápido", "O que anda mais depressa (velozes, lobos, voadores)."],
	["voador", "Voadores", "Voadores antes de tudo; depois, o mais adiantado."]]

# ---------- números de cada nível ----------
## Poderes por nível das torres novas (chamado por GuardiaoData.tower_stats).
static func level_stats(id: String, level: int, s: Dictionary) -> void:
	var t: Dictionary = GuardiaoData.TOWERS[id]
	var k := level - 1
	match id:
		"storm_tower":
			s.jumps = int(t.jumps) + int(level >= 2)
			s.falloff = 0.8 # cada salto fere 80% do anterior
			if level >= 3: s.stun = 0.25
			if level >= 4: s.jumps = 5
		"poison_tower":
			s.poison = float(t.poison) * (1.0 + 0.45 * k) # dano por segundo de cada carga
			s.stacks = 5 if level < 2 else 7
			s.poison_time = 4.0
			if level >= 3: s.corrode = 6.0
			if level >= 4: s.plague = true
		"wind_tower":
			s.push = float(t.push) + (0.7 if level >= 2 else 0.0)
			s.push_max = 4
			if level >= 3:
				s.splash = 1.7
				s.push_max = 5
			if level >= 4:
				s.push = 3.5
				s.stun = 0.6
		"banner_tower":
			s.damage = 0.0
			s.aura_dmg = float(t.aura) + (0.08 if level >= 3 else 0.0)
			s.aura_rate = 0.12 if level >= 2 else 0.0
			s.aura_range = 0.3 if level >= 3 else 0.0
			if level >= 4:
				s.aura_dmg = 0.4
				s.aura_rate = 0.15

## Troca o poder do nível 4 pelo do caminho B (o caminho A já está nos números do nível).
static func branch_b(id: String, s: Dictionary) -> void:
	match id:
		"archer_tower":
			s.shots = 2
			s.damage *= 1.6
			s.range += 1.0
		"ballista_tower":
			s.shots = 1
			s.damage *= 1.8
			s.stun = 1.0
		"frost_tower":
			s.freeze = 0
			s.slow = maxf(s.slow, 0.7)
			s.splash = 2.0
		"fire_tower":
			s.burn = s.burn / 1.8 * 1.25
			s.splash = 2.2
			s.burn_time = 8.0
		"cannon_tower":
			s.shots = 1
			s.damage *= 1.4
			s.range += 2.5
			s.splash = 1.8
			s.interval *= 1.15
		"mage_tower":
			s.chain = 0
			s.splash = 0.0
			s.damage *= 2.2
		"storm_tower":
			s.jumps = 0
			s.damage *= 3.2
			s.stun = 0.5
		"poison_tower":
			s.plague = false
			s.stacks = 4
			s.poison *= 2.2
		"wind_tower":
			s.push = 1.2
			s.stun = 0.0
			s.damage *= 5.0
			s.interval *= 0.7
		"banner_tower":
			s.aura_dmg = 0.25
			s.aura_rate = 0.12
			s.vs_big = 0.5

static func branch_name(t: Dictionary) -> String:
	if int(t.level) < GuardiaoData.LEVELS or not BRANCHES.has(t.id):
		return ""
	return BRANCHES[t.id][t.get("branch", "a")][0]

# ---------- números da torre no mapa ----------
## Números finais de uma torre construída: nível, caminho, sinergias e aura do Estandarte.
static func stats(g: Node, c: Vector2i, t: Dictionary, level := -1) -> Dictionary:
	var lv: int = t.level if level < 1 else level
	var s := GuardiaoData.tower_stats(t.id, lv)
	if lv >= GuardiaoData.LEVELS and t.get("branch", "a") == "b":
		branch_b(t.id, s)
	for syn in synergies(g, c, t.id):
		var fx: Dictionary = syn.fx
		if fx.has("dmg"): s.damage *= 1.0 + float(fx.dmg)
		if fx.has("range"): s.range += float(fx.range)
		if fx.has("burn"): s.burn *= 1.0 + float(fx.burn)
		if fx.has("splash"): s.splash += float(fx.splash)
		if fx.has("jumps"): s.jumps = int(s.get("jumps", 0)) + int(fx.jumps)
		if fx.has("stacks"): s.stacks = int(s.get("stacks", 0)) + int(fx.stacks)
	if t.id != "banner_tower" and t.id != "market":
		var a := aura(g, c)
		if not a.is_empty():
			s.damage *= 1.0 + float(a.dmg)
			s.burn *= 1.0 + float(a.dmg)
			if s.has("poison"): s.poison *= 1.0 + float(a.dmg)
			s.interval /= 1.0 + float(a.rate)
			s.range += float(a.range)
			s.vs_big = float(a.big)
	return s

## Sinergias ativas de uma torre (ou de uma torre que seria construída em c): [{name, text, fx, with}].
static func synergies(g: Node, c: Vector2i, id: String) -> Array:
	var out: Array = []
	var mid: Vector2 = Vector2(c) + Vector2(1, 1)
	for syn in SYNERGIES:
		var mine := -1
		if syn[0] == id: mine = 0
		elif syn[1] == id: mine = 1
		if mine < 0:
			continue
		var other: String = syn[1 - mine]
		for o in g.towers:
			if o != c and g.towers[o].id == other and (Vector2(o) + Vector2(1, 1)).distance_to(mid) <= NEAR:
				out.append({"name": syn[2], "text": syn[3], "fx": syn[4 + mine], "with": o})
				break
	return out

## A melhor aura de Estandarte que alcança a torre em c (não soma dois estandartes).
static func aura(g: Node, c: Vector2i) -> Dictionary:
	var best := {}
	var mid: Vector2 = Vector2(c) + Vector2(1, 1)
	for o in g.towers:
		var b: Dictionary = g.towers[o]
		if b.id != "banner_tower" or o == c:
			continue
		var s := GuardiaoData.tower_stats("banner_tower", b.level)
		if int(b.level) >= GuardiaoData.LEVELS and b.get("branch", "a") == "b":
			branch_b("banner_tower", s)
		if (Vector2(o) + Vector2(1, 1)).distance_to(mid) > s.range:
			continue
		if best.is_empty() or float(s.aura_dmg) + float(s.aura_rate) + float(s.get("vs_big", 0.0)) * 0.5 > float(best.score):
			best = {"dmg": s.aura_dmg, "rate": s.aura_rate, "range": s.aura_range, "big": float(s.get("vs_big", 0.0)), "from": o,
				"score": float(s.aura_dmg) + float(s.aura_rate) + float(s.get("vs_big", 0.0)) * 0.5}
	return best

# ---------- alvos ----------
static func prio_name(t: Dictionary) -> String:
	for p in PRIOS:
		if p[0] == t.get("prio", "primeiro"):
			return p[1]
	return PRIOS[0][1]

static func cycle_prio(g: Node, c: Vector2i) -> void:
	if not g.towers.has(c) or g.towers[c].id in ["market", "banner_tower"]:
		return
	var t: Dictionary = g.towers[c]
	var i := 0
	for k in PRIOS.size():
		if PRIOS[k][0] == t.get("prio", "primeiro"):
			i = k
	t.prio = PRIOS[(i + 1) % PRIOS.size()][0]
	g.changed.emit()

## Alvos da torre dentro do alcance, na ordem da prioridade escolhida (até s.shots alvos diferentes).
static func targets(g: Node, t: Dictionary, from: Vector2, s: Dictionary) -> Array:
	if t.id == "banner_tower":
		return []
	var list: Array = []
	for f in g.foes:
		var e: Enemy = f.e
		if not e.alive or (s.ground and f.fly) or e.grid_pos.distance_to(from) > s.range:
			continue
		list.append(f)
	match String(t.get("prio", "primeiro")):
		"ultimo": list.sort_custom(func(a, b): return a.k < b.k)
		"forte": list.sort_custom(func(a, b): return a.e.hp > b.e.hp)
		"rapido": list.sort_custom(func(a, b): return _pace(a) > _pace(b))
		"voador": list.sort_custom(func(a, b): return a.k > b.k if a.fly == b.fly else a.fly)
		_: list.sort_custom(func(a, b): return a.k > b.k)
	return list.slice(0, s.shots)

static func _pace(f: Dictionary) -> float:
	var e: Enemy = f.e
	return e.speed * (1.35 if f.fly else 1.2) * (1.0 - (e.slow_factor if e.slow_time > 0.0 else 0.0)) * (0.0 if e.stun_time > 0.0 else 1.0)

# ---------- disparo e golpe ----------
## Disparo próprio. Devolve true quando a torre nova resolveu tudo (o raio é instantâneo, sem projétil).
static func fire(g: Node, t: Dictionary, from: Vector2, f: Dictionary, s: Dictionary) -> bool:
	if t.id != "storm_tower":
		return false
	var hit: Array = [f]
	var dmg: float = s.damage
	var last: Dictionary = f
	var a := Iso.to_screen(from) + Vector2(0, -60)
	_bolt(g, a, last.e.position + Vector2(0, -10 - last.e.height()))
	g._hurt(f, s, dmg, false)
	for k in int(s.get("jumps", 0)):
		var next: Dictionary = {}
		var nd := 2.4
		for o in g.foes:
			if o.e.alive and not hit.has(o) and o.e.grid_pos.distance_to(last.e.grid_pos) < nd:
				nd = o.e.grid_pos.distance_to(last.e.grid_pos)
				next = o
		if next.is_empty():
			break
		dmg *= float(s.get("falloff", 0.8))
		_bolt(g, last.e.position + Vector2(0, -10 - last.e.height()), next.e.position + Vector2(0, -10 - next.e.height()))
		g._hurt(next, s, dmg, false)
		hit.append(next)
		last = next
	if g.visual:
		Sound.play("magic", "Efeitos", -8.0)
	return true

## Relâmpago desenhado em zigue-zague que some em 0,18 s.
static func _bolt(g: Node, a: Vector2, b: Vector2) -> void:
	if not g.visual:
		return
	var pts := PackedVector2Array([a])
	var n := 6
	var side := (b - a).orthogonal().normalized()
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * randf_range(-6.0, 6.0))
	pts.append(b)
	for layer in [[5.0, Color(0.5, 0.85, 1.0, 0.45)], [2.0, Color(1.0, 1.0, 0.85)]]:
		var l := Line2D.new()
		l.points = pts
		l.width = layer[0]
		l.default_color = layer[1]
		l.z_index = 21
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		g.add_child(l)
		var tw := l.create_tween()
		tw.tween_property(l, "modulate:a", 0.0, 0.18)
		tw.tween_callback(l.queue_free)

## Efeitos das torres novas no golpe (depois do escudo, antes do dano). Devolve o multiplicador do dano.
static func on_hit(g: Node, f: Dictionary, s: Dictionary) -> float:
	var e: Enemy = f.e
	var mul := 1.0
	if float(s.get("vs_big", 0.0)) > 0.0 and (e.data.boss or f.trait == "blindado"):
		mul += float(s.vs_big)
	if float(s.get("push", 0.0)) > 0.0 and int(f.get("pushed", 0)) < int(s.get("push_max", 4)):
		# empurra para trás na rota; chefes quase não se mexem; cada monstro só leva alguns empurrões
		f.pushed = int(f.get("pushed", 0)) + 1
		f.d = maxf(0.0, f.d - float(s.push) * (0.2 if e.data.boss else 1.0))
		if g.visual:
			g.fx.burst(e.position + Vector2(0, -8), Color(0.9, 1.0, 1.0), 4)
	if float(s.get("poison", 0.0)) > 0.0:
		var p: Dictionary = f.get("poison", {})
		if p.is_empty():
			f.poison = p
		p.n = mini(int(s.stacks), int(p.get("n", 0)) + 1)
		p.dps = maxf(float(p.get("dps", 0.0)), float(s.poison))
		p.t = float(s.poison_time)
		p.by = s.get("owner")
		p.plague = s.get("plague", false)
		if float(s.get("corrode", 0.0)) > 0.0:
			if not f.has("armor0"):
				f.armor0 = e.armor
			e.armor = maxf(0.0, float(f.armor0) - float(s.corrode))
	return mul

## Relógio das torres novas: veneno que arde, aura do Estandarte pulsando.
static func tick(g: Node, delta: float) -> void:
	for i in range(g.foes.size() - 1, -1, -1):
		if i >= g.foes.size():
			continue
		var f: Dictionary = g.foes[i]
		var p: Dictionary = f.get("poison", {})
		if p.is_empty() or not g.live(f):
			continue
		p.t -= delta
		if p.t <= 0.0:
			f.erase("poison")
			continue
		f.calm = 0.0 # envenenado não regenera
		var e: Enemy = f.e
		var before := e.hp
		var dead := e.take_damage(float(p.n) * float(p.dps) * delta, "magic", true)
		if p.by is Dictionary:
			p.by.dmg += before - maxf(0.0, e.hp)
		if g.visual and randf() < delta * 2.0:
			g.fx.burst(e.position + Vector2(0, -12), Color(0.5, 0.95, 0.3), 2)
		if dead:
			g._killed(f)
	if g.visual and Engine.get_process_frames() % 150 == 0:
		for c in g.towers:
			var t: Dictionary = g.towers[c]
			if t.id == "banner_tower" and t.node:
				var s := GuardiaoData.tower_stats(t.id, t.level)
				g.fx.ring(t.node.position + Vector2(0, -6), s.range * Iso.HW * 1.2, Color(1.0, 0.85, 0.4, 0.5))
				var base := "banner_tower_lv%d" % GuardiaoData.SPRITE_LV[t.level - 1]
				Db.play_once(t.node, base + "_attack", base, 24.0)

## Praga: quem morre envenenado passa metade das cargas para os vizinhos.
static func on_death(g: Node, f: Dictionary) -> void:
	var p: Dictionary = f.get("poison", {})
	if p.is_empty() or not p.get("plague", false):
		return
	var give := maxi(1, int(p.n) / 2)
	for o in g.foes:
		if o != f and g.live(o) and o.e.grid_pos.distance_to(f.e.grid_pos) <= 1.8:
			var q: Dictionary = o.get("poison", {})
			if q.is_empty():
				o.poison = q
			q.n = mini(int(p.n), int(q.get("n", 0)) + give)
			q.dps = maxf(float(q.get("dps", 0.0)), float(p.dps))
			q.t = 4.0
			q.by = p.by
			q.plague = true
	if g.visual:
		g.fx.ring(f.e.position, 1.8 * Iso.HW, Color(0.5, 0.95, 0.3, 0.8))

static func look(tex: String) -> Array:
	return LOOK[tex] if LOOK.has(tex) else CombatManager.LOOK[tex]

# ---------- desenho no mapa ----------
## Linhas de sinergia e de aura: da torre escolhida, ou de onde a torre nova vai ficar. Ficam numa camada por
## cima das torres (senão o desenho das torres cobre as linhas).
static func draw(g: Node) -> void:
	if g.get_node_or_null("LinhasDeTorre") == null and not g.has_meta("linhas"):
		var ov := LinkLayer.new()
		ov.name = "LinhasDeTorre"
		ov.g = g
		g.set_meta("linhas", true)
		g.add_child.call_deferred(ov)

## Camada das linhas: se redesenha sozinha a cada quadro, por cima das torres.
class LinkLayer extends Node2D:
	var g: Node
	func _ready() -> void:
		z_index = 30
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		GuardiaoTowers._draw_links(g, self)

static func _draw_links(g: Node, ov: Node2D) -> void:
	var c: Vector2i
	var id: String
	if g.build_id != "" and g.build_id != "market" and g._inside(g.hover):
		c = g.hover
		id = g.build_id
	elif g.towers.has(g.selected) and g.towers[g.selected].id != "market":
		c = g.selected
		id = g.towers[g.selected].id
	else:
		return
	var mid: Vector2 = Vector2(c) + Vector2(1, 1)
	for syn in synergies(g, c, id):
		_link(ov, mid, Vector2(syn.with) + Vector2(1, 1), Color(0.55, 1.0, 0.55, 0.9))
	if id == "banner_tower":
		var lv: int = g.towers[c].level if g.towers.has(c) else 1
		var r: float = GuardiaoData.tower_stats(id, lv).range
		for o in g.towers:
			if o != c and not (g.towers[o].id in ["market", "banner_tower"]) and (Vector2(o) + Vector2(1, 1)).distance_to(mid) <= r:
				_link(ov, mid, Vector2(o) + Vector2(1, 1), Color(1.0, 0.85, 0.35, 0.9))
	else:
		var a := aura(g, c)
		if not a.is_empty():
			_link(ov, Vector2(a.from) + Vector2(1, 1), mid, Color(1.0, 0.85, 0.35, 0.9))

static func _link(g: CanvasItem, a: Vector2, b: Vector2, col: Color) -> void:
	var sa := Iso.to_screen(a) + Vector2(0, -34)
	var sb := Iso.to_screen(b) + Vector2(0, -34)
	var n := maxi(2, int(sa.distance_to(sb) / 7.0))
	for i in n:
		if i % 2 == 0:
			var p := sa.lerp(sb, float(i) / n)
			var q := sa.lerp(sb, float(i + 1) / n)
			g.draw_line(p, q, Color(0.08, 0.06, 0.05, 0.85), 5.0) # contorno escuro: lê sobre qualquer torre
			g.draw_line(p, q, col, 3.0)
	for p in [sa, sb]:
		g.draw_circle(p, 5.0, Color(0.08, 0.06, 0.05, 0.85))
		g.draw_circle(p, 3.5, col)

# ---------- robô de equilíbrio ----------
## Valor aproximado das torres novas para o robô do tests/guardiao_sim.gd (mesma escala do _value de lá).
static func sim_value(id: String, level: int, armor: float, flyers: float) -> float:
	var s := GuardiaoData.tower_stats(id, level)
	match id:
		"storm_tower":
			var hits := 0.0
			var d := 1.0
			for k in int(s.jumps) + 1:
				hits += d
				d *= float(s.falloff)
			return s.damage * minf(hits, 1.0 + 0.6 * s.jumps) / s.interval + 6.0 * s.stun * level
		"poison_tower":
			return (s.damage / s.interval + float(s.poison) * float(s.stacks) * 0.7) * (1.0 + s.splash * 1.2) + 2.0 * float(s.get("corrode", 0.0)) * armor / 6.0
		"wind_tower":
			return s.damage / s.interval * (1.0 + s.splash * 1.4) * 0.6 + 2.0 * float(s.push) * int(s.push_max) / s.interval
		"banner_tower":
			return 55.0 * (float(s.aura_dmg) + float(s.aura_rate)) * (1.0 + 0.4 * (level - 1))
	return 0.0

## Cobertura que o robô usa para escolher a casa: a das torres comuns vem pronta (casas da estrada no alcance);
## a do Estandarte é o número de torres que ele fortaleceria ali.
static func sim_cover(g: Node, id: String, c: Vector2i, base: int) -> int:
	if id != "banner_tower":
		return base
	var r: float = GuardiaoData.tower_stats(id, 1).range
	var mid: Vector2 = Vector2(c) + Vector2(1, 1)
	var n := 0
	for o in g.towers:
		if o != c and not (g.towers[o].id in ["market", "banner_tower"]) and (Vector2(o) + Vector2(1, 1)).distance_to(mid) <= r:
			n += 1
	return n * 8

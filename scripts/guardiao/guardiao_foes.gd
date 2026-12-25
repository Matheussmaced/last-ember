## Monstros novos do "Guardião da Brasa" e as fases dos chefes. Cada tipo usa o desenho de um monstro do
## jogo com uma cor própria e tem uma mecânica que pede outra resposta da defesa. Entram nas ondas como
## "variação" (o campo trait do grupo), então o resto do modo (ouro, dicas, prévia da onda) os trata igual.
## Toda a regra roda dentro de Guardiao.step(), sem tela: o robô de equilíbrio também enfrenta tudo isto.
class_name GuardiaoFoes
extends RefCounted

## base: desenho; cost: peso no orçamento da onda (sobre o custo do monstro base); bounty: ouro relativo;
## hp/spd: multiplicadores; fly: sobrescreve se voa; scale: tamanho do desenho.
const KINDS := {
	"rasante": {"name": "Morcego Rasante", "base": "bat", "cost": 1.3, "bounty": 1.2, "tint": "ff9a8a", "hp": 1.4, "spd": 1.1, "fly": true, "direct": true,
		"text": "Voa em linha reta da entrada até a Brasa, sem seguir a estrada (linha vermelha tracejada no chão). O Canhão não acerta."},
	"xama": {"name": "Xamã do Brejo", "base": "dark_mage", "cost": 2.2, "bounty": 2.0, "tint": "9cf08a", "hp": 1.0,
		"text": "A cada 2,5 s cura 8% da vida dos monstros a até 2,5 casas (anel verde). Derrube-o primeiro: Balista e Arqueiros alcançam de longe."},
	"velado": {"name": "Espectro Velado", "base": "spectral", "cost": 1.6, "bounty": 1.6, "tint": "c8b0ff", "hp": 0.9, "fly": false,
		"text": "Invisível: nenhuma torre mira nele até entrar no alcance de uma torre mágica (Gelo, Fogo ou Magos). Explosões em área o atingem mesmo assim."},
	"sapador": {"name": "Sapador Goblin", "base": "goblin", "cost": 2.5, "bounty": 2.0, "tint": "ff8a5a", "hp": 2.2, "spd": 1.1,
		"text": "Ao passar a até 3 casas de uma torre, joga uma bomba de fumaça que a desliga por 4 s (uma vez por sapador). Torres desligadas ficam cinzentas."},
	"cavador": {"name": "Aranha Cavadora", "base": "spider", "cost": 1.5, "bounty": 1.4, "tint": "c89a6a", "hp": 1.2,
		"text": "A cada poucos passos se enterra por 2 s e corre por baixo da terra (monte de terra andando): nada a atinge enterrada."},
	"ninhada": {"name": "Mãe-Aranha", "base": "spider", "cost": 2.6, "bounty": 1.5, "tint": "d890ff", "hp": 2.6, "spd": 0.8, "scale": 1.35,
		"text": "Grande e lenta. Ao morrer estoura em 5 filhotes rápidos: deixe dano em área perto do fim da rota."},
	"tambor": {"name": "Tamboreiro Orc", "base": "orc", "cost": 2.0, "bounty": 1.8, "tint": "ffb060", "hp": 1.5,
		"text": "Toca o tambor de guerra: os monstros a até 2,5 casas andam 30% mais rápido (ondas vermelhas). Lentidão e atordoamento seguram o bando."},
	"necro": {"name": "Necromante", "base": "dark_mage", "cost": 2.8, "bounty": 2.2, "tint": "b080ff", "hp": 1.3, "spd": 0.9,
		"text": "A cada 5 s ergue 2 esqueletos do chão (até 6; não dão ouro). Quanto mais tempo vive, maior o bando: mate-o cedo."},
	"cristal": {"name": "Golem de Cristal", "base": "golem", "cost": 1.4, "bounty": 1.5, "tint": "8ff0ff", "hp": 1.0,
		"text": "Casca de cristal: imune a magia (dano, gelo e fogo) até levar 6 golpes físicos de Arqueiros, Balista ou Canhão. Depois a casca quebra."},
	"furioso": {"name": "Bárbaro Furioso", "base": "barbarian", "cost": 1.2, "bounty": 1.2, "tint": "ff6a6a", "hp": 1.0,
		"text": "Quanto menos vida tem, mais rápido corre (até 80% mais). Golpes grandes de uma vez resolvem: Balista e Canhão."},
	# só nascem de outros monstros
	"filhote": {"name": "Filhote", "base": "spider", "cost": 0.0, "bounty": 0.25, "tint": "e6b8ff", "hp": 0.22, "spd": 1.3, "scale": 0.6,
		"text": "Filhote da Mãe-Aranha: fraco e rápido."},
	"erguido": {"name": "Esqueleto erguido", "base": "skeleton", "cost": 0.0, "bounty": 0.0, "tint": "b8b0e8", "hp": 0.45,
		"text": "Erguido por um necromante ou chefe: não dá ouro."},
}
## Ordem em que aparecem nos guias (os dois últimos só nascem de outros monstros).
const ORDER := ["rasante", "xama", "velado", "sapador", "cavador", "ninhada", "tambor", "necro", "cristal", "furioso"]

## Fases dos chefes: aos 66% e aos 33% da vida cada chefe faz uma coisa diferente.
const PHASES := {
	"black_knight": [["Investida!", "charge"], ["Escudo Negro!", "shield"]],
	"frost_titan": [["Nevasca!", "freeze"], ["Nevasca!", "freeze"]],
	"dragon": [["Revoada!", "bats"], ["Escamas em brasa!", "shield"]],
	"ancient_ent": [["Raízes!", "roots"], ["Seiva antiga!", "heal"]],
	"slime_king": [["Divisão!", "slimes"], ["Divisão!", "slimes"]],
	"spider_queen": [["Ninhada!", "spiders"], ["Ninhada!", "spiders"]],
	"hydra": [["Cabeça nova!", "heal"], ["Cabeça nova!", "heal"]],
	"elder_golem": [["Muralha!", "shield"], ["Tremor!", "roots"]],
	"infernal_minotaur": [["Investida!", "charge"], ["Fúria!", "charge"]],
	"lich": [["Exército!", "skeletons"], ["Véu da morte!", "veil"]],
}
const PHASE_TEXT := {"charge": "dispara correndo", "shield": "ganha 6 cargas de escudo", "freeze": "congela as torres perto dele por 3,5 s",
	"bats": "chama 4 morcegos", "roots": "prende as torres perto dele por 3,5 s",
	"heal": "recupera 18% da vida", "slimes": "solta 3 slimes", "spiders": "solta 5 filhotes", "skeletons": "ergue 4 esqueletos",
	"veil": "fica invisível por 3 s"}

const HEAL_R := 2.5
const DRUM_R := 2.5
const SAPPER_R := 3.0
const OFF_TIME := 4.0
const BURROW_EVERY := 6.0 ## casas andadas entre um mergulho e outro
const BURROW_TIME := 2.0

static func info(id: String) -> Dictionary:
	return KINDS.get(id, {})

## Dica de uma fase de chefe para o quadro da região.
static func phase_tip(boss: String) -> String:
	if not PHASES.has(boss):
		return ""
	var p: Array = PHASES[boss]
	return "Com 2/3 da vida: %s. Com 1/3: %s." % [PHASE_TEXT[p[0][1]], PHASE_TEXT[p[1][1]]]

# ---------- ondas ----------
## Grupos de monstros novos da onda (e o segundo chefe). Gerador próprio: os mapas sem "foes" ficam iguais.
static func extra(m: Dictionary, wave: int, endless: bool, budget: float) -> Array:
	var out: Array = []
	var foes: Dictionary = m.get("foes", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(m.id)) + wave * 131
	var open: Array = foes.keys().filter(func(k): return int(foes[k]) <= wave)
	var fresh: Array = foes.keys().filter(func(k): return int(foes[k]) == wave)
	if not open.is_empty() and (not fresh.is_empty() or rng.randf() < 0.65):
		var kind: String = fresh[0] if not fresh.is_empty() else open[rng.randi() % open.size()]
		var k: Dictionary = KINDS[kind]
		var c := maxf(1.0, float(Db.enemies[k.base].cost)) * float(k.cost)
		var share := 0.3 if wave < 10 else 0.38
		var n := maxi(1, int(budget * share / c))
		out.append({"id": k.base, "n": n, "gap": clampf(0.4 * c, 0.8, 2.4), "trait": kind})
	if m.has("boss2") and wave == GuardiaoData.WAVES and not endless:
		out.append({"id": m.boss2, "n": 1, "gap": 3.0, "trait": ""})
	return out

static func cost_of(groups: Array) -> float:
	var t := 0.0
	for g in groups:
		if KINDS.has(g.trait):
			t += float(g.n) * maxf(1.0, float(Db.enemies[g.id].cost)) * float(KINDS[g.trait].cost)
	return t

# ---------- vida do monstro ----------
## Chamado por Guardiao._spawn antes de o monstro entrar na lista.
static func on_spawn(g: Guardiao, f: Dictionary) -> void:
	var e: Enemy = f.e
	var tr: String = f.trait
	if e.data.boss:
		f.phase = 0
	if not KINDS.has(tr):
		return
	var k: Dictionary = KINDS[tr]
	e.hp_max *= float(k.get("hp", 1.0))
	e.hp = e.hp_max
	e.speed *= float(k.get("spd", 1.0))
	if k.has("scale"):
		e.sprite.scale *= float(k.scale)
	if k.has("fly"):
		f.fly = k.fly
	if k.get("direct", false):
		_go_direct(g, f, g.routes[f.r][0])
	f.t = 1.0 + 0.37 * float(f.n % 5) # cada um no seu ritmo
	match tr:
		"cristal": f.crust = 6
		"cavador": f.dig_at = 4.0 + float(f.n % 3)
		"velado": e.modulate.a = 0.22

static func _go_direct(g: Guardiao, f: Dictionary, from: Vector2) -> void:
	f.path = PackedVector2Array([from, g.core])
	f.plen = from.distance_to(g.core)
	f.d = 0.0

## Por quadro, antes de andar. Devolve false se o monstro saiu do jogo.
static func tick(g: Guardiao, f: Dictionary, delta: float) -> bool:
	var e: Enemy = f.e
	if f.has("drum"):
		f.drum -= delta
		if f.drum <= 0.0:
			f.erase("drum")
	if f.has("charge"):
		f.charge -= delta
		if f.charge <= 0.0:
			f.erase("charge")
	if f.has("veil_t"):
		f.veil_t -= delta
		e.modulate.a = 0.22
		if f.veil_t <= 0.0:
			f.erase("veil_t")
			e.modulate.a = 1.0
	match String(f.trait):
		"xama":
			f.t -= delta
			if f.t <= 0.0:
				f.t = 2.5
				var healed := 0
				for o in g.foes:
					if o != f and g.live(o) and o.e.hp < o.e.hp_max and o.e.grid_pos.distance_to(e.grid_pos) <= HEAL_R:
						o.e.hp = minf(o.e.hp_max, o.e.hp + o.e.hp_max * 0.08)
						healed += 1
						if g.visual: g.fx.burst(o.e.position + Vector2(0, -16), Color("8ef07a"), 3)
				if g.visual:
					g.fx.ring(e.position, HEAL_R * Iso.HW * 1.4, Color("8ef07a"))
					if healed > 0: g.fx.text(e.position + Vector2(0, -40), "+cura", Color("8ef07a"), 12)
		"necro":
			f.t -= delta
			if f.t <= 0.0 and int(f.get("raised", 0)) < 3:
				f.t = 5.0
				f.raised = int(f.get("raised", 0)) + 1
				summon(g, f, "skeleton", "erguido", 2)
				if g.visual:
					g.fx.ring(e.position, 26.0, Color("b080ff"))
					g.fx.burst(e.position, Color("6a4a9a"), 10)
					Sound.play("dark", "Efeitos", -8.0)
		"tambor":
			f.t -= delta
			if f.t <= 0.0:
				f.t = 1.0
				for o in g.foes:
					if g.live(o) and o.e.grid_pos.distance_to(e.grid_pos) <= DRUM_R:
						o.drum = 1.3
				if g.visual: g.fx.ring(e.position, DRUM_R * Iso.HW * 1.4, Color("ff7050"))
		"sapador":
			if not f.get("used", false):
				var best := Vector2i(-1, -1)
				var bd := SAPPER_R
				for c in g.towers:
					var t: Dictionary = g.towers[c]
					var dist := g.center(c).distance_to(e.grid_pos)
					if t.id != "market" and dist <= bd and float(t.get("off", 0.0)) <= 0.0:
						bd = dist
						best = c
				if best.x >= 0:
					f.used = true
					disable(g, best, OFF_TIME, "fumaca")
					if g.visual:
						g.fx.text(e.position + Vector2(0, -36), "Bomba!", Color("ffb070"), 12)
						Sound.play("boom", "Efeitos", -6.0)
		"cavador":
			if f.has("dug_t"):
				f.dug_t -= delta
				if g.visual and Engine.get_process_frames() % 6 == 0:
					g.fx.burst(e.position, Color("8a6a48"), 1)
				if f.dug_t <= 0.0:
					f.erase("dug_t")
					f.dig_at = f.d + BURROW_EVERY
					e.visible = true
					if g.visual:
						g.fx.burst(e.position, Color("a07a50"), 12)
						g.fx.ring(e.position, 16.0, Color("c89a6a"))
			elif f.d >= float(f.get("dig_at", 999.0)) and e.stun_time <= 0.0:
				f.dug_t = BURROW_TIME
				e.visible = false
				if g.visual:
					g.fx.burst(e.position, Color("a07a50"), 12)
					Sound.play("thud", "Efeitos", -10.0)
		"velado":
			var seen := false
			for c in g.towers:
				var t: Dictionary = g.towers[c]
				if t.id != "market" and GuardiaoData.TOWERS[t.id].get("type", "") == "magic":
					if g.center(c).distance_to(e.grid_pos) <= float(GuardiaoData.tower_stats(t.id, t.level).range):
						seen = true
						break
			if seen != f.get("seen", false):
				f.seen = seen
				e.modulate.a = 1.0 if seen else 0.22
				if seen and g.visual:
					g.fx.ring(e.position + Vector2(0, -14), 18.0, Color("c8a0ff"))
	if e.data.boss and PHASES.has(e.data.id):
		var frac := e.hp / maxf(1.0, e.hp_max)
		var ph := int(f.get("phase", 0))
		if (ph == 0 and frac < 0.66) or (ph == 1 and frac < 0.33):
			f.phase = ph + 1
			_phase(g, f, PHASES[e.data.id][ph])
	return true

static func _phase(g: Guardiao, f: Dictionary, p: Array) -> void:
	var e: Enemy = f.e
	var col := Color("ff6a4a")
	match String(p[1]):
		"charge":
			f.charge = 2.5
		"shield":
			f.shield = int(f.shield) + 6
			col = Color("9ad0ff")
		"freeze":
			_disable_near(g, e.grid_pos, 4.5, 3.5, "gelo")
			col = Color("bfe8ff")
		"roots":
			_disable_near(g, e.grid_pos, 4.5, 3.5, "raizes")
			col = Color("9adf6a")
		"heal":
			e.hp = minf(e.hp_max, e.hp + e.hp_max * 0.18)
			col = Color("8ef07a")
		"bats": summon(g, f, "bat", "erguido", 4)
		"slimes": summon(g, f, "slime", "", 3)
		"spiders": summon(g, f, "spider", "filhote", 5)
		"skeletons": summon(g, f, "skeleton", "erguido", 4)
		"veil":
			f.veil_t = 3.0
			col = Color("c8a0ff")
	if g.visual:
		g.fx.text(e.position + Vector2(0, -90), String(p[0]), col, 16)
		g.fx.ring(e.position, 70.0, col)
		g.fx.ring(e.position, 40.0, col)
		Sound.play("roar", "Efeitos", -4.0)

## Faz n monstros nascerem onde este está, na mesma rota (ou no mesmo voo direto).
static func summon(g: Guardiao, f: Dictionary, id: String, tr: String, n: int) -> void:
	for k in n:
		var s: Dictionary = g._spawn(id, f.r, Db.enemies[id].flying, false, 1.0, tr)
		if f.has("path") and Db.enemies[id].flying:
			s.path = f.path
			s.plen = f.plen
		s.d = maxf(0.0, float(f.d) - 0.35 * k)
		var pts: PackedVector2Array = s.path if s.has("path") else g.routes[s.r]
		s.e.grid_pos = g._along(pts, s.d)
		s.e.position = Iso.to_screen(s.e.grid_pos)
		if g.visual:
			g.fx.burst(s.e.position, Color("d8d0ff"), 4)

## Chamado por Guardiao._killed depois de soltar o corpo.
static func on_death(g: Guardiao, f: Dictionary) -> void:
	if String(f.trait) == "ninhada":
		summon(g, f, "spider", "filhote", 5)
		if g.visual:
			g.fx.burst(f.e.position + Vector2(0, -10), Color("f0e8ff"), 14)

## Torres não miram em monstro enterrado, velado sem torre mágica perto, ou chefe sob o véu.
static func targetable(f: Dictionary) -> bool:
	if f.has("dug_t") or f.has("veil_t"):
		return false
	return String(f.trait) != "velado" or f.get("seen", false)

## Tira da lista os monstros que nenhuma torre pode mirar agora (devolve-os para recolocar depois do turno).
static func hide(g: Guardiao) -> Array:
	var out: Array = []
	for i in range(g.foes.size() - 1, -1, -1):
		if not targetable(g.foes[i]):
			out.append(g.foes[i])
			g.foes.remove_at(i)
	return out

## Filtra um golpe antes de ferir. Devolve false se o golpe não fere nada.
static func filter_hit(g: Guardiao, f: Dictionary, s: Dictionary) -> bool:
	if f.has("dug_t"):
		return false
	if int(f.get("crust", 0)) > 0:
		if s.type == "magic":
			if g.visual and randf() < 0.25:
				g.fx.text(f.e.position + Vector2(0, -34), "imune", Color("8ff0ff"), 12)
			return false
		f.crust -= 1
		if g.visual:
			g.fx.burst(f.e.position + Vector2(0, -18), Color("bff8ff"), 3 if f.crust > 0 else 16)
			if f.crust == 0:
				g.fx.ring(f.e.position + Vector2(0, -14), 24.0, Color("8ff0ff"))
				g.fx.text(f.e.position + Vector2(0, -40), "Casca quebrada!", Color("8ff0ff"), 12)
				Sound.play("crumble", "Efeitos", -8.0)
	return true

## Multiplicador de velocidade de um monstro (tambor, fúria, túnel, investida, clima).
static func speed_mul(g: Guardiao, f: Dictionary) -> float:
	var k := GuardiaoMaps.speed_mul(g, f)
	if f.has("drum"): k *= 1.3
	if f.has("dug_t"): k *= 1.4
	if f.has("charge"): k *= 2.2
	if String(f.trait) == "furioso":
		k *= 1.0 + 0.8 * (1.0 - clampf(f.e.hp / maxf(1.0, f.e.hp_max), 0.0, 1.0))
	return k

# ---------- torres desligadas ----------
static func disable(g: Guardiao, c: Vector2i, secs: float, kind: String) -> void:
	var t: Dictionary = g.towers[c]
	t.off = maxf(float(t.get("off", 0.0)), secs)
	t.off_max = t.off
	t.off_kind = kind
	if t.node:
		t.node.modulate = Color(0.5, 0.5, 0.56) if kind == "fumaca" else (Color(0.7, 0.85, 1.2) if kind == "gelo" else Color(0.65, 0.85, 0.55))
	if g.visual:
		var at := Iso.to_screen(g.center(c))
		g.fx.burst(at + Vector2(0, -30), Color("9a9aa0") if kind == "fumaca" else (Color("dff4ff") if kind == "gelo" else Color("6a9a3a")), 14)

static func _disable_near(g: Guardiao, at: Vector2, r: float, secs: float, kind: String) -> void:
	for c in g.towers:
		if g.towers[c].id != "market" and g.center(c).distance_to(at) <= r:
			disable(g, c, secs, kind)

## Chamado no começo do turno da torre: true enquanto está desligada.
static func tower_off(t: Dictionary, delta: float) -> bool:
	if float(t.get("off", 0.0)) <= 0.0:
		return false
	t.off -= delta
	if t.off <= 0.0:
		t.off = 0.0
		if t.node:
			t.node.modulate = Color.WHITE
		return false
	return true

# ---------- desenho no chão (por baixo dos monstros) ----------
## Altares, lava, rotas dos voadores diretos, auras e montes de terra. Chamado de Guardiao._draw.
static func draw_under(g: Guardiao) -> void:
	var tm := float(Time.get_ticks_msec()) / 1000.0
	# lava viva
	for z in g.map_def.get("zones", []):
		if z[0] != "lava":
			continue
		var r: Rect2i = z[1]
		for x in r.size.x:
			for y in r.size.y:
				var c: Vector2i = r.position + Vector2i(x, y) + Vector2i(Guardiao.PAD, Guardiao.PAD)
				if g.road_cells.has(c):
					continue
				var w := 0.5 + 0.5 * sin(tm * 1.7 + float(c.x) * 0.9 + float(c.y) * 0.6)
				_cell_poly(g, Vector2(c), 0.0, Color(1.0, 0.36 + 0.2 * w, 0.08, 0.55 + 0.2 * w))
				_cell_poly(g, Vector2(c), 0.28, Color(1.0, 0.8, 0.3, 0.25 + 0.25 * w))
	# altares: losango 2x2 com runas que pulsam
	for a in GuardiaoMaps.altar_cells(g):
		var c: Vector2i = a[0]
		var col := Color(GuardiaoMaps.ALTARS[a[1]].color)
		var pulse := 0.55 + 0.45 * sin(tm * 2.4 + float(c.x))
		var gc := Vector2(c)
		var pts := PackedVector2Array([Iso.to_screen(gc + Vector2(0.1, 0.1)), Iso.to_screen(gc + Vector2(1.9, 0.1)), Iso.to_screen(gc + Vector2(1.9, 1.9)), Iso.to_screen(gc + Vector2(0.1, 1.9))])
		g.draw_colored_polygon(pts, Color(col, 0.16 + 0.1 * pulse))
		pts.append(pts[0])
		g.draw_polyline(pts, Color(col, 0.55 + 0.4 * pulse), 2.0)
		var mid := Iso.to_screen(gc + Vector2(1, 1))
		g.draw_set_transform(mid, 0.0, Vector2(1.0, 0.5))
		g.draw_arc(Vector2.ZERO, 22.0, 0, TAU, 24, Color(col, 0.5 + 0.4 * pulse), 1.5)
		for k in 6:
			var ang := tm * 0.6 + k * TAU / 6.0
			g.draw_rect(Rect2(Vector2(cos(ang), sin(ang)) * 22.0 - Vector2(1.5, 1.5), Vector2(3, 3)), Color(col.lightened(0.4), 0.9))
		g.draw_set_transform(Vector2.ZERO)
		# nome e bônus do altar quando o mouse (construindo) ou a torre escolhida está em cima
		if (g.build_id != "" and g.hover == c) or g.selected == c:
			var info: Dictionary = GuardiaoMaps.ALTARS[a[1]]
			var txt := "%s: %s" % [info.name, info.text]
			var font := UITheme.font()
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var at := mid + Vector2(-w / 2.0, 26.0)
			g.draw_rect(Rect2(at + Vector2(-4, -12), Vector2(w + 8, 16)), Color(0.08, 0.06, 0.1, 0.8))
			g.draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col.lightened(0.3))
	# rota dos voadores diretos: tracejado vermelho no chão quando há algum no mapa ou na próxima onda
	var lines := {}
	for f in g.foes:
		if f.has("path") and f.fly:
			lines[f.path[0]] = true
	if lines.is_empty() and g.can_call():
		for grp in g.next_preview():
			if KINDS.has(grp.trait) and KINDS[grp.trait].get("direct", false):
				for r in g.routes:
					lines[r[0]] = true
	for from in lines:
		var a := Iso.to_screen(from)
		var b := Iso.to_screen(g.core)
		var n := int(a.distance_to(b) / 14.0)
		for k in n:
			if (k + int(tm * 6.0)) % 2 == 0:
				g.draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), Color(1.0, 0.35, 0.3, 0.55), 2.0)
	# auras e montes
	for f in g.foes:
		if not g.live(f):
			continue
		var e: Enemy = f.e
		match String(f.trait):
			"xama": _aura(g, e.position, HEAL_R, Color(0.55, 0.95, 0.5, 0.35 + 0.15 * sin(tm * 3.0)))
			"tambor": _aura(g, e.position, DRUM_R * (0.85 + 0.15 * fmod(tm, 1.0)), Color(1.0, 0.45, 0.3, 0.4 * (1.0 - fmod(tm, 1.0))))
			"necro": _aura(g, e.position, 0.9, Color(0.7, 0.5, 1.0, 0.6))
			"cavador":
				if f.has("dug_t"):
					g.draw_set_transform(e.position, 0.0, Vector2(1.0, 0.5))
					g.draw_circle(Vector2.ZERO, 9.0, Color("6a4a30"))
					g.draw_circle(Vector2(0, -3), 6.0, Color("8a6a48"))
					g.draw_set_transform(Vector2.ZERO)
			"cristal":
				if int(f.get("crust", 0)) > 0:
					for k in int(f.crust):
						var ang := tm * 2.0 + k * TAU / 6.0
						var p := e.position + Vector2(0, -22) + Vector2(cos(ang) * 16.0, sin(ang) * 7.0)
						g.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.6, 1.0, 1.0, 0.85))
			"velado":
				if not f.get("seen", false):
					var sh := 0.25 + 0.2 * sin(tm * 5.0 + f.n)
					g.draw_arc(e.position + Vector2(0, -16), 9.0, 0, TAU, 12, Color(0.8, 0.7, 1.0, sh), 1.0)
		if f.has("charge"):
			for k in 3:
				var o := Vector2(-e.facing * (10 + k * 7), -10 - k * 6)
				g.draw_line(e.position + o, e.position + o + Vector2(-e.facing * 12, 0), Color(1, 0.5, 0.3, 0.7), 2.0)
		if f.has("drum") and String(f.trait) != "tambor":
			g.draw_line(e.position + Vector2(-5, -30), e.position + Vector2(5, -30), Color(1, 0.45, 0.3, 0.8), 2.0)

static func _cell_poly(g: Guardiao, c: Vector2, inset: float, col: Color) -> void:
	g.draw_colored_polygon(PackedVector2Array([Iso.to_screen(c + Vector2(inset, inset)), Iso.to_screen(c + Vector2(1.0 - inset, inset)),
		Iso.to_screen(c + Vector2(1.0 - inset, 1.0 - inset)), Iso.to_screen(c + Vector2(inset, 1.0 - inset))]), col)

static func _aura(g: Guardiao, at: Vector2, r: float, col: Color) -> void:
	g.draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	g.draw_arc(Vector2.ZERO, r * Iso.HW * sqrt(2.0), 0, TAU, 40, col, 2.0)
	g.draw_set_transform(Vector2.ZERO)

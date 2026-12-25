## Robô de equilíbrio que, além de construir (o mesmo de guardiao_sim.gd), joga cartas e usa poderes.
## Uso: godot --headless --path . res://tests/guardiao_cartas_sim.tscn -- [fraco,medio,bom|todos] [mapa|todos]
## Variáveis: BARALHO=antigas|novas|misto|lendas  PODERES=fogo,inverno  NIVEL=1..3  SEMCARTAS=1 (só poderes)
extends "res://tests/guardiao_sim.gd"

const DECKS := {
	"antigas": ["flechas", "rio", "furia_torres", "gelo", "bencao", "reparo"],
	"novas": ["raizes", "sobrecarga", "chuva_brasas", "marca", "meteoro", "muralha", "portal", "guardioes"],
	"misto": ["flechas", "rio", "bencao", "raizes", "meteoro", "muralha", "guardioes", "pergaminho"],
	"lendas": ["flechas", "meteoro", "pacto", "eco", "forja", "escudo", "portal", "saque"],
	"tempestade": ["tempestade", "raizes", "marca", "muralha", "chuva_brasas", "sobrecarga", "pergaminho", "rio"],
}
var cards_on := true
var played := {} ## carta -> vezes jogada (resumo no fim)

func _ready() -> void:
	var deck: String = OS.get_environment("BARALHO") if OS.has_environment("BARALHO") else "misto"
	var pw: Array = Array(OS.get_environment("PODERES").split(",")) if OS.has_environment("PODERES") else ["fogo", "inverno"]
	if pw == [""]:
		pw = []
	var lv := int(OS.get_environment("NIVEL")) if OS.has_environment("NIVEL") else 1
	var lvs := {}
	for id in GuardiaoCards.POWERS:
		lvs[id] = lv
	cards_on = not OS.has_environment("SEMCARTAS")
	GuardiaoCards.force = {"deck": DECKS.get(deck, DECKS.misto), "powers": pw, "lv": lvs}
	print("baralho %s · poderes %s nível %d · cartas %s" % [deck, ",".join(pw), lv, "sim" if cards_on else "não"])
	await super()

func _act(g: Guardiao, skill: String, cover: Dictionary, rng: RandomNumberGenerator) -> void:
	super(g, skill, cover, rng)
	if not g.result.is_empty() or g.foes.is_empty():
		return
	if skill == "fraco" and rng.randf() < 0.6:
		return # o jogador fraco esquece as cartas e os poderes boa parte do tempo
	var alive: Array = g.foes.filter(func(f): return g.live(f))
	if alive.is_empty():
		return
	var crowd := _crowd(g, alive, 2.5)
	var front: Dictionary = alive[0]
	var boss := false
	for f in alive:
		if f.k > front.k: front = f
		boss = boss or f.e.data.boss
	var near_core := alive.filter(func(f): return f.e.grid_pos.distance_to(g.core) <= 7.0).size()
	if cards_on:
		_play_cards(g, alive, crowd, front, boss, near_core)
	_use_powers(g, alive, crowd, front, boss, near_core)

## Ponto com mais monstros num raio, e quantos.
func _crowd(g: Guardiao, alive: Array, r: float) -> Array:
	var best: Vector2 = alive[0].e.grid_pos
	var bn := 0
	for f in alive:
		var n := 0
		for o in alive:
			if o.e.grid_pos.distance_to(f.e.grid_pos) <= r:
				n += 1
		if n > bn or (n == bn and f.k > 0.0):
			bn = n
			best = f.e.grid_pos
	return [best, bn]

func _ahead(g: Guardiao, front: Dictionary) -> Vector2:
	return g._along(g.routes[front.r], minf(g.route_len[front.r] - 2.5, front.d + 2.0))

func _play_cards(g: Guardiao, alive: Array, crowd: Array, front: Dictionary, boss: bool, near_core: int) -> void:
	var n := alive.size()
	for i in g.hand.size():
		if not g.can_play(i):
			continue
		var id: String = g.hand[i]
		var at := Vector2.INF
		var go := false
		match id:
			"raizes", "chuva_brasas", "marca", "meteoro", "portal":
				go = crowd[1] >= 4 or (boss and front.k > 0.5)
				at = crowd[0]
			"muralha", "guardioes":
				go = n >= 5 or front.k > 0.75
				at = _ahead(g, front)
			"sobrecarga":
				go = n >= 3
				var best := Vector2i(-1, -1)
				for c in g.towers:
					if g.towers[c].id != "market" and (best.x < 0 or g.towers[c].dmg > g.towers[best].dmg):
						best = c
				at = g.center(best) if best.x >= 0 else Vector2.INF
				go = go and best.x >= 0
			"flechas", "tempestade", "pacto": go = n >= 8 or boss
			"rio": go = near_core >= 3
			"furia_torres", "bencao", "forja", "gelo": go = n >= 6 or boss
			"reparo": go = g.lives <= g.lives_max - 2
			"escudo": go = near_core >= 4 or (boss and front.k > 0.8)
			"saque": go = g.wave <= 9 and g.lives >= g.lives_max - 1
			"pergaminho": go = g.hand.size() <= 3
			"eco": go = n >= 6
		if go and g.play_card(i, at):
			played[id] = int(played.get(id, 0)) + 1
			return

func _use_powers(g: Guardiao, alive: Array, crowd: Array, front: Dictionary, boss: bool, near_core: int) -> void:
	var m := g.magic
	for i in m.powers.size():
		var p: Dictionary = m.powers[i]
		if p.cd > 0.0:
			continue
		var at := Vector2.INF
		var go := false
		match p.id:
			"fogo", "inverno":
				go = crowd[1] >= 4 or (boss and front.k > 0.5)
				at = crowd[0]
			"raio":
				var best: Dictionary = alive[0]
				for f in alive:
					if f.e.hp > best.e.hp: best = f
				go = best.e.hp > 150.0 or boss
				at = best.e.grid_pos
			"grito": go = near_core >= 3
			"martelo": go = alive.size() >= 6 or boss
			"milicia":
				go = alive.size() >= 4
				at = _ahead(g, front)
		if go and m.cast_power(i, at):
			played["poder " + p.id] = int(played.get("poder " + p.id, 0)) + 1

func _exit_tree() -> void:
	var keys := played.keys()
	keys.sort_custom(func(a, b): return played[a] > played[b])
	print("usos: ", ", ".join(keys.map(func(k): return "%s %d" % [k, played[k]])))

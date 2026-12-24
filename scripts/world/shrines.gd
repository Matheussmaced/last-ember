## Enredo "A Última Brasa" (0.8): seis santuários apagados, um em cada região, e os sonhos da Brasa.
## O explorador desperta um santuário (E), derrota os guardiões que surgem e o acende (E de novo).
## Cada santuário aceso dá um bônus permanente. Com os seis acesos, vencer a noite 50 leva a Brasa ao Farol.
class_name Shrines
extends Node

## Regiões de MapGenerator.REGIONS que guardam um santuário (a do vale inicial fica de fora).
const REGIONS := [1, 3, 4, 5, 6, 8]
## [nome, texto do bônus, efeito de talento, valor]
const BONUS := [
	["Chama da Floresta", "+8% de coleta", "gather", 0.08],
	["Chama do Ferro", "+10% de vida das construções", "building_hp", 0.10],
	["Chama do Pântano", "+6% de dano das torres", "tower_dmg", 0.06],
	["Chama das Dunas", "+10% de recompensa das noites", "reward", 0.10],
	["Chama do Gelo", "+15% de vida das muralhas", "wall_hp", 0.15],
	["Chama Profana", "+3% de crítico dos heróis", "crit", 0.03],
]
const CAMP := 1000 ## guardiões do santuário i usam camp = CAMP + i
const FINAL_WAVE := 50
## Um sonho a cada 5 noites vencidas (o primeiro logo depois da 5ª).
const DREAMS := [
	"A fogueira do Centro estala e fala: \"Sou a última brasa de um reino que a Noite engoliu. Enquanto eu queimar, ela não vence.\"",
	"\"Antes da Noite, seis chamas guardavam as terras. Apagaram-se uma a uma. Os santuários ainda estão lá, frios, esperando quem os acenda.\"",
	"\"Os monstros não odeiam vocês. Têm fome de luz. Cada vila acesa é um farol para eles, e um aviso.\"",
	"\"Os que vestem a marca dourada carregam brasas roubadas. Derrube-os e elas voltam para nós.\"",
	"\"Além das Terras Profanas há um farol de pedra negra. Era ali que o reino acendia a chama que afastava a Noite.\"",
	"\"Os chefes eram guardiões, como as seis chamas. A Noite os vestiu de sombra. Por isso voltam, sempre mais fortes.\"",
	"\"Se as seis chamas arderem juntas, eu terei força para a viagem. Leve-me ao Farol quando a quinquagésima noite cair.\"",
	"\"Sinto o calor das chamas que você acendeu. Falta pouco. A Noite também sente, e está com medo.\"",
	"\"Quando o Farol acender, a Noite recua. Não para sempre, nada é para sempre. Mas o bastante para uma vila virar um reino.\"",
	"\"Obrigada, vigia. Seja qual for o fim, a brasa não se apagou com você de guarda.\"",
]

var world: World
var cells: Array[Vector2i] = []
var sprites: Array[Sprite2D] = []
var lights: Array = []
var awake: Array = [] ## santuários com guardiões soltos (não vai para o save: recarregar volta ao estado anterior)

func setup(w: World) -> void:
	world = w
	for k in REGIONS.size():
		var r: Dictionary = MapGenerator.REGIONS[REGIONS[k]]
		var c := world.free_near(Vector2i(r.at) + Vector2i(4, 3))
		cells.append(c)
		var s := Sprite2D.new()
		Db.dress(s, "pillar")
		s.scale = Vector2(1.35, 1.35) # maior que as colunas comuns, para chamar a atenção
		s.position = Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5))
		world.entities.add_child(s)
		world.block_prop(c, true)
		sprites.append(s)
		lights.append(null)
	refresh()

static func is_lit(k: int) -> bool:
	return k in Game.shrines

## Soma dos bônus dos santuários acesos para um efeito de talento.
static func bonus(effect: String) -> float:
	var sum := 0.0
	for k in Game.shrines:
		if k >= 0 and k < BONUS.size() and BONUS[k][2] == effect:
			sum += float(BONUS[k][3])
	return sum

func refresh() -> void:
	for k in sprites.size():
		var lit := is_lit(k)
		sprites[k].modulate = Color.WHITE if lit else Color(0.36, 0.42, 0.58)
		if lit and lights[k] == null:
			var l := PointLight2D.new()
			l.texture = Db.tex("light")
			l.color = Color(1.0, 0.62, 0.25)
			l.energy = 0.9
			l.texture_scale = 2.4
			l.position = Vector2(0, -34)
			sprites[k].add_child(l)
			var fire := Sprite2D.new()
			Db.dress(fire, "campfire")
			fire.scale = Vector2(0.55, 0.55)
			fire.position = Vector2(0, -44)
			sprites[k].add_child(fire)
			lights[k] = l

func nearby(g: Vector2, dist := 2.6) -> int:
	for k in cells.size():
		if g.distance_to(Vector2(cells[k]) + Vector2(0.5, 0.5)) < dist:
			return k
	return -1

func guards_left(k: int) -> int:
	return world.exploration.guards_left(CAMP + k)

## Texto da dica perto do santuário.
func hint(k: int) -> String:
	var name: String = BONUS[k][0]
	if is_lit(k):
		return "%s: acesa (%s)" % [name, BONUS[k][1]]
	if k in awake:
		var left := guards_left(k)
		return "%s: %s" % [name, "derrote %d guardiões" % left if left > 0 else "E para acender"]
	return "%s (apagada): E para despertar os guardiões" % name

## E perto do santuário: desperta os guardiões e, sem eles, acende.
func use(k: int) -> void:
	if is_lit(k):
		Events.message.emit("%s já arde: %s." % [BONUS[k][0], BONUS[k][1]])
		return
	if not k in awake:
		awake.append(k)
		var level := int(MapGenerator.REGIONS[REGIONS[k]].level)
		var pool: Array = Db.enemies.keys().filter(func(id): return not Db.enemies[id].boss and Db.enemies[id].min_wave <= 4 + level * 4)
		pool.sort()
		for i in 3 + level:
			var id: String = pool[(k * 7 + i * 3) % pool.size()]
			var at := Vector2(world.free_near(cells[k] + Vector2i(Vector2.from_angle(i * 2.1) * 2.6))) + Vector2(0.5, 0.5)
			var e := world.enemies.spawn(id, at, 1.3 + 0.25 * level, 1.1 + 0.15 * level)
			e.camp = CAMP + k
			e.home = at
		Sound.play("roar")
		Events.message.emit("A chama desperta guardiões! Chame os heróis (R).")
		return
	var left := guards_left(k)
	if left > 0:
		Sound.play("error")
		Events.message.emit("Derrote os guardiões primeiro (%d)" % left)
		return
	Game.shrines.append(k)
	awake.erase(k)
	refresh()
	Sound.play("upgrade")
	world.fx.burst(sprites[k].position + Vector2(0, -30), Color("ffb040"), 40)
	world.fx.ring(sprites[k].position, 70.0, Color("ffb040"))
	Game.stats.gain_xp(150)
	Events.message.emit("%s acesa! %s. (%d de 6)" % [BONUS[k][0], BONUS[k][1], Game.shrines.size()])
	Game.check_milestones()

## Sonho liberado nesta vitória, ou -1. A vitória da onda 5k libera o sonho k-1.
static func dream_for(won_wave: int) -> int:
	if won_wave % 5 != 0:
		return -1
	var k := won_wave / 5 - 1
	if k < 0 or k >= DREAMS.size() or k in Game.dreams:
		return -1
	Game.dreams.append(k)
	return k

## A Brasa chega ao Farol: os seis acesos e a noite 50 vencida.
static func finale_ready() -> bool:
	return Game.shrines.size() >= REGIONS.size() and Game.best_wave >= FINAL_WAVE and not "finale" in Game.milestones

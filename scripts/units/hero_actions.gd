## Atividades do herói fora do combate: pescar, sentar, acampar e conversar.
class_name HeroActions
extends Node2D

const CAMP_COST := {"wood": 10}
const SAFE := 9.0 ## distância mínima de monstros para descansar
const RESTED_TIME := 180.0
const BITE_WINDOW := 1.4
var world: World
var mode := "" ## "", "sit", "fish"
var time := 0.0
var bite_at := 0.0
var biting := false
var spot := Vector2.ZERO ## boia, em coordenadas de tela
var flying: Array = [] ## peixes saltando da água para o herói
var camp_cell := Vector2i(-1, -1)
var camp_props: Array[Sprite2D] = []
var last_hp := 0.0
var visible_line := false

func _ready() -> void:
	z_index = 30

func hero() -> Unit:
	return world.units.hero

func stop() -> void:
	mode = ""
	biting = false
	var h := hero()
	if h.pose in ["sit", "fish"]:
		h.pose = ""

func tick(delta: float) -> void:
	var h := hero()
	h.rested = maxf(0.0, h.rested - delta)
	for f in flying:
		f.t += delta * 2.0
		if f.t >= 1.0:
			world.fx.text(h.position + Vector2(0, -50), f.text, Color("9be8ff"))
			Sound.at("drop", h.position)
	flying = flying.filter(func(f): return f.t < 1.0)
	if mode == "":
		last_hp = h.hp
		return
	time += delta
	# andar, lutar, levar dano ou receber ordem interrompe
	if not h.alive or h.moving or h.job != Unit.Job.IDLE or h.strike > 0.0 or h.hp < last_hp - 0.5:
		stop()
		return
	if mode == "sit":
		_rest(h, delta)
	elif mode == "fish":
		_fish(h, delta)
	last_hp = h.hp

# ---------- sentar e acampar ----------
func sit() -> String:
	if mode == "sit":
		stop()
		return ""
	var h := hero()
	if not h.alive:
		return ""
	h.clear_orders()
	mode = "sit"
	time = 0.0
	h.pose = "sit"
	h.moving = false
	last_hp = h.hp
	return ""

func danger() -> bool:
	return world.enemies.nearest(hero().grid_pos, SAFE) != null

func by_fire() -> bool:
	return camp_cell.x >= 0 and hero().grid_pos.distance_to(Vector2(camp_cell)) < 3.6

func _rest(h: Unit, delta: float) -> void:
	var fire := by_fire() and not danger()
	h.heal((14.0 if fire else 4.0) * delta)
	if fire:
		for u in world.units.in_radius(h.grid_pos, 4.0):
			if u != h:
				u.heal(8.0 * delta)
	if fire and time > 6.0 and h.rested < RESTED_TIME - 1.0:
		if h.rested <= 0.0:
			Events.message.emit("Descansado: +10% de dano e de velocidade por 3 minutos.")
			Sound.play("level")
		h.rested = RESTED_TIME

## Arma a barraca ao lado do herói, ou desmonta se já estiver junto dela.
func camp() -> String:
	var h := hero()
	if not h.alive:
		return ""
	if by_fire():
		_pack()
		Game.stock.add("wood", 5)
		Sound.play("place")
		return ""
	if danger():
		return "Perigo por perto: afaste-se dos monstros para acampar."
	if h.grid_pos.distance_to(world.villages.nearest(h.grid_pos).center()) < 7.0:
		return "Aqui já é a praça da vila. Acampe mais longe."
	if not Game.stock.can_pay(CAMP_COST):
		return "Falta: " + Game.stock.missing_text(CAMP_COST)
	var base := h.cell()
	for o in [Vector2i(-2, -1), Vector2i(1, -2), Vector2i(-2, 1), Vector2i(2, -1), Vector2i(0, -3)]:
		if _clear(base + o):
			Game.stock.pay(CAMP_COST)
			place_camp(base + o)
			Sound.play("place")
			stop()
			sit()
			return ""
	return "Não há espaço para a barraca aqui."

func _clear(c: Vector2i) -> bool:
	for y in 3:
		for x in 2:
			var q := c + Vector2i(x, y)
			if not MapGenerator.inside(q) or world.is_solid(q) or world.map.tile(q) == MapGenerator.T.WATER or world.buildings.occupied.has(q):
				return false
	return true

func place_camp(c: Vector2i) -> void:
	_pack()
	camp_cell = c
	for p in [["tent", Vector2(0.8, 0.8)], ["campfire", Vector2(1.6, 2.4)]]:
		var s := Sprite2D.new()
		Db.dress(s, p[0])
		s.position = Iso.to_screen(Vector2(c) + p[1])
		world.entities.add_child(s)
		camp_props.append(s)
	for q in _camp_cells():
		world.block_prop(q, true)
	var l := PointLight2D.new()
	l.texture = Db.tex("light")
	l.color = Color(1.0, 0.66, 0.3)
	l.texture_scale = 2.2
	l.position = Vector2(0, -8)
	camp_props[1].add_child(l)

func _camp_cells() -> Array[Vector2i]:
	return [camp_cell, camp_cell + Vector2i(1, 0), camp_cell + Vector2i(0, 1), camp_cell + Vector2i(1, 1), camp_cell + Vector2i(1, 2)]

func _pack() -> void:
	if camp_cell.x >= 0:
		for q in _camp_cells():
			world.block_prop(q, false)
	for s in camp_props:
		s.queue_free()
	camp_props.clear()
	camp_cell = Vector2i(-1, -1)

# ---------- pescar ----------
func water_near(reach := 2.6) -> Vector2i:
	var h := hero()
	var best := Vector2i(-1, -1)
	var bd := 99.0
	var c := h.cell()
	for y in range(-3, 4):
		for x in range(-3, 4):
			var q := c + Vector2i(x, y)
			if MapGenerator.inside(q) and world.map.tile(q) == MapGenerator.T.WATER:
				var to := Vector2(q) + Vector2(0.5, 0.5) - h.grid_pos
				var d := to.length()
				if d <= reach:
					# prefere a água para onde o herói olha
					if h.aim != Vector2.ZERO:
						d -= 0.6 * to.normalized().dot(h.aim.normalized())
					if d < bd:
						bd = d
						best = q
	return best

func fish() -> String:
	var q := water_near()
	if q.x < 0:
		return "Chegue perto da água para pescar."
	var h := hero()
	h.clear_orders()
	var at := Vector2(q) + Vector2(0.5, 0.5)
	var to := (at - h.grid_pos).normalized()
	var far := Vector2i(at + to * 1.3)
	if MapGenerator.inside(far) and world.map.tile(far) == MapGenerator.T.WATER:
		at += to * 1.3
	spot = Iso.to_screen(at)
	h.face(to)
	mode = "fish"
	h.pose = "fish"
	h.moving = false
	last_hp = h.hp
	_cast()
	return ""

func _cast() -> void:
	time = 0.0
	biting = false
	bite_at = randf_range(2.6, 6.5)
	hero().cast = 0.0
	Sound.play("cast")

func _fish(h: Unit, delta: float) -> void:
	h.cast = minf(1.0, h.cast + delta * 2.6)
	if not biting and time >= bite_at:
		biting = true
		Sound.play("splash")
		world.fx.text(h.position + Vector2(0, -52), "!", Color("ffe27a"))
	elif biting and time > bite_at + BITE_WINDOW:
		world.fx.text(h.position + Vector2(0, -52), "Escapou...", Color("c8d0dc"))
		_cast()

## Puxa a linha. Só pega na hora em que a boia afunda.
func reel() -> void:
	if not biting:
		world.fx.text(hero().position + Vector2(0, -52), "Cedo demais", Color("c8d0dc"))
		_cast()
		return
	var roll := randf()
	var icon := "icon_fish"
	var text := ""
	if roll < 0.08:
		icon = "icon_gold"
		var g := randi_range(12, 30)
		Game.stock.add("gold", g)
		text = "+%d Ouro!" % g
	else:
		var big := roll > 0.9
		var n := randi_range(6, 12) + mini(8, Game.fish_caught / 5)
		if big:
			n *= 2
		Game.stock.add("food", n)
		text = ("Peixão! " if big else "") + "+%d Comida" % n
	Game.fish_caught += 1
	Game.stats.gain_xp(6)
	Events.progress.emit("fish", 1)
	Game.check_milestones()
	flying.append({"t": 0.0, "from": spot, "icon": icon, "text": text})
	world.fx.burst(spot, Color("bfe6ff"), 12)
	Sound.play("splash")
	_cast()

# ---------- conversar ----------
func talk_target() -> Unit:
	var h := hero()
	var best: Unit = null
	var bd := 2.4
	for u in world.units.in_radius(h.grid_pos, 2.4):
		if u.data.civilian and not u.is_hero and u.sheltered_in == null:
			var d: float = u.grid_pos.distance_to(h.grid_pos)
			if h.aim != Vector2.ZERO:
				d -= 0.8 * (u.grid_pos - h.grid_pos).normalized().dot(h.aim.normalized())
			if d < bd:
				bd = d
				best = u
	return best

func talk(u: Unit) -> void:
	var h := hero()
	u.face(h.grid_pos - u.grid_pos)
	h.face(u.grid_pos - h.grid_pos)
	u.pose = "wave"
	u.pose_time = 0.0
	Sound.play("talk")
	world.fx.say(u, world.life.line_for(u))
	if u.cheer <= 0.0:
		u.village.goodwill = minf(12.0, u.village.goodwill + 2.0)
		Game.stats.gain_xp(2)
		Events.progress.emit("talk", 1)
	u.cheer = 120.0

## Tecla E: faz o que estiver mais à mão.
func interact() -> void:
	var h := hero()
	if h == null or not h.alive:
		return
	if mode == "fish":
		reel()
		return
	var i := world.exploration.nearby_poi(h.grid_pos)
	if i >= 0:
		world.exploration.claim(i)
		return
	var s := world.shrines.nearby(h.grid_pos) if world.shrines else -1
	if s >= 0:
		world.shrines.use(s)
		return
	var u := talk_target()
	if u:
		talk(u)
	elif by_fire():
		sit()
	elif water_near().x >= 0:
		fish()

func hint() -> String:
	if mode == "fish":
		return "E: puxar agora!" if biting else "Pescando... espere a boia afundar"
	if mode == "sit":
		return "Descansando junto à fogueira" if by_fire() and not danger() else "Descansando (X levanta)"
	var u := talk_target()
	if u:
		return "E: conversar com %s" % u.nick
	if by_fire():
		return "E: descansar    G: desmontar a barraca"
	if water_near().x >= 0:
		return "E: pescar"
	return ""

func _process(_delta: float) -> void:
	if mode == "fish" or not flying.is_empty() or visible_line:
		queue_redraw()

func _draw() -> void:
	visible_line = mode == "fish" or not flying.is_empty()
	var h := hero()
	if mode == "fish":
		var rod := h.tool
		var tip: Vector2 = h.position + h.sprite.position + rod.position + (Vector2(rod.offset.x + 28.0, rod.offset.y + 2.0) * rod.scale).rotated(rod.rotation)
		var k := clampf(h.cast * 1.2, 0.0, 1.0)
		var at := tip.lerp(spot, k) + Vector2(0, -26.0 * sin(k * PI))
		if k >= 1.0:
			at.y += 3.0 + sin(time * 22.0) * 1.5 if biting else sin(time * 2.6) * 1.2
			var r := fmod(time, 1.6) / 1.6
			draw_set_transform(spot + Vector2(0, 3), 0.0, Vector2(1, 0.5))
			draw_arc(Vector2.ZERO, 3.0 + r * (16.0 if biting else 8.0), 0, TAU, 20, Color(0.85, 0.95, 1.0, 0.6 * (1.0 - r)), 1.5)
			draw_set_transform(Vector2.ZERO)
		var mid := (tip + at) / 2.0 + Vector2(0, 2.0 if biting else 9.0)
		var pts := PackedVector2Array()
		for q in 9:
			var t := q / 8.0
			pts.append(tip.lerp(mid, t).lerp(mid.lerp(at, t), t))
		draw_polyline(pts, Color(0.95, 0.95, 1.0, 0.8), 1.0)
		draw_texture(Db.tex("bobber"), (at - Vector2(3, 5)).round())
	for f in flying:
		var p: Vector2 = f.from.lerp(h.position + Vector2(0, -16), f.t) + Vector2(0, -50.0 * sin(f.t * PI))
		draw_texture(Db.tex(f.icon), (p - Vector2(8, 6)).round())

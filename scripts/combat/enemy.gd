class_name Enemy
extends Node2D

var data: EnemyData
var village: Village
## Índice do local que guarda, ou -1 para invasores noturnos.
var camp := -1
var home := Vector2.ZERO
var grid_pos := Vector2.ZERO
var hp := 1.0
var hp_max := 1.0
var dmg := 1.0
var speed := 1.0
var armor := 0.0
var alive := false
var small := false
var slow_time := 0.0
var slow_factor := 0.0
var stun_time := 0.0
var burn := 0.0 ## dano por segundo enquanto pega fogo
var burn_time := 0.0
var buff := 0.0
var cooldown := 0.0
var think := 0.0
var prey: Unit
var prey_building: Building
var facing := 1.0
var anim := 0.0
var strike := 0.0
var moving := false
var variant := 0
var sprite: Sprite2D
var phase := 0.0
var gait := 0.0
var squeeze := false ## atravessando uma obra por falta de caminho
var lean := 0.0
var last_pos := Vector2.INF
## Contra uma presa que não perde vida (curada, inalcançável), o monstro desiste e volta para as construções.
var stuck_t := 0.0
var stuck_hp := 0.0
var shun_t := 0.0
## Folhas animadas do pacote "mundo vivo": andar (e, nos chefes, golpe). Vazio = desenho antigo.
var walk_sheet := ""
var attack_sheet := ""
var step_len := 29.0
var walk_k := 0.0
## Elite "Marcado pela Brasa" (0.8): mais vida, contorno dourado e loot melhor.
var elite := false
const ELITE_HP := 3.5
const ELITE_TINT := Color(1.35, 1.08, 0.55)

func make_elite() -> void:
	elite = true
	hp_max *= ELITE_HP
	hp = hp_max
	sprite.self_modulate = ELITE_TINT
	queue_redraw()
var play_t := -1.0
static var _pick := 0

func _init() -> void:
	sprite = Sprite2D.new()
	add_child(sprite)

func spawn(d: EnemyData, at: Vector2, hp_mult := 1.0, dmg_mult := 1.0, speed_mult := 1.0, extra_armor := 0.0, is_small := false) -> void:
	data = d
	elite = false
	if sprite:
		sprite.self_modulate = Color.WHITE
	small = is_small
	grid_pos = at
	home = at
	camp = -1
	village = null
	hp_max = d.hp * hp_mult * (0.4 if small else 1.0)
	hp = hp_max
	dmg = d.damage * dmg_mult * (0.5 if small else 1.0)
	speed = d.speed * speed_mult
	armor = d.armor + extra_armor
	alive = true
	slow_time = 0.0
	stun_time = 0.0
	burn_time = 0.0
	burn = 0.0
	buff = 0.0
	cooldown = 0.0
	strike = 0.0
	think = randf() * 0.3
	stuck_t = 0.0
	shun_t = 0.0
	prey = null
	prey_building = null
	anim = randf() * 5.0
	var info: Dictionary = Db.sprites[d.id]
	sprite.texture = Db.tex("units/" + d.id)
	sprite.hframes = int(info.frames)
	variant = randi() % int(info.frames)
	sprite.frame = variant
	last_pos = Vector2.INF
	gait = 0.0
	sprite.material = null
	if walks():
		sprite.material = Db.body_material(d.id, d.id in ["dark_mage", "lich"])
		sprite.material.set_shader_parameter("column", float(variant))
		sprite.material.set_shader_parameter("rig", Db.rig(d.id, variant))
		sprite.material.set_shader_parameter("stride", clampf(info.h / 15.0, 2.5, 6.0))
	sprite.offset = Vector2(0, -int(info.h) / 2.0 + 3)
	sprite.scale = Vector2.ONE * (0.65 if small else 1.0)
	sprite.modulate = Color.WHITE
	sprite.rotation = 0.0
	_use_sheet(d)
	position = Iso.to_screen(grid_pos)
	visible = true
	queue_redraw()

## Bípedes usam o corpo articulado; os demais têm movimento próprio.
func walks() -> bool:
	return not data.flying and not data.cycles and data.id != "slime"

## Raio do corpo, em células.
func reach() -> float:
	return 1.0 if data.boss else 0.25

func height() -> float:
	return 26.0 if data.flying else 0.0

func is_prey_valid() -> bool:
	return is_instance_valid(prey) and prey.alive and prey.sheltered_in == null

func take_damage(amount: float, type: String, pierce := false) -> bool:
	if not alive:
		return false
	var final := amount
	if type == "magic":
		final *= 1.0 - data.magic_resist
	elif not pierce:
		final = maxf(amount * 0.25, amount - armor - Versus.armor_bonus(self))
	hp -= final
	if Versus.active:
		Versus.damage_number(position + Vector2(0, -24 - height()), final, false)
	sprite.modulate = Color(2.2, 1.3, 1.3)
	queue_redraw()
	return hp <= 0.0

func animate(delta: float) -> void:
	if sprite.modulate != Color.WHITE:
		sprite.modulate = sprite.modulate.lerp(Color.WHITE, minf(1.0, delta * 9.0))
	anim += delta
	strike = maxf(0.0, strike - delta)
	sprite.flip_h = facing < 0.0
	if walk_sheet != "":
		if strike > 0.0 and attack_sheet != "" and play_t < 0.0 and strike > 0.25:
			play_t = 10.0
		_animate_sheet(delta)
		var off2 := Vector2(0, -height() + (sin(anim * 4.0) * 4.0 if data.flying else 0.0))
		if strike > 0.0 and attack_sheet == "":
			off2.x += sin((1.0 - strike / 0.3) * PI) * 8.0 * facing * (1.0 if data.projectile == "" else -0.4)
		sprite.position = off2.round()
		sprite.rotation = 0.0
		return
	var off := Vector2(0, -height())
	var rot := 0.0
	if data.flying:
		off.y += sin(anim * 4.0) * 4.0
	if data.cycles:
		sprite.frame = int(anim * (9.0 if data.flying else (7.0 if moving else 0.0))) % sprite.hframes
	if strike > 0.0:
		off.x += sin((1.0 - strike / 0.3) * PI) * 8.0 * facing * (1.0 if data.projectile == "" else -0.4)
	elif data.id == "slime":
		var q := absf(sin(anim * 5.0))
		off.y -= q * (7.0 if moving else 1.0)
		sprite.scale = Vector2(1.08 - q * 0.14, 0.9 + q * 0.16) * (0.65 if small else 1.0)
	elif moving and not walks():
		off.y -= absf(sin(anim * 10.0)) * 1.5
	if walks():
		off.x = 0.0
		_walk(delta)
	sprite.position = off.round()
	sprite.rotation = rot

func _draw() -> void:
	if not alive:
		return
	var wide := float(Db.sprites[data.id].w) * 0.24 * (0.65 if small else 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, wide, Color(0.07, 0.05, 0.12, 0.35))
	if elite:
		draw_arc(Vector2.ZERO, wide + 3.0, 0, TAU, 28, Color(1.0, 0.75, 0.25, 0.85), 2.0)
	draw_set_transform(Vector2.ZERO)
	if hp < hp_max:
		var w := 56.0 if data.boss else 24.0
		var top := float(Db.units_anim[walk_sheet].y) if walk_sheet != "" else float(Db.sprites[data.id].h)
		var y := -top * sprite.scale.y - height() - 4.0
		draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 5), Color("1d1622"))
		draw_rect(Rect2(-w / 2, y, w * clampf(hp / hp_max, 0.0, 1.0), 3), Color("e0483c"))

func _walk(delta: float) -> void:
	var walked := 0.0 if last_pos == Vector2.INF else position.distance_to(last_pos)
	last_pos = position
	gait = move_toward(gait, 1.0 if moving else 0.0, delta * 6.0)
	var length := 60.0 if data.boss else (34.0 if data.id == "golem" else 25.0)
	phase = fposmod(phase + minf(walked, 20.0) * TAU / length, TAU)
	# mortos-vivos e gigantes balançam mais; os ágeis inclinam para a frente
	var sway: float = {"zombie": 2.2, "golem": 1.8, "orc": 1.4}.get(data.id, 2.5 if data.boss else 0.7)
	var want := (1.4 + sin(phase) * sway) * gait
	var bob := absf(sin(phase)) * 1.5 * gait if moving else 0.5 + 0.5 * sin(anim * 1.9)
	if strike > 0.0:
		var k := 1.0 - strike / 0.3
		want = lerpf(-3.0, 6.0, smoothstep(0.1, 0.5, k)) * (1.0 - smoothstep(0.7, 1.0, k)) * (1.0 if data.projectile == "" else -0.5)
		lean = want
	lean = lerpf(lean, want, minf(1.0, delta * 12.0))
	var m: ShaderMaterial = sprite.material
	m.set_shader_parameter("phase", phase)
	m.set_shader_parameter("gait", gait)
	m.set_shader_parameter("lean", lean)
	m.set_shader_parameter("bob", bob)

## Troca o desenho antigo pela folha animada, quando existe. Os monstros comuns sorteiam uma das duas variantes.
func _use_sheet(d: EnemyData) -> void:
	walk_sheet = ""
	attack_sheet = ""
	play_t = -1.0
	# sorteio próprio, sem mexer no gerador do jogo (as noites dos testes são reprodutíveis)
	_pick += 1
	var id := "%s_%d_walk" % [d.id, (_pick * 7 + get_instance_id()) % 2 + 1]
	if not Db.units_anim.has(id):
		id = d.id + "_walk"
	if not Db.units_anim.has(id):
		sprite.centered = true
		sprite.vframes = 1
		return
	walk_sheet = id
	if Db.units_anim.has(d.id + "_attack"):
		attack_sheet = d.id + "_attack"
	step_len = 55.0 if d.id in ["black_knight", "dragon"] else (45.0 if d.boss else 29.0)
	walk_k = float((_pick * 13) % 24)
	sprite.material = null
	_sheet_frame(walk_sheet, int(Db.units_anim[id].idle))

func _sheet_frame(id: String, f: int) -> void:
	var info: Dictionary = Db.units_anim[id]
	var path := "anim/units/" + id
	if sprite.texture != Db.tex(path):
		sprite.texture = Db.tex(path)
		sprite.hframes = 6
		sprite.vframes = 4
		sprite.centered = false
	# virado, o Godot espelha dentro do mesmo retângulo: a âncora passa de x para w - x
	sprite.offset = -Vector2(float(info.w) - float(info.x) if sprite.flip_h else float(info.x), info.y)
	sprite.frame = f

## Andar ligado à distância percorrida; o golpe do chefe usa a folha própria (o acerto fica no quadro 12).
func _animate_sheet(delta: float) -> void:
	var walked := 0.0 if last_pos == Vector2.INF else minf(position.distance_to(last_pos), 20.0)
	last_pos = position
	var k := (0.65 if small else 1.0) * 0.5
	sprite.scale = Vector2(k, k)
	if attack_sheet != "" and play_t >= 0.0:
		play_t += delta * 19.0
		if play_t < 24.0:
			_sheet_frame(attack_sheet, int(play_t))
			return
		play_t = -1.0
	if data.flying:
		walk_k = fposmod(walk_k + delta * 12.0, 24.0)
	elif moving:
		walk_k = fposmod(walk_k + walked * 24.0 / step_len, 24.0)
	else:
		walk_k = float(Db.units_anim[walk_sheet].idle)
	_sheet_frame(walk_sheet, int(walk_k))

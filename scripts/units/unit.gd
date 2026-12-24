## Unidade do jogador: herói, morador ou tropa. Guarda estado e animação; as decisões ficam no UnitManager.
class_name Unit
extends Node2D

enum Job { IDLE, MOVE, GATHER, FARM, BUILD, ATTACK, GUARD_MOVE, SHELTER }
## Um desenho estável por direção; o movimento vem do corpo articulado (body.gdshader).
const FRAMES := {
	"explorer": {"idle": [0], "back": 1},
	"guerreiro": {"idle": [0], "back": 5, "mirror": true, "weapon": "sword"},
	"guerreira": {"idle": [3], "back": 2, "weapon": "sword"},
	"arqueiro": {"idle": [1], "back": 5, "attack": [8, 6]},
	"mago": {"idle": [1], "back": 2, "attack": [8, 7], "robe": true},
	"sacerdote": {"idle": [0], "back": 5, "attack": [8, 6], "robe": true},
	"assassino": {"idle": [0], "back": 7, "weapon": "dagger"},
	"campones": {"idle": [0], "back": 1},
	"padrao": {"idle": [0], "back": 1},
	"aventureiro": {"idle": [0], "back": 1},
	"cacador": {"idle": [0], "back": 1},
	"construtor": {"idle": [0], "back": 1},
	"lenhador": {"idle": [0], "back": 1},
	"minerador": {"idle": [0], "back": 1},
}
## Quadro com o braço estendido: área do braço (x mínimo, y mínimo, y máximo), ombro e punho, em pixels do desenho.
## Sem "fist", a ferramenta já está desenhada na mão e gira junto com o braço.
const ARMS := {
	# explorador: as capas cobrem o braço, então só a ferramenta gira (o desenho fica inteiro)
	"explorer": {"frame": 2, "area": Vector3(999, 0, 0), "pivot": Vector2(37, 27), "fist": Vector2(39, 31)},
	"construtor": {"frame": 2, "area": Vector3(36, 27, 37), "pivot": Vector2(38, 28), "fist": Vector2(39, 35)},
	"lenhador": {"frame": 2, "area": Vector3(36, 27, 38), "pivot": Vector2(37, 28), "fist": Vector2(38, 36)},
	"minerador": {"frame": 2, "area": Vector3(36, 27, 38), "pivot": Vector2(37, 28), "fist": Vector2(38, 36)},
	"guerreiro": {"frame": 7, "area": Vector3(42, 24, 32), "pivot": Vector2(41, 28), "fist": Vector2(45, 28)},
	"guerreira": {"frame": 6, "area": Vector3(40, 30, 38), "pivot": Vector2(39, 31), "fist": Vector2(43, 35)},
	"arqueiro": {"frame": 4, "area": Vector3(40, 23, 31), "pivot": Vector2(38, 30), "fist": Vector2(42, 27)},
	"mago": {"frame": 7, "area": Vector3(39, 21, 37), "pivot": Vector2(38, 34), "fist": Vector2(40, 33)},
	"sacerdote": {"frame": 7, "area": Vector3(38, 24, 35), "pivot": Vector2(37, 33), "fist": Vector2(39, 32)},
	"assassino": {"frame": 2, "area": Vector3(40, 24, 31), "pivot": Vector2(38, 31), "fist": Vector2(41, 28)},
}
const TOOLS := {"wood": "axe", "stone": "pick", "iron": "pick", "gold": "pick"}
const STRIKE := 0.34
const TOOL_SHEET := {"wood": "lenhador", "stone": "minerador", "iron": "minerador", "gold": "minerador", "food": "campones", "build": "construtor"}
## Roupa de quem não está num ofício: cada morador fica com uma das quatro, sorteada ao nascer.
const CIVIL := ["campones", "padrao", "aventureiro", "cacador"]
var civil := CIVIL.pick_random() as String

var data: UnitData
var is_hero := false
var nick := ""
var cheer := 0.0 ## animado depois de conversar com o herói
var rested := 0.0
var sheet := ""
var champ := {} ## preenchido nos heróis promovidos
var home := Vector2.ZERO ## posto do herói, para onde volta
var revive := 0.0
var skill_cd := 0.0
var village: Village
var grid_pos := Vector2.ZERO
var hp := 1.0
var alive := true
var job := Job.IDLE
var path := PackedVector2Array()
var path_i := 0
var target: Object = null
var res_kind := ""
var res_cell := Vector2i(-1, -1)
var carry_kind := ""
var carry := 0.0
var returning := false
var working := false
var post := Vector2.ZERO
var cooldown := 0.0
var think := 0.0
var repath := 0.0
var fails := 0
var sheltered_in: Building
var resume := {}
var selected := false
var moving := false
var facing := Vector2(1, 1)
var anim := 0.0
var strike := 0.0
var sprite: Sprite2D
var tool: Sprite2D
var load_icon: Sprite2D
var steed: Sprite2D ## montaria do explorador
## Folha de andar do pacote "mundo vivo" (só de frente; esquerda espelhada). Fica no lugar do corpo
## articulado quando a unidade anda ou está parada de frente; costas, trabalho, golpe e montaria seguem o desenho atual.
var walker: Sprite2D
var walk_k := 0.0
const WALK_SHEETS := {"campones": "villager_fazendeiro_walk", "padrao": "villager_campones_walk", "aventureiro": "villager_vaqueiro_walk",
	"cacador": "villager_jardineiro_walk", "construtor": "villager_construtor_walk", "lenhador": "villager_artesao_walk",
	"minerador": "villager_minerador_walk", "arqueiro_civil": "villager_explorador_walk"}
var ride_phase := 0.0
var steed_head: Sprite2D ## pescoço do cavalo por cima do cavaleiro, quando vem para a câmera
var heading_k := 1 ## direção da montaria, de 0 (leste) em passos de 45°
## Direção na tela -> [quadros renderizados, espelhado]
const STEED_DIRS := [[0, false], [1, false], [2, false], [1, true], [0, true], [7, true], [6, false], [7, false]]
var phase := 0.0
var gait := 0.0
var lean := 0.0
var crouch := 0.0
var bob := 0.0
var head := Vector2.ZERO
var shown := -1
var pose := "" ## "", "sit", "fish", "wave"
var pose_time := 0.0
var hit_now := false ## a ferramenta acabou de bater
var aim := Vector2.ZERO ## para onde o herói olha (grade)
var glance := Vector2.ZERO
var glance_time := 0.0
var last_pos := Vector2.INF

func setup(d: UnitData, at: Vector2, v: Village, hero := false, champion := {}) -> void:
	data = d
	champ = champion
	is_hero = hero
	village = v
	grid_pos = at
	post = at
	sprite = Sprite2D.new()
	add_child(sprite)
	walker = Sprite2D.new()
	walker.centered = false
	walker.scale = Vector2(0.5, 0.5)
	walker.visible = false
	add_child(walker)
	move_child(walker, sprite.get_index()) # atrás do corpo antigo, cujas ferramentas ficam por cima
	load_icon = Sprite2D.new()
	load_icon.visible = false
	sprite.add_child(load_icon)
	tool = Sprite2D.new()
	tool.centered = false
	tool.visible = false
	sprite.add_child(tool)
	anim = randf() * 4.0
	if hero:
		steed = Sprite2D.new()
		steed.visible = false
		add_child(steed)
		move_child(steed, 0)
		steed_head = Sprite2D.new()
		steed_head.visible = false
		add_child(steed_head)
	if hero:
		dress_hero()
	else:
		set_sheet("campones" if d.civilian else d.id)
	nick = VillageLife.NAMES.pick_random()
	hp = max_hp()
	think = randf() * 0.5
	position = Iso.to_screen(grid_pos)

func dress_hero() -> void:
	ExplorerArt.build(Game.look)
	set_sheet("explorer", true)

func set_sheet(s: String, force := false) -> void:
	if s == "campones" and not is_hero:
		s = civil
	if s == sheet and not force:
		return
	# troca de roupa (ofício): a anterior some aos poucos
	if shown >= 0 and sprite.material and visible:
		_leave_ghost()
	sheet = s
	sprite.texture = Db.tex("units/" + s)
	sprite.hframes = 9
	shown = -1
	sprite.material = Db.body_material(s, FRAMES[s].has("robe"))
	sprite.material.set_shader_parameter("cape", 1.0 if s == "guerreiro" else 0.0)
	_show_frame(FRAMES[s].idle[0])
	sprite.offset = Vector2(0, -int(Db.sprites[s].h) / 2.0 + 3)

func cell() -> Vector2i:
	return Vector2i(grid_pos)

func label() -> String:
	if not champ.is_empty():
		return champ.name
	return Game.look.name if is_hero else (nick if data.civilian else data.display_name)

func max_hp() -> float:
	if is_hero:
		return Game.stats.max_hp()
	if not champ.is_empty():
		return _champions().max_hp(self)
	return data.hp * (1.2 if not data.civilian and village and village.barracks_level >= 5 else 1.0)

func move_speed() -> float:
	if is_hero:
		return Game.stats.move_speed() * (1.1 if rested > 0.0 else 1.0) * (Game.MOUNTS[Game.mount - 1].speed if mounted() else 1.0)
	if not champ.is_empty():
		return _champions().speed(self)
	return data.speed * (0.85 if carry > 0.0 else 1.0)

func _champions() -> Champions:
	return (get_parent().get_parent() as World).champions

## Na sela: desce sozinho para sentar, pescar ou coletar.
func mounted() -> bool:
	return is_hero and Game.riding and Game.mount > 0 and pose == "" and not working

## Cavalo por baixo, cavaleiro sentado na sela com a perna por fora. Quem guia é a montaria, não o mouse.
func _ride(delta: float, heading: Vector2) -> void:
	if steed == null:
		return
	var on := mounted()
	if on != steed.visible:
		queue_redraw()
	steed.visible = on
	steed_head.visible = false
	var m: ShaderMaterial = sprite.material
	if not on:
		m.set_shader_parameter("seat", 0.0)
		return
	if heading != Vector2.ZERO:
		heading_k = posmod(roundi(atan2(heading.y * 2.0, heading.x) / (PI / 4.0)), 8)
	ride_phase = fposmod(ride_phase + delta * 11.0, 8.0) if moving else 0.0
	var frame := 1 + int(ride_phase) if moving else 0
	var dir: Array = STEED_DIRS[heading_k]
	var id := "mount_%d_%d_%d" % [Game.mount - 1, dir[0], frame]
	Db.dress(steed, id)
	steed.scale.x = -1.0 if dir[1] else 1.0
	if heading_k in [1, 2, 3]:
		steed_head.visible = true
		Db.dress(steed_head, id + "_head")
		steed_head.scale.x = steed.scale.x
	var away := heading_k >= 5
	if heading_k in [3, 4, 5]:
		look_left = true
	elif heading_k in [7, 0, 1]:
		look_left = false
	var f: Dictionary = FRAMES[sheet]
	_show_frame(f.back if away else f.idle[0])
	sprite.flip_h = look_left
	m.set_shader_parameter("seat", 2.0 if heading_k in [2, 6] else 1.0)
	m.set_shader_parameter("gait", 0.0)
	m.set_shader_parameter("travel", 1.0)
	m.set_shader_parameter("lean", 1.0 if moving else 0.0)
	m.set_shader_parameter("bob", 0.0)
	m.set_shader_parameter("crouch", 0.0)
	m.set_shader_parameter("arm", Vector3(999, 0, 0))
	tool.visible = false
	var hop := 1.0 if moving and frame % 2 == 0 else 0.0
	var hip := Db.rig(sheet, shown).z - float(Db.sprites[sheet].h) + 3.0
	sprite.position = Vector2(0, roundf(-26.0 * [0.86, 1.0, 1.08][Game.mount - 1] - hip) - hop)

## Todo o movimento do corpo: passo, respiração, olhar, trabalho e golpe.
func attack_range() -> float:
	return data.attack_range

func capacity() -> float:
	return 10.0 * (1.0 + Game.stats.talents.total("production"))

func take_damage(amount: float) -> void:
	if not alive:
		return
	hp -= maxf(amount * 0.25, amount - data.armor)
	sprite.modulate = Color(2.0, 0.7, 0.7)
	if hp <= 0.0:
		hp = 0.0
		alive = false
	queue_redraw()

func heal(amount: float) -> void:
	if alive and hp < max_hp():
		hp = minf(max_hp(), hp + amount)
		queue_redraw()

func set_path(p: PackedVector2Array) -> void:
	if not p.is_empty() and is_inside_tree():
		var mid := Vector2(cell()) + Vector2(0.5, 0.5)
		var w: World = get_parent().get_parent()
		for k in 5:
			if grid_pos.distance_to(mid) > 0.1 and w.body_hits(grid_pos.lerp(p[0], k / 4.0)):
				p.insert(0, mid)
				break
	path = p
	path_i = 0

func stop() -> void:
	path = PackedVector2Array()
	path_i = 0
	moving = false

func clear_orders() -> void:
	stop()
	if pose != "wave":
		pose = ""
	job = Job.IDLE
	target = null
	returning = false
	working = false
	fails = 0
	post = grid_pos

func select(on: bool) -> void:
	selected = on
	queue_redraw()

func face(to: Vector2) -> void:
	if to != Vector2.ZERO:
		facing = to

## Avança ao longo do caminho. Retorna true quando chegou.
func follow_path(delta: float, speed: float) -> bool:
	if path_i >= path.size():
		moving = false
		return true
	var left := speed * delta
	while left > 0.0 and path_i < path.size():
		var d := path[path_i] - grid_pos
		var l := d.length()
		if l > 0.001:
			face(d)
		if l <= left:
			grid_pos = path[path_i]
			path_i += 1
			left -= l
		else:
			grid_pos += d / l * left
			left = 0.0
	moving = true
	position = Iso.to_screen(grid_pos)
	return path_i >= path.size()

func _show_frame(f: int) -> void:
	if f != shown:
		shown = f
		sprite.frame = f
		sprite.material.set_shader_parameter("column", float(f))
		sprite.material.set_shader_parameter("rig", Db.rig(sheet, f))

## Ponto do desenho (em pixels do quadro) convertido para a posição na tela, já com o corpo inclinado.
func _spot(p: Vector2) -> Vector2:
	var info: Dictionary = Db.sprites[sheet]
	var hip := Db.rig(sheet, shown).z
	var x: float = p.x + floorf(lean * maxf(0.0, hip - p.y) / maxf(1.0, hip) * 1.25 + 0.5) + 0.5 - info.w / 2.0
	return Vector2(-x if sprite.flip_h else x, p.y - info.h + 3.0 + floorf(crouch + 0.5) - floorf(bob + 0.5))

## Todo o movimento do corpo: passo, respiração, olhar, trabalho e golpe.
func animate(delta: float) -> void:
	_fade_ghost(delta)
	if sprite.modulate != Color.WHITE:
		sprite.modulate = sprite.modulate.lerp(Color.WHITE, minf(1.0, delta * 8.0))
	var f: Dictionary = FRAMES[sheet]
	anim += delta
	strike = maxf(0.0, strike - delta)
	pose_time += delta
	hit_now = false
	var busy := working or pose == "fish" or strike > 0.0
	var watch := facing if busy or aim == Vector2.ZERO else aim
	var s := Iso.to_screen(watch).normalized()
	# histerese: a direção só vira quando o alvo passa claramente para o outro lado
	# e não vira de novo logo em seguida (caminhos em zigue-zague faziam o desenho piscar)
	turn_hold -= delta
	var quick := strike > 0.0 or aim != Vector2.ZERO
	if absf(s.x) > 0.15 and (s.x < 0.0) != look_left and (turn_hold <= 0.0 or quick):
		look_left = s.x < 0.0
		turn_hold = TURN_HOLD
	var up := s.y < (-0.34 if not back_view else -0.08)
	if up != back_view and (turn_hold <= 0.0 or quick):
		back_view = up
		turn_hold = TURN_HOLD
	up = back_view
	var side := -1.0 if look_left else 1.0

	# passo ligado à distância percorrida, para o pé não patinar
	var walked := 0.0 if last_pos == Vector2.INF else position.distance_to(last_pos)
	var heading := Vector2.ZERO if walked < 0.01 else (position - last_pos) / walked
	last_pos = position
	if walked > 40.0:
		walked = 0.0
	var backwards := moving and heading.x * side < -0.35 and not busy
	gait = move_toward(gait, 1.0 if moving else 0.0, delta * 7.0)
	phase = fposmod(phase + minf(walked, delta * 130.0) * (TAU / 34.0) * (-1.0 if backwards else 1.0), TAU) if moving else phase
	bob = absf(sin(phase)) * 1.4 * gait
	var want_lean := (clampf(heading.x * side, -1.0, 1.0) * 1.6 if moving else 0.0) + sin(phase) * 0.5 * gait
	var want_crouch := 0.0
	var pos := Vector2.ZERO
	var frame: int = f.back if up else f.idle[0]
	var arm: Dictionary = {} ## braço estendido em uso
	var swing := 0.0 ## ângulo do braço
	var tool_id := ""
	# andando para cima ou para baixo as pernas sobem mais do que abrem
	var travel := lerpf(0.35, 1.0, absf(heading.x)) if moving else 1.0

	if strike > 0.0 and f.has("weapon"):
		var k := 1.0 - strike / STRIKE
		arm = ARMS[sheet]
		tool_id = f.weapon
		pos = s * sin(minf(1.0, k * 1.6) * PI) * 6.0
		want_lean = lerpf(-2.0, 4.0, smoothstep(0.05, 0.45, k)) * (1.0 - smoothstep(0.75, 1.0, k))
		swing = lerpf(-1.5, 0.9, smoothstep(0.08, 0.5, k))
		lean = want_lean
	elif strike > 0.0 and f.has("attack"):
		var k := 1.0 - strike / STRIKE
		frame = f.attack[mini(int(k * f.attack.size()), f.attack.size() - 1)]
		var push := sin(minf(1.0, k * 1.6) * PI)
		pos = -s * push * 2.0
		want_lean = -1.5 * push
		lean = want_lean
	elif pose == "fish":
		tool_id = "rod"
		if not up:
			arm = ARMS[sheet]
		want_lean = -1.0 + sin(anim * 1.1) * 0.5
	elif working:
		# um golpe por ciclo: ergue devagar, desce rápido, descansa
		var speed := 0.95 if sheet != "construtor" else 1.5
		var before := fposmod((anim - delta) * speed, 1.0)
		var k := fposmod(anim * speed, 1.0)
		hit_now = before < 0.62 and k >= 0.62
		var raise := smoothstep(0.0, 0.48, k)
		var fall := smoothstep(0.5, 0.63, k)
		var back := smoothstep(0.8, 1.0, k)
		if not ARMS.has(sheet) or (res_kind == "food" and job != Job.BUILD):
			# colher: abaixa, puxa e guarda, sem ferramenta
			want_lean = 4.0 * sin(k * PI)
			want_crouch = 3.5 * sin(k * PI)
		else:
			arm = ARMS[sheet]
			if arm.has("fist"):
				tool_id = TOOLS.get(res_kind, "hammer")
			swing = lerpf(lerpf(0.1, -1.25, raise), 0.6, fall)
			swing = lerpf(swing, 0.1, back)
			want_lean = lerpf(lerpf(0.5, -1.6, raise), 2.6, fall) * (1.0 - back * 0.8)
			want_crouch = 1.6 * fall * (1.0 - back)
	elif not moving:
		# respiração e pequenos olhares em volta
		bob = 0.5 + 0.5 * sin(anim * 2.1)
		if pose == "wave":
			want_lean = sin(anim * 9.0) * 1.2
			bob = absf(sin(anim * 9.0)) * 2.0
			if pose_time > 1.1:
				pose = ""
	if moving and carry > 2.0 and f.has("carry") and not up:
		frame = f.carry
	if not arm.is_empty():
		frame = arm.frame

	glance_time -= delta
	if glance_time <= 0.0:
		glance_time = randf_range(1.2, 4.0)
		glance = Vector2(randi_range(-1, 1), 0) if not moving and not busy and aim == Vector2.ZERO else Vector2.ZERO
	var gaze := glance
	if aim != Vector2.ZERO:
		gaze = Vector2(clampf(s.x * side * 1.4, -1.0, 1.0), clampf(s.y * 1.6, -1.0, 1.0)).round()
	head = head.move_toward(gaze, delta * 9.0)
	lean = lerpf(lean, want_lean, minf(1.0, delta * 12.0))
	crouch = move_toward(crouch, want_crouch, delta * 26.0)
	if not visible or (is_inside_tree() and not get_parent().get_parent().on_screen(position)):
		return
	# alguns desenhos de costas olham para o lado contrário do de frente
	var mirror := -1.0 if up and arm.is_empty() and frame == f.back and f.has("mirror") else 1.0
	var flip := side * mirror < 0.0
	# troca de desenho ou de lado: o anterior fica atrás e some aos poucos
	if shown >= 0 and (frame != shown or flip != sprite.flip_h):
		_leave_ghost()
	_show_frame(frame)
	sprite.flip_h = flip
	var m: ShaderMaterial = sprite.material
	m.set_shader_parameter("travel", travel * mirror)
	m.set_shader_parameter("arm", arm.get("area", Vector3(999, 0, 0)))
	m.set_shader_parameter("pivot", arm.get("pivot", Vector2.ZERO))
	m.set_shader_parameter("swing", swing)
	m.set_shader_parameter("phase", phase)
	m.set_shader_parameter("gait", gait)
	m.set_shader_parameter("lean", lean * mirror)
	m.set_shader_parameter("bob", bob)
	m.set_shader_parameter("crouch", crouch)
	m.set_shader_parameter("look", head * Vector2(mirror, 1.0))
	sprite.position = pos.round()
	_hold(tool_id, arm, swing, side, up)
	_ride(delta, heading if moving else Vector2.ZERO)
	# andando, parado, carregando, trabalhando ou pescando: corpo da folha nova inteiro (sempre na vista 3/4,
	# também subindo a tela), só a ferramenta gira por cima
	var plain: bool = strike <= 0.0 and not mounted() and ((arm.is_empty() and frame in [f.idle[0], f.back, f.get("carry", -1)]) or working or pose == "fish")
	_walker(walked, plain, pos + Vector2(0.0, floorf(crouch * 0.6 + 0.5)))
	_saddle(walked)
	load_icon.visible = carry > 2.0 and (not f.has("carry") or walker.visible) and not working
	if load_icon.visible:
		load_icon.texture = Db.tex("icon_" + carry_kind)
		load_icon.position = _spot(Db.rig(sheet, frame).x * Vector2.RIGHT + Vector2(10.0, Db.rig(sheet, frame).z - 1.0)).round()
		load_icon.show_behind_parent = up

## Desenho anterior, atrás do atual, sumindo depois de uma troca de quadro ou de lado.
const GHOST := 0.1
const TURN_HOLD := 0.18
var ghost: Sprite2D
var ghost_t := 0.0
var turn_hold := 0.0

func _leave_ghost() -> void:
	if walker != null and walker.visible:
		return # corpo antigo escondido: o rastro mostraria o desenho velho por cima da folha nova
	if mounted():
		if ghost != null:
			ghost.visible = false
		return # montado: o corpo fica na sela, e o rastro sairia no chão, escuro, embaixo do animal
	if ghost == null:
		ghost = Sprite2D.new()
		add_child(ghost)
		move_child(ghost, sprite.get_index())
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.offset = sprite.offset
	ghost.position = sprite.position
	ghost.material = sprite.material.duplicate()
	ghost.modulate = Color(1, 1, 1, 0.6)
	ghost.self_modulate = sprite.self_modulate # corpo escondido (folha nova por cima) não deixa rastro visível
	ghost.visible = true
	ghost_t = GHOST

func _fade_ghost(delta: float) -> void:
	if ghost == null or not ghost.visible:
		return
	ghost_t -= delta
	ghost.visible = ghost_t > 0.0
	ghost.modulate.a = 0.6 * maxf(0.0, ghost_t) / GHOST

var back_view := false
var look_left := false
var cast := 1.0 ## 0 a 1: lançamento da linha; puxada quando volta a 0

func _hold(id: String, arm: Dictionary, swing: float, side: float, up: bool) -> void:
	tool.visible = id != ""
	if id == "":
		return
	tool.texture = Db.tex("tool_" + id)
	var size := tool.texture.get_size()
	var rig := Db.rig(sheet, shown)
	var angle := swing + (0.75 if strike > 0.0 else 0.45)
	if id == "rod":
		tool.offset = Vector2(-2, -size.y + 3)
		angle = lerpf(-0.9, 0.0, smoothstep(0.0, 1.0, cast)) + sin(anim * 1.4) * 0.03
	else:
		tool.offset = Vector2(-size.x / 2.0, -size.y + 3)
	tool.scale.x = side
	tool.rotation = angle * side
	# o punho gira com o braço; de costas, a mão do lado para onde olha
	var at := Vector2(rig.x + (-9.0 if sprite.flip_h != (side < 0.0) else 9.0), rig.z - 2.0)
	if not arm.is_empty():
		at = arm.pivot + (arm.fist - arm.pivot).rotated(swing) if arm.has("fist") else arm.pivot
	tool.position = _spot(at).round()
	tool.show_behind_parent = up and arm.is_empty()

func _draw() -> void:
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.5))
	if saddle != null and saddle.visible:
		# sombra colada aos cascos; no instante do galope no ar ela encolhe um pouco
		var k := 0.9 if in_air() else 1.0
		draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 9.0 / 22.0))
		draw_circle(Vector2.ZERO, 22.0 * k, Color(0.07, 0.05, 0.12, 0.35))
		draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.5))
	else:
		draw_circle(Vector2.ZERO, 11.0, Color(0.07, 0.05, 0.12, 0.35))
	if not champ.is_empty() and not selected:
		draw_arc(Vector2.ZERO, 14.0, 0, TAU, 26, Color(0.45, 0.75, 1.0, 0.8), 2.0)
	if selected:
		draw_arc(Vector2.ZERO, 17.0, 0, TAU, 26, Color("ffe27a") if is_hero else Color("8ef07a"), 2.5)
	draw_set_transform(Vector2.ZERO)
	var m := max_hp()
	if alive and (selected or hp < m - 0.5):
		draw_rect(Rect2(-13, -49, 26, 5), Color("1d1622"))
		draw_rect(Rect2(-12, -48, 24.0 * clampf(hp / m, 0.0, 1.0), 3), Color("6ad84a") if hp > m * 0.35 else Color("e0483c"))

func walk_sheet() -> String:
	if sheet == "explorer":
		return "explorer_%02d_walk" % ExplorerArt.index(Game.look)
	return WALK_SHEETS.get(sheet, "")

## Mostra a folha de andar no lugar do corpo articulado, com o passo ligado à distância andada.
func _walker(walked: float, plain: bool, pos: Vector2) -> void:
	var id := walk_sheet() if plain else ""
	# parado: folha de respiração em laço, quando existe
	var rest := not moving and id != "" and Db.units_anim.has(id.replace("_walk", "_idle"))
	if rest:
		id = id.replace("_walk", "_idle")
	if id == "" or not Db.units_anim.has(id):
		if walker.visible:
			walker.visible = false
			sprite.self_modulate.a = 1.0
		return
	var info: Dictionary = Db.units_anim[id]
	var path := "anim/units/" + id
	if walker.texture != Db.tex(path):
		walker.texture = Db.tex(path)
		walker.hframes = 6
		walker.vframes = 4
	if moving:
		walk_k = fposmod(walk_k + minf(walked, 20.0) * 24.0 / 29.0, 24.0)
		walker.frame = int(walk_k)
	elif rest:
		walker.frame = int(anim * 10.0) % 24
	else:
		walker.frame = int(info.get("idle", 0))
	walker.flip_h = look_left # a folha olha para a direita; espelha em torno da origem
	walker.offset = -Vector2(float(info.w) - float(info.x) if look_left else float(info.x), float(info.y))
	walker.position = pos.round()
	walker.modulate = sprite.modulate
	walker.visible = true
	sprite.self_modulate.a = 0.0

## Montaria com as folhas novas: cavaleiro e animal desenhados juntos (cada aparência tem a sua), sempre na
## vista 3/4 e só espelhada. Parado respira em laço; andando, o galope fica preso à distância.
const MOUNT_SHEETS := ["donkey", "horse", "warhorse"]
const MOUNT_STRIDE := 56.0 ## px andados por volta completa do galope (24 quadros)
## Quadros do galope em que os quatro cascos estão no ar (a sombra encolhe um pouco).
var MOUNT_AIR := {}
var saddle: Sprite2D
var saddle_k := 0.0

func mount_sheet() -> String:
	var kind: String = MOUNT_SHEETS[clampi(Game.mount - 1, 0, 2)]
	return "explorer_%02d_on_%s_%s" % [ExplorerArt.index(Game.look), kind, "walk" if moving else "idle"]

func _saddle(walked: float) -> void:
	var on := steed != null and mounted()
	if not on:
		if saddle != null and saddle.visible:
			saddle.visible = false
			sprite.self_modulate.a = 1.0
		return
	if saddle == null:
		saddle = Sprite2D.new()
		saddle.centered = false
		saddle.scale = Vector2(0.5, 0.5)
		saddle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(saddle)
		move_child(saddle, sprite.get_index())
	var id := mount_sheet()
	if not Db.units_anim.has(id):
		saddle.visible = false
		return
	var info: Dictionary = Db.units_anim[id]
	var path := "anim/units/" + id
	if saddle.texture != Db.tex(path):
		saddle.texture = Db.tex(path)
		saddle.hframes = int(info.get("cols", 6))
		saddle.vframes = int(ceilf(float(info.get("frames", 24)) / float(saddle.hframes)))
	saddle.flip_h = look_left # a folha olha para a direita; espelha em torno da origem
	saddle.offset = -Vector2(float(info.w) - float(info.x) if look_left else float(info.x), float(info.y))
	var was := saddle.frame
	if moving:
		saddle_k = fposmod(saddle_k + minf(walked, 20.0) * 24.0 / MOUNT_STRIDE, 24.0)
		saddle.frame = int(saddle_k)
	else:
		saddle.frame = int(anim * 10.0) % 24
	if saddle.frame != was:
		queue_redraw() # a sombra acompanha o salto do galope
	saddle.modulate = sprite.modulate
	saddle.visible = true
	steed.visible = false
	steed_head.visible = false
	sprite.self_modulate.a = 0.0

## O galope tem um instante com os cascos no ar.
func in_air() -> bool:
	if saddle == null or not saddle.visible or not moving:
		return false
	var id := mount_sheet()
	if not MOUNT_AIR.has(id):
		MOUNT_AIR[id] = _air_frames(id)
	return saddle.frame in MOUNT_AIR[id]

## Quadros cujo pixel mais baixo fica claramente acima do chão.
func _air_frames(id: String) -> Array:
	var info: Dictionary = Db.units_anim[id]
	var img: Image = Db.tex("anim/units/" + id).get_image()
	var w := int(info.w)
	var h := int(info.h)
	var cols := int(info.get("cols", 6))
	var out := []
	for k in int(info.get("frames", 24)):
		var ox := (k % cols) * w
		var oy := (k / cols) * h
		var low := 0
		for y in range(h - 1, -1, -1):
			var hit := false
			for x in range(0, w, 2):
				if img.get_pixel(ox + x, oy + y).a > 0.5:
					hit = true
					break
			if hit:
				low = y
				break
		if low < int(info.y) - 5:
			out.append(k)
	return out


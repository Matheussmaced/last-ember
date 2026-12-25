## Partida do "Guardião da Brasa": mapa grande com uma estrada de pedra larga e fixa até a Brasa,
## torres de 2x2 células na grama dos lados e ondas de monstros. Toda a regra passa por step(), então o
## robô de equilíbrio joga sem tela.
class_name Guardiao
extends Node2D

signal changed ## ouro, vidas, onda ou seleção mudaram
signal ended(result: Dictionary)

const PAD := 3 ## faixa de floresta em volta do mapa jogável
const M := GuardiaoData.N + PAD * 2
const ROAD_HALF := 1.05 ## meia largura da estrada, em células (3 células de largura)
const CLEAR := 2.6 ## sem árvore a menos disto do meio da estrada
const SOUNDS := {"arrow": "arrow", "bolt": "arrow", "ball": "cannon", "orb": "magic", "frost": "magic", "flame": "fire", "spark": "magic", "venom": "potion", "gust": "leaves"}
const ZOOMS := [0.5, 0.75, 1.0, 1.5, 2.0] ## zoom da câmera em pixels de tela por pixel do desenho

var map_id := "vale"
var diff := 1
var endless := false
var map_def: Dictionary
var tiles := PackedByteArray()
var blocked := {} ## células onde não se constrói (estrada, água, pedra, árvore, Brasa)
var road_cells := {}
var routes: Array[PackedVector2Array] = []
var route_len: Array[float] = []
var core := Vector2.ZERO ## ponto da Brasa (fim das rotas)
var towers := {} ## célula de cima (2x2) -> {id, level, spent, cd, shots, node}
var occ := {} ## cada célula ocupada -> célula de cima da torre
var foes: Array = [] ## {e: Enemy, r, d, fly, from, to, k, n}
var shots: Array = []
var queue: Array = [] ## {id, t, r}
var clock := 0.0
var gold := 0
var lives := 20
var lives_max := 20
var wave := 0
var kills := 0
var result := {}
var speed := 1.0
var paused := false
var build_id := "" ## torre escolhida para construir
var selected := Vector2i(-1, -1)
var hover := Vector2i(-1, -1) ## célula de cima da torre sob o mouse
var visual := true
var spawn_k := 0
var serial := 0 ## cada vida de monstro tem um número: o corpo é reaproveitado depois da morte
var zoom_i := 2
var crystals := 0
var hand: Array = []
var effects := {} ## carta -> segundos que faltam
var card_rng := RandomNumberGenerator.new()
var magic: GuardiaoMagic ## cartas novas, mira, baralho da partida e poderes
static var auto := false ## chama a próxima onda sozinho quando a atual acaba (vale entre partidas)
const AUTO_WAIT := 3.0
var auto_t := 0.0 ## segundos até a chamada automática
var dragging := false

var ents: Node2D
var fx: Effects
var camera: Camera2D
var ground: Polygon2D
var crystal: Sprite2D
var road: Node2D ## calçada, meio-fio e linha de voo, por cima do chão e por baixo de tudo
var pool: Array[Enemy] = []
var cobble: Texture2D

func setup(id: String, d: int, inf: bool) -> void:
	map_id = id
	diff = d
	endless = inf
	map_def = GuardiaoData.map(id)
	GuardiaoData.load_progress()
	var df := GuardiaoData.diff(d)
	lives_max = maxi(5, int(df.lives) + int(GuardiaoData.bonus("lives")))
	lives = lives_max
	crystals = GuardiaoData.CRYSTAL_START
	card_rng.seed = hash(id) + d
	magic = GuardiaoMagic.new() # cartas novas, baralho e poderes (scripts/guardiao/guardiao_magic.gd)
	magic.setup(self)
	add_child(magic)
	for k in 3:
		_draw_card()
	gold = int(round((GuardiaoData.START_GOLD + GuardiaoData.bonus("gold_start")) * (1.0 + GuardiaoData.bonus("gold_pct")) * float(df.gold) * float(map_def.get("gold", 1.0)))) # regiões com várias entradas dão mais ouro
	_build_map()

func _ready() -> void:
	visual = DisplayServer.get_name() != "headless"
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	fx = Effects.new()
	add_child(fx)
	camera = Camera2D.new()
	add_child(camera)
	camera.make_current()
	camera.position = Iso.to_screen(Vector2(M, M) / 2.0)
	_draw_ground()
	road = Node2D.new()
	road.z_index = -9
	road.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	road.draw.connect(_draw_road)
	add_child(road)
	_place_scenery()
	if visual:
		add_child(GuardiaoOverlay.new(self)) # clima e torres desligadas (guardiao_overlay.gd)
	fit_camera()
	get_window().size_changed.connect(fit_camera)
	Sound.guard = self

func _exit_tree() -> void:
	if Sound.guard == self:
		Sound.guard = null

## Começa no maior zoom em que o mapa inteiro cabe na largura (no mínimo metade do tamanho do desenho).
func fit_camera() -> void:
	if camera == null or not is_inside_tree():
		return
	var win := Vector2(get_window().size)
	var want := minf(win.x / (M * Iso.HW * 2.0 * 0.7), (win.y - 120.0) / (M * Iso.HH * 2.0 * 0.62))
	zoom_i = 0
	for i in ZOOMS.size():
		if ZOOMS[i] <= want:
			zoom_i = i
	_apply_zoom()

func _apply_zoom() -> void:
	camera.zoom = Vector2.ONE * (float(ZOOMS[zoom_i]) / get_window().content_scale_factor)
	_clamp_camera()

func _clamp_camera() -> void:
	var lo := Iso.to_screen(Vector2(0, M))
	var hi := Iso.to_screen(Vector2(M, 0))
	camera.position.x = clampf(camera.position.x, lo.x + 200.0, hi.x - 200.0)
	camera.position.y = clampf(camera.position.y, 0.0, Iso.to_screen(Vector2(M, M)).y)

# ---------- mapa ----------
func _p(v: Vector2i) -> Vector2:
	return Vector2(v) + Vector2(PAD, PAD) + Vector2(0.5, 0.5)

func _build_map() -> void:
	tiles.resize(M * M)
	var base: int = map_def.tile
	for i in M * M:
		var c := Vector2i(i % M, i / M)
		tiles[i] = base if _inside(c) else MapGenerator.T.FOREST
	core = _p(map_def.core)
	for r in map_def.routes:
		var corners: Array = r
		var pts := PackedVector2Array()
		for k in corners.size():
			pts.append(_p(corners[k]))
		# entra pela floresta: o primeiro trecho começa na borda de fora
		var dir := (pts[1] - pts[0]).normalized()
		while pts[0].x > 0.5 and pts[0].y > 0.5 and pts[0].x < M - 0.5 and pts[0].y < M - 0.5:
			pts[0] -= dir
		routes.append(pts)
		var total := 0.0
		for k in range(1, pts.size()):
			total += pts[k].distance_to(pts[k - 1])
		route_len.append(total)
	for y in M:
		for x in M:
			var c := Vector2i(x, y)
			if road_dist(Vector2(c) + Vector2(0.5, 0.5)) <= ROAD_HALF:
				road_cells[c] = true
				blocked[c] = true
	# a Brasa ocupa 2x2 e tem um pátio de pedra em volta
	var cc := Vector2i(floori(core.x - 1.0), floori(core.y - 1.0))
	for x in range(-1, 3):
		for y in range(-1, 3):
			_set_tile(cc + Vector2i(x, y), MapGenerator.T.COBBLE)
	for x in 2:
		for y in 2:
			blocked[cc + Vector2i(x, y)] = true
	for rect in map_def.water:
		var w: Rect2i = rect
		for x in w.size.x:
			for y in w.size.y:
				var c: Vector2i = w.position + Vector2i(x, y) + Vector2i(PAD, PAD)
				_set_tile(c, MapGenerator.T.WATER)
				blocked[c] = true
	for r in map_def.rocks:
		blocked[Vector2i(r) + Vector2i(PAD, PAD)] = true
	GuardiaoMaps.build_extra(self) # manchas de chão, lava, ruínas, túmulos, cristais (guardiao_maps.gd)
	# poucas árvores no campo, sempre longe da estrada e da Brasa
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map_id)
	for y in GuardiaoData.N:
		for x in GuardiaoData.N:
			var c := Vector2i(x + PAD, y + PAD)
			var mid := Vector2(c) + Vector2(0.5, 0.5)
			if blocked.has(c) or mid.distance_to(core) < 3.5 or road_dist(mid) < CLEAR:
				continue
			var edge := x == 0 or y == 0 or x == GuardiaoData.N - 1 or y == GuardiaoData.N - 1
			if rng.randf() < (0.3 if edge else 0.025):
				blocked[c] = "tree"
	GuardiaoMaps.clear_altars(self) # altar fica sempre livre para construir

## Distância até o meio da estrada mais próxima, em células.
func road_dist(p: Vector2) -> float:
	var best := INF
	for r in routes:
		for k in range(1, r.size()):
			best = minf(best, _seg(p, r[k - 1], r[k]))
	return best

func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _inside(c: Vector2i) -> bool:
	return c.x >= PAD and c.y >= PAD and c.x < PAD + GuardiaoData.N and c.y < PAD + GuardiaoData.N

func _set_tile(c: Vector2i, t: int) -> void:
	if c.x >= 0 and c.y >= 0 and c.x < M and c.y < M:
		tiles[c.y * M + c.x] = t

## Torre ocupa 2x2 a partir da célula de cima.
func footprint(c: Vector2i) -> Array[Vector2i]:
	return [c, c + Vector2i(1, 0), c + Vector2i(0, 1), c + Vector2i(1, 1)]

func center(c: Vector2i) -> Vector2:
	return Vector2(c) + Vector2(1, 1)

func can_build(c: Vector2i) -> bool:
	for q in footprint(c):
		if not _inside(q) or blocked.has(q) or occ.has(q):
			return false
	return true

func _draw_ground() -> void:
	var back := Polygon2D.new()
	back.z_index = -11
	back.color = Color("142018")
	var mid := Iso.to_screen(Vector2(M, M) / 2.0)
	back.polygon = PackedVector2Array([mid + Vector2(-5000, -4000), mid + Vector2(5000, -4000), mid + Vector2(5000, 4000), mid + Vector2(-5000, 4000)])
	add_child(back)
	ground = Polygon2D.new()
	ground.z_index = -10
	ground.material = ShaderMaterial.new()
	ground.material.shader = load("res://scripts/world/ground.gdshader")
	ground.material.set_shader_parameter("map_size", float(M))
	ground.material.set_shader_parameter("atlas", Db.tex("ground"))
	var img := Image.create_from_data(M, M, false, Image.FORMAT_L8, tiles)
	ground.material.set_shader_parameter("map_tex", ImageTexture.create_from_image(img))
	ground.polygon = PackedVector2Array([Iso.to_screen(Vector2(0, 0)), Iso.to_screen(Vector2(M, 0)), Iso.to_screen(Vector2(M, M)), Iso.to_screen(Vector2(0, M))])
	add_child(ground)
	# calçada: o mesmo desenho de pedra do chão do jogo, recortado célula a célula (borda reta)
	var atlas := Db.tex("ground").get_image()
	if atlas.is_compressed():
		atlas.decompress()
	cobble = ImageTexture.create_from_image(atlas.get_region(Rect2i(MapGenerator.T.COBBLE * 128, 0, 128, 128)))

func _place_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map_id) + 17
	var trees: Array = map_def.trees
	for y in M:
		for x in M:
			var c := Vector2i(x, y)
			var mid := Vector2(c) + Vector2(0.5, 0.5)
			var outside := not _inside(c) and not road_cells.has(c) and road_dist(mid) >= CLEAR
			var tree := (outside and rng.randf() < 0.7) or blocked.get(c) is String
			if tree:
				_prop(trees[rng.randi() % trees.size()], mid + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)))
			elif _inside(c) and not blocked.has(c) and rng.randf() < 0.035 and road_dist(mid) > 1.8:
				var s := _prop(map_def.decor[rng.randi() % map_def.decor.size()], mid + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)))
				s.z_index = -1 # enfeite no chão, não atrapalha a leitura
	for r in map_def.rocks:
		_prop(map_def.get("rock", "snowrock" if map_def.tile == MapGenerator.T.SNOW else ("sandrock" if map_def.tile == MapGenerator.T.SAND else "rock_1")), _p(r))
	GuardiaoMaps.place_extra(self) # enfeites das zonas (guardiao_maps.gd)
	crystal = _prop("crystal", core)
	var lit := Sprite2D.new()
	Db.dress_lit(lit, "crystal")
	crystal.add_child(lit)
	crystal.scale = Vector2(1.4, 1.4)

func _prop(id: String, g: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	Db.dress(s, id)
	s.position = Iso.to_screen(g).round()
	ents.add_child(s)
	return s

# ---------- torres ----------
func build(c: Vector2i, id: String) -> bool:
	var cost := GuardiaoData.build_cost(id)
	if not can_build(c) or gold < cost:
		return false
	if id == "market" and markets() >= int(GuardiaoData.MARKET.max):
		return false
	gold -= cost
	var t := {"id": id, "level": 1, "spent": cost, "cd": 0.3, "shots": 0, "node": null, "dmg": 0.0}
	towers[c] = t
	for q in footprint(c):
		occ[q] = c
	if visual:
		var s := Sprite2D.new()
		s.position = Iso.to_screen(center(c)).round() + Vector2(0, Iso.HH * 0.6)
		ents.add_child(s)
		t.node = s
		_dress(t)
		fx.burst(s.position, Color("e8c080"), 10)
		Sound.play("hammer")
	changed.emit()
	return true

func markets() -> int:
	var n := 0
	for c in towers:
		if towers[c].id == "market":
			n += 1
	return n

func _dress(t: Dictionary) -> void:
	if t.node and t.id == "market":
		Db.dress(t.node, "market_%d" % (t.level - 1))
	elif t.node:
		Db.dress(t.node, "%s_lv%d" % [t.id, GuardiaoData.SPRITE_LV[t.level - 1]])

## branch: caminho do nível 4 ("a" ou "b"); sem escolha fica o "a".
func upgrade(c: Vector2i, branch := "") -> bool:
	if not towers.has(c):
		return false
	var t: Dictionary = towers[c]
	var cost := GuardiaoData.upgrade_cost(t.id, t.level)
	if t.level >= GuardiaoData.max_level(t.id) or gold < cost:
		return false
	gold -= cost
	t.spent += cost
	t.level += 1
	if t.level == GuardiaoData.LEVELS and t.id != "market":
		t.branch = branch if branch == "b" else "a"
	_dress(t)
	if visual:
		fx.ring(t.node.position + Vector2(0, -20), 30.0, Color("ffd060"))
		Sound.play("upgrade")
	changed.emit()
	return true

func sell(c: Vector2i) -> void:
	if not towers.has(c):
		return
	var t: Dictionary = towers[c]
	gold += int(round(t.spent * GuardiaoData.SELL))
	if t.node:
		fx.burst(t.node.position, Color("b0a080"), 8)
		t.node.queue_free()
	towers.erase(c)
	for q in footprint(c):
		occ.erase(q)
	if selected == c:
		selected = Vector2i(-1, -1)
	Sound.play("coin")
	changed.emit()

func _tower_tick(c: Vector2i, t: Dictionary, delta: float) -> void:
	if t.id == "market" or GuardiaoFoes.tower_off(t, delta): # desligada por sapador, gelo ou raízes
		return
	t.cd -= delta
	if t.cd > 0.0:
		return
	var s := GuardiaoTowers.stats(self, c, t, mini(GuardiaoData.LEVELS, t.level + magic.forge())) # caminho, sinergias e Estandarte
	s.owner = t
	if effects.has("furia_torres"): s.interval /= 1.3
	if effects.has("bencao"):
		s.damage *= 1.3
		s.burn *= 1.3
	magic.buff(c, s) # Sobrecarga, Pacto e Martelo
	GuardiaoMaps.adjust_tower(self, c, t.id, s) # altar e clima da região
	var from := center(c)
	var targets := GuardiaoTowers.targets(self, t, from, s) # prioridade de alvo escolhida na torre
	if targets.is_empty():
		t.cd = 0.1
		return
	t.cd = s.interval
	t.shots += 1
	var freeze: bool = s.freeze > 0 and t.shots % int(s.freeze) == 0
	for f in targets:
		_fire(t, from, f, s, freeze)
	var base := "%s_lv%d" % [t.id, GuardiaoData.SPRITE_LV[t.level - 1]]
	if t.node and Db.anim.has(base + "_attack"):
		Db.play_once(t.node, base + "_attack", base, 24.0)

## Os mais adiantados na rota dentro do alcance (até n alvos diferentes).
func _first_in_range(from: Vector2, r: float, ground_only: bool, n: int) -> Array:
	var best: Array = []
	for f in foes:
		var e: Enemy = f.e
		if not e.alive or (ground_only and f.fly) or e.grid_pos.distance_to(from) > r:
			continue
		best.append(f)
	best.sort_custom(func(a, b): return a.k > b.k)
	return best.slice(0, n)

func _fire(t: Dictionary, from: Vector2, f: Dictionary, s: Dictionary, freeze: bool) -> void:
	if GuardiaoTowers.fire(self, t, from, f, s): # o raio é instantâneo
		return
	var heavy: bool = s.tex == "ball"
	var p := {"t": 0.0, "dur": 0.45 if heavy else 0.25, "arc": 36.0 if heavy else 8.0, "from": from, "to": f.e.grid_pos, "f": f, "s": s, "freeze": freeze, "node": null}
	if visual:
		var look: Array = GuardiaoTowers.look(s.tex)
		var n := Sprite2D.new()
		n.texture = Db.tex(look[0])
		n.self_modulate = look[1]
		n.z_index = 20
		n.scale = Vector2.ONE * (2.0 if s.tex == "bolt" else 1.3)
		add_child(n)
		p.node = n
		Sound.play(SOUNDS.get(s.tex, "arrow"), "Efeitos", -6.0)
	shots.append(p)

func _shots_tick(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var p: Dictionary = shots[i]
		p.t += delta
		var e: Enemy = p.f.e
		if live(p.f):
			p.to = e.grid_pos
		var k := clampf(p.t / p.dur, 0.0, 1.0)
		if p.node:
			var a := Iso.to_screen(p.from) + Vector2(0, -52)
			var b := Iso.to_screen(p.to) + Vector2(0, -12 - e.height())
			var at := a.lerp(b, k) + Vector2(0, -sin(k * PI) * p.arc)
			if p.s.tex in ["arrow", "bolt"]:
				p.node.rotation = (b - a).angle()
			p.node.position = at
		if k >= 1.0:
			_impact(p)
			if p.node:
				p.node.queue_free()
			shots.remove_at(i)

func _impact(p: Dictionary) -> void:
	var s: Dictionary = p.s
	var victims: Array = []
	if s.splash > 0.0:
		for f in foes:
			if f.e.alive and f.e.grid_pos.distance_to(p.to) <= s.splash and not (s.ground and f.fly):
				victims.append(f)
		if visual:
			fx.ring(Iso.to_screen(p.to), s.splash * 30.0, Color("9be8ff") if s.type == "magic" else Color("ffb050"))
			if s.tex == "ball":
				Sound.play("boom", "Efeitos", -8.0)
	elif live(p.f):
		victims = [p.f]
	for f in victims:
		_hurt(f, s, s.damage, p.freeze)
	if s.chain > 0 and live(p.f):
		var hit := [p.f]
		var last: Dictionary = p.f
		for k in s.chain:
			var next: Dictionary = {}
			for f in foes:
				if f.e.alive and not hit.has(f) and f.e.grid_pos.distance_to(last.e.grid_pos) < 2.2:
					next = f
					break
			if next.is_empty():
				break
			if visual:
				fx.ring(next.e.position, 10.0, Color("c8a0ff"))
			_hurt(next, s, s.damage * 0.6, false)
			hit.append(next)
			last = next

func live(f: Dictionary) -> bool:
	return f.e.alive and int(f.e.get_meta("rec", -1)) == int(f.n)

func _hurt(f: Dictionary, s: Dictionary, amount: float, freeze: bool) -> void:
	var e: Enemy = f.e
	if not live(f) or not GuardiaoFoes.filter_hit(self, f, s): # enterrado ou casca de cristal
		return
	f.calm = 0.0
	if f.shield > 0 and s.tex != "flame":
		# o escudo segura o golpe inteiro (o fogo passa por ele)
		f.shield -= 1
		if visual:
			fx.ring(e.position + Vector2(0, -14), 12.0 if f.shield > 0 else 20.0, Color("9ad0ff"))
		return
	if s.slow > 0.0:
		e.slow_factor = maxf(e.slow_factor if e.slow_time > 0.0 else 0.0, s.slow)
		e.slow_time = 1.8
	if s.burn > 0.0:
		e.burn = maxf(e.burn, s.burn)
		e.burn_time = s.burn_time
		f.burn_by = s.get("owner")
	if not e.data.boss:
		if s.stun > 0.0:
			e.stun_time = maxf(e.stun_time, s.stun)
		if freeze:
			e.stun_time = maxf(e.stun_time, 1.0)
	amount *= GuardiaoTowers.on_hit(self, f, s) # veneno, empurrão e Caçada
	var before := e.hp
	var dead := e.take_damage(amount * magic.taken(f), s.type, s.pierce) # Marca do Caçador
	if s.has("owner"):
		s.owner.dmg += before - maxf(0.0, e.hp)
	if dead:
		_killed(f)

func _killed(f: Dictionary) -> void:
	GuardiaoTowers.on_death(self, f) # Praga do Veneno
	var e: Enemy = f.e
	var d := e.data
	var tr: String = f.trait
	var base := float(GuardiaoData.bounty(d.id)) * (float(GuardiaoData.TRAITS[tr].bounty) if tr != "" else (0.5 if e.small else 1.0))
	if tr == "tesouro":
		base = 30.0 + 4.0 * wave
	var g := int(round(base * (1.0 + GuardiaoData.bonus("bounty"))))
	gold += g
	kills += 1
	if visual:
		fx.text(e.position + Vector2(0, -30), "+%d" % g, Color("ffd860"))
		Sound.play("monster_die", "Efeitos", -8.0)
		fx.burst(e.position + Vector2(0, -10), Color("a02820") if not d.flying else Color("504060"), 6)
	var parent_hp := e.hp_max
	var where: float = f.d
	var split := d.splits > 0 and not e.small
	_release(f)
	if split:
		for k in d.splits:
			var s := _spawn(d.id, f.r, f.fly, true)
			s.d = maxf(0.0, where - 0.3 * k)
			s.e.hp_max = parent_hp * 0.4
			s.e.hp = s.e.hp_max
	GuardiaoFoes.on_death(self, f) # Mãe-Aranha estoura em filhotes
	changed.emit()

func _release(f: Dictionary) -> void:
	var e: Enemy = f.e
	if not live(f):
		return
	e.alive = false
	e.visible = false
	e.set_meta("rec", -1)
	foes.erase(f)
	pool.append(e)

# ---------- ondas ----------
# ---------- cartas ----------
func _draw_card() -> void:
	if hand.size() < GuardiaoData.HAND_MAX:
		hand.append(magic.next_card()) # compra do baralho escolhido no Arsenal

func can_play(i: int) -> bool:
	return result.is_empty() and i >= 0 and i < hand.size() and crystals >= GuardiaoCards.cost(self, hand[i]) and magic.playable(hand[i])

## target: ponto do mapa (células) para cartas com mira; sem ele, a carta com mira entra no modo de mira.
func play_card(i: int, target := Vector2.INF) -> bool:
	if not can_play(i) or magic.aim_first(i, target):
		return false
	var id: String = hand[i]
	var spent := GuardiaoCards.cost(self, id)
	crystals -= spent
	hand.remove_at(i)
	if magic.play(id, target, spent): # cartas novas resolvem lá
		changed.emit()
		return true
	var at := Iso.to_screen(core)
	match id:
		"flechas":
			var dmg := 20.0 + 6.0 * wave
			for f in foes.duplicate():
				if live(f):
					if visual: fx.ring(f.e.position + Vector2(0, -10), 10.0, Color("ffe0a0"))
					if f.e.take_damage(dmg, "physical", true):
						_killed(f)
			if visual: Sound.play("arrow")
		"rio":
			for f in foes:
				if live(f) and f.e.grid_pos.distance_to(core) <= 8.0:
					if f.e.data.boss:
						f.e.slow_factor = 0.5
						f.e.slow_time = 2.5
					else:
						f.e.stun_time = maxf(f.e.stun_time, 2.5)
			if visual: fx.ring(at, 8.0 * Iso.HW * 1.4, Color("6ab8ff"))
		"reparo":
			lives = mini(lives_max, lives + 2)
			if visual: fx.text(crystal.position + Vector2(0, -90), "+2 vidas", Color("8ef07a"), 12)
		_:
			effects[id] = GuardiaoData.CARD_TIME
	if visual:
		fx.ring(at + Vector2(0, -30), 60.0, Color("ffd04a"))
		Sound.play("holy")
	changed.emit()
	return true

func can_call() -> bool:
	return result.is_empty() and queue.is_empty() and (endless or wave < GuardiaoData.WAVES)

## Começa a próxima onda. Chamar com monstros ainda vivos paga um extra.
func call_wave() -> bool:
	if not can_call():
		return false
	if wave > 0:
		gold += GuardiaoData.wave_bonus(wave)
		for c in towers:
			var m: Dictionary = towers[c]
			if m.id == "market":
				var inc := GuardiaoData.market_income(m.level)
				gold += inc
				if visual and m.node:
					fx.text(m.node.position + Vector2(0, -50), "+%d" % inc, Color("ffd860"), 12)
		if not foes.is_empty():
			var extra := 10 + 2 * wave
			gold += extra
			if visual:
				fx.text(crystal.position + Vector2(0, -90), "Chamada cedo +%d" % extra, Color("ffd860"), 12)
	if wave > 0:
		crystals = mini(GuardiaoData.CRYSTAL_MAX, crystals + 1)
		_draw_card()
	wave += 1
	var t := clock + 0.5
	for g in GuardiaoData.wave_plan(map_id, wave, endless):
		for k in int(g.n):
			queue.append({"id": g.id, "t": t, "r": spawn_k % routes.size(), "trait": String(g.get("trait", ""))})
			spawn_k += 1
			t += float(g.gap)
		t += 1.5
	if visual:
		Sound.play("bell")
	changed.emit()
	return true

func _spawn(id: String, r: int, fly: bool, small := false, hp_mul := 1.0, tr := "") -> Dictionary:
	var e: Enemy
	if pool.is_empty():
		e = Enemy.new()
		ents.add_child(e)
	else:
		e = pool.pop_back()
	var df := GuardiaoData.diff(diff)
	var hp := GuardiaoData.hp_scale(wave) * GuardiaoData.diff_hp(diff, wave) * float(map_def.get("hp", 1.0)) * hp_mul
	var data: EnemyData = Db.enemies[id]
	if data.boss:
		hp *= GuardiaoData.boss_hp(data) # os chefes do continente são enormes; aqui têm vida de chefe de fase
	var spd := float(df.speed)
	var armor := 0.0
	match tr:
		"miudo":
			hp *= 0.3
			small = true
		"veloz":
			hp *= 0.6
			spd *= 1.6
		"blindado":
			armor = float(GuardiaoData.TRAITS.blindado.armor)
		"tesouro":
			hp *= 5.0
			spd *= 1.5
	e.spawn(Db.enemies[id], routes[r][0], hp, 1.0, spd, armor, small)
	e.modulate = Color(GuardiaoData.TRAITS[tr].tint) if tr != "" else Color.WHITE
	e.moving = true
	serial += 1
	e.set_meta("rec", serial)
	var f := {"e": e, "r": r, "d": 0.0, "fly": fly, "k": 0.0, "n": serial, "trait": tr, "shield": int(GuardiaoData.TRAITS[tr].get("shield", 0)) if tr != "" else 0, "calm": 0.0}
	if fly:
		f.from = routes[r][0]
		f.to = core
	GuardiaoFoes.on_spawn(self, f) # monstros novos e fases de chefe (guardiao_foes.gd)
	foes.append(f)
	return f

func step(delta: float) -> void:
	if not result.is_empty():
		return
	clock += delta
	for k in effects.keys():
		effects[k] -= delta
		if effects[k] <= 0.0:
			effects.erase(k)
			changed.emit()
	magic.tick(delta) # zonas, meteoros, muralhas, guardiões e recarga dos poderes
	if auto and wave > 0 and can_call() and foes.is_empty():
		auto_t -= delta
		if auto_t <= 0.0:
			call_wave()
	else:
		auto_t = AUTO_WAIT
	while not queue.is_empty() and queue[0].t <= clock:
		var q: Dictionary = queue.pop_front()
		_spawn(q.id, q.r, Db.enemies[q.id].flying, false, 1.0, String(q.get("trait", ""))) # a variação da onda agora vale de verdade
	var unseen := GuardiaoFoes.hide(self) # enterrados e velados saem da mira durante o turno das torres
	for c in towers:
		_tower_tick(c, towers[c], delta)
	foes.append_array(unseen)
	GuardiaoTowers.tick(self, delta) # veneno e aura do Estandarte
	_shots_tick(delta)
	for i in range(foes.size() - 1, -1, -1):
		if i < foes.size():
			_move(foes[i], delta)
	if queue.is_empty() and foes.is_empty() and not endless and wave >= GuardiaoData.WAVES:
		_finish(true)

func _move(f: Dictionary, delta: float) -> void:
	var e: Enemy = f.e
	if e.burn_time > 0.0:
		e.burn_time -= delta
		var before := e.hp
		var dead := e.take_damage(e.burn * delta, "magic", true)
		if f.get("burn_by") is Dictionary:
			f.burn_by.dmg += before - maxf(0.0, e.hp)
		if dead:
			_killed(f)
			return
	if f.trait == "regenera":
		f.calm += delta
		if f.calm > 1.5:
			e.hp = minf(e.hp_max, e.hp + e.hp_max * 0.06 * delta)
	GuardiaoFoes.tick(self, f, delta) # cura, tambor, necromante, túnel, véu, fases de chefe
	if e.stun_time > 0.0:
		e.stun_time -= delta
		return
	if magic.holds(f, delta): # parado numa Muralha ou por guardiões
		return
	var spd := e.speed * (1.35 if f.fly else 1.2) * (0.65 if effects.has("gelo") else 1.0)
	if e.slow_time > 0.0:
		e.slow_time -= delta
		spd *= 1.0 - e.slow_factor
	spd *= GuardiaoFoes.speed_mul(self, f) # tambor, fúria, túnel, investida e clima
	f.d += spd * delta
	var g: Vector2
	var total: float
	# voadores seguem a estrada pelo alto, mais rápidos (só o canhão não os alcança); rasantes voam reto (f.path)
	total = f.plen if f.has("path") else route_len[f.r]
	g = _along(f.path if f.has("path") else routes[f.r], f.d)
	f.k = f.d / total
	if f.d >= total:
		if f.trait != "tesouro": # o goblin do tesouro só foge com o ouro
			lives -= magic.leak((5 - int(GuardiaoData.bonus("boss_leak"))) if e.data.boss else 1) # Escudo da Brasa
		if visual:
			fx.ring(crystal.position + Vector2(0, -40), 30.0, Color("ff5040"))
			Sound.play("crumble")
		_release(f)
		changed.emit()
		if lives <= 0:
			lives = 0
			_finish(false)
		return
	var before := e.position
	e.grid_pos = g
	e.position = Iso.to_screen(g)
	if absf(e.position.x - before.x) > 0.05:
		e.facing = signf(e.position.x - before.x)

func _along(pts: PackedVector2Array, d: float) -> Vector2:
	for k in range(1, pts.size()):
		var seg := pts[k].distance_to(pts[k - 1])
		if d <= seg:
			return pts[k - 1].lerp(pts[k], d / seg)
		d -= seg
	return pts[pts.size() - 1]

func waves_done() -> int:
	return wave - (0 if queue.is_empty() and foes.is_empty() else 1)

func _finish(won: bool) -> void:
	if not result.is_empty():
		return
	result = GuardiaoData.finish(map_id, diff, won, lives, lives_max, waves_done(), endless)
	result.won = won
	result.wave = waves_done()
	if visual:
		Sound.play("victory" if won else "defeat")
	changed.emit()
	ended.emit(result)

## Desistir no meio (infinito: conta o recorde).
func give_up() -> void:
	_finish(false)


## Célula de cima de uma torre 2x2 centrada no mouse.
func origin_at(screen: Vector2) -> Vector2i:
	var g := Iso.to_grid(screen) - Vector2(1, 1)
	return Vector2i(roundi(g.x), roundi(g.y))

func _process(delta: float) -> void:
	if not paused:
		step(minf(delta, 0.05) * speed)
	for f in foes:
		f.e.animate(delta if not paused else 0.0)
	# câmera: WASD ou setas
	var dir := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if dir != Vector2.ZERO and result.is_empty():
		camera.position += dir.normalized() * 700.0 * delta / camera.zoom.x * 0.5
		_clamp_camera()
	queue_redraw()
	if Engine.get_process_frames() % 15 == 0:
		road.queue_redraw()

func next_preview() -> Array:
	if not can_call():
		return []
	return GuardiaoData.wave_plan(map_id, wave + 1, endless)

func cell_at(screen: Vector2) -> Vector2i:
	var g := Iso.to_grid(screen)
	return Vector2i(floori(g.x), floori(g.y))

func _unhandled_input(ev: InputEvent) -> void:
	if not result.is_empty():
		return
	if magic.input(ev): # mira de carta/poder e teclas Z, X, C
		return
	if ev is InputEventMouseMotion:
		hover = origin_at(get_global_mouse_position())
		if dragging:
			camera.position -= ev.relative / camera.zoom.x / get_window().content_scale_factor * get_window().content_scale_factor
			_clamp_camera()
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = ev.pressed
			return
		if not ev.pressed:
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_i = clampi(zoom_i + (1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else -1), 0, ZOOMS.size() - 1)
			_apply_zoom()
			return
		var c := cell_at(get_global_mouse_position())
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if build_id != "":
				if build(origin_at(get_global_mouse_position()), build_id):
					if not Input.is_key_pressed(KEY_SHIFT) or gold < GuardiaoData.build_cost(build_id):
						build_id = ""
				elif visual:
					Sound.play("down")
			elif occ.has(c):
				selected = occ[c]
				Sound.play("click")
			else:
				selected = Vector2i(-1, -1)
			changed.emit()
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			build_id = ""
			selected = Vector2i(-1, -1)
			changed.emit()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_ESCAPE:
				if build_id != "" or selected.x >= 0:
					build_id = ""
					selected = Vector2i(-1, -1)
				else:
					paused = not paused
				changed.emit()
			KEY_SPACE:
				call_wave()
			KEY_U:
				upgrade(selected)
			KEY_DELETE:
				sell(selected)
			KEY_T:
				GuardiaoTowers.cycle_prio(self, selected) # prioridade de alvo
			_:
				# 1 a 9 e 0: torres na ordem da loja; M: mercado
				var i: int = 9 if ev.keycode == KEY_0 else (GuardiaoData.TOWER_ORDER.size() if ev.keycode == KEY_M else ev.keycode - KEY_1)
				if i >= 0 and i <= GuardiaoData.TOWER_ORDER.size():
					build_id = GuardiaoData.TOWER_ORDER[i] if i < GuardiaoData.TOWER_ORDER.size() else "market"
					selected = Vector2i(-1, -1)
					changed.emit()

## Losango de 2x2 células a partir da de cima.
func _foot(c: Vector2i, col: Color, fill := true) -> void:
	var g := Vector2(c)
	var pts := PackedVector2Array([Iso.to_screen(g + Vector2(0.08, 0.08)), Iso.to_screen(g + Vector2(1.92, 0.08)), Iso.to_screen(g + Vector2(1.92, 1.92)), Iso.to_screen(g + Vector2(0.08, 1.92))])
	if fill:
		draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		draw_polyline(pts, col, 1.5)

func _cell(c: Vector2i, col: Color) -> void:
	var g := Vector2(c)
	draw_colored_polygon(PackedVector2Array([Iso.to_screen(g + Vector2(0.1, 0.1)), Iso.to_screen(g + Vector2(0.9, 0.1)), Iso.to_screen(g + Vector2(0.9, 0.9)), Iso.to_screen(g + Vector2(0.1, 0.9))]), col)

func _range(p: Vector2, r: float, col: Color) -> void:
	draw_set_transform(Iso.to_screen(p), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, r * Iso.HW * sqrt(2.0), Color(col, 0.12))
	draw_arc(Vector2.ZERO, r * Iso.HW * sqrt(2.0), 0, TAU, 64, Color(col, 0.7), 2.0)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	GuardiaoFoes.draw_under(self) # lava, altares, rota dos rasantes, auras dos monstros novos
	if build_id != "":
		for y in GuardiaoData.N:
			for x in GuardiaoData.N:
				var c := Vector2i(x + PAD, y + PAD)
				if not blocked.has(c) and not occ.has(c):
					_cell(c, Color(0.6, 1.0, 0.5, 0.08))
		if _inside(hover):
			var ok := can_build(hover) and gold >= GuardiaoData.build_cost(build_id)
			_foot(hover, Color(0.5, 1.0, 0.4, 0.35) if ok else Color(1.0, 0.3, 0.25, 0.35))
			if build_id != "market": _range(center(hover), GuardiaoData.tower_stats(build_id, 1).range, Color("8ef07a") if ok else Color("ff6050"))
	elif towers.has(selected) and towers[selected].id == "market":
		_foot(selected, Color("ffe27a"), false)
	elif towers.has(selected):
		var t: Dictionary = towers[selected]
		_range(center(selected), GuardiaoTowers.stats(self, selected, t).range, Color("ffe27a"))
		_foot(selected, Color("ffe27a"), false)
	GuardiaoTowers.draw(self) # linhas de sinergia e de aura do Estandarte
	# cargas de escudo: um arco azul por carga em volta do monstro
	for f in foes:
		if f.shield > 0 and f.e.visible:
			for k in int(f.shield):
				draw_arc(f.e.position + Vector2(0, -12), 11.0 + k * 3.0, PI * 1.1, PI * 1.9, 10, Color(0.6, 0.85, 1.0, 0.85), 1.5)

## Calçada de pedra célula a célula, meio-fio escuro onde encosta na grama, e a linha dos voadores.
func _draw_road() -> void:
	var dirs := [[Vector2i(0, -1), Vector2(0, 0), Vector2(1, 0)], [Vector2i(1, 0), Vector2(1, 0), Vector2(1, 1)],
		[Vector2i(0, 1), Vector2(1, 1), Vector2(0, 1)], [Vector2i(-1, 0), Vector2(0, 1), Vector2(0, 0)]]
	for c in road_cells:
		var g := Vector2(c)
		var pts := PackedVector2Array([Iso.to_screen(g), Iso.to_screen(g + Vector2(1, 0)), Iso.to_screen(g + Vector2(1, 1)), Iso.to_screen(g + Vector2(0, 1))])
		var uvs := PackedVector2Array()
		for p in pts:
			uvs.append(p / 128.0)
		road.draw_colored_polygon(pts, Color(0.92, 0.9, 0.86), uvs, cobble)
	for c in road_cells:
		var g := Vector2(c)
		for d in dirs:
			if not road_cells.has(c + d[0]):
				var a := Iso.to_screen(g + d[1])
				var b := Iso.to_screen(g + d[2])
				road.draw_line(a, b, Color(0.16, 0.13, 0.12, 0.95), 4.0)
				road.draw_line(a + Vector2(0, -3), b + Vector2(0, -3), Color(0.62, 0.58, 0.52, 0.9), 2.0)
	GuardiaoMaps.draw_bridges(self, road) # pontes sobre água e lava
	# setas discretas mostrando o sentido da marcha
	for r in routes:
		var walked := 3.0
		var total: float = 0.0
		for k in range(1, r.size()):
			total += r[k].distance_to(r[k - 1])
		while walked < total - 2.0:
			var a := _along(r, walked)
			var b := _along(r, walked + 0.6)
			var sa := Iso.to_screen(a)
			var dirv := (Iso.to_screen(b) - sa).normalized()
			var side := dirv.orthogonal() * 5.0
			road.draw_colored_polygon(PackedVector2Array([sa + dirv * 7.0, sa - dirv * 4.0 + side, sa - dirv * 4.0 - side]), Color(0.3, 0.26, 0.22, 0.35))
			walked += 6.0

func _flyers_soon() -> bool:
	for f in foes:
		if f.fly:
			return true
	for g in next_preview():
		if Db.enemies[g.id].flying:
			return true
	return false

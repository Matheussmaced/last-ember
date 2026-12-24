## Diretor do trailer: cada cena é gravada à parte com o Movie Maker do Godot.
## godot --path . --resolution 1920x1080 --write-movie <saida.avi> --fixed-fps 30 res://tests/trailer.tscn -- <cena>
## O mundo roda de verdade (monstros, torres, heróis); só a câmera e o roteiro são controlados daqui.
extends Node

const FPS := 30.0
var main: Node
var w: World
var shot := ""
var t := 0.0 ## segundos de cena gravada
var length := 5.0
var cam: Callable ## func(k: float) -> [posição na tela, zoom em pixels]
var beat: Callable ## func(k: float), chamado a cada quadro
var lock_dusk := -1.0 ## mantém o céu num ponto fixo do entardecer
var shake := 0.0
var hero_dir := Vector2.ZERO
var recording := false
var cover: ColorRect
var events: Array = [] ## [segundo, Callable]
var shake_seed := 0
var light_scale := 0.3

func _ready() -> void:
	shot = OS.get_cmdline_user_args()[0]
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.saver.path = "user://trailer_%s.json" % shot
	Game.saver.erase()
	Game.settings.merge({"fullscreen": false, "show_hints": false, "edge_pan": false, "zoom": 2, "day_seconds": 300, "music": 0, "effects": 85, "mute": false}, true)
	Sound.apply_volume()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	cover = ColorRect.new()
	cover.color = Color.BLACK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	main = load("res://scenes/main.tscn").instantiate()
	main.skip_intro = true
	add_child(main)
	await call("_" + shot)
	print("TRAILER_START ", Engine.get_process_frames())
	cover.visible = false
	recording = true

# ---------------------------------------------------------------- base

func boot(seed_text := "1207", level := 0, look := {}) -> void:
	Game.look = HeroClass.clean(look if not look.is_empty() else {"class": "guerreiro", "name": "Aldren", "cloth": "3a6fc8"})
	main.seed_text = seed_text
	main.start_game(false)
	w = main.world
	if level > 0:
		grow(level)
	Game.stats.level = 12
	for i in 10: w.step(0.05)
	for b in w.buildings.list:
		b.hp = b.max_hp()
	w.units.hero.hp = w.units.hero.max_hp()
	w.speed = 0 # o mundo segue desenhando; a simulação anda por aqui
	w.follow = false
	if not OS.has_environment("KEEPUI"): main.ui.visible = false
	w.exploration.reveal(Vector2(World.START_HALL), 48.0)

func grow(level: int) -> void:
	var hall: Building = w.villages.capital().hall
	hall.level = level
	hall.refresh()
	Game.stock.amounts = {"wood": 9000, "stone": 9000, "iron": 1900, "food": 3900, "gold": 1900}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var list := ["house", "house", "barracks", "farm", "archer_tower", "sawmill", "house", "blacksmith", "mage_tower", "house", "cannon_tower", "warehouse", "temple", "quarry", "house", "archer_tower", "house", "tavern", "market", "farm", "house", "mage_tower", "cannon_tower", "house"]
	for id in list:
		if not Db.buildings.has(id):
			continue
		for k in 500:
			var c := World.START_HALL + Vector2i(rng.randi_range(-15, 15), rng.randi_range(-15, 15))
			var d: BuildingData = Db.buildings[id]
			var gap := true
			for y in range(-1, d.size + 1):
				for x in range(-1, d.size + 1):
					gap = gap and not w.buildings.occupied.has(c + Vector2i(x, y))
			if gap and w.buildings.placement_error(d, c) == "":
				w.buildings.add(d, c, mini(level, d.max_level))
				break
	for k in 16:
		w.units.spawn("villager", w.free_near(World.START_HALL + Vector2i(k % 6 - 2, 5)), w.villages.capital())
	var v := w.units.idle_villagers()
	for k in v.size():
		w.units.assign(["wood", "food", "stone", "wood", "gold"][k % 5], [v[k]])

func heroes(classes := ["guerreira", "arqueiro", "mago", "sacerdote", "assassino"]) -> Array:
	var out := []
	for i in classes.size():
		var u := w.champions.create(Champions.fresh(classes[i]), w.free_near(World.START_HALL + Vector2i(i - 2, 7)), w.villages.capital())
		u.hp = u.max_hp()
		out.append(u)
	return out

func g(v: Vector2) -> Vector2:
	return Iso.to_screen(v)

func hall_at() -> Vector2:
	return Vector2(World.START_HALL) + Vector2(1.5, 1.5)

func smooth(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)

func at(sec: float, f: Callable) -> void:
	events.append([sec, f])

## Avança a simulação antes da gravação (sem desenhar).
func warm(sec: float) -> void:
	var n := int(sec / 0.05)
	for i in n:
		w.step(0.05)

# ---------------------------------------------------------------- laço

func _process(delta: float) -> void:
	if not recording or w == null:
		return
	var dt := 1.0 / FPS
	var k := clampf(t / length, 0.0, 1.0)
	for e in events.duplicate():
		if t >= e[0]:
			events.erase(e)
			e[1].call()
	if beat.is_valid():
		beat.call(k)
	if lock_dusk >= 0.0:
		w.time_left = lock_dusk
	w.step(dt, hero_dir)
	if lock_dusk >= 0.0:
		w.time_left = lock_dusk
		w._update_light()
	# à noite as luzes das casas somadas apagam o azul da noite; no trailer ficam mais fracas
	if w.darkness() > 0.5:
		for b in w.buildings.list:
			if b.light: b.light.energy *= light_scale
		for v in w.villages.list:
			for s in v.decor:
				if s.get_child_count() > 0 and s.get_child(0) is PointLight2D: s.get_child(0).energy *= light_scale
	if cam.is_valid():
		var c: Array = cam.call(k)
		w.cam_pos = c[0]
		var s: float = get_window().content_scale_factor
		w.camera.zoom = Vector2.ONE * float(c[1]) / s
	shake = maxf(0.0, shake - dt * 1.8)
	shake_seed += 1
	w.camera.offset = Vector2(sin(shake_seed * 1.7) * 9.0, cos(shake_seed * 2.3) * 6.0) * shake * shake
	t += dt
	if t >= length + 0.2:
		Game.saver.erase()
		get_tree().quit()

# ---------------------------------------------------------------- cenas

## 1. Terras escuras: a câmera atravessa o reino apagado, quase noite.
func _abertura() -> void:
	boot("1207", 0)
	var a := Vector2(w.shrines.cells[0]) + Vector2(-10, 8)
	w.exploration.reveal(a, 40.0)
	w.exploration.reveal(a + Vector2(12, -8), 40.0)
	lock_dusk = 1.0
	length = 8.0
	cam = func(k): return [g(a.lerp(a + Vector2(12, -8), smooth(k))), lerpf(2.2, 2.8, k)]

## 2. Um santuário apagado, a câmera se aproxima devagar.
func _apagado() -> void:
	boot("1207", 0)
	var c := Vector2(w.shrines.cells[0]) + Vector2(0.5, 0.5)
	w.exploration.reveal(c, 24.0)
	lock_dusk = 1.0
	length = 5.5
	cam = func(k): return [g(c + Vector2(1.2 - 1.2 * smooth(k), 0.6 - 0.9 * smooth(k))), lerpf(2.4, 4.2, smooth(k))]

## 3. A última brasa: o Centro da Vila aceso na noite, a câmera se afasta e revela a vila.
func _brasa() -> void:
	boot("1207", 3)
	lock_dusk = 1.0
	warm(2.0)
	var c := hall_at()
	length = 7.0
	cam = func(k): return [g(c + Vector2(0.0, -0.5) + Vector2(2.0, 2.0) * smooth(k)), lerpf(5.0, 2.0, smooth(k))]

## 4. A vila de dia: moradores trabalhando, câmera desliza na diagonal.
func _vila() -> void:
	boot("1207", 5)
	warm(12.0)
	var c := hall_at()
	length = 7.0
	cam = func(k): return [g(c + Vector2(-9, 5).lerp(Vector2(6, -6), k)), 3.0]

## 5. Construção em ritmo de "timelapse": casas brotam uma a uma.
func _obra() -> void:
	boot("1207", 2)
	warm(4.0)
	var c := hall_at() + Vector2(4, 4)
	length = 4.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ids := ["house", "farm", "house", "archer_tower", "house", "sawmill", "house", "mage_tower"]
	for i in ids.size():
		var id: String = ids[i]
		at(0.3 + i * 0.5, func():
			var d: BuildingData = Db.buildings[id]
			for n in 300:
				var cell := Vector2i(c) + Vector2i(rng.randi_range(-7, 7), rng.randi_range(-6, 6))
				if w.buildings.placement_error(d, cell) == "":
					var b = w.buildings.add(d, cell, 2)
					if b:
						w.fx.burst(b.position + Vector2(0, -20), Color("ffd890"), 26)
					Sound.play("place")
					break)
	cam = func(k): return [g(c + Vector2(-1, -1) * k), lerpf(3.0, 3.4, k)]

## 6. Apresentação dos heróis: lado a lado, a câmera desliza e cada um golpeia na sua vez.
func _herois() -> void:
	boot("1207", 4)
	var list := heroes(["guerreiro", "arqueiro", "mago", "guerreira", "sacerdote", "assassino"])
	var base := hall_at() + Vector2(-4, 9)
	for i in list.size():
		var u: Unit = list[i]
		u.grid_pos = base + Vector2(i, -i) * 1.25
		u.position = g(u.grid_pos)
		u.home = u.grid_pos
		u.post = u.grid_pos
		u.clear_orders()
		u.facing = Vector2(1, 1)
		var who := u
		at(0.5 + i * 0.75, func(): who.strike = 0.35)
	length = 5.5
	var a := base + Vector2(0.5, 0.5)
	var b := base + Vector2(5, -5) * 1.25 + Vector2(0.5, 0.5)
	cam = func(k): return [g(a.lerp(b, smooth(k))) + Vector2(0, -14), lerpf(5.0, 4.4, k)]
	beat = func(k):
		for u in list: u.facing = Vector2(1, 1)

## 7. Cavalgada por terras geladas.
func _cavalgada() -> void:
	boot("107", 0, {"name": "Aldren", "visual": 1})
	Game.mount = 2
	Game.riding = true
	var h := w.units.hero
	h.grid_pos = hall_at() + Vector2(-9, 9)
	h.position = g(h.grid_pos)
	w.exploration.reveal(h.grid_pos + Vector2(10, -4), 40.0)
	hero_dir = Vector2(1.0, -0.35).normalized()
	length = 5.0
	cam = func(k): return [h.position + Vector2(70, -10), 3.4]

## 8. Entardecer: o sino toca e o céu fica alaranjado.
func _entardecer() -> void:
	boot("1207", 5)
	warm(8.0)
	w.time_left = 30.0
	length = 5.5
	var c := hall_at()
	cam = func(k): return [g(c + Vector2(3, 3) + Vector2(-2, -2) * k), lerpf(3.2, 2.2, smooth(k))]
	beat = func(k): w.time_left = lerpf(30.0, 6.0, k)

## Prepara uma noite de verdade e avança até os monstros chegarem perto da vila.
func night(wave: int, level := 5, near := 22.0) -> void:
	boot("1207", level)
	heroes(["guerreira", "arqueiro", "mago", "guerreiro", "assassino", "sacerdote"])
	Game.wave = wave
	w.time_left = 0.0
	w.step(0.05)
	for i in 1200:
		w.step(0.05)
		var close := w.enemies.active.filter(func(e): return e.alive and e.camp < 0 and e.grid_pos.distance_to(hall_at()) < near)
		if close.size() >= 6:
			break

## Centro do grupo mais denso de monstros a até r da vila.
func horde_focus(r: float) -> Vector2:
	var list: Array = w.enemies.active.filter(func(e): return e.alive and e.camp < 0 and e.grid_pos.distance_to(hall_at()) < r)
	var best := hall_at()
	var most := 0
	for e in list:
		var sum := Vector2.ZERO
		var n := 0
		for o in list:
			if o.grid_pos.distance_to(e.grid_pos) < 5.0:
				sum += o.grid_pos
				n += 1
		if n > most:
			most = n
			best = sum / n
	return best

func horde_mid(r: float) -> Vector2:
	var mid := Vector2.ZERO
	var n := 0
	for e in w.enemies.active:
		if e.alive and e.camp < 0 and e.grid_pos.distance_to(hall_at()) < r:
			mid += e.grid_pos
			n += 1
	return mid / n if n > 0 else hall_at()

## Um bando que marcha para a vila (sem noite de verdade: só o céu escuro).
func raid(from: Vector2, n: int) -> Array:
	var ids := ["orc", "skeleton", "goblin", "barbarian", "wolf", "zombie", "dark_archer", "spider", "orc", "skeleton"]
	var out := []
	for i in n:
		var at := from + Vector2(i % 6, i / 6) * 1.1 + Vector2(sin(i * 3.1), cos(i * 1.7)) * 0.4
		var e: Enemy = w.enemies.spawn(ids[i % ids.size()], Vector2(w.free_near(Vector2i(at))) + Vector2(0.5, 0.5))
		out.append(e)
	return out

func mid_of(list: Array) -> Vector2:
	var s := Vector2.ZERO
	var n := 0
	for e in list:
		if is_instance_valid(e) and e.alive:
			s += e.grid_pos
			n += 1
	return s / n if n > 0 else hall_at()

## 9. A horda marcha na escuridão, a câmera recua à frente dela.
func _horda() -> void:
	boot("1207", 4)
	lock_dusk = 1.0
	var from := hall_at() + Vector2(-20, -14)
	w.exploration.reveal(from, 30.0)
	var band := raid(from, 30)
	warm(3.0)
	var focus := mid_of(band)
	length = 6.0
	cam = func(k):
		focus = focus.lerp(mid_of(band), 0.08)
		return [g(focus) + Vector2(0, -10), lerpf(4.6, 3.6, smooth(k))]

## 10. Torres disparando contra a onda.
func _torres() -> void:
	night(12, 5, 16.0)
	var focus := horde_focus(18.0)
	length = 3.5
	cam = func(k):
		focus = focus.lerp(horde_focus(18.0), 0.04)
		return [g(focus.lerp(hall_at(), 0.3)), lerpf(3.4, 3.8, k)]

## 11. Heróis contra o bando, bem de perto.
func _luta() -> void:
	boot("1207", 4)
	lock_dusk = 1.0
	var spot := hall_at() + Vector2(-6, 6)
	var band := raid(spot + Vector2(3, 3), 14)
	var champs := heroes(["guerreiro", "guerreira", "assassino", "mago", "arqueiro", "sacerdote"])
	for i in champs.size():
		champs[i].grid_pos = Vector2(w.free_near(Vector2i(spot) + Vector2i(i % 3, i / 3)))
		champs[i].position = g(champs[i].grid_pos)
	w.units.order_move(champs, spot + Vector2(3, 3), true)
	warm(1.6)
	var focus := (mid_of(band) + mid_of(champs)) / 2.0
	length = 4.0
	cam = func(k):
		focus = focus.lerp((mid_of(band) + mid_of(champs)) / 2.0, 0.06)
		return [g(focus) + Vector2(0, -12), lerpf(5.0, 5.6, k)]

## 12. Chefe: surge na noite, ruge, a tela treme.
func _chefe() -> void:
	night(10, 5, 30.0)
	var c := hall_at() + Vector2(8, 9)
	w.exploration.reveal(c, 20.0)
	var boss: Enemy = w.enemies.spawn("dragon" if Db.enemies.has("dragon") else "black_knight", c + Vector2(4, 4), 3.0)
	length = 4.5
	at(1.2, func():
		Sound.play("roar")
		shake = 1.0)
	cam = func(k): return [boss.position + Vector2(0, -40), lerpf(2.6, 4.0, smooth(clampf(k * 1.4, 0.0, 1.0)))]

## 13. O explorador acende um santuário.
func _santuario() -> void:
	boot("1207", 0)
	var k0 := 0
	var c := Vector2(w.shrines.cells[k0]) + Vector2(0.5, 0.5)
	w.exploration.reveal(c, 24.0)
	var h := w.units.hero
	h.grid_pos = c + Vector2(2.2, 0.4)
	h.position = g(h.grid_pos)
	h.facing = Vector2(-1, -1)
	lock_dusk = 1.0
	length = 6.0
	at(2.0, func():
		Game.shrines.append(k0)
		w.shrines.refresh()
		Sound.play("upgrade")
		w.fx.burst(w.shrines.sprites[k0].position + Vector2(0, -50), Color("ffb040"), 60)
		w.fx.ring(w.shrines.sprites[k0].position, 90.0, Color("ffb040"))
		shake = 0.5)
	cam = func(k): return [g(c + Vector2(0.6, 0.6)) + Vector2(0, -30), lerpf(3.0, 4.4, smooth(k))]

## 14. O reino ao amanhecer, visto do alto.
func _reino() -> void:
	boot("1207", 6)
	Game.day = 3
	warm(10.0)
	w.time_left = Game.settings.day_seconds - 6.0
	length = 7.0
	var c := hall_at()
	cam = func(k): return [g(c + Vector2(1, 1)), lerpf(3.4, 1.4, smooth(k))]
	beat = func(k): w.time_left = Game.settings.day_seconds - lerpf(6.0, 16.0, k)

## 15. Cartela final: título que acende e o convite.
func _titulo() -> void:
	await card(true, 8.5)

## Logo rápido no meio do trailer (só o título).
func _logo() -> void:
	await card(false, 3.2)

func card(cta: bool, sec: float) -> void:
	boot("1207", 0)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var c := EndCard.new(false, 7, false)
	c.cta = cta
	layer.add_child(c)
	length = sec
	cam = func(k): return [w.units.hero.position, 2.0]

class EndCard extends LoadingScreen:
	var cta := true
	func _draw() -> void:
		super()
		var h := size.y
		var k := maxi(2, int(h / 120.0))
		var on := clampf((t - 0.3) / 1.2, 0.0, 1.0)
		var y := h * 0.19
		_title("LAST", k, y, Color(0.94, 0.89, 0.75, on))
		var heat := Color("ffc83a").lerp(Color("ff9a2a"), 0.5 + 0.5 * sin(t * 2.2))
		heat.a = on
		_title("EMBER", k * 2 + 1, y + 9.0 * k, heat)
		if not cta:
			return
		var a := clampf((t - 3.2) / 1.0, 0.0, 1.0)
		_title("VENHA SE AVENTURAR", k - 1, y + 9.0 * k + 9.0 * (k * 2 + 1) + 14.0, Color(0.96, 0.92, 0.82, a))
		var b := clampf((t - 5.0) / 1.0, 0.0, 1.0)
		_title("EM BREVE PARA PC", maxi(1, k - 2), y + 9.0 * k + 9.0 * (k * 2 + 1) + 9.0 * (k - 1) + 24.0, Color(1.0, 0.75, 0.4, 0.9 * b))

## Camada de interface: HUD, janelas e entrada de mouse/teclado. Só lê o estado e chama os sistemas.
class_name UIManager
extends CanvasLayer

var main: Node
var world: World
var root: Control
var hud: Hud
var window: Control
var window_name := ""
var toasts: VBoxContainer
var drag_from := Vector2.INF
var dragging := false
var panning := false
var groups: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = UITheme.build()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	toasts = VBoxContainer.new()
	root.add_child(toasts)
	toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toasts.offset_top = 40
	toasts.add_theme_constant_override("separation", 2)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.message.connect(toast)
	Events.upgraded.connect(_on_upgraded)
	Events.night_ended.connect(_on_night_ended)
	Events.demo_finished.connect(func(): open("demo_end"))
	Events.night_started.connect(_on_night_started)
	for s in [Events.stock_changed, Events.inventory_changed, Events.talents_changed, Events.buildings_changed, Events.gear_changed]:
		s.connect(_refresh_window)

func toast(text: String) -> void:
	for c in toasts.get_children():
		if c.get_meta("text", "") == text and not c.is_queued_for_deletion():
			c.free()
	var p := PanelContainer.new()
	p.set_meta("text", text)
	p.add_theme_stylebox_override("panel", UITheme.box("card", 4, Vector2(8, 3)))
	p.add_child(UI.label(text))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toasts.add_child(p)
	if toasts.get_child_count() > 3:
		toasts.get_child(0).free()
	var tw := p.create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

func show_main_menu() -> void:
	open("menu")

func enter_game(w: World) -> void:
	world = w
	groups = {}
	close(true)
	hud = Hud.new()
	hud.ui = self
	root.add_child(hud)
	root.move_child(hud, 0)
	if w.new_game and Game.settings.show_hints:
		open("help")

func leave_game() -> void:
	close(true)
	if hud:
		hud.queue_free()
		hud = null
	world = null

func open(name: String) -> void:
	if name != window_name and name not in ["menu", "results", "upgrade"]:
		Sound.play("open")
	close(true)
	for c in toasts.get_children():
		if name != window_name:
			c.queue_free()
	window_name = name
	window = Panels.create(self, name)
	root.add_child(window)
	root.move_child(toasts, -1)
	if world and not Versus.active: # no 1v1 o tempo não para para ninguém
		get_tree().paused = true

func toggle(name: String) -> void:
	if window_name == name:
		close()
	else:
		open(name)

func close(force := false) -> void:
	# Fora de uma partida, fechar volta ao menu principal.
	if not force and world == null:
		open("menu")
		return
	if window:
		window.queue_free()
		window = null
	window_name = ""
	get_tree().paused = false

func _refresh_window() -> void:
	if window and window_name in ["build", "inventory", "talents", "village", "craft", "heroes", "stable"]:
		_reopen.call_deferred(window_name)

func _reopen(name: String) -> void:
	if window_name == name:
		open(name)

func _on_upgraded(b: Building, changes: PackedStringArray) -> void:
	if Versus.active:
		toast("%s agora é nível %d!" % [b.data.display_name, b.level])
		return
	Panels.upgrade = {"name": b.village.name if b.data.id == "town_hall" else b.data.display_name, "level": b.level, "sprite": b.sprite_id(), "changes": changes}
	open("upgrade")

func _on_night_started(wave: int) -> void:
	toast("Anoiteceu! Onda %d: defenda suas vilas!" % wave)

func _on_night_ended(report: Dictionary) -> void:
	if Versus.active:
		return
	Panels.last_report = report
	open("demo_end" if report.victory and Game.demo_over() else "results")

func to_world(p: Vector2) -> Vector2:
	return world.get_canvas_transform().affine_inverse() * p

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		Game.settings.fullscreen = not Game.settings.fullscreen
		Game.save_settings()
		return
	if world == null:
		return
	if Versus.watching():
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			toggle("pause")
		elif window == null:
			Versus.handle_input(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event)
	elif window == null and (event is InputEventMouseButton or event is InputEventMouseMotion):
		_mouse(event)

func _key(event: InputEventKey) -> void:
	var keys := {KEY_B: "build", KEY_I: "inventory", KEY_C: "character", KEY_T: "talents", KEY_M: "map", KEY_V: "village", KEY_F: "craft", KEY_H: "help", KEY_K: "heroes", KEY_J: "stable"}
	var code: int = event.physical_keycode
	if code == KEY_ESCAPE:
		if window:
			close()
		elif world.build_id != "":
			world.cancel_build()
		elif world.selected or not world.selection.is_empty():
			world.select_building(null)
		else:
			open("pause")
	elif keys.has(code):
		toggle(keys[code])
	elif window:
		return
	elif code >= KEY_1 and code <= KEY_9:
		if event.ctrl_pressed:
			groups[code] = world.selection.duplicate()
			toast("Grupo %d: %d unidades" % [code - KEY_0, world.selection.size()])
		elif groups.has(code):
			world.select_units(groups[code].filter(func(u): return is_instance_valid(u) and u.alive))
	else:
		match code:
			KEY_N:
				if not world.is_night:
					if Versus.active:
						Versus.press_ready()
					else:
						open("prepare")
			KEY_E: world.interact()
			KEY_X: _say(world.actions.sit())
			KEY_G: _say(world.actions.camp())
			KEY_Q: world.use_item("potion")
			KEY_R: use_skill()
			KEY_Y: toggle_ride()
			KEY_P: toggle_routes()
			KEY_U: hud.toggle_all_folds()
			KEY_TAB:
				if event.shift_pressed: hud.hero_bar.attack()
				else: hud.hero_bar.select_all()
			KEY_Z: next_idle()
			KEY_SPACE: focus_hero()
			KEY_PAUSE, KEY_L: hud._toggle_pause()
			KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: hud._cycle_speed()

func _say(err: String) -> void:
	if err != "":
		toast(err)

## R: chama um herói para o inimigo sob o mouse (ou o mais próximo do explorador).
func use_skill() -> void:
	var champions := world.champions
	var e := world.enemy_at(world.get_global_mouse_position())
	if e == null:
		e = champions.enemy_near(Iso.to_grid(world.get_global_mouse_position()), 5.0)
	if e == null:
		e = champions.enemy_near(world.units.hero.grid_pos, 16.0)
	_say(champions.call_to(e))

func toggle_routes() -> void:
	world.routes.toggle(not world.routes.visible)
	if world.routes.visible:
		toast("Linhas vermelhas: por onde os monstros vêm esta noite. P esconde.")

func toggle_ride() -> void:
	if Game.mount == 0:
		open("stable")
		return
	Game.riding = not Game.riding
	if Game.riding:
		world.actions.stop()
	toast("Montou no %s." % Game.MOUNTS[Game.mount - 1].name.to_lower() if Game.riding else "Desmontou.")

func focus_hero() -> void:
	world.follow = true
	world.cam_pos = world.units.hero.position
	if world.units.hero.alive:
		world.select_units([world.units.hero])

func next_idle() -> void:
	var idle := world.units.idle_villagers()
	if idle.is_empty():
		toast("Nenhum morador parado.")
		return
	var at := idle.find(world.selection[0]) if world.selection.size() == 1 else -1
	var u: Unit = idle[(at + 1) % idle.size()]
	world.select_units([u])
	world.move_camera(u.position)

func _mouse(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var p := to_world(event.position)
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					if world.build_id != "":
						world.click_world(p)
						drag_from = event.position if world.build_id == "wall" else Vector2.INF
					elif event.double_click:
						drag_from = Vector2.INF
						world.click_world(p, false, true)
					else:
						drag_from = event.position
				elif drag_from != Vector2.INF:
					if dragging:
						var a := to_world(drag_from)
						world.box_select(Rect2(a, p - a).abs(), event.shift_pressed)
					elif world.build_id == "":
						world.click_world(p, event.shift_pressed)
					_end_drag()
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					if world.build_id != "":
						world.cancel_build()
					else:
						world.command(p)
			MOUSE_BUTTON_MIDDLE:
				panning = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed: main.change_zoom(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed: main.change_zoom(-1)
	elif event is InputEventMouseMotion:
		if panning:
			world.move_camera(world.cam_pos - event.relative / world.camera.zoom)
		elif drag_from != Vector2.INF:
			if world.build_id == "wall":
				world.place_at(to_world(event.position), true)
			elif world.build_id == "" and (dragging or event.position.distance_to(drag_from) > 5.0):
				dragging = true
				hud.drag = Rect2(drag_from, event.position - drag_from).abs()
				hud.queue_redraw()

func _end_drag() -> void:
	drag_from = Vector2.INF
	dragging = false
	if hud:
		hud.drag = Rect2()
		hud.queue_redraw()

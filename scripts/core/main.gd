## Raiz do jogo: alterna entre menu, criação do personagem e continente; cuida da escala da janela.
extends Node

var world: World
var ui: UIManager
var seed_text := "" ## semente digitada para o próximo mundo
var skip_intro := false ## testes e capturas pulam a abertura

func _ready() -> void:
	Game.apply_settings()
	Versus.main = self
	# cursor próprio: seta de bronze; espada sobre inimigos (forma CROSS)
	Input.set_custom_mouse_cursor(load("res://assets/ui/cursor_arrow.png"), Input.CURSOR_ARROW, Vector2(4, 3))
	Input.set_custom_mouse_cursor(load("res://assets/ui/cursor_arrow.png"), Input.CURSOR_POINTING_HAND, Vector2(4, 3))
	Input.set_custom_mouse_cursor(load("res://assets/ui/cursor_arrow_attack.png"), Input.CURSOR_CROSS, Vector2(4, 3))
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(960, 540)
	get_window().size_changed.connect(apply_scale)
	ui = UIManager.new()
	ui.main = self
	add_child(ui)
	apply_scale()
	if skip_intro or DisplayServer.get_name() == "headless":
		ui.show_main_menu()
	else:
		_intro()

## Abertura: carrega de verdade os desenhos (e dá tempo de a tela ser vista), depois entra no menu.
func _intro() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var holder := Control.new()
	holder.theme = UITheme.build()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	var screen := MenuBackdrop.new(true, true)
	holder.add_child(screen)
	layer.add_child(holder)
	add_child(layer)
	await get_tree().process_frame
	var keys: Array = []
	for k in Db.scenery:
		keys.append("scenery/" + k)
	for k in Db.sprites:
		keys.append("units/" + k)
	for i in keys.size():
		Db.tex(keys[i])
		if i % 30 == 0:
			screen.set_progress(0.05 + 0.8 * i / keys.size(), "Carregando desenhos")
			await get_tree().process_frame
	screen.set_progress(0.95, "Acendendo as brasas")
	await get_tree().create_timer(0.5, true).timeout
	screen.set_progress(1.0, "Pronto")
	while screen.t < 3.0 or screen.shown < 0.999:
		await get_tree().process_frame
	if not Versus.active:
		ui.show_main_menu()
	var fade := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_property(screen, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(layer.queue_free)

## Interface em múltiplos inteiros; o mundo tem zoom próprio, também inteiro.
func apply_scale() -> void:
	var win := get_window()
	var base := maxi(1, mini(win.size.y / 360, win.size.x / 640))
	# tamanho escolhido nas configurações; nunca abaixo de 1 nem acima do que deixa uma tela de 560x315 para o HUD
	var pick: Array = Game.HUD_SIZES[clampi(int(Game.settings.get("hud_size", 0)), 0, Game.HUD_SIZES.size() - 1)]
	var s := clampf(base * float(pick[1]), 1.0, minf(win.size.y / 315.0, win.size.x / 560.0))
	win.content_scale_factor = s
	if world:
		var k: int = int(Game.settings.zoom)
		if k <= 0:
			k = maxi(1, roundi(win.size.y / 540.0))
		world.camera.zoom = Vector2.ONE * (float(k) / s)

func change_zoom(step: int) -> void:
	var k := int(round(world.camera.zoom.x * get_window().content_scale_factor))
	Game.settings.zoom = clampi(k + step, 1, 5)
	apply_scale()

## Com "animated", mostra a tela de carregamento enquanto o mundo é gerado.
func start_game(continue_save: bool, animated := false) -> void:
	var loading: CanvasLayer = null
	var screen: LoadingScreen = null
	if animated:
		loading = CanvasLayer.new()
		loading.layer = 100
		# continua rodando se a partida abrir pausada (janela de boas-vindas)
		loading.process_mode = Node.PROCESS_MODE_ALWAYS
		screen = MenuBackdrop.new(true, true)
		var holder := Control.new()
		holder.theme = UITheme.build()
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(screen)
		loading.add_child(holder)
		add_child(loading)
		screen.set_progress(0.3, "Preparando o mundo")
		await get_tree().create_timer(0.9, true).timeout
	if continue_save:
		if not Game.load_game():
			ui.toast("Não foi possível carregar o salvamento.")
			return
	else:
		Game.saver.erase()
		Game.new_state()
		Game.set_seed_text(seed_text)
		seed_text = ""
	if screen:
		screen.set_progress(0.6, "Gerando terreno, florestas e vilas")
		await get_tree().process_frame
		await get_tree().process_frame
	_clear_world()
	world = World.new()
	add_child(world)
	move_child(world, 0)
	apply_scale()
	ui.enter_game(world)
	if screen:
		# o mundo espera parado atrás da tela até o carregamento fechar (mínimo de 3 s)
		world.process_mode = Node.PROCESS_MODE_DISABLED
		ui.hud.modulate.a = 0.0
		var steps := [[0.8, "Acendendo as tochas"], [0.95, "Chamando os moradores"], [1.0, "Pronto"]]
		for s in steps:
			screen.set_progress(s[0], s[1])
			await get_tree().create_timer(0.55, true).timeout
		while screen.t < 3.0 or screen.shown < 0.999:
			await get_tree().process_frame
		world.process_mode = Node.PROCESS_MODE_INHERIT
		_enter_animation(screen, loading)

func to_menu() -> void:
	if world:
		world.save_game()
	_clear_world()
	ui.show_main_menu()

func _clear_world() -> void:
	get_tree().paused = false
	if world:
		ui.leave_game()
		remove_child(world)
		world.queue_free()
		world = null

## Modo Guardião da Brasa: partida curta num mapa de rota, sem o continente.
var guard: Guardiao
var guard_hud: GuardiaoHud

func start_guardiao(map_id: String, diff: int, endless: bool) -> void:
	if world:
		world.save_game() # o salvamento do jogo normal nunca se perde por causa deste modo
	_clear_world()
	_clear_guardiao()
	ui.close(true)
	guard = Guardiao.new()
	guard.setup(map_id, diff, endless)
	add_child(guard)
	guard_hud = GuardiaoHud.new()
	guard_hud.guard = guard
	guard_hud.main = self
	ui.root.add_child(guard_hud)
	ui.root.move_child(guard_hud, 0)

func leave_guardiao() -> void:
	_clear_guardiao()
	ui.open("guardiao")

func _clear_guardiao() -> void:
	if guard_hud:
		guard_hud.queue_free()
		guard_hud = null
	if guard:
		remove_child(guard)
		guard.queue_free()
		guard = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if world:
			world.save_game()
			Game.save_settings()
		get_tree().quit()

## Entrada no jogo: a tela de carregamento esmaece enquanto a câmera se aproxima da vila e a interface surge.
func _enter_animation(screen: LoadingScreen, loading: CanvasLayer) -> void:
	var target := world.camera.zoom
	world.camera.zoom = target * 1.5
	var tween := create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(screen, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_property(world.camera, "zoom", target, 2.0).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween.tween_property(ui.hud, "modulate:a", 1.0, 1.0).set_delay(0.8)
	tween.chain().tween_callback(func():
		loading.queue_free()
		apply_scale())

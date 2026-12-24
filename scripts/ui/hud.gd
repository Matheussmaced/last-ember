## HUD enxuta: herói, recursos, relógio, minimapa, atalhos e um painel que só aparece com algo selecionado.
class_name Hud
extends Control

const JOBS := {Unit.Job.IDLE: "Parado", Unit.Job.MOVE: "Andando", Unit.Job.GUARD_MOVE: "Avançando", Unit.Job.ATTACK: "Lutando", Unit.Job.BUILD: "Construindo", Unit.Job.FARM: "Na lavoura", Unit.Job.SHELTER: "Indo se abrigar"}
var ui: UIManager
var drag := Rect2()
var stock_labels: Dictionary = {}
var pop_label: Label
var clock: Label
var clock_icon: TextureRect
var day_bar: ProgressBar
var night_button: TextureButton
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var name_label: Label
var level_label: Label
var portrait_holder: Control
var portrait_key := ""
var skill_label: Label
var skill_button: TextureButton
var potion_label: Label
var idle_button: TextureButton
var idle_label: Label
var badges: Dictionary = {}
var hint: Label
var hint_box: PanelContainer
var selection: PanelContainer
var hero_bar: HeroBar
var selection_box: HBoxContainer
var selection_key := ""
var clock_time: Label
var pause_button: TextureButton
var speed_button: TextureButton
var speed_label: Label
var clock_panel: PanelContainer
var last_speed := 1
var task_box: PanelContainer
var task_title: Label
var task_how: Label
var task_bar: ProgressBar
var task_count: Label
var task_go: Button
var task_key := ""
var tip_box: PanelContainer
var map_panel: PanelContainer
var tip_text: Label
var tip_timer := 45.0
var tip_index := 0
var tip_closed := false
var clock_controls: Control
var boss_label: Label
var boss_wave := -1
var task_body: Control
var task_mini: Label
var mini_map: Control
var menu_bar: Control
var menu_buttons: Array = [] ## [botão, tecla, texto, (selo)]
const TIPS := [
	"Use o botão Construir para expandir a vila.",
	"Cada casa abriga mais moradores a cada nível, até 4.",
	"Antes de anoitecer, toque o sino para ver de onde vêm os monstros.",
	"Melhorar o Centro da Vila libera prédios e níveis novos.",
	"Heróis são chamados no Quartel e chegam andando.",
	"Arraste com o mouse para selecionar vários moradores.",
	"Na Prefeitura você decreta impostos, mutirões e festas.",
	"Recursos em volta da vila brotam de novo com o tempo.",
	"Clique com o botão direito para mandar a seleção andar ou coletar.",
	"Equipamentos dos heróis ficam no baú, em Heróis (K).",
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_corner()
	_resource_strip()
	_clock_corner()
	_buttons()
	var map := Minimap.new(ui.world, Vector2(128, 64))
	mini_map = map
	var map_fold := _fold_button("map", "Recolher o minimapa")
	map_fold.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	map_panel = _panel(UI.row([map, map_fold], 3), Vector2(6, 6))
	_place(map_panel, Control.PRESET_BOTTOM_RIGHT)
	hint = UI.label("")
	hint_box = PanelContainer.new()
	hint_box.add_theme_stylebox_override("panel", UITheme.box("card", 4, Vector2(8, 3)))
	hint_box.add_child(hint)
	_place(hint_box, Control.PRESET_CENTER_BOTTOM)
	selection_box = UI.row([], 8)
	selection = _panel(selection_box, Vector2(9, 8))
	_place(selection, Control.PRESET_CENTER_BOTTOM)
	selection.visible = false
	Events.selection_changed.connect(func(): selection_key = "")
	_apply_folds()

func _panel(child: Control, pad := Vector2(9, 6), style := "panel") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(style, 8, pad))
	p.add_child(child)
	return p

func _place(c: Control, preset: int, margin := 4) -> void:
	add_child(c)
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, margin)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM] else (Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_CENTER_BOTTOM, Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END

func _hero_corner() -> void:
	hp_bar = UI.bar(92, "red")
	xp_bar = UI.bar(92, "blue")
	name_label = UI.label("")
	name_label.add_theme_color_override("font_shadow_color", UITheme.INK)
	for d in [[hp_bar, Vector2(48, 20)], [xp_bar, Vector2(48, 30)]]:
		d[0].position = d[1]
		d[0].size = Vector2(92, 9)
		add_child(d[0])
	name_label.add_theme_stylebox_override("normal", UITheme.box("card", 4, Vector2(5, 1)))
	name_label.position = Vector2(52, 3)
	add_child(name_label)
	var ring := TextureButton.new()
	ring.texture_normal = Db.tex("ui/portrait")
	ring.position = Vector2(4, 4)
	ring.tooltip_text = "Herói: atributos (C)"
	ring.pressed.connect(func(): ui.open("character"))
	add_child(ring)
	portrait_holder = Control.new()
	portrait_holder.position = Vector2(6, 6)
	portrait_holder.size = Vector2(40, 40)
	portrait_holder.clip_contents = true
	portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_child(portrait_holder)
	level_label = UI.label("1", UITheme.GOLD)
	var lv := PanelContainer.new()
	lv.add_theme_stylebox_override("panel", UITheme.box("card_on", 4, Vector2(4, 0)))
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(level_label)
	lv.position = Vector2(36, 38)
	add_child(lv)
	skill_button = UI.round_button("ui/i_sword", "", func(): ui.use_skill())
	skill_button.position = Vector2(60, 42)
	add_child(skill_button)
	skill_label = _corner(skill_button, "R")
	var potion := UI.round_button("icon_potion", "Poção: +70 de vida (Q)", func(): ui.world.use_item("potion"))
	potion.position = Vector2(87, 42)
	add_child(potion)
	potion_label = _corner(potion, "0")

func _corner(b: Control, text: String) -> Label:
	var l := UI.label(text, UITheme.GOLD)
	var box := UITheme.box("card", 3, Vector2(3, 0))
	l.add_theme_stylebox_override("normal", box)
	l.position = Vector2(14, 12)
	b.add_child(l)
	return l

func _resource_strip() -> void:
	var res := UI.row([], 9)
	for k in ResourceStock.KINDS:
		var l := UI.label("0")
		stock_labels[k] = l
		var pair := UI.row([UI.icon("icon_" + k, 12), l], 3)
		pair.mouse_filter = Control.MOUSE_FILTER_STOP
		res.add_child(pair)
	pop_label = UI.label("")
	var pop := UI.row([UI.icon("ui/i_people", 12), pop_label], 3)
	pop.tooltip_text = "Habitantes / vagas de moradia.\nConstrua casas para atrair moradores."
	pop.mouse_filter = Control.MOUSE_FILTER_STOP
	res.add_child(pop)
	_place(_panel(res, Vector2(11, 6), "pill"), Control.PRESET_CENTER_TOP)

func _clock_corner() -> void:
	clock_icon = UI.icon("ui/i_sun", 16)
	clock = UI.label("")
	clock_time = UI.label("", UITheme.DIM)
	day_bar = UI.bar(70, "gold")
	pause_button = UI.round_button("ui/i_pause", "Pausar / continuar (L)", func(): _toggle_pause())
	speed_button = UI.round_button("ui/i_fast", "Velocidade do jogo: x1, x2, x3 (+)", func(): _cycle_speed())
	speed_label = _corner(speed_button, "x1")
	night_button = UI.round_button("ui/i_bell", "Ver a próxima onda e anoitecer (N)", func(): ui.open("prepare"))
	var route_button := UI.round_button("ui/i_map", "Rota dos monstros: mostra por onde vêm esta noite (P)", func(): ui.toggle_routes())
	boss_label = UI.label("", UITheme.DIM)
	var top := UI.row([clock_icon, UI.column([UI.row([clock, clock_time], 6), day_bar, boss_label], 1), _fold_button("clock", "Recolher os botões do relógio")], 5)
	var controls := UI.row([pause_button, speed_button, route_button, night_button], 3)
	clock_controls = controls
	controls.alignment = BoxContainer.ALIGNMENT_END
	clock_panel = _panel(UI.column([top, controls], 3), Vector2(9, 6))
	_place(clock_panel, Control.PRESET_TOP_RIGHT)

func _toggle_pause() -> void:
	var w := ui.world
	if w.speed == 0:
		w.speed = last_speed
	else:
		last_speed = w.speed
		w.speed = 0
	ui.toast("Jogo pausado. A câmera continua livre." if w.speed == 0 else "Jogo continua.")

func _cycle_speed() -> void:
	var w := ui.world
	w.speed = 1 if w.speed >= 3 or w.speed == 0 else w.speed + 1
	last_speed = w.speed

## Hora do dia para o relógio: o dia vai das 06:00 às 18:00.
func _clock_text(w: World) -> String:
	var total := float(Game.settings.day_seconds)
	var m := int(360.0 + clampf(1.0 - w.time_left / total, 0.0, 1.0) * 720.0)
	return "%02d:%02d" % [m / 60, m % 60 - (m % 60) % 5]

func _buttons() -> void:
	hero_bar = HeroBar.new(ui)
	add_child(hero_bar)
	var bar := UI.column([], 2)
	var menu_fold := _fold_button("menu", "Recolher o menu (só ícones)")
	menu_fold.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar.add_child(menu_fold)
	for a in [["build", "Construir", "B", "build"], ["village", "Vilas", "V", "village"], ["heroes", "Heróis", "K", "heroes"], ["bag", "Mochila", "I", "inventory"],
			["hero", "Explorador", "C", "character"], ["talents", "Talentos", "T", "talents"], ["horse", "Montaria", "J", "stable"], ["map", "Mapa", "M", "map"], ["menu", "Menu", "Esc", "pause"]]:
		var target: String = a[3]
		var b := UI.button(a[1], func(): ui.open(target), true, "%s (%s)" % [a[1], a[2]], "ui/i_" + a[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 16)
		b.add_theme_constant_override("h_separation", 5)
		b.custom_minimum_size = Vector2(98, 21)
		b.add_theme_stylebox_override("normal", UITheme.box("card", 4, Vector2(5, 2)))
		b.add_theme_stylebox_override("hover", UITheme.box("card_on", 4, Vector2(5, 2)))
		b.add_theme_stylebox_override("pressed", UITheme.box("card_on", 4, Vector2(5, 2)))
		b.add_theme_color_override("font_color", UITheme.PARCH)
		b.add_theme_color_override("font_hover_color", UITheme.GOLD)
		b.add_theme_color_override("font_pressed_color", UITheme.GOLD)
		var key := UI.label(a[2], UITheme.DIM)
		key.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		key.offset_left = -24
		key.offset_right = -5
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(key)
		menu_buttons.append([b, key, a[1]])
		bar.add_child(b)
		var badge_id: String = {"heroes": "people"}.get(a[0], a[0])
		if badge_id in ["hero", "talents", "village", "people"]:
			var dot := UI.label("!", UITheme.INK)
			var box := StyleBoxFlat.new()
			box.bg_color = UITheme.GOLD
			box.set_corner_radius_all(2)
			box.content_margin_left = 3
			box.content_margin_right = 3
			dot.add_theme_stylebox_override("normal", box)
			dot.position = Vector2(90, -3)
			menu_buttons[-1].append(dot)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(dot)
			badges[badge_id] = dot
	add_child(bar)
	bar.position = Vector2(5, 66)
	menu_bar = bar
	idle_button = UI.round_button("ui/i_idle", "Moradores parados: ir até o próximo (Z)", func(): ui.next_idle())
	idle_label = _corner(idle_button, "")
	add_child(idle_button)
	idle_button.position = Vector2(114, 42)
	_task_panel()
	_tip_card()

## Painel de tarefas: a meta atual, como fazer, o progresso e um atalho.
func _task_panel() -> void:
	task_title = UI.label("", UITheme.PARCH)
	task_how = UI.para("", 118, UITheme.DIM)
	task_bar = UI.bar(118, "gold")
	task_count = UI.label("", UITheme.GOLD)
	task_mini = UI.label("", UITheme.GOLD)
	var head := UI.row([UI.icon("ui/i_task", 16), UI.label("Tarefa", UITheme.GOLD), task_mini, _gap(), _fold_button("task", "Recolher a tarefa")], 4)
	task_go = UI.button("Mostrar", func(): TaskGuide.act(ui, Game.tasks_done), true, "Leva você ao lugar certo")
	task_body = UI.column([task_title, task_how, UI.row([task_bar, task_count], 4), task_go], 2)
	var body := UI.column([head, task_body], 2)
	task_go.size_flags_horizontal = Control.SIZE_SHRINK_END
	task_box = _panel(body, Vector2(8, 6))
	add_child(task_box)

## Dica no canto: muda sozinha, some com o X e respeita "Mostrar dicas" nas configurações.
func _tip_card() -> void:
	tip_text = UI.para("", 150, UITheme.PARCH)
	var close := UI.button("", func():
		tip_closed = true
		tip_box.visible = false, true, "Esconder dicas por agora", "ui/i_cross")
	close.add_theme_constant_override("icon_max_width", 10)
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tip_box = _panel(UI.row([UI.icon("ui/i_tip", 16), UI.column([UI.label("Dica", UITheme.GOLD), tip_text], 1), close], 5), Vector2(8, 6))
	add_child(tip_box)
	_next_tip()

func _next_tip() -> void:
	var w := ui.world
	var pool: Array[String] = []
	if w and w.units.idle_villagers().size() > 0:
		pool.append("Há moradores parados. Aperte Z para achar um e mande-o coletar.")
	if w and w.villages.population() >= w.villages.total_housing():
		pool.append("Todas as vagas estão ocupadas. Melhore as casas ou construa mais.")
	pool.append_array(TIPS)
	tip_text.text = pool[0] if pool.size() > TIPS.size() and randf() < 0.6 else TIPS[tip_index % TIPS.size()]
	tip_index += 1
	tip_timer = 45.0

func _process(_delta: float) -> void:
	var w := ui.world
	if w == null:
		return
	for k in stock_labels:
		var n := Game.stock.get_amount(k)
		var l: Label = stock_labels[k]
		l.text = str(n)
		var full: bool = k != "gold" and n >= Game.stock.capacity
		l.add_theme_color_override("font_color", UITheme.BAD if full else UITheme.PARCH)
		l.get_parent().tooltip_text = "%s: %d%s\nMoradores coletando: %d" % [Db.items[k].display_name, n, "" if k == "gold" else " de %d" % Game.stock.capacity, w.units.workers_on(k)]
	var pop := w.villages.population()
	var room := w.villages.total_housing()
	pop_label.text = "%d/%d" % [pop, room]
	var cap := w.villages.capital()
	pop_label.get_parent().tooltip_text = "Habitantes e vagas\n%s: %s, %s" % [cap.name, VillageLife.STAGES[cap.stage].name, VillageLife.mood_name(cap.mood).to_lower()]
	pop_label.add_theme_color_override("font_color", UITheme.GOLD if pop >= room else UITheme.PARCH)
	clock_icon.texture = Db.tex("ui/i_moon" if w.is_night else "ui/i_sun")
	if w.is_night:
		var left := w.enemies.raiders() + w.waves.queue.size()
		clock.text = "Onda %d (%d/%d): %d" % [Game.wave, w.waves.leva, w.waves.plan.get("waves", 1), left]
		day_bar.max_value = maxi(1, w.waves.plan.units.size())
		day_bar.value = left
	else:
		clock.text = "Dia %d" % Game.day
		day_bar.max_value = Versus.day_len if Versus.active else Game.settings.day_seconds
		day_bar.value = w.time_left
	night_button.visible = not w.is_night and not Versus.active # no 1v1 quem decide é o botão "Pronto"
	clock_time.text = "" if w.is_night else _clock_text(w)
	pause_button.get_child(0).texture = Db.tex("ui/i_play" if w.speed == 0 else "ui/i_pause")
	speed_label.text = "x%d" % maxi(1, w.speed if w.speed > 0 else last_speed)
	if boss_wave != Game.wave:
		boss_wave = Game.wave
		var nb := WaveManager.next_boss(Game.wave)
		if nb[1] != "":
			boss_label.text = "Chefe esta noite!" if nb[0] == 0 else "Chefe em %d noite%s" % [nb[0], "" if nb[0] == 1 else "s"]
			boss_label.tooltip_text = Db.enemies[nb[1]].display_name
			boss_label.add_theme_color_override("font_color", UITheme.BAD if nb[0] == 0 else UITheme.DIM)
			boss_label.mouse_filter = Control.MOUSE_FILTER_STOP
		clock_panel.size = Vector2.ZERO
	hero_bar.top = clock_panel.position.y + clock_panel.size.y + 4.0
	clock.add_theme_color_override("font_color", UITheme.DIM if w.speed == 0 else UITheme.PARCH)
	if w.speed == 0 and not w.is_night:
		clock_time.text = "pausado"
	# Tarefa atual
	TaskGuide.check(w)
	task_box.visible = not TaskGuide.done()
	if task_box.visible:
		var i := Game.tasks_done
		var t: Array = TaskGuide.TASKS[i]
		var have := mini(TaskGuide.have(w, i), int(t[2]))
		var tk := "%d|%d" % [i, have]
		if tk != task_key:
			task_key = tk
			task_title.text = t[0]
			task_how.text = t[1]
			task_bar.max_value = t[2]
			task_bar.value = have
			task_count.text = "%d/%d" % [have, t[2]]
			task_mini.text = "%d/%d" % [have, t[2]]
			task_box.tooltip_text = t[0]
			task_box.size = Vector2.ZERO
		var top := hero_bar.position.y + (hero_bar.size.y + 4.0 if hero_bar.visible else 0.0)
		task_box.position = Vector2(size.x - task_box.size.x - 4.0, top)
		# sem espaço até o minimapa: esconde o "como fazer" e, se ainda faltar, o painel inteiro
		var space := map_panel.position.y - 4.0 - top
		var tall := task_box.get_combined_minimum_size().y
		if task_how.visible and tall > space:
			task_how.visible = false
			task_go.visible = false
			task_box.size = Vector2.ZERO
		elif not task_how.visible and tall + 60.0 < space:
			task_how.visible = true
			task_go.visible = true
			task_box.size = Vector2.ZERO
		task_box.visible = task_box.get_combined_minimum_size().y <= space
	# Dica
	tip_timer -= _delta * float(maxi(1, w.speed))
	if tip_timer <= 0.0:
		_next_tip()
	tip_box.visible = Game.settings.get("show_hints", true) and not tip_closed and not selection.visible and w.build_id == ""
	tip_box.position = Vector2(5, size.y - tip_box.size.y - 5)
	var s := Game.stats
	var hero := w.units.hero
	name_label.text = Game.look.name if hero.alive else "Volta em %d s" % int(ceil(w.units.respawn))
	level_label.text = str(s.level)
	hp_bar.max_value = hero.max_hp()
	hp_bar.value = hero.hp
	hp_bar.tooltip_text = "Vida %d/%d" % [int(hero.hp), int(hero.max_hp())]
	xp_bar.max_value = s.xp_needed()
	xp_bar.value = s.xp
	xp_bar.tooltip_text = "Experiência %d/%d" % [s.xp, s.xp_needed()]
	var key := str(Game.look)
	if key != portrait_key:
		portrait_key = key
		for c in portrait_holder.get_children():
			c.queue_free()
		var p := UI.hero_portrait(Game.look, 40)
		p.position = Vector2.ZERO
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait_holder.add_child(p)
		skill_button.tooltip_text = "Chamar herói (R)\nAponte o mouse para um inimigo: o herói livre mais próximo vai cuidar dele."
	skill_label.text = "R"
	skill_button.modulate = Color.WHITE if w.champions.enemy_near(w.units.hero.grid_pos, 16.0) else Color(0.6, 0.6, 0.65)
	badges.people.visible = w.champions.all().any(func(u): return u.champ.points > 0)
	potion_label.text = str(Game.inventory.count("potion"))
	badges.village.visible = w.life.requests.any(func(r): return r.kind == "give" and Game.stock.can_pay({r.what: r.need}))
	badges.hero.visible = s.attribute_points > 0
	badges.talents.visible = s.talents.points > 0
	var idle := w.units.idle_villagers().size()
	idle_button.visible = idle > 0
	idle_label.text = str(idle)
	_refresh_selection()
	var text := _hint(w)
	hint_box.visible = text != ""
	hint.text = text
	hint_box.size.x = 0
	hint_box.position = Vector2((size.x - hint_box.size.x) / 2.0, size.y - hint_box.size.y - (selection.size.y + 8 if selection.visible else 8))
	if Versus.active and not selection.visible:
		hint_box.position.y = size.y - hint_box.size.y - 160
	if Versus.active and selection.visible: # no 1v1 as cartas ocupam o rodapé: o painel sobe
		selection.position.y = size.y - selection.size.y - 150
		hint_box.position.y = selection.position.y - hint_box.size.y - 6

func _hint(w: World) -> String:
	if w.build_id != "":
		var d: BuildingData = Db.buildings[w.build_id]
		var err := w.buildings.placement_error(d, w.hover)
		return "%s: %s" % [d.display_name, err if err != "" else ("clique ou arraste" if d.id == "wall" else "clique para construir")]
	var poi := w.exploration.nearby_poi(w.units.hero.grid_pos)
	if poi >= 0:
		var left := w.exploration.guards_left(poi)
		return "%s: %s" % [w.map.pois[poi].name, "derrote %d guardiões" % left if left > 0 else "E para investigar"]
	var shrine := w.shrines.nearby(w.units.hero.grid_pos) if w.shrines else -1
	if shrine >= 0:
		return w.shrines.hint(shrine)
	return w.actions.hint()

func _draw() -> void:
	if drag.size != Vector2.ZERO:
		draw_rect(drag, Color(0.6, 1.0, 0.5, 0.12))
		draw_rect(drag, Color("9be070"), false, 1.0)

## Só reconstrói o painel quando algo exibido muda (evita trocar botões sob o cursor).
func _refresh_selection() -> void:
	var w := ui.world
	var b := w.selected if is_instance_valid(w.selected) else null
	var us := w.selection
	selection.visible = (b != null or not us.is_empty()) and w.build_id == ""
	if Versus.defending() and b != null:
		selection.visible = false # no 1v1 a obra aparece ao lado das cartas
	if not selection.visible:
		selection_key = ""
		return
	var key := ""
	if b:
		key = "b%d|%d|%d|%d|%s|%s|%d|%d|%d|%s" % [b.get_instance_id(), b.level, int(b.hp), int(b.progress * 50), b.ruined, w.is_night, Game.stock.amounts.hash(), b.queue.size(), int(b.train_left) * 1000 + int(b.upgrade_left), w.villages.shelter_on]
		if b.data.id == "farm":
			key += str(w.units.farmers(b))
	else:
		for u in us:
			key += "%d,%d,%d,%s,%d;" % [u.get_instance_id(), int(u.hp), u.job, u.res_kind, u.champ.get("level", 0)]
	if key == selection_key:
		return
	selection_key = key
	for c in selection_box.get_children():
		selection_box.remove_child(c)
		c.queue_free()
	if b:
		_show_building(b)
	else:
		_show_units(us)
	selection.size = Vector2.ZERO
	var wide := selection.get_combined_minimum_size().x
	selection.position = Vector2(clampf((size.x - wide) / 2.0, 4.0, maxf(4.0, size.x - 146.0 - wide)), size.y - selection.get_combined_minimum_size().y - 4)

func _show_units(us: Array) -> void:
	var w := ui.world
	if us.size() == 1:
		var u: Unit = us[0]
		var pic := UI.picture(UI.sprite(Db.tex("units/" + u.sheet), 9, Unit.FRAMES[u.sheet].idle[0]), 46, 44)
		var job: String = JOBS.get(u.job, "")
		if u.job == Unit.Job.GATHER:
			job = "Coletando " + Db.items[u.res_kind].display_name.to_lower()
		var hp := UI.bar(90, "green")
		hp.max_value = u.max_hp()
		hp.value = u.hp
		selection_box.add_child(UI.card(pic))
		var title := u.label()
		if not u.champ.is_empty():
			title += "  Nv %d" % u.champ.level
			job = u.data.display_name + ("  (" + job.to_lower() + ")" if job != "" else "")
		selection_box.add_child(UI.column([UI.label(title, UITheme.GOLD), UI.label(job, UITheme.DIM), hp, UI.label("%d/%d" % [int(u.hp), int(u.max_hp())])], 2))
		if not u.champ.is_empty():
			selection_box.add_child(UI.button("Equipar e evoluir", func():
				Panels.hero_pick = u
				ui.open("heroes")))
		elif u.data.civilian:
			selection_box.add_child(UI.button("Promover a herói", func(): ui.open("heroes"), true, "Transforma este morador em herói", "ui/i_up"))
	else:
		var grid := GridContainer.new()
		grid.columns = 8
		for k in mini(16, us.size()):
			var u: Unit = us[k]
			var pic := UI.picture(UI.sprite(Db.tex("units/" + u.sheet), 9, Unit.FRAMES[u.sheet].idle[0]), 30, 24)
			grid.add_child(pic)
		selection_box.add_child(UI.column([UI.label("%d unidades" % us.size(), UITheme.GOLD), grid], 2))
	var workers := us.filter(func(u): return u.data.civilian)
	if not workers.is_empty():
		var buttons := UI.row([], 2)
		for item in ResourceStock.KINDS:
			var id: String = item
			buttons.add_child(UI.round_button("icon_" + id, "Coletar %s" % Db.items[id].display_name.to_lower(), func():
				if not w.units.assign(id, workers): ui.toast("Nada disso por perto: explore mais.")))
		buttons.add_child(UI.round_button("ui/i_build", "Construir (B)", func(): ui.open("build")))
		selection_box.add_child(UI.column([UI.label("Mandar coletar", UITheme.DIM), buttons], 3))

func _show_building(b: Building) -> void:
	var w := ui.world
	var d := b.data
	var hp := UI.bar(96, "green" if b.progress >= 1.0 else "gold")
	hp.max_value = b.max_hp() if b.progress >= 1.0 else 1.0
	hp.value = b.hp if b.progress >= 1.0 else b.progress
	var state := "Ruína" if b.ruined else ("Em obra: %d%%" % int(b.progress * 100) if b.progress < 1.0 else "%d/%d" % [int(b.hp), int(b.max_hp())])
	var title := b.village.name if d.id == "town_hall" else d.display_name
	var info := UI.column([UI.label("%s  Nv %d" % [title, b.level], UITheme.GOLD), hp, UI.label(state, UITheme.DIM)], 2)
	selection_box.add_child(UI.card(UI.picture(Db.tex("scenery/" + b.sprite_id()), 46, 44)))
	selection_box.add_child(info)
	if b.progress < 1.0 and not b.ruined:
		selection_box.add_child(UI.button("Cancelar", func(): _demolish(b)))
		return
	var facts := PackedStringArray()
	if d.is_tower():
		var s: Dictionary = w.combat.tower_stats(b)
		facts.append("Dano %d%s  Alcance %.1f" % [int(s.damage), " ×%d" % s.shots if s.shots > 1 else "", s.range])
	if d.housing > 0:
		facts.append("Vagas: %d%s" % [w.buildings.housing_of(b), " (máx. %d)" % d.housing_cap if d.housing_cap < 99 and w.buildings.housing_of(b) < d.housing_cap else ""])
	if d.id == "town_hall":
		facts.append("Habitantes: %d/%d" % [w.villages.population(b.village), b.village.housing])
	if d.id == "town_hall":
		facts.append("%s  %s" % [VillageLife.STAGES[b.village.stage].name, VillageLife.mood_name(b.village.mood)])
	if d.workers > 0:
		facts.append("Lavradores: %d/%d" % [w.units.farmers(b), d.workers])
	if d.gather_bonus > 0.0 and d.workers == 0:
		facts.append("Coleta +%d%%" % int(d.gather_bonus * b.level * 100))
	var next := ""
	for lvl in d.perks:
		if lvl > b.level:
			next = "Nível %d: %s" % [lvl, d.perks[lvl]]
			break
	if not b.ruined and not facts.is_empty():
		selection_box.add_child(UI.label("\n".join(facts)))
	if not d.trains.is_empty() and not b.ruined:
		var list := UI.row([], 2)
		for t in d.trains:
			var id: String = t
			var u: UnitData = Db.units[id]
			var err := w.buildings.train_error(b, id)
			var cell := UI.button("", func(): _do(w.buildings.try_train(b, id)), err == "", "%s\n%s\nCusto: %s%s" % [u.display_name, u.description, ResourceStock.cost_text(u.cost), "\n" + err if err != "" else ""])
			cell.custom_minimum_size = Vector2(34, 34)
			var pic := UI.picture(UI.sprite(Db.tex("units/" + id), 9, Unit.FRAMES[id].idle[0]), 34, 30)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pic.modulate = Color.WHITE if err == "" else Color(0.5, 0.5, 0.55)
			cell.add_child(pic)
			list.add_child(cell)
		var q := "Treinar (as tropas chegam andando)" if b.queue.is_empty() else "%s chega em %d s (fila %d)" % [BuildingManager.queue_name(b.queue[0]), int(b.train_left) + 1, b.queue.size()]
		selection_box.add_child(UI.column([UI.label(q, UITheme.DIM), list], 2))
	if d.housing > 0 and not b.ruined:
		var err := w.buildings.call_error(b)
		var wait := "" if b.queue.is_empty() else ("Chega em %d s" % (int(b.train_left) + 1) if not w.is_night else "Espera o dia para viajar")
		var call := UI.button("Chamar morador", func(): _do(w.buildings.try_call(b)), err == "", ("Custo: %d de comida. Leva uns %d s: ele vem andando de fora da vila." % [VillageManager.FOOD_PER_VILLAGER, int(w.buildings.queue_time(b, "villager"))]) + ("\n" + err if err != "" else ""), "icon_food")
		selection_box.add_child(UI.column([call, UI.label(wait, UITheme.DIM)] if wait != "" else [call], 2))
	var acts := UI.column([], 2)
	if b.upgrade_left > 0.0 and not b.ruined:
		var ub := UI.bar(96, "gold")
		ub.max_value = b.upgrade_total
		ub.value = b.upgrade_total - b.upgrade_left
		acts.add_child(UI.label("Melhorando para Nv %d" % (b.level + 1), UITheme.GOLD))
		acts.add_child(ub)
		acts.add_child(UI.label("Faltam %d s" % (int(b.upgrade_left) + 1), UITheme.DIM))
	elif not b.ruined and b.level < d.max_level:
		var err := w.buildings.upgrade_error(b)
		acts.add_child(UI.button("Melhorar", func(): _do(w.buildings.try_upgrade(b)), err == "", "\n".join(PackedStringArray([err, next, "Leva %d s." % int(w.buildings.upgrade_time(b))]).slice(0 if err != "" else 1)), "ui/i_up"))
		acts.add_child(UI.cost(w.buildings.upgrade_cost(b)))
	if b.ruined or b.hp < b.max_hp() - 0.5:
		acts.add_child(UI.button("Reconstruir" if b.ruined else "Reparar", func(): _do(w.buildings.try_repair(b)), true, "Custo: " + ResourceStock.cost_text(w.buildings.repair_cost(b)), "ui/i_repair"))
	if acts.get_child_count() > 0:
		selection_box.add_child(acts)
	if d.id == "market" and not b.ruined:
		var shop := UI.row([], 2)
		for k in ["wood", "stone", "food", "iron"]:
			var kind: String = k
			shop.add_child(UI.round_button("icon_" + k, "Vender 50 de %s por %d de ouro" % [Db.items[k].display_name.to_lower(), VillageLife.price(k, b.level)], func(): _do(w.life.sell(kind, b.level))))
		selection_box.add_child(UI.column([UI.label("Vender 50", UITheme.DIM), shop], 2))
	var side := UI.row([], 2)
	if d.id == "blacksmith" and not b.ruined:
		side.add_child(UI.round_button("ui/i_forge", "Forjar itens (F)", func(): ui.open("craft")))
	if d.id == "town_hall":
		side.add_child(UI.round_button("ui/i_bell", "Abrigo noturno: %s" % ("ligado" if w.villages.shelter_on else "desligado"), func():
			w.villages.shelter_on = not w.villages.shelter_on
			ui.toast("À noite os moradores %s." % ("se abrigam nas casas" if w.villages.shelter_on else "continuam trabalhando"))
			if w.is_night:
				if w.villages.shelter_on: w.villages.call_to_shelter()
				else: w.villages.release_all()))
	selection_box.add_child(side)
	var close := UI.round_button("ui/i_cross", "Fechar (Esc)", func(): w.select_building(null))
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	var ends := UI.column([close], 4)
	ends.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if d.id != "town_hall" and not w.is_night:
		var sure := armed == b
		var dem := UI.button("Confirmar?" if sure else "Demolir", func():
			if armed == b:
				armed = null
				_demolish(b)
			else:
				armed = b
				ui.toast("Clique em \"Confirmar?\" para derrubar. Devolve parte do custo.")
				selection_key = "", true, "Derruba a construção (pede confirmação)")
		if sure:
			dem.add_theme_color_override("font_color", Color("ff8a7a"))
		ends.add_child(dem)
	selection_box.add_child(ends)

## Demolir pede um segundo clique na mesma construção.
var armed: Building

func _demolish(b: Building) -> void:
	var err := ui.world.buildings.demolish(b)
	if err != "":
		ui.toast(err)
	else:
		ui.world.select_building(null)

func _do(err: String) -> void:
	if err != "":
		ui.toast(err)
	selection_key = ""

# ---------- painéis recolhíveis ----------
## Menu, relógio, tarefa e minimapa podem ser recolhidos; U recolhe ou abre todos. Fica salvo nas configurações.
const FOLDS := ["menu", "clock", "task", "map"]
var fold_buttons: Dictionary = {}

func _fold_button(id: String, tip: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip + " (U: todos)"
	b.custom_minimum_size = Vector2(15, 13)
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, UITheme.box("card_on" if s == "hover" else "card", 3, Vector2(3, 0)))
	b.add_theme_color_override("font_color", UITheme.GOLD)
	b.add_theme_color_override("font_hover_color", UITheme.PARCH)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): set_folded(id, not is_folded(id)))
	fold_buttons[id] = b
	return b

func is_folded(id: String) -> bool:
	return id in Game.settings.get("hud_folded", [])

func set_folded(id: String, on: bool) -> void:
	var list: Array = Array(Game.settings.get("hud_folded", [])).duplicate()
	list.erase(id)
	if on:
		list.append(id)
	Game.settings.hud_folded = list
	Game.save_settings()
	_apply_folds()

## U: se algo está aberto, recolhe tudo; se tudo está recolhido, abre tudo.
func toggle_all_folds() -> void:
	var all := FOLDS.all(func(id): return is_folded(id))
	Game.settings.hud_folded = [] if all else FOLDS.duplicate()
	Game.save_settings()
	_apply_folds()

func _apply_folds() -> void:
	for id in fold_buttons:
		fold_buttons[id].text = "+" if is_folded(id) else "-"
	clock_controls.visible = not is_folded("clock")
	clock_panel.size = Vector2.ZERO
	task_body.visible = not is_folded("task")
	task_mini.visible = is_folded("task")
	task_box.size = Vector2.ZERO
	mini_map.visible = not is_folded("map")
	map_panel.size = Vector2.ZERO
	var slim := is_folded("menu")
	for m in menu_buttons:
		var b: Button = m[0]
		b.text = "" if slim else m[2]
		b.custom_minimum_size = Vector2(24 if slim else 98, 21)
		b.size = Vector2.ZERO
		m[1].visible = not slim
		if m.size() > 3:
			m[3].position = Vector2(16 if slim else 90, -3)
	menu_bar.size = Vector2.ZERO

func _gap() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

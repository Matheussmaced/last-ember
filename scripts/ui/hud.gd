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
var night_button: Button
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

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_corner()
	_resource_strip()
	_clock_corner()
	_buttons()
	var map := Minimap.new(ui.world, Vector2(128, 64))
	_place(_panel(map, Vector2(6, 6)), Control.PRESET_BOTTOM_RIGHT)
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
	clock_icon = UI.icon("ui/i_sun", 12)
	clock = UI.label("")
	day_bar = UI.bar(70, "gold")
	night_button = UI.button("", func(): ui.open("prepare"), true, "Ver a próxima onda e anoitecer (N)", "ui/i_bell")
	var route_button := UI.button("", func(): ui.toggle_routes(), true, "Rota dos monstros: mostra por onde vêm esta noite (P)", "ui/i_map")
	_place(_panel(UI.row([clock_icon, UI.column([clock, day_bar], 1), route_button, night_button], 5), Vector2(9, 6)), Control.PRESET_TOP_RIGHT)

func _buttons() -> void:
	hero_bar = HeroBar.new(ui)
	add_child(hero_bar)
	var bar := UI.column([], 2)
	for a in [["build", "Construir (B)"], ["village", "Vilas (V)"], ["map", "Mapa (M)"], ["bag", "Mochila (I)"], ["hero", "Explorador (C)"], ["people", "Heróis da vila (K)"], ["horse", "Montaria (J compra, Y monta)"], ["talents", "Talentos (T)"], ["menu", "Menu (Esc)"]]:
		var target: String = {"bag": "inventory", "hero": "character", "people": "heroes", "horse": "stable", "menu": "pause"}.get(a[0], a[0])
		var b := UI.round_button("ui/i_" + a[0], a[1], func(): ui.open(target))
		bar.add_child(b)
		if a[0] in ["hero", "talents", "village", "people"]:
			badges[a[0]] = _corner(b, "!")
	add_child(bar)
	bar.position = Vector2(5, 70)
	idle_button = UI.round_button("ui/i_idle", "Moradores parados: ir até o próximo (Z)", func(): ui.next_idle())
	idle_label = _corner(idle_button, "")
	add_child(idle_button)
	idle_button.position = Vector2(114, 42)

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
		day_bar.max_value = Game.settings.day_seconds
		day_bar.value = w.time_left
	night_button.visible = not w.is_night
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

func _hint(w: World) -> String:
	if w.build_id != "":
		var d: BuildingData = Db.buildings[w.build_id]
		var err := w.buildings.placement_error(d, w.hover)
		return "%s: %s" % [d.display_name, err if err != "" else ("clique ou arraste" if d.id == "wall" else "clique para construir")]
	var poi := w.exploration.nearby_poi(w.units.hero.grid_pos)
	if poi >= 0:
		var left := w.exploration.guards_left(poi)
		return "%s: %s" % [w.map.pois[poi].name, "derrote %d guardiões" % left if left > 0 else "E para investigar"]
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
	if not selection.visible:
		selection_key = ""
		return
	var key := ""
	if b:
		key = "b%d|%d|%d|%d|%s|%s|%d|%d|%d|%s" % [b.get_instance_id(), b.level, int(b.hp), int(b.progress * 50), b.ruined, w.is_night, Game.stock.amounts.hash(), b.queue.size(), int(b.train_left), w.villages.shelter_on]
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
		facts.append("Vagas: %d" % (d.housing + d.housing_per_level * (b.level - 1)))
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
		var q := "Treinar" if b.queue.is_empty() else "%s: %d s (fila %d)" % [Db.units[b.queue[0]].display_name, int(b.train_left) + 1, b.queue.size()]
		selection_box.add_child(UI.column([UI.label(q, UITheme.DIM), list], 2))
	var acts := UI.column([], 2)
	if not b.ruined and b.level < d.max_level:
		var err := w.buildings.upgrade_error(b)
		acts.add_child(UI.button("Melhorar", func(): _do(w.buildings.try_upgrade(b)), err == "", "\n".join(PackedStringArray([err, next]).slice(0 if err != "" else 1)), "ui/i_up"))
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
	elif not w.is_night:
		side.add_child(UI.round_button("ui/i_cross", "Demolir (devolve parte do custo)", func(): _demolish(b)))
	selection_box.add_child(side)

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

## Janelas do jogo, todas ligadas aos sistemas reais.
class_name Panels
extends RefCounted

static var last_report: Dictionary = {}
static var draft: Dictionary = {}

const TITLES := {"pause": "Pausa", "help": "Como jogar", "build": "Construções", "inventory": "Mochila", "create": "Crie seu personagem",
	"character": "Herói", "talents": "Talentos", "map": "Mapa do continente", "village": "Vilas", "craft": "Forja",
	"prepare": "Próxima noite", "results": "Amanhecer", "settings": "Configurações", "confirm_new": "Novo jogo", "heroes": "Heróis da vila", "upgrade": "Melhoria concluída!", "stable": "Montarias"}

static func create(ui: UIManager, name: String) -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	if ui.world == null:
		overlay.add_child(LoadingScreen.new(false, 7, name == "menu"))
	else:
		var shade := ColorRect.new()
		shade.color = Color(0.08, 0.06, 0.12, 0.5)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		overlay.add_child(shade)
	var p := Panels.new()
	if name == "menu":
		p._menu(ui, overlay)
		return overlay
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var frame := UI.column([], -5)
	center.add_child(frame)
	# Cabeçalho em pílula com o botão vermelho de fechar.
	var title := UI.label(TITLES[name])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.x = 120
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", UITheme.box("pill", 10, Vector2(12, 6)))
	head.add_child(title)
	var top := UI.row([head], -8)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.z_index = 1
	if name != "results":
		var x := UI.close_button(func(): ui.close())
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(x)
	frame.add_child(top)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(12, 12)))
	frame.add_child(panel)
	var box := UI.column([], 5)
	panel.add_child(box)
	p.call("_" + name, ui, box)
	return overlay

func _menu(ui: UIManager, overlay: Control) -> void:
	# botões no centro da metade de baixo, entrando um a um; ao passar o mouse crescem e acendem
	var zone := CenterContainer.new()
	zone.set_anchors_preset(Control.PRESET_FULL_RECT)
	zone.anchor_top = 0.5
	zone.offset_top = 0
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(zone)
	var col := UI.column([], 5)
	zone.add_child(col)
	var items := []
	if Game.saver.exists():
		items.append(["Continuar", func(): ui.main.start_game(true, true)])
	items.append(["Novo jogo", func(): ui.open("confirm_new" if Game.saver.exists() else "create")])
	items.append(["Como jogar", func(): ui.open("help")])
	items.append(["Configurações", func(): ui.open("settings")])
	items.append(["Sair", func(): ui.get_tree().quit()])
	for i in items.size():
		var b := UI.button(items[i][0], items[i][1])
		for state in ["normal", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, UITheme.box("pill", 10, Vector2(14, 6)))
		b.add_theme_stylebox_override("hover", UITheme.box("btn_hover", 6, Vector2(14, 6)))
		b.add_theme_color_override("font_color", UITheme.PARCH)
		b.add_theme_color_override("font_hover_color", UITheme.GOLD)
		b.custom_minimum_size = Vector2(176, 24)
		b.modulate.a = 0.0
		b.scale = Vector2(0.82, 0.82)
		b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
		b.tree_entered.connect(func():
			var tw := b.create_tween().set_parallel(true)
			tw.tween_property(b, "modulate:a", 1.0, 0.35).set_delay(0.15 + 0.1 * i)
			tw.tween_property(b, "scale", Vector2.ONE, 0.4).set_delay(0.15 + 0.1 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
		b.mouse_entered.connect(func(): b.create_tween().tween_property(b, "scale", Vector2(1.08, 1.08), 0.12).set_trans(Tween.TRANS_SINE))
		b.mouse_exited.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE))
		col.add_child(b)
	var v := UI.label("v%s" % ProjectSettings.get_setting("application/config/version"), UITheme.DIM)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	overlay.add_child(v)

func _confirm_new(ui: UIManager, box: VBoxContainer) -> void:
	box.add_child(UI.para("Começar de novo apaga o salvamento atual.", 220, UITheme.PARCH))
	box.add_child(UI.row([UI.button("Criar novo personagem", func(): ui.open("create")), UI.button("Voltar", func(): ui.open("menu"))], 6))

func _create(ui: UIManager, box: VBoxContainer) -> void:
	if draft.is_empty():
		draft = HeroClass.defaults()
	var set_key := func(key: String, v):
		draft[key] = v
		ui.open("create")
	var chosen := HeroClass.clean(draft)
	var preview := UI.card(UI.column([UI.picture(ExplorerArt.full(chosen), 144, 176), UI.label(ExplorerArt.LOOKS[ExplorerArt.index(chosen)], UITheme.GOLD)], 4))
	var name_edit := LineEdit.new()
	name_edit.text = draft.name
	name_edit.max_length = 14
	name_edit.custom_minimum_size.x = 150
	name_edit.text_changed.connect(func(t): draft.name = t)
	var right := UI.column([UI.row([UI.label("Nome"), name_edit], 6)], 4)
	# aparências: miniaturas clicáveis, a escolhida acesa
	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	for i in ExplorerArt.LOOKS.size():
		var pick := i
		var b := Button.new()
		b.icon = ExplorerArt.full({"visual": i}, 1)
		b.tooltip_text = ExplorerArt.LOOKS[i]
		b.custom_minimum_size = Vector2(40, 48)
		b.expand_icon = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", UITheme.box("btn_hover" if ExplorerArt.index(chosen) == i else "slot", 4, Vector2(2, 2)))
		b.pressed.connect(func(): set_key.call("visual", pick))
		grid.add_child(b)
	right.add_child(UI.column([UI.label("Aparência", UITheme.DIM), grid], 2))
	var seed_edit := LineEdit.new()
	seed_edit.placeholder_text = "vazio = aleatória"
	seed_edit.text = ui.main.seed_text
	seed_edit.max_length = 24
	seed_edit.custom_minimum_size.x = 150
	seed_edit.text_changed.connect(func(t): ui.main.seed_text = t)
	right.add_child(UI.row([UI.label("Semente do mundo"), seed_edit], 6))
	box.add_child(UI.row([preview, right], 8))
	var go := UI.button("Começar a vigília", func():
		Game.look = HeroClass.clean(draft)
		ui.main.start_game(false, true))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(go)

func _swatch(c: String, on: bool, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(17, 17)
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, UITheme.box("card_on" if on or s == "hover" else "card", 4, Vector2.ZERO))
	var r := ColorRect.new()
	r.position = Vector2(4, 4)
	r.size = Vector2(9, 9)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if c == "original":
		r.color = Color("8a8492")
		b.tooltip_text = "Cor original"
		var d := ColorRect.new()
		d.size = Vector2(9, 4)
		d.color = UITheme.PARCH
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(d)
	else:
		r.color = Color(c)
	b.add_child(r)
	b.pressed.connect(action)
	return b

func _pause(ui: UIManager, box: VBoxContainer) -> void:
	for it in [["Continuar", func(): ui.close(), true], ["Salvar", func(): ui.toast("Jogo salvo." if ui.world.save_game() else "Falha ao salvar."), not ui.world.is_night],
		["Como jogar", func(): ui.open("help"), true], ["Configurações", func(): ui.open("settings"), true], ["Menu principal", func(): ui.main.to_menu(), true]]:
		var b := UI.button(it[0], it[1], it[2], "À noite não dá para salvar." if not it[2] else "")
		b.custom_minimum_size.x = 150
		box.add_child(b)

func _help(_ui: UIManager, box: VBoxContainer) -> void:
	for it in [["i_people", "Moradores: clique ou arraste uma caixa para selecionar. Botão direito numa árvore, rocha, obra ou fazenda dá a ordem."],
		["i_village", "Construa casas: cada uma abre vagas e novos moradores chegam sozinhos, gastando 15 de comida."],
		["i_hero", "Explorador: WASD move. Ele não luta: recolha as moedas e os equipamentos que os monstros largam. R (ou botão direito no monstro) chama um herói."],
		["i_people", "Heróis (K): promova aldeões, gaste pontos de evolução e equipe o que encontrar. Eles lutam sozinhos e voltam se caírem."],
		["i_horse", "Montaria: J abre o estábulo, Y monta. Comece pelo burro e junte moedas para as melhores."],
		["i_map", "Rota: o botão Rota (ou P) desenha por onde os monstros vêm. Torres, muralhas e portões podem ir em qualquer lugar explorado."],
		["i_sword", "Batalha: clique nos retratos dos heróis à direita (Shift soma). Tab seleciona todos; Shift+Tab manda atacar. Botão direito move ou ataca."],
		["i_bag", "E conversa com moradores, pesca na beira da água e investiga locais. X senta para recuperar vida. G arma a barraca: junto à fogueira você fica Descansado."],
		["i_up", "Na janela Vilas (V) veja o que falta para o próximo estágio, o que alegra o povo e os pedidos dos moradores."],
		["i_moon", "De dia, colete e construa. À noite os monstros atacam e os moradores se abrigam nas casas."],
		["i_map", "Explore o continente. Longe de casa, construa outro Centro da Vila para fundar uma nova vila."],
		["i_sword", "No Quartel treine tropas. Ctrl+1 a 9 cria um grupo; 1 a 9 seleciona."],
		["i_menu", "Câmera: setas, botão do meio ou bordas da tela. Roda do mouse: zoom. Espaço: voltar ao herói."]]:
		box.add_child(UI.row([UI.icon("ui/" + it[0], 12), UI.para(it[1], 470, UITheme.PARCH)], 8))

func _settings(ui: UIManager, box: VBoxContainer) -> void:
	var row := UI.row([UI.label("Duração do dia")])
	for option in [[180, "3 min"], [300, "5 min"], [480, "8 min"], [720, "12 min"]]:
		var v: int = option[0]
		var on: bool = int(Game.settings.day_seconds) == v
		var b := UI.button(option[1], func():
			Game.settings.day_seconds = v
			Game.save_settings()
			if ui.world and not ui.world.is_night:
				ui.world.time_left = minf(ui.world.time_left, v)
			ui.open("settings"))
		if on:
			b.add_theme_stylebox_override("normal", UITheme.box("btn_hover", 6, Vector2(8, 2)))
		row.add_child(b)
	box.add_child(row)
	for s in [["music", "Música"], ["effects", "Efeitos e ambiente"]]:
		var id: String = s[0]
		var slider := HSlider.new()
		slider.max_value = 100
		slider.step = 5
		slider.value = Game.settings[id]
		slider.focus_mode = Control.FOCUS_NONE
		slider.custom_minimum_size = Vector2(120, 16)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var value := UI.label("%d%%" % int(slider.value), UITheme.GOLD)
		value.custom_minimum_size.x = 34
		slider.value_changed.connect(func(v):
			Game.settings[id] = int(v)
			value.text = "%d%%" % int(v)
			Sound.apply_volume()
			if id == "effects": Sound.play("select"))
		slider.drag_ended.connect(func(_c): Game.save_settings())
		slider.tree_exiting.connect(func(): Game.save_settings())
		var title := UI.label(s[1])
		title.custom_minimum_size.x = 130
		box.add_child(UI.row([title, slider, value], 8))
	var sizes := UI.row([], 3)
	for i in Game.HUD_SIZES.size():
		var idx: int = i
		var sb := UI.button(Game.HUD_SIZES[i][0], func():
			Game.settings.hud_size = idx
			Game.save_settings()
			ui.main.apply_scale()
			ui.open("settings"), true, "Tamanho dos botões e painéis")
		if int(Game.settings.get("hud_size", 2)) == idx:
			sb.add_theme_stylebox_override("normal", UITheme.box("btn_hover", 6, Vector2(8, 2)))
		sizes.add_child(sb)
	var size_title := UI.label("Tamanho do HUD")
	size_title.custom_minimum_size.x = 130
	box.add_child(UI.row([size_title, sizes], 8))
	for key in [["fullscreen", "Tela cheia (F11)"], ["mute", "Silenciar tudo"], ["edge_pan", "Mover a câmera nas bordas da tela"], ["show_hints", "Mostrar dicas e ajuda"]]:
		var k: String = key[0]
		var b := UI.button("Sim" if Game.settings[k] else "Não", func():
			Game.settings[k] = not Game.settings[k]
			Sound.apply_volume()
			Game.save_settings()
			ui.open("settings"))
		b.custom_minimum_size.x = 44
		box.add_child(UI.row([b, UI.label(key[1])], 8))

func _build(ui: UIManager, box: VBoxContainer) -> void:
	var w := ui.world
	var focus: Vector2 = w.selected_villagers()[0].grid_pos if not w.selected_villagers().is_empty() else Iso.to_grid(w.cam_pos)
	var v := w.villages.nearest(focus)
	box.add_child(UI.label("Vila: %s" % v.name, UITheme.DIM))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	var list: Array = Db.buildings.values()
	list.sort_custom(func(a, b): return a.order < b.order)
	for d in list:
		var id: String = d.id
		var lock := w.buildings.lock_reason(d, v)
		var cost := w.buildings.build_cost(d)
		var ok := lock == "" and Game.stock.can_pay(cost)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not ok
		b.custom_minimum_size = Vector2(98, 66)
		b.add_theme_stylebox_override("normal", UITheme.box("card", 4))
		b.add_theme_stylebox_override("hover", UITheme.box("card_on", 4))
		b.add_theme_stylebox_override("disabled", UITheme.box("card", 4))
		b.tooltip_text = d.description + ("\n" + lock if lock != "" else "")
		var pic := UI.picture(Db.tex("scenery/%s_%s" % [id, "lv1" if d.is_tower() else "0"]), 90, 32)
		pic.modulate = Color.WHITE if lock == "" else Color(0.45, 0.45, 0.5)
		var title := UI.label("Nova vila" if id == "town_hall" else d.display_name, UITheme.GOLD if ok else UITheme.PARCH)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var foot: Control = UI.cost(cost, 4)
		if lock != "":
			foot = UI.para(lock.trim_prefix("Talento: ").insert(0, "Talento ") if lock.begins_with("Talento: ") else lock, 92, UITheme.BAD)
			foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			foot.clip_text = true
		else:
			foot.alignment = BoxContainer.ALIGNMENT_CENTER
		var col := UI.column([pic, title, foot], 0)
		for c in [col, pic, title, foot]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(col)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		b.pressed.connect(func():
			ui.close()
			w.start_build(id))
		grid.add_child(b)
	box.add_child(grid)

func _inventory(ui: UIManager, box: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	for s in Game.inventory.slots:
		var cell := Button.new()
		cell.custom_minimum_size = Vector2(32, 32)
		cell.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "pressed", "disabled"]:
			cell.add_theme_stylebox_override(st, UITheme.box("slot", 4))
		cell.add_theme_stylebox_override("hover", UITheme.box("slot" if s.is_empty() else "card_on", 4))
		if not s.is_empty():
			var id: String = s.id
			var item: ItemData = Db.items[id]
			var pic := UI.icon("icon_" + id)
			pic.position = Vector2(8, 6)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(pic)
			cell.tooltip_text = "%s (%s)\n%s%s" % [item.display_name, item.rarity, item.description, "\nClique para usar" if item.kind == "consumable" else ""]
			var n := UI.label(str(int(s.count)), UITheme.GOLD)
			n.position = Vector2(20, 18)
			cell.add_child(n)
			if item.kind == "consumable":
				cell.pressed.connect(func(): ui.world.use_item(id))
		grid.add_child(cell)
	box.add_child(grid)

func _character(ui: UIManager, box: VBoxContainer) -> void:
	var s := Game.stats
	var left := UI.column([UI.hero_portrait(Game.look, 104), UI.label(Game.look.name, UITheme.GOLD), UI.label("Explorador, nível %d" % s.level, UITheme.DIM),
		UI.label("Vida %d\nPasso %.1f\nMoedas no chão %d" % [int(s.max_hp()), ui.world.units.hero.move_speed(), ui.world.loot.pending()])], 2)
	var right := UI.column([UI.label("Pontos de atributo: %d" % s.attribute_points, UITheme.GOLD)], 4)
	for a in PlayerStats.ATTRIBUTES:
		var key: String = a
		var plus := UI.button("+", func():
			s.spend_attribute(key)
			ui.open("character"), s.attribute_points > 0)
		var n := UI.label("%s %d" % [PlayerStats.NAMES[a], s.attributes[a]])
		n.custom_minimum_size.x = 84
		right.add_child(UI.row([plus, n, UI.para(PlayerStats.HELP[a], 170)], 6))
	right.add_child(UI.para("O explorador não luta: recolhe moedas e equipamentos, descobre o mapa e chama os heróis (R).", 280, UITheme.PARCH))
	box.add_child(UI.row([UI.card(left), UI.card(right)], 6))

func _talents(_ui: UIManager, box: VBoxContainer) -> void:
	var tree := Game.stats.talents
	box.add_child(UI.label("Pontos: %d" % tree.points, UITheme.GOLD))
	var cols := UI.row([], 6)
	for branch in ["Guerreiro", "Engenheiro", "Colono"]:
		var col := UI.column([UI.label({"Guerreiro": "Combate", "Engenheiro": "Defesa", "Colono": "Povo"}[branch], UITheme.GOLD)], 3)
		var list: Array = Db.talents.values().filter(func(t): return t.branch == branch)
		list.sort_custom(func(a, b): return a.tier < b.tier or (a.tier == b.tier and a.id < b.id))
		for t in list:
			var id: String = t.id
			var req := PackedStringArray()
			for r in t.requires:
				req.append(Db.talents[r].display_name)
			var tip: String = t.description + ("\nRequer: " + " ou ".join(req) if not req.is_empty() else "")
			var rank := tree.rank(id)
			var b := UI.button("%s  %d/%d" % [t.display_name, rank, t.max_rank], func(): tree.learn(id), tree.can_learn(id), tip)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.x = 168
			if rank > 0:
				b.add_theme_color_override("font_disabled_color", UITheme.GOLD)
			col.add_child(b)
		cols.add_child(UI.card(col))
	box.add_child(cols)

func _map(ui: UIManager, box: VBoxContainer) -> void:
	var w := ui.world
	var found := UI.column([UI.label("Explorado: %d%%" % int(w.exploration.explored_fraction() * 100), UITheme.GOLD), UI.label("Semente: %d" % Game.seed_value, UITheme.DIM)], 1)
	for i in MapGenerator.REGIONS.size():
		var known := Game.regions_found.has(i)
		var done := 0
		var total := 0
		for k in w.map.pois.size():
			if w.map.pois[k].region == i:
				total += 1
				done += 1 if w.exploration.claimed.has(k) else 0
		found.add_child(UI.label("%s  %d/%d" % [ui.world.map.region_name(i), done, total] if known else "???", UITheme.PARCH if known else Color("7a7482")))
	var map := Minimap.new(w, Vector2(400, 200), true)
	map.process_mode = Node.PROCESS_MODE_ALWAYS
	box.add_child(UI.row([map, found], 8))
	box.add_child(UI.label("Dourado: vilas   Rosa: locais a investigar   Clique para levar a câmera", UITheme.DIM))

static var tab := "Progresso"
static var shown := 0

func _village(ui: UIManager, box: VBoxContainer) -> void:
	var w := ui.world
	var tabs := UI.row([], 3)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in ["Progresso", "Prefeitura", "Pedidos", "Marcos"]:
		var name: String = t
		var b := UI.button(t + (" (%d)" % w.life.requests.size() if t == "Pedidos" else ""), func():
			tab = name
			ui.open("village"))
		if tab == t:
			b.add_theme_stylebox_override("normal", UITheme.box("btn_hover", 6, Vector2(8, 2)))
		tabs.add_child(b)
	box.add_child(tabs)
	match tab:
		"Pedidos": _requests(ui, box)
		"Prefeitura": _mayor(ui, box)
		"Marcos": _milestones(box)
		_: _progress(ui, box)

func _progress(ui: UIManager, box: VBoxContainer) -> void:
	var w := ui.world
	shown = clampi(shown, 0, w.villages.list.size() - 1)
	var v: Village = w.villages.list[shown]
	var stage: Dictionary = VillageLife.STAGES[v.stage]
	var state: String = "Em construção" if v.hall.progress < 1.0 else ("Em ruínas" if v.hall.ruined else stage.name)
	var info := UI.column([UI.label(v.name + ("  (capital)" if v.capital else ""), UITheme.GOLD), UI.label("%s   Habitantes %d/%d" % [state, w.villages.population(v), v.housing])], 1)
	if stage.bonus != "":
		info.add_child(UI.label(stage.bonus, UITheme.GOOD))
	info.custom_minimum_size.x = 270
	var head := UI.row([UI.picture(Db.tex("scenery/" + v.hall.sprite_id()), 40, 34), info], 8)
	if w.villages.list.size() > 1:
		head.add_child(UI.button("Próxima", func():
			shown = (shown + 1) % w.villages.list.size()
			ui.open("village")))
	head.add_child(UI.button("Ir", func():
		ui.close()
		w.move_camera(v.hall.position)
		w.select_building(v.hall)))
	box.add_child(UI.card(head))
	var mood := UI.bar(150, "green" if v.mood >= 60 else ("gold" if v.mood >= 42 else "red"))
	mood.value = v.mood
	var left := UI.column([UI.label("Felicidade: %s" % VillageLife.mood_name(v.mood), UITheme.GOLD), mood], 2)
	for p in w.life.mood_parts(v):
		left.add_child(UI.label("%+d  %s" % [roundi(p[1]), p[0]], UITheme.GOOD if p[1] > 0 else UITheme.BAD))
	left.custom_minimum_size.x = 175
	var right := UI.column([], 2)
	var next := w.life.next_stage(v)
	if next.is_empty():
		right.add_child(UI.label("Estágio máximo!", UITheme.GOLD))
	else:
		right.add_child(UI.label("Próximo: " + next.name, UITheme.GOLD))
		for k in next.needs:
			var n := w.life.have(v, k)
			right.add_child(UI.label("%s  %d/%d" % [VillageLife.need_name(k), mini(n, next.needs[k]), next.needs[k]], UITheme.GOOD if n >= next.needs[k] else UITheme.PARCH))
		right.add_child(UI.para(next.bonus, 190))
		var prize := UI.row([], 6)
		for k in next.reward:
			prize.add_child(UI.row([UI.icon("icon_" + k, 12), UI.label("+%d" % next.reward[k], UITheme.GOOD)], 2))
		right.add_child(prize)
	right.custom_minimum_size.x = 195
	box.add_child(UI.row([UI.card(left), UI.card(right)], 5))
	var works := UI.row([UI.label("Trabalhando:", UITheme.DIM)], 8)
	for k in ResourceStock.KINDS:
		works.add_child(UI.row([UI.icon("icon_" + k, 12), UI.label(str(w.units.workers_on(k)))], 2))
	box.add_child(works)

## O explorador como prefeito: título, discurso e decretos da vila.
func _mayor(ui: UIManager, box: VBoxContainer) -> void:
	var w := ui.world
	var v: Village = w.villages.list[clampi(shown, 0, w.villages.list.size() - 1)]
	var life := w.life
	var head := UI.column([UI.label("%s, %s de %s" % [Game.look.name, VillageLife.title(v), v.name], UITheme.GOLD),
		UI.label("Decretos em vigor: %d de %d (mais vagas quando a vila vira Vila e Cidade)" % [v.decrees.size(), VillageLife.decree_slots(v)], UITheme.DIM)], 2)
	var err := life.speech_error(v)
	head.add_child(UI.row([UI.button("Discursar na praça", func():
		var fail := life.speech(v)
		if fail != "": ui.toast(fail)
		ui.open("village"), err == "", err if err != "" else "Uma vez por dia: +felicidade e moradores trabalham mais por um tempo."),
		UI.label(err if err != "" else "Os moradores esperam ouvir o prefeito.", UITheme.DIM)], 6))
	box.add_child(UI.card(head))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	for key in VillageLife.DECREES:
		var id: String = key
		var dec: Dictionary = VillageLife.DECREES[id]
		var on := v.decrees.has(id)
		var why := life.decree_error(v, id)
		var desc := UI.para(dec.text, 200)
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL # empurra o botão para o pé do cartão
		var col := UI.column([UI.label(dec.name + ("  (em vigor)" if on else ""), UITheme.GOOD if on else UITheme.GOLD), desc], 2)
		if v.stage < dec.stage:
			col.get_child(0).text += "  (requer %s)" % VillageLife.STAGES[dec.stage].name
			col.get_child(0).add_theme_color_override("font_color", UITheme.DIM)
		col.add_child(UI.button("Revogar" if on else "Decretar", func():
			var fail := life.toggle_decree(v, id)
			if fail != "": ui.toast(fail)
			ui.open("village"), on or why == "", why))
		col.custom_minimum_size.x = 215
		grid.add_child(UI.card(col, on))
	box.add_child(grid)

func _requests(ui: UIManager, box: VBoxContainer) -> void:
	var life := ui.world.life
	if life.requests.is_empty():
		box.add_child(UI.para("Ninguém pediu nada por enquanto. Os moradores trazem pedidos durante o dia.", 380))
	for it in life.requests:
		var r: Dictionary = it
		var line := UI.row([UI.column([UI.label("%s pede" % r.who, UITheme.DIM), UI.label(r.text, UITheme.PARCH)], 1)], 8)
		line.get_child(0).custom_minimum_size.x = 250
		if r.kind == "give":
			line.add_child(UI.cost({r.what: r.need}))
			line.add_child(UI.button("Entregar", func():
				var err := life.deliver(r)
				if err != "": ui.toast(err)
				ui.open("village"), Game.stock.can_pay({r.what: r.need})))
		else:
			line.add_child(UI.label("%d/%d" % [r.have, r.need], UITheme.GOLD))
		line.add_child(UI.row([UI.icon("icon_gold", 12), UI.label("+%d" % r.gold, UITheme.GOOD)], 2))
		box.add_child(UI.card(line))
	box.add_child(UI.para("Cada pedido atendido rende ouro, experiência e felicidade.", 380))

func _milestones(box: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	for m in Game.MILESTONES:
		var done: bool = Game.milestones.has(m.id)
		grid.add_child(UI.label("%s  %d/%d" % [m.text, mini(Game.stat_value(m.stat), m.goal), m.goal], UITheme.GOOD if done else UITheme.PARCH))
	box.add_child(UI.card(grid))

func _craft(ui: UIManager, box: VBoxContainer) -> void:
	var smithy := ui.world.buildings.count("blacksmith", null, true) > 0
	for id in ["potion", "repair_kit"]:
		var item: ItemData = Db.items[id]
		var key: String = id
		var info := UI.column([UI.label("%s (tem %d)" % [item.display_name, Game.inventory.count(id)], UITheme.GOLD), UI.para(item.description, 210), UI.cost(item.recipe)], 2)
		box.add_child(UI.card(UI.row([UI.icon("icon_" + id), info, UI.button("Forjar", func():
			var err := ui.world.craft(key)
			if err != "": ui.toast(err), smithy and Game.stock.can_pay(item.recipe))], 8)))
	if not smithy:
		box.add_child(UI.label("Construa um Ferreiro (Centro nível 2).", UITheme.BAD))

func _prepare(ui: UIManager, box: VBoxContainer) -> void:
	var plan := WaveManager.make_plan(Game.wave)
	var n := ui.world.villages.list.filter(func(v): return v.standing()).size()
	box.add_child(UI.label("A noite vem em %d levas, com um respiro entre elas." % plan.waves, UITheme.DIM))
	box.add_child(UI.label("Onda %d, vinda do %s" % [Game.wave, ", ".join(PackedStringArray(plan.sides)).to_lower()] + (", dividida entre %d vilas" % n if n > 1 else "")))
	var counts := {}
	for id in plan.units:
		counts[id] = counts.get(id, 0) + 1
	var grid := GridContainer.new()
	grid.columns = 3
	for id in counts:
		var d: EnemyData = Db.enemies[id]
		var traits := PackedStringArray()
		if d.boss: traits.append("chefe")
		if d.flying: traits.append("voa")
		if d.projectile != "": traits.append("ataca de longe")
		if d.armor > 0: traits.append("blindado")
		if d.behavior == "siege": traits.append("destrói prédios")
		if d.behavior == "hunter": traits.append("caça unidades")
		if d.aura > 0: traits.append("fortalece aliados")
		if d.splits > 0: traits.append("divide-se")
		grid.add_child(UI.card(UI.row([UI.monster(id, 40), UI.column([UI.label("%d× %s" % [counts[id], d.display_name]), UI.para(", ".join(traits), 104)], 0)])))
	box.add_child(grid)
	for m in plan.mods:
		box.add_child(UI.label("%s: %s" % [WaveManager.MODIFIERS[m].name, WaveManager.MODIFIERS[m].text], UITheme.BAD))
	var show := UI.button("Ver a rota no mapa (P)", func():
		ui.close()
		if not ui.world.routes.visible: ui.toggle_routes(), true, "", "ui/i_map")
	show.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(show)
	var go := UI.button("Soar o sino e anoitecer", func():
		ui.close()
		ui.world.start_night(), not ui.world.is_night, "", "ui/i_bell")
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(go)

func _results(ui: UIManager, box: VBoxContainer) -> void:
	var r := last_report
	box.add_child(UI.label(("Onda %d vencida!" if r.victory else "A capital caiu na onda %d.") % r.wave, UITheme.GOLD if r.victory else UITheme.BAD))
	box.add_child(UI.label("Monstros derrotados: %d\nIntegridade das vilas: %d%%\nConstruções perdidas: %d\nHabitantes perdidos: %d" % [r.kills, int(r.integrity * 100), r.lost, r.fallen]))
	if r.victory and r.has("gear"):
		var g: Dictionary = r.gear
		box.add_child(UI.label("Recompensa do dia: %s (%s, %s)" % [g.name, Gear.RARITY[int(g.rarity)][0].to_lower(), Gear.text(g)], Gear.color(g)))
	if r.victory:
		var gain := UI.row([UI.label("Ganhos:", UITheme.DIM)], 8)
		for k in r.reward:
			gain.add_child(UI.row([UI.icon("icon_" + k, 12), UI.label("+%d" % int(r.reward[k]), UITheme.GOOD)], 2))
		gain.add_child(UI.label("+%d XP" % r.xp, UITheme.GOOD))
		box.add_child(gain)
	else:
		box.add_child(UI.para("Você perdeu 30% do estoque e a onda vai se repetir. Herói, níveis, moradores e construções continuam com você.", 280, UITheme.PARCH))
	var b := UI.button("Novo dia", func(): ui.close())
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(b)

static var gear_pick := -1

## Quadrado com o sprite da peça e a borda na cor da raridade.
func _gear_cell(g: Dictionary, on: bool, tip: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(36, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a2730") if not on else Color("4a4252")
	sb.border_color = Color("5a5260") if g.is_empty() else Gear.color(g)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	for st in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = sb.duplicate()
		if st == "hover":
			s.bg_color = s.bg_color.lightened(0.12)
		b.add_theme_stylebox_override(st, s)
	if not g.is_empty():
		var pic := UI.picture(Gear.icon(g), 32)
		pic.position = Vector2(2, 2)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
	return b

## Encaixe do herói: mostra a peça usada (clique para tirar) ou o desenho apagado do encaixe.
func _gear_slot(ui: UIManager, u: Unit, slot: String) -> Button:
	var g: Dictionary = u.champ.gear.get(slot, {})
	var tip := "%s: vazio" % Gear.SLOT_NAMES[slot] if g.is_empty() else "%s\n%s %s\nClique para guardar no baú" % [g.name, Gear.SLOT_NAMES[slot], Gear.text(g)]
	var b := _gear_cell(g, false, tip)
	b.custom_minimum_size = Vector2(44, 44)
	if g.is_empty():
		var ghost := UI.picture(Gear.empty_icon(slot), 32)
		ghost.position = Vector2(6, 6)
		ghost.modulate = Color(0.3, 0.3, 0.35, 0.8)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ghost)
	else:
		b.get_child(0).custom_minimum_size = Vector2(36, 36)
		b.get_child(0).size = Vector2(36, 36)
		b.get_child(0).position = Vector2(4, 4)
		b.pressed.connect(func():
			ui.world.champions.unequip(u, slot)
			ui.open("heroes"))
	return b

static var hero_pick: Unit

func _heroes(ui: UIManager, box: VBoxContainer) -> void:
	var champions := ui.world.champions
	var all := champions.all()
	if not is_instance_valid(hero_pick) or not all.has(hero_pick):
		hero_pick = all[0] if not all.is_empty() else null
	var list := UI.column([UI.label("Heróis %d/%d" % [all.size(), champions.limit()], UITheme.GOLD)], 2)
	for item in all:
		var u: Unit = item
		var b := UI.button("%s Nv %d%s" % [u.champ.name, u.champ.level, " +" if u.champ.points > 0 else ""], func():
			hero_pick = u
			ui.open("heroes"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.x = 96
		if u == hero_pick:
			b.add_theme_stylebox_override("normal", UITheme.box("btn_hover", 6, Vector2(8, 2)))
		list.add_child(b)
	var row := UI.row([UI.card(list)], 5)
	if hero_pick:
		var u := hero_pick
		var c: Dictionary = u.champ
		# Tela de equipamentos: o herói no meio, os encaixes em volta.
		var doll := GridContainer.new()
		doll.columns = 3
		doll.add_theme_constant_override("h_separation", 4)
		doll.add_theme_constant_override("v_separation", 4)
		for slot in ["shoulders", "helmet", "amulet", "weapon", "", "chest", "gloves", "boots", "ring"]:
			if slot == "":
				var body := UI.picture(UI.sprite(u.sprite.texture, u.sprite.hframes, Unit.FRAMES.get(u.sheet, {"idle": [0]}).idle[0]), 44, 44)
				doll.add_child(body)
				continue
			doll.add_child(_gear_slot(ui, u, slot))
		var stats := UI.column([UI.label("%s, %s  Nv %d" % [c.name, u.data.display_name, c.level], UITheme.GOLD),
			UI.label("XP %d/%d" % [c.xp, Champions.xp_needed(c.level)] if c.level < Champions.MAX_LEVEL else "Nível máximo", UITheme.DIM),
			UI.label("Vida %d  Dano %d" % [int(champions.max_hp(u)), int(champions.damage(u))]),
			UI.label("Crítico %d%%  Ataque x%.2f" % [int(champions.crit(u) * 100), champions.haste(u)])], 1)
		var skill: Dictionary = HeroClass.CLASSES[c["class"]]
		stats.add_child(UI.para("%s%s" % [skill.skill, "" if c.level >= Champions.SKILL_LEVEL else " (nível %d)" % Champions.SKILL_LEVEL], 150, UITheme.GOOD if c.level >= Champions.SKILL_LEVEL else UITheme.DIM))
		stats.add_child(UI.label("Pontos: %d" % c.points, UITheme.GOLD if c.points > 0 else UITheme.DIM))
		for key in Champions.UPS:
			var up: String = key
			stats.add_child(UI.row([UI.button("+", func():
				champions.spend(u, up), c.points > 0, Champions.UPS[up][2]), UI.label("%s %d" % [Champions.UPS[up][0], c.ups[up]])], 4))
		stats.custom_minimum_size.x = 150
		row.add_child(UI.card(UI.row([UI.column([UI.label("Equipamento", UITheme.GOLD), doll], 3), stats], 8)))
		# Baú: grade de sprites; clicar mostra a peça e compara com a do herói.
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 3)
		grid.add_theme_constant_override("v_separation", 3)
		if gear_pick >= Game.gear.size():
			gear_pick = -1
		for i in Game.gear.size():
			var index: int = i
			var g: Dictionary = Game.gear[i]
			var cell := _gear_cell(g, index == gear_pick, "%s\n%s %s" % [g.name, Gear.SLOT_NAMES[g.slot], Gear.text(g)])
			cell.pressed.connect(func():
				gear_pick = -1 if gear_pick == index else index
				ui.open("heroes"))
			grid.add_child(cell)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(164, 118)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.add_child(grid)
		var chest := UI.column([UI.label("Baú (%d/%d)" % [Game.gear.size(), Gear.MAX_STORED], UITheme.GOLD), scroll], 3)
		if Game.gear.is_empty():
			chest.add_child(UI.para("Vazio. Recolha o que os monstros largam ou sobreviva à noite.", 160))
		elif gear_pick < 0:
			chest.add_child(UI.para("Clique numa peça para ver e equipar.", 160))
		else:
			var g: Dictionary = Game.gear[gear_pick]
			var now: Dictionary = c.gear.get(g.slot, {})
			var detail := UI.column([UI.para(g.name, 120, Gear.color(g)), UI.para("%s, %s" % [Gear.RARITY[int(g.rarity)][0], Gear.text(g)], 120, UITheme.PARCH),
				UI.para("Usando: " + ("nada" if now.is_empty() else Gear.text(now)), 120, UITheme.DIM)], 1)
			var pick := gear_pick
			detail.add_child(UI.row([UI.button("Equipar", func():
				champions.equip(u, pick)
				gear_pick = -1
				ui.open("heroes")), UI.button("%d" % Gear.price(g), func():
				champions.sell(pick)
				gear_pick = -1
				ui.open("heroes"), true, "Vender por ouro", "icon_gold")], 4))
			var big := _gear_cell(g, true, "")
			big.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			chest.add_child(UI.row([big, detail], 4))
		chest.custom_minimum_size.x = 164
		row.add_child(UI.card(chest))
	box.add_child(row)
	var cost := champions.cost()
	var promote := UI.row([UI.label("Chamar herói ao Quartel:", UITheme.GOLD)], 3)
	for id in Champions.CLASSES:
		var cls: String = id
		var err := champions.promote_error(cls)
		promote.add_child(UI.button(HeroClass.CLASSES[cls].name, func():
			var fail := champions.promote(cls)
			if fail != "": ui.toast(fail)
			ui.open("heroes"), err == "", err if err != "" else HeroClass.CLASSES[cls].text))
	box.add_child(promote)
	box.add_child(UI.row([UI.label("Custo:", UITheme.DIM), UI.cost(cost)], 6))

static var upgrade := {}

func _upgrade(ui: UIManager, box: VBoxContainer) -> void:
	var lines := UI.column([UI.label("%s chegou ao nível %d" % [upgrade.name, upgrade.level], UITheme.GOLD)], 2)
	for line in upgrade.changes:
		lines.add_child(UI.label(line, UITheme.GOOD if line.begins_with("NOVO") else UITheme.PARCH))
	lines.custom_minimum_size.x = 230
	box.add_child(UI.row([UI.picture(Db.tex("scenery/" + upgrade.sprite), 72, 96), UI.card(lines)], 8))
	var ok := UI.button("Ótimo!", func(): ui.close())
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ok)

func _stable(ui: UIManager, box: VBoxContainer) -> void:
	var hall := ui.world.villages.capital().hall.level
	var row := UI.row([], 5)
	for i in Game.MOUNTS.size():
		var m: Dictionary = Game.MOUNTS[i]
		var col := UI.column([UI.picture(Db.tex("scenery/mount_%d_1_0" % i), 96, 80), UI.label(m.name, UITheme.GOLD), UI.label("+%d%% de velocidade" % roundi((m.speed - 1.0) * 100), UITheme.GOOD)], 2)
		col.custom_minimum_size.x = 120
		if Game.mount > i:
			col.add_child(UI.label("Comprado", UITheme.DIM))
		elif Game.mount == i:
			var err := Game.mount_error(hall)
			col.add_child(UI.cost(m.cost))
			col.add_child(UI.button("Comprar", func():
				var fail := Game.buy_mount(hall)
				if fail != "": ui.toast(fail)
				ui.open("stable"), err == "", err))
			if err != "":
				col.add_child(UI.para(err, 116, UITheme.BAD))
		else:
			col.add_child(UI.para("Compre a anterior primeiro.", 116))
		row.add_child(UI.card(col, Game.mount == i + 1))
	box.add_child(row)
	box.add_child(UI.label("Y monta e desmonta. O explorador desce sozinho para pescar, descansar e coletar.", UITheme.DIM))

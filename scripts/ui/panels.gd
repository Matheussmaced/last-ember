## Janelas do jogo, todas ligadas aos sistemas reais.
class_name Panels
extends RefCounted

static var last_report: Dictionary = {}
static var draft: Dictionary = {}

const TITLES := {"pause": "Pausa", "help": "Como jogar", "build": "Construções", "inventory": "Mochila", "create": "Crie seu personagem",
	"character": "Herói", "talents": "Talentos", "map": "Mapa do continente", "village": "Vilas", "craft": "Forja",
	"prepare": "Próxima noite", "results": "Amanhecer", "settings": "Configurações", "confirm_new": "Novo jogo", "heroes": "Heróis da vila", "upgrade": "Melhoria concluída!", "stable": "Montarias", "demo_end": "Fim da demo", "versus": "Versus 1v1", "versus_info": "Bestiário do 1v1", "guardiao": "Guardião da Brasa", "slots": "Jogos salvos"}

static func create(ui: UIManager, name: String) -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	if ui.world == null:
		overlay.add_child(MenuBackdrop.new(name == "menu"))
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
	# cartões de modo na metade de baixo, entrando um a um; o cartão sob o mouse sobe e acende
	var zone := CenterContainer.new()
	zone.set_anchors_preset(Control.PRESET_FULL_RECT)
	zone.anchor_top = 0.55
	zone.offset_top = 0
	zone.offset_bottom = -8
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(zone)
	var col := UI.column([], 5)
	zone.add_child(col)
	var cards := UI.row([], 8)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(cards)
	# Aventura: o jogo principal, com os slots
	var last := Game.saver.peek(Game.saver.slot)
	var hero := ExplorerArt.full(HeroClass.clean(last.get("look", {})) if not last.is_empty() else HeroClass.clean(HeroClass.defaults()))
	var adv: Array = []
	if Game.saver.exists():
		adv.append(["Continuar", func(): ui.main.start_game(true, true)])
	adv.append(["Novo jogo", func():
		slot_mode = "new"
		ui.open("slots")])
	if Game.saver.any_exists():
		adv.append(["Carregar", func():
			slot_mode = "load"
			ui.open("slots")])
	var modes: Array = [["AVENTURA", hero, "Explore, erga a vila e sobreviva às noites.", adv]]
	modes.append(["GUARDIÃO DA BRASA", Db.tex("scenery/crystal"), "Torres numa estrada fixa, 3 mapas e modo infinito.", [["Jogar", func(): ui.open("guardiao")]]])
	if not OS.has_feature("demo"):
		modes.append(["VERSUS 1v1", Db.tex("scenery/archer_tower_lv7"), "Contra um amigo online ou contra o robô.", [["Jogar", func(): ui.open("versus")]]])
	for i in modes.size():
		cards.add_child(_mode_card(modes[i], i))
	# atalhos pequenos embaixo
	var extra := UI.row([], 6)
	extra.alignment = BoxContainer.ALIGNMENT_CENTER
	for it in [["Como jogar", func(): ui.open("help")], ["Configurações", func(): ui.open("settings")], ["Sair", func(): ui.get_tree().quit()]]:
		var b := UI.button(it[0], it[1])
		for state in ["normal", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, UITheme.box("pill", 10, Vector2(12, 4)))
		b.add_theme_stylebox_override("hover", UITheme.box("btn_hover", 6, Vector2(12, 4)))
		b.add_theme_color_override("font_color", UITheme.PARCH)
		b.add_theme_color_override("font_hover_color", UITheme.GOLD)
		b.custom_minimum_size = Vector2(96, 0)
		extra.add_child(b)
	extra.modulate.a = 0.0
	extra.tree_entered.connect(func(): extra.create_tween().tween_property(extra, "modulate:a", 1.0, 0.4).set_delay(0.5))
	col.add_child(extra)
	var v := UI.label("v%s" % ProjectSettings.get_setting("application/config/version"), UITheme.DIM)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	overlay.add_child(v)

## Um cartão de modo: imagem, nome, uma frase e os botões do modo.
func _mode_card(m: Array, i: int) -> PanelContainer:
	var inner := UI.column([], 2)
	inner.custom_minimum_size = Vector2(118, 0)
	var name := UI.label(m[0], UITheme.GOLD)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pic := UI.picture(m[1], 34, 38)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var text := UI.para(m[2], 118, UITheme.DIM)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for c in [pic, name, text]:
		inner.add_child(c)
	for a in m[3]:
		inner.add_child(UI.button(a[0], a[1]))
	var card := UI.card(inner)
	card.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(8, 6)))
	card.custom_minimum_size.y = 128
	card.self_modulate = Color(1, 1, 1, 0.92)
	card.modulate.a = 0.0
	card.resized.connect(func(): card.pivot_offset = card.size / 2.0)
	card.tree_entered.connect(func():
		var tw := card.create_tween().set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.35).set_delay(0.15 + 0.12 * i)
		card.position.y += 20
		tw.tween_property(card, "scale", Vector2.ONE, 0.4).from(Vector2(0.85, 0.85)).set_delay(0.15 + 0.12 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	card.mouse_entered.connect(func():
		card.add_theme_stylebox_override("panel", UITheme.box("card_on", 8, Vector2(8, 6)))
		card.create_tween().tween_property(card, "scale", Vector2(1.05, 1.05), 0.12).set_trans(Tween.TRANS_SINE))
	card.mouse_exited.connect(func():
		if card.get_global_rect().has_point(card.get_global_mouse_position()):
			return
		card.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(8, 6)))
		card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE))
	return card

static func quit_game(ui: UIManager) -> void:
	if Versus.active:
		Versus.leave()
	else:
		ui.main.to_menu()

func _versus(ui: UIManager, box: VBoxContainer) -> void:
	var V := Versus
	var sub := UI.para("10 rodadas: cada um defende 5 e ataca 5. Vence quem somar mais pontos.", 420, UITheme.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	if V.searching:
		box.add_child(_versus_search(ui))
	elif V.lobby != "":
		_versus_lobby(ui, box)
		return
	else:
		box.add_child(UI.row([_versus_quick(ui), _versus_friend(ui), _versus_bot(ui)], 6))
		var bad: bool = V.status.begins_with("Não") or V.status.begins_with("Sala") or V.status.begins_with("A conexão") or V.status.begins_with("O rival") or V.status.begins_with("Servidor")
		if bad or V.vs_bot or (V.online and V.room_code == "" and not V.searching):
			var st := UI.para(V.status, 360, UITheme.BAD if bad else UITheme.GOLD)
			st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(st)
	box.add_child(UI.button("Voltar", func():
		V.leave_net()
		ui.open("menu")))

func _versus_card(pic: Control, title: String, text: String, parts: Array) -> PanelContainer:
	var col := UI.column([], 4)
	col.custom_minimum_size = Vector2(146, 150)
	var head := CenterContainer.new()
	head.custom_minimum_size = Vector2(0, 40)
	head.add_child(pic)
	col.add_child(head)
	var t := UI.label(title, UITheme.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var d := UI.para(text, 140, UITheme.PARCH)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(d)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(fill)
	for c in parts:
		col.add_child(c)
	return UI.card(col)

func _versus_quick(ui: UIManager) -> PanelContainer:
	var go := UI.button("Procurar partida", func():
		var err := Versus.queue_online_match()
		if err != "":
			ui.toast(err)
		ui.open("versus"), true, "Entra na fila e joga contra o primeiro jogador que também estiver procurando")
	go.custom_minimum_size.y = 24
	return _versus_card(UI.picture(Db.tex("scenery/archer_tower_lv7"), 36, 40), "PARTIDA RÁPIDA", "Enfrente quem estiver procurando partida agora.", [go])

func _versus_friend(ui: UIManager) -> PanelContainer:
	var V := Versus
	var parts: Array = []
	var text := "Crie uma sala e mande o código, ou digite o código do seu amigo."
	parts.append(UI.button("Criar sala", func():
		var err := V.host_online()
		if err != "":
			ui.toast(err)))
	var room := LineEdit.new()
	room.placeholder_text = "código"
	room.max_length = 4
	room.custom_minimum_size.x = 70
	room.alignment = HORIZONTAL_ALIGNMENT_CENTER
	room.text = V.last_ip if V.last_ip.length() <= 4 else ""
	room.text_changed.connect(func(t): V.last_ip = t)
	var join := func():
		var err := V.join_online(room.text)
		if err != "":
			ui.toast(err)
	room.text_submitted.connect(func(_t): join.call())
	parts.append(UI.row([room, UI.button("Entrar", join)], 3))
	var pic := UI.row([UI.picture(Db.tex("scenery/archer_tower_lv1"), 26, 34), UI.picture(Db.tex("scenery/frost_tower_lv1"), 26, 34)], 2)
	return _versus_card(pic, "COM UM AMIGO", text, parts)

func _versus_bot(ui: UIManager) -> PanelContainer:
	var tips := ["Gasta só parte da horda, espalha os monstros e quase não usa cartas. Constrói 1 torre por dia.", "Usa toda a horda num lado e as cotas do dia. Joga cartas de vez em quando.", "Prefere os monstros fortes, concentra e funde. Reergue ruínas, cerca as torres com muros e joga cartas sem parar."]
	var go := UI.button("Montar partida", func(): Versus.open_bot_lobby(), true, "Escolha a dificuldade e o mapa antes de começar")
	go.custom_minimum_size.y = 24
	return _versus_card(UI.monster("skeleton", 36), "CONTRA O ROBÔ", "Treine sozinho, sem internet. Escolha o robô e o mapa.", [go])

## Lobby antes da partida com amigo ou com o robô: jogadores à esquerda, mapa à direita, Começar embaixo.
func _versus_lobby(ui: UIManager, box: VBoxContainer) -> void:
	var V := Versus
	var room: bool = V.lobby == "room"
	var owner: bool = not room or V.is_host
	# cabeçalho: código da sala (ou o modo)
	var head := UI.row([], 6)
	if room:
		head.add_child(UI.label("SALA", UITheme.DIM))
		var code := UI.label(V.room_code if V.room_code != "" else "....", UITheme.GOLD, true)
		code.add_theme_font_size_override("font_size", 22)
		head.add_child(code)
		if V.room_code != "" and V.is_host:
			head.add_child(UI.button("Copiar código", func():
				DisplayServer.clipboard_set(V.room_code)
				ui.toast("Código copiado! Mande para o seu amigo.")))
	else:
		head.add_child(UI.label("PARTIDA CONTRA O ROBÔ", UITheme.GOLD, true))
	box.add_child(_center(head))
	# jogadores
	var players := UI.column([], 4)
	players.custom_minimum_size = Vector2(190, 0)
	players.add_child(UI.label("JOGADORES", UITheme.DIM))
	var last := Game.saver.peek(Game.saver.slot)
	var look: Dictionary = HeroClass.clean(last.get("look", {})) if not last.is_empty() else HeroClass.clean(HeroClass.defaults())
	var me_first: bool = owner
	players.add_child(_lobby_player(UI.hero_portrait(look, 30), "Você" + (" (dono da sala)" if room and V.is_host else ""), "Defende primeiro" if me_first else "Ataca primeiro", UITheme.GOOD))
	var vs := UI.label("VS", UITheme.GOLD, true)
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	players.add_child(vs)
	if room:
		var there: bool = V.connected
		var pic: Control = UI.monster("goblin", 30) if not there else UI.picture(Db.tex("scenery/frost_tower_lv1"), 26, 30)
		players.add_child(_lobby_player(pic, ("Amigo" if V.is_host else "Dono da sala") if there else "Esperando o amigo...", ("Ataca primeiro" if V.is_host else "Defende primeiro") if there else "Mande o código da sala", UITheme.PARCH if there else UITheme.DIM))
	else:
		var tips := ["Gasta só parte da horda, espalha os monstros e quase não usa cartas.", "Usa toda a horda num lado e joga cartas de vez em quando.", "Prefere monstros fortes, cerca as torres com muros e joga cartas sem parar."]
		players.add_child(_lobby_player(UI.monster("skeleton", 30), "Robô " + V.BOT_NAMES[V.bot_level], tips[V.bot_level], UITheme.PARCH))
		var lv := UI.row([], 2)
		for i in 3:
			var level := i
			var b := UI.button(V.BOT_NAMES[i], func():
				V.bot_level = level
				Sound.play("click")
				ui.open("versus"), not V.vs_bot, tips[i])
			if V.bot_level == i:
				b.modulate = Color(1.3, 1.15, 0.75)
			lv.add_child(b)
		players.add_child(_center(lv))
	# mapa
	var maps := UI.column([], 3)
	maps.add_child(UI.label("MAPA" + ("" if owner else " · quem escolhe é o dono da sala"), UITheme.DIM))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	for m in range(-1, MapGenerator.START_BIOMES.size()):
		grid.add_child(_lobby_map_tile(ui, m, owner))
	maps.add_child(grid)
	var pick: int = V.map_pick
	var about: String = "Um dos cinco vales, sorteado na hora de começar." if pick < 0 else MapGenerator.START_BIOMES[pick].text
	maps.add_child(UI.para(about + " As duas metades usam o mesmo vale.", 250, UITheme.PARCH))
	box.add_child(UI.row([UI.card(players), UI.card(maps)], 6))
	# começar / sair
	var can: bool = owner and (not room or V.connected) and not V.vs_bot
	var why := ""
	if room and not V.connected:
		why = "Esperando o amigo entrar na sala..."
	elif room and not V.is_host:
		why = "Esperando o dono da sala começar..."
	elif V.vs_bot:
		why = V.status
	var go := UI.button("Começar partida", func():
		var err := V.lobby_start()
		if err != "":
			ui.toast(err)
		ui.open("versus"), can, "Começa a primeira metade: quem defende monta a vila de dia")
	go.custom_minimum_size = Vector2(150, 24)
	var leave := UI.button("Sair da sala" if room else "Voltar", func():
		V.close_lobby()
		ui.open("versus"))
	var foot := UI.row([leave, go], 8)
	if why != "":
		foot.add_child(UI.label(why, UITheme.GOLD))
	box.add_child(_center(foot))

func _lobby_player(pic: Control, name: String, line: String, col: Color) -> PanelContainer:
	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(34, 34)
	holder.add_child(pic)
	return UI.card(UI.row([holder, UI.column([UI.label(name, col), UI.para(line, 140, UITheme.DIM)], 1)], 5))

const LOBBY_MAP_ART := [["oak_0", "oak_1", "pine_0"], ["snowpine_0", "snowpine_1", "snowpine_0"], ["palm", "cactus", "palm"], ["palm", "oak_2", "palm"], ["dead_0", "dead_1", "dead_0"]]
const LOBBY_MAP_GROUND := ["5a9a3c", "e4ecf4", "e0bc72", "2f6a2a", "4e5a3a"]

## Quadrinho de um mapa: chão do bioma com três árvores dele, o nome embaixo; "?" para o sorteado.
func _lobby_map_tile(ui: UIManager, m: int, owner: bool) -> Button:
	var V := Versus
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(80, 50)
	var on: bool = V.map_pick == m
	b.add_theme_stylebox_override("normal", UITheme.box("card_on" if on else "card", 4))
	b.add_theme_stylebox_override("hover", UITheme.box("card_on", 4))
	b.add_theme_stylebox_override("pressed", UITheme.box("card_on", 4))
	b.add_theme_stylebox_override("disabled", UITheme.box("card_on" if on else "card", 4))
	b.disabled = not owner
	b.tooltip_text = "Sorteado" if m < 0 else "%s\n%s" % [MapGenerator.START_BIOMES[m].name, MapGenerator.START_BIOMES[m].text]
	b.pressed.connect(func():
		Sound.play("click")
		V.set_map(m)
		ui.open("versus"))
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.draw.connect(func():
		var r := Rect2(Vector2(4, 4), Vector2(72, 30))
		if m < 0:
			art.draw_rect(r, Color("2a2234"))
			for k in 5:
				var c := Color(LOBBY_MAP_GROUND[k])
				art.draw_rect(Rect2(r.position + Vector2(k * 14.4, 0), Vector2(14.4, 30)), c.darkened(0.45))
			art.draw_string(art.get_theme_default_font(), r.position + Vector2(0, 22), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color("ffd860"))
		else:
			var g := Color(LOBBY_MAP_GROUND[m])
			art.draw_rect(r, g)
			for k in 6:
				art.draw_rect(Rect2(r.position + Vector2(fmod(k * 23.0 + m * 7.0, 66.0), 4 + (k * 11) % 22), Vector2(4, 2)), g.darkened(0.12))
			for k in 3:
				var id: String = LOBBY_MAP_ART[m][k]
				if Db.scenery.has(id):
					var tx := Db.tex("scenery/" + id)
					var sc := 22.0 / maxf(1.0, tx.get_height())
					var sz := tx.get_size() * sc
					art.draw_texture_rect(tx, Rect2(Vector2(r.position.x + 10 + k * 22 - sz.x / 2.0 + 8, r.end.y - sz.y - 1).floor(), sz), false)
		art.draw_rect(r, Color(0, 0, 0, 0.5), false, 1.0)
		var label := "Sorteado" if m < 0 else String(MapGenerator.START_BIOMES[m].short)
		art.draw_string(art.get_theme_default_font(), Vector2(0, 45), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 8, UITheme.GOLD if on else UITheme.PARCH))
	b.add_child(art)
	return b

## Tela da fila: tempo procurando, jogadores conectados e, se ninguém aparecer, a oferta do robô.
func _versus_search(ui: UIManager) -> PanelContainer:
	var V := Versus
	var col := UI.column([], 5)
	col.custom_minimum_size = Vector2(300, 150)
	if V.queue_ask:
		var t := UI.label("NINGUÉM NA FILA AGORA", UITheme.GOLD, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(t)
		var q := UI.para(("Procuramos por %d segundos e nenhum jogador apareceu." % int(V.QUEUE_WAIT) if V.search_t >= 0.0 else "O servidor de partidas não respondeu.") + " Quer jogar contra o robô?", 290, UITheme.PARCH)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(q)
		var lv := UI.row([], 3)
		for i in 3:
			var level := i
			lv.add_child(UI.button("Robô " + V.BOT_NAMES[i], func():
				V.leave_net()
				var err := V.play_bot(level)
				if err != "":
					ui.toast(err)
				ui.open("versus")))
		col.add_child(_center(lv))
		col.add_child(_center(UI.row([UI.button("Continuar procurando", func(): V.keep_searching()), UI.button("Cancelar", func():
			V.leave_net()
			ui.open("versus"))], 4)))
	else:
		var t := UI.label("PROCURANDO RIVAL" + ".".repeat(1 + int(maxf(0.0, V.search_t)) % 3), UITheme.GOLD, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(t)
		var s := int(maxf(0.0, V.search_t))
		var line := "Conectando ao servidor... a primeira conexão do dia pode demorar um pouco." if V.search_t < 0.0 else "Na fila há %d:%02d" % [s / 60, s % 60]
		var l := UI.para(line, 290, UITheme.PARCH)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		if V.search_t >= 0.0:
			var bar := UI.bar(220, "gold")
			bar.max_value = V.QUEUE_WAIT
			bar.value = minf(V.search_t, V.QUEUE_WAIT)
			col.add_child(_center(bar))
			var n := UI.label("Jogadores conectados agora: %d" % maxi(1, V.queue_online), UITheme.DIM)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(n)
		col.add_child(_center(UI.button("Cancelar", func():
			V.leave_net()
			ui.open("versus"))))
	return UI.card(col)

func _center(c: Control) -> CenterContainer:
	var h := CenterContainer.new()
	h.add_child(c)
	return h

## Bestiário do 1v1: figuras e números de todos os monstros (com a força desta rodada) e de todas as torres.
func _versus_info(ui: UIManager, box: VBoxContainer) -> void:
	var V := Versus
	var tabs := UI.row([], 4)
	for tb in [["monsters", "Monstros"], ["towers", "Torres"]]:
		var b := UI.button(tb[1], func(): V.best_tab = tb[0]; V.best_pick = "goblin" if tb[0] == "monsters" else "archer_tower"; ui.open("versus_info"))
		if V.best_tab == tb[0]:
			b.add_theme_color_override("font_color", UITheme.GOLD)
		tabs.add_child(b)
	box.add_child(tabs)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	var detail := UI.column([], 3)
	detail.custom_minimum_size = Vector2(240, 250)
	var ids: Array = []
	if V.best_tab == "monsters":
		for t in V.TIERS:
			ids.append_array(V.TIERS[t].ids)
	else:
		ids = Db.buildings.values().filter(func(d): return d.is_tower()).map(func(d): return d.id)
		ids.sort_custom(func(a, b): return int(V.TOWER_UNLOCK.get(a, 9)) < int(V.TOWER_UNLOCK.get(b, 9)))
	for id in ids:
		var tex: Texture2D = V.monster_icon(id) if V.best_tab == "monsters" else Db.tex("scenery/%s_lv1" % id)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(50, 50)
		var on: bool = V.best_pick == id
		b.add_theme_stylebox_override("normal", UITheme.box("card_on" if on else "card", 4))
		b.add_theme_stylebox_override("hover", UITheme.box("card_on", 4))
		b.add_theme_stylebox_override("pressed", UITheme.box("card_on", 4))
		b.tooltip_text = Db.enemies[id].display_name if V.best_tab == "monsters" else Db.buildings[id].display_name
		b.pressed.connect(func(): V.best_pick = id; ui.open("versus_info"))
		var pic := UI.picture(tex, 38)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		pic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		grid.add_child(b)
	if V.best_tab == "monsters":
		detail.add_child(VersusHud.monster_detail(V.best_pick, 236))
	else:
		var d: BuildingData = Db.buildings[V.best_pick]
		var lv := clampi(mini(V.round_i, 5), 1, d.max_level)
		detail.add_child(UI.row([UI.card(UI.picture(Db.tex("scenery/%s_lv1" % d.id), 56)), UI.label(d.display_name, UITheme.GOLD, true)], 6))
		detail.add_child(UI.para(V.tower_sheet(d, lv).get_slice("\n", 1) + "\n" + "\n".join(Array(V.tower_sheet(d, lv).split("\n")).slice(2)), 236, UITheme.PARCH))
		detail.add_child(UI.para("Números no nível %d (o máximo de hoje). Cada nível: +24%% de dano, alcance e cadência um pouco maiores." % lv, 236, UITheme.DIM))
	box.add_child(UI.row([grid, detail], 12))

static var slot_mode := "new" ## "new": escolher onde criar; "load": escolher qual abrir
static var slot_pick := 1

func _confirm_new(ui: UIManager, box: VBoxContainer) -> void:
	var d := Game.saver.peek(slot_pick)
	box.add_child(UI.para("O slot %d já tem o jogo de %s. Começar aqui apaga só este slot; os outros ficam como estão." % [slot_pick, _slot_name(d)], 240, UITheme.PARCH))
	box.add_child(UI.row([UI.button("Apagar e criar", func(): _pick_slot(ui, slot_pick, "create")), UI.button("Voltar", func(): ui.open("slots"))], 6))

func _slot_name(d: Dictionary) -> String:
	var look: Dictionary = d.get("look", {})
	var n := String(look.get("name", "")).strip_edges()
	return n if n != "" else "Explorador"

func _pick_slot(ui: UIManager, i: int, next: String) -> void:
	Game.saver.use(i)
	Game.settings.slot = i
	Game.save_settings()
	if next == "load":
		ui.main.start_game(true, true)
	else:
		ui.open(next)

## Três slots: cada um mostra herói, nível, dia e onda; novo jogo num slot ocupado pede confirmação.
func _slots(ui: UIManager, box: VBoxContainer) -> void:
	box.add_child(UI.para("Escolha onde começar o novo jogo." if slot_mode == "new" else "Escolha qual jogo continuar.", 300, UITheme.DIM))
	var row := UI.row([], 8)
	for i in range(1, SaveManager.SLOTS + 1):
		var k := i
		var d := Game.saver.peek(i)
		var col := UI.column([UI.label("Slot %d" % i, UITheme.GOLD, true)], 4)
		col.custom_minimum_size = Vector2(150, 0)
		if d.is_empty():
			col.add_child(UI.picture(Db.tex("scenery/crystal"), 48, 64))
			col.add_child(UI.label("Vazio", UITheme.DIM))
			if slot_mode == "new":
				col.add_child(UI.button("Criar aqui", func(): _pick_slot(ui, k, "create")))
		else:
			var st: Dictionary = d.get("stats", {})
			col.add_child(UI.picture(ExplorerArt.full(HeroClass.clean(d.get("look", {}))), 48, 64))
			col.add_child(UI.label(_slot_name(d), UITheme.PARCH))
			col.add_child(UI.label("Nível %d · Dia %d" % [int(st.get("level", 1)), int(d.get("day", 1))], UITheme.DIM))
			col.add_child(UI.label("Melhor onda: %d" % int(d.get("best_wave", 0)), UITheme.DIM))
			if slot_mode == "new":
				col.add_child(UI.button("Substituir", func():
					slot_pick = k
					ui.open("confirm_new")))
			else:
				col.add_child(UI.button("Continuar", func(): _pick_slot(ui, k, "load")))
		if i == Game.saver.slot and not d.is_empty():
			col.add_child(UI.label("último jogado", UITheme.GOLD))
		row.add_child(UI.card(col))
	box.add_child(row)
	box.add_child(UI.button("Voltar", func(): ui.open("menu")))

func _create(ui: UIManager, box: VBoxContainer) -> void:
	if draft.is_empty():
		draft = HeroClass.defaults()
	var set_key := func(key: String, v):
		draft[key] = v
		ui.open("create")
	if Game.demo:
		draft.visual = Game.DEMO_LOOK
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
	if Game.demo:
		grid.queue_free()
		right.add_child(UI.para("Demo: uma só aparência de explorador. As outras 17 estão no jogo completo.", 220, UITheme.DIM))
	else:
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
		["Como jogar", func(): ui.open("help"), true], ["Configurações", func(): ui.open("settings"), true], ["Sair do 1v1" if Versus.active else "Menu principal", func(): Panels.quit_game(ui), true]]:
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
		["i_menu", "Câmera: setas, botão do meio ou bordas da tela. Roda do mouse: zoom. Espaço: voltar ao herói."],
		["i_menu", "HUD: o botão - em cada painel (menu, relógio, tarefa e minimapa) recolhe aquele painel; U recolhe ou abre todos de uma vez."]]:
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
		if int(Game.settings.get("hud_size", 0)) == idx:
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
	if Versus.defending():
		list = list.filter(func(d): return Versus.quota_kind(d) != "")
		box.add_child(UI.label("1v1: obras prontas na hora. Hoje restam %d torre(s), %d muro(s)/portão(ões) e %d melhoria(s)." % [Versus.quota_left("tower"), Versus.quota_left("wall"), Versus.quota_left("upgrade")], UITheme.GOLD))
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
		if Versus.active and d.is_tower():
			b.tooltip_text = Versus.tower_sheet(d, 1) + ("\n" + lock if lock != "" else "")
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
		var sk := Shrines.REGIONS.find(i)
		var flame := ("  *" if Shrines.is_lit(sk) else "  o") if sk >= 0 and known else ""
		found.add_child(UI.label("%s  %d/%d%s" % [ui.world.map.region_name(i), done, total, flame] if known else "???", UITheme.PARCH if known else Color("7a7482")))
	found.add_child(UI.label("Santuários da Brasa: %d de 6" % Game.shrines.size(), UITheme.GOLD))
	found.add_child(UI.para("o apagado   * aceso", 150, UITheme.DIM))
	var map := Minimap.new(w, Vector2(400, 200), true)
	map.process_mode = Node.PROCESS_MODE_ALWAYS
	box.add_child(UI.row([map, found], 8))
	box.add_child(UI.label("Dourado: vilas   Rosa: locais a investigar   Azul: santuário apagado   Laranja: aceso   Clique para levar a câmera", UITheme.DIM))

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
	# 0.8: são mais de 40; mostra os mais próximos de concluir e a contagem
	var all := Game.all_milestones()
	var open := all.filter(func(m): return not Game.milestones.has(m.id))
	open.sort_custom(func(a, b): return float(Game.stat_value(a.stat)) / a.goal > float(Game.stat_value(b.stat)) / b.goal)
	box.add_child(UI.label("Marcos concluídos: %d de %d" % [all.size() - open.size(), all.size()], UITheme.GOLD))
	for m in open.slice(0, 14):
		grid.add_child(UI.label("%s  %d/%d" % [m.text, mini(Game.stat_value(m.stat), m.goal), m.goal], UITheme.PARCH))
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
	if Game.defeats >= 2:
		var bless := UI.button("Bênção do Templo: %s" % ("aceita" if Game.blessing else "aceitar"), func():
			Game.blessing = not Game.blessing
			ui.open("prepare"), true, "Monstros com 15%% menos vida nesta noite, mas a recompensa cai pela metade. Disponível depois de %d derrotas seguidas." % Game.defeats, "ui/i_up")
		bless.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(bless)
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
		var loss := int(round(float(r.get("loss", 0.15)) * 100.0))
		var next_loss := int(round(World.DEFEAT_LOSS[mini(Game.defeats, World.DEFEAT_LOSS.size() - 1)] * 100.0))
		box.add_child(UI.para("Você perdeu %d%% do estoque e a onda vai se repetir. Herói, níveis, moradores e construções continuam com você. Se cair de novo, a perda será de %d%%." % [loss, next_loss], 280, UITheme.PARCH))
		if Game.defeats >= 2:
			box.add_child(UI.para("A Bênção do Templo está disponível na tela da próxima noite.", 280, UITheme.GOOD))
	if r.get("blessed", false):
		box.add_child(UI.label("Bênção do Templo: recompensa pela metade.", UITheme.DIM))
	if r.has("dream"):
		box.add_child(UI.card(UI.column([UI.label("Sonho da Brasa (%d de %d)" % [int(r.dream) + 1, Shrines.DREAMS.size()], UITheme.GOLD), UI.para(Shrines.DREAMS[int(r.dream)], 280, UITheme.PARCH)], 2)))
	if r.get("finale", false):
		box.add_child(UI.card(UI.column([UI.label("A Brasa chegou ao Farol!", UITheme.GOLD), UI.para("Com as seis chamas acesas, o Farol de pedra negra arde outra vez e a Noite recua. A vigília continua: as noites seguem, cada vez mais duras, para quem quiser ir além.", 280, UITheme.PARCH)], 2)))
	# gancho: o que vem a seguir
	var hook := UI.column([UI.label("Amanhã", UITheme.GOLD)], 1)
	for line in omens():
		hook.add_child(UI.para(line, 280, UITheme.PARCH))
	box.add_child(UI.card(hook))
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

## Demo: depois da última noite. Mostra o que a partida conquistou e o que o jogo completo tem a mais.
func _demo_end(ui: UIManager, box: VBoxContainer) -> void:
	box.add_child(UI.label("Você sobreviveu às %d noites da demo!" % Game.DEMO_WAVES, UITheme.GOLD))
	if not last_report.is_empty() and last_report.victory:
		box.add_child(UI.label("Última noite: %d monstros, %d%% de integridade" % [last_report.kills, int(last_report.integrity * 100)]))
	box.add_child(UI.label("Monstros derrotados na partida: %d" % Game.kills))
	box.add_child(UI.para("No jogo completo: noites sem fim e chefes a cada 5 ondas, heróis para recrutar e evoluir, 18 aparências do explorador, cavalo e corcel de guerra, e vilas e construções até o nível máximo.", 300, UITheme.PARCH))
	box.add_child(UI.para("Você pode continuar construindo de dia; a próxima noite fica para o jogo completo.", 300, UITheme.DIM))
	box.add_child(UI.row([UI.button("Continuar construindo", func(): ui.close()), UI.button("Menu principal", func(): ui.main.to_menu())], 6))

## Linhas do "Amanhã" no fim da noite: presságio da próxima, chefe que vem e o sonho da Brasa.
static func omens() -> PackedStringArray:
	var out := PackedStringArray()
	var plan := WaveManager.make_plan(Game.wave)
	var mods := PackedStringArray(plan.mods.map(func(m): return WaveManager.MODIFIERS[m].name))
	out.append("Próxima noite (onda %d): %s, vinda do %s." % [Game.wave, ", ".join(mods) if not mods.is_empty() else "sem presságio", ", ".join(PackedStringArray(plan.sides)).to_lower()])
	var boss := WaveManager.next_boss(Game.wave)
	if boss[1] != "":
		var name: String = Db.enemies[boss[1]].display_name
		out.append("O chefe %s vem esta noite!" % name if boss[0] == 0 else ("Falta 1 noite para o chefe %s." % name if boss[0] == 1 else "Chefe em %d noites: %s." % [boss[0], name]))
	var goal := TaskGuide.current_text()
	if goal != "":
		out.append("Meta: " + goal)
	return out

## Guardião da Brasa: escolha de mapa e dificuldade, recompensas, recorde do infinito e talentos permanentes.
static var guard_tab := "mapas"
func _guardiao(ui: UIManager, box: VBoxContainer) -> void:
	var p := GuardiaoData.load_progress()
	var tabs := UI.row([], 4)
	for t in [["mapas", "Mapas"], ["talentos", "Talentos"], ["arsenal", "Arsenal"]]:
		var key: String = t[0]
		var b := UI.button(t[1], func():
			guard_tab = key
			ui.open("guardiao"))
		if guard_tab == key:
			b.modulate = Color(1.25, 1.15, 0.8)
		tabs.add_child(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(spacer)
	if guard_tab == "arsenal": # cartas e poderes (scripts/guardiao/guardiao_arsenal.gd)
		tabs.add_child(UI.card(UI.label("Cartas: %d / %d" % [GuardiaoCards.ORDER.filter(func(id): return GuardiaoCards.unlocked(id)).size(), GuardiaoCards.ORDER.size()], UITheme.PARCH)))
	elif guard_tab != "talentos":
		var open_n := 0
		for mm in GuardiaoData.MAPS:
			open_n += int(GuardiaoData.unlocked(mm.id))
		tabs.add_child(UI.card(UI.label("Regiões: %d / %d" % [open_n, GuardiaoData.MAPS.size()], UITheme.PARCH)))
	if guard_tab == "talentos":
		var total := GuardiaoData.web().size() - 1
		var got := GuardiaoData.web().keys().filter(func(id): return id != "centro" and GuardiaoData.owned(id)).size()
		tabs.add_child(UI.card(UI.label("Desbloqueados: %d / %d" % [got, total], UITheme.PARCH)))
	var have := UI.row([UI.icon("icon_crystal_shard", 14), UI.label("%d brasas" % int(p.brasas), UITheme.GOLD)], 3)
	have.tooltip_text = "Ganhas vencendo fases. Compram talentos permanentes deste modo."
	tabs.add_child(have)
	box.add_child(tabs)
	if guard_tab == "talentos":
		_guardiao_talents(ui, box)
		return
	if guard_tab == "arsenal":
		GuardiaoArsenal.build(ui, box)
		return
	# mapa de mundo à esquerda, quadro da região escolhida à direita
	var world := GuardiaoWorld.new()
	var info := UI.column([], 3)
	info.custom_minimum_size = Vector2(230, 0)
	world.picked.connect(func(i): guard_diff = -2; _guardiao_info(ui, info, i))
	box.add_child(UI.row([UI.card(world), UI.card(info)], 5))
	_guardiao_info(ui, info, GuardiaoWorld.looking)
	box.add_child(UI.row([UI.label("Escolha a região e a dificuldade. Vença o chefe para abrir a trilha seguinte.", UITheme.DIM), UI.label("·  progresso salvo sozinho", UITheme.DIM)], 6))

static var guard_diff := -2 ## dificuldade marcada no quadro (-1 = infinito, -2 = escolher a sugerida)

## Linhas da região: bioma, clima e altares (a dica explica as regras) e os monstros novos que aparecem nela.
func _guardiao_traits(m: Dictionary) -> Array:
	var tag := UI.label(GuardiaoMaps.summary(m), UITheme.GOLD)
	tag.mouse_filter = Control.MOUSE_FILTER_PASS
	tag.tooltip_text = GuardiaoMaps.rules(m) if GuardiaoMaps.rules(m) != "" else "Região sem clima especial."
	var row := UI.row([], 2)
	var foes: Dictionary = m.get("foes", {})
	for k in foes:
		var info: Dictionary = GuardiaoFoes.KINDS[k]
		var pic := UI.monster(info.base, 18)
		pic.modulate = Color(info.tint)
		pic.tooltip_text = "%s · a partir da onda %d\n%s" % [info.name, int(foes[k]), info.text]
		row.add_child(pic)
	if foes.is_empty():
		row.add_child(UI.label("Chega na onda %d" % GuardiaoData.WAVES, UITheme.DIM))
	return [tag, row]

## Quadro da região: estado, nome, história, chefe com o desenho dele, dificuldades e o botão de iniciar.
func _guardiao_info(ui: UIManager, info: VBoxContainer, i: int) -> void:
	for c in info.get_children():
		c.queue_free()
	var p := GuardiaoData.progress
	var m: Dictionary = GuardiaoData.MAPS[i]
	var demo_lock := OS.has_feature("demo") and i > 0
	var ok := not demo_lock and GuardiaoData.unlocked(m.id)
	var won := false
	for d in GuardiaoData.DIFFS.size():
		won = won or GuardiaoData.stars(m.id, d) > 0
	var state := "REGIÃO VENCIDA" if won else ("REGIÃO DESBLOQUEADA" if ok else "REGIÃO TRANCADA")
	var tag := UI.card(UI.label(state, (UITheme.GOOD if won else UITheme.GOLD) if ok else UITheme.BAD))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info.add_child(tag)
	info.add_child(UI.label("%d. %s" % [i + 1, String(m.name).to_upper()], UITheme.GOLD))
	info.add_child(UI.para(m.story, 226, UITheme.PARCH))
	# chefe: o desenho inteiro do monstro, grande, num fundo escuro; embaixo do nome, bioma, clima, altares e
	# os monstros novos da região (as dicas explicam cada um)
	var boss: EnemyData = Db.enemies[m.boss]
	var art := UI.monster(m.boss, 42)
	art.custom_minimum_size = Vector2(52, 42)
	var who := UI.column([UI.label("CHEFE: " + boss.display_name + (" + " + Db.enemies[m.boss2].display_name if m.has("boss2") else ""), UITheme.PARCH)], 1)
	for c in _guardiao_traits(m):
		who.add_child(c)
	var boss_card := UI.card(UI.row([art, who], 4))
	boss_card.tooltip_text = "%s chega na onda %d, com escolta. Se chegar à Brasa, apaga várias vidas.\n%s" % [boss.display_name, GuardiaoData.WAVES, GuardiaoFoes.phase_tip(m.boss)]
	info.add_child(boss_card)
	if demo_lock:
		info.add_child(UI.label("Disponível na versão completa", UITheme.BAD))
		return
	if not ok:
		info.add_child(UI.label("Vença a região anterior para abrir a trilha", UITheme.BAD))
		return
	var endless := GuardiaoData.endless_open(m.id)
	if guard_diff == -2 or (guard_diff == -1 and not endless):
		guard_diff = 1 if GuardiaoData.stars(m.id, 0) > 0 or GuardiaoData.stars(m.id, 1) > 0 else 0
	for d in GuardiaoData.DIFFS.size():
		var df: Dictionary = GuardiaoData.DIFFS[d]
		var st := GuardiaoData.stars(m.id, d)
		var full := int(round(float(m.reward) * float(df.reward)))
		var pay := full if st == 0 else int(round(full * 0.34))
		var dd := d
		var b := UI.button("%s  %s" % [df.name, "●".repeat(st) + "○".repeat(3 - st)], func():
			guard_diff = dd
			Sound.play("click")
			_guardiao_info(ui, info, i), true,
			"%s: monstros com %d%% de vida, %d vidas na Brasa.\nRecompensa: %d brasas%s." % [df.name, int(float(df.hp) * 100.0), int(df.lives), pay, "" if st == 0 else " (já vencido: rende um terço)"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.modulate = Color(1.3, 1.15, 0.75) if guard_diff == d else Color(0.82, 0.8, 0.86)
		info.add_child(UI.row([b, UI.row([UI.icon("icon_crystal_shard", 10), UI.label(str(pay), UITheme.GOLD)], 1)], 3))
	var inf := UI.button("Infinito · recorde %d" % int(p.best.get(m.id, 0)) if endless else "Infinito · vença esta região", func():
		guard_diff = -1
		Sound.play("click")
		_guardiao_info(ui, info, i), endless, "Ondas sem fim, cada vez mais fortes. Um chefe a cada 10 ondas. Cada 5 ondas rendem brasas.")
	inf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inf.modulate = Color(1.3, 1.15, 0.75) if guard_diff == -1 else Color(0.82, 0.8, 0.86)
	info.add_child(inf)
	info.add_child(GuardiaoArsenal.summary(ui)) # baralho e poderes levados, com atalho para o Arsenal
	var go := UI.button("Iniciar expedição", func():
		if guard_diff == -1:
			ui.main.start_guardiao(m.id, 1, true)
		else:
			ui.main.start_guardiao(m.id, guard_diff, false), true, "Começa a partida nesta região")
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(go)

## Teia de talentos (estilo árvore passiva): a teia à esquerda, o nó escolhido e o progresso por ramo à direita.
func _guardiao_talents(ui: UIManager, box: VBoxContainer) -> void:
	var web := GuardiaoWeb.new()
	var info := UI.column([], 3)
	info.custom_minimum_size = Vector2(150, 0)
	web.picked.connect(func(id): _talent_info(ui, info, id))
	_talent_info(ui, info, GuardiaoWeb.selected)
	var prog := UI.column([], 2)
	prog.add_child(UI.label("PROGRESSO POR RAMO", UITheme.DIM))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 2)
	for i in GuardiaoData.ARMS.size():
		var all := GuardiaoData.web().keys().filter(func(id): return id.begins_with("a%d_" % i))
		var got := all.filter(func(id): return GuardiaoData.owned(id)).size()
		var cell := UI.row([UI.label(["ATQ", "DEF", "ECO", "CTR"][i], GuardiaoWeb.ARM_COLORS[i]), UI.label("%d/%d" % [got, all.size()], UITheme.PARCH)], 14)
		grid.add_child(UI.card(cell))
	prog.add_child(grid)
	box.add_child(UI.row([UI.card(web), UI.column([UI.card(info), UI.card(prog)], 4)], 5))
	var used := GuardiaoData.spent()
	var reset := UI.button("Redistribuir (+%d brasas)" % used, func():
		GuardiaoData.reset_talents()
		GuardiaoWeb.selected = "centro"
		Sound.play("coin")
		ui.open("guardiao"), used > 0, "Desfaz todos os talentos e devolve as brasas, para tentar outra montagem.")
	var hint := UI.para("Comece pelo centro. Nós pequenos: 2 brasas · ligações: 4 · notáveis: 5 · pedras-chave: 10 (fortes, mas cobram um preço).", 380, UITheme.DIM)
	box.add_child(UI.row([hint, reset], 8))

## Quadro do nó escolhido: ramo, nome, tipo e estado, o que faz, custo, requisito e o botão de aprender.
func _talent_info(ui: UIManager, info: VBoxContainer, id: String) -> void:
	for c in info.get_children():
		c.queue_free()
	var n: Dictionary = GuardiaoData.web()[id]
	var arm := GuardiaoWeb.arm(id)
	var branch: String = "CENTRO" if id == "centro" else ("ANEL" if arm < 0 else GuardiaoWeb.TAGS[arm][0])
	var tag := UI.label(branch, GuardiaoWeb.tint(id))
	info.add_child(tag)
	info.add_child(UI.para(String(n.name).to_upper(), 146, UITheme.GOLD))
	var got := GuardiaoData.owned(id)
	var can := GuardiaoData.reachable(id)
	var kind: String = {"small": "Pequeno", "ring": "Ligação", "notable": "Notável", "key": "Pedra-chave"}[n.kind]
	info.add_child(UI.label("%s · %s" % [kind, "Desbloqueado" if got else ("Disponível" if can else "Bloqueado")], UITheme.DIM))
	info.add_child(UI.para(n.text, 146, UITheme.PARCH))
	var cost := int(n.cost)
	var facts := UI.column([], 1)
	facts.add_child(UI.row([UI.label("Custo", UITheme.DIM), UI.label("%d brasas" % cost, UITheme.GOLD)], 30))
	facts.add_child(UI.row([UI.label("Requisito", UITheme.DIM), UI.label("Caminho conectado" if (got or can) else "Ligue a um nó aprendido", UITheme.PARCH if (got or can) else UITheme.BAD)], 6))
	info.add_child(UI.card(facts))
	if got:
		info.add_child(UI.button("Já desbloqueado", func(): pass, false))
	else:
		var b := UI.button("Aprender · %d brasas" % cost, func():
			if GuardiaoData.buy_talent(id):
				Sound.play("upgrade")
			ui.open("guardiao"), can and int(GuardiaoData.progress.brasas) >= cost)
		info.add_child(b)

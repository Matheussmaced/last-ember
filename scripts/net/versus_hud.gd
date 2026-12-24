## Interface do 1v1: rodada, papel, relógio, placar e efeitos; botão "Pronto"; cartas e cristais;
## para quem ataca, a loja de monstros com a ficha de cada um; resultado de cada rodada e o final.
class_name VersusHud
extends Control

var top: Label
var score: Label
var hint: Label
var fx_label: Label
var banner: PanelContainer
var banner_text: Label
var shop_box: VBoxContainer
var shop_panel: PanelContainer
var gold_label: Label
var sheet_box: VBoxContainer
var sheet_panel: PanelContainer
var sheet_key := ""
var portrait: Control
var points_bar: ProgressBar
var field_label: Label
var final_box: PanelContainer
var ready_button: Button
var cards_row: Control
var crystal_label: Label
var shop_key := ""
var cards_key := ""
var sel_panel: PanelContainer
var sel_key := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	# barra do topo
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UITheme.box("card", 4, Vector2(10, 3)))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := HBoxContainer.new()
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	strip.offset_top = 52 if Versus.defending() else 4 # quem defende tem a barra de recursos no topo
	if Versus.watching():
		strip.offset_left = 182 # espaço para a loja à esquerda
	strip.add_child(bar)
	var col := UI.column([], 1)
	bar.add_child(col)
	top = _center_label(UITheme.GOLD)
	score = _center_label(UITheme.PARCH)
	hint = _center_label(UITheme.DIM)
	fx_label = _center_label(Color("c9a0ff"))
	for l in [top, score, hint, fx_label]:
		col.add_child(l)

	# painéis de quem ataca
	if Versus.watching():
		strip.offset_right = -166
		_build_commander()
		_build_shop()
		_build_sheet()

	# rodapé: pronto + cartas
	var foot := VBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -150
	foot.offset_bottom = -6
	var r1 := HBoxContainer.new()
	r1.alignment = BoxContainer.ALIGNMENT_CENTER
	r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ready_button = UI.button("Pronto para a noite", func(): Versus.press_ready())
	ready_button.custom_minimum_size = Vector2(150, 22)
	r1.add_child(ready_button)
	foot.add_child(r1)
	var r2 := HBoxContainer.new()
	r2.alignment = BoxContainer.ALIGNMENT_CENTER
	r2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r2.add_theme_constant_override("separation", 4)
	crystal_label = UI.label("", Color("8fd8ff"))
	var cbox := PanelContainer.new()
	cbox.add_theme_stylebox_override("panel", UITheme.box("card", 4, Vector2(6, 4)))
	var gem := UI.picture(Db.tex("icon_crystal_shard"), 16)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cbox.add_child(UI.row([gem, crystal_label], 3))
	cbox.tooltip_text = "Cristais pagam as cartas. Você ganha 2 por rodada (máximo 6)."
	cbox.size_flags_vertical = Control.SIZE_SHRINK_END
	if Versus.defending():
		sel_panel = PanelContainer.new()
		sel_panel.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(7, 6)))
		sel_panel.size_flags_vertical = Control.SIZE_SHRINK_END
		sel_panel.visible = false
		r2.add_child(sel_panel)
	r2.add_child(cbox)
	cards_row = Control.new()
	cards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r2.add_child(cards_row)
	if Versus.defending():
		var info := UI.button("Fichas", func(): Versus.main.ui.toggle("versus_info"), true, "Números de todos os monstros e torres")
		info.custom_minimum_size = Vector2(52, 24)
		info.size_flags_vertical = Control.SIZE_SHRINK_END
		r2.add_child(info)
	foot.add_child(r2)

	banner = PanelContainer.new()
	banner.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(14, 10)))
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_text = UI.label("", UITheme.PARCH, true)
	banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(banner_text)
	banner.visible = false
	add_child(_centered(banner))

func _center_label(c: Color) -> Label:
	var l := UI.label("", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _process(_delta: float) -> void:
	var V := Versus
	var r: int = V.half * V.rounds_per_half + mini(V.round_i, V.rounds_per_half)
	var who := "VOCÊ DEFENDE" if V.role == "defend" else "VOCÊ ATACA"
	var when := "Noite" if V.phase == "night" else "Dia"
	top.text = "Rodada %d/%d  ·  %s  ·  %s %d s" % [r, V.total_rounds(), who, when, ceili(V.clock)]
	var me: int = V.scores[V.my_index()]
	var them: int = V.scores[1 - V.my_index()]
	score.text = "Você %d  x  %d %s   ·   %s" % [me, them, ("Robô " + V.BOT_NAMES[V.bot_level]) if V.vs_bot else "Rival", MapGenerator.START_BIOMES[MapGenerator.biome_of(Game.seed_value)].name]
	if V.role == "defend":
		hint.text = ("Hoje: %d torre(s), %d muro(s)/portão(ões), %d melhoria(s) (até nível %d)" % [V.quota_left("tower"), V.quota_left("wall"), V.quota_left("upgrade"), mini(V.round_i, 5)]) if V.phase == "day" else "Aguente até o último monstro cair! Use suas cartas."
	else:
		hint.text = "Monte a horda entre os anéis. A vila fica na névoa." if V.phase == "day" else "Ataque! Use suas cartas."
	fx_label.text = V.effects_text()
	fx_label.visible = fx_label.text != ""
	# pronto
	ready_button.visible = V.phase == "day" and not V.finished
	ready_button.disabled = V.ready_me
	ready_button.text = ("Esperando o rival..." if not V.ready_rival else "Anoitecendo...") if V.ready_me else ("Pronto para a noite" + (" (o rival já está)" if V.ready_rival else ""))
	if sel_panel:
		_selection_tick()
	# cartas
	crystal_label.text = "%d/%d" % [V.crystals, V.CRYSTAL_MAX]
	var ck := "%s|%d|%s" % [str(V.hand), V.crystals, V.phase]
	if ck != cards_key:
		cards_key = ck
		_fill_cards()
	# loja
	if shop_box:
		_attack_tick()
		var key := "%d|%d|%d|%s|%s|%d" % [V.gold, V.round_i, V.pack, V.pick, V.phase, V.orders.size()]
		if key != shop_key:
			shop_key = key
			_fill_shop()
	banner.visible = V.phase == "result" and not V.last_result.is_empty()
	if banner.visible:
		var L: Dictionary = V.last_result
		var head := "Rodada %d: %s" % [L.round, "a vila resistiu!" if L.won else "o Centro caiu!"]
		var mine: int = L.dp if L.i_defended else L.ap
		banner_text.text = "%s\nVocê ganhou %d pontos (%s)\nMonstros mortos: %d · Construções destruídas: %d" % [head, mine, "defesa" if L.i_defended else "ataque", L.kills, L.lost]
		if V.round_i > V.rounds_per_half and V.half == 0:
			banner_text.text += "\nTrocando de lado..."
	if V.finished and final_box == null:
		_show_final()

func _fill_cards() -> void:
	for c in cards_row.get_children():
		c.queue_free()
	var V := Versus
	var n := V.hand.size()
	cards_row.custom_minimum_size = Vector2(maxi(1, n) * (VersusCard.W - 12) + 12, VersusCard.H + 10)
	for i in n:
		var id: String = V.hand[i]
		var c: Dictionary = V.CARDS[id]
		var why := V.card_error(i)
		var card := VersusCard.new()
		card.setup(id, c, why == "", "%s (%d cristal(is))\n%s%s" % [c.name, c.cost, c.text, "\n" + why if why != "" else ""])
		var k := i - (n - 1) / 2.0
		card.rotation = k * 0.08
		card.base_y = 6.0 + absf(k) * absf(k) * 2.5
		card.position = Vector2(i * (VersusCard.W - 12), card.base_y)
		card.played.connect(func(): V.play_card(i))
		cards_row.add_child(card)
	if V.hand.is_empty():
		cards_row.add_child(UI.label("Sem cartas: novas chegam a cada rodada", UITheme.DIM))

func _centered(c: Control) -> CenterContainer:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(c)
	return holder

func _fill_shop() -> void:
	sheet_key = ""
	for c in shop_box.get_children():
		c.queue_free()
	var V := Versus
	var day: bool = V.phase == "day"
	var names := ["", "Fracos", "Médios", "Fortes", "Chefe"]
	for t in V.TIERS:
		var tier: Dictionary = V.TIERS[t]
		var open: bool = V.round_i >= tier.from
		var head := "%s · %d pt · máx %d" % [names[t], tier.cost, V.tier_max(t)] if open else "%s · rodada %d" % [names[t], tier.from]
		shop_box.add_child(UI.label(head, UITheme.GOLD if open else UITheme.DIM))
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 2)
		grid.add_theme_constant_override("v_separation", 2)
		for id in tier.ids:
			if not Db.enemies.has(id):
				continue
			grid.add_child(_monster_button(id, t, open, day))
		shop_box.add_child(grid)

func _monster_button(id: String, t: int, open: bool, day: bool) -> Control:
	var V := Versus
	var d: EnemyData = Db.enemies[id]
	var why: String = V.buy_error(id) if open else "Libera na rodada %d" % V.TIERS[t].from
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(32, 38) if open else Vector2(32, 26)
	var on: bool = V.pick == id
	b.add_theme_stylebox_override("normal", UITheme.box("card_on" if on else "card", 4))
	b.add_theme_stylebox_override("hover", UITheme.box("card_on", 4))
	b.add_theme_stylebox_override("pressed", UITheme.box("card_on", 4))
	b.add_theme_stylebox_override("disabled", UITheme.box("card_on" if on else "card", 4))
	b.tooltip_text = "%s\n%s" % [d.display_name, why] if why != "" else d.display_name
	b.disabled = not (open and day and why == "")
	b.pressed.connect(func(): V.pick = id; shop_key = ""; Sound.play("click"))
	b.mouse_entered.connect(func(): sheet_key = ""; _preview(id))
	b.mouse_exited.connect(func(): sheet_key = "")
	var pic := UI.picture(V.monster_icon(id), 24 if open else 20)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate = Color.WHITE if open and why == "" else Color(0.45, 0.45, 0.5)
	var col := UI.column([pic], 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	if open:
		var n := UI.label("%d/%d" % [V.count_of(id), V.tier_max(t)], UITheme.GOLD if on else UITheme.PARCH)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(n)
	b.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return b

## Passar o mouse num monstro mostra a ficha dele.
func _preview(id: String) -> void:
	sheet_key = id
	for c in sheet_box.get_children():
		c.queue_free()
	sheet_box.add_child(monster_detail(id, 148))
	sheet_panel.reset_size.call_deferred()

func _show_final() -> void:
	banner.visible = false
	var V := Versus
	var me: int = V.scores[V.my_index()]
	var them: int = V.scores[1 - V.my_index()]
	final_box = PanelContainer.new()
	final_box.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(16, 12)))
	var col := UI.column([], 4)
	final_box.add_child(col)
	var t := UI.label("VITÓRIA!" if me > them else ("EMPATE" if me == them else "DERROTA"), UITheme.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	col.add_child(UI.label("Placar final: você %d x %d rival" % [me, them]))
	var def_me := 0
	var atk_me := 0
	for h in V.history:
		if h.i_defended:
			def_me += h.dp
		else:
			atk_me += h.ap
	col.add_child(UI.label("Seus pontos de defesa: %d · de ataque: %d" % [def_me, atk_me], UITheme.DIM))
	col.add_child(UI.button("Voltar ao menu", func(): Versus.leave()))
	add_child(_centered(final_box))
	Sound.play("victory" if me >= them else "defeat")

# ---------------------------------------------------------------- quem ataca
## Retrato do comandante (o monstro escolhido), barra de pontos da horda e contagem no campo.
func _build_commander() -> void:
	var name_label := UI.label("Senhor da Horda")
	name_label.add_theme_color_override("font_shadow_color", UITheme.INK)
	name_label.add_theme_stylebox_override("normal", UITheme.box("card", 4, Vector2(5, 1)))
	name_label.position = Vector2(52, 3)
	points_bar = UI.bar(100, "gold")
	points_bar.position = Vector2(48, 21)
	points_bar.size = Vector2(100, 9)
	gold_label = UI.label("", UITheme.GOLD)
	gold_label.add_theme_color_override("font_shadow_color", UITheme.INK)
	gold_label.position = Vector2(58, 31)
	field_label = UI.label("", UITheme.PARCH)
	field_label.add_theme_color_override("font_shadow_color", UITheme.INK)
	field_label.position = Vector2(58, 43)
	for c in [points_bar, name_label, gold_label, field_label]:
		add_child(c)
	var ring := TextureButton.new()
	ring.texture_normal = Db.tex("ui/portrait")
	ring.position = Vector2(4, 4)
	ring.tooltip_text = "Bestiário"
	ring.pressed.connect(func(): Versus.main.ui.toggle("versus_info"))
	add_child(ring)
	portrait = Control.new()
	portrait.position = Vector2(6, 6)
	portrait.size = Vector2(40, 40)
	portrait.clip_contents = true
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_child(portrait)

## Loja: os monstros com figura, separados por força.
func _build_shop() -> void:
	shop_panel = PanelContainer.new()
	shop_panel.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(7, 6)))
	add_child(shop_panel)
	shop_panel.position = Vector2(4, 62)
	var sc := UI.column([], 3)
	shop_panel.add_child(sc)
	var packs := UI.row([], 2)
	for n in [1, 5]:
		packs.add_child(UI.button("x%d" % n, func(): Versus.pack = n; shop_key = ""))
	packs.add_child(UI.button("Bestiário", func(): Versus.main.ui.toggle("versus_info"), true, "Todos os monstros e torres, com números"))
	sc.add_child(packs)
	shop_box = UI.column([], 2)
	sc.add_child(shop_box)
	var help := UI.button(" ? ", func(): pass)
	help.tooltip_text = "Clique no chão entre os dois anéis para pôr o monstro escolhido.\nBotão direito tira (devolve os pontos).\nShift+clique junta 2 monstros iguais num mais forte.\nWASD ou setas movem a câmera; roda do mouse aproxima."
	packs.add_child(help)

## Ficha à direita: o monstro escolhido com figura, barras e dica.
func _build_sheet() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(8, 7)))
	add_child(p)
	sheet_panel = p
	p.resized.connect(_place_sheet)
	get_viewport().size_changed.connect(_place_sheet)
	sheet_box = UI.column([], 3)
	p.add_child(sheet_box)

func _attack_tick() -> void:
	var V := Versus
	sheet_panel.reset_size()
	var total: int = V.points(V.round_i)
	points_bar.max_value = maxi(1, total)
	points_bar.value = V.gold
	gold_label.text = "%d/%d pontos" % [V.gold, total]
	if V.phase == "night":
		field_label.text = "Vivos: %d" % V.main.world.enemies.active.filter(func(e): return e.alive and e.visible).size()
	else:
		field_label.text = "No campo: %d" % V.orders.size()
	var pk: String = V.pick if V.pick != "" else "goblin"
	if sheet_key == "":
		sheet_key = "*"
		_preview(pk)
	if pk != portrait.get_meta("id", ""):
		portrait.set_meta("id", pk)
		for c in portrait.get_children():
			c.queue_free()
		var pic := UI.picture(Versus.monster_icon(pk), 40)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.add_child(pic)

static func _stat(name: String, text: String, frac: float, color: String) -> Control:
	var l := UI.label(name, UITheme.DIM)
	l.custom_minimum_size.x = 46
	var b := UI.bar(48, color)
	b.max_value = 1.0
	b.step = 0.0
	b.value = clampf(frac, 0.04, 1.0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var v := UI.label(text, UITheme.PARCH)
	return UI.row([l, b, v], 5)

## Ficha visual de um monstro (usada à direita e no bestiário).
static func monster_detail(id: String, width := 224) -> VBoxContainer:
	var V := Versus
	var d: EnemyData = Db.enemies[id]
	var p := V.night_plan([])
	var t := V.tier_of(id)
	var m := V.stat_max()
	var names := ["", "Fraco", "Médio", "Forte", "Chefe"]
	var col := UI.column([], 3)
	var pic := UI.picture(V.monster_icon(id), 32)
	var title := UI.label(d.display_name, UITheme.GOLD)
	var sub := UI.label("%s · %d pt · máx %d" % [names[t] if t > 0 else "", V.cost_of(id), V.tier_max(t) if t > 0 else 0], UITheme.DIM)
	var lock := "" if t > 0 and V.round_i >= V.TIERS[t].from else "Libera na rodada %d" % (V.TIERS[t].from if t > 0 else 0)
	var head := UI.column([title, sub], 0)
	if lock != "":
		head.add_child(UI.label(lock, Color("ff8a70")))
	col.add_child(UI.row([UI.card(pic), head], 6))
	var hp: float = d.hp * p.hp_mult
	var dmg: float = d.damage * p.dmg_mult
	col.add_child(_stat("Vida", str(int(hp)), d.hp / m.hp, "red"))
	col.add_child(_stat("Dano", "%d / %.1fs" % [int(dmg), d.attack_interval], (d.damage / d.attack_interval) / m.dps, "gold"))
	col.add_child(_stat("Veloc.", "%.1f" % d.speed, d.speed / m.speed, "green"))
	var ranged := d.projectile != ""
	col.add_child(_stat("Alcance", ("%.1f" % d.attack_range) if ranged else "perto", d.attack_range / m.range, "blue"))
	var traits := V.monster_traits(d)
	if not traits.is_empty():
		col.add_child(UI.para(" · ".join(traits), width, Color("c9a0ff")))
	col.add_child(UI.para(V.TIPS.get(id, ""), width, UITheme.PARCH))
	if width > 200:
		col.add_child(UI.para("Fundido: nível 2 = vida x2,3 e dano x1,6 · nível 3 = vida x5 e dano x2,4", width, UITheme.DIM))
	return col

func _place_sheet() -> void:
	sheet_panel.position = Vector2(size.x - sheet_panel.size.x - 4, 4)

# ---------------------------------------------------------------- obra escolhida (quem defende)
## No 1v1 a obra escolhida aparece num cartão ao lado das cartas, em vez da barra larga do rodapé.
func _selection_tick() -> void:
	var w: World = Versus.main.world
	if w == null:
		return
	var b: Building = w.selected if is_instance_valid(w.selected) else null
	sel_panel.visible = b != null and w.build_id == ""
	if not sel_panel.visible:
		sel_key = ""
		return
	var key := "%d|%d|%d|%s|%d|%d|%s" % [b.get_instance_id(), b.level, int(b.hp), b.ruined, int(b.upgrade_left), Versus.quota_left("upgrade") * 100 + Versus.quota_left("tower") * 10 + Versus.quota_left("wall"), w.is_night]
	if key == sel_key:
		return
	sel_key = key
	for c in sel_panel.get_children():
		c.queue_free()
	var d := b.data
	var col := UI.column([], 3)
	sel_panel.add_child(col)
	var close := UI.round_button("ui/i_cross", "Fechar (Esc)", func(): w.select_building(null))
	var head := UI.column([UI.label(d.display_name, UITheme.GOLD), UI.label("Nível %d" % b.level, UITheme.DIM)], 0)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UI.row([UI.card(UI.picture(Db.tex("scenery/" + b.sprite_id()), 30, 30)), head, close], 4))
	var hp := UI.bar(150, "red" if b.ruined else "green")
	hp.max_value = b.max_hp()
	hp.value = 0.0 if b.ruined else b.hp
	col.add_child(hp)
	col.add_child(UI.label("Ruína" if b.ruined else "Vida %d/%d" % [int(b.hp), int(b.max_hp())], Color("ff8a70") if b.ruined else UITheme.PARCH))
	if d.is_tower() and not b.ruined:
		var s: Dictionary = w.combat.tower_stats(b)
		col.add_child(UI.label("Dano %d · %.1f s · alcance %.1f" % [int(s.damage), s.interval, s.range], UITheme.PARCH))
	if b.ruined:
		var why := Versus.repair_lock(b)
		col.add_child(UI.button("Reerguer (1 crédito)", func(): _act(w.buildings.try_repair(b)), why == "", why if why != "" else "Volta inteira. Gasta 1 crédito de %s do dia." % ("torre" if d.is_tower() else "muro"), "ui/i_repair"))
	elif b.upgrade_left > 0.0:
		var ub := UI.bar(150, "gold")
		ub.max_value = b.upgrade_total
		ub.value = b.upgrade_total - b.upgrade_left
		col.add_child(UI.label("Melhorando para nível %d · %d s" % [b.level + 1, int(b.upgrade_left) + 1], UITheme.GOLD))
		col.add_child(ub)
	elif b.level < d.max_level and d.id != "town_hall":
		var err := w.buildings.upgrade_error(b)
		var tip := err if err != "" else "Leva %d s e gasta 1 melhoria do dia.\n%s" % [int(15.0 + 7.0 * b.level), Versus.tower_sheet(d, b.level + 1) if d.is_tower() else ""]
		col.add_child(UI.button("Melhorar", func(): _act(w.buildings.try_upgrade(b)), err == "", tip, "ui/i_up"))

func _act(err: String) -> void:
	if err != "":
		Versus.main.ui.toast(err)
		Sound.play("click")
	sel_key = ""

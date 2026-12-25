## HUD do Guardião da Brasa: vidas, ouro e onda no topo; torres embaixo; ficha da torre escolhida;
## chamada da próxima onda com a lista do que vem; história no começo e resultado no fim.
class_name GuardiaoHud
extends Control

var guard: Guardiao
var main: Node
var lives_bar: ProgressBar
var lives_text: Label
var gold_text: Label
var wave_text: Label
var speed_btn: Button
var auto_btn: Button
var pause_btn: Button
var tower_btns := {}
var call_btn: Button
var preview: HBoxContainer
var sel_panel: PanelContainer
var sel_box: VBoxContainer
var overlay: Control
var paused_tag: Label
var shown_sel := Vector2i(-2, -2)
var shown_level := -1
var shown_afford := false
var shown_tw := ""
var shown_preview := ""
var cards_row: Control
var cards_wrap: Control
var cards_box: VBoxContainer
var crystal_text: Label
var effects_text: Label
var shown_cards := ""
var meter_box: VBoxContainer
var meter_list: VBoxContainer
static var meter_open := true
var shown_meter := ""

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_fill()
	get_viewport().size_changed.connect(_fill)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top()
	_bottom()
	_selection()
	_cards()
	_meter()
	var powers := GuardiaoPowerBar.new() # poderes à esquerda e aviso de mira (guardiao_powers_ui.gd)
	powers.guard = guard
	add_child(powers)
	paused_tag = UI.label("Pausado (Esc)", UITheme.GOLD, true)
	_pin(paused_tag, 0.5, 0.0, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END)
	paused_tag.offset_top = 46
	paused_tag.offset_bottom = 46
	paused_tag.visible = false
	add_child(paused_tag)
	guard.changed.connect(refresh)
	guard.ended.connect(_end)
	refresh()
	if not guard.endless:
		_story()

## Ocupa a tela toda mesmo quando o pai não é um Control (senão os cantos de baixo caem no topo).
func _fill() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not (get_parent() is Control):
		size = get_viewport_rect().size

## Prende num canto da tela e cresce para dentro (o tamanho vem do conteúdo, que ainda não foi medido).
func _pin(c: Control, ax: float, ay: float, gx: int, gy: int) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	var mx := 6.0 if ax == 0.0 else (-6.0 if ax == 1.0 else 0.0)
	var my := 6.0 if ay == 0.0 else -6.0
	c.offset_left = mx
	c.offset_right = mx
	c.offset_top = my
	c.offset_bottom = my
	c.grow_horizontal = gx
	c.grow_vertical = gy

func _pill(child: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box("pill", 10, Vector2(12, 4)))
	p.add_child(child)
	return p

func _top() -> void:
	lives_text = UI.label("")
	lives_bar = UI.bar(70, "red")
	gold_text = UI.label("", UITheme.GOLD)
	wave_text = UI.label("")
	var crystal := UI.picture(Db.tex("scenery/crystal"), 16)
	crystal.tooltip_text = "Vidas da Brasa. Cada monstro que chega apaga uma; o chefe apaga cinco."
	var left := UI.row([crystal, UI.column([lives_text, lives_bar], 1), UI.icon("icon_gold", 14), gold_text, UI.icon("ui/i_skull", 14), wave_text], 6)
	var top := _pill(left)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	add_child(top)
	speed_btn = UI.button("x1", func():
		guard.speed = 2.0 if guard.speed == 1.0 else 1.0
		refresh(), true, "Velocidade do jogo")
	pause_btn = UI.button("", func():
		guard.paused = not guard.paused
		refresh(), true, "Pausar (Esc)", "ui/i_pause")
	var quit := UI.button("Sair", _quit, true, "Voltar aos mapas")
	auto_btn = UI.button("Auto", func():
		Guardiao.auto = not Guardiao.auto
		Sound.play("click")
		refresh(), true, "Automático: quando a onda acaba, a próxima começa sozinha em 3 s.")
	var right := UI.row([auto_btn, speed_btn, pause_btn, quit], 4)
	_pin(right, 1.0, 0.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END)
	add_child(right)

func _bottom() -> void:
	var ids: Array = GuardiaoData.TOWER_ORDER + ["market"]
	var compact := ids.size() > 8 # muitas torres: botões mais estreitos para caber entre os painéis
	var bar := UI.row([], 2 if compact else 3)
	for i in ids.size():
		var id: String = ids[i]
		var t: Dictionary = GuardiaoData.MARKET if id == "market" else GuardiaoData.TOWERS[id]
		var pic := UI.picture(Db.tex("scenery/market_0" if id == "market" else "scenery/%s_lv1" % id), 24 if compact else 30, 30 if compact else 34)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cost := UI.row([UI.label(str(int(t.cost)), UITheme.GOLD)] if compact else [UI.icon("icon_gold", 10), UI.label(str(int(t.cost)), UITheme.GOLD)], 1)
		cost.alignment = BoxContainer.ALIGNMENT_CENTER
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col := UI.column([pic, cost], 0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(28, 50) if compact else Vector2(40, 52)
		b.tooltip_text = _market_tip(i) if id == "market" else _tower_tip(id, i)
		b.add_child(col)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.pressed.connect(func():
			guard.build_id = "" if guard.build_id == id else id
			guard.selected = Vector2i(-1, -1)
			Sound.play("click")
			refresh())
		tower_btns[id] = b
		bar.add_child(b)
	var holder := _pill(bar)
	_pin(holder, 0.5, 1.0, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)
	add_child(holder)
	call_btn = UI.button("Chamar onda", func(): guard.call_wave(), true, "Começa a próxima onda (Espaço). Chamar com monstros ainda no mapa dá ouro extra.", "ui/i_bell")
	call_btn.custom_minimum_size = Vector2(110, 24)
	preview = UI.row([], 2)
	var right := UI.column([UI.label("Próxima onda", UITheme.DIM), preview, call_btn], 2)
	right.alignment = BoxContainer.ALIGNMENT_END
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(8, 6)))
	p.add_child(right)
	_pin(p, 1.0, 1.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN)
	add_child(p)

func _tower_tip(id: String, i: int) -> String:
	var t: Dictionary = GuardiaoData.TOWERS[id]
	var s := GuardiaoData.tower_stats(id, 1)
	var txt := "%s (%d)\n%s\nDano %d · %.1f disparos/s · alcance %.1f" % [t.name, (i + 1) % 10, t.text, roundi(s.damage), 1.0 / s.interval, s.range]
	if id == "banner_tower":
		txt = "%s (%d)\n%s\nAlcance da aura %.1f" % [t.name, (i + 1) % 10, t.text, s.range]
	var perks: Array = t.perks
	for k in range(1, perks.size() - 1):
		txt += "\nNível %d: %s" % [k + 1, perks[k]]
	return txt + GuardiaoTowersUI.shop_tip(id) # caminhos do nível 4 e sinergias

func _selection() -> void:
	sel_box = UI.column([], 3)
	sel_panel = PanelContainer.new()
	sel_panel.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(8, 6)))
	sel_panel.add_child(sel_box)
	_pin(sel_panel, 0.0, 1.0, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	sel_panel.visible = false
	add_child(sel_panel)

func _market_tip(i: int) -> String:
	var m := GuardiaoData.MARKET
	return "%s (%s) · %d de ouro\n%s\nRende %d / %d / %d por onda nos níveis 1, 2 e 3. Até %d no mapa." % [m.name, "M" if i >= 9 else str(i + 1), m.cost, m.text, GuardiaoData.market_income(1), GuardiaoData.market_income(2), GuardiaoData.market_income(3), m.max]

func _fill_market(t: Dictionary) -> void:
	var pic := UI.picture(Db.tex("scenery/market_%d" % (t.level - 1)), 30, 34)
	var top := GuardiaoData.max_level("market")
	sel_box.add_child(UI.row([pic, UI.column([UI.label("Mercado", UITheme.GOLD), UI.label("Nível %d/%d" % [t.level, top], UITheme.DIM)], 0)], 5))
	sel_box.add_child(UI.label("Rende %d de ouro por onda" % GuardiaoData.market_income(t.level)))
	sel_box.add_child(UI.label("Mercados no mapa: %d/%d" % [guard.markets(), int(GuardiaoData.MARKET.max)], UITheme.DIM))
	var buttons := UI.row([], 4)
	if t.level < top:
		var cost := GuardiaoData.upgrade_cost("market", t.level)
		sel_box.add_child(UI.label("Próximo: %d por onda" % GuardiaoData.market_income(t.level + 1), UITheme.PARCH))
		buttons.add_child(UI.button("Melhorar %d" % cost, func(): guard.upgrade(guard.selected), guard.gold >= cost, "Melhorar (U)", "ui/i_up"))
	var back := int(round(t.spent * GuardiaoData.SELL))
	buttons.add_child(UI.button("Vender +%d" % back, func(): guard.sell(guard.selected), true, "Vender (Delete): devolve 70% do que gastou"))
	sel_box.add_child(buttons)

func _fill_selection() -> void:
	for c in sel_box.get_children():
		c.queue_free()
	var t: Dictionary = guard.towers[guard.selected]
	if t.id == "market":
		_fill_market(t)
		return
	var def: Dictionary = GuardiaoData.TOWERS[t.id]
	var s := GuardiaoTowers.stats(guard, guard.selected, t) # com caminho, sinergias e Estandarte
	var pic := UI.picture(Db.tex("scenery/%s_lv%d" % [t.id, GuardiaoData.SPRITE_LV[t.level - 1]]), 30, 34)
	var head := UI.column([UI.label(def.name, UITheme.GOLD), UI.label("Nível %d/%d" % [t.level, GuardiaoData.LEVELS], UITheme.DIM)], 0)
	sel_box.add_child(UI.row([pic, head], 5))
	var hit := "mágico" if s.type == "magic" else ("fura armadura" if s.pierce else "físico")
	if t.id != "banner_tower":
		sel_box.add_child(UI.label("Dano %d (%s)%s" % [roundi(s.damage), hit, " x%d" % s.shots if s.shots > 1 else ""]))
		sel_box.add_child(UI.label("%.1f disparos/s · alcance %.1f" % [1.0 / s.interval, s.range], UITheme.DIM))
	var perks: Array = def.perks
	for k in range(1, mini(t.level, GuardiaoData.LEVELS - 1)):
		sel_box.add_child(UI.label("• " + perks[k], UITheme.GOOD))
	GuardiaoTowersUI.fill(self, sel_box, t) # caminho, sinergias, aura e prioridade de alvo
	var buttons := UI.row([], 4)
	if t.level < GuardiaoData.LEVELS and not GuardiaoTowersUI.branch_buttons(self, sel_box, buttons, t):
		var cost := GuardiaoData.upgrade_cost(t.id, t.level)
		sel_box.add_child(UI.label("Próximo: " + perks[t.level], UITheme.PARCH))
		var up := UI.button("Melhorar %d" % cost, func(): guard.upgrade(guard.selected), guard.gold >= cost, "Melhorar (U)", "ui/i_up")
		buttons.add_child(up)
	var back := int(round(t.spent * GuardiaoData.SELL))
	buttons.add_child(UI.button("Vender +%d" % back, func(): guard.sell(guard.selected), true, "Vender (Delete): devolve 70% do que gastou"))
	sel_box.add_child(buttons)

func refresh() -> void:
	if guard == null:
		return
	lives_text.text = "%d/%d" % [guard.lives, guard.lives_max]
	lives_bar.max_value = guard.lives_max
	lives_bar.value = guard.lives
	gold_text.text = str(guard.gold)
	if guard.endless:
		wave_text.text = "Onda %d · recorde %d" % [guard.wave, int(GuardiaoData.progress.best.get(guard.map_id, 0))]
	else:
		wave_text.text = "Onda %d/%d" % [guard.wave, GuardiaoData.WAVES]
	speed_btn.text = "x%d" % int(guard.speed)
	crystal_text.text = "%d/%d" % [guard.crystals, GuardiaoData.CRYSTAL_MAX]
	var act: Array = []
	for k in guard.effects:
		act.append("%s %ds" % [GuardiaoCards.card(k).name, ceili(guard.effects[k])])
	act.append_array(guard.magic.active_texts()) # efeitos das cartas novas
	effects_text.text = " · ".join(act)
	var ck := "%s|%d|%s|%d|%d" % [str(guard.hand), guard.crystals, guard.magic.last, guard.towers.size(), guard.lives]
	if ck != shown_cards:
		shown_cards = ck
		_fill_cards()
	if Engine.get_process_frames() % 30 < 10:
		_fill_meter()
	auto_btn.text = "Auto: sim" if Guardiao.auto else "Auto: não"
	auto_btn.modulate = Color(1.25, 1.15, 0.8) if Guardiao.auto else Color.WHITE
	paused_tag.visible = guard.paused
	for id in tower_btns:
		var b: Button = tower_btns[id]
		var ok: bool = guard.gold >= GuardiaoData.build_cost(id) and (id != "market" or guard.markets() < int(GuardiaoData.MARKET.max))
		b.modulate = Color(1.25, 1.15, 0.8) if guard.build_id == id else (Color.WHITE if ok else Color(0.6, 0.55, 0.6))
	call_btn.disabled = not guard.can_call()
	if Guardiao.auto and guard.wave > 0 and guard.can_call() and guard.foes.is_empty():
		call_btn.text = "Próxima em %ds" % ceili(guard.auto_t)
	else:
		call_btn.text = "Chamar onda" if guard.foes.is_empty() else "Chamar cedo"
	var plan := guard.next_preview()
	var redo := str(plan) != shown_preview
	if redo:
		shown_preview = str(plan)
		for c in preview.get_children():
			c.queue_free()
	for g in (plan if redo else []):
		var d: EnemyData = Db.enemies[g.id]
		var pic := UI.monster(g.id, 20)
		var tr := String(g.get("trait", ""))
		pic.tooltip_text = _foe_tip(d)
		if tr != "":
			var info: Dictionary = GuardiaoData.TRAITS[tr]
			pic.modulate = Color(info.tint)
			pic.tooltip_text = "%s · %s\n%s" % [d.display_name, info.name, info.text]
		preview.add_child(UI.row([pic, UI.label("%d" % int(g.n), UITheme.BAD if d.boss else UITheme.PARCH)], 1))
	var has := guard.towers.has(guard.selected)
	sel_panel.visible = has
	if has:
		var t: Dictionary = guard.towers[guard.selected]
		# só refaz quando muda: refazer sem parar trocava o botão debaixo do mouse e perdia o clique
		var afford: bool = t.level < GuardiaoData.max_level(t.id) and guard.gold >= GuardiaoData.upgrade_cost(t.id, t.level)
		var tw := "%s|%s|%d" % [t.get("prio", ""), t.get("branch", ""), guard.towers.size()] # alvo, caminho e vizinhas (sinergias)
		if guard.selected != shown_sel or t.level != shown_level or afford != shown_afford or tw != shown_tw:
			shown_tw = tw
			shown_sel = guard.selected
			shown_level = t.level
			shown_afford = afford
			_fill_selection()
	else:
		shown_sel = Vector2i(-2, -2)

func _foe_tip(d: EnemyData) -> String:
	var notes: Array = []
	if d.flying: notes.append("voa sobre a estrada, mais rápido (o Canhão não acerta)")
	if d.armor >= 4: notes.append("armadura %d: use Balista ou Magos" % int(d.armor))
	if d.magic_resist > 0.0: notes.append("resiste a magia")
	if d.splits > 0: notes.append("divide-se ao morrer")
	if d.speed >= 2.0: notes.append("muito rápido")
	if d.boss: notes.append("chefe: apaga 5 vidas")
	return d.display_name + ("\n" + "\n".join(notes) if not notes.is_empty() else "")

func _process(_d: float) -> void:
	# o ouro muda o tempo todo durante a onda: botões e textos acompanham
	if guard and Engine.get_process_frames() % 10 == 0:
		refresh()

# ---------- telas por cima ----------
func _card(title: String, body: Array) -> PanelContainer:
	if overlay:
		overlay.queue_free()
	overlay = ColorRect.new()
	(overlay as ColorRect).color = Color(0.05, 0.03, 0.07, 0.55)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var col := UI.column([], 6)
	var t := UI.label(title, UITheme.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	for c in body:
		col.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box("panel", 8, Vector2(14, 12)))
	p.add_child(col)
	center.add_child(p)
	return p

func _story() -> void:
	guard.paused = true
	var m := guard.map_def
	var tips := UI.para("Clique numa torre embaixo e depois num espaço livre. Espaço chama a onda. Voadores seguem a estrada pelo alto (o Canhão não os acerta).", 260, UITheme.DIM)
	var go := UI.button("Defender a Brasa", func():
		overlay.queue_free()
		overlay = null
		guard.paused = false
		refresh(), true, "", "ui/i_sword")
	var row := UI.row([go], 0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var body: Array = [UI.para(m.story, 260, UITheme.PARCH)]
	if GuardiaoMaps.brief(m) != "": # clima, altares e monstros novos da região
		body.append(UI.para(GuardiaoMaps.brief(m), 260, UITheme.GOLD))
	_card(m.name + " · " + GuardiaoData.diff(guard.diff).name, body + [tips, row])

func _end(r: Dictionary) -> void:
	var title := "A Brasa resistiu!" if r.won else "A Brasa se apagou"
	var lines: Array = []
	if guard.endless:
		lines.append(UI.label("Você aguentou %d ondas. Recorde: %d" % [r.wave, int(GuardiaoData.progress.best.get(guard.map_id, 0))]))
	elif r.won:
		var stars := UI.row([], 3)
		for k in 3:
			var s := UI.picture(Db.tex("scenery/crystal"), 22)
			s.modulate = Color.WHITE if k < int(r.stars) else Color(0.25, 0.22, 0.28)
			stars.add_child(s)
		stars.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.append(stars)
		lines.append(UI.label("%d de 3 chamas · %d vidas de %d" % [int(r.stars), guard.lives, guard.lives_max], UITheme.DIM))
	else:
		lines.append(UI.label("Caiu na onda %d de %d." % [maxi(1, guard.wave), GuardiaoData.WAVES]))
	var earned := UI.row([UI.icon("icon_crystal_shard", 14), UI.label("+%d brasas%s" % [int(r.brasas), " (primeira vitória)" if r.get("first", false) else ""], UITheme.GOLD)], 4)
	earned.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.append(earned)
	var again := UI.button("Jogar de novo", func(): main.start_guardiao(guard.map_id, guard.diff, guard.endless))
	var maps := UI.button("Mapas e talentos", func(): main.leave_guardiao())
	var row := UI.row([again, maps], 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.append(row)
	_card(title, lines)

func _quit() -> void:
	if guard.result.is_empty() and guard.wave > 0:
		var stay := UI.button("Continuar", func():
			overlay.queue_free()
			overlay = null
			guard.paused = false)
		var leave := UI.button("Sair", func():
			if guard.endless:
				guard.give_up()
			main.leave_guardiao())
		var row := UI.row([stay, leave], 6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		guard.paused = true
		_card("Sair da fase?", [UI.para("O progresso desta fase se perde." if not guard.endless else "O recorde de ondas fica salvo.", 200, UITheme.DIM), row])
	else:
		main.leave_guardiao()

# ---------- cartas ----------
## Mão de cartas acima do quadro da próxima onda, com os cristais e os efeitos ativos.
func _cards() -> void:
	crystal_text = UI.label("", UITheme.GOLD)
	effects_text = UI.label("", UITheme.GOOD)
	cards_row = Control.new()
	cards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards_row.scale = Vector2(0.72, 0.72)
	cards_wrap = Control.new()
	cards_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards_wrap.add_child(cards_row)
	var head := UI.row([UI.icon("icon_crystal_shard", 12), crystal_text, effects_text], 4)
	cards_box = UI.column([head, cards_wrap], 2)
	cards_box.tooltip_text = "Cristais: +1 a cada onda chamada (até %d). Uma carta nova chega a cada onda (mão de até %d)." % [GuardiaoData.CRYSTAL_MAX, GuardiaoData.HAND_MAX]
	_pin(cards_box, 1.0, 1.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN)
	cards_box.offset_bottom = -100
	cards_box.offset_top = -100
	add_child(cards_box)

func _fill_cards() -> void:
	for c in cards_row.get_children():
		c.queue_free()
	var n := guard.hand.size()
	var w := VersusCard.W - 12
	cards_wrap.custom_minimum_size = Vector2(maxi(1, n) * w + 12, VersusCard.H + 10) * cards_row.scale
	for i in n:
		var id: String = guard.hand[i]
		var c: Dictionary = GuardiaoCards.card(id)
		var ok := guard.can_play(i)
		var card := GuardiaoCard.new() # moldura do 1v1 com raridade e arte das cartas novas
		card.setup(id, c, ok, "%s (%d cristais · %s)\n%s%s" % [c.name, GuardiaoCards.cost(guard, id), GuardiaoCards.RARITY[c.rarity].name, c.text, "" if ok else ("\nFaltam cristais" if guard.crystals < GuardiaoCards.cost(guard, id) else "\nAinda não dá para usar")])
		var k := i - (n - 1) / 2.0
		card.rotation = k * 0.08
		card.base_y = 6.0 + absf(k) * absf(k) * 2.5
		card.position = Vector2(i * w, card.base_y)
		var at := i
		card.played.connect(func(): guard.play_card(at))
		cards_row.add_child(card)
	if n == 0:
		cards_row.add_child(UI.label("Sem cartas: uma nova a cada onda", UITheme.DIM))

# ---------- dano por torre ----------
## Lista das torres da mais forte para a mais fraca, com o dano somado na partida.
func _meter() -> void:
	meter_box = UI.column([], 2)
	var head := UI.button("Dano por torre", func():
		meter_open = not meter_open
		shown_meter = ""
		_fill_meter(), true, "Mostrar ou esconder o dano de cada torre nesta partida")
	head.custom_minimum_size.x = 150
	meter_list = UI.column([], 1)
	meter_box.add_child(head)
	meter_box.add_child(meter_list)
	var panel := _pill(meter_box)
	_pin(panel, 1.0, 0.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END)
	panel.offset_top = 36
	panel.offset_bottom = 36
	add_child(panel)

func _fill_meter() -> void:
	var rows: Array = []
	for c in guard.towers:
		var t: Dictionary = guard.towers[c]
		if t.id != "market":
			rows.append(t)
	rows.sort_custom(func(a, b): return a.dmg > b.dmg)
	var key := "%s|%s" % [meter_open, ",".join(rows.map(func(t): return "%s%d:%d" % [t.id, t.level, int(t.dmg)]))]
	if key == shown_meter:
		return
	shown_meter = key
	for c in meter_list.get_children():
		c.queue_free()
	meter_list.visible = meter_open
	if not meter_open:
		return
	if rows.is_empty():
		meter_list.add_child(UI.label("Nenhuma torre ainda", UITheme.DIM))
		return
	var top: float = maxf(1.0, rows[0].dmg)
	var total := 0.0
	for t in rows:
		total += t.dmg
	for i in mini(8, rows.size()):
		var t: Dictionary = rows[i]
		var pic := UI.picture(Db.tex("scenery/%s_lv%d" % [t.id, GuardiaoData.SPRITE_LV[t.level - 1]]), 14, 16)
		var bar := UI.bar(70, "gold")
		bar.max_value = top
		bar.value = t.dmg
		var share: float = 0.0 if total <= 0.0 else 100.0 * t.dmg / total
		var line := UI.row([UI.label("%d." % (i + 1), UITheme.DIM), pic, UI.column([UI.label("%s %d" % [GuardiaoData.TOWERS[t.id].name, t.level], UITheme.PARCH), bar], 0), UI.label(_short(t.dmg), UITheme.GOLD)], 3)
		line.tooltip_text = "%s nível %d: %d de dano (%d%% do total)" % [GuardiaoData.TOWERS[t.id].name, t.level, int(t.dmg), int(share)]
		meter_list.add_child(line)
	if rows.size() > 8:
		meter_list.add_child(UI.label("+%d torres" % (rows.size() - 8), UITheme.DIM))

func _short(v: float) -> String:
	return "%.1fk" % (v / 1000.0) if v >= 10000.0 else str(int(v))

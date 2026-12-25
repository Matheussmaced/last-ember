## Aba "Arsenal" do Guardião da Brasa: montar o baralho (cartas abertas pelas estrelas) e escolher os poderes
## da partida, com evolução paga em brasas. Também o resumo que aparece no quadro da região antes de iniciar.
class_name GuardiaoArsenal
extends RefCounted

const CARD_SCALE := 0.5
const COLS := 11
static var sel := "flechas" ## carta escolhida no quadro; poderes vêm como "p:id"

static func build(ui: UIManager, box: VBoxContainer) -> void:
	var d := GuardiaoCards.deck()
	var info := UI.column([], 3)
	info.custom_minimum_size = Vector2(150, 0)
	# grade de cartas
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 4)
	for id in GuardiaoCards.all_ids():
		grid.add_child(_card_cell(ui, info, id, d))
	var head := UI.row([UI.label("BARALHO %d/%d" % [d.size(), GuardiaoCards.DECK_MAX], UITheme.GOLD),
		UI.label("· clique numa carta · estrelas abrem cartas novas (você tem %d)" % GuardiaoCards.total_stars(), UITheme.DIM)], 4)
	var left := UI.column([head, grid], 3)
	# poderes
	var prow := UI.row([], 6)
	for id in GuardiaoCards.POWER_ORDER:
		prow.add_child(_power_cell(ui, info, id))
	var phead := UI.column([UI.label("PODERES %d/%d" % [GuardiaoCards.loadout().size(), GuardiaoCards.slots()], UITheme.GOLD),
		UI.para("Teclas Z, X e C na partida. O terceiro espaço abre com %d estrelas." % GuardiaoCards.THIRD_SLOT if GuardiaoCards.slots() < 3 else "Teclas Z, X e C na partida.", 120, UITheme.DIM)], 1)
	var powers := UI.row([phead, prow], 8)
	box.add_child(UI.row([UI.column([UI.card(left), UI.card(powers)], 4), UI.card(info)], 5))
	_info(ui, info, sel)
	var rule := "Leve de %d a %d cartas, sem repetir; até %d épicas e %d lendária. A mão começa com 3 cartas e ganha 1 por onda." % [GuardiaoCards.DECK_MIN, GuardiaoCards.DECK_MAX, int(GuardiaoCards.RARITY_MAX.epica), int(GuardiaoCards.RARITY_MAX.lendaria)]
	box.add_child(UI.para(rule, 580, UITheme.DIM))

static func _card_cell(ui: UIManager, info: VBoxContainer, id: String, d: Array) -> Control:
	var c := GuardiaoCards.card(id)
	var open := GuardiaoCards.unlocked(id)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(VersusCard.W, VersusCard.H) * CARD_SCALE
	var inner := Control.new()
	inner.scale = Vector2.ONE * CARD_SCALE
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(inner)
	var card := GuardiaoCard.new()
	card.setup(id, c, open, "%s · %s · %s cristais\n%s" % [c.name, GuardiaoCards.RARITY[c.rarity].name, ("%d+" % int(c.cost)) if id == "pacto" else str(int(c.cost)), c.text])
	card.pick = true
	card.chosen = d.has(id)
	card.locked = not open
	card.played.connect(func():
		sel = id
		Sound.play("click")
		_info(ui, info, id))
	inner.add_child(card)
	return holder

static func _power_cell(ui: UIManager, info: VBoxContainer, id: String) -> Control:
	var p: Dictionary = GuardiaoCards.POWERS[id]
	var ic := GuardiaoPowerIcon.new()
	ic.id = id
	ic.lv = GuardiaoCards.power_level(id)
	ic.custom_minimum_size = Vector2(26, 26)
	ic.chosen = GuardiaoCards.loadout().has(id)
	ic.locked = not GuardiaoCards.power_unlocked(id)
	ic.tooltip_text = "%s · nível %d\n%s" % [p.name, ic.lv, GuardiaoCards.power_text(id, ic.lv)]
	ic.clicked.connect(func():
		sel = "p:" + id
		Sound.play("click")
		_info(ui, info, sel))
	var nm := UI.label(String(p.short), UITheme.GOLD if ic.chosen else UITheme.PARCH)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cell := UI.column([ic, nm], 1)
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return cell

## Quadro à direita: o que a carta ou o poder faz, estado e os botões.
static func _info(ui: UIManager, info: VBoxContainer, key: String) -> void:
	for c in info.get_children():
		c.queue_free()
	if key.begins_with("p:"):
		_power_info(ui, info, key.substr(2))
		return
	if not GuardiaoCards.ORDER.has(key):
		key = "flechas"
	var c := GuardiaoCards.card(key)
	var rar: Dictionary = GuardiaoCards.RARITY[c.rarity]
	info.add_child(UI.label("CARTA %s" % String(rar.name).to_upper(), Color(rar.color)))
	info.add_child(UI.para(String(c.name).to_upper(), 146, UITheme.GOLD))
	var aim: String = {"area": "mira numa área", "road": "mira na estrada", "tower": "mira numa torre"}.get(String(c.get("aim", "")), "sem mira")
	var cost := ("%d+ (todos)" % int(c.cost)) if key == "pacto" else str(int(c.cost))
	info.add_child(UI.row([UI.icon("icon_crystal_shard", 10), UI.label("%s cristais · %s" % [cost, aim], UITheme.DIM)], 3))
	info.add_child(UI.para(c.text, 146, UITheme.PARCH))
	var open := GuardiaoCards.unlocked(key)
	var inside := GuardiaoCards.in_deck(key)
	var state := "No baralho" if inside else ("Fora do baralho" if open else "Trancada: %d estrelas" % int(c.stars))
	info.add_child(UI.label(state, UITheme.GOOD if inside else (UITheme.PARCH if open else UITheme.BAD)))
	var why := GuardiaoCards.toggle_block(key)
	var b := UI.button("Tirar do baralho" if inside else "Pôr no baralho", func():
		if GuardiaoCards.toggle(key):
			Sound.play("upgrade" if not inside else "click")
		ui.open("guardiao"), why == "", why if why != "" else ("Volta para a coleção." if inside else "Entra no baralho da próxima partida."))
	info.add_child(b)
	if why != "":
		info.add_child(UI.para(why, 146, UITheme.BAD))

static func _power_info(ui: UIManager, info: VBoxContainer, id: String) -> void:
	var p: Dictionary = GuardiaoCards.POWERS[id]
	var lv := GuardiaoCards.power_level(id)
	var top := GuardiaoCards.POWER_UP.size()
	info.add_child(UI.label("PODER · NÍVEL %d/%d" % [lv, top], UITheme.GOOD))
	info.add_child(UI.para(String(p.name).to_upper(), 146, UITheme.GOLD))
	info.add_child(UI.label({"area": "Mira numa área", "road": "Mira na estrada"}.get(String(p.aim), "Sem mira: vale na hora"), UITheme.DIM))
	info.add_child(UI.para(GuardiaoCards.power_text(id, lv), 146, UITheme.PARCH))
	if lv < top:
		info.add_child(UI.para("Nível %d: %s" % [lv + 1, GuardiaoCards.power_short(id, lv + 1)], 146, UITheme.DIM))
	var open := GuardiaoCards.power_unlocked(id)
	var inside := GuardiaoCards.loadout().has(id)
	if not open:
		info.add_child(UI.label("Trancado: %d estrelas" % int(p.stars), UITheme.BAD))
		return
	var why := GuardiaoCards.power_block(id)
	info.add_child(UI.button("Deixar em casa" if inside else "Levar na partida", func():
		if GuardiaoCards.toggle_power(id):
			Sound.play("click")
		ui.open("guardiao"), why == "", why if why != "" else "Poderes levados aparecem à esquerda na partida."))
	if why != "":
		info.add_child(UI.para(why, 146, UITheme.BAD))
	var cost := GuardiaoCards.power_up_cost(id)
	if cost > 0:
		var have := int(GuardiaoData.progress.brasas)
		info.add_child(UI.button("Evoluir · %d brasas" % cost, func():
			if GuardiaoCards.buy_power_level(id):
				Sound.play("upgrade")
			ui.open("guardiao"), have >= cost, "Efeito 30%% mais forte e recarga menor. Você tem %d brasas." % have, "ui/i_up"))
	else:
		info.add_child(UI.label("Nível máximo", UITheme.GOOD))

## Resumo do baralho e dos poderes no quadro da região, com atalho para a aba Arsenal.
static func summary(ui: UIManager) -> Control:
	var names: Array = GuardiaoCards.loadout().map(func(x): return String(GuardiaoCards.POWERS[x].short))
	var txt := "Baralho: %d cartas · Poderes: %s" % [GuardiaoCards.deck().size(), ", ".join(names) if not names.is_empty() else "nenhum"]
	var b := UI.button("Arsenal", func():
		Panels.guard_tab = "arsenal"
		ui.open("guardiao"), true, "Escolher cartas e poderes para a partida")
	var row := UI.row([UI.para(txt, 150, UITheme.DIM), b], 4)
	return row

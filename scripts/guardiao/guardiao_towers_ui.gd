## Pedaços do HUD do Guardião ligados às mecânicas de torre: escolha do caminho no nível 4, prioridade de alvo,
## sinergias e aura do Estandarte na ficha da torre, e o texto extra da loja.
class_name GuardiaoTowersUI
extends RefCounted

## Linhas extras da ficha da torre escolhida (antes dos botões de melhorar e vender).
static func fill(hud: Control, box: VBoxContainer, t: Dictionary) -> void:
	var g: Node = hud.guard
	var c: Vector2i = g.selected
	var bn := GuardiaoTowers.branch_name(t)
	if bn != "":
		var b: Array = GuardiaoTowers.BRANCHES[t.id][t.get("branch", "a")]
		var l := UI.label("Caminho: " + bn, UITheme.GOLD)
		l.tooltip_text = b[1]
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		box.add_child(l)
	var s := GuardiaoTowers.stats(g, c, t)
	match t.id:
		"storm_tower":
			box.add_child(UI.label("Salta em %d inimigo(s)" % int(s.get("jumps", 0)), UITheme.DIM))
		"poison_tower":
			box.add_child(UI.label("Veneno: %.0f/s por carga · até %d cargas" % [float(s.poison), int(s.stacks)], UITheme.DIM))
		"wind_tower":
			box.add_child(UI.label("Empurra %.1f casas (até %dx por monstro)" % [float(s.push), int(s.push_max)], UITheme.DIM))
		"banner_tower":
			var txt := "Aura: +%d%% de dano" % roundi(float(s.aura_dmg) * 100.0)
			if float(s.aura_rate) > 0.0: txt += ", +%d%% de velocidade" % roundi(float(s.aura_rate) * 100.0)
			if float(s.aura_range) > 0.0: txt += ", +%.1f de alcance" % float(s.aura_range)
			if float(s.get("vs_big", 0.0)) > 0.0: txt += ", +%d%% contra chefes" % roundi(float(s.vs_big) * 100.0)
			box.add_child(UI.para(txt, 200, UITheme.DIM))
	for syn in GuardiaoTowers.synergies(g, c, t.id):
		var l := UI.label("Sinergia: " + syn.name, UITheme.GOOD)
		l.tooltip_text = syn.text
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		box.add_child(l)
	if t.id != "banner_tower":
		var a := GuardiaoTowers.aura(g, c)
		if not a.is_empty():
			var l := UI.label("Estandarte: +%d%% de dano" % roundi(float(a.dmg) * 100.0), UITheme.GOOD)
			l.tooltip_text = "Uma torre Estandarte perto está fortalecendo esta."
			l.mouse_filter = Control.MOUSE_FILTER_PASS
			box.add_child(l)
		var tip := "Prioridade de alvo (T):\n" + "\n".join(GuardiaoTowers.PRIOS.map(func(p): return "%s: %s" % [p[1], p[2]]))
		var pb := UI.button("Alvo: " + GuardiaoTowers.prio_name(t), func():
			GuardiaoTowers.cycle_prio(g, c)
			Sound.play("click")
			hud._fill_selection(), true, tip)
		box.add_child(pb)

## No nível 3, os dois caminhos do nível 4 viram dois botões. Devolve false quando não é a hora da escolha.
static func branch_buttons(hud: Control, box: VBoxContainer, buttons: HBoxContainer, t: Dictionary) -> bool:
	if int(t.level) != GuardiaoData.LEVELS - 1 or not GuardiaoTowers.BRANCHES.has(t.id):
		return false
	var g: Node = hud.guard
	var cost := GuardiaoData.upgrade_cost(t.id, t.level)
	box.add_child(UI.label("Nível 4: escolha um caminho", UITheme.PARCH))
	var pick := UI.column([], 2) # um embaixo do outro: a ficha não cobre a loja
	for k in ["a", "b"]:
		var b: Array = GuardiaoTowers.BRANCHES[t.id][k]
		var key: String = k
		var btn := UI.button("%s %d" % [b[0], cost], func(): g.upgrade(g.selected, key), g.gold >= cost,
			"%s (%d de ouro)\n%s%s" % [b[0], cost, b[1], "\nU escolhe este." if k == "a" else ""], "ui/i_up")
		pick.add_child(btn)
	box.add_child(pick)
	return true

## Texto extra da dica da loja: caminhos do nível 4 e sinergias da torre.
static func shop_tip(id: String) -> String:
	var txt := ""
	if GuardiaoTowers.BRANCHES.has(id):
		var b: Dictionary = GuardiaoTowers.BRANCHES[id]
		txt += "\nNível 4, escolha: %s ou %s" % [b.a[0], b.b[0]]
	for syn in GuardiaoTowers.SYNERGIES:
		if syn[0] == id or syn[1] == id:
			txt += "\nSinergia %s: %s" % [syn[2], syn[3]]
	return txt

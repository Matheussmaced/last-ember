## Barra de poderes do Guardião da Brasa (lado esquerdo da tela): um botão por poder com ícone pixel,
## recarga em pizza escura com os segundos, tecla (Z, X, C) e nível. Também mostra o aviso de mira.
class_name GuardiaoPowerBar
extends Control

var guard: Guardiao
var icons: Array = []
var hint: Label
var hint_box: PanelContainer
var col: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.anchor_top = 0.5
	col.anchor_bottom = 0.5
	col.offset_left = 6
	col.offset_top = -60
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(col)
	var magic := guard.magic
	for i in magic.powers.size():
		var p: Dictionary = magic.powers[i]
		var ic := GuardiaoPowerIcon.new()
		ic.id = p.id
		ic.lv = int(p.lv)
		ic.key = GuardiaoCards.POWER_KEYS[i]
		ic.custom_minimum_size = Vector2(30, 30)
		ic.tooltip_text = "%s · nível %d (tecla %s)\n%s" % [GuardiaoCards.POWERS[p.id].name, int(p.lv), ic.key, GuardiaoCards.power_text(p.id, int(p.lv))]
		var at := i
		ic.clicked.connect(func(): guard.magic.use_power(at))
		icons.append(ic)
		col.add_child(ic)
	hint = UI.label("", UITheme.GOLD)
	hint_box = PanelContainer.new()
	hint_box.add_theme_stylebox_override("panel", UITheme.box("pill", 10, Vector2(12, 4)))
	hint_box.add_child(hint)
	hint_box.anchor_left = 0.5
	hint_box.anchor_right = 0.5
	hint_box.offset_top = 72
	hint_box.offset_bottom = 72
	hint_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_box.visible = false
	add_child(hint_box)

func _process(_d: float) -> void:
	if guard == null or guard.magic == null:
		return
	var magic := guard.magic
	# com a ficha da torre aberta (canto esquerdo), a coluna passa para o lado dela
	var left := 6.0
	var hud := get_parent()
	if hud != null and "sel_panel" in hud:
		var sp: Control = hud.sel_panel
		if sp != null and sp.visible:
			var r := sp.get_global_rect()
			var c := col.get_global_rect()
			if r.position.y < c.end.y and r.end.y > c.position.y:
				left = r.end.x + 6.0
	col.offset_left = left
	for i in icons.size():
		var p: Dictionary = magic.powers[i]
		var ic: GuardiaoPowerIcon = icons[i]
		ic.cd = p.cd
		ic.cd_max = GuardiaoCards.power_cd(p.id, int(p.lv))
		ic.aiming = magic.aim.get("kind", "") == "power" and int(magic.aim.get("i", -1)) == i
	hint_box.visible = not magic.aim.is_empty()
	if not magic.aim.is_empty():
		var nm: String = GuardiaoCards.POWERS[magic.aim.id].name if magic.aim.kind == "power" else String(GuardiaoCards.card(magic.aim.id).name)
		var where: String = {"road": "na estrada", "tower": "numa torre"}.get(magic.aim_kind(), "no mapa")
		hint.text = "%s: clique %s · botão direito ou Esc cancela" % [nm, where]

## Barra rápida dos heróis: clique seleciona (Shift soma), "Todos" pega o grupo e "Atacar" manda lutar.
class_name HeroBar
extends PanelContainer

var ui: UIManager
var grid := GridContainer.new()
var key := ""
var slots: Array = [] ## [herói, botão, barra de vida]

var top := 40.0 ## o HUD põe a barra logo abaixo do relógio

func _init(manager: UIManager) -> void:
	ui = manager
	add_theme_stylebox_override("panel", UITheme.box("panel", 6, Vector2(5, 4)))
	var all := UI.button("Todos", func(): select_all(), true, "Selecionar todos os heróis (Tab)")
	var fight := UI.button("Atacar", func(): attack(), true, "Os heróis selecionados (ou todos) vão contra o monstro mais perto da vila (Shift+Tab)", "ui/i_sword")
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	add_child(UI.column([all, grid, fight], 3))

func heroes() -> Array:
	return ui.world.champions.all()

func select_all() -> void:
	var list := heroes().filter(func(u): return u.alive and u.visible)
	if list.is_empty():
		ui.toast("Nenhum herói disponível. Promova um morador (K).")
		return
	ui.world.select_units(list)

## Clique: só ele (de novo: a câmera vai até ele). Com Shift, soma ou tira da seleção.
func pick(u: Unit, add: bool) -> void:
	if not u.alive:
		ui.toast("%s volta em %d s." % [u.champ.name, int(ceil(u.revive))])
		return
	var w := ui.world
	var now: Array = w.selection.filter(func(x): return not x.champ.is_empty())
	if add:
		if now.has(u): now.erase(u)
		else: now.append(u)
		w.select_units(now)
	elif w.selection.size() == 1 and w.selection[0] == u:
		w.move_camera(u.position)
	else:
		w.select_units([u])

## Manda lutar: contra o monstro mais perto da capital.
func attack() -> void:
	var w := ui.world
	var who: Array = w.selection.filter(func(x): return not x.champ.is_empty() and x.alive)
	if who.is_empty():
		who = heroes().filter(func(u): return u.alive and u.visible)
	var home := w.villages.capital().center()
	var foe: Enemy = null
	for e: Enemy in w.enemies.active:
		if e.alive and e.camp < 0 and (foe == null or e.grid_pos.distance_squared_to(home) < foe.grid_pos.distance_squared_to(home)):
			foe = e
	if who.is_empty() or foe == null:
		ui.toast("Nenhum herói disponível." if who.is_empty() else "Nenhum monstro atacando agora.")
		return
	w.units.order_attack(who, foe)
	w.mark(foe.position, Color("ff6a5a"))
	Sound.play("order")

func _rebuild(list: Array) -> void:
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	slots.clear()
	for u: Unit in list:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(32, 32)
		# recorte da cabeça e do tronco
		var face := AtlasTexture.new()
		face.atlas = Db.tex("units/" + u.sheet)
		var frame: int = Unit.FRAMES[u.sheet].idle[0]
		var top := int(Db.rig(u.sheet, frame).y) - 17
		face.region = Rect2(frame * 60 + 16, maxi(0, top), 28, 27)
		var pic := UI.picture(face, 28, 26)
		pic.position = Vector2(2, 1)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var life := ColorRect.new()
		life.mouse_filter = Control.MOUSE_FILTER_IGNORE
		life.position = Vector2(3, 27)
		b.add_child(life)
		var hero := u
		b.pressed.connect(func(): pick(hero, Input.is_key_pressed(KEY_SHIFT)))
		grid.add_child(b)
		slots.append([u, b, life])

func _process(_delta: float) -> void:
	if ui.world == null:
		return
	var list := heroes()
	var now := str(list.map(func(u): return "%d%s" % [u.get_instance_id(), u.sheet]))
	if now != key:
		key = now
		_rebuild(list)
		reset_size()
	visible = not list.is_empty()
	position = Vector2(get_parent().size.x - size.x - 4, top)
	for s in slots:
		var u: Unit = s[0]
		var b: Button = s[1]
		var life: ColorRect = s[2]
		var part := clampf(u.hp / u.max_hp(), 0.0, 1.0) if u.alive else 0.0
		life.size = Vector2(26.0 * part, 2)
		life.color = Color("6ad84a") if part > 0.35 else Color("e0483c")
		var chosen := ui.world.selection.has(u)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UITheme.box("card_on" if chosen or state == "hover" else "card", 4, Vector2.ZERO))
		b.modulate = Color.WHITE if u.alive else Color(0.45, 0.42, 0.5)
		b.tooltip_text = "%s, %s nível %d%s\nClique seleciona, Shift soma, clique de novo centraliza." % [u.champ.name, u.data.display_name, u.champ.level, "" if u.alive else " (caído)"]

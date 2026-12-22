## Fábricas de controles usados pelas telas.
class_name UI
extends RefCounted

static func label(text: String, color := UITheme.PARCH, big := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	if big:
		l.add_theme_font_size_override("font_size", PixelFont.SIZE * 2)
	return l

static func para(text: String, width: int, color := UITheme.DIM) -> Label:
	var l := label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l

static func button(text: String, action: Callable, enabled := true, tip := "", icon_id := "") -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	if icon_id != "":
		b.icon = Db.tex(icon_id)
	b.pressed.connect(action)
	return b

## Botão redondo de ícone.
static func round_button(icon_id: String, tip: String, action: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = Db.tex("ui/round")
	b.texture_hover = Db.tex("ui/round_hover")
	b.texture_pressed = Db.tex("ui/round_press")
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	var tex := Db.tex(icon_id)
	var n := 16 if tex and tex.get_width() >= 16 else 12
	var i := picture(tex, n)
	i.position = Vector2(12 - n / 2, 12 - n / 2)
	b.add_child(i)
	return b

static func close_button(action: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = Db.tex("ui/close")
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Fechar (Esc)"
	b.mouse_entered.connect(func(): b.modulate = Color(1.25, 1.25, 1.25))
	b.mouse_exited.connect(func(): b.modulate = Color.WHITE)
	b.pressed.connect(action)
	return b

static func icon(id: String, size := 16) -> TextureRect:
	return picture(Db.tex(id), size)

static func picture(tex: Texture2D, size: int, height := 0) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture = tex
	t.custom_minimum_size = Vector2(size, height if height > 0 else size)
	t.size = t.custom_minimum_size
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	return t

## Um quadro de uma folha de sprites, em tamanho natural.
static func sprite(tex: Texture2D, frames: int, frame := 0) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = tex
	var w := tex.get_width() / frames
	at.region = Rect2(w * frame, 0, w, tex.get_height())
	return at

static func monster(id: String, size := 44) -> TextureRect:
	return picture(sprite(Db.tex("units/" + id), int(Db.sprites[id].frames)), size)

## Retrato do herói com as cores escolhidas.
static func hero_portrait(look: Dictionary, size: int) -> TextureRect:
	return picture(ExplorerArt.portrait(look), size)

static func row(children: Array, sep := 4) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	for c in children:
		h.add_child(c)
	return h

static func column(children: Array = [], sep := 3) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	for c in children:
		v.add_child(c)
	return v

static func card(child: Control, on := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box("card_on" if on else "card", 4, Vector2(6, 5)))
	p.add_child(child)
	return p

static func bar(width: int, color: String) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(width, 9)
	var f := StyleBoxTexture.new()
	f.texture = Db.tex("ui/fill_" + color)
	f.set_expand_margin_all(-3)
	b.add_theme_stylebox_override("fill", f)
	return b

## Custo em ícones; vermelho no que falta.
static func cost(c: Dictionary, sep := 5) -> HBoxContainer:
	var h := row([], sep)
	for k in ResourceStock.KINDS.filter(func(x): return c.has(x)):
		h.add_child(row([icon("icon_" + k, 12), label(str(int(c[k])), UITheme.PARCH if Game.stock.get_amount(k) >= int(c[k]) else UITheme.BAD)], 2))
	return h

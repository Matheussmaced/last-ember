## Tema: molduras de bronze, painéis cinza-escuros e fonte pixel.
class_name UITheme
extends RefCounted

const INK := Color("21151f")
const GOLD := Color("ffd04a")
const PARCH := Color("f2ead8")
const DIM := Color("b4acb8")
const BAD := Color("ff7a6a")
const GOOD := Color("9be070")
static var _font: Font

static func font() -> Font:
	if _font == null:
		_font = PixelFont.build()
	return _font

static func box(id: String, margin: int, pad := Vector2(6, 4)) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = Db.tex("ui/" + id)
	s.set_texture_margin_all(margin)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s

static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = PixelFont.SIZE
	t.set_stylebox("panel", "PanelContainer", box("panel", 8, Vector2(10, 9)))
	t.set_stylebox("normal", "Button", box("btn", 6, Vector2(8, 2)))
	t.set_stylebox("hover", "Button", box("btn_hover", 6, Vector2(8, 2)))
	t.set_stylebox("pressed", "Button", box("btn_press", 6, Vector2(8, 2)))
	t.set_stylebox("disabled", "Button", box("btn_off", 6, Vector2(8, 2)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", PARCH)
	t.set_color("font_disabled_color", "Button", Color("8a8492"))
	t.set_constant("h_separation", "Button", 4)
	t.set_color("font_color", "Label", PARCH)
	t.set_constant("line_spacing", "Label", 0)
	t.set_stylebox("normal", "LineEdit", box("slot", 4, Vector2(6, 3)))
	t.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", PARCH)
	t.set_stylebox("background", "ProgressBar", box("bar", 4, Vector2(3, 3)))
	t.set_stylebox("panel", "TooltipPanel", box("card_on", 4, Vector2(6, 4)))
	t.set_color("font_color", "TooltipLabel", PARCH)
	t.set_font_size("font_size", "TooltipLabel", PixelFont.SIZE)
	t.set_stylebox("slider", "HSlider", box("bar", 4, Vector2(3, 4)))
	var area := StyleBoxTexture.new()
	area.texture = Db.tex("ui/fill_gold")
	area.content_margin_top = 4
	for s in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(s, "HSlider", area)
	var knob: Texture2D = Db.tex("ui/round")
	var small := knob.get_image()
	if small.is_compressed(): small.decompress()
	small.resize(14, 14, Image.INTERPOLATE_NEAREST)
	var grab := ImageTexture.create_from_image(small)
	for s in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(s, "HSlider", grab)
	return t

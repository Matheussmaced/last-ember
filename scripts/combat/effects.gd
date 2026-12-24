## Partículas, anéis e textos flutuantes leves, desenhados por um único nó.
class_name Effects
extends Node2D

var parts: Array = []
var rings: Array = []
var texts: Array = []
var bubbles: Array = []

func _ready() -> void:
	z_index = 60

func burst(at: Vector2, color: Color, n := 8) -> void:
	if parts.size() > 500:
		return
	for i in n:
		parts.append({"p": at, "v": Vector2(randf_range(-50, 50), randf_range(-90, -10)), "l": randf_range(0.3, 0.7), "c": color})

func ring(at: Vector2, radius: float, color: Color) -> void:
	rings.append({"p": at, "r": radius, "l": 0.35, "c": color})

func text(at: Vector2, value: String, color := Color.WHITE, size := 12) -> void:
	if texts.size() < (90 if size != 12 else 40):
		texts.append({"p": at, "s": value, "l": 1.1, "c": color, "z": size})

func _process(delta: float) -> void:
	if parts.is_empty() and rings.is_empty() and texts.is_empty() and bubbles.is_empty():
		return
	for p in parts:
		p.v.y += 220.0 * delta
		p.p += p.v * delta
		p.l -= delta
	for r in rings:
		r.l -= delta
	for t in texts:
		t.p.y -= 22.0 * delta
		t.l -= delta
	parts = parts.filter(func(p): return p.l > 0.0)
	rings = rings.filter(func(r): return r.l > 0.0)
	texts = texts.filter(func(t): return t.l > 0.0)
	for b in bubbles:
		b.l -= delta
	bubbles = bubbles.filter(func(b): return b.l > 0.0 and is_instance_valid(b.who) and b.who.visible)
	queue_redraw()

func _draw() -> void:
	for p in parts:
		draw_rect(Rect2(p.p.round(), Vector2(3, 3)), p.c)
	for r in rings:
		var c: Color = r.c
		c.a = r.l / 0.35
		draw_set_transform(r.p, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, r.r * (1.35 - r.l), 0, TAU, 32, c, 3.0)
		draw_set_transform(Vector2.ZERO)
	var font := UITheme.font()
	for b in bubbles:
		var w := font.get_string_size(b.s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12.0
		var o: Vector2 = (b.who.position + Vector2(-w / 2.0, -70.0)).round()
		var a := minf(1.0, b.l * 4.0)
		draw_rect(Rect2(o - Vector2.ONE, Vector2(w + 2, 19)), Color(0.13, 0.08, 0.12, a))
		draw_rect(Rect2(o, Vector2(w, 17)), Color(0.97, 0.93, 0.83, a))
		var c := o + Vector2(w / 2.0, 17)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(5, 0), c + Vector2(0, 6)]), Color(0.97, 0.93, 0.83, a))
		draw_string(font, o + Vector2(6, 12), b.s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.18, 0.11, 0.14, a))
	for t in texts:
		var pos: Vector2 = (t.p - Vector2(80, 0)).round()
		var c: Color = t.c
		c.a = minf(1.0, t.l * 3.0)
		for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
			draw_string(font, pos + o, t.s, HORIZONTAL_ALIGNMENT_CENTER, 160, t.get("z", 12), Color(0.1, 0.07, 0.12, c.a))
		draw_string(font, pos, t.s, HORIZONTAL_ALIGNMENT_CENTER, 160, t.get("z", 12), c)

## Balão de fala que acompanha a unidade.
func say(who: Node2D, text: String, time := 3.2) -> void:
	bubbles = bubbles.filter(func(b): return b.who != who)
	bubbles.append({"who": who, "s": text, "l": time})

## Conversão entre coordenadas de grade (simulação) e tela isométrica.
class_name Iso
extends RefCounted

const HW := 24.0
const HH := 12.0

static func to_screen(g: Vector2) -> Vector2:
	return Vector2((g.x - g.y) * HW, (g.x + g.y) * HH)

static func to_grid(s: Vector2) -> Vector2:
	return Vector2(s.x / HW + s.y / HH, s.y / HH - s.x / HW) / 2.0

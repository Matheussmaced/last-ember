## Estoque da vila (recursos usados em construções).
class_name ResourceStock
extends RefCounted

const KINDS := ["wood", "stone", "iron", "food", "gold"]
var amounts := {"wood": 160, "stone": 80, "iron": 0, "food": 90, "gold": 10}
var capacity := 500

func get_amount(kind: String) -> int:
	return int(amounts.get(kind, 0))

## Retorna quanto coube.
func add(kind: String, n: int) -> int:
	var room := n if kind == "gold" else clampi(capacity - get_amount(kind), 0, n)
	amounts[kind] = get_amount(kind) + room
	if room > 0:
		Events.stock_changed.emit()
	return room

func can_pay(cost: Dictionary) -> bool:
	for k in cost:
		if get_amount(k) < int(cost[k]):
			return false
	return true

func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for k in cost:
		amounts[k] = get_amount(k) - int(cost[k])
	Events.stock_changed.emit()
	return true

func missing_text(cost: Dictionary) -> String:
	var lack := {}
	for k in cost:
		if get_amount(k) < int(cost[k]):
			lack[k] = int(cost[k]) - get_amount(k)
	return cost_text(lack)

static func cost_text(cost: Dictionary) -> String:
	var names := {"wood": "madeira", "stone": "pedra", "iron": "ferro", "food": "comida", "gold": "ouro"}
	var parts := PackedStringArray()
	for k in KINDS.filter(func(x): return cost.has(x)):
		parts.append("%d %s" % [int(cost[k]), names.get(k, k)])
	return ", ".join(parts)

func to_dict() -> Dictionary:
	return amounts.duplicate()

func from_dict(d: Dictionary) -> void:
	for k in KINDS:
		amounts[k] = maxi(0, int(d.get(k, 0)))

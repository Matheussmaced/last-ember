## Mochila por espaços com itens empilháveis.
class_name Inventory
extends RefCounted

const BASE_SLOTS := 16
## Cada espaço: {} (vazio) ou {"id": String, "count": int}
var slots: Array = []

func _init() -> void:
	resize(BASE_SLOTS)

func resize(n: int) -> void:
	while slots.size() < n:
		slots.append({})

func count(id: String) -> int:
	var total := 0
	for s in slots:
		if s.get("id", "") == id:
			total += int(s.count)
	return total

## Adiciona e retorna o que NÃO coube.
func add(id: String, n: int) -> int:
	if not Db.items.has(id):
		return n
	var max_stack: int = Db.items[id].max_stack
	var left := n
	for s in slots:
		if left <= 0:
			break
		if s.get("id", "") == id:
			var take := mini(left, max_stack - int(s.count))
			s.count = int(s.count) + take
			left -= take
	for i in slots.size():
		if left <= 0:
			break
		if slots[i].is_empty():
			var take := mini(left, max_stack)
			slots[i] = {"id": id, "count": take}
			left -= take
	if left != n:
		Events.inventory_changed.emit()
	return left

func remove(id: String, n: int) -> bool:
	if count(id) < n:
		return false
	var left := n
	for i in range(slots.size() - 1, -1, -1):
		if left > 0 and slots[i].get("id", "") == id:
			var take := mini(left, int(slots[i].count))
			slots[i].count = int(slots[i].count) - take
			left -= take
			if slots[i].count <= 0:
				slots[i] = {}
	Events.inventory_changed.emit()
	return true

func to_array() -> Array:
	return slots.duplicate(true)

func from_array(a: Array) -> void:
	slots = []
	for s in a:
		if s is Dictionary and Db.items.has(s.get("id", "")):
			slots.append({"id": s.id, "count": int(s.count)})
		else:
			slots.append({})
	resize(BASE_SLOTS)

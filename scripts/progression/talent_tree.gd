class_name TalentTree
extends RefCounted

var ranks: Dictionary = {}
var points := 0

func rank(id: String) -> int:
	return int(ranks.get(id, 0))

func total(effect: String) -> float:
	var sum := Shrines.bonus(effect) # santuários da Brasa acesos (0.8)
	for id in ranks:
		if Db.talents.has(id) and Db.talents[id].effect == effect:
			sum += Db.talents[id].value * int(ranks[id])
	return sum

func is_available(id: String) -> bool:
	var t: TalentData = Db.talents[id]
	if t.requires.is_empty():
		return true
	for r in t.requires:
		if rank(r) > 0:
			return true
	return false

func can_learn(id: String) -> bool:
	return points > 0 and rank(id) < Db.talents[id].max_rank and is_available(id)

func learn(id: String) -> bool:
	if not can_learn(id):
		return false
	points -= 1
	ranks[id] = rank(id) + 1
	Events.talents_changed.emit()
	return true

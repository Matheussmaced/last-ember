## Nível, experiência e atributos do herói (independentes da vila).
class_name PlayerStats
extends RefCounted

const ATTRIBUTES := ["strength", "vitality", "agility", "intelligence", "luck"]
const NAMES := {"strength": "Força", "vitality": "Vitalidade", "agility": "Agilidade", "intelligence": "Inteligência", "luck": "Sorte"}
const HELP := {"strength": "+2% dano dos heróis da vila", "vitality": "+12 vida", "agility": "+2% velocidade do explorador", "intelligence": "+1% XP e +1% dano das torres mágicas", "luck": "+3% chance de achar equipamento"}

var level := 1
var xp := 0
var attribute_points := 0
var attributes := {"strength": 1, "vitality": 1, "agility": 1, "intelligence": 1, "luck": 1}
var talents := TalentTree.new()

func xp_needed() -> int:
	return int(slow(level) * (60 + 34 * (level - 1) + 7.0 * pow(level - 1, 1.65)))

## 0.8: o começo segue igual; do nível 4 em diante sobe mais devagar, até 60% mais lento no 10.
static func slow(lv: int) -> float:
	return 1.0 + 0.6 * clampf((lv - 3) / 7.0, 0.0, 1.0)

func gain_xp(amount: int) -> void:
	xp += int(round(amount * (1.0 + talents.total("xp") + 0.01 * (attributes.intelligence - 1))))
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		attribute_points += 2
		talents.points += 1
		Events.level_up.emit(level)
	Events.stats_changed.emit()

func spend_attribute(a: String) -> bool:
	if attribute_points <= 0 or not attributes.has(a):
		return false
	attribute_points -= 1
	attributes[a] += 1
	Events.stats_changed.emit()
	return true

func max_hp() -> float:
	return (110.0 + 12.0 * (attributes.vitality - 1) + 6.0 * (level - 1) + talents.total("player_hp"))

func damage() -> float:
	return (13.0 + 2.0 * (attributes.strength - 1) + 0.8 * (level - 1)) * (1.0 + talents.total("player_dmg"))

func move_speed() -> float:
	return 3.6 * (1.0 + 0.02 * (attributes.agility - 1) + talents.total("move_speed"))

func attack_interval() -> float:
	return 0.55 / (1.0 + 0.02 * (attributes.agility - 1))

func crit_chance() -> float:
	return minf(0.6, 0.05 + 0.01 * (attributes.luck - 1) + talents.total("crit"))

func to_dict() -> Dictionary:
	return {"level": level, "xp": xp, "points": attribute_points, "attributes": attributes.duplicate(),
		"talents": talents.ranks.duplicate(), "talent_points": talents.points}

func from_dict(d: Dictionary) -> void:
	level = maxi(1, int(d.get("level", 1)))
	xp = maxi(0, int(d.get("xp", 0)))
	attribute_points = maxi(0, int(d.get("points", 0)))
	var a: Dictionary = d.get("attributes", {})
	for k in ATTRIBUTES:
		attributes[k] = maxi(1, int(a.get(k, 1)))
	talents.ranks = {}
	var t: Dictionary = d.get("talents", {})
	for id in t:
		if Db.talents.has(id):
			talents.ranks[id] = int(t[id])
	talents.points = maxi(0, int(d.get("talent_points", 0)))

## Equipamentos dos heróis: caem dos monstros e chegam ao fim do dia.
class_name Gear
extends RefCounted

const SLOTS := ["weapon", "armor", "charm"]
const SLOT_NAMES := {"weapon": "Arma", "armor": "Armadura", "charm": "Amuleto"}
## [nome, cor, força do bônus, preço de venda]
const RARITY := [["Comum", "d8d0c0", 0.10, 8], ["Raro", "6ab0ff", 0.18, 20], ["Épico", "c07af0", 0.30, 50], ["Lendário", "ffb040", 0.50, 150]]
const NAMES := {"weapon": ["Lâmina", "Arco", "Cajado", "Machado"], "armor": ["Gibão", "Cota", "Couraça", "Manto"], "charm": ["Anel", "Amuleto", "Pingente", "Talismã"]}
const SUFFIX := [["de Viagem", "Gasto"], ["de Ferro", "do Vigia"], ["Rúnico", "de Brasa"], ["da Aurora", "do Rei"]]
const STATS := {"dmg": "dano", "hp": "vida", "crit": "crítico", "haste": "ataque veloz", "speed": "movimento"}
const MAX_STORED := 40

## power desloca as chances para as raridades altas (onda atual, chefes).
static func roll(power: float) -> Dictionary:
	var r := randf() - minf(0.35, power * 0.008)
	var rarity := 3 if r < 0.01 else (2 if r < 0.08 else (1 if r < 0.3 else 0))
	var slot: String = SLOTS.pick_random()
	var stat: String = {"weapon": "dmg", "armor": "hp"}.get(slot, ["crit", "haste", "speed"].pick_random())
	return {"slot": slot, "rarity": rarity, "stat": stat, "name": "%s %s" % [NAMES[slot].pick_random(), SUFFIX[rarity].pick_random()]}

static func value(g: Dictionary) -> float:
	if g.is_empty():
		return 0.0
	var v: float = RARITY[int(g.rarity)][2]
	return v * 0.5 if g.stat in ["speed", "crit"] else v

static func text(g: Dictionary) -> String:
	return "+%d%% %s" % [roundi(value(g) * 100.0), STATS[g.stat]]

static func color(g: Dictionary) -> Color:
	return Color(RARITY[int(g.rarity)][1])

static func price(g: Dictionary) -> int:
	return RARITY[int(g.rarity)][3]

static func valid(g: Variant) -> bool:
	return g is Dictionary and g.get("slot", "") in SLOTS and g.has("rarity") and STATS.has(g.get("stat", ""))

## Guarda no baú da vila; cheio, vende o mais fraco.
static func store(g: Dictionary) -> void:
	Game.gear.append(g)
	if Game.gear.size() > MAX_STORED:
		var worst := 0
		for i in Game.gear.size():
			if int(Game.gear[i].rarity) < int(Game.gear[worst].rarity):
				worst = i
		Game.stock.add("gold", price(Game.gear[worst]))
		Game.gear.remove_at(worst)
	Events.gear_changed.emit()

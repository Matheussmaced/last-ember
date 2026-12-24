## Equipamentos dos heróis: caem dos monstros e chegam ao fim do dia.
## Cada herói tem oito encaixes; cada peça tem um tipo (com sprite próprio) e uma raridade.
class_name Gear
extends RefCounted

const SLOTS := ["helmet", "shoulders", "chest", "gloves", "weapon", "boots", "ring", "amulet"]
const SLOT_NAMES := {"helmet": "Elmo", "shoulders": "Ombreiras", "chest": "Peitoral", "gloves": "Luvas", "weapon": "Arma", "boots": "Botas", "ring": "Anel", "amulet": "Amuleto"}
## Peso de cada encaixe no bônus: arma e peitoral valem a peça inteira.
const WEIGHT := {"helmet": 0.6, "shoulders": 0.5, "chest": 1.0, "gloves": 0.6, "weapon": 1.0, "boots": 0.6, "ring": 0.6, "amulet": 0.7}
## Atributos que cada encaixe pode dar.
const SLOT_STATS := {"helmet": ["hp"], "shoulders": ["hp", "dmg"], "chest": ["hp"], "gloves": ["haste", "crit"], "weapon": ["dmg"], "boots": ["speed"], "ring": ["crit", "dmg"], "amulet": ["hp", "dmg", "haste"]}
## Tipos de peça por encaixe (cada tipo tem o seu desenho em assets/gear).
const KINDS := {"helmet": ["helm"], "shoulders": ["pauldron"], "chest": ["plate"], "gloves": ["gauntlet"], "weapon": ["sword", "axe", "bow", "staff"], "boots": ["boot"], "ring": ["ring"], "amulet": ["amulet"]}
const NAMES := {"helm": ["Elmo", "Capacete", "Morrião"], "pauldron": ["Ombreiras", "Espaldares"], "plate": ["Peitoral", "Couraça", "Cota"], "gauntlet": ["Manoplas", "Luvas"],
	"sword": ["Lâmina", "Espada"], "axe": ["Machado", "Machadinha"], "bow": ["Arco", "Arco Longo"], "staff": ["Cajado", "Bordão"], "boot": ["Botas", "Grevas"], "ring": ["Anel", "Aro"], "amulet": ["Amuleto", "Pingente", "Talismã"]}
## [nome, cor, força do bônus, preço de venda]
const RARITY := [["Comum", "d8d0c0", 0.10, 8], ["Raro", "6ab0ff", 0.18, 20], ["Épico", "c07af0", 0.30, 50], ["Lendário", "ffb040", 0.50, 150]]
const SUFFIX := [["de Viagem", "Gasto"], ["de Ferro", "do Vigia"], ["Rúnico", "de Brasa"], ["da Aurora", "do Rei"]]
const STATS := {"dmg": "dano", "hp": "vida", "crit": "crítico", "haste": "ataque veloz", "speed": "movimento"}
const MAX_STORED := 40
## Encaixes antigos (versões até 0.6.0) e o tipo de desenho que vira cada nome antigo.
const OLD_SLOTS := {"armor": "chest", "charm": "amulet"}
const OLD_KINDS := {"Lâmina": "sword", "Arco": "bow", "Cajado": "staff", "Machado": "axe", "Anel": "ring"}

## Chances base (0.8): Comum 83,6%, Raro 13%, Épico 3%, Lendário 0,4%. power (onda, chefes) multiplica as
## chances altas até 2,5x na onda 60. Garantia: depois de PITY peças sem Épico, a próxima é Épica.
const BASE_CHANCE := [0.004, 0.03, 0.13] ## lendário, épico, raro
const PITY := 60

static func roll(power: float, min_rarity := 0) -> Dictionary:
	var luck := 1.0 + clampf(power, 0.0, 60.0) / 40.0
	var r := randf()
	var rarity := 3 if r < BASE_CHANCE[0] * luck else (2 if r < BASE_CHANCE[1] * luck else (1 if r < BASE_CHANCE[2] * luck else 0))
	rarity = maxi(rarity, min_rarity)
	if rarity >= 2:
		Game.gear_pity = 0
	else:
		Game.gear_pity += 1
		if Game.gear_pity >= PITY:
			Game.gear_pity = 0
			rarity = 2
	var slot: String = SLOTS.pick_random()
	var kind: String = KINDS[slot].pick_random()
	var stat: String = SLOT_STATS[slot].pick_random()
	return {"slot": slot, "kind": kind, "rarity": rarity, "stat": stat, "name": "%s %s" % [NAMES[kind].pick_random(), SUFFIX[rarity].pick_random()]}

static func value(g: Dictionary) -> float:
	if g.is_empty():
		return 0.0
	var v: float = RARITY[int(g.rarity)][2] * float(WEIGHT.get(g.slot, 1.0))
	return v * 0.5 if g.stat in ["speed", "crit"] else v

static func text(g: Dictionary) -> String:
	return "+%d%% %s" % [roundi(value(g) * 100.0), STATS[g.stat]]

static func color(g: Dictionary) -> Color:
	return Color(RARITY[int(g.rarity)][1])

static func price(g: Dictionary) -> int:
	return roundi(RARITY[int(g.rarity)][3] * (0.6 + 0.4 * float(WEIGHT.get(g.slot, 1.0))))

## Sprite da peça (tipo + raridade).
static func icon(g: Dictionary) -> Texture2D:
	return Db.tex("gear/%s_%d" % [g.get("kind", KINDS[g.slot][0]), int(g.rarity)])

## Desenho do encaixe vazio: o tipo base, que a tela mostra apagado.
static func empty_icon(slot: String) -> Texture2D:
	return Db.tex("gear/%s_0" % KINDS[slot][0])

## Converte peças de saves antigos e devolve {} se não der para usar.
static func fix(g: Variant) -> Dictionary:
	if not g is Dictionary:
		return {}
	var out: Dictionary = g.duplicate()
	out.slot = OLD_SLOTS.get(out.get("slot", ""), out.get("slot", ""))
	if not out.slot in SLOTS or not out.has("rarity") or not STATS.has(out.get("stat", "")) or not out.has("name"):
		return {}
	out.rarity = clampi(int(out.rarity), 0, RARITY.size() - 1)
	if not out.stat in SLOT_STATS[out.slot]:
		out.stat = SLOT_STATS[out.slot][0]
	if not out.get("kind", "") in KINDS[out.slot]:
		var k: String = OLD_KINDS.get(str(out.name).get_slice(" ", 0), "")
		out.kind = k if k in KINDS[out.slot] else KINDS[out.slot][0]
	return out

static func valid(g: Variant) -> bool:
	return not fix(g).is_empty()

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

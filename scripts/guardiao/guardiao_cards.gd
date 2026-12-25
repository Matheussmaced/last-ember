## Cartas e poderes do Guardião da Brasa: dados das cartas novas, raridades, desbloqueio por estrelas,
## o baralho que o jogador leva para a partida e os poderes ativos escolhidos (com níveis pagos em brasas).
## Tudo que é salvo fica em GuardiaoData.progress.baralho = {deck: [...], powers: [...], lv: {poder: nível}}.
class_name GuardiaoCards
extends RefCounted

const RARITY := {
	"comum": {"name": "Comum", "color": "d8ccb4", "order": 0},
	"rara": {"name": "Rara", "color": "5cb8ff", "order": 1},
	"epica": {"name": "Épica", "color": "c88aff", "order": 2},
	"lendaria": {"name": "Lendária", "color": "ffb43a", "order": 3},
}
const DECK_MAX := 8 ## cartas no baralho da partida
const DECK_MIN := 5
const RARITY_MAX := {"epica": 3, "lendaria": 1} ## limite por raridade no baralho

## As 6 cartas antigas (dados em GuardiaoData.CARDS): [raridade, estrelas para abrir].
const BASE := {"flechas": ["comum", 0], "rio": ["rara", 0], "furia_torres": ["comum", 0], "gelo": ["comum", 0],
	"bencao": ["rara", 0], "reparo": ["comum", 0]}

## Cartas novas. aim: "" (sem mira), "area" (qualquer ponto), "road" (na estrada), "tower" (numa torre).
## stars: estrelas somadas em todas as fases para abrir a carta (o progresso, nunca dinheiro).
const NEW := {
	"raizes": {"name": "Raízes", "short": "Raízes", "cost": 2, "rarity": "comum", "stars": 0, "aim": "area", "radius": 2.5,
		"text": "Raízes brotam na área por 4 s: monstros do chão que passam ficam presos 1,5 s (chefes só ficam lentos). Ótimo contra Velozes."},
	"sobrecarga": {"name": "Sobrecarga", "short": "Sobrecarga", "cost": 1, "rarity": "comum", "stars": 0, "aim": "tower", "radius": 1.0,
		"text": "Escolha uma torre: recarrega na hora e atira 2x mais rápido por 10 s."},
	"saque": {"name": "Saque Rápido", "short": "Saque", "cost": 1, "rarity": "comum", "stars": 1, "aim": "",
		"text": "Ouro na hora: 50 + 8 por onda. A Brasa paga com 1 vida (precisa ter mais de 1)."},
	"chuva_brasas": {"name": "Chuva de Brasas", "short": "Brasas", "cost": 3, "rarity": "rara", "stars": 1, "aim": "area", "radius": 2.8,
		"text": "Brasas caem na área por 5 s e queimam quem estiver nela, até voadores (15 + 4 por onda a cada segundo)."},
	"marca": {"name": "Marca do Caçador", "short": "Marca", "cost": 2, "rarity": "rara", "stars": 2, "aim": "area", "radius": 2.5,
		"text": "Marca os monstros da área por 8 s: recebem 35% a mais de dano de tudo. Junte com Balista contra Blindados."},
	"meteoro": {"name": "Meteoro", "short": "Meteoro", "cost": 4, "rarity": "epica", "stars": 2, "aim": "area", "radius": 2.2,
		"text": "Um meteoro cai depois de 0,8 s: 70 + 16 por onda de dano mágico na área e atordoa por 1 s."},
	"muralha": {"name": "Muralha", "short": "Muralha", "cost": 3, "rarity": "rara", "stars": 3, "aim": "road", "radius": 1.2,
		"text": "Ergue uma barricada na estrada por 12 s. Os monstros do chão param e batem nela até cair. Voadores passam por cima."},
	"pergaminho": {"name": "Pergaminho", "short": "Pergaminho", "cost": 1, "rarity": "comum", "stars": 4, "aim": "",
		"text": "Compra 2 cartas do baralho (a mão guarda até 4)."},
	"portal": {"name": "Portal Arcano", "short": "Portal", "cost": 3, "rarity": "epica", "stars": 5, "aim": "area", "radius": 1.6,
		"text": "Abre um portal por 6 s: cada monstro que entra é jogado 8 casas para trás na estrada (chefes não)."},
	"guardioes": {"name": "Chamado da Guarda", "short": "Guarda", "cost": 4, "rarity": "epica", "stars": 6, "aim": "road", "radius": 1.5,
		"text": "Três guardiões seguram a estrada por 15 s: cada um barra até 2 monstros do chão e luta (o arqueiro acerta voadores)."},
	"eco": {"name": "Eco", "short": "Eco", "cost": 2, "rarity": "epica", "stars": 8, "aim": "",
		"text": "Repete a última carta jogada, de graça e no mesmo lugar. Não repete o Pacto de Cinzas."},
	"escudo": {"name": "Escudo da Brasa", "short": "Escudo", "cost": 3, "rarity": "rara", "stars": 9, "aim": "",
		"text": "Por 10 s, monstros que chegam não apagam a Brasa (chefes apagam metade)."},
	"forja": {"name": "Forja Ardente", "short": "Forja", "cost": 4, "rarity": "epica", "stars": 10, "aim": "",
		"text": "Por 10 s todas as torres atacam como se tivessem um nível a mais (até o 4)."},
	"pacto": {"name": "Pacto de Cinzas", "short": "Pacto", "cost": 3, "rarity": "lendaria", "stars": 12, "aim": "",
		"text": "Gasta TODOS os cristais (mínimo 3). Cada cristal: 15 + 5 por onda de dano em todos os monstros e +8% de dano das torres por 10 s."},
	"tempestade": {"name": "Tempestade", "short": "Tempestade", "cost": 5, "rarity": "lendaria", "stars": 16, "aim": "",
		"text": "Por 6 s, raios caem sobre monstros ao acaso: 45 + 9 por onda de dano mágico, um a cada 0,35 s."},
}
## Ordem na tela do arsenal: as antigas primeiro, depois as novas pela estrela que pedem.
const ORDER := ["flechas", "furia_torres", "gelo", "reparo", "rio", "bencao", "raizes", "sobrecarga", "saque", "chuva_brasas",
	"marca", "meteoro", "muralha", "pergaminho", "portal", "guardioes", "eco", "escudo", "forja", "pacto", "tempestade"]
const DEFAULT_DECK := ["flechas", "rio", "furia_torres", "gelo", "bencao", "reparo", "raizes", "sobrecarga"]

## Poderes ativos: recarga por nível, efeito que cresce 30% por nível. Teclas Z, X e C na partida.
const POWERS := {
	"fogo": {"name": "Fogo da Brasa", "short": "Fogo", "aim": "area", "radius": 2.4, "cd": [70.0, 60.0, 50.0], "stars": 0,
		"text": "Três bolas de fogo caem na área, cada uma com %d de dano mágico (mais 9 por onda)."},
	"inverno": {"name": "Sopro do Inverno", "short": "Inverno", "aim": "area", "radius": 3.0, "cd": [75.0, 65.0, 55.0], "stars": 0,
		"text": "Congela os monstros da área por %.1f s (chefes ficam 60%% mais lentos)."},
	"raio": {"name": "Lança de Luz", "short": "Lança", "aim": "area", "radius": 1.4, "cd": [45.0, 40.0, 35.0], "stars": 0,
		"text": "Um feixe de luz atinge o monstro mais forte da área: %d de dano mágico (mais 25 por onda). Precisa de um alvo."},
	"grito": {"name": "Grito da Brasa", "short": "Grito", "aim": "", "cd": [80.0, 70.0, 60.0], "stars": 3,
		"text": "Monstros a até 7 casas da Brasa voltam %d casas e ficam atordoados (chefes só voltam)."},
	"milicia": {"name": "Milícia", "short": "Milícia", "aim": "road", "radius": 1.3, "cd": [70.0, 60.0, 50.0], "stars": 6,
		"text": "%d milicianos seguram um ponto da estrada por 12 s e lutam."},
	"martelo": {"name": "Martelo do Rei", "short": "Martelo", "aim": "", "cd": [75.0, 65.0, 55.0], "stars": 9,
		"text": "Todas as torres recarregam na hora e atiram 50%% mais rápido por %d s."},
}
const POWER_ORDER := ["fogo", "inverno", "raio", "grito", "milicia", "martelo"]
const POWER_UP := [0, 6, 14] ## brasas para chegar ao nível 2 e ao 3
const POWER_KEYS := ["Z", "X", "C"]
const THIRD_SLOT := 12 ## estrelas para abrir o terceiro espaço de poder

## Só para o robô de equilíbrio: impõe baralho, poderes e níveis sem mexer no salvamento.
static var force := {}
static var _cache := {}

# ---------- cartas ----------
## Dados completos de qualquer carta (antiga ou nova): name, cost, text, side, rarity, short, aim, radius, stars.
static func card(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var c: Dictionary
	if NEW.has(id):
		c = NEW[id].duplicate()
	else:
		c = GuardiaoData.CARDS.get(id, {"name": id, "cost": 1, "text": ""}).duplicate()
		var b: Array = BASE.get(id, ["comum", 0])
		c.rarity = b[0]
		c.stars = b[1]
		c.aim = ""
		c.short = VersusCard.SHORT.get(id, String(c.name))
	c.side = "defend"
	_cache[id] = c
	return c

static func all_ids() -> Array:
	return ORDER

static func needs_aim(id: String) -> String:
	return String(card(id).get("aim", ""))

## Custo em cristais agora (o Pacto gasta todos, no mínimo 3).
static func cost(g: Guardiao, id: String) -> int:
	if id == "pacto" and g != null:
		return maxi(3, g.crystals)
	return int(card(id).cost)

## Estrelas somadas em todas as fases e dificuldades.
static func total_stars() -> int:
	var n := 0
	var st: Dictionary = GuardiaoData.progress.get("stars", {})
	for k in st:
		n += int(st[k])
	return n

static func unlocked(id: String) -> bool:
	return total_stars() >= int(card(id).get("stars", 0))

static func _saved() -> Dictionary:
	if not GuardiaoData.progress.has("baralho") or not (GuardiaoData.progress.baralho is Dictionary):
		GuardiaoData.progress["baralho"] = {}
	return GuardiaoData.progress.baralho

## Baralho válido: só cartas abertas, sem repetir, até DECK_MAX; completa até o mínimo se faltar.
static func deck() -> Array:
	var raw: Array = force.get("deck", []) if force.has("deck") else _saved().get("deck", DEFAULT_DECK)
	var out: Array = []
	for id in raw:
		if (NEW.has(id) or BASE.has(id)) and not out.has(id) and (force.has("deck") or unlocked(id)) and out.size() < DECK_MAX:
			out.append(id)
	for id in DEFAULT_DECK + ORDER:
		if out.size() >= DECK_MIN:
			break
		if not out.has(id) and unlocked(id):
			out.append(id)
	return out

static func in_deck(id: String) -> bool:
	return deck().has(id)

static func rarity_count(list: Array, r: String) -> int:
	return list.filter(func(x): return card(x).rarity == r).size()

## Por que não dá para pôr/tirar a carta do baralho ("" = pode).
static func toggle_block(id: String) -> String:
	var d := deck()
	if d.has(id):
		return "O baralho precisa de pelo menos %d cartas." % DECK_MIN if d.size() <= DECK_MIN else ""
	if not unlocked(id):
		return "Trancada: precisa de %d estrelas (você tem %d)." % [int(card(id).stars), total_stars()]
	if d.size() >= DECK_MAX:
		return "Baralho cheio (%d cartas). Tire uma antes." % DECK_MAX
	var r: String = card(id).rarity
	if RARITY_MAX.has(r) and rarity_count(d, r) >= int(RARITY_MAX[r]):
		return "Limite de cartas %s no baralho: %d." % [String(RARITY[r].name).to_lower() + "s", int(RARITY_MAX[r])]
	return ""

static func toggle(id: String) -> bool:
	if toggle_block(id) != "":
		return false
	var d := deck()
	if d.has(id):
		d.erase(id)
	else:
		d.append(id)
	_saved()["deck"] = d
	GuardiaoData.save_progress()
	return true

# ---------- poderes ----------
static func power_unlocked(id: String) -> bool:
	return total_stars() >= int(POWERS[id].stars)

static func slots() -> int:
	return 3 if total_stars() >= THIRD_SLOT else 2

static func power_level(id: String) -> int:
	if force.has("lv"):
		return int(force.lv.get(id, 1))
	return clampi(int(_saved().get("lv", {}).get(id, 1)), 1, POWER_UP.size())

## Poderes escolhidos para a partida (válidos e abertos, até o número de espaços).
static func loadout() -> Array:
	var raw: Array = force.get("powers", []) if force.has("powers") else _saved().get("powers", ["fogo", "inverno"])
	var out: Array = []
	for id in raw:
		if POWERS.has(id) and not out.has(id) and (force.has("powers") or power_unlocked(id)) and out.size() < (3 if force.has("powers") else slots()):
			out.append(id)
	return out

static func power_block(id: String) -> String:
	var l := loadout()
	if l.has(id):
		return ""
	if not power_unlocked(id):
		return "Trancado: precisa de %d estrelas (você tem %d)." % [int(POWERS[id].stars), total_stars()]
	if l.size() >= slots():
		return "Espaços cheios (%d). Deixe um poder antes.%s" % [slots(), "" if slots() >= 3 else " O terceiro espaço abre com %d estrelas." % THIRD_SLOT]
	return ""

static func toggle_power(id: String) -> bool:
	if power_block(id) != "":
		return false
	var l := loadout()
	if l.has(id):
		l.erase(id)
	else:
		l.append(id)
	_saved()["powers"] = l
	GuardiaoData.save_progress()
	return true

## Brasas para o próximo nível (0 = já no máximo).
static func power_up_cost(id: String) -> int:
	var lv := power_level(id)
	return 0 if lv >= POWER_UP.size() else int(POWER_UP[lv])

static func buy_power_level(id: String) -> bool:
	var c := power_up_cost(id)
	if c <= 0 or not power_unlocked(id) or int(GuardiaoData.progress.brasas) < c:
		return false
	GuardiaoData.progress.brasas = int(GuardiaoData.progress.brasas) - c
	var lv: Dictionary = _saved().get("lv", {})
	lv[id] = power_level(id) + 1
	_saved()["lv"] = lv
	GuardiaoData.save_progress()
	return true

static func power_mult(lv: int) -> float:
	return 1.0 + 0.3 * (lv - 1)

static func power_cd(id: String, lv: int) -> float:
	var cds: Array = POWERS[id].cd
	return float(cds[clampi(lv - 1, 0, cds.size() - 1)])

## Números do poder num nível (para o texto e para o efeito).
static func power_value(id: String, lv: int) -> float:
	match id:
		"fogo": return 40.0 * power_mult(lv)
		"inverno": return 2.0 + 0.5 * lv
		"raio": return 120.0 * power_mult(lv)
		"grito": return 4.0 + lv
		"milicia": return 1.0 + lv
		"martelo": return 4.0 + lv
	return 0.0

static func power_text(id: String, lv: int) -> String:
	var p: Dictionary = POWERS[id]
	var v := power_value(id, lv)
	var body := String(p.text) % (v if id == "inverno" else int(v))
	return "%s\nRecarga: %d s de onda" % [body, int(power_cd(id, lv))]

## Resumo curto do poder num nível (para a linha "próximo nível").
static func power_short(id: String, lv: int) -> String:
	var v := power_value(id, lv)
	var s := ""
	match id:
		"fogo": s = "%d de dano por bola" % int(v)
		"inverno": s = "congela %.1f s" % v
		"raio": s = "%d de dano" % int(v)
		"grito": s = "volta %d casas" % int(v)
		"milicia": s = "%d milicianos" % int(v)
		"martelo": s = "%d s mais rápido" % int(v)
	return "%s · recarga %d s" % [s, int(power_cd(id, lv))]

## Mapas e mundos do "Guardião da Brasa": 20 regiões em 5 mundos, cada uma com bioma, traçado de estrada,
## zonas onde não se constrói (água, lava, ruínas, túmulos, cristais), altares que fortalecem a torre posta
## em cima, clima que muda as regras e os monstros próprios do lugar.
## As três primeiras (vale, passo, dunas) são as regiões originais: ids e ordem não mudam (o progresso salvo vale).
class_name GuardiaoMaps
extends RefCounted

const T := MapGenerator.T

## Mundos do mapa de mundo, na ordem de desbloqueio. "art" vazio = ilha desenhada à mão (mundo 1).
const WORLDS := [
	{"name": "Reino da Brasa", "sub": "Vale, montanha e deserto", "art": "res://assets/guardiao/world_map.png", "maps": ["vale", "passo", "dunas"]},
	{"name": "Ermos Verdes", "sub": "Florestas, brejos e rios", "art": "res://assets/guardiao/world_2.png", "maps": ["bosque", "brejo", "teia", "cachoeira"]},
	{"name": "Montanhas de Ferro", "sub": "Minas, gargantas e geleiras", "art": "res://assets/guardiao/world_3.png", "maps": ["mina", "garganta", "geleira", "fortaleza"]},
	{"name": "Terras Profanas", "sub": "Túmulos, cinzas e lava", "art": "res://assets/guardiao/world_4.png", "maps": ["cemiterio", "cinzas", "lava", "catedral"]},
	{"name": "Coração de Cristal", "sub": "O caminho até o Rei Cinzento", "art": "res://assets/guardiao/world_5.png", "maps": ["cristais", "espelho", "vidro", "portoes", "trono"]},
]

## Clima: muda uma regra da fase e aparece na tela (chuva, neblina, neve na estrada, calor, noite, vento).
const MODS := {
	"chuva": {"name": "Chuva", "text": "O Fogo queima 40% menos; o Gelo deixa 10% mais lento."},
	"neblina": {"name": "Neblina", "text": "Torres enxergam 15% menos longe (Magos não perdem alcance)."},
	"gelo": {"name": "Estrada congelada", "text": "Monstros no chão escorregam 15% mais rápido."},
	"calor": {"name": "Calor", "text": "O Gelo deixa 30% menos lento; o Fogo causa 20% mais dano."},
	"noite": {"name": "Noite", "text": "Torres físicas enxergam 10% menos longe; Gelo, Fogo e Magos não sentem."},
	"ventania": {"name": "Ventania", "text": "Arqueiros e Balista: +0,6 de alcance. Voadores voam 20% mais devagar contra o vento."},
}

## Altares: casas 2x2 marcadas no chão. A torre construída exatamente em cima ganha o bônus.
const ALTARS := {
	"chama": {"name": "Altar da Chama", "text": "+30% de dano", "color": "ff7a3a"},
	"vento": {"name": "Altar do Vento", "text": "+1 de alcance", "color": "7ae8a8"},
	"tempo": {"name": "Altar do Tempo", "text": "atira 20% mais rápido", "color": "8ab4ff"},
}

# ---------- monstros comuns por bioma: [id, primeira onda, peso] ----------
const POOL_FOREST := [["goblin", 1, 3.0], ["wolf", 2, 2.5], ["spider", 4, 2.0], ["bat", 5, 1.2], ["orc", 6, 2.0], ["dark_archer", 7, 1.2],
	["barbarian", 9, 1.5], ["dark_mage", 11, 1.0], ["golem", 12, 0.8]]
const POOL_MARSH := [["goblin", 1, 2.0], ["zombie", 2, 2.5], ["slime", 3, 2.0], ["spider", 5, 1.2], ["bat", 5, 1.2], ["skeleton", 6, 1.5],
	["orc", 8, 1.5], ["dark_mage", 9, 1.2], ["spectral", 12, 1.0]]
const POOL_ROCK := [["goblin", 1, 2.5], ["skeleton", 2, 2.0], ["wolf", 3, 1.5], ["orc", 4, 2.0], ["dark_archer", 6, 1.2], ["bat", 6, 1.0],
	["barbarian", 8, 1.5], ["golem", 9, 1.5], ["spectral", 12, 1.0]]
const POOL_SNOW := [["wolf", 1, 3.0], ["goblin", 1, 1.5], ["skeleton", 2, 2.0], ["bat", 4, 1.2], ["orc", 6, 1.5], ["barbarian", 9, 1.0],
	["spectral", 9, 1.5], ["golem", 10, 1.2]]
const POOL_ASH := [["skeleton", 1, 3.0], ["zombie", 1, 2.0], ["bat", 3, 1.5], ["dark_archer", 4, 1.5], ["orc", 5, 1.5], ["dark_mage", 6, 1.5],
	["spectral", 7, 1.5], ["demon", 11, 1.0], ["golem", 12, 1.0]]
const POOL_SAND := [["goblin", 1, 2.5], ["spider", 2, 2.0], ["wolf", 3, 1.5], ["skeleton", 4, 1.5], ["bat", 4, 1.5], ["barbarian", 7, 1.5],
	["dark_mage", 9, 1.0], ["golem", 11, 1.0], ["demon", 12, 1.0]]
const POOL_CRYSTAL := [["goblin", 1, 2.0], ["skeleton", 1, 2.0], ["spider", 3, 1.5], ["bat", 4, 1.2], ["orc", 5, 1.5], ["dark_mage", 6, 1.5],
	["golem", 8, 1.5], ["spectral", 9, 1.5], ["demon", 11, 1.2]]

const TREES_GRASS := ["oak_0", "oak_1", "oak_2", "pine_0", "shrub"]
const TREES_FOREST := ["oak_0", "oak_1", "oak_2", "pine_0", "pine_1"]
const TREES_DARK := ["dark_0", "dark_1", "dead_0", "pine_1"]
const TREES_DEAD := ["dead_0", "dead_1", "dark_0", "dark_1"]
const TREES_SNOW := ["snowpine_0", "snowpine_1"]
const TREES_SAND := ["palm", "cactus"]

const MAPS := [
	# ================= Mundo 1: Reino da Brasa (as regiões originais) =================
	{"id": "vale", "world": 0, "biome": "Campos verdes", "name": "Vale das Cinzas", "tile": T.GRASS, "boss": "black_knight", "reward": 10, "hp": 0.62, "late": 3,
		"story": "O Rei Cinzento apagou as fogueiras do reino. Resta uma brasa, guardada no fundo deste vale. Os batedores dele já descem a estrada.",
		"routes": [[Vector2i(6, -2), Vector2i(6, 8), Vector2i(27, 8), Vector2i(27, 17), Vector2i(6, 17), Vector2i(6, 26), Vector2i(27, 26), Vector2i(27, 30)]],
		"core": Vector2i(27, 30), "water": [Rect2i(13, 11, 6, 3), Rect2i(1, 29, 3, 3)], "rocks": [Vector2i(16, 4), Vector2i(31, 12), Vector2i(12, 21), Vector2i(20, 31)],
		"trees": ["oak_0", "oak_1", "oak_2", "pine_0", "shrub"], "decor": ["flowers", "fern", "mushroom", "rock_0"]},
	{"id": "passo", "world": 0, "biome": "Neve", "name": "Passo Gelado", "tile": T.SNOW, "boss": "frost_titan", "reward": 15, "hp": 0.8, "late": 1,
		"story": "A brasa atravessa a montanha. Duas trilhas descem do gelo e se juntam no passo: o exército vem pelas duas.",
		"routes": [[Vector2i(5, -2), Vector2i(5, 10), Vector2i(16, 10), Vector2i(16, 19), Vector2i(27, 19), Vector2i(27, 27), Vector2i(8, 27), Vector2i(8, 31)],
			[Vector2i(28, -2), Vector2i(28, 10), Vector2i(16, 10), Vector2i(16, 19), Vector2i(27, 19), Vector2i(27, 27), Vector2i(8, 27), Vector2i(8, 31)]],
		"core": Vector2i(8, 31), "water": [Rect2i(1, 15, 5, 4), Rect2i(20, 2, 4, 3)], "rocks": [Vector2i(11, 4), Vector2i(22, 14), Vector2i(4, 22), Vector2i(31, 31)],
		"trees": ["snowpine_0", "snowpine_1"], "decor": ["snowrock"]},
	{"id": "dunas", "world": 0, "biome": "Deserto", "name": "Dunas do Rei", "tile": T.SAND, "boss": "dragon", "reward": 22, "hp": 0.9,
		"story": "No deserto a estrada dá voltas em torno do último oásis. Os dragões do rei não seguem estrada nenhuma: voam direto para a brasa.",
		"routes": [[Vector2i(-2, 3), Vector2i(30, 3), Vector2i(30, 30), Vector2i(4, 30), Vector2i(4, 11), Vector2i(22, 11), Vector2i(22, 22), Vector2i(12, 22), Vector2i(12, 16), Vector2i(17, 16)]],
		"core": Vector2i(17, 16), "water": [Rect2i(14, 18, 3, 2)], "rocks": [Vector2i(17, 7), Vector2i(26, 18), Vector2i(8, 25)],
		"trees": ["palm", "cactus"], "decor": ["sandrock", "bones"]},

	# ================= Mundo 2: Ermos Verdes =================
	{"id": "bosque", "world": 1, "biome": "Floresta", "name": "Bosque dos Anciões", "tile": T.FOREST, "boss": "ancient_ent", "reward": 26, "hp": 0.62, "late": 2, "gold": 1.4,
		"story": "Do outro lado do mar, a brasa chega a uma floresta velha. O Ente que o rei corrompeu manda duas colunas pelo bosque.",
		"routes": [[Vector2i(-2, 5), Vector2i(27, 5), Vector2i(27, 17), Vector2i(17, 17)],
			[Vector2i(12, 35), Vector2i(12, 29), Vector2i(28, 29), Vector2i(28, 22), Vector2i(17, 22), Vector2i(17, 17)]],
		"core": Vector2i(17, 17), "water": [Rect2i(1, 11, 4, 5)], "rocks": [Vector2i(13, 2), Vector2i(31, 24), Vector2i(4, 30)],
		"patches": [[Rect2i(8, 8, 14, 7), T.GRASS], [Rect2i(2, 18, 10, 9), T.GRASS]],
		"altars": [[Vector2i(11, 11), "chama"], [Vector2i(21, 19), "vento"]],
		"pool": POOL_FOREST, "foes": {"xama": 6, "tambor": 10},
		"trees": TREES_FOREST, "decor": ["fern", "mushroom", "flowers", "shrub"], "rock": "rock_1"},
	{"id": "brejo", "world": 1, "biome": "Pântano", "name": "Brejo das Brumas", "tile": T.MARSH, "boss": "slime_king", "reward": 28, "hp": 0.8, "mods": ["neblina"],
		"story": "A estrada vira passarela de tábuas sobre o brejo. Na névoa as torres enxergam pouco, e os xamãs remendam os feridos.",
		"routes": [[Vector2i(-2, 29), Vector2i(7, 29), Vector2i(7, 5), Vector2i(17, 5), Vector2i(17, 26), Vector2i(27, 26), Vector2i(27, 8), Vector2i(23, 8)]],
		"core": Vector2i(23, 8), "water": [Rect2i(10, 14, 14, 3), Rect2i(25, 17, 8, 3), Rect2i(1, 9, 3, 6), Rect2i(10, 29, 6, 3)],
		"rocks": [Vector2i(12, 2), Vector2i(31, 30), Vector2i(2, 20)],
		"zones": [["marsh", Rect2i(11, 20, 3, 3)], ["marsh", Rect2i(20, 30, 4, 3)]],
		"altars": [[Vector2i(11, 8), "tempo"]],
		"pool": POOL_MARSH, "foes": {"xama": 4, "ninhada": 9},
		"trees": ["dark_0", "dark_1", "oak_2", "dead_1"], "decor": ["mushroom", "fern", "shrub"], "rock": "rock_1"},
	{"id": "teia", "world": 1, "biome": "Floresta escura", "name": "Ninho da Teia", "tile": T.FOREST, "boss": "spider_queen", "reward": 30, "hp": 0.7, "late": 2, "gold": 1.15,
		"story": "A estrada do ninho se divide em duas em volta da clareira dos ovos. As aranhas se enterram e voltam à tona mais adiante.",
		"routes": [[Vector2i(16, -2), Vector2i(16, 6), Vector2i(6, 6), Vector2i(6, 21), Vector2i(16, 21), Vector2i(16, 30)],
			[Vector2i(16, -2), Vector2i(16, 6), Vector2i(26, 6), Vector2i(26, 21), Vector2i(16, 21), Vector2i(16, 30)]],
		"core": Vector2i(16, 30), "water": [Rect2i(29, 27, 4, 4)], "rocks": [Vector2i(2, 2), Vector2i(31, 13), Vector2i(3, 28)],
		"zones": [["graves", Rect2i(14, 12, 5, 3)]],
		"patches": [[Rect2i(0, 0, 34, 34), T.MARSH], [Rect2i(9, 9, 15, 10), T.FOREST]],
		"altars": [[Vector2i(10, 15), "chama"], [Vector2i(21, 15), "chama"]],
		"pool": POOL_FOREST, "foes": {"ninhada": 4, "cavador": 7},
		"trees": TREES_DARK, "decor": ["bones", "mushroom", "fern"], "rock": "rock_1"},
	{"id": "cachoeira", "world": 1, "biome": "Campos e rio", "name": "Cachoeira Rasa", "tile": T.GRASS, "boss": "hydra", "reward": 32, "hp": 0.9, "mods": ["chuva"],
		"story": "Um rio corta o vale e a estrada o cruza por quatro pontes. Chove sem parar: as torres de fogo mal acendem.",
		"routes": [[Vector2i(-2, 4), Vector2i(29, 4), Vector2i(29, 13), Vector2i(4, 13), Vector2i(4, 22), Vector2i(29, 22), Vector2i(29, 30), Vector2i(10, 30)]],
		"core": Vector2i(10, 30), "water": [Rect2i(16, 0, 3, 34)], "rocks": [Vector2i(9, 8), Vector2i(23, 17), Vector2i(1, 30)],
		"altars": [[Vector2i(9, 17), "tempo"], [Vector2i(22, 7), "vento"]],
		"pool": POOL_MARSH, "foes": {"rasante": 6, "xama": 8, "tambor": 11},
		"trees": TREES_GRASS, "decor": ["flowers", "fern", "rock_0"], "rock": "rock_1"},

	# ================= Mundo 3: Montanhas de Ferro =================
	{"id": "mina", "world": 2, "biome": "Rocha", "name": "Mina Abandonada", "tile": T.ROCK, "boss": "elder_golem", "reward": 34, "hp": 0.56, "late": 2, "gold": 1.25,
		"story": "Duas galerias da mina se cruzam no pátio. Os sapadores goblins explodem as torres que ficam no caminho deles.",
		"routes": [[Vector2i(-2, 8), Vector2i(25, 8), Vector2i(25, 28), Vector2i(16, 28)],
			[Vector2i(8, -2), Vector2i(8, 20), Vector2i(16, 20), Vector2i(16, 28)]],
		"core": Vector2i(16, 28), "water": [], "rocks": [Vector2i(3, 30), Vector2i(31, 3), Vector2i(20, 2), Vector2i(30, 21)],
		"zones": [["ruin", Rect2i(28, 11, 4, 4)], ["ruin", Rect2i(1, 24, 4, 3)], ["ruin", Rect2i(12, 12, 3, 3)]],
		"patches": [[Rect2i(17, 10, 7, 16), T.PATH]],
		"altars": [[Vector2i(11, 23), "tempo"], [Vector2i(19, 14), "chama"]],
		"pool": POOL_ROCK, "foes": {"cavador": 6, "sapador": 8},
		"trees": ["pine_0", "pine_1", "dead_0"], "decor": ["rock_0", "rubble_1", "rubble_2"], "rock": "rock_1"},
	{"id": "garganta", "world": 2, "biome": "Rocha e neve", "name": "Garganta do Vento", "tile": T.ROCK, "boss": "dragon", "reward": 36, "hp": 0.62, "late": 1, "gold": 1.3, "mods": ["ventania"],
		"story": "A estrada dá a volta inteira na garganta. Os morcegos rasantes não dão volta nenhuma: cortam o céu em linha reta.",
		"routes": [[Vector2i(3, -2), Vector2i(3, 29), Vector2i(30, 29), Vector2i(30, 4), Vector2i(16, 4), Vector2i(16, 15)]],
		"core": Vector2i(16, 15), "water": [Rect2i(22, 12, 4, 3)], "rocks": [Vector2i(9, 9), Vector2i(24, 22), Vector2i(10, 24)],
		"zones": [["ruin", Rect2i(6, 15, 3, 4)]],
		"patches": [[Rect2i(0, 0, 34, 10), T.SNOW]],
		"altars": [[Vector2i(20, 8), "vento"], [Vector2i(10, 19), "tempo"]],
		"pool": POOL_ROCK, "foes": {"rasante": 3, "tambor": 8, "sapador": 11},
		"trees": ["pine_0", "pine_1", "snowpine_0"], "decor": ["rock_0", "snowrock"], "rock": "rock_1"},
	{"id": "geleira", "world": 2, "biome": "Geleira", "name": "Geleira Partida", "tile": T.SNOW, "boss": "frost_titan", "reward": 38, "hp": 0.62, "late": 2, "gold": 1.35, "mods": ["gelo"],
		"story": "Três trilhas de gelo descem para a mesma fenda. Na estrada congelada os monstros escorregam mais depressa.",
		"routes": [[Vector2i(-2, 5), Vector2i(20, 5), Vector2i(20, 14), Vector2i(26, 14), Vector2i(26, 26)],
			[Vector2i(-2, 22), Vector2i(8, 22), Vector2i(8, 30), Vector2i(26, 30), Vector2i(26, 26)],
			[Vector2i(35, 19), Vector2i(26, 19), Vector2i(26, 26)]],
		"core": Vector2i(26, 26), "water": [Rect2i(11, 10, 4, 7), Rect2i(30, 2, 3, 5)], "rocks": [Vector2i(3, 12), Vector2i(16, 25), Vector2i(31, 31)],
		"altars": [[Vector2i(14, 19), "chama"], [Vector2i(22, 8), "tempo"]],
		"pool": POOL_SNOW, "foes": {"tambor": 6, "cristal": 9},
		"trees": TREES_SNOW, "decor": ["snowrock", "snowberry"], "rock": "snowrock"},
	{"id": "fortaleza", "world": 2, "biome": "Ruínas", "name": "Fortaleza Cinzenta", "tile": T.ROCK, "boss": "black_knight", "reward": 40, "hp": 0.85, "mods": ["noite"],
		"story": "Dois portões, uma noite sem lua. As tropas entram por ambos e se juntam no pátio. O Cavaleiro Negro voltou.",
		"routes": [[Vector2i(-2, 5), Vector2i(12, 5), Vector2i(12, 13), Vector2i(17, 13), Vector2i(17, 21), Vector2i(6, 21), Vector2i(6, 29), Vector2i(27, 29), Vector2i(27, 22)],
			[Vector2i(35, 5), Vector2i(22, 5), Vector2i(22, 13), Vector2i(17, 13), Vector2i(17, 21), Vector2i(6, 21), Vector2i(6, 29), Vector2i(27, 29), Vector2i(27, 22)]],
		"core": Vector2i(27, 22), "water": [], "rocks": [Vector2i(2, 14), Vector2i(31, 12), Vector2i(17, 2)],
		"zones": [["ruin", Rect2i(14, 0, 6, 3)], ["ruin", Rect2i(29, 14, 4, 4)], ["ruin", Rect2i(0, 24, 3, 3)]],
		"patches": [[Rect2i(8, 15, 16, 12), T.COBBLE]],
		"altars": [[Vector2i(12, 24), "chama"], [Vector2i(21, 16), "vento"], [Vector2i(5, 9), "tempo"]],
		"pool": POOL_ROCK, "foes": {"tambor": 5, "cristal": 8, "sapador": 11},
		"trees": ["dead_0", "pine_1", "dark_1"], "decor": ["rubble_1", "rubble_3", "pillar", "rock_0"], "rock": "rock_1"},

	# ================= Mundo 4: Terras Profanas =================
	{"id": "cemiterio", "world": 3, "biome": "Cemitério", "name": "Cemitério dos Reis", "tile": T.GRASS, "boss": "lich", "reward": 42, "hp": 0.75, "late": 2, "gold": 1.1, "mods": ["neblina"],
		"story": "Onde os reis antigos dormem, o Lich acorda os mortos. Espectros invisíveis andam na névoa entre os túmulos.",
		"routes": [[Vector2i(-2, 14), Vector2i(7, 14), Vector2i(7, 5), Vector2i(27, 5), Vector2i(27, 21), Vector2i(17, 21), Vector2i(17, 29)],
			[Vector2i(-2, 14), Vector2i(7, 14), Vector2i(7, 21), Vector2i(17, 21), Vector2i(17, 29)]],
		"core": Vector2i(17, 29), "water": [Rect2i(29, 28, 3, 3)], "rocks": [Vector2i(2, 2), Vector2i(31, 9), Vector2i(4, 30)],
		"zones": [["graves", Rect2i(13, 10, 8, 5)], ["graves", Rect2i(22, 25, 4, 3)], ["graves", Rect2i(2, 24, 3, 3)]],
		"patches": [[Rect2i(0, 0, 34, 34), T.MARSH], [Rect2i(9, 7, 17, 12), T.GRASS]],
		"altars": [[Vector2i(10, 16), "tempo"], [Vector2i(22, 15), "chama"]],
		"pool": POOL_ASH, "foes": {"necro": 4, "velado": 7},
		"trees": TREES_DEAD, "decor": ["bones", "mushroom", "rubble_2"], "rock": "rock_1"},
	{"id": "cinzas", "world": 3, "biome": "Vulcânico", "name": "Campo de Cinzas", "tile": T.ASH, "boss": "infernal_minotaur", "reward": 44, "hp": 0.58, "late": 1, "gold": 1.25, "mods": ["calor"],
		"story": "O chão racha e a lava corre por baixo. Duas colunas marcham de lados opostos; no calor o gelo derrete rápido.",
		"routes": [[Vector2i(5, -2), Vector2i(5, 8), Vector2i(13, 8), Vector2i(13, 2), Vector2i(24, 2), Vector2i(24, 16), Vector2i(17, 16)],
			[Vector2i(28, 35), Vector2i(28, 25), Vector2i(6, 25), Vector2i(6, 16), Vector2i(17, 16)]],
		"core": Vector2i(17, 16), "water": [], "rocks": [Vector2i(30, 9), Vector2i(2, 31), Vector2i(10, 30)],
		"zones": [["lava", Rect2i(16, 5, 5, 4)], ["lava", Rect2i(29, 14, 4, 5)], ["lava", Rect2i(12, 28, 7, 3)], ["lava", Rect2i(0, 11, 3, 3)]],
		"altars": [[Vector2i(9, 19), "chama"], [Vector2i(19, 20), "tempo"]],
		"pool": POOL_ASH, "foes": {"furioso": 5, "tambor": 8, "sapador": 11},
		"trees": TREES_DEAD, "decor": ["bones", "rubble_4", "rock_0"], "rock": "rock_1"},
	{"id": "lava", "world": 3, "biome": "Vulcânico", "name": "Ponte de Obsidiana", "tile": T.ASH, "boss": "hydra", "reward": 46, "hp": 1.2, "late": 1, "mods": ["calor"],
		"story": "Um rio de lava atravessa o mapa e a estrada o cruza três vezes por pontes de pedra negra. A Hidra vem por último.",
		"routes": [[Vector2i(4, -2), Vector2i(4, 27), Vector2i(13, 27), Vector2i(13, 6), Vector2i(22, 6), Vector2i(22, 27), Vector2i(29, 27), Vector2i(29, 20)]],
		"core": Vector2i(29, 20), "water": [], "rocks": [Vector2i(8, 2), Vector2i(31, 3), Vector2i(17, 31)],
		"zones": [["lava", Rect2i(0, 15, 34, 3)], ["lava", Rect2i(26, 6, 4, 4)]],
		"altars": [[Vector2i(16, 22), "chama"], [Vector2i(7, 9), "vento"], [Vector2i(16, 9), "tempo"]],
		"pool": POOL_ASH, "foes": {"rasante": 4, "furioso": 6, "necro": 10},
		"trees": TREES_DEAD, "decor": ["rubble_4", "bones", "rock_0"], "rock": "rock_1"},
	{"id": "catedral", "world": 3, "biome": "Ruínas", "name": "Catedral em Ruínas", "tile": T.ROCK, "boss": "lich", "reward": 48, "hp": 0.5, "late": 2, "gold": 1.4, "mods": ["neblina"],
		"story": "A brasa repousa no altar da catedral caída. Quatro corredores levam a ela: a defesa precisa cobrir o meio.",
		"routes": [[Vector2i(-2, 9), Vector2i(9, 9), Vector2i(9, 17), Vector2i(17, 17)],
			[Vector2i(25, -2), Vector2i(25, 9), Vector2i(17, 9), Vector2i(17, 17)],
			[Vector2i(35, 25), Vector2i(25, 25), Vector2i(25, 17), Vector2i(17, 17)],
			[Vector2i(9, 35), Vector2i(9, 25), Vector2i(17, 25), Vector2i(17, 17)]],
		"core": Vector2i(17, 17), "water": [], "rocks": [Vector2i(2, 2), Vector2i(31, 31), Vector2i(31, 2), Vector2i(2, 31)],
		"zones": [["ruin", Rect2i(0, 13, 4, 3)], ["ruin", Rect2i(30, 19, 4, 3)], ["ruin", Rect2i(13, 0, 3, 4)], ["ruin", Rect2i(19, 30, 3, 4)]],
		"patches": [[Rect2i(6, 6, 22, 22), T.COBBLE]],
		"altars": [[Vector2i(12, 12), "tempo"], [Vector2i(20, 20), "tempo"], [Vector2i(20, 12), "chama"], [Vector2i(12, 20), "chama"]],
		"pool": POOL_ASH, "foes": {"velado": 5, "necro": 8, "xama": 11},
		"trees": TREES_DEAD, "decor": ["rubble_1", "rubble_3", "pillar", "statue"], "rock": "rock_1"},

	# ================= Mundo 5: Coração de Cristal =================
	{"id": "cristais", "world": 4, "biome": "Bosque de cristal", "name": "Bosque de Cristal", "tile": T.FOREST, "boss": "elder_golem", "reward": 50, "hp": 0.85,
		"story": "Cristais brotam do chão e cantam com a brasa. A estrada gira em espiral, e os altares antigos ainda têm poder.",
		"routes": [[Vector2i(-2, 30), Vector2i(28, 30), Vector2i(28, 4), Vector2i(6, 4), Vector2i(6, 22), Vector2i(20, 22), Vector2i(20, 12), Vector2i(14, 12)]],
		"core": Vector2i(14, 12), "water": [Rect2i(30, 31, 3, 2)], "rocks": [Vector2i(2, 2), Vector2i(31, 14)],
		"zones": [["crystal", Rect2i(9, 15, 3, 3)], ["crystal", Rect2i(31, 20, 3, 3)], ["crystal", Rect2i(14, 26, 3, 2)], ["crystal", Rect2i(1, 10, 3, 3)]],
		"patches": [[Rect2i(8, 7, 11, 13), T.GRASS]],
		"altars": [[Vector2i(23, 15), "chama"], [Vector2i(10, 8), "vento"], [Vector2i(23, 25), "tempo"], [Vector2i(14, 17), "tempo"]],
		"pool": POOL_CRYSTAL, "foes": {"cristal": 3, "velado": 8, "xama": 10},
		"trees": ["pine_1", "oak_1", "dark_0"], "decor": ["fern", "flowers", "mushroom"], "rock": "rock_1"},
	{"id": "espelho", "world": 4, "biome": "Lago gelado", "name": "Lago Espelhado", "tile": T.SNOW, "boss": "frost_titan", "reward": 52, "hp": 0.66, "mods": ["chuva"],
		"story": "Um lago enorme guarda o meio do mapa e a estrada o cruza por uma ponte comprida, sob uma chuva gelada.",
		"routes": [[Vector2i(-2, 6), Vector2i(29, 6), Vector2i(29, 17), Vector2i(4, 17), Vector2i(4, 28), Vector2i(24, 28)]],
		"core": Vector2i(24, 28), "water": [Rect2i(9, 10, 16, 14)], "rocks": [Vector2i(2, 2), Vector2i(31, 24), Vector2i(31, 31)],
		"altars": [[Vector2i(26, 21), "vento"], [Vector2i(5, 9), "chama"]],
		"pool": POOL_SNOW, "foes": {"rasante": 4, "xama": 7, "ninhada": 10},
		"trees": TREES_SNOW, "decor": ["snowrock", "snowberry"], "rock": "snowrock"},
	{"id": "vidro", "world": 4, "biome": "Deserto", "name": "Deserto de Vidro", "tile": T.SAND, "boss": "dragon", "reward": 54, "hp": 0.72, "gold": 1.1, "mods": ["calor"],
		"story": "O fogo do dragão derreteu a areia em vidro. Duas estradas se cruzam nas dunas, e há coisas cavando por baixo.",
		"routes": [[Vector2i(-2, 4), Vector2i(24, 4), Vector2i(24, 26), Vector2i(14, 26)],
			[Vector2i(35, 12), Vector2i(8, 12), Vector2i(8, 26), Vector2i(14, 26)]],
		"core": Vector2i(14, 26), "water": [Rect2i(28, 27, 3, 3)], "rocks": [Vector2i(16, 1), Vector2i(2, 20), Vector2i(30, 21)],
		"zones": [["crystal", Rect2i(15, 17, 3, 3)], ["crystal", Rect2i(28, 2, 3, 3)]],
		"altars": [[Vector2i(13, 7), "vento"], [Vector2i(17, 21), "chama"]],
		"pool": POOL_SAND, "foes": {"rasante": 3, "cavador": 6, "furioso": 9},
		"trees": TREES_SAND, "decor": ["sandrock", "bones"], "rock": "sandrock"},
	{"id": "portoes", "world": 4, "biome": "Terra queimada", "name": "Portões do Rei", "tile": T.ASH, "boss": "infernal_minotaur", "reward": 57, "hp": 1.05, "mods": ["noite"],
		"story": "Três estradas descem das montanhas negras e viram uma só diante dos portões. Todo servo do rei marcha esta noite.",
		"routes": [[Vector2i(4, -2), Vector2i(4, 10), Vector2i(17, 10), Vector2i(17, 19), Vector2i(28, 19), Vector2i(28, 28), Vector2i(9, 28)],
			[Vector2i(17, -2), Vector2i(17, 19), Vector2i(28, 19), Vector2i(28, 28), Vector2i(9, 28)],
			[Vector2i(29, -2), Vector2i(29, 10), Vector2i(17, 10), Vector2i(17, 19), Vector2i(28, 19), Vector2i(28, 28), Vector2i(9, 28)]],
		"core": Vector2i(9, 28), "water": [], "rocks": [Vector2i(10, 2), Vector2i(23, 2), Vector2i(2, 20)],
		"zones": [["lava", Rect2i(30, 13, 4, 3)], ["ruin", Rect2i(0, 14, 3, 3)], ["lava", Rect2i(19, 31, 6, 3)]],
		"patches": [[Rect2i(6, 20, 20, 7), T.COBBLE]],
		"altars": [[Vector2i(10, 15), "chama"], [Vector2i(22, 23), "tempo"], [Vector2i(22, 13), "vento"]],
		"pool": POOL_ASH, "foes": {"sapador": 3, "necro": 6, "tambor": 8, "velado": 10},
		"trees": TREES_DEAD, "decor": ["bones", "rubble_2", "rubble_4"], "rock": "rock_1"},
	{"id": "trono", "world": 4, "biome": "Terra queimada", "name": "Trono das Cinzas", "tile": T.ASH, "boss": "black_knight", "boss2": "dragon", "reward": 64, "hp": 0.56, "late": 1, "gold": 1.2, "mods": ["noite", "calor"],
		"story": "Aqui o Rei Cinzento apagou a primeira fogueira. Duas colunas cercam o trono; no fim, o Cavaleiro e o dragão vêm juntos.",
		"routes": [[Vector2i(35, 22), Vector2i(9, 22), Vector2i(9, 14), Vector2i(13, 14), Vector2i(13, 18), Vector2i(17, 18)],
			[Vector2i(-2, 4), Vector2i(29, 4), Vector2i(29, 29), Vector2i(4, 29), Vector2i(4, 11), Vector2i(17, 11), Vector2i(17, 18)]],
		"core": Vector2i(17, 18), "water": [], "rocks": [Vector2i(1, 1), Vector2i(32, 32), Vector2i(25, 9)],
		"zones": [["lava", Rect2i(8, 6, 4, 3)], ["lava", Rect2i(21, 25, 5, 2)], ["ruin", Rect2i(31, 9, 3, 3)]],
		"patches": [[Rect2i(13, 14, 9, 7), T.COBBLE]],
		"altars": [[Vector2i(22, 13), "chama"], [Vector2i(6, 24), "tempo"], [Vector2i(19, 25), "vento"]],
		"pool": POOL_ASH, "foes": {"tambor": 3, "sapador": 5, "necro": 7, "velado": 9, "furioso": 11},
		"trees": TREES_DEAD, "decor": ["bones", "rubble_4", "pillar"], "rock": "rock_1"},
]

static func world_of(map_id: String) -> int:
	for w in WORLDS.size():
		if map_id in WORLDS[w].maps:
			return w
	return 0

## Índice global (na lista MAPS) do mapa.
static func index(map_id: String) -> int:
	for i in MAPS.size():
		if MAPS[i].id == map_id:
			return i
	return 0

static func mods(m: Dictionary) -> Array:
	return m.get("mods", [])

static func has_mod(g: Guardiao, id: String) -> bool:
	return id in g.map_def.get("mods", [])

## Uma linha curta para o quadro da região: bioma, clima, altares.
static func summary(m: Dictionary) -> String:
	var bits: Array = [String(m.get("biome", ""))]
	for k in mods(m):
		bits.append(MODS[k].name)
	var alt: Array = m.get("altars", [])
	if not alt.is_empty():
		bits.append("%d altar%s" % [alt.size(), "es" if alt.size() > 1 else ""])
	return " · ".join(bits)

## Resumo curto para a tela de história da partida.
static func brief(m: Dictionary) -> String:
	var out: Array = []
	for k in mods(m):
		out.append("%s: %s" % [MODS[k].name, MODS[k].text])
	var alt := {}
	for a in m.get("altars", []):
		alt[ALTARS[a[1]].name.trim_prefix("Altar ")] = true
	if not alt.is_empty():
		out.append("Altares (%s): a torre construída em cima fica mais forte." % ", ".join(alt.keys()))
	var foes: Array = m.get("foes", {}).keys().map(func(k): return GuardiaoFoes.KINDS[k].name)
	if not foes.is_empty():
		out.append("Monstros novos: %s (veja na prévia da onda)." % ", ".join(foes))
	return "\n".join(out)

## Texto completo das regras da região (dica do quadro e tela de história).
static func rules(m: Dictionary) -> String:
	var out: Array = []
	for k in mods(m):
		out.append("%s: %s" % [MODS[k].name, MODS[k].text])
	var kinds := {}
	for a in m.get("altars", []):
		kinds[a[1]] = true
	for k in kinds:
		out.append("%s: a torre construída em cima ganha %s." % [ALTARS[k].name, ALTARS[k].text])
	var foes: Dictionary = m.get("foes", {})
	for k in foes:
		out.append("%s (a partir da onda %d): %s" % [GuardiaoFoes.KINDS[k].name, int(foes[k]), GuardiaoFoes.KINDS[k].text])
	return "\n".join(out)

# ---------- construção do mapa ----------
## Chamado por Guardiao._build_map depois da água e das pedras: manchas de chão, zonas bloqueadas e altares.
static func build_extra(g: Guardiao) -> void:
	var m: Dictionary = g.map_def
	for p in m.get("patches", []):
		var r: Rect2i = p[0]
		for x in r.size.x:
			for y in r.size.y:
				var c: Vector2i = r.position + Vector2i(x, y) + Vector2i(Guardiao.PAD, Guardiao.PAD)
				var i := c.y * Guardiao.M + c.x
				if i >= 0 and i < g.tiles.size() and g.tiles[i] != T.WATER and g.tiles[i] != T.COBBLE:
					g.tiles[i] = p[1]
	for z in m.get("zones", []):
		var r: Rect2i = z[1]
		for x in r.size.x:
			for y in r.size.y:
				var c: Vector2i = r.position + Vector2i(x, y) + Vector2i(Guardiao.PAD, Guardiao.PAD)
				match String(z[0]):
					"lava": g._set_tile(c, T.ASH)
					"ruin": g._set_tile(c, T.ROCK)
					"marsh": g._set_tile(c, T.MARSH)
				if not g.road_cells.has(c):
					g.blocked[c] = true
	# o pátio da Brasa continua de pedra mesmo debaixo de uma mancha
	var cc := Vector2i(floori(g.core.x - 1.0), floori(g.core.y - 1.0))
	for x in range(-1, 3):
		for y in range(-1, 3):
			g._set_tile(cc + Vector2i(x, y), T.COBBLE)
	# a faixa de mata em volta acompanha o bioma (as regiões originais ficam como eram)
	if int(m.get("world", 0)) > 0:
		var edge: int = {T.ROCK: T.ROCK, T.SNOW: T.SNOW, T.SAND: T.SAND, T.ASH: T.ASH}.get(int(m.tile), T.FOREST)
		for i in g.tiles.size():
			if not g._inside(Vector2i(i % Guardiao.M, i / Guardiao.M)):
				g.tiles[i] = edge

## Tira árvores sorteadas de cima dos altares.
static func clear_altars(g: Guardiao) -> void:
	for a in altar_cells(g):
		for q in g.footprint(a[0]):
			if g.blocked.get(q) is String:
				g.blocked.erase(q)

static var _planks: Texture2D
static var _stone: Texture2D

## Tábuas (ou pedra negra) por cima da calçada onde a estrada cruza água ou lava, com guarda-corpo nas bordas.
static func draw_bridges(g: Guardiao, road: Node2D) -> void:
	var br := bridges(g)
	if br.is_empty():
		return
	if _planks == null:
		var atlas := Db.tex("ground").get_image()
		if atlas.is_compressed():
			atlas.decompress()
		_planks = ImageTexture.create_from_image(atlas.get_region(Rect2i(T.BRIDGE * 128, 0, 128, 128)))
		_stone = ImageTexture.create_from_image(atlas.get_region(Rect2i(T.ROCK * 128, 0, 128, 128)))
	for c in br:
		var gc := Vector2(c)
		var corners := [gc, gc + Vector2(1, 0), gc + Vector2(1, 1), gc + Vector2(0, 1)]
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for q in corners:
			pts.append(Iso.to_screen(q))
			uvs.append(q * 34.0 / 128.0)
		if br[c] == "wood":
			road.draw_colored_polygon(pts, Color(1, 1, 1), uvs, _planks)
		else:
			road.draw_colored_polygon(pts, Color(0.42, 0.36, 0.38), uvs, _stone)
	var dirs := [[Vector2i(0, -1), Vector2(0, 0), Vector2(1, 0)], [Vector2i(1, 0), Vector2(1, 0), Vector2(1, 1)],
		[Vector2i(0, 1), Vector2(1, 1), Vector2(0, 1)], [Vector2i(-1, 0), Vector2(0, 1), Vector2(0, 0)]]
	for c in br:
		var gc := Vector2(c)
		var rail := Color("4a2e1a") if br[c] == "wood" else Color("1e1418")
		var top := Color("9a6a3a") if br[c] == "wood" else Color("ff7a30")
		for d in dirs:
			if not g.road_cells.has(c + d[0]):
				var a := Iso.to_screen(gc + d[1])
				var b := Iso.to_screen(gc + d[2])
				road.draw_line(a + Vector2(0, -6), b + Vector2(0, -6), rail, 3.0)
				road.draw_line(a + Vector2(0, -8), b + Vector2(0, -8), top, 1.0)
				road.draw_line(a, a + Vector2(0, -8), rail, 3.0)

## Célula de cima do altar sob esta torre ("" se não houver).
static func altar_at(g: Guardiao, c: Vector2i) -> String:
	for a in g.map_def.get("altars", []):
		if Vector2i(a[0]) + Vector2i(Guardiao.PAD, Guardiao.PAD) == c:
			return a[1]
	return ""

static func altar_cells(g: Guardiao) -> Array:
	var out: Array = []
	for a in g.map_def.get("altars", []):
		out.append([Vector2i(a[0]) + Vector2i(Guardiao.PAD, Guardiao.PAD), String(a[1])])
	return out

## Células de estrada sobre água ou lava: viram ponte de tábuas (água) ou de pedra negra (lava).
static func bridges(g: Guardiao) -> Dictionary:
	var out := {}
	var m: Dictionary = g.map_def
	for c in g.road_cells:
		var q: Vector2i = c - Vector2i(Guardiao.PAD, Guardiao.PAD)
		for w in m.water:
			if (w as Rect2i).has_point(q):
				out[c] = "wood"
		for z in m.get("zones", []):
			if z[0] == "lava" and (z[1] as Rect2i).has_point(q):
				out[c] = "stone"
	return out

## Enfeites das zonas (ruínas, túmulos, cristais, brejo).
static func place_extra(g: Guardiao) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(g.map_id) + 91
	for z in g.map_def.get("zones", []):
		var r: Rect2i = z[1]
		var kind := String(z[0])
		var props: Array = {"ruin": ["rubble_1", "rubble_2", "rubble_3", "pillar", "ruin", "rubble_4"], "graves": ["statue", "pillar", "bones", "rubble_2"],
			"crystal": ["crystal"], "marsh": ["mushroom", "fern", "dead_1"], "lava": []}.get(kind, [])
		if props.is_empty():
			continue
		for x in r.size.x:
			for y in r.size.y:
				var c: Vector2i = r.position + Vector2i(x, y) + Vector2i(Guardiao.PAD, Guardiao.PAD)
				if g.road_cells.has(c):
					continue
				var chance := 0.85 if kind == "graves" else (0.4 if kind == "crystal" else 0.55)
				if rng.randf() > chance:
					continue
				var id: String = props[rng.randi() % props.size()]
				if kind == "ruin" and id == "ruin" and (x % 2 == 1 or y % 2 == 1):
					id = "rubble_1"
				var s := g._prop(id, Vector2(c) + Vector2(0.5, 0.5) + Vector2(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15)))
				if kind == "crystal":
					s.scale = Vector2.ONE * rng.randf_range(0.45, 0.7)
					s.modulate = Color(0.85, 1.0, 1.1) if rng.randf() < 0.5 else Color(1.05, 0.85, 1.15)
				elif kind == "graves" and id == "pillar":
					s.scale = Vector2(0.8, 0.6) # lápide baixa

# ---------- regras ----------
## Ajusta a ficha da torre pelo altar debaixo dela e pelo clima da fase.
static func adjust_tower(g: Guardiao, c: Vector2i, id: String, s: Dictionary) -> void:
	match altar_at(g, c):
		"chama":
			s.damage *= 1.3
			s.burn *= 1.3
		"vento":
			s.range += 1.0
		"tempo":
			s.interval *= 0.8
	var magic: bool = s.type == "magic"
	for k in g.map_def.get("mods", []):
		match String(k):
			"chuva":
				s.burn *= 0.6
				s.slow = minf(0.8, s.slow * 1.1)
			"neblina":
				if id != "mage_tower":
					s.range *= 0.85
			"calor":
				s.slow *= 0.7
				if id == "fire_tower":
					s.damage *= 1.2
					s.burn *= 1.2
			"noite":
				if not magic:
					s.range *= 0.9
			"ventania":
				if id in ["archer_tower", "ballista_tower"]:
					s.range += 0.6

## Velocidade dos monstros pelo clima.
static func speed_mul(g: Guardiao, f: Dictionary) -> float:
	var k := 1.0
	for m in g.map_def.get("mods", []):
		if m == "gelo" and not f.fly:
			k *= 1.15
		elif m == "ventania" and f.fly:
			k *= 0.8
	return k

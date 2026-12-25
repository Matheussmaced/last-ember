## Biomas novos (0.9): Bosque de Cristal, Floresta Rubra, Savana Dourada, Brejo dos Cogumelos,
## Tundra das Auroras e Cânion Escarlate. Aqui ficam os dados de cada um (flora, sprites, cores de
## montanha, água, minimapa, névoa, monstros preferidos das noites, bônus de vale inicial) e a regra
## que os espalha pelas regiões dos mundos novos (geração 2). Mundos salvos antes continuam na geração 1,
## com o mapa idêntico ao de antes.
## Arte: tools/generate_biomes.gd (assets/ground_biomes.png, assets/biome_decor.png, assets/anim/scenery/bio_*).
class_name Biomes
extends RefCounted

## Primeiro tipo novo de chão: a coluna 0 de ground_biomes.png.
const FIRST := 11
const COUNT := 6

## Por tipo de chão (MapGenerator.T). Ordem = colunas do atlas e índices dos arrays do shader.
const INFO := {
	MapGenerator.T.CRYSTAL: {
		"key": "crystal", "minimap": "6a5cc0", "water": Vector3(0.92, 0.86, 1.18), "haze": Color(0.55, 0.45, 0.95, 0.07),
		"ramp": ["1c1636", "2e2858", "463e84", "6a64b4", "a2a6e4"],
		"flora": [[0.16, "tree"], [0.034, "rock"], [0.012, "berry"], [0.014, "gold"], [0.008, "iron"]],
		"decor": [0, 1], "bias": ["golem", "spectral", "dark_mage"]},
	MapGenerator.T.AUTUMN: {
		"key": "autumn", "minimap": "b8622a", "water": Vector3(0.86, 0.9, 0.86), "haze": Color(1.0, 0.62, 0.25, 0.05),
		"ramp": ["3a1c12", "5e2e1a", "86441e", "b0662a", "d49448"],
		"flora": [[0.36, "tree"], [0.024, "berry"], [0.007, "rock"], [0.002, "iron"]],
		"decor": [2, 3], "bias": ["wolf", "goblin", "barbarian"]},
	MapGenerator.T.SAVANNA: {
		"key": "savanna", "minimap": "c8b45a", "water": Vector3(0.98, 0.98, 0.78), "haze": Color(1.0, 0.85, 0.5, 0.05),
		"ramp": ["4a3218", "6e4a24", "946a34", "b88e4a", "d8b46a"],
		"flora": [[0.03, "tree"], [0.012, "rock"], [0.015, "berry"], [0.009, "gold"]],
		"decor": [4, 5], "bias": ["orc", "barbarian", "dark_archer"]},
	MapGenerator.T.FUNGAL: {
		"key": "fungal", "minimap": "3e6a64", "water": Vector3(0.72, 1.02, 0.86), "haze": Color(0.45, 0.85, 0.75, 0.08),
		"ramp": ["182226", "263a3c", "3a5452", "567062", "7a8e74"],
		"flora": [[0.2, "tree"], [0.032, "berry"], [0.007, "rock"], [0.005, "gold"]],
		"decor": [6, 7], "bias": ["slime", "spider", "zombie"]},
	MapGenerator.T.TUNDRA: {
		"key": "tundra", "minimap": "9cc2e6", "water": Vector3(1.08, 1.16, 1.18), "haze": Color(0.8, 0.9, 1.0, 0.06),
		"ramp": ["2a4468", "3e6490", "5a8cbc", "8ab8de", "cae6f8"],
		"flora": [[0.08, "tree"], [0.03, "rock"], [0.02, "iron"], [0.006, "berry"]],
		"decor": [8, 9], "bias": ["wolf", "skeleton", "spectral"]},
	MapGenerator.T.CANYON: {
		"key": "canyon", "minimap": "a8523a", "water": Vector3(0.95, 0.88, 0.8), "haze": Color(0.9, 0.45, 0.3, 0.05),
		"ramp": ["3e1a12", "6a2e1c", "944428", "ba6238", "d88a56"],
		"flora": [[0.035, "tree"], [0.026, "rock"], [0.012, "gold"], [0.01, "iron"], [0.008, "berry"]],
		"decor": [10, 11], "bias": ["orc", "bat", "demon"]},
}

## Vales iniciais novos (vêm depois dos cinco de MapGenerator.START_BIOMES; só no modo Aventura).
const STARTS := [
	{"name": "Vale de Cristal", "short": "Cristal", "tile": MapGenerator.T.CRYSTAL, "rate": {"gold": 1.3, "stone": 1.1, "food": 0.8, "wood": 0.85},
		"text": "Veios brilhantes: ouro +30%, pedra +10%, comida -20%, madeira -15%.", "night": "golens, espectros e magos sombrios"},
	{"name": "Vale Outonal", "short": "Outono", "tile": MapGenerator.T.AUTUMN, "rate": {"food": 1.25, "wood": 1.1, "iron": 0.75},
		"text": "Colheita farta: comida +25%, madeira +10%, ferro -25%.", "night": "lobos, goblins e bárbaros"},
	{"name": "Savana do Sol", "short": "Savana", "tile": MapGenerator.T.SAVANNA, "rate": {"gold": 1.2, "food": 1.1, "wood": 0.7},
		"text": "Campo aberto: ouro +20%, comida +10%, madeira -30%.", "night": "orcs, bárbaros e arqueiros sombrios"},
	{"name": "Bosque Fúngico", "short": "Fungos", "tile": MapGenerator.T.FUNGAL, "rate": {"food": 1.3, "stone": 0.8, "gold": 0.85},
		"text": "Esporos férteis: comida +30%, pedra -20%, ouro -15%.", "night": "gosmas, aranhas e zumbis"},
	{"name": "Glaciar das Auroras", "short": "Tundra", "tile": MapGenerator.T.TUNDRA, "rate": {"iron": 1.35, "stone": 1.1, "food": 0.65, "wood": 0.9},
		"text": "Gelo eterno: ferro +35%, pedra +10%, comida -35%, madeira -10%.", "night": "lobos, esqueletos e espectros"},
	{"name": "Cânion Escarlate", "short": "Cânion", "tile": MapGenerator.T.CANYON, "rate": {"stone": 1.35, "gold": 1.1, "wood": 0.65, "food": 0.9},
		"text": "Rocha viva: pedra +35%, ouro +10%, madeira -35%, comida -10%.", "night": "orcs, morcegos e demônios"},
]

## Regiões que podem virar um bioma novo: [índice em MapGenerator.REGIONS, tipo novo, chance, nome].
const SWAPS := [
	[7, MapGenerator.T.CRYSTAL, 1.0, "Bosque de Cristal"],
	[1, MapGenerator.T.AUTUMN, 0.55, "Floresta Rubra"],
	[2, MapGenerator.T.SAVANNA, 0.6, "Savana Dourada"],
	[4, MapGenerator.T.FUNGAL, 0.5, "Brejo dos Cogumelos"],
	[6, MapGenerator.T.TUNDRA, 0.45, "Tundra das Auroras"],
	[5, MapGenerator.T.CANYON, 0.45, "Cânion Escarlate"],
]
const MIN_NEW := 3
## Chance do vale inicial ser um bioma novo (Aventura, mundos novos).
const START_CHANCE := 0.4
## Enfeites do chão (assets/biome_decor.png, 32x32 cada).
const DECOR_COUNT := 12

## Bioma da vila nesta partida (para o sorteio das noites); -1 = nenhum bioma novo.
static var night_tile := -1

static func is_new(t: int) -> bool:
	return t >= FIRST and t < FIRST + COUNT

## Espalha os biomas novos pelas regiões (só mundos novos). Usa um sorteio próprio da semente:
## o gerador principal consome exatamente os mesmos números de antes.
static func assign(g: MapGenerator, seed_value: int, adventure: bool) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value * 53 + 11
	var roll := r.randf()
	var pick := r.randi() % STARTS.size()
	if adventure and roll < START_CHANCE:
		g.biome = MapGenerator.START_BIOMES.size() + pick
		# desfaz a troca feita pelo vale antigo e põe o novo no centro
		for i in range(1, MapGenerator.REGIONS.size()):
			g.region_tiles[i] = MapGenerator.REGIONS[i].tile
			g.region_names[i] = MapGenerator.REGIONS[i].name
		g.region_tiles[0] = STARTS[pick].tile
		g.region_names[0] = STARTS[pick].name
	var start_tile := g.region_tiles[0]
	var rolls: Array[float] = []
	for s in SWAPS:
		rolls.append(r.randf())
	var open: Array[int] = []
	var chosen: Array[int] = []
	for k in SWAPS.size():
		var i: int = SWAPS[k][0]
		if g.region_tiles[i] != MapGenerator.REGIONS[i].tile or SWAPS[k][1] == start_tile:
			continue
		open.append(k)
		if rolls[k] < SWAPS[k][2]:
			chosen.append(k)
	# pelo menos MIN_NEW biomas novos fora do vale: completa com os sorteios mais baixos
	open.sort_custom(func(a: int, b: int) -> bool: return rolls[a] < rolls[b])
	for k in open:
		if chosen.size() + (1 if is_new(start_tile) else 0) >= MIN_NEW:
			break
		if not chosen.has(k):
			chosen.append(k)
	for k in chosen:
		var i: int = SWAPS[k][0]
		g.region_tiles[i] = SWAPS[k][1]
		g.region_names[i] = SWAPS[k][3]

static func flora(t: int) -> Array:
	return INFO[t].flora if INFO.has(t) else []

static func cliff(t: int) -> String:
	return INFO[t].key if INFO.has(t) else "grass"

## Tipo de montanha no shader (5 em diante = rampas deste arquivo).
static func mountain_kind(key: String) -> float:
	for t in INFO:
		if INFO[t].key == key:
			return 5.0 + t - FIRST
	return -1.0

## Sprite de cada recurso no bioma novo (variação estável por célula, h = 0..99).
static func node_sprite(kind: String, t: int, h: int) -> String:
	match kind:
		"tree":
			match t:
				MapGenerator.T.CRYSTAL: return "bio_crystree_%d" % (h % 2)
				MapGenerator.T.AUTUMN: return "bio_autumn_0" if h < 30 else ("bio_autumn_1" if h < 55 else ("bio_autumn_2" if h < 75 else "bio_larch"))
				MapGenerator.T.SAVANNA: return "bio_acacia_%d" % (h % 2) if h < 82 else "dead_0"
				MapGenerator.T.FUNGAL: return "bio_shroom_%d" % (h % 3)
				MapGenerator.T.TUNDRA: return "bio_icepine_%d" % (h % 2) if h < 76 else "bio_frostdead"
				MapGenerator.T.CANYON: return "cactus" if h < 50 else "bio_canyondead"
		"rock":
			match t:
				MapGenerator.T.CRYSTAL: return "bio_crystals"
				MapGenerator.T.SAVANNA: return "sandrock"
				MapGenerator.T.FUNGAL: return "bio_mossrock"
				MapGenerator.T.TUNDRA: return "bio_icerock"
				MapGenerator.T.CANYON: return "bio_redrock"
			return "rock_%d" % (h % 2)
		"berry":
			match t:
				MapGenerator.T.CRYSTAL: return "bio_glowberry"
				MapGenerator.T.AUTUMN: return "bio_pumpkin"
				MapGenerator.T.SAVANNA, MapGenerator.T.CANYON: return "bio_dryberry"
				MapGenerator.T.FUNGAL: return "bio_glowcap"
				MapGenerator.T.TUNDRA: return "snowberry"
	return kind

static func minimap_colors() -> Array:
	var out := []
	for k in COUNT:
		out.append(INFO[FIRST + k].minimap)
	return out

## Noites: os monstros do bioma da vila entram duas vezes na lista do sorteio (só o peso muda; a
## lista continua em ordem fixa, então a onda segue igual para a mesma semente).
static func weigh_pool(pool: Array) -> Array:
	if not INFO.has(night_tile):
		return pool
	var fav: Array = INFO[night_tile].bias
	var out := pool.duplicate()
	for d in pool:
		if fav.has(d.id):
			out.append(d)
	return out

## Liga a arte dos biomas novos no mundo: atlas do chão, cor da água, rampas das montanhas, enfeites e
## ambientação. Em mundos sem bioma novo não cria nada.
static func attach(w: World) -> void:
	night_tile = w.map.region_tile(0) if is_new(w.map.region_tile(0)) else -1
	var any := false
	var n := MapGenerator.SIZE
	var reg := PackedByteArray()
	reg.resize(n * n)
	for i in n * n:
		var t: int = w.map.region_tile(w.map.region_map[i])
		if is_new(t):
			reg[i] = t
			any = true
	if not any:
		return
	if w.new_game and night_tile >= 0:
		Events.message.emit("Noites neste vale: mais %s." % w.map.start_info().night)
	var gm: ShaderMaterial = w.ground.material
	gm.set_shader_parameter("atlas2", load("res://assets/ground_biomes.png"))
	gm.set_shader_parameter("bio_tex", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_L8, reg)))
	var tints := PackedVector3Array()
	var ramps := PackedVector3Array()
	for k in COUNT:
		var info: Dictionary = INFO[FIRST + k]
		tints.append(info.water)
		for c in info.ramp:
			var col := Color(c)
			ramps.append(Vector3(col.r, col.g, col.b))
	gm.set_shader_parameter("water_tint", tints)
	if w.scenery.hill_mat:
		w.scenery.hill_mat.set_shader_parameter("bio_ramp", ramps)
	var decor := BiomeDecor.new()
	w.add_child(decor)
	decor.setup(w)
	for g in [false, true]:
		var a := BiomeAmbience.new()
		w.add_child(a)
		a.setup(w, g)

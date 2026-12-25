## Gera o continente (256x256) de forma determinística: regiões, rios, estradas, penhascos e recursos.
class_name MapGenerator
extends RefCounted

const SIZE := 256
## CRYSTAL em diante: biomas novos (0.9, ver Biomes), só em mundos da geração 2.
enum T { GRASS, FOREST, ROCK, WATER, PATH, MARSH, SAND, SNOW, COBBLE, BRIDGE, ASH, CRYSTAL, AUTUMN, SAVANNA, FUNGAL, TUNDRA, CANYON }
const CENTER := Vector2i(128, 128)
## Cada região tem uma clareira central boa para fundar uma vila.
const REGIONS := [
	{"name": "Vale de Brasaforte", "tile": T.GRASS, "at": Vector2i(128, 128), "level": 0},
	{"name": "Floresta Antiga", "tile": T.FOREST, "at": Vector2i(52, 128), "level": 1},
	{"name": "Planícies Douradas", "tile": T.GRASS, "at": Vector2i(128, 206), "level": 1},
	{"name": "Montanhas de Ferro", "tile": T.ROCK, "at": Vector2i(204, 126), "level": 2},
	{"name": "Pântano Sombrio", "tile": T.MARSH, "at": Vector2i(56, 202), "level": 2},
	{"name": "Dunas Rubras", "tile": T.SAND, "at": Vector2i(202, 204), "level": 3},
	{"name": "Picos Gelados", "tile": T.SNOW, "at": Vector2i(128, 50), "level": 3},
	{"name": "Bosque de Cristal", "tile": T.FOREST, "at": Vector2i(54, 54), "level": 4},
	{"name": "Terras Profanas", "tile": T.ASH, "at": Vector2i(202, 52), "level": 5},
]
## Onde a vila nasce muda com a semente: o bioma do vale central e o que ele favorece.
const START_BIOMES := [
	{"name": "Vale de Brasaforte", "short": "Vale verde", "tile": T.GRASS, "rate": {}, "text": "Equilibrado: nada sobra, nada falta."},
	{"name": "Vale Gelado", "short": "Gelo", "tile": T.SNOW, "rate": {"food": 0.7, "stone": 1.2, "iron": 1.25}, "text": "Frio: comida -30%, pedra +20% e ferro +25%."},
	{"name": "Oásis das Dunas", "short": "Deserto", "tile": T.SAND, "rate": {"wood": 0.6, "food": 0.85, "gold": 1.4, "stone": 1.1}, "text": "Seco: madeira -40% e comida -15%, ouro +40%."},
	{"name": "Coração da Selva", "short": "Selva", "tile": T.FOREST, "rate": {"wood": 1.3, "food": 1.15, "stone": 0.75}, "text": "Selva densa: madeira +30% e comida +15%, pedra -25%.", "lush": true},
	{"name": "Brejo das Brumas", "short": "Pântano", "tile": T.MARSH, "rate": {"food": 1.2, "wood": 0.9, "stone": 0.8}, "text": "Úmido: comida +20%, madeira -10% e pedra -20%."},
]
## Selva: as florestas do mapa ganham palmeiras e copas largas no lugar dos pinheiros.
static var lush := false

const CLIFF := {T.SNOW: "snow", T.SAND: "sand", T.ROCK: "rock", T.ASH: "rock"}
## Recursos por bioma: [chance, tipo]; avaliados em sequência.
const FLORA := {
	T.GRASS: [[0.05, "tree"], [0.004, "rock"], [0.006, "berry"], [0.0015, "iron"], [0.001, "gold"]],
	T.FOREST: [[0.42, "tree"], [0.01, "berry"], [0.005, "rock"]],
	T.ROCK: [[0.05, "rock"], [0.026, "iron"], [0.012, "gold"], [0.03, "tree"]],
	T.MARSH: [[0.15, "tree"], [0.02, "berry"], [0.008, "gold"]],
	T.SAND: [[0.022, "tree"], [0.02, "rock"], [0.015, "gold"]],
	T.SNOW: [[0.17, "tree"], [0.022, "rock"], [0.014, "iron"]],
	T.ASH: [[0.05, "tree"], [0.022, "iron"], [0.022, "gold"]],
}

var tiles := PackedByteArray()
var region_map := PackedByteArray()
var cliffs := {}
var nodes := {}
var original := {} ## recursos como foram gerados, antes de colheitas e brotos
var pois: Array = []
var rng := RandomNumberGenerator.new()
var warp := FastNoiseLite.new()
var rough := FastNoiseLite.new()
## Semente do mundo antigo (versões até 0.3): mantém o terreno de quem já tinha partida salva.
const LEGACY_SEED := 1207
## Centro de cada região neste mundo (a posição muda com a semente).
var spots: Array[Vector2i] = []
## Bioma e nome de cada região neste mundo (o vale central muda com a semente).
var biome := 0
var region_tiles: Array[int] = []
var region_names: Array[String] = []

func region_name(i: int) -> String:
	return region_names[i] if i < region_names.size() else REGIONS[i].name

func region_tile(i: int) -> int:
	return region_tiles[i] if i < region_tiles.size() else REGIONS[i].tile

func biome_rate(kind: String) -> float:
	return float(start_info().rate.get(kind, 1.0))

## Dados do vale inicial deste mundo (os cinco antigos ou um dos biomas novos de Biomes.STARTS).
func start_info() -> Dictionary:
	return START_BIOMES[biome] if biome < START_BIOMES.size() else Biomes.STARTS[biome - START_BIOMES.size()]

## Geração do mundo: 1 = como até a 0.8 (saves antigos e 1v1); 2 = com os biomas novos.
var gen := 1
var _adventure := true ## no 1v1 o vale continua sendo um dos cinco antigos

## Bioma do vale central que esta semente gera (o mesmo sorteio de _run, sem gerar o mapa).
static func biome_of(seed_value: int) -> int:
	if seed_value == LEGACY_SEED:
		return 0
	var pick := RandomNumberGenerator.new()
	pick.seed = seed_value * 31 + 7
	return pick.randi() % START_BIOMES.size()

static func generate(seed_value: int, gen_version := 1, adventure := true) -> MapGenerator:
	var g := MapGenerator.new()
	g.gen = gen_version
	g._adventure = adventure
	g._run(seed_value)
	return g

static func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < SIZE and c.y < SIZE

func tile(c: Vector2i) -> int:
	return tiles[c.y * SIZE + c.x]

func put(c: Vector2i, t: int) -> void:
	if inside(c):
		tiles[c.y * SIZE + c.x] = t

## Bioma e nome de cada região (sem gerar o terreno; também serve para prever o mundo de uma semente).
func pick_regions(seed_value: int) -> void:
	region_tiles.clear()
	region_names.clear()
	for r in REGIONS:
		region_tiles.append(r.tile)
		region_names.append(r.name)
	if seed_value == LEGACY_SEED:
		return
	biome = biome_of(seed_value)
	var b: Dictionary = START_BIOMES[biome]
	# a região que já tinha esse bioma vira campo, para o mundo não repetir
	for i in range(1, REGIONS.size()):
		if region_tiles[i] == b.tile and b.tile != T.GRASS:
			region_tiles[i] = T.GRASS
			region_names[i] = "Campos do Meio"
	region_tiles[0] = b.tile
	region_names[0] = b.name
	if gen >= 2:
		Biomes.assign(self, seed_value, _adventure)

func _run(seed_value: int) -> void:
	rng.seed = seed_value
	warp.seed = seed_value
	warp.frequency = 0.022
	rough.seed = seed_value + 5
	rough.frequency = 0.07
	rng.seed = seed_value
	for r in REGIONS:
		spots.append(r.at)
	var legacy := seed_value == LEGACY_SEED
	pick_regions(seed_value)
	lush = start_info().get("lush", false)
	if not legacy:
		# troca os biomas de lugar (o Vale fica sempre no centro)
		for i in range(spots.size() - 1, 1, -1):
			var k := rng.randi_range(1, i)
			var keep := spots[i]
			spots[i] = spots[k]
			spots[k] = keep
	tiles.resize(SIZE * SIZE)
	region_map.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			var w := Vector2(warp.get_noise_2d(x, y), warp.get_noise_2d(x + 500, y)) * 34.0
			var p := Vector2(x, y) + w
			var best := 0
			var bd := INF
			for i in REGIONS.size():
				var d := p.distance_squared_to(spots[i])
				if d < bd:
					bd = d
					best = i
			var i := y * SIZE + x
			region_map[i] = best
			var edge := mini(mini(x, y), mini(SIZE - 1 - x, SIZE - 1 - y))
			# cantos arredondados + litoral irregular
			var corner := maxf(0.0, Vector2(x - 128, y - 128).length() - 138.0) * 0.9
			tiles[i] = T.WATER if edge - corner < 11.0 + rough.get_noise_2d(x, y) * 9.0 else region_tiles[best]
	if legacy:
		_river(Vector2(150, 8), Vector2(166, 248), 13.0)
		_river(Vector2(8, 160), Vector2(152, 172), 10.0)
		_lakes([[Vector2(78, 92), 7.0], [Vector2(180, 172), 6.5], [Vector2(96, 224), 5.5], [Vector2(42, 190), 5.0], [Vector2(112, 78), 6.0]])
	else:
		# rios sempre entre as fileiras de regiões
		var x := 90.0 if rng.randf() < 0.5 else 166.0
		var y := 90.0 if rng.randf() < 0.5 else 166.0
		_river(Vector2(x + rng.randf_range(-6, 6), 8), Vector2(x + rng.randf_range(-6, 6), 248), rng.randf_range(7.0, 13.0))
		_river(Vector2(8, y + rng.randf_range(-6, 6)), Vector2(rng.randf_range(120.0, 248.0), y + rng.randf_range(-6, 6)), rng.randf_range(6.0, 11.0))
		var lakes := []
		for attempt in 200:
			var at := Vector2(rng.randi_range(30, 226), rng.randi_range(30, 226))
			if lakes.size() < 8 and at.distance_to(Vector2(CENTER)) > 26.0 and spots.all(func(s): return at.distance_to(Vector2(s)) > 18.0):
				lakes.append([at, rng.randf_range(4.0, 8.0)])
		_lakes(lakes)
	for i in range(1, REGIONS.size()):
		_road(CENTER, spots[i], i)
	_road(spots[1], spots[7], 20)
	_road(spots[3], spots[5], 21)
	_place_pois()
	_decorate()
	original = nodes.duplicate()

func _river(a: Vector2, b: Vector2, amp: float) -> void:
	var n := int(a.distance_to(b) * 1.6)
	var side := (b - a).normalized().orthogonal()
	for k in n + 1:
		var f := float(k) / n
		var p := a.lerp(b, f) + side * sin(f * 9.0 + a.x) * amp + side * rough.get_noise_1d(k * 0.6) * 8.0
		var c := Vector2i(p)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if absi(dx) + absi(dy) < 2 and Vector2(c - CENTER).length() > 17.0:
					put(c + Vector2i(dx, dy), T.WATER)

func _lakes(lakes: Array) -> void:
	for l in lakes:
		var at: Vector2 = l[0]
		var r: float = l[1]
		for y in range(-10, 11):
			for x in range(-10, 11):
				if Vector2(x, y).length() < r + rough.get_noise_2d(at.x + x, at.y + y) * 6.0:
					put(Vector2i(at) + Vector2i(x, y), T.WATER)

func _road(a: Vector2i, b: Vector2i, salt: int, wide := true) -> void:
	var n := int(Vector2(a).distance_to(b) * 1.8)
	var side := Vector2(b - a).normalized().orthogonal()
	for k in n + 1:
		var f := float(k) / n
		var p := Vector2(a).lerp(b, f) + side * sin(f * PI) * rough.get_noise_2d(k * 0.35, salt * 40.0) * 22.0
		var c := Vector2i(p.round())
		for d in ([Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)] if wide else [Vector2i.ZERO, Vector2i(1, 0)]):
			var q: Vector2i = c + d
			if inside(q):
				put(q, T.BRIDGE if tile(q) in [T.WATER, T.BRIDGE] else T.PATH)

func _place_pois() -> void:
	var names := ["Ruínas do Vigia", "Cristal Cantante", "Tesouro Esquecido", "Altar Partido", "Cofre do Barão", "Coração de Ametista", "Acampamento Perdido", "Torre Caída"]
	var camps := [["goblin", "wolf"], ["goblin", "spider", "wolf"], ["skeleton", "barbarian", "orc"], ["zombie", "spider", "slime"], ["dark_archer", "barbarian", "golem"], ["spectral", "dark_mage"], ["demon", "dark_mage", "golem"]]
	for i in REGIONS.size():
		var r: Dictionary = REGIONS[i]
		for k in 3:
			var at := Vector2i.ZERO
			for attempt in 80:
				var d := rng.randf_range(19.0 if i > 0 else 25.0, 34.0)
				at = spots[i] + Vector2i(Vector2.from_angle((k + rng.randf_range(0.1, 0.9)) * TAU / 3.0) * d)
				if inside(at) and tile(at) != T.WATER and region_map[at.y * SIZE + at.x] == i and _far(at, 12.0):
					break
			if not inside(at) or tile(at) == T.WATER:
				continue
			_road(spots[i], at, 50 + i * 3 + k, false)
			var lv: int = r.level
			var kind: String = ["chest", "crystal", "ruin"][(i + k) % 3]
			var loot := {"gold": 40 + lv * 30}
			match kind:
				"chest": loot.merge({"potion": 1 + lv / 2, "repair_kit": 1})
				"crystal": loot.merge({"crystal_shard": 1 + lv / 2})
				"ruin": loot.merge({"ancient_tome": 1, "iron": 20 + lv * 15})
			var guards: Array = []
			var pool: Array = camps[mini(lv + (1 if k == 2 else 0), camps.size() - 1)]
			for g in 2 + lv / 2 + k % 2:
				guards.append(pool[rng.randi() % pool.size()])
			pois.append({"kind": kind, "cell": at, "name": "%s" % names[(i * 3 + k) % names.size()], "region": i, "loot": loot, "guards": guards, "level": lv})

func _far(at: Vector2i, dist: float) -> bool:
	for p in pois:
		if Vector2(p.cell - at).length() < dist:
			return false
	return true

func _decorate() -> void:
	var keep := {}
	for p in pois:
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				keep[p.cell + Vector2i(dx, dy)] = true
	var ridge := FastNoiseLite.new()
	ridge.seed = rng.seed + 9
	ridge.frequency = 0.055
	for y in range(2, SIZE - 2):
		for x in range(2, SIZE - 2):
			var c := Vector2i(x, y)
			var t := tile(c)
			if t in [T.WATER, T.PATH, T.BRIDGE] or keep.has(c):
				continue
			var d := Vector2(c - spots[region_map[y * SIZE + x]]).length()
			if d < 10.5:
				continue
			var v := ridge.get_noise_2d(x, y)
			var limit := 0.2 if t in [T.ROCK, T.SNOW, T.ASH, T.TUNDRA, T.CANYON] else (0.28 if t == T.CRYSTAL else 0.36)
			if v > limit and d > 15.0 and not _near(c, [T.PATH, T.BRIDGE, T.WATER]):
				cliffs[c] = [2 if v > limit + 0.1 else 1, CLIFF.get(t, Biomes.cliff(t))]
				continue
			var roll := rng.randf()
			# bosques: agrupa árvores em vez de espalhar por igual
			var grove := clampf(0.5 + warp.get_noise_2d(x * 4, y * 4) * 1.7, 0.1, 1.9)
			for f in FLORA.get(t, Biomes.flora(t)):
				var chance: float = f[0] * (grove if f[1] == "tree" else 1.0)
				if roll < chance:
					nodes[c] = f[1]
					break
				roll -= chance
	# remove degraus soltos: penhascos só em maciços
	var erased := true
	while erased:
		erased = false
		for c in cliffs.keys():
			var near := 0
			for y in range(-1, 2):
				for x in range(-1, 2):
					near += 1 if cliffs.has(c + Vector2i(x, y)) else 0
			if near < 5:
				cliffs.erase(c)
				erased = true
	# recursos garantidos em volta de cada clareira
	for i in REGIONS.size():
		var at: Vector2i = spots[i]
		var extra := 2 if i == 0 else 1
		for spec in [["tree", 26 * extra, 11.5, 0.4], ["rock", 7 * extra, 11.0, 2.2], ["berry", 5 * extra, 10.5, 3.6], ["iron", 4 * extra, 12.5, 4.8], ["gold", 4 * extra, 12.5, 5.6]]:
			for k in spec[1]:
				var ang: float = spec[3] + (k % 7) * 0.13 + rng.randf_range(-0.09, 0.09) + i * 0.5
				var c := at + Vector2i(Vector2.from_angle(ang) * (spec[2] + (k / 7) * 1.3 + rng.randf_range(-0.6, 1.8)))
				if inside(c) and not tile(c) in [T.WATER, T.PATH, T.BRIDGE] and not keep.has(c):
					cliffs.erase(c)
					nodes[c] = spec[0]

func _near(c: Vector2i, kinds: Array) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if tile(c + Vector2i(dx, dy)) in kinds:
				return true
	return false

## Sprite do recurso conforme o bioma (variação estável por célula).
static func node_sprite(kind: String, t: int, c: Vector2i) -> String:
	var h := absi(c.x * 73 + c.y * 151 + c.x * c.y) % 100
	if Biomes.is_new(t):
		return Biomes.node_sprite(kind, t, h)
	match kind:
		"tree":
			match t:
				T.SNOW: return "snowpine_%d" % (h % 2)
				T.SAND: return "palm" if h < 60 else "cactus"
				T.MARSH: return "dark_0" if h < 45 else "dead_%d" % (h % 2)
				T.ASH: return "dead_%d" % (h % 2)
				T.ROCK: return "pine_%d" % (h % 2)
				T.FOREST:
					if lush:
						return "palm" if h < 34 else ("apple" if h < 44 else "oak_%d" % (h % 3))
					return "pine_%d" % (h % 2) if h < 45 else "oak_%d" % (h % 3)
			return "apple" if h < 12 else ("pine_0" if h < 26 else "oak_%d" % (h % 3))
		"rock":
			return {T.SNOW: "snowrock", T.SAND: "sandrock"}.get(t, "rock_%d" % (h % 2))
		"berry":
			return {T.SNOW: "snowberry", T.ASH: "ashberry"}.get(t, "berry")
	return kind

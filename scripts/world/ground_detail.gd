## Detalhes do mundo aberto (preenche os trechos de chão vazio): tufos, flores, pedrinhas, folhas,
## rachaduras, ondulações de areia, neve fofa, poças... desenhados rente ao chão; enfeites baixos com
## contorno (troncos caídos, tocos, cogumelos, juncos, crânios, cristais, pequenas ruínas) ordenados com
## as unidades; e bichinhos (coelhos, lebres da neve, lagartos) que fogem de quem chega perto.
## Tudo é só enfeite: nada bloqueia caminho, nada entra no save, nada muda as regras. Cada bloco de 16x16
## células é sorteado com uma semente própria (o mesmo mundo sempre tem os mesmos detalhes) e só existe
## enquanto está na tela; sprites e itens de desenho voltam para um pool.
class_name GroundDetail
extends Node2D

const CHUNK := 16
const T := MapGenerator.T
## Terreno onde nada de enfeite nasce.
const BARE := [T.WATER, T.PATH, T.BRIDGE, T.COBBLE]
## Detalhes de chão por bioma: [nome base, peso]. Três "humores" sorteados por manchas grandes:
## comum, mancha rica (prado florido, musgo, gelo...) e mancha pobre (terra, cascalho, lama...).
const FLAT := {
	T.GRASS: [[["grass_tuft", 6], ["pebbles", 1], ["leaves", 1]], [["grass_flowers", 6], ["grass_tuft", 3]], [["dirt", 3], ["pebbles", 3], ["grass_tuft", 2]]],
	T.FOREST: [[["forest_tuft", 4], ["leaves", 4], ["twigs", 2], ["moss", 2]], [["moss", 4], ["forest_tuft", 3], ["grass_flowers", 1]], [["leaves", 5], ["twigs", 3], ["dirt", 1]]],
	T.ROCK: [[["gravel", 4], ["pebbles", 3], ["crack", 2], ["drygrass", 1]], [["lichen", 4], ["grass_tuft", 2], ["pebbles", 2]], [["crack", 4], ["gravel", 4]]],
	T.SAND: [[["ripple", 6], ["pebbles", 1], ["drygrass", 1]], [["ripple", 8]], [["drygrass", 3], ["bonebits", 2], ["pebbles", 2]]],
	T.SNOW: [[["drift", 5], ["frosttuft", 2], ["tracks", 1]], [["ice", 5], ["drift", 2]], [["frosttuft", 4], ["pebbles", 2], ["drift", 2]]],
	T.MARSH: [[["marshtuft", 5], ["mud", 2], ["puddle", 2]], [["puddle", 5], ["marshtuft", 3]], [["mud", 5], ["marshtuft", 2], ["twigs", 1]]],
	T.ASH: [[["ashpile", 4], ["charcoal", 2], ["embercrack", 2]], [["embercrack", 5], ["sulfur", 3]], [["ashpile", 3], ["charcoal", 3], ["pebbles", 2]]],
}
## Quantos detalhes de chão por célula, em média, em cada bioma.
const FLAT_DENS := {T.GRASS: 0.62, T.FOREST: 0.6, T.ROCK: 0.48, T.SAND: 0.36, T.SNOW: 0.42, T.MARSH: 0.58, T.ASH: 0.48}
## Enfeites com contorno: [nome, peso]. "near_tree" só nasce colado a uma árvore ou pedra.
const PROPS := {
	T.GRASS: [["tallgrass_0", 5], ["tallgrass_1", 5], ["@flowers", 5], ["@fern", 2], ["boulder_moss", 2], ["stump_0", 1], ["log_0", 1]],
	T.FOREST: [["log_0", 3], ["log_1", 3], ["stump_0", 3], ["mushrooms_0", 4], ["@fern", 5], ["boulder_moss", 1]],
	T.ROCK: [["boulder_moss", 2], ["drybush_0", 3], ["stump_0", 1]],
	T.SAND: [["drybush_0", 4], ["skull", 2], ["boulder_sand", 3]],
	T.SNOW: [["snowbush", 4], ["boulder_snow", 3], ["stump_1", 2], ["iceshards", 2]],
	T.MARSH: [["reeds_0", 5], ["reeds_1", 5], ["mushrooms_1", 3], ["@fern", 3], ["log_1", 1], ["stump_0", 1]],
	T.ASH: [["drybush_1", 4], ["obsidian", 3], ["boulder_ash", 3], ["skull", 1]],
}
const PROP_DENS := {T.GRASS: 0.05, T.FOREST: 0.09, T.ROCK: 0.05, T.SAND: 0.035, T.SNOW: 0.055, T.MARSH: 0.09, T.ASH: 0.05}
## Bicho de cada bioma e chance de um bloco ter um.
const CRITTER := {T.GRASS: ["rabbit", 0.55], T.FOREST: ["rabbit", 0.35], T.SNOW: ["hare", 0.45], T.SAND: ["lizard", 0.5], T.ROCK: ["lizard", 0.2]}
const CRITTER_SPEED := {"rabbit": 2.6, "hare": 3.0, "lizard": 3.4}

var world: World
var atlas: Texture2D
var meta: Dictionary = {}
var seed_value := 0
var mood := FastNoiseLite.new()
var patch := FastNoiseLite.new()
## bloco -> {"ci": RID, "props": Array[Sprite2D], "critters": Array[Dictionary]}
var live: Dictionary = {}
var ci_pool: Array[RID] = []
var sprite_pool: Array[Sprite2D] = []
var db_pool: Array[Sprite2D] = []
var _ground_version := -1

var _dirty := false
var _check_t := 0.0
var _scare_t := 0.0
## Tabelas em uso (as constantes acima mais os biomas novos que o mapa tiver).
var flat: Dictionary
var flat_dens: Dictionary
var props_by: Dictionary
var prop_dens: Dictionary
var critter: Dictionary

func setup(w: World) -> void:
	world = w
	z_index = -9 # logo acima do chão, abaixo de tudo que fica de pé
	atlas = load("res://assets/details.png")
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/details.json"))
	seed_value = Game.seed_value
	mood.seed = seed_value + 811
	mood.frequency = 0.045
	patch.seed = seed_value + 433
	patch.frequency = 0.11
	Events.buildings_changed.connect(func(): _dirty = true)
	flat = FLAT.duplicate()
	flat_dens = FLAT_DENS.duplicate()
	props_by = PROPS.duplicate()
	prop_dens = PROP_DENS.duplicate()
	critter = CRITTER.duplicate()
	# biomas novos (se existirem neste mapa): só detalhes de chão que combinam com eles;
	# cristal e fungos já têm enfeites próprios e ficam como estão
	var extra := {
		"AUTUMN": [[[["leaves", 6], ["grass_tuft", 3], ["twigs", 1]], [["leaves", 8], ["moss", 1]], [["dirt", 3], ["leaves", 4], ["twigs", 2]]], 0.55, [["log_0", 2], ["stump_0", 2], ["mushrooms_0", 2]], 0.04, ["rabbit", 0.4]],
		"SAVANNA": [[[["drygrass", 6], ["pebbles", 1]], [["drygrass", 5], ["grass_tuft", 2]], [["dirt", 3], ["pebbles", 2], ["drygrass", 2]]], 0.45, [["drybush_0", 3], ["boulder_sand", 1], ["skull", 1]], 0.025, ["lizard", 0.35]],
		"TUNDRA": [[[["frosttuft", 5], ["pebbles", 2], ["drift", 1]], [["drift", 3], ["frosttuft", 3]], [["pebbles", 3], ["gravel", 3], ["frosttuft", 2]]], 0.4, [["boulder_snow", 2], ["snowbush", 2]], 0.03, ["hare", 0.4]],
		"CANYON": [[[["gravel", 4], ["crack", 3], ["pebbles", 2]], [["crack", 4], ["drygrass", 2]], [["gravel", 5], ["pebbles", 3]]], 0.4, [["boulder_sand", 3], ["drybush_0", 2]], 0.03, ["lizard", 0.4]],
	}
	for name in extra:
		if T.has(name):
			var t: int = T[name]
			var e: Array = extra[name]
			flat[t] = e[0]
			flat_dens[t] = e[1]
			props_by[t] = e[2]
			prop_dens[t] = e[3]
			critter[t] = e[4]

## Os itens de desenho são criados direto no servidor: devolve todos ao sair.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for k in live:
			RenderingServer.free_rid(live[k].ci)
		for ci in ci_pool:
			RenderingServer.free_rid(ci)
		live.clear()
		ci_pool.clear()

static func _h(x: int, y: int, k: int) -> float:
	var n := (x * 73856093) ^ (y * 19349663) ^ (k * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

func _pick(list: Array, r: float) -> String:
	var total := 0.0
	for e in list:
		total += float(e[1])
	r *= total
	for e in list:
		r -= float(e[1])
		if r <= 0.0:
			return e[0]
	return list[0][0]

## Nomes com variantes (grass_tuft_0..3) viram um nome concreto; os que já são concretos ficam.
func _variant(base: String, r: float) -> String:
	if meta.has(base):
		return base
	return "%s_%d" % [base, int(r * 4.0) % 4]

func _flat_ok(c: Vector2i) -> bool:
	if not MapGenerator.inside(c) or world.map.tile(c) in BARE or world.map.cliffs.has(c):
		return false
	return not world.buildings.occupied.has(c)

func _prop_ok(c: Vector2i) -> bool:
	if not _flat_ok(c) or world.is_solid(c) or world.nodes.has(c):
		return false
	# perto dos Centros fica livre para construir sem enfeite no meio
	for v in world.villages.list:
		if v.hall != null and Vector2(c).distance_squared_to(v.center()) < 81.0:
			return false
	# locais guardados e santuários ficam limpos, para não confundir com o que dá para usar
	for p in world.map.pois:
		if Vector2(c - p.cell).length_squared() < 30.0:
			return false
	if world.shrines:
		for s in world.shrines.cells:
			if Vector2(c - s).length_squared() < 10.0:
				return false
	return true

func _near_tree(c: Vector2i) -> bool:
	for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if world.nodes.has(c + o):
			return true
	return false

# ---------------- montagem de um bloco ----------------
func _build(k: Vector2i) -> void:
	var ci: RID
	if ci_pool.is_empty():
		ci = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(ci, get_canvas_item())
	else:
		ci = ci_pool.pop_back()
		RenderingServer.canvas_item_set_visible(ci, true)
	var entry := {"ci": ci, "props": [], "cells": [], "critters": []}
	live[k] = entry
	_fill(k, entry)

func _fill(k: Vector2i, entry: Dictionary) -> void:
	var ci: RID = entry.ci
	var tex := atlas.get_rid()
	var spots := []
	for y in range(k.y * CHUNK, (k.y + 1) * CHUNK):
		for x in range(k.x * CHUNK, (k.x + 1) * CHUNK):
			var c := Vector2i(x, y)
			if not _flat_ok(c):
				continue
			var t := world.map.tile(c)
			if not flat.has(t):
				continue
			var m := mood.get_noise_2d(x, y)
			var humor := 1 if m > 0.28 else (2 if m < -0.3 else 0)
			# manchas: aglomera os detalhes em vez de espalhar por igual
			var dens: float = flat_dens[t] * clampf(0.35 + (patch.get_noise_2d(x, y) + 0.5) * 1.3, 0.15, 1.9)
			for n in 3:
				if _h(x, y, seed_value + n * 17) >= dens - n * 0.35:
					continue
				var id := _variant(_pick(flat[t][humor], _h(x, y, 5 + n)), _h(x, y, 9 + n))
				var off := Vector2(_h(x, y, 21 + n) - 0.5, _h(x, y, 31 + n) - 0.5) * 0.75
				_draw_item(ci, tex, id, Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5) + off), _h(x, y, 41 + n) < 0.5)
			if _prop_ok(c):
				spots.append(c)
				var pd: float = float(prop_dens.get(t, 0.0)) * clampf(0.3 + (patch.get_noise_2d(x + 300, y) + 0.5) * 1.6, 0.1, 2.2)
				if _near_tree(c):
					pd *= 2.2
				if _h(x, y, seed_value + 77) < pd:
					var pid := _pick(props_by[t], _h(x, y, 78))
					if pid.begins_with("log") or pid.begins_with("mushrooms") or pid.begins_with("stump"):
						if t != T.FOREST and t != T.MARSH and not _near_tree(c):
							continue
					var off2 := Vector2(_h(x, y, 79) - 0.5, _h(x, y, 80) - 0.5) * 0.4
					entry.cells.append(c)
					entry.props.append(_sprite(pid, Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5) + off2), _h(x, y, 81) < 0.5))
	_ruins(k, entry)
	_spawn_critters(k, entry, spots)

func _draw_item(ci: RID, tex: RID, id: String, at: Vector2, flip: bool) -> void:
	var r: Array = meta.get(id, [])
	if r.is_empty():
		return
	var size := Vector2(r[2], r[3])
	var pos := (at - Vector2(r[4], r[5])).floor()
	var dst := Rect2(pos, size)
	if flip:
		dst = Rect2(pos + Vector2(size.x, 0), Vector2(-size.x, size.y))
	RenderingServer.canvas_item_add_texture_rect_region(ci, dst, tex, Rect2(r[0], r[1], r[2], r[3]))

func _sprite(id: String, at: Vector2, flip: bool) -> Sprite2D:
	var s: Sprite2D
	if id.begins_with("@"):
		# sprite do próprio jogo (flores, samambaia): pool separado, porque o Db pode animá-lo
		if db_pool.is_empty():
			s = Sprite2D.new()
			s.set_meta("db", true)
			world.entities.add_child(s)
		else:
			s = db_pool.pop_back()
			s.visible = true
		Db.dress(s, id.substr(1))
		s.flip_h = flip
		s.position = at.floor()
		return s
	if sprite_pool.is_empty():
		s = Sprite2D.new()
		s.texture = atlas
		s.centered = false
		s.region_enabled = true
		world.entities.add_child(s)
	else:
		s = sprite_pool.pop_back()
		s.visible = true
	var r: Array = meta[id]
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.flip_h = flip
	s.offset = -Vector2(r[4], r[5]) if not flip else -Vector2(r[2] - r[4], r[5])
	s.position = at.floor()
	s.modulate = Color.WHITE
	return s

## Pequenas ruínas: raras, só em campo, floresta e rocha; dois a quatro blocos e uma coluna partida.
func _ruins(k: Vector2i, entry: Dictionary) -> void:
	if _h(k.x, k.y, seed_value + 501) > 0.16:
		return
	var at := k * CHUNK + Vector2i(4 + int(_h(k.x, k.y, 502) * 8), 4 + int(_h(k.x, k.y, 503) * 8))
	var t := world.map.tile(at)
	if not t in [T.GRASS, T.FOREST, T.ROCK]:
		return
	var parts := ["ruincolumn", "ruinblock_0", "ruinblock_1", "ruinblock_0"]
	var n := 2 + int(_h(k.x, k.y, 504) * 3)
	for i in n:
		var c := at + Vector2i([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1)][i])
		if not _prop_ok(c):
			return # ruína pela metade não fica bonita: só monta se couber inteira
	for i in n:
		var c := at + Vector2i([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1)][i])
		var off := Vector2(_h(c.x, c.y, 505) - 0.5, _h(c.x, c.y, 506) - 0.5) * 0.3
		entry.cells.append(c)
		entry.props.append(_sprite(parts[i], Iso.to_screen(Vector2(c) + Vector2(0.5, 0.5) + off), _h(c.x, c.y, 507) < 0.5))

func _release(k: Vector2i) -> void:
	var entry: Dictionary = live[k]
	RenderingServer.canvas_item_clear(entry.ci)
	RenderingServer.canvas_item_set_visible(entry.ci, false)
	ci_pool.append(entry.ci)
	for s: Sprite2D in entry.props:
		s.visible = false
		(db_pool if s.has_meta("db") else sprite_pool).append(s)
	for c in entry.critters:
		c.s.visible = false
		sprite_pool.append(c.s)
	live.erase(k)

func _refill(k: Vector2i) -> void:
	var entry: Dictionary = live[k]
	RenderingServer.canvas_item_clear(entry.ci)
	for s: Sprite2D in entry.props:
		s.visible = false
		(db_pool if s.has_meta("db") else sprite_pool).append(s)
	for c in entry.critters:
		c.s.visible = false
		sprite_pool.append(c.s)
	entry.props = []
	entry.cells = []
	entry.critters = []
	_fill(k, entry)

func _refill_all() -> void:
	for k in live.keys():
		_refill(k)

## Árvore que brotou ou construção em cima de um enfeite: refaz só aquele bloco.
func _check_cells() -> void:
	for k in live.keys():
		for c: Vector2i in live[k].cells:
			if world.nodes.has(c) or world.is_solid(c):
				_refill(k)
				break

## Chamado pelo mundo a cada quadro com a área visível.
func update(view: Rect2) -> void:
	if world == null:
		return
	if world.ground_version != _ground_version:
		# estrada nova: refaz os blocos na tela
		_dirty = _dirty or _ground_version >= 0
		_ground_version = world.ground_version
	var want := {}
	var g0 := Iso.to_grid(view.position)
	var g1 := Iso.to_grid(view.end)
	var g2 := Iso.to_grid(Vector2(view.end.x, view.position.y))
	var g3 := Iso.to_grid(Vector2(view.position.x, view.end.y))
	var lo := Vector2(minf(minf(g0.x, g1.x), minf(g2.x, g3.x)), minf(minf(g0.y, g1.y), minf(g2.y, g3.y)))
	var hi := Vector2(maxf(maxf(g0.x, g1.x), maxf(g2.x, g3.x)), maxf(maxf(g0.y, g1.y), maxf(g2.y, g3.y)))
	var last := MapGenerator.SIZE / CHUNK - 1
	for ky in range(clampi(int(floor((lo.y - 2) / CHUNK)), 0, last), clampi(int(floor((hi.y + 2) / CHUNK)), 0, last) + 1):
		for kx in range(clampi(int(floor((lo.x - 2) / CHUNK)), 0, last), clampi(int(floor((hi.x + 2) / CHUNK)), 0, last) + 1):
			# o retângulo na grade é um losango na tela: descarta os blocos dos cantos
			var mid := Iso.to_screen(Vector2(kx, ky) * CHUNK + Vector2.ONE * CHUNK / 2.0)
			if Rect2(mid - Vector2(CHUNK * 24 + 30, CHUNK * 12 + 40), Vector2(CHUNK * 48 + 60, CHUNK * 24 + 80)).intersects(view):
				want[Vector2i(kx, ky)] = true
	for k in live.keys():
		if not want.has(k):
			_release(k)
	if _dirty:
		_dirty = false
		_refill_all()
	for k in want:
		if not live.has(k):
			_build(k)

# ---------------- bichinhos ----------------
func _spawn_critters(k: Vector2i, entry: Dictionary, spots: Array) -> void:
	if spots.size() < 40:
		return
	var c: Vector2i = spots[int(_h(k.x, k.y, seed_value + 601) * spots.size())]
	var t := world.map.tile(c)
	if not critter.has(t) or _h(k.x, k.y, seed_value + 602) > critter[t][1]:
		return
	var kind: String = critter[t][0]
	var count := 1 + int(_h(k.x, k.y, 603) < 0.35)
	for i in count:
		var home := Vector2(c) + Vector2(0.5 + i * 0.8, 0.5)
		var s := _sprite("%s_0" % kind, Iso.to_screen(home), _h(k.x, k.y, 604 + i) < 0.5)
		entry.critters.append({"s": s, "kind": kind, "home": home, "pos": home, "goal": home, "wait": _h(k.x, k.y, 610 + i) * 4.0, "hop": 0.0, "tile": t, "flip": s.flip_h})

func _free_for(c: Dictionary, g: Vector2) -> bool:
	var cell := Vector2i(g.floor())
	return MapGenerator.inside(cell) and not world.is_solid(cell) and _flat_ok(cell) and world.map.tile(cell) == c.tile

func _process(delta: float) -> void:
	if world == null or live.is_empty():
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 1.0
		_check_cells()
	var night := world.darkness() > 0.55
	_scare_t -= delta
	var scare := _scare_t <= 0.0
	if scare:
		_scare_t = 0.25
	for k in live:
		for c in live[k].critters:
			var s: Sprite2D = c.s
			# de noite os bichos se escondem na toca
			s.visible = not night
			if night or not world.on_screen(s.position):
				continue
			if scare:
				var away := _threat(c.pos)
				if away != Vector2.ZERO:
					var g: Vector2 = c.pos + away * 3.0
					if _free_for(c, g):
						c.goal = g
						c.wait = 0.0
			if c.wait > 0.0:
				c.wait -= delta
				if c.wait <= 0.0:
					var r := randf()
					var g2: Vector2 = c.home + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))
					if r < 0.85 and _free_for(c, g2):
						c.goal = g2
				continue
			var to: Vector2 = c.goal - c.pos
			if to.length() < 0.05:
				c.wait = randf_range(1.5, 6.0)
				_frame(c, 0)
				continue
			var spd: float = CRITTER_SPEED[c.kind]
			c.pos += to.limit_length(spd * delta)
			c.hop += delta * (7.0 if c.kind != "lizard" else 12.0)
			_frame(c, int(c.hop) % 2)
			var lift := 0.0 if c.kind == "lizard" else absf(sin(c.hop * PI)) * 2.0
			s.position = (Iso.to_screen(c.pos) - Vector2(0, lift)).floor()
			var sx := to.x - to.y
			if absf(sx) > 0.01:
				var flip := sx < 0.0
				if flip != c.flip:
					c.flip = flip
					_frame(c, int(c.hop) % 2)

func _frame(c: Dictionary, f: int) -> void:
	var s: Sprite2D = c.s
	var r: Array = meta["%s_%d" % [c.kind, f]]
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.flip_h = c.flip
	s.offset = -Vector2(r[4], r[5]) if not c.flip else -Vector2(r[2] - r[4], r[5])

## Direção de fuga se o herói ou alguém da vila estiver perto (vetor nulo se ninguém).
func _threat(p: Vector2) -> Vector2:
	var hero: Unit = world.units.hero
	var near := Vector2.ZERO
	if hero and hero.visible:
		var hp := Iso.to_grid(hero.position)
		if hp.distance_squared_to(p) < 6.25:
			near = (p - hp).normalized()
	if near == Vector2.ZERO:
		for e in world.enemies.active:
			var ep := Iso.to_grid(e.position)
			if ep.distance_squared_to(p) < 6.25:
				return (p - ep).normalized()
	return near

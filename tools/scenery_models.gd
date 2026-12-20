## Modelos 3D procedurais usados por render_scenery.gd.
class_name SceneryModels
extends RefCounted

var r: Node
const WOOD := "7a4e2c"
const DARK := "4a2d1b"
const CREAM := "dcc596"
const STONE := "a39a8a"
const STONE_D := "5a5048"

func build_all() -> void:
	await _nature()
	await _cliffs()
	await _props()
	for t in 3:
		await _houses(t)
		await _work(t)
		await _walls(t)
		await _hall(t)
		await _barracks(t)
	for level in range(1, 11):
		await _towers(level)
	await _sites()

func stone(c := STONE) -> Material: return r.mat(c, 1, STONE_D)
func roofc(t: int) -> Material: return r.mat(["9a5a34", "b5432f", "3f6fa8"][t], 2, ["4d2a1c", "5c1f1c", "1e3455"][t])
func wood() -> Material: return r.mat(WOOD, 3, DARK)
func trim() -> Material: return r.mat("5c3820")

func window_z(x: float, y: float, z: float) -> void: # face esquerda (+Z)
	r.box(x, y - 0.04, z, 0.3, 0.4, 0.05, trim())
	r.box(x, y, z + 0.02, 0.2, 0.3, 0.05, r.glow())
func window_x(x: float, y: float, z: float) -> void: # face direita (+X)
	r.box(x, y - 0.04, z, 0.05, 0.4, 0.3, trim())
	r.box(x + 0.02, y, z, 0.05, 0.3, 0.2, r.glow())
func door_z(x: float, y: float, z: float, w := 0.4, h := 0.78) -> void:
	r.box(x, y, z, w + 0.12, h + 0.07, 0.06, r.mat("8a8072"))
	r.box(x, y, z + 0.02, w, h, 0.06, r.mat("6a3f22", 3, DARK))
func door_x(x: float, y: float, z: float, w := 0.4, h := 0.78) -> void:
	r.box(x, y, z, 0.06, h + 0.07, w + 0.12, r.mat("8a8072"))
	r.box(x + 0.02, y, z, 0.06, h, w, r.mat("6a3f22", 3, DARK))
func flag(x: float, y: float, z: float, c: String, h := 0.9) -> void:
	r.cyl(x, y, z, 0.03, 0.03, h, trim(), 6)
	r.box(x + 0.19, y + h - 0.3, z - 0.19, 0.5, 0.27, 0.04, r.mat(c), PI / 4)
func barrel(x: float, z: float, y := 0.0) -> void:
	r.cyl(x, y, z, 0.14, 0.14, 0.34, r.mat("8d5a30", 3, DARK), 10)
	r.cyl(x, y + 0.2, z, 0.155, 0.155, 0.05, r.mat("55504e"), 10)
func crate(x: float, z: float, s := 0.3, y := 0.0) -> void:
	r.box(x, y, z, s, s, s, r.mat("a8713c", 3, "5a3519"))
func bush(x: float, z: float, s := 0.2, c := "4c8a32") -> void:
	for k in 5:
		r.ball(x + r.rng.randf_range(-s, s) * 0.7, s * 0.6 + r.rng.randf() * s * 0.6, z + r.rng.randf_range(-s, s) * 0.7, s * 0.75, r.mat(c, 5))
func fence_x(x0: float, x1: float, z: float) -> void:
	var m: Material = r.mat("8d5c34")
	var n := int((x1 - x0) / 0.3) + 1
	for k in n:
		r.box(lerpf(x0, x1, float(k) / maxi(1, n - 1)), 0, z, 0.07, 0.4, 0.07, m)
	r.box((x0 + x1) / 2, 0.24, z, x1 - x0, 0.06, 0.04, m)
func fence_z(z0: float, z1: float, x: float) -> void:
	var m: Material = r.mat("8d5c34")
	var n := int((z1 - z0) / 0.3) + 1
	for k in n:
		r.box(x, 0, lerpf(z0, z1, float(k) / maxi(1, n - 1)), 0.07, 0.4, 0.07, m)
	r.box(x, 0.24, (z0 + z1) / 2, 0.04, 0.06, z1 - z0, m)

## Casa enxaimel reutilizável. Cumeeira em X se along_x.
func cottage(x: float, z: float, w: float, d: float, h: float, t: int, along_x: bool, roof: Material, rh := 1.0) -> void:
	r.box(x, 0, z, w + 0.1, 0.22, d + 0.1, stone())
	var wall: Material = r.mat(CREAM, 4) if t > 0 else r.mat("a87848", 8, DARK)
	if t == 2:
		r.box(x, 0.2, z, w + 0.02, h * 0.45, d + 0.02, stone())
	r.box(x, 0.2, z, w, h, d, wall)
	var b: Material = trim()
	var x1 := x + w / 2
	var z1 := z + d / 2
	for c in [[x - w / 2, z1], [x1, z1], [x1, z - d / 2]]:
		r.box(c[0], 0.2, c[1], 0.1, h, 0.1, b)
	r.box(x, h + 0.12, z1, w, 0.1, 0.08, b)
	r.box(x1, h + 0.12, z, 0.08, 0.1, d, b)
	if t > 0:
		r.beam(Vector3(x - w / 2, h * 0.5 + 0.2, z1 + 0.01), Vector3(x - w * 0.22, h + 0.15, z1 + 0.01), 0.07, b)
		r.beam(Vector3(x1 + 0.01, h * 0.5 + 0.2, z - d / 2), Vector3(x1 + 0.01, h + 0.15, z - d * 0.2), 0.07, b)
	if along_x:
		r.gable(x, 0.2 + h, z, d, rh, w, roof, wall, true)
		r.box(x1 + 0.01, 0.2 + h, z, 0.06, rh * 0.8, 0.08, b)
	else:
		r.gable(x, 0.2 + h, z, w, rh, d, roof, wall, false)
		r.box(x, 0.2 + h, z1 + 0.01, 0.08, rh * 0.8, 0.06, b)

func chimney(x: float, y: float, z: float, h: float) -> void:
	r.box(x, y, z, 0.28, h, 0.28, stone("8f867c"))
	r.box(x, y + h, z, 0.36, 0.09, 0.36, r.mat("6d655e"))

func _houses(t: int) -> void:
	for v in 2:
		var id := "house%s_%d" % ["_b" if v == 1 else "", t]
		if not r.want(id): continue
		r.rng.seed = 40 + v
		var roof: Material = roofc(t) if t != 1 or v == 0 else r.mat("8a5638", 2, "43261a")
		if t == 0: roof = r.mat("c79a4c", 6) if v == 0 else roofc(0)
		if v == 0:
			cottage(-0.05, -0.05, 1.5, 1.35, 0.95 + t * 0.12, t, true, roof, 1.0 + t * 0.1)
			if t == 2: cottage(0.2, 0.3, 0.75, 1.1, 1.2, t, false, roof, 0.65)
		else:
			cottage(-0.05, -0.05, 1.35, 1.5, 0.95 + t * 0.12, t, false, roof, 1.0 + t * 0.1)
		var zf := (0.64 if v == 0 else 0.72) + (0.22 if t == 2 and v == 0 else 0.0)
		door_z(0.2 if t == 2 and v == 0 else -0.1, 0.2, zf)
		window_z(-0.5, 0.6, 0.64 if v == 0 else 0.72)
		window_x(0.71 if v == 0 else 0.64, 0.6, -0.2)
		if v == 0 and t < 2: window_z(0.4, 0.6, 0.64)
		window_x(0.71 if v == 0 else 0.64, 1.35 if v == 0 else 0.6, -0.05 if v == 0 else 0.35)
		if t > 0: chimney(-0.4, 1.2, -0.35, 1.25 + t * 0.15)
		bush(0.85, 0.75, 0.16)
		barrel(0.85, -0.7)
		if v == 1: crate(-0.8, 0.88, 0.22)
		await r.shot(id, 2, 130, 150)

func _work(t: int) -> void:
	var rf := roofc(t)
	if r.want("sawmill_%d" % t):
		cottage(-0.35, -0.3, 1.1, 1.2, 0.9 + t * 0.1, mini(t, 1), false, r.mat(["8a6a3a", "5f7d3c", "48708a"][t], 2, "2e3a22"), 0.75)
		for k in [0.15, 0.85]: r.box(k, 0, 0.72, 0.1, 0.95, 0.1, trim())
		r.box(0.5, 0.35, 0.3, 0.95, 0.08, 0.6, wood())
		r.add(_disc(0.28), Vector3(0.5, 0.5, 0.3), r.mat("c9ced6"), Vector3(PI / 2, 0, 0))
		for k in 5 + t * 2:
			r.add(_log(0.85), Vector3(0.55 + (k % 3) * 0.17 - 0.1, 0.09 + (k / 3) * 0.16, -0.45), r.mat("9a6a3c", 3, DARK), Vector3(PI / 2, 0, 0))
		door_z(-0.4, 0.2, 0.31)
		await r.shot("sawmill_%d" % t, 2, 130, 140)
	if r.want("quarry_%d" % t):
		r.rng.seed = 9
		for k in 16:
			var a: float = r.rng.randf() * TAU
			_rock(-0.35 + cos(a) * 0.45, -0.35 + sin(a) * 0.45, r.rng.randf_range(0.35, 0.62), "8c8880")
		_rock(-0.4, -0.4, 1.0, "97928a")
		r.box(-0.25, 0, 0.42, 0.75, 0.85, 0.2, trim())
		r.box(-0.25, 0, 0.5, 0.55, 0.7, 0.1, r.mat("140f16"))
		r.box(-0.25, 0.8, 0.5, 0.95, 0.12, 0.2, wood())
		r.box(-0.25, 0.01, 0.8, 0.06, 0.04, 0.5, r.mat("77737a"))
		r.box(-0.05, 0.01, 0.8, 0.06, 0.04, 0.5, r.mat("77737a"))
		r.box(0.45, 0.12, 0.55, 0.42, 0.26, 0.32, r.mat("6b5a4c", 3, DARK))
		for k in 5: _rock(0.35 + k * 0.05, 0.5 + (k % 2) * 0.12, 0.1, ["d98b4a", "e8c14a", "b8bcc8"][k % 3], 0.38)
		if t > 0:
			for p in [[0.55, -0.6], [0.9, -0.6], [0.55, -0.1], [0.9, -0.1]]: r.box(p[0], 0, p[1], 0.08, 1.0 + t * 0.25, 0.08, trim())
			r.gable(0.72, 1.0 + t * 0.25, -0.35, 0.6, 0.35, 0.7, rf, wood())
		r.box(-0.55, 0.45, 0.55, 0.1, 0.16, 0.1, r.glow("ffb340"))
		await r.shot("quarry_%d" % t, 2, 130, 130)
	if r.want("farm_%d" % t):
		r.rng.seed = 5
		r.box(0, 0, 0, 2.85, 0.05, 2.85, r.mat("7a5230", 9, "5a3a22"))
		cottage(-0.8, -0.8, 1.0, 0.95, 0.75, mini(t, 1), true, r.mat("c79a4c", 6) if t == 0 else rf, 0.7)
		door_z(-0.85, 0.2, -0.31, 0.32, 0.6)
		window_x(-0.28, 0.5, -0.8)
		for row in 5:
			for k in 11:
				var px := -1.15 + k * 0.235
				var pz := 0.0 + row * 0.28
				var hh: float = r.rng.randf_range(0.26, 0.4) + t * 0.05
				r.box(px, 0.04, pz, 0.09, hh, 0.09, r.mat("b99a3a"))
				r.box(px, hh - 0.04, pz, 0.12, 0.14, 0.12, r.mat("f0d05a"))
		for row in 3:
			for k in 3: bush(0.25 + k * 0.42, -1.05 + row * 0.32, 0.1, ["5f9a35", "4c8a32", "6da53c"][row])
		fence_x(-1.4, 1.4, 1.4)
		fence_z(-1.4, 1.4, 1.4)
		r.box(0.9, 0, 0.55, 0.06, 1.0, 0.06, trim())
		r.box(0.9, 0.68, 0.55, 0.6, 0.06, 0.06, trim(), PI / 4)
		r.ball(0.9, 1.05, 0.55, 0.13, r.mat("d8b070"))
		r.cyl(0.9, 1.12, 0.55, 0.22, 0.05, 0.18, r.mat("a07030"))
		await r.shot("farm_%d" % t, 3, 180, 150)
	if r.want("warehouse_%d" % t):
		cottage(0, -0.15, 1.55, 1.3, 1.0 + t * 0.12, t, false, r.mat(["8f5a38", "7d3f34", "4a5f86"][t], 2, "2e1a1a"), 0.9)
		door_z(0, 0.2, 0.51, 0.75, 0.85)
		for k in 3 + t: crate(0.85, 0.65 - k * 0.33, 0.28)
		crate(0.85, 0.5, 0.26, 0.28)
		barrel(-0.7, 0.75)
		barrel(-0.4, 0.85)
		window_x(0.78, 0.65, -0.2)
		await r.shot("warehouse_%d" % t, 2, 130, 145)
	if r.want("tavern_%d" % t):
		var top: Material = r.mat(["a8503a", "8a3f6a", "5a3f8a"][t], 2, "2e1a2a")
		cottage(-0.1, -0.15, 1.5, 1.3, 1.25 + t * 0.12, t, true, top, 1.0)
		cottage(0.3, 0.25, 0.75, 0.95, 0.95 + t * 0.1, t, false, top, 0.6)
		door_z(0.3, 0.2, 0.74, 0.38, 0.72)
		window_z(-0.45, 0.6, 0.51)
		window_x(0.69, 0.6, 0.2)
		window_x(0.66, 1.1, -0.45)
		chimney(-0.5, 1.4, -0.4, 1.2)
		r.box(-0.15, 1.02, 0.75, 0.05, 0.05, 0.5, trim())
		r.cyl(-0.15, 0.68, 0.92, 0.13, 0.13, 0.26, r.mat("f0b83a"), 8)
		r.cyl(-0.15, 0.92, 0.92, 0.15, 0.13, 0.07, r.mat("fff6e0"), 8)
		barrel(-0.75, 0.75)
		barrel(-0.5, 0.88)
		barrel(0.88, -0.6)
		await r.shot("tavern_%d" % t, 2, 130, 155)
	if r.want("market_%d" % t):
		r.box(0, 0, 0, 1.9, 0.08, 1.9, stone("b0a898"))
		cottage(-0.35, -0.4, 0.95, 0.9, 0.85 + t * 0.12, t, true, rf, 0.75)
		for s in [["c8402f", 0.45, -0.35], ["3f7fb8", -0.35, 0.62], ["e0a030", 0.62, 0.62]]:
			r.box(s[1], 0.08, s[2], 0.72, 0.36, 0.42, wood())
			for p in [[-0.33, -0.2], [0.33, -0.2], [-0.33, 0.2], [0.33, 0.2]]: r.box(s[1] + p[0], 0.08, s[2] + p[1], 0.05, 0.85, 0.05, trim())
			for k in 5: r.beam(Vector3(s[1] - 0.3 + k * 0.15, 1.05, s[2] - 0.28), Vector3(s[1] - 0.3 + k * 0.15, 0.85, s[2] + 0.32), 0.15, r.mat(s[0] if k % 2 == 0 else "f0e6d0"))
			for k in 5: r.ball(s[1] - 0.26 + k * 0.13, 0.48, s[2] + 0.1, 0.06, r.mat(["d8402e", "f0b040", "6da53c"][k % 3]))
		crate(0.85, 0.05, 0.24)
		barrel(0.05, 0.1)
		if t > 0: flag(-0.35, 1.5 + t * 0.12, -0.4, "e0b03a", 0.9)
		await r.shot("market_%d" % t, 2, 130, 140)
	if r.want("blacksmith_%d" % t):
		r.box(-0.3, 0, -0.2, 1.3, 1.1 + t * 0.1, 1.3, stone("8d8780"))
		r.gable(-0.3, 1.1 + t * 0.1, -0.2, 1.3, 0.75, 1.3, r.mat(["6b4a3a", "4a4650", "39506e"][t], 2, "1e1a22"), stone("8d8780"), true)
		chimney(-0.65, 1.1, -0.6, 1.5 + t * 0.15)
		r.box(-0.35, 0, 0.46, 0.62, 0.72, 0.04, r.mat("2a1a18"))
		r.box(-0.35, 0.05, 0.48, 0.44, 0.36, 0.05, r.glow("ff9a2e"))
		for p in [0.5, 0.95]: r.box(p, 0, 0.5, 0.08, 0.95, 0.08, trim())
		r.box(0.68, 0.95, 0.1, 0.75, 0.08, 1.1, wood())
		r.box(0.68, 0, 0.2, 0.2, 0.22, 0.2, trim())
		r.box(0.68, 0.22, 0.2, 0.4, 0.14, 0.18, r.mat("5d606c"))
		barrel(0.4, 0.85)
		window_x(0.36, 0.5, -0.5)
		await r.shot("blacksmith_%d" % t, 2, 130, 150)
	if r.want("temple_%d" % t):
		var white := stone("d8d2c2")
		r.box(0, 0, 0, 1.85, 0.18, 1.85, stone())
		r.box(0, 0.18, 0, 1.45, 1.15 + t * 0.15, 1.45, r.mat("e2dccb", 4))
		for k in 4:
			r.cyl(-0.68 + k * 0.45, 0.18, 0.78, 0.09, 0.09, 1.1 + t * 0.15, white, 8)
			r.cyl(0.78, 0.18, -0.68 + k * 0.45, 0.09, 0.09, 1.1 + t * 0.15, white, 8)
		r.box(0, 1.28 + t * 0.15, 0, 1.8, 0.14, 1.8, white)
		r.ball(0, 1.45 + t * 0.15, 0, 0.62, r.mat(["c98f3a", "e0a82e", "f2c542"][t], 2, "8a5a18"), 0.95)
		r.box(0, 2.0 + t * 0.15, 0, 0.07, 0.5, 0.07, r.glow("ffe27a"))
		r.box(0, 2.22 + t * 0.15, 0, 0.3, 0.07, 0.07, r.glow("ffe27a"), PI / 4)
		door_z(-0.22, 0.18, 0.73, 0.4, 0.8)
		window_x(0.73, 0.6, 0.22)
		await r.shot("temple_%d" % t, 2, 130, 160)

func _tower_body(h: float, t: int, c: String) -> void:
	r.cyl(0, 0, 0, 0.98, 0.86, 0.3, stone(c), 4 if t < 0 else 8)
	r.box(0, 0.1, 0, 1.15, h, 1.15, stone(c))
	for k in [[-0.57, 0.57], [0.57, 0.57], [0.57, -0.57]]: r.box(k[0], 0.1, k[1], 0.2, h, 0.2, stone("8b8276"))
	r.box(0, h, 0, 1.5, 0.3, 1.5, stone(c))
	for a in 4:
		for k in 4:
			var p := -0.66 + k * 0.44
			var q: Vector2 = [Vector2(p, 0.69), Vector2(0.69, p), Vector2(p, -0.69), Vector2(-0.69, p)][a]
			r.box(q.x, h + 0.3, q.y, 0.23, 0.2, 0.23, stone("b3aa99"))
	door_z(0, 0.12, 0.58, 0.36, 0.7)
	window_z(0.0, h * 0.62, 0.59)
	window_x(0.59, h * 0.5, 0.05)

func _towers(level: int) -> void:
	var t := clampi((level - 1) / 3, 0, 2)
	# cada nível cresce um pouco e ganha um enfeite a mais
	var h := 1.5 + t * 0.35 + (level - 1 - t * 3) * 0.12
	if r.want("archer_tower_lv%d" % level):
		_tower_body(h, t, "a89b80")
		for p in [[-0.5, 0.5], [0.5, 0.5], [0.5, -0.5], [-0.5, -0.5]]: r.box(p[0], h + 0.3, p[1], 0.1, 0.75, 0.1, trim())
		r.pyramid(0, h + 1.05, 0, 1.55, 0.85, roofc([1, 1, 2][t]))
		r.box(-0.3, h + 0.5, 0.7, 0.5, 0.06, 0.06, r.mat("a8713c"))
		if t > 0: flag(0, h + 1.85, 0, "e8c14a", 0.6)
		_deco(level, h)
		await r.shot("archer_tower_lv%d" % level, 2, 150, 240)
	if r.want("mage_tower_lv%d" % level):
		r.cyl(0, 0, 0, 0.92, 0.82, 0.3, stone("8a8398"), 10)
		r.cyl(0, 0.2, 0, 0.66, 0.52, h + 0.1, stone("a49cb4"), 12)
		r.cyl(0, h + 0.2, 0, 0.55, 0.8, 0.3, stone("8a8398"), 12)
		r.cyl(0, h + 0.5, 0, 0.6, 0.6, 0.45, stone("b4abc4"), 12)
		for a in 5:
			var d := Vector2.from_angle(a * 0.7 - 0.6) * 0.6
			r.box(d.x, h + 0.58, d.y, 0.13, 0.26, 0.13, r.glow("8ff0ff"))
		r.cyl(0, h + 0.95, 0, 0.86, 0.0, 1.15 + t * 0.15, r.mat(["6a4a9a", "7a3fb0", "5a2fa0"][t], 2, "2c1650"), 12)
		r.ball(0, h + 2.2 + t * 0.15, 0, 0.14 + t * 0.03, r.glow("9ff4ff"))
		door_z(0, 0.2, 0.62, 0.34, 0.66)
		for k in t + 1:
			var a2 := 0.3 + k * 1.1
			r.cyl(cos(a2) * 0.85, 0, sin(a2) * 0.85, 0.12, 0.0, 0.5, r.glow("8fd8ff"), 5)
		_deco(level, h, true)
		await r.shot("mage_tower_lv%d" % level, 2, 150, 240)
	if r.want("cannon_tower_lv%d" % level):
		_tower_body(h - 0.2, t, "8e8a86")
		r.cyl(0, h + 0.1, 0, 0.42, 0.42, 0.2, wood(), 10)
		var y := h + 0.5
		var cb := CylinderMesh.new()
		cb.bottom_radius = 0.23 + t * 0.03
		cb.top_radius = 0.17 + t * 0.03
		cb.height = 1.1 + t * 0.12
		r.add(cb, Vector3(0.12, y, 0.25), r.mat("42424e"), Vector3(1.25, 0.45, 0))
		for k in 2 + t: r.ball(-0.45 + k * 0.15, h + 0.22, -0.2 + k * 0.14, 0.11, r.mat("33333d"))
		if t > 0: flag(-0.6, h + 0.2, -0.6, "b5432f", 1.0)
		_deco(level, h)
		await r.shot("cannon_tower_lv%d" % level, 2, 150, 240)

	if r.want("ballista_tower_lv%d" % level):
		_tower_body(h - 0.45, t, "9a7a52")
		var top := h - 0.45 + 0.3
		r.cyl(0, top, 0, 0.3, 0.3, 0.3, wood(), 10)
		r.beam(Vector3(-0.5, top + 0.45, -0.5), Vector3(0.55, top + 0.5, 0.55), 0.14, wood())
		r.beam(Vector3(-0.35, top + 0.55, 0.75), Vector3(0.75, top + 0.55, -0.35), 0.1, r.mat(["6a3d22", "5a6068", "c8a040"][t]))
		r.beam(Vector3(-0.35, top + 0.55, 0.75), Vector3(-0.2, top + 0.5, -0.2), 0.04, r.mat("d8d0c0"))
		r.beam(Vector3(-0.2, top + 0.5, -0.2), Vector3(0.75, top + 0.55, -0.35), 0.04, r.mat("d8d0c0"))
		r.pyramid(0.6, top + 0.46, 0.6, 0.22, 0.3, r.mat("c8ccd4"))
		if t > 0: flag(-0.6, top, -0.6, "b5432f", 0.9)
		_deco(level, h)
		await r.shot("ballista_tower_lv%d" % level, 2, 150, 240)
	if r.want("frost_tower_lv%d" % level):
		r.cyl(0, 0, 0, 0.92, 0.82, 0.3, stone("7e93a8"), 8)
		r.cyl(0, 0.2, 0, 0.6, 0.46, h, stone("b4cbe0"), 8)
		r.cyl(0, h + 0.2, 0, 0.5, 0.82, 0.3, stone("8aa6c0"), 8)
		r.cyl(0, h + 0.5, 0, 0.3 + t * 0.04, 0.0, 1.1 + t * 0.2, r.glow("bff2ff"), 5)
		for a in 4 + t:
			var d := Vector2.from_angle(a * TAU / (4 + t) + 0.4) * 0.6
			r.cyl(d.x, h + 0.45, d.y, 0.13, 0.0, 0.55 + t * 0.08, r.glow("8fd4f4"), 5)
		door_z(0, 0.2, 0.56, 0.32, 0.62)
		_deco(level, h, true)
		await r.shot("frost_tower_lv%d" % level, 2, 150, 240)
	if r.want("fire_tower_lv%d" % level):
		_tower_body(h - 0.3, t, "7a5a50")
		var y := h
		r.cyl(0, y, 0, 0.3, 0.62, 0.35, r.mat(["4a4048", "5a3830", "8a6420"][t]), 10)
		r.ball(0, y + 0.45, 0, 0.36 + t * 0.04, r.glow("ff8a2a"), 0.8)
		for a in 3 + t:
			var d := Vector2.from_angle(a * TAU / (3 + t)) * 0.22
			r.cyl(d.x, y + 0.45, d.y, 0.2, 0.0, 0.6 + 0.2 * (a % 2) + t * 0.1, r.glow("ffc23a"), 6)
		if t > 0: flag(-0.62, y - 0.1, -0.62, "d97a28", 0.9)
		_deco(level, h)
		await r.shot("fire_tower_lv%d" % level, 2, 150, 240)

## Enfeites acumulados: nível 2 estandarte, 3 base de pedra, 4 tochas, 5 bandeiras, 6 cinta dourada,
## 7 lampiões, 8 pináculos dourados, 9 estandarte real, 10 cristal flutuante.
func _deco(level: int, h: float, ring := false) -> void:
	var gold: Material = r.mat("e8bc44")
	var red: Material = r.mat("b5432f")
	var blue: Material = r.mat("3f6fa8")
	if level >= 2:
		r.box(0.34, h * 0.42, 0.66, 0.26, h * 0.4, 0.05, red if level < 7 else blue)
		r.box(0.34, h * 0.42 + h * 0.4, 0.66, 0.34, 0.07, 0.07, trim() if level < 6 else gold)
	if level >= 3:
		for p in [[-0.72, 0.72], [0.72, 0.72], [0.72, -0.72]]:
			r.box(p[0], 0.0, p[1], 0.34, 0.34, 0.34, stone("8b8276"))
	if level >= 4:
		for p in [[-0.72, 0.72], [0.72, -0.72]]:
			r.cyl(p[0], 0.34, p[1], 0.05, 0.05, 0.4, trim(), 6)
			r.ball(p[0], 0.84, p[1], 0.11, r.glow("ffb43a"), 1.35)
	if level >= 5:
		flag(-0.75, h + 0.3, 0.6, "b5432f", 0.8)
		flag(0.6, h + 0.3, -0.75, "b5432f", 0.8)
	if level >= 6:
		if ring: r.cyl(0, h * 0.86, 0, 0.68, 0.68, 0.1, gold, 10)
		else: r.box(0, h * 0.86, 0, 1.3, 0.1, 1.3, gold)
	if level >= 7:
		for p in [[-0.76, 0.76], [0.76, 0.76], [0.76, -0.76]]:
			r.box(p[0], h + 0.02, p[1], 0.15, 0.22, 0.15, r.glow("ffe27a"))
			r.box(p[0], h + 0.24, p[1], 0.2, 0.06, 0.2, trim())
	if level >= 8:
		for p in [[-0.7, 0.7], [0.7, 0.7], [0.7, -0.7], [-0.7, -0.7]]:
			r.pyramid(p[0], h + 0.5, p[1], 0.2, 0.55, gold)
	if level >= 9:
		r.box(0.34, h * 0.42, 0.7, 0.14, h * 0.3, 0.04, gold)
		flag(-0.75, h + 0.5, -0.75, "e8bc44", 1.4)
	if level >= 10:
		var top := h + 2.55
		r.cyl(0, top, 0, 0.0, 0.2, 0.26, r.glow("8ff6ff"), 4)
		r.cyl(0, top + 0.26, 0, 0.2, 0.0, 0.26, r.glow("c8fbff"), 4)

func _walls(t: int) -> void:
	var h := 0.75 + t * 0.14
	if r.want("wall_%d" % t):
		if t == 0:
			for k in 5:
				for e in [[-0.4 + k * 0.2, 0.4], [0.4, -0.4 + k * 0.2], [-0.4 + k * 0.2, -0.4], [-0.4, -0.4 + k * 0.2]]:
					r.cyl(e[0], 0, e[1], 0.1, 0.1, h + 0.1 * (k % 2), r.mat("8d5c34", 3, DARK), 6)
					r.cyl(e[0], h + 0.1 * (k % 2), e[1], 0.1, 0.0, 0.16, r.mat("b07a48"), 6)
			r.box(0, 0, 0, 0.8, h - 0.1, 0.8, wood())
		else:
			var c: String = [STONE, "9b9488", "b0aba0"][t]
			r.box(0, 0, 0, 0.98, h, 0.98, stone(c))
			for e in [[-0.35, 0.35], [0.35, 0.35], [0.35, -0.35], [-0.35, -0.35]]: r.box(e[0], h, e[1], 0.28, 0.2, 0.28, stone(c))
			if t == 2: r.box(0, 0.2, 0.5, 0.28, 0.45, 0.03, r.mat("3f6fa8"))
		await r.shot("wall_%d" % t, 1, 70, 80, t == 0)
	if r.want("gate_%d" % t):
		var m: Material = wood() if t == 0 else stone()
		r.box(-0.38, 0, 0, 0.24, h + 0.45, 0.9, m)
		r.box(0.38, 0, 0, 0.24, h + 0.45, 0.9, m)
		r.box(0, h + 0.2, 0, 1.0, 0.25, 0.9, m)
		r.box(0, 0, 0.3, 0.52, h + 0.2, 0.06, r.mat("6a3f22", 3, DARK))
		r.box(0, 0.3, 0.34, 0.52, 0.07, 0.04, r.mat("4d4a52"))
		if t > 0: r.gable(0, h + 0.45, 0, 1.0, 0.4, 0.9, roofc(t), m)
		await r.shot("gate_%d" % t, 1, 76, 100)

func _hall(t: int) -> void:
	if not r.want("town_hall_%d" % t): return
	r.rng.seed = 3
	r.box(0, 0, 0, 3.8, 0.1, 3.8, stone("9c958a"))
	if t == 0:
		cottage(-0.35, -0.5, 2.5, 1.9, 1.35, 1, true, roofc(0), 1.35)
		cottage(0.35, 0.35, 1.2, 1.7, 1.2, 1, false, roofc(0), 0.95)
		r.box(-1.25, 0.1, -1.1, 0.85, 2.7, 0.85, r.mat(CREAM, 4))
		r.pyramid(-1.25, 2.8, -1.1, 1.15, 1.0, roofc(0))
		door_z(0.35, 0.2, 1.21, 0.5, 0.9)
		for p in [[-1.2, 0.46], [-0.6, 0.46]]: window_z(p[0], 0.75, p[1])
		window_x(0.96, 0.7, 0.7)
		window_x(0.91, 0.7, -0.8)
		flag(-1.25, 3.7, -1.1, "e8c14a", 0.8)
	else:
		var c: String = [STONE, "a89a82", "b3a68e"][t]
		var wh := 0.9 + t * 0.15
		var rr := roofc(t)
		# muros do pátio
		r.box(0, 0.1, 1.55, 3.1, wh, 0.3, stone(c))
		r.box(1.55, 0.1, 0, 0.3, wh, 3.1, stone(c))
		for k in 7:
			r.box(-1.3 + k * 0.43, wh + 0.1, 1.55, 0.22, 0.18, 0.3, stone("c0b49c"))
			r.box(1.55, wh + 0.1, -1.3 + k * 0.43, 0.3, 0.18, 0.22, stone("c0b49c"))
		# torreão central
		var kh := 1.9 + t * 0.35
		r.box(-0.45, 0.1, -0.45, 1.9, kh, 1.9, stone(c))
		r.gable(-0.45, kh + 0.1, -0.45, 1.9, 1.15, 1.9, rr, r.mat(CREAM, 4), true)
		door_z(-0.45, 0.15, 0.51, 0.5, 0.95)
		window_z(-1.0, 1.3, 0.51)
		window_z(0.1, 1.3, 0.51)
		window_x(0.51, 1.3, -0.1)
		window_x(0.51, 1.3, -0.8)
		# torres de canto
		var th := 1.9 + t * 0.4
		for p in [[-1.5, 1.5], [1.5, -1.5], [1.5, 1.5]]:
			var low := 0.5 if p[0] == 1.5 and p[1] == 1.5 else 0.0
			r.box(p[0], 0, p[1], 0.8, th - low, 0.8, stone(c))
			r.box(p[0], th - low, p[1], 1.0, 0.26, 1.0, stone("c0b49c"))
			r.pyramid(p[0], th - low + 0.26, p[1], 1.1, 0.95, rr)
			window_z(p[0], th - low - 0.55, p[1] + 0.41)
			window_x(p[0] + 0.41, th - low - 0.55, p[1])
		flag(-1.5, th + 1.2, 1.5, "b5432f" if t == 2 else "e8c14a", 0.7)
		flag(1.5, th + 1.2, -1.5, "b5432f" if t == 2 else "e8c14a", 0.7)
		r.box(0, 0.1, 1.72, 0.75, wh * 0.85, 0.06, r.mat("5c3820", 3, DARK))
		r.box(0, 0.02, 1.95, 0.75, 0.07, 0.45, r.mat("8d5c34", 8, DARK))
		barrel(0.95, 0.9, 0.1)
		crate(0.9, 0.45, 0.3, 0.1)
		if t == 2:
			r.box(-0.45, kh + 1.0, -0.45, 0.5, 0.7, 0.5, stone(c))
			r.pyramid(-0.45, kh + 1.7, -0.45, 0.75, 0.8, rr)
			flag(-0.45, kh + 2.45, -0.45, "e8c14a", 0.7)
	await r.shot("town_hall_%d" % t, 4, 240, 270)

func _barracks(t: int) -> void:
	if not r.want("barracks_%d" % t): return
	r.box(0, 0, 0, 2.8, 0.05, 2.8, r.mat("a8895c", 10))
	cottage(-0.45, -0.7, 1.7, 1.1, 1.05 + t * 0.15, t, true, roofc(t), 0.9)
	door_z(-0.5, 0.2, -0.14, 0.5, 0.85)
	window_z(-1.0, 0.65, -0.14)
	window_x(0.41, 0.65, -0.7)
	r.box(1.0, 0, -1.0, 0.7, 1.7 + t * 0.4, 0.7, stone() if t > 0 else wood())
	r.pyramid(1.0, 1.7 + t * 0.4, -1.0, 1.0, 0.8, roofc(t))
	for k in 2:
		var x := -0.9 + k * 0.6
		r.box(x, 0, 0.75, 0.07, 0.55, 0.07, trim())
		for q in [[0.27, "d9d2c0"], [0.19, "b5432f"], [0.09, "f0e6d0"]]:
			r.add(_disc(q[0]), Vector3(x, 0.62, 0.8 + 0.03 * (0.27 - q[0]) * 10), r.mat(q[1]), Vector3(PI / 2, 0, 0))
	r.cyl(0.55, 0.02, 0.6, 0.5, 0.5, 0.05, r.mat("d8b56a", 10), 16)
	r.box(1.05, 0, 0.35, 0.07, 0.7, 0.07, trim())
	for k in 3: r.beam(Vector3(0.95 + k * 0.1, 0, 0.5), Vector3(1.0 + k * 0.1, 0.95, 0.35), 0.04, r.mat("c9ced6"))
	fence_x(-1.35, 0.1, 1.35)
	fence_z(-0.4, 1.35, 1.35)
	flag(-1.2, 1.2, -1.15, "b5432f", 1.3)
	await r.shot("barracks_%d" % t, 3, 180, 180)

func _sites() -> void:
	for n in [1, 2, 3, 4]:
		if r.want("site_%d" % n):
			var s: float = n * 0.9
			r.box(0, 0, 0, s, 0.08, s, r.mat("8a6238", 10))
			for e in [[-1, 1], [1, 1], [1, -1], [-1, -1]]: r.box(e[0] * s * 0.42, 0, e[1] * s * 0.42, 0.1, 0.5 + n * 0.28, 0.1, r.mat("a8713c"))
			for y in [0.35 + n * 0.1, 0.5 + n * 0.22]:
				r.box(0, y, s * 0.42, s * 0.9, 0.07, 0.07, r.mat("c08a50"))
				r.box(s * 0.42, y, 0, 0.07, 0.07, s * 0.9, r.mat("c08a50"))
			if n > 1:
				r.box(-s * 0.1, 0.05, -s * 0.1, s * 0.5, 0.4, s * 0.5, stone())
				crate(s * 0.2, s * 0.25, 0.26, 0.05)
				r.beam(Vector3(-s * 0.1, 0, s * 0.5), Vector3(-s * 0.1, 0.5 + n * 0.22, s * 0.36), 0.08, r.mat("c08a50"))
			await r.shot("site_%d" % n, n, 50 * n + 40, 24 * n + 90)
		if r.want("rubble_%d" % n):
			r.rng.seed = n
			for k in 14 * n:
				var x: float = r.rng.randf_range(-0.42, 0.42) * n
				var z: float = r.rng.randf_range(-0.42, 0.42) * n
				if k % 4 == 0: r.beam(Vector3(x, 0.05, z), Vector3(x + 0.4, 0.35, z - 0.2), 0.09, r.mat("4a3228"))
				else: r.box(x, 0, z, 0.26, r.rng.randf_range(0.1, 0.32), 0.22, r.mat("857c70", 7), r.rng.randf() * PI)
			await r.shot("rubble_%d" % n, n, 50 * n + 40, 24 * n + 60)

func _disc(rad: float) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = rad
	c.bottom_radius = rad
	c.height = 0.05
	c.radial_segments = 14
	return c
func _log(l: float) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.085
	c.bottom_radius = 0.085
	c.height = l
	c.radial_segments = 8
	return c
func _rock(x: float, z: float, s: float, c: String, y := 0.0) -> void:
	var m := SphereMesh.new()
	m.radius = s * 0.62
	m.height = s * 1.1
	m.radial_segments = 6
	m.rings = 3
	r.add(m, Vector3(x, y + s * 0.34, z), r.mat(c, 7), Vector3(r.rng.randf() * 0.5, r.rng.randf() * TAU, r.rng.randf() * 0.5))

func _nature() -> void:
	# copas: [id, cor, cor clara, tronco, escala, frutos]
	for s in [["oak_0", "3d7527", "639c36", 1.0, ""], ["oak_1", "356b28", "568f32", 1.15, ""], ["oak_2", "4a7a28", "76a23a", 0.85, ""], ["apple", "3d7527", "639c36", 0.95, "d8402e"],
		["dark_0", "2f5a4a", "4a8266", 1.1, ""], ["dark_1", "3a5a38", "5c8650", 1.0, ""]]:
		if not r.want(s[0]): continue
		r.rng.seed = hash(s[0])
		var k: float = s[3]
		r.cyl(0, 0, 0, 0.16 * k, 0.1 * k, 0.9 * k, r.mat("6b4428", 3, "3a2418"), 7)
		for a in 3: r.beam(Vector3(0, 0.03, 0), Vector3(cos(a * 2.1 + 0.6) * 0.27, 0, sin(a * 2.1 + 0.6) * 0.27), 0.08, r.mat("5c3a22"))
		for i in 80:
			var d: Vector3 = Vector3(r.rng.randfn(), r.rng.randfn(), r.rng.randfn()).normalized()
			var p: Vector3 = Vector3(d.x * 0.6, 1.4 + d.y * 0.5, d.z * 0.6) * k
			var up: float = clampf(d.y * 0.6 + 0.4 + r.rng.randf_range(-0.25, 0.25), 0, 1)
			r.ball(p.x, p.y, p.z, r.rng.randf_range(0.13, 0.24) * k, r.mat(Color(s[1]).lerp(Color(s[2]), snappedf(up, 0.25)).to_html(false), 5), 0.85)
		if s[4] != "":
			for i in 16:
				var d2: Vector3 = Vector3(absf(r.rng.randfn()) - 0.2, r.rng.randfn() * 0.8, absf(r.rng.randfn()) - 0.2).normalized()
				r.ball(d2.x * 0.78 * k, (1.4 + d2.y * 0.62) * k, d2.z * 0.78 * k, 0.08, r.mat(s[4]))
		await r.shot(s[0], 1, 90, 110)
	for s in [["pine_0", "2f6b3c", "4f9450", 1.0], ["pine_1", "2a5f3e", "478a50", 1.25], ["snowpine_0", "3a6b58", "eaf2f8", 1.0], ["snowpine_1", "33604f", "f4f8fc", 1.25]]:
		if not r.want(s[0]): continue
		r.rng.seed = hash(s[0])
		var k: float = s[3]
		r.cyl(0, 0, 0, 0.12, 0.08, 0.5, r.mat("6b4428", 3, "3a2418"), 7)
		var snow: bool = s[0].begins_with("snow")
		for lv in 6:
			var f := lv / 5.0
			var rad := lerpf(0.62, 0.14, f) * k
			var y := (0.45 + f * 1.45) * k
			for i in 16 - lv * 2:
				var a: float = i * TAU / (16 - lv * 2) + lv
				var c := Color(s[1]).lerp(Color(s[2]), (r.rng.randf_range(0.6, 1.0) if r.rng.randf() > 0.22 else 0.15) if snow else snappedf(f * 0.6 + r.rng.randf() * 0.4, 0.25))
				r.beam(Vector3(0, y + 0.2 * k, 0), Vector3(cos(a) * rad, y - 0.12, sin(a) * rad), 0.17 * k * (1.0 - f * 0.4), r.mat(c.to_html(false), 5))
		r.cyl(0, 1.95 * k, 0, 0.12 * k, 0.0, 0.35 * k, r.mat(s[2], 5), 6)
		await r.shot(s[0], 1, 90, 130)
	for s in [["dead_0", 1], ["dead_1", 2]]:
		if not r.want(s[0]): continue
		r.rng.seed = s[1] * 7
		var m: Material = r.mat("5a4a48", 3, "2e2428")
		r.cyl(0, 0, 0, 0.16, 0.08, 1.1, m, 6)
		for i in 7:
			var a: float = i * 2.4
			var e := Vector3(cos(a) * 0.5, 1.2 + r.rng.randf() * 0.6, sin(a) * 0.5)
			r.beam(Vector3(0, 0.7 + i * 0.06, 0), e, 0.08, m)
			r.beam(e, e + Vector3(cos(a + 1) * 0.25, 0.3, sin(a + 1) * 0.25), 0.05, m)
		await r.shot(s[0], 1, 90, 110)
	if r.want("palm"):
		for i in 6: r.cyl(i * 0.03, i * 0.22, 0, 0.1, 0.085, 0.24, r.mat("9a7040", 8, "5a3a22"), 7)
		for i in 9:
			var a := i * TAU / 9
			r.beam(Vector3(0.18, 1.4, 0), Vector3(0.18 + cos(a) * 0.4, 1.6, sin(a) * 0.4), 0.12, r.mat("5fa03c", 5))
			r.beam(Vector3(0.18 + cos(a) * 0.4, 1.6, sin(a) * 0.4), Vector3(0.18 + cos(a) * 0.8, 1.25, sin(a) * 0.8), 0.12, r.mat("4a8a34", 5))
		await r.shot("palm", 1, 100, 110)
	if r.want("cactus"):
		r.cyl(0, 0, 0, 0.14, 0.13, 0.9, r.mat("5f9a44", 3, "35652c"), 8)
		r.ball(0, 0.9, 0, 0.13, r.mat("5f9a44", 5))
		for q in [[0.3, 0.4], [-0.3, 0.55]]:
			r.box(q[0] / 2, q[1], 0, 0.3, 0.12, 0.12, r.mat("5f9a44", 5))
			r.box(q[0], q[1], 0, 0.14, 0.4, 0.14, r.mat("6fa850", 5))
		r.ball(0, 1.04, 0, 0.07, r.mat("e86a8a"))
		await r.shot("cactus", 1, 60, 70)
	for s in [["rock_0", "97928e"], ["rock_1", "8c8a90"], ["iron", "86808a"], ["gold", "8f887c"], ["snowrock", "aab4c4"], ["sandrock", "c09a64"]]:
		if not r.want(s[0]): continue
		r.rng.seed = hash(s[0])
		_rock(-0.12, -0.1, 0.85, s[1])
		_rock(0.28, 0.12, 0.6, s[1])
		_rock(-0.2, 0.3, 0.45, s[1])
		_rock(0.05, 0.42, 0.25, s[1])
		if s[0] in ["iron", "gold"]:
			var c: String = "e07a3c" if s[0] == "iron" else "ffd23e"
			for i in 22:
				var a: float = r.rng.randf_range(-0.6, 2.1)
				var q: float = r.rng.randf_range(0.36, 0.62)
				_rock(cos(a) * q, sin(a) * q, 0.14, c, r.rng.randf_range(0.02, 0.42))
		await r.shot(s[0], 1, 70, 70)
	for s in [["berry", "4c8a32", "e0324a"], ["shrub", "4f9038", ""], ["flowers", "5a9a3c", "f0e060"], ["mushroom", "3f7050", "e05a7a"]]:
		if not r.want(s[0]): continue
		r.rng.seed = hash(s[0])
		for i in 22 if s[0] != "flowers" else 9:
			r.ball(r.rng.randf_range(-0.3, 0.3), r.rng.randf_range(0.08, 0.42 if s[0] != "flowers" else 0.1), r.rng.randf_range(-0.3, 0.3), 0.15, r.mat(Color(s[1]).lightened(snappedf(r.rng.randf() * 0.2, 0.05)).to_html(false), 5))
		if s[2] != "":
			for i in 16: r.ball(r.rng.randf_range(-0.36, 0.42), r.rng.randf_range(0.15, 0.5 if s[0] != "flowers" else 0.28), r.rng.randf_range(-0.36, 0.42), 0.065, r.mat(s[2] if i % 3 or s[0] != "flowers" else "e87aa0"))
		await r.shot(s[0], 1, 60, 56)

func _cliffs() -> void:
	for s: Array in [["grass", "4c7c2e", "8a6238", "5e4430"], ["snow", "cdd8e6", "8a93a8", "5c6478"], ["sand", "bf9e64", "b5824c", "8a5c38"], ["rock", "8e8a84", "7c766e", "524c4c"]]:
		for lv in [1, 2]:
			var id := "cliff_%s_%d" % [s[0], lv]
			if not r.want(id): continue
			var h: float = 0.9 * lv
			r.box(0, 0, 0, 1.0, h, 1.0, r.mat(s[2], 9, s[3]))
			r.box(0, h - 0.1, 0, 1.0, 0.101, 1.0, r.mat(s[1], 10))
			await r.shot(id, 1, 54, 100, false)

func _props() -> void:
	if r.want("well"):
		r.cyl(0, 0, 0, 0.42, 0.42, 0.4, stone(), 12)
		r.cyl(0, 0.38, 0, 0.3, 0.3, 0.04, r.mat("3f78c9"), 12)
		for s in [-1, 1]: r.box(s * 0.36, 0, 0, 0.08, 1.1, 0.08, trim())
		r.gable(0, 1.1, 0, 0.7, 0.35, 1.0, roofc(1), wood(), true)
		await r.shot("well", 1, 70, 90)
	for s in [["stall_red", "c8402f"], ["stall_blue", "3f7fb8"]]:
		if not r.want(s[0]): continue
		r.box(0, 0, 0, 1.1, 0.42, 0.6, wood())
		for p in [[-0.5, -0.28], [0.5, -0.28], [-0.5, 0.28], [0.5, 0.28]]: r.box(p[0], 0, p[1], 0.06, 1.0, 0.06, trim())
		for k in 6: r.beam(Vector3(-0.5 + k * 0.2, 1.15, -0.4), Vector3(-0.5 + k * 0.2, 0.9, 0.45), 0.19, r.mat(s[1] if k % 2 == 0 else "f0e6d0"))
		for k in 8: r.ball(-0.42 + k * 0.12, 0.47, 0.1 + (k % 2) * 0.1, 0.07, r.mat(["d8402e", "f0b040", "6da53c"][k % 3]))
		await r.shot(s[0], 1, 90, 90)
	if r.want("chest"):
		r.box(0, 0, 0, 0.6, 0.3, 0.42, wood())
		var c := CylinderMesh.new()
		c.top_radius = 0.21
		c.bottom_radius = 0.21
		c.height = 0.6
		r.add(c, Vector3(0, 0.3, 0), wood(), Vector3(0, 0, PI / 2))
		for k in [-0.2, 0.2]: r.box(k, 0, 0, 0.07, 0.46, 0.46, r.mat("e8b83a"))
		r.box(0, 0.22, 0.22, 0.14, 0.16, 0.05, r.mat("ffe27a"))
		await r.shot("chest", 1, 50, 50)
	if r.want("crystal"):
		r.rng.seed = 2
		for q in [[0, 0, 0.34, 2.5, "6a5cf0", -0.12], [-0.45, 0.2, 0.2, 1.3, "8a5cf0", -0.3], [0.5, -0.1, 0.22, 1.5, "4c8cf0", 0.35], [0.1, 0.5, 0.14, 0.7, "c07af0", 0.2], [-0.2, -0.5, 0.16, 1.0, "5c6cf0", 0.0]]:
			var h: float = q[3]
			for part in 2:
				var c := CylinderMesh.new()
				c.bottom_radius = q[2]
				c.top_radius = q[2] if part == 0 else 0.0
				c.height = h * 0.75 if part == 0 else h * 0.25
				c.radial_segments = 6
				var n: MeshInstance3D = r.add(c, Vector3.ZERO, r.mat(q[4] if part == 0 else Color(q[4]).lightened(0.55).to_html(false), 7) if part == 0 else r.glow("c8f4ff"))
				n.transform = Transform3D(Basis(Vector3(1, 0, -1).normalized(), q[5]), Vector3(q[0], 0, q[1])) * Transform3D(Basis(), Vector3(0, h * 0.375 if part == 0 else h * 0.875, 0))
		for k in 8: _rock(cos(k * 0.8) * 0.75, sin(k * 0.8) * 0.75, 0.2, "6a6478")
		await r.shot("crystal", 2, 130, 140)
	if r.want("ruin"):
		r.rng.seed = 8
		r.box(-0.6, 0, -0.2, 0.4, 1.7, 0.4, stone("9a968a"))
		r.box(0.5, 0, -0.5, 0.4, 1.0, 0.4, stone("9a968a"))
		r.box(-0.1, 1.5, -0.25, 1.0, 0.3, 0.4, stone("8a867a"))
		r.box(0.6, 0, 0.5, 0.35, 0.45, 0.35, stone("9a968a"))
		for k in 10: r.box(r.rng.randf_range(-0.8, 0.8), 0, r.rng.randf_range(-0.2, 0.8), 0.24, 0.14, 0.2, r.mat("8a867a", 7), r.rng.randf() * 3)
		bush(-0.5, 0.35, 0.16)
		bush(0.2, -0.2, 0.14)
		await r.shot("ruin", 2, 130, 120)
	if r.want("tent"):
		r.gable(0, 0, 0, 1.3, 1.1, 1.3, r.mat("7a4a3c", 3, "4a2a28"), r.mat("5c3830"))
		r.box(0, 0, 0.66, 0.4, 0.75, 0.04, r.mat("1c1218"))
		for k in 3: r.cyl(-0.5 + k * 0.5, 0, 0.95, 0.05, 0.0, 0.5, r.mat("e6dcc4"), 5)
		r.ball(0.75, 0.15, 0.7, 0.14, r.mat("e6dcc4"))
		await r.shot("tent", 2, 120, 110)
	if r.want("campfire"):
		for k in 7: _rock(cos(k * 0.9) * 0.3, sin(k * 0.9) * 0.3, 0.16, "77737a")
		r.cyl(0, 0.05, 0, 0.17, 0.0, 0.5, r.glow("ffa030"), 6)
		r.cyl(0, 0.05, 0.05, 0.1, 0.0, 0.3, r.glow("ffe070"), 6)
		await r.shot("campfire", 1, 50, 50)
	if r.want("lamp"):
		r.box(0, 0, 0, 0.07, 1.15, 0.07, trim())
		r.box(0.12, 1.1, 0, 0.3, 0.05, 0.05, trim())
		r.box(0.24, 0.88, 0, 0.16, 0.2, 0.16, r.glow("ffd060"))
		await r.shot("lamp", 1, 40, 60)
	if r.want("sign"):
		r.box(0, 0, 0, 0.08, 0.8, 0.08, trim())
		r.box(0, 0.5, 0.05, 0.6, 0.26, 0.05, wood())
		await r.shot("sign", 1, 50, 46)
	if r.want("barrels"):
		barrel(-0.2, 0.1)
		barrel(0.15, 0.2)
		crate(0.05, -0.2, 0.34)
		await r.shot("barrels", 1, 60, 50)
	if r.want("rail_x"):
		for k in 3: r.box(-0.4 + k * 0.4, 0, 0, 0.18, 0.42, 0.2, stone("b0a898"))
		r.box(0, 0.12, 0, 1.0, 0.16, 0.14, stone())
		await r.shot("rail_x", 1, 60, 50)
	if r.want("rail_z"):
		for k in 3: r.box(0, 0, -0.4 + k * 0.4, 0.2, 0.42, 0.18, stone("b0a898"))
		r.box(0, 0.12, 0, 0.14, 0.16, 1.0, stone())
		await r.shot("rail_z", 1, 60, 50)
	if r.want("bones"):
		r.ball(0, 0.12, 0, 0.14, r.mat("e6dcc4"))
		for k in 4: r.beam(Vector3(-0.3 + k * 0.12, 0.03, 0.25), Vector3(-0.2 + k * 0.12, 0.2, 0.05), 0.04, r.mat("d8ceb4"))
		await r.shot("bones", 1, 44, 36)

## Modela as montarias em 3D e grava quadros em 5 direções (as outras 3 são espelhadas).
## godot --path . res://tools/render_mounts.tscn -- all <parte> <partes>
## Direções: 0 leste, 1 sudeste, 2 sul, 7 nordeste, 6 norte. Quadro 0 parado; 1 a 8 trote.
extends "res://tools/render_scenery.gd"

const LOOK := [
	{"coat": "8d7b6c", "leg": "6e5e54", "mane": "3c322e", "muzzle": "c2b3a2", "cloth": "7a5a34", "size": 0.86, "ear": 0.22},
	{"coat": "9a5a2c", "leg": "7a441f", "mane": "2e1c16", "muzzle": "b57a48", "cloth": "3a5fa8", "size": 1.0, "ear": 0.1},
	{"coat": "3e3a48", "leg": "2e2a38", "mane": "e4ded2", "muzzle": "6a6474", "cloth": "a8302c", "size": 1.08, "ear": 0.1},
]
const YAW := {0: 45.0, 1: 0.0, 2: -45.0, 6: 135.0, 7: 90.0}

func build_all() -> void:
	for tier in 3:
		for dir in YAW:
			for f in 9:
				for head_only in ([false, true] if dir in [1, 2] else [false]):
					_horse(LOOK[tier], tier, f, head_only)
					root.rotation.y = deg_to_rad(YAW[dir])
					root.scale = Vector3.ONE * LOOK[tier].size * 1.18
					await shot("mount_%d_%d_%d%s" % [tier, dir, f, "_head" if head_only else ""], 1, 128, 112)
					root.rotation.y = 0.0

func _ellipsoid(at: Vector3, radius: Vector3, m: Material, tilt := 0.0) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	add(s, at, m, Vector3(0, 0, tilt), radius)

func _limb(a: Vector3, b: Vector3, r0: float, r1: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = a.distance_to(b)
	c.radial_segments = 8
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD).normalized()
	var node := add(c, (a + b) / 2.0, m)
	node.basis = Basis(side, up, side.cross(up))

## Cavalo de frente para +X. "head_only" desenha só pescoço e cabeça, para ficar por cima do cavaleiro.
func _horse(look: Dictionary, tier: int, f: int, head_only: bool) -> void:
	var coat := mat(look.coat)
	var dark := mat(look.leg)
	var mane := mat(look.mane)
	var a := TAU * (f - 1) / 8.0
	var walk := 0.0 if f == 0 else 1.0
	var bob := absf(sin(a * 2.0)) * 0.03 * walk
	var nod := sin(a * 2.0) * 0.025 * walk
	if not head_only:
		# pernas em trote: diagonais juntas; o joelho dobra quando o casco sobe
		var i := 0
		for p: Vector2 in [Vector2(0.27, 0.13), Vector2(0.27, -0.13), Vector2(-0.29, 0.13), Vector2(-0.29, -0.13)]:
			var t := a + (0.0 if i in [0, 3] else PI)
			var lift := maxf(0.0, cos(t)) * walk
			var hip := Vector3(p.x, 0.46 + bob, p.y)
			var hoof := Vector3(p.x + sin(t) * 0.19 * walk, 0.04 + lift * 0.14, p.y)
			var knee := hip.lerp(hoof, 0.52) + Vector3((0.09 if p.x > 0 else -0.09) * lift + (-0.02 if p.x < 0 else 0.0), 0.0, 0)
			_limb(knee, hip, 0.05, 0.085, coat)
			_limb(hoof, knee, 0.038, 0.048, dark)
			_limb(hoof + Vector3(0, -0.04, 0), hoof + Vector3(0.015, 0.035, 0), 0.062, 0.048, mat("221a1e"))
			i += 1
		_ellipsoid(Vector3(0.0, 0.53 + bob, 0), Vector3(0.38, 0.19, 0.19), coat)
		_ellipsoid(Vector3(0.24, 0.55 + bob, 0), Vector3(0.18, 0.2, 0.18), coat)
		_ellipsoid(Vector3(-0.25, 0.56 + bob, 0), Vector3(0.2, 0.2, 0.2), coat)
		var swish := sin(a) * 0.07 * walk
		_limb(Vector3(-0.43, 0.62 + bob, 0), Vector3(-0.54, 0.46 + bob, swish), 0.055, 0.075, mane)
		_limb(Vector3(-0.54, 0.46 + bob, swish), Vector3(-0.55, 0.2 + bob, swish * 1.6), 0.075, 0.02, mane)
		# manta, sela e, no corcel, peitoral dourado
		var cloth := mat(look.cloth)
		_ellipsoid(Vector3(-0.03, 0.6 + bob, 0), Vector3(0.19, 0.145, 0.205), cloth)
		_ellipsoid(Vector3(-0.03, 0.72 + bob, 0), Vector3(0.13, 0.05, 0.11), mat("5a361f"))
		box(-0.15, 0.72 + bob, 0, 0.05, 0.07, 0.17, mat("472a18"))
		for side in [1.0, -1.0]:
			_limb(Vector3(-0.03, 0.66 + bob, 0.2 * side), Vector3(0.0, 0.42 + bob, 0.22 * side), 0.012, 0.012, mat("2e1c12"))
			box(0.0, 0.38 + bob, 0.22 * side, 0.08, 0.05, 0.04, mat("c8a84a"))
		if tier == 2:
			_ellipsoid(Vector3(0.33, 0.52 + bob, 0), Vector3(0.1, 0.13, 0.19), mat("e0b84a"))
	var base := Vector3(0.3, 0.58 + bob, 0)
	var top := Vector3(0.52, 0.9 + bob + nod, 0)
	_limb(base, top, 0.14, 0.085, coat)
	_ellipsoid(top + Vector3(0.05, 0.02, 0), Vector3(0.11, 0.095, 0.095), coat)
	_limb(top + Vector3(0.08, 0.01, 0), top + Vector3(0.25, -0.1, 0), 0.085, 0.052, coat)
	_ellipsoid(top + Vector3(0.25, -0.1, 0), Vector3(0.062, 0.055, 0.06), mat(look.muzzle))
	for side in [1.0, -1.0]:
		ball(top.x + 0.11, top.y + 0.045, 0.078 * side, 0.024, mat("18121c"))
		_limb(top + Vector3(0.0, 0.07, 0.055 * side), top + Vector3(-0.02, 0.07 + look.ear, 0.085 * side), 0.036, 0.004, coat)
		_limb(top + Vector3(0.1, 0.0, 0.085 * side), top + Vector3(0.21, -0.08, 0.06 * side), 0.012, 0.012, mat("2e1c12"))
	for k in 6:
		var p := base.lerp(top, k / 5.0) + Vector3(-0.1, 0.09, 0)
		_ellipsoid(p, Vector3(0.06, 0.075, 0.035), mane, 0.55)
	_ellipsoid(top + Vector3(0.02, 0.1, 0), Vector3(0.07, 0.045, 0.045), mane)

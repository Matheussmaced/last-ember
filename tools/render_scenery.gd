## Modela o cenário em 3D e grava sprites pixel art isométricos em assets/scenery.
## Precisa de janela (GPU): godot --path . res://tools/render_scenery.tscn [-- filtro]
extends Node

const OUT := "res://assets/scenery/"
const PPU := 33.9411 # 48 px por diagonal de célula
const SS := 4
const OUTLINE := Color("1d1622")
var vp: SubViewport
var cam: Camera3D
var root: Node3D
var rng := RandomNumberGenerator.new()
var shader: Shader = preload("res://tools/pixel_mat.gdshader")
var meta := {}
var mats := {}
var only := ""
var part := 0
var parts := 1
var count := 0

func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		var a := OS.get_cmdline_user_args()
		only = "" if a[0] == "all" else a[0]
		if a.size() > 2:
			part = int(a[1])
			parts = int(a[2])
	DirAccess.make_dir_recursive_absolute(OUT)
	vp = SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.1
	cam.far = 60.0
	vp.add_child(cam)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.64, 0.8)
	env.environment.ambient_light_energy = 0.36
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(-2.2, 5.0, 3.6), Vector3.ZERO)
	sun.light_energy = 0.66
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.03
	vp.add_child(sun)
	root = Node3D.new()
	vp.add_child(root)
	await build_all()
	var f := FileAccess.open(OUT + "part_%d.json" % part, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	print("SCENERY_OK ", meta.size())
	get_tree().quit()

func build_all() -> void:
	var models := SceneryModels.new()
	models.r = self
	await models.build_all()

func mat(c: String, pat := 0, c2 := "2a1c1c") -> ShaderMaterial:
	var key := "%s|%d|%s" % [c, pat, c2]
	if not mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("col", Color(c))
		m.set_shader_parameter("col2", Color(c2))
		m.set_shader_parameter("pat", pat)
		mats[key] = m
	return mats[key]

## Material que brilha: vira a camada "_lit" à noite.
func glow(c := "ffcf5a") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c)
	return m

func add(mesh: Mesh, pos: Vector3, m: Material, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	n.rotation = rot
	n.scale = scl
	root.add_child(n)
	return n

## Caixa apoiada em y.
func box(x: float, y: float, z: float, sx: float, sy: float, sz: float, m: Material, ry := 0.0) -> void:
	var b := BoxMesh.new()
	b.size = Vector3(sx, sy, sz)
	add(b, Vector3(x, y + sy / 2, z), m, Vector3(0, ry, 0))

func cyl(x: float, y: float, z: float, r0: float, r1: float, h: float, m: Material, sides := 14) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	add(c, Vector3(x, y + h / 2, z), m)

func ball(x: float, y: float, z: float, rad: float, m: Material, sy := 1.0) -> void:
	var s := SphereMesh.new()
	s.radius = rad
	s.height = rad * 2
	s.radial_segments = 10
	s.rings = 6
	add(s, Vector3(x, y, z), m, Vector3.ZERO, Vector3(1, sy, 1))

## Viga entre dois pontos.
func beam(a: Vector3, b: Vector3, t: float, m: Material) -> void:
	var bx := BoxMesh.new()
	bx.size = Vector3(t, t, a.distance_to(b))
	var n := add(bx, (a + b) / 2, m)
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT
	n.look_at_from_position((a + b) / 2, b, up)

## Telhado de duas águas; cumeeira ao longo de Z (ou X se along_x).
func gable(x: float, y: float, z: float, w: float, h: float, d: float, roofm: Material, wallm: Material, along_x := false, over := 0.14) -> void:
	var p := PrismMesh.new()
	p.size = Vector3(w, h, d)
	var ry := PI / 2 if along_x else 0.0
	add(p, Vector3(x, y + h / 2, z), wallm, Vector3(0, ry, 0))
	var ang := atan2(h, w / 2)
	var ln := Vector2(w / 2, h).length() + over
	for s in [-1.0, 1.0]:
		var b := BoxMesh.new()
		b.size = Vector3(ln, 0.09, d + over * 2)
		var mid := Vector2(s * cos(ang) * ln / 2, h - sin(ang) * ln / 2 + 0.05)
		var n := add(b, Vector3.ZERO, roofm)
		var basis := Basis(Vector3.UP, ry)
		n.transform = Transform3D(basis * Basis(Vector3.BACK, -s * ang), Vector3(x, y, z) + basis * Vector3(mid.x, mid.y, 0))

## Telhado em pirâmide.
func pyramid(x: float, y: float, z: float, w: float, h: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = w * 0.7071
	c.top_radius = 0.0
	c.height = h
	c.radial_segments = 4
	c.rings = 1
	add(c, Vector3(x, y + h / 2, z), m, Vector3(0, PI / 4, 0))

func want(id: String) -> bool:
	return only == "" or id.begins_with(only)

## Renderiza o conteúdo de root; n = lado da base em células.
func shot(id: String, n: float, w: int, h: int, outline := true) -> void:
	count += 1
	if count % parts != part:
		for c in root.get_children():
			c.free()
		return
	vp.size = Vector2i(w * SS, h * SS)
	cam.size = h / PPU
	var fwd := Vector3(-1, -sqrt(2.0) * tan(PI / 6), -1).normalized()
	var right := Vector3(1, 0, -1).normalized()
	var up := right.cross(fwd)
	var oy := h - n * 12.0 - 6.0
	var center := up * ((oy - h / 2.0) / PPU)
	cam.look_at_from_position(center - fwd * 30.0, center, Vector3.UP)
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var big := vp.get_texture().get_image()
	big.convert(Image.FORMAT_RGBA8)
	var o := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var lit := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var any := false
	for y in h:
		for x in w:
			var c := Vector3.ZERO
			var a := 0
			for j in SS:
				for i in SS:
					var p := big.get_pixel(x * SS + i, y * SS + j)
					if p.a > 0.5:
						c += Vector3(p.r, p.g, p.b)
						a += 1
			if a < SS * SS / 2:
				continue
			c /= a
			var q := Color(roundf(c.x * 24) / 24, roundf(c.y * 24) / 24, roundf(c.z * 24) / 24)
			if not (q.v > 0.93 and q.s > 0.35):
				q = Color.from_hsv(q.h, q.s * 0.84, q.v * 0.95)
			o.set_pixel(x, y, q)
			if q.v > 0.93 and q.s > 0.35:
				lit.set_pixel(x, y, q)
				any = true
	if outline:
		var src: Image = o.duplicate()
		for y in h:
			for x in w:
				if src.get_pixel(x, y).a > 0.5:
					continue
				for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var nx: int = x + d[0]
					var ny: int = y + d[1]
					if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.5:
						o.set_pixel(x, y, OUTLINE)
						break
	var u := o.get_used_rect()
	if u.position.x <= 0 or u.position.y <= 0 or u.end.x >= w or u.end.y >= h:
		print("CORTADO ", id, " ", u, " de ", w, "x", h)
	o.get_region(u).save_png(OUT + id + ".png")
	if any:
		lit.get_region(u).save_png(OUT + id + "_lit.png")
	meta[id] = {"x": w / 2 - u.position.x, "y": int(oy) - u.position.y, "lit": any}
	for c in root.get_children():
		root.remove_child(c)
		c.free()

## Texturas de terreno (atlas 128x128 por tipo) e peças de interface.
## Uso: godot --headless --path . --script res://tools/generate_ground.gd
extends SceneTree

const N := 128
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed = 77
	# ordem = MapGenerator.T
	var kinds := ["grass", "forest", "rock", "water", "path", "marsh", "sand", "snow", "cobble", "bridge", "ash"]
	var atlas := Image.create(N * kinds.size(), N, false, Image.FORMAT_RGBA8)
	for k in kinds.size():
		var t: Image = _tile(kinds[k])
		atlas.blit_rect(t, Rect2i(0, 0, N, N), Vector2i(k * N, 0))
	atlas.save_png("res://assets/ground.png")
	print("GROUND_OK")
	quit()

func _base(c: Color, spread: float, cell := 2, seed_v := 1) -> Image:
	var i := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 0.06
	var s := n.get_seamless_image(N, N)
	for y in N:
		for x in N:
			var v := s.get_pixel(x / cell * cell, y / cell * cell).r - 0.5
			var q := snappedf(v * 2.0, 0.34)
			i.set_pixel(x, y, c.lightened(q * spread) if q > 0 else c.darkened(-q * spread))
	return i

func _p(i: Image, x: int, y: int, c: Color) -> void:
	i.set_pixel(posmod(x, N), posmod(y, N), c)

func _tufts(i: Image, n: int, hi: Color, lo: Color) -> void:
	for k in n:
		var x := rng.randi() % N
		var y := rng.randi() % N
		_p(i, x, y, hi)
		_p(i, x + 1, y - 1, hi)
		_p(i, x - 1, y - 1, hi)
		_p(i, x, y + 1, lo)
		_p(i, x + 1, y + 1, lo)

func _tile(k: String) -> Image:
	var i: Image
	match k:
		"grass":
			i = _base(Color("5c9436"), 0.12, 2, 1)
			_tufts(i, 130, Color("7fb34a"), Color("467a2c"))
			for q in 12:
				var x := rng.randi() % N
				var y := rng.randi() % N
				var c: Color = [Color("f3ecd0"), Color("f0d65a"), Color("e89ab0")][q % 3]
				for d in [[0, 0], [1, 0], [0, 1], [1, 1]]: _p(i, x + d[0], y + d[1], c)
		"forest":
			i = _base(Color("4a7f34"), 0.16, 2, 2)
			_tufts(i, 170, Color("659a42"), Color("386829"))
			for q in 60: _p(i, rng.randi() % N, rng.randi() % N, Color("8a6a38"))
		"rock":
			i = _base(Color("87827a"), 0.16, 3, 3)
			for q in 70:
				var x := rng.randi() % N
				var y := rng.randi() % N
				for d in 3: _p(i, x + d, y, Color("a39d94"))
				for d in 3: _p(i, x + d, y + 1, Color("5f5a56"))
		"water":
			i = _base(Color("3d7ac4"), 0.09, 4, 4)
			for q in 34:
				var x := rng.randi() % N
				var y := rng.randi() % N
				for d in rng.randi_range(3, 8): _p(i, x + d, y, Color("78b4ea"))
		"path":
			i = _base(Color("b88550"), 0.12, 2, 5)
			for q in 90: _p(i, rng.randi() % N, rng.randi() % N, Color("96683c"))
			for q in 40:
				var x := rng.randi() % N
				var y := rng.randi() % N
				_p(i, x, y, Color("d4a670"))
				_p(i, x + 1, y, Color("d4a670"))
		"marsh":
			i = _base(Color("5d6b3c"), 0.2, 3, 6)
			_tufts(i, 90, Color("7d8a4a"), Color("424e30"))
			for q in 26:
				var x := rng.randi() % N
				var y := rng.randi() % N
				for d in 6: for e in 2: _p(i, x + d, y + e, Color("3f5c58"))
		"sand":
			i = _base(Color("dcb878"), 0.1, 2, 7)
			for q in 50:
				var x := rng.randi() % N
				var y := rng.randi() % N
				for d in 6: _p(i, x + d, y + (1 if d > 2 else 0), Color("c49a5c"))
		"snow":
			i = _base(Color("e2eaf4"), 0.07, 3, 8)
			for q in 60: _p(i, rng.randi() % N, rng.randi() % N, Color("ffffff"))
			for q in 40:
				var x := rng.randi() % N
				var y := rng.randi() % N
				for d in 4: _p(i, x + d, y, Color("bccadf"))
		"cobble", "bridge":
			i = Image.create(N, N, false, Image.FORMAT_RGBA8)
			var base := Color("96918a") if k == "cobble" else Color("aaa294")
			i.fill(base.darkened(0.42))
			var rw := 8
			for row in N / rw:
				var x := (row % 2) * 5
				var end := x + N
				while x < end:
					var w := rng.randi_range(8, 13)
					if end - x < 16: w = end - x
					var c := base.lightened(rng.randf() * 0.14) if rng.randf() > 0.5 else base.darkened(rng.randf() * 0.16)
					for yy in rw - 1:
						for xx in w - 1:
							if (xx == 0 or xx == w - 2) and (yy == 0 or yy == rw - 2): continue
							_p(i, x + xx, row * rw + yy, c.lightened(0.14) if yy == 0 else (c.darkened(0.14) if yy == rw - 2 else c))
					x += w
		"ash":
			i = _base(Color("4c4450"), 0.16, 2, 9)
			_tufts(i, 60, Color("6a5f6e"), Color("342e3a"))
			for q in 14: _p(i, rng.randi() % N, rng.randi() % N, Color("b070e0"))
	return i

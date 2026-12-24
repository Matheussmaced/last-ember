## Refaz só a textura de cinzas/lava do atlas do chão (tipo T.ASH, coluna 10): basalto manchado com
## veios de lava numa rede orgânica e sem emenda (antes havia uma faixa reta que virava listras no mapa).
## Uso: godot --headless --path . -s res://tools/generate_lava.gd
extends SceneTree

const N := 128
const COL := 10

func _init() -> void:
	var path := ProjectSettings.globalize_path("res://assets/ground.png")
	var atlas := Image.load_from_file(path)
	atlas.convert(Image.FORMAT_RGBA8)
	var cells := FastNoiseLite.new()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cells.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	cells.frequency = 0.04
	cells.seed = 41
	cells.fractal_type = FastNoiseLite.FRACTAL_NONE
	cells.domain_warp_enabled = true
	cells.domain_warp_fractal_type = FastNoiseLite.DOMAIN_WARP_FRACTAL_NONE
	cells.domain_warp_amplitude = 14.0
	cells.domain_warp_frequency = 0.03
	var crack := cells.get_seamless_image(N, N, false, false, 0.2)
	var mott := FastNoiseLite.new()
	mott.seed = 5
	mott.frequency = 0.07
	var m := mott.get_seamless_image(N, N)
	var big := FastNoiseLite.new()
	big.seed = 12
	big.frequency = 0.03
	var b := big.get_seamless_image(N, N)
	var base := [Color("2c2228"), Color("3a2c34"), Color("47363f"), Color("54424a")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# limiares por percentil: a rede de veios ocupa ~7% do chão e a borda escura outros ~6%
	var vals: Array[float] = []
	for y in N:
		for x in N:
			vals.append(crack.get_pixel(x, y).r)
	vals.sort()
	var t1: float = vals[int(N * N * 0.045)]
	var t2: float = vals[int(N * N * 0.09)]
	var t3: float = vals[int(N * N * 0.15)]
	var t0: float = vals[int(N * N * 0.016)]
	for y in N:
		for x in N:
			var mv := m.get_pixel(x / 2 * 2, y / 2 * 2).r
			var c: Color = base[clampi(int(mv * 4.0 + (rng.randf() - 0.5) * 0.6), 0, 3)]
			var e := crack.get_pixel(x, y).r
			# só parte dos veios está acesa: o resto fica como fenda fria
			var hot := b.get_pixel(x, y).r > 0.42
			if e < t1:
				c = Color("ffc24a") if hot and e < t0 else (Color("f07a22") if hot else Color("1e1519"))
			elif e < t2:
				c = Color("a8361a") if hot else Color("261b20")
			elif e < t3 and hot:
				c = c.lerp(Color("6a2a20"), 0.5)
			atlas.set_pixel(COL * N + x, y, c)
	# brasas soltas
	for k in 18:
		var x := rng.randi() % N
		var y := rng.randi() % N
		atlas.set_pixel(COL * N + x, y, Color("ff9a3a"))
	atlas.save_png(path)
	print("LAVA_OK")
	quit()

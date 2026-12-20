## Peças da interface (molduras de bronze, botões, barras e ícones) em pixel art original.
## Uso: godot --headless --path . --script res://tools/generate_ui.gd
extends SceneTree

const OUT := "res://assets/ui/"
const INK := Color("21151f")
const HI := Color("ffc258")
const MID := Color("d98432")
const LOW := Color("964a22")
const FILL := Color("484450")

const PAL := {"#": "21151f", "w": "f2ead8", "s": "b9b4bc", "d": "726c7a", "b": "8a5230", "B": "c8843c", "y": "ffd04a", "o": "e8892e", "r": "d8403a", "R": "8c2430", "g": "6cc04a", "G": "35803a", "c": "5fb4ee", "C": "2f6cc0", "p": "f0b890", "v": "a070e0"}
const ICONS := {
	"build": ["..#####.....", ".#sssss#....", "#sssssss#...", "#ddd#sss#...", ".###BBd#....", "...#BB#.....", "...#bBB#....", "....#bBB#...", ".....#bBB#..", "......#bBB#.", ".......#bB#.", "........##.."],
	"bag": ["....####....", "...#bBb#....", "....#b#.....", "...#yyy#....", "..#BBBBB#...", ".#BBBwBBB#..", "#BBBBBBBBB#.", "#bBBBBBBBb#.", "#bBBByBBBb#.", "#bbBBBBBbb#.", ".#bbbbbbb#..", "..#######..."],
	"hero": ["...#####....", "..#sssss#...", ".#sswwsss#..", ".#swwssss#..", ".#s#####s#..", ".#s#p#p#s#..", ".#ssp#pss#..", ".#dsp#psd#..", ".#dds#sdd#..", "..#dd#dd#...", "...##.##....", "............"],
	"talents": [".....##.....", "....#yy#....", "....#yy#....", "#####yy#####", "#yyyywwyyyy#", ".#yywwyyyo#.", "..#yyyyoo#..", "..#yyyyoo#..", ".#yyyooyyo#.", ".#yoo##ooo#.", "#oo#....#oo#", ".##......##."],
	"map": ["###....###..", "#ww####ww###", "#wwB#sswwBB#", "#wwB#ggwrBr#", "#wcB#ggwwrB#", "#ccB#ggwrBr#", "#wcB#sgwwBB#", "#wwB#sswwBB#", "#wwB#sswwBB#", "#ww####wwBB#", "###....###B#", "..........##"],
	"village": [".....##.....", "....#rr#.##.", "...#rrrr##s#", "..#rrrrrr#s#", ".#rrrrrrrr##", "#RRRRRRRRRR#", ".#wwwwwwww#.", ".#wyyw##ww#.", ".#wyywbbww#.", ".#wwwwbbww#.", ".#wwwwbbww#.", ".##########."],
	"menu": [".....##.....", "..##.ss.##..", ".#ss#ss#ss#.", ".#ssssssss#.", "..#sd##ds#..", "##ss#..#ss##", "##ss#..#ss##", "..#sd##ds#..", ".#ssssssss#.", ".#ss#ss#ss#.", "..##.ss.##..", ".....##....."],
	"people": ["...##...##..", "..#pp#.#pp#.", "..#pp#.#pp#.", "...##...##..", "..#cc#.#oo#.", ".#cccc#oooo#", ".#cccc#oooo#", ".#cCCc#obbo#", "..#CC#.#bb#.", "..#CC#.#bb#.", "..#CC#.#bb#.", "...##...##.."],
	"idle": ["......#####.", "......#www#.", "......###w#.", ".####..#w##.", ".#ww#.#www#.", ".##w#.#####.", ".#w##.......", ".#ww#...##..", ".####..#pp#.", "......#ccc#.", ".....#cccc#.", "......####.."],
	"moon": ["....####....", "..##yy##....", ".#yyy#......", ".#yy#.......", "#yyy#.......", "#yyy#.......", "#yyy#.......", "#yyyy#...##.", ".#yyyy###y#.", ".#yyyyyyy#..", "..##yyy##...", "....###....."],
	"sun": [".....##.....", ".#...yy...#.", "..#.####.#..", "...#yyyy#...", "..#ywwyyy#..", "#y#ywyyyy#y#", "#y#yyyyyo#y#", "..#yyyyoo#..", "...#yyoo#...", "..#.####.#..", ".#...yy...#.", ".....##....."],
	"sword": ["..........##", ".........#w#", "........#ws#", ".......#ws#.", "......#ws#..", ".#...#ws#...", ".##.#ws#....", "..##ws#.....", "...##s#.....", "..#b###.....", ".#b#..##....", ".##........."],
	"skull": ["...######...", "..#wwwwww#..", ".#wwwwwwww#.", ".#wwwwwwww#.", ".#w##ww##w#.", ".#w##ww##w#.", ".#wwww#www#.", "..#wwwwww#..", "...#w#w##...", "...#w#w#....", "....####....", "............"],
	"bell": [".....##.....", "....#yy#....", "...#yyyy#...", "..#ywyyyo#..", "..#ywyyyo#..", "..#ywyyyo#..", "..#yyyyyo#..", ".#yyyyyyoo#.", "#yyyyyyyooo#", "############", "....#oo#....", ".....##....."],
	"forge": ["............", ".########...", "#sssssss###.", "#dsssssssss#", ".#dddddss##.", "..###dds#...", "....#ds#....", "....#ds#....", "...#ddss#...", "..#dddsss#..", "..########..", "............"],
	"up": ["............", ".....##.....", "....#gg#....", "...#gggg#...", "..#gggggg#..", ".#gggggggg#.", ".###gggg###.", "...#gGGg#...", "...#gGGg#...", "...#gGGg#...", "...######...", "............"],
	"repair": ["..##....##..", ".#ss#..#ss#.", ".#ss#..#ss#.", ".#sss##sss#.", "..#ssssss#..", "...##ss##...", "....#sd#....", "....#sd#....", "....#sd#....", "....#sd#....", "....#dd#....", ".....##....."],
	"cross": ["............", ".##......##.", "#ww#....#ww#", "#www#..#www#", ".#www##www#.", "..#wwwwww#..", "...#wwww#...", "..#wwwwww#..", ".#www##www#.", "#www#..#www#", "#ww#....#ww#", ".##......##."],
}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var ring := [INK, HI, MID, LOW, INK]
	_save(plate(26, 26, 5, ring, FILL, true), "panel")
	_save(plate(26, 22, 9, ring, FILL, true), "pill")
	_save(plate(16, 16, 3, [INK, Color("6e6874")], Color("38343e"), false), "card")
	_save(plate(16, 16, 3, [INK, HI], Color("58525e"), false), "card_on")
	_save(plate(16, 18, 4, [INK, HI], MID, false, LOW), "btn")
	_save(plate(16, 18, 4, [INK, Color("fff0a0")], Color("f09a3c"), false, MID), "btn_hover")
	_save(plate(16, 18, 4, [INK, LOW], Color("a85a28"), false, HI), "btn_press")
	_save(plate(16, 18, 4, [INK, Color("6a6470")], Color("4e4a54"), false, Color("3c3842")), "btn_off")
	_save(plate(20, 20, 3, [INK, Color("2c2832")], Color("38343e"), false, Color("5e5866")), "slot")
	_save(plate(14, 9, 3, [INK, MID, INK], Color("2c2832"), false), "bar")
	for c in [["red", "e8504a", "9c2838"], ["blue", "58a4ec", "2f5cb0"], ["green", "78cc4c", "3c8a3a"], ["gold", "ffd04a", "c8782c"]]:
		var i := Image.create(4, 3, false, Image.FORMAT_RGBA8)
		i.fill(Color(c[1]))
		i.fill_rect(Rect2i(0, 0, 4, 1), Color(c[1]).lightened(0.35))
		i.fill_rect(Rect2i(0, 2, 4, 1), Color(c[2]))
		_save(i, "fill_" + c[0])
	_save(disc(24, ring, FILL), "round")
	_save(disc(24, [INK, Color("fff0a0"), HI, MID, INK], Color("625c6a")), "round_hover")
	_save(disc(24, [INK, LOW, LOW, MID, INK], Color("302c36")), "round_press")
	_save(disc(52, ring, Color("5a6a80")), "portrait")
	var x := disc(22, ring, Color("cc3a3e"))
	x.blend_rect(_icon("cross"), Rect2i(0, 0, 12, 12), Vector2i(5, 5))
	_save(x, "close")
	for id in ICONS:
		_save(_icon(id), "i_" + id)
	print("UI_OK")
	quit()

func _save(i: Image, id: String) -> void:
	i.save_png(OUT + id + ".png")

func _icon(id: String) -> Image:
	var i := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	for y in 12:
		for k in 12:
			var ch: String = ICONS[id][y][k]
			if PAL.has(ch):
				i.set_pixel(k, y, Color(PAL[ch]))
	return i

## Distância (em anéis) até a borda de um retângulo de cantos redondos.
func _depth(x: int, y: int, w: int, h: int, r: int) -> int:
	var dx := mini(x, w - 1 - x)
	var dy := mini(y, h - 1 - y)
	if dx < r and dy < r:
		var d := r + 0.2 - Vector2(r - dx - 0.5, r - dy - 0.5).length()
		return int(floor(d)) if d >= 0.0 else -1
	return mini(dx, dy)

func plate(w: int, h: int, r: int, rings: Array, fill: Color, metal: bool, shade := Color.TRANSPARENT) -> Image:
	var i := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var d := _depth(x, y, w, h, r)
			if d < 0:
				continue
			var c := fill
			if d < rings.size():
				c = rings[d]
				if metal and d > 0 and d < rings.size() - 1:
					# luz de cima: inverte o brilho na metade de baixo
					var low := y > h - 1 - rings.size() or (x > w - 1 - rings.size() and y > r)
					c = rings[rings.size() - 1 - d] if low else c
					if (x * 5 + y * 3) % 11 == 0:
						c = c.lightened(0.2)
			elif shade.a > 0.0 and y >= h - rings.size() - 2:
				c = shade
			i.set_pixel(x, y, c)
	return i

func disc(n: int, rings: Array, fill: Color) -> Image:
	var i := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := n / 2.0
	for y in n:
		for x in n:
			var v := Vector2(x + 0.5 - c, y + 0.5 - c)
			var d := int(floor(c - v.length()))
			if v.length() > c:
				continue
			var col := fill
			if d < rings.size():
				col = rings[d]
				if d > 0 and d < rings.size() - 1 and v.x + v.y > 0:
					col = rings[rings.size() - 1 - d]
			elif v.y < -c * 0.35:
				col = fill.lightened(0.08)
			i.set_pixel(x, y, col)
	return i

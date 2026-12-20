## O personagem principal é um boneco comum, montado em camadas: corpo, cabelo e chapéu nas cores escolhidas.
class_name ExplorerArt
extends RefCounted

const W := 60
const STYLES := {"curto": "Curto", "longo": "Comprido", "rabo": "Rabo de cavalo", "careca": "Raspado"}
const HATS := {"nenhum": "Sem chapéu", "palha": "Chapéu de palha", "gorro": "Gorro", "capuz": "Capuz"}
const DEFAULT := {"cloth": "4f7a58", "hair": "5c3420", "skin": "e8b48c", "pants": "5a4a3c"}

const HEAD := ["....oooooo....", "..oossssssoo..", ".osssssssssso.", ".osssssssssso.", "osssssssssssso", "osssssssssssso",
	"osssessssessso", "osssessssessso", "osssssssssssso", ".osSsssssssSo.", ".oSSsssssmSSo.", "..ooSSSSSSoo..", "....oooooo...."]
const HEAD_BACK := ["....oooooo....", "..oossssssoo..", ".osssssssssso.", ".osssssssssso.", "osssssssssssso", "osssssssssssso",
	"osssssssssssso", "osssssssssssso", "osssssssssssso", ".osSssssssSso.", ".oSSSssssSSSo.", "..ooSSSSSSoo..", "....oooooo...."]
const TORSO := ["...ooCCCCoo...", "..olcccccccCo.", ".olclccccccoCo", ".olcoccccocoCo", ".olcoccccocoCo", ".olcoccccocoCo", ".osoobbybboosS", "..olcccccccCo.",
	"...olccccCo...", "...obbbbbbo...", "...oppppppo...", "...oppooPPo...", "...oppo.oPo...", "...oppo.oPo...", "...oppo.oPo...", "...oppo.oPo...",
	"...oppo.oPo...", "..ottto.ottto.", "..ottto.ottto.", "..ooooo.ooooo."]
const PACK := [".oooooooo.", "okkkkkkkKo", "okKKKKKKKo", "okkkkkkkKo", "okkyykkkKo", "okkkkkkkKo", ".oooooooo."]
const ARM := ["ooooooo.", "ccccsso.", "CCCCSSo.", "ooooooo."]

## Linhas a partir de y = 12, alinhadas com a cabeça.
const HAIR := {
	"curto": ["....oooooo....", "..oohhhhhhoo..", ".ohhhhhhhhhho.", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhHhhhhhhhhho", "ohHohhhhohhhHo", "ohHo......ohHo", "oHo........oHo", ".o..........o."],
	"longo": ["....oooooo....", "..oohhhhhhoo..", ".ohhhhhhhhhho.", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhHhhhhhhhhho", "ohHohhhhohhhHo", "ohHo......ohHo", "ohHo......ohHo", "ohHo......ohHo", "ohHo......ohHo", "ohHo......ohHo", "ohHo......ohHo", "ohHo......ohHo", "ohHo......ohHo", ".oHo......oHo.", "..o........o.."],
	"rabo": ["....oooooo....", "..oohhhhhhoo..", ".ohhhhhhhhhho.", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhHhhhhhhhhho", "ohHohhhhohhhHo", "ohHo......ohHo", "oHo........oHo", ".o..........o."],
	"careca": [],
}
const HAIR_BACK := {
	"curto": ["....oooooo....", "..oohhhhhhoo..", ".ohhhhhhhhhho.", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhHhhhhhhHhho", "ohhHhhhhhhHhho", "ohhhHhhhhHhhho", ".ohhhHHHHhhho.", ".oHHhhhhhhHHo.", "..ooHHHHHHoo..", "....oooooo...."],
	"longo": ["....oooooo....", "..oohhhhhhoo..", ".ohhhhhhhhhho.", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhHhhhhhhHhho", "ohhHhhhhhhHhho", "ohhHhhhhhhHhho", "ohhHhhhhhhHhho", "ohhHhhhhhhHhho", "ohhHhhhhhhHhho", "ohhHhhhhhhHhho", "ohhHhhhhhhHhho", ".ohHhhhhhhHho.", ".oHHHhhhhHHHo.", "..ooooooooooo."],
	"rabo": ["....oooooo....", "..oohhhhhhoo..", ".ohhhhhhhhhho.", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhhhhhhhhhhho", "ohhHhyyyyhHhho", "ohhHhhhhhhHhho", "ohhHHhhhhHHhho", ".ohhHhhhhHhho.", ".oHHohhhhoHHo.", "..ooohhhhooo..", "....ohhhho....", "....ohhhHo....", ".....ohHo.....", "......oo......"],
	"careca": [],
}
const TAIL := [".oo.", "ohho", "ohho", "ohho", "ohHo", "ohHo", "oHo.", ".o.."] ## rabo de cavalo visto de frente
## Chapéus: [linha inicial, coluna inicial, desenho]
const HAT := {
	"nenhum": [],
	"palha": [10, -2, ["......oooooo......", "....ooyyyyyyoo....", "....oyyyyyyyyo....", "....orrrrrrrro....", ".oooyyyyyyyyyyooo.", "oyyyyyyyyyyyyyyyyo", ".oYYYYYYYYYYYYYYo.", "..oooooooooooooo.."]],
	"gorro": [10, 0, ["......oo......", "....oolcoo....", "..oolccccCoo..", ".olccccccccCo.", "olccccccccccCo", "olccccccccccCo", "obbbbbbbbbbbbo", ".oooooooooooo."]],
	"capuz": [11, 0, ["....oooooo....", "..oolccccCoo..", ".olccccccccCo.", "olccccccccccCo", "olccCCCCCCccCo", "olcooooooooCCo", "olco......ocCo", "olco......ocCo", "olco......ocCo", "olco......ocCo", "olco......ocCo", "olccoooooocCCo", "olcccCooCcccCo", ".olcccccccccC."]],
}
const HOOD_BACK := ["....oooooo....", "..oolccccCoo..", ".olccccccccCo.", "olccccccccccCo", "olccccccccccCo", "olccccccccccCo", "olccccccccccCo", "olccccCCccccCo", "olccccCCccccCo", "olccccCCccccCo", "olccccCCccccCo", "olccccCCccccCo", ".olccccccccCo.", "..oooooooooo.."]

static func palette(look: Dictionary) -> Dictionary:
	var pick := func(k: String) -> Color: return Color(DEFAULT[k] if look.get(k, "original") == "original" else look[k])
	var cloth: Color = pick.call("cloth")
	var hair: Color = pick.call("hair")
	var skin: Color = pick.call("skin")
	var pants: Color = pick.call("pants")
	return {"o": Color("1d1420"), "c": cloth, "C": cloth.darkened(0.28), "l": cloth.lightened(0.18), "h": hair, "H": hair.darkened(0.3),
		"s": skin, "S": skin.darkened(0.18), "m": skin.darkened(0.45), "e": Color("2a1c28"), "p": pants, "P": pants.darkened(0.25),
		"t": Color("6a4228"), "b": Color("5a3620"), "k": Color("a8773c"), "K": Color("7c5428"), "y": Color("e2bc5a"), "Y": Color("b08a36"), "r": Color("a8382c")}

static func _stamp(img: Image, rows: Array, at: Vector2i, pal: Dictionary) -> void:
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			if pal.has(line[x]):
				img.set_pixel(at.x + x, at.y + y, pal[line[x]])

## Um quadro: de frente (0), de costas (1) ou com o braço estendido (2).
static func frame(look: Dictionary, kind: int) -> Image:
	var img := Image.create(W, 48, false, Image.FORMAT_RGBA8)
	var pal := palette(look)
	var back := kind == 1
	var style: String = look.get("style", "curto")
	var hat: String = look.get("hat", "nenhum")
	if style == "rabo" and not back:
		_stamp(img, TAIL, Vector2i(20, 19), pal)
	_stamp(img, TORSO, Vector2i(23, 26), pal)
	if kind == 2:
		img.fill_rect(Rect2i(33, 29, 5, 5), Color(0, 0, 0, 0))
		_stamp(img, ["Co", "Co", "Co", "co", "Co"], Vector2i(32, 29), pal)
		_stamp(img, ARM, Vector2i(34, 29), pal)
	_stamp(img, HEAD_BACK if back else HEAD, Vector2i(23, 14), pal)
	if back:
		_stamp(img, PACK, Vector2i(25, 28), pal)
	if hat == "capuz":
		_stamp(img, HOOD_BACK if back else HAT.capuz[2], Vector2i(23, 11), pal)
	else:
		_stamp(img, (HAIR_BACK if back else HAIR)[style], Vector2i(23, 12), pal)
		if hat != "nenhum":
			_stamp(img, HAT[hat][2], Vector2i(23 + HAT[hat][1], HAT[hat][0]), pal)
	return img

## Monta a folha de 9 quadros e registra como "explorer".
static func build(look: Dictionary) -> void:
	var sheet := Image.create(W * 9, 48, false, Image.FORMAT_RGBA8)
	for f in 9:
		sheet.blit_rect(frame(look, f if f < 3 else 0), Rect2i(0, 0, W, 48), Vector2i(f * W, 0))
	Db.add_sheet("explorer", sheet, 9)

## Retrato: cabeça e ombros ampliados sem borrar.
static func portrait(look: Dictionary) -> Texture2D:
	var img := frame(look, 0).get_region(Rect2i(18, 9, 24, 24))
	img.resize(96, 96, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)

## Corpo inteiro, para a tela de criação.
static func full(look: Dictionary) -> Texture2D:
	var img := frame(look, 0).get_region(Rect2i(16, 8, 28, 40))
	img.resize(112, 160, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)

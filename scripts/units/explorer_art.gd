## O personagem principal: um explorador com mochila, no estilo da folha enviada pelo autor.
## As 18 aparências vêm de tools/extract_explorer.gd (frente e costas de cada uma, 60x48).
class_name ExplorerArt
extends RefCounted

const W := 60
const H := 48
const FACE := 40
const LOOKS := ["Andarilho", "Lenço azul", "Loiro", "Ruivo", "Capuz cinza", "Capuz verde", "Chapéu de couro", "Chapéu de palha", "Capuz branco",
	"Capa negra", "Manto verde", "Manto claro", "Manto vermelho", "Caçador", "Casaco de pele", "Viajante azul", "Manto musgo", "Manto roxo"]

static var _atlas: Image
static var _faces: Image

static func _sheet() -> Image:
	if _atlas == null:
		_atlas = Db.tex("units/explorer_looks").get_image()
		if _atlas.is_compressed():
			_atlas.decompress()
		_atlas.convert(Image.FORMAT_RGBA8)
	return _atlas

static func index(look: Dictionary) -> int:
	return clampi(int(look.get("visual", 0)), 0, LOOKS.size() - 1)

## Um quadro: de frente (0) ou de costas (1).
static func frame(look: Dictionary, kind: int) -> Image:
	return _sheet().get_region(Rect2i((index(look) * 2 + (1 if kind == 1 else 0)) * W, 0, W, H))

## Monta a folha de 9 quadros e registra como "explorer": 0 frente, 1 costas, 2 braço (a própria frente).
static func build(look: Dictionary) -> void:
	var sheet := Image.create(W * 9, H, false, Image.FORMAT_RGBA8)
	var front := frame(look, 0)
	var back := frame(look, 1)
	for f in 9:
		sheet.blit_rect(back if f == 1 else front, Rect2i(0, 0, W, H), Vector2i(f * W, 0))
	Db.add_sheet("explorer", sheet, 9)

## Retrato: cabeça desenhada com o dobro de detalhe.
static func portrait(look: Dictionary) -> Texture2D:
	if _faces == null:
		_faces = Db.tex("units/explorer_faces").get_image()
		if _faces.is_compressed():
			_faces.decompress()
	var img := _faces.get_region(Rect2i(index(look) * FACE, 0, FACE, FACE))
	img.resize(FACE * 2, FACE * 2, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)

## Corpo inteiro, para a tela de criação.
static func full(look: Dictionary, k := 4) -> Texture2D:
	var img := frame(look, 0).get_region(Rect2i(12, 4, 36, 44))
	img.resize(36 * k, 44 * k, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)

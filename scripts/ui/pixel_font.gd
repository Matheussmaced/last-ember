## Fonte pixel original 5x7 com acentos do português, montada em tempo de execução.
## Cada glifo: linhas em base 32 (bit 4 = coluna da esquerda), a partir do topo das maiúsculas.
class_name PixelFont
extends RefCounted

const SIZE := 12
const TOP := 3
const G := {
	"A": "EHHVHHH", "B": "UHHUHHU", "C": "EHGGGHE", "D": "UHHHHHU", "E": "VGGUGGV", "F": "VGGUGGG", "G": "EHGNHHE", "H": "HHHVHHH", "I": "S88888S", "J": "72222IC",
	"K": "HIKOKIH", "L": "GGGGGGV", "M": "HRLLHHH", "N": "HPLJHHH", "O": "EHHHHHE", "P": "UHHUGGG", "Q": "EHHHLID", "R": "UHHUKIH", "S": "FGGE11U", "T": "V444444",
	"U": "HHHHHHE", "V": "HHHHHA4", "W": "HHHLLRH", "X": "HHA4AHH", "Y": "HHA4444", "Z": "V1248GV",
	"0": "EHJLPHE", "1": "4C4444E", "2": "EH1248V", "3": "V2421HE", "4": "26AIV22", "5": "VGU11HE", "6": "68GUHHE", "7": "V124888", "8": "EHHEHHE", "9": "EHHF12C",
	"a": "00E1FHF", "b": "GGUHHHU", "c": "00EHGHE", "d": "11FHHHF", "e": "00EHVGE", "f": "68S8888", "g": "00FHHHF1E", "h": "GGMPHHH", "i": "G0GGGGG", "j": "4044444K8",
	"k": "GGIKOKI", "l": "GGGGGG8", "m": "00QLLLL", "n": "00MPHHH", "o": "00EHHHE", "p": "00UHHHUGG", "q": "00FHHHF11", "r": "00MOGGG", "s": "00FGE1U", "t": "88S8886",
	"u": "00HHHJD", "v": "00HHHA4", "w": "00HHLLA", "x": "00HA4AH", "y": "00HHHHF1E", "z": "00V248V",
	".": "000000G", ",": "0000088G", ":": "00G000G", ";": "0080088G", "!": "GGGGG0G", "?": "EH12404", "+": "0044V44", "-": "000S000", "–": "000V000", "—": "000V000",
	"(": "48GGG84", ")": "G84448G", "/": "122448G", "%": "PQ248BJ", "\"": "KK00000", "'": "GG00000", "=": "00V0V00", "×": "00HA4AH", "·": "000G000", "→": "042V240", "•": "00EEE00",
	"[": "OGGGGGO", "]": "O88888O", "_": "000000V", "#": "AAVAVAA", "*": "04LELE4", "&": "CIKCLID", "<": "0248420", ">": "0842480", "●": "0EVVVE0", "○": "0EHHHE0",
}
## Acentos: [linhas acima da letra, deslocamento]
const MARKS := {"´": ["2", "4"], "`": ["8", "4"], "^": ["4", "A"], "~": ["D", "M"]}
const COMPOSED := {"á": "a´", "à": "a`", "â": "a^", "ã": "a~", "é": "e´", "ê": "e^", "í": "i´", "ó": "o´", "ô": "o^", "õ": "o~", "ú": "u´", "ç": "c,",
	"Á": "A´", "À": "A`", "Â": "A^", "Ã": "A~", "É": "E´", "Ê": "E^", "Í": "I´", "Ó": "O´", "Ô": "O^", "Õ": "O~", "Ú": "U´", "Ç": "C,"}

static func _bits(ch: String) -> int:
	if ch == " ":
		return 0
	return ch.unicode_at(0) - 48 if ch <= "9" else ch.unicode_at(0) - 55

static func _rows(ch: String) -> Array:
	var rows := []
	rows.resize(13)
	rows.fill(0)
	var base := ch
	var mark := ""
	if COMPOSED.has(ch):
		base = COMPOSED[ch][0]
		mark = COMPOSED[ch][1]
	var s: String = "0088888" if base == "i" and mark != "" else G[base]
	for k in s.length():
		rows[TOP + k] = _bits(s[k])
	if mark == ",":
		rows[TOP + 7] = 4
		rows[TOP + 8] = 12
	elif mark != "":
		var at := TOP - 3 if base == base.to_upper() else TOP - 1
		var shift := 1 if base in ["i", "I"] else 0
		rows[at] |= _bits(MARKS[mark][0]) << shift
		rows[at + 1] |= _bits(MARKS[mark][1]) << shift if base != "i" else 8
	return rows

static func build() -> FontFile:
	var f := FontFile.new()
	f.fixed_size = SIZE
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.allow_system_fallback = false
	var key := Vector2i(SIZE, 0)
	f.set_cache_ascent(0, SIZE, TOP + 7)
	f.set_cache_descent(0, SIZE, 3)
	var chars := G.keys() + COMPOSED.keys()
	var img := Image.create(256, 64, false, Image.FORMAT_LA8)
	for n in chars.size():
		var rows := _rows(chars[n])
		var ox: int = (n % 32) * 8 + 1
		var oy: int = (n / 32) * 14
		var wide := 0
		for y in 13:
			for x in 5:
				if rows[y] & (16 >> x):
					img.set_pixel(ox + x, oy + y, Color.WHITE)
					wide = maxi(wide, x + 1)
		var code: int = chars[n].unicode_at(0)
		f.set_glyph_advance(0, SIZE, code, Vector2(wide + 1, 0))
		f.set_glyph_offset(0, key, code, Vector2(0, -TOP - 7))
		f.set_glyph_size(0, key, code, Vector2(wide, 13))
		f.set_glyph_uv_rect(0, key, code, Rect2(ox, oy, wide, 13))
		f.set_glyph_texture_idx(0, key, code, 0)
	f.set_glyph_advance(0, SIZE, 32, Vector2(4, 0))
	f.set_glyph_texture_idx(0, key, 32, -1)
	f.set_texture_image(0, key, 0, img)
	return f

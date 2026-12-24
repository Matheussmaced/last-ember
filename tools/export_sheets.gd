## Junta os sprites do jogo em folhas separadas por categoria, em folhas/ (uma linha por personagem
## ou item, quadros lado a lado, fundo transparente) e escreve folhas/INDICE.md com o nome de cada linha.
## Uso: godot --headless --path . --script res://tools/export_sheets.gd
extends SceneTree

const PAD := 2
const OUT := "res://folhas"

var index := PackedStringArray()

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	FileAccess.open(OUT + "/.gdignore", FileAccess.WRITE).store_string("")
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/units/sprites.json"))
	index.append("# Folhas de sprites do LAST EMBER\n")
	index.append("Geradas por `tools/export_sheets.gd` a partir de `assets/`. Fundo transparente, tamanho original (1 pixel = 1 pixel do jogo), %d px entre quadros. Cada linha da folha é um personagem ou item; a tabela diz o que é cada linha.\n" % PAD)

	# Personagem principal: as 18 aparências, frente e costas.
	var looks := _img("units/explorer_looks")
	var rows := []
	for i in range(0, 18, 3):
		var list := []
		var names := PackedStringArray()
		for k in 3:
			list.append(looks.get_region(Rect2i((i + k) * 120, 0, 60, 48)))
			list.append(looks.get_region(Rect2i((i + k) * 120 + 60, 0, 60, 48)))
			names.append(["Andarilho", "Lenço azul", "Loiro", "Ruivo", "Capuz cinza", "Capuz verde", "Chapéu de couro", "Chapéu de palha", "Capuz branco", "Capa negra", "Manto verde", "Manto claro", "Manto vermelho", "Caçador", "Casaco de pele", "Viajante azul", "Manto musgo", "Manto roxo"][i + k])
		rows.append([["Aparências %d a %d" % [i + 1, i + 3], ", ".join(names) + " (cada uma: frente, costas)"], list])
	_sheet("01_explorador", "Explorador (personagem principal)", rows)
	var faces := _img("units/explorer_faces")
	rows = []
	for i in 18:
		rows.append([["Rosto %d" % (i + 1), "retrato do HUD"], [faces.get_region(Rect2i(i * 40, 0, 40, 40))]])
	_sheet("02_explorador_rostos", "Rostos do explorador", rows, 6)

	var frames_note := "0 parado, 1 costas, 2 trabalho/braço, 3-8 variações"
	_sheet("03_moradores", "Moradores e trabalhadores", _strips(["campones", "padrao", "aventureiro", "cacador", "construtor", "lenhador", "minerador", "arqueiro_civil"], json, frames_note))
	_sheet("04_herois", "Heróis da vila", _strips(["guerreiro", "guerreira", "arqueiro", "assassino", "mago", "sacerdote"], json, frames_note))

	var monsters := []
	var bosses := []
	for f in DirAccess.get_files_at("res://data/enemies"):
		if f.ends_with(".tres"):
			var id := f.get_basename()
			(bosses if FileAccess.get_file_as_string("res://data/enemies/" + f).contains("boss = true") else monsters).append(id)
	monsters.sort()
	bosses.sort()
	_sheet("05_monstros", "Monstros", _strips(monsters, json, "quadros de andar/atacar"))
	_sheet("06_chefes", "Chefes", _strips(bosses, json, "quadros de andar/atacar"))

	rows = []
	for a in 3:
		for b in [0, 1, 2, 6, 7]:
			var list := []
			for f in 9:
				list.append(_img("scenery/mount_%d_%d_%d" % [a, b, f]))
			rows.append([["%s, ângulo %d" % [["Burro", "Cavalo", "Corcel de guerra"][a], b], "quadro 0 parado, 1 a 8 andando"], list])
	_sheet("07_montarias", "Montarias", rows)

	rows = []
	for t in ["archer", "cannon", "mage", "ballista", "frost", "fire"]:
		var list := []
		for lv in range(1, 11):
			list.append(_img("scenery/%s_tower_lv%d" % [t, lv]))
		rows.append([["Torre: " + t, "níveis 1 a 10"], list])
	_sheet("08_torres", "Torres", rows)

	rows = []
	for id in ["town_hall", "house", "house_b", "farm", "sawmill", "quarry", "warehouse", "market", "tavern", "temple", "barracks", "blacksmith", "wall", "gate"]:
		var list := []
		for s in 3:
			list.append(_img("scenery/%s_%d" % [id, s]))
		rows.append([[id, "estágios 1, 2 e 3"], list])
	var extra := []
	for s in 4:
		extra.append(_img("scenery/site_%d" % (s + 1)))
	rows.append([["obra", "andaimes 1 a 4"], extra])
	extra = []
	for s in 4:
		extra.append(_img("scenery/rubble_%d" % (s + 1)))
	rows.append([["escombros", "4 variações"], extra])
	_sheet("09_construcoes", "Construções", rows)

	_sheet("10_natureza", "Natureza e recursos", _groups([
		["Árvores", ["oak_0", "oak_1", "oak_2", "pine_0", "pine_1", "snowpine_0", "snowpine_1", "palm", "apple", "dead_0", "dead_1", "dark_0", "dark_1"]],
		["Arbustos e plantas", ["shrub", "fern", "flowers", "berry", "mushroom", "cactus"]],
		["Pedras e minérios", ["rock_0", "rock_1", "snowrock", "sandrock", "iron", "gold", "crystal"]],
		["Penhascos", ["cliff_grass_0", "cliff_grass_1", "cliff_rock_0", "cliff_rock_1", "cliff_sand_0", "cliff_sand_1", "cliff_snow_0", "cliff_snow_1"]],
	], "scenery/"))
	_sheet("11_objetos", "Objetos do cenário", _groups([
		["Vila", ["well", "stall_red", "stall_blue", "lamp", "sign", "banner", "fence", "barricade", "rail_x", "rail_z"]],
		["Carga", ["barrels", "crate", "chest", "hay", "cart", "tent", "campfire"]],
		["Ruínas", ["pillar", "statue", "totem", "ruin", "bones"]],
	], "scenery/"))

	rows = []
	for kind in ["sword", "axe", "bow", "staff", "helm", "pauldron", "plate", "gauntlet", "boot", "ring", "amulet"]:
		var list := []
		for r in 4:
			list.append(_img("gear/%s_%d" % [kind, r]))
		rows.append([["Equipamento: " + kind, "comum, raro, épico, lendário"], list])
	_sheet("12_equipamentos", "Equipamentos dos heróis", rows)
	_sheet("13_itens", "Itens, ferramentas e projéteis", _groups([
		["Recursos e itens", ["icon_wood", "icon_stone", "icon_iron", "icon_food", "icon_gold", "icon_fish", "icon_potion", "icon_repair_kit", "icon_crystal_shard", "icon_ancient_tome", "icon_boss_trophy"]],
		["Ferramentas", ["tool_axe", "tool_pick", "tool_hammer", "tool_hoe", "tool_rod", "tool_sword", "tool_dagger"]],
		["Projéteis e efeitos", ["arrow", "ball", "orb", "bobber"]],
	], ""))
	var ui := []
	for f in DirAccess.get_files_at("res://assets/ui"):
		if f.begins_with("i_") and f.ends_with(".png"):
			ui.append(f.get_basename())
	ui.sort()
	var frames := []
	for f in DirAccess.get_files_at("res://assets/ui"):
		if not f.begins_with("i_") and f.ends_with(".png"):
			frames.append(f.get_basename())
	frames.sort()
	_sheet("14_interface", "Interface", _groups([["Ícones", ui], ["Molduras e botões", frames]], "ui/"))
	var ground := _img("ground")
	_sheet("15_terreno", "Terreno (pisos do chão)", [[["ground", "folha original do chão, sem cortes"], [ground]]])

	FileAccess.open(OUT + "/INDICE.md", FileAccess.WRITE).store_string("\n".join(index) + "\n")
	print("FOLHAS OK")
	quit()

func _img(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s.png" % path))
	img.convert(Image.FORMAT_RGBA8)
	return img

func _has(path: String) -> bool:
	return FileAccess.file_exists("res://assets/%s.png" % path)

## Uma linha por folha de animação: corta os quadros pelo tamanho do sprites.json.
func _strips(ids: Array, json: Dictionary, note: String) -> Array:
	var rows := []
	for id in ids:
		var info: Dictionary = json.get(id, {})
		var img := _img("units/" + id)
		var n := int(info.get("frames", 1))
		var w := int(info.get("w", img.get_width() / n))
		var list := []
		for f in n:
			list.append(img.get_region(Rect2i(f * w, 0, w, img.get_height())))
		rows.append([[id, "%d quadros de %dx%d (%s)" % [n, w, img.get_height(), note]], list])
	return rows

## Uma linha por grupo de imagens soltas.
func _groups(groups: Array, folder: String) -> Array:
	var rows := []
	for g in groups:
		var list := []
		var names := PackedStringArray()
		for id in g[1]:
			if _has(folder + id):
				list.append(_img(folder + id))
				names.append(id)
		rows.append([[g[0], ", ".join(names)], list])
	return rows

## Monta e salva a folha. rows: [[nome, nota], [imagens]]. wrap: quebra a linha a cada N imagens.
func _sheet(file: String, title: String, rows: Array, wrap := 0) -> void:
	if wrap > 0:
		var all := []
		for r in rows:
			all.append_array(r[1])
		var merged := []
		for i in range(0, all.size(), wrap):
			merged.append([["Quadros %d a %d" % [i + 1, mini(i + wrap, all.size())], rows[0][0][1]], all.slice(i, i + wrap)])
		rows = merged
	var width := 0
	var height := PAD
	for r in rows:
		var w := PAD
		var h := 0
		for img in r[1]:
			w += img.get_width() + PAD
			h = maxi(h, img.get_height())
		width = maxi(width, w)
		height += h + PAD
	var sheet := Image.create(maxi(1, width), maxi(1, height), false, Image.FORMAT_RGBA8)
	index.append("## %s: `%s.png` (%dx%d)\n" % [title, file, width, height])
	index.append("| Linha | y | O quê | Quadros |")
	index.append("|---|---|---|---|")
	var y := PAD
	var line := 1
	for r in rows:
		var h := 0
		for img in r[1]:
			h = maxi(h, img.get_height())
		var x := PAD
		for img in r[1]:
			# alinhado pela base, como no jogo
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, y + h - img.get_height()))
			x += img.get_width() + PAD
		index.append("| %d | %d | %s | %s |" % [line, y, r[0][0], r[0][1]])
		y += h + PAD
		line += 1
	index.append("")
	sheet.save_png("%s/%s.png" % [OUT, file])

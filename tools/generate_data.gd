## Gera os Resources de balanceamento em res://data. Depois de gerados, podem
## ser editados no inspetor do Godot (rodar de novo sobrescreve as edições).
extends SceneTree

func _initialize() -> void:
	_buildings()
	_enemies()
	_units()
	_items()
	_talents()
	print("DATA_OK")
	quit()

func _save(r: Resource, folder: String) -> void:
	DirAccess.make_dir_recursive_absolute("res://data/" + folder)
	var err := ResourceSaver.save(r, "res://data/%s/%s.tres" % [folder, r.get("id")])
	if err != OK:
		push_error("falha ao salvar %s" % r.get("id"))

func _make(script: String, props: Dictionary) -> Resource:
	var r: Resource = load(script).new()
	for k in props:
		if props[k] is Array:
			r.set(k, PackedStringArray(props[k]))
		else:
			r.set(k, props[k])
	return r

func _b(p: Dictionary) -> void:
	_save(_make("res://scripts/data/building_data.gd", p), "buildings")

func _buildings() -> void:
	_b({"id": "town_hall", "order": 0, "display_name": "Centro da Vila", "size": 4, "base_hp": 1200.0, "max_count": 1, "build_time": 60.0, "housing": 5, "housing_per_level": 2,
		"dropoff": ["wood", "stone", "iron", "food", "gold"], "base_cost": {"wood": 250, "stone": 180, "gold": 60},
		"description": "Coração da vila. Longe de outra vila, funda uma NOVA vila com moradores próprios.", "perks": {4: "Castelo de pedra", 7: "Cidadela azul"}})
	_b({"id": "house", "order": 1, "display_name": "Casa", "base_hp": 180.0, "base_cost": {"wood": 45}, "build_time": 12.0, "housing": 4, "housing_per_level": 1, "max_count": 24,
		"description": "Atrai moradores: cada casa abre 4 vagas (+1 por nível). Abriga os moradores à noite.", "perks": {4: "Casa de pedra e reboco", 7: "Casarão"}})
	_b({"id": "farm", "order": 2, "display_name": "Fazenda", "size": 3, "base_cost": {"wood": 50}, "build_time": 14.0, "workers": 3, "gather_bonus": 0.1, "max_count": 8, "dropoff": ["food"],
		"description": "Comida sem fim: até 3 moradores trabalham aqui. Selecione-os e clique com o botão direito.", "perks": {4: "Irrigação", 7: "Colheita farta"}})
	_b({"id": "sawmill", "order": 3, "display_name": "Serraria", "base_cost": {"wood": 60}, "build_time": 14.0, "dropoff": ["wood"], "gather_bonus": 0.1, "max_count": 6,
		"description": "Entrega de madeira. Construa perto das árvores: menos caminhada e +10% de corte por nível.", "perks": {4: "Serra d'água", 7: "Mestres lenhadores"}})
	_b({"id": "quarry", "order": 4, "display_name": "Mina", "base_cost": {"wood": 60, "stone": 10}, "build_time": 16.0, "dropoff": ["stone", "iron", "gold"], "gather_bonus": 0.1, "max_count": 6,
		"description": "Entrega de pedra, ferro e ouro. +10% de mineração por nível.", "perks": {4: "Trilhos", 7: "Galeria profunda"}})
	_b({"id": "warehouse", "order": 5, "display_name": "Armazém", "base_cost": {"wood": 70, "stone": 30}, "build_time": 16.0, "max_count": 5, "dropoff": ["wood", "stone", "iron", "food", "gold"],
		"description": "Aumenta o limite de estoque e recebe qualquer recurso.", "perks": {4: "Cofres", 7: "Entreposto"}})
	_b({"id": "barracks", "order": 6, "display_name": "Quartel", "size": 3, "base_hp": 420.0, "base_cost": {"wood": 90, "stone": 50}, "build_time": 24.0, "max_count": 2, "trains": ["guerreiro", "arqueiro", "mago", "sacerdote"],
		"description": "Treina tropas que você comanda. Cada tropa ocupa uma vaga de moradia.", "perks": {2: "Arqueiros", 3: "Magos e sacerdotes", 5: "Tropas +20% de vida"}})
	_b({"id": "blacksmith", "order": 7, "display_name": "Ferreiro", "base_cost": {"wood": 60, "stone": 60}, "build_time": 20.0, "max_count": 1, "required_hall": 2,
		"description": "Fabrica consumíveis. +3% de dano por nível para torres, tropas e herói.", "perks": {4: "Aço temperado", 7: "Forja mestra"}})
	_b({"id": "temple", "order": 8, "display_name": "Templo", "base_cost": {"wood": 80, "stone": 120, "gold": 40}, "build_time": 28.0, "max_count": 1, "required_hall": 2, "required_talent": "c_temple",
		"description": "Regenera construções e unidades da vila. Requer o talento Fé da Vila.", "perks": {4: "Bênção ampla", 7: "Milagre"}})
	_b({"id": "tavern", "order": 8, "display_name": "Taverna", "base_cost": {"wood": 90, "stone": 40, "food": 30}, "build_time": 20.0, "max_count": 1, "housing": 2,
		"description": "Anima a vila: +10 de felicidade, e mais a cada nível. Gente feliz trabalha melhor e chega mais rápido."})
	_b({"id": "market", "order": 8, "display_name": "Mercado", "base_cost": {"wood": 80, "stone": 50, "gold": 20}, "build_time": 20.0, "max_count": 1, "required_hall": 2,
		"description": "Os moradores pagam ouro durante o dia, e você pode vender o que sobra. Rende mais a cada nível."})
	_b({"id": "archer_tower", "order": 9, "display_name": "Torre de Arqueiros", "category": "Defesa", "base_hp": 300.0, "base_cost": {"wood": 30, "stone": 10}, "build_time": 9.0,
		"damage": 9.0, "attack_range": 7.5, "attack_interval": 0.8, "projectile": "arrow",
		"description": "Disparo rápido em um alvo. Atinge voadores.", "perks": {4: "Disparo duplo", 7: "Flechas perfurantes", 10: "Saraivada tripla"}})
	_b({"id": "mage_tower", "order": 13, "display_name": "Torre de Magos", "category": "Defesa", "base_hp": 260.0, "base_cost": {"wood": 50, "stone": 60, "iron": 12}, "build_time": 20.0,
		"damage": 14.0, "attack_range": 6.5, "attack_interval": 1.4, "damage_type": "magic", "splash": 1.0, "slow": 0.35, "projectile": "orb", "required_hall": 2,
		"description": "Dano mágico em área e lentidão. Atinge voadores.", "perks": {4: "Explosão ampliada", 7: "Gelo arcano", 10: "Corrente arcana"}})
	_b({"id": "cannon_tower", "order": 14, "display_name": "Torre de Canhão", "category": "Defesa", "base_hp": 380.0, "base_cost": {"wood": 60, "stone": 70, "iron": 20}, "build_time": 22.0,
		"damage": 32.0, "attack_range": 7.0, "attack_interval": 2.4, "splash": 1.6, "projectile": "ball", "required_hall": 2, "upkeep_food": 4,
		"description": "Grande dano em área. Não atinge voadores. Consome 4 de comida por noite.", "perks": {4: "Pólvora forte", 7: "Atordoamento", 10: "Canhão duplo"}})
	_b({"id": "ballista_tower", "order": 10, "display_name": "Balista", "category": "Defesa", "base_hp": 320.0, "base_cost": {"wood": 55, "stone": 25}, "build_time": 13.0,
		"damage": 34.0, "attack_range": 9.5, "attack_interval": 2.3, "projectile": "bolt",
		"description": "Dardo pesado de longo alcance que ignora armadura. Ótima contra blindados e chefes.", "perks": {4: "Dardo reforçado", 7: "Atordoa o alvo", 10: "Dois dardos"}})
	_b({"id": "frost_tower", "order": 11, "display_name": "Torre de Gelo", "category": "Defesa", "base_hp": 260.0, "base_cost": {"wood": 30, "stone": 35}, "build_time": 12.0,
		"damage": 4.0, "attack_range": 6.0, "attack_interval": 1.2, "damage_type": "magic", "splash": 1.3, "slow": 0.45, "projectile": "frost",
		"description": "Pouco dano, mas deixa os monstros muito lentos. Combine com outras torres.", "perks": {4: "Nevasca ampla", 7: "Congela o chão", 10: "Inverno eterno"}})
	_b({"id": "fire_tower", "order": 12, "display_name": "Torre de Fogo", "category": "Defesa", "base_hp": 280.0, "base_cost": {"wood": 40, "stone": 50, "iron": 8}, "build_time": 17.0,
		"damage": 9.0, "attack_range": 6.0, "attack_interval": 1.6, "damage_type": "magic", "splash": 1.2, "projectile": "flame", "required_hall": 2,
		"description": "Incendeia um grupo: o fogo continua queimando. Atinge voadores.", "perks": {4: "Brasas longas", 7: "Labaredas largas", 10: "Fogo de dragão"}})
	_b({"id": "wall", "order": 15, "display_name": "Muralha", "category": "Defesa", "size": 1, "base_hp": 180.0, "base_cost": {"wood": 6}, "build_time": 2.5,
		"description": "Desvia e segura os inimigos.", "perks": {4: "Pedra talhada", 7: "Rocha reforçada (devolve dano)"}})
	_b({"id": "gate", "order": 16, "display_name": "Portão", "category": "Defesa", "size": 1, "base_hp": 280.0, "base_cost": {"wood": 16, "stone": 4}, "build_time": 4.0,
		"description": "Passagem para o seu povo; bloqueia inimigos.", "perks": {4: "Portão de pedra", 7: "Portão real"}})

func _e(p: Dictionary) -> void:
	_save(_make("res://scripts/data/enemy_data.gd", p), "enemies")

func _enemies() -> void:
	_e({"id": "goblin", "display_name": "Goblin", "hp": 32.0, "speed": 1.5, "damage": 5.0, "cost": 2, "xp": 4, "gold": 1})
	_e({"id": "slime", "display_name": "Slime", "hp": 40.0, "speed": 1.0, "damage": 4.0, "splits": 2, "cost": 3, "xp": 4, "gold": 1})
	_e({"id": "wolf", "display_name": "Lobo", "hp": 30.0, "speed": 2.5, "damage": 6.0, "attack_interval": 0.8, "behavior": "hunter", "cost": 3, "min_wave": 2, "xp": 5, "gold": 1, "cycles": true})
	_e({"id": "skeleton", "display_name": "Esqueleto", "hp": 50.0, "speed": 1.2, "damage": 8.0, "armor": 4.0, "cost": 4, "min_wave": 3, "xp": 7, "gold": 2})
	_e({"id": "zombie", "display_name": "Zumbi", "hp": 85.0, "speed": 0.8, "damage": 9.0, "attack_interval": 1.3, "cost": 5, "min_wave": 3, "xp": 8, "gold": 2})
	_e({"id": "bat", "display_name": "Morcego", "hp": 26.0, "speed": 2.0, "damage": 4.0, "flying": true, "cost": 4, "min_wave": 4, "xp": 6, "gold": 2, "cycles": true})
	_e({"id": "dark_archer", "display_name": "Arqueiro Sombrio", "hp": 42.0, "speed": 1.2, "damage": 7.0, "attack_range": 4.5, "attack_interval": 1.4, "projectile": "arrow", "cost": 6, "min_wave": 5, "xp": 10, "gold": 3})
	_e({"id": "spider", "display_name": "Aranha Gigante", "hp": 70.0, "speed": 1.9, "damage": 9.0, "behavior": "hunter", "cost": 6, "min_wave": 6, "xp": 11, "gold": 3, "cycles": true})
	_e({"id": "orc", "display_name": "Orc", "hp": 140.0, "speed": 1.0, "damage": 15.0, "attack_interval": 1.4, "structure_multiplier": 1.5, "armor": 2.0, "cost": 9, "min_wave": 7, "xp": 16, "gold": 5})
	_e({"id": "barbarian", "display_name": "Bárbaro", "hp": 120.0, "speed": 1.6, "damage": 17.0, "behavior": "siege", "structure_multiplier": 2.0, "cost": 10, "min_wave": 9, "xp": 18, "gold": 5})
	_e({"id": "dark_mage", "display_name": "Mago Sombrio", "hp": 65.0, "speed": 1.05, "damage": 14.0, "attack_range": 4.2, "attack_interval": 1.8, "projectile": "dark_orb", "damage_type": "magic", "aura": 0.3, "magic_resist": 0.5, "cost": 10, "min_wave": 10, "xp": 20, "gold": 6})
	_e({"id": "spectral", "display_name": "Tropa Espectral", "hp": 90.0, "speed": 1.5, "damage": 13.0, "flying": true, "armor": 10.0, "cost": 11, "min_wave": 12, "xp": 20, "gold": 6})
	_e({"id": "golem", "display_name": "Golem", "hp": 420.0, "speed": 0.65, "damage": 30.0, "attack_interval": 2.0, "behavior": "siege", "structure_multiplier": 2.5, "armor": 8.0, "cost": 20, "min_wave": 13, "xp": 36, "gold": 10})
	_e({"id": "demon", "display_name": "Demônio", "hp": 210.0, "speed": 1.5, "damage": 24.0, "attack_range": 3.2, "attack_interval": 1.5, "projectile": "fireball", "damage_type": "magic", "flying": true, "magic_resist": 0.3, "cost": 18, "min_wave": 16, "xp": 34, "gold": 10})
	_e({"id": "black_knight", "display_name": "Cavaleiro Negro", "hp": 900.0, "speed": 1.3, "damage": 34.0, "attack_interval": 1.4, "attack_range": 1.2, "structure_multiplier": 2.0, "area_radius": 1.4, "armor": 5.0, "cost": 40, "min_wave": 5, "xp": 180, "gold": 60, "boss": true})
	_e({"id": "elder_golem", "display_name": "Golem Ancião", "hp": 1500.0, "speed": 0.6, "damage": 55.0, "attack_interval": 2.2, "attack_range": 1.4, "behavior": "siege", "structure_multiplier": 3.0, "area_radius": 2.2, "armor": 9.0, "cost": 60, "min_wave": 10, "xp": 300, "gold": 100, "boss": true})
	_e({"id": "lich", "display_name": "Lich", "hp": 1500.0, "speed": 0.8, "damage": 42.0, "attack_interval": 1.8, "attack_range": 5.0, "projectile": "dark_orb", "damage_type": "magic", "aura": 0.5, "area_radius": 1.3, "magic_resist": 0.5, "cost": 60, "min_wave": 15, "xp": 420, "gold": 140, "boss": true})
	_e({"id": "dragon", "display_name": "Dragão", "hp": 3000.0, "speed": 1.2, "damage": 70.0, "attack_interval": 2.0, "attack_range": 4.5, "projectile": "fireball", "damage_type": "magic", "flying": true, "structure_multiplier": 1.6, "area_radius": 1.8, "armor": 6.0, "cost": 90, "min_wave": 20, "xp": 700, "gold": 250, "boss": true})

func _units() -> void:
	var list := [
		{"id": "villager", "display_name": "Morador", "hp": 45.0, "speed": 2.5, "damage": 3.0, "civilian": true, "cost": {"food": 15}, "description": "Coleta, constrói e repara."},
		{"id": "guerreiro", "order": 1, "display_name": "Guerreiro", "hp": 130.0, "speed": 2.4, "damage": 13.0, "armor": 3.0, "cost": {"food": 40, "gold": 12}, "train_time": 12.0, "description": "Linha de frente resistente."},
		{"id": "arqueiro", "order": 2, "display_name": "Arqueiro", "hp": 70.0, "speed": 2.5, "damage": 11.0, "attack_range": 5.5, "attack_interval": 1.1, "projectile": "arrow", "cost": {"food": 30, "wood": 25, "gold": 10}, "train_time": 13.0, "required_level": 2, "description": "Ataca de longe, inclusive voadores."},
		{"id": "mago", "order": 3, "display_name": "Mago", "hp": 60.0, "speed": 2.2, "damage": 20.0, "attack_range": 5.0, "attack_interval": 1.7, "damage_type": "magic", "projectile": "orb", "splash": 1.0, "cost": {"food": 45, "gold": 30}, "train_time": 18.0, "required_level": 3, "description": "Dano mágico em área; ignora armadura."},
		{"id": "sacerdote", "order": 4, "display_name": "Sacerdote", "hp": 70.0, "speed": 2.3, "damage": 5.0, "attack_range": 4.0, "damage_type": "magic", "projectile": "holy", "heal": 6.0, "cost": {"food": 45, "gold": 25}, "train_time": 16.0, "required_level": 3, "description": "Cura aliados próximos."},
	]
	for p in list:
		_save(_make("res://scripts/data/unit_data.gd", p), "units")



func _items() -> void:
	var list := [
		["wood", "Madeira", "Guardada no estoque da vila.", "comum", "resource", {}],
		["stone", "Pedra", "Guardada no estoque da vila.", "comum", "resource", {}],
		["iron", "Ferro", "Minério usado em torres avançadas.", "incomum", "resource", {}],
		["food", "Comida", "Alimenta novos moradores, tropas e canhões.", "comum", "resource", {}],
		["gold", "Ouro", "Obtido em batalhas e baús.", "incomum", "resource", {}],
		["potion", "Poção de Vida", "Recupera 60 de vida.", "comum", "consumable", {"food": 15, "gold": 5}],
		["repair_kit", "Kit de Reparo", "Restaura por completo a construção mais danificada.", "incomum", "consumable", {"wood": 25, "iron": 5}],
		["ancient_tome", "Tomo Antigo", "Use para ganhar 1 ponto de talento.", "raro", "consumable", {}],
		["crystal_shard", "Fragmento de Cristal", "Use para ganhar 150 de experiência.", "raro", "consumable", {}],
		["boss_trophy", "Troféu de Chefe", "Prova de um chefe abatido. Guardado, concede +5% de ouro por noite.", "lendário", "trophy", {}],
	]
	for l in list:
		_save(_make("res://scripts/data/item_data.gd", {"id": l[0], "display_name": l[1], "description": l[2], "rarity": l[3], "kind": l[4], "recipe": l[5],
			"max_stack": 50 if l[4] == "resource" else 10}), "items")

func _talents() -> void:
	# id, nome, ramo, camada, ranks, efeito, valor, requisitos (qualquer um), texto
	var list := [
		["g_blade", "Lâmina Afiada", "Guerreiro", 0, 3, "player_dmg", 0.15, [], "+15% dano dos heróis"],
		["g_skin", "Pele de Ferro", "Guerreiro", 0, 3, "player_hp", 25.0, [], "+25 vida do herói"],
		["g_boots", "Passo Ligeiro", "Guerreiro", 1, 3, "move_speed", 0.08, ["g_blade", "g_skin"], "+8% velocidade do herói"],
		["g_crit", "Golpe Certeiro", "Guerreiro", 1, 3, "crit", 0.07, ["g_blade"], "+7% de crítico para os heróis"],
		["g_cleave", "Varredura", "Guerreiro", 2, 1, "cleave", 1.0, ["g_boots", "g_crit"], "Heróis corpo a corpo atingem todos ao redor"],
		["g_regen", "Segundo Fôlego", "Guerreiro", 2, 3, "regen", 1.0, ["g_skin", "g_boots"], "+1 vida por segundo"],
		["g_wise", "Veterano", "Guerreiro", 3, 3, "xp", 0.1, ["g_cleave", "g_regen"], "+10% experiência"],
		["e_aim", "Balística", "Engenheiro", 0, 5, "tower_dmg", 0.08, [], "+8% dano das torres e tropas"],
		["e_mason", "Alvenaria", "Engenheiro", 0, 3, "wall_hp", 0.2, [], "+20% vida de muralhas e portões"],
		["e_range", "Mira Longa", "Engenheiro", 1, 3, "tower_range", 0.07, ["e_aim"], "+7% alcance das torres"],
		["e_cost", "Planejamento", "Engenheiro", 1, 3, "build_cost", 0.07, ["e_aim", "e_mason"], "-7% custo de construção"],
		["e_speed", "Engrenagens", "Engenheiro", 2, 3, "tower_speed", 0.08, ["e_range", "e_cost"], "+8% cadência das torres"],
		["e_repair", "Pedreiros", "Engenheiro", 2, 3, "repair", 0.25, ["e_mason", "e_cost"], "Repara 25% dos danos ao amanhecer"],
		["e_fort", "Fortificação", "Engenheiro", 3, 3, "building_hp", 0.12, ["e_speed", "e_repair"], "+12% vida das construções"],
		["c_gather", "Mãos Calejadas", "Colono", 0, 5, "gather", 0.2, [], "+20% velocidade de coleta de todos"],
		["c_yield", "Boa Gestão", "Colono", 0, 3, "production", 0.15, [], "Moradores carregam +15%"],
		["c_pack", "Mochileiro", "Colono", 1, 3, "backpack", 4.0, ["c_gather"], "+4 espaços na mochila"],
		["c_loot", "Saqueador", "Colono", 1, 3, "reward", 0.15, ["c_gather", "c_yield"], "+15% recompensas da noite"],
		["c_temple", "Fé da Vila", "Colono", 2, 1, "unlock_temple", 1.0, ["c_yield", "c_loot"], "Desbloqueia o Templo"],
		["c_land", "Pioneiro", "Colono", 2, 3, "build_radius", 2.0, ["c_pack", "c_loot"], "+2 raio de construção"],
		["c_store", "Abundância", "Colono", 3, 3, "storage", 0.2, ["c_temple", "c_land"], "+20% limite de estoque"],
	]
	for l in list:
		_save(_make("res://scripts/data/talent_data.gd", {"id": l[0], "display_name": l[1], "branch": l[2], "tier": l[3], "max_rank": l[4],
			"effect": l[5], "value": l[6], "requires": l[7], "description": l[8]}), "talents")

## Tarefas do HUD: uma sequência de metas que ensina o jogo aos poucos.
## Cada tarefa lê o estado real do mundo (nada é marcado à mão), dá uma pequena recompensa
## e tem um atalho que leva o jogador direto ao lugar certo.
class_name TaskGuide
extends RefCounted

## [texto, como fazer, meta, recompensa em ouro]
const TASKS := [
	["Mande os moradores coletar", "Selecione um morador e clique numa árvore ou pedra.", 2, 10],
	["Chame um morador", "Clique na casa e use \"Chamar morador\".", 3, 10],
	["Construa uma torre", "Construir > Torre de Arqueiros, perto do Centro.", 2, 15],
	["Sobreviva à primeira noite", "Toque o sino quando estiver pronto.", 1, 20],
	["Tenha 3 casas", "Mais casas, mais moradores.", 3, 20],
	["Melhore o Centro da Vila", "Clique no Centro e use Melhorar.", 2, 25],
	["Construa um Quartel", "O Quartel recebe heróis e treina tropas.", 1, 25],
	["Chame um herói", "Heróis (K) > Chamar herói ao Quartel.", 2, 30],
	["Decrete algo na Prefeitura", "Vilas (V) > Prefeitura.", 1, 20],
	["Explore uma nova região", "Ande com o explorador para longe da vila.", 2, 30],
	["A vila vira Povoado", "Mais moradores e felicidade fazem a vila crescer.", 1, 40],
	["Torre no nível 3", "Melhore uma torre duas vezes.", 3, 40],
	["Sobreviva até a noite 5", "Reforce as defesas antes de cada noite.", 5, 60],
	# Capítulo II: o reino cresce
	["Derrote um chefe", "Na noite 5 vem o primeiro. Veja o contador no relógio.", 1, 60],
	["Compre o burro", "Montaria (J): o explorador anda mais rápido.", 1, 30],
	["Tenha 2 heróis", "Heróis (K) > Chamar herói ao Quartel.", 2, 40],
	["Abata um Marcado pela Brasa", "Monstros com contorno dourado. Largam equipamento melhor.", 1, 50],
	["Pesque 3 vezes", "Explorador na beira da água: E para pescar.", 3, 25],
	["Acenda um santuário da Brasa", "Mapa (M): os santuários apagados ficam um em cada região.", 1, 60],
	["Centro da Vila no nível 3", "Clique no Centro e use Melhorar.", 3, 60],
	["Sobreviva até a noite 10", "Cada noite fica mais dura: torres e heróis.", 10, 80],
	# Capítulo III: as brasas espalhadas
	["Explore 4 regiões", "Leve o explorador a terras novas.", 4, 60],
	["Funde uma segunda vila", "Construa outro Centro da Vila longe da capital.", 2, 80],
	["Torre no nível 5", "Melhore uma torre até o nível 5.", 5, 80],
	["Derrote 3 chefes", "Um a cada cinco noites.", 3, 100],
	["Acenda 3 santuários", "Cada santuário dá um bônus permanente.", 3, 120],
	["Reúna 12 habitantes", "Casas, comida e felicidade.", 12, 80],
	["Compre o cavalo", "Montaria (J), com o Centro no nível 3.", 2, 80],
	["Sobreviva até a noite 20", "Os chefes ficam mais fortes.", 20, 150],
	# Capítulo IV: o caminho do Farol
	["Abata 5 Marcados pela Brasa", "Eles aparecem em todas as noites.", 5, 120],
	["Acenda os 6 santuários", "Um em cada região do continente.", 6, 250],
	["Sobreviva até a noite 30", "Chefes novos aparecem da noite 25 em diante.", 30, 250],
	["Leve a Brasa ao Farol", "Com os 6 santuários acesos, vença a noite 50.", 50, 500],
]

## Na demo as tarefas param no fim do capítulo I.
const DEMO_TASKS := 13

static func done() -> bool:
	return Game.tasks_done >= (DEMO_TASKS if Game.demo else TASKS.size())

## Texto curto da tarefa atual (para o gancho do amanhecer), ou "".
static func current_text() -> String:
	return "" if done() else str(TASKS[Game.tasks_done][0])

## Progresso atual da tarefa i.
static func have(w: World, i: int) -> int:
	match i:
		0: return w.units.list.filter(func(u): return u.data.civilian and u.job == Unit.Job.GATHER).size()
		1: return w.villages.population()
		2: return w.buildings.list.filter(func(b): return b.data.is_tower() and b.working()).size()
		3: return Game.wave - 1
		4: return w.buildings.count("house", null, true)
		5: return w.villages.capital().hall.level
		6: return w.buildings.count("barracks", null, true)
		7: return w.champions.all().size()
		8: return 1 if w.villages.list.any(func(v): return not v.decrees.is_empty()) else 0
		9: return Game.regions_found.size()
		10: return w.villages.capital().stage
		11: return w.buildings.list.filter(func(b): return b.data.is_tower()).map(func(b): return b.level).max() if w.buildings.list.any(func(b): return b.data.is_tower()) else 0
		12: return Game.wave
		13: return Game.bosses_killed
		14: return Game.mount
		15: return w.champions.all().size()
		16: return Game.elites
		17: return Game.fish_caught
		18: return Game.shrines.size()
		19: return w.villages.capital().hall.level
		20: return Game.wave
		21: return Game.regions_found.size()
		22: return w.villages.list.size()
		23: return w.buildings.list.filter(func(b): return b.data.is_tower()).map(func(b): return b.level).max() if w.buildings.list.any(func(b): return b.data.is_tower()) else 0
		24: return Game.bosses_killed
		25: return Game.shrines.size()
		26: return w.villages.population()
		27: return Game.mount
		28: return Game.wave
		29: return Game.elites
		30: return Game.shrines.size()
		31: return Game.wave
		32: return Game.best_wave if Game.shrines.size() >= 6 else mini(Game.best_wave, 49)
	return 0

## Atalho da tarefa: abre o painel ou seleciona o que precisa ser usado.
static func act(ui: UIManager, i: int) -> void:
	var w := ui.world
	match i:
		0:
			var idle := w.units.idle_villagers()
			if not idle.is_empty():
				w.select_units([idle[0]])
				w.move_camera(idle[0].position)
		1:
			var houses := w.buildings.list.filter(func(b): return b.data.housing > 0 and b.data.id != "town_hall")
			if not houses.is_empty():
				w.select_building(houses[0])
				w.move_camera(houses[0].position)
		2, 4, 6:
			ui.open("build")
		3, 12, 13, 20, 24, 28, 31, 32:
			ui.open("prepare")
		14, 27:
			ui.open("stable")
		15:
			ui.open("heroes")
		18, 21, 25, 30:
			ui.open("map")
		19:
			var hall: Building = w.villages.capital().hall
			w.select_building(hall)
			w.move_camera(hall.position)
		22, 23:
			ui.open("build")
		5, 11:
			var b: Building = w.villages.capital().hall
			if i == 11:
				var towers := w.buildings.list.filter(func(x): return x.data.is_tower())
				if not towers.is_empty():
					b = towers[0]
			w.select_building(b)
			w.move_camera(b.position)
		7:
			ui.open("heroes")
		8, 10:
			Panels.tab = "Prefeitura" if i == 8 else "Progresso"
			ui.open("village")
		9:
			ui.open("map")

## Confere a tarefa atual; ao concluir, paga e passa para a próxima.
## Na demo, tarefas impossíveis (chamar outro herói) são puladas sem recompensa.
const DEMO_SKIP := [7]

static func check(w: World) -> void:
	while Game.demo and not done() and Game.tasks_done in DEMO_SKIP:
		Game.tasks_done += 1
	while not done() and have(w, Game.tasks_done) >= TASKS[Game.tasks_done][2]:
		var t: Array = TASKS[Game.tasks_done]
		Game.stock.add("gold", t[3])
		Game.tasks_done += 1
		Sound.play("done")
		Events.message.emit("Tarefa concluída: %s (+%d de ouro)." % [t[0], t[3]])

## Em saves antigos, pula sem recompensa o que já foi feito.
static func catch_up(w: World) -> void:
	while not done() and have(w, Game.tasks_done) >= TASKS[Game.tasks_done][2]:
		Game.tasks_done += 1

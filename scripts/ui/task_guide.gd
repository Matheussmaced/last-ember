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
]

static func done() -> bool:
	return Game.tasks_done >= TASKS.size()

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
		3, 12:
			ui.open("prepare")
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
static func check(w: World) -> void:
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

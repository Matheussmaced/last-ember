## Música, ambiente e efeitos. Os sistemas só chamam play()/at(); a trilha escolhe sozinha pelo estado do mundo.
extends Node

## Por som: [volume em dB, intervalo mínimo em segundos, vozes simultâneas]. Padrão: [-6, 0.05, 3].
const MIX := {
	"chop": [-13, 0.2, 2], "pick": [-15, 0.22, 2], "hammer": [-14, 0.2, 2], "leaves": [-16, 0.35, 2], "drop": [-16, 0.25, 1],
	"sword": [-11, 0.1, 3], "arrow": [-13, 0.09, 3], "magic": [-13, 0.12, 3], "dark": [-13, 0.15, 2], "fire": [-11, 0.15, 2], "holy": [-15, 0.2, 2],
	"cannon": [-8, 0.12, 2], "boom": [-10, 0.12, 2], "thud": [-13, 0.12, 2], "monster_die": [-11, 0.09, 3], "roar": [-3, 2.0, 1], "crumble": [-5, 0.3, 2],
	"click": [-10, 0.04, 2], "open": [-12, 0.1, 1], "select": [-10, 0.08, 1], "order": [-10, 0.1, 1], "bell": [-5, 20.0, 1], "villager": [-10, 0.5, 1],
	"victory": [-4, 2.0, 1], "upgrade": [-4, 0.6, 1], "defeat": [-4, 2.0, 1], "down": [-8, 0.3, 2],
}
const AMBIENT := {MapGenerator.T.FOREST: "amb_forest", MapGenerator.T.SNOW: "amb_snow", MapGenerator.T.SAND: "amb_desert", MapGenerator.T.MARSH: "amb_marsh", MapGenerator.T.ASH: "amb_ash",
	# biomas novos: reaproveitam o ambiente mais próximo
	MapGenerator.T.CRYSTAL: "amb_snow", MapGenerator.T.AUTUMN: "amb_forest", MapGenerator.T.SAVANNA: "amb_desert", MapGenerator.T.FUNGAL: "amb_marsh", MapGenerator.T.TUNDRA: "amb_snow", MapGenerator.T.CANYON: "amb_desert"}
const VOICES := 24
const REST := 4.0 ## pausa curta entre as músicas do dia (só o ambiente), para as trilhas se revezarem

var world: World
var guard: Guardiao ## partida do modo Guardião da Brasa, quando aberta
var streams: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var last: Dictionary = {}
var counts: Dictionary = {} ## quantas vezes cada som tocou (testes)
var music := {}
## Trilhas de dia em rodízio (1 e 2 originais; 3 e 4 no clima folk sombrio).
const DAY_TRACKS := 4
var ambient := {}
var theme := ""
var rest := 0.0
var day_track := 0
var day_order: Array = [] ## ordem embaralhada das trilhas do dia
var nights_heard := 0 ## conta as noites, para revezar as trilhas da noite e do chefe
var poll := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Musica", "Efeitos", "Esquerda", "Direita"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for side in [["Esquerda", -0.55], ["Direita", 0.55]]:
		var i := AudioServer.get_bus_index(side[0])
		AudioServer.set_bus_send(i, "Efeitos")
		var pan := AudioEffectPanner.new()
		pan.pan = side[1]
		AudioServer.add_bus_effect(i, pan)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for file in ResourceLoader.list_directory("res://assets/audio"):
		if file.ends_with(".wav"):
			var s: AudioStreamWAV = load("res://assets/audio/" + file)
			var id := file.get_basename()
			if id.begins_with("amb_") or id.begins_with("music_"):
				if not id.begins_with("music_day"):
					s.loop_mode = AudioStreamWAV.LOOP_FORWARD
					s.loop_end = int(round(s.get_length() * s.mix_rate))
				streams[id] = s
			else:
				var name := id.substr(0, id.rfind("_"))
				if not streams.has(name):
					streams[name] = []
				streams[name].append(s)
	for k in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	music = _deck("Musica")
	ambient = _deck("Efeitos")
	apply_volume()
	Events.night_started.connect(func(_w): play("bell"))
	Events.night_ended.connect(func(r):
		play("victory" if r.victory else "defeat")
		rest = 5.0)
	Events.level_up.connect(func(_l): play("level"))
	Events.building_destroyed.connect(func(b): at("crumble", b.position))
	Events.enemy_killed.connect(func(d, p, _r): at("roar" if d.boss else "monster_die", p))
	get_tree().node_added.connect(func(node):
		if node is BaseButton and not node.has_meta("quiet"):
			node.pressed.connect(play.bind("click")))

func _deck(bus: String) -> Dictionary:
	var d := {"id": "", "players": [], "now": 0}
	for k in 2:
		var p := AudioStreamPlayer.new()
		p.bus = bus
		p.volume_db = -60.0
		add_child(p)
		d.players.append(p)
	return d

func apply_volume() -> void:
	for pair in [["Musica", "music"], ["Efeitos", "effects"]]:
		var v := clampf(float(Game.settings[pair[1]]) / 100.0, 0.0, 1.0)
		var i := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, v * v)))
		AudioServer.set_bus_mute(i, v <= 0.0 or Game.settings.mute)

func play(id: String, bus := "Efeitos", extra_db := 0.0) -> void:
	var mix: Array = MIX.get(id, [-6, 0.05, 3])
	var now := Time.get_ticks_msec() / 1000.0
	if now - last.get(id, -100.0) < mix[1] or not streams.has(id):
		return
	var free: AudioStreamPlayer
	var same := 0
	for p in voices:
		if not p.playing:
			free = p
		elif p.get_meta("id") == id:
			same += 1
	if free == null or same >= mix[2]:
		return
	last[id] = now
	counts[id] = counts.get(id, 0) + 1
	free.stream = streams[id].pick_random()
	free.bus = bus
	free.volume_db = mix[0] + extra_db
	free.pitch_scale = randf_range(0.95, 1.05) if mix[0] <= -10 else 1.0
	free.set_meta("id", id)
	free.play()

## Som num ponto do mundo: só se ouve perto da tela; o lado acompanha a posição.
func at(id: String, p: Vector2) -> void:
	if guard:
		play(id)
		return
	if world == null or not world.on_screen(p):
		return
	var off := (p - world.view.get_center()) / (world.view.size / 2.0)
	play(id, "Esquerda" if off.x < -0.35 else ("Direita" if off.x > 0.35 else "Efeitos"), -5.0 * minf(1.5, off.length()))

func _process(delta: float) -> void:
	_fade(music, delta, 0.6)
	_fade(ambient, delta, 0.45)
	rest = maxf(0.0, rest - delta)
	poll -= delta
	if poll <= 0.0:
		poll = 0.25
		_direct()

## Escolhe trilha e ambiente conforme o estado do jogo.
func _direct() -> void:
	var want := "menu"
	var air := ""
	if guard:
		want = "day"
		if not guard.foes.is_empty() or not guard.queue.is_empty():
			want = "boss" if guard.foes.any(func(f): return f.e.data.boss) else "night"
		air = AMBIENT.get(guard.map_def.tile, "amb_field")
	elif world:
		want = "day"
		if world.is_night:
			want = "boss" if world.enemies.active.any(func(e): return e.data.boss and e.camp < 0) else "night"
			# noites alternam entre as duas trilhas; chefes também
			if want == "night" and nights_heard % 2 == 1:
				want = "night_2"
			elif want == "boss" and nights_heard % 2 == 1:
				want = "boss_2"
			# depois que o chefe cai, o tema dele continua até o amanhecer só se restar outro
		var c := Vector2i(Iso.to_grid(world.cam_pos))
		var tile: int = world.map.region_tile(world.map.region_map[c.y * MapGenerator.SIZE + c.x]) if MapGenerator.inside(c) else MapGenerator.T.GRASS
		air = AMBIENT.get(tile, "amb_field")
		if world.darkness() > 0.6 and air in ["amb_field", "amb_forest"]:
			air = "amb_night"
	if want != theme:
		if want.begins_with("boss"):
			play("roar")
		if want == "day" and theme.begins_with("night") or want == "day" and theme.begins_with("boss"):
			nights_heard += 1
		theme = want
		if want == "day":
			rest = maxf(rest, 3.0)
	if want != "day":
		_switch(music, "music_" + want)
	elif not music.id.begins_with("music_day") or not music.players[music.now].playing:
		if music.id != "":
			rest = maxf(rest, REST if music.id.begins_with("music_day") else 3.0)
			_switch(music, "")
		if rest <= 0.0:
			if day_order.is_empty():
				for i in DAY_TRACKS:
					day_order.append(i + 1)
				day_order.shuffle()
				if day_order[0] == day_track and DAY_TRACKS > 1:
					day_order.push_back(day_order.pop_front())
			day_track = day_order.pop_front()
			_switch(music, "music_day_%d" % day_track)
	_switch(ambient, air)

func _switch(deck: Dictionary, id: String) -> void:
	if deck.id == id:
		return
	deck.id = id
	deck.now = 1 - deck.now
	var p: AudioStreamPlayer = deck.players[deck.now]
	p.stop()
	if id != "":
		p.stream = streams[id]
		p.volume_db = -60.0 if deck == ambient else -14.0
		p.play()

func _fade(deck: Dictionary, delta: float, speed: float) -> void:
	for k in 2:
		var p: AudioStreamPlayer = deck.players[k]
		if not p.playing:
			continue
		var goal := (-9.0 if deck == music else -13.0) if k == deck.now and deck.id != "" else -60.0
		var v := move_toward(db_to_linear(p.volume_db), db_to_linear(goal), delta * speed * 0.35)
		p.volume_db = linear_to_db(maxf(v, 0.001))
		if goal < -50.0 and v <= 0.0011:
			p.stop()

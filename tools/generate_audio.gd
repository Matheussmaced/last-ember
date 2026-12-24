## Sintetiza toda a trilha e os efeitos em res://assets/audio (WAV). Nada vem de terceiros.
## Uso: godot --headless --path . --script res://tools/generate_audio.gd -- [parte ...]
## Partes: menu day_1 day_2 night boss ambient sfx (sem argumento: todas). Podem rodar em paralelo.
extends SceneTree

const SR := 32000
const OUT := "res://assets/audio/"
const NOTES := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
const CHORDS := {"Dm": ["D", "F", "A"], "F": ["F", "A", "C"], "C": ["C", "E", "G"], "G": ["G", "B", "D"], "D": ["D", "F#", "A"], "Em": ["E", "G", "B"],
	"Am": ["A", "C", "E"], "Bb": ["Bb", "D", "F"], "Gm": ["G", "Bb", "D"], "A": ["A", "C#", "E"]}
var L: PackedFloat32Array
var R: PackedFloat32Array
var n := 0
var beat := 0.5
var waves: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_table("flute", [1.0, 0.22, 0.1, 0.03])
	_table("horn", [1.0, 0.75, 0.55, 0.35, 0.22, 0.12, 0.06])
	_table("strings", [1.0, 0.5, 0.36, 0.26, 0.2, 0.16, 0.12, 0.09, 0.07, 0.05])
	_table("choir", [1.0, 0.35, 0.5, 0.2, 0.05, 0.08])
	_table("bass", [1.0, 0.4, 0.15, 0.05])
	_table("sine", [1.0])
	_table("buzz", [1.0, 0.8, 0.7, 0.6, 0.5, 0.45, 0.4, 0.35, 0.3, 0.25, 0.2, 0.18, 0.15])
	var parts := OS.get_cmdline_user_args()
	for p in (parts if not parts.is_empty() else PackedStringArray(["menu", "day_1", "day_2", "day_3", "day_4", "night", "night_2", "boss", "boss_2", "ambient", "sfx"])):
		rng.seed = hash(p)
		call("_" + p)
		print("AUDIO_OK ", p)
	quit()

# ---------- sintetizador ----------
func _table(name: String, harmonics: Array) -> void:
	var t := PackedFloat32Array()
	t.resize(2048)
	var top := 0.0
	for i in 2048:
		var v := 0.0
		for k in harmonics.size():
			v += harmonics[k] * sin(TAU * i * (k + 1) / 2048.0 + k * 0.7)
		t[i] = v
		top = maxf(top, absf(v))
	for i in 2048:
		t[i] /= top
	waves[name] = t

func _start(seconds: float) -> void:
	n = int(seconds * SR)
	L = PackedFloat32Array()
	L.resize(n)
	R = PackedFloat32Array()
	R.resize(n)

func hz(note: String) -> float:
	var semi: int = NOTES[note[0]]
	var k := 1
	if note[1] == "#":
		semi += 1
		k = 2
	elif note[1] == "b":
		semi -= 1
		k = 2
	return 440.0 * pow(2.0, (semi - 9 + 12 * (int(note.substr(k)) - 4)) / 12.0)

## Nota sustentada por tabela de onda. O fim dá a volta no início, para o laço não ter emenda.
func tone(at: float, dur: float, f0: float, vol: float, wave: String, pan := 0.0, attack := 0.02, release := 0.1, vibrato := 0.0, f1 := 0.0, decay := 0.0, breath := 0.0) -> void:
	var w: PackedFloat32Array = waves[wave]
	var total := int((dur + release) * SR)
	var att := maxf(1.0, attack * SR)
	var rel := maxf(1.0, release * SR)
	var hold := dur * SR
	var i := posmod(int(at * SR), n)
	var ph := 0.0
	var inc := f0 * 2048.0 / SR
	var grow := pow((f1 if f1 > 0.0 else f0) / f0, 1.0 / total)
	var fade := exp(-decay / SR)
	var amp := vol
	var gl := amp * cos((pan + 1.0) * PI / 4.0)
	var gr := amp * sin((pan + 1.0) * PI / 4.0)
	var env := 1.0
	var vib := 0.0
	for s in total:
		var e := env
		if s < att:
			e *= s / att
		if s > hold:
			e *= maxf(0.0, 1.0 - (s - hold) / rel)
		if vibrato > 0.0 and s & 63 == 0:
			vib = sin(s * TAU * 5.2 / SR) * vibrato * minf(1.0, s / (0.35 * SR))
		ph += inc * (1.0 + vib)
		var v := w[int(ph) & 2047]
		if breath > 0.0:
			v += (randf() - 0.5) * breath
		v *= e
		L[i] += v * gl
		R[i] += v * gr
		inc *= grow
		env *= fade
		i += 1
		if i >= n:
			i = 0

## Corda dedilhada (Karplus-Strong com afinação fracionária).
func pluck(at: float, f: float, vol: float, pan := 0.0, sustain := 1.8, bright := 0.6) -> void:
	var period := SR / f - 0.4286
	var size := int(period) + 2
	var frac := period - int(period)
	var d := PackedFloat32Array()
	d.resize(size)
	var lp := 0.0
	for k in size:
		lp += bright * (rng.randf_range(-1, 1) - lp)
		d[k] = lp
	var keep := pow(0.001, 1.0 / (f * sustain))
	var gl := vol * cos((pan + 1.0) * PI / 4.0)
	var gr := vol * sin((pan + 1.0) * PI / 4.0)
	var i := posmod(int(at * SR), n)
	var k := 0
	lp = 0.0
	var total := int(sustain * SR)
	for s in total:
		# d[k] é a amostra mais antiga (size atrás); a leitura fica a "period" de distância
		var a := k + 2
		if a >= size: a -= size
		var b := k + 1
		if b >= size: b -= size
		var x := d[a] * (1.0 - frac) + d[b] * frac
		lp += 0.7 * (x - lp)
		d[k] = lp * keep
		var v := lp * minf(1.0, (total - s) / 2000.0)
		L[i] += v * gl
		R[i] += v * gr
		k += 1
		if k >= size: k = 0
		i += 1
		if i >= n: i = 0

## Ruído filtrado: passa-baixa que vai de lp0 a lp1 (Hz) e passa-alta hp.
func noise(at: float, dur: float, vol: float, lp0: float, lp1 := 0.0, hp := 0.0, attack := 0.002, decay := 0.0, pan := 0.0) -> void:
	var total := int(dur * SR)
	var i := posmod(int(at * SR), n)
	var c := 1.0 - exp(-TAU * lp0 / SR)
	var c1 := 1.0 - exp(-TAU * (lp1 if lp1 > 0.0 else lp0) / SR)
	var step := (c1 - c) / total
	var h := 1.0 - exp(-TAU * hp / SR)
	var y := 0.0
	var z := 0.0
	var low := 0.0
	var env := 1.0
	var fade := exp(-decay / SR)
	var att := attack * SR
	var gl := vol * cos((pan + 1.0) * PI / 4.0)
	var gr := vol * sin((pan + 1.0) * PI / 4.0)
	for s in total:
		y += c * (randf() * 2.0 - 1.0 - y)
		z += c * (y - z)
		low += h * (z - low)
		var e := env * minf(1.0, (total - s) / 300.0)
		if s < att: e *= s / att
		var v := (z - low) * e
		L[i] += v * gl
		R[i] += v * gr
		c += step
		env *= fade
		i += 1
		if i >= n: i = 0

func drum(at: float, vol: float, f := 90.0, pan := 0.0) -> void:
	tone(at, 0.28, f * 1.7, vol, "sine", pan, 0.002, 0.12, 0.0, f * 0.75, 9.0)
	noise(at, 0.06, vol * 0.5, 1800, 500, 0, 0.001, 45.0, pan)

func shaker(at: float, vol: float, pan := 0.3) -> void:
	noise(at, 0.07, vol, 12000, 9000, 5000, 0.004, 50.0, pan)

## Eco curto alternando os lados; duas voltas para a cauda emendar no laço.
func echo(wet: float, time := 0.27, feedback := 0.42) -> void:
	var da := int(time * SR)
	var db := int(time * 1.31 * SR)
	var a := PackedFloat32Array()
	a.resize(n)
	var b := PackedFloat32Array()
	b.resize(n)
	var la := 0.0
	var lb := 0.0
	for turn in 2:
		for i in n:
			var ja := i - da
			if ja < 0: ja += n
			var jb := i - db
			if jb < 0: jb += n
			la += 0.35 * (L[ja] + b[ja] * feedback - la)
			lb += 0.35 * (R[jb] + a[jb] * feedback - lb)
			a[i] = la
			b[i] = lb
	for i in n:
		L[i] += (a[i] * 0.75 + b[i] * 0.25) * wet
		R[i] += (b[i] * 0.75 + a[i] * 0.25) * wet

func write(name: String, stereo: bool, peak := 0.8) -> void:
	var top := 0.0001
	for i in n:
		top = maxf(top, maxf(absf(L[i]), absf(R[i])) if stereo else absf(L[i]))
	var g := peak * 32767.0 / top
	var data := PackedByteArray()
	data.resize(n * (4 if stereo else 2))
	if stereo:
		for i in n:
			data.encode_s16(i * 4, int(L[i] * g))
			data.encode_s16(i * 4 + 2, int(R[i] * g))
	else:
		for i in n:
			data.encode_s16(i * 2, int(L[i] * g))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = stereo
	w.data = data
	var err := w.save_to_wav(OUT + name + ".wav")
	if err != OK:
		push_error("falha ao salvar " + name)

# ---------- composição ----------
## "D5:1.5 R:1": nota e duração em tempos. fn(instante, segundos, frequência, nota)
func line(start_beat: float, text: String, fn: Callable) -> float:
	var t := start_beat
	for tok in text.replace("|", " ").split(" ", false):
		var p := tok.split(":")
		var d := float(p[1])
		if p[0] != "R":
			fn.call(t * beat, d * beat, hz(p[0]))
		t += d
	return t

func flute(vol: float, pan := 0.2, mult := 1.0) -> Callable:
	return func(t, d, f): tone(t, d * 0.92, f * mult, vol, "flute", pan, 0.05, 0.14, 0.006, 0.0, 0.0, 0.07)

func horn(vol: float, pan := -0.2, mult := 1.0) -> Callable:
	return func(t, d, f): tone(t, d * 0.9, f * mult, vol, "horn", pan, 0.07, 0.18, 0.003, 0.0, 0.35)

func lute(vol: float, pan := -0.15, mult := 1.0) -> Callable:
	return func(t, d, f): pluck(t, f * mult, vol, pan, 2.0, 0.7)

func violin(vol: float, pan := 0.25, mult := 1.0) -> Callable:
	return func(t, d, f):
		tone(t, d * 0.95, f * mult * 0.997, vol * 0.6, "strings", pan, 0.09, 0.2, 0.006)
		tone(t, d * 0.95, f * mult * 1.003, vol * 0.6, "strings", -pan, 0.09, 0.2, 0.005)

## Arpejo de alaúde: índices do acorde (0 1 2, +3 = oitava acima) em colcheias.
func arpeggio(start_beat: float, beats: int, chord: String, pattern: Array, vol: float, octave := 3) -> void:
	for k in beats * 2:
		var i: int = pattern[k % pattern.size()]
		if i >= 0:
			pluck((start_beat + k * 0.5) * beat + rng.randf_range(0, 0.008), chord_hz(chord, i, octave), vol * rng.randf_range(0.8, 1.0), -0.25 + 0.1 * (i % 3), 1.7, 0.45)

func chord_hz(chord: String, i: int, octave: int) -> float:
	var f := hz(CHORDS[chord][i % 3] + str(octave + i / 3))
	var root := hz(CHORDS[chord][0] + str(octave + i / 3))
	return f if f >= root else f * 2.0

func pad(start_beat: float, beats: float, chord: String, vol: float, wave := "strings", octave := 3) -> void:
	for i in 3:
		var f := chord_hz(chord, i, octave)
		tone(start_beat * beat, beats * beat * 0.96, f * 0.998, vol, wave, -0.5 + 0.5 * i, 0.35, 0.5, 0.003)
		tone(start_beat * beat, beats * beat * 0.96, f * 1.003, vol, wave, 0.5 - 0.5 * i, 0.4, 0.5, 0.003)

func bass(start_beat: float, beats: float, chord: String, vol: float) -> void:
	tone(start_beat * beat, beats * beat * 0.9, chord_hz(chord, 0, 2), vol, "bass", 0.0, 0.02, 0.15, 0.0, 0.0, 0.8)

func _menu() -> void:
	beat = 60.0 / 74.0
	_start(64 * beat)
	var chords := "Dm F C G Dm Bb C Dm".split(" ")
	var tune := "D4:1 A4:2 G4:.5 F4:.5 | A4:2 C5:2 | G4:1.5 E4:.5 C4:1 E4:1 | D4:1 G4:1 B4:2 | D5:1.5 C5:.5 A4:2 | Bb4:1 A4:.5 G4:.5 F4:2 | G4:1 A4:.5 G4:.5 E4:2 | D4:4"
	for turn in 2:
		for k in 8:
			var b := turn * 32 + k * 4
			arpeggio(b, 4, chords[k], [0, 2, 3, 4, 5, 4, 3, 2], 0.2)
			bass(b, 4, chords[k], 0.22)
			pad(b, 4, chords[k], 0.018 + 0.014 * turn)
			if turn == 1:
				drum(b * beat, 0.28, 70)
				drum((b + 2.5) * beat, 0.14, 85, -0.2)
				drum((b + 3) * beat, 0.18, 85, 0.2)
		line(turn * 32, tune, horn(0.15))
		if turn == 1:
			line(32, tune, flute(0.1, 0.3, 2.0))
	echo(0.5, 0.31)
	write("music_menu", true)

func _day_1() -> void:
	beat = 60.0 / 98.0
	_start(99 * beat)
	var part_a := "G D Em C G C D G".split(" ")
	var part_b := "Em C G D Am C D D".split(" ")
	var a1 := "D5:1 B4:.5 C5:.5 D5:1 | A4:2 F#4:1 | G4:1 A4:.5 B4:.5 G4:1 | E4:2 G4:1 | B4:1 C5:.5 D5:.5 B4:1 | E5:1.5 D5:.5 C5:1 | A4:1 B4:.5 A4:.5 F#4:1 | G4:3"
	var a2 := "D5:1 B4:.5 C5:.5 D5:1 | A4:1 B4:.5 A4:.5 F#4:1 | G4:1 A4:.5 B4:.5 G4:1 | E4:1 G4:1 C5:1 | B4:1 C5:.5 D5:.5 G5:1 | E5:1.5 D5:.5 C5:1 | C5:.5 B4:.5 A4:1 F#4:1 | G4:3"
	var b1 := "E5:1.5 D5:.5 B4:1 | C5:1 E5:1 G5:1 | D5:2 B4:1 | A4:2 R:1 | C5:1 B4:.5 A4:.5 C5:1 | E5:1 D5:.5 C5:.5 E5:1 | F#5:1 E5:1 D5:1 | D5:2 C5:1"
	for s in 4:
		var chords := part_b if s == 2 else part_a
		for k in 8:
			var b := s * 24 + k * 3
			arpeggio(b, 3, chords[k], [0, 2, 3, 4, 3, 2], 0.2 if s > 0 else 0.17)
			bass(b, 3, chords[k], 0.16)
			if s >= 2:
				pad(b, 3, chords[k], 0.018)
			if s == 1 or s == 3:
				drum(b * beat, 0.16, 95)
				shaker((b + 1) * beat, 0.12)
				shaker((b + 2) * beat, 0.12)
	line(0, a1, lute(0.3, 0.1))
	line(24, a2, flute(0.15))
	line(48, b1, violin(0.11))
	line(72, a1, flute(0.15))
	line(72, a1, lute(0.16, -0.3, 0.5))
	pluck(96 * beat, hz("G3"), 0.25)
	pluck(96.1 * beat, hz("D4"), 0.2)
	pluck(96.2 * beat, hz("G4"), 0.2)
	echo(0.45, 0.24)
	write("music_day_1", true)

func _day_2() -> void:
	beat = 60.0 / 82.0
	_start(84 * beat)
	var part_a := "Dm C Dm Am F C G Dm".split(" ")
	var part_b := "F G Am Am".split(" ")
	var a := "D5:1.5 E5:.5 F5:1 E5:.5 D5:.5 | C5:2 G4:1 C5:1 | D5:1 A4:1 F4:1 A4:1 | E4:3 R:1 | F4:1 A4:1 C5:1.5 A4:.5 | G4:1 C5:1 E5:2 | D5:1 B4:.5 C5:.5 D5:1 B4:1 | A4:1 F4:.5 E4:.5 D4:2"
	var b := "A4:2 C5:2 | B4:2 D5:2 | C5:1.5 D5:.5 E5:2 | A4:3 R:1"
	var at := 0
	for s in 3:
		for c in (part_b if s == 1 else part_a):
			arpeggio(at, 4, c, [0, -1, 2, 3, 4, -1, 3, 2], 0.2)
			bass(at, 4, c, 0.15)
			if s > 0:
				pad(at, 4, c, 0.02)
			if s == 2:
				drum(at * beat, 0.16, 80)
				drum((at + 2) * beat, 0.1, 100, 0.2)
				shaker((at + 3) * beat, 0.08)
			at += 4
	line(0, a, flute(0.14))
	line(32, b, violin(0.11))
	line(48, a, violin(0.1))
	line(48, a, lute(0.2, 0.3))
	pluck(80 * beat, hz("D3"), 0.25)
	pluck(80.15 * beat, hz("A3"), 0.2)
	pluck(80.3 * beat, hz("D4"), 0.2)
	echo(0.5, 0.33)
	write("music_day_2", true)

func _night() -> void:
	beat = 60.0 / 104.0
	_start(96 * beat)
	var chords := "Dm Dm Bb Bb Gm Gm A A".split(" ")
	var tune := "D4:3 E4:.5 F4:.5 | A4:4 | Bb4:2 A4:1 G4:1 | F4:4 | G4:2 Bb4:2 | A4:1 G4:1 F4:1 D4:1 | E4:3 F4:1 | C#4:4"
	for s in 3:
		for k in 8:
			var b := s * 32 + k * 4
			for e in 8:
				var i: int = [0, 0, 2, 0, 1, 0, 2, 1][e]
				tone((b + e * 0.5) * beat, beat * 0.3, chord_hz(chords[k], i, 2), 0.13 if e % 4 == 0 else 0.09, "strings", -0.3, 0.008, 0.08, 0.0, 0.0, 3.0)
			pad(b, 4, chords[k], 0.02, "choir" if s == 1 else "strings")
			drum(b * beat, 0.34, 62)
			drum((b + 1.5) * beat, 0.16, 75, -0.2)
			drum((b + 2) * beat, 0.26, 62)
			if s > 0:
				for q in [3.0, 3.5, 3.75]:
					drum((b + q) * beat, 0.14, 100, 0.25)
	line(32, tune, horn(0.15))
	line(64, tune, violin(0.12, 0.3, 2.0))
	line(64, tune, horn(0.11))
	echo(0.4, 0.29)
	write("music_night", true)

func _boss() -> void:
	beat = 60.0 / 140.0
	_start(128 * beat)
	var chords := "Dm Bb C A Dm Bb Gm A".split(" ")
	var tune := "D5:1 A4:.5 D5:.5 F5:1 E5:1 | D5:1 Bb4:1 F4:1 Bb4:1 | C5:1 G4:.5 C5:.5 E5:1 D5:1 | C#5:2 A4:2 | A4:.5 D5:.5 F5:.5 A5:1.5 G5:1 | F5:2 D5:2 | Bb4:.5 D5:.5 G5:1 F5:1 D5:1 | E5:2 C#5:2"
	for s in 4:
		for k in 8:
			var b := s * 32 + k * 4
			for q in 4:
				for e in [0.0, 0.5, 0.75]:
					tone((b + q + e) * beat, beat * 0.2, chord_hz(chords[k], 0 if q < 3 else 2, 2), 0.15 if e == 0.0 else 0.1, "strings", -0.25, 0.006, 0.06, 0.0, 0.0, 4.0)
			drum(b * beat, 0.4, 58)
			drum((b + 2) * beat, 0.34, 58)
			noise((b + 1) * beat, 0.16, 0.16, 5000, 2500, 900, 0.001, 22.0, 0.1)
			noise((b + 3) * beat, 0.16, 0.16, 5000, 2500, 900, 0.001, 22.0, 0.1)
			if s > 0:
				drum((b + 3.5) * beat, 0.2, 95, 0.25)
			pad(b, 4, chords[k], 0.034 if s == 2 else 0.018, "choir" if s != 1 else "strings", 4 if s == 2 else 3)
	line(32, tune, horn(0.16, -0.1))
	line(64, "D4:4 | F4:4 | E4:4 | C#4:4 | D4:4 | F4:4 | G4:4 | A4:4", horn(0.15))
	line(96, tune, horn(0.14, -0.2))
	line(96, tune, violin(0.1, 0.35))
	echo(0.3, 0.21, 0.35)
	write("music_boss", true)

# ---------- ambientes ----------
func _wind(vol: float, lp: float, hp: float, gusts: int) -> void:
	# Rajadas sobrepostas com entrada e saída lentas: sem emenda audível no laço.
	var length := float(n) / SR
	for k in gusts:
		var d := length / gusts * 2.2
		var total := int(d * SR)
		var i := posmod(int((k + rng.randf() * 0.4) * length / gusts * SR), n)
		var c := 1.0 - exp(-TAU * lp * rng.randf_range(0.7, 1.4) / SR)
		var h := 1.0 - exp(-TAU * hp / SR)
		var y := 0.0
		var z := 0.0
		var low := 0.0
		var g := vol * rng.randf_range(0.6, 1.0)
		for s in total:
			y += c * (randf() * 2.0 - 1.0 - y)
			z += c * (y - z)
			low += h * (z - low)
			var e := sin(PI * s / total)
			L[i] += (z - low) * e * e * g
			i += 1
			if i >= n: i = 0

func _bird(at: float, vol: float) -> void:
	var f := rng.randf_range(2300, 4200)
	var kind := rng.randi() % 3
	for k in rng.randi_range(2, 6):
		var t: float = at + k * [0.11, 0.17, 0.08][kind]
		var up: float = [1.35, 0.72, 1.12][kind]
		tone(t, 0.05, f * rng.randf_range(0.94, 1.06), vol, "sine", -1.0, 0.012, 0.03, 0.0, f * up)

func _crickets(vol: float, count: int) -> void:
	var length := float(n) / SR
	for k in count:
		var f := rng.randf_range(3700, 4700)
		var t := rng.randf() * length
		var g := vol * rng.randf_range(0.3, 1.0)
		for c in rng.randi_range(3, 9):
			for p in 3:
				tone(t + c * 0.42 + p * 0.035, 0.014, f, g, "sine", -1.0, 0.005, 0.01)

func _ambient() -> void:
	_start(24)
	_wind(0.5, 700, 150, 5)
	for k in 13: _bird(rng.randf() * 24.0, rng.randf_range(0.02, 0.07))
	write("amb_field", false, 0.5)
	_start(24)
	_wind(0.5, 1600, 500, 8)
	for k in 22: _bird(rng.randf() * 24.0, rng.randf_range(0.02, 0.08))
	for k in 3:
		var t := rng.randf() * 22.0
		for p in 9: noise(t + p * 0.06, 0.03, 0.5, 1500, 900, 400, 0.001, 110.0, -1.0)
	write("amb_forest", false, 0.5)
	_start(24)
	_wind(0.4, 400, 90, 4)
	_crickets(0.06, 20)
	for k in 2:
		var t := 5.0 + k * 11.0
		tone(t, 0.25, 420, 0.09, "flute", -1.0, 0.05, 0.12, 0.0, 380)
		tone(t + 0.5, 0.5, 400, 0.11, "flute", -1.0, 0.06, 0.2, 0.01, 350)
	write("amb_night", false, 0.45)
	_start(24)
	_wind(0.9, 520, 220, 7)
	_wind(0.35, 1500, 900, 5)
	write("amb_snow", false, 0.5)
	_start(24)
	_wind(0.9, 330, 100, 5)
	_wind(0.2, 3500, 2200, 6)
	write("amb_desert", false, 0.5)
	_start(24)
	_wind(0.4, 420, 100, 4)
	_crickets(0.03, 9)
	for k in 15:
		var t := rng.randf() * 24.0
		var f := rng.randf_range(95, 190)
		for c in rng.randi_range(1, 3):
			for p in 9: tone(t + c * 0.45 + p * 0.022, 0.012, f * 2.0, rng.randf_range(0.05, 0.1), "buzz", -1.0, 0.003, 0.01, 0.0, f)
	for k in 12: tone(rng.randf() * 24.0, 0.06, 320, 0.05, "sine", -1.0, 0.008, 0.04, 0.0, 800)
	write("amb_marsh", false, 0.5)
	_start(24)
	_wind(0.8, 260, 60, 5)
	for k in 6:
		tone(k * 4.0, 4.0, [55.0, 58.27, 51.9][k % 3], 0.09, "choir", -1.0, 2.0, 2.0, 0.01)
		tone(k * 4.0 + 1.5, 2.5, [311.0, 294.0, 277.0][k % 3], 0.018, "choir", -1.0, 1.2, 1.5, 0.02)
	write("amb_ash", false, 0.5)

# ---------- efeitos ----------
func fx(name: String, seconds: float, peak: float, fn: Callable, variants := 1) -> void:
	for v in variants:
		_start(seconds)
		fn.call(1.0 + (v - (variants - 1) / 2.0) * 0.13)
		write("%s_%d" % [name, v], false, peak)

func bell(t: float, f: float, vol: float, decay: float) -> void:
	for h in [[0.5, 0.5, 0.6], [1.0, 1.0, 1.0], [1.19, 0.5, 1.3], [1.5, 0.35, 1.6], [2.0, 0.45, 1.9], [2.74, 0.25, 2.8], [4.07, 0.12, 4.0]]:
		tone(t, 5.0 / decay, f * h[0], vol * h[1], "sine", -1.0, 0.002, 0.3, 0.0, 0.0, decay * h[2])

func notes(text: String, b: float, wave: String, vol: float, decay := 2.5) -> void:
	beat = b
	line(0.0, text, func(t, d, f): tone(t, d, f, vol, wave, -1.0, 0.015, 0.2, 0.003, 0.0, decay))

func _sfx() -> void:
	fx("chop", 0.28, 0.75, func(p):
		noise(0, 0.12, 1.0, 1700 * p, 500, 150, 0.001, 38.0, -1.0)
		tone(0, 0.1, 210 * p, 0.5, "bass", -1.0, 0.001, 0.05, 0.0, 130, 25.0), 3)
	fx("pick", 0.35, 0.6, func(p):
		noise(0, 0.05, 0.6, 5000, 2500, 900, 0.001, 70.0, -1.0)
		for h in [[1850, 0.35], [2790, 0.25], [4310, 0.12]]: tone(0, 0.25, h[0] * p, h[1], "sine", -1.0, 0.001, 0.05, 0.0, 0.0, 22.0), 3)
	fx("hammer", 0.22, 0.7, func(p):
		noise(0, 0.06, 1.0, 2600 * p, 900, 250, 0.001, 60.0, -1.0)
		tone(0, 0.08, 420 * p, 0.45, "bass", -1.0, 0.001, 0.04, 0.0, 300, 35.0), 3)
	fx("leaves", 0.35, 0.45, func(p): noise(0, 0.3, 1.0, 5200 * p, 2600, 1400, 0.06, 11.0, -1.0), 2)
	fx("drop", 0.3, 0.5, func(p):
		noise(0, 0.08, 0.7, 900 * p, 300, 60, 0.001, 35.0, -1.0)
		tone(0.02, 0.08, 620 * p, 0.25, "sine", -1.0, 0.003, 0.08, 0.0, 930 * p, 12.0), 2)
	fx("sword", 0.38, 0.65, func(p):
		noise(0, 0.12, 0.5, 2500, 6000, 1200, 0.03, 14.0, -1.0)
		for h in [[2150, 0.3], [3370, 0.25], [5100, 0.15]]: tone(0.07, 0.2, h[0] * p, h[1], "sine", -1.0, 0.001, 0.08, 0.0, 0.0, 17.0), 3)
	fx("arrow", 0.25, 0.45, func(p):
		pluck(0, 190 * p, 0.6, -1.0, 0.12, 0.9)
		noise(0.01, 0.18, 0.6, 3200 * p, 1300, 900, 0.015, 16.0, -1.0), 2)
	fx("magic", 0.6, 0.5, func(p):
		for k in 5: tone(k * 0.035, 0.2, (620 + k * 210) * p, 0.25, "flute", -1.0, 0.01, 0.2, 0.0, (900 + k * 260) * p, 6.0)
		noise(0, 0.3, 0.25, 7000, 3000, 2500, 0.04, 9.0, -1.0), 2)
	fx("dark", 0.6, 0.55, func(p):
		tone(0, 0.35, 330 * p, 0.5, "choir", -1.0, 0.02, 0.2, 0.05, 120 * p, 5.0)
		tone(0, 0.35, 349 * p, 0.4, "choir", -1.0, 0.02, 0.2, 0.05, 110 * p, 5.0)
		noise(0, 0.4, 0.4, 1200, 300, 80, 0.03, 8.0, -1.0), 2)
	fx("fire", 0.6, 0.6, func(p): noise(0, 0.55, 1.0, 2400 * p, 500, 120, 0.05, 6.0, -1.0), 2)
	fx("holy", 0.9, 0.45, func(_p):
		for k in 4: bell(k * 0.06, [784, 988, 1175, 1568][k], 0.25, 5.0))
	fx("cannon", 0.8, 0.85, func(p):
		noise(0, 0.6, 1.2, 1800 * p, 120, 30, 0.001, 8.0, -1.0)
		tone(0, 0.35, 130 * p, 0.8, "sine", -1.0, 0.002, 0.2, 0.0, 38, 8.0), 2)
	fx("boom", 0.7, 0.75, func(p):
		noise(0, 0.55, 1.0, 900 * p, 120, 20, 0.003, 8.0, -1.0)
		tone(0, 0.3, 90 * p, 0.6, "sine", -1.0, 0.002, 0.2, 0.0, 36, 9.0), 2)
	fx("thud", 0.25, 0.6, func(p):
		noise(0, 0.1, 0.9, 800 * p, 250, 40, 0.001, 35.0, -1.0)
		tone(0, 0.1, 150 * p, 0.6, "sine", -1.0, 0.001, 0.05, 0.0, 70, 22.0), 3)
	fx("monster_die", 0.55, 0.6, func(p):
		tone(0, 0.3, 260 * p, 0.6, "buzz", -1.0, 0.01, 0.15, 0.06, 75 * p, 5.0)
		noise(0.02, 0.35, 0.5, 1500 * p, 300, 150, 0.01, 9.0, -1.0), 3)
	fx("roar", 2.0, 0.85, func(_p):
		for k in 3: tone(k * 0.02, 1.2, 92 + k * 9, 0.4, "buzz", -1.0, 0.15, 0.6, 0.07, 48 + k * 5, 0.9)
		noise(0, 1.8, 0.9, 900, 220, 70, 0.15, 1.8, -1.0))
	fx("crumble", 1.5, 0.85, func(_p):
		noise(0, 1.3, 1.0, 900, 180, 30, 0.01, 2.6, -1.0)
		for k in 16: noise(rng.randf() * 1.0, 0.1, rng.randf_range(0.4, 1.0), rng.randf_range(600, 2200), 300, 80, 0.001, 35.0, -1.0))
	fx("done", 1.1, 0.5, func(_p): notes("G4:1 B4:1 D5:1 G5:3", 0.11, "horn", 0.4, 3.0))
	fx("villager", 0.8, 0.4, func(_p): notes("D5:1 G5:1 B5:2", 0.1, "flute", 0.5, 4.0))
	fx("ready", 0.9, 0.5, func(_p): notes("D4:1 D4:1 A4:4", 0.1, "horn", 0.5, 2.5))
	fx("bell", 5.5, 0.75, func(_p):
		for k in 3: bell(k * 1.25, 294, 0.5, 1.5))
	fx("level", 1.6, 0.55, func(_p):
		notes("C5:1 E5:1 G5:1 C6:5", 0.12, "flute", 0.4, 1.6)
		notes("C4:1 E4:1 G4:1 C5:5", 0.12, "horn", 0.3, 1.6))
	fx("victory", 3.6, 0.65, func(_p):
		notes("G4:1 G4:1 G4:1 C5:3 G4:1 C5:1 E5:6", 0.17, "horn", 0.4, 1.0)
		notes("E4:1 E4:1 E4:1 E4:3 E4:1 G4:1 C5:6", 0.17, "horn", 0.3, 1.0)
		for t in [0.0, 0.17, 0.34, 0.51, 1.36]: drum(t, 0.3, 75, -1.0))
	fx("defeat", 3.8, 0.6, func(_p):
		notes("D4:2 C4:2 Bb3:2 A3:6", 0.27, "horn", 0.4, 0.7)
		notes("F3:2 E3:2 D3:2 C#3:6", 0.27, "strings", 0.35, 0.7)
		drum(0.0, 0.3, 55, -1.0)
		drum(1.62, 0.4, 50, -1.0))
	fx("discover", 2.2, 0.5, func(_p): notes("D5:1 A5:1 G5:1 E5:1 F#5:1 D5:5", 0.17, "flute", 0.5, 1.2))
	fx("treasure", 1.4, 0.5, func(_p):
		for k in 7: bell(k * 0.07, [1047, 1319, 1568, 2093, 2637, 3136, 4186][k] * 0.75, 0.22, 6.0))
	fx("click", 0.09, 0.35, func(_p):
		noise(0, 0.03, 0.6, 3500, 1500, 500, 0.001, 110.0, -1.0)
		tone(0, 0.03, 740, 0.3, "sine", -1.0, 0.001, 0.02, 0.0, 520, 50.0))
	fx("open", 0.3, 0.3, func(_p): noise(0, 0.22, 1.0, 1400, 4200, 700, 0.07, 9.0, -1.0))
	fx("select", 0.2, 0.35, func(p): pluck(0, 523 * p, 0.6, -1.0, 0.25, 0.6), 2)
	fx("order", 0.3, 0.35, func(p):
		pluck(0, 392 * p, 0.5, -1.0, 0.25, 0.6)
		pluck(0.07, 587 * p, 0.5, -1.0, 0.25, 0.6), 2)
	fx("error", 0.3, 0.35, func(_p):
		tone(0, 0.08, 196, 0.5, "horn", -1.0, 0.005, 0.03)
		tone(0.11, 0.12, 165, 0.5, "horn", -1.0, 0.005, 0.05))
	fx("place", 0.4, 0.6, func(_p):
		noise(0, 0.15, 1.0, 1100, 300, 50, 0.001, 22.0, -1.0)
		noise(0.14, 0.1, 0.6, 2200, 900, 200, 0.001, 40.0, -1.0))
	fx("potion", 0.6, 0.45, func(_p):
		for k in 4: tone(k * 0.11, 0.06, 300 + k * 70, 0.5, "sine", -1.0, 0.008, 0.04, 0.0, 620 + k * 90))
	fx("forge", 1.0, 0.6, func(_p):
		for k in 2:
			noise(k * 0.3, 0.04, 0.5, 5000, 2500, 900, 0.001, 70.0, -1.0)
			for h in [[1240, 0.4], [1870, 0.3], [2960, 0.2]]: tone(k * 0.3, 0.5, h[0], h[1], "sine", -1.0, 0.001, 0.1, 0.0, 0.0, 9.0))
	fx("down", 0.9, 0.55, func(_p):
		tone(0, 0.4, 330, 0.5, "horn", -1.0, 0.02, 0.3, 0.02, 165, 2.5)
		noise(0.25, 0.15, 0.8, 700, 200, 40, 0.001, 20.0, -1.0))
	fx("cast", 0.45, 0.4, func(_p):
		noise(0, 0.3, 1.0, 1500, 5000, 900, 0.1, 9.0, -1.0)
		tone(0.3, 0.05, 500, 0.4, "sine", -1.0, 0.004, 0.05, 0.0, 900))
	fx("splash", 0.6, 0.55, func(_p):
		noise(0, 0.45, 1.0, 3800, 900, 350, 0.01, 8.0, -1.0)
		for k in 4: tone(0.05 + k * 0.07, 0.04, 420 + k * 160, 0.3, "sine", -1.0, 0.005, 0.04, 0.0, 900 + k * 150))
	fx("talk", 0.4, 0.35, func(p):
		for k in 3: tone(k * 0.09, 0.05, [330, 392, 349][k] * p, 0.5, "choir", -1.0, 0.012, 0.04, 0.02), 3)
	fx("coin", 0.6, 0.45, func(_p):
		bell(0, 1976, 0.4, 7.0)
		bell(0.08, 2637, 0.4, 6.0))
	# fanfarra curta de melhoria
	fx("upgrade", 2.4, 0.6, func(_p):
		notes("C5:1 C5:1 G5:2 E5:1 G5:1 C6:5", 0.12, "horn", 0.42, 1.4)
		notes("E4:1 E4:1 C5:2 G4:1 C5:1 E5:5", 0.12, "flute", 0.3, 1.4)
		for t in [0.0, 0.24, 0.72]: drum(t, 0.3, 80, -1.0)
		bell(0.72, 1568, 0.25, 4.0))
	fx("skill", 0.7, 0.6, func(_p):
		noise(0, 0.5, 1.0, 900, 5500, 400, 0.18, 4.0, -1.0)
		tone(0.12, 0.3, 220, 0.4, "horn", -1.0, 0.03, 0.2, 0.0, 440, 4.0))

# ---------- folk sombrio (0.7.1): sanfona de roda, rabeca, voz sem palavras, coro grave, kantele e adufe ----------
# Composições originais deste projeto, no clima de RPG medieval de fantasia sombria.

func _folk_tables() -> void:
	if not waves.has("gurdy"):
		_table("gurdy", [1.0, 0.85, 0.95, 0.7, 0.55, 0.6, 0.4, 0.35, 0.3, 0.2, 0.18, 0.12])
		_table("voice", [1.0, 0.9, 1.0, 0.55, 0.3, 0.22, 0.32, 0.18, 0.08])

## Bordão da sanfona de roda (tônica e quinta) com o "cão" batendo em cada tempo.
func gurdy_drone(start_beat: float, beats: float, root: String, fifth: String, vol: float, chien := true) -> void:
	tone(start_beat * beat, beats * beat, hz(root), vol, "gurdy", -0.2, 0.25, 0.4, 0.002)
	tone(start_beat * beat, beats * beat, hz(fifth), vol * 0.7, "gurdy", 0.2, 0.3, 0.4, 0.002)
	if chien:
		for k in int(beats):
			tone((start_beat + k) * beat, 0.11, hz(root) * 2.0, vol * 0.9, "buzz", 0.0, 0.004, 0.05, 0.0, 0.0, 14.0)

func fiddle(vol: float, pan := 0.25, mult := 1.0) -> Callable:
	return func(t, d, f):
		tone(t, d * 0.94, f * mult * 0.99, vol, "strings", pan, 0.07, 0.22, 0.009, f * mult, 0.0, 0.03)

func gurdy(vol: float, pan := -0.1, mult := 1.0) -> Callable:
	return func(t, d, f): tone(t, d * 0.9, f * mult, vol, "gurdy", pan, 0.02, 0.08, 0.003)

func voice(vol: float, pan := 0.05, mult := 1.0) -> Callable:
	return func(t, d, f): tone(t, d * 0.98, f * mult, vol, "voice", pan, 0.22, 0.45, 0.008, 0.0, 0.0, 0.05)

func kantele(vol: float, pan := -0.3, mult := 1.0) -> Callable:
	return func(t, d, f): pluck(t, f * mult, vol, pan, 2.6, 0.85)

## Coro grave cantarolando as notas dadas (ex. ["D3", "A3", "F3"]).
func hum(start_beat: float, beats: float, notes_list: Array, vol: float) -> void:
	for i in notes_list.size():
		var f := hz(notes_list[i])
		tone(start_beat * beat, beats * beat * 0.97, f * 0.997, vol, "choir", -0.4 + 0.4 * i, 0.5, 0.6, 0.004)
		tone(start_beat * beat, beats * beat * 0.97, f * 1.004, vol, "choir", 0.4 - 0.4 * i, 0.6, 0.6, 0.004)

## Adufe (tambor de moldura): grave no tempo forte, tapa seco nos outros.
func frame_drum(at: float, vol: float, low := true) -> void:
	if low:
		tone(at, 0.4, 92.0, vol, "sine", 0.0, 0.002, 0.2, 0.0, 48.0, 6.0)
	noise(at, 0.09, vol * (0.35 if low else 0.6), 2600, 700, 120, 0.001, 32.0, 0.15)

func _day_3() -> void:
	_folk_tables()
	beat = 60.0 / 76.0
	_start(128 * beat)
	var a := "D4:1.5 E4:.5 F4:1 A4:1 | G4:1.5 F4:.5 E4:2 | F4:1 E4:.5 D4:.5 C4:1 D4:1 | A3:4 | D4:1.5 E4:.5 F4:1 G4:1 | A4:1 C5:1 Bb4:1 A4:1 | G4:1 F4:.5 E4:.5 F4:1 E4:1 | D4:4"
	var b := "A4:2 D5:2 | C5:1 Bb4:1 A4:2 | G4:1.5 A4:.5 Bb4:1 G4:1 | A4:4 | F4:1 G4:1 A4:2 | Bb4:1 A4:1 G4:1 F4:1 | E4:1.5 F4:.5 G4:1 E4:1 | D4:4"
	var long := "D5:4 | C5:4 | Bb4:4 | A4:4 | F4:4 | G4:4 | E4:4 | D4:4"
	var harm := [["D3", "A3", "F3"], ["C3", "G3", "E3"], ["Bb2", "F3", "D3"], ["A2", "E3", "C#3"]]
	for s in 4:
		gurdy_drone(s * 32, 32, "D3", "A3", 0.05 if s == 0 else 0.07, s > 0)
		for k in 8:
			var bb := s * 32 + k * 4
			for e in 4:
				pluck((bb + e) * beat + rng.randf_range(0, 0.01), hz(["D4", "A4", "F4", "A4"][e]) * (0.5 if e == 0 else 1.0), 0.14, -0.35, 2.4, 0.8)
			if s >= 1:
				hum(bb, 4, harm[k % 4], 0.012 if s == 1 else 0.02)
			if s >= 2:
				frame_drum(bb * beat, 0.3)
				frame_drum((bb + 1.5) * beat, 0.14, false)
				frame_drum((bb + 2) * beat, 0.22)
				frame_drum((bb + 3) * beat, 0.12, false)
	line(32, a, fiddle(0.13))
	line(64, b, voice(0.12))
	line(96, a, fiddle(0.1, 0.3, 2.0))
	line(96, long, voice(0.1, -0.1))
	echo(0.5, 0.36, 0.48)
	write("music_day_3", true)

func _day_4() -> void:
	_folk_tables()
	beat = 60.0 / 66.0
	_start(96 * beat)
	var a := "E4:2 A4:1 B4:1 | C5:2 B4:1 A4:1 | G4:1.5 A4:.5 B4:1 G4:1 | E4:4 | A4:1 B4:1 C5:1 D5:1 | E5:2 D5:1 C5:1 | B4:1 A4:.5 G4:.5 A4:1 B4:1 | A4:4"
	var harm := [["A2", "E3", "C4"], ["G2", "D3", "B3"], ["F2", "C3", "A3"], ["E2", "B2", "G#3"]]
	for s in 3:
		gurdy_drone(s * 32, 32, "A2", "E3", 0.045, false)
		for k in 8:
			var bb := s * 32 + k * 4
			hum(bb, 4, harm[k % 4], 0.016)
			for e in [0.0, 1.5, 2.0, 3.0]:
				pluck((bb + e) * beat, hz(harm[k % 4][2]) * (2.0 if e > 0.0 else 1.0), 0.12, 0.3, 3.0, 0.9)
			if s == 2:
				frame_drum(bb * beat, 0.2)
				frame_drum((bb + 2) * beat, 0.12, false)
	line(0, a, kantele(0.2))
	line(32, a, fiddle(0.12))
	line(64, a, voice(0.11, 0.0, 1.0))
	line(64, a, fiddle(0.07, 0.35, 0.5))
	echo(0.55, 0.42, 0.5)
	write("music_day_4", true)

func _night_2() -> void:
	_folk_tables()
	beat = 60.0 / 112.0
	_start(128 * beat)
	var riff_a := "D4:.5 D4:.5 F4:.5 D4:.5 G4:.5 F4:.5 E4:.5 C4:.5"
	var riff_b := "D4:.5 D4:.5 F4:.5 D4:.5 A4:.5 G4:.5 F4:.5 E4:.5"
	var tune := "A4:2 Bb4:1 A4:1 | G4:2 F4:2 | E4:1 F4:1 G4:1 E4:1 | D4:4 | A4:1 C5:1 D5:2 | C5:1 Bb4:1 A4:2 | G4:1 A4:1 Bb4:1 G4:1 | A4:4"
	var harm := [["D3", "A3", "F3"], ["Bb2", "F3", "D3"], ["C3", "G3", "E3"], ["A2", "E3", "C#3"]]
	for s in 4:
		gurdy_drone(s * 32, 32, "D3", "A3", 0.05)
		for k in 8:
			var bb := s * 32 + k * 4
			line(bb, riff_a if k % 2 == 0 else riff_b, gurdy(0.07 if s > 0 else 0.05))
			hum(bb, 4, harm[(k / 2) % 4], 0.018 if s != 2 else 0.028)
			frame_drum(bb * beat, 0.34)
			frame_drum((bb + 1.5) * beat, 0.16, false)
			frame_drum((bb + 2) * beat, 0.28)
			frame_drum((bb + 3) * beat, 0.14, false)
			if s >= 2:
				frame_drum((bb + 3.5) * beat, 0.18, false)
	line(32, tune, fiddle(0.13))
	line(64, tune, voice(0.12))
	line(96, tune, fiddle(0.12, 0.3))
	line(96, tune, voice(0.08, -0.1, 0.5))
	echo(0.35, 0.27, 0.38)
	write("music_night_2", true)

func _boss_2() -> void:
	_folk_tables()
	beat = 60.0 / 132.0
	_start(128 * beat)
	var riff := "E3:.5 E3:.5 F3:.5 E3:.5 G3:.5 F3:.5 E3:.5 D3:.5"
	var wail := "E5:2 F5:1 E5:1 | D5:2 C5:2 | B4:1 C5:1 D5:1 B4:1 | E5:4 | G5:2 F5:1 E5:1 | F5:2 E5:1 D5:1 | C5:1 B4:1 C5:1 D5:1 | E5:4"
	var harm := [["E3", "B3", "G3"], ["F3", "C4", "A3"], ["G3", "D4", "B3"], ["F3", "C4", "A3"]]
	for s in 4:
		gurdy_drone(s * 32, 32, "E2", "B2", 0.06)
		for k in 8:
			var bb := s * 32 + k * 4
			line(bb, riff, gurdy(0.09, -0.15))
			line(bb, riff, gurdy(0.05, 0.25, 2.0))
			hum(bb, 4, harm[k % 4], 0.03 if s >= 2 else 0.018)
			for q in 4:
				frame_drum((bb + q) * beat, 0.36 if q % 2 == 0 else 0.2, q % 2 == 0)
			frame_drum((bb + 3.5) * beat, 0.2, false)
			drum(bb * beat, 0.3, 52)
	line(32, wail, voice(0.13))
	line(64, wail, fiddle(0.12, 0.3))
	line(96, wail, voice(0.12))
	line(96, wail, fiddle(0.09, -0.3, 0.5))
	echo(0.3, 0.22, 0.35)
	write("music_boss_2", true)

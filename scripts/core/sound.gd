extends Node
## Tiny synthesizer: makes the sound effects and background music from code,
## so the game needs no audio files yet. Swap in real music later.

const RATE := 22050
const DAY := [72, 0, 76, 79, 76, 0, 72, 0, 74, 0, 77, 81, 79, 0, 0, 0, 72, 0, 76, 79, 84, 0, 79, 0, 77, 76, 74, 0, 72, 0, 0, 0]
const DAY_BASS := [48, 48, 53, 55, 48, 45, 53, 55]
const NIGHT := [69, 0, 0, 72, 0, 0, 76, 0, 74, 0, 0, 72, 0, 0, 0, 0, 65, 0, 0, 69, 0, 0, 72, 0, 71, 0, 0, 67, 0, 0, 0, 0]
const NIGHT_BASS := [45, 45, 45, 45, 41, 41, 43, 43]

var players := []
var idx := 0
var cache := {}
var step := 0
var acc := 0.0
var mode := "menu"   # menu | city | mini


func _ready() -> void:
	for i in 10:
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	G.changed.connect(_stop_muted)


func _stop_muted() -> void:
	var music = G.audio_enabled("music")
	var effects = G.audio_enabled("effects")
	if music and effects:
		return
	for player in players:
		if player.playing and not (music if player.get_meta("music", false) else effects):
			player.stop()


func midi(n: int) -> float:
	return 440.0 * pow(2.0, (n - 69) / 12.0)


func _make(freq: float, dur: float, kind: String, vol: float) -> AudioStreamWAV:
	var n = int(RATE * dur)
	var data = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t = float(i) / RATE
		var env = min(1.0, t / 0.008) * exp(-4.5 * t / dur)
		var ph = fmod(freq * t, 1.0)
		var v = 0.0
		match kind:
			"tri":
				v = 4.0 * abs(ph - 0.5) - 1.0
			"sq":
				v = 0.5 if ph < 0.5 else -0.5
			_:
				v = sin(TAU * ph)
		data.encode_s16(i * 2, int(clamp(v * env * vol, -1.0, 1.0) * 32000.0))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func tone(freq: float, dur := 0.2, kind := "sine", vol := 0.3) -> void:
	if G.audio_enabled("effects"):
		_play(freq, dur, kind, vol, false)


func _play(freq: float, dur: float, kind: String, vol: float, music: bool) -> void:
	var key = "%d_%d_%s_%d" % [int(freq), int(dur * 100), kind, int(vol * 100)]
	if not cache.has(key):
		cache[key] = _make(freq, dur, kind, vol)
	var p = players[idx]
	idx = (idx + 1) % players.size()
	p.set_meta("music", music)
	p.stream = cache[key]
	p.play()


func _later(delay: float, freq: float, dur: float, kind: String, vol: float) -> void:
	get_tree().create_timer(delay).timeout.connect(func(): tone(freq, dur, kind, vol))


func sfx(n: String) -> void:
	if not G.audio_enabled("effects"):
		return
	match n:
		"tap":
			tone(620, 0.07, "tri", 0.25)
		"good":
			tone(660, 0.1, "tri", 0.3)
			_later(0.09, 880, 0.16, "tri", 0.3)
		"bad":
			tone(180, 0.22, "sq", 0.22)
		"coin":
			tone(988, 0.08, "sine", 0.3)
			_later(0.08, 1319, 0.25, "sine", 0.3)
		"win":
			tone(523, 0.14, "tri", 0.3)
			_later(0.12, 659, 0.14, "tri", 0.3)
			_later(0.24, 784, 0.14, "tri", 0.3)
			_later(0.36, 1047, 0.4, "tri", 0.3)
		"pop":
			tone(440, 0.06, "sine", 0.25)


func _process(dt: float) -> void:
	if not G.audio_enabled("music"):
		return
	var night = mode != "mini" and G.daylight() < 0.3
	var sd = 0.36 if night else (0.17 if mode == "mini" else 0.23)
	acc += dt
	if acc > 1.0:
		acc = 0.0
	while acc >= sd:
		acc -= sd
		var mel = NIGHT if night else DAY
		var bass = NIGHT_BASS if night else DAY_BASS
		var s = step % mel.size()
		if mel[s] > 0:
			_play(midi(mel[s]), 0.5 if night else 0.3, "sine" if night else "tri", 0.1, true)
		if s % 4 == 0:
			_play(midi(bass[(s / 4) % bass.size()]), 0.6, "sine", 0.12, true)
		step += 1

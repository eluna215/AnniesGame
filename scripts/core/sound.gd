extends Node
## Synthesizes short notes and effects and plays the songs in music.gd.

const Music = preload("res://scripts/core/music.gd")
const RATE := 22050
const JINGLES := {
	"game_start": [72, 76, 79],
	"party_start": [74, 78, 81, 86],
	"time_low": [74, 71],
	"game_complete": [76, 79, 81, 84],
	"game_try": [72, 69, 67],
	"party_complete": [79, 74, 76, 72],
	"bowling_strike": [67, 72, 76, 84, 88],
	"bowling_spare": [67, 71, 79],
	"table_clear": [79, 77, 74, 82],
	"race_boost": [64, 71, 76],
	"race_finish": [72, 72, 79, 76, 84],
	"picture_complete": [77, 81, 84, 89],
	"bridge_complete": [60, 67, 72, 76, 79],
}

var players := []
var idx := 0
var cache := {}
var step := 0
var acc := 0.0
var song_id := "title"
var song: Dictionary = Music.SONGS["title"]
var _stopping := false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var webkit = OS.has_feature("web_ios") or (OS.has_feature("web")
		and JavaScriptBridge.get_interface("navigator").vendor == "Apple Computer, Inc.")
	for i in 10:
		var p = AudioStreamPlayer.new()
		if webkit:
			p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(p)
		players.append(p)
	G.changed.connect(_stop_muted)


func _on() -> bool:
	return not _stopping and not players.is_empty() and G.save.get("sound", true)


func stop_for_exit() -> void:
	_stopping = true
	set_process(false)
	if players.is_empty():
		return
	# Let the short WAVs finish before detaching them. Stopping a live playback
	# during shutdown can leave a reference in Godot's audio mixer.
	var deadline = Time.get_ticks_msec() + 750
	while players.any(func(player): return player.playing) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	for player in players:
		player.stop()
		player.stream = null
	cache.clear()
	await get_tree().process_frame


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
			"bell":
				v = 0.78 * sin(TAU * ph) + 0.22 * sin(TAU * ph * 3.0) * (1.0 - t / dur)
			"piano":
				v = 0.76 * sin(TAU * ph) + (0.17 * sin(TAU * ph * 2.0) + 0.07 * sin(TAU * ph * 3.0)) * exp(-9.0 * t)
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
	if _on() and G.audio_enabled("effects"):
		_play(freq, dur, kind, vol, false)


func _later(delay: float, freq: float, dur: float, kind: String, vol: float) -> void:
	get_tree().create_timer(delay).timeout.connect(func(): tone(freq, dur, kind, vol))


func sfx(n: String) -> void:
	if not _on() or not G.audio_enabled("effects"):
		return
	if JINGLES.has(n):
		if not cache.has(n):
			cache[n] = _make_jingle(JINGLES[n])
		_play_stream(cache[n], false)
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
		"door_downtown":
			tone(205, 0.10, "tri", 0.18)
			_later(0.16, 165, 0.12, "tri", 0.14)
		"door_uptown":
			tone(780, 0.11, "sine", 0.12)
			_later(0.20, 1045, 0.2, "sine", 0.12)
		"door_seaside":
			tone(590, 0.08, "tri", 0.13)
			_later(0.20, 460, 0.11, "sine", 0.15)
		"doors_complete":
			_later(0.38, 587, 0.16, "sine", 0.17)
			_later(0.53, 740, 0.16, "sine", 0.16)
			_later(0.68, 880, 0.32, "sine", 0.14)
		"shadow_show":
			tone(392, 0.18, "sine", 0.12)
			_later(0.17, 587, 0.27, "sine", 0.12)
		"duck_parade":
			tone(345, 0.11, "tri", 0.14)
			_later(0.19, 465, 0.08, "tri", 0.10)
			_later(0.30, 510, 0.09, "tri", 0.09)
		"shell_song":
			_later(0.19, 1046, 0.29, "sine", 0.14)


func _make_jingle(notes: Array) -> AudioStreamWAV:
	# Render the melody as one effect so muting stops the whole cue immediately.
	var data := PackedByteArray()
	for i in notes.size():
		var duration = 0.20 if i == notes.size() - 1 else 0.09
		data.append_array(_make(midi(notes[i]), duration, "sine", 0.24).data)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream


func update_music(scene: String, district: int, activity: String) -> void:
	var arcade = scene == "mini" and G.is_arcade(activity)
	var next = Music.song_for(scene, district, activity, G.daylight() < 0.3, arcade)
	if song_id == next:
		return
	song_id = next
	song = Music.SONGS[song_id]
	step = 0
	# Let the last note decay briefly before the next theme comes in.
	acc = song.pulse - 0.12


func _process(dt: float) -> void:
	if not _on() or not G.audio_enabled("music"):
		return
	var pulse: float = song.pulse
	acc += dt
	if acc < pulse:
		return
	acc = fmod(acc, pulse)
	# After a stalled frame, continue the melody one step at a time.
	var gain: float = song.get("gain", 0.10)
	var lead: int = song.lead[step]
	if lead > 0:
		_play(midi(lead), 0.48 if pulse >= 0.30 else 0.32, song.voice, gain, true)
	if step % 4 == 0:
		var bass: int = song.bass[step / 4]
		if bass > 0:
			_play(midi(bass), 0.60, "sine", gain, true)
	step = (step + 1) % song.lead.size()


func _stop_muted() -> void:
	var music = G.audio_enabled("music")
	var effects = G.audio_enabled("effects")
	if music and effects:
		return
	for player in players:
		if player.playing and not (music if player.get_meta("music", false) else effects):
			player.stop()


func _play(freq: float, dur: float, kind: String, vol: float, music: bool) -> void:
	var key = "%d_%d_%s_%d" % [int(freq), int(dur * 100), kind, int(vol * 100)]
	if not cache.has(key):
		cache[key] = _make(freq, dur, kind, vol)
	_play_stream(cache[key], music)


func _play_stream(stream: AudioStreamWAV, music: bool) -> void:
	var p = players[idx]
	idx = (idx + 1) % players.size()
	p.set_meta("music", music)
	p.stream = stream
	p.play()

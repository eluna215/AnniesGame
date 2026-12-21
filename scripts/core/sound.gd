extends Node
## Synthesizes short notes and effects and plays the songs in music.gd.

const Music = preload("res://scripts/core/music.gd")
const ScorePlayer = preload("res://scripts/core/score_player.gd")
const RATE := 22050
const PIANO_NOTE_SECONDS := 0.36
const PIANO_VOLUME := 0.42
# Rendered from the scores in scripts/tools/render_jingles.py. One stream
# carries the whole arrangement, including its rhythm and room reflections.
const JINGLES := [
	"game_start", "game_complete", "game_try", "party_start", "party_complete", "time_low",
	"bowling_strike", "bowling_spare", "table_clear", "race_boost", "race_finish",
	"picture_complete", "bridge_complete", "good", "streak", "bad", "coin", "win",
	"gift", "recipe_ready", "checkout", "bath_clean", "doors_complete", "shell_song",
	"shadow_show", "duck_parade",
]
const SHORT_CUES := ["good", "streak", "bad", "coin", "race_boost", "time_low"]
const STARTS := ["game_start", "party_start"]
# Answer E-G with a pentatonic phrase when a player scores in quick succession.
const STREAK := [2, 5, 9, 7, 5, 2, -3, 0]
var _streak_step := 0
var _last_hit := {}
var _featured: AudioStreamPlayer
var _featured_name := ""

var players := []
var idx := 0
var cache := {}
const EFFECTS := {
	"tap": .21, "pop": .18, "step": .11, "sand": .14, "bite": .23, "vend": .26,
	"page": .17, "fridge": .24, "cupboard": .25, "plate": .21, "pour": .23,
	"warble": .102, "splash": .25, "chop": .25, "sizzle": .23, "blend": .11,
}
var ambience := preload("res://scripts/core/ambience.gd").new()
var environment := ""
var band := ScorePlayer.new()
var song_id := "title"
var _stopping := false
var _use_stream_playback := false
var _piano_preview: AudioStreamPlayer
var _duck := 0.0
var _last_step := 0


func footstep(soft: bool) -> void:
	if not _on() or Time.get_ticks_msec() - _last_step < 260:
		return
	_last_step = Time.get_ticks_msec()
	sfx("sand" if soft else "step")


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_use_stream_playback = OS.has_feature("web_ios") or (OS.has_feature("web")
		and JavaScriptBridge.get_interface("navigator").vendor == "Apple Computer, Inc.")
	for i in 10:
		var p := _audio_player()
		add_child(p)
		players.append(p)
	band.setup(self, _audio_player)
	ambience.setup(self, _audio_player)
	G.changed.connect(_stop_muted)


func _audio_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	if _use_stream_playback:
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	return player


func _on() -> bool:
	return not _stopping and not players.is_empty() and G.save.get("sound", true)


func stop_for_exit() -> void:
	_stopping = true
	set_process(false)
	var all_players := players + band.voices + ambience.voices
	var active := all_players.filter(func(player): return player.playing)
	if is_instance_valid(_piano_preview) and _piano_preview.playing:
		active.append(_piano_preview)
	if not active.is_empty():
		# Fade together, including longer fanfares. Keep each clip attached
		# until the audio thread has processed the stop and released playback.
		var start := Time.get_ticks_msec()
		while Time.get_ticks_msec() - start < 65:
			var fade := -48.0 * (Time.get_ticks_msec() - start) / 65.0
			for player in active:
				if is_instance_valid(player): player.volume_db = minf(player.volume_db, fade)
			await get_tree().process_frame
		for player in active:
			if is_instance_valid(player): player.stop()
		var deadline := Time.get_ticks_msec() + 120
		while Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
	for player in all_players:
		player.stream = null
	band.samples.clear()
	ambience.cache.clear()
	_featured = null
	_last_hit.clear()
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
			"string":
				# A sharp pick transient gives way to the ringing fundamental.
				v = .61*sin(TAU*ph) + (.25*sin(TAU*ph*2)+.12*sin(TAU*ph*3.01))*exp(-7*t)
			"kick","tom":
				var bend := 1.7 if kind=="kick" else .62
				v = sin(TAU*(t*freq+bend*(1-exp(-70*t))))
			"hat","snare","crash":
				var hiss := (sin(8421*t)+sin(15733*t)+sin(21212*t)+sin(26473*t))*sin(t*33736)*.29
				v = hiss if kind!="snare" else hiss*.76+sin(TAU*ph)*.37
			"piano":
				v = 0.76 * sin(TAU * ph) + (0.17 * sin(TAU * ph * 2.0) + 0.07 * sin(TAU * ph * 3.0)) * exp(-9.0 * t)
			_:
				v = sin(TAU * ph)
		data.encode_s16(i * 2, int(clamp(v * env * vol, -1.0, 1.0) * 32000.0))
	return _wav(data)


func tone(freq: float, dur := 0.2, kind := "sine", vol := 0.3) -> void:
	if _on() and G.audio_enabled("effects"):
		_play_stream(_tone_stream(freq, dur, kind, vol))


func instrument_note(freq: float, dur: float, kind: String, vol: float) -> void:
	if _on() and G.audio_enabled("instruments"):
		_play_stream(_tone_stream(freq, dur, kind, vol), true)


func piano_note(semitones: int) -> void:
	instrument_note(midi(60 + semitones), PIANO_NOTE_SECONDS, "piano", PIANO_VOLUME)


## The menu owns its player, so switching screens also ends the preview.
func piano_preview_player() -> AudioStreamPlayer:
	return _audio_player()


func play_piano_preview(player: AudioStreamPlayer, melody: Array, beat: float) -> void:
	if _stopping or not G.audio_enabled("instruments"):
		return
	if player.stream == null:
		var data := PackedByteArray()
		var elapsed := 0.0
		for entry in melody:
			var interval: float = beat * entry[1]
			var duration := minf(PIANO_NOTE_SECONDS, interval)
			var note := _tone_stream(midi(60 + int(entry[0])), duration, "piano", PIANO_VOLUME)
			data.append_array(note.data)
			elapsed += interval
			# Pad each note to the next beat, using the same timing as its falling cue.
			data.resize(maxi(data.size(), roundi(elapsed * RATE) * 2))
		player.stream = _wav(data)
	band.silence()
	ambience.silence()
	_piano_preview = player
	player.play()


func _later(delay: float, freq: float, dur: float, kind: String, vol: float) -> void:
	get_tree().create_timer(delay).timeout.connect(func(): tone(freq, dur, kind, vol))


func sfx(n: String) -> void:
	if not _on() or not G.audio_enabled("effects"):
		return
	if JINGLES.has(n):
		_play_jingle(n)
		return
	if EFFECTS.has(n):
		var pitch := 1.0 if n == "tap" else ambience.rng.randf_range(.94, 1.06)
		_play_stream(ambience.clip(n), false, linear_to_db(EFFECTS[n]), pitch)
		return
	match n:
		"door_downtown":
			tone(205, 0.10, "tri", 0.18)
			_later(0.16, 165, 0.12, "tri", 0.14)
		"door_uptown":
			tone(780, 0.11, "sine", 0.12)
			_later(0.20, 1045, 0.2, "sine", 0.12)
		"door_seaside":
			tone(590, 0.08, "tri", 0.13)
			_later(0.20, 460, 0.11, "sine", 0.15)


func _jingle_stream(key: String) -> AudioStreamWAV:
	# Lazy loading also lets Godot start the autoloads before importing WAVs
	# on a new checkout. Imported clips are under 16 KB each.
	if not cache.has(key):
		cache[key] = load("res://assets/jingles/%s.wav" % key)
	return cache[key]


func _play_jingle(key: String) -> void:
	var clip := _jingle_stream(key)
	var busy := is_instance_valid(_featured) and _featured.playing
	if key in SHORT_CUES:
		# Several teammates can score in one frame. Coalesce identical hits,
		# but keep a bad move or timer warning audible over a reward.
		var now := Time.get_ticks_msec()
		var elapsed: int = now - _last_hit.get(key, -1000)
		if elapsed < 95:
			return
		_last_hit[key] = now
		var accent_pitch := 1.0
		if key == "bad":
			_last_hit.erase("good")
		if key == "good":
			if elapsed < 530:
				clip = _jingle_stream("streak")
				accent_pitch = pow(2.0, STREAK[_streak_step] / 12.0)
				_streak_step = (_streak_step + 1) % STREAK.size()
			else:
				_streak_step = 0
		_play_stream(clip, false, -5.0 if busy else 0.0, accent_pitch)
		return
	if busy:
		# A special finish (or a daily goal earned on that move) can land
		# immediately before the results screen. Let that phrase resolve.
		if key == _featured_name or (key not in STARTS and _featured_name not in STARTS):
			return
		_featured.stop()
	if key in STARTS:
		_last_hit.clear()
	var pitch := 1.0
	if song_id == "studio" and key in ["game_start", "game_complete", "game_try"]:
		pitch = pow(2.0, 2.0 / 12.0)
	_duck = clip.get_length() / pitch
	_featured_name = key
	_featured = _play_stream(clip, false, 0.0, pitch)


func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream


# The star rooms keep their occasional musical sparkle.
func location(room: Control, key: String) -> void:
	if not key in ["star_lookout", "outing_portal", "outing_space", "room_attic"]: return
	var notes := [1046, 784, 1318, 1568]
	var timer := Timer.new()
	room.add_child(timer)
	timer.timeout.connect(func():
		if not room.is_visible_in_tree() or not G.audio_enabled("effects"):
			return
		var phrase := room.create_tween()
		for note in notes:
			phrase.tween_callback(tone.bind(float(note), 0.16, "sine", 0.047))
			phrase.tween_interval(0.105))
	timer.start(16.0)


func update_music(scene: String, district: int, activity: String, room := "", address := "home", outside := "") -> void:
	var arcade := G.is_arcade(activity) if scene == "mini" else (room.begins_with("intro_") and G.is_arcade(room.trim_prefix("intro_")))
	song_id = Music.song_for(scene, district, activity, G.is_night(), arcade, room, address)
	environment = ambience.for_area(outside if outside != "" else song_id, G.is_night())


func _process(dt: float) -> void:
	_duck = maxf(0, _duck - dt)
	if not _on() or (is_instance_valid(_piano_preview) and _piano_preview.playing):
		return
	if G.audio_enabled("effects"):
		ambience.tick(minf(dt, .18), environment, _duck)
	if G.audio_enabled("music"):
		band.tick(minf(dt, .18), song_id, _duck)


func _stop_muted() -> void:
	var music = G.audio_enabled("music")
	var effects = G.audio_enabled("effects")
	var instruments := G.audio_enabled("instruments")
	if not music:
		band.silence()
	if not effects:
		ambience.silence()
		_duck = 0.0
		_last_hit.clear()
	if music and effects and instruments:
		return
	if not instruments and is_instance_valid(_piano_preview) and _piano_preview.playing:
		_piano_preview.stop()
		_piano_preview.finished.emit()
	for player in players:
		var enabled: bool = instruments if player.get_meta("instrument", false) else effects
		if player.playing and not enabled:
			player.stop()


func _tone_stream(freq: float, dur: float, kind: String, vol: float) -> AudioStreamWAV:
	var key = "%d_%d_%s_%d" % [int(freq), int(dur * 100), kind, int(vol * 100)]
	if not cache.has(key):
		cache[key] = _make(freq, dur, kind, vol)
	return cache[key]


func _play_stream(stream: AudioStreamWAV, instrument := false, gain_db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	# Keep a long phrase intact when rapid actions wrap the pool.
	if players[idx] == _featured and _featured.playing:
		idx = (idx + 1) % players.size()
	var p: AudioStreamPlayer = players[idx]
	if p == _featured:
		_featured = null
	idx = (idx + 1) % players.size()
	p.set_meta("instrument", instrument)
	p.pitch_scale = pitch
	p.volume_db = gain_db
	p.stream = stream
	p.play()
	return p

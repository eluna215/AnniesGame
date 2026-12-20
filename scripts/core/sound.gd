extends Node
## Synthesizes short notes and effects and plays the songs in music.gd.

const Music = preload("res://scripts/core/music.gd")
const RATE := 22050
const PIANO_NOTE_SECONDS := 0.36
const PIANO_VOLUME := 0.42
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
var _use_stream_playback := false
var _piano_preview: AudioStreamPlayer
var _district := 1
var _phrase := 0
var _duck := 0.0
var _fade := 1.0
var _last_step := 0


func footstep(soft: bool) -> void:
	if not _on() or Time.get_ticks_msec() - _last_step < 260:
		return
	_last_step = Time.get_ticks_msec()
	tone(118 if soft else 168, 0.065, "sine", 0.055)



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
	if is_instance_valid(_piano_preview):
		_piano_preview.stop()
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
	return _wav(data)


func tone(freq: float, dur := 0.2, kind := "sine", vol := 0.3) -> void:
	if _on() and G.audio_enabled("effects"):
		_play(freq, dur, kind, vol, false)


func instrument_note(freq: float, dur: float, kind: String, vol: float) -> void:
	if _on() and G.audio_enabled("instruments"):
		_play_stream(_tone_stream(freq, dur, kind, vol), false, true)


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
	for voice in players:
		if voice.playing and voice.get_meta("music", false):
			voice.stop()
	_piano_preview = player
	player.play()


func _later(delay: float, freq: float, dur: float, kind: String, vol: float) -> void:
	get_tree().create_timer(delay).timeout.connect(func(): tone(freq, dur, kind, vol))


func sfx(n: String) -> void:
	if not _on() or not G.audio_enabled("effects"):
		return
	if JINGLES.has(n) or n == "coin":
		_duck = 0.85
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
	return _wav(data)


func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream


## Short, quiet environmental calls. Lifetime follows the room, including
## cancellation of delayed notes when the player leaves mid-phrase.
func location(room: Control, key: String, arriving: bool) -> void:
	var notes: Array
	var interval := 0.0
	match key:
		"town_music", "piano_practice", "piano_song", "reading": return
		"arcade": notes = [392, 784, 988, 1175]
		"vending": notes = [523, 1046]
		"books": notes = [330, 392]
		"pet_care", "pet_dress_up": notes = [659, 784, 659]
		"venue_school": notes = [659, 523, 659, 784]
		"venue_library", "room_study": notes = [392, 494]
		"venue_hospital", "venue_dentist": notes = [784, 784, 1046]
		"venue_bank", "venue_post", "venue_jobs": notes = [880, 1046, 1319]
		"venue_police", "venue_fire", "venue_track": notes = [294, 440, 349]
		"venue_cafe", "venue_icecream": notes = [523, 587, 659, 784]
		"town_grocery": notes = [784, 1046]
		"town_bakery", "kitchen": notes = [659, 880, 1319]
		"town_daycare", "home_toys": notes = [392, 523, 659, 523]
		"town_salon": notes = [988, 1175, 1480]
		"venue_park", "venue_farm", "venue_fern_trail", "town_garden", "town_greenhouse", "town_playground", "kite_meadow", "outing_camp", "room_yard":
			notes = [1318, 1760, 1568]
			interval = 13.0
		"outing_train", "outing_garage": notes = [196, 294, 392]
		"venue_beach", "pet_grooming", "outing_sea", "room_bathroom":
			notes = [294, 494, 740]
			interval = 11.0
		"star_lookout", "outing_portal", "outing_space", "room_attic":
			notes = [1046, 784, 1318, 1568]
			interval = 16.0
		_: notes = [523, 659 if key.hash() % 2 else 784]
	var call_sound := func():
		if not room.is_visible_in_tree() or not G.audio_enabled("effects"):
			return
		var phrase := room.create_tween()
		for note in notes:
			phrase.tween_callback(tone.bind(float(note), 0.16, "sine", 0.08))
			phrase.tween_interval(0.105)
	if arriving:
		call_sound.call()
	if interval > 0:
		var timer := Timer.new()
		room.add_child(timer)
		timer.timeout.connect(call_sound)
		timer.start(interval)


func update_music(scene: String, district: int, activity: String) -> void:
	_district = district
	var arcade = scene == "mini" and G.is_arcade(activity)
	var next = Music.song_for(scene, district, activity, G.daylight() < 0.3, arcade)
	if song_id == next:
		return
	_phrase = 0
	_fade = 0.0
	song_id = next
	song = Music.SONGS[song_id]
	step = 0
	# Let the last note decay briefly before the next theme comes in.
	acc = song.pulse - 0.12


func _process(dt: float) -> void:
	_duck = maxf(0, _duck - dt)
	_fade = minf(1, _fade + dt * 1.8)
	if not _on() or not G.audio_enabled("music") or (is_instance_valid(_piano_preview) and _piano_preview.playing):
		return
	var pulse: float = song.pulse
	acc += dt
	if acc < pulse:
		return
	acc = fmod(acc, pulse)
	# After a stalled frame, continue the melody one step at a time.
	var gain: float = song.get("gain", 0.10)
	var lead: int = song.lead[step]
	var voice: String = song.voice
	if song_id == "town_night":
		voice = ["sine", "bell", "sine", "tri", "bell"][clampi(_district - 1, 0, 4)]
	# Vary the lead over a fixed harmonic pattern. Leave room for ambient replies.
	if song_id in ["downtown", "uptown", "seaside", "greenwood", "hilltop", "town_night"]:
		match _phrase:
			1:
				if step % 8 >= 5:
					lead = 0
				voice = "bell"
			2:
				lead = 0
			3:
				if lead > 0 and step % 4 == 0:
					lead -= 12
			4:
				voice = "sine"
				if step % 8 < 4:
					lead = 0
			5:
				if step % 8 >= 4:
					lead = 0
		if step == 27 and _phrase == 2 and song_id in ["greenwood", "seaside", "hilltop"]:
			tone(1318 if song_id == "greenwood" else 880, 0.18, "sine", 0.055)
			_later(0.16, 1046 if song_id == "greenwood" else 1175, 0.23, "sine", 0.045)
	if lead > 0:
		_play(midi(lead), 0.48 if pulse >= 0.30 else 0.32, voice, gain, true)
	if step % 4 == 0:
		var bass: int = song.bass[step / 4]
		if bass > 0:
			_play(midi(bass), 0.60, "sine", gain, true)
	step = (step + 1) % song.lead.size()
	if step == 0:
		_phrase = (_phrase + 1) % 6


func _stop_muted() -> void:
	var music = G.audio_enabled("music")
	var effects = G.audio_enabled("effects")
	var instruments := G.audio_enabled("instruments")
	if music and effects and instruments:
		return
	if not instruments and is_instance_valid(_piano_preview) and _piano_preview.playing:
		_piano_preview.stop()
		_piano_preview.finished.emit()
	for player in players:
		var enabled: bool = instruments if player.get_meta("instrument", false) else effects
		if player.playing and not (music if player.get_meta("music", false) else enabled):
			player.stop()


func _tone_stream(freq: float, dur: float, kind: String, vol: float) -> AudioStreamWAV:
	var key = "%d_%d_%s_%d" % [int(freq), int(dur * 100), kind, int(vol * 100)]
	if not cache.has(key):
		cache[key] = _make(freq, dur, kind, vol)
	return cache[key]


func _play(freq: float, dur: float, kind: String, vol: float, music: bool) -> void:
	_play_stream(_tone_stream(freq, dur, kind, vol), music)


func _play_stream(stream: AudioStreamWAV, music: bool, instrument := false) -> void:
	var p = players[idx]
	idx = (idx + 1) % players.size()
	p.set_meta("instrument", instrument)
	p.volume_db = (-9.0 * (1.0 - _fade) - 8.0 * minf(_duck * 3, 1)) if music else 0.0
	p.set_meta("music", music)
	p.stream = stream
	p.play()

extends RefCounted
## Two independent scores share a bounded pool of short sampled notes. No
## timers survive a room change and background voices never steal a sound effect.
const Music = preload("res://scripts/core/music.gd")
const VOICES := 22
const ROOTS := {
	"bass":48, "wood":74, "pluck":69, "keys":64, "chime":81, "guitar":65,
	"horn":70, "air":76, "flute":76, "strings":64,
	"brush":60, "snap":60, "shaker":60, "drum":60,
}
const ALTERNATES := {
	"chime":69, "air":64, "flute":64, "guitar":77, "keys":76,
	"pluck":81, "horn":82, "wood":86,
}
# Two bars of accents. Upper case is the strong beat, lower case the ghost note.
# D = kick, S = snap, B = brush, H = shaker.
const GROOVES := {
	"swing":   "D.b.S..bD.b.S.bs",
	"bossa":   "D.hS.bDh..hSD.h.",
	"skip":    "D..bS.b.D.b.S..b",
	"train":   "D.bhS.bhD.bhS.bs",
	"drive":   "D.B.S.bdD.BdS.bh",
	"porch":   "D..h..b...h.S..b",
	"tide":    "..h...b.D..h..b.",
	"sky":     "............b...",
	"lullaby": "................",
}
const DRUMS := {"d":"drum", "s":"snap", "b":"brush", "h":"shaker"}
const SWING := {"swing":.23, "skip":.14, "porch":.08, "train":.06, "bossa":.04}

class Part:
	var id := ""
	var score := {}
	var step := 0
	var pass_number := 0
	var wait := 0.0
	var fade := 0.0
	var volume := 0.0
	var harmony := []

var voices: Array[AudioStreamPlayer] = []
var samples := {}
var parts := [Part.new(), Part.new()]
var active := 0
var requested := ""
var settle := 0.0
var duck_gain := 1.0
var _cursor := 0
var _resume := {}


func setup(owner: Node, make_player: Callable) -> void:
	for i in VOICES:
		var player: AudioStreamPlayer = make_player.call()
		owner.add_child(player)
		voices.append(player)


func sample(key: String) -> AudioStreamWAV:
	if not samples.has(key):
		samples[key] = load("res://assets/music/%s.wav" % key)
	return samples[key]


func silence() -> void:
	for p in voices:
		if p.playing: p.stop()
	for part in parts:
		part.fade = 0.0
		part.volume = 0.0
	duck_gain = 1.0


func _select(id: String) -> void:
	var previous: Part = parts[active]
	if previous.id == id: return
	var next: Part = parts[1-active]
	if next.id != id:
		# A third doorway during the same crossfade only replaces a silent part.
		if next.fade > 0: return
		if next.id != "" and not next.score.is_empty():
			_resume[next.id] = [next.step, next.pass_number]
		next = Part.new()
		next.id = id
		next.score = Music.score(id)
		if _resume.has(id):
			next.step = _resume[id][0]
			next.pass_number = _resume[id][1]
		if not next.score.is_empty():
			next.harmony = _harmony(next.score)
		# Enter on the next subdivision of the outgoing music.
		next.wait = clampf(previous.wait, 0, .23)
		parts[1-active] = next
	active = 1-active


func tick(dt: float, id: String, duck: float) -> void:
	if voices.is_empty(): return
	if requested != id:
		requested = id
		settle = 0.0 if id == Music.SILENT or parts[active].id == "" else .09
	settle -= dt
	if settle <= 0: _select(id)
	# Duck held notes too. Restore the music gently after the end of the cue.
	var target := lerpf(1, .32, clampf(duck*3.4, 0, 1))
	duck_gain = move_toward(duck_gain, target, dt * (10 if target < duck_gain else 2.4))
	var hurry: bool = id != parts[active].id and settle <= 0
	for i in 2:
		var part: Part = parts[i]
		if part.score.is_empty(): continue
		if i != active and part.fade == 0: continue
		var duration := .16 if hurry or id == Music.SILENT else 1.05
		part.fade = move_toward(part.fade, 1 if i == active else 0, dt/duration)
		var level := sin(part.fade*PI*.5) * duck_gain * float(part.score.get("gain",1))
		if level != part.volume:
			part.volume = level
			for p in voices:
				if not p.playing or p.get_meta("part") != i: continue
				if part.fade <= 0: p.stop()
				else: p.volume_linear = level * float(p.get_meta("velocity"))
		if part.fade <= 0: continue
		part.wait -= dt
		if part.wait > 0: continue
		# Carry small timing errors forward. After sleep, skip the backlog.
		var swing: float = SWING.get(part.score.style, 0.0)
		var pulse: float = part.score.pulse * (1.0 + (swing if part.step%2 == 0 else -swing))
		part.wait = pulse + maxf(part.wait, -.04)
		_play_step(i, part)
		part.step += 1
		if part.step == part.score.lead.size():
			part.step = 0
			part.pass_number = (part.pass_number + 1) % 4


func _hit(lane: int, instrument: String, key: int, velocity: float) -> void:
	if velocity <= 0: return
	# Never cut a sustained note in half to make space for an extra accent.
	for offset in voices.size():
		var index := (_cursor + offset) % voices.size()
		var p := voices[index]
		if p.playing: continue
		_cursor = (index + 1) % voices.size()
		p.set_meta("part", lane)
		p.set_meta("velocity", velocity)
		p.volume_linear = parts[lane].volume * velocity
		var root: int = ROOTS[instrument]
		var other: int = ALTERNATES.get(instrument, root)
		if absi(key-other) < absi(key-root):
			root = other
			instrument += "_alt"
		p.pitch_scale = pow(2, (key - root) / 12.0)
		p.stream = sample(instrument)
		p.play()
		return


# Voice the third and seventh close to middle C, with a moving bass below.
func _harmony(score: Dictionary) -> Array:
	var bars := []
	for i in range(0, score.bass.size(), 2):
		var bass: int = score.bass[i]
		var root := posmod(bass - int(score.tonic), 12)
		var deg := Music.SCALE.find(root)
		if deg < 0: deg = 0
		var chord := []
		for interval in [0, 2, 4, 6]:
			var key := Music.degree(score.tonic, deg+interval)
			chord.append(55 + posmod(key-55, 12))
		bars.append(chord)
	return bars


func _play_step(lane: int, part: Part) -> void:
	var s := part.score
	var beat := part.step % 8
	var bar := part.step / 8
	var chord: Array = part.harmony[bar]
	var style: String = s.style
	var quiet := style in ["sky", "lullaby"]
	var turn := part.pass_number
	var solo := lane == active
	# Keep the old pulse and chord ringing across the bridge, without two
	# melodies or competing drum patterns over the top of one another.
	if not solo and part.fade < .45: return
	if beat == 0 or beat == 4:
		var low: int = s.bass[part.step / 4]
		if beat == 0 or (not quiet and (style != "tide" or bar%2 == 0)):
			_hit(lane, "bass", low, .096 if beat == 0 else .061)
	if style in ["tide", "sky", "lullaby", "porch"]:
		if beat == 0:
			_hit(lane, "strings", chord[1], .064)
			_hit(lane, "strings", chord[2], .049)
		if beat in [1, 3, 6]:
			var pick := 0 if beat == 1 else (2 if beat == 3 else (1 if turn%2 else 3))
			_hit(lane, "guitar" if style in ["porch", "tide"] else "keys", chord[pick], .057)
	else:
		var accents := [1, 4, 6] if style == "bossa" else ([0, 3, 6] if style in ["swing", "drive"] else [0, 2, 5])
		if beat in accents:
			var comp := "guitar" if style in ["train", "bossa"] else "keys"
			_hit(lane, comp, chord[1], .064 if beat < 3 else .05)
			_hit(lane, comp, chord[3 if beat >= 3 else 2], .044)
		if style == "drive" and beat == 6:
			_hit(lane, "bass", s.bass[bar*2], .048)
	if not solo: return
	var hit: String = GROOVES[style][part.step%16]
	if hit != "." and (turn != 2 or beat % 2 == 0):
		var instrument: String = DRUMS[hit.to_lower()]
		var volume := .098 if instrument == "drum" else .052
		_hit(lane, instrument, 60, volume if hit == hit.to_upper() else volume*.56)
	# A statement, a conversation, a quieter interlude and a reprise.
	var lead: int = s.lead[part.step]
	var reply: bool = (turn == 1 and bar%2 == 1) or (turn == 3 and bar%4 == 2)
	if turn == 2:
		if beat == 2 or (beat == 5 and bar%2 == 1):
			_hit(lane, s.reply, chord[2 if beat == 2 else 1]+12, .079)
		return
	if lead > 0:
		var velocity := .111 if beat in [0,4] else (.096 if beat%2 == 0 else .082)
		if quiet: velocity *= .8
		_hit(lane, s.reply if reply else s.solo, lead, velocity)
		if turn == 3 and beat == 0:
			_hit(lane, "keys", chord[1]+12, .035)
	elif turn == 1 and beat == 7 and bar%2 == 0:
		_hit(lane, s.reply, chord[2]+12, .058)

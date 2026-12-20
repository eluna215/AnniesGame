extends RefCounted
## Two overlapping swells and a foreground detail, with room for a fading tail.
## The sound clock is independent of music, scenery refreshes and gameplay RNG.
const CALLS := ["warble", "whistle", "trill"]
const OUTDOORS := ["park", "greenwood", "garden", "farm", "fern_trail", "playground", "yard",
	"camp", "greenhouse", "kite_meadow", "hilltop", "star_lookout"]
var voices: Array[AudioStreamPlayer] = []
var cache := {}
var rng := RandomNumberGenerator.new()
var area := ""
var _bed := 0.0
var _detail := 0.0
var _last_call := -1
var _swell := false
var _gain := 1.0


func setup(parent: Node, create: Callable) -> void:
	for i in 4:
		var p: AudioStreamPlayer = create.call()
		parent.add_child(p)
		voices.append(p)


func clip(key: String) -> AudioStreamWAV:
	if not cache.has(key):
		cache[key] = load("res://assets/effects/%s.wav" % key)
	return cache[key]


static func for_area(theme: String, night: bool) -> String:
	match theme:
		"beach", "seaside", "seaside_night": return "shore"
		"kitchen", "bakery", "cafe": return "kitchen"
	if theme.trim_suffix("_night") in OUTDOORS: return "night" if night else "park"
	return ""


func _start(key: String, volume: float) -> float:
	var voice := voices[0]
	for p in voices:
		if not p.playing:
			voice = p
			break
		if p.volume_db < voice.volume_db: voice = p
	voice.stream = clip(key)
	voice.pitch_scale = rng.randf_range(.92, 1.08)
	voice.set_meta("area", area)
	voice.set_meta("gain", volume)
	voice.volume_linear = volume * _gain
	voice.play()
	return voice.stream.get_length() / voice.pitch_scale


func tick(dt: float, target: String, duck: float) -> void:
	if voices.is_empty(): return
	if area != target:
		area = target
		_bed = 0
		_detail = .42 if area == "park" else 1.2
	_gain = move_toward(_gain, .38 if duck > 0 else 1.0, dt * 3)
	for p in voices:
		if not p.playing: continue
		var gain: float = p.get_meta("gain")
		if p.get_meta("area") != area:
			p.volume_linear = maxf(0, p.volume_linear - gain * dt * 2.2)
			if p.volume_linear < .001: p.stop()
		else:
			p.volume_linear = move_toward(p.volume_linear, gain * _gain, dt * gain * 3)
	if area == "": return
	_bed -= dt
	_detail -= dt
	if _bed <= 0:
		match area:
			"shore":
				_swell = not _swell
				_bed = _start("shore" if _swell else "surf", .13)
			"kitchen": _bed = _start("simmer", .098)
			_: _bed = _start("leaves", .067)
		_bed *= rng.randf_range(.70, .82)
	if _detail <= 0:
		match area:
			"park":
				_last_call = (_last_call + rng.randi_range(1, CALLS.size() if _last_call < 0 else CALLS.size()-1)) % CALLS.size()
				_start(CALLS[_last_call], .069)
			"night": _start("crickets", .04)
			"kitchen": _start("sizzle" if rng.randf() < .6 else "plate", .081)
		_detail = rng.randf_range(4.3, 8.8)


func silence() -> void:
	area = ""
	for p in voices:
		if p.playing: p.stop()

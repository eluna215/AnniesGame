extends "res://scripts/minigames/games.gd".Game
## Notes are indexed by semitones above middle C (MIDI 60).

const Art = preload("res://scripts/draw/art.gd")
const NOTES := ["C4", "C#4", "D4", "D#4", "E4", "F4", "F#4", "G4", "G#4", "A4", "A#4", "B4", "C5"]
const LETTERS := ["A", "W", "S", "E", "D", "F", "T", "G", "Y", "H", "U", "J", "K"]
const KEY_CODES := [KEY_A, KEY_W, KEY_S, KEY_E, KEY_D, KEY_F, KEY_T, KEY_G, KEY_Y, KEY_H, KEY_U, KEY_J, KEY_K]
const WHITE_KEYS := [0, 2, 4, 5, 7, 9, 11, 12]
const BLACK_KEYS := [1, 3, 6, 8, 10]
const FLATS := {1: "Db4", 3: "Eb4", 6: "Gb4", 8: "Ab4", 10: "Bb4"}
const KEY_CENTERS := [0.5, 1.0, 1.5, 2.0, 2.5, 3.5, 4.0, 4.5, 5.0, 5.5, 6.0, 6.5, 7.5]
const COLORS := [
	Color("#ffa7ab"), Color("#ffce99"), Color("#ffe185"), Color("#d7e789"), Color("#9be7b6"),
	Color("#8ce2db"), Color("#9cd7ff"), Color("#adbfff"), Color("#c4afff"), Color("#e4b1f5"),
	Color("#fac0e4"), Color("#f5bad1"), Color("#ffa7ab"),
]
const KEY_TOP := 384.0
const HIT_LINE := 345.0
const TRACK_TOP := 118.0
const FALL_SPEED := 102.0
const INK := Color("#20203b")
const GOLD := Color("#fff1b2")

var melody: Array
var beat: float
var hit_window: float
var note_times: Array[float] = []
var next_note := 0
var wait_for_key := false
var song_time := 0.0
var played_key := -1
var flash_until := 0.0
var feedback := ""
var shortcuts := not DisplayServer.is_touchscreen_available()


func _init(id: String) -> void:
	wait_for_key = id.ends_with(G.PIANO_EASY_SUFFIX)
	var song_id := id.trim_suffix(G.PIANO_EASY_SUFFIX)
	var song: Dictionary = G.PIANO[song_id]
	title = song.title + " · Easy" if wait_for_key else song.title
	how = "Play each matching piano key when its note reaches the gold line. Tap a key or use a keyboard."
	if song_id == "piano_sharps":
		how += "\nF# and Gb are two names for the same black key."
	else:
		how += "\nC4 is middle C, just to the left of two black keys."
	melody = song.melody
	beat = song.beat
	hit_window = song.hit_window
	no_timer = true
	job = false
	fun = 10
	pay = 2.0


func init() -> void:
	var hit_time := 2.5
	for entry in melody:
		note_times.append(hit_time)
		hit_time += beat * entry[1]


func update(dt: float) -> void:
	if wait_for_key:
		song_time += dt
		if next_note < note_times.size():
			song_time = minf(song_time, note_times[next_note])
	else:
		song_time = t
		while next_note < note_times.size() and t > note_times[next_note] + hit_window:
			next_note += 1
			feedback = "Follow the next note"
	over = song_time > note_times.back() + 0.95


func _waiting_on_note() -> bool:
	return wait_for_key and next_note < note_times.size() and song_time >= note_times[next_note]


func _key_width() -> float:
	return minf(100.0, (vw - 36.0) / WHITE_KEYS.size())


func _key_rect(note: int) -> Rect2:
	var width := _key_width()
	var center: float = cx() + (KEY_CENTERS[note] - WHITE_KEYS.size() * 0.5) * width
	var black := BLACK_KEYS.has(note)
	var key_width := width * 0.58 if black else width - 2.0
	return Rect2(center - key_width * 0.5, KEY_TOP, key_width, 78.0 if black else 136.0)


func down(x: float, y: float) -> void:
	shortcuts = false
	# The raised black keys sit on top of the white keys.
	var point := Vector2(x, y)
	for note in BLACK_KEYS + WHITE_KEYS:
		if _key_rect(note).has_point(point):
			_play(note)
			return


func key_down(key: Key) -> void:
	var note := KEY_CODES.find(key)
	shortcuts = true
	if note >= 0:
		_play(note)


func _play(note: int) -> void:
	Snd.piano_note(note)
	played_key = note
	flash_until = t + 0.18
	if next_note >= note_times.size():
		return
	var can_match := _waiting_on_note() if wait_for_key else absf(t - note_times[next_note]) <= hit_window
	if not can_match:
		return
	var target: int = melody[next_note][0]
	if note == target:
		score += 1
		motion.play(&"note", Vector2(_key_rect(note).get_center().x, KEY_TOP-4), COLORS[note], 0.38)
		next_note += 1
		feedback = "Nice! %s" % NOTES[note]
	else:
		feedback = "Try %s" % NOTES[target]


func draw(ci: CanvasItem) -> void:
	bg(ci, Color("#e2ddf6"))
	var width := _key_width() * WHITE_KEYS.size()
	var left := cx() - width * 0.5
	if left >= 74 and not G.me().is_empty():
		var playing := played_key >= 0 and t < flash_until
		var reach := 0.9 if playing else 0.34
		Art.draw_char(ci, G.me(), Art.xf(left - 42, 462, 0.59), {"reach": reach, "push": true})
		if playing:
			Art.circ(ci, left - 42, 320, 23, COLORS[played_key])
			Art.txt(ci, NOTES[played_key], left - 42, 320, 17, INK)
	var waiting_key: int = melody[next_note][0] if _waiting_on_note() else -1
	var status := feedback if not feedback.is_empty() else "Play when the note reaches the gold line"
	if waiting_key >= 0:
		status = "Play %s" % NOTES[waiting_key]
	Art.txt(ci, status, cx(), 88, 23, INK)
	Art.txt(ci, "%d of %d notes matched" % [score, note_times.size()], cx(), 108, 16, INK)
	Art.rr(ci, left, TRACK_TOP, width, KEY_TOP - TRACK_TOP, 18, Color("#29304e"))
	for note in NOTES.size():
		var x := _key_rect(note).get_center().x
		ci.draw_line(Vector2(x, TRACK_TOP + 5), Vector2(x, KEY_TOP), Color("#3c4467"), 1.0)
	if not wait_for_key:
		var band := hit_window * FALL_SPEED
		ci.draw_rect(Rect2(left, HIT_LINE - band, width, 2.0 * band), Color(0.98, 0.88, 0.52, 0.17))
	ci.draw_line(Vector2(left, HIT_LINE), Vector2(left + width, HIT_LINE), GOLD, 2.0)

	for index in range(next_note, melody.size()):
		var y := HIT_LINE + (song_time - note_times[index]) * FALL_SPEED
		if y < TRACK_TOP + 16.0:
			break
		var note: int = melody[index][0]
		var rect := _key_rect(note)
		var note_width := minf(rect.size.x - 3.0, 56.0)
		var x := rect.get_center().x
		Art.rr(ci, x - note_width * 0.5, y - 14.0, note_width, 28.0, 9, COLORS[note])
		Art.txt(ci, NOTES[note], x, y, 16, INK)

	for note in WHITE_KEYS + BLACK_KEYS:
		_draw_key(ci, note, note == waiting_key)


func _draw_key(ci: CanvasItem, note: int, waiting: bool) -> void:
	var rect := _key_rect(note)
	var black := BLACK_KEYS.has(note)
	var active := note == played_key and t < flash_until
	var travel := 0.0
	if active and not G.reduced_motion():
		travel = 6.0*sin(PI*(flash_until-t)/0.18)
	Art.rr(ci, rect.position.x, rect.position.y, rect.size.x, rect.size.y+6, 5, INK if black else Color("#b9afce"))
	rect.position.y += travel
	var center := rect.get_center().x
	var label_y := rect.position.y + 20.0 if black else rect.end.y - 39.0
	var key_color := Color("#20243b") if black else Color("#fffdf9")
	if waiting:
		key_color = key_color.lerp(COLORS[note], 0.4)
	var text_color := Color.WHITE if black and not active else INK
	Art.rr(ci, rect.position.x, rect.position.y, rect.size.x, rect.size.y, 5, COLORS[note] if active else key_color)
	var chip_width := minf(52.0, rect.size.x - 4.0)
	Art.rr(ci, center - chip_width * 0.5, label_y - 12.0, chip_width, 24.0, 7, COLORS[note])
	Art.txt(ci, NOTES[note], center, label_y, 16, INK)
	if waiting and not shortcuts:
		Art.polyf(ci, [center - 9, label_y + 17, center + 9, label_y + 17, center, label_y + 26], text_color)
	if not shortcuts:
		return
	if black and not waiting:
		Art.txt(ci, FLATS[note], center, label_y + 23.0, 15, text_color)
	Art.txt(ci, LETTERS[note], center, rect.end.y - 14.0, 15, text_color)

extends Control
## A free-play keyboard on the song selection floor. A slide across keys
## sounds each pitch once, without affecting practice or high scores.
const Art = preload("res://scripts/draw/art.gd")
const Piano = preload("res://scripts/minigames/piano.gd")
const OFFSET := Vector2(237, 218)
const WIDTH := 78.0
var _pointer := -1
var pitch := -1


func _init() -> void:
	name = "SongKeyboard"


func _rect(note: int) -> Rect2:
	var black := note in Piano.BLACK_KEYS
	var bounds := Vector2(47, 80) if black else Vector2(WIDTH - 2, 130)
	return Rect2(OFFSET + Vector2(Piano.KEY_CENTERS[note] * WIDTH - bounds.x * 0.5, 0), bounds)


func _play(at: Vector2) -> void:
	for note in Piano.BLACK_KEYS + Piano.WHITE_KEYS:
		if _rect(note).has_point(at):
			if note != pitch:
				pitch = note
				Snd.piano_note(note)
				queue_redraw()
			return


func release() -> void:
	_pointer = -1
	pitch = -1
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var finger := -2
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger = event.index
	elif not (event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _pointer == finger:
			_play(event.position)
	elif event.pressed:
		if _pointer == -1:
			_pointer = finger
			_play(event.position)
	elif _pointer == finger:
		release()


func _draw() -> void:
	var ink := Color("#3d355c")
	Art.rr(self, 0, 0, 890, 390, 25, Color("#e9d7fb"))
	Art.rr(self, 26, 34, 173, 199, 77, Color("#fff6ed"))
	Art.rr(self, 36, 44, 153, 179, 71, Color("#9fd9f0"))
	Art.circ(self, 141, 90, 23, Color("#ffe598"))
	Art.ell(self, 87, 118, 38, 11, Color("#fff6ed"))
	Art.rr(self, 0, 309, 890, 81, 14, Color("#caacd5"))
	Art.draw_char(self, G.me(), Art.xf(110, 357, 1.19), {"reach": 0.9 if pitch >= 0 else 0.0})
	draw_set_transform_matrix(Transform2D.IDENTITY)
	Art.stamp(self, "note", Vector2(90, 92), 22 if pitch < 0 or G.reduced_motion() else 31)
	Art.rr(self, 221, 196, 656, 168, 15, ink)
	Art.rr(self, 237, 206, 624, 8, 4, Color("#f79598"))
	for note in Piano.WHITE_KEYS + Piano.BLACK_KEYS:
		var rect := _rect(note)
		var black: bool = note in Piano.BLACK_KEYS
		var tint: Color = ink if black else Color.WHITE
		if pitch == note:
			tint = Piano.COLORS[note]
		Art.rr(self, rect.position.x, rect.position.y, rect.size.x, rect.size.y, 5, tint)
		Art.txt(self, Piano.NOTES[note], rect.get_center().x, rect.end.y - 22, 16, Color.WHITE if black and pitch != note else ink)

extends VBoxContainer
## A short, untimed echo before the full song. Practice never writes a score.

var ui
var song
var notes: Array
var keys := {}
var steps: Array[Label] = []
var status: Label
var turn := -1
var replay: Button
var demo: Tween


func setup(menu, id: String, piano, start: int, easy: bool) -> void:
	ui = menu
	song = piano
	notes = song.melody.slice(start, start + 4)
	var back: Button = ui.mk_btn("Back to song", Color.WHITE, ui._music_song.bind(id, easy), 17)
	var room := preload("res://scripts/ui/play_floor.gd").new()
	var body = ui.mk_pic(Vector2(890, 390), func(ci):
		var art = preload("res://scripts/draw/art.gd")
		art.rr(ci, 0, 0, 890, 390, 24, Color("#efe4fd"))
		art.draw_furn(ci, "piano", art.xf(108, 313, 1.08))
		art.draw_char(ci, G.me(), art.xf(134, 349, 1.25), {"reach": 0.85 if turn >= 0 else 0.0}))
	room.mount(ui, "Copy the notes", "piano_practice", body, Vector2(890, 390), "Listen, then play the same four notes.", false)
	room.footer.add_child(back)
	room.footer.add_child(ui.mk_btn("✖", ui.RED, ui.close, 18))
	name = "PianoPractice"
	add_theme_constant_override("separation", 12)
	body.add_child(self)
	position = Vector2(226, 28)
	var row = ui.hbox(10)
	add_child(row)
	for entry in notes:
		var badge: Label = ui.mk_lbl(song.NOTES[entry[0]], 22)
		badge.custom_minimum_size = Vector2(87, 46)
		steps.append(badge)
		row.add_child(badge)
	status = ui.mk_lbl("", 20)
	add_child(status)
	var board := Control.new()
	board.custom_minimum_size = Vector2(640, 148)
	add_child(board)
	for pitch in song.WHITE_KEYS + song.BLACK_KEYS:
		var black: bool = pitch in song.BLACK_KEYS
		var key: Button = ui.mk_btn(song.NOTES[pitch], Color.WHITE, Callable(), 16)
		key.name = "Key%d" % pitch
		key.size = Vector2(54, 72) if black else Vector2(78, 148)
		key.position.x = song.KEY_CENTERS[pitch] * 80 - key.size.x * 0.5
		key.pressed.connect(_press.bind(pitch))
		board.add_child(key)
		keys[pitch] = key
	var controls = ui.hbox(12)
	add_child(controls)
	replay = ui.mk_btn("Show again", ui.BLUE, _show_notes, 19, Vector2(188, 54))
	controls.add_child(replay)
	controls.add_child(ui.mk_btn("Play this song", ui.GREEN, ui._play_song.bind(id, easy), 19, Vector2(222, 54)))
	_show_notes()


func _highlight(index: int) -> void:
	for i in steps.size():
		var fill: Color = ui.GREEN if i < turn else Color("#e6ebf5")
		if i == index:
			fill = ui.YELLOW
		steps[i].add_theme_stylebox_override("normal", ui.sbox(fill, 12, 6, false))
	for pitch in keys:
		var black: bool = pitch in song.BLACK_KEYS
		var active: bool = index < notes.size() and pitch == notes[index][0]
		var fill := Color("#344366") if black else Color.WHITE
		ui._style_btn(keys[pitch], ui.YELLOW if active else fill)
		if black and not active:
			for state in ["font_color", "font_hover_color", "font_pressed_color"]:
				keys[pitch].add_theme_color_override(state, Color.WHITE)
		if not black:
			for state in ["normal", "hover", "pressed"]:
				keys[pitch].get_theme_stylebox(state).set_content_margin(SIDE_TOP, 80.0)


func _show_notes() -> void:
	turn = -1
	replay.disabled = true
	status.text = "Watch the gold key"
	demo = create_tween()
	for i in notes.size():
		demo.tween_callback(_cue.bind(i))
		demo.tween_interval(clampf(song.beat * notes[i][1], 0.55, 1.0))
	demo.tween_callback(_your_turn)


func _cue(i: int) -> void:
	if not is_visible_in_tree():
		return
	_highlight(i)
	status.text = "Watch %d of %d" % [i + 1, notes.size()]
	Snd.piano_note(notes[i][0])


func _your_turn() -> void:
	turn = 0
	get_parent().queue_redraw()
	replay.disabled = false
	status.text = "Your turn! Tap " + song.NOTES[notes[0][0]]
	_highlight(turn)


func _press(pitch: int) -> void:
	if turn < 0 or turn >= notes.size():
		return
	Snd.piano_note(pitch)
	if pitch != notes[turn][0]:
		status.text = "Try the gold key · " + song.NOTES[notes[turn][0]]
		return
	turn += 1
	_highlight(turn)
	if turn == notes.size():
		status.text = "You got it! Try the whole song."
	else:
		status.text = "Next · " + song.NOTES[notes[turn][0]]


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo:
		var pitch: int = song.KEY_CODES.find(event.keycode)
		if pitch >= 0:
			_press(pitch)
			get_viewport().set_input_as_handled()

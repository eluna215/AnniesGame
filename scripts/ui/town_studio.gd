extends RefCounted
## Collage board and a short looping instrument track.

const TownPanel = preload("res://scripts/ui/town_panel.gd")
const TownPlay = preload("res://scripts/world/town_play.gd")
const Art = preload("res://scripts/draw/art.gd")
const MARK_COLORS := [Color.WHITE, Color("#dd9d36"), Color("#7d65b2"), Color("#d76187")]


static func open(ui) -> void:
	var room := preload("res://scripts/ui/venue.gd").new()
	room.build(ui,"Music Studio","venue_studio","studio","Choose an instrument or a creative room.")
	for instrument in ["drums","keys","guitar"]:
		var name: String = {"drums":"Drums","keys":"Piano","guitar":"Guitar"}[instrument]
		room.put(instrument,name,ui.main.start_game.bind(instrument))
	room.put("record","Loop recorder",music.bind(ui))
	room.put("songs","Song lessons",ui.music_class.bind(true))
	room.put("paint_mix","Paint workshop",ui.main.start_game.bind("paint_mix"))
	room.put("collage","Collage",collage.bind(ui))
	room.put("art_room","Drawing room",ui.art_menu.bind(true))


static func collage(ui) -> void:
	var board: Array = G.save.town_play.collage
	var state := {"stamp": 1}
	var panel := TownPanel.new(ui, "Collage room", "town_collage", func(ci): _draw_collage(ci, board), "Drag a stamp onto the paper or tap a stamp and a square.")
	for i in TownPlay.STAMPS.size():
		panel.action(TownPlay.STAMPS[i], func():
			state.stamp = i + 1
			panel.show_message("%s selected. Tap a square." % TownPlay.STAMPS[i]), ui.BLUE)
	panel.action("Eraser", func():
		state.stamp = 0
		panel.show_message("Tap a square to erase its stamp."))
	panel.drop = func(button: Button, at: Vector2):
		for i in board.size():
			if _square(i).has_point(at):
				button.pressed.emit()
				_stamp(panel,board,i,state.stamp)
				return
	panel.pic.name = "CollageBoard"
	panel.pic.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.pic.gui_input.connect(func(event: InputEvent):
		var pointer_tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		var touch_tap: bool = event is InputEventScreenTouch and event.pressed
		if event.device != InputEvent.DEVICE_ID_EMULATION and (pointer_tap or touch_tap):
			for i in board.size():
				if _square(i).has_point(event.position):
					_stamp(panel, board, i, state.stamp)
					panel.pic.accept_event()
					break)
	panel.exit("Music Studio", open.bind(ui))
	panel.exit()


static func _square(index: int) -> Rect2:
	return Rect2(73 + index % 3 * 95, 16 + int(index / 3.0) * 75, 82, 68)


static func _stamp(panel, board: Array, index: int, stamp: int) -> void:
	board[index] = stamp
	G.save_game()
	Snd.sfx("tap")
	panel.show_message("Your collage is saved. Add another stamp whenever you like.")


static func _draw_collage(ci: CanvasItem, board: Array) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#f1e7fb"))
	for i in board.size():
		var square := _square(i)
		Art.rr(ci, square.position.x, square.position.y, square.size.x, square.size.y, 12, Color("#fffaf3"))
		var stamp: int = board[i]
		var p := square.get_center()
		match stamp:
			0: Art.txt(ci, str(i + 1), p.x, p.y, 18, Color("#77718b"))
			1: Art.star(ci, p.x, p.y, 22, MARK_COLORS[1])
			2:
				for petal in 6:
					var at := p + Vector2.from_angle(petal * PI/3) * 13
					Art.circ(ci, at.x, at.y, 8, MARK_COLORS[2])
				Art.circ(ci, p.x, p.y, 8, Color("#ffca62"))
			3: Art.heart(ci, p.x, p.y, 1.75, MARK_COLORS[3])


static func music(ui) -> void:
	var list: Array = G.save.town_play.notes
	var state := {"recording": false, "playing": false, "cursor": 0, "last": -1}
	var panel := TownPanel.new(ui, "Music Studio", "town_music", func(ci): _draw_music(ci, list, state), "Play a drum or a xylophone note. Record to make a loop.")
	var timer := Timer.new()
	timer.wait_time = 0.33
	panel.pic.add_child(timer)
	var loop := panel.action("Play loop", Callable(), ui.GREEN)
	loop.disabled = list.is_empty()
	var record := panel.action("Record", Callable(), ui.BLUE)
	record.pressed.connect(func():
		if state.playing:
			_stop_loop(state, timer, loop)
		state.recording = not state.recording
		record.text = "Finish recording" if state.recording else "Record"
		panel.show_message("Recording your next taps (%d max)." % TownPlay.MAX_NOTES if state.recording else "Recording saved."))
	for i in TownPlay.NOTES.size():
		panel.action(TownPlay.NOTES[i], func():
			state.last = i
			_note(i)
			if state.recording and list.size() < TownPlay.MAX_NOTES:
				list.append(i)
				G.save_game()
				loop.disabled = false
			panel.show_message("%s · %d recorded" % [TownPlay.NOTES[i], list.size()]))
	loop.pressed.connect(func():
		if state.playing:
			_stop_loop(state, timer, loop)
			panel.show_message("Loop stopped.")
		elif not list.is_empty():
			state.recording = false
			record.text = "Record"
			state.cursor = 0
			state.playing = true
			loop.text = "Stop loop"
			_play_note(panel, state, list)
			timer.start())
	timer.timeout.connect(func(): _play_note(panel, state, list))
	panel.action("Clear recording", func():
		_stop_loop(state, timer, loop)
		list.clear()
		state.last = -1
		loop.disabled = true
		G.save_game()
		panel.show_message("Recording cleared."))
	panel.exit("Music Studio", open.bind(ui))
	panel.exit()


static func _stop_loop(state: Dictionary, timer: Timer, loop: Button) -> void:
	state.playing = false
	timer.stop()
	loop.text = "Play loop"


static func _play_note(panel, state: Dictionary, list: Array) -> void:
	var index: int = state.cursor
	var note: int = list[index]
	state.last = note
	state.cursor = (index + 1) % list.size()
	_note(note)
	panel.show_message("Playing loop · %d of %d" % [index + 1, list.size()])


static func _note(index: int) -> void:
	if index == 0:
		Snd.instrument_note(118.0, 0.14, "tri", 0.24)
	else:
		Snd.instrument_note(523.25 if index == 1 else 659.25, 0.25, "sine", 0.26)


static func _draw_music(ci: CanvasItem, list: Array, state: Dictionary) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#e5f1f9"))
	for i in 3:
		var x := 55.0 + i * 125.0
		var color: Color = MARK_COLORS[i + 1]
		var shade := color.lightened(0.33) if state.last == i else color
		var y := 6 if state.last == i else 0
		Art.ell(ci, x + 37, 101, 42, 8, Color("#c3d8dc"))
		if i == 0:
			Art.rr(ci, x, 45 + y, 76, 50, 10, shade)
			for j in 3:
				Art.line(ci, x + 5 + j * 22, 54 + y, x + 16 + j * 22, 86 + y, Color.WHITE, 3)
				Art.line(ci, x + 16 + j * 22, 86 + y, x + 27 + j * 22, 54 + y, Color.WHITE, 3)
			Art.ell(ci, x + 38, 45 + y, 40, 13, Art.DARK)
			Art.ell(ci, x + 38, 43 + y, 36, 10, Color("#ffedc5"))
		else:
			for h in [44, 81]:
				Art.rr(ci, x - 7, h, 88, 8, 4, Color("#a66c52"))
			for k in 3:
				Art.rr(ci, x + k * 26, 23 + k * 5 + y, 22, 80 - k * 10, 7, shade.darkened(0.09 * k))
				for h in [46, 82]:
					Art.circ(ci, x + k * 26 + 11, h + y, 3, Art.DARK)
		Art.txt(ci, TownPlay.NOTES[i], x + 37, 120, 14, Art.DARK)
	for i in list.size():
		Art.circ(ci, 43 + i * 30, 140, 9, MARK_COLORS[list[i] + 1])

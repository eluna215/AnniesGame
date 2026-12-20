extends Control
## A walkable section of the house. Room state belongs to the active property.
const Art = preload("res://scripts/draw/art.gd")
const HomePlay = preload("res://scripts/world/home_play.gd")
const RoomArt = preload("res://scripts/draw/home_room_art.gd")
const SIZE := Vector2(572, 212)
const EDGE := 76.0
const FLOOR := 184.0
var scene := preload("res://scripts/ui/play_floor.gd").new()
var inside: Control
var ui
var route: Array
var room: Dictionary
var id: String
var index: int
var house: String
var x := 135.0
var goal := 135.0
var phase := 0.0
var face := 1.0
var direction := 0
var lift := false
var crossing := 0.0
var editing := false
var finger := -1
var held := ""
var original := -1
var next: Callable
var use: Callable
var prop := ""
var motion: Dictionary


func setup(menu, selected: String, movement: Dictionary, change: Callable, entry: int) -> void:
	ui = menu
	name = "HouseWalk"
	house = G.save.home.type
	route = HomePlay.route(house)
	index = route.find(selected)
	id = selected
	room = G.save.home_play.rooms[id]
	motion = movement
	prop = HomePlay.FURNITURE.get(id, "")
	next = change
	if entry != 0:
		x = 73 if entry > 0 else SIZE.x - 73
		goal = x + 52 * entry
		face = entry
	inside = ui.mk_pic(RoomArt.SIZE, func(ci): RoomArt.draw(ci, id, G.save.home_play, motion))
	inside.position = Vector2(EDGE, 13)
	inside.size = RoomArt.SIZE
	add_child(inside)
	var player = ui.mk_pic(SIZE, _person)
	player.name = "Walker"
	player.size = SIZE
	add_child(player)
	var title: String = "Play lounge" if id == "living" else HomePlay.ROOMS[id]
	var hint := "Tap the floor to walk. Walk through a doorway."
	if id == "kitchen": hint = "Tap the fridge to cook. Walk through the next doorway."
	if id == "bathroom": hint = "Tap the tub to wash your face and hands."
	if id == "yard": hint = "Tap the chimes or change the course."
	if id == "music": hint = "Tap across the piano to make a tune."
	if id == "living": hint = "Tap the sofa or walk through to the kitchen."
	scene.mount(ui, title, "room_" + id, self, SIZE, hint, false)
	scene.footer.add_child(ui.mk_btn("Done", Color.WHITE, ui.close, 17))
	get_viewport().size_changed.connect(_cancel)
	set_process(true)


func decorate() -> void:
	editing = not editing
	_cancel()
	scene.label.text = "Drag furniture. Tap a name to add or put away." if editing else "Tap the floor to walk or use the doorways."
	for item in scene.actions.get_children():
		item.visible = not editing
	if not editing:
		for item in scene.actions.get_children():
			if item.has_meta("decor"):
				item.hide()
				item.queue_free()
		return
	for key in G.FURN:
		if key == prop or key == "lamp" or (G.save.furn.has(key) and G.FURN[key].layer == 2):
			var b = ui.mk_btn(G.FURN[key].name, ui.BLUE if room.layout.has(key) else Color.WHITE, Callable(), 16)
			b.pressed.connect(func():
				if room.layout.has(key):
					room.layout.erase(key)
				else:
					room.layout[key] = clampi(int(x - EDGE), 60, 360)
				ui._style_btn(b, ui.BLUE if room.layout.has(key) else Color.WHITE)
				G.save_game()
				inside.queue_redraw())
			b.set_meta("decor", true)
			scene.actions.add_child(b)
	var done = ui.mk_btn("Finish decorating", ui.GREEN, decorate, 16)
	done.set_meta("decor", true)
	scene.actions.add_child(done)


func _level(side: int) -> int:
	if index + side < 0 or index + side >= route.size():
		return 0
	return int(HomePlay.upstairs(house, route[index + side])) - int(HomePlay.upstairs(house, id))


func _draw() -> void:
	var col: Color = RoomArt.THEMES[room.theme]
	draw_rect(Rect2(Vector2.ZERO, SIZE), col.darkened(0.08))
	draw_rect(Rect2(0, 162, SIZE.x, 50), Color("#97ca78") if id == "yard" else Color("#dbaa80"))
	for side in [-1, 1]:
		if index + side >= route.size():
			Art.tree(self, SIZE.x - 32, 182, 0.61)
			continue
		var cx := 38 if side < 0 else 534
		var title: String = "Home" if index + side < 0 else HomePlay.ROOMS[route[index + side]]
		if title == "Living room": title = "Lounge"
		var level := _level(side)
		Art.rr(self, cx - 35, 42, 70, 133, 23, Color("#8f6555"))
		Art.rr(self, cx - 29, 49, 58, 130, 20, Color("#77534a"))
		Art.rr(self, cx - 23, 62, 46, 93, 12, Color("#a6d6dd"))
		if level != 0:
			for i in 7:
				var step_x: int = cx + side * (i * 9 - 27)
				var y := 170 - (i if level > 0 else 6 - i) * 9
				Art.rr(self, step_x - 5, y, 10, 183 - y, 1, Color("#b37751"))
				Art.rr(self, step_x - 6, y, 12, 4, 1, Color("#ffe9bd"))
			if house == "hilltop_estate":
				Art.rr(self, cx - 25, 52, 50, 46, 4, Color("#52647e"))
				Art.rr(self, cx - 22, 55, 44, 40, 2, Color("#a0c0ce"))
				Art.line(self, cx, 55, cx, 96, Color("#7797ad"), 2)
				Art.txt(self, "Lift", cx, 74, 14, Art.DARK)
		else:
			Art.rr(self, cx - 29, 98, 58, 81, 1, Color("#f6d394"))
			Art.line(self, cx - 12, 126, cx + 12, 126, Art.DARK, 4)
			for dy in [-10, 10]:
				Art.line(self, cx + side * 12, 126, cx + side, 126 + dy, Art.DARK, 4)
		Art.rr(self, cx - 36, 14, 72, 23, 8, Color("#fff7dd"))
		Art.txt(self, title, cx, 25, 11, Art.DARK)


func _person(ci: CanvasItem) -> void:
	var rise := 0.0
	if crossing > 0 and not G.reduced_motion():
		rise = _level(direction) * crossing * (110 if lift else 62)
	var foot := x
	if not lift and crossing > 0 and _level(direction) and not G.reduced_motion():
		foot = x + direction * 46 * crossing
		rise += sin(crossing * PI * 7) * 2.2
	if lift and crossing > 0:
		Art.rr(ci, x - 32, FLOOR - 113 - rise, 64, 118, 7, Color("#62829e"))
		Art.rr(ci, x - 29, FLOOR - 110 - rise, 58, 112, 5, Color("#d7e8f4"))
	var stride := phase if not G.reduced_motion() and (goal != x or (crossing > 0 and not lift)) else 0.0
	Art.draw_char(ci, G.me(), Art.xf(foot, FLOOR - rise, 0.56, face), {"walk": stride, "reach": 1.0 if held != "" else 0.0})


func _process(dt: float) -> void:
	if not is_visible_in_tree() or editing:
		return
	if crossing > 0:
		crossing = minf(1.0, crossing + dt * 2.35)
		phase += dt * 19
		get_node("Walker").queue_redraw()
		if crossing == 1.0:
			set_process(false)
			if index + direction < 0:
				ui.close()
			else:
				next.call(route[index + direction], direction)
		return
	var dir := int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	if dir:
		_walk(Vector2(x + dir * 25, FLOOR))
	if x == goal and direction == 0:
		return
	face = signf(goal - x) if goal != x else face
	x = move_toward(x, goal, dt * 424)
	phase += dt * 15
	get_node("Walker").queue_redraw()
	if x == goal and direction != 0:
		crossing = 0.99 if G.reduced_motion() or _level(direction) == 0 else 0.01
		if lift: Snd.tone(880, 0.24, "sine", 0.16)


func _walk(at: Vector2) -> void:
	direction = -1 if at.x < EDGE else (1 if at.x > SIZE.x - EDGE and index + 1 < route.size() else 0)
	goal = clampf(at.x, EDGE, SIZE.x - EDGE)
	if direction:
		goal = 38 if direction < 0 else 534
	lift = direction != 0 and _level(direction) != 0 and house == "hilltop_estate" and at.y < 100
	if direction and _level(direction) and not lift:
		goal -= direction * 23


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION or crossing > 0:
		return
	var point := -2
	if event is InputEventScreenDrag or event is InputEventScreenTouch:
		point = event.index
	elif not (event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	if finger != -1 and finger != point:
		return
	var at: Vector2 = event.position
	var local := at - inside.position
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if held != "":
			room.layout[held] = clampi(roundi(local.x), 38, 382)
			inside.queue_redraw()
		return
	if not event.pressed:
		if event.canceled:
			_cancel()
		elif finger == point:
			if held != "":
				G.save_game()
				held = ""
				get_node("Walker").queue_redraw()
			finger = -1
		return
	finger = point
	if editing:
		var closest := 46.0
		var positions: Dictionary = room.layout.duplicate()
		if prop != "": positions.get_or_add(prop, 225)
		if id != "yard": positions.get_or_add("lamp", 371)
		for key in positions:
			var distance := absf(local.x - positions[key])
			if distance < closest:
				closest = distance
				held = key
				original = room.layout.get(key, -1)
		return
	_walk(at)
	if direction == 0 and local.y < 160:
		if id != "yard" and local.x < 166 and local.y < 87:
			use.call("curtains")
		elif id != "yard" and abs(local.x - room.layout.get("lamp", 371)) < 20:
			use.call("light")
		elif id == "bathroom" and Rect2(184,82,171,76).has_point(local):
			use.call("tub")
		elif id == "yard" and local.x < 80:
			use.call("chime")
		elif prop != "" and abs(local.x - room.layout.get(prop, 225)) < 74:
			if id == "music":
				Snd.instrument_note(261.6 * pow(2, floorf(local.x / 12.0) / 12.0), 0.28, "tri", 0.22)
			else:
				use.call(prop)


func _cancel() -> void:
	if held != "":
		if original < 0: room.layout.erase(held)
		else: room.layout[held] = original
		inside.queue_redraw()
	finger = -1
	held = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel()

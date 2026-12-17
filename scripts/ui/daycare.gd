extends Control
## A free-play room. Dropped toys settle on the floor or on the toys below them.

const Art = preload("res://scripts/draw/art.gd")
const PortableProp = preload("res://scripts/world/portable_prop.gd")
const ROOM := Vector2(748, 332)
const FLOOR_Y := 302.0
const TOYS := [
	{"x": 170.0, "size": Vector2(44, 36), "color": Color("#ed8587"), "mark": "A"},
	{"x": 226.0, "size": Vector2(44, 36), "color": Color("#ffca65"), "mark": "star"},
	{"x": 282.0, "size": Vector2(44, 36), "color": Color("#7dc598"), "mark": "B"},
	{"x": 338.0, "size": Vector2(44, 36), "color": Color("#83bef2"), "mark": "flower"},
	{"x": 410.0, "size": Vector2(76, 26), "color": Color("#ba9de4"), "mark": ""},
	{"x": 533.0, "size": Vector2(59, 34), "toy": "train"},
	{"x": 606.0, "size": Vector2(47, 42), "toy": "teddy"},
	{"x": 676.0, "size": Vector2(36, 36), "toy": "ball"},
]

var positions: Array[Vector2] = []
var _previous: Array[Vector2] = []
var _tidy_button: Button
var _ride: Tween
var _train_at := Vector2.ZERO
var _ui
var _held := -1
var _finger := -1
var _grab_offset := Vector2.ZERO
var _held_at := Vector2.ZERO


func open(ui) -> void:
	name = "DaycarePlayroom"
	custom_minimum_size = ROOM
	clip_contents = true
	_ui = ui
	_tidy_button = ui.mk_btn("Tidy up", Color("#e8e3f3"), _tidy, 16)
	var body: VBoxContainer = ui.open("Daycare", true, Vector2.ZERO, "town_daycare", _tidy_button)
	body.add_child(ui.mk_lbl("Stack the blocks. Lift the purple bridge, then tap the train!", 18))
	body.add_child(self)
	var back: Button = ui.mk_btn("Back to street", Color.WHITE, ui.close, 16)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(back)
	_reset_positions()
	var layout: Array = G.save.town_play.daycare
	if layout.size() == TOYS.size():
		for i in TOYS.size():
			positions[i] = _in_room(i, Vector2(layout[i][0], layout[i][1]))
		_settle()


func _reset_positions() -> void:
	positions.clear()
	for toy in TOYS:
		positions.append(Vector2(toy.x, FLOOR_Y - toy.size.y * 0.5))
	_held = -1
	queue_redraw()


func _tidy() -> void:
	_stop_ride()
	_cancel_drag()
	if _previous.is_empty():
		_previous.assign(positions)
		_reset_positions()
		G.save.town_play.daycare = []
		G.save_game()
		_tidy_button.text = "Undo tidy"
	else:
		positions.assign(_previous)
		_save_layout()
		queue_redraw()


func _save_layout() -> void:
	_previous.clear()
	_tidy_button.text = "Tidy up"
	var layout := []
	for point in positions:
		layout.append([point.x, point.y])
	G.save.town_play.daycare = layout
	G.save_game()


func _stop_ride() -> void:
	if _ride != null:
		_ride.kill()
		_ride = null
		queue_redraw()


func _ride_bridge() -> void:
	var bridge := positions[4]
	if bridge.y + 13 >= FLOOR_Y or bridge.y < 49.0:
		return
	Snd.sfx("good")
	if _ui.reduced_motion():
		return
	var start := positions[5]
	var top := bridge - Vector2(0, 30)
	_ride = create_tween()
	_ride.tween_method(func(p: float):
		if p < 0.25:
			_train_at = start.lerp(top - Vector2(19, 0), p * 4)
		elif p <= 0.75:
			_train_at = top + Vector2(76 * (p - 0.5), -absf(sin(p * 32)) * 2)
		else:
			_train_at = (top + Vector2(19, 0)).lerp(start, (p - 0.75) * 4)
		queue_redraw(), 0.0, 1.0, 1.4)
	_ride.tween_callback(func():
		_ride = null
		queue_redraw())


func _ready() -> void:
	get_viewport().size_changed.connect(_cancel_drag)


func _gui_input(event: InputEvent) -> void:
	if _held != -1 or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pick_up(event.position, -1)
	elif event is InputEventScreenTouch and event.pressed:
		_pick_up(event.position, event.index)
	if _held != -1:
		accept_event()


func _input(event: InputEvent) -> void:
	if _held == -1 or not is_visible_in_tree() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var local := make_input_local(event)
	if _finger == -1 and event is InputEventMouseMotion:
		_move_toy(local.position)
	elif _finger == -1 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_drop(local.position)
	elif event is InputEventScreenDrag and event.index == _finger:
		_move_toy(local.position)
	elif event is InputEventScreenTouch and event.index == _finger and not event.pressed:
		if event.canceled:
			_cancel_drag()
		else:
			_drop(local.position)
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		_cancel_drag()


func _cancel_drag() -> void:
	_held = -1
	queue_redraw()


func _pick_up(at: Vector2, finger: int) -> void:
	_stop_ride()
	# Prefer the exact toy under the pointer, then allow a little extra room for touch.
	for padding in [0.0, 6.0]:
		for i in TOYS.size():
			var toy_size: Vector2 = TOYS[i].size
			if Rect2(positions[i] - toy_size * 0.5, toy_size).grow(padding).has_point(at):
				_held = i
				_finger = finger
				_held_at = positions[i]
				_grab_offset = _held_at - at
				Snd.sfx("tap")
				queue_redraw()
				return


func _in_room(i: int, at: Vector2) -> Vector2:
	var half: Vector2 = TOYS[i].size * 0.5
	return at.clamp(Vector2(12, 12) + half, Vector2(ROOM.x - 12, FLOOR_Y) - half)


func _move_toy(at: Vector2) -> void:
	_held_at = _in_room(_held, at + _grab_offset)
	queue_redraw()


func _drop(at: Vector2) -> void:
	_move_toy(at)
	if not positions[_held].is_equal_approx(_held_at):
		positions[_held] = _held_at
		_settle(_held)
		_save_layout()
		Snd.sfx("pop")
	elif _held == 5:
		_ride_bridge()
	_cancel_drag()


func _settle(dropped := -1) -> void:
	var order := range(TOYS.size())
	order.sort_custom(func(a: int, b: int):
		if positions[a].y == positions[b].y:
			return b == dropped and a != dropped
		return positions[a].y > positions[b].y)
	var resting: Array[int] = []
	for i in order:
		var surface := FLOOR_Y
		var half: Vector2 = TOYS[i].size * 0.5
		for below in resting:
			var support: Vector2 = TOYS[below].size * 0.5
			if absf(positions[i].x - positions[below].x) < half.x + support.x:
				surface = minf(surface, positions[below].y - support.y)
		positions[i].y = surface - half.y
		resting.append(i)


func _draw() -> void:
	Art.rr(self, 0, 0, ROOM.x, ROOM.y, 18, Color("#f9e8c7"))
	Art.rr(self, 0, 123, ROOM.x, ROOM.y - 123, 16, Color("#dfb995"))
	Art.rr(self, 0, 118, ROOM.x, 9, 4, Color("#fff7e7"))
	for y in [155, 198, 244, 295]:
		Art.line(self, 4, y, ROOM.x - 4, y, Color("#cd9f7c"), 2)
	Art.rr(self, 104, 232, 604, 86, 22, Color("#d2b7ec"))
	Art.rr(self, 114, 241, 584, 68, 17, Color("#e7d6f6"))
	for x in [54, 554]:
		Art.rr(self, x, 18, 144, 81, 10, Color("#fffaf1"))
		Art.rr(self, x + 6, 24, 132, 68, 6, Color("#a5d9ed"))
		Art.ell(self, x + 39, 55, 22, 7, Color("#ebfaff"))
		Art.ell(self, x + 99, 72, 23, 7, Color("#ebfaff"))
		Art.rr(self, x + 69, 24, 6, 68, 2, Color("#fffaf1"))
		Art.rr(self, x - 6, 92, 156, 9, 4, Color("#c69371"))
	Art.draw_char(self, G.me(), Art.xf(61, FLOOR_Y, 0.74))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in TOYS.size():
		if i != _held and not (i == 5 and _ride != null):
			_draw_toy(i, positions[i], false)
	if _ride != null:
		_draw_toy(5, _train_at, false)
	if _held != -1:
		_draw_toy(_held, _held_at, true)


func _draw_toy(i: int, at: Vector2, held: bool) -> void:
	var toy: Dictionary = TOYS[i]
	var bounds := Rect2(at - toy.size * 0.5, toy.size)
	if held:
		Art.rr(self, bounds.position.x - 4, bounds.position.y - 4, bounds.size.x + 8, bounds.size.y + 8, 10, Color("#fffdf0"))
	Art.ell(self, at.x, bounds.end.y, bounds.size.x * 0.46, 4, Color(0.25, 0.15, 0.3, 0.16))
	if toy.has("toy"):
		if toy.toy == "ball":
			Art.circ(self, at.x, at.y, 18, Color("#bb3f61"))
			Art.circ(self, at.x, at.y - 2, 16, Color("#fc7981"))
			Art.star(self, at.x, at.y, 10, Color("#fff1bd"))
			Art.ell(self, at.x - 7, at.y - 10, 4, 2, Color.WHITE)
		elif toy.toy == "train":
			Art.rr(self, at.x - 28, at.y - 3, 56, 14, 5, Color("#347bbb"))
			Art.rr(self, at.x - 25, at.y - 15, 22, 21, 3, Color("#ef6865"))
			Art.rr(self, at.x - 21, at.y - 12, 13, 9, 2, Color("#e4f6ff"))
			Art.rr(self, at.x + 12, at.y - 12, 9, 12, 2, Color("#347bbb"))
			Art.rr(self, at.x + 9, at.y - 14, 15, 5, 2, Color("#ffcb60"))
			for offset in [-17, 0, 17]:
				Art.circ(self, at.x + offset, at.y + 11, 6, Art.DARK)
				Art.circ(self, at.x + offset, at.y + 11, 3, Color("#ffe487"))
		else:
			PortableProp.draw_teddy(self, at, "")
		return
	var color: Color = toy.color
	Art.rr(self, bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y, 6, color.darkened(0.23))
	Art.rr(self, bounds.position.x + 2, bounds.position.y, bounds.size.x - 4, bounds.size.y - 4, 5, color)
	Art.line(self, bounds.position.x + 7, bounds.position.y + 4, bounds.end.x - 7, bounds.position.y + 4, color.lightened(0.5), 2)
	var ink := Color("#383452")
	match toy.mark:
		"star":
			Art.star(self, at.x, at.y - 2, 10, ink)
		"flower":
			for petal in 5:
				var pos := at + Vector2.from_angle(petal * TAU / 5.0 - PI * 0.5) * 6.0
				Art.circ(self, pos.x, pos.y - 2.0, 4, ink)
			Art.circ(self, at.x, at.y - 2.0, 3, Color("#ffe283"))
		"A", "B":
			Art.txt(self, toy.mark, at.x, at.y - 1, 22, ink)

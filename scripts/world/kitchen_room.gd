extends Control
## The home kitchen worktop. Drag food, or tap it and then tap a destination.

const Props = preload("res://scripts/world/kitchen_props.gd")
const Art = preload("res://scripts/draw/art.gd")
const INK := Color("#444455")
const FINISHES := {"counter": "#eac59a", "plate": "#ddd0ba", "blender": "#aac5b7", "oven": "#a4b8be", "serve": "#fff7e7"}
const STORAGE := {"fridge": Rect2(16, 14, 129, 62), "cupboard": Rect2(154, 14, 129, 62)}
const TARGETS := {
	"counter": Rect2(16, 184, 235, 94), "plate": Rect2(260, 184, 108, 94),
	"blender": Rect2(377, 184, 100, 94), "oven": Rect2(486, 184, 99, 94),
	"serve": Rect2(595, 14, 69, 264),
}
const LABELS := {"counter": "Counter", "plate": "🍽 Plate", "blender": "🥤 Blender", "oven": "♨️ Oven"}
const FIRST_HINT := "Open the fridge or cupboard. Drag food, or tap it and then tap a spot."

var kitchen: Dictionary
var previous := {}
var storage := ""
var selected := {}
var pressed_prop := {}
var press_pos := Vector2.ZERO
var pointer_pos := Vector2.ZERO
var dragging := false
var pointer_active := false
var touch_index := -1
var reaction := ""
var message := FIRST_HINT


func _ready() -> void:
	get_viewport().size_changed.connect(_cancel_pointer)
	name = "KitchenRoom"
	custom_minimum_size = Vector2(680, 326)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	kitchen = Props.prepare(G.save.get("kitchen", {}))


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1:
			touch_index = event.index
			_press(event.position)
		elif event.index == touch_index and not event.pressed:
			if event.canceled:
				_cancel_pointer()
			else:
				_release(event.position)
			touch_index = -1
		accept_event()
	elif event is InputEventScreenDrag and event.index == touch_index:
		_drag(event.position)
		accept_event()
	elif touch_index == -1 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
		accept_event()
	elif touch_index == -1 and event is InputEventMouseMotion and not pressed_prop.is_empty():
		_drag(event.position)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel_pointer()


func _press(at: Vector2) -> void:
	pointer_active = true
	pressed_prop = _prop_at(at)
	press_pos = at
	pointer_pos = at
	dragging = false


func _drag(at: Vector2) -> void:
	pointer_pos = at
	dragging = not pressed_prop.is_empty() and (dragging or at.distance_to(press_pos) > 8.0)
	queue_redraw()


func _release(at: Vector2) -> void:
	if not pointer_active:
		return
	if dragging:
		_place(pressed_prop, _target_at(at))
	elif at.distance_to(press_pos) <= 8.0:
		_tap(at)
	_cancel_pointer()


func _cancel_pointer() -> void:
	touch_index = -1
	pointer_active = false
	pressed_prop.clear()
	dragging = false
	queue_redraw()


func _tap(at: Vector2) -> void:
	for door in STORAGE:
		if STORAGE[door].has_point(at):
			storage = "" if storage == door else door
			selected = {}
			message = "Pick an ingredient." if storage != "" else FIRST_HINT
			queue_redraw()
			return
	var prop = _prop_at(at)
	if not prop.is_empty():
		selected = {} if selected == prop else prop
		message = "Move %s to a spot below or give it to your character." % Props.FOOD[prop.id][1] if not selected.is_empty() else FIRST_HINT
	elif not selected.is_empty():
		_place(selected, _target_at(at))
	queue_redraw()


func _place(prop: Dictionary, target: String) -> void:
	if prop.is_empty() or target == "":
		return
	var result = Props.move(kitchen, prop, target)
	message = result.message
	if result.has("state"):
		previous = kitchen
		reaction = result.get("reaction", "")
		_commit(result.state)
		Snd.sfx("good" if reaction != "" else "pop")
	queue_redraw()


func undo() -> void:
	if not previous.is_empty():
		_commit(previous)
		previous = {}
		reaction = ""
		message = "Last move undone."
	else:
		message = "Make a move first, then you can undo it."
	queue_redraw()


func reset() -> void:
	previous = kitchen
	reaction = ""
	_commit(Props.empty())
	message = "A clean kitchen. Ready to cook again!"
	queue_redraw()


func _commit(next: Dictionary) -> void:
	kitchen = next
	selected = {}
	G.save.kitchen = next
	G.save_game()


func _target_at(at: Vector2) -> String:
	for slot in TARGETS:
		if TARGETS[slot].has_point(at):
			return slot
	return ""


func _token_rect(slot: String, index: int) -> Rect2:
	if Props.SUPPLIES.has(slot):
		return Rect2(16 + index * 94, 93, 85, 72)
	var at: Rect2 = TARGETS[slot]
	var width = (at.size.x - 8.0) / Props.CAPACITY[slot]
	return Rect2(at.position.x + 4.0 + index * width, 225, width, 47)


func _prop_at(at: Vector2) -> Dictionary:
	for slot in Props.CAPACITY:
		for index in range(kitchen[slot].size() - 1, -1, -1):
			if _token_rect(slot, index).has_point(at):
				return {"slot": slot, "index": index, "id": kitchen[slot][index]}
	if storage != "":
		for index in Props.SUPPLIES[storage].size():
			if _token_rect(storage, index).has_point(at):
				return {"slot": storage, "index": index, "id": Props.SUPPLIES[storage][index]}
	return {}


func _draw() -> void:
	Art.rr(self, 0, 0, 680, 326, 24, Color("#f7efdd"))
	# Offset tiles, recipe card and a butcher-block edge behind the stations.
	for row in 5:
		var y = 28 + row * 32
		draw_rect(Rect2(8, y, 664, 2), Color("#e1d8c5"))
		for x in range(30 + (row % 2) * 33, 670, 66):
			draw_rect(Rect2(x, y, 2, 32), Color("#e1d8c5"))
	Art.rr(self, 295, 19, 284, 137, 8, Color("#ccaa86"))
	Art.rr(self, 298, 15, 278, 137, 7, Color("#fffbeb"))
	Art.rr(self, 416, 12, 42, 9, 3, Color("#ba8f66"))
	Art.rr(self, 8, 172, 664, 14, 4, Color("#c69670"))
	Art.rr(self, 8, 169, 664, 6, 3, Color("#ebc59b"))
	var hover = _target_at(pointer_pos) if dragging else ""
	for slot in TARGETS:
		var at: Rect2 = TARGETS[slot]
		var color = Color("#ffe187") if hover == slot else Color(FINISHES[slot])
		Art.rr(self, at.position.x, at.position.y, at.size.x, at.size.y, 16, color)
		match slot:
			"counter":
				Art.rr(self, 24, 221, 219, 49, 9, Color("#d1a478"))
				Art.rr(self, 30, 225, 207, 40, 7, Color("#f4d6ac"))
			"plate":
				Art.ell(self, 314, 247, 48, 23, Color("#fffcf4"))
				Art.ell(self, 314, 247, 37, 15, Color("#d5e6df"))
			"blender":
				Art.rr(self, 449, 224, 18, 25, 6, Color("#527e78"))
				Art.rr(self, 453, 229, 10, 15, 3, color)
				Art.polyf(self, [393, 222, 454, 222, 447, 256, 400, 256], Color("#e3f5ec"))
				Art.rr(self, 392, 218, 63, 6, 3, Color("#61877e"))
				Art.rr(self, 397, 255, 55, 17, 4, Color("#51847e"))
				Art.circ(self, 440, 264, 3, Color("#ffe195"))
			"oven":
				Art.rr(self, 493, 220, 85, 51, 7, Color("#526574"))
				Art.rr(self, 499, 229, 73, 35, 4, Color("#887971"))
				Art.rr(self, 501, 218, 69, 5, 2, Color("#f5e5cc"))
		if slot != "serve":
			Art.txt(self, LABELS[slot], at.get_center().x, 205, 17, INK)
			for index in kitchen[slot].size():
				_draw_food(slot, index, kitchen[slot][index])
	for door in STORAGE:
		var at: Rect2 = STORAGE[door]
		var color = Color("#b4d6cf") if door == "fridge" else Color("#e6bd92")
		var edge = color.darkened(0.34)
		Art.rr(self, at.position.x, at.position.y, at.size.x, at.size.y, 9, edge)
		Art.rr(self, at.position.x + 3, at.position.y + 3, at.size.x - 6, at.size.y - 7, 7,
			color.lightened(0.22) if storage == door else color)
		Art.rr(self, at.end.x - 14, at.position.y + 18, 5, 23, 2, edge)
		if door == "fridge":
			draw_rect(Rect2(at.position.x + 3, at.position.y + 12, at.size.x - 6, 2), edge)
		if storage == door:
			Art.rr(self, at.position.x + 14, at.end.y - 10, at.size.x - 28, 4, 2, Color("#587765"))
		Art.txt(self, "Fridge" if door == "fridge" else "Cupboard", at.get_center().x, at.get_center().y, 20, INK)
	if storage != "":
		for index in Props.SUPPLIES[storage].size():
			_draw_food(storage, index, Props.SUPPLIES[storage][index])
	_draw_recipe("Milk + strawberry", "smoothie", 52)
	_draw_recipe("Bread + cheese", "sandwich", 87)
	_draw_recipe("Batter in the oven", "cake", 122)
	var person = G.me().duplicate()
	if not person.is_empty():
		if reaction != "":
			person.mouth = reaction
		Art.draw_char(self, person, Art.xf(629, 216, 0.53))
	Art.txt(self, "Share", 629, 250, 17, INK)
	Art.txt(self, message, 340, 303, 17, INK)
	if dragging:
		Art.circ(self, pointer_pos.x, pointer_pos.y, 23, Color("#ffe187"))
		Art.txt(self, Props.FOOD[pressed_prop.id][0], pointer_pos.x, pointer_pos.y, 30, INK)


func _draw_recipe(ingredients: String, result: String, y: float) -> void:
	var left_width := Art.txt_w(ingredients, 16)
	var width := left_width + 24.0 + Art.txt_w(result, 16)
	var left := 437.0 - width * 0.5
	var arrow := left + left_width + 6.0
	Art.txt(self, ingredients, left, y, 16, INK, -1)
	draw_line(Vector2(arrow, y), Vector2(arrow + 11, y), INK, 2, true)
	draw_polyline(PackedVector2Array([Vector2(arrow + 7, y - 4), Vector2(arrow + 11, y), Vector2(arrow + 7, y + 4)]), INK, 2, true)
	Art.txt(self, result, left + left_width + 24.0, y, 16, INK, -1)


func _draw_food(slot: String, index: int, id: String) -> void:
	var at = _token_rect(slot, index)
	var center = at.get_center()
	var chosen = not selected.is_empty() and selected.slot == slot and selected.index == index
	Art.rr(self, at.position.x + 2.0, at.position.y + 2.0, at.size.x - 4.0, at.size.y - 4.0, 12,
		Color("#ffe187") if chosen else Color("#ede2d7"))
	Art.txt(self, Props.FOOD[id][0], center.x, center.y - (10 if Props.SUPPLIES.has(slot) else 0), 30, INK)
	if Props.SUPPLIES.has(slot):
		Art.txt(self, Props.FOOD[id][1], center.x, center.y + 20, 14, INK)

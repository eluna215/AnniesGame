extends Control
## The home kitchen worktop. Drag food, or tap it and then tap a destination.

const Props = preload("res://scripts/world/kitchen_props.gd")
const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const INK := Color("#444455")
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
	name = "KitchenRoom"
	custom_minimum_size = Vector2(680, 326)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	kitchen = Props.prepare(G.save.kitchen)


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
		touch_index = -1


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
	Art.rr(self, 0, 0, 680, 326, 24, Color("#fff1dd"))
	var hover = _target_at(pointer_pos) if dragging else ""
	for slot in TARGETS:
		var at: Rect2 = TARGETS[slot]
		var color = Color("#ffe187") if hover == slot else Color("#fffcf7")
		Art.rr(self, at.position.x, at.position.y, at.size.x, at.size.y, 16, color)
		if slot != "serve":
			Art.txt(self, LABELS[slot], at.get_center().x, 205, 17, INK)
			for index in kitchen[slot].size():
				_draw_food(slot, index, kitchen[slot][index])
	for door in STORAGE:
		var at: Rect2 = STORAGE[door]
		var color = Color("#addefb") if storage == door else Color("#d7eefa")
		Art.rr(self, at.position.x, at.position.y, at.size.x, at.size.y, 16, color)
		Art.txt(self, "Fridge" if door == "fridge" else "Cupboard", at.get_center().x, at.get_center().y, 20, INK)
	if storage != "":
		for index in Props.SUPPLIES[storage].size():
			_draw_food(storage, index, Props.SUPPLIES[storage][index])
	Art.txt(self, "Milk + strawberry → smoothie", 437, 52, 16, INK)
	Art.txt(self, "Bread + cheese → sandwich", 437, 87, 16, INK)
	Art.txt(self, "Batter in the oven → cake", 437, 122, 16, INK)
	var person = G.me().duplicate()
	if not person.is_empty():
		if reaction != "":
			person.mouth = reaction
		Characters.draw_char(self, person, Art.xf(629, 216, 0.53))
	Art.txt(self, "Share", 629, 250, 17, INK)
	Art.txt(self, message, 340, 303, 17, INK)
	if dragging:
		Art.circ(self, pointer_pos.x, pointer_pos.y, 23, Color("#ffe187"))
		Art.txt(self, Props.FOOD[pressed_prop.id][0], pointer_pos.x, pointer_pos.y, 30, INK)


func _draw_food(slot: String, index: int, id: String) -> void:
	var at = _token_rect(slot, index)
	var center = at.get_center()
	var chosen = not selected.is_empty() and selected.slot == slot and selected.index == index
	Art.rr(self, at.position.x + 2.0, at.position.y + 2.0, at.size.x - 4.0, at.size.y - 4.0, 12,
		Color("#ffe187") if chosen else Color("#ede2d7"))
	Art.txt(self, Props.FOOD[id][0], center.x, center.y - (10 if Props.SUPPLIES.has(slot) else 0), 30, INK)
	if Props.SUPPLIES.has(slot):
		Art.txt(self, Props.FOOD[id][1], center.x, center.y + 20, 14, INK)

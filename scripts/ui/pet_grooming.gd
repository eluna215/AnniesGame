extends RefCounted
## Brushing panel for the pet at the player's own home.

const Art = preload("res://scripts/draw/art.gd")
const Pets = preload("res://scripts/draw/pets.gd")


static func open(ui, pet: Dictionary) -> void:
	var body = ui.open("Brush %s" % pet.name, true, Vector2.ZERO, "pet_grooming")
	body.add_child(ui.mk_lbl("Swipe across the fur, or tap Brush.", 19, ui.INK, 470.0))
	var pad = BrushPad.new()
	pad.pet = pet
	body.add_child(pad)
	var status = ui.mk_lbl("", 18, ui.INK, 470.0)
	body.add_child(status)
	var row = ui.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	var brush = ui.mk_btn("Brush", ui.GREEN, pad.brush, 21, Vector2(140, 50))
	row.add_child(brush)
	row.add_child(ui.mk_btn("Done", Color.WHITE, ui.close, 19, Vector2(120, 50)))
	var update = func():
		var count = pad.strokes
		var brushed_today = G.pet_brushed_today(pet)
		var progress = "%d of %d strokes" % [count, BrushPad.STROKES]
		if count == BrushPad.STROKES:
			progress = "%s looks freshly brushed!" % pet.name
		elif count == 0 and brushed_today:
			progress = "Brushed today"
		status.text = "%s  ·  ❤️ %d%%" % [progress, int(pet.get("happy", 50))]
		brush.text = "Brush again" if count == BrushPad.STROKES else "Brush"
	pad.progress_changed.connect(update)
	update.call()


class BrushPad extends Control:
	signal progress_changed

	const STROKES := 3
	const COAT := Rect2(98, 52, 274, 151)
	const SWIPE_DISTANCE := 40.0

	var pet: Dictionary
	var strokes := 0
	var tracking := false
	var start := Vector2.ZERO
	var pointer := Vector2.ZERO
	var touch_index := -1

	func _ready() -> void:
		name = "PetBrushPad"
		custom_minimum_size = Vector2(470, 218)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	func brush() -> void:
		if strokes == STROKES:
			strokes = 0
		strokes += 1
		if strokes == STROKES:
			G.finish_pet_brushing(pet)
			Snd.sfx("good")
		else:
			Snd.sfx("tap")
		queue_redraw()
		progress_changed.emit()

	func _gui_input(event: InputEvent) -> void:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event is InputEventScreenTouch:
			if event.pressed and touch_index == -1:
				touch_index = event.index
				_press(event.position)
			elif not event.pressed and event.index == touch_index:
				_release(event.position, event.canceled)
				touch_index = -1
			accept_event()
		elif event is InputEventScreenDrag and event.index == touch_index:
			_move(event.position)
			accept_event()
		elif touch_index == -1 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event.position)
			else:
				_release(event.position, false)
			accept_event()
		elif touch_index == -1 and event is InputEventMouseMotion and tracking:
			_move(event.position)
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			tracking = false
			touch_index = -1
			queue_redraw()

	func _press(at: Vector2) -> void:
		tracking = COAT.has_point(at)
		start = at
		_move(at)

	func _move(at: Vector2) -> void:
		pointer = at
		queue_redraw()

	func _release(at: Vector2, canceled: bool) -> void:
		if tracking and not canceled and COAT.has_point(at) and absf(at.x - start.x) >= SWIPE_DISTANCE:
			brush()
		tracking = false
		queue_redraw()

	func _draw() -> void:
		Art.rr(self, 0, 0, 470, 218, 22, Color("#e3f3ee"))
		Art.ell(self, 233, 179, 128, 23, Color("#badecf"))
		Pets.draw_pet(self, pet, Art.xf(234, 178, 1.65))
		for i in STROKES:
			var x = 213.0 + i * 21.0
			Art.circ(self, x, 203, 6, Color("#5b995e") if i < strokes else Color.WHITE)
		if strokes == STROKES:
			Art.star(self, 151, 98, 14, Color("#e8ac29"))
			Art.star(self, 320, 79, 16, Color("#e8ac29"))
		var p = pointer if tracking and COAT.has_point(pointer) else Vector2(378, 151)
		Art.rr(self, p.x + 10, p.y - 4, 27, 8, 4, Color("#bd7652"))
		for i in 5:
			Art.line(self, p.x - 10 + i * 5, p.y + 4, p.x - 10 + i * 5, p.y + 13, Color("#805b4d"), 3)
		Art.rr(self, p.x - 14, p.y - 9, 30, 15, 6, Color("#d7976d"))

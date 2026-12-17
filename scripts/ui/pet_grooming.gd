extends RefCounted
## Brushing and bathing panels for the pet at the player's own home.

const Art = preload("res://scripts/draw/art.gd")
const PetPlay = preload("res://scripts/ui/pet_play.gd")


static func open(ui, pet: Dictionary, bathing := false) -> void:
	var title = "Bathe %s" if bathing else "Brush %s"
	var body = ui.open(title % pet.name, true, Vector2.ZERO, "pet_grooming")
	var tabs = ui.hbox(8)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(tabs)
	tabs.add_child(ui.mk_btn("Fur care", Color.WHITE if bathing else ui.BLUE, func(): open(ui, pet), 18, Vector2(126, 44)))
	tabs.add_child(ui.mk_btn("Bath time", ui.BLUE if bathing else Color.WHITE, func(): open(ui, pet, true), 18, Vector2(126, 44)))
	var hint = ui.mk_lbl("", 19, ui.INK, 470.0)
	body.add_child(hint)
	var pad = BathPad.new() if bathing else BrushPad.new()
	pad.pet = pet
	body.add_child(pad)
	var status = ui.mk_lbl("", 18, ui.INK, 470.0)
	body.add_child(status)
	var row = ui.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	var action = ui.mk_btn("", ui.GREEN, pad.advance, 21, Vector2(154, 50))
	row.add_child(action)
	row.add_child(ui.mk_btn("Tricks", Color.WHITE, func(): PetPlay.tricks(ui, pet), 17))
	row.add_child(ui.mk_btn("Dress-up", Color.WHITE, func(): PetPlay.dress_up(ui, pet), 17))
	row.add_child(ui.mk_btn("Done", Color.WHITE, ui.close, 19, Vector2(73, 50)))
	var update = func():
		hint.text = pad.hint()
		status.text = "%s  ·  ❤️ %d%%" % [pad.status_text(), int(pet.get("happy", 50))]
		action.text = pad.action_text()
	pad.progress_changed.connect(update)
	update.call()


class GroomingPad extends Control:
	signal progress_changed

	const COAT := Rect2(98, 52, 274, 151)
	const SWIPE_DISTANCE := 40.0

	var pet: Dictionary
	var tracking := false
	var start := Vector2.ZERO
	var pointer := Vector2.ZERO
	var touch_index := -1

	func _ready() -> void:
		get_viewport().size_changed.connect(_cancel_drag)
		custom_minimum_size = Vector2(470, 218)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	func advance() -> void:
		pass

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
			_cancel_drag()

	func _cancel_drag() -> void:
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
			advance()
		tracking = false
		queue_redraw()

	func _draw_steps(completed: int, total: int) -> void:
		for i in total:
			var x = 234.0 + (i - (total - 1) * 0.5) * 21.0
			Art.circ(self, x, 203, 6, Color("#5b995e") if i < completed else Color.WHITE)


class BrushPad extends GroomingPad:
	const STROKES := 3
	var strokes := 0

	func _init() -> void:
		name = "PetBrushPad"

	func hint() -> String:
		return "Swipe across the fur, or tap Brush."

	func status_text() -> String:
		if strokes == STROKES:
			return "%s looks freshly brushed!" % pet.name
		if strokes == 0 and G.pet_groomed_today(pet, "brush"):
			return "Brushed today"
		return "%d of %d strokes" % [strokes, STROKES]

	func action_text() -> String:
		return "Brush again" if strokes == STROKES else "Brush"

	func advance() -> void:
		if strokes == STROKES:
			strokes = 0
		strokes += 1
		if strokes == STROKES:
			G.finish_pet_grooming(pet, "brush")
			Snd.sfx("good")
		else:
			Snd.sfx("tap")
		queue_redraw()
		progress_changed.emit()

	func _draw() -> void:
		Art.rr(self, 0, 0, 470, 218, 22, Color("#e3f3ee"))
		Art.ell(self, 233, 179, 128, 23, Color("#badecf"))
		Art.draw_pet(self, pet, Art.xf(234, 178, 1.65))
		_draw_steps(strokes, STROKES)
		if strokes == STROKES:
			Art.star(self, 151, 98, 14, Color("#e8ac29"))
			Art.star(self, 320, 79, 16, Color("#e8ac29"))
		var p = pointer if tracking and COAT.has_point(pointer) else Vector2(378, 151)
		Art.rr(self, p.x + 10, p.y - 4, 27, 8, 4, Color("#bd7652"))
		for i in 5:
			Art.line(self, p.x - 10 + i * 5, p.y + 4, p.x - 10 + i * 5, p.y + 13, Color("#805b4d"), 3)
		Art.rr(self, p.x - 14, p.y - 9, 30, 15, 6, Color("#d7976d"))


class BathPad extends GroomingPad:
	const STEPS := ["Wet fur", "Add soap", "Rinse", "Dry off"]
	const HINTS := [
		"Wet the fur with the shower.",
		"Work the soap into bubbles.",
		"Rinse the bubbles away.",
		"Dry your pet with the towel.",
	]
	var step := 0

	func _init() -> void:
		name = "PetBathPad"

	func hint() -> String:
		if step == STEPS.size():
			return "A clean, dry pet!"
		return HINTS[step] + " Swipe across the fur or tap below."

	func status_text() -> String:
		if step == STEPS.size():
			return "%s is clean and dry!" % pet.name
		if step == 0 and G.pet_groomed_today(pet, "bath"):
			return "Bathed today"
		return "%d of %d steps" % [step, STEPS.size()]

	func action_text() -> String:
		return "Bathe again" if step == STEPS.size() else STEPS[step]

	func advance() -> void:
		if step == STEPS.size():
			step = 0
		else:
			step += 1
			if step == STEPS.size():
				G.finish_pet_grooming(pet, "bath")
				Snd.sfx("good")
			else:
				Snd.sfx("pop")
		queue_redraw()
		progress_changed.emit()

	func _draw() -> void:
		Art.rr(self, 0, 0, 470, 218, 22, Color("#dff2ff"))
		Art.ell(self, 235, 155, 132, 24, Color("#abdfee"))
		Art.draw_pet(self, pet, Art.xf(234, 161, 1.55))
		Art.rr(self, 99, 150, 272, 41, 18, Color("#71b9d8"))
		Art.rr(self, 96, 148, 278, 13, 6, Color("#c1e9f7"))
		_draw_steps(step, STEPS.size())
		if step == 2:
			for offset in [Vector2(-76, 136), Vector2(-54, 127), Vector2(-34, 140), Vector2(30, 136), Vector2(56, 126)]:
				Art.circ(self, 234 + offset.x, offset.y, 15, Color("#f8fdff"))
				Art.circ(self, 230 + offset.x, offset.y - 4, 3, Color("#b7e3f4"))
		elif step == STEPS.size():
			Art.star(self, 137, 89, 12, Color("#e8ac29"))
			Art.star(self, 304, 61, 15, Color("#e8ac29"))
		var tool = pointer if tracking and COAT.has_point(pointer) else Vector2(395, 112)
		match step:
			0, 2:
				Art.line(self, tool.x, tool.y, tool.x + 26, tool.y - 10, Color("#7295b6"), 7)
				Art.rr(self, tool.x - 16, tool.y - 5, 25, 10, 5, Color("#577b9b"))
				for i in 4:
					Art.ell(self, tool.x - 12 + i * 6, tool.y + 14 + i * 3, 2.5, 5, Color("#62b8e0"))
			1:
				Art.rr(self, tool.x - 15, tool.y - 10, 36, 22, 8, Color("#ed9cbd"))
				Art.ell(self, tool.x + 3, tool.y - 2, 10, 5, Color("#ffd4e4"))
			3, 4:
				Art.rr(self, tool.x - 17, tool.y - 12, 40, 27, 5, Color("#ffdb88"))
				Art.line(self, tool.x - 12, tool.y + 7, tool.x + 18, tool.y + 7, Color("#d9a757"), 2)

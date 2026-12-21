extends Control
## An activity floor. Each object is a labelled, focusable hit area. The
## illustration, focus ring and touch geometry share the same local bounds.
const Art = preload("res://scripts/draw/art.gd")
const Props = preload("res://scripts/draw/activity_art.gd")
const WIDTH := 960.0
const EMPTY := -1
const TOKEN := -2
const MOUSE := -3

var ui
var theme_id: String
var person: Dictionary
var pet: Dictionary
var notice: Label
var head: HBoxContainer
var tools: HFlowContainer
var stage: Control
var world: Control
var background: Control
var foreground: Control
var objects: Array[Dictionary] = []
var _token_enabled := false
var _finger := EMPTY
var _held := EMPTY
var _hover := EMPTY
var _origin: Vector2
var _point: Vector2
var _drag := false
var _x := 108.0
var _goal := 108.0
var _walk := 0.0
var _face := 1
var _hand := 0.0
var _flight := 0.0
var _eating := 0.0
var _toss: Dictionary
var _from: Vector2
var _hint := ""
var _zoom := 1.0
var _cols := 0
var _shelves: Array[float] = []


func build(menu, title: String, key: String, style: String, hint: String, character := {}, animal := {}) -> void:
	name = "ActivityRoom"
	ui = menu
	theme_id = style
	_token_enabled = key == "arcade"
	_hint = hint
	person = G.me() if character.is_empty() else character
	pet = animal
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layout.offset_top = 8
	layout.offset_bottom = -9
	layout.add_theme_constant_override("separation", 6)
	head = ui.hbox(12)
	layout.add_child(head)
	head.add_child(Control.new())
	var heading: Label = ui.mk_lbl(title, 22)
	if Art.txt_w(title, 22) > 360:
		heading.custom_minimum_size.x = 320
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(heading)
	notice = ui.mk_lbl(hint, 17, ui.INK, 190)
	notice.size_flags_horizontal = SIZE_EXPAND_FILL
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(notice)
	head.add_child(ui.mk_btn("✖", ui.RED, ui.close, 18, Vector2(54, 50)))
	head.add_child(Control.new())
	stage = Control.new()
	stage.clip_contents = true
	stage.size_flags_vertical = SIZE_EXPAND_FILL
	layout.add_child(stage)
	world = Control.new()
	world.name = "ActivityFloor"
	stage.add_child(world)
	background = ui.mk_pic(Vector2.ZERO, _scenery)
	world.add_child(background)
	foreground = ui.mk_pic(Vector2.ZERO, _actors)
	world.add_child(foreground)
	foreground.z_index = 1
	tools = ui.flow()
	tools.alignment = FlowContainer.ALIGNMENT_CENTER
	layout.add_child(tools)
	stage.resized.connect(_fit)
	ui.enter_location(key, self, notice)
	_fit()


func top(button: Button) -> void:
	head.add_child(button)
	head.move_child(button, head.get_child_count() - 3)


func put(id: String, label: String, callback: Callable, display := "", extra := {}) -> Button:
	var button := Button.new()
	button.name = "Prop_" + id
	button.text = label
	button.accessibility_name = label
	button.clip_text = true
	button.focus_mode = FOCUS_ALL
	# Venue owns mouse and touch gestures. Letting BaseButton also act on
	# the emulated mouse event would double-charge a touchscreen purchase.
	button.mouse_filter = MOUSE_FILTER_IGNORE
	# Labels are painted on the objects themselves, including two-line covers.
	button.add_theme_font_size_override("font_size", 1)
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_focus_color", "font_pressed_color", "font_hover_color", "font_disabled_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	var item := {"id": id, "label": label if display.is_empty() else display, "details": extra,
		"index": objects.size(), "button": button}
	objects.append(item)
	world.add_child(button)
	var drawing = ui.mk_pic(Vector2.ZERO, func(ci):
		Props.draw_object(ci, theme_id, item, button.size, button.has_focus() or _hover == item.index))
	button.add_child(drawing)
	if extra.get("start",false) and not G.reduced_motion():
		# Animate the illustration alone, leaving its hit area still.
		drawing.modulate.a = 0.0
		var arrival: Tween = drawing.create_tween().set_parallel()
		arrival.tween_property(drawing,"modulate:a",1.0,0.18)
		arrival.tween_property(drawing,"position:y",0.0,0.48).from(32.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	drawing.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for signal_name in ["focus_entered", "focus_exited"]:
		button.connect(signal_name, drawing.queue_redraw)
	button.pressed.connect(func():
		if is_visible_in_tree() and not button.disabled and _eating <= 0:
			_select(item)
			callback.call())
	if objects.size() == 1:
		_fit.call_deferred()
	return button


func _fit() -> void:
	if stage.size.x < 1 or stage.size.y < 1:
		return
	_reset()
	_zoom = minf(stage.size.x / WIDTH, stage.size.y / 399.0)
	world.scale = Vector2.ONE * _zoom
	# Keep the glass cabinet and pickup slot together at thumb height on tall screens.
	world.size = Vector2(WIDTH, minf(stage.size.y / _zoom, 485 if theme_id == "vending" else 950))
	world.position = (stage.size - world.size * _zoom) * 0.5
	background.clip_contents = false
	background.size = world.size
	foreground.size = world.size
	if theme_id == "vending":
		for item in objects:
			item.button.position = Vector2(242 + item.index*104, world.size.y*.91 - 282)
			item.button.size = Vector2(97, 159)
			item.button.get_child(0).queue_redraw()
		background.queue_redraw()
		foreground.queue_redraw()
		queue_redraw()
		return
	var count := objects.size()
	_cols = mini(count, 4)
	if count == 5 or count == 6:
		_cols = 3
	if count == 10:
		_cols = 5
	_shelves.clear()
	if count > 0:
		var rows := ceili(float(count) / _cols)
		var left := 216.0 if pet.is_empty() else 258.0
		var space := WIDTH - left - 25.0
		var cell_w := minf(280, space / _cols)
		var cell_h := minf(264, (world.size.y - 56) / rows)
		if objects[0].details.get("start", false):
			cell_w = 355
			cell_h = minf(world.size.y - 60, 346)
		var baseline := world.size.y * 0.91
		var first := baseline - cell_h * rows
		if rows == 1:
			first = minf(first, world.size.y * 0.58 - cell_h * 0.5)
		for r in rows:
			var in_row := mini(_cols, count - r * _cols)
			_shelves.append(first + (r + 1) * cell_h)
			for col in in_row:
				var item: Dictionary = objects[r * _cols + col]
				var button: Button = item.button
				button.position = Vector2(left + (space - in_row * cell_w) * 0.5 + cell_w * col + 4, first + r * cell_h + 2)
				button.size = Vector2(cell_w - 8, cell_h - 6)
				button.get_child(0).queue_redraw()
	background.queue_redraw()
	foreground.queue_redraw()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#fff8eb"))
	var y := stage.position.y + world.position.y + world.size.y * _zoom * 0.77
	draw_rect(Rect2(0, stage.position.y, size.x, y - stage.position.y), Props.wall(theme_id))
	draw_rect(Rect2(0, y, size.x, size.y - y), Props.ground(theme_id))


func _scenery(ci: CanvasItem) -> void:
	Props.scenery(ci, theme_id, world.size, _shelves, 216 if pet.is_empty() else 258, world.position.y / _zoom)


func _token() -> Vector2:
	return Vector2(105, world.size.y * 0.24)


func _draw_pet(ci: CanvasItem, pos: Vector2) -> void:
	Art.draw_pet(ci, pet, Art.xf(pos.x, pos.y, 1.17), {"asleep": pet.get("asleep", false)})
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func _actors(ci: CanvasItem) -> void:
	var floor_y := world.size.y * 0.91
	var scale_factor := clampf(world.size.y / 420.0, 0.99, 1.32)
	if not pet.is_empty():
		_draw_pet(ci,Vector2(187, floor_y+14))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var reach := 0.82 if _drag or _hand > 0 else 0.0
	if _drag and _held >= 0:
		var aim := Vector2(_x, floor_y - 93)
		if theme_id in ["pet_care", "pet_dress_up"]: aim = Vector2(187, floor_y - 38)
		ci.draw_arc(aim, 86 if pet.is_empty() else 63, 0, TAU, 48, Color("#ffdb73") if _recipient(_point) else Color(1, 1, 1, 0.75), 6, true)
	var diner := person
	var chew := 0.0
	if _eating > 0:
		diner = person.duplicate()
		chew = 0 if G.reduced_motion() else sin(PI*clampf((1.0-_eating)*2.0,0,2))
		diner.mouth = "grin" if _eating < .29 else ("tiny" if chew < 0 else "open")
		reach = lerpf(.9,1.73,smoothstep(.98,.73,_eating)) * smoothstep(0,.26,_eating)
	if not person.is_empty():
		Art.draw_char(ci, diner, Art.xf(_x, floor_y + chew*3, scale_factor, _face),
			{"walk": _walk if _x != _goal and not G.reduced_motion() else 0.0, "reach": reach, "push": true})
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _token_enabled and _held != TOKEN:
		Props.coin(ci, _token(), 37)
	if _held == TOKEN:
		Props.coin(ci, _point, 30)
	elif _held >= 0 and _drag:
		Art.ell(ci, _point.x, _point.y + 46, 43, 8, Color(0, 0, 0, 0.12))
		Props.carried(ci, objects[_held], _point)
		if _recipient(_point):
			for i in 5:
				var p := _point + Vector2.from_angle(PI * i / 4.0 + PI) * 57
				Art.star(ci, p.x, p.y, 6, Color("#ffde61"))
	elif _eating > 0 and not G.reduced_motion():
		var mouth := Vector2(_x + _face*9*scale_factor, floor_y - 93*scale_factor)
		var grip := mouth + Vector2(_face*49, 16)*scale_factor
		var k := smoothstep(1.54, .96, _eating)
		var pos := _from.lerp(grip,k) - Vector2(0,44*sin(PI*k))
		if theme_id == "vending":
			var slot := Vector2(498,floor_y-52)
			if k < .46:
				pos = _from.lerp(slot, pow(k/.46,2))
			else:
				pos = slot.lerp(grip,(k-.46)/.54)-Vector2(0,45*sin(PI*(k-.46)/.54))
		if _eating < .96:
			pos = grip.lerp(mouth, smoothstep(.96,.78,_eating) * (.88+.12*chew))
		var radius := 32*scale_factor*smoothstep(.27,.81,_eating)
		if radius > 4: Props._symbol(ci,_toss,pos,radius)
		if _eating < .78:
			for j in 5:
				var a := 1.0-_eating/.78
				var p := mouth + Vector2((j-2)*19*a, 76*a*a - sin(j*2.2)*18*a)
				Art.circ(ci,p.x,p.y,4*(1-a),Color("#e2a043"))
	elif _flight > 0.0:
		var end := Vector2(_x + 27, floor_y - 114 * scale_factor)
		var at := _from.lerp(end, 1.0 - _flight) - Vector2(0, sin(PI * _flight) * 74)
		Props.carried(ci, _toss, at)


func eat() -> void:
	_flight = 0
	_eating = .45 if G.reduced_motion() else 1.54
	if theme_id == "vending": Snd.sfx("vend")
	if G.reduced_motion(): Snd.sfx("bite")
	_goal = _x
	foreground.queue_redraw()


func cancel_toss() -> void:
	_flight = 0
	foreground.queue_redraw()


func _select(item: Dictionary) -> void:
	if item.details.get("locked", false):
		return
	_hand = 0.4
	Snd.sfx("tap")
	if not G.reduced_motion():
		_flight = 1.0
		_toss = item
		_from = item.button.get_rect().get_center()
	foreground.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _eating > 0:
		var before := _eating
		_eating = maxf(0,_eating-delta)
		if before > .78 and _eating <= .78: Snd.sfx("bite")
		foreground.queue_redraw()
		if _eating == 0 and theme_id == "cafe": ui.close()
		return
	if _x == _goal and _hand <= 0 and _flight <= 0:
		return
	if _x != _goal:
		_face = 1 if _goal > _x else -1
		_x = move_toward(_x, _goal, 430 * delta)
		_walk += delta * 15
	_hand = maxf(0, _hand - delta)
	_flight = maxf(0, _flight - delta * 2.4)
	foreground.queue_redraw()


func _hit(at: Vector2) -> int:
	for i in objects.size():
		if objects[i].button.get_rect().has_point(at):
			return i
	return EMPTY


func _recipient(at: Vector2) -> bool:
	var floor_y := world.size.y * 0.91
	if theme_id in ["pet_care", "pet_dress_up"]:
		return at.distance_to(Vector2(187, floor_y - 36)) < 82
	return absf(at.x - _x) < 98 and at.y > floor_y - 270 and at.y < floor_y + 32


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _eating > 0 or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var finger := MOUSE
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger = event.index
	elif not (event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	if _finger != EMPTY and finger != _finger:
		get_viewport().set_input_as_handled()
		return
	var at: Vector2 = world.get_global_transform_with_canvas().affine_inverse() * event.position
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _finger == EMPTY:
			if event is InputEventMouseMotion:
				var hovered := _hit(at)
				if hovered != _hover:
					for i in [_hover, hovered]:
						if i >= 0: objects[i].button.get_child(0).queue_redraw()
					_hover = hovered
			return
		_point = at
		if at.distance_to(_origin) > 12:
			_drag = true
		foreground.queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event.pressed:
		if not Rect2(Vector2.ZERO, world.size).has_point(at):
			return
		_held = _hit(at)
		if _token_enabled and at.distance_to(_token()) < 52:
			_held = TOKEN
		if _held == EMPTY:
			if at.y > world.size.y * 0.91 and pet.is_empty():
				_goal = clampf(at.x, 65, 880)
			elif at.y < world.size.y * 0.65 and at.x < 207:
				_goal = 101
				_face = 1
			return
		_finger = finger
		_point = at
		_origin = at
		_drag = false
		_hand = 0.32
		foreground.queue_redraw()
		get_viewport().set_input_as_handled()
	elif _finger == finger:
		var chosen := _held
		if _held == TOKEN:
			chosen = _hit(at)
		elif _drag or at.distance_to(_origin) > 16:
			chosen = _held if _recipient(at) else EMPTY
		elif _hit(at) != _held:
			chosen = EMPTY
		_reset()
		get_viewport().set_input_as_handled()
		if event.canceled:
			return
		if chosen >= 0 and not objects[chosen].button.disabled:
			objects[chosen].button.pressed.emit()
		elif theme_id == "vending":
			notice.text = "Tap a snack or drag it to your character. %d coins" % G.save.coins
		else:
			notice.text = _hint


func _reset() -> void:
	_finger = EMPTY
	_held = EMPTY
	_drag = false
	if is_instance_valid(foreground):
		foreground.queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_reset()

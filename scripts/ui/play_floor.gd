extends Control
## Full-viewport scene for activities with their own local drawing coordinates.
## Keep the scenery cached. Only the foreground player redraws while walking.

const Art = preload("res://scripts/draw/art.gd")
var label: Label
var actions: HFlowContainer
var footer: HBoxContainer
var stage: Control
var board: Control
var actor: Control
var _outdoors := false
var _size: Vector2
var _x := 0.1
var _goal := 0.1
var _phase := 0.0
var _reach := 0.0
var _face := 1.0
var _spot := Vector2.ZERO
var _point := -1
var _key := ""


func mount(ui, title: String, key: String, picture: Control, dimensions: Vector2, hint: String, player := true) -> void:
	name = "PlayFloor"
	_size = dimensions
	_key = key
	_outdoors = key in ["town_garden", "kite_meadow", "outing_train", "outing_dig", "town_weather"]
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_top = 8
	stack.offset_bottom = -10
	var head = ui.hbox(12)
	head.add_child(Control.new())
	stack.add_child(head)
	head.add_child(ui.mk_lbl(title, 22))
	label = ui.mk_lbl(hint, 17, ui.INK, 284)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(label)
	footer = ui.hbox(6)
	head.add_child(footer)
	head.add_child(Control.new())
	stage = Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	stack.add_child(stage)
	board = picture
	stage.add_child(board)
	board.size = dimensions
	actor = ui.mk_pic(Vector2.ZERO, _draw_player)
	stage.add_child(actor)
	actor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	actor.visible = player
	board.gui_input.connect(_respond)
	stage.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			_step(event.position))
	stage.resized.connect(_fit)
	actions = ui.flow()
	actions.alignment = FlowContainer.ALIGNMENT_CENTER
	stack.add_child(actions)
	# Planting, changing a prop or dressing a pet can rebuild the controls.
	# Continue the same walk when it is still the same location.
	for previous in ui.modal.get_children():
		if previous.get_script() == get_script() and previous.visible and previous._key == key:
			_x = previous._x
			_goal = previous._goal
			_reach = previous._reach
			_spot = previous._spot
			_face = previous._face
	ui.enter_location(key, self, label)
	_fit()


func _fit() -> void:
	var area := stage.size
	if area.x < 1 or area.y < 1:
		return
	var zoom := minf(area.x / _size.x, area.y / _size.y)
	board.scale = Vector2.ONE * zoom
	board.position = (area - _size * zoom) * Vector2(0.5, 0.52)
	actor.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var sky := Color("#cbeaf3") if _outdoors else Color("#ffedce")
	var ground := Color("#96c882") if _outdoors else Color("#dab08e")
	var night := _key in ["outing_camp","star_lookout","outing_space"]
	if night:
		sky = Color("#343b68") if _key=="outing_space" else Color("#434d79")
		ground = Color("#9b9bc0") if _key=="outing_space" else Color("#517d75")
	elif _key=="outing_sea":
		sky = Color("#629bc6")
		ground = Color("#f2d7a4")
	draw_rect(Rect2(Vector2.ZERO, size), sky)
	var y := stage.position.y + board.position.y + board.size.y * board.scale.y * 0.77
	draw_rect(Rect2(0, y, size.x, size.y - y), ground)
	for line in range(int(y), int(size.y), 46):
		Art.line(self, 0, line, size.x, line, ground.darkened(0.08), 2)
	if night:
		for i in 43:
			Art.star(self, (i*221)%int(size.x), 62+fmod(i*113,maxf(1,y-62)), 2+i%4, Color("#fff5b6"))
	elif _key=="outing_sea":
		for i in 32:
			draw_arc(Vector2((i*153)%int(size.x),76+fmod(i*119,maxf(1,y-76))),5+i%9,0,TAU,16,Color("#a6e6ed"),2,true)
	elif _outdoors:
		Art.circ(self, 78, 133, 49, Color("#ffe595"))
		for x in [32, size.x - 32]:
			Art.tree(self, x, y, 1.55)
	else:
		for x in range(55, int(size.x), 110):
			Art.line(self, x, 60, x, y, sky.darkened(0.045), 4)
			Art.star(self, x, 98, 16, Color("#f4c492"))
	Art.rr(self,0,0,size.x,stage.position.y,0,Color("#fff9ed"))


func _respond(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_point = -2 if event.pressed else -1
	elif event is InputEventScreenTouch:
		if _point >= 0 and _point != event.index:
			return
		_point = event.index if event.pressed else -1
	elif not ((event is InputEventScreenDrag and event.index == _point) or (event is InputEventMouseMotion and _point == -2)):
		return
	_step(board.position + event.position * board.scale)


func _step(at: Vector2) -> void:
	_spot = at
	_goal = clampf((at.x + (-70 if at.x > stage.size.x * 0.5 else 70)) / stage.size.x, 0.05, 0.95)
	_reach = 0.46
	actor.queue_redraw()


func _process(dt: float) -> void:
	if not actor.visible or not is_visible_in_tree():
		return
	var dir := Input.get_axis("ui_left", "ui_right")
	if dir:
		_goal = clampf(_x + dir * 0.06, 0.05, 0.95)
	if _x == _goal and _reach <= 0.0:
		return
	if _x != _goal:
		_face = signf(_goal - _x)
		_phase += dt * 14.0
		_x = move_toward(_x, _goal, dt * 1.5)
	else:
		_face = 1 if _spot.x >= _x * stage.size.x else -1
		_reach -= dt
	actor.queue_redraw()


func _draw_player(ci: CanvasItem) -> void:
	if G.me().is_empty():
		return
	var x := _x * stage.size.x
	var y := minf(stage.size.y - 2, board.position.y + _size.y * board.scale.y + (23 if _key == "town_daycare" else 70))
	var walk := _phase if _x != _goal and not G.reduced_motion() else 0.0
	var gesture := clampf(_reach * 4.5, 0, 1)
	var zoom := clampf(board.scale.y * 0.36, 0.59, 0.88)
	if _key == "town_daycare":
		zoom = 0.83
	Art.draw_char(ci, G.me(), Art.xf(x, y, zoom, _face), {"walk": walk, "reach": gesture})
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if gesture > 0 and _x == _goal and not G.reduced_motion():
		for i in 4:
			var at := _spot + Vector2.from_angle(i * PI / 2.0 + 0.4) * (20 + (1.0 - gesture) * 22)
			Art.star(ci, at.x, at.y, 7 * gesture, Color("#ffce58"))

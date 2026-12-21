extends Button
## Keep a native focusable button for keyboard and assistive input. Its
## hitbox doubles as the pickup area for an object on the activity shelf.
const Tools = preload("res://scripts/draw/play_tools.gd")
const Art = preload("res://scripts/draw/art.gd")
var tint: Color
var floor_scene
var ghost: Control
var drop_action: Callable
var holding := false
var start: Vector2


func setup(scene, title: String, color: Color, use: Callable, drop: Callable) -> void:
	floor_scene = scene
	tint = color
	text = title
	drop_action = drop
	clip_text = true
	focus_mode = FOCUS_ALL
	custom_minimum_size = Vector2(87 if scene._key in ["town_weather","town_bakery"] else 108,78)
	add_theme_font_size_override("font_size",1)
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for key in ["font_color","font_focus_color","font_pressed_color","font_hover_color","font_hover_pressed_color","font_disabled_color"]:
		add_theme_color_override(key,Color.TRANSPARENT)
	if use.is_valid():
		pressed.connect(func():
			Snd.sfx("tap")
			use.call())
	floor_scene.stage.resized.connect(_cancel)


func _draw() -> void:
	var x := size.x*0.5
	var active := not disabled and (has_focus() or is_hovered() or is_pressed())
	var raised := 4 if active and not G.reduced_motion() else 0
	if active:
		Art.rr(self,1,0,size.x-2,size.y,16,Color("#ffdf88"))
	Art.ell(self,x,49,28,5,Color("#463c5933"))
	Art.circ(self,x,27,23,tint.lightened(0.42))
	Tools.draw(self,text,Vector2(x,27-raised))
	var caption := text.trim_prefix("Check ").trim_prefix("Offer ")
	caption = caption.left(1).to_upper()+caption.substr(1)
	var fs := 15
	while fs > 11 and Art.txt_w(caption,fs) > size.x-2: fs -= 1
	var short := caption
	while Art.txt_w(short,fs) > size.x-2 and short.length()>1:
		short = short.left(short.length()-2)+"…"
	Art.txt(self,short,x,65,fs,Tools.INK)
	if disabled:
		Art.rr(self,0,0,size.x,size.y,14,Color(1,0.97,0.9,0.62))


func _cancel() -> void:
	holding = false
	if is_instance_valid(ghost):
		ghost.queue_free()
		ghost = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_cancel()


func _gui_input(event: InputEvent) -> void:
	# BaseButton uses the primary mouse stream, including emulated iPad taps.
	if disabled or not drop_action.is_valid(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			start = event.position
			holding = true
		else:
			var deliver: bool = holding and is_instance_valid(ghost) and not event.canceled
			_cancel()
			if not deliver: return
			var at: Vector2 = floor_scene.board.get_global_transform().affine_inverse() * (get_global_transform()*event.position)
			if Rect2(Vector2.ZERO,floor_scene.board.size).has_point(at):
				floor_scene._step(floor_scene.board.position+at*floor_scene.board.scale)
				drop_action.call(self,at)
	elif holding and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if not is_instance_valid(ghost):
			if event.position.distance_to(start)<8: return
			ghost = Control.new()
			ghost.mouse_filter = MOUSE_FILTER_IGNORE
			ghost.z_index = 5
			add_child(ghost)
			ghost.draw.connect(func(): Tools.draw(ghost,text,Vector2.ZERO,1.4))
		ghost.position = event.position-Vector2(0,26)

extends Node2D
## A character, pet or car standing in the world. Only redraws when its pose changes.

const Art = preload("res://scripts/draw/art.gd")
const Canvas = preload("res://scripts/draw/canvas.gd")
const JUMP_SECONDS := 0.62

var kind := "char"   # char | pet | car
var data := {}
var walk := 0.0
var face := 1.0
var hat := ""
var size := 1.0
var playable := false
var jump_height := 0.0
var _reach := 0.0
var _delighted := false
var _reaction: Tween
var _landing := 0.0
var landing_surface := ""
var ear_settle := 0.0
var _turn := 0.0
var _air := 0.0
var _settle := 0.0
var _last_phase := 0.0
var _frame_time := 0.0
var _jump_time := -1.0
var _ground_shadow: Node2D
var seated := false:
	set(value):
		if value != seated:
			seated = value
			queue_redraw()
var asleep := false:
	set(value):
		if asleep != value:
			asleep = value
			queue_redraw()


## The walk is shown in 16 steps per stride: smooth enough to look like walking, and about a
## third of the redrawing of moving the legs on every frame (drawing people is the slow part).
const STEP := TAU / 16.0
const PLAYER_STEP := TAU / 24.0


func _ready() -> void:
	if playable:
		_ground_shadow = Canvas.new()
		_ground_shadow.fn = func(ci): Art.ell(ci, 0, 0, 36, 7, Color(0, 0, 0, 0.16))
		_ground_shadow.show_behind_parent = true
		add_child(_ground_shadow)


func receive_gift() -> void:
	if G.reduced_motion():
		return
	if _reaction != null:
		_reaction.kill()
	_reaction = create_tween()
	_reaction.tween_interval(0.45)
	_reaction.tween_callback(_smile.bind(true))
	_reaction.tween_interval(0.62)
	_reaction.tween_callback(_smile.bind(false))


func _smile(on: bool) -> void:
	_delighted = on
	queue_redraw()


func offer_gift() -> void:
	if G.reduced_motion():
		return
	var tw := create_tween()
	tw.tween_method(_hand, 0.0, 1.0, 0.32).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.18)
	tw.tween_method(_hand, 1.0, 0.0, 0.28).set_trans(Tween.TRANS_SINE)


func _hand(value: float) -> void:
	_reach = value
	queue_redraw()


func jump() -> void:
	if _jump_time < 0.0:
		_jump_time = 0.0
		Snd.tone(365, 0.12, "sine", 0.12)


func reset_jump() -> void:
	_jump_time = -1.0


func place_player(ground: Vector2, dt: float) -> void:
	if _jump_time >= 0.0:
		if _jump_time < JUMP_SECONDS * 0.86 and _jump_time + dt >= JUMP_SECONDS * 0.86 and not G.reduced_motion():
			_landing = 0.21
		_jump_time += dt
		if _jump_time >= JUMP_SECONDS:
			reset_jump()
	if _landing > 0.0:
		_landing = maxf(0.0, _landing - dt)
		queue_redraw()
	jump_height = 0.0
	var stretch := 0.0
	if _jump_time >= 0.0:
		var phase := _jump_time / JUMP_SECONDS
		var air := clampf((phase - 0.10) / 0.76, 0.0, 1.0)
		var rise := 4.0 * air * (1.0 - air)
		jump_height = rise * (32.0 if G.reduced_motion() else 78.0)
		if not G.reduced_motion():
			var bend := sin(PI * clampf(phase / 0.10, 0.0, 1.0))
			var landing := sin(PI * clampf((phase - 0.86) / 0.14, 0.0, 1.0))
			stretch = 0.045 * rise - 0.11 * maxf(bend, landing)
	scale = Vector2(1.0 - stretch * 0.7, 1.0 + stretch)
	_frame_time = dt
	var air_pose := 0.0 if G.reduced_motion() else snappedf(jump_height / 78.0, 0.1)
	if air_pose != _air:
		_air = air_pose
		queue_redraw()
	position = ground - Vector2(0.0, jump_height)
	_ground_shadow.position.y = jump_height / scale.y
	_ground_shadow.scale = Vector2.ONE / scale
	_ground_shadow.modulate.a = 1.0 - jump_height * 0.005


func pose(w: float, f: float) -> void:
	if playable:
		# A short glance anticipates the change of pose without delaying movement.
		if f != face and w != 0 and not G.reduced_motion():
			_turn = 0.055
		elif _turn > 0.0:
			_turn = maxf(0.0, _turn - _frame_time)
			if _turn == 0.0:
				queue_redraw()
		if w != 0:
			_last_phase = asin(sin(w))
			_settle = 0.12
		elif _settle > 0 and not G.reduced_motion():
			_settle = maxf(0, _settle - _frame_time)
			w = _last_phase * smoothstep(0.0, 0.12, _settle)
	var step := PLAYER_STEP if playable else STEP
	w = roundf(w / step) * step
	if w != walk or f != face:
		walk = w
		face = f
		queue_redraw()


func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	if data.is_empty():
		return
	var base = Transform2D(Vector2(size * (-face if _turn > 0 else face), 0), Vector2(0, size), Vector2.ZERO)
	match kind:
		"char":
			if _landing > 0.0:
				var phase := 1.0 - _landing / 0.21
				for side in [-1, 1]:
					var x: float = side * (24 + 23 * phase)
					var up := sin(phase * PI)
					if landing_surface == "water":
						Art.ell(self, x, -5 - up * 18, 3, 5, Color(0.65, 0.94, 1, 1.0 - phase))
						Art.ell(self, x + 9 * side, -3 - up * 9, 2, 3, Color(0.85, 1, 1, 1.0 - phase))
					elif landing_surface == "leaves":
						draw_set_transform(Vector2(x, -6 - up * 14), side * phase * PI)
						Art.ell(self, 0, 0, 7, 3.2, Color(0.34, 0.68, 0.34, 1.0 - phase))
						draw_set_transform(Vector2.ZERO)
					else:
						Art.ell(self, x, -5.0 - up * 9.0, 8 * phase, 3, Color(1, 0.95, 0.77, 0.75 * (1.0 - phase)))
			var look := data
			if _delighted:
				look = data.duplicate()
				look.eyes = "sparkle"
				look.mouth = "smile"
			Art.draw_char(self, look, base, {"walk": walk, "glance": -6.0 if _turn > 0 else 0.0, "jump": _air, "reach": _reach, "hat": hat, "seated": seated, "shadow": not playable})
		"pet":
			Art.draw_pet(self, data, base, {"walk": walk, "asleep": asleep, "ears": ear_settle})
		"car":
			if data.get("custom",false):
				preload("res://scripts/draw/motor_art.gd").town(self,base,0)
			else:
				Art.draw_car(self, data, base)

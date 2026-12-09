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


func jump() -> void:
	if _jump_time < 0.0:
		_jump_time = 0.0
		Snd.tone(365, 0.12, "sine", 0.12)


func reset_jump() -> void:
	_jump_time = -1.0


func place_player(ground: Vector2, dt: float) -> void:
	if _jump_time >= 0.0:
		_jump_time += dt
		if _jump_time >= JUMP_SECONDS:
			reset_jump()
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
	position = ground - Vector2(0.0, jump_height)
	_ground_shadow.position.y = jump_height / scale.y
	_ground_shadow.scale = Vector2.ONE / scale
	_ground_shadow.modulate.a = 1.0 - jump_height * 0.005


func pose(w: float, f: float) -> void:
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
	var base = Transform2D(Vector2(size * face, 0), Vector2(0, size), Vector2.ZERO)
	match kind:
		"char":
			Art.draw_char(self, data, base, {"walk": walk, "hat": hat, "seated": seated, "shadow": not playable})
		"pet":
			Art.draw_pet(self, data, base, {"walk": walk, "asleep": asleep})
		"car":
			Art.draw_car(self, data, base)

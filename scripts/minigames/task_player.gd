extends RefCounted
## One character and one active hand for a solo round. Each game owns its
## rules and scoring. The playfield maps gestures to those same rules.
const Art = preload("res://scripts/draw/art.gd")
const INK := Color("#30344f")
const PAPER := Color("#fffaf0")
const GOLD := Color("#ffd659")
const NO_HAND := -1
const MOUSE := -2
const EMPTY := -1

var g
var id: String
var look: Dictionary
var feet: Vector2
var goal: Vector2
var face := 1.0
var stride := 0.0
var size := 0.76
var hand := NO_HAND
var held := EMPTY
var origin: Vector2
var point: Vector2
var dragging := false
var reach := 0.0
var sparkle := 0.0
var landing: Vector2
var tip := ""
var speed := 690.0
var aim := 0.0
var walking := false


func setup(game, key: String) -> void:
	g = game
	id = key
	look = G.in_uniform(id)
	reset_position()


func reset_position() -> void:
	stand(Vector2(g.cx() - 365, 502))


func stand(at: Vector2) -> void:
	feet = at
	goal = at
	aim = g.cx()


func go(at: Vector2, facing_x: float) -> void:
	goal = Vector2(clampf(at.x, 45, g.vw - 45), at.y)
	aim = facing_x


func carry_at() -> Vector2:
	return feet + Vector2(face * 65, -72) * size


func action(at: Vector2, success: bool) -> void:
	reach = 0.42
	if success:
		landing = at
		sparkle = 0.44


func tick(dt: float) -> void:
	if hand == NO_HAND:
		var dir := Input.get_axis("ui_left", "ui_right")
		if dir != 0.0:
			go(feet + Vector2(dir * 315 * dt, 0), feet.x + dir * 80)
	var delta := goal - feet
	walking = delta.length_squared() > 1
	face = -1.0 if (delta.x < 0 if absf(delta.x) > 3 else aim < feet.x) else 1.0
	var previous := feet
	feet = feet.move_toward(goal, speed * dt)
	stride += feet.distance_to(previous) * 0.046 / size
	if not walking:
		stride = 0
	reach = maxf(0, reach - dt)
	sparkle = maxf(0, sparkle - dt)


func actor(ci: CanvasItem, carrying := false) -> void:
	var stretch := 0.88 if carrying or dragging else minf(0.9, reach * 5)
	var phase := 0.0 if G.reduced_motion() else stride
	var cheer := 0.0
	if sparkle > 0 and not walking and not carrying and not G.reduced_motion():
		cheer = sin(PI*sparkle/0.44)
	Art.draw_char(ci, look, Art.xf(feet.x, feet.y-cheer*10*size, size, face),
		{"walk": phase, "reach": stretch, "jump": cheer, "push": true})


func effects(ci: CanvasItem) -> void:
	if sparkle > 0 and not G.reduced_motion():
		var k := sparkle / 0.44
		for i in 6:
			var p := landing + Vector2.from_angle(i * TAU / 6.0 - 0.3) * (76 - 36 * k)
			Art.star(ci, p.x, p.y, 10 * k, GOLD, 4)


func cancel() -> void:
	hand = NO_HAND
	held = EMPTY
	dragging = false


func press(finger: int, at: Vector2) -> void:
	if hand != NO_HAND:
		return
	hand = finger
	origin = at
	point = at
	dragging = false
	held = pick(at)
	approach(at)


func motion(finger: int, at: Vector2) -> void:
	if finger != hand:
		return
	point = at
	dragging = dragging or origin.distance_to(at) > 10
	if dragging:
		approach(at)


func release(finger: int, at: Vector2) -> void:
	if finger != hand:
		return
	motion(finger, at)
	if at.x >= 0 and at.x <= g.vw and at.y >= 64 and at.y <= 540:
		use(at)
	cancel()


func pick(_at: Vector2) -> int:
	return EMPTY


func approach(at: Vector2) -> void:
	go(Vector2(at.x - 58, feet.y), at.x)


func use(at: Vector2) -> void:
	if not dragging:
		tap(at)


func tap(at: Vector2) -> void:
	var before: int = g.score
	g.down(at.x, at.y)
	g.up()
	action(at, g.score > before)


func draw(ci: CanvasItem) -> void:
	actor(ci)
	effects(ci)


static func center(r: Dictionary) -> Vector2:
	return Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5)


static func hit(r: Dictionary, at: Vector2) -> bool:
	return Art.hit(r, at.x, at.y)


static func ring(ci: CanvasItem, p: Vector2, r: float, ready: bool) -> void:
	ci.draw_arc(p, r, 0, TAU, 44, Color("#4bac78") if ready else GOLD, 5, true)


static func wood(ci: CanvasItem, y: float, w: float, base: Color) -> void:
	ci.draw_rect(Rect2(-200, y, w + 400, 1800), base)
	for row in 6:
		var top := y + row * 42
		Art.line(ci, 0, top, w, top, base.darkened(0.09), 2)
		for x in range(74 if row % 2 else 165, int(w), 224):
			Art.line(ci, x, top, x, top + 42, base.darkened(0.09), 2)

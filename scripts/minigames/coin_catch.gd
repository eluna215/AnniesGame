extends "res://scripts/minigames/task_player.gd"
## One target per wave. The label stays put until every coin passes the rim.
const RIM := 352.0
const WIDTH := 53.0
const ARM := 82.0
const CATCH_DURATION := 0.36
var caught := 0
var accepted := false
var remaining := 0.0
var offset := 0.0


func reset_position() -> void:
	remaining = 0.0
	size = .69
	speed = 850
	stand(Vector2(g.cx()+ARM, 512))
	tip = "Slide the jar or tap a lane to catch the matching coin"


func go(at: Vector2, facing_x: float) -> void:
	super.go(Vector2(clampf(at.x-ARM, g.cx()-328, g.cx()+328)+ARM, 512), facing_x)


func approach(at: Vector2) -> void:
	go(at+Vector2(ARM,0), at.x)


func use(at: Vector2) -> void:
	approach(at)


func tick(dt: float) -> void:
	super.tick(dt)
	face = -1
	remaining = maxf(0.0, remaining-dt)
	# Keep the old coin while catch_at starts the next wave.
	if g.height >= RIM:
		var result: Dictionary = g.catch_at(feet.x-ARM-g.cx(), RIM, WIDTH)
		if not result.is_empty():
			caught = result.value
			accepted = result.accepted
			offset = result.offset
			remaining = CATCH_DURATION
			action(Vector2(feet.x-ARM, RIM), accepted)


func draw(ci: CanvasItem) -> void:
	g.bg(ci, Color("#bfdfdb"))
	for i in range(-2,3):
		var x: float = g.cx() + i*154
		Art.rr(ci,x-69,104,138,302,22,Color(1,1,1,.29))
		Art.rr(ci,x-64,99,128,27,11,Color("#4d7b83"))
		Art.rr(ci,x-55,105,110,13,6,INK)
	wood(ci, 440, g.vw, Color("#dcad80"))
	var k := 1.0 if G.reduced_motion() else 1.0-remaining/CATCH_DURATION
	var label: int = caught if accepted and k < 0.65 else g.target
	Art.rr(ci,g.cx()-180,68,360,39,16,PAPER)
	Art.txt(ci,"Catch coins marked " + str(label),g.cx(),87,21,INK)
	actor(ci,true)
	var x := feet.x-ARM
	if k < 1:
		var squash := 0.11*sin(TAU*k)*(1-k)
		var scale := Vector2(1+squash, 1-squash)
		var base := Vector2(x, RIM+105)
		ci.draw_set_transform(base-base*scale, 0, scale)
	Art.rr(ci,x-50,RIM+6,100,99,22,Color("#5097a3"))
	Art.rr(ci,x-45,RIM+7,90,91,19,Color("#e5faf9"))
	Art.rr(ci,x-38,RIM+18,7,50,3,Color.WHITE)
	if k < 1 and accepted:
		g.coin(ci, caught, x+offset*(1-k)*(1-k), RIM+36*k, 27*(1-k)+2)
	Art.rr(ci,x-56,RIM-5,112,17,7,Color("#487882"))
	Art.rr(ci,x-49,RIM-3,98,9,4,INK)
	g.coin(ci, label, x, RIM+52, 32)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if k < 1 and not accepted:
		g.coin(ci, caught, x+offset-87*k, RIM-67*sin(PI*k)+65*k*k, 27*(1-k*k)+1)
	# Reveal the next wave with its label during the existing pause.
	if k < 0.65: return
	for drop in g.drops:
		if not drop.gone:
			g.coin(ci,drop.value,g.cx()+drop.x,g.height,27)
	effects(ci)

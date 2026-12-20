extends "res://scripts/minigames/task_player.gd"
## One target per wave. The label stays put until every coin passes the rim.
const RIM := 352.0
const WIDTH := 53.0
const ARM := 82.0


func reset_position() -> void:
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
	var before: int = g.score
	face = -1
	g.catch_at(feet.x - ARM - g.cx(), RIM, WIDTH)
	if before < g.score: action(Vector2(feet.x-ARM,RIM),true)


func draw(ci: CanvasItem) -> void:
	g.bg(ci, Color("#bfdfdb"))
	for i in range(-2,3):
		var x: float = g.cx() + i*154
		Art.rr(ci,x-69,104,138,302,22,Color(1,1,1,.29))
		Art.rr(ci,x-64,99,128,27,11,Color("#4d7b83"))
		Art.rr(ci,x-55,105,110,13,6,INK)
	wood(ci, 440, g.vw, Color("#dcad80"))
	Art.rr(ci,g.cx()-180,68,360,39,16,PAPER)
	Art.txt(ci,"Catch coins marked " + str(g.target),g.cx(),87,21,INK)
	actor(ci,true)
	var x := feet.x-ARM
	Art.rr(ci,x-50,RIM+6,100,99,22,Color("#5097a3"))
	Art.rr(ci,x-45,RIM+7,90,91,19,Color("#e5faf9"))
	Art.rr(ci,x-38,RIM+18,7,50,3,Color.WHITE)
	Art.rr(ci,x-56,RIM-5,112,17,7,Color("#487882"))
	Art.rr(ci,x-49,RIM-3,98,9,4,INK)
	g.coin(ci,g.target,x,RIM+52,32)
	for drop in g.drops:
		if not drop.gone:
			g.coin(ci,drop.value,g.cx()+drop.x,g.height,27)
	effects(ci)

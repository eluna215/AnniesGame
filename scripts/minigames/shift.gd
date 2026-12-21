extends "res://scripts/minigames/games.gd".Game
## Common stage and short walk/reach animations for the three shop shifts.
const A = preload("res://scripts/draw/art.gd")
const INK := Color("#38415f")
const WHITE := Color("#fff8e6")
const GOLD := Color("#ffbf43")
const TEAL := Color("#278681")
const RED := Color("#e55165")
const BLUE := Color("#65b8ef")
var feet := Vector2.ZERO
var goal := Vector2.ZERO
var face := 1.0
var step := 0.0
var hand := 0.0
var cheer := 0.0
var pointer := Vector2.ZERO
var grab := -1


func start_shift(place: String, rules: String, x: float, y: float) -> void:
	title = place
	how = rules
	feet = Vector2(x,y)
	goal = feet
	pay = 6
	no_timer = true


func walk_to(at: Vector2, stand_y: float) -> void:
	goal = Vector2(clampf(at.x, cx()-377,cx()+377),stand_y)
	hand = .55


func update(dt: float) -> void:
	cheer = maxf(0,cheer-dt)
	if feet.distance_to(goal)>1:
		face = -1 if goal.x<feet.x else 1
		feet = feet.move_toward(goal,dt*755)
		step += dt*15
	else:
		step = 0
		hand = maxf(0,hand-dt)


func worker(ci: CanvasItem, k: float) -> void:
	var hop := sin(cheer*PI) if cheer>0 and not G.reduced_motion() else 0.0
	A.draw_char(ci,G.me(),A.xf(feet.x,feet.y-10*hop,k,face),{"walk":0 if G.reduced_motion() else step,"reach":minf(1,hand*4),"jump":hop})
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func room(ci: CanvasItem, wall: Color, floor_color: Color) -> void:
	bg(ci,wall)
	for x in range(15,int(vw),76): A.line(ci,x,-650,x,295,wall.darkened(.05),4)
	ci.draw_rect(Rect2(-250,288,vw+500,1600),floor_color)
	A.rr(ci,-200,275,vw+400,16,4,WHITE)
	for y in range(316,1200,54): A.line(ci,0,y,vw,y,floor_color.darkened(.09),2)
	for side in [-1,1]:
		var x: float = cx()+side*354
		A.rr(ci,x-83,122,166,125,18,WHITE)
		A.rr(ci,x-74,131,148,107,13,Color("#94dcfa"))
		A.circ(ci,x+28,161,18,GOLD)
		A.ell(ci,x-28,163,32,12,Color.WHITE)
		A.ell(ci,x,229,71,8,Color("#7dcb89"))
		A.line(ci,x,124,x,246,WHITE,7)
		A.rr(ci,x-94,239,188,13,5,Color("#ad7048"))


func banner(ci: CanvasItem, hint: String, progress: String) -> void:
	A.rr(ci,cx()-405,71,810,46,20,WHITE)
	A.rr(ci,cx()+207,75,194,38,18,TEAL)
	A.txt(ci,hint,cx()-94,94,19,INK)
	A.txt(ci,progress,cx()+304,94,18,Color.WHITE)


func reward(at: Vector2) -> void:
	cheer = 1
	good(at.x,at.y,"recipe_ready")
	motion.play(&"ink",at,GOLD)


func cancel_touch() -> void:
	grab = -1


func press(at: Vector2) -> void:
	pointer = at


func drag(at: Vector2) -> void:
	pointer = at


func drop(_at: Vector2) -> void:
	pass

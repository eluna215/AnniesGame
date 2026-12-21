extends RefCounted
## A picture hunt. The card, the dragged treasure and its twin in the landscape
## all use the same drawing, with no marker behind the hidden one.
const A = preload("res://scripts/draw/art.gd")
const Park = preload("res://scripts/draw/park_art.gd")
const PALETTE := [Color("#f75d51"), Color("#ffc636"), Color("#8970d1"), Color("#229dae")]
const INK := Color("#533843")
const WHITE := Color("#fff9da")
const LEAF := Color("#308955")
const TYPES := 12


static func landscape(ci: CanvasItem, x: float, page: int) -> void:
	Park.clearing(ci,135,552)
	var side := -1 if page%2 else 1
	var lake := x+side*215
	var rug := x-side*185
	A.ell(ci,lake,366,218,124,Color("#82bc69"))
	A.ell(ci,lake,362,208,115,Color("#fff0b4"))
	A.ell(ci,lake,359,201,107,Color("#5bbad3"))
	A.ell(ci,lake,365,191,97,Color("#7dd4d4"))
	for i in 13:
		var p := Vector2(lake+sin(i*4.8)*134,360+cos(i*2.8)*64)
		A.rr(ci,p.x-32,p.y,67,4,2,Color("#ade9dd"))
		if i%2:
			A.ell(ci,p.x,p.y-6,29,13,Color("#4ab47a"))
			A.ell(ci,p.x,p.y-11,23,9,Color("#8edb68"))
			Park.flower(ci,p+Vector2(7,-18),9,WHITE)
	A.rr(ci,rug-149,280,298,159,16,Color("#bb8d61"))
	A.rr(ci,rug-149,275,298,159,15,Color("#ffdfac"))
	for j in 5:
		for i in 10:
			if (j+i)%2: A.rr(ci,rug-141+i*28,283+j*28,28,28,3,Color("#ffac8f"))
	ci.draw_arc(Vector2(rug-61,265),39,PI,TAU,18,Park.WOOD,8,true)
	A.rr(ci,rug-121,251,120,56,15,Color("#a75f40"))
	for j in 4: A.rr(ci,rug-118,254+j*12,114,8,3,Color("#eb9f51"))
	for i in 15:
		var p := Vector2(x+(i-7)*68,179+sin(i*2.8)*17)
		A.ell(ci,p.x,p.y,57,37,Color("#4ca26b"))
		A.ell(ci,p.x,p.y-11,49,35,Color("#7cc35a"))
		for j in 4:
			A.ell(ci,p.x-33+j*21,p.y-20+(j%2)*11,6,10,Color("#a9dc66"))
	for i in 11:
		var p := Vector2(x-415+i*82,475+sin(i*3.7)*20)
		for j in 5:
			Park.bar(ci,p+Vector2(0,12),p+Vector2(j*15-30,-12-(j%2)*17),12,LEAF if j%2 else Color("#72b257"))
		Park.flower(ci,p+Vector2(21,-28),12,WHITE if i%2 else Color("#ff9a79"))
	for i in 43:
		var p := Vector2(x-402+(i*211)%820,201+(i*119)%291)
		A.ell(ci,p.x,p.y,7,4,Color("#fff6bc"))
		A.ell(ci,p.x+7,p.y-4,5,3,Color("#f7aa53"))


static func draw(ci: CanvasItem, id: int, p: Vector2, k: float, tilt := 0.0) -> void:
	ci.draw_set_transform(p,tilt,Vector2.ONE*k)
	var col: Color = PALETTE[id/TYPES]
	var dark := col.darkened(0.30)
	match id%TYPES:
		0: # oak leaf
			for i in 3:
				A.ell(ci,i*7-6,4-i*7,12,11,col)
			Park.bar(ci,Vector2(-14,15),Vector2(11,-12),3,dark)
			A.line(ci,-2,2,-8,-5,dark,2)
		1: # starfish
			A.star(ci,0,2,23,dark)
			A.star(ci,0,-1,21,col)
			for i in 5: ci.draw_circle(Vector2.UP.rotated(TAU*i/5)*8,2,WHITE)
		2: # scallop
			for i in range(-2,3):
				Park.bar(ci,Vector2(0,12),Vector2(0,12)+Vector2.UP.rotated(i*0.32)*25,11,dark)
			for i in range(-2,3):
				Park.bar(ci,Vector2(0,12),Vector2(0,12)+Vector2.UP.rotated(i*0.32)*24,8,col if i%2 else col.lightened(.35))
			A.rr(ci,-9,11,18,6,3,WHITE)
		3: # mushroom
			A.rr(ci,-8,-4,16,22,7,WHITE)
			A.ell(ci,0,1,20,6,dark)
			A.dome(ci,0,0,20,col)
			for x in [-9,1,10]: A.circ(ci,x,-7 if x!=1 else -15,3.6,WHITE)
		4: # apple
			Park.bar(ci,Vector2(0,-8),Vector2(5,-19),4,INK)
			A.ell(ci,-6,-15,8,4,LEAF)
			for x in [-6,6]: A.ell(ci,x,3,12,15,col)
			A.ell(ci,-10,-3,3,5,WHITE)
		5: # butterfly
			for s in [-1,1]:
				A.ell(ci,11*s,-7,11,12,col)
				A.circ(ci,9*s,9,8,dark)
				A.circ(ci,13*s,-9,5,WHITE)
				A.line(ci,0,-3,6*s,-17,INK,2)
			A.ell(ci,0,1,4,14,INK)
		6: # beetle
			A.circ(ci,0,-10,10,INK)
			A.ell(ci,0,3,16,16,col)
			A.line(ci,0,-11,0,17,INK,2)
			for x in [-7,7]:
				A.circ(ci,x,-2,3.5,INK)
				A.circ(ci,x,9,3,INK)
		7: # key
			ci.draw_arc(Vector2(7,-7),10,0,TAU,20,dark,8,true)
			ci.draw_arc(Vector2(7,-8),10,0,TAU,20,col,6,true)
			Park.bar(ci,Vector2.ZERO,Vector2(-15,15),7,col)
			A.line(ci,-11,12,-5,18,dark,5)
		8: # daisy
			Park.flower(ci,Vector2.ZERO,20,col)
			A.circ(ci,0,0,7,WHITE)
		9: # snail
			A.rr(ci,-18,8,38,9,4,INK)
			A.line(ci,15,10,17,-6,INK,5)
			A.circ(ci,17,-6,4,WHITE)
			A.circ(ci,-3,0,15,col)
			ci.draw_arc(Vector2(-3,0),8,0,PI*1.75,16,dark,4,true)
		10: # bird
			A.polyf(ci,[-6,7,-22,-6,-21,8],dark)
			A.ell(ci,0,4,15,12,col)
			A.circ(ci,8,-6,11,col)
			A.ell(ci,-4,5,9,5,dark)
			A.circ(ci,10,-8,3,INK)
			A.polyf(ci,[17,-7,25,-4,17,-1],Park.GOLD)
		11: # wrapped sweet
			for s in [-1,1]:
				A.polyf(ci,[s*10,1,s*22,-10,s*22,9],dark)
			A.circ(ci,0,0,13,col)
			A.line(ci,-5,-10,3,11,WHITE,5)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

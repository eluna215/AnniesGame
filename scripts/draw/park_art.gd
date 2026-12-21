extends RefCounted
## The clearing, play equipment and picture hunt use the same park palette.
const A = preload("res://scripts/draw/art.gd")
const TEAL := Color("#238c91")
const DARK := Color("#226372")
const PALE := Color("#80d8c6")
const CORAL := Color("#f15a53")
const GOLD := Color("#ffbe38")
const WOOD := Color("#bc6940")
const LIGHT := Color("#fff4bc")


static func bar(ci: CanvasItem, p: Vector2, q: Vector2, w: float, col: Color) -> void:
	ci.draw_line(p, q, col, w, true)
	ci.draw_circle(p, w/2, col)
	ci.draw_circle(q, w/2, col)


static func flower(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	for i in 5:
		ci.draw_circle(p+Vector2.from_angle(i*TAU/5)*r*0.58, r*0.49, col)
	ci.draw_circle(p, r*0.42, Color("#f3a238"))


static func tree(ci: CanvasItem, x: float, y: float, k: float) -> void:
	ci.draw_set_transform(Vector2(x,y),0,Vector2.ONE*k)
	A.ell(ci,0,0,95,14,Color("#7cbb6b"))
	A.rr(ci,-18,-137,36,138,10,Color("#a15e41"))
	bar(ci, Vector2(3,-74), Vector2(51,-127), 17, Color("#a15e41"))
	bar(ci, Vector2(-9,-11), Vector2(-9,-106), 8, Color("#d48b50"))
	for i in 3:
		var p := Vector2((i-1)*46,-151-51*(i%2))
		ci.draw_circle(p,62,Color("#36936a"))
		ci.draw_circle(p+Vector2(0,-12),59,Color("#61b969"))
		ci.draw_circle(p+Vector2(-9,-27),46,Color("#8ed361"))
		for j in 3:
			A.ell(ci,p.x-36+j*13,p.y-46+sin(j*4)*9,5,8,Color("#baeb74"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func clearing(ci: CanvasItem, horizon: float, bottom: float) -> void:
	ci.draw_rect(Rect2(-900,-600,2800,bottom+1800),Color("#92daf5"))
	for i in 16:
		var k := i/16.0
		ci.draw_rect(Rect2(-800,k*horizon,2560,horizon/16+1),Color("#92daf5").lerp(Color("#fff4d5"),k))
	A.circ(ci,762,horizon*0.37,64,Color(1,0.98,0.78,0.42))
	A.circ(ci,762,horizon*0.37,48,Color("#ffe584"))
	for i in 6:
		var x := i*311-304
		var y := horizon*(0.35+(i%3)*0.12)
		A.rr(ci,x-78,y,156,26,13,Color("#fffdf1"))
		A.circ(ci,x-29,y,24,Color("#fffdf1"))
		A.circ(ci,x+12,y-8,34,Color("#fffdf1"))
	for i in 9:
		A.ell(ci,-400+i*216,horizon+29,205,96+sin(i*5)*41,Color("#82c9a7") if i%2 else Color("#a1d790"))
	ci.draw_rect(Rect2(-800,horizon,2560,bottom+900),Color("#a9df78"))
	for i in range(-10,37):
		var x := i*34
		A.rr(ci,x-12,horizon-37+sin(i*0.23)*9,27,73,10,Color("#edb57e"))
		A.rr(ci,x-12,horizon-37+sin(i*0.23)*9,22,67,9,Color("#ffda9b"))
	for y in [horizon-8,horizon+21]:
		A.rr(ci,-500,y,2000,9,3,Color("#c98953"))
	for i in range(-6,29):
		A.circ(ci,i*46,horizon+42,28+(i*13)%16,Color("#70bd65"))
		A.circ(ci,i*46+8,horizon+50,27,Color("#99d86b"))
	ci.draw_rect(Rect2(-550,horizon+55,2060,bottom+650),Color("#afe177"))
	tree(ci,18,horizon+38,1.14)
	tree(ci,917,horizon+37,1.27)
	tree(ci,813,horizon+60,0.74)
	for i in 98:
		var x := float((i*179)%1140)-90
		var y := horizon+66+fposmod(i*79.13,bottom-horizon-65)
		A.ell(ci,x,y,5+i%4,2.5,Color("#8bcb6b") if i%3 else Color("#cfec87"))
		if i%8 == 0: flower(ci,Vector2(x,y),6,Color("#fffbed"))
	for i in 28:
		var x := i*49-160
		var y := bottom+16-absf(x-480)*0.041+14*sin(i*3.6)
		A.circ(ci,x,y,39,Color("#439970"))
		A.circ(ci,x-8,y-10,30,Color("#70ba60"))
		if i%2: flower(ci,Vector2(x,y-23),10,LIGHT if i%3 else Color("#ff9b86"))


static func swing(ci: CanvasItem) -> void:
	A.ell(ci,0,5,138,20,Color("#82c561"))
	for sign_x in [-1,1]:
		for leg in [54,116]:
			var p := Vector2(leg*sign_x, 0 if leg == 116 else -19)
			var top := Vector2(82*sign_x,-192)
			bar(ci,p,top,16,DARK)
			bar(ci,p+Vector2(-2,-2),top-Vector2(2,0),10,TEAL)
			A.rr(ci,p.x-12,p.y-7,24,14,6,GOLD)
	bar(ci, Vector2(-95,-194),Vector2(95,-194),22,DARK)
	bar(ci, Vector2(-95,-198),Vector2(95,-198),12,TEAL)
	for i in range(-4,5):
		A.rr(ci,21*i-11,-220,22,32,10,LIGHT if i%2 else CORAL)
	A.rr(ci,-96,-224,192,16,7,CORAL)
	for x in [-83,83]:
		A.circ(ci,x,-191,9,WOOD)
		A.circ(ci,x,-193,6,GOLD)


static func tower(ci: CanvasItem) -> void:
	A.ell(ci,87,0,204,23,Color("#82c561"))
	for x in [-45,45]:
		A.rr(ci,x-8,-185,16,185,7,DARK)
		A.rr(ci,x-6,-185,8,185,4,TEAL)
		A.rr(ci,x-12,-10,24,15,5,CORAL)
	for i in 6:
		var y := -14-i*21
		bar(ci,Vector2(-84-y*0.32,y),Vector2(-39-y*0.32,y),9,WOOD)
		bar(ci,Vector2(-84-y*0.32,y-2),Vector2(-39-y*0.32,y-2),5,Color("#f4ad5a"))
	bar(ci,Vector2(-89,0),Vector2(-48,-132),12,TEAL)
	bar(ci,Vector2(-42,0),Vector2(-2,-132),12,TEAL)
	for x in [-39,-20,0,20,39]:
		A.rr(ci,x-7,-185,14,55,6,PALE)
	A.rr(ci,-61,-137,123,21,8,WOOD)
	A.rr(ci,-61,-140,123,13,6,GOLD)
	A.polyf(ci,[-69,-191,0,-247,69,-191],Color("#c84648"))
	A.polyf(ci,[-69,-194,0,-247,30,-194],Color("#ff7961"))
	A.rr(ci,-72,-198,144,16,8,CORAL)
	A.star(ci,0,-213,14,LIGHT)
	bar(ci,Vector2(0,-242),Vector2(0,-272),5,WOOD)
	A.polyf(ci,[1,-272,43,-265,32,-253,1,-251],TEAL)
	# A rounded chute with a shaded lip and two rails.
	var path := PackedVector2Array()
	for i in 37: path.append(chute(i/36.0))
	for layer in [[54,Color("#d57430")],[46,Color("#ffaf25")],[30,Color("#ffdc63")],[17,Color("#ffec99")]]:
		var width: int = layer[0]
		ci.draw_polyline(path,layer[1],width,true)
		for tip in [path[0],path[-1]]: ci.draw_circle(tip,width*0.5,layer[1])


static func chute(k: float) -> Vector2:
	return Vector2(35,-138).bezier_interpolate(Vector2(149,-139),Vector2(106,-12),Vector2(250,-12),k)


static func sand(ci: CanvasItem) -> void:
	A.ell(ci,0,17,157,46,Color("#88c460"))
	A.rr(ci,-148,-44,296,92,27,Color("#a15640"))
	A.rr(ci,-148,-51,296,88,26,Color("#e48346"))
	A.rr(ci,-135,-40,270,66,23,Color("#ffcf72"))
	A.ell(ci,8,-12,118,33,Color("#ffe59b"))
	for i in 23:
		A.circ(ci,(i*97)%224-110,(i*13)%44-29,2+i%2,Color("#e7b459"))
	for i in [-1,1]:
		A.rr(ci,i*120-27,21,54,26,7,TEAL)
		A.circ(ci,i*120,32,5,PALE)
	A.rr(ci,-127,-32,41,43,9,CORAL)
	A.rr(ci,-132,-36,51,10,5,Color("#fa8966"))
	ci.draw_arc(Vector2(-106,-30),20,PI,TAU,18,LIGHT,4,true)
	bar(ci,Vector2(-99,-39),Vector2(-77,-81),6,DARK)
	ci.draw_arc(Vector2(-74,-85),9,0,TAU,14,GOLD,5,true)


static func castle(ci: CanvasItem, count: int, rise: float) -> void:
	for i in count:
		var x: int = [-25,71,23][i]
		var height := (88.0 if i==2 else 58.0)*(rise if i==count-1 else 1.0)
		var y := 5-height
		A.rr(ci,x-22,y,47,height+8,7,Color("#d78f3d"))
		A.rr(ci,x-22,y,37,height+6,6,Color("#f6b74c"))
		A.rr(ci,x-10,y+height*0.48,20,height*0.53,8,Color("#a66436"))
		for j in 3:
			A.rr(ci,x-25+j*19,y-7,13,14,2,Color("#ffe18b"))
		if i == 2:
			bar(ci,Vector2(x,y),Vector2(x,y-35),4,WOOD)
			A.polyf(ci,[x,y-35,x+30,y-29,x,y-20],CORAL)


static func bubble(ci: CanvasItem, p: Vector2, r: float) -> void:
	ci.draw_circle(p,r,Color(0.71,0.96,1,0.39))
	ci.draw_arc(p,r,0,TAU,30,Color("#fffcf3"),2,true)
	ci.draw_arc(p,r-2,0.33,2.55,16,Color("#ffb2e5"),3,true)
	ci.draw_arc(p,r-2,2.6,4.5,16,Color("#68dbfb"),3,true)
	A.ell(ci,p.x-r*0.32,p.y-r*0.48,r*0.2,r*0.12,Color.WHITE)

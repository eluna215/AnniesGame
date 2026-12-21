extends RefCounted
## The Music Studio and shop objects reuse the shapes of the playable tools.
const A = preload("res://scripts/draw/art.gd")
const Tools = preload("res://scripts/draw/play_tools.gd")
const Food = preload("res://scripts/draw/food_art.gd")
const INK := Color("#374062")
const MILK := Color("#fff7df")
const GOLD := Color("#ffbe49")
const RED := Color("#e85568")
const TEAL := Color("#339d96")
const VIOLET := Color("#946ccd")


static func draw(ci: CanvasItem,id: String,p: Vector2,r: float) -> void:
	ci.draw_set_transform(p,0,Vector2.ONE*r/60)
	match id:
		"cashier":
			A.rr(ci,-46,-38,92,71,10,TEAL)
			A.rr(ci,-37,-53,74,36,6,INK)
			A.txt(ci,"1.00",0,-36,20,MILK)
			A.rr(ci,-57,8,114,41,8,INK)
			A.rr(ci,-49,14,98,26,5,VIOLET)
			A.rr(ci,-11,20,22,8,4,GOLD)
			for j in 5: A.rr(ci,-38+16*j,-10,13,13,3,RED if j==4 else MILK)
		"free_grocery":
			A.line(ci,-53,-40,-42,-40,INK,7)
			A.line(ci,-42,-40,-30,28,INK,6)
			A.line(ci,-30,28,40,28,INK,6)
			for j in [-1,0,1]: A.circ(ci,10+j*23,-16,15,[RED,GOLD,TEAL][j+1])
			A.polyf(ci,[-38,-16,54,-16,43,15,-32,15],TEAL)
			for j in 5: A.rr(ci,-25+15*j,-11,6,21,3,MILK)
			for j in [-1,1]: A.circ(ci,j*27,39,11,INK)
		"pastry":
			A.rr(ci,-57,-42,114,94,11,RED)
			A.rr(ci,-48,-16,96,61,8,INK)
			A.rr(ci,-34,-10,68,6,3,MILK)
			for x in [-33,14,33]: A.circ(ci,x,-29,7,GOLD)
			Food.draw(ci,"tart",p+Vector2(0,r*.32),r/61)
		"free_bakery": Food.draw(ci,"cake",p,r/36)
		"stylist": Tools.draw(ci,"Next hairstyle",p,r/20)
		"free_salon": Tools.draw(ci,"Dry hair",p,r/20)
		"nursery":
			A.ell(ci,0,29,42,27,TEAL)
			A.circ(ci,0,-8,44,Color("#ae6949"))
			ci.draw_arc(Vector2(-5,-47),12,1,6,17,INK,6,true)
			for x in [-15,15]:
				A.ell(ci,x,-11,5,8,INK)
				A.ell(ci,x*1.6,2,8,5,Color("#fb9983"))
			A.circ(ci,0,11,12,GOLD)
			ci.draw_arc(Vector2(0,16),8,0,TAU,16,MILK,4,true)
		"free_daycare":
			for j in 3:
				var x := (j-1)*30
				var y := -20 if j==1 else 24
				A.rr(ci,x-25,y-24,50,49,7,[TEAL,RED,VIOLET][j])
				A.star(ci,x,y,15,MILK)
		"drums":
			for i in [-1,1]:
				A.line(ci,45*i,-22,45*i,40,INK,4)
				A.ell(ci,45*i,-26,21,10,GOLD)
			A.rr(ci,-39,-20,78,57,11,RED)
			A.circ(ci,0,14,40,INK)
			A.circ(ci,0,14,34,MILK)
			A.star(ci,0,14,22,GOLD)
			for i in [-1,1]:
				A.line(ci,8*i,-13,27*i,-53,INK,5)
				A.circ(ci,8*i,-13,6,TEAL)
		"keys":
			A.rr(ci,-60,-41,120,82,8,INK)
			for i in 7: A.rr(ci,-55+i*16,-22,14,56,3,MILK)
			for i in [1,2,4,5,6]: A.rr(ci,-61+i*16,-26,10,36,2,INK)
		"guitar":
			A.circ(ci,-24,25,32,RED)
			A.circ(ci,-4,3,27,RED)
			A.circ(ci,-15,17,16,INK)
			A.line(ci,-5,7,45,-45,INK,15)
			A.rr(ci,32,-55,25,24,8,GOLD)
			for i in [-3,0,3]: A.line(ci,-29+i,32+i,44+i,-44+i,MILK,1.4)
		"record":
			A.rr(ci,-42,-52,84,105,11,VIOLET)
			A.circ(ci,0,14,32,INK)
			A.circ(ci,0,14,18,RED)
			A.circ(ci,0,14,6,MILK)
			for i in 5: A.rr(ci,-32+i*14,-40,8,17,3,GOLD if i%2 else MILK)
		"collage":
			A.rr(ci,-48,-45,90,97,9,VIOLET)
			A.rr(ci,-41,-42,85,86,7,MILK)
			A.star(ci,-18,-9,20,GOLD)
			A.heart(ci,16,16,1.8,RED)
		"paint_mix": Tools.draw(ci,"Fill",p,r/20)
		"songs": A.stamp(ci,"note",Vector2.ZERO,51)
		"art_room":
			for side in [-1,1]: A.line(ci,0,-51,side*39,56,INK,6)
			A.rr(ci,-54,-36,108,69,7,MILK)
			A.circ(ci,17,-18,13,GOLD)
			A.polyf(ci,[-48,26,-13,-21,10,7,22,-6,48,26],TEAL)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

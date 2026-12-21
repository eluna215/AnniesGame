extends RefCounted
## Small hand-painted tools shared by the shelf and the player's hand.
const A = preload("res://scripts/draw/art.gd")
const INK := Color("#344463")
const RED := Color("#ed5965")
const AQUA := Color("#33b8c1")
const GOLD := Color("#ffbc42")
const MILK := Color("#fff5d9")
const LEAF := Color("#409b6b")
const WOOD := Color("#b97647")
const VIOLET := Color("#8962bf")
const SWEET := Color("#fc97ba")
const SKY := Color("#93d6f7")


static func _kite(ci, col: Color) -> void:
	A.polyf(ci, [0,-18,19,-4,0,16,-19,-4], col)
	A.polyf(ci, [0,16,19,-4,0,-4], col.darkened(0.24))
	A.line(ci,-18,-4,18,-4,MILK,2)
	A.line(ci,0,-17,0,15,MILK,2)
	A.polyf(ci, [-6,12,0,16,-6,19], GOLD)
	A.polyf(ci, [6,12,0,16,6,19], GOLD)


static func _plant(ci, kind: String) -> void:
	A.stamp(ci,"leaf",Vector2(0,-7),12)
	if "flower" in kind:
		for i in 6: ci.draw_circle(Vector2(0,-4)+Vector2.from_angle(i*PI/3)*10,6,VIOLET)
		A.circ(ci,0,-4,6,GOLD)
	elif "carrot" in kind:
		A.polyf(ci, [-13,-5,13,-5,1,18],Color("#f47a2f"))
		A.ell(ci,0,-5,13,5,Color("#ff933b"))
		for y in [0,6]: A.line(ci,-2,y,5,y,GOLD,2)
	elif "berries" in kind:
		for p in [Vector2(-7,0),Vector2(7,0),Vector2(0,9)]:
			ci.draw_circle(p,9,RED.darkened(0.17))
			ci.draw_circle(p+Vector2(-2,-2),6,RED)
			ci.draw_circle(p+Vector2(-3,-3),2,SWEET)
	else:
		A.ell(ci,0,5,15,13,RED)
		A.star(ci,0,-6,9,LEAF)
		A.ell(ci,-8,3,3,4,SWEET)


static func _sky(ci, name: String) -> void:
	if name in ["Night","Switch light","Dusk","Moon hop"]:
		A.circ(ci,0,0,19,Color("#504779") if name != "Dusk" else RED)
		A.circ(ci,-2,-1,13,MILK)
		A.circ(ci,4,-6,12,Color("#504779") if name != "Dusk" else RED)
		A.star(ci,8,-5,5,GOLD)
		return
	A.circ(ci,-6,-5,13,GOLD)
	A.circ(ci,-7,-7,9,Color("#ffe06c"))
	if name == "Day": return
	for i in 3: A.circ(ci,-5+8*i,2-5*(i%2),8,SKY)
	A.rr(ci,-12,1,30,9,4,Color.WHITE)
	if name in ["Rain","Snow","Jump in puddle"]:
		for i in 3:
			if name=="Snow": A.star(ci,-8+i*10,15,4,Color.WHITE)
			else: A.line(ci,-6+i*10,11,-9+i*10,18,AQUA,3)


static func _box(ci, lid := RED) -> void:
	A.rr(ci,-15,-8,30,24,4,WOOD)
	A.rr(ci,-17,-12,34,9,3,lid)
	A.rr(ci,-3,-12,6,28,2,GOLD)
	for i in [-1,1]:
		ci.draw_arc(Vector2(6*i,-13),5,0,TAU,15,GOLD,3,true)


static func draw(ci: CanvasItem, label: String, pos: Vector2, zoom := 1.0) -> void:
	ci.draw_set_transform(pos,0,Vector2.ONE*zoom)
	var kind := label.get_slice(" ",0)
	if label.begins_with("Plant ") or label.begins_with("Harvest ") or kind=="Offer" or label in ["Flower","Add berries","Give flowers"]:
		_plant(ci,label.to_lower())
	elif label.begins_with("Plot "):
		A.rr(ci,-19,-10,38,25,6,WOOD)
		A.rr(ci,-16,-8,32,18,5,Color("#765043"))
		A.stamp(ci,"leaf",Vector2(-10,-8),9)
		A.txt(ci,label.right(1),3,1,16,Color.WHITE)
	elif " · " in label:
		for i in 5:
			A.line(ci,-15+i*7,-10,-15+i*7,10,WOOD,4)
		for y in [-6,6]:
			if "Curve" in label: ci.draw_arc(Vector2(0,12),16+y,PI,TAU,16,INK,3,true)
			else: A.line(ci,-20,y,20,y,INK,3)
		if "Empty" in label: A.circ(ci,0,0,10,GOLD)
		A.txt(ci,label.left(1),0,0,16,MILK)
	elif kind in ["Collect","Find"] and label.right(1).is_valid_int():
		var tint: Color = [SWEET,GOLD,AQUA][int(label.right(1))-1]
		if kind=="Collect":
			A.polyf(ci,[-15,7,-10,-8,2,-17,14,-6,16,6,2,16],tint.darkened(0.22))
			A.polyf(ci,[-15,7,-10,-8,2,-17,9,-2,2,10],tint)
			A.star(ci,-3,-3,6,MILK)
		else:
			for i in 5: ci.draw_circle(Vector2.from_angle(-2.7+i*0.57)*11,9,tint)
			A.polyf(ci,[-18,1,18,1,5,13,-5,13],tint)
			for i in [-1,0,1]: A.line(ci,0,9,i*9,-8,MILK,2)
	elif kind=="Brush":
		A.line(ci,-7,6,14,-15,WOOD,8)
		A.polyf(ci,[-19,5,-8,-5,3,6,-9,18],GOLD)
		A.line(ci,-9,-5,3,6,AQUA,5)
		A.txt(ci,label.right(1),12,10,14,INK)
	elif kind=="Check":
		ci.draw_arc(Vector2(-4,-5),11,0,TAU,24,INK,5,true)
		A.circ(ci,-4,-5,9,SKY)
		A.circ(ci,-7,-9,3,Color.WHITE)
		A.line(ci,4,3,16,16,WOOD,7)
	else:
		match label:
			"Star","Add stars","Catch fireflies","Find constellation":
				A.star(ci,0,1,19,WOOD)
				A.star(ci,0,-2,19,GOLD)
				A.star(ci,-4,-5,6,MILK)
				A.star(ci,15,-13,5,MILK)
			"Heart","Keep look":
				A.heart(ci,0,1,1.45,RED)
				A.ell(ci,-7,-6,3,2,MILK)
			"Undo","Reel in","Restore saved look","Return through portal":
				ci.draw_arc(Vector2(1,2),12,-PI/2,PI*0.8,24,INK,5,true)
				A.polyf(ci,[-13,-10,2,-18,2,-2],INK)
			"Clear recording","Clear page","Eraser":
				A.polyf(ci,[-17,6,3,-15,17,-1,-3,16,-9,16],SWEET)
				A.polyf(ci,[-17,6,-9,-3,5,11,-1,16,-9,16],INK)
				A.line(ci,-12,16,18,16,INK,3)
			"Fill","Paint rocket","Next color","Try outfit":
				A.ell(ci,0,0,20,16,MILK)
				for i in 4:
					ci.draw_circle(Vector2.from_angle(i*1.36)*11,5,[VIOLET,AQUA,RED,GOLD][i])
				A.circ(ci,0,3,4,WOOD)
			"Water plant","Wash hair":
				ci.draw_arc(Vector2(10,0),8,0,TAU,16,AQUA,4,true)
				A.line(ci,-17,-7,-6,6,AQUA,6)
				A.rr(ci,-11,-9,22,24,6,AQUA)
				A.rr(ci,-8,-14,16,6,2,INK)
				A.circ(ci,-1,3,6,SKY)
				for i in 2: A.circ(ci,-19+i*3,1+i*7,2,SKY)
			"Dry hair":
				A.line(ci,-5,0,-1,17,INK,9)
				A.rr(ci,-17,-14,28,21,10,RED)
				A.rr(ci,7,-10,12,14,3,SWEET)
				A.circ(ci,-7,-4,6,INK)
				A.circ(ci,-7,-4,3,MILK)
			"Next hairstyle":
				for s in [-1,1]:
					A.line(ci,-11*s,8,12*s,-16,INK,4)
					ci.draw_arc(Vector2(-9*s,10),6,0,TAU,15,RED,4,true)
				A.circ(ci,0,-4,3,GOLD)
			"Coral","Blue","Plum","Fly kite","Kite":
				_kite(ci,{"Blue":AQUA,"Plum":VIOLET}.get(label,RED))
			"Cup","Toast snack":
				ci.draw_arc(Vector2(10,0),7,0,TAU,16,RED,4,true)
				A.rr(ci,-15,-8,26,23,8,RED)
				A.ell(ci,-2,-8,13,4,WOOD)
				for x in [-7,2]: A.ell(ci,x,-13,3,5,MILK)
			"Fox":
				A.polyf(ci,[-17,-17,0,-5,17,-17,16,6,0,18,-16,6],Color("#e47f37"))
				for x in [-8,8]:
					A.ell(ci,x,7,8,6,MILK)
					A.circ(ci,x,0,2,INK)
				A.circ(ci,0,9,4,INK)
			"Drum":
				A.rr(ci,-17,-4,34,20,5,RED)
				A.ell(ci,0,-4,17,7,MILK)
				for s in [-1,1]:
					A.line(ci,5*s,-3,16*s,-16,WOOD,3)
					A.circ(ci,5*s,-3,4,GOLD)
			"Low note","High note":
				A.rr(ci,-16,-16,32,32,8,SWEET if label=="Low note" else SKY)
				A.stamp(ci,"note",Vector2(0,4 if label=="Low note" else -2),12)
			"Record","Finish recording","Stop loop","Play loop","Enter Moonberry room":
				A.circ(ci,0,0,18,INK)
				if label=="Record": A.circ(ci,0,0,11,RED)
				elif label.begins_with("Play") or label.begins_with("Enter"): A.polyf(ci,[-6,-10,11,0,-6,10],MILK)
				else: A.rr(ci,-8,-8,16,16,3,RED)
			"Berry frosting","Vanilla frosting":
				A.polyf(ci,[-14,-9,8,-16,17,6,-5,17],MILK if kind=="Vanilla" else SWEET)
				A.rr(ci,-13,-15,21,7,3,RED)
				A.polyf(ci,[-11,5,1,14,-14,19],INK)
				A.heart(ci,2,-1,0.55,RED)
			"Put in display","New cake","Find my cake","Pick up earlier cake","Take to Mimi":
				A.rr(ci,-18,-3,36,17,5,WOOD)
				A.rr(ci,-18,4,36,4,2,MILK)
				A.rr(ci,-18,-7,36,9,4,SWEET)
				for x in [-9,1,11]: A.circ(ci,x,-10,5,RED)
				A.rr(ci,-21,13,42,4,2,AQUA)
			"Clear","Rain","Snow","Dusk","Day","Night","Switch light","Switch weather","Moon hop","Jump in puddle":
				_sky(ci,label)
			"Build snow creature":
				A.circ(ci,0,6,12,Color.WHITE)
				A.circ(ci,0,-8,10,MILK)
				for x in [-4,4]: A.circ(ci,x,-10,2,INK)
				A.polyf(ci,[0,-7,12,-4,0,-4],GOLD)
				A.rr(ci,-11,-1,22,5,2,RED)
			"Town clock":
				A.circ(ci,0,0,17,INK)
				A.circ(ci,0,0,14,MILK)
				A.line(ci,0,0,0,-10,INK,3)
				A.line(ci,0,0,9,0,RED,3)
			"Pitch tent","Build warm nest","Build moss bed","Build shell nook":
				var tint: Color = {"Build moss bed":LEAF,"Build shell nook":SWEET}.get(label,GOLD)
				A.polyf(ci,[-20,15,0,-17,21,15],tint)
				A.polyf(ci,[-9,15,0,-6,11,15],INK)
				A.line(ci,-20,15,20,15,WOOD,4)
			"Land on the moon","Surface","Return to Earth":
				A.polyf(ci,[-16,16,0,-12,16,16],RED)
				A.ell(ci,0,-2,10,17,MILK)
				A.circ(ci,0,-4,6,AQUA)
				A.ell(ci,0,14,4,6,GOLD)
			"Board submarine","Sail by the reef","Arrange reef":
				A.rr(ci,-18,-9,36,22,10,GOLD)
				A.rr(ci,-7,-16,11,10,3,GOLD)
				for i in [-1,0,1]: A.circ(ci,i*10,1,4,INK)
			"Swap head","Swap body":
				A.rr(ci,-17,-12,34,25,8,AQUA if label=="Swap head" else VIOLET)
				if label=="Swap head":
					for x in [-7,7]: A.circ(ci,x,-1,4,INK)
					A.circ(ci,0,-16,4,RED)
				else: A.heart(ci,0,0,0.8,MILK)
			"Power portal":
				A.polyf(ci,[2,-19,-15,3,-3,3,-5,19,15,-4,4,-4,10,-19],GOLD)
			"Switch junction":
				A.line(ci,-8,-18,-8,19,WOOD,5)
				A.polyf(ci,[-16,-13,10,-13,19,-4,10,5,-16,5],RED)
				A.line(ci,-10,-4,8,-4,MILK,3)
			"Museum display":
				A.line(ci,-12,10,12,-10,MILK,10)
				for i in [-1,1]:
					for j in [-1,1]: A.circ(ci,11*i+3*j,-10*i+3*j,6,MILK)
			"Save snapshot":
				A.rr(ci,-19,-12,38,27,5,INK)
				A.rr(ci,-14,-17,13,7,2,INK)
				A.circ(ci,0,1,10,SKY)
				A.circ(ci,0,1,6,AQUA)
				A.star(ci,13,-10,5,GOLD)
			"Next character":
				A.circ(ci,0,0,17,GOLD)
				for x in [-6,6]: A.circ(ci,x,-3,2,INK)
				ci.draw_arc(Vector2(0,1),8,0,PI,15,INK,3,true)
			_:
				if kind=="Ride":
					preload("res://scripts/draw/activity_art.gd")._symbol(ci,{"id":"train","index":0,"details":{}},Vector2.ZERO,19)
				else: _box(ci)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

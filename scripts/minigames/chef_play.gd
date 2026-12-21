extends "res://scripts/minigames/task_player.gd"
## Touch a destination to walk there. Work only happens when the chef arrives.
const Food = preload("res://scripts/draw/food_art.gd")
const STATIONS := ["Chop","Cook","Blend","Plate","Serve"]
const BAKERY := ["Mix","Bake","Decorate","Plate","Serve"]
const TEAL := Color("#257775")
const RED := Color("#cf5149")
var route := EMPTY
var queued := EMPTY
var timer := 0.0
var stage := ""
var ticket := -1


func reset_position() -> void:
	stand(Vector2(g.cx(),389))
	size = .66
	speed = 665
	route = EMPTY
	queued = EMPTY
	timer = 0
	stage = ""
	tip = "Mix, bake and decorate each order" if g.baking else "Fill one station, prepare the batch and serve both courses"


func station(i: int) -> Vector2:
	return Vector2(g.cx() - 334 + 167*i, 214)


func _station_at(at: Vector2) -> int:
	for i in STATIONS.size():
		if (at-station(i)).abs().x < 81 and absf(at.y-218)<68: return i
	return EMPTY


func approach(at: Vector2) -> void:
	if stage == "" and g.state == "wait" and held == EMPTY:
		go(Vector2(at.x,clampf(at.y,349,403)),at.x)


func go(at: Vector2, facing_x: float) -> void:
	# Don't let another press or arrow key redirect a pickup already underway.
	if stage == "": super.go(at,facing_x)


func pick(at: Vector2) -> int:
	if stage != "" or g.state!="wait": return EMPTY
	if g.carry >= 0:
		if at.distance_to(carry_at()) < 90: return g.carry
		return EMPTY
	for i in g.TRAY:
		if hit(g.buttons()[i],at) and not g.served.has(g.tray[i]): return i
	return EMPTY


func _walk(index: int) -> void:
	route = index
	var shelf: bool = index < g.TRAY
	var p := center(g.buttons()[index]) if shelf else station(index-g.TRAY)
	go(Vector2(p.x + (-77 if p.x>g.cx() else 77), 404 if shelf else 349),p.x)
	stage = "walk"


func use(at: Vector2) -> void:
	if stage != "" or g.state != "wait": return
	var dest := _station_at(at)
	if held >= 0 and g.carry < 0:
		if dragging and dest == EMPTY: return
		queued = dest if dragging else EMPTY
		_walk(held)
	elif dest >= 0:
		_walk(g.TRAY+dest)
	elif not dragging:
		go(Vector2(at.x,clampf(at.y,349,403)),at.x)


func tick(dt: float) -> void:
	if ticket != g.ticket or g.state != "wait":
		ticket = g.ticket
		route = EMPTY
		queued = EMPTY
		stage = ""
		timer = 0
	super.tick(dt)
	if stage == "": return
	timer += dt
	if stage == "walk":
		if feet.distance_to(goal)>2: return
		timer = 0
		if route < g.TRAY:
			if not g.collect(route):
				stage = ""
				queued = EMPTY
				return
			stage = "lift"
			Snd.sfx("tap")
		else:
			var index: int = route-g.TRAY
			if index != g.next_station():
				stage = ""
				g.pop(feet.x, 312, _hint(), PAPER)
				return
			stage = "work"
			Snd.sfx("plate" if g.carry>=0 else ["chop","sizzle","blend","plate","tap"][index])
	elif stage == "lift" and timer >= .2:
		stage = ""
		if queued >= 0:
			_walk(g.TRAY+queued)
			queued = EMPTY
	elif stage == "work" and timer >= _duration():
		var index: int = route-g.TRAY
		g.work(index)
		action(station(index),true)
		stage = ""
		timer = 0


func _duration() -> float:
	return .32 if g.carry>=0 else (.78 if route-g.TRAY < 3 else .4)


func _hint() -> String:
	var labels := BAKERY if g.baking else STATIONS
	match g.phase:
		"load": return "Add to " + (["bowl","pot","blender"][g.machine] if g.baking or g.machine!=0 else "board") if g.carry>=0 else "Pick a pictured item"
		"process": return labels[g.machine]+" together!"
		"bake": return "Into the oven!"
		"garnish": return "Add the topping" if g.carry>=0 else "Pick the topping"
		"plate": return "Plate the batch"
		_: return "Serve the dish!"


func _ingredient(ci: CanvasItem, key: String, p: Vector2, z: float) -> void:
	if key in ["meat","lettuce","egg"]:
		Art.txt(ci,g.ING[key],p.x,p.y,int(z*58),INK)
	else:
		Food.draw(ci,"strawberry" if key=="berry" else key,p,z)


func _bench(ci: CanvasItem, i: int) -> void:
	var p := station(i)
	var active: bool = i==g.next_station() and g.state == "wait"
	var x := p.x
	var y := p.y+30
	var k := 0.0
	if stage=="work" and route==i+g.TRAY and not G.reduced_motion(): k = clampf(timer/_duration(),0,1)
	var bounce := absf(sin(k*PI*3))
	Art.rr(ci,x-69,151,138,35,13,GOLD if active else TEAL)
	Art.txt(ci,BAKERY[i] if g.baking else STATIONS[i],x,168,20,INK if active else PAPER)
	if active: Art.ell(ci,x,y,75,35,Color("#ffe896"))
	Art.ell(ci,x,y+18,63,9,Color(0.3,0.13,0.12,.14))
	if g.baking and i<3:
		_pastry_station(ci,i,x,y,k)
		if active: Art.polyf(ci,[x-11,185,x+11,185,x,197],GOLD)
		return
	match i:
		0:
			Art.rr(ci,x-52,y-22,104,44,9,Color("#ab6341"))
			Art.rr(ci,x-52,y-27,104,42,9,Color("#dc9654"))
			for j in 3: Art.line(ci,x-43+j*8,y+7,x-34+j*8,y-18,Color("#b97648"),2)
			Art.rr(ci,x+10,y-33-17*bounce,45,11,5,INK)
			Art.rr(ci,x-36,y-34-17*bounce,52,23,4,Color("#deeaf2"))
		1:
			Art.ell(ci,x,y+10,50,14,Color("#ef6042") if k>0 else RED)
			Art.rr(ci,x-43,y-24,86,40,15,Color("#46718a"))
			for side in [-1,1]: Art.rr(ci,x+side*47-11,y-19,22,9,4,INK)
			y -= 19
			Art.ell(ci,x,y-2,45,20,INK)
			Art.ell(ci,x,y-6,38,13,Color("#565977"))
			if k>0:
				for j in 5:
					var f := fmod(k*2+j*.22,1)
					Art.circ(ci,x-26+13*j+sin(f*6)*5,y-15-f*44,4+f*5,Color(1,1,1,1-f))
		2:
			Art.rr(ci,x-32,y,64,24,8,RED)
			Art.circ(ci,x,y+13,5,PAPER)
			x += sin(k*57)*3
			Art.polyf(ci,[x-34,y-42,x+34,y-42,x+26,y+2,x-26,y+2],Color("#a0e6e7"))
			if g.phase!="load" and g.machine==2: Art.polyf(ci,[x-28,y-22-bounce*11,x+28,y-24+bounce*9,x+23,y-2,x-23,y-2],Color("#eb8283"))
			Art.rr(ci,x-37,y-48,74,9,4,INK)
		3:
			Art.ell(ci,x,y+9,64,15,Color("#8faabb"))
			Art.ell(ci,x,y+4,64,14,PAPER)
			if g.ready() and g.state!="happy" and not (stage=="work" and route==g.TRAY+4 and not G.reduced_motion()):
				Food.dish(ci,g.dish,Vector2(x,y-19),.86+.13*minf(1,sparkle*3))
			elif g.phase=="garnish":
				for j in g.served.size():
					_ingredient(ci,g.served[j],Vector2(x+(j-(g.served.size()-1)*.5)*41,y-13),.64)
		4:
			var guest: Dictionary = g.cust.duplicate()
			if g.state=="happy":
				guest.eyes="happy"
				guest.mouth="grin"
			elif g.state=="angry": guest.mouth="tiny"
			var arrive := 0.0
			var hop := 0.0
			if not G.reduced_motion():
				if g.state == "in":
					arrive = maxf(0, 1-g.st/0.45)
				elif g.state == "happy":
					hop = sin(PI*minf(g.st/0.4, 1.0))
			Art.draw_char(ci, guest, Art.xf(x+91*arrive*arrive,y+25-10*hop,.405,-1),
				{"walk": arrive*11, "reach": hop, "jump": hop})
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			if g.state=="happy":
				Food.dish(ci,g.dish,Vector2(x-30,y-8-10*hop),.7)
	if i==g.machine and g.phase in ["load","process","plate"]:
		for j in g.served.size():
			var dx: float = (j-(g.served.size()-1)*.5)*(14 if i==2 else 30)
			_ingredient(ci,g.served[j],Vector2(x+dx,y-18-9*bounce-(j%2)*7),.49)
	if active:
		Art.polyf(ci,[x-11,185,x+11,185,x,197],GOLD)


func _pastry_station(ci: CanvasItem,i: int,x: float,y: float,k: float) -> void:
	match i:
		0:
			Art.ell(ci,x,y-7,50,28,TEAL)
			Art.ell(ci,x,y-19,52,14,PAPER)
			if g.phase in ["load","process","bake"]:
				for j in g.served.size(): _ingredient(ci,g.served[j],Vector2(x-28+j*27,y-21),.49)
				Art.line(ci,x+sin(k*TAU*3)*27,y-21,x+18+sin(k*TAU*3)*27,y-54,INK,6)
			Art.rr(ci,x-49,y-14,98,9,4,Color("#59c2bc"))
		1:
			Art.rr(ci,x-54,y-55,108,81,12,RED)
			Art.rr(ci,x-43,y-39,86,55,9,INK)
			Art.rr(ci,x-33,y-36,66,5,2,PAPER)
			for n in 3: Art.circ(ci,x+12+12*n,y-48,4,GOLD)
			if g.phase=="bake" or k>0:
				Art.rr(ci,x-39,y-28,78,40,6,Color("#cc6044"))
				Art.ell(ci,x,y+4-8*k,26,6+10*k,GOLD)
		2:
			Art.ell(ci,x,y+6,55,13,TEAL)
			Art.ell(ci,x,y+2,55,12,PAPER)
			if g.phase=="garnish": Art.ell(ci,x,y-7,31,15,Color("#d49045"))
			elif g.phase=="plate": Food.dish(ci,g.dish,Vector2(x,y-12),.79)
			preload("res://scripts/draw/play_tools.gd").draw(ci,"Berry frosting",Vector2(x+33,y-35),1.28)


func draw(ci: CanvasItem) -> void:
	g.bg(ci,Color("#f5d9be"))
	for n in range(-1, int(g.vw/64)+1):
		Art.rr(ci,n*64,-900,63,1018,17,RED if n%2 else PAPER)
		Art.line(ci,n*64,141,n*64,256,Color("#efc392"),2)
	for row in [172,207,242]: Art.line(ci,0,row,g.vw,row,Color("#efc392"),2)
	wood(ci,278,g.vw,Color("#ddad81"))
	Art.rr(ci,-50,238,g.vw+100,48,8,TEAL)
	Art.rr(ci,-50,233,g.vw+100,30,8,Color("#ffefc7"))
	Art.line(ci,0,267,g.vw,267,Color("#914f42"),6)
	for i in STATIONS.size(): _bench(ci,i)
	var mid: float = g.cx()
	Art.rr(ci,mid-448,69,896,75,18,PAPER)
	Food.dish(ci,g.dish,Vector2(mid-406,104),.84)
	Art.txt(ci,g.dish.name,mid-299,95,19,INK)
	Art.rr(ci,mid-363,117,130,8,4,Color("#e8cbbc"))
	Art.rr(ci,mid-363,117,maxf(4,g.patience*130),8,4,TEAL if g.patience>.3 else RED)
	for j in g.want.size():
		var x: float = mid-189+j*54
		var used: bool = g.served.has(g.want[j])
		Art.circ(ci,x,106,25,Color("#9fdfa7") if used else (GOLD if g.want[j] in g.requested() else Color("#e1dcee")))
		_ingredient(ci,g.want[j],Vector2(x,105),.62)
		if used: Art.star(ci,x+14,91,10,TEAL)
	var hint := "Thank you!" if g.state=="happy" else ("Time's up!" if g.state=="angry" else _hint())
	Art.txt(ci,hint,mid+107,92,17,INK)
	Art.txt(ci,"Ticket %d  /  %d" % [g.ticket,6 if g.baking else 12],mid+107,121,15,TEAL)
	Art.line(ci,mid+211,76,mid+211,136,Color("#ddcab9"),3)
	Art.txt(ci,"Next",mid+240,106,16,INK)
	for j in range(1,mini(g.line.size(),5)):
		Food.dish(ci,g.line[j].dish,Vector2(mid+244+j*45,106),.58)
	# The line moves as each table finishes.
	var guests := 0
	var table: int = g.line[0].table
	for order in g.line:
		if order.table==table: continue
		table = order.table
		Art.draw_char(ci,order.guest,Art.xf(mid+414+guests*31,247+guests*8,.32,-1))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		guests += 1
		if guests==2: break
	actor(ci,g.carry>=0)
	ci.draw_rect(Rect2(-100,408,g.vw+200,1200),RED)
	Art.rr(ci,-100,409,g.vw+200,13,5,Color("#8b4435"))
	for i in g.TRAY:
		var p := center(g.buttons()[i])
		var key: String = g.tray[i]
		Art.rr(ci,p.x-52,423,104,99,13,Color("#933f37"))
		Art.rr(ci,p.x-48,426,96,91,11,Color("#fff1d7"))
		Art.ell(ci,p.x,475,34,8,Color("#e4c699"))
		if key in g.served:
			Art.star(ci,p.x,460,23,TEAL)
		elif i != g.carry:
			_ingredient(ci,key,Vector2(p.x,459),.89)
		Art.txt(ci,g.ING_NAMES[key],p.x,500,16,INK)
	if g.carry >= 0:
		var p := carry_at()
		var scale := .83
		if not G.reduced_motion():
			if stage=="lift": p = center(g.buttons()[route]).lerp(p,minf(1,timer/.2))
			elif stage=="work":
				var k := clampf(timer/_duration(),0,1)
				var index: int = route-g.TRAY
				var end := station(index)+Vector2(0,23)
				p = p.lerp(end,k) - Vector2(0,sin(PI*k)*23)
				scale *= 1-.3*sin(k*PI)
		_ingredient(ci,g.tray[g.carry],p,scale)
	elif stage=="work" and route==g.TRAY+3 and not G.reduced_motion():
		var k := clampf(timer/_duration(),0,1)
		var origin := station(2 if g.baking else g.machine)
		Food.dish(ci,g.dish,origin.lerp(station(3),k)+Vector2(0,12-sin(PI*k)*34),.81)
	elif stage=="work" and route==g.TRAY+4 and not G.reduced_motion():
		var k := minf(1,timer/_duration())
		Food.dish(ci,g.dish,station(3).lerp(station(4),k)+Vector2(0,11-27*sin(PI*k)),.93)
	if dragging and held>=0:
		_ingredient(ci,g.tray[held],point,.93)
	effects(ci)

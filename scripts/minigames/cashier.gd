extends "res://scripts/minigames/shift.gd"
## One customer at a time. The customer's payment never uses the player's wallet.
const Food = preload("res://scripts/draw/food_art.gd")
const PRICES := [2,1,4,3,2,5]
const COINS := [1,2,5]
var orders := []
var checked := []
var client := {}
var phase := "scan"
var total := 0
var paid := 0
var change := 0
var moving := -1
var flight := 0.0
var origin := Vector2.ZERO
var scan_flash := 0.0


func _init() -> void:
	start_shift("Grocery clerk","Slide groceries across the scanner into the bag. Take the bill, count the change and hand it back.",492,308)


func init() -> void:
	client = G.random_char()
	client.hat = "none"
	orders = range(6)
	orders.shuffle()
	orders.resize(mini(5,3+score/2))
	checked.clear()
	total = 0
	paid = 0
	change = 0
	phase = "scan"
	moving = -1
	flight = 0
	feet = Vector2(cx()+60,315)
	goal = feet


func item_pos(i: int) -> Vector2:
	return Vector2(cx()-386+i*79,364)


func scanner() -> Vector2:
	return Vector2(cx()+61,354)


func bag() -> Vector2:
	return Vector2(cx()+345,335)


func customer() -> Vector2:
	# The bill is held out beside the shopper, below their face.
	return Vector2(cx()-266,267)


func walk_to(at: Vector2, stand_y: float) -> void:
	# Stay on the clerk's side, between the shopper and the total display.
	super(Vector2(clampf(at.x,cx()-181,cx()+109),stand_y),stand_y)


func coin(i: int) -> Vector2:
	return Vector2(cx()-328+i*112,386)


func _scan(i: int,at: Vector2) -> void:
	if i in checked or moving>=0: return
	moving = i
	origin = at
	flight = .59
	walk_to(scanner(),315)
	grab = -1


func press(at: Vector2) -> void:
	super(at)
	if cheer>0 or moving>=0: return
	if phase=="scan":
		for i in orders.size():
			if i not in checked and item_pos(i).distance_to(at)<43:
				grab = i
				walk_to(at,315)
				return
	elif phase=="pay" and customer().distance_to(at)<87: grab = 10
	elif phase=="change":
		for i in COINS.size():
			if coin(i).distance_to(at)<42:
				grab = 20+i
				return
		if at.distance_to(Vector2(cx()+172,386))<51: grab = 30
		elif at.distance_to(Vector2(cx()+309,386))<63: grab = 31


func drag(at: Vector2) -> void:
	super(at)
	if grab>=0 and grab<10 and at.distance_to(scanner())<63:
		_scan(grab,at)


func drop(at: Vector2) -> void:
	if grab<0: return
	if grab<10:
		if at.distance_to(item_pos(grab))<46 or at.distance_to(scanner())<73 or at.distance_to(bag())<85:
			_scan(grab,at)
	elif grab==10 and (at.distance_to(customer())<87 or at.distance_to(scanner())<95):
		phase = "change"
		walk_to(customer(),315)
		Snd.sfx("tap")
	elif grab>=20 and grab<23 and (at.distance_to(coin(grab-20))<46 or at.distance_to(Vector2(cx()+53,386))<74):
		change += COINS[grab-20]
		if change>paid-total:
			change -= COINS[grab-20]
			bad(cx(),295,"Too much!")
		else:
			Snd.sfx("tap")
			walk_to(at,315)
			motion.play(&"ink",Vector2(cx()+50,368),GOLD)
	elif grab==30 and at.distance_to(Vector2(cx()+172,386))<51:
		change = 0
		Snd.sfx("tap")
	elif grab==31 and (at.distance_to(customer())<88 or at.distance_to(Vector2(cx()+309,386))<63):
		if change==paid-total:
			phase = "done"
			client.mouth = "grin"
			walk_to(customer(),315)
			reward(customer())
		else: bad(cx(),306,"Count again!")


func update(dt: float) -> void:
	super(dt)
	scan_flash = maxf(0,scan_flash-dt)
	if moving>=0:
		flight = maxf(0,flight-dt)
		if flight<=.32 and moving not in checked:
			checked.append(moving)
			scan_flash = .32
			Snd.sfx("tap")
			total += PRICES[orders[moving]]
		if flight<=0:
			moving = -1
			if checked.size()==orders.size():
				phase = "pay"
				paid = total+randi_range(1,mini(9,score+4))
	if phase=="done" and cheer<=0:
		if score>=6: over = true
		else: init()


func _bill(ci: CanvasItem,p: Vector2) -> void:
	A.rr(ci,p.x-57,p.y-30,114,60,8,Color("#227757"))
	A.rr(ci,p.x-52,p.y-25,104,50,6,Color("#82d99b"))
	A.circ(ci,p.x,p.y,22,Color("#d1ffcb"))
	A.txt(ci,str(paid),p.x,p.y,23,INK)


func draw(ci: CanvasItem) -> void:
	room(ci,Color("#bce2cd"),Color("#ebc197"))
	var hint: String = {"scan":"Slide each grocery to the glowing scanner.","pay":"Take the customer's bill.","change":"Count the change, then hand it back.","done":"Thank you!"}[phase]
	banner(ci,hint,"Customer %d / 6" % mini(6,score+int(phase!="done")))
	var x := cx()
	for i in 5:
		A.rr(ci,x-223+i*55,140,51,70,8,Color("#80bca5"))
		Food.draw(ci,Food.STOCK[i],Vector2(x-198+i*55,174),.61)
	A.rr(ci,x-232,202,298,15,6,WHITE)
	A.draw_char(ci,client,A.xf(customer().x-53,313-cheer*10,.99),{"reach":1 if phase=="pay" else 0})
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	worker(ci,.89)
	A.rr(ci,x+171,126,261,136,14,INK)
	A.rr(ci,x+182,137,239,114,8,Color("#214858"))
	A.txt(ci,"Total    %d" % total,x+302,166,25,Color("#9bf29c"))
	if paid>0:
		A.txt(ci,"Paid    %d" % paid,x+302,200,19,WHITE)
		A.txt(ci,"Change    %d" % (paid-total),x+302,230,19,GOLD)
	else: A.txt(ci,"%d / %d scanned" % [checked.size(),orders.size()],x+302,214,19,WHITE)
	A.rr(ci,x-447,300,894,184,22,TEAL)
	A.rr(ci,x-447,293,894,162,21,WHITE)
	if phase=="scan" or phase=="pay":
		A.rr(ci,x-434,313,566,114,18,INK)
		for i in 14:
			var sx := x-418+i*30
			A.line(ci,sx,319,sx,422,Color("#525d75"),3)
		A.rr(ci,x+7,307,112,102,15,Color("#83ecb1") if scan_flash>0 else GOLD)
		A.rr(ci,x+17,316,92,83,12,Color("#354864"))
		var beam: float = 358 if G.reduced_motion() else 358+sin(t*7)*26
		A.line(ci,x+24,beam,x+102,beam,RED,5)
		var bx := bag().x
		ci.draw_arc(Vector2(bx,307),40,PI,TAU,22,Color("#975935"),10,true)
		for i in checked.size():
			var j: int = checked[i]
			if j!=moving: Food.draw(ci,Food.STOCK[orders[j]],Vector2(bx-48+i*24,310-i%2*18),.75)
		A.rr(ci,bx-75,309,150,120,10,Color("#cc874a"))
		A.rr(ci,bx-83,307,166,18,6,Color("#f9c47e"))
		A.stamp(ci,"leaf",Vector2(bx,371),34)
		for i in orders.size():
			if i in checked or i==moving: continue
			var p := item_pos(i)
			A.txt(ci,str(PRICES[orders[i]]),p.x,408,16,WHITE)
			Food.draw(ci,Food.STOCK[orders[i]],pointer if grab==i else p,.95)
		if moving>=0:
			var k := 1-flight/.59
			var at := origin.lerp(scanner(),minf(1,k*2.25)) if k<.45 else scanner().lerp(bag(),(k-.45)/.55)
			if not G.reduced_motion(): at.y -= sin(k*TAU+PI if k>.45 else k*TAU)*48
			Food.draw(ci,Food.STOCK[orders[moving]],at,.97)
		if phase=="pay": _bill(ci,pointer if grab==10 else customer())
	else:
		A.txt(ci,"Till",coin(1).x,320,19,INK)
		A.rr(ci,x-25,331,148,96,17,INK)
		A.txt(ci,"Your tray",x+49,353,17,WHITE)
		A.txt(ci,str(change),x+49,394,34,GOLD)
		for i in 3:
			var p := pointer if grab==20+i else coin(i)
			ci.draw_circle(p,38,Color("#b17832"))
			ci.draw_circle(p-Vector2(0,4),35,GOLD)
			ci.draw_circle(p-Vector2(0,4),28,Color("#ffde80"))
			A.txt(ci,str(COINS[i]),p.x,p.y-4,26,INK)
		preload("res://scripts/draw/play_tools.gd").draw(ci,"Undo",Vector2(x+172,378),1.4)
		A.txt(ci,"Reset",x+172,420,15,INK)
		A.rr(ci,x+240,335,142,93,18,Color("#9de5b0") if change==paid-total else Color("#e5dfcc"))
		A.ell(ci,x+310,380,41,12,Color("#aa6445"))
		for i in 3: A.circ(ci,x+287+i*23,369,13,GOLD)
		A.txt(ci,"Give back",x+310,407,16,INK)

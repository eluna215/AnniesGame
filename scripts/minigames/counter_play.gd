extends "res://scripts/minigames/task_player.gd"
## A walkable service counter. A tap sends the player to pick up and deliver
## an item. A drag lets the child do the carrying. Missed drops are free.
const Food = preload("res://scripts/draw/food_art.gd")
const TINT := {"bank": Color("#629990"), "icecream": Color("#e77e9d"), "chef": Color("#d36551")}
var parcel := EMPTY
var elapsed := 0.0
var from: Vector2


func reset_position() -> void:
	stand(Vector2(g.cx() + 42, 398))
	size = 0.88
	speed = 900
	tip = {"bank": "Drag coins to the tray", "icecream": "Drag scoops to the cone", "chef": "Drag ingredients to the plate"}[id]


func target() -> Vector2:
	return Vector2(g.cx() + 270, 309 if id == "chef" else 247)


func available() -> bool:
	return g.wait <= 0 if id == "icecream" else g.state == "wait"


func pick(at: Vector2) -> int:
	if available():
		var stalls: Array = g.buttons()
		for i in stalls.size():
			if hit(stalls[i], at) and (id != "chef" or not g.served.has(g.tray[i])):
				parcel = EMPTY
				return i
	return EMPTY


func go(at: Vector2, facing_x: float) -> void:
	# Leave space for the customer's hair and the far edge of the tray,
	# even when moving with the arrow keys between orders.
	var right: float = g.cx() + (81 if id == "bank" else 103)
	super.go(Vector2(clampf(at.x, g.cx() - 225, right), 398), facing_x)


func approach(at: Vector2) -> void:
	go(Vector2(at.x - 50, 398), at.x)


func on_tray(at: Vector2) -> bool:
	var offset := at - target()
	if id == "icecream":
		return absf(offset.x) < 113 and absf(offset.y) < 138
	return absf(offset.x) < 132 and absf(offset.y) < 87


func use(at: Vector2) -> void:
	if held == EMPTY or not available() or (dragging and not on_tray(at)):
		return
	parcel = held
	elapsed = 0.0
	from = at if dragging else center(g.buttons()[held])
	var count: int = g.score
	g.down(origin.x, origin.y)
	var ok: bool = g.score > count
	match id:
		"chef": ok = g.served.has(g.tray[held])
		"bank": ok = not g.given.is_empty()
		"icecream": ok = not g.built.is_empty()
	if ok:
		action(target(), true)
		if dragging or G.reduced_motion():
			parcel = EMPTY
			approach(target())
	else:
		parcel = EMPTY
		action(origin, false)


func tick(dt: float) -> void:
	if parcel >= 0:
		elapsed += dt
		if elapsed >= 0.15:
			approach(target())
		if elapsed >= 0.62:
			parcel = EMPTY
	super.tick(dt)


func _item(ci: CanvasItem, i: int, p: Vector2, r: float) -> void:
	match id:
		"bank":
			g.coin(ci, g.COINS[i], p.x, p.y, r)
		"chef":
			Art.txt(ci, g.ING[g.tray[i]], p.x, p.y, int(r * 1.65), PAPER)
		"icecream":
			var flavor := Color(g.FLAV[i][1])
			Art.circ(ci, p.x, p.y + 2, r, flavor.darkened(0.26))
			Art.circ(ci, p.x, p.y, r, flavor)
			Art.ell(ci, p.x - r*0.3, p.y - r*0.36, r*0.29, r*0.16, flavor.lightened(0.45))


func _upper_wall(ci: CanvasItem, paint: Color, room: float) -> void:
	# On a tall screen the play area sits well below the score bar.
	var y := -0.44 * (room - 110)
	for x in [g.cx()-302, g.cx()+302]:
		Art.line(ci, x, -room, x, y, paint.darkened(0.35), 5)
		Art.rr(ci, x-11, y-29, 22, 33, 7, paint.darkened(0.35))
		Art.circ(ci, x, y+27, 47, Color(1,0.95,0.68,0.27))
		Art.circ(ci, x, y+20, 24, Color("#ffefaf"))
		Art.circ(ci, x, y, 34, paint)
		Art.rr(ci, x-45, y, 90, 20, 10, paint)
		Art.rr(ci, x-45, y+14, 90, 7, 3, GOLD)
	var mid: float = g.cx()
	Art.circ(ci, mid, y+6, 66, paint.darkened(0.17))
	Art.circ(ci, mid, y, 66, paint)
	Art.circ(ci, mid, y, 56, PAPER)
	if id == "bank":
		# A vault wheel rather than another numbered coin to drag.
		Art.circ(ci, mid, y, 47, paint.lightened(0.53))
		ci.draw_arc(Vector2(mid,y), 32, 0, TAU, 48, paint.darkened(0.2), 6, true)
		for i in 6:
			var spoke := Vector2.from_angle(i * TAU / 6) * 32
			Art.line(ci, mid, y, mid+spoke.x, y+spoke.y, paint.darkened(0.2), 7)
		Art.circ(ci, mid, y, 15, paint)
		Art.circ(ci, mid, y, 10, GOLD)
	elif id == "icecream":
		g.cone(ci, [0,1], mid, y+5, 0.56)
	else:
		Food.dish(ci,g.dish,Vector2(mid,y),1.04)


func _shop(ci: CanvasItem) -> void:
	var paint: Color = TINT[id]
	g.bg(ci, paint.lightened(0.72))
	var room := (ci.get_viewport_rect().size.y - 540.0) * 0.5
	for x in range(20, int(g.vw), 62):
		Art.line(ci, x, -room, x, 317, paint.lightened(0.64), 4)
	if room > 262:
		_upper_wall(ci, paint, room)
	wood(ci, 317, g.vw, Color("#dfa878"))
	if id == "bank":
		for x in [g.cx()-370, g.cx()+350]:
			Art.rr(ci, x-47, 76, 94, 236, 8, PAPER)
			for d in [-22, 0, 22]:
				Art.rr(ci, x+d-6, 95, 12, 190, 5, Color("#c8dfd9"))
	else:
		for n in range(-1, int(g.vw / 63)+2):
			var tint := paint if n%2 else PAPER
			Art.rr(ci, n*63, 15, 64, 88, 23, tint.darkened(0.12))
			Art.rr(ci, n*63, 9, 64, 88, 23, tint)
	var ledge: float = g.cx()+270
	Art.rr(ci, ledge-114, 322, 228, 85, 10, paint.darkened(0.14))
	Art.rr(ci, ledge-124, 312, 248, 23, 11, Color("#805445"))
	Art.rr(ci, ledge-124, 309, 248, 12, 6, Color("#ffda9a"))
	for k in 3:
		Art.star(ci, ledge-64+k*64, 367, 13 if k==1 else 8, GOLD)


func _order(ci: CanvasItem) -> void:
	var x: float = g.cx() - 355
	var c: Dictionary = g.cust
	var happy: bool = g.wait > 0 if id == "icecream" else g.state == "happy"
	var walk := 0.0
	if id != "icecream" and not G.reduced_motion():
		if g.state == "in":
			x = lerpf(-94, x, minf(1, g.st / 0.45))
			walk = g.t * 12
		elif happy and g.st > 0.35:
			x = lerpf(x, -94, minf(1, (g.st - 0.35)/0.45))
			walk = g.t * 12
	if happy:
		c = c.duplicate()
		c.eyes = "happy"
		c.mouth = "open"
	Art.draw_char(ci, c, Art.xf(x, 391, 1.08), {"walk": walk})
	var bx: float = g.cx() - 128
	Art.rr(ci, bx-160, 114, 320, 124, 21, Color(0.28, 0.15, 0.11, 0.15))
	Art.rr(ci, bx-160, 109, 320, 124, 21, PAPER)
	Art.polyf(ci, [bx-158,172,bx-184,201,bx-139,196], PAPER)
	match id:
		"chef":
			Food.dish(ci,g.dish,Vector2(bx-122,151),0.83)
			Art.txt(ci, g.dish.name, bx+22, 135, 23, INK)
			for i in g.want.size():
				var cx: float = bx+22 + (i - (g.want.size()-1)*0.5) * 71
				if g.served.has(g.want[i]):
					Art.circ(ci, cx, 177, 27, Color("#98e2ac"))
				Art.txt(ci, g.ING[g.want[i]], cx, 177, 37, PAPER)
			Art.rr(ci, bx-122, 212, 244, 10, 5, Color("#efdccc"))
			Art.rr(ci, bx-122, 212, maxf(9, 244*g.patience), 10, 5, Color("#71bd86") if g.patience > 0.33 else Color("#ea7161"))
		"bank":
			Art.txt(ci, "Thank you!" if happy else "I need", bx, 140, 23, INK)
			Art.txt(ci, "%d coins" % g.want, bx, 188, 38, INK)
		"icecream":
			Art.txt(ci, "My order", bx-41, 149, 24, INK)
			Art.txt(ci, "Bottom first", bx-41, 185, 19, INK)
			g.cone(ci, g.order, bx+92, 188, 0.47)


func _station(ci: CanvasItem) -> void:
	var p := target()
	match id:
		"bank":
			Art.rr(ci, p.x-119, 184, 238, 124, 15, Color("#356659"))
			Art.rr(ci, p.x-110, 192, 220, 110, 11, Color("#537f74"))
			for i in g.given.size():
				g.coin(ci, g.given[i], p.x-89+(i%7)*29, 213+floori(i/7.0)*33, 14)
			Art.rr(ci, p.x-82, 126, 164, 46, 13, PAPER)
			Art.txt(ci, "%d of %d" % [g.total(),g.want], p.x, 149, 26, INK)
		"icecream":
			var shake: float = 0 if G.reduced_motion() or g.shake <= 0 else sin(g.shake*60)*6
			g.cone(ci, g.built, p.x+shake, 249, 1.0)
			Art.rr(ci, p.x-25, 295, 50, 26, 8, Color("#8f6a5c"))
		"chef":
			Art.ell(ci, p.x, p.y+6, 102, 20, Color("#79adc5"))
			Art.ell(ci, p.x, p.y, 102, 20, PAPER)
			Art.ell(ci, p.x, p.y-1, 82, 11, Color("#dceaf2"))
			if g.state == "happy":
				Food.dish(ci,g.dish,Vector2(p.x,p.y-43),1.32)
			else:
				for i in g.served.size():
					Art.txt(ci, g.ING[g.served[i]], p.x+(i-(g.served.size()-1)*0.5)*44, p.y-22, 43, PAPER)
	if held >= 0 and dragging:
		ring(ci, p, 86, on_tray(point))


func draw(ci: CanvasItem) -> void:
	_shop(ci)
	_order(ci)
	actor(ci, parcel >= 0)
	_station(ci)
	ci.draw_rect(Rect2(-200, 404, g.vw+400, 1400), TINT[id])
	if ci.get_viewport_rect().size.y > 792:
		var panel: Color = TINT[id]
		Art.rr(ci, 0, 542, g.vw, 12, 4, panel.darkened(0.15))
		for i in range(-1, int(g.vw/212)+1):
			Art.rr(ci, i*212+8, 577, 196, 420, 19, panel.darkened(0.09))
			Art.rr(ci, i*212+16, 586, 180, 407, 15, panel)
	Art.rr(ci, 0, 403, g.vw, 12, 4, Color("#814d3b"))
	Art.rr(ci, 0, 399, g.vw, 8, 3, Color("#ffdeac"))
	var trays: Array = g.buttons()
	for i in trays.size():
		var r: Dictionary = trays[i]
		var p := center(r)
		var used: bool = id == "chef" and g.served.has(g.tray[i])
		var paint: Color = TINT[id]
		Art.rr(ci, r.x, 422, r.w, 100, 18, paint.darkened(0.3))
		Art.rr(ci, r.x+4, 426, r.w-8, 91, 14, paint.lightened(0.76))
		Art.ell(ci, p.x, 480, 33, 7, paint.lightened(0.49))
		if not used and not (dragging and held == i):
			_item(ci, i, Vector2(p.x, 466 if id=="bank" else 458), 35 if id=="bank" else 27)
		if used:
			Art.star(ci, p.x, 457, 19, Color("#589763"))
		if id != "bank":
			Art.txt(ci, g.ING_NAMES[g.tray[i]] if id=="chef" else g.FLAV[i][0], p.x, 500, 15, INK)
	if held >= 0 and dragging:
		_item(ci, held, point, 34)
	elif parcel >= 0:
		var p := from.lerp(carry_at(), minf(1, elapsed/0.17))
		var k := clampf((elapsed-0.38)/0.24, 0, 1)
		p = p.lerp(target(), k) - Vector2(0, sin(k*PI)*48)
		_item(ci, parcel, p, 29)
	effects(ci)

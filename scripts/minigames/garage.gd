extends "res://scripts/minigames/games.gd".Game
## One untimed session, two work bays. Paint and completed work are shared
## with the street. A canceled drag never installs a part.
const A = preload("res://scripts/draw/art.gd")
const Car = preload("res://scripts/draw/motor_art.gd")
const Data = preload("res://scripts/world/adventure_data.gd")
const MUD := [Vector2(-99,-163),Vector2(34,-169),Vector2(-174,-95),Vector2(-58,-77),
	Vector2(69,-89),Vector2(184,-85),Vector2(-137,-38),Vector2(140,-38)]
const FULL := (1<<8)-1
const TOOL_Y := 473
var wash := false
var fitted := 0
var scrub := 0
var rinse := 0
var selected := -1
var hand_at := Vector2.ZERO
var dragging := false
var fitting := -1
var fit_time := 0.0
var fit_from := Vector2.ZERO
var ready := false
var drive := false
var tip := ""
var old_color: Color
var paint_time := 0.0
var wet := false
var pending_save := false
var last_tool := Vector2.ZERO
var finish_at := -1.0


func _init(is_wash: bool) -> void:
	wash = is_wash
	title = "Car Wash" if wash else "Mechanic"
	how = "Scrub each muddy patch, then rinse the foam." if wash else "Drag each part to its fitting point on the car."
	job = false
	no_timer = true
	fun = 10
	pay = 1


func init() -> void:
	var a: Dictionary = G.save.adventures
	fitted = Car.COMPLETE if wash else (a.fitted if a.fitted != Car.COMPLETE else 0)
	if wash and a.rinsed != FULL:
		scrub = a.scrubbed
		rinse = a.rinsed & scrub
	old_color = Data.PAINT[a.paint]
	tip = "Rub the mud with the sponge" if wash else how
	if wash and scrub == FULL: tip = "Rinse the foam with the hose"


func hub() -> Vector2:
	return Vector2(cx()+14,370)


func tray(i: int) -> Vector2:
	return Vector2(cx()+(i-2)*145,TOOL_Y)


func swatch(i: int) -> Vector2:
	return Vector2(cx()-345+i*64,TOOL_Y)


func pattern(i: int) -> Vector2:
	return Vector2(cx()-40+i*73,TOOL_Y)


func keys() -> Vector2:
	return Vector2(cx()+320,TOOL_Y)


func _finish_work() -> void:
	ready = true
	finish_at = t
	tip = "Choose paint and a decal. Tap the key to drive!"
	if G.save.adventures.driving: tip = "Choose paint and a decal. Tap the key to park."
	Snd.sfx("recipe_ready")


func begin_touch(at: Vector2) -> void:
	hand_at = at
	if ready or fitting >= 0: return
	if wash:
		wet = scrub == FULL
		last_tool = at
		dragging = true
		move_tool(at)
		return
	for i in 5:
		if not (fitted & (1<<i)) and at.distance_to(tray(i)) < 62:
			selected = i
			dragging = true
			tip = "Fit the " + Car.PART_NAMES[i] + " on the car"
			Snd.sfx("tap")
			return


func move_tool(at: Vector2) -> void:
	hand_at = at
	if not wash or not dragging or ready: return
	var progress := false
	for i in MUD.size():
		var bit := 1<<i
		if ((rinse if wet else scrub) & bit): continue
		var spot: Vector2 = hub()+MUD[i]
		var nearest := Geometry2D.get_closest_point_to_segment(spot,last_tool,at) if at != last_tool else at
		if spot.distance_to(nearest) > 40: continue
		progress = true
		if wet: rinse |= bit
		else: scrub |= bit
		motion.play(&"splash" if wet else &"steam",spot,Color("#81eaff") if wet else Color.WHITE)
		if wet: score += 1
	last_tool = at
	if not progress: return
	var data: Dictionary = G.save.adventures
	data.scrubbed = scrub
	data.rinsed = rinse
	data.soap = 2 if rinse == FULL else (1 if scrub == FULL else 0)
	pending_save = true
	Snd.sfx("splash" if wet else "sand")
	if rinse == FULL: _finish_work()
	elif scrub == FULL:
		tip = "Rinse the foam with the hose"
		wet = true


func end_stroke() -> void:
	dragging = false
	if pending_save:
		pending_save = false
		G.save_game()


func release_touch(at: Vector2, moved: bool) -> void:
	if ready:
		if not moved: _customize(at)
		return
	if wash:
		if at != hand_at: move_tool(at)
		return
	if selected < 0 or fitting >= 0: return
	if not moved and at.distance_to(tray(selected)) < 62: return
	var dest := selected
	if selected >= 3 and at.distance_to(hub()+Car.PARTS[7-selected]) < 54: dest = 7-selected
	if (fitted & (1<<dest)) or at.distance_to(hub()+Car.PARTS[dest]) > 59:
		tip = "Try the matching socket"
		Snd.sfx("tap")
		return
	fit_from = at if moved else tray(selected)
	fitting = dest
	fit_time = 0.0
	selected = -1


func _customize(at: Vector2) -> void:
	var a: Dictionary = G.save.adventures
	if at.distance_to(keys()) < 64:
		a.driving = not a.driving
		drive = true
		over = true
		Snd.sfx("warble")
		return
	for i in Data.PAINT.size():
		if at.distance_to(swatch(i)) < 32:
			old_color = Data.PAINT[a.paint]
			a.paint = i
			paint_time = 0.48
			Snd.sfx("sizzle")
			G.save_game()
			return
	for i in 4:
		if at.distance_to(pattern(i)) < 36:
			a.decal = i
			motion.play(&"ink",hub()+Car.PARTS[1],Color.WHITE)
			Snd.sfx("pop")
			G.save_game()
			return


func update(dt: float) -> void:
	paint_time = maxf(0,paint_time-dt)
	if fitting >= 0:
		fit_time += dt
		if fit_time >= 0.32 or G.reduced_motion():
			fitted |= 1<<fitting
			G.save.adventures.fitted = fitted
			good(hub().x+Car.PARTS[fitting].x,hub().y+Car.PARTS[fitting].y-38,"plate")
			motion.play(&"ink",hub()+Car.PARTS[fitting],Car.GOLD)
			fitting = -1
			tip = how
			if fitted == Car.COMPLETE: _finish_work()
			G.save_game()


func _bay(ci: CanvasItem) -> void:
	bg(ci,Color("#aadfdc") if wash else Color("#778ca6"))
	for i in range(-6,7):
		var x := cx()+i*92
		A.rr(ci,x-41,63,82,218,7,Color(1,1,1,.12))
		A.rr(ci,x-39,74,78,43,5,Car.ICE)
		A.rr(ci,x-32,77,64,6,2,Color.WHITE)
	ci.draw_rect(Rect2(-500,299,vw+1000,2000),Color("#688092"))
	for i in range(-3,4): A.line(ci,cx()+i*95,299,cx()+i*181,450,Color("#54687f"),3)
	for side in [-1,1]:
		var x: float = cx()+side*308
		A.rr(ci,x-16,123,32,261,9,Car.INK)
		A.rr(ci,x-13,126,21,239,7,Color("#449996") if wash else Color("#ea6650"))
		for j in 6: A.rr(ci,x-10,150+j*16,20,6,3,Car.GOLD)
		A.rr(ci,x-30,371,60,16,7,Car.INK)
		if wash:
			for j in 6:
				var y := 150+j*25
				A.rr(ci,x+side*50-19,y,38,24,11,Color("#75e5d2") if j%2 else Color("#4cb8cd"))
	A.rr(ci,cx()-290,367,580,29,9,Car.INK)
	A.rr(ci,cx()-285,372,570,7,3,Car.GOLD)
	A.rr(ci,cx()-290,77,580,48,22,Color("#fff9e7"))
	A.txt(ci,tip,cx(),101,19,Car.INK)
	ci.draw_rect(Rect2(-500,411,vw+1000,1300),Color("#283650"))
	A.rr(ci,cx()-420,415,840,114,21,Color("#425777"))


func _work(ci: CanvasItem, col: Color) -> void:
	if wash:
		for i in MUD.size():
			if rinse & (1<<i): continue
			var foam := (scrub & (1<<i)) != 0
			var p: Vector2 = hub()+MUD[i]
			for j in 8:
				var spot := p+Vector2.from_angle(j*2.4+i*1.3)*(j*4.7)
				var radius := 22-j*1.8+sin(i*3.1+j*0.8)*3
				ci.draw_circle(spot,radius,Color("#cef6fc") if foam else Color("#80503e"))
				ci.draw_circle(spot+Vector2(-3,-3),radius*.74,Color.WHITE if foam else Color("#a76d46"))
			if foam:
				ci.draw_arc(p,16,2,4,12,Car.ICE,3,true)
			else:
				for j in 5:
					var drop := p+Vector2.from_angle(j*1.74+i)*float(34+j*2)
					ci.draw_circle(drop,3+j%3,Color("#895136"))
		var tool := hand_at if dragging else Vector2(cx(),TOOL_Y)
		if scrub == FULL:
			ci.draw_line(tool+Vector2(24,3),Vector2(cx()+355,414),Car.ICE,9,true)
			A.rr(ci,tool.x-32,tool.y-12,62,24,9,Car.INK)
			A.rr(ci,tool.x-18,tool.y-17,11,34,4,Car.GOLD)
			for j in range(-2,3):
				var offset := 0.0 if G.reduced_motion() else fmod(t*120,26)
				A.circ(ci,tool.x-37-offset-abs(j)*5,tool.y+j*8,4,Car.ICE)
		else:
			A.rr(ci,tool.x-38,tool.y-22,76,51,14,Color("#d59037"))
			A.rr(ci,tool.x-38,tool.y-27,76,47,14,Car.GOLD)
			for j in 6: A.circ(ci,tool.x-22+(j%3)*21,tool.y-12+(j/3)*17,5,Color("#eaa33c"))
		if dragging: A.txt(ci,"Swipe over each patch",cx(),TOOL_Y,21,Color.WHITE)
		return
	for i in 5:
		var p := tray(i)
		if fitted & (1<<i):
			A.star(ci,p.x,p.y,18,Car.GOLD)
			continue
		if fitting == i: continue
		var scale_by: float = [0.48,0.66,1.2,0.79,0.79][i]
		if i == selected:
			ci.draw_arc(hub()+Car.PARTS[i],39,0,TAU,32,Car.GOLD,5,true)
			if dragging: p = hand_at
		Car.part(ci,A.xf(p.x,p.y,scale_by),i,col,G.save.adventures.decal)
	if fitting >= 0:
		var k := fit_time/0.32
		var p := fit_from.lerp(hub()+Car.PARTS[fitting],smoothstep(0,1,k))-Vector2(0,47*sin(k*PI))
		Car.part(ci,A.xf(p.x,p.y,.65+.35*k),fitting,col,G.save.adventures.decal,k*TAU)


func draw(ci: CanvasItem) -> void:
	_bay(ci)
	var a: Dictionary = G.save.adventures
	var color: Color = Data.PAINT[a.paint]
	if paint_time > 0 and not G.reduced_motion():
		color = color.lerp(old_color,paint_time/0.48)
	var pos := hub()
	if ready and not G.reduced_motion():
		pos.y -= 8*absf(sin((t-finish_at)*10))*maxf(0,1-(t-finish_at)*1.6)
	Car.car(ci,Transform2D(0,pos),color,a.decal,fitted)
	if not ready:
		_work(ci,color)
		return
	if not G.reduced_motion():
		for j in 3:
			var p := hub()+Vector2(-144+j*127,-148-sin(j*5)*33)
			A.star(ci,p.x,p.y,5+absf(sin(t*3+j))*9,Color.WHITE,4)
	for i in Data.PAINT.size():
		var p := swatch(i)
		ci.draw_circle(p,31,Color.WHITE if i == a.paint else Car.INK)
		ci.draw_circle(p,25,Data.PAINT[i])
		ci.draw_circle(p-Vector2(6,9),6,Color(1,1,1,0.52))
	for i in 4:
		var p := pattern(i)
		A.rr(ci,p.x-33,p.y-31,66,62,13,Car.GOLD if i==a.decal else Car.INK)
		A.rr(ci,p.x-29,p.y-27,58,54,10,color)
		ci.draw_set_transform_matrix(A.xf(p.x,p.y,.66))
		Car.decal(ci,i)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var key := keys()
	A.rr(ci,key.x-70,key.y-42,140,84,19,Color("#68d8b2"))
	ci.draw_arc(key-Vector2(21,11),13,0,TAU,18,Car.INK,7,true)
	A.line(ci,key.x-10,key.y-11,key.x+29,key.y-11,Car.INK,8)
	for i in 2: A.line(ci,key.x+13+i*12,key.y-11,key.x+13+i*12,key.y+1,Car.INK,6)
	A.txt(ci,"Park" if a.driving else "Drive",key.x,key.y+23,18,Car.INK)

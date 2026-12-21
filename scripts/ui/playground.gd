extends Control
## A walkable clearing. Both art and input use the same four equipment anchors.
const A = preload("res://scripts/draw/art.gd")
const Park = preload("res://scripts/draw/park_art.gd")
const LENGTH := {"swing":4.2, "slide":2.15, "sand":1.18, "bubbles":1.85}
var board := Control.new()
var scenery := Control.new()
var anchors := {}
var feet := Vector2.ZERO
var goal := Vector2.ZERO
var pending := ""
var active := ""
var elapsed := 0.0
var stride := 0.0
var face := 1.0
var castles := 0
var bubbles := []
var hand := -1
var hint: Label
var zoom := 1.0


func open(ui) -> void:
	name = "Playground"
	board.name = "Playfield"
	add_child(scenery)
	add_child(board)
	scenery.draw.connect(_landscape)
	scenery.mouse_filter = MOUSE_FILTER_IGNORE
	board.draw.connect(_paint)
	board.gui_input.connect(_input_field)
	var bar = ui.hbox(14)
	add_child(bar)
	bar.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	bar.offset_top = 9
	bar.offset_left = 18
	bar.offset_right = -14
	bar.add_child(ui.mk_lbl("Playground",24))
	hint = ui.mk_lbl("Tap the play equipment or walk on the grass.",18,ui.INK,280)
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(hint)
	bar.add_child(ui.mk_btn("Park games",ui.YELLOW,ui.place_menu.bind(G.place("park")),18))
	bar.add_child(ui.mk_btn("Back to street",Color.WHITE,ui.close,18))
	resized.connect(_fit)
	ui.enter_location("town_playground",self,hint)
	_fit()


func _fit() -> void:
	if size.x < 1 or size.y < 1: return
	hand = -1
	hint.text = "Tap the play equipment or walk on the grass."
	stride = 0
	var scale_by := minf(size.x/960,size.y/540)
	var height := size.y/scale_by
	var tall := clampf((height-540)/660,0,1)
	var back := 342+257*tall+maxf(height-1200,0)*0.5
	var front := 473+434*tall+maxf(height-1200,0)*0.5
	zoom = 1+0.32*tall
	anchors = {"swing":Vector2(181,back),"slide":Vector2(451+32*tall,back),
		"sand":Vector2(775-45*tall,front),"bubbles":Vector2(112+72*tall,front)}
	for layer in [board,scenery]:
		layer.size = Vector2(960,height)
		layer.scale = Vector2.ONE*scale_by
		layer.position.x = (size.x-960*scale_by)*0.5
		layer.queue_redraw()
	feet = Vector2(392,0.46*back+0.54*front)
	goal = feet
	pending = ""
	active = ""
	bubbles.clear()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#afe177"))


func _at(id: String, local := Vector2.ZERO) -> Vector2:
	return anchors[id]+local*zoom


func _landscape() -> void:
	Park.clearing(scenery,anchors.swing.y-119*zoom,board.size.y)
	A.ell(scenery,468,feet.y+8,349,48*zoom,Color("#f4d690"))
	for i in 13:
		A.ell(scenery,164+i*49,feet.y+sin(i*2.3)*25,5+i%3,3,Color("#e2b974"))
	for id in anchors:
		scenery.draw_set_transform(anchors[id],0,Vector2.ONE*zoom)
		match id:
			"swing": Park.swing(scenery)
			"slide": Park.tower(scenery)
			"sand": Park.sand(scenery)
			"bubbles":
				A.ell(scenery,0,4,65,12,Color("#84c966"))
				A.rr(scenery,-27,-55,54,60,15,Color("#9266bf"))
				A.rr(scenery,-27,-55,47,55,15,Color("#c890e5"))
				A.rr(scenery,-20,-64,40,16,5,Park.DARK)
				A.star(scenery,-3,-24,15,Park.LIGHT)
				Park.bar(scenery,Vector2(2,-60),Vector2(31,-103),7,Park.CORAL)
				scenery.draw_arc(Vector2(38,-116),16,0,TAU,24,Park.CORAL,7,true)
				Park.bubble(scenery,Vector2(3,-97),10)
				Park.bubble(scenery,Vector2(5,-134),17)
	scenery.draw_set_transform_matrix(Transform2D.IDENTITY)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]: hand = -1


func _input_field(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION: return
	var finger := -2
	if e is InputEventScreenTouch: finger = e.index
	elif not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	if e.pressed:
		if hand == -1: hand = finger
	elif hand == finger:
		hand = -1
		if not e.canceled and Rect2(Vector2.ZERO,board.size).has_point(e.position): _tap(e.position)


func _tap(p: Vector2) -> void:
	for b in bubbles:
		if b.age >= 0 and b.pop < 0 and p.distance_to(b.p) < b.r+14:
			b.pop = 0.0
			Snd.sfx("pop")
			return
	var id := ""
	if Rect2(-150,-101,300,155).has_point((p-anchors.sand)/zoom): id = "sand"
	elif Rect2(-58,-161,145,192).has_point((p-anchors.bubbles)/zoom): id = "bubbles"
	elif Rect2(-132,-234,264,263).has_point((p-anchors.swing)/zoom): id = "swing"
	elif Rect2(-106,-265,399,297).has_point((p-anchors.slide)/zoom): id = "slide"
	if id == "" and active == "swing" and p.distance_to(_pose().p) < 64: id = "swing"
	if active == "swing" and id == active:
		if not G.reduced_motion(): elapsed = fmod(elapsed,1.4)
		Snd.sfx("warble")
		return
	if active != "":
		feet = _pose().p
		feet.y = maxf(feet.y, anchors.swing.y)
	active = ""
	pending = id
	match id:
		"swing": goal = anchors.swing
		"slide": goal = _at("slide",Vector2(-70,0))
		"sand": goal = _at("sand",Vector2(-70,18))
		"bubbles": goal = _at("bubbles",Vector2(97,0))
		_:
			goal = p.clamp(Vector2(44,anchors.swing.y-6),Vector2(916,board.size.y-38))
			hint.text = "Tap the swing, slide, sand or bubble wand."
	board.queue_redraw()


func _start() -> void:
	active = pending
	pending = ""
	face = 1
	elapsed = 0.0
	hint.text = {"swing":"Tap the swing again to keep going!", "slide":"Up the ladder and down the slide!",
		"sand":"Dig again to build the castle.", "bubbles":"Pop the floating bubbles!"}[active]
	if active == "sand":
		castles = castles%3+1
		if castles == 3: hint.text = "A castle! Tap the sand to start a new one."
		Snd.sfx("sand")
	elif active == "bubbles":
		bubbles.clear()
		for i in 9:
			bubbles.append({"age":-i*0.12,"p":feet, "pop":-1.0,"r":13+(i*7)%17,"i":i})
		Snd.sfx("warble")
	else: Snd.sfx("pop")


func _process(dt: float) -> void:
	if anchors.is_empty() or not is_visible_in_tree(): return
	if active == "" and pending == "" and feet == goal and bubbles.is_empty(): return
	if active == "" and feet != goal:
		var before := feet
		feet = feet.move_toward(goal,dt*540*zoom)
		stride += feet.distance_to(before)*0.043/zoom
		face = -1 if feet.x < before.x else 1
		if feet == goal: stride = 0
	if active == "" and feet == goal and pending != "": _start()
	if active != "":
		elapsed += dt
		if elapsed >= LENGTH[active]:
			if active == "slide":
				feet = _at("slide",Vector2(284,24))
				Snd.sfx("step")
			goal = feet
			active = ""
			hint.text = "Tap another ride or play again."
	for b in bubbles:
		b.age += dt
		if b.pop >= 0: b.pop += dt
		var rise: float = 1.0 if G.reduced_motion() else maxf(0,b.age)
		b.p = _at("bubbles",Vector2(157+rise*(49+b.i*6)+sin(b.i*3+rise*2)*22,-78-rise*70-b.i*7))
		if G.reduced_motion(): b.p = _at("bubbles",Vector2(149+b.i%5*56,-104-floori(b.i/5.0)*57))
	if not bubbles.is_empty(): bubbles = bubbles.filter(func(b): return b.age < 3.9 and b.pop < 0.19)
	board.queue_redraw()


func _angle() -> float:
	if active != "swing" or G.reduced_motion(): return 0.0
	return -0.62*sin(TAU*elapsed/1.4)*minf(1,elapsed*3)*minf(1,(4.2-elapsed)*2)


func _pose() -> Dictionary:
	var p := feet
	var seated := false
	var reach := 0.0
	var tilt := 0.0
	var walk := stride
	var reduced := G.reduced_motion()
	match active:
		"swing":
			p = _at("swing",Vector2(0,-187)+Vector2(0,161).rotated(_angle()))
			seated = true
			reach = 1.14
			tilt = _angle()*0.72
		"slide":
			var k := elapsed/2.15
			if reduced: k = 0.45 if k<0.5 else 0.9
			if k < 0.45:
				var climb := k/0.45
				p = _at("slide",Vector2(-70,0).lerp(Vector2(5,-141),climb))
				walk = climb*PI*6
				reach = 0.95
			elif k < 0.9:
				var u := (k-0.45)/0.45
				seated = true
				reach = 0.87
				tilt = -sin(PI*u)*0.21
				p = _at("slide",Park.chute(u*u*(2-u))+Vector2(0,18))
			else:
				var u := (k-0.9)*10
				p = _at("slide",Vector2(250+34*u,6+18*u-20*sin(PI*u)))
		"sand":
			reach = 0.55+sin(elapsed*TAU*1.7)*0.34
			tilt = sin(elapsed*PI)*0.14
		"bubbles": reach = 1.25
	return {"p":p, "seated":seated, "reach":reach, "walk":0.0 if reduced else walk,
		"tilt":0.0 if reduced else tilt, "shadow":not seated}


func _paint() -> void:
	var seat := _at("swing",Vector2(0,-187)+Vector2(0,144).rotated(_angle()))
	for side in [-1,1]:
		var a := _at("swing",Vector2(side*42,-190))
		var b := seat+Vector2(side*42*zoom,0)
		Park.bar(board,a,b,5*zoom,Park.DARK)
		Park.bar(board,a+Vector2(1,0),b+Vector2(1,0),2*zoom,Park.LIGHT)
		board.draw_circle(a,6*zoom,Park.GOLD)
	board.draw_set_transform(anchors.sand,0,Vector2.ONE*zoom)
	var rise := smoothstep(0.18,0.86,elapsed) if active == "sand" and not G.reduced_motion() else 1.0
	Park.castle(board,castles,rise)
	board.draw_set_transform_matrix(Transform2D.IDENTITY)
	board.draw_set_transform(seat,0,Vector2.ONE*zoom)
	A.rr(board,-49,-1,98,16,8,Color("#a33847"))
	A.rr(board,-49,-5,98,13,6,Park.CORAL)
	board.draw_set_transform_matrix(Transform2D.IDENTITY)
	var pose := _pose()
	if not G.me().is_empty():
		var base := A.xf(pose.p.x,pose.p.y,0.75*zoom,face)*Transform2D(pose.tilt,Vector2.ZERO)
		A.draw_char(board,G.me(),base,pose)
		board.draw_set_transform_matrix(Transform2D.IDENTITY)
	if active == "sand":
		var k := 0.5 if G.reduced_motion() else absf(sin(elapsed*5.3))
		var tip := feet+Vector2(59,-44+38*k)*zoom
		Park.bar(board,feet+Vector2(30,-45)*zoom,tip,6,Park.DARK)
		A.ell(board,tip.x,tip.y,13,8,Park.CORAL)
		if not G.reduced_motion():
			for i in 7:
				var u := fmod(elapsed*1.7+i*0.15,1)
				board.draw_circle(tip+Vector2(11+u*40,-sin(PI*u)*(30+i*4)),4,Park.GOLD)
	if active == "bubbles":
		var wand := feet+Vector2(56,-78)*zoom
		Park.bar(board,feet+Vector2(40,-65)*zoom,wand,5,Park.CORAL)
		board.draw_arc(wand,14*zoom,0,TAU,22,Park.CORAL,4,true)
	for b in bubbles:
		if b.age < 0: continue
		if b.pop < 0: Park.bubble(board,b.p,b.r)
		elif not G.reduced_motion():
			for i in 6:
				board.draw_circle(b.p+Vector2.from_angle(i*TAU/6)*(b.r+b.pop*90),4-b.pop*19,Color.WHITE)

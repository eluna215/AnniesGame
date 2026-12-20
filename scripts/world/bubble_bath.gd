extends Control
## A face-and-hands wash in the home bathtub. All progress is local to this visit.
const Art = preload("res://scripts/draw/art.gd")
const BASE := Vector2(820,382)
const INK := Color("#30425e")
const WHITE := Color("#fffdf8")
const SPOTS := [Vector2(365,174),Vector2(455,174),Vector2(215,207),Vector2(605,207)]
const SHOWER := Vector2(718,85)
var clean := [false,false,false,false]
var held := -1
var cursor := Vector2.ZERO
var was := Vector2.ZERO
var time := 0.0
var rinse := -1.0
var cloth := 0.0
var foam: Control
var head: Control
var scene


func open(ui) -> void:
	name = "BubbleBath"
	scene = preload("res://scripts/ui/play_floor.gd").new()
	scene.mount(ui,"Bubble bath","bubble_bath",self,BASE,"Rub the muddy spots, then tap the shower.",false)
	scene.footer.add_child(ui.mk_btn("Done",Color.WHITE,func():
		load("res://scripts/ui/home_rooms.gd").open(ui,"bathroom"),17))
	mouse_filter = MOUSE_FILTER_STOP
	# This viewport ends at the chin. Only the face can appear above the water.
	var frame := Control.new()
	frame.clip_contents = true
	frame.position = Vector2(270,0)
	frame.size = Vector2(280,216)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(frame)
	head = ui.mk_pic(frame.size,_portrait)
	head.size = frame.size
	head.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(head)
	foam = ui.mk_pic(BASE,_front)
	foam.size = BASE
	foam.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(foam)
	get_viewport().size_changed.connect(_cancel)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_cancel()


func _cancel() -> void:
	held = -1
	cloth = 0.0


func _gui_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION: return
	var finger := -2
	if e is InputEventScreenDrag or e is InputEventScreenTouch: finger = e.index
	elif not (e is InputEventMouseMotion or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)): return
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if finger != held: return
		var steps := clampi(ceili(was.distance_to(e.position)/18),1,60)
		for n in steps: _wash(was.lerp(e.position,(n+1.0)/steps))
		was = e.position
	elif e.pressed and held == -1:
		held = finger
		was = e.position
		if was.distance_to(SHOWER) < 70:
			if not false in clean and rinse < 0:
				rinse = 0
				Snd.sfx("splash")
				scene.label.text = "All clean! Tap the duck to play again."
			else: Snd.sfx("pop")
		elif was.distance_to(Vector2(120,220))<62:
			Snd.sfx("pop")
			if rinse >= 1:
				clean.fill(false)
				rinse = -1.0
				scene.label.text = "Rub the muddy spots, then tap the shower."
		else: _wash(was)
	elif finger == held:
		held = -1
	accept_event()


func _wash(at: Vector2) -> void:
	if rinse >= 0 or not false in clean: return
	cursor = at
	cloth = 0.3
	for j in 4:
		if clean[j] or at.distance_to(SPOTS[j]) > (39 if j<2 else 54): continue
		clean[j] = true
		Snd.sfx("pop")
		if not false in clean:
			scene.label.text = "Tap the shower to rinse the bubbles."
		else: scene.label.text = "Keep washing! %d of 4 clean." % clean.count(true)


func _process(dt: float) -> void:
	if not is_instance_valid(foam): return
	time += dt
	cloth = maxf(0,cloth-dt)
	if rinse>=0 and rinse<1:
		rinse = 1 if G.reduced_motion() else minf(1,rinse+dt*0.84)
		if rinse == 1:
			head.queue_redraw()
			Snd.sfx("bath_clean")
	foam.queue_redraw()


func _draw() -> void:
	Art.rr(self,0,0,820,382,24,Color("#c0e5dd"))
	for y in range(50,314,52): Art.line(self,0,y,820,y,WHITE,3)
	for x in range(47,810,52): Art.line(self,x,0,x,315,WHITE,3)
	Art.rr(self,54,52,152,11,5,INK)
	for j in 2:
		var x := 69+j*61
		Art.rr(self,x,46,58,87,9,Color("#fa8a86") if j==0 else Color("#fabb58"))
		Art.rr(self,x,109,58,9,4,WHITE)
	Art.rr(self,746,41,13,234,6,Color("#547d98"))
	Art.rr(self,708,40,51,15,6,Color("#547d98"))
	Art.rr(self,708,40,14,46,6,Color("#547d98"))
	Art.ell(self,410,346,322,26,Color("#8eb7b2"))
	Art.rr(self,53,203,714,147,67,Color("#87bfd9"))
	Art.ell(self,410,212,356,63,WHITE)
	Art.ell(self,410,220,337,53,Color("#68d0eb"))


func _portrait(ci: CanvasItem) -> void:
	var look := G.me().duplicate()
	look.hat = "none"
	look.acc = "none"
	if rinse >= 1:
		look.eyes = "happy"
		look.mouth = "grin"
	Art.draw_char(ci,look,Art.xf(140,345,1.75),{"shadow":false})


func _front(ci: CanvasItem) -> void:
	var t := 0.0 if G.reduced_motion() else time
	# The water and bubbles are foreground art. The hands are drawn separately.
	Art.ell(ci,410,238,274,31,Color("#68d0eb"))
	for j in 2:
		var x := 215+390*j
		var skin := Color(G.me().skin)
		Art.ell(ci,x,209,38,40,skin)
		for n in 4: Art.rr(ci,x-34+n*17,155+absi(n-2)*6,16,52,8,skin)
		Art.circ(ci,x+(35 if j==0 else -35),205,16,skin)
	# A little crest of foam nestles under the chin.
	for n in 7:
		var px := 344+n*22
		var py := 215+sin(t*1.4+n)*2
		Art.circ(ci,px,py,17,WHITE)
		Art.circ(ci,px,py,12,Color("#d9f7ff"))
		Art.circ(ci,px-4,py-5,4,WHITE)
	for j in 29:
		var x := 81+j*23.5
		var y := 240+sin(t*1.7+j*1.4)*4+cos(j)*9
		Art.circ(ci,x,y,18+(j%4)*3,WHITE)
		Art.circ(ci,x-4,y-3,10+(j%4)*3,Color("#d9f7ff"))
		Art.circ(ci,x-8,y-7,5,WHITE)
	var bob := 4*sin(t*2)
	Art.ell(ci,120,224+bob,32,20,Color("#ffe454"))
	Art.circ(ci,130,201+bob,19,Color("#ffe454"))
	Art.ell(ci,149,205+bob,10,6,Color("#ef8546"))
	Art.circ(ci,136,197+bob,4,INK)
	Art.rr(ci,42,258,736,29,14,WHITE)
	Art.rr(ci,276,300,268,41,20,WHITE)
	Art.txt(ci,"Sparkling clean!" if rinse>=1 else ("Rinse time!" if not false in clean else "Wash face and hands"),410,320,19,INK)
	for i in 4:
		var p: Vector2 = SPOTS[i]
		if not clean[i]:
			Art.ell(ci,p.x,p.y,15,9,Color("#955e3e"))
			Art.circ(ci,p.x-8,p.y-8,6,Color("#b3744e"))
			Art.circ(ci,p.x+14,p.y+7,4,Color("#774433"))
		elif rinse < 0.93:
			for n in 5:
				var q := p+Vector2.from_angle(n*1.27+t*0.5)*13
				Art.circ(ci,q.x,q.y,(1-maxf(0,rinse))*(8+n),WHITE)
				Art.circ(ci,q.x-1,q.y-2,(1-maxf(0,rinse))*(5+n),Color("#a8e7ff"))
		elif rinse>=1: Art.star(ci,p.x-15,p.y-8,9+sin(t*3),WHITE,4)
	if not false in clean and rinse<0:
		ci.draw_arc(SHOWER,53+4*sin(t*4),0,TAU,40,Color("#ffb732"),6,true)
	Art.dome(ci,715,84,34,Color("#5799b8"))
	Art.rr(ci,674,81,82,14,7,INK)
	for n in 5:
		Art.ell(ci,684+n*15,107,4,6,Color("#3798d7"))
	if rinse>=0 and rinse<1:
		for n in 51:
			var d := fposmod(2.3*rinse+n*0.17,1)
			var dest: Vector2 = SPOTS[n%4]+Vector2(sin(n)*42,22)
			var at := SHOWER.lerp(dest,d)-Vector2(0,70*sin(d*PI))
			Art.ell(ci,at.x,at.y,4,7,Color("#419ee8"))
	if cloth>0:
		Art.rr(ci,cursor.x-27,cursor.y-18,54,37,16,Color("#edaf38"))
		Art.rr(ci,cursor.x-27,cursor.y-23,54,37,16,Color("#ffe477"))
		for x in [-13,0,13]: Art.circ(ci,cursor.x+x,cursor.y-8,4,Color("#e6b442"))

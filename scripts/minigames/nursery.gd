extends "res://scripts/minigames/shift.gd"
## Babies pause at the safety line until a helper comes. No injury, loss
## of earned stars or penalties for needing time to decide.
var kids := []
var clock := 0.0
var next := 1.0
var routes := []
var open := [0.0,0.0,0.0]
const COLORS := [Color("#ff8c82"),Color("#66b2db"),Color("#a68ada")]
const DANGERS := ["open drawer","puddle","wobbly blocks"]


func _init() -> void:
	start_shift("Daycare helpers","Bring crawling babies back to the play mat, or tap what they're heading for to make it safe.",480,392)


func init() -> void:
	feet = Vector2(cx()-144,351)
	goal = feet
	routes = [0,1,2]
	routes.shuffle()
	for i in 3:
		kids.append({"skin":Color(G.random_char().skin),"route":-1,"progress":0.0,"rest":0.0,"returning":false})
	_send(0)


func danger(i: int) -> Vector2:
	return Vector2(cx()+(i-1)*305,247 if i!=1 else 206)


func home(i: int) -> Vector2:
	return Vector2(cx()+(i-1)*154,435)


func baby(i: int) -> Vector2:
	var b: Dictionary = kids[i]
	if b.route<0: return home(i)
	return home(i).lerp(danger(b.route)+Vector2(0,66),b.progress)


func _send(i: int) -> void:
	if routes.is_empty():
		routes = [0,1,2]
		routes.shuffle()
	for zone in routes:
		if kids.any(func(k):return k.route==zone): continue
		kids[i].route = zone
		routes.erase(zone)
		return


func _save(i: int) -> void:
	var b: Dictionary = kids[i]
	if b.route<0 or b.returning: return
	# Stand beside the hazard so another baby and its target stay visible.
	walk_to(Vector2(cx()+(-144 if b.route==0 else 144),351),351)
	b.returning = true
	reward(baby(i)-Vector2(0,31))


func press(at: Vector2) -> void:
	super(at)
	for i in 3:
		var b: Dictionary = kids[i]
		if b.route<0 or b.returning: continue
		if at.distance_to(baby(i))<54:
			grab = i
			return
		if at.distance_to(danger(b.route))<76:
			_save(i)
			return
	walk_to(at,350)


func drop(at: Vector2) -> void:
	if grab<0: return
	if (at.y>370 and absf(at.x-cx())<297) or at.distance_to(baby(grab))<55: _save(grab)


func update(dt: float) -> void:
	super(dt)
	clock += dt
	next -= dt
	var free := []
	var active := 0
	for i in 3:
		var b: Dictionary = kids[i]
		if b.returning:
			b.progress = move_toward(b.progress,0,dt*1.7)
			if b.progress==0:
				b.route = -1
				b.rest = 1.35
				b.returning = false
		elif b.route>=0:
			active += 1
			if i!=grab: b.progress = minf(1,b.progress+dt*(.13+.019*score))
		else:
			b.rest = maxf(0,b.rest-dt)
			if b.rest<=0: free.append(i)
	for i in 3:
		var target := 1.0 if kids.any(func(k):return k.route==i and not k.returning) else 0.0
		open[i] = target if G.reduced_motion() else move_toward(open[i],target,dt*3.5)
	if score>=9:
		if cheer<=0: over = true
	elif next<=0 and active<mini(1+score/3,9-score) and not free.is_empty():
		_send(free.pick_random())
		next = 1.3


func _kid(ci: CanvasItem,i: int) -> void:
	var b: Dictionary = kids[i]
	var at := pointer if i==grab else baby(i)
	var busy: bool = b.route>=0 and not b.returning
	var swing: float = sin(clock*11+i)*6 if busy and not G.reduced_motion() else 0.0
	ci.draw_set_transform(at,0)
	A.ell(ci,0,39,42,8,Color("#6d48633d"))
	for side in [-1,1]:
		A.ell(ci,side*19,31+side*swing,11,10,WHITE)
		A.circ(ci,side*26,14-side*swing,9,b.skin)
	A.ell(ci,0,15,25,23,COLORS[i])
	A.heart(ci,0,17,.8,WHITE)
	A.circ(ci,0,-13,30,b.skin)
	ci.draw_arc(Vector2(-2,-42),8,1,6,17,INK,4,true)
	for side in [-1,1]:
		A.ell(ci,side*10,-15,3,5,INK)
		A.ell(ci,side*18,-7,5,3,Color("#ff968a"))
	ci.draw_arc(Vector2(0,-9),6,.3,PI-.3,11,INK,2,true)
	if busy:
		A.circ(ci,29,-40,16,RED)
		A.txt(ci,"!",29,-40,23,Color.WHITE)
	elif b.rest>0 or b.returning: A.heart(ci,28,-45,1.3,RED)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func draw(ci: CanvasItem) -> void:
	room(ci,Color("#ffdcad"),Color("#e6bb91"))
	var hint := "Keep the babies on the mat."
	for b in kids:
		if b.route>=0 and not b.returning:
			hint = "Tap the "+DANGERS[b.route]+" or bring the baby back."
			break
	banner(ci,hint,"%d / 9 safe" % score)
	A.ell(ci,cx(),448,321,84,TEAL)
	A.ell(ci,cx(),442,310,79,Color("#8cddd2"))
	for i in range(7): A.star(ci,cx()-189+63*i,493,10,WHITE)
	for i in 3:
		var p := danger(i)
		var active := kids.any(func(b):return b.route==i and not b.returning)
		if active:
			ci.draw_circle(p,69,Color("#ffe998"))
			ci.draw_arc(p,71,0,TAU,36,RED,4,true)
		match i:
			0:
				A.rr(ci,p.x-67,p.y-65,134,110,8,Color("#98543f"))
				for j in 2:
					var w: float = 13*open[i] if j==1 else 0.0
					A.rr(ci,p.x-60-w,p.y-58+j*48+w,120+2*w,45,6,Color("#d98955"))
					A.circ(ci,p.x,p.y-35+j*48+w,6,WHITE)
			1:
				# A tipped drinking cup with a shrinking spill.
				A.rr(ci,p.x-91,p.y+26,182,62,11,Color("#ba7155"))
				A.rr(ci,p.x-80,p.y+41,160,37,6,Color("#e59c72"))
				for side in [-1,1]:
					A.circ(ci,p.x+side*48,p.y+58,6,WHITE)
				A.rr(ci,p.x-98,p.y+17,196,25,9,WHITE)
				var k: float = open[i]
				if k>0:
					A.ell(ci,p.x+9,p.y+30,63*k,18*k,BLUE)
					A.ell(ci,p.x+39,p.y+42,21*k,10*k,BLUE)
					A.ell(ci,p.x-17,p.y+26,14*k,4*k,WHITE)
					A.circ(ci,p.x+17,p.y+5+fmod(clock*50,20)*int(not G.reduced_motion()),5*k,BLUE)
				ci.draw_set_transform(p+Vector2(-15,-2),k*1.95)
				ci.draw_arc(Vector2(20,0),14,-PI/2,PI/2,14,RED,8,true)
				A.rr(ci,-23,-22,46,52,9,RED)
				A.ell(ci,0,-22,24,9,WHITE)
				A.ell(ci,0,-22,19,6,BLUE)
				A.star(ci,0,4,12,GOLD)
				ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			2:
				for j in 3:
					var off := sin(clock*4)*j*6 if active and not G.reduced_motion() else 0.0
					var x := p.x+off+44*(j-1)*(1.0-float(open[i]))
					var y := p.y-j*42*float(open[i])+10
					A.rr(ci,x-22,y-21,44,42,6,COLORS[j])
					A.star(ci,x,y,14,WHITE)
	worker(ci,.78)
	for i in 3:
		if grab!=i: _kid(ci,i)
	if grab>=0: _kid(ci,grab)

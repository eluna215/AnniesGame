extends "res://scripts/minigames/games.gd".Game
## Each row has at least one clear lane. Collision and projection use the
## same distance to the runner, including when a frame crosses a whole row.
const A = preload("res://scripts/draw/art.gd")
const Park = preload("res://scripts/draw/park_art.gd")
const Y := 441.0
const SKY := 167.0
const INK := Color("#33415c")
const COLORS := [Color("#ff5362"), Color("#ffc337"), Color("#51db94")]
var pos := 0.0
var light := "green"
var lt := 2.4
var red_age := 0.0
var run := false
var walk := 0.0
var caught := 0.0
var lane := 0
var across := 0.0
var air := 0.0
var start := Vector2.ZERO
var fingers := {}
var rows := []
var message := ""


func _init() -> void:
	title = "Red Light, Green Light"
	how = "Hold to run. Slide left or right to change lanes, swipe up to jump. Let go on red! Jump over logs and steer around the tall bushes."
	job = false
	fun = 30
	pay = 6
	time = 120


func init() -> void:
	rows.clear()
	for i in 4:
		var obstacle := randi_range(-1,1)
		var spare := -2
		if i>0 and randf()<minf(.75,.2+score*.1):
			spare = (obstacle+1+randi_range(0,1)+1)%3-1
		rows.append({"at":.196+.212*i+randf_range(-.017,.017),"log":obstacle,"bush":spare,"passed":false})


func set_light(value: String) -> void:
	light = value
	red_age = 0
	lt = randf_range(1.9,3.4) if value=="green" else (.76 if value=="yellow" else randf_range(1.2,2.1))
	Snd.sfx("good" if value=="green" else "tap")


func steer(direction: int) -> void:
	if caught>0: return
	if direction:
		lane = clampi(lane+direction,-1,1)
	elif air<=0:
		air = .78
		Snd.sfx("pop")


func key_down(key: Key) -> void:
	match key:
		KEY_LEFT,KEY_A: steer(-1)
		KEY_RIGHT,KEY_D: steer(1)
		KEY_UP,KEY_W: steer(0)


# Keep the running finger while a second thumb taps a direction.
func touch(index: int,at: Vector2,first: bool) -> void:
	if not first:
		if fingers.has(index): move(at.x,at.y)
	elif fingers.is_empty():
		fingers[index] = true
		down(at.x,at.y)
	elif at.y>452 and absf(at.x-cx())<194:
		steer(clampi(roundi((at.x-cx())/119),-1,1))


func release_finger(index: int) -> void:
	if fingers.has(index): up()


func down(x: float,y: float) -> void:
	start = Vector2(x,y)
	if y<78 or caught>0: return
	if y>452 and absf(x-cx())<194:
		steer(clampi(roundi((x-cx())/119),-1,1))
	run = true


func move(x: float,y: float) -> void:
	if not run: return
	var diff := Vector2(x,y)-start
	if diff.y < -38 and absf(diff.y)>absf(diff.x):
		steer(0)
		start = Vector2(x,y)
	elif absf(diff.x)>54:
		steer(signi(int(diff.x)))
		start = Vector2(x,y)


func up() -> void:
	fingers.clear()
	run = false


func height() -> float:
	return sin(PI*air/.78)*109


func update(dt: float) -> void:
	lt -= dt
	if lt<=0: set_light({"green":"yellow","yellow":"red","red":"green"}[light])
	if light=="red": red_age += dt
	caught = maxf(0,caught-dt)
	across = move_toward(across,lane,dt*6.6)
	air = maxf(0,air-dt)
	if caught>0 or not (run or Input.is_key_pressed(KEY_SPACE)):
		walk = 0
		return
	if light=="red" and red_age>.3:
		message = "Red light! Back to the start"
		pos = 0
		for row in rows: row.passed = false
		caught = .85
		run = false
		Snd.sfx("bad")
		return
	pos += dt/5.3
	walk += dt*14
	for row in rows:
		if row.passed or row.at>pos: continue
		var bush := absf(across-row.bush)<.55
		if bush or (absf(across-row.log)<.55 and height()<38):
			message = "Go around the bush!" if bush else "Jump or switch lanes!"
			pos = row.at-.134
			caught = .6
			run = false
			Snd.sfx("bad")
			return
		row.passed = true
		Snd.sfx("tap")
	if pos>=1:
		pos = 0
		good(cx(),260)
		init()


func _depth(distance: float) -> float:
	return 1/(1+distance*7.2)


func _road(ci: CanvasItem) -> void:
	bg(ci,Color("#91d8f4"))
	ci.draw_rect(Rect2(-100,SKY,vw+200,1600),Color("#9ad06d"))
	A.circ(ci,cx()+310,103,41,Color("#ffec9c"))
	for i in 7:
		A.ell(ci,cx()-610+i*200,SKY,160,52+(i%2)*18,Color("#69b98d"))
	A.polyf(ci,[cx(),SKY-3,cx()+610,540,cx()-610,540],Color("#944e38"))
	A.polyf(ci,[cx(),SKY,cx()+578,540,cx()-578,540],Color("#e89562"))
	for side in [-1,1]:
		for j in range(9,0,-1):
			var d := _depth((j-fmod(pos*13,1))/14)
			Park.tree(ci,cx()+side*615*d,SKY+(Y-SKY)*d,d*.9)
		for j in range(16,-1,-1):
			var dist := (j-fmod(pos*27,1))/27
			var d := _depth(dist)
			var end := _depth(dist+.023)
			A.line(ci,cx()+side*139*d,SKY+(Y-SKY)*d,cx()+side*139*end,SKY+(Y-SKY)*end,Color("#ffedbe"),maxf(1,d*8))
		var edge: int = side*403
		A.line(ci,cx(),SKY,cx()+edge*1.4,SKY+(Y-SKY)*1.4,Color("#ffda8d"),5)
	var f := _depth(1-pos)
	for i in 18:
		for j in 2:
			A.rr(ci,cx()+(i-9)*44*f,SKY+(Y-SKY+j*15)*f,45*f,16*f,0,INK if (i+j)%2==0 else Color.WHITE)


func _obstacle(ci: CanvasItem,row: Dictionary) -> void:
	var dist: float = row.at-pos
	if dist < -.027: return
	var z := _depth(dist)
	for track in [row.log,row.bush]:
		if track == -2: continue
		ci.draw_set_transform(Vector2(cx()+track*273*z,SKY+(Y-SKY)*z),0,Vector2.ONE*z)
		A.ell(ci,0,1,99,14,Color("#402f4740"))
		if track==row.log:
			A.rr(ci,-92,-58,184,58,20,Color("#8b4932"))
			A.rr(ci,-91,-55,174,41,19,Color("#c37843"))
			for i in [-1,1]:
				A.rr(ci,i*49-10,-55,17,51,7,Color("#f8b951"))
				A.ell(ci,i*83,-30,11,24,Color("#ffcb7c"))
			A.polyf(ci,[-23,-24,0,-48,23,-24,10,-24,10,-11,-10,-11,-10,-24],Color.WHITE)
		else:
			A.rr(ci,-82,-118,164,114,20,Color("#865042"))
			for i in 5:
				var p := Vector2((i-2)*32,-71-(i%2)*30)
				ci.draw_circle(p,43,Color("#2c9164"))
				ci.draw_circle(p-Vector2(0,17),38,Color("#65bd55"))
				Park.flower(ci,p,16,Color("#ff8294"))
			A.rr(ci,-80,-42,160,21,5,Color("#da8e5c"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func draw(ci: CanvasItem) -> void:
	_road(ci)
	for i in range(rows.size()-1,-1,-1): _obstacle(ci,rows[i])
	var x := cx()+273*across
	A.ell(ci,x,Y,56-height()*.19,12,Color("#512d4740"))
	var pose := A.xf(x,Y-height(),.82)
	if not G.reduced_motion(): pose = pose.rotated_local((lane-across)*.14)
	A.draw_char(ci,G.me(),pose,{"rear":true,"walk":0 if G.reduced_motion() else walk,"jump":height()/109,"shadow":false})
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	A.rr(ci,cx()-130,73,260,62,24,INK)
	var on := ["red","yellow","green"].find(light)
	for i in 3:
		var px := cx()-94+50*i
		A.circ(ci,px,104,22,Color.WHITE if i==on else Color("#232d42"))
		A.circ(ci,px,104,18,COLORS[i] if i==on else COLORS[i].darkened(.7))
	A.txt(ci,["STOP","WAIT","GO"][on],cx()+70,104,23,Color.WHITE)
	A.rr(ci,cx()-127,141,254,9,4,INK)
	A.rr(ci,cx()-126,142,4+248*pos,7,3,Color("#ffd45c"))
	for i in [-1,0,1]:
		var p := Vector2(cx()+119*i,490)
		ci.draw_circle(p,36,INK)
		ci.draw_circle(p-Vector2(0,4),34,Color("#fff6d9"))
		ci.draw_set_transform(p-Vector2(0,4),i*PI/2)
		A.polyf(ci,[0,-22,22,1,10,1,10,19,-10,19,-10,1,-22,1],INK)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	# The nearest log passes behind the runner's head in this perspective.
	# Keep its instruction visible until contact, including in the center lane.
	if caught<=0 and pos>0:
		for row in rows:
			if row.passed: continue
			if row.at-pos<.17 and lane in [row.log,row.bush] and (lane==row.bush or air<=0):
				var label := "Switch lanes!" if lane==row.bush else "Jump!"
				var y := 219.0 if air<=0 else 178.0
				A.rr(ci,x-83,y-20,166,40,19,INK)
				A.txt(ci,label,x,y,20,Color.WHITE)
			break
	if caught>0 or (not run and pos==0):
		A.rr(ci,cx()-224,194,448,45,21,Color("#fff8db"))
		A.txt(ci,message if caught>0 else "Hold to run • Swipe to steer or jump",cx(),216,20,INK)

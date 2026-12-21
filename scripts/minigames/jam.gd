extends "res://scripts/minigames/games.gd".Game
## Full-size instruments. Echo uses the same pads, string plucks and key
## strikes as free play. Notes belong to this round, never a detached timer.
const A = preload("res://scripts/draw/art.gd")
const Piano = preload("res://scripts/minigames/piano.gd")
const GOLD := Color("#ffd066")
const INK := Color("#303557")
const PAPER := Color("#fff7e4")
const PADS := [Vector2(-238,242),Vector2(-118,284),Vector2(0,407),Vector2(118,284),Vector2(238,242)]
const NAMES := {"drums":"Drum room","keys":"Piano room","guitar":"Guitar room"}
const STRINGS := [40,45,50,55,59,64]
const DRUMS := ["hat","tom","kick","snare","crash"]
var kind := ""
var fingers := {}
var flashes := []
var song := []
var mode := "free"
var wait := 0.0
var cursor := 0
var last := -1


func _init(instrument: String) -> void:
	kind = instrument
	title = NAMES[kind]
	how = "Make up a tune, or tap Echo to copy a pattern and earn stars."
	job = false
	fun = 18
	no_timer = true
	flashes.resize(13)
	flashes.fill(0.0)


func key_pos(i: int) -> Vector2:
	if kind=="drums": return Vector2(cx(),0)+PADS[i]
	if kind=="guitar": return Vector2(cx()-152,211+i*50)
	return Vector2(cx()+(Piano.KEY_CENTERS[i]-4)*86,269 if i in Piano.BLACK_KEYS else 420)


func hit(at: Vector2) -> int:
	if kind=="drums":
		for i in PADS.size():
			var d := at-key_pos(i)
			if i in [0,4]: d.y *= 1.7
			if d.length()<(97 if i==2 else 78): return i
	elif kind=="keys":
		if absf(at.x-cx())>=344 or at.y<200 or at.y>479: return -1
		if at.y<351:
			for i in Piano.BLACK_KEYS:
				if absf(at.x-key_pos(i).x)<28: return i
		return Piano.WHITE_KEYS[int((at.x-cx()+344)/86)]
	elif absf(at.x-cx())<375 and at.y>=186 and at.y<486:
		return int((at.y-186)/50)
	return -1


func _sound(i: int) -> void:
	flashes[i] = .38
	last = i
	match kind:
		"drums": Snd.instrument_note([7100,155,74,210,4400][i],[.16,.36,.31,.24,.53][i],DRUMS[i],.35)
		"keys": Snd.piano_note(i)
		"guitar": Snd.instrument_note(Snd.midi(STRINGS[i]),.96,"string",.31)
	motion.play(&"note",key_pos(i)-Vector2(0,28),GOLD)


func echo() -> void:
	song.clear()
	var choices: Array = Piano.WHITE_KEYS if kind=="keys" else range(5 if kind=="drums" else 6)
	for i in mini(7,3+score): song.append(choices.pick_random())
	_replay()


func _replay() -> void:
	mode = "listen"
	cursor = 0
	wait = .35
	fingers.clear()


func strike(i: int) -> void:
	if mode in ["listen","cheer"] or i<0: return
	_sound(i)
	if mode!="repeat": return
	if song[cursor]!=i:
		_replay()
		wait = .86
		return
	cursor += 1
	if cursor==song.size():
		good(cx(),210)
		mode = "cheer"
		wait = 1.25


func touch(index: int,at: Vector2,first: bool) -> void:
	if first and at.y>=70 and at.y<141:
		if at.x>cx()+221 and at.x<cx()+434:
			if mode=="free": echo()
			else:
				mode = "free"
				song.clear()
				fingers.clear()
		elif mode=="repeat" and absf(at.x-cx())<210: _replay()
		return
	var i := hit(at)
	var old: int = fingers.get(index,-1)
	fingers[index] = i
	if i<0 or old==i: return
	if kind=="guitar" and old>=0 and mode=="free":
		# Strums still catch intermediate strings between sparse touch events.
		var direction := signi(i-old)
		for j in range(old+direction,i,direction): strike(j)
	strike(i)


func down(x: float,y: float) -> void:
	touch(-1,Vector2(x,y),true)


func release_finger(index: int) -> void:
	fingers.erase(index)


func up() -> void:
	fingers.clear()


func key_down(key: Key) -> void:
	if kind=="keys": strike(Piano.KEY_CODES.find(key))
	elif key>=KEY_1 and key<KEY_1+(5 if kind=="drums" else 6): strike(key-KEY_1)


func update(dt: float) -> void:
	for i in flashes.size(): flashes[i] = maxf(0,flashes[i]-dt)
	wait -= dt
	if wait>0: return
	if mode=="listen":
		if cursor<song.size():
			_sound(song[cursor])
			cursor += 1
			wait = .62
		else:
			mode = "repeat"
			cursor = 0
	elif mode=="cheer":
		if score%5==0:
			mode = "free"
			song.clear()
		else: echo()


func _drums(ci: CanvasItem) -> void:
	for i in 5:
		var at := key_pos(i)
		var pulse: float = flashes[i]/.38
		var x := at.x
		var y: float = at.y+(0 if G.reduced_motion() else pulse*8)
		A.line(ci,x,y,x,467,INK,12)
		for side in [-1,1]: A.line(ci,x,450,x+side*42,486,INK,9)
		if i in [0,4]:
			A.ell(ci,x,y+7,81,32,Color("#bd6634"))
			A.ell(ci,x,y,81,32,GOLD.lerp(Color.WHITE,pulse))
			A.ell(ci,x,y-6,34,18,Color("#ed9d40"))
			A.circ(ci,x,y-13,9,INK)
		else:
			var r := 97 if i==2 else 73
			var h := 89 if i==2 else 51
			A.rr(ci,x-r,y-8,r*2,h+51,20,Color("#d44b60"))
			for j in [-1,1]: A.rr(ci,x+j*(r-17),y+10,8,h+18,4,GOLD)
			A.ell(ci,x,y+5,r,h,INK)
			A.ell(ci,x,y,r-8,h-6,PAPER.lerp(GOLD,pulse))
			A.star(ci,x,y,27,Color("#ed9966"))
		if pulse>0: ci.draw_arc(at,48+42*(1-pulse),0,TAU,36,Color(GOLD,pulse),6,true)


func _keys(ci: CanvasItem) -> void:
	A.rr(ci,cx()-360,175,720,327,28,INK)
	for i in Piano.WHITE_KEYS+Piano.BLACK_KEYS:
		var black: bool = i in Piano.BLACK_KEYS
		var x := key_pos(i).x
		var flash: float = flashes[i]/.38
		var w := 55 if black else 83
		var h := 151 if black else 277
		var fill := INK if black else Color.WHITE
		A.rr(ci,x-w*.5,201,w,h,9,Color("#191c35") if black else Color("#cbbbd8"))
		A.rr(ci,x-w*.5,200,w,h-12+(0 if G.reduced_motion() else flash*9),8,fill.lerp(GOLD,flash))
		if not black:
			A.circ(ci,x,423,24,Piano.COLORS[i])
			A.txt(ci,Piano.NOTES[i].left(1),x,423,21,INK)


func _guitar(ci: CanvasItem) -> void:
	for j in 2:
		var x := cx()-205+j*155
		A.ell(ci,x,344,175-j*38,179-j*20,Color("#9b4734"))
		A.ell(ci,x,334,170-j*38,173-j*20,Color("#f2a747"))
		A.ell(ci,x,334,157-j*38,161-j*20,Color("#ffcc6b"))
	A.circ(ci,cx()-132,334,104,INK)
	ci.draw_arc(Vector2(cx()-132,334),116,0,TAU,42,Color("#bc6744"),7,true)
	A.rr(ci,cx()-19,189,397,290,15,Color("#793e39"))
	for i in 7: A.rr(ci,cx()+13+i*55,190,6,288,3,Color("#cf9264"))
	A.rr(ci,cx()-307,180,26,311,9,INK)
	for i in 6:
		var p := key_pos(i)
		var flash: float = flashes[i]/.38
		var dy := 0.0 if G.reduced_motion() else sin(flash*47)*flash*13
		var col := GOLD if flash>0 else PAPER
		ci.draw_polyline(PackedVector2Array([Vector2(cx()-295,p.y),Vector2(cx(),p.y+dy),Vector2(cx()+375,p.y)]),col,7-i*.72,true)
		A.circ(ci,cx()-294,p.y,9,GOLD)
		A.circ(ci,cx()+314,p.y,20,INK)
		A.txt(ci,["E","A","D","G","B","E"][i],cx()+314,p.y,18,PAPER)


func draw(ci: CanvasItem) -> void:
	var wall: Color = {"guitar":Color("#226e73"),"drums":Color("#594577"),"keys":Color("#365481")}[kind]
	bg(ci,wall)
	for i in range(-6,7):
		var x := cx()+i*91
		A.rr(ci,x-42,-700,84,1134,42,wall.lightened(.09))
		A.star(ci,x,135+(i%2)*17,9,Color("#ffffff55"))
	ci.draw_rect(Rect2(-100,422,vw+200,1700),wall.darkened(.34))
	A.ell(ci,cx(),455,411,76,wall.lightened(.20))
	var pulse: float = flashes[last] if last>=0 else 0.0
	A.draw_char(ci,G.me(),A.xf(cx()-401,422-pulse*21,.67),{"reach":pulse*2.6,"jump":pulse})
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	match kind:
		"drums": _drums(ci)
		"guitar": _guitar(ci)
		"keys": _keys(ci)
	var msg: String = {"free":"Play freely or try Echo","listen":"Listen…","repeat":"Your turn!","cheer":"Great match!"}[mode]
	A.rr(ci,cx()-426,74,852,63,26,INK)
	A.txt(ci,msg,cx()-298,105,17,PAPER)
	for j in song.size():
		var x := cx()+(j-(song.size()-1)*.5)*48
		var col := GOLD if j<cursor else PAPER
		A.circ(ci,x,105,19,col)
		if j<cursor: A.star(ci,x,105,12,INK)
	A.rr(ci,cx()+222,79,198,53,22,GOLD)
	A.stamp(ci,"note",Vector2(cx()+256,106),16)
	A.txt(ci,"Echo" if mode=="free" else "Free play",cx()+338,105,19,INK)

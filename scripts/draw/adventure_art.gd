extends RefCounted
## Room views for short outings.

const Data = preload("res://scripts/world/adventure_data.gd")
const Art = preload("res://scripts/draw/art.gd")


static func draw(ci: CanvasItem, id: String, state: Dictionary, motion := 0.0, arrive := 1.0) -> void:
	var sky: Color = {"train": Color("#d8ece2"), "dig": Color("#fbecd1"),
		"camp": Color("#434d79"), "space": Color("#343b68"), "sea": Color("#629bc6"), "portal": Color("#e5dbf5")}[id]
	if id == "portal" and state.portal == 2:
		sky = Color("#8e7bb6")
	Art.rr(ci, 0, 0, 420, 176, 15, sky)
	Art.rr(ci, 0, 132, 420, 44, 13, sky.darkened(0.20))
	var pulse := sin(arrive*PI)
	if id in ["space","camp"]:
		for i in 19:
			Art.star(ci,12+(i*97)%400,9+(i*59)%82,1.4+pulse*(i%4),Color("#fff8b2"))
	match id:
		"train": _train(ci,state,arrive)
		"dig": _dig(ci,state,pulse)
		"camp": _camp(ci,state,arrive)
		"space": _space(ci,state,motion,arrive)
		"sea": _sea(ci,state,motion,arrive)
		"portal": _portal(ci,state,arrive)


static func _train(ci: CanvasItem, state: Dictionary, arrive: float) -> void:
	Art.circ(ci,359,32,23,Color("#ffcf63"))
	for x in [83,206,339]:
		Art.ell(ci,x,96,139,48,Color("#80cb96"))
	Art.rr(ci,0,86,420,90,14,Color("#b3dd79"))
	for i in 16:
		Art.ell(ci,12+(83*i)%398,100+(i*27)%69,4,2,Color("#92cc6c"))
	Art.rr(ci,23,14,51,33,8,Color("#ffedbb"))
	if state.package == 0:
		preload("res://scripts/draw/play_tools.gd").draw(ci,"Load package",Vector2(48,33),0.8)
	else:
		Art.star(ci,48,30,13,Color("#f4b141"))
	Art.rr(ci,92,13,222,37,8,Color("#87523d"))
	Art.rr(ci,92,10,222,35,8,Color("#fff3c8"))
	var station: Dictionary = G.place(Data.STATIONS[state.station])
	Art.txt(ci,"Train to %s" % station.name,201,28,16,Art.DARK)
	Art.polyf(ci,[295,22,305,28,295,34],Color("#e36053"))
	for i in state.track.size():
		var x: float = 83.0 + i * 126.0
		Art.rr(ci,x-58,76,116,58,12,Color("#c2a070") if state.track[i] else Color("#e8f7ab"))
		if state.track[i] == 0:
			Art.rr(ci,x-12,102,24,6,3,Color("#50806d"))
			Art.rr(ci,x-3,93,6,24,3,Color("#50806d"))
		if 0 not in state.track:
			Art.txt(ci,str(i+1),x,151,16,Art.DARK)
			continue
		if state.track[i] == 1:
			ci.draw_arc(Vector2(x, 107), 30, PI, TAU, 17, Art.DARK, 7.0, true)
			ci.draw_arc(Vector2(x, 107), 30, PI, TAU, 17, Color("#dcc0a3"), 3.0, true)
		elif state.track[i] == 2:
			for y in [88, 104]:
				Art.line(ci, x - 46, y, x + 46, y, Color("#795a51"), 4)
			for tie in [-34, -17, 0, 17, 34]:
				Art.line(ci, x + tie, 85, x + tie, 108, Color("#ad8164"), 3)
		Art.txt(ci, str(i + 1), x, 151, 16, Art.DARK)
	if 0 not in state.track:
		for i in 25:
			Art.rr(ci,22+i*15,97,8,24,2,Color("#9b623f"))
		for y in [100,116]: Art.line(ci,20,y,398,y,Art.DARK,4)
		var tx := lerpf(56,247,smoothstep(0,1,arrive))
		var bob := sin(PI*arrive*10)*1.5
		preload("res://scripts/draw/activity_art.gd")._symbol(ci,{"id":"train","index":0,"details":{}},Vector2(tx,79+bob),32)
		for j in 3:
			Art.circ(ci,tx+15-j*11,54-j*3+bob,4+j,Color("#fffeec"))
		if state.package == 1:
			Art.rr(ci,tx-88,81,55,16,5,Color("#bd4b46"))
			for dx in [-79,-44]: Art.circ(ci,tx+dx,98,8,Art.DARK)
			preload("res://scripts/draw/play_tools.gd").draw(ci,"Load package",Vector2(tx-59,70),0.72)


static func _dig(ci: CanvasItem, state: Dictionary, pulse: float) -> void:
	Art.circ(ci,349,35,22,Color("#ffca6e"))
	for i in 4:
		var x := 49+i*111
		Art.polyf(ci,[x-99,113,x-22,26+(i%2)*17,x+25,26+(i%2)*17,x+76,113],Color("#efb881"))
		Art.rr(ci,x-26,26+(i%2)*17,55,10,3,Color("#cd895b"))
	Art.rr(ci,0,76,420,100,15,Color("#f6d599"))
	for i in 22:
		Art.ell(ci,15+(i*113)%393,83+(i*13)%87,6,3,Color("#dfb573"))
	for i in 3:
		var x := 90.0 + i * 120.0
		Art.ell(ci, x, 109, 47, 29, Color("#dcb278"))
		if state.bones & (1 << i):
			_bone(ci, Vector2(x, 99 if i == 1 and state.skeleton == 1 else 111-pulse*19), i)
	if state.skeleton == 1:
		Art.line(ci, 77, 124, 337, 124, Color("#e9dcc8"), 4)
		Art.line(ci, 190, 123, 174, 145, Color("#f4e6cc"), 7)
		Art.line(ci, 240, 123, 253, 145, Color("#f4e6cc"), 7)
		for j in 7:
			Art.rr(ci,159+j*15,99-14*sin(j*0.5),7,34,3,Color("#fff6db"))
		Art.line(ci,250,108,291,65,Color("#fff6db"),11)
		Art.ell(ci,305,57,24,17,Color("#fff6db"))
		Art.circ(ci,302,52,6,Art.DARK)
		Art.line(ci,310,61,328,61,Art.DARK,2)
		Art.txt(ci,"Museum display",170,42,18,Art.DARK)


static func _bone(ci: CanvasItem, p: Vector2, index: int) -> void:
	Art.line(ci, p.x - 21, p.y + index * 4, p.x + 15, p.y - 8, Color("#fff5d9"), 9)
	for offset in [Vector2(-22, 2), Vector2(15, -8)]:
		Art.circ(ci, p.x + offset.x, p.y + offset.y, 7, Color("#fff5d9"))


static func _camp(ci: CanvasItem, state: Dictionary, arrive: float) -> void:
	for x in [18,59,184,218,358,396]:
		Art.rr(ci,x-4,95,8,49,2,Color("#714a49"))
		for i in 3:
			var y: int = 36+x%35+i*16
			Art.polyf(ci,[x-29,y+45,x,y,x+29,y+45],Color("#22636a"))
	Art.ell(ci,211,150,185,21,Color("#4b7165"))
	if not (state.camp&1):
		Art.rr(ci,68,122,84,25,12,Color("#f89c5b"))
		for x in [83,134]: Art.rr(ci,x,121,9,27,2,Color("#794345"))
	for i in 7:
		Art.star(ci, 45 + i * 54, 25 + (i % 3) * 15, 4.0, Color("#fcf1b5"))
	if state.camp & 4:
		for i in 6:
			Art.line(ci, 45 + i * 54, 25 + (i % 3) * 15, 99 + i * 54, 25 + ((i + 1) % 3) * 15, Color("#f4e397"), 2)
	if state.camp & 1:
		var peak := 76+pow(1.0-arrive,4)*62
		Art.polyf(ci,[32,151,119,peak,167,151],Color("#ffb74f"))
		Art.polyf(ci,[32,151,119,peak,81,151],Color("#e9774b"))
		Art.line(ci,32,151,167,151,Color("#cf6c47"),5)
		Art.polyf(ci, [74, 151, 117, peak+29, 143, 151], Color("#64546d"))
	Art.ell(ci, 285, 151, 40, 10, Color("#726581"))
	for side in [-1,1]:
		Art.line(ci,285-side*18,152,285+side*21,139,Color("#b86b45"),8)
	for i in 3:
		var h := 19+sin(arrive*TAU*3+i)*5
		Art.ell(ci,271+14*i,134-(i%2)*7,11,h,Color("#ff743b"))
		Art.ell(ci,271+14*i,136,7,h*0.6,Color("#ffdd56"))
	if state.camp & 2:
		Art.line(ci, 269, 140, 309, 111, Color("#a37057"), 4)
		Art.rr(ci, 297, 105, 19, 13, 5, Color("#fcdfb6"))


static func _space(ci: CanvasItem, state: Dictionary, motion: float, arrive: float) -> void:
	Art.circ(ci,361,53,28,Color("#40a6db"))
	Art.ell(ci,355,36,17,8,Color("#7ddd98"))
	Art.ell(ci,376,56,12,14,Color("#7ddd98"))
	Art.ell(ci,347,63,11,6,Color("#7ddd98"))
	Art.ell(ci, 256, 170, 206, 72, Color("#a3a6c4"))
	for i in 9:
		Art.ell(ci,135+i*32,117+(i*17)%54,12,5,Color("#8084a5"))
	var lift := pow(1.0-arrive,3)*83 if state.space else 0.0
	ci.draw_set_transform(Vector2(0,-lift))
	for side in [-1,1]:
		Art.polyf(ci,[93+side*19,84,93+side*44,138,93+side*18,125],Color("#f07462"))
	Art.ell(ci,93,128,12,14+lift/4,Color("#ffb834"))
	Art.dome(ci,93,48,27,Data.PAINT[state.rocket])
	Art.rr(ci, 66, 45, 54, 85, 14, Data.PAINT[state.rocket])
	Art.rr(ci,71,111,44,10,3,Color("#34345a"))
	Art.circ(ci,93,75,20,Color("#424163"))
	Art.circ(ci,93,75,15,Color("#88dbed"))
	Art.circ(ci,88,71,6,Color.WHITE)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 3:
		var x := 204 + i * 63
		Art.star(ci, x, 138, 14, Color("#f3c97d") if state.rocks & (1 << i) else Color("#7682a7"))
	var character := G.me()
	if state.space >= 1 and not character.is_empty():
		Art.draw_char(ci, character, Art.xf(286, 155 - sin(motion * PI) * 43.0, 0.47), {"hat": "helmet"})
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _sea(ci: CanvasItem, state: Dictionary, motion: float, arrive: float) -> void:
	for i in 7:
		var x := 34+i*58
		var y := 30+(i*31)%82
		Art.polyf(ci,[x,0,x+17,0,x-29,125,x-70,125],Color("#a9f4ee30"))
		ci.draw_arc(Vector2(x,y-arrive*18),4+i%3,0,TAU,12,Color("#a2f2ff"),1.5,true)
		Art.ell(ci,x,161,51,26,Color("#ffe5ad"))
		Art.ell(ci,x,150,10,4,Color("#dfb575"))
		if i%2:
			var fx := x+arrive*32
			Art.polyf(ci,[fx-10,y,fx-22,y-7,fx-22,y+7],Color("#ed7445"))
			Art.ell(ci,fx,y,14,8,Color("#ffb75a"))
			Art.circ(ci,fx+7,y-1,2,Art.DARK)
	if not state.sub:
		preload("res://scripts/draw/play_tools.gd").draw(ci,"Board submarine",Vector2(87,77),2.7)
	if state.sub == 1:
		var offset := motion * 214.0
		Art.rr(ci,66+offset,35,30,27,7,Color("#f7a947"))
		Art.rr(ci,81+offset,27,24,11,4,Art.DARK)
		Art.rr(ci,18+offset,67,16,28,4,Art.DARK)
		Art.rr(ci, 27 + offset, 53, 118, 54, 25, Color("#f1c86f"))
		for x in [54, 88, 122]:
			Art.circ(ci,x+offset,79,15,Art.DARK)
			Art.circ(ci,x+offset,79,12,Color("#bde5ef"))
			Art.circ(ci,x+offset-3,76,4,Color.WHITE)
	for i in 3:
		var x := 180 + i * 77
		if state.shells & (1 << i): Art.star(ci,x,147,9,Color.WHITE)
		else: preload("res://scripts/draw/play_tools.gd").draw(ci,"Find shell "+str(i+1),Vector2(x,145),0.88)
	if state.reef == 1:
		for i in 5:
			var x := 178 + i * 38
			Art.line(ci, x, 141, x + 7, 81 - (i % 3) * 8, Color("#f1a3b9"), 7)
			Art.line(ci, x + 4, 115, x - 9, 102, Color("#f1a3b9"), 5)


static func _portal(ci: CanvasItem, state: Dictionary, arrive: float) -> void:
	var color: Color = Data.PAINT[state.body]
	var head: Color = Data.PAINT[state.head + 1]
	Art.rr(ci, 277, 28, 104, 128, 48, Color("#8165ad"))
	Art.rr(ci, 289, 40, 80, 113, 40, Color("#fff3c5") if state.portal > 0 else Color("#51466f"))
	for i in 12:
		var a := i*TAU/12+arrive*PI
		Art.circ(ci,329+46*cos(a),92+58*sin(a),4,Color("#ffe693") if state.portal else Color("#b6a8d7"))
	for side in [-1,1]:
		Art.rr(ci,90+side*27,142,31,17,6,Art.DARK)
		Art.line(ci,106+side*36,110,106+side*57,123,Art.DARK,9)
		Art.circ(ci,106+side*57,123,10,head)
	Art.rr(ci,65,95,82,53,10,color)
	Art.heart(ci,106,126,1.3,Color("#ff616e"))
	Art.line(ci,106,65,106,34,Art.DARK,4)
	Art.circ(ci,106,34,8+sin(arrive*TAU*3)*2,Color("#ffc85e"))
	Art.rr(ci, 74, 56, 65, 48, 18 if state.head == 2 else 6, head)
	for x in [88, 120]:
		Art.circ(ci, x, 78, 5, Art.DARK)
	Art.line(ci, 96, 91, 113, 91, Art.DARK, 3)
	if state.portal == 2:
		for i in 5:
			Art.star(ci, 219 + i * 36, 53 + (i % 3) * 30, 9, Color("#fff3b4"))
		Art.txt(ci, "Moonberry room", 242, 22, 18, Color.WHITE)

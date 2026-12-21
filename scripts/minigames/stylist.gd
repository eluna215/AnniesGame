extends "res://scripts/minigames/shift.gd"
## Two sides and a fringe are trimmed independently. The comb grows
## sections back. The picture and customer use exactly the same cut.
const DYES := [Color("#42314a"),Color("#955132"),Color("#edb547"),Color("#d45485"),Color("#6957be"),Color("#239e9e")]
const CUTS := [[1,0,1],[2,1,2],[0,1,0],[2,0,1],[1,1,2],[0,0,1]]
var guest := {}
var target := []
var cut := []
var shade := 0
var desired := 0
var comb := false
var touched := {}
var snip := 0.0
var clipped := Vector2.ZERO


func _init() -> void:
	start_shift("Salon stylist","Match the photo. Tap or swipe the sides and fringe to trim. Use the comb to grow hair back, then choose a color.",170,413)


func init() -> void:
	guest = G.random_char()
	guest.hair = "bald"
	guest.hat = "none"
	guest.glasses = "none"
	cut = [3,2,3]
	target = CUTS.filter(func(c):return c!=target).pick_random()
	desired = randi()%DYES.size()
	shade = (desired+1+randi()%5)%DYES.size()
	comb = false
	feet = Vector2(cx()-320,418)
	goal = feet


func section(i: int) -> Vector2:
	return Vector2(cx()-66+(i-1)*89,183 if i==1 else 274)


func swatch(i: int) -> Vector2:
	return Vector2(cx()-107+i*83,484)


func _trim(at: Vector2) -> void:
	for i in 3:
		if touched.has(i): continue
		var d := (at-section(i)).abs()
		if d.x>(53 if i==1 else 42) or d.y>(53 if i==1 else 101): continue
		touched[i] = true
		var value := clampi(cut[i]+(1 if comb else -1),0,2 if i==1 else 3)
		if value==cut[i]: continue
		cut[i] = value
		hand = .5
		snip = .38
		clipped = at
		walk_to(Vector2(cx()+119 if i==2 else cx()-258,415),415)
		Snd.sfx("tap" if comb else "chop")
		return


func press(at: Vector2) -> void:
	super(at)
	if cheer>0: return
	touched.clear()
	if at.y>436:
		for i in DYES.size():
			if at.distance_to(swatch(i))<40:
				shade = i
				Snd.sfx("splash")
				motion.play(&"ink",section(1),DYES[i])
				return
		if at.x<cx()-163:
			comb = at.x>cx()-300
			Snd.sfx("tap")
		return
	grab = 0
	_trim(at)


func drag(at: Vector2) -> void:
	super(at)
	if grab==0: _trim(at)


func drop(_at: Vector2) -> void:
	if cheer<=0 and shade==desired and cut==target:
		guest.mouth = "grin"
		reward(Vector2(cx()-55,181))


func update(dt: float) -> void:
	var before := cheer
	super(dt)
	snip = maxf(0,snip-dt)
	if before>0 and cheer==0:
		if score>=5: over = true
		else: init()


func _portrait(ci: CanvasItem,p: Vector2,k: float,lengths: Array,col: Color) -> void:
	# Head centre is 112 units above the avatar's feet.
	A.draw_char(ci,guest,A.xf(p.x,p.y+112*k,k),{"shadow":false})
	ci.draw_set_transform(p,0,Vector2.ONE*k)
	for i in [0,2]:
		var side: int = i-1
		var h: float = 37+lengths[i]*21
		A.rr(ci,side*43-12,-22,24,h,11,col)
		for n in 3:
			var dx := side*43-8+n*8
			var tail: float = h-26+(n%2)*6
			if lengths[i]==3:
				var end := Vector2(dx+side*(7+n*3),tail-8*(n%2))
				ci.draw_line(Vector2(dx,tail-31),end,col,10,true)
				ci.draw_circle(end,5,col)
			A.rr(ci,dx-2,-17,3,h-10,1,col.lightened(.14))
	A.dome(ci,0,-9,53,col)
	for i in 7:
		var h: float = 14+lengths[1]*8+absf(3-i)*1.6
		A.rr(ci,-48+i*14,-36,15,h,7,col)
	A.ell(ci,-17,-44,14,4,col.lightened(.25))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func draw(ci: CanvasItem) -> void:
	room(ci,Color("#f4dbe8"),Color("#e6be96"))
	var x := cx()
	var hint := "Trim the sides and fringe to match the photo."
	if comb: hint = "Comb a section to make it longer."
	if cut==target: hint = "Match the color in the photo!"
	if cheer>0: hint = "A perfect match!"
	banner(ci,hint,"Client %d / 5" % mini(5,score+int(cheer<=0)))
	A.rr(ci,x-211,122,290,295,65,Color("#92598c"))
	A.rr(ci,x-201,131,270,277,58,Color("#ccebed"))
	for side in [-1,1]:
		for i in 5: A.circ(ci,x-66+136*side,166+i*51,8,Color("#fff5bd"))
	A.rr(ci,x-174,296,217,128,29,Color("#ba536c"))
	_portrait(ci,Vector2(x-66,252),1.86,cut,DYES[shade])
	A.rr(ci,x+201,123,208,295,16,WHITE)
	A.rr(ci,x+211,133,188,196,10,Color("#d7d2f1"))
	_portrait(ci,Vector2(x+305,205),1.03,target,DYES[desired])
	A.rr(ci,x+206,327,195,83,8,WHITE)
	A.txt(ci,"My photo",x+282,352,18,INK)
	A.circ(ci,x+367,352,16,DYES[desired])
	for i in 3:
		var ok: bool = cut[i]==target[i]
		var dx := x+256+i*48
		A.rr(ci,dx-17,375,34,7,3,TEAL if ok else RED)
		if not ok:
			A.txt(ci,"Comb" if cut[i]<target[i] else "Trim",dx,396,14,INK)
		else: A.star(ci,dx,397,10,TEAL)
	worker(ci,.94)
	A.rr(ci,x-439,432,878,106,26,Color("#564069"))
	for i in 2:
		var p := Vector2(x-360+i*116,481)
		A.rr(ci,p.x-52,p.y-40,103,85,19,GOLD if comb==(i==1) else WHITE)
		if i==0: preload("res://scripts/draw/play_tools.gd").draw(ci,"Next hairstyle",p-Vector2(0,10),1.36)
		else:
			A.rr(ci,p.x-31,p.y-27,62,12,5,TEAL)
			for j in 8: A.rr(ci,p.x-30+j*8,p.y-22,5,28,2,TEAL)
		A.txt(ci,"Comb" if i else "Trim",p.x,p.y+26,16,INK)
	for i in DYES.size():
		var p := swatch(i)
		ci.draw_circle(p,37,GOLD if i==shade else WHITE)
		ci.draw_circle(p,30,DYES[i])
		ci.draw_circle(p-Vector2(9,9),7,DYES[i].lightened(.4))
	if grab>=0 and not comb:
		preload("res://scripts/draw/play_tools.gd").draw(ci,"Next hairstyle",pointer+Vector2(23,15),1.45)
	if snip>0 and not G.reduced_motion():
		for i in 6:
			var p := clipped+Vector2(sin(5*i)*41,100*(.38-snip)*2+i*3)
			if comb: A.star(ci,p.x,p.y,6,GOLD)
			else: ci.draw_arc(p,9,i,i+1.6,8,DYES[shade],4,true)

extends "res://scripts/minigames/shift.gd"
## Paint pots behave like pigment. Two primary colors make a new secondary color.
const PALETTE := [Color("#eb4c62"),Color("#ffd43f"),Color("#4475e7"),Color("#ff8b3a"),Color("#9759c5"),Color("#45ae6d")]
const NAMES := ["Red","Yellow","Blue","Orange","Purple","Green"]
const PAIRS := [[0,1],[0,2],[1,2]]
var targets := []
var paint := -1
var zones := []
var stroke := 0.0
var splash := Vector2.ZERO


func _init() -> void:
	start_shift("Paint workshop","Mix two different colors. Brush your new shade onto a matching flower petal.",110,419)
	job = false
	fun = 15


func init() -> void:
	targets = [3,4,5,3,4,5]
	targets.shuffle()
	zones = [false,false,false,false,false,false]
	feet = Vector2(cx()-275,376)
	goal = feet


func pot(i: int) -> Vector2:
	return Vector2(cx()-340+i*118,457)


func petal(i: int) -> Vector2:
	return Vector2(cx()+148,316)+Vector2.UP.rotated(i*TAU/6)*99


func press(at: Vector2) -> void:
	super(at)
	for i in 3:
		if at.distance_to(pot(i))<59:
			if paint>=3 or paint<0 or paint==i: paint = i
			else: paint = 3+PAIRS.find([mini(i,paint),maxi(i,paint)])
			walk_to(at,377)
			Snd.instrument_note(Snd.midi(60+paint*2),.26,"bell",.27)
			motion.play(&"splash",at,PALETTE[paint])
			grab = paint
			return
	if paint>=0: grab = paint


func drop(at: Vector2) -> void:
	if grab<0: return
	for i in 6:
		if zones[i] or at.distance_to(petal(i))>54: continue
		if paint!=targets[i]:
			bad(at.x,at.y,"Try "+NAMES[targets[i]].to_lower())
			return
		zones[i] = true
		splash = petal(i)
		stroke = .43
		walk_to(Vector2(cx()-123,372),372)
		reward(splash)
		return


func update(dt: float) -> void:
	super(dt)
	stroke = maxf(0,stroke-dt)
	if score==6 and cheer<=0: over = true


func draw(ci: CanvasItem) -> void:
	room(ci,Color("#f3dada"),Color("#f3c480"))
	banner(ci,"Mix two colors, then brush the matching petals.",NAMES[paint] if paint>=0 else "Pick a color")
	for i in 3:
		var x := cx()-387+i*119
		A.rr(ci,x-51,143,108,68,13,WHITE)
		for j in 2: A.circ(ci,x-29+j*28,164,12,PALETTE[PAIRS[i][j]])
		A.circ(ci,x+29,164,15,PALETTE[3+i])
		A.txt(ci,NAMES[3+i],x,193,14,INK)
	worker(ci,.8)
	var p := Vector2(cx()+148,316)
	A.rr(ci,p.x-206,122,412,405,24,Color("#995a43"))
	A.rr(ci,p.x-193,135,386,379,14,WHITE)
	for i in 6:
		var center := petal(i)
		var color: Color = PALETTE[targets[i]]
		var k := 1.0 if G.reduced_motion() or center!=splash else 1.0+.11*sin(stroke/.43*PI)
		ci.draw_set_transform(center,i*TAU/6,Vector2.ONE*k)
		A.ell(ci,0,0,46,76,color)
		if not zones[i]:
			A.ell(ci,0,0,37,65,Color.WHITE)
			A.circ(ci,0,0,12,color)
		else: A.ell(ci,-19,-29,8,22,color.lightened(.32))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	ci.draw_circle(p,50,GOLD)
	for side in [-1,1]: A.circ(ci,p.x+side*16,p.y-9,5,INK)
	ci.draw_arc(p,20,.18,PI-.18,14,INK,4,true)
	for i in 3:
		var at := pot(i)
		A.rr(ci,at.x-43,at.y-32,86,81,15,PALETTE[i])
		A.ell(ci,at.x,at.y-29,46,16,WHITE)
		A.ell(ci,at.x,at.y-29,39,11,PALETTE[i])
		A.rr(ci,at.x-39,at.y-5,78,31,7,WHITE)
		A.txt(ci,NAMES[i],at.x,at.y+10,15,INK)
	if paint>=0:
		var at := pointer if grab>=0 else Vector2(cx()-134,308)
		A.line(ci,at.x,at.y,at.x+34,at.y-68,INK,9)
		A.ell(ci,at.x,at.y,15,21,PALETTE[paint])

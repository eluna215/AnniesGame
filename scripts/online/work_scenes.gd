extends RefCounted
const Art = preload("res://scripts/draw/art.gd")
const Food = preload("res://scripts/draw/food_art.gd")
const Room = preload("res://scripts/online/party_room.gd")
const Market = preload("res://scripts/ui/grocery_floor.gd")
const Diner = preload("res://scripts/minigames/games.gd").Diner
const INK := Color("#30435b")
const PAPER := Color("#fffbec")
const GOLD := Color("#ffce49")
const MINT := Color("#328677")
const WOOD := Color("#ac684d")


static func item(ci: CanvasItem,g,j: int,p: Vector2,z: float) -> void:
	match g.id:
		"p_grocery": Market.food(ci,j,p,z)
		"p_farm": Food.draw(ci,g.CROPS[j],p,z)
		"p_chef":
			var key: String = g.s.tray[j]
			if key in ["egg","meat","lettuce"]: Art.txt(ci,Diner.ING[key],p.x,p.y,int(z*59),INK)
			else: Food.draw(ci,"strawberry" if key=="berry" else key,p,z)


static func _market(ci: CanvasItem,g,off: float) -> void:
	g.bg(ci,Color("#c7e9dc"))
	for x in range(0,int(g.vw),96): Art.line(ci,x,-600,x,321,Color("#b5dfd1"),4)
	Room.Draw.wood(ci,298,g.vw,Color("#e6b284"))
	for n in range(-1,int(g.vw/73)+1):
		Art.rr(ci,n*73,0,74,101,24,MINT if n%2 else PAPER)
	Art.rr(ci,off+17,119,553,127,18,WOOD)
	Art.rr(ci,off+24,124,539,92,12,Color("#ffe3ac"))
	for j in 6:
		var p: Vector2 = g.source(j)+Vector2(off,0)
		Art.ell(ci,p.x,203,32,7,Color("#e5b076"))
		if not g.s.placed[j] and not j in g.s.job:
			item(ci,g,j,p,0.95)
		elif g.s.placed[j]: Art.star(ci,p.x,p.y,14,GOLD)
		Art.txt(ci,Market.STOCK[j],p.x,230,17,PAPER)
	ci.draw_set_transform(Vector2(off-15,12))
	Market.checkout(ci,g.s.checkout,180*g.s.placed[0]+95*g.s.placed[1],not 0 in g.s.placed,
		0.5 if G.reduced_motion() else (1+sin(g.t*4))*0.5,false)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _cart(ci: CanvasItem,g,off: float) -> void:
	var x: float = off+g.cart_x
	if g.s.checkout==3:
		for j in 6: item(ci,g,j,Vector2(off+850+23*(j%3),156-floorf(j/3.0)*22),0.39)
	for k in [-1,1]:
		Art.circ(ci,x+58*k,447,14,INK)
		Art.circ(ci,x+58*k,447,7,Color("#9ab2bf"))
	Art.rr(ci,x-81,370,162,63,10,Color("#b4e2e1"))
	Art.line(ci,x-71,425,x-98,350,MINT,9)
	Art.rr(ci,x-119,344,36,12,6,MINT)
	if g.s.checkout<3:
		for j in 6:
			if g.s.placed[j] and not g.landed[j]: item(ci,g,j,Vector2(x-47+(j%3)*48,408-floorf(j/3.0)*36),0.66)
	Art.rr(ci,x-88,363,174,11,5,MINT)
	for n in range(-72,80,24): Art.line(ci,x+n,371,x+n,425,MINT,5)
	Art.rr(ci,x-80,424,163,13,5,MINT)


static func _diner(ci: CanvasItem,g,off: float) -> void:
	g.bg(ci,Color("#ffdad0"))
	for n in range(0,int(g.vw),56): Art.line(ci,n,-600,n,317,Color("#ffcebf"),4)
	Room.Draw.wood(ci,315,g.vw,Color("#e6b284"))
	for n in range(-1,int(g.vw/65)+1): Art.rr(ci,65*n,10,66,96,21,PAPER if n%2 else Color("#db6859"))
	for x in [off+125,off+835]:
		Art.rr(ci,x-69,119,138,153,24,PAPER)
		Art.rr(ci,x-59,128,118,134,18,Color("#a0dcf8"))
		Art.ell(ci,x+15,173,38,11,PAPER)
		Art.circ(ci,x-24,213,18,GOLD)
		Art.rr(ci,x-66,186,132,9,3,PAPER)
	var cx: float = g.cx()
	var recipe: Dictionary = Diner.DISHES[g.s.ticket]
	Art.rr(ci,cx-159,123,318,85,23,Color("#c87965"))
	Art.rr(ci,cx-159,119,318,85,23,PAPER)
	Food.dish(ci,recipe,Vector2(cx-110,161),0.96)
	Art.line(ci,cx-60,130,cx-60,192,Color("#edd5ba"),3)
	for k in recipe.needs.size():
		var j: int = g.s.tray.find(recipe.needs[k])
		var x: float = cx+47+(k-(recipe.needs.size()-1)*0.5)*63
		if g.retry_time>0 and not g.s.placed[j]:
			var glow := 0.0 if G.reduced_motion() else sin(g.retry_time*TAU*2)
			Art.circ(ci,x,161,28+glow*3,GOLD)
		if g.s.placed[j]: Art.circ(ci,x,161,31,Color("#98e1ab"))
		item(ci,g,j,Vector2(x,161),0.73)
	Art.rr(ci,cx-99,255,198,81,12,WOOD)
	Art.rr(ci,cx-112,251,224,22,10,Color("#f8b36a"))
	for k in 3: Art.star(ci,cx-57+k*57,302,14,GOLD if k<g.s.round or (k==g.s.round and g.plated()) else PAPER)
	Art.ell(ci,cx,247,102,20,PAPER)
	Art.ell(ci,cx,246,80,12,Color("#d1e7ea"))
	if g.plated() and g.landed.max() == 0:
		Food.dish(ci,recipe,Vector2(cx,226),1.08)
	else:
		for k in recipe.needs.size():
			var j: int = g.s.tray.find(recipe.needs[k])
			if g.s.placed[j] and not g.landed[j]: item(ci,g,j,Vector2(cx+(k-1)*48,236),0.65)


static func _counter(ci: CanvasItem,g,off: float) -> void:
	Art.rr(ci,0,380,g.vw,83,12,WOOD)
	Art.rr(ci,0,375,g.vw,13,6,Color("#edb272"))
	for j in 6:
		var p: Vector2 = g.source(j)+Vector2(off,0)
		Art.ell(ci,p.x,p.y+7,57,18,Color("#f4cfab"))
		if j==g.wrong_ingredient and g.retry_time>0:
			ci.draw_arc(p-Vector2(0,10),33,0,TAU,28,Color("#ed7262"),4,true)
			if not G.reduced_motion(): p.x += 11*sin(g.retry_time*34)*g.retry_time
		if g.s.placed[j]: Art.star(ci,p.x,p.y-5,19,GOLD)
		elif not j in g.s.job: item(ci,g,j,p-Vector2(0,9),0.83)
		Art.txt(ci,Diner.ING_NAMES[g.s.tray[j]],p.x,447,17,PAPER)


static func _farm(ci: CanvasItem,g,off: float) -> void:
	g.bg(ci,Color("#b2e8ff"))
	Art.circ(ci,off+91,112,47,GOLD)
	for j in 5: Art.ell(ci,off+j*240,276,180,115,Color("#92ce84"))
	ci.draw_rect(Rect2(-200,270,g.vw+400,1450),Color("#a7d96d"))
	for x in [off+113,off+826]: Art.tree(ci,x,282,1.2)
	for y in [229,265]: Art.rr(ci,0,y,g.vw,13,5,PAPER)
	for x in range(20,int(g.vw),61): Art.rr(ci,x,211,15,83,7,PAPER)
	var cx: float = g.cx()
	ci.draw_arc(Vector2(cx,228),73,PI,TAU,32,WOOD,10,true)
	Art.rr(ci,cx-99,214,198,68,18,WOOD)
	for j in 6:
		if g.s.placed[j] and not g.landed[j]: item(ci,g,j,Vector2(cx+(j-2.5)*30,215-(j%2)*18),0.62)
	for j in 3: Art.rr(ci,cx-98,229+j*18,196,12,5,Color("#f2b66c"))


static func _plots(ci: CanvasItem,g,off: float) -> void:
	for j in 6:
		var p: Vector2 = g.source(j)+Vector2(off,0)
		Art.ell(ci,p.x,422,72,35,Color("#ab703e"))
		Art.ell(ci,p.x,417,69,31,Color("#ca8c53"))
		if g.s.placed[j]:
			Art.star(ci,p.x,414,16,GOLD)
		elif g.s.water[j] < 0:
			Art.ell(ci,p.x,413,22,11,WOOD)
			Art.polyf(ci,[p.x-14,390,p.x,365,p.x+14,390],Color("#3898ce"))
			Art.circ(ci,p.x,391,14,Color("#3898ce"))
			Art.circ(ci,p.x-5,390,4,PAPER)
		else:
			var k := clampf((g.s.clock-g.s.water[j])/1.4,0,1)
			Art.ell(ci,p.x,417,57,20,Color("#87522e"))
			if k<1:
				Art.line(ci,p.x,416,p.x,416-39*k,Room.TEAM[2],6)
				for side in [-1,1]: Art.ell(ci,p.x+side*12,417-35*k,14,7,Color("#57ba68"))
				for n in 4: Art.circ(ci,p.x-20+14*n,361+45*fposmod(k*3+n*0.6,1),4,Color("#a6ecff"))
			elif not j in g.s.job:
				item(ci,g,j,p-Vector2(0,9),1.04)
				Art.star(ci,p.x+36,p.y-29,9,GOLD,4)


static func _pond(ci: CanvasItem,g,off: float) -> void:
	g.bg(ci,Color("#8fd5ed"))
	ci.draw_rect(Rect2(-100,119,g.vw+200,1200),Color("#56bad3"))
	for j in 29:
		var t: float = 0 if G.reduced_motion() else g.t
		var x := off+(j*147)%947
		var y := 135+(37*j)%204
		Art.ell(ci,x+7*sin(j+t),y,21,3,Color("#8edbe6"))
	for j in 7:
		if j<6 and g.s.cool[j]>g.s.clock: continue
		var p: Vector2 = g.fish(j)+Vector2(off,0)
		if j==6:
			Art.dome(ci,p.x,p.y,27,Color("#ec79a9"))
			for k in 4: Art.rr(ci,p.x-19+k*11,p.y-3,7,24,4,Color("#ffc1d3"))
			for k in [-1,1]: Art.circ(ci,p.x+k*9,p.y-10,3,INK)
			continue
		var side := 1 if cos(g.s.clock*(0.43+0.042*j)+j*2.28+0.3)>0 else -1
		var c: Color = [GOLD,Color("#f2946f"),Color("#906cd3"),Color("#2687a5"),Color("#ee728c"),Color("#338ba9")][j]
		Art.polyf(ci,[p.x-20*side,p.y,p.x-49*side,p.y-19,p.x-49*side,p.y+19],c.darkened(0.12))
		Art.ell(ci,p.x,p.y,33,21,c)
		Art.ell(ci,p.x-4*side,p.y+6,16,8,c.lightened(0.36))
		Art.circ(ci,p.x+18*side,p.y-4,6,PAPER)
		Art.circ(ci,p.x+19*side,p.y-4,4,INK)
		if j==0: Art.star(ci,p.x-4*side,p.y,10,PAPER)
	for x in range(0,int(g.vw),81):
		Art.rr(ci,x,353,79,113,8,Color("#c88958"))
		Art.rr(ci,x,349,79,103,8,Color("#f0b980"))
		for y in [362,439]: Art.circ(ci,x+39,y,3,WOOD)
	var age: float = g.s.clock-g.s.hit
	if age>=0 and age<0.41:
		ci.draw_arc(g.s.splash+Vector2(off,0),28+age*77,0,TAU,36,PAPER,4,true)


static func _nets(ci: CanvasItem,g,off: float) -> void:
	for i in g.players.size():
		if g.s.rest[i]>g.s.clock: Art.bubble(ci,off+g.feet[i].x,g.feet[i].y-150,"Ouch!")
		if g.s.clock-g.s.cast[i] > 0.68: continue
		var start: Vector2 = g.feet[i]+Vector2(off+g.face[i]*42,-57)
		var end: Vector2 = g.s.nets[i]+Vector2(off,0)
		ci.draw_line(start,end,INK,7,true)
		ci.draw_circle(end,40,Color(1,1,1,0.25))
		for n in [-20,0,20]:
			Art.line(ci,end.x+n,end.y-32,end.x+n,end.y+32,PAPER,2)
			Art.line(ci,end.x-32,end.y+n,end.x+32,end.y+n,PAPER,2)
		ci.draw_arc(end,40,0,TAU,32,Room.TEAM[i],6,true)


static func paint(ci: CanvasItem,g) -> void:
	var off: float = g.cx()-480
	match g.id:
		"p_grocery": _market(ci,g,off)
		"p_chef": _diner(ci,g,off)
		"p_farm": _farm(ci,g,off)
		"p_fish": _pond(ci,g,off)
	var order := range(g.players.size())
	order.sort_custom(func(a,b): return g.feet[a].y < g.feet[b].y)
	for i in order: Room._friend(ci,g,i,off)
	match g.id:
		"p_grocery": _cart(ci,g,off)
		"p_chef": _counter(ci,g,off)
		"p_farm": _plots(ci,g,off)
		"p_fish": _nets(ci,g,off)
	# Animate each delivery independently so simultaneous drops stay visible.
	for j in g.slots:
		if g.landed[j]<=0: continue
		var k: float = 1.0-g.landed[j]/0.31
		var dest: Vector2 = g.station()
		if g.id=="p_farm": dest += Vector2((j-2.5)*30,-15)
		if g.id=="p_grocery": dest += Vector2(-47+(j%3)*48,15-floorf(j/3.0)*36)
		var hand: Vector2 = g.launch[j]
		var p := hand.lerp(dest,k)+Vector2(off,-76*sin(PI*k))
		item(ci,g,j,p,0.78+0.17*sin(k*PI))
	Art.rr(ci,g.cx()-373,69,746,46,23,PAPER)
	Art.txt(ci,g._instruction(),g.cx()-50,92,20,INK)
	var text := "%d / 6" % g.s.placed.count(1)
	if g.id=="p_chef": text = "%d / 3" % (g.s.round+int(g.plated()))
	if g.id=="p_fish": text = "%d / 12" % g.s.points
	Art.rr(ci,g.cx()+257,74,105,36,18,GOLD)
	Art.txt(ci,text,g.cx()+310,92,20,INK)
	if g.dragging_slot>=0 and g.id!="p_fish":
		var p: Vector2 = g.station()+Vector2(off,0)
		ci.draw_arc(p,67,0,TAU,46,MINT if g._over_station(g.drag_pos) else GOLD,5,true)
		item(ci,g,g.dragging_slot,g.drag_pos+Vector2(off,-22),1.1)

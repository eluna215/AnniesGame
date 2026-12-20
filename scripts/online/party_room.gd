extends RefCounted
## Stage art uses the same coordinates as pickups, destinations and walking.
const Art = preload("res://scripts/draw/art.gd")
const Draw = preload("res://scripts/minigames/task_player.gd")
const PAPER := Color("#fffbef")
const INK := Color("#353751")
const GOLD := Color("#ffce54")
const TEAM := [Color("#e75660"),Color("#3776d9"),Color("#138271"),Color("#8e5ec7")]


static func paint(ci: CanvasItem, g) -> void:
	var off: float = g.cx()-480
	var hunt: bool = g.id == "p_hunt"
	if hunt:
		_park(ci,g,off)
	else:
		_inside(ci,g,off)
	var center: Vector2 = g.station()+Vector2(off,0)
	var near: bool = g._over_station(g.drag_pos)
	var my: int = g.idx(g.me)
	if g.dragging_slot >= 0 or (my >= 0 and g.s.job[my] >= 0):
		var lit := Color("#52cb8d") if near and g.dragging_slot >= 0 else GOLD
		Art.ell(ci,center.x,center.y+(32 if hunt else 60),128,19,lit)
	_project(ci,g,center)
	var order: Array = range(g.players.size())
	order.sort_custom(func(a,b): return g.feet[a].y < g.feet[b].y)
	for i in order:
		_friend(ci,g,i,off)
	for j in 3:
		var p: Vector2 = g.source(j) + Vector2(off,0)
		var owner: int = g.s.job.find(j)
		if not hunt:
			Art.ell(ci,p.x,p.y+31,62,13,Color(0.25,0.12,0.15,0.13))
			Art.ell(ci,p.x,p.y+24,59,14,Color("#ab654c"))
			Art.ell(ci,p.x,p.y+18,59,14,PAPER)
		if g.s.placed[j] or (owner >= 0 and g.s.carry[owner]):
			if g.s.placed[j] and not hunt:
				Art.star(ci,p.x,p.y+4,17,GOLD)
			continue
		if owner >= 0:
			ci.draw_arc(p,46,0,TAU,36,TEAM[owner],5,true)
		elif not G.reduced_motion():
			p.y -= 3*sin(g.t*2.8+j)
		if g.dragging_slot != j:
			_item(ci,g.id,j,p,1.0)
	if g.burst > 0.07 and not G.reduced_motion():
		var k: float = 1-g.burst/0.85
		for i in 14:
			var p := center+Vector2.from_angle(PI+i*PI/13.0)*(96+105*k)+Vector2(0,124*k*k)
			Art.star(ci,p.x,p.y,(1-k)*13,GOLD if i%2 else PAPER,4)
	Art.rr(ci,g.cx()-333,71,666,46,23,PAPER)
	Art.txt(ci,g._instruction(),g.cx()-55,94,21,INK)
	for j in 3:
		var x: float = g.cx()+218+j*40
		Art.star(ci,x,94,15,GOLD if g.s.placed[j] else Color("#d6d5dc"))
	if g.dragging_slot >= 0:
		_item(ci,g.id,g.dragging_slot,g.drag_pos+Vector2(off,-15),1.14)


static func _inside(ci: CanvasItem, g, off: float) -> void:
	var home: bool = g.id in ["p_birthday","p_visit"]
	var wall := Color(G.WALLS[g.s.wall]) if home else (Color("#ffdace") if g.id == "p_cake" else Color("#d8e4fb"))
	var floor_color := Color(G.FLOORS[g.s.floor]) if home else Color("#e8b888")
	g.bg(ci,wall)
	for x in range(0,int(g.vw),69):
		Art.line(ci,x,-900,x,292,wall.darkened(0.045),5)
	Draw.wood(ci,294,g.vw,floor_color)
	Art.rr(ci,0,283,g.vw,16,4,PAPER)
	for x in [off+115,off+845]:
		Art.rr(ci,x-67,116,134,152,29,PAPER)
		Art.rr(ci,x-57,126,114,132,23,Color("#9cddfc"))
		Art.circ(ci,x+22,164,21,Color("#ffe68c"))
		Art.ell(ci,x-21,204,29,9,PAPER)
		Art.rr(ci,x-4,120,8,143,3,PAPER)
		Art.rr(ci,x-63,183,126,8,3,PAPER)
		Art.rr(ci,x-76,256,152,15,6,Color("#b87254"))
	if home:
		for layer in 3:
			for d in g.s.layout:
				if G.FURN[d[0]].layer == layer:
					Art.draw_furn(ci,d[0],Art.xf(off+56+8.48*d[1],294,0.55))
		Art.ell(ci,off+480,331,237,48,Color("#b486ae"))
		Art.ell(ci,off+480,328,217,40,Color("#f8cfca"))
	for side in [-1,1]:
		var last := Vector2(g.cx()+side*123,-10)
		for i in 7:
			var p := Vector2(g.cx()+side*(123+60*i),34+sin(i*0.57)*75)
			ci.draw_line(last,p,INK,2,true)
			var m := (last+p)*0.5
			Art.polyf(ci,[m.x-18,m.y,m.x+18,m.y,m.x,m.y+33], [GOLD,Color("#f5818b"),Color("#6ecfbb")][i%3])
			last = p
	if home and ci.get_viewport_rect().size.y > 875:
		Art.txt(ci,"%s's %s" % [Party.name_of(g.host_id).left(14),G.HOMES.values()[g.s.home].name],g.cx(),-42,22,INK)


static func _park(ci: CanvasItem, g, off: float) -> void:
	g.bg(ci,Color("#bdeaff"))
	for i in 7:
		Art.ell(ci,off+i*171,289,151,96,Color("#99d795"))
	ci.draw_rect(Rect2(-100,285,g.vw+200,1700),Color("#8acf82"))
	Art.rr(ci,-100,347,g.vw+200,96,45,Color("#f0cc98"))
	Art.tree(ci,off+144,318,1.26)
	for x in [g.cx()-94,g.cx()+94]:
		Art.rr(ci,x-8,262,16,62,5,INK)
	for i in 3:
		Art.rr(ci,g.cx()-119,214+26*i,238,22,7,Color("#bd704d"))
	Art.rr(ci,g.cx()-130,279,260,20,8,Color("#f8b474"))
	var fx := off+815
	Art.rr(ci,fx-89,270,178,48,24,Color("#98afce"))
	Art.ell(ci,fx,274,89,22,PAPER)
	Art.ell(ci,fx,273,80,15,Color("#53b6ee"))
	for i in 3:
		ci.draw_arc(Vector2(fx+(i-1)*27,256),36,PI,TAU,32,Color("#4cace7"),6,true)
	Art.rr(ci,fx-16,213,32,60,13,PAPER)
	Art.ell(ci,fx,215,49,13,Color("#9ab7d7"))
	Art.ell(ci,fx,209,49,10,PAPER)
	for i in 16:
		var px := off+i*64
		Art.circ(ci,px,320+cos(i*7.0)*12,6,PAPER if i%2 else GOLD)


static func _item(ci: CanvasItem, id: String, j: int, p: Vector2, size: float) -> void:
	ci.draw_set_transform_matrix(Art.xf(p.x,p.y,size))
	match id:
		"p_cake":
			match j:
				0:
					Art.polyf(ci,[-35,-16,19,-34,21,25,-11,16],Color("#ee7da1"))
					Art.polyf(ci,[19,8,34,32,9,22],INK)
					Art.rr(ci,-21,-15,32,12,6,PAPER)
				1:
					for k in 3:
						var x := (k-1)*23
						var y := -17 if k == 1 else 3
						Art.circ(ci,x,y,17,Color("#db425b"))
						Art.ell(ci,x+4,y-15,12,6,Color("#4d9e58"))
						Art.circ(ci,x-5,y-5,4,PAPER)
				2:
					Art.star(ci,0,-5,35,Color("#bc7026"))
					Art.star(ci,0,-8,32,GOLD)
		"p_fort":
			match j:
				0:
					Art.rr(ci,-37,-26,74,49,16,Color("#c85f7a"))
					Art.rr(ci,-34,-28,68,44,15,Color("#ff90af"))
					Art.circ(ci,0,-6,6,PAPER)
				1:
					Art.rr(ci,-39,-18,78,39,13,Color("#7161b6"))
					Art.rr(ci,-39,-29,78,29,13,Color("#ad98e7"))
					for n in 3: Art.star(ci,(n-1)*22,-15,8,PAPER)
				2:
					ci.draw_arc(Vector2(0,-23),17,PI,TAU,24,INK,5,true)
					Art.rr(ci,-22,-25,44,46,10,GOLD)
					Art.rr(ci,-26,-28,52,11,5,INK)
					Art.rr(ci,-26,16,52,11,5,INK)
					Art.ell(ci,0,1,10,13,PAPER)
		"p_hunt":
			Art.circ(ci,0,0,38,Color(1,1,1,0.66))
			if j == 0:
				Art.polyf(ci,[-18,17,-20,-5,-10,-19,23,-26,20,3,11,15,-7,20],Color("#399362"))
				Art.polyf(ci,[-17,16,-18,-5,-9,-17,21,-24],Color("#8bc958"))
				Art.line(ci,-24,25,14,-15,Color("#236b45"),4)
			elif j == 1:
				Art.star(ci,0,0,30,GOLD)
			else:
				for n in 5:
					var tip := Vector2(0,19)+Vector2.from_angle(-PI*0.5+(n-2)*0.38)*36
					Art.line(ci,0,19,tip.x,tip.y,Color("#cd6180"),21)
					Art.circ(ci,tip.x,tip.y,11,Color("#cd6180"))
				for n in 5:
					var tip := Vector2(0,19)+Vector2.from_angle(-PI*0.5+(n-2)*0.38)*36
					var tint := Color("#ffa6a7") if n%2 else Color("#ffcfb4")
					Art.line(ci,0,19,tip.x,tip.y,tint,16)
					Art.circ(ci,tip.x,tip.y,8,tint)
				Art.rr(ci,-12,15,24,10,5,Color("#cd6180"))
		"p_visit":
			if j == 1:
				Art.rr(ci,-4,-14,8,45,4,INK)
				Art.rr(ci,-24,23,48,9,4,INK)
				Art.polyf(ci,[-20,-36,20,-36,36,2,-36,2],Color("#ffb038"))
			else: Art.txt(ci,"🍎" if j == 0 else "🧸",0,0,62,INK)
		"p_birthday":
			if j == 0:
				Art.rr(ci,-36,-15,72,36,9,Color("#cf7859"))
				Art.rr(ci,-36,-21,72,17,8,Color("#fff5ed"))
				for n in 3: Art.circ(ci,(n-1)*19,-24,7,Color("#ec5570"))
			elif j == 1:
				for n in 3:
					var x := (n-1)*22
					Art.rr(ci,x-7,-17,14,43,5,TEAM[n])
					Art.ell(ci,x,-28,6,11,GOLD)
			else: Art.txt(ci,"🎉",0,0,62,INK)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _project(ci: CanvasItem, g, p: Vector2) -> void:
	var x := p.x
	var y := p.y
	var done: Array = g.s.placed
	match g.id:
		"p_cake","p_birthday":
			for side in [-1,1]:
				Art.rr(ci,x+side*95-9,266,18,62,7,Color("#945737"))
			Art.rr(ci,x-125,251,250,31,11,Color("#c37250"))
			Art.rr(ci,x-125,246,250,24,10,Color("#ffe099"))
			Art.ell(ci,x,246,105,17,PAPER)
			if g.id == "p_cake" or done[0]:
				Art.rr(ci,x-82,187,164,60,15,Color("#d08952"))
				Art.rr(ci,x-82,218,164,9,4,PAPER)
				var icing := Color("#fc9fb2") if done[0] else Color("#f6bf78")
				Art.ell(ci,x,191,82,20,icing)
				if done[0]:
					for k in 9:
						Art.rr(ci,x-82+k*18,189,20,17+k%3*7,10,icing)
			if g.id == "p_cake":
				for k in 3:
					if done[1]: _item(ci,g.id,1,Vector2(x+(k-1)*52,182),0.51)
					if done[2]: Art.star(ci,x+(k-1)*46,218,15,GOLD)
			elif done[1]:
				for k in 3:
					var wx := x+(k-1)*43
					Art.rr(ci,wx-5,147,10,38,4,TEAM[k])
					if not done[2]: Art.ell(ci,wx,138,6,10,GOLD)
		"p_fort":
			for side in [-1,1]:
				Art.line(ci,x+side*107,313,x-side*18,137,Color("#98553d"),11)
			if done[1]:
				Art.polyf(ci,[x-118,308,x,142,x+118,308],Color("#9e83da"))
				Art.polyf(ci,[x-61,308,x,194,x+61,308],Color("#554f8b"))
				for side in [-1,1]: Art.star(ci,x+side*54,257,16,PAPER)
			if done[0]:
				for side in [-1,1]: _item(ci,g.id,0,Vector2(x+side*39,296),1)
			if done[2]:
				Art.circ(ci,x,204,56,Color(1,0.91,0.37,0.27))
				_item(ci,g.id,2,Vector2(x,207),0.8)
		"p_visit":
			Art.rr(ci,x-114,242,228,65,23,Color("#6b91ae"))
			Art.rr(ci,x-101,200,202,81,24,Color("#88bbc9"))
			for k in 3:
				if done[k]:
					var q := Vector2(x+(k-1)*71,251)
					if k == 1: ci.draw_circle(q-Vector2(0,20),53,Color(1,1,0.55,0.45))
					_item(ci,g.id,k,q,0.92)
		"p_hunt":
			ci.draw_arc(p,55,PI,TAU,32,Color("#865136"),9,true)
			Art.rr(ci,x-86,y-13,172,60,19,Color("#ae693f"))
			for k in 3:
				if done[k]: _item(ci,g.id,k,Vector2(x+(k-1)*47,y-14),0.61)
			for k in 3: Art.rr(ci,x-87,y+k*15,174,10,5,Color("#efb766"))


static func _friend(ci: CanvasItem,g,i: int,off: float) -> void:
	var p: Vector2 = g.feet[i]+Vector2(off,0)
	var held: bool = g.s.carry[i] == 1
	var color: Color = TEAM[i]
	var hop := 0.0 if G.reduced_motion() else sin(PI*g.cheer[i]/0.58)
	var phase: float = 0 if G.reduced_motion() else g.stride[i]
	Art.ell(ci,p.x,p.y,45,11,color)
	Art.draw_char(ci,g.avatar(i),Art.xf(p.x,p.y-19*hop,0.80,g.face[i]),
		{"walk":phase,"reach":0.86 if held else hop,"push":held,"jump":hop})
	if held:
		var j: int = g.s.job[i]
		var hand := p+Vector2(g.face[i]*56,-63)
		if g.pass_left[j] > 0:
			var k: float = 1-g.pass_left[j]/0.28
			var start: Vector2 = g.pass_from[j]+Vector2(off,0)
			hand = start.lerp(hand,k)-Vector2(0,80*sin(k*PI))
		g.held_art(ci,j,hand)
	var label := "You" if g.players[i] == g.me else Party.name_of(g.players[i]).left(10)
	var w := maxf(60,Art.txt_w(label,17)+24)
	# Keep the name badge clear of the counter and raised beds.
	var label_y := p.y-40 if g.id in ["p_chef","p_farm"] else p.y+14
	var label_x := clampf(p.x,w/2,g.vw-w/2)
	Art.rr(ci,label_x-w/2,label_y-12,w,24,12,color)
	Art.txt(ci,label,label_x,label_y,17,PAPER)
	if g.bubble_t[i] > 0 and g.s.emotes[i] >= 0:
		Art.bubble(ci,p.x,p.y-151,Net.EMOTES[g.s.emotes[i]])

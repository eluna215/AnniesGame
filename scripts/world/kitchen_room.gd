extends Control
## The home kitchen worktop. Drag food, or tap it and then tap a destination.

const Props = preload("res://scripts/world/kitchen_props.gd")
const Art = preload("res://scripts/draw/art.gd")
const INK := Color("#444455")
const Food = preload("res://scripts/draw/food_art.gd")
const SIZE := Vector2(820,405)
const STORAGE := {"fridge":Rect2(17,10,201,214), "cupboard":Rect2(602,10,201,214)}
const BOOK := Rect2(236,22,348,190)
const TARGETS := {
	"counter":Rect2(14,245,227,111),"plate":Rect2(247,245,122,111),
	"blender":Rect2(378,235,136,121),"oven":Rect2(523,241,154,115),"serve":Rect2(687,227,122,133)
}
const FIRST_HINT := "Open a door. Drag food to a station or tap each in turn."
const PAPER := Color("#fffbeb")
const BROWN := Color("#914c35")
const TEAL := Color("#26776e")
const GOLD := Color("#ffcd60")
var doors := {"fridge":0.0, "cupboard":0.0}
var page := 0
var flip := 0.0
var direction := 1
var flight := {}
var pulse := 0.0
var last := ""
var recipe_glow := 0.0
var reaction_time := 0.0

var kitchen: Dictionary
var previous := {}
var storage := ""
var selected := {}
var pressed_prop := {}
var press_pos := Vector2.ZERO
var pointer_pos := Vector2.ZERO
var dragging := false
var pointer_active := false
var touch_index := -1
var reaction := ""
var message := FIRST_HINT


func _ready() -> void:
	get_viewport().size_changed.connect(_cancel_pointer)
	name = "KitchenRoom"
	custom_minimum_size = SIZE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	kitchen = Props.prepare(G.save.get("kitchen", {}))


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1:
			touch_index = event.index
			_press(event.position)
		elif event.index == touch_index and not event.pressed:
			if event.canceled:
				_cancel_pointer()
			else:
				_release(event.position)
			touch_index = -1
		accept_event()
	elif event is InputEventScreenDrag and event.index == touch_index:
		_drag(event.position)
		accept_event()
	elif touch_index == -1 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
		accept_event()
	elif touch_index == -1 and event is InputEventMouseMotion and not pressed_prop.is_empty():
		_drag(event.position)
		accept_event()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_cancel_pointer()


func _press(at: Vector2) -> void:
	pointer_active = true
	pressed_prop = _prop_at(at)
	press_pos = at
	pointer_pos = at
	dragging = false


func _drag(at: Vector2) -> void:
	pointer_pos = at
	dragging = not pressed_prop.is_empty() and (dragging or at.distance_to(press_pos) > 8.0)
	queue_redraw()


func _release(at: Vector2) -> void:
	if not pointer_active:
		return
	if BOOK.has_point(press_pos) and absf(at.x-press_pos.x) > 30:
		_turn(1 if at.x < press_pos.x else -1)
	elif dragging or (not pressed_prop.is_empty() and at.distance_to(press_pos)>8):
		_place(pressed_prop, _target_at(at))
	elif at.distance_to(press_pos) <= 8.0:
		_tap(at)
	_cancel_pointer()


func _cancel_pointer() -> void:
	touch_index = -1
	pointer_active = false
	pressed_prop.clear()
	dragging = false
	queue_redraw()


func _tap(at: Vector2) -> void:
	if BOOK.has_point(at):
		_turn(1 if at.x>BOOK.get_center().x else -1)
		return
	var prop := _prop_at(at)
	var target := _target_at(at)
	if not selected.is_empty() and target != "" and target != selected.slot:
		_place(selected,target)
	elif not prop.is_empty():
		selected = {} if selected == prop else prop
		message = "Move %s or share it with your character." % Props.FOOD[prop.id] if not selected.is_empty() else FIRST_HINT
	else:
		for door in STORAGE:
			if STORAGE[door].has_point(at):
				storage = "" if storage == door else door
				selected = {}
				message = "Choose food. Tap the top edge to close." if storage != "" else FIRST_HINT
				Snd.sfx(door)
	queue_redraw()


func _turn(dir: int) -> void:
	direction = dir
	page = posmod(page+dir, Props.RECIPES.size())
	flip = 0.0 if G.reduced_motion() else 1.0
	var recipe: Dictionary = Props.RECIPES[page]
	message = "Use the %s to make %s." % [recipe.at,Props.FOOD[recipe.makes]]
	Snd.sfx("page")
	queue_redraw()


func _process(dt: float) -> void:
	var active := false
	for key in doors:
		var goal := 1.0 if key == storage else 0.0
		if doors[key] != goal:
			doors[key] = goal if G.reduced_motion() else move_toward(doors[key],goal,dt*2.8)
			active = true
	if flip > 0 or pulse > 0 or recipe_glow > 0 or reaction_time > 0 or not flight.is_empty():
		active = true
		flip = maxf(0,flip-dt*3.6)
		pulse = maxf(0,pulse-dt*2.3)
		recipe_glow = maxf(0,recipe_glow-dt)
		reaction_time = maxf(0,reaction_time-dt)
		if reaction_time == 0: reaction = ""
		if not flight.is_empty():
			flight.k += dt*3.8
			if flight.k >= 1:
				Snd.sfx(flight.cue)
				flight = {}
	if active: queue_redraw()


func _place(prop: Dictionary, target: String) -> void:
	if prop.is_empty() or target == "":
		return
	var result = Props.move(kitchen, prop, target)
	message = result.message
	if result.has("state"):
		previous = kitchen
		reaction = result.get("reaction", "")
		reaction_time = 1.8
		last = target
		recipe_glow = 0.95 if result.has("made") and not G.reduced_motion() else 0.0
		pulse = 0.0 if G.reduced_motion() else 1.0
		if result.has("made"):
			for j in Props.RECIPES.size():
				if Props.RECIPES[j].makes == result.made: page = j
		if not G.reduced_motion():
			var dest := Vector2(747,279)
			if target!="serve":
				dest = _token_center(target,result.state[target].size()-1,result.state)
			flight = {"from": pointer_pos if dragging else _token_center(prop.slot,prop.index,kitchen),
				"to":dest, "id":prop.id, "k":0.0}
		_commit(result.state)
		var cue := "pour" if prop.id in ["milk","batter"] else "plate"
		if target == "counter" and cue == "plate": cue = "chop"
		if target == "serve": cue = "bite"
		if result.has("made"):
			if target == "oven": cue = "sizzle"
			if target == "blender": cue = "blend"
			Snd.sfx("recipe_ready")
		if flight.is_empty(): Snd.sfx(cue)
		else: flight.cue = cue
	queue_redraw()


func undo() -> void:
	_clear_motion()
	if not previous.is_empty():
		_commit(previous)
		previous = {}
		reaction = ""
		message = "Last move undone."
	else:
		message = "Make a move first, then you can undo it."
	queue_redraw()


func _clear_motion() -> void:
	flight = {}
	pulse = 0
	recipe_glow = 0
	reaction_time = 0
	reaction = ""
	_cancel_pointer()


func reset() -> void:
	_clear_motion()
	previous = kitchen
	reaction = ""
	_commit(Props.empty())
	message = "A clean kitchen. Ready to cook again!"
	queue_redraw()


func _commit(next: Dictionary) -> void:
	kitchen = next
	selected = {}
	G.save.kitchen = next
	G.save_game()


func _target_at(at: Vector2) -> String:
	for slot in TARGETS:
		if TARGETS[slot].has_point(at):
			return slot
	return ""


func _token_rect(slot: String, index: int) -> Rect2:
	if Props.SUPPLIES.has(slot):
		var shelf: Rect2 = STORAGE[slot]
		return Rect2(shelf.position.x+6+(index%3)*63,56+(index/3)*78,63,75)
	var area: Rect2 = TARGETS[slot]
	var w: float = (area.size.x-8)/Props.CAPACITY[slot]
	return Rect2(area.position.x+4+index*w,270,w,55)


# Drawing, pickups and landings use the same center, even when two
# ingredients turn into one finished dish in the middle of a station.
func _token_center(slot: String, index: int, state: Dictionary) -> Vector2:
	var p := _token_rect(slot,index).get_center()
	if Props.SUPPLIES.has(slot):
		p += Vector2((1-index%3)*5,-5)
	elif slot!="counter" and state[slot].size()==1:
		p.x = TARGETS[slot].get_center().x
	return p


func _prop_at(at: Vector2) -> Dictionary:
	for slot in Props.CAPACITY:
		for index in range(kitchen[slot].size() - 1, -1, -1):
			if _token_rect(slot, index).has_point(at) or (slot != "counter" and kitchen[slot].size()==1 and TARGETS[slot].has_point(at) and at.y >= 262):
				return {"slot": slot, "index": index, "id": kitchen[slot][index]}
	if storage != "":
		for index in Props.SUPPLIES[storage].size():
			if _token_rect(storage, index).has_point(at):
				return {"slot": storage, "index": index, "id": Props.SUPPLIES[storage][index]}
	return {}


func _draw() -> void:
	Art.rr(self,0,0,820,405,21,Color("#fae7c9"))
	for y in range(32,235,36):
		Art.line(self,0,y,820,y,Color("#f6d9b6"),2)
		for x in range((y/36)%2*35,820,70): Art.line(self,x,y-32,x,y,Color("#f6d9b6"),2)
	Art.rr(self,0,228,820,162,17,Color("#d38d59"))
	Art.rr(self,0,232,820,126,17,Color("#efbd82"))
	for x in range(11,810,61): Art.line(self,x,235,x,355,Color("#e4b177"),2)
	_draw_book()
	for key in STORAGE: _door(key)
	_draw_stations()
	Art.rr(self,0,366,820,39,17,PAPER)
	Art.txt(self,message,410,386,17,INK)
	if not flight.is_empty():
		var k := smoothstep(0,1,flight.k)
		var p: Vector2 = flight.from.lerp(flight.to,k)-Vector2(0,42*sin(PI*k))
		Food.draw(self,flight.id,p,0.7)
	if dragging: Food.draw(self,pressed_prop.id,pointer_pos-Vector2(0,18),1.06)


func _door(key: String) -> void:
	var r: Rect2 = STORAGE[key]
	var x := r.position.x
	var cold := key == "fridge"
	var edge := TEAL if cold else BROWN
	var panel := Color("#86cfc4") if cold else Color("#dc985b")
	var light := Color("#dff8f5") if cold else Color("#ffdfaf")
	var progress := smoothstep(0.0,1.0,doors[key])
	Art.rr(self,x,15,201,212,18,edge.darkened(0.18))
	Art.rr(self,x,10,201,210,17,edge)
	Art.rr(self,x+7,47,187,164,11,light)
	for i in 2:
		Art.rr(self,x+5,127+i*77,191,9,4,edge)
		Art.rr(self,x+5,124+i*77,191,6,3,panel)
	if progress>0:
		for i in 6:
			var at := _token_center(key,i,kitchen)
			var held: bool = selected.get("slot")==key and selected.get("index")==i
			if held: Art.circ(self,at.x,at.y,29,GOLD)
			var name_id: String = Props.SUPPLIES[key][i]
			Food.draw(self,name_id,at-Vector2(0,5*(1-progress)),0.66)
		Art.rr(self,x+6,47,189,162,11,Color(0.1,0.15,0.25,(1-progress)*0.38))
	# The hinge stays fixed while the far edge swings out and catches light.
	var w := 186*cos(progress*PI*0.5)+4
	var sign_x := 1 if cold else -1
	var hinge := x+5 if cold else x+196
	var outer := hinge+sign_x*w
	var rise := sin(progress*PI)*9
	var left := minf(hinge,outer)
	Art.polyf(self,[hinge,47,outer,47-rise,outer,213+rise,hinge,213],panel)
	Art.rr(self,outer-4,47-rise,8,166+rise*2,4,edge.lightened(0.18))
	if w>30:
		var handle := outer-sign_x*13
		Art.rr(self,left+9,57,w-18,145,8,panel.lightened(0.13))
		if cold:
			Art.line(self,left,109,left+w,109,edge,4)
			if w>102:
				Art.star(self,left+w*0.31,83,16,GOLD)
				Art.heart(self,left+w*0.63,154,1.6,Color("#f36672"))
		else:
			for i in 3:
				Art.rr(self,left+10+(w-18)*(i+0.5)/3,63,4,130,2,panel)
		Art.rr(self,handle-5,119,10,50,5,edge)
		Art.rr(self,handle-5,116,10,50,5,PAPER)
	Art.txt(self,"Fridge" if cold else "Cupboard",x+100,29,19,PAPER)
	var arrow := -1 if storage==key else 1
	draw_polyline(PackedVector2Array([Vector2(x+163,29-4*arrow),Vector2(x+170,29+4*arrow),Vector2(x+177,29-4*arrow)]),PAPER,3,true)


func _draw_book() -> void:
	var recipe: Dictionary = Props.RECIPES[page]
	Art.rr(self,235,35,350,174,17,BROWN)
	Art.rr(self,237,27,346,177,15,Color("#c76157"))
	for side in [-1,1]:
		var x: int = 410 if side==1 else 244
		Art.rr(self,x,31,166,166,12,Color("#ebcba8"))
		Art.rr(self,x,25,166,167,12,PAPER)
		Art.line(self,x+16,63,x+150,63,Color("#ecd4af"),2)
		Art.circ(self,x+83+side*57,169,17,Color("#f7d79d"))
		var center := Vector2(x+83+side*57,169)
		draw_polyline(PackedVector2Array([center+Vector2(-side*4,-7),center+Vector2(side*4,0),center+Vector2(-side*4,7)]),BROWN,3,true)
	Art.rr(self,407,25,6,169,3,Color("#d9b899"))
	Art.txt(self,"You need",326,46,18,BROWN)
	Art.txt(self,Props.FOOD[recipe.makes],494,46,17,BROWN)
	for i in recipe.needs.size():
		var p := Vector2(326,103) if recipe.needs.size()==1 else Vector2(288+i*76,103)
		Food.draw(self,recipe.needs[i],p,0.8)
		Art.txt(self,Props.FOOD[recipe.needs[i]],p.x,141,13,INK)
	if recipe.needs.size()==2: Art.txt(self,"+",326,103,22,BROWN)
	Art.txt(self,"%d / %d" % [page+1,Props.RECIPES.size()],333,169,16,INK)
	Art.ell(self,494,140,51,11,Color("#ecd9bf"))
	Food.draw(self,recipe.makes,Vector2(494,107),1.13)
	Art.txt(self,recipe.at.capitalize(),477,168,17,TEAL)
	if flip>0:
		var x := 410+direction*162*cos((1-flip)*PI)
		var lift := 15*sin(PI*flip)
		if absf(x-410)>2:
			Art.polyf(self,[410,25,x,25-lift,x,191-lift,410,192],Color(1,0.94,0.79,sin(flip*PI)))


func _draw_stations() -> void:
	var hover := _target_at(pointer_pos) if dragging else ""
	for key in TARGETS:
		var a: Rect2 = TARGETS[key]
		if key == hover or (key==last and pulse>0):
			Art.rr(self,a.position.x,a.position.y,a.size.x,a.size.y,17,Color(1,0.95,0.6,0.88))
		elif not selected.is_empty() and key == Props.RECIPES[page].at:
			Art.ell(self,a.get_center().x,318,a.size.x*0.5,15,GOLD)
	Art.rr(self,14,261,227,67,12,BROWN)
	Art.rr(self,14,256,227,67,12,Color("#ffdfad"))
	Art.ell(self,308,305,60,24,Color("#779eaf"))
	Art.ell(self,308,299,60,24,PAPER)
	Art.ell(self,308,299,46,15,Color("#c6e6e6"))
	var shake := sin(recipe_glow*45)*4 if last=="blender" else 0.0
	Art.rr(self,472+shake,253,28,45,8,TEAL)
	Art.rr(self,479+shake,261,14,30,7,Color("#efbd82"))
	Art.polyf(self,[390+shake,251,484+shake,251,474+shake,312,400+shake,312],Color("#cdf3ec"))
	Art.rr(self,388+shake,244,98,9,4,TEAL)
	Art.rr(self,397,307,82,21,6,TEAL)
	Art.circ(self,460,317,5,GOLD)
	Art.rr(self,526,242,148,88,10,Color("#526574"))
	Art.rr(self,535,266,130,55,7,Color("#835344").lerp(Color("#ffb657"),recipe_glow if last=="oven" else 0.0))
	Art.rr(self,540,251,73,7,3,PAPER)
	for x in [635,653]: Art.circ(self,x,254,6,GOLD)
	for slot in Props.CAPACITY:
		var area: Rect2 = TARGETS[slot]
		Art.txt(self,slot.capitalize(),area.get_center().x,344,17,INK)
		for i in kitchen[slot].size():
			if slot == last and not flight.is_empty() and i == kitchen[slot].size()-1: continue
			if dragging and slot==pressed_prop.slot and pressed_prop.index==i: continue
			var p := _token_center(slot,i,kitchen)
			if slot=="blender": p.x += shake
			if selected.get("slot")==slot and selected.get("index")==i: Art.circ(self,p.x,p.y,27,GOLD)
			Food.draw(self,kitchen[slot][i],p,0.72 if kitchen[slot].size()>1 else 0.83)
		if last==slot and recipe_glow>0.12:
			for k in 6:
				var sparkle := area.get_center()+Vector2.from_angle(k*PI/3)*(63-16*recipe_glow)
				Art.star(self,sparkle.x,sparkle.y,9*recipe_glow,GOLD,4)
	var person := G.me().duplicate()
	if not person.is_empty():
		if reaction != "": person.mouth = reaction
		var jump := sin(PI*pulse) if last=="serve" else 0.0
		Art.draw_char(self,person,Art.xf(746,330-jump*10,0.62,-1),{"reach":jump})
	Art.txt(self,"Share",746,346,17,INK)

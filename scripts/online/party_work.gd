extends "res://scripts/online/party_shared.gd"
## Shared shifts use the same carry and hand-off protocol as building a fort.
## Players send gestures. Only the host advances an order, crop, checkout or catch.
const Jobs = preload("res://scripts/online/work_scenes.gd")
const Diner = preload("res://scripts/minigames/games.gd").Diner
const CROPS := ["carrot","potato","tomato","strawberry","apple","orange"]
const CHECKOUT := [Vector2(661,174),Vector2(772,174),Vector2(880,174)]
const GOAL := 12
var cart_x := 456.0
var advance := 0.0
var wrong_ingredient := -1
var retry_time := 0.0
var local_round := 0
var net_time := 0.0
var net_start := Vector2.ZERO
var net_down := false
var last_splash := -1.0
var local_score := 0
var landed := [0.0,0.0,0.0,0.0,0.0,0.0]
var launch := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]


func _init(activity: String) -> void:
	super(activity)
	if id=="p_fish":
		for i in 4: feet[i].y = 435


func setup() -> void:
	super()
	s.merge({"round":0,"clock":0.0,"credit":[0,0,0,0]})
	match id:
		"p_chef":
			s.ticket = -1
			_order()
		"p_grocery":
			s.cart = 456
			s.checkout = 0
		"p_farm":
			s.water = [-1.0,-1.0,-1.0,-1.0,-1.0,-1.0]
			s.tend = [-1,-1,-1,-1]
		"p_fish":
			s.walk = feet.duplicate()
			s.pos = feet.duplicate()
			s.nets = [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
			s.cast = [-1.0,-1.0,-1.0,-1.0]
			s.rest = [0.0,0.0,0.0,0.0]
			s.cool = [0.0,0.0,0.0,0.0,0.0,0.0]
			s.points = 0
			s.splash = Vector2.ZERO
			s.hit = -1.0


func _order() -> void:
	retry_time = 0.0
	var choices := []
	for k in Diner.DISHES.size():
		if Diner.DISHES[k].needs.size() == (2 if s.round == 0 else 3) and k != s.ticket: choices.append(k)
	s.ticket = choices.pick_random()
	var pantry: Array = Diner.ING.keys()
	pantry.shuffle()
	s.tray = Diner.DISHES[s.ticket].needs.duplicate()
	for item in pantry:
		if s.tray.size() == slots: break
		if not item in s.tray: s.tray.append(item)
	s.tray.shuffle()
	s.placed.fill(0)
	s.by.fill(-1)


func _times(values, n: int) -> bool:
	if not values is Array or values.size() != n: return false
	for v in values:
		if not v is float or not is_finite(v) or v < -1 or v > 1000000: return false
	return true


func _water_point(p) -> bool:
	return p is Vector2 and p.is_finite() and p.x >= 0 and p.x <= 960 and p.y >= 122 and p.y <= 349


func valid(st: Dictionary) -> bool:
	if not super(st) or not _times([st.get("clock")],1) or not ints(st.get("credit"),4,0,100000) or not ints([st.get("round")],1,0,2): return false
	match id:
		"p_grocery":
			return ints([st.get("cart")],1,104,850) and ints([st.get("checkout")],1,0,3)
		"p_chef":
			if not ints([st.get("ticket")],1,0,Diner.DISHES.size()-1) or not st.get("tray") is Array or st.tray.size()!=slots: return false
			for ingredient in st.tray:
				if not ingredient is String or not Diner.ING.has(ingredient) or st.tray.count(ingredient)!=1: return false
			for ingredient in Diner.DISHES[st.ticket].needs:
				if not ingredient in st.tray: return false
			return true
		"p_farm":
			return _times(st.get("water"),slots) and ints(st.get("tend"),4,-1,slots-1)
		"p_fish":
			if not st.get("nets") is Array or st.nets.size()!=4 or not _times(st.get("rest"),4) or not _times(st.get("cool"),slots) or not _times(st.get("cast"),4): return false
			for p in st.nets:
				if not _water_point(p) and not (p is Vector2 and p == Vector2.ZERO): return false
			return _times([st.get("hit")],1) and st.get("splash") is Vector2 and st.splash.is_finite() and ints([st.get("points")],1,0,GOAL)
	return false


func source(j: int) -> Vector2:
	match id:
		"p_grocery": return Vector2(71+j*91,175)
		"p_chef": return Vector2(104+j*150,416)
		"p_farm": return Vector2(83+j*159,405)
		"p_fish": return fish(j)
	return Vector2.ZERO


func station() -> Vector2:
	match id:
		"p_grocery": return Vector2(cart_x,393)
		"p_chef": return Vector2(480,258)
	return Vector2(480,227)


func _over_station(at: Vector2) -> bool:
	var delta := (station()-at).abs()
	return delta.x <= 116 and delta.y <= (64 if id == "p_grocery" else 80)


func _item_at(at: Vector2) -> int:
	if id == "p_fish": return -1
	for j in slots:
		if not s.placed[j] and source(j).distance_to(at)<(45 if id=="p_grocery" else 59): return j
	return -1


func _work_spot(i: int) -> Vector2:
	if id == "p_grocery": return Vector2(clampf(s.cart+[-113,113,-194,194][i],51,909),350)
	return Vector2(480+[-152,152,-265,265][i],336)


func _pickup_spot(j: int) -> Vector2:
	var p := source(j)
	return Vector2(p.x+(65 if j<3 else -65),328 if id == "p_grocery" else 367)


func complete() -> bool:
	match id:
		"p_grocery": return s.checkout == 3
		"p_chef": return s.round == 2 and plated()
		"p_fish": return s.points >= GOAL
	return super()


func plated() -> bool:
	return s.placed.count(1) == Diner.DISHES[s.ticket].needs.size()


func ripe(j: int) -> bool:
	return s.water[j]>=0 and s.clock-s.water[j]>=1.4


func fish(j: int) -> Vector2:
	var rate := 0.43+0.042*j
	return Vector2(480+405*sin(s.clock*rate+j*2.28+0.3),153+(j%3)*61+sin(s.clock*1.8+j)*8)


func _walk(p: Vector2) -> void:
	if id=="p_fish": p.y = 435
	if id in ["p_farm","p_chef"]: p.y = clampf(p.y,332,367)
	super(p)


func _cast(i: int, start: Vector2, at: Vector2) -> void:
	if s.rest[i]>s.clock or complete(): return
	s.nets[i] = at
	s.cast[i] = s.clock
	s.walk[i] = Vector2(clampf(at.x+(68 if i%2 else -68),56,904),435)
	for j in range(slots,-1,-1):
		if j<slots and s.cool[j]>s.clock: continue
		var p := fish(j)
		if p.distance_to(start if start==at else Geometry2D.get_closest_point_to_segment(p,start,at))>40: continue
		s.hit = s.clock
		s.splash = p
		if j == slots:
			s.rest[i] = s.clock+0.85
			s.points = maxi(0,s.points-2)
			break
		s.cool[j] = s.clock+1.9
		s.credit[i] += 1
		s.points = mini(GOAL,s.points+(3 if j==0 else 1))
		if complete(): break
	_publish()


func act(a: Dictionary) -> void:
	if s.is_empty(): return
	a.round = s.round
	super(a)


func on_input(from: int,a: Dictionary) -> void:
	var i := idx(from)
	if not host or i<0 or end_t>=0 or s.done or a.get("round") != s.round: return
	var j = a.get("slot")
	if a.has("slot"):
		if not (j is int) or j<0 or j>=slots or id=="p_fish" or complete(): return
		if id=="p_chef" and not s.tray[j] in Diner.DISHES[s.ticket].needs: return
		if id=="p_farm" and not ripe(j): return
	if id=="p_grocery" and not complete():
		if a.has("push") and s.checkout == 0 and ints([a.push],1,104,850):
			if s.job[i]>=0: return
			s.cart = a.push
			s.walk[i] = _work_spot(i)
			for k in players.size():
				if s.carry[k] and s.deliver[k]: s.walk[k] = _work_spot(k)
			_publish()
			return
		if a.has("checkout") and a.checkout is int and a.checkout==s.checkout and not 0 in s.placed:
			s.cart = 665+87*s.checkout
			s.walk[i] = Vector2(s.cart-90,331)
			s.checkout += 1
			s.credit[i] += 1
			_publish()
			return
	if id=="p_farm":
		var patch = a.get("water")
		if patch is int and patch>=0 and patch<slots and s.water[patch]<0 and s.job[i]<0:
			if patch in s.tend: return
			s.tend[i] = patch
			s.walk[i] = _pickup_spot(patch)
			_publish()
			return
		if a.has("walk") or a.has("slot"): s.tend[i] = -1
	if id=="p_fish" and _water_point(a.get("cast")) and _water_point(a.get("from")):
		_cast(i,a.from,a.cast)
		return
	super(from,a)


func _arrive(i: int) -> bool:
	if id=="p_farm" and s.tend[i]>=0:
		s.water[s.tend[i]] = s.clock
		s.tend[i] = -1
		s.credit[i] += 1
		return true
	if id=="p_grocery" and s.deliver[i] and s.carry[i] and absf(cart_x-s.cart)>3: return false
	var carried: bool = s.carry[i] == 1
	var done := super(i)
	if carried and done: s.credit[i] += 1
	return done


func update(dt: float) -> void:
	retry_time = maxf(0,retry_time-dt)
	if not s.is_empty() and end_t<0:
		s.clock += dt
		for j in slots: landed[j] = maxf(0,landed[j]-dt)
		if id=="p_grocery": cart_x = move_toward(cart_x,s.cart,dt*570)
		if host and id=="p_chef" and plated() and not complete():
			advance += dt
			if advance>1.6:
				advance = 0
				s.round += 1
				_order()
				_publish()
	super(dt)


func _placement_sound() -> String:
	if id == "p_chef": return "recipe_ready" if plated() else "plate"
	if id == "p_fish": return "splash"
	return super()


func changed() -> void:
	if s.round != local_round:
		seen.fill(0)
		local_round = s.round
	if not G.reduced_motion():
		for j in slots:
			var giver: int = s.by[j]
			if s.placed[j] and not seen[j] and giver>=0:
				launch[j] = feet[giver]+Vector2(face[giver]*56,-63)
				landed[j] = 0.31
	if id=="p_fish" and last_splash!=s.hit:
		last_splash = s.hit
		if s.hit>=0: Snd.sfx("bad" if s.points<local_score else ("win" if complete() else "good"))
		local_score = s.points
	if id=="p_grocery" and s.checkout!=local_score:
		local_score = s.checkout
		Snd.sfx("checkout" if complete() else "pop")
	super()


func _sweep(at: Vector2) -> void:
	if not _water_point(at) or complete(): return
	if not net_down:
		net_start = at
		net_down = true
	act({"cast":at, "from":net_start})
	net_time = t
	net_start = at


func preview(start: Vector2, finish: Vector2) -> void:
	if s.is_empty(): return
	if id=="p_fish":
		var offset := Vector2(cx()-480,0)
		if not _water_point(start-offset): return
		if not net_down: _sweep(start-offset)
		if t-net_time>=0.105: _sweep(finish-offset)
	else: super(start,finish)


func gesture(start: Vector2, finish: Vector2) -> void:
	if s.is_empty() or end_t>=0 or idx(me)<0: return
	var off := Vector2(cx()-480,0)
	var at := finish-off
	var j := _item_at(start-off)
	if start.y>=467:
		super(start,finish)
		return
	if id=="p_fish" and _water_point(start-off):
		_sweep(at)
		return
	if id=="p_grocery":
		if not 0 in s.placed:
			for k in CHECKOUT.size():
				if at.distance_to(CHECKOUT[k])<55 and s.checkout==k:
					act({"checkout":k})
					return
		if _over_station(start-off) and idx(me)>=0 and s.job[idx(me)]<0 and s.checkout==0:
			act({"push":clampi(roundi(at.x),104,850)})
			return
	if j >= 0:
		if id=="p_farm" and not ripe(j):
			if s.water[j] < 0:
				if s.job[idx(me)]>=0: _tell("Bring your crop to the basket first")
				else: act({"water":j})
			else: _tell("Watch it grow!")
			return
		if id=="p_chef" and not s.tray[j] in Diner.DISHES[s.ticket].needs:
			wrong_ingredient = j
			retry_time = 0.65
			_tell("Look at the ingredients on the order")
			return
		if id=="p_chef":
			hint_left = 0
			retry_time = 0.0
	super(start,finish)


func avatar(i: int) -> Dictionary:
	var look := super(i)
	if id=="p_chef":
		look = look.duplicate()
		look.hat = "chef"
		look.topColor = "#fff4db"
	return look


func _instruction() -> String:
	if hint_left > 0: return hint
	if complete(): return "Great teamwork! You did it!"
	var i := idx(me)
	if i<0: return ""
	if id!="p_fish" and s.job[i]>=0:
		if s.deliver[i]: return "Bringing it to the %s" % DEST[id]
		return "Bring it to the %s or tap a friend" % DEST[id]
	match id:
		"p_grocery":
			if not 0 in s.placed: return ["Tap the scale to weigh your food","Tap the scanner","Tap the bag to pack"][s.checkout]
			return "Fill the cart together. Drag its handle to move."
		"p_chef":
			if plated(): return "Order ready!"
			return "Order %d of 3  ·  %s" % [s.round+1,Diner.DISHES[s.ticket].name]
		"p_farm": return "Tap soil to water. Bring ripe crops to the basket."
		"p_fish": return "Sweep the fish. Gold gives 3. Avoid jellyfish!"
	return ""


func held_art(ci: CanvasItem,j: int,p: Vector2) -> void:
	Jobs.item(ci,self,j,p,0.8)


func draw(ci: CanvasItem) -> void:
	if s.is_empty():
		banner(ci,"Joining your friends…")
		return
	Jobs.paint(ci,self)
	var status := "%d of 6" % s.placed.count(1)
	if id=="p_fish": status = "%d / %d stars" % [s.points,GOAL]
	if id=="p_chef": status = "%d / 3 orders" % (s.round+int(plated()))
	footer(ci,status)
	end_banner(ci)

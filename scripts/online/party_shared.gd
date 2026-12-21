extends "res://scripts/online/party_games.gd".PGame
## The host owns every pickup, hand-off and placement. Travel uses a common
## 960-unit stage, so a phone and tablet can see the same scene at different widths.
const Art = preload("res://scripts/draw/art.gd")
const Room = preload("res://scripts/online/party_room.gd")
const MAX_VISIT_ITEMS := 8
const WALK_SPEED := 491.0
const NAMES := {
	"p_cake": ["icing", "berries", "stars"],
	"p_fort": ["cushions", "blanket", "lantern"],
	"p_hunt": ["leaf", "star", "shell"],
	"p_visit": ["snacks", "lamp", "toy"],
	"p_birthday": ["cake", "candles", "party blower"]
}
const DEST := {"p_grocery":"cart","p_farm":"basket","p_chef":"plate","p_cake": "cake", "p_fort": "fort", "p_hunt": "basket", "p_visit": "sofa", "p_birthday": "table"}
const START := [Vector2(265, 388), Vector2(695, 388), Vector2(60, 332), Vector2(900, 332)]

var slots := 3
var id: String
var share_t := 0.0
var carriers := [-1,-1,-1]
var pass_from := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var pass_left := [0.0,0.0,0.0]
var feet := START.duplicate()
var stride := [0.0, 0.0, 0.0, 0.0]
var face := [1, -1, 1, -1]
var cheer := [0.0, 0.0, 0.0, 0.0]
var bubble_t := [0.0, 0.0, 0.0, 0.0]
var last_wave := [0, 0, 0, 0]
var seen := [0, 0, 0]
var burst := 0.0
var next_key := 0.0
var dragging_slot := -1
var drag_pos := Vector2.ZERO
var hint := ""
var hint_left := 0.0


func _init(activity: String) -> void:
	super()
	id = activity
	if Party.GAMES[id].get("work",false):
		slots = 6
		for i in range(3,slots):
			seen.append(0)
			carriers.append(-1)
			pass_from.append(Vector2.ZERO)
			pass_left.append(0.0)
	title = Party.GAMES[id].name
	fun = 0
	pay = 0


func setup() -> void:
	var home := G.HOMES.keys().find(G.save.home.type)
	var layout := []
	if id in ["p_visit", "p_birthday"]:
		var room_width: float = G.HOMES[G.save.home.type].room
		for item in G.save.home.items:
			if layout.size() == MAX_VISIT_ITEMS:
				break
			if G.FURN.has(item.id):
				layout.append([item.id, clampi(roundi(float(item.x) * 100.0 / room_width), 0, 100)])
	s = {"placed": [0, 0, 0], "by": [-1,-1,-1], "home": maxi(0, home), "emotes": [-1,-1,-1,-1], "done": 0,
		"wall": maxi(0, G.WALLS.find(G.save.home.wall)), "floor": maxi(0, G.FLOORS.find(G.save.home.floor)), "layout": layout,
		"wave": [0,0,0,0], "job": [-1,-1,-1,-1], "carry": [0,0,0,0], "deliver": [0,0,0,0],
		"walk": START.duplicate(), "pos": START.duplicate()}

	for i in range(3,slots):
		s.placed.append(0)
		s.by.append(-1)


func valid(st: Dictionary) -> bool:
	if not (ints(st.get("placed"), slots, 0, 1) and ints(st.get("emotes"), 4, -1, Net.EMOTES.size() - 1)
		and ints([st.get("home")], 1, 0, G.HOMES.size() - 1) and ints([st.get("done")], 1, 0, 1)
		and ints([st.get("wall")], 1, 0, G.WALLS.size() - 1) and ints([st.get("floor")], 1, 0, G.FLOORS.size() - 1)
		and _valid_layout(st.get("layout")) and ints(st.get("job"), 4, -1, slots-1) and ints(st.get("carry"), 4, 0, 1)
		and ints(st.get("deliver"), 4, 0, 1) and ints(st.get("by"), slots, -1, players.size()-1)
		and ints(st.get("wave"), 4, 0, 65535)):
		return false
	for key in ["pos", "walk"]:
		if not st.get(key) is Array or st[key].size() != 4:
			return false
		for p in st[key]:
			if not _on_floor(p): return false
	for i in 4:
		var j: int = st.job[i]
		if j >= 0 and (i >= players.size() or st.job.count(j) > 1 or st.placed[j] != 0): return false
		if j < 0 and (st.carry[i] != 0 or st.deliver[i] != 0): return false
	return true


func _on_floor(p) -> bool:
	return p is Vector2 and p.is_finite() and p.x >= 49 and p.x <= 911 and p.y >= 305 and p.y <= 440


func _valid_layout(layout) -> bool:
	if typeof(layout) != TYPE_ARRAY or layout.size() > MAX_VISIT_ITEMS:
		return false
	for item in layout:
		if (typeof(item) != TYPE_ARRAY or item.size() != 2 or typeof(item[0]) != TYPE_STRING or not G.FURN.has(item[0])
			or not ints([item[1]], 1, 0, 100)):
			return false
	return true


func source(j: int) -> Vector2:
	if id == "p_hunt":
		var spots := [Vector2(145,217), Vector2(479,250), Vector2(815,224)]
		# The host picks a shared layout using the normal session number.
		var layout := int(Party.sess.get("n",1))%4
		if layout == 2: spots = [Vector2(748,170),Vector2(211,225),Vector2(563,298)]
		if layout == 3: spots = [Vector2(495,252),Vector2(76,180),Vector2(808,316)]
		if layout == 0: spots = [Vector2(863,227),Vector2(345,152),Vector2(135,307)]
		return spots[j]
	return Vector2(120 + j*360, 404)


func station() -> Vector2:
	return Vector2(480,399) if id == "p_hunt" else Vector2(480,246)


func _pickup_spot(j: int) -> Vector2:
	var p := source(j)
	return Vector2(p.x + (72 if j == 0 else -72), clampf(p.y+75, 315, 433))


func _work_spot(i: int) -> Vector2:
	return Vector2(480 + [-145,145,-230,230][i], 410 if id == "p_hunt" else (331 if i < 2 else 361))


func _locked(slot: int) -> bool:
	return slot > 0 and ((id == "p_cake" and s.placed[0] == 0) or (id == "p_birthday" and s.placed[slot - 1] == 0))


func _standing_room(at: Vector2, i: int) -> Vector2:
	# Keep friends side by side if they both tap the same part of the floor.
	for dx in [0,96,-96,192,-192,288,-288]:
		var p := at + Vector2(dx,0)
		if not _on_floor(p): continue
		var clear := true
		for other in players.size():
			if other != i and absf(s.walk[other].x-p.x)<89 and absf(s.walk[other].y-p.y)<118:
				clear = false
				break
		if clear: return p
	return at


func on_left(player_id: int) -> void:
	# A finished peer closes a few frames before the others. Keep the
	# original player indices until the final celebration has ended.
	if end_t < 0 and not over: super(player_id)


func on_state(st: Dictionary) -> void:
	if not host and st.has("placed") and not st.has("walk"):
		done_in(1.5,"Please update both games to play together.",0)
		return
	super(st)


func _publish() -> void:
	s.pos = feet.duplicate()
	share_t = 0.0
	push()
	changed()


func _clear(i: int) -> void:
	s.job[i] = -1
	s.carry[i] = 0
	s.deliver[i] = 0


func on_input(from: int, a: Dictionary) -> void:
	var i := idx(from)
	if not host or i < 0 or i >= 4 or s.done == 1 or end_t >= 0.0: return
	var slot = a.get("slot")
	var emote = a.get("emote")
	var other = a.get("give")
	if emote is int and emote >= 0 and emote < Net.EMOTES.size():
		s.emotes[i] = emote
		s.wave[i] = (s.wave[i]+1) % 65536
	elif slot is int and slot >= 0 and slot < slots:
		if s.placed[slot] == 1 or (slot in s.job and s.job[i] != slot): return
		if s.job[i] != slot:
			_clear(i)
			s.job[i] = slot
			s.walk[i] = _pickup_spot(slot)
		s.deliver[i] = int(a.get("place", true) == true)
		if s.carry[i]: s.walk[i] = _work_spot(i) if s.deliver[i] else feet[i]
	elif _on_floor(a.get("walk")):
		if not s.carry[i]: _clear(i)
		s.deliver[i] = 0
		s.walk[i] = _standing_room(a.walk,i)
	elif other is int and other >= 0 and other < players.size() and other != i:
		if not s.carry[i] or s.job[other] >= 0: return
		s.job[other] = s.job[i]
		s.carry[other] = 1
		_clear(i)
		s.walk[i] = feet[i]
	elif a.get("put_back", false) == true:
		_clear(i)
		s.walk[i] = feet[i]
	elif a.get("finish", false) == true and (from == host_id or complete()):
		s.done = 1
	else:
		return
	_publish()


func _arrive(i: int) -> bool:
	var j: int = s.job[i]
	if j < 0: return false
	if not s.carry[i]:
		s.carry[i] = 1
		if s.deliver[i]: s.walk[i] = _work_spot(i)
		return true
	if not s.deliver[i] or _locked(j): return false
	s.placed[j] = 1
	s.by[j] = i
	_clear(i)
	return true


func update(dt: float) -> void:
	super(dt)
	if s.is_empty() or end_t >= 0: return
	var dirty := false
	burst = maxf(0, burst-dt)
	for j in slots: pass_left[j] = maxf(0,pass_left[j]-dt)
	hint_left = maxf(0, hint_left-dt)
	for i in players.size():
		bubble_t[i] = maxf(0, bubble_t[i]-dt)
		cheer[i] = maxf(0, cheer[i]-dt)
		var old: Vector2 = feet[i]
		feet[i] = old.move_toward(s.walk[i], WALK_SPEED*dt)
		var dist := old.distance_to(feet[i])
		if dist > 0.1:
			stride[i] += dist*0.056
			if absf(feet[i].x-old.x)>0.1: face[i] = signf(feet[i].x-old.x)
		else:
			stride[i] = 0.0
			face[i] = 1 if feet[i].x < 480 else -1
		if host and feet[i] == s.walk[i] and _arrive(i): dirty = true
	if host:
		share_t += dt
		if dirty or share_t >= 1.5: _publish()


func changed() -> void:
	for i in players.size():
		if last_wave[i] != s.wave[i]:
			bubble_t[i] = 2.6
			last_wave[i] = s.wave[i]
		if not host and feet[i].distance_to(s.pos[i]) > 34:
			feet[i] = s.pos[i]
	for j in slots:
		var who: int = s.job.find(j)
		if who < 0 or not s.carry[who]:
			carriers[j] = -1
			pass_left[j] = 0.0
		elif carriers[j] != who:
			if carriers[j] >= 0 and not G.reduced_motion():
				var giver: int = carriers[j]
				pass_from[j] = feet[giver]+Vector2(56*face[giver],-63)
				pass_left[j] = 0.28
			carriers[j] = who
		if seen[j] == 0 and s.placed[j] == 1:
			seen[j] = 1
			if s.by[j] >= 0: cheer[s.by[j]] = 0.58
			burst = 0.85
			Snd.sfx(_placement_sound())
	if s.done == 1: done_in(0.6, "Thanks for playing together!", 0)


func _placement_sound() -> String:
	return "win" if complete() else "good"


func _emote_box(i: int) -> Dictionary:
	return {"x": cx() - 443.0 + i * 66.0, "y": 475.0, "w": 58.0, "h": 49.0}


func _done_box() -> Dictionary:
	return {"x": cx() + 252, "y": 475.0, "w": 186.0, "h": 49.0}


func _item_at(at: Vector2) -> int:
	for j in slots:
		if not s.placed[j] and at.distance_to(source(j)) <= (35 if id == "p_hunt" else 65): return j
	return -1


func _over_station(at: Vector2) -> bool:
	var d := (at - station()).abs()
	return d.x <= 135 and d.y <= (64 if id == "p_hunt" else 103)


func _tell(text: String) -> void:
	hint = text
	hint_left = 2.0


func _walk(p: Vector2) -> void:
	act({"walk": p.clamp(Vector2(49,305),Vector2(911,440))})


func keys(dt: float) -> void:
	if s.is_empty() or end_t >= 0: return
	next_key -= dt
	var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if next_key <= 0 and axis != Vector2.ZERO:
		next_key = 0.12
		_walk(feet[idx(me)] + axis*60)


func down(x: float, y: float) -> void:
	gesture(Vector2(x,y), Vector2(x,y))


func gesture(start: Vector2, finish: Vector2) -> void:
	if s.is_empty() or end_t >= 0: return
	var drag := start.distance_to(finish) > 10
	var i := idx(me)
	if i < 0: return
	if start.y >= 467:
		if drag: return
		for k in Net.EMOTES.size():
			if Art.hit(_emote_box(k), start.x, start.y):
				act({"emote": k})
				return
		if Art.hit(_done_box(), start.x, start.y):
			if host or complete(): act({"finish": true})
			else: _tell("Finish your tasks together")
		return
	var offset := Vector2(cx()-480,0)
	var at := finish - offset
	var j := _item_at(start - offset)
	var job: int = s.job[i]
	if j >= 0:
		if j in s.job and job != j:
			_tell("Your friend has that one")
			return
		if drag and not _over_station(at):
			_tell("Drag to the " + DEST[id])
			return
		if not drag and job == j:
			act({"put_back": true})
		else:
			act({"slot": j, "place": drag})
		return
	if _over_station(at) and job >= 0:
		act({"slot": job, "place": true})
		return
	if s.carry[i]:
		for other in players.size():
			if other != i and at.distance_to(feet[other]-Vector2(0,68)) < 60:
				if s.job[other] == -1: act({"give": other})
				else: _tell("Your friend's hands are full")
				return
	if at.y >= 125 and at.y < 468: _walk(at)


func preview(start: Vector2, finish: Vector2) -> void:
	if s.is_empty(): return
	var offset := Vector2(cx()-480,0)
	dragging_slot = _item_at(start-offset)
	drag_pos = finish-offset


func complete() -> bool:
	return not 0 in s.placed


func held_art(ci: CanvasItem, j: int, p: Vector2) -> void:
	Room._item(ci,id,j,p,0.75)


func avatar(i: int) -> Dictionary:
	return Party.char_of(players[i])


func _instruction() -> String:
	if hint_left > 0: return hint
	var i := idx(me)
	if i < 0: return ""
	var j: int = s.job[i]
	if complete(): return "You did it together!"
	if j >= 0:
		if s.deliver[i] and _locked(j):
			return "Waiting for the %s" % NAMES[id][0 if id == "p_cake" else j-1]
		if s.deliver[i]: return "Bringing the " + NAMES[id][j]
		if not s.carry[i]: return "Picking up the " + NAMES[id][j]
		return "Tap the %s or a friend" % DEST[id]
	if id == "p_hunt": return "Find a treasure and put it in the basket"
	return "Drag an item to the %s or tap to carry it" % DEST[id]


func draw(ci: CanvasItem) -> void:
	bg(ci, Color("#ffecd9"))
	if s.is_empty():
		banner(ci, end_text if end_t >= 0 else "Joining your friends…")
		return
	Room.paint(ci, self)
	footer(ci,"%d of 3 done" % s.placed.count(1))


func footer(ci: CanvasItem, progress: String) -> void:
	for i in Net.EMOTES.size():
		Art.button(ci, _emote_box(i), Color.WHITE, Net.EMOTES[i], 24)
	var ready: bool = complete()
	if ready or host:
		Art.button(ci, _done_box(), Color("#97e4b4") if ready else Color("#ffe9c5"), "Done together" if ready else "End activity", 18)
	else:
		Art.txt(ci,progress,cx()+340,501,19,Art.DARK)
	Art.txt(ci, "Tap the floor to walk", cx(), 501, 18, Art.DARK)
	end_banner(ci)

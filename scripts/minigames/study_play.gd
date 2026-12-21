extends "res://scripts/minigames/task_player.gd"
## The card under the finger is the proposed answer. A drag never substitutes
## the correct answer for the player's choice, even if dropped on a hint.
const ODD := ["chick", "clue", "cavity"]
var home: Vector2
var destination: Vector2
var return_in := 0.0
var carried := EMPTY
var shelf_choices: Array
var flight := 0.0
var start_pos: Vector2


func reset_position() -> void:
	g.schoolroom = id not in ["ladder", "chick", "mail", "cavity"]
	size = 0.77
	speed = 950
	home = Vector2(g.cx()-399, 482)
	if id == "ladder":
		size = 0.52
		home = Vector2(g.cx()-228, 500)
	stand(home)
	flight = 0
	carried = EMPTY
	tip = "Carry an answer to the board or tap a tile"
	match id:
		"mail": tip = "Drag the matching stamp to the envelope"
		"pairs": tip = "Slide between two books to match them"
		"shelf": tip = "Put the missing piece on the shelf"
		"words": tip = "Bring letters to the board to spell the word"
		"ladder": tip = "Drag each number to the ladder in order"
		"teacher": tip = "Stamp the pupil’s answer on the board"
		"chick", "clue", "cavity": tip = "Drag the odd one to your character or tap it"


func _slots() -> Array:
	match id:
		"sums", "spell": return g.layout()
		"teacher": return [g.btn(0), g.btn(1)]
		"math", "shapes", "pattern": return g.cards()
	var items := []
	match id:
		"shelf":
			for i in g.choices.size(): items.append(g.choice_rect(i))
		"mail":
			for i in g.tiles.size(): items.append(g.rect(i))
		"words":
			for i in g.tiles.size(): items.append(g.rect(i))
		"pairs":
			for i in g.cards.size(): items.append(g.rect(i))
		"chick", "clue", "cavity":
			for i in g.pics.size(): items.append(g.cell(i))
		"ladder":
			for q in g.nums: items.append(g.spot(q.slot))
	return items


func _zone() -> Rect2:
	var x: float = g.cx()
	match id:
		"ladder": return Rect2(x-318, 108, 178, 412)
		"shelf": return Rect2(x-422, 111, 844, 217)
		"words": return Rect2(x-320, 96, 640, 268)
		"mail": return Rect2(x-166, 71, 405, 184)
		"math": return Rect2(x-334, 76, 668, 175)
		"shapes", "pattern": return Rect2(x-351, 81, 702, 228)
		"chick", "clue", "cavity": return Rect2(home-Vector2(83,207), Vector2(175,232))
	return Rect2(x-332, 80, 664, 280)


func _landing() -> Vector2:
	if id == "words":
		return Vector2(g.cx() + (g.pos - (g.word.length()-1)*0.5)*78, 285)
	if id == "shelf":
		var n: int = g.row.size() + g.want.size()
		return Vector2(g.cx()+(g.row.size()+g.filled-(n-1)*0.5)*minf(92,800.0/n), 214)
	if id == "mail": return Vector2(g.cx()+82,148)
	if id == "ladder":
		return Vector2(home.x, 500-(g.next_n-0.5)*350.0/g.nums.size())
	return _zone().get_center()


func pick(at: Vector2) -> int:
	var slots := _slots()
	for i in slots.size():
		if hit(slots[i], at):
			if id == "words" and (g.tiles[i].used or g.wait > 0): return EMPTY
			if id == "pairs" and (g.cards[i].gone or g.peek > 0 or g.wait > 0): return EMPTY
			if id == "mail" and g.tiles[i].gone: return EMPTY
			if id == "ladder" and g.nums[i].done: return EMPTY
			if id not in ["words", "mail", "pairs"] and g.lock > 0: return EMPTY
			return i
	return EMPTY


func approach(at: Vector2) -> void:
	if id == "ladder": return
	if id in ODD and dragging:
		go(home, at.x)
		return
	var side := -1 if at.x < g.cx() else 1
	if held == EMPTY:
		go(Vector2(g.cx()+side*395, clampf(at.y+81,253,501)), g.cx())
		return
	var x := at.x + side*94
	go(Vector2(x, clampf(at.y+100, 265, 505)), at.x)
	return_in = 0.48


func use(at: Vector2) -> void:
	if held < 0: return
	if id == "pairs":
		if dragging:
			var other := pick(at)
			if other == EMPTY or other == held: return
			if g.first < 0: tap(origin)
			if g.first == held: tap(at)
		else:
			tap(origin)
		return
	if dragging and not _zone().has_point(at): return
	destination = _landing()
	var before: int = g.score
	var clock: float = g.time
	tap(origin)
	if g.time < clock:
		return
	if g.score > before:
		action(destination, true)
	if id == "ladder":
		if not G.reduced_motion():
			carried = held
			start_pos = at if dragging else origin
			flight = 0.28
	else:
		carried = held
		if id == "shelf": shelf_choices = g.choices
		start_pos = origin
		flight = 0.38 if not dragging and not G.reduced_motion() else 0
		if not dragging: go(Vector2(origin.x-79, minf(508,origin.y+82)), origin.x)
		return_in = 0.49


func tick(dt: float) -> void:
	if id == "ladder":
		var y: float = 500 - maxf(0, g.next_n-1.5)*350.0/g.nums.size()
		go(Vector2(home.x, y), g.cx())
		if feet.distance_to(goal) > 2: reach = 0.26
	elif return_in > 0:
		return_in -= dt
		if return_in <= 0:
			var side := -1 if feet.x < g.cx() else 1
			if id in ODD: side = -1
			go(Vector2(g.cx()+side*399, home.y), g.cx())
	if id == "shelf" and not is_same(shelf_choices, g.choices): flight = 0
	flight = maxf(0, flight-dt)
	super.tick(dt)


func _tile(ci: CanvasItem, i: int, p: Vector2) -> void:
	Art.rr(ci, p.x-37, p.y-30, 74, 68, 13, Color("#c58455"))
	Art.rr(ci, p.x-37, p.y-34, 74, 68, 13, PAPER)
	match id:
		"math":
			for slot in g.PAT[g.counts[i]]:
				Art.circ(ci, p.x+(slot%3-1)*17, p.y+(floori(slot/3.0)-1)*17, 6, Color(g.COLS[i]))
		"shapes", "pattern": Art.shape(ci, g.choices[i][0], p.x, p.y, 24, Color(g.choices[i][1]))
		"teacher": Art.txt(ci, "Right" if i==0 else "Wrong", p.x, p.y, 18, INK)
		"words": Art.txt(ci, g.tiles[i].ch, p.x, p.y, 34, INK)
		"sums", "spell": Art.txt(ci, str(g.q.choices[i]), p.x, p.y, 29, INK)
		"shelf": g.thing(ci, g.choices[i], p.x, p.y, 42)
		"mail": Art.txt(ci, g.tiles[i].pic if g.tiles[i].gone or g.face_up(i) else "?", p.x, p.y, 30, INK)
		"pairs": Art.txt(ci, g.cards[i].pic if g.cards[i].up else "?", p.x, p.y, 30, INK)
		"ladder": Art.txt(ci, str(g.nums[i].n), p.x, p.y, 30, INK)
		_: Art.txt(ci, g.pics[i], p.x, p.y, 38, INK)


func draw(ci: CanvasItem) -> void:
	g.draw(ci)
	if id != "ladder":
		for side in [-1, 1]:
			var x: float = g.cx()+side*402
			Art.ell(ci, x, 488, 58, 17, Color(0.16,0.11,0.26,0.09))
	actor(ci, flight > 0)
	if dragging and held >= 0:
		if id != "pairs":
			var zone := _zone()
			ci.draw_rect(zone, GOLD if not zone.has_point(point) else Color("#72ca82"), false, 5, true)
		_tile(ci, held, point)
	elif flight > 0 and id == "ladder":
		var k := 1.0-flight/0.28
		var p := start_pos.lerp(destination, k) - Vector2(0, 45*sin(PI*k))
		Art.circ(ci, p.x, p.y, 36-25*k, Color("#e2573f"))
		Art.txt(ci, str(g.nums[carried].n), p.x, p.y, int(32-17*k), PAPER)
	elif flight > 0:
		var k := 1.0-flight/0.38
		var p := start_pos.lerp(carry_at(), minf(k*3,1)).lerp(destination, maxf(0,(k-0.33)/0.67))
		_tile(ci, carried, p - Vector2(0, 43*sin(k*PI)))
	effects(ci)

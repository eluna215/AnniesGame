extends Control
## A single continuous aisle. Tap to toss an item or lift and drop it by hand.
## Nothing here spends coins or alters the family's real food inventory.

const Art = preload("res://scripts/draw/art.gd")
const STOCK := ["Apple", "Carrot", "Milk", "Bread", "Rice", "Cheese"]
const INK := Color("#38465b")
const WOOD := Color("#ae6751")
const GREEN := Color("#27796d")
const BASE := Vector2(960, 460)
const STATIONS := [685.0, 785.0, 889.0]
var cart := 234.0
var goal := 234.0
var walk := 0.0
var items: Array[int] = []
var step := 0
var hint: Label
var hand := -1
var held := -1
var start := Vector2.ZERO
var pointer := Vector2.ZERO
var offset := 0.0
var flight := -1
var from := Vector2.ZERO
var progress := 0.0
var pulse := 0.0
var board: Control


func open(ui) -> void:
	name = "Market"
	hint = ui.mk_lbl("", 18, INK, 390)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board = ui.mk_pic(BASE, _paint)
	board.name = "GroceryAisle"
	board.mouse_filter = MOUSE_FILTER_STOP
	board.gui_input.connect(_handle)
	add_child(board)
	var row = ui.hbox(12)
	add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	row.offset_top = 7
	row.offset_left = 14
	row.offset_right = -12
	row.add_child(ui.mk_lbl("Grocery", 24))
	row.add_child(hint)
	if Net.online and not Net.friends.is_empty():
		row.add_child(ui.mk_btn("Play together", ui.GREEN, Party.invite.bind("p_grocery"), 17))
	row.add_child(ui.mk_btn("Back to street", Color.WHITE, ui.close, 17))
	resized.connect(_fit)
	ui.enter_location("town_grocery", self, hint)
	_fit()
	_say()


func _fit() -> void:
	_cancel()
	board.size = BASE
	board.scale = Vector2.ONE * minf(size.x / BASE.x, (size.y - 68) / BASE.y)
	board.position = (size - BASE * board.scale) * 0.5 + Vector2(0, 32)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel()


func _cancel() -> void:
	hand = -1
	held = -1
	if is_instance_valid(board):
		board.queue_redraw()


func _say() -> void:
	match step:
		0: hint.text = "Drag the cart. Tap or toss food into it!" if items.is_empty() else "%d in your cart. " % items.size() + ("Tap the scale to weigh." if _weight() else "Tap the scanner.")
		1: hint.text = "%d g of produce. Now tap the scanner." % _weight()
		2: hint.text = "All scanned! Tap the bag to pack."
		3: hint.text = "Groceries packed! Tap the cart to shop again."


func _weight() -> int:
	return (180 if 0 in items else 0) + (95 if 1 in items else 0)


func _process(dt: float) -> void:
	var dir := Input.get_axis("ui_left", "ui_right")
	if dir and hand == -1:
		goal = clampf(cart + dir * 38, 182, 870)
	if cart == goal and flight == -1 and pulse <= 0:
		return
	if cart != goal:
		var before := cart
		cart = move_toward(cart, goal, dt * 820)
		walk += (cart - before) * 0.043
	if flight >= 0:
		progress += dt * 2.9
		if progress >= 1.0:
			flight = -1
	pulse = maxf(0, pulse - dt)
	board.queue_redraw()


func _handle(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var finger := -2
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		finger = e.index
	elif not (e is InputEventMouseMotion or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)):
		return
	if hand != -1 and hand != finger:
		return
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if hand == -1:
			return
		pointer = e.position
		if held == -2:
			goal = clampf(pointer.x - offset, 182, 870)
		board.queue_redraw()
		return
	if e.pressed:
		hand = finger
		start = e.position
		pointer = start
		if _basket().has_point(start):
			held = -2
			offset = start.x - cart
		elif step == 0 and start.y > 92 and start.y < 224 and start.x < 610:
			var i := clampi(roundi((start.x - 67) / 98), 0, 5)
			if i not in items:
				held = i
				Snd.sfx("tap")
		board.queue_redraw()
	elif hand == finger:
		if not e.canceled:
			_release(e.position)
		_cancel()


func _basket() -> Rect2:
	return Rect2(cart - 115, 270, 201, 163)


func _release(p: Vector2) -> void:
	var tap := p.distance_to(start) < 20
	if step == 3 and held == -2 and tap:
		items.clear()
		step = 0
		goal = 234
		_say()
		return
	if held >= 0:
		if not tap and not _basket().grow(22).has_point(p):
			hint.text = "Drop it in the green cart or tap the food."
			return
		items.append(held)
		flight = held if not G.reduced_motion() else -1
		from = p
		progress = 0
		pulse = 0.36
		Snd.sfx("pop")
		_say()
		return
	if held == -2 and not tap and p.y > 245:
		goal = clampf(p.x - offset, 182, 870)
		return
	if p.x >= 620 and p.y <= 265 and not items.is_empty() and step < 3:
		var station := clampi(roundi((p.x - 685) / 102), 0, 2)
		var expected := 1 if step == 0 and not _weight() else step
		if station == expected:
			step = station + 1
			pulse = 0.48
			goal = 678 + station * 76
			flight = -1
			if step == 3:
				Snd.sfx("checkout")
			else:
				Snd.tone(523 if step == 1 else 1046, 0.14, "sine", 0.18)
		_say()
	elif held == -2 and tap and step == 0 and not items.is_empty():
		items.pop_back()
		flight = -1
		_say()
	elif held == -1:
		goal = clampf(p.x, 182, 870)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#ffefce"))
	var seam := board.position.y + 260 * board.scale.y
	draw_rect(Rect2(0, seam, size.x, size.y - seam), Color("#f1cda3"))
	for i in range(0, int(size.x), 90):
		Art.rr(self, i, 68, 44, maxf(0, board.position.y - 66), 0, Color("#f7dcb1"))
		Art.line(self, i, seam, i, size.y, Color("#e2bc95"), 2)
	for y in range(int(seam), int(size.y), 62):
		Art.line(self, 0, y, size.x, y, Color("#e2bc95"), 2)
	if board.position.y > 258:
		_shopfront()
	var end := board.position.y + BASE.y * board.scale.y
	if size.y - end > 144:
		var middle := (end + size.y) / 2
		Art.rr(self, size.x * 0.19, middle - 49, size.x * 0.62, 98, 48, Color("#65aea1"))
		Art.rr(self, size.x * 0.19 + 10, middle - 39, size.x * 0.62 - 20, 78, 39, GREEN)
		for i in range(-2, 3):
			var cx := size.x * 0.5 + i * 105.0
			Art.ell(self, cx - 8, middle - 2, 10, 16, Color("#98ceac"))
			Art.ell(self, cx + 8, middle + 2, 10, 16, Color("#f6cf78"))
			Art.line(self, cx - 19, middle + 21, cx + 16, middle - 21, GREEN, 4)


func _shopfront() -> void:
	# Taller screens have room to see the trees and rooftops across the road.
	var base := board.position.y - 27
	var h := minf(296, base - 112)
	var w := size.x * 0.28
	for i in 3:
		var x := size.x * (i + 0.5) / 3.0
		Art.rr(self, x - w / 2 - 9, base - h - 10, w + 18, h + 16, 22, Color("#fffdf1"))
		Art.rr(self, x - w / 2, base - h, w, h, 15, Color("#abddea"))
		Art.ell(self, x + 34, base - h * 0.75, 44, 13, Color("#e5fbff"))
		Art.ell(self, x + 52, base - h * 0.79, 24, 12, Color("#e5fbff"))
		Art.rr(self, x - w / 2, base - 28, w, 28, 7, Color("#9ccc8f"))
		Art.miniature(self, G.place(["bakery", "school", "salon"][i]), Vector2(x + 21, base - 19), Vector2(w * 0.7, h * 0.68))
		Art.tree(self, x - w * 0.26, base - 9, minf(h / 216.0, 0.92))
		Art.rr(self, x - 4, base - h, 8, h, 2, Color("#fffdf1"))
		Art.rr(self, x - w / 2 - 15, base - 8, w + 30, 15, 6, WOOD)
		var y := base - h + 35
		Art.line(self, x, 64, x, y, INK, 4)
		Art.circ(self, x, y + 7, 18, Color("#fff3ad"))
		Art.dome(self, x, y, 38, GREEN)
		Art.rr(self, x - 40, y - 4, 80, 9, 4, Color("#448b7e"))


func _paint(ci: CanvasItem) -> void:
	Art.rr(ci, 0, 0, 960, 264, 0, Color("#fff1d1"))
	for i in 24:
		var stripe := Color("#ff8372") if i % 2 == 0 else Color("#fffaf0")
		Art.rr(ci, i * 40, -18, 40, 52, 15, stripe)
	for i in 3:
		Art.rr(ci, 18 + i * 196, 48, 187, 185, 16, [Color("#92cc97"), Color("#a0d6e2"), Color("#f6bc75")][i])
		Art.txt(ci, ["Produce", "Breakfast", "Pantry"][i], 111 + i * 196, 70, 20, INK)
	Art.rr(ci, 8, 214, 598, 48, 6, WOOD)
	for i in 6:
		var x := 67 + i * 98
		Art.rr(ci, x - 41, 94, 82, 110, 10, Color("#fff9df"))
		Art.ell(ci, x, 177, 31, 8, Color("#e2c392"))
		if i not in items and held != i:
			food(ci, i, Vector2(x, 147), 1.0)
		elif i in items:
			Art.star(ci, x, 139, 17, Color("#ffcf50"))
		Art.txt(ci, STOCK[i], x, 236, 17, Color.WHITE)
	_checkout(ci)
	Art.ell(ci, cart - 51, 423, 169, 18, Color(0.43, 0.22, 0.1, 0.12))
	Art.draw_char(ci, G.me(), Art.xf(cart - 145, 421, 0.95), {"walk": walk if cart != goal else 0.0, "reach": 1.0, "push": true})
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var bounce := sin(pulse * PI / 0.48) * 6.0 if not G.reduced_motion() else 0.0
	for dx in [-48, 51]:
		Art.circ(ci, cart + dx, 407, 17, INK)
		Art.circ(ci, cart + dx, 407, 9, Color("#f4e7d5"))
		Art.circ(ci, cart + dx + cos(cart / 16) * 5, 407 + sin(cart / 16) * 5, 3, GREEN)
	Art.line(ci, cart - 88, 345, cart - 60, 391, INK, 9)
	Art.line(ci, cart - 116, 345, cart - 80, 345, GREEN, 13)
	Art.rr(ci, cart - 68, 381, 139, 13, 6, INK)
	Art.rr(ci, cart - 74, 306 - bounce, 152, 73, 18, Color("#bce7d6"))
	for j in items.size():
		var i := items[j]
		if step == 3:
			food(ci, i, Vector2(866 + (j % 3) * 21, 140 - floorf(j / 3.0) * 20), 0.37)
			continue
		var at := Vector2(cart - 47 + j % 3 * 48, 339 - floorf(j / 3.0) * 40 - bounce)
		if i == flight:
			at = from.lerp(at, progress) - Vector2(0, sin(progress * PI) * 87)
		food(ci, i, at, 0.69)
	Art.rr(ci, cart - 80, 300 - bounce, 163, 12, 6, GREEN)
	for dx in range(-62, 80, 26):
		Art.line(ci, cart + dx, 309 - bounce, cart + dx, 370, GREEN, 6)
	Art.rr(ci, cart - 75, 362, 154, 18, 8, GREEN)
	if held >= 0:
		food(ci, held, pointer, 1.16)


func _checkout(ci: CanvasItem) -> void:
	checkout(ci,step,_weight(),not items.is_empty(),pulse,true)


static func checkout(ci: CanvasItem, step: int, weight: int, ready_to_pay: bool, pulse: float, signboard: bool) -> void:
	if signboard:
		Art.rr(ci, 620, 45, 323, 57, 16, GREEN)
		Art.txt(ci, "Checkout", 782, 72, 23, Color.WHITE)
	Art.rr(ci, 620, 204, 333, 58, 9, WOOD)
	for i in 3:
		var x: float = STATIONS[i]
		if ready_to_pay and (1 if step == 0 and not weight else step) == i:
			Art.circ(ci, x, 162, 51, Color("#ffde72"))
		Art.txt(ci, ["Scale", "Scan", "Bag"][i], x, 235, 18, Color.WHITE)
	Art.rr(ci, 649, 151, 72, 55, 13, Color("#569caa"))
	Art.rr(ci, 644, 143, 82, 12, 6, INK)
	Art.rr(ci, 657, 163, 56, 29, 6, Color.WHITE)
	Art.txt(ci, "%dg" % (weight if step else 0), 685, 177, 17, INK)
	Art.rr(ci, 746, 153, 76, 48, 10, INK)
	Art.rr(ci, 751, 160, 66, 31, 6, Color("#a1d9df"))
	Art.rr(ci, 752, 164 + 19 * pulse, 64, 6, 3, Color("#28ab77" if step >= 2 else "#f25859"))
	ci.draw_arc(Vector2(889, 144), 21, PI, TAU, 24, WOOD, 6, true)
	Art.rr(ci, 849, 142, 79, 66, 6, Color("#cb8a5d"))
	Art.rr(ci, 849, 142, 67, 66, 6, Color("#eda966"))
	Art.heart(ci, 883, 173, 1.28, Color("#fff0bb"))


static func food(ci: CanvasItem, i: int, at: Vector2, zoom: float) -> void:
	ci.draw_set_transform(at, 0, Vector2.ONE * zoom)
	match i:
		0:
			for x in [-10, 10]:
				Art.ell(ci, x, 2, 19, 25, Color("#e85346"))
			Art.line(ci, 0, -16, 6, -31, WOOD, 5)
			Art.ell(ci, -6, -30, 11, 5, GREEN)
			Art.ell(ci, -17, -7, 4, 7, Color("#ffa496"))
		1:
			for x in [-3, 11, 24]:
				Art.line(ci, 9, -12, x, -35, GREEN, 7)
			Art.polyf(ci, [-22, 32, -7, -22, 27, -10], Color("#f78032"))
			Art.ell(ci, 9, -13, 17, 10, Color("#ff9539"))
			Art.line(ci, -7, 0, 6, 5, WOOD, 3)
		2:
			Art.rr(ci, -19, -19, 38, 52, 6, Color("#95d7ea"))
			Art.polyf(ci, [-19, -18, -10, -33, 10, -33, 19, -18], Color("#5486be"))
			Art.rr(ci, -18, -11, 36, 34, 4, Color.WHITE)
			Art.heart(ci, 0, 5, 0.81, Color("#5486be"))
		3:
			Art.rr(ci, -24, -16, 48, 45, 8, WOOD)
			Art.ell(ci, 0, -13, 29, 18, WOOD)
			Art.rr(ci, -19, -18, 38, 42, 7, Color("#ffda90"))
			Art.ell(ci, 0, -13, 24, 13, Color("#ffda90"))
		4:
			Art.ell(ci, 0, -5, 28, 18, Color.WHITE)
			Art.ell(ci, 0, 3, 30, 24, Color("#53adba"))
			Art.rr(ci, -32, -8, 64, 10, 4, INK)
			Art.star(ci, 0, 12, 9, Color.WHITE)
		5:
			Art.polyf(ci, [-30, 0, 12, -26, 30, -14, 30, 22, -30, 22], Color("#ffbc38"))
			Art.polyf(ci, [-30, 0, 12, -26, 30, -14], Color("#ffdb5f"))
			for x in [-20, 0, 18]:
				Art.circ(ci, x, 9 - x * 0.3, 6, Color("#dc8927"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

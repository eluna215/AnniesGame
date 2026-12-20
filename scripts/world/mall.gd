extends Node2D
## Inside the mall: the three shops, the vending machines and the arcade.

const Art = preload("res://scripts/draw/art.gd")
const Canvas = preload("res://scripts/draw/canvas.gd")
const Actor = preload("res://scripts/draw/actor.gd")

const FY := 430.0     # floor line
const W := 2410.0     # how long the mall is

const SPOTS := [
	{"id": "exit", "x": 100.0, "w": 130.0, "label": "🚪 Town"},
	{"id": "clothes", "x": 440.0, "w": 300.0, "label": "👕 Clothes Shop", "color": "#ff9ecb"},
	{"id": "furn", "x": 810.0, "w": 300.0, "label": "🛋️ Home Store", "color": "#9be3b0"},
	{"id": "pets", "x": 1180.0, "w": 300.0, "label": "🐾 Pet Adoption", "color": "#c9a6ff"},
	{"id": "vend", "x": 1510.0, "w": 230.0, "label": "🥤 Vending Machines"},
	{"id": "arcade", "x": 1950.0, "w": 460.0, "label": "🕹️ Arcade"},
	{"id": "exit", "x": 2310.0, "w": 160.0, "label": "🚪 Town"},
]
const MANNEQUIN := {"skin": "#f6c8a0", "hair": "bob", "hairColor": "#5a3a1e", "eyes": "happy", "mouth": "smile",
	"top": "hoodie", "topColor": "#9b5de5", "bottom": "skirt", "bottomColor": "#ffd93d", "shoes": "#ff6b6b",
	"hat": "crown", "glasses": "shades"}

enum Intro { NONE, WALK, SHOP, MAP }

var main
var world: Node2D
var room: Node2D
var over: Node2D
var player: Node2D
var pet: Node2D
var shoppers := []

var px := 220.0
var target = null
var goto = null
var walk := 0.0
var face := 1.0
var pet_x := 150.0
var pet_walk := 0.0
var cam := 0.0
var vw := 960.0
var t := 0.0
var near = null
var intro_step := Intro.NONE
var _intro_start_x := 0.0


func _ready() -> void:
	world = Node2D.new()
	add_child(world)
	room = Canvas.new()
	room.fn = _draw_room
	world.add_child(room)
	for i in 4:
		var a = Actor.new()
		a.data = G.random_char()
		a.size = 0.92
		world.add_child(a)
		var x = randf_range(300.0, W - 200.0)
		shoppers.append({"a": a, "x": x, "target": x, "wait": randf_range(0.0, 3.0), "speed": randf_range(50.0, 90.0), "walk": 0.0, "lane": randf_range(14.0, 26.0)})
	pet = Actor.new()
	pet.kind = "pet"
	pet.size = 0.95
	world.add_child(pet)
	player = Actor.new()
	player.playable = true
	world.add_child(player)
	over = Canvas.new()
	over.fn = _draw_over
	world.add_child(over)


func enter(fresh: bool) -> void:
	player.reset_jump()
	if fresh:
		px = 220.0
		face = 1.0
		pet_x = 150.0
	target = null
	goto = null
	near = null
	refresh_all()


func refresh_all() -> void:
	player.data = G.me()
	player.refresh()
	pet.data = G.my_pet()
	pet.visible = not pet.data.is_empty()
	pet.refresh()


func start_intro() -> void:
	_intro_start_x = px
	_set_intro(Intro.WALK)


func finish_intro() -> void:
	if intro_step == Intro.NONE:
		return
	_set_intro(Intro.NONE)
	G.save.erase("mall_intro_pending")
	G.save_game()


func map_opened() -> void:
	if intro_step == Intro.MAP:
		finish_intro()


func _set_intro(step: Intro) -> void:
	intro_step = step
	var hint := ""
	match step:
		Intro.WALK: hint = "Welcome to the mall! Tap the floor or hold an arrow to walk."
		Intro.SHOP: hint = "Tap the Clothes Shop to go inside. Take a look around!"
		Intro.MAP: hint = "Tap Map to see the town. Pick a place to go there!"
	main.ui.set_mall_hint(hint)


func open_spot(s: Dictionary) -> void:
	if s.id != "exit" and intro_step in [Intro.WALK, Intro.SHOP]:
		_set_intro(Intro.MAP)
	match s.id:
		"exit":
			main.leave_mall()
		"clothes":
			main.ui.clothes_shop()
		"furn":
			main.ui.home_store("furn")
		"pets":
			main.ui.pet_shop("adopt")
		"vend":
			main.ui.vending()
		"arcade":
			main.ui.arcade()


func _process(dt: float) -> void:
	t += dt
	var vs = get_viewport_rect().size
	vw = G.frame_world(self, vs)

	var dir = 0
	if not G.modal:
		dir = G.move
		if dir == 0:
			dir = int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	if dir != 0:
		target = null
		goto = null
	elif target != null and not G.modal:
		var dx = target - px
		if abs(dx) < 6.0:
			target = null
			if goto != null:
				var s = goto
				goto = null
				open_spot(s)
		else:
			dir = int(sign(dx))
	if dir != 0:
		var previous_x := px
		var step = 270.0 * (0.6 if G.is_worn_out() else 1.0) * dt
		var destination = target if target != null else px + dir * step
		px = clampf(move_toward(px, destination, step), 70.0, W - 60.0)
		if previous_x < W - 60.0 and px == W - 60.0:
			target = null
			goto = null
			main.leave_mall()
		face = dir
		walk = walk + absf(px - previous_x) / 27.0 if px != previous_x else 0.0
	else:
		walk = 0.0
	if intro_step == Intro.WALK and absf(px - _intro_start_x) >= 36.0:
		_set_intro(Intro.SHOP)
	cam = clamp(px - vw * 0.5, 0.0, max(0.0, W - vw))
	world.position.x = -cam
	player.place_player(Vector2(px, FY + 36), dt)
	player.pose(walk, face)

	if pet.visible:
		var goal = px - face * 75.0
		if abs(goal - pet_x) > 8.0:
			var pd = sign(goal - pet_x)
			pet_x = move_toward(pet_x, goal, 300.0 * dt)
			pet_walk += dt * 12.0
			pet.pose(pet_walk, pd)
		else:
			pet.pose(0.0, face)
		pet.position = Vector2(pet_x, FY + 44)

	for n in shoppers:
		n.a.visible = n.x >= cam - 150.0 and n.x <= cam + vw + 150.0
		if n.wait > 0.0:
			n.wait -= dt
			n.a.pose(0.0, n.a.face)
		else:
			var dx = n.target - n.x
			if abs(dx) < 5.0:
				n.wait = randf_range(1.0, 5.0)
				n.target = randf_range(260.0, W - 160.0)
			else:
				n.x = move_toward(n.x, n.target, n.speed * dt)
				n.walk += dt * 8.0
				n.a.pose(n.walk, sign(dx))
		n.a.position = Vector2(n.x, FY + n.lane)

	var ns = null
	for s in SPOTS:
		if abs(px - s.x) < min(90.0, s.w * 0.4):
			ns = s
	if ns != near:
		near = ns
		if near == null:
			main.ui.set_actions("", [])
		else:
			var s = near
			main.ui.set_actions("mall:" + s.id, [[s.label, func(): open_spot(s)]])
	over.queue_redraw()


func request_jump() -> void:
	if visible and not G.modal:
		player.jump()


func _unhandled_input(e: InputEvent) -> void:
	if not visible or G.modal:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var m = world.make_input_local(e).position
		for s in SPOTS:
			if abs(m.x - s.x) < s.w * 0.5 and m.y < FY + 10.0 and m.y > FY - 300.0:
				target = s.x
				goto = s
				return
		target = clamp(m.x, 70.0, W - 60.0)
		goto = null
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_UP:
			request_jump()
			get_viewport().set_input_as_handled()
		elif (e.keycode == KEY_ENTER or e.keycode == KEY_SPACE) and near != null:
			open_spot(near)


# --------------------------------------------------------------- drawing

func _draw_room(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(-3000, -3000, W + 6000, 6000), Color("#3d3d5c"))
	ci.draw_rect(Rect2(0, -3000, W, 3000 + FY), Color("#f3ecff"))
	ci.draw_rect(Rect2(0, 60, W, 14), Color("#d9cdf5"))
	ci.draw_rect(Rect2(0, FY - 40, W, 40), Color("#e2d8f7"))
	# shiny tiled floor
	ci.draw_rect(Rect2(0, FY, W, 3000), Color("#f7f2ea"))
	for i in range(0, int(W / 120.0) + 1):
		ci.draw_rect(Rect2(i * 120.0, FY, 60, 3000), Color("#ece4d8"))
	ci.draw_rect(Rect2(0, FY, W, 6), Color("#cfc6b8"))
	# ceiling lights
	for i in range(0, int(W / 300.0) + 1):
		var cx = 165 + i * 300
		Art.line(ci, cx, 35, cx, 68, Color("#947977"), 3)
		Art.dome(ci, cx, 83, 23, Color("#bc836b"))
		Art.ell(ci, cx, 84, 23, 4, Color("#ffe5a4"))
		Art.polyf(ci, [130 + i * 300.0, 86, 200 + i * 300.0, 86, 250 + i * 300.0, 190, 80 + i * 300.0, 190], Color(1, 1, 0.8, 0.12))

	# the door back to town
	for door in [SPOTS[0], SPOTS[-1]]:
		ci.draw_set_transform(Vector2(door.x - 100, 0))
		Art.dome(ci, 100, FY - 150, 50, Color("#8d6748"))
		Art.rr(ci, 50, FY - 152, 100, 152, 4, Color("#8d6748"))
		Art.dome(ci, 100, FY - 138, 38, Color("#bfe9ff"))
		Art.rr(ci, 62, FY - 140, 76, 140, 4, Color("#bfe9ff"))
		ci.draw_rect(Rect2(97, FY - 174, 6, 165), Color("#8d6748"))
		ci.draw_rect(Rect2(62, FY - 130, 76, 6), Color("#8d6748"))
		Art.rr(ci, 68, FY - 76, 64, 7, 3, Color("#667887"))
		ci.draw_rect(Rect2(62, FY - 16, 76, 16), Color("#8d6748"))
		Art.sign_board(ci, 100, FY - 226, "🚪 Town", 15)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

	for s in SPOTS:
		match s.id:
			"clothes", "furn", "pets":
				_shop_front(ci, s)
			"vend":
				_vending(ci, s.x - 58, Color("#ff6b6b"), ["#ffd93d", "#6bcb77", "#ff9f43"])
				_vending(ci, s.x + 58, Color("#4d96ff"), ["#ff8ac4", "#ffffff", "#ffd93d"])
				Art.sign_board(ci, s.x, FY - 262, s.label)
			"arcade":
				Art.rr(ci, s.x - 230, FY - 272, 460, 272, 18, Color("#2a2550"))
				for k in 9:
					Art.circ(ci, s.x - 200 + k * 50, FY - 250, 6, Color(["#ffd93d", "#ff6b6b", "#4d96ff"][k % 3]))
				_cabinet(ci, s.x - 110, Color("#9b5de5"), "balloon")
				_cabinet(ci, s.x + 110, Color("#00a7c7"), "star")
				Art.sign_board(ci, s.x, FY - 296, s.label)
	# plants and a bench between the shops
	for x in [248.0, 995.0, 1365.0, 1680.0]:
		Art.draw_furn(ci, "plant", Art.xf(x, FY, 0.9))
	Art.rr(ci, 590, FY - 44, 70, 10, 4, Color("#c98f5a"))
	Art.rr(ci, 596, FY - 44, 7, 44, 2, Color("#8d6748"))
	Art.rr(ci, 647, FY - 44, 7, 44, 2, Color("#8d6748"))


func _shop_front(ci: CanvasItem, s: Dictionary) -> void:
	var col = Color(s.color)
	var x: float = s.x
	Art.rr(ci, x - 150, FY - 250, 300, 260, 16, col)
	# shop window
	Art.rr(ci, x - 134, FY - 196, 166, 150, 10, Color.WHITE)
	Art.rr(ci, x - 128, FY - 190, 154, 138, 6, col.lerp(Color("#fff2d7"), 0.77))
	Art.rr(ci, x - 127, FY - 66, 152, 13, 3, Color("#c59778"))
	match s.id:
		"clothes":
			Art.line(ci, x - 118, FY - 167, x - 74, FY - 167, Color("#977467"), 3)
			for k in 2:
				var peg = x - 110 + 21 * k
				Art.line(ci, peg, FY - 166, peg, FY - 158, Color("#977467"), 2)
				Art.polyf(ci, [peg - 6, FY - 158, peg + 6, FY - 158, peg + 12, FY - 149,
					peg + 7, FY - 145, peg + 7, FY - 133, peg - 7, FY - 133, peg - 7, FY - 145,
					peg - 12, FY - 149], Color("#729caa") if k == 0 else Color("#d89585"))
			Art.draw_char(ci, MANNEQUIN, Art.xf(x - 52, FY - 58, 0.62))
		"furn":
			Art.draw_furn(ci, "picture", Art.xf(x - 41, FY - 54, 0.45))
			Art.draw_furn(ci, "sofa", Art.xf(x - 52, FY - 58, 0.62))
			Art.draw_furn(ci, "lamp", Art.xf(x - 112, FY - 58, 0.62))
		"pets":
			for k in 3:
				var paw_x = x - 98 + 44 * k
				Art.ell(ci, paw_x, FY - 155, 6, 4, col.darkened(0.18))
				for toe in [-1, 0, 1]:
					Art.circ(ci, paw_x + toe * 5, FY - 162 + abs(toe) * 2, 2.5, col.darkened(0.18))
			Art.draw_pet(ci, {"type": "cat", "color": "#f2a65a", "acc": "bow"}, Art.xf(x - 92, FY - 60, 1.0))
			Art.draw_pet(ci, {"type": "bunny", "color": "#ffffff", "acc": "none"}, Art.xf(x - 22, FY - 60, 0.9, -1.0))
	Art.rr(ci, x - 134, FY - 52, 166, 8, 3, col.darkened(0.25))
	# door
	Art.rr(ci, x + 50, FY - 170, 84, 170, 8, col.darkened(0.4))
	Art.rr(ci, x + 58, FY - 162, 68, 100, 5, Color("#e3f4ff"))
	ci.draw_rect(Rect2(x + 58, FY - 140, 68, 5), col.darkened(0.4))
	Art.rr(ci, x + 61, FY - 26, 62, 17, 3, col.darkened(0.28))
	Art.circ(ci, x + 64, FY - 44, 5, Color("#ffd93d"))
	# striped awning
	var n = 11
	for k in n:
		Art.rr(ci, x - 160 + k * (320.0 / n), FY - 258, 320.0 / n + 0.5, 34, 7, Color.WHITE if k % 2 == 0 else col.darkened(0.25))
	Art.sign_board(ci, x, FY - 282, s.label)


func _vending(ci: CanvasItem, x: float, col: Color, snacks: Array) -> void:
	Art.rr(ci, x - 50, FY - 224, 100, 224, 12, col)
	Art.rr(ci, x - 40, FY - 210, 58, 130, 8, Color("#dff2ff"))
	for r in 4:
		for c in 3:
			Art.rr(ci, x - 35 + c * 18, FY - 204 + r * 31, 13, 20, 4, Color(snacks[(r + c) % 3]))
		ci.draw_rect(Rect2(x - 40, FY - 181 + r * 31, 58, 3), Color("#b9d6ea"))
	for k in 4:
		Art.circ(ci, x + 34, FY - 198 + k * 20, 6, Color.WHITE)
	Art.rr(ci, x - 36, FY - 62, 72, 28, 6, col.darkened(0.45))
	Art.rr(ci, x - 50, FY - 14, 100, 14, 4, col.darkened(0.3))


func _cabinet(ci: CanvasItem, x: float, col: Color, pic: String) -> void:
	Art.rr(ci, x - 62, FY - 196, 124, 196, 12, col)
	Art.rr(ci, x - 68, FY - 206, 136, 26, 10, col.lightened(0.25))
	Art.rr(ci, x - 50, FY - 170, 100, 78, 8, Color("#12122a"))
	Art.rr(ci, x - 44, FY - 164, 88, 66, 5, Color("#2de2e6"))
	if pic == "balloon":
		Art.ell(ci, x - 14, FY - 136, 12, 15, Color("#ff6b6b"))
		Art.ell(ci, x + 16, FY - 128, 10, 13, Color("#ffd93d"))
	else:
		Art.star(ci, x, FY - 132, 22, Color("#ffe066"))
	Art.polyf(ci, [x - 62, FY - 86, x + 62, FY - 86, x + 70, FY - 58, x - 70, FY - 58], col.darkened(0.25))
	Art.line(ci, x - 26, FY - 72, x - 26, FY - 92, Color("#33364a"), 5)
	Art.circ(ci, x - 26, FY - 96, 8, Color("#ff5a5a"))
	Art.circ(ci, x + 14, FY - 72, 7, Color("#ffd93d"))
	Art.circ(ci, x + 36, FY - 72, 7, Color("#6bcb77"))


func _draw_over(ci: CanvasItem) -> void:
	if not G.modal and intro_step == Intro.WALK:
		Art.ell(ci, 310, FY + 42, 38, 12, Color("#ffd93d"))
		Art.ell(ci, 310, FY + 42, 32, 7, Color("#fff3c4"))
	elif not G.modal and intro_step == Intro.SHOP:
		var x: float = SPOTS[1].x
		Art.polyf(ci, [x - 15, FY - 275, x + 15, FY - 275, x, FY - 257], Color("#ffbc39"))
	if near != null and not G.modal:
		var y = FY - 300.0 + sin(t * 5.0) * 6.0
		Art.polyf(ci, [near.x - 16, y, near.x + 16, y, near.x, y + 20], Color("#ffd93d"))
	var low = G.low_need()
	if low != "":
		Art.circ(ci, px + 44, FY - 150, 24, Color.WHITE)
		Art.circ(ci, px + 26, FY - 122, 7, Color.WHITE)
		Art.txt(ci, G.NEED_ICON[low], px + 44, FY - 150, 24, Color.WHITE)

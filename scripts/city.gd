extends Node2D
## The side-scrolling city street: buildings, day/night sky, NPCs, cars, the player and their pet.

const Art = preload("res://scripts/art.gd")
const Canvas = preload("res://scripts/canvas.gd")
const Actor = preload("res://scripts/actor.gd")

const NPC_NAMES := ["Mimi", "Otto", "Pip", "Juno", "Bea", "Leo", "Nori", "Zed"]
const DAY_LINES := [
	"Hi there! Lovely day!", "Have you been to the park?", "The burgers here are yummy!",
	"The school bell rings soon!", "Did you feed your pet today?", "I love your outfit!",
	"Remember to brush your teeth!", "The Home Store has new stuff!", "Uptown has a fire station!",
]
const NIGHT_LINES := ["Look at all the stars!", "Time for bed soon!", "Good night!", "The moon is so bright!"]

var main
var sky: Node2D
var far: Node2D
var world: Node2D
var bld: Node2D
var acts: Node2D
var lights: Node2D
var over: Node2D
var player: Node2D
var pet: Node2D
var ghosts_c: Node2D
var disco: Node2D
var ghosts := []
var dance_x := 0.0
var npcs := []
var cars := []
var stars := []
var skyline := []
var clouds := []

var px := 330.0
var target = null
var enter = null
var walk := 0.0
var face := 1.0
var pet_x := 250.0
var pet_walk := 0.0
var cam := 0.0
var near = null
var title_mode := true
var pals := {}         # friends playing together: peer id -> {a: Actor, x, walk}
var _bug_key := ""
var bug_pop := 0.0    # little celebration after finding the caterpillar
var vw := 960.0
var t := 0.0

func _canvas(parent: Node, f: Callable) -> Node2D:
	var c = Canvas.new()
	c.fn = f
	parent.add_child(c)
	return c

func _ready() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 70:
		stars.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.8, 2.2)))
	var x = -100.0
	while x < G.world_w * 0.25 + 2200.0:
		var w = rng.randf_range(60, 130)
		skyline.append([x, w, rng.randf_range(60, 210)])
		x += w + rng.randf_range(0, 30)
	for i in 5:
		clouds.append([rng.randf_range(0, 1400), rng.randf_range(30, 170), rng.randf_range(0.7, 1.3)])

	sky = _canvas(self, _draw_sky)
	far = _canvas(self, _draw_far)
	world = Node2D.new()
	add_child(world)
	for i in 6:
		ghosts.append({"x": rng.randf_range(0, G.world_w), "y": rng.randf_range(G.GY - 340, G.GY - 190), "ph": rng.randf_range(0, 6),
			"v": rng.randf_range(8, 20) * (1.0 if i % 2 == 0 else -1.0), "s": rng.randf_range(0.8, 1.2)})
	ghosts_c = _canvas(world, _draw_ghosts)
	bld = _canvas(world, _draw_bld)
	disco = _canvas(world, _draw_disco)
	dance_x = G.place("dance").x
	# window and lamp glow sits on the buildings, behind the people walking past
	lights = _canvas(world, _draw_lights)
	acts = Node2D.new()
	world.add_child(acts)
	for i in NPC_NAMES.size():
		var a = Actor.new()
		# neighbors look the same in the street as they do at home
		var key = NPC_NAMES[i].to_lower()
		a.data = G.NEIGHBORS[key].char if G.NEIGHBORS.has(key) else G.random_char()
		a.size = 0.92
		acts.add_child(a)
		# spread everyone out along the street instead of bunching up
		var nx = 200.0 + (i + rng.randf()) * (G.gate_x - 400.0) / NPC_NAMES.size()
		npcs.append({"a": a, "i": i, "name": NPC_NAMES[i], "x": nx, "target": nx, "wait": rng.randf_range(0, 3),
			"speed": rng.randf_range(60, 110), "walk": 0.0, "lane": rng.randf_range(14, 26), "say": "", "say_t": 0.0})
	pet = Actor.new()
	pet.kind = "pet"
	pet.size = 0.95
	acts.add_child(pet)
	player = Actor.new()
	acts.add_child(player)
	var car_cols = ["#ff6b6b", "#4d96ff", "#ffd93d"]
	for i in 3:
		var c = Actor.new()
		c.kind = "car"
		c.data = {"color": car_cols[i]}
		c.face = 1.0 if i % 2 == 0 else -1.0
		acts.add_child(c)
		cars.append({"a": c, "x": rng.randf_range(0, G.world_w), "dir": c.face, "speed": rng.randf_range(150, 230)})
	over = _canvas(world, _draw_over)
	refresh_all()

## Call after the character, pet, home type or city level changes.
func refresh_all() -> void:
	player.data = G.me()
	player.refresh()
	pet.data = G.my_pet()
	pet.visible = not pet.data.is_empty()
	pet.refresh()
	bld.queue_redraw()
	lights.queue_redraw()

func _process(dt: float) -> void:
	t += dt
	var vs = get_viewport_rect().size
	vw = vs.x
	position.y = vs.y - 540.0
	var controlling = not title_mode and not G.modal

	if title_mode:
		cam = (sin(t * 0.12) * 0.5 + 0.5) * max(0.0, G.gate_x - vw - 60.0)
	else:
		var dir = 0
		if controlling:
			dir = G.move
			if dir == 0:
				dir = int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
		if dir != 0:
			target = null
			enter = null
		elif target != null and controlling:
			var dx = target - px
			if abs(dx) < 6.0:
				target = null
				if enter != null:
					var b = enter
					enter = null
					main.open_place(b)
			else:
				dir = int(sign(dx))
		if dir != 0:
			px = clamp(px + dir * 270.0 * (0.6 if G.is_worn_out() else 1.0) * dt, 60.0, G.max_x())
			face = dir
			walk += dt * 10.0
			# walking off the left end of the street opens the town map
			if dir < 0 and px <= 60.5 and controlling:
				px = 66.0
				target = null
				enter = null
				G.move = 0
				main.ui.map_screen()
		else:
			walk = 0.0
		cam = clamp(px - vw * 0.5, 0.0, max(0.0, G.world_w - vw))

	player.visible = not title_mode
	player.position = Vector2(px, G.GY + 32)
	player.pose(walk, face)

	# the pet trots along behind
	if pet.visible:
		pet.visible = not title_mode
		var goal = px - face * 75.0
		if abs(goal - pet_x) > 500.0:
			pet_x = goal
		if abs(goal - pet_x) > 8.0:
			var pd = sign(goal - pet_x)
			pet_x = move_toward(pet_x, goal, 300.0 * dt)
			pet_walk += dt * 12.0
			pet.pose(pet_walk, pd)
		else:
			pet.pose(0.0, face)
		pet.position = Vector2(pet_x, G.GY + 40)
	elif not title_mode and not G.my_pet().is_empty():
		pet.visible = true

	var party = G.is_night()
	for n in npcs:
		if n.say_t > 0.0:
			n.say_t -= dt
			n.a.pose(0.0, n.a.face)
		elif n.wait > 0.0:
			n.wait -= dt
			if party and abs(n.x - dance_x) < 175.0:
				# night life: anyone at the dance floor dances
				n.a.pose(t * 9.0 + n.i, 1.0 if sin(t * 2.0 + n.i) > 0.0 else -1.0)
			else:
				n.a.pose(0.0, n.a.face)
		else:
			var dx = n.target - n.x
			if abs(dx) < 5.0:
				var at_party = party and abs(n.x - dance_x) < 175.0
				n.wait = randf_range(5.0, 10.0) if at_party else randf_range(1.0, 5.0)
				if party and randf() < 0.7:
					n.target = dance_x + randf_range(-150.0, 150.0)
				else:
					n.target = randf_range(100.0, G.max_x() - 40.0)
			else:
				n.x += sign(dx) * n.speed * dt
				n.walk += dt * 8.0
				n.a.pose(n.walk, sign(dx))
		n.a.position = Vector2(n.x, G.GY + n.lane)

	# friends who joined with a code
	for id in pals.keys():
		if not Net.friends.has(id):
			pals[id].a.queue_free()
			pals.erase(id)
	for id in Net.friends:
		var f = Net.friends[id]
		if not pals.has(id):
			var a = Actor.new()
			a.size = 0.97
			acts.add_child(a)
			acts.move_child(a, player.get_index())
			pals[id] = {"a": a, "x": f.x, "walk": 0.0}
		var p = pals[id]
		if p.a.data != f.char:
			p.a.data = f.char
			p.a.refresh()
		p.a.visible = f.scene == "city" and not title_mode
		if abs(f.x - p.x) > 700.0:
			p.x = f.x
		if abs(f.x - p.x) > 3.0:
			p.x = move_toward(p.x, f.x, 330.0 * dt)
			p.walk += dt * 10.0
			p.a.pose(p.walk, f.face)
		else:
			p.a.pose(0.0, f.face)
		p.a.position = Vector2(p.x, G.GY + 28)
	bug_pop = max(0.0, bug_pop - dt)
	# the caterpillar is part of the street picture, so redraw the street when it moves or is found
	var bk = "%s|%s|%s" % [G.save.get("bug", {}).get("day", 0), G.save.get("bug", {}).get("found", true), G.save.get("bug", {}).get("x", 0)]
	if bk != _bug_key:
		_bug_key = bk
		bld.queue_redraw()

	for c in cars:
		c.x += c.dir * c.speed * dt
		if c.x > G.world_w + 300.0:
			c.x = -300.0
		elif c.x < -300.0:
			c.x = G.world_w + 300.0
		c.a.position = Vector2(c.x, G.GY + (102 if c.dir > 0 else 108))

	# which door are we standing at?
	var nb = null
	if not title_mode:
		for b in G.places:
			if abs(px - b.x) < 70.0 and not G.place_locked(b):
				nb = b
		if nb == null:
			for g in G.gates:
				if G.save.cityLevel < g.lvl and px > g.x - 200.0:
					nb = g
					break
	if nb != near:
		near = nb
		if near == null:
			main.ui.set_actions("", [])
		elif not near.has("id"):
			# standing at a locked district gate
			var lvl: int = near.lvl
			main.ui.set_actions("gate:%d" % lvl, [["🔓 Open %s" % G.DISTRICTS[lvl].name, func(): main.ui.unlock_city(lvl)]])
		else:
			var b = near
			var label = "%s Go in" % b.icon
			if b.id == "track":
				label = "🏁 Race"
			elif b.id == "park" or b.id == "beach":
				label = "%s Play here" % b.icon
			elif b.has("house"):
				label = "%s Visit" % b.icon
			main.ui.set_actions("city:" + b.id, [[label, func(): main.open_place(b)]])

	var night = 1.0 - G.daylight()
	bld.modulate = Color.WHITE.lerp(Color("#5059a0"), night * 0.85)
	acts.modulate = Color.WHITE.lerp(Color("#9aa3dc"), night * 0.7)
	far.modulate = Color("#a6d6f7").lerp(Color("#1c2560"), night)
	lights.visible = night > 0.02
	lights.modulate = Color(1, 1, 1, clamp(night * 1.5, 0.0, 1.0))
	# night life: friendly ghosts drift behind the rooftops and the dance floor lights up
	var gn = clamp((night - 0.6) / 0.4, 0.0, 1.0)
	ghosts_c.visible = gn > 0.0
	if ghosts_c.visible:
		for g in ghosts:
			g.x += g.v * dt
			if g.x > G.world_w + 100.0:
				g.x = -100.0
			elif g.x < -100.0:
				g.x = G.world_w + 100.0
		ghosts_c.modulate = Color(1, 1, 1, gn)
		ghosts_c.queue_redraw()
	disco.visible = night > 0.3
	if disco.visible:
		disco.modulate = Color(1, 1, 1, clamp(night * 1.4, 0.0, 1.0))
		disco.queue_redraw()
	world.position.x = -cam
	far.position.x = -cam * 0.25
	sky.queue_redraw()
	over.queue_redraw()

# ----------------------------------------------------------------- input

func _unhandled_input(e: InputEvent) -> void:
	if title_mode or G.modal or not visible:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var m = world.make_input_local(e).position
		tap(m.x, m.y)
	elif e is InputEventKey and e.pressed and not e.echo:
		if (e.keycode == KEY_ENTER or e.keycode == KEY_SPACE or e.keycode == KEY_UP) and near != null:
			if near.has("id"):
				main.open_place(near)
			else:
				main.ui.unlock_city(near.lvl)

func tap(wx: float, y: float) -> void:
	var gy = G.GY
	if G.bug_hiding() and abs(wx - G.save.bug.x) < 34.0 and abs(y - (G.save.bug.y - 5.0)) < 34.0:
		bug_pop = 1.6
		G.find_bug()
		return
	for id in pals:
		if pals[id].a.visible and abs(wx - pals[id].x) < 38.0 and y > gy - 140.0 and y < gy + 45.0:
			Net.send_emote("👋")
			return
	for n in npcs:
		if abs(wx - n.x) < 38.0 and y > gy - 140.0 and y < gy + 45.0:
			talk(n)
			return
	for g in G.gates:
		if G.save.cityLevel < g.lvl and abs(wx - g.x) < 110.0 and y > gy - 190.0 and y < gy + 40.0:
			main.ui.unlock_city(g.lvl)
			return
	if wx < 190.0 and y > gy - 214.0 and y < gy - 162.0:
		main.ui.map_screen()
		return
	if abs(wx - G.sign_x) < 130.0 and y > gy - 150.0 and y < gy + 10.0:
		G.say("✈️ New cities to visit are coming soon!")
		return
	for b in G.places:
		var d = G.place_dims(b)
		if abs(wx - b.x) < d.w * 0.5 and y < gy + 10.0 and y > gy - d.h - 40.0:
			if G.place_locked(b):
				G.say("🔒 Open %s first! Tap the gate." % G.DISTRICTS[b.lvl].name)
				return
			target = b.x
			enter = b
			return
	target = clamp(wx, 60.0, G.max_x())
	enter = null

func talk(n: Dictionary) -> void:
	var night = G.daylight() < 0.3
	n.say = (NIGHT_LINES if night else DAY_LINES).pick_random()
	n.say_t = 3.2
	Snd.sfx("pop")
	G.event("talk")
	if G.save.gifts.get(n.i, 0) != G.save.day:
		G.save.gifts[n.i] = G.save.day
		n.say = "Hi, I'm %s! Here, have a coin!" % n.name
		G.add_coins(5)
		G.say("+5 🪙 from %s" % n.name)
		Snd.sfx("coin")

# --------------------------------------------------------------- drawing

func _draw_sky(ci: CanvasItem) -> void:
	var d = G.daylight()
	var dusk = 4.0 * d * (1.0 - d)
	var top = Color("#0b1445").lerp(Color("#58b8ff"), d).lerp(Color("#ff9a5c"), dusk * 0.45)
	var bot = Color("#2c3a7a").lerp(Color("#d6f3ff"), d).lerp(Color("#ffc27a"), dusk * 0.8)
	var gy = G.GY + 20
	ci.draw_rect(Rect2(0, -2000, vw, 2000), top)
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vw, 0), Vector2(vw, gy), Vector2(0, gy)]), PackedColorArray([top, top, bot, bot]))
	if d < 0.6:
		var a = 1.0 - d / 0.6
		for s in stars:
			Art.circ(ci, s.x * vw, s.y * 300.0 - 20.0, s.z, Color(1, 1, 1, a * (0.6 + 0.4 * sin(t * 2.0 + s.x * 40.0))))
	var h = G.save.clock / 60.0
	if h > 5.5 and h < 19.5:
		var p = (h - 5.5) / 14.0
		var sx = p * vw
		var sy = G.GY - 60.0 - sin(p * PI) * 310.0
		Art.circ(ci, sx, sy, 52, Color(1, 0.95, 0.5, 0.25))
		Art.circ(ci, sx, sy, 34, Color("#ffe066"))
	else:
		var hh = h if h >= 19.5 else h + 24.0
		var p = (hh - 19.5) / 10.0
		var sx = p * vw
		var sy = G.GY - 60.0 - sin(p * PI) * 310.0
		Art.circ(ci, sx, sy, 40, Color(1, 1, 0.9, 0.15))
		Art.circ(ci, sx, sy, 26, Color("#f4f1d0"))
		Art.circ(ci, sx - 8, sy - 6, 5, Color("#dedab0"))
		Art.circ(ci, sx + 9, sy + 7, 7, Color("#dedab0"))
	var ca = 0.25 + 0.65 * d
	for c in clouds:
		var x = fposmod(c[0] + t * 6.0 * c[2] - cam * 0.1, vw + 300.0) - 150.0
		Art.ell(ci, x, c[1], 60 * c[2], 20 * c[2], Color(1, 1, 1, ca))
		Art.ell(ci, x - 34 * c[2], c[1] + 8, 36 * c[2], 15 * c[2], Color(1, 1, 1, ca))
		Art.ell(ci, x + 36 * c[2], c[1] + 6, 40 * c[2], 16 * c[2], Color(1, 1, 1, ca))

func _draw_far(ci: CanvasItem) -> void:
	for s in skyline:
		ci.draw_rect(Rect2(s[0], G.GY - s[2], s[1], s[2] + 40), Color.WHITE)
		ci.draw_rect(Rect2(s[0] + s[1] * 0.3, G.GY - s[2] - 14, s[1] * 0.4, 14), Color.WHITE)

func _draw_bld(ci: CanvasItem) -> void:
	var gy = G.GY
	for b in G.places:
		Art.draw_place(ci, b, G.place_locked(b))
	# today's caterpillar: small, still, and drawn before the pavement, lamps and trees,
	# so those can cover part of it. People always walk in front of it.
	if not title_mode and G.bug_hiding():
		Art.caterpillar(ci, G.save.bug.x, G.save.bug.y, 0.0, 0.3)
	# the way to the town map, at the left end of the street
	Art.rr(ci, 20, gy - 180, 8, 184, 3, Color("#8d6748"))
	Art.sign_board(ci, 24 + Art.txt_w("⬅ 🗺️ Town Map", 17) * 0.5, gy - 188, "⬅ 🗺️ Town Map")
	# pavement and road
	ci.draw_rect(Rect2(-3000, gy, G.world_w + 6000, 64), Color("#e6dfd2"))
	ci.draw_rect(Rect2(-3000, gy + 64, G.world_w + 6000, 8), Color("#bdb5a6"))
	ci.draw_rect(Rect2(-3000, gy + 72, G.world_w + 6000, 2500), Color("#6f7480"))
	for i in range(-10, int(G.world_w / 140.0) + 20):
		Art.rr(ci, i * 140.0, gy + 122, 70, 8, 4, Color(1, 1, 1, 0.55))
	# street lamps and little trees between buildings
	for i in G.lamps.size():
		var x = G.lamps[i]
		if i % 2 == 1:
			Art.tree(ci, x, gy + 4, 0.6)
		else:
			Art.rr(ci, x - 4, gy - 150, 8, 154, 3, Color("#55607a"))
			Art.rr(ci, x - 18, gy - 162, 36, 14, 7, Color("#55607a"))
			Art.circ(ci, x, gy - 148, 7, Color("#fff3a6"))
	# the gate to Uptown
	for g in G.gates:
		var gx: float = g.x
		var d = G.DISTRICTS[g.lvl]
		if G.save.cityLevel < g.lvl:
			Art.rr(ci, gx - 82, gy - 74, 14, 80, 4, Color("#55607a"))
			Art.rr(ci, gx + 68, gy - 74, 14, 80, 4, Color("#55607a"))
			for k in 6:
				ci.draw_rect(Rect2(gx - 72 + k * 24, gy - 62, 24.5, 20), Color("#ff5a5a") if k % 2 == 0 else Color.WHITE)
			Art.rr(ci, gx - 4, gy - 150, 8, 90, 3, Color("#55607a"))
			Art.sign_board(ci, gx, gy - 166, "🔒 %s  %d 🪙" % [d.name, d.cost])
		else:
			Art.rr(ci, gx - 4, gy - 110, 8, 114, 3, Color("#8d6748"))
			Art.sign_board(ci, gx, gy - 118, "%s %s ➡" % [d.icon, d.name])
	Art.rr(ci, G.sign_x - 4, gy - 110, 8, 114, 3, Color("#8d6748"))
	Art.sign_board(ci, G.sign_x, gy - 118, "✈️ New cities coming soon!")

func _draw_lights(ci: CanvasItem) -> void:
	for b in G.places:
		if not G.place_locked(b):
			Art.draw_place_lights(ci, b)
	for i in G.lamps.size():
		if i % 2 == 0:
			var x = G.lamps[i]
			Art.circ(ci, x, G.GY - 148, 70, Color(1, 0.9, 0.5, 0.1))
			Art.circ(ci, x, G.GY - 148, 28, Color(1, 0.9, 0.5, 0.25))
			Art.circ(ci, x, G.GY - 148, 8, Color("#fff3a6"))

func _draw_ghosts(ci: CanvasItem) -> void:
	for g in ghosts:
		Art.draw_ghost(ci, g.x, g.y + sin(t * 1.5 + g.ph) * 14.0, g.s, 1.0, sign(g.v))

func _draw_disco(ci: CanvasItem) -> void:
	var gy = G.GY
	for k in 4:
		var a = sin(t * 1.2 + k * 1.7) * 150.0
		var c = Color.from_hsv(fposmod(k * 0.25 + t * 0.1, 1.0), 0.6, 1.0)
		Art.polyf(ci, [dance_x, gy - 166, dance_x + a - 44, gy + 8, dance_x + a + 44, gy + 8], Color(c, 0.16))
	Art.ell(ci, dance_x, gy - 6, 200, 28, Color(1, 0.6, 0.9, 0.14))
	for k in 8:
		Art.rr(ci, dance_x - 160 + k * 40, gy - 18, 36, 20, 4, Color.from_hsv(fposmod(t * 0.25 + k * 0.125, 1.0), 0.75, 1.0))
	Art.circ(ci, dance_x, gy - 166, 32, Color(1, 1, 1, 0.22))
	Art.star(ci, dance_x + 10, gy - 174, 7 + sin(t * 6.0) * 3.0, Color.WHITE, 4)

func _draw_over(ci: CanvasItem) -> void:
	if title_mode:
		return
	# today's hidden caterpillar
	if G.save.has("bug") and G.save.bug.day == G.save.day:
		var bx: float = G.save.bug.x
		var by: float = G.save.bug.y
		if G.save.bug.found and bug_pop > 0.0:
			var k = 1.0 - bug_pop / 1.6
			Art.caterpillar(ci, bx, by - k * 50.0, t * 3.0, 0.8 + k * 0.8)
			for i in 6:
				var a = i * TAU / 6.0 + t
				Art.star(ci, bx + cos(a) * (30.0 + k * 50.0), by - 20.0 + sin(a) * (30.0 + k * 50.0), 9.0 * (1.0 - k) + 2.0, Color("#ffd93d"))
	# name tags and emotes for friends
	for id in pals:
		if pals[id].a.visible and Net.friends.has(id):
			var f = Net.friends[id]
			var tw = Art.txt_w(f.name, 15) + 20
			Art.rr(ci, pals[id].x - tw * 0.5, G.GY - 150, tw, 24, 10, Color(0.3, 0.59, 1.0, 0.9))
			Art.txt(ci, f.name, pals[id].x, G.GY - 138, 15, Color.WHITE)
			if f.emote_t > 0.0:
				Art.circ(ci, pals[id].x, G.GY - 186, 26, Color.WHITE)
				Art.txt(ci, f.emote, pals[id].x, G.GY - 186, 30, Color.WHITE)
	if Net.my_emote_t > 0.0:
		Art.circ(ci, px, G.GY - 176, 26, Color.WHITE)
		Art.txt(ci, Net.my_emote, px, G.GY - 176, 30, Color.WHITE)
	var low = G.low_need()
	if low != "":
		Art.circ(ci, px + 44, G.GY - 150, 24, Color.WHITE)
		Art.circ(ci, px + 26, G.GY - 122, 7, Color.WHITE)
		Art.txt(ci, G.NEED_ICON[low], px + 44, G.GY - 150, 24, Color.WHITE)
	if near != null and near.has("id") and not G.modal:
		var y = G.GY - 178.0 + sin(t * 5.0) * 6.0
		Art.polyf(ci, [near.x - 16, y, near.x + 16, y, near.x, y + 20], Color("#ffd93d"))
	for n in npcs:
		if n.say_t > 0.0:
			bubble(ci, n.x, G.GY - 150.0 + n.lane, n.say)

static func bubble(ci: CanvasItem, x: float, y: float, s: String) -> void:
	var tw = Art.txt_w(s, 16) + 26
	Art.rr(ci, x - tw * 0.5, y - 40, tw, 36, 14, Color.WHITE)
	Art.polyf(ci, [x - 8, y - 6, x + 8, y - 6, x, y + 6], Color.WHITE)
	Art.txt(ci, s, x, y - 22, 16, Color("#444455"))

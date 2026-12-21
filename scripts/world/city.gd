extends Node2D
## The side-scrolling city street: buildings, day/night sky, NPCs, cars, the player and their pet.

const Art = preload("res://scripts/draw/art.gd")
const Canvas = preload("res://scripts/draw/canvas.gd")
const Actor = preload("res://scripts/draw/actor.gd")
const StreetNeighbor = preload("res://scripts/draw/street_neighbor.gd")
const TinyDoors = preload("res://scripts/draw/tiny_doors.gd")
const TownEasterEggs = preload("res://scripts/world/town_easter_eggs.gd")
const PortableProp = preload("res://scripts/world/portable_prop.gd")
const Discovery = preload("res://scripts/world/discovery.gd")
const DiscoveryPlay = preload("res://scripts/ui/discovery_play.gd")
const AdventureData = preload("res://scripts/world/adventure_data.gd")

const NPC_NAMES := ["Mimi", "Otto", "Pip", "Juno", "Bea", "Leo", "Nori", "Zed"]
const DAY_LINES := [
	"Hi there! Lovely day!", "Have you been to the park?", "The burgers here are yummy!",
	"The school bell rings soon!", "Did you feed your pet today?", "I love your outfit!",
	"Remember to brush your teeth!", "The Home Store has new stuff!", "Uptown has a fire station!",
]
const NIGHT_LINES := ["Look at all the stars!", "Time for bed soon!", "Good night!", "The moon is so bright!"]

var main
var sky: Node2D
var _star_layer: Node2D
var _sun_and_moon: Node2D
var far: Node2D
var world: Node2D
var bld: Node2D
var _facades: Dictionary[String, Array] = {}
var _facade_cam := -INF
var _facade_width := 0.0
var bug: Node2D
var acts: Node2D
var lights: Node2D
var _discoveries: Node2D
var _door_pointer: Node2D
var _shown_stickers := {}
var _shown_discovery_district := -1
var over: Node2D
var _over_player_pos := Vector2.INF
var _over_animated := false
var _look_ahead := 0.0
var _over_modal := false
var _over_follows_player := false
var player: Node2D
var pet: Node2D
var ghosts_c: Node2D
var disco: Node2D
var easter_eggs: Node2D
var ghosts := []
var dance_x := 0.0
var npcs := []
var cars := []
var stars := []
var skyline := []
var clouds := []
var _sky_width := 0.0
var _sky_minute := -1
var _sky_override := -1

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
var _home_type := ""
var _district := 0
var bug_pop := 0.0    # little celebration after finding the caterpillar
var vw := 960.0
var t := 0.0
var cer = null         # the ribbon-cutting party while a new part of town is being opened
var hop := 0.0         # how high the player is jumping for joy
var _tiny_doors: Dictionary[String, Node2D] = {}
var _active_door := ""
var _door_age := 0.0
var _door_reduced := false
var _door_completed := false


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
	sky = _canvas(self, _draw_sky)
	_star_layer = _canvas(self, _draw_stars)
	_sun_and_moon = _canvas(self, _draw_sun_and_moon)
	for i in 5:
		var start := rng.randf_range(0, 1400)
		var height := rng.randf_range(30, 170)
		var size := rng.randf_range(0.7, 1.3)
		var cloud := _canvas(self, _draw_cloud)
		cloud.position.y = height
		cloud.scale = Vector2.ONE * size
		clouds.append({"node": cloud, "start": start, "speed": 6.0 * size})
	far = Node2D.new()
	add_child(far)
	for first in range(0, skyline.size(), 6):
		_canvas(far, _draw_far.bind(first))
	world = Node2D.new()
	add_child(world)
	for i in 6:
		ghosts.append({"x": rng.randf_range(0, G.world_w), "y": rng.randf_range(G.GY - 340, G.GY - 190), "ph": rng.randf_range(0, 6),
			"v": rng.randf_range(8, 20) * (1.0 if i % 2 == 0 else -1.0), "s": rng.randf_range(0.8, 1.2)})
	ghosts_c = _canvas(world, _draw_ghosts)
	_make_bld()
	disco = _canvas(world, _draw_disco)
	dance_x = G.place("dance").x
	# window and lamp glow sits on the buildings, behind the people walking past
	lights = Node2D.new()
	world.add_child(lights)
	for place in G.places:
		if place.roof != "none":
			var windows := _canvas(lights, _draw_building_lights.bind(place))
			windows.hide()
			_facades[place.id].append(windows)
	for i in range(0, G.lamps.size(), 2):
		_canvas(lights, _draw_lamp_light.bind(G.lamps[i]))
	_discoveries = _canvas(world, _draw_discoveries)
	for id in G.TINY_DOORS:
		var spec: Dictionary = G.TINY_DOORS[id]
		var place := G.place(spec.place)
		var node := _canvas(world, _draw_tiny_door.bind(id))
		node.position = Vector2(place.x + spec.offset, G.GY)
		node.set_meta("level", place.lvl)
		node.hide()
		_tiny_doors[id] = node
	easter_eggs = TownEasterEggs.new()
	world.add_child(easter_eggs)
	acts = Node2D.new()
	world.add_child(acts)
	for i in NPC_NAMES.size():
		var a = StreetNeighbor.new()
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
	player.playable = true
	acts.add_child(player)
	var car_cols = ["#ff6b6b", "#4d96ff", "#ffd93d"]
	for i in 3:
		var c = Actor.new()
		c.kind = "car"
		c.data = {"color": car_cols[i], "custom":false}
		c.face = 1.0 if i % 2 == 0 else -1.0
		acts.add_child(c)
		cars.append({"a": c, "x": rng.randf_range(0, G.world_w), "dir": c.face, "speed": rng.randf_range(150, 230)})
	over = _canvas(world, _draw_over)
	_door_pointer = _canvas(world, _draw_door_pointer)
	G.changed.connect(_refresh_overlay)
	get_viewport().size_changed.connect(over.queue_redraw)
	refresh_all()


## Call after the character, pet, home type or city level changes.
func refresh_all() -> void:
	player.data = G.me()
	player.refresh()
	pet.data = G.my_pet()
	pet.visible = not pet.data.is_empty()
	pet.refresh()
	_refresh_overlay()
	if _home_type != G.save.home.type or _district != G.save.cityLevel:
		_home_type = G.save.home.type
		_district = G.save.cityLevel
		_redraw_bld()
		for c in lights.get_children():
			c.queue_redraw()


func _refresh_overlay() -> void:
	over.queue_redraw()
	_over_follows_player = G.low_need() != ""
	for id in G.portable_props():
		var prop := G.portable_item(id)
		if not prop.is_empty() and (prop.carrier == G.save.active or (prop.carrier < 0 and prop.scene == "city")):
			_over_follows_player = true
			break
	var stickers: Dictionary = G.save.discovery.stickers
	if stickers != _shown_stickers or G.save.cityLevel != _shown_discovery_district:
		_shown_stickers = stickers.duplicate()
		_shown_discovery_district = G.save.cityLevel
		_discoveries.queue_redraw()


func _process(dt: float) -> void:
	t += dt
	var vs = get_viewport_rect().size
	vw = G.frame_world(self, vs)
	var controlling = not title_mode and not G.modal

	if title_mode:
		var pan = 0.0 if G.reduced_motion() else sin(t * 0.12)
		cam = (pan * 0.5 + 0.5) * max(0.0, G.gate_x - vw - 60.0)
	elif cer != null:
		_ceremony(dt)
	else:
		var dir = 0
		if controlling:
			dir = G.move
			if dir == 0:
				dir = int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
		if dir != 0:
			target = null
			enter = null
			easter_eggs.leave_bench()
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
			var previous_x := px
			var step = 270.0 * (0.6 if G.is_worn_out() else 1.0) * dt
			var destination = target if target != null else px + dir * step
			px = clampf(move_toward(px, destination, step), 60.0, G.max_x())
			face = dir
			walk = walk + absf(px - previous_x) / 27.0 if px != previous_x else 0.0
			# walking off the left end of the street opens the town map
			if dir < 0 and px <= 60.5 and controlling:
				px = 66.0
				target = null
				enter = null
				G.move = 0
				main.ui.map_screen()
		else:
			walk = 0.0
		var ahead: float = dir * 36.0 if not G.reduced_motion() else 0.0
		_look_ahead = 0.0 if G.reduced_motion() or absf(px - cam - vw * 0.5) > vw else lerpf(_look_ahead, ahead, 1.0 - exp(-7.0 * dt))
		cam = clamp(px - vw * 0.5 + _look_ahead, 0.0, max(0.0, G.world_w - vw))
		if dir != 0 and not G.save.adventures.driving and player.jump_height == 0:
			Snd.footstep(px >= G.place("beach").x and px < G.place("house4").x)

	var can_use_eggs: bool = controlling and cer == null
	if not can_use_eggs and easter_eggs.going_to_bench:
		target = null
	easter_eggs.visible = not title_mode
	_discoveries.visible = not title_mode
	easter_eggs.tick(dt, px, can_use_eggs)
	player.visible = not title_mode and not G.save.adventures.driving
	player.seated = easter_eggs.sitting
	if player.jump_height > 0.0:
		var park: float = G.place("park").x
		player.landing_surface = ""
		if absf(px - G.place("beach").x) < 205.0 or absf(px - park - 85.0) < 55.0:
			player.landing_surface = "water"
		elif absf(px - park) < 225.0 or absf(px - G.place("fern_trail").x) < 240.0:
			player.landing_surface = "leaves"
	player.place_player(Vector2(px, G.GY - 16 if player.seated else G.GY + 32 - hop), dt)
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
	var talking := false
	for n in npcs:
		n.a.visible = _in_view(n.x, 150.0)
		if n.get("busy", false):
			continue   # at the ribbon cutting
		if n.say_t > 0.0:
			n.say_t -= dt
			talking = talking or n.a.visible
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
				n.x = move_toward(n.x, n.target, n.speed * dt)
				n.walk += dt * 8.0
				n.a.pose(n.walk, sign(dx))
		# Keep a neighbor's conversation spot beside the player. Use the same point for input.
		var offset := 0.0
		if not title_mode and cer == null and absf(px - n.x) < 104 and (n.say_t > 0 or n.wait > 0):
			if not n.has("side"):
				n.side = 1 if n.x >= px else -1
			offset = clampf(px + 104 * n.side, 55.0, G.max_x()) - n.x
		else:
			n.erase("side")
		n.shift = offset if G.reduced_motion() else move_toward(n.get("shift", 0.0), offset, 480.0 * dt)
		n.a.position = Vector2(n.x + n.shift, G.GY + n.lane)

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
		if abs(f.x - p.x) > 700.0:
			p.x = f.x
		if abs(f.x - p.x) > 3.0:
			p.x = move_toward(p.x, f.x, 330.0 * dt)
			p.walk += dt * 10.0
			p.a.pose(p.walk, f.face)
		else:
			p.a.pose(0.0, f.face)
		p.a.visible = f.scene == "city" and not title_mode and _in_view(p.x, 150.0)
		p.a.position = Vector2(p.x, G.GY + 28)
	bug_pop = max(0.0, bug_pop - dt)
	bug.visible = not title_mode and G.bug_hiding()
	if bug.visible:
		bug.position = Vector2(G.save.bug.x, G.save.bug.y)
	_update_tiny_doors(dt)

	var featured = cars[0].a if not cars.is_empty() else null
	if featured != null:
		var a: Dictionary = G.save.adventures
		var custom: bool = not title_mode and not a.driving and (a.fitted==31 or a.soap==2)
		if featured.data.custom != custom or featured.data.get("paint",-1)!=a.paint or featured.data.get("decal",-1)!=a.decal:
			featured.data.custom = custom
			featured.data.paint = a.paint
			featured.data.decal = a.decal
			featured.refresh()
	for c in cars:
		c.x += c.dir * c.speed * dt
		if c.x > G.world_w + 300.0:
			c.x = -300.0
		elif c.x < -300.0:
			c.x = G.world_w + 300.0
		c.a.visible = _in_view(c.x, 150.0)
		c.a.position = Vector2(c.x, G.GY + (102 if c.dir > 0 else 108))

	# which door are we standing at?
	var nb = null
	if not title_mode and cer == null:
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
			var label = "%s Go to %s" % [b.icon, b.name]
			if b.id == "home":
				label = "%s Go Home" % b.icon
			elif b.has("property"):
				label = "%s %s %s" % [b.icon, "Visit" if G.owns_home(b.property) else "View", b.name]
			elif b.id == "park" or b.id == "beach":
				label = "%s Play at the %s" % [b.icon, b.name]
			elif b.has("house"):
				label = "%s Visit %s" % [b.icon, b.name]
			main.ui.set_actions("city:" + b.id, [[label, func(): main.open_place(b)]])

	var night = 1.0 - G.daylight()
	var sky_dark := 1.0 - _sky_light()
	bld.modulate = Color.WHITE.lerp(Color("#5059a0"), sky_dark * 0.72)
	acts.modulate = Color.WHITE.lerp(Color("#9aa3dc"), sky_dark * 0.43)
	far.modulate = Color("#a6d6f7").lerp(Color("#1c2560"), sky_dark)
	lights.visible = sky_dark > 0.02
	lights.modulate = Color(1, 1, 1, clamp(sky_dark * 1.5, 0.0, 1.0))
	# night life: friendly ghosts drift behind the rooftops and the dance floor lights up
	var gn = clamp((night - 0.6) / 0.4, 0.0, 1.0)
	ghosts_c.visible = gn > 0.0
	if ghosts_c.visible:
		if not G.reduced_motion():
			for g in ghosts:
				g.x += g.v * dt
				if g.x > G.world_w + 100.0:
					g.x = -100.0
				elif g.x < -100.0:
					g.x = G.world_w + 100.0
		ghosts_c.modulate = Color(1, 1, 1, gn)
		ghosts_c.queue_redraw()
	disco.visible = night > 0.3 and _in_view(dance_x, 240.0)
	if disco.visible:
		disco.modulate = Color(1, 1, 1, clamp(night * 1.4, 0.0, 1.0))
		disco.queue_redraw()
	_update_facades()
	world.position.x = -cam
	far.position.x = -cam * 0.25
	_update_sky(1.0 - sky_dark)
	_door_pointer.visible = near != null and near.has("id") and not G.modal and not easter_eggs.sitting
	if _door_pointer.visible:
		var lift := 0.0 if G.reduced_motion() else sin(t * 5.0) * 6.0
		_door_pointer.position = Vector2(near.x, G.GY - 178.0 + lift)
	var animated: bool = cer != null or bug_pop > 0.0 or talking or not pals.is_empty() or Net.my_emote_t > 0.0 or G.save.discovery.weather != 0 or G.save.adventures.driving
	if animated or _over_animated or (_over_follows_player and player.position != _over_player_pos) or G.modal != _over_modal:
		over.queue_redraw()
		_over_player_pos = player.position
		_over_modal = G.modal
	_over_animated = animated


func _in_view(x: float, margin: float) -> bool:
	return x >= cam - margin and x <= cam + vw + margin


# ----------------------------------------------------------------- input

func request_jump() -> void:
	if title_mode or G.modal or not visible or cer != null or G.save.adventures.driving:
		return
	if easter_eggs.going_to_bench:
		target = null
	easter_eggs.leave_bench()
	player.jump()


func _unhandled_input(e: InputEvent) -> void:
	if title_mode or G.modal or not visible:
		return
	if cer != null:
		# during the ribbon cutting any tap (or key) is the snip
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed and not e.echo):
			cut_ribbon()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var m = world.make_input_local(e).position
		tap(m.x, m.y)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_E:
			_handle_prop()
		elif e.keycode == KEY_UP:
			request_jump()
			get_viewport().set_input_as_handled()
		elif (e.keycode == KEY_ENTER or e.keycode == KEY_SPACE) and near != null:
			if near.has("id"):
				main.open_place(near)
			else:
				main.ui.unlock_city(near.lvl)


func tap(wx: float, y: float) -> void:
	if G.save.adventures.driving and absf(wx-px)<72 and absf(y-G.GY)<40:
		G.save.adventures.driving = false
		G.save_game()
		target = null
		enter = null
		Snd.sfx("tap")
		queue_redraw()
		return
	if _tap_discovery(Vector2(wx, y)):
		return
	var props := G.portable_props()
	props.reverse()
	for id in props:
		if PortableProp.hit(Vector2(wx, y), _prop_spot(id)):
			_handle_prop(id)
			return
	var gy = G.GY
	var point := Vector2(wx, y)
	easter_eggs.set_reduced_motion(main.ui.reduced_motion())
	if easter_eggs.bench_hit(point):
		enter = null
		if easter_eggs.sitting or easter_eggs.going_to_bench:
			easter_eggs.leave_bench()
			target = null
		else:
			easter_eggs.going_to_bench = true
			target = easter_eggs.bench.x
		return
	easter_eggs.leave_bench()
	if easter_eggs.tap(point):
		target = null
		enter = null
		return
	if _tap_tiny_door(point):
		return
	if G.bug_hiding() and abs(wx - G.save.bug.x) < 34.0 and abs(y - (G.save.bug.y - 5.0)) < 34.0:
		bug_pop = 1.6
		G.find_bug()
		return
	# The doorway under the player stays tappable while a neighbor walks past.
	if near != null and near.has("id") and absf(wx - near.x) <= 32.0 and y > gy - 118.0 and y <= gy:
		target = near.x
		enter = near
		return
	for id in pals:
		if pals[id].a.visible and abs(wx - pals[id].x) < 38.0 and y > gy - 140.0 and y < gy + 45.0:
			Net.send_emote("👋")
			return
	for n in npcs:
		if abs(wx - n.a.position.x) < 38.0 and y > gy - 140.0 and y < gy + 45.0:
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
		main.ui.map_screen()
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


func _tap_tiny_door(point: Vector2) -> bool:
	for id in _tiny_doors:
		var door: Node2D = _tiny_doors[id]
		if not door.visible or not TinyDoors.HIT_BOX.has_point(point - door.position):
			continue
		if _active_door == id:
			return true
		if _active_door != "":
			_tiny_doors[_active_door].queue_redraw()
		_active_door = id
		_door_age = 0.0
		_door_reduced = main.ui.reduced_motion()
		target = null
		enter = null
		Snd.sfx("door_" + id)
		var found := G.collect_door_sticker(id)
		_door_completed = found and G.has_all_door_stickers()
		if _door_completed:
			Snd.sfx("doors_complete")
			G.say("All three tiny doors found! Bonus sticker in your scrapbook.")
		elif found:
			G.say("New scrapbook sticker: %s" % G.TINY_DOORS[id].name)
		door.queue_redraw()
		return true
	return false


func _update_tiny_doors(dt: float) -> void:
	for door in _tiny_doors.values():
		door.visible = not title_mode and G.save.cityLevel >= door.get_meta("level")
	if _active_door == "":
		return
	_door_age += dt
	if not _door_reduced or _door_age >= TinyDoors.DURATION or title_mode:
		_tiny_doors[_active_door].queue_redraw()
	if _door_age >= TinyDoors.DURATION or title_mode:
		_active_door = ""


func _draw_tiny_door(ci: CanvasItem, id: String) -> void:
	TinyDoors.draw_door(ci, id, _door_age if id == _active_door else -1.0, _door_reduced)
	if id == _active_door and _door_completed:
		TinyDoors.draw_celebration(ci, _door_age, _door_reduced)


func talk(n: Dictionary) -> void:
	var night = G.daylight() < 0.3
	n.say = (NIGHT_LINES if night else DAY_LINES).pick_random()
	n.say_t = 3.2
	Snd.sfx("pop")
	G.event("talk")
	if G.save.gifts.get(n.i, 0) != G.save.day:
		G.save.gifts[n.i] = G.save.day
		n.say = "Hi, I'm %s! These are for you." % n.name
		G.add_coins(5)
		main.ui.show_gift(n.a, 5, n.name)


# --------------------------------------------------------------- drawing

func _update_sky(light: float) -> void:
	var override: int = G.save.discovery.time if not title_mode else 0
	var minute := int(G.save.clock) if override == 0 else -1
	if vw != _sky_width:
		_sky_width = vw
		_star_layer.queue_redraw()
		sky.queue_redraw()
		_sun_and_moon.queue_redraw()
	if minute != _sky_minute or override != _sky_override:
		_sky_minute = minute
		_sky_override = override
		sky.queue_redraw()
		_sun_and_moon.queue_redraw()
	var drift := 0.0 if G.reduced_motion() else t
	_star_layer.visible = light < 0.6
	if _star_layer.visible:
		var alpha := (1.0 - light / 0.6) * (0.88 + 0.10 * sin(drift * 1.1))
		_star_layer.modulate.a = alpha
	var cloud_tint := Color("#4a5684").lerp(Color("#f8fcff"), light)
	for cloud in clouds:
		cloud.node.position.x = fposmod(cloud.start + drift * cloud.speed - cam * 0.1, vw + 300.0) - 150.0
		cloud.node.modulate = cloud_tint


func _draw_sky(ci: CanvasItem) -> void:
	var d := _sky_light()
	var dusk = 4.0 * d * (1.0 - d)
	var top = Color("#0b1445").lerp(Color("#58b8ff"), d).lerp(Color("#ff9a5c"), dusk * 0.45)
	var bot = Color("#2c3a7a").lerp(Color("#d6f3ff"), d).lerp(Color("#ffc27a"), dusk * 0.8)
	var gy = G.GY + 20
	ci.draw_rect(Rect2(0, -2000, vw, 2000), top)
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vw, 0), Vector2(vw, gy), Vector2(0, gy)]), PackedColorArray([top, top, bot, bot]))


func _draw_stars(ci: CanvasItem) -> void:
	for star in stars:
		var alpha := lerpf(0.40, 1.0, (star.z - 0.8) / 1.4)
		Art.circ(ci, star.x * vw, star.y * 300.0 - 20.0, star.z, Color(1, 0.96, 0.83, alpha))


func _draw_sun_and_moon(ci: CanvasItem) -> void:
	var override: int = G.save.discovery.time if not title_mode else 0
	var h = G.save.clock / 60.0 if override == 0 else [12.0, 12.0, 18.5, 22.0][override]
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


func _draw_cloud(ci: CanvasItem) -> void:
	Art.ell(ci, 0, 10, 67, 15, Color("#e0eefb"))
	Art.ell(ci, -38, 6, 30, 13, Color.WHITE)
	Art.ell(ci, -13, -1, 32, 22, Color.WHITE)
	Art.ell(ci, 25, 0, 32, 20, Color.WHITE)
	Art.ell(ci, 46, 7, 25, 12, Color.WHITE)


func _draw_far(ci: CanvasItem, first: int) -> void:
	var hills_from: float = G.place("fern_trail").x * 0.25 + 230.0
	for i in range(first, mini(first + 6, skyline.size())):
		var s: Array = skyline[i]
		if s[0] >= hills_from:
			Art.ell(ci, s[0] + s[1] * 0.5, G.GY - 28.0, s[1] * 1.35, s[2] * 0.60, Color("#d5f0dc"))
			continue
		ci.draw_rect(Rect2(s[0], G.GY - s[2], s[1], s[2] + 40), Color.WHITE)
		ci.draw_rect(Rect2(s[0] + s[1] * 0.3, G.GY - s[2] - 14, s[1] * 0.4, 14), Color.WHITE)


## Each building has its own canvas so Godot can skip offscreen facades.
## Pavement, street fixtures and night lighting are grouped in stretches.
const CHUNK := 1200.0


func _chunk(x: float) -> int:
	return clampi(int(floor(x / CHUNK)), 0, _chunks() - 1)


func _chunks() -> int:
	return int(ceil(G.world_w / CHUNK)) + 1


func _make_bld() -> void:
	bld = Node2D.new()
	world.add_child(bld)
	var buildings := Node2D.new()
	bld.add_child(buildings)
	var locked_shader := Shader.new()
	locked_shader.code = """shader_type canvas_item;
		void fragment() {
			COLOR.rgb = vec3(dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722)));
		}"""
	var locked_material := ShaderMaterial.new()
	locked_material.shader = locked_shader
	for place in G.places:
		var front := _canvas(buildings, _draw_bld.bind(place, locked_material))
		front.hide()
		_facades[place.id] = [front]
	var street := Node2D.new()
	bld.add_child(street)
	for k in _chunks():
		_canvas(street, _draw_street.bind(k))
	# Lamps and trees can hide part of the caterpillar. Its daily move is just a transform.
	bug = _canvas(bld, func(ci): Art.caterpillar(ci, 0.0, 0.0, 0.0, 0.3))
	bld.move_child(bug, 1)
	bug.hide()


## Hidden canvases skip mesh construction when entering town or switching to night.
## Prepare each front and its lights together before they reach the screen. Keep
## them a little longer on the way out so a turn doesn't rebuild the same front.
func _update_facades() -> void:
	if absf(cam - _facade_cam) < 100.0 and vw == _facade_width:
		return
	_facade_cam = cam
	_facade_width = vw
	for place in G.places:
		var layers: Array = _facades[place.id]
		var shown: bool = layers[0].visible
		var margin := maxf(240.0, place.w * 0.5 + 60.0) + (460.0 if shown else 240.0)
		var nearby := _in_view(place.x, margin)
		if shown != nearby:
			for layer in layers:
				layer.visible = nearby


func _redraw_bld() -> void:
	for l in bld.get_children():
		for c in l.get_children():
			c.queue_redraw()


func _draw_bld(ci: CanvasItem, place: Dictionary, locked_material: ShaderMaterial) -> void:
	var locked := G.place_locked(place)
	ci.material = locked_material if locked else null
	Art.draw_place(ci, place, locked)


func _draw_street(ci: CanvasItem, k: int) -> void:
	var gy: float = G.GY
	if k == 0:
		# the way to the town map, at the left end of the street
		Art.rr(ci, 20, gy - 180, 8, 184, 3, Color("#8d6748"))
		Art.sign_board(ci, 24 + Art.txt_w("⬅ 🗺️ Town Map", 17) * 0.5, gy - 188, "⬅ 🗺️ Town Map")
	# pavement and road: the first and last stretches run on past the ends of the street
	var x0 = -3000.0 if k == 0 else k * CHUNK
	var x1 = G.world_w + 3000.0 if k == _chunks() - 1 else (k + 1) * CHUNK
	ci.draw_rect(Rect2(x0, gy, x1 - x0, 64), Color("#e6dfd2"))
	ci.draw_rect(Rect2(x0, gy + 64, x1 - x0, 8), Color("#bdb5a6"))
	ci.draw_rect(Rect2(x0, gy + 72, x1 - x0, 2500), Color("#6f7480"))
	var dashes := PackedVector2Array()
	var dash_y := gy + 126.0
	for i in range(ceili(maxf(x0, 0.0) / 140.0), ceili(x1 / 140.0)):
		dashes.append(Vector2(i * 140.0, dash_y))
		dashes.append(Vector2(i * 140.0 + 70.0, dash_y))
	if not dashes.is_empty():
		ci.draw_multiline(dashes, Color(1, 1, 1, 0.55), 8.0)
	# street lamps and little trees between buildings
	for i in G.lamps.size():
		var x = G.lamps[i]
		if _chunk(x) != k:
			continue
		if i % 2 == 1:
			Art.tree(ci, x, gy + 4, 0.6)
		else:
			Art.rr(ci, x - 4, gy - 150, 8, 154, 3, Color("#55607a"))
			Art.rr(ci, x - 18, gy - 162, 36, 14, 7, Color("#55607a"))
			Art.circ(ci, x, gy - 148, 7, Color("#fff3a6"))
	# the gate to Uptown
	for g in G.gates:
		var gx: float = g.x
		if _chunk(gx) != k:
			continue
		var d = G.DISTRICTS[g.lvl]
		if G.save.cityLevel < g.lvl:
			Art.rr(ci, gx - 82, gy - 74, 14, 80, 4, Color("#55607a"))
			Art.rr(ci, gx + 68, gy - 74, 14, 80, 4, Color("#55607a"))
			for j in 6:
				ci.draw_rect(Rect2(gx - 72 + j * 24, gy - 62, 24.5, 20), Color("#ff5a5a") if j % 2 == 0 else Color.WHITE)
			Art.rr(ci, gx - 4, gy - 150, 8, 90, 3, Color("#55607a"))
			Art.sign_board(ci, gx, gy - 166, "🔒 %s  %d 🪙" % [d.name, d.cost])
		else:
			Art.rr(ci, gx - 4, gy - 110, 8, 114, 3, Color("#8d6748"))
			Art.sign_board(ci, gx, gy - 118, "%s %s ➡" % [d.icon, d.name])
	if _chunk(G.sign_x) == k:
		Art.rr(ci, G.sign_x - 4, gy - 110, 8, 114, 3, Color("#8d6748"))
		Art.sign_board(ci, G.sign_x, gy - 118, "🗺️ Town Map")


## Per-facade lights can be culled with the same granularity as the building art.
func _draw_building_lights(ci: CanvasItem, place: Dictionary) -> void:
	if not G.place_locked(place):
		Art.draw_place_lights(ci, place)
		if place.roof != "none":
			var dims = G.place_dims(place)
			Art.ell(ci, place.x, G.GY - 2, 70, 12, Color(1, 0.81, 0.49, 0.2))
			Art.sign_board(ci, place.x, G.GY - dims.h - (16 if dims.roof == "tri" else 1), place.icon + " " + place.name)


func _draw_lamp_light(ci: CanvasItem, x: float) -> void:
	Art.circ(ci, x, G.GY - 148, 70, Color(1, 0.9, 0.5, 0.1))
	Art.circ(ci, x, G.GY - 148, 28, Color(1, 0.9, 0.5, 0.25))
	Art.circ(ci, x, G.GY - 148, 8, Color("#fff3a6"))


func _draw_ghosts(ci: CanvasItem) -> void:
	for g in ghosts:
		if _in_view(g.x, 100.0):
			var bob = 0.0 if G.reduced_motion() else sin(t * 1.5 + g.ph) * 14.0
			Art.draw_ghost(ci, g.x, g.y + bob, g.s, 1.0, sign(g.v))


func _draw_disco(ci: CanvasItem) -> void:
	var gy = G.GY
	var effect_t = 0.0 if G.reduced_motion() else t
	for k in 4:
		var a = sin(effect_t * 1.2 + k * 1.7) * 150.0
		var c = Color.from_hsv(fposmod(k * 0.25 + effect_t * 0.1, 1.0), 0.6, 1.0)
		Art.polyf(ci, [dance_x, gy - 166, dance_x + a - 44, gy + 8, dance_x + a + 44, gy + 8], Color(c, 0.16))
	Art.ell(ci, dance_x, gy - 6, 200, 28, Color(1, 0.6, 0.9, 0.14))
	for k in 8:
		Art.rr(ci, dance_x - 160 + k * 40, gy - 18, 36, 20, 4, Color.from_hsv(fposmod(effect_t * 0.25 + k * 0.125, 1.0), 0.75, 1.0))
	Art.circ(ci, dance_x, gy - 166, 32, Color(1, 1, 1, 0.22))
	Art.star(ci, dance_x + 10, gy - 174, 7 + sin(effect_t * 6.0) * 3.0, Color.WHITE, 4)


func _draw_over(ci: CanvasItem) -> void:
	if title_mode:
		return
	DiscoveryPlay.weather_marks(ci, Rect2(cam, -position.y / scale.y, vw, get_viewport_rect().size.y / scale.y), G.save.discovery.weather, t)
	if G.save.adventures.driving:
		preload("res://scripts/draw/motor_art.gd").town(ci,Art.xf(px,G.GY+32-hop,1.0,face),0.0 if G.reduced_motion() else px*face/14.0)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if cer != null:
		_draw_ceremony(ci)
	else:
		for id in G.portable_props():
			var spot = _prop_spot(id)
			if spot != null and _in_view(spot.x, 120.0):
				var label = "Put down" if G.portable_item(id).carrier >= 0 else ("Pick up" if absf(spot.x - px) <= PortableProp.REACH else "")
				PortableProp.draw_item(ci, id, spot, label if not G.modal else "")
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
		var y: float = G.GY - 176.0 - player.jump_height
		Art.circ(ci, px, y, 26, Color.WHITE)
		Art.txt(ci, Net.my_emote, px, y, 30, Color.WHITE)
	var low = G.low_need()
	if low != "":
		var y: float = G.GY - 150.0 - player.jump_height
		Art.circ(ci, px + 44, y, 24, Color.WHITE)
		Art.circ(ci, px + 26, y + 28, 7, Color.WHITE)
		Art.txt(ci, G.NEED_ICON[low], px + 44, y, 24, Color.WHITE)
	for n in npcs:
		if n.say_t > 0.0 and n.a.visible:
			bubble(ci, n.a.position.x, G.GY - 150.0 + n.lane, n.say)


func _draw_door_pointer(ci: CanvasItem) -> void:
	Art.polyf(ci, [-14, 0, 14, 0, 0, 18], Color("#ffd93d"))


# ------------------------------------------------- opening a new part of town
# When a district is bought, the player walks up to a ribbon across its gate, townspeople
# hurry over to watch, and a tap snips the ribbon: confetti, balloons, cheering.

const CHEERS := ["Hooray!", "Yay!", "Well done!", "Woohoo!", "So exciting!", "Three cheers!", "Bravo!", "At last!"]
const CONFETTI := ["#ff6b6b", "#ffd93d", "#6bcb77", "#4d96ff", "#9b5de5", "#ff8ac4", "#ff9f43"]


func start_ceremony(lvl: int) -> void:
	var gx := 0.0
	for g in G.gates:
		if g.lvl == lvl:
			gx = g.x
	cer = {"lvl": lvl, "x": gx, "t": 0.0, "ready": -1.0, "cut": -1.0, "crowd": [], "conf": [], "pops": 0}
	target = null
	enter = null
	G.move = 0
	hop = 0.0
	player.reset_jump()
	if abs(px - gx) > 700.0:
		px = gx - 520.0
	# the six nearest townspeople come to watch, lined up behind the player
	var order = npcs.duplicate()
	order.sort_custom(func(a, b): return abs(a.x - gx) < abs(b.x - gx))
	for k in min(6, order.size()):
		var n = order[k]
		var spot = gx - 150.0 - k * 78.0
		if abs(n.x - spot) > 620.0:
			n.x = spot - 430.0 - k * 30.0
		n["busy"] = true
		n.say_t = 0.0
		cer.crowd.append({"n": n, "spot": spot})
	near = null
	main.ui.set_actions("ceremony", [])


## The ribbon can be cut once the player is standing at it.
func ribbon_ready() -> bool:
	return cer != null and cer.ready >= 0.0 and cer.cut < 0.0


func cut_ribbon() -> void:
	if not ribbon_ready():
		return
	cer.cut = cer.t
	Snd.sfx("win")
	var gy = G.GY
	for c in cer.crowd:
		c.n.say_t = 0.0
	if G.reduced_motion():
		return
	for i in 110:
		cer.conf.append({"p": Vector2(cer.x + randf_range(-380.0, 300.0), gy - randf_range(250.0, 520.0)),
			"v": Vector2(randf_range(-40.0, 40.0), randf_range(60.0, 170.0)), "c": Color(CONFETTI.pick_random()), "ph": randf() * 6.0})


func end_ceremony(tell := true) -> void:
	if cer == null:
		return
	for c in cer.crowd:
		c.n["busy"] = false
		c.n.say_t = 0.0
		c.n.wait = randf_range(0.5, 2.5)
		c.n.target = c.n.x
	var name: String = G.DISTRICTS[cer.lvl].name
	cer = null
	hop = 0.0
	near = null
	main.ui.set_actions("", [])
	if tell:
		G.say("Walk right to explore %s! ➡" % name)


func _ceremony(dt: float) -> void:
	cer.t += dt
	var gx: float = cer.x
	var after = cer.t - cer.cut if cer.cut >= 0.0 else -1.0
	# the player walks up to the middle of the ribbon
	var spot = gx - 30.0
	if abs(px - spot) > 4.0:
		var d = sign(spot - px)
		px = move_toward(px, spot, 300.0 * dt)
		face = d
		walk += dt * 10.0
	else:
		face = 1.0
		walk = 0.0
		if cer.ready < 0.0 and cer.t > 1.2:
			cer.ready = cer.t
			Snd.sfx("good")
	# so do the townspeople; once the ribbon is cut they jump up and down
	for k in cer.crowd.size():
		var c = cer.crowd[k]
		var n = c.n
		var up = 0.0
		if abs(n.x - c.spot) > 4.0:
			var d = sign(c.spot - n.x)
			n.x = move_toward(n.x, c.spot, 240.0 * dt)
			n.walk += dt * 9.0
			n.a.pose(n.walk, d)
		elif after >= 0.0 and not G.reduced_motion():
			up = abs(sin(cer.t * 7.0 + k * 1.3)) * 24.0
			n.a.pose(cer.t * 9.0 + k, 1.0)
		else:
			n.a.pose(0.0, 1.0)
		n.say_t = max(0.0, n.say_t - dt)
		n.a.position = Vector2(n.x, G.GY + n.lane - up)
	if after >= 0.0:
		hop = abs(sin(after * 7.0)) * 30.0 if after < 3.6 and not G.reduced_motion() else 0.0
		# the cheers come one after another, and a second fanfare follows the first
		# (people standing far apart take turns, so the speech bubbles do not pile up)
		while after > cer.pops * 0.5 and after < 4.4 and not cer.crowd.is_empty():
			var n = cer.crowd[[0, 3, 1, 4, 2, 5][cer.pops % 6] % cer.crowd.size()].n
			n.say = CHEERS[(cer.pops + cer.lvl) % CHEERS.size()]
			n.say_t = 1.0
			if cer.pops == 3:
				Snd.sfx("win")
			cer.pops += 1
		for f in cer.conf:
			f.p += f.v * dt
			f.p.x += sin(cer.t * 3.0 + f.ph) * 40.0 * dt
		if after > 5.0:
			end_ceremony()
			return
	elif cer.ready >= 0.0 and cer.t - cer.ready > 7.0:
		cut_ribbon()   # nobody tapped: the ribbon gets cut anyway
	# the camera shows the ribbon with the crowd beside it
	var goal = clamp(gx - vw * 0.62, 0.0, max(0.0, G.world_w - vw))
	cam = goal if abs(goal - cam) > 1000.0 else move_toward(cam, goal, 1100.0 * dt)


func _draw_ceremony(ci: CanvasItem) -> void:
	var gx: float = cer.x
	var gy = G.GY
	var ry = gy - 26.0
	var after = cer.t - cer.cut if cer.cut >= 0.0 else -1.0
	var red = Color("#ff4d6d")
	# two golden posts
	for s in [-1.0, 1.0]:
		Art.rr(ci, gx + s * 98.0 - 5.0, ry - 12.0, 10, gy - ry + 44.0, 4, Color("#e0a020"))
		Art.circ(ci, gx + s * 98.0, ry - 14.0, 10, Color("#ffd23f"))
		Art.rr(ci, gx + s * 98.0 - 14.0, gy + 26.0, 28, 8, 4, Color("#c98a10"))
	if after < 0.0:
		# the ribbon, with a big bow in the middle
		var sag = sin(cer.t * 2.0) * 2.0
		ci.draw_polyline(PackedVector2Array([Vector2(gx - 98, ry), Vector2(gx, ry + 8.0 + sag), Vector2(gx + 98, ry)]), red.darkened(0.2), 16.0, true)
		ci.draw_polyline(PackedVector2Array([Vector2(gx - 98, ry - 2), Vector2(gx, ry + 6.0 + sag), Vector2(gx + 98, ry - 2)]), red, 12.0, true)
		var by = ry + 6.0 + sag
		Art.polyf(ci, [gx + 34, by, gx + 62, by - 20, gx + 62, by + 20], red)
		Art.polyf(ci, [gx + 34, by, gx + 6, by - 20, gx + 6, by + 20], red)
		Art.polyf(ci, [gx + 34, by, gx + 22, by + 34, gx + 34, by + 26], red.darkened(0.15))
		Art.polyf(ci, [gx + 34, by, gx + 46, by + 34, gx + 34, by + 26], red.darkened(0.15))
		Art.circ(ci, gx + 34, by, 8, Color("#ffd23f"))
	else:
		# the two halves swing down from their posts and flutter
		var a = min(1.0, after / 0.5) * 1.35 + sin(cer.t * 5.0) * 0.08 * min(1.0, after)
		for s in [-1.0, 1.0]:
			var from = Vector2(gx + s * 98.0, ry)
			var to = from + Vector2(-s * cos(a) * 62.0, sin(a) * 62.0)
			ci.draw_line(from, to, red.darkened(0.2), 13.0, true)
			ci.draw_line(from + Vector2(0, -2), to + Vector2(0, -2), red, 10.0, true)
	# the big scissors in the player's hand: open and waiting, then snip
	if after < 0.7:
		var open_ = 0.35 + sin(cer.t * 6.0) * 0.2 if after < 0.0 else max(0.0, 0.5 - after * 4.0)
		var sx = px + 44.0
		var sy = ry + 4.0 - hop
		for s in [-1.0, 1.0]:
			var dir = Vector2.from_angle(s * open_)
			ci.draw_line(Vector2(sx, sy), Vector2(sx, sy) + dir * 40.0, Color("#c9d3e0"), 7.0, true)
			ci.draw_line(Vector2(sx, sy), Vector2(sx, sy) - dir * 16.0, Color("#9b5de5"), 6.0, true)
			ci.draw_arc(Vector2(sx, sy) - dir * 26.0, 10.0, 0.0, TAU, 16, Color("#9b5de5"), 5.0, true)
		Art.circ(ci, sx, sy, 4, Color("#55607a"))
	# balloons float up from the crowd, and confetti rains down
	if after >= 0.0 and not G.reduced_motion():
		for k in cer.crowd.size():
			var bx = cer.crowd[k].n.x + 18.0 + sin(cer.t * 1.5 + k) * 10.0
			var by2 = gy - 150.0 - after * (46.0 + k * 9.0)
			ci.draw_line(Vector2(bx, by2 + 22), Vector2(bx - 4, by2 + 62), Color(0.3, 0.3, 0.4, 0.5), 1.5, true)
			Art.ell(ci, bx, by2, 19, 24, Color(CONFETTI[k % CONFETTI.size()]))
			Art.ell(ci, bx - 6, by2 - 8, 5, 7, Color(1, 1, 1, 0.5))
		for f in cer.conf:
			if f.p.y < gy + 60.0:
				var w = 4.0 + abs(sin(cer.t * 9.0 + f.ph)) * 7.0
				ci.draw_rect(Rect2(f.p.x - w * 0.5, f.p.y - 3.0, w, 7.0), f.c)
		for k in 5:
			var ph = fposmod(after * 0.9 + k * 0.37, 1.0)
			var c = Vector2(gx - 260.0 + k * 120.0, gy - 330.0 - (k % 2) * 50.0)
			for i in 8:
				var p = c + Vector2.from_angle(i * TAU / 8.0 + k) * ph * 62.0
				if (1.0 - ph) * 9.0 > 2.0:
					Art.star(ci, p.x, p.y, (1.0 - ph) * 9.0, Color(CONFETTI[(k + i) % CONFETTI.size()]))
	# what is going on, in big letters
	var d = G.DISTRICTS[cer.lvl]
	var msg = "✂️ Tap to cut the ribbon!"
	var size = 30
	if after >= 0.0:
		msg = "🎉 %s is open! 🎉" % d.name
		size = int(30 + 14.0 * min(1.0, after / 0.25))
	elif cer.ready < 0.0:
		msg = "%s Opening %s..." % [d.icon, d.name]
	var mx = cam + vw * 0.5
	var my = gy - 306.0 + (sin(cer.t * 5.0) * 4.0 if after < 0.0 else 0.0)
	var mw = Art.txt_w(msg, size) + 48.0
	Art.rr(ci, mx - mw * 0.5, my - size * 0.5 - 14.0 + 4.0, mw, size + 28.0, 22, Color(0, 0, 0, 0.15))
	Art.rr(ci, mx - mw * 0.5, my - size * 0.5 - 14.0, mw, size + 28.0, 22, Color("#fffaf0"))
	Art.txt(ci, msg, mx, my, size, Color("#ff5a5a") if after >= 0.0 else Color("#444455"))


static func bubble(ci: CanvasItem, x: float, y: float, s: String) -> void:
	var tw = Art.txt_w(s, 16) + 26
	Art.rr(ci, x - tw * 0.5, y - 40, tw, 36, 14, Color.WHITE)
	Art.polyf(ci, [x - 8, y - 6, x + 8, y - 6, x, y + 6], Color.WHITE)
	Art.txt(ci, s, x, y - 22, 16, Color("#444455"))


func _prop_bounds() -> Vector2:
	return Vector2(90.0, G.max_x() - 25.0)


func _prop_spot(id := "teddy"):
	return PortableProp.spot(G.portable_item(id), "city", G.save.active, player.position, face, G.GY + 32.0, _prop_bounds())


func _handle_prop(id := "") -> void:
	if id == "":
		id = G.nearest_portable_prop("city", px, _prop_bounds())
	if id != "" and G.toggle_portable_prop("city", px, face, _prop_bounds(), id):
		target = null
		enter = null
		_refresh_overlay()
func _discovery_spot(info: Dictionary, door: bool) -> Vector2:
	return Vector2(G.place(info.place).x + info.offset, G.GY - (45.0 if door else 70.0))


func _tap_discovery(at: Vector2) -> bool:
	for id in Discovery.DOORS:
		var info: Dictionary = Discovery.DOORS[id]
		if not G.place_locked(G.place(info.place)) and at.distance_to(_discovery_spot(info, true)) <= 21.0:
			G.save.discovery.found[id] = true
			G.save_game()
			DiscoveryPlay.bloomy(main.ui, id)
			return true
	for id in Discovery.STICKERS:
		var info: Dictionary = Discovery.STICKERS[id]
		if (not G.save.discovery.stickers.has(id) and not G.place_locked(G.place(info.place))
			and at.distance_to(_discovery_spot(info, false)) <= 21.0):
			G.save.discovery.stickers[id] = true
			_discoveries.queue_redraw()
			G.save_game()
			G.say("Sticker saved in your Discovery book!")
			Snd.sfx("good")
			return true
	return false


func _draw_discoveries(ci: CanvasItem) -> void:
	for id in Discovery.DOORS:
		var info: Dictionary = Discovery.DOORS[id]
		if not G.place_locked(G.place(info.place)):
			var p := _discovery_spot(info, true)
			Art.dome(ci, p.x, p.y - 8, 15, Color(info.color))
			Art.rr(ci, p.x - 15, p.y - 8, 30, 25, 6, Color(info.color))
			Art.circ(ci, p.x + 6, p.y + 4, 3, Color("#ffefa9"))
	for id in Discovery.STICKERS:
		var info: Dictionary = Discovery.STICKERS[id]
		if not G.save.discovery.stickers.has(id) and not G.place_locked(G.place(info.place)):
			var p := _discovery_spot(info, false)
			Art.circ(ci, p.x, p.y, 14, Color("#fff0bb"))
			Art.stamp(ci, id, p, 10)


func _sky_light() -> float:
	var override: int = G.save.discovery.time if not title_mode else 0
	return G.daylight() if override == 0 else [1.0, 1.0, 0.42, 0.0][override]

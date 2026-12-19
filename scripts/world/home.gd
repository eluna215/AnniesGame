extends Node2D
## Inside the player's home: walk around, decorate, play with the pet, sleep.

const ArtGames = preload("res://scripts/minigames/games_art.gd")
const Art = preload("res://scripts/draw/art.gd")
const Canvas = preload("res://scripts/draw/canvas.gd")
const Actor = preload("res://scripts/draw/actor.gd")
const PortableProp = preload("res://scripts/world/portable_prop.gd")
const PetFetch = preload("res://scripts/world/pet_fetch.gd")
const PetBowl = preload("res://scripts/world/pet_bowl.gd")
const HomeRooms = preload("res://scripts/ui/home_rooms.gd")
const TownSocial = preload("res://scripts/ui/town_social.gd")

const FY := 430.0   # floor line
const CUSHION_POS := Vector2(600, FY + 23)
const TOY_START := Vector2(762, FY + 2)
const CURTAIN_RECT := Rect2(226, 85, 148, 146)
const BIRD_POS := Vector2(322, 194)
const CHIME_POS := Vector2(524, 80)
const PINWHEEL_POS := Vector2(766, 185)
const PET_CHASE_SPEED := 275.0
const POUNCE_DURATION := 0.4

var main
var world: Node2D
var room: Node2D
var over: Node2D
var player: Node2D
var pet: Node2D
var _cushion: Node2D
var _toy: Node2D
var _curtain: Node2D
var _chime: Node2D
var _pinwheel: Node2D
var _cushion_tween: Tween
var _curtain_tween: Tween
var _bird_tween: Tween
var _chime_tween: Tween
var _pinwheel_tween: Tween
var _curtain_open := false
var _curtain_slide := 0.0
var _bird_hop := 0.0
var _bird_right := false
var _share_time := -1.0
var _share_start := 0.0
var _share_goal := 0.0
var _ear_time := 0.0
var _lamp_on := false
var _toy_held := false
var _roll: Tween
var _toy_start_x := 0.0
var _toy_offset := Vector2.ZERO
var _chase_time := 0.0
var _visiting_pet := false
var _pounce_elapsed := -1.0

var px := 170.0
var target = null
var leaving := false
var walk := 0.0
var face := 1.0
var pet_x := 460.0
var pet_target := 460.0
var pet_wait := 1.0
var pet_walk := 0.0
var fetch := PetFetch.new()
var pet_meal_t := 0.0
var heart_t := 0.0
var cam := 0.0
var vw := 960.0
var edit := false
var drag = null
var t := 0.0
var _window_light := -1
var visit = null          # the neighbor being visited, or null in your own home
var place_id := "home"    # which building we came in through
var vitems := []
var host: Node2D
var host_x := 0.0
var host_say := ""
var host_say_t := 0.0


func _ready() -> void:
	get_viewport().size_changed.connect(_end_drag_on_resize)
	world = Node2D.new()
	add_child(world)
	room = Canvas.new()
	room.fn = _draw_room
	world.add_child(room)
	_curtain = Canvas.new()
	_curtain.fn = _draw_curtain
	world.add_child(_curtain)
	_chime = Canvas.new()
	_chime.fn = _draw_chime
	_chime.position = CHIME_POS
	world.add_child(_chime)
	_pinwheel = Canvas.new()
	_pinwheel.fn = _draw_pinwheel
	_pinwheel.position = PINWHEEL_POS
	world.add_child(_pinwheel)
	_cushion = Canvas.new()
	_cushion.fn = _draw_cushion
	_cushion.position = CUSHION_POS
	world.add_child(_cushion)
	pet = Actor.new()
	pet.kind = "pet"
	world.add_child(pet)
	host = Actor.new()
	host.visible = false
	world.add_child(host)
	player = Actor.new()
	player.playable = true
	world.add_child(player)
	_toy = Canvas.new()
	_toy.fn = _draw_toy
	world.add_child(_toy)
	over = Canvas.new()
	over.fn = _draw_over
	world.add_child(over)


func room_w() -> float:
	if visit != null:
		return float(visit.room)
	return float(G.HOMES[G.save.home.type].room) + 120.0


## The room being shown: the player's own home, or a neighbor's when visiting.
func _hm() -> Dictionary:
	if visit != null:
		return {"wall": visit.wall, "floor": visit.floor, "items": vitems}
	return G.save.home


## Pass a neighbor (from G.NEIGHBORS) to visit their house instead of going home.
func enter(neighbor = null, from_place := "home") -> void:
	visit = neighbor
	place_id = from_place
	px = 190.0
	player.reset_jump()
	target = null
	leaving = false
	face = 1.0
	host_say_t = 0.0
	_share_time = -1.0
	_ear_time = 0.0
	pet.ear_settle = 0.0
	_bird_right = false
	_lamp_on = false
	for tween in [_curtain_tween, _bird_tween, _chime_tween, _pinwheel_tween]:
		if tween != null:
			tween.kill()
	_curtain_open = false
	_set_curtain_slide(0.0)
	_set_bird_hop(0.0)
	_chime.rotation = 0.0
	_pinwheel.rotation = 0.0
	_toy.position = TOY_START
	_toy.rotation = 0.0
	heart_t = 0.0
	pet_wait = 1.0
	set_edit(false)
	refresh_player()
	vitems = []
	if visit != null:
		for it in visit.items:
			vitems.append({"id": it[0], "x": float(it[1])})
		host.data = visit.char
		host.pose(0.0, -1.0)
		host_x = room_w() - 230.0
		host.position = Vector2(host_x, FY + 30)
		host.refresh()
		pet.data = visit.get("pet", {})
		G.say("🏡 Welcome to %s's house!" % visit.name)
		G.event("visit")
	else:
		pet.data = G.my_pet()
	_visiting_pet = visit == null and pet.data.is_empty()
	if _visiting_pet:
		pet.data = G.NEIGHBORS.mimi.pet   # Snowball visits when the player has no pet yet.
	host.visible = visit != null
	pet.visible = not pet.data.is_empty()
	pet.asleep = false
	pet.scale.y = 1.0
	pet.refresh()
	pet_x = min(460.0, room_w() - 100.0)
	pet_target = pet_x
	pet_meal_t = 0.0
	room.queue_redraw()
	_actions()


func refresh_player() -> void:
	player.data = G.me()
	player.refresh()


func _actions() -> void:
	if visit != null:
		var actions := []
		if _has_delivery():
			actions.append(["Give cake", _deliver_cake])
		actions.append_array([
			["👋 Say hi", func(): talk_host()],
			["Story", func(): _open_neighbor_story()],
			["🚪 Town", func(): main.leave_home()],
		])
		main.ui.set_actions("visit_cake" if _has_delivery() else "visit", actions)
		return
	var home_actions := [
		["Toy shelf", func(): HomeRooms._toys(main.ui)],
		["🔨 Decorate", func(): set_edit(true)],
		["📒 Scrapbook", func(): main.ui.scrapbook()],
		["🛏️ Sleep", func(): main.sleep()],
		["🚪 Town", func(): main.leave_home()],
	]
	if not G.my_pet().is_empty():
		home_actions.insert(1, ["Pet care", _pet_menu])
	main.ui.set_actions("home_pet" if home_actions.size() == 6 else "home", home_actions)


func _pet_menu() -> void:
	if G.my_pet().is_empty() or fetch.active():
		return
	var ui = main.ui
	var body = ui.open("Pet care")
	if _pet_is_resting():
		body.add_child(ui.mk_btn("Wake pet", ui.YELLOW, func():
			ui.close()
			_tap_pet_bed(_pet_bed_button(_pet_bed_x()).get_center())))
		return
	var play = ui.hbox(10)
	body.add_child(play)
	play.add_child(ui.mk_btn("Groom pet", ui.GREEN, func():
		ui.close()
		main.open_pet_grooming(), 20, Vector2(144, 56)))
	play.add_child(ui.mk_btn("Fetch", ui.YELLOW, func():
		ui.close()
		_start_fetch(), 20, Vector2(144, 56)))
	var bowls = ui.hbox(10)
	body.add_child(bowls)
	for water in [false, true]:
		var full: bool = G.save.pet_water_full if water else G.save.pet_bowl_full
		var text := ("Water full" if full else "Fill water") if water else ("Bowl full" if full else "Fill bowl")
		var button = ui.mk_btn(text, ui.BLUE, func():
			ui.close()
			_tap_bowl(_bowl_center(water), water), 20, Vector2(144, 56))
		button.disabled = full
		bowls.add_child(button)


func _has_delivery() -> bool:
	return place_id == "house1" and G.carried_prop(G.save.active) == "cake"


func _deliver_cake() -> void:
	if not _has_delivery():
		return
	var cake := G.portable_item("cake")
	var previous: Dictionary = G.save.mimi_cake
	G.save.mimi_cake = PortableProp.recipe(cake)
	G.save.extra_props.erase("cake")
	if not G.save_game():
		G.save.extra_props.cake = cake
		G.save.mimi_cake = previous
		return
	_actions()
	room.queue_redraw()
	_share_start = host_x
	_share_goal = px + (154.0 if px < room_w() * 0.5 else -154.0)
	_share_time = 1.1 if main.ui.reduced_motion() else 0.0
	host_say = "A slice for you!"
	host_say_t = 3.2
	Snd.sfx("good")


func _share_slice(dt: float) -> void:
	var still: bool = main.ui.reduced_motion()
	var before := _share_time
	_share_time += dt
	var approach := 1.0 if still else smoothstep(0.0, 0.95, _share_time)
	host_x = lerpf(_share_start, _share_goal, approach)
	host.position.x = host_x
	host.pose(approach * TAU * 2.0 if approach < 1.0 else 0.0, -1 if px < host_x else 1)
	if before < 0.84 and _share_time >= 0.84:
		host.offer_gift()
		player.receive_gift()
	if _share_time >= 3.2:
		_share_time = -1.0
		heart_t = 0.75
		pet_target = pet_x
		pet_wait = 1.0


func _draw_slice(ci: CanvasItem) -> void:
	if _share_time < 0.82:
		return
	var side := -1.0 if px < host_x else 1.0
	var pass_t := 1.0 if main.ui.reduced_motion() else smoothstep(0.85, 1.60, _share_time)
	var x := lerpf(host_x + side * 42, px - side * 42, pass_t)
	var y := FY - 51.0 - 28.0 * sin(PI * pass_t)
	var icing := Color("#fff2d3") if G.save.mimi_cake.frosting == "Vanilla" else Color("#eb76a2")
	Art.ell(ci, x, y + 12, 28, 6, Color("#e4f7ff"))
	Art.rr(ci, x - 18, y - 8, 36, 19, 3, Color("#c57b49"))
	Art.rr(ci, x - 18, y, 36, 4, 1, icing)
	Art.rr(ci, x - 19, y - 11, 38, 7, 3, icing)
	if "Stars" in G.save.mimi_cake.toppings:
		Art.star(ci, x, y - 13, 7, Color("#ffd14c"))
	else:
		Art.circ(ci, x, y - 14, 6, Color("#cc3966"))


func talk_host() -> void:
	if visit == null:
		return
	host_say = visit.lines.pick_random()
	host_say_t = 3.5
	Snd.sfx("pop")
	G.event("talk")
	var key = "house_" + visit.name
	if G.save.gifts.get(key, 0) != G.save.day:
		G.save.gifts[key] = G.save.day
		host_say = "Thanks for visiting! Here's a gift! 🎁"
		G.add_coins(10)
		G.need_add("fun", 10.0)
		main.ui.show_gift(host, 10, visit.name)


func set_edit(on: bool) -> void:
	edit = on
	if on:
		cancel_fetch()
		player.reset_jump()
	drag = null
	_stop_toy()
	_cushion.visible = visit == null and not edit
	_toy.visible = _cushion.visible
	_curtain.visible = _cushion.visible
	_chime.visible = _cushion.visible
	_pinwheel.visible = _cushion.visible
	room.queue_redraw()
	if _cushion_tween != null:
		_cushion_tween.kill()
	_cushion.scale = Vector2.ONE
	_cushion.modulate = Color.WHITE
	target = null
	if main == null or main.ui == null:
		return
	main.ui.show_tray(on)
	if on:
		main.ui.set_actions("", [])
	elif visible:
		_actions()


func is_placed(id: String) -> bool:
	for it in G.save.home.items:
		if it.id == id:
			return true
	return false


func toggle_item(id: String) -> void:
	var items = G.save.home.items
	for i in items.size():
		if items[i].id == id:
			items.remove_at(i)
			if id == "petbed" and not is_placed(id):
				for saved_pet in G.save.pets:
					saved_pet.erase("asleep")
			_changed()
			return
	var hw = G.FURN[id].w * 0.5
	items.append({"id": id, "x": clamp(cam + vw * 0.5, 150.0 + hw, room_w() - 140.0 - hw)})
	_changed()


func _changed() -> void:
	G.save_game()
	room.queue_redraw()


func _process(dt: float) -> void:
	t += dt
	var vs = get_viewport_rect().size
	vw = G.frame_world(self, vs)
	var rw = room_w()
	if G.modal and (_toy_held or _chase_time > 0.0 or _pounce_elapsed >= 0.0):
		_stop_toy()

	var dir = 0
	if not G.modal and not edit and not _toy_held:
		dir = G.move
		if dir == 0:
			dir = int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	if dir != 0:
		target = null
		leaving = false
	elif target != null and not G.modal:
		var dx = target - px
		if abs(dx) < 6.0 and not (target == rw - 50.0 and px < target):
			target = null
			if leaving:
				leaving = false
				main.leave_home()
		else:
			dir = int(sign(dx))
	host_say_t = max(0.0, host_say_t - dt)
	if dir != 0:
		var previous_x := px
		var step = 270.0 * (0.6 if G.is_worn_out() else 1.0) * dt
		var destination = target if target != null else px + dir * step
		px = clampf(move_toward(px, destination, step), 70.0, rw - 50.0)
		if dir > 0 and px >= rw - 50 and _open_rooms():
			px = rw - 120
			return
		face = dir
		if previous_x != px and player.jump_height == 0:
			Snd.footstep(true)
		walk = walk + absf(px - previous_x) / 27.0 if px != previous_x else 0.0
	else:
		walk = 0.0
	if edit:
		# in decorate mode the arrows slide the camera instead
		cam = clamp(cam + G.move * 400.0 * dt, min(0.0, (rw - vw) * 0.5), max((rw - vw) * 0.5, rw - vw))
	elif rw <= vw:
		cam = (rw - vw) * 0.5
	else:
		cam = clamp(px - vw * 0.5, 0.0, rw - vw)
	world.position.x = -cam
	player.place_player(Vector2(px, FY + 36), dt)
	player.pose(walk, face)

	if _share_time >= 0.0 and not G.modal:
		_share_slice(dt)
	if _ear_time > 0.0:
		_ear_time = maxf(0, _ear_time - dt)
		var phase := 1.0 - _ear_time / 0.28
		pet.ear_settle = 0.0 if _ear_time == 0.0 else sin(phase * TAU) * 6.0 * (1.0 - phase)
		pet.refresh()
	var using_bowl: bool = _can_use_bowl() and (G.save.pet_bowl_full or G.save.pet_water_full)
	if not using_bowl:
		pet_meal_t = 0.0
	if pet.visible:
		pet.position = Vector2(pet_x, FY + 26)
		var in_bed := false
		if _share_time >= 0.0:
			var spot := (px + _share_goal) * 0.5
			if main.ui.reduced_motion():
				pet_x = spot
			if _walk_pet_to(spot, dt):
				pet.pose(0, signf(px - pet_x) if absf(px - pet_x) > 1 else 1.0)
		elif fetch.active():
			_update_fetch(dt)
		elif _pet_is_resting():
			var bed_x := _pet_bed_x()
			in_bed = _walk_pet_to(bed_x, dt)
		elif using_bowl:
			_update_pet_bowl(dt, not G.save.pet_bowl_full)
		elif _pounce_elapsed >= 0.0:
			_update_pounce(dt)
		elif _toy_held or _chase_time > 0.0:
			_update_toy_chase(dt)
		elif heart_t > 0.0:
			heart_t -= dt
			pet.pose(t * 14.0, pet.face)
		elif pet_wait > 0.0:
			pet_wait -= dt
			pet.pose(0.0, pet.face)
		else:
			var dx = pet_target - pet_x
			if abs(dx) < 5.0:
				pet_wait = randf_range(1.0, 4.0)
				pet_target = randf_range(170.0, rw - 80.0)
			else:
				pet_x = move_toward(pet_x, pet_target, 90.0 * dt)
				pet_walk += dt * 11.0
				pet.pose(pet_walk, sign(dx))
		pet.asleep = in_bed
		if _pounce_elapsed < 0.0:
			pet.scale = Vector2(1.0, 0.72 if in_bed else 1.0)
			pet.position = Vector2(pet_x, FY - 4.0 if in_bed else FY + 26.0)

	var window_light := roundi(G.daylight() * 36.0)
	if window_light != _window_light:
		_window_light = window_light
		room.queue_redraw()
	over.queue_redraw()


func _input(e: InputEvent) -> void:
	if _toy_held:
		if not is_visible_in_tree() or edit or G.modal:
			_stop_toy()
		elif e is InputEventScreenTouch and e.index == 0 and e.canceled:
			_stop_toy()
		elif e is InputEventMouseMotion:
			_move_toy(world.make_input_local(e).position)
			get_viewport().set_input_as_handled()
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			_move_toy(world.make_input_local(e).position)
			_toy_held = false
			if absf(_toy.position.x - _toy_start_x) < 5.0 and not main.ui.reduced_motion():
				var dir := -1.0 if _toy.position.x > cam + vw * 0.5 else 1.0
				var x := _toy.position.x
				var end := clampf(x + dir * 130, 175, room_w() - 35)
				_roll = _toy.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_roll.tween_method(func(value: float):
					_toy.rotation += (value - _toy.position.x) / 25.0
					_toy.position.x = value, x, end, 0.32)
			_chase_time = absf(_toy.position.x - pet_x) / PET_CHASE_SPEED + 1.0
			get_viewport().set_input_as_handled()
	if drag != null and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_finish_drag()


func _end_drag_on_resize() -> void:
	if _toy_held:
		_stop_toy()
	_finish_drag()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_stop_toy()
		_finish_drag()


func _finish_drag() -> void:
	if drag != null:
		drag = null
		G.save_game()


func request_jump() -> void:
	if visible and not G.modal and not edit and not _toy_held:
		player.jump()


func _unhandled_input(e: InputEvent) -> void:
	if not visible or G.modal:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var m = world.make_input_local(e).position
		if e.pressed:
			if edit:
				var items = G.save.home.items
				for i in range(items.size() - 1, -1, -1):
					if abs(m.x - _furn_x(items[i])) < G.FURN[items[i].id].w * 0.5:
						drag = items[i]
						break
			else:
				tap(m.x, m.y)
	elif e is InputEventMouseMotion and drag != null:
		var m = world.make_input_local(e).position
		var hw = G.FURN[drag.id].w * 0.5
		drag.x = clamp(m.x, 150.0 + hw, room_w() - 140.0 - hw)
		room.queue_redraw()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E and visit == null and not edit:
		_handle_prop()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_B:
		main.open_pet_grooming()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_UP:
			request_jump()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE and fetch.active():
			cancel_fetch()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_F:
			if fetch.phase == PetFetch.Phase.AIM:
				_throw_fetch_ball(px + (260.0 if px < room_w() * 0.5 else -260.0))
			else:
				_start_fetch()
		elif e.keycode == KEY_R:
			_open_rooms()


func tap(wx: float, y: float) -> void:
	var point := Vector2(wx, y)
	if visit == null and not edit and not fetch.active() and _hall_door().has_point(point):
		target = room_w() - 50
		leaving = false
		return
	if fetch.active():
		if _cancel_fetch_rect().has_point(point):
			cancel_fetch()
			return
		if fetch.phase == PetFetch.Phase.AIM and wx >= 140.0:
			if y >= FY - 40.0:
				_throw_fetch_ball(wx)
			return
	if visit == null and not edit:
		var props := G.portable_props()
		props.reverse()
		for id in props:
			if PortableProp.hit(point, _prop_spot(id)):
				_handle_prop(id)
				return
	if _can_use_bowl():
		if _tap_bowl(point, false) or _tap_bowl(point, true):
			return
	if _tap_pet_bed(point):
		return
	if not fetch.active() and _tap_plaything(point):
		get_viewport().set_input_as_handled()
		return
	if wx < 140.0:
		target = 90.0
		leaving = true
		return
	if visit != null and abs(wx - host_x) < 45.0 and y > FY - 130.0:
		if _has_delivery():
			_deliver_cake()
		else:
			talk_host()
		return
	if pet.visible and (visit != null or _visiting_pet) and abs(wx - pet_x) < 45.0 and y > FY - 70.0:
		heart_t = 1.2
		Snd.sfx("good")
		return
	if pet.visible and not _pet_is_resting() and abs(wx - pet_x) < 45.0 and y > FY - 70.0:
		heart_t = 1.2
		var p = G.my_pet()
		p["happy"] = min(100, int(p.get("happy", 50)) + 3)
		G.need_add("fun", 3.0)
		G.save_game()
		Snd.sfx("good")
		_pet_menu()
		return
	target = clamp(wx, 70.0, room_w() - 50.0)
	leaving = false


func _tap_plaything(point: Vector2) -> bool:
	if visit != null:
		return false
	if Rect2(390, 111, 92, 92).has_point(point) and G.save.framed_art.has(G.save.home.type):
		main.ui.scrapbook(G.save.framed_art[G.save.home.type])
		return true
	if CURTAIN_RECT.has_point(point):
		if _curtain_open and _curtain_slide > 0.85 and point.distance_squared_to(BIRD_POS) <= 30.0 * 30.0:
			_bird_right = point.x > BIRD_POS.x
			_curtain.queue_redraw()
			_chirp_bird()
		else:
			_toggle_curtain()
		return true
	if Rect2(CHIME_POS - Vector2(32, 10), Vector2(64, 82)).has_point(point):
		_ring_chime()
		return true
	if point.distance_squared_to(PINWHEEL_POS) <= 34.0 * 34.0:
		_spin_pinwheel()
		return true
	if point.distance_squared_to(_toy.position) <= 32.0 * 32.0:
		_stop_toy()
		_toy_start_x = _toy.position.x
		_toy_held = true
		_toy_offset = _toy.position - point
		target = null
		leaving = false
		heart_t = 0.0
		Snd.tone(380, 0.09, "sine", 0.16)
		return true
	if Rect2(CUSHION_POS - Vector2(50, 60), Vector2(100, 62)).has_point(point):
		_squish_cushion()
		return true
	for item in G.save.home.items:
		if item.id == "bed" and Rect2(item.x - 80, FY - 76, 156, 65).has_point(point):
			main.ui.confirm("Sleep until morning?", "Sleep", func():
				main.ui.close()
				main.sleep())
			return true
		if item.id == "lamp" and Rect2(item.x - 30.0, FY - 158.0, 60.0, 162.0).has_point(point):
			_lamp_on = not _lamp_on
			room.queue_redraw()
			Snd.tone(740 if _lamp_on else 490, 0.055, "tri", 0.13)
			return true
	return false


func _squish_cushion() -> void:
	if _cushion_tween != null:
		_cushion_tween.kill()
	Snd.tone(190, 0.15, "sine", 0.2)
	_cushion_tween = _cushion.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if main.ui.reduced_motion():
		_cushion.scale = Vector2.ONE
		_cushion.modulate = Color("#e7c7ff")
		_cushion_tween.tween_property(_cushion, "modulate", Color.WHITE, 0.24)
		return
	_cushion.modulate = Color.WHITE
	_cushion_tween.tween_property(_cushion, "scale", Vector2(1.18, 0.67), 0.09)
	_cushion_tween.tween_property(_cushion, "scale", Vector2(0.97, 1.09), 0.13)
	_cushion_tween.tween_property(_cushion, "scale", Vector2(1.02, 0.98), 0.10)
	_cushion_tween.tween_property(_cushion, "scale", Vector2.ONE, 0.10)


func _move_toy(point: Vector2) -> void:
	var next := (point + _toy_offset).clamp(Vector2(175, FY - 30), Vector2(room_w() - 35.0, FY + 29))
	if not main.ui.reduced_motion():
		_toy.rotation += (next.x - _toy.position.x) / 25.0
	_toy.position = next


func _stop_toy() -> void:
	if _roll != null:
		_roll.kill()
		_roll = null
	_toy_held = false
	_chase_time = 0.0
	_pounce_elapsed = -1.0
	_ear_time = 0.0
	if pet != null:
		pet.ear_settle = 0.0
		pet.refresh()
		pet.scale = Vector2.ONE


func _update_toy_chase(dt: float) -> void:
	var dx := _toy.position.x - pet_x
	var near := absf(dx) <= 42.0
	if not near:
		pet_x = move_toward(pet_x, _toy.position.x - signf(dx) * 40.0, PET_CHASE_SPEED * dt)
		pet_walk += dt * 17.0
	pet.pose(0.0 if near else pet_walk, signf(dx) if absf(dx) > 1.0 else pet.face)
	if not _toy_held:
		_chase_time = maxf(0.0, _chase_time - dt)
		if near and (_roll == null or not _roll.is_running()):
			_chase_time = 0.0
			if main.ui.reduced_motion():
				_finish_pounce()
			else:
				_pounce_elapsed = 0.0


func _update_pounce(dt: float) -> void:
	_pounce_elapsed += dt
	var progress := minf(_pounce_elapsed / POUNCE_DURATION, 1.0)
	if progress < 0.22:
		pet.scale = Vector2.ONE.lerp(Vector2(1.14, 0.74), smoothstep(0.0, 0.22, progress))
		return
	var leap := clampf((progress - 0.22) / 0.63, 0.0, 1.0)
	var lift := 4.0 * leap * (1.0 - leap)
	var distance := clampf(_toy.position.x - pet_x, -20, 20)
	pet.position += Vector2(distance * smoothstep(0.0, 1.0, leap), -28.0 * lift)
	var landing := sin(clampf((progress - 0.85) / 0.15, 0.0, 1.0) * PI)
	var push := 1.0 - smoothstep(0.0, 0.27, leap)
	pet.scale = Vector2(1.0 - 0.08 * lift + 0.14 * push + 0.11 * landing, 1.0 + 0.10 * lift - 0.26 * push - 0.18 * landing)
	if progress >= 1.0:
		pet_x += distance
		_finish_pounce()


func _finish_pounce() -> void:
	_ear_time = 0.0 if main.ui.reduced_motion() else 0.28
	_pounce_elapsed = -1.0
	pet.scale = Vector2.ONE
	pet_target = pet_x
	pet.pose(0.0, signf(px - pet_x) if absf(px - pet_x) > 1.0 else pet.face)
	pet_wait = 1.4
	heart_t = 0.8
	Snd.tone(540, 0.11, "sine", 0.14)


func _toggle_curtain() -> void:
	_curtain_open = not _curtain_open
	if _curtain_tween != null:
		_curtain_tween.kill()
	var end := 1.0 if _curtain_open else 0.0
	var reduced: bool = main.ui.reduced_motion()
	if reduced:
		_set_curtain_slide(end)
		if _curtain_open:
			_chirp_bird()
	else:
		_curtain_tween = _curtain.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_curtain_tween.tween_method(_set_curtain_slide, _curtain_slide, end, 0.37)
		if _curtain_open:
			_curtain_tween.tween_callback(_chirp_bird)
	if not _curtain_open:
		Snd.tone(350, 0.12, "sine", 0.09)


func _set_curtain_slide(value: float) -> void:
	_curtain_slide = value
	_curtain.queue_redraw()


func _chirp_bird() -> void:
	if G.has_town_sticker("shell_song"):
		Snd.sfx("shell_song")
	else:
		Snd.tone(1480, 0.12, "sine", 0.115)
	if main.ui.reduced_motion():
		return
	if _bird_tween != null:
		_bird_tween.kill()
	_bird_tween = _curtain.create_tween().set_trans(Tween.TRANS_SINE)
	_bird_tween.tween_method(_set_bird_hop, _bird_hop, 12.0, 0.11).set_ease(Tween.EASE_OUT)
	_bird_tween.tween_method(_set_bird_hop, 12.0, 0.0, 0.15).set_ease(Tween.EASE_IN)


func _set_bird_hop(value: float) -> void:
	_bird_hop = value
	_curtain.queue_redraw()


func _ring_chime() -> void:
	Snd.tone(784, 0.42, "sine", 0.12)
	Snd.tone(1175, 0.33, "sine", 0.095)
	if main.ui.reduced_motion():
		return
	if _chime_tween != null:
		_chime_tween.kill()
	_chime_tween = _chime.create_tween().set_trans(Tween.TRANS_SINE)
	_chime_tween.tween_property(_chime, "rotation", 0.25, 0.13)
	_chime_tween.tween_property(_chime, "rotation", -0.18, 0.23)
	_chime_tween.tween_property(_chime, "rotation", 0.0, 0.29)


func _spin_pinwheel() -> void:
	Snd.tone(590, 0.15, "sine", 0.11)
	if _pinwheel_tween != null:
		_pinwheel_tween.kill()
	if main.ui.reduced_motion():
		_pinwheel.rotation += PI / 4.0
		return
	_pinwheel.rotation = wrapf(_pinwheel.rotation, 0.0, TAU)
	_pinwheel_tween = _pinwheel.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pinwheel_tween.tween_property(_pinwheel, "rotation", _pinwheel.rotation + TAU * 2.5, 0.85)


# --------------------------------------------------------------- drawing

func _draw_curtain(ci: CanvasItem) -> void:
	var bird := BIRD_POS - Vector2(0.0, _bird_hop)
	if _curtain_slide > 0.0:
		var light := Color(1.0, 0.95, 0.69, G.daylight() * _curtain_slide * 0.18)
		Art.polyf(ci, [253, 204, 345, 204, 515, FY + 10, 341, FY + 10], light)
		Art.ell(ci, 428, FY + 10, 87, 12, light)
		Art.ell(ci, BIRD_POS.x, 210, 21 - _bird_hop * 0.4, 3, Color(0.35, 0.27, 0.24, 0.18))
		var flip := Transform2D.IDENTITY
		if _bird_right:
			flip = Transform2D(Vector2.LEFT, Vector2.DOWN, Vector2(bird.x * 2.0, 0.0))
		ci.draw_set_transform_matrix(flip)
		Art.line(ci, bird.x - 6, bird.y + 10, bird.x - 7, bird.y + 16, Color("#a95637"), 2)
		Art.line(ci, bird.x + 2, bird.y + 10, bird.x + 3, bird.y + 16, Color("#a95637"), 2)
		Art.polyf(ci, [bird.x + 9, bird.y + 1, bird.x + 28, bird.y - 8 - _bird_hop * 0.22, bird.x + 19, bird.y + 9], Color("#a84b39"))
		Art.ell(ci, bird.x, bird.y + 3, 17, 12, Color("#ce6948"))
		Art.ell(ci, bird.x - 5, bird.y + 7, 10, 7, Color("#ffe4ae"))
		ci.draw_set_transform_matrix(flip * Transform2D(-_bird_hop * 0.065, bird + Vector2(5, 1)))
		Art.ell(ci, 2, 0, 10, 5, Color("#a84b39"))
		Art.ell(ci, 0, -2, 6, 2, Color("#f3ad75"))
		ci.draw_set_transform_matrix(flip)
		Art.circ(ci, bird.x - 10, bird.y - 6, 11, Color("#ce6948"))
		Art.polyf(ci, [bird.x - 19, bird.y - 7, bird.x - 28, bird.y - 3, bird.x - 18, bird.y], Color("#ffc454"))
		Art.circ(ci, bird.x - 13, bird.y - 9, 2.5, Color("#452c35"))
		Art.circ(ci, bird.x - 13.5, bird.y - 10, 0.85, Color.WHITE)
		Art.ell(ci, bird.x - 12, bird.y - 4, 3.2, 1.8, Color("#f8a181"))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var width := lerpf(63.0, 19.0, _curtain_slide)
	Art.rr(ci, 226, 87, 148, 9, 4, Color("#8d584f"))
	Art.line(ci, 231, 89, 369, 89, Color("#bb8b71"), 1.4)
	var lag := 6.0 * sin(PI * _curtain_slide) if not G.reduced_motion() else 0.0
	for side: int in [-1, 1]:
		var x := 300.0 + side * 63
		var inner := x - side * width
		var tie := inner + side * width * 0.34 * _curtain_slide
		var hem := inner - side * lag
		Art.polyf(ci, [x, 92, inner, 92, tie, 190, hem, 219, x, 219], Color("#b5526d"))
		Art.polyf(ci, [x - side * 2, 94, inner + side * 2, 94, tie + side * 2, 190, hem + side * 2, 215, x - side * 2, 215], Color("#df829b"))
		for fold in [0.3, 0.7]:
			var mid := lerpf(x, tie, fold)
			Art.line(ci, lerpf(x, inner, fold), 98, mid, 190, Color("#f2a6b7"), 3)
			Art.line(ci, mid, 190, lerpf(x, hem, fold), 212, Color("#f2a6b7"), 3)
		Art.rr(ci, minf(x, tie), 187, absf(x - tie), 7, 3, Color("#ffdb9a"))
		Art.circ(ci, tie, 191, 4, Color("#ffbd68"))


func _draw_chime(ci: CanvasItem) -> void:
	Art.line(ci, 0, 0, -25, 20, Color("#926f76"), 2.5)
	Art.line(ci, 0, 0, 25, 20, Color("#926f76"), 2.5)
	Art.rr(ci, -27, 17, 54, 9, 4, Color("#ab7860"))
	var colors := [Color("#4f9d91"), Color("#9977c5"), Color("#d78c52")]
	for i in 3:
		var x := -16.0 + 16.0 * i
		Art.line(ci, x, 26, x, 34, Color("#926f76"), 2)
		Art.rr(ci, x - 4, 33, 8, 25 + 6 * i, 4, colors[i])
	Art.line(ci, 0, 53, 0, 69, Color("#926f76"), 2.5)
	Art.star(ci, 0, 71, 7, Color("#edb957"))


func _draw_pinwheel(ci: CanvasItem) -> void:
	var colors := [Color("#f4778a"), Color("#ffd26e"), Color("#59b8a8"), Color("#8d80d3")]
	for i in 4:
		ci.draw_set_transform(Vector2.ZERO, PI * 0.5 * i)
		Art.polyf(ci, [0, 0, -19, -20, 9, -24, 11, -12], colors[i])
	ci.draw_set_transform(Vector2.ZERO)
	Art.circ(ci, 0, 0, 5, Color("#fff7df"))


func _draw_cushion(ci: CanvasItem) -> void:
	Art.ell(ci, 0, -2, 49, 9, Color(0.19, 0.12, 0.21, 0.17))
	Art.rr(ci, -44, -43, 88, 43, 15, Color("#865bad"))
	Art.rr(ci, -46, -51, 92, 43, 16, Color("#bb91e0"))
	Art.rr(ci, -37, -45, 74, 29, 12, Color("#cba4eb"))
	Art.rr(ci, -32, -43, 64, 3, 1.5, Color("#dfbbea"))
	Art.line(ci, -29, -35, -24, -31, Color("#f1dafa"), 2.5)
	Art.line(ci, 29, -35, 24, -31, Color("#f1dafa"), 2.5)
	Art.circ(ci, 0, -30, 5, Color("#a674cb"))
	Art.circ(ci, -1, -31, 3, Color("#e5c9f6"))


func _draw_toy(ci: CanvasItem) -> void:
	Art.circ(ci, 0, 0, 24, Color("#258486"))
	Art.circ(ci, 0, -2, 21, Color("#5dd0c0"))
	ci.draw_arc(Vector2(0, -2), 17, PI * 0.09, PI * 0.79, 12, Color("#369e9a"), 2.5, true)
	Art.star(ci, 1, 1, 12, Color("#e1ac5d"))
	Art.star(ci, 1, -1, 11, Color("#fff1ab"))
	Art.ell(ci, -10, -13, 5, 3, Color("#bdf0dc"))


# Keep imported wall decorations clear of windows without rewriting saved positions.
func _furn_x(item: Dictionary) -> float:
	var x := float(item.x)
	if item.id in ["picture", "clock"]:
		var window := 300.0 + roundf((x - 300.0) / 440.0) * 440.0
		var gap := 75.0 + float(G.FURN[item.id].w) * 0.5
		if window >= 300 and window < room_w() - 110 and absf(x - window) < gap:
			if x < window and window - gap > 195.0 or window + gap > room_w() - 65.0:
				return window - gap
			x = window + gap
		if visit == null and G.save.framed_art.has(G.save.home.type) and x > 350 and x < 530:
			return 543.0
	return x


func _draw_room(ci: CanvasItem) -> void:
	var rw = room_w()
	var hm = _hm()
	var wall = Color(hm.wall)
	var floor_c = Color(hm.floor)
	ci.draw_rect(Rect2(-3000, -3000, rw + 6000, 6000), Color("#3d3d5c"))
	ci.draw_rect(Rect2(0, -3000, rw, 3000 + FY), wall)
	ci.draw_rect(Rect2(0, FY - 70, rw, 70), wall.darkened(0.08))
	for x in range(18, int(rw), 62):
		ci.draw_rect(Rect2(x, FY - 69, 4, 67), wall.darkened(0.14))
	ci.draw_rect(Rect2(0, FY - 74, rw, 5), Color(1, 1, 1, 0.6))
	ci.draw_rect(Rect2(0, FY, rw, 3000), floor_c)
	for row in 10:
		var y = FY + row * 32
		ci.draw_rect(Rect2(0, y, rw, 2), floor_c.darkened(0.13))
		for x in range(80 + (row % 2) * 100, int(rw), 200):
			ci.draw_rect(Rect2(x, y, 2, 32), floor_c.darkened(0.13))
	ci.draw_rect(Rect2(0, FY, rw, 6), floor_c.darkened(0.22))

	# windows that show the time of day
	var d = G.daylight()
	var skyc = Color("#1a2560").lerp(Color("#8fd3ff"), d)
	var wx = 300.0
	while wx < rw - 110.0:
		Art.rr(ci, wx - 64, 96, 128, 128, 16, Color.WHITE)
		Art.rr(ci, wx - 54, 106, 108, 108, 8, skyc)
		if d < 0.4:
			Art.circ(ci, wx + 22, 136, 12, Color("#f4f1d0"))
			Art.circ(ci, wx - 26, 126, 2, Color.WHITE)
			Art.circ(ci, wx - 8, 180, 2, Color.WHITE)
		else:
			Art.ell(ci, wx - 10, 170, 30, 11, Color(1, 1, 1, 0.9))
			Art.ell(ci, wx + 14, 176, 24, 9, Color(1, 1, 1, 0.9))
		ci.draw_rect(Rect2(wx - 3, 106, 6, 108), Color.WHITE)
		ci.draw_rect(Rect2(wx - 54, 157, 108, 6), Color.WHITE)
		Art.rr(ci, wx - 72, 219, 144, 9, 3, Color("#ce9a6f"))
		Art.rr(ci, wx - 74, 217, 148, 5, 2, Color("#fff3db"))
		var linen = wall.lerp(Color("#ba7469"), 0.64)
		Art.rr(ci, wx - 78, 88, 156, 6, 3, Color("#927157"))
		for side in [-1, 1]:
			var edge = wx + side * 67
			Art.polyf(ci, [edge, 94, edge - side * 33, 94, edge - side * 10, 152,
				edge - side * 16, 193, edge + side * 3, 190], linen)
			Art.line(ci, edge - side * 4, 98, edge - side * 6, 145, linen.lightened(0.23), 3)
			Art.line(ci, edge, 151, edge - side * 10, 153, Color("#ffe5aa"), 4)
		if visit == null and not G.save.home_play.rooms.living.curtains:
			Art.rr(ci, wx - 68, 92, 136, 105, 5, linen)
			for fold in range(-60, 67, 15):
				Art.line(ci, wx + fold, 97, wx + fold, 191, linen.darkened(0.12), 2)
		wx += 440.0
	if visit == null and not edit:
		Art.line(ci, PINWHEEL_POS.x, PINWHEEL_POS.y, PINWHEEL_POS.x, 217, Color("#a46b50"), 5)

	if visit == null and not edit:
		var x: float = rw - 62
		Art.dome(ci, x, FY - 156, 58, Color("#915b49"))
		Art.rr(ci, x - 58, FY - 157, 116, 157, 2, Color("#915b49"))
		Art.dome(ci, x, FY - 156, 48, Color("#fee6b1"))
		Art.rr(ci, x - 48, FY - 157, 96, 157, 2, Color("#d29779"))
		Art.rr(ci, x - 48, FY - 126, 96, 89, 1, Color("#ffe4b4"))
		for i in 3:
			Art.rr(ci, x - 48, FY - 38 + i * 13, 96, 4, 1, Color("#ad7155"))
		Art.txt(ci, "Hall", x - 13, FY - 167, 20, Art.DARK)
		Art.polyf(ci, [x + 14, FY - 171, x + 23, FY - 171, x + 23, FY - 178,
			x + 34, FY - 167, x + 23, FY - 156, x + 23, FY - 163, x + 14, FY - 163], Art.DARK)

	# the door back to town
	Art.dome(ci, 90, FY - 150, 50, Color("#8d6748"))
	Art.rr(ci, 40, FY - 152, 100, 152, 4, Color("#8d6748"))
	Art.dome(ci, 90, FY - 138, 38, Color("#a9805c"))
	Art.rr(ci, 52, FY - 140, 76, 140, 4, Color("#a9805c"))
	Art.dome(ci, 90, FY - 135, 28, Color("#b8dfe4"))
	Art.rr(ci, 62, FY - 136, 56, 30, 2, Color("#b8dfe4"))
	ci.draw_rect(Rect2(88, FY - 162, 4, 56), Color("#8d6748"))
	ci.draw_rect(Rect2(62, FY - 137, 56, 4), Color("#8d6748"))
	for panel_x in [60, 93]:
		Art.rr(ci, panel_x, FY - 57, 27, 46, 3, Color("#8d6748"))
		Art.rr(ci, panel_x + 3, FY - 54, 21, 40, 2, Color("#b88c65"))
	Art.circ(ci, 118, FY - 70, 5, Color("#ffd93d"))
	Art.circ(ci, 90, FY - 145, 20, Color("#fff4d6"))
	Art.polyf(ci, [76, FY - 145, 89, FY - 157, 89, FY - 149, 103, FY - 149, 103, FY - 141, 89, FY - 141, 89, FY - 133], Color("#825537"))
	if visit == null:
		Art.sign_board(ci, 151, 34, G.HOMES[G.save.home.type].name, 17)
	if visit == null and G.save.framed_art.has(G.save.home.type):
		var index: int = G.save.framed_art[G.save.home.type]
		if index >= 0 and index < G.scrap().size():
			Art.rr(ci, 390, 111, 92, 92, 6, Color("#aa6b55"))
			Art.rr(ci, 394, 115, 84, 84, 4, Color("#fff1cd"))
			ArtGames.Easel.draw_page(ci, G.scrap()[index], 400, 121, 72, Color("#fff1cd"))
	if _lamp_on and visit == null:
		for it in hm.items:
			if it.id == "lamp":
				Art.ell(ci, it.x, FY - 110, 91, 105, Color(1.0, 0.9, 0.55, 0.22))
				Art.ell(ci, it.x, FY - 116, 59, 69, Color(1.0, 0.96, 0.7, 0.29))
				Art.ell(ci, it.x, FY + 8, 99, 17, Color(1.0, 0.9, 0.55, 0.18))

	for layer in 3:
		for it in hm.items:
			if G.FURN[it.id].layer == layer:
				Art.draw_furn(ci, it.id, Art.xf(_furn_x(it), FY + (10 if layer == 0 else 0)), _lamp_on and visit == null)

	if place_id == "house1" and not G.save.mimi_cake.is_empty():
		Art.rr(ci, 560, FY - 255, 86, 70, 7, Color("#b46168"))
		Art.rr(ci, 565, FY - 250, 76, 60, 4, Color("#fff5de"))
		PortableProp.draw_cake(ci, Vector2(603, FY - 220), G.save.mimi_cake)


func _draw_over(ci: CanvasItem) -> void:
	var resting := _pet_is_resting()
	if resting or (visit == null and not G.save.home_play.rooms.living.light):
		ci.draw_rect(Rect2(cam, -position.y / scale.y, vw, get_viewport_rect().size.y / scale.y), Color(0.13, 0.11, 0.3, 0.17))
	if resting and pet.asleep:
		Art.txt(ci, "Zzz", pet_x + 33.0, FY - 72.0, 18, Color("#554989"))
	var bed_x := _pet_bed_x()
	if bed_x >= 0.0 and pet.visible and not edit and not G.modal and not fetch.active():
		var bed := _pet_bed_button(bed_x)
		Art.button(ci, {"x": bed.position.x, "y": bed.position.y, "w": bed.size.x, "h": bed.size.y},
			Color("#eee4ff"), "Wake pet" if resting else "Pet bedtime", 16)
	if visit == null and pet.visible:
		PetBowl.draw(ci, _bowl_center(), G.save.pet_bowl_full)
		PetBowl.draw(ci, _bowl_center(true), G.save.pet_water_full, true)
	if visit != null and G.carried_prop(G.save.active) == "cake":
		PortableProp.draw_cake(ci, _prop_spot("cake"), G.portable_item("cake"))
	if visit == null and not edit:
		for id in G.portable_props():
			var spot = _prop_spot(id)
			if spot != null:
				var label = "Put down" if G.portable_item(id).carrier >= 0 else ("Pick up" if absf(spot.x - px) <= PortableProp.REACH else "")
				PortableProp.draw_item(ci, id, spot, label if not G.modal else "")
	if edit:
		for it in G.save.home.items:
			var y = FY - 20.0 + sin(t * 4.0 + it.x) * 3.0
			Art.circ(ci, _furn_x(it), y, 17, Color("#ffd93d"))
			Art.txt(ci, "↔", it.x, y - 1, 20, Color("#444455"))
	var low = G.low_need()
	if low != "" and not edit:
		var y: float = FY - 146.0 - player.jump_height
		Art.circ(ci, px + 44, y, 24, Color.WHITE)
		Art.circ(ci, px + 26, y + 28, 7, Color.WHITE)
		Art.txt(ci, G.NEED_ICON[low], px + 44, y, 24, Color.WHITE)
	if heart_t > 0.0:
		Art.txt(ci, "❤️", pet_x + 20, FY - 80 - (1.2 - heart_t) * 30.0, 30, Color.WHITE)
	if fetch.active() and not G.modal:
		_draw_fetch(ci)
	if visit != null:
		if _share_time >= 0.0:
			_draw_slice(ci)
		if host_say_t > 0.0:
			Art.bubble(ci, host_x, FY - 126.0, host_say)
		else:
			Art.txt(ci, visit.name, host_x, FY - 122.0, 16, Color("#444455"))




func _bowl_center(water := false) -> Vector2:
	return Vector2(420.0 if water else 300.0, FY + 14.0)


func _can_use_bowl() -> bool:
	return visible and _can_play_with_pet() and not fetch.active() and is_same(pet.data, G.my_pet())


func _update_fetch(dt: float) -> void:
	if not is_same(fetch.pet, G.my_pet()):
		cancel_fetch()
		return
	if G.modal:
		return
	var last_x := pet_x
	pet_x = fetch.advance(dt, pet_x, px)
	var dx := pet_x - last_x
	if absf(dx) > 0.01:
		pet_walk += dt * 18.0
		pet.pose(pet_walk, signf(dx))
	else:
		pet.pose(0.0, pet.face)
	if not fetch.active():
		if G.finish_pet_fetch(fetch.pet):
			heart_t = 1.2
			Snd.sfx("good")
			G.say("%s brought back the ball!" % fetch.pet.get("name", "Your pet"))
		cancel_fetch()


func cancel_fetch() -> void:
	if not fetch.pet.is_empty():
		pet_target = pet_x
		pet_wait = 1.0
	fetch.cancel()


func _start_fetch() -> void:
	if not _can_play_with_pet() or fetch.active() or G.my_pet().is_empty():
		return
	target = null
	leaving = false
	heart_t = 0.0
	fetch.start(G.my_pet())


func _throw_fetch_ball(wx: float) -> void:
	var bounds := _prop_bounds()
	fetch.throw_ball(px, clampf(wx, bounds.x, bounds.y))
	Snd.sfx("pop")


func _can_play_with_pet() -> bool:
	return visit == null and pet.visible and not edit and not G.modal and not _pet_is_resting()


func _cancel_fetch_rect() -> Rect2:
	return Rect2(cam + vw * 0.5 - 60.0, FY - 176.0, 120.0, 44.0)


func _prop_bounds() -> Vector2:
	return Vector2(170.0, room_w() - 65.0)


func _prop_spot(id := "teddy"):
	return PortableProp.spot(G.portable_item(id), "home", G.save.active, player.position, face, FY + 36.0, _prop_bounds(), G.save.home.type)


func _handle_prop(id := "") -> void:
	if id == "":
		id = G.nearest_portable_prop("home", px, _prop_bounds())
	if id != "" and G.toggle_portable_prop("home", px, face, _prop_bounds(), id):
		target = null
		leaving = false
		over.queue_redraw()


# --- Drawing ---


func _draw_fetch(ci: CanvasItem) -> void:
	var aiming := fetch.phase == PetFetch.Phase.AIM
	var prompt := "Tap the floor to throw" if aiming else "Watch your pet bring it back!"
	var stop := _cancel_fetch_rect()
	Art.bubble(ci, stop.get_center().x, stop.position.y - 22.0, prompt)
	Art.button(ci, {"x": stop.position.x, "y": stop.position.y, "w": stop.size.x, "h": stop.size.y},
		Color("#def7ee"), "Cancel fetch", 16)
	var ball := Vector2(px + 16.0 * face, FY - 18.0) if aiming else fetch.ball_position(pet_x, FY + 19.0, G.reduced_motion())
	Art.circ(ci, ball.x, ball.y, 10, Color("#a23b4c"))
	Art.circ(ci, ball.x, ball.y - 1.0, 8, Color("#ff8470"))
	Art.circ(ci, ball.x - 3.0, ball.y - 4.0, 2.5, Color("#fff5d6"))
func _open_neighbor_story() -> void:
	if visit != null and not G.modal:
		TownSocial.story(main.ui, G.place(place_id).get("house", ""))


func _update_pet_bowl(dt: float, water: bool) -> void:
	if not _walk_pet_to(_bowl_center(water).x - 35.0, dt):
		pet_meal_t = 0.0
		return
	pet.pose(0.0, 1.0)
	pet_meal_t += dt
	if pet_meal_t >= 0.65 and G.finish_pet_bowl(pet.data, water):
		pet_target = pet_x
		pet_wait = 1.0
		heart_t = 1.2
		Snd.sfx("good")
		var message := "%s had a drink!" if water else "%s finished their food!"
		G.say(message % pet.data.get("name", "Your pet"))


func _walk_pet_to(x: float, dt: float) -> bool:
	var dx := x - pet_x
	if absf(dx) <= 0.01:
		pet.pose(0.0, pet.face)
		return true
	pet_x = move_toward(pet_x, x, 200.0 * dt)
	pet_walk += dt * 11.0
	pet.pose(pet_walk, signf(dx))
	return false


func _pet_bed_x() -> float:
	if visit == null:
		for item in G.save.home.items:
			if item.id == "petbed":
				return float(item.x)
	return -1.0


func _pet_is_resting() -> bool:
	return pet.visible and pet.data.get("asleep", false) == true and _pet_bed_x() >= 0.0


func _pet_bed_button(x: float) -> Rect2:
	return Rect2(x - 58.0, FY - 180.0, 116.0, 44.0)


func _tap_pet_bed(point: Vector2) -> bool:
	if visit != null or not pet.visible or edit or G.modal or fetch.active():
		return false
	var x := _pet_bed_x()
	var cushion := Rect2(x - 55.0, FY - 35.0, 110.0, 43.0)
	if x < 0.0 or not (_pet_bed_button(x).has_point(point) or cushion.has_point(point)):
		return false
	G.set_pet_asleep(pet.data, not _pet_is_resting())
	heart_t = 0.0
	pet_target = pet_x
	pet_wait = 1.0
	Snd.sfx("pop")
	return true


func _hall_door() -> Rect2:
	return Rect2(room_w() - 120, FY - 212, 120, 162)


func _open_rooms() -> bool:
	if visit != null or edit or G.modal or fetch.active():
		return false
	target = null
	leaving = false
	HomeRooms.open(main.ui, "living")
	return true


func _tap_bowl(point: Vector2, water: bool) -> bool:
	if not PetBowl.hit(point, _bowl_center(water)):
		return false
	if G.fill_pet_bowl(water):
		heart_t = 0.0
		Snd.sfx("pop")
	return true

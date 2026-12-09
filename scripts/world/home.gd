extends Node2D
## Inside the player's home: walk around, decorate, play with the pet, sleep.

const Art = preload("res://scripts/draw/art.gd")
const Buildings = preload("res://scripts/draw/buildings.gd")
const Furniture = preload("res://scripts/draw/furniture.gd")
const Canvas = preload("res://scripts/draw/canvas.gd")
const Actor = preload("res://scripts/draw/actor.gd")
const PortableProp = preload("res://scripts/world/portable_prop.gd")
const PetFetch = preload("res://scripts/world/pet_fetch.gd")
const PetBowl = preload("res://scripts/world/pet_bowl.gd")
const HomeRooms = preload("res://scripts/ui/home_rooms.gd")
const TownSocial = preload("res://scripts/ui/town_social.gd")

const FY := 430.0   # floor line

var main
var world: Node2D
var room: Node2D
var over: Node2D
var player: Node2D
var pet: Node2D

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
var redraw_t := 0.0
var visit = null          # the neighbor being visited, or null in your own home
var place_id := "home"    # which building we came in through
var vitems := []
var host: Node2D
var host_x := 0.0
var host_say := ""
var host_say_t := 0.0


func _ready() -> void:
	world = Node2D.new()
	add_child(world)
	room = Canvas.new()
	room.fn = _draw_room
	world.add_child(room)
	pet = Actor.new()
	pet.kind = "pet"
	world.add_child(pet)
	host = Actor.new()
	host.visible = false
	world.add_child(host)
	player = Actor.new()
	world.add_child(player)
	over = Canvas.new()
	over.fn = _draw_over
	world.add_child(over)


func room_w() -> float:
	if visit != null:
		return float(visit.room)
	return float(G.HOMES[G.save.home.type].room)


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
	target = null
	leaving = false
	face = 1.0
	host_say_t = 0.0
	set_edit(false)
	refresh_character()
	vitems = []
	if visit != null:
		for it in visit.items:
			vitems.append({"id": it[0], "x": float(it[1])})
		host.data = visit.char
		host.face = -1.0
		host_x = room_w() - 230.0
		host.position = Vector2(host_x, FY + 30)
		host.refresh()
		pet.data = visit.get("pet", {})
		G.say("🏡 Welcome to %s's house!" % visit.name)
		G.event("visit")
	else:
		pet.data = G.my_pet()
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


func refresh_character() -> void:
	player.data = G.me()
	player.refresh()


func _actions() -> void:
	if visit != null:
		main.ui.set_actions("visit", [
			["👋 Say hi", func(): talk_host()],
			["Story", func(): _open_neighbor_story()],
			["🚪 Town", func(): main.leave_home()],
		])
		return
	main.ui.set_actions("home", [
		["🍳 Kitchen", func(): main.open_kitchen()],
		["🔨 Decorate", func(): set_edit(true)],
		["📒 Scrapbook", func(): main.ui.art_class.scrapbook()],
		["🛏️ Sleep", func(): main.sleep()],
		["🚪 Town", func(): main.leave_home()],
	])


func _open_neighbor_story() -> void:
	if visit != null and not G.modal:
		TownSocial.story(main.ui, G.place(place_id).get("house", ""))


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
		G.say("+10 🪙 from %s" % visit.name)
		Snd.sfx("coin")


func set_edit(on: bool) -> void:
	edit = on
	if on:
		cancel_fetch()
	drag = null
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
	items.append({"id": id, "x": clamp(cam + vw * 0.5, 150.0 + hw, room_w() - 20.0 - hw)})
	_changed()


func _changed() -> void:
	G.save_game()
	room.queue_redraw()


func _process(dt: float) -> void:
	t += dt
	var vs = get_viewport_rect().size
	vw = vs.x
	position.y = vs.y - 540.0
	var rw = room_w()

	var dir = 0
	if not G.modal and not edit:
		dir = G.move
		if dir == 0:
			dir = int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	if dir != 0:
		target = null
		leaving = false
	elif target != null and not G.modal:
		var dx = target - px
		if abs(dx) < 6.0:
			target = null
			if leaving:
				leaving = false
				main.leave_home()
		else:
			dir = int(sign(dx))
	host_say_t = max(0.0, host_say_t - dt)
	if dir != 0:
		px = clamp(px + dir * 270.0 * (0.6 if G.is_worn_out() else 1.0) * dt, 70.0, rw - 50.0)
		face = dir
		walk += dt * 10.0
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
	player.position = Vector2(px, FY + 36)
	player.pose(walk, face)

	var using_bowl: bool = _can_use_bowl() and (G.save.pet_bowl_full or G.save.pet_water_full)
	if not using_bowl:
		pet_meal_t = 0.0
	if pet.visible:
		var in_bed := false
		if fetch.active():
			_update_fetch(dt)
		elif _pet_is_resting():
			var bed_x := _pet_bed_x()
			in_bed = _walk_pet_to(bed_x, dt)
		elif using_bowl:
			_update_pet_bowl(dt, not G.save.pet_bowl_full)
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
				pet_x += sign(dx) * 90.0 * dt
				pet_walk += dt * 11.0
				pet.pose(pet_walk, sign(dx))
		pet.asleep = in_bed
		pet.scale.y = 0.72 if in_bed else 1.0
		pet.position = Vector2(pet_x, FY - 4.0 if in_bed else FY + 26.0)

	redraw_t += dt
	if redraw_t > 1.0:
		redraw_t = 0.0
		room.queue_redraw()
	over.queue_redraw()


func _bowl_center(water := false) -> Vector2:
	return Vector2(420.0 if water else 300.0, FY + 14.0)


func _can_use_bowl() -> bool:
	return visible and _can_play_with_pet() and not fetch.active() and is_same(pet.data, G.my_pet())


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


func _unhandled_input(e: InputEvent) -> void:
	if not visible or G.modal:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var m = world.make_input_local(e).position
		if e.pressed:
			if edit:
				var items = G.save.home.items
				for i in range(items.size() - 1, -1, -1):
					if abs(m.x - items[i].x) < G.FURN[items[i].id].w * 0.5:
						drag = items[i]
						break
			else:
				tap(m.x, m.y)
		elif drag != null:
			drag = null
			G.save_game()
	elif e is InputEventMouseMotion and drag != null:
		var m = world.make_input_local(e).position
		var hw = G.FURN[drag.id].w * 0.5
		drag.x = clamp(m.x, 150.0 + hw, room_w() - 20.0 - hw)
		room.queue_redraw()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E and visit == null and not edit:
		_handle_prop()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_B:
		main.open_pet_grooming()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE and fetch.active():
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
	if _rooms_button().has_point(point) and _open_rooms():
		return
	if fetch.active():
		if _cancel_fetch_rect().has_point(point):
			cancel_fetch()
			return
		if fetch.phase == PetFetch.Phase.AIM and wx >= 140.0:
			if y >= FY - 40.0:
				_throw_fetch_ball(wx)
			return
	elif _can_play_with_pet() and _fetch_button_rect().has_point(point):
		_start_fetch()
		return
	if not fetch.active() and _can_play_with_pet() and _brush_button_rect().has_point(point):
		main.open_pet_grooming()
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
	if wx < 140.0:
		target = 90.0
		leaving = true
		return
	if visit != null and abs(wx - host_x) < 45.0 and y > FY - 130.0:
		talk_host()
		return
	if pet.visible and visit != null and abs(wx - pet_x) < 45.0 and y > FY - 70.0:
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
		return
	target = clamp(wx, 70.0, room_w() - 50.0)
	leaving = false


func _can_play_with_pet() -> bool:
	return visit == null and pet.visible and not edit and not G.modal and not _pet_is_resting()


func _rooms_button() -> Rect2:
	return Rect2(152.0, FY - 244.0, 108.0, 44.0)


func _open_rooms() -> bool:
	if visit != null or edit or G.modal or fetch.active():
		return false
	target = null
	leaving = false
	HomeRooms.open(main.ui)
	return true


func _tap_bowl(point: Vector2, water: bool) -> bool:
	var full: bool = G.save.pet_water_full if water else G.save.pet_bowl_full
	if not PetBowl.hit(point, _bowl_center(water), not full):
		return false
	if G.fill_pet_bowl(water):
		heart_t = 0.0
		Snd.sfx("pop")
	return true


func _brush_button_rect() -> Rect2:
	return Rect2(pet_x - 53.0, FY - 124.0, 106.0, 44.0)


func _fetch_button_rect() -> Rect2:
	var x := pet_x + 60.0
	if x + 88.0 > cam + vw - 12.0:
		x = pet_x - 148.0
	return Rect2(clampf(x, cam + 12.0, cam + vw - 100.0), FY - 124.0, 88.0, 44.0)


func _cancel_fetch_rect() -> Rect2:
	return Rect2(cam + vw * 0.5 - 60.0, FY - 176.0, 120.0, 44.0)


func _prop_bounds() -> Vector2:
	return Vector2(170.0, room_w() - 65.0)


func _prop_spot(id := "teddy"):
	return PortableProp.spot(G.portable_item(id), "home", G.save.active, player.position, face, FY + 36.0, _prop_bounds())


func _handle_prop(id := "") -> void:
	if id == "":
		id = G.nearest_portable_prop("home", px, _prop_bounds())
	if id != "" and G.toggle_portable_prop("home", px, face, _prop_bounds(), id):
		target = null
		leaving = false
		over.queue_redraw()


# --- Drawing ---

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
	Buildings.sign_board(ci, 90, FY - 226, "🚪 Town", 15)

	for layer in 3:
		for it in hm.items:
			if G.FURN[it.id].layer == layer:
				Furniture.draw_furn(ci, it.id, Art.xf(it.x, FY + (10 if layer == 0 else 0)))


func _draw_over(ci: CanvasItem) -> void:
	var resting := _pet_is_resting()
	if resting or (visit == null and not G.save.home_play.rooms.living.light):
		ci.draw_rect(Rect2(cam, -position.y, vw, get_viewport_rect().size.y), Color(0.13, 0.11, 0.3, 0.17))
	if resting and pet.asleep:
		Art.txt(ci, "Zzz", pet_x + 33.0, FY - 72.0, 18, Color("#554989"))
	if visit == null and not edit and not G.modal and not fetch.active():
		var rooms := _rooms_button()
		Art.button(ci, {"x": rooms.position.x, "y": rooms.position.y, "w": rooms.size.x, "h": rooms.size.y},
			Color("#fff5d6"), "Rooms", 16)
	var bed_x := _pet_bed_x()
	if bed_x >= 0.0 and pet.visible and not edit and not G.modal and not fetch.active():
		var bed := _pet_bed_button(bed_x)
		Art.button(ci, {"x": bed.position.x, "y": bed.position.y, "w": bed.size.x, "h": bed.size.y},
			Color("#eee4ff"), "Wake pet" if resting else "Pet bedtime", 16)
	if _can_play_with_pet() and not fetch.active():
		var brush = _brush_button_rect()
		Art.button(ci, {"x": brush.position.x, "y": brush.position.y, "w": brush.size.x, "h": brush.size.y},
			Color("#fff5d6"), "Groom pet", 16)
		var play = _fetch_button_rect()
		Art.button(ci, {"x": play.position.x, "y": play.position.y, "w": play.size.x, "h": play.size.y},
			Color("#def7ee"), "Fetch", 16)
	if visit == null and pet.visible:
		PetBowl.draw(ci, _bowl_center(), G.save.pet_bowl_full, _can_use_bowl() and not G.save.pet_bowl_full)
		PetBowl.draw(ci, _bowl_center(true), G.save.pet_water_full, _can_use_bowl() and not G.save.pet_water_full, true)
	if visit == null and not edit:
		for id in G.portable_props():
			var spot = _prop_spot(id)
			if spot != null:
				var label = "Put down" if G.portable_item(id).carrier >= 0 else ("Pick up" if absf(spot.x - px) <= PortableProp.REACH else "")
				PortableProp.draw_item(ci, id, spot, label if not G.modal else "")
	if edit:
		for it in G.save.home.items:
			var y = FY - 20.0 + sin(t * 4.0 + it.x) * 3.0
			Art.circ(ci, it.x, y, 17, Color("#ffd93d"))
			Art.txt(ci, "↔", it.x, y - 1, 20, Color("#444455"))
	var low = G.low_need()
	if low != "" and not edit:
		Art.circ(ci, px + 44, FY - 146, 24, Color.WHITE)
		Art.circ(ci, px + 26, FY - 118, 7, Color.WHITE)
		Art.txt(ci, G.NEED_ICON[low], px + 44, FY - 146, 24, Color.WHITE)
	if heart_t > 0.0:
		Art.txt(ci, "❤️", pet_x + 20, FY - 80 - (1.2 - heart_t) * 30.0, 30, Color.WHITE)
	if fetch.active() and not G.modal:
		_draw_fetch(ci)
	if visit != null:
		if host_say_t > 0.0:
			Art.bubble(ci, host_x, FY - 126.0, host_say)
		else:
			Art.txt(ci, visit.name, host_x, FY - 122.0, 16, Color("#444455"))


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

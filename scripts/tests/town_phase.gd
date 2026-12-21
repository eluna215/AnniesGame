extends "res://scripts/tests/test_base.gd"


func run(_arg: String) -> void:
	_demo_save()
	var old_path := G.save_path
	G.save_path = "user://flow_town_%s.dat" % Time.get_ticks_usec()
	var legacy := G.save.duplicate(true)
	legacy.erase("town_play")
	legacy.cityLevel = 3
	var dance := G.place("dance")
	var last := G.place("mansion")
	var added_width: float = last.x + last.w * 0.5 - (dance.x + dance.w * 0.5)
	var farm := G.place("farm")
	legacy.portable_prop = {"scene": "city", "carrier": -1, "x": farm.x - added_width}
	var file := FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	G.load_game()
	_check("an older save keeps a street prop by the same venue after Downtown expands", G.save.portable_prop.x == farm.x)
	var before_lots := G.save.duplicate(true)
	before_lots.erase("town_lots")
	before_lots.portable_prop.x -= last.x + last.w * 0.5 - (G.place("daycare").x + G.place("daycare").w * 0.5)
	_check("existing Downtown saves move dropped toys once when the new lots arrive",
		G.use_save(before_lots) and G.save.portable_prop.x == farm.x and G.use_save(G.save) and G.save.portable_prop.x == farm.x)
	G.no_save = false
	main.ui.close()
	main.go("city")
	await _shops()
	await _park_and_farm()
	await _studio_and_daycare()
	await _neighbors()
	G.load_game()
	_check("town activities saved a harvest, collage, loop, and four completed stories", G.save.town_play.harvested == [0, 1, 0]
		and G.save.town_play.collage[0] == 3 and G.save.town_play.notes == [0, 2]
		and G.save.town_play.stories == {"mimi": 2, "otto": 2, "juno": 2, "leo": 2})
	G.no_save = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.save_path))
	G.save_path = old_path
	_demo_save()


func _shops() -> void:
	await _click("More")
	await _click("High Scores")
	_check("More reaches school scores", main.ui._screen == "scores_school")
	await _click("Back")
	_check("scores return to the shortcuts", main.ui._screen == "more" and _find_btn(main.ui.modal, "How to play") != null)
	main.ui.close()
	main.ui.map_screen()
	await _wait(0.12)
	var mapped := true
	for name in ["Bakery", "Grocery", "Salon", "Music Studio", "Daycare"]:
		mapped = mapped and _find_btn(main.ui.modal, name) != null
	var previous_mode: String = G.save.play_mode
	G.save.play_mode = "relaxed"
	var before: float = main.city.px
	var district: int = G.save.cityLevel
	var coins: int = G.save.coins
	main.ui.map_screen()
	await _wait(0.15)
	await _click("Peek inside")
	await _click("Next stop")
	_check("a Relaxed postcard tour leaves the street, coins and gates alone", main.ui._screen == "town_preview"
		and main.city.px == before and G.save.cityLevel == district and G.save.coins == coins)
	await _click("Back to map")
	G.save.play_mode = previous_mode
	main.ui.map_screen()
	await _wait(0.15)
	await _click("Bakery row")
	_check("the Bakery shortcut highlights its map location", main.ui._map_focus == "bakery")
	await _click("Walk here")
	await _click("Bakery")
	await _wait(0.55)
	_check("Walk here gives the outside option", not G.modal and main.scene == "city" and absf(main.city.px - G.place("bakery").x) < 5.0)
	main.ui.map_screen()
	await _wait(0.15)
	await _click("Back to Bakery")
	await _wait(0.65)
	var bakery: Dictionary = G.place("bakery")
	_check("new town interiors appear on the map and Bakery travel moves to its door", mapped and absf(main.city.px - bakery.x) < 5.0)
	_check("Bakery offers recipe orders",main.ui._screen=="venue_bakery" and _find_btn(main.ui.modal,"Pastry chef")!=null)
	await _click("Decorate cakes")
	await _click("Back to street")
	# A passerby can briefly be exactly in front of the player and the door.
	var neighbor = main.city.npcs[0].a
	var original: Vector2 = neighbor.position
	neighbor.position.x = bakery.x
	await _click_at(main.city.world.get_global_transform_with_canvas() * Vector2(bakery.x, G.GY - 90.0))
	neighbor.position = original
	await _wait(0.15)
	_check("the street entrance opens the Bakery",main.ui._screen=="venue_bakery")
	await _click("Decorate cakes")
	await _click("Berry frosting")
	await _click("Add stars")
	await _click("Put in display")
	await _click("Box for customer")
	_check("bakery cakes can be frosted, displayed, and boxed", _has_label("The customer has their cake"))
	await _click("Back to street")
	_check("leaving the Bakery returns to its street", not G.modal and main.scene == "city" and absf(main.city.px - bakery.x) < 5.0)
	await _open_place("bakery")
	await _click("Vanilla frosting")
	await _click("Add berries")
	await _click("Undo")
	var board := main.ui.modal.find_child("CakeBoard", true, false) as Control
	if board == null:
		_check("decorating counter opens", false)
		return
	var origin := board.get_global_transform_with_canvas()
	await _click_at(origin * Vector2(45, 70))
	await _click_at(origin * Vector2(210, 68))
	await _click_at(origin * Vector2(376, 120))
	await _click_at(origin * Vector2(162, 68))
	await _click("Put in display")
	G.save.portable_prop.carrier = G.save.active
	await _click("Take to Mimi")
	_check("full hands never overwrite a toy or create a cake", G.portable_item("cake").is_empty() and _has_label("Put down your toy"))
	G.save.portable_prop.carrier = -1
	await _click("Take to Mimi")
	G.load_game()
	_check("a carried cake keeps its flavor and the chosen topping after reload", G.carried_prop(G.save.active) == "cake" and G.portable_item("cake").get("toppings") == ["Stars"])
	_check("custom cream and a star keep the chosen coordinates", G.portable_item("cake").get("marks", []) == [["Cream", 0, 0], ["Stars", -24, 0]])
	var saved_cake_game := G.save.duplicate(true)
	var dropped := G.toggle_portable_prop("home", 220, 1, Vector2(20, 800), "cake")
	G.save.homes.cottage = true
	G.select_home("cottage")
	G.save.active = 1
	await _open_place("bakery", 0.35)
	await _click("Pick up earlier cake")
	_check("another character can recover a dropped cake from another house", dropped and G.carried_prop(1) == "cake" and G.portable_item("cake").get("marks") == saved_cake_game.extra_props.cake.get("marks"))
	G.use_save(saved_cake_game)
	var held: Dictionary = G.portable_item("cake").duplicate(true)
	await _open_place("bakery")
	await _click("Berry frosting")
	await _click("Add berries")
	await _click("Put in display")
	await _click("Find my cake")
	_check("another cake cannot replace the one already being carried", G.portable_item("cake") == held and G.modal)
	await _open_place("house1", 0.65)
	await _click("Give cake")
	await _wait(1.4)
	_check("Mimi shares the slice and Snowball comes closer", main.home._share_time >= 1.0 and absf(main.home.pet_x - main.home.px) < 125)
	G.load_game()
	_check("Mimi keeps the original decorations", G.save.mimi_cake.get("marks", []) == held.get("marks", []))
	_check("Mimi keeps one recipe and returns the player's hands free", G.portable_item("cake").is_empty() and G.save.mimi_cake.get("frosting") == "Vanilla" and G.save.mimi_cake.get("toppings") == ["Stars"])
	main.ui.scrapbook()
	await _wait(0.2)
	await _click("Mimi’s cake")
	_check("the scrapbook keeps Mimi's thank you note", _has_label("Thank you for the vanilla cake"))
	await _open_place("grocery")
	var aisle = main.ui.modal.find_child("GroceryAisle", true, false)
	if not aisle:
		_check("Grocery enters the aisle", false)
		return
	var market: Transform2D = aisle.get_global_transform_with_canvas()
	await _drag_in_market(market, Vector2(67, 140), Vector2(234, 330))
	await _drag_in_market(market, Vector2(234, 340), Vector2(412, 340))
	await _wait(0.29)
	_check("dragging the cart keeps the apple", aisle.get_parent().cart == 412 and aisle.get_parent().items == [0])
	await _click_at(market * Vector2(263, 148))
	await _click_at(market * Vector2(685, 170))
	var weighed := _has_label("180 g of produce")
	await _click_at(market * Vector2(785, 170))
	await _click_at(market * Vector2(890, 170))
	_check("grocery cart carries items across aisles and checks out with a scale, scanner, and bag", weighed and _has_label("Groceries packed!"))
	var current: Dictionary = G.me().duplicate(true)
	await _open_place("salon")
	await _click("Next hairstyle")
	await _click("Next color")
	await _click("Wash hair")
	await _click("Dry hair")
	var dried := _has_label("All dry!")
	await _click("Restore saved look")
	await _click("Keep look")
	_check("salon washes and dries hair and restores the saved appearance", dried and G.me() == current)
	await _click("Next hairstyle")
	await _click("Keep look")
	G.load_game()
	_check("a kept salon hairstyle survives reloading", G.me().hair != current.hair and G.me().hairColor == current.hairColor)


func _park_and_farm() -> void:
	await _open_place("park")
	var park = main.ui.modal.find_child("Playground",true,false)
	_check("the park opens straight onto the playground",park != null and _find_btn(main.ui.modal,"Swing") == null)
	for id in ["swing","slide","sand","bubbles"]:
		var target: Vector2 = park.anchors[id] - Vector2(0,45)
		await _click_at(park.board.get_global_transform_with_canvas()*target)
		for i in 95:
			if park.active == id: break
			park._process(1.0/60)
		_check("walking up to the "+id+" starts play",park.active == id)
		if id == "sand": _check("digging builds a tower", park.castles == 1)
		if id == "bubbles":
			var bubble = park.bubbles[0]
			await _click_at(park.board.get_global_transform_with_canvas()*bubble.p)
			_check("a bubble can be popped by touch", bubble.pop >= 0)
		for i in 270: park._process(1.0/60)
	await _click("Park games")
	_check("the playground returns to the existing park games",_find_btn(main.ui.modal,"Scavenger hunt") != null)
	await _click("Playground")
	_check("returning starts with a fresh playground",main.ui._screen == "town_playground")
	await _open_place("farm")
	var old_farm := _find_btn(main.ui.modal, "pick the veggies") != null
	await _click("Farm Garden")
	await _click("Plot 2")
	await _click("Plant carrot")
	await _click("Water plant")
	main.ui.close()
	G.load_game()
	_check("the farm keeps the existing game and reloads planted crops without wilting", old_farm
		and G.save.town_play.garden[1] == {"crop": 1, "stage": 2} and G.save.town_play.garden[0].stage == 0)
	await _open_place("farm")
	await _click("Farm Garden")
	await _click("Plot 2")
	await _click("Water plant")
	await _click("Harvest carrot")
	_check("watering and harvesting grows a crop and clears its plot", G.save.town_play.garden[1].stage == 0
		and G.save.town_play.harvested[1] == 1)


func _studio_and_daycare() -> void:
	await _open_place("studio")
	var paper := main.ui.modal.find_child("CollageBoard",true,false) as Control
	var stamp := _find_btn(main.ui.modal,"Flower") as Button
	if paper and stamp:
		var from := stamp.get_global_rect().get_center()
		var to := paper.get_global_transform_with_canvas() * Vector2(209,125)
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = true
		mouse.position = from
		var move := InputEventMouseMotion.new()
		move.position = to
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.position = to
		for event in [mouse,move,release]:
			get_viewport().push_input(event,true)
			await get_tree().process_frame
	_check("dragging the illustrated flower stamps the chosen square",G.save.town_play.collage[4]==2)
	await _click("Heart")
	var board = main.ui.modal.find_child("CollageBoard", true, false)
	if board != null:
		for pressed in [true, false]:
			var tap := InputEventScreenTouch.new()
			tap.pressed = pressed
			tap.position = board.get_global_transform_with_canvas() * Vector2(114, 50)
			get_viewport().push_input(tap, true)
			await get_tree().process_frame
	_check("a touch tap places a stamp directly on the collage board", G.save.town_play.collage[0] == 3)
	await _click("Music Studio")
	await _click("Loop recorder")
	await _click("Record")
	await _click_at(main.ui.modal.find_child("Activity", true, false).get_global_transform_with_canvas() * Vector2(92, 66))
	await _click("High note")
	await _click("Finish recording")
	await _click("Play loop")
	await _wait(0.42)
	var played := _has_label("Playing loop")
	await _click("Stop loop")
	_check("the studio saves stamps and records, plays, and stops a music loop", played and _has_label("Loop stopped")
		and G.save.town_play.collage[0] == 3 and G.save.town_play.notes == [0, 2])
	await _open_place("daycare")
	await _wait(0.2)
	var room = main.ui.modal.find_child("DaycarePlayroom", true, false)
	_check("Daycare opens a free-play room", room != null)
	if room == null:
		return
	var from: Vector2 = room.get_global_transform_with_canvas() * room.positions[0]
	var to: Vector2 = room.get_global_transform_with_canvas() * (room.positions[1] - Vector2(0, 36))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = from
	press.pressed = true
	get_viewport().push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.position = to
	get_viewport().push_input(motion, true)
	var release: InputEventMouseButton = press.duplicate()
	release.position = to
	release.pressed = false
	get_viewport().push_input(release, true)
	await get_tree().process_frame
	_check("dragging a block onto another stacks it", room.positions[0].is_equal_approx(room.positions[1] - Vector2(0, 36)))
	press.position = room.get_global_transform_with_canvas() * room.positions[4]
	get_viewport().push_input(press, true)
	release.position = room.get_global_transform_with_canvas() * (room.positions[0] - Vector2(0, 36))
	get_viewport().push_input(release, true)
	await get_tree().process_frame
	var train: Vector2 = room.positions[5]
	var saved: Array = G.save.town_play.daycare.duplicate(true)
	await _click_at(room.get_global_transform_with_canvas() * train)
	await _wait(0.7)
	_check("the toy train crosses the raised bridge", room._ride != null and room._train_at.y < room.positions[4].y)
	await _wait(0.8)
	_check("the ride keeps the saved playroom intact", room._ride == null and room.positions[5] == train and G.save.town_play.daycare == saved)
	var start := InputEventScreenTouch.new()
	start.index = 1
	start.pressed = true
	start.position = room.get_global_transform_with_canvas() * room.positions[7]
	get_viewport().push_input(start, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = room.get_global_transform_with_canvas() * Vector2(656, 229)
	get_viewport().push_input(drag, true)
	var end: InputEventScreenTouch = start.duplicate()
	end.pressed = false
	end.position = drag.position
	get_viewport().push_input(end, true)
	await get_tree().process_frame
	_check("touch can move a toy and let it settle on the floor", room.positions[7].is_equal_approx(Vector2(656, 284)))
	await _click("Back to street")
	G.load_game()
	await _open_place("daycare")
	room = main.ui.modal.find_child("DaycarePlayroom", true, false)
	_check("blocks and toys keep their positions after reloading", room != null and is_equal_approx(room.positions[0].x, 226) and is_equal_approx(room.positions[7].x, 656))
	await _wait(0.2)
	await _click("Tidy up")
	_check("tidying clears the saved layout and puts toys back", G.save.town_play.daycare.is_empty() and room.positions[0].x == 170)
	await _click("Undo tidy")
	_check("undo tidy restores the saved tower and toy positions", is_equal_approx(room.positions[0].x, 226) and is_equal_approx(room.positions[7].x, 656) and G.save.town_play.daycare.size() == 8)


func _neighbors() -> void:
	var searches := {"house1": ["window", "flowers"], "house2": ["couch", "hat"],
		"house3": ["bookshelf", "bookmark"], "house4": ["fridge", "postcard"]}
	for place in searches:
		await _open_place(place, 0.65)
		await _click("Story")
		await _click("Check %s" % searches[place][0])
		if place == "house1":
			main.ui.close()
			G.load_game()
			_check("a found neighbor story item survives reloading before delivery", G.save.town_play.stories.get("mimi") == 1)
			await _click("Story")
		await _click("Give %s" % searches[place][1])
		await _click("Back to visit")
		_check("the %s story returns to its neighbor visit" % place, main.scene == "home" and not G.modal and main.home.place_id == place)


func _drag_in_market(transform: Transform2D, start: Vector2, end: Vector2) -> void:
	var press := InputEventScreenTouch.new()
	press.position = transform * start
	press.pressed = true
	var drag := InputEventScreenDrag.new()
	drag.position = transform * end
	var release := InputEventScreenTouch.new()
	release.position = drag.position
	for event in [press, drag, release]:
		get_viewport().push_input(event, true)
		await get_tree().process_frame


func _open_place(id: String, delay := 0.1) -> void:
	main.ui.close()
	if main.scene != "city":
		main.go("city")
	main.open_place(G.place(id))
	await _wait(delay)
	var rooms := {"bakery":"Decorate cakes","grocery":"Shopping cart","salon":"My hairstyle","studio":"Collage","daycare":"Toy room"}
	if rooms.has(id):
		await _click(rooms[id])
		await _wait(.12)


func _has_label(fragment: String) -> bool:
	for label in main.ui.modal.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and fragment in label.text:
			return true
	return false

extends "res://scripts/tests/test_base.gd"
## Plays through the whole game by itself and prints a line for every check:
##   godot --path . -- --flow
## "FLOW ok" lines are checks that passed, "FLOW FAIL" lines need looking at.

func run(arg: String) -> void:
	if arg == "--flow=saves":
		await _flow_save_tools()
		print("FLOW DONE")
		main.quit_game(1 if failures > 0 else 0)
	elif arg == "--flow=tasks":
		await _flow_tasks()
		print("FLOW DONE")
		main.quit_game(1 if failures > 0 else 0)
	elif arg == "--flow=activities":
		await _flow_activities()
		print("FLOW DONE")
		main.quit_game(1 if failures > 0 else 0)
	elif arg == "--flow=outings":
		await _flow_outings()
		print("FLOW DONE")
		main.quit_game(1 if failures > 0 else 0)
	elif arg == "--flow=welcome":
		await _flow_mall_intro()
		await _flow_town_phase()
		print("FLOW DONE")
		main.quit_game(1 if failures > 0 else 0)
	elif arg == "--flow=piano":
		await _flow_piano()
		print("FLOW DONE")
		main.quit_game(1 if failures > 0 else 0)
	elif arg == "--flow=features":
		_demo_save()
		await _flow_settings()
		await _flow_kitchen()
		await _flow_character_tray()
		await _flow_portable_prop()
		await _flow_pet_brushing()
		await _flow_pet_bathing()
		await _flow_pet_fetch()
		await _flow_pet_feeding()
		await _flow_pet_water_and_bedtime()
		await _flow_home_phases()
		await _flow_town_phase()
		await _flow_outings()
		await _flow_multiple_homes()
		await _flow_save_tools()
		print("FLOW DONE")
		main.quit_game(1 if failures > 0 else 0)
	else:
		_flow()


## The whole play-through, from making a character to the last mini game.
func _flow() -> void:
	await _flow_mall_intro()
	_demo_save()
	main.go("title")
	main.ui.title_screen()
	G.save.pets.clear()
	G.save.coins = 100
	G.save.furn = {"bed": true, "lamp": true}
	G.save.home.items = [{"id": "bed", "x": 360.0}]
	G.save["goals"] = {"day": G.save.day, "list": []}   # no surprise goal rewards while counting coins
	G.save["bug"] = {"day": 99999, "x": -9999.0, "y": 0.0, "found": true}   # no caterpillar until we test it
	await _wait(0.3)
	_check("title is showing", G.modal and main.scene == "title")
	await _click("Play")
	_check("character list opened", G.modal and main.ui._screen == "chars")
	await _click("▶ Play")
	_check("returning players go straight to the city", main.scene == "city" and not G.modal)
	_check("only the Downtown tiny door is available before unlocking districts", main.city._tiny_doors.downtown.visible and not main.city._tiny_doors.uptown.visible and not main.city._tiny_doors.seaside.visible and not G.collect_door_sticker("seaside"))

	var x0 = main.city.px
	var pr = InputEventMouseButton.new()
	pr.button_index = MOUSE_BUTTON_LEFT
	pr.pressed = true
	pr.position = main.ui.btn_r.get_global_rect().get_center()
	get_viewport().push_input(pr, true)
	var jump_touch := InputEventScreenTouch.new()
	jump_touch.index = 1
	jump_touch.pressed = true
	jump_touch.position = main.ui.btn_jump.get_global_rect().get_center()
	get_viewport().push_input(jump_touch, true)
	await _wait(0.19)
	_check("a second finger can jump while the right arrow is held", main.city.player.jump_height > 20.0 and G.move == 1 and main.city.px > x0)
	jump_touch.pressed = false
	get_viewport().push_input(jump_touch, true)
	await _wait(0.31)
	var rl = pr.duplicate()
	rl.pressed = false
	get_viewport().push_input(rl, true)
	await _wait(0.1)
	_check("holding the arrow walks right (%d px)" % int(main.city.px - x0), main.city.px > x0 + 60.0 and G.move == 0)
	await _wait(0.09)
	_check("landing returns the player to street level", is_zero_approx(main.city.player.jump_height))

	var b = G.place("school")
	main.city.px = b.x - 13.0
	main.city.tap(b.x, 250.0)
	main.city._process(0.1)
	main.city._process(0.1)
	_check("a tap reaches its door even when a frame takes 100 ms", G.modal and is_equal_approx(main.city.px, b.x))
	main.ui.close()
	_check("the street action names School", _find_btn(main.ui.actions, "Go to School") != null)
	var jump_key := InputEventKey.new()
	jump_key.keycode = KEY_UP
	jump_key.pressed = true
	get_viewport().push_input(jump_key, true)
	await _wait(0.18)
	_check("keyboard Up jumps without opening a nearby door", main.city.player.jump_height > 20.0 and not G.modal)
	main.city.px = b.x - 380.0
	await _wait(0.1)
	await _click_at(Vector2(b.x - main.city.cam, 250.0 + main.city.position.y))   # above head height, so no passer-by is in the way
	await _wait(2.5)
	_check("tapping the school walks there and opens it", G.modal and abs(main.city.px - b.x) < 8.0)
	_check("School offers three activities before asking difficulty", _find_btn(main.ui.modal, "Lessons") != null and _find_btn(main.ui.modal, "Music Class") != null and _find_btn(main.ui.modal, "Art Class") != null)
	await _click("Lessons")
	_check("Lessons asks for a difficulty", _find_btn(main.ui.modal, "Easy") != null and _find_btn(main.ui.modal, "Numbers") == null)
	await _click("Medium")
	_check("picking Medium shows the three subjects", G.school_level() == "medium" and _find_btn(main.ui.modal, "Count the dots") != null)
	await _click("Hard")
	_check("Hard gives different questions", _find_btn(main.ui.modal, "Add and take away") != null and _find_btn(main.ui.modal, "Spell the whole word") != null)
	await _click("Easy")
	_check("Easy offers learning and tracing", _find_btn(main.ui.modal, "Learn and trace 1 to 9") != null)
	await _click("Numbers")
	await _click("Start")
	_check("easy numbers is a tracing lesson with no clock", main.scene == "mini" and main.mini.gid == "trace_num" and main.mini.game.no_timer)
	await _wait(0.2)
	var tg = main.mini.game
	for item in 5:
		for s in tg.strokes.size():
			var pts: Array = tg.strokes[s]
			var dn0 = InputEventMouseButton.new()
			dn0.button_index = MOUSE_BUTTON_LEFT
			dn0.pressed = true
			dn0.position = tg.sp(pts[0]) + Vector2(0, main.mini.position.y)
			get_viewport().push_input(dn0, true)
			for k in range(0, pts.size(), 2):
				var mm = InputEventMouseMotion.new()
				mm.position = tg.sp(pts[k]) + Vector2(0, main.mini.position.y)
				get_viewport().push_input(mm, true)
			var last = InputEventMouseMotion.new()
			last.position = tg.sp(pts[pts.size() - 1]) + Vector2(0, main.mini.position.y)
			get_viewport().push_input(last, true)
			var up0 = dn0.duplicate()
			up0.pressed = false
			get_viewport().push_input(up0, true)
			await get_tree().process_frame
		if item == 0:
			_check("tracing every stroke of a number earns a star", tg.score == 1)
		await _wait(1.5)
	_check("the lesson ends after 5 numbers (score %d)" % tg.score, main.mini.done and tg.score == 7)
	await _click("Done")
	main.ui.place_menu(G.place("school"))
	await _wait(0.1)
	await _click("Lessons")
	await _click("Medium")
	await _click("Numbers")
	await _click("Start")
	_check("mini game started", main.scene == "mini" and not G.modal)
	await _wait(0.2)
	for i in 4:
		var r = main.mini.game.cards()[main.mini.game.answer]
		await _click_at(Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5 + main.mini.position.y))
		await _wait(0.6)
	_check("counting: 4 right cards scored 4", main.mini.game.score == 4)
	var t0 = main.mini.game.time
	var wr = main.mini.game.cards()[(main.mini.game.answer + 1) % 3]
	await _click_at(Vector2(wr.x + wr.w * 0.5, wr.y + wr.h * 0.5 + main.mini.position.y))
	_check("counting: a wrong card costs time", main.mini.game.time < t0 - 3.5 and main.mini.game.score == 4)
	var c0 = G.save.coins
	main.mini.finish()
	await _wait(0.2)
	_check("coins paid out (+%d)" % (G.save.coins - c0), G.save.coins == c0 + 16)
	await _click("Done")
	_check("back in the city", main.scene == "city" and not G.modal)
	_check("needs go down over time", G.need("fun") < 80.0 and G.need("food") < 80.0)

	main.ui.place_menu(G.place("school"))
	await _wait(0.1)
	await _click("Lessons")
	_check("school has no jobs, only class and homework", _find_btn(main.ui.modal, "teacher") == null and _find_btn(main.ui.modal, "homework") != null)
	main.ui.place_menu(G.place("dance"))
	await _wait(0.1)
	_check("dance floor is closed in the daytime", _find_btn(main.ui.modal, "Dance party") == null)
	main.open_place(G.place("jobs"))
	await _wait(0.1)
	_check("the Job Center has six available roles and no locked uniforms",
		main.ui.modal.find_child("ActivityRoom",true,false).objects.size() == 6 and _find_btn(main.ui.modal,"Doctor") == null)
	await _click("Teacher")
	await _click("Start")
	_check("Job Center starts the teacher job", main.scene == "mini" and main.mini.gid == "teacher")
	_check("the job uniform is worn during the job", main.mini.player != null and main.mini.player.look.hat == "teacher" and main.mini.player.look.top == "jacket")
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")
	_check("normal clothes come back after the job", G.me().hat == "bow" and G.in_uniform("balloons") == G.me())

	# bank teller: count out the right number of coins
	main.open_place(G.place("jobs"))
	await _wait(0.1)
	await _click("Bank teller")
	_check("a job with two tasks asks which one to do", _find_btn(main.ui.modal, "Coin Sorting") != null)
	await _click("Bank Teller")
	await _click("Start")
	_check("Job Center starts the bank teller job", main.scene == "mini" and main.mini.gid == "bank")
	await _wait(0.6)
	var bw: int = main.mini.game.want
	var cb = main.mini.game.buttons()[0]
	for i in bw:
		await _click_at(Vector2(cb.x + 50.0, cb.y + 50.0 + main.mini.position.y))
	_check("bank: counting out %d coins serves the customer" % bw, main.mini.game.score == 1 and main.mini.game.state == "happy")
	await _wait(1.6)
	t0 = main.mini.game.time
	cb = main.mini.game.buttons()[3]
	for i in 3:
		await _click_at(Vector2(cb.x + 50.0, cb.y + 50.0 + main.mini.position.y))
	_check("bank: giving too many coins costs time", main.mini.game.time < t0 - 2.5 and main.mini.game.score == 1)
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")

	# race track
	main.open_place(G.place("track"))
	await _wait(0.1)
	await _click("Start a race")
	await _click("Start")
	_check("race started at the race track", main.scene == "mini" and main.mini.gid == "race")
	await _wait(2.8)
	await _click_at(Vector2(500.0, main.mini.game.LANE_Y[0] + main.mini.position.y))
	await _wait(0.5)
	_check("race: tapping a lane steers the kart and it drives", main.mini.game.lane == 0 and abs(main.mini.game.y - main.mini.game.LANE_Y[0]) < 2.0 and main.mini.game.dist > 20.0)
	main.mini.game.objs.clear()
	main.mini.game.dist = main.mini.game.LEN - 60.0
	await _wait(2.6)
	_check("race: crossing the line first wins the bonus (score %d)" % main.mini.game.score, main.mini.done and main.mini.game.place == 1 and main.mini.game.score >= 10)
	await _click("Done")

	# the daily caterpillar
	G.save.erase("bug")
	await _wait(0.7)
	_check("a caterpillar comes out and hides in the open part of town", G.bug_hiding() and G.save.bug.x < G.max_x())
	c0 = G.save.coins
	main.city.px = clamp(G.save.bug.x, 60.0, G.max_x())
	await _wait(0.2)
	await _click_at(Vector2(G.save.bug.x - main.city.cam, G.save.bug.y - 8.0 + main.city.position.y))
	_check("tapping the caterpillar pays coins", G.save.bug.found and G.save.coins == c0 + G.BUG_REWARD)
	G.save.day += 1
	await _wait(0.7)
	_check("a new caterpillar comes out the next day", G.bug_hiding() and G.save.bug.day == G.save.day)
	G.save["bug"] = {"day": 99999, "x": -9999.0, "y": 0.0, "found": true}
	G.save["goals"] = {"day": G.save.day, "list": []}

	# mail match: the stamps are hidden after a first look; clear all 8 tiles
	main.start_game("mail")
	await _wait(0.2)
	_check("mail match: every stamp shows for a first look", main.mini.game.face_up(0) and main.mini.game.face_up(7))
	t0 = main.mini.game.time
	var wrong_i = (main.mini.game.target + 1) % 8
	var wt = main.mini.game.rect(wrong_i)
	await _click_at(Vector2(wt.x + 50.0, wt.y + 50.0 + main.mini.position.y))
	_check("mail match: a wrong tile costs time and shows what it hides", main.mini.game.time < t0 - 2.5 and main.mini.game.face_up(wrong_i))
	await _wait(1.5)
	_check("mail match: then the stamps are hidden", not main.mini.game.face_up(wrong_i) and not main.mini.game.face_up(main.mini.game.target))
	for i in 8:
		if main.mini.done:
			break
		var mr = main.mini.game.rect(main.mini.game.target)
		await _click_at(Vector2(mr.x + 50.0, mr.y + 50.0 + main.mini.position.y))
	await _wait(0.2)
	_check("mail match: ends when no tiles are left (score %d)" % main.mini.game.score, main.mini.done and main.mini.game.score == 11)
	await _click("Done")

	# diner: make one dish from its ingredients, then let the next customer leave angry
	main.start_game("chef")
	await _wait(0.6)
	var all_there = true
	for f in main.mini.game.want:
		all_there = all_there and main.mini.game.tray.has(f)
	_check("diner: everything the dish needs is on the counter (%s)" % main.mini.game.dish.name, all_there and main.mini.game.tray.size() == 6)
	var pat0 = main.mini.game.patience
	var extra_i = 0
	while main.mini.game.want.has(main.mini.game.tray[extra_i]):
		extra_i += 1
	var xb = main.mini.game.buttons()[extra_i]
	await _click_at(Vector2(xb.x + 50.0, xb.y + 50.0 + main.mini.position.y))
	await _wait(1.15)
	_check("diner: a wrong ingredient upsets the customer a little", main.mini.game.patience < pat0 - 0.15 and main.mini.game.served.is_empty())
	await _cook_order()
	_check("diner: serving the order makes the customer happy", main.mini.game.score == 1 and main.mini.game.state == "happy")
	await _wait(1.5)
	_check("a second course keeps the same table",main.mini.game.line[0].course==1 and main.mini.game.line.size()==11)
	main.mini.game.patience = 0.02
	await _wait(2.2)
	_check("diner: another guest can still order after someone leaves",main.mini.game.ticket==3 and main.mini.game.score==1)
	await _end_game()

	main.ui.place_menu(G.place("cafe"))
	await _wait(0.1)
	G.save.needs.food = 30.0
	c0 = G.save.coins
	await _click("Eat a meal")
	_check("eating a meal fills the food meter", G.need("food") > 99.0 and G.save.coins == c0 - G.MEAL_COST)

	var meal = main.ui.modal.find_child("ActivityRoom",true,false)
	_check("the character eats before leaving the restaurant", is_instance_valid(meal) and meal._eating > 0)
	await _wait(1.7)
	_check("meal ends on the street without another charge", not G.modal and G.save.coins == c0 - G.MEAL_COST)
	var n = main.city.npcs[0]
	c0 = G.save.coins
	main.city.px = n.x + 300.0
	await _wait(0.1)
	# A walking neighbor can pass in front of a tiny door. Tap the face
	# above the door, using the same shifted position as the street art.
	await _click_at(n.a.to_global(Vector2(0, -115)))
	_check("tapping an NPC makes them talk and gift a coin", n.say_t > 0.0 and G.save.coins == c0 + 5)
	var street_gifts: Array[Node] = main.ui._gifts.get_children()
	_check("a street gift reveals the giver and five coins", street_gifts.size() == 1 and street_gifts[0].giver_name == n.name and street_gifts[0].coins == 5)
	main.city.talk(n)
	_check("greeting the same giver again does not duplicate the gift", G.save.coins == c0 + 5 and main.ui._gifts.get_child_count() == 1)

	main.open_place(G.place("mall"))
	await _wait(0.8)
	_check("went inside the mall", main.scene == "mall")
	await _click_at(Vector2(main.mall.SPOTS[3].x - main.mall.cam, 300.0 + main.mall.position.y))
	await _wait(4.5)
	_check("tapping the Pet Adoption walks there and opens it", G.modal and abs(main.mall.px - main.mall.SPOTS[3].x) < 8.0)
	await _click("Free!")
	await _wait(.15)
	c0 = G.save.coins
	var visit = main.ui.modal.find_child("ActivityRoom",true,false)
	await _click("Wheel")
	visit._adopt()
	_check("a skipped pet task cannot complete an adoption", visit.step == 0 and G.save.pets.is_empty())
	for key in ["Nest","Seeds","Wheel"]:
		await _click(key)
		await _wait(1.2)
	await _click("Adopt for free")
	await _wait(.2)
	_check("adopted a first pet for free", G.save.pets.size() == 1 and G.save.coins == c0)
	await _click("Bow")
	_check("pet accessory changed", G.save.pets[0].acc == "bow")
	c0 = G.save.coins
	await _click("Scarf")
	_check("bought a pet scarf", G.save.pets[0].acc == "scarf" and G.save.coins == c0 - 20)
	await _click("Spots")
	_check("pet spots toggle", G.save.pets[0].get("spots", false))
	G.save.pets[0].happy = 50
	await _click("treat")
	_check("pet treat makes the pet happier", G.save.pets[0].happy == 65)
	await _click("✖")
	_check("Pet Adoption closed", not G.modal)

	main.mall.open_spot(main.mall.SPOTS[1])
	await _wait(0.2)
	c0 = G.save.coins
	var fitting = main.ui.modal.find_child("Try_flower", true, false)
	var previous_hat = G.me().hat
	if fitting != null:
		await _click_at(fitting.get_global_rect().get_center())
	_check("trying an item in the mirror leaves coins and the worn outfit alone",
		fitting != null and G.me().hat == previous_hat and G.save.coins == c0)
	await _click("🪙 30")
	_check("bought and wore the flower clip", G.me().hat == "flower" and G.save.coins == c0 - 30)
	await _click("Take off")
	_check("took it off", G.me().hat == "none")
	await _click("Extras")
	await _wait(0.1)
	c0 = G.save.coins
	await _click("🪙 25")
	_check("bought and wore the balloon from the Extras tab", G.me().get("acc", "") == "balloon" and G.save.coins == c0 - 25)
	await _click("✖")

	main.mall.open_spot(main.mall.SPOTS[2])
	await _wait(0.2)
	await _click("🪙 25")
	_check("bought a plant", G.save.furn.has("plant"))
	await _click("Homes")
	await _wait(0.1)
	await _click("Buy for 400 coins")
	_check("cannot afford the cottage yet", G.save.home.type == "apartment")
	await _click("✖")

	main.mall.open_spot(main.mall.SPOTS[4])
	await _wait(0.2)
	G.save.needs.food = 30.0
	c0 = G.save.coins
	await _click("Apple")
	_check("vending machine apple feeds the character", abs(G.need("food") - 50.0) < 1.0 and G.save.coins == c0 - 5)
	await _click("✖")
	main.mall.open_spot(main.mall.SPOTS[5])
	await _wait(0.2)
	G.save.needs.fun = 40.0
	var fun0 = G.need("fun")
	var mx = main.mall.px
	await _click("Balloon")
	await _click("Start")
	_check("arcade game started", main.scene == "mini" and main.mini.gid == "balloons")
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")
	_check("arcade is fun and returns to the same spot in the mall", main.scene == "mall" and G.need("fun") > fun0 + 20.0 and abs(main.mall.px - mx) < 1.0)
	main.mall.px = main.mall.W-72
	G.move = 1
	await _wait(.18)
	G.move = 0
	await _wait(.8)
	_check("the far end of the mall leads back to the street", main.scene == "city" and abs(main.city.px - G.place("mall").x) < 5.0)

	main.open_place(G.place("home"))
	await _wait(0.8)
	_check("went inside home, where the scrapbook is", main.scene == "home" and _find_btn(main.ui.root, "Scrapbook") != null)
	await _living_room()
	G.scrap_add({"n": "Blue sky", "s": PackedByteArray()})
	await _click("Scrapbook")
	await _click("Hang here")
	_check("hanging an art page uses the current house", not G.modal and G.save.framed_art.get(G.save.home.type, -1) == G.scrap().size() - 1)
	G.scrap_remove(G.scrap().size() - 1)
	_check("removing a displayed art page clears the frame", G.save.framed_art.is_empty())
	await _click("Decorate")
	_check("decorate mode on", main.home.edit and main.ui.tray.visible)
	_check("play props are out of the way while decorating", not main.home._cushion.visible and not main.home._toy.visible)
	main.home.toggle_item("plant")
	_check("placed the plant", main.home.is_placed("plant"))
	var it = G.save.home.items[0]
	var ix = it.x
	var dn = InputEventMouseButton.new()
	dn.button_index = MOUSE_BUTTON_LEFT
	dn.pressed = true
	dn.position = Vector2(it.x - main.home.cam, 380.0 + main.home.position.y)
	get_viewport().push_input(dn, true)
	var mv = InputEventMouseMotion.new()
	mv.position = dn.position + Vector2(120, 0)
	get_viewport().push_input(mv, true)
	var up = dn.duplicate()
	up.pressed = false
	up.position = mv.position
	get_viewport().push_input(up, true)
	await _wait(0.1)
	_check("dragged the bed (%d -> %d)" % [int(ix), int(it.x)], abs(it.x - ix - 120.0) < 2.0)
	await _click("✔ Done")
	_check("decorate mode off", not main.home.edit and not main.ui.tray.visible)
	await _click_at(main.home.world.get_global_transform_with_canvas() * Vector2(it.x, main.home.FY - 48))
	_check("tapping the bed asks before advancing the day", G.modal and _find_btn(main.ui.modal, "Sleep") != null)
	await _click("Sleep")
	await _wait(0.8)
	_check("sleeping from the bed returns to play", not G.modal)
	_check("slept until morning", abs(G.save.clock - 420.0) < 10.0)
	G.save["goals"] = {"day": G.save.day, "list": []}
	await _click("Town")
	await _wait(0.8)
	_check("back outside", main.scene == "city")

	await _click("Map")
	_check("map button opens the town map", G.modal and main.ui._screen == "map")
	await _click("Door clues  3")
	_check("the map clues list unfound doors by district", main.ui._screen == "map_door_clues" and main.ui._unfound_door_clues().size() == 3)
	var clue_labels: Array[Node] = main.ui.modal.find_children("*", "Label", true, false)
	var locked_clues := clue_labels.filter(func(n): return n.is_visible_in_tree() and n.text == "Locked")
	_check("Uptown and Seaside clues show those districts are locked", locked_clues.size() == 2)
	await _click("Back to map")
	await _click("Restaurant")
	await _wait(0.8)
	_check("map travel opens the restaurant", G.modal and abs(main.city.px - G.place("cafe").x) < 5.0)
	await _click("✖")
	await _click("Map")
	main.ui._map_tap(G.place("police"))
	await _wait(0.6)
	_check("map shows Uptown locked and refuses to go", G.modal and abs(main.city.px - G.place("cafe").x) < 5.0)
	await _click("✖")

	main.open_place(G.place("house1"))
	await _wait(0.8)
	_check("visiting Mimi's house", main.scene == "home" and main.home.visit != null and main.home.host.visible)
	_check("a neighbor's house cannot be redecorated", _find_btn(main.ui.root, "Decorate") == null)
	c0 = G.save.coins
	await _click("Say hi")
	_check("neighbor talks and gives a visiting gift", main.home.host_say_t > 0.0 and G.save.coins == c0 + 10)
	var house_gifts: Array[Node] = main.ui._gifts.get_children()
	_check("a house gift reveals the giver and ten coins", house_gifts.size() == 1 and house_gifts[0].giver_name == "Mimi" and house_gifts[0].coins == 10)
	await _click("Town")
	await _wait(0.8)
	_check("left the neighbor's house at their door", main.scene == "city" and abs(main.city.px - G.place("house1").x) < 5.0)
	_check("leaving a house dismisses its gift animation", main.ui._gifts.get_child_count() == 0)

	G.save["goals"] = {"day": G.save.day, "list": [{"id": "talk", "need": 1, "have": 0, "done": false}]}
	c0 = G.save.coins
	main.city.talk(main.city.npcs[1])
	_check("finishing a daily goal pays a reward", G.save.goals.list[0].done and G.save.coins >= c0 + G.GOAL_REWARD)
	await _click_at(main.ui.goals_btn.get_global_rect().get_center())
	_check("goals screen opens", main.ui._screen == "daily_goals")
	await _click("✖")

	G.save.clock = 22.0 * 60.0
	main.city.px = G.place("dance").x
	await _wait(0.4)
	_check("night life: ghosts and disco lights come out", main.city.ghosts_c.visible and main.city.disco.visible)
	main.ui.place_menu(G.place("dance"))
	await _wait(0.1)
	await _click("Dance party")
	await _click("Start")
	_check("dance party starts at night", main.scene == "mini" and main.mini.gid == "dance")
	await _wait(2.2)
	for s in main.mini.game.seq.duplicate().slice(0, 2):
		var dp = main.mini.game.pad(s)
		await _click_at(Vector2(dp.x + 60.0, dp.y + 60.0 + main.mini.position.y))
		await _wait(0.15)
	_check("dance: repeating the moves scores", main.mini.game.score == 1)
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")

	# the dance beat game, with its difficulty buttons
	main.ui.place_menu(G.place("dance"))
	await _wait(0.1)
	await _click("Dance beat")
	_check("dance beat asks how hard it should be", _find_btn(main.ui.modal, "Easy") != null and _find_btn(main.ui.modal, "Hard") != null)
	await _click("Hard")
	_check("picking Hard is remembered", G.level("rhythm") == 2)
	await _click("Easy")
	await _click("Start")
	_check("dance beat starts on Easy with three pads", main.scene == "mini" and main.mini.gid == "rhythm" and main.mini.game.lanes == 3)
	var hit_note = null
	var until = main.mini.game.t + 4.0
	while main.mini.game.t < until and not main.mini.done:
		for nt in main.mini.game.notes:
			if nt.hit == 0.0 and abs(nt.y - main.mini.game.HIT_Y) < 20.0:
				hit_note = nt
		if hit_note != null:
			break
		await get_tree().process_frame
	var rp = main.mini.game.pad(hit_note.lane if hit_note != null else 0)
	await _click_at(Vector2(rp.x + 50.0, rp.y + 30.0 + main.mini.position.y))
	_check("dance beat: tapping a pad as its note reaches the ring scores", main.mini.game.score == 1 and main.mini.game.combo == 1)
	main.mini.game.notes.clear()
	await _click_at(Vector2(rp.x + 50.0, rp.y + 30.0 + main.mini.position.y))
	_check("dance beat: tapping with no note there breaks the run, without a penalty", main.mini.game.score == 1 and main.mini.game.combo == 0)
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")
	_check("window lights are drawn behind the people in the street", main.city.lights.get_index() < main.city.acts.get_index())
	G.save.clock = 10.0 * 60.0

	# teacher: sums shown as dots and numbers, at three levels
	G.set_level("teacher", 0)
	main.start_game("teacher")
	await _wait(0.2)
	_check("teacher (easy): small adding sums with dots", main.mini.game.lv == 0 and not main.mini.game.minus and main.mini.game.a <= 5 and main.mini.game.b <= 5)
	var tb = main.mini.game.btn(0 if main.mini.game.right else 1)
	await _click_at(Vector2(tb.x + 50.0, tb.y + 50.0 + main.mini.position.y))
	_check("teacher: judging the sum correctly scores", main.mini.game.score == 1)
	await _wait(0.8)
	t0 = main.mini.game.time
	tb = main.mini.game.btn(1 if main.mini.game.right else 0)
	await _click_at(Vector2(tb.x + 50.0, tb.y + 50.0 + main.mini.position.y))
	_check("teacher: judging it wrongly costs time", main.mini.game.time < t0 - 3.5 and main.mini.game.score == 1)
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")
	G.set_level("teacher", 2)
	main.start_game("teacher")
	await _wait(0.2)
	var hard_ok = main.mini.game.lv == 2
	for i in 30:
		main.mini.game.gen()
		hard_ok = hard_ok and main.mini.game.answer() >= 0 and main.mini.game.shown >= 0 and (main.mini.game.shown == main.mini.game.answer()) == main.mini.game.right
	_check("teacher (hard): 30 sums are all fair (never below zero, wrong ones really wrong)", hard_ok)
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")
	G.set_level("teacher", 0)

	# walking off the left end of the street opens the town map
	main.city.px = 80.0
	G.move = -1
	await _wait(0.5)
	_check("walking all the way left opens the town map", G.modal and main.ui._screen == "map" and main.city.px > 60.0)
	await _click("✖")

	c0 = G.save.coins
	await _click("🪙 ")
	_check("the coin screen links to goals without ads or purchases", _find_btn(main.ui.modal, "Watch") == null
		and _find_btn(main.ui.modal, "Buy coins") == null and _find_btn(main.ui.modal, "See Daily Goals") != null)
	await _click("✖")

	G.save.coins = G.DISTRICTS[2].cost + 100
	main.ui.unlock_city(2)
	await _wait(0.1)
	await _click("Open it")
	_check("Uptown unlocked", G.save.cityLevel == 2 and G.save.coins == 100)
	_check("opening Uptown starts a ribbon cutting at its gate, and six townspeople come to watch", main.city.cer != null and main.city.cer.lvl == 2 and main.city.cer.crowd.size() == 6 and not main.city.ribbon_ready())
	var cw = 0.0
	while not main.city.ribbon_ready() and cw < 8.0:
		await _wait(0.1)
		cw += 0.1
	await _wait(2.5)
	var cx0 = main.city.cer.x
	_check("the player walks up to the ribbon and the crowd lines up beside it", main.city.ribbon_ready() and abs(main.city.px - (cx0 - 30.0)) < 6.0
		and main.city.cer.crowd.all(func(c): return abs(c.n.x - c.spot) < 6.0) and main.city.near == null)
	await _click_at(Vector2(get_viewport().get_visible_rect().size.x * 0.5, 300.0))
	_check("a tap cuts the ribbon: confetti falls and everyone cheers", main.city.cer != null and main.city.cer.cut >= 0.0 and main.city.cer.conf.size() > 80)
	await _wait(1.5)
	_check("the townspeople jump and shout hooray", main.city.hop >= 0.0 and main.city.cer.crowd[0].n.say != "" and main.city.cer.pops >= 3)
	await _wait(4.2)
	_check("after the party the player can walk into Uptown", main.city.cer == null and main.city.hop == 0.0 and G.max_x() > G.place("police").x and not main.city.npcs.any(func(n): return n.get("busy", false)))
	await _click("Map")
	main.ui._map_tap(G.place("police"))
	await _wait(0.8)
	_check("can now travel Uptown", abs(main.city.px - G.place("police").x) < 5.0)
	main.ui.unlock_city(3)
	await _wait(0.1)
	await _click("Open it")
	_check("Seaside stays locked without enough coins", G.save.cityLevel == 2)
	await _click("Not now")
	G.save.coins = G.DISTRICTS[3].cost + 100
	main.ui.unlock_city(3)
	await _wait(0.1)
	await _click("Open it")
	_check("Seaside unlocked, with its own ribbon cutting", G.save.cityLevel == 3 and G.save.coins == 100 and main.city.cer != null and main.city.cer.lvl == 3)
	main.travel(G.place("beach"))
	await _wait(0.8)
	main.open_place(G.place("beach"))
	await _wait(0.1)
	_check("the beach offers fishing", _find_btn(main.ui.modal, "fishing") != null)
	await _click("✖")
	await _town_easter_eggs()
	await _tiny_doors()

	# saving and loading really works (uses a throwaway file, never the real save)
	G.no_save = false
	G.save_path = "user://flow_test_save.dat"
	G.save.coins = 321
	G.save_game()
	G.save.coins = 400
	G.save_game()
	G.save.coins = 1
	G.save.chars.clear()
	G.load_game()
	_check("save and load brings everything back", G.save.coins == 400 and G.save.chars.size() == 2 and G.save.cityLevel == 3 and G.me().name == "Annie")
	_check("all three tiny door stickers reopen from the save", G.save.door_stickers.size() == 3 and G.TINY_DOORS.keys().all(G.has_door_sticker))
	_check("a save with three stickers automatically has the bonus", G.has_all_door_stickers())
	_check("all three town stickers reopen from the save", G.save.town_stickers.size() == 3 and G.TOWN_STICKERS.keys().all(G.has_town_sticker))
	var truncated = FileAccess.open(G.save_path, FileAccess.WRITE)
	truncated.store_32(2400)
	truncated.close()
	G.load_game()
	_check("a truncated save restores the previous save", G.save.coins == 321 and G.me().name == "Annie")
	for path in [G.save_path, G.save_path + ".bak"]:
		DirAccess.remove_absolute(path)
	var legacy = FileAccess.open(G.save_path, FileAccess.WRITE)
	var complete = G.save
	legacy.store_var({"chars": complete.chars, "coins": 75})
	legacy.close()
	G.load_game()
	_check("older saves load with defaults for fields added later", G.save.coins == 75 and G.me().name == "Annie" and G.save.home.type == "apartment")
	G.use_save(complete)
	DirAccess.remove_absolute(G.save_path)
	G.no_save = true
	main.refresh_all()

	_check("join codes turn back into the same address", Net.read_code(Net.ip_to_code("192.168.1.42") + "QZ") == ["192.168.1.42", "QZ"]
		and Net.read_code(Net.ip_to_code("10.0.12.7") + "AB") == ["10.0.12.7", "AB"] and Net.read_code("hello") == [] and Net.ip_to_code("192.168.1.42").length() == 4)

	await _flow_sports()
	await _flow_library()
	await _flow_clinic()
	await _flow_art()
	await _flow_architect()
	_flow_fresh()

	for id in ["trace_abc", "trace_shape", "shapes", "pattern", "sums", "words", "bank", "race", "spell", "teacher", "doctor", "mail", "chef", "cop", "fire", "dentist", "treats", "pethide", "dance", "balloons", "pairs", "icecream", "farm", "fish",
			"rhythm", "shelf", "mailsort", "healthy", "coinsort", "clue", "cavity", "chick", "ladder",
			"mole", "bowl", "pool", "hoops", "goal", "hockey", "kart", "hunt", "redlight", "hide", "architect"]:
		main.start_game(id)
		for k in 150:
			var p = Vector2(randf_range(40.0, 920.0), randf_range(90.0, 530.0))
			main.mini.game.down(p.x, p.y)
			main.mini.game.move(p.x + 10.0, p.y)
			main.mini.game.up()
			await get_tree().process_frame
			if main.mini.done:
				break
		var sc = main.mini.game.score
		if not main.mini.done:
			main.mini.finish()
		await _wait(0.1)
		_check("mini game '%s' ran (score %d)" % [id, sc], G.modal)
		await _click("Done")
	_check("ended back in the city", main.scene == "city" and not G.modal)

	main.ui.char_select(true)
	await _wait(0.1)
	await _click("Create")
	await _click("Hair")
	await _click("Surprise")
	main.ui.cr_name.text = "Zoe"
	await _click("✔ Done")
	_check("made a third character and switched to it", G.save.chars.size() == 3 and G.me().name == "Zoe" and main.scene == "city")
	main.ui.char_select(true)
	await _wait(0.1)
	await _click("Title screen")
	_check("can return to the title and keep all characters", main.scene == "title" and G.save.chars.size() == 3)
	await _flow_settings()
	await _flow_kitchen()
	await _flow_character_tray()
	await _flow_portable_prop()
	await _flow_pet_brushing()
	await _flow_pet_bathing()
	await _flow_pet_fetch()
	await _flow_pet_feeding()
	await _flow_pet_water_and_bedtime()
	await _flow_home_phases()
	await _flow_town_phase()
	await _flow_outings()
	await _flow_scoreboard()
	await _flow_tasks()
	await _flow_activities()
	await _flow_multiple_homes()
	await _flow_save_tools()
	print("FLOW DONE")
	main.quit_game(1 if failures > 0 else 0)


func _task_drag(a: Vector2, b: Vector2) -> void:
	var local: Transform2D = main.mini.get_global_transform_with_canvas()
	await _drag_at(local*a, local*b)


func _chef_move(p: Vector2) -> void:
	var player = main.mini.player
	await _click_at(main.mini.get_global_transform_with_canvas()*p)
	var elapsed := 0.0
	while player.stage != "" and elapsed < 3:
		await _wait(.06)
		elapsed += .06


func _cook_order() -> void:
	var g = main.mini.game
	var player = main.mini.player
	for item in g.batch.duplicate():
		if g.carry < 0: await _chef_move(player.center(g.buttons()[g.tray.find(item)]))
		_check("chef walks to collect " + item, g.carry == g.tray.find(item))
		await _chef_move(player.station(g.machine))
		_check("batch keeps "+item+" without plating it",item in g.served and not g.ready() and g.score==0)
	_check("only the whole batch can be processed",g.phase=="process" and g.served.size()==g.batch.size())
	await _chef_move(player.station(g.machine))
	if g.baking: await _chef_move(player.station(1))
	else: await _chef_move(player.station(3))
	for item in g.topping:
		await _chef_move(player.center(g.buttons()[g.tray.find(item)]))
		await _chef_move(player.station(g.next_station()))
	if g.baking: await _chef_move(player.station(3))
	_check("food is ready after the whole sequence",g.ready() and g.served.size()==g.want.size())
	await _chef_move(player.station(4))


func _shift_tap(at: Vector2) -> void:
	var worker = main.mini.player
	worker.press(0,at)
	worker.release(0,at)


func _orders_check(id: String, orders: int) -> void:
	main.start_game(id)
	var g = main.mini.game
	var complete := true
	for i in orders:
		g.update(.5)
		var ingredients: Array = g.batch.duplicate()
		ingredients.reverse()
		for item in ingredients:
			complete = g.collect(g.tray.find(item)) and complete
			g.work(g.machine)
		g.work(g.machine)
		g.work(1 if g.baking else 3)
		for item in g.topping:
			complete = g.collect(g.tray.find(item)) and complete
			g.work(2 if g.baking else 3)
		if g.baking: g.work(3)
		complete = complete and g.ready() and g.ticket==i+1
		g.work(4)
		g.update(.85)
	_check(id+" accepts reverse ingredient order through the last ticket",complete and g.over and g.score==orders)


func _shop_rounds() -> void:
	_orders_check("chef",12)
	_orders_check("pastry",6)
	var wallet: int = G.save.coins
	main.start_game("cashier")
	var g = main.mini.game
	var worker = main.mini.player
	for i in g.orders.size():
		worker.press(0,g.item_pos(i))
		worker.motion(0,g.scanner())
		worker.release(0,g.bag())
		g.update(.65)
	_check("scanning into the bag charges once per item",g.checked.size()==g.orders.size() and g.phase=="pay")
	_shift_tap(g.customer())
	g.update(.7)
	_check("the clerk leaves room for the shopper",g.feet.x-g.customer().x>=80)
	_check("all three change coins are clear of the tray",g.coin(2).x+42<g.cx()-25)
	_shift_tap(g.coin(2))
	_check("the register rejects excessive change",g.change==0)
	var give := Vector2(g.cx()+309,386)
	_shift_tap(give)
	_check("short change keeps the register open",g.phase=="change" and g.score==0)
	for i in range(g.paid-g.total): _shift_tap(g.coin(0))
	_shift_tap(give)
	_check("the customer's change stays separate from savings",g.score==1 and g.phase=="done" and G.save.coins==wallet)
	main.start_game("stylist")
	g = main.mini.game
	_shift_tap(g.section(0))
	_shift_tap(Vector2(g.cx()-242,484))
	_shift_tap(g.section(0))
	_check("a comb restores a trimmed section",g.cut==[3,2,3])
	_shift_tap(Vector2(g.cx()-362,484))
	for i in 3:
		for snip in range(g.cut[i]-g.target[i]): _shift_tap(g.section(i))
	_check("the style also needs the right color",g.score==0 and g.cut==g.target)
	_shift_tap(g.swatch(g.desired))
	_check("a matched cut and dye wins a star",g.score==1)
	main.start_game("nursery")
	g = main.mini.game
	g.update(9.0)
	_check("babies wait safely at the edge",g.kids[0].progress==1 and not g.over)
	main.mini.player.press(0,g.baby(0))
	main.mini.player.release(0,g.home(0))
	g.update(1.1)
	_check("returning a baby to the rug earns one star",g.score==1 and g.kids[0].route==-1)
	for kid in g.kids:
		if kid.route>=0: _shift_tap(g.danger(kid.route))
	_check("a caregiver can also fix the hazard",g.score==2)
	for id in ["keys","drums","guitar"]:
		main.start_game(id)
		g = main.mini.game
		g.touch(0,g.key_pos(0),true)
		g.touch(1,g.key_pos(2),true)
		_check(id+" handles two touches",g.flashes[0]>0 and g.flashes[2]>0)
		g.echo()
		for beat in 5: g.update(.7)
		_check(id+" invites a response",g.mode=="repeat")
		for note in g.song.duplicate():
			g.touch(0,g.key_pos(note),true)
			g.up()
		_check(id+" rewards a matching pattern",g.score==1 and g.mode=="cheer")
	main.start_game("paint_mix")
	g = main.mini.game
	for i in 6:
		for pigment in g.PAIRS[g.targets[i]-3]: _shift_tap(g.pot(pigment))
		_shift_tap(g.petal(i))
	g.update(1.1)
	_check("color pairs complete the painting",g.over and g.score==6)


func _flow_tasks() -> void:
	_demo_save()
	main.start_city()
	_shop_rounds()
	var outfit: Dictionary = G.me().duplicate(true)
	var mini = main.mini
	main.start_game("chef")
	await _wait(0.6)
	var g = mini.game
	var worker = mini.player
	var tile: Vector2 = worker.center(g.buttons()[g.tray.find(g.want[0])])
	await _task_drag(tile, Vector2(g.cx(), 100))
	_check("a missed kitchen drop leaves the order intact", g.served.is_empty() and g.score == 0)
	var prev: Vector2 = worker.feet
	await _click_at(mini.get_global_transform_with_canvas()*tile)
	_check("picking a tile does not instantly deliver it", g.served.is_empty() and g.score==0)
	await _wait(1.3)
	await _cook_order()
	_check("the chef walks and plates the requested ingredient", g.state == "happy" and g.score == 1 and worker.feet.distance_to(prev) > 5)
	main.start_game("pastry")
	await _wait(.6)
	g = main.mini.game
	g.work(1)
	_check("bakery will not bake an empty bowl",g.phase=="load" and g.line.size()==6)
	await _cook_order()
	_check("a correct pastry goes to the customer",g.score==1 and g.state=="happy")
	await _wait(1.4)
	_check("the bakery queue advances to a new recipe",g.ticket==2 and g.line.size()==5 and g.served.is_empty())
	main.start_game("icecream")
	g = mini.game
	worker = mini.player
	for i in g.order:
		await _task_drag(worker.center(g.buttons()[i]), worker.target())
	_check("the matching scoops make a complete cone", g.order == g.built and g.score == 1)
	main.start_game("bank")
	await _wait(0.58)
	g = mini.game
	worker = mini.player
	var touch := InputEventScreenTouch.new()
	var local: Transform2D = mini.get_global_transform_with_canvas()
	touch.index = 2
	touch.pressed = true
	touch.position = local * worker.center(g.buttons()[0])
	get_viewport().push_input(touch, true)
	var other := touch.duplicate() as InputEventScreenTouch
	other.index = 3
	get_viewport().push_input(other, true)
	other.pressed = false
	get_viewport().push_input(other, true)
	_check("a second finger cannot serve the same coin", worker.hand == 2 and g.given.is_empty())
	touch.canceled = true
	touch.pressed = false
	get_viewport().push_input(touch, true)
	_check("a canceled coin costs no time or points", worker.hand == -1 and g.given.is_empty())
	touch.canceled = false
	touch.pressed = true
	get_viewport().push_input(touch, true)
	mini._layout()
	touch.pressed = false
	touch.position = local * worker.target()
	get_viewport().push_input(touch, true)
	_check("rotation releases a held coin without serving it", worker.hand == -1 and g.given.is_empty())
	for i in g.want:
		await _task_drag(worker.center(g.buttons()[0]), worker.target())
	_check("the teller can complete a payment by dragging", g.score == 1 and g.total() == g.want)
	await _wait(0.22)
	_check("the teller stops beside the tray with room for the full face", worker.feet.x + 62 < worker.target().x - 119)
	main.start_game("coinsort")
	g = mini.game
	worker = mini.player
	var target: int = g.target
	var lane: float = g.drops.filter(func(d): return d.value==target)[0].x
	await _task_drag(Vector2(g.cx(),390), Vector2(g.cx()+lane,380))
	await _wait(2.3)
	_check("catching a matching coin scores once and changes the label",g.score==1 and g.target!=target)
	var before := float(g.time)
	g.height = worker.RIM
	g.catch_at(g.drops.filter(func(d): return d.value!=g.target)[0].x, worker.RIM, worker.WIDTH)
	_check("a wrong coin costs time only",g.time==before-2 and g.score==1)
	var fair := true
	for i in 60:
		g.score = i
		g.init()
		fair = fair and g.drops.filter(func(d): return d.value==g.target).size()==1
	_check("every coin wave has one correct lane",fair)
	for key in ["mailsort","healthy"]:
		main.start_game(key)
		g = mini.game
		worker = mini.player
		prev = worker.feet
		await _task_drag(worker.carry_at(), worker.center(g.bin_rect(g.item.bin)))
		await _wait(1.0)
		_check("%s walks an item to the right destination and scores once" % key, worker.feet.distance_to(prev)>12 and g.score == 1)
		g.score = 5
		g.next()
		_check("sorting adds a new challenge after four "+key, (g.bins()==4 and g.item.stamp!=g.item.bin) if key=="mailsort" else g.bins()==3)
	main.start_game("farm")
	g = mini.game
	g.spawn = 40
	g.plots[1] = {"s":2, "v":"🥕", "t":0.0}
	await _task_drag(g.pos(1), Vector2(656,98))
	_check("an abandoned harvest goes back to its plot", g.plots[1].s == 2 and not g.plots[1].has("reserved") and not g.plots[1].has("carried"))
	await _task_drag(g.pos(1), mini.player.basket)
	_check("dropping a crop in the basket harvests it once", g.score == 1 and g.plots[1].s == 0)
	g.plots[7] = {"s":2, "v":"🍅", "t":0.0}
	await _click_at(local * g.pos(7))
	_check("tapping reserves a crop until the farmer reaches it", g.score == 1 and g.plots[7].get("reserved",false))
	await _wait(1.3)
	_check("the walking farmer finishes the harvest", g.score == 2 and g.plots[7].s == 0)
	main.start_game("fish")
	g = mini.game
	g.spawn = 40
	for x in [260,420,650]:
		g.items.append({"x":float(x),"y":220.0,"v":0.0,"kind":"norm","col":"#ff6b6b","ph":0.0,"gone":false})
	await _task_drag(Vector2(172,220),Vector2(745,220))
	_check("one net sweep catches three fish without repeat points", g.score == 3)
	main.start_game("fire")
	g = mini.game
	g.spawn = 30
	g.cells[5].lvl = 3
	touch.pressed = true
	touch.position = local * mini.player.center(g.rect(5))
	get_viewport().push_input(touch,true)
	await _wait(0.62)
	touch.pressed = false
	get_viewport().push_input(touch,true)
	_check("holding the hose extinguishes a three-stage fire", g.score == 1 and g.cells[5].lvl == 0)
	main.start_game("doctor")
	await _wait(1.1)
	g = mini.game
	await _task_drag(mini.player.center(g.tool_rect(g.ail().tool)),g.spot())
	await _wait(1.55)
	_check("delivering the correct tool treats a patient", g.score == 1)
	main.start_game("architect")
	g = mini.game
	await _task_drag(mini.player.center(g.tool_rect(0)),mini.player.center(g.span_rect(0)))
	_check("a plank can be dropped straight on a bridge span", g.spans[0] == 0)
	main.start_game("math")
	g = mini.game
	await _task_drag(mini.player.center(g.cards()[g.answer]), Vector2(g.cx(), 162))
	_check("placing a counting card on the board answers the question", g.score == 1)
	main.start_game("words")
	g = mini.game
	for letter in g.word:
		for i in g.tiles.size():
			if g.tiles[i].ch == letter and not g.tiles[i].used:
				await _task_drag(mini.player.center(g.rect(i)), mini.player._landing())
				break
	_check("a word can be spelled by moving letters to the board",g.score == 1)
	main.start_game("goal")
	g = mini.game
	await _task_drag(mini.player.launch, Vector2(g.cx()-140,230))
	_check("swiping a soccer ball launches the shot", g.k >= 0)
	main.start_game("bowl")
	g = mini.game
	await _task_drag(Vector2(g.ox()+40,310), Vector2(g.ox()+442,310))
	_check("a bowling swipe sets the line and rolls in one gesture",g.phase == "roll" and g.lane.rolling)
	main.start_game("hoops")
	g = mini.game
	var ball: Vector2 = g.start()
	await _task_drag(ball, ball-Vector2(0,284*g.g))
	await _wait(1.0)
	_check("lifting the basketball controls power and scores on a good shot",g.score == 1)
	_check("work uniforms never replace the saved outfit", G.me() == outfit)
	main.mini.finish()
	await _wait(0.1)
	await _click("Done")


func _flow_activities() -> void:
	_demo_save()
	main.start_city()
	main.ui.arcade()
	await _wait(0.1)
	var room = main.ui.modal.find_child("ActivityRoom", true, false)
	_check("the arcade floor is available after reopening", is_instance_valid(room))
	if not is_instance_valid(room):
		return
	var floor_at: Transform2D = room.world.get_global_transform_with_canvas()
	var token: Vector2 = floor_at * room._token()
	await _drag_at(token, floor_at * Vector2(34, 44))
	_check("a missed token returns to the arcade", main.ui._screen == "arcade" and room._held == -1)
	await _drag_at(token, _find_btn(main.ui.modal, "Balloon Pop").get_global_rect().get_center())
	_check("dropping the token into a cabinet opens that game", main.ui._screen == "intro_balloons")
	main.open_place(G.place("careers"))
	await _wait(.1)
	_check("Career Hall only offers available work and the next price",G.place("careers").x<G.gate_x
		and _find_btn(main.ui.modal,"Doctor")==null and _find_btn(main.ui.modal,"Job Center")!=null
		and _find_btn(main.ui.modal,"1000 coins")!=null)
	room = main.ui.modal.find_child("ActivityRoom", true, false)
	var target: Vector2 = room.world.get_global_transform_with_canvas() * Vector2(110, room.world.size.y * 0.91 - 95)
	var look: Dictionary = G.me().duplicate(true)
	G.save.cityLevel = 2
	main.open_place(G.place("careers"))
	await _wait(.1)
	_check("Uptown only shows eligible uniforms and the Seaside price",_find_btn(main.ui.modal,"Doctor")!=null
		and _find_btn(main.ui.modal,"Farmer")==null and _find_btn(main.ui.modal,"2500 coins")!=null)
	G.save.cityLevel = 3
	main.open_place(G.place("careers"))
	await _wait(.1)
	_check("Seaside unlocks Farmer and the next district is Greenwood",_find_btn(main.ui.modal,"Farmer")!=null
		and _find_btn(main.ui.modal,"3200 coins")!=null)
	G.save.cityLevel = 1
	main.open_place(G.place("jobs"))
	await _wait(.1)
	await _drag_at(_find_btn(main.ui.modal, "Mail carrier").get_global_rect().get_center(), target)
	_check("a uniform opens the right workbench without changing the saved outfit", main.ui._screen == "job_mail" and G.me() == look)
	var pets_before: Array = G.save.pets.duplicate(true)
	var coins_before: int = G.save.coins
	var pet_index: int = G.save.activePet
	G.save.coins = 2000
	var plans := {}
	for id in G.PET_TYPES:
		G.save.activePet = 0
		var care = preload("res://scripts/ui/adoption.gd").new()
		care.meet(main.ui,id)
		await _wait(.11)
		var plan: Array = care.CARE[id]
		plans[str(plan)] = true
		_check("each "+id+" has three care tasks before adoption",care.objects.size()==3 and not care._confirm.visible)
		G.save.pets = [{"type":"cat","name":"Sam","color":"#ffa832","acc":"none","happy":50}]
		var cost: int = G.PET_TYPES[id].price
		var old_coins: int = G.save.coins
		for task in plan:
			await _click(task[0])
			await _wait(1.2)
		_check("finishing care for "+id+" does not spend coins",care._confirm.visible and G.save.coins==old_coins)
		await _click("Adopt ·")
		_check("adoption charges once for "+id,G.save.pets.size()==2 and G.my_pet().type==id and G.save.coins==old_coins-cost)
	_check("each species has its own care plan",plans.size()==G.PET_TYPES.size())
	G.save.pets = pets_before
	G.save.activePet = pet_index
	G.save.coins = coins_before
	main.ui.vending()
	await _wait(0.1)
	G.save.goals = {"day": G.save.day, "list": []}
	G.save.needs.food = 20.0
	var balance: int = G.save.coins
	room = main.ui.modal.find_child("ActivityRoom", true, false)
	var apple: Vector2 = _find_btn(main.ui.modal, "Apple").get_global_rect().get_center()
	floor_at = room.world.get_global_transform_with_canvas()
	target = floor_at * Vector2(110, room.world.size.y * 0.91 - 95)
	await _drag_at(apple, floor_at * Vector2(140, 30))
	var touch := InputEventScreenTouch.new()
	touch.position = apple
	touch.pressed = true
	get_viewport().push_input(touch, true)
	touch.pressed = false
	touch.canceled = true
	get_viewport().push_input(touch, true)
	_check("a missed or canceled snack costs nothing", G.save.coins == balance)
	touch.canceled = false
	touch.pressed = true
	get_viewport().push_input(touch, true)
	room.stage.resized.emit()
	touch.pressed = false
	get_viewport().push_input(touch, true)
	_check("rotating during a drag cancels the purchase", room._held == -1 and G.save.coins == balance)
	await _drag_at(apple, target)
	_check("a snack dropped on the player is charged exactly once", G.save.coins == balance - 5 and absf(G.need("food") - 40) < 1)
	await _touch_kitchen(apple)
	_check("a snack cannot be purchased twice while dispensing", G.save.coins == balance-5 and room._eating > 0)
	await _wait(1.65)
	await _touch_kitchen(apple)
	_check("a touch and its emulated click buy only one snack", G.save.coins == balance - 10)
	main.ui.book_list()
	await _wait(0.1)
	await _drag_at(_find_btn(main.ui.modal, "Three Little Pigs").get_global_rect().get_center(), target)
	await _wait(0.1)
	var book = main.ui.modal.find_child("Storybook", true, false)
	_check("carrying a book opens its first page", is_instance_valid(book) and book.page == 0)
	if is_instance_valid(book):
		var page_at: Transform2D = book.get_global_transform_with_canvas()
		await _drag_at(page_at * Vector2(795, 212), page_at * Vector2(116, 232))
		await _wait(0.1)
		book = main.ui.modal.find_child("Storybook", true, false)
		_check("a left swipe turns just one page", is_instance_valid(book) and book.page == 1)
		await _drag_at(page_at * Vector2(156, 234), page_at * Vector2(779, 221))
		await _wait(0.1)
		book = main.ui.modal.find_child("Storybook", true, false)
		_check("a right swipe returns to the previous page", is_instance_valid(book) and book.page == 0)
	main.ui._music_song("piano_twinkle")
	await _wait(0.1)
	var keys = main.ui.modal.find_child("SongKeyboard", true, false)
	var key_at: Transform2D = keys.get_global_transform_with_canvas()
	touch.pressed = true
	touch.position = key_at * keys._rect(1).get_center()
	get_viewport().push_input(touch, true)
	_check("the raised piano key wins over the white keys", keys.pitch == 1)
	var slide := InputEventScreenDrag.new()
	slide.position = key_at * keys._rect(7).get_center() + Vector2(0, 37)
	get_viewport().push_input(slide, true)
	_check("sliding plays a new note without starting a scored game", keys.pitch == 7 and main.scene == "city")
	touch.pressed = false
	get_viewport().push_input(touch, true)
	_check("lifting the finger releases the last note", keys.pitch == -1)
	main.ui.close()


## The library: the what-comes-next game and the books to read.
func _town_easter_eggs() -> void:
	var eggs = main.city.easter_eggs
	var art_pages := G.scrap().size()
	var clock: float = G.save.clock
	G.save.clock = 12.0 * 60.0
	main.city.px = G.place("library").x
	await _wait(0.08)
	await _click_at(main.city.world.to_global(eggs.return_slot))
	_check("the return slot waits for night", eggs.show_age < 0.0 and not G.modal)
	_check("tapping the return slot during the day earns no sticker", not G.has_town_sticker("shadow_show"))
	G.save.clock = 21.0 * 60.0
	await _click_at(main.city.world.to_global(eggs.return_slot))
	_check("tapping the return slot after 8 PM starts the shadow show", eggs.show_age >= 0.0)
	_check("the shadow show earns its town sticker", G.has_town_sticker("shadow_show"))
	G.save.clock = clock

	main.city.px = G.place("park").x
	await _wait(0.08)
	await _click_at(main.city.world.to_global(eggs.bench))
	await _wait(0.5)
	_check("the player walks to the bench and sits before the parade", eggs.sitting and main.city.player.seated and eggs.parade_age < 0.0)
	_check("sitting down alone earns no town sticker", not G.has_town_sticker("duck_parade"))
	await _click_at(main.city.world.to_global(eggs.bench))
	_check("tapping the bench again lets the player get up", not eggs.sitting)
	await _click_at(main.city.world.to_global(eggs.bench))
	await _wait(2.65)
	_check("waiting on the bench starts the duck parade", eggs.sitting and eggs.parade_age >= 0.0)
	_check("the duck parade earns its town sticker", G.has_town_sticker("duck_parade"))
	await _click_at(main.city.world.to_global(eggs.bench))

	main.city.px = G.place("beach").x
	await _wait(0.08)
	for i in [2, 2, 0]:
		await _click_at(main.city.world.to_global(eggs.beach + Vector2(eggs.SHELL_X[i], 0)))
	_check("repeating a shell plays a note without finishing the song", eggs.played_shells.size() == 2 and eggs.crab_age < 0.0)
	_check("an unfinished shell song earns no sticker", not G.has_town_sticker("shell_song"))
	await _click_at(main.city.world.to_global(eggs.beach + Vector2(eggs.SHELL_X[1], 0)))
	_check("the third different shell calls the hermit crab", eggs.crab_age >= 0.0)
	_check("completing the shell song earns its town sticker", G.has_town_sticker("shell_song"))
	await _wait(2.2)
	_check("the shells reset so the song can be played again", eggs.played_shells.is_empty() and eggs.crab_age < 0.0)
	_check("town stickers are unique and leave art pages intact", not G.collect_town_sticker("shell_song") and G.save.town_stickers.size() == 3 and G.scrap().size() == art_pages)
	main.ui.scrapbook()
	await _wait(0.22)
	await _click("Town stickers  3 / 3")
	_check("Town stickers open from the scrapbook", _find_btn(main.ui.modal, "Back to scrapbook") != null)
	main.ui.close()


func _tiny_doors() -> void:
	var drawing_pages := G.scrap().size()
	for id in ["seaside", "downtown", "uptown"]:
		var door: Node2D = main.city._tiny_doors[id]
		main.city.px = door.position.x - 100.0
		await _wait(0.08)
		await _click_at(door.to_global(Vector2(0, -25)))
		_check("a found door is removed from the map clues", id not in main.ui._unfound_door_clues())
		_check("%s door opens and awards its sticker" % id, main.city._active_door == id and G.has_door_sticker(id))
		var finished: bool = id == "uptown"
		_check("the bonus and celebration match completion after %s" % id, G.has_all_door_stickers() == finished and main.city._door_completed == finished)
		await _click_at(door.to_global(Vector2(0, -25)))
	main.city._update_tiny_doors(3.0)
	await _click_at(main.city._tiny_doors.uptown.to_global(Vector2(0, -25)))
	_check("replaying a door leaves the bonus earned without another celebration", G.has_all_door_stickers() and main.city._active_door == "uptown" and not main.city._door_completed)
	_check("repeat door taps preserve exactly three stickers and all art pages", G.save.door_stickers.size() == 3 and not G.collect_door_sticker("downtown") and G.scrap().size() == drawing_pages)
	main.ui.scrapbook()
	await _wait(0.22)
	await _click("Tiny door stickers  3 / 3")
	await _wait(0.22)
	_check("the sticker collection can be opened from the scrapbook", _find_btn(main.ui.modal, "Back to scrapbook") != null)
	main.ui.map_screen()
	await _wait(0.22)
	_check("the map hides Door clues when the set is complete", _find_btn(main.ui.modal, "Door clues") == null)
	main.ui.close()


func _living_room() -> void:
	var home = main.home
	var lamp = G.new_save().home.items[1]
	G.save.home.items.append(lamp)
	_check("a visiting pet is available before adopting", home.pet.visible and (not G.my_pet().is_empty() or home._visiting_pet))
	var lamp_shade: Vector2 = home.world.to_global(Vector2(lamp.x, home.FY - 131))
	await _click_at(lamp_shade)
	_check("the light switches on when the lamp is tapped", home._lamp_on)
	await _click_at(lamp_shade)
	_check("a second tap switches the light off", not home._lamp_on)

	await _click_at(home.world.to_global(home.CUSHION_POS - Vector2(0, 25)))
	await _wait(0.08)
	_check("tapping the cushion squashes it", home._cushion.scale.y < 0.9)
	await _wait(0.44)
	_check("the cushion settles back into shape", home._cushion.scale.is_equal_approx(Vector2.ONE))

	await _click_at(home.world.to_global(home.CURTAIN_RECT.get_center()))
	await _wait(0.43)
	_check("tapping the curtains reveals the bird", home._curtain_open and is_equal_approx(home._curtain_slide, 1.0))
	await _click_at(home.world.to_global(home.BIRD_POS))
	await _wait(0.09)
	_check("the bird hops when tapped and the curtains stay open", home._bird_hop > 0.0 and home._curtain_open)
	await _click_at(home.world.to_global(home.BIRD_POS + Vector2(21, 0)))
	_check("the bird turns toward a tap on its right", home._bird_right)
	await _click_at(home.world.to_global(home.CURTAIN_RECT.position + Vector2(15, 60)))
	await _wait(0.43)
	_check("the curtain edge closes the window again", not home._curtain_open and is_zero_approx(home._curtain_slide))
	await _click_at(home.world.to_global(home.CHIME_POS + Vector2(0, 42)))
	await _click_at(home.world.to_global(home.PINWHEEL_POS))
	await _wait(0.09)
	_check("the chime swings and the pinwheel spins when tapped", absf(home._chime.rotation) > 0.02 and home._pinwheel.rotation > 0.2)

	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = home.world.to_global(home._toy.position)
	get_viewport().push_input(down, true)
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.position = down.position + Vector2(61, 0)
	get_viewport().push_input(move, true)
	var pet_before: float = absf(home._toy.position.x - home.pet_x)
	await _wait(0.28)
	_check("the ball moves with a drag and the pet follows", home._toy_held and home._toy.position.x > home.TOY_START.x + 50.0 and absf(home._toy.position.x - home.pet_x) < pet_before - 20.0)
	down.pressed = false
	down.position = move.position
	get_viewport().push_input(down, true)
	var saw_pounce := false
	var saw_leap := false
	var saw_crouch := false
	for frame in 45:
		await _wait(0.035)
		saw_pounce = saw_pounce or home._pounce_elapsed >= 0.0
		saw_leap = saw_leap or home.pet.position.y < home.FY + 10.0
		saw_crouch = saw_crouch or (home._pounce_elapsed >= 0.0 and home.pet.scale.y < 0.9)
		if saw_pounce and home._pounce_elapsed < 0.0:
			break
	_check("the pet pounces forward and leaves the floor after the drag", saw_pounce and saw_leap)
	_check("the pet keeps its crouch pose during the pounce", saw_crouch)
	_check("the pet catches up after the ball is released", not home._toy_held and home._chase_time == 0.0 and absf(home._toy.position.x - home.pet_x) < 44.0)
	await _wait(0.07)
	_check("pet ears follow through after the catch", absf(home.pet.ear_settle) > 0.1)
	await _wait(0.3)
	_check("the pet settles back into its neutral pose", home.pet.ear_settle == 0.0)
	G.save.home.items.erase(lamp)


func _flow_library() -> void:
	main.start_game("shelf")
	await _wait(0.1)
	var g = main.mini.game
	var oy = main.mini.position.y
	var seen = {}
	var scored = true
	var sound = true
	for k in 12:
		seen[g.kind] = true
		var full = g.row + g.want
		if g.kind == "num":
			for i in range(2, full.size()):
				sound = sound and full[i] - full[i - 1] == full[1] - full[0]
		else:
			# some repeat length of 2, 3 or 4 must explain the whole row
			var fits = false
			for u in [2, 3, 4]:
				var ok_u = true
				for i in range(u, full.size()):
					ok_u = ok_u and full[i] == full[i - u]
				fits = fits or ok_u
			sound = sound and fits
		for w in g.want.duplicate():
			var r = g.choice_rect(g.choices.find(w))
			await _click_at(Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5 + oy))
		scored = scored and g.score == k + 1
		g.lock = 0.01
		await _wait(0.1)
	_check("what comes next: every row follows a real pattern, as colors, shapes and numbers", sound and seen.size() == 3)
	_check("what comes next: tapping the right answers scores every round", scored)
	_check("what comes next: after a few right answers two are missing", g.want.size() == 2)
	var t0 = g.time
	var wi = 0
	for i in g.choices.size():
		if g.choices[i] != g.want[0]:
			wi = i
	var wr = g.choice_rect(wi)
	await _click_at(Vector2(wr.x + wr.w * 0.5, wr.y + wr.h * 0.5 + oy))
	_check("what comes next: a wrong tap costs time and no points", g.score == 12 and g.time < t0 - 2.5 and g.filled == 0)
	await _end_game()

	main.ui.place_menu(G.place("library"))
	await _wait(0.1)
	_check("the library offers both jobs and a Read a book button", _find_btn(main.ui.modal, "Read a book") != null
		and _find_btn(main.ui.modal, "what comes next") != null and _find_btn(main.ui.modal, "find the pairs") != null)
	await _click("Read a book")
	await _wait(0.1)
	var Books = load("res://scripts/ui/books.gd")
	var all_books = Books.LIST.size() >= 12
	for bk in Books.LIST:
		all_books = all_books and _find_btn(main.ui.modal, bk.title) != null and bk.pages.size() >= 8
	_check("the shelf shows all %d books" % Books.LIST.size(), all_books)
	G.save.needs.fun = 40.0
	await _click("Three Little Pigs")
	await _wait(0.1)
	var pg = Books.find("pigs").pages
	main.ui.spoken = ""
	await _click("Read to me")
	await _wait(0.1)
	_check("Read to me reads the title and the first page aloud", main.ui.read_aloud and main.ui.spoken.begins_with("The Three Little Pigs.") and main.ui.spoken.ends_with(pg[0][1])
		and _find_btn(main.ui.modal, "Stop reading") != null)
	await _click("Next")
	await _wait(0.1)
	_check("with reading on, turning the page reads the new page", main.ui.spoken == pg[1][1])
	print("VOICE available=%s picked='%s' of %s" % [main.ui.tts_ok(), main.ui._pick_voice(), DisplayServer.tts_get_voices().map(func(vc): return vc.get("name", "")) if main.ui.tts_ok() else []])
	main.ui.spoken = ""
	await _click("Stop reading")
	await _wait(0.1)
	await _click("Back")
	await _wait(0.1)
	_check("Stop reading turns the voice off", not main.ui.read_aloud and main.ui.spoken == "" and _find_btn(main.ui.modal, "Read to me") != null)
	var pages = pg.size()
	for k in pages - 1:
		await _click("Next")
		await _wait(0.05)
	_check("a book can be read page by page to the last page", _find_btn(main.ui.modal, "The End") != null and _find_btn(main.ui.modal, "Next") == null)
	await _click("Back")
	await _wait(0.05)
	_check("Back turns to the page before", _find_btn(main.ui.modal, "Next") != null)
	await _click("Next")
	await _wait(0.05)
	await _click("The End")
	await _wait(0.1)
	_check("finishing a book marks it with a star and is fun", G.save.get("read", []) == ["pigs"] and G.need("fun") > 50.0
		and _find_btn(main.ui.modal, "⭐") != null and "Three Little Pigs" in _find_btn(main.ui.modal, "⭐").text)
	await _click("✖")


## Art class at school, and the scrapbook the pictures go into.
func _check_art_rotation() -> void:
	# Resize an isolated game surface without resizing the test runner's window.
	var surface := SubViewport.new()
	surface.size = Vector2i(960, 668)
	add_child(surface)
	var mini = preload("res://scripts/minigames/mini.gd").new()
	surface.add_child(mini)
	mini.begin("art_paint")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(surface.size) * 0.5
	mini._unhandled_input(press)
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.position = press.position + Vector2(15, 0)
	mini._unhandled_input(move)
	var paint = mini.game
	_check("a held brush is drawing before rotation", mini.pressed and paint.pts == 2)
	surface.size = Vector2i(960, 1381)
	move.position = Vector2(surface.size) * 0.5
	mini._unhandled_input(move)
	_check("rotating a held brush ends the stroke without joining the two layouts",
		paint.stacked and not mini.pressed and paint.cur == null and paint.pts == 2)
	press.position = move.position
	mini._unhandled_input(press)
	mini._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	move.position += Vector2(30, 0)
	mini._unhandled_input(move)
	_check("a new press starts a separate stroke and focus loss releases it",
		not mini.pressed and paint.strokes.size() == 2 and paint.pts == 3)
	paint._tool(0)
	_check("undo after rotation preserves the original line", paint.strokes.size() == 1 and paint.pts == 2)
	mini.begin("art_dots")
	var dots = mini.game
	press.position = mini.get_global_transform_with_canvas() * (dots.o() + dots.dots[0])
	mini._unhandled_input(press)
	surface.size = Vector2i(960, 668)
	move.position = mini.get_global_transform_with_canvas() * (dots.o() + dots.dots[1])
	mini._unhandled_input(move)
	_check("Dot to Dot keeps the first dot and waits for a new press after rotation",
		dots.at == 1 and dots.finger == null and not mini.pressed)
	surface.queue_free()


func _flow_art() -> void:
	var G5 = load("res://scripts/minigames/games_art.gd")
	G.save["scrap"] = []
	if G.school_level() == "":
		G.save["schoolLevel"] = "easy"
	main.ui.place_menu(G.place("school"))
	await _wait(0.1)
	await _click("Art Class")
	await _click("Back to School")
	_check("Art Class can return directly to School", _find_btn(main.ui.modal, "Music Class") != null)
	await _click("Art Class")
	_check("school has an art class: paint, trace and dot to dot", _find_btn(main.ui.modal, "Paint") != null and _find_btn(main.ui.modal, "Trace") != null and _find_btn(main.ui.modal, "Dot to dot") != null)
	await _click("Paint")
	await _click("Start")
	await _wait(0.1)
	var g = main.mini.game
	var o: Vector2 = g.o()
	_check("painting: no clock, and an idea of what to paint", main.scene == "mini" and main.mini.gid == "art_paint" and g.no_timer and g.idea != "")
	_check_art_rotation()
	g.down(o.x + 60.0, o.y + 60.0)
	for k in 20:
		g.move(o.x + 60.0 + k * 12.0, o.y + 60.0 + k * 8.0)
	g.up()
	var r = g.swatch(3)
	g.down(r.x + 10.0, r.y + 10.0)
	g.up()
	r = g.size_rect(2)
	g.down(r.x + 10.0, r.y + 10.0)
	g.up()
	g.down(o.x + 200.0, o.y + 300.0)
	g.move(o.x + 300.0, o.y + 320.0)
	g.up()
	_check("painting: a finger paints lines in the colour and brush that were picked", g.strokes.size() == 2 and g.strokes[0].p.size() > 10
		and g.strokes[1].c == g.COLS[3] and g.strokes[1].w == g.SIZES[2])
	r = g.tool_rect(0)
	g.down(r.x + 5.0, r.y + 5.0)
	var after_undo = g.strokes.size()
	r = g.tool_rect(2)
	g.down(r.x + 5.0, r.y + 5.0)
	var after_clear = g.strokes.size()
	r = g.tool_rect(0)
	g.down(r.x + 5.0, r.y + 5.0)
	_check("painting: Undo takes back a line, Clear empties the paper, and Undo brings it back", after_undo == 1 and after_clear == 0 and g.strokes.size() == 1)
	r = g.tool_rect(1)
	g.down(r.x + 5.0, r.y + 5.0)
	_check("painting: Fill colours the whole paper", g.fill == g.COLS[3])
	r = g.done_rect()
	g.down(r.x + 10.0, r.y + 10.0)
	await _wait(0.2)
	_check("finishing a picture asks whether to keep it", G.modal and _find_btn(main.ui.modal, "Keep it") != null and _find_btn(main.ui.modal, "Don't keep") != null)
	var idea0: String = g.idea
	await _click("Keep it")
	_check("keeping it puts the picture in the scrapbook", G.scrap().size() == 1 and G.scrap()[0].k == "paint" and G5.Easel.unpack(G.scrap()[0].s).size() == 1 and G.scrap()[0].f == g.COLS[3])
	await _click("Make another")
	await _wait(0.1)
	g = main.mini.game
	_check("the next painting comes with a different idea", main.scene == "mini" and g.idea != idea0 and g.strokes.is_empty())
	r = g.done_rect()
	g.down(r.x + 10.0, r.y + 10.0)
	await _wait(0.2)
	_check("an empty paper cannot be kept", G.modal and _find_btn(main.ui.modal, "Keep it") == null and G.scrap().size() == 1)
	await _click("Done")

	main.start_game("art_trace")
	await _wait(0.1)
	g = main.mini.game
	o = g.o()
	_check("tracing: a faint picture to go over (%s)" % g.pic.n, g.guide.size() > 40 and g.cover == 0.0)
	for line in [G5.Pics.closed(g.pic.out)] + g.pic.ex:
		g.down(o.x + line[0].x, o.y + line[0].y)
		for i in range(1, line.size()):
			for k in range(1, 11):
				var p = line[i - 1].lerp(line[i], k / 10.0)
				g.move(o.x + p.x, o.y + p.y)
		g.up()
	_check("tracing: going over the lines fills the meter (%d%%)" % int(g.cover * 100.0), g.cover > 0.9)
	r = g.done_rect()
	g.down(r.x + 10.0, r.y + 10.0)
	await _wait(0.2)
	_check("tracing: more of the lines traced means more stars (%d)" % g.score, g.score >= 6)
	await _click("Don't keep")
	_check("choosing not to keep leaves the scrapbook as it was", G.scrap().size() == 1 and _find_btn(main.ui.modal, "Done") != null)
	await _click("Done")

	# Reproduce every random starting corner and both windings, including the Heart.
	var art = load("res://scripts/minigames/games_art.gd")
	var cases := 0
	var failures_found := 0
	for picture in art.Pics.all():
		for start in picture.out.size():
			for direction in [-1, 1]:
				var dots = art.make("art_dots")
				dots.pic = picture
				for n in picture.out.size():
					dots.dots.append(picture.out[posmod(start + direction * n, picture.out.size())])
				var wrong: Vector2 = dots.o() + dots.dots[2]
				dots.down(wrong.x, wrong.y)
				dots.move(wrong.x + 3, wrong.y)
				dots.up()
				if dots.at != 0:
					failures_found += 1
				for point in dots.dots:
					dots._dot(point)
				if not dots.joined:
					failures_found += 1
				cases += 1
	_check("all %d dot layouts reject a wrong start and accept the full path" % cases, cases >= 422 and failures_found == 0)
	main.start_game("art_dots")
	await _wait(0.1)
	g = main.mini.game
	o = g.o()
	g.down(o.x + g.dots[2].x, o.y + g.dots[2].y)
	g.move(o.x + g.dots[2].x + 3.0, o.y + g.dots[2].y)
	g.up()
	_check("dot to dot: the dots must be joined in order, starting at 1", g.dots.size() == g.pic.out.size() and g.at == 0 and g.strokes.is_empty())
	for i in g.dots.size():
		g.down(o.x + g.dots[i].x, o.y + g.dots[i].y)
		g.up()
	_check("dot to dot: joining every dot shows the picture (%s)" % g.pic.n, g.joined)
	g.down(o.x + 200.0, o.y + 200.0)
	g.move(o.x + 240.0, o.y + 230.0)
	g.up()
	_check("dot to dot: the finished picture can be coloured in", g.strokes.size() == 1)
	r = g.done_rect()
	g.down(r.x + 10.0, r.y + 10.0)
	await _wait(0.2)
	await _click("Keep it")
	_check("dot to dot: the kept page remembers which picture it was", G.scrap().size() == 2 and G.scrap()[1].k == "dots" and G.scrap()[1].pic == g.pic.n)
	await _click("Done")
	G5.Games.Bag.bags.erase("art_dots")
	var starts = {}
	for k in 12:
		var d = G5.make("art_dots")
		d.init()
		starts[d.pic.n] = true
	_check("dot to dot: a different picture each time (%d in 12 goes)" % starts.size(), starts.size() == 12)

	# the scrapbook holds 50 pages, and even 50 pages full of paint fit in the save
	var big = []
	for k in 28:
		var pts = PackedVector2Array()
		for q in 50:
			pts.append(Vector2(q * 8.0, k * 15.0))
		big.append({"c": "#ff6b6b", "w": 14, "p": pts})
	for k in 60:
		G.scrap_add({"k": "paint", "pic": "", "f": "", "s": G5.Easel.pack(big), "n": "Test %d" % k})
	var bytes = Marshalls.raw_to_base64(var_to_bytes(G.save)).length()
	_check("the scrapbook stops at 50 pages: the oldest make room (save is %d letters)" % bytes, G.scrap().size() == 50 and G.scrap()[0].n == "Test 10" and G.scrap()[49].n == "Test 59" and bytes < 300000)
	var back = G5.Easel.unpack(G.scrap()[0].s)
	_check("a kept picture comes back out as it was painted", back.size() == 28 and back[3].p.size() == 50 and back[3].p[10].distance_to(Vector2(80, 45)) < 2.5)
	main.ui.scrapbook()
	await _wait(0.1)
	_check("the scrapbook opens on the newest page", _find_btn(main.ui.modal, "Take out") != null and _find_btn(main.ui.modal, "▶").disabled and not _find_btn(main.ui.modal, "◀").disabled)
	await _click("◀")
	await _click("Take out")
	await _click("Take it out")
	_check("a page can be taken out", G.scrap().size() == 49 and G.scrap()[48].n == "Test 59" and G.scrap()[47].n == "Test 57")
	await _click("✖")
	G.save["scrap"] = []


## The architect builds a bridge and three travellers try it out.
func _can_build(g) -> bool:
	# Use the actual placement tools and strength display, independently of the budget solver.
	var w: int = g.WHO[g.crew[2]][2]
	for mask in 1 << (g.n-1):
		g.spans.fill(-1)
		g.pillars.fill(false)
		g.tool = 3
		for j in g.n-1:
			if j != g.channel and mask & (1 << j): g._pillar(j,0,0)
		for i in g.n:
			for mat in 3:
				if mat != g.blueprint.get(i,mat): continue
				g.tool = mat
				g._span(i,0,0)
				if g.strength(i) >= w: break
		if range(g.n).all(func(i): return g.strength(i)>=w) and g.left()>=0: return true
	return false


func _flow_architect() -> void:
	main.ui.place_menu(G.place("jobs"))
	await _wait(0.1)
	await _click("Architect")
	await _click("Start")
	await _wait(0.1)
	var g = main.mini.game
	_check("architect: a bridge to build for three travellers, lightest first", main.scene == "mini" and main.mini.gid == "architect" and g.crew.size() == 3
		and g.WHO[g.crew[0]][2] < g.WHO[g.crew[1]][2] and g.WHO[g.crew[1]][2] < g.WHO[g.crew[2]][2])
	var heavy: int = g.WHO[g.crew[2]][2]
	_check("architect: there are enough parts to build it, but not many to spare (%d for weight %d)" % [g.budget, heavy], g.budget == g.cheapest(heavy) + 1 and g.left() == g.budget)
	var oy = main.mini.position.y
	# all wood: only the lightest can cross
	g.n = 2
	g.spans = [-1, -1]
	g.drop = [-1.0, -1.0]
	g.pillars = [false]
	g.rock = -1
	g.crew = [0, 3, 6]
	g.budget = 7
	var r = g.tool_rect(0)
	await _click_at(Vector2(r.x + 50.0, r.y + 30.0 + oy))
	for i in 2:
		r = g.span_rect(i)
		await _click_at(Vector2(r.x + r.w * 0.5, r.y + 30.0 + oy))
	_check("architect: tapping puts wood in, and each piece shows what it carries", g.spans == [0, 0] and g.strength(0) == 2 and g.left() == 5)
	r = g.tool_rect(3)
	await _click_at(Vector2(r.x + 50.0, r.y + 30.0 + oy))
	r = g.pillar_rect(0)
	await _click_at(Vector2(r.x + 32.0, r.y + 30.0 + oy))
	_check("architect: a pillar makes the pieces on both sides stronger", g.pillars[0] and g.strength(0) == 4 and g.strength(1) == 4 and g.left() == 4)
	r = g.test_rect()
	await _click_at(Vector2(r.x + 60.0, r.y + 30.0 + oy))
	var waited = 0.0
	while g.phase != "fall" and waited < 12.0 and g == main.mini.game:
		await _wait(0.1)
		waited += 0.1
	_check("architect: the walker and the cow cross, then the tractor is too heavy and a piece gives way", g.phase == "fall" and g.score == 2 and g.ti == 2 and (g.drop[0] >= 0.0 or g.drop[1] >= 0.0))
	waited = 0.0
	while g.job_n == 0 and waited < 5.0:
		await _wait(0.1)
		waited += 0.1
	_check("architect: then the next bridge starts", g.job_n == 1 and g.phase == "build" and g.spans.all(func(m): return m < 0))
	_check("a boat protects a real support slot", g.channel >= 0)
	g.tool = 3
	g._pillar(g.channel,0,0)
	_check("pillars cannot obstruct navigation", not g.pillars[g.channel])
	# built properly, everyone gets across
	var w: int = g.WHO[g.crew[2]][2]
	for i in g.n:
		g.spans[i] = 2
	for j in g.n - 1:
		g.pillars[j] = j != g.channel
	g.budget = 99
	_check("architect: steel on pillars carries the heaviest traveller", range(g.n).all(func(i): return g.strength(i) >= w))
	r = g.test_rect()
	await _click_at(Vector2(r.x + 60.0, r.y + 30.0 + oy))
	waited = 0.0
	while g.phase != "cheer" and waited < 16.0:
		await _wait(0.1)
		waited += 0.1
	_check("architect: a strong bridge holds all three and earns 2 more stars (score %d)" % g.score, g.phase == "cheer" and g.score == 5 + g.HOLD_STARS)
	# no parts left
	g.new_job()
	g.budget = 1
	g.tool = 2
	r = g.span_rect(0)
	g.down(r.x + 10.0, r.y + 30.0)
	_check("architect: a part that costs more than is left cannot be used", g.spans[0] == -1)
	var seen = {}
	for k in 30:
		g.job_n = k % 5
		g.new_job()
		seen["%d %s %d" % [g.n, str(g.crew), g.rock]] = true
		if not _can_build(g) or g.cheapest(g.WHO[g.crew[2]][2]) > g.budget or g.budget > 40:
			seen["broken"] = true
	_check("architect: the bridges differ, and each can always be built (%d kinds in 30)" % seen.size(), seen.size() >= 20 and not seen.has("broken"))
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")


## Games must not serve up the same thing again and again.
func _flow_fresh() -> void:
	var GS = load("res://scripts/minigames/games.gd")
	for key in ["words", "odd_clue"]:
		GS.Bag.bags.erase(key)
	var ok = true
	var last = -1
	var round_ = {}
	for k in 60:
		var i = GS.Bag.next("test_bag", 12)
		if i == last:
			ok = false
		last = i
		round_[i] = true
		if k % 12 == 11:
			if round_.size() != 12:
				ok = false
			round_ = {}
	_check("the mixing bag gives every item once before any comes back, and never the same twice running", ok)
	var w = GS.make("words")
	var words = {}
	for k in 30:
		w.gen()
		words[w.word] = true
	_check("spelling: 30 words in a row are all different", words.size() == 30)
	var q = GS.make("sums")
	var before = ""
	ok = true
	for k in 80:
		q.gen()
		if q.q.prompt == before:
			ok = false
		before = q.q.prompt
	_check("sums: the same sum never comes twice in a row", ok)
	G.save["trace"] = {}
	var letters = []
	for k in 5:
		var tr = GS.make("trace_abc")
		tr.init()
		letters.append_array(tr.items)
	var uniq = {}
	for l in letters:
		uniq[l] = true
	_check("tracing: lessons are mixed up, and 5 lessons cover 25 different letters", uniq.size() == 25 and letters.slice(0, 5) != ["A", "B", "C", "D", "E"])
	var odd = {}
	var o = GS.make("clue")
	for k in 18:
		o.gen()
		var pair = [o.pics[o.odd], o.pics[(o.odd + 1) % o.pics.size()]]
		pair.sort()
		odd[str(pair)] = true
	_check("spot the clue: 18 rounds use 18 different pairs", odd.size() == 18)
	var a = GS.make("race")
	a.init()
	var b = GS.make("race")
	b.init()
	_check("race track: the cones, stars and rivals are laid out differently each race", str(a.objs) != str(b.objs))


## The dentist and the doctor, each with a tray of tools.
func _flow_clinic() -> void:
	main.start_game("dentist")
	await _wait(0.1)
	var g = main.mini.game
	var oy = main.mini.position.y
	var kinds = {}
	var si = -1
	for i in 12:
		if g.teeth[i].d > 0.0:
			kinds[g.teeth[i].k] = true
			if g.teeth[i].k == "stain":
				si = i
	_check("dentist: a patient has stains, food and germs, so all three tools are needed", kinds.size() == 3 and g.left() >= 5)
	var r = g.rect(si)
	var p = Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5)
	var tr = g.tool_rect(1)
	await _click_at(Vector2(tr.x + 80.0, tr.y + 40.0 + oy))
	g.down(p.x, p.y)
	await _wait(0.9)
	g.up()
	_check("dentist: tapping the tray picks a tool, and the wrong tool cleans nothing", g.tool == 1 and g.teeth[si].d == 1.0 and g.score == 0)
	tr = g.tool_rect(0)
	await _click_at(Vector2(tr.x + 80.0, tr.y + 40.0 + oy))
	g.down(p.x, p.y)
	await _wait(0.9)
	g.up()
	_check("dentist: the brush scrubs a stained tooth clean", g.tool == 0 and g.teeth[si].d == 0.0 and g.score == 1)
	for i in 12:
		if g.teeth[i].d > 0.0:
			g.tool = ["stain", "food", "germ"].find(g.teeth[i].k)
			var ri = g.rect(i)
			g.down(ri.x + ri.w * 0.5, ri.y + ri.h * 0.5)
			await _wait(0.8)
			g.up()
	var sc = g.score
	_check("dentist: water washes food away and the polisher clears germs (%d teeth cleaned)" % sc, g.left() == 0 and sc >= 5)
	await _wait(1.5)
	_check("dentist: when every tooth sparkles the next patient sits down", g.left() >= 5 and g.score == sc)
	await _end_game()

	main.start_game("doctor")
	await _wait(1.4)
	g = main.mini.game
	_check("doctor: a patient walks in and says what is wrong", g.phase == "wait" and g.ails.size() == 1)
	var need: int = g.ail().tool
	var t0 = g.time
	tr = g.tool_rect((need + 1) % 6)
	await _click_at(Vector2(tr.x + tr.w * 0.5, tr.y + 40.0 + oy))
	await _wait(1.3)
	_check("doctor: the wrong tool costs time and does not help", g.score == 0 and g.time < t0 - 3.5 and g.phase == "wait")
	tr = g.tool_rect(need)
	await _click_at(Vector2(tr.x + tr.w * 0.5, tr.y + 40.0 + oy))
	await _wait(0.6)
	var was_treating = g.phase == "treat"
	await _wait(1.2)
	_check("doctor: the right tool goes to work and the patient feels better", was_treating and g.score == 1 and (g.phase == "happy" or g.phase == "out"))
	await _wait(2.8)
	_check("doctor: then the next patient walks in", g.phase == "wait" and g.ails.size() >= 1)
	g.ails = [1, 2]
	for k in 2:
		tr = g.tool_rect(g.ail().tool)
		await _click_at(Vector2(tr.x + tr.w * 0.5, tr.y + 40.0 + oy))
		await _wait(1.7)
		if k == 0:
			_check("doctor: a patient with two problems keeps the bandage and asks for the next thing", g.bandaged and g.ails == [2] and g.phase == "wait")
	_check("doctor: fixing both sends the patient home happy", g.score == 3 and g.ails.is_empty())
	await _end_game()


## The arcade's sports games and the park games, each played for a moment.
func _flow_sports() -> void:
	var oy = main.mini.position.y
	main.ui.arcade()
	await _wait(0.1)
	var all_there = true
	for nm in ["Balloon", "Whack", "Bowling", "Billiards", "Basketball", "Soccer", "Air Hockey", "Mini Racers"]:
		all_there = all_there and _find_btn(main.ui.modal, nm) != null
	_check("the arcade offers eight games", all_there)
	await _click("✖")
	var pets = G.save.pets
	G.save.pets = []
	main.ui.place_menu(G.place("park"))
	await _wait(0.1)
	_check("the park needs no pet: scavenger hunt, red light and hide and seek are there", _find_btn(main.ui.modal, "Scavenger") != null
		and _find_btn(main.ui.modal, "Red light") != null and _find_btn(main.ui.modal, "Hide and seek") != null and _find_btn(main.ui.modal, "Treat") == null)
	G.save.pets = pets
	main.ui.place_menu(G.place("park"))
	await _wait(0.1)
	_check("with a pet, the park also offers the two pet games", _find_btn(main.ui.modal, "Treat") != null and _find_btn(main.ui.modal, "Pet hide") != null)
	await _click("✖")

	main.start_game("mole")
	await _wait(0.1)
	var g = main.mini.game
	oy = main.mini.position.y
	g.pop_up(4, "mole")
	g.holes[4].up = 1.0
	await _click_at(Vector2(g.hole(4).x, g.hole(4).y - 40.0 + oy))
	_check("mole: bonking a mole scores", g.score == 1 and g.holes[4].bonk > 0.0)
	g.pop_up(0, "bunny")
	g.holes[0].up = 1.0
	var t0 = g.time
	await _click_at(Vector2(g.hole(0).x, g.hole(0).y - 40.0 + oy))
	_check("mole: bonking the bunny costs time and no points", g.score == 1 and g.time < t0 - 1.5)
	await _end_game()

	main.start_game("bowl")
	await _wait(0.1)
	g = main.mini.game
	g.pt = 0.0
	await _click_at(Vector2(g.cx(), 300.0 + oy))
	_check("bowling: the first tap stops the ball and starts the aiming arrow", g.phase == "aim")
	g.by = 0.0
	g.pt = 0.0
	g.ang = 0.0
	await _click_at(Vector2(g.cx(), 300.0 + oy))
	_check("bowling: the second tap rolls the ball", g.phase == "roll" and g.lane.rolling)
	await _wait(4.0)
	_check("bowling: a straight ball down the middle knocks pins over (%d down)" % g.score, g.score >= 6 and g.phase != "roll")
	g.lane.rack([])
	g.lane.start(0.0, 0.26)
	while g.lane.rolling:
		g.lane.step(0.05)
	_check("bowling: a ball rolled far off to the side ends in the gutter and hits nothing", g.lane.gutter and g.lane.count_up() == 10)
	await _end_game()

	main.start_game("pool")
	await _wait(0.1)
	g = main.mini.game
	g.cue().p = Vector2(520, 210)
	g.balls[1].p = Vector2(600, 290)
	var o = g.org()
	var dn = InputEventMouseButton.new()
	dn.button_index = MOUSE_BUTTON_LEFT
	dn.pressed = true
	dn.position = Vector2(o.x + 560.0, o.y + 250.0 + oy)
	get_viewport().push_input(dn, true)
	var mv = InputEventMouseMotion.new()
	mv.position = Vector2(o.x + 600.0, o.y + 290.0 + oy)
	get_viewport().push_input(mv, true)
	await _wait(0.1)
	_check("billiards: dragging aims the white ball", g.aiming and g.aim.distance_to(Vector2(600, 290)) < 3.0)
	var up = dn.duplicate()
	up.pressed = false
	up.position = mv.position
	get_viewport().push_input(up, true)
	await _wait(2.5)
	_check("billiards: letting go shoots, and the ball it hits drops into the corner hole", g.score == 1 and g.balls[1].inp and g.shots == 1 and g.next_ball == 2)
	g.balls[3].inp = true
	g._pocket(g.balls[3],Vector2.ZERO)
	g._settle()
	_check("an early number is returned without scoring",not g.balls[3].inp and g.score == 1 and g.next_ball == 2)
	g.two_players()
	g.in_shot = true
	g._settle()
	_check("a miss passes play to stripes",g.turn == 1 and g.remaining(0)==7 and g.remaining(1)==7)
	var eight = g.balls.filter(func(b): return b.c == 7)[0]
	g._pocket(eight,Vector2.ZERO)
	_check("an early eight loses", g.winner == 0)
	await _end_game()

	main.start_game("hoops")
	await _wait(0.1)
	g = main.mini.game
	g.m = g.g
	g.shoot()
	await _wait(1.1)
	_check("basketball: a shot from the green part of the bar goes in", g.score == 1)
	await _wait(0.6)
	g.m = clamp(g.g + 0.3, 0.0, 1.0) if g.g < 0.5 else g.g - 0.3
	g.shoot()
	await _wait(1.1)
	_check("basketball: a shot from outside the green misses", g.score == 1)
	await _end_game()

	main.start_game("goal")
	await _wait(0.1)
	g = main.mini.game
	g.kt = PI * 0.5     # the keeper is far to the right
	await _click_at(Vector2(g.cx() - 150.0, 220.0 + oy))
	await _wait(0.7)
	_check("soccer: a kick away from the keeper is a goal", g.score >= 1)
	await _wait(1.0)
	var sc = g.score
	g.kt = PI * 0.5
	await _click_at(Vector2(g.cx() + sin(g.kt) * 178.0, 240.0 + oy))
	await _wait(0.7)
	_check("soccer: a kick straight at the keeper activates the glove animation", g.score == sc and g.saved and g.k > 1)
	await _end_game()

	main.start_game("hockey")
	await _wait(0.1)
	g = main.mini.game
	g.pause = 0.0
	g.rink.pads[1] = Vector2(560, 40)
	g.rink.puck = Vector2(600, 170)
	g.rink.pv = Vector2(700, 0)
	await _wait(0.4)
	_check("air hockey: a puck into the robot's goal scores", g.score == 1 and g.robot == 0)
	g.pause = 0.0
	g.finger = Vector2(60, 40)
	g.rink.pads[0] = Vector2(60, 40)
	g.rink.puck = Vector2(40, 170)
	g.rink.pv = Vector2(-700, 0)
	await _wait(0.4)
	_check("air hockey: a puck into your own goal is a point for the robot", g.score == 1 and g.robot == 1)
	g.pause = 0.0
	g.rink.puck = Vector2(300, 100)
	g.rink.pv = Vector2(0, -500)
	g.finger = Vector2(200, 250)
	await _click_at(Vector2(g.org().x + 150.0, g.org().y + 200.0 + oy))
	await _wait(0.3)
	_check("air hockey: the pad follows the finger and the puck bounces off the wall", g.rink.pads[0].distance_to(Vector2(150, 200)) < 2.0 and g.rink.pv.y > 0.0)
	await _end_game()

	main.start_game("kart")
	await _wait(0.1)
	g = main.mini.game
	var x0 = g.car.p.x
	g.finger = Vector2(-150, 150)
	await _wait(2.6)
	_check("racing: the car drives towards the finger and its lap progress grows", g.car.p.x < x0 - 60.0 and g.car.prog > 0.2 and g.bots[0].prog > 0.1)
	g.car.p = Vector2(0, 0)
	g.car.sp = 250.0
	g.finger = Vector2(200, 0)
	await _wait(0.6)
	_check("racing: the grass in the middle is slow", g.car.sp < 130.0)
	g.car.prog = 3.0 * TAU - 0.01
	g.car.p = Vector2(30, 150)
	g.car.th = PI * 0.5 - 0.2
	g.finger = Vector2(-100, 150)
	await _wait(0.8)
	_check("racing: finishing 3 laps first wins (place %d)" % g.place, g.place == 1 and g.score == 6)
	await _end_game()

	main.start_game("hunt")
	await _wait(0.1)
	g = main.mini.game
	var pictures := {}
	var reachable := true
	for index in g.items.size():
		var find = g.items[index]
		pictures[find.pic] = true
		reachable = reachable and g.pick(Vector2(g.cx()+find.x,find.y)) == index
	_check("hunt illustrations are distinct and reachable", pictures.size()==44 and reachable)
	for wanted in g.want:
		var shape: int = g.items[wanted].pic % g.HuntArt.TYPES
		_check("each find has three color lookalikes", g.items.filter(func(p): return p.pic % g.HuntArt.TYPES == shape).size()==4)
	var it = g.items[g.want[0]]
	await _click_at(Vector2(g.cx() + it.x, it.y + oy))
	_check("scavenger hunt: tapping a thing on the card finds it", g.score == 1 and it.found)
	t0 = g.time
	it = g.items[5]
	await _click_at(Vector2(g.cx() + it.x, it.y + oy))
	_check("scavenger hunt: tapping something else costs time", g.score == 1 and g.time < t0 - 1.5 and not it.found)
	for k in [1, 2]:
		it = g.items[g.want[k]]
		await _click_at(Vector2(g.cx() + it.x, it.y + oy))
	await _wait(1.1)
	_check("scavenger hunt: finding all three brings a new card", g.score == 3 and not g.items[g.want[0]].found)
	await _end_game()

	main.start_game("redlight")
	await _wait(0.1)
	g = main.mini.game
	g.set_light("green")
	g.lt = 9.0
	g.down(300.0, 300.0)
	await _wait(0.5)
	_check("red light: holding down on green runs forward", g.pos > 0.08)
	g.up()
	var p0 = g.pos
	g.set_light("red")
	g.lt = 9.0
	await _wait(0.6)
	_check("red light: standing still on red is safe", g.pos == p0 and g.caught == 0.0)
	g.down(300.0, 300.0)
	await _wait(0.15)
	_check("red light: running on red sends you back to the start", g.pos == 0.0 and g.caught > 0.0)
	g.set_light("green")
	g.lt = 9.0
	g.caught = 0.0
	g.down(g.cx(),310)
	g.move(g.cx()+90,310)
	g.move(g.cx()+90,210)
	_check("runner can sidestep and jump during the same press",g.lane==1 and g.air>0)
	g.up()
	g.touch(0,Vector2(g.cx(),300),true)
	g.touch(1,Vector2(g.cx()-119,490),true)
	g.release_finger(1)
	_check("runner keeps running while a second thumb steers",g.run and g.lane==0)
	g.release_finger(0)
	_check("lifting the running thumb stops movement",not g.run)
	g.lane = 0
	g.across = 0.0
	g.air = 0.0
	g.rows[0].log = 0
	g.pos = g.rows[0].at-.004
	g.down(g.cx(),320)
	await _wait(.12)
	_check("a log stops a grounded runner",g.caught>0 and g.pos<g.rows[0].at)
	g.caught = 0
	g.pos = g.rows[0].at-.02
	g.down(g.cx(),320)
	g.move(g.cx(),210)
	await _wait(.19)
	_check("jumping clears the same obstacle", g.rows[0].passed and g.caught==0)
	for row in g.rows: row.passed = true
	g.pos = 0.97
	g.down(300.0, 300.0)
	await _wait(0.3)
	_check("red light: reaching the finish line scores", g.score == 1)
	g.up()
	await _end_game()

	main.start_game("hide")
	await _wait(0.1)
	g = main.mini.game
	var sp = g.spot_pos(g.who[0].spot)
	await _click_at(Vector2(sp.x, sp.y - 60.0 + oy))
	_check("park hide and seek: tapping a friend's hiding place finds them", g.score == 1 and g.who[0].found)
	var empty = -1
	for k in g.SPOTS.size():
		if g.hider_at(k) < 0:
			empty = k
	t0 = g.time
	sp = g.spot_pos(empty)
	await _click_at(Vector2(sp.x, sp.y - 60.0 + oy))
	_check("park hide and seek: an empty hiding place costs time", g.score == 1 and g.time < t0 - 2.5)
	g.next_peek = 0.01
	await _wait(0.2)
	_check("park hide and seek: a friend who is still hiding peeks out", g.peek >= 1)
	await _end_game()


func _check_music() -> void:
	var music = preload("res://scripts/core/music.gd")
	var band = preload("res://scripts/core/score_player.gd").new()
	var valid := true
	var districts := {}
	for level in range(1, 6):
		for night in [false, true]:
			var id = music.song_for("city", level, "", night, false)
			districts[id] = true
	_check("all five districts have distinct daytime and night arrangements", districts.size() == 10)
	var themes = music.SONGS.keys() + music.Areas.THEMES.keys()
	for id in themes:
		var song: Dictionary = music.score(id)
		valid = valid and song.lead.size()%8 == 0 and song.bass.size()*4 == song.lead.size() \
			and band.ROOTS.has(song.solo) and band.ROOTS.has(song.reply) and band.GROOVES.has(song.style) \
			and band._harmony(song).size() == song.lead.size()/8 and song.pulse > 0
	_check("all %d background scores have full bars, instruments and matching harmonies" % themes.size(), valid)
	valid = true
	for voice in band.ROOTS:
		var audio = band.sample(voice)
		valid = valid and audio != null and audio.get_length() > 0 and audio.loop_mode == AudioStreamWAV.LOOP_DISABLED
		if band.ALTERNATES.has(voice): valid = valid and band.sample(voice+"_alt") != null
	_check("all sampled instruments and registers load", valid)
	for name in preload("res://scripts/world/home_play.gd").ROOMS:
		_check("room music for " + name, music.song_for("home",1,"",false,false,"room_"+name) == name)
	for name in preload("res://scripts/world/adventure_data.gd").DESTINATIONS:
		_check("outing music for " + name, music.song_for("city",1,"",false,false,"outing_"+name) == name)
	for name in ["bakery","grocery","salon","daycare","greenhouse","garden","playground"]:
		_check("shop or outdoor music for " + name, music.song_for("city",1,"",false,false,"town_"+name) == name)
	for name in G.PLACE_GAMES:
		_check("music follows the player inside " + name, music.song_for("city",1,"",false,false,"venue_"+name) == name)
	for name in ["house1","house2","house3","house4","cottage","mansion","garden_house","hilltop_estate"]:
		_check("own music at " + name, music.song_for("home",1,"",false,false,"",name) == name)
	for game in ["grocery","chef","farm","fish"]:
		var expected = music.ACTIVITIES[game]
		_check("a consistent tune for " + game + " and its shared game",
			music.song_for("mini",1,game,false,false) == expected and music.song_for("mini",1,"p_"+game,false,false) == expected)
	_check("piano and recording activities have a quiet backing", music.song_for("mini",1,"piano_twinkle",false,false) == music.SILENT
		and music.song_for("city",1,"",false,false,"town_music") == music.SILENT)
	# Exercise the real voice pool with a deterministic clock, including several
	# entrances close together. Use isolated voices so the live mix stays intact.
	band.setup(Snd, Snd._audio_player)
	for i in 80: band.tick(1.0 / 60, "downtown", 0)
	var street = band.parts[band.active]
	var position: int = street.step
	for i in 15: band.tick(1.0 / 60, "downtown", 0)
	_check("refreshing the same location continues its melody", street.step > position)
	for i in 39: band.tick(1.0 / 60, "grocery", 0)
	var room = band.parts[band.active]
	_check("entering Grocery crossfades both scores", street.volume > 0 and street.volume < 1 and room.volume > 0 and room.volume < 1)
	for i in 60: band.tick(1.0 / 60, "grocery", 0.9)
	_check("old part goes quiet while a fanfare lowers the new backing", street.volume == 0 and room.fade == 1 and room.volume < 0.4)
	for name in ["bakery","farm","cafe","hilltop","kitchen"]:
		for i in 8: band.tick(1.0 / 60, name, 0)
	for i in 100: band.tick(1.0 / 60, "kitchen", 0)
	_check("rapid travel settles at the final room using the same players", band.parts[band.active].id == "kitchen"
		and band.parts[band.active].fade == 1 and band.voices.size() == band.VOICES and band.duck_gain == 1)
	for i in 30: band.tick(1.0 / 60, music.SILENT, 0)
	_check("entering piano practice fades every music voice out", band.voices.all(func(p): return not p.playing))
	band.silence()
	for voice in band.voices: voice.queue_free()


func _check_jingles() -> void:
	var valid := true
	for key in Snd.JINGLES:
		var clip: AudioStreamWAV = Snd._jingle_stream(key)
		valid = valid and clip != null and clip.get_length() > 0.1 and clip.get_length() < 1.6 \
			and clip.loop_mode == AudioStreamWAV.LOOP_DISABLED and clip.mix_rate == Snd.RATE
	_check("all jingle clips load as short, non-looping game sounds", valid)
	G.save.sound = true
	G.save.effects = true
	G.save.instruments = false
	Snd.sfx("race_finish")
	var lead := Snd._featured
	var index := Snd.idx
	Snd.sfx("game_complete")
	_check("a specific finish plays without a second fanfare", lead != null and lead.playing and Snd.idx == index)
	Snd.sfx("good")
	index = Snd.idx
	Snd.sfx("good")
	_check("simultaneous scores only play once", Snd.idx == index)
	Snd._last_hit.good = Time.get_ticks_msec() - 200
	Snd.sfx("good")
	_check("fast scores answer in tune", Snd.players[index].stream == Snd._jingle_stream("streak") and Snd.players[index].pitch_scale > 1)
	Snd._last_hit.good = Time.get_ticks_msec() - 800
	Snd.sfx("good")
	_check("a pause resets the scoring phrase", Snd._streak_step == 0)
	for i in Snd.players.size() * 2:
		Snd.sfx("tap")
	_check("rapid actions preserve the finish and reset voice pitch", lead.stream == Snd._jingle_stream("race_finish")
		and Snd.players.all(func(p): return is_equal_approx(p.pitch_scale, 1.0)))
	G.save.effects = false
	Snd._stop_muted()
	index = Snd.idx
	Snd.sfx("gift")
	_check("muting Effects stops the whole jingle and releases the music", not lead.playing and Snd.idx == index and Snd._duck == 0)
	G.save.effects = true
	G.save.sound = false
	Snd.sfx("party_start")
	_check("the master sound switch also silences jingles", Snd.idx == index)


func _check_effects() -> void:
	var previous := [G.save.music, Snd.song_id, Snd.environment, Snd.ambience]
	var env := preload("res://scripts/core/ambience.gd").new()
	Snd.ambience = env
	env.setup(Snd, Snd._audio_player)
	var ok := true
	for key in Snd.EFFECTS.keys()+["shore","surf","leaves","crickets","warble","whistle","trill","simmer"]:
		var audio = env.clip(key)
		ok = ok and audio is AudioStreamWAV and audio.get_length() > .05 and audio.loop_mode == AudioStreamWAV.LOOP_DISABLED
	_check("all action sounds, surf and nature calls load",ok)
	G.save.music = false
	G.save.sound = true
	G.save.effects = true
	Snd.update_music("mini",3,"p_fish")
	Snd._process(.1)
	var first: AudioStream = env.voices[0].stream
	Snd.update_music("city",3,"","venue_beach")
	Snd._process(.1)
	_check("fishing and beach share the same swell with music off",env.area=="shore"
		and env.voices[0].playing and first==env.voices[0].stream and env.voices.filter(func(p):return p.playing).size()==1)
	_check("park birds give way to crickets after dark",env.for_area("park",false)=="park" and env.for_area("park",true)=="night")
	for i in 8: env.tick(.1,"park",0)
	_check("trees and a bird replace the waves",env.voices.filter(func(p):return p.playing and p.get_meta("area")=="park").size()==2)
	for zone in ["shore","night","park","kitchen"]:
		for i in 2: env.tick(.1,zone,0)
	for i in 8: env.tick(.1,"kitchen",.4)
	_check("quick changes leave only the kitchen with a quiet backing",env.voices.size()==4 and env._gain<.5
		and env.voices.all(func(p):return not p.playing or p.get_meta("area")=="kitchen"))
	for setting in ["effects","sound"]:
		G.save[setting]=false
		Snd._stop_muted()
		_check(setting+" immediately stops all ambient players",env.voices.all(func(p):return not p.playing))
		G.save[setting]=true
		Snd._process(.1)
	env.silence()
	for voice in env.voices: voice.queue_free()
	G.save.music=previous[0]
	Snd.song_id=previous[1]
	Snd.environment=previous[2]
	Snd.ambience=previous[3]


func _check_instrument_routing() -> void:
	var studio = preload("res://scripts/ui/town_studio.gd")
	var old_audio := [G.save.sound, G.save.effects, G.save.instruments]
	# The headless audio server has no voices. Give it the same player path as the game.
	var created := Snd.players.is_empty()
	if created:
		for i in 5:
			var voice := Snd._audio_player()
			Snd.add_child(voice)
			Snd.players.append(voice)
	var correct := true
	for master in [false, true]:
		G.save.sound = master
		for effects in [false, true]:
			G.save.effects = effects
			for instruments in [false, true]:
				G.save.instruments = instruments
				var before := Snd.idx
				Snd.sfx("tap")
				correct = correct and ((Snd.idx != before) == (master and effects))
				for note in [0, 1, 2, 3]:
					before = Snd.idx
					if note == 3:
						Snd.piano_note(0)
					else:
						studio._note(note)
					var played := Snd.idx != before
					correct = correct and (played == (master and instruments))
					if played:
						correct = correct and Snd.players[before].get_meta("instrument", false)
	_check("Studio drum, notes and piano follow Instruments while taps follow Effects and All audio overrides both", correct)
	_check_jingles()
	_check_effects()
	if created:
		for voice in Snd.players:
			voice.stop()
			voice.queue_free()
		Snd.players.clear()
		Snd.idx = 0
	G.save.sound = old_audio[0]
	G.save.effects = old_audio[1]
	G.save.instruments = old_audio[2]


func _flow_settings() -> void:
	_check_music()
	_check_instrument_routing()
	var old_save_path = G.save_path
	var old_device_path = G.device_settings_path
	var old_device = G.device_settings.duplicate()
	var played_save = G.save.duplicate(true)
	var suffix = str(Time.get_ticks_usec())
	G.save_path = "user://flow_settings_%s.dat" % suffix
	G.device_settings_path = "user://flow_settings_%s.cfg" % suffix
	var fixture := preload("res://scripts/tests/fixtures/pre_settings_save.gd")
	var file = FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(fixture.SAVE)
	file.close()
	G.load_game()
	_check("legacy save keeps Challenge, progress, unknown fields, and the mute switch", not G.is_relaxed()
		and G.save.coins == 287 and G.save.cityLevel == 2 and G.save.future_field.keep
		and is_equal_approx(G.need("food"), 17.0) and not G.audio_enabled("music") and not G.audio_enabled("effects"))
	var malformed = fixture.SAVE.duplicate(true)
	malformed.merge({"play_mode": 8, "music": "false", "effects": [], "needs": {"food": "bad", "sleep": 140, "fun": -20, "extra": 4}}, true)
	G.use_save(malformed)
	_check("invalid settings and needs fall back safely", not G.is_relaxed() and G.save.music and G.save.effects
		and G.need("food") == 80.0 and G.need("sleep") == 100.0 and G.need("fun") == 0.0 and G.save.needs.extra == 4)
	G.use_save(played_save)
	G.device_settings = G.DEVICE_DEFAULTS.duplicate()
	G.no_save = false
	main.go("title")
	main.ui.title_screen()
	await _wait(0.1)
	await _click("Grown-up settings")
	var entry: LineEdit = main.ui.modal.find_children("*", "LineEdit", true, false)[0]
	await _click("0")
	_check("the grown-up keypad accepts taps", entry.text == "0")
	await _click("OK")
	_check("the grown-up prompt rejects a wrong answer", main.ui._screen != "settings")
	for label in main.ui.modal.find_children("*", "Label", true, false):
		if " × " in label.text:
			var parts = label.text.split(" × ")
			entry.text = str(int(parts[0]) * int(parts[1]))
			break
	await _click("OK")
	_check("the correct answer opens grown-up settings", main.ui._screen == "settings")
	await _click("Relaxed play: Off")
	await _click("Background music: On")
	_check("music can be muted independently of sound effects", not G.audio_enabled("music") and G.audio_enabled("effects"))
	await _click("Background music: Off")
	await _click("Sound effects: On")
	_check("sound effects can be muted independently of music", G.audio_enabled("music") and not G.audio_enabled("effects"))
	await _click("Reduce motion: Off")
	await _click("Online access: On")
	_check("online access blocks LAN, relay, and profiles", not G.online_allowed() and not Net.host()
		and not Net.host_online() and not Net.join("ABCDEFG") and not Prof.available() and not Prof.busy)
	await _click("Done")
	_check("Done returns to the title screen", main.ui._screen == "title")
	G.load_game()
	G.load_device_settings()
	_check("play mode, sound, and device preferences survive reload", G.is_relaxed() and not G.save.effects
		and main.ui.reduced_motion() and not G.online_allowed())
	G.use_save(played_save)
	_check("loading a profile keeps device restrictions", main.ui.reduced_motion() and not G.online_allowed())
	G.save.play_mode = "relaxed"
	G.save.needs = {"food": 2.0, "sleep": 3.0, "fun": 4.0}
	main.start_city()
	var initial_clock = G.save.clock
	var needs = G.save.needs.duplicate()
	await _wait(0.35)
	G.need_add("food", -6.0)
	_check("Relaxed pauses needs and fatigue while the clock keeps running", G.save.needs == needs
		and not G.is_worn_out() and G.is_happy() and G.low_need() == "" and G.save.clock > initial_clock)
	for scene in ["city", "home", "mall"]:
		main.go(scene)
		var world = main.get(scene)
		world.px = 250.0
		G.move = 1
		await _wait(0.22)
		G.move = 0
		_check("Relaxed keeps normal walking speed in %s" % scene, world.px > 300.0)
	main.go("city")
	main.start_game("teacher")
	var game = main.mini.game
	var started_at = game.time
	await _wait(0.25)
	_check("Relaxed keeps optional challenge timers", game.time < started_at)
	var before_coins = G.save.coins
	main.game_finished("teacher", game, 8)
	_check("Relaxed jobs keep their bonus and avoid need costs", G.save.coins == before_coins + 10
		and G.save.needs == needs)
	main.leave_game()
	G.save.play_mode = "challenge"
	await _wait(0.2)
	_check("switching back restores need decay and fatigue", G.need("food") < needs.food and G.is_worn_out())
	G.no_save = true
	_remove_test_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.device_settings_path))
	G.save_path = old_save_path
	G.device_settings_path = old_device_path
	G.device_settings = old_device


func _flow_kitchen() -> void:
	const Props = preload("res://scripts/world/kitchen_props.gd")
	for dish in Props.RECIPES:
		var ids: Array = dish.needs.duplicate()
		ids.reverse()
		var batch := Props.empty()
		for food in ids:
			var source := "fridge" if food in Props.SUPPLIES.fridge else "cupboard"
			batch = Props.move(batch, {"slot":source,"index":0,"id":food},dish.at).state
		_check("recipe works in reverse order and survives loading: " + dish.makes, Props.prepare(batch)[dish.at] == [dish.makes])
	var malformed = Props.prepare({"counter": [5, "milk", "strawberry", "bread", "lemon", "cheese"],
		"plate": "sandwich", "blender": ["missing", {"id": "milk"}], "unknown": ["cake"]})
	_check("kitchen saves allow only known props and bounded slots", malformed.counter == ["milk", "strawberry", "bread", "lemon"]
		and malformed.plate.is_empty() and malformed.blender.is_empty() and not malformed.has("unknown"))
	G.save.kitchen = Props.empty()
	var coins = G.save.coins
	main.go("home")
	await _wait(0.1)
	main.open_kitchen()
	await _wait(0.15)
	var room = main.ui.modal.find_child("KitchenRoom", true, false)
	_check("entering the worktop selects kitchen music", Snd.song_id == "kitchen")
	_check("the player's home opens the free kitchen", room != null and main.scene == "home")
	if room == null:
		return
	var origin: Transform2D = room.get_global_transform_with_canvas()
	await _click_at(origin * Vector2(540,160))
	_check("tapping a cookbook page shows another illustrated dish",room.page == 1)
	await _drag_at(origin*Vector2(270,105),origin*Vector2(530,105))
	_check("swiping back returns to the first recipe",room.page == 0)
	await _click_at(origin * Vector2(98, 30))
	await _click_at(origin * Vector2(54, 93))
	await _click_at(origin * Vector2(441, 275))
	await _click_at(origin * Vector2(117, 93))
	await _click_at(origin * Vector2(441, 275))
	_check("tap-to-move blends milk and strawberry", G.save.kitchen.blender == ["smoothie"])
	await _click("Undo")
	_check("undo restores the ingredients before the recipe", G.save.kitchen.blender == ["milk"])
	await _click_at(origin * Vector2(704, 30))
	await _wait(0.42)
	_check("the cupboard opens and the fridge shuts",room.doors.cupboard == 1.0 and room.doors.fridge == 0.0)
	await _click_at(origin * Vector2(639, 93))
	await _click_at(origin * Vector2(306, 295))
	await _click_at(origin * Vector2(702, 93))
	await _click_at(origin * Vector2(306, 295))
	_check("bread and cheese make a sandwich on the plate", G.save.kitchen.plate == ["sandwich"])
	await _drag_at(origin * Vector2(765, 93), origin * Vector2(600, 289))
	_check("dragging batter into the oven makes cake", G.save.kitchen.oven == ["cake"])
	await _drag_at(origin * Vector2(600, 292), origin * Vector2(20, 422))
	_check("dropping outside the worktop preserves the prop", G.save.kitchen.oven == ["cake"])
	await _touch_kitchen(origin * Vector2(98, 30))
	await _touch_kitchen(origin * Vector2(180, 93))
	await _touch_kitchen(origin * Vector2(745, 280))
	_check("touch controls can share a lemon for a silly face", room.reaction == "tongue")
	await _click_at(origin * Vector2(600, 294))
	await _click_at(origin * Vector2(745, 280))
	_check("sharing cake makes the character smile", room.reaction == "grin" and G.save.kitchen.oven.is_empty())
	await _click_at(origin * Vector2(117, 93))
	await _click_at(origin * Vector2(306, 295))
	_check("invalid combinations keep both props intact", G.save.kitchen.plate == ["sandwich", "strawberry"])
	await _click("Reset kitchen")
	await _click("Cancel")
	_check("cancel leaves the kitchen and props open", main.ui._screen == "kitchen" and G.save.kitchen.plate.size() == 2)
	await _click("Reset kitchen")
	await _click("Clear worktop")
	_check("confirmed reset clears the worktop without charging coins", G.save.kitchen == Props.empty() and G.save.coins == coins)
	await _click("Undo")
	var saved = G.save.kitchen.duplicate(true)
	await _click("✖")
	main.go("city")
	var old_path = G.save_path
	G.save_path = "user://flow_kitchen_%s.dat" % Time.get_ticks_usec()
	G.no_save = false
	G.save_game()
	G.load_game()
	G.no_save = true
	_remove_test_save()
	G.save_path = old_path
	main.go("home")
	await _wait(0.1)
	main.open_kitchen()
	await _wait(0.15)
	room = main.ui.modal.find_child("KitchenRoom", true, false)
	_check("kitchen props survive changing scenes, saving, and reopening", room != null and room.kitchen == saved and saved.plate.size() == 2)
	await _click("✖")
	await _flow_bubble_bath()
	main._visit = G.NEIGHBORS.mimi
	main.go("home")
	await _wait(0.1)
	_check("the player's kitchen stays local to their own home", _find_btn(main.ui.root, "Kitchen") == null)


func _flow_bubble_bath() -> void:
	var look := G.me().duplicate(true)
	var before: Dictionary = G.save.kitchen.duplicate(true)
	preload("res://scripts/ui/home_rooms.gd").open(main.ui,"bathroom")
	await _wait(0.15)
	var panel = main.ui.modal.find_child("PlayFloor",true,false)
	await _click_at(panel.board.inside.get_global_transform_with_canvas()*Vector2(266,120))
	await _wait(0.15)
	var bath = main.ui.modal.find_child("BubbleBath",true,false)
	_check("the bath keeps the bathroom theme", Snd.song_id == "bathroom")
	_check("tapping the bathroom tub opens the face and hands wash",bath != null)
	if bath == null:
		main.ui.close()
		return
	var xf: Transform2D = bath.get_global_transform_with_canvas()
	await _touch_kitchen(xf*bath.SHOWER)
	_check("a rinse cannot skip the washing",bath.rinse<0)
	await _drag_at(xf*bath.SPOTS[0],xf*bath.SPOTS[1])
	await _touch_kitchen(xf*bath.SPOTS[2])
	await _touch_kitchen(xf*bath.SPOTS[3])
	_check("one sweep and two taps clean both cheeks and hands",bath.clean.count(true)==4)
	await _touch_kitchen(xf*bath.SHOWER)
	await _wait(1.4)
	_check("rinsing removes the suds and keeps the outfit and kitchen",bath.rinse>=1 and G.me()==look and G.save.kitchen==before)
	await _click("Done")
	_check("the bath returns to the bathroom",main.ui._screen=="room_bathroom")
	main.ui.close()


func _flow_character_tray() -> void:
	_demo_save()
	var older = G.save.duplicate(true)
	older.erase("character_places")
	G.use_save(older)
	_check("a legacy roster starts on the street", G.character_place(0) == "city" and G.character_place(1) == "city")
	var malformed = older.duplicate(true)
	malformed.character_places = ["home", 47, "home"]
	G.use_save(malformed)
	_check("tray locations are validated and bounded by the roster", G.save.character_places == ["home", "city"])
	G.use_save(older)
	main.start_city()
	await _wait(0.1)
	await _click("👤")
	_check("the street character button opens the tray", main.ui._screen == "character_tray")
	await _tap_tray_destination(1, "Home")
	_check("the tray moves the selected character home", main.scene == "home" and G.me().name == "Max"
		and main.home.player.data.name == "Max" and G.character_place(1) == "home" and G.character_place(0) == "city")
	await _click("👤")
	await _tap_tray_destination(0, "Street")
	_check("the tray can switch to a character on the street while another stays home", main.scene == "city"
		and G.me().name == "Annie" and G.character_place(1) == "home")
	await _click("👤")
	await _tap_tray_destination(1, "Street")
	_check("moving a character out of home places them by its door", main.scene == "city" and G.me().name == "Max"
		and G.character_place(1) == "city" and is_equal_approx(main.city.px, G.place("home").x))
	main.go("home")
	_check("ordinary home travel also updates the tray", G.character_place(1) == "home")
	var old_path = G.save_path
	G.save_path = "user://flow_character_tray_%s.dat" % Time.get_ticks_usec()
	G.no_save = false
	G.save_game()
	G.load_game()
	G.no_save = true
	_remove_test_save()
	G.save_path = old_path
	_check("tray locations survive saving and reopening the game", G.character_place(0) == "city" and G.character_place(1) == "home")
	main.go("title")
	main.ui.title_screen()
	await _wait(0.1)
	await _click("Play")
	var play_buttons = main.ui.modal.find_children("*", "Button", true, false).filter(func(button): return "▶ Play" in button.text)
	await _click_at(play_buttons[1].get_global_rect().get_center())
	_check("Play resumes the chosen character at their saved location", main.scene == "home" and G.me().name == "Max")
	await _click("👤")
	await _click("Edit characters")
	_check("the tray still opens the character editor", main.ui._screen == "chars")
	G.remove_character(0)
	_check("deleting another character keeps the selected character and their location", G.me().name == "Max"
		and G.save.active == 0 and G.character_place(0) == "home")


func _flow_portable_prop() -> void:
	_demo_save()
	var legacy = G.save.duplicate(true)
	legacy.erase("portable_prop")
	G.use_save(legacy)
	_check("older saves add a teddy at home", G.save.portable_prop == {"scene": "home", "x": 680.0, "carrier": -1})
	var invalid = legacy.duplicate(true)
	invalid.portable_prop = {"scene": "mall", "x": INF, "carrier": 6}
	G.use_save(invalid)
	_check("invalid teddy locations and carriers fall back safely", G.save.portable_prop == {"scene": "home", "x": 680.0, "carrier": -1})
	main.ui.close()
	main.go("home")
	await _wait(0.1)
	await _click_at(main.home.world.get_global_transform_with_canvas() * main.home._prop_spot())
	_check("a character must be close to pick up the teddy", G.save.portable_prop.carrier == -1)
	main.home.px = 640.0
	await _wait(0.1)
	await _click_at(main.home.world.get_global_transform_with_canvas() * main.home._prop_spot())
	_check("tapping the teddy at home picks it up", G.save.portable_prop.carrier == 0 and G.me().name == "Annie")
	await _click("Town")
	await _wait(0.5)
	_check("Annie carries the teddy through the home door to the street", main.scene == "city"
		and G.save.portable_prop.carrier == 0 and main.city._prop_spot() != null)
	await _click("👤")
	await _tap_tray_destination(1, "Street")
	_check("switching to Max keeps the teddy with Annie", G.me().name == "Max" and G.save.portable_prop.carrier == 0
		and main.city._prop_spot() == null and not G.toggle_portable_prop("city", main.city.px, 1.0, main.city._prop_bounds()))
	var old_path = G.save_path
	G.save_path = "user://flow_portable_%s.dat" % Time.get_ticks_usec()
	G.no_save = false
	G.save_game()
	G.load_game()
	_check("reloading with Max selected keeps Annie as the carrier", G.me().name == "Max"
		and G.save.portable_prop.carrier == 0 and main.city._prop_spot() == null)
	await _click("👤")
	await _tap_tray_destination(0, "Street")
	await _click_at(main.city.world.get_global_transform_with_canvas() * main.city._prop_spot())
	var dropped = G.save.portable_prop.duplicate()
	_check("tapping the held teddy puts it down on the street", dropped.scene == "city" and dropped.carrier == -1
		and absf(dropped.x - main.city.px) <= 57.0)
	main.go("home")
	_check("going home leaves the teddy on the street", main.home._prop_spot() == null)
	G.load_game()
	_check("a dropped teddy reloads in the same place", G.save.portable_prop == dropped)
	main.move_character(1, "city")
	main.city.px = dropped.x - 40.0
	await _wait(0.1)
	await _click_at(main.city.world.get_global_transform_with_canvas() * main.city._prop_spot())
	_check("Max can pick up the teddy after Annie puts it down", G.me().name == "Max" and G.save.portable_prop.carrier == 1)
	G.remove_character(0)
	_check("removing another character keeps the teddy with the same carrier", G.me().name == "Max" and G.save.portable_prop.carrier == 0)
	G.remove_character(0)
	_check("removing the carrier returns the teddy to its last resting spot", G.save.portable_prop == dropped)
	G.no_save = true
	_remove_test_save()
	G.save_path = old_path
	_demo_save()


func _tap_tray_destination(index: int, destination: String) -> void:
	var card = main.ui.modal.find_child("TrayCharacter%d" % index, true, false)
	var button = _find_btn(card, destination) if card != null else null
	_check("the tray offers %s for character %d" % [destination, index + 1], button != null)
	if button != null:
		await _click_at(button.get_global_rect().get_center())
		await get_tree().process_frame
		await get_tree().process_frame


func _flow_pet_brushing() -> void:
	_demo_save()
	var old_path = G.save_path
	G.save_path = "user://flow_pet_grooming_%s.dat" % Time.get_ticks_usec()
	var existing_pet = {"type": "dog", "name": "Biscuit", "color": "#c98f5a", "acc": "collar", "spots": true, "happy": 82}
	var legacy = G.save.duplicate(true)
	legacy.pets = [{"type": "cat", "name": "Peach", "color": "#fff4d5", "acc": "none", "happy": 45}, existing_pet.duplicate()]
	legacy.activePet = 1
	var file = FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	G.load_game()
	G.no_save = false
	_check("an existing saved pet can be brushed without new fields", G.my_pet() == existing_pet and not G.pet_groomed_today(G.my_pet(), "brush"))
	main.ui.close()
	main.go("home")
	await _wait(0.1)
	await _click("Pet care")
	await _click("Groom pet")
	var pad = main.ui.modal.find_child("PetBrushPad", true, false)
	_check("the home Groom pet button opens the saved active pet's panel", main.ui._screen == "pet_grooming"
		and pad != null and pad.pet.name == "Biscuit")
	if pad != null:
		var at: Transform2D = pad.get_global_transform_with_canvas()
		await _drag_at(at * Vector2(150, 120), at * Vector2(285, 120))
		await _click("Brush")
		_check("a swipe and a button tap each count one stroke without an early reward", pad.strokes == 2 and G.my_pet().happy == 82)
		await _click("Brush")
		_check("finishing a brush gives happiness to the existing active pet", pad.strokes == 3 and G.my_pet().happy == 94
			and G.pet_groomed_today(G.my_pet(), "brush") and G.save.pets[0] == legacy.pets[0] and G.save.coins == legacy.coins)
		await _click("Done")
		G.load_game()
		var groomed = G.my_pet().duplicate(true)
		_check("reloading keeps the grooming day and restores the happiness boost", groomed.happy == 94 and G.pet_groomed_today(groomed, "brush"))
		groomed.erase("brushed_day")
		groomed.happy = existing_pet.happy
		_check("brushing preserves the saved pet's appearance and name", groomed == existing_pet and G.save.activePet == 1)
		main.go("home")
		main.open_pet_grooming()
		await _wait(0.1)
		var labels = main.ui.modal.find_children("*", "Label", true, false)
		_check("the reopened panel shows today's saved brush status", labels.any(func(label): return "Brushed today" in label.text))
		for i in 3:
			await _click("Brush")
		_check("brushing again caps happiness at 100", G.my_pet().happy == 100)
		await _click("Done")
		main._visit = G.NEIGHBORS.otto
		main.go("home")
		main.open_pet_grooming()
		_check("grooming and fetch are available only at the player's own home", main.ui._screen != "pet_grooming"
			and not main.home._can_play_with_pet())
	G.no_save = true
	_remove_test_save()
	G.save_path = old_path
	_demo_save()


func _flow_pet_bathing() -> void:
	_demo_save()
	var old_path = G.save_path
	G.save_path = "user://flow_pet_bath_%s.dat" % Time.get_ticks_usec()
	var existing_pet = {"type": "cat", "name": "Peach", "color": "#fff4d5", "acc": "bow", "spots": true,
		"happy": 61, "brushed_day": G.save.day}
	var legacy = G.save.duplicate(true)
	legacy.pets.append(existing_pet.duplicate())
	legacy.activePet = 1
	var file = FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	G.load_game()
	G.no_save = false
	_check("an existing saved pet can start a bath with no bathing field", G.my_pet() == existing_pet
		and G.pet_groomed_today(G.my_pet(), "brush") and not G.pet_groomed_today(G.my_pet(), "bath"))
	main.ui.close()
	main.go("home")
	await _wait(0.1)
	await _click("Pet care")
	await _click("Groom pet")
	await _click("Bath time")
	var pad = main.ui.modal.find_child("PetBathPad", true, false)
	_check("Bath time opens for the saved active pet alongside brushing", pad != null and pad.pet.name == "Peach")
	if pad != null:
		await _click("Wet fur")
		var origin: Transform2D = pad.get_global_transform_with_canvas()
		await _drag_at(origin * Vector2(145, 118), origin * Vector2(284, 118))
		_check("wetting and soaping advance through the bath without an early reward", pad.step == 2
			and G.my_pet().happy == 61 and not G.pet_groomed_today(G.my_pet(), "bath"))
		await _click("Rinse")
		await _click("Done")
		G.load_game()
		_check("leaving before drying does not save an unfinished bath", G.my_pet() == existing_pet)
		main.go("home")
		main.open_pet_grooming()
		await _wait(0.1)
		await _click("Bath time")
		for label in ["Wet fur", "Add soap", "Rinse", "Dry off"]:
			await _click(label)
		_check("finishing the bath boosts happiness without changing brushing, coins, or the other pet", G.my_pet().happy == 76
			and G.pet_groomed_today(G.my_pet(), "bath") and G.my_pet().brushed_day == existing_pet.brushed_day
			and G.save.coins == legacy.coins and G.save.pets[0] == legacy.pets[0])
		await _click("Done")
		G.load_game()
		var bathed = G.my_pet().duplicate(true)
		_check("reloading restores the bath day and its happiness boost", bathed.happy == 76 and G.pet_groomed_today(bathed, "bath"))
		bathed.erase("bathed_day")
		bathed.happy = existing_pet.happy
		_check("bathing preserves the saved pet's name and appearance", bathed == existing_pet and G.save.activePet == 1)
		main.go("home")
		main.open_pet_grooming()
		await _wait(0.1)
		await _click("Bath time")
		var labels = main.ui.modal.find_children("*", "Label", true, false)
		_check("the reopened bath panel shows its saved status", labels.any(func(label): return "Bathed today" in label.text))
		await _click("Fur care")
		labels = main.ui.modal.find_children("*", "Label", true, false)
		_check("switching back still shows the pet's brushing status", labels.any(func(label): return "Brushed today" in label.text))
		await _click("Done")
	G.no_save = true
	_remove_test_save()
	G.save_path = old_path
	_demo_save()


func _flow_pet_fetch() -> void:
	_demo_save()
	var old_path = G.save_path
	G.save_path = "user://flow_pet_fetch_%s.dat" % Time.get_ticks_usec()
	var existing_pet = {"type": "dog", "name": "Maple", "color": "#c78958", "acc": "bow", "spots": true,
		"happy": 89, "brushed_day": G.save.day, "bathed_day": G.save.day}
	var legacy = G.save.duplicate(true)
	legacy.pets.append(existing_pet.duplicate())
	legacy.activePet = 1
	legacy["goals"] = {"day": legacy.day, "list": [{"id": "pet", "need": 1, "have": 0, "done": false}]}
	var file = FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	G.load_game()
	G.no_save = false
	main.ui.close()
	main.go("home")
	await _wait(0.1)
	var home = main.home
	main.ui.goals_screen()
	await _wait(0.15)
	await _click("Show on map")
	_check("the pet goal highlights the Park with its two pet games", main.ui._screen == "map" and main.ui._map_focus == "park")
	main.ui.close()
	await _wait(0.1)
	await _click("Pet care")
	await _click("Fetch")
	_check("Fetch opens for the active saved pet without a fetch field", home.fetch.active()
		and is_same(home.fetch.pet, G.my_pet()) and G.my_pet() == existing_pet)
	await _click_at(home.world.get_global_transform_with_canvas() * Vector2(650, home.FY + 12))
	_check("tapping the floor throws the ball without an early reward", home.fetch.landing == 650.0
		and home.fetch.active() and G.my_pet() == existing_pet)
	await _click_at(home.world.get_global_transform_with_canvas() * home._cancel_fetch_rect().get_center())
	_check("Cancel fetch stops the round without a reward", not home.fetch.active() and G.my_pet() == existing_pet)
	await _click("Pet care")
	await _click("Fetch")
	await _click_at(home.world.get_global_transform_with_canvas() * Vector2(650, home.FY + 12))
	main.go("city")
	await _wait(0.1)
	G.load_game()
	_check("leaving home cancels fetch without saving an unfinished round", not home.fetch.active() and G.my_pet() == existing_pet)
	_check("canceled and interrupted rounds leave the pet goal unpaid", G.goals_left() == 1 and G.save.coins == legacy.coins)
	main.go("home")
	await _play_fetch_round()
	_check("the pet chases the ball, returns to the player, and earns happiness", not home.fetch.active()
		and absf(home.pet_x - home.px) < 1.0 and G.my_pet().get("fetch_rounds", 0) == 1 and G.my_pet().happy == 97)
	G.load_game()
	var expected = existing_pet.duplicate()
	expected["fetch_rounds"] = 1
	expected.happy = 97
	_check("reloading keeps the fetch round, happiness, and existing pet details", G.my_pet() == expected and G.save.activePet == 1)
	_check("finishing fetch pays the pet goal once and leaves the other pet unchanged",
		G.goals_left() == 0 and G.save.coins == legacy.coins + G.GOAL_REWARD and G.save.pets[0] == legacy.pets[0])
	main.go("home")
	await _play_fetch_round()
	G.load_game()
	_check("fetch can be played again after reloading and caps happiness", G.my_pet().get("fetch_rounds", 0) == 2 and G.my_pet().happy == 100)
	_check("replaying fetch does not pay a completed pet goal twice", G.save.coins == legacy.coins + G.GOAL_REWARD and G.save.goals.list[0].have == 1)
	G.no_save = true
	_remove_test_save()
	G.save_path = old_path
	_demo_save()


func _play_fetch_round() -> void:
	var home = main.home
	await _wait(0.1)
	await _click("Pet care")
	await _click("Fetch")
	await _click_at(home.world.get_global_transform_with_canvas() * Vector2(650, home.FY + 12))
	for _attempt in range(60):
		if not home.fetch.active():
			break
		await _wait(0.05)


func _flow_pet_feeding() -> void:
	_demo_save()
	var old_path = G.save_path
	G.save_path = "user://flow_pet_feeding_%s.dat" % Time.get_ticks_usec()
	var existing_pet = {"type": "cat", "name": "Peach", "color": "#fff4d5", "acc": "bow",
		"happy": 61, "brushed_day": G.save.day, "bathed_day": G.save.day, "fetch_rounds": 2}
	var legacy = G.save.duplicate(true)
	legacy.erase("pet_bowl_full")
	legacy.pets.append(existing_pet.duplicate())
	legacy.activePet = 1
	var file = FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	G.load_game()
	G.no_save = false
	main.ui.close()
	main.go("home")
	await _wait(0.1)
	var home = main.home
	_check("an older saved pet starts with an empty food bowl", home._can_use_bowl()
		and not G.save.pet_bowl_full and G.my_pet() == existing_pet)
	var bowl: Vector2 = home._bowl_center()
	await _click("Pet care")
	await _click("Fill bowl")
	await _click_at(home.world.get_global_transform_with_canvas() * bowl)
	_check("the bowl fills once and the pet gets its reward only after eating", G.save.pet_bowl_full
		and G.my_pet() == existing_pet)
	main.go("city")
	G.load_game()
	_check("a filled bowl survives leaving home and reloading", G.save.pet_bowl_full and G.my_pet() == existing_pet)
	main.go("home")
	for _attempt in range(80):
		if not G.save.pet_bowl_full:
			break
		await _wait(0.05)
	_check("the pet walks to the bowl, eats, and gains happiness", not G.save.pet_bowl_full
		and absf(home.pet_x - bowl.x) < 40.0 and G.my_pet().happy == 71)
	G.load_game()
	var expected = existing_pet.duplicate()
	expected.happy = 71
	expected["fed_day"] = G.save.day
	_check("reloading restores the empty bowl and the active pet's meal and earlier activities",
		not G.save.pet_bowl_full and G.my_pet() == expected and G.save.activePet == 1)
	_check("feeding leaves coins and the other pet unchanged", G.save.coins == legacy.coins and G.save.pets[0] == legacy.pets[0])
	G.no_save = true
	_remove_test_save()
	G.save_path = old_path
	_demo_save()


func _drag_at(start: Vector2, finish: Vector2) -> void:
	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = start
	down.global_position = start
	get_viewport().push_input(down, true)
	await get_tree().process_frame
	var move = InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.position = finish
	move.global_position = finish
	get_viewport().push_input(move, true)
	await get_tree().process_frame
	down.pressed = false
	down.position = finish
	down.global_position = finish
	get_viewport().push_input(down, true)
	await get_tree().process_frame


func _touch_kitchen(at: Vector2) -> void:
	var synthetic = InputEventMouseButton.new()
	synthetic.device = InputEvent.DEVICE_ID_EMULATION
	synthetic.button_index = MOUSE_BUTTON_LEFT
	synthetic.position = at
	synthetic.global_position = at
	var touch = InputEventScreenTouch.new()
	touch.position = at
	for pressed in [true, false]:
		synthetic.pressed = pressed
		get_viewport().push_input(synthetic, true)
		touch.pressed = pressed
		get_viewport().push_input(touch, true)
		await get_tree().process_frame


func _remove_test_save() -> void:
	for suffix in ["", ".bak"]:
		var path: String = G.save_path + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func _flow_pet_water_and_bedtime() -> void:
	_demo_save()
	var old_path = G.save_path
	G.save_path = "user://flow_pet_water_bed_%s.dat" % Time.get_ticks_usec()
	var existing_pet = {"type": "cat", "name": "Peach", "color": "#fff4d5", "acc": "bow",
		"happy": 61, "fed_day": G.save.day, "fetch_rounds": 2}
	var legacy = G.save.duplicate(true)
	legacy.erase("pet_water_full")
	legacy.pets.append(existing_pet.duplicate())
	legacy.activePet = 1
	legacy.home.items.append({"id": "petbed", "x": 555.0})
	var file = FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	G.load_game()
	G.no_save = false
	main.ui.close()
	main.go("home")
	await _wait(0.1)
	var home = main.home
	_check("an older saved pet starts awake with an empty water bowl", not home._pet_is_resting()
		and not G.save.pet_water_full and G.my_pet() == existing_pet)
	var water: Vector2 = home._bowl_center(true)
	await _click_at(home.world.get_global_transform_with_canvas() * water)
	var bed: Vector2 = home._pet_bed_button(home._pet_bed_x()).get_center()
	await _click_at(home.world.get_global_transform_with_canvas() * bed)
	for _attempt in range(60):
		if home.pet.asleep:
			break
		await _wait(0.05)
	_check("the active pet settles in its bed while the water waits", home._pet_is_resting()
		and home.pet.asleep and G.save.pet_water_full and not G.save.pet_bowl_full and G.my_pet().happy == 61)
	main.go("city")
	G.load_game()
	main.go("home")
	await _wait(0.1)
	_check("a full water bowl and the active pet's bedtime survive reload", home._pet_is_resting()
		and G.save.pet_water_full and not G.save.pets[0].has("asleep"))
	await _click_at(home.world.get_global_transform_with_canvas() * bed)
	for _attempt in range(80):
		if not G.save.pet_water_full:
			break
		await _wait(0.05)
	_check("waking the pet lets it drink and gain happiness", not home._pet_is_resting()
		and not G.save.pet_water_full and G.my_pet().happy == 66)
	G.load_game()
	var expected = existing_pet.duplicate()
	expected.happy = 66
	expected["drank_day"] = G.save.day
	_check("reloading keeps the drink, happiness, and the pet's earlier progress", G.my_pet() == expected
		and not G.save.pet_water_full and G.save.pets[0] == legacy.pets[0] and G.save.coins == legacy.coins)
	main.go("home")
	await _wait(0.1)
	await _click_at(home.world.get_global_transform_with_canvas() * bed)
	home.toggle_item("petbed")
	G.load_game()
	_check("putting the bed away clears bedtime in the save", not G.my_pet().has("asleep") and not home.is_placed("petbed"))
	G.no_save = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.save_path))
	G.save_path = old_path
	_demo_save()


func _flow_home_phases() -> void:
	var test = load("res://scripts/tests/home_phases.gd").new()
	test.main = main
	add_child(test)
	await test.run("")
	failures += test.failures
	test.queue_free()


func _flow_mall_intro() -> void:
	G.no_save = true
	G.save = G.new_save()
	await _wait(0.25)
	await _click("Play")
	await _wait(0.25)
	await _click("Done")
	_check("creating a first character offers the tutorial", main.scene == "title" and main.ui._screen == "tutorial_choice")
	var greeting := main.ui.modal.find_child("WelcomeBall", true, false) as Control
	_check("Snowball appears before any travel instructions", greeting != null)
	if greeting != null:
		await _click_at(greeting.get_global_rect().get_center())
		_check("rolling the welcome ball leaves both choices available", _find_btn(main.ui.modal, "Skip to town") != null and _find_btn(main.ui.modal, "Play tutorial") != null)
	await _click("Play tutorial")
	_check("choosing the tutorial starts it in the mall", main.scene == "mall" and not G.modal
		and main.ui.mall_hint.visible and "Tap the floor" in main.ui.mall_hint_text.text)
	if main.scene != "mall":
		return
	await _click_at(Vector2(310, 472 + main.mall.position.y))
	await _wait(0.5)
	_check("walking advances to the shop prompt", "Tap the Clothes Shop" in main.ui.mall_hint_text.text)
	await _click_at(Vector2(440 - main.mall.cam, 170 + main.mall.position.y))
	await _wait(0.9)
	_check("tapping the storefront enters the shop and hides the tour prompt", main.ui._screen.begins_with("clothes")
		and not main.ui.mall_hint.visible)
	await _click("✖")
	_check("closing the shop teaches fast travel", main.ui.mall_hint.visible and "Tap Map" in main.ui.mall_hint_text.text)
	await _click("Map")
	await _wait(0.25)
	_check("opening the map finishes the tutorial", main.ui._screen == "map" and not G.save.has("mall_intro_pending"))
	await _click("Hospital")
	_check("a locked destination cannot be reached from the map", main.scene == "mall" and main.ui._screen == "map")
	await _click("Daycare")
	await _wait(0.55)
	_check("the map travels to an unlocked destination", main.scene == "city" and absf(main.city.px - G.place("daycare").x) < 5)
	G.save["mall_intro_pending"] = true
	main.return_to_title()
	await _wait(0.25)
	await _click("Play")
	_check("returning with an unfinished tutorial offers the choice again", main.ui._screen == "tutorial_choice")
	await _click("Play tutorial")
	_check("an interrupted tutorial can start again in the mall", main.scene == "mall" and main.ui.mall_hint.visible)
	await _click("Skip tour")
	_check("ending an active tour leaves the mall open for play", main.scene == "mall" and not main.ui.mall_hint.visible
		and not G.save.has("mall_intro_pending"))
	main.return_to_title()
	G.save = G.new_save()
	await _wait(0.25)
	await _click("Play")
	await _wait(0.25)
	await _click("Done")
	await _click("Skip to town")
	_check("skipping the tutorial starts play in town with the first character", main.scene == "city" and not G.modal
		and G.save.chars.size() == 1 and not G.save.has("mall_intro_pending"))
	main.return_to_title()
	await _wait(0.25)
	await _click("Play")
	_check("a skipped tutorial stays skipped when continuing", main.ui._screen == "chars")


func _flow_piano() -> void:
	_demo_save()
	for id: String in G.PIANO:
		var song: Dictionary = G.PIANO[id]
		var playable: bool = song.melody.size() > 0 and song.melody.all(func(note):
			return note[0] in range(13) and note[1] * song.beat > 2.0 * song.hit_window)
		_check("%s has playable notes and a school score" % song.title,
			playable and G.is_school_game(id) and G.score_groups.school.has(id))
	main.start_city()
	main.ui.place_menu(G.place("school"))
	await _click("Music Class")
	await _click("Twinkle, Twinkle")
	var preview := main.ui.modal.find_child("SongPreview", true, false) as AudioStreamPlayer
	if preview == null:
		_check("choosing a piano song opens its preview", false)
		return
	await _click("Listen")
	_check("listening plays the song without starting the lesson", preview.playing and main.scene == "city"
		and preview.stream != null and is_equal_approx(preview.stream.get_length(), 34.56))
	await _click("Stop preview")
	_check("the preview can be stopped", not preview.playing)
	await _click("First 4 notes")
	await _click("Listen")
	_check("a piano phrase previews just four notes", preview.playing and preview.stream.get_length() < 4.0)
	await _click("Next 4 notes")
	_check("choosing a new phrase stops the previous one", not preview.playing and _find_btn(main.ui.modal, "Notes 5") != null)
	await _click("Practice")
	var practice = main.ui.modal.find_child("PianoPractice", true, false)
	if practice == null:
		_check("four-note practice opens", false)
		return
	_check("practice demonstrates the selected phrase first", practice.turn == -1 and practice.notes == G.PIANO.piano_twinkle.melody.slice(4, 8))
	await _wait(4.1)
	_check("the keyboard waits for the player", practice.turn == 0)
	var first: int = practice.notes[0][0]
	await _click(practice.song.NOTES[(first + 1) % 13])
	_check("practice waits through a wrong note", practice.turn == 0)
	for entry in practice.notes:
		await _click(practice.song.NOTES[entry[0]])
	_check("copying the phrase earns no full-song score", practice.turn == 4 and not G.save.game_scores.has("piano_twinkle"))
	await _click("Show again")
	_check("replaying the practice resets its progress", practice.turn == -1)
	await _click("Back to song")
	await _click("Listen")
	await _click("Back to songs")
	_check("returning to the song list ends the preview", not is_instance_valid(preview))
	await _click("Twinkle, Twinkle")
	preview = main.ui.modal.find_child("SongPreview", true, false) as AudioStreamPlayer
	await _click("Listen")
	var easy_button = _find_btn(main.ui.modal, "Easy mode")
	_check("the piano lesson leaves space for the keys", Snd.song_id == "piano")
	_check("first piano lesson offers waiting mode", easy_button != null and easy_button.button_pressed)
	await _click("Easy mode")
	await _click("Play this song")
	_check("confirming the song closes its preview", not is_instance_valid(preview))
	if main.mini.gid != "piano_twinkle":
		_check("Music Class starts Twinkle, Twinkle, Little Star", false)
		return
	var piano = main.mini.game
	piano.key_down(KEY_A)
	_check("a piano key plays early without scoring", piano.score == 0 and piano.played_key == 0)
	piano.t = piano.note_times[0]
	piano.key_down(KEY_S)
	_check("the wrong note cannot score", piano.score == 0)
	var key := InputEventKey.new()
	key.keycode = KEY_A
	key.pressed = true
	get_viewport().push_input(key, true)
	_check("the A shortcut scores a timed middle C", piano.score == 1)
	piano.t = piano.note_times.back() + 1.0
	await _wait(0.15)
	_check("a finished piano lesson records a school high score",
		main.mini.done and G.save.game_scores.get("piano_twinkle", {}).get("best", 0) == 1)
	await _click("Done")

	G.save.schoolLevel = "hard"
	main.ui.place_menu(G.place("school"))
	await _click("Music Class")
	await _click("Mary Had a Little Lamb")
	await _click("Play this song")
	if main.mini.gid != "piano_mary":
		_check("Music Class starts Mary Had a Little Lamb", false)
		return
	piano = main.mini.game
	piano.t = piano.note_times[0]
	piano.key_down(KEY_D)
	_check("Mary Had a Little Lamb opens with E", piano.score == 1)
	main.leave_game()

	main.ui.place_menu(G.place("school"))
	await _click("Music Class")
	var last_song := _find_btn(main.ui.modal, "Sharps and Flats") as Button
	if last_song == null:
		_check("the song list still includes Sharps and Flats", false)
		return
	_check("the last songbook is reachable without scrolling", get_viewport().get_visible_rect().encloses(last_song.get_global_rect()))
	await get_tree().process_frame
	await _click("Sharps and Flats")
	G.save.instruments = false
	await _click("Practice")
	practice = main.ui.modal.find_child("PianoPractice", true, false)
	await _wait(4.1)
	_check("muted practice still shows the target", practice != null and practice.turn == 0 and not G.audio_enabled("instruments"))
	if practice != null:
		for entry in practice.notes:
			await _click(practice.song.NOTES[entry[0]])
		_check("the raised F sharp key works during practice", practice.turn == practice.notes.size())
	G.save.instruments = true
	await _click("Play this song")
	if main.mini.gid != "piano_sharps":
		_check("Music Class starts Sharps and Flats", false)
		return
	piano = main.mini.game
	piano.t = piano.note_times[2]
	piano.update(0.0)
	var black_key: Vector2 = piano._key_rect(6).get_center()
	await _click_at(main.mini.get_global_transform_with_canvas() * black_key)
	_check("a tap on the raised black key scores F sharp", piano.played_key == 6 and piano.score == 1)
	main.leave_game()

	main.ui.place_menu(G.place("school"))
	await _click("Music Class")
	await _click("Twinkle, Twinkle")
	await _click("Easy mode")
	await _click("Play this song")
	piano = main.mini.game
	if main.mini.gid != "piano_twinkle_easy" or not piano.wait_for_key:
		_check("the song can be started in Easy mode", false)
		return
	piano.update(120.0)
	_check("Easy stops the falling note without missing it",
		piano.song_time == piano.note_times[0] and piano.next_note == 0 and not piano.over)
	piano.key_down(KEY_S)
	_check("the wrong note leaves Easy waiting", piano.next_note == 0 and piano.score == 0)
	piano.key_down(KEY_A)
	_check("the right note advances Easy", piano.next_note == 1 and piano.score == 1)
	piano.key_down(KEY_A)
	_check("a repeated note must reach the line before it scores", piano.next_note == 1 and piano.score == 1)
	for index in range(1, piano.melody.size()):
		piano.update(10.0)
		piano.key_down(piano.KEY_CODES[piano.melody[index][0]])
	await _wait(1.1)
	_check("Easy finishes after the last correct note", main.mini.done and piano.score == piano.melody.size())
	_check("Easy keeps the timed high score intact", G.save.game_scores.get("piano_twinkle", {}).get("best", 0) == 1)
	await _click("Again")
	_check("replaying an Easy song stays in Easy mode", main.mini.gid == "piano_twinkle_easy"
		and main.mini.game.wait_for_key and main.mini.game.next_note == 0)


func _flow_town_phase() -> void:
	var test = load("res://scripts/tests/town_phase.gd").new()
	test.main = main
	add_child(test)
	await test.run("")
	failures += test.failures
	test.queue_free()


func _flow_outings() -> void:
	var test = load("res://scripts/tests/outings_flow.gd").new()
	test.main = main
	add_child(test)
	await test.run("")
	failures += test.failures
	test.queue_free()


func _flow_scoreboard() -> void:
	_demo_save()
	var older := G.save.duplicate(true)
	older.erase("game_scores")
	_check("older saves start with an empty high-score board", G.use_save(older) and G.save.game_scores.is_empty())
	main.ui.close()
	main.go("city")
	await _wait(0.1)
	await _click_at(main.ui.goals_btn.get_global_rect().get_center())
	_check("the clipboard opens Daily Goals with a School goal label", main.ui._screen == "daily_goals" and "Go to School" in G.GOAL_DEFS["class"][0])
	await _click("High Scores")
	_check("Daily Goals opens High Scores", main.ui._screen == "scores_arcade")
	main.ui.close()

	for stars in [7, 3]:
		main.start_game("balloons")
		main.mini.game.score = stars
		main.mini.finish()
		main.mini.finish()
		await _wait(0.1)
		await _click("Done")
	G.record_game_stars("p_bowl", 12)
	_check("High Scores keeps the best solo round and sums finished rounds once", G.save.game_scores == {"balloons": {"best": 7, "total": 10}})

	var old_path := G.save_path
	G.save_path = "user://flow_high_scores_%s.dat" % Time.get_ticks_usec()
	G.no_save = false
	var written := G.save_game(false)
	G.load_game()
	G.no_save = true
	_check("high scores survive a save and reopen", written and G.save.game_scores.get("balloons") == {"best": 7, "total": 10})
	_remove_test_save()
	G.save_path = old_path

	main.ui.arcade()
	await _wait(0.1)
	await _click("High Scores")
	var row: HBoxContainer
	if main.ui._scroll != null:
		for item in main.ui._scroll.get_child(0).get_children():
			if item is PanelContainer and item.get_child(0).get_child(0).text == "Balloon Pop":
				row = item.get_child(0)
				break
	_check("Arcade High Scores displays best round and total stars", row != null and row.get_child(1).text == "7" and row.get_child(2).text == "10")
	await _click("School")
	_check("School and town games have score lists", main.ui._screen == "scores_school" and G.score_groups.town.has("architect"))
	await _click("Back")
	_check("High Scores returns to the Arcade", main.ui._screen == "arcade")
	main.ui.close()


func _check_street_visibility() -> void:
	var city = main.city
	var old_cam: float = city.cam
	var old_width: float = city.vw
	var covered := true
	var paired := true
	var distant_hidden := true
	for width in [450.0, 960.0, 2048.0]:
		city.vw = width
		for left in range(0, int(G.world_w), 93):
			city.cam = float(left)
			city._update_facades()
			for place in G.places:
				var layers: Array = city._facades[place.id]
				var shown: bool = layers[0].visible
				if city._in_view(place.x, maxf(240.0, G.place_dims(place).w * 0.5 + 60.0)):
					covered = covered and shown
				if not city._in_view(place.x, 1000.0):
					distant_hidden = distant_hidden and not shown
				if place.roof != "none":
					paired = paired and layers.size() == 2 and layers[1].visible == shown
	_check("street fronts cover the camera at portrait, landscape and wide sizes", covered)
	_check("night windows follow their buildings across district jumps", paired)
	_check("distant street fronts stay hidden", distant_hidden)
	city.cam = old_cam
	city.vw = old_width
	city._update_facades()


func _flow_multiple_homes() -> void:
	_demo_save()
	var older := G.save.duplicate(true)
	older.erase("house_interiors")
	older.erase("character_homes")
	older.home.type = "cottage"
	older.home.wall = "#ffd1dc"
	older.kitchen.plate = ["sandwich"]
	older.character_places = ["home", "city"]
	older.cityLevel = 3
	older.coins = 18000
	_check("old décor and kitchen stay in the house selected in the old save",
		G.use_save(older) and G.save.home.type == "cottage" and G.save.home.wall == "#ffd1dc"
		and G.save.kitchen.plate == ["sandwich"] and G.character_home(0) == "cottage"
		and G.owns_home("apartment") and G.owns_home("cottage"))
	_check("Greenwood starts beyond Seaside and its property requires district access",
		G.max_x() < G.place("fern_trail").x and not G.buy_home("garden_house"))
	main.ui.close()
	main.go("city")
	main.unlock_district(5)
	_check("Hilltop stays locked until Greenwood opens", G.save.cityLevel == 3 and G.save.coins == 18000)
	for lvl in [4, 5]:
		main.unlock_district(lvl)
		main.city.end_ceremony(false)
	_check("new districts extend the walkable street and map through Hilltop",
		G.save.cityLevel == 5 and G.max_x() > G.place("hilltop_estate").x
		and main.ui._map_spots().star_lookout.y > main.ui._map_spots().greenhouse.y)
	_check_street_visibility()

	main.open_place(G.place("garden_house"))
	await _wait(0.1)
	await _click("Buy for 2200 coins")
	_check("buying the Garden House keeps the Cottage and leaves its décor in place",
		G.owns_home("garden_house") and G.owns_home("cottage") and G.save.home.type == "cottage")
	await _click("Visit Garden House")
	await _wait(0.45)
	_check("the Garden House has its own larger room and empty kitchen", main.scene == "home"
		and main.home.place_id == "garden_house" and main.home.room_w() > G.HOMES.cottage.room
		and G.save.kitchen.plate.is_empty() and G.character_home(0) == "garden_house")
	G.save.home.wall = "#d8f5c8"
	G.save.kitchen.plate = ["strawberry"]
	_check("the Estate costs more and has more space than the Garden House", G.buy_home("hilltop_estate")
		and G.HOMES.hilltop_estate.price > G.HOMES.garden_house.price and G.HOMES.hilltop_estate.room > G.HOMES.garden_house.room)
	var coins: int = G.save.coins
	_check("a second purchase of an owned home does not charge coins", not G.buy_home("hilltop_estate") and coins == G.save.coins)
	main.visit_home("cottage")
	await _wait(0.45)
	_check("returning to the Cottage restores its own décor and kitchen", G.save.home.wall == "#ffd1dc"
		and G.save.kitchen.plate == ["sandwich"] and main.home.place_id == "cottage"
		and G.portable_item("teddy").get("home_id") == "cottage")
	main.visit_home("hilltop_estate")
	await _wait(0.45)
	main.home._open_rooms()
	await _wait(0.12)
	var hall = main.ui.modal.find_child("HouseWalk", true, false)
	if hall:
		await _click_at(hall.get_global_transform_with_canvas() * Vector2(534, 131))
		await _wait(1.3)
		hall = main.ui.modal.find_child("HouseWalk", true, false)
		_check("the estate adds four rooms and an upper story", hall.route.size() == 9 and hall._level(1) == 1)
		await _click_at(hall.get_global_transform_with_canvas() * Vector2(535, 74))
		_check("the upper door offers a lift", hall.lift)
		await _wait(1.7)
		_check("the lift reaches the bedroom", main.ui._screen == "room_bedroom")
		await _click("Decorate")
		hall = main.ui.modal.find_child("HouseWalk", true, false)
		var transform: Transform2D = hall.get_global_transform_with_canvas()
		await _drag_at(transform * Vector2(301, 140), transform * Vector2(222, 140))
		await _click("Finish decorating")
		_check("the bedroom bed can be dragged independently of the cottage",
			G.save.home_play.rooms.bedroom.layout.get("bed", 0) == 146)
		await _click_at(hall.get_global_transform_with_canvas() * Vector2(38, 139))
		await _wait(1.7)
		_check("stairs lead down into the kitchen", main.ui._screen == "room_kitchen")
		hall = main.ui.modal.find_child("HouseWalk", true, false)
		await _click_at(hall.get_global_transform_with_canvas() * Vector2(301, 108))
		await _wait(0.1)
		_check("opening the fridge starts cooking", main.ui._screen == "kitchen")
		await _click("Done")
		_check("finishing a recipe returns to the kitchen doorway", main.ui._screen == "room_kitchen")
	main.ui.close()
	main.leave_home()
	await _wait(0.45)
	_check("leaving the Estate returns to its Hilltop address", main.scene == "city"
		and is_equal_approx(main.city.px, G.place("hilltop_estate").x))
	var previous_path := G.save_path
	G.save_path = "user://flow_properties_%s.dat" % Time.get_ticks_usec()
	G.no_save = false
	var saved := G.save_game(false)
	G.load_game()
	G.no_save = true
	_check("moved furniture stays upstairs after a save and reload",
		G.save.home_play.rooms.bedroom.layout.get("bed", 0) == 146)
	_check("all purchased properties and separate layouts survive reload", saved and G.owns_home("apartment")
		and G.owns_home("cottage") and G.owns_home("hilltop_estate") and G.select_home("garden_house")
		and G.save.home.wall == "#d8f5c8" and G.save.kitchen.plate == ["strawberry"])
	_remove_test_save()
	G.save_path = previous_path
	main.ui.map_screen()
	await _wait(0.1)
	var map_scrollers: Array[Node] = main.ui.modal.find_children("*", "ScrollContainer", true, false)
	_check("opening the map on Hilltop scrolls to the expanded part of town",
		map_scrollers.any(func(scroll): return scroll.scroll_vertical > 0))
	await _click("Back to Downtown")
	await _click("More Town")
	_check("the map's buttons switch between Downtown and the new districts", _find_btn(main.ui.modal, "Back to Downtown") != null)
	await _click("My Homes")
	_check("My Homes lists the owned houses and leaves listings in the Home Store",
		main.ui._screen == "my_homes" and _find_btn(main.ui.modal, "Visit Hilltop Estate") != null
		and _find_btn(main.ui.modal, "Visit Garden House") != null and _find_btn(main.ui.modal, "Visit Mansion") == null)
	await _click("Home Store")
	await _click("Larger Homes")
	_check("Larger Homes gives direct access to the two new properties", main.ui._screen == "storelarger_homes"
		and _find_btn(main.ui.modal, "Visit Hilltop Estate") != null and _find_btn(main.ui.modal, "Visit Garden House") != null)
	main.ui.close()
	main.open_place(G.place("greenhouse"))
	await _wait(0.1)
	await _click("Plant flower")
	_check("the Greenhouse has its own planting plots", G.save.town_play.greenhouse[0].stage == 1
		and G.save.town_play.garden[0].stage == 0)
	main.ui.close()
	main.open_place(G.place("kite_meadow"))
	await _wait(0.1)
	await _click("Fly kite")
	await _click("Reel in")
	_check("Kite Meadow lets you fly and reel in a kite", main.ui._screen == "kite_meadow")
	main.ui.close()
	main.open_place(G.place("star_lookout"))
	await _wait(0.1)
	await _click("Fox")
	_check("Star Lookout opens its telescope controls", main.ui._screen == "star_lookout")
	main.ui.close()


func _flow_save_tools() -> void:
	var test = load("res://scripts/tests/save_tools_flow.gd").new()
	test.main = main
	add_child(test)
	await test.run("")
	failures += test.failures
	test.queue_free()

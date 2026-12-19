extends "res://scripts/tests/test_base.gd"


func run(_arg: String) -> void:
	_demo_save()
	var old_path := G.save_path
	G.save_path = "user://flow_home_phases_%s.dat" % Time.get_ticks_usec()
	var old_pet: Dictionary = G.my_pet().duplicate(true)
	var legacy: Dictionary = G.save.duplicate(true)
	legacy.erase("home_play")
	legacy.erase("extra_props")
	legacy.pets.append({"type": "cat", "name": "Peach", "color": "#fff4d5", "acc": "none", "happy": 61})
	var file := FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	G.load_game()
	G.no_save = false
	main.ui.close()
	main.go("home")
	await _check_pet_play(old_pet)
	await _check_rooms()
	await _check_portable_props()
	G.no_save = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.save_path))
	G.save_path = old_path
	_demo_save()


func _check_pet_play(old_pet: Dictionary) -> void:
	main.open_pet_grooming()
	await _wait(0.1)
	await _click("Tricks")
	await _click("Sit")
	await _click("Sit")
	var incomplete = _find_btn(main.ui.modal, "Favorite: Sit")
	_check("an older pet can practice a trick before it becomes a favorite", G.my_pet().get("trick_practice", {}).get("Sit") == 2
		and incomplete != null and incomplete.disabled)
	await _click("Sit")
	await _click("Favorite: Sit")
	_check("three tries teach the trick and let players favorite it", G.my_pet().get("favorite_trick") == "Sit")
	main.ui.close()
	main.open_pet_grooming()
	await _wait(0.1)
	await _click("Dress-up")
	await _click("Bow")
	await _click("Spots on")
	await _click("Save outfit 1")
	await _click("None")
	await _click("Spots off")
	await _click("Wear outfit 1")
	_check("dressing up saves and restores both accessory and spots", G.my_pet().acc == "bow" and G.my_pet().get("spots") == true)
	main.ui.close()
	G.load_game()
	var expected := old_pet.duplicate(true)
	expected.merge({"acc": "bow", "spots": true, "trick_practice": {"Sit": 3}, "favorite_trick": "Sit",
		"favorite_outfits": {"1": {"acc": "bow", "spots": true}}}, true)
	_check("reloading preserves the trained pet and its outfit without changing the other pet", G.my_pet() == expected
		and not G.save.pets[1].has("trick_practice") and not G.save.pets[1].has("favorite_outfits"))
	G.save.activePet = 1
	main.go("home")
	main.open_pet_grooming()
	await _wait(0.1)
	await _click("Tricks")
	var fresh = _find_btn(main.ui.modal, "Favorite: Sit")
	_check("switching pets opens that pet's own training progress", fresh != null and fresh.disabled)
	main.ui.close()
	G.save.activePet = 0
	main.go("home")


func _check_rooms() -> void:
	await _wait(0.1)
	var home = main.home
	home.px = home.room_w() - 250
	await _wait(0.1)
	await _click_at(home.world.get_global_transform_with_canvas() * home._hall_door().get_center())
	await _wait(1.6)
	_check("walk through the hall door into the lounge", main.ui._screen == "room_living")
	await _walk_through(1)
	await _walk_through(1)
	_check("walk past the kitchen into the bedroom", main.ui._screen == "room_bedroom")
	await _click("Lights off")
	await _click("Close curtains")
	await _click("Change colors")
	await _walk_through(1)
	await _click("Remove decoration")
	_check("bedroom and bathroom keep separate furniture settings", G.save.home_play.rooms.bedroom.theme == 1
		and not G.save.home_play.rooms.bedroom.light and not G.save.home_play.rooms.bedroom.curtains
		and not G.save.home_play.rooms.bathroom.decor and G.save.home_play.rooms.bathroom.light)
	for i in 3:
		await _walk_through(-1)
	await _click("Toss cushion")
	await _click("Fort and party")
	await _click("Place cushions")
	await _click("Hang blanket")
	await _click("Set table")
	await _click("Invite Max")
	await _click("Blow out candles")
	_check("players can build a fort and throw a birthday party with a saved character", G.save.home_play.fort_blanket
		and G.save.home_play.fort_cushions and G.save.home_play.table and not G.save.home_play.candles and G.save.home_play.guests == [1])
	await _click("Back to rooms")
	for i in 4:
		await _walk_through(1)
	await _click("Ring chime")
	await _click("1 · Empty")
	await _click("2 · Empty")
	await _click("2 · Hoop")
	await _click("3 · Empty")
	await _click("3 · Hoop")
	await _click("3 · Tunnel")
	await _click("Run course")
	await _wait(2.6)
	_check("the pet finishes a course with a hoop, tunnel, and ramp", G.save.home_play.course == [1, 2, 3]
		and G.my_pet().get("course_rounds", 0) == 1)
	main.ui.close()
	G.load_game()
	_check("reloading retains the room, layout, party guests, and completed pet course", G.save.home_play.room == "yard"
		and G.save.home_play.course == [1, 2, 3] and G.save.home_play.guests == [1] and G.save.home_play.fort_blanket
		and not G.save.home_play.rooms.bathroom.decor and G.my_pet().get("course_rounds", 0) == 1)


func _check_portable_props() -> void:
	main.go("home")
	G.remember_character_place(1, "home")
	main.home._open_rooms()
	await _wait(0.1)
	await _click("Toy shelf")
	await _click("Put out Picnic basket")
	await _click("Put out Toy train")
	await _click("Put out Backpack")
	_check("the toy shelf puts out three props alongside the teddy", G.portable_props().size() == 4
		and G.portable_item("train").scene == "home" and G.portable_item("backpack").scene == "home")
	main.ui.close()
	main.home.px = 490.0
	await _wait(0.1)
	var basket = main.home._prop_spot("basket")
	if basket == null:
		_check("the basket is reachable in the living room", false)
		return
	await _click_at(main.home.world.get_global_transform_with_canvas() * basket)
	main.home._open_rooms()
	await _wait(0.1)
	await _click("Toy shelf")
	await _click("Hand to Max")
	_check("the basket can be handed to another saved character at home", G.carried_prop(0) == "" and G.carried_prop(1) == "basket")
	main.ui.close()
	main.move_character(1, "city")
	await _wait(0.1)
	basket = main.city._prop_spot("basket")
	if basket == null:
		_check("the character carries the basket to the street", false)
		return
	await _click_at(main.city.world.get_global_transform_with_canvas() * basket)
	G.load_game()
	_check("switching characters and saving keeps the basket on the street and the other toys at home", G.me().name == "Max"
		and G.character_place(1) == "city" and G.portable_item("basket").carrier == -1
		and G.portable_item("basket").scene == "city" and G.portable_item("teddy").scene == "home")
	G.remove_character(0)
	_check("deleting another character keeps the party invitation with Max", G.save.home_play.guests == [0] and G.me().name == "Max")

func _walk_through(side: int) -> void:
	var hall := main.ui.modal.find_child("HouseWalk", true, false) as Control
	if hall == null:
		_check("house has a walkable floor", false)
		return
	await _click_at(hall.get_global_transform_with_canvas() * Vector2(38 if side < 0 else 534, 131))
	await _wait(1.6)

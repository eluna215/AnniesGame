extends "res://scripts/tests/test_base.gd"

const Discovery = preload("res://scripts/world/discovery.gd")
const DiscoveryPlay = preload("res://scripts/ui/discovery_play.gd")
const Adventures = preload("res://scripts/ui/adventures.gd")


func run(_arg: String) -> void:
	_demo_save()
	var old_path := G.save_path
	G.save_path = "user://outing_flow_%s.dat" % Time.get_ticks_usec()
	var legacy := G.save.duplicate(true)
	legacy.erase("discovery")
	legacy.erase("adventures")
	legacy.cityLevel = 3
	var file := FileAccess.open(G.save_path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	G.load_game()
	G.no_save = false
	main.ui.close()
	main.go("city")
	await _discovery()
	await _adventures()
	G.no_save = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.save_path))
	G.save_path = old_path
	_demo_save()


func _discovery() -> void:
	var city = main.city
	var sticker: Vector2 = city._discovery_spot(Discovery.STICKERS.book, false)
	city.px = sticker.x - 75.0
	await _wait(0.1)
	await _click_at(city.world.get_global_transform_with_canvas() * sticker)
	var door: Vector2 = city._discovery_spot(Discovery.DOORS.moss, true)
	city.px = door.x - 75.0
	await _wait(0.1)
	await _click_at(city.world.get_global_transform_with_canvas() * door)
	await _click("Offer carrot")
	await _click("Build moss bed")
	_check("the street sticker and tiny door unlock the book entry and a Bloomy habitat", G.save.discovery.stickers.has("book")
		and G.save.discovery.found.has("moss") and G.save.discovery.habitats.has("moss"))
	await _click("Discovery book")
	await _click("Weather play")
	var original_clock: float = G.save.clock
	var original_hat: String = G.me().hat
	await _click("Rain")
	await _click("Night")
	await _click("Jump in puddle")
	await _click("Build snow creature")
	await _click("Catch fireflies")
	_check("weather and sky controls save without changing the town clock", G.save.discovery.weather == 1
		and G.save.discovery.time == 3 and G.save.clock >= original_clock and G.save.clock - original_clock < 20.0)
	await _click("Discovery book")
	await _click("Imagination mode")
	await _click("Next character")
	await _click("Try outfit")
	await _click("Change prop")
	await _click("Switch light")
	await _click("Save snapshot")
	main.ui.close()
	G.load_game()
	var saved: Dictionary = G.save.discovery
	_check("local scene snapshots and discoveries reload without changing the character's outfit", saved.snapshots.size() == 1
		and saved.snapshots[0].character.name == "Max" and saved.snapshots[0].prop == 1
		and saved.habitats.has("moss") and saved.stickers.has("book") and G.me().hat == original_hat)


func _adventures() -> void:
	await _outing("garage")
	var game = main.mini.game
	var player = main.mini.player
	player.press(0,game.tray(1))
	player.release(0,game.hub()+game.Car.PARTS[3])
	_check("a door cannot be fitted to the wheel socket", game.fitting < 0 and game.fitted == 0)
	for i in 5:
		player.press(0,game.tray(i))
		player.release(0,game.hub()+game.Car.PARTS[i])
		await _wait(.4)
	_check("five body and wheel parts complete the car",game.ready and game.fitted == 31 and game.score == 5)
	await _end_game()
	await _outing("carwash")
	game = main.mini.game
	player = main.mini.player
	player.press(0,game.hub()+game.MUD[0])
	player.release(0,game.hub()+game.MUD[0])
	_check("one scrub only cleans the touched patch",game.scrub == 1 and game.rinse == 0)
	for pass_id in 2:
		for spot in game.MUD:
			player.press(0,game.hub()+spot)
			player.release(0,game.hub()+spot)
		if pass_id == 0: _check("the sponge leaves a full coat of foam", game.scrub==255 and game.rinse==0)
	_check("every patch has to be rinsed before painting",game.ready and game.score == 8)
	for p in [game.swatch(1),game.pattern(2),game.keys()]:
		await _click_at(main.mini.get_global_transform_with_canvas()*p)
	await _wait(0.1)
	G.load_game()
	_check("the painted car can be driven in town", G.save.adventures.soap == 2 and G.save.adventures.paint == 1
		and G.save.adventures.decal == 2 and G.save.adventures.driving and not main.city.player.visible)
	main.city.tap(main.city.px,G.GY)
	await _wait(0.1)
	_check("tapping the car parks it and lets it appear in traffic", not G.save.adventures.driving and main.city.cars[0].a.data.custom)
	await _outing("train")
	for i in range(1, 4):
		await _click("%d · Empty" % i)
	await _click("Switch junction")
	await _click("Load package")
	await _click("Ride to Hospital")
	await _wait(0.65)
	await _outing("train")
	await _click("Deliver package")
	_check("the built track and junction take the package to Uptown", G.save.adventures.track == [1, 1, 1]
		and G.save.adventures.package == 2 and absf(main.city.px - G.place("hospital").x) < 10.0)
	await _outing("dig")
	for i in range(1, 4):
		await _click("Brush patch %d" % i)
	await _click("Museum display")
	await _outing("camp")
	await _click("Pitch tent")
	await _click("Toast snack")
	await _click("Find constellation")
	await _outing("space")
	await _click("Paint rocket")
	await _click("Land on the moon")
	await _click("Moon hop")
	for i in range(1, 4):
		await _click("Collect rock %d" % i)
	await _click("Return to Earth")
	await _outing("sea")
	await _click("Board submarine")
	for i in range(1, 4):
		await _click("Find shell %d" % i)
	await _click("Arrange reef")
	await _click("Surface")
	await _outing("portal")
	await _click("Swap head")
	await _click("Swap body")
	await _click("Power portal")
	await _click("Enter Moonberry room")
	_check("players can change the robot and cross the portal", G.save.adventures.head == 1
		and G.save.adventures.body == 1 and G.save.adventures.portal == 2)
	await _click("Return through portal")
	await _click("Go home")
	await _wait(0.65)
	G.load_game()
	var saved: Dictionary = G.save.adventures
	_check("outings return home and reload the display, campsite, collected items, and reef",
		main.scene == "home" and saved.skeleton == 1 and saved.camp == 7 and saved.rocks == 7 and saved.rocket == 1
		and saved.shells == 7 and saved.reef == 1 and saved.portal == 1 and saved.space == 0 and saved.sub == 0)


func _outing(id: String) -> void:
	main.ui.close()
	Adventures.open(main.ui, id)
	await _wait(0.1)

extends RefCounted
## Discovery book, weather play, and local scrapbook snapshots.

const TownPanel = preload("res://scripts/ui/town_panel.gd")
const Data = preload("res://scripts/world/discovery.gd")
const Art = preload("res://scripts/draw/art.gd")
const Portable = preload("res://scripts/world/portable_prop.gd")


static func book(ui) -> void:
	var saved: Dictionary = G.save.discovery
	var panel := TownPanel.new(ui, "Discovery book", "discovery_book", func(ci):
		Art.rr(ci, 0, 0, 420, 176, 16, Color("#f8ebcf"))
		var i := 0
		for id in Data.STICKERS:
			var x := 78 + i * 132
			Art.circ(ci, x, 75, 36, Color("#fffbeb"))
			if saved.stickers.has(id):
				Art.stamp(ci, id, Vector2(x, 76), 22)
			else:
				Art.txt(ci, "?", x, 76, 33, Art.DARK)
			Art.txt(ci, G.place(Data.STICKERS[id].place).name, x, 136, 15, Art.DARK)
			i += 1,
		"Tap a sticker space to visit its street. Look near the Park, Bakery and Beach for tiny doors.")
	panel.interact = func(_start: Vector2, finish: Vector2):
		var index := clampi(roundi((finish.x - 78) / 132), 0, 2)
		var id: String = Data.STICKERS.keys()[index]
		var place: Dictionary = G.place(Data.STICKERS[id].place)
		if G.place_locked(place):
			panel.show_message("Open %s to visit %s." % [G.DISTRICTS[place.lvl].name, place.name])
			return
		ui.close()
		ui.main.travel(place)
	for id in Data.DOORS:
		var info: Dictionary = Data.DOORS[id]
		if saved.found.has(id):
			panel.action(info.name, func(): bloomy(ui, id), ui.GREEN)
	panel.action("Local snapshots", func(): snapshots(ui), ui.BLUE)
	panel.action("Imagination mode", func(): imagination(ui), ui.BLUE)
	panel.action("Weather play", func(): weather(ui))
	panel.exit("Art scrapbook", ui.scrapbook)


static func bloomy(ui, id: String) -> void:
	var info: Dictionary = Data.DOORS[id]
	var saved: Dictionary = G.save.discovery
	var state := {"fed": false}
	var panel := TownPanel.new(ui, info.name, "bloomy", func(ci):
		Art.rr(ci, 0, 0, 420, 176, 17, Color("#e5f5e6"))
		for i in 3:
			var x := 84 + i * 126
			Art.rr(ci, x - 40, 4, 80, 32, 9, Color("#fff5cd"))
			Art.txt(ci, Data.FOODS[i], x, 20, 15, Art.DARK)
			Art.txt(ci, Data.HABITATS[i], x, 159, 13, Art.DARK)
		if saved.habitats.has(id):
			Art.ell(ci, 210, 144, 110, 23, Color(info.color).darkened(0.15))
		var x := 210.0
		var y := 91.0
		var col := Color(info.color)
		Art.ell(ci, x, y + 9, 51, 37, col)
		for side in [-1, 1]:
			Art.ell(ci, x + side * 31, y - 25, 12, 20, col)
			Art.circ(ci, x + side * 12, y, 4, Art.DARK)
		Art.circ(ci, x, y + 15, 4, col.darkened(0.4))
		if state.fed:
			Art.txt(ci, "♥", 278, 49, 27, Color("#bc628b")),
		"%s is curious about the snacks you brought." % info.name)
	panel.interact = func(start: Vector2, _at: Vector2):
		var i := clampi(roundi((start.x - 84) / 126), 0, 2)
		panel.trigger("Offer " + Data.FOODS[i].to_lower() if start.y < 80 else "Build " + Data.HABITATS[i].to_lower())
	for food in Data.FOODS:
		panel.action("Offer %s" % food.to_lower(), func():
			state.fed = food == info.food
			panel.show_message("%s loves %s!" % [info.name, food.to_lower()] if state.fed else "%s sniffs it. Try another snack." % info.name))
	for habitat in Data.HABITATS:
		panel.action("Build %s" % habitat.to_lower(), func():
			if habitat == info.habitat:
				saved.habitats[id] = true
				G.save_game()
				panel.show_message("%s settled into the %s." % [info.name, habitat.to_lower()])
			else:
				panel.show_message("Try a different home for %s." % info.name), ui.GREEN)
	panel.exit("Discovery book", func(): book(ui))
	panel.exit("Done")


static func weather(ui) -> void:
	var saved: Dictionary = G.save.discovery
	var scene := _scene()
	var panel := TownPanel.new(ui, "Weather play", "town_weather", func(ci): _draw_scene(ci, scene), "Change the town's sky or play in this little scene.")
	for i in Data.WEATHER.size():
		panel.action(Data.WEATHER[i], func():
			saved.weather = i
			scene.weather = i
			G.save_game()
			panel.show_message("%s skies in town." % Data.WEATHER[i]), ui.BLUE)
	for i in Data.TIMES.size():
		panel.action(Data.TIMES[i], func():
			saved.time = i
			scene.time = i
			G.save_game()
			panel.show_message("The sky is set to %s." % Data.TIMES[i].to_lower()))
	panel.action("Jump in puddle", func(): _weather_play(panel, scene, 1, "Splash!"), ui.GREEN)
	panel.action("Build snow creature", func(): _weather_play(panel, scene, 2, "Your snow creature is ready!"), ui.GREEN)
	panel.action("Catch fireflies", func():
		scene.time = 2
		scene.effect = "fireflies"
		panel.show_message("The fireflies are glowing."), ui.GREEN)
	panel.exit("Discovery book", func(): book(ui))
	panel.exit("Done")


static func _weather_play(panel, scene: Dictionary, weather_id: int, message: String) -> void:
	scene.weather = weather_id
	scene.effect = "splash" if weather_id == 1 else "snow"
	Snd.sfx("pop")
	panel.show_message(message)


static func _scene() -> Dictionary:
	var scene := Data.snapshot({"character": G.me(), "pet": G.my_pet(), "weather": G.save.discovery.weather,
		"time": G.save.discovery.time})
	scene.effect = ""
	return scene


static func imagination(ui) -> void:
	var scene := _scene()
	var state := {"person": G.save.active}
	var panel := TownPanel.new(ui, "Imagination mode", "imagination", func(ci): _draw_scene(ci, scene),
		"Make a scene, tap to move your character, and save a snapshot.")
	panel.pic.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.pic.gui_input.connect(func(event: InputEvent):
		if ((event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
			or (event is InputEventScreenTouch and event.pressed)):
			scene.x = clampf(event.position.x, 38.0, 352.0)
			panel.pic.queue_redraw())
	panel.action("Next character", func():
		if not G.save.chars.is_empty():
			state.person = (state.person + 1) % G.save.chars.size()
			scene.character = G.save.chars[state.person].duplicate()
			panel.show_message("%s is in your scene." % scene.character.name), ui.BLUE)
	panel.action("Try outfit", func():
		if not scene.character.is_empty():
			var hats: Array = G.OPT.hat
			scene.character.hat = hats[(hats.find(scene.character.hat) + 1) % hats.size()]
			panel.show_message("Your pretend outfit is ready."), ui.BLUE)
	panel.action("Switch weather", func():
		scene.weather = (scene.weather + 1) % Data.WEATHER.size()
		panel.show_message(Data.WEATHER[scene.weather]))
	panel.action("Switch light", func():
		scene.time = (scene.time + 1) % Data.TIMES.size()
		panel.show_message(Data.TIMES[scene.time]))
	panel.action("Change prop", func():
		scene.prop = (scene.prop + 1) % Data.PROPS.size()
		panel.show_message(Data.PROPS[scene.prop]))
	panel.action("Save snapshot", func():
		var list: Array = G.save.discovery.snapshots
		if list.size() >= Data.MAX_SNAPSHOTS:
			list.pop_front()
		list.append(Data.snapshot(scene))
		G.save_game()
		panel.show_message("Saved to local snapshots."), ui.GREEN)
	panel.exit("Discovery book", func(): book(ui))
	panel.exit("Done")


static func snapshots(ui, index := -1) -> void:
	var list: Array = G.save.discovery.snapshots
	var selected := clampi(index if index >= 0 else list.size() - 1, 0, maxi(0, list.size() - 1))
	var panel := TownPanel.new(ui, "Local snapshots", "discovery_snapshots", func(ci):
		if not list.is_empty():
			_draw_scene(ci, list[selected]), "Snapshot %d of %d" % [selected + 1, list.size()] if not list.is_empty() else "No snapshots yet.")
	if selected > 0:
		panel.action("Previous", func(): snapshots(ui, selected - 1))
	if selected + 1 < list.size():
		panel.action("Next", func(): snapshots(ui, selected + 1))
	if not list.is_empty():
		panel.action("Remove snapshot", func():
			ui.confirm("Remove this snapshot?", "Remove", func():
				list.remove_at(selected)
				G.save_game()
				snapshots(ui, selected)))
	panel.exit("Imagination mode", func(): imagination(ui))
	panel.exit("Discovery book", func(): book(ui))


static func weather_marks(ci: CanvasItem, bounds: Rect2, weather_id: int, clock: float) -> void:
	if weather_id == 0:
		return
	var speed := 200.0 if weather_id == 1 else 48.0
	var time := 0.0 if G.reduced_motion() else clock
	for i in 35:
		var x := bounds.position.x + fposmod(i * 73.0 + time * 13.0, bounds.size.x)
		var y := bounds.position.y + fposmod(i * 47.0 + time * speed, bounds.size.y)
		if weather_id == 1:
			Art.line(ci, x, y, x + 2.0, y + 10.0, Color(0.4, 0.65, 0.83, 0.45), 2.0)
		else:
			Art.circ(ci, x, y, 2.8, Color(1, 1, 1, 0.82))


static func _draw_scene(ci: CanvasItem, scene: Dictionary) -> void:
	var palette := [Color("#bae6fa"), Color("#c3eafa"), Color("#f5c2a3"), Color("#534f81")]
	Art.rr(ci, 0, 0, 420, 176, 15, palette[scene.time])
	Art.rr(ci, 0, 123, 420, 53, 13, Color("#cee4e7") if scene.weather == 2 else Color("#96c97f"))
	Art.circ(ci, 338, 40, 22, Color("#ffedbb"))
	if scene.get("effect") == "splash":
		Art.ell(ci, 247, 144, 53, 12, Color("#77b8e3"))
		for i in 5:
			Art.circ(ci, 223 + i * 10, 127 - (i % 2) * 11, 3, Color("#c7f4ff"))
	elif scene.get("effect") == "snow":
		Art.circ(ci, 261, 116, 25, Color.WHITE)
		Art.circ(ci, 261, 86, 17, Color.WHITE)
		Art.circ(ci, 254, 85, 2, Art.DARK)
		Art.circ(ci, 267, 85, 2, Art.DARK)
	elif scene.get("effect") == "fireflies":
		for i in 7:
			Art.star(ci, 59 + i * 42, 90 - (i % 3) * 14, 5, Color("#fff5a2"), 4)
	var props := ["basket", "teddy", "train"]
	Portable.draw_item(ci, props[scene.prop], Vector2(114, 145), "")
	if not scene.character.is_empty():
		Art.draw_char(ci, scene.character, Art.xf(scene.x, 154, 0.67))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not scene.pet.is_empty():
		Art.draw_pet(ci, scene.pet, Art.xf(310, 151, 0.68))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	weather_marks(ci, Rect2(0, 0, 420, 175), scene.weather, 0.0)

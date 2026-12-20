extends RefCounted
## Short outings from the town map, with a street or home return.

const Data = preload("res://scripts/world/adventure_data.gd")
const Art = preload("res://scripts/draw/adventure_art.gd")
const TownPanel = preload("res://scripts/ui/town_panel.gd")


static func index(ui) -> void:
	var room := preload("res://scripts/ui/venue.gd").new()
	room.build(ui, "Outings", "outings", "outings", "Take a ticket or tap a destination.")
	room.top(ui.mk_btn("Town map", Color.WHITE, ui.map_screen, 17))
	var icons := {"garage": "🏎️", "dig": "🦴", "camp": "🌳", "space": "🚀", "sea": "🐟", "portal": "⭐"}
	for id in Data.DESTINATIONS:
		room.put(id, Data.DESTINATIONS[id], func(): open(ui, id), "", {"icon": icons.get(id, "")})


static func open(ui, id: String, notice := "") -> void:
	if not Data.DESTINATIONS.has(id):
		return
	var state: Dictionary = G.save.adventures
	var hints := {"garage": "Wash and paint a car for your town drives.", "train": "Lay three track pieces and choose a junction.",
		"dig": "Brush each patch before assembling the bones.", "camp": "Set up a tent and try the campsite activities.",
		"space": "Paint the rocket before starting your moon trip.", "sea": "Board the submarine to explore the reef.",
		"portal": "Choose robot parts, then try the portal."}
	var preview := {"progress": 0.0, "tween": null}
	var panel := TownPanel.new(ui, Data.DESTINATIONS[id], "outing_" + id, func(ci): Art.draw(ci, id, state, preview.progress), hints[id] if notice == "" else notice)
	match id:
		"garage": _garage(ui, panel, state)
		"train": _train(ui, panel, state)
		"dig":
			_collect(ui, panel, id, state, "bones", "Brush patch", "Bone found.")
			_change_action(ui, panel, id, "Museum display", "skeleton", 1, "Your dinosaur skeleton is on display.", state.bones != 7 or state.skeleton == 1)
		"camp":
			_change_action(ui, panel, id, "Pitch tent", "camp", state.camp | 1, "The tent is ready.", state.camp & 1 != 0)
			_change_action(ui, panel, id, "Toast snack", "camp", state.camp | 2, "Your campfire snack is ready.", state.camp & 1 == 0 or state.camp & 2 != 0)
			_change_action(ui, panel, id, "Find constellation", "camp", state.camp | 4, "You found the winding river of stars.", state.camp & 1 == 0 or state.camp & 4 != 0)
		"space":
			_cycle(ui, panel, id, "Paint rocket", "rocket", Data.PAINT.size(), "Rocket painted.")
			_change_action(ui, panel, id, "Land on the moon", "space", 1, "You landed!", state.space != 0)
			var hop := panel.action("Moon hop", func():
				state.space = 2
				G.save_game()
				_play_motion(panel, preview, "A big, bouncy moon hop!"), ui.GREEN)
			hop.disabled = state.space == 0
			_collect(ui, panel, id, state, "rocks", "Collect rock", "Colorful moon rock saved.", state.space == 0)
			_change_action(ui, panel, id, "Return to Earth", "space", 0, "Back on Earth. Your rocks are saved.", state.space == 0)
		"sea":
			_change_action(ui, panel, id, "Board submarine", "sub", 1, "Look through the windows for shells.", state.sub == 1)
			var sail := panel.action("Sail by the reef", func(): _play_motion(panel, preview, "You sailed past the reef."), ui.BLUE)
			sail.disabled = state.sub == 0
			_collect(ui, panel, id, state, "shells", "Find shell", "Shell saved.", state.sub == 0)
			_change_action(ui, panel, id, "Arrange reef", "reef", 1, "Your colorful reef is ready.", state.shells != 7 or state.reef == 1)
			_change_action(ui, panel, id, "Surface", "sub", 0, "Back at the surface.", state.sub == 0)
		"portal":
			_cycle(ui, panel, id, "Swap head", "head", 3, "Robot head changed.")
			_cycle(ui, panel, id, "Swap body", "body", 3, "Robot body changed.")
			_change_action(ui, panel, id, "Power portal", "portal", 1, "The doorway is glowing!", state.portal != 0)
			_change_action(ui, panel, id, "Enter Moonberry room", "portal", 2, "Welcome to the Moonberry room.", state.portal != 1)
			_change_action(ui, panel, id, "Return through portal", "portal", 1, "Back in the robot workshop.", state.portal != 2)
	panel.exit("Outings", func(): index(ui))
	panel.exit("Go home", func():
		ui.close()
		ui.main.open_place(G.place("home")))
	panel.exit()


static func _play_motion(panel, preview: Dictionary, message: String) -> void:
	if preview.tween and preview.tween.is_valid():
		preview.tween.kill()
	preview.progress = 0.5 if G.reduced_motion() else 0.0
	if not G.reduced_motion():
		preview.tween = panel.pic.create_tween()
		preview.tween.tween_method(func(value: float):
			preview.progress = value
			panel.pic.queue_redraw(), 0.0, 1.0, 0.85)
	panel.show_message(message)


static func _change_action(ui, panel, id: String, label: String, key: String, value, message: String, disabled := false) -> void:
	var button: Button = panel.action(label, func():
		G.save.adventures[key] = value
		G.save_game()
		Snd.sfx("pop")
		open(ui, id, message), ui.GREEN)
	button.disabled = disabled


static func _cycle(ui, panel, id: String, label: String, key: String, count: int, message: String) -> void:
	_change_action(ui, panel, id, label, key, (G.save.adventures[key] + 1) % count, message)


static func _collect(ui, panel, id: String, state: Dictionary, key: String, label: String, notice: String, blocked := false) -> void:
	for i in 3:
		var mask := 1 << i
		_change_action(ui, panel, id, "%s %d" % [label, i + 1], key, int(state[key]) | mask, notice, blocked or int(state[key]) & mask != 0)


static func _garage(ui, panel, state: Dictionary) -> void:
	_change_action(ui, panel, "garage", "Soap car", "soap", 1, "The car is covered in bubbles.", state.soap == 1)
	_change_action(ui, panel, "garage", "Rinse car", "soap", 2, "The car is sparkling clean.", state.soap != 1)
	_cycle(ui, panel, "garage", "Change paint", "paint", Data.PAINT.size(), "New paint color saved.")
	panel.action("Park car" if state.driving else "Drive around town", func():
		state.driving = not state.driving
		G.save_game()
		ui.close()
		if ui.main.scene != "city":
			ui.main.go("city"), ui.BLUE)


static func _train(ui, panel, state: Dictionary) -> void:
	for i in state.track.size():
		panel.action("%d · %s" % [i + 1, Data.TRACK[state.track[i]]], func():
			state.track[i] = (state.track[i] + 1) % Data.TRACK.size()
			G.save_game()
			open(ui, "train", "Track piece fitted."))
	_cycle(ui, panel, "train", "Switch junction", "station", Data.STATIONS.size(), "Junction switched.")
	_change_action(ui, panel, "train", "Load package", "package", 1, "Package loaded. Take the train to your destination.", state.package != 0)
	var place: Dictionary = G.place(Data.STATIONS[state.station])
	var ride: Button = panel.action("Ride to %s" % place.name, func():
		state.ride = state.station + 1
		G.save_game()
		ui.close()
		ui.main.travel(place), ui.BLUE)
	ride.disabled = G.place_locked(place) or 0 in state.track
	var arrival: Dictionary = G.place(Data.STATIONS[maxi(0, state.ride - 1)])
	var delivered_here: bool = ui.main.scene == "city" and absf(ui.main.city.px - arrival.x) < 180.0
	_change_action(ui, panel, "train", "Deliver package", "package", 2, "Package delivered!", state.package != 1 or state.ride == 0 or not delivered_here)

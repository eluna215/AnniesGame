extends RefCounted
## Shared controls for the town's free-play interiors.

const SIZE := Vector2(420, 176)

var ui
var floor_scene := preload("res://scripts/ui/play_floor.gd").new()
var pic: Control
var label: Label
var actions: HFlowContainer
var footer: HBoxContainer
var _hand := -1
var _start: Vector2
var _key: String
var interact: Callable


func _init(game_ui, title: String, key: String, draw: Callable, hint: String) -> void:
	ui = game_ui
	_key = key
	pic = ui.mk_pic(SIZE, draw)
	pic.name = "Activity"
	var actor := key not in ["town_playground", "town_salon", "imagination", "town_weather", "discovery_snapshots", "discovery_book"]
	if key == "outing_space" and G.save.adventures.space != 0:
		actor = false
	floor_scene.mount(ui, title, key, pic, SIZE, hint, actor)
	label = floor_scene.label
	actions = floor_scene.actions
	footer = floor_scene.footer
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	if key not in ["town_bakery", "town_collage", "imagination"]:
		pic.gui_input.connect(_handle)
		floor_scene.stage.resized.connect(_reset_hand)
		pic.tree_exiting.connect(func(): interact = Callable())


func _reset_hand() -> void:
	_hand = -1


func _handle(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var pointer := -2
	if event is InputEventScreenTouch:
		pointer = event.index
	elif not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		if _hand == -1:
			_hand = pointer
			_start = event.position
	elif _hand == pointer:
		_hand = -1
		if not event.canceled and Rect2(Vector2.ZERO, SIZE).has_point(event.position):
			if interact.is_valid():
				interact.call(_start, event.position)
			else:
				_use(event.position)


func trigger(prefix: String) -> void:
	for item in actions.get_children():
		if item is Button and item.text.begins_with(prefix) and item.visible and not item.disabled:
			item.pressed.emit()
			return


func _use(p: Vector2) -> void:
	var third := clampi(int(p.x / 140.0), 0, 2)
	var adventure: Dictionary = G.save.adventures
	match _key:
		"town_playground":
			trigger("Swing" if p.x < 145 else ("Slide" if p.x < 285 else ("Dig" if p.y > 105 else "Blow")))
		"town_music": trigger(["Drum", "Low note", "High note"][third])
		"town_salon":
			if p.x < 116: trigger("Wash")
			elif p.x > 300: trigger("Dry")
			else: trigger("Next hairstyle" if p.y < 92 else "Next color")
		"kite_meadow": trigger("Fly" if p.y < 97 else "Reel")
		"star_lookout": trigger(["Cup", "Kite", "Fox"][third])
		"town_weather": trigger(["Jump", "Build snow", "Catch fireflies"][third])
		"town_neighbor_story":
			if actions.get_child_count() == 1: trigger("Give")
			elif third < actions.get_child_count(): trigger(actions.get_child(third).text)
		"outing_train":
			if p.y < 52: trigger("Load" if p.x < 80 else "Switch")
			else: trigger(str(third + 1) + " ·")
		"outing_garage":
			if p.x < 104 or p.x > 320: trigger("Change paint")
			else: trigger("Rinse" if adventure.soap == 1 else "Soap")
		"outing_dig":
			if adventure.bones == 7: trigger("Museum")
			else: trigger("Brush patch " + str(third + 1))
		"outing_camp":
			if p.y < 60 and adventure.camp & 1: trigger("Find constellation")
			else: trigger("Pitch" if p.x < 200 else "Toast")
		"outing_space":
			if p.x < 150:
				if adventure.space: trigger("Return")
				else: trigger("Paint" if p.y > 75 else "Land")
			elif not adventure.space: trigger("Land")
			elif p.y < 125: trigger("Moon hop")
			else: trigger("Collect rock " + str(clampi(roundi((p.x - 204) / 63), 0, 2) + 1))
		"outing_sea":
			if not adventure.sub: trigger("Board")
			elif p.x < 146: trigger("Sail")
			elif p.y < 50: trigger("Surface")
			elif adventure.shells == 7: trigger("Arrange")
			else: trigger("Find shell " + str(clampi(roundi((p.x - 180) / 77), 0, 2) + 1))
		"outing_portal":
			if p.x < 202: trigger("Swap head" if p.y < 100 else "Swap body")
			else: trigger(["Power", "Enter", "Return"][adventure.portal])


func action(text: String, callback: Callable, color := Color.WHITE) -> Button:
	var button: Button = ui.mk_btn(text, color, callback, 16)
	actions.add_child(button)
	return button


func exit(text := "Back to street", callback := Callable()) -> void:
	footer.add_child(ui.mk_btn(text, Color.WHITE, callback if callback.is_valid() else ui.close, 16))


func show_message(message: String) -> void:
	label.text = message
	pic.queue_redraw()

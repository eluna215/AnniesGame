extends RefCounted
## Practice tricks and manage outfits for the active pet at home.

const Art = preload("res://scripts/draw/art.gd")
const TRICKS := ["Sit", "Spin", "High five"]
const PRACTICE_TARGET := 3
const OUTFIT_SLOTS := 3


static func tricks(ui, pet: Dictionary) -> void:
	var scene := preload("res://scripts/ui/play_floor.gd").new()
	var practice = pet.get("trick_practice", {})
	if typeof(practice) != TYPE_DICTIONARY:
		practice = {}
	var state := {"trick": "", "time": 0.0, "tween": null}
	var pic = ui.mk_pic(Vector2(410, 120), func(ci): _draw_trick(ci, pet, state))
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	scene.mount(ui, "Tricks with %s" % pet.name, "pet_tricks", pic, Vector2(410, 120), "Tap to sit. Swipe up for a high five or sideways to spin.")
	var status = scene.label
	var choices = scene.actions
	var drag := {"from": Vector2.ZERO}
	pic.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				drag.from = event.position
			elif not event.canceled:
				var delta: Vector2 = event.position - drag.from
				var index := 2 if delta.y < -28 else (1 if absf(delta.x) > 30 else 0)
				choices.get_child(index).pressed.emit())
	for trick in TRICKS:
		var action = ui.mk_btn(trick, ui.BLUE, func(): _practice(pet, practice, trick, state, pic, status), 17)
		choices.add_child(action)
	var favorite = ui.hbox(8)
	scene.actions.add_child(favorite)
	for trick in TRICKS:
		var button = ui.mk_btn("Favorite: %s" % trick, Color.WHITE, func():
			if is_same(pet, G.my_pet()) and _practice_count(practice, trick) == PRACTICE_TARGET:
				pet["favorite_trick"] = trick
				G.save_game()
				status.text = "%s is %s's favorite!" % [trick, pet.name], 15)
		favorite.add_child(button)
		var refresh = func(): button.disabled = _practice_count(practice, trick) < PRACTICE_TARGET
		for action in choices.get_children():
			if action is Button:
				action.pressed.connect(refresh)
		refresh.call()
	if pet.get("favorite_trick", "") in TRICKS:
		status.text = "Favorite trick: %s" % pet.favorite_trick
	scene.footer.add_child(ui.mk_btn("Done", Color.WHITE, ui.close, 17))


static func _practice(pet: Dictionary, practice: Dictionary, trick: String, state: Dictionary, pic: Control, status: Label) -> void:
	if not is_same(pet, G.my_pet()):
		return
	var count := mini(_practice_count(practice, trick) + 1, PRACTICE_TARGET)
	practice[trick] = count
	pet["trick_practice"] = practice
	G.save_game()
	status.text = "%s learned %s!" % [pet.name, trick] if count == PRACTICE_TARGET else "%s practice (%d/%d)" % [trick, count, PRACTICE_TARGET]
	Snd.sfx("good" if count == PRACTICE_TARGET else "pop")
	if state.tween and state.tween.is_valid():
		state.tween.kill()
	state.trick = trick
	state.time = 0.5 if G.reduced_motion() else 0.0
	pic.queue_redraw()
	if not G.reduced_motion():
		state.tween = pic.create_tween()
		state.tween.tween_method(func(value: float):
			state.time = value
			pic.queue_redraw(), 0.0, 1.0, 0.65)


static func _practice_count(practice: Dictionary, trick: String) -> int:
	var count = practice.get(trick, 0)
	return clampi(count, 0, PRACTICE_TARGET) if typeof(count) == TYPE_INT else 0


static func _draw_trick(ci: CanvasItem, pet: Dictionary, state: Dictionary) -> void:
	Art.rr(ci, 0, 0, 410, 120, 16, Color("#e7f4fa"))
	var step := sin(float(state.time) * PI)
	var x_scale := cos(float(state.time) * TAU) if state.trick == "Spin" and not G.reduced_motion() else 1.0
	var y_scale := 1.0 - step * 0.28 if state.trick == "Sit" else 1.0
	var lift := step * 16.0 if state.trick == "High five" and not G.reduced_motion() else 0.0
	var pose := Transform2D(Vector2(x_scale * 1.15, 0), Vector2(0, y_scale * 1.15), Vector2(200, 108 - lift))
	Art.draw_pet(ci, pet, pose)


static func dress_up(ui, pet: Dictionary) -> void:
	var room := preload("res://scripts/ui/venue.gd").new()
	room.build(ui, "Dress up %s" % pet.name, "pet_dress_up", "pet_dress_up", "Drag a look onto your pet or tap to wear it.", G.me(), pet)
	room.top(ui.mk_btn("Done", Color.WHITE, ui.close, 17))
	var favorites = pet.get("favorite_outfits", {})
	if typeof(favorites) != TYPE_DICTIONARY:
		favorites = {}
	for acc in G.PET_ACC:
		if not _owns_accessory(acc):
			continue
		var preview := pet.duplicate()
		preview.acc = acc
		room.put(acc, acc.capitalize(), func():
			if is_same(pet, G.my_pet()):
				pet.acc = acc
				_save_outfit_change(ui, pet), "", {"selected": pet.get("acc", "none") == acc, "preview": preview})
	var spotted := pet.duplicate()
	spotted.spots = not pet.get("spots", false)
	room.put("spots", "Spots on" if not pet.get("spots", false) else "Spots off", func():
		if is_same(pet, G.my_pet()):
			pet["spots"] = not pet.get("spots", false)
			_save_outfit_change(ui, pet), "", {"preview": spotted})
	for slot in range(1, OUTFIT_SLOTS + 1):
		var row = ui.hbox()
		room.tools.add_child(row)
		var key := str(slot)
		var outfit = favorites.get(key, {})
		var has_outfit: bool = typeof(outfit) == TYPE_DICTIONARY and _owns_accessory(outfit.get("acc"))
		row.add_child(ui.mk_btn("Save outfit %d" % slot, ui.GREEN, func():
			if is_same(pet, G.my_pet()):
				favorites[key] = {"acc": pet.get("acc", "none"), "spots": pet.get("spots", false) == true}
				pet["favorite_outfits"] = favorites
				_save_outfit_change(ui, pet), 16))
		var wear = ui.mk_btn("Wear outfit %d" % slot, Color.WHITE, func():
			if is_same(pet, G.my_pet()) and has_outfit:
				pet.acc = outfit.acc
				pet["spots"] = outfit.get("spots", false) == true
				_save_outfit_change(ui, pet), 16)
		wear.disabled = not has_outfit
		row.add_child(wear)


static func _owns_accessory(acc) -> bool:
	return typeof(acc) == TYPE_STRING and G.PET_ACC.has(acc) and (G.PET_ACC[acc] == 0 or G.save.owned.has("petacc:" + acc))


static func _save_outfit_change(ui, pet: Dictionary) -> void:
	G.save_game()
	ui.main.home.pet.refresh()
	dress_up(ui, pet)

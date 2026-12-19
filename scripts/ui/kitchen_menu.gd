extends RefCounted
## Opens the kitchen from home and keeps reset confirmation inside the room.

const Room = preload("res://scripts/world/kitchen_room.gd")


static func open(ui) -> void:
	var from_hall: bool = ui._screen == "room_kitchen"
	var room = Room.new()
	var floor_scene := preload("res://scripts/ui/play_floor.gd").new()
	floor_scene.mount(ui, "Home kitchen", "kitchen", room, Vector2(680, 326), "Drag ingredients to the counter, pan or plate.", false)
	if from_hall:
		floor_scene.footer.add_child(ui.mk_btn("Done", Color.WHITE, func():
			preload("res://scripts/ui/home_rooms.gd").open(ui, "kitchen"), 17))
	else:
		floor_scene.footer.add_child(ui.mk_btn("✖", ui.RED, ui.close, 18, Vector2(54, 52)))
	var body = floor_scene.actions
	var actions = ui.hbox(8)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(actions)
	var confirmation = ui.hbox(8)
	confirmation.alignment = BoxContainer.ALIGNMENT_CENTER
	confirmation.hide()
	body.add_child(confirmation)
	var close_confirmation = func():
		confirmation.hide()
		actions.show()
	actions.add_child(ui.mk_btn("Undo", Color.WHITE, room.undo, 19, Vector2(118, 46)))
	actions.add_child(ui.mk_btn("Reset kitchen", ui.YELLOW, func():
		actions.hide()
		confirmation.show(), 19, Vector2(160, 46)))
	confirmation.add_child(ui.mk_lbl("Clear the worktop?", 19))
	confirmation.add_child(ui.mk_btn("Cancel", Color.WHITE, close_confirmation, 19, Vector2(110, 46)))
	confirmation.add_child(ui.mk_btn("Clear worktop", ui.YELLOW, func():
		room.reset()
		close_confirmation.call(), 19, Vector2(154, 46)))

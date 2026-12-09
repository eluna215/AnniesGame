extends RefCounted
## Opens the kitchen from home and keeps reset confirmation inside the room.

const Room = preload("res://scripts/world/kitchen_room.gd")


static func open(ui) -> void:
	var body = ui.open("🍳 Home kitchen", true, Vector2.ZERO, "kitchen")
	var room = Room.new()
	body.add_child(room)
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

extends RefCounted
## Free-play rooms that open from the player's living room.

const HomePlay = preload("res://scripts/world/home_play.gd")
const RoomArt = preload("res://scripts/draw/home_room_art.gd")
const PortableProp = preload("res://scripts/world/portable_prop.gd")


static func open(ui, selected := "", entry := 0) -> void:
	var play: Dictionary = G.save.home_play
	var id: String = play.room if selected == "" else selected
	if not HomePlay.route(G.save.home.type).has(id):
		id = "living"
	if play.room != id:
		play.room = id
		G.save_game()
	var motion := {"action": "", "progress": 0.0, "tween": null}
	var walk := preload("res://scripts/ui/house_walk.gd").new()
	walk.setup(ui, id, motion, func(destination, side): open(ui, destination, side), entry)
	var pic := walk.inside
	var status := walk.scene.label
	var controls := walk.scene.actions
	var room: Dictionary = play.rooms[id]
	walk.scene.footer.add_child(ui.mk_btn("Decorate", ui.YELLOW, walk.decorate, 16))
	walk.use = func(item):
		match item:
			"light", "curtains":
				room[item] = not room[item]
				G.save_game()
				open(ui)
			"fridge": ui.main.open_kitchen()
			"tub": preload("res://scripts/world/bubble_bath.gd").new().open(ui)
			"sofa": _animate(pic, motion, "cushion", 0.75)
			"chime":
				if motion.action != "course" or motion.progress >= 1.0:
					Snd.sfx("good")
					_animate(pic, motion, "chime", 1.1)
			"toybox": _toys(ui)
			"desk": ui.book_list()
			"bed":
				ui.close()
				ui.main.sleep()
			"fishtank": Snd.sfx("pop")
	_toggle(ui, controls, room, "light", "Lights on", "Lights off")
	_toggle(ui, controls, room, "decor", "Add decoration", "Remove decoration")
	controls.add_child(ui.mk_btn("Change colors", Color.WHITE, func():
		room.theme = (room.theme + 1) % 3
		G.save_game()
		pic.queue_redraw(), 16))
	if id != "yard":
		_toggle(ui, controls, room, "curtains", "Open curtains", "Close curtains")
	match id:
		"living":
			controls.add_child(ui.mk_btn("Toss cushion", ui.BLUE, func():
				Snd.sfx("pop")
				_animate(pic, motion, "cushion", 0.75), 16))
			controls.add_child(ui.mk_btn("Fort and party", ui.GREEN, func(): _party(ui, play), 16))
			controls.add_child(ui.mk_btn("Toy shelf", ui.GREEN, func(): _toys(ui), 16))
		"yard":
			controls.add_child(ui.mk_btn("Ring chime", ui.BLUE, func():
				Snd.sfx("good")
				if motion.action != "course" or motion.progress >= 1.0:
					_animate(pic, motion, "chime", 1.1), 16))
			_course(ui, controls, pic, status, play, motion)


static func _toggle(ui, parent: Control, data: Dictionary, key: String, off: String, on: String) -> void:
	parent.add_child(ui.mk_btn(on if data[key] else off, Color.WHITE, func():
		data[key] = not data[key]
		G.save_game()
		open(ui), 16))


static func _animate(pic: Control, motion: Dictionary, action: String, duration: float, finished := Callable()) -> void:
	if motion.tween and motion.tween.is_valid():
		motion.tween.kill()
	motion.action = action
	motion.progress = 0.5 if G.reduced_motion() and action != "course" else 0.0
	pic.queue_redraw()
	if G.reduced_motion():
		if action == "course":
			motion.progress = 1.0
		if finished.is_valid():
			finished.call()
		return
	motion.tween = pic.create_tween()
	motion.tween.tween_method(func(value: float):
		motion.progress = value
		pic.queue_redraw(), 0.0, 1.0, duration)
	if finished.is_valid():
		motion.tween.tween_callback(finished)


static func _course(ui, body: Control, pic: Control, status: Label, play: Dictionary, motion: Dictionary) -> void:
	var row = ui.flow()
	body.add_child(row)
	var running = ui.mk_btn("Run course", ui.GREEN, func(): _run_course(pic, status, motion), 17)
	var refresh = func(): running.disabled = G.my_pet().is_empty() or play.course.all(func(value): return value == 0)
	for i in play.course.size():
		var button = ui.mk_btn(_obstacle_label(play, i), Color.WHITE, Callable(), 15)
		row.add_child(button)
		button.pressed.connect(func():
			if motion.action == "course" and motion.progress < 1.0:
				return
			play.course[i] = (play.course[i] + 1) % HomePlay.OBSTACLES.size()
			button.text = _obstacle_label(play, i)
			motion.action = ""
			status.text = "Set out hoops, tunnels or ramps."
			pic.queue_redraw()
			G.save_game()
			refresh.call())
	row.add_child(running)
	refresh.call()


static func _obstacle_label(play: Dictionary, index: int) -> String:
	return "%d · %s" % [index + 1, HomePlay.OBSTACLES[play.course[index]]]


static func _run_course(pic: Control, status: Label, motion: Dictionary) -> void:
	if motion.action == "course" and motion.progress < 1.0:
		return
	var pet := G.my_pet()
	status.text = "%s is on the course!" % pet.name
	status.show()
	_animate(pic, motion, "course", 2.4, func():
		if is_same(pet, G.my_pet()):
			var count = pet.get("course_rounds", 0)
			pet["course_rounds"] = clampi(count, 0, 9998) + 1 if typeof(count) == TYPE_INT else 1
			G.save_game()
			status.text = "%s finished the course!" % pet.name
			Snd.sfx("good"))


static func _party(ui, play: Dictionary) -> void:
	var scene := preload("res://scripts/ui/play_floor.gd").new()
	var pic = ui.mk_pic(RoomArt.SIZE, func(ci): RoomArt.draw(ci, "living", play, {"action": "", "progress": 0.0}))
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	scene.mount(ui, "Fort and party", "home_party", pic, RoomArt.SIZE, "Tap the cushions, blanket or cake to set up.")
	var fort = scene.actions
	var body = scene.footer
	pic.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := (0 if e.position.y > 92 else 1) if e.position.x < 248 else (3 if play.table else 2)
			fort.get_child(i).pressed.emit())
	_party_toggle(ui, fort, play, "fort_cushions", "Place cushions", "Put cushions away")
	_party_toggle(ui, fort, play, "fort_blanket", "Hang blanket", "Fold blanket")
	fort.add_child(ui.mk_btn("Clear table" if play.table else "Set table", ui.BLUE, func():
		play.table = not play.table
		play.candles = play.table
		G.save_game()
		_party(ui, play), 16))
	var candles = ui.mk_btn("Blow out candles" if play.candles else "Light candles", ui.GREEN, func():
		play.candles = not play.candles
		Snd.sfx("good" if not play.candles else "pop")
		G.save_game()
		_party(ui, play), 16)
	candles.disabled = not play.table
	fort.add_child(candles)
	var guests = fort
	for i in G.save.chars.size():
		var label: String = G.save.chars[i].name
		var invited: bool = i in play.guests
		guests.add_child(ui.mk_btn("%s %s" % ["Remove" if invited else "Invite", label], Color.WHITE, func():
			if invited:
				play.guests.erase(i)
			else:
				play.guests.append(i)
			G.save_game()
			_party(ui, play), 16))
	scene.footer.add_child(ui.mk_btn("Back to rooms", Color.WHITE, func(): open(ui, "living"), 17))


static func _party_toggle(ui, parent: Control, play: Dictionary, key: String, off: String, on: String) -> void:
	parent.add_child(ui.mk_btn(on if play[key] else off, Color.WHITE, func():
		play[key] = not play[key]
		G.save_game()
		_party(ui, play), 16))


static func _toys(ui) -> void:
	var scene := preload("res://scripts/ui/play_floor.gd").new()
	var pic = ui.mk_pic(RoomArt.SIZE, func(ci):
		RoomArt.draw(ci, "living", G.save.home_play, {"action": "", "progress": 0.0})
		var i := 0
		for toy in PortableProp.EXTRA_NAMES:
			PortableProp.draw_item(ci, toy, Vector2(92 + i * 116, 122), "")
			i += 1)
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	scene.mount(ui, "Toy shelf", "home_toys", pic, RoomArt.SIZE, "Tap a toy to put it in the living room.")
	var body = scene.actions
	pic.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var option = body.get_child(clampi(roundi((e.position.x - 92) / 116), 0, 2))
			if not option.disabled: option.pressed.emit())
	for id in PortableProp.EXTRA_NAMES:
		var name: String = PortableProp.EXTRA_NAMES[id]
		var available: bool = G.portable_item(id).is_empty()
		var button = ui.mk_btn("Put out %s" % name if available else "%s is out" % name, ui.BLUE, func():
			var spots := {"basket": 540.0, "train": 785.0, "backpack": 350.0}
			G.put_out_prop(id, spots[id])
			_toys(ui), 16)
		button.disabled = not available
		body.add_child(button)
	var held := G.carried_prop(G.save.active)
	if held != "":
		for i in G.save.chars.size():
			if i != G.save.active and G.character_home(i) == G.save.home.type and G.carried_prop(i).is_empty():
				body.add_child(ui.mk_btn("Hand to %s" % G.save.chars[i].name, ui.GREEN, func():
					G.hand_over_prop(held, i)
					_toys(ui), 16))
	scene.footer.add_child(ui.mk_btn("Back to rooms", Color.WHITE, func(): open(ui, "living"), 17))

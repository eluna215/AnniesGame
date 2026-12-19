extends RefCounted
## The playable room panels at home.

const Art = preload("res://scripts/draw/art.gd")
const HomePlay = preload("res://scripts/world/home_play.gd")
const THEMES := [Color("#ffdfb9"), Color("#d6e6fd"), Color("#efe0f4")]
const FLOOR := 158.0
const SIZE := Vector2(420, 182)


static func draw(ci: CanvasItem, id: String, play: Dictionary, motion: Dictionary) -> void:
	var room: Dictionary = play.rooms[id]
	var yard := id == "yard"
	var sky: Color = [Color("#d4edfe"), Color("#e8dafe"), Color("#fce3c9")][room.theme]
	Art.rr(ci, 0, 0, SIZE.x, SIZE.y, 16, sky if yard else THEMES[room.theme])
	Art.rr(ci, 0, FLOOR - 9, SIZE.x, 33, 8, Color("#dbaa80") if not yard else Color("#97ca78"))
	if yard:
		_draw_yard(ci, play, motion)
	else:
		_draw_interior(ci, id, room, play, motion)
	for item in room.layout:
		var scale := 0.61 if item != HomePlay.FURNITURE.get(id) else 0.86
		Art.draw_furn(ci, item, Art.xf(room.layout[item], FLOOR, scale))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not room.light:
		Art.rr(ci, 0, 0, SIZE.x, SIZE.y, 16, Color(0.13, 0.15, 0.38, 0.29))


static func _draw_interior(ci: CanvasItem, id: String, room: Dictionary, play: Dictionary, motion: Dictionary) -> void:
	Art.rr(ci, 40, 15, 126, 70, 10, Color("#faf7ed"))
	Art.rr(ci, 46, 21, 114, 58, 6, Color("#9ed7f4"))
	Art.line(ci, 103, 22, 103, 78, Color.WHITE, 3)
	if not room.curtains:
		Art.rr(ci, 41, 14, 124, 71, 6, Color("#a783ba"))
		for x in range(49, 165, 13):
			Art.line(ci, x, 20, x, 81, Color("#9472a8"), 2)
	if id == "bathroom":
		Art.rr(ci, 191, 111, 166, 42, 16, Color("#f9fdff"))
		Art.ell(ci, 273, 112, 83, 15, Color("#8cc9e1"))
		Art.ell(ci, 273, 114, 70, 9, Color("#bce8f6"))
		Art.rr(ci, 324, 90, 7, 22, 4, Color("#8798ae"))
		Art.rr(ci, 316, 89, 15, 6, 3, Color("#8798ae"))
	else:
		if id == "kitchen":
			Art.draw_furn(ci, "table", Art.xf(113, FLOOR, 0.82))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			Art.ell(ci, 116, 100, 19, 5, Color.WHITE)
			for x in [105, 117, 126]:
				Art.circ(ci, x, 93, 6, Color("#e06650"))
		if id in ["study", "music", "sun", "attic"]:
			var accent: String = {"study": "bookshelf", "music": "beanbag", "sun": "plant", "attic": "wardrobe"}[id]
			Art.draw_furn(ci, accent, Art.xf(101, FLOOR, 0.73))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		var main: String = HomePlay.FURNITURE[id]
		if not room.layout.has(main):
			Art.draw_furn(ci, main, Art.xf(225, FLOOR, 0.86))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not room.layout.has("lamp"):
		Art.draw_furn(ci, "lamp", Art.xf(371, FLOOR, 0.77), room.light)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if room.decor and not room.layout.has("plant"):
		Art.draw_furn(ci, "plant" if id != "bathroom" else "rug", Art.xf(48, FLOOR, 0.61))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if id != "living":
		return
	_draw_living_play(ci, play, motion)


static func _draw_living_play(ci: CanvasItem, play: Dictionary, motion: Dictionary) -> void:
	if play.fort_blanket:
		Art.polyf(ci, [17, 143, 72, 83, 141, 144], Color("#b18cd3"))
		Art.polyf(ci, [47, 143, 73, 110, 100, 143], Color("#62527c"))
	if play.fort_cushions:
		Art.rr(ci, 18, 137, 34, 16, 6, Color("#fac56b"))
		Art.rr(ci, 98, 137, 32, 16, 6, Color("#ef8d9a"))
	if motion.action == "cushion":
		var lift := sin(float(motion.progress) * PI) * 54.0
		Art.rr(ci, 163 + float(motion.progress) * 85, 126 - lift, 28, 16, 6, Color("#ffcf75"))
	for i in play.guests.size():
		var guest: int = play.guests[i]
		if guest < G.save.chars.size():
			Art.draw_char(ci, G.save.chars[guest], Art.xf(146 + i * 40, FLOOR + 6, 0.42))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if play.table:
		Art.rr(ci, 256, 141, 98, 25, 7, Color("#e26f88"))
		Art.ell(ci, 305, 142, 26, 5, Color("#fff3f1"))
		Art.rr(ci, 284, 128, 42, 14, 5, Color("#ffcf71"))
		Art.rr(ci, 283, 126, 44, 6, 3, Color("#fff0f3"))
		for x in [295, 305, 315]:
			Art.line(ci, x, 119, x, 128, Color("#6db4e0"), 3)
			if play.candles:
				Art.ell(ci, x, 116, 2.5, 4, Color("#ff9a4a"))


static func _draw_yard(ci: CanvasItem, play: Dictionary, motion: Dictionary) -> void:
	var room: Dictionary = play.rooms.yard
	if room.decor:
		for x in [23, 398]:
			Art.draw_furn(ci, "plant", Art.xf(x, FLOOR + 4, 0.55))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Art.line(ci, 49, 20, 49, 40, Color("#7d614e"), 2)
	var sway := sin(float(motion.progress) * TAU * 2.0) * 6.0 if motion.action == "chime" else 0.0
	for i in 3:
		var x := 40.0 + i * 9.0
		Art.line(ci, x, 40, x + sway, 64 - i * 4, Color("#f5af52"), 4)
	for i in play.course.size():
		_draw_obstacle(ci, play.course[i], 114.0 + 97.0 * i)
	var pet := G.my_pet()
	if pet.is_empty():
		return
	var progress := float(motion.progress) if motion.action == "course" else 0.0
	var x := lerpf(38.0, 375.0, progress)
	var lift := 0.0
	for i in play.course.size():
		var proximity := maxf(0.0, 1.0 - absf(x - (114.0 + 97.0 * i)) / 31.0)
		var height: float = [0.0, 22.0, -6.0, 25.0][play.course[i]]
		lift += proximity * height
	Art.draw_pet(ci, pet, Art.xf(x, FLOOR + 5 - lift, 0.58), {"walk": progress * 38.0})
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _draw_obstacle(ci: CanvasItem, obstacle: int, x: float) -> void:
	match obstacle:
		1:
			Art.line(ci, x, FLOOR, x, FLOOR - 19, Color("#766c9e"), 4)
			ci.draw_arc(Vector2(x, FLOOR - 35), 17, 0, TAU, 22, Color("#e47a84"), 5, true)
		2:
			Art.rr(ci, x - 25, FLOOR - 24, 50, 24, 10, Color("#6394d4"))
			Art.ell(ci, x + 19, FLOOR - 12, 10, 12, Color("#3f608d"))
		3:
			Art.polyf(ci, [x - 29, FLOOR, x, FLOOR - 25, x + 29, FLOOR], Color("#c88b61"))

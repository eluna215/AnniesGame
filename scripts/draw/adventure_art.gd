extends RefCounted
## Room views for short outings.

const Data = preload("res://scripts/world/adventure_data.gd")
const Art = preload("res://scripts/draw/art.gd")
const Vehicles = preload("res://scripts/draw/vehicles.gd")
const Characters = preload("res://scripts/draw/characters.gd")


static func draw(ci: CanvasItem, id: String, state: Dictionary, motion := 0.0) -> void:
	var sky: Color = {"garage": Color("#e3effb"), "train": Color("#d8ece2"), "dig": Color("#fbecd1"),
		"camp": Color("#434d79"), "space": Color("#343b68"), "sea": Color("#629bc6"), "portal": Color("#e5dbf5")}[id]
	if id == "portal" and state.portal == 2:
		sky = Color("#8e7bb6")
	Art.rr(ci, 0, 0, 420, 176, 15, sky)
	Art.rr(ci, 0, 132, 420, 44, 13, sky.darkened(0.20))
	match id:
		"garage": _garage(ci, state)
		"train": _train(ci, state)
		"dig": _dig(ci, state)
		"camp": _camp(ci, state)
		"space": _space(ci, state, motion)
		"sea": _sea(ci, state, motion)
		"portal": _portal(ci, state)


static func _garage(ci: CanvasItem, state: Dictionary) -> void:
	for x in [42, 374]:
		Art.rr(ci, x - 12, 20, 24, 132, 8, Color("#7f9ac5"))
		Art.rr(ci, x - 7, 42, 14, 40, 5, Color("#d5f1fa"))
	Vehicles.draw_car(ci, {"color": Data.PAINT[state.paint]}, Art.xf(212, 147, 1.47))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if state.soap == 1:
		for i in 9:
			Art.circ(ci, 144 + i * 17, 96 + (i % 3) * 9, 12, Color("#eafaff"))
	elif state.soap == 2:
		Art.star(ci, 289, 86, 12, Color("#fff8c9"))


static func _train(ci: CanvasItem, state: Dictionary) -> void:
	for i in state.track.size():
		var x: float = 83.0 + i * 126.0
		Art.rr(ci, x - 51, 61, 102, 74, 12, Color("#a0b99b"))
		if state.track[i] == 1:
			ci.draw_arc(Vector2(x, 107), 30, PI, TAU, 17, Art.DARK, 7.0, true)
			ci.draw_arc(Vector2(x, 107), 30, PI, TAU, 17, Color("#dcc0a3"), 3.0, true)
		elif state.track[i] == 2:
			for y in [88, 104]:
				Art.line(ci, x - 46, y, x + 46, y, Color("#795a51"), 4)
			for tie in [-34, -17, 0, 17, 34]:
				Art.line(ci, x + tie, 85, x + tie, 108, Color("#ad8164"), 3)
		Art.txt(ci, str(i + 1), x, 151, 16, Art.DARK)
	if state.package > 0:
		Art.rr(ci, 28, 20, 34, 25, 5, Color("#d7ae70"))
		Art.line(ci, 45, 21, 45, 43, Color("#f5dfac"), 3)
	if 0 not in state.track:
		var points := PackedVector2Array([Vector2(70, 72), Vector2(346, 72), Vector2(368, 90), Vector2(368, 118),
			Vector2(346, 137), Vector2(70, 137), Vector2(48, 118), Vector2(48, 90), Vector2(70, 72)])
		ci.draw_polyline(points, Color("#795a51"), 4.0, true)
		Art.rr(ci, 195, 60, 38, 18, 5, Color("#637ec6"))
		Art.circ(ci, 203, 78, 5, Art.DARK)
		Art.circ(ci, 226, 78, 5, Art.DARK)
	var station: Dictionary = G.place(Data.STATIONS[state.station])
	Art.txt(ci, "Junction → %s" % station.name, 231, 31, 17, Art.DARK)


static func _dig(ci: CanvasItem, state: Dictionary) -> void:
	for i in 3:
		var x := 90.0 + i * 120.0
		Art.ell(ci, x, 109, 47, 29, Color("#dcb278"))
		if state.bones & (1 << i):
			_bone(ci, Vector2(x, 99 if i == 1 and state.skeleton == 1 else 111), i)
	if state.skeleton == 1:
		Art.line(ci, 77, 124, 337, 124, Color("#e9dcc8"), 4)
		Art.line(ci, 190, 123, 174, 145, Color("#f4e6cc"), 7)
		Art.line(ci, 240, 123, 253, 145, Color("#f4e6cc"), 7)
		Art.txt(ci, "Museum display", 207, 46, 20, Art.DARK)


static func _bone(ci: CanvasItem, p: Vector2, index: int) -> void:
	Art.line(ci, p.x - 21, p.y + index * 4, p.x + 15, p.y - 8, Color("#fff5d9"), 9)
	for offset in [Vector2(-22, 2), Vector2(15, -8)]:
		Art.circ(ci, p.x + offset.x, p.y + offset.y, 7, Color("#fff5d9"))


static func _camp(ci: CanvasItem, state: Dictionary) -> void:
	for i in 7:
		Art.star(ci, 45 + i * 54, 25 + (i % 3) * 15, 4.0, Color("#fcf1b5"))
	if state.camp & 4:
		for i in 6:
			Art.line(ci, 45 + i * 54, 25 + (i % 3) * 15, 99 + i * 54, 25 + ((i + 1) % 3) * 15, Color("#f4e397"), 2)
	if state.camp & 1:
		Art.polyf(ci, [32, 151, 119, 76, 167, 151], Color("#d19cbb"))
		Art.polyf(ci, [74, 151, 117, 105, 143, 151], Color("#64546d"))
	Art.ell(ci, 285, 151, 40, 10, Color("#726581"))
	if state.camp & 2:
		Art.circ(ci, 285, 132, 15, Color("#e5a173"))
		Art.line(ci, 269, 140, 309, 111, Color("#a37057"), 4)
		Art.rr(ci, 297, 105, 19, 13, 5, Color("#fcdfb6"))


static func _space(ci: CanvasItem, state: Dictionary, motion: float) -> void:
	Art.ell(ci, 256, 170, 206, 72, Color("#a3a6c4"))
	Art.dome(ci, 93, 48, 27, Data.PAINT[state.rocket])
	Art.rr(ci, 66, 45, 54, 85, 14, Data.PAINT[state.rocket])
	Art.circ(ci, 93, 75, 15, Color("#e0f6fc"))
	for i in 3:
		var x := 204 + i * 63
		Art.star(ci, x, 138, 14, Color("#f3c97d") if state.rocks & (1 << i) else Color("#7682a7"))
	var character := G.me()
	if state.space >= 1 and not character.is_empty():
		Characters.draw_char(ci, character, Art.xf(286, 155 - sin(motion * PI) * 43.0, 0.47), {"hat": "helmet"})
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _sea(ci: CanvasItem, state: Dictionary, motion: float) -> void:
	if state.sub == 1:
		var offset := motion * 214.0
		Art.rr(ci, 27 + offset, 53, 118, 54, 25, Color("#f1c86f"))
		for x in [54, 88, 122]:
			Art.circ(ci, x + offset, 79, 12, Color("#bde5ef"))
	for i in 3:
		var x := 180 + i * 77
		Art.ell(ci, x, 147, 17, 9, Color("#efbbc9") if state.shells & (1 << i) else Color("#8fc2d9"))
	if state.reef == 1:
		for i in 5:
			var x := 178 + i * 38
			Art.line(ci, x, 141, x + 7, 81 - (i % 3) * 8, Color("#f1a3b9"), 7)
			Art.line(ci, x + 4, 115, x - 9, 102, Color("#f1a3b9"), 5)


static func _portal(ci: CanvasItem, state: Dictionary) -> void:
	var color: Color = Data.PAINT[state.body]
	var head: Color = Data.PAINT[state.head + 1]
	Art.rr(ci, 277, 28, 104, 128, 48, Color("#8165ad"))
	Art.rr(ci, 289, 40, 80, 113, 40, Color("#fff3c5") if state.portal > 0 else Color("#51466f"))
	Art.rr(ci, 65, 95, 82, 53, 10, color)
	Art.rr(ci, 74, 56, 65, 48, 18 if state.head == 2 else 6, head)
	for x in [88, 120]:
		Art.circ(ci, x, 78, 5, Art.DARK)
	Art.line(ci, 96, 91, 113, 91, Art.DARK, 3)
	if state.portal == 2:
		for i in 5:
			Art.star(ci, 219 + i * 36, 53 + (i % 3) * 30, 9, Color("#fff3b4"))
		Art.txt(ci, "Moonberry room", 242, 22, 18, Color.WHITE)

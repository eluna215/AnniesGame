extends "res://scripts/online/party_games.gd".PGame
## Host-authoritative, session-only play activities.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const CONTENT := {
	"p_cake": ["Frost cake", "Add berries", "Add stars"],
	"p_fort": ["Put out cushions", "Hang blanket", "Add lantern"],
	"p_hunt": ["Check the tree", "Check the bench", "Check the fountain"],
	"p_visit": ["Set out snacks", "Turn on lamp", "Put out a toy"],
	"p_birthday": ["Set table", "Light candles", "Blow out candles"],
}
const RoomFurniture = preload("res://scripts/draw/furniture.gd")
const MAX_VISIT_ITEMS := 8

var id: String
var share_t := 0.0


func _init(activity: String) -> void:
	super()
	id = activity
	title = Party.GAMES[id].name
	fun = 0
	pay = 0


func setup() -> void:
	var home := G.HOMES.keys().find(G.save.home.type)
	var layout := []
	if id in ["p_visit", "p_birthday"]:
		var room_width: float = G.HOMES[G.save.home.type].room
		for item in G.save.home.items:
			if layout.size() == MAX_VISIT_ITEMS:
				break
			if G.FURN.has(item.id):
				layout.append([item.id, clampi(roundi(float(item.x) * 100.0 / room_width), 0, 100)])
	s = {"placed": [0, 0, 0], "home": maxi(0, home), "emotes": [-1, -1, -1, -1], "done": 0,
		"wall": maxi(0, G.WALLS.find(G.save.home.wall)), "floor": maxi(0, G.FLOORS.find(G.save.home.floor)), "layout": layout}


func valid(st: Dictionary) -> bool:
	return (ints(st.get("placed"), 3, 0, 1) and ints(st.get("emotes"), 4, -1, Net.EMOTES.size() - 1)
		and ints([st.get("home")], 1, 0, G.HOMES.size() - 1) and ints([st.get("done")], 1, 0, 1)
		and ints([st.get("wall")], 1, 0, G.WALLS.size() - 1) and ints([st.get("floor")], 1, 0, G.FLOORS.size() - 1)
		and _valid_layout(st.get("layout")))


func _valid_layout(layout) -> bool:
	if typeof(layout) != TYPE_ARRAY or layout.size() > MAX_VISIT_ITEMS:
		return false
	for item in layout:
		if (typeof(item) != TYPE_ARRAY or item.size() != 2 or typeof(item[0]) != TYPE_STRING or not G.FURN.has(item[0])
			or not ints([item[1]], 1, 0, 100)):
			return false
	return true


func update(dt: float) -> void:
	super(dt)
	if host and end_t < 0.0:
		share_t += dt
		if share_t >= 1.5:
			share_t = 0.0
			push()


func changed() -> void:
	if s.done == 1:
		done_in(0.6, "Thanks for playing together!", 0)


func on_input(from: int, a: Dictionary) -> void:
	var player_index := idx(from)
	if player_index < 0 or player_index >= 4 or s.done == 1 or end_t >= 0.0:
		return
	var slot = a.get("slot")
	var emote = a.get("emote")
	if typeof(emote) == TYPE_INT and emote >= 0 and emote < Net.EMOTES.size():
		s.emotes[player_index] = emote
	elif typeof(slot) == TYPE_INT and slot >= 0 and slot < 3:
		if _locked(slot):
			return
		s.placed[slot] = 1 if id in ["p_cake", "p_hunt", "p_birthday"] else 1 - s.placed[slot]
	elif a.get("finish") == true and (from == host_id or not 0 in s.placed):
		s.done = 1
	else:
		return
	push()
	changed()


func _locked(slot: int) -> bool:
	return slot > 0 and ((id == "p_cake" and s.placed[0] == 0) or (id == "p_birthday" and s.placed[slot - 1] == 0))


func _box(i: int) -> Dictionary:
	var width := minf(142.0, vw / 3.4)
	return {"x": cx() - width * 1.5 - 7.0 + (width + 7.0) * i, "y": 366.0, "w": width, "h": 44.0}


func _emote_box(i: int) -> Dictionary:
	return {"x": cx() - 118.0 + i * 60.0, "y": 428.0, "w": 54.0, "h": 44.0}


func _done_box() -> Dictionary:
	return {"x": cx() - 75.0, "y": 480.0, "w": 150.0, "h": 44.0}


func down(x: float, y: float) -> void:
	if s.is_empty() or end_t >= 0.0:
		return
	for i in 3:
		if Art.hit(_box(i), x, y):
			act({"slot": i})
			return
	for i in Net.EMOTES.size():
		if Art.hit(_emote_box(i), x, y):
			act({"emote": i})
			return
	if Art.hit(_done_box(), x, y):
		act({"finish": true})


func draw(ci: CanvasItem) -> void:
	if s.is_empty():
		banner(ci, "Joining your friends…")
		return
	var home := id in ["p_visit", "p_birthday"]
	var label := "%s's %s · %s" % [Party.name_of(host_id), G.HOMES.values()[s.home].name, title] if home else title
	banner(ci, label)
	var width := minf(460.0, vw - 40.0)
	Art.rr(ci, cx() - width * 0.5, 110, width, 239, 22, Color(G.WALLS[s.wall]) if home else Color("#e1eedc"))
	Art.rr(ci, cx() - width * 0.5, 296, width, 53, 14, Color(G.FLOORS[s.floor]) if home else Color("#d6a987"))
	if home:
		for layer in 3:
			for item in s.layout:
				if G.FURN[item[0]].layer == layer:
					var at := cx() + (int(item[1]) / 100.0 - 0.5) * (width - 80.0)
					RoomFurniture.draw_furn(ci, item[0], Art.xf(at, 293.0, 0.46))
					ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_project(ci)
	for i in mini(players.size(), 4):
		var at := cx() + (i - (players.size() - 1) * 0.5) * 77.0
		Characters.draw_char(ci, Party.char_of(players[i]), Art.xf(at, 335, 0.45))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		if s.emotes[i] >= 0:
			Art.bubble(ci, at, 265, Net.EMOTES[s.emotes[i]])
	for i in 3:
		var color := Color("#c9ccd5") if _locked(i) else (Color("#b3e9be") if s.placed[i] else Color("#f6e6a6"))
		Art.button(ci, _box(i), color, CONTENT[id][i], 15)
	for i in Net.EMOTES.size():
		Art.button(ci, _emote_box(i), Color.WHITE, Net.EMOTES[i], 22)
	Art.button(ci, _done_box(), Color("#ece0fa") if host or not 0 in s.placed else Color("#dde0e4"), "Done together", 17)
	end_banner(ci)


func _draw_project(ci: CanvasItem) -> void:
	var x := cx()
	match id:
		"p_cake", "p_birthday":
			if id == "p_cake" or s.placed[0]:
				Art.rr(ci, x - 52, 204, 104, 38, 10, Color("#d59868"))
				Art.ell(ci, x, 205, 52, 11, Color("#f9d0de") if id == "p_birthday" or s.placed[0] else Color("#e8ba85"))
			if id == "p_cake":
				for offset in [-29, 0, 29]:
					if s.placed[1]:
						Art.circ(ci, x + offset, 197, 6, Color("#c65376"))
					if s.placed[2]:
						Art.star(ci, x + offset + 8, 210, 6, Color("#ffcf65"))
			elif s.placed[0]:
				for offset in [-20, 0, 20]:
					Art.line(ci, x + offset, 181, x + offset, 204, Color("#7ac1d9"), 4)
					if s.placed[1] and not s.placed[2]:
						Art.ell(ci, x + offset, 176, 3, 7, Color("#f5a04d"))
		"p_fort":
			if s.placed[1]:
				Art.polyf(ci, [x - 66, 243, x, 156, x + 66, 243], Color("#a784c6"))
			if s.placed[0]:
				for offset in [-51, 26]:
					Art.rr(ci, x + offset, 225, 27, 16, 6, Color("#e9b272"))
			if s.placed[2]:
				Art.circ(ci, x + 82, 210, 16, Color("#f7d57a"))
		"p_hunt":
			for i in 3:
				var at := x - 91 + i * 91
				Art.circ(ci, at, 197, 29, Color("#b8d5aa"))
				Art.txt(ci, "?" if not s.placed[i] else ["🍃", "★", "💧"][i], at, 198, 25, Art.DARK)
		"p_visit":
			if s.placed[0]:
				Art.txt(ci, "🍎", x - 72, 215, 32, Art.DARK)
			if s.placed[1]:
				Art.circ(ci, x, 177, 26, Color("#f9da86"))
			if s.placed[2]:
				Art.txt(ci, "🧸", x + 72, 215, 32, Art.DARK)

extends RefCounted
## Saved room controls, party guests, and backyard course layout.

const ROOMS := {"living": "Living room", "bedroom": "Bedroom", "bathroom": "Bathroom", "yard": "Backyard",
	"kitchen": "Kitchen", "study": "Study", "music": "Music room", "sun": "Sunroom", "attic": "Attic"}
const OBSTACLES := ["Empty", "Hoop", "Tunnel", "Ramp"]
const ROOM_DEFAULTS := {"light": true, "curtains": true, "theme": 0, "decor": true}


const FURNITURE := {"living": "sofa", "kitchen": "fridge", "bedroom": "bed", "study": "desk",
	"music": "piano", "sun": "fishtank", "attic": "toybox"}
const EXTRA := ["study", "music", "sun", "attic"]


static func route(house: String) -> Array:
	var rooms := ["living", "kitchen", "bedroom", "bathroom"]
	rooms.append_array(EXTRA.slice(0, maxi(0, G.HOMES.keys().find(house))))
	rooms.append("yard")
	return rooms


static func upstairs(house: String, id: String) -> bool:
	return house in ["mansion", "garden_house", "hilltop_estate"] and id not in ["living", "kitchen", "yard"]


static func fresh() -> Dictionary:
	var rooms := {}
	for id in ROOMS:
		rooms[id] = ROOM_DEFAULTS.duplicate()
		rooms[id].layout = {}
	return {"room": "living", "rooms": rooms, "fort_cushions": false, "fort_blanket": false,
		"table": false, "candles": false, "guests": [], "course": [0, 0, 0]}


static func prepare(raw, roster_size: int) -> Dictionary:
	var play := fresh()
	if typeof(raw) != TYPE_DICTIONARY:
		return play
	if ROOMS.has(raw.get("room")):
		play.room = raw.room
	var rooms = raw.get("rooms")
	if typeof(rooms) == TYPE_DICTIONARY:
		for id in ROOMS:
			var room = rooms.get(id)
			if typeof(room) == TYPE_DICTIONARY:
				var layout = room.get("layout")
				if layout is Dictionary:
					for item in layout:
						var x = layout[item]
						if item is String and item in G.FURN and x is int and x >= 38 and x <= 382:
							play.rooms[id].layout[item] = x
				for key in ROOM_DEFAULTS:
					var value = room.get(key)
					if typeof(value) == typeof(ROOM_DEFAULTS[key]):
						play.rooms[id][key] = clampi(value, 0, 2) if key == "theme" else value
	for key in ["fort_cushions", "fort_blanket", "table", "candles"]:
		play[key] = raw.get(key) == true
	var guests = raw.get("guests")
	if typeof(guests) == TYPE_ARRAY:
		for guest in guests:
			if typeof(guest) == TYPE_INT and guest >= 0 and guest < roster_size and guest not in play.guests:
				play.guests.append(guest)
	var course = raw.get("course")
	if typeof(course) == TYPE_ARRAY:
		for i in mini(course.size(), play.course.size()):
			if typeof(course[i]) == TYPE_INT:
				play.course[i] = clampi(course[i], 0, OBSTACLES.size() - 1)
	return play


static func remove_guest(play: Dictionary, index: int) -> void:
	play.guests.erase(index)
	for i in play.guests.size():
		if play.guests[i] > index:
			play.guests[i] -= 1

extends RefCounted
## Looping Bloomville themes. Lead notes are eighth notes, with 0 for a rest.
## The bass has one note per four lead steps. Each row of lead notes is a bar.

const Areas = preload("res://scripts/core/area_themes.gd")
const SCALE := [0, 2, 4, 5, 7, 9, 11]
const DISTRICTS := ["downtown", "uptown", "seaside", "greenwood", "hilltop"]
const SILENT := "piano"

# Preserve the original melodies and walking bass lines. The style, soloist
# and answering voice determine how they play with the new rhythm section.
const SONGS := {
	"title": { # Welcome to Bloomville
		"pulse": 0.29, "tonic": 60, "style": "porch", "solo": "wood", "reply": "flute",
		"bass": [48, 55, 45, 52, 53, 60, 55, 50, 48, 55, 52, 59, 53, 55, 48, 55],
		"lead": [
			72, 0, 76, 0, 79, 0, 81, 79,
			76, 0, 72, 0, 69, 0, 72, 0,
			77, 0, 81, 0, 84, 81, 79, 0,
			74, 0, 79, 0, 83, 0, 79, 0,
			84, 0, 79, 0, 76, 0, 79, 76,
			76, 0, 71, 0, 67, 0, 71, 0,
			72, 0, 77, 0, 74, 0, 71, 74,
			72, 0, 0, 0, 67, 0, 0, 0,
		],
	},
	"downtown": { # The original daytime theme
		"pulse": 0.23, "tonic": 60, "style": "swing", "solo": "horn", "reply": "wood",
		"bass": [48, 48, 53, 55, 48, 45, 53, 55],
		"lead": [
			72, 0, 76, 79, 76, 0, 72, 0,
			74, 0, 77, 81, 79, 0, 0, 0,
			72, 0, 76, 79, 84, 0, 79, 0,
			77, 76, 74, 0, 72, 0, 0, 0,
		],
	},
	"uptown": { # Busy Sidewalks
		"pulse": 0.24, "tonic": 62, "style": "train", "solo": "keys", "reply": "pluck",
		"bass": [50, 57, 47, 54, 43, 50, 45, 52, 50, 57, 42, 49, 43, 45, 50, 57],
		"lead": [
			74, 0, 0, 78, 81, 0, 78, 81,
			83, 0, 81, 78, 74, 0, 78, 0,
			79, 0, 0, 83, 86, 0, 83, 79,
			81, 0, 76, 0, 73, 0, 76, 0,
			78, 81, 86, 0, 0, 81, 78, 0,
			73, 0, 78, 0, 81, 78, 76, 0,
			74, 0, 79, 0, 76, 0, 73, 76,
			74, 0, 0, 0, 0, 0, 69, 0,
		],
	},
	"seaside": { # Tidepool Walk
		"pulse": 0.32, "tonic": 65, "style": "tide", "solo": "flute", "reply": "guitar",
		"bass": [53, 60, 48, 55, 50, 57, 46, 53, 53, 60, 45, 52, 46, 48, 53, 60],
		"lead": [
			77, 0, 81, 84, 0, 0, 81, 0,
			79, 0, 76, 79, 0, 0, 72, 0,
			74, 0, 77, 81, 0, 0, 84, 0,
			82, 0, 81, 77, 0, 0, 74, 0,
			77, 0, 81, 84, 0, 0, 86, 0,
			84, 0, 81, 76, 0, 0, 72, 0,
			74, 0, 77, 0, 76, 0, 79, 0,
			77, 0, 0, 0, 72, 0, 0, 0,
		],
	},
	"downtown_night": { # The original night theme
		"pulse": 0.36, "tonic": 60, "style": "lullaby", "solo": "keys", "reply": "air",
		"bass": [45, 45, 45, 45, 41, 41, 43, 43],
		"lead": [
			69, 0, 0, 72, 0, 0, 76, 0,
			74, 0, 0, 72, 0, 0, 0, 0,
			65, 0, 0, 69, 0, 0, 72, 0,
			71, 0, 0, 67, 0, 0, 0, 0,
		],
	},
	"home": { # Sun on the Windowsill
		"pulse": 0.31, "tonic": 67, "style": "porch", "solo": "guitar", "reply": "keys",
		"bass": [43, 50, 47, 54, 48, 55, 50, 57, 43, 50, 40, 47, 48, 50, 43, 50],
		"lead": [
			71, 0, 74, 0, 79, 0, 74, 0,
			78, 0, 74, 71, 0, 0, 74, 0,
			72, 0, 76, 79, 0, 0, 76, 0,
			74, 0, 69, 0, 66, 0, 69, 0,
			67, 0, 71, 74, 0, 0, 79, 0,
			76, 0, 74, 71, 0, 0, 67, 0,
			72, 0, 76, 0, 74, 0, 69, 0,
			67, 0, 0, 0, 0, 0, 0, 0,
		],
	},
	"home_night": { # Nightlight Lullaby
		"pulse": 0.38, "tonic": 60, "style": "lullaby", "solo": "chime", "reply": "guitar",
		"bass": [45, 52, 41, 48, 48, 55, 43, 50, 45, 52, 41, 48, 38, 40, 45, 52],
		"lead": [
			69, 0, 0, 72, 76, 0, 0, 72,
			77, 0, 0, 76, 72, 0, 0, 69,
			67, 0, 0, 72, 76, 0, 0, 79,
			74, 0, 0, 71, 67, 0, 0, 0,
			69, 0, 0, 72, 76, 0, 0, 81,
			77, 0, 0, 76, 72, 0, 0, 69,
			74, 0, 77, 0, 76, 0, 71, 0,
			69, 0, 0, 0, 0, 0, 0, 0,
		],
	},
	"mall": { # Window Shopping
		"pulse": 0.26, "tonic": 70, "style": "bossa", "solo": "keys", "reply": "wood",
		"bass": [46, 53, 43, 50, 48, 55, 41, 48, 46, 53, 50, 57, 51, 41, 46, 53],
		"lead": [
			0, 74, 77, 0, 82, 0, 77, 74,
			0, 70, 74, 0, 79, 0, 74, 0,
			0, 72, 75, 0, 79, 0, 82, 79,
			77, 0, 72, 0, 69, 0, 72, 0,
			82, 0, 86, 84, 82, 0, 77, 0,
			81, 0, 77, 74, 0, 0, 77, 0,
			79, 0, 75, 0, 72, 0, 69, 72,
			70, 0, 74, 0, 0, 0, 0, 0,
		],
	},
	"activity": { # A Busy Day
		"pulse": 0.25, "tonic": 60, "style": "skip", "solo": "wood", "reply": "keys",
		"bass": [48, 55, 45, 52, 50, 57, 55, 50, 48, 55, 52, 59, 53, 55, 48, 55],
		"lead": [
			76, 0, 72, 0, 67, 0, 72, 76,
			72, 0, 69, 0, 64, 0, 67, 69,
			74, 0, 77, 0, 81, 77, 74, 0,
			71, 0, 74, 0, 79, 0, 76, 74,
			76, 0, 79, 0, 84, 0, 79, 76,
			71, 0, 76, 0, 79, 76, 71, 0,
			72, 0, 77, 0, 79, 0, 74, 71,
			72, 0, 0, 0, 67, 0, 0, 0,
		],
	},
	"arcade": { # High Score Stroll
		"pulse": 0.19, "tonic": 60, "style": "drive", "solo": "pluck", "reply": "wood",
		"bass": [45, 52, 41, 48, 48, 55, 43, 50, 45, 52, 50, 57, 41, 43, 45, 52],
		"lead": [
			69, 72, 76, 0, 76, 0, 79, 76,
			77, 0, 72, 0, 69, 72, 77, 0,
			79, 81, 84, 0, 79, 0, 76, 79,
			74, 0, 79, 0, 83, 79, 74, 0,
			81, 0, 84, 81, 76, 0, 72, 76,
			77, 0, 81, 77, 74, 0, 69, 0,
			72, 77, 81, 0, 79, 74, 71, 0,
			69, 0, 72, 0, 76, 0, 0, 0,
		],
	},
	"party": { # Better Together
		"pulse": 0.23, "tonic": 67, "style": "skip", "solo": "horn", "reply": "wood",
		"bass": [43, 50, 48, 55, 40, 47, 50, 57, 43, 50, 45, 52, 48, 50, 43, 50],
		"lead": [
			67, 0, 71, 74, 79, 0, 74, 0,
			76, 0, 79, 76, 72, 0, 76, 0,
			71, 0, 76, 79, 83, 0, 79, 0,
			78, 0, 74, 0, 69, 0, 74, 0,
			79, 0, 83, 86, 83, 0, 79, 0,
			81, 0, 76, 72, 69, 0, 72, 0,
			76, 0, 79, 0, 78, 74, 69, 0,
			67, 0, 71, 0, 74, 0, 0, 0,
		],
	},
	"studio": { # A Box of Colors
		"pulse": 0.33, "tonic": 62, "style": "sky", "solo": "chime", "reply": "flute",
		"bass": [50, 57, 45, 52, 47, 54, 43, 50, 50, 57, 42, 49, 43, 45, 50, 57],
		"lead": [
			66, 0, 69, 0, 74, 0, 0, 76,
			73, 0, 69, 0, 76, 0, 0, 73,
			71, 0, 74, 0, 78, 0, 0, 74,
			67, 0, 71, 0, 74, 0, 0, 0,
			69, 0, 74, 0, 78, 0, 0, 81,
			78, 0, 73, 0, 69, 0, 0, 66,
			67, 0, 71, 0, 73, 0, 76, 0,
			74, 0, 0, 0, 69, 0, 0, 0,
		],
	},
	"greenwood": {
		"pulse": 0.30, "tonic": 60, "style": "porch", "solo": "flute", "reply": "guitar",
		"bass": [48, 55, 45, 52, 41, 48, 43, 50],
		"lead": [
			64, 67, 0, 72, 0, 0, 67, 0,
			69, 0, 72, 76, 0, 72, 0, 0,
			65, 0, 69, 0, 72, 0, 0, 0,
			74, 71, 67, 0, 0, 0, 0, 0,
		],
	},
	"hilltop": {
		"pulse": 0.35, "tonic": 62, "style": "sky", "solo": "air", "reply": "chime",
		"bass": [50, 57, 47, 54, 43, 50, 45, 52],
		"lead": [
			74, 0, 0, 81, 0, 0, 78, 0,
			71, 0, 74, 0, 78, 0, 0, 0,
			79, 0, 0, 74, 0, 0, 71, 0,
			69, 0, 73, 76, 0, 0, 0, 0,
		],
	},
	"dance": { # Soft Shoe, kept quiet under the notes players need to hear
		"pulse": 0.22, "tonic": 60, "style": "drive", "solo": "keys", "reply": "pluck",
		"gain": 0.48, "bass": [45, 52, 50, 57, 43, 50, 48, 55, 45, 52, 41, 48, 50, 40, 45, 52],
		"lead": [
			0, 0, 60, 0, 64, 0, 0, 60,
			0, 0, 62, 0, 65, 0, 0, 62,
			0, 0, 59, 0, 62, 0, 0, 59,
			0, 0, 60, 0, 64, 0, 0, 67,
			0, 0, 64, 0, 69, 0, 0, 64,
			0, 0, 60, 0, 65, 0, 0, 60,
			0, 0, 62, 0, 59, 0, 0, 64,
			60, 0, 0, 0, 0, 0, 0, 0,
		],
	},
}


# Activities keep their venue's tune across the entrance, instructions and
# game. The same jobs can also be entered through the job board or Friends.
const ACTIVITIES := {
	"cashier":"grocery","pastry":"bakery","stylist":"salon","nursery":"daycare",
	"teacher":"school", "mail":"post", "mailsort":"post", "pairs":"library", "shelf":"library",
	"bank":"bank", "coinsort":"bank", "chef":"cafe", "grocery":"grocery", "icecream":"icecream",
	"farm":"farm", "chick":"farm", "fish":"beach", "race":"track", "kart":"track",
	"doctor":"hospital", "healthy":"hospital", "dentist":"dentist", "cavity":"dentist",
	"cop":"police", "clue":"police", "fire":"fire", "ladder":"fire",
	"hunt":"park", "hide":"park", "redlight":"park", "treats":"pet_care", "pethide":"pet_care",
	"dance":"dance", "rhythm":"dance", "architect":"studio", "cake":"bakery",
	"fort":"toys", "visit":"living", "birthday":"party",
	"trace_num":"school", "trace_abc":"school", "trace_shape":"school",
	"math":"school", "spell":"school", "shapes":"school", "sums":"school",
	"words":"school", "pattern":"school",
}
const ROOMS := {
	"town_music":SILENT, "piano_practice":SILENT, "piano_song":SILENT,
	"lessons":"school", "reading":"library", "books":"library", "town_collage":"studio",
	"venue_studio":"studio", "home_toys":"toys", "home_party":"party", "bubble_bath":"bathroom",
	"pet_grooming":"pet_care", "pet_dress_up":"pet_care", "pet_tricks":"pet_care",
	"town_neighbor_story":"library",
}


static func _activity(id: String, arcade: bool) -> String:
	if id.begins_with("piano_") or id in ["keys","drums","guitar","paint_mix"]: return SILENT
	if id.begins_with("art_"): return "studio"
	if id == "mechanic": return "garage"
	if id == "carwash": return "carwash"
	var name := id.trim_prefix("p_")
	if ACTIVITIES.has(name): return ACTIVITIES[name]
	if id.begins_with("p_"): return "party"
	return "arcade" if arcade else "activity"


static func song_for(scene: String, district: int, activity: String, night: bool, arcade: bool,
		room := "", address := "home") -> String:
	if scene == "title": return "title"
	if scene == "mini": return _activity(activity, arcade)
	if room.begins_with("intro_") or room.begins_with("job_"):
		return _activity(room.trim_prefix("job_").trim_prefix("intro_"), arcade)
	for shop in ["clothes", "store", "pets"]:
		if room.begins_with(shop): return shop
	var id: String = ROOMS.get(room, room)
	for prefix in ["venue_", "room_", "outing_", "town_"]:
		if id.begins_with(prefix):
			id = id.trim_prefix(prefix)
			break
	if id == SILENT or SONGS.has(id) or Areas.THEMES.has(id): return id
	match scene:
		"home":
			if Areas.THEMES.has(address): return address
			return "home_night" if night else "home"
		"mall":
			return "mall_night" if night else "mall"
		"city":
			return DISTRICTS[clampi(district - 1, 0, 4)] + ("_night" if night else "")
	return "title"


static func degree(tonic: int, index: int) -> int:
	return tonic + SCALE[index % 7] + 12 * (index / 7)


static func score(id: String) -> Dictionary:
	if id == SILENT: return {}
	if SONGS.has(id): return SONGS[id]
	var part: Array = Areas.THEMES[id]
	var tonic: int = part[0]
	var bass := []
	var lead := []
	for chord in part[5]:
		var root := degree(tonic, int(chord) - 1)
		while root > 52: root -= 12
		bass.append(root)
		bass.append(root + 7)
	for token in part[6]:
		if token != " ":
			lead.append(0 if token == "." else degree(tonic, int(token) - 1))
	return {"pulse": part[1] * .001, "tonic": tonic, "style": part[2], "solo": part[3],
		"reply": part[4], "bass": bass, "lead": lead}

extends RefCounted
## Save limits for destinations and pretend projects.

const DESTINATIONS := {"garage": "Mechanic", "carwash": "Car Wash", "train": "Train station", "dig": "Dinosaur dig", "camp": "Camping",
	"space": "Moon trip", "sea": "Underwater trip", "portal": "Robots & portal"}
const PAINT := [Color("#65b9d3"), Color("#eea0ab"), Color("#93c986"), Color("#e9bd64")]
const STATIONS := ["park", "hospital", "beach"]
const TRACK := ["Empty", "Curve", "Straight"]
const BOUNDS := {"soap": 2, "fitted": 31, "scrubbed": 255, "rinsed": 255, "decal": 3, "paint": 3, "rail": 2, "station": 2, "ride": 3, "package": 2, "bones": 7, "skeleton": 1,
	"camp": 7, "rocket": 3, "space": 3, "rocks": 7, "sub": 1, "shells": 7, "reef": 1, "head": 2, "body": 2, "portal": 2}


static func fresh() -> Dictionary:
	var result := {"driving": false, "track": [0, 0, 0]}
	for key in BOUNDS:
		result[key] = 0
	return result


static func prepare(raw) -> Dictionary:
	var state := fresh()
	if typeof(raw) != TYPE_DICTIONARY:
		return state
	state.driving = raw.get("driving") == true
	for key in BOUNDS:
		var value = raw.get(key)
		if typeof(value) == TYPE_INT:
			state[key] = clampi(value, 0, BOUNDS[key])
	# Older saves had one "soaped" flag for the entire car.
	if not raw.has("scrubbed") and state.soap > 0:
		state.scrubbed = 255
		if state.soap == 2: state.rinsed = 255
	state.rinsed &= state.scrubbed
	var track = raw.get("track")
	if typeof(track) == TYPE_ARRAY:
		for i in mini(track.size(), 3):
			if typeof(track[i]) == TYPE_INT:
				state.track[i] = clampi(track[i], 0, TRACK.size() - 1)
	return state

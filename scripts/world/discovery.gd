extends RefCounted
## Small fixed collections and bounded scrapbook scene snapshots.

const DOORS := {
	"moss": {"place": "park", "offset": -117, "name": "Mossbell", "food": "Carrot", "habitat": "Moss bed", "color": "#82bd88"},
	"ember": {"place": "bakery", "offset": 92, "name": "Emberbun", "food": "Berries", "habitat": "Warm nest", "color": "#ecab79"},
	"pearl": {"place": "beach", "offset": -96, "name": "Pearldrop", "food": "Apple", "habitat": "Shell nook", "color": "#96c9eb"},
}
const STICKERS := {
	"book": {"place": "library", "offset": 75, "art": "📖"},
	"note": {"place": "studio", "offset": -79, "art": "♫"},
	"leaf": {"place": "farm", "offset": 81, "art": "🌱"},
}
const WEATHER := ["Clear", "Rain", "Snow"]
const TIMES := ["Town clock", "Day", "Dusk", "Night"]
const FOODS := ["Carrot", "Berries", "Apple"]
const HABITATS := ["Moss bed", "Warm nest", "Shell nook"]
const PROPS := ["Picnic", "Teddy", "Train"]
const MAX_SNAPSHOTS := 12
const LOOK_FIELDS := ["name", "skin", "hair", "hairColor", "eyes", "mouth", "face", "top", "topColor",
	"bottom", "bottomColor", "shoes", "hat", "glasses", "acc"]


static func fresh() -> Dictionary:
	return {"weather": 0, "time": 0, "found": {}, "stickers": {}, "habitats": {}, "snapshots": []}


static func prepare(raw) -> Dictionary:
	var result := fresh()
	if typeof(raw) != TYPE_DICTIONARY:
		return result
	result.weather = option(raw.get("weather"), WEATHER.size())
	result.time = option(raw.get("time"), TIMES.size())
	for key in ["found", "stickers", "habitats"]:
		var values = raw.get(key)
		if typeof(values) == TYPE_DICTIONARY:
			for id in STICKERS if key == "stickers" else DOORS:
				if values.get(id) == true:
					result[key][id] = true
	var shots = raw.get("snapshots")
	if typeof(shots) == TYPE_ARRAY:
		for i in range(maxi(0, shots.size() - MAX_SNAPSHOTS), shots.size()):
			if typeof(shots[i]) == TYPE_DICTIONARY:
				result.snapshots.append(snapshot(shots[i]))
	return result


static func option(value, count: int) -> int:
	return clampi(value, 0, count - 1) if typeof(value) == TYPE_INT else 0


static func snapshot(scene: Dictionary) -> Dictionary:
	var result := {"character": {}, "pet": {}, "weather": option(scene.get("weather"), WEATHER.size()),
		"time": option(scene.get("time"), TIMES.size()), "prop": option(scene.get("prop"), PROPS.size()),
		"x": 203.0, "title": "Pretend scene"}
	var source = scene.get("character")
	if typeof(source) == TYPE_DICTIONARY:
		for key in LOOK_FIELDS:
			var value = source.get(key)
			if typeof(value) == TYPE_STRING:
				result.character[key] = value.left(32)
		if result.character.size() != LOOK_FIELDS.size():
			result.character = {}
	var pet = scene.get("pet")
	if typeof(pet) == TYPE_DICTIONARY and typeof(pet.get("color")) == TYPE_STRING and Color.html_is_valid(pet.color):
		var species = pet.get("type")
		if typeof(species) == TYPE_STRING and G.PET_TYPES.has(species):
			result.pet = {"color": pet.color.left(9), "type": species, "spots": pet.get("spots") == true}
			var acc = pet.get("acc")
			if typeof(acc) == TYPE_STRING and G.PET_ACC.has(acc):
				result.pet.acc = acc
	var x = scene.get("x")
	if typeof(x) in [TYPE_FLOAT, TYPE_INT] and is_finite(x):
		result.x = clampf(x, 38.0, 352.0)
	var title = scene.get("title")
	if typeof(title) == TYPE_STRING:
		result.title = title.left(30)
	return result

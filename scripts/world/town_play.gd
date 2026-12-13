extends RefCounted
## Bounded saved activities shared by town interiors.

const CROPS := ["Flower", "Carrot", "Tomato"]
const STAMPS := ["Star", "Flower", "Heart"]
const NOTES := ["Drum", "Low note", "High note"]
const MAX_NOTES := 12
const DAYCARE_TOY_COUNT := 8
const STORY := {
	"mimi": {"title": "Flowers for Mimi", "item": "flowers", "clue": "Could you bring me the flowers by the window?",
		"spots": ["Toy box", "Window", "Bookshelf"], "answer": 1, "thanks": "Mimi put the flowers in her favorite vase."},
	"otto": {"title": "Otto's missing hat", "item": "hat", "clue": "I lost my hat near the couch. Can you look for it?",
		"spots": ["Piano", "Fish tank", "Couch"], "answer": 2, "thanks": "Otto put his hat on and played you a tune."},
	"juno": {"title": "Juno's bookmark", "item": "bookmark", "clue": "My bookmark may be on the bookshelf. Would you check?",
		"spots": ["Bookshelf", "Plant", "Bed"], "answer": 0, "thanks": "Juno marked her page and read you a story."},
	"leo": {"title": "Leo's beach postcard", "item": "postcard", "clue": "My beach postcard should be by the fridge. Can you find it?",
		"spots": ["TV", "Beanbag", "Fridge"], "answer": 2, "thanks": "Leo put your beach postcard up on the wall."},
}


static func fresh() -> Dictionary:
	var plots := []
	for i in 3:
		plots.append({"crop": 0, "stage": 0})
	return {"garden": plots, "harvested": [0, 0, 0], "greenhouse": plots.duplicate(true),
		"greenhouse_harvested": [0, 0, 0], "stories": {}, "collage": [0, 0, 0, 0, 0, 0], "notes": [], "daycare": []}


static func prepare(raw) -> Dictionary:
	var result := fresh()
	if typeof(raw) != TYPE_DICTIONARY:
		return result
	for key in ["garden", "greenhouse"]:
		var plots = raw.get(key)
		if typeof(plots) == TYPE_ARRAY:
			for i in mini(plots.size(), 3):
				if typeof(plots[i]) == TYPE_DICTIONARY:
					result[key][i].crop = _valid_int(plots[i].get("crop"), 0, CROPS.size() - 1)
					result[key][i].stage = _valid_int(plots[i].get("stage"), 0, 3)
	_array_slots(result.harvested, raw.get("harvested"), 9999)
	_array_slots(result.greenhouse_harvested, raw.get("greenhouse_harvested"), 9999)
	_array_slots(result.collage, raw.get("collage"), STAMPS.size())
	var notes = raw.get("notes")
	if typeof(notes) == TYPE_ARRAY:
		for note in notes:
			if result.notes.size() == MAX_NOTES:
				break
			if typeof(note) == TYPE_INT and note >= 0 and note < NOTES.size():
				result.notes.append(note)
	var stories = raw.get("stories")
	if typeof(stories) == TYPE_DICTIONARY:
		for id in STORY:
			if stories.has(id):
				result.stories[id] = _valid_int(stories[id], 0, 2)
	var layout = raw.get("daycare")
	if layout is Array and layout.size() == DAYCARE_TOY_COUNT:
		for point in layout:
			if not point is Array or point.size() != 2:
				return result
			for coordinate in point:
				if typeof(coordinate) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(coordinate):
					return result
		result.daycare = layout.duplicate(true)
	return result


static func _array_slots(out: Array, raw, limit: int) -> void:
	if typeof(raw) == TYPE_ARRAY:
		for i in mini(raw.size(), out.size()):
			out[i] = _valid_int(raw[i], 0, limit)


static func _valid_int(value, lowest: int, highest: int) -> int:
	return clampi(value, lowest, highest) if typeof(value) == TYPE_INT else lowest

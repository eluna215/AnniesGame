extends RefCounted
## Bounded local props and recipes for the home kitchen. Used by saves and the kitchen room.

const FOOD := {
	"milk": ["🥛", "Milk"], "strawberry": ["🍓", "Strawberry"], "lemon": ["🍋", "Lemon"],
	"bread": ["🍞", "Bread"], "cheese": ["🧀", "Cheese"], "batter": ["🥣", "Batter"],
	"sandwich": ["🥪", "Sandwich"], "smoothie": ["🥤", "Smoothie"], "cake": ["🍰", "Cake"],
}
const SUPPLIES := {"fridge": ["milk", "strawberry", "lemon"], "cupboard": ["bread", "cheese", "batter"]}
const CAPACITY := {"counter": 4, "plate": 2, "blender": 2, "oven": 2}
const RECIPES := {
	"blender": {"needs": ["milk", "strawberry"], "makes": "smoothie"},
	"plate": {"needs": ["bread", "cheese"], "makes": "sandwich"},
	"oven": {"needs": ["batter"], "makes": "cake"},
}


static func empty() -> Dictionary:
	return {"counter": [], "plate": [], "blender": [], "oven": []}


static func prepare(raw) -> Dictionary:
	var kitchen = empty()
	if typeof(raw) != TYPE_DICTIONARY:
		return kitchen
	for slot in CAPACITY:
		var stored = raw.get(slot)
		if typeof(stored) != TYPE_ARRAY:
			continue
		for item in stored:
			if typeof(item) == TYPE_STRING and FOOD.has(item):
				kitchen[slot].append(item)
			if kitchen[slot].size() == CAPACITY[slot]:
				break
	return kitchen


## A prop points to its storage, slot index, and item ID. Supply items can always be taken again.
static func move(kitchen: Dictionary, prop: Dictionary, target: String) -> Dictionary:
	var origin: String = prop.slot
	var item: String = prop.id
	var index: int = prop.index
	if CAPACITY.has(origin):
		if index < 0 or index >= kitchen[origin].size() or kitchen[origin][index] != item:
			return {"message": "Pick something else."}
	elif not SUPPLIES.has(origin) or not SUPPLIES[origin].has(item):
		return {"message": "Pick something else."}
	if origin == target:
		return {"message": "That can stay right there."}
	if CAPACITY.has(target) and kitchen[target].size() >= CAPACITY[target]:
		return {"message": "That spot is full. Move something out first."}
	if target == "serve" and item == "batter":
		return {"message": "Batter goes in the oven first!"}
	if not CAPACITY.has(target) and target != "serve":
		return {"message": "Try the counter, plate, blender, or oven."}

	var next = kitchen.duplicate(true)
	if CAPACITY.has(origin):
		next[origin].remove_at(index)
	if target == "serve":
		return {"state": next, "reaction": "tongue" if item == "lemon" else "grin",
			"message": "That lemon is sour! 😝" if item == "lemon" else "Yum! 😋"}
	next[target].append(item)
	var recipe = RECIPES.get(target)
	if recipe != null:
		var ingredients: Array = next[target].duplicate()
		ingredients.sort()
		if ingredients == recipe.needs:
			next[target] = [recipe.makes]
			return {"state": next, "message": "%s is ready!" % FOOD[recipe.makes][1]}
	return {"state": next, "message": "%s moved." % FOOD[item][1]}

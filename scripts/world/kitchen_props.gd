extends RefCounted
## Bounded local props and recipes for the home kitchen. Used by saves and the kitchen room.

const FOOD := {
	"milk":"Milk", "strawberry":"Strawberry", "lemon":"Lemon", "banana":"Banana", "tomato":"Tomato",
	"apple":"Apple", "bread":"Bread", "cheese":"Cheese", "batter":"Batter", "potato":"Potato",
	"carrot":"Carrot", "orange":"Orange", "sandwich":"Sandwich", "smoothie":"Berry smoothie",
	"cake":"Cake", "lemonade":"Pink lemonade", "shake":"Banana shake", "sunrise":"Sunrise juice",
	"juice":"Citrus punch", "salad":"Tomato salad", "fruit":"Fruit salad", "split":"Banana split",
	"toast":"Tomato toast", "spud":"Cheesy potato", "baked":"Baked apple"
}
const SUPPLIES := {
	"fridge": ["milk","strawberry","lemon","banana","tomato","apple"],
	"cupboard": ["bread","cheese","batter","potato","carrot","orange"]
}
const CAPACITY := {"counter": 4, "plate": 2, "blender": 2, "oven": 2}
# The same list drives both the illustrated book and cooking. Ingredients
# are sorted for order-independent matching. Batter bakes on its own.
const RECIPES := [
	{"at":"blender","needs":["milk","strawberry"],"makes":"smoothie"},
	{"at":"plate","needs":["bread","cheese"],"makes":"sandwich"},
	{"at":"oven","needs":["batter"],"makes":"cake"},
	{"at":"blender","needs":["lemon","strawberry"],"makes":"lemonade"},
	{"at":"plate","needs":["apple","strawberry"],"makes":"fruit"},
	{"at":"oven","needs":["cheese","potato"],"makes":"spud"},
	{"at":"blender","needs":["banana","milk"],"makes":"shake"},
	{"at":"plate","needs":["cheese","tomato"],"makes":"salad"},
	{"at":"oven","needs":["bread","tomato"],"makes":"toast"},
	{"at":"blender","needs":["carrot","orange"],"makes":"sunrise"},
	{"at":"plate","needs":["banana","strawberry"],"makes":"split"},
	{"at":"oven","needs":["apple"],"makes":"baked"},
	{"at":"blender","needs":["lemon","orange"],"makes":"juice"}
]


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
	var ingredients: Array = next[target].duplicate()
	ingredients.sort()
	for recipe in RECIPES:
		if recipe.at == target and ingredients == recipe.needs:
			next[target] = [recipe.makes]
			return {"state": next, "made": recipe.makes, "message": "%s is ready!" % FOOD[recipe.makes]}
	return {"state": next, "message": "%s moved." % FOOD[item]}

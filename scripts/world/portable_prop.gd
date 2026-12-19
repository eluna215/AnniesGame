extends RefCounted
## One soft toy with a single carrier or a resting spot in the player's world.

const Art = preload("res://scripts/draw/art.gd")
const REACH := 130.0
const HIT_SIZE := Vector2(66, 68)
const EXTRA_NAMES := {"basket": "Picnic basket", "train": "Toy train", "backpack": "Backpack"}


static func fresh() -> Dictionary:
	return {"scene": "home", "x": 680.0, "carrier": -1}


static func prepare(raw, roster_size: int, world_width: float) -> Dictionary:
	var prop = fresh()
	if typeof(raw) != TYPE_DICTIONARY:
		return prop
	var scene = raw.get("scene")
	var x = raw.get("x")
	var carrier = raw.get("carrier")
	if typeof(scene) == TYPE_STRING and scene in ["home", "city"]:
		prop.scene = scene
	if prop.scene == "home" and raw.get("home_id") is String:
		prop.home_id = raw.home_id
	if (typeof(x) == TYPE_INT or typeof(x) == TYPE_FLOAT) and is_finite(x):
		prop.x = clampf(x, 0.0, world_width)
	if typeof(carrier) == TYPE_INT and carrier >= 0 and carrier < roster_size:
		prop.carrier = carrier
	return prop


static func recipe(raw) -> Dictionary:
	if not raw is Dictionary or not raw.get("frosting") is String or not raw.get("toppings") is Array:
		return {}
	if raw.frosting not in ["Berry", "Vanilla"]:
		return {}
	var toppings := []
	for topping in raw.toppings:
		if topping is String and topping in ["Stars", "Berries"] and topping not in toppings:
			toppings.append(topping)
	if toppings.is_empty():
		return {}
	var result := {"frosting": raw.frosting, "toppings": toppings}
	var marks := []
	if raw.get("marks") is Array:
		for item in raw.marks.slice(0, 24):
			if item is Array and item.size() == 3 and item[0] is String and (item[0] in toppings or item[0] == "Cream") \
					and item[1] is int and item[2] is int and item[1] in range(-39, 40) and item[2] in range(-11, 12):
				marks.append([item[0], item[1], item[2]])
	if not marks.is_empty():
		result.marks = marks
	return result


## Coordinates are local to the top of the cake, so the same decorations fit
## the counter, the carried cake, Mimi's wall and the scrapbook.
static func draw_toppings(ci: CanvasItem, origin: Vector2, scale: float, cake: Dictionary) -> void:
	var decorations: Array = cake.get("marks", [])
	if decorations.is_empty() and cake.has("toppings"):
		# Cakes made before direct decoration kept only the topping names.
		decorations = []
		if "Berries" in cake.toppings:
			decorations.append_array([["Berries", -26, -4], ["Berries", 0, -4], ["Berries", 26, -4]])
		if "Stars" in cake.toppings:
			decorations.append_array([["Stars", -13, 5], ["Stars", 13, 5]])
	for item in decorations:
		var at := origin + Vector2(item[1], item[2]) * scale
		match item[0]:
			"Cream":
				Art.circ(ci, at.x, at.y, 4.3 * scale, Color("#ffefbd"))
				Art.circ(ci, at.x - scale, at.y - scale, 3.4 * scale, Color.WHITE)
			"Berries":
				Art.circ(ci, at.x, at.y, 5.3 * scale, Color("#c5355f"))
				Art.ell(ci, at.x + 2 * scale, at.y - 5 * scale, 3.4 * scale, 1.9 * scale, Color("#448356"))
				Art.circ(ci, at.x - 1.5 * scale, at.y - scale, 1.4 * scale, Color("#ff9fa6"))
			"Stars":
				Art.star(ci, at.x, at.y, 6.7 * scale, Color("#c87d23"))
				Art.star(ci, at.x, at.y - scale, 5.6 * scale, Color("#ffe058"))


static func draw_cake(ci: CanvasItem, at: Vector2, cake: Dictionary) -> void:
	var icing := Color("#fff3cf") if cake.frosting == "Vanilla" else Color("#e79fbc")
	var x := at.x
	var y := at.y
	Art.ell(ci, x, y + 12, 24, 6, Color("#faf5ff"))
	Art.rr(ci, x - 19, y - 6, 38, 18, 5, Color("#bb714a"))
	Art.rr(ci, x - 19, y + 3, 38, 3, 1, icing)
	Art.rr(ci, x - 20, y - 10, 40, 10, 4, icing)
	Art.ell(ci, x, y - 10, 20, 5, icing.lightened(0.16))
	if not cake.get("marks", []).is_empty():
		draw_toppings(ci, Vector2(x, y - 10), 0.43, cake)
		return
	if "Berries" in cake.toppings:
		for offset in [-12, 0, 12]:
			Art.circ(ci, x + offset, y - 12, 3, Color("#bd3559"))
	if "Stars" in cake.toppings:
		for offset in [-7, 7]:
			Art.star(ci, x + offset, y - 6, 5, Color("#f5b62e"))


static func resting_x(prop: Dictionary, bounds: Vector2) -> float:
	return clampf(prop.x, bounds.x, bounds.y)


static func spot(prop: Dictionary, scene: String, active: int, player: Vector2, face: float, floor_y: float, bounds: Vector2, home_id := "apartment"):
	if prop.is_empty():
		return null
	if prop.carrier >= 0:
		return player + Vector2(42.0 * face, -72.0) if prop.carrier == active else null
	if prop.scene == scene and (scene != "home" or prop.get("home_id", "apartment") == home_id):
		return Vector2(resting_x(prop, bounds), floor_y - 20.0)
	return null


static func hit(at: Vector2, center) -> bool:
	return center != null and Rect2(center - HIT_SIZE * 0.5, HIT_SIZE).has_point(at)


static func draw_teddy(ci: CanvasItem, center: Vector2, label: String) -> void:
	var brown = Color("#a65c3c")
	var tan = Color("#e4aa74")
	Art.circ(ci, center.x, center.y, 23, Color("#fff4c7"))
	Art.ell(ci, center.x, center.y + 9, 10, 12, brown)
	for side in [-1.0, 1.0]:
		Art.circ(ci, center.x + side * 10, center.y - 12, 5, brown)
		Art.circ(ci, center.x + side * 10, center.y + 14, 5, brown)
	Art.circ(ci, center.x, center.y - 6, 12, brown)
	Art.ell(ci, center.x, center.y - 2, 6, 4, tan)
	Art.circ(ci, center.x, center.y - 3, 2, Art.DARK)
	for side in [-1.0, 1.0]:
		Art.circ(ci, center.x + side * 4, center.y - 8, 1.7, Art.DARK)
	Art.rr(ci, center.x - 8, center.y + 5, 16, 4, 2, Color("#f36e78"))
	if label != "":
		Art.bubble(ci, center.x, center.y - 19, label)


static func draw_item(ci: CanvasItem, id: String, center: Vector2, label: String) -> void:
	if id == "teddy":
		draw_teddy(ci, center, label)
		return
	var x := center.x
	var y := center.y
	Art.circ(ci, x, y, 23, Color("#fff4c7"))
	match id:
		"cake":
			draw_cake(ci, center, G.portable_item(id))
		"basket":
			ci.draw_arc(center + Vector2(0, -2), 13, PI, TAU, 16, Color("#a4653f"), 4, true)
			Art.rr(ci, x - 17, y - 4, 34, 19, 6, Color("#c98c59"))
			Art.rr(ci, x - 17, y - 4, 34, 5, 2, Color("#df646d"))
		"train":
			Art.rr(ci, x - 17, y - 8, 34, 18, 5, Color("#588bd8"))
			Art.rr(ci, x - 16, y - 15, 15, 13, 3, Color("#f17778"))
			Art.circ(ci, x - 10, y + 10, 5, Art.DARK)
			Art.circ(ci, x + 10, y + 10, 5, Art.DARK)
		"backpack":
			Art.rr(ci, x - 12, y - 16, 24, 33, 8, Color("#8d65d2"))
			Art.rr(ci, x - 8, y + 1, 16, 10, 4, Color("#c4a9ff"))
	if label != "":
		Art.bubble(ci, x, y - 19, label)

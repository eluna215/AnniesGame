extends RefCounted
## Bakery, grocery checkout, and salon play.

const TownPanel = preload("res://scripts/ui/town_panel.gd")
const Art = preload("res://scripts/draw/art.gd")
const PortableProp = preload("res://scripts/world/portable_prop.gd")
const STOCK := ["Apple", "Carrot", "Milk", "Bread", "Rice", "Cheese"]
const STOCK_ICON := ["🍎", "🥕", "🥛", "🍞", "🍚", "🧀"]
const AISLES := ["Produce", "Breakfast", "Pantry"]


static func bakery(ui) -> void:
	var cake := {"frosting": "", "toppings": [], "stage": 0}
	var panel := TownPanel.new(ui, "Bakery", "town_bakery", func(ci): _draw_bakery(ci, cake), "Choose frosting for the cake.")
	var buttons := {}
	for flavor in ["Vanilla", "Berry"]:
		buttons[flavor] = panel.action("%s frosting" % flavor, func():
			cake.frosting = flavor
			_update_bakery(panel, cake, buttons), ui.BLUE)
	for topping in ["Berries", "Stars"]:
		buttons[topping] = panel.action("Add %s" % topping.to_lower(), func():
			if topping not in cake.toppings:
				cake.toppings.append(topping)
			_update_bakery(panel, cake, buttons))
	buttons.display = panel.action("Put in display", func():
		cake.stage = 1
		_update_bakery(panel, cake, buttons), ui.GREEN)
	buttons.box = panel.action("Box for customer", func():
		cake.stage = 2
		Snd.sfx("good")
		_update_bakery(panel, cake, buttons), ui.GREEN)
	buttons.mimi = panel.action("Take to Mimi", func(): _take_cake(panel, cake), ui.BLUE)
	buttons.undo = panel.action("Undo", func():
		if cake.stage == 1:
			cake.stage = 0
		elif not cake.toppings.is_empty():
			cake.toppings.pop_back()
		else:
			cake.frosting = ""
		_update_bakery(panel, cake, buttons))
	panel.pic.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.pic.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if cake.stage == 0 and Rect2(155, 60, 120, 90).has_point(e.position):
				if cake.frosting == "":
					cake.frosting = "Vanilla"
				elif cake.toppings.size() < 2:
					cake.toppings.append("Stars" if "Berries" in cake.toppings else "Berries")
				else:
					cake.stage = 1
				_update_bakery(panel, cake, buttons)
				Snd.sfx("pop"))
	buttons.reset = panel.action("New cake", func(): bakery(ui))
	panel.exit()
	_update_bakery(panel, cake, buttons)


static func _take_cake(panel, cake: Dictionary) -> void:
	var existing := G.portable_item("cake")
	if not existing.is_empty():
		if existing.carrier >= 0:
			panel.show_message("%s has a cake for Mimi. Visit Mimi’s House!" % G.save.chars[existing.carrier].name)
			return
		# A dropped cake can always be found again, even after changing houses.
		if G.carried_prop(G.save.active) == "":
			existing.carrier = G.save.active
			if not G.save_game():
				existing.carrier = -1
				return
		else:
			panel.show_message("Put down your toy first, then come back for your cake.")
			return
	else:
		if G.carried_prop(G.save.active) != "":
			panel.show_message("Put down your toy before taking the cake.")
			return
		var prop := PortableProp.recipe(cake)
		if prop.is_empty():
			return
		prop.merge({"scene": "city", "x": G.place("bakery").x, "carrier": G.save.active})
		G.save.extra_props.cake = prop
		if not G.save_game():
			G.save.extra_props.erase("cake")
			return
	panel.ui.close()
	panel.ui.main.city._refresh_overlay()
	Snd.sfx("good")
	G.say("Take your cake to Mimi’s House on the map!")


static func _update_bakery(panel, cake: Dictionary, buttons: Dictionary) -> void:
	var decorating: bool = cake.stage == 0
	var frosted: bool = cake.frosting != ""
	for flavor in ["Vanilla", "Berry"]:
		buttons[flavor].disabled = not decorating
	for topping in ["Berries", "Stars"]:
		buttons[topping].disabled = not decorating or not frosted or topping in cake.toppings
	buttons.display.disabled = not decorating or cake.toppings.is_empty()
	buttons.box.disabled = cake.stage != 1
	buttons.reset.disabled = cake.stage != 2
	var existing := G.portable_item("cake")
	buttons.mimi.disabled = cake.stage != 1
	buttons.mimi.text = "Take to Mimi" if existing.is_empty() else ("Find my cake" if existing.carrier >= 0 else "Pick up earlier cake")
	buttons.undo.disabled = not frosted or cake.stage == 2
	for button in buttons.values():
		button.visible = not button.disabled
	var hint: String = ["Tap the cake or choose frosting.", "Who is your cake for?", "The customer has their cake. Make another whenever you like!"][cake.stage]
	if decorating and frosted:
		hint = "Add a topping, then put your cake in the display."
	panel.show_message(hint)


static func _draw_bakery(ci: CanvasItem, cake: Dictionary) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#f9e3e7"))
	Art.rr(ci, 22, 132, 376, 32, 9, Color("#d9a77f"))
	var x := 215.0 if cake.stage != 1 else 300.0
	Art.rr(ci, 254, 39, 120, 96, 13, Color(1, 1, 1, 0.55))
	Art.rr(ci, 258, 116, 112, 17, 6, Color("#ba8d76"))
	if cake.stage == 2:
		Art.rr(ci, x - 60, 76, 120, 60, 10, Color("#f9f1e2"))
		Art.rr(ci, x - 60, 70, 120, 18, 6, Color("#eea2b8"))
		Art.star(ci, x, 110, 13, Color("#e6b74f"))
		return
	Art.ell(ci, x, 133, 63, 10, Color("#fbf8f3"))
	Art.rr(ci, x - 46, 93, 92, 38, 9, Color("#d59868"))
	Art.ell(ci, x, 95, 46, 12, Color("#e7ad7a"))
	if cake.frosting != "":
		var icing := Color("#fff3cf") if cake.frosting == "Vanilla" else Color("#e79fbc")
		Art.rr(ci, x - 47, 81, 94, 25, 9, icing)
		Art.ell(ci, x, 84, 46, 12, icing.lightened(0.15))
	if "Berries" in cake.toppings:
		for offset in [-26, 0, 26]:
			Art.circ(ci, x + offset, 80, 6, Color("#ce5674"))
	if "Stars" in cake.toppings:
		for offset in [-13, 13]:
			Art.star(ci, x + offset, 88, 7, Color("#f3bd46"))


static func grocery(ui) -> void:
	var cart := {"taken": false, "aisle": 0, "items": [], "stage": 0}
	var panel := TownPanel.new(ui, "Grocery", "town_grocery", func(ci): _draw_grocery(ci, cart), "Take a cart to start shopping.")
	var buttons := {}
	buttons.cart = panel.action("Take cart", func():
		if cart.taken:
			cart.aisle = (cart.aisle + 1) % AISLES.size()
		else:
			cart.taken = true
		_update_grocery(panel, cart, buttons), ui.BLUE)
	for i in STOCK.size():
		buttons[STOCK[i]] = panel.action("Add %s" % STOCK[i].to_lower(), func():
			cart.items.append(i)
			_update_grocery(panel, cart, buttons))
	buttons.checkout = panel.action("Go to checkout", func():
		cart.stage = 1 if cart.items.any(func(i): return i < 2) else 2
		_update_grocery(panel, cart, buttons), ui.GREEN)
	buttons.weigh = panel.action("Weigh produce", func():
		cart.stage = 2
		_update_grocery(panel, cart, buttons), ui.GREEN)
	buttons.scan = panel.action("Scan items", func():
		cart.stage = 3
		Snd.sfx("tap")
		_update_grocery(panel, cart, buttons), ui.GREEN)
	buttons.bag = panel.action("Bag groceries", func():
		cart.stage = 4
		Snd.sfx("good")
		_update_grocery(panel, cart, buttons), ui.GREEN)
	buttons.reset = panel.action("Shop again", func(): grocery(ui))
	panel.exit()
	_update_grocery(panel, cart, buttons)


static func _update_grocery(panel, cart: Dictionary, buttons: Dictionary) -> void:
	buttons.cart.text = "Push cart" if cart.taken else "Take cart"
	buttons.cart.visible = cart.stage == 0
	for i in STOCK.size():
		buttons[STOCK[i]].visible = cart.taken and cart.stage == 0 and int(i / 2.0) == cart.aisle
		buttons[STOCK[i]].disabled = i in cart.items
	buttons.checkout.visible = cart.stage == 0 and not cart.items.is_empty()
	buttons.weigh.visible = cart.stage == 1
	buttons.scan.visible = cart.stage == 2
	buttons.bag.visible = cart.stage == 3
	buttons.reset.visible = cart.stage == 4
	var hint: String = ["Take a cart to start shopping.", "Set the produce on the scale.", "Tap the scanner at checkout.", "Pack the groceries into a bag.", "Groceries packed! You can shop again anytime."][cart.stage]
	if cart.stage == 0 and cart.taken:
		hint = "%s aisle · %d in your cart" % [AISLES[cart.aisle], cart.items.size()]
	elif cart.stage == 2 and cart.items.any(func(i): return i < 2):
		var grams := (180 if 0 in cart.items else 0) + (95 if 1 in cart.items else 0)
		hint = "%d g of produce. Now scan the items." % grams
	panel.show_message(hint)


static func _draw_grocery(ci: CanvasItem, cart: Dictionary) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#e8f4dc"))
	Art.rr(ci, 24, 114, 372, 38, 10, Color("#b78261"))
	if cart.stage == 0:
		var shelf: int = cart.aisle * 2
		for i in 2:
			Art.rr(ci, 40 + i * 69, 42, 58, 69, 12, Color("#fff7e5"))
			Art.txt(ci, STOCK_ICON[shelf + i], 69 + i * 69, 76, 34, Art.DARK)
		if cart.taken:
			var x: float = 245.0 + cart.aisle * 20.0
			Art.rr(ci, x - 30, 84, 94, 42, 10, Color("#72a8ac"))
			Art.circ(ci, x - 12, 131, 8, Art.DARK)
			Art.circ(ci, x + 45, 131, 8, Art.DARK)
	else:
		Art.rr(ci, 44, 83, 85, 42, 8, Color("#82a6bc"))
		Art.rr(ci, 147, 91, 74, 27, 7, Color("#4c728a"))
		Art.rr(ci, 154, 95, 61, 5, 2, Color("#f4a1a9"))
		if cart.stage == 4:
			Art.rr(ci, 273, 76, 98, 65, 10, Color("#e3b27c"))
			ci.draw_arc(Vector2(322, 76), 19, PI, TAU, 16, Color("#aa7e57"), 4, true)
	for j in cart.items.size():
		Art.txt(ci, STOCK_ICON[cart.items[j]], 248 + j % 3 * 32, 64 + int(j / 3.0) * 23, 22, Art.DARK)


static func salon(ui) -> void:
	var character := G.me()
	if character.is_empty():
		return
	var state := {"look": character.duplicate(), "step": ""}
	var panel := TownPanel.new(ui, "Salon", "town_salon", func(ci): _draw_salon(ci, state), "Try a look in the mirror or give your hair a wash.")
	var styles: Array = G.OPT.hair
	var colors: Array = G.OPT.hairColor
	panel.action("Next hairstyle", func():
		state.look.hair = styles[(styles.find(state.look.hair) + 1) % styles.size()]
		panel.show_message("Trying %s hair." % state.look.hair), ui.BLUE)
	panel.action("Next color", func():
		state.look.hairColor = colors[(colors.find(state.look.hairColor) + 1) % colors.size()]
		panel.show_message("Trying a new hair color."), ui.BLUE)
	var dry := panel.action("Dry hair", Callable(), ui.GREEN)
	dry.disabled = true
	panel.action("Wash hair", func():
		state.step = "wet"
		dry.disabled = false
		Snd.sfx("pop")
		panel.show_message("Hair washed. Use the dryer when you're ready."), ui.GREEN)
	dry.pressed.connect(func():
		state.step = "dry"
		dry.disabled = true
		Snd.sfx("good")
		panel.show_message("All dry!"))
	panel.action("Restore saved look", func():
		state.look = character.duplicate()
		state.step = ""
		dry.disabled = true
		panel.show_message("Your saved look is back."))
	panel.action("Keep look", func():
		if is_same(character, G.me()):
			character.hair = state.look.hair
			character.hairColor = state.look.hairColor
			G.save_game()
			ui.main.refresh_all()
			panel.show_message("Your hairstyle is saved."), ui.YELLOW)
	panel.exit()


static func _draw_salon(ci: CanvasItem, state: Dictionary) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#eee5fb"))
	Art.rr(ci, 116, 12, 184, 150, 29, Color("#a986b9"))
	Art.rr(ci, 124, 20, 168, 134, 24, Color("#def4ff"))
	Art.draw_char(ci, state.look, Art.xf(207, 151, 0.67))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if state.step == "wet":
		for p in [Vector2(183, 40), Vector2(212, 34), Vector2(227, 48)]:
			Art.circ(ci, p.x, p.y, 6, Color("#77cdef"))
	elif state.step == "dry":
		Art.star(ci, 243, 44, 10, Color("#f4c85a"))

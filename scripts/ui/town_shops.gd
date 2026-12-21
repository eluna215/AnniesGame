extends RefCounted
## Bakery, grocery checkout, and salon play.

const TownPanel = preload("res://scripts/ui/town_panel.gd")
const Art = preload("res://scripts/draw/art.gd")
const PortableProp = preload("res://scripts/world/portable_prop.gd")


const SHIFTS := {
	"bakery":["pastry","Pastry chef","Decorate cakes"],
	"grocery":["cashier","Grocery clerk","Shopping cart"],
	"salon":["stylist","Style a client","My hairstyle"],
	"daycare":["nursery","Help the babies","Toy room"]
}


static func enter(ui,id: String) -> void:
	var room := preload("res://scripts/ui/venue.gd").new()
	var choices: Array = SHIFTS[id]
	room.build(ui,G.place(id).name,"venue_"+id,id,"Tap a station or bring it to your character.")
	room.put(choices[0],choices[1],ui.main.start_game.bind(choices[0]))
	room.put("free_"+id,choices[2],free_play.bind(ui,id))
	if id=="grocery" and Net.online and not Net.friends.is_empty():
		room.top(ui.mk_btn("Play together",ui.GREEN,Party.invite.bind("p_grocery"),17))


static func free_play(ui,id: String) -> void:
	match id:
		"grocery": grocery(ui)
		"bakery": bakery(ui)
		"salon": salon(ui)
		"daycare": preload("res://scripts/ui/daycare.gd").new().open(ui)


static func bakery(ui) -> void:
	var cake := {"frosting": "", "toppings": [], "stage": 0, "marks": [], "tool": "Berries", "history": [], "dragging": false}
	var panel := TownPanel.new(ui, "Bakery", "town_bakery", func(ci): _draw_bakery(ci, cake), "Choose frosting for the cake.")
	panel.pic.name = "CakeBoard"
	panel.pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var buttons := {}
	for flavor in ["Vanilla", "Berry"]:
		buttons[flavor] = panel.action("%s frosting" % flavor, func():
			_remember_cake(cake)
			cake.frosting = flavor
			_update_bakery(panel, cake, buttons), ui.BLUE)
	for topping in ["Berries", "Stars"]:
		buttons[topping] = panel.action("Add %s" % topping.to_lower(), func():
			_remember_cake(cake)
			cake.tool = topping
			for x in ([-26, 0, 26] if topping == "Berries" else [-14, 14]):
				_place_mark(cake, Vector2(x, -4 if topping == "Berries" else 6))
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
		elif not cake.history.is_empty():
			cake.merge(cake.history.pop_back(), true)
		_update_bakery(panel, cake, buttons))
	panel.pic.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.pic.gui_input.connect(func(e):
		if cake.stage != 0:
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			cake.dragging = false
			if not e.pressed:
				return
			if e.position.x < 95:
				cake.tool = "Cream"
			elif e.position.x > 325:
				cake.tool = "Berries" if e.position.y < 88 else "Stars"
			elif Rect2(109, 31, 202, 105).has_point(e.position):
				_remember_cake(cake)
				if cake.frosting == "":
					cake.frosting = "Vanilla"
				else:
					cake.dragging = cake.tool == "Cream"
					_place_mark(cake, (e.position - Vector2(210, 68)) * 0.5)
			else:
				return
			panel.pic.accept_event()
			_update_bakery(panel, cake, buttons)
			Snd.sfx("pop")
		elif e is InputEventMouseMotion and cake.dragging and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var pt: Vector2 = (e.position - Vector2(210, 68)) * 0.5
			if absf(pt.x) <= 42 and absf(pt.y) <= 16:
				_place_mark(cake, pt)
				panel.pic.queue_redraw())
	panel.drop = func(button: Button, at: Vector2):
		if not Rect2(107,24,206,120).has_point(at): return
		if button in [buttons.Berries,buttons.Stars]:
			_remember_cake(cake)
			cake.tool = "Berries" if button == buttons.Berries else "Stars"
			_place_mark(cake,(at-Vector2(210,68))*0.5)
			_update_bakery(panel,cake,buttons)
			Snd.sfx("pop")
		else:
			button.pressed.emit()
	buttons.reset = panel.action("New cake", func(): bakery(ui))
	panel.exit()
	_update_bakery(panel, cake, buttons)


static func _remember_cake(cake: Dictionary) -> void:
	if cake.history.size() >= 32:
		cake.history.pop_front()
	cake.history.append({"frosting": cake.frosting, "marks": cake.marks.duplicate(), "toppings": cake.toppings.duplicate()})


static func _place_mark(cake: Dictionary, point: Vector2) -> void:
	var x := clampi(roundi(point.x), -39, 39)
	var limit := roundi(11.0 * sqrt(1.0 - pow(x / 44.0, 2)))
	var y := clampi(roundi(point.y), -limit, limit)
	if not cake.marks.is_empty():
		var last: Array = cake.marks.back()
		if last[0] == cake.tool and Vector2(last[1] - x, last[2] - y).length_squared() < 16.0:
			return
	# Leave two spots for toppings even after a long piping stroke.
	if cake.marks.size() >= (22 if cake.tool == "Cream" else 24):
		return
	cake.marks.append([cake.tool, x, y])
	if cake.tool != "Cream" and cake.tool not in cake.toppings:
		cake.toppings.append(cake.tool)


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
	buttons.mimi.disabled = cake.stage == 2 or (cake.stage != 1 and existing.is_empty())
	buttons.mimi.text = "Take to Mimi" if existing.is_empty() else ("Find my cake" if existing.carrier >= 0 else "Pick up earlier cake")
	buttons.undo.disabled = not frosted or cake.stage == 2
	for button in buttons.values():
		button.visible = not button.disabled
	var hint: String = ["Tap the cake or choose frosting.", "Who is your cake for?", "The customer has their cake. Make another whenever you like!"][cake.stage]
	if decorating and frosted:
		hint = "Drag on the cake to pipe cream." if cake.tool == "Cream" else "Tap the cake to place " + cake.tool.to_lower() + "."
		if cake.marks.size() >= (22 if cake.tool == "Cream" else 24):
			hint = "Choose a topping or undo." if cake.toppings.is_empty() else "Ready for display! Undo to change it."
	panel.show_message(hint)


static func _draw_bakery(ci: CanvasItem, cake: Dictionary) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#f9e3e7"))
	Art.rr(ci, 22, 132, 376, 32, 9, Color("#d9a77f"))
	if cake.stage == 2:
		Art.rr(ci, 116, 55, 188, 86, 10, Color("#fff4d4"))
		Art.rr(ci, 110, 44, 200, 26, 8, Color("#de658a"))
		Art.rr(ci, 199, 44, 22, 98, 6, Color("#de658a"))
		Art.star(ci, 210, 89, 19, Color("#ffdb60"))
		return
	if cake.stage == 0:
		for slot in [["Cream", 44, 83], ["Berries", 374, 46], ["Stars", 374, 127]]:
			var selected: bool = cake.tool == slot[0]
			Art.rr(ci, slot[1] - 40, slot[2] - 34, 80, 70, 16, Color("#f9cb59") if selected else Color("#fff9ed"))
			Art.txt(ci, slot[0], slot[1], slot[2] + 19, 14, Color("#703c48"))
		# The piping bag and both sample toppings are direct touch targets.
		Art.polyf(ci, [23, 64, 55, 52, 54, 91], Color("#c36683"))
		Art.polyf(ci, [28, 66, 51, 58, 52, 87], Color("#fff7df"))
		Art.polyf(ci, [46, 84, 54, 81, 57, 94], Color("#697d99"))
		PortableProp.draw_toppings(ci, Vector2(374, 39), 2.1, {"marks": [["Berries", 0, 0], ["Stars", 0, 38]]})
	else:
		Art.rr(ci, 82, 12, 256, 139, 22, Color(1, 1, 1, 0.55))
		Art.rr(ci, 72, 139, 276, 14, 7, Color("#a96956"))
	Art.ell(ci, 210, 135, 114, 16, Color("#faf5ff"))
	Art.rr(ci, 115, 80, 190, 55, 15, Color("#ab5e43"))
	Art.rr(ci, 115, 75, 190, 49, 14, Color("#e89d64"))
	Art.rr(ci, 115, 106, 190, 8, 4, Color("#fff6dc"))
	var icing := Color("#eab47e")
	if cake.frosting != "":
		icing = Color("#fff1ca") if cake.frosting == "Vanilla" else Color("#e4779d")
		Art.rr(ci, 113, 66, 194, 31, 12, icing)
		for i in 7:
			Art.ell(ci, 130 + 26 * i, 91, 10, 10 + (i % 3) * 4, icing)
	Art.ell(ci, 210, 68, 97, 32, icing.lightened(0.18))
	PortableProp.draw_toppings(ci, Vector2(210, 68), 2.0, cake)


static func grocery(ui) -> void:
	preload("res://scripts/ui/grocery_floor.gd").new().open(ui)


static func salon(ui) -> void:
	var character := G.me()
	if character.is_empty():
		return
	var state := {"look": character.duplicate(), "step": ""}
	var panel := TownPanel.new(ui, "Salon", "town_salon", func(ci): _draw_salon(ci, state), "Drag shampoo or the dryer to your hair. Tap the mirror to try a new look.")
	panel.interact = func(start: Vector2, finish: Vector2):
		if start.distance_to(finish) > 14 and (finish.x < 116 or finish.x > 300):
			return
		if start.x < 116:
			panel.trigger("Wash")
		elif start.x > 300:
			if state.step == "wet": panel.trigger("Dry")
			else: panel.show_message("Wash your hair with the blue bottle first.")
		else:
			panel.trigger("Next hairstyle" if finish.y < 92 else "Next color")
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
	# A pump bottle and a blow dryer flank the working mirror.
	Art.rr(ci, 34, 61, 52, 72, 15, Color("#56b5ba"))
	Art.rr(ci, 51, 48, 17, 16, 4, Color("#428495"))
	Art.rr(ci, 48, 42, 36, 8, 3, Art.DARK)
	Art.circ(ci, 60, 94, 14, Color("#cefbfc"))
	Art.txt(ci, "Wash", 60, 148, 15, Art.DARK)
	Art.line(ci, 358, 86, 368, 124, Color("#ae527b"), 15)
	Art.rr(ci, 319, 62, 54, 28, 7, Color("#d16592"))
	Art.circ(ci, 365, 76, 25, Color("#f486a3"))
	Art.circ(ci, 365, 76, 16, Color("#a24f74"))
	Art.txt(ci, "Dry", 362, 148, 15, Art.DARK)
	Art.draw_char(ci, state.look, Art.xf(207, 151, 0.67))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if state.step == "wet":
		for p in [Vector2(183, 40), Vector2(212, 34), Vector2(227, 48)]:
			Art.circ(ci, p.x, p.y, 6, Color("#77cdef"))
	elif state.step == "dry":
		Art.star(ci, 243, 44, 10, Color("#f4c85a"))

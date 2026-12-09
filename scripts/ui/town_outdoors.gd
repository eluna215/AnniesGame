extends RefCounted
## Park play and the farm's permanent garden plots.

const TownPanel = preload("res://scripts/ui/town_panel.gd")
const Art = preload("res://scripts/draw/art.gd")
const Buildings = preload("res://scripts/draw/buildings.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const TownPlay = preload("res://scripts/world/town_play.gd")
const CROP_ICONS := ["🌼", "🥕", "🍅"]
const PLOT_STATUS := ["Empty", "Seed planted", "Sprout", "Ready to harvest"]


static func playground(ui) -> void:
	var state := {"activity": "", "motion": 0.0, "holes": 0, "tween": null}
	var panel := TownPanel.new(ui, "Playground", "town_playground", func(ci): _draw_playground(ci, state), "Pick something to play with.")
	panel.action("Swing", func(): _play(panel, state, "swing", "Up you go on the swings!"), ui.BLUE)
	panel.action("Slide", func(): _play(panel, state, "slide", "Whee! Down the slide."), ui.BLUE)
	panel.action("Dig in sand", func():
		state.holes = (state.holes % 4) + 1
		_play(panel, state, "dig", "You dug a little hole in the sand."), ui.YELLOW)
	panel.action("Blow bubbles", func(): _play(panel, state, "bubbles", "Watch the bubbles float!"), ui.GREEN)
	panel.exit("Park games", func(): ui.menus.place_menu(G.place("park")))
	panel.exit()


static func _play(panel, state: Dictionary, action: String, message: String) -> void:
	if state.tween and state.tween.is_valid():
		state.tween.kill()
	state.activity = action
	state.motion = 0.8 if G.reduced_motion() else 0.0
	Snd.sfx("pop")
	panel.show_message(message)
	if not G.reduced_motion():
		state.tween = panel.pic.create_tween()
		state.tween.tween_method(func(progress: float):
			state.motion = progress
			panel.pic.queue_redraw(), 0.0, 1.0, 1.15)


static func _draw_playground(ci: CanvasItem, state: Dictionary) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#d7f2fb"))
	Art.rr(ci, 0, 132, 420, 44, 12, Color("#9acf81"))
	Buildings.tree(ci, 386, 130, 0.67)
	Art.line(ci, 32, 139, 63, 35, Color("#6b9fbc"), 6)
	Art.line(ci, 143, 139, 122, 35, Color("#6b9fbc"), 6)
	Art.line(ci, 62, 35, 123, 35, Color("#6b9fbc"), 6)
	var swing_x := 93.0 + (sin(float(state.motion) * TAU) * 29.0 if state.activity == "swing" else 0.0)
	Art.line(ci, 87, 36, swing_x - 7, 101, Color("#9d805f"), 2.5)
	Art.line(ci, 100, 36, swing_x + 7, 101, Color("#9d805f"), 2.5)
	Art.rr(ci, swing_x - 13, 99, 26, 9, 3, Color("#d9996f"))
	Art.line(ci, 186, 132, 186, 65, Color("#aa8ccc"), 5)
	Art.line(ci, 211, 132, 211, 65, Color("#aa8ccc"), 5)
	for y in range(76, 128, 15):
		Art.line(ci, 186, y, 211, y, Color("#aa8ccc"), 4)
	Art.line(ci, 211, 66, 271, 131, Color("#ea9a9f"), 13)
	Art.rr(ci, 285, 125, 114, 34, 12, Color("#f3d794"))
	for i in state.holes:
		Art.ell(ci, 307 + i * 21, 141, 7, 4, Color("#bc9763"))
	var character := G.me()
	if not character.is_empty():
		var at := Vector2(164, 148)
		match state.activity:
			"swing": at = Vector2(swing_x, 117)
			"slide": at = Vector2(210, 69).lerp(Vector2(272, 134), state.motion)
			"dig": at = Vector2(324, 145)
			"bubbles": at = Vector2(156, 145)
		Characters.draw_char(ci, character, Art.xf(at.x, at.y, 0.43))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if state.activity == "bubbles":
		for i in 6:
			var p := Vector2(174 + i * 21, 105 - i * 10) + Vector2(22, -29) * float(state.motion)
			ci.draw_arc(p, 5 + i, 0, TAU, 16, Color("#75bdd9"), 2.0, true)


static func garden(ui, selected := 0, hint := "Choose a plot and plant a seed.") -> void:
	var garden_state: Dictionary = G.save.town_play
	var plot: Dictionary = garden_state.garden[selected]
	var panel := TownPanel.new(ui, "Farm Garden", "town_garden", func(ci): _draw_garden(ci, garden_state, selected), hint)
	for i in garden_state.garden.size():
		panel.action("Plot %d" % (i + 1), func(): garden(ui, i, PLOT_STATUS[garden_state.garden[i].stage]), ui.BLUE if i == selected else Color.WHITE)
	if plot.stage == 0:
		for i in TownPlay.CROPS.size():
			panel.action("Plant %s" % TownPlay.CROPS[i].to_lower(), func():
				plot.crop = i
				plot.stage = 1
				G.save_game()
				garden(ui, selected, "Seed planted. Water it whenever you like."), ui.GREEN)
	elif plot.stage < 3:
		panel.action("Water plant", func():
			plot.stage += 1
			G.save_game()
			Snd.sfx("pop")
			garden(ui, selected, PLOT_STATUS[plot.stage]), ui.BLUE)
	else:
		panel.action("Harvest %s" % TownPlay.CROPS[plot.crop].to_lower(), func():
			garden_state.harvested[plot.crop] = mini(9999, garden_state.harvested[plot.crop] + 1)
			plot.stage = 0
			G.save_game()
			Snd.sfx("good")
			garden(ui, selected, "Harvested! This plot is ready for another seed."), ui.GREEN)
	panel.exit("Farm games", func(): ui.menus.place_menu(G.place("farm")))
	panel.exit()


static func _draw_garden(ci: CanvasItem, state: Dictionary, selected: int) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#ddf2ce"))
	for i in state.garden.size():
		var x: int = 83 + i * 127
		var plot: Dictionary = state.garden[i]
		Art.rr(ci, x - 51, 50, 102, 83, 13, Color("#f7d67a") if i == selected else Color("#afce90"))
		Art.rr(ci, x - 44, 58, 88, 66, 13, Color("#95704e"))
		if plot.stage == 1:
			Art.circ(ci, x, 92, 6, Color("#f3ca88"))
		elif plot.stage == 2:
			Art.line(ci, x, 104, x, 78, Color("#73bd6a"), 4)
			Art.ell(ci, x + 7, 80, 10, 4, Color("#73bd6a"))
		elif plot.stage == 3:
			Art.txt(ci, CROP_ICONS[plot.crop], x, 89, 33, Art.DARK)
		Art.txt(ci, "Plot %d" % (i + 1), x, 144, 15, Art.DARK)
	for i in CROP_ICONS.size():
		Art.txt(ci, "%s %d" % [CROP_ICONS[i], state.harvested[i]], 82 + i * 127, 27, 18, Art.DARK)

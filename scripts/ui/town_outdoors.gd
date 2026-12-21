extends RefCounted
## Park play and the farm's permanent garden plots.

const TownPanel = preload("res://scripts/ui/town_panel.gd")
const Art = preload("res://scripts/draw/art.gd")
const TownPlay = preload("res://scripts/world/town_play.gd")
const Tools = preload("res://scripts/draw/play_tools.gd")
const PLOT_STATUS := ["Empty", "Seed planted", "Sprout", "Ready to harvest"]


static func playground(ui) -> void:
	preload("res://scripts/ui/playground.gd").new().open(ui)


static func greenhouse(ui) -> void:
	garden(ui, 0, "The Greenhouse has its own plots. Choose one and plant a seed.", true)


static func garden(ui, selected := 0, hint := "Tap a plot. Drag a seed down, then tap to water.", indoors := false) -> void:
	var garden_state := {"garden": G.save.town_play.greenhouse if indoors else G.save.town_play.garden,
		"harvested": G.save.town_play.greenhouse_harvested if indoors else G.save.town_play.harvested}
	var plot: Dictionary = garden_state.garden[selected]
	var title := "Greenhouse" if indoors else "Farm Garden"
	var panel := TownPanel.new(ui, title, "town_greenhouse" if indoors else "town_garden",
		func(ci): _draw_garden(ci, garden_state, selected, indoors), hint)
	var plant := func(index: int, crop: int):
		var target: Dictionary = garden_state.garden[index]
		if target.stage != 0:
			panel.show_message("Find an empty plot for this seed.")
			return
		target.crop = crop
		target.stage = 1
		G.save_game()
		Snd.sfx("pop")
		garden(ui,index,"Seed planted. Water it whenever you like.",indoors)
	panel.drop = func(button: Button, at: Vector2):
		var index := clampi(roundi((at.x-83)/127),0,2)
		if button.text.begins_with("Plant "):
			plant.call(index,TownPlay.CROPS.find(button.text.trim_prefix("Plant ").capitalize()))
		elif index == selected or button.text.begins_with("Plot "):
			button.pressed.emit()
		else:
			panel.trigger("Plot %d" % (index+1))
	panel.interact = func(start: Vector2, at: Vector2):
		var plot_index := clampi(roundi((at.x - 83) / 127), 0, 2)
		if start.y < 47 and at.y >= 47:
			plant.call(plot_index,clampi(roundi((start.x-83)/127),0,2))
		elif plot_index != selected:
			panel.trigger("Plot %d" % (plot_index + 1))
		elif plot.stage == 0:
			plant.call(selected,clampi(roundi((start.x-83)/127),0,2))
		else:
			panel.trigger("Harvest" if plot.stage == 3 else "Water")
	for i in garden_state.garden.size():
		panel.action("Plot %d" % (i + 1), func(): garden(ui, i, PLOT_STATUS[garden_state.garden[i].stage], indoors), ui.BLUE if i == selected else Color.WHITE)
	if plot.stage == 0:
		for i in TownPlay.CROPS.size():
			panel.action("Plant %s" % TownPlay.CROPS[i].to_lower(),plant.bind(selected,i),ui.GREEN)
	elif plot.stage < 3:
		panel.action("Water plant", func():
			plot.stage += 1
			G.save_game()
			Snd.sfx("pour")
			garden(ui, selected, PLOT_STATUS[plot.stage], indoors), ui.BLUE)
	else:
		panel.action("Harvest %s" % TownPlay.CROPS[plot.crop].to_lower(), func():
			garden_state.harvested[plot.crop] = mini(9999, garden_state.harvested[plot.crop] + 1)
			plot.stage = 0
			G.save_game()
			Snd.sfx("good")
			garden(ui, selected, "Harvested! This plot is ready for another seed.", indoors), ui.GREEN)
	if not indoors:
		panel.exit("Farm games", func(): ui.place_menu(G.place("farm")))
	panel.exit()


static func _draw_garden(ci: CanvasItem, state: Dictionary, selected: int, indoors: bool) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#dff4ee") if indoors else Color("#ddf2ce"))
	if indoors:
		Art.polyf(ci, [8, 45, 76, 8, 344, 8, 412, 45], Color("#a9dad1"))
		for x in [20, 100, 210, 320, 400]:
			Art.line(ci, x, 45, x, 151, Color("#aed1c5"), 3)
	for i in state.garden.size():
		var x: int = 83 + i * 127
		var plot: Dictionary = state.garden[i]
		Art.ell(ci,x,132,55,6,Color("#4074533b"))
		Art.rr(ci,x-19,6,38,39,6,Color("#c28c5d"))
		Art.rr(ci,x-19,4,38,38,6,Color("#fffbdb"))
		Tools.draw(ci,"Plant "+TownPlay.CROPS[i].to_lower(),Vector2(x,24),0.86)
		Art.rr(ci, x - 51, 50, 102, 83, 13, Color("#f7d67a") if i == selected else Color("#afce90"))
		Art.rr(ci, x - 44, 58, 88, 66, 13, Color("#95704e"))
		for k in 13:
			Art.ell(ci,x-36+(k*29)%72,65+(k*17)%55,3,1.8,Color("#79523e"))
		if plot.stage == 1:
			Art.circ(ci, x, 92, 6, Color("#f3ca88"))
		elif plot.stage == 2:
			Art.line(ci, x, 104, x, 78, Color("#73bd6a"), 4)
			Art.ell(ci, x + 7, 80, 10, 4, Color("#73bd6a"))
		elif plot.stage == 3:
			Tools.draw(ci,"Plant "+TownPlay.CROPS[plot.crop].to_lower(),Vector2(x,89),1.42)
		Art.txt(ci, "Plot %d" % (i + 1), x, 144, 15, Art.DARK)
		Art.txt(ci,str(state.harvested[i]),x+37,25,16,Art.DARK)


static func kite_meadow(ui) -> void:
	var state := {"height": 0.0, "color": Color("#ee855f"), "tween": null}
	var panel := TownPanel.new(ui, "Kite Meadow", "kite_meadow", func(ci): _draw_kite(ci, state),
		"Drag the kite up to fly or pull it back down.")
	panel.interact = func(start: Vector2, finish: Vector2):
		if start.distance_to(finish) < 10:
			panel.trigger("Fly" if finish.y < 97 else "Reel")
			return
		var height := clampf((108 - finish.y) / 64.0, 0.0, 1.0)
		_move_kite(panel, state, height, "You caught the breeze!" if height > 0 else "Back in your hands.")
	for choice in [["Coral", "#ee855f"], ["Blue", "#67aed9"], ["Plum", "#af8ac9"]]:
		panel.action(choice[0], func():
			state.color = Color(choice[1])
			panel.pic.queue_redraw(), Color(choice[1]).lightened(0.26))
	panel.action("Fly kite", func(): _move_kite(panel, state, 1.0, "Your kite caught the wind!"), ui.GREEN)
	panel.action("Reel in", func(): _move_kite(panel, state, 0.0, "The kite is back in your hands."))
	panel.exit()


static func _move_kite(panel: TownPanel, state: Dictionary, height: float, message: String) -> void:
	if state.tween and state.tween.is_valid():
		state.tween.kill()
	panel.show_message(message)
	Snd.sfx("pop")
	if G.reduced_motion():
		state.height = height
		panel.pic.queue_redraw()
	else:
		state.tween = panel.pic.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		state.tween.tween_method(func(value: float):
			state.height = value
			panel.pic.queue_redraw(), float(state.height), height, 0.84)


static func _draw_kite(ci: CanvasItem, state: Dictionary) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#cbeeff"))
	Art.ell(ci, 89, 128, 154, 24, Color("#b9d9af"))
	Art.ell(ci, 322, 129, 112, 23, Color("#a5cfa2"))
	Art.rr(ci, 0, 136, 420, 40, 16, Color("#8ebd76"))
	Art.ell(ci, 77, 36, 40, 10, Color.WHITE)
	Art.ell(ci, 355, 53, 43, 11, Color.WHITE)
	var grip := Vector2(86, 125)
	var kite := Vector2(132, 108).lerp(Vector2(281, 44), state.height)
	Art.line(ci, grip.x, grip.y, kite.x, kite.y, Color("#536776"), 1.6)
	Art.circ(ci, grip.x, grip.y, 7, Color("#bf7950"))
	var body := [kite.x, kite.y - 23, kite.x + 20, kite.y - 4, kite.x, kite.y + 23, kite.x - 20, kite.y - 4]
	Art.polyf(ci, body, state.color)
	Art.line(ci, kite.x, kite.y - 19, kite.x, kite.y + 19, state.color.darkened(0.24), 2)
	Art.line(ci, kite.x - 15, kite.y - 4, kite.x + 15, kite.y - 4, Color("#fff5de"), 2)
	Art.line(ci, kite.x, kite.y + 21, kite.x + 15, kite.y + 43, Color("#a46a93"), 2.5)
	Art.ell(ci, kite.x + 13, kite.y + 37, 6, 3, Color("#ffd977"))


const LOOKOUT_TARGETS := {
	"Kite": [Vector2(211, 30), Vector2(267, 61), Vector2(204, 101), Vector2(156, 58), Vector2(211, 30)],
	"Cup": [Vector2(124, 45), Vector2(153, 99), Vector2(251, 109), Vector2(275, 50), Vector2(124, 45)],
	"Fox": [Vector2(128, 107), Vector2(141, 27), Vector2(209, 79), Vector2(271, 28), Vector2(285, 106), Vector2(209, 133), Vector2(128, 107)],
}


static func star_lookout(ui) -> void:
	var state := {"target": ""}
	var panel := TownPanel.new(ui, "Star Lookout", "star_lookout", func(ci): _draw_lookout(ci, state.target),
		"Drag the telescope to a constellation, or tap its stars.")
	panel.interact = func(_start: Vector2, finish: Vector2):
		var index := clampi(int(finish.x / 140), 0, 2)
		panel.trigger(LOOKOUT_TARGETS.keys()[index])
	for target in LOOKOUT_TARGETS:
		panel.action(target, func():
			state.target = target
			panel.show_message("You found the %s!" % target.to_lower())
			Snd.sfx("good"), ui.BLUE)
	panel.exit()


static func _draw_lookout(ci: CanvasItem, target: String) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#272e5a"))
	for i in 24:
		Art.circ(ci, 13 + (i * 73) % 392, 12 + (i * 47) % 137, 1.5, Color("#a8aed9"))
	var aim := Vector2(210, 109)
	var n := 0
	for key in LOOKOUT_TARGETS:
		var anchor := Vector2(70 + 140 * n, 57)
		var active: bool = key == target
		if active:
			aim = anchor
		var stars: Array = LOOKOUT_TARGETS[key]
		for i in stars.size() - 1:
			var a: Vector2 = anchor + (stars[i] - Vector2(210, 76)) * 0.66
			var b: Vector2 = anchor + (stars[i + 1] - Vector2(210, 76)) * 0.66
			Art.line(ci, a.x, a.y, b.x, b.y, Color("#abeaff") if active else Color("#515e91"), 1.8)
			if active: Art.circ(ci, a.x, a.y, 9, Color(1, 0.92, 0.5, 0.18))
			Art.star(ci, a.x, a.y, 6 if active else 4, Color("#ffe88f") if active else Color("#dfe1ff"))
		n += 1
	Art.polyf(ci, [0, 159, 91, 127, 160, 151, 272, 131, 420, 157, 420, 176, 0, 176], Color("#535a85"))
	var base := Vector2(210, 141)
	var dir := (aim - base).normalized()
	for side in [-1, 1]:
		Art.line(ci, base.x, base.y, base.x + side*14, 171, Color("#d39877"), 5)
	var end := base + dir * 32
	Art.line(ci, base.x - dir.x * 9, base.y - dir.y * 9, end.x, end.y, Color("#65bcdc"), 12)
	Art.circ(ci, end.x, end.y, 9, Color("#ffbd5e"))
	Art.circ(ci, base.x, base.y, 5, Color("#ffe8a4"))

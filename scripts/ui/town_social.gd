extends RefCounted
## Daycare make-believe and errands for the four neighbors.

const TownPanel = preload("res://scripts/ui/town_panel.gd")
const TownPlay = preload("res://scripts/world/town_play.gd")
const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const STORY_PAGES := [
	"A little bird found a blue ribbon in the park.",
	"The bird brought it home and tied it around a flower pot.",
	"Now all the birds know which garden is theirs. The end.",
]


static func daycare(ui) -> void:
	var state := {"active": G.save.active, "activities": {}}
	var panel := TownPanel.new(ui, "Daycare", "town_daycare", func(ci): _draw_daycare(ci, state), "Choose a character for pretend play.")
	for i in G.save.chars.size():
		panel.action(G.save.chars[i].name, func():
			state.active = i
			panel.show_message(_daycare_hint(state)), ui.BLUE)
	for activity in ["Snack time", "Story time", "Dress up", "Nap time"]:
		panel.action(activity, func():
			var previous: Dictionary = state.activities.get(state.active, {})
			var page: int = (previous.get("page", -1) + 1) % STORY_PAGES.size() if previous.get("type") == activity else 0
			state.activities[state.active] = {"type": activity, "page": page}
			Snd.sfx("pop")
			panel.show_message(_daycare_hint(state)), ui.GREEN)
	panel.exit()


static func _daycare_hint(state: Dictionary) -> String:
	var who: String = G.save.chars[state.active].name
	var action: Dictionary = state.activities.get(state.active, {})
	match action.get("type", ""):
		"Snack time": return "%s has apple slices for snack time." % who
		"Story time": return STORY_PAGES[action.page]
		"Dress up": return "%s found a wizard hat in the dress-up trunk." % who
		"Nap time": return "%s is tucked in for a nap." % who
	return "What would %s like to do?" % who


static func _draw_daycare(ci: CanvasItem, state: Dictionary) -> void:
	Art.rr(ci, 0, 0, 420, 176, 16, Color("#f9edce"))
	Art.rr(ci, 0, 135, 420, 41, 10, Color("#dfb38c"))
	Art.rr(ci, 54, 112, 307, 44, 15, Color("#eab2c4"))
	for i in 5:
		Art.circ(ci, 46 + i * 78, 33, 14, Color(["#ef969e", "#edc660", "#a3cf8c", "#92c7e5", "#bd9ada"][i]))
	for i in G.save.chars.size():
		var x: float = 44.0 + i * 63.0
		var action: Dictionary = state.activities.get(i, {})
		var activity: String = action.get("type", "")
		var character: Dictionary = G.save.chars[i].duplicate()
		if activity == "Dress up":
			character.hat = "wizard"
		if i == state.active:
			Art.ell(ci, x, 155, 26, 8, Color("#fff4c4"))
		var pose := Art.xf(x, 147, 0.42)
		if activity == "Nap time":
			pose = Transform2D(PI * 0.37, Vector2(x - 19, 142)).scaled_local(Vector2(0.38, 0.38))
		Characters.draw_char(ci, character, pose)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		var symbol: String = {"Snack time": "🍎", "Story time": "📖", "Nap time": "Zzz"}.get(activity, "")
		if symbol != "":
			Art.txt(ci, symbol, x + 15, 82, 17, Art.DARK)


static func story(ui, neighbor: String, notice := "") -> void:
	if not TownPlay.STORY.has(neighbor):
		return
	var info: Dictionary = TownPlay.STORY[neighbor]
	var stories: Dictionary = G.save.town_play.stories
	var progress: int = stories.get(neighbor, 0)
	var hint: String = [info.clue, "You found the %s. Take your find back to your neighbor." % info.item, info.thanks][progress]
	var panel := TownPanel.new(ui, info.title, "town_neighbor_story", func(ci): _draw_story(ci, neighbor, info, progress), hint if notice == "" else notice)
	if progress == 0:
		for i in info.spots.size():
			panel.action("Check %s" % str(info.spots[i]).to_lower(), func():
				if i == info.answer:
					stories[neighbor] = 1
					G.save_game()
					Snd.sfx("pop")
					story(ui, neighbor)
				else:
					panel.show_message("Try another spot. %s" % info.clue), ui.BLUE)
	elif progress == 1:
		panel.action("Give %s" % info.item, func():
			stories[neighbor] = 2
			G.save_game()
			Snd.sfx("good")
			story(ui, neighbor), ui.GREEN)
	panel.exit("Back to visit")


static func _draw_story(ci: CanvasItem, neighbor: String, info: Dictionary, progress: int) -> void:
	var host: Dictionary = G.NEIGHBORS[neighbor]
	Art.rr(ci, 0, 0, 420, 176, 16, Color(host.wall))
	Art.rr(ci, 0, 125, 420, 51, 10, Color(host.floor))
	Characters.draw_char(ci, host.char, Art.xf(96, 158, 0.72))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Art.rr(ci, 211, 54, 153, 75, 18, Color("#fff7ee"))
	var symbol: String = {"flowers": "🌼", "hat": "🧢", "bookmark": "📖", "postcard": "✉"}[info.item]
	Art.txt(ci, "?" if progress == 0 else symbol, 287, 92, 42, Art.DARK)

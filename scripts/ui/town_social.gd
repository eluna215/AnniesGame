extends RefCounted
## Errands for the four neighbors.

const TownPanel = preload("res://scripts/ui/town_panel.gd")
const TownPlay = preload("res://scripts/world/town_play.gd")
const Art = preload("res://scripts/draw/art.gd")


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
	Art.draw_char(ci, host.char, Art.xf(96, 158, 0.72))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Art.rr(ci, 211, 54, 153, 75, 18, Color("#fff7ee"))
	var symbol: String = {"flowers": "🌼", "hat": "🧢", "bookmark": "📖", "postcard": "✉"}[info.item]
	Art.txt(ci, "?" if progress == 0 else symbol, 287, 92, 42, Art.DARK)

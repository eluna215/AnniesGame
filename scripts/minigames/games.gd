extends RefCounted
## Creates single-player mini games and defines their shared rules and shuffle bag.

const SCHOOL_NUMBERS := "res://scripts/minigames/games_school_numbers.gd"
const GAME_MODULES := [
	"res://scripts/minigames/games_jobs.gd",
	"res://scripts/minigames/games_jobs_emergency.gd",
	"res://scripts/minigames/games_jobs_puzzles.gd",
	"res://scripts/minigames/games_arcade.gd",
	"res://scripts/minigames/games_arcade_sports.gd",
	"res://scripts/minigames/games_park.gd",
	"res://scripts/minigames/games_clinic.gd",
	"res://scripts/minigames/games_art.gd",
	"res://scripts/minigames/games_architect.gd",
	SCHOOL_NUMBERS,
	"res://scripts/minigames/games_school_letters.gd",
	"res://scripts/minigames/games_school_shapes.gd",
	"res://scripts/minigames/games_school_tracing.gd",
	"res://scripts/minigames/games_school_teacher.gd",
	"res://scripts/minigames/games_library.gd",
	"res://scripts/minigames/games_dance.gd",
	"res://scripts/minigames/games_race_track.gd",
	"res://scripts/minigames/games_town.gd",
]

const ACTIVITY_COLORS := ["#ff6b6b", "#4d96ff", "#6bcb77", "#ffd23f", "#9b5de5", "#ff9f43"]


static func make(id: String):
	# Load the modules at runtime because their game classes extend Games.Game.
	for path in GAME_MODULES:
		var game = load(path).make(id)
		if game != null:
			return game

	return load(SCHOOL_NUMBERS).Count.new()


class Game:
	var fun := 0            # how much fun the player gets from playing
	var title := ""
	var how := ""
	var hat := ""           # uniform hat shown on the player
	var pay := 3.0          # coins per point
	var max_pay := 60
	var time := 40.0
	var job := true
	var pet := false
	var art := false        # art class: ends with a picture that can go into the scrapbook
	var no_timer := false
	var score := 0
	var t := 0.0
	var over := false
	var vw := 960.0
	var fx := []

	func init() -> void:
		pass

	func update(_dt: float) -> void:
		pass

	func draw(_ci: CanvasItem) -> void:
		pass

	func down(_x: float, _y: float) -> void:
		pass

	func move(_x: float, _y: float) -> void:
		pass

	func up() -> void:
		pass

	func cx() -> float:
		return vw * 0.5

	func pop(x: float, y: float, s: String, col := Color.WHITE) -> void:
		fx.append({"x": x, "y": y, "s": s, "c": col, "t": 0.0})

	func good(x: float, y: float) -> void:
		score += 1
		Snd.sfx("good")
		pop(x, y, "+1 ⭐", Color("#ffd93d"))

	func bad(x: float, y: float, msg := "Oops!") -> void:
		Snd.sfx("bad")
		pop(x, y, msg, Color("#ff6b6b"))

	func bg(ci: CanvasItem, col: Color) -> void:
		ci.draw_rect(Rect2(-200, -1500, vw + 400, 3500), col)


## Hands out the numbers 0 .. n-1 in a mixed-up order, and only starts again once every one
## has been used. That way a word, picture or puzzle never comes round twice in a row, and
## nothing repeats until the whole list has been seen. The bags last as long as the game is
## open, so playing the same mini game again carries on with fresh ones.
class Bag:
	static var bags := {}
	static var last := {}

	static func next(key: String, n: int) -> int:
		var b: Array = bags.get(key, []).filter(func(i): return i < n)
		if b.is_empty():
			b = range(n)
			b.shuffle()
			# a new round never opens with the one just shown
			if n > 1 and b[b.size() - 1] == last.get(key, -1):
				b.push_front(b.pop_back())
		var i: int = b.pop_back()
		bags[key] = b
		last[key] = i
		return i

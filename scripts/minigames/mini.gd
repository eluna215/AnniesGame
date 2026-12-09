extends Node2D
## Runs one mini game: timer, score bar, input, and paying out coins at the end.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Games = preload("res://scripts/minigames/games.gd")
const PartyGames = preload("res://scripts/online/party_games.gd")

var main
var game = null
var gid := ""
var done := true
var vw := 960.0
var pressed := false

## How fast the clock of every timed game runs down (1.0 = real seconds). The clock never
## waits: it keeps running from the moment the game starts until it ends.
const CLOCK_SPEED := 2.0

const Preview = preload("res://scripts/draw/preview.gd")
var badge: Control     # the player's face in their job uniform, shown while the game runs


func _ready() -> void:
	badge = Preview.new()
	badge.size = Vector2(72, 72)
	badge.clip_contents = true
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.fn = func(ci: CanvasItem):
		Art.circ(ci, 36, 36, 36, Color("#ffd93d"))
		Art.circ(ci, 36, 36, 32, Color("#e4f0fa"))
		if gid != "":
			Characters.draw_char(ci, G.in_uniform(gid), Art.xf(36, 100, 0.46))
	add_child(badge)


func begin(id: String) -> void:
	gid = id
	badge.visible = G.has_uniform(id)
	badge.queue_redraw()
	game = PartyGames.make(id) if id.begins_with("p_") else Games.make(id)
	vw = get_viewport_rect().size.x
	game.vw = vw
	game.init()
	done = false
	pressed = false
	queue_redraw()


## On tall screens the game area is centred, but the score bar stays at the very top.
func _top() -> float:
	return -position.y


func _quit_btn() -> Dictionary:
	return {"x": vw - 70.0, "y": _top() + 14.0, "w": 48.0, "h": 44.0}


func _process(dt: float) -> void:
	if game == null or done or G.modal:
		return
	var vs = get_viewport_rect().size
	vw = vs.x
	position.y = (vs.y - 540.0) * 0.5
	game.vw = vw
	game.t += dt
	if not game.no_timer:
		game.time -= dt * CLOCK_SPEED
	game.update(dt)
	for f in game.fx:
		f.t += dt
	game.fx = game.fx.filter(func(f): return f.t < 0.9)
	if game.over or game.time <= 0.0:
		finish()
	queue_redraw()


func finish() -> void:
	if done:
		return
	done = true
	if gid.begins_with("p_"):
		Party.leave()   # tells the friends in the game that this player is out
	var coins = int(min(game.max_pay, round(game.score * game.pay)))
	main.game_finished(gid, game, coins)


func _unhandled_input(e: InputEvent) -> void:
	if not visible or game == null or done or G.modal:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var m = make_input_local(e).position
		if e.pressed:
			pressed = true
			if Art.hit(_quit_btn(), m.x, m.y):
				finish()
				return
			game.down(m.x, m.y)
		else:
			pressed = false
			game.up()
	elif e is InputEventMouseMotion and pressed:
		var m = make_input_local(e).position
		game.move(m.x, m.y)


func _draw() -> void:
	if game == null:
		return
	game.draw(self)
	for f in game.fx:
		var a = 1.0 - f.t / 0.9
		var c: Color = f.c
		Art.txt(self, f.s, f.x + 2, f.y - f.t * 60.0 + 2, 30, Color(0, 0, 0, 0.35 * a))
		Art.txt(self, f.s, f.x, f.y - f.t * 60.0, 30, Color(c.r, c.g, c.b, a))
	# top bar
	var ty = _top()
	Art.rr(self, 12, ty + 10, vw - 24, 52, 22, Color(1, 1, 1, 0.94))
	badge.position = Vector2(14, ty + 2)
	Art.txt(self, game.title, 96 if badge.visible else 34, ty + 36, 24, Color("#444455"), -1)
	if not gid.begins_with("p_"):   # play-together games have winners, not a score
		Art.txt(self, "⭐ %d" % game.score, vw - 96, ty + 36, 24, Color("#444455"), 1)
	if not game.no_timer:
		var k = clamp(game.time / 45.0, 0.0, 1.0)
		Art.rr(self, vw * 0.5 - 150, ty + 27, 300, 18, 9, Color("#e3e6ee"))
		Art.rr(self, vw * 0.5 - 150, ty + 27, max(18.0, 300.0 * k), 18, 9, Color("#6bcb77") if game.time > 10.0 else Color("#ff6b6b"))
	var q = _quit_btn()
	Art.rr(self, q.x, q.y, q.w, q.h, 16, Color("#ff6b6b"))
	var qc = Vector2(q.x + q.w * 0.5, q.y + q.h * 0.5)
	draw_line(qc + Vector2(-8, -8), qc + Vector2(8, 8), Color.WHITE, 4.0, true)
	draw_line(qc + Vector2(-8, 8), qc + Vector2(8, -8), Color.WHITE, 4.0, true)

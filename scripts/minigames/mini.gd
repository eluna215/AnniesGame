extends Node2D
## Runs one mini game: timer, score bar, input, and paying out coins at the end.

const Art = preload("res://scripts/draw/art.gd")
const Games = preload("res://scripts/minigames/games.gd")
const PartyGames = preload("res://scripts/online/party_games.gd")
const TaskPlayer = preload("res://scripts/minigames/task_player.gd")
const CounterPlay = preload("res://scripts/minigames/counter_play.gd")
var player: TaskPlayer

const LOW_TIME_FRACTION := 0.22

var main
var game = null
var gid := ""
var done := true
var vw := 960.0
var pressed := false
var start_time := 0.0
var low_time_cued := false


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()


func begin(id: String) -> void:
	gid = id
	player = null
	match id:
		"cashier","stylist","nursery","paint_mix": player = preload("res://scripts/minigames/shift_play.gd").new()
		"mechanic", "carwash": player = preload("res://scripts/minigames/garage_play.gd").new()
		"chef","pastry": player = preload("res://scripts/minigames/chef_play.gd").new()
		"bank", "icecream": player = CounterPlay.new()
		"coinsort": player = preload("res://scripts/minigames/coin_catch.gd").new()
		"mailsort", "healthy":
			player = preload("res://scripts/minigames/delivery_play.gd").new()
		"farm", "fish", "fire", "hunt", "mole", "cop", "hide", "pethide", "balloons":
			player = preload("res://scripts/minigames/field_play.gd").new()
		"math", "shapes", "pattern", "sums", "spell", "words", "teacher", "shelf", "mail", "pairs", "chick", "clue", "cavity", "ladder":
			player = preload("res://scripts/minigames/study_play.gd").new()
		"doctor", "dentist", "architect":
			player = preload("res://scripts/minigames/workshop_play.gd").new()
		"bowl", "hoops", "goal", "pool", "hockey":
			player = preload("res://scripts/minigames/sports_play.gd").new()
	if id.begins_with("p_"):
		player = preload("res://scripts/online/party_play.gd").new()
	game = PartyGames.make(id) if id.begins_with("p_") else Games.make(id)
	_layout()
	game.init()
	if player != null:
		player.setup(game, id)
	start_time = game.time
	low_time_cued = false
	done = false
	pressed = false
	queue_redraw()


## On tall screens the game area is centred, but the score bar stays at the very top.
func _top() -> float:
	return -position.y / scale.y


func _quit_btn() -> Dictionary:
	return {"x": vw - 70.0, "y": _top() + 14.0, "w": 48.0, "h": 44.0}


func _end_art_stroke() -> void:
	if game!=null and game.has_method("release_finger"): game.up()
	if pressed and game != null and game.art:
		pressed = false
		game.up()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_end_art_stroke()
		if player != null:
			player.cancel()


func _layout() -> void:
	# The same finger position maps to a different spot on the paper after rotation.
	# End the old stroke before changing coordinates and wait for a fresh press.
	_end_art_stroke()
	var vs = get_viewport_rect().size
	var portrait_art: bool = game != null and game.art and vs.y > vs.x
	var zoom := minf(vs.x / 525.0, vs.y / 887.0) if portrait_art else 1.0
	scale = Vector2.ONE * zoom
	vw = vs.x / zoom
	position.y = (vs.y - (880.0 if portrait_art else 540.0) * zoom) * 0.5
	if game != null and game.art:
		game.stacked = portrait_art
	if game != null:
		game.vw = vw
		game.motion.active.clear()
	if player != null and player.g == game:
		player.cancel()
		player.reset_position()
	queue_redraw()


func _process(dt: float) -> void:
	if game == null or done or G.modal:
		return
	game.t += dt
	game.motion.tick(dt)
	if not game.no_timer:
		game.time -= dt * Games.CLOCK_SPEED
	game.update(dt)
	if player != null:
		player.tick(dt)
	for i in range(game.fx.size() - 1, -1, -1):
		game.fx[i].t += dt
		if game.fx[i].t >= 0.9:
			game.fx.remove_at(i)
	if game.over or (not game.no_timer and game.time <= 0.0):
		finish()
	elif not game.no_timer and not low_time_cued and game.time <= start_time * LOW_TIME_FRACTION:
		low_time_cued = true
		Snd.sfx("time_low")
	queue_redraw()


func finish() -> void:
	if done:
		return
	done = true
	if player != null:
		player.cancel()
	if gid.begins_with("p_"):
		Party.leave()   # tells the friends in the game that this player is out
	var coins = int(min(game.max_pay, round(game.score * game.pay)))
	main.game_finished(gid, game, coins)


func _exit_round() -> void:
	if gid.begins_with("p_") or game.art or game.score > 0:
		finish()
	else:
		done = true
		main.leave_game()


func _handle_task(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var finger := TaskPlayer.MOUSE
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		finger = e.index
	elif not (e is InputEventMouseMotion or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)):
		return
	var at: Vector2 = make_input_local(e).position
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		player.motion(finger, at)
	elif e.pressed:
		if player.hand != TaskPlayer.NO_HAND:
			return
		if Art.hit(_quit_btn(), at.x, at.y):
			_exit_round()
		elif at.y >= 64 and at.y <= 540 and at.y > _top() + 62:
			player.press(finger, at)
	elif finger == player.hand:
		if e.canceled:
			player.cancel()
		else:
			player.release(finger, at)


func _unhandled_input(e: InputEvent) -> void:
	if not visible or game == null or done or G.modal:
		return
	if game.has_method("release_finger") and not e is InputEventKey:
		if e.device==InputEvent.DEVICE_ID_EMULATION: return
		var finger := -1
		var moving := e is InputEventScreenDrag or e is InputEventMouseMotion
		if e is InputEventScreenTouch or e is InputEventScreenDrag: finger = e.index
		elif not (e is InputEventMouseMotion or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)): return
		var at: Vector2 = make_input_local(e).position
		if moving:
			if game.fingers.has(finger): game.touch(finger,at,false)
		elif not e.pressed: game.release_finger(finger)
		elif Art.hit(_quit_btn(),at.x,at.y): _exit_round()
		else: game.touch(finger,at,true)
	elif player != null and not e is InputEventKey:
		_handle_task(e)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var m = make_input_local(e).position
		if e.pressed:
			if Art.hit(_quit_btn(), m.x, m.y):
				_exit_round()
				return
			pressed = true
			game.down(m.x, m.y)
		elif pressed:
			pressed = false
			game.up()
	elif e is InputEventMouseMotion and pressed:
		var m = make_input_local(e).position
		game.move(m.x, m.y)
	elif e is InputEventKey and e.pressed and not e.echo:
		game.key_down(e.keycode)


func _draw() -> void:
	if game == null:
		return
	if player != null:
		player.draw(self)
	else:
		game.draw(self)
	game.motion.draw(self)
	var rise := 0.0 if G.reduced_motion() else 60.0
	for f in game.fx:
		var a = 1.0 - f.t / 0.9
		var c: Color = f.c
		var size := 24 if f.s in ["+1 ⭐", "+3 ⭐"] else 28
		var width := Art.txt_w(f.s, size)
		var x := clampf(f.x, width*0.5+5, vw-width*0.5-5)
		var y := maxf(_top()+85, f.y - f.t * rise)
		var baseline := Vector2(x-width*0.5, y+size*0.36)
		draw_string_outline(Art.font(), baseline, f.s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0.15,0.14,0.25,0.85*a))
		Art.txt(self, f.s, x, y, size, Color(c.r, c.g, c.b, a))
	# top bar
	var ty = _top()
	Art.rr(self, 12, ty + 10, vw - 24, 52, 22, Color(1, 1, 1, 0.94))
	if player != null and player.tip != "" and ty <= -45:
		var tip_width := Art.txt_w(player.tip, 19) + 42
		Art.rr(self, vw*0.5-tip_width*0.5, ty+72, tip_width, 38, 19, Color("#fffaf0"))
		Art.txt(self, player.tip, vw*0.5, ty+91, 19, Color("#30344f"))
	var title_x = 34.0
	Art.txt(self, game.title, title_x, ty + 36, 24, Color("#444455"), -1)
	if not gid.begins_with("p_") and not (gid == "pool" and game.duo):
		Art.txt(self, "⭐ %d" % game.score, vw - 96, ty + 36, 24, Color("#444455"), 1)
	if not game.no_timer:
		var k = clampf(game.time / start_time, 0.0, 1.0)
		var width = 260.0
		var x = maxf((vw - width) * 0.5, title_x + Art.txt_w(game.title, 24) + 24.0)
		Art.rr(self, x, ty + 27, width, 18, 9, Color("#e3e6ee"))
		if k > 0.0:
			Art.meter_fill(self, x, ty + 27, width * k, 18, Color("#6bcb77") if k > LOW_TIME_FRACTION else Color("#ff6b6b"))
	var q = _quit_btn()
	Art.rr(self, q.x, q.y, q.w, q.h, 16, Color("#ff6b6b"))
	var qc = Vector2(q.x + q.w * 0.5, q.y + q.h * 0.5)
	draw_line(qc + Vector2(-8, -8), qc + Vector2(8, 8), Color.WHITE, 4.0, true)
	draw_line(qc + Vector2(-8, 8), qc + Vector2(8, -8), Color.WHITE, 4.0, true)

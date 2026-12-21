extends "res://scripts/tests/test_base.gd"
## --motiontest runs the real game screens with a temporary save and a local
## second player. In a rendered build, compare the playfield without the HUD.
const Task = preload("res://scripts/minigames/task_player.gd")
var board
var g
var actor


func run(_arg: String) -> void:
	_demo_save()
	main.start_city()
	board = main.mini
	_check_effects()
	var games := G._scored_games.keys()
	for song in G.PIANO:
		games.append(song + G.PIANO_EASY_SUFFIX)
	games.append_array(Party.GAMES.keys())
	for id in games:
		if Party.GAMES.has(id):
			Net.mode = "lan"
			Net.hosting = true
			Net.friends[7] = {"char": G.save.chars[1], "name": "Max", "x": 860.0, "face": -1.0,
				"walking": false, "scene": "city", "emote": "", "emote_t": 0.0}
			Party.sess = {"g": id, "n": 1, "host": Net.my_id(), "players": [Net.my_id(), 7]}
			Party.phase = "playing"
		main.start_game(id)
		board.set_process(false)
		g = board.game
		actor = board.player
		_play(id)
		_step(2)
		# A floating score alone must never pass the animation check.
		g.fx.clear()
		var first := await _frame()
		_step(8)
		g.fx.clear()
		var second := await _frame()
		if DisplayServer.get_name() == "headless":
			_check("started " + id, not board.done and g.t > 0.0)
		else:
			_check("motion in " + id, not first.is_empty() and first != second and not second.is_empty())
		if actor != null: actor.cancel()
		board.done = true
		if Party.GAMES.has(id): Party.leave()
		await get_tree().process_frame
	print("MOTION DONE ", games.size(), " games and variations, ", failures, " failed")
	print("FLOW DONE")
	main.quit_game(1 if failures else 0)


func _check_effects() -> void:
	main.start_game("balloons")
	board.set_process(false)
	var effects = board.game.motion
	var previous: bool = G.device_settings.reduced_motion
	G.device_settings.reduced_motion = true
	effects.play(&"pop", Vector2.ZERO)
	_check("reduced motion skips bursts", effects.active.is_empty())
	G.device_settings.reduced_motion = previous
	if G.reduced_motion(): return
	for i in 24: effects.play(&"pop", Vector2(i, 200))
	_check("rapid swipes keep a bounded number of effects", effects.active.size() == effects.LIMIT)
	_step(30)
	_check("effects expire after their animation", effects.active.is_empty())
	effects.play(&"splash", Vector2.ZERO)
	board._layout()
	_check("rotating clears effects at old coordinates", effects.active.is_empty())


func _frame() -> PackedByteArray:
	if DisplayServer.get_name() == "headless": return PackedByteArray()
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var w := frame.get_width()
	var h := frame.get_height()
	var top := int(h*0.16)
	return frame.get_region(Rect2i(0,top,w,h-top)).get_data()


func _step(frames: int) -> void:
	for i in frames:
		board._process(1.0/60.0)


func _tap(at: Vector2) -> void:
	if actor == null:
		g.down(at.x, at.y)
		g.up()
	else:
		actor.press(0, at)
		actor.release(0, at)


func _play(id: String) -> void:
	var x: float = g.cx()
	if G.is_piano_game(id):
		g.t = g.note_times[0]
		g.song_time = g.t
		var key: Rect2 = g._key_rect(g.melody[0][0])
		_tap(key.end-Vector2(key.size.x/2, 12))
		_check(id + " matches the first note", g.score == 1)
		return
	match id:
		"drums","keys","guitar": _tap(g.key_pos(0))
		"paint_mix": _tap(g.pot(0))
		"cashier": _tap(g.item_pos(0))
		"stylist": _tap(g.section(0))
		"nursery": _tap(g.danger(g.kids[0].route))
		"mechanic":
			actor.press(0,g.tray(0))
			actor.release(0,g.hub()+g.Car.PARTS[0])
		"carwash":
			actor.press(0,g.hub()+g.MUD[0])
			actor.motion(0,g.hub()+g.MUD[1])
		"balloons", "fish":
			g.items = [{"x":x, "y":255.0, "v":20.0, "vy":150.0, "kind":"norm", "col":"#ff6688", "ph":0.0, "gone":false}]
			_tap(Vector2(x,255))
		"mole":
			g.pop_up(4, "mole")
			_step(12)
			_tap(g.hole(4))
		"cop":
			g.ups = [{"i":2, "thief":true, "e":"🦝", "t":0.4, "life":1.3}]
			_tap(g.spot(2))
			_tap(g.spot(2))
			_check("cannot catch a retreating raccoon twice", g.score == 1)
		"fire":
			g.cells[5].lvl = 1
			_tap(Task.center(g.rect(5)))
		"farm":
			g.plots[1] = {"s":2, "v":"🥕", "t":0.0}
			_tap(g.pos(1))
		"hunt": _tap(Vector2(x+g.items[0].x, g.items[0].y))
		"hide": _tap(g.spot_pos(g.who[0].spot)-Vector2(0,50))
		"treats":
			g.items = [{"x":x,"y":400.0,"vy":150.0,"bad":false,"gone":false}]
		"pethide":
			g.phase = "guess"
			_tap(g.bush_pos(g.pet_bush))
		"redlight":
			g.set_light("green")
			g.down(x,300)
		"race":
			g.count = 0
			_tap(Vector2(x,230))
		"dance":
			g.phase = "input"
			_tap(Task.center(g.pad(g.seq[0])))
		"rhythm":
			g._spawn(0)
			g.notes[0].y = g.HIT_Y
			_tap(Vector2(g.lane_x(0), g.HIT_Y))
		"chef","pastry":
			_step(36) # Let the customer reach the counter.
			_tap(Task.center(g.buttons()[g.tray.find(g.want[0])]))
			_check("chef takes the order", actor.stage == "walk")
		"bank":
			_step(48)
			_tap(Task.center(g.buttons()[0]))
		"icecream": _tap(Task.center(g.buttons()[g.order[0]]))
		"coinsort":
			g.drops = [{"x":0, "value":g.target, "gone":false}]
			g.height = actor.RIM
			_step(1)
			_check("the jar retains the caught coin", actor.accepted and actor.caught != g.target)
		"mailsort", "healthy": _tap(Task.center(g.bin_rect(g.item.bin)))
		"mail":
			_step(200)
			_tap(Task.center(g.rect((g.target+1)%8)))
		"pairs":
			_step(130)
			_tap(Task.center(g.rect(0)))
			_step(1)
			_check("book flips through an intermediate frame", G.reduced_motion() or (g.cards[0].flip > 0 and g.cards[0].flip < 1))
		"ladder":
			for q in g.nums:
				if q.n == 1: _tap(Task.center(g.spot(q.slot)))
		"math", "pattern", "shapes": _tap(Task.center(g.cards()[g.answer]))
		"spell", "sums": _tap(Task.center(g.layout()[g.q.answer]))
		"teacher": _tap(Task.center(g.btn(0 if g.right else 1)))
		"words":
			for i in g.tiles.size():
				if g.tiles[i].ch == g.word[0]:
					_tap(Task.center(g.rect(i)))
					break
		"chick", "clue", "cavity": _tap(Task.center(g.cell(g.odd)))
		"shelf": _tap(Task.center(g.choice_rect(g.choices.find(g.want[0]))))
		"doctor":
			_step(69)
			_tap(Task.center(g.tool_rect(g.ail().tool)))
		"dentist": actor.press(0, Vector2(x-120,258))
		"architect": _tap(Task.center(g.span_rect(0)))
		"trace_num", "trace_abc", "trace_shape":
			for p in g.strokes[0]: _tap(g.sp(p))
		"art_trace", "art_paint": _tap(g.o()+Vector2(175,150))
		"art_dots": _tap(g.o()+g.dots[0])
		"hoops":
			g.m = g.g
			_tap(g.start())
			_step(50)
		"bowl":
			actor.press(0, actor.launch)
			actor.release(0, actor.launch+Vector2(300,0))
		"pool", "p_pool": _tap(Vector2(x+148,310))
		"goal": _tap(Vector2(x-140,230))
		"hockey", "p_hockey":
			g.pause = 0.0
			g.rink.puck = Vector2(g.rink.W+10, g.rink.H*0.5)
			g.rink.pv = Vector2(650,0)
			_step(2)
			if id == "p_hockey":
				_check("confirmed hockey goal triggers one celebration", g.s.sc == [1,0] and g.goal_t > 0 and (G.reduced_motion() or g.motion.active.size() == 1))
			else:
				_check("solo hockey goal triggers one celebration", g.score == 1 and (G.reduced_motion() or g.motion.active.size() == 1))
			_tap(Vector2(x-102,211))
		"kart", "p_kart":
			_step(185 if id == "p_kart" else 90) # Wait for the starting lights.
			if actor != null: actor.press(0, Vector2(x-236,430))
			else: g.down(x-236,430)
		"p_ttt", "p_c4": _tap(Vector2(x,268))
		"p_chef":
			# The tray is shuffled. Check a rejected choice, then actually
			# walk to an ingredient belonging to this particular order.
			var needs: Array = g.Diner.DISHES[g.s.ticket].needs
			var right := -1
			var wrong := -1
			for j in g.slots:
				if g.s.tray[j] in needs: right = j
				else: wrong = j
			var offset := Vector2(x-480,0)
			_tap(g.source(wrong)+offset)
			_check("chef points out the order without taking a wrong item",g.retry_time>0 and g.s.job[0]==-1)
			_tap(g.source(right)+offset)
			_check("chef heads to the requested ingredient",g.retry_time==0 and g.s.job[0]==right)
		"p_rps":
			_tap(Task.center(g._btn(0)))
			g.on_input(7, {"p":2})
		"p_bowl":
			_tap(Vector2(x,320))
			_tap(Vector2(x,320))
		"p_goal":
			_tap(Vector2(x-110,232))
			g.on_input(7, {"z":1})
		"p_hide":
			g.s.seeker = 7
			g.s.slots[0].k = ""
			_tap(g.pos(0) - Vector2(0,40))
			_check("a front-row hiding place does not block the one behind it", g.my_slot() == 0)
		_:
			if Party.GAMES.get(id,{}).get("shared",false):
				_tap(Vector2(x+183,400))
			else:
				_check("action defined for " + id, false)

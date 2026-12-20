extends "res://scripts/tests/test_base.gd"
## Tests that need more than one copy of the game: playing together, play-together games
## and profiles. Each note below says which copies to start, and with which switch.

func run(a: String) -> void:
	if a.begins_with("--save-transfer="):
		_save_transfer(a.trim_prefix("--save-transfer="))
	elif a == "--proftest":
		_prof_test()
	elif a == "--saveconflicts":
		_save_conflicts()
	elif a.begins_with("--partyhost="):
		_party_test(true, a.substr(12))
	elif a.begins_with("--partyjoin"):
		_party_test(false, a.substr(12))
	elif a.begins_with("--mphost"):
		_mp_host(a.ends_with("=net"))
	elif a.begins_with("--mpjoin"):
		_mp_join(a.ends_with("bad"), a.contains("=net"))

# Play-together test: run one copy with --mphost and, while it waits, another with --mpjoin.
# Online version: start a server with --relay=24899 first, then --mphost=net and --mpjoin=net.

## The test server, or another one given with --server=address ("page" = where the web page came from).
func _test_server() -> String:
	for a in main._args():
		if a.begins_with("--server="):
			return "" if a == "--server=page" else Net._clean_server(a.substr(9))
	return "127.0.0.1:24899"

# Play-together games test. Host: --partyhost=ttt (or c4, rps, hide; add ",net" to go through
# a test server). Friends: --partyjoin (or --partyjoin=net). Hide and seek waits for two friends.
# Each copy plays by itself: it makes the first move it is allowed to make.

var _party_idle := false   # test: the seeker never taps, so the hiders win when time runs out


func _party_gesture(start: Vector2, end: Vector2) -> void:
	var stage: Transform2D = main.mini.get_global_transform_with_canvas()
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.position = stage * start
	touch.pressed = true
	get_viewport().push_input(touch,true)
	if end != start:
		var drag := InputEventScreenDrag.new()
		drag.index = touch.index
		drag.position = stage * end
		get_viewport().push_input(drag,true)
	touch.position = stage * end
	touch.pressed = false
	get_viewport().push_input(touch,true)


var party_moved := false
var party_handoff := false
var party_sent := false


func _play_together(g, i: int) -> void:
	var off := Vector2(g.cx()-480,0)
	var goal: Vector2 = g.station()+off
	if g.feet[0] != g.START[0] and g.feet[1] != g.START[1]: party_moved = true
	if g.s.job[1] == 2 and g.s.carry[1]: party_handoff = true
	if i == 0:
		if g.s.placed[0] == 0 and g.s.job[0] < 0:
			_party_gesture(g.source(0)+off,goal)
		elif g.s.placed[2] and g.s.emotes[1] >= 0:
			var finish := Vector2(g.cx()+340,498)
			_party_gesture(finish,finish)
		elif g.s.placed[1] and not 2 in g.s.job:
			var p: Vector2 = g.source(2)+off
			_party_gesture(p,p)
		elif g.s.job[0] == 2 and g.s.carry[0]:
			var peer: Vector2 = g.feet[1]+off-Vector2(0,68)
			_party_gesture(peer,peer)
			party_handoff = g.s.job[1] == 2 and g.s.carry[1] == 1
	elif i == 1:
		if g.s.emotes[i] < 0:
			var wave := Vector2(g.cx()-414,495)
			_party_gesture(wave,wave)
		elif not g.s.placed[1] and not party_sent:
			party_sent = true
			var p: Vector2 = g.source(1)+off
			_party_gesture(p,p)
		elif g.s.carry[i] and not g.s.deliver[i]:
			_party_gesture(goal,goal)
	elif g.s.emotes[i] < 0:
		g.act({"emote":i})


var tried_conflict := false


func _work_bot(g, i: int) -> void:
	var off := Vector2(g.cx()-480,0)
	if g.complete():
		if g.host:
			var finish := Vector2(g.cx()+337,496)
			_party_gesture(finish,finish)
		return
	if g.id=="p_fish":
		for j in range(i,6,2):
			if g.s.clock>=g.s.cool[j] and g.fish(j).distance_to(g.fish(6))>82:
				var p: Vector2 = g.fish(j)+off
				_party_gesture(p-Vector2(28,0),p+Vector2(28,0))
				return
		return
	if g.id=="p_grocery":
		if g.s.cart==456 and i==0:
			_party_gesture(g.station()+off,Vector2(343,392)+off)
			return
		if not 0 in g.s.placed:
			if g.s.checkout%2==i:
				var spot: Vector2 = g.CHECKOUT[g.s.checkout]+off
				_party_gesture(spot,spot)
			return
		if g.host and not tried_conflict:
			tried_conflict = true
			_party_gesture(g.source(0)+off,g.station()+off)
			# Two players ask for the same food before the first can arrive.
			g.on_input(g.players[1],{"slot":0,"place":true,"round":g.s.round})
			_check("one apple has just one carrier",g.s.job[0]==0 and g.s.job.count(0)==1)
			return
	if g.s.job[i]>=0: return
	if g.id=="p_farm" and g.s.tend[i]>=0: return
	var available := range(6)
	if g.id=="p_chef":
		available = []
		for food in g.Diner.DISHES[g.s.ticket].needs:
			available.append(g.s.tray.find(food))
	for k in available.size():
		var j: int = available[k]
		if k%g.players.size()!=i or g.s.placed[j] or j in g.s.job: continue
		var start: Vector2 = g.source(j)+off
		if g.id=="p_farm" and not g.ripe(j):
			if g.s.water[j]<0:
				_party_gesture(start,start)
				return
			continue
		_party_gesture(start,g.station()+off)
		return


func _party_bot(g) -> void:
	if g.s.is_empty() or g.end_t >= 0.0:
		return
	var i = g.idx(g.me)
	match main.mini.gid:
		"p_grocery","p_chef","p_farm","p_fish":
			_work_bot(g,i)
		"p_ttt":
			if g.my_turn():
				_party_gesture(Vector2(g.cx()+(2*i-1)*265,320),g.cell_at(g.s.b.find(0)))
		"p_c4":
			if g.my_turn():
				for c in 7:
					if g.s.b[c] == 0:
						_party_gesture(Vector2(g.cx()+(2*i-1)*265,320),g.cell_at(c))
						break
		"p_rps":
			if g.s.ph == "pick" and g.s.picked[i] == 0:
				var b: Dictionary = g._btn((g.s.round+i)%3)
				_party_gesture(Vector2(b.x+50,b.y+40),Vector2(g.cx(),225))
		"p_pool":
			if g.my_turn() and not g.s.busy:
				var origin: Vector2 = g.table.org()
				_party_gesture(origin+Vector2(520,210), origin+Vector2(600,290))
		"p_goal":
			if g.s.ph == "pick" and g.s.picked[i] == 0:
				var z: int = (g.s.round/2+i*g.s.round)%3
				_party_gesture(Vector2(g.cx(),420 if i == g.kicker() else 245),Vector2(g.zone_x(z),180))
		"p_bowl":
			if g.my_go() and g.phase != "sent" and absf(g.by) < 46:
				_party_gesture(Vector2(g.cx()-280,320+g.by),Vector2(g.cx()+260,320))
		"p_hide":
			if g.s.ph == "hide" and not g.seeking():
				var at = g.my_slot()
				if at < 0:
					for k in g.SLOTS:
						if g.s.slots[k].k == "":
							g.act({"slot": k})
							break
				elif g.s.t < 8.0 and g.s.t > 7.5:
					g.act({"slot": at})   # change what I am
			elif g.s.ph == "seek" and g.seeking() and g.s.t < g.SEEK_T - 13.0 and not _party_idle:
				for k in g.SLOTS:
					var sl = g.s.slots[k]
					if sl.k != "" and not sl.f and not sl.c:
						g.act({"tap": k})
						break
		"p_cake", "p_fort", "p_hunt", "p_visit", "p_birthday":
			_play_together(g,i)
		_:
			g.bot()   # the sports games play themselves (party_sports.gd)


func _party_test(is_host: bool, arg: String) -> void:
	_demo_save()
	var net = arg.contains("net")
	var quit = arg.contains("quit")   # the friend closes the game early; the host must cope
	var g = "p_" + arg.split(",")[0]
	var who = "host" if is_host else "friend"
	if not is_host:
		G.save.active = 1
		Party.auto_yes = true
	main.start_city()
	if net:
		Net.server = _test_server()
	if is_host:
		if net:
			Net.host_online()
		else:
			Net.host()
		var w = 0.0
		while (not Net.online or Net.code == "") and w < 10.0:
			await _wait(0.25)
			w += 0.25
		var f = FileAccess.open("user://mp_code.txt", FileAccess.WRITE)
		f.store_string(Net.code)
		f.close()
		var need = 2 if g == "p_hide" else 1
		if arg.contains("four"):
			need = 3    # wait for three friends, for the games that take four players
		elif arg.contains("three"):
			need = 2
		w = 0.0
		while Net.friends.size() < need and w < 40.0:
			await _wait(0.25)
			w += 0.25
		_check("%s: %d friend(s) are in the game" % [who, need], Net.friends.size() == need)
		await _wait(1.0)
		Party.invite(g)
		_check("%s: asked the friends to play" % who, Party.phase == "inviting" and main.ui._screen == "party")
	else:
		var code = ""
		for a in main._args():
			if a.begins_with("--code="):
				code = a.substr(7)
		for attempt in 40:
			if code != "":
				break
			if FileAccess.file_exists("user://mp_code.txt"):
				code = FileAccess.get_file_as_string("user://mp_code.txt").strip_edges()
			await _wait(0.2)
		if code == "":
			_check("friend: waited for the host's room code", false)
			main.quit_game(1)
			return
		Net.join(code)
	var waited = 0.0
	while Party.phase != "playing" and waited < 60.0:
		await _wait(0.2)
		waited += 0.2
	if not is_host:
		g = main.mini.gid
	_check("%s: the game started for everyone who said yes (%d players)" % [who, Party.sess.get("players", []).size()], Party.phase == "playing" and main.scene == "mini" and main.mini.gid == g)
	var game = main.mini.game
	if game == null:
		main.quit_game(1)
		return
	var coins = G.save.coins
	var home_before: Dictionary = G.save.home.duplicate(true)
	waited = 0.0
	_party_idle = arg.contains("idle")
	if is_host and g == "p_pool":
		# A one-shot finish. Only the eight and the cue are left.
		for ball in game.table.balls:
			ball.inp = ball.c not in [-1,7]
			if ball.c == 7: ball.p = Vector2(600,290)
		game.table.cue().p = Vector2(520,210)
		game.table.turn = 1
		game._snapshot()
		game.push()
	if is_host and g == "p_hockey":
		game.s.t = 40.0   # a short match is enough for the test
	if is_host and arg.contains("swap") and g == "p_hide":
		# make a friend the seeker, so the host is one of the hiders
		game.s.seeker = game.players[1]
		for sl in game.s.slots:
			if sl.p == game.s.seeker:
				sl.p = 0
				sl.k = ""
		game.push()
	if quit:
		if not is_host:
			await _wait(1.5)
			main.mini.finish()
		while not main.mini.done and waited < 20.0:
			await _wait(0.3)
			waited += 0.3
		_check("%s: the game closed cleanly when the friend left (\"%s\")" % [who, game.end_text], main.mini.done and Party.phase == "" and G.modal and (not is_host or game.end_text.contains("left")))
		print("FLOW DONE")
		await _wait(1.0)
		main.quit_game(1 if failures > 0 else 0)
		return
	while not main.mini.done and waited < 110.0:
		_party_bot(game)
		await _wait(0.3)
		waited += 0.3
	_check("%s: the game finished: \"%s\"" % [who, game.end_text], main.mini.done and game.end_text != "" and not game.end_text.contains("left"))
	if Party.GAMES.get(g,{}).get("work",false):
		_check("%s: everyone finished the shared shift" % who, game.complete() and game.s.done==1 and game.s.credit[0]>0 and game.s.credit[1]>0)
		_check("%s: all friends contributed" % who,not 0 in game.s.credit.slice(0,game.players.size()))
		_check("%s: full shift state is valid at completion" % who, game.valid(game.s))
		_check("%s: shift stayed within the relay limit" % who, var_to_bytes({"n":1,"t":"st","s":game.s}).size()<=Net.GAME_MSG_MAX)
		_check("%s: co-op leaves coins and the home alone" % who, G.save.coins==coins and G.save.home==home_before)
	elif Party.GAMES.get(g, {}).get("shared", false):
		_check("%s: the shared scene fits a game message and rejects invalid positions" % who,
			var_to_bytes({"n":1,"t":"st","s":game.s}).size() <= Net.GAME_MSG_MAX and not game._on_floor(Vector2(INF,300)) and not game._on_floor(Vector2(-120,333)))
		_check("%s: both players finished the same project and shared an emote" % who, game.s.placed == [1, 1, 1]
			and game.s.emotes[1] == 0 and game.s.done == 1)
		_check("%s: both friends walked and shared the final item (%s)" % [who,str(game.s.by)], party_moved and (party_handoff or game.idx(game.me) > 1) and game.s.by == [0,1,1])
		_check("%s: co-op kept the local home and coins intact" % who, G.save.coins == coins and G.save.home == home_before)
	else:
		_check("%s: playing paid some coins (+%d)" % [who, G.save.coins - coins], G.save.coins > coins)
	_check("%s: the result screen is showing and the game is closed" % who, G.modal and Party.phase == "")
	match g:
		"p_ttt", "p_c4":
			_check("%s: the first player made a line and won" % who, game.s.win == 0 and game.s.line.size() >= 3 and (game.end_text.begins_with("You win") == is_host))
		"p_rps":
			_check("%s: someone reached 2 round wins (%s)" % [who, str(game.s.score)], game.s.win in [0, 1] and max(game.s.score[0], game.s.score[1]) == 2)
		"p_hide":
			if game.s.win == "hiders":
				_check("%s: time ran out and the hiders won" % who, game.hiders_left() == 2 and game.s.t <= 0.0 and (game.seeking() or game.end_text.begins_with("You stayed hidden")))
			else:
				_check("%s: the seeker found both hiders" % who, game.s.win == "seeker" and game.hiders_left() == 0)
			_check("%s: hiding furniture gave itself away by shaking (%d shakes)" % [who, game.shakes_seen], game.shakes_seen >= 1)
		"p_bowl":
			_check("%s: everyone bowled 3 turns and pins fell (scores %s)" % [who, str(game.s.sc)], game.s.win != -1 and game.s.frame == 4 and game.s.sc.max() > 0)
		"p_pool":
			_check("%s: the guest pocketed the eight to win" % who, game.s.win == 1 and game.s.shots == 1)
		"p_hockey":
			_check("%s: goals were scored (%s), and both copies agree where the pads are" % [who, str(game.s.sc)], game.s.win != -1 and game.s.sc[0] + game.s.sc[1] >= 1
				and game.rink.pads[0].distance_to(Vector2(game.s.pads[0][0], game.s.pads[0][1])) < 60.0 and game.rink.pads[1].distance_to(Vector2(game.s.pads[1][0], game.s.pads[1][1])) < 60.0)
		"p_goal":
			_check("%s: six kicks were taken (goals %s)" % [who, str(game.s.goals)], game.s.win != -1 and game.s.round == 6)
		"p_kart":
			_check("%s: a car finished 3 laps and won (finish order %s)" % [who, str(game.s.fin)], game.s.win in [0, 1] and game.s.fin.size() >= 1 and game.s.cars[game.s.win][3] >= 3.0 * TAU)
	print("FLOW DONE")
	await _wait(1.0)
	main.quit_game(1 if failures > 0 else 0)


func _prof_wait() -> void:
	var w = 0.0
	await _wait(0.1)
	while Prof.busy and w < 20.0:
		await _wait(0.1)
		w += 0.1


## Upload a browser fixture, then open it from a separate native process.
func _save_transfer(arg: String) -> void:
	G.no_save = true
	Net.server = _test_server()
	var args = arg.split(",", false)
	if args.size() != 2 or args[0] not in ["upload", "load"] or not Net.server_url().begins_with("ws://127.0.0.1:"):
		_check("save transfer uses an isolated local relay", false)
		main.quit_game(1)
		return
	var name = args[1]
	for letter in name:
		if letter < "A" or letter > "Z":
			_check("save transfer test name contains only uppercase letters", false)
			main.quit_game(1)
			return
	if args[0] == "upload":
		_demo_save()
		G.save.coins = 1037
		G.save.cityLevel = 2
		G.save.owned["hat:bow"] = true
		G.scrap_add({"k": "paint", "n": "Transfer test", "f": "#ffd93d", "s": PackedByteArray()})
		main.ui.prof_new = true
	else:
		G.use_save(G.new_save())
		main.ui.prof_new = false
	main.ui.profile_screen()
	for key in name + "5702":
		main.ui._prof_key(key)
	main.ui._prof_go()
	await _prof_wait()
	_check("save transfer profile opened", Prof.who == name)
	if args[0] == "load":
		_check("coins, character, pet, furniture, clothing, district and scrapbook transferred", _transfer_fixture_restored())
		G.save_path = "user://%s-transfer-test.dat" % name
		G.no_save = false
		var written = G.save_game(false)
		G.no_save = true
		G.use_save(G.new_save())
		G.load_game()
		_check("transferred progress reopens from a native local save", written and _transfer_fixture_restored())
	print("FLOW DONE")
	main.quit_game(1 if failures > 0 else 0)


func _transfer_fixture_restored() -> bool:
	return (G.save.coins == 1037 and G.me().get("name") == "Annie" and G.my_pet().get("name") == "Biscuit"
		and G.save.cityLevel == 2 and G.save.owned.has("hat:bow")
		and G.save.home.items.any(func(it): return it.id == "sofa" and it.x == 560.0)
		and G.scrap().size() == 1 and G.scrap()[0].n == "Transfer test")


# Profile test: start a test server with --relay=24899 first, then run with --proftest.
func _prof_test() -> void:
	_demo_save()
	Net.server = _test_server()
	# a name nobody has used before, so the test can be run again and again
	var nm = "T"
	var seed_n = int(Time.get_unix_time_from_system() * 1000.0)
	for i in 9:
		nm += "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[seed_n % 26]
		seed_n /= 26
	_check("profile: the title screen offers profiles", Prof.available())
	G.save.coins = 777
	main.ui.prof_new = true
	main.ui.profile_screen()
	main.ui._prof_key("A")
	main.ui._prof_go()
	_check("profile: a name that is too short is not sent", not Prof.busy and Prof.msg != "")
	main.ui._prof_key("<name")
	for ch in nm + "12345":
		main.ui._prof_key(ch)
	_check("profile: the keypad types the name and 4 numbers", main.ui.prof_name.text == nm and main.ui.prof_pin.text == "1234")
	main.ui._prof_go()
	main.ui.refresh()
	_check("profile: refreshing the HUD during signup leaves the uploaded progress intact",
		G.save.has("goals") and Prof._try.get("save", "") == Prof._pack())
	await _prof_wait()
	_check("profile: made a new profile (%s)" % nm, Prof.who == nm and main.ui._screen == "title")
	_check("profile: a new profile shows its confirmed sync time", Prof.sync_status().begins_with("Synced · "))
	var status := []
	var record_status := func(): status.append(Prof.sync_status())
	Prof.changed.connect(record_status)
	G.save.coins = 888
	Prof.mark()
	Prof.changed.disconnect(record_status)
	_check("profile: Save tools is notified immediately of pending changes", status == ["Sync pending"])
	Prof.push()
	await _prof_wait()
	_check("profile: the game is saved on the server", not Prof.dirty)
	# a much bigger game (lots of furniture and clothes) must still fit
	G.save["pad"] = "x".repeat(150000)
	Prof.mark()
	Prof.push()
	await _prof_wait()
	_check("profile: a very big saved game is saved too", not Prof.dirty)
	G.save.erase("pad")
	Prof.mark()
	Prof.push()
	G.save.coins = 889
	Prof.mark()
	Prof.sign_out()
	_check("profile: switching waits for the most recent progress to sync", Prof.switching and G.save.coins == 889)
	await _prof_wait()
	_check("profile: closing a profile leaves a fresh game for the next player", G.save.chars.is_empty())
	G.save.coins = 5
	Prof.sign_in(nm, "9999")
	await _prof_wait()
	_check("profile: a wrong secret number is refused", Prof.who == "" and Prof.msg != "" and G.save.coins == 5)
	Prof.create(nm, "4321")
	await _prof_wait()
	_check("profile: a name that is taken cannot be made again", Prof.who == "" and Prof.msg == Prof.WHY["taken"])
	Prof.sign_in("ZZNOBODYZZ", "1234")
	await _prof_wait()
	_check("profile: a profile that does not exist is refused", Prof.who == "")
	Prof.sign_in(nm, "1234")
	await _prof_wait()
	_check("profile: opening it brings the saved game back (%d coins)" % G.save.coins, Prof.who == nm and G.save.coins == 889 and G.save.chars.size() == 2)
	var test_server = Net.server
	Net.server = "127.0.0.1:1"
	G.save.coins = 890
	Prof.mark()
	Prof.sign_out()
	await _prof_wait()
	_check("profile: a failed upload leaves the current game open", Prof.who == nm and Prof.dirty
		and not Prof.switching and Prof.msg != "" and G.save.coins == 890)
	Net.server = test_server
	# A retry can finish while the player is still making changes.
	Prof.confirmed_at = "earlier"
	Prof.push()
	G.save.coins = 891
	Prof.mark()
	await _prof_wait()
	_check("profile: a retry clears the upload error but cannot confirm newer edits",
		Prof.msg == "" and Prof.sync_status() == "Sync pending" and Prof.confirmed_at == "earlier")
	Prof.push()
	await _prof_wait()
	_check("profile: only the latest acknowledgement refreshes the sync time",
		not Prof.dirty and Prof.sync_status().begins_with("Synced · ") and Prof.confirmed_at != "earlier"
		and Prof._revision == Prof._pack().sha256_text())
	# five wrong tries lock the profile, even for the right number
	Prof.sign_out()
	await _prof_wait()
	for i in 5:
		Prof.sign_in(nm, "0000")
		await _prof_wait()
	Prof.sign_in(nm, "1234")
	await _prof_wait()
	_check("profile: five wrong tries lock the profile for a while", Prof.who == "" and Prof.msg == Prof.WHY["locked"])
	print("FLOW DONE")
	main.quit_game(1 if failures > 0 else 0)


## Host side of the speed check: every ping from the friend is answered at once.
func _pong(from: int, d: Dictionary) -> void:
	if d.has("ping"):
		Net.send_game({"pong": d.ping})


var _pongs := {}   # ping number -> when its answer came back (ms)


func _mp_host(net: bool = false) -> void:
	_demo_save()
	Net.game_msg.connect(_pong)
	main.start_city()
	main.city.px = 500.0
	if net:
		Net.server = _test_server()
		_check("host: reached the online server", Net.host_online())
		var w = 0.0
		while Net.joining and w < 8.0:
			await _wait(0.25)
			w += 0.25
		_check("host: the server gave a 7-letter room code", Net.online and Net.hosting and Net.code.length() == 7)
	else:
		_check("host: started a game and got a code (%d letters)" % Net.code.length(), Net.host() and Net.code.length() >= 6)
	var f = FileAccess.open("user://mp_code.txt", FileAccess.WRITE)
	f.store_string(Net.code)
	f.close()
	var waited = 0.0
	while Net.friends.is_empty() and waited < 40.0:
		await _wait(0.25)
		waited += 0.25
	_check("host: a friend joined with the code", Net.friends.size() == 1)
	if Net.friends.size() == 1:
		var fr = Net.friends.values()[0]
		await _wait(2.0)
		_check("host: sees the friend's name and look (%s)" % fr.name, fr.name == "Max" and fr.char.hair == G.save.chars[1].hair)
		_check("host: sees where the friend is standing (%d)" % int(fr.x), abs(fr.x - 900.0) < 1.0 and fr.scene == "city")
		_check("host: the friend is drawn in the street", main.city.pals.size() == 1 and main.city.pals.values()[0].a.visible)
		_check("host: got the friend's wave", fr.emote == "👋")
		await _wait(3.0)
		_check("host: notices when the friend leaves", Net.friends.is_empty() and main.city.pals.is_empty())
	# a second visitor with the wrong secret letters must be turned away
	waited = 0.0
	while waited < 12.0:
		await _wait(0.25)
		waited += 0.25
		if not Net.friends.is_empty():
			break
	_check("host: a wrong code is not let in", Net.friends.is_empty())
	print("FLOW DONE")
	main.quit_game(1 if failures > 0 else 0)


## Sends 20 small messages to the host, the way game moves are sent, and times the answers.
## On one PC an answer should be back in a few milliseconds; a slow one means messages are
## being held back somewhere on the way.
func _ping_check() -> void:
	_pongs = {}
	var sent = {}
	var got = func(_from: int, d: Dictionary):
		if d.has("pong") and sent.has(d.pong):
			_pongs[d.pong] = Time.get_ticks_msec()
	Net.game_msg.connect(got)
	for i in 20:
		sent[i] = Time.get_ticks_msec()
		Net.send_game({"ping": i})
		await _wait(0.05)
	var w = 0.0
	while _pongs.size() < 20 and w < 1.0:
		await _wait(0.05)
		w += 0.05
	Net.game_msg.disconnect(got)
	var times = []
	for i in _pongs:
		times.append(_pongs[i] - sent[i])
	times.sort()
	var worst = times[times.size() - 1] if not times.is_empty() else -1
	var middle = times[times.size() / 2] if not times.is_empty() else -1
	_check("join: messages get to the host and back quickly (%d of 20, middle %d ms, worst %d ms)" % [times.size(), middle, worst],
		times.size() == 20 and worst < 120)


func _mp_join(bad: bool, net: bool = false) -> void:
	_demo_save()
	G.save.active = 1
	main.start_city()
	main.city.px = 900.0
	if net:
		Net.server = _test_server()
	var code =FileAccess.get_file_as_string("user://mp_code.txt")
	for a in main._args():
		if a.begins_with("--code="):
			code = a.substr(7)
	if bad:
		var last = code[code.length() - 1]
		code = code.substr(0, code.length() - 1) + ("B" if last == "A" else "A")
	_check("join: the code was accepted", Net.join(code))
	var waited = 0.0
	while not Net.online and Net.joining and waited < 8.0:
		await _wait(0.25)
		waited += 0.25
	if bad:
		await _wait(2.5)
		_check("join: a wrong code never gets to see anyone", Net.friends.is_empty() and (not net or not Net.online))
	else:
		_check("join: connected", Net.online)
		await _wait(1.5)
		_check("join: sees the host (%s)" % ", ".join(Net.friends.values().map(func(x): return x.name)), Net.friends.size() == 1 and Net.friends.values()[0].name == "Annie")
		if Net.friends.size() == 1:
			_check("join: sees where the host is standing", abs(Net.friends.values()[0].x - 500.0) < 1.0)
		Net.send_emote("👋")
		await _ping_check()
		Net.leave()
		await _wait(0.5)
	print("FLOW DONE")
	main.quit_game(1 if failures > 0 else 0)
func _save_conflicts() -> void:
	_demo_save()
	var old_path := G.save_path
	G.save_path = "user://flow_conflicts_%s.dat" % Time.get_ticks_usec()
	G.no_save = false
	Net.server = _test_server()
	var name := "C"
	var unique := Time.get_ticks_usec() ^ int(Time.get_unix_time_from_system() * 1000.0)
	for _i in 8:
		name += "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[unique % 26]
		unique /= 26
	var credentials := {"name": name, "pin": "1357"}
	Prof.create(name, "1357")
	await _prof_wait()
	var original := await _other_device("load", credentials)
	_check("cloud save provides a shared starting revision", Prof.who == name and str(original.get("revision", "")).length() == 64)
	var remote := G.save.duplicate(true)
	remote.coins = 901
	var first := await _write_other_device(credentials, remote, original.get("revision", ""))
	G.save.coins = 802
	G.save_game()
	Prof.push()
	await _prof_wait()
	_check("a stale device write pauses sync and keeps both copies", Prof.conflict.get("remote", {}).get("coins") == 901
		and G.save.coins == 802 and first.get("ok") == true)
	var tools = main.ui.settings.save_tools
	tools.screen(main.ui.title_screen)
	await _wait(0.1)
	await _click("Compare device and cloud copies")
	await _click("Keep device and sync")
	await _click("Confirm copy")
	await _prof_wait()
	var device_kept := await _other_device("load", credentials)
	var exported := G.SaveFiles.unpack_progress(device_kept.get("save", ""))
	_check("keeping the device copy syncs it and preserves the cloud copy for recovery",
		Prof.conflict.is_empty() and exported.get("coins") == 802 and G.recovery_progress().get("coins") == 901)
	remote.coins = 903
	var second := await _write_other_device(credentials, remote, device_kept.get("revision", ""))
	G.save.coins = 804
	G.save_game()
	Prof.push()
	await _prof_wait()
	_check("the next divergent write is detected again", second.get("ok") == true and Prof.conflict.get("remote", {}).get("coins") == 903)
	tools.screen(main.ui.title_screen)
	await _wait(0.1)
	await _click("Compare device and cloud copies")
	await _click("Use cloud copy")
	var received_at: String = Prof.conflict.get("received_at", "")
	await _click("Confirm copy")
	G.load_game()
	_check("the restored cloud copy shows the time it was received",
		not received_at.is_empty() and Prof.sync_status() == "Synced · " + received_at)
	_check("using the cloud copy saves it locally and keeps the device copy for recovery",
		Prof.conflict.is_empty() and G.save.coins == 903 and G.recovery_progress().get("coins") == 804)
	var synced := await _other_device("load", credentials)
	remote.coins = 906
	await _write_other_device(credentials, remote, synced.get("revision", ""))
	# Simulate a restarted client whose local progress changed while offline.
	Prof.who = ""
	Prof.pin = ""
	G.save.coins = 805
	G.save_game()
	Prof.sign_in(name, "1357")
	await _prof_wait()
	_check("signing back in keeps offline edits when the cloud copy also changed", G.save.coins == 805
		and Prof.conflict.get("remote", {}).get("coins") == 906)
	# A pending save from before revision tracking must also survive signing in.
	Prof.conflict = {}
	Prof._revision = ""
	Prof._base_local = ""
	Prof.dirty = true
	Prof._remember()
	Prof.who = ""
	Prof.pin = ""
	Prof.sign_in(name, "1357")
	await _prof_wait()
	_check("a legacy pending upload keeps local progress for the copy picker", G.save.coins == 805
		and Prof.conflict.get("remote", {}).get("coins") == 906)
	Prof.disconnect_for_offline()
	G.no_save = true
	for path in [G.save_path, G.save_path + ".recovery"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	G.save_path = old_path
	print("FLOW DONE")
	main.quit_game(1 if failures > 0 else 0)


func _write_other_device(credentials: Dictionary, progress: Dictionary, revision: String) -> Dictionary:
	var request := credentials.duplicate()
	request.save = Marshalls.raw_to_base64(var_to_bytes(progress))
	request.revision = revision
	return await _other_device("save", request)


func _other_device(path: String, data: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	var error := http.request(Prof._base() + "/api/" + path, ["Content-Type: application/json"],
		HTTPClient.METHOD_POST, JSON.stringify(data))
	if error != OK:
		http.queue_free()
		return {}
	var response: Array = await http.request_completed
	http.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		return {}
	var result = JSON.parse_string(response[3].get_string_from_utf8())
	return result if typeof(result) == TYPE_DICTIONARY else {}

extends Node
## The root of the game: owns the city, the home, the mini-game runner and the menus,
## and switches between them.

const City = preload("res://scripts/city.gd")
const Home = preload("res://scripts/home.gd")
const Mini = preload("res://scripts/mini.gd")
const Mall = preload("res://scripts/mall.gd")
const UI = preload("res://scripts/ui.gd")
const WebHost = preload("res://scripts/webhost.gd")

var city
var home
var mall
var warned := {}       # which "I'm hungry" style messages were already shown
var looks_page := 1    # test helper: which art sheet to draw
var _visit = null      # neighbor to visit the next time the home scene opens
var _visit_place := "home"
var mini
var ui
var scene := "title"   # title | city | home | mini
var prev := "city"
var tick := 0.0
var save_t := 0.0

func _ready() -> void:
	# "--relay" turns this copy into the online play server: no game, no window needed
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--relay"):
			G.no_save = true
			set_process(false)
			var port = int(a.substr(8)) if a.begins_with("--relay=") else Net.RELAY_PORT
			Engine.max_fps = 240   # plenty for passing messages, without keeping the PC busy
			var web = WebHost.new()
			add_child(web)
			var folder = ProjectSettings.globalize_path("res://build/web")
			# test servers (any port but the real one) keep their profiles apart from the real ones
			var pdir = ProjectSettings.globalize_path("res://server/profiles" if port == Net.RELAY_PORT else "res://server/test_profiles")
			if Net.serve(port + 10) and web.start(port, port + 10, folder, pdir):
				print("Bloomville online server is running on port %d. Close this window to stop it." % port)
				if FileAccess.file_exists(folder.path_join("index.html")):
					web.warm_up()
					print("Browser version: http://localhost:%d" % port)
				else:
					print("(No browser version found in build/web. Run export_web.bat to make it.)")
			else:
				print("Could not start the server on port %d. Is it already running?" % port)
				get_tree().quit(1)
			return
	city = City.new()
	city.main = self
	add_child(city)
	home = Home.new()
	home.main = self
	add_child(home)
	mall = Mall.new()
	mall.main = self
	add_child(mall)
	mini = Mini.new()
	mini.main = self
	add_child(mini)
	ui = UI.new()
	ui.main = self
	add_child(ui)
	Net.main = self
	Prof.main = self
	Party.main = self
	go("title")
	ui.title_screen()
	_debug_args()

func _process(dt: float) -> void:
	if scene == "city" or scene == "home" or scene == "mall":
		var mins = dt * 1440.0 / G.DAY_SECONDS
		G.save.clock += mins
		if G.save.clock >= 1440.0:
			G.save.clock -= 1440.0
			G.save.day += 1
		# the character slowly gets hungry, sleepy and bored
		var nd = G.save.needs
		nd.food = max(0.0, nd.food - mins * 0.05)
		nd.sleep = max(0.0, nd.sleep - mins * (0.07 if G.is_night() else 0.04))
		nd.fun = max(0.0, nd.fun - mins * 0.06)
		if not G.modal:
			for k in ["food", "sleep", "fun"]:
				if nd[k] < 25.0 and not warned.has(k):
					warned[k] = true
					G.say(G.NEED_SAY[k])
				elif nd[k] > 40.0:
					warned.erase(k)
	tick += dt
	if tick > 0.5:
		tick = 0.0
		# a new caterpillar comes out every in-game day
		if (scene == "city" or scene == "home" or scene == "mall") and not G.modal and G.ensure_bug():
			G.say("🐛 A new caterpillar is hiding in town today! Can you find it?")
			Snd.sfx("pop")
		G.changed.emit()
	save_t += dt
	if save_t > 10.0:
		save_t = 0.0
		if scene != "title":
			G.save_game()

func go(s: String, fresh := true) -> void:
	scene = s
	city.end_ceremony(false)
	city.visible = s == "title" or s == "city"
	city.set_process(city.visible)
	city.title_mode = s == "title"
	home.visible = s == "home"
	home.set_process(home.visible)
	mall.visible = s == "mall"
	mall.set_process(mall.visible)
	mini.visible = s == "mini"
	mini.set_process(mini.visible)
	G.move = 0
	city.near = null
	ui.set_actions("", [])
	ui.show_tray(false)
	ui.set_mode("menu" if s == "title" else s)
	Snd.mode = "mini" if s == "mini" else ("menu" if s == "title" else "city")
	if s == "city":
		city.refresh_all()
	elif s == "home":
		home.enter(_visit, _visit_place)
		_visit = null
		_visit_place = "home"
	elif s == "mall":
		mall.enter(fresh)
	G.changed.emit()

## Call after the character, pet, home or city level changes, wherever the player is.
func refresh_all() -> void:
	city.refresh_all()
	mall.refresh_all()

# ------------------------------------------------------------------ flow

func play() -> void:
	if G.save.chars.is_empty():
		ui.creator(-1, start_city)
	else:
		ui.char_select(false)

func start_city() -> void:
	ui.close()
	go("city")
	if not G.save.get("seenHelp", false):
		G.save["seenHelp"] = true
		G.save_game()
		ui.help()

func open_place(b: Dictionary) -> void:
	if b.has("house"):
		# a neighbor's house
		ui.fade(func():
			_visit = G.NEIGHBORS[b.house]
			_visit_place = b.id
			go("home"))
		return
	match b.id:
		"home":
			ui.fade(func(): go("home"))
		"mall":
			ui.fade(func(): go("mall"))
		_:
			ui.place_menu(b)

func leave_mall() -> void:
	ui.fade(func():
		go("city")
		city.px = G.place("mall").x
		city.pet_x = city.px - 70.0)

func eat_meal() -> void:
	if G.need("food") > 95.0:
		G.say("You're too full to eat right now!")
		return
	if G.spend(G.MEAL_COST):
		G.need_add("food", 100.0)
		G.need_add("fun", 5.0)
		G.event("eat")
		ui.close()
		G.say("Yum! That was delicious. 😋")

func buy_snack(item: Array) -> void:
	if G.need("food") > 95.0 and item[3] == 0:
		G.say("You're too full to eat right now!")
		return
	if G.spend(item[1]):
		G.need_add("food", item[2])
		G.need_add("fun", item[3])
		G.event("eat")
		G.say("Yum! %s" % item[0])

func leave_home() -> void:
	var back = home.place_id
	ui.fade(func():
		go("city")
		city.px = G.place(back).x
		city.pet_x = city.px - 70.0)

func travel(b: Dictionary) -> void:
	if scene == "mini" or scene == "title":
		return
	ui.fade(func():
		city.end_ceremony(false)
		if scene != "city":
			go("city")
		city.px = b.x
		city.pet_x = b.x - 70.0
		city.target = null
		city.enter = null)

func sleep() -> void:
	ui.fade(func():
		G.save.clock = 420.0
		G.save.day += 1
		G.save.needs.sleep = 100.0
		G.save_game()
		G.changed.emit()
		home.room.queue_redraw()
		G.say("Good morning! ☀️"))

func unlock_district(lvl: int) -> void:
	if lvl != G.save.cityLevel + 1:
		return
	var d = G.DISTRICTS[lvl]
	if G.spend(d.cost):
		G.save.cityLevel = lvl
		G.save_game()
		ui.close()
		refresh_all()
		if scene == "city":
			city.start_ceremony(lvl)   # the ribbon cutting at the gate
		else:
			Snd.sfx("win")
			G.say("🎉 %s is open! Walk right to explore." % d.name)

func start_game(id: String) -> void:
	ui.close()
	if scene != "mini":
		prev = scene
	mini.begin(id)
	go("mini")

func game_finished(id: String, game, coins: int) -> void:
	# a fed, rested, happy worker earns a bonus
	var bonus = 0
	if game.job and G.is_happy() and coins > 0:
		bonus = int(ceil(coins * 0.25))
	if game.job:
		G.save.jobs += 1
		G.need_add("food", -6.0)
		G.need_add("sleep", -5.0)
		G.event("job")
	if G.is_school_game(id) or game.art:
		G.event("class")
	if G.is_arcade(id):
		G.event("arcade")
	if game.pet:
		G.event("pet")
	if game.fun > 0:
		G.need_add("fun", game.fun)
	if game.pet and not G.my_pet().is_empty():
		var p = G.my_pet()
		p["happy"] = min(100, int(p.get("happy", 50)) + 10)
	G.add_coins(coins + bonus)
	Snd.sfx("win")
	if game.art:
		ui.art_done(id, game, coins)   # art class ends by asking about the scrapbook
		return
	ui.result(id, game, coins, bonus)

func leave_game() -> void:
	ui.close()
	go(prev, false)

# ------------------------------------------------------- testing helpers
# Run with:  godot --path . -- --shot=city   to save a picture into shots/ and quit.

## Test switches. In a browser they come from the page address instead
## (http://localhost:24843/?flow or ?shot=city), and only on the PC running the server.
func _args() -> Array:
	var out = Array(OS.get_cmdline_user_args())
	if OS.has_feature("web"):
		var host = str(JavaScriptBridge.eval("location.hostname"))
		if host == "localhost" or host == "127.0.0.1":
			for part in str(JavaScriptBridge.eval("location.search")).trim_prefix("?").split("&", false):
				out.append("--" + part)
	return out

func _debug_args() -> void:
	for a in _args():
		if a.begins_with("--shot="):
			_shot(a.substr(7))
		elif a == "--flow":
			_flow()
		elif a == "--proftest":
			_prof_test()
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
	for a in _args():
		if a.begins_with("--server="):
			return "" if a == "--server=page" else Net._clean_server(a.substr(9))
	return "127.0.0.1:24899"

# Play-together games test. Host: --partyhost=ttt (or c4, rps, hide; add ",net" to go through
# a test server). Friends: --partyjoin (or --partyjoin=net). Hide and seek waits for two friends.
# Each copy plays by itself: it makes the first move it is allowed to make.

var _party_idle := false   # test: the seeker never taps, so the hiders win when time runs out

func _party_bot(g) -> void:
	if g.s.is_empty() or g.end_t >= 0.0:
		return
	var i = g.idx(g.me)
	match mini.gid:
		"p_ttt":
			if g.my_turn():
				g.act({"c": g.s.b.find(0)})
		"p_c4":
			if g.my_turn():
				for c in 7:
					if g.s.b[c] == 0:
						g.act({"c": c})
						break
		"p_rps":
			if g.s.ph == "pick" and g.s.picked[i] == 0:
				g.act({"p": (g.s.round + i) % 3})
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
		_:
			g.bot()   # the sports games play themselves (party_games2.gd)

func _party_test(is_host: bool, arg: String) -> void:
	_demo_save()
	var net = arg.contains("net")
	var quit = arg.contains("quit")   # the friend closes the game early; the host must cope
	var g = "p_" + arg.split(",")[0]
	var who = "host" if is_host else "friend"
	if not is_host:
		G.save.active = 1
		Party.auto_yes = true
	start_city()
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
		_check("%s: asked the friends to play" % who, Party.phase == "inviting" and ui._screen == "party")
	else:
		var code = FileAccess.get_file_as_string("user://mp_code.txt")
		for a in _args():
			if a.begins_with("--code="):
				code = a.substr(7)
		Net.join(code)
	var waited = 0.0
	while Party.phase != "playing" and waited < 60.0:
		await _wait(0.2)
		waited += 0.2
	if not is_host:
		g = mini.gid
	_check("%s: the game started for everyone who said yes (%d players)" % [who, Party.sess.get("players", []).size()], Party.phase == "playing" and scene == "mini" and mini.gid == g)
	var game = mini.game
	var coins = G.save.coins
	waited = 0.0
	_party_idle = arg.contains("idle")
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
			mini.finish()
		while not mini.done and waited < 20.0:
			await _wait(0.3)
			waited += 0.3
		_check("%s: the game closed cleanly when the friend left (\"%s\")" % [who, game.end_text], mini.done and Party.phase == "" and G.modal and (not is_host or game.end_text.contains("left")))
		print("FLOW DONE")
		await _wait(1.0)
		get_tree().quit()
		return
	while not mini.done and waited < 110.0:
		_party_bot(game)
		await _wait(0.3)
		waited += 0.3
	_check("%s: the game finished: \"%s\"" % [who, game.end_text], mini.done and game.end_text != "" and not game.end_text.contains("left"))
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
		"p_hockey":
			_check("%s: goals were scored (%s), and both copies agree where the pads are" % [who, str(game.s.sc)], game.s.win != -1 and game.s.sc[0] + game.s.sc[1] >= 1
				and game.rink.pads[0].distance_to(Vector2(game.s.pads[0][0], game.s.pads[0][1])) < 60.0 and game.rink.pads[1].distance_to(Vector2(game.s.pads[1][0], game.s.pads[1][1])) < 60.0)
		"p_goal":
			_check("%s: six kicks were taken (goals %s)" % [who, str(game.s.goals)], game.s.win != -1 and game.s.round == 6)
		"p_kart":
			_check("%s: a car finished 3 laps and won (finish order %s)" % [who, str(game.s.fin)], game.s.win in [0, 1] and game.s.fin.size() >= 1 and game.s.cars[game.s.win][3] >= 3.0 * TAU)
	print("FLOW DONE")
	await _wait(1.0)
	get_tree().quit()

func _prof_wait() -> void:
	var w = 0.0
	await _wait(0.1)
	while Prof.busy and w < 20.0:
		await _wait(0.1)
		w += 0.1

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
	ui.prof_new = true
	ui.profile_screen()
	ui._prof_key("A")
	ui._prof_go()
	_check("profile: a name that is too short is not sent", not Prof.busy and Prof.msg != "")
	ui._prof_key("<name")
	for ch in nm + "12345":
		ui._prof_key(ch)
	_check("profile: the keypad types the name and 4 numbers", ui.prof_name.text == nm and ui.prof_pin.text == "1234")
	ui._prof_go()
	await _prof_wait()
	_check("profile: made a new profile (%s)" % nm, Prof.who == nm and ui._screen == "title")
	G.save.coins = 888
	Prof.mark()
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
	await _prof_wait()
	Prof.sign_out()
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
	_check("profile: opening it brings the saved game back (%d coins)" % G.save.coins, Prof.who == nm and G.save.coins == 888 and G.save.chars.size() == 2)
	# five wrong tries lock the profile, even for the right number
	Prof.sign_out()
	for i in 5:
		Prof.sign_in(nm, "0000")
		await _prof_wait()
	Prof.sign_in(nm, "1234")
	await _prof_wait()
	_check("profile: five wrong tries lock the profile for a while", Prof.who == "" and Prof.msg == Prof.WHY["locked"])
	print("FLOW DONE")
	get_tree().quit()

func _mp_host(net: bool = false) -> void:
	_demo_save()
	start_city()
	city.px = 500.0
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
		_check("host: the friend is drawn in the street", city.pals.size() == 1 and city.pals.values()[0].a.visible)
		_check("host: got the friend's wave", fr.emote == "👋")
		await _wait(3.0)
		_check("host: notices when the friend leaves", Net.friends.is_empty() and city.pals.is_empty())
	# a second visitor with the wrong secret letters must be turned away
	waited = 0.0
	while waited < 12.0:
		await _wait(0.25)
		waited += 0.25
		if not Net.friends.is_empty():
			break
	_check("host: a wrong code is not let in", Net.friends.is_empty())
	print("FLOW DONE")
	get_tree().quit()

func _mp_join(bad: bool, net: bool = false) -> void:
	_demo_save()
	G.save.active = 1
	start_city()
	city.px = 900.0
	if net:
		Net.server = _test_server()
	var code =FileAccess.get_file_as_string("user://mp_code.txt")
	for a in _args():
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
		await _wait(1.5)
		Net.leave()
		await _wait(0.5)
	print("FLOW DONE")
	get_tree().quit()

# Run with:  godot --path . -- --flow   to play through the game automatically and print a report.

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _check(what: String, ok: bool) -> void:
	print("FLOW %s: %s" % ["ok  " if ok else "FAIL", what])

func _find_btn(node: Node, text: String):
	for c in node.get_children():
		if c is Button and c.is_visible_in_tree() and text in c.text:
			return c
		var r = _find_btn(c, text)
		if r != null:
			return r
	return null

func _click_at(pos: Vector2) -> void:
	for down in [true, false]:
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		ev.global_position = pos
		get_viewport().push_input(ev, true)
		await get_tree().process_frame

func _click(text: String) -> void:
	var b = _find_btn(ui.modal if G.modal else ui.root, text)
	if b == null:
		print("FLOW FAIL: no button '%s'" % text)
		return
	await _click_at(b.get_global_rect().get_center())
	await get_tree().process_frame
	await get_tree().process_frame

func _flow() -> void:
	_demo_save()
	G.save.pets.clear()
	G.save.coins = 100
	G.save.furn = {"bed": true, "lamp": true}
	G.save.home.items = [{"id": "bed", "x": 360.0}]
	G.save["goals"] = {"day": G.save.day, "list": []}   # no surprise goal rewards while counting coins
	G.save["bug"] = {"day": 99999, "x": -9999.0, "y": 0.0, "found": true}   # no caterpillar until we test it
	await _wait(0.3)
	_check("title is showing", G.modal and scene == "title")
	await _click("Play")
	_check("character list opened", G.modal and ui._screen == "chars")
	G.save["seenHelp"] = false
	await _click("▶ Play")
	_check("first time: the how-to-play screen appears", scene == "city" and G.modal and ui._screen == "help")
	await _click("✖")
	_check("in the city", scene == "city" and not G.modal)

	var x0 = city.px
	var pr = InputEventMouseButton.new()
	pr.button_index = MOUSE_BUTTON_LEFT
	pr.pressed = true
	pr.position = ui.btn_r.get_global_rect().get_center()
	get_viewport().push_input(pr, true)
	await _wait(0.5)
	var rl = pr.duplicate()
	rl.pressed = false
	get_viewport().push_input(rl, true)
	await _wait(0.1)
	_check("holding the arrow walks right (%d px)" % int(city.px - x0), city.px > x0 + 60.0 and G.move == 0)

	var b = G.place("school")
	city.px = b.x - 380.0
	await _wait(0.1)
	await _click_at(Vector2(b.x - city.cam, 250.0 + city.position.y))   # above head height, so no passer-by is in the way
	await _wait(2.5)
	_check("tapping the school walks there and opens it", G.modal and abs(city.px - b.x) < 8.0)
	_check("school first asks how hard class should be", _find_btn(ui.modal, "Easy") != null and _find_btn(ui.modal, "Numbers") == null)
	await _click("Medium")
	_check("picking Medium shows the three subjects", G.school_level() == "medium" and _find_btn(ui.modal, "Count the dots") != null)
	await _click("Hard")
	_check("Hard gives different questions", _find_btn(ui.modal, "Add and take away") != null and _find_btn(ui.modal, "Spell the whole word") != null)
	await _click("Easy")
	_check("Easy offers learning and tracing", _find_btn(ui.modal, "Learn and trace 1 to 9") != null)
	await _click("Numbers")
	await _click("Start")
	_check("easy numbers is a tracing lesson with no clock", scene == "mini" and mini.gid == "trace_num" and mini.game.no_timer)
	await _wait(0.2)
	var tg = mini.game
	for item in 5:
		for s in tg.strokes.size():
			var pts: Array = tg.strokes[s]
			var dn0 = InputEventMouseButton.new()
			dn0.button_index = MOUSE_BUTTON_LEFT
			dn0.pressed = true
			dn0.position = tg.sp(pts[0]) + Vector2(0, mini.position.y)
			get_viewport().push_input(dn0, true)
			for k in range(0, pts.size(), 2):
				var mm = InputEventMouseMotion.new()
				mm.position = tg.sp(pts[k]) + Vector2(0, mini.position.y)
				get_viewport().push_input(mm, true)
			var last = InputEventMouseMotion.new()
			last.position = tg.sp(pts[pts.size() - 1]) + Vector2(0, mini.position.y)
			get_viewport().push_input(last, true)
			var up0 = dn0.duplicate()
			up0.pressed = false
			get_viewport().push_input(up0, true)
			await get_tree().process_frame
		if item == 0:
			_check("tracing every stroke of a number earns a star", tg.score == 1)
		await _wait(1.5)
	_check("the lesson ends after 5 numbers (score %d)" % tg.score, mini.done and tg.score == 7)
	await _click("Done")
	ui.place_menu(G.place("school"))
	await _wait(0.1)
	await _click("Medium")
	await _click("Numbers")
	await _click("Start")
	_check("mini game started", scene == "mini" and not G.modal)
	await _wait(0.2)
	for i in 4:
		var r = mini.game.cards()[mini.game.answer]
		await _click_at(Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5 + mini.position.y))
		await _wait(0.6)
	_check("counting: 4 right cards scored 4", mini.game.score == 4)
	var t0 = mini.game.time
	var wr = mini.game.cards()[(mini.game.answer + 1) % 3]
	await _click_at(Vector2(wr.x + wr.w * 0.5, wr.y + wr.h * 0.5 + mini.position.y))
	_check("counting: a wrong card costs time", mini.game.time < t0 - 3.5 and mini.game.score == 4)
	var c0 = G.save.coins
	mini.finish()
	await _wait(0.2)
	_check("coins paid out (+%d)" % (G.save.coins - c0), G.save.coins == c0 + 16)
	await _click("Done")
	_check("back in the city", scene == "city" and not G.modal)
	_check("needs go down over time", G.need("fun") < 80.0 and G.need("food") < 80.0)

	ui.place_menu(G.place("school"))
	await _wait(0.1)
	_check("school has no jobs, only class and homework", _find_btn(ui.modal, "teacher") == null and _find_btn(ui.modal, "homework") != null)
	ui.place_menu(G.place("dance"))
	await _wait(0.1)
	_check("dance floor is closed in the daytime", _find_btn(ui.modal, "Dance party") == null)
	open_place(G.place("jobs"))
	await _wait(0.1)
	_check("Job Center locks Uptown jobs", _find_btn(ui.modal, "🔒 Doctor") != null)
	await _click("Teacher")
	await _click("Start")
	_check("Job Center starts the teacher job", scene == "mini" and mini.gid == "teacher")
	_check("the job uniform is worn during the job", mini.badge.visible and G.in_uniform("teacher").hat == "teacher" and G.in_uniform("teacher").top == "jacket")
	mini.finish()
	await _wait(0.2)
	await _click("Done")
	_check("normal clothes come back after the job", G.me().hat == "bow" and G.in_uniform("balloons") == G.me())

	# bank teller: count out the right number of coins
	open_place(G.place("jobs"))
	await _wait(0.1)
	await _click("Bank teller")
	_check("a job with two tasks asks which one to do", _find_btn(ui.modal, "Coin Sorting") != null)
	await _click("Bank Teller")
	await _click("Start")
	_check("Job Center starts the bank teller job", scene == "mini" and mini.gid == "bank")
	await _wait(0.6)
	var bw: int = mini.game.want
	var cb = mini.game.buttons()[0]
	for i in bw:
		await _click_at(Vector2(cb.x + 50.0, cb.y + 50.0 + mini.position.y))
	_check("bank: counting out %d coins serves the customer" % bw, mini.game.score == 1 and mini.game.state == "happy")
	await _wait(1.6)
	t0 = mini.game.time
	cb = mini.game.buttons()[3]
	for i in 3:
		await _click_at(Vector2(cb.x + 50.0, cb.y + 50.0 + mini.position.y))
	_check("bank: giving too many coins costs time", mini.game.time < t0 - 2.5 and mini.game.score == 1)
	mini.finish()
	await _wait(0.2)
	await _click("Done")

	# race track
	open_place(G.place("track"))
	await _wait(0.1)
	await _click("Start a race")
	await _click("Start")
	_check("race started at the race track", scene == "mini" and mini.gid == "race")
	await _wait(2.8)
	await _click_at(Vector2(500.0, mini.game.LANE_Y[0] + mini.position.y))
	await _wait(0.5)
	_check("race: tapping a lane steers the kart and it drives", mini.game.lane == 0 and abs(mini.game.y - mini.game.LANE_Y[0]) < 2.0 and mini.game.dist > 20.0)
	mini.game.objs.clear()
	mini.game.dist = mini.game.LEN - 60.0
	await _wait(2.6)
	_check("race: crossing the line first wins the bonus (score %d)" % mini.game.score, mini.done and mini.game.place == 1 and mini.game.score >= 10)
	await _click("Done")

	# the daily caterpillar
	G.save.erase("bug")
	await _wait(0.7)
	_check("a caterpillar comes out and hides in the open part of town", G.bug_hiding() and G.save.bug.x < G.max_x())
	c0 = G.save.coins
	city.px = clamp(G.save.bug.x, 60.0, G.max_x())
	await _wait(0.2)
	await _click_at(Vector2(G.save.bug.x - city.cam, G.save.bug.y - 8.0 + city.position.y))
	_check("tapping the caterpillar pays coins", G.save.bug.found and G.save.coins == c0 + G.BUG_REWARD)
	G.save.day += 1
	await _wait(0.7)
	_check("a new caterpillar comes out the next day", G.bug_hiding() and G.save.bug.day == G.save.day)
	G.save["bug"] = {"day": 99999, "x": -9999.0, "y": 0.0, "found": true}
	G.save["goals"] = {"day": G.save.day, "list": []}

	# mail match: the stamps are hidden after a first look; clear all 8 tiles
	start_game("mail")
	await _wait(0.2)
	_check("mail match: every stamp shows for a first look", mini.game.face_up(0) and mini.game.face_up(7))
	t0 = mini.game.time
	var wrong_i = (mini.game.target + 1) % 8
	var wt = mini.game.rect(wrong_i)
	await _click_at(Vector2(wt.x + 50.0, wt.y + 50.0 + mini.position.y))
	_check("mail match: a wrong tile costs time and shows what it hides", mini.game.time < t0 - 2.5 and mini.game.face_up(wrong_i))
	await _wait(1.5)
	_check("mail match: then the stamps are hidden", not mini.game.face_up(wrong_i) and not mini.game.face_up(mini.game.target))
	for i in 8:
		if mini.done:
			break
		var mr = mini.game.rect(mini.game.target)
		await _click_at(Vector2(mr.x + 50.0, mr.y + 50.0 + mini.position.y))
	await _wait(0.2)
	_check("mail match: ends when no tiles are left (score %d)" % mini.game.score, mini.done and mini.game.score == 11)
	await _click("Done")

	# diner: make one dish from its ingredients, then let the next customer leave angry
	start_game("chef")
	await _wait(0.6)
	var all_there = true
	for f in mini.game.want:
		all_there = all_there and mini.game.tray.has(f)
	_check("diner: everything the dish needs is on the counter (%s)" % mini.game.dish.name, all_there and mini.game.tray.size() == 6)
	var pat0 = mini.game.patience
	var extra_i = 0
	while mini.game.want.has(mini.game.tray[extra_i]):
		extra_i += 1
	var xb = mini.game.buttons()[extra_i]
	await _click_at(Vector2(xb.x + 50.0, xb.y + 50.0 + mini.position.y))
	_check("diner: a wrong ingredient upsets the customer a little", mini.game.patience < pat0 - 0.15 and mini.game.served.is_empty())
	for f in mini.game.want.duplicate():
		var fb = mini.game.buttons()[mini.game.tray.find(f)]
		await _click_at(Vector2(fb.x + 50.0, fb.y + 50.0 + mini.position.y))
	_check("diner: serving the order makes the customer happy", mini.game.score == 1 and mini.game.state == "happy")
	await _wait(1.5)
	mini.game.patience = 0.02
	await _wait(2.2)
	_check("diner: an angry customer ends the shift", mini.done and G.modal)
	await _click("Done")

	ui.place_menu(G.place("cafe"))
	await _wait(0.1)
	G.save.needs.food = 30.0
	c0 = G.save.coins
	await _click("Eat a meal")
	_check("eating a meal fills the food meter", G.need("food") > 99.0 and G.save.coins == c0 - G.MEAL_COST)

	var n = city.npcs[0]
	c0 = G.save.coins
	city.px = n.x + 300.0
	await _wait(0.1)
	await _click_at(Vector2(n.x - city.cam, G.GY - 60.0 + city.position.y))
	_check("tapping an NPC makes them talk and gift a coin", n.say_t > 0.0 and G.save.coins == c0 + 5)

	open_place(G.place("mall"))
	await _wait(0.8)
	_check("went inside the mall", scene == "mall")
	await _click_at(Vector2(mall.SPOTS[3].x - mall.cam, 300.0 + mall.position.y))
	await _wait(4.5)
	_check("tapping the pet shop walks there and opens it", G.modal and abs(mall.px - mall.SPOTS[3].x) < 8.0)
	await _click("Free!")
	await _wait(0.2)
	_check("adopted a first pet for free", G.save.pets.size() == 1)
	await _click("Bow")
	_check("pet accessory changed", G.save.pets[0].acc == "bow")
	c0 = G.save.coins
	await _click("Scarf")
	_check("bought a pet scarf", G.save.pets[0].acc == "scarf" and G.save.coins == c0 - 20)
	await _click("Spots")
	_check("pet spots toggle", G.save.pets[0].get("spots", false))
	G.save.pets[0].happy = 50
	await _click("treat")
	_check("pet treat makes the pet happier", G.save.pets[0].happy == 65)
	await _click("✖")
	_check("pet shop closed", not G.modal)

	mall.open_spot(mall.SPOTS[1])
	await _wait(0.2)
	c0 = G.save.coins
	await _click("🪙 30")
	_check("bought and wore the flower clip", G.me().hat == "flower" and G.save.coins == c0 - 30)
	await _click("Take off")
	_check("took it off", G.me().hat == "none")
	await _click("Extras")
	await _wait(0.1)
	c0 = G.save.coins
	await _click("🪙 25")
	_check("bought and wore the balloon from the Extras tab", G.me().get("acc", "") == "balloon" and G.save.coins == c0 - 25)
	await _click("✖")

	mall.open_spot(mall.SPOTS[2])
	await _wait(0.2)
	await _click("🪙 25")
	_check("bought a plant", G.save.furn.has("plant"))
	await _click("Homes")
	await _wait(0.1)
	await _click("🪙 400")
	_check("cannot afford the cottage yet", G.save.home.type == "apartment")
	await _click("✖")

	mall.open_spot(mall.SPOTS[4])
	await _wait(0.2)
	G.save.needs.food = 30.0
	c0 = G.save.coins
	await _click("Apple")
	_check("vending machine apple feeds the character", abs(G.need("food") - 50.0) < 1.0 and G.save.coins == c0 - 5)
	await _click("✖")
	mall.open_spot(mall.SPOTS[5])
	await _wait(0.2)
	G.save.needs.fun = 40.0
	var fun0 = G.need("fun")
	var mx = mall.px
	await _click("Balloon")
	await _click("Start")
	_check("arcade game started", scene == "mini" and mini.gid == "balloons")
	mini.finish()
	await _wait(0.2)
	await _click("Done")
	_check("arcade is fun and returns to the same spot in the mall", scene == "mall" and G.need("fun") > fun0 + 20.0 and abs(mall.px - mx) < 1.0)
	leave_mall()
	await _wait(0.8)
	_check("left the mall", scene == "city" and abs(city.px - G.place("mall").x) < 5.0)

	open_place(G.place("home"))
	await _wait(0.8)
	_check("went inside home, where the scrapbook is", scene == "home" and _find_btn(ui.root, "Scrapbook") != null)
	await _click("Decorate")
	_check("decorate mode on", home.edit and ui.tray.visible)
	home.toggle_item("plant")
	_check("placed the plant", home.is_placed("plant"))
	var it = G.save.home.items[0]
	var ix = it.x
	var dn = InputEventMouseButton.new()
	dn.button_index = MOUSE_BUTTON_LEFT
	dn.pressed = true
	dn.position = Vector2(it.x - home.cam, 380.0 + home.position.y)
	get_viewport().push_input(dn, true)
	var mv = InputEventMouseMotion.new()
	mv.position = dn.position + Vector2(120, 0)
	get_viewport().push_input(mv, true)
	var up = dn.duplicate()
	up.pressed = false
	up.position = mv.position
	get_viewport().push_input(up, true)
	await _wait(0.1)
	_check("dragged the bed (%d -> %d)" % [int(ix), int(it.x)], abs(it.x - ix - 120.0) < 2.0)
	await _click("✔ Done")
	_check("decorate mode off", not home.edit and not ui.tray.visible)
	await _click("Sleep")
	await _wait(0.8)
	_check("slept until morning", abs(G.save.clock - 420.0) < 10.0)
	G.save["goals"] = {"day": G.save.day, "list": []}
	await _click("Town")
	await _wait(0.8)
	_check("back outside", scene == "city")

	await _click("Map")
	_check("map button opens the town map", G.modal and ui._screen == "map")
	await _click("Restaurant")
	await _wait(0.8)
	_check("map travel to the restaurant", not G.modal and abs(city.px - G.place("cafe").x) < 5.0)
	await _click("Map")
	ui._map_tap(G.place("police"))
	await _wait(0.6)
	_check("map shows Uptown locked and refuses to go", G.modal and abs(city.px - G.place("cafe").x) < 5.0)
	await _click("✖")

	open_place(G.place("house1"))
	await _wait(0.8)
	_check("visiting Mimi's house", scene == "home" and home.visit != null and home.host.visible)
	_check("a neighbor's house cannot be redecorated", _find_btn(ui.root, "Decorate") == null)
	c0 = G.save.coins
	await _click("Say hi")
	_check("neighbor talks and gives a visiting gift", home.host_say_t > 0.0 and G.save.coins == c0 + 10)
	await _click("Town")
	await _wait(0.8)
	_check("left the neighbor's house at their door", scene == "city" and abs(city.px - G.place("house1").x) < 5.0)

	G.save["goals"] = {"day": G.save.day, "list": [{"id": "talk", "need": 1, "have": 0, "done": false}]}
	c0 = G.save.coins
	city.talk(city.npcs[1])
	_check("finishing a daily goal pays a reward", G.save.goals.list[0].done and G.save.coins >= c0 + G.GOAL_REWARD)
	await _click("⭐")
	_check("goals screen opens", G.modal)
	await _click("✖")

	G.save.clock = 22.0 * 60.0
	await _wait(0.4)
	_check("night life: ghosts and disco lights come out", city.ghosts_c.visible and city.disco.visible)
	ui.place_menu(G.place("dance"))
	await _wait(0.1)
	await _click("Dance party")
	await _click("Start")
	_check("dance party starts at night", scene == "mini" and mini.gid == "dance")
	await _wait(2.2)
	for s in mini.game.seq.duplicate().slice(0, 2):
		var dp = mini.game.pad(s)
		await _click_at(Vector2(dp.x + 60.0, dp.y + 60.0 + mini.position.y))
		await _wait(0.15)
	_check("dance: repeating the moves scores", mini.game.score == 1)
	mini.finish()
	await _wait(0.2)
	await _click("Done")

	# the dance beat game, with its difficulty buttons
	ui.place_menu(G.place("dance"))
	await _wait(0.1)
	await _click("Dance beat")
	_check("dance beat asks how hard it should be", _find_btn(ui.modal, "Easy") != null and _find_btn(ui.modal, "Hard") != null)
	await _click("Hard")
	_check("picking Hard is remembered", G.level("rhythm") == 2)
	await _click("Easy")
	await _click("Start")
	_check("dance beat starts on Easy with three pads", scene == "mini" and mini.gid == "rhythm" and mini.game.lanes == 3)
	var hit_note = null
	for i in 200:
		for nt in mini.game.notes:
			if nt.hit == 0.0 and abs(nt.y - mini.game.HIT_Y) < 20.0:
				hit_note = nt
		if hit_note != null:
			break
		await get_tree().process_frame
	var rp = mini.game.pad(hit_note.lane if hit_note != null else 0)
	await _click_at(Vector2(rp.x + 50.0, rp.y + 30.0 + mini.position.y))
	_check("dance beat: tapping a pad as its note reaches the ring scores", mini.game.score == 1 and mini.game.combo == 1)
	mini.game.notes.clear()
	await _click_at(Vector2(rp.x + 50.0, rp.y + 30.0 + mini.position.y))
	_check("dance beat: tapping with no note there breaks the run, without a penalty", mini.game.score == 1 and mini.game.combo == 0)
	mini.finish()
	await _wait(0.2)
	await _click("Done")
	_check("window lights are drawn behind the people in the street", city.lights.get_index() < city.acts.get_index())
	G.save.clock = 10.0 * 60.0

	# teacher: sums shown as dots and numbers, at three levels
	G.set_level("teacher", 0)
	start_game("teacher")
	await _wait(0.2)
	_check("teacher (easy): small adding sums with dots", mini.game.lv == 0 and not mini.game.minus and mini.game.a <= 5 and mini.game.b <= 5)
	var tb = mini.game.btn(0 if mini.game.right else 1)
	await _click_at(Vector2(tb.x + 50.0, tb.y + 50.0 + mini.position.y))
	_check("teacher: judging the sum correctly scores", mini.game.score == 1)
	await _wait(0.8)
	t0 = mini.game.time
	tb = mini.game.btn(1 if mini.game.right else 0)
	await _click_at(Vector2(tb.x + 50.0, tb.y + 50.0 + mini.position.y))
	_check("teacher: judging it wrongly costs time", mini.game.time < t0 - 3.5 and mini.game.score == 1)
	mini.finish()
	await _wait(0.2)
	await _click("Done")
	G.set_level("teacher", 2)
	start_game("teacher")
	await _wait(0.2)
	var hard_ok = mini.game.lv == 2
	for i in 30:
		mini.game.gen()
		hard_ok = hard_ok and mini.game.answer() >= 0 and mini.game.shown >= 0 and (mini.game.shown == mini.game.answer()) == mini.game.right
	_check("teacher (hard): 30 sums are all fair (never below zero, wrong ones really wrong)", hard_ok)
	mini.finish()
	await _wait(0.2)
	await _click("Done")
	G.set_level("teacher", 0)

	# walking off the left end of the street opens the town map
	city.px = 80.0
	G.move = -1
	await _wait(0.5)
	_check("walking all the way left opens the town map", G.modal and ui._screen == "map" and city.px > 60.0)
	await _click("✖")

	c0 = G.save.coins
	await _click("🪙 ")
	_check("the coin screen has no ad button", _find_btn(ui.modal, "Watch") == null and _find_btn(ui.modal, "Buy coins") != null)
	await _click("✖")

	G.save.coins = G.DISTRICTS[2].cost + 100
	ui.unlock_city(2)
	await _wait(0.1)
	await _click("Open it")
	_check("Uptown unlocked", G.save.cityLevel == 2 and G.save.coins == 100)
	_check("opening Uptown starts a ribbon cutting at its gate, and six townspeople come to watch", city.cer != null and city.cer.lvl == 2 and city.cer.crowd.size() == 6 and not city.ribbon_ready())
	var cw = 0.0
	while not city.ribbon_ready() and cw < 8.0:
		await _wait(0.1)
		cw += 0.1
	await _wait(2.5)
	var cx0 = city.cer.x
	_check("the player walks up to the ribbon and the crowd lines up beside it", city.ribbon_ready() and abs(city.px - (cx0 - 30.0)) < 6.0
		and city.cer.crowd.all(func(c): return abs(c.n.x - c.spot) < 6.0) and city.near == null)
	await _click_at(Vector2(get_viewport().get_visible_rect().size.x * 0.5, 300.0))
	_check("a tap cuts the ribbon: confetti falls and everyone cheers", city.cer != null and city.cer.cut >= 0.0 and city.cer.conf.size() > 80)
	await _wait(1.5)
	_check("the townspeople jump and shout hooray", city.hop >= 0.0 and city.cer.crowd[0].n.say != "" and city.cer.pops >= 3)
	await _wait(4.2)
	_check("after the party the player can walk into Uptown", city.cer == null and city.hop == 0.0 and G.max_x() > G.place("police").x and not city.npcs.any(func(n): return n.get("busy", false)))
	await _click("Map")
	ui._map_tap(G.place("police"))
	await _wait(0.8)
	_check("can now travel Uptown", abs(city.px - G.place("police").x) < 5.0)
	ui.unlock_city(3)
	await _wait(0.1)
	await _click("Open it")
	_check("Seaside stays locked without enough coins", G.save.cityLevel == 2)
	await _click("Not now")
	G.save.coins = G.DISTRICTS[3].cost + 100
	ui.unlock_city(3)
	await _wait(0.1)
	await _click("Open it")
	_check("Seaside unlocked, with its own ribbon cutting", G.save.cityLevel == 3 and G.save.coins == 100 and city.cer != null and city.cer.lvl == 3)
	travel(G.place("beach"))
	await _wait(0.8)
	open_place(G.place("beach"))
	await _wait(0.1)
	_check("the beach offers fishing", _find_btn(ui.modal, "fishing") != null)
	await _click("✖")

	# saving and loading really works (uses a throwaway file, never the real save)
	G.no_save = false
	G.save_path = "user://flow_test_save.dat"
	G.save.coins = 321
	G.save_game()
	G.save.coins = 1
	G.save.chars.clear()
	G.load_game()
	_check("save and load brings everything back", G.save.coins == 321 and G.save.chars.size() == 2 and G.save.cityLevel == 3 and G.me().name == "Annie")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.save_path))
	G.no_save = true
	refresh_all()

	_check("join codes turn back into the same address", Net.read_code(Net.ip_to_code("192.168.1.42") + "QZ") == ["192.168.1.42", "QZ"]
		and Net.read_code(Net.ip_to_code("10.0.12.7") + "AB") == ["10.0.12.7", "AB"] and Net.read_code("hello") == [] and Net.ip_to_code("192.168.1.42").length() == 4)

	await _flow_sports()
	await _flow_library()
	await _flow_clinic()
	await _flow_art()
	await _flow_architect()
	_flow_fresh()

	for id in ["trace_abc", "trace_shape", "shapes", "pattern", "sums", "words", "bank", "race", "spell", "teacher", "doctor", "mail", "chef", "cop", "fire", "dentist", "treats", "pethide", "dance", "balloons", "pairs", "icecream", "farm", "fish",
			"rhythm", "shelf", "mailsort", "healthy", "coinsort", "clue", "cavity", "chick", "ladder",
			"mole", "bowl", "pool", "hoops", "goal", "hockey", "kart", "hunt", "redlight", "hide", "architect"]:
		start_game(id)
		for k in 150:
			var p = Vector2(randf_range(40.0, 920.0), randf_range(90.0, 530.0))
			mini.game.down(p.x, p.y)
			mini.game.move(p.x + 10.0, p.y)
			mini.game.up()
			await get_tree().process_frame
			if mini.done:
				break
		var sc = mini.game.score
		if not mini.done:
			mini.finish()
		await _wait(0.1)
		_check("mini game '%s' ran (score %d)" % [id, sc], G.modal)
		await _click("Done")
	_check("ended back in the city", scene == "city" and not G.modal)

	ui.char_select(true)
	await _wait(0.1)
	await _click("Create")
	await _click("Hair")
	await _click("Surprise")
	ui.cr_name.text = "Zoe"
	await _click("✔ Done")
	_check("made a third character and switched to it", G.save.chars.size() == 3 and G.me().name == "Zoe" and scene == "city")
	print("FLOW DONE")
	get_tree().quit()

## The arcade's sports games and the park games, each played for a moment.
## The library: the what-comes-next game and the books to read.
func _flow_library() -> void:
	start_game("shelf")
	await _wait(0.1)
	var g = mini.game
	var oy = mini.position.y
	var seen = {}
	var scored = true
	var sound = true
	for k in 12:
		seen[g.kind] = true
		var full = g.row + g.want
		if g.kind == "num":
			for i in range(2, full.size()):
				sound = sound and full[i] - full[i - 1] == full[1] - full[0]
		else:
			# some repeat length of 2, 3 or 4 must explain the whole row
			var fits = false
			for u in [2, 3, 4]:
				var ok_u = true
				for i in range(u, full.size()):
					ok_u = ok_u and full[i] == full[i - u]
				fits = fits or ok_u
			sound = sound and fits
		for w in g.want.duplicate():
			var r = g.choice_rect(g.choices.find(w))
			await _click_at(Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5 + oy))
		scored = scored and g.score == k + 1
		g.lock = 0.01
		await _wait(0.1)
	_check("what comes next: every row follows a real pattern, as colors, shapes and numbers", sound and seen.size() == 3)
	_check("what comes next: tapping the right answers scores every round", scored)
	_check("what comes next: after a few right answers two are missing", g.want.size() == 2)
	var t0 = g.time
	var wi = 0
	for i in g.choices.size():
		if g.choices[i] != g.want[0]:
			wi = i
	var wr = g.choice_rect(wi)
	await _click_at(Vector2(wr.x + wr.w * 0.5, wr.y + wr.h * 0.5 + oy))
	_check("what comes next: a wrong tap costs time and no points", g.score == 12 and g.time < t0 - 2.5 and g.filled == 0)
	await _end_game()

	ui.place_menu(G.place("library"))
	await _wait(0.1)
	_check("the library offers both jobs and a Read a book button", _find_btn(ui.modal, "Read a book") != null
		and _find_btn(ui.modal, "what comes next") != null and _find_btn(ui.modal, "find the pairs") != null)
	await _click("Read a book")
	await _wait(0.1)
	var Books = load("res://scripts/books.gd")
	var all_books = Books.LIST.size() >= 12
	for bk in Books.LIST:
		all_books = all_books and _find_btn(ui.modal, bk.title) != null and bk.pages.size() >= 8
	_check("the shelf shows all %d books" % Books.LIST.size(), all_books)
	G.save.needs.fun = 40.0
	await _click("Three Little Pigs")
	await _wait(0.1)
	var pg = Books.find("pigs").pages
	ui.spoken = ""
	await _click("Read to me")
	await _wait(0.1)
	_check("Read to me reads the title and the first page aloud", ui.read_aloud and ui.spoken.begins_with("The Three Little Pigs.") and ui.spoken.ends_with(pg[0][1])
		and _find_btn(ui.modal, "Stop reading") != null)
	await _click("Next")
	await _wait(0.1)
	_check("with reading on, turning the page reads the new page", ui.spoken == pg[1][1])
	print("VOICE available=%s picked='%s' of %s" % [ui.tts_ok(), ui._pick_voice(), DisplayServer.tts_get_voices().map(func(vc): return vc.get("name", "")) if ui.tts_ok() else []])
	ui.spoken = ""
	await _click("Stop reading")
	await _wait(0.1)
	await _click("Back")
	await _wait(0.1)
	_check("Stop reading turns the voice off", not ui.read_aloud and ui.spoken == "" and _find_btn(ui.modal, "Read to me") != null)
	var pages = pg.size()
	for k in pages - 1:
		await _click("Next")
		await _wait(0.05)
	_check("a book can be read page by page to the last page", _find_btn(ui.modal, "The End") != null and _find_btn(ui.modal, "Next") == null)
	await _click("Back")
	await _wait(0.05)
	_check("Back turns to the page before", _find_btn(ui.modal, "Next") != null)
	await _click("Next")
	await _wait(0.05)
	await _click("The End")
	await _wait(0.1)
	_check("finishing a book marks it with a star and is fun", G.save.get("read", []) == ["pigs"] and G.need("fun") > 50.0
		and _find_btn(ui.modal, "⭐") != null and "Three Little Pigs" in _find_btn(ui.modal, "⭐").text)
	await _click("✖")

## The dentist and the doctor, each with a tray of tools.
## Test helper: an art class game with something already on the paper.
func _art_demo(kind: String):
	start_game("art_" + kind)
	var g = mini.game
	var o: Vector2 = g.o()
	if kind == "dots":
		for i in g.dots.size():
			g.down(o.x + g.dots[i].x, o.y + g.dots[i].y)
			g.up()
	var cols = [1, 3, 4, 6]
	for k in 4:
		g.col = cols[k]
		g.size = k % 3
		g.down(o.x + 70.0 + k * 30.0, o.y + 90.0 + k * 70.0)
		for q in 24:
			g.move(o.x + 70.0 + k * 30.0 + q * 10.0, o.y + 90.0 + k * 70.0 + sin(q * 0.6) * 30.0)
		g.up()
	return g

## Art class at school, and the scrapbook the pictures go into.
func _flow_art() -> void:
	var G5 = load("res://scripts/games5.gd")
	G.save["scrap"] = []
	if G.school_level() == "":
		G.save["schoolLevel"] = "easy"
	ui.place_menu(G.place("school"))
	await _wait(0.1)
	await _click("Art class")
	_check("school has an art class: paint, trace and dot to dot", _find_btn(ui.modal, "Paint") != null and _find_btn(ui.modal, "Trace") != null and _find_btn(ui.modal, "Dot to dot") != null)
	await _click("Paint")
	await _click("Start")
	await _wait(0.1)
	var g = mini.game
	var o: Vector2 = g.o()
	_check("painting: no clock, and an idea of what to paint", scene == "mini" and mini.gid == "art_paint" and g.no_timer and g.idea != "")
	g.down(o.x + 60.0, o.y + 60.0)
	for k in 20:
		g.move(o.x + 60.0 + k * 12.0, o.y + 60.0 + k * 8.0)
	g.up()
	var r = g.swatch(3)
	g.down(r.x + 10.0, r.y + 10.0)
	g.up()
	r = g.size_rect(2)
	g.down(r.x + 10.0, r.y + 10.0)
	g.up()
	g.down(o.x + 200.0, o.y + 300.0)
	g.move(o.x + 300.0, o.y + 320.0)
	g.up()
	_check("painting: a finger paints lines in the colour and brush that were picked", g.strokes.size() == 2 and g.strokes[0].p.size() > 10
		and g.strokes[1].c == g.COLS[3] and g.strokes[1].w == g.SIZES[2])
	r = g.tool_rect(0)
	g.down(r.x + 5.0, r.y + 5.0)
	var after_undo = g.strokes.size()
	r = g.tool_rect(2)
	g.down(r.x + 5.0, r.y + 5.0)
	var after_clear = g.strokes.size()
	r = g.tool_rect(0)
	g.down(r.x + 5.0, r.y + 5.0)
	_check("painting: Undo takes back a line, Clear empties the paper, and Undo brings it back", after_undo == 1 and after_clear == 0 and g.strokes.size() == 1)
	r = g.tool_rect(1)
	g.down(r.x + 5.0, r.y + 5.0)
	_check("painting: Fill colours the whole paper", g.fill == g.COLS[3])
	r = g.done_rect()
	g.down(r.x + 10.0, r.y + 10.0)
	await _wait(0.2)
	_check("finishing a picture asks whether to keep it", G.modal and _find_btn(ui.modal, "Keep it") != null and _find_btn(ui.modal, "Don't keep") != null)
	var idea0: String = g.idea
	await _click("Keep it")
	_check("keeping it puts the picture in the scrapbook", G.scrap().size() == 1 and G.scrap()[0].k == "paint" and G5.Easel.unpack(G.scrap()[0].s).size() == 1 and G.scrap()[0].f == g.COLS[3])
	await _click("Make another")
	await _wait(0.1)
	g = mini.game
	_check("the next painting comes with a different idea", scene == "mini" and g.idea != idea0 and g.strokes.is_empty())
	r = g.done_rect()
	g.down(r.x + 10.0, r.y + 10.0)
	await _wait(0.2)
	_check("an empty paper cannot be kept", G.modal and _find_btn(ui.modal, "Keep it") == null and G.scrap().size() == 1)
	await _click("Done")

	start_game("art_trace")
	await _wait(0.1)
	g = mini.game
	o = g.o()
	_check("tracing: a faint picture to go over (%s)" % g.pic.n, g.guide.size() > 40 and g.cover == 0.0)
	for line in [G5.Pics.closed(g.pic.out)] + g.pic.ex:
		g.down(o.x + line[0].x, o.y + line[0].y)
		for i in range(1, line.size()):
			for k in range(1, 11):
				var p = line[i - 1].lerp(line[i], k / 10.0)
				g.move(o.x + p.x, o.y + p.y)
		g.up()
	_check("tracing: going over the lines fills the meter (%d%%)" % int(g.cover * 100.0), g.cover > 0.9)
	r = g.done_rect()
	g.down(r.x + 10.0, r.y + 10.0)
	await _wait(0.2)
	_check("tracing: more of the lines traced means more stars (%d)" % g.score, g.score >= 6)
	await _click("Don't keep")
	_check("choosing not to keep leaves the scrapbook as it was", G.scrap().size() == 1 and _find_btn(ui.modal, "Done") != null)
	await _click("Done")

	start_game("art_dots")
	await _wait(0.1)
	g = mini.game
	o = g.o()
	g.down(o.x + g.dots[2].x, o.y + g.dots[2].y)
	g.move(o.x + g.dots[2].x + 3.0, o.y + g.dots[2].y)
	g.up()
	_check("dot to dot: the dots must be joined in order, starting at 1", g.dots.size() == g.pic.out.size() and g.at == 0 and g.strokes.is_empty())
	for i in g.dots.size():
		g.down(o.x + g.dots[i].x, o.y + g.dots[i].y)
		g.up()
	_check("dot to dot: joining every dot shows the picture (%s)" % g.pic.n, g.joined)
	g.down(o.x + 200.0, o.y + 200.0)
	g.move(o.x + 240.0, o.y + 230.0)
	g.up()
	_check("dot to dot: the finished picture can be coloured in", g.strokes.size() == 1)
	r = g.done_rect()
	g.down(r.x + 10.0, r.y + 10.0)
	await _wait(0.2)
	await _click("Keep it")
	_check("dot to dot: the kept page remembers which picture it was", G.scrap().size() == 2 and G.scrap()[1].k == "dots" and G.scrap()[1].pic == g.pic.n)
	await _click("Done")
	G5.Games.Bag.bags.erase("art_dots")
	var starts = {}
	for k in 12:
		var d = G5.make("art_dots")
		d.init()
		starts[d.pic.n] = true
	_check("dot to dot: a different picture each time (%d in 12 goes)" % starts.size(), starts.size() == 12)

	# the scrapbook holds 50 pages, and even 50 pages full of paint fit in the save
	var big = []
	for k in 28:
		var pts = PackedVector2Array()
		for q in 50:
			pts.append(Vector2(q * 8.0, k * 15.0))
		big.append({"c": "#ff6b6b", "w": 14, "p": pts})
	for k in 60:
		G.scrap_add({"k": "paint", "pic": "", "f": "", "s": G5.Easel.pack(big), "n": "Test %d" % k})
	var bytes = Marshalls.raw_to_base64(var_to_bytes(G.save)).length()
	_check("the scrapbook stops at 50 pages: the oldest make room (save is %d letters)" % bytes, G.scrap().size() == 50 and G.scrap()[0].n == "Test 10" and G.scrap()[49].n == "Test 59" and bytes < 300000)
	var back = G5.Easel.unpack(G.scrap()[0].s)
	_check("a kept picture comes back out as it was painted", back.size() == 28 and back[3].p.size() == 50 and back[3].p[10].distance_to(Vector2(80, 45)) < 2.5)
	ui.scrapbook()
	await _wait(0.1)
	_check("the scrapbook opens on the newest page", _find_btn(ui.modal, "Take out") != null and _find_btn(ui.modal, "▶").disabled and not _find_btn(ui.modal, "◀").disabled)
	await _click("◀")
	await _click("Take out")
	await _click("Take it out")
	_check("a page can be taken out", G.scrap().size() == 49 and G.scrap()[48].n == "Test 59" and G.scrap()[47].n == "Test 57")
	await _click("✖")
	G.save["scrap"] = []

## The architect builds a bridge and three travellers try it out.
func _flow_architect() -> void:
	ui.place_menu(G.place("jobs"))
	await _wait(0.1)
	await _click("Architect")
	await _click("Start")
	await _wait(0.1)
	var g = mini.game
	_check("architect: a bridge to build for three travellers, lightest first", scene == "mini" and mini.gid == "architect" and g.crew.size() == 3
		and g.WHO[g.crew[0]][2] < g.WHO[g.crew[1]][2] and g.WHO[g.crew[1]][2] < g.WHO[g.crew[2]][2])
	var heavy: int = g.WHO[g.crew[2]][2]
	_check("architect: there are enough parts to build it, but not many to spare (%d for weight %d)" % [g.budget, heavy], g.budget == g.cheapest(heavy) + 2 and g.left() == g.budget)
	var oy = mini.position.y
	# all wood: only the lightest can cross
	g.n = 2
	g.spans = [-1, -1]
	g.drop = [-1.0, -1.0]
	g.pillars = [false]
	g.rock = -1
	g.crew = [0, 3, 6]
	g.budget = 7
	var r = g.tool_rect(0)
	await _click_at(Vector2(r.x + 50.0, r.y + 30.0 + oy))
	for i in 2:
		r = g.span_rect(i)
		await _click_at(Vector2(r.x + r.w * 0.5, r.y + 30.0 + oy))
	_check("architect: tapping puts wood in, and each piece shows what it carries", g.spans == [0, 0] and g.strength(0) == 2 and g.left() == 5)
	r = g.tool_rect(3)
	await _click_at(Vector2(r.x + 50.0, r.y + 30.0 + oy))
	r = g.pillar_rect(0)
	await _click_at(Vector2(r.x + 32.0, r.y + 30.0 + oy))
	_check("architect: a pillar makes the pieces on both sides stronger", g.pillars[0] and g.strength(0) == 4 and g.strength(1) == 4 and g.left() == 4)
	r = g.test_rect()
	await _click_at(Vector2(r.x + 60.0, r.y + 30.0 + oy))
	var waited = 0.0
	while g.phase != "fall" and waited < 12.0 and g == mini.game:
		await _wait(0.1)
		waited += 0.1
	_check("architect: the walker and the cow cross, then the tractor is too heavy and a piece gives way", g.phase == "fall" and g.score == 2 and g.ti == 2 and (g.drop[0] >= 0.0 or g.drop[1] >= 0.0))
	waited = 0.0
	while g.job_n == 0 and waited < 5.0:
		await _wait(0.1)
		waited += 0.1
	_check("architect: then the next bridge starts", g.job_n == 1 and g.phase == "build" and g.spans.all(func(m): return m < 0))
	# built properly, everyone gets across
	var w: int = g.WHO[g.crew[2]][2]
	for i in g.n:
		g.spans[i] = 2
	for j in g.n - 1:
		g.pillars[j] = true
	g.budget = 99
	_check("architect: steel on pillars carries the heaviest traveller", range(g.n).all(func(i): return g.strength(i) >= w))
	r = g.test_rect()
	await _click_at(Vector2(r.x + 60.0, r.y + 30.0 + oy))
	waited = 0.0
	while g.phase != "cheer" and waited < 16.0:
		await _wait(0.1)
		waited += 0.1
	_check("architect: a strong bridge holds all three (score %d)" % g.score, g.phase == "cheer" and g.score == 5)
	# no parts left
	g.new_job()
	g.budget = 1
	g.tool = 2
	r = g.span_rect(0)
	g.down(r.x + 10.0, r.y + 30.0)
	_check("architect: a part that costs more than is left cannot be used", g.spans[0] == -1)
	var seen = {}
	for k in 30:
		g.job_n = k % 5
		g.new_job()
		seen["%d %s %d" % [g.n, str(g.crew), g.rock]] = true
		if g.cheapest(g.WHO[g.crew[2]][2]) > g.budget or g.budget > 40:
			seen["broken"] = true
	_check("architect: the bridges differ, and each can always be built (%d kinds in 30)" % seen.size(), seen.size() >= 20 and not seen.has("broken"))
	mini.finish()
	await _wait(0.2)
	await _click("Done")

## Games must not serve up the same thing again and again.
func _flow_fresh() -> void:
	var GS = load("res://scripts/games.gd")
	for key in ["words", "odd_clue"]:
		GS.Bag.bags.erase(key)
	var ok = true
	var last = -1
	var round_ = {}
	for k in 60:
		var i = GS.Bag.next("test_bag", 12)
		if i == last:
			ok = false
		last = i
		round_[i] = true
		if k % 12 == 11:
			if round_.size() != 12:
				ok = false
			round_ = {}
	_check("the mixing bag gives every item once before any comes back, and never the same twice running", ok)
	var w = GS.make("words")
	var words = {}
	for k in 30:
		w.gen()
		words[w.word] = true
	_check("spelling: 30 words in a row are all different", words.size() == 30)
	var q = GS.make("sums")
	var prev = ""
	ok = true
	for k in 80:
		q.gen()
		if q.q.prompt == prev:
			ok = false
		prev = q.q.prompt
	_check("sums: the same sum never comes twice in a row", ok)
	G.save["trace"] = {}
	var letters = []
	for k in 5:
		var tr = GS.make("trace_abc")
		tr.init()
		letters.append_array(tr.items)
	var uniq = {}
	for l in letters:
		uniq[l] = true
	_check("tracing: lessons are mixed up, and 5 lessons cover 25 different letters", uniq.size() == 25 and letters.slice(0, 5) != ["A", "B", "C", "D", "E"])
	var odd = {}
	var o = GS.make("clue")
	for k in 18:
		o.gen()
		var pair = [o.pics[o.odd], o.pics[(o.odd + 1) % o.pics.size()]]
		pair.sort()
		odd[str(pair)] = true
	_check("spot the clue: 18 rounds use 18 different pairs", odd.size() == 18)
	var a = GS.make("race")
	a.init()
	var b = GS.make("race")
	b.init()
	_check("race track: the cones, stars and rivals are laid out differently each race", str(a.objs) != str(b.objs))

func _flow_clinic() -> void:
	start_game("dentist")
	await _wait(0.1)
	var g = mini.game
	var oy = mini.position.y
	var kinds = {}
	var si = -1
	for i in 12:
		if g.teeth[i].d > 0.0:
			kinds[g.teeth[i].k] = true
			if g.teeth[i].k == "stain":
				si = i
	_check("dentist: a patient has stains, food and germs, so all three tools are needed", kinds.size() == 3 and g.left() >= 5)
	var r = g.rect(si)
	var p = Vector2(r.x + r.w * 0.5, r.y + r.h * 0.5)
	var tr = g.tool_rect(1)
	await _click_at(Vector2(tr.x + 80.0, tr.y + 40.0 + oy))
	g.down(p.x, p.y)
	await _wait(0.9)
	g.up()
	_check("dentist: tapping the tray picks a tool, and the wrong tool cleans nothing", g.tool == 1 and g.teeth[si].d == 1.0 and g.score == 0)
	tr = g.tool_rect(0)
	await _click_at(Vector2(tr.x + 80.0, tr.y + 40.0 + oy))
	g.down(p.x, p.y)
	await _wait(0.9)
	g.up()
	_check("dentist: the brush scrubs a stained tooth clean", g.tool == 0 and g.teeth[si].d == 0.0 and g.score == 1)
	for i in 12:
		if g.teeth[i].d > 0.0:
			g.tool = ["stain", "food", "germ"].find(g.teeth[i].k)
			var ri = g.rect(i)
			g.down(ri.x + ri.w * 0.5, ri.y + ri.h * 0.5)
			await _wait(0.8)
			g.up()
	var sc = g.score
	_check("dentist: water washes food away and the polisher clears germs (%d teeth cleaned)" % sc, g.left() == 0 and sc >= 5)
	await _wait(1.5)
	_check("dentist: when every tooth sparkles the next patient sits down", g.left() >= 5 and g.score == sc)
	await _end_game()

	start_game("doctor")
	await _wait(1.4)
	g = mini.game
	_check("doctor: a patient walks in and says what is wrong", g.phase == "wait" and g.ails.size() == 1)
	var need: int = g.ail().tool
	var t0 = g.time
	tr = g.tool_rect((need + 1) % 6)
	await _click_at(Vector2(tr.x + tr.w * 0.5, tr.y + 40.0 + oy))
	await _wait(1.3)
	_check("doctor: the wrong tool costs time and does not help", g.score == 0 and g.time < t0 - 3.5 and g.phase == "wait")
	tr = g.tool_rect(need)
	await _click_at(Vector2(tr.x + tr.w * 0.5, tr.y + 40.0 + oy))
	await _wait(0.6)
	var was_treating = g.phase == "treat"
	await _wait(1.2)
	_check("doctor: the right tool goes to work and the patient feels better", was_treating and g.score == 1 and (g.phase == "happy" or g.phase == "out"))
	await _wait(2.8)
	_check("doctor: then the next patient walks in", g.phase == "wait" and g.ails.size() >= 1)
	g.ails = [1, 2]
	for k in 2:
		tr = g.tool_rect(g.ail().tool)
		await _click_at(Vector2(tr.x + tr.w * 0.5, tr.y + 40.0 + oy))
		await _wait(1.7)
		if k == 0:
			_check("doctor: a patient with two problems keeps the bandage and asks for the next thing", g.bandaged and g.ails == [2] and g.phase == "wait")
	_check("doctor: fixing both sends the patient home happy", g.score == 3 and g.ails.is_empty())
	await _end_game()

func _flow_sports() -> void:
	var oy = mini.position.y
	ui.arcade()
	await _wait(0.1)
	var all_there = true
	for nm in ["Balloon", "Whack", "Bowling", "Billiards", "Basketball", "Soccer", "Air Hockey", "Mini Racers"]:
		all_there = all_there and _find_btn(ui.modal, nm) != null
	_check("the arcade offers eight games", all_there)
	await _click("✖")
	var pets = G.save.pets
	G.save.pets = []
	ui.place_menu(G.place("park"))
	await _wait(0.1)
	_check("the park needs no pet: scavenger hunt, red light and hide and seek are there", _find_btn(ui.modal, "Scavenger") != null
		and _find_btn(ui.modal, "Red light") != null and _find_btn(ui.modal, "Hide and seek") != null and _find_btn(ui.modal, "Treat") == null)
	G.save.pets = pets
	ui.place_menu(G.place("park"))
	await _wait(0.1)
	_check("with a pet, the park also offers the two pet games", _find_btn(ui.modal, "Treat") != null and _find_btn(ui.modal, "Pet hide") != null)
	await _click("✖")

	start_game("mole")
	await _wait(0.1)
	var g = mini.game
	oy = mini.position.y
	g.pop_up(4, "mole")
	g.holes[4].up = 1.0
	await _click_at(Vector2(g.hole(4).x, g.hole(4).y - 40.0 + oy))
	_check("mole: bonking a mole scores", g.score == 1 and g.holes[4].bonk > 0.0)
	g.pop_up(0, "bunny")
	g.holes[0].up = 1.0
	var t0 = g.time
	await _click_at(Vector2(g.hole(0).x, g.hole(0).y - 40.0 + oy))
	_check("mole: bonking the bunny costs time and no points", g.score == 1 and g.time < t0 - 1.5)
	await _end_game()

	start_game("bowl")
	await _wait(0.1)
	g = mini.game
	g.pt = 0.0
	await _click_at(Vector2(g.cx(), 300.0 + oy))
	_check("bowling: the first tap stops the ball and starts the aiming arrow", g.phase == "aim")
	g.by = 0.0
	g.pt = 0.0
	g.ang = 0.0
	await _click_at(Vector2(g.cx(), 300.0 + oy))
	_check("bowling: the second tap rolls the ball", g.phase == "roll" and g.lane.rolling)
	await _wait(4.0)
	_check("bowling: a straight ball down the middle knocks pins over (%d down)" % g.score, g.score >= 6 and g.phase != "roll")
	g.lane.rack([])
	g.lane.start(0.0, 0.26)
	while g.lane.rolling:
		g.lane.step(0.05)
	_check("bowling: a ball rolled far off to the side ends in the gutter and hits nothing", g.lane.gutter and g.lane.count_up() == 10)
	await _end_game()

	start_game("pool")
	await _wait(0.1)
	g = mini.game
	g.cue().p = Vector2(520, 210)
	g.balls[1].p = Vector2(600, 290)
	var o = g.org()
	var dn = InputEventMouseButton.new()
	dn.button_index = MOUSE_BUTTON_LEFT
	dn.pressed = true
	dn.position = Vector2(o.x + 560.0, o.y + 250.0 + oy)
	get_viewport().push_input(dn, true)
	var mv = InputEventMouseMotion.new()
	mv.position = Vector2(o.x + 600.0, o.y + 290.0 + oy)
	get_viewport().push_input(mv, true)
	await _wait(0.1)
	_check("billiards: dragging aims the white ball", g.aiming and g.aim.distance_to(Vector2(600, 290)) < 3.0)
	var up = dn.duplicate()
	up.pressed = false
	up.position = mv.position
	get_viewport().push_input(up, true)
	await _wait(2.5)
	_check("billiards: letting go shoots, and the ball it hits drops into the corner hole", g.score >= 1 and g.balls[1].inp and g.shots == 1)
	await _end_game()

	start_game("hoops")
	await _wait(0.1)
	g = mini.game
	g.m = g.g
	g.shoot()
	await _wait(1.1)
	_check("basketball: a shot from the green part of the bar goes in", g.score == 1)
	await _wait(0.6)
	g.m = clamp(g.g + 0.3, 0.0, 1.0) if g.g < 0.5 else g.g - 0.3
	g.shoot()
	await _wait(1.1)
	_check("basketball: a shot from outside the green misses", g.score == 1)
	await _end_game()

	start_game("goal")
	await _wait(0.1)
	g = mini.game
	g.kt = PI * 0.5     # the keeper is far to the right
	await _click_at(Vector2(g.cx() - 150.0, 220.0 + oy))
	await _wait(0.7)
	_check("soccer: a kick away from the keeper is a goal", g.score >= 1)
	await _wait(1.0)
	var sc = g.score
	g.kt = PI * 0.5
	await _click_at(Vector2(g.cx() + sin(g.kt) * 178.0, 240.0 + oy))
	await _wait(0.7)
	_check("soccer: a kick straight at the keeper is saved", g.score == sc)
	await _end_game()

	start_game("hockey")
	await _wait(0.1)
	g = mini.game
	g.pause = 0.0
	g.rink.pads[1] = Vector2(560, 40)
	g.rink.puck = Vector2(600, 170)
	g.rink.pv = Vector2(700, 0)
	await _wait(0.4)
	_check("air hockey: a puck into the robot's goal scores", g.score == 1 and g.robot == 0)
	g.pause = 0.0
	g.finger = Vector2(60, 40)
	g.rink.pads[0] = Vector2(60, 40)
	g.rink.puck = Vector2(40, 170)
	g.rink.pv = Vector2(-700, 0)
	await _wait(0.4)
	_check("air hockey: a puck into your own goal is a point for the robot", g.score == 1 and g.robot == 1)
	g.pause = 0.0
	g.rink.puck = Vector2(300, 100)
	g.rink.pv = Vector2(0, -500)
	g.finger = Vector2(200, 250)
	await _click_at(Vector2(g.org().x + 150.0, g.org().y + 200.0 + oy))
	await _wait(0.3)
	_check("air hockey: the pad follows the finger and the puck bounces off the wall", g.rink.pads[0].distance_to(Vector2(150, 200)) < 2.0 and g.rink.pv.y > 0.0)
	await _end_game()

	start_game("kart")
	await _wait(0.1)
	g = mini.game
	var x0 = g.car.p.x
	g.finger = Vector2(-150, 150)
	await _wait(2.6)
	_check("racing: the car drives towards the finger and its lap progress grows", g.car.p.x < x0 - 60.0 and g.car.prog > 0.2 and g.bots[0].prog > 0.1)
	g.car.p = Vector2(0, 0)
	g.car.sp = 250.0
	g.finger = Vector2(200, 0)
	await _wait(0.6)
	_check("racing: the grass in the middle is slow", g.car.sp < 130.0)
	g.car.prog = 3.0 * TAU - 0.01
	g.car.p = Vector2(30, 150)
	g.car.th = PI * 0.5 - 0.2
	g.finger = Vector2(-100, 150)
	await _wait(0.8)
	_check("racing: finishing 3 laps first wins (place %d)" % g.place, g.place == 1 and g.score == 6)
	await _end_game()

	start_game("hunt")
	await _wait(0.1)
	g = mini.game
	var it = g.items[g.want[0]]
	await _click_at(Vector2(g.cx() + it.x, it.y + oy))
	_check("scavenger hunt: tapping a thing on the card finds it", g.score == 1 and it.found)
	t0 = g.time
	it = g.items[5]
	await _click_at(Vector2(g.cx() + it.x, it.y + oy))
	_check("scavenger hunt: tapping something else costs time", g.score == 1 and g.time < t0 - 1.5 and not it.found)
	for k in [1, 2]:
		it = g.items[g.want[k]]
		await _click_at(Vector2(g.cx() + it.x, it.y + oy))
	await _wait(1.1)
	_check("scavenger hunt: finding all three brings a new card", g.score == 3 and not g.items[g.want[0]].found)
	await _end_game()

	start_game("redlight")
	await _wait(0.1)
	g = mini.game
	g.set_light("green")
	g.lt = 9.0
	g.down(300.0, 300.0)
	await _wait(0.5)
	_check("red light: holding down on green runs forward", g.pos > 0.08)
	g.up()
	var p0 = g.pos
	g.set_light("red")
	g.lt = 9.0
	await _wait(0.6)
	_check("red light: standing still on red is safe", g.pos == p0 and g.caught == 0.0)
	g.down(300.0, 300.0)
	await _wait(0.15)
	_check("red light: running on red sends you back to the start", g.pos == 0.0 and g.caught > 0.0)
	g.set_light("green")
	g.lt = 9.0
	g.caught = 0.0
	g.pos = 0.97
	g.down(300.0, 300.0)
	await _wait(0.3)
	_check("red light: reaching the finish line scores", g.score == 1)
	g.up()
	await _end_game()

	start_game("hide")
	await _wait(0.1)
	g = mini.game
	var sp = g.spot_pos(g.who[0].spot)
	await _click_at(Vector2(sp.x, sp.y - 60.0 + oy))
	_check("park hide and seek: tapping a friend's hiding place finds them", g.score == 1 and g.who[0].found)
	var empty = -1
	for k in g.SPOTS.size():
		if g.hider_at(k) < 0:
			empty = k
	t0 = g.time
	sp = g.spot_pos(empty)
	await _click_at(Vector2(sp.x, sp.y - 60.0 + oy))
	_check("park hide and seek: an empty hiding place costs time", g.score == 1 and g.time < t0 - 2.5)
	g.next_peek = 0.01
	await _wait(0.2)
	_check("park hide and seek: a friend who is still hiding peeks out", g.peek >= 1)
	await _end_game()

func _end_game() -> void:
	mini.finish()
	await _wait(0.2)
	await _click("Done")

func _demo_save() -> void:
	G.no_save = true
	G.save = G.new_save()
	seed(4)
	var c = G.random_char()
	c.name = "Annie"
	c.hat = "bow"
	G.save.chars.append(c)
	var c2 = G.random_char()
	c2.name = "Max"
	G.save.chars.append(c2)
	G.save["seenHelp"] = true
	G.save.pets.append({"type": "dog", "name": "Biscuit", "color": "#c98f5a", "acc": "collar", "happy": 60})
	G.save.coins = 480
	for id in ["sofa", "tv", "plant", "picture", "rug", "bookshelf", "clock"]:
		G.save.furn[id] = true
	G.save.home.items = [{"id": "rug", "x": 520.0}, {"id": "bed", "x": 300.0}, {"id": "lamp", "x": 420.0}, {"id": "sofa", "x": 560.0},
		{"id": "tv", "x": 760.0}, {"id": "picture", "x": 520.0}, {"id": "clock", "x": 700.0}, {"id": "plant", "x": 860.0}]

## A contact sheet of every hairstyle, hat, accessory, pet and furniture item, for checking the art.
func _draw_looks(ci: CanvasItem) -> void:
	const Art = preload("res://scripts/art.gd")
	ci.draw_rect(Rect2(0, 0, 2000, 2000), Color("#eef2f6"))
	var base = G.save.chars[0].duplicate()
	base.hat = "none"
	base.glasses = "none"
	base.hair = "short"
	var x = 40.0
	var y = 96.0
	var rows = [["hair", G.OPT.hair], ["hat", G.OPT.hat], ["glasses", G.OPT.glasses], ["acc", G.OPT.acc], ["top", G.OPT.top], ["bottom", G.OPT.bottom], ["eyes", G.OPT.eyes], ["mouth", G.OPT.mouth], ["face", G.OPT.face]]
	if looks_page == 2:
		rows = []
		y = 0.0
		x = 50.0
		for id in G.FURN:
			Art.draw_furn(ci, id, Art.xf(x, 200.0 if G.FURN[id].layer != 1 else 330.0, 0.5))
			x += 44.0 + G.FURN[id].w * 0.25
		x = 40.0
		y = 220.0
	for r in rows:
		for v in r[1]:
			var c = base.duplicate()
			c[r[0]] = v
			Art.draw_char(ci, c, Art.xf(x, y, 0.5))
			x += 58.0
			if x > 930.0:
				x = 40.0
				y += 100.0
	x = 40.0
	y += 96.0
	for t in G.PET_TYPES:
		for a in [["none", false], ["crown", true], ["cape", false], ["glasses", false], ["bandana", false], ["flower", false]]:
			Art.draw_pet(ci, {"type": t, "color": G.PET_TYPES[t].color, "acc": a[0], "spots": a[1]}, Art.xf(x, y, 0.62))
			x += 46.0
			if x > 930.0:
				x = 40.0
				y += 60.0

func _shot(name: String) -> void:
	_demo_save()
	var wait := 0.6
	match name:
		"title":
			pass
		"city":
			start_city()
			city.px = 620.0
			city.talk(city.npcs[0])
		"night":
			start_city()
			G.save.clock = 22.0 * 60.0
			city.px = 1500.0
		"dusk":
			start_city()
			G.save.clock = 19.2 * 60.0
			city.px = 2300.0
		"uptown":
			G.save.cityLevel = 2
			start_city()
			city.px = G.place("police").x - 100.0
		"gate":
			start_city()
			city.px = G.gate_x - 110.0
		"home":
			start_city()
			go("home")
		"decorate":
			start_city()
			go("home")
			home.set_edit(true)
		"chars":
			ui.char_select(false)
		"creator":
			ui.creator(-1, start_city)
		"creator2":
			ui.creator(-1, start_city)
			ui.cr_tab = "Extras"
			ui._cr_opts()
		"seaside":
			G.save.cityLevel = 3
			start_city()
			city.px = G.place("beach").x - 40.0
		"farm":
			G.save.cityLevel = 3
			start_city()
			city.px = G.place("farm").x + 150.0
		"street2":
			start_city()
			city.px = G.place("library").x - 120.0
		"street3":
			start_city()
			city.px = G.place("house2").x
		"visit":
			start_city()
			_visit = G.NEIGHBORS["mimi"]
			_visit_place = "house1"
			go("home")
			home.talk_host()
		"visit2":
			start_city()
			_visit = G.NEIGHBORS["otto"]
			_visit_place = "house2"
			go("home")
			home.px = 700.0
		"help":
			start_city()
			ui.help()
		"goals":
			start_city()
			G.event("talk")
			ui.goals_screen()
		"needsinfo":
			start_city()
			G.save.needs = {"food": 20.0, "sleep": 45.0, "fun": 90.0}
			ui.needs_info()
		"ribbon", "ribbon_cut":
			start_city()
			G.save.coins = 5000
			city.px = G.gate_x - 150.0
			unlock_district(2)
			wait = 4.0 if name == "ribbon" else 6.6
			if name == "ribbon_cut":
				get_tree().create_timer(4.6).timeout.connect(city.cut_ribbon)
		"unlock":
			start_city()
			ui.unlock_city(2)
		"clothes2":
			start_city()
			ui.clothes_shop("acc")
		"clothes3":
			start_city()
			ui.clothes_shop("glasses")
		"creator3":
			ui.creator(-1, start_city)
			ui.cr_tab = "Hair"
			ui._cr_opts()
		"creator4":
			ui.creator(-1, start_city)
			ui.cr_tab = "Face"
			ui._cr_opts()
		"creator5":
			ui.creator(-1, start_city)
			ui.cr_tab = "Clothes"
			ui._cr_opts()
		"looks", "looks2":
			looks_page = 2 if name == "looks2" else 1
			start_city()
			ui.close()
			city.visible = false
			ui.set_mode("menu")
			var board = preload("res://scripts/canvas.gd").new()
			board.fn = _draw_looks
			add_child(board)
		"mall":
			start_city()
			go("mall")
			mall.px = 620.0
		"mall2":
			start_city()
			go("mall")
			mall.px = 1700.0
		"map":
			start_city()
			ui.map_screen()
		"jobs":
			start_city()
			ui.place_menu(G.place("jobs"))
		"dance":
			start_city()
			G.save.clock = 23.0 * 60.0
			city.px = G.place("dance").x - 60.0
			for n in city.npcs:
				n.x = city.dance_x + randf_range(-150.0, 150.0)
				n.target = n.x
				n.wait = 9.0
			wait = 1.0
		"hungry":
			start_city()
			G.save.needs = {"food": 12.0, "sleep": 40.0, "fun": 70.0}
			city.px = G.place("mall").x
		"vend":
			start_city()
			go("mall")
			ui.vending()
		"clothes":
			start_city()
			ui.clothes_shop()
		"store":
			start_city()
			ui.home_store("furn")
		"homes":
			start_city()
			ui.home_store("homes")
		"adopt":
			start_city()
			ui.pet_shop("adopt")
		"mypets":
			start_city()
			ui.pet_shop("mine")
		"dent0", "dent1", "dent2":
			start_city()
			start_game("dentist")
			var dg = mini.game
			dg.tool = int(name.substr(4))
			for i in 12:
				if dg.teeth[i].d > 0.0 and dg.teeth[i].k == dg.TOOLS[dg.tool][2]:
					var dr = dg.rect(i)
					dg.teeth[i].d = 2.2
					dg.down(dr.x + dr.w * 0.5, dr.y + dr.h * 0.5)
					break
			wait = 2.6
		"doc0", "doc1", "doc2", "doc3", "doc4", "doc5", "doc_two", "doc_happy":
			start_city()
			start_game("doctor")
			var og = mini.game
			og.px = og.home_x()
			if name == "doc_two":
				og.ails = [2, 1]
				og.phase = "wait"
			elif name == "doc_happy":
				og.ails = []
				og.bandaged = true
				og.phase = "happy"
				og.ft = -9.0
			else:
				og.ails = [int(name.substr(3))]
				og.picked = og.ail().tool
				og.phase = "treat"
				og.ft = -2.1
			wait = 2.6
		"art_menu":
			start_city()
			ui.art_menu()
		"art_paint", "art_dots2":
			start_city()
			_art_demo("paint" if name == "art_paint" else "dots")
			wait = 2.0
		"art_trace":
			start_city()
			start_game("art_trace")
			var tg = mini.game
			var tl = load("res://scripts/games5.gd").Pics.closed(tg.pic.out)
			tg.down(tg.o().x + tl[0].x, tg.o().y + tl[0].y)
			for i in range(1, tl.size() / 2 + 1):
				for k in range(1, 11):
					var tp = tl[i - 1].lerp(tl[i], k / 10.0)
					tg.move(tg.o().x + tp.x, tg.o().y + tp.y)
			tg.up()
			wait = 2.0
		"art_dots":
			start_city()
			start_game("art_dots")
			var dg2 = mini.game
			for i in 5:
				dg2.down(dg2.o().x + dg2.dots[i].x, dg2.o().y + dg2.dots[i].y)
			dg2.move(dg2.o().x + 216.0, dg2.o().y + 216.0)
			wait = 2.0
		"art_done":
			start_city()
			_art_demo("dots")._finish()
			wait = 1.5
		"scrapbook", "scrapbook0":
			start_city()
			if name == "scrapbook":
				for kind in ["paint", "dots", "paint"]:
					G.scrap_add(_art_demo(kind).page())
				mini.done = true
			go("home")
			ui.scrapbook()
		"architect", "arch_test", "arch_fall":
			start_city()
			start_game("architect")
			var ag = mini.game
			if name != "architect":
				ag.n = 4
				ag.spans = [2, 1, 0, 2] if name == "arch_test" else [0, 1, 1, 0]
				ag.drop = [-1.0, -1.0, -1.0, -1.0]
				ag.pillars = [true, true, false]
				ag.rock = 1
				ag.crew = [0, 3, 4] if name == "arch_test" else [5, 6, 7]
				ag.budget = 14
				ag.phase = "test"
				ag._send()
			wait = 2.6 if name != "arch_fall" else 2.0
		"coins":
			start_city()
			ui.coin_shop()
		"school":
			start_city()
			ui.place_menu(G.place("school"))
		"school2", "school3":
			start_city()
			G.save["schoolLevel"] = "easy" if name == "school2" else "hard"
			ui.place_menu(G.place("school"))
		"track":
			start_city()
			city.px = G.place("track").x + 40.0
		"bank":
			start_city()
			city.px = G.place("bank").x
		"bug":
			start_city()
			G.save["bug"] = {"day": G.save.day, "x": G.lamps[1] + 36.0, "y": G.GY - 50.0, "found": false}
			city.px = G.lamps[1] - 120.0
		"bug2":
			start_city()
			var sb = G.place("school")
			G.save["bug"] = {"day": G.save.day, "x": sb.x - 135.0, "y": G.GY - sb.h + 86.0, "found": false}
			city.px = sb.x
		"friends":
			start_city()
			Net.server = "my-pc.example.net"
			ui.friends_screen()
		"title2":
			ui.prof_test = true
			go("title")
			ui.title_screen()
		"title3":
			ui.prof_test = true
			Prof.who = "ANNIE"
			go("title")
			ui.title_screen()
		"profile":
			go("title")
			ui._prof_keep = ["ANNIE", "12"]
			ui.profile_screen()
		"profile2":
			go("title")
			ui.prof_new = false
			Prof.msg = Prof.WHY["wrong"]
			ui._prof_keep = ["ANNIE", "1234"]
			ui.profile_screen()
		"hide_peek":
			start_city()
			start_game("hide")
			mini.game.who[0].spot = 1
			mini.game.who[1].spot = 2
			mini.game.who[2].spot = 4
			mini.game.who[1].found = true
			mini.game.peek = 0
			mini.game.peek_t = 0.75
			wait = 0.35
		"hide_peek2":
			start_city()
			start_game("hide")
			mini.game.who[0].spot = 0
			mini.game.who[1].spot = 3
			mini.game.who[2].spot = 6
			mini.game.peek = 0
			mini.game.peek_t = 0.75
			wait = 0.35
		"menu_arcade":
			start_city()
			ui.arcade()
		"menu_library":
			start_city()
			ui.place_menu(G.place("library"))
		"books":
			start_city()
			G.save["read"] = ["peter", "hare"]
			ui.book_list()
		"book_page", "book_page2", "book_end":
			start_city()
			ui.book_page(2 if name == "book_page2" else 0, {"book_page": 4, "book_page2": 0, "book_end": 9}[name])
		"shelf2", "shelf3":
			start_city()
			start_game("shelf")
			mini.game.score = 7
			mini.game.order = ["num"] if name == "shelf2" else ["shape"]
			mini.game.new_round()
			wait = 2.6
		"menu_park":
			start_city()
			ui.place_menu(G.place("park"))
		"p_ttt", "p_c4", "p_rps", "p_rps2", "p_hide", "p_hide2", "p_hide3", "party_inv", "friends4", "p_bowl", "p_hockey", "p_goal", "p_kart":
			# play-together games, with a pretend friend called Max
			start_city()
			Net.friends[7] = {"char": G.save.chars[1], "name": "Max", "x": 860.0, "face": -1.0, "walking": false, "scene": "city", "emote": "", "emote_t": 0.0}
			Net.friends[8] = {"char": G.random_char(), "name": "Zoe", "x": 900.0, "face": -1.0, "walking": false, "scene": "city", "emote": "", "emote_t": 0.0}
			Net.online = true
			Net.hosting = true
			Net.mode = "lan"
			Net.code = "ABCDEF"
			var me_id = Net.my_id()
			if name == "friends4":
				ui.friends_screen()
			elif name == "party_inv":
				Party.sess = {"g": "p_hide", "n": 1, "host": 7, "players": []}
				Party.phase = "invited"
				ui.party_invited()
			else:
				var gid = name.trim_suffix("2").trim_suffix("3")
				Party.sess = {"g": gid, "n": 1, "host": me_id, "players": [me_id, 7, 8] if gid == "p_hide" else [me_id, 7]}
				Party.phase = "playing"
				start_game(gid)
				var pg = mini.game
				match name:
					"p_ttt":
						pg.s.b = [1, 2, 0, 0, 1, 2, 0, 0, 0]
					"p_c4":
						for k in [35, 36, 37, 29]:
							pg.s.b[k] = 1
						for k in [38, 39, 30, 28]:
							pg.s.b[k] = 2
						pg.s.turn = 1
					"p_rps2":
						pg.s.show = [0, 2]
						pg.s.picked = [1, 1]
						pg.s.ph = "show"
						pg.s.last = 0
						pg.s.score = [1, 0]
						pg.show_t = 99.0
					"p_hide":
						pg.s.seeker = 7
						pg.s.t = 11.0
						for sl in pg.s.slots:
							sl.k = ""
						pg.s.slots[0].k = "bookshelf"
						pg.s.slots[3].k = "fridge"
						pg.s.slots[5].k = "tv"
						pg.s.slots[8].k = "plant"
						pg.s.slots[6] = {"k": "toybox", "p": me_id, "f": false, "c": false}
					"p_hide2", "p_hide3":
						pg.s.seeker = me_id
						for sl in pg.s.slots:
							sl.k = ""
						pg.s.slots[0].k = "bookshelf"
						pg.s.slots[3] = {"k": "fridge", "p": 0, "f": false, "c": true}
						pg.s.slots[5].k = "tv"
						pg.s.slots[8].k = "plant"
						pg.s.slots[6] = {"k": "toybox", "p": 7, "f": true, "c": false}
						pg.s.slots[2] = {"k": "lamp", "p": 8, "f": false, "c": false}
						pg.s.slots[1].k = "fishtank"
						if name == "p_hide2":
							pg.s.ph = "seek"
							pg.s.t = 38.0
							pg.shake[2] = 99.0
						else:
							pg.s.t = 9.0
				wait = 1.0
		"friendsweb":
			start_city()
			ui.web_test = true
			ui.friends_screen()
		"friends3":
			start_city()
			Net.mode = "net"
			Net.code = "K7MPQ2X"
			Net.hosting = true
			Net.online = true
			ui.friends_screen()
		"friends2":
			start_city()
			Net.host()
			ui.friends_screen()
		"pal":
			start_city()
			city.px = 700.0
			var pc = G.save.chars[1]
			Net.friends[7] = {"char": pc, "name": "Max", "x": 860.0, "face": -1.0, "walking": false, "scene": "city", "emote": "👋", "emote_t": 9.0}
			Net.online = true
			Net.send_emote("😀")
			Net.my_emote_t = 9.0
		"intro":
			start_city()
			ui.game_intro("fire")
		"intro_teacher":
			start_city()
			ui.game_intro("teacher")
		"intro_rhythm":
			start_city()
			ui.game_intro("rhythm")
		"jobpick":
			start_city()
			ui.job_pick("🩺 Doctor", "doctor")
		"menu_dance":
			start_city()
			G.save.clock = 22.0 * 60.0
			ui.place_menu(G.place("dance"))
		"teacher_hard":
			start_city()
			G.set_level("teacher", 2)
			start_game("teacher")
			wait = 1.0
		"rhythm_hard":
			start_city()
			G.set_level("rhythm", 2)
			start_game("rhythm")
			wait = 3.4
		"left":
			start_city()
			city.px = 70.0
		_:
			if name.begins_with("game_"):
				start_city()
				start_game(name.substr(5))
				wait = 2.6
			elif name.begins_with("result_"):
				start_city()
				start_game(name.substr(7))
				mini.game.score = 7
				mini.finish()
	await get_tree().create_timer(wait).timeout
	if OS.has_feature("web"):
		print("shot ready: ", name)   # the browser's own screenshot takes the picture
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots"))
	var img = get_viewport().get_texture().get_image()
	var tag = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="):
			tag = "_" + a.substr(6)
	img.save_png(ProjectSettings.globalize_path("res://shots/%s%s.png" % [name, tag]))
	print("shot saved: ", name)
	get_tree().quit()

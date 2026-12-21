extends Node
## The root of the game: owns the city, the home, the mini-game runner and the menus,
## and switches between them.

const City = preload("res://scripts/world/city.gd")
const Home = preload("res://scripts/world/home.gd")
const Mini = preload("res://scripts/minigames/mini.gd")
const Mall = preload("res://scripts/world/mall.gd")
const UI = preload("res://scripts/ui/ui.gd")
const KitchenMenu = preload("res://scripts/ui/kitchen_menu.gd")
const CharacterTray = preload("res://scripts/ui/character_tray.gd")
const PetGrooming = preload("res://scripts/ui/pet_grooming.gd")
const TownShops = preload("res://scripts/ui/town_shops.gd")
const TownStudio = preload("res://scripts/ui/town_studio.gd")
const TownOutdoors = preload("res://scripts/ui/town_outdoors.gd")
const WebHost = preload("res://scripts/online/webhost.gd")

var city
var home
var mall
var warned := {}       # which "I'm hungry" style messages were already shown
var _visit = null      # neighbor to visit the next time the home scene opens
var _visit_place := "home"
var mini
var ui
var scene := "title"   # title | city | home | mini
var prev := "city"
var tick := 0.0
var save_t := 0.0
var _quitting := false
var _web_hide_callback
var _web_update_callback
var _web_reloading := false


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
			var isolated := OS.get_cmdline_user_args().has("--isolated-profiles")
			if isolated:
				folder = ProjectSettings.globalize_path("user://empty_web")
				pdir = ProjectSettings.globalize_path("user://release_profiles")
			if Net.serve(port + 10) and web.start(port, port + 10, folder, pdir, "127.0.0.1" if isolated else "*"):
				print("Bloomville online server is running on port %d. Close this window to stop it." % port)
				if isolated:
					return
				if FileAccess.file_exists(folder.path_join("index.html")):
					web.warm_up()
					print("Browser version: http://localhost:%d" % port)
				else:
					print("(No browser version found in build/web. Run export_web.bat to make it.)")
			else:
				print("Could not start the server on port %d. Is it already running?" % port)
				get_tree().quit(1)
			return
	if not OS.has_feature("web"):
		get_tree().set_auto_accept_quit(false)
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
	if OS.has_feature("web"):
		var window = JavaScriptBridge.get_interface("window")
		if JavaScriptBridge.eval("typeof window.bloomvilleMeasureFrame === 'function'"):
			RenderingServer.frame_post_draw.connect(func(): window.bloomvilleMeasureFrame())
		_web_hide_callback = JavaScriptBridge.create_callback(_web_hidden)
		window.addEventListener("pagehide", _web_hide_callback)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _web_hide_callback)
		_web_update_callback = JavaScriptBridge.create_callback(_web_save_for_update)
		window.addEventListener("bloomville-before-update", _web_update_callback)
	_run_tests()


func _process(dt: float) -> void:
	if not G.modal and (scene == "city" or scene == "home" or scene == "mall") and mall.intro_step == Mall.Intro.NONE:
		var mins = dt * 1440.0 / G.DAY_SECONDS
		G.save.clock += mins
		if G.save.clock >= 1440.0:
			G.save.clock -= 1440.0
			G.save.day += 1
		if not G.is_relaxed():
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
		_update_music()
		# a new caterpillar comes out every in-game day
		if (scene == "city" or scene == "home" or scene == "mall") and not G.modal and mall.intro_step == Mall.Intro.NONE and G.ensure_bug():
			G.say("🐛 A new caterpillar is hiding in town today! Can you find it?")
			Snd.sfx("pop")
		G.changed.emit()
	save_t += dt
	if save_t > 10.0:
		save_t = 0.0
		if scene != "title":
			G.save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		G.move = 0
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not OS.has_feature("web"):
		quit_game()
	elif ui != null and scene != "title" and not _web_reloading and what == NOTIFICATION_APPLICATION_PAUSED:
		G.save_game()
		Prof.push()


func _web_hidden(args: Array) -> void:
	if not _web_reloading and scene != "title" and (args[0].type == "pagehide" or JavaScriptBridge.get_interface("document").hidden):
		G.move = 0
		G.save_game()


func _web_save_for_update(args: Array) -> void:
	var result = args[0].detail
	if Prof.busy or Prof.switching:
		result.error = "Profile sync is finishing. Try the update again in a moment."
		return
	if scene != "title":
		if G.browser_save_changed():
			result.error = "Another Bloomville tab saved newer progress. Update from that tab."
			return
		if not G.save_game(true, false, true):
			result.error = "Bloomville couldn't save. Your game is still open."
			return
	_web_reloading = true
	G.move = 0
	result.error = ""


func quit_game(code := 0) -> void:
	if _quitting:
		return
	_quitting = true
	set_process(false)
	if ui != null and scene != "title":
		G.save_game()
		Prof.push()
	await Snd.stop_for_exit()
	get_tree().quit(code)


func go(s: String, fresh := true) -> void:
	if scene == "home":
		home.cancel_fetch()
	if scene == "mall" and s not in ["mall", "mini"]:
		mall.finish_intro()
	scene = s
	city.end_ceremony(false)
	city.player.reset_jump()
	city.visible = s == "title" or s == "city"
	city.set_process(city.visible)
	city.title_mode = s == "title"
	if s != "city":
		city.easter_eggs.reset()
	home.visible = s == "home"
	home.set_process(home.visible)
	mall.visible = s == "mall"
	mall.set_process(mall.visible)
	mini.visible = s == "mini"
	mini.set_process(mini.visible)
	G.move = 0
	city.near = null
	if s == "title":
		city.target = null
		city.enter = null
	ui.set_actions("", [])
	ui.show_tray(false)
	ui.set_mode("menu" if s == "title" else s)
	if s == "city":
		city.refresh_all()
		G.remember_character_place(G.save.active, "city")
	elif s == "home":
		home.enter(_visit, _visit_place if _visit != null else G.home_address(G.save.home.type))
		if _visit == null:
			G.remember_character_place(G.save.active, "home")
		_visit = null
		_visit_place = "home"
	elif s == "mall":
		mall.enter(fresh)
	_update_music()
	G.changed.emit()


func _update_music() -> void:
	var district := 1
	if scene == "city":
		for gate in G.gates:
			if city.px >= gate.x:
				district = gate.lvl
	var address: String = home.place_id if scene == "home" else "home"
	var outside := ""
	if scene == "city" and ui._screen == "" and city.near != null and city.near.get("id","") in ["park","beach"]:
		outside = city.near.id
	Snd.update_music(scene, district, mini.gid, ui._screen, address, outside)


## Call after the character, pet, home or city level changes, wherever the player is.
func refresh_all() -> void:
	city.refresh_all()
	mall.refresh_all()
	home.refresh_player()


# ------------------------------------------------------------------ flow

func play() -> void:
	if Prof.blocks_play():
		return
	if G.save.chars.is_empty():
		# The creator saves before its completion callback, so the choice survives a reload.
		G.save["mall_intro_pending"] = true
		ui.creator(-1, _offer_mall_intro, ui.title_screen)
	elif G.save.get("mall_intro_pending", false) == true:
		_offer_mall_intro()
	else:
		ui.char_select(false)


func _offer_mall_intro() -> void:
	ui.mall_tutorial_choice(_start_mall_intro, _skip_mall_intro)


func _start_mall_intro() -> void:
	ui.close()
	go("mall")
	mall.start_intro()


func _skip_mall_intro() -> void:
	G.save.erase("mall_intro_pending")
	start_city()
	G.save_game()


func start_city() -> void:
	ui.close()
	city.px = clampf(city.px, 60.0, G.max_x())
	city.pet_x = city.px - 70.0
	go("city")


func select_character(in_town: bool) -> void:
	if in_town:
		refresh_all()
		ui.close()
	else:
		start_city()


func return_to_title() -> void:
	if not G.save_game():
		return
	Prof.push()
	if Net.online or Net.joining:
		Net.leave()
	warned.clear()
	go("title")
	ui.title_screen()


func open_place(b: Dictionary) -> void:
	if G.place_locked(b):
		return
	if b.has("property"):
		if G.owns_home(b.property):
			visit_home(b.property)
		else:
			ui.home_offer(b.property)
		return
	if b.has("house"):
		# a neighbor's house
		ui.fade(func():
			_visit = G.NEIGHBORS[b.house]
			_visit_place = b.id
			go("home"))
		return
	match b.id:
		"home":
			var id: String = G.save.home.type
			visit_home(id if G.home_address(id) == "home" else "apartment")
		"mall":
			ui.fade(func(): go("mall"))
		"park":
			TownOutdoors.playground(ui)
		"bakery","grocery","salon","daycare":
			TownShops.enter(ui,b.id)
		"studio":
			TownStudio.open(ui)
		"greenhouse":
			TownOutdoors.greenhouse(ui)
		"kite_meadow":
			TownOutdoors.kite_meadow(ui)
		"star_lookout":
			TownOutdoors.star_lookout(ui)
		_:
			ui.place_menu(b)


func visit_home(id: String) -> void:
	if not G.owns_home(id) or G.place_locked(G.place(G.home_address(id))):
		return
	ui.close()
	ui.fade(func():
		if not G.select_home(id):
			return
		go("home")
		G.save_game())


func leave_mall() -> void:
	ui.fade(func():
		go("city")
		city.px = G.place("mall").x
		city.pet_x = city.px - 70.0)


func eat_meal() -> bool:
	if G.need("food") > 95.0:
		G.say("You're too full to eat right now!")
		return false
	if not G.spend(G.MEAL_COST): return false
	G.need_add("food", 100.0)
	G.need_add("fun", 5.0)
	G.event("eat")
	G.save_game()
	G.say("Yum! That was delicious. 😋")
	return true


func buy_snack(item: Array) -> bool:
	if G.need("food") > 95.0 and item[3] == 0:
		G.say("You're too full to eat right now!")
		return false
	if G.spend(item[1]):
		G.need_add("food", item[2])
		G.need_add("fun", item[3])
		G.event("eat")
		G.save_game()
		G.say("Yum! %s" % item[0])
		return true
	return false


func leave_home() -> void:
	var back = home.place_id
	ui.fade(func():
		go("city")
		city.px = G.place(back).x
		city.pet_x = city.px - 70.0)


func travel(b: Dictionary, enter := false) -> void:
	if scene == "mini" or scene == "title":
		return
	if b.has("lvl") and G.place_locked(b):
		return
	# Home, properties, neighbors and the mall already have an entry transition.
	if enter and (b.id in ["home", "mall"] or b.has("house") or (b.has("property") and G.owns_home(b.property))):
		city.px = b.x
		city.target = null
		city.enter = null
		open_place(b)
		return
	ui.fade(func():
		city.end_ceremony(false)
		city.easter_eggs.reset()
		if scene != "city":
			go("city")
		city.px = b.x
		city.player.reset_jump()
		city.pet_x = b.x - 70.0
		city.target = null
		city.enter = null
		_update_music()
		if enter:
			open_place(b))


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
	if not G.DISTRICTS.has(lvl) or lvl != G.save.cityLevel + 1:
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
	Snd.sfx("party_start" if id.begins_with("p_") else "game_start")


func game_finished(id: String, game, coins: int) -> void:
	G.record_game_stars(id, game.score)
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
	if id in ["mechanic","carwash"] and game.drive:
		go("city",false)
		G.say("Tap your car to park it." if G.save.adventures.driving else "Car parked!")
		return
	if id.begins_with("p_"):
		Snd.sfx("party_complete")
	elif game.art or game.score > 0:
		Snd.sfx("game_complete")
	else:
		Snd.sfx("game_try")
	if game.art:
		ui.art_done(id, game, coins)   # art class ends by asking about the scrapbook
		return
	ui.result(id, game, coins, bonus)


func leave_game() -> void:
	var studio: bool = prev=="city" and scene=="mini" and mini.gid in ["drums","keys","guitar","paint_mix"]
	ui.close()
	go(prev, false)
	if studio: TownStudio.open(ui)


# ----------------------------------------------------------------- testing
# The tests live in scripts/tests/. They are only loaded when the game is started with a
# test switch, for example:  godot --path . -- --flow   (the README lists them all).

const TESTS := {"--motiontest": "motion_test", "--flow": "flow_test", "--shot=": "shots", "--perf": "perf_test", "--proftest": "online_test", "--partyhost": "online_test",
	"--partyjoin": "online_test", "--mphost": "online_test", "--mpjoin": "online_test", "--save-transfer=": "online_test", "--saveconflicts": "online_test"}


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


func _run_tests() -> void:
	for a in _args():
		for key in TESTS:
			if a.begins_with(key):
				var test = load("res://scripts/tests/%s.gd" % TESTS[key]).new()
				test.main = self
				add_child(test)
				test.run(a)
				break


func character_menu() -> void:
	if scene == "city" or (scene == "home" and home.visit == null):
		CharacterTray.open(ui)
	else:
		ui.char_select(true)


func move_character(index: int, destination: String) -> void:
	if index < 0 or index >= G.save.chars.size() or destination not in ["home", "city"]:
		return
	var saved_house := G.character_home(index)
	var came_from_home := scene == "home" or saved_house != ""
	G.save.active = index
	if destination == "home":
		ui.close()
		if scene == "home" and home.visit == null:
			home.refresh_player()
			G.remember_character_place(index, "home")
			G.changed.emit()
		else:
			if saved_house != "" and not G.place_locked(G.place(G.home_address(saved_house))):
				G.select_home(saved_house)
			go("home")
	else:
		if came_from_home:
			var door: String = home.place_id if scene == "home" else G.home_address(saved_house)
			city.px = G.place(door).x
			city.pet_x = city.px - 70.0
		city.target = null
		city.enter = null
		start_city()
	G.save_game()


func open_kitchen() -> void:
	if scene == "home" and home.visit == null:
		KitchenMenu.open(ui)


func open_pet_grooming() -> void:
	if scene != "home" or not home._can_play_with_pet():
		return
	var pet_info = G.my_pet()
	if not pet_info.is_empty():
		PetGrooming.open(ui, pet_info)

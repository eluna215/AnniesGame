extends "res://scripts/tests/test_base.gd"
## Sets up one screen of the game and saves a picture of it into shots/:
##   godot --path . --quit-after 5000 -- --shot=city
## The names are the cases in _shot() below. Handy for checking how something looks.

var looks_page := 1    # which art sheet _draw_looks() draws
var _browser_probe
const Art = preload("res://scripts/draw/art.gd")


func run(arg: String) -> void:
	_shot(arg.substr(7))


# Only the local screenshot runner exposes a read-only view of these interactions.
func _report_shot(args: Array) -> void:
	var result = args[0]
	var practice = main.ui.modal.find_child("PianoPractice", true, false)
	if practice != null and practice.is_visible_in_tree():
		result.note = practice.turn
	var aisle = main.ui.modal.find_child("GroceryAisle", true, false)
	if aisle != null:
		result.items = aisle.get_parent().items.size()
		result.market = aisle.get_parent().step
	var kitchen = main.ui.modal.find_child("KitchenRoom", true, false)
	if kitchen != null:
		result.recipe = kitchen.page
		result.cupboardOpen = kitchen.doors.cupboard==1 and kitchen.doors.fridge==0
		result.counter = kitchen.kitchen.counter.size()
	var bath = main.ui.modal.find_child("BubbleBath", true, false)
	if bath != null:
		result.washed = bath.clean.count(true)
		result.rinsed = bath.rinse >= 1
	result.room = main.ui._screen
	result.theme = Snd.song_id
	result.ambience = Snd.environment
	result.coins = G.save.coins
	if main.scene == "mini" and main.mini.game != null:
		result.points = main.mini.game.score
		if Party.GAMES.get(main.mini.gid,{}).get("shared",false):
			result.placed = main.mini.game.s.placed.count(1)
			result.walked = main.mini.game.feet[0].x > 300
			if main.mini.gid == "p_farm": result.ripe = main.mini.game.ripe(0)
		if main.mini.gid=="chef":
			var game = main.mini.game
			result.ingredient = game.tray.find(game.want[0])
			result.station = game.next_station()
			result.plated = game.served.size()
			result.busy = main.mini.player.stage != ""
		if main.mini.gid == "bank": result.paid = main.mini.game.total()
		if main.mini.gid == "mailsort": result.box = main.mini.game.item.bin
	result.school = G.modal and _find_btn(main.ui.modal, "Music Class") != null
	result.petCare = G.modal and _find_btn(main.ui.modal, "Groom pet") != null
	result.bird = main.scene == "home" and is_equal_approx(main.home._curtain_slide, 1.0)
	if main.scene == "mini" and main.mini.game != null and "strokes" in main.mini.game:
		result.strokes = main.mini.game.strokes.size()
		result.pressed = main.mini.pressed


## A contact sheet of every hairstyle, hat, accessory, pet and furniture item, for checking the art.
func _draw_looks(ci: CanvasItem) -> void:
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
		"welcome_ball":
			main._offer_mall_intro()
		"piano_practice":
			main.start_city()
			var practice = preload("res://scripts/ui/piano_practice.gd").new()
			practice.setup(main.ui, "piano_twinkle", main.ui.Games.make("piano_twinkle"), 0, true)
			wait = 3.6
		"recent_map":
			main.start_city()
			main.ui._recent_places.assign(["hilltop_estate", "garden_house"])
			G.save.cityLevel = 5
			main.ui.map_screen()
		"mimi_slice":
			main.start_city()
			main._visit = G.NEIGHBORS.mimi
			main._visit_place = "house1"
			main.go("home")
			G.save.extra_props.cake = {"carrier": G.save.active, "frosting": "Berry", "toppings": ["Stars"], "marks": [["Stars", 0, 0]]}
			main.home._deliver_cake()
			wait = 1.4
		"city":
			main.start_city()
			main.city.px = 620.0
			main.city.talk(main.city.npcs[0])
		"street_gift":
			main.start_city()
			main.city.px = G.place("library").x
			var neighbor = main.city.npcs[0]
			neighbor.x = main.city.px + 108.0
			neighbor.wait = 10.0
		"neighbor_gift":
			main.start_city()
			main._visit = G.NEIGHBORS.mimi
			main._visit_place = "house1"
			main.go("home")
		"night":
			main.start_city()
			G.save.clock = 22.0 * 60.0
			main.city.px = 1500.0
		"dusk":
			main.start_city()
			G.save.clock = 19.2 * 60.0
			main.city.px = 2300.0
		"uptown":
			G.save.cityLevel = 2
			main.start_city()
			main.city.px = G.place("police").x - 100.0
		"gate":
			main.start_city()
			main.city.px = G.gate_x - 110.0
		"home":
			main.start_city()
			main.go("home")
		"bubble_bath":
			main.go("home")
			preload("res://scripts/world/bubble_bath.gd").new().open(main.ui)
		"kitchen", "cupboard":
			main.go("home")
			G.save.kitchen.plate = ["sandwich"]
			G.save.kitchen.blender = ["smoothie"]
			G.save.kitchen.oven = ["cake"]
			main.open_kitchen()
			main.ui.modal.find_child("KitchenRoom", true, false).storage = "fridge" if name == "kitchen" else "cupboard"
		"settings":
			main.ui.settings.screen(main.ui.title_screen)
		"character_tray":
			main.start_city()
			G.remember_character_place(1, "home")
			main.character_menu()
		"pet_brushing":
			main.ui.close()
			main.go("home")
			main.open_pet_grooming()
		"pet_bath":
			main.ui.close()
			main.go("home")
			load("res://scripts/ui/pet_grooming.gd").open(main.ui, G.my_pet(), true)
			var bath = main.ui.modal.find_child("PetBathPad", true, false)
			bath.advance()
			bath.advance()
		"pet_fetch":
			main.ui.close()
			main.go("home")
			main.home._start_fetch()
		"pet_bowl":
			main.ui.close()
			main.go("home")
		"pet_bedtime":
			main.ui.close()
			G.save.home.items.append({"id": "petbed", "x": 560.0})
			G.set_pet_asleep(G.my_pet(), true)
			main.go("home")
			main.home.pet_x = 560.0
		"pet_tricks":
			main.ui.close()
			main.go("home")
			load("res://scripts/ui/pet_play.gd").tricks(main.ui, G.my_pet())
		"house_walk":
			main.ui.close()
			G.save.home.type = "hilltop_estate"
			main.go("home")
			load("res://scripts/ui/home_rooms.gd").open(main.ui, "kitchen")
		"home_backyard":
			main.ui.close()
			main.go("home")
			G.save.home_play.course = [1, 2, 3]
			load("res://scripts/ui/home_rooms.gd").open(main.ui, "yard")
		"town_bakery", "town_grocery", "town_salon", "town_studio", "town_daycare":
			main.ui.close()
			main.go("city")
			var place := name.trim_prefix("town_")
			main.city.px = G.place(place).x
			if place=="studio": main.open_place(G.place(place))
			else: preload("res://scripts/ui/town_shops.gd").free_play(main.ui,place)
		"town_playground", "town_garden":
			main.ui.close()
			main.go("city")
			var outdoors = load("res://scripts/ui/town_outdoors.gd")
			if name == "town_playground":
				outdoors.playground(main.ui)
			else:
				outdoors.garden(main.ui)
		"discovery_scene":
			main.ui.close()
			main.go("home")
			load("res://scripts/ui/discovery_play.gd").imagination(main.ui)
		"adventure_sea","adventure_camp","adventure_dig","adventure_space","adventure_portal":
			main.ui.close()
			main.go("city")
			load("res://scripts/ui/adventures.gd").open(main.ui,name.trim_prefix("adventure_"))
		"adventure_train":
			main.ui.close()
			main.go("city")
			G.save.adventures.track = [1, 2, 1]
			load("res://scripts/ui/adventures.gd").open(main.ui, "train")
		"decorate":
			main.start_city()
			main.go("home")
			main.home.set_edit(true)
		"chars":
			main.ui.char_select(false)
		"emoji_extra":
			G.save.chars[0].name = "Annie " + String.chr(0x1f3fa)
			main.ui.char_select(false)
			if OS.has_feature("web"):
				for attempt in 80:
					if Art._full_emoji != null:
						break
					await _wait(0.1)
				print("extra emoji loaded: ", Art._full_emoji != null and Art._full_emoji.has_char(0x1f3fa))
		"creator":
			main.ui.creator(-1, main.start_city)
		"creator2":
			main.ui.creator(-1, main.start_city)
			main.ui.cr_tab = "Extras"
			main.ui._cr_opts()
		"seaside":
			G.save.cityLevel = 3
			main.start_city()
			main.city.px = G.place("beach").x - 40.0
		"farm":
			G.save.cityLevel = 3
			main.start_city()
			main.city.px = G.place("farm").x + 150.0
		"street2":
			main.start_city()
			main.city.px = G.place("library").x - 120.0
		"street3":
			main.start_city()
			main.city.px = G.place("house2").x
		"visit":
			main.start_city()
			main._visit = G.NEIGHBORS["mimi"]
			main._visit_place = "house1"
			main.go("home")
			main.home.talk_host()
		"visit2":
			main.start_city()
			main._visit = G.NEIGHBORS["otto"]
			main._visit_place = "house2"
			main.go("home")
			main.home.px = 700.0
		"help":
			main.start_city()
			main.ui.help()
		"goals":
			main.start_city()
			G.event("talk")
			main.ui.goals_screen()
		"needsinfo":
			main.start_city()
			G.save.needs = {"food": 20.0, "sleep": 45.0, "fun": 90.0}
			main.ui.needs_info()
		"ribbon", "ribbon_cut":
			main.start_city()
			G.save.coins = 5000
			main.city.px = G.gate_x - 150.0
			main.unlock_district(2)
			wait = 4.0 if name == "ribbon" else 6.6
			if name == "ribbon_cut":
				get_tree().create_timer(4.6).timeout.connect(main.city.cut_ribbon)
		"unlock":
			main.start_city()
			main.ui.unlock_city(2)
		"clothes2":
			main.start_city()
			main.ui.clothes_shop("acc")
		"clothes3":
			main.start_city()
			main.ui.clothes_shop("glasses")
		"creator3":
			main.ui.creator(-1, main.start_city)
			main.ui.cr_tab = "Hair"
			main.ui._cr_opts()
		"creator4":
			main.ui.creator(-1, main.start_city)
			main.ui.cr_tab = "Face"
			main.ui._cr_opts()
		"creator5":
			main.ui.creator(-1, main.start_city)
			main.ui.cr_tab = "Clothes"
			main.ui._cr_opts()
		"looks", "looks2":
			looks_page = 2 if name == "looks2" else 1
			main.start_city()
			main.ui.close()
			main.city.visible = false
			main.ui.set_mode("menu")
			var board = preload("res://scripts/draw/canvas.gd").new()
			board.fn = _draw_looks
			add_child(board)
		"mall":
			main.start_city()
			main.go("mall")
			main.mall.px = 620.0
		"mall2":
			main.start_city()
			main.go("mall")
			main.mall.px = 1700.0
		"map":
			main.start_city()
			main.ui.map_screen()
		"shadow_show", "duck_parade", "shell_song":
			var place_id: String = {"shadow_show": "library", "duck_parade": "park", "shell_song": "beach"}[name]
			G.save.cityLevel = 3
			if name == "shadow_show":
				G.save.clock = 21.0 * 60.0
			main.start_city()
			main.city.px = G.place(place_id).x
		"town_stickers":
			for id in G.TOWN_STICKERS:
				G.save.town_stickers[id] = true
			main.start_city()
			main.go("home")
			main.ui.town_stickers()
		"jobs", "careers", "park", "beach":
			main.start_city()
			main.ui.place_menu(G.place(name))
		"pet_visit":
			main.start_city()
			preload("res://scripts/ui/adoption.gd").new().meet(main.ui,"dog")
		"blueprint":
			main.start_city()
			main.start_game("architect")
			main.mini.game.job_n=4
			main.mini.game.new_job()
		"two_pool":
			main.start_city()
			main.ui._local_pool()
		"meal":
			main.start_city()
			main.ui.place_menu(G.place("cafe"))
			G.save.needs.food=30.0
			await _wait(.15)
			await _click("Eat a meal")
			wait=.39
		"dance":
			main.start_city()
			G.save.clock = 23.0 * 60.0
			main.city.px = G.place("dance").x - 60.0
			for n in main.city.npcs:
				n.x = main.city.dance_x + randf_range(-150.0, 150.0)
				n.target = n.x
				n.wait = 9.0
			wait = 1.0
		"hungry":
			main.start_city()
			G.save.needs = {"food": 12.0, "sleep": 40.0, "fun": 70.0}
			main.city.px = G.place("mall").x
		"vend":
			main.start_city()
			main.go("mall")
			main.ui.vending()
		"clothes":
			main.start_city()
			main.ui.clothes_shop()
		"store":
			main.start_city()
			main.ui.home_store("furn")
		"homes":
			main.start_city()
			main.ui.home_store("homes")
		"adopt":
			main.start_city()
			main.ui.pet_shop("adopt")
		"mypets":
			main.start_city()
			main.ui.pet_shop("mine")
		"dent0", "dent1", "dent2":
			main.start_city()
			main.start_game("dentist")
			var dg = main.mini.game
			dg.tool = int(name.substr(4))
			for i in 12:
				if dg.teeth[i].d > 0.0 and dg.teeth[i].k == dg.TOOLS[dg.tool][2]:
					var dr = dg.rect(i)
					dg.teeth[i].d = 2.2
					dg.down(dr.x + dr.w * 0.5, dr.y + dr.h * 0.5)
					break
			wait = 2.6
		"doc0", "doc1", "doc2", "doc3", "doc4", "doc5", "doc_two", "doc_happy":
			main.start_city()
			main.start_game("doctor")
			var og = main.mini.game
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
			main.start_city()
			main.ui.art_menu()
		"art_paint", "art_dots2":
			main.start_city()
			_art_demo("paint" if name == "art_paint" else "dots")
			wait = 2.0
		"art_trace":
			main.start_city()
			main.start_game("art_trace")
			var tg = main.mini.game
			var tl = load("res://scripts/minigames/games_art.gd").Pics.closed(tg.pic.out)
			tg.down(tg.o().x + tl[0].x, tg.o().y + tl[0].y)
			for i in range(1, tl.size() / 2 + 1):
				for k in range(1, 11):
					var tp = tl[i - 1].lerp(tl[i], k / 10.0)
					tg.move(tg.o().x + tp.x, tg.o().y + tp.y)
			tg.up()
			wait = 2.0
		"art_dots":
			main.start_city()
			main.start_game("art_dots")
			var dg2 = main.mini.game
			for i in 5:
				dg2.down(dg2.o().x + dg2.dots[i].x, dg2.o().y + dg2.dots[i].y)
			dg2.move(dg2.o().x + 216.0, dg2.o().y + 216.0)
			wait = 2.0
		"art_done":
			main.start_city()
			_art_demo("dots")._finish()
			wait = 1.5
		"scrapbook", "scrapbook0":
			main.start_city()
			if name == "scrapbook":
				for kind in ["paint", "dots", "paint"]:
					G.scrap_add(_art_demo(kind).page())
				main.mini.done = true
			main.go("home")
			main.ui.scrapbook()
		"architect", "arch_test", "arch_fall":
			main.start_city()
			main.start_game("architect")
			var ag = main.mini.game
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
			main.start_city()
			main.ui.coin_shop()
		"school":
			main.start_city()
			main.ui.place_menu(G.place("school"))
		"school2", "school3":
			main.start_city()
			G.save["schoolLevel"] = "easy" if name == "school2" else "hard"
			main.ui.place_menu(G.place("school"))
		"track":
			main.start_city()
			main.city.px = G.place("track").x + 40.0
		"bank":
			main.start_city()
			main.city.px = G.place("bank").x
		"bug":
			main.start_city()
			G.save["bug"] = {"day": G.save.day, "x": G.lamps[1] + 36.0, "y": G.GY - 50.0, "found": false}
			main.city.px = G.lamps[1] - 120.0
		"bug2":
			main.start_city()
			var sb = G.place("school")
			G.save["bug"] = {"day": G.save.day, "x": sb.x - 135.0, "y": G.GY - sb.h + 86.0, "found": false}
			main.city.px = sb.x
		"friends":
			main.start_city()
			Net.server = "my-pc.example.net"
			main.ui.friends_screen()
		"title2":
			main.ui.prof_test = true
			main.go("title")
			main.ui.title_screen()
		"title3":
			main.ui.prof_test = true
			Prof.who = "ANNIE"
			main.go("title")
			main.ui.title_screen()
		"profile":
			main.go("title")
			main.ui._prof_keep = ["ANNIE", "12"]
			main.ui.profile_screen()
		"profile2":
			main.go("title")
			main.ui.prof_new = false
			Prof.msg = Prof.WHY["wrong"]
			main.ui._prof_keep = ["ANNIE", "1234"]
			main.ui.profile_screen()
		"hide_peek":
			main.start_city()
			main.start_game("hide")
			main.mini.game.who[0].spot = 1
			main.mini.game.who[1].spot = 2
			main.mini.game.who[2].spot = 4
			main.mini.game.who[1].found = true
			main.mini.game.peek = 0
			main.mini.game.peek_t = 0.75
			wait = 0.35
		"hide_peek2":
			main.start_city()
			main.start_game("hide")
			main.mini.game.who[0].spot = 0
			main.mini.game.who[1].spot = 3
			main.mini.game.who[2].spot = 6
			main.mini.game.peek = 0
			main.mini.game.peek_t = 0.75
			wait = 0.35
		"studio_marker":
			main.start_city()
			main.city.px = G.place("studio").x
		"menu_vending":
			main.start_city()
			G.save.needs.food = 20.0
			G.save.goals = {"day": G.save.day, "list": []}
			G.save.coins = 50
			main.ui.vending()
		"song_keyboard":
			main.start_city()
			main.ui._music_song("piano_twinkle")
		"menu_arcade":
			main.start_city()
			main.ui.arcade()
		"menu_library":
			main.start_city()
			main.ui.place_menu(G.place("library"))
		"books":
			main.start_city()
			G.save["read"] = ["peter", "hare"]
			main.ui.book_list()
		"book_page", "book_page2", "book_end":
			main.start_city()
			main.ui.book_page(2 if name == "book_page2" else 0, {"book_page": 4, "book_page2": 0, "book_end": 9}[name])
		"shelf2", "shelf3":
			main.start_city()
			main.start_game("shelf")
			main.mini.game.score = 7
			main.mini.game.order = ["num"] if name == "shelf2" else ["shape"]
			main.mini.game.new_round()
			wait = 2.6
		"menu_park":
			main.start_city()
			main.ui.place_menu(G.place("park"))
		"p_grocery", "p_chef", "p_farm", "p_fish", "p_cake", "p_fort", "p_visit", "p_birthday", "p_hunt", "p_ttt", "p_c4", "p_rps", "p_rps2", "p_hide", "p_hide2", "p_hide3", "party_inv", "friends4", "p_bowl", "p_hockey", "p_goal", "p_kart":
			# play-together games, with a pretend friend called Max
			main.start_city()
			Net.friends[7] = {"char": G.save.chars[1], "name": "Max", "x": 860.0, "face": -1.0, "walking": false, "scene": "city", "emote": "", "emote_t": 0.0}
			Net.friends[8] = {"char": G.random_char(), "name": "Zoe", "x": 900.0, "face": -1.0, "walking": false, "scene": "city", "emote": "", "emote_t": 0.0}
			Net.online = name in ["friends4","party_inv"]
			Net.hosting = true
			Net.mode = "lan"
			Net.code = "ABCDEF"
			var me_id = Net.my_id()
			if name == "friends4":
				main.ui.friends_screen()
			elif name == "party_inv":
				Party.sess = {"g": "p_hide", "n": 1, "host": 7, "players": []}
				Party.phase = "invited"
				main.ui.party_invited()
			else:
				var gid = name.trim_suffix("2").trim_suffix("3")
				Party.sess = {"g": gid, "n": 1, "host": me_id, "players": [me_id, 7, 8] if gid == "p_hide" else [me_id, 7]}
				Party.phase = "playing"
				main.start_game(gid)
				var pg = main.mini.game
				match name:
					"p_cake","p_hunt":
						pg.on_input(7,{"slot":1,"place":true})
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
			main.start_city()
			main.ui.web_test = true
			main.ui.friends_screen()
		"friends3":
			main.start_city()
			Net.mode = "net"
			Net.code = "K7MPQ2X"
			Net.hosting = true
			Net.online = true
			main.ui.friends_screen()
		"friends2":
			main.start_city()
			Net.host()
			main.ui.friends_screen()
		"pal":
			main.start_city()
			main.city.px = 700.0
			var pc = G.save.chars[1]
			Net.friends[7] = {"char": pc, "name": "Max", "x": 860.0, "face": -1.0, "walking": false, "scene": "city", "emote": "👋", "emote_t": 9.0}
			Net.online = true
			Net.send_emote("😀")
			Net.my_emote_t = 9.0
		"intro":
			main.start_city()
			main.ui.game_intro("fire")
		"intro_teacher":
			main.start_city()
			main.ui.game_intro("teacher")
		"intro_rhythm":
			main.start_city()
			main.ui.game_intro("rhythm")
		"jobpick":
			main.start_city()
			main.ui.job_pick("🩺 Doctor", "doctor")
		"menu_dance":
			main.start_city()
			G.save.clock = 22.0 * 60.0
			main.ui.place_menu(G.place("dance"))
		"teacher_hard":
			main.start_city()
			G.set_level("teacher", 2)
			main.start_game("teacher")
			wait = 1.0
		"rhythm_hard":
			main.start_city()
			G.set_level("rhythm", 2)
			main.start_game("rhythm")
			wait = 3.4
		"left":
			main.start_city()
			main.city.px = 70.0
		_:
			if name == "door_bonus_album":
				G.save.door_stickers = {"downtown": true, "uptown": true, "seaside": true}
				main.start_city()
				main.go("home")
				main.ui.door_stickers()
			elif name == "door_bonus" or (name.begins_with("door_") and G.TINY_DOORS.has(name.trim_prefix("door_"))):
				G.save.cityLevel = 3
				var id := name.trim_prefix("door_")
				if name == "door_bonus":
					G.save.door_stickers = {"downtown": true, "uptown": true}
					id = "seaside"
				main.start_city()
				main.city.px = main.city._tiny_doors[id].position.x - 105.0
			elif name.begins_with("shop_"):
				G.save.cityLevel = 5
				main.start_city()
				main.open_place(G.place(name.trim_prefix("shop_")))
			elif name.begins_with("game_"):
				main.start_city()
				main.start_game(name.substr(5))
				wait = 2.6
			elif name.begins_with("result_"):
				main.start_city()
				main.start_game(name.substr(7))
				main.mini.game.score = 7
				main.mini.finish()
	await get_tree().create_timer(wait).timeout
	if OS.has_feature("web"):
		_browser_probe = JavaScriptBridge.create_callback(_report_shot)
		JavaScriptBridge.get_interface("window").bloomvilleShot = _browser_probe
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
	main.quit_game()

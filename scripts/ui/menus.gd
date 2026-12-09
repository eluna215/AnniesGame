extends Node
## Title, town map, help, venue menus, and mini-game results.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Pets = preload("res://scripts/draw/pets.gd")
const Games = preload("res://scripts/minigames/games.gd")
const TownOutdoors = preload("res://scripts/ui/town_outdoors.gd")

const MAP_W := 650.0
const MAP_H := 396.0
const MAP_ROWS := [68.0, 158.0, 248.0, 330.0]   # Downtown (two rows), Uptown, Seaside
const MAP_UP := 204.0     # where the Uptown ground starts
const MAP_SEA := 292.0    # where the Seaside sand starts

var ui


func _init(game_ui) -> void:
	ui = game_ui


# --- Title ---

func title_screen() -> void:
	var v = ui.open("", false, Vector2.ZERO, "title")
	var logo = ui.mk_lbl("🌼 Bloomville", 58, ui.RED)
	logo.custom_minimum_size = Vector2(520, 0)
	v.add_child(logo)
	v.add_child(ui.mk_lbl("Your town. Your story.", 22))
	var b = ui.mk_btn("▶  Play", ui.GREEN, func(): ui.main.play(), 32, Vector2(280, 76))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	# profiles need the online server, which keeps the saved games
	if G.online_allowed() and (Prof.available() or ui.online.prof_test):
		if Prof.who != "":
			var h = ui.hbox(10)
			v.add_child(h)
			h.add_child(ui.mk_lbl("☁️ Playing as %s" % Prof.who, 19, ui.INK))
			h.add_child(ui.mk_btn("Switch", Color.WHITE, func():
				Prof.sign_out()
				ui.online.profile_screen(), 16, Vector2(90, 40)))
		else:
			var pb = ui.mk_btn("☁️ My profile", ui.BLUE, ui.online.profile_screen, 20, Vector2(280, 50))
			pb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(pb)
			v.add_child(ui.mk_lbl("A profile keeps your game safe.", 15, Color("#8a8aa0")))
	var settings_btn = ui.mk_btn("Grown-up settings", Color.WHITE, func(): ui.settings.request_access(title_screen), 18, Vector2(220, 44))
	settings_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(settings_btn)


# --- Town map ---

func _here_id() -> String:
	if ui.mode == "home":
		return "home"
	if ui.mode == "mall":
		return "mall"
	var here = ""
	var best = 260.0
	for b in G.places:
		if abs(b.x - ui.main.city.px) < best:
			best = abs(b.x - ui.main.city.px)
			here = b.id
	return here

## The town map: every place, locked or unlocked. Tap one to travel there.
## Where each place sits on the map: one winding road, a row or two for each part of town.
func _map_spots() -> Dictionary:
	var out = {}
	var by_lvl = {1: [], 2: [], 3: []}
	for b in G.places:
		by_lvl[b.lvl].append(b)
	var d1 = by_lvl[1]
	var first = int(ceil(d1.size() / 2.0))
	for i in d1.size():
		if i < first:
			out[d1[i].id] = Vector2(46.0 + i * (558.0 / max(1, first - 1)), MAP_ROWS[0])
		else:
			out[d1[i].id] = Vector2(604.0 - (i - first) * (558.0 / max(1, first - 1)), MAP_ROWS[1])
	for i in by_lvl[2].size():
		out[by_lvl[2][i].id] = Vector2(70.0 + i * (510.0 / max(1, by_lvl[2].size() - 1)), MAP_ROWS[2])
	for i in by_lvl[3].size():
		out[by_lvl[3][i].id] = Vector2(580.0 - i * (490.0 / max(1, by_lvl[3].size() - 1)), MAP_ROWS[3])
	return out


func _draw_map(ci: CanvasItem, spots: Dictionary, here: String) -> void:
	var road_y = 26.0   # the road runs just below the buildings
	# the ground: grass, a quieter Uptown, and sand by the sea
	Art.rr(ci, 0, 0, MAP_W, MAP_H, 22, Color("#bfe6a3"))
	ci.draw_rect(Rect2(0, MAP_UP, MAP_W, MAP_SEA - MAP_UP), Color("#d9ecc0"))
	Art.rr(ci, 0, MAP_SEA, MAP_W, MAP_H - MAP_SEA, 22, Color("#ffe9b0"))
	ci.draw_rect(Rect2(0, MAP_SEA, MAP_W, 30), Color("#ffe9b0"))
	# the sea, with a few waves
	Art.rr(ci, 0, 384, MAP_W, 12, 6, Color("#7cc8f2"))
	for k in 9:
		Art.rr(ci, 20 + k * 72.0, 388, 30, 3, 1.5, Color(1, 1, 1, 0.7))
	# some trees for decoration
	for p in [[14, 20], [636, 118], [300, 204], [12, 128], [636, 208], [350, 292], [330, 22], [636, 30]]:
		Art.circ(ci, p[0], p[1], 9, Color("#5fbf74"))
		Art.circ(ci, p[0] + 9, p[1] + 4, 7, Color("#74d089"))
	# the road: along each row, with a bend down to the next one
	var roads = [[30.0, 620.0, MAP_ROWS[0]], [30.0, 620.0, MAP_ROWS[1]], [30.0, 620.0, MAP_ROWS[2]], [60.0, 620.0, MAP_ROWS[3]]]
	for pass_i in 2:
		var w = 18.0 if pass_i == 0 else 12.0
		var col = Color("#9aa6b2") if pass_i == 0 else Color("#f4efe4")
		for r in roads:
			Art.line(ci, r[0], r[2] + road_y, r[1], r[2] + road_y, col, w)
		Art.line(ci, 620, MAP_ROWS[0] + road_y, 620, MAP_ROWS[1] + road_y, col, w)
		Art.line(ci, 30, MAP_ROWS[1] + road_y, 30, MAP_ROWS[2] + road_y, col, w)
		Art.line(ci, 620, MAP_ROWS[2] + road_y, 620, MAP_ROWS[3] + road_y, col, w)
	for r in roads:
		var x = r[0] + 10.0
		while x < r[1] - 10.0:
			Art.rr(ci, x, r[2] + road_y - 1, 10, 2, 1, Color("#c9c2b2"))
			x += 22.0
	# every place as a little building
	for b in G.places:
		var p: Vector2 = spots[b.id]
		var locked = G.place_locked(b)
		var col = Color(b.color)
		if b.id == here:
			Art.circ(ci, p.x, p.y - 4, 36, Color("#ffd93d"))
			Art.circ(ci, p.x, p.y - 4, 32, Color("#fff6cf"))
		if b.roof == "none":
			Art.ell(ci, p.x, p.y + 6, 30, 16, col.lightened(0.15))
		else:
			Art.rr(ci, p.x - 23, p.y - 14, 46, 32, 6, col)
			var rc = col.darkened(0.28)
			if b.roof == "tri":
				Art.polyf(ci, [p.x - 29, p.y - 12, p.x, p.y - 36, p.x + 29, p.y - 12], rc)
			elif b.roof == "awning":
				for k in 4:
					Art.rr(ci, p.x - 26 + k * 13.0, p.y - 20, 13.5, 10, 2, rc if k % 2 == 0 else Color.WHITE)
			else:
				Art.rr(ci, p.x - 27, p.y - 22, 54, 10, 4, rc)
			Art.rr(ci, p.x - 6, p.y + 4, 12, 14, 4, col.darkened(0.4))
		Art.txt(ci, b.icon, p.x, p.y - 2 if b.roof != "none" else p.y + 2, 20, Color.WHITE)
		# the name on a little tag
		var nm: String = b.get("map_name", b.name).replace(" Beach House", "").replace("'s House", "'s")
		var tw = Art.txt_w(nm, 12) + 12.0
		Art.rr(ci, p.x - tw * 0.5, p.y + 38, tw, 18, 9, Color(1, 1, 1, 0.92))
		Art.txt(ci, nm, p.x, p.y + 47, 12, ui.INK)
		if b.id == "dance" and not locked:
			Art.txt(ci, "✨" if G.is_night() else "🌙", p.x + 26, p.y - 18, 14, Color.WHITE)
	# parts of town that are still closed are greyed out, with their price
	for lvl in [2, 3]:
		if lvl > G.save.cityLevel:
			var y0 = MAP_UP if lvl == 2 else MAP_SEA
			Art.rr(ci, 0, y0, MAP_W, MAP_H - y0 if lvl == 3 else MAP_SEA - MAP_UP, 22 if lvl == 3 else 0, Color(0.55, 0.58, 0.66, 0.72))
			var d = G.DISTRICTS[lvl]
			var s = "🔒 %s  ·  open it at the gate for %d 🪙" % [d.name, d.cost]
			var tw = Art.txt_w(s, 17) + 30.0
			Art.rr(ci, MAP_W * 0.5 - tw * 0.5, y0 + 30, tw, 34, 17, Color.WHITE)
			Art.txt(ci, s, MAP_W * 0.5, y0 + 47, 17, ui.INK)
	# you are here
	if spots.has(here):
		var p: Vector2 = spots[here]
		Art.polyf(ci, [p.x - 9, p.y - 52, p.x + 9, p.y - 52, p.x, p.y - 36], ui.RED)
		Art.circ(ci, p.x, p.y - 54, 11, ui.RED)
		Art.circ(ci, p.x, p.y - 54, 4.5, Color.WHITE)


func map_screen() -> void:
	var v = ui.open("🗺️ Town Map", true, Vector2.ZERO, "map")
	var here = _here_id()
	var spots = _map_spots()
	var holder = Control.new()
	holder.custom_minimum_size = Vector2(MAP_W, MAP_H)
	v.add_child(holder)
	var pic = ui.mk_pic(Vector2(MAP_W, MAP_H), func(ci): _draw_map(ci, spots, here))
	pic.size = Vector2(MAP_W, MAP_H)
	holder.add_child(pic)
	# an invisible button over every place: tap the building or its name to go there
	for b in G.places:
		var p: Vector2 = spots[b.id]
		var mb = Button.new()
		mb.text = b.name
		mb.flat = true
		mb.focus_mode = Control.FOCUS_NONE
		mb.clip_text = true
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			mb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			mb.add_theme_color_override(k, Color(0, 0, 0, 0))
		var width := 66.0 if b.lvl == 1 else 80.0
		mb.position = Vector2(p.x - width * 0.5, p.y - 40)
		mb.size = Vector2(width, 98)
		mb.pressed.connect(func():
			Snd.sfx("tap")
			_map_tap(b))
		holder.add_child(mb)
	var tip = "Tap a place to go there."
	if spots.has(here):
		tip = "📍 You are here. " + tip
	var links = ui.hbox()
	v.add_child(links)
	links.add_child(ui.mk_lbl(tip, 15, Color("#8a8aa0")))
	links.add_child(ui.mk_btn("Weather play", Color.WHITE, func(): load("res://scripts/ui/discovery_play.gd").weather(ui), 16))
	links.add_child(ui.mk_btn("Outings", ui.BLUE, func(): load("res://scripts/ui/adventures.gd").index(ui), 16))


func _map_tap(b: Dictionary) -> void:
	if G.place_locked(b):
		G.say("🔒 Open %s first! Tap the gate at the end of the street." % G.DISTRICTS[b.lvl].name)
		return
	ui.close()
	ui.main.travel(b)


func unlock_city(lvl: int) -> void:
	if lvl != G.save.cityLevel + 1:
		G.say("🔒 Open %s first!" % G.DISTRICTS[lvl - 1].name)
		return
	var d = G.DISTRICTS[lvl]
	var names = []
	for b in G.places:
		if b.lvl == lvl:
			names.append("%s %s" % [b.icon, b.name])
	ui.confirm("Open %s for %d 🪙?\n\n%s" % [d.name, d.cost, "\n".join(names)], "🔓 Open it!", func(): ui.main.unlock_district(lvl))


# --- Help, needs and goals ---

func help() -> void:
	var v = ui.open("👋 How to play", true, Vector2(640, 392), "help")
	var tips = [
		["👆", "Tap anywhere to walk there, or hold the ◀ ▶ buttons."],
		["🏠", "Tap a building to walk to it and go inside."],
		["💼", "Do jobs to earn coins 🪙. The Job Center lists them all."],
		["🛍️", "Spend coins at the Mall on clothes, furniture and pets."],
		["🍔", "Keep your character fed, rested and happy to earn bonus coins."],
		["🗺️", "Tap Map to jump to any place in town."],
		["⭐", "Finish your daily goals, and find the hidden caterpillar 🐛 each day."],
		["🌙", "Come out at night for the dance floor... and friendly ghosts!"],
	]
	for tip in tips:
		var h = ui.hbox(12)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		v.add_child(h)
		h.add_child(ui.mk_lbl(tip[0], 26))
		var l = ui.mk_lbl(tip[1], 18, ui.INK, 540.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
	v.add_child(ui.mk_btn("Grown-up settings", Color.WHITE, func(): ui.settings.request_access(help), 18, Vector2(0, 46)))


func needs_info() -> void:
	if G.is_relaxed():
		var relaxed = ui.open("🌿 Relaxed play")
		relaxed.add_child(ui.mk_lbl("Explore at your own pace. Needs are paused, walking stays steady, and jobs earn the happy bonus.", 20, ui.INK, 480.0))
		return
	var v = ui.open("How are you feeling?")
	var rows = [
		["food", "Hungry?", "Get a snack from the vending machines in the Mall,\nor eat a meal at the Restaurant."],
		["sleep", "Sleepy?", "Go home and tap Sleep."],
		["fun", "Bored?", "Play in the Arcade, at the park, or at the dance floor."],
	]
	for r in rows:
		var val = G.need(r[0])
		var h = ui.hbox(12)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		v.add_child(h)
		h.add_child(ui.mk_lbl(G.NEED_ICON[r[0]], 32))
		var bar = ui.mk_pic(Vector2(120, 26), func(ci):
			Art.rr(ci, 0, 4, 120, 18, 9, Color("#e3e6ee"))
			Art.rr(ci, 0, 4, max(18.0, 120.0 * val / 100.0), 18, 9, ui.GREEN if val > 50.0 else (ui.YELLOW if val > 25.0 else ui.RED)))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		var l = ui.mk_lbl("%s  %s" % [r[1], r[2]], 17, ui.INK, 380.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
	v.add_child(ui.mk_lbl("😊 When all three are more than half full, jobs pay 25% more!", 17, Color("#4a9a5a"), 540.0))


func goals_screen() -> void:
	G.ensure_goals()
	var v = ui.open("⭐ Today's goals")
	v.add_child(ui.mk_lbl("Finish a goal to win %d 🪙. New goals every day!" % G.GOAL_REWARD, 17, Color("#8a8aa0")))
	for g in G.save.goals.list:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", ui.sbox(Color("#d8f5c8") if g.done else Color.WHITE, 16, 12))
		pc.custom_minimum_size = Vector2(460, 0)
		v.add_child(pc)
		var h = ui.hbox(10)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		pc.add_child(h)
		h.add_child(ui.mk_lbl("✅" if g.done else "⭐", 26))
		var l = ui.mk_lbl(G.GOAL_DEFS[g.id][0], 20)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
		h.add_child(ui.mk_lbl("Done!" if g.done else "%d / %d" % [min(g.have, g.need), g.need], 20, Color("#4a9a5a") if g.done else Color("#8a8aa0")))
	# today's hidden caterpillar
	var found = G.save.has("bug") and G.save.bug.found
	var bp = PanelContainer.new()
	bp.add_theme_stylebox_override("panel", ui.sbox(Color("#d8f5c8") if found else Color("#fff6cf"), 16, 12))
	bp.custom_minimum_size = Vector2(460, 0)
	v.add_child(bp)
	var bh = ui.hbox(10)
	bh.alignment = BoxContainer.ALIGNMENT_BEGIN
	bp.add_child(bh)
	bh.add_child(ui.mk_lbl("✅" if found else "🐛", 26))
	var bl = ui.mk_lbl("You found today's caterpillar!" if found else "A caterpillar is hiding in town.\nTap it when you spot it!", 18)
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bh.add_child(bl)
	bh.add_child(ui.mk_lbl("Done!" if found else "+%d 🪙" % G.BUG_REWARD, 20, Color("#4a9a5a") if found else Color("#e0a020")))


# --- Venue menu ---

func place_menu(b: Dictionary) -> void:
	var v = ui.open("%s %s" % [b.icon, b.name])
	if b.id == "dance" and not G.is_night():
		v.add_child(ui.mk_lbl("The dance floor is quiet during the day.\nCome back at night (after 8 PM) for the party! 🌙", 20, ui.INK, 420.0))
		return
	var cols = [ui.GREEN, ui.YELLOW, ui.BLUE]
	if b.id == "school":
		_school_menu(v, b)
		return
	if b.id == "jobs":
		# the Job Center lists every job in town
		v.add_child(ui.mk_lbl("Pick a job to earn coins!" + ("  😊 Happy bonus +25%" if G.is_happy() else ""), 17, Color("#8a8aa0")))
		var f = ui.flow()
		f.custom_minimum_size.x = 560
		v.add_child(f)
		for i in G.JOBS.size():
			var j = G.JOBS[i]
			var gid: String = j[1]
			if j[2] > G.save.cityLevel:
				var dn: String = G.DISTRICTS[j[2]].name
				var lb = ui.mk_btn("🔒 " + j[0].substr(j[0].find(" ") + 1), Color("#dcdce4"), func(): G.say("🔒 That job is in %s. Open %s first!" % [dn, dn]), 20, Vector2(270, 50))
				f.add_child(lb)
			else:
				f.add_child(ui.mk_btn(j[0], cols[i % 3], func(): job_pick(j[0], gid), 20, Vector2(270, 50)))
		return
	var list = G.PLACE_GAMES.get(b.id, [])
	if b.id == "park":
		v.add_child(ui.mk_btn("Playground", ui.GREEN, func(): TownOutdoors.playground(ui), 20, Vector2(430, 48)))
	elif b.id == "farm":
		v.add_child(ui.mk_btn("Farm Garden", ui.GREEN, func(): TownOutdoors.garden(ui), 20, Vector2(430, 48)))
	elif b.id == "track":
		var outings = load("res://scripts/ui/adventures.gd")
		v.add_child(ui.mk_btn("Garage & car wash", ui.GREEN, func(): outings.open(ui, "garage"), 20))
		v.add_child(ui.mk_btn("Train station", ui.BLUE, func(): outings.open(ui, "train"), 20))
	for i in list.size():
		var gid = list[i][1]
		v.add_child(ui.mk_btn(list[i][0], cols[i % 3], func(): game_intro(gid), 21, Vector2(430, 58)))
	if b.id == "park" and not G.my_pet().is_empty():
		# a pet is not needed in the park, but players who have one get two more games
		var ph = ui.hbox(8)
		v.add_child(ph)
		for pg in G.PET_GAMES:
			var pid: String = pg[1]
			ph.add_child(ui.mk_btn(pg[0], Color.WHITE, func(): game_intro(pid), 18, Vector2(211, 50)))
	if b.id == "library":
		v.add_child(ui.mk_btn("📖 Read a book", ui.PURPLE, func(): ui.library.book_list(), 21, Vector2(430, 58)))
	if b.id == "cafe":
		v.add_child(ui.mk_btn("🍽️ Eat a meal  🪙 %d" % G.MEAL_COST, ui.YELLOW, func(): ui.main.eat_meal(), 24, Vector2(380, 62)))


# --- Job and school menus ---

## A job with more than one task asks which one to do today.
func job_pick(label: String, gid: String) -> void:
	var tasks = G.JOB_TASKS.get(gid, [gid])
	if tasks.size() < 2:
		game_intro(gid)
		return
	var v = ui.open(label)
	v.add_child(ui.mk_lbl("What would you like to do today?", 18, Color("#8a8aa0")))
	var cols = [ui.GREEN, ui.YELLOW, ui.BLUE]
	for i in tasks.size():
		var t: String = tasks[i]
		v.add_child(ui.mk_btn(Games.make(t).title, cols[i % 3], func(): game_intro(t), 24, Vector2(380, 62)))


## School first asks how hard class should be, then offers the three subjects at that level.
func _school_menu(v: VBoxContainer, b: Dictionary) -> void:
	var lv = G.school_level()
	if lv == "":
		v.add_child(ui.mk_lbl("How hard should class be?", 22))
		for L in G.SCHOOL_LEVELS:
			var id: String = L[0]
			v.add_child(ui.mk_btn("%s\n%s" % [L[1], L[2]], {"easy": ui.GREEN, "medium": ui.YELLOW, "hard": ui.BLUE}[id], func(): _set_school(id, b), 20, Vector2(460, 72)))
		v.add_child(ui.mk_btn("🎨 Art class  ·  paint, trace and dot to dot", Color.WHITE, func(): ui.art_class.art_menu(), 19, Vector2(460, 50)))
		return
	var h = ui.hbox(8)
	v.add_child(h)
	for L in G.SCHOOL_LEVELS:
		var id: String = L[0]
		h.add_child(ui.mk_btn(L[1], ui.YELLOW if id == lv else Color.WHITE, func(): _set_school(id, b), 18, Vector2(150, 46)))
	for L in G.SCHOOL_LEVELS:
		if L[0] == lv:
			v.add_child(ui.mk_lbl(L[2], 17, Color("#8a8aa0")))
	var cols = [ui.GREEN, ui.BLUE, ui.PURPLE]
	var list = G.SCHOOL[lv]
	for i in list.size():
		var gid: String = list[i][2]
		v.add_child(ui.mk_btn("%s  ·  %s" % [list[i][0], list[i][1]], cols[i], func(): game_intro(gid), 21, Vector2(460, 56)))
	var h2 = ui.hbox(8)
	v.add_child(h2)
	h2.add_child(ui.mk_btn("🎨 Art class", ui.YELLOW, func(): ui.art_class.art_menu(), 19, Vector2(226, 50)))
	h2.add_child(ui.mk_btn("✏️ Do homework", Color.WHITE, func(): game_intro(G.SCHOOL[lv].pick_random()[2]), 19, Vector2(226, 50)))


func _set_school(id: String, b: Dictionary) -> void:
	G.save["schoolLevel"] = id
	G.save_game()
	place_menu(b)


# --- Arcade ---

func arcade() -> void:
	var v = ui.open("🕹️ Arcade")
	v.add_child(ui.mk_lbl("Play for fun and win a few coins!", 17, Color("#8a8aa0")))
	var gg = GridContainer.new()
	gg.columns = 2
	gg.add_theme_constant_override("h_separation", 8)
	gg.add_theme_constant_override("v_separation", 8)
	gg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(gg)
	var cols = [ui.PURPLE, ui.BLUE, ui.GREEN, ui.YELLOW]
	for i in G.ARCADE.size():
		var a = G.ARCADE[i]
		var gid: String = a[1]
		gg.add_child(ui.mk_btn(a[0] + ("  👫" if a[2] != "" else ""), cols[(i + i / 2) % 4], func(): game_intro(gid), 20, Vector2(250, 54)))
	v.add_child(ui.mk_lbl("👫 = you can also play it with friends, from the 👫 button", 15, Color("#8a8aa0"), 500.0))


# --- Mini-game instructions and results ---

func game_intro(gid: String) -> void:
	var g = Games.make(gid)
	var v = ui.open(g.title)
	var pic: Control
	if g.pet:
		pic = ui.mk_pic(Vector2(180, 130), func(ci): Pets.draw_pet(ci, G.my_pet(), Art.xf(80, 118, 1.5)))
	else:
		pic = ui.mk_pic(Vector2(180, 190), func(ci): Characters.draw_char(ci, G.in_uniform(gid), Art.xf(90, 184, 0.9)))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	v.add_child(ui.mk_lbl(g.how, 18 if g.how.length() > 150 else 20, ui.INK, 470.0))
	# some games ask how hard they should be
	if G.LEVELED.has(gid):
		var lh = ui.hbox(8)
		v.add_child(lh)
		for i in 3:
			lh.add_child(ui.mk_btn(G.LEVEL_NAMES[i], ui.YELLOW if G.level(gid) == i else Color.WHITE, func():
				G.set_level(gid, i)
				game_intro(gid), 18, Vector2(150, 46)))
	var b = ui.mk_btn("▶ Start!", ui.GREEN, func(): ui.main.start_game(gid), 26, Vector2(220, 60))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)


func result(gid: String, g, coins: int, bonus := 0) -> void:
	var v = ui.open("", false)
	var party = gid.begins_with("p_")
	if party:
		# a play-together game says who won instead of a score
		v.add_child(ui.mk_lbl(g.end_text if g.end_text != "" else "Thanks for playing!", 32, ui.RED, 460.0))
	else:
		v.add_child(ui.mk_lbl("Great job! 🎉" if g.score > 0 else "Good try!", 36, ui.RED))
		v.add_child(ui.mk_lbl("You scored %d ⭐" % g.score, 22))
	v.add_child(ui.mk_lbl("+%d 🪙" % (coins + bonus), 48, Color("#e0a020")))
	if bonus > 0:
		v.add_child(ui.mk_lbl("😊 Happy bonus: +%d" % bonus, 18, Color("#4a9a5a")))
	if g.fun > 0:
		v.add_child(ui.mk_lbl("🎈 That was fun!", 18, Color("#4a9a5a")))
	var h = ui.hbox(12)
	v.add_child(h)
	if party:
		# playing again means asking the friends again
		if Net.online and not Net.friends.is_empty():
			h.add_child(ui.mk_btn("🔁 Ask again", ui.YELLOW, func():
				ui.main.leave_game()
				Party.invite(gid), 22, Vector2(190, 56)))
	else:
		h.add_child(ui.mk_btn("🔁 Again", ui.YELLOW, func(): ui.main.start_game(gid), 22, Vector2(170, 56)))
	h.add_child(ui.mk_btn("✔ Done", ui.GREEN, func(): ui.main.leave_game(), 22, Vector2(170, 56)))

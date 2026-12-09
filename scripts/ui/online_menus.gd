extends Node
## Friends, multiplayer invitations, and player profiles.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")

var ui

var code_edit: LineEdit
var prof_new := true    # profile screen: making a new profile, or opening an old one
var prof_name: LineEdit
var prof_pin: LineEdit
var _prof_keep := ["", ""]   # what was typed, kept while the screen is rebuilt
var prof_test := false  # test helper: show the profile button without a server
var web_test := false  # test helper: show the browser layout of the friends screen


func _init(game_ui) -> void:
	ui = game_ui


# --- Play together ---

func _emote(e: String) -> void:
	ui.close()
	Net.send_emote(e)


## One tap on the code keypad. "" rubs out the last letter.
func _code_key(k: String) -> void:
	if k == "":
		code_edit.text = code_edit.text.substr(0, code_edit.text.length() - 1)
	elif code_edit.text.length() < 9:
		code_edit.text += k


func friends_screen() -> void:
	if not G.online_allowed():
		return
	var v = ui.open("👫 Play together", true, Vector2(530, 402) if Net.online else Vector2.ZERO, "friends")
	if Net.joining:
		v.add_child(ui.mk_lbl("Looking for the game...", 22, ui.INK, 420.0))
		v.add_child(ui.mk_btn("Stop", Color.WHITE, func(): Net.leave(), 20, Vector2(160, 50)))
		return
	if not Net.online:
		# in a browser (iPad) there is no same-Wi-Fi game, and the code is typed on a keypad
		var web = OS.has_feature("web") or web_test
		v.add_child(ui.mk_lbl("One player starts a game and shares the code." if web else "Walk around town with friends.\nOne player starts a game and shares the code.", 18, ui.INK, 520.0))
		var sh = ui.hbox(10)
		sh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(sh)
		if not web:
			sh.add_child(ui.mk_btn("🏠 Same Wi-Fi game", ui.GREEN, func(): Net.host(), 20, Vector2(250, 58)))
		if Net.server_url() != "" or web_test:
			sh.add_child(ui.mk_btn("🌍 Start an online game" if web else "🌍 Online game", ui.BLUE, func(): Net.host_online(), 20, Vector2(320 if web else 250, 52 if web else 58)))
		v.add_child(ui.mk_lbl("or type a friend's code:", 18, Color("#8a8aa0")))
		var h = ui.hbox(10)
		v.add_child(h)
		code_edit = LineEdit.new()
		code_edit.placeholder_text = "CODE"
		code_edit.max_length = 11
		code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
		code_edit.custom_minimum_size = Vector2(240, 56)
		code_edit.add_theme_font_size_override("font_size", 28)
		code_edit.add_theme_stylebox_override("normal", ui.sbox(Color.WHITE, 16, 10))
		code_edit.add_theme_stylebox_override("focus", ui.sbox(Color("#fff6cf"), 16, 10))
		code_edit.add_theme_color_override("font_color", ui.INK)
		code_edit.add_theme_color_override("font_placeholder_color", Color("#b8b8c8"))
		code_edit.text_submitted.connect(func(s): Net.join(s))
		h.add_child(code_edit)
		h.add_child(ui.mk_btn("Join ▶", ui.BLUE, func(): Net.join(code_edit.text), 22, Vector2(130, 56)))
		if web:
			code_edit.editable = false
			code_edit.virtual_keyboard_enabled = false
			code_edit.add_theme_stylebox_override("read_only", ui.sbox(Color.WHITE, 16, 10))
			code_edit.add_theme_color_override("font_uneditable_color", ui.INK)
			code_edit.custom_minimum_size = Vector2(200, 56)
			h.add_child(ui.mk_btn("⬅",Color.WHITE, _code_key.bind(""), 22, Vector2(64, 56)))
			h.move_child(h.get_child(2), 1)
			var grid = GridContainer.new()
			grid.columns = 8
			grid.add_theme_constant_override("h_separation", 6)
			grid.add_theme_constant_override("v_separation", 6)
			grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(grid)
			var keys = Net.ALPHA.split("")
			keys.sort()
			for k in keys:
				grid.add_child(ui.mk_btn(k, Color.WHITE, _code_key.bind(k), 19, Vector2(52, 40)))
			return
		# grown-ups: where the online server lives (empty = online play is off)
		var gh = ui.hbox(8)
		gh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(gh)
		gh.add_child(ui.mk_lbl("Grown-ups: online server", 14, Color("#8a8aa0")))
		var se = LineEdit.new()
		se.text = Net.server
		se.placeholder_text = "address (empty = off)"
		se.max_length = 80
		se.custom_minimum_size = Vector2(230, 36)
		se.add_theme_font_size_override("font_size", 15)
		se.add_theme_stylebox_override("normal", ui.sbox(Color.WHITE, 10, 6))
		se.add_theme_stylebox_override("focus", ui.sbox(Color("#fff6cf"), 10, 6))
		se.add_theme_color_override("font_color", ui.INK)
		se.add_theme_color_override("font_placeholder_color", Color("#b8b8c8"))
		se.text_submitted.connect(func(s): Net.set_server(s))
		gh.add_child(se)
		gh.add_child(ui.mk_btn("Save", Color.WHITE, func(): Net.set_server(se.text), 15, Vector2(70, 36)))
		return
	if Net.hosting:
		v.add_child(ui.mk_lbl("Your %s code. Friends tap 👫 and type it in:" % ("online" if Net.mode == "net" else "Wi-Fi"), 18, Color("#8a8aa0")))
		var cut = 3 if Net.mode == "net" else Net.code.length() - 2
		var cl = ui.mk_lbl(Net.code.substr(0, cut) + " " + Net.code.substr(cut), 54, ui.BLUE)
		v.add_child(cl)
	var names = [G.me().name + " (you)"]
	for id in Net.friends:
		names.append(Net.friends[id].name)
	v.add_child(ui.mk_lbl("In this game:  " + ",  ".join(names) if names.size() > 1 else "Waiting for friends to join...", 19, ui.INK, 470.0))
	# games that only exist when friends are here
	if not Net.friends.is_empty():
		v.add_child(ui.mk_lbl("🎲 Play a game together:", 17, Color("#8a8aa0")))
		var gg = GridContainer.new()
		gg.columns = 2
		gg.add_theme_constant_override("h_separation", 8)
		gg.add_theme_constant_override("v_separation", 6)
		gg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(gg)
		for gid in Party.GAMES:
			var pg = Party.GAMES[gid]
			gg.add_child(ui.mk_btn("%s %s" % [pg.icon, pg.name], ui.YELLOW, Party.invite.bind(gid), 16, Vector2(236, 38)))
	# the emotes and the stop button share a row, so the screen fits on a phone
	var eh = ui.hbox(8)
	v.add_child(eh)
	for e in Net.EMOTES:
		eh.add_child(ui.mk_btn(e, Color.WHITE, _emote.bind(e), 26, Vector2(64, 52)))
	eh.add_child(ui.mk_btn("Stop playing\ntogether", ui.RED, func(): Net.leave(), 14, Vector2(150, 52)))


# --- Play-together games: asking and being asked ---

func _party_changed() -> void:
	match Party.phase:
		"inviting", "waiting":
			party_wait()
		"invited":
			party_invited()
		"":
			if ui._screen == "party":
				ui.close()


func party_wait() -> void:
	var pg = Party.GAMES[Party.sess.g]
	var v = ui.open("%s %s" % [pg.icon, pg.name], false, Vector2.ZERO, "party")
	if Party.phase == "inviting":
		v.add_child(ui.mk_lbl("Asking your friends to play...", 22, ui.INK, 420.0))
		var n = Party.sess.players.size()
		if pg.max > 2:
			v.add_child(ui.mk_lbl("%d of up to %d players are in." % [n, pg.max], 18, Color("#8a8aa0")))
		var h = ui.hbox(10)
		v.add_child(h)
		if pg.max > 2 and n >= 2:
			h.add_child(ui.mk_btn("▶ Start now", ui.GREEN, func(): Party._go(), 20, Vector2(190, 52)))
		h.add_child(ui.mk_btn("Stop", Color.WHITE, func(): Party.cancel(), 20, Vector2(140, 52)))
	else:
		v.add_child(ui.mk_lbl("You're in! Waiting for the game to start...", 22, ui.INK, 420.0))
		var b = ui.mk_btn("Stop", Color.WHITE, func(): Party.cancel(), 20, Vector2(140, 52))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)


func party_invited() -> void:
	var pg = Party.GAMES[Party.sess.g]
	var who = Party.sess.host
	var v = ui.open("", false, Vector2.ZERO, "party")
	var pic = ui.mk_pic(Vector2(150, 150), func(ci): Characters.draw_char(ci, Party.char_of(who), Art.xf(75, 144, 0.72)))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	v.add_child(ui.mk_lbl("%s wants to play\n%s %s!" % [Party.name_of(who), pg.icon, pg.name], 26, ui.INK, 440.0))
	var h = ui.hbox(12)
	v.add_child(h)
	h.add_child(ui.mk_btn("✔ Play!", ui.GREEN, func(): Party.accept(), 24, Vector2(190, 60)))
	h.add_child(ui.mk_btn("Not now", Color.WHITE, func(): Party.cancel(), 20, Vector2(150, 60)))


# --- Profile ---

func _prof_key(k: String) -> void:
	if k == "<name":
		prof_name.text = prof_name.text.substr(0, prof_name.text.length() - 1)
	elif k == "<pin":
		prof_pin.text = prof_pin.text.substr(0, prof_pin.text.length() - 1)
	elif k.is_valid_int():
		if prof_pin.text.length() < 4:
			prof_pin.text += k
	elif prof_name.text.length() < 12:
		prof_name.text += k


func _prof_box(hint: String, w: float) -> LineEdit:
	var e = LineEdit.new()
	e.placeholder_text = hint
	e.editable = false
	e.virtual_keyboard_enabled = false
	e.focus_mode = Control.FOCUS_NONE
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(w, 48)
	e.add_theme_font_size_override("font_size", 22)
	e.add_theme_stylebox_override("read_only", ui.sbox(Color.WHITE, 14, 8))
	e.add_theme_color_override("font_uneditable_color", ui.INK)
	e.add_theme_color_override("font_placeholder_color", Color("#b8b8c8"))
	return e


func _prof_go() -> void:
	if prof_name.text.length() < 2 or prof_pin.text.length() != 4:
		Prof.msg = Prof.WHY["bad"]
		_prof_keep = [prof_name.text, prof_pin.text]
		profile_screen()
	elif prof_new:
		_prof_keep = [prof_name.text, prof_pin.text]
		Prof.create(prof_name.text, prof_pin.text)
	else:
		_prof_keep = [prof_name.text, prof_pin.text]
		Prof.sign_in(prof_name.text, prof_pin.text)


func profile_screen() -> void:
	if not G.online_allowed():
		return
	var v = ui.open("☁️ My profile", false, Vector2.ZERO, "profile")
	v.add_theme_constant_override("separation", 8)
	var tabs = ui.hbox(8)
	v.add_child(tabs)
	tabs.add_child(ui.mk_btn("🌱 I'm new", ui.YELLOW if prof_new else Color.WHITE, func():
		prof_new = true
		Prof.msg = ""
		profile_screen(), 18, Vector2(190, 44)))
	tabs.add_child(ui.mk_btn("🔑 I have a profile", Color.WHITE if prof_new else ui.YELLOW, func():
		prof_new = false
		Prof.msg = ""
		profile_screen(), 18, Vector2(210, 44)))
	var row = ui.hbox(6)
	v.add_child(row)
	prof_name = _prof_box("NAME", 210)
	prof_pin = _prof_box("4 numbers", 130)
	prof_name.text = _prof_keep[0]
	prof_pin.text = _prof_keep[1]
	row.add_child(prof_name)
	row.add_child(ui.mk_btn("⬅", Color.WHITE, _prof_key.bind("<name"), 18, Vector2(50, 48)))
	row.add_child(prof_pin)
	row.add_child(ui.mk_btn("⬅", Color.WHITE, _prof_key.bind("<pin"), 18, Vector2(50, 48)))
	var letters = GridContainer.new()
	letters.columns = 9
	letters.add_theme_constant_override("h_separation", 5)
	letters.add_theme_constant_override("v_separation", 5)
	letters.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(letters)
	for k in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
		letters.add_child(ui.mk_btn(k, Color.WHITE, _prof_key.bind(k), 18, Vector2(50, 38)))
	var nums = ui.hbox(5)
	v.add_child(nums)
	for k in "1234567890":
		nums.add_child(ui.mk_btn(k, Color("#e4f0fa"), _prof_key.bind(k), 18, Vector2(45, 38)))
	if Prof.busy:
		v.add_child(ui.mk_lbl("One moment...", 16, Color("#8a8aa0")))
	elif Prof.msg != "":
		v.add_child(ui.mk_lbl(Prof.msg, 16, ui.RED, 500.0))
	else:
		v.add_child(ui.mk_lbl("Pick a name and a secret number you will remember." if prof_new else "Type your name and your secret number.", 16, Color("#8a8aa0")))
	var h = ui.hbox(10)
	v.add_child(h)
	h.add_child(ui.mk_btn("Back", Color.WHITE, func():
		_prof_keep = ["", ""]
		Prof.msg = ""
		ui.menus.title_screen(), 18, Vector2(120, 50)))
	var go_b = ui.mk_btn("✔ Make my profile" if prof_new else "✔ Open my profile", ui.GREEN, _prof_go, 20, Vector2(260, 50))
	go_b.disabled = Prof.busy
	h.add_child(go_b)


func _prof_changed() -> void:
	if ui._screen == "profile":
		if Prof.who != "":
			_prof_keep = ["", ""]
			ui.menus.title_screen()
		else:
			if is_instance_valid(prof_name):
				_prof_keep = [prof_name.text, prof_pin.text]
			profile_screen()
	elif ui._screen == "title":
		ui.menus.title_screen()

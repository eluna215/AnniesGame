extends Node
## Character selection, creation, and editing.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")

const TABS := {
	"Skin": [["skin", "color", "skin"]],
	"Hair": [
		["hair", "head", "hair"],
		["hairColor", "color", "hairColor"],
	],
	"Face": [
		["eyes", "head", "eyes"],
		["mouth", "head", "mouth"],
		["face", "head", "face"],
	],
	"Clothes": [
		["top", "body", "top"],
		["topColor", "color", "colors"],
		["bottom", "body", "bottom"],
		["bottomColor", "color", "colors"],
		["shoes", "color", "colors"],
	],
	"Extras": [
		["hat", "head", "hat"],
		["glasses", "head", "glasses"],
		["acc", "body", "acc"],
	],
}
const ROW_LABEL := {
	"skin": "Skin", "hair": "Hair style", "hairColor": "Hair color", "eyes": "Eyes", "mouth": "Mouth",
	"top": "Top", "topColor": "Top color", "bottom": "Bottoms", "bottomColor": "Bottoms color",
	"shoes": "Shoes", "hat": "Hat", "glasses": "Glasses", "face": "Cheeks", "acc": "Extras",
}

var ui

# Character creator state
var cr_c := {}
var cr_idx := -1
var cr_tab := "Skin"
var cr_done: Callable
var cr_prev: Control
var cr_name: LineEdit
var cr_tabs: HBoxContainer
var cr_box: VBoxContainer


func _init(game_ui) -> void:
	ui = game_ui


func char_select(from_city: bool) -> void:
	var v = ui.open("Who's playing?", from_city, Vector2(690, 300), "chars")
	var f = ui.flow()
	v.add_child(f)
	var chars = G.save.chars
	for i in chars.size():
		var c = chars[i]
		var pic = ui.mk_pic(Vector2(130, 150), func(ci): Characters.draw_char(ci, c, Art.xf(65, 142, 0.78)))
		var row = ui.hbox(4)
		row.add_child(ui.mk_btn("✏️", Color.WHITE, func(): creator(i, func(): char_select(from_city)), 16, Vector2(48, 40)))
		row.add_child(ui.mk_btn("🗑️", Color.WHITE, func(): _delete_char(i, from_city), 16, Vector2(48, 40)))
		var play_b = ui.mk_btn("▶ Play", ui.GREEN, func():
			G.save.active = i
			G.save_game()
			ui.main.start_city(), 20)
		f.add_child(ui.card(pic, c.name, [play_b, row], 150.0))
	if chars.size() < G.MAX_CHARS:
		var pic = ui.mk_pic(Vector2(130, 150), func(ci): Art.txt(ci, "➕", 65, 75, 54, Color.WHITE))
		f.add_child(ui.card(pic, "New friend", [ui.mk_btn("Create", ui.BLUE, func(): creator(-1, func(): ui.main.start_city()), 20)], 150.0))


func _delete_char(i: int, from_city: bool) -> void:
	var nm = G.save.chars[i].name
	ui.confirm("Say goodbye to %s?" % nm, "🗑️ Delete", func():
		G.save.chars.remove_at(i)
		G.save.active = 0
		G.save_game()
		if G.save.chars.is_empty():
			creator(-1, func(): ui.main.start_city())
		else:
			ui.main.refresh_all()
			char_select(from_city))


func creator(idx: int, done: Callable) -> void:
	cr_idx = idx
	cr_done = done
	cr_tab = "Skin"
	cr_c = G.random_char() if idx < 0 else G.save.chars[idx].duplicate()
	var v = ui.open("Make your character" if idx < 0 else "Change your look", false)
	var h = ui.hbox(16)
	v.add_child(h)
	var left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	h.add_child(left)
	cr_prev = ui.mk_pic(Vector2(200, 246), func(ci): Characters.draw_char(ci, cr_c, Art.xf(100, 238, 1.18)))
	left.add_child(cr_prev)
	cr_name = LineEdit.new()
	cr_name.placeholder_text = "Name"
	cr_name.max_length = 12
	cr_name.text = cr_c.name
	cr_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr_name.custom_minimum_size = Vector2(200, 44)
	cr_name.add_theme_stylebox_override("normal", ui.sbox(Color.WHITE, 14, 8))
	cr_name.add_theme_stylebox_override("focus", ui.sbox(Color("#fff3c4"), 14, 8))
	cr_name.add_theme_color_override("font_color", ui.INK)
	cr_name.add_theme_color_override("font_placeholder_color", Color("#aaaabb"))
	left.add_child(cr_name)
	left.add_child(ui.mk_btn("🎲 Surprise me", ui.PURPLE, func():
		cr_c = G.random_char()
		_cr_opts(), 18))
	var right = VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	h.add_child(right)
	cr_tabs = ui.hbox(6)
	right.add_child(cr_tabs)
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(480, 262)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	cr_box = VBoxContainer.new()
	cr_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr_box.add_theme_constant_override("separation", 6)
	sc.add_child(cr_box)
	var done_b = ui.mk_btn("✔ Done", ui.GREEN, _cr_finish, 24, Vector2(220, 54))
	done_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(done_b)
	_cr_opts()


func _cr_opts() -> void:
	for c in cr_tabs.get_children():
		c.queue_free()
	for c in cr_box.get_children():
		c.queue_free()
	cr_prev.queue_redraw()
	for tname in TABS:
		cr_tabs.add_child(ui.mk_btn(tname, ui.YELLOW if tname == cr_tab else Color.WHITE, func():
			cr_tab = tname
			_cr_opts(), 17, Vector2(0, 40)))
	for row in TABS[cr_tab]:
		var key: String = row[0]
		var kind: String = row[1]
		var lbl = ui.mk_lbl(ROW_LABEL[key], 16, Color("#8a8aa0"))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cr_box.add_child(lbl)
		var f = ui.flow()
		cr_box.add_child(f)
		for val in G.OPT[row[2]]:
			var cc = cr_c.duplicate()
			cc[key] = val
			# don't let a hat or glasses hide the thing being chosen
			if key == "hair" or key == "hairColor":
				cc["hat"] = "none"
			if key == "eyes":
				cc["glasses"] = "none"
			var locked = G.WEAR.has(key) and not G.owns(key, val)
			var size = Vector2(50, 50) if kind == "color" else Vector2(72, 78)
			var fn: Callable
			if kind == "color":
				fn = func(ci):
					Art.circ(ci, 25, 23, 19, Color(0, 0, 0, 0.14))
					Art.circ(ci, 25, 23, 17, Color(val))
			elif kind == "head":
				fn = func(ci): Characters.draw_char(ci, cc, Art.xf(36, 116, 0.6))
			else:
				fn = func(ci): Characters.draw_char(ci, cc, Art.xf(36, 72, 0.42))
			f.add_child(ui.opt_btn(cr_c.get(key, "none") == val, locked, size, fn, func():
				if locked:
					G.say("🔒 You can buy that at the Clothes Shop!")
					return
				cr_c[key] = val
				_cr_opts()))


func _cr_finish() -> void:
	var nm = cr_name.text.strip_edges()
	if nm == "":
		nm = "Kid %d" % (G.save.chars.size() + (1 if cr_idx < 0 else 0))
	cr_c.name = nm
	if cr_idx < 0:
		G.save.chars.append(cr_c)
		G.save.active = G.save.chars.size() - 1
	else:
		G.save.chars[cr_idx] = cr_c
	G.save_game()
	ui.main.refresh_all()
	cr_done.call()

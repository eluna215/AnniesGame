extends CanvasLayer
## Everything that sits on top of the game: the HUD (coins, clock, mini map, arrows)
## and every menu (character creator, shops, pet adoption, coin shop, results).

const Venue = preload("res://scripts/ui/venue.gd")
const Art = preload("res://scripts/draw/art.gd")
const Preview = preload("res://scripts/draw/preview.gd")
const Games = preload("res://scripts/minigames/games.gd")
const Books = preload("res://scripts/ui/books.gd")
const ArtGames = preload("res://scripts/minigames/games_art.gd")
const TinyDoors = preload("res://scripts/draw/tiny_doors.gd")
const TownStickerArt = preload("res://scripts/draw/town_stickers.gd")
const GiftAnimation = preload("res://scripts/ui/gift_animation.gd")
const TownOutdoors = preload("res://scripts/ui/town_outdoors.gd")
const ParentSettings = preload("res://scripts/ui/parent_settings.gd")
const AdventureData = preload("res://scripts/world/adventure_data.gd")

const YELLOW := Color("#ffd93d")
const GREEN := Color("#6bcb77")
const BLUE := Color("#4d96ff")
const RED := Color("#ff6b6b")
const PURPLE := Color("#9b5de5")
const INK := Color("#283449")
const CREAM := Color("#fffaf2")
const SCRIM := Color(0.09, 0.13, 0.24, 0.55)
const BUTTON_INK := Color("#09111d")

const TABS := {
	"Skin": [["skin", "color", "skin"]],
	"Hair": [["hair", "head", "hair"], ["hairColor", "color", "hairColor"]],
	"Face": [["eyes", "head", "eyes"], ["mouth", "head", "mouth"], ["face", "head", "face"]],
	"Clothes": [["top", "body", "top"], ["topColor", "color", "colors"], ["bottom", "body", "bottom"], ["bottomColor", "color", "colors"], ["shoes", "color", "colors"]],
	"Extras": [["hat", "head", "hat"], ["glasses", "head", "glasses"], ["acc", "body", "acc"]],
}
const ROW_LABEL := {
	"skin": "Skin", "hair": "Hair style", "hairColor": "Hair color", "eyes": "Eyes", "mouth": "Mouth",
	"top": "Top", "topColor": "Top color", "bottom": "Bottoms", "bottomColor": "Bottoms color",
	"shoes": "Shoes", "hat": "Hat", "glasses": "Glasses", "face": "Cheeks", "acc": "Extras",
}
var settings: ParentSettings

var main
var root: Control
var hud: Control
var coin_btn: Button
var clock_btn: Button
var sound_btn: Button
var needs_pic: Control
var goals_btn: Button
var more_btn: Button
var _friends_online := false
var code_edit: LineEdit
var prof_new := true    # profile screen: making a new profile, or opening an old one
var prof_name: LineEdit
var prof_pin: LineEdit
var _prof_keep := ["", ""]   # what was typed, kept while the screen is rebuilt
var prof_test := false  # test helper: show the profile button without a server
var web_test := false  # test helper: show the browser layout of the friends screen
var _shop_tab := "hat"
var btn_l: Button
var btn_r: Button
var btn_jump: Button
var mall_hint: PanelContainer
var mall_hint_text: Label
var actions: HBoxContainer
var actions_key := "?"
var toasts: VBoxContainer
var _hint := ""
var _notice: Label
var _gifts: Node2D
var tray: PanelContainer
var modal: Control
var fade_rect: ColorRect
var mode := "menu"
var _scroll: ScrollContainer
var _screen := ""
var _motion_query

# character creator state
var cr_c := {}
var cr_idx := -1
var cr_tab := "Skin"
var cr_done: Callable
var cr_prev: Control
var cr_name: LineEdit
var cr_tabs: HBoxContainer
var cr_box: VBoxContainer


# ================================================================ helpers

func sbox(col: Color, radius := 16, pad := 10, edge := true) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	if edge:
		s.border_width_bottom = 4
		s.border_color = Color(col.darkened(0.2), col.a)
	return s


func mk_btn(text: String, col: Color, cb: Callable, fs := 18, minsize := Vector2(0, 44)) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = minsize
	b.focus_mode = Control.FOCUS_NONE
	_style_btn(b, col)
	b.add_theme_font_size_override("font_size", fs)
	if cb.is_valid():
		b.pressed.connect(func():
			Snd.sfx("tap")
			cb.call())
	return b


func _style_btn(b: Button, col: Color) -> void:
	var hover := col.lightened(0.08)
	var pressed := col.darkened(0.12)
	var disabled := col.lerp(Color("#d5d5dd"), 0.6)
	b.add_theme_stylebox_override("normal", sbox(col))
	b.add_theme_stylebox_override("hover", sbox(hover))
	var down := sbox(pressed)
	down.border_width_bottom = 2
	down.set_content_margin(SIDE_TOP, 12)
	down.set_content_margin(SIDE_BOTTOM, 8)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("disabled", sbox(disabled))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var backgrounds := {"font_color": col, "font_hover_color": hover, "font_pressed_color": pressed,
		"font_focus_color": col, "font_disabled_color": disabled}
	for key in backgrounds:
		var background: Color = backgrounds[key]
		b.add_theme_color_override(key, Color.WHITE if background.get_luminance() < 0.19 else BUTTON_INK)


func reduced_motion() -> bool:
	return G.reduced_motion() or (_motion_query != null and _motion_query.matches)


func _center_pivot(control: Control) -> void:
	control.resized.connect(func(): control.pivot_offset = control.size * 0.5)
	control.pivot_offset = control.size * 0.5


func mk_lbl(text: String, fs := 18, col := INK, wrap_w := 0.0) -> Label:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if wrap_w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap_w
	return l


func mk_pic(size: Vector2, f: Callable) -> Control:
	var p = Preview.new()
	p.custom_minimum_size = size
	p.fn = f
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func hbox(sep := 8) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h


func flow() -> HFlowContainer:
	var f = HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return f


## A square button with a little drawing inside (used for options and swatches).
func opt_btn(selected: bool, locked: bool, size: Vector2, draw_fn: Callable, cb: Callable) -> Button:
	var b = Button.new()
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	_style_btn(b, Color("#e4f0fa"))
	if selected:
		# a bright ring, so the picture inside keeps its own colors
		for st in ["normal", "hover", "pressed"]:
			var ring = sbox(Color("#f6dfa0") if st == "pressed" else Color("#fff6cf"), 16, 10, false)
			ring.set_border_width_all(4)
			ring.border_color = Color("#ffb400")
			b.add_theme_stylebox_override(st, ring)
	var p = mk_pic(size, draw_fn)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(p)
	if locked:
		var l = mk_lbl("🔒", 16)
		l.position = Vector2(size.x - 26, 2)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	b.pressed.connect(func():
		Snd.sfx("tap")
		cb.call())
	return b


func card(pic: Control, title: String, btns: Array, width := 150.0) -> PanelContainer:
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", sbox(Color.WHITE, 18, 8))
	pc.custom_minimum_size.x = width
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	# a soft tinted backdrop so white things (bunnies, fridges, halos) still show up
	var back = PanelContainer.new()
	back.add_theme_stylebox_override("panel", sbox(Color("#e4f0fa"), 14, 0, false))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(pic)
	v.add_child(back)
	if title != "":
		v.add_child(mk_lbl(title, 16))
	for b in btns:
		v.add_child(b)
	return pc


# ==================================================================== HUD

func _ready() -> void:
	get_viewport().size_changed.connect(_refresh_map_layout, CONNECT_DEFERRED)
	settings = ParentSettings.new(self)
	add_child(settings)
	layer = 10
	if OS.has_feature("web"):
		_motion_query = JavaScriptBridge.get_interface("window").matchMedia("(prefers-reduced-motion: reduce)")
	var th = Theme.new()
	th.default_font = Art.font()
	th.default_font_size = 18
	root = Control.new()
	root.theme = th
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_hud()
	_gifts = Node2D.new()
	root.add_child(_gifts)
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.visible = false
	root.add_child(modal)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.1, 0.12, 0.3, 0.0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)
	root.move_child(toasts, -1)   # messages stay readable on top of open menus
	G.changed.connect(refresh)
	G.emoji_font_changed.connect(func(): root.theme.default_font = Art.font())
	G.toast.connect(show_toast)


func _spacer() -> Control:
	var s = Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)

	var top = HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 10
	top.offset_top = 8
	top.offset_right = -10
	top.offset_bottom = 56
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 6)
	hud.add_child(top)

	coin_btn = mk_btn("🪙 0", Color.WHITE, coin_shop, 20, Vector2(118, 46))
	top.add_child(coin_btn)
	clock_btn = mk_btn("", Color.WHITE, Callable(), 17, Vector2(128, 46))
	clock_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(clock_btn)

	# how hungry, sleepy and bored the character is
	var np = mk_btn("", Color.WHITE, needs_info, 18, Vector2(216, 46))
	top.add_child(np)
	needs_pic = mk_pic(Vector2(204, 30), _draw_needs)
	needs_pic.position = Vector2(8, 6)
	np.add_child(needs_pic)
	top.add_child(_spacer())

	goals_btn = mk_btn("", GREEN, goals_screen, 20, Vector2(94, 46))
	goals_btn.tooltip_text = "Daily Goals"
	var goal_icon := mk_pic(Vector2(22, 26), _draw_goals_icon)
	goal_icon.position = Vector2(16, 10)
	goals_btn.add_child(goal_icon)
	top.add_child(goals_btn)
	top.add_child(mk_btn("🗺️ Map", YELLOW, map_screen, 20, Vector2(104, 46)))
	more_btn = mk_btn("More", Color.WHITE, _more_menu, 18, Vector2(76, 46))
	more_btn.tooltip_text = "Help, friends and scores"
	top.add_child(more_btn)
	Prof.changed.connect(_prof_changed)
	Party.changed.connect(_party_changed)
	Net.changed.connect(func():
		refresh()
		if _screen == "friends":
			friends_screen())
	var character_btn = mk_btn("👤", Color.WHITE, main.character_menu, 20, Vector2(48, 46))
	character_btn.tooltip_text = "Character tray"
	top.add_child(character_btn)
	sound_btn = mk_btn("🔊", Color.WHITE, _toggle_sound, 20, Vector2(48, 46))
	top.add_child(sound_btn)
	for control in top.get_children():
		if control is Button:
			control.custom_minimum_size = control.custom_minimum_size.max(Vector2(54, 54))

	btn_l = _arrow(16, -1)
	btn_r = _arrow(108, 1)
	btn_jump = mk_btn("Jump", Color("#dff5ff"), Callable(), 22, Vector2(92, 64))
	btn_jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_jump.offset_left = -108
	btn_jump.offset_right = -16
	btn_jump.offset_top = -170
	btn_jump.offset_bottom = -106
	btn_jump.tooltip_text = "Jump (Up arrow)"
	btn_jump.accessibility_name = "Jump"
	btn_jump.button_down.connect(_request_jump)
	hud.add_child(btn_jump)

	actions = HBoxContainer.new()
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	actions.offset_left = -640
	actions.offset_top = -78
	actions.offset_right = -16
	actions.offset_bottom = -18
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 10)
	hud.add_child(actions)

	tray = PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.offset_left = 204
	tray.offset_top = -112
	tray.offset_right = -10
	tray.offset_bottom = -10
	tray.add_theme_stylebox_override("panel", sbox(CREAM, 22, 8))
	tray.visible = false
	hud.add_child(tray)

	mall_hint = PanelContainer.new()
	mall_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mall_hint.offset_left = -262
	mall_hint.offset_right = 262
	mall_hint.offset_top = 62
	mall_hint.offset_bottom = 122
	mall_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mall_hint.add_theme_stylebox_override("panel", sbox(CREAM, 18, 8))
	var hint_row := hbox(10)
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mall_hint.add_child(hint_row)
	mall_hint_text = mk_lbl("", 18, INK, 362.0)
	mall_hint_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_row.add_child(mall_hint_text)
	hint_row.add_child(mk_btn("Skip tour", Color("#e4f0fa"), main.mall.finish_intro, 16))
	mall_hint.hide()
	hud.add_child(mall_hint)

	toasts = VBoxContainer.new()
	toasts.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toasts.offset_top = 66
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts)


func _arrow(x: float, dir: int) -> Button:
	var b = mk_btn("", Color(1, 1, 1, 0.9), Callable(), 30, Vector2(80, 80))
	b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b.offset_left = x
	b.offset_right = x + 80
	b.offset_top = -98
	b.offset_bottom = -18
	b.accessibility_name = "Walk left" if dir < 0 else "Walk right"
	b.add_child(mk_pic(Vector2(80, 80), _draw_control_arrow.bind(Vector2(40, 39), dir * PI * 0.5)))
	b.button_down.connect(func(): G.move = dir)
	b.button_up.connect(func():
		if G.move == dir:
			G.move = 0)
	hud.add_child(b)
	return b


func _draw_control_arrow(ci: CanvasItem, center: Vector2, angle: float) -> void:
	ci.draw_set_transform(center, angle)
	Art.polyf(ci, [0, -14, 14, 0, 10, 4, 3.5, -2, 3.5, 12, -3.5, 12, -3.5, -2, -10, 4, -14, 0], Color("#2e5672"))
	ci.draw_set_transform(Vector2.ZERO)


func _draw_goals_icon(ci: CanvasItem) -> void:
	Art.rr(ci, 2, 4, 18, 21, 3, BUTTON_INK)
	Art.rr(ci, 4, 6, 14, 17, 2, CREAM)
	Art.rr(ci, 7, 2, 8, 7, 2, BUTTON_INK)
	Art.line(ci, 7, 15, 10, 18, BUTTON_INK, 2)
	Art.line(ci, 10, 18, 15, 12, BUTTON_INK, 2)


func _input(event: InputEvent) -> void:
	# A second finger can jump while the first finger holds a movement button.
	if event is InputEventScreenTouch and event.pressed and btn_jump != null and btn_jump.is_visible_in_tree() and not G.modal:
		var local: InputEventScreenTouch = btn_jump.make_input_local(event)
		if Rect2(Vector2.ZERO, btn_jump.size).has_point(local.position):
			_request_jump()
			get_viewport().set_input_as_handled()


func _request_jump() -> void:
	match mode:
		"city": main.city.request_jump()
		"home": main.home.request_jump()
		"mall": main.mall.request_jump()


func _draw_needs(ci: CanvasItem) -> void:
	if G.is_relaxed():
		Art.txt(ci, "🌿 Relaxed", 102, 15, 20, INK)
		return
	var keys = ["food", "sleep", "fun"]
	for i in 3:
		var v = G.need(keys[i]) / 100.0
		var x = i * 68.0
		Art.txt(ci, G.NEED_ICON[keys[i]], x + 11, 15, 17, Color.WHITE)
		Art.rr(ci, x + 24, 9, 40, 12, 6, Color("#e3e6ee"))
		var col = GREEN if v > 0.5 else (YELLOW if v > 0.25 else RED)
		Art.rr(ci, x + 24, 9, max(12.0, 40.0 * v), 12, 6, col)


# ============================================================== town map

func _here_id() -> String:
	if mode == "home":
		return main.home.place_id
	if mode == "mall":
		return "mall"
	var here = ""
	var best = 260.0
	for b in G.places:
		if abs(b.x - main.city.px) < best:
			best = abs(b.x - main.city.px)
			here = b.id
	return here

## Destinations stay in street order. A separate walking mode keeps the outdoor route available.
const MAP_W := 840.0
const MAP_ROW := 100.0
var _walk_map := false
var _map_focus := ""
var _map_scroll: ScrollContainer
var _recent_places: Array[String] = []
const DOWNTOWN_SECTIONS := [
	["School row", "school", Color("#bee9ae")],
	["Mall row", "mall", Color("#bdebe3")],
	["Bakery row", "bakery", Color("#ffdfcc")],
]


func _map_columns() -> int:
	return 4 if get_viewport().get_visible_rect().size.aspect() < 1.0 else 6


func _map_spots() -> Dictionary:
	var spots := {}
	var y := 0.0
	for lvl in G.DISTRICTS:
		var places := G.places.filter(func(place): return place.lvl == lvl)
		var cols := mini(_map_columns(), places.size())
		y += 47.0
		for i in places.size():
			spots[places[i].id] = Vector2((i % cols + 0.5) * MAP_W / cols, y + 41.0 + floorf(float(i) / cols) * MAP_ROW)
		y += ceilf(float(places.size()) / cols) * MAP_ROW
	return spots


func _draw_map(ci: CanvasItem, spots: Dictionary, here: String) -> void:
	var colors := ["#bee9ae", "#dce9ff", "#ffe5a8", "#a5d8b2", "#ded2fc"]
	var width := MAP_W / _map_columns()
	var section := 0
	for b in G.places:
		if b.id == "cafe":
			section = 1
		elif b.id == "dance":
			section = 2
		var p: Vector2 = spots[b.id]
		var locked := G.place_locked(b)
		var tint := Color("#e2e7ea") if locked else Color(colors[b.lvl - 1])
		if b.lvl == 1:
			tint = DOWNTOWN_SECTIONS[section][2]
		Art.rr(ci, p.x - width * 0.5 + 3, p.y - 40, width - 6, 94, 16, tint)
		if b.id == _map_focus:
			ci.draw_rect(Rect2(p.x - width * 0.5 + 5, p.y - 38, width - 10, 90), Color("#00816d"), false, 4)
		if b.id == here and not locked:
			Art.circ(ci, p.x, p.y - 4, 36, Color("#ffd93d"))
			Art.circ(ci, p.x, p.y - 4, 32, Color("#fff6cf"))
		Art.miniature(ci, b, p + Vector2(0, 20), Vector2(width - 14, 57))
		if locked:
			var lock_y := p.y + 5.0
			Art.rr(ci, p.x - 4, lock_y - 9, 8, 11, 3, Color("#555b65"))
			Art.rr(ci, p.x - 2, lock_y - 7, 4, 5, 1, Color("#dfe1e3"))
			Art.rr(ci, p.x - 7, lock_y - 4, 14, 10, 3, Color("#555b65"))
		var nm: String = b.get("map_name", b.name).replace(" Beach House", "").replace("'s House", "'s")
		var size := 17 if width > 150 else 15
		while size > 11 and Art.txt_w(nm, size) > width - 13:
			size -= 1
		Art.rr(ci, p.x - width * 0.5 + 7, p.y + 25, width - 14, 25, 10, Color.WHITE)
		Art.txt(ci, nm, p.x, p.y + 37, size, INK)
		if b.has("property") and G.owns_home(b.property):
			Art.star(ci, p.x + 37, p.y - 17, 9, Color("#286954"))
		elif b.has("property"):
			Art.rr(ci, p.x - width * 0.5 + 6, p.y - 38, 54, 19, 7, Color("#ffe182"))
			Art.txt(ci, "For sale", p.x - width * 0.5 + 33, p.y - 28, 12, INK)


func map_screen(focus := "", walk := false) -> void:
	if mode == "mall":
		main.mall.map_opened()
	_walk_map = walk
	_map_focus = focus
	var remaining := _unfound_door_clues().size()
	var shortcuts := hbox(8)
	for id in _recent_places:
		var recent := G.place(id)
		if recent.is_empty() or G.place_locked(recent):
			continue
		var shortcut := mk_btn("Back to " + recent.get("map_name", recent.name), Color.WHITE, _map_tap.bind(recent), 16)
		shortcuts.add_child(shortcut)
	if remaining > 0:
		shortcuts.add_child(mk_btn("Door clues  %d" % remaining, YELLOW, _map_door_clues, 17))
	var v = open("Walk to a place" if walk else "🗺️ Town Map", true, Vector2.ZERO, "map", shortcuts)
	var here = _here_id()
	var spots = _map_spots()
	var scroll := ScrollContainer.new()
	_map_scroll = scroll
	scroll.custom_minimum_size = Vector2(MAP_W + 18, clampf(get_viewport().get_visible_rect().size.y - 182, 320, 950))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	v.add_child(scroll)
	var holder = Control.new()
	holder.custom_minimum_size = Vector2(MAP_W, spots[G.places.back().id].y + 60)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(holder)
	var pic = mk_pic(holder.custom_minimum_size, func(ci): _draw_map(ci, spots, here))
	pic.size = holder.custom_minimum_size
	holder.add_child(pic)
	var last := 0
	var destination: String = focus if spots.has(focus) else here
	var initial := 0
	for b in G.places:
		var p: Vector2 = spots[b.id]
		if last != b.lvl:
			last = b.lvl
			var title: String = G.DISTRICTS[last].name
			if G.place_locked(b):
				title += "   ·   %d coins" % G.DISTRICTS[last].cost
				if last == G.save.cityLevel + 1:
					var need := maxi(0, G.DISTRICTS[last].cost - G.save.coins)
					title += "   ·   %d to go" % need if need > 0 else "   ·   Ready to open"
			var heading := mk_lbl(title, 19)
			heading.position = Vector2(12, p.y - 80)
			holder.add_child(heading)
			if last == G.save.cityLevel + 1:
				heading.add_theme_stylebox_override("normal",sbox(YELLOW,14,6,false))
				heading.position.y -= 6
				var gate := mk_btn("Show gate", YELLOW, _show_gate, 16)
				gate.position = Vector2(MAP_W - 158, p.y - 88)
				holder.add_child(gate)
				if G.is_relaxed():
					var preview := mk_btn("Peek inside", Color.WHITE, func(): _district_preview(0), 16)
					preview.position = Vector2(MAP_W - 300, p.y - 88)
					holder.add_child(preview)
		if b.id == destination:
			initial = maxi(0, int(p.y - 88 if b.lvl > 1 or focus != "" else 0))
		var mb = Button.new()
		mb.text = b.name
		mb.tooltip_text = b.name
		mb.mouse_filter = Control.MOUSE_FILTER_PASS
		mb.flat = true
		mb.focus_mode = Control.FOCUS_NONE
		mb.clip_text = true
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			mb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			mb.add_theme_color_override(k, Color(0, 0, 0, 0))
		var width := MAP_W / _map_columns() - 4
		mb.position = Vector2(p.x - width * 0.5, p.y - 40)
		mb.size = Vector2(width, 94)
		mb.pressed.connect(func():
			Snd.sfx("tap")
			_map_tap(b))
		holder.add_child(mb)
	var landmarks := hbox(8)
	landmarks.position = Vector2(165, 0)
	holder.add_child(landmarks)
	for section in DOWNTOWN_SECTIONS:
		var target: String = section[1]
		landmarks.add_child(mk_btn(section[0], section[2], func(): map_screen(target, walk), 16, Vector2(150, 44)))
	if initial > 0:
		_restore_scroll(scroll, initial)
	var links = hbox(7)
	v.add_child(links)
	links.add_child(mk_btn("Enter places" if walk else "Walk here", GREEN, func():
		var offset := scroll.scroll_vertical
		map_screen(focus, not walk)
		_restore_scroll(_map_scroll, offset), 16))
	var more := mk_btn("More Town", Color.WHITE, func():
		scroll.scroll_vertical = 0 if scroll.scroll_vertical >= 100 else int(spots.hospital.y - 88), 16)
	scroll.get_v_scroll_bar().value_changed.connect(func(value: float):
		more.text = "Back to Downtown" if value >= 100 else "More Town")
	links.add_child(more)
	links.add_child(mk_btn("My Homes", YELLOW, my_homes, 16))
	links.add_child(mk_btn("Weather play", Color.WHITE, func(): load("res://scripts/ui/discovery_play.gd").weather(self), 16))
	links.add_child(mk_btn("Outings", BLUE, func(): load("res://scripts/ui/adventures.gd").index(self), 16))


# A postcard tour in Relaxed play uses the actual street art without moving
# the player, spending coins, starting a visit or changing any unlock flags.
func _district_preview(index: int) -> void:
	var level: int = G.save.cityLevel + 1
	if not G.is_relaxed() or not G.DISTRICTS.has(level):
		return
	var stops := G.places.filter(func(b): return b.lvl == level)
	var place: Dictionary = stops[posmod(index, stops.size())]
	var v := open("A peek at " + G.DISTRICTS[level].name, true, Vector2.ZERO, "town_preview")
	var picture := mk_pic(Vector2(500, 275), func(ci):
		Art.rr(ci, 0, 0, 500, 275, 18, Color("#94d9ff"))
		Art.circ(ci, 61, 45, 24, Color("#ffe296"))
		Art.rr(ci, 0, 225, 500, 50, 14, Color("#b6dda0"))
		var zoom := minf(0.68, 398.0 / place.w)
		ci.draw_set_transform(Vector2(250 - place.x * zoom, 234 - G.GY * zoom), 0, Vector2.ONE * zoom)
		Art.draw_place(ci, place, false)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY))
	picture.clip_contents = true
	v.add_child(picture)
	v.add_child(mk_lbl(place.name, 22))
	var nav := hbox(8)
	v.add_child(nav)
	nav.add_child(mk_btn("Previous", BLUE, func(): _district_preview(index - 1)))
	nav.add_child(mk_btn("Back to map", Color.WHITE, func(): map_screen(place.id, _walk_map)))
	nav.add_child(mk_btn("Next stop", GREEN, func(): _district_preview(index + 1)))


func _show_gate() -> void:
	var gate = G.gates[G.save.cityLevel - 1]
	close()
	main.travel({"x": gate.x - 110.0})
	var left := maxi(0, G.DISTRICTS[gate.lvl].cost - G.save.coins)
	G.say("%d more coins to open %s." % [left, G.DISTRICTS[gate.lvl].name] if left > 0 else "Tap the gate to open it!")


func _refresh_map_layout() -> void:
	if _screen == "map" and is_instance_valid(_map_scroll):
		map_screen(_map_focus, _walk_map)


func _unfound_door_clues() -> Array[String]:
	var missing: Array[String] = []
	for id in G.TINY_DOORS:
		if not G.has_door_sticker(id):
			missing.append(id)
	return missing


func _map_door_clues() -> void:
	var v := open("Tiny door clues", true, Vector2.ZERO, "map_door_clues")
	v.custom_minimum_size.x = 388
	for id in _unfound_door_clues():
		var door: Dictionary = G.TINY_DOORS[id]
		var place := G.place(door.place)
		var district: String = G.DISTRICTS[place.lvl].name
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", sbox(Color("#f6eddf"), 14, 10, false))
		v.add_child(card)
		var details := VBoxContainer.new()
		card.add_child(details)
		var heading := hbox(10)
		heading.alignment = BoxContainer.ALIGNMENT_BEGIN
		details.add_child(heading)
		heading.add_child(mk_lbl(district, 19))
		if G.place_locked(place):
			heading.add_child(mk_lbl("Locked", 14, Color("#685b73")))
		var hint := mk_lbl(door.clue, 18)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		details.add_child(hint)
	var back := mk_btn("Back to map", Color.WHITE, map_screen, 18, Vector2(145, 46))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)


func _map_tap(b: Dictionary) -> void:
	if G.place_locked(b):
		var next = G.DISTRICTS[G.save.cityLevel + 1]
		G.say("Open %s first. Tap Show gate." % next.name)
		_map_scroll.custom_minimum_size.y = clampf(get_viewport().get_visible_rect().size.y - 208, 300, 920)
		_map_scroll.scroll_vertical = int(_map_spots()[G.places.filter(func(p): return p.lvl == G.save.cityLevel + 1)[0].id].y - 88)
		return
	close()
	_recent_places.erase(b.id)
	_recent_places.push_front(b.id)
	if _recent_places.size() > 2:
		_recent_places.pop_back()
	main.travel(b, not _walk_map)


# ================================================= help, needs and goals

func _more_menu() -> void:
	var v = open("More", true, Vector2.ZERO, "more")
	v.add_child(mk_btn("How to play", BLUE, help, 21, Vector2(300, 58)))
	v.add_child(mk_btn("High Scores", YELLOW, high_scores.bind("school", _more_menu), 21, Vector2(300, 58)))
	if G.online_allowed():
		v.add_child(mk_btn("Friends", GREEN, friends_screen, 21, Vector2(300, 58)))


func help() -> void:
	var v = open("👋 How to play", true, Vector2(640, 392), "help")
	var tips = [
		["👆", "Tap to walk, hold ◀ ▶ to steer, and tap Jump to hop."],
		["🏠", "Tap a building to walk to it and go inside."],
		["💼", "Start at the Job Center. Find more jobs at Career Hall by the Uptown gate."],
		["🛍️", "Spend coins at the Mall on clothes, furniture and pets."],
		["🍔", "Keep your character fed, rested and happy to earn bonus coins."],
		["🗺️", "Tap a place on the map to enter. Choose Walk here first to start outside."],
		["⭐", "Tap the clipboard to open Daily Goals and find your High Scores."],
		["🌙", "Visit the Dance Floor at night for music and friendly ghosts!"],
	]
	for tip in tips:
		var h = hbox(12)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		v.add_child(h)
		h.add_child(mk_lbl(tip[0], 26))
		var l = mk_lbl(tip[1], 18, INK, 540.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
	v.add_child(mk_btn("Grown-up settings", Color.WHITE, func(): settings.request_access(help), 18, Vector2(0, 46)))


func needs_info() -> void:
	if G.is_relaxed():
		var relaxed = open("🌿 Relaxed play")
		relaxed.add_child(mk_lbl("Explore at your own pace. Needs are paused, walking stays steady, and jobs earn the happy bonus.", 20, INK, 480.0))
		return
	var v = open("How are you feeling?")
	var rows = [
		["food", "Hungry?", "Get a snack from Vending Machines in the Mall, or eat a meal at the Restaurant."],
		["sleep", "Sleepy?", "Go home and tap Sleep."],
		["fun", "Bored?", "Try the Arcade inside the Mall, the Park, or the Dance Floor at night."],
	]
	for r in rows:
		var val = G.need(r[0])
		var h = hbox(12)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		v.add_child(h)
		h.add_child(mk_lbl(G.NEED_ICON[r[0]], 32))
		var bar = mk_pic(Vector2(120, 26), func(ci):
			Art.rr(ci, 0, 4, 120, 18, 9, Color("#e3e6ee"))
			Art.rr(ci, 0, 4, max(18.0, 120.0 * val / 100.0), 18, 9, GREEN if val > 50.0 else (YELLOW if val > 25.0 else RED)))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		var l = mk_lbl("%s  %s" % [r[1], r[2]], 17, INK, 380.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
	v.add_child(mk_lbl("😊 When all three are more than half full, jobs pay 25% more!", 17, Color("#4a9a5a"), 540.0))


func goals_screen() -> void:
	G.ensure_goals()
	var scores := mk_btn("🏆 High Scores", YELLOW, func(): high_scores("arcade", goals_screen), 17)
	var v = open("Daily Goals", true, Vector2.ZERO, "daily_goals", scores)
	v.add_child(mk_lbl("Finish a goal to win %d 🪙. New goals every day!" % G.GOAL_REWARD, 17, Color("#8a8aa0")))
	var suggestions := {"job":"jobs", "class":"school", "visit":"house1", "talk":"library", "eat":"cafe", "arcade":"mall", "pet":"park", "shop":"mall"}
	for g in G.save.goals.list:
		var pc = PanelContainer.new()
		pc.add_theme_stylebox_override("panel", sbox(Color("#d8f5c8") if g.done else Color.WHITE, 16, 12))
		pc.custom_minimum_size = Vector2(460, 0)
		v.add_child(pc)
		var h = hbox(10)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		pc.add_child(h)
		h.add_child(mk_lbl("✅" if g.done else "⭐", 26))
		var l = mk_lbl(G.GOAL_DEFS[g.id][0], 20)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
		h.add_child(mk_lbl("Done!" if g.done else "%d / %d" % [min(g.have, g.need), g.need], 20, Color("#4a9a5a") if g.done else Color("#8a8aa0")))
		if not g.done and suggestions.has(g.id):
			h.add_child(mk_btn("Show on map", Color("#dcf5eb"), func(): map_screen(suggestions[g.id], g.id == "talk"), 15))
	# today's hidden caterpillar
	var found = G.save.has("bug") and G.save.bug.found
	var bp = PanelContainer.new()
	bp.add_theme_stylebox_override("panel", sbox(Color("#d8f5c8") if found else Color("#fff6cf"), 16, 12))
	bp.custom_minimum_size = Vector2(460, 0)
	v.add_child(bp)
	var bh = hbox(10)
	bh.alignment = BoxContainer.ALIGNMENT_BEGIN
	bp.add_child(bh)
	bh.add_child(mk_lbl("✅" if found else "🐛", 26))
	var bl = mk_lbl("You found today's caterpillar!" if found else "A caterpillar is hiding in town.\nTap it when you spot it!", 18)
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bh.add_child(bl)
	bh.add_child(mk_lbl("Done!" if found else "+%d 🪙" % G.BUG_REWARD, 20, Color("#4a9a5a") if found else Color("#e0a020")))


func high_scores(tab: String, back: Callable) -> void:
	var v := open("🏆 High Scores", mode != "mini", Vector2(540, 368), "scores_" + tab,
		mk_btn("Back", Color.WHITE, back, 17))
	_tabs(v, [["arcade", "Arcade"], ["school", "School"], ["town", "Around Town"]], tab,
		func(group: String): high_scores(group, back))
	_score_row(v, "Mini-game", "Best round", "Total stars", Color("#fff0bf"))
	for id in G.score_groups[tab]:
		var score: Dictionary = G.save.game_scores.get(id, {})
		_score_row(v, Games.make(id).title, "–" if score.is_empty() else str(score.best),
			str(score.get("total", 0)), Color.WHITE)


func _score_row(v: VBoxContainer, title: String, best: String, total: String, color: Color) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", sbox(color, 12, 8, false))
	v.add_child(row)
	var h := hbox(8)
	row.add_child(h)
	var name_label := mk_lbl(title, 18, INK, 260.0)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(name_label)
	for value in [best, total]:
		var label := mk_lbl(value, 17)
		label.custom_minimum_size.x = 96.0
		h.add_child(label)


# ========================================================= play together

func _emote(e: String) -> void:
	close()
	Net.send_emote(e)


func prepare_friend_name(text: String) -> void:
	Art.prepare_emoji_for_name(text)


## One tap on the code keypad. "" rubs out the last letter.
func _code_key(k: String) -> void:
	if k == "":
		code_edit.text = code_edit.text.substr(0, code_edit.text.length() - 1)
	elif code_edit.text.length() < 9:
		code_edit.text += k


func friends_screen() -> void:
	if not G.online_allowed():
		return
	var v = open("👫 Play together", true, Vector2(530, 402) if Net.online else Vector2.ZERO, "friends")
	if Net.joining:
		v.add_child(mk_lbl("Looking for the game...", 22, INK, 420.0))
		v.add_child(mk_btn("Stop", Color.WHITE, func(): Net.leave(), 20, Vector2(160, 50)))
		return
	if not Net.online:
		# in a browser (iPad) there is no same-Wi-Fi game, and the code is typed on a keypad
		var web = OS.has_feature("web") or web_test
		v.add_child(mk_lbl("One player starts a game and shares the code." if web else "Walk around town with friends.\nOne player starts a game and shares the code.", 18, INK, 520.0))
		var sh = hbox(10)
		sh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(sh)
		if not web:
			sh.add_child(mk_btn("🏠 Same Wi-Fi game", GREEN, func(): Net.host(), 20, Vector2(250, 58)))
		if Net.server_url() != "" or web_test:
			sh.add_child(mk_btn("🌍 Start an online game" if web else "🌍 Online game", BLUE, func(): Net.host_online(), 20, Vector2(320 if web else 250, 52 if web else 58)))
		v.add_child(mk_lbl("or type a friend's code:", 18, Color("#8a8aa0")))
		var h = hbox(10)
		v.add_child(h)
		code_edit = LineEdit.new()
		code_edit.placeholder_text = "CODE"
		code_edit.max_length = 11
		code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
		code_edit.custom_minimum_size = Vector2(240, 56)
		code_edit.add_theme_font_size_override("font_size", 28)
		code_edit.add_theme_stylebox_override("normal", sbox(Color.WHITE, 16, 10))
		code_edit.add_theme_stylebox_override("focus", sbox(Color("#fff6cf"), 16, 10))
		code_edit.add_theme_color_override("font_color", INK)
		code_edit.add_theme_color_override("font_placeholder_color", Color("#b8b8c8"))
		code_edit.text_submitted.connect(func(s): Net.join(s))
		h.add_child(code_edit)
		h.add_child(mk_btn("Join ▶", BLUE, func(): Net.join(code_edit.text), 22, Vector2(130, 56)))
		if web:
			code_edit.editable = false
			code_edit.virtual_keyboard_enabled = false
			code_edit.add_theme_stylebox_override("read_only", sbox(Color.WHITE, 16, 10))
			code_edit.add_theme_color_override("font_uneditable_color", INK)
			code_edit.custom_minimum_size = Vector2(200, 56)
			h.add_child(mk_btn("⬅",Color.WHITE, _code_key.bind(""), 22, Vector2(64, 56)))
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
				grid.add_child(mk_btn(k, Color.WHITE, _code_key.bind(k), 19, Vector2(52, 40)))
			return
		# grown-ups: where the online server lives (empty = online play is off)
		var gh = hbox(8)
		gh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(gh)
		gh.add_child(mk_lbl("Grown-ups: online server", 14, Color("#8a8aa0")))
		var se = LineEdit.new()
		se.text = Net.server
		se.placeholder_text = "address (empty = off)"
		se.max_length = 80
		se.custom_minimum_size = Vector2(230, 36)
		se.add_theme_font_size_override("font_size", 15)
		se.add_theme_stylebox_override("normal", sbox(Color.WHITE, 10, 6))
		se.add_theme_stylebox_override("focus", sbox(Color("#fff6cf"), 10, 6))
		se.add_theme_color_override("font_color", INK)
		se.add_theme_color_override("font_placeholder_color", Color("#b8b8c8"))
		se.text_submitted.connect(func(s): Net.set_server(s))
		gh.add_child(se)
		gh.add_child(mk_btn("Save", Color.WHITE, func(): Net.set_server(se.text), 15, Vector2(70, 36)))
		return
	if Net.hosting:
		v.add_child(mk_lbl("Your %s code. Choose More, then Friends to enter it." % ("online" if Net.mode == "net" else "Wi-Fi"), 18, Color("#8a8aa0")))
		var cut = 3 if Net.mode == "net" else Net.code.length() - 2
		var cl = mk_lbl(Net.code.substr(0, cut) + " " + Net.code.substr(cut), 54, BLUE)
		v.add_child(cl)
	var names = [G.me().name + " (you)"]
	for id in Net.friends:
		names.append(Net.friends[id].name)
	v.add_child(mk_lbl("In this game:  " + ",  ".join(names) if names.size() > 1 else "Waiting for friends to join...", 19, INK, 470.0))
	# games that only exist when friends are here
	if not Net.friends.is_empty():
		v.add_child(mk_lbl("🎲 Play a game together:", 17, Color("#8a8aa0")))
		var gg = GridContainer.new()
		gg.columns = 2
		gg.add_theme_constant_override("h_separation", 8)
		gg.add_theme_constant_override("v_separation", 6)
		gg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(gg)
		for gid in Party.GAMES:
			var pg = Party.GAMES[gid]
			gg.add_child(mk_btn("%s %s" % [pg.icon, pg.name], YELLOW, Party.invite.bind(gid), 16, Vector2(236, 38)))
	# the emotes and the stop button share a row, so the screen fits on a phone
	var eh = hbox(8)
	v.add_child(eh)
	for e in Net.EMOTES:
		eh.add_child(mk_btn(e, Color.WHITE, _emote.bind(e), 26, Vector2(64, 52)))
	eh.add_child(mk_btn("Stop playing\ntogether", RED, func(): Net.leave(), 14, Vector2(150, 52)))


# ---- play-together games: asking and being asked

func _party_changed() -> void:
	match Party.phase:
		"inviting", "waiting":
			party_wait()
		"invited":
			party_invited()
		"":
			if _screen == "party":
				close()


func party_wait() -> void:
	var pg = Party.GAMES[Party.sess.g]
	var v = open("%s %s" % [pg.icon, pg.name], false, Vector2.ZERO, "party")
	if Party.phase == "inviting":
		v.add_child(mk_lbl("Asking your friends to play...", 22, INK, 420.0))
		var n = Party.sess.players.size()
		if pg.max > 2:
			v.add_child(mk_lbl("%d of up to %d players are in." % [n, pg.max], 18, Color("#8a8aa0")))
		var h = hbox(10)
		v.add_child(h)
		if pg.max > 2 and n >= 2:
			h.add_child(mk_btn("▶ Start now", GREEN, func(): Party._go(), 20, Vector2(190, 52)))
		h.add_child(mk_btn("Stop", Color.WHITE, func(): Party.cancel(), 20, Vector2(140, 52)))
	else:
		v.add_child(mk_lbl("You're in! Waiting for the game to start...", 22, INK, 420.0))
		var b = mk_btn("Stop", Color.WHITE, func(): Party.cancel(), 20, Vector2(140, 52))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)


func party_invited() -> void:
	var pg = Party.GAMES[Party.sess.g]
	var who = Party.sess.host
	var v = open("", false, Vector2.ZERO, "party")
	var pic = mk_pic(Vector2(150, 150), func(ci): Art.draw_char(ci, Party.char_of(who), Art.xf(75, 144, 0.72)))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	v.add_child(mk_lbl("%s wants to play\n%s %s!" % [Party.name_of(who), pg.icon, pg.name], 26, INK, 440.0))
	var h = hbox(12)
	v.add_child(h)
	h.add_child(mk_btn("✔ Play!", GREEN, func(): Party.accept(), 24, Vector2(190, 60)))
	h.add_child(mk_btn("Not now", Color.WHITE, func(): Party.cancel(), 20, Vector2(150, 60)))


func _toggle_sound() -> void:
	G.save.sound = not G.save.get("sound", true)
	G.save_game()
	G.changed.emit()


func set_mode(m: String) -> void:
	for gift in _gifts.get_children():
		gift.hide()
		gift.queue_free()
	mode = m
	hud.visible = m == "city" or m == "home" or m == "mall"
	btn_jump.visible = m != "home" or not main.home.edit
	_update_mall_hint()
	refresh()


func set_mall_hint(text: String) -> void:
	mall_hint_text.text = text
	_update_mall_hint()


func _update_mall_hint() -> void:
	mall_hint.visible = mode == "mall" and not G.modal and not mall_hint_text.text.is_empty()


func refresh() -> void:
	if coin_btn == null:
		return
	coin_btn.text = "🪙 %d" % G.save.coins
	clock_btn.text = G.clock_text()
	sound_btn.text = "🔊" if G.save.get("sound", true) else "🔇"
	needs_pic.queue_redraw()
	var left = G.goals_left()
	goals_btn.text = "    %s  ›" % left
	goals_btn.accessibility_name = "Daily Goals. %d remaining." % left
	more_btn.text = "More · %d" % (Net.friends.size() + 1) if Net.online else "More"
	if _friends_online != Net.online:
		_friends_online = Net.online
		_style_btn(more_btn, GREEN if _friends_online else Color.WHITE)


## list = [[label, callable], ...]. The key stops it rebuilding every frame.
func set_actions(key: String, list: Array) -> void:
	if key == actions_key:
		return
	actions_key = key
	for c in actions.get_children():
		c.queue_free()
	var cols = [GREEN, YELLOW, BLUE]
	for i in list.size():
		actions.add_child(mk_btn(list[i][0], cols[i % 3], list[i][1], 17 if list.size() > 5 else 22, Vector2(0, 58)))


func show_gift(source: Node2D, amount: int, giver: String) -> void:
	if source.has_method("offer_gift"):
		source.offer_gift()
	var receiver = main.home.player if mode == "home" else main.city.player
	if is_instance_valid(receiver) and receiver.is_visible_in_tree():
		receiver.receive_gift()
	var gift := GiftAnimation.new()
	_gifts.add_child(gift)
	var at := source.get_global_transform_with_canvas() * Vector2(0, -83)
	gift.play(at, amount, giver, reduced_motion())


func show_toast(msg: String) -> void:
	if msg.begins_with("🐛") and G.modal:
		_hint = msg
		return
	if G.modal and is_instance_valid(_notice):
		_notice.text = msg
		_notice.show()
		return
	var pc = PanelContainer.new()
	var style := sbox(INK, 18, 12, false)
	style.shadow_color = Color(0.08, 0.12, 0.2, 0.3)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 2)
	pc.add_theme_stylebox_override("panel", style)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var wrap_width := 500.0 if Art.txt_w(msg, 18) > 500.0 else 0.0
	pc.add_child(mk_lbl(msg, 18, Color.WHITE, wrap_width))
	if msg.begins_with("🐛"):
		pc.set_meta("ambient", msg)
	toasts.add_child(pc)
	var tw := pc.create_tween()
	if not reduced_motion():
		_center_pivot(pc)
		pc.modulate.a = 0.0
		pc.scale = Vector2.ONE * 0.96
		tw.tween_property(pc, "modulate:a", 1.0, 0.16)
		tw.parallel().tween_property(pc, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.8)
	if not reduced_motion():
		tw.tween_property(pc, "modulate:a", 0.0, 0.24)
	tw.tween_callback(pc.queue_free)


func fade(cb: Callable) -> void:
	if reduced_motion():
		cb.call()
		return
	if fade_rect.mouse_filter == Control.MOUSE_FILTER_STOP:
		return
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	G.move = 0
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(fade_rect, "color:a", 1.0, 0.16)
	tw.tween_callback(cb)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.22)
	tw.tween_callback(func(): fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)


# ============================================================ menu frame

## Opens a menu panel and returns the box to put things in.
## The street remains paused underneath. The location owns input, sound and
## transitions until it is replaced or the player walks back outside.
func enter_location(key: String, room: Control, notice: Label) -> void:
	for child in modal.get_children():
		# queue_free runs at frame end. Re-entering a room immediately should
		# keep its stable node name for focus and interaction lookups.
		if child.name == room.name:
			child.name = "Leaving%d" % child.get_instance_id()
		child.hide()
		child.queue_free()
	for toast in toasts.get_children():
		if toast.visible and toast.has_meta("ambient"):
			_hint = toast.get_meta("ambient")
		toast.hide()
	_screen = key
	_scroll = null
	_notice = notice
	G.modal = true
	G.move = 0
	modal.show()
	_update_mall_hint()
	modal.add_child(room)
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Snd.location(room, key)
	main._update_music()


func open(title: String, closable := true, scroll := Vector2.ZERO, key := "", header_action: Control = null) -> VBoxContainer:
	var keep := 0
	var was_open := modal.visible
	var same_screen := key != "" and key == _screen and was_open
	if key != "" and key == _screen and is_instance_valid(_scroll):
		keep = _scroll.scroll_vertical
	_screen = key
	main._update_music()
	_scroll = null
	for c in modal.get_children():
		c.hide()
		c.queue_free()
	modal.visible = true
	G.modal = true
	_update_mall_hint()
	G.move = 0
	var scrim = ColorRect.new()
	scrim.color = SCRIM
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(scrim)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var pc = PanelContainer.new()
	var frame := sbox(CREAM, 26, 16, false)
	frame.set_border_width_all(2)
	frame.border_color = Color.WHITE
	frame.shadow_color = Color(0.08, 0.12, 0.22, 0.34)
	frame.shadow_size = 12
	frame.shadow_offset = Vector2(0, 6)
	pc.add_theme_stylebox_override("panel", frame)
	center.add_child(pc)
	if not same_screen and not reduced_motion():
		_center_pivot(pc)
		pc.scale = Vector2.ONE * 0.975
		pc.modulate.a = 0.7 if was_open else 0.0
		var enter := pc.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		enter.tween_property(pc, "modulate:a", 1.0, 0.15)
		enter.tween_property(pc, "scale", Vector2.ONE, 0.22)
		if not was_open:
			scrim.color.a = 0.0
			enter.tween_property(scrim, "color:a", SCRIM.a, 0.2)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	if title != "" or closable:
		var head = HBoxContainer.new()
		v.add_child(head)
		var tl = mk_lbl(title, 26)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(tl)
		if header_action != null:
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			head.add_child(header_action)
		if closable:
			head.add_child(mk_btn("✖", RED, close, 18, Vector2(54, 52)))
	for notice in toasts.get_children():
		if notice.has_meta("ambient") and notice.visible:
			_hint = notice.get_meta("ambient")
		notice.hide()
	_notice = mk_lbl("", 16, INK, 460.0)
	_notice.hide()
	v.add_child(_notice)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	if scroll != Vector2.ZERO:
		var sc = ScrollContainer.new()
		sc.custom_minimum_size = scroll
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(sc)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(body)
		_scroll = sc
		if keep > 0:
			_restore_scroll(sc, keep)
	else:
		v.add_child(body)
	return body


func _restore_scroll(sc: ScrollContainer, v: int, h := 0) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = v
		sc.scroll_horizontal = h


func close() -> void:
	hush()
	for c in modal.get_children():
		c.queue_free()
	modal.visible = false
	G.modal = false
	_update_mall_hint()
	_screen = ""
	main._update_music()
	if _hint != "":
		var pending := _hint
		_hint = ""
		show_toast.call_deferred(pending)


func confirm(text: String, yes: String, cb: Callable, cancel := Callable()) -> void:
	var v = open("", false)
	v.add_child(mk_lbl(text, 22, INK, 420.0))
	var h = hbox(12)
	v.add_child(h)
	h.add_child(mk_btn(yes, GREEN, cb, 22, Vector2(160, 54)))
	h.add_child(mk_btn("Not now", Color.WHITE, cancel if cancel.is_valid() else close, 22, Vector2(160, 54)))


# ================================================================= title

func title_screen() -> void:
	_recent_places.clear()
	_hint = ""
	var v = open("", false, Vector2.ZERO, "title")
	var bloom := mk_pic(Vector2(104, 82), _draw_title_flower)
	bloom.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bloom)
	var logo := mk_lbl("Bloomville", 58, INK)
	logo.custom_minimum_size.x = 440
	v.add_child(logo)
	var b = mk_btn("▶  Play", GREEN, func(): main.play(), 32, Vector2(280, 76))
	b.disabled = Prof.blocks_play()
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	# profiles need the online server, which keeps the saved games
	if G.online_allowed() and (Prof.available() or prof_test):
		if Prof.who != "":
			var h = hbox(10)
			v.add_child(h)
			h.add_child(mk_lbl("☁️ Playing as %s" % Prof.who, 19, INK))
			var switch = mk_btn("Saving…" if Prof.switching else "Switch", Color.WHITE, Prof.sign_out, 16, Vector2(90, 40))
			switch.disabled = Prof.blocks_play()
			h.add_child(switch)
		else:
			var pb = mk_btn("☁️ My profile", BLUE, profile_screen, 20, Vector2(280, 50))
			pb.disabled = Prof.blocks_play()
			pb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(pb)
			v.add_child(mk_lbl("Use your profile to play on another device.", 15))
		if Prof.blocks_play() and not Prof.switching:
			v.add_child(mk_lbl("Opening your profile…", 16))
		elif Prof.msg != "":
			v.add_child(mk_lbl(Prof.msg, 16, INK, 480.0))
	var settings_btn = mk_btn("Grown-up settings", Color.WHITE, func(): settings.request_access(title_screen), 18, Vector2(220, 44))
	settings_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(settings_btn)


func mall_tutorial_choice(play_tutorial: Callable, skip_tutorial: Callable) -> void:
	var v = open("Welcome to Bloomville!", false, Vector2.ZERO, "tutorial_choice")
	var play := {"time": 0.0, "busy": false, "right": false}
	var welcome := mk_pic(Vector2(410, 154), func(ci): _draw_welcome(ci, play))
	welcome.mouse_filter = Control.MOUSE_FILTER_STOP
	welcome.name = "WelcomeBall"
	v.add_child(welcome)
	welcome.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_nudge_ball(welcome, play)
			welcome.accept_event())
	if not reduced_motion():
		welcome.create_tween().tween_callback(_nudge_ball.bind(welcome, play, true)).set_delay(0.42)
	v.add_child(mk_lbl("Meet Snowball! Tap to roll the ball.", 18))
	var row := hbox(10)
	v.add_child(row)
	row.add_child(mk_btn("Play tutorial", GREEN, play_tutorial, 22, Vector2(182, 58)))
	row.add_child(mk_btn("Skip to town", Color.WHITE, skip_tutorial, 22, Vector2(182, 58)))


func _nudge_ball(pic: Control, play: Dictionary, intro := false) -> void:
	if play.busy or (intro and play.right):
		return
	if not intro:
		Snd.sfx("pop")
	if reduced_motion():
		play.right = not play.right
		pic.queue_redraw()
		return
	play.busy = true
	var motion := pic.create_tween()
	motion.tween_method(func(t: float):
		play.time = t
		pic.queue_redraw(), 0.0, 1.0, 1.15)
	motion.tween_callback(func():
		play.right = not play.right
		play.busy = false
		play.time = 0.0
		pic.queue_redraw())


func _draw_welcome(ci: CanvasItem, play: Dictionary) -> void:
	Art.rr(ci, 0, 0, 410, 154, 22, Color("#c5edff"))
	Art.rr(ci, 0, 102, 410, 52, 20, Color("#b4e9a1"))
	Art.tree(ci, 62, 110, 0.46)
	Art.tree(ci, 344, 110, 0.53)
	Art.rr(ci, 158, 45, 94, 64, 6, Color("#ffcd82"))
	Art.polyf(ci, [145, 51, 205, 10, 265, 51], Color("#bd617a"))
	Art.rr(ci, 191, 67, 28, 42, 6, Color("#97596b"))
	for x in [167, 224]:
		Art.rr(ci, x, 63, 18, 21, 4, Color.WHITE)
		Art.rr(ci, x + 3, 66, 12, 15, 2, Color("#87cede"))
	var t: float = play.time
	var roll := smoothstep(0.14, 0.85, t)
	var chase := smoothstep(0.24, 1.0, t)
	var direction := -1.0 if play.right else 1.0
	var ball_x := 205.0 + direction * lerpf(-85.0, 85.0, roll)
	var cat_x := 205.0 + direction * (lerpf(-125.0, 125.0, chase) + 7.0 * sin(PI * minf(1.0, t / 0.25)))
	var bounce := absf(sin(roll * PI * 3.0)) * (1.0 - roll) * 23.0
	Art.ell(ci, ball_x, 137, 16, 4, Color(0.15, 0.3, 0.22, 0.18))
	Art.circ(ci, ball_x, 122 - bounce, 16, Color("#ea5b7f"))
	Art.star(ci, ball_x, 122 - bounce, 8, Color("#ffec92"))
	Art.draw_pet(ci, G.NEIGHBORS.mimi.pet, Art.xf(cat_x, 135, 0.8, direction if chase < 0.86 else -direction), {"walk": chase * TAU * 3.0})


func _draw_title_flower(ci: CanvasItem) -> void:
	Art.rr(ci, 11, 0, 82, 82, 26, Color("#deefff"))
	for i in 8:
		var center := Vector2(52, 40) + Vector2.from_angle(TAU * i / 8.0) * 19.0
		Art.circ(ci, center.x, center.y, 11, Color.WHITE)
	Art.circ(ci, 52, 40, 13, Color("#ffc553"))
	Art.circ(ci, 48, 36, 4, Color("#ffe595"))


# =============================================================== profile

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
	e.add_theme_stylebox_override("read_only", sbox(Color.WHITE, 14, 8))
	e.add_theme_color_override("font_uneditable_color", INK)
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
	var v = open("☁️ My profile", false, Vector2.ZERO, "profile")
	v.add_theme_constant_override("separation", 8)
	var tabs = hbox(8)
	v.add_child(tabs)
	tabs.add_child(mk_btn("🌱 I'm new", YELLOW if prof_new else Color.WHITE, func():
		prof_new = true
		Prof.msg = ""
		profile_screen(), 18, Vector2(190, 44)))
	tabs.add_child(mk_btn("🔑 I have a profile", Color.WHITE if prof_new else YELLOW, func():
		prof_new = false
		Prof.msg = ""
		profile_screen(), 18, Vector2(210, 44)))
	var row = hbox(6)
	v.add_child(row)
	prof_name = _prof_box("NAME", 210)
	prof_pin = _prof_box("4 numbers", 130)
	prof_pin.secret = true
	prof_name.text = _prof_keep[0]
	prof_pin.text = _prof_keep[1]
	row.add_child(prof_name)
	row.add_child(mk_btn("⬅", Color.WHITE, _prof_key.bind("<name"), 18, Vector2(50, 48)))
	row.add_child(prof_pin)
	row.add_child(mk_btn("⬅", Color.WHITE, _prof_key.bind("<pin"), 18, Vector2(50, 48)))
	var letters = GridContainer.new()
	letters.columns = 9
	letters.add_theme_constant_override("h_separation", 5)
	letters.add_theme_constant_override("v_separation", 5)
	letters.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(letters)
	for k in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
		letters.add_child(mk_btn(k, Color.WHITE, _prof_key.bind(k), 18, Vector2(50, 38)))
	var nums = hbox(5)
	v.add_child(nums)
	for k in "1234567890":
		nums.add_child(mk_btn(k, Color("#e4f0fa"), _prof_key.bind(k), 18, Vector2(45, 38)))
	if Prof.busy:
		v.add_child(mk_lbl("One moment...", 16, Color("#8a8aa0")))
	elif Prof.msg != "":
		v.add_child(mk_lbl(Prof.msg, 16, RED, 500.0))
	else:
		v.add_child(mk_lbl("Pick a name and a secret number you will remember." if prof_new else "Type your name and your secret number.", 16, Color("#8a8aa0")))
	var h = hbox(10)
	v.add_child(h)
	var back = mk_btn("Back", Color.WHITE, func():
		_prof_keep = ["", ""]
		Prof.msg = ""
		title_screen(), 18, Vector2(120, 50))
	back.disabled = Prof.busy
	h.add_child(back)
	var go_b = mk_btn("✔ Make my profile" if prof_new else "✔ Open my profile", GREEN, _prof_go, 20, Vector2(260, 50))
	go_b.disabled = Prof.busy
	h.add_child(go_b)


func _prof_changed() -> void:
	if _screen == "profile":
		if Prof.who != "":
			_prof_keep = ["", ""]
			title_screen()
		else:
			if is_instance_valid(prof_name):
				_prof_keep = [prof_name.text, prof_pin.text]
			profile_screen()
	elif _screen == "title":
		title_screen()


# ============================================================ characters

func char_select(from_city: bool, managing := false) -> void:
	var manage := mk_btn("Done" if managing else "Manage characters", YELLOW, func(): char_select(from_city, not managing), 16)
	var v = open("Manage characters" if managing else "Who's playing?", from_city, Vector2(690, 300), "chars", manage)
	var f = flow()
	v.add_child(f)
	var chars = G.save.chars
	for i in chars.size():
		var c = chars[i]
		Art.prepare_emoji_for_name(c.name)
		var pic = mk_pic(Vector2(130, 150), func(ci): Art.draw_char(ci, c, Art.xf(65, 142, 0.78)))
		var row = hbox(4)
		row.add_child(mk_btn("Edit", Color.WHITE, func(): creator(i, func(): char_select(from_city)), 16, Vector2(48, 40)))
		if managing:
			row.add_child(mk_btn("Delete", RED, func(): _delete_char(i, from_city), 16))
		var play_b = mk_btn("▶ Play", GREEN, func():
			main.move_character(i, G.character_place(i)), 20)
		if managing:
			play_b.free()
		f.add_child(card(pic, c.name, [row] if managing else [play_b, row], 180.0 if managing else 150.0))
	if not managing and chars.size() < G.MAX_CHARS:
		var pic = mk_pic(Vector2(130, 150), func(ci): Art.txt(ci, "➕", 65, 75, 54, Color.WHITE))
		f.add_child(card(pic, "New friend", [mk_btn("Create", BLUE, func():
			creator(-1, main.select_character.bind(from_city), char_select.bind(from_city)), 20)], 150.0))
	var back = mk_btn("Title screen" if from_city else "Back", Color.WHITE,
		main.return_to_title if from_city else title_screen, 18, Vector2(150, 44))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_scroll.get_parent().add_child(back)


func _delete_char(i: int, from_city: bool) -> void:
	var nm = G.save.chars[i].name
	confirm("Say goodbye to %s?" % nm, "🗑️ Delete", func():
		G.remove_character(i)
		if G.save.chars.is_empty():
			main.go("title")
			title_screen()
		else:
			main.refresh_all()
			char_select(from_city), char_select.bind(from_city))


func creator(idx: int, done: Callable, cancel := Callable()) -> void:
	cr_idx = idx
	cr_done = done
	cr_tab = "Skin"
	cr_c = G.random_char() if idx < 0 else G.save.chars[idx].duplicate()
	var v = open("Make your character" if idx < 0 else "Change your look", false)
	var h = hbox(16)
	v.add_child(h)
	var left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	h.add_child(left)
	cr_prev = mk_pic(Vector2(200, 246), func(ci): Art.draw_char(ci, cr_c, Art.xf(100, 238, 1.18)))
	left.add_child(cr_prev)
	cr_name = LineEdit.new()
	cr_name.placeholder_text = "Name"
	cr_name.max_length = 12
	cr_name.text = cr_c.name
	Art.prepare_emoji_for_name(cr_name.text)
	cr_name.text_changed.connect(Art.prepare_emoji_for_name)
	cr_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr_name.custom_minimum_size = Vector2(200, 44)
	cr_name.add_theme_stylebox_override("normal", sbox(Color.WHITE, 14, 8))
	cr_name.add_theme_stylebox_override("focus", sbox(Color("#fff3c4"), 14, 8))
	cr_name.add_theme_color_override("font_color", INK)
	cr_name.add_theme_color_override("font_placeholder_color", Color("#aaaabb"))
	left.add_child(cr_name)
	left.add_child(mk_btn("🎲 Surprise me", PURPLE, func():
		cr_c = G.random_char()
		_cr_opts(), 18))
	var right = VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	h.add_child(right)
	cr_tabs = hbox(6)
	right.add_child(cr_tabs)
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(480, 262)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	cr_box = VBoxContainer.new()
	cr_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr_box.add_theme_constant_override("separation", 6)
	sc.add_child(cr_box)
	var done_b = mk_btn("✔ Done", GREEN, _cr_finish, 24, Vector2(220, 54))
	done_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var footer = hbox(10)
	v.add_child(footer)
	footer.add_child(mk_btn("Back", Color.WHITE, cancel if cancel.is_valid() else done, 20, Vector2(120, 54)))
	footer.add_child(done_b)
	_cr_opts()


func _cr_opts() -> void:
	for c in cr_tabs.get_children():
		c.queue_free()
	for c in cr_box.get_children():
		c.queue_free()
	cr_prev.queue_redraw()
	for tname in TABS:
		cr_tabs.add_child(mk_btn(tname, YELLOW if tname == cr_tab else Color.WHITE, func():
			cr_tab = tname
			_cr_opts(), 17, Vector2(0, 40)))
	for row in TABS[cr_tab]:
		var key: String = row[0]
		var kind: String = row[1]
		var lbl = mk_lbl(ROW_LABEL[key], 16, Color("#8a8aa0"))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cr_box.add_child(lbl)
		var f = flow()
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
				fn = func(ci): Art.draw_char(ci, cc, Art.xf(36, 116, 0.6))
			else:
				fn = func(ci): Art.draw_char(ci, cc, Art.xf(36, 72, 0.42))
			f.add_child(opt_btn(cr_c.get(key, "none") == val, locked, size, fn, func():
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
	main.refresh_all()
	cr_done.call()


# ================================================================ places

func place_menu(b: Dictionary) -> void:
	var room := Venue.new()
	var hint := "Tap an object or bring it to your character."
	if b.id == "school": hint = "Pick up a book, paint at the easel or try the piano."
	if b.id == "jobs": hint = "Try a uniform. More jobs are at Career Hall by the Uptown gate."
	if b.id=="careers":
		hint = "Try on an unlocked uniform."
		if G.save.cityLevel==1: hint = "District jobs open in Uptown. Try the Job Center today!"
	if b.id == "cafe": hint = "Pick up the chef hat to work or buy a meal."
	room.build(self, b.name, "venue_" + b.id, "jobs" if b.id == "careers" else b.id, hint)
	if b.id == "dance" and not G.is_night():
		room.notice.text = "The Dance Floor opens at 8 PM. Come back tonight!"
		room.put("closed", "Back to town", close, "", {"icon": "🌙"})
		return
	if b.id == "school":
		room.put("lessons", "Lessons", _lessons.bind(b), "", {"furniture": "bookshelf"})
		room.put("art", "Art Class", art_menu)
		room.put("music", "Music Class", music_class, "", {"furniture": "piano"})
		return
	if b.id in ["jobs","careers"]:
		var level: int = G.save.cityLevel+1
		if G.DISTRICTS.has(level):
			var next: Dictionary = G.DISTRICTS[level]
			var need := maxi(0,next.cost-G.save.coins)
			var cost := "%s · %d coins" % [next.name,next.cost]
			cost += " · %d to go" % need if need else " · Ready!"
			room.top(mk_btn(cost,YELLOW,_show_gate,16))
		if b.id=="careers" and G.save.cityLevel==1:
			room.put("jobs","Job Center",place_menu.bind(G.place("jobs")),"",{"look":G.in_uniform("chef")})
			return
		for job in G.JOBS:
			if (job[2]==1)!=(b.id=="jobs") or job[2]>G.save.cityLevel: continue
			var role: String = job[0].substr(job[0].find(" ")+1)
			room.put(job[1],role,job_pick.bind(job[0],job[1]),role,{"look":G.in_uniform(job[1])})
		return
	if b.id == "park":
		room.put("playground", "Playground", TownOutdoors.playground.bind(self), "", {"icon": "🎈"})
	elif b.id == "farm":
		room.put("garden", "Farm Garden", TownOutdoors.garden.bind(self), "", {"icon": "🌱"})
	elif b.id == "track":
		var outings = load("res://scripts/ui/adventures.gd")
		for id in ["garage", "carwash", "train"]:
			room.put(id, AdventureData.DESTINATIONS[id], outings.open.bind(self, id), "", {"icon": "🏎️"} if id == "garage" else {})
	for entry in G.PLACE_GAMES.get(b.id, []):
		var text: String = entry[0]
		var label := text.substr(text.find(" ") + 1)
		room.put(entry[1], text, game_intro.bind(entry[1]), label, {"icon": text.get_slice(" ", 0)})
	if b.id == "park" and not G.my_pet().is_empty():
		for entry in G.PET_GAMES:
			var label: String = entry[0]
			room.put(entry[1], label, game_intro.bind(entry[1]), label.substr(label.find(" ") + 1), {"icon": label.get_slice(" ", 0)})
	if b.id == "library":
		room.put("read", "Read a book", book_list)
	if b.id == "cafe":
		room.put("meal", "Eat a meal · %d coins" % G.MEAL_COST, func():
			if main.eat_meal(): room.eat()
			else: room.cancel_toss(), "", {"icon": "🍔"})


# ---------------------------------------------------------------- library books

## The shelf of books to read. A star marks the ones already read to the end.
func book_list() -> void:
	hush()
	var room := Venue.new()
	room.build(self, "Library", "books", "books", "Take a book off the shelf. A star marks a story you finished.")
	var read: Array = G.save.get("read", [])
	for i in Books.LIST.size():
		var book: Dictionary = Books.LIST[i]
		var done := read.has(book.id)
		room.put(book.id, ("⭐ " if done else "") + book.title, book_page.bind(i, 0), book.title,
			{"read": done, "color": book.col, "icon": book.icon})


## "Read to me" uses the voice built into the tablet or computer. The game asks for a
## gentle woman's voice by name (the names differ on every kind of device) and makes it
## a little slower and lower, like a grandma reading a bedtime story.
const GRANNY := ["martha", "serena", "hazel", "moira", "fiona", "kate", "karen", "tessa", "samantha", "victoria",
	"susan", "libby", "sonia", "uk english female", "female", "zira", "jenny", "aria", "allison", "ava", "google us english"]
const NOT_GRANNY := ["david", "mark", "george", "daniel", "james", "ryan", "guy", "male", "alex", "fred", "tom", "aaron", "arthur", "oliver", "gordon", "rishi"]
var read_aloud := false
var spoken := ""        # the last words handed to the voice
var _voice := ""


func tts_ok() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)


func _pick_voice() -> String:
	if _voice != "":
		return _voice
	var best := -100
	for vc in DisplayServer.tts_get_voices():
		if not str(vc.get("language", "")).to_lower().begins_with("en"):
			continue
		var nm = str(vc.get("name", "")).to_lower()
		var sc := 0
		for i in GRANNY.size():
			if GRANNY[i] in nm:
				sc = max(sc, GRANNY.size() - i)
		for bad in NOT_GRANNY:
			if bad in nm and not "female" in nm:
				sc = -50
		if sc > best:
			best = sc
			_voice = str(vc.get("id", ""))
	return _voice


func speak(text: String) -> void:
	spoken = text
	if not tts_ok():
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, _pick_voice(), 100, 0.9, 0.82)


func hush() -> void:
	if tts_ok() and DisplayServer.tts_is_speaking():
		DisplayServer.tts_stop()


func _toggle_read(bi: int, p: int) -> void:
	read_aloud = not read_aloud
	if read_aloud and not tts_ok():
		G.say("This device has no reading voice, sorry!")
	book_page(bi, p)


func book_page(bi: int, p: int) -> void:
	hush()
	var bk: Dictionary = Books.LIST[bi]
	var previous := book_page.bind(bi, p - 1) if p > 0 else book_list
	var next := book_page.bind(bi, p + 1) if p < bk.pages.size() - 1 else _book_done.bind(bi)
	var story := preload("res://scripts/ui/storybook.gd").new()
	story.setup(self, bi, p, previous, next)
	if read_aloud:
		speak(("%s. %s. " % [bk.title, bk.by] if p == 0 else "") + bk.pages[p][1])


func _book_done(bi: int) -> void:
	var id: String = Books.LIST[bi].id
	if not G.save.has("read"):
		G.save["read"] = []
	var first = not G.save.read.has(id)
	if first:
		G.save.read.append(id)
	G.need_add("fun", 15.0)
	G.save_game()
	Snd.sfx("good")
	G.say("⭐ You read a whole new book!" if first else "📖 What a good story!")
	book_list()


## A job with more than one task asks which one to do today.
func job_pick(label: String, gid: String) -> void:
	var tasks = G.JOB_TASKS.get(gid, [gid])
	if tasks.size() < 2:
		game_intro(gid)
		return
	var room := Venue.new()
	room.build(self, label, "job_" + gid, "work", "Tap a tool or drag it to your character.", G.in_uniform(gid))
	for task in tasks:
		room.put(task, Games.make(task).title, game_intro.bind(task), "", _gear(task))


func _lessons(b: Dictionary) -> void:
	var room := Venue.new()
	var lv = G.school_level()
	var hint := "Pick a difficulty to start."
	for level in G.SCHOOL_LEVELS:
		if level[0] == lv:
			hint = level[2]
	room.build(self, "Lessons", "lessons", "school", hint)
	room.top(mk_btn("Back to School", Color.WHITE, place_menu.bind(b), 17))
	for level in G.SCHOOL_LEVELS:
		var choose := _set_school.bind(level[0], b)
		if lv == "":
			room.put(level[0], level[1], choose, level[1].split(" ")[1], {"icon": level[1].get_slice(" ", 0)})
		else:
			room.tools.add_child(mk_btn(level[1], YELLOW if level[0] == lv else Color.WHITE, choose, 18, Vector2(150, 46)))
	if lv != "":
		for i in G.SCHOOL[lv].size():
			var entry: Array = G.SCHOOL[lv][i]
			room.put(["numbers", "letters", "shapes"][i], entry[0] + " · " + entry[1], game_intro.bind(entry[2]), entry[0].get_slice(" ", 1) + " · " + entry[1])
		room.tools.add_child(mk_btn("✏️ Do homework", Color.WHITE, func(): game_intro(G.SCHOOL[lv].pick_random()[2]), 18))


func music_class(studio := false) -> void:
	var room := Venue.new()
	room.build(self, "Music Class", "music_class", "music_class", "Take a songbook to your character or tap one to play.")
	if studio:
		room.top(mk_btn("Music Studio", Color.WHITE, main.open_place.bind(G.place("studio")), 17))
	else:
		room.top(mk_btn("Back to School", Color.WHITE, place_menu.bind(G.place("school")), 17))
	for id: String in G.PIANO:
		var song: Dictionary = G.PIANO[id]
		room.put(id, song.title + " · " + song.description, _music_song.bind(id,null,studio), song.title)


func _music_song(id: String, easy_override = null, studio := false) -> void:
	var song = Games.make(id)
	var room := preload("res://scripts/ui/play_floor.gd").new()
	var keyboard := preload("res://scripts/ui/song_keyboard.gd").new()
	room.mount(self, song.title, "piano_song", keyboard, Vector2(890, 390), "Try the keys here. In the song, play each note at the gold line.", false)
	room.stage.resized.connect(keyboard.release)
	room.footer.add_child(mk_btn("✖", RED, close, 18))
	var v := VBoxContainer.new()
	v.position = Vector2(230, 14)
	v.size.x = 632
	v.add_theme_constant_override("separation", 9)
	keyboard.add_child(v)
	var preview := Snd.piano_preview_player()
	preview.name = "SongPreview"
	v.add_child(preview)
	var easy := mk_btn("Easy mode · Wait for the right key", Color.WHITE, Callable(), 18, Vector2(0, 46))
	easy.toggle_mode = true
	easy.toggled.connect(func(on: bool): _style_btn(easy, GREEN if on else Color.WHITE))
	easy.button_pressed = G.save.get("piano_wait", true) == true if easy_override == null else easy_override
	v.add_child(easy)
	var phrase := hbox(8)
	v.add_child(phrase)
	var section := mk_btn("Whole song", YELLOW, Callable(), 17)
	var next := mk_btn("First 4 notes", BLUE, Callable(), 17)
	phrase.add_child(section)
	phrase.add_child(next)
	var part := {"start": -1}
	var row := hbox(10)
	v.add_child(row)
	var listen := mk_btn("Listen", BLUE, Callable(), 22, Vector2(160, 56))
	row.add_child(listen)
	listen.disabled = not G.audio_enabled("instruments")
	var set_section := func(start: int):
		preview.stop()
		preview.stream = null
		part.start = start
		listen.text = "Listen"
		var end := mini(start + 4, song.melody.size())
		section.text = "Whole song" if start < 0 else "Notes %d–%d · Reset" % [start + 1, end]
		next.text = "First 4 notes" if start < 0 or end == song.melody.size() else "Next 4 notes"
	section.pressed.connect(func(): set_section.call(-1))
	next.pressed.connect(func():
		var start := 0 if part.start < 0 or part.start + 4 >= song.melody.size() else int(part.start) + 4
		set_section.call(start))
	phrase.add_child(mk_btn("Practice", YELLOW, func():
		preview.stop()
		var practice = preload("res://scripts/ui/piano_practice.gd").new()
		practice.setup(self, id, song, maxi(0, part.start), easy.button_pressed), 17))
	preview.finished.connect(func(): listen.text = "Listen")
	listen.pressed.connect(func():
		if preview.playing:
			preview.stop()
			listen.text = "Listen"
		else:
			var notes: Array = song.melody if part.start < 0 else song.melody.slice(part.start, part.start + 4)
			Snd.play_piano_preview(preview, notes, song.beat)
			if preview.playing:
				listen.text = "Stop preview")
	row.add_child(song_start(func(): _play_song(id,easy.button_pressed)))
	if listen.disabled:
		room.actions.add_child(mk_lbl("Turn on instruments and audio to listen.", 16))
	room.actions.add_child(mk_btn("Back to songs", Color.WHITE, music_class.bind(studio)))


func song_start(start: Callable) -> Button:
	var launch := mk_btn("Play this song",GREEN,start,20,Vector2(210,56))
	launch.accessibility_name = launch.text
	launch.clip_text = true
	launch.focus_mode = Control.FOCUS_ALL
	for state in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color"]:
		launch.add_theme_color_override(state,Color.TRANSPARENT)
	var keys := mk_pic(Vector2.ZERO,func(ci):
		var cx: float = ci.size.x*0.5
		Art.rr(ci,cx-83,5,107,43,5,INK)
		for i in 7: Art.rr(ci,cx-79+14*i,10,13,34,2,Color.WHITE)
		for i in [1,2,4,5,6]: Art.rr(ci,cx-83+14*i,9,8,20,2,INK)
		Art.circ(ci,cx+58,26,21,INK)
		Art.polyf(ci,[cx+52,15,cx+70,26,cx+52,37],Color.WHITE))
	launch.add_child(keys)
	keys.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return launch


func _play_song(id: String, easy: bool) -> void:
	G.save["piano_wait"] = easy
	G.save_game()
	main.start_game(id + G.PIANO_EASY_SUFFIX if easy else id)


# ------------------------------------------------- art class and the scrapbook

func art_menu(studio := false) -> void:
	var room := Venue.new()
	room.build(self, "Art Class", "art_class", "art_class", "Choose an easel. Scrapbook · %d of %d pages" % [G.scrap().size(), G.SCRAP_MAX])
	if studio:
		room.top(mk_btn("Music Studio", Color.WHITE, main.open_place.bind(G.place("studio")), 17))
	else:
		room.top(mk_btn("Back to School", Color.WHITE, place_menu.bind(G.place("school")), 17))
	for project in G.ART:
		room.put(project[2], project[0] + " · " + project[1], game_intro.bind(project[2]), project[0].substr(project[0].find(" ") + 1))


## A picture on a little mount, for the menus.
func _page_pic(page: Dictionary, size: float) -> Control:
	var pic = mk_pic(Vector2(size + 24.0, size + 24.0), func(ci): ArtGames.Easel.draw_page(ci, page, 12.0, 12.0, size, CREAM))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return pic


## The end of art class: the picture, and the choice to keep it or not.
func art_done(gid: String, g, coins: int) -> void:
	var v = open("", false)
	var page: Dictionary = g.page()
	if g.blank():
		v.add_child(mk_lbl("The paper is still empty!", 30, RED))
		v.add_child(mk_lbl("Have another go and make a picture.", 20))
	else:
		v.add_child(mk_lbl("What a lovely picture! 🎨", 30, RED))
		v.add_child(_page_pic(page, 230.0))
		v.add_child(mk_lbl("+%d 🪙   🎈 That was fun!" % coins, 22, Color("#e0a020")))
		var full = G.scrap().size() >= G.SCRAP_MAX
		v.add_child(mk_lbl("Your scrapbook is full (%d pages). Keeping this one takes out the oldest page." % G.SCRAP_MAX if full
			else "Keep it in your scrapbook at home?  (%d of %d pages used)" % [G.scrap().size(), G.SCRAP_MAX], 16, Color("#8a8aa0"), 460.0))
		var h = hbox(12)
		v.add_child(h)
		h.add_child(mk_btn("📒 Keep it", GREEN, func():
			G.scrap_add(page)
			Snd.sfx("coin")
			_art_after(gid, true), 22, Vector2(220, 56)))
		h.add_child(mk_btn("Don't keep", Color.WHITE, func(): _art_after(gid, false), 22, Vector2(220, 56)))
		return
	_art_after_btns(v, gid)


func _art_after(gid: String, kept: bool) -> void:
	var v = open("", false)
	v.add_child(mk_lbl("📒 It is in your scrapbook!" if kept else "All tidied away!", 30, RED))
	v.add_child(mk_lbl("Look at your scrapbook at home: it is page %d of %d." % [G.scrap().size(), G.SCRAP_MAX] if kept
		else "The paper went in the recycling.", 18, Color("#8a8aa0"), 440.0))
	_art_after_btns(v, gid)


func _art_after_btns(v: VBoxContainer, gid: String) -> void:
	var h = hbox(12)
	v.add_child(h)
	h.add_child(mk_btn("🎨 Make another", YELLOW, func(): main.start_game(gid), 22, Vector2(220, 56)))
	h.add_child(mk_btn("✔ Done", GREEN, func(): main.leave_game(), 22, Vector2(170, 56)))


## The scrapbook at home: one page at a time.
func scrapbook(i := -1) -> void:
	var pages = G.scrap()
	var v = open("📒 My scrapbook")
	var albums := hbox(8)
	v.add_child(albums)
	var door_count := 0
	for id in G.TINY_DOORS:
		door_count += int(G.has_door_sticker(id))
	var town_count := 0
	for id in G.TOWN_STICKERS:
		town_count += int(G.has_town_sticker(id))
	albums.add_child(mk_btn("Tiny door stickers  %d / %d" % [door_count, G.TINY_DOORS.size()], YELLOW, door_stickers, 17))
	albums.add_child(mk_btn("Town stickers  %d / %d" % [town_count, G.TOWN_STICKERS.size()], GREEN, town_stickers, 17))
	var stories := hbox(8)
	v.add_child(stories)
	if not G.save.mimi_cake.is_empty():
		stories.add_child(mk_btn("Mimi’s cake", YELLOW, func():
			var card := open("A note from Mimi")
			var cake: Dictionary = G.save.mimi_cake.duplicate(true)
			card.add_child(mk_pic(Vector2(420, 176), func(ci):
				cake.stage = 1
				preload("res://scripts/ui/town_shops.gd")._draw_bakery(ci, cake)))
			card.add_child(mk_lbl("Thank you for the %s cake!" % cake.frosting.to_lower(), 21))
			card.add_child(mk_btn("Scrapbook", BLUE, func(): scrapbook(i))), 17))
	stories.add_child(mk_btn("Discovery book", BLUE, func(): load("res://scripts/ui/discovery_play.gd").book(self), 17))
	if pages.is_empty():
		v.add_child(mk_lbl("No art pages yet.", 24))
		v.add_child(mk_lbl("Go to School and choose Art Class to make a picture for your scrapbook. You can keep up to %d pictures." % G.SCRAP_MAX, 18, Color("#8a8aa0"), 440.0))
		return
	i = pages.size() - 1 if i < 0 else clampi(i, 0, pages.size() - 1)
	var page: Dictionary = pages[i]
	var at_home: bool = mode == "home" and main.home.visit == null
	var max_size := maxf(124.0, get_viewport().get_visible_rect().size.y - 397.0)
	v.add_child(_page_pic(page, minf(max_size, 270.0)))
	if at_home:
		var address: String = G.save.home.type
		var shown: bool = G.save.framed_art.get(address, -1) == i
		stories.add_child(mk_btn("Take off wall" if shown else "Hang here", GREEN, func():
			var old: Dictionary = G.save.framed_art.duplicate()
			if shown:
				G.save.framed_art.erase(address)
			else:
				G.save.framed_art[address] = i
			if not G.save_game():
				G.save.framed_art = old
				return
			main.home.room.queue_redraw()
			close(), 17))
	v.add_child(mk_lbl(page.get("n", "My picture"), 20))
	var h = hbox(10)
	v.add_child(h)
	var prev = mk_btn("◀", BLUE, func(): scrapbook(i - 1), 22, Vector2(64, 50))
	prev.disabled = i == 0
	h.add_child(prev)
	var mid = mk_lbl("Page %d of %d" % [i + 1, pages.size()], 20)
	mid.custom_minimum_size.x = 170
	h.add_child(mid)
	var nxt = mk_btn("▶", BLUE, func(): scrapbook(i + 1), 22, Vector2(64, 50))
	nxt.disabled = i == pages.size() - 1
	h.add_child(nxt)
	h.add_child(mk_btn("🗑️ Take out", Color.WHITE, func(): confirm("Take this page out of your scrapbook?\nIt cannot be put back.", "Take it out", func():
		G.scrap_remove(i)
		if at_home:
			main.home.room.queue_redraw()
		scrapbook(i)), 17, Vector2(130, 50)))
	v.add_child(mk_lbl("The scrapbook holds %d pages." % G.SCRAP_MAX, 14, Color("#8a8aa0")))


func door_stickers() -> void:
	var v := open("Tiny door stickers")
	var row := hbox(12)
	v.add_child(row)
	var level := 1
	for id in G.TINY_DOORS:
		var found := G.has_door_sticker(id)
		var caption: String = G.TINY_DOORS[id].name if found else G.TINY_DOORS[id].clue
		var paint := func(ci): TinyDoors.draw_sticker(ci, id, ci.size)
		row.add_child(_sticker_tile(G.DISTRICTS[level].name, caption, paint if found else Callable()))
		level += 1
	var earned := G.has_all_door_stickers()
	var bonus := PanelContainer.new()
	bonus.add_theme_stylebox_override("panel", sbox(Color("#ffedb6") if earned else Color("#f1e7d9"), 18, 8, false))
	v.add_child(bonus)
	var badge_row := hbox(12)
	bonus.add_child(badge_row)
	badge_row.add_child(mk_pic(Vector2(92, 92), func(ci):
		if earned:
			TinyDoors.draw_bonus_sticker(ci, ci.size * 0.5)
		else:
			Art.circ(ci, 46, 46, 36, Color("#e6d7c5"))
			Art.star(ci, 46, 45, 18, Color("#aa8b71"))))
	var bonus_text := VBoxContainer.new()
	bonus_text.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_child(bonus_text)
	bonus_text.add_child(mk_lbl(TinyDoors.BONUS_NAME if earned else "Bonus sticker", 21))
	bonus_text.add_child(mk_lbl("All three doors found!" if earned else "Find all three tiny doors to earn it.", 16))
	_sticker_back(v)


func town_stickers() -> void:
	var v := open("Town stickers")
	var row := hbox(12)
	v.add_child(row)
	for id in G.TOWN_STICKERS:
		var found := G.has_town_sticker(id)
		var detail: Dictionary = G.TOWN_STICKERS[id]
		var paint := func(ci): TownStickerArt.draw_sticker(ci, id, ci.size * 0.5)
		row.add_child(_sticker_tile(detail.name, "" if found else detail.hint, paint if found else Callable()))
	_sticker_back(v)


func _sticker_tile(title: String, caption: String, paint: Callable) -> VBoxContainer:
	var tile := VBoxContainer.new()
	tile.custom_minimum_size.x = 180
	tile.add_child(mk_lbl(title, 19, INK))
	var picture := mk_pic(Vector2(112, 112), func(ci):
		if paint.is_valid():
			paint.call(ci)
		else:
			Art.circ(ci, 56, 56, 43, Color("#ece5dc"))
			Art.txt(ci, "?", 56, 54, 32, Color("#6c5b65")))
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile.add_child(picture)
	if not caption.is_empty():
		tile.add_child(mk_lbl(caption, 16))
	return tile


func _sticker_back(v: VBoxContainer) -> void:
	var back := mk_btn("Back to scrapbook", Color.WHITE, func(): scrapbook(), 18)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)


func _set_school(id: String, b: Dictionary) -> void:
	G.save["schoolLevel"] = id
	G.save_game()
	_lessons(b)


# ========================================= mall: vending machines, arcade

func vending() -> void:
	var room := Venue.new()
	room.build(self, "Vending Machine", "vending", "vending", "Tap a snack or drag it to your character. %d coins" % G.save.coins)
	for i in G.VEND.size():
		var snack: Array = G.VEND[i]
		var label: String = snack[0]
		room.put("snack%d" % i, label, func():
			if main.buy_snack(snack):
				room.eat()
				room.notice.text = "Yum! %d coins left." % G.save.coins
			else:
				room.cancel_toss(), "%s · %d coins" % [label.substr(label.find(" ") + 1), snack[1]], {"icon": label.get_slice(" ", 0)})


func arcade() -> void:
	var room := Venue.new()
	room.build(self, "Arcade", "arcade", "arcade", "Drag the free token to a machine, or tap a game.")
	room.top(mk_btn("🏆 High Scores", YELLOW, func(): high_scores("arcade", arcade), 17))
	for game in G.ARCADE:
		var title: String = game[0]
		var display := title.substr(title.find(" ") + 1)
		if game[2] != "": display += "  👫"
		room.put(game[1], title, game_intro.bind(game[1]), display, {"icon": title.get_slice(" ", 0)})


# The game object matches its cabinet, job tool or school subject. Previewing
# a lesson must not initialize the round or consume its saved tracing queue.
func _gear(gid: String) -> Dictionary:
	for game in G.ARCADE:
		if game[1] == gid:
			return {"style": "arcade", "icon": game[0].get_slice(" ", 0)}
	for place in G.PLACE_GAMES:
		for game in G.PLACE_GAMES[place]:
			if game[1] == gid:
				return {"style": place, "icon": game[0].get_slice(" ", 0)}
	for level in G.SCHOOL.values():
		for i in level.size():
			if level[i][2] == gid:
				return {"style": "school", "prop": ["numbers", "letters", "shapes"][i]}
	for job in G.JOBS:
		if job[1] == gid:
			return {"style": "work", "icon": job[0].get_slice(" ", 0)}
	for game in G.PET_GAMES:
		if game[1] == gid:
			return {"style": "park", "icon": game[0].get_slice(" ", 0)}
	return {"style": "art_class"}


func game_intro(gid: String) -> void:
	var g = Games.make(gid)
	var room := Venue.new()
	var animal: Dictionary = G.my_pet() if g.pet else {}
	var gear := _gear(gid)
	gear.start = true
	room.build(self, g.title, "intro_" + gid, gear.style, "Tap to start or drag the object to your character.", G.in_uniform(gid), animal)
	room.put(gear.get("prop", gid), "Start!", main.start_game.bind(gid), "", gear)
	if gid == "pool":
		room.top(mk_btn("2 players here", YELLOW, _local_pool, 17))
	if gid in ["chef", "farm", "fish", "pool"] and Net.online and not Net.friends.is_empty():
		room.top(mk_btn("Play together", GREEN, Party.invite.bind("p_" + gid), 17))
	var instructions := mk_lbl(g.how, 19, INK, 810)
	instructions.add_theme_stylebox_override("normal", sbox(CREAM, 16, 9, false))
	room.tools.add_child(instructions)
	if G.LEVELED.has(gid):
		var row := hbox()
		room.tools.add_child(row)
		for i in 3:
			row.add_child(mk_btn(G.LEVEL_NAMES[i], YELLOW if G.level(gid) == i else Color.WHITE, func():
				G.set_level(gid, i)
				game_intro(gid), 18, Vector2(150, 46)))


func _local_pool() -> void:
	main.start_game("pool")
	main.mini.game.two_players()


func result(gid: String, g, coins: int, bonus := 0) -> void:
	var v = open("", false)
	var party = gid.begins_with("p_")
	var doubles: bool = gid == "pool" and g.duo
	if doubles:
		v.add_child(mk_lbl("Player %d wins!" % (g.winner+1) if g.winner >= 0 else "Game over", 32, RED))
	elif party:
		# a play-together game says who won instead of a score
		v.add_child(mk_lbl(g.end_text if g.end_text != "" else "Thanks for playing!", 32, RED, 460.0))
	else:
		v.add_child(mk_lbl("Great job! 🎉" if g.score > 0 else "Good try!", 36, RED))
		v.add_child(mk_lbl("You scored %d ⭐" % g.score, 22))
		for tab in G.score_groups:
			if gid in G.score_groups[tab] and G.save.game_scores.has(gid):
				var best = G.save.game_scores[gid].best
				v.add_child(mk_btn("Best: %d stars   ·   High Scores" % best, Color.WHITE, func():
					high_scores(tab, func(): result(gid, g, coins, bonus)), 17))
				break
	var reward := PanelContainer.new()
	var chip := sbox(Color("#ffedac"), 22, 12, false)
	chip.border_color = Color("#edcf71")
	chip.set_border_width_all(2)
	reward.add_theme_stylebox_override("panel", chip)
	reward.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reward.custom_minimum_size.x = 156
	reward.add_child(mk_lbl("+%d 🪙" % (coins + bonus), 42, Color("#674613")))
	v.add_child(reward)
	if coins + bonus > 0 and not reduced_motion():
		_center_pivot(reward)
		reward.scale = Vector2.ONE * 0.9
		var bounce := reward.create_tween()
		bounce.tween_interval(0.08)
		bounce.tween_property(reward, "scale", Vector2.ONE * 1.055, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		bounce.tween_property(reward, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if bonus > 0:
		v.add_child(mk_lbl("😊 Happy bonus: +%d" % bonus, 18, Color("#4a9a5a")))
	if g.fun > 0:
		v.add_child(mk_lbl("🎈 That was fun!", 18, Color("#4a9a5a")))
	var h = hbox(12)
	v.add_child(h)
	if party:
		# playing again means asking the friends again
		if Net.online and not Net.friends.is_empty():
			h.add_child(mk_btn("🔁 Ask again", YELLOW, func():
				main.leave_game()
				Party.invite(gid), 22, Vector2(190, 56)))
	else:
		h.add_child(mk_btn("🔁 Again", YELLOW, _local_pool if doubles else main.start_game.bind(gid), 22, Vector2(170, 56)))
	h.add_child(mk_btn("✔ Done", GREEN, func(): main.leave_game(), 22, Vector2(170, 56)))


func unlock_city(lvl: int) -> void:
	if lvl != G.save.cityLevel + 1:
		G.say("🔒 Open %s first!" % G.DISTRICTS[lvl - 1].name)
		return
	var d = G.DISTRICTS[lvl]
	var names = []
	for b in G.places:
		if b.lvl == lvl:
			names.append("%s %s" % [b.icon, b.name])
	confirm("Open %s for %d 🪙?\n\n%s" % [d.name, d.cost, "\n".join(names)], "🔓 Open it!", func(): main.unlock_district(lvl))


# ========================================================== clothes shop

func clothes_shop(tab := "") -> void:
	if tab != "":
		_shop_tab = tab
	var slot = _shop_tab
	var v = open("👕 Clothes Shop", true, Vector2.ZERO, "clothes" + slot)
	var me = G.me()
	var top = hbox(12)
	v.add_child(top)
	top.add_child(mk_lbl("Shopping for %s" % me.name, 18))
	top.add_child(mk_btn("✏️ Change my look", PURPLE, func(): creator(G.save.active, close), 17, Vector2(0, 40)))
	_tabs(v, [["hat", "🎩 Hats"], ["glasses", "👓 Glasses"], ["top", "👕 Tops"], ["acc", "🎒 Extras"]], slot, clothes_shop)
	var fitting = hbox(12)
	v.add_child(fitting)
	var outfit: Dictionary = me.duplicate()
	var preview = mk_pic(Vector2(178, 254), func(ci):
		Art.rr(ci, 0, 0, 178, 254, 24, Color("#cee9ea"))
		Art.rr(ci, 9, 9, 160, 236, 20, Color("#e9faf7"))
		Art.ell(ci, 89, 206, 64, 12, Color("#bddbdb"))
		Art.txt(ci, "Tap a style to try", 89, 229, 16, INK)
		Art.draw_char(ci, outfit, Art.xf(89, 207, 0.95)))
	preview.name = "FittingMirror"
	fitting.add_child(preview)
	var rack := ScrollContainer.new()
	rack.custom_minimum_size = Vector2(500, 254)
	rack.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fitting.add_child(rack)
	_scroll = rack
	var f = flow()
	rack.add_child(f)
	for id in G.WEAR[slot]:
		var price: int = G.WEAR[slot][id]
		if price == 0:
			continue
		var cc = me.duplicate()
		cc[slot] = id
		var pic: Control
		if slot == "top" or slot == "acc":
			pic = mk_pic(Vector2(120, 104), func(ci): Art.draw_char(ci, cc, Art.xf(54, 100, 0.6)))
		else:
			pic = mk_pic(Vector2(120, 104), func(ci): Art.draw_char(ci, cc, Art.xf(60, 150, 0.69)))
		var try_on := Button.new()
		try_on.flat = true
		try_on.name = "Try_" + id
		try_on.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		try_on.accessibility_name = "Try " + G.wear_name(id)
		try_on.pressed.connect(func():
			outfit[slot] = id
			preview.queue_redraw()
			Snd.sfx("tap"))
		pic.add_child(try_on)
		var b: Button
		if not G.owns(slot, id):
			b = mk_btn("🪙 %d" % price, YELLOW, func():
				if G.spend(price):
					G.save.owned[slot + ":" + id] = true
					me[slot] = id
					G.event("shop")
					_wear_changed(), 18)
		elif me.get(slot, "none") == id:
			b = mk_btn("Take off", Color.WHITE, func():
				me[slot] = "tee" if slot == "top" else "none"
				_wear_changed(), 18)
		else:
			b = mk_btn("Wear", GREEN, func():
				me[slot] = id
				_wear_changed(), 18)
		f.add_child(card(pic, G.wear_name(id), [b], 140.0))


func _wear_changed() -> void:
	G.save_game()
	main.refresh_all()
	clothes_shop()


# ============================================================ home store

func _tabs(v: Control, names: Array, cur: String, cb: Callable) -> void:
	var h = hbox(8)
	v.add_child(h)
	for n in names:
		h.add_child(mk_btn(n[1], YELLOW if n[0] == cur else Color.WHITE, cb.bind(n[0]), 18, Vector2(150, 42)))


func home_store(tab: String) -> void:
	var v = open("🛋️ Home Store", true, Vector2(690, 330), "store" + tab)
	_tabs(v, [["furn", "🪑 Furniture"], ["homes", "🏠 Homes"], ["larger_homes", "Larger Homes"]], tab, home_store)
	var f = flow()
	v.add_child(f)
	if tab == "furn":
		for id in G.FURN:
			var d = G.FURN[id]
			var pic = mk_pic(Vector2(130, 108), func(ci):
				Art.rr(ci, 2, 2, 126, 103, 8, Color("#f6ebdc"))
				Art.rr(ci, 2, 90, 126, 15, 5, Color("#dbc2a5"))
				var yoff = 184.0 if d.layer == 1 else 96.0
				Art.draw_furn(ci, id, Art.xf(65, yoff, 0.49)))
			var b: Button
			if G.save.furn.has(id):
				b = mk_btn("✔ Yours", Color.WHITE, Callable(), 17)
				b.disabled = true
			else:
				b = mk_btn("🪙 %d" % d.price, YELLOW, func():
					if G.spend(d.price):
						G.save.furn[id] = true
						G.save_game()
						G.event("shop")
						G.say("Put it in your home with 🔨 Decorate!")
						home_store("furn"), 18)
			f.add_child(card(pic, d.name, [b], 150.0))
	else:
		for id in G.HOMES:
			if (G.place(G.home_address(id)).lvl > 1) == (tab == "larger_homes"):
				f.add_child(_house_card(id, home_store.bind(tab)))


func my_homes() -> void:
	var back := mk_btn("Map", Color.WHITE, map_screen, 17)
	var v := open("🏠 My Homes", true, Vector2(560, 398), "my_homes", back)
	for id in G.HOMES:
		if not G.owns_home(id):
			continue
		var row := hbox(10)
		v.add_child(row)
		var title := mk_lbl("%s · %s" % [G.HOMES[id].name, _house_district(id)], 17)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		row.add_child(mk_btn("Visit %s" % G.HOMES[id].name, GREEN, main.visit_home.bind(id), 16, Vector2(180, 44)))
	v.add_child(mk_btn("Home Store", BLUE, home_store.bind("homes"), 18))


func home_offer(id: String) -> void:
	var v := open(G.HOMES[id].name, true, Vector2.ZERO, "property_" + id)
	v.add_child(_house_card(id, home_offer.bind(id)))


func _house_card(id: String, refresh_list: Callable) -> PanelContainer:
	var d: Dictionary = G.HOMES[id]
	var place := G.place(G.home_address(id))
	var b: Button
	if G.place_locked(place):
		b = mk_btn("Open %s" % G.DISTRICTS[place.lvl].name, Color.WHITE, Callable(), 16)
		b.disabled = true
	elif G.owns_home(id):
		b = mk_btn("Visit %s" % d.name, GREEN, func(): main.visit_home(id), 16)
	else:
		b = mk_btn("Buy for %d coins" % d.price, YELLOW, func():
			if G.buy_home(id):
				refresh_list.call(), 16)
	var size := mk_lbl("%.1fx apartment space" % (d.room / float(G.HOMES.apartment.room)), 15)
	var district := mk_lbl(_house_district(id), 15)
	return card(mk_pic(Vector2(190, 130), func(ci): _home_icon(ci, id)), d.name, [district, size, b], 206.0)


func _house_district(id: String) -> String:
	return G.DISTRICTS[G.place(G.home_address(id)).lvl].name


func _home_icon(ci: CanvasItem, id: String) -> void:
	Art.rr(ci, 0, 0, 190, 128, 14, Color("#bae7f4"))
	Art.circ(ci, 163, 20, 13, Color("#ffedab"))
	Art.rr(ci, 0, 97, 190, 32, 10, Color("#96cd91"))
	for x in [18, 172]:
		Art.tree(ci, x, 108, 0.33)
	Art.polyf(ci, [84, 109, 106, 109, 120, 129, 70, 129], Color("#ffe3ba"))
	Art.miniature(ci, G.place(G.home_address(id)), Vector2(95, 112), Vector2(168, 107))


# ============================================================== pet adoption

func pet_shop(tab: String) -> void:
	var v = open("🐾 Pet Adoption", true, Vector2(690, 330), "pets" + tab)
	_tabs(v, [["adopt", "💛 Adopt"], ["mine", "🐶 My pets"]], tab, pet_shop)
	if tab == "adopt":
		var first = G.save.pets.is_empty()
		v.add_child(mk_lbl("Play together first. Your first pet is free!" if first else "Meet a pet and help it settle in before adopting.", 18, INK))
		var f = flow()
		v.add_child(f)
		for id in G.PET_TYPES:
			var d = G.PET_TYPES[id]
			var price: int = 0 if first else d.price
			var p = {"type": id, "color": d.color, "acc": "none"}
			var pic = mk_pic(Vector2(130, 100), func(ci): Art.draw_pet(ci, p, Art.xf(55, 90, 1.25)))
			var b = mk_btn("Meet · Free!" if first else "Meet · %d 🪙" % price, GREEN if first else YELLOW, func():
				if G.save.pets.size() >= 6:
					G.say("Your home is full of pets already!")
					return
				if G.save.coins < price:
					G.say("Save up %d more coins to adopt this pet." % (price - G.save.coins))
					return
				preload("res://scripts/ui/adoption.gd").new().meet(self, id), 16)
			f.add_child(card(pic, d.name, [b], 150.0))
	else:
		if G.save.pets.is_empty():
			v.add_child(mk_lbl("You don't have a pet yet.\nTap Adopt to find a friend!", 20, INK, 420.0))
			return
		for i in G.save.pets.size():
			v.add_child(_pet_row(i))


func _pet_row(i: int) -> PanelContainer:
	var p = G.save.pets[i]
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", sbox(Color.WHITE, 18, 10))
	var h = hbox(12)
	pc.add_child(h)
	var left = VBoxContainer.new()
	h.add_child(left)
	var pic = mk_pic(Vector2(130, 104), func(ci):
		Art.rr(ci, 0, 0, 130, 104, 14, Color("#e4f0fa"))
		Art.draw_pet(ci, p, Art.xf(55, 94, 1.3)))
	left.add_child(pic)
	left.add_child(mk_lbl("❤️ %d%%" % int(p.get("happy", 50)), 16))
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	h.add_child(right)
	var top = hbox(8)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	right.add_child(top)
	var ne = LineEdit.new()
	ne.text = p.name
	Art.prepare_emoji_for_name(ne.text)
	ne.max_length = 12
	ne.custom_minimum_size = Vector2(170, 40)
	ne.add_theme_stylebox_override("normal", sbox(Color("#f4f1ea"), 12, 8, false))
	ne.add_theme_stylebox_override("focus", sbox(Color("#fff3c4"), 12, 8, false))
	ne.add_theme_color_override("font_color", INK)
	ne.text_changed.connect(func(t):
		Art.prepare_emoji_for_name(t)
		p.name = t
		G.save_game())
	top.add_child(ne)
	if G.save.activePet == i:
		var wb = mk_btn("✔ Walking with you", Color.WHITE, Callable(), 16, Vector2(0, 40))
		wb.disabled = true
		top.add_child(wb)
	else:
		top.add_child(mk_btn("Walk with me", GREEN, func():
			G.save.activePet = i
			_pet_changed(), 16, Vector2(0, 40)))
	var cf = flow()
	right.add_child(cf)
	for col in G.PET_COLORS:
		cf.add_child(opt_btn(p.color == col, false, Vector2(40, 40), func(ci):
			Art.circ(ci, 20, 18, 15, Color(0, 0, 0, 0.14))
			Art.circ(ci, 20, 18, 13, Color(col)), func():
			p.color = col
			_pet_changed()))
	var af = flow()
	right.add_child(af)
	for acc in G.PET_ACC:
		var price: int = G.PET_ACC[acc]
		var owned = price == 0 or G.save.owned.has("petacc:" + acc)
		var label = acc.capitalize() if owned else "%s 🪙%d" % [acc.capitalize(), price]
		af.add_child(mk_btn(label, YELLOW if p.get("acc", "none") == acc else Color("#f4f1ea"), func():
			if not owned:
				if not G.spend(price):
					return
				G.save.owned["petacc:" + acc] = true
				G.event("shop")
			p.acc = acc
			_pet_changed(), 15, Vector2(0, 36)))
	var bf = hbox(8)
	bf.alignment = BoxContainer.ALIGNMENT_BEGIN
	right.add_child(bf)
	bf.add_child(mk_btn("🐾 Spots: on" if p.get("spots", false) else "🐾 Spots: off", Color("#f4f1ea"), func():
		p["spots"] = not p.get("spots", false)
		_pet_changed(), 15, Vector2(0, 36)))
	bf.add_child(mk_btn("🦴 Give a treat  🪙%d" % G.TREAT_COST, GREEN, func():
		if int(p.get("happy", 50)) >= 100:
			G.say("%s is as happy as can be! ❤️" % p.name)
			return
		if G.spend(G.TREAT_COST):
			p["happy"] = min(100, int(p.get("happy", 50)) + 15)
			G.say("%s loved the treat! ❤️" % p.name)
			_pet_changed(), 15, Vector2(0, 36)))
	return pc


func _pet_changed() -> void:
	G.save_game()
	main.refresh_all()
	pet_shop("mine")


# ============================================================= coin shop

func coin_shop() -> void:
	var v = open("🪙 Coins")
	v.add_child(mk_lbl("You have %d coins" % G.save.coins, 22))
	v.add_child(mk_lbl("Earn coins from jobs, daily goals and games.", 18, INK, 420.0))
	v.add_child(mk_btn("See Daily Goals", YELLOW, goals_screen))


# ========================================================= decorate tray

func show_tray(on: bool) -> void:
	if tray == null:
		return
	if mode == "home":
		btn_jump.visible = not on
	var keep := 0
	if tray.visible and tray.get_child_count() > 0:
		var old_scroll = tray.get_child(0).get_child(1) as ScrollContainer
		keep = old_scroll.scroll_horizontal
	tray.visible = on
	for c in tray.get_children():
		c.hide()
		tray.remove_child(c)
		c.queue_free()
	if not on:
		return
	var row = hbox(8)
	tray.add_child(row)
	row.add_child(mk_btn("✔ Done", GREEN, func(): main.home.set_edit(false), 20, Vector2(96, 76)))
	var sc = ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sc)
	var h = hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	sc.add_child(h)
	if keep > 0:
		_restore_scroll(sc, 0, keep)
	for id in G.FURN:
		if G.save.furn.has(id):
			var yoff = 150.0 if G.FURN[id].layer == 1 else 70.0
			h.add_child(opt_btn(main.home.is_placed(id), false, Vector2(84, 76), func(ci): Art.draw_furn(ci, id, Art.xf(42, yoff, 0.38)), func():
				main.home.toggle_item(id)
				show_tray(true)))
	h.add_child(mk_lbl("  Walls", 15, Color("#8a8aa0")))
	for col in G.WALLS:
		h.add_child(opt_btn(G.save.home.wall == col, false, Vector2(46, 76), func(ci): Art.rr(ci, 8, 20, 30, 34, 8, Color(col)), func():
			G.save.home.wall = col
			main.home._changed()
			show_tray(true)))
	h.add_child(mk_lbl("  Floor", 15, Color("#8a8aa0")))
	for col in G.FLOORS:
		h.add_child(opt_btn(G.save.home.floor == col, false, Vector2(46, 76), func(ci): Art.rr(ci, 8, 20, 30, 34, 8, Color(col)), func():
			G.save.home.floor = col
			main.home._changed()
			show_tray(true)))

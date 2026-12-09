extends CanvasLayer
## Owns the HUD, the shared menu frame, and the feature scripts that fill it.

const Art = preload("res://scripts/draw/art.gd")
const Furniture = preload("res://scripts/draw/furniture.gd")
const Preview = preload("res://scripts/draw/preview.gd")
const Menus = preload("res://scripts/ui/menus.gd")
const Shops = preload("res://scripts/ui/shops.gd")
const CharacterCreator = preload("res://scripts/ui/character_creator.gd")
const OnlineMenus = preload("res://scripts/ui/online_menus.gd")
const Library = preload("res://scripts/ui/library.gd")
const ArtClass = preload("res://scripts/ui/art_class.gd")
const ParentSettings = preload("res://scripts/ui/parent_settings.gd")

const YELLOW := Color("#ffd93d")
const GREEN := Color("#6bcb77")
const BLUE := Color("#4d96ff")
const RED := Color("#ff6b6b")
const PURPLE := Color("#9b5de5")
const INK := Color("#444455")
const CREAM := Color("#fffaf0")

var main

var menus: Menus
var shops: Shops
var characters: CharacterCreator
var online: OnlineMenus
var library: Library
var art_class: ArtClass
var settings: ParentSettings

var root: Control
var hud: Control
var coin_btn: Button
var clock_btn: Button
var sound_btn: Button
var needs_pic: Control
var goals_btn: Button
var friends_btn: Button
var btn_l: Button
var btn_r: Button
var actions: HBoxContainer
var actions_key := "?"
var toasts: VBoxContainer
var tray: PanelContainer
var modal: Control
var fade_rect: ColorRect
var mode := "menu"
var _scroll: ScrollContainer
var _screen := ""


# --- Helpers ---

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
	var fc = Color.WHITE if col.get_luminance() < 0.55 else INK
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(k, fc)
	b.add_theme_font_size_override("font_size", fs)
	if cb.is_valid():
		b.pressed.connect(func():
			Snd.sfx("tap")
			cb.call())
	return b


func _style_btn(b: Button, col: Color) -> void:
	b.add_theme_stylebox_override("normal", sbox(col))
	b.add_theme_stylebox_override("hover", sbox(col))
	b.add_theme_stylebox_override("pressed", sbox(col.darkened(0.12)))
	b.add_theme_stylebox_override("disabled", sbox(col.lerp(Color("#d5d5dd"), 0.6)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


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
			var ring = sbox(Color("#fff6cf"), 16, 10, false)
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


# --- HUD ---

func _ready() -> void:
	settings = ParentSettings.new(self)
	add_child(settings)
	menus = Menus.new(self)
	add_child(menus)
	shops = Shops.new(self)
	add_child(shops)
	characters = CharacterCreator.new(self)
	add_child(characters)
	online = OnlineMenus.new(self)
	add_child(online)
	library = Library.new(self)
	add_child(library)
	art_class = ArtClass.new(self)
	add_child(art_class)

	layer = 10
	var th = Theme.new()
	th.default_font = Art.font()
	th.default_font_size = 18
	root = Control.new()
	root.theme = th
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_hud()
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
	top.add_theme_constant_override("separation", 8)
	hud.add_child(top)

	coin_btn = mk_btn("🪙 0", Color.WHITE, shops.coin_shop, 20, Vector2(118, 46))
	top.add_child(coin_btn)
	clock_btn = mk_btn("", Color.WHITE, Callable(), 17, Vector2(128, 46))
	clock_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(clock_btn)

	# how hungry, sleepy and bored the character is
	var np = mk_btn("", Color.WHITE, menus.needs_info, 18, Vector2(216, 46))
	top.add_child(np)
	needs_pic = mk_pic(Vector2(204, 30), _draw_needs)
	needs_pic.position = Vector2(8, 6)
	np.add_child(needs_pic)
	top.add_child(_spacer())

	goals_btn = mk_btn("⭐ 3", Color.WHITE, menus.goals_screen, 20, Vector2(72, 46))
	top.add_child(goals_btn)
	top.add_child(mk_btn("🗺️ Map", YELLOW, menus.map_screen, 20, Vector2(104, 46)))
	friends_btn = mk_btn("👫", Color.WHITE, online.friends_screen, 20, Vector2(48, 46))
	top.add_child(friends_btn)
	Prof.changed.connect(online._prof_changed)
	Party.changed.connect(online._party_changed)
	Net.changed.connect(func():
		refresh()
		if _screen == "friends":
			online.friends_screen())
	var character_btn = mk_btn("👤", Color.WHITE, main.character_menu, 20, Vector2(48, 46))
	character_btn.tooltip_text = "Character tray"
	top.add_child(character_btn)
	top.add_child(mk_btn("❓", Color.WHITE, menus.help, 20, Vector2(48, 46)))
	sound_btn = mk_btn("🔊", Color.WHITE, _toggle_sound, 20, Vector2(48, 46))
	top.add_child(sound_btn)

	btn_l = _arrow("◀", 16, -1)
	btn_r = _arrow("▶", 108, 1)

	actions = HBoxContainer.new()
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.offset_left = -744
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

	toasts = VBoxContainer.new()
	toasts.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toasts.offset_top = 66
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts)


func _arrow(text: String, x: float, dir: int) -> Button:
	var b = mk_btn(text, Color(1, 1, 1, 0.9), Callable(), 30, Vector2(80, 80))
	b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b.offset_left = x
	b.offset_right = x + 80
	b.offset_top = -98
	b.offset_bottom = -18
	b.button_down.connect(func(): G.move = dir)
	b.button_up.connect(func():
		if G.move == dir:
			G.move = 0)
	hud.add_child(b)
	return b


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


func _toggle_sound() -> void:
	G.save.sound = not G.save.get("sound", true)
	G.save_game()
	G.changed.emit()


func set_mode(m: String) -> void:
	mode = m
	hud.visible = m == "city" or m == "home" or m == "mall"
	refresh()


func refresh() -> void:
	if coin_btn == null:
		return
	coin_btn.text = "🪙 %d" % G.save.coins
	clock_btn.text = G.clock_text()
	sound_btn.text = "🔊" if G.save.get("sound", true) else "🔇"
	needs_pic.queue_redraw()
	var left = G.goals_left()
	goals_btn.text = "⭐ %d" % left if left > 0 else "⭐ ✔"
	friends_btn.text = "👫 %d" % (Net.friends.size() + 1) if Net.online else "👫"
	friends_btn.visible = G.online_allowed()
	_style_btn(friends_btn, GREEN if Net.online else Color.WHITE)


## list = [[label, callable], ...]. The key stops it rebuilding every frame.
func set_actions(key: String, list: Array) -> void:
	if key == actions_key:
		return
	actions_key = key
	for c in actions.get_children():
		c.queue_free()
	var cols = [GREEN, YELLOW, BLUE]
	for i in list.size():
		actions.add_child(mk_btn(list[i][0], cols[i % 3], list[i][1], 22, Vector2(0, 58)))


func show_toast(msg: String) -> void:
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", sbox(Color("#3d3d5c"), 18, 10, false))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pc.add_child(mk_lbl(msg, 18, Color.WHITE))
	toasts.add_child(pc)
	var tw = create_tween()
	tw.tween_interval(1.8)
	if not reduced_motion():
		tw.tween_property(pc, "modulate:a", 0.0, 0.4)
	tw.tween_callback(pc.queue_free)


func fade(cb: Callable) -> void:
	if reduced_motion():
		cb.call()
		return
	var tw = create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.18)
	tw.tween_callback(cb)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.25)


func reduced_motion() -> bool:
	return G.reduced_motion()


# --- Menu frame ---

## Opens a menu panel and returns the box to put things in.
func open(title: String, closable := true, scroll := Vector2.ZERO, key := "") -> VBoxContainer:
	var keep := 0
	if key != "" and key == _screen and is_instance_valid(_scroll):
		keep = _scroll.scroll_vertical
	_screen = key
	_scroll = null
	for c in modal.get_children():
		c.queue_free()
	modal.visible = true
	G.modal = true
	G.move = 0
	var scrim = ColorRect.new()
	scrim.color = Color(0.12, 0.16, 0.36, 0.5)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(scrim)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", sbox(CREAM, 28, 16))
	center.add_child(pc)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	if title != "" or closable:
		var head = HBoxContainer.new()
		v.add_child(head)
		var tl = mk_lbl(title, 26)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(tl)
		if closable:
			head.add_child(mk_btn("✖", RED, close, 18, Vector2(46, 44)))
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


func _restore_scroll(sc: ScrollContainer, v: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = v


func close() -> void:
	library.hush()
	for c in modal.get_children():
		c.queue_free()
	modal.visible = false
	G.modal = false
	_screen = ""


func confirm(text: String, yes: String, cb: Callable) -> void:
	var v = open("", false)
	v.add_child(mk_lbl(text, 22, INK, 420.0))
	var h = hbox(12)
	v.add_child(h)
	h.add_child(mk_btn(yes, GREEN, cb, 22, Vector2(160, 54)))
	h.add_child(mk_btn("Not now", Color.WHITE, close, 22, Vector2(160, 54)))


# --- Decorate tray ---

func show_tray(on: bool) -> void:
	if tray == null:
		return
	tray.visible = on
	for c in tray.get_children():
		c.queue_free()
	if not on:
		return
	var sc = ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tray.add_child(sc)
	var h = hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	sc.add_child(h)
	h.add_child(mk_btn("✔ Done", GREEN, func(): main.home.set_edit(false), 20, Vector2(96, 76)))
	for id in G.FURN:
		if G.save.furn.has(id):
			var yoff = 150.0 if G.FURN[id].layer == 1 else 70.0
			h.add_child(opt_btn(main.home.is_placed(id), false, Vector2(84, 76), func(ci): Furniture.draw_furn(ci, id, Art.xf(42, yoff, 0.38)), func():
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

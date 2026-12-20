extends Node
## Grown-up controls for play mode, sound, movement effects, and online access.

var ui
var save_tools


func _init(game_ui) -> void:
	ui = game_ui
	save_tools = preload("res://scripts/ui/save_tools.gd").new(ui)
	add_child(save_tools)


func request_access(back: Callable) -> void:
	gate(func(): screen(back), back)


func gate(cb: Callable, back := Callable()) -> void:
	var a = randi_range(6, 9)
	var b = randi_range(6, 9)
	var v = ui.open("Grown-ups only", not back.is_valid())
	v.add_child(ui.mk_lbl("Please ask a grown-up to answer:", 20, ui.INK, 400.0))
	v.add_child(ui.mk_lbl("%d × %d = ?" % [a, b], 40, ui.BLUE))
	var le = LineEdit.new()
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.max_length = 3
	le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	le.custom_minimum_size = Vector2(160, 50)
	le.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	le.add_theme_stylebox_override("normal", ui.sbox(Color.WHITE, 14, 8))
	le.add_theme_stylebox_override("focus", ui.sbox(Color("#fff3c4"), 14, 8))
	le.add_theme_color_override("font_color", ui.INK)
	le.add_theme_font_size_override("font_size", 26)
	v.add_child(le)
	var keypad = GridContainer.new()
	keypad.columns = 6
	keypad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(keypad)
	for digit in "1234567890":
		keypad.add_child(ui.mk_btn(digit, Color.WHITE, func():
			if le.text.length() < le.max_length:
				le.text += digit, 21, Vector2(55, 47)))
	keypad.add_child(ui.mk_btn("Del", Color.WHITE, func(): le.text = le.text.left(-1), 16, Vector2(55, 47)))
	var ok = ui.mk_btn("OK", ui.GREEN, func():
		if le.text.strip_edges() == str(a * b):
			cb.call()
		else:
			Snd.sfx("bad")
			G.say("That's not right. Ask a grown-up to help."), 22, Vector2(160, 54))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ok)
	if back.is_valid():
		var cancel = ui.mk_btn("Back", Color.WHITE, back, 18, Vector2(160, 44))
		cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(cancel)


func screen(back: Callable) -> void:
	var v = ui.open("Grown-up settings", false, Vector2.ZERO, "settings")
	var toggles = GridContainer.new()
	toggles.columns = 2
	toggles.add_theme_constant_override("h_separation", 8)
	toggles.add_theme_constant_override("v_separation", 8)
	v.add_child(toggles)
	var relaxed = G.is_relaxed()
	_add_toggle(toggles, "Relaxed play", relaxed, func():
		G.save.play_mode = "challenge" if relaxed else "relaxed"
		G.save_game()
		G.changed.emit()
		screen(back))
	for option in [["sound", "All audio"], ["music", "Background music"], ["effects", "Sound effects"], ["instruments", "Instruments"]]:
		var key: String = option[0]
		_add_toggle(toggles, option[1], G.save[key], func():
			G.save[key] = not G.save[key]
			G.save_game()
			G.changed.emit()
			screen(back))
	_add_device_toggle(toggles, "reduced_motion", "Reduce motion", back)
	_add_device_toggle(toggles, "online", "Online access", back)
	v.add_child(ui.mk_lbl(
		"Relaxed play pauses needs and keeps walking speed steady. Challenges and their rewards are still available.",
		17, ui.INK, 520.0))
	v.add_child(ui.mk_lbl("Motion and online settings apply to this device. Turning online access off keeps your current progress here.", 17, ui.INK, 520.0))
	v.add_child(ui.mk_btn("Save tools", ui.BLUE, func(): save_tools.screen(func(): screen(back)), 18))
	v.add_child(ui.mk_btn("Done", ui.GREEN, back, 19, Vector2(0, 46)))


func _add_device_toggle(v: Control, key: String, label: String, back: Callable) -> void:
	_add_toggle(v, label, G.device_settings[key], func():
		if G.set_device_setting(key, not G.device_settings[key]):
			screen(back))


func _add_toggle(v: Control, label: String, enabled: bool, toggle: Callable) -> void:
	var status = "On" if enabled else "Off"
	v.add_child(ui.mk_btn("%s: %s" % [label, status], ui.GREEN if enabled else Color.WHITE, toggle, 19, Vector2(256, 46)))

extends Node
## What every test file shares: the link to the game, and helpers that wait, tap buttons
## and print a line for each check. The tests drive the real game, so they find real bugs.

var main          # the game itself (scripts/core/main.gd)
var failures := 0


## Each test file starts here, with the switch it was asked for (for example "--shot=city").
func run(_arg: String) -> void:
	pass


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _check(what: String, ok: bool) -> void:
	if not ok:
		failures += 1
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
	var b = _find_btn(main.ui.modal if G.modal else main.ui.root, text)
	if b == null:
		_check("no button '%s'" % text, false)
		return
	# Wait for the first layout pass when a scene has just been mounted.
	if not b.size.x or not b.size.y:
		await get_tree().process_frame
		await get_tree().process_frame
	if main.ui._screen == "map" and is_instance_valid(main.ui._map_scroll) and main.ui._map_scroll.is_ancestor_of(b):
		main.ui._map_scroll.ensure_control_visible(b)
		await get_tree().process_frame
	await _click_at(b.get_global_rect().get_center())
	await get_tree().process_frame
	await get_tree().process_frame


## Ends the mini game that is running and closes its result screen.
func _end_game() -> void:
	main.mini.finish()
	await _wait(0.2)
	await _click("Done")


## A made-up saved game, so tests never touch the player's own.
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


## Test helper: an art class game with something already on the paper.
func _art_demo(kind: String):
	main.start_game("art_" + kind)
	var g = main.mini.game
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

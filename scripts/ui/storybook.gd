extends Control
## An open book with a draggable page edge and a turn animation. The same
## callbacks power the page corners, swipes and the keyboard-accessible controls.
const Art = preload("res://scripts/draw/art.gd")
const SIZE := Vector2(900, 382)
var book: Dictionary
var page: int
var back: Callable
var forward: Callable
var _pointer := -1
var _start: Vector2
var _fold := 0.0


func setup(ui, bi: int, index: int, previous: Callable, next: Callable) -> void:
	name = "Storybook"
	book = ui.Books.LIST[bi]
	page = index
	back = previous
	forward = next
	var room := preload("res://scripts/ui/play_floor.gd").new()
	room.mount(ui, book.title, "reading", self, SIZE, "Swipe or tap a page to turn it.", false)
	room.footer.add_child(ui.mk_btn("✖", ui.RED, ui.close, 18))
	room.stage.resized.connect(_release)
	var words: Label = ui.mk_lbl(book.pages[page][1], 23, ui.INK, 362)
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.position = Vector2(474, 45)
	words.size = Vector2(362, 268)
	add_child(words)
	var controls = ui.hbox(12)
	room.actions.add_child(controls)
	controls.add_child(ui.mk_btn("📚 Books" if page == 0 else "◀ Back", Color.WHITE, previous, 20, Vector2(150, 54)))
	controls.add_child(ui.mk_btn("🔇 Stop reading" if ui.read_aloud else "🔊 Read to me",
		ui.PURPLE if ui.read_aloud else Color("#e0c3fc"), ui._toggle_read.bind(bi, page), 20, Vector2(250, 54)))
	var last: bool = page == book.pages.size() - 1
	controls.add_child(ui.mk_btn("The End ⭐" if last else "Next ▶", ui.YELLOW if last else ui.GREEN, next, 20, Vector2(150, 54)))
	if not G.reduced_motion():
		var tween := create_tween()
		tween.tween_method(_bend, 0.85, 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _bend(value: float) -> void:
	_fold = value
	queue_redraw()


func _release() -> void:
	_pointer = -1
	_bend(0)


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var finger := -2
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger = event.index
	elif not (event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if _pointer == finger and not G.reduced_motion():
			_bend(clampf((_start.x - event.position.x) / 280, -1, 1))
	elif event.pressed:
		if _pointer == -1:
			_pointer = finger
			_start = event.position
	elif finger == _pointer:
		_release()
		if event.canceled or not Rect2(Vector2.ZERO, SIZE).has_point(event.position):
			return
		var delta: Vector2 = event.position - _start
		if absf(delta.y) > maxf(23, absf(delta.x)):
			return
		Snd.sfx("tap")
		if delta.x < -38 or (absf(delta.x) <= 38 and event.position.x >= 450):
			forward.call()
		elif page > 0:
			back.call()


func _draw() -> void:
	var tint := Color(book.col)
	Art.ell(self, 450, 357, 423, 23, Color(0.2, 0.12, 0.1, 0.17))
	Art.rr(self, 9, 14, 882, 354, 25, tint.darkened(0.42))
	for x in [23, 451]:
		Art.rr(self, x, 24, 426, 333, 18, Color("#decaa7"))
		Art.rr(self, x, 13, 426, 333, 18, Color("#fffbed"))
	Art.rr(self, 436, 26, 27, 309, 7, Color(0.48, 0.25, 0.1, 0.08))
	Art.rr(self, 43, 35, 381, 256, 17, tint.lightened(0.52))
	Art.circ(self, 372, 87, 29, Color("#ffcc64"))
	Art.ell(self, 194, 248, 150, 42, tint)
	Art.ell(self, 321, 252, 102, 39, tint.darkened(0.15))
	var symbols: String = book.pages[page][0]
	var fs := 58
	while fs > 18 and Art.txt_w(symbols, fs) > 318: fs -= 2
	Art.txt(self, symbols, 222, 105, fs, Color("#2b354b"))
	Art.draw_char(self, G.me(), Art.xf(110, 286, 0.79), {"reach": absf(_fold)})
	draw_set_transform_matrix(Transform2D.IDENTITY)
	Art.stamp(self, "book", Vector2(145, 238), 26)
	Art.txt(self, book.by, 232, 318, 17, Color("#775651"))
	Art.txt(self, "%d / %d" % [page + 1, book.pages.size()], 655, 321, 17, Color("#775651"))
	var edge := 873 if _fold >= 0 else 25
	var span := 32 + 115 * absf(_fold)
	var dx := span if _fold >= 0 else -span
	Art.polyf(self, [edge, 344, edge - dx, 344, edge, 344 - span], tint.darkened(0.28))
	Art.polyf(self, [edge - dx, 344, edge - dx * 0.86, 344 - span * 0.89, edge, 344 - span], tint)

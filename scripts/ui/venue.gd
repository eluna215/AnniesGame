extends Control
## The player enters a venue before choosing a class, job or game.
const Art = preload("res://scripts/draw/art.gd")
const OBJECTS := {
	"school": ["bookshelf", "picture", "piano"], "library": ["bookshelf", "desk", "beanbag"],
	"park": ["toyball", "plant", "toybox"], "farm": ["plant", "table", "petbed"],
	"cafe": ["fridge", "table"], "post": ["picture", "desk"], "hospital": ["bed", "plant"],
	"bank": ["desk", "clock"], "dentist": ["desk", "beanbag"], "icecream": ["fridge"],
	"jobs": ["desk", "bookshelf"], "police": ["tv", "desk"], "fire": ["tv", "bookshelf"],
	"dance": ["piano", "stars"], "beach": ["fishtank"], "fern_trail": ["plant"]
}
var place: Dictionary
var person: Dictionary
var outside := false
var choices: VBoxContainer
var scene: Control
var target := 203.0
var x := 203.0
var phase := 0.0
var face := 1.0
var items: Array
var width := 412.0


func build(ui, b: Dictionary, title: String, key: String, player: Dictionary) -> VBoxContainer:
	place = b
	person = player
	items = OBJECTS.get(b.id, ["toybox", "tv"])
	outside = b.id in ["park", "farm", "beach", "track", "fern_trail"]
	if b.id == "jobs":
		width = 310
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stack.offset_top = 10
	stack.offset_bottom = -10
	stack.offset_left = 15
	stack.offset_right = -15
	var head = ui.hbox(12)
	stack.add_child(head)
	head.add_child(ui.mk_lbl(title, 25))
	var notice = ui.mk_lbl("", 17, ui.INK, 210)
	notice.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(notice)
	head.add_child(ui.mk_btn("✖", ui.RED, ui.close, 18, Vector2(54, 52)))
	var row = ui.hbox(22)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	stack.add_child(row)
	var center := CenterContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(center)
	scene = ui.mk_pic(Vector2(width, 384), _art)
	scene.mouse_filter = MOUSE_FILTER_STOP
	center.add_child(scene)
	scene.gui_input.connect(_tap)
	var menu := CenterContainer.new()
	row.add_child(menu)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 9)
	menu.add_child(choices)
	ui.enter_location(key, self, notice)
	resized.connect(queue_redraw)
	return choices


func _draw() -> void:
	var wall := Color("#c1e9fa") if outside else Color(place.color).lightened(0.72)
	var floor_color := Color("#a9d888") if outside else Color("#edc494")
	if place.id == "beach": floor_color = Color("#f4d99e")
	var y := size.y / 2.0 + 130
	draw_rect(Rect2(Vector2.ZERO, size), wall)
	draw_rect(Rect2(0, y, size.x, size.y - y), floor_color)
	if outside:
		Art.circ(self, 83, 134, 45, Color("#ffe194"))
		for i in range(0, int(size.x), 160):
			Art.ell(self, i, y, 110, 60, floor_color.darkened(0.08))
	else:
		Art.rr(self, 0, y - 18, size.x, 18, 0, Color("#cf926a"))
		for line in range(int(y), int(size.y), 53):
			Art.line(self, 0, line, size.x, line, floor_color.darkened(0.09), 2)
	Art.rr(self, 0, 0, size.x, 72, 0, Color("#fff8ed"))


func _art(ci: CanvasItem) -> void:
	if not outside:
		Art.rr(ci, width / 2 - 124, 12, 248, 172, 22, Color.WHITE)
		Art.rr(ci, width / 2 - 115, 21, 230, 154, 16, Color("#acdfea"))
		Art.circ(ci, width / 2 + 65, 53, 23, Color("#ffdf77"))
		Art.line(ci, width / 2, 20, width / 2, 181, Color.WHITE, 6)
		Art.line(ci, width / 2 - 115, 92, width / 2 + 115, 92, Color.WHITE, 6)
	else:
		Art.tree(ci, 91, 298, 1.6)
		Art.tree(ci, 286, 290, 1.24)
	for i in items.size():
		var cx := width * (i + 0.5) / items.size()
		var upper: bool = G.FURN[items[i]].layer == 1
		Art.draw_furn(ci, items[i], Art.xf(cx, 294 if upper else 316, 0.83))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Art.ell(ci, width * 0.5, 345, width * 0.47, 26, Color(0.38, 0.17, 0.07, 0.12))
	Art.draw_char(ci, person, Art.xf(x, 357, 1.14, face), {"walk": phase if x != target else 0.0})


func _tap(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		target = clampf(event.position.x, 62, width - 62)
		face = signf(target - x) if target != x else face
		if event.position.y < 310 and place.id not in ["jobs", "intro"]:
			var buttons := choices.get_children().filter(func(c): return c is Button)
			var which := int(event.position.x / width * items.size())
			if which < buttons.size() and not buttons[which].disabled:
				buttons[which].pressed.emit()


func _process(dt: float) -> void:
	if x != target:
		x = move_toward(x, target, dt * 360)
		phase += dt * 14
		scene.queue_redraw()

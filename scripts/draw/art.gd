extends RefCounted
## Shared drawing primitives, lettering, and small illustrations.

const DARK := Color("#2b2b3a")

static var _font: Font
static var _disks := {}
static var _rounded_masks := {}


static func font() -> Font:
	if _font == null:
		var f = SystemFont.new()
		f.font_names = PackedStringArray(["Arial Rounded MT Bold", "Trebuchet MS", "Verdana", "sans-serif"])
		f.font_weight = 700
		# a browser has no system emoji font to borrow, so the game brings its own
		if OS.has_feature("web") and ResourceLoader.exists("res://fonts/NotoColorEmoji.ttf"):
			f.fallbacks = [load("res://fonts/NotoColorEmoji.ttf")]
		_font = f
	return _font


static func xf(x: float, y: float, s := 1.0, flip := 1.0) -> Transform2D:
	return Transform2D(Vector2(s * flip, 0), Vector2(0, s), Vector2(x, y))


## Restore the canvas after drawing with a temporary transform.
static func reset_transform(ci: CanvasItem) -> void:
	ci.draw_set_transform_matrix(Transform2D())


# --- Primitives ---

static func _clean(pts: PackedVector2Array) -> PackedVector2Array:
	var out = PackedVector2Array()
	for p in pts:
		if out.size() == 0 or out[out.size() - 1].distance_squared_to(p) > 0.0004:
			out.append(p)
	if out.size() > 1 and out[0].distance_squared_to(out[out.size() - 1]) < 0.0004:
		out.remove_at(out.size() - 1)
	return out


static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	pts = _clean(pts)
	if pts.size() >= 3:
		_fill_polygon(ci, pts, col)


static func _fill_polygon(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	ci.draw_colored_polygon(pts, col)
	# Web and iOS use the Compatibility renderer, which has no 2D MSAA.
	# Keep translucent fills in one layer so the outline cannot darken them.
	if col.a >= 0.999:
		var rim := pts.duplicate()
		rim.append(rim[0])
		ci.draw_polyline(rim, col, 0.85, true)


## Polygon from a flat list: [x1, y1, x2, y2, ...]
static func polyf(ci: CanvasItem, a: Array, col: Color) -> void:
	var pts = PackedVector2Array()
	for i in range(0, a.size(), 2):
		pts.append(Vector2(a[i], a[i + 1]))
	poly(ci, pts, col)


static func arc_pts(cx: float, cy: float, r: float, a0: float, a1: float, n := 14) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n + 1:
		var a = a0 + (a1 - a0) * i / float(n)
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return pts


static func quad_pts(p0: Vector2, p1: Vector2, p2: Vector2, n := 8) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n + 1:
		var t = i / float(n)
		pts.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
	return pts


## Cache outlines for unusually large corners that use the geometry path.
static var _shapes := {}
const SHAPES_MAX := 6000


static func _keep(key, pts: PackedVector2Array) -> PackedVector2Array:
	if _shapes.size() >= SHAPES_MAX:
		_shapes.clear()
	_shapes[key] = pts
	return pts


static func rr(ci: CanvasItem, x: float, y: float, w: float, h: float, r: float, col: Color) -> void:
	r = min(r, min(w, h) * 0.5)
	if r < 0.5:
		ci.draw_rect(Rect2(x, y, w, h), col)
		return
	if r <= 64.0:
		_draw_rounded_mask(ci, Rect2(x, y, w, h), r, col)
		return
	var key = Vector3(w, h, r)
	var pts = _shapes.get(key)
	if pts == null:
		pts = PackedVector2Array()
		var corners = [[w - r, r, -PI / 2], [w - r, h - r, 0.0], [r, h - r, PI / 2], [r, r, PI]]
		var seg = clampi(int(r / 3.0), 6, 18)
		for c in corners:
			for i in seg + 1:
				var a = c[2] + (PI / 2) * i / float(seg)
				pts.append(Vector2(c[0] + cos(a) * r, c[1] + sin(a) * r))
		pts = _keep(key, _clean(pts))
	if pts.size() >= 3:
		_fill_polygon(ci, Transform2D(0.0, Vector2(x, y)) * pts, col)


## Stretch the flat portions of a white mask and leave its smooth corners at their original size.
static func _draw_rounded_mask(ci: CanvasItem, rect: Rect2, radius: float, col: Color) -> void:
	var key := maxi(2, floori(radius * 4.0))
	var texture: ImageTexture = _rounded_masks.get(key)
	var margin := ceili(key * 0.25 + 1.0)
	if texture == null:
		texture = _make_rounded_mask(key * 0.25, margin)
		_rounded_masks[key] = texture
	var corner := Vector2(margin, margin)
	RenderingServer.canvas_item_add_nine_patch(ci.get_canvas_item(), rect.grow(1.0),
		Rect2(Vector2.ZERO, texture.get_size()), texture.get_rid(), corner, corner,
		RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, col)


static func _make_rounded_mask(radius: float, margin: int) -> ImageTexture:
	var side := margin * 2 + 2
	var center := side * 0.5
	var flat_extent := center - 1.0 - radius
	var pixels := PackedByteArray()
	pixels.resize(side * side * 4)
	pixels.fill(255)
	for y in side:
		for x in side:
			var dx := absf(x + 0.5 - center) - flat_extent
			var dy := absf(y + 0.5 - center) - flat_extent
			var distance := Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length() + minf(maxf(dx, dy), 0.0) - radius
			pixels[(y * side + x) * 4 + 3] = roundi(255.0 * clampf(0.5 - distance, 0.0, 1.0))
	return ImageTexture.create_from_image(Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, pixels))


static func circ(ci: CanvasItem, x: float, y: float, r: float, col: Color) -> void:
	ell(ci, x, y, r, r, col)


static func ell(ci: CanvasItem, x: float, y: float, rx: float, ry: float, col: Color) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	var side := clampi(nearest_po2(ceili(2.0 * maxf(rx, ry))), 16, 256)
	var texture: ImageTexture = _disks.get(side)
	if texture == null:
		texture = _make_disk(side)
		_disks[side] = texture
	var half_size := Vector2(rx, ry) * (float(side) / (side - 2.0))
	ci.draw_texture_rect(texture, Rect2(Vector2(x, y) - half_size, half_size * 2.0), false, col)


## A disk close to the size of the drawing keeps the coverage ramp about a pixel wide.
static func _make_disk(side: int) -> ImageTexture:
	var center := (side - 1) * 0.5
	var pixels = PackedByteArray()
	pixels.resize(side * side * 4)
	pixels.fill(255)
	for y in side:
		for x in side:
			var distance := Vector2(x - center, y - center).length()
			pixels[(y * side + x) * 4 + 3] = roundi(255.0 * clampf(center - distance, 0.0, 1.0))
	return ImageTexture.create_from_image(Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, pixels))


static func dome(ci: CanvasItem, cx: float, cy: float, r: float, col: Color) -> void:
	poly(ci, arc_pts(cx, cy, r, PI, TAU, 16), col)


static func star(ci: CanvasItem, x: float, y: float, r: float, col: Color, n := 5) -> void:
	var pts = PackedVector2Array()
	for i in n * 2:
		var a = -PI / 2 + i * PI / n
		var rad = r if i % 2 == 0 else r * 0.45
		pts.append(Vector2(x + cos(a) * rad, y + sin(a) * rad))
	poly(ci, pts, col)


static func line(ci: CanvasItem, x1: float, y1: float, x2: float, y2: float, col: Color, w: float) -> void:
	ci.draw_line(Vector2(x1, y1), Vector2(x2, y2), col, w, true)
	circ(ci, x1, y1, w * 0.5, col)
	circ(ci, x2, y2, w * 0.5, col)


static func txt_w(s: String, size: int) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## align: 0 = centered on x, -1 = starts at x, 1 = ends at x. y is the middle of the text.
static func txt(ci: CanvasItem, s: String, x: float, y: float, size: int, col: Color, align := 0) -> void:
	var px = x
	if align == 0:
		px = x - txt_w(s, size) * 0.5
	elif align > 0:
		px = x - txt_w(s, size)
	ci.draw_string(font(), Vector2(px, y + size * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func button(ci: CanvasItem, b: Dictionary, col: Color, label := "", size := 26, tcol := Color("#444455")) -> void:
	rr(ci, b.x, b.y + 5, b.w, b.h, 20, col.darkened(0.2))
	rr(ci, b.x, b.y, b.w, b.h, 20, col)
	if label != "":
		txt(ci, label, b.x + b.w * 0.5, b.y + b.h * 0.5, size, tcol)


## A speech bubble whose tail points down at (x, y).
static func bubble(ci: CanvasItem, x: float, y: float, s: String) -> void:
	var tw = txt_w(s, 16) + 26
	rr(ci, x - tw * 0.5, y - 40, tw, 36, 14, Color.WHITE)
	polyf(ci, [x - 8, y - 6, x + 8, y - 6, x, y + 6], Color.WHITE)
	txt(ci, s, x, y - 22, 16, Color("#444455"))


static func hit(b: Dictionary, x: float, y: float) -> bool:
	return x >= b.x and x <= b.x + b.w and y >= b.y and y <= b.y + b.h


## A little heart centred on (x, y). s = 1 is about 22 px wide.
static func heart(ci: CanvasItem, x: float, y: float, s: float, col: Color) -> void:
	circ(ci, x - 5.5 * s, y - 3 * s, 6.2 * s, col)
	circ(ci, x + 5.5 * s, y - 3 * s, 6.2 * s, col)
	polyf(ci, [x - 11.2 * s, y - 0.5 * s, x + 11.2 * s, y - 0.5 * s, x, y + 11 * s], col)


# --- Shapes and caterpillar ---

const SHAPE_NAMES := {"circle": "Circle", "square": "Square", "triangle": "Triangle", "star": "Star", "heart": "Heart", "diamond": "Diamond"}


## Draws a simple shape centred on (x, y), about 2r across.
static func shape(ci: CanvasItem, id: String, x: float, y: float, r: float, col: Color) -> void:
	match id:
		"circle":
			circ(ci, x, y, r, col)
		"square":
			rr(ci, x - r * 0.88, y - r * 0.88, r * 1.76, r * 1.76, r * 0.12, col)
		"triangle":
			polyf(ci, [x, y - r, x + r, y + r * 0.85, x - r, y + r * 0.85], col)
		"star":
			star(ci, x, y, r * 1.1, col)
		"heart":
			heart(ci, x, y - r * 0.2, r / 11.0, col)
		"diamond":
			polyf(ci, [x, y - r * 1.1, x + r * 0.8, y, x, y + r * 1.1, x - r * 0.8, y], col)


## A little green caterpillar, about 44 px long, sitting on (x, y).
static func caterpillar(ci: CanvasItem, x: float, y: float, t: float, s := 1.0) -> void:
	for k in 4:
		var bx = x - 18 * s + k * 10 * s
		var by = y - 7 * s - abs(sin(t * 4.0 + k * 0.9)) * 4.0 * s
		circ(ci, bx, by, 7.5 * s, Color("#3f9f4f"))
		circ(ci, bx, by, 6 * s, Color("#8be05a") if k % 2 == 0 else Color("#6fcf4a"))
	var hx = x + 22 * s
	var hy = y - 10 * s - abs(sin(t * 4.0 + 3.6)) * 4.0 * s
	circ(ci, hx, hy, 9.5 * s, Color("#3f9f4f"))
	circ(ci, hx, hy, 8 * s, Color("#a5ee6a"))
	line(ci, hx - 3 * s, hy - 7 * s, hx - 6 * s, hy - 15 * s, Color("#3f9f4f"), 1.6 * s)
	line(ci, hx + 3 * s, hy - 7 * s, hx + 6 * s, hy - 15 * s, Color("#3f9f4f"), 1.6 * s)
	circ(ci, hx - 6 * s, hy - 15 * s, 2 * s, Color("#ff8ac4"))
	circ(ci, hx + 6 * s, hy - 15 * s, 2 * s, Color("#ff8ac4"))
	circ(ci, hx - 3 * s, hy - 1.5 * s, 1.8 * s, DARK)
	circ(ci, hx + 3.5 * s, hy - 1.5 * s, 1.8 * s, DARK)


# --- Food, ghosts ---

const FOOD_NAMES := {"burger": "Burger", "pizza": "Pizza", "hotdog": "Hot dog", "fries": "Fries",
	"salad": "Salad", "icecream": "Ice cream", "juice": "Juice", "donut": "Donut"}


## Draws a food item centred on (x, y). About 60 px across at s = 1.
static func draw_food(ci: CanvasItem, id: String, x: float, y: float, s := 1.0) -> void:
	ci.draw_set_transform_matrix(xf(x, y, s))
	var bun = Color("#e8a857")
	match id:
		"burger":
			rr(ci, -27, 10, 54, 14, 7, bun)
			rr(ci, -30, 1, 60, 11, 5, Color("#7a4a2b"))
			polyf(ci, [-29, -3, 29, -3, 20, 8, 12, -1, 2, 9, -8, -1, -18, 7], Color("#ffd23f"))
			rr(ci, -31, -8, 62, 8, 4, Color("#6bcb77"))
			rr(ci, -26, -12, 52, 6, 3, Color("#ff5a5a"))
			dome(ci, 0, -10, 28, bun)
			for p in [[-12, -24], [2, -30], [14, -22], [-2, -18]]:
				ell(ci, p[0], p[1], 2.6, 1.6, Color("#fff4d6"))
		"pizza":
			polyf(ci, [-28, -20, 28, -20, 0, 30], Color("#ffcf5c"))
			rr(ci, -31, -27, 62, 12, 6, Color("#d9914a"))
			circ(ci, -10, -6, 6, Color("#e0453a"))
			circ(ci, 9, -8, 6, Color("#e0453a"))
			circ(ci, 0, 10, 5.5, Color("#e0453a"))
			circ(ci, -3, -13, 2.5, Color("#5fbf74"))
			circ(ci, 6, 3, 2.5, Color("#5fbf74"))
		"hotdog":
			rr(ci, -30, -4, 60, 20, 10, bun)
			rr(ci, -34, -12, 68, 15, 7.5, Color("#c7523d"))
			for k in 5:
				line(ci, -24 + k * 10, -7 + (k % 2) * 5, -14 + k * 10, -2 - (k % 2) * 5, Color("#ffd23f"), 3)
			rr(ci, -30, 6, 60, 10, 5, bun.darkened(0.12))
		"fries":
			for k in 6:
				rr(ci, -20 + k * 7, -32 + (k % 3) * 5, 6, 40, 2, Color("#ffd23f") if k % 2 == 0 else Color("#f5bd2b"))
			polyf(ci, [-24, -6, 24, -6, 18, 30, -18, 30], Color("#e8402f"))
			rr(ci, -9, 6, 18, 12, 5, Color("#ffd23f"))
		"salad":
			circ(ci, -14, -6, 12, Color("#6bcb77"))
			circ(ci, 2, -12, 13, Color("#5fbf74"))
			circ(ci, 16, -5, 11, Color("#7fd98c"))
			circ(ci, -4, -6, 5.5, Color("#ff5a5a"))
			circ(ci, 12, -12, 4.5, Color("#ff5a5a"))
			circ(ci, 4, -2, 4, Color("#ffd23f"))
			poly(ci, arc_pts(0, -2, 30, 0, PI, 16), Color("#8ecbff"))
			rr(ci, -32, -6, 64, 7, 3, Color("#b9e0ff"))
			rr(ci, -12, 24, 24, 6, 3, Color("#6fb4ee"))
		"icecream":
			polyf(ci, [-15, 0, 15, 0, 0, 32], Color("#e0a964"))
			line(ci, -8, 6, 6, 20, Color("#c98f4a"), 1.5)
			line(ci, 8, 6, -4, 18, Color("#c98f4a"), 1.5)
			circ(ci, 0, -8, 17, Color("#ffb0cf"))
			circ(ci, -9, -20, 12, Color("#fff4d6"))
			circ(ci, 9, -20, 12, Color("#a6e3c3"))
			circ(ci, 0, -32, 5, Color("#e0453a"))
		"juice":
			polyf(ci, [-17, -18, 17, -18, 13, 30, -13, 30], Color("#ff9f43"))
			polyf(ci, [-15.5, 0, 15.5, 0, 13, 30, -13, 30], Color("#ff8a1f"))
			rr(ci, -20, -24, 40, 8, 4, Color.WHITE)
			line(ci, 5, -22, 12, -40, Color("#e0453a"), 4)
			circ(ci, -4, 10, 4, Color("#ffd9a8"))
		"donut":
			ci.draw_arc(Vector2(0, 2), 19, 0, TAU, 32, Color("#d9914a"), 18, true)
			ci.draw_arc(Vector2(0, 0), 19, 0, TAU, 32, Color("#ff8ac4"), 14, true)
			var sp = ["#ffd93d", "#4d96ff", "#ffffff", "#6bcb77"]
			for k in 8:
				var a = TAU * k / 8.0 + 0.3
				line(ci, cos(a) * 17, sin(a) * 17, cos(a + 0.25) * 21, sin(a + 0.25) * 21, Color(sp[k % 4]), 2.5)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## A friendly ghost centred on (x, y). `a` is how see-through it is (0..1).
static func draw_ghost(ci: CanvasItem, x: float, y: float, s: float, a: float, face := 1.0) -> void:
	var pts = arc_pts(x, y, 26 * s, PI, TAU, 16)
	pts.append(Vector2(x + 26 * s, y + 30 * s))
	for k in 3:
		pts.append_array(arc_pts(x + (17.33 - k * 17.33) * s, y + 30 * s, 8.66 * s, 0, PI, 6))
	poly(ci, pts, Color(1, 1, 1, 0.78 * a))
	var fx = x + 4 * s * face
	circ(ci, fx - 9 * s, y - 2 * s, 4 * s, Color(0.2, 0.2, 0.35, a))
	circ(ci, fx + 9 * s, y - 2 * s, 4 * s, Color(0.2, 0.2, 0.35, a))
	ci.draw_arc(Vector2(fx, y + 7 * s), 6 * s, PI * 0.15, PI * 0.85, 8, Color(0.2, 0.2, 0.35, a), 2.2 * s, true)
	circ(ci, fx - 17 * s, y + 6 * s, 4.5 * s, Color(1, 0.55, 0.7, 0.45 * a))
	circ(ci, fx + 17 * s, y + 6 * s, 4.5 * s, Color(1, 0.55, 0.7, 0.45 * a))

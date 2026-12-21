extends RefCounted
## All the game's artwork, drawn from code as flat rounded shapes.
## Every function draws onto a CanvasItem (ci) from inside its _draw().
## Replace these with real sprites later without touching the gameplay code.

static var _font: Font
static var _disks := {}
static var _rounded_masks := {}
static var _startup_emoji: Font
static var _full_emoji: Font
static var _emoji_request: HTTPRequest
static var _emoji_retry_at := 0


static func font() -> Font:
	if _font == null:
		var f = SystemFont.new()
		f.font_names = PackedStringArray(["Arial Rounded MT Bold", "Trebuchet MS", "Verdana", "sans-serif"])
		f.font_weight = 700
		if OS.has_feature("web"):
			_startup_emoji = load("res://fonts/BloomvilleEmoji.ttf")
			f.fallbacks = [_startup_emoji]
		elif OS.has_feature("ios"):
			f.fallbacks = [load("res://fonts/NotoColorEmoji.ttf")]
		_font = f
	return _font


## Extra emoji in custom names can load after the game has opened.
static func prepare_emoji_for_name(text: String) -> void:
	if not OS.has_feature("web") or _full_emoji != null or _emoji_request != null or Time.get_ticks_msec() < _emoji_retry_at:
		return
	font()
	for i in text.length():
		var codepoint = text.unicode_at(i)
		if codepoint >= 0x1f000 and codepoint <= 0x1faff and not _startup_emoji.has_char(codepoint):
			_request_emoji()
			return


static func _request_emoji() -> void:
	var request = HTTPRequest.new()
	_emoji_request = request
	request.timeout = 30.0
	G.add_child(request)
	request.request_completed.connect(func(result, code, _headers, bytes):
		if result == HTTPRequest.RESULT_SUCCESS and code == 200 and not bytes.is_empty():
			var extra = FontFile.new()
			extra.data = bytes
			_full_emoji = extra
			_font = _font.duplicate()
			_font.fallbacks = [extra]
			G.emoji_font_changed.emit()
		_finish_emoji_request())
	var url: String = JavaScriptBridge.eval("new URL('NotoColorEmoji.ttf', location.href).href")
	if request.request(url) != OK:
		_finish_emoji_request()


static func _finish_emoji_request() -> void:
	_emoji_request.queue_free()
	_emoji_request = null
	_emoji_retry_at = Time.get_ticks_msec() + 10000


static func xf(x: float, y: float, s := 1.0, flip := 1.0) -> Transform2D:
	return Transform2D(Vector2(s * flip, 0), Vector2(0, s), Vector2(x, y))


# ------------------------------------------------------------ primitives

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
		texture = ImageTexture.create_from_image(_make_rounded_mask(key * 0.25, margin))
		_rounded_masks[key] = texture
	var corner := Vector2(margin, margin)
	RenderingServer.canvas_item_add_nine_patch(ci.get_canvas_item(), rect.grow(1.0),
		Rect2(Vector2.ZERO, texture.get_size()), texture.get_rid(), corner, corner,
		RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, col)


static func _make_rounded_mask(radius: float, margin: int) -> Image:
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
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, pixels)


static func circ(ci: CanvasItem, x: float, y: float, r: float, col: Color) -> void:
	ell(ci, x, y, r, r, col)


static func ell(ci: CanvasItem, x: float, y: float, rx: float, ry: float, col: Color) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	var side := clampi(nearest_po2(ceili(2.0 * maxf(rx, ry))), 16, 256)
	var texture: ImageTexture = _disks.get(side)
	if texture == null:
		texture = ImageTexture.create_from_image(_make_disk(side))
		_disks[side] = texture
	var half_size := Vector2(rx, ry) * (float(side) / (side - 2.0))
	ci.draw_texture_rect(texture, Rect2(Vector2(x, y) - half_size, half_size * 2.0), false, col)


## A disk close to the size of the drawing keeps the coverage ramp about a pixel wide.
static func _make_disk(side: int) -> Image:
	var center := (side - 1) * 0.5
	var pixels = PackedByteArray()
	pixels.resize(side * side * 4)
	pixels.fill(255)
	for y in side:
		for x in side:
			var distance := Vector2(x - center, y - center).length()
			pixels[(y * side + x) * 4 + 3] = roundi(255.0 * clampf(center - distance, 0.0, 1.0))
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, pixels)


## An opaque fill bar can change width without caching a new outline each frame.
static func meter_fill(ci: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
	var r = h * 0.5
	if w <= h:
		ell(ci, x + w * 0.5, y + r, w * 0.5, r, col)
	else:
		ci.draw_rect(Rect2(x + r, y, w - h, h), col)
		circ(ci, x + r, y + r, r, col)
		circ(ci, x + w - r, y + r, r, col)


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


# ------------------------------------------------------------ characters

const DARK := Color("#2b2b3a")


## Draws a person with their feet at the origin of `base`. About 150 px tall.
static func draw_char(ci: CanvasItem, c: Dictionary, base: Transform2D, o: Dictionary = {}) -> void:
	var ph = o.get("walk", 0.0)
	var seated: bool = o.get("seated", false)
	var stride := sin(float(ph))
	var sw := stride * 9.0
	var jump: float = o.get("jump", 0.0)
	var reach: float = o.get("reach", 0.0)
	var bob := -stride * stride * 3.0 + (15.0 if seated else 0.0)
	var skin = Color(c.skin)
	var topc = Color(c.topColor)
	var botc = Color(c.bottomColor)
	var hairc = Color(c.hairColor)
	var shoes = Color(c.shoes)
	var hat = o.get("hat", "")
	if hat == "":
		hat = c.hat
	var dress = c.top == "dress"

	ci.draw_set_transform_matrix(base)
	if o.get("shadow", true):
		ell(ci, 0, 0, 36, 7, Color(0, 0, 0, 0.16))
	var long_legs = (c.bottom == "pants" or c.bottom == "jeans" or c.bottom == "leggings") and not dress
	var legc = botc if long_legs else skin
	for i in [-1, 1]:
		var lx = i * 12 + i * sw * 0.9
		# Hold the forward shoe briefly while the other foot passes it.
		if not seated and jump == 0.0 and i * stride > 0.0:
			lx += 2.0 * i * sin(absf(stride) * PI)
		var lift := 0.0 if seated else maxf(0.0, i * stride) * maxf(0.0, cos(float(ph))) * 12.0 + jump * (10 if i == 1 else 5)
		rr(ci, lx - 8, -22 if seated else -34 - lift * 0.4, 16, 18 if seated else 30 - lift * 0.6, 6, legc)
		if long_legs and c.bottom == "jeans":
			rr(ci, lx - 8, -17 - lift, 16, 6, 2, botc.lightened(0.45))
		elif long_legs and c.bottom == "leggings":
			if not seated:
				ci.draw_rect(Rect2(lx - 8, -30, 16, 4), Color(1, 1, 1, 0.6))
			ci.draw_rect(Rect2(lx - 8, -19 if seated else -21 - lift, 16, 4), Color(1, 1, 1, 0.6))
		rr(ci, lx - (5 if seated else 10), -10 - lift, 24, 11, 5, shoes)
		rr(ci, lx - 9, -3 - lift, 22, 4, 2, shoes.lightened(0.35))
	var acc = c.get("acc", "none")

	var b2 = base * Transform2D(0.0, Vector2(0, bob))
	ci.draw_set_transform_matrix(b2)
	var hy = -112.0 + stride * 1.1 + jump * 1.8

	# hair behind the head
	match c.hair:
		"long":
			rr(ci, -46, hy - 38, 92, 106, 34, hairc)
		"bob":
			rr(ci, -47, hy - 38, 94, 82, 34, hairc)
		"pony":
			ell(ci, -46, hy + 10, 13, 28, hairc)
		"puffs":
			circ(ci, -40, hy - 30, 21, hairc)
			circ(ci, 40, hy - 30, 21, hairc)
		"curly":
			for a in 9:
				var an = PI + a * PI / 8.0
				circ(ci, cos(an) * 40, hy + sin(an) * 40, 16, hairc)
		"buns":
			circ(ci, -27, hy - 42, 16, hairc)
			circ(ci, 27, hy - 42, 16, hairc)
		"pigtails":
			ell(ci, -47, hy + 24, 12, 27, hairc)
			ell(ci, 47, hy + 24, 12, 27, hairc)
		"afro":
			circ(ci, 0, hy - 8, 60, hairc)
		"side":
			rr(ci, -46, hy - 38, 92, 76, 32, hairc)
		"braid":
			for k in 5:
				circ(ci, 44 + (k % 2) * 4, hy + 6 + k * 15, 11 - k, hairc)

	# things worn on the back
	match acc:
		"cape":
			polyf(ci, [-24, -80, 24, -80, 42, -12, -42, -12], Color("#e0453a"))
		"wings":
			for i in [-1, 1]:
				ell(ci, i * 44, -80, 22, 30, Color(0.75, 0.93, 1.0, 0.9))
				ell(ci, i * 38, -46, 15, 18, Color(0.87, 0.8, 1.0, 0.9))
		"backpack":
			rr(ci, -33, -86, 66, 54, 14, Color("#4d96ff"))
		"balloon":
			line(ci, 42, -44, 56, -150, Color(0.4, 0.4, 0.5, 0.7), 1.5)
			ell(ci, 58, -172, 20, 25, Color("#ff5a5a"))
			polyf(ci, [53, -146, 63, -146, 58, -153], Color("#ff5a5a"))
			ell(ci, 51, -182, 5, 8, Color(1, 1, 1, 0.4))

	# arms
	for i in [-1, 1]:
		var arm_reach := 0.0 if i < 0 and o.get("push", false) else reach
		ci.draw_set_transform_matrix(b2 * Transform2D(-i * (0.12 + stride * 0.30 + jump * 0.69 + arm_reach * 1.6), Vector2(i * 28, -76)))
		rr(ci, -7, 0, 14, 38, 7, skin)
		rr(ci, -8, -2, 16, 32 if c.top == "hoodie" else 18, 7, topc)
	ci.draw_set_transform_matrix(b2)

	# bottoms
	if not dress:
		if c.bottom == "skirt":
			polyf(ci, [-23, -50, 23, -50, 33, -24, -33, -24], botc)
		elif c.bottom == "tutu":
			ell(ci, -19, -36, 17, 12, botc)
			ell(ci, 19, -36, 17, 12, botc)
			ell(ci, 0, -33, 19, 13, botc.lightened(0.2))
		else:
			rr(ci, -24, -50, 48, 26 if c.bottom == "shorts" else 22, 7, botc)

	# top
	rr(ci, -26, -82, 52, 44, 14, topc)
	match c.top:
		"dress":
			polyf(ci, [-24, -52, 24, -52, 37, -20, -37, -20], topc)
		"stripes":
			ci.draw_rect(Rect2(-26, -70, 52, 6), Color(1, 1, 1, 0.75))
			ci.draw_rect(Rect2(-26, -56, 52, 6), Color(1, 1, 1, 0.75))
		"hoodie":
			rr(ci, -14, -56, 28, 14, 6, topc.darkened(0.15))
			line(ci, -6, -80, -6, -68, Color(1, 1, 1, 0.8), 2.5)
			line(ci, 6, -80, 6, -68, Color(1, 1, 1, 0.8), 2.5)
		"overalls":
			rr(ci, -17, -70, 34, 30, 6, botc)
			line(ci, -13, -70, -17, -82, botc, 5)
			line(ci, 13, -70, 17, -82, botc, 5)
			circ(ci, -13, -66, 2.5, Color("#ffd93d"))
			circ(ci, 13, -66, 2.5, Color("#ffd93d"))
		"star":
			star(ci, 0, -61, 12, Color("#ffd93d") if topc.get_luminance() < 0.7 else Color("#ff9f43"))
		"polka":
			for p in [[-15, -71], [1, -64], [15, -72], [-7, -53], [12, -51]]:
				circ(ci, p[0], p[1], 3.4, Color(1, 1, 1, 0.8))
		"heart":
			heart(ci, 0, -62, 1.0, Color.WHITE if topc.get_luminance() < 0.75 else Color("#ff5a7a"))
		"jersey":
			rr(ci, -26, -78, 7, 36, 3, Color(1, 1, 1, 0.8))
			rr(ci, 19, -78, 7, 36, 3, Color(1, 1, 1, 0.8))
			txt(ci, "7", 0, -60, 24, Color.WHITE if topc.get_luminance() < 0.75 else Color("#444455"))
		"sailor":
			polyf(ci, [-22, -82, 22, -82, 0, -56], Color.WHITE)
			polyf(ci, [0, -58, -9, -64, -9, -52], Color("#e0453a"))
			polyf(ci, [0, -58, 9, -64, 9, -52], Color("#e0453a"))
		"jacket":
			rr(ci, -9, -82, 18, 44, 4, Color.WHITE)
			line(ci, -9, -79, -9, -41, topc.darkened(0.3), 2.5)
			line(ci, 9, -79, 9, -41, topc.darkened(0.3), 2.5)
			rr(ci, -23, -56, 10, 9, 2, topc.darkened(0.2))
			rr(ci, 13, -56, 10, 9, 2, topc.darkened(0.2))

	# head
	for side in [-1, 1]:
		circ(ci, side * 40, hy + 6, 8, skin)
		ell(ci, side * 42, hy + 7, 3.5, 4, skin.lerp(Color("#ce7677"), 0.45))
	ell(ci, 0, hy, 42, 40, skin)

	# things worn around the neck
	match acc:
		"scarf":
			rr(ci, -27, -79, 54, 13, 6, Color("#ff6b6b"))
			rr(ci, 8, -72, 12, 26, 4, Color("#ff6b6b"))
			rr(ci, 8, -56, 12, 4, 0, Color.WHITE)
		"necklace":
			ci.draw_arc(Vector2(0, -78), 14, PI * 0.1, PI * 0.9, 12, Color("#ffd23f"), 2.5, true)
			circ(ci, 0, -63, 5, Color("#4fd1c5"))
		"bowtie":
			polyf(ci, [0, -70, -13, -78, -13, -62], Color("#e0453a"))
			polyf(ci, [0, -70, 13, -78, 13, -62], Color("#e0453a"))
			circ(ci, 0, -70, 4, Color("#ff8a8a"))
		"medal":
			line(ci, -9, -74, 0, -58, Color("#4d96ff"), 3.5)
			line(ci, 9, -74, 0, -58, Color("#e0453a"), 3.5)
			circ(ci, 0, -53, 8, Color("#ffd23f"))
			star(ci, 0, -53, 4.5, Color.WHITE)
		"backpack":
			rr(ci, -21, -80, 6, 36, 3, Color("#2c5fb5"))
			rr(ci, 15, -80, 6, 36, 3, Color("#2c5fb5"))
		"cape":
			rr(ci, -24, -79, 48, 9, 4, Color("#e0453a"))
			circ(ci, 0, -74, 4.5, Color("#ffd23f"))

	# hair in front
	match c.hair:
		"bald":
			pass
		"spiky":
			poly(ci, arc_pts(0, hy, 42, PI * 1.08, PI * 1.92, 14), hairc)
			for k in 5:
				var a = PI * 1.16 + k * (PI * 0.68 / 4.0)
				var bx = cos(a) * 36
				var by = hy + sin(a) * 36
				var px = -sin(a) * 11
				var py = cos(a) * 11
				polyf(ci, [bx - px, by - py, cos(a) * 64, hy + sin(a) * 64, bx + px, by + py], hairc)
		"curly":
			for a in 7:
				var an = PI * 1.14 + a * (PI * 0.72 / 6.0)
				circ(ci, cos(an) * 35, hy + sin(an) * 35, 13, hairc)
		"afro":
			poly(ci, arc_pts(0, hy, 42, PI * 1.06, PI * 1.94, 14), hairc)
		"side":
			var sp = arc_pts(0, hy, 42, PI, TAU, 16)
			sp.append_array(quad_pts(Vector2(42, hy), Vector2(41, hy - 14), Vector2(24, hy - 27)))
			sp.append_array(quad_pts(Vector2(24, hy - 27), Vector2(-16, hy - 30), Vector2(-42, hy + 10)))
			poly(ci, sp, hairc)
		"mohawk":
			poly(ci, arc_pts(0, hy, 41, PI * 1.28, PI * 1.72, 8), hairc.darkened(0.15))
			for k in 5:
				var a = PI * 1.3 + k * (PI * 0.4 / 4.0)
				var bx = cos(a) * 36
				var by = hy + sin(a) * 36
				var px = -sin(a) * 9
				var py = cos(a) * 9
				polyf(ci, [bx - px, by - py, cos(a) * 72, hy + sin(a) * 72, bx + px, by + py], hairc)
		_:
			var pts = arc_pts(0, hy, 42, PI, TAU, 16)
			pts.append_array(quad_pts(Vector2(42, hy), Vector2(32, hy - 28), Vector2(4, hy - 20)))
			pts.append_array(quad_pts(Vector2(4, hy - 20), Vector2(-28, hy - 26), Vector2(-42, hy)))
			poly(ci, pts, hairc)

	if o.get("rear",false):
		if c.hair != "bald":
			ell(ci,0,hy-2,43,42,hairc)
			ell(ci,-13,hy-26,19,5,hairc.lightened(.12))
			if c.hair=="pony":
				circ(ci,0,hy+8,16,Color(c.topColor))
				ell(ci,stride*6,hy+35,19,29,hairc)
		if c.acc=="backpack":
			rr(ci,-25,-76,50,49,12,Color("#3668ac"))
			rr(ci,-20,-54,40,22,7,Color("#6aa5dd"))
			star(ci,0,-63,10,Color("#ffe68e"))
		_draw_hat(ci,hat,hy)
		return

	# face (shifted a little toward where the character is looking)
	var fx = 6.0
	var ey = hy + 4
	for i in [-1, 1]:
		var ex = fx + i * 15 + o.get("glance", 0.0)
		match c.eyes:
			"big":
				circ(ci, ex, ey, 8.5, Color.WHITE)
				ell(ci, ex + 1, ey, 6.5, 7.5, DARK)
				circ(ci, ex + 3, ey - 2, 1.8, Color.WHITE)
			"happy":
				ci.draw_arc(Vector2(ex, ey + 3), 7, PI * 1.1, PI * 1.9, 10, DARK, 3.2, true)
			"lash":
				_draw_bright_eye(ci, ex, ey)
				line(ci, ex + i * 4, ey - 4, ex + i * 8, ey - 8, DARK, 1.6)
				line(ci, ex + i * 1, ey - 5, ex + i * 2, ey - 10, DARK, 1.6)
			"wink":
				if i < 0:
					_draw_bright_eye(ci, ex, ey)
				else:
					ci.draw_arc(Vector2(ex, ey + 3), 7, PI * 1.1, PI * 1.9, 10, DARK, 3.2, true)
			"sleepy":
				ci.draw_arc(Vector2(ex, ey - 3), 7, PI * 0.1, PI * 0.9, 10, DARK, 3.2, true)
			"sparkle":
				circ(ci, ex, ey, 9.5, DARK)
				circ(ci, ex + 3, ey - 3, 3.4, Color.WHITE)
				circ(ci, ex - 3, ey + 3.5, 1.7, Color.WHITE)
			_:
				_draw_bright_eye(ci, ex, ey)
		ell(ci, fx + i * 25, hy + 15, 8, 4.8, skin.lerp(Color("#ec818a"), 0.52))
	if c.get("face", "none") != "whiskers":
		ell(ci, fx + 1, hy + 12, 3.2, 2.2, skin.lerp(Color("#a96153"), 0.52))
	match c.get("face", "none"):
		"freckles":
			for i in [-1, 1]:
				for p in [[-4, -2], [3, -1], [0, 3]]:
					circ(ci, fx + i * 25 + p[0], hy + 14 + p[1], 1.7, Color(0.5, 0.28, 0.18, 0.75))
		"hearts":
			for i in [-1, 1]:
				heart(ci, fx + i * 26, hy + 15, 0.55, Color("#ff5a7a"))
		"whiskers":
			for i in [-1, 1]:
				line(ci, fx + i * 20, hy + 12, fx + i * 35, hy + 9, DARK, 1.5)
				line(ci, fx + i * 20, hy + 17, fx + i * 35, hy + 19, DARK, 1.5)
			circ(ci, fx, hy + 8, 3.2, Color("#ff7b8a"))
		"star":
			star(ci, fx + 26, hy + 14, 8, Color("#ffd23f"))
		"bandage":
			rr(ci, fx - 36, hy + 9, 20, 9, 3, Color("#ffe3bd"))
			circ(ci, fx - 26, hy + 13.5, 2, Color("#e8b98a"))
	match c.mouth:
		"open":
			poly(ci, arc_pts(fx, hy + 15, 11, 0, PI, 12), Color("#8c2f39"))
			ell(ci, fx, hy + 22, 6, 3.5, Color("#ff7b8a"))
		"tiny":
			circ(ci, fx, hy + 20, 4, Color("#8c2f39"))
		"grin":
			rr(ci, fx - 13.5, hy + 11.5, 27, 14, 6.5, DARK)
			rr(ci, fx - 11.5, hy + 13.5, 23, 10, 5, Color.WHITE)
		"tongue":
			ci.draw_arc(Vector2(fx, hy + 13), 11, PI * 0.15, PI * 0.85, 12, DARK, 3.2, true)
			ell(ci, fx + 3, hy + 26, 5, 5, Color("#ff7b8a"))
		"cat":
			ci.draw_arc(Vector2(fx - 5.5, hy + 17), 5.5, PI * 0.1, PI * 0.95, 8, DARK, 2.8, true)
			ci.draw_arc(Vector2(fx + 5.5, hy + 17), 5.5, PI * 0.05, PI * 0.9, 8, DARK, 2.8, true)
		"teeth":
			poly(ci, arc_pts(fx, hy + 14, 12, 0, PI, 12), Color("#8c2f39"))
			rr(ci, fx - 9, hy + 14, 18, 5, 2, Color.WHITE)
		_:
			ci.draw_arc(Vector2(fx, hy + 13), 11, PI * 0.15, PI * 0.85, 12, DARK, 3.2, true)

	# glasses
	match c.glasses:
		"round":
			for i in [-1, 1]:
				ci.draw_arc(Vector2(fx + i * 15, ey), 11.5, 0, TAU, 24, DARK, 3.0, true)
			line(ci, fx - 4, ey, fx + 4, ey, DARK, 3.0)
		"shades":
			for i in [-1, 1]:
				rr(ci, fx + i * 15 - 12, ey - 8, 24, 16, 6, DARK)
			line(ci, fx - 4, ey - 3, fx + 4, ey - 3, DARK, 3.0)
		"star":
			for i in [-1, 1]:
				star(ci, fx + i * 15, ey, 14, Color("#ffd93d"))
				circ(ci, fx + i * 15, ey, 4, DARK)
			line(ci, fx - 4, ey, fx + 4, ey, Color("#ffd93d"), 3.0)
		"heart":
			for i in [-1, 1]:
				heart(ci, fx + i * 15, ey, 1.25, Color("#ff5a7a"))
				circ(ci, fx + i * 15, ey - 1, 3.5, DARK)
			line(ci, fx - 3, ey - 2, fx + 3, ey - 2, Color("#ff5a7a"), 3.0)
		"monocle":
			ci.draw_arc(Vector2(fx + 15, ey), 12, 0, TAU, 24, Color("#e2b04a"), 3.0, true)
			line(ci, fx + 25, ey + 7, fx + 30, ey + 34, Color("#e2b04a"), 1.5)
		"eyepatch":
			line(ci, fx - 44, ey - 16, fx + 34, ey - 10, DARK, 2.5)
			rr(ci, fx - 28, ey - 10, 26, 20, 8, DARK)
		"goggles":
			rr(ci, fx - 46, ey - 5, 84, 9, 4, Color("#3d3d5c"))
			for i in [-1, 1]:
				circ(ci, fx + i * 15, ey, 14, Color("#ff9f43"))
				circ(ci, fx + i * 15, ey, 10, Color("#bfeaff"))
				circ(ci, fx + i * 15 + 1, ey, 4, DARK)

	_draw_hat(ci, hat, hy)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _draw_bright_eye(ci: CanvasItem, x: float, y: float) -> void:
	ell(ci, x, y, 5.4, 6.7, DARK)
	ell(ci, x + 0.7, y + 3, 2.8, 1.7, Color("#866354"))
	circ(ci, x - 1.6, y - 2.5, 2.0, Color.WHITE)


## A little heart centred on (x, y). s = 1 is about 22 px wide.
static func heart(ci: CanvasItem, x: float, y: float, s: float, col: Color) -> void:
	circ(ci, x - 5.5 * s, y - 3 * s, 6.2 * s, col)
	circ(ci, x + 5.5 * s, y - 3 * s, 6.2 * s, col)
	polyf(ci, [x - 11.2 * s, y - 0.5 * s, x + 11.2 * s, y - 0.5 * s, x, y + 11 * s], col)


static func _draw_hat(ci: CanvasItem, hat: String, hy: float) -> void:
	match hat:
		"cap":
			dome(ci, 0, hy - 12, 42, Color("#4d96ff"))
			rr(ci, 6, hy - 22, 54, 11, 5, Color("#3a7be0"))
		"beanie":
			dome(ci, 0, hy - 14, 43, Color("#ff6b6b"))
			rr(ci, -45, hy - 26, 90, 14, 7, Color("#ffd0d0"))
			circ(ci, 0, hy - 60, 10, Color("#ffd0d0"))
		"bow":
			polyf(ci, [22, hy - 36, 2, hy - 52, 2, hy - 20], Color("#ff5fa2"))
			polyf(ci, [22, hy - 36, 42, hy - 52, 42, hy - 20], Color("#ff5fa2"))
			circ(ci, 22, hy - 36, 6, Color("#ff8ac4"))
		"flower":
			for k in 5:
				var a = TAU * k / 5.0
				circ(ci, 26 + cos(a) * 9, hy - 32 + sin(a) * 9, 7.5, Color.WHITE)
			circ(ci, 26, hy - 32, 6, Color("#ffd93d"))
		"party":
			polyf(ci, [-19, hy - 34, 19, hy - 34, 0, hy - 88], Color("#9b5de5"))
			circ(ci, -5, hy - 46, 3.5, Color("#ffd93d"))
			circ(ci, 5, hy - 58, 3, Color("#6bcb77"))
			circ(ci, 0, hy - 88, 7, Color("#ffd93d"))
		"tophat":
			rr(ci, -26, hy - 88, 52, 52, 6, Color("#3d3d5c"))
			rr(ci, -26, hy - 52, 52, 10, 0, Color("#ff6b6b"))
			rr(ci, -42, hy - 42, 84, 11, 5, Color("#3d3d5c"))
		"crown":
			polyf(ci, [-30, hy - 34, -35, hy - 68, -16, hy - 50, 0, hy - 74, 16, hy - 50, 35, hy - 68, 30, hy - 34], Color("#ffd23f"))
			circ(ci, 0, hy - 46, 4.5, Color("#ff5a5a"))
			circ(ci, -17, hy - 42, 3, Color("#4d96ff"))
			circ(ci, 17, hy - 42, 3, Color("#4d96ff"))
		"straw":
			ell(ci, 0, hy - 28, 60, 9, Color("#e8c877"))
			dome(ci, 0, hy - 28, 35, Color("#f2d68a"))
			rr(ci, -35, hy - 38, 70, 8, 3, Color("#e0453a"))
		"catears":
			ci.draw_arc(Vector2(0, hy), 43, PI * 1.15, PI * 1.85, 14, Color("#3d3d5c"), 5, true)
			for i in [-1, 1]:
				polyf(ci, [i * 36, hy - 24, i * 31, hy - 62, i * 10, hy - 39], Color("#3d3d5c"))
				polyf(ci, [i * 31, hy - 32, i * 29, hy - 52, i * 17, hy - 39], Color("#ffb0c4"))
		"bunnyears":
			ci.draw_arc(Vector2(0, hy), 43, PI * 1.15, PI * 1.85, 14, Color.WHITE, 5, true)
			for i in [-1, 1]:
				ell(ci, i * 17, hy - 68, 9.5, 29, Color.WHITE)
				ell(ci, i * 17, hy - 68, 4.5, 20, Color("#ffb0c4"))
		"headphones":
			ci.draw_arc(Vector2(0, hy), 46, PI * 1.04, PI * 1.96, 18, Color("#3d3d5c"), 7, true)
			for i in [-1, 1]:
				rr(ci, i * 45 - 10, hy - 14, 20, 32, 9, Color("#ff6b6b"))
		"cowboy":
			ell(ci, 0, hy - 30, 64, 10, Color("#a5642a"))
			rr(ci, -29, hy - 72, 58, 46, 15, Color("#b87333"))
			rr(ci, -29, hy - 42, 58, 7, 2, Color("#5a3a1e"))
			star(ci, 0, hy - 39, 5, Color("#ffd23f"))
		"pirate":
			dome(ci, 0, hy - 26, 42, Color("#2b2b3a"))
			polyf(ci, [-56, hy - 22, 56, hy - 22, 40, hy - 42, -40, hy - 42], Color("#2b2b3a"))
			circ(ci, 0, hy - 46, 9, Color.WHITE)
			circ(ci, -3.5, hy - 47, 2, Color("#2b2b3a"))
			circ(ci, 3.5, hy - 47, 2, Color("#2b2b3a"))
			rr(ci, -5, hy - 40, 10, 5, 1, Color.WHITE)
		"wizard":
			polyf(ci, [-31, hy - 30, 31, hy - 30, 10, hy - 104], Color("#5b3fa8"))
			ell(ci, 0, hy - 30, 50, 9, Color("#5b3fa8"))
			star(ci, 4, hy - 60, 8, Color("#ffd23f"))
			circ(ci, -9, hy - 44, 2.6, Color("#ffd23f"))
			circ(ci, 12, hy - 80, 2.2, Color("#ffd23f"))
		"halo":
			var hp = PackedVector2Array()
			for k in 25:
				var a = TAU * k / 24.0
				hp.append(Vector2(cos(a) * 26, hy - 58 + sin(a) * 7))
			ci.draw_polyline(hp, Color("#ffd23f"), 5.0, true)
		"scoop":
			rr(ci, -36, hy - 46, 72, 22, 6, Color.WHITE)
			rr(ci, -36, hy - 36, 72, 6, 0, Color("#ff8ac4"))
			dome(ci, 0, hy - 44, 28, Color.WHITE)
		"police":
			dome(ci, 0, hy - 14, 43, Color("#2f3e8f"))
			rr(ci, -45, hy - 26, 90, 13, 5, Color("#1f2a66"))
			rr(ci, 4, hy - 18, 50, 9, 4, Color("#1f2a66"))
			star(ci, 0, hy - 40, 10, Color("#ffd23f"))
		"mail":
			dome(ci, 0, hy - 12, 42, Color("#3a7be0"))
			rr(ci, -43, hy - 24, 86, 9, 4, Color.WHITE)
			rr(ci, 6, hy - 16, 54, 10, 5, Color("#2c5fb5"))
		"fire":
			dome(ci, 0, hy - 10, 45, Color("#e8402f"))
			rr(ci, -54, hy - 18, 108, 11, 5, Color("#c22f20"))
			polyf(ci, [-10, hy - 24, 10, hy - 24, 8, hy - 44, 0, hy - 50, -8, hy - 44], Color("#ffd23f"))
		"chef":
			circ(ci, -18, hy - 62, 18, Color.WHITE)
			circ(ci, 18, hy - 62, 18, Color.WHITE)
			circ(ci, 0, hy - 70, 20, Color.WHITE)
			rr(ci, -30, hy - 62, 60, 30, 4, Color.WHITE)
			rr(ci, -31, hy - 40, 62, 8, 3, Color("#dfe6ee"))
		"doctor":
			rr(ci, -43, hy - 32, 86, 14, 6, Color.WHITE)
			circ(ci, 0, hy - 30, 15, Color.WHITE)
			rr(ci, -3, hy - 39, 6, 18, 1, Color("#ff5a5a"))
			rr(ci, -9, hy - 33, 18, 6, 1, Color("#ff5a5a"))
		"teacher":
			polyf(ci, [-46, hy - 44, 0, hy - 60, 46, hy - 44, 0, hy - 28], Color("#3d3d5c"))
			rr(ci, -26, hy - 40, 52, 12, 4, Color("#3d3d5c"))
			line(ci, 36, hy - 44, 38, hy - 24, Color("#ffd23f"), 3)
		"hardhat":
			dome(ci, 0, hy - 12, 44, Color("#ffd23f"))
			rr(ci, -52, hy - 20, 104, 11, 5, Color("#f0b400"))
			rr(ci, -6, hy - 56, 12, 40, 5, Color("#f0b400"))
		"helmet":
			dome(ci, 0, hy - 4, 46, Color("#e8402f"))
			rr(ci, -46, hy - 8, 92, 12, 5, Color("#e8402f"))
			rr(ci, -7, hy - 50, 14, 44, 4, Color.WHITE)
			rr(ci, 6, hy - 22, 40, 16, 7, Color("#bfeaff"))


# ------------------------------------------- shapes, caterpillar, race kart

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


## A racing kart with its driver, wheels on (x, y), driving right.
static func kart(ci: CanvasItem, driver: Dictionary, x: float, y: float, col: Color, t: float) -> void:
	ell(ci, x, y + 2, 62, 7, Color(0, 0, 0, 0.2))
	draw_char(ci, driver, xf(x - 12, y - 14, 0.5), {"hat": "helmet"})
	rr(ci, x - 60, y - 52, 10, 34, 3, col.darkened(0.25))
	rr(ci, x - 70, y - 58, 30, 9, 4, col.darkened(0.1))
	rr(ci, x - 54, y - 34, 104, 26, 11, col)
	polyf(ci, [x + 40, y - 34, x + 72, y - 20, x + 72, y - 10, x + 40, y - 8], col)
	rr(ci, x - 30, y - 26, 44, 7, 3, Color(1, 1, 1, 0.8))
	circ(ci, x + 68, y - 16, 4, Color("#fff3a6"))
	for wx in [-34.0, 40.0]:
		circ(ci, x + wx, y - 8, 13, Color("#33364a"))
		circ(ci, x + wx, y - 8, 5.5, Color("#c8ccd8"))
		line(ci, x + wx, y - 8, x + wx + cos(t * 14.0) * 5.0, y - 8 + sin(t * 14.0) * 5.0, Color("#33364a"), 2)


# ------------------------------------------------------------------ pets

## Draws a pet with its feet at the origin of `base`. About 75 px tall.
static func draw_pet(ci: CanvasItem, p: Dictionary, base: Transform2D, o: Dictionary = {}) -> void:
	var ph = o.get("walk", 0.0)
	var stride := sin(float(ph))
	var hop := -stride * stride * 4.0
	var col = Color(p.color)
	var dark = col.darkened(0.22)
	var light = col.lightened(0.55)
	var pink = Color("#ffb0c4")
	var t = p.type
	ci.draw_set_transform_matrix(base)
	ell(ci, 0, 0, 30, 6, Color(0, 0, 0, 0.16))
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0, hop)))

	match t:
		"dog":
			line(ci, -26, -28, -42, -50, col, 8)
		"cat":
			line(ci, -26, -24, -44, -34, col, 7)
			line(ci, -44, -34, -40, -56, col, 7)
		"bunny":
			circ(ci, -30, -24, 9, light)
		"fox":
			line(ci, -26, -26, -46, -44, col, 13)
			circ(ci, -48, -46, 7.5, Color.WHITE)
		"panda":
			circ(ci, -30, -24, 7, Color("#33333d"))
		"unicorn":
			var tc = ["#ff8ac4", "#4d96ff", "#ffd93d"]
			for k in 3:
				line(ci, -26, -28, -48 + k * 5, -14 - k * 9, Color(tc[k]), 5)
	if p.get("acc", "none") == "cape":
		polyf(ci, [-2, -46, -30, -42, -44, -8, -10, -18], Color("#e0453a"))
	var legc = Color("#33333d") if t == "panda" else dark
	rr(ci, -22 + stride * 5.0, -13, 11, 13 - maxf(0.0, -stride) * 4.0, 4, legc)
	rr(ci, 10 - stride * 5.0, -13, 11, 13 - maxf(0.0, stride) * 4.0, 4, legc)
	ell(ci, 0, -26, 30, 20, col)
	if p.get("spots", false):
		circ(ci, -14, -32, 6, dark)
		circ(ci, -3, -40, 4, dark)
		circ(ci, -20, -20, 4, dark)
	ell(ci, 4, -19, 16, 10, light)

	var hx = 20.0
	var hy = -50.0
	var ears: float = o.get("ears", 0.0)
	if ears != 0:
		ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0, hop + ears)))
	match t:
		"cat":
			for i in [-1, 1]:
				polyf(ci, [hx + i * 21, hy - 6, hx + i * 17, hy - 33, hx + i * 2, hy - 17], col)
				polyf(ci, [hx + i * 17, hy - 12, hx + i * 15, hy - 26, hx + i * 8, hy - 17], pink)
		"bunny":
			for i in [-1, 1]:
				ell(ci, hx + i * 9, hy - 30, 7, 22, col)
				ell(ci, hx + i * 9, hy - 30, 3.5, 15, pink)
		"hamster":
			for i in [-1, 1]:
				circ(ci, hx + i * 16, hy - 16, 8, dark)
				circ(ci, hx + i * 16, hy - 16, 4, pink)
		"fox":
			for i in [-1, 1]:
				polyf(ci, [hx + i * 22, hy - 4, hx + i * 19, hy - 40, hx + i * 1, hy - 16], col)
				polyf(ci, [hx + i * 20, hy - 26, hx + i * 19, hy - 40, hx + i * 11, hy - 29], Color("#3a2a2a"))
		"panda":
			for i in [-1, 1]:
				circ(ci, hx + i * 17, hy - 17, 9.5, Color("#33333d"))
		"unicorn":
			var mc = ["#ff8ac4", "#b583f0", "#4d96ff", "#6bcb77"]
			for k in 4:
				circ(ci, hx - 19 + k * 1.5, hy - 14 + k * 10, 8.5, Color(mc[k]))
			for i in [-1, 1]:
				polyf(ci, [hx + i * 19, hy - 8, hx + i * 17, hy - 30, hx + i * 6, hy - 17], col)
	if ears != 0:
		ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0, hop)))
	circ(ci, hx, hy, 21, col)
	if t == "unicorn":
		polyf(ci, [hx - 5.5, hy - 17, hx + 5.5, hy - 17, hx, hy - 48], Color("#ffd23f"))
		line(ci, hx - 3.5, hy - 26, hx + 3, hy - 29, Color("#e2a92a"), 1.5)
		line(ci, hx - 2, hy - 35, hx + 2, hy - 37, Color("#e2a92a"), 1.5)
	if t == "panda":
		ell(ci, hx - 8.5, hy - 3, 6.5, 8, Color("#33333d"))
		ell(ci, hx + 8.5, hy - 3, 6.5, 8, Color("#33333d"))
	if t == "dog":
		ell(ci, hx - 20, hy + 2 + ears, 8, 16, dark)
		ell(ci, hx + 20, hy + 2 + ears, 8, 16, dark)
	if t == "hamster":
		circ(ci, hx - 13, hy + 8, 7, light)
		circ(ci, hx + 13, hy + 8, 7, light)
	ell(ci, hx, hy + 8, 11, 8, light)
	for side in [-1, 1]:
		var ex = hx + side * 8
		if o.get("asleep", false):
			ci.draw_arc(Vector2(ex, hy - 4), 4.0, 0.0, PI, 8, Color("#241f30"), 2.0, true)
		else:
			ell(ci, ex, hy - 3, 3.9, 4.5, Color("#241f30"))
			circ(ci, ex - 1, hy - 4.5, 1.4, Color.WHITE)
		ell(ci, hx + side * 13, hy + 5, 3.8, 2.2, Color(1, 0.54, 0.57, 0.55))
		ci.draw_arc(Vector2(hx + side * 2.8, hy + 6), 2.8, 0, PI, 7, Color("#59404a"), 1.4, true)
	ell(ci, hx, hy + 4, 4, 3, Color("#3a2a2a"))
	if t == "cat":
		for i in [-1, 1]:
			line(ci, hx + i * 12, hy + 7, hx + i * 26, hy + 4, Color(0, 0, 0, 0.35), 1.2)
			line(ci, hx + i * 12, hy + 10, hx + i * 26, hy + 12, Color(0, 0, 0, 0.35), 1.2)

	match p.get("acc", "none"):
		"collar":
			rr(ci, hx - 14, hy + 17, 28, 6, 3, Color("#ff5a5a"))
			circ(ci, hx, hy + 24, 3.5, Color("#ffd23f"))
		"bow":
			polyf(ci, [hx, hy + 20, hx - 14, hy + 12, hx - 14, hy + 28], Color("#ff5fa2"))
			polyf(ci, [hx, hy + 20, hx + 14, hy + 12, hx + 14, hy + 28], Color("#ff5fa2"))
			circ(ci, hx, hy + 20, 4, Color("#ff8ac4"))
		"scarf":
			rr(ci, hx - 16, hy + 15, 32, 9, 4, Color("#4d96ff"))
			rr(ci, hx + 5, hy + 19, 9, 18, 3, Color("#4d96ff"))
		"party":
			polyf(ci, [hx - 11, hy - 18, hx + 11, hy - 18, hx, hy - 48], Color("#9b5de5"))
			circ(ci, hx, hy - 48, 5, Color("#ffd93d"))
		"bandana":
			rr(ci, hx - 16, hy + 14, 32, 7, 3, Color("#e0453a"))
			polyf(ci, [hx - 13, hy + 18, hx + 13, hy + 18, hx, hy + 33], Color("#e0453a"))
			circ(ci, hx, hy + 24, 1.8, Color.WHITE)
		"flower":
			for k in 5:
				var a = TAU * k / 5.0
				circ(ci, hx + 15 + cos(a) * 6, hy - 17 + sin(a) * 6, 5, Color("#ff8ac4"))
			circ(ci, hx + 15, hy - 17, 4, Color("#ffd93d"))
		"glasses":
			for i in [-1, 1]:
				ci.draw_arc(Vector2(hx + i * 8, hy - 3), 6.8, 0, TAU, 16, DARK, 2.0, true)
			line(ci, hx - 1.5, hy - 3, hx + 1.5, hy - 3, DARK, 2.0)
		"cape":
			rr(ci, hx - 15, hy + 14, 30, 7, 3, Color("#e0453a"))
			circ(ci, hx, hy + 18, 3.5, Color("#ffd23f"))
		"crown":
			polyf(ci, [hx - 13, hy - 17, hx - 15, hy - 34, hx - 6, hy - 26, hx, hy - 37, hx + 6, hy - 26, hx + 15, hy - 34, hx + 13, hy - 17], Color("#ffd23f"))
			circ(ci, hx, hy - 23, 2.5, Color("#ff5a5a"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func draw_car(ci: CanvasItem, d: Dictionary, base: Transform2D) -> void:
	var col = Color(d.color)
	ci.draw_set_transform_matrix(base)
	ell(ci, 0, 0, 58, 6, Color(0, 0, 0, 0.18))
	rr(ci, -30, -58, 62, 30, 12, col.lightened(0.15))
	rr(ci, -22, -52, 20, 16, 5, Color("#cfeeff"))
	rr(ci, 4, -52, 20, 16, 5, Color("#cfeeff"))
	rr(ci, -56, -38, 112, 30, 12, col)
	circ(ci, 52, -26, 4, Color("#fff3a6"))
	circ(ci, -32, -8, 11, Color("#33364a"))
	circ(ci, 32, -8, 11, Color("#33364a"))
	circ(ci, -32, -8, 4.5, Color("#c8ccd8"))
	circ(ci, 32, -8, 4.5, Color("#c8ccd8"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


# ---------------------------------------------------------- food, ghosts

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


# ------------------------------------------------------------- furniture

## Draws furniture with its bottom-centre at the origin of `base` (the floor line).
static func draw_furn(ci: CanvasItem, id: String, base: Transform2D, lamp_on := false) -> void:
	var wood = Color("#b07a4a")
	ci.draw_set_transform_matrix(base)
	match id:
		"bed":
			rr(ci, -84, -92, 14, 92, 6, wood)
			rr(ci, -78, -40, 158, 40, 8, wood)
			rr(ci, -74, -58, 150, 26, 10, Color.WHITE)
			rr(ci, -70, -72, 42, 20, 8, Color("#fff4d6"))
			rr(ci, -26, -62, 104, 32, 10, Color("#6fa8ff"))
			rr(ci, -26, -62, 16, 32, 5, Color("#bad9fa"))
			for x in [2, 27, 52]:
				polyf(ci, [x, -54, x + 7, -48, x, -42, x - 7, -48], Color("#d4e7ff"))
			rr(ci, -78, -22, 156, 6, 2, wood.lightened(0.24))
		"lamp":
			ell(ci, 0, -3, 20, 5, Color("#6a7288"))
			rr(ci, -3, -124, 6, 122, 2, Color("#6a7288"))
			polyf(ci, [-14, -150, 14, -150, 24, -112, -24, -112], Color("#fff5b9") if lamp_on else Color("#ffd93d"))
			ell(ci, 0, -112, 24, 4, Color("#fff1b0"))
			line(ci, 13, -110, 13, -92, wood, 1.7)
			circ(ci, 13, -90, 3, wood)
		"plant":
			for a in [-0.9, -0.3, 0.3, 0.9]:
				ci.draw_set_transform_matrix(base * Transform2D(a, Vector2(0, -34)))
				ell(ci, 0, -30, 11, 32, Color("#4fb86a"))
				line(ci, 0, -6, 0, -48, Color("#38915e"), 2)
			ci.draw_set_transform_matrix(base)
			polyf(ci, [-24, -40, 24, -40, 18, 0, -18, 0], Color("#d9774a"))
			rr(ci, -27, -46, 54, 10, 4, Color("#e88a5c"))
		"clock":
			circ(ci, 0, -250, 28, Color("#3d3d5c"))
			circ(ci, 0, -250, 23, Color.WHITE)
			var m = G.save.clock
			var ha = TAU * (m / 720.0) - PI / 2
			var ma = TAU * (fmod(m, 60.0) / 60.0) - PI / 2
			line(ci, 0, -250, cos(ha) * 12, -250 + sin(ha) * 12, Color("#3d3d5c"), 3.5)
			line(ci, 0, -250, cos(ma) * 18, -250 + sin(ma) * 18, Color("#ff6b6b"), 2.5)
		"picture":
			rr(ci, -44, -280, 88, 66, 5, Color("#e2b04a"))
			rr(ci, -37, -273, 74, 52, 3, Color("#bfe9ff"))
			polyf(ci, [-37, -221, -10, -252, 12, -232, 24, -244, 37, -221], Color("#6bcb77"))
			circ(ci, 20, -260, 7, Color("#ffd93d"))
		"rug":
			rr(ci, -105, -3, 210, 14, 7, Color("#ff8ac4"))
			rr(ci, -90, 0, 180, 7, 3, Color("#ffd0e6"))
			for side in [-1, 1]:
				for y in [0, 5, 10]:
					line(ci, side * 101, y, side * 110, y + 1, Color("#e79bb5"), 2)
		"toybox":
			circ(ci, -20, -62, 16, Color("#ff6b6b"))
			circ(ci, 18, -58, 12, Color("#4d96ff"))
			rr(ci, -52, -52, 104, 52, 8, Color("#ffd166"))
			rr(ci, -56, -58, 112, 14, 6, Color("#f2b84b"))
			star(ci, 0, -22, 12, Color.WHITE)
		"table":
			rr(ci, -50, -58, 9, 58, 3, wood.darkened(0.15))
			rr(ci, 41, -58, 9, 58, 3, wood.darkened(0.15))
			rr(ci, -64, -66, 128, 13, 5, wood)
			rr(ci, -8, -84, 16, 18, 4, Color("#4d96ff"))
			circ(ci, 0, -92, 8, Color("#ff8ac4"))
		"beanbag":
			ell(ci, 0, -28, 54, 30, Color("#9b5de5"))
			ell(ci, -6, -44, 30, 16, Color("#b583f0"))
			ci.draw_polyline(quad_pts(Vector2(-37, -39), Vector2(-18, -19), Vector2(34, -32)), Color("#8356b4"), 2, true)
		"sofa":
			rr(ci, -84, -98, 168, 66, 18, Color("#e06767"))
			for x in [-73, 2]:
				rr(ci, x, -92, 71, 44, 13, Color("#f18b86"))
				circ(ci, x + 35, -76, 2.8, Color("#cc6d6c"))
			rr(ci, -65, -81, 31, 30, 8, Color("#ffdfaa"))
			polyf(ci, [-50, -74, -42, -66, -50, -58, -58, -66], Color("#e8a56e"))
			rr(ci, -90, -52, 180, 52, 14, Color("#ff8a8a"))
			rr(ci, -70, -62, 66, 24, 10, Color("#ffa3a3"))
			rr(ci, 4, -62, 66, 24, 10, Color("#ffa3a3"))
			rr(ci, -92, -70, 22, 64, 10, Color("#e06767"))
			rr(ci, 70, -70, 22, 64, 10, Color("#e06767"))
		"bookshelf":
			rr(ci, -58, -176, 116, 176, 6, wood)
			var cols = ["#ff6b6b", "#4d96ff", "#ffd93d", "#6bcb77", "#9b5de5", "#ff9f43"]
			for r in 3:
				rr(ci, -50, -168 + r * 56, 100, 46, 3, wood.darkened(0.3))
				for k in 6:
					var bh = 30 + ((k * 7 + r * 5) % 4) * 4
					rr(ci, -46 + k * 15.5, -122 + r * 56 - bh, 12, bh, 2, Color(cols[(k + r * 2) % 6]))
					ci.draw_rect(Rect2(-44 + k * 15.5, -119 + r * 56 - bh, 8, 3), Color("#fff0cb"))
		"fridge":
			rr(ci, -42, -166, 84, 166, 10, Color("#e8f1f5"))
			rr(ci, -42, -106, 84, 4, 0, Color("#c5d3da"))
			rr(ci, 26, -150, 6, 30, 3, Color("#9fb0b9"))
			rr(ci, 26, -92, 6, 40, 3, Color("#9fb0b9"))
			rr(ci, -30, -146, 18, 14, 3, Color("#ffd93d"))
		"tv":
			rr(ci, -54, -42, 108, 42, 6, wood.darkened(0.2))
			rr(ci, -45, -33, 90, 21, 3, wood.darkened(0.44))
			rr(ci, -37, -23, 37, 7, 2, Color("#c9a57c"))
			rr(ci, 8, -23, 28, 7, 2, Color("#87a49d"))
			rr(ci, -66, -126, 132, 82, 8, Color("#2b2b3a"))
			rr(ci, -59, -119, 118, 68, 5, Color("#5cc8ff"))
			circ(ci, 30, -98, 11, Color("#ffd93d"))
			polyf(ci, [-59, -51, -30, -82, -4, -60, 14, -72, 40, -51], Color("#6bcb77"))
		"fishtank":
			rr(ci, -50, -52, 100, 52, 6, wood)
			rr(ci, -58, -122, 116, 72, 8, Color("#8ed8ff"))
			rr(ci, -58, -122, 116, 10, 4, Color("#d6f3ff"))
			ell(ci, -18, -86, 13, 8, Color("#ff9f43"))
			polyf(ci, [-31, -86, -42, -94, -42, -78], Color("#ff9f43"))
			ell(ci, 24, -70, 10, 6, Color("#ff6b6b"))
			polyf(ci, [34, -70, 43, -76, 43, -64], Color("#ff6b6b"))
			rr(ci, -6, -72, 5, 22, 2, Color("#4fb86a"))
			circ(ci, -12, -87, 1.8, DARK)
			circ(ci, 19, -71, 1.5, DARK)
			for bubble in [Vector2(-7,-98), Vector2(-3,-106), Vector2(9,-81)]:
				ci.draw_arc(bubble, 2.5, 0, TAU, 10, Color("#e2f8ff"), 1.3, true)
		"piano":
			rr(ci, -74, -86, 148, 86, 8, Color("#3d3d5c"))
			rr(ci, -66, -64, 132, 20, 3, Color.WHITE)
			for k in 10:
				rr(ci, -57 + k * 13, -64, 5, 12, 1, Color("#2b2b3a"))
			rr(ci, -40, -116, 80, 30, 4, Color("#fff7e0"))
		"toyball":
			circ(ci, 0, -17, 17, Color("#ff6b6b"))
			circ(ci, 0, -17, 8, Color.WHITE)
			star(ci, 0, -17, 5.5, Color("#4d96ff"))
		"petbowl":
			polyf(ci, [-30, -20, 30, -20, 23, 0, -23, 0], Color("#4d96ff"))
			ell(ci, 0, -20, 28, 6.5, Color("#8d6748"))
			circ(ci, -9, -22, 4.5, Color("#b07a4a"))
			circ(ci, 7, -23, 4.5, Color("#b07a4a"))
			txt(ci, "🦴", 0, -8, 13, Color.WHITE)
		"petbed":
			ell(ci, 0, -13, 54, 17, Color("#9b5de5"))
			ell(ci, 0, -18, 40, 11, Color("#d6c2ff"))
			rr(ci, -54, -14, 108, 14, 7, Color("#9b5de5"))
		"cattree":
			rr(ci, -8, -152, 16, 152, 4, Color("#d9b38c"))
			for y in range(-143, -12, 8):
				line(ci, -7, y + 4, 7, y, Color("#bd916c"), 2)
			rr(ci, -48, -10, 96, 10, 4, wood)
			rr(ci, -46, -84, 64, 11, 5, Color("#9be3b0"))
			rr(ci, -12, -160, 62, 12, 6, Color("#9be3b0"))
			line(ci, 40, -148, 40, -124, Color("#8d6748"), 1.5)
			circ(ci, 40, -118, 7, Color("#ff6b6b"))
		"desk":
			rr(ci, -58, -58, 8, 58, 2, wood.darkened(0.15))
			rr(ci, 20, -58, 40, 58, 4, wood.darkened(0.15))
			circ(ci, 40, -38, 3, Color("#ffd93d"))
			circ(ci, 40, -16, 3, Color("#ffd93d"))
			rr(ci, -64, -66, 128, 11, 4, wood)
			rr(ci, -34, -94, 46, 28, 3, Color("#3d3d5c"))
			rr(ci, -31, -91, 40, 21, 2, Color("#8fd3ff"))
			rr(ci, -40, -69, 58, 4, 2, Color("#9aa0a8"))
		"wardrobe":
			rr(ci, -54, -186, 108, 186, 8, wood)
			rr(ci, -47, -178, 44, 164, 4, wood.lightened(0.18))
			rr(ci, 3, -178, 44, 164, 4, wood.lightened(0.18))
			circ(ci, -8, -98, 4, Color("#ffd93d"))
			circ(ci, 8, -98, 4, Color("#ffd93d"))
		"stars":
			var sc = ["#ffd93d", "#ff8ac4", "#8fd3ff"]
			for k in 6:
				var sx = -65.0 + k * 26.0
				var sy = -292.0 + sin(k * PI / 5.0) * 16.0
				if k < 5:
					line(ci, sx, sy, sx + 26.0, -292.0 + sin((k + 1) * PI / 5.0) * 16.0, Color("#8a8aa0"), 1.5)
				star(ci, sx, sy + 9, 9, Color(sc[k % 3]))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


# ------------------------------------------------------------- buildings

## Keep a facade in one retained canvas command. The roof, windows and door share
## the original masks, in 32px tiles. Text and moving decorations stay independent.
class Facade:
	const RADII := [2, 3, 4, 5, 6, 10, 12]
	const TILE := 32
	const SIZE := Vector2(TILE * 8, TILE) # one disk and seven corner masks
	const WHITE := Vector2(8, 8) / SIZE # opaque center of the disk in tile zero
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()

	func _quad(i: int, stride: int) -> void:
		indices.append(i)
		indices.append(i + 1)
		indices.append(i + stride)
		indices.append(i + stride)
		indices.append(i + 1)
		indices.append(i + stride + 1)

	func _rect(box: Rect2, col: Color, region: Rect2) -> void:
		_quad(vertices.size(), 2)
		for y in [0.0, 1.0]:
			for x in [0.0, 1.0]:
				var offset := Vector2(x, y)
				vertices.append(box.position + box.size * offset)
				colors.append(col)
				uv.append(region.position + region.size * offset)

	func rect(box: Rect2, col: Color) -> void:
		_rect(box, col, Rect2(WHITE, Vector2.ZERO))

	func oval(x: float, y: float, rx: float, ry: float, col: Color) -> void:
		var half_size := Vector2(rx, ry) * (16.0 / 14.0)
		_rect(Rect2(Vector2(x, y) - half_size, half_size * 2.0), col, Rect2(Vector2.ZERO, Vector2(16, 16) / SIZE))

	# Index the nine patches into a shared four-by-four grid, keeping the
	# one-pixel antialiased border and stretching only the flat middle.
	func rounded(x: float, y: float, w: float, h: float, r: int, col: Color) -> void:
		var tile := RADII.find(r) + 1
		assert(tile > 0 and w >= 2 * r and h >= 2 * r)
		var xs := [x - 1, x + r, x + w - r, x + w + 1]
		var ys := [y - 1, y + r, y + h - r, y + h + 1]
		var texels := [0, r + 1, r + 3, 2 * r + 4]
		for row in 4:
			for column in 4:
				if row < 3 and column < 3:
					_quad(vertices.size(), 4)
				vertices.append(Vector2(xs[column], ys[row]))
				colors.append(col)
				uv.append(Vector2(tile * TILE + texels[column], texels[row]) / SIZE)

	# Roof triangles, awning stripes and window reflections are convex.
	func polygon(coords: Array, col: Color) -> void:
		var start := vertices.size()
		for i in range(0, coords.size(), 2):
			if i >= 4:
				indices.append_array(PackedInt32Array([start, vertices.size() - 1, vertices.size()]))
			vertices.append(Vector2(coords[i], coords[i + 1]))
			colors.append(col)
			uv.append(WHITE)


static var _facade_texture: ImageTexture


static func _draw_facade(ci: CanvasItem, batch: Facade) -> void:
	if batch.indices.is_empty():
		return
	if _facade_texture == null:
		assert((Facade.RADII.size() + 1) * Facade.TILE <= Facade.SIZE.x)
		var atlas := Image.create(int(Facade.SIZE.x), int(Facade.SIZE.y), false, Image.FORMAT_RGBA8)
		var disk := _make_disk(16)
		atlas.blit_rect(disk, Rect2i(Vector2i.ZERO, disk.get_size()), Vector2i.ZERO)
		for i in Facade.RADII.size():
			var r: int = Facade.RADII[i]
			var mask := _make_rounded_mask(r, r + 1)
			atlas.blit_rect(mask, Rect2i(Vector2i.ZERO, mask.get_size()), Vector2i((i + 1) * Facade.TILE, 0))
		_facade_texture = ImageTexture.create_from_image(atlas)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), batch.indices, batch.vertices,
		batch.colors, batch.uv, PackedInt32Array(), PackedFloat32Array(), _facade_texture.get_rid())


static func place_windows(b: Dictionary) -> Array:
	var d = G.place_dims(b)
	var out = []
	var cols = max(2, int((d.w - 40) / 85.0))
	var rows = 2 if d.h >= 230 else 1
	var cw = d.w / float(cols)
	for r in rows:
		for c in cols:
			var wx = b.x - d.w * 0.5 + cw * c + cw * 0.5
			var wy = G.GY - d.h + 38 + r * 88
			if rows == 2 and r == 1 and cols == 2:
				wx = b.x + (c * 2 - 1) * (d.w * 0.5 - 40)
			if rows == 2 and r == 1 and abs(wx - b.x) < 62:
				continue   # leave room for the door
			out.append({"x": wx - 24, "y": wy, "w": 48, "h": 52, "lit": (c * 7 + r * 13 + int(b.x)) % 3 != 0})
	return out


static func tree(ci: CanvasItem, x: float, y: float, s := 1.0) -> void:
	rr(ci, x - 9 * s, y - 80 * s, 18 * s, 84 * s, 6 * s, Color("#9a6a42"))
	circ(ci, x - 30 * s, y - 100 * s, 38 * s, Color("#5fbf74"))
	circ(ci, x + 30 * s, y - 100 * s, 38 * s, Color("#5fbf74"))
	circ(ci, x, y - 138 * s, 46 * s, Color("#74d089"))


static func sign_board(ci: CanvasItem, x: float, y: float, label: String, size := 17) -> void:
	var tw = txt_w(label, size) + 28
	rr(ci, x - tw * 0.5, y - 18 + 3, tw, 36, 12, Color(0, 0, 0, 0.15))
	rr(ci, x - tw * 0.5, y - 18, tw, 36, 12, Color.WHITE)
	txt(ci, label, x, y, size, Color("#444455"))


static func miniature(ci: CanvasItem, place: Dictionary, base: Vector2, bounds: Vector2) -> void:
	var b := place.duplicate()
	b.x = 0.0
	var d := G.place_dims(b)
	var factor := minf(bounds.x / (d.w + 44.0), bounds.y / (maxf(d.h, 160) + (78 if d.roof == "tri" else 60)))
	ci.draw_set_transform(base - Vector2(0, G.GY * factor), 0, Vector2.ONE * factor)
	draw_place(ci, b, false, false)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func draw_place(ci: CanvasItem, b: Dictionary, locked: bool, show_sign := true) -> void:
	var gy = G.GY
	if b.id in ["fern_trail", "kite_meadow", "star_lookout"]:
		_draw_new_landmark(ci, b, locked, show_sign)
		return
	if b.id == "park":
		ell(ci, b.x, gy + 6, b.w * 0.5, 30, Color("#7fd18b"))
		tree(ci, b.x - 160, gy, 1.1)
		tree(ci, b.x + 165, gy, 0.95)
		# bench
		rr(ci, b.x - 110, gy - 40, 90, 10, 4, Color("#c98f5a"))
		rr(ci, b.x - 110, gy - 66, 90, 10, 4, Color("#c98f5a"))
		rr(ci, b.x - 102, gy - 40, 8, 40, 2, Color("#8d6748"))
		rr(ci, b.x - 36, gy - 40, 8, 40, 2, Color("#8d6748"))
		# fountain
		rr(ci, b.x + 40, gy - 26, 90, 26, 10, Color("#c9d3e0"))
		rr(ci, b.x + 48, gy - 34, 74, 12, 6, Color("#8ed8ff"))
		rr(ci, b.x + 80, gy - 70, 10, 40, 4, Color("#c9d3e0"))
		circ(ci, b.x + 85, gy - 76, 9, Color("#8ed8ff"))
		rr(ci, b.x - 4, gy - 120, 8, 120, 3, Color("#8d6748"))
		if show_sign:
			sign_board(ci, b.x, gy - 130, "🌳 Park")
		return
	if b.id == "beach":
		# the sea, then sand in front of it
		rr(ci, b.x - 230, gy - 74, 460, 90, 22, Color("#5cc8ff"))
		for k in 5:
			ell(ci, b.x - 180 + k * 90, gy - 68, 38, 7, Color("#bfeaff"))
		ell(ci, b.x, gy + 8, b.w * 0.5, 36, Color("#ffe8a8"))
		# palm tree
		line(ci, b.x - 160, gy, b.x - 148, gy - 132, Color("#b07a4a"), 13)
		for a in [-2.75, -2.1, -1.2, -0.45]:
			line(ci, b.x - 148, gy - 132, b.x - 148 + cos(a) * 66, gy - 132 + sin(a) * 40, Color("#5fbf74"), 13)
		circ(ci, b.x - 144, gy - 126, 7, Color("#8d6748"))
		# beach umbrella
		line(ci, b.x + 130, gy, b.x + 130, gy - 112, Color("#8d6748"), 5)
		poly(ci, arc_pts(b.x + 130, gy - 104, 64, PI, TAU, 16), Color("#ff6b6b"))
		poly(ci, arc_pts(b.x + 130, gy - 104, 64, PI * 1.33, PI * 1.67, 8), Color.WHITE)
		polyf(ci, [b.x + 98, gy - 104, b.x + 162, gy - 104, b.x + 130, gy - 106], Color.WHITE)
		# sandcastle
		rr(ci, b.x + 20, gy - 34, 54, 36, 4, Color("#f2d08a"))
		rr(ci, b.x + 12, gy - 52, 18, 54, 3, Color("#f2d08a"))
		rr(ci, b.x + 64, gy - 52, 18, 54, 3, Color("#f2d08a"))
		line(ci, b.x + 47, gy - 34, b.x + 47, gy - 62, Color("#8d6748"), 2)
		polyf(ci, [b.x + 47, gy - 62, b.x + 62, gy - 56, b.x + 47, gy - 50], Color("#4d96ff"))
		rr(ci, b.x - 4, gy - 128, 8, 128, 3, Color("#8d6748"))
		if show_sign:
			sign_board(ci, b.x, gy - 138, "🔒 Beach" if locked else "🏖️ Beach")
		return
	if b.id == "dance":
		var steel = Color("#55607a")
		# speakers
		for i in [-1, 1]:
			rr(ci, b.x + i * 178 - 24, gy - 112, 48, 116, 8, Color("#3d3d5c"))
			circ(ci, b.x + i * 178, gy - 82, 15, Color("#6a6a8a"))
			circ(ci, b.x + i * 178, gy - 36, 19, Color("#6a6a8a"))
			rr(ci, b.x + i * 146 - 4, gy - 206, 8, 210, 3, steel)
		rr(ci, b.x - 152, gy - 210, 304, 10, 4, steel)
		# disco ball
		line(ci, b.x, gy - 204, b.x, gy - 186, steel, 3)
		circ(ci, b.x, gy - 166, 22, Color("#c9d3e0"))
		circ(ci, b.x - 7, gy - 173, 5, Color.WHITE)
		circ(ci, b.x + 8, gy - 160, 4, Color("#e9eef5"))
		# the floor
		rr(ci, b.x - 168, gy - 22, 336, 30, 8, Color("#4a4a6a"))
		for k in 8:
			rr(ci, b.x - 160 + k * 40, gy - 18, 36, 20, 4, Color("#7a7a9a") if k % 2 == 0 else Color("#63637f"))
		if show_sign:
			sign_board(ci, b.x, gy - 232, "💃 Dance Floor")
		return
	if b.id == "track":
		# grandstand
		rr(ci, b.x - 215, gy - 118, 170, 122, 10, Color("#c9d3e0"))
		for r in 3:
			rr(ci, b.x - 207, gy - 104 + r * 36, 154, 26, 6, Color("#8fb8de"))
			for k in 6:
				circ(ci, b.x - 192 + k * 25, gy - 96 + r * 36, 8, Color(["#ff6b6b", "#ffd93d", "#6bcb77", "#9b5de5", "#ff9f43", "#4d96ff"][(k + r * 2) % 6]))
		polyf(ci, [b.x - 225, gy - 118, b.x - 35, gy - 118, b.x - 50, gy - 140, b.x - 210, gy - 140], Color("#ff6b6b"))
		# start arch with a checkered banner
		rr(ci, b.x + 6, gy - 190, 12, 194, 4, Color("#55607a"))
		rr(ci, b.x + 198, gy - 190, 12, 194, 4, Color("#55607a"))
		for k in 9:
			for r in 2:
				ci.draw_rect(Rect2(b.x + 18 + k * 20, gy - 186 + r * 18, 20.5, 18), DARK if (k + r) % 2 == 0 else Color.WHITE)
		# the track surface and a stack of tires
		rr(ci, b.x - 20, gy - 12, 250, 22, 8, Color("#6f7480"))
		for k in 5:
			rr(ci, b.x - 4 + k * 46, gy - 4, 24, 6, 3, Color(1, 1, 1, 0.7))
		for k in 3:
			rr(ci, b.x + 150, gy - 34 - k * 16, 44, 16, 8, DARK)
			rr(ci, b.x + 162, gy - 30 - k * 16, 20, 7, 3, Color("#6a6a8a"))
		if show_sign:
			sign_board(ci, b.x + 108, gy - 212, "🏁 Race Track")
		return
	var d = G.place_dims(b)
	var x = b.x - d.w * 0.5
	var y = gy - d.h
	var col = Color("#b9bfcc") if locked else Color(d.color)
	var trim = col.lerp(Color("#514050"), 0.56)
	var ivory = Color("#fff2d8")
	var batch := Facade.new()
	batch.rounded(x, y, d.w, d.h + 9, 5, col)
	var residential = b.id == "home" or b.has("house") or b.has("property")
	if residential:
		for board_y in range(22, int(d.h) - 14, 19):
			batch.rect(Rect2(x + 8, y + board_y, d.w - 16, 2), col.darkened(0.08))
	for side_x in [x + 4, x + d.w - 15]:
		batch.rect(Rect2(side_x, y + 8, 11, d.h - 8), col.lightened(0.22))
	batch.rect(Rect2(x, gy - 14, d.w, 18), col.darkened(0.21))
	if d.roof == "tri":
		batch.rounded(x + 41, y - 54, 24, 62, 2, trim)
		batch.rounded(x + 37, y - 58, 32, 8, 2, trim.lightened(0.22))
		batch.polygon([x - 13, y + 14, b.x, y - 67, x + d.w + 13, y + 14], ivory)
		batch.polygon([x - 18, y + 7, b.x, y - 76, x + d.w + 18, y + 7], trim)
		batch.polygon([b.x - 76, y + 7, b.x, y - 41, b.x + 76, y + 7], col.lightened(0.24))
	elif d.h >= 230:
		batch.rect(Rect2(x, y + 108, d.w, 6), col.lightened(0.32))
	if d.roof == "flat":
		batch.rounded(x - 10, y - 16, d.w + 20, 30, 10, col.darkened(0.2))
		batch.rounded(x - 13, y - 19, d.w + 26, 8, 3, trim)
		batch.rect(Rect2(x - 5, y + 7, d.w + 10, 5), ivory)
	elif d.roof == "awning":
		var n = int((d.w + 20) / 28.0)
		var sw = (d.w + 20) / float(n)
		for k in n:
			var stripe = ivory if k % 2 == 0 else trim
			var sx = x - 10 + k * sw
			batch.polygon([sx + 6, y - 23, sx + sw + 6, y - 23, sx + sw, y + 5, sx, y + 5], stripe)
			batch.rounded(sx, y + 2, sw, 14, 6, stripe.darkened(0.08))
	for w in place_windows(b):
		batch.rounded(w.x - 5, w.y - 5, w.w + 10, w.h + 10, 10, Color.WHITE)
		_window_glass(batch, w, Color("#83c9dc"))
		batch.rounded(w.x - 8, w.y + w.h + 4, w.w + 16, 7, 3, col.darkened(0.2))
		if residential and d.roof == "tri":
			for sprig in 5:
				var stem_x = w.x + 4 + sprig * 10
				var stem_y = w.y + w.h + 3 - (sprig % 2) * 3
				batch.oval(stem_x, stem_y, 5, 4, Color("#638e70"))
				if sprig % 2 == 1:
					batch.oval(stem_x, stem_y - 3, 3.4, 3.4, Color("#ffdf92"))
			batch.rounded(w.x - 4, w.y + w.h + 3, w.w + 8, 9, 2, Color("#a96d57"))
	batch.rounded(b.x - 38, gy - 104, 76, 106, 5, ivory)
	batch.rounded(b.x - 32, gy - 99, 64, 99, 3, trim)
	batch.rounded(b.x - 24, gy - 91, 48, 37, 3, Color("#aedee5"))
	batch.rect(Rect2(b.x - 2, gy - 91, 4, 37), trim)
	batch.rounded(b.x - 24, gy - 44, 48, 34, 3, trim.darkened(0.21))
	batch.rounded(b.x - 21, gy - 41, 42, 28, 2, trim.lightened(0.11))
	batch.oval(b.x + 21, gy - 49, 4.5, 4.5, Color("#ffda83"))
	batch.rounded(b.x - 45, gy, 90, 7, 3, ivory)
	_draw_facade(ci, batch)
	if b.id in ["post", "grocery", "studio", "cafe"]:
		shop_emblem(ci, b.id, Vector2(b.x, y - 43), 1.3)
	if b.id == "school":
		rr(ci, b.x - 32, y - 62, 64, 58, 6, ivory)
		polyf(ci, [b.x - 45, y - 59, b.x, y - 88, b.x + 45, y - 59], trim)
		rr(ci, b.x - 19, y - 53, 38, 36, 14, trim)
		dome(ci, b.x, y - 32, 12, Color("#ffe18a"))
		rr(ci, b.x - 14, y - 34, 28, 7, 3, Color("#ffbd50"))
		circ(ci, b.x, y - 24, 3, Color("#ffe18a"))
	elif b.id == "library":
		for side in [-1, 1]:
			var edge: float = b.x + 71 * side
			polyf(ci, [b.x, gy - 117, edge, gy - 133, edge, gy - 110, b.x, gy - 99], ivory)
			line(ci, b.x, gy - 99, edge, gy - 110, Color("#447b7d"), 6)
			line(ci, b.x + 12 * side, gy - 114, edge - 12 * side, gy - 123, trim, 2)
	elif b.id == "bakery":
		for j in range(-3, 4):
			circ(ci, b.x + 21 * j, gy - 112, 11, Color("#fff0de") if j % 2 else Color("#ec7993"))
		rr(ci, b.x - 71, gy - 132, 142, 22, 8, Color("#fff0de"))
		for j in [-1, 0, 1]:
			circ(ci, b.x + 33 * j, gy - 133, 8, Color("#ce4867"))
	if show_sign:
		sign_board(ci, b.x, y - (16 if d.roof == "tri" else 1), ("🔒 " if locked else b.icon + " ") + b.name)


## A shared roof sign and map icon let players recognize a shop from either view.
## Discovery stamps are also painted on the street before a player finds them.
## Use the same silhouettes on devices with different system fonts.
static func stamp(ci: CanvasItem, id: String, p: Vector2, radius: float) -> void:
	var s := radius / 10.0
	var x := p.x
	var y := p.y
	match id:
		"note":
			var ink := Color("#6543a2")
			for side in [-1, 1]:
				var cx: float = x + side * 5 * s
				var cy: float = y + (4.0 - side) * s
				ell(ci, cx - 1.5*s, cy, 3.8*s, 3.0*s, ink)
				line(ci, cx + 1*s, cy, cx + 1*s, cy - 12*s, ink, 2.4*s)
			line(ci, x - 5*s, y - 6*s, x + 7*s, y - 9*s, ink, 4*s)
		"book":
			for side in [-1, 1]:
				var dx: float = side * s
				rr(ci, minf(x, x+dx*11), y-7*s, 11*s, 15*s, 2*s, Color("#467fa7"))
				polyf(ci, [x, y-5*s, x+9*dx, y-8*s, x+9*dx, y+4*s, x, y+7*s], Color("#fffaf1"))
				line(ci, x+2*dx, y, x+7*dx, y-2*s, Color("#bd7553"), 1.5*s)
			line(ci, x, y-5*s, x, y+7*s, Color("#467fa7"), 1.5*s)
		"leaf":
			line(ci, x, y+8*s, x, y-2*s, Color("#35755d"), 2.6*s)
			for side in [-1, 1]:
				var dx: float = side * s
				var cy: float = y - (side+1)*2*s
				ell(ci, x+5*dx, cy, 5.4*s, 3.6*s, Color("#4ba66d") if side == 1 else Color("#79ba55"))
				line(ci, x, y+3*s, x+7*dx, cy-s, Color("#35755d"), 1.5*s)


static func shop_emblem(ci: CanvasItem, id: String, p: Vector2, s: float) -> void:
	var x := p.x
	var y := p.y
	match id:
		"post":
			rr(ci, x - 20*s, y - 12*s, 40*s, 26*s, 4*s, Color("#2c6491"))
			rr(ci, x - 17*s, y - 9*s, 34*s, 20*s, 2*s, Color("#fff6e0"))
			for side in [-1, 1]:
				line(ci, x + 16*s*side, y - 8*s, x, y + 3*s, Color("#d64e68"), 2*s)
			heart(ci, x, y + 2*s, 0.45*s, Color("#d64e68"))
		"grocery":
			ell(ci, x + 6*s, y - 13*s, 8*s, 4*s, Color("#397950"))
			for side in [-1, 1]:
				ell(ci, x + 5*s*side, y + 2*s, 11*s, 14*s, Color("#d84558"))
			ell(ci, x - 8*s, y - 3*s, 3*s, 4*s, Color("#ffb39e"))
		"studio":
			circ(ci,x,y,20*s,Color("#fff1cd"))
			stamp(ci,"note",p,15*s)
		"cafe":
			ell(ci, x, y - 5*s, 19*s, 11*s, Color("#e5a653"))
			for i in [-1, 0, 1]:
				ell(ci, x + i * 7*s, y - 10*s, 2*s, s, Color("#fff4cf"))
			rr(ci, x - 19*s, y - 2*s, 38*s, 15*s, 6*s, Color("#e5a653"))
			rr(ci, x - 21*s, y - 2*s, 42*s, 7*s, 3*s, Color("#803c32"))
			rr(ci, x - 21*s, y - 5*s, 42*s, 4*s, 2*s, Color("#41985b"))


static func _draw_new_landmark(ci: CanvasItem, b: Dictionary, locked: bool, show_sign := true) -> void:
	var x: float = b.x
	var y := G.GY
	var base := Color("#b9bfcc") if locked else Color(b.color)
	ell(ci, x, y - 2, b.w * 0.5, 24, base)
	match b.id:
		"fern_trail":
			for i in 4:
				tree(ci, x - 172 + i * 113, y - 7, 0.82 + (i % 2) * 0.28)
			polyf(ci, [x - 69, y + 4, x - 24, y - 28, x + 41, y - 28, x + 88, y + 4], Color("#e8c595"))
			for offset in [-112, 135]:
				for k in [-1, 0, 1]:
					line(ci, x + offset, y - 9, x + offset + k * 12, y - 35 + abs(k) * 6, Color("#4e9677"), 5)
		"kite_meadow":
			ell(ci, x - 99, y - 13, 146, 46, base.darkened(0.08))
			ell(ci, x + 97, y - 10, 157, 36, base.lightened(0.15))
			line(ci, x + 52, y - 7, x + 154, y - 127, Color("#686e8c"), 2)
			polyf(ci, [x + 151, y - 164, x + 185, y - 138, x + 153, y - 106, x + 124, y - 136],
				Color("#ed906f") if not locked else base)
			line(ci, x + 151, y - 160, x + 153, y - 111, Color("#ffe4a0"), 3)
		"star_lookout":
			var rail := Color("#706e96")
			rr(ci, x - 132, y - 34, 264, 42, 10, rail)
			rr(ci, x - 140, y - 47, 280, 19, 7, base)
			for dx in [-118, -76, 76, 118]:
				rr(ci, x + dx, y - 89, 7, 45, 3, rail)
			line(ci, x - 120, y - 88, x + 126, y - 88, rail, 6)
			line(ci, x, y - 116, x - 21, y - 51, rail, 8)
			line(ci, x, y - 116, x + 21, y - 51, rail, 8)
			line(ci, x - 31, y - 104, x + 52, y - 155, Color("#6566a0"), 24)
			circ(ci, x + 52, y - 155, 12, Color("#a4d9f1"))
	rr(ci, x - 4, y - 139, 8, 140, 3, Color("#8d6748"))
	if show_sign:
		sign_board(ci, x, y - 151, ("🔒 " if locked else b.icon + " ") + b.name)


static func _window_glass(batch: Facade, w: Dictionary, glass: Color) -> void:
	batch.rounded(w.x, w.y, w.w, w.h, 4, glass)
	batch.polygon([w.x + 6, w.y + 5, w.x + 20, w.y + 5, w.x + 5, w.y + 24, w.x + 5, w.y + 8], glass.lightened(0.36))
	batch.rect(Rect2(w.x + w.w * 0.5 - 2, w.y, 4, w.h), Color("#fff2d8"))
	batch.rect(Rect2(w.x, w.y + 19, w.w, 4), Color("#fff2d8"))


static func draw_place_lights(ci: CanvasItem, b: Dictionary) -> void:
	if b.roof == "none":
		return
	var batch := Facade.new()
	for w in place_windows(b):
		if w.lit:
			batch.rounded(w.x - 8, w.y - 8, w.w + 16, w.h + 16, 12, Color(1, 0.9, 0.45, 0.25))
			_window_glass(batch, w, Color("#ffce73"))
	_draw_facade(ci, batch)

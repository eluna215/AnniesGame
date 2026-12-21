extends RefCounted
## A common coordinate system for object art, touch bounds and carried props.
const Art = preload("res://scripts/draw/art.gd")
const INK := Color("#30344f")
const MILK := Color("#fff9eb")
const GOLD := Color("#ffd866")
const WOOD := Color("#965c4a")
const SWATCH := [Color("#f68281"), Color("#68c6bb"), Color("#f1b95e"), Color("#ac95e3"), Color("#7dbbe7"), Color("#ec91b9")]
const OUTSIDE := ["park", "farm", "beach", "track", "fern_trail", "outings"]
const BOOKS := ["books", "music_class"]


static func wall(style: String) -> Color:
	match style:
		"arcade", "dance": return Color("#28244c")
		"books", "library", "jobs": return Color("#f3d4ac")
		"vending": return Color("#fae9c9")
		"cafe": return Color("#ffded0")
		"art_class", "music_class", "pet_dress_up": return Color("#e9dcf7")
	if style in OUTSIDE:
		return Color("#bce9f9")
	return Color("#c9ebe6")


static func ground(style: String) -> Color:
	if style in ["arcade", "dance"]: return Color("#4b396e")
	if style in OUTSIDE: return Color("#efd09a") if style == "beach" else Color("#98d688")
	if style == "vending": return Color("#f0c896")
	if style == "cafe": return Color("#dfaaa2")
	return Color("#e2b78e")


static func scenery(ci: CanvasItem, style: String, bounds: Vector2, shelves: Array[float], left: int, margin: float) -> void:
	if style == "vending":
		_machine(ci, bounds)
		return
	var wall_color := wall(style)
	var floor_color := ground(style)
	var floor_y := bounds.y * 0.77
	var night := style in ["arcade", "dance"]
	ci.draw_rect(Rect2(Vector2.ZERO, bounds), wall_color)
	if style in OUTSIDE:
		Art.circ(ci, 126, 83, 49, GOLD)
		for i in 4:
			var x := 90 + i * 269
			Art.ell(ci, x, 102, 69, 18, Color.WHITE)
			Art.circ(ci, x + 21, 90, 26, Color.WHITE)
			Art.tree(ci, x, floor_y, 1.35)
		for i in 8:
			Art.ell(ci, i * 140, floor_y, 110, 48, floor_color.lightened(0.11))
	elif night:
		for i in 65:
			Art.star(ci, (i * 73 + i * i * 13 + 46) % 950, 6 + i * 173 % int(floor_y + margin) - margin, 3 + (i % 4), SWATCH[i % 6], 4)
		for i in 3:
			Art.rr(ci, 0, 14 + i * 9, bounds.x, 5, 2, SWATCH[(i + 1) * 2 - 1])
	else:
		for x in range(12, int(bounds.x), 53):
			Art.line(ci, x, -margin, x, floor_y, wall_color.darkened(0.048), 4)
		var wy := maxf(23, floor_y - 340)
		Art.rr(ci, 20, wy, 174, 166, 30, MILK)
		Art.rr(ci, 30, wy + 10, 154, 146, 24, Color("#8dd5ed"))
		Art.circ(ci, 145, wy + 43, 18, GOLD)
		Art.ell(ci, 76, wy + 59, 31, 9, MILK)
		Art.ell(ci, 83, wy + 52, 14, 12, MILK)
		Art.rr(ci, 103, wy, 8, 166, 3, MILK)
		Art.rr(ci, 23, wy + 78, 167, 8, 3, MILK)
		Art.rr(ci, 10, wy + 162, 193, 10, 5, WOOD)
		if wy > 135:
			Art.line(ci, 100, -margin, 100, 80, INK, 4)
			Art.circ(ci, 100, 88, 18, MILK)
			Art.dome(ci, 100, 82, 43, SWATCH[0])
	ci.draw_rect(Rect2(0, floor_y, bounds.x, bounds.y - floor_y), floor_color)
	for y in range(int(floor_y), int(bounds.y + margin), 42):
		Art.line(ci, 0, y, bounds.x, y, floor_color.darkened(0.08), 2)
	if night:
		for i in range(-5, 16):
			Art.line(ci, i * 85, floor_y, i * 122 - 191, bounds.y, Color("#8169aa"), 2)
	if shelves.is_empty(): return
	var upper := maxf(10, shelves[0] - (shelves[1] - shelves[0] if shelves.size() > 1 else 267))
	if style in BOOKS or style == "jobs":
		var case_color := WOOD
		Art.rr(ci, left - 13, upper - 11, bounds.x - left - 3, shelves.back() - upper + 39, 17, case_color)
		Art.rr(ci, left - 2, upper, bounds.x - left - 25, shelves.back() - upper + 12, 8, case_color.darkened(0.25))
	for y in shelves:
		var trim := Color("#75e6ec") if night else Color("#ffdc9e")
		Art.rr(ci, left - 10, y - 5, bounds.x - left - 8, 14, 6, INK if night else WOOD)
		Art.rr(ci, left - 10, y - 7, bounds.x - left - 8, 6, 3, trim)


static func coin(ci: CanvasItem, p: Vector2, r: float) -> void:
	Art.circ(ci, p.x, p.y + r * 0.11, r, Color("#d57838"))
	Art.circ(ci, p.x, p.y, r, GOLD)
	Art.circ(ci, p.x, p.y, r * 0.78, Color("#f89f39"))
	Art.star(ci, p.x, p.y, r * 0.65, MILK)


static func draw_object(ci: CanvasItem, style: String, obj: Dictionary, size: Vector2, focus: bool) -> void:
	var tint: Color = SWATCH[obj.index % SWATCH.size()]
	var label: String = obj.label
	var detail: Dictionary = obj.details
	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var lines := _wrap(label, w - 14)
	if style == "vending":
		lines.assign(label.split(" · "))
	var fs := 17
	for line in lines:
		while fs > 11 and Art.txt_w(line, fs) > w - 12: fs -= 1
	var text_h := (fs + 3) * lines.size() + 8
	if detail.get("start",false): text_h = 14
	var space := h - text_h - 6
	var center := Vector2(cx, space * 0.53)
	var lift := -3 if focus and not G.reduced_motion() else 0
	var radius := minf(w * 0.35, space * 0.41)
	if focus:
		Art.rr(ci, 0, 0, w, h, 16, Color(1, 0.92, 0.57, 0.4))
	Art.ell(ci, cx, space - 3, minf(w * 0.37, 89), 6, Color(0.13, 0.09, 0.21, 0.16))
	center.y += lift
	if detail.get("start", false):
		Art.circ(ci, cx, center.y + 7, radius * 1.12, tint.darkened(0.22))
		Art.circ(ci, cx, center.y, radius * 1.12, MILK)
		Art.circ(ci, cx, center.y, radius, tint.lightened(0.55))
		_symbol(ci, obj, center, radius * 0.77)
		for i in [-1, 1]:
			Art.star(ci, cx + i * radius * 1.11, center.y - 0.63 * radius, 15, GOLD)
			Art.star(ci, cx + i * radius * 1.24, center.y + 0.33 * radius, 10, MILK)
		# The whole prop is the target. A little enamel triangle marks it as playable.
		var p := center+Vector2(0.78,0.73)*radius
		var r := radius*0.36
		ci.draw_circle(p+Vector2(0,5),r,Color("#23696c"))
		ci.draw_circle(p,r,Color.WHITE)
		ci.draw_circle(p,r-4,Color("#208869"))
		Art.polyf(ci,[p.x-r*0.29,p.y-r*0.5,p.x+r*0.53,p.y,p.x-r*0.29,p.y+r*0.5],Color.WHITE)
		return
	elif style == "arcade":
		var half := minf(65, minf(w * 0.44, space * 0.47))
		var y := space - half * 1.99 + lift
		Art.rr(ci, cx - half * 0.82, y + 8, half * 1.64, half * 1.93, 7, tint.darkened(0.32))
		Art.rr(ci, cx - half, y, half * 2, half * 1.39, 11, tint)
		Art.rr(ci, cx - half + 7, y + 11, half * 2 - 14, half * 1.14, 7, INK)
		Art.rr(ci, cx - half + 11, y + 15, half * 2 - 22, half * 1.14 - 8, 6, Color("#4a3a70"))
		_symbol(ci, obj, Vector2(cx, y + half * 0.75), half * 0.49)
		Art.rr(ci, cx - half, y + half * 1.35, half * 2, half * 0.3, 5, tint.lightened(0.22))
		Art.line(ci, cx - half * 0.54, y + half * 1.51, cx - half * 0.6, y + half * 1.22, INK, 5)
		Art.circ(ci, cx - half * 0.6, y + half * 1.22, 7, GOLD)
		for dx in [0.31, 0.61]:
			Art.circ(ci, cx + half * dx, y + half * 1.5, 5, INK)
		Art.rr(ci, cx - 11, y + half * 1.74, 22, 6, 3, GOLD)
	elif style in BOOKS:
		var cover: Color = Color(detail.get("color", tint))
		var half := minf(w * 0.45, space * 0.65)
		Art.rr(ci, cx - half, lift + 4, half * 2, space - 5, 7, cover.darkened(0.39))
		Art.rr(ci, cx - half + 5, lift + 6, half * 2 - 5, space - 10, 5, MILK)
		Art.rr(ci, cx - half, lift + 1, half * 2, space - 11, 7, cover)
		Art.rr(ci, cx - half + 6, lift + 2, 6, space - 11, 3, cover.darkened(0.2))
		_symbol(ci, obj, center - Vector2(0, 5), radius * 0.9)
		if detail.get("read", false):
			Art.star(ci, cx + half - 8, 15, 15, GOLD)
	elif style == "jobs":
		Art.line(ci, 1, 6, w - 1, 6, Color("#eecb8c"), 5)
		Art.rr(ci, cx - 4, 3, 8, 17, 3, MILK)
		Art.draw_char(ci, detail.look, Art.xf(cx, space - 3 + lift, minf(1.13, (space - 8) / 209)))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		if detail.get("locked", false):
			Art.circ(ci, cx + 37, 26, 20, MILK)
			Art.txt(ci, "🔒", cx + 37, 26, 22, INK)
	elif style == "outings":
		var pos := center - Vector2(radius, radius * 0.76)
		Art.rr(ci, pos.x - 5, pos.y + 4, radius * 2 + 10, radius * 1.5 + 8, 10, tint.darkened(0.29))
		Art.rr(ci, pos.x - 5, pos.y - 5, radius * 2 + 10, radius * 1.5 + 8, 10, MILK)
		Art.rr(ci, pos.x, pos.y, radius * 2, radius * 1.5, 8, tint.lightened(0.45))
		_symbol(ci, obj, center, radius * 0.85)
		Art.circ(ci, cx, pos.y, 8, SWATCH[0])
	elif style == "pet_dress_up":
		var look: Dictionary = obj.details.preview
		Art.draw_pet(ci, look, Art.xf(cx, space - 4 + lift, minf(1.3, space / 125)))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		if detail.has("furniture"):
			Art.draw_furn(ci, detail.furniture, Art.xf(cx, space - 5 + lift, minf(w / 179, space / 158)))
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			_symbol(ci, obj, center, radius)
	var plate_y := h - text_h - 3
	Art.rr(ci, 1, plate_y + 3, w - 2, text_h, 10, INK if style == "arcade" else WOOD)
	Art.rr(ci, 1, plate_y, w - 2, text_h, 10, GOLD if focus or detail.get("selected", false) else MILK)
	for i in lines.size():
		Art.txt(ci, lines[i], cx, plate_y + 4 + (i + 0.5) * (fs + 3), fs, INK)


static func _wrap(label: String, width: float) -> Array[String]:
	var result: Array[String] = [label]
	if Art.txt_w(label, 17) <= width: return result
	var best := INF
	for i in label.length():
		if label[i] != " ": continue
		var score := maxf(Art.txt_w(label.left(i), 17), Art.txt_w(label.substr(i + 1), 17))
		if score < best:
			result.assign([label.left(i), label.substr(i + 1)])
			best = score
	return result


static func carried(ci: CanvasItem, obj: Dictionary, pos: Vector2) -> void:
	Art.circ(ci, pos.x, pos.y, 41, MILK)
	if obj.details.has("preview"):
		Art.draw_pet(ci, obj.details.preview, Art.xf(pos.x, pos.y + 20, 0.52))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	elif obj.details.has("look"):
		Art.draw_char(ci, obj.details.look, Art.xf(pos.x, pos.y + 31, 0.35))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	elif obj.details.has("furniture"):
		Art.draw_furn(ci, obj.details.furniture, Art.xf(pos.x, pos.y + 27, 0.35))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		_symbol(ci, obj, pos, 29)


static func _symbol(ci: CanvasItem, obj: Dictionary, center: Vector2, r: float) -> void:
	if obj.details.get("care", false):
		care_item(ci,obj.id,obj.details.icon,center,r)
		return
	var x := center.x
	var y := center.y
	var tint: Color = SWATCH[obj.index % SWATCH.size()]
	var id: String = obj.id
	if id.begins_with("piano_"):
		Art.stamp(ci, "note", center, r * 0.85)
		return
	match id:
		"cashier","free_grocery","stylist","free_salon","pastry","free_bakery","nursery","free_daycare","drums","keys","guitar","record","collage","paint_mix","songs","art_room":
			preload("res://scripts/draw/station_art.gd").draw(ci,id,center,r)
		"hunt","clue":
			Art.line(ci,x+r*0.28,y+r*0.28,x+r*0.9,y+r*0.9,WOOD,r*0.29)
			var lens := center-Vector2.ONE*r*0.18
			ci.draw_circle(lens,r*0.76,INK)
			ci.draw_circle(lens,r*0.65,Color("#b8edf3"))
			preload("res://scripts/draw/hunt_art.gd").draw(ci,6,lens,r/35.0,0.32)
			ci.draw_arc(lens,r*0.55,PI,PI*1.31,16,MILK,r*0.08,true)
		"architect":
			for i in [-1,1]:
				Art.rr(ci,x+i*r*0.67-r*0.12,y-r*0.86,r*0.24,r*1.63,r*0.06,INK)
			ci.draw_arc(center-Vector2(0,r*0.79),r*0.7,0,PI,30,SWATCH[0],r*0.1,true)
			Art.rr(ci,x-r,y+r*0.19,r*2,r*0.24,r*0.07,WOOD)
			for i in [-1,0,1]: Art.ell(ci,x+i*r*0.63,y+r*0.73,r*0.36,r*0.15,Color("#459cb9"))
		"fire","ladder":
			Art.rr(ci,x-r*0.97,y-r*0.41,r*1.94,r*1.01,r*0.14,Color("#e95b4f"))
			Art.rr(ci,x+r*0.17,y-r*0.69,r*0.69,r*0.74,r*0.13,Color("#cf484a"))
			Art.rr(ci,x+r*0.28,y-r*0.58,r*0.49,r*0.47,r*0.08,Color("#b5e8ed"))
			for i in [-1,1]:
				Art.circ(ci,x+i*r*0.59,y+r*0.56,r*0.29,INK)
				Art.circ(ci,x+i*r*0.59,y+r*0.56,r*0.14,MILK)
			for v in [-0.66,-0.31]:
				Art.line(ci,x-r*0.96,y+r*v,x+r*0.12,y+r*(v-0.2),INK,r*0.08)
			for i in 4:
				var p := center+Vector2(-0.83+i*0.26,-0.68-i*0.047)*r
				ci.draw_line(p,p+Vector2(0,0.35*r),INK,r*0.06,true)
			Art.star(ci,x-r*0.35,y+r*0.04,r*0.26,GOLD)
		"chef":
			Art.rr(ci, x-r*0.66, y-r*0.35, r*1.32, r*1.25, r*0.12, MILK)
			for i in [-1, 0, 1]:
				Art.circ(ci, x+i*r*0.55, y-r*0.35-0.21*r*(1-abs(i)), r*0.52, MILK)
			Art.rr(ci, x-r*0.69, y+r*0.53, r*1.38, r*0.24, r*0.05, SWATCH[0])
		"train":
			Art.rr(ci, x-r*0.98, y-r*0.15, r*1.96, r*0.78, r*0.15, tint)
			Art.rr(ci, x-r, y-r*0.79, r, r*1.21, r*0.11, SWATCH[1])
			Art.rr(ci, x-r*0.8, y-r*0.61, r*0.6, r*0.53, r*0.11, MILK)
			Art.rr(ci, x+r*0.44, y-r*0.65, r*0.36, r*0.58, r*0.09, INK)
			Art.rr(ci, x+r*0.31, y-r*0.65, r*0.61, r*0.18, r*0.06, GOLD)
			for i in [-1, 0, 1]:
				Art.circ(ci, x+i*r*0.7, y+r*0.6, r*0.28, INK)
				Art.circ(ci, x+i*r*0.7, y+r*0.6, r*0.13, GOLD)
		"balloons":
			for i in 3:
				var bx := x + (i - 1) * r * 0.64
				var by := y - (0.15 if i != 1 else 0.51) * r
				Art.line(ci, bx, by, x, y + r, MILK, 2)
				Art.ell(ci, bx, by, r * 0.48, r * 0.59, SWATCH[i])
				Art.circ(ci, bx - r * 0.16, by - r * 0.18, r * 0.11, MILK)
		"hoops", "bowl", "goal", "pool", "fetch":
			var col := Color("#f18a46") if id == "hoops" else (MILK if id == "goal" else tint)
			Art.circ(ci, x, y, r, INK)
			Art.circ(ci, x, y, r * 0.93, col)
			if id == "hoops":
				Art.line(ci, x, y - r, x, y + r, INK, 3)
				Art.line(ci, x - r, y, x + r, y, INK, 3)
				for side in [-1, 1]:
					_seam(ci, center, r, side)
			elif id == "pool":
				Art.circ(ci, x, y, r * 0.58, MILK)
				Art.txt(ci, "8", x, y, int(r * 0.89), INK)
			elif id == "bowl":
				for offset in [Vector2(-0.29, -0.46), Vector2(0.19, -0.48), Vector2(-0.01, -0.09)]:
					Art.circ(ci, x + r * offset.x, y + r * offset.y, r * 0.16, INK)
			else:
				Art.star(ci, x, y, r * 0.57, INK if id == "goal" else MILK)
		"groom":
			Art.rr(ci, x - 0.23*r, y, r*0.46, r, 0.19*r, WOOD)
			Art.rr(ci, x - 0.63*r, y - r, r*1.26, r*1.33, r*0.49, tint)
			for i in 3:
				for j in 3:
					Art.circ(ci, x + (i-1)*r*0.31, y + (j-2)*r*0.31, r*0.09, MILK)
		"water", "bowl_food":
			Art.rr(ci, x - r, y, 2*r, r*0.63, 0.23*r, tint)
			Art.ell(ci, x, y, r, r*0.3, MILK)
			Art.ell(ci, x, y, r*0.88, r*0.21, Color("#63c1ef") if id == "water" else WOOD)
			if id == "bowl_food":
				for i in 5: Art.circ(ci, x + (i - 2)*r*0.31, y - r * (0.12 if i%2 == 0 else 0.23), r*0.16, WOOD)
			else:
				Art.ell(ci, x, y - r*0.55, r*0.14, r*0.24, Color("#63c1ef"))
		"art", "art_paint", "art_dots", "art_trace":
			for side in [-1, 1]:
				Art.line(ci, x, y-r, x+side*r*0.77, y+r, WOOD, r*0.13)
			Art.rr(ci, x-r, y-r*0.75, 2*r, r*1.25, 5, MILK)
			if id == "art_dots":
				for i in 6:
					var p := center + Vector2.from_angle(i * TAU / 6) * r * 0.45
					Art.circ(ci, p.x, p.y-0.1*r, r*0.067, INK)
			elif id == "art_trace":
				ci.draw_arc(center - Vector2(0, r*0.12), 0.44*r, 0, TAU, 32, tint, 3, true)
			else:
				Art.circ(ci, x+r*0.42, y-r*0.36, 0.2*r, GOLD)
				Art.polyf(ci, [x-r,y+r*0.49,x-r*0.32,y-r*0.24,x+r*0.12,y+r*0.22,x+r*0.4,y,x+r,y+r*0.49], SWATCH[1])
			Art.rr(ci, x-r, y+0.49*r, 2*r, r*0.13, 4, WOOD)
		"letters", "numbers", "shapes":
			Art.rr(ci, x-r, y-r*0.68, r*2, r*1.36, r*0.16, WOOD)
			Art.rr(ci, x-r*0.89, y-r*0.57, r*1.78, r*1.14, r*0.1, Color("#246354"))
			if id == "shapes": Art.star(ci, x, y, r*0.45, GOLD)
			else: Art.txt(ci, "A B" if id == "letters" else "1 2 3", x, y, int(r*0.58), MILK)
		"read":
			Art.stamp(ci, "book", center, r*0.93)
		"meal", "snack1", "snack3", "snack4", "icecream":
			var food := {"meal": "burger", "snack1": "juice", "snack3": "pizza", "snack4": "icecream", "icecream": "icecream"}
			Art.draw_food(ci, food[id], x, y, r / 41.0)
		"snack0", "teacher":
			Art.line(ci, x, y-r*0.35, x+r*0.12, y-r, WOOD, 0.09*r)
			Art.ell(ci, x-r*0.23, y-r*0.8, r*0.29, r*0.14, Color("#6bb469"))
			for side in [-1, 1]:
				Art.ell(ci, x+side*r*0.29, y+r*0.13, r*0.57, r*0.73, Color("#ed4e49"))
			Art.ell(ci, x-r*0.47, y-r*0.18, r*0.09, r*0.16, MILK)
		"snack2":
			for i in 5:
				var layers := [Color("#e79742"), Color("#cf5849"), Color("#79ba55"), GOLD, Color("#f2b867")]
				Art.rr(ci, x-r*0.91, y+r*(0.45-i*0.25), r*1.82, r*0.32, r*0.15, layers[i])
		"garden":
			Art.rr(ci, x-r*0.67, y+r*0.2, 1.34*r, r*0.72, r*0.17, Color("#c76a47"))
			Art.stamp(ci, "leaf", Vector2(x, y-r*0.27), r*0.72)
			Art.rr(ci, x-r*0.77, y+r*0.17, 1.54*r, r*0.23, r*0.07, Color("#ed9462"))
		"garage", "carwash":
			var car = preload("res://scripts/draw/motor_art.gd")
			car.car(ci,Art.xf(x,y+r*0.56,r/190.0),Color("#e75958") if id=="garage" else Color("#3297b6"),1)
			if id=="carwash":
				for i in 3:
					var p := Vector2(x+r*(i-1)*0.57,y-r*(0.42+i%2*0.31))
					preload("res://scripts/draw/park_art.gd").bubble(ci,p,r*0.25)
		"playground":
			for side in [-1, 1]:
				Art.line(ci, x+side*r*0.64, y-r*0.84, x+side*r*0.94, y+r, WOOD, r*0.14)
				Art.line(ci, x+side*r*0.36, y-r*0.84, x+side*r*0.36, y+r*0.43, INK, r*0.05)
			Art.rr(ci, x-r*0.82, y-r*0.92, r*1.64, r*0.2, r*0.1, WOOD)
			Art.rr(ci, x-r*0.47, y+r*0.37, r*0.94, r*0.18, r*0.09, SWATCH[0])
		_:
			Art.txt(ci, obj.details.get("icon", "⭐"), x, y, maxi(20, int(r * 1.45)), INK)


static func care_item(ci: CanvasItem, id: String, icon: String, p: Vector2, r: float) -> void:
	var red := Color("#eb575f")
	var mint := Color("#278e8c")
	ci.draw_set_transform_matrix(Art.xf(p.x,p.y,r/50.0))
	match id:
		"Ball":
			Art.circ(ci,0,0,40,red)
			Art.circ(ci,-1,-4,37,Color("#ff8367"))
			ci.draw_arc(Vector2(-35,-35),49,.03,1.54,32,MILK,7,true)
			Art.ell(ci,-14,-21,10,5,MILK)
		"Brush","Comb":
			Art.rr(ci,-46,-14,92,15,7,mint)
			for j in 6: Art.rr(ci,-43+j*9,-2,6,23,3,INK)
			if id=="Brush": Art.rr(ci,-48,-25,60,25,9,mint)
			Art.circ(ci,35,-6,4,MILK)
		"Collar":
			Art.ell(ci,0,2,48,23,red)
			Art.ell(ci,0,-8,48,24,Color("#f9866c"))
			Art.ell(ci,0,-9,36,15,Color("#ac4258"))
			Art.circ(ci,0,23,16,GOLD)
			Art.star(ci,0,23,11,WOOD)
		"Wheel":
			Art.rr(ci,-33,38,66,9,4,mint)
			Art.rr(ci,-5,-8,10,49,4,mint)
			for j in 8:
				var spoke := Vector2.from_angle(j*TAU/8.0)*36
				Art.line(ci,0,-7,spoke.x,spoke.y-7,Color("#f29c50"),5)
			ci.draw_arc(Vector2(0,-7),37,0,TAU,44,red,8,true)
			Art.circ(ci,0,-7,10,GOLD)
		"Cushion","Blanket","Nest":
			Art.ell(ci,0,8,50,30,WOOD if id=="Nest" else mint)
			Art.ell(ci,0,-3,50,30,GOLD if id=="Nest" else SWATCH[1])
			Art.ell(ci,0,-3,34,16,Color("#df9e58") if id=="Nest" else mint)
			if id!="Nest": Art.star(ci,0,-3,15,GOLD)
		"Tunnel":
			Art.rr(ci,-46,-31,86,68,24,mint)
			for j in 5: Art.ell(ci,-23+12*j,3,19,34,SWATCH[1] if j%2 else mint)
			Art.ell(ci,-27,3,16,26,INK)
		"Water":
			Art.rr(ci,-43,4,86,35,15,red)
			Art.ell(ci,0,5,43,14,MILK)
			Art.ell(ci,0,5,35,9,SWATCH[4])
			Art.circ(ci,2,-21,10,SWATCH[4])
			Art.polyf(ci,[-7,-25,3,-41,11,-25],SWATCH[4])
		_:
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			Art.txt(ci,icon,p.x,p.y,maxi(20,int(r*1.45)),INK)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _seam(ci: CanvasItem, p: Vector2, r: float, side: int) -> void:
	var start := 0.0 if side < 0 else PI
	ci.draw_arc(p + Vector2(side * 1.36 * r, 0), r, start - 0.78, start + 0.78, 20, INK, 2, true)

static func _machine(ci: CanvasItem, bounds: Vector2) -> void:
	var y := bounds.y * .91 - 345
	var red := Color("#db4954")
	var glass := Color("#86d4df")
	ci.draw_rect(Rect2(Vector2.ZERO, bounds), Color("#fae9c9"))
	ci.draw_rect(Rect2(0, bounds.y*.77, bounds.x, bounds.y*.23), Color("#f0c896"))
	Art.ell(ci,568,y+355,363,21,Color(0.35,0.19,0.17,.17))
	for x in [253, 849]:
		Art.rr(ci,x,y+334,56,28,6,INK)
	Art.rr(ci,211,y-7,722,361,27,Color("#9b3c4a"))
	Art.rr(ci,207,y-13,722,358,27,red)
	Art.rr(ci,223,y-4,688,47,16,MILK)
	Art.txt(ci,"Bloomville Snacks",565,y+19,25,red)
	for x in [283,325,806,848]: Art.star(ci,x,y+20,11,GOLD)
	Art.rr(ci,228,y+51,546,190,17,INK)
	Art.rr(ci,238,y+60,526,165,11,glass)
	for x in [373,410,644]:
		Art.polyf(ci,[x,y+60,x+21,y+60,x-50,y+225,x-71,y+225],Color(1,1,1,.21))
	Art.rr(ci,240,y+237,520,9,4,Color("#8c3445"))
	Art.rr(ci,308,y+258,380,74,15,Color("#f36766"))
	Art.rr(ci,316,y+262,364,61,13,INK)
	Art.rr(ci,322,y+264,352,24,9,Color("#55586c"))
	Art.txt(ci,"PICK UP",498,y+303,16,MILK)
	Art.rr(ci,788,y+51,122,275,14,Color("#932d44"))
	Art.rr(ci,797,y+61,104,56,9,INK)
	Art.txt(ci,"READY",849,y+90,19,Color("#95f8bb"))
	for i in 9:
		Art.rr(ci,802+(i%3)*33,y+131+(i/3)*31,26,24,5,MILK)
		Art.txt(ci,str(i+1),815+(i%3)*33,y+143+(i/3)*31,14,INK)
	Art.circ(ci,849,y+270,38,INK)
	Art.circ(ci,849,y+270,32,GOLD)
	Art.rr(ci,843,y+249,12,42,6,INK)

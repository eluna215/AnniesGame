extends "res://scripts/draw/actor.gd"
## Street neighbors keep their outfit. Render the nine distinct stride poses once on web.

const Canvas = preload("res://scripts/draw/canvas.gd")
const CELL := Vector2i(168, 240)
const FEET := Vector2(84, 227)

var sheet: SubViewport


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	sheet = SubViewport.new()
	sheet.size = CELL * 3
	sheet.world_2d = World2D.new()
	sheet.disable_3d = true
	sheet.transparent_bg = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	var painter := Canvas.new()
	painter.fn = _draw_sheet
	sheet.add_child(painter)
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = blend


func _cell_origin(index: int) -> Vector2:
	return Vector2((index % 3) * CELL.x, floori(index / 3.0) * CELL.y)


func _draw_sheet(ci: CanvasItem) -> void:
	for i in 9:
		var origin := _cell_origin(i) + FEET
		Art.draw_char(ci, data, Transform2D(0.0, origin), {"walk": (i - 4) * STEP})


func _draw() -> void:
	if sheet == null:
		super()
		return
	# Limbs and bobbing use sin(walk), so opposite halves of the stride share frames.
	var index := 4 + roundi(asin(clampf(sin(walk), -1.0, 1.0)) / STEP)
	draw_set_transform(Vector2.ZERO, 0, Vector2(face * size, size))
	draw_texture_rect_region(sheet.get_texture(), Rect2(-FEET, Vector2(CELL)), Rect2(_cell_origin(index), Vector2(CELL)))

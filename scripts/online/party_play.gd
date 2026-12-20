extends "res://scripts/minigames/task_player.gd"
## One pointer per device. Only game decisions travel over the network.
var shared := false


func reset_position() -> void:
	shared = Party.GAMES[id].get("shared",false)


func tick(dt: float) -> void:
	if shared and hand == NO_HAND: g.keys(dt)


func pick(at: Vector2) -> int:
	if id == "p_bowl": g.grip(at)
	if id in ["p_hockey","p_kart"]: g.down(at.x,at.y)
	return 0


func approach(at: Vector2) -> void:
	if not dragging: return
	if shared:
		g.preview(origin,at)
	elif id in ["p_hockey","p_kart"]:
		g.move(at.x,at.y)


func use(at: Vector2) -> void:
	if g.s.is_empty() or g.end_t >= 0: return
	if shared:
		g.gesture(origin,at)
	elif id not in ["p_hockey","p_kart"]:
		if dragging: g.drop(origin,at)
		else: g.down(at.x,at.y)


func cancel() -> void:
	if id == "p_fish": g.net_down = false
	if shared: g.dragging_slot = EMPTY
	elif id == "p_bowl": g.held_y = null
	elif id in ["p_hockey","p_kart"]: g.up()
	super.cancel()


func draw(ci: CanvasItem) -> void:
	g.draw(ci)
	if not shared and dragging and not g.s.is_empty() and g.end_t < 0:
		g.guide(ci,origin,point)

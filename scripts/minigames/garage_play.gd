extends "res://scripts/minigames/task_player.gd"


func reset_position() -> void:
	size = 0.81
	stand(Vector2(g.cx()-363,401))
	tip = ""


func pick(at: Vector2) -> int:
	g.begin_touch(at)
	return 0


func approach(at: Vector2) -> void:
	if dragging: g.move_tool(at)
	var side := -1 if at.x < g.cx() else 1
	go(Vector2(g.cx()+side*346,402),at.x)


func use(at: Vector2) -> void:
	g.release_touch(at,dragging)
	action(at,false)


func cancel() -> void:
	if g != null: g.end_stroke()
	super.cancel()


func draw(ci: CanvasItem) -> void:
	g.draw(ci)
	actor(ci,dragging)
	if g.dragging and not g.ready:
		var target: Vector2 = g.hand_at
		var delta := target-carry_at()
		if delta.length() > 68:
			ci.draw_dashed_line(carry_at(),target-delta.normalized()*53,Color(1,1,1,0.6),3,9)

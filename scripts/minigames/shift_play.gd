extends "res://scripts/minigames/task_player.gd"
## Share Mini's one-finger capture, focus loss and rotation handling.
func reset_position() -> void:
	g.cancel_touch()


func pick(at: Vector2) -> int:
	g.press(at)
	return g.grab


func approach(at: Vector2) -> void:
	if dragging: g.drag(at)


func use(at: Vector2) -> void:
	g.drop(at)


func cancel() -> void:
	if g!=null: g.cancel_touch()
	super.cancel()


func tick(_dt: float) -> void:
	pass


func draw(ci: CanvasItem) -> void:
	g.draw(ci)

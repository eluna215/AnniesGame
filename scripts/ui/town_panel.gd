extends RefCounted
## Shared controls for the town's free-play interiors.

const SIZE := Vector2(420, 176)

var ui
var body: VBoxContainer
var pic: Control
var label: Label
var actions: HFlowContainer
var footer: HFlowContainer


func _init(game_ui, title: String, key: String, draw: Callable, hint: String) -> void:
	ui = game_ui
	body = ui.open(title, true, Vector2(450, 390), key)
	pic = ui.mk_pic(SIZE, draw)
	body.add_child(pic)
	label = ui.mk_lbl(hint, 16, ui.INK, 420.0)
	body.add_child(label)
	actions = ui.flow()
	body.add_child(actions)
	footer = ui.flow()
	body.get_parent().add_sibling(footer)


func action(text: String, callback: Callable, color := Color.WHITE) -> Button:
	var button: Button = ui.mk_btn(text, color, callback, 16)
	actions.add_child(button)
	return button


func exit(text := "Back to street", callback := Callable()) -> void:
	footer.add_child(ui.mk_btn(text, Color.WHITE, callback if callback.is_valid() else ui.close, 16))


func show_message(message: String) -> void:
	label.text = message
	pic.queue_redraw()

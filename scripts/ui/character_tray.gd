extends RefCounted
## Moves a saved character between the player's home and the street.

const Art = preload("res://scripts/draw/art.gd")
const DrawCharacter = preload("res://scripts/draw/characters.gd")


static func open(ui) -> void:
	var body = ui.open("Character tray", true, Vector2(660, 356), "character_tray")
	body.add_child(ui.mk_lbl("Choose Home or Street to move a character and play as them.", 18, ui.INK, 620.0))
	var edit = ui.mk_btn("Edit characters", Color.WHITE, func(): ui.characters.char_select(true), 18)
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(edit)
	var cards = ui.flow()
	body.add_child(cards)
	for i in mini(G.save.chars.size(), G.MAX_CHARS):
		var person: Dictionary = G.save.chars[i]
		var at_home = G.character_place(i) == "home"
		var status = "At home" if at_home else "On the street"
		if i == G.save.active:
			status += " · Playing"
		var picture = ui.mk_pic(Vector2(132, 122), func(ci):
			DrawCharacter.draw_char(ci, person, Art.xf(66, 115, 0.68)))
		var buttons = ui.hbox(6)
		buttons.alignment = BoxContainer.ALIGNMENT_CENTER
		buttons.add_child(ui.mk_btn("Home", ui.GREEN if at_home else Color.WHITE,
			func(): ui.main.move_character(i, "home"), 18, Vector2(82, 48)))
		buttons.add_child(ui.mk_btn("Street", Color.WHITE if at_home else ui.BLUE,
			func(): ui.main.move_character(i, "city"), 18, Vector2(82, 48)))
		var card = ui.card(picture, person.name, [ui.mk_lbl(status, 15), buttons], 198.0)
		card.name = "TrayCharacter%d" % i
		cards.add_child(card)

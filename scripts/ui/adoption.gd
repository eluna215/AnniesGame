extends "res://scripts/ui/venue.gd"
## Trial visits are local to this room. Only the final adoption changes a save.
const CARE := {
	"hamster": [["Nest", "🧺", "Line the nest"], ["Seeds", "🌻", "Share sunflower seeds"], ["Wheel", "🎡", "Try the wheel"]],
	"bunny": [["Hay", "🌾", "Make a hay bed"], ["Carrot", "🥕", "Offer a carrot"], ["Tunnel", "🪵", "Hop through the tunnel"]],
	"cat": [["Yarn", "🧶", "Chase the yarn"], ["Brush", "✨", "Brush the fluffy coat"], ["Cushion", "🛋️", "Curl up on the cushion"]],
	"dog": [["Ball", "🎾", "Play fetch with the ball"], ["Water", "💧", "Give fresh water"], ["Collar", "🏷️", "Fit a collar"]],
	"fox": [["Leaves", "🍂", "Hide in the leaves"], ["Berry", "🍓", "Find the berry"], ["Den", "🏕️", "Make a snug den"]],
	"panda": [["Bamboo", "🎋", "Bring bamboo"], ["Sponge", "🧽", "Wash muddy paws"], ["Blanket", "🛏️", "Set out a blanket"]],
	"unicorn": [["Comb", "✨", "Comb the mane"], ["Apple", "🍎", "Offer an apple"], ["Star", "⭐", "Light up the horn"]],
}
var species := ""
var step := 0
var adopted := false
var _playing := 0.0
var _task := ""
var _confirm: Button


func meet(menu, id: String) -> void:
	species = id
	var d: Dictionary = G.PET_TYPES[id]
	build(menu, "Meet the " + d.name, "pets_visit", "pet_care", "Tap or drag a toy to your pet.",
		{}, {"type": id, "color": d.color, "acc": "none"})
	var choices: Array = CARE[id].duplicate()
	choices.shuffle()
	for choice in choices:
		put(choice[0], choice[0], _try.bind(choice[0]), "", {"icon": choice[1], "care":true})
	_confirm = ui.mk_btn("Adopt for free" if G.save.pets.is_empty() else "Adopt · %d coins" % d.price,
		ui.GREEN, _adopt, 19)
	tools.add_child(_confirm)
	_confirm.visible = false
	top(ui.mk_btn("Back", Color.WHITE, ui.pet_shop.bind("adopt"), 17))
	_prompt()


func _prompt() -> void:
	if step == CARE[species].size():
		notice.text = "You've made a friend! Ready to go home?"
		_confirm.visible = true
	else:
		notice.text = "%d / 3   %s. Tap or drag to your pet." % [step+1, CARE[species][step][2]]


func _try(key: String) -> void:
	cancel_toss()
	if step == CARE[species].size() or _playing > 0: return
	if key != CARE[species][step][0]:
		notice.text = "Try the " + CARE[species][step][0].to_lower() + " first."
		return
	_task = key
	step += 1
	_playing = .13 if G.reduced_motion() else 1.05
	for obj in objects:
		if obj.id == key:
			obj.button.disabled = true
			obj.button.modulate = Color(1,1,1,.46)
	Snd.sfx("pour" if key == "Water" else "good")
	notice.text = "Great job!   %d / 3" % step


func _process(dt: float) -> void:
	super._process(dt)
	if _playing > 0:
		_playing = maxf(0, _playing-dt)
		if _playing <= 0: _prompt()
		foreground.queue_redraw()


func _draw_pet(ci: CanvasItem, pos: Vector2) -> void:
	if _playing <= 0 or G.reduced_motion():
		super._draw_pet(ci, pos)
		return
	var k := 1.0 - _playing / 1.05
	var arc := sin(k*PI)
	var wave := sin(k*TAU*3)
	var item := pos + Vector2(45,-62)
	var pet_pos := pos
	match _task:
		"Ball","Yarn","Tunnel","Wheel":
			pet_pos += Vector2(135*arc,-absf(wave)*19)
			item += Vector2(163*arc,37-absf(wave)*42)
		"Comb","Brush","Sponge","Star","Collar":
			item += Vector2(-34+wave*22,-16*arc)
			pet_pos.y -= 7*arc
		"Carrot","Apple","Bamboo","Seeds","Water","Berry":
			pet_pos.x += arc*25
			item.y += 25+wave*4
		_:
			item += Vector2(-42,56)
			pet_pos.y -= arc*32
	super._draw_pet(ci,pet_pos)
	Props.care_item(ci,_task,CARE[species][step-1][1],item,22)
	for j in 3:
		Art.star(ci,pet_pos.x-29+j*30,pet_pos.y-85-arc*(24 if j==1 else 10),arc*10,Color("#ffb51b"))


func _adopt() -> void:
	if adopted or step != CARE[species].size() or _playing > 0 or not is_visible_in_tree(): return
	if G.save.pets.size() >= 6:
		G.say("Your home is full of pets already!")
		return
	var d: Dictionary = G.PET_TYPES[species]
	if not G.save.pets.is_empty() and not G.spend(d.price): return
	adopted = true
	G.save.pets.append({"type": species, "name": d.name, "color": d.color, "acc": "none", "happy": 50})
	G.save.activePet = G.save.pets.size()-1
	G.save_game()
	ui.main.refresh_all()
	Snd.sfx("win")
	ui.pet_shop("mine")
	G.say("🎉 You adopted a %s! Give it a name." % d.name.to_lower())

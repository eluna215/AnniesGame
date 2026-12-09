extends Node
## Clothes, homes, pets, vending machines, and the coin shop.

const Art = preload("res://scripts/draw/art.gd")
const Characters = preload("res://scripts/draw/characters.gd")
const Furniture = preload("res://scripts/draw/furniture.gd")
const Pets = preload("res://scripts/draw/pets.gd")

var ui

var _shop_tab := "hat"


func _init(game_ui) -> void:
	ui = game_ui


# --- Clothes shop ---

func clothes_shop(tab := "") -> void:
	if tab != "":
		_shop_tab = tab
	var slot = _shop_tab
	var v = ui.open("👕 Clothes Shop", true, Vector2(690, 330), "clothes" + slot)
	var me = G.me()
	var top = ui.hbox(12)
	v.add_child(top)
	top.add_child(ui.mk_lbl("Shopping for %s" % me.name, 18))
	top.add_child(ui.mk_btn("✏️ Change my look", ui.PURPLE, func(): ui.characters.creator(G.save.active, ui.close), 17, Vector2(0, 40)))
	_tabs(v, [["hat", "🎩 Hats"], ["glasses", "👓 Glasses"], ["top", "👕 Tops"], ["acc", "🎒 Extras"]], slot, clothes_shop)
	var f = ui.flow()
	v.add_child(f)
	for id in G.WEAR[slot]:
		var price: int = G.WEAR[slot][id]
		if price == 0:
			continue
		var cc = me.duplicate()
		cc[slot] = id
		var pic: Control
		if slot == "top" or slot == "acc":
			pic = ui.mk_pic(Vector2(120, 104), func(ci): Characters.draw_char(ci, cc, Art.xf(54, 100, 0.6)))
		else:
			pic = ui.mk_pic(Vector2(120, 104), func(ci): Characters.draw_char(ci, cc, Art.xf(60, 156, 0.78)))
		var b: Button
		if not G.owns(slot, id):
			b = ui.mk_btn("🪙 %d" % price, ui.YELLOW, func():
				if G.spend(price):
					G.save.owned[slot + ":" + id] = true
					me[slot] = id
					G.event("shop")
					_wear_changed(), 18)
		elif me.get(slot, "none") == id:
			b = ui.mk_btn("Take off", Color.WHITE, func():
				me[slot] = "tee" if slot == "top" else "none"
				_wear_changed(), 18)
		else:
			b = ui.mk_btn("Wear", ui.GREEN, func():
				me[slot] = id
				_wear_changed(), 18)
		f.add_child(ui.card(pic, G.wear_name(id), [b], 140.0))


func _wear_changed() -> void:
	G.save_game()
	ui.main.refresh_all()
	clothes_shop()


# --- Home store ---

func _tabs(v: Control, names: Array, cur: String, cb: Callable) -> void:
	var h = ui.hbox(8)
	v.add_child(h)
	for n in names:
		h.add_child(ui.mk_btn(n[1], ui.YELLOW if n[0] == cur else Color.WHITE, cb.bind(n[0]), 18, Vector2(150, 42)))


func home_store(tab: String) -> void:
	var v = ui.open("🛋️ Home Store", true, Vector2(690, 330), "store" + tab)
	_tabs(v, [["furn", "🪑 Furniture"], ["homes", "🏠 Homes"]], tab, home_store)
	var f = ui.flow()
	v.add_child(f)
	if tab == "furn":
		for id in G.FURN:
			var d = G.FURN[id]
			var yoff = 230.0 if d.layer == 1 else 100.0
			var pic = ui.mk_pic(Vector2(130, 108), func(ci): Furniture.draw_furn(ci, id, Art.xf(65, yoff, 0.58)))
			var b: Button
			if G.save.furn.has(id):
				b = ui.mk_btn("✔ Yours", Color.WHITE, Callable(), 17)
				b.disabled = true
			else:
				b = ui.mk_btn("🪙 %d" % d.price, ui.YELLOW, func():
					if G.spend(d.price):
						G.save.furn[id] = true
						G.save_game()
						G.event("shop")
						G.say("Put it in your home with 🔨 Decorate!")
						home_store("furn"), 18)
			f.add_child(ui.card(pic, d.name, [b], 150.0))
	else:
		for id in G.HOMES:
			var d = G.HOMES[id]
			var pic = ui.mk_pic(Vector2(190, 130), func(ci): _home_icon(ci, d))
			var b: Button
			if not G.save.homes.has(id):
				b = ui.mk_btn("🪙 %d" % d.price, ui.YELLOW, func():
					if G.spend(d.price):
						G.save.homes[id] = true
						_move_in(id), 18)
			elif G.save.home.type == id:
				b = ui.mk_btn("🏠 You live here", Color.WHITE, Callable(), 17)
				b.disabled = true
			else:
				b = ui.mk_btn("Move in", ui.GREEN, func(): _move_in(id), 18)
			f.add_child(ui.card(pic, d.name, [b], 206.0))


func _move_in(id: String) -> void:
	G.save.home.type = id
	var rw = float(G.HOMES[id].room)
	for it in G.save.home.items:
		it.x = clamp(it.x, 160.0, rw - 60.0)
	G.save_game()
	ui.main.refresh_all()
	G.say("🏠 Welcome to your %s!" % G.HOMES[id].name)
	home_store("homes")


func _home_icon(ci: CanvasItem, d: Dictionary) -> void:
	var s = 0.42
	var w = d.w * s
	var h = d.h * s
	var x = 95.0 - w * 0.5
	var y = 124.0 - h
	var col = Color(d.color)
	if d.roof == "tri":
		Art.polyf(ci, [x - 8, y + 8, 95, y - 30, x + w + 8, y + 8], col.darkened(0.28))
	Art.rr(ci, x, y, w, h, 8, col)
	if d.roof == "flat":
		Art.rr(ci, x - 5, y - 7, w + 10, 13, 5, col.darkened(0.2))
	var n = max(2, int(w / 36.0))
	for k in n:
		Art.rr(ci, x + (k + 0.5) * w / n - 9, y + 14, 18, 20, 4, Color("#9ad8ff"))
	Art.rr(ci, 95 - 12, 124 - 32, 24, 32, 5, col.darkened(0.38))


# --- Pet shop ---

func pet_shop(tab: String) -> void:
	var v = ui.open("🐾 Pet Shop", true, Vector2(690, 330), "pets" + tab)
	_tabs(v, [["adopt", "💛 Adopt"], ["mine", "🐶 My pets"]], tab, pet_shop)
	if tab == "adopt":
		var first = G.save.pets.is_empty()
		if first:
			v.add_child(ui.mk_lbl("Your first pet is free! 🎁", 20, Color("#e0a020")))
		var f = ui.flow()
		v.add_child(f)
		for id in G.PET_TYPES:
			var d = G.PET_TYPES[id]
			var price: int = 0 if first else d.price
			var p = {"type": id, "color": d.color, "acc": "none"}
			var pic = ui.mk_pic(Vector2(130, 100), func(ci): Pets.draw_pet(ci, p, Art.xf(55, 90, 1.25)))
			var b = ui.mk_btn("Free!" if first else "🪙 %d" % price, ui.GREEN if first else ui.YELLOW, func():
				if G.save.pets.size() >= 6:
					G.say("Your home is full of pets already!")
					return
				if price == 0 or G.spend(price):
					G.save.pets.append({"type": id, "name": d.name, "color": d.color, "acc": "none", "happy": 50})
					G.save.activePet = G.save.pets.size() - 1
					G.save_game()
					ui.main.refresh_all()
					Snd.sfx("win")
					G.say("🎉 You adopted a %s! Give it a name." % d.name.to_lower())
					pet_shop("mine"), 18)
			f.add_child(ui.card(pic, d.name, [b], 150.0))
	else:
		if G.save.pets.is_empty():
			v.add_child(ui.mk_lbl("You don't have a pet yet.\nTap Adopt to find a friend!", 20, ui.INK, 420.0))
			return
		for i in G.save.pets.size():
			v.add_child(_pet_row(i))


func _pet_row(i: int) -> PanelContainer:
	var p = G.save.pets[i]
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", ui.sbox(Color.WHITE, 18, 10))
	var h = ui.hbox(12)
	pc.add_child(h)
	var left = VBoxContainer.new()
	h.add_child(left)
	var pic = ui.mk_pic(Vector2(130, 104), func(ci):
		Art.rr(ci, 0, 0, 130, 104, 14, Color("#e4f0fa"))
		Pets.draw_pet(ci, p, Art.xf(55, 94, 1.3)))
	left.add_child(pic)
	left.add_child(ui.mk_lbl("❤️ %d%%" % int(p.get("happy", 50)), 16))
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	h.add_child(right)
	var top = ui.hbox(8)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	right.add_child(top)
	var ne = LineEdit.new()
	ne.text = p.name
	ne.max_length = 12
	ne.custom_minimum_size = Vector2(170, 40)
	ne.add_theme_stylebox_override("normal", ui.sbox(Color("#f4f1ea"), 12, 8, false))
	ne.add_theme_stylebox_override("focus", ui.sbox(Color("#fff3c4"), 12, 8, false))
	ne.add_theme_color_override("font_color", ui.INK)
	ne.text_changed.connect(func(t):
		p.name = t
		G.save_game())
	top.add_child(ne)
	if G.save.activePet == i:
		var wb = ui.mk_btn("✔ Walking with you", Color.WHITE, Callable(), 16, Vector2(0, 40))
		wb.disabled = true
		top.add_child(wb)
	else:
		top.add_child(ui.mk_btn("Walk with me", ui.GREEN, func():
			G.save.activePet = i
			_pet_changed(), 16, Vector2(0, 40)))
	var cf = ui.flow()
	right.add_child(cf)
	for col in G.PET_COLORS:
		cf.add_child(ui.opt_btn(p.color == col, false, Vector2(40, 40), func(ci):
			Art.circ(ci, 20, 18, 15, Color(0, 0, 0, 0.14))
			Art.circ(ci, 20, 18, 13, Color(col)), func():
			p.color = col
			_pet_changed()))
	var af = ui.flow()
	right.add_child(af)
	for acc in G.PET_ACC:
		var price: int = G.PET_ACC[acc]
		var owned = price == 0 or G.save.owned.has("petacc:" + acc)
		var label = acc.capitalize() if owned else "%s 🪙%d" % [acc.capitalize(), price]
		af.add_child(ui.mk_btn(label, ui.YELLOW if p.get("acc", "none") == acc else Color("#f4f1ea"), func():
			if not owned:
				if not G.spend(price):
					return
				G.save.owned["petacc:" + acc] = true
				G.event("shop")
			p.acc = acc
			_pet_changed(), 15, Vector2(0, 36)))
	var bf = ui.hbox(8)
	bf.alignment = BoxContainer.ALIGNMENT_BEGIN
	right.add_child(bf)
	bf.add_child(ui.mk_btn("🐾 Spots: on" if p.get("spots", false) else "🐾 Spots: off", Color("#f4f1ea"), func():
		p["spots"] = not p.get("spots", false)
		_pet_changed(), 15, Vector2(0, 36)))
	bf.add_child(ui.mk_btn("🦴 Give a treat  🪙%d" % G.TREAT_COST, ui.GREEN, func():
		if int(p.get("happy", 50)) >= 100:
			G.say("%s is as happy as can be! ❤️" % p.name)
			return
		if G.spend(G.TREAT_COST):
			p["happy"] = min(100, int(p.get("happy", 50)) + 15)
			G.say("%s loved the treat! ❤️" % p.name)
			_pet_changed(), 15, Vector2(0, 36)))
	return pc


func _pet_changed() -> void:
	G.save_game()
	ui.main.refresh_all()
	pet_shop("mine")


# --- Coin shop ---

func coin_shop() -> void:
	var v = ui.open("🪙 Coins")
	v.add_child(ui.mk_lbl("You have %d coins" % G.save.coins, 22))
	v.add_child(ui.mk_lbl("The best way to earn coins is to do jobs around town!", 17, Color("#8a8aa0"), 420.0))
	v.add_child(ui.mk_btn("💳 Buy coins  (grown-ups only)", ui.YELLOW, func(): parent_gate(buy_coins), 22, Vector2(400, 60)))


func parent_gate(cb: Callable) -> void:
	var a = randi_range(6, 9)
	var b = randi_range(6, 9)
	var v = ui.open("Grown-ups only")
	v.add_child(ui.mk_lbl("Please ask a grown-up to answer:", 20, ui.INK, 400.0))
	v.add_child(ui.mk_lbl("%d × %d = ?" % [a, b], 40, ui.BLUE))
	var le = LineEdit.new()
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.max_length = 3
	le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	le.custom_minimum_size = Vector2(160, 50)
	le.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	le.add_theme_stylebox_override("normal", ui.sbox(Color.WHITE, 14, 8))
	le.add_theme_stylebox_override("focus", ui.sbox(Color("#fff3c4"), 14, 8))
	le.add_theme_color_override("font_color", ui.INK)
	le.add_theme_font_size_override("font_size", 26)
	v.add_child(le)
	var ok = ui.mk_btn("OK", ui.GREEN, func():
		if le.text.strip_edges() == str(a * b):
			cb.call()
		else:
			Snd.sfx("bad")
			G.say("That's not right. Ask a grown-up to help."), 22, Vector2(160, 54))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ok)


func buy_coins() -> void:
	var v = ui.open("💳 Buy coins")
	v.add_child(ui.mk_lbl("Demo mode: the store is not connected yet,\nso no real money is charged and packs are free.", 17, Color("#8a8aa0"), 440.0))
	for pack in [[500, "$0.99"], [1500, "$2.99"], [5000, "$7.99"]]:
		v.add_child(ui.mk_btn("🪙 %d   —   %s" % pack, ui.YELLOW, func():
			G.add_coins(pack[0])
			Snd.sfx("coin")
			G.say("+%d 🪙 (demo, nothing was charged)" % pack[0])
			ui.close(), 22, Vector2(400, 56)))


# --- Vending machines ---

func vending() -> void:
	var v = ui.open("🥤 Vending Machines")
	v.add_child(ui.mk_lbl("Hungry? Grab a snack!", 17, Color("#8a8aa0")))
	var cols = [ui.GREEN, ui.YELLOW, ui.BLUE]
	for i in G.VEND.size():
		var item = G.VEND[i]
		v.add_child(ui.mk_btn("%s   🪙 %d" % [item[0], item[1]], cols[i % 3], func(): ui.main.buy_snack(item), 22, Vector2(360, 54)))

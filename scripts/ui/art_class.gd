extends Node
## Art class menus and the scrapbook at home.

const Drawing = preload("res://scripts/draw/art_class_drawing.gd")

var ui


func _init(game_ui) -> void:
	ui = game_ui


# --- Art class and the scrapbook ---

func art_menu() -> void:
	var v = ui.open("🎨 Art class")
	v.add_child(ui.mk_lbl("What would you like to make today?", 18, Color("#8a8aa0")))
	var cols = [ui.GREEN, ui.YELLOW, ui.BLUE]
	for i in G.ART.size():
		var gid: String = G.ART[i][2]
		v.add_child(ui.mk_btn("%s  ·  %s" % [G.ART[i][0], G.ART[i][1]], cols[i], func(): ui.menus.game_intro(gid), 21, Vector2(460, 58)))
	v.add_child(ui.mk_lbl("When a picture is finished you can keep it in your scrapbook at home.\n📒 %d of %d pages used" % [G.scrap().size(), G.SCRAP_MAX], 15, Color("#8a8aa0"), 460.0))


## A picture on a little mount, for the menus.
func _page_pic(page: Dictionary, size: float) -> Control:
	var pic = ui.mk_pic(Vector2(size + 24.0, size + 24.0), func(ci): Drawing.Easel.draw_page(ci, page, 12.0, 12.0, size, ui.CREAM))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return pic


## The end of art class: the picture, and the choice to keep it or not.
func art_done(gid: String, g, coins: int) -> void:
	var v = ui.open("", false)
	var page: Dictionary = g.page()
	if g.blank():
		v.add_child(ui.mk_lbl("The paper is still empty!", 30, ui.RED))
		v.add_child(ui.mk_lbl("Have another go and make a picture.", 20))
	else:
		v.add_child(ui.mk_lbl("What a lovely picture! 🎨", 30, ui.RED))
		v.add_child(_page_pic(page, 230.0))
		v.add_child(ui.mk_lbl("+%d 🪙   🎈 That was fun!" % coins, 22, Color("#e0a020")))
		var full = G.scrap().size() >= G.SCRAP_MAX
		v.add_child(ui.mk_lbl("Your scrapbook is full (%d pages). Keeping this one takes out the oldest page." % G.SCRAP_MAX if full
			else "Keep it in your scrapbook at home?  (%d of %d pages used)" % [G.scrap().size(), G.SCRAP_MAX], 16, Color("#8a8aa0"), 460.0))
		var h = ui.hbox(12)
		v.add_child(h)
		h.add_child(ui.mk_btn("📒 Keep it", ui.GREEN, func():
			G.scrap_add(page)
			Snd.sfx("coin")
			_art_after(gid, true), 22, Vector2(220, 56)))
		h.add_child(ui.mk_btn("Don't keep", Color.WHITE, func(): _art_after(gid, false), 22, Vector2(220, 56)))
		return
	_art_after_btns(v, gid)


func _art_after(gid: String, kept: bool) -> void:
	var v = ui.open("", false)
	v.add_child(ui.mk_lbl("📒 It is in your scrapbook!" if kept else "All tidied away!", 30, ui.RED))
	v.add_child(ui.mk_lbl("Look at your scrapbook at home: it is page %d of %d." % [G.scrap().size(), G.SCRAP_MAX] if kept
		else "The paper went in the recycling.", 18, Color("#8a8aa0"), 440.0))
	_art_after_btns(v, gid)


func _art_after_btns(v: VBoxContainer, gid: String) -> void:
	var h = ui.hbox(12)
	v.add_child(h)
	h.add_child(ui.mk_btn("🎨 Make another", ui.YELLOW, func(): ui.main.start_game(gid), 22, Vector2(220, 56)))
	h.add_child(ui.mk_btn("✔ Done", ui.GREEN, func(): ui.main.leave_game(), 22, Vector2(170, 56)))


## The scrapbook at home: one page at a time.
func scrapbook(i := -1) -> void:
	var pages = G.scrap()
	var v = ui.open("📒 My scrapbook")
	v.add_child(ui.mk_btn("Discovery book", ui.BLUE, func(): load("res://scripts/ui/discovery_play.gd").book(ui), 17))
	if pages.is_empty():
		v.add_child(ui.mk_lbl("Your scrapbook is empty.", 24))
		v.add_child(ui.mk_lbl("Go to art class at school, make a picture and choose to keep it. It holds %d pages." % G.SCRAP_MAX, 18, Color("#8a8aa0"), 440.0))
		return
	i = pages.size() - 1 if i < 0 else clampi(i, 0, pages.size() - 1)
	var page: Dictionary = pages[i]
	v.add_child(_page_pic(page, 270.0))
	v.add_child(ui.mk_lbl(page.get("n", "My picture"), 20))
	var h = ui.hbox(10)
	v.add_child(h)
	var prev = ui.mk_btn("◀", ui.BLUE, func(): scrapbook(i - 1), 22, Vector2(64, 50))
	prev.disabled = i == 0
	h.add_child(prev)
	var mid = ui.mk_lbl("Page %d of %d" % [i + 1, pages.size()], 20)
	mid.custom_minimum_size.x = 170
	h.add_child(mid)
	var nxt = ui.mk_btn("▶", ui.BLUE, func(): scrapbook(i + 1), 22, Vector2(64, 50))
	nxt.disabled = i == pages.size() - 1
	h.add_child(nxt)
	h.add_child(ui.mk_btn("🗑️ Take out", Color.WHITE, func(): ui.confirm("Take this page out of your scrapbook?\nIt cannot be put back.", "Take it out", func():
		G.scrap_remove(i)
		scrapbook(i)), 17, Vector2(130, 50)))
	v.add_child(ui.mk_lbl("The scrapbook holds %d pages." % G.SCRAP_MAX, 14, Color("#8a8aa0")))

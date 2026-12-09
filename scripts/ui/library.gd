extends Node
## The book shelf, book reader, and read-aloud controls.

const Books = preload("res://scripts/ui/books.gd")

## "Read to me" uses the voice built into the tablet or computer. The game asks for a
## gentle woman's voice by name (the names differ on every kind of device) and makes it
## a little slower and lower, like a grandma reading a bedtime story.
const GRANNY := [
	"martha", "serena", "hazel", "moira", "fiona", "kate", "karen", "tessa", "samantha", "victoria",
	"susan", "libby", "sonia", "uk english female", "female", "zira", "jenny", "aria", "allison",
	"ava", "google us english",
]
const NOT_GRANNY := [
	"david", "mark", "george", "daniel", "james", "ryan", "guy", "male",
	"alex", "fred", "tom", "aaron", "arthur", "oliver", "gordon", "rishi",
]

var ui

# Library reading state
var read_aloud := false
var spoken := ""  # the last words handed to the voice
var _voice := ""


func _init(game_ui) -> void:
	ui = game_ui


## The shelf of books to read. A star marks the ones already read to the end.
func book_list() -> void:
	hush()
	var v = ui.open("📖 Pick a book to read")
	var gg = GridContainer.new()
	gg.columns = 4
	gg.add_theme_constant_override("h_separation", 8)
	gg.add_theme_constant_override("v_separation", 8)
	v.add_child(gg)
	var read: Array = G.save.get("read", [])
	for i in Books.LIST.size():
		var bk = Books.LIST[i]
		var b = ui.mk_btn("%s%s\n%s" % [bk.icon, "  ⭐" if read.has(bk.id) else "", bk.title], Color(bk.col), func(): book_page(i, 0), 17, Vector2(168, 104))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gg.add_child(b)
	v.add_child(ui.mk_lbl("⭐ = you read it to the end.  These are very old stories, told again in short.", 15, Color("#8a8aa0")))


func tts_ok() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)


func _pick_voice() -> String:
	if _voice != "":
		return _voice
	var best := -100
	for vc in DisplayServer.tts_get_voices():
		if not str(vc.get("language", "")).to_lower().begins_with("en"):
			continue
		var nm = str(vc.get("name", "")).to_lower()
		var sc := 0
		for i in GRANNY.size():
			if GRANNY[i] in nm:
				sc = max(sc, GRANNY.size() - i)
		for bad in NOT_GRANNY:
			if bad in nm and not "female" in nm:
				sc = -50
		if sc > best:
			best = sc
			_voice = str(vc.get("id", ""))
	return _voice


func speak(text: String) -> void:
	spoken = text
	if not tts_ok():
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, _pick_voice(), 100, 0.9, 0.82)


func hush() -> void:
	if tts_ok() and DisplayServer.tts_is_speaking():
		DisplayServer.tts_stop()


func _toggle_read(bi: int, p: int) -> void:
	read_aloud = not read_aloud
	if read_aloud and not tts_ok():
		G.say("This device has no reading voice, sorry!")
	book_page(bi, p)


## One page of a book: a picture, a few words, and buttons to turn the page.
func book_page(bi: int, p: int) -> void:
	var bk = Books.LIST[bi]
	var n = bk.pages.size()
	var v = ui.open(bk.title)
	if read_aloud:
		speak(("%s. %s. " % [bk.title, bk.by] if p == 0 else "") + bk.pages[p][1])
	var pic = PanelContainer.new()
	pic.add_theme_stylebox_override("panel", ui.sbox(Color(bk.col).lerp(Color.WHITE, 0.45), 20, 6, false))
	pic.custom_minimum_size = Vector2(640, 120)
	pic.add_child(ui.mk_lbl(bk.pages[p][0], 62))
	v.add_child(pic)
	v.add_child(ui.mk_lbl("Page %d of %d" % [p + 1, n] if p > 0 else bk.by, 15, Color("#8a8aa0")))
	var words = ui.mk_lbl(bk.pages[p][1], 25, ui.INK, 640.0)
	words.custom_minimum_size.y = 132
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(words)
	var h = ui.hbox(12)
	v.add_child(h)
	if p > 0:
		h.add_child(ui.mk_btn("◀ Back", Color.WHITE, func(): book_page(bi, p - 1), 20, Vector2(150, 54)))
	else:
		h.add_child(ui.mk_btn("📚 Books", Color.WHITE, func(): book_list(), 20, Vector2(150, 54)))
	h.add_child(ui.mk_btn("🔇 Stop reading" if read_aloud else "🔊 Read to me", ui.PURPLE if read_aloud else Color("#e0c3fc"), func(): _toggle_read(bi, p), 20, Vector2(250, 54)))
	if p < n - 1:
		h.add_child(ui.mk_btn("Next ▶", ui.GREEN, func(): book_page(bi, p + 1), 20, Vector2(150, 54)))
	else:
		h.add_child(ui.mk_btn("The End ⭐", ui.YELLOW, func(): _book_done(bi), 20, Vector2(150, 54)))


func _book_done(bi: int) -> void:
	var id: String = Books.LIST[bi].id
	if not G.save.has("read"):
		G.save["read"] = []
	var first = not G.save.read.has(id)
	if first:
		G.save.read.append(id)
	G.need_add("fun", 15.0)
	G.save_game()
	Snd.sfx("good")
	G.say("⭐ You read a whole new book!" if first else "📖 What a good story!")
	book_list()

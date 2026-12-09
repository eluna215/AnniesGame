extends Node
## The player's profile: a name and a 4-digit secret number. While a profile is open, the
## game save is also kept on the PC that runs the online server (see profiles.gd), so the
## same game can be opened again from another device, another link or a cleared browser.

signal changed

const FILE := "user://profile.cfg"
const SaveFile = preload("res://scripts/core/save_file.gd")
const SAVE_EVERY := 15.0
const WHY := {
	"taken": "That name is taken. Try another one!",
	"wrong": "That name and secret number don't match.",
	"locked": "Too many tries. Wait a few minutes and try again.",
	"full": "No more room for new profiles right now.",
	"bad": "Pick a name (2 letters or more) and a 4-digit secret number.",
	"storage": "The server couldn't save your game. Try again later.",
}

var main
var who := ""          # open profile's name, "" = none
var pin := ""
var busy := false
var msg := ""          # last problem, shown on the profile screen
var dirty := false
var switching := false
var wait := 0.0
var http: HTTPRequest
var _what := ""
var _try := {}
var _auto := false     # the request in flight is the quiet sign-in at start-up
var _edits := 0        # counts changes, to notice one made while a save was on its way
var _sent := 0


func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(_done)
	_remembered.call_deferred()


func available() -> bool:
	return G.online_allowed() and not Net.relay and Net.server_url() != ""


func _base() -> String:
	var u = Net.server_url()
	if u.begins_with("wss://"):
		return "https://" + u.substr(6)
	return "http://" + u.trim_prefix("ws://")


## This device remembers the last profile, so the player is signed in again next time.
func _remembered() -> void:
	if not available() or OS.get_cmdline_user_args().size() > 0 or (main != null and not main._args().is_empty()):
		return
	var cfg = ConfigFile.new()
	var remembered = SaveFile.browser_copy(FILE)
	if (remembered.is_empty() or cfg.parse(remembered.get_string_from_utf8()) != OK) and cfg.load(FILE) != OK:
		return
	var n = str(cfg.get_value("profile", "name", ""))
	var p = str(cfg.get_value("profile", "pin", ""))
	if n != "" and p != "":
		if cfg.get_value("profile", "server", Net.server_url()) != Net.server_url():
			return
		var has_copy = G.local_save_loaded
		if has_copy:
			who = n
			pin = p
			dirty = cfg.get_value("profile", "pending", false)
		_auto = true
		http.timeout = 5.0
		_send("save" if dirty else "load", {"name": n, "pin": p, "save": _pack()} if dirty else {"name": n, "pin": p})


func _remember() -> void:
	if G.no_save:
		return   # test runs never touch what this device remembers
	var cfg = ConfigFile.new()
	if who != "":
		cfg.set_value("profile", "name", who)
		cfg.set_value("profile", "pin", pin)
		cfg.set_value("profile", "pending", dirty)
		cfg.set_value("profile", "server", Net.server_url())
	var contents = cfg.encode_to_text().to_utf8_buffer()
	if SaveFile.replace(FILE, contents) != OK:
		G.say("This device couldn't remember your profile.")
	else:
		SaveFile.remember_in_browser(FILE, contents)


func _pack() -> String:
	return Marshalls.raw_to_base64(var_to_bytes(G.save))


func _send(what: String, body: Dictionary) -> void:
	if busy or not G.online_allowed():
		return
	busy = true
	if what != "save":
		msg = ""
	_what = what
	_try = body
	_sent = _edits
	if http.request(_base() + "/api/" + what, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		_done(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	else:
		changed.emit()


func blocks_play() -> bool:
	return switching or (busy and (_auto or _what != "save"))


## Makes a new profile that starts with the game as it is on this device right now.
func create(n: String, p: String) -> void:
	_send("new", {"name": n, "pin": p, "save": _pack()})


func sign_in(n: String, p: String) -> void:
	_send("load", {"name": n, "pin": p})


func sign_out() -> void:
	if who == "" or switching:
		return
	switching = true
	if busy:
		changed.emit()
	elif dirty:
		push()
	else:
		_finish_sign_out()


func _finish_sign_out() -> void:
	var previous = G.save
	G.save = G.new_save()
	if not G.save_game(false, true):
		G.save = previous
		_failed("This device couldn't switch profiles. Try again.")
		return
	who = ""
	pin = ""
	dirty = false
	switching = false
	_remember()
	G.changed.emit()
	changed.emit()


## Called whenever the game saves.
func mark() -> void:
	_edits += 1
	if who != "" and not dirty:
		dirty = true
		_remember()


func push() -> void:
	if who != "" and not busy:
		wait = 0.0
		_send("save", {"name": who, "pin": pin, "save": _pack()})


func _process(dt: float) -> void:
	if who == "" or not dirty or busy:
		return
	wait += dt
	if wait >= SAVE_EVERY:
		push()


func _done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if not G.online_allowed():
		return
	busy = false
	var auto = _auto
	_auto = false
	http.timeout = 15.0
	var r = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if typeof(r) != TYPE_DICTIONARY:
		_failed("Could not reach the server. Try again!")
		return
	if not r.get("ok", false):
		var reason = str(r.get("why", ""))
		if _what == "save":
			if reason == "wrong":
				who = ""
				pin = ""
				dirty = false
				_remember()
				_failed("Your profile was closed. Your game is still on this device.")
				return
			if reason == "bad":
				_failed("This game is too big to sync. Your progress is saved on this device.")
				return
		_failed(WHY.get(reason, "That didn't work. Try again!"))
		return
	match _what:
		"new":
			who = str(r.get("name", ""))
			pin = str(_try.get("pin", ""))
			dirty = _edits != _sent
			_remember()
			G.say("☁️ Profile %s is ready!" % who)
		"load":
			if main != null and main.scene != "title":
				_failed("Return to the title screen to open a profile.")
				return
			var raw = Marshalls.base64_to_raw(str(r.get("save", "")))
			var data = bytes_to_var(raw) if raw.size() > 0 else null
			var previous = G.save
			if not G.use_save(data):
				_failed("That profile could not be opened.")
				return
			if not G.save_game(false, not auto):
				G.use_save(previous)
				_failed("This device couldn't open your profile. Try again.")
				return
			who = str(r.get("name", ""))
			pin = str(_try.get("pin", ""))
			dirty = false
			_remember()
			if not auto:
				G.say("☁️ Welcome back, %s!" % who)
		"save":
			msg = ""
			if _edits == _sent:
				dirty = false
				_remember()
	if switching:
		if dirty:
			push()
		else:
			_finish_sign_out()
		return
	changed.emit()


func _failed(message: String) -> void:
	var show_toast = switching or (_what == "save" and (main == null or main.scene != "title") and message != msg)
	switching = false
	msg = message
	if show_toast:
		G.say(message)
	changed.emit()


func disconnect_for_offline() -> void:
	var had_profile := who != "" or pin != "" or not _try.is_empty()
	switching = false
	http.cancel_request()
	busy = false
	_auto = false
	_try.clear()
	_what = ""
	who = ""
	pin = ""
	dirty = false
	if had_profile:
		_remember()
	changed.emit()

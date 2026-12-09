extends Node
## The player's profile: a name and a 4-digit secret number. While a profile is open, the
## game save is also kept on the PC that runs the online server (see profiles.gd), so the
## same game can be opened again from another device, another link or a cleared browser.

signal changed

const FILE := "user://profile.cfg"
const SAVE_EVERY := 15.0
const WHY := {
	"taken": "That name is taken. Try another one!",
	"wrong": "That name and secret number don't match.",
	"locked": "Too many tries. Wait a few minutes and try again.",
	"full": "No more room for new profiles right now.",
	"bad": "Pick a name (2 letters or more) and a 4-digit secret number.",
}

var main
var who := ""          # open profile's name, "" = none
var pin := ""
var busy := false
var msg := ""          # last problem, shown on the profile screen
var dirty := false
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
	if cfg.load(FILE) != OK:
		return
	var n = str(cfg.get_value("profile", "name", ""))
	var p = str(cfg.get_value("profile", "pin", ""))
	if n != "" and p != "":
		_auto = true
		_send("load", {"name": n, "pin": p})


func _remember() -> void:
	if G.no_save:
		return   # test runs never touch what this device remembers
	var cfg = ConfigFile.new()
	if who != "":
		cfg.set_value("profile", "name", who)
		cfg.set_value("profile", "pin", pin)
	cfg.save(FILE)


func _pack() -> String:
	return Marshalls.raw_to_base64(var_to_bytes(G.save))


func _send(what: String, body: Dictionary) -> void:
	if busy or not G.online_allowed():
		return
	busy = true
	msg = ""
	_what = what
	_try = body
	_sent = _edits
	if http.request(_base() + "/api/" + what, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		busy = false
		msg = "Could not reach the server."
	changed.emit()


## Makes a new profile that starts with the game as it is on this device right now.
func create(n: String, p: String) -> void:
	_send("new", {"name": n, "pin": p, "save": _pack()})


func sign_in(n: String, p: String) -> void:
	_send("load", {"name": n, "pin": p})


func sign_out() -> void:
	if who != "" and dirty and not busy:
		push()
	var had = who != ""
	who = ""
	pin = ""
	dirty = false
	_remember()
	# the next player on this device starts fresh instead of inheriting this profile's game
	if had and (main == null or main.scene == "title"):
		G.use_save(G.new_save())
		G.save_game()
	changed.emit()


## Close the connection while keeping the current game on this device.
func disconnect_for_offline() -> void:
	http.cancel_request()
	busy = false
	_auto = false
	_try.clear()
	_what = ""
	who = ""
	pin = ""
	dirty = false
	_remember()
	changed.emit()


## Called whenever the game saves.
func mark() -> void:
	_edits += 1
	if who != "":
		dirty = true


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
	var r = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if typeof(r) != TYPE_DICTIONARY:
		if not auto:
			msg = "Could not reach the server. Try again!"
		changed.emit()
		return
	if not r.get("ok", false):
		if _what == "save":
			# the secret number no longer matches (or the profile is gone): stop trying
			if str(r.get("why", "")) == "wrong":
				who = ""
				pin = ""
				G.say("☁️ Your profile was closed. Open it again to keep saving.")
		elif not auto:
			msg = WHY.get(str(r.get("why", "")), "That didn't work. Try again!")
		changed.emit()
		return
	match _what:
		"new":
			who = str(r.get("name", ""))
			pin = str(_try.get("pin", ""))
			dirty = false
			_remember()
			G.say("☁️ Profile %s is ready!" % who)
		"load":
			# never swap the game under a player who is already walking around town
			var at_title = main == null or main.scene == "title"
			if at_title:
				var raw = Marshalls.base64_to_raw(str(r.get("save", "")))
				var data = bytes_to_var(raw) if raw.size() > 0 else null
				if not G.use_save(data):
					msg = "That profile could not be opened."
					changed.emit()
					return
				G.save_game()
			who = str(r.get("name", ""))
			pin = str(_try.get("pin", ""))
			dirty = not at_title
			_remember()
			if not auto:
				G.say("☁️ Welcome back, %s!" % who)
		"save":
			if _edits == _sent:
				dirty = false
	changed.emit()

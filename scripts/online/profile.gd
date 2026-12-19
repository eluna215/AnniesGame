extends Node
## The player's profile: a name and a 4-digit secret number. While a profile is open, the
## game save is also kept on the PC that runs the online server (see profiles.gd), so the
## same game can be opened again from another device, another link or a cleared browser.

signal changed

const FILE := "user://profile.cfg"
const SaveFile = preload("res://scripts/core/save_file.gd")
const SAVE_EVERY := 15.0
const SaveFiles = preload("res://scripts/core/save_files.gd")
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
var _revision := ""
var _base_local := ""
var conflict := {}
var confirmed_at := ""


func sync_status() -> String:
	if who.is_empty():
		return "Device only"
	if not conflict.is_empty():
		return "Compare device and cloud copies"
	if dirty or busy:
		return "Sync pending"
	if confirmed_at.is_empty():
		return "Waiting for the server"
	return "Synced · " + confirmed_at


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
	if busy or not available() or OS.get_cmdline_user_args().size() > 0 or (main != null and not main._args().is_empty()):
		return
	if OS.has_feature("web") and JavaScriptBridge.eval("navigator.onLine ? 'online' : 'offline'") == "offline":
		return
	var cfg := _remembered_login()
	var n = str(cfg.get_value("profile", "name", ""))
	var p = str(cfg.get_value("profile", "pin", ""))
	if n != "" and p != "" and cfg.get_value("profile", "server", Net.server_url()) == Net.server_url():
		_auto = true
		_send("load", {"name": n, "pin": p})


func _remember() -> void:
	if G.no_save:
		return   # test runs never touch what this device remembers
	var cfg = ConfigFile.new()
	if who != "":
		cfg.set_value("profile", "name", who)
		cfg.set_value("profile", "pin", pin)
		cfg.set_value("profile", "revision", _revision)
		cfg.set_value("profile", "base", _base_local)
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
	# The HUD also requests today's goals on its first refresh. Include them
	# in the first upload even if the server replies after that refresh.
	G.ensure_goals()
	_send("new", {"name": n, "pin": p, "save": _pack()})


func sign_in(n: String, p: String) -> void:
	_send("load", {"name": n, "pin": p})


func sign_out() -> void:
	if not conflict.is_empty():
		G.say("Open Save tools to resolve the profile copies first.")
		return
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
	_revision = ""
	confirmed_at = ""
	_base_local = ""
	_remember()
	G.changed.emit()
	changed.emit()


## Called whenever the game saves.
func mark() -> void:
	_edits += 1
	if who != "" and not dirty:
		dirty = true
		_remember()
		changed.emit()


func push() -> void:
	if who != "" and not busy and conflict.is_empty() and _revision.length() == 64:
		wait = 0.0
		_send("save", {"name": who, "pin": pin, "save": _pack(), "revision": _revision})


func _process(dt: float) -> void:
	if busy or not conflict.is_empty() or (who != "" and not dirty):
		return
	wait += dt
	if wait >= SAVE_EVERY:
		wait = 0.0
		if who == "":
			_remembered()
		else:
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
				confirmed_at = ""
				_remember()
				_failed("Your profile was closed. Your game is still on this device.")
				return
			if reason == "conflict":
				switching = false
				_set_conflict(SaveFiles.unpack_progress(r.get("save")), str(r.get("revision", "")))
				changed.emit()
				return
			if reason == "bad":
				_failed("This game is too big to sync. Your progress is saved on this device.")
				return
		_failed(WHY.get(reason, "That didn't work. Try again!"))
		return
	match _what:
		"new":
			if str(r.get("revision", "")).length() != 64:
				msg = "The host needs the current Bloomville build before this device can sync."
				changed.emit()
				return
			who = str(r.get("name", ""))
			pin = str(_try.get("pin", ""))
			_revision = str(r.get("revision", ""))
			_base_local = str(_try.get("save", "")).sha256_text()
			dirty = _pack().sha256_text() != _base_local
			_remember()
			G.say("☁️ Profile %s is ready!" % who)
		"load":
			_open_progress(r, auto)
		"save":
			var revision := str(r.get("revision", ""))
			if revision.length() != 64:
				_failed("The server couldn't confirm this save. Please try again.")
				return
			# Keep the error during a retry. Only a confirmed response clears it.
			msg = ""
			_revision = revision
			_base_local = str(_try.get("save", "")).sha256_text()
			dirty = _edits != _sent
			_remember()
	if who != "" and not dirty and conflict.is_empty() and _revision.length() == 64 and msg == "":
		confirmed_at = Time.get_datetime_string_from_system(false, true).left(16)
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
	conflict = {}
	_revision = ""
	confirmed_at = ""
	_base_local = ""
	if had_profile:
		_remember()
	changed.emit()
func _remembered_login() -> ConfigFile:
	var cfg := ConfigFile.new()
	var bytes = SaveFile.browser_copy(FILE)
	if bytes.is_empty() or cfg.parse(bytes.get_string_from_utf8()) != OK:
		if FileAccess.file_exists(FILE):
			cfg.load(FILE)
	return cfg


func _open_progress(reply: Dictionary, automatic: bool) -> void:
	var name := str(reply.get("name", ""))
	var remote := SaveFiles.unpack_progress(reply.get("save"))
	var server_revision := str(reply.get("revision", ""))
	if remote.is_empty() or server_revision.length() != 64:
		msg = "This profile could not be opened. The host needs the current Bloomville build."
		return
	var local_hash := _pack().sha256_text()
	var remembered := _remembered_login()
	var same_profile: bool = remembered.get_value("profile", "server", Net.server_url()) == Net.server_url() and remembered.get_value("profile", "name", "") == name
	var base := str(remembered.get_value("profile", "base", "")) if same_profile else ""
	var expected := str(remembered.get_value("profile", "revision", "")) if same_profile else ""
	# Older devices recorded pending writes before profiles had revision hashes.
	var legacy_pending: bool = same_profile and base == "" and G.local_save_loaded and remembered.get_value("profile", "pending", false)
	var changed_here := legacy_pending or (base != "" and base != local_hash)
	var at_title: bool = main == null or main.scene == "title"
	if (changed_here and expected != server_revision and local_hash != server_revision) or (not at_title and local_hash != server_revision and not (changed_here and expected == server_revision)):
		who = name
		pin = str(_try.get("pin", ""))
		_revision = expected
		_base_local = base
		_set_conflict(remote, server_revision)
		return
	if not changed_here and local_hash != server_revision and not G.replace_local_progress(remote):
		msg = "The profile couldn't be saved to this device."
		return
	who = name
	pin = str(_try.get("pin", ""))
	_revision = server_revision
	_base_local = base if changed_here and local_hash != server_revision else _pack().sha256_text()
	dirty = changed_here and local_hash != server_revision
	_remember()
	if not automatic:
		G.say("☁️ Welcome back, %s!" % who)


func _set_conflict(remote: Dictionary, revision: String) -> void:
	if remote.is_empty() or revision.length() != 64:
		msg = "The server returned a copy that couldn't be opened. This device's save is still here."
		return
	msg = ""
	conflict = {"remote": remote, "revision": revision, "received_at": Time.get_datetime_string_from_system(false, true).left(16)}
	G.say("Cloud and device progress differ. A grown-up can choose a copy in Save tools.")


func resolve_conflict(keep_device: bool) -> bool:
	if conflict.is_empty() or busy or who == "":
		return false
	if keep_device:
		if not G.keep_recovery(conflict.remote):
			return false
		_revision = conflict.revision
		conflict = {}
		dirty = true
		push()
	else:
		if not G.replace_local_progress(conflict.remote):
			return false
		_revision = conflict.revision
		_base_local = _pack().sha256_text()
		confirmed_at = conflict.get("received_at", "")
		conflict = {}
		dirty = false
		_remember()
	changed.emit()
	return true

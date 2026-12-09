extends RefCounted
## Player profiles, kept on the PC that runs the online server (only used with --relay).
## A profile is a name and a 4-digit secret number. Its game save is stored as a file in
## the server/profiles folder, so it survives a new link, a new iPad or cleared browser data.
## The secret number is stored scrambled (hashed), never as typed.

const MAX_PROFILES := 50
const MAX_SAVE := 380000     # letters of base64 text
const LOCK_AFTER := 5        # wrong secret numbers before the profile is locked for a while
const LOCK_SECONDS := 300
const SaveFile = preload("res://scripts/core/save_file.gd")

var folder := ""
var made := []               # times of recent "new profile" requests


func _init(dir: String) -> void:
	folder = dir
	DirAccess.make_dir_recursive_absolute(folder)


## Names are 2 to 12 capital letters. Anything else is thrown away.
static func clean_name(s) -> String:
	var out = ""
	if typeof(s) == TYPE_STRING:
		for ch in s.to_upper():
			if "ABCDEFGHIJKLMNOPQRSTUVWXYZ".contains(ch):
				out += ch
	return out.substr(0, 12)


static func clean_pin(s) -> String:
	if typeof(s) != TYPE_STRING or s.length() != 4 or not s.is_valid_int() or s.begins_with("-") or s.begins_with("+"):
		return ""
	return s


static func _clean_save(s) -> String:
	if typeof(s) != TYPE_STRING or s.length() > MAX_SAVE:
		return ""
	for ch in s:
		if not "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=".contains(ch):
			return ""
	return s


func _path(n: String) -> String:
	return folder.path_join("p_" + n.to_lower() + ".json")


func _hash(n: String, salt: String, pin: String) -> String:
	return (n + ":" + salt + ":" + pin).sha256_text()


func _read(n: String) -> Dictionary:
	if not FileAccess.file_exists(_path(n)):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(_path(n)))
	return d if typeof(d) == TYPE_DICTIONARY else {}


func _write(n: String, d: Dictionary) -> bool:
	return SaveFile.replace(_path(n), JSON.stringify(d).to_utf8_buffer()) == OK


func count() -> int:
	var n = 0
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".json"):
			n += 1
	return n


## Checks the name and secret number. Returns the profile, or {} with `why` filled in.
func _open(n: String, pin: String, why: Array) -> Dictionary:
	var d = _read(n)
	if n.length() < 2 or pin == "" or d.is_empty():
		why.append("wrong")
		return {}
	var now = Time.get_unix_time_from_system()
	if float(d.get("lock", 0)) > now:
		why.append("locked")
		return {}
	if _hash(n, str(d.get("salt", "")), pin) != str(d.get("hash", "")):
		d["fails"] = int(d.get("fails", 0)) + 1
		if d.fails >= LOCK_AFTER:
			d["fails"] = 0
			d["lock"] = now + LOCK_SECONDS
		_write(n, d)
		why.append("wrong")
		return {}
	if int(d.get("fails", 0)) != 0:
		d["fails"] = 0
		_write(n, d)
	return d


## what = "new" | "load" | "save". Returns the reply to send back.
func handle(what: String, body) -> Dictionary:
	if typeof(body) != TYPE_DICTIONARY:
		return {"ok": false, "why": "bad"}
	var n = clean_name(body.get("name"))
	var pin = clean_pin(body.get("pin"))
	var why = []
	match what:
		"new":
			var sv = _clean_save(body.get("save"))
			if n.length() < 2 or pin == "" or sv == "":
				return {"ok": false, "why": "bad"}
			if FileAccess.file_exists(_path(n)):
				return {"ok": false, "why": "taken"}
			# not too many profiles, and not too many new ones in one hour
			var now = Time.get_unix_time_from_system()
			made = made.filter(func(t): return now - t < 3600.0)
			if count() >= MAX_PROFILES or made.size() >= 20:
				return {"ok": false, "why": "full"}
			var salt = "%08x%08x" % [randi(), randi()]
			if not _write(n, {"name": n, "salt": salt, "hash": _hash(n, salt, pin), "save": sv, "fails": 0, "lock": 0, "saved": now}):
				return {"ok": false, "why": "storage"}
			made.append(now)
			print("profiles: new profile made (%d in all)" % count())
			return {"ok": true, "name": n, "revision": sv.sha256_text()}
		"load":
			var d = _open(n, pin, why)
			if d.is_empty():
				return {"ok": false, "why": why[0]}
			var current := str(d.get("save", ""))
			return {"ok": true, "name": n, "save": current, "revision": current.sha256_text()}
		"save":
			var sv = _clean_save(body.get("save"))
			if sv == "":
				return {"ok": false, "why": "bad"}
			var d = _open(n, pin, why)
			if d.is_empty():
				return {"ok": false, "why": why[0]}
			var current := str(d.get("save", ""))
			var revision := current.sha256_text()
			if sv == current:
				return {"ok": true, "name": n, "revision": revision}
			if body.get("revision") != revision:
				return {"ok": false, "why": "conflict", "save": current, "revision": revision}
			d["save"] = sv
			d["saved"] = Time.get_unix_time_from_system()
			if not _write(n, d):
				return {"ok": false, "why": "storage"}
			return {"ok": true, "name": n, "revision": sv.sha256_text()}
	return {"ok": false, "why": "bad"}

extends RefCounted
## Atomic local writes, a browser mirror, and portable backups without credentials.

const WEB_PRIMARY := "bloomville.save.v1"
const WEB_RECOVERY := "bloomville.recovery.v1"
const STAMP := "_bloomville_local_written"
const MAX_BYTES := 3 * 1024 * 1024
const MAX_LOCAL_BYTES := 64 * 1024 * 1024
const MAX_BACKUP_BYTES := 4 * 1024 * 1024 + 1024
const FORMAT := "Bloomville save"


static func read_game(path: String, browser_key := "") -> Dictionary:
	var file_data = read_variant(path)
	var data: Dictionary = file_data if _has_roster(file_data) else {}
	if browser_key != "" and OS.has_feature("web"):
		var packed = JavaScriptBridge.eval("try { localStorage.getItem(%s) } catch (_) { null }" % JSON.stringify(browser_key))
		if typeof(packed) == TYPE_STRING and packed.length() <= MAX_BACKUP_BYTES:
			var mirrored = bytes_to_var(Marshalls.base64_to_raw(packed))
			if _has_roster(mirrored) and (data.is_empty() or _stamp(mirrored) >= _stamp(data)):
				data = mirrored
	data.erase(STAMP)
	return data


static func _stamp(data: Dictionary) -> int:
	var stamp = data.get(STAMP)
	return stamp if typeof(stamp) == TYPE_INT else 0


static func write_game(path: String, save: Dictionary, browser_key := "") -> bool:
	var record := save.duplicate()
	record[STAMP] = int(Time.get_unix_time_from_system() * 1000000)
	var payload := var_to_bytes(record)
	if payload.size() + 4 > MAX_LOCAL_BYTES:
		return false
	var stored := write_bytes(path, _with_length(payload))
	if browser_key != "" and OS.has_feature("web"):
		var mirrored := false
		if payload.size() <= MAX_BYTES:
			var packed := Marshalls.raw_to_base64(payload)
			mirrored = JavaScriptBridge.eval("try { localStorage.setItem(%s, %s); 'saved' } catch (_) { '' }"
				% [JSON.stringify(browser_key), JSON.stringify(packed)]) == "saved"
		if not mirrored and stored == OK:
			JavaScriptBridge.eval("try { localStorage.removeItem(%s) } catch (_) {}" % JSON.stringify(browser_key))
		return mirrored or stored == OK
	return stored == OK


static func _with_length(payload: PackedByteArray) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0, payload.size())
	bytes.append_array(payload)
	return bytes


static func read_variant(path: String):
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 4 or file.get_length() > MAX_LOCAL_BYTES:
		return null
	return file.get_var(false)


static func write_bytes(path: String, bytes: PackedByteArray) -> Error:
	var temporary := "%s.tmp-%d-%d" % [path, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(bytes)
	file.flush()
	var err := file.get_error()
	file.close()
	if err == OK:
		err = DirAccess.rename_absolute(temporary, path)
	if err != OK:
		DirAccess.remove_absolute(temporary)
	return err


static func export_backup(save: Dictionary) -> PackedByteArray:
	var raw := var_to_bytes(save)
	if raw.size() > MAX_BYTES:
		return PackedByteArray()
	var packed := Marshalls.raw_to_base64(raw)
	return JSON.stringify({"format": FORMAT, "version": 1, "payload": packed, "checksum": packed.sha256_text()}).to_utf8_buffer()


static func import_backup(text: String) -> Dictionary:
	if text.to_utf8_buffer().size() > MAX_BACKUP_BYTES:
		return {}
	var envelope = JSON.parse_string(text)
	if typeof(envelope) != TYPE_DICTIONARY or envelope.get("format") != FORMAT or envelope.get("version") != 1:
		return {}
	var payload = envelope.get("payload")
	if typeof(payload) != TYPE_STRING or payload.sha256_text() != envelope.get("checksum"):
		return {}
	return unpack_progress(payload)


static func unpack_progress(payload) -> Dictionary:
	if typeof(payload) != TYPE_STRING or payload.is_empty() or payload.length() > MAX_BACKUP_BYTES:
		return {}
	var raw := Marshalls.base64_to_raw(payload)
	if raw.is_empty() or raw.size() > MAX_BYTES:
		return {}
	var save = bytes_to_var(raw)
	return save if valid_progress(save) else {}


static func _has_roster(data) -> bool:
	return typeof(data) == TYPE_DICTIONARY and typeof(data.get("chars")) == TYPE_ARRAY


static func valid_progress(data) -> bool:
	if not _has_roster(data) or data.chars.size() > G.MAX_CHARS:
		return false
	var defaults := G.new_save()
	for key in ["active", "coins", "day", "cityLevel", "jobs", "activePet", "clock"]:
		var value = data.get(key, defaults[key])
		if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(value):
			return false
	for key in ["owned", "furn", "homes", "gifts"]:
		if typeof(data.get(key, {})) != TYPE_DICTIONARY:
			return false
	var home = data.get("home", defaults.home)
	if typeof(home) != TYPE_DICTIONARY or not G.HOMES.has(home.get("type")) or typeof(home.get("items")) != TYPE_ARRAY:
		return false
	if not _color(home.get("wall")) or not _color(home.get("floor")):
		return false
	for item in home.items:
		if (typeof(item) != TYPE_DICTIONARY or not G.FURN.has(item.get("id"))
			or typeof(item.get("x")) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(item.x)):
			return false
	for character in data.chars:
		if typeof(character) != TYPE_DICTIONARY or typeof(character.get("name")) != TYPE_STRING:
			return false
		for key in ["skin", "hairColor", "topColor", "bottomColor", "shoes"]:
			if not _color(character.get(key)):
				return false
		for key in G.OPT:
			if character.has(key) and typeof(character[key]) != TYPE_STRING:
				return false
		if not character.has_all(["hair", "eyes", "mouth", "top", "bottom"]):
			return false
	var pets = data.get("pets", [])
	if typeof(pets) != TYPE_ARRAY:
		return false
	for pet in pets:
		if (typeof(pet) != TYPE_DICTIONARY or not G.PET_TYPES.has(pet.get("type"))
			or not _color(pet.get("color")) or typeof(pet.get("name")) != TYPE_STRING):
			return false
	return true


static func _color(value) -> bool:
	return typeof(value) == TYPE_STRING and Color.html_is_valid(value)

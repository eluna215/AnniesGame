extends RefCounted


## Write beside the destination so replacing it is a single rename on the same volume.
static func replace(path: String, bytes: PackedByteArray) -> Error:
	var staging = "%s.%d.tmp" % [path, OS.get_process_id()]
	var file = FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(bytes)
	file.flush()
	var error = file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(staging, path)
	if error != OK:
		DirAccess.remove_absolute(staging)
	return error


## IndexedDB saves are asynchronous. Keep a synchronous copy for quick reloads.
static func remember_in_browser(path: String, bytes: PackedByteArray, discard_stale_copy := true) -> bool:
	if not OS.has_feature("web"):
		return true
	var key = JSON.stringify("bloomville:" + path)
	var value = JSON.stringify(Marshalls.raw_to_base64(bytes))
	return JavaScriptBridge.eval("""
		(() => {
			try { localStorage.setItem(%s, %s); return 'saved'; }
			catch {
				if (%s) { try { localStorage.removeItem(%s); } catch {} }
				return '';
			}
		})()
	""" % [key, value, JSON.stringify(discard_stale_copy), key]) == "saved"


static func browser_copy(path: String) -> PackedByteArray:
	if not OS.has_feature("web"):
		return PackedByteArray()
	var key = JSON.stringify("bloomville:" + path)
	var value = JavaScriptBridge.eval("(() => { try { return localStorage.getItem(%s); } catch { return null; } })()" % key)
	return Marshalls.base64_to_raw(value) if value is String else PackedByteArray()

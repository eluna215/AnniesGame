extends Node
## Grown-up file backup, local recovery, and profile conflict resolution.

const SaveFiles = preload("res://scripts/core/save_files.gd")
const BACKUP_NAME := "Bloomville.bloomville"
var ui
var home: Callable
var web_picker
var web_reader
var web_change
var web_cancel
var web_loaded
var web_error


func _init(game_ui) -> void:
	ui = game_ui


func screen(back: Callable, notice := "") -> void:
	home = back
	var body = ui.open("Save tools", false, Vector2(490, 380), "save_tools")
	var status = ui.mk_lbl("", 16, ui.INK, 455.0)
	body.add_child(status)
	var update_status := func():
		var who := "Profile: " + Prof.who + "   ·   " if Prof.who != "" else ""
		status.text = G.local_status() + "\n" + who + Prof.sync_status()
	update_status.call()
	Prof.changed.connect(update_status)
	status.tree_exiting.connect(func(): Prof.changed.disconnect(update_status))
	body.add_child(ui.mk_lbl("A backup contains game progress. Device settings and profile sign-in stay on this device.", 17, ui.INK, 460.0))
	if notice != "":
		body.add_child(ui.mk_lbl(notice, 17, ui.INK, 460.0))
	body.add_child(ui.mk_btn("Save a backup", ui.GREEN, _export_backup, 18))
	body.add_child(ui.mk_btn("Restore a backup", ui.BLUE, _choose_file, 18))
	var previous := G.recovery_progress()
	var recovery: Button = ui.mk_btn("Restore previous progress", Color.WHITE, func(): _preview_restore(previous), 18)
	recovery.disabled = previous.is_empty()
	body.add_child(recovery)
	if not Prof.conflict.is_empty():
		body.add_child(ui.mk_btn("Compare device and cloud copies", ui.YELLOW, _compare_copies, 18))
	if OS.has_feature("web"):
		var controlled: bool = JavaScriptBridge.eval("window.bloomvilleOfflineReady ? 'ready' : ''") == "ready"
		var hint := "Play offline by reopening this same link in this browser." if controlled else "Open Bloomville online first and let the Web build finish loading before playing offline."
		body.add_child(ui.mk_lbl(hint, 16, ui.INK, 460.0))
		if JavaScriptBridge.eval("window.bloomvilleUpdateReady ? 'ready' : ''") == "ready":
			body.add_child(ui.mk_btn("Save & update", ui.YELLOW, func():
				JavaScriptBridge.get_interface("window").bloomvilleApplyUpdate(), 17))
	body.add_child(ui.mk_btn("Back to settings", Color.WHITE, back, 18))


func _export_backup() -> void:
	var bytes := SaveFiles.export_backup(G.save)
	if bytes.is_empty():
		screen(home, "This save is too large for a backup file.")
		return
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, BACKUP_NAME, "application/json")
		screen(home, "Check your browser's downloads for the backup.")
	else:
		var dialog := _dialog(FileDialog.FILE_MODE_SAVE_FILE)
		dialog.current_file = BACKUP_NAME
		dialog.file_selected.connect(func(path: String):
			var result := SaveFiles.write_bytes(path, bytes)
			dialog.queue_free()
			screen(home, "Backup saved." if result == OK else "Could not write the backup file."))
		dialog.popup_centered(Vector2i(780, 450))


func _choose_file() -> void:
	if OS.has_feature("web"):
		_choose_web_file()
	else:
		var dialog := _dialog(FileDialog.FILE_MODE_OPEN_FILE)
		dialog.file_selected.connect(func(path: String):
			dialog.queue_free()
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null or file.get_length() > SaveFiles.MAX_BACKUP_BYTES:
				screen(home, "This backup could not be read.")
			else:
				_read_backup(file.get_as_text()))
		dialog.popup_centered(Vector2i(780, 450))


func _dialog(mode: FileDialog.FileMode) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray(["*.bloomville ; Bloomville backups"])
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	return dialog


func _choose_web_file() -> void:
	if web_picker != null:
		return
	var doc = JavaScriptBridge.get_interface("document")
	web_picker = doc.createElement("input")
	web_picker.type = "file"
	web_picker.accept = ".bloomville,application/json"
	web_picker.style.display = "none"
	web_change = JavaScriptBridge.create_callback(_web_selected)
	web_cancel = JavaScriptBridge.create_callback(func(_arguments): _clear_web_file.call_deferred())
	web_picker.addEventListener("change", web_change)
	web_picker.addEventListener("cancel", web_cancel)
	doc.body.appendChild(web_picker)
	web_picker.click()


func _web_selected(_arguments: Array) -> void:
	if web_picker.files.length == 0:
		_clear_web_file.call_deferred()
		return
	var file = web_picker.files.item(0)
	if file.size > SaveFiles.MAX_BACKUP_BYTES:
		_finish_web_file.call_deferred("")
		return
	web_reader = JavaScriptBridge.create_object("FileReader")
	web_loaded = JavaScriptBridge.create_callback(func(_args): _finish_web_file.call_deferred(str(web_reader.result)))
	web_error = JavaScriptBridge.create_callback(func(_args): _finish_web_file.call_deferred(""))
	web_reader.addEventListener("load", web_loaded)
	web_reader.addEventListener("error", web_error)
	web_reader.readAsText(file)


func _clear_web_file() -> void:
	if web_picker != null:
		web_picker.remove()
	web_picker = null
	web_reader = null
	web_change = null
	web_cancel = null
	web_loaded = null
	web_error = null


func _finish_web_file(text: String) -> void:
	_clear_web_file()
	if ui._screen == "save_tools":
		_read_backup(text)


func _read_backup(text: String) -> void:
	var progress := SaveFiles.import_backup(text)
	if progress.is_empty():
		screen(home, "This file is incomplete or is not a supported Bloomville backup.")
	else:
		_preview_restore(progress)


func _preview_restore(progress: Dictionary) -> void:
	var body = ui.open("Restore progress?", false, Vector2.ZERO, "save_restore")
	body.add_child(ui.mk_lbl(_summary(progress), 18, ui.INK, 440.0))
	body.add_child(ui.mk_lbl("This will replace progress on this device. The current copy will be available under Restore previous progress.", 17, ui.INK, 440.0))
	if Prof.who != "":
		body.add_child(ui.mk_lbl("Restoring also signs this device out of the cloud profile.", 16, ui.INK, 440.0))
	body.add_child(ui.mk_btn("Restore this copy", ui.GREEN, func():
		if G.replace_local_progress(progress):
			Prof.disconnect_for_offline()
			_to_title("Progress restored.")
		else:
			screen(home, "The restore could not be saved. Your current progress is still here."), 18))
	body.add_child(ui.mk_btn("Cancel restore", Color.WHITE, func(): screen(home), 18))


func _compare_copies() -> void:
	if Prof.conflict.is_empty():
		screen(home)
		return
	var body = ui.open("Choose a profile copy", false, Vector2.ZERO, "save_conflict")
	body.add_child(ui.mk_lbl("On this device · " + _summary(G.save), 17, ui.INK, 470.0))
	body.add_child(ui.mk_lbl("In the cloud · " + _summary(Prof.conflict.remote), 17, ui.INK, 470.0))
	body.add_child(ui.mk_lbl("Choose the progress to keep. The other copy will be available under Restore previous progress.", 17, ui.INK, 470.0))
	body.add_child(ui.mk_btn("Keep device and sync", ui.GREEN, func(): _confirm_choice(true), 18))
	body.add_child(ui.mk_btn("Use cloud copy", ui.BLUE, func(): _confirm_choice(false), 18))
	body.add_child(ui.mk_btn("Decide later", Color.WHITE, func(): screen(home), 18))


func _confirm_choice(keep_device: bool) -> void:
	var title := "Replace the cloud copy?" if keep_device else "Replace the progress on this device?"
	var body = ui.open(title, false, Vector2.ZERO, "save_conflict_confirm")
	body.add_child(ui.mk_btn("Confirm copy", ui.GREEN, func():
		if not Prof.resolve_conflict(keep_device):
			screen(home, "The copies could not be updated. Both are still available.")
		elif keep_device:
			screen(home, "Saved the other copy for recovery. The device copy is syncing.")
		else:
			_to_title("The cloud copy is now on this device."), 18))
	body.add_child(ui.mk_btn("Cancel choice", Color.WHITE, _compare_copies, 18))


func _summary(progress: Dictionary) -> String:
	var names := PackedStringArray()
	for character in progress.chars:
		names.append(str(character.get("name", "")).left(24))
	return "%s · day %d · %d coins" % [", ".join(names) if not names.is_empty() else "Fresh game", progress.get("day", 1), progress.get("coins", 60)]


func _to_title(message: String) -> void:
	ui.close()
	ui.main.go("title")
	ui.title_screen()
	G.say(message)

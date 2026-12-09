extends "res://scripts/tests/test_base.gd"

const SaveFiles = preload("res://scripts/core/save_files.gd")


func run(_arg: String) -> void:
	_demo_save()
	var old_path := G.save_path
	G.save_path = "user://flow_backup_%s.dat" % Time.get_ticks_usec()
	G.no_save = false
	var fixture := G.save.duplicate(true)
	fixture["unknown_progress"] = ["keep this"]
	fixture.pets[0]["fetch_rounds"] = 2
	var bytes := SaveFiles.export_backup(fixture)
	_check("backup round-trips game progress and keeps unknown fields", SaveFiles.import_backup(bytes.get_string_from_utf8()) == fixture)
	var envelope = JSON.parse_string(bytes.get_string_from_utf8())
	envelope.checksum = "invalid"
	_check("a corrupt backup is refused before it can replace a save", SaveFiles.import_backup(JSON.stringify(envelope)).is_empty())
	var bad := fixture.duplicate()
	bad.home = {"items": ["broken"]}
	_check("a backup with incompatible saved data is refused", SaveFiles.import_backup(SaveFiles.export_backup(bad).get_string_from_utf8()).is_empty())
	G.save.coins = 740
	G.save_game()
	G.load_game()
	_check("the atomic local save reopens with its previous contents", G.save.coins == 740)
	var previous_device: Dictionary = G.device_settings.duplicate()
	main.ui.settings.screen(main.ui.menus.title_screen)
	await _wait(0.1)
	await _click("Save tools")
	var tools = main.ui.settings.save_tools
	tools._read_backup(bytes.get_string_from_utf8())
	await _wait(0.1)
	await _click("Cancel restore")
	_check("cancel keeps the current save and creates no recovery copy", G.save.coins == 740 and G.recovery_progress().is_empty())
	tools._read_backup(bytes.get_string_from_utf8())
	await _wait(0.1)
	await _click("Restore this copy")
	G.load_game()
	_check("confirmed restore persists the backup and leaves device settings intact", G.save.coins == fixture.coins
		and G.save.pets[0].fetch_rounds == 2 and G.save.unknown_progress == fixture.unknown_progress and G.device_settings == previous_device)
	tools.screen(main.ui.menus.title_screen)
	await _wait(0.1)
	await _click("Restore previous progress")
	await _click("Restore this copy")
	G.load_game()
	_check("the previous device save is recoverable and the recovered copy survives reopening", G.save.coins == 740
		and G.recovery_progress().coins == fixture.coins)
	G.no_save = true
	for path in [G.save_path, G.save_path + ".recovery"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	G.save_path = old_path
	_demo_save()

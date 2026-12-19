extends "res://scripts/tests/test_base.gd"
## Speed test: how much work each frame takes in a few busy places. Run with  -- --perf
## It prints, for each place, the time the game's own code spends per frame (script) and
## what it asks the graphics chip to draw (draw calls and shapes). A browser on a tablet
## is several times slower than a PC, so these numbers should stay small.

const SECONDS := 4.0


func run(arg: String) -> void:
	_demo_save()
	# no waiting for the screen: each frame then takes exactly as long as its work
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _wait(1.0)
	if arg == "--perf=street":
		await _street()
		print("FLOW DONE")
		main.quit_game()
		return
	await _measure("title screen")
	main.start_city()
	await _wait(1.0)
	await _measure("street, standing still")
	G.move = 1
	await _measure("street, walking")
	G.move = 0
	if main._args().has("--perf=parts"):
		var c = main.city
		for part in ["sky", "far", "bld", "lights", "acts", "over"]:
			c.get(part).visible = false
			await _measure("street without " + part)
			c.get(part).visible = true
	main.city.px = G.place("dance").x
	G.save.clock = 22.0 * 60.0
	await _wait(0.5)
	await _measure("street at night")
	main.start_game("sums")
	await _wait(0.5)
	await _measure("a mini game")
	print("FLOW DONE")
	main.quit_game()


## Compare the same facades across builds without traffic drifting through the shot.
## The last leg restores the actors and normal scrolling for a moving sample.
func _street() -> void:
	main.start_city()
	main.set_process(false)
	var city = main.city
	city.acts.hide()
	for sample in [["house1", 12], ["bakery", 12], ["library", 22]]:
		G.save.clock = sample[1] * 60.0
		main.ui.refresh()
		city.px = G.place(sample[0]).x
		city.set_process(true)
		await _wait(0.5)
		city.set_process(false)
		var label: String = sample[0] + (" night" if sample[1] == 22 else " day")
		print("STREET view ", sample[0])
		await _wait(0.7)
		await _measure(label)
	city.acts.show()
	G.save.clock = 12.0 * 60.0
	main.ui.refresh()
	city.set_process(true)
	await _wait(0.5)
	G.move = 1
	await _measure("Library walk")
	G.move = 0
	main.set_process(true)


func _measure(what: String) -> void:
	var script := []
	var calls := []
	var shapes := []
	var frame := []
	var last = Time.get_ticks_usec()
	var end = last + int(SECONDS * 1000000.0)
	while Time.get_ticks_usec() < end:
		await get_tree().process_frame
		var now = Time.get_ticks_usec()
		frame.append((now - last) / 1000.0)
		last = now
		script.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		shapes.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	frame.sort()
	print("PERF %-24s frame %6.2f ms (slowest 5%% %6.2f)   script %6.2f ms   draw calls %5d   shapes %7d" % [what + ":",
		_avg(frame), frame[int(frame.size() * 0.95)], _avg(script), int(_avg(calls)), int(_avg(shapes))])


func _avg(a: Array) -> float:
	var s = 0.0
	for v in a:
		s += v
	return s / max(1, a.size())

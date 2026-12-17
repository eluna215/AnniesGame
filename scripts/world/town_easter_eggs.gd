extends Node2D
## Replayable discoveries on the Library, Park and Beach streets.

const Art = preload("res://scripts/draw/art.gd")
const Canvas = preload("res://scripts/draw/canvas.gd")
const StickerArt = preload("res://scripts/draw/town_stickers.gd")
const SHOW_DURATION := 5.0
const BENCH_WAIT := 2.5
const PARADE_DURATION := 5.4
const CRAB_DURATION := 2.1
const SHELL_X := [42.0, 94.0, 146.0]
const SHELL_NOTES := [523.25, 659.25, 783.99]
const SHELL_COLORS := [Color("#e584a6"), Color("#e3a04c"), Color("#4db2ad")]

var return_slot: Vector2
var bench: Vector2
var beach: Vector2
var _window: Vector2
var _library_art: Node2D
var _duck_art: Node2D
var _beach_art: Node2D

var going_to_bench := false
var sitting := false
var _bench_wait := 0.0
var show_age := -1.0
var parade_age := -1.0
var crab_age := -1.0
var played_shells: Array[int] = []
var _reduced := false


func _ready() -> void:
	var library := G.place("library")
	var window: Dictionary = Art.place_windows(library).back()
	_library_art = _canvas(Vector2(library.x, G.GY), _draw_library)
	_window = Vector2(window.x + window.w * 0.5, window.y + window.h * 0.5) - _library_art.position
	return_slot = _library_art.position + Vector2(56, -39)
	bench = Vector2(G.place("park").x - 65.0, G.GY - 49.0)
	_duck_art = _canvas(Vector2(G.place("park").x, G.GY + 23), _draw_parade)
	beach = Vector2(G.place("beach").x, G.GY + 10)
	_beach_art = _canvas(beach, _draw_beach)
	_beach_art.visible = G.save.cityLevel >= 3


func _canvas(at: Vector2, draw: Callable) -> Node2D:
	var node := Canvas.new()
	node.position = at
	node.fn = draw
	add_child(node)
	return node


func bench_hit(point: Vector2) -> bool:
	return Rect2(bench - Vector2(51, 26), Vector2(100, 62)).has_point(point)


func leave_bench() -> void:
	going_to_bench = false
	sitting = false
	_bench_wait = 0.0


func reset() -> void:
	leave_bench()
	show_age = -1.0
	parade_age = -1.0
	crab_age = -1.0
	played_shells.clear()
	_library_art.queue_redraw()
	_duck_art.queue_redraw()
	_beach_art.queue_redraw()


func tap(point: Vector2) -> bool:
	if Rect2(return_slot - Vector2(23, 23), Vector2(46, 46)).has_point(point):
		if not G.is_night():
			G.say("The library shadow show starts at 8 PM.")
		elif show_age < 0.0:
			show_age = 0.0
			_announce_discovery("shadow_show", "The library shadow show is starting.")
			Snd.sfx("shadow_show")
			_library_art.queue_redraw()
		return true
	if G.save.cityLevel >= 3:
		for i in SHELL_X.size():
			if point.distance_squared_to(beach + Vector2(SHELL_X[i], 0)) < 24.0 * 24.0:
				_play_shell(i)
				return true
	return false


func _play_shell(index: int) -> void:
	if crab_age >= 0.0:
		return
	Snd.instrument_note(SHELL_NOTES[index], 0.24, "sine", 0.19)
	if index not in played_shells:
		played_shells.append(index)
	if played_shells.size() == SHELL_X.size():
		crab_age = 0.0
		Snd.sfx("shell_song")
		_announce_discovery("shell_song", "The hermit crab heard your song!")
	_beach_art.queue_redraw()


func _announce_discovery(id: String, replay_message: String) -> void:
	if G.collect_town_sticker(id):
		G.say("New scrapbook sticker: %s" % G.TOWN_STICKERS[id].name)
	else:
		G.say(replay_message)


func set_reduced_motion(reduced: bool) -> void:
	if _reduced != reduced:
		_reduced = reduced
		_library_art.queue_redraw()
		_duck_art.queue_redraw()
		_beach_art.queue_redraw()


func tick(dt: float, player_x: float, can_interact: bool) -> void:
	_beach_art.visible = G.save.cityLevel >= 3
	if not can_interact:
		leave_bench()
	elif going_to_bench and absf(player_x - bench.x) < 7.0:
		going_to_bench = false
		sitting = true
		_bench_wait = BENCH_WAIT
	if sitting and _bench_wait > 0.0:
		_bench_wait = maxf(0.0, _bench_wait - dt)
		if _bench_wait == 0.0 and parade_age < 0.0:
			parade_age = 0.0
			Snd.sfx("duck_parade")
			_announce_discovery("duck_parade", "A duck parade!")
	show_age = _advance(_library_art, show_age, dt, SHOW_DURATION)
	parade_age = _advance(_duck_art, parade_age, dt, PARADE_DURATION)
	var song_playing := crab_age >= 0.0
	crab_age = _advance(_beach_art, crab_age, dt, CRAB_DURATION)
	if song_playing and crab_age < 0.0:
		played_shells.clear()


func _advance(node: Node2D, age: float, dt: float, duration: float) -> float:
	if age < 0.0:
		return age
	var next := age + dt
	if not _reduced or age == 0.0 or next >= duration:
		node.queue_redraw()
	return next if next < duration else -1.0


func _draw_library(ci: CanvasItem) -> void:
	var slot := return_slot - _library_art.position
	Art.rr(ci, slot.x - 19, slot.y - 17, 38, 34, 6, Color("#633b5f"))
	Art.rr(ci, slot.x - 16, slot.y - 15, 32, 28, 5, Color("#9f6384"))
	Art.rr(ci, slot.x - 11, slot.y - 7, 22, 6, 3, Color("#4b314a"))
	Art.rr(ci, slot.x - 4, slot.y, 14, 11, 2, Color("#ffe4b4"))
	Art.line(ci, slot.x - 1, slot.y + 4, slot.x + 6, slot.y + 4, Color("#9474a6"), 1.5)
	if show_age < 0.0:
		return
	var x := _window.x
	var y := _window.y
	Art.rr(ci, x - 34, y - 33, 68, 66, 9, Color("#483753"))
	Art.rr(ci, x - 30, y - 29, 60, 58, 7, Color("#ffd481"))
	Art.ell(ci, x, y + 21, 29, 5, Color("#eba957"))
	var phase := 2.2 if _reduced else show_age
	var entrance := smoothstep(0.0, 1.1, phase) * (1.0 - smoothstep(4.0, SHOW_DURATION, phase))
	var bunny := Vector2(x - 18 + entrance * 10.0, y + 22 - entrance * 20.0)
	var bird := Vector2(x + 20 - entrance * 7.0, y + 22 - entrance * 19.0)
	if not _reduced:
		bunny.y += sin(phase * 6.0) * 3.0 * entrance
		bird.y += sin(phase * 7.4 + 1.0) * 3.0 * entrance
	StickerArt.draw_puppets(ci, bunny, bird, y + 27)
	Art.star(ci, x + 13, y - 17, 4.5, Color("#fff1be"))
	Art.rr(ci, x - 31, y + 25, 62, 5, 2, Color("#774c6b"))


func _draw_parade(ci: CanvasItem) -> void:
	if parade_age < 0.0:
		return
	for i in 5:
		var x := 105.0 - i * 29.0 if _reduced else -180.0 + parade_age * 90.0 - i * 29.0
		if x < -185.0 or x > 182.0:
			continue
		var size := 1.25 if i == 0 else 0.85
		var alpha := clampf((185.0 - absf(x)) / 24.0, 0.0, 1.0)
		var step := 0.0 if _reduced else sin(parade_age * 18.0 - i * 1.8)
		var y := -absf(step) * 2.8
		ci.draw_set_transform(Vector2(x, y), 0.0, Vector2.ONE * size)
		StickerArt.draw_duck(ci, step, alpha)
	ci.draw_set_transform(Vector2.ZERO)


func _draw_beach(ci: CanvasItem) -> void:
	for i in SHELL_X.size():
		var x: float = SHELL_X[i]
		var color: Color = SHELL_COLORS[i]
		if i in played_shells:
			Art.ell(ci, x, 2, 21, 15, Color("#fff3be"))
		Art.ell(ci, x, 8, 16, 4, Color(0.43, 0.28, 0.23, 0.20))
		Art.ell(ci, x, -1, 15, 12, color.darkened(0.19))
		Art.ell(ci, x, -3, 14, 10, color)
		for rib in [-8, 0, 8]:
			Art.line(ci, x + rib, -9, x + rib * 0.35, 6, color.lightened(0.5), 2)
		Art.rr(ci, x - 6, 4, 12, 5, 2, color.darkened(0.15))
	if crab_age < 0.0:
		return
	var pop := 1.0 if _reduced else smoothstep(0.0, 0.25, crab_age) * (1.0 - smoothstep(1.6, CRAB_DURATION, crab_age))
	var x: float = SHELL_X[1]
	var y := -7.0 - 28.0 * pop
	Art.ell(ci, x, -9, 22, 5, Color("#c59669"))
	StickerArt.draw_hermit_crab(ci, Vector2(x, y))

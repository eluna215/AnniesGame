extends Node2D
## A short, input-free reveal for gifts from townspeople.

const Art = preload("res://scripts/draw/art.gd")
const DURATION := 1.85
const OPEN_AT := 0.45
const SETTLED_AT := 1.08
const FADE_AT := 1.48
const RIBBON := Color("#ffdc8b")
const WRAP := Color("#a94d73")

var coins: int
var giver_name: String
var age := 0.0
var _start: Vector2
var _end: Vector2
var _reduced := false


func play(origin: Vector2, amount: int, giver: String, reduced: bool) -> void:
	coins = amount
	giver_name = giver
	_reduced = reduced
	var viewport_size := get_viewport_rect().size
	_start = (origin - Vector2(0, 83)).clamp(Vector2(78, 145), viewport_size - Vector2(78, 75))
	var side := 1.0 if origin.x < viewport_size.x * 0.52 else -1.0
	_end = (_start + Vector2(side * 102, -114)).clamp(Vector2(108, 162), viewport_size - Vector2(108, 120))
	if _reduced:
		Snd.sfx("coin")
	queue_redraw()


func _process(dt: float) -> void:
	var previous := age
	age += dt
	if age >= DURATION:
		queue_free()
		return
	if not _reduced:
		if previous < OPEN_AT and age >= OPEN_AT:
			Snd.sfx("coin")
		if previous < SETTLED_AT or age >= FADE_AT:
			queue_redraw()


func _draw() -> void:
	var motion := clampf(age / OPEN_AT, 0.0, 1.0)
	var center := _end if _reduced else _start.lerp(_end, 1.0 - pow(1.0 - motion, 3.0))
	var opened := 1.0 if _reduced else smoothstep(OPEN_AT, OPEN_AT + 0.24, age)
	var opacity := 1.0 if _reduced else 1.0 - smoothstep(FADE_AT, DURATION, age)
	var sway := 0.0 if _reduced else sin(motion * PI) * 0.10
	var box_scale := 1.0 if _reduced else lerpf(0.70, 1.0, smoothstep(0.0, 1.0, motion))
	draw_set_transform(center, sway, Vector2.ONE * box_scale)
	Art.rr(self, -29, -12, 58, 41, 10, Color(WRAP.darkened(0.32), opacity))
	Art.rr(self, -27, -14, 54, 38, 9, Color(WRAP, opacity))
	Art.rr(self, -6, -13, 12, 36, 3, Color(RIBBON, opacity))
	var lid_offset := Vector2(-opened * 12.0, -opened * 31.0)
	draw_set_transform(center + lid_offset, sway - 0.24 * opened, Vector2.ONE * box_scale)
	Art.rr(self, -32, -23, 64, 15, 6, Color("#cf7494", opacity))
	Art.rr(self, -6, -23, 12, 15, 3, Color(RIBBON, opacity))
	Art.ell(self, -6, -27, 10, 5, Color(RIBBON, opacity))
	Art.ell(self, 6, -27, 10, 5, Color(RIBBON, opacity))
	draw_set_transform(Vector2.ZERO)
	if opened > 0.0:
		_draw_sparkles(center, opacity)
	var reward := 1.0 if _reduced else smoothstep(OPEN_AT + 0.10, OPEN_AT + 0.36, age)
	if reward > 0.0:
		_draw_reward(center + Vector2(0, lerpf(65.0, 52.0, reward)), opacity * reward)


func _draw_sparkles(center: Vector2, opacity: float) -> void:
	var travel := 0.55 if _reduced else clampf((age - OPEN_AT) / 0.63, 0.0, 1.0)
	var alpha := opacity if _reduced else opacity * (1.0 - smoothstep(0.56, 1.0, travel))
	var colors := [Color("#ffcf67"), Color("#b3ebcf"), Color("#f7bbd5")]
	for i in 6:
		var dir := Vector2.from_angle(PI * (1.03 + 0.18 * i))
		var outward := 1.0 - (1.0 - travel) * (1.0 - travel)
		var point := center + dir * (23.0 + outward * (48.0 + (i % 2) * 12.0))
		var tint := Color(colors[i % colors.size()], alpha)
		Art.star(self, point.x, point.y, 8.0 - travel * 2.5, tint, 4)


func _draw_reward(at: Vector2, opacity: float) -> void:
	var caption := "From %s" % giver_name
	var width := maxf(132.0, Art.txt_w(caption, 15) + 24.0)
	Art.rr(self, at.x - width * 0.5, at.y - 11, width, 59, 18, Color(0.14, 0.12, 0.22, opacity * 0.24))
	Art.rr(self, at.x - width * 0.5, at.y - 14, width, 59, 18, Color("#fff7e7", opacity))
	Art.circ(self, at.x - 18, at.y + 3, 10, Color("#eeb443", opacity))
	Art.star(self, at.x - 18, at.y + 3, 5.5, Color("#fff0a8", opacity))
	Art.txt(self, "+%d" % coins, at.x + 13, at.y + 3, 23, Color("#45314b", opacity))
	Art.txt(self, caption, at.x, at.y + 28, 15, Color("#63536a", opacity))

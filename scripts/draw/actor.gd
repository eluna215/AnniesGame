extends Node2D
## A character, pet or car standing in the world. Only redraws when its pose changes.

const Art = preload("res://scripts/draw/art.gd")

var kind := "char"   # char | pet | car
var data := {}
var walk := 0.0
var face := 1.0
var hat := ""
var size := 1.0
var seated := false:
	set(value):
		if value != seated:
			seated = value
			queue_redraw()
var asleep := false:
	set(value):
		if asleep != value:
			asleep = value
			queue_redraw()


## The walk is shown in 16 steps per stride: smooth enough to look like walking, and about a
## third of the redrawing of moving the legs on every frame (drawing people is the slow part).
const STEP := TAU / 16.0


func pose(w: float, f: float) -> void:
	w = roundf(w / STEP) * STEP
	if w != walk or f != face:
		walk = w
		face = f
		queue_redraw()


func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	if data.is_empty():
		return
	var base = Transform2D(Vector2(size * face, 0), Vector2(0, size), Vector2.ZERO)
	match kind:
		"char":
			Art.draw_char(self, data, base, {"walk": walk, "hat": hat, "seated": seated})
		"pet":
			Art.draw_pet(self, data, base, {"walk": walk, "asleep": asleep})
		"car":
			Art.draw_car(self, data, base)

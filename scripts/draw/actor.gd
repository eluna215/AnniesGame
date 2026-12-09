extends Node2D
## A character, pet or car standing in the world. Only redraws when its pose changes.

const Characters = preload("res://scripts/draw/characters.gd")
const Pets = preload("res://scripts/draw/pets.gd")
const Vehicles = preload("res://scripts/draw/vehicles.gd")

var kind := "char"   # char | pet | car
var data := {}
var walk := 0.0
var face := 1.0
var hat := ""
var size := 1.0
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
			Characters.draw_char(self, data, base, {"walk": walk, "hat": hat})
		"pet":
			Pets.draw_pet(self, data, base, {"walk": walk, "asleep": asleep})
		"car":
			Vehicles.draw_car(self, data, base)

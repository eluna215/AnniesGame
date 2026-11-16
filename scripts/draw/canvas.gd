extends Node2D
## A Node2D that draws with whatever function it is given.

var fn: Callable


func _draw() -> void:
	if fn.is_valid():
		fn.call(self)

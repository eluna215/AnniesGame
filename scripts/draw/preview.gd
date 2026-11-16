extends Control
## A Control that draws with whatever function it is given (used for menu pictures).

var fn: Callable


func _draw() -> void:
	if fn.is_valid():
		fn.call(self)

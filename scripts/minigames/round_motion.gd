extends RefCounted
## Short, local drawing effects. No game state, random rolls or network events.
const Art = preload("res://scripts/draw/art.gd")
const LIMIT := 12
var active: Array[Dictionary] = []


func play(kind: StringName, at: Vector2, tint := Color.WHITE, duration := 0.4) -> void:
	if G.reduced_motion():
		return
	if active.size() >= LIMIT:
		active.pop_front()
	active.append({"kind": kind, "at": at, "tint": tint, "progress": 0.0, "duration": duration})


func tick(dt: float) -> void:
	if active.is_empty():
		return
	if G.reduced_motion():
		active.clear()
		return
	for i in range(active.size()-1, -1, -1):
		var cue := active[i]
		cue.progress += dt / cue.duration
		if cue.progress >= 1.0:
			active.remove_at(i)


func draw(ci: CanvasItem) -> void:
	for cue in active:
		var p: Vector2 = cue.at
		var k: float = cue.progress
		var c := Color(cue.tint, 1.0-k*k)
		match cue.kind:
			&"pop":
				_ribbons(ci, p, k, c)
			&"rain", &"splash":
				_drops(ci, p, k, c, cue.kind == &"rain")
			&"steam":
				for i in range(-1, 2):
					var x := p.x + i*(12.0+19.0*k) + 5.0*sin(k*TAU+i)
					Art.circ(ci, x, p.y-k*(61-abs(i)*21), 11+13*k, Color(c, c.a*0.7))
			&"ink":
				ci.draw_arc(p, 7+25*(1.0-(1.0-k)*(1.0-k)), 0, TAU, 24, c, 3.5-k*2, true)
			&"note":
				var a := p + Vector2(sin(k*PI)*11, -k*66)
				Art.ell(ci, a.x, a.y, 8, 6, c)
				ci.draw_line(a+Vector2(6,0), a+Vector2(6,-22), c, 4, true)
				ci.draw_line(a+Vector2(6,-21), a+Vector2(14,-15), c, 4, true)


func _ribbons(ci: CanvasItem, p: Vector2, k: float, c: Color) -> void:
	var radius := 27.0 + 60*k*(2-k)
	for i in 9:
		var dir := Vector2.from_angle(i*TAU/9.0)
		var at := p + dir*(radius-11*(i%3)) + Vector2(0, 54*k*k)
		var tip := dir.rotated(k*8+i)*8
		var mid := at + tip.orthogonal()*sin(k*TAU+i)*0.62
		var tint := c.lightened(0.33) if i%2 else c
		ci.draw_line(at-tip, mid, tint, 5, true)
		ci.draw_line(mid, at+tip, tint, 5, true)


func _drops(ci: CanvasItem, p: Vector2, k: float, c: Color, rain: bool) -> void:
	for i in range(-3, 4):
		var height := 1.0 - 0.12*absf(i)
		var at := p + Vector2(i*(8+17*k), 91*k*k - 152*k*height)
		if rain:
			at = p + Vector2(i*11-20*k, (i%2)*8 + 85*k*k)
		Art.ell(ci, at.x, at.y, 4, 6, c)
		Art.circ(ci, at.x-1, at.y-2, 1.6, Color(Color.WHITE, c.a))


## Only the artwork folds. The original rectangular touch target stays put.
static func flip(ci: CanvasItem, rect: Dictionary, face: float, settle := 1.0) -> void:
	var pivot := Vector2(rect.x+rect.w*0.5, rect.y+rect.h*0.5)
	var stretch := Vector2(maxf(0.025, absf(cos(PI*face))), 1.0+sin(PI*face)*0.055)*settle
	ci.draw_set_transform(pivot-pivot*stretch, 0, stretch)

extends RefCounted
## Shared assembly drawing. A component is always centered on its fitting point.
const A = preload("res://scripts/draw/art.gd")
const Data = preload("res://scripts/world/adventure_data.gd")
const INK := Color("#303956")
const STEEL := Color("#899bb1")
const ICE := Color("#c6edf1")
const GOLD := Color("#ffcb50")
const PARTS := [Vector2(-26,-161),Vector2(-9,-80),Vector2(189,-90),Vector2(-145,-47),Vector2(145,-47)]
const COMPLETE := 31
const PART_NAMES := ["roof","door","headlight","wheel","wheel"]


static func decal(ci: CanvasItem, style: int) -> void:
	match style:
		0: A.rr(ci,-31,-5,62,10,5,Color(1,1,1,0.45))
		1:
			for i in 3:
				var x := i*23-27
				A.polyf(ci,[x-12,18,x+4,-18,x+19,-18,x+3,18],Color.WHITE if i!=1 else INK)
		2:
			A.star(ci,0,0,24,Color.WHITE)
			A.star(ci,0,0,16,GOLD)
			for x in [-35,35]: A.star(ci,x,0,9,Color.WHITE,4)
		3:
			for i in 6:
				var p := Vector2.from_angle(i*TAU/6)*15
				ci.draw_circle(p,10,Color.WHITE)
			A.circ(ci,0,0,11,GOLD)


static func part(ci: CanvasItem, base: Transform2D, n: int, color: Color, style: int, spin := 0.0) -> void:
	ci.draw_set_transform_matrix(base)
	var deep := color.darkened(0.33)
	match n:
		0:
			A.rr(ci,-126,-62,252,123,54,deep)
			A.rr(ci,-124,-62,248,115,52,color)
			A.rr(ci,-86,-59,169,6,3,color.lightened(0.52))
			for x in [-109,5]:
				A.rr(ci,x,-44,104,86,31,INK)
				A.rr(ci,x+5,-38,94,76,27,Color("#71bfd9"))
				A.rr(ci,x+6,-38,92,60,25,ICE)
				A.polyf(ci,[x+13,13,x+49,-35,x+68,-35,x+26,20],Color(1,1,1,0.55))
				A.polyf(ci,[x+35,20,x+77,-35,x+84,-32,x+42,20],Color(1,1,1,0.55))
			A.rr(ci,-130,32,260,24,10,color)
		1:
			A.rr(ci,-78,-46,156,94,17,deep)
			A.rr(ci,-75,-44,150,87,15,color)
			A.rr(ci,-61,-34,27,9,4,deep)
			A.rr(ci,-61,-35,25,5,2,Color.WHITE)
			decal(ci,style)
		2:
			A.rr(ci,-25,-20,50,40,16,deep)
			A.rr(ci,-21,-17,44,31,12,Color("#fff2ac"))
			A.circ(ci,7,-2,12,Color.WHITE)
			A.circ(ci,-12,-1,6,GOLD)
		_:
			ci.draw_set_transform_matrix(base*Transform2D(spin,Vector2.ZERO))
			A.circ(ci,0,0,47,Color("#222638"))
			A.circ(ci,0,0,40,INK)
			A.circ(ci,0,0,32,Color("#e9f6fb"))
			A.circ(ci,0,0,27,STEEL)
			for j in 5:
				var tip := Vector2.from_angle(j*TAU/5)*19
				ci.draw_line(Vector2.ZERO,tip,Color.WHITE,8,true)
				ci.draw_circle(tip,4,Color.WHITE)
			A.circ(ci,0,0,12,deep)
			A.circ(ci,0,0,8,GOLD)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func car(ci: CanvasItem, base: Transform2D, color: Color, style: int, mask := COMPLETE, spin := 0.0) -> void:
	ci.draw_set_transform_matrix(base)
	var deep := color.darkened(0.32)
	A.ell(ci,0,0,226,13,Color(0.12,0.11,0.24,0.22))
	A.rr(ci,-213,-87,428,67,27,INK)
	A.rr(ci,-228,-128,448,98,34,deep)
	A.rr(ci,-227,-129,448,86,34,color)
	A.rr(ci,-196,-125,380,9,4,color.lightened(.53))
	A.rr(ci,-234,-62,44,19,9,STEEL)
	A.rr(ci,190,-62,42,19,9,STEEL)
	A.rr(ci,-229,-98,25,24,8,Color("#b53b4b"))
	A.rr(ci,-228,-97,19,10,4,Color("#ff9b6a"))
	for x in [-145,145]:
		A.circ(ci,x,-47,54,deep)
		A.circ(ci,x,-47,51,INK)
	for i in PARTS.size():
		var local := base*Transform2D(0,PARTS[i])
		if mask & (1<<i):
			part(ci,local,i,color,style,spin)
		else:
			ci.draw_set_transform_matrix(local)
			if i < 3:
				var w: int = [226,143,47][i]
				A.rr(ci,-w/2,-39 if i!=2 else -20,w,78 if i!=2 else 40,17,INK)
			ci.draw_arc(Vector2.ZERO,17 if i==2 else 27,0,TAU,24,ICE,3,true)
			A.line(ci,-9,0,9,0,ICE,4)
			A.line(ci,0,-9,0,9,ICE,4)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func town(ci: CanvasItem, at: Transform2D, spin: float) -> void:
	var data: Dictionary = G.save.adventures
	car(ci,at.scaled_local(Vector2.ONE*0.29),Data.PAINT[data.paint],data.decal,COMPLETE,spin)

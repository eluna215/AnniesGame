extends RefCounted
## Shared pictures for the pantry shelves, the cookbook and restaurant orders.
const Art = preload("res://scripts/draw/art.gd")
const Market = preload("res://scripts/ui/grocery_floor.gd")
const STOCK := ["apple","carrot","milk","bread","rice","cheese"]
const CREAM := Color("#fff4d5")
const BERRY := Color("#ee485e")
const WOOD := Color("#985334")
const LEAF := Color("#339561")
const GOLD := Color("#ffc341")
const DRINKS := {"juice":"#ff9427","sunrise":"#ff653c","lemonade":"#ff90a0","shake":"#ffe17b","smoothie":"#e85386"}


static func dish(ci: CanvasItem, recipe: Dictionary, p: Vector2, scale: float) -> void:
	if recipe.has("art"):
		draw(ci,recipe.art,p,scale)
	else:
		Art.txt(ci,recipe.pic,p.x,p.y,roundi(63*scale),Art.DARK)


static func draw(ci: CanvasItem, id: String, p: Vector2, scale := 1.0) -> void:
	var stock := STOCK.find(id)
	if stock >= 0:
		Market.food(ci,stock,p,scale)
		return
	ci.draw_set_transform_matrix(Art.xf(p.x,p.y,scale))
	if DRINKS.has(id):
		var color := Color(DRINKS[id])
		Art.line(ci,4,0,13,-35,Color("#368f88"),6)
		Art.line(ci,11,-33,24,-33,Color("#368f88"),6)
		Art.polyf(ci,[-25,-21,25,-21,18,31,-18,31],Color("#82c4ce"))
		Art.polyf(ci,[-21,-19,21,-19,15,26,-15,26],color)
		Art.ell(ci,0,-18,24,6,color.lightened(0.45))
		Art.rr(ci,-16,-8,5,24,2,Color(1,1,1,0.65))
		Art.circ(ci,-20,-21,12,BERRY if id in ["smoothie","lemonade"] else GOLD)
		Art.ell(ci,-18,-33,8,4,LEAF)
	else:
		match id:
			"strawberry":
				Art.polyf(ci,[-26,-10,26,-10,18,15,0,32,-18,15],BERRY)
				for x in [-11,11]: Art.circ(ci,x,-9,16,BERRY)
				for x in [-12,0,12]: Art.ell(ci,x,-23,10,6,LEAF)
				for n in 3:
					Art.ell(ci,(n-1)*14,-4,2,4,CREAM)
					Art.ell(ci,(n-1)*9,10,2,3,CREAM)
			"banana","split":
				ci.draw_arc(Vector2(-2,-18),34,0.13,2.87,32,WOOD,17,true)
				ci.draw_arc(Vector2(-2,-20),34,0.13,2.87,32,GOLD,15,true)
				if id == "split":
					for n in 3: Art.circ(ci,(n-1)*21,-3,14,[BERRY,CREAM,WOOD][n])
					Art.circ(ci,0,-19,6,BERRY)
			"orange","tomato","lemon","baked":
				var tint := GOLD if id == "lemon" else Color("#ff932c") if id == "orange" else Color("#d9583f")
				Art.ell(ci,0,3,29,21 if id == "lemon" else 27,tint.darkened(0.16))
				Art.ell(ci,0,0,29,21 if id == "lemon" else 27,tint)
				Art.ell(ci,-14,-8,5,8,tint.lightened(0.5))
				Art.ell(ci,6,-23,13,5,LEAF)
				if id == "baked":
					Art.rr(ci,-20,-23,40,11,5,CREAM)
					Art.rr(ci,-4,-35,8,20,4,WOOD)
					Art.ell(ci,0,24,36,7,Color("#eec054"))
			"batter","fruit","salad":
				Art.ell(ci,0,5,34,25,Color("#3a99a5"))
				Art.ell(ci,0,-5,34,14,CREAM)
				if id == "batter":
					Art.line(ci,7,-4,22,-32,WOOD,6)
					Art.ell(ci,0,-5,26,8,Color("#ffdf8f"))
				else:
					for n in 6:
						var colors := [BERRY,LEAF,CREAM] if id=="salad" else [GOLD,BERRY,Color("#f58539")]
						Art.circ(ci,-22+(n%3)*19+(n/3)*6,-6-(n/3)*14,10,colors[n%3])
				Art.rr(ci,-35,0,70,8,4,Color("#80cdd6"))
				Art.heart(ci,0,16,0.48,CREAM)
			"potato","spud":
				Art.ell(ci,0,4,33,24,WOOD)
				Art.ell(ci,-2,1,32,23,Color("#ce8955"))
				for n in 5: Art.circ(ci,-21+n*10,4+sin(n*5.0)*10,3,WOOD)
				if id == "spud":
					Art.ell(ci,0,-8,31,15,CREAM)
					for n in 4:
						Art.rr(ci,-26+13*n,-11,14,18+n%2*9,7,GOLD)
						Art.circ(ci,-20+12*n,-10+n%2*6,3,LEAF)
			"sandwich","toast":
				Art.rr(ci,-34,4,68,22,8,WOOD)
				Art.rr(ci,-31,6,62,16,7,Color("#f3b65e"))
				if id == "toast":
					for n in 3:
						Art.circ(ci,(n-1)*19,-5,13,BERRY)
						Art.ell(ci,(n-1)*19,-15,7,4,LEAF)
				else:
					Art.polyf(ci,[-36,0,36,0,17,15,-4,5,-22,14],GOLD)
					Art.rr(ci,-34,-21,68,22,7,WOOD)
					Art.rr(ci,-31,-18,62,16,6,Color("#ffd693"))
			"cake":
				Art.rr(ci,-33,-16,66,44,10,WOOD)
				Art.rr(ci,-33,3,66,8,4,CREAM)
				Art.rr(ci,-34,-20,68,17,8,Color("#ff99b0"))
				for n in 3: Art.circ(ci,(n-1)*19,-22,8,BERRY)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

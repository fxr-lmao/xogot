extends RefCounted
const CREAM := Color("fff4ce")
const MINT := Color("5ff6d4")
const GOLD := Color("ffca46")
const BLOCK := {
	"plank":["ffbc6a","c87342","95422d"],
	"turf":["99e85f","bf7646","864b3a"],
	"brick":["ccdfed","7294ac","486381"]
}

static func _poly(ui,c: Vector2,r: float,points: Array,col: String) -> void:
	var vertices := PackedVector2Array()
	for i in range(0,points.size(),2):
		vertices.append(c+Vector2(points[i],points[i+1])*r)
	ui.draw_colored_polygon(vertices,Color(col))

static func item(ui,c: Vector2,r: float,id: String) -> void:
	var pack = ui.factory.account.bag
	var ore: int = pack.MINERALS.find(id)
	if ore>=0:
		ui._gem(c,r,ore)
		return
	if id in BLOCK:
		var colors: Array = BLOCK[id]
		_poly(ui,c,r,[0,-1,0.93,-0.54,0,-0.06,-0.93,-0.54],colors[0])
		_poly(ui,c,r,[-0.93,-0.54,0,-0.06,0,1,-0.93,0.5],colors[1])
		_poly(ui,c,r,[0.93,-0.54,0,-0.06,0,1,0.93,0.5],colors[2])
		if id=="turf":
			_poly(ui,c,r,[-0.93,-0.54,0,-0.06,0,0.31,-0.93,-0.13],"5cbd5c")
			_poly(ui,c,r,[0.93,-0.54,0,-0.06,0,0.31,0.93,-0.13],"39915d")
		else:
			ui._line(c,[Vector2(-0.925,0)*r,Vector2(0,0.47)*r,Vector2(0.925,0)*r],Color("1829408e"),r*0.084)
		return
	match id:
		"pick":
			ui._pick(c,r,Color(pack.METAL[pack.tool]))
		"hand":
			for i in range(4):
				var x := r*(i*0.31-0.39)
				ui.draw_line(c+Vector2(x,r*0.25),c+Vector2(x,-r*(0.96-absf(i-1)*0.16)),CREAM,r*0.24,true)
			ui.draw_circle(c+Vector2(0.075,0.23)*r,0.58*r,CREAM,true,-1,true)
			ui.draw_line(c+Vector2(0,0.51)*r,c-Vector2(0.84,0.14)*r,CREAM,0.31*r,true)
		"remove":
			ui.draw_line(c+Vector2(-0.63,0.92)*r,c+Vector2(0.4,-0.54)*r,GOLD,r*0.31,true)
			_poly(ui,c,r,[-0.3,-1,0.91,-0.16,0.57,0.36,-0.64,-0.46],"ffc6b4")
			_poly(ui,c,r,[0.6,-0.37,0.91,-0.16,0.57,0.36,0.26,0.15],"f2756c")
		"log":
			ui.draw_line(c+Vector2(-0.45,0.49)*r,c+Vector2(0.48,-0.48)*r,Color("a45435"),1.06*r,true)
			ui.draw_circle(c+Vector2(0.48,-0.48)*r,r*0.53,Color("a45435"),true,-1,true)
			ui.draw_line(c+Vector2(-0.64,0.25)*r,c+Vector2(0.3,-0.71)*r,Color("dc8f4e"),r*0.17,true)
			for i in range(4):
				ui.draw_circle(c+Vector2(-0.45,0.49)*r,r*(0.53-i*0.14),Color("fbc36a" if i%2==0 else "b6693e"),true,-1,true)
		"stone":
			_poly(ui,c,r,[-1,0.46,-0.72,-0.53,0,-0.88,0.75,-0.45,1,0.51,0.23,0.87,-0.72,0.78],"8296b4")
			_poly(ui,c,r,[-0.72,-0.53,0,-0.88,0.75,-0.45,0.11,-0.07],"c9deec")
			_poly(ui,c,r,[0.75,-0.45,1,0.51,0.23,0.87,0.11,-0.07],"5e708e")
		"potato","potato_seed","carrot","carrot_seed":
			if id.begins_with("potato"):
				_poly(ui,c,r,[-0.9,0.14,-0.63,-0.67,0.44,-0.82,1,-0.35,0.89,0.53,0.27,0.82,-0.63,0.7],"e7ab59")
				for d in [-1,1]:
					ui.draw_circle(c+Vector2(d*0.4,-0.19*d)*r,0.12*r,Color("935439"))
			else:
				_poly(ui,c,r,[-0.76,0.96,-0.23,-0.57,0.39,-0.64,0.74,-0.12,0.54,0.35],"ff852e")
				_poly(ui,c,r,[0.31,-0.39,0.24,-1,0.52,-0.96,0.59,-0.69,0.91,-0.8,1,-0.54,0.64,-0.3],"6fe967")
			if id.ends_with("_seed"):
				ui.draw_circle(c+Vector2(0.63,0.63)*r,0.42*r,Color("153b38"))
				_poly(ui,c+Vector2(0.63,0.63)*r,r,[-0.19,0.22,-0.27,-0.12,0.25,-0.27,0.13,0.14],"aeff89")
		"cherry","cherry_pit":
			for d in [-1,1]:
				ui.draw_line(c+Vector2(d*0.43,0.25)*r,c+Vector2(0.13,-0.84)*r,MINT,0.1*r,true)
				ui.draw_circle(c+Vector2(d*0.43,0.34)*r,0.47*r,Color("ff5566"),true,-1,true)
				ui.draw_circle(c+Vector2(d*0.43-0.12,0.21)*r,0.12*r,CREAM,true,-1,true)
			_poly(ui,c,r,[0.04,-0.76,0.46,-1,0.98,-0.61,0.53,-0.46],"82dc68")
			if id=="cherry_pit":
				_poly(ui,c,r,[0,-0.77,-0.66,-1.02,-1,-0.36,-0.36,-0.28],"b2f97f")
		"sapling":
			ui.draw_line(c+Vector2.DOWN*r,c+Vector2.UP*r*0.5,Color("de9057"),r*0.29,true)
			for i in range(3):
				_poly(ui,c+Vector2.DOWN*r*(0.56-i*0.47),r*(1.0-i*0.18),[-0.93,0,0,-1.06,0.93,0],["369164","56cb75","acf376"][i])
		"seed":
			ui.draw_circle(c+Vector2.DOWN*r*0.5,r*0.47,Color("f5ae64"),true,-1,true)
			ui.draw_line(c+Vector2.DOWN*r*0.46,c-Vector2(0,0.42)*r,MINT,r*0.13,true)
			_poly(ui,c,r,[0,0,-0.7,-0.08,-1,-0.78,-0.28,-0.61],"99d655")
			_poly(ui,c,r,[0,-0.14,0.18,-0.84,0.89,-1,0.69,-0.39],"52ef9c")
		"wheat":
			ui.draw_line(c+Vector2.DOWN*r,c-Vector2.DOWN*r*0.65,Color("ff9e29"),r*0.15,true)
			for d in [-1,1]:
				for i in range(3):
					_poly(ui,c+Vector2.DOWN*r*(0.49-i*0.46),r,[0,0.10,d*0.48,-0.16,d*0.61,-0.59,d*0.14,-0.35],"ffe77c" if d<0 else "ffb633")
			_poly(ui,c,r,[0,-0.33,-0.2,-0.76,0,-1.16,0.2,-0.76],"fff1a1")
		"lamp":
			ui.draw_rect(Rect2(c-Vector2(0.55,0.42)*r,Vector2(1.1,1.16)*r),MINT)
			_poly(ui,c,r,[-0.85,-0.42,0,-1.1,0.85,-0.42],"ff955b")
			ui.draw_line(c+Vector2(-0.7,0.77)*r,c+Vector2(0.7,0.77)*r,GOLD,0.24*r,true)
			ui.draw_circle(c+Vector2.UP*0.07*r,r*0.28,CREAM,true,-1,true)
		"mill":
			_poly(ui,c,r,[-0.55,1,-0.32,-0.37,0.32,-0.37,0.55,1],"eb9465")
			c.y -= r*0.16
			for i in range(4):
				var d := Vector2.UP.rotated(PI*0.5*i+0.61)
				ui.draw_line(c,c+d*r*1.04,CREAM,r*0.26,true)
			ui.draw_circle(c,r*0.29,Color("c06dff"),true,-1,true)

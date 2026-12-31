@tool
extends Node3D

const S = preload("res://world/shapes.gd")
const M = preload("res://tycoon/machines.gd")
const INK := "254057"
const MILK := "fffbee"
const LEMON := "ffc434"
const AQUA := "18b5b3"
const RED := "f04f30"
const GRASS := "6db85a"
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 4201
	_airfield()
	_apron()
	_ore_lift()
	_edge()
	S.batch(self)
	var sky := S.joint(self, Vector3.ZERO, "Skyline")
	_sky(sky)
	S.batch(sky, false)

func _airfield() -> void:
	# One uninterrupted floor avoids seams when landing or resizing.
	S.solid(self, Vector3(0,-0.64,0), Vector3(36,1.28,40), GRASS)
	S.box(self, Vector3(0,-1.56,0), Vector3(35.9,1.66,39.9), "b57d59")
	S.box(self, Vector3(0,-2.86,0), Vector3(34.6,1.7,38.6), "685b65")
	for x in range(-15, 17, 5):
		for z in range(-17, 20, 6):
			S.shape(self, "cliff", Vector3(x,-6.6,z), Vector3(8,rng.randf_range(4,10),8),"535771")
	# Asphalt, border paint, threshold bars, dashed center stripe.
	S.box(self, Vector3(0,-0.038,0), Vector3(5.8,0.087,39.95), "4d5d70")
	for side in [-1,1]:
		S.box(self, Vector3(2.69*side,0.009,0), Vector3(0.085,0.005,39.8),MILK)
		for i in range(-9,10):
			S.box(self, Vector3(2.89*side,0.01,i*2.07), Vector3(0.15,0.012,0.78),LEMON)
		for i in range(1,6):
			for z in [-17.4,17.4]:
				S.box(self,Vector3(i*0.445*side,0.01,z),Vector3(0.256,0.01,2.85),MILK)
		for z in [5.6,6.4,-11.6,-10.8]:
			S.box(self,Vector3(0.425*side,0.012,z),Vector3(0.99,0.008,0.205),LEMON,Vector3(0,-side*27,0))
	for z in [-14,-8,-5,-2,1,3.5,8.3,11.65,14.6]:
		S.box(self,Vector3(0,0.011,z),Vector3(0.128,0.007,1.27),MILK)
	for z in [-14,0,14]:
		for side in [-1,1]:
			S.box(self,Vector3(9*side,-0.045,z),Vector3(12,0.096,2.2),"efdca7")
			for i in range(3):
				S.box(self,Vector3((3.6+i)*side,0.008,z),Vector3(0.48,0.012,1.5),MILK)
	for i in range(320):
		var x: float = rng.randf_range(3.18,17.5) * (-1 if rng.randf() < 0.5 else 1)
		var z := rng.randf_range(-19.5,19.5)
		if absf(z) < 1.2 or absf(absf(z)-14) < 1.3:
			continue
		var tint: String = ["84c95d","60aa6b","94d768"][i%3]
		S.shape(self, "hex", Vector3(x,0.007,z), Vector3(rng.randf_range(0.18,0.68),0.01,rng.randf_range(0.15,0.65)), tint)
		if i%4 == 0 and absf(x)>13.2:
			for side in [-1,1]:
				S.box(self,Vector3(x+side*0.06,0.085,z),Vector3(0.064,0.22,0.045),"42996b",Vector3(0,0,-side*25))
			S.shape(self,"rock",Vector3(x,0.22,z),Vector3.ONE*0.131, MILK if i%8 else LEMON)

func _edge() -> void:
	for side in [-1,1]:
		for i in range(10):
			var z := -18.0 + 4*i
			var x: float = 17.68 * side
			S.solid(self, Vector3(x,0.41,z), Vector3(0.25,0.82,3.99))
			S.box(self, Vector3(x,0.65,z), Vector3(0.14,0.13,4),MILK)
			S.box(self, Vector3(x,0.35,z), Vector3(0.12,0.085,4),MILK)
			S.box(self, Vector3(x,0.405,z-2.0), Vector3(0.21,0.81,0.21),INK)
			S.box(self, Vector3(x,0.848,z-2.0), Vector3(0.22,0.12,0.22),LEMON)
		for i in range(34):
			if i%3 != 0:
				continue
			var x: float = (i-16.5)
			S.box(self, Vector3(x,0.19,side*19.7),Vector3(0.17,0.38,0.17),INK)
			S.box(self, Vector3(x,0.4,side*19.7),Vector3(0.19,0.1,0.19),LEMON)
		for i in range(7):
			var base := Vector3(side*rng.randf_range(14.1,16.4),0,-16.5 + i*5.35)
			if side<0 and absf(base.z-3.45)<3.0:
				base.z = 7.12
			_pine(self,base,rng.randf_range(0.7,1.32))
			S.solid(self,base+Vector3.UP*1.28, Vector3(0.43,2.56,0.43))
		for z in [-18,18]:
			for i in range(3):
				var base := Vector3(side*(7.5+2.5*i),0,z+rng.randf_range(-0.65,0.65))
				_pine(self,base,rng.randf_range(0.64,1.1))
				S.solid(self,base+Vector3.UP*1.32,Vector3(0.4,2.64,0.4))
		for i in range(13):
			var x: float = side*rng.randf_range(13.5,16.5)
			var z := rng.randf_range(-19.0,19.0)
			var w := rng.randf_range(0.36,1.2)
			if side<0 and absf(z-3.45)<2.3:
				continue
			S.shape(self,"rock",Vector3(x,0.18*w,z),Vector3(1.35,0.95,1.14)*w,"90a696",Vector3(0,i*34,0))
			S.solid(self,Vector3(x,0.268*w,z),Vector3(0.93,0.534,0.83)*w)
	for base in [Vector3(8.4,0,6.2), Vector3(-8.4,0,6.2), Vector3(9.1,0,-5.2), Vector3(-9.1,0,-5.2)]:
		S.box(self,base+Vector3.UP*0.036,Vector3(0.44,0.072,0.44), INK)
		S.shape(self,"pine",base+Vector3.UP*0.295,Vector3(0.38,0.51,0.38),RED)
		S.tube(self,base+Vector3.UP*0.28,Vector3(0.206,0.08,0.206),MILK)

func _pine(parent: Node3D, base: Vector3, k: float) -> void:
	S.tube(parent, base+Vector3.UP*0.73*k, Vector3(0.38,1.46,0.38)*k,"774f3d")
	for i in range(3):
		var w := 2.54 - i*0.42
		S.shape(parent,"pine",base+Vector3.UP*(1.86+i*0.83)*k,Vector3(w,2.22,w)*k,["167b6c","21976e","56b96b"][i])

func _sky(parent: Node3D) -> void:
	for i in range(13):
		var angle := (i+0.29) * TAU/13
		var root := Vector3(sin(angle),0,-cos(angle))*rng.randf_range(42,74)
		root.y = rng.randf_range(-10,5)
		var w := rng.randf_range(10,23)
		S.shape(parent,"cliff",root-Vector3.UP*w*0.42,Vector3(w,w*0.82,w),"5b7990")
		S.shape(parent,"cliff",root,Vector3(w*1.04,w*0.11,w*1.04),"72c07d")
		for j in range(7):
			var pos := root+Vector3(rng.randf_range(-0.275,0.275),0.045,rng.randf_range(-0.24,0.24))*w
			_pine(parent,pos,rng.randf_range(0.75,1.95))
		if i%3 == 0:
			_windmill(parent,root+Vector3.UP*0.76)
	for i in range(50):
		var angle := i * 2.4
		var loc := Vector3(sin(angle),0,cos(angle))*rng.randf_range(45,97)
		loc.y = rng.randf_range(6.0,26.0) if i%2 else rng.randf_range(-27,-9)
		var k := rng.randf_range(0.60,1.7)
		for j in range(-2,3):
			var thick: float = (3-abs(j))*1.72
			var puff := Vector3(j*3.45,thick*0.28,rng.randf_range(-1,1)).rotated(Vector3.UP,angle)
			S.shape(parent,"rock",loc+puff*k, Vector3(7,thick+rng.randf(),6)*k,"fffdf6")

func _windmill(parent: Node3D, pos: Vector3) -> void:
	S.tube(parent,pos+Vector3.UP*4,Vector3(0.63,8,0.63),MILK)
	var hub := pos+Vector3(0,8,0.61)
	S.oval(parent,hub,Vector3(1.3,1.3,1.6),RED)
	for i in range(3):
		var a := 120.0*i+25
		S.box(parent,hub+Vector3.UP.rotated(Vector3.BACK,deg_to_rad(a))*2.9,Vector3(0.44,5.8,0.24),MILK,Vector3(0,0,a))
		S.box(parent,hub+Vector3.UP.rotated(Vector3.BACK,deg_to_rad(a))*5.75,Vector3(0.44,0.66,0.25),RED,Vector3(0,0,a))

func _apron() -> void:
	# Painted apron and brass inlays share the original ground collision.
	S.box(self,Vector3(0,-0.086,-4.53),Vector3(25.6,0.205,24.84),"637991")
	for i in range(-4,5):
		for j in range(-5,3):
			var pos := Vector3(i*2.8,0.018,j*3.07)
			S.box(self,pos,Vector3(2.772,0.008,3.036),"92a6b4" if (i+j)%2==0 else "8fa2b0")
	for side in [-1,1]:
		S.box(self,Vector3(12.49*side,0.025,-4.53),Vector3(0.11,0.005,24.78),MILK)
		S.box(self,Vector3(9.27*side,0.026,0),Vector3(0.078,0.006,5.05),LEMON)
		S.box(self,Vector3(0,0.026,2.47*side),Vector3(18.55,0.006,0.091),LEMON)
		for k in range(10):
			S.box(self,Vector3(side*(0.36+k*0.79),0.026,7.44),Vector3(0.39,0.006,0.245),MILK,Vector3(0,26,0))
		for k in range(6):
			S.box(self,Vector3(side*10.31,0.026,-4.2+k*1.09),Vector3(0.62,0.006,0.298),MILK)
	# Container stacks with corner rails and corrugated sides.
	for i in range(3):
		for side in [-1,1]:
			var p := Vector3(side*(11.63 if i!=1 else 9.55),0.98+1.97*(i/2),-8.1 if side==1 else -4.6)
			if side == -1 and i==1:
				continue
			var color: String = ["f95b32","ffac24","1376ad"][i]
			S.solid(self,p,Vector3(1.91,1.93,4.1),color)
			for sign_x in [-1,1]:
				for n in range(9):
					S.box(self,p+Vector3(sign_x*0.96,0,n*0.44-1.73),Vector3(0.059,1.77,0.153),color)
				S.box(self,p+Vector3(sign_x*0.411,0,2.1),Vector3(0.078,1.72,0.086),MILK)
				for sign_z in [-1,1]:
					S.box(self,p+Vector3(0,0.899*sign_x,sign_z*2.04),Vector3(1.95,0.12,0.12),INK)

func _ore_lift() -> void:
	# The west lift conceals the change from the mine track to the apron.
	var dock := S.joint(self,Vector3(-15.0,0,3.45),"OreLift")
	S.box(dock,Vector3(2.36,0.017,0),Vector3(9.43,0.036,3.74),M.MID)
	S.solid(dock,Vector3(-2.24,1.59,0),Vector3(0.21,3.18,3.72),M.BLACK)
	S.solid(dock,Vector3(0,3.18,0),Vector3(4.68,0.34,3.8),M.MID)
	S.box(dock,Vector3(0,3.41,0),Vector3(4.76,0.14,3.93),MILK)
	for d in [-1,1]:
		S.solid(dock,Vector3(0,1.5,d*1.72),Vector3(4.6,3.05,0.25),INK)
		S.box(dock,Vector3(0,2.04,d*1.865),Vector3(4.6,1.76,0.084),AQUA)
		S.box(dock,Vector3(0,2.06,d*1.93),Vector3(3.44,0.86,0.124),M.BLACK)
		M.light(dock,Vector3(2.31,1.54,d*1.64),Vector3(0.12,2.95,0.12),"3bffd1")
		for i in range(8):
			S.box(dock,Vector3(2.66+0.59*i,0.044,d*1.52),Vector3(0.29,0.012,0.18),LEMON,Vector3(0,d*30,0))
	M.stripes(dock,Vector3(0,0.82,1.86),4.51)
	M.signboard(dock,Vector3(0,2.06,2.01),"ORE  LIFT",0.43)
	S.batch(dock)

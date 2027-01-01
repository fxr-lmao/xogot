extends RefCounted

const S = preload("res://world/shapes.gd")
const G = preload("res://mining/gems.gd")

# Four separate growth silhouettes per species. Keep every bed in its
# own square so the player can plant different crops side by side.
static func grow(root: Node3D,stage: int,id: String) -> void:
	var growth := stage/3.0
	match id:
		"carrot_seed": _carrots(root,growth)
		"potato_seed": _potatoes(root,growth)
		"bell_seed": _honeybells(root,growth)
		"kite_seed": _kitefruit(root,growth)
		"moon_seed": _moonpod(root,growth)
	S.batch(root,false)

static func _carrots(root: Node3D,g: float) -> void:
	# Narrow feathered fans in two rows. The orange shoulders push up.
	for i in range(6):
		var p := Vector3((i%3-1)*0.31,0.105,0.21 if i<3 else -0.21)
		var crown := p+Vector3.UP*g*0.145
		if g>0:
			S.shape(root,"cliff",p,Vector3(0.12+0.091*g,0.31*g,0.12+0.091*g),"fb762b")
			S.shape(root,"rock",crown,Vector3(0.18,0.093,0.18)*g,"ffae33")
		for d in [-1,0,1]:
			var h := (0.135+0.31*g)*(1.0-0.22*absi(d))
			var dir := Vector3.UP.rotated(Vector3.BACK,0.43*d)
			S.box(root,crown+dir*h*0.5,Vector3(0.038,h,0.044),"409e4c",Vector3(0,0,25*d))
			for k in range(1+int(2*g)):
				var frond := crown+dir*h*(0.93-0.21*k)
				S.box(root,frond,Vector3(0.082,0.045,0.064+0.064*g),"a5df48" if k==0 else "69c347",Vector3(0,28*k,25*d))

static func _potatoes(root: Node3D,g: float) -> void:
	# Two low, sprawling mounds with compound leaves and five-petal flowers.
	for row in [-1,1]:
		var p := Vector3(row*0.216,0.15,0)
		S.shape(root,"rock",p,Vector3(0.46,0.18,0.69),"86513d")
		for j in range(6):
			var a := j*TAU/6
			var d := Vector3(cos(a)*0.18,0.0,sin(a)*0.27)
			var leaf := p+d*(0.39+0.65*g)+Vector3.UP*(0.08+g*0.14)
			S.shape(root,"rock",leaf,Vector3(0.26,0.135,0.31)*(0.52+g*0.66),"258154" if j%2 else "60b669",Vector3(21,60*j,12))
			if g>0.5 and j%2==0:
				S.shape(root,"rock",p+d*1.18,Vector3(0.237,0.19,0.25)*g,"e6ae5d")
		S.shape(root,"rock",p+Vector3.UP*(0.114+g*0.2),Vector3(0.34,0.22,0.43)*(0.58+0.51*g),"46974d")
		if g==1:
			var tip := p+Vector3(0,0.426,0.07*row)
			for k in range(5):
				S.shape(root,"rock",tip+Vector3.BACK.rotated(Vector3.UP,TAU*k/5)*0.073,Vector3(0.105,0.065,0.1),"e6bfff")
			S.shape(root,"rock",tip+Vector3.UP*0.025,Vector3.ONE*0.082,"ffce4b")

static func _honeybells(root: Node3D,g: float) -> void:
	for j in range(3):
		var p := Vector3((j-1)*0.24,0.1,0.16 if j==1 else -0.1)
		var h := (0.25+0.79*g)*(1.0-0.17*absi(j-1))
		var d := -1 if j==0 else 1
		S.tube(root,p+Vector3.UP*h*0.5,Vector3(0.046,h,0.046),"356e53")
		for k in range(2):
			S.shape(root,"rock",p+Vector3(0.074*(k*2-1),h*(0.31+k*0.17),0),Vector3(0.23,0.085,0.146),"7fc851",Vector3(0,0,k*83-41))
		var tip := p+Vector3(0.148*d,h,0.036)
		S.box(root,tip-Vector3(0.074*d,0,0),Vector3(0.19,0.038,0.048),"356e53")
		if g<0.5:
			S.shape(root,"rock",tip,Vector3(0.095,0.14,0.095),"a0d946")
		else:
			S.shape(root,"cliff",tip-Vector3.UP*0.129*g,Vector3(0.276,0.258,0.276)*g,"f59522",Vector3(180,0,0))
			S.shape(root,"hex",tip-Vector3.UP*0.24*g,Vector3(0.31,0.062,0.31)*g,"ffe071")
			if g==1:
				S.shape(root,"rock",tip-Vector3.UP*0.306,Vector3.ONE*0.127,"fff6b7")

static func _kitefruit(root: Node3D,g: float) -> void:
	for d in [-1,1]:
		S.box(root,Vector3(0.32*d,0.73,0),Vector3(0.056,1.35,0.062),"a9653c")
	for i in range(3):
		S.box(root,Vector3(0,0.39+i*0.46,0),Vector3(0.83,0.049,0.045),"e1a654")
	for i in range(2+int(9*g)):
		var p := Vector3(0.29*sin(i*0.85),0.14+i*0.113,0.072)
		var d := 1 if i%2==0 else -1
		S.box(root,p,Vector3(0.084,0.28,0.066),"246a50",Vector3(0,0,-61*cos(i*0.85)))
		S.box(root,p+Vector3(0.089*d,0.07,0),Vector3(0.158,0.137,0.05),"65c361",Vector3(0,0,d*38))
		if i in [2,6,9] and g>0.5:
			var fruit := p+Vector3(0,0.03,0.126)
			S.box(root,fruit,Vector3(0.21,0.21,0.17)*g,"e63769",Vector3(0,0,45))
			for side in [-1,1]:
				S.box(root,fruit+Vector3(0.106*side,0.058,0.074)*g,Vector3(0.159,0.068,0.068)*g,"ffad6c",Vector3(0,0,side*40))

static func _moonpod(root: Node3D,g: float) -> void:
	for k in range(2):
		for j in range(7):
			var a := TAU*(j+k*0.5)/7.0
			var dir := Vector3.BACK.rotated(Vector3.UP,a)
			var height := 0.05+0.18*g+k*0.1
			S.shape(root,"pine",Vector3.UP*(0.1+height)+dir*(0.13+0.09*g-0.04*k),Vector3(0.23,0.33+g*0.34,0.21),"346cad" if k==0 else "9c74f5",Vector3(52-26*k,rad_to_deg(a),0))
	if g<1:
		S.shape(root,"rock",Vector3.UP*(0.35+0.35*g),Vector3(0.234,0.38,0.234),"79ecec")
	else:
		var pearl := S.joint(root,Vector3.UP*0.92,"Pearl")
		S.oval(pearl,Vector3.ZERO,Vector3.ONE*0.32,"e6ffff")
		for j in range(10):
			var a := TAU*j/10.0
			S.box(pearl,Vector3.UP.rotated(Vector3.BACK,a)*0.27,Vector3(0.12,0.045,0.046),"5deedc",Vector3(0,0,rad_to_deg(a)))
		S.batch(pearl,false)
		G.halo(pearl,Vector3.ZERO,1.54,"78faff",0.65)
		var bob := pearl.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		bob.tween_property(pearl,"position:y",1.04,1.24)
		bob.tween_property(pearl,"position:y",0.92,1.24)

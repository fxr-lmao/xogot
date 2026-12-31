extends RefCounted

const S = preload("res://world/shapes.gd")
const G = preload("res://mining/gems.gd")
const M = preload("res://tycoon/machines.gd")
const Layout = preload("res://islands/layout.gd")
const EARTH := "995749"
const BARK := "773f38"
const LEAF := "86c858"
const NAVY := "23455c"
const CLOTH := "ffefbb"
const OAK := "c37644"

static func market_land(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 39
	var terrain := S.joint(parent,Vector3.ZERO,"Terraces")
	# Wide strips give a continuous walkable top while keeping stepped edges.
	for z in range(-8,9):
		var w := mini(10,15-absi(z))
		S.solid(terrain,Vector3(0,-0.51,z),Vector3(2*w+1,1.02,1))
		for x in range(-w,w+1):
			var p := Vector3(x,0,z)
			var edge := absi(x)==w or absi(z)==8 or absi(x)+absi(z)==15
			var green: String = ["8acd56","8acd56","84c753","91d05b"][rng.randi()%4]
			S.box(terrain,p-Vector3.UP*0.124,Vector3(1,0.248,1),green)
			if edge:
				var depth := rng.randf_range(1.8,3.2)
				S.box(terrain,p-Vector3.UP*(0.24+depth/2),Vector3(0.996,depth,0.996),EARTH)
				for j in range(3):
					S.box(terrain,p+Vector3(0.335*j-0.335,-0.26,z*0.0001),Vector3(0.335,rng.randf_range(0.14,0.45),1.018),"61a54d")
				if rng.randf()<0.55:
					S.box(terrain,p+Vector3(0,-depth-0.52,0),Vector3(0.87,rng.randf_range(0.85,2.5),0.89),"5a4b64")
			if absi(x)<=1 and z>=-5 and z<=5 or z==-4 and absi(x)<=6:
				var w_paver := rng.randf_range(0.68,0.95)
				S.box(terrain,p+Vector3(0,0.006,0),Vector3(w_paver,0.012,0.87),"edca87" if (x+z)%3 else "e2b875",Vector3(0,rng.randf_range(-5,5),0))
			elif edge and absi(x)>6 and z<7:
				for j in range(3):
					var blade := p+Vector3(rng.randf_range(-0.43,0.43),0.1,rng.randf_range(-0.43,0.43))
					S.box(terrain,blade,Vector3(0.062,0.28,0.04),"4c9e4b",Vector3(0,0,rng.randf_range(-30,30)))
					if j==1:
						S.box(terrain,blade+Vector3.UP*0.154,Vector3(0.18,0.12,0.16),"fff8ac" if x%2 else "fc8663")
			elif rng.randf()<0.6:
				S.box(terrain,p+Vector3(0.24,0.003,0.18),Vector3(0.27,0.006,0.105),"a6dc68")
	for i in range(3):
		S.shape(terrain,"cliff",Vector3(0,-2.0-1.6*i,0),Vector3(19-4*i,3.4,16-3*i),["965752","78566a","48476a"][i])
	S.batch(terrain)
	sky(parent,rng,true)

static func sky(parent: Node3D,rng: RandomNumberGenerator, market: bool) -> void:
	var sky := S.joint(parent,Vector3.ZERO,"Skyline")
	for i in range(14):
		var angle := TAU*(i+0.45)/14
		var pos := Vector3.FORWARD.rotated(Vector3.UP,angle)*rng.randf_range(43,73)
		pos.y = rng.randf_range(-10,5)
		var w := rng.randf_range(8,17)
		S.shape(sky,"cliff",pos-Vector3.UP*4.5,Vector3(w,8,w),"625978")
		S.shape(sky,"cliff",pos,Vector3(w*1.02,1.6,w*1.03),"82bc68")
		for k in range(6):
			var at := pos+Vector3(rng.randf_range(-w*0.28,w*0.28),0.8,rng.randf_range(-w*0.28,w*0.28))
			S.box(sky,at+Vector3.UP*0.8,Vector3(0.4,1.8,0.4),BARK)
			S.shape(sky,"pine",at+Vector3.UP*2.8,Vector3(2.8,4.4,2.8),"309d81" if k%2 else "459965")
		if i%3==0:
			S.box(sky,pos+Vector3(0,-9,w*0.51),Vector3(1.85,19,0.38),"64d9eb")
			S.box(sky,pos+Vector3(0.55,-7,w*0.51+0.22),Vector3(0.29,15,0.16),"aef9ff")
	for i in range(58):
		var at := Vector3.FORWARD.rotated(Vector3.UP,i*2.39)*rng.randf_range(29,102)
		at.y = rng.randf_range(-23,-8) if i%4 else rng.randf_range(9,24)
		for j in range(-2,3):
			S.shape(sky,"rock",at+Vector3(j*3,0,rng.randf_range(-1,1)),Vector3(8,6-absf(j)*2,6),"fff7e6")
	for i in range(3):
		var at := Vector3(28*i-25,9-i*2,-41-6*i)
		var balloon := S.joint(parent,at,"Kite")
		var paint := "ff8162" if (i==0)!=market else "f5b638"
		S.shape(balloon,"rock",Vector3.UP*3,Vector3(4,4.8,4),paint)
		S.shape(balloon,"hex",Vector3.UP*3,Vector3(4.14,0.66,4.14),CLOTH)
		S.box(balloon,Vector3.ZERO,Vector3(1.48,0.88,1.42),EARTH)
		for d in [-1,1]:
			S.box(balloon,Vector3(0.66*d,0.94,0),Vector3(0.074,1.8,0.08),BARK)
		S.batch(balloon,false)
		var bob := balloon.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		bob.tween_property(balloon,"position:y",at.y+2.4,4.3+i)
		bob.tween_property(balloon,"position:y",at.y,4.3+i)
	S.batch(sky,false)

static func tree(root: Node3D,n: int) -> void:
	var palette: Array = [["248a65","4abb64","88d655"],["c64a4e","f27551","ffb352"],["14786e","25977d","65c667"]][n%3]
	S.solid(root,Vector3.UP*1.15,Vector3(0.64,2.3,0.64),BARK)
	for side in [-1,1]:
		S.box(root,Vector3(0.48*side,1.85,0),Vector3(0.34,1.35,0.42),BARK,Vector3(0,0,-40*side))
		S.box(root,Vector3(0.35*side,0.19,0.12),Vector3(0.33,0.4,0.51),EARTH)
	for i in range(8):
		var p := Vector3(cos(i*2.4),2.85+sin(i*2.73)*0.34,sin(i*2.4))
		S.box(root,p,Vector3(1.5,1.3,1.51),palette[i%2],Vector3(0,i*16,0))
		if i%2==1:
			S.box(root,p+Vector3(0,-0.69,0.37),Vector3.ONE*0.23,"ffcb3d",Vector3(0,i*17,0))
	S.box(root,Vector3.UP*3.95,Vector3(2.26,1.47,2.01),palette[2],Vector3(0,18,0))
	S.box(root,Vector3(0.4,4.71,0.12),Vector3(1.19,0.45,1.18),palette[2])
	S.batch(root)

static func rock(root: Node3D) -> void:
	S.solid(root,Vector3.UP*0.56,Vector3(1.17,1.12,1.18))
	for i in range(5):
		var p := Vector3(cos(i*2.4)*0.56,0.21,sin(i*2.4)*0.56)
		G.stone(root,p,Vector3(0.94,1.08,0.93),["53667d","7992a4"][i%2])
	G.stone(root,Vector3.UP*0.6,Vector3(1.42,1.67,1.4),"a4bdd0")
	S.box(root,Vector3(0.02,0.72,0.66),Vector3(0.78,0.09,0.082),"e5ebdb",Vector3(0,-21,29))
	S.batch(root)

static func crop(root: Node3D,stage: int) -> void:
	S.box(root,Vector3.UP*0.023,Vector3(0.97,0.047,0.97),BARK)
	for i in range(3):
		S.box(root,Vector3(i*0.31-0.31,0.058,0),Vector3(0.235,0.09,0.94),EARTH)
		for j in range(3):
			var p := Vector3(i*0.31-0.31,0.07,j*0.31-0.31)
			var h := 0.18+stage*0.22+0.09*cos(3*i+j)
			var tint := "ffb62d" if stage==3 else "569344"
			S.box(root,p+Vector3.UP*h*0.5,Vector3(0.054,h,0.054),tint)
			S.box(root,p+Vector3(0.067,h*0.5,0),Vector3(0.05,h*0.55,0.11),"c7b348" if stage==3 else "84d045",Vector3(0,0,-36))
			if stage>=2:
				S.box(root,p+Vector3.UP*h,Vector3(0.141,0.34,0.14),"ffdf5c" if stage==3 else "c6da60",Vector3(0,0,8))
	S.batch(root,false)

static func piece(root: Node3D,kind: String) -> Node3D:
	if kind=="turf":
		S.box(root,Vector3.DOWN*0.595,Vector3(1,0.8,1),EARTH)
		S.box(root,Vector3.DOWN*0.11,Vector3(1,0.22,1),LEAF)
	elif kind=="plank":
		S.box(root,Vector3.DOWN*0.51,Vector3(0.997,0.96,0.997),BARK)
		for i in range(3):
			S.box(root,Vector3(i*0.333-0.333,-0.058,0),Vector3(0.317,0.116,0.993),OAK)
	elif kind=="brick":
		S.box(root,Vector3.DOWN*0.5,Vector3(0.99,0.96,0.99),"485976")
		for i in range(2):
			S.box(root,Vector3.DOWN*(0.244+i*0.51),Vector3(0.999,0.48,0.999),"8397ac")
	elif kind=="lamp":
		S.box(root,Vector3.DOWN*0.52,Vector3(0.18,0.95,0.18),BARK)
		for y in [-0.91,-0.13]:
			S.box(root,Vector3.UP*y,Vector3(0.46,0.16,0.46),NAVY)
		M.light(root,Vector3.UP*0.16,Vector3(0.38,0.52,0.38),"63fff5")
		S.shape(root,"pine",Vector3.UP*0.58,Vector3(0.8,0.48,0.8),"dc7448")
		G.halo(root,Vector3.UP*0.17,3.4,"47ffe2",0.58)
		G.halo(root,Vector3.DOWN*0.963,3.8,"40f9c9",0.4,true)
	elif kind=="mill":
		S.box(root,Vector3.DOWN*0.09,Vector3(0.82,1.82,0.82),CLOTH)
		S.box(root,Vector3.UP*0.86,Vector3(1.02,0.28,1.02),NAVY)
		S.shape(root,"pine",Vector3.UP*1.22,Vector3(1.5,0.77,1.5),"d25746")
		S.box(root,Vector3(0,-0.61,0.42),Vector3(0.41,0.78,0.078),BARK)
		var rotor := S.joint(root,Vector3(0,0.52,0.73),"Sails")
		for i in range(4):
			var a := i*PI/2
			var dir := Vector3.UP.rotated(Vector3.BACK,a)
			S.box(rotor,dir*0.51,Vector3(0.1,1.02,0.09),BARK,Vector3(0,0,90*i))
			S.box(rotor,dir*0.72,Vector3(0.32,0.68,0.082),CLOTH,Vector3(0,0,90*i))
			S.box(rotor,dir*1.015,Vector3(0.33,0.12,0.086),"de514b",Vector3(0,0,90*i))
		G.crystal(rotor,1,Vector3.ZERO,0.36,0.38,Vector3(90,0,0))
		S.batch(rotor)
		S.batch(root)
		return rotor
	S.batch(root)
	return null

static func bazaar(parent: Node3D) -> void:
	market_land(parent)
	for i in [1,3]:
		var plant := S.joint(parent,Vector3(-8 if i%2 else 8,0,5 if i<2 else -5))
		tree(plant,i+1)
	for i in range(3):
		var shop := S.joint(parent,Vector3((i-1)*5,0,-2.8 if i==1 else -1.15))
		shop.rotation.y = (1-i)*0.28
		var tint: String = ["278b9c","e5594d","9072c5"][i]
		S.solid(shop,Vector3.UP*0.55,Vector3(3.7,1.1,1.68),BARK)
		for j in range(7):
			var x := (j-3)*0.573
			var cloth: String = tint if j%2==0 else CLOTH
			S.box(shop,Vector3(x,3.32,0),Vector3(0.574,0.23,2.63),cloth,Vector3(12,0,0))
			S.box(shop,Vector3(x,2.92,1.25),Vector3(0.572,0.4,0.15),cloth)
			S.box(shop,Vector3(x,0.52,0.86),Vector3(0.54,0.91,0.047),OAK)
		for d in [-1,1]:
			S.solid(shop,Vector3(d*1.7,1.56,0),Vector3(0.2,3.12,0.21),BARK)
			M.light(shop,Vector3(d*1.63,2.46,1.19),Vector3(0.2,0.37,0.2),"ffd359")
		S.box(shop,Vector3.UP*1.13,Vector3(3.95,0.16,1.89),"efac61")
		for n in range(6):
			var p := Vector3((-1 if n<3 else 1)*(1.17+0.33*cos(2*n)),1.29,0.43*sin(2*n))
			if i==2:
				G.crystal(shop,n%4,p,0.64,0.26)
			elif i==1:
				S.shape(shop,"rock",p,Vector3.ONE*0.38,"ffb927" if n%2 else "e85b32")
			else:
				S.tube(shop,p,Vector3(0.37,0.68,0.37),OAK,Vector3(90,0,0))
		# Courier birds in three coloured waistcoats.
		S.oval(shop,Vector3.UP*1.56,Vector3(1.08,1.08,0.89),tint)
		S.oval(shop,Vector3(0,2.05,0.14),Vector3(1.04,0.97,1.01),CLOTH)
		for d in [-1,1]:
			S.oval(shop,Vector3(0.22*d,2.1,0.579),Vector3(0.108,0.15,0.093),NAVY)
			S.oval(shop,Vector3(d*0.49,1.61,0.16),Vector3(0.31,0.66,0.48),CLOTH,Vector3(0,0,d*22))
		S.box(shop,Vector3(0,1.95,0.66),Vector3(0.26,0.154,0.26),"f7962a")
		S.tube(shop,Vector3(0,2.49,0.13),Vector3(1.24,0.1,1.24),"ffbc42")
		S.tube(shop,Vector3(0,2.61,0.13),Vector3(0.76,0.24,0.76),tint)
		S.batch(shop)
		for j in range(8):
			var x := (j-4)*0.58
			S.box(parent,shop.position+Vector3(x,0.013,1.91),Vector3(0.52,0.017,1.68),tint if j%2==0 else CLOTH)
		var title := M.signboard(shop,Vector3(0,3.95,0),["Supplies","Pip’s orders","Exchange"][i],0.38,CLOTH)
		title.outline_modulate = Color(NAVY)
		title.outline_size = 16
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for d in [-1,1]:
		for i in range(12):
			var k := float(i)/12
			var h := 5.16-sin(k*PI)*0.63
			var at := Vector3(d*8*k,h,-4.16+2.6*k)
			S.box(parent,at,Vector3(0.72,0.04,0.04),BARK,Vector3(0,-18*d,0))
			S.shape(parent,"pine",at-Vector3.UP*0.29,Vector3(0.49,0.59,0.079),["ffc842","f35e56","69dcb2"][i%3],Vector3(180,0,0))
		S.box(parent,Vector3(d*7.62,2.56,-1.62),Vector3(0.15,5.12,0.15),BARK)
	S.batch(parent)

# Rebuild just the edited row. Separate collision spans leave real holes
# without creating a physics body for every single grass tile.
static func turf_row(parent: Node3D,z: int,holes: Dictionary) -> Node3D:
	var row := S.joint(parent,Vector3(0,0,z),"Soil")
	var width := mini(10,15-absi(z))
	var first := -width
	for x in range(-width,width+2):
		var c := Vector3i(x,0,z)
		if x>width or holes.has(c):
			if x>first:
				S.solid(row,Vector3((first+x-1)*0.5,-0.5,0),Vector3(x-first,1,1))
			first = x+1
			continue
		var p := Vector3(x,0,0)
		var green: String = ["8acd56","84c753","91d05b"][posmod(x*7+z*z,3)]
		S.box(row,p-Vector3.UP*0.11,Vector3(1,0.22,1),green)
		S.box(row,p-Vector3.UP*0.61,Vector3(1,0.78,1),EARTH)
		if absi(x)==width or absi(z)==8 or absi(x)+absi(z)==15:
			var depth := 1.5+sin(x*6+z*7)*0.85
			S.box(row,p-Vector3.UP*(1+depth*0.5),Vector3(0.978,depth,0.978),"67546a")
			if x!=0 and (x+z)%2==0:
				S.box(row,p+Vector3(0.14,0.16,0.17),Vector3(0.068,0.32,0.069),"408642")
				S.box(row,p+Vector3(0.14,0.32,0.17),Vector3(0.21,0.1,0.2),"ffd077")
		if x==0 and z<=5:
			S.box(row,p+Vector3.UP*0.006,Vector3(0.85,0.012,0.88),"edca87" if z!=5 else "ffc758")
		elif posmod(5*x+z,4)==0:
			S.box(row,p+Vector3(0.21,0.003,0.16),Vector3(0.23,0.006,0.11),"aad879")
	S.batch(row)
	return row

static func portal_islet(parent: Node3D) -> void:
	var root := S.joint(parent,Layout.GATE,"Lantern Rock")
	for z in range(-4,5):
		var w := mini(4,7-absi(z))
		S.solid(root,Vector3(0,-0.55,z),Vector3(2*w+1,1.1,1),EARTH)
		S.box(root,Vector3(0,-0.09,z),Vector3(2*w+1.02,0.2,1.01),LEAF)
		if z>0:
			S.box(root,Vector3(0,0.018,z),Vector3(1.87,0.035,0.92),"edca87")
	S.shape(root,"cliff",Vector3.DOWN*2.6,Vector3(10,3.6,10),"67546a")
	for d in [-1,1]:
		var at := Vector3(d*2.6,0,3)
		S.box(root,at+Vector3.UP*0.58,Vector3(0.27,1.16,0.27),BARK)
		S.box(root,at+Vector3.UP*1.12,Vector3(0.57,0.16,0.57),NAVY)
		M.light(root,at+Vector3.UP*1.49,Vector3(0.36,0.65,0.36),"ffe479")
		S.shape(root,"pine",at+Vector3.UP*2,Vector3(0.87,0.39,0.87),NAVY)
		for i in range(4):
			G.crystal(root,2,Vector3(d*(3.1+0.27*sin(i)),0,-2.6+i*0.57),0.8+0.43*cos(i*2),0.6,Vector3(-12,7,-d*16))
	S.batch(root)

static func quarry(parent: Node3D) -> void:
	var yard := S.joint(parent,Vector3.ZERO,"Quarry")
	# The stone apron starts flush with the market lawn at x = 10.5.
	S.solid(yard,Vector3(17,-0.66,0),Vector3(13,1.32,11),"6c7084")
	S.shape(yard,"cliff",Vector3(17,-2.7,0),Vector3(15,4.1,13),"504e6c")
	for i in range(11):
		for j in range(13):
			var tint: String = ["a7abc0","979cb1","bcbac1"][posmod(i*i+3*j+i*j,3)]
			S.box(yard,Vector3(11+j,-0.038,i-5),Vector3(0.995,0.09,0.995),tint)
	for i in range(14):
		var at := Vector3(11.0+0.86*i,0,-5.39)
		var height := 2.3+1.44*sin(i*2.4)
		G.stone(yard,at,Vector3(2.4,height*2,2.1),"62687e")
		G.stone(yard,at+Vector3(0,0,0.48),Vector3(1.78,height,1.91),"82859b")
		if i%3==0:
			G.crystal(yard,i%4,at+Vector3.UP*height*0.76,1.05,0.58,Vector3(9,0,24))
	S.solid(yard,Vector3(17,0.7,-5.25),Vector3(12.85,1.4,1.1))
	for i in range(12):
		S.box(yard,Vector3(3.2+i*0.64,0.02,2.3),Vector3(0.5,0.04,1.65),OAK)
	for d in [-1,1]:
		S.box(yard,Vector3(6.7,0.051,2.3+d*0.58),Vector3(7.8,0.06,0.1),"48516a")
		S.solid(yard,Vector3(10,1.72,2.3+d*2.0),Vector3(0.37,3.44,0.37),BARK)
		M.light(yard,Vector3(9.7,2.55,2.3+d*2.0),Vector3(0.32,0.51,0.37),"ffc850")
	S.box(yard,Vector3(10,3.44,2.3),Vector3(0.48,0.45,5.65),OAK)
	var title := M.signboard(yard,Vector3(10,4.2,2.3),"Sunrise Quarry",0.52,CLOTH)
	title.outline_modulate = Color(NAVY)
	title.outline_size = 18
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	S.batch(yard)

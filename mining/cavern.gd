extends RefCounted
const S = preload("res://world/shapes.gd")
const M = preload("res://tycoon/machines.gd")
const G = preload("res://mining/gems.gd")
const Kit = preload("res://mining/inventory.gd")
const TRACK := -3.35
const IRON := "28354f"
const WOOD := "a05c3e"
const DARK_WOOD := "704035"
const STONE := ["393d64","464977","2d3155","3a4569","505578"]
var random := RandomNumberGenerator.new()
var highlights := []
var motes: Node3D

func lighting() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("141631")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4c5ff")
	env.ambient_light_energy = 0.38
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color("443571")
	env.fog_density = 0.028
	env.fog_light_energy = 0.45
	return env

func build(root: Node3D) -> void:
	random.seed = 451
	var stage := S.joint(root)
	S.solid(stage,Vector3(0,-0.32,0),Vector3(36,0.64,38),"2d3450")
	# The centre of each tunnel is kept open visually. Darkness and
	# successive timber frames give it depth past the playable chamber.
	for side in [-1,1]:
		S.solid(stage,Vector3(13*side,4,0),Vector3(1,9,28))
		S.solid(stage,Vector3(0,4,13*side),Vector3(28,9,1))
		for n in range(-6,7):
			_wall(stage,Vector3(side*14,0,n*2),90)
			if side>0 or not n in [-3,-2,-1]:
				_wall(stage,Vector3(n*2,0,side*14),0)
	for j in range(78):
		var angle := j*TAU/78
		var at := Vector3(11*cos(angle),8.8,11*sin(angle))
		G.stone(stage,at,Vector3(6,random.randf_range(2.5,5.0),7),STONE[j%5],Vector3(14,j*25,12))
		if j%2:
			S.shape(stage,"pine",at-Vector3.UP*1.34,Vector3(1.1,random.randf_range(2,6),1.2),"414465",Vector3(180,j*27,8))
	G.stone(stage,Vector3.UP*11,Vector3(34,5,36),"252946")
	for j in range(240):
		var x := random.randf_range(-12,12)
		var z := random.randf_range(-12,12)
		var w := random.randf_range(0.2,2.7)
		var y := 0.003+random.randf()*0.005
		S.shape(stage,"hex",Vector3(x,y,z),Vector3(w,0.003,w*0.53),"232d48" if j%2 else "343b59",Vector3(0,random.randf()*90,0))
		if absf(x-TRACK)>1.12:
			G.stone(stage,Vector3(x,0.011,z),Vector3(0.11,0.087,0.14)*random.randf_range(0.45,1.8),STONE[j%5],Vector3(0,j*23,0))
	_rails(stage)
	for j in range(4):
		_arch(stage,Vector3(TRACK,0,-9.5-3.4*j),5.6,4.4,j<2)
	S.box(stage,Vector3(TRACK,3,-19),Vector3(7,6,0.2),"070a18")
	for side in [-1,1]:
		S.box(stage,Vector3(TRACK+side*3.1,2.4,-14),Vector3(0.4,5.0,9),"171d36")
	S.box(stage,Vector3(TRACK,4.6,-14),Vector3(7,0.4,10),"14192f")
	S.box(stage,Vector3(TRACK,3.84,-9.18),Vector3(4.68,0.82,0.18),IRON)
	M.signboard(stage,Vector3(TRACK,3.84,-9.04),"CRYSTAL   HOLLOW",0.32,"ffda85")
	M.stripes(stage,Vector3(TRACK,3.35,-9.21),4.6)
	M.stripes(stage,Vector3(TRACK,0.84,-11.64),4.6)
	S.solid(stage,Vector3(TRACK,0.5,-11.7),Vector3(5,1,0.18),DARK_WOOD)
	_cart(stage,3.0)
	_cart(stage,-7.3)
	_arch(stage,Vector3(6.9,0,-7.6),7.2,5.9,true)
	_arch(stage,Vector3(-9.2,0,-4.7),4.6,5.5,true)
	_arch(stage,Vector3(6.8,0,9.5),7.5,5.3,true)
	_arch(stage,Vector3(-6.8,0,10.4),7.5,5.5,true)
	for pos in [Vector3(-9,0,-7.0),Vector3(6.4,0,-10),Vector3(10.4,0,0),Vector3(-10.8,0,4.2),Vector3(2,0,11.3),Vector3(0,0,-11.3)]:
		var kind := 1 if pos.x<0 else 0
		G.stone(stage,pos,Vector3(4.2,3.8,3.8),"4e4672")
		for j in range(7):
			var h := 5.6-absf(j-3)*1.0
			G.crystal(stage,kind,pos+Vector3((j-3)*0.21,0.6,0.52*sin(j)),h,h*0.195,Vector3(15*cos(j),j*11,(3-j)*15))
		G.halo(stage,pos+Vector3(0,3.45,0.5),7,Kit.ORES[kind][5],0.45)
		S.solid(stage,pos+Vector3.UP*1.95,Vector3(3.05,4,2.85))
	for p in [Vector3(-5.8,0,3.2),Vector3(5.5,0,-6),Vector3(8.6,0,7.5),Vector3(-9.5,0,-3)]:
		_crate(stage,p)
		_crate(stage,p+Vector3.RIGHT*1.08)
		_crate(stage,p+Vector3(0.46,0.91,0))
		_lamp(stage,p+Vector3(0.45,2.11,0),true)
	_wire(stage,Vector3(-9,6,-4.5),Vector3(3.2,5.96,-7.1))
	_wire(stage,Vector3(3.2,5.96,-7.1),Vector3(10.5,6,1.4))
	_wire(stage,Vector3(-10,5.6,3.1),Vector3(-9,6,-4.5))
	_wire(stage,Vector3(-6.8,5.6,10.4),Vector3(9,5.8,9.5))
	S.batch(stage,false)
	motes = S.joint(root)
	for i in range(122):
		var point := Vector3(random.randf_range(-11,11),random.randf_range(0.4,6.0),random.randf_range(-11,11))
		M.light(motes,point,Vector3.ONE*random.randf_range(0.014,0.042),"ffcd7d" if i%3==0 else "97eaff",Vector3(37,i*20,48))
	S.batch(motes,false)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-56,-38,0)
	light.light_color = Color("ffebdb")
	light.light_energy = 0.66
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 32
	root.add_child(light)

func _wall(stage: Node3D, at: Vector3, turn: float) -> void:
	for j in range(3):
		var scale := Vector3(random.randf_range(3.8,6),random.randf_range(4.9,7.1),random.randf_range(3,4.4))
		var pos := at+Vector3(0,0.6+j*3.7,0)
		G.stone(stage,pos,scale,STONE[random.randi_range(0,4)],Vector3(8,turn+random.randf_range(-17,17),6))
	var foot := at*0.89
	G.stone(stage,foot,Vector3(2.3,1.92,2.4),"53567a",Vector3(5,turn+32,11))

func _rails(stage: Node3D) -> void:
	for j in range(39):
		var z := -18+j*0.8
		S.box(stage,Vector3(TRACK,0.028,z),Vector3(1.91,0.065,0.203),DARK_WOOD if j%2 else WOOD)
		for side in [-1,1]:
			S.box(stage,Vector3(TRACK+side*0.749,0.068,z),Vector3(0.081,0.043,0.081),"8193ac")
	for side in [-1,1]:
		S.box(stage,Vector3(TRACK+side*0.6,0.073,-2.7),Vector3(0.12,0.067,31.8),IRON)
		S.box(stage,Vector3(TRACK+side*0.6,0.111,-2.7),Vector3(0.117,0.032,31.8),"9cabc3")

func _cart(stage: Node3D, z: float) -> void:
	var pos := Vector3(TRACK,0,z)
	S.solid(stage,pos+Vector3.UP*0.68,Vector3(1.55,1.36,1.95))
	for side in [-1,1]:
		for k in [-1,1]:
			S.tube(stage,pos+Vector3(0.607*side,0.36,0.627*k),Vector3(0.49,0.195,0.49),IRON,Vector3(0,0,90))
			S.tube(stage,pos+Vector3(0.722*side,0.36,0.627*k),Vector3(0.241,0.078,0.241),"8399ad",Vector3(0,0,90))
	S.box(stage,pos+Vector3.UP*0.91,Vector3(1.43,0.83,1.86),"bc582e")
	for i in range(3):
		S.box(stage,pos+Vector3.UP*(0.57+i*0.37),Vector3(1.56,0.105,1.98),IRON)
	for side in [-1,1]:
		S.box(stage,pos+Vector3.RIGHT*side*0.649+Vector3.UP*0.936,Vector3(0.174,0.861,1.945),"f49937")
	G.stone(stage,pos+Vector3.UP*1.29,Vector3(1.39,0.75,1.8),"343550")
	for j in range(5):
		G.crystal(stage,1 if z<0 else 2,pos+Vector3(0.13*(j-2),1.27,0.47*sin(j)),0.82,0.32,Vector3(j*11-22,17,(2-j)*21))

func _arch(stage: Node3D, pos: Vector3, w: float, h: float, lit: bool) -> void:
	for side in [-1,1]:
		var p: Vector3 = pos+Vector3.RIGHT*0.5*w*side
		S.solid(stage,p+Vector3.UP*h*0.5,Vector3(0.52,h,0.53),WOOD)
		S.box(stage,p+Vector3.UP*0.51,Vector3(0.65,1.02,0.64),IRON)
		for y in [0.1,0.95,h-0.57]:
			S.box(stage,p+Vector3.UP*y,Vector3(0.67,0.116,0.68),"8494a9")
		S.box(stage,p+Vector3(-side*0.71,h-0.79,0),Vector3(0.31,2.15,0.37),DARK_WOOD,Vector3(0,0,side*45))
		if lit:
			_lamp(stage,p+Vector3(0,2.68,0.42),false)
	S.box(stage,pos+Vector3.UP*h,Vector3(w+1.36,0.51,0.57),WOOD)
	for side in [-1,1]:
		S.box(stage,pos+Vector3(side*w*0.5,h,0),Vector3(0.71,0.625,0.64),IRON)

func _lamp(stage: Node3D, pos: Vector3, lit: bool) -> void:
	for side in [-1,1]:
		S.box(stage,pos+Vector3.UP*side*0.24,Vector3(0.42,0.085,0.40),IRON)
	M.light(stage,pos,Vector3(0.291,0.409,0.281),"ffb231")
	M.light(stage,pos,Vector3(0.229,0.322,0.288),"fff7ad")
	G.halo(stage,pos+Vector3.BACK*0.155,2.95,"ff8f29",0.77)
	if lit:
		var light := OmniLight3D.new()
		light.light_color = Color("ff9436")
		light.position = pos+Vector3.UP*0.28
		light.light_energy = 3.4
		light.omni_range = 5.6
		stage.add_child(light)
		highlights.append(light)

func _wire(stage: Node3D, start: Vector3, end: Vector3) -> void:
	var last := start
	for j in range(1,15):
		var t := j/14.0
		var p := start.lerp(end,t)-Vector3.UP*sin(PI*t)*1.43
		var link := S.tube(stage,(p+last)*0.5,Vector3(0.046,(p-last).length()+0.013,0.046),"141d38")
		link.quaternion = Quaternion(Vector3.UP,(p-last).normalized())
		if j%2:
			S.box(stage,p-Vector3.UP*0.09,Vector3(0.092,0.239,0.092),IRON)
			M.light(stage,p-Vector3.UP*0.234,Vector3(0.14,0.181,0.14),"ffd46a")
			G.halo(stage,p-Vector3.UP*0.247,1.55,"ffac41",0.72)
		last = p

func _crate(stage: Node3D, pos: Vector3) -> void:
	var at := pos+Vector3.UP*0.45
	S.solid(stage,at,Vector3(0.94,0.90,0.94),DARK_WOOD)
	for side in [-1,1]:
		S.box(stage,at+Vector3.UP*side*0.381,Vector3(1,0.135,1),WOOD)
		S.box(stage,at+Vector3.RIGHT*side*0.38,Vector3(0.139,0.87,0.99),WOOD)
	S.box(stage,at+Vector3.BACK*0.468,Vector3(0.139,1.12,0.078),"d28a47",Vector3(0,0,-45))

func advance(time: float) -> void:
	motes.position = Vector3(0.35*sin(time*0.52),0.26*sin(time),0.4*cos(time*0.82))
	for j in range(highlights.size()):
		highlights[j].light_energy = 3.5+0.21*sin(time*9+j)+0.125*cos(time*14-j)

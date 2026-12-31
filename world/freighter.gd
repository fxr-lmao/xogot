@tool
extends Node3D
# Airframe points along -X. Cross sections taper toward the tail.
const S = preload("res://world/shapes.gd")
const BLUE := "145bba"
const NAVY := "142b46"
const IVORY := "fff9e8"
const GOLD := "ffad1f"
const RED := "f04a2d"
var fans := []
var home: Transform3D
var flight := -1.0

func _ready() -> void:
	home = transform
	_hull()
	_fin()
	for side in [-1,1]:
		_wing(side)
		_engine(side)
		_gear(0.62,0.97*side)
	_gear(-4.58,0.0)
	S.solid(self,Vector3(-1,2.51,0),Vector3(9.6,2.53,2.62))
	S.solid(self,Vector3(4.91,2.85,0),Vector3(3,1.54,1.48))
	S.solid(self,Vector3(0.65,2.32,0),Vector3(2.5,0.27,14.55))
	S.batch(self)

func _hull() -> void:
	# x, center height and radius
	var slices := [Vector3(-7,2.28,0.01),Vector3(-6.93,2.28,0.38),Vector3(-6.62,2.30,0.80),
		Vector3(-6.04,2.36,1.09),Vector3(-5.32,2.51,1.37),Vector3(-4.53,2.56,1.48),
		Vector3(2.53,2.56,1.48),Vector3(4.58,2.72,1.179),Vector3(6.3,2.99,0.688),
		Vector3(7.33,3.17,0.32),Vector3(7.87,3.25,0.046)]
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(slices.size()-1):
		for j in range(40):
			var band := minf(j+0.5,39.5-j)
			var color := IVORY
			if band>12:
				color = BLUE
			if band>10 and band<12:
				color = GOLD
			if k in [3,4] and band>4 and band<8:
				color = NAVY if j%20!=0 else BLUE
			if k==0:
				color = NAVY
			for pair in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
				var vec: Vector3 = slices[k+pair[0]]
				var a: float = TAU*(j+pair[1])/40.0
				surf.set_color(Color(color))
				surf.set_normal(Vector3((slices[k].z-slices[k+1].z)/(slices[k+1].x-slices[k].x),cos(a),sin(a)).normalized())
				surf.add_vertex(Vector3(vec.x,vec.y+cos(a)*vec.z,sin(a)*vec.z))
	var skin := MeshInstance3D.new()
	skin.mesh = surf.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.material_override = paint
	add_child(skin)
	for s in [-1,1]:
		for i in range(11):
			S.oval(self,Vector3(-4.23+i*0.571,3.103,s*1.366),Vector3(0.283,0.361,0.21),NAVY)
		S.box(self,Vector3(2.14,2.84,s*1.434),Vector3(0.62,0.97,0.06),BLUE)
		S.box(self,Vector3(2.14,3.11,s*1.467),Vector3(0.31,0.21,0.036),IVORY)

func _fin() -> void:
	S.box(self,Vector3(6.44,4.53,0),Vector3(1.94,4.03,0.229),BLUE,Vector3(0,0,-22))
	S.box(self,Vector3(7.124,6.19,0),Vector3(1.957,0.56,0.25),GOLD,Vector3(0,0,-22))
	for side in [-1,1]:
		S.tube(self,Vector3(6.64,4.98,side*0.128),Vector3(1.17,0.033,1.17),IVORY,Vector3(90,0,0))
		for k in [-1,1]:
			S.box(self,Vector3(6.625,4.98+k*0.137,side*0.161),Vector3(0.722,0.14,0.03),BLUE,Vector3(0,0,k*24))
		S.box(self,Vector3(6.28,3.46,side*1.5),Vector3(1.34,0.147,3.32),IVORY,Vector3(0,side*21,0))

func _wing(side: int) -> void:
	# Swept, tapered main plane with a contrasting upturned wingtip.
	var material := S.material(IVORY).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices := [Vector3(-2.19,2.39,side),Vector3(1.62,2.39,side),Vector3(3.3,2.88,side*8.73),Vector3(2.16,2.88,side*8.73)]
	for index in [0,1,2,0,2,3]:
		mesh.set_normal(Vector3.UP)
		mesh.add_vertex(vertices[index])
	var wing := MeshInstance3D.new()
	wing.mesh = mesh.commit()
	wing.material_override = material
	add_child(wing)
	S.box(self,Vector3(-0.03,2.39,side*4.8),Vector3(0.23,0.2,8.94),IVORY,Vector3(-side*3.5,side*29,0))
	S.box(self,Vector3(2.44,2.47,side*4.83),Vector3(0.202,0.161,7.88),BLUE,Vector3(-side*3.5,side*12,0))
	S.box(self,Vector3(2.86,3.318,side*8.843),Vector3(1.12,1.101,0.151),BLUE,Vector3(side*16,0,-16))
	S.oval(self,Vector3(2.41,3.733,side*9.0),Vector3.ONE*0.167,RED if side<0 else "1cff9d")

func _engine(side: int) -> void:
	var p := Vector3(-0.39,1.74,side*3.72)
	S.tube(self,p,Vector3(1.69,2.64,1.69),BLUE,Vector3(0,0,90))
	S.tube(self,p+Vector3.LEFT*1.17,Vector3(1.72,0.34,1.72),GOLD,Vector3(0,0,90))
	S.tube(self,p+Vector3.LEFT*1.365,Vector3(1.49,0.063,1.49),NAVY,Vector3(0,0,90))
	S.solid(self,p,Vector3(2.64,1.63,1.55))
	var fan := S.joint(self,p+Vector3.LEFT*1.41,"Turbine")
	for i in range(6):
		S.box(fan,Vector3.ZERO,Vector3(0.035,1.33,0.087),"647b91",Vector3(30*i,0,0))
	S.oval(fan,Vector3.ZERO,Vector3(0.392,0.318,0.318),IVORY)
	S.batch(fan)
	fans.append(fan)

func _gear(x: float, z: float) -> void:
	var p := Vector3(x,0.46,z)
	S.solid(self,p+Vector3.UP*0.18,Vector3(0.36,1.23,0.37),"8f9eb1")
	for s in [-1,1]:
		S.tube(self,p+Vector3(0,0,s*0.23),Vector3(0.91,0.32,0.91),NAVY,Vector3(90,0,0))
		S.tube(self,p+Vector3(0,0,s*0.396),Vector3(0.43,0.075,0.43),"94b2c6",Vector3(90,0,0))

func depart() -> void:
	if flight>=0.0:
		return
	flight = 0.0
	for node in get_children():
		if node is StaticBody3D:
			node.collision_layer = 0

func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	for fan in fans:
		fan.rotate_x(dt*5.4)
	if flight<0:
		return
	flight += dt
	var t := maxf(0,flight-1.0)
	var rotation_z := -smoothstep(0.7,2.6,t)*0.28
	transform = home * Transform3D(Basis(Vector3.BACK,rotation_z),Vector3(-1.95*t*t,1.32*pow(maxf(0,t-0.48),2),0))
	if t>11:
		# Wait off the island if the pilot is exploring the parking spot.
		var pilot := get_parent().get_node_or_null("Pilot") as Node3D
		if pilot:
			var local := home.affine_inverse()*pilot.position
			if absf(local.x)<8.4 and absf(local.z)<9.6:
				flight = 12.0
				return
		flight = -1.0
		transform = home
		for node in get_children():
			if node is StaticBody3D:
				node.collision_layer = 1

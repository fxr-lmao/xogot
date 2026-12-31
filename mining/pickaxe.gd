extends Node3D

const Kit = preload("res://mining/inventory.gd")
const S = preload("res://world/shapes.gd")
const M = preload("res://tycoon/machines.gd")

# Local -Z runs up the handle. The lower tooth strikes the rock.
func build(level: int) -> void:
	var steel: String = Kit.METAL[level]
	var handle := "97512c" if level==0 else "28324e"
	S.tube(self,Vector3(0,0,-0.31),Vector3(0.069,1.188,0.069),handle,Vector3(90,0,0))
	S.tube(self,Vector3(0,0,0.026),Vector3(0.086,0.42,0.086),"26364c",Vector3(90,0,0))
	for z in [-0.635,-0.212,0.228,0.297]:
		S.tube(self,Vector3(0,0,z),Vector3(0.099,0.049,0.099),steel,Vector3(90,0,0))
	_forge(Color(steel))
	for side in [-1,1]:
		S.box(self,Vector3(0,0.156*side,-0.806),Vector3(0.16,0.034,0.156),"26334e")
	S.box(self,Vector3(0,0,-0.795),Vector3(0.188,0.204,0.238),"24334e",Vector3(45,0,0))
	M.light(self,Vector3(0,0,-0.797),Vector3(0.195,0.124,0.124),"ffb02e" if level==0 else steel,Vector3(45,0,0))
	if level>0:
		for side in [-1,1]:
			M.light(self,Vector3(0,side*0.24,-0.786),Vector3(0.139,0.198,0.044),steel,Vector3(-23*side,0,0))
		M.light(self,Vector3(0,0,-0.416),Vector3(0.077,0.052,0.315),steel)
	if level==2:
		for side in [-1,1]:
			M.light(self,Vector3(0,side*0.245,-0.912),Vector3(0.096,0.293,0.064),"cd89ff",Vector3(16*side,0,0))

# A continuous curved forging with a bevel along its cutting edge.
func _forge(metal: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := []
	for i in range(-6,7):
		var t := i/6.0
		var y := t*0.54
		var z := -0.815+0.237*pow(absf(t),2.1)
		var depth := (1.05-pow(absf(t),2))*0.092
		var width := (1.04-pow(absf(t),2))*0.085
		var band := [Vector3(-0.61*width,y,z-depth),Vector3(0.61*width,y,z-depth),
			Vector3(width,y,z-0.32*depth),Vector3(width,y,z+0.41*depth),Vector3(0.0,y,z+depth),
			Vector3(-width,y,z+0.41*depth),Vector3(-width,y,z-0.32*depth)]
		if not previous.is_empty():
			for j in range(7):
				var k := (j+1)%7
				var value: float = [0.9,1.0,0.67,0.42,0.38,0.69,1.0][j]
				var shade := metal.darkened(1-value)
				if j==1 or j==6 or absf(t)>0.88:
					shade = metal.lightened(0.51)
				st.set_color(shade)
				for pt in [previous[j],previous[k],band[j],band[j],previous[k],band[k]]:
					st.add_vertex(pt)
		previous = band
	st.generate_normals()
	var blade := MeshInstance3D.new()
	blade.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.material_override = mat
	add_child(blade)

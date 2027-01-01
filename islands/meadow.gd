extends RefCounted

# One triangulated surface at the collision height. The path, stone yard
# and meadow share edges, including the inlaid stepping stones.
enum { GRASS, TRAIL, PLAZA, SLATE }
const S = preload("res://world/shapes.gd")
const CORNERS := [Vector3(-0.5,0,-0.5),Vector3(0.5,0,-0.5),Vector3(0.5,0,0.5),Vector3(-0.5,0,0.5)]
static var paint: StandardMaterial3D
var surface := SurfaceTool.new()
var count := 0
var rng := RandomNumberGenerator.new()

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not paint:
		paint = StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 1.0
		paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

func finish(root: Node3D) -> void:
	if count==0:
		return
	var terrain := MeshInstance3D.new()
	terrain.name = "Ground"
	terrain.mesh = surface.commit()
	terrain.material_override = paint
	# Vertical faces are seen from outside the island or through a hole.
	# They never need to project a shadow back onto their own top face.
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(terrain)

func _point(p: Vector3,ink: Color,normal := Vector3.UP) -> void:
	surface.set_normal(normal)
	surface.set_color(ink)
	surface.add_vertex(p)
	count += 1

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,normal := Vector3.UP) -> void:
	for p in [a,b,c,a,c,d]:
		_point(p,col,normal)

func _green(x: float,z: float) -> Color:
	var t := 0.48+0.21*cos(1.36*x+0.48*z)+0.18*sin(z*0.82-0.41*x)+0.12*cos(x*0.58-1.28*z)
	return Color("59ae67").lerp(Color("a4d75a"),t)

func tile(p: Vector3,z: int,kind: int) -> void:
	var x := int(p.x)
	rng.seed = 9182+(x+31)*731+(z+32)*101
	var base := Color("cf955e")
	if kind==GRASS:
		var tint := rng.randf_range(0.979,1.019)
		for i in [0,1,2,0,2,3]:
			var off: Vector3 = CORNERS[i]
			var shade := _green(x+off.x,z+off.z)*tint
			shade.a = 1
			_point(p+off,shade)
		return
	# Short, irregular chamfers keep the joins readable without a fine grid.
	if kind==TRAIL:
		base = _green(x,z)
	var stone := Color("e8bc7d").lerp(Color("ffda98"),rng.randf())
	if kind==SLATE:
		stone = Color("8892ae").lerp(Color("b2b1bc"),rng.randf())
		base = Color("777f95")
	var rim := rng.randf_range(0.055,0.115) if kind==TRAIL else 0.019
	var slab := PackedVector3Array()
	for dir in CORNERS:
		var r := 0.5-rim
		var cut := rng.randf_range(0.06,0.17)
		var edge := Vector3(signf(dir.x)*r,0,signf(dir.z)*r)
		var inset := Vector3(signf(dir.x)*cut,0,0)
		var other := Vector3(0,0,signf(dir.z)*cut)
		if dir.x*dir.z<0:
			var tmp := inset
			inset = other
			other = tmp
		slab.append(p+edge-other)
		slab.append(p+edge-inset)
	for i in range(4):
		var a: Vector3 = p+CORNERS[i]
		var b: Vector3 = p+CORNERS[(i+1)%4]
		var c := slab[(2*i+2)%8]
		var d := slab[i*2+1]
		_quad(a,b,c,d,base)
		for v in [a,d,slab[i*2]]:
			_point(v,base)
	for i in range(8):
		for v in [p,slab[i],slab[(i+1)%8]]:
			_point(v,stone)

func bank(center: Vector3,face: Vector3,depth: float) -> void:
	var along := Vector3.UP.cross(face)*0.5
	var top := center+face*0.5
	for row in [[0.0,0.18,"6eb152"],[0.18,0.28,"487e57"],[0.28,depth,"975543"]]:
		var a: Vector3 = top-Vector3.UP*row[0]
		var b: Vector3 = top-Vector3.UP*row[1]
		_quad(a-along,a+along,b+along,b-along,Color(row[2]),face)

# Foliage is seeded per square so a neighbouring edit cannot shuffle it.
func flowers(root: Node3D,pos: Vector3,dense: bool) -> void:
	if not dense and rng.randf()>0.31:
		return
	for i in range(3 if dense else 1):
		var p := pos+Vector3(rng.randf_range(-0.32,0.32),0,rng.randf_range(-0.32,0.32))
		var h := rng.randf_range(0.095,0.25)
		for j in range(3):
			var a := j*2.4+rng.randf_range(-0.65,0.65)
			var dir := Vector3(cos(a),0,sin(a))
			var span := dir.cross(Vector3.UP)*0.047
			var tip := p+dir*h*0.56+Vector3.UP*h*(1.0-0.19*j)
			var base := p+dir*0.035
			for point in [base-span,base+span,tip,tip,base+span,base-span]:
				_point(point,Color("c2e768") if point==tip else Color("418e50"))
		if i==0 and rng.randf()<(0.44 if dense else 0.17):
			var hue: String = ["ff8179","fff3d4","fff3d4","ffd660"][rng.randi_range(0,3)]
			S.tube(root,p+Vector3.UP*0.12,Vector3(0.025,0.25,0.025),"408654")
			for j in range(5):
				var a := j*TAU/5.0
				S.shape(root,"rock",p+Vector3(cos(a)*0.071,0.245,sin(a)*0.071),Vector3(0.113,0.077,0.113),hue)
			S.shape(root,"rock",p+Vector3.UP*0.268,Vector3(0.115,0.084,0.115),"ffad27")

extends RefCounted

const S = preload("res://world/shapes.gd")
const Kit = preload("res://mining/inventory.gd")
static var models := {}
static var finishes := {}
static var halo_texture: GradientTexture2D

static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

# Each crown, girdle and bevel has its own facet colour. One mesh per
# mineral is shared between deposits, scenery, the cart and fragment FX.
static func _cut(kind: int) -> ArrayMesh:
	var ore: Array = Kit.ORES[kind]
	var deep := Color(ore[4])
	var clear := Color(ore[5])
	var shine := Color(ore[6])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var a := Vector3(cos(i*TAU/6),0,sin(i*TAU/6))
		var b := Vector3(cos((i+1)*TAU/6),0,sin((i+1)*TAU/6))
		var h := 0.66 + 0.05*sin(i*TAU/6)
		var k := 0.66 + 0.05*sin((i+1)*TAU/6)
		var top_a := a*0.49+Vector3.UP*h
		var top_b := b*0.49+Vector3.UP*k
		var low_a := a*0.37
		var low_b := b*0.37
		var lit := float([0.08,0.44,0.96,0.35,0.77,0.54][i])
		_face(st,low_a,low_b,top_a,deep.lerp(clear,lit*0.67))
		_face(st,low_b,top_b,top_a,deep.lerp(clear,lit).lerp(shine,lit*0.25))
		_face(st,top_a,top_b,Vector3(0.06,1.0,-0.04),clear.lerp(shine,lit))
		_face(st,low_b,low_a,Vector3.ZERO,deep)
		if i%2==0:
			_face(st,top_a+a*0.006,top_a.lerp(top_b,0.10)+a*0.008,top_a.lerp(low_a,0.46)+a*0.008,shine)
	st.generate_normals()
	return st.commit()

static func _stone() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := []
	for i in range(8):
		var a := TAU*i/8.0
		var d := Vector3(cos(a),0,sin(a))
		ring.append([d*0.35+Vector3.DOWN*0.41,d*(0.50+0.04*sin(i*4.1))+Vector3.UP*(0.048*cos(i*2.6)),
			d.rotated(Vector3.UP,0.23)*(0.36+0.042*sin(i*3.8))+Vector3.UP*(0.32+0.068*sin(i*1.6))])
	for i in range(8):
		var a: Array = ring[i]
		var b: Array = ring[(i+1)%8]
		var c := Color.WHITE.darkened(absf(sin(i*3.9))*0.26)
		_face(st,a[0],b[0],a[1],c.darkened(0.29))
		_face(st,b[0],b[1],a[1],c.darkened(0.18))
		_face(st,a[1],b[1],a[2],c.darkened(0.08))
		_face(st,b[1],b[2],a[2],c)
		_face(st,a[2],b[2],Vector3(-0.042,0.5,0.062),c.lightened(0.36))
		_face(st,b[0],a[0],Vector3.DOWN*0.45,c)
	st.generate_normals()
	return st.commit()

static func _instance(parent: Node3D, kind: int, color: String, at: Vector3, size: Vector3, angles: Vector3) -> MeshInstance3D:
	if not models.has(kind):
		models[kind] = _stone() if kind<0 else _cut(kind)
	if not finishes.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.82
		if kind>=0:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		finishes[color] = mat
	var part := MeshInstance3D.new()
	part.mesh = models[kind]
	part.material_override = finishes[color]
	parent.add_child(part)
	part.position = at
	part.scale = size
	part.rotation_degrees = angles
	return part

static func stone(parent: Node3D, at: Vector3, size: Vector3, tint: String, angles := Vector3.ZERO) -> MeshInstance3D:
	return _instance(parent,-1,tint,at,size,angles)

static func crystal(parent: Node3D, kind: int, at: Vector3, height: float, width: float, angles := Vector3.ZERO) -> MeshInstance3D:
	return _instance(parent,kind,"ffffff",at,Vector3(width,height,width),angles)

# Soft additive light sprites work without a full-screen bloom pass.
static func halo(parent: Node3D, at: Vector3, diameter: float, tint: String, alpha: float, floor_pool := false) -> MeshInstance3D:
	if not halo_texture:
		halo_texture = GradientTexture2D.new()
		halo_texture.width = 96
		halo_texture.height = 96
		halo_texture.fill = GradientTexture2D.FILL_RADIAL
		halo_texture.fill_from = Vector2(0.5,0.5)
		halo_texture.fill_to = Vector2(1,0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0,0.23,0.53,0.80,1.0])
		g.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.64),Color(1,1,1,0.25),Color(1,1,1,0.044),Color(1,1,1,0)])
		halo_texture.gradient = g
	var key := tint+str(alpha)+str(floor_pool)
	if not finishes.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(Color(tint),alpha)
		mat.albedo_texture = halo_texture
		if not floor_pool:
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.billboard_keep_scale = true
		finishes[key] = mat
	if not models.has("halo"):
		models["halo"] = QuadMesh.new()
	var obj := MeshInstance3D.new()
	obj.mesh = models.halo
	obj.material_override = finishes[key]
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	obj.position = at
	obj.scale = Vector3.ONE*diameter
	if floor_pool:
		obj.rotation.x = -PI/2
	return obj

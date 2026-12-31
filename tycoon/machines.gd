@tool
extends RefCounted

const S = preload("res://world/shapes.gd")
const G = preload("res://mining/gems.gd")
const BLACK := "15233c"
const MID := "334660"
const SILVER := "95b0bf"
const MILK := "fff8e7"
const ORANGE := "fb8621"
const CYAN := "12cfd5"
const GOLD := "ffc537"
const PAINT := ["197cdd","9946da","ff7621","db214c"]
const GLASS := ["56f5ff","ffde41","e287ff"]
const GATE := ["07a5bd","ffa817","984ae5"]
const DROP_X := [-6.6,-4.0,-1.4]
const GATE_X := [0.84,3.04,5.24]
const END := 7.55
const HEIGHT := 0.84

static func signboard(parent: Node3D, pos: Vector3, words: String, h: float, hue: String = MILK) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.position = pos
	label.font_size = 64
	label.pixel_size = h/54
	label.outline_size = 2
	label.outline_modulate = Color(hue)
	label.modulate = Color(hue)
	label.double_sided = false
	label.shaded = false
	parent.add_child(label)
	return label

static func light(parent: Node3D, pos: Vector3, size: Vector3, tint: String, ang := Vector3.ZERO) -> MeshInstance3D:
	var part := S.box(parent,pos,size,tint,ang)
	var key := "lit"+tint
	if not S.materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(tint)
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 0.55
		S.materials[key] = mat
	part.material_override = S.materials[key]
	return part

static func stripes(root: Node3D, center: Vector3, width: float) -> void:
	S.box(root,center,Vector3(width,0.19,0.036),BLACK)
	for n in range(int(width/0.24)):
		S.box(root,center+Vector3(-width*0.5+0.14+0.24*n,0,0.023),Vector3(0.118,0.189,0.018),GOLD,Vector3(0,0,-28))

static func belt(root: Node3D) -> ShaderMaterial:
	var deck := S.joint(root,Vector3.ZERO,"Conveyor")
	var carrier := S.solid(deck,Vector3(0,HEIGHT*0.5,0),Vector3(16.6,HEIGHT,2.38))
	carrier.name = "Carrier"
	S.box(deck,Vector3(0,0.49,0),Vector3(16.41,0.56,2.20),BLACK)
	for side in [-1,1]:
		S.box(deck,Vector3(0,0.58,side*1.103),Vector3(16.6,0.46,0.17),MID)
		S.box(deck,Vector3(0,0.79,side*1.104),Vector3(16.56,0.102,0.20),SILVER)
		for i in range(-6,7):
			var x := i*1.3
			S.box(deck,Vector3(x,0.28,side*1.08),Vector3(0.21,0.55,0.164),BLACK)
			S.box(deck,Vector3(x,0.091,side*1.08),Vector3(0.45,0.17,0.31),MID)
			S.box(deck,Vector3(x,0.561,side*1.207),Vector3(0.96,0.19,0.065),BLACK)
			light(deck,Vector3(x,0.56,side*1.245),Vector3(0.693,0.063,0.029),CYAN)
			for dx in [-0.545,0.545]:
				S.tube(deck,Vector3(x+dx,0.58,side*1.2),Vector3(0.092,0.059,0.092),SILVER,Vector3(90,0,0))
	S.tube(deck,Vector3(-8.19,0.587,0),Vector3(0.48,2.37,0.48),BLACK,Vector3(90,0,0))
	S.tube(deck,Vector3(-8.19,0.587,1.2),Vector3(0.30,0.09,0.30),ORANGE,Vector3(90,0,0))
	S.batch(deck)
	var track := S.box(deck,Vector3(0,HEIGHT-0.049,0),Vector3(16.38,0.098,2.052),BLACK)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform float distance_m = 0.0;
uniform vec3 stripe : source_color = vec3(0.15,0.85,0.99);
uniform vec2 dimensions = vec2(16.38,2.0);
varying vec2 deck;
void vertex() {
	deck = VERTEX.xz;
}
void fragment() {
	float x = deck.x*dimensions.x-distance_m;
	float z = abs(deck.y)*dimensions.y;
	float rib = smoothstep(0.02,0.05,abs(fract(x/0.46)-0.5));
	vec3 rubber = mix(vec3(0.009,0.015,0.026),vec3(0.036,0.057,0.086),rib);
	float chevron = abs(fract((x+z*0.48)/1.3)-0.5);
	float ink = (1.0-smoothstep(0.047,0.060,chevron)) * (1.0-smoothstep(0.50,0.53,z));
	ink += step(0.85,z)*step(z,0.919)*step(0.24,fract(x/0.65));
	ALBEDO = mix(rubber,stripe,ink);
	EMISSION = stripe * ink * 0.27;
	ROUGHNESS=0.85;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	track.material_override = mat
	return mat

static func dispatch(root: Node3D) -> Node3D:
	var port := S.joint(root, Vector3(END,0,0),"Dispatch")
	S.solid(port,Vector3(0,1.53,0),Vector3(2.16,3.06,3.08))
	S.box(port,Vector3(0.13,1.47,0),Vector3(1.88,2.82,2.73),BLACK)
	S.box(port,Vector3(0.29,1.44,0),Vector3(1.65,2.68,2.76),"008c81")
	for side in [-1,1]:
		S.box(port,Vector3(0,1.56,side*1.41),Vector3(2.22,3.01,0.29),MID)
		S.box(port,Vector3(0,1.74,side*1.573),Vector3(1.99,2.34,0.086),"069387")
		S.box(port,Vector3(0,0.28,side*1.49),Vector3(2.38,0.45,0.45),BLACK)
		S.box(port,Vector3(-1.083,1.64,side*1.28),Vector3(0.16,1.74,0.18),MILK)
		light(port,Vector3(-1.074,1.64,side*1.15),Vector3(0.11,1.74,0.09),"1affac")
	S.box(port,Vector3(0,2.68,0),Vector3(2.2,0.44,3.02),"069387")
	S.box(port,Vector3(0,3.00,0),Vector3(2.41,0.23,3.38),MILK)
	S.box(port,Vector3(0,3.178,0),Vector3(2.18,0.135,3.12),BLACK)
	S.box(port,Vector3(0,2.52,1.635),Vector3(1.98,0.50,0.101),BLACK)
	signboard(port,Vector3(0,2.52,1.7),"DISPATCH",0.277)
	S.tube(port,Vector3(0,1.60,1.677),Vector3(1.22,0.125,1.22),BLACK,Vector3(90,0,0))
	S.tube(port,Vector3(0,1.60,1.76),Vector3(1.04,0.06,1.04),GOLD,Vector3(90,0,0))
	signboard(port,Vector3(0,1.62,1.81),"$",0.79,BLACK)
	stripes(port,Vector3(0,0.67,1.625),1.91)
	S.batch(port)
	var lamp := S.joint(port,Vector3.UP*3.23,"Beacon")
	S.tube(lamp,Vector3.UP*0.04,Vector3(0.53,0.11,0.53),MID)
	light(lamp,Vector3.UP*0.19,Vector3(0.36,0.24,0.36),"23ff9d")
	return lamp

static func dropper(root: Node3D, index: int) -> Node3D:
	var tint: String = PAINT[index]
	var base := S.joint(root,Vector3(DROP_X[index],0,0),"Dropper"+str(index+1))
	S.solid(base,Vector3(0,1.86,-1.44),Vector3(1.46,3.72,0.75))
	S.solid(base,Vector3(0,3.32,-0.24),Vector3(2.04,1.42,2.25))
	S.box(base,Vector3(0,1.85,-1.45),Vector3(1.42,3.7,0.69),MID)
	S.box(base,Vector3(0,0.26,-1.45),Vector3(1.92,0.49,1.03),BLACK)
	for side in [-1,1]:
		S.tube(base,Vector3(0.73*side,2.0,-1.54),Vector3(0.24,3.48,0.24),tint)
		S.box(base,Vector3(0.58*side,2.43,-0.42),Vector3(0.16,1.60,0.22),SILVER,Vector3(48,0,0))
		S.box(base,Vector3(0.975*side,3.39,0),Vector3(0.19,0.91,1.43),MILK)
		S.box(base,Vector3(0.80*side,3.39,0.86),Vector3(0.19,0.81,0.18),MID)
		light(base,Vector3(0.8*side,3.44,0.96),Vector3(0.072,0.52,0.04),CYAN)
	S.box(base,Vector3(0,3.46,-0.22),Vector3(1.94,1.16,2.15),tint)
	S.box(base,Vector3(0,4.042,-0.23),Vector3(2.02,0.169,2.24),MILK)
	S.box(base,Vector3(0,4.18,-0.23),Vector3(1.76,0.122,1.99),MID)
	S.box(base,Vector3(0,3.401,0.87),Vector3(1.182,0.699,0.155),BLACK)
	signboard(base,Vector3(0,3.43,0.96),"D 0"+str(index+1),0.392).name = "OreLabel"
	S.box(base,Vector3(0,2.868,0),Vector3(1.93,0.235,1.71),BLACK)
	stripes(base,Vector3(0,2.88,0.869),1.78)
	S.batch(base)
	var piston := S.joint(base,Vector3(0,2.72,0),"Piston")
	S.tube(piston,Vector3.DOWN*0.06,Vector3(1.025,0.53,1.025),SILVER)
	S.box(piston,Vector3.DOWN*0.23,Vector3(1.29,0.232,1.27),BLACK)
	light(piston,Vector3.DOWN*0.335,Vector3(1.1,0.09,1.1),CYAN)
	return piston

static func gate(root: Node3D, index: int) -> Node3D:
	var body := S.joint(root,Vector3(GATE_X[index],0,0),"Scanner"+str(index+1))
	var tint: String = GATE[index]
	var glow: String = GLASS[index]
	for side in [-1,1]:
		S.solid(body,Vector3(0,1.5,side*1.29),Vector3(0.86,3,0.45),MID)
		S.box(body,Vector3(0,0.29,side*1.32),Vector3(1.14,0.56,0.642),BLACK)
		S.box(body,Vector3(0,1.46,side*1.48),Vector3(0.678,1.75,0.18),tint)
		S.box(body,Vector3(0,1.46,side*1.584),Vector3(0.346,1.27,0.06),BLACK)
		for n in range(4):
			light(body,Vector3(0,1.02+n*0.286,side*1.634),Vector3(0.21,0.153,0.05),glow)
		light(body,Vector3(0,1.705,side*1.055),Vector3(0.57,1.75,0.12),glow)
	S.solid(body,Vector3(0,2.86,0),Vector3(1.19,0.74,3.23),tint)
	S.box(body,Vector3(0,3.26,0),Vector3(1.24,0.10,3.3),MILK)
	S.box(body,Vector3(0,2.89,1.63),Vector3(1.00,0.579,0.118),BLACK)
	signboard(body,Vector3(0,2.90,1.71),"×3" if index==2 else "×2",0.47,glow)
	light(body,Vector3(0,2.456,0),Vector3(0.63,0.07,2.26),glow)
	S.batch(body)
	var scan := S.joint(body,Vector3.UP*1.8,"LightBar")
	light(scan,Vector3.ZERO,Vector3(0.08,0.043,2.08),glow)
	return scan

static func shipment(root: Node3D) -> Node3D:
	var parcel := S.joint(root,Vector3.ZERO,"Shipment")
	# Gate colours belong on the carrier rim so the gem stays identifiable.
	S.shape(parcel,"hex",Vector3(0,-0.25,0),Vector3(0.92,0.16,0.92),MID).name = "Rim"
	S.shape(parcel,"hex",Vector3(0,-0.16,0),Vector3(0.78,0.045,0.78),BLACK)
	var gems := S.joint(parcel,Vector3(0,-0.15,0),"Ore")
	for i in range(PAINT.size()):
		var cluster := S.joint(gems)
		G.crystal(cluster,i,Vector3.ZERO,0.86,0.51,Vector3(-7,15,-5))
		G.crystal(cluster,i,Vector3(-0.19,0,0.09),0.55,0.28,Vector3(13,7,21))
		G.crystal(cluster,i,Vector3(0.16,0,0.12),0.42,0.25,Vector3(23,17,-29))
		S.batch(cluster,false)
	light(parcel,Vector3(0,-0.25,0.436),Vector3(0.31,0.11,0.083),GOLD).name = "Express"
	return parcel

static func loading_belt(root: Node3D, material: ShaderMaterial) -> void:
	# Sold freight changes direction behind the dispatch booth. This second
	# conveyor shares the drive and shader with the main line.
	var lift := S.joint(root,Vector3(END,0,-1.51),"PriorityBelt")
	lift.rotation.y = PI/2
	var incline := S.joint(lift, Vector3.UP*HEIGHT,"Ramp")
	incline.rotation.z = atan(0.123)
	S.solid(incline,Vector3(4,-0.21,0),Vector3(8.1,0.42,1.41),BLACK)
	for side in [-1,1]:
		S.box(incline,Vector3(4,-0.034,side*0.73),Vector3(8.1,0.15,0.14),ORANGE)
		for i in range(6):
			var x := 0.43+i*1.44
			var h := HEIGHT-0.1+x*0.123
			S.box(lift,Vector3(x,h*0.5,side*0.62),Vector3(0.13,h,0.12),MID)
			S.box(lift,Vector3(x,0.119,side*0.62),Vector3(0.44,0.23,0.23),BLACK)
	var hold := S.joint(lift,Vector3(8.75,0,0),"AirCargo")
	S.solid(hold,Vector3(0,1.565,0),Vector3(1.92,3.13,2.21),MID)
	S.box(hold,Vector3(-0.964,2.258,0),Vector3(0.066,1.26,1.86),BLACK)
	S.box(hold,Vector3(0,3.16,0),Vector3(2.014,0.26,2.384),ORANGE)
	for side in [-1,1]:
		light(hold,Vector3(-1.01,2.29,0.90*side),Vector3(0.055,1.13,0.064),"25ffe4")
		S.box(hold,Vector3(-1,0.83,0.98*side),Vector3(0.10,1.51,0.15),SILVER)
	S.batch(hold)
	S.batch(lift)
	S.batch(incline)
	var tread := S.box(incline,Vector3(4,-0.045,0),Vector3(8.1,0.11,1.34),BLACK)
	tread.material_override = material

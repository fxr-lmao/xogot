@tool
extends RefCounted

# Suit colour, helmet stripe, scarf, helmet shell, instrument glow.
const PALETTES := [
	["Sunburst","ef7833","177871","e14439","fff2ca","73f3cc"],
	["Tidal","1dcfc4","1170ad","ffad26","e9faff","a2fff6"],
	["Comet","8d64f6","ff63ac","ff497a","eae1ff","50fcff"],
	["Blaze","f34145","253554","fbb328","ffefda","ffec66"],
	["Nightfall","345075","ff9644","2ddac7","233351","49f3ff"]
]
const NAVY := "142338"
const BOOT := "593a39"
const WHITE := "fff9e9"
const ALLOY := "ffbd49"
const DARK := "0a1829"
const SUIT := "@1"
const STRIPE := "@2"
const SCARF := "@3"
const SHELL := "@4"
const LIT := "@5"
const S = preload("res://world/shapes.gd")

# Assemble one opaque surface per animated part. The second doll in the
# fitting room reuses the same meshes with its own independent materials.
static var pieces := {}
static var primitives := {}
var paint := ShaderMaterial.new()
var glass := ShaderMaterial.new()
var index := 0
var vertex_count := 0
var builder: SurfaceTool
var piece_key := ""
var instrument: MeshInstance3D
var flares := []
var tails := []
var brush: Node3D
var sprout: Node3D
var lamp: Node3D
var band: StandardMaterial3D
var display_width := 0.0

func _init() -> void:
	paint.shader = preload("res://player/flight_suit.gdshader")
	glass.shader = preload("res://player/visor.gdshader")
	band = StandardMaterial3D.new()
	band.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	set_palette(0)

func set_palette(id: int) -> void:
	index = clampi(id,0,PALETTES.size()-1)
	var row: Array = PALETTES[index]
	for i in range(5):
		paint.set_shader_parameter(["flight","stripe","scarf","shell","led"][i],Color(row[i+1]))
	glass.set_shader_parameter("led",Color(row[5]))

func _start(key: String) -> void:
	piece_key = key
	vertex_count = 0
	if pieces.has(key):
		return
	builder = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)

func _finish(parent: Node3D) -> MeshInstance3D:
	if not pieces.has(piece_key):
		pieces[piece_key] = builder.commit()
		builder = null
	var obj := MeshInstance3D.new()
	obj.mesh = pieces[piece_key]
	obj.material_override = paint
	parent.add_child(obj)
	return obj

# A rounded profile gives the helmet, padded fabric and soles different
# silhouettes. Powered coordinates preserve the curve around each corner.
static func _pow(x: float, exponent: float) -> float:
	return signf(x)*pow(absf(x),exponent)

static func _profile(power: float, n: int) -> Array:
	var k := Vector2(power,n)
	if primitives.has(k):
		return primitives[k]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var ix := PackedInt32Array()
	var rows := n/2
	for i in range(rows+1):
		var lat := PI*(i/float(rows)-0.5)
		for j in range(n):
			var lon := TAU*j/n
			var q := Vector3(cos(lat)*cos(lon),sin(lat),cos(lat)*sin(lon))
			for d in range(3):
				if absf(q[d])<0.00001:
					q[d] = 0
			verts.append(Vector3(_pow(q.x,power),_pow(q.y,power),_pow(q.z,power))*0.5)
			norms.append(Vector3(_pow(q.x,2-power),_pow(q.y,2-power),_pow(q.z,2-power)).normalized())
			if i<rows:
				var a := i*n+j
				var b := i*n+(j+1)%n
				if i>0:
					ix.append_array(PackedInt32Array([a,b,a+n]))
				if i<rows-1:
					ix.append_array(PackedInt32Array([a+n,b,b+n]))
	primitives[k] = [verts,norms,ix]
	return primitives[k]

func _part(pos: Vector3, size: Vector3, color: String, exponent := 0.68, rot := Vector3.ZERO, n := 12) -> void:
	if not builder:
		return
	var src := _profile(exponent,n)
	var axis := Basis.from_euler(rot*PI/180.0)
	var selected := color.begins_with("@")
	var uv := Vector2(float(color.right(1)) if selected else 0.0,0)
	var tint := Color.WHITE if selected else Color(color)
	var offset := vertex_count
	for i in range(src[0].size()):
		builder.set_color(tint)
		builder.set_uv(uv)
		builder.set_normal((axis*(src[1][i]/size)).normalized())
		builder.add_vertex(pos+axis*(src[0][i]*size))
	for id in src[2]:
		builder.add_index(offset+id)
	vertex_count += src[0].size()

func _panel(pos: Vector3, size: Vector3, tint: String, rot := Vector3.ZERO) -> void:
	_part(pos,size,tint,0.28,rot,12)

func _disc(pos: Vector3, size: Vector3, tint: String) -> void:
	_part(pos,size,tint,0.77,Vector3.ZERO,20)

func build_body(waist: Node3D) -> void:
	_start("Jacket")
	_part(Vector3(0,0.058,0),Vector3(0.493,0.25,0.388),NAVY)
	_part(Vector3(0,0.303,0),Vector3(0.552,0.544,0.455),SUIT,0.79,Vector3.ZERO,20)
	_part(Vector3(0,0.117,0),Vector3(0.52,0.104,0.443),BOOT,0.55,Vector3.ZERO,16)
	_panel(Vector3(0,0.116,-0.228),Vector3(0.135,0.087,0.042),ALLOY)
	_panel(Vector3(0,0.116,-0.253),Vector3(0.076,0.036,0.013),LIT)
	_panel(Vector3(0,0.291,-0.22),Vector3(0.022,0.264,0.015),NAVY)
	for side in [-1,1]:
		_part(Vector3(side*0.167,0.328,-0.166),Vector3(0.074,0.363,0.083),NAVY,0.45,Vector3(7,0,side*-9))
		_panel(Vector3(side*0.163,0.302,-0.211),Vector3(0.071,0.055,0.021),ALLOY)
		_panel(Vector3(0.213*side,0.113,-0.134),Vector3(0.099,0.116,0.099),NAVY,Vector3(0,-side*24,0))
	# Wing insignia and enamel disc.
	for side in [-1,1]:
		for i in range(2):
			_panel(Vector3((0.078-i*0.014)*side,0.362-i*0.038,-0.222),Vector3(0.101-i*0.019,0.025,0.024),WHITE,Vector3(0,-side*11,side*21))
	_disc(Vector3(0,0.35,-0.242),Vector3(0.084,0.084,0.022),NAVY)
	_disc(Vector3(0,0.35,-0.255),Vector3(0.049,0.049,0.014),LIT)
	# Two folds around the collar and a knot at the side of the pack.
	_part(Vector3(0,0.504,0.002),Vector3(0.591,0.172,0.554),SCARF,0.72,Vector3(0,0,-7),20)
	_part(Vector3(0,0.47,-0.021),Vector3(0.573,0.103,0.546),SCARF,0.76,Vector3(5,0,9),20)
	_part(Vector3(-0.231,0.486,0.164),Vector3(0.163,0.149,0.17),SCARF)
	# A leather satchel with a rolled blanket, brass buckles and leaf badge.
	_panel(Vector3(0,0.253,0.269),Vector3(0.487,0.39,0.268),"583637")
	_panel(Vector3(0,0.245,0.319),Vector3(0.461,0.352,0.233),"b65c2b")
	_panel(Vector3(0,0.316,0.419),Vector3(0.464,0.164,0.078),"e49042")
	_panel(Vector3(0,0.28,0.459),Vector3(0.117,0.17,0.031),"754134")
	_disc(Vector3(0,0.26,0.48),Vector3(0.09,0.09,0.025),ALLOY)
	_part(Vector3(0,0.463,0.32),Vector3(0.613,0.152,0.16),STRIPE,0.69)
	for d in [-1,1]:
		_panel(Vector3(0.156*d,0.224,0.442),Vector3(0.046,0.309,0.043),BOOT)
		_panel(Vector3(0.156*d,0.279,0.466),Vector3(0.063,0.054,0.021),ALLOY)
		_part(Vector3(0.156*d,0.46,0.32),Vector3(0.055,0.166,0.174),BOOT,0.42)
		_disc(Vector3(0.301*d,0.463,0.32),Vector3(0.026,0.10,0.11),SHELL)
		_part(Vector3(0.237*d,0.185,0.26),Vector3(0.108,0.19,0.148),STRIPE,0.48)
	_finish(waist)
	brush = S.joint(waist,Vector3(0,-0.012,0.132),"Brush")
	_start("FoxTail")
	_part(Vector3(0,0,0.22),Vector3(0.185,0.18,0.45),SUIT,1.0,Vector3(24,0,0))
	_part(Vector3(0,-0.076,0.456),Vector3(0.26,0.243,0.411),SUIT,0.88)
	_part(Vector3(0,-0.013,0.641),Vector3(0.225,0.212,0.317),SHELL,1.0,Vector3(-33,0,0))
	_part(Vector3(0,0.067,0.738),Vector3(0.116,0.134,0.214),SHELL,1.22,Vector3(-45,0,0))
	_finish(brush)
	instrument = S.box(waist,Vector3(0,0.151,0.44),Vector3(0.258,0.03,0.016),"ffffff")
	instrument.material_override = band
	instrument.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1,1]:
		var jet := S.joint(waist,Vector3(side*0.229,0.059,0.278),"Exhaust")
		_start("Flame")
		_part(Vector3(0,-0.103,0),Vector3(0.092,0.252,0.094),LIT,1.27)
		_part(Vector3(0,-0.278,0),Vector3(0.047,0.081,0.048),LIT,1.14)
		_finish(jet).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flares.append(jet)
	for j in range(2):
		var flap := S.joint(waist,Vector3(-0.234,0.468,0.212),"Silk")
		tails.append(flap)
		_start("Scarf"+str(j))
		var length := 0.42-j*0.102
		_panel(Vector3(0,0,length/2),Vector3(0.116-j*0.027,0.044,length),SCARF)
		_panel(Vector3(0,0,length-0.063),Vector3(0.117-j*0.026,0.049,0.026),WHITE)
		_finish(flap)

func build_helmet(helmet: Node3D) -> void:
	_start("FoxHood")
	_part(Vector3.ZERO,Vector3(0.796,0.644,0.7),SUIT,0.82,Vector3.ZERO,28)
	for d in [-1,1]:
		# Two-tone ears, tufts on the cheeks and a pale muzzle.
		var axis := Vector3(-8,0,-d*25)
		_part(Vector3(0.288*d,0.243,0),Vector3(0.248,0.411,0.214),BOOT,1.03,axis,16)
		_part(Vector3(0.277*d,0.228,0.026),Vector3(0.241,0.327,0.211),SUIT,0.95,axis,16)
		_part(Vector3(0.296*d,0.255,-0.07),Vector3(0.142,0.253,0.137),"ffae8c",1.0,axis,16)
		_part(Vector3(0.328*d,-0.106,-0.074),Vector3(0.269,0.206,0.389),SHELL,1.16,Vector3(0,d*23,d*21))
		_part(Vector3(0.3*d,-0.178,-0.05),Vector3(0.259,0.168,0.334),SHELL,1.2,Vector3(0,d*20,-d*8))
		_part(Vector3(0.179*d,-0.121,-0.243),Vector3(0.395,0.321,0.23),SHELL,0.97,Vector3(0,d*-27,d*18),20)
		_part(Vector3(0.168*d,0.134,-0.315),Vector3(0.091,0.037,0.045),SHELL,0.86,Vector3(0,d*-27,d*-16))
		_part(Vector3(0.081*d,-0.142,-0.339),Vector3(0.22,0.188,0.16),SHELL,0.93,Vector3.ZERO,20)
	_part(Vector3(0,-0.089,-0.414),Vector3(0.112,0.076,0.063),DARK,0.94)
	_part(Vector3(0,-0.178,-0.389),Vector3(0.104,0.065,0.062),"692937",0.96)
	# Headband visible from behind the chase camera.
	_part(Vector3(0,0.094,0.038),Vector3(0.789,0.086,0.692),STRIPE,0.59,Vector3(-8,0,0),28)
	_panel(Vector3(0,0.136,0.375),Vector3(0.122,0.106,0.022),"7c4632")
	_disc(Vector3(0,0.138,0.39),Vector3(0.065,0.067,0.014),ALLOY)
	_finish(helmet)
	sprout = S.joint(helmet,Vector3(0,0.296,0.032),"Seedling")
	_start("Sprout")
	_part(Vector3(0,0.066,0),Vector3(0.038,0.174,0.037),"40763b")
	for d in [-1,1]:
		_part(Vector3(0.082*d,0.162+d*0.019,0),Vector3(0.247,0.088,0.157),"8fdf46" if d==1 else "55c358",1.24,Vector3(9,15,d*31+8),16)
	_finish(sprout)
	_start("Eyes")
	for d in [-1,1]:
		_disc(Vector3(0.155*d,0,-0.331),Vector3(0.104,0.139,0.054),DARK)
	_finish(helmet).material_override = glass
	lamp = S.joint(helmet,Vector3(0,0.193,-0.284),"Headlamp")
	_start("Lamp")
	_panel(Vector3.ZERO,Vector3(0.222,0.111,0.132),NAVY)
	_panel(Vector3(0,0,-0.062),Vector3(0.191,0.089,0.031),SUIT)
	_panel(Vector3(0,0,-0.082),Vector3(0.141,0.056,0.015),LIT)
	_finish(lamp)
	# A single, short-range light catches the faces of nearby rocks.
	var beam := SpotLight3D.new()
	beam.position = Vector3(0,0,-0.12)
	beam.rotation.x = -0.43
	beam.light_color = Color("c6edff")
	beam.light_energy = 1.38
	beam.spot_range = 4.5
	beam.spot_angle = 42.0
	beam.spot_angle_attenuation = 0.86
	beam.shadow_enabled = false
	lamp.add_child(beam)
	lamp.hide()

func build_side(i: int, arm: Node3D, elbow: Node3D, thigh: Node3D, shin: Node3D, foot: Node3D) -> void:
	var side := 2*i-1
	_start("Sleeve"+str(i))
	_part(Vector3(0,-0.104,0),Vector3(0.22,0.344,0.23),SUIT)
	_part(Vector3(0.018*side,-0.032,0),Vector3(0.219,0.173,0.249),SHELL,0.74)
	_part(Vector3(0,-0.136,0),Vector3(0.224,0.043,0.238),STRIPE,0.5)
	_panel(Vector3(0.119*side,-0.027,0),Vector3(0.018,0.06,0.08),STRIPE,Vector3(22,0,0))
	_finish(arm)
	_start("Glove"+str(i))
	_part(Vector3(0,-0.082,0),Vector3(0.202,0.267,0.215),SUIT)
	_part(Vector3(0,-0.155,0),Vector3(0.212,0.097,0.224),NAVY,0.44)
	_part(Vector3(0,-0.182,0),Vector3(0.218,0.031,0.224),ALLOY,0.6)
	_part(Vector3(0,-0.26,0),Vector3(0.202,0.213,0.223),BOOT,0.68)
	_part(Vector3(-0.048*side,-0.237,-0.085),Vector3(0.117,0.129,0.108),NAVY)
	_panel(Vector3(side*0.085,-0.252,0),Vector3(0.048,0.102,0.138),SHELL)
	_finish(elbow)
	_start("Thigh"+str(i))
	_part(Vector3(0,-0.156,0),Vector3(0.239,0.468,0.26),BOOT)
	_panel(Vector3(0.1*side,-0.15,0),Vector3(0.069,0.142,0.183),NAVY)
	_panel(Vector3(0.135*side,-0.123,0),Vector3(0.015,0.033,0.139),SUIT)
	_finish(thigh)
	_start("Shin")
	_part(Vector3(0,-0.164,0),Vector3(0.201,0.419,0.229),NAVY)
	_part(Vector3(0,-0.028,-0.094),Vector3(0.193,0.172,0.114),BOOT)
	_panel(Vector3(0,-0.037,-0.147),Vector3(0.114,0.024,0.021),SUIT)
	_part(Vector3(0,-0.215,0),Vector3(0.214,0.121,0.238),SHELL,0.54)
	_part(Vector3(0,-0.2,0),Vector3(0.222,0.046,0.249),STRIPE,0.62)
	_finish(shin)
	_start("Boot")
	_part(Vector3(0,0.022,-0.05),Vector3(0.254,0.215,0.374),BOOT,0.6)
	_panel(Vector3(0,-0.047,-0.052),Vector3(0.259,0.052,0.389),"db9148")
	_panel(Vector3(0,-0.079,-0.052),Vector3(0.25,0.036,0.378),DARK)
	_panel(Vector3(0,0.026,-0.205),Vector3(0.214,0.079,0.069),BOOT)
	_panel(Vector3(0,0.001,0.13),Vector3(0.166,0.069,0.037),SUIT)
	_finish(foot)

func gauge(amount: int, capacity: int) -> void:
	display_width = clampf(float(amount)/capacity,0.0,1.0)

func animate(clock: float, speed: float, tuck: float, squat: float, vy: float, impact: float, mining: bool) -> void:
	var airflow := clampf(speed/6.0+tuck*0.58,0.0,1.0)
	brush.rotation.y = 0.76+sin(clock*(2.5+airflow*3.0))*0.39
	brush.rotation.x = -0.14-0.25*squat+0.094*sin(clock*4.2)
	sprout.rotation.z = 0.13*sin(clock*3.6)+0.12*airflow*cos(clock*10.0)
	sprout.rotation.x = 0.36*airflow
	instrument.visible = mining
	for i in range(2):
		var wave := sin(clock*(5.5+4*airflow)+i*2)
		tails[i].rotation = Vector3(0.94-0.94*airflow+0.23*wave-0.69*squat,-0.71+0.39*i+0.109*wave,0.27+i*0.46)
		var length := tuck*clampf(vy*0.28+0.33,0.0,1.0)
		flares[i].visible = length>0.05
		flares[i].scale.y = maxf(0.02,length*(0.85+0.138*sin(clock*34+i)))
	lamp.visible = mining
	var blink := smoothstep(0.026,0.102,absf(fmod(clock+1.2,3.72)-2.4))
	glass.set_shader_parameter("open",maxf(0.095,blink*(1-impact*3)))
	var fill := 1.0 if not mining else maxf(0.052,display_width)
	instrument.scale.x = 0.258*fill
	instrument.position.x = (fill-1)*0.129
	band.albedo_color = Color("ffb43f").lerp(Color("ff7041"),0.5+0.5*sin(clock*6)) if mining and display_width>=1 else Color(PALETTES[index][5])

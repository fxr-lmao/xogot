extends Node3D
const S = preload("res://world/shapes.gd")
const GREEN := Color("22ff86")
const RED := Color("ff274c")
const RADIUS := 1.08
var lane := 0
var affordable := false
var occupied := false
var offer: Array = []
var initialized := false
var cap: Node3D
var neon := StandardMaterial3D.new()
var halo := ShaderMaterial.new()
var top: MeshInstance3D
var time := 0.0
var rise := 0.0

func _ready() -> void:
	# Fixed rim and illuminated pressure plate, with a ground halo that
	# works even if postprocessing is disabled on the device.
	S.tube(self,Vector3.UP*0.066,Vector3(2.44,0.10,2.44),"192b43")
	S.tube(self,Vector3.UP*0.119,Vector3(2.29,0.048,2.29),"9aafc1")
	neon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	neon.emission_enabled = true
	neon.emission_energy_multiplier = 0.32
	_lit(S.tube(self,Vector3.UP*0.147,Vector3(2.20,0.026,2.20),"ffffff"))
	S.tube(self,Vector3.UP*0.163,Vector3(2.10,0.02,2.10),"12243c")
	cap = S.joint(self,Vector3.UP*0.16,"Switch")
	top = S.tube(cap,Vector3.UP*0.08,Vector3(1.92,0.152,1.92),"ffffff")
	top.material_override = StandardMaterial3D.new()
	_lit(S.tube(cap,Vector3.UP*0.159,Vector3(1.90,0.028,1.90),"ffffff"))
	S.tube(cap,Vector3.UP*0.176,Vector3(1.59,0.012,1.59),"fffbe3")
	_lit(S.tube(cap,Vector3.UP*0.184,Vector3(1.50,0.011,1.50),"ffffff"))
	for i in range(2):
		S.box(cap,Vector3.UP*0.20,Vector3(0.79,0.029,0.16),"fffefd",Vector3(0,90*i,0))
	for k in range(8):
		var a := k*PI/4
		S.box(self,Vector3(1.146*cos(a),0.141,1.146*sin(a)),Vector3(0.15,0.059,0.167),"253c56",Vector3(0,-k*45,0))
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform vec3 tint : source_color;
void fragment(){
	float d = distance(UV,vec2(0.5))*4.8;
	float fade = 1.0 - smoothstep(0.88,2.34,d);
	ALBEDO = tint;
	ALPHA = fade*fade*(0.65+0.16*sin(TIME*4.8));
}"""
	halo.shader = shader
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.scale = Vector3(2.4,1,2.4)
	plane.material_override = halo
	plane.position.y = 0.042
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)

func _lit(part: MeshInstance3D) -> void:
	part.material_override = neon

func sync(book) -> void:
	offer = book.offer(lane)
	visible = not offer.is_empty()
	if not visible:
		return
	var can: bool = book.cash >= offer[2]
	if initialized and affordable == can:
		return
	affordable = can
	initialized = true
	var hue := GREEN if can else RED
	neon.albedo_color = hue
	neon.emission = hue
	top.material_override.albedo_color = Color("06aa54") if can else Color("cb1238")
	halo.set_shader_parameter("tint",hue)
	rise = 1.0

func entered(pilot: CharacterBody3D) -> bool:
	# Require a new footfall for every purchase, even when the next one is
	# already affordable or the player was waiting for a delivery here.
	var relative := pilot.global_position - global_position
	var distance := Vector2(relative.x,relative.z).length()
	if distance > RADIUS+0.16 or absf(relative.y)>0.8:
		occupied = false
	if not visible or occupied or not pilot.is_on_floor() or absf(relative.y)>0.33 or distance>RADIUS:
		return false
	occupied = true
	return true

func _process(dt: float) -> void:
	if not visible:
		return
	time += dt
	rise = maxf(0.0,rise-dt*2.8)
	cap.position.y = lerpf(cap.position.y,0.035 if occupied else 0.16,1.0-exp(-18.0*dt))
	neon.emission_energy_multiplier = 0.28+0.16*sin(time*4.8)+rise*0.7

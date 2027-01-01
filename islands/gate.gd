extends Node3D
const S = preload("res://world/shapes.gd")
const G = preload("res://mining/gems.gd")
const M = preload("res://tycoon/machines.gd")
const NAMES := ["Driftgarden","Kite Island"]
const COLORS := ["58f7ae","ffbc47"]
const GLYPH := [0,2]
var destination := 0
var crown: Node3D
var shimmer: Node3D
var clock := 0.0
var current := ShaderMaterial.new()
var through := false

# Intersect the actual eye-to-character segment with the portal disk.
# The frame, rim and sign stay solid even directly behind the exit.
func clear_sight(eye: Vector3,focus: Vector3) -> void:
	var a := to_local(eye)
	var b := to_local(focus)
	var overlaps := false
	if a.z*b.z<=0 and not is_equal_approx(a.z,b.z):
		var hit := a.lerp(b,a.z/(a.z-b.z))
		overlaps = Vector2(hit.x,hit.y-1.52).length()<1.55
	if through!=overlaps:
		through = overlaps
		current.set_shader_parameter("through",through)

func build(target: int) -> void:
	destination = target
	var ink: String = COLORS[target]
	var frame := S.joint(self)
	var mid := Vector3.UP*1.52
	crown = S.joint(self,mid)
	shimmer = S.joint(self,mid)
	S.shape(frame,"hex",Vector3.UP*0.061,Vector3(3.62,0.12,2.35),"254356")
	S.shape(frame,"hex",Vector3.UP*0.128,Vector3(3.35,0.045,2.18),"59717c")
	for i in range(24):
		var angle := i*TAU/24.0
		var ray := Vector3.UP.rotated(Vector3.BACK,angle)
		var rot := Vector3(0,0,rad_to_deg(angle))
		var large := i%3==0
		S.box(frame,mid+ray*1.47,Vector3(0.386,0.4 if large else 0.29,0.61 if large else 0.42),"f5d48a" if large else "273552",rot)
		M.light(frame,mid+ray*1.32,Vector3(0.36,0.058,0.49),ink,rot)
		if large:
			S.box(frame,mid+ray*1.49+Vector3.BACK*0.305,Vector3(0.23,0.26,0.044),"63435b",rot)
			M.light(frame,mid+ray*1.49+Vector3.BACK*0.345,Vector3(0.115,0.115,0.045),ink,rot+Vector3(0,0,45))
		M.light(shimmer,ray*1.2+Vector3.BACK*0.103,Vector3(0.23 if i%3 else 0.06,0.045,0.028),ink,rot)
	for d in [-1,1]:
		S.solid(frame,Vector3(1.48*d,0.54,0),Vector3(0.48,1.08,0.64),"354866")
		S.box(frame,Vector3(1.48*d,0.24,0),Vector3(0.68,0.38,0.85),"eab85e")
		G.crystal(frame,GLYPH[target],Vector3(1.72*d,0.27,0),0.93,0.41,Vector3(0,0,-21*d))
		G.crystal(frame,GLYPH[target],Vector3(1.78*d,0.23,0.15),0.67,0.26,Vector3(23,0,-42*d))
	G.crystal(crown,GLYPH[target],Vector3.UP*1.62,0.53,0.35)
	G.halo(crown,Vector3.UP*1.85,1.8,ink,0.84)
	G.halo(frame,Vector3.UP*0.164,4,ink,0.63,true)
	S.batch(frame)
	S.batch(shimmer,false)
	var surface := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.64,2.64)
	surface.mesh = quad
	surface.position = mid
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := current
	mat.shader = preload("res://islands/current.gdshader")
	mat.set_shader_parameter("tint",Color(ink))
	surface.material_override = mat
	add_child(surface)
	var label := M.signboard(self,Vector3(0,4.17,0),NAMES[target],0.5,"fffce1")
	label.font = preload("res://interface/fredoka/Fredoka.ttf")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 18
	label.outline_modulate = Color("1b2942")
	label.visibility_range_end = 60.0

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	clock += dt
	shimmer.rotate_z(dt*0.56)
	crown.position.y = 1.55+0.093*sin(clock*2.65)
	crown.rotate_y(dt*1.4)

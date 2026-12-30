@tool
extends Node3D

# A faceted, double-sided 3D star with a slightly darker gold rim.
var time := 0.0
var home_y := 0.0
var taken := false

func _ready() -> void:
	home_y = position.y
	time = position.z * 0.4
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	surf.set_smooth_group(-1)
	var ring := PackedVector2Array()
	for i in range(10):
		ring.append(Vector2.UP.rotated(PI + i * PI/5) * (0.455 if i%2==0 else 0.246))
	for i in range(10):
		var p := ring[i]
		var q := ring[(i+1)%10]
		var a := Vector3(p.x,p.y,0.052)
		var b := Vector3(q.x,q.y,0.052)
		var c := Vector3(p.x,p.y,-0.052)
		var d := Vector3(q.x,q.y,-0.052)
		for vert in [Vector3(0,0,0.19),a,b,Vector3(0,0,-0.19),d,c,a,c,b,b,c,d]:
			surf.add_vertex(vert)
	surf.generate_normals()
	var jewel := MeshInstance3D.new()
	jewel.mesh = surf.commit()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffbb11")
	gold.emission_enabled = true
	gold.emission = Color("ff9700")
	gold.emission_energy_multiplier = 0.36
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	jewel.material_override = gold
	add_child(jewel)
	if not Engine.is_editor_hint():
		add_to_group("stars")

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or taken:
		return
	time += delta
	position.y = home_y + sin(time*2.5)*0.11
	var view := get_viewport().get_camera_3d()
	if view:
		var toward := view.global_position - global_position
		rotation.y = atan2(toward.x,toward.z) + sin(time*1.8)*0.45

func collect() -> void:
	taken = true
	var tween := create_tween().set_parallel()
	tween.tween_property(self,"position:y",position.y+0.92,0.32).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self,"rotation:y",rotation.y+TAU,0.32)
	tween.tween_property(self,"scale",Vector3.ONE*0.01,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(hide)

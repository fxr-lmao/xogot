extends CharacterBody3D

# Each height is the full size of the physics capsule, including both caps.
const HEIGHT := {"Idle": 1.86, "Walk": 1.80, "Run": 1.70, "Jump": 1.53, "Crouch": 1.22}
const GRAVITY := 22.0
signal landed_hard(point: Vector3)
signal took_off
@export_range(1, 8, 0.1) var walk_speed := 3.2
@export_range(4, 15, 0.1) var run_speed := 7.2
@export_range(0.5, 4, 0.1) var crouch_speed := 1.9
@export_range(3, 12, 0.1) var jump_speed := 8.0
@export var default_pitch := -0.47
@export_range(2, 9, 0.1) var camera_distance := 4.65
@onready var hitbox: CollisionShape3D = $Hitbox
@onready var capsule: CapsuleShape3D = hitbox.shape
@onready var rig = $Rig
@onready var pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/View
var controls
var sensitivity := 1.0
var state := "Idle"
var speed := 0.0
var yaw := 0.0
var pitch := -0.47
var spawn: Vector3
var blocked := false
var coyote_time := 0.0
var jump_queue := 0.0
var arm_length := 4.65
var low_camera := false
var camera_duck := 0.0
var stand_probe := CapsuleShape3D.new()
var camera_probe := SphereShape3D.new()
var lines := ImmediateMesh.new()
var outline := MeshInstance3D.new()
var ink := StandardMaterial3D.new()

func _ready() -> void:
	spawn = position
	stand_probe.radius = capsule.radius
	camera_probe.radius = 0.14
	outline.mesh = lines
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outline.visible = false
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.no_depth_test = true
	ink.albedo_color = Color("20ffee")
	hitbox.add_child(outline)
	_camera_step(1.0)

func reset() -> void:
	reset_at(spawn,0.0)

func reset_at(at: Vector3,heading: float) -> void:
	position = at
	velocity = Vector3.ZERO
	rig.rotation.y = heading-0.78 if rig.equipped>=0 else heading
	yaw = heading
	pitch = -0.413 if rig.equipped>=0 else default_pitch
	speed = 0.0
	camera_duck = 0.0
	capsule.height = HEIGHT.Idle
	hitbox.position.y = capsule.height*0.5
	jump_queue = 0.0
	coyote_time = 0.0
	arm_length = camera_distance
	state = "Idle"
	blocked = false
	low_camera = false
	pivot.position.y = 1.18 if rig.equipped>=0 else 1.53
	controls.clear_input()
	_camera_step(1.0)

func _physics_process(delta: float) -> void:
	if not controls:
		return
	if controls.respawn or global_position.y < -6.0:
		reset()
		return
	if controls.modal():
		# Freeze the pilot, including residual slide or belt motion. Production
		# keeps ticking and airborne motion resumes when the menu closes.
		jump_queue = 0.0
		velocity.x = 0.0
		velocity.z = 0.0
		speed = 0.0
		rig.animate(delta,state,0.0,velocity.y,capsule.height)
		return
	yaw -= controls.look.x * 0.005*sensitivity
	pitch = clampf(pitch - controls.look.y * 0.004*sensitivity, -1.18, 0.42)
	controls.look = Vector2.ZERO
	var movement: Vector2 = controls.movement()
	var direction := Vector3(movement.x, 0, movement.y).rotated(Vector3.UP, yaw)
	var grounded := is_on_floor()
	coyote_time = 0.10 if grounded else maxf(0.0, coyote_time - delta)
	jump_queue = 0.14 if controls.jump else maxf(0.0, jump_queue - delta)
	controls.jump = false

	var duck: bool = controls.ducking()
	var running: bool = controls.running()
	var requested := "Idle"
	if movement.length_squared() > 0.001 and (not is_on_wall() or speed > 0.1):
		requested = "Run" if running else "Walk"
	# Don't let the head clip through a roof when leaving crouch or landing.
	blocked = not duck and capsule.height < HEIGHT[requested] and not _fits(HEIGHT[requested])
	duck = duck or blocked
	var takeoff := jump_queue > 0.0 and coyote_time > 0.0 and not duck
	if takeoff:
		took_off.emit()
		velocity.y = jump_speed
		jump_queue = 0.0
		coyote_time = 0.0
	elif not grounded:
		velocity.y = maxf(velocity.y - GRAVITY * delta, -33.0)
	var target_speed := crouch_speed if duck else (run_speed if running else walk_speed)
	var target := direction * target_speed
	var flat := Vector3(velocity.x, 0, velocity.z)
	var accel := 35.0 if grounded else 13.0
	flat = flat.move_toward(target, accel * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if direction.length_squared() > 0.001:
		var heading := atan2(-direction.x, -direction.z)
		rig.rotation.y = lerp_angle(rig.rotation.y, heading, 1.0 - exp(-19.0 * delta))
	var airborne := not grounded or takeoff
	state = "Crouch" if duck else ("Jump" if airborne else requested)
	_resize(delta)
	var previous_y := velocity.y
	move_and_slide()
	var relative_motion := get_real_velocity() - get_platform_velocity()
	speed = Vector2(relative_motion.x,relative_motion.z).length()
	if movement.is_zero_approx() and velocity.length_squared()<0.001:
		speed = 0.0
	var landed := is_on_floor() and not grounded and previous_y < -2.0
	if landed:
		rig.land(-previous_y)
		if previous_y < -4.0:
			landed_hard.emit(global_position)
	if not duck:
		state = requested if is_on_floor() else "Jump"
		if is_on_floor() and speed < 0.1 and not takeoff:
			state = "Idle"
	rig.animate(delta, state, speed, velocity.y, capsule.height)
	_camera_step(delta)
	outline.visible = controls.show_hitbox and rig.visible
	if outline.visible:
		_draw_capsule()

func _fits(h: float) -> bool:
	# Ignore the floor contact by checking only the newly occupied head space.
	# A vertical sweep of the top hemisphere covers the added cylinder as well.
	var radius := capsule.radius
	var gap := h - capsule.height
	if gap < 0.0001:
		return true
	stand_probe.height = 2 * radius + gap
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = stand_probe
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (capsule.height - radius + gap * 0.5))
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _resize(delta: float) -> void:
	var goal := float(HEIGHT[state])
	var rate := 3.2 if state == "Crouch" or capsule.height<1.51 else 5.6
	var h := move_toward(capsule.height, goal, delta * rate)
	if h > capsule.height and not _fits(h):
		return
	capsule.height = h
	hitbox.position.y = 0.5 * h

func _camera_step(delta: float) -> void:
	# The pilot clears a tunnel before the camera does. Keep looking through
	# its opening until there is room to lift the whole camera arm.
	if state == "Crouch":
		low_camera = true
	elif low_camera:
		var roof := PhysicsShapeQueryParameters3D.new()
		roof.shape = camera_probe
		roof.transform = Transform3D(Basis.IDENTITY,global_position + Vector3.UP*1.53)
		roof.motion = Vector3.BACK.rotated(Vector3.UP,yaw) * (camera_distance + 0.1)
		roof.collision_mask = 1
		low_camera = get_world_3d().direct_space_state.cast_motion(roof)[0] < 1.0
	var focus := 0.70 if low_camera else (1.18 if rig.equipped>=0 else 1.53)
	pivot.position.y = minf(lerpf(pivot.position.y, focus, 1.0 - exp(-12 * delta)), capsule.height - 0.20)
	camera_duck = lerpf(camera_duck,1.0 if low_camera else 0.0,1-exp(-14.0*delta))
	var tilt := lerpf(pitch,maxf(pitch*0.28,-0.078),camera_duck) if pitch<0 else pitch
	pivot.rotation = Vector3(tilt, yaw, 0.0)
	var sweep := PhysicsShapeQueryParameters3D.new()
	sweep.shape = camera_probe
	sweep.transform = Transform3D(Basis.IDENTITY, pivot.global_position)
	sweep.motion = pivot.global_basis.z * camera_distance
	sweep.collision_mask = 1
	var safe := get_world_3d().direct_space_state.cast_motion(sweep)[0] * camera_distance
	arm_length = minf(safe, lerpf(arm_length, camera_distance, 1.0 - exp(-8.0 * delta)))
	camera.position = Vector3(0, 0, maxf(arm_length - 0.035, 0.06))
	camera.rotation = Vector3((0.084 if rig.equipped>=0 else 0.112)*(1.0-camera_duck)*smoothstep(1.55,4.0,arm_length),0,0)
	camera.fov = lerpf(camera.fov, 66.0 if state == "Run" else 61.0, 1.0 - exp(-6.0 * delta))
	# An obstruction behind the pilot only matters in the chase view.
	rig.visible = arm_length > 1.48 or not camera.current

func _draw_capsule() -> void:
	var r := capsule.radius
	var y := capsule.height * 0.5 - r
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_LINES, ink)
	for side in [-1.0, 1.0]:
		for i in range(32):
			for j in [i, i + 1]:
				var angle: float = j * TAU / 32
				lines.surface_add_vertex(Vector3(r * cos(angle), y * side, r * sin(angle)))
		for k in range(4):
			var axis := Vector3.RIGHT.rotated(Vector3.UP, k * PI * 0.5)
			lines.surface_add_vertex(axis * r)
			lines.surface_add_vertex(axis * r + Vector3.UP * side * y)
			for i in range(10):
				for j in [i, i + 1]:
					var angle: float = j * PI / 20
					lines.surface_add_vertex(axis * cos(angle) * r + Vector3.UP * side * (y + sin(angle) * r))
	lines.surface_end()

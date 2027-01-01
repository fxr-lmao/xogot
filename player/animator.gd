@tool
extends Node3D

# The rig faces -Z. Poses blend in real time and the gait tracks distance
# travelled so the boots stop cycling against a wall.
const S = preload("res://world/shapes.gd")
var suit := preload("res://player/suit.gd").new()
var waist: Node3D
var helmet: Node3D
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var clock := 0.0
var step := 0.0
var pace := 0.0
var sprint := 0.0
var tuck := 0.0
var squat := 0.0
var impact := 0.0
var tool: Node3D
var equipped := -1
var swing_phase := -1.0

func equip(level: int) -> void:
	if level == equipped:
		return
	if tool:
		tool.free()
		tool = null
	equipped = level
	swing_phase = -1.0
	if level >= 0:
		tool = preload("res://mining/pickaxe.gd").new()
		add_child(tool)
		tool.build(level)

func set_astronaut(space: bool) -> void:
	if suit.astronaut==space:
		return
	var palette := suit.index
	var amount := suit.display_width
	waist.free()
	for limbs in [thighs,shins,boots]:
		for limb in limbs:
			limb.free()
		limbs.clear()
	arms.clear()
	elbows.clear()
	suit = preload("res://player/suit.gd").new(space)
	suit.display_width = amount
	suit.set_palette(palette)
	_assemble()

func _ready() -> void:
	_assemble()

func _assemble() -> void:
	waist = S.joint(self, Vector3.ZERO, "Spine")
	suit.build_body(waist)
	helmet = S.joint(waist,Vector3(0,0.80,0),"Helmet")
	suit.build_helmet(helmet)
	for i in range(2):
		var side := 2*i-1
		var arm := S.joint(waist,Vector3(0.301*side,0.421,0),"Shoulder")
		var elbow := S.joint(arm,Vector3(0,-0.235,0),"Elbow")
		arms.append(arm)
		elbows.append(elbow)
		thighs.append(S.joint(self,Vector3.ZERO,"Thigh"))
		shins.append(S.joint(self,Vector3.ZERO,"Shin"))
		boots.append(S.joint(self,Vector3.ZERO,"Boot"))
		suit.build_side(i,arm,elbow,thighs[i],shins[i],boots[i])
	animate(0.0,"Idle",0.0,0.0,1.86)

func land(drop_speed: float) -> void:
	impact = clampf(drop_speed * 0.015, 0.0, 0.16)

func animate(dt: float, state: String, speed: float, vy: float, height: float) -> void:
	clock += dt
	suit.animate(dt,clock,speed,tuck,squat,vy,impact,equipped>=0)
	var blend := 1.0 - exp(-18.0 * dt)
	pace = lerpf(pace, clampf(speed / 1.35, 0, 1), blend)
	sprint = lerpf(sprint, 1.0 if state == "Run" else 0.0, blend)
	# Follow the shrinking capsule and ease into the pose at both ends.
	var lowering := 1.0 - smoothstep(1.22,1.77,height)
	var crouch_target := lowering if state == "Crouch" or (squat>0.01 and state!="Jump") else 0.0
	squat = lerpf(squat,crouch_target,1.0-exp(-28.0*dt))
	tuck = lerpf(tuck, 1.0 if state == "Jump" else 0.0, blend)
	impact = move_toward(impact, 0.0, dt * 0.72)
	var stride := 0.33 + sprint * 0.136 - squat * 0.121
	step += minf(speed, 8.0) * dt * PI / (2.0 * stride) * (1.0 - tuck)
	var swing := sin(step) * pace * (1.0 - tuck)
	var bob := (0.026 + sprint*0.04 - squat*0.01)*absf(sin(step))*pace*(1-tuck)
	var lean := lerpf(0.035+0.125*pace+0.20*sprint,0.59+pace*0.044,squat)+0.27*tuck+impact
	var head_y := height-0.323-bob-0.009*(1.0+sin(clock*2.8))-impact
	# Keep the visor level and the hips behind the planted foot. The neck
	# retracts into the collar so the pilot does not fold in half.
	helmet.position.y = 0.80-0.10*squat
	var hip_y := maxf(0.255,head_y-helmet.position.y*cos(lean))
	# Plant the feet, wind up, drive the shoulder down at contact, then
	# follow through. The strike lands at 56% of the swing cycle.
	var wind := smoothstep(0.0,0.33,swing_phase)*(1.0-smoothstep(0.34,0.56,swing_phase))
	var hit := smoothstep(0.34,0.56,swing_phase)*(1.0-smoothstep(0.64,1.0,swing_phase))
	lean += 0.39*hit-0.13*wind
	hip_y -= 0.09*hit
	var hip_z := 0.152*squat+0.092*sprint+0.05*tuck
	var brace := (1.0-pace)*squat
	var weight := 0.028*swing + 0.037*brace + squat*0.038*swing
	waist.position = Vector3(weight,hip_y,hip_z)
	waist.rotation = Vector3(-lean,0.13*swing-0.21*brace+0.30*hit-0.32*wind,0.035*swing+0.04*brace+0.14*wind-0.07*hit)
	helmet.rotation = Vector3(lean*0.95,0.20*brace-swing*0.1-0.27*hit+0.30*wind+(1-pace)*0.09*sin(clock*1.6),0.0)
	for i in range(2):
		var side := float(2*i-1)
		var lift := maxf(0,cos(step)*side)*pace*(1.0-tuck)
		var air := clampf(vy/8.0,-1,1)
		var heel := (0.067*brace if i==1 else 0.0)+lift*squat*0.062
		var foot_y := 0.094+lift*(0.155+0.2*sprint-0.093*squat)+tuck*(0.084-side*0.052)+heel
		var foot_z := -swing*stride*side+tuck*(0.086+side*(0.19+air*0.046))+0.214*side*brace-0.117*side*(hit+wind)
		var hip := Vector3(0.13*side+weight*0.62,hip_y,hip_z)
		var ankle := Vector3((0.13+0.066*squat)*side,foot_y,foot_z)
		_place_leg(i,hip,ankle)
		boots[i].rotation = Vector3(-0.25*tuck-heel*5.0,-side*squat*0.18,0)
		var arm := -0.21-swing*side*(0.56+0.46*sprint)+tuck*side*0.79
		var reach := -0.44+side*0.3*brace-side*swing*0.49
		arms[i].rotation = Vector3(lean+lerpf(arm,reach,squat),side*squat*0.19,side*(0.11+0.66*tuck+0.143*squat))
		elbows[i].rotation.x = lerpf(0.32+0.26*pace+0.81*sprint+0.49*tuck,1.39+side*0.26*brace,squat)

	if equipped>=0:
		var exertion := wind+hit
		arms[0].rotation.x += 0.83*wind-0.63*hit
		elbows[0].rotation.x += 0.67*exertion
		arms[1].rotation = Vector3(lean+0.19+wind*1.45+hit*0.85-0.28*swing-0.38*squat,-0.11,0.24+wind*0.21+0.24*squat)
		elbows[1].rotation.x = 0.77+0.32*wind-0.64*hit
		# Lock the grip to the animated glove, pivot the wrist independently.
		tool.position = waist.transform*arms[1].transform*elbows[1].transform*Vector3(0,-0.254,0)
		tool.rotation = Vector3(0.93+1.49*wind-0.68*hit-0.26*swing+0.29*squat,-0.42+0.57*hit+0.54*wind-0.32*squat,-0.19+0.15*hit)

func _place_leg(i: int, hip: Vector3, ankle: Vector3) -> void:
	# Two-link IK. Solve the knee along the forward perpendicular bisector.
	var leg := ankle - hip
	var forward := Vector3(0, -leg.z, leg.y).normalized()
	var bend := sqrt(maxf(0.0, 0.34 * 0.34 - leg.length_squared() * 0.25))
	var out := Vector3.RIGHT * float(2*i-1)
	var lateral := out.slide(leg.normalized()).normalized()
	forward = (forward + lateral*squat*0.42).normalized()
	var knee := (ankle + hip) * 0.5 + forward * bend
	# Pad clearance for the trailing leg on deep crouches.
	knee.y = maxf(knee.y,0.123)
	_segment(thighs[i], hip, knee)
	_segment(shins[i], knee, ankle)
	boots[i].position = ankle
	boots[i].rotation.x = -0.25 * tuck

func _segment(piece: Node3D, start: Vector3, finish: Vector3) -> void:
	var length_vector := finish - start
	piece.position = start
	piece.quaternion = Quaternion(Vector3.DOWN, length_vector.normalized())
	piece.scale.y = length_vector.length() / 0.34

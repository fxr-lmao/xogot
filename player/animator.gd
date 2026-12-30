@tool
extends Node3D

# The rig faces -Z. Poses blend in real time and the gait tracks distance
# travelled so the boots stop cycling against a wall.
const S = preload("res://world/shapes.gd")
const NAVY := "172940"
const BOOT := "243d55"
const SUN := "ff9621"
const WHITE := "fff9e9"
const SEA := "26d6cb"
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

func _ready() -> void:
	waist = S.joint(self, Vector3.ZERO, "Spine")
	S.oval(waist, Vector3(0, 0.07, 0), Vector3(0.48, 0.29, 0.37), NAVY)
	S.oval(waist, Vector3(0, 0.30, 0), Vector3(0.55, 0.57, 0.42), SUN)
	S.tube(waist, Vector3(0, 0.10, 0), Vector3(0.48, 0.08, 0.39), BOOT)
	S.box(waist, Vector3(0, 0.105, -0.20), Vector3(0.14, 0.07, 0.035), WHITE)
	S.box(waist, Vector3(0, 0.31, -0.2), Vector3(0.026, 0.34, 0.02), NAVY)
	S.tube(waist, Vector3(0, 0.52, 0), Vector3(0.46, 0.115, 0.40), "f75a31")
	# Compact flight pack, safety stripe and an instrument light.
	S.box(waist, Vector3(0, 0.30, 0.224), Vector3(0.37, 0.39, 0.18), NAVY)
	S.box(waist, Vector3(0, 0.31, 0.322), Vector3(0.30, 0.27, 0.047), BOOT)
	S.box(waist, Vector3(0, 0.38, 0.349), Vector3(0.21, 0.044, 0.012), SEA)
	for side in [-1, 1]:
		S.box(waist, Vector3(0.048 * side, 0.25, 0.35), Vector3(0.11, 0.036, 0.014), WHITE, Vector3(0, 0, side * 26))
		S.box(waist, Vector3(0.15 * side, 0.37, -0.16), Vector3(0.048, 0.29, 0.055), BOOT)
	_build_helmet()
	for side in [-1, 1]:
		_build_side(side)
	animate(0.0, "Idle", 0.0, 0.0, 1.86)

func _build_helmet() -> void:
	helmet = S.joint(waist, Vector3(0, 0.80, 0), "Helmet")
	S.oval(helmet, Vector3.ZERO, Vector3(0.66, 0.61, 0.64), WHITE)
	S.oval(helmet, Vector3(0, 0.001, 0), Vector3(0.23, 0.626, 0.651), "118da4")
	S.oval(helmet, Vector3(0, 0.002, 0), Vector3(0.063, 0.635, 0.656), WHITE)
	S.oval(helmet, Vector3(0, -0.02, -0.128), Vector3(0.64, 0.435, 0.48), NAVY)
	S.oval(helmet, Vector3(0, -0.006, -0.16), Vector3(0.614, 0.366, 0.45), "11516d")
	S.oval(helmet, Vector3(-0.102, 0.064, -0.36), Vector3(0.107, 0.039, 0.024), "96ecf2", Vector3(0, 16, 11))
	for side in [-1, 1]:
		S.tube(helmet, Vector3(0.305 * side, -0.019, 0), Vector3(0.22, 0.092, 0.22), NAVY, Vector3(0, 0, 90))
		S.tube(helmet, Vector3(0.355 * side, -0.019, 0), Vector3(0.158, 0.032, 0.158), SUN, Vector3(0, 0, 90))
		S.tube(helmet, Vector3(0.376 * side, -0.019, 0), Vector3(0.082, 0.016, 0.082), WHITE, Vector3(0, 0, 90))
	S.box(helmet, Vector3(0, -0.041, 0.315), Vector3(0.22, 0.082, 0.032), NAVY)
	for i in range(-1, 2):
		S.box(helmet, Vector3(i * 0.053, -0.041, 0.335), Vector3(0.035, 0.032, 0.012), SEA)

func _build_side(side: int) -> void:
	var arm := S.joint(waist, Vector3(0.288 * side, 0.425, 0), "Shoulder")
	arms.append(arm)
	S.oval(arm, Vector3(0, -0.102, 0), Vector3(0.20, 0.33, 0.212), SUN)
	S.tube(arm, Vector3(0, -0.119, 0), Vector3(0.204, 0.055, 0.217), WHITE)
	var elbow := S.joint(arm, Vector3(0, -0.235, 0), "Elbow")
	elbows.append(elbow)
	S.oval(elbow, Vector3(0, -0.084, 0), Vector3(0.183, 0.30, 0.192), SUN)
	S.tube(elbow, Vector3(0, -0.17, 0), Vector3(0.188, 0.075, 0.19), NAVY)
	S.oval(elbow, Vector3(0, -0.254, 0), Vector3(0.19, 0.207, 0.2), BOOT)
	var thigh := S.joint(self, Vector3.ZERO, "Thigh")
	thighs.append(thigh)
	S.oval(thigh, Vector3(0, -0.156, 0), Vector3(0.231, 0.467, 0.242), BOOT)
	var shin := S.joint(self, Vector3.ZERO, "Shin")
	shins.append(shin)
	S.oval(shin, Vector3(0, -0.165, 0), Vector3(0.187, 0.393, 0.199), NAVY)
	S.oval(shin, Vector3(0, -0.029, -0.053), Vector3(0.182, 0.185, 0.143), BOOT)
	S.tube(shin, Vector3(0, -0.236, 0), Vector3(0.179, 0.054, 0.199), SEA)
	var boot := S.joint(self, Vector3.ZERO, "Boot")
	boots.append(boot)
	S.oval(boot, Vector3(0, 0.001, -0.044), Vector3(0.224, 0.201, 0.358), NAVY)
	S.box(boot, Vector3(0, -0.062, -0.047), Vector3(0.219, 0.061, 0.336), WHITE)
	S.box(boot, Vector3(0, -0.012, 0.104), Vector3(0.133, 0.056, 0.032), SUN)

func land(drop_speed: float) -> void:
	impact = clampf(drop_speed * 0.015, 0.0, 0.16)

func animate(dt: float, state: String, speed: float, vy: float, height: float) -> void:
	clock += dt
	var blend := 1.0 - exp(-18.0 * dt)
	pace = lerpf(pace, clampf(speed / 1.35, 0, 1), blend)
	sprint = lerpf(sprint, 1.0 if state == "Run" else 0.0, blend)
	squat = lerpf(squat, 1.0 if state == "Crouch" else 0.0, blend)
	tuck = lerpf(tuck, 1.0 if state == "Jump" else 0.0, blend)
	impact = move_toward(impact, 0.0, dt * 0.72)
	var stride := 0.33 + sprint * 0.136 - squat * 0.136
	step += minf(speed, 8.0) * dt * PI / (2.0 * stride) * (1.0 - tuck)
	var swing := sin(step) * pace * (1.0 - tuck)
	var bob := (0.025 + sprint * 0.04) * absf(sin(step)) * pace * (1 - tuck)
	var lean := 0.035 + 0.125 * pace + 0.20 * sprint + 0.68 * squat + 0.27 * tuck + impact
	var head_y := height - 0.31 - bob - 0.009 * (1.0 + sin(clock * 2.8)) - impact
	var hip_y := maxf(0.268, head_y - 0.79 * cos(lean))
	var hip_z := 0.298 * squat + 0.092 * sprint + 0.05 * tuck
	waist.position = Vector3(0.028 * swing, hip_y, hip_z)
	waist.rotation = Vector3(-lean, 0.13 * swing, 0.035 * swing)
	helmet.rotation = Vector3(lean * 0.92, -swing * 0.1 + (1 - pace) * 0.09 * sin(clock * 1.6), 0.0)
	for i in range(2):
		var side := float(2 * i - 1)
		var lift := maxf(0, cos(step) * side) * pace * (1.0 - tuck)
		var air := clampf(vy / 8.0, -1, 1)
		var foot_y := 0.094 + lift * (0.155 + 0.20 * sprint - 0.08 * squat) + tuck * (0.084 - side * 0.052)
		var foot_z := -swing * stride * side + tuck * (0.086 + side * (0.19 + air * 0.046))
		var hip := Vector3(0.13 * side, hip_y, hip_z)
		var ankle := Vector3((0.13 + 0.05 * squat) * side, foot_y, foot_z)
		_place_leg(i, hip, ankle)
		arms[i].rotation = Vector3(lean - 0.21 - swing * side * (0.56 + 0.46 * sprint) + tuck * side * 0.79, 0.0, side * (0.11 + 0.66 * tuck + squat * 0.22))
		elbows[i].rotation.x = 0.32 + 0.26 * pace + 0.81 * sprint + 0.78 * squat + 0.49 * tuck

func _place_leg(i: int, hip: Vector3, ankle: Vector3) -> void:
	# Two-link IK. Solve the knee along the forward perpendicular bisector.
	var leg := ankle - hip
	var forward := Vector3(0, -leg.z, leg.y).normalized()
	var bend := sqrt(maxf(0.0, 0.34 * 0.34 - leg.length_squared() * 0.25))
	var knee := (ankle + hip) * 0.5 + forward * bend
	_segment(thighs[i], hip, knee)
	_segment(shins[i], knee, ankle)
	boots[i].position = ankle
	boots[i].rotation.x = -0.25 * tuck

func _segment(piece: Node3D, start: Vector3, finish: Vector3) -> void:
	var length_vector := finish - start
	piece.position = start
	piece.quaternion = Quaternion(Vector3.DOWN, length_vector.normalized())
	piece.scale.y = length_vector.length() / 0.34

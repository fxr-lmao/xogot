# Run from the project root with godot --headless --fixed-fps 60 --script tests/smoke.gd
extends SceneTree
var game
var actor
var ui
var failed := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, title: String) -> void:
	if not ok:
		failed += 1
		push_error(title)
	else:
		print("pass  ", title)

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func touch(id: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	ui._input(event)

func begin_walk() -> void:
	var base := Vector2(272,541)
	touch(0,base,true)
	drag_finger(0,base+Vector2.UP*77,Vector2.UP*77)

func drag_finger(id: int, point: Vector2, relative: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = id
	drag.position = point
	drag.relative = relative
	ui._input(drag)

func tap(action: String) -> void:
	touch(3,ui.centers[action],true)
	touch(3,ui.centers[action],false)

func pose(label: String, h: float) -> void:
	check(actor.state == label and is_equal_approx(actor.capsule.height,h) and is_equal_approx(actor.hitbox.position.y*2,h), "%s collision height %.2f m, feet anchored" % [label,h])

func test() -> void:
	game = load("res://Skypark.tscn").instantiate()
	game.save_path = ""
	root.add_child(game)
	actor = game.get_node("Pilot")
	ui = game.get_node("HUD/Controls")
	await frames(24)
	pose("Idle",1.86)
	var thumb := Vector2(272,541)
	touch(0,thumb,true)
	check(ui.centers.stick==thumb and ui.stick==Vector2.ZERO,"dynamic joystick anchors without moving")
	drag_finger(0,thumb+Vector2(134,0),Vector2(134,0))
	check(ui.centers.stick.x>thumb.x and ui.stick.x>0.99,"stick base follows overshoot")
	drag_finger(0,thumb,Vector2(-134,0))
	check(ui.stick.x<0.0,"stick reverses without returning to initial position")
	touch(0,thumb,false)
	check(ui.stick==Vector2.ZERO and ui.centers.stick==ui.joystick_home,"stick resets on release")
	begin_walk()
	await frames(24)
	pose("Walk",1.80)
	check(absf(actor.speed-3.2)<0.05 and actor.position.z<10.8, "walk speed and direction")
	var boot: Vector3 = actor.rig.boots[0].position
	await frames(7)
	check(boot.distance_to(actor.rig.boots[0].position)>0.08,"boots change pose during walk")
	tap("run")
	await frames(24)
	pose("Run",1.70)
	check(absf(actor.speed-7.2)<0.05, "run toggle while walking")
	tap("hit")
	tap("jump")
	await frames(15)
	pose("Jump",1.53)
	check(actor.position.y>1.15 and actor.outline.visible and actor.rig.tuck>0.90,"jump and hitbox while running")
	tap("jump")
	await frames(31)
	check(actor.is_on_floor(), "landing, no double jump")
	touch(0,thumb,false)
	tap("reset")
	await frames(24)
	check(actor.position.distance_to(actor.spawn)<0.05 and not ui.run_toggle,"reset clears input")
	actor.position = Vector3(11.7,0.02,12.95)
	begin_walk()
	await frames(54)
	check(actor.position.z>11.76 and actor.position.z<11.92,"upright pilot blocked by arch")
	tap("duck")
	await frames(90)
	pose("Crouch",1.22)
	check(absf(actor.position.z-9.1)<0.36 and game.account.stars.size()==1 and game.account.cash==5, "crouch walk through tunnel collects star")
	tap("duck")
	tap("jump")
	await frames(24)
	check(actor.blocked and actor.position.y<0.02 and actor.capsule.height<1.34, "roof prevents standing and jumping")
	await frames(95)
	check(actor.arm_length>4.0 and actor.low_camera,"camera stays back as pilot exits low tunnel")
	check(actor.position.z < 5.81 and not actor.blocked and actor.capsule.height>1.78,"automatic stand on exit")
	# Move into open space and check that normal camera height returns.
	actor.position = Vector3(11.7,0.01,0.14)
	touch(0,thumb,false)
	await frames(28)
	check(not actor.low_camera and actor.pivot.position.y>1.49,"camera rises once clear of roof")
	tap("reset")
	await frames(24)
	actor.position = Vector3(6.4,0.02,5.35)
	actor.yaw = PI
	begin_walk()
	await frames(210)
	check(absf(actor.position.y-3.0)<0.03, "walk up ramp onto deck")
	tap("reset")
	await frames(24)
	begin_walk()
	touch(1,Vector2(680,250),true)
	drag_finger(1,Vector2(729,250),Vector2(49,0))
	await frames(4)
	check(actor.yaw < -0.2 and ui.stick.y < -0.8,"two fingers move and turn together")
	touch(1,Vector2(729,250),false)
	touch(0,thumb,false)
	tap("view")
	await frames(2)
	check(game.panorama.current,"factory overview")
	begin_walk()
	await frames(2)
	check(actor.camera.current,"walking returns to chase view")
	touch(0,thumb,false)
	actor.position.y = -12.0
	await frames(5)
	check(actor.position.distance_to(actor.spawn)<0.07,"fall respawn")
	actor.position = Vector3(-10.6,0.02,10.49)
	actor.velocity = Vector3.ZERO
	await frames(6)
	begin_walk()
	await frames(7)
	tap("jump")
	await frames(36)
	touch(0,thumb,false)
	await frames(14)
	check(absf(actor.position.y-0.85)<0.025 and game.account.stars.size()==2,"jump to a pad and collect its star")
	var held: int = game.account.stars.size()
	await frames(18)
	check(game.account.stars.size() == held,"star collection counted only once")
	begin_walk()
	tap("run")
	ui._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(ui.stick == Vector2.ZERO and not ui.run_toggle,"focus loss releases controls")
	actor.position = Vector3(-3.0,0.88,0)
	actor.velocity = Vector3.ZERO
	await frames(39)
	check(actor.position.x> -1.58 and absf(actor.position.y-0.84)<0.03, "moving conveyor carries the pilot")
	check(actor.speed<0.10,"riding belt does not animate a false running stride")
	tap("duck")
	await frames(26)
	check(actor.rig.boots[1].position.z-actor.rig.boots[0].position.z>0.32 and actor.rig.squat>0.92,"staggered crouch stance")
	# The fixed-rate physics test can finish before the real-time audio
	# mixer. Let any final landing cue finish before releasing the scene.
	var deadline := Time.get_ticks_msec()+1200
	for voice in game.chimes.voices.values():
		while voice.playing and Time.get_ticks_msec()<deadline:
			await process_frame
	game.free()
	await process_frame
	print("Failures = ",failed)
	quit(1 if failed else 0)

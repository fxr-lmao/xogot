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

func tap(action: String) -> void:
	touch(3,ui.centers[action],true)
	touch(3,ui.centers[action],false)

func pose(label: String, h: float) -> void:
	check(actor.state == label and is_equal_approx(actor.capsule.height,h) and is_equal_approx(actor.hitbox.position.y*2,h), "%s collision height %.2f m, feet anchored" % [label,h])

func test() -> void:
	game = load("res://Skypark.tscn").instantiate()
	root.add_child(game)
	actor = game.get_node("Pilot")
	ui = game.get_node("HUD/Controls")
	await frames(24)
	pose("Idle",1.86)
	var thumb: Vector2 = ui.centers.stick + Vector2.UP*78
	touch(0,thumb,true)
	await frames(24)
	pose("Walk",1.80)
	check(absf(actor.speed-3.2)<0.05 and actor.position.z<9.8, "walk speed and direction")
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
	actor.position = Vector3(5.75,0.02,5.35)
	touch(0,thumb,true)
	await frames(54)
	check(actor.position.z>4.16 and actor.position.z<4.32,"upright pilot blocked by arch")
	tap("duck")
	await frames(90)
	pose("Crouch",1.22)
	check(absf(actor.position.z-1.5)<0.36 and ui.stars==1, "crouch walk through tunnel collects star")
	tap("duck")
	tap("jump")
	await frames(24)
	check(actor.blocked and actor.position.y<0.02 and actor.capsule.height<1.34, "roof prevents standing and jumping")
	await frames(95)
	check(actor.arm_length>4.0 and actor.low_camera,"camera stays back as pilot exits low tunnel")
	check(actor.position.z < -1.8 and not actor.blocked and actor.capsule.height>1.78,"automatic stand on exit")
	# Move into open space and check that normal camera height returns.
	actor.position = Vector3(5.75,0.01,-6.3)
	touch(0,thumb,false)
	await frames(28)
	check(not actor.low_camera and actor.pivot.position.y>1.49,"camera rises once clear of roof")
	tap("reset")
	await frames(24)
	actor.position = Vector3(-10.9,0.02,6.7)
	touch(0,thumb,true)
	await frames(210)
	check(absf(actor.position.y-3.0)<0.03, "walk up ramp onto deck")
	tap("reset")
	await frames(24)
	tap("build")
	var point: Vector2 = actor.camera.unproject_position(Vector3(1,0,7))
	touch(2,point,true)
	touch(2,point,false)
	await frames(3)
	check(game.blocks.get_child_count()==1,"touch builds on flat ground")
	var top: Vector2 = actor.camera.unproject_position(Vector3(1,1,7))
	check(game.edit(top,false),"stack another block")
	await frames(2)
	var side: Vector2 = actor.camera.unproject_position(Vector3(1,1.5,7.48))
	check(game.edit(side,true) and game.blocks.get_child_count()==1,"erase placed block")
	check(not game.edit(actor.camera.unproject_position(Vector3(0,0,10)),false),"spawn protection")
	check(not game.edit(actor.camera.unproject_position(Vector3(0,0,8)),true),"cannot erase map")
	touch(0,thumb,true)
	touch(1,Vector2(560,250),true)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(609,250)
	drag.relative = Vector2(49,0)
	drag.index = 1
	ui._input(drag)
	await frames(4)
	check(actor.yaw < -0.2 and ui.stick.y < -0.8,"two fingers move and turn together")
	touch(1,drag.position,false)
	touch(0,thumb,false)
	await frames(2)
	check(game.blocks.get_child_count()==1,"drag in build mode does not place blocks")
	actor.position.y = -12.0
	await frames(5)
	check(actor.position.distance_to(actor.spawn)<0.07,"fall respawn")
	# Jump onto user-built geometry and check that it remains solid.
	actor.position = Vector3(1.0,0.03,9.05)
	await frames(5)
	touch(0,thumb,true)
	await frames(7)
	tap("jump")
	await frames(31)
	touch(0,thumb,false)
	await frames(16)
	check(absf(actor.position.y-1.0)<0.02 and actor.is_on_floor(), "land on a player-built block")
	actor.position = Vector3(-4.9,0.02,5.99)
	actor.velocity = Vector3.ZERO
	await frames(6)
	touch(0,thumb,true)
	await frames(7)
	tap("jump")
	await frames(36)
	touch(0,thumb,false)
	await frames(14)
	check(absf(actor.position.y-0.85)<0.025 and ui.stars==2,"jump to a pad and collect its star")
	var held: int = ui.stars
	await frames(18)
	check(ui.stars == held,"star collection counted only once")
	touch(0,thumb,true)
	tap("run")
	ui._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(ui.stick == Vector2.ZERO and not ui.run_toggle,"focus loss releases controls")
	print("Failures = ",failed)
	quit(1 if failed else 0)

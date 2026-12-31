extends Node3D
const S = preload("res://world/shapes.gd")
const Kit = preload("res://mining/inventory.gd")
const G = preload("res://mining/gems.gd")
const M = preload("res://tycoon/machines.gd")
const Deposit = preload("res://mining/deposit.gd")
const Cavern = preload("res://mining/cavern.gd")
const START := Vector3(-0.85,0.001,5.35)
const LAYOUT := [
	[0,0.36,4.15],[1,3.95,1.3],[2,-0.94,-0.63],[3,4.8,-4.08],
	[1,-6.6,-1.03],[0,-6.33,-6.6],[3,-8.62,6.39],[2,7.2,5.88],
	[0,8.5,-2.6],[1,1.25,-6.58],[0,-0.36,8.62],[2,-5.5,8.0]
]
const REACH := 2.05
const CONTACT := 0.56
var site := Cavern.new()
var deposits := []
var sleeping := []
var reticle: Node3D
var particles := []
var active := false
var nearest
var exhausted
var target
var phase := -1.0
var queued_rock
var last_focus
var assisting := false
var camera_goal := 0.0
var game
var pilot
var ui
var account
var runway: Vector3
var outdoor_distance: float
var cave_env: Environment

func setup(owner_game) -> void:
	game = owner_game
	pilot = game.pilot
	ui = game.ui
	account = game.account
	# Keep saved cooldowns running at the airport, even before the first
	# visit creates the cave meshes and colliders.
	if account.veins.size()==LAYOUT.size():
		for i in range(LAYOUT.size()):
			var row = account.veins[i]
			if Deposit.valid(row,LAYOUT[i][0]) and row[1]==0:
				sleeping.append(row)
	runway = pilot.spawn
	outdoor_distance = pilot.camera_distance
	position.x = 350
	hide()

func _open() -> void:
	sleeping.clear()
	cave_env = site.lighting()
	site.build(self)
	reticle = Node3D.new()
	add_child(reticle)
	for i in range(48):
		if i%12<8:
			var a := TAU*i/48
			M.light(reticle,Vector3(sin(a),0.027,cos(a)),Vector3(0.14,0.011,0.03),"4fe5d4",Vector3(0,rad_to_deg(a),0))
	S.batch(reticle,false)
	for row in LAYOUT:
		var rock := Deposit.new()
		add_child(rock)
		rock.position = Vector3(row[1],0,row[2])
		rock.build(row[0],deposits.size()*1.84)
		if account.veins.size()==LAYOUT.size():
			rock.restore(account.veins[deposits.size()])
		deposits.append(rock)

func snapshot() -> void:
	if deposits.is_empty():
		return
	account.veins.clear()
	for rock in deposits:
		account.veins.append([rock.kind,rock.health,rock.timer])

func camera_preferences() -> void:
	pilot.sensitivity = [0.64,1.0,1.45][account.sensitivity]
	var base: float = 3.95 if active else outdoor_distance
	pilot.camera_distance = base*[0.84,1.0,1.28][account.zoom]

func travel() -> void:
	if deposits.is_empty():
		_open()
	cancel()
	active = not active
	visible = active
	game.get_node("Sun").visible = not active
	ui.overview = false
	last_focus = null
	ui.pops.clear()
	ui.toast_time = 0
	pilot.camera.environment = cave_env if active else null
	camera_preferences()
	pilot.spawn = to_global(START) if active else runway
	pilot.rig.equip(account.bag.tool if active else -1)
	pilot.reset()
	nearest = null
	exhausted = null

func cancel() -> void:
	queued_rock = null
	phase = -1.0
	target = null
	pilot.rig.swing_phase = -1.0
	assisting = false

func advance(dt: float) -> void:
	for i in range(sleeping.size()-1,-1,-1):
		var row: Array = sleeping[i]
		row[2] = maxf(0,row[2]-dt)
		if row[2]<=0:
			row[1] = Kit.ORES[int(row[0])][1]
			sleeping.remove_at(i)
		game.dirty = true
	nearest = null
	exhausted = null
	var best := REACH
	var closest_spent := 2.85
	for rock in deposits:
		var diff: Vector3 = rock.global_position-pilot.position
		var gap := Vector2(diff.x,diff.z).length()
		var spent: bool = rock.health==0
		var ticking: bool = rock.timer>0
		rock.advance(dt,gap)
		if ticking or (spent and rock.health>0):
			game.dirty = true
		if rock.health>0 and gap<best and absf(diff.y)<0.48:
			nearest = rock
			best = gap
		elif rock.health==0 and gap<closest_spent:
			closest_spent = gap
			exhausted = rock
	_update_particles(dt)
	if not active or game.arena.active:
		return
	if nearest!=last_focus:
		last_focus = null
	site.advance(ui.time)
	reticle.visible = nearest!=null
	if nearest:
		reticle.position = nearest.position
		reticle.rotation.y += 0.6*dt
		reticle.scale = Vector3.ONE*(1.0+0.033*sin(ui.time*4.0))
	var tap: bool = ui.strike_tap
	ui.strike_tap = false
	# A tap in recovery may queue one swing on the same deposit. Moving,
	# opening a menu or breaking the vein always clears that queue.
	if tap and phase>=CONTACT and nearest and target==nearest:
		queued_rock = nearest
	if queued_rock!=nearest:
		queued_rock = null
	var trying: bool = tap or queued_rock!=null or ui.strike_id!=ui.FREE or Input.is_key_pressed(KEY_E)
	if ui.modal() or ui.respawn or ui.jump or not pilot.is_on_floor() or ui.movement().length_squared()>0.03 or ui.ducking():
		if tap and not ui.modal() and (ui.ducking() or ui.movement().length_squared()>0.03):
			ui.message("Stand still to swing")
		cancel()
		return
	if phase<0:
		if not trying:
			return
		if account.bag.full():
			if tap:
				ui.toast_time = 0.0
				game.chimes.cue("denied")
			return
		if not nearest:
			if tap:
				ui.message("Move closer to a crystal")
			return
		ui.toast_time = 0
		queued_rock = null
		target = nearest
		phase = 0.0
	var delta: Vector3 = target.global_position-pilot.position
	if delta.length()>REACH+0.08 or (phase<CONTACT and target.health<=0):
		cancel()
		return
	var heading := atan2(-delta.x,-delta.z)
	# If the pilot or the vein blocks the other, ease into a side view
	# on the first swing only. A manual swipe always owns the camera.
	if target!=last_focus:
		last_focus = target
		var angle := angle_difference(heading,pilot.yaw)
		var side := -1.0 if angle < -0.08 else 1.0
		assisting = absf(angle)<0.44 or absf(angle)>2.52
		camera_goal = heading+side*(0.77 if absf(angle)<0.44 else 1.79)
	if ui.view_id!=ui.FREE or not ui.look.is_zero_approx():
		assisting = false
	if assisting:
		pilot.yaw = lerp_angle(pilot.yaw,camera_goal,1.0-exp(-6.2*dt))
	pilot.rig.rotation.y = lerp_angle(pilot.rig.rotation.y,heading,1-exp(-19.0*dt))
	var previous := phase
	phase += dt/Kit.PERIOD[account.bag.tool]
	pilot.rig.swing_phase = phase
	if previous<CONTACT and phase>=CONTACT:
		_hit(target,delta.normalized())
	if phase>=1.0:
		var next = queued_rock
		cancel()
		queued_rock = next

func _hit(rock, direction: Vector3) -> void:
	if account.bag.full():
		return
	game.dirty = true
	var old_stage: int = rock.stage
	var broken: bool = rock.strike(1+account.bag.tool)
	var point: Vector3 = rock.global_position-direction*0.48+Vector3.UP*0.78
	_chips(point,rock.kind,26 if broken else (16 if rock.stage>old_stage else 9))
	game.chimes.cue("pick")
	if broken and account.bag.collect(rock.kind):
		game.chimes.cue("ore")
		if account.bag.mined==1:
			ui.message("Open Bag to load your first truck",3.0)
		ui.popup(rock.global_position+Vector3.UP*1.48,"+1   "+Kit.ORES[rock.kind][0],Color(Kit.ORES[rock.kind][6]))
		if account.bag.full():
			ui.toast_time = 0.0
		game._save()

func _chips(at: Vector3, kind: int, amount: int) -> void:
	for i in range(amount):
		if particles.size()>=78:
			break
		var radius := randf_range(0.09,0.21) if amount>=16 else randf_range(0.055,0.13)
		var chip: MeshInstance3D
		if i%3==0:
			chip = G.crystal(self,kind,Vector3.ZERO,radius,radius*0.56)
		elif i%3==1:
			chip = G.stone(self,Vector3.ZERO,Vector3.ONE*radius*1.23,"7887a2")
		else:
			chip = M.light(self,Vector3.ZERO,Vector3(0.036,radius,0.036),Kit.ORES[kind][6])
		chip.global_position = at+Vector3(randf_range(-0.21,0.21),0,randf_range(-0.21,0.21))
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var speed := Vector3(randf_range(-2.6,2.6),randf_range(1.43,5.23),randf_range(-2.6,2.6))
		particles.append({"node":chip,"v":speed,"ttl":randf_range(0.47,0.86),"spin":randf_range(-12,12)})

func _update_particles(dt: float) -> void:
	for i in range(particles.size()-1,-1,-1):
		var data: Dictionary = particles[i]
		data.ttl -= dt
		var part: Node3D = data.node
		if data.ttl<=0 or not active:
			part.queue_free()
			particles.remove_at(i)
			continue
		data.v.y -= 16.2*dt
		part.position += data.v*dt
		if part.position.y<0.061:
			part.position.y = 0.061
			data.v *= Vector3(0.55,-0.34,0.55)
		part.rotation += Vector3(9,data.spin,6)*dt
		if data.ttl<0.22:
			part.scale *= exp(-dt*12)

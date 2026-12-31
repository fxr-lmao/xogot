extends Node3D

const S = preload("res://world/shapes.gd")
const G = preload("res://mining/gems.gd")
const M = preload("res://tycoon/machines.gd")
const Guardian = preload("res://mining/guardian.gd")
const TITLES := ["Amethyst Warden","Ruby Lancer"]
const HP := [12,24]
const REWARD := [150,500]
const LIFE := 100
const REACH := 2.65
const SLAM := 3.38
const LANE := 1.23
const START := Vector3(0,0.01,4.45)
enum { CHASE, WINDUP, DASH, REST }
var active := false
var game
var pilot
var ui
var camera: Camera3D
var boss: Guardian
var index := 0
var health := 0
var life := LIFE
var state := CHASE
var clock := 0.0
var timer := 0.0
var warning := 0.0
var rush := false
var turn := 0
var origin: Vector3
var destination: Vector3
var hit := 0.0
var hurt := 0.0
var strike := -1.0
var ring: Node3D
var lane: Node3D
var marker: Node3D
var paused := false
var landed := false
var pilot_ring: Node3D

func setup(owner_game) -> void:
	game = owner_game
	pilot = game.pilot
	ui = game.ui
	position.x = 408
	hide()

func _build() -> void:
	# Camera stays centred so dodges always match the direction of the stick.
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 20.5
	camera.position = Vector3(0,18,17)
	camera.look_at(to_global(Vector3.UP*1.12))
	camera.environment = game.mine.cave_env.duplicate()
	camera.environment.fog_density = 0.013
	var floor_node := S.joint(self)
	S.solid(floor_node,Vector3(0,-0.36,0),Vector3(20,0.72,20),"232d4a")
	S.tube(floor_node,Vector3.ZERO,Vector3(16.4,0.016,16.4),"354366")
	S.tube(floor_node,Vector3.ZERO,Vector3(15.5,0.022,15.5),"28324d")
	for n in range(32):
		var angle := n*TAU/32
		var dir := Vector3.BACK.rotated(Vector3.UP,angle)
		var rot := Vector3(0,rad_to_deg(angle),0)
		S.solid(floor_node,dir*8.21+Vector3.UP,Vector3(1.68,4,0.34),"",rot)
		S.box(floor_node,dir*8.21+Vector3.UP*0.22,Vector3(1.61,0.44,0.4),"495679",rot)
		M.light(floor_node,dir*8.22+Vector3.UP*0.46,Vector3(1.36,0.052,0.174),"63dcd9",rot)
		S.box(floor_node,dir*4.7,Vector3(0.62,0.039,0.068),"68779a",rot)
		S.box(floor_node,dir*2.65,Vector3(0.38,0.04,0.078),"566689",rot)
		G.stone(floor_node,dir*10.3,Vector3(4.1,3.3,4.1),"393459")
		if n%4==0:
			for j in range(-1,2):
				G.crystal(floor_node,1 if n%8==0 else 3,dir*9.6+dir.cross(Vector3.UP)*j*0.53,3.6-absf(j)*1.5,0.84,rot+Vector3(12,0,j*22))
	S.batch(floor_node,false)
	pilot_ring = S.joint(self,START,"PilotMarker")
	for n in range(18):
		var angle := n*TAU/18
		var dir := Vector3.BACK.rotated(Vector3.UP,angle)
		M.light(pilot_ring,dir*0.66+Vector3.UP*0.055,Vector3(0.176,0.044,0.08),"44ffcc",Vector3(0,rad_to_deg(angle),0))
	S.batch(pilot_ring,false)
	ring = S.joint(self,Vector3.ZERO,"SlamZone")
	for n in range(48):
		var angle := n*TAU/48
		var dir := Vector3.BACK.rotated(Vector3.UP,angle)
		M.light(ring,dir*SLAM+Vector3.UP*0.055,Vector3(0.41,0.042,0.15),"ff4156",Vector3(0,rad_to_deg(angle),0))
	S.batch(ring,false)
	marker = S.joint(ring)
	for n in range(24):
		var angle := n*TAU/24
		M.light(marker,Vector3.BACK.rotated(Vector3.UP,angle)*SLAM+Vector3.UP*0.11,Vector3(0.74,0.05,0.084),"ffbf42",Vector3(0,rad_to_deg(angle),0))
	S.batch(marker,false)
	lane = S.joint(self,Vector3.ZERO,"DashZone")
	for d in [-1,1]:
		M.light(lane,Vector3(d*LANE,0.06,0),Vector3(0.14,0.078,1),"ff4456")
		M.light(lane,Vector3(0,0.06,d*0.5),Vector3(LANE*2,0.05,0.016),"ff4456")
		for n in range(-3,4):
			M.light(lane,Vector3(d*0.28,0.06,n*0.123),Vector3(0.1,0.037,0.062),"ffbc4b",Vector3(0,0,0))
	S.batch(lane,false)

func start(which: int) -> void:
	if active or not game.mine.active or which<0 or which>=HP.size() or which>game.account.bosses:
		return
	if not camera:
		_build()
	game.mine.cancel()
	game.mine.reticle.hide()
	ui.boss_open = false
	ui.toast_time = 0
	ui.pops.clear()
	index = which
	boss = Guardian.new()
	add_child(boss)
	boss.build(index)
	boss.position = Vector3(0,0,-2.45)
	health = HP[index]
	life = LIFE
	clock = 0.0
	timer = 0.8
	turn = 0
	state = CHASE
	hit = 0
	hurt = 0
	strike = -1.0
	ring.hide()
	lane.hide()
	active = true
	pilot_ring.position = START
	show()
	pilot.spawn = to_global(START)
	pilot.reset()
	pilot.rig.rotation.y = 0
	camera.make_current()
	game.chimes.cue("challenge")

func leave(message := "") -> void:
	if not active:
		return
	active = false
	hide()
	boss.queue_free()
	ui.pops.clear()
	game.mine.cancel()
	pilot.spawn = game.mine.to_global(game.mine.START)
	pilot.reset()
	pilot.camera.make_current()
	if not message.is_empty():
		ui.message(message,3.2)

func _win() -> void:
	var book = game.account
	book.cash += REWARD[index]
	var report: String = TITLES[index]+"   +$%d"%REWARD[index]
	if book.bosses==index:
		book.bosses += 1
		report += "   •   "+("Truck bonus ×3" if index==0 else "Heavy dropper now produces rubies")
		if index==1 and game.line.pistons.has(2):
			game.line.label_dropper(2)
	game.refresh()
	game._save()
	game.chimes.cue("flight")
	leave(report)
	game._burst(pilot.position+Vector3.UP*1.6,Color("55ffee"),26)

func gap() -> float:
	var offset: Vector3 = pilot.position-boss.global_position
	return Vector2(offset.x,offset.z).length()

func cancel_swing() -> void:
	strike = -1.0
	pilot.rig.swing_phase = -1

func _attack(dt: float, delta: Vector3) -> void:
	var trying: bool = ui.strike_tap or ui.strike_id!=ui.FREE or Input.is_key_pressed(KEY_E)
	ui.strike_tap = false
	if strike<0:
		if not trying or delta.length()>REACH:
			return
		strike = 0.0
	pilot.rig.rotation.y = atan2(delta.x,delta.z)
	var bag = game.account.bag
	var previous := strike
	strike += dt/bag.PERIOD[bag.tool]
	pilot.rig.swing_phase = strike
	if previous<game.mine.CONTACT and strike>=game.mine.CONTACT and delta.length()<=REACH:
		var damage: int = 1+bag.tool
		health = maxi(0,health-damage)
		hit = 1.0
		game.chimes.cue("pick")
		game.mine._chips(boss.global_position+Vector3.UP*1.52,1 if index==0 else 3,10)
		ui.popup(boss.global_position+Vector3.UP*3,"−%d"%damage,Color("ffdd85"))
		if health==0:
			_win()
			return
	if strike>=1:
		cancel_swing()

func _windup(dir: Vector3) -> void:
	state = WINDUP
	marker.scale = Vector3(0.01,1,0.01)
	warning = 1.18 if health>HP[index]/2 else 0.89
	timer = warning
	rush = index==1 and turn%2==0
	turn += 1
	landed = false
	origin = boss.position
	if rush:
		if dir.is_zero_approx():
			dir = Vector3.BACK
		# Intersect the locked direction with the inner arena boundary.
		var along := origin.dot(dir)
		var length := -along+sqrt(maxf(0,6.85*6.85-origin.length_squared()+along*along))
		if length<1.7:
			# At the wall there is no runway. Use the close-range slam.
			rush = false
			ring.position = origin
			ring.show()
			game.chimes.cue("warning")
			return
		destination = origin+dir*length
		lane.position = (origin+destination)*0.5
		lane.rotation.y = atan2(dir.x,dir.z)
		lane.scale.z = maxf(0.1,length)
		lane.show()
	else:
		ring.position = origin
		ring.show()
	game.chimes.cue("warning")

func _damage(amount: int) -> void:
	if landed or pilot.position.y>0.53:
		return
	landed = true
	life = maxi(0,life-amount)
	hurt = 1.0
	game.chimes.cue("hurt")
	game._burst(pilot.position+Vector3.UP,Color("ff5f49"),9)
	if life<=0:
		leave("Knocked out   •   Your ore is safe. Try again!")

func advance(dt: float) -> void:
	if ui.modal():
		return
	if ui.respawn or pilot.position.y< -5:
		leave()
		return
	clock += dt
	timer = maxf(0,timer-dt)
	hit = maxf(0,hit-5*dt)
	hurt = maxf(0,hurt-3*dt)
	var delta: Vector3 = pilot.position-boss.global_position
	delta.y = 0
	pilot_ring.position = to_local(pilot.position)
	pilot_ring.position.y = 0.0
	# The Lancer passes through on a rush. Do not restore its collider
	# until both characters have cleared each other.
	if state!=DASH and delta.length()>1.22:
		boss.block.collision_layer = 1
	_attack(dt,delta)
	if not active:
		return
	var walking := false
	var wind := 0.0
	match state:
		CHASE:
			if not delta.is_zero_approx():
				boss.rotation.y = atan2(delta.x,delta.z)
			if timer==0:
				if delta.length()<=1.86 or (index==1 and turn%2==0):
					_windup(delta.normalized())
				else:
					var speed := 3.35 if index==0 else 4.25
					boss.position = (boss.position+delta.normalized()*dt*speed).limit_length(6.85)
					walking = true
		WINDUP:
			wind = 1.0-timer/warning
			marker.scale = Vector3(maxf(wind,0.01),1,maxf(wind,0.01))
			if timer==0:
				game.chimes.cue("land")
				if rush:
					state = DASH
					boss.block.collision_layer = 0
					timer = 0.46
				else:
					state = REST
					timer = 1.35
					ring.hide()
					game._burst(boss.global_position+Vector3.UP*0.35,Color("ff9861"),20)
					if delta.length()<=SLAM:
						_damage(25 if index==0 else 34)
		DASH:
			boss.position = origin.lerp(destination,1.0-timer/0.46)
			if gap()<=LANE:
				_damage(34)
			if timer==0:
				lane.hide()
				state = REST
				timer = 1.35
		REST:
			if timer==0:
				state = CHASE
	if active:
		boss.pose(clock,walking,wind,clampf((timer-0.94)*2.5,0,1) if state==REST else 0.0,hit)

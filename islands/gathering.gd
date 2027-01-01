extends Node

const S = preload("res://world/shapes.gd")
const Deposit = preload("res://mining/deposit.gd")
const Art = preload("res://islands/art.gd")
const Layout = preload("res://islands/layout.gd")
const NONE := Vector3i(1000,0,1000)
const VEINS := {
	Vector3i(-42,0,2):"amethyst",Vector3i(42,0,2):"sunstone",
	Vector3i(12,0,-1):"stone",Vector3i(14,0,3):"aqua",
	Vector3i(15,0,-3):"amethyst",Vector3i(18,0,1):"stone",
	Vector3i(20,0,-3):"sunstone",Vector3i(22,0,3):"ruby",
}
var game
var pack
var grove := {}
var quarry := {}
var focus := NONE
var target := NONE
var action := ""
var kind := ""
var work := 0.0
var progress := 0.0
var rest := 0.0
var ring: Node3D
var timer_point := Vector3.ZERO
var timer_text := ""
var timer_distance := 0.0

func setup(world) -> void:
	game = world
	pack = game.account.bag
	for c in pack.trees:
		_tree(c)
	for c in pack.rocks:
		_boulder(c,true)
	for c in VEINS:
		if not pack.quarry_timers.has(str(c)):
			_vein(c)
	ring = S.joint(game,Vector3.ZERO,"Resource ring")
	for i in range(28):
		var d := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/28)
		S.box(ring,d+Vector3.UP*0.075,Vector3(0.18,0.06,0.063),"fff58b",Vector3(0,360.0*i/28,0))
	S.batch(ring,false)
	ring.hide()

func _tree(c: Vector3i) -> void:
	var root := S.joint(game.home,Vector3(c),"Cedar")
	grove[c] = root
	if pack.trees[c]==0:
		if pack.cherries.has(c):
			Art.cherry(root,pack.cherries[c]==0)
		else:
			Art.tree(root,posmod(c.x+c.z,3))
	else:
		S.tube(root,Vector3.UP*0.28,Vector3(0.13,0.56,0.13),Art.BARK)
		for i in range(3):
			var width := 0.86-0.18*i
			if pack.cherries.has(c):
				var d := Vector3.BACK.rotated(Vector3.UP,TAU*i/3.0)
				S.shape(root,"rock",Vector3.UP*(0.6+0.16*i)+d*0.19,Vector3(0.58,0.49,0.57),["cf5981","ff94bf","ffd2cd"][i])
			else:
				S.shape(root,"pine",Vector3.UP*(0.52+i*0.22),Vector3(width,0.55,width),["369164","56cb75","acf376"][i])
		S.batch(root)
		root.scale = Vector3.ONE*(1.0-pack.trees[c]/Layout.SAPLING_TIME*0.65)

func plant(c: Vector3i,id: String) -> void:
	if id=="cherry_pit":
		pack.cherries[c] = 0.0
	pack.trees[c] = Layout.SAPLING_TIME
	_tree(c)

func uproot(c: Vector3i) -> void:
	grove[c].queue_free()
	grove.erase(c)
	pack.trees.erase(c)
	pack.cherries.erase(c)
	pack.rocks.erase(c)

func _boulder(c: Vector3i,home: bool) -> void:
	var area: Node3D = game.home if home else game.village
	var sources := grove if home else quarry
	if sources.has(c):
		sources[c].queue_free()
	var hp: int = clampi(pack.damage.get(str(c),3),1,3)
	sources[c] = S.joint(area,Vector3(c),"Boulder")
	Art.rock(sources[c],3-hp)

func _vein(c: Vector3i) -> void:
	var index: int = pack.MINERALS.find(VEINS[c])
	if index<0:
		_boulder(c,false)
		return
	var deposit := Deposit.new()
	game.village.add_child(deposit)
	deposit.position = Vector3(c)
	deposit.build(index,0.37*c.x)
	var hp: int = pack.damage.get(str(c),deposit.maximum)
	if hp>0 and hp<deposit.maximum:
		deposit.restore([index,hp,0.0])
	quarry[c] = deposit

func _pick_cherries(c: Vector3i) -> void:
	pack.adjust("cherry",3)
	pack.cherries[c] = Layout.FRUIT_TIME
	grove[c].queue_free()
	_tree(c)
	game.chimes.cue("ore")
	game.ui.popup(ring.position+Vector3.UP*1.6,"+3 Cherries   •   More in 60s",Color("ffd3da"))
	game._save()

func grow(dt: float) -> void:
	var foot: Vector3 = game.home.to_local(game.pilot.position)
	for c in pack.trees:
		if pack.trees[c]<=0:
			if pack.cherries.get(c,0)>0:
				pack.cherries[c] = maxf(0,pack.cherries[c]-dt)
				game.dirty = true
				if pack.cherries[c]==0:
					grove[c].queue_free()
					_tree(c)
			continue
		pack.trees[c] = maxf(0.01,pack.trees[c]-dt)
		game.dirty = true
		var scale: float = 1.0-pack.trees[c]/Layout.SAPLING_TIME*0.65
		grove[c].scale = Vector3.ONE*scale
		if pack.trees[c]<=0.01 and foot.distance_to(Vector3(c))>1.4:
			pack.trees[c] = 0.0
			grove[c].queue_free()
			_tree(c)
			game.home.grid.sync(pack)
	foot = game.village.to_local(game.pilot.position)
	for c in VEINS:
		var key := str(c)
		if not pack.quarry_timers.has(key):
			continue
		game.dirty = true
		pack.quarry_timers[key] = maxf(0.01,pack.quarry_timers[key]-dt)
		if pack.quarry_timers[key]<=0.01 and foot.distance_to(Vector3(c))>1.6:
			pack.quarry_timers.erase(key)
			_vein(c)

func cancel() -> void:
	if target!=NONE:
		game.pilot.rig.equip(-1)
	target = NONE
	progress = 0.0
	work = 0.0

func _timer(foot: Vector3,c: Vector3i,seconds: float,label: String) -> void:
	var d := foot.distance_to(Vector3(c))
	if seconds<=0 or d>=timer_distance:
		return
	timer_distance = d
	var area: Node3D = game.home if game.zone==game.HOME else game.village
	timer_point = area.to_global(Vector3(c)+Vector3.UP*1.42)
	var t := ceili(seconds)
	var countdown := "%d:%02d"%[floori(t/60.0),t%60] if t>=60 else "%ds"%t
	timer_text = label+"   "+("Step clear" if seconds<=0.01 else countdown)

func _nearby() -> void:
	timer_text = ""
	timer_distance = 4.25
	focus = NONE
	kind = ""
	var home: bool = game.zone==game.HOME
	var area: Node3D = game.home if home else game.village
	var foot := area.to_local(game.pilot.position)
	var best := 3.25
	var sources := grove if home else quarry
	for c in sources:
		if home and pack.trees.get(c,0)>0:
			_timer(foot,c,pack.trees[c],"Cherry tree" if pack.cherries.has(c) else "Cedar")
			continue
		if home and pack.cherries.get(c,0)>0:
			_timer(foot,c,pack.cherries[c],"Cherries")
			continue
		var dist := foot.distance_to(Vector3(c))
		if dist<best:
			best = dist
			focus = c
			kind = ("log" if pack.trees.has(c) else "stone") if home else VEINS[c]
			if home and pack.cherries.has(c):
				kind = "cherry"
	if home:
		for c in pack.crops:
			if pack.crops[c].left>0:
				_timer(foot,c,pack.crops[c].left,pack.title(Layout.PRODUCE[pack.crops[c].id]))
			elif foot.distance_to(Vector3(c))<best:
				best = foot.distance_to(Vector3(c))
				focus = c
				kind = Layout.PRODUCE[pack.crops[c].id]
	else:
		for c in VEINS:
			if pack.quarry_timers.has(str(c)):
				_timer(foot,c,pack.quarry_timers[str(c)],pack.title(VEINS[c]))
	action = "Gather" if home else game.village.prompt()
	if home and game.home.bench.nearby(game.pilot.position) and game.home.bench.global_position.distance_to(game.pilot.position)<best:
		focus = NONE
		kind = ""
		action = "Craft"
	ring.visible = focus!=NONE
	if ring.visible:
		action = "Harvest" if home and (pack.crops.has(focus) or kind=="cherry") else ("Chop" if kind=="log" else "Mine")
		ring.position = area.to_global(Vector3(focus))
		ring.scale = Vector3.ONE*(0.65 if action=="Harvest" else 1.0)
		ring.rotation.y = game.ui.time*0.65

func _begin() -> void:
	var rig = game.pilot.rig
	var delta: Vector3 = ring.position-game.pilot.position
	rig.rotation.y = atan2(-delta.x,-delta.z)
	target = focus
	rig.equip(pack.tool)
	if kind=="log":
		# Fit an axe to the same animated grip as the pick.
		for part in rig.tool.get_children():
			part.hide()
		S.tube(rig.tool,Vector3(0,0,-0.28),Vector3(0.085,1.12,0.085),Art.BARK,Vector3(90,0,0))
		S.box(rig.tool,Vector3(0,-0.075,-0.71),Vector3(0.13,0.37,0.20),"69829c")
		S.box(rig.tool,Vector3(0,-0.27,-0.71),Vector3(0.10,0.17,0.38),"dae7ff",Vector3(-9,0,0))

func advance(dt: float) -> void:
	for c in quarry:
		if VEINS[c]!="stone" and quarry[c].flash.visible:
			quarry[c].advance(dt,10.0)
	var ui = game.ui
	var pilot = game.pilot
	rest = maxf(0,rest-dt)
	if ui.modal() or game.home.building or ui.respawn:
		ring.hide()
		cancel()
		return
	_nearby()
	var tap: bool = ui.strike_tap
	ui.strike_tap = false
	var held: bool = ui.strike_id!=ui.FREE or ui.key_held
	if focus!=target or not held or ui.jump or not pilot.is_on_floor() or ui.movement().length()>0.1:
		cancel()
	if tap and action=="Craft":
		ui._activate("bag")
		ui.panels.page = "Craft"
		return
	if tap and action=="Trade":
		ui.open_trade()
		return
	if tap and action=="Talk":
		game.village.talk()
		return
	if tap and action=="Gather":
		ui.message(timer_text if timer_text!="" else "Stand close to a tree, boulder or ripe crop")
	if focus==NONE or rest>0:
		return
	if action=="Harvest":
		if tap:
			if kind=="cherry":
				_pick_cherries(focus)
			else:
				game.home.harvest(focus)
			rest = 0.32
		return
	if action=="Mine" and pack.amount("pick")==0:
		if tap:
			ui.message("Craft a pick at the blueprint table with one log",3)
		return
	if not held or ui.jump or not pilot.is_on_floor() or ui.movement().length()>0.1:
		if tap:
			ui.message("Stand still and hold "+action)
		return
	if kind in pack.MINERALS and pack.full():
		ui.message("Inventory full • Sell ore at the market")
		return
	if target==NONE:
		_begin()
	var previous := work
	work += dt/(0.66 if kind=="log" else float([0.66,0.52,0.41][pack.tool]))
	pilot.rig.swing_phase = fmod(work,1.0)
	var hit := floori(previous+0.44)<floori(work+0.44)
	if hit:
		game.chimes.cue("pick")
		var toward: Vector3 = (pilot.position-ring.position).normalized()
		game.chip_burst(ring.position+toward*0.58+Vector3.UP*0.84,kind,toward)
	if kind=="log":
		progress = minf(1.0,work/2.56)
		if progress>=1.0:
			_finish()
		return
	# Each tool impact removes at most one layer. Releasing the button
	# cancels the swing, but leaves damage on the individual deposit.
	var key := str(target)
	var hp: int
	var maximum: int
	if kind=="stone":
		maximum = 3
		hp = clampi(pack.damage.get(key,maximum),1,maximum)
		if hit:
			hp -= 1
	else:
		var vein = quarry[target]
		if hit:
			vein.strike(1+pack.tool)
		hp = vein.health
		maximum = vein.maximum
	progress = 1.0-float(hp)/maximum
	if not hit:
		return
	if hp==0:
		pack.damage.erase(key)
		_finish()
	else:
		pack.damage[key] = hp
		if kind=="stone":
			_boulder(target,game.zone==game.HOME)
		game.dirty = true

func _finish() -> void:
	var label := ""
	if kind=="log":
		pack.adjust("log",3)
		var n: int = pack.sapling_count(randi_range(0,99))
		pack.adjust("sapling",n)
		label = "+3 Logs   +%d Sapling"%n+("s" if n==2 else "")
	elif kind=="stone":
		pack.adjust("stone",3)
		label = "+3 Stone"
	else:
		pack.collect(pack.MINERALS.find(kind))
		label = "+1 "+pack.title(kind)
	if game.zone==game.HOME:
		uproot(target)
	else:
		quarry[target].queue_free()
		quarry.erase(target)
		var delay: float = 14.0 if kind=="stone" else pack.ORES[pack.MINERALS.find(kind)][3]
		pack.quarry_timers[str(target)] = delay
	game.ui.popup(ring.position+Vector3.UP*1.5,label,Color("fff4b6"))
	game.chimes.cue("ore")
	cancel()
	ring.hide()
	game.ui.strike_id = game.ui.FREE
	game.ui.key_held = false
	rest = 0.35
	game._save()

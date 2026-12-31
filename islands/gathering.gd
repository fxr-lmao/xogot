extends Node

const S = preload("res://world/shapes.gd")
const G = preload("res://mining/gems.gd")
const Art = preload("res://islands/art.gd")
const Layout = preload("res://islands/layout.gd")
const NONE := Vector3i(1000,0,1000)
const VEINS := {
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

func setup(world) -> void:
	game = world
	pack = game.account.bag
	for c in pack.trees:
		_tree(c)
	for c in pack.rocks:
		grove[c] = S.joint(game.home,Vector3(c),"Boulder")
		Art.rock(grove[c])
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
		Art.tree(root,posmod(c.x+c.z,3))
	else:
		S.tube(root,Vector3.UP*0.28,Vector3(0.13,0.56,0.13),Art.BARK)
		for i in range(3):
			var width := 0.86-0.18*i
			S.shape(root,"pine",Vector3.UP*(0.52+i*0.22),Vector3(width,0.55,width),["369164","56cb75","acf376"][i])
		S.batch(root)

func plant(c: Vector3i) -> void:
	pack.trees[c] = Layout.SAPLING_TIME
	_tree(c)

func uproot(c: Vector3i) -> void:
	grove[c].queue_free()
	grove.erase(c)
	pack.trees.erase(c)
	pack.rocks.erase(c)

func _vein(c: Vector3i) -> void:
	var root := S.joint(game.village,Vector3(c),"Deposit")
	quarry[c] = root
	Art.rock(root)
	var index: int = pack.MINERALS.find(VEINS[c])
	if index>=0:
		for i in range(5):
			var d := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/5)
			G.crystal(root,index,d*0.46+Vector3.UP*0.68,1.05+0.28*sin(i*2.1),0.55,Vector3(d.z*27,0,-d.x*27))
		G.crystal(root,index,Vector3.UP*0.91,1.24,0.79)
		G.halo(root,Vector3.UP*1.3,3.1,pack.ORES[index][5],0.45)
		S.batch(root)

func grow(dt: float) -> void:
	var foot: Vector3 = game.home.to_local(game.pilot.position)
	for c in pack.trees:
		if pack.trees[c]<=0:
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

func _nearby() -> void:
	focus = NONE
	kind = ""
	var home: bool = game.zone==game.HOME
	var area: Node3D = game.home if home else game.village
	var foot := area.to_local(game.pilot.position)
	var best := 3.25
	var sources := grove if home else quarry
	for c in sources:
		if home and pack.trees.get(c,0)>0:
			continue
		var dist := foot.distance_to(Vector3(c))
		if dist<best:
			best = dist
			focus = c
			kind = ("log" if pack.trees.has(c) else "stone") if home else VEINS[c]
	if home:
		for c in pack.crops:
			if pack.crops[c]==0 and foot.distance_to(Vector3(c))<best:
				best = foot.distance_to(Vector3(c))
				focus = c
				kind = "wheat"
	action = "Gather" if home else "Trade"
	ring.visible = focus!=NONE
	if ring.visible:
		action = "Harvest" if kind=="wheat" else ("Chop" if kind=="log" else "Mine")
		ring.position = area.to_global(Vector3(focus))
		ring.scale = Vector3.ONE*(0.65 if kind=="wheat" else 1.0)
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
	if tap and action=="Trade":
		ui.open_trade()
		return
	if tap and action=="Gather":
		ui.message("Stand close to a cedar, boulder or ripe wheat")
	if focus==NONE or rest>0:
		return
	if kind=="wheat":
		if tap:
			game.home.harvest(focus)
			rest = 0.32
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
	var hits := 3 if kind=="log" else (5 if kind in ["ruby","sunstone"] else 4)
	var previous := work
	work += dt/([0.66,0.52,0.41][pack.tool] as float)
	pilot.rig.swing_phase = fmod(work,1.0)
	progress = minf(1.0,work/(hits-0.44))
	if floori(previous+0.44)<floori(work+0.44):
		game.chimes.cue("pick")
		game._burst(ring.position+Vector3.UP*0.78,Color("e39650" if kind=="log" else "bad6ed"),7)
	if progress>=1.0:
		_finish()

func _finish() -> void:
	var label := ""
	if kind=="log":
		pack.adjust("log",3)
		pack.adjust("sapling",1)
		label = "+3 Logs   +1 Sapling"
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

extends Node3D

const Layout = preload("res://islands/layout.gd")
const Art = preload("res://islands/art.gd")
const S = preload("res://world/shapes.gd")
const M = preload("res://tycoon/machines.gd")
const NONE := Vector3i(1000,0,1000)
const RANGE := 3.25
var game
var pack
var sources := {}
var active_sources := {}
var pieces := {}
var rotors := {}
var fields := {}
var focus := NONE
var action := ""
var building := false
var saved_yaw := 0.0
var camera := Camera3D.new()
var grid := preload("res://islands/grid.gd").new()
var border: Node3D
var cursor := NONE
var farm_time := 0.0
var cooldown := 0.0

func setup(root_game) -> void:
	game = root_game
	pack = game.account.bag
	Art.land(self,false)
	add_child(grid)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.8
	for c in Layout.TREES+Layout.ROCKS:
		var key := str(c.x)+"/"+str(c.z)
		sources[key] = c
		if not pack.cooldowns.has(key):
			_grow(c)
	for key in pack.cooldowns.keys():
		if not sources.has(key):
			pack.cooldowns.erase(key)
	for c in pack.builds:
		_build(c)
	for c in pack.crops:
		_crop(c)
	border = S.joint(self,Vector3.ZERO,"Target")
	for i in range(4):
		var d := Vector3.BACK.rotated(Vector3.UP,PI*i/2)
		M.light(border,d*0.49+Vector3.UP*0.061,Vector3(1.05,0.04,0.058),"feec6b",Vector3(0,90*i,0))
	S.batch(border,false)
	border.hide()

func _grow(c: Vector3i) -> void:
	var root := S.joint(self,Vector3(c),"Resource")
	if c in Layout.TREES:
		Art.tree(root,Layout.TREES.find(c))
	else:
		Art.rock(root)
	active_sources[c] = root

func _build(c: Vector3i) -> void:
	var id: String = pack.builds[c]
	var root := S.joint(self,Vector3(c),"Placed")
	var rotor := Art.piece(root,id)
	var extent := Vector3.ONE
	if id=="mill":
		rotors[c] = rotor
		extent = Vector3(0.9,2.4,0.9)
	elif id=="lamp":
		extent = Vector3(0.44,1.56,0.44)
	S.solid(root,Vector3.UP*(extent.y*0.5-1.0),extent)
	pieces[c] = root

func _stage(c: Vector3i) -> int:
	return 3-ceili(3.0*pack.crops[c]/Layout.GROW)

func _crop(c: Vector3i) -> void:
	if fields.has(c):
		fields[c].queue_free()
	var root := S.joint(self,Vector3(c),"Grain")
	Art.crop(root,_stage(c))
	fields[c] = root

func _tend(dt: float) -> void:
	var foot := to_local(game.pilot.position)
	for key in pack.cooldowns.keys():
		var c: Vector3i = sources[key]
		pack.cooldowns[key] = maxf(0.0,pack.cooldowns[key]-dt)
		game.dirty = true
		if pack.cooldowns[key]<=0 and foot.distance_to(Vector3(c))>1.6:
			pack.cooldowns.erase(key)
			_grow(c)
	for c in pack.crops:
		if pack.crops[c]>0:
			var previous := _stage(c)
			pack.crops[c] = maxf(0,pack.crops[c]-dt)
			game.dirty = true
			if previous!=_stage(c):
				_crop(c)
		if pack.crops[c]==0:
			for mill in rotors:
				if Vector3(c).distance_to(Vector3(mill+Vector3i.DOWN))<=4.01:
					pack.adjust("wheat",1)
					pack.crops[c] = Layout.GROW
					_crop(c)
					game.dirty = true
					if visible:
						game.ui.popup(to_global(Vector3(c)+Vector3.UP),"+1 Wheat",Color("ffe374"))
					break

func _find_nearby() -> void:
	focus = NONE
	action = ""
	var best := RANGE
	var foot := to_local(game.pilot.position)
	for c in active_sources:
		var dist := foot.distance_to(Vector3(c))
		if dist<=best:
			best = dist
			focus = c
			action = "Chop" if c in Layout.TREES else "Break"
	for c in fields:
		if pack.crops[c]>0:
			continue
		var dist := foot.distance_to(Vector3(c))
		if dist<=best:
			best = dist
			focus = c
			action = "Harvest"
	if focus!=NONE:
		border.position = Vector3(focus)
		border.scale = Vector3.ONE*(1.65 if action=="Break" else 1.04)
	border.visible = focus!=NONE

func gather() -> void:
	if cooldown>0 or building or not visible or game.ui.modal():
		return
	_find_nearby()
	if focus==NONE:
		game.ui.message("Move closer to a tree, boulder or ripe wheat")
		return
	var p = game.pilot
	var at := to_global(Vector3(focus))
	var delta: Vector3 = at-p.position
	p.rig.rotation.y = atan2(-delta.x,-delta.z)
	var label := ""
	if action=="Harvest":
		pack.adjust("wheat",1)
		pack.adjust("seed",2)
		pack.crops.erase(focus)
		fields[focus].queue_free()
		fields.erase(focus)
		label = "+1 Wheat   +2 Seeds"
	else:
		var tree := action=="Chop"
		var kind := "log" if tree else "stone"
		pack.adjust(kind,3)
		pack.cooldowns[str(focus.x)+"/"+str(focus.z)] = 22.0 if tree else 16.0
		active_sources[focus].queue_free()
		active_sources.erase(focus)
		label = "+3 "+pack.title(kind)
	game.ui.popup(at+Vector3.UP*1.4,label,Color("fff4b6"))
	game.chimes.cue("ore" if action=="Harvest" else "pick")
	game._burst(at+Vector3.UP*0.65,Color("a0ea6a" if action!="Break" else "94b8de"),13)
	cooldown = 0.33
	game._save()
	_find_nearby()

func set_mode(id: String) -> void:
	if id not in pack.BAR:
		return
	if not building:
		saved_yaw = game.pilot.yaw
	pack.selected = id
	building = id!="hand"
	grid.sync(pack)
	cursor = NONE
	game.ui.clear_input(true)
	game.ui.toast_time = 0
	border.hide()
	if building:
		_snap_camera()
		camera.make_current()
	else:
		game.pilot.yaw = saved_yaw
		game.pilot.camera.make_current()

func _snap_camera() -> void:
	var goal := to_local(game.pilot.position)
	camera.position = goal+Vector3(0,16,6)
	camera.rotation.x = -atan2(16,6)
	game.pilot.yaw = 0.0

func _occupied(c: Vector3i) -> bool:
	var foot := to_local(game.pilot.position)
	var top := float(c.y)
	if pack.selected=="mill":
		top += 1.4
	elif pack.selected=="lamp":
		top += 0.56
	return absf(foot.x-c.x)<0.86 and absf(foot.z-c.z)<0.86 and foot.y<top-0.01 and foot.y+1.86>c.y-1

# Resolve a tap against the actual top or side of a cell. Beyond the
# shoreline the waterline plane permits building a bridge into empty space.
func pick(point: Vector2) -> Vector3i:
	var ray := camera.project_ray_normal(point)
	var start := camera.project_ray_origin(point)
	var query := PhysicsRayQueryParameters3D.create(start,start+ray*60.0,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var pos := to_local(start+ray*((global_position.y-start.y)/ray.y))
	if not hit.is_empty():
		var normal: Vector3 = hit.normal
		pos = to_local(hit.position)-normal*0.025
		var cell := Vector3i(roundi(pos.x),ceili(pos.y),roundi(pos.z))
		for i in range(3):
			var root := cell-Vector3i.UP*i
			if pack.builds.get(root,"") in ["mill","lamp"]:
				return root
		if pack.selected in ["seed","remove"]:
			return cell
		return cell+Vector3i(normal.round())
	return Vector3i(roundi(pos.x),0,roundi(pos.z))

func problem(c: Vector3i,id: String) -> String:
	if absi(c.x)>Layout.LIMIT or absi(c.z)>Layout.LIMIT or c.y>Layout.HEIGHT or c.y<0:
		return "Outside the build area"
	if id=="remove":
		if pack.crops.has(c):
			return ""
		if not pack.builds.has(c):
			return "Only placed blocks and crops can be reclaimed"
		if pack.builds.has(c+Vector3i.UP):
			return "Remove the block on top first"
		if not Layout.connected_after_removal(c,pack.builds):
			return "Keep a connection to the island"
		return ""
	if Layout.protected(c):
		return "Keep paths, resources and portals clear"
	if pack.amount(id)<=0:
		return "Out of "+pack.title(id)+"   •   Open Inventory"
	if id=="seed":
		if pack.crops.size()>=Layout.MAX_CROPS:
			return "Crop limit reached"
		if not Layout.fertile(c,pack.builds) or pack.crops.has(c):
			return "Plant on empty grass"
		return ""
	if id not in pack.PLACED or not Layout.supported(c,id,pack.builds):
		return "Place on a block or extend the island edge"
	if pack.crops.has(c+Vector3i.DOWN):
		return "Harvest or reclaim this crop first"
	if pack.builds.size()>=Layout.MAX_BLOCKS:
		return "Block limit reached"
	if _occupied(c):
		return "Step aside to place here"
	return ""

func place(c: Vector3i) -> void:
	if not building or not visible or game.ui.modal():
		return
	var id: String = pack.selected
	var error := problem(c,id)
	if not error.is_empty():
		game.ui.message(error)
		game.chimes.cue("denied")
		return
	if id=="remove":
		if pack.crops.has(c):
			if pack.crops[c]==0:
				pack.adjust("wheat",1)
				pack.adjust("seed",1)
			pack.adjust("seed",1)
			pack.crops.erase(c)
			fields[c].queue_free()
			fields.erase(c)
		else:
			pack.adjust(pack.builds[c],1)
			pack.builds.erase(c)
			rotors.erase(c)
			pieces[c].queue_free()
			pieces.erase(c)
	elif id=="seed":
		pack.adjust(id,-1)
		pack.crops[c] = Layout.GROW
		_crop(c)
	else:
		pack.adjust(id,-1)
		pack.builds[c] = id
		_build(c)
	grid.sync(pack)
	game.ui.toast_time = 0
	game.chimes.cue("pick" if id=="remove" else "star")
	game._burst(to_global(Vector3(c)),Color("64ffd4"),5)
	game._save()

func advance(dt: float) -> void:
	cooldown = maxf(0,cooldown-dt)
	farm_time += dt
	if farm_time>=0.25:
		_tend(farm_time)
		farm_time = 0.0
	if not visible:
		return
	for rotor in rotors.values():
		rotor.rotate_z(dt*1.35)
	var ui = game.ui
	if building:
		_snap_camera()
		if ui.paint_id!=ui.FREE:
			cursor = pick(ui.paint_point)
		else:
			cursor = NONE
		border.visible = cursor!=NONE
		if border.visible:
			border.scale = Vector3.ONE
			border.position = Vector3(cursor)
	else:
		_find_nearby()
	if ui.place_request:
		var spot := pick(ui.paint_point)
		ui.place_request = false
		place(spot)
	if ui.strike_tap:
		ui.strike_tap = false
		if building:
			ui.message("Tap a square to "+("reclaim it" if pack.selected=="remove" else "place "+pack.title(pack.selected)))
		else:
			gather()

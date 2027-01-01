extends Node3D

const Layout = preload("res://islands/layout.gd")
const Art = preload("res://islands/art.gd")
const S = preload("res://world/shapes.gd")
const M = preload("res://tycoon/machines.gd")
const NONE := Vector3i(1000,0,1000)
const REACH := 7.0
var game
var pack
var rows := {}
var pieces := {}
var rotors := {}
var fields := {}
var building := false
var bench := preload("res://islands/workshop.gd").new()
var grid := preload("res://islands/grid.gd").new()
var border: Node3D
var cursor := NONE
var farm_time := 0.0

func setup(root_game) -> void:
	game = root_game
	pack = game.account.bag
	var rng := RandomNumberGenerator.new()
	rng.seed = 678
	Art.sky(self,rng,false)
	Art.portal_islet(self)
	add_child(bench)
	bench.setup(pack)
	for z in range(-8,9):
		rows[z] = Art.turf_row(self,z,pack)
	add_child(grid)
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
	var crop: Dictionary = pack.crops[c]
	return 3-ceili(3.0*crop.left/Layout.GROW[crop.id])

func _crop(c: Vector3i) -> void:
	if fields.has(c):
		fields[c].queue_free()
	var root := S.joint(self,Vector3(c),"Grain")
	Art.crop(root,_stage(c),pack.crops[c].id)
	fields[c] = root

func _tend(dt: float) -> void:
	game.gathering.grow(dt)
	for c in pack.crops.keys():
		var crop: Dictionary = pack.crops[c]
		if crop.left>0:
			var previous := _stage(c)
			crop.left = maxf(0,crop.left-dt)
			game.dirty = true
			if previous!=_stage(c):
				_crop(c)
		if crop.left==0:
			for mill in rotors:
				if Vector3(c).distance_to(Vector3(mill+Vector3i.DOWN))<=4.01:
					harvest(c,true)
					break

# Picking, digging up a ripe bed and automatic mills share one drop rule.
func harvest(c: Vector3i,automatic := false) -> void:
	if not pack.crops.has(c) or pack.crops[c].left>0:
		return
	var seed_id: String = pack.crops[c].id
	var food: String = Layout.PRODUCE[seed_id]
	var seeds: int = pack.seed_count(randi_range(0,99))
	pack.adjust(food,1)
	pack.adjust(seed_id,seeds)
	var label: String = "+1 "+pack.title(food)+"    "+["No seeds","+1 seed","+2 seeds"][seeds]
	if automatic and pack.amount(seed_id)>0:
		pack.adjust(seed_id,-1)
		pack.crops[c].left = Layout.GROW[seed_id]
		_crop(c)
		label = "+1 "+pack.title(food)+"   •   Replanted"
	else:
		pack.crops.erase(c)
		fields[c].queue_free()
		fields.erase(c)
		if Layout.core(c):
			_redraw_row(c.z)
		grid.sync(pack)
	var at := to_global(Vector3(c))
	if visible:
		game.ui.popup(at+Vector3.UP*1.4,label,Color("fff4b6"))
	if automatic:
		game.dirty = true
	else:
		game.chimes.cue("ore")
		game._burst(at+Vector3.UP*0.65,Color("a0ea6a"),12)
		game._save()

func set_mode(id: String) -> void:
	if not pack.select(id):
		return
	game.gathering.cancel()
	building = id not in ["axe","pick"]
	grid.sync(pack)
	cursor = NONE
	game.ui.clear_input(true)
	game.ui.toast_time = 0
	border.hide()

func _occupied(c: Vector3i) -> bool:
	var foot := to_local(game.pilot.position)
	var top := float(c.y)
	if pack.selected=="mill":
		top += 1.4
	elif pack.selected=="lamp":
		top += 0.56
	return absf(foot.x-c.x)<0.86 and absf(foot.z-c.z)<0.86 and foot.y<top-0.01 and foot.y+1.86>c.y-1

# Raycast from the live chase camera. Empty waterline squares just outside
# the shore and holes in the turf can be hit without a collider.
func pick(point: Vector2) -> Vector3i:
	var camera: Camera3D = game.pilot.camera
	var ray := camera.project_ray_normal(point)
	var start := camera.project_ray_origin(point)
	var query := PhysicsRayQueryParameters3D.create(start,start+ray*22.0,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	# A ray through an opening can hit the far wall below the turf.
	# Prefer the empty square where it crossed the construction plane.
	if hit.is_empty() or (hit.position.y<global_position.y-0.001 and start.y>global_position.y):
		if ray.y>=-0.001:
			return NONE
		var dist := (global_position.y-start.y)/ray.y
		if dist<0 or dist>22.0:
			return NONE
		var plane := to_local(start+ray*dist)
		return Vector3i(roundi(plane.x),0,roundi(plane.z))
	var normal: Vector3 = hit.normal
	var pos := to_local(hit.position)-normal*0.025
	var cell := Vector3i(roundi(pos.x),ceili(pos.y),roundi(pos.z))
	for i in range(4):
		var base := cell-Vector3i.UP*i
		if pack.builds.get(base,"") in ["mill","lamp"] or game.gathering.grove.has(base):
			return base
	if pack.selected in Layout.GROW or pack.selected in Layout.SAPLINGS or pack.selected=="remove":
		return cell
	return cell+Vector3i(normal.round())

func problem(c: Vector3i,id: String) -> String:
	if c==NONE or to_local(game.pilot.position).distance_to(Vector3(c))>REACH:
		return "Move closer to the square"
	if absi(c.x)>Layout.LIMIT or absi(c.z)>Layout.LIMIT or c.y>Layout.HEIGHT or c.y<0:
		return "Outside the build area"
	if pack.at_bench(c):
		return "Keep the crafting table clear"
	if Layout.protected(c):
		return "Keep the portal and spawn clear"
	if pack.cherries.has(c) and id=="remove":
		return ""
	if pack.rocks.has(c) or pack.trees.get(c,-1)==0:
		return "Exit building and hold Chop or Mine"
	if id=="remove":
		if pack.crops.has(c) or pack.trees.has(c):
			return ""
		if Layout.below(c,pack.builds,pack.holes)=="":
			return "Aim at a block or plant"
		if pack.builds.has(c+Vector3i.UP):
			return "Remove the block on top first"
		if not Layout.connected_after_removal(c,pack.builds,pack.holes):
			return "Keep a connection to the island"
		return ""
	if pack.amount(id)<=0:
		return "Out of "+pack.title(id)+"   •   Open Inventory"
	if id in Layout.GROW or id in Layout.SAPLINGS:
		if id in Layout.GROW and pack.crops.size()>=Layout.MAX_CROPS:
			return "Crop limit reached"
		if id in Layout.SAPLINGS and pack.trees.size()>=Layout.MAX_TREES:
			return "Tree limit reached"
		if not Layout.fertile(c,pack.builds,pack.holes) or pack.crops.has(c) or pack.trees.has(c):
			return "Plant on empty grass"
		return ""
	if id not in pack.PLACED or not Layout.supported(c,id,pack.builds,pack.holes):
		return "Place on a block or extend the island edge"
	var under := c+Vector3i.DOWN
	if pack.crops.has(under) or game.gathering.grove.has(under):
		return "Clear this square first"
	if pack.builds.size()>=Layout.MAX_BLOCKS and not (id=="turf" and pack.holes.has(c)):
		return "Block limit reached"
	if _occupied(c):
		return "Step aside to place here"
	return ""

func _redraw_row(z: int) -> void:
	if not rows.has(z):
		return
	rows[z].queue_free()
	rows[z] = Art.turf_row(self,z,pack)

func place(c: Vector3i) -> void:
	if not building or not visible or game.ui.modal():
		return
	var id: String = pack.selected
	var was_hole: bool = pack.holes.has(c)
	var error := problem(c,id)
	if not error.is_empty():
		game.ui.message(error)
		game.chimes.cue("denied")
		return
	if id=="remove":
		if pack.crops.has(c):
			if pack.crops[c].left==0:
				harvest(c)
				return
			pack.adjust(pack.crops[c].id,1)
			pack.crops.erase(c)
			fields[c].queue_free()
			fields.erase(c)
		elif pack.trees.has(c):
			pack.adjust("cherry_pit" if pack.cherries.has(c) else "sapling",1)
			game.gathering.uproot(c)
		elif pack.builds.has(c):
			pack.adjust(pack.builds[c],1)
			pack.builds.erase(c)
			rotors.erase(c)
			pieces[c].queue_free()
			pieces.erase(c)
		else:
			pack.adjust("turf",1)
			pack.holes[c] = true
	else:
		pack.adjust(id,-1)
		if id in Layout.GROW:
			pack.crops[c] = {"id":id,"left":Layout.GROW[id]}
			_crop(c)
		elif id in Layout.SAPLINGS:
			game.gathering.plant(c,id)
		elif id=="turf" and pack.holes.has(c):
			pack.holes.erase(c)
		else:
			pack.builds[c] = id
			_build(c)
	if Layout.core(Vector3i(c.x,0,c.z)) and c.y<=1:
		_redraw_row(c.z)
		if was_hole!=pack.holes.has(c):
			_redraw_row(c.z-1)
			_redraw_row(c.z+1)
	if id!="remove" and pack.amount(id)<=0:
		set_mode("axe")
	else:
		grid.sync(pack)
	game.ui.toast_time = 0
	game.chimes.cue("pick" if id=="remove" else "star")
	game._burst(to_global(Vector3(c)),Color("64ffd4"),5)
	game._save()

func advance(dt: float) -> void:
	if pack.upgrade_left>0:
		game.dirty = true
		if pack.advance_upgrade(dt):
			bench.rebuild(pack)
			game.chimes.cue("purchase")
			game.ui.message(pack.STATIONS[pack.tier-1]+" ready",3)
			game._save()
	bench.refresh(pack,dt)
	if building and pack.selected!="remove" and pack.amount(pack.selected)==0:
		set_mode("axe")
	farm_time += dt
	if farm_time>=0.25:
		_tend(farm_time)
		farm_time = 0.0
	if not visible:
		return
	for rotor in rotors.values():
		rotor.rotate_z(dt*1.35)
	var ui = game.ui
	if not building or ui.modal():
		border.hide()
		return
	grid.follow(pack,to_local(game.pilot.position))
	var aiming: bool = ui.paint_id!=ui.FREE or ui.place_request
	cursor = pick(ui.paint_point if aiming else ui.aim())
	border.visible = cursor!=NONE and problem(cursor,pack.selected)==""
	if border.visible:
		border.position = Vector3(cursor)
	if ui.place_request or ui.strike_tap:
		ui.place_request = false
		ui.strike_tap = false
		place(cursor)

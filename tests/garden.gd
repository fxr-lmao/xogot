# Main scene integration: the same touch and physics paths as the tablet.
extends SceneTree

const World = preload("res://Driftgarden.tscn")
const Economy = preload("res://tycoon/economy.gd")
const Pack = preload("res://islands/inventory.gd")
const Layout = preload("res://islands/layout.gd")
var game
var ui
var book
var inv
var home
var path := ""
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,label: String) -> void:
	if ok:
		print("pass  ",label)
	else:
		push_error(label)
		failed += 1

# Verify the visual floor separately from the physics raycasts. Every
# horizontal triangle must point up, with exactly 1 m² per occupied cell.
func surface_cells(parent: Node3D) -> Dictionary:
	var points: PackedVector3Array = parent.get_node("Ground").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var areas := {}
	for i in range(0,points.size(),3):
		var a := points[i]
		var b := points[i+1]
		var c := points[i+2]
		if a.y!=0 or b.y!=0 or c.y!=0:
			continue
		var cell := Vector3i(((a+b+c)/3.0).round())
		var area := (c-a).cross(b-a).y*0.5
		if area<=0.0:
			return {}
		areas[cell] = areas.get(cell,0.0)+area
	return areas

func single_floor(parent: Node3D,expected: int) -> bool:
	var areas := surface_cells(parent)
	return areas.size()==expected and areas.values().all(func(v): return is_equal_approx(v,1.0))

func frames(n: int) -> void:
	for i in range(n):
		await physics_frame

func touch(at: Vector2,down: bool,finger := 1) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.pressed = down
	e.position = at
	ui._input(e)

func tap(at: Vector2) -> void:
	touch(at,true)
	touch(at,false)

func panel(key) -> void:
	var buttons: Dictionary = ui.panels.regions(ui.guide_open)
	if not buttons.has(key):
		check(false,"no control for "+str(key))
		return
	tap(buttons[key].get_center())

func start() -> void:
	game = World.instantiate()
	game.save_path = path
	root.add_child(game)
	ui = game.ui
	book = game.account
	inv = book.bag
	home = game.home
	ui.sound_on = false
	await frames(12)

func move_to(pos: Vector3) -> void:
	game.pilot.position = pos+Vector3.UP*0.01
	game.pilot.velocity = Vector3.ZERO
	await frames(7)

func select(id: String) -> void:
	if id=="remove":
		if home.building:
			tap(ui.centers.view)
			await frames(3)
		tap(ui.centers.view)
	elif inv.bar.has(id):
		tap(ui.bar_rect(inv.bar.find(id)).get_center())
	else:
		await choose(id)
	await frames(3)

func square(c: Vector3i) -> Vector2:
	return game.pilot.camera.unproject_position(home.to_global(Vector3(c)))

func check_varieties() -> void:
	var trial := Pack.new()
	var wallet := Economy.new()
	wallet.cash = 75
	check(trial.trade("bell_seed",wallet,true,1) and trial.trade("kite_seed",wallet,true,1) and wallet.cash==0,"Fern’s new seed prices are charged exactly once")
	trial.collect(1)
	trial.adjust("kitefruit",2)
	check(not trial.craft("moon_seed") and trial.amount("kitefruit")==2,"moon seed recipe is gated before any cost is taken")
	trial.tier = 3
	check(trial.craft("moon_seed") and trial.amount("moon_seed")==2 and trial.amount("amethyst")==0,"crystal workshop converts winged fruit and a crystal into seeds")
	var legacy := trial.pack()
	legacy.garden.erase("tier")
	legacy.garden.erase("bar")
	legacy.garden.supplies.erase("axe")
	legacy.garden.supplies["turf"] = 4
	var restored := Pack.new()
	restored.restore(legacy)
	check(restored.amount("axe")==1 and restored.amount("pick")==1 and restored.amount("turf")==4 and restored.bar.has("turf"),"existing harvest saves retain their pick and earned supplies")
	for stage in range(4):
		var forms := {}
		for id in Layout.GROW:
			var bed := Node3D.new()
			home.Art.crop(bed,stage,id)
			# Compare geometry independently of materials and batching order.
			var geometry := PackedStringArray()
			for child in bed.get_children():
				if child is MultiMeshInstance3D:
					var multi: MultiMesh = child.multimesh
					for n in range(multi.instance_count):
						geometry.append(str(multi.mesh.get_instance_id(),multi.get_instance_transform(n)))
			geometry.sort()
			forms["|".join(geometry)] = id
			bed.free()
		check(forms.size()==Layout.GROW.size(),"distinct geometry at crop stage "+str(stage))

func check_houses() -> void:
	var huts := 0
	var supported := true
	var park: Node3D = game.village.get_node("Market gardens")
	for house in park.get_children():
		if not house is StaticBody3D or house.get_child(0).shape.size!=Vector3(4.6,3.36,3.9):
			continue
		huts += 1
		for dx in [-2.37,2.37]:
			for dz in [-2.02,2.02]:
				var corner: Vector3 = house.position+Vector3(dx,0,dz)
				var z := roundi(corner.z)
				if z< -26 or z>19 or absf(corner.x)>mini(30,42-absi(z+4))+0.5:
					supported = false
	check(huts==9 and supported,"every corner of each house sits inside the market shoreline")

func check_restore() -> void:
	var original := Pack.new()
	for n in range(57):
		original.collect(n%4)
	var copy := Pack.new()
	copy.restore(JSON.parse_string(JSON.stringify(original.pack())))
	check(copy.size()==57 and copy.stock==original.stock,"ore stacks survive reload above the classic bag cap")
	var rows := [[12,1,0,"lamp"],[12,0,0,"plank"],[11,0,0,"brick"],[13,2,0,"brick"],
		[3,1,4,"fake"],[3,1,4.5,"brick"],[0,1,5,"brick"],[0,1,-22,"turf"],null]
	var restored := Layout.restore_blocks(rows,{})
	check(restored.size()==3 and restored.get(Vector3i(12,1,0))=="lamp","load resolves supports in any order and rejects unsafe blocks")
	var crops := Layout.restore_crops([[12,0,0,0],[4,0,2,{"id":"seed","left":9}],[0,0,5,{"id":"seed","left":1}],[4,0,3,{"id":"potato_seed","left":-1}]],restored,{})
	check(crops.size()==1 and crops[Vector3i(4,0,2)].left==9,"only supported crops with valid timers restore")
	var wallet := Economy.new()
	var count: int = copy.amount("seed")
	check(not copy.trade("seed",wallet,true,1) and copy.amount("seed")==count,"the market refuses purchases without money")
	check(not copy.deliver(wallet) and wallet.cash==0 and copy.jobs==0,"orders require their ingredients")
	check(not copy.trade("axe",wallet,false,1) and copy.amount("axe")==1,"permanent tools cannot be sold")

	var seeds := [0,0,0]
	var wood := [0,0,0]
	for i in range(100):
		seeds[Pack.seed_count(i)] += 1
		wood[Pack.sapling_count(i)] += 1
	check(seeds==[5,65,30],"every seed drop outcome has the specified probability")
	check(wood==[0,90,10],"at least one sapling and a 10 percent chance of two")
	check(Layout.SAPLING_TIME==180.0,"trees take three minutes")
	check(Pack.BUY.cherry_pit>Pack.BUY.potato_seed and Pack.BUY.cherry_pit>Pack.BUY.carrot_seed,"fruit trees carry a premium")

func shop(which: String) -> void:
	var stall: Vector3 = game.village.SHOPS[which].at
	await move_to(game.village.to_global(stall+Vector3.BACK*2.0))
	check(game.gathering.action=="Trade" and game.village.vendor()==which,"trade available at "+which)
	tap(ui.centers.strike)
	await frames(3)
	check(ui.bag_open and ui.panels.store==which,"counter opens "+which)

func choose(id: String) -> void:
	tap(ui.centers.bag)
	panel("item_"+id)
	panel("use")
	await frames(3)
	check(inv.selected==id and home.building,"equip "+id+" from inventory")

func hold(n: int) -> void:
	touch(ui.centers.strike,true)
	await frames(n)
	touch(ui.centers.strike,false)
	await frames(3)

func floor_at(c: Vector3i) -> bool:
	var at: Vector3 = home.to_global(Vector3(c))
	var q := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.4,at-Vector3.UP*0.4,1)
	return not home.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func crossing(to: int) -> void:
	var from: int = game.zone
	var gate = game.portals[from]
	await move_to(gate.global_position)
	check(game.zone==from and game.transit>0 and ui.modal(),"gate starts an animated crossing before changing islands")
	tap(ui.centers.bag)
	await frames(34)
	check(game.zone==to and game.transit>0.5 and not ui.bag_open,"crossing blocks input through the midpoint")
	await frames(43)
	var arrival: Vector3 = game.portals[to].to_local(game.pilot.position)
	check(not ui.modal() and game.pilot.is_on_floor() and arrival.distance_to(Vector3(0,0,2))<0.05,"safe landing 2 m in front of the paired arch")
	check(game.pilot.pivot.global_basis.z.dot(game.portals[to].global_basis.z)< -0.6,"camera looks away from the exit")
	await frames(18)
	check(game.zone==to and game.transit<0,"no immediate bounce through the gate")
	var arch = game.portals[to]
	for angle in [0.0,0.6,-0.6,PI]:
		game.pilot.yaw = angle
		await frames(3)
		check(arch.is_visible_in_tree(),"the arch remains visible at angle "+str(angle))

func run() -> void:
	check_restore()
	root.size = Vector2i(1152,768)
	path = "user://garden-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	await start()
	check(book.cash==0 and inv.mined==0 and inv.tool==0 and inv.jobs==0 and inv.builds.is_empty() and inv.owned()==["axe"] and inv.bar==["axe"],"new saves have only an axe and no starter currency")
	check(inv.crops.size()==3 and inv.crops.values().all(func(c): return c.left==0 and c.id=="seed"),"three mature wheat beds at spawn")
	check(inv.trees.size()==1 and inv.trees[Layout.TREES[0]]==0,"one mature starter tree")
	check(game.zone==game.HOME and home.visible and not game.village.visible and inv is Pack,"new scene starts at home with stacked inventory")
	check(not game.has_node("Production") and not game.has_node("Island") and not game.get("mine") and game.portals.size()==2,"no Skypark, cavern or alternate portal")
	check(game.gathering.action=="Harvest" and game.pilot.camera.current,"ripe wheat and a usable camera on arrival")
	check_houses()
	check_varieties()
	var market_tiles := 0
	for z in range(-26,20):
		market_tiles += 2*mini(30,42-absi(z+4))+1
	check(single_floor(game.village.get_node("Terraces"),market_tiles),"one top surface across grass, paving and the quarry")
	check(single_floor(home.get_node("Lantern Rock"),77),"one continuous floor on the portal islet")
	check(single_floor(home.rows[1],21),"garden path and grass meet on a single plane")
	tap(ui.centers.pilot)
	check(ui.locker.active and ui.locker.model.suit.sprout and game.pilot.rig.suit.brush,"outfit opens the animated fox preview")
	tap(ui.locker.regions().astro.get_center())
	check(book.astronaut and game.pilot.rig.suit.astronaut and ui.locker.model.suit.astronaut,"switch to original astronaut in the world and preview")
	tap(ui.locker.regions().fox.get_center())
	check(not book.astronaut and game.pilot.rig.suit.brush,"fox can be selected again")
	var suit = game.pilot.rig.suit
	suit.animate(0.016,36000,0,0,0,0,0,false)
	var start_yaw: float = suit.brush.rotation.y
	suit.animate(0.016,36000.016,7,0.24,0,7,0,false)
	check(absf(suit.brush.rotation.y-start_yaw)<0.11,"tail phase stays continuous on a jump after ten hours")
	tap(ui.locker.regions().hit.get_center())
	check(ui.show_hitbox,"hitbox overlay is available in the outfit panel")
	tap(ui.locker.regions().hit.get_center())
	tap(ui.locker.regions().done.get_center())
	tap(ui.centers.bag)
	check(ui.panels.regions(false).has("item_axe") and not ui.panels.regions(false).has("item_pick") and not ui.panels.regions(false).has("item_stone"),"only owned stacks get inventory controls")
	panel("close")
	var gate_label: Vector2 = game.pilot.camera.unproject_position(game.portals[0].global_position+Vector3.UP*4.17)
	check(gate_label.y>108 and gate_label.y<ui.size.y-150,"portal label in view at landscape spawn")
	tap(ui.centers.view)
	await frames(4)
	check(home.building and home.border.visible,"default build crosshair selects a square within reach")
	tap(ui.centers.view)
	await frames(4)
	tap(ui.centers.travel)
	await frames(4)
	check(ui.guide_open and ui.panels.regions(true).size()==1,"field guide cannot teleport around the bridge")
	panel("close")
	tap(ui.centers.strike)
	await frames(25)
	check(inv.amount("wheat")==1 and inv.amount("seed") in [0,1,2] and inv.crops.size()==2,"harvest pays one wheat and a rolled seed count")
	await move_to(Vector3(2.5,0,3))
	for i in range(2):
		tap(ui.centers.strike)
		await frames(22)
	check(inv.amount("wheat")==3 and inv.crops.is_empty(),"all starter wheat can be picked immediately")
	await move_to(Vector3(4,0,1))
	await hold(35)
	check(inv.damage.is_empty() and game.pilot.rig.equipped<0,"the axe cannot mine rocks")
	inv.adjust("seed",8-inv.amount("seed"))
	await move_to(Vector3(-4,0,3))
	tap(ui.centers.strike)
	await frames(4)
	check(inv.amount("log")==0 and game.gathering.action=="Chop","a tap cannot instantly chop a tree")
	touch(ui.centers.strike,true)
	await frames(45)
	check(game.gathering.progress>0 and game.pilot.rig.equipped>=0 and inv.amount("log")==0,"visible axe swings before reward")
	touch(ui.centers.strike,false)
	await frames(14)
	check(game.gathering.progress==0 and game.pilot.rig.equipped<0,"releasing cancels chopping")
	await hold(117)
	check(inv.amount("log")==3 and inv.amount("sapling") in [1,2] and not inv.trees.has(Layout.TREES[0]),"felled cedar drops logs and a sapling")
	tap(ui.centers.bag)
	await frames(4)
	check(ui.bag_open and ui.panels.page=="Items" and not ui.panels.regions(false).has("market"),"inventory has no travel shortcut")
	panel("Orders")
	await frames(2)
	check(not ui.panels.regions(false).has("deliver"),"orders require physically visiting Kite Island")
	panel("Craft")
	panel("recipe_plank")
	panel("craft")
	check(inv.amount("log")==3 and inv.amount("plank")==0,"crafting is blocked away from the table")
	panel("close")
	await move_to(home.bench.position+Vector3.BACK*1.3)
	tap(ui.centers.strike)
	await frames(3)
	check(ui.bag_open and ui.panels.page=="Craft","use the table in the world")
	panel("recipe_pick")
	panel("craft")
	panel("craft")
	check(inv.amount("pick")==1 and inv.amount("log")==2,"craft a single permanent pick")
	panel("recipe_plank")
	panel("craft")
	await frames(3)
	panel("craft")
	check(inv.amount("plank")==10 and inv.amount("log")==0 and not inv.owned().has("log"),"one tree supplies a pick and ten planks")
	panel("recipe_mill")
	panel("craft")
	check(inv.amount("mill")==0 and inv.amount("plank")==10,"an unaffordable recipe consumes nothing")
	panel("close")
	await move_to(Vector3(-4,0,3))
	tap(ui.centers.bag)
	panel("item_seed")
	var old_camera: Transform3D = game.pilot.camera.global_transform
	panel("use")
	await frames(8)
	check(home.building and game.pilot.camera.current and inv.selected=="seed" and old_camera.basis.is_equal_approx(game.pilot.camera.global_basis) and old_camera.origin.distance_to(game.pilot.camera.global_position)<0.01,"selecting a stack preserves the chase camera")
	var plot := Vector3i(-2,0,1)
	touch(square(plot),true)
	await frames(2)
	check(home.cursor==plot and not inv.crops.has(plot),"a held finger previews a square without spending")
	ui._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	ui._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	touch(square(plot),false)
	await frames(2)
	check(inv.amount("seed")==8 and not inv.crops.has(plot),"focus loss cancels placement")
	tap(square(plot))
	await frames(3)
	check(inv.crops.has(plot) and inv.amount("seed")==7,"perspective ray plants wheat on the selected grass")
	tap(square(plot))
	await frames(4)
	check(inv.amount("seed")==7,"duplicate planting cannot consume a seed")
	await select("plank")
	var base := Vector3i(-3,0,1)
	tap(square(base))
	await frames(4)
	tap(square(base+Vector3i.UP))
	await frames(4)
	check(inv.builds.size()==2 and inv.builds.get(base+Vector3i.UP*2)=="plank" and inv.amount("plank")==8,"taps stack solid blocks on the selected column")
	home.place(Vector3i(-4,1,3))
	home.place(Vector3i(0,1,5))
	check(inv.builds.size()==2,"the pilot and spawn stay clear")
	await select("remove")
	home.place(base+Vector3i.UP)
	check(inv.builds.size()==2,"cannot pull support out from under a stack")
	tap(square(base+Vector3i.UP*2))
	await frames(4)
	check(inv.builds.size()==1 and inv.amount("plank")==9 and game.pilot.camera.current,"break returns one piece in third person")
	await move_to(Vector3(0,0,4))
	var hole := Vector3i(1,0,1)
	tap(square(hole))
	await frames(3)
	check(single_floor(home.rows[1],20) and not surface_cells(home.rows[1]).has(Vector3i(1,0,0)),"digging removes the matching square from the visual floor")
	check(inv.holes.has(hole) and inv.amount("turf")==1 and not floor_at(hole),"breaking original turf opens a real hole")
	tap(square(hole))
	await frames(4)
	check(inv.amount("turf")==1,"an empty hole pays out only once")
	await move_to(Vector3(hole))
	await frames(24)
	check(game.pilot.position.y< -1,"a player can fall through the missing ground")
	await frames(45)
	check(game.pilot.position.distance_to(Layout.SPAWN)<0.1,"falling returns safely to the protected spawn")
	await move_to(Vector3(0,0,4))
	await select("turf")
	tap(square(hole))
	await frames(4)
	check(single_floor(home.rows[1],21),"repair restores one surface to the visual floor")
	check(not inv.holes.has(hole) and inv.amount("turf")==0 and floor_at(hole),"a grass block repairs the hole and collision")
	await select("remove")
	tap(square(hole))
	await frames(4)
	var saplings: int = inv.amount("sapling")
	await select("sapling")
	var planting := Vector3i(-2,0,0)
	tap(square(planting))
	await frames(4)
	check(inv.trees.get(planting,0)>179 and inv.amount("sapling")==saplings-1,"planting a sapling starts a growth timer")
	tap(square(planting))
	await frames(3)
	check(inv.amount("sapling")==saplings-1,"occupied grass refuses a second sapling")
	await select("axe")
	await move_to(Vector3(4,0,1))
	await hold(25)
	check(game.get_node_or_null("Chip")!=null and inv.damage.get(str(Layout.ROCKS[0]))==2,"a strike ejects chips and removes one rock layer")
	check(inv.amount("stone")==0 and inv.rocks.has(Layout.ROCKS[0]),"a partial swing sequence gives no stone")
	game._save()
	game.free()
	await start()
	await move_to(Vector3(4,0,1))
	check(inv.damage.get(str(Layout.ROCKS[0]))==2,"rock damage persists across sessions")
	await hold(160)
	check(inv.amount("stone")==3 and not inv.rocks.has(Layout.ROCKS[0]),"holding Mine breaks a home boulder")
	await move_to(Vector3(0,0,-7))
	check(not floor_at(Vector3i(0,0,-9)) and floor_at(Vector3i(0,0,-18)),"the portal stands on a separate island")
	await select("plank")
	var swipe := InputEventScreenDrag.new()
	var point := square(Vector3i(0,0,-9))
	touch(point,true)
	swipe.index = 1
	swipe.relative = Vector2(96,0)
	swipe.position = point+swipe.relative
	ui._input(swipe)
	touch(swipe.position,false)
	await frames(5)
	check(absf(game.pilot.yaw)>0.2 and inv.amount("plank")==9,"swiping the build view turns the player camera without placing")
	game.pilot.yaw = 0
	await frames(4)
	for z in range(-9,-18,-1):
		var next := Vector3i(0,0,z)
		if z%3==0:
			await move_to(Vector3(0,0,z+2))
		tap(square(next))
		await frames(4)
		check(inv.builds.get(next)=="plank" and floor_at(next),"tap bridge tile "+str(z))
	check(not inv.bar.has("plank") and not home.building,"last plank clears the depleted stack from the bar")
	await select("remove")
	home.place(Vector3i(0,0,-14))
	check(inv.builds.has(Vector3i(0,0,-14)),"a bridge cannot be cut off from home")
	await select("axe")
	await move_to(Vector3(0,0,-8))
	ui.stick = Vector2.UP
	await frames(210)
	ui.stick = Vector2.ZERO
	check(game.pilot.position.z< -18 and game.pilot.is_on_floor(),"walk across the entire bridge under normal physics")
	await crossing(game.MARKET)
	for side in [-1,1]:
		var connected := true
		for x in range(30,42):
			connected = connected and floor_at(Vector3i(320+side*x,0,2))
		check(connected,"walkable bridge to market outcrop "+str(side))
	check(game.pilot.position.distance_to(game.village.position)>3.9,"arrival is on the market path")
	check(game.gathering.action=="" and game.village.vendor()=="","no Trade action on arrival")
	tap(ui.centers.view)
	ui._activate("view")
	tap(ui.centers.strike)
	await frames(2)
	check(not ui.bag_open,"V and touch cannot open shops outside a stall")
	game.inventory_action("deliver","")
	check(book.cash==0 and inv.jobs==0,"remote delivery is rejected")
	tap(ui.centers.bag)
	check(not ui.panels.regions(false).has("buy") and not ui.panels.regions(false).has("sell"),"market inventory hides remote transactions")
	panel("close")
	tap(ui.centers.travel)
	await frames(3)
	check(ui.guide_open and ui.panels.regions(true).size()==1,"Kite map shows locations without enabling teleport")
	panel("close")
	var courier = game.village.locals[0].node
	var before: Vector3 = courier.position
	await frames(32)
	check(courier.position.distance_to(before)>0.25,"couriers walk their routes")
	await move_to(courier.global_position+Vector3.RIGHT)
	before = courier.position
	await frames(12)
	tap(ui.centers.strike)
	await frames(3)
	check(game.gathering.action=="Talk" and ui.toast.contains("Tilly") and courier.position==before,"courier stops and gives a contextual tip")
	await shop("orders")
	panel("deliver")
	check(inv.jobs==1 and book.cash==95,"Pip accepts three starter wheat")
	panel("close")
	await shop("seeds")
	var seeds: int = inv.amount("seed")
	panel("item_seed")
	panel("buy")
	check(inv.amount("seed")==seeds+1 and book.cash==91,"buying wheat seed updates the same wallet")
	for id in ["carrot_seed","potato_seed"]:
		panel("item_"+id)
		panel("buy")
		check(inv.amount(id)==1,"Fern sells "+id)
	game.inventory_action("buy","sapling")
	check(inv.amount("sapling")==saplings-1,"a seed stall cannot sell another vendor’s stock")
	panel("close")
	await shop("exchange")
	panel("item_seed")
	panel("sell")
	check(inv.amount("seed")==seeds and book.cash==61,"selling one keeps the rest of the stack")
	panel("close")
	await move_to(game.village.to_global(Vector3(12,0,0.35)))
	check(game.pilot.is_on_floor() and game.gathering.kind=="stone","walkable main island quarry has stone")
	await hold(155)
	check(inv.amount("stone")==6 and inv.quarry_timers.size()==1,"quarry stone is on a renewable timer")
	await move_to(game.village.to_global(Vector3(14,0,1.7)))
	var vein = game.gathering.quarry[Vector3i(14,0,3)]
	await hold(25)
	check(vein.stage==1 and vein.cracks[0].visible and not vein.chunks[0].visible,"first mining stage exposes a crack")
	await hold(25)
	check(vein.stage==2 and vein.hull.radius<0.6,"second mining stage shrinks the collision shape")
	await hold(25)
	check(inv.amount("aqua")==1,"final mining stage pays one crystal")
	await frames(22)
	await move_to(game.village.to_global(Vector3(15,0,-1.7)))
	await hold(245)
	check(inv.amount("amethyst")==1,"the quarry supplies crafting amethyst")
	await move_to(game.village.to_global(Vector3(20,0,-1.6)))
	await hold(245)
	await move_to(game.village.to_global(Vector3(22,0,1.7)))
	await hold(365)
	check(inv.amount("ruby")==1 and inv.amount("sunstone")==1,"deeper mineral layers reward rare crystals")
	await shop("exchange")
	for id in ["sunstone","ruby"]:
		panel("item_"+id)
		panel("all")
	panel("close")
	await shop("nursery")
	panel("item_sapling")
	panel("buy")
	check(inv.amount("sapling")==saplings,"Bloom sells cedar saplings")
	panel("item_cherry_pit")
	panel("buy")
	check(inv.amount("cherry_pit")==1,"nursery sells a reusable cherry tree")
	panel("close")
	await shop("supplies")
	check(ui.panels.regions(false).has("item_log"),"supply store has building materials")
	panel("close")
	await shop("forge")
	panel("pick")
	check(inv.tool==0,"unaffordable upgrades cannot spend coins")
	book.cash += 150
	panel("pick")
	check(inv.tool==1,"Sky Forge upgrades the pick after four crystals")
	panel("close")
	await crossing(game.HOME)
	check(game.pilot.position.distance_to(game.pilot.spawn)>20,"return drops the player on the islet, not at home spawn")
	await move_to(home.bench.position+Vector3.BACK*1.35)
	tap(ui.centers.bag)
	panel("Craft")
	panel("recipe_lamp")
	panel("craft")
	check(inv.amount("lamp")==0 and inv.amount("aqua")==1,"higher tiers require a completed upgrade")
	panel("station")
	# Fund only the late-game materials to exercise the real UI, timer and save.
	inv.adjust("log",6)
	inv.adjust("stone",6)
	panel("upgrade_table")
	check(inv.tier==1 and inv.upgrade_left==180.0 and inv.amount("log")==3,"first upgrade takes payment and three minutes")
	check(not inv.start_upgrade() and inv.amount("log")==3,"cannot start an upgrade twice")
	home.advance(91.0)
	game._save()
	game.free()
	await start()
	check(inv.tier==1 and inv.upgrade_left>88 and inv.upgrade_left<=89,"upgrade progress survives relaunch")
	await move_to(home.bench.position+Vector3.BACK*1.35)
	home.advance(90.0)
	check(inv.tier==2 and home.bench.label.text.contains("Carpenter"),"workbench replaces the blueprint table")
	tap(ui.centers.bag)
	panel("Craft")
	panel("recipe_lamp")
	panel("craft")
	panel("recipe_brick")
	panel("craft")
	panel("craft")
	panel("recipe_mill")
	panel("craft")
	check(inv.amount("mill")==0,"tier two cannot build mills")
	inv.adjust("plank",18)
	inv.adjust("brick",8)
	for i in range(2):
		inv.collect(1)
	inv.adjust("bell",3)
	panel("station")
	panel("upgrade_table")
	check(inv.upgrade_left==480.0 and inv.tier==2,"a second cost and eight minute timer gate the workshop")
	inv.advance_upgrade(479)
	check(inv.tier==2 and not inv.craft("mill"),"last second is still locked")
	home.advance(1.0)
	check(inv.tier==3 and home.bench.wheel and not inv.start_upgrade(),"crystal workshop is the final tier")
	panel("recipe_mill")
	panel("craft")
	check(inv.amount("lamp")==1 and inv.amount("aqua")==0 and inv.amount("mill")==1 and inv.amount("amethyst")==0,"recipes consume quarry crystals exactly once")
	panel("close")
	await move_to(Vector3(-4,0,3))
	game.pilot.yaw = 0.0
	await frames(6)
	await select("mill")
	var windmill := Vector3i(-3,1,2)
	tap(square(windmill+Vector3i.DOWN))
	await frames(4)
	check(home.rotors.has(windmill) and inv.amount("mill")==0,"place a working mill from the hotbar")
	await select("axe")
	await move_to(Vector3(0,0,4))
	var orchard := Vector3i(3,0,2)
	var carrot := Vector3i(3,0,1)
	var potato := Vector3i(2,0,1)
	await choose("carrot_seed")
	tap(square(carrot))
	await frames(3)
	await choose("potato_seed")
	tap(square(potato))
	await frames(3)
	await choose("cherry_pit")
	tap(square(orchard))
	await frames(3)
	check(inv.cherries.has(orchard) and inv.crops.has(carrot) and inv.crops.has(potato),"all purchased varieties plant on grass")
	await select("axe")
	tap(ui.centers.pilot)
	tap(ui.locker.regions().astro.get_center())
	tap(ui.locker.regions().done.get_center())
	game._save()
	var old_blocks: Dictionary = inv.builds.duplicate()
	var left: float = inv.crops[plot].left
	var old_items: Dictionary = inv.supplies.duplicate()
	var tree_time: float = inv.trees.get(planting,-1)
	game.free()
	await start()
	check(game.pilot.rig.suit.astronaut and book.astronaut,"selected astronaut survives reload")
	check(inv.builds==old_blocks and home.rotors.has(windmill),"reload reconstructs bridge, blocks and moving sails")
	check(inv.holes.has(hole) and not floor_at(hole),"missing ground stays missing after reload")
	check(inv.jobs==1 and inv.supplies==old_items and absf(inv.crops[plot].left-left)<0.5,"inventory, crop growth and order progress survive reload")
	check(absf(inv.trees.get(planting,-1)-tree_time)<0.5,"sapling timer survives reload")
	check(not inv.trees.has(Layout.TREES[0]) and not inv.rocks.has(Layout.ROCKS[0]),"home resources stay depleted after reload")
	check(inv.quarry_timers.is_empty(),"quarry refills while the workshop builds")
	check(inv.bar.all(func(id): return inv.amount(id)>0) and inv.tier==3 and inv.tool==1,"owned quick slots, table tier and upgraded pick survive a new session")
	check(book.cash>0 and inv.cherries.has(orchard) and inv.trees.get(orchard,0)>170,"money and planted fruit trees persist")
	home._tend(56.0)
	await frames(3)
	check(inv.trees[planting]==0,"a cedar matures during workshop construction")
	for cell in [potato,carrot]:
		await move_to(Vector3(cell))
		tap(ui.centers.strike)
		await frames(24)
	check(inv.amount("potato")==1 and inv.amount("carrot")==1,"root crops yield the right produce")
	await move_to(Vector3(0,0,5))
	home._tend(126.0)
	await frames(4)
	await move_to(Vector3(3,0,3.4))
	tap(ui.centers.strike)
	await frames(22)
	check(game.gathering.timer_text.contains("Cherries"),"nearby fruit shows its next harvest countdown")
	check(inv.amount("cherry")==3 and inv.cherries.get(orchard,0)>58 and inv.trees.has(orchard),"picking fruit leaves the tree standing")
	game._save()
	game.free()
	await start()
	check(inv.cherries.get(orchard,0)>57 and inv.amount("cherry")==3,"fruit replenishment timer and harvest survive reload")
	home._tend(61.0)
	await move_to(Vector3(3,0,3.4))
	tap(ui.centers.strike)
	await frames(22)
	check(inv.amount("cherry")==6 and inv.amount("cherry_pit")==0,"second harvest costs no seed")
	check(not inv.trees.has(Layout.TREES[0]) and not inv.rocks.has(Layout.ROCKS[0]),"no automatic home resource respawn")
	check(inv.trees.get(planting,-1)==0 and game.gathering.grove.has(planting),"only the planted sapling becomes a cedar")
	check(inv.quarry_timers.is_empty() and game.gathering.quarry.size()==8,"public quarry refills")
	check(inv.amount("wheat")>=2 and inv.crops.has(plot) and inv.crops[plot].left>0,"mills harvest and replant")
	for i in range(3):
		var id: String = ["bell_seed","kite_seed","moon_seed"][i]
		var c := Vector3i(4+i,0,-4)
		inv.adjust(id,1)
		await move_to(Vector3(c)+Vector3.BACK*2)
		await choose(id)
		home.place(c)
		check(inv.crops.has(c) and not inv.bar.has(id),"plant the last "+id+" without a ghost slot")
	home._tend(121)
	await frames(3)
	for i in range(3):
		var c := Vector3i(4+i,0,-4)
		await move_to(Vector3(c))
		tap(ui.centers.strike)
		await frames(23)
		var crop: String = ["bell","kitefruit","moonpod"][i]
		check(not inv.crops.has(c) and inv.amount(crop)==1,"ripe harvest pays "+crop)
	check(book.sold==0,"the retired factory never runs in the background")
	tap(ui.centers.bag)
	panel("Tools")
	panel("reset_save")
	panel("cancel")
	check(inv.tier==3 and book.cash>0,"cancel reset keeps the save")
	panel("reset_save")
	panel("reset_now")
	game.free()
	await start()
	check(inv.owned()==["axe"] and inv.tier==1 and inv.builds.is_empty() and inv.crops.size()==3 and inv.trees.size()==1 and book.cash==0 and inv.tool==0,"confirmed reset creates a clean axe-only save")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Failures = ",failed)
	quit(1 if failed else 0)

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
	tap(ui.panels.regions(ui.guide_open)[key].get_center())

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
	tap(ui.bar_rect(Pack.BAR.find(id)).get_center())
	await frames(3)

func square(c: Vector3i) -> Vector2:
	return game.pilot.camera.unproject_position(home.to_global(Vector3(c)))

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
	var crops := Layout.restore_crops([[12,0,0,0],[4,0,2,9],[0,0,5,1],[4,0,3,-1]],restored,{})
	check(crops.size()==1 and crops[Vector3i(4,0,2)]==9,"only supported crops with valid timers restore")
	var wallet := Economy.new()
	var count: int = copy.amount("seed")
	check(not copy.trade("seed",wallet,true,1) and copy.amount("seed")==count,"the market refuses purchases without money")
	check(not copy.deliver(wallet) and wallet.cash==0 and copy.jobs==0,"orders require their ingredients")
	check(not copy.trade("pick",wallet,false,1) and copy.amount("pick")==1,"permanent tools cannot be sold")

	var older := original.pack()
	older.garden.erase("trees")
	older.garden.erase("rocks")
	older.garden.cooldowns = {"-5/3":12,"5/1":6}
	var migrated := Pack.new()
	migrated.restore(older)
	check(not migrated.trees.has(Layout.TREES[0]) and not migrated.rocks.has(Layout.ROCKS[0]),"old depleted resources stay gone")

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

func run() -> void:
	check_restore()
	root.size = Vector2i(1152,768)
	path = "user://garden-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var prior := Economy.new()
	prior.cash = 500
	prior.buy(0)
	prior.bag.collect(2)
	prior.bag.collect(3)
	prior.bosses = 1
	prior.store(path)
	await start()
	check(book.bought.has("starter") and book.bosses==1 and inv.amount("ruby")==1 and inv.amount("sunstone")==1,"legacy crystals, guardian reward, factory and coins migrate")
	check(game.zone==game.HOME and home.visible and not game.village.visible and inv is Pack,"new scene starts at home with stacked inventory")
	check(not game.has_node("Production") and not game.has_node("Island") and not game.get("mine") and game.portals.size()==2,"no Skypark, cavern or alternate portal")
	check(game.gathering.action=="Harvest" and game.pilot.camera.current,"ripe wheat and a usable camera on arrival")
	var gate_label: Vector2 = game.pilot.camera.unproject_position(game.portals[0].global_position+Vector3.UP*4.17)
	check(gate_label.y>108 and gate_label.y<ui.size.y-150,"portal label in view at landscape spawn")
	tap(ui.centers.travel)
	await frames(4)
	check(ui.guide_open and ui.panels.regions(true).size()==1,"field guide cannot teleport around the bridge")
	panel("close")
	tap(ui.centers.strike)
	await frames(25)
	check(inv.amount("wheat")==1 and inv.amount("seed")==8 and inv.crops.size()==2,"one harvest adds wheat and two seeds")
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
	check(inv.amount("log")==3 and inv.amount("sapling")==2 and not inv.trees.has(Layout.TREES[0]),"felled cedar drops logs and a sapling")
	tap(ui.centers.bag)
	await frames(4)
	check(ui.bag_open and ui.panels.page=="Items" and not ui.panels.regions(false).has("market"),"inventory has no travel shortcut")
	panel("Orders")
	await frames(2)
	check(not ui.panels.regions(false).has("deliver"),"orders require physically visiting Kite Island")
	panel("Craft")
	panel("recipe_plank")
	await frames(3)
	panel("craft")
	check(inv.amount("plank")==10 and inv.amount("log")==2,"crafting exchanges one log for four planks")
	panel("recipe_mill")
	panel("craft")
	check(inv.amount("mill")==0 and inv.amount("plank")==10,"an unaffordable recipe consumes nothing")
	panel("Items")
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
	check(inv.holes.has(hole) and inv.amount("turf")==11 and not floor_at(hole),"breaking original turf opens a real hole")
	tap(square(hole))
	await frames(4)
	check(inv.amount("turf")==11,"an empty hole pays out only once")
	await move_to(Vector3(hole))
	await frames(24)
	check(game.pilot.position.y< -1,"a player can fall through the missing ground")
	await frames(45)
	check(game.pilot.position.distance_to(Layout.SPAWN)<0.1,"falling returns safely to the protected spawn")
	await move_to(Vector3(0,0,4))
	await select("turf")
	tap(square(hole))
	await frames(4)
	check(not inv.holes.has(hole) and inv.amount("turf")==10 and floor_at(hole),"a grass block repairs the hole and collision")
	await select("remove")
	tap(square(hole))
	await frames(4)
	await select("sapling")
	var planting := Vector3i(-2,0,0)
	tap(square(planting))
	await frames(4)
	check(inv.trees.get(planting,0)>30 and inv.amount("sapling")==1,"planting a sapling starts a growth timer")
	tap(square(planting))
	await frames(3)
	check(inv.amount("sapling")==1,"occupied grass refuses a second sapling")
	await select("hand")
	await move_to(Vector3(4,0,1))
	await hold(65)
	check(inv.amount("stone")==0 and inv.rocks.has(Layout.ROCKS[0]),"a partial swing sequence gives no stone")
	await hold(160)
	check(inv.amount("stone")==3 and not inv.rocks.has(Layout.ROCKS[0]),"holding Mine breaks a home boulder")
	await move_to(Vector3(0,0,-7))
	check(not floor_at(Vector3i(0,0,-9)) and floor_at(Vector3i(0,0,-18)),"the portal stands on a separate island")
	await select("turf")
	var swipe := InputEventScreenDrag.new()
	var point := square(Vector3i(0,0,-9))
	touch(point,true)
	swipe.index = 1
	swipe.relative = Vector2(96,0)
	swipe.position = point+swipe.relative
	ui._input(swipe)
	touch(swipe.position,false)
	await frames(5)
	check(absf(game.pilot.yaw)>0.2 and inv.amount("turf")==11,"swiping the build view turns the player camera without placing")
	game.pilot.yaw = 0
	await frames(4)
	for z in range(-9,-18,-1):
		var next := Vector3i(0,0,z)
		if z%3==0:
			await move_to(Vector3(0,0,z+2))
		tap(square(next))
		await frames(4)
		check(inv.builds.get(next)=="turf" and floor_at(next),"tap bridge tile "+str(z))
	await select("remove")
	home.place(Vector3i(0,0,-14))
	check(inv.builds.has(Vector3i(0,0,-14)),"a bridge cannot be cut off from home")
	await select("hand")
	await move_to(Vector3(0,0,-8))
	ui.stick = Vector2.UP
	await frames(210)
	ui.stick = Vector2.ZERO
	check(game.pilot.position.z< -18 and game.pilot.is_on_floor(),"walk across the entire bridge under normal physics")
	await crossing(game.MARKET)
	check(game.pilot.position.distance_to(game.village.position)>3.9,"arrival is on the market path")
	tap(ui.centers.view)
	await frames(4)
	check(ui.bag_open and ui.panels.page=="Orders","market centre opens the courier's order")
	inv.adjust("wheat",3)
	var cash: int = book.cash
	panel("deliver")
	check(inv.jobs==1 and book.cash==cash+95,"delivery consumes wheat and pays the posted price")
	panel("Items")
	panel("item_seed")
	await frames(3)
	var seeds: int = inv.amount("seed")
	panel("buy")
	check(inv.amount("seed")==seeds+1 and book.cash==cash+91,"buying seed updates the same wallet")
	panel("sell")
	check(inv.amount("seed")==seeds and book.cash==cash+93,"selling one keeps the rest of the stack")
	panel("close")
	await move_to(game.village.to_global(Vector3(12,0,0.35)))
	check(game.pilot.is_on_floor() and game.gathering.kind=="stone","walkable main island quarry has stone")
	await hold(155)
	check(inv.amount("stone")==6 and inv.quarry_timers.size()==1,"quarry stone is on a renewable timer")
	await move_to(game.village.to_global(Vector3(14,0,1.7)))
	await hold(160)
	check(inv.amount("aqua")==1,"quarry crystals feed the inventory")
	await move_to(game.village.to_global(Vector3(15,0,-1.7)))
	await hold(160)
	check(inv.amount("amethyst")==1,"the quarry supplies crafting amethyst")
	tap(ui.centers.bag)
	panel("Tools")
	await frames(2)
	panel("pick")
	check(inv.tool==1,"the Tools panel upgrades the pick without freight")
	panel("Craft")
	panel("recipe_lamp")
	panel("craft")
	panel("recipe_brick")
	panel("craft")
	panel("craft")
	panel("recipe_mill")
	panel("craft")
	check(inv.amount("lamp")==1 and inv.amount("aqua")==0 and inv.amount("mill")==1 and inv.amount("amethyst")==0,"recipes consume quarry crystals exactly once")
	panel("close")
	await crossing(game.HOME)
	check(game.pilot.position.distance_to(game.pilot.spawn)>20,"return drops the player on the islet, not at home spawn")
	await move_to(Vector3(-4,0,3))
	game.pilot.yaw = 0.0
	await frames(6)
	await select("mill")
	var windmill := Vector3i(-3,1,2)
	tap(square(windmill+Vector3i.DOWN))
	await frames(4)
	check(home.rotors.has(windmill) and inv.amount("mill")==0,"place a working mill from the hotbar")
	await select("hand")
	game._save()
	var old_blocks: Dictionary = inv.builds.duplicate()
	var left: float = inv.crops[plot]
	var old_items: Dictionary = inv.supplies.duplicate()
	var tree_time: float = inv.trees.get(planting,-1)
	game.free()
	await start()
	check(inv.builds==old_blocks and home.rotors.has(windmill),"reload reconstructs bridge, blocks and moving sails")
	check(inv.holes.has(hole) and not floor_at(hole),"missing ground stays missing after reload")
	check(inv.jobs==1 and inv.supplies==old_items and absf(inv.crops.get(plot,-2)-left)<0.5,"inventory, crop growth and order progress survive reload")
	check(absf(inv.trees.get(planting,-1)-tree_time)<0.5,"sapling timer survives reload")
	check(not inv.trees.has(Layout.TREES[0]) and not inv.rocks.has(Layout.ROCKS[0]),"home resources stay depleted after reload")
	check(not inv.quarry_timers.is_empty(),"quarry cooldowns survive reload")
	await frames(39*60)
	check(not inv.trees.has(Layout.TREES[0]) and not inv.rocks.has(Layout.ROCKS[0]),"no automatic home resource respawn")
	check(inv.trees.get(planting,-1)==0 and game.gathering.grove.has(planting),"only the planted sapling becomes a cedar")
	check(inv.quarry_timers.is_empty() and game.gathering.quarry.size()==6,"public quarry refills")
	check(inv.amount("wheat")>=2 and inv.crops.get(plot,-1)>0,"mills harvest and replant")
	check(book.sold==0,"the retired factory never runs in the background")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Failures = ",failed)
	quit(1 if failed else 0)

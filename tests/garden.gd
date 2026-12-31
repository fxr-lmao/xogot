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
	tap(ui.panels.regions(ui.map_open)[key].get_center())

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

func go(index: int) -> void:
	tap(ui.centers.travel)
	await frames(3)
	panel(index)
	await frames(9)
	check(game.zone==index and not ui.modal() and game.pilot.is_on_floor(),"map arrives safely at "+game.Gate.NAMES[index])

func move_to(pos: Vector3) -> void:
	game.pilot.position = pos+Vector3.UP*0.01
	game.pilot.velocity = Vector3.ZERO
	await frames(7)

func select(id: String) -> void:
	tap(ui.bar_rect(Pack.BAR.find(id)).get_center())
	await frames(3)

func square(c: Vector3i) -> Vector2:
	return home.camera.unproject_position(home.to_global(Vector3(c)))

func check_restore() -> void:
	var original := Pack.new()
	for n in range(57):
		original.collect(n%4)
	var copy := Pack.new()
	copy.restore(JSON.parse_string(JSON.stringify(original.pack())))
	check(copy.size()==57 and copy.stock==original.stock,"ore stacks survive reload above the classic bag cap")
	var rows := [[12,1,0,"lamp"],[12,0,0,"plank"],[11,0,0,"brick"],[13,2,0,"brick"],
		[3,1,4,"fake"],[3,1,4.5,"brick"],[0,1,5,"brick"],[-5,1,3,"turf"],null]
	var restored := Layout.restore_blocks(rows)
	check(restored.size()==3 and restored.get(Vector3i(12,1,0))=="lamp","load resolves supports in any order and rejects unsafe blocks")
	var crops := Layout.restore_crops([[12,0,0,0],[4,0,2,9],[0,0,5,1],[4,0,3,-1]],restored)
	check(crops.size()==1 and crops[Vector3i(4,0,2)]==9,"only supported crops with valid timers restore")
	var wallet := Economy.new()
	var count: int = copy.amount("seed")
	check(not copy.trade("seed",wallet,true,1) and copy.amount("seed")==count,"the market refuses purchases without money")
	check(not copy.deliver(wallet) and wallet.cash==0 and copy.jobs==0,"orders require their ingredients")
	check(not copy.trade("pick",wallet,false,1) and copy.amount("pick")==1,"permanent tools cannot be sold")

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
	check(game.zone==game.HOME and home.visible and not game.mine.active and not game.line.visible and inv is Pack,"new scene starts at home with stacked inventory")
	check(home.action=="Harvest" and game.pilot.camera.current,"ripe wheat and a usable camera on arrival")
	for gate in game.portals.slice(0,3):
		var point: Vector2 = game.pilot.camera.unproject_position(gate.global_position+Vector3.UP*4.17)
		check(point.x>60 and point.x<ui.size.x-60 and point.y>109 and point.y<ui.size.y-160,"portal label in view at landscape spawn")
	tap(ui.centers.strike)
	await frames(25)
	check(inv.amount("wheat")==1 and inv.amount("seed")==8 and inv.crops.size()==2,"one harvest adds wheat and two seeds")
	await move_to(home.to_global(Vector3(-4,0,3)))
	tap(ui.centers.strike)
	await frames(23)
	check(inv.amount("log")==3 and inv.cooldowns.size()==1,"collect logs and start tree regrowth")
	tap(ui.centers.bag)
	await frames(4)
	check(ui.bag_open and ui.panels.page=="Items","Inventory opens a grid")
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
	panel("use")
	await frames(8)
	check(home.building and home.camera.current and inv.selected=="seed","equipping a stack opens the build camera")
	check(home.grid.visible and home.grid.multimesh.instance_count>100,"one build grid highlights the plantable area")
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
	check(inv.crops.has(plot) and inv.amount("seed")==7,"screen projection plants wheat on the selected grass")
	tap(square(plot))
	await frames(4)
	check(inv.amount("seed")==7,"duplicate planting cannot consume a seed")
	await select("plank")
	var base := Vector3i(-3,0,2)
	tap(square(base))
	await frames(4)
	tap(square(base+Vector3i.UP))
	await frames(4)
	check(inv.builds.size()==2 and inv.builds.get(base+Vector3i.UP*2)=="plank" and inv.amount("plank")==8,"taps stack solid blocks on the selected column")
	home.place(Vector3i(-4,1,3))
	home.place(Vector3i(0,1,5))
	check(inv.builds.size()==2,"the pilot and arrival path stay clear")
	await select("remove")
	home.place(base+Vector3i.UP)
	check(inv.builds.size()==2,"cannot pull a support out from under a stack")
	tap(square(base+Vector3i.UP*2))
	await frames(4)
	check(inv.builds.size()==1 and inv.amount("plank")==9,"reclaim returns one placed item")
	await move_to(home.to_global(Vector3(9,0,0)))
	await select("turf")
	for x in [11,12]:
		tap(square(Vector3i(x,0,0)))
		await frames(4)
	check(inv.builds.get(Vector3i(12,0,0))=="turf" and inv.amount("turf")==8,"empty-space taps extend a bridge over the edge")
	await select("remove")
	home.place(Vector3i(11,0,0))
	check(inv.builds.size()==3,"reclaim cannot strand the far end of a bridge")
	await select("hand")
	await move_to(home.to_global(Vector3(12,0,0)))
	check(game.pilot.is_on_floor() and game.pilot.camera.current,"the bridge supports a real physics body")
	await move_to(home.to_global(Vector3(4.0,0,1)))
	tap(ui.centers.strike)
	await frames(23)
	check(inv.amount("stone")==3,"a boulder supplies stone for building")
	await move_to(game.portals[0].global_position)
	check(game.mine.active and game.zone==game.HOLLOW and game.portals.size()==6,"walking through the violet gate opens the original mine")
	touch(ui.centers.strike,true)
	await frames(151)
	touch(ui.centers.strike,false)
	check(inv.amount("aqua")==1 and game.mine.deposits[0].health==0,"the original pickaxe feeds the inventory directly")
	for i in range(10):
		inv.collect(1)
	check(inv.size()==13 and not inv.full(),"stacks grow beyond the former eight-ore limit")
	tap(ui.centers.bag)
	panel("Craft")
	panel("recipe_lamp")
	panel("craft")
	panel("recipe_brick")
	panel("craft")
	panel("craft")
	panel("recipe_mill")
	panel("craft")
	check(inv.amount("lamp")==1 and inv.amount("aqua")==0 and inv.amount("mill")==1 and inv.amount("amethyst")==9,"recipes use the mined crystals exactly once")
	panel("Freight")
	await frames(4)
	panel("load")
	check(book.truck.size()==11 and inv.size()==0 and inv.amount("mill")==1,"freight transfers only ore, leaving other stacks intact")
	panel("send")
	panel("close")
	await frames(3)
	await move_to(game.portals[5].global_position)
	check(game.zone==game.HOME and not game.mine.active and game.pilot.rig.equipped<0,"mine arch returns to the garden without carrying the pick")
	await select("mill")
	var windmill := Vector3i(-3,1,1)
	tap(square(windmill+Vector3i.DOWN))
	await frames(3)
	check(home.rotors.has(windmill) and inv.amount("mill")==0,"place a working mill from the hotbar")
	await select("lamp")
	home.place(Vector3i(4,1,3))
	await frames(5)
	var before: int = book.sold
	await go(game.AIRFIELD)
	check(not home.building and ui.paint_id==ui.FREE,"travel ends build mode and clears touch ownership")
	check(game.line.visible and not home.visible and game.pilot.spawn==game.mine.runway,"airfield, factory and spawn restored")
	await frames(38)
	await move_to(game.portals[4].global_position)
	check(game.zone==game.HOME,"airfield gate returns home")
	await go(game.HOLLOW)
	await frames(25*60)
	await frames(7)
	check(inv.amount("wheat")>=2 and inv.crops.get(plot,0)>0 and inv.cooldowns.is_empty(),"mills harvest and trees regrow while underground")
	check(book.sold>before,"factory keeps running outside the airfield")
	await go(game.MARKET)
	inv.adjust("wheat",3)
	tap(ui.centers.view)
	await frames(4)
	check(ui.bag_open and ui.panels.page=="Orders","market centre opens the courier's order")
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
	await frames(40)
	await move_to(game.portals[3].global_position)
	check(game.zone==game.HOME,"village portal returns home")
	game._save()
	var old_blocks: Dictionary = inv.builds.duplicate()
	var left: float = inv.crops[plot]
	var old_items: Dictionary = inv.supplies.duplicate()
	game.free()
	await start()
	check(inv.builds==old_blocks and home.rotors.has(windmill) and home.pieces.size()==5,"reload reconstructs every placed item and moving sails")
	check(inv.jobs==1 and inv.supplies==old_items and absf(inv.crops.get(plot,-2)-left)<0.5,"inventory, crop growth and order progress survive reload")
	await go(game.HOLLOW)
	tap(ui.centers.bag)
	panel("Freight")
	await frames(3)
	check(ui.bag_open and ui.panels.page=="Freight","freight is accessible in the mine after reloading")
	panel("close")
	tap(ui.centers.view)
	tap(ui._boss_cards()[0].get_center())
	await frames(10)
	check(game.arena.active and game.arena.camera.current,"guardians remain reachable through the mine")
	await go(game.HOME)
	check(not game.arena.active and game.pilot.camera.current,"map travel exits combat safely")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Failures = ",failed)
	quit(1 if failed else 0)

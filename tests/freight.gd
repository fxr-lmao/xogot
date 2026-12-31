# A shipment is money at Dispatch only, even across a mid-belt restart.
extends SceneTree
const World = preload("res://Skypark.tscn")
const F = preload("res://tycoon/freight.gd")
var failed := 0
var game
var book
var truck
var ui
var path := ""
var sales := []

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("pass  ",label)
	else:
		failed += 1
		push_error(label)

func frames(n: int) -> void:
	for i in range(n):
		await physics_frame

func open_game() -> void:
	game = World.instantiate()
	game.save_path = path
	root.add_child(game)
	book = game.account
	ui = game.ui
	truck = book.truck
	ui.sound_on = false

func tap(point: Vector2) -> void:
	for pressed in [true,false]:
		var e := InputEventScreenTouch.new()
		e.index = 4
		e.position = point
		e.pressed = pressed
		ui._input(e)

func action(key: String) -> void:
	tap(ui._bag_regions()[key].get_center())

func step(n: int) -> void:
	for i in range(n):
		game.line.advance(1.0/60.0)
		game._particles(1.0/60.0)

func test() -> void:
	path = "user://truck-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	open_game()
	await frames(8)
	tap(ui.centers.travel)
	await frames(6)
	ui._press(1,ui.centers.strike)
	await frames(149)
	ui._release(1,ui.centers.strike,false)
	check(book.bag.stock==[1,0,0,0] and game.vehicle.visible,"mine the first ore beside the parked Scout")
	for n in range(7):
		book.bag.collect(1)
	tap(ui.centers.bag)
	action("load")
	action("send")
	await frames(3)
	check(truck.stock==[1,7,0,0] and book.bag.size()==0 and truck.state==F.LOADING,"truck holds the first bag until a dropper is available")
	for n in range(6):
		book.bag.collect(2)
	book.bag.collect(3)
	book.bag.collect(3)
	action("load")
	action("load")
	check(truck.size()==12 and truck.space()==0 and truck.stock==[1,7,2,2],"rare ores get the last slots without overfilling the truck")
	check(book.bag.stock==[0,0,4,0] and book.bag.mined==16 and book.cash==0,"loading keeps excess ore and grants no money or extra mining credit")
	check(game.vehicle.load_bed.get_child_count()>0,"truck bed shows loaded minerals")
	action("truck")
	check(truck.tier==0 and book.cash==0,"insufficient cash cannot upgrade a truck")
	book.buy(0)
	game.line.install("starter",false)
	action("send")
	await frames(45)
	var left: float = truck.remaining
	action("send")
	check(truck.state==F.OUTBOUND and left>0 and left<F.TRIP and truck.remaining==left,"trip advances with the bag open and cannot be restarted")
	game._save()
	game.free()
	open_game()
	check(truck.size()==12 and truck.state==F.OUTBOUND and is_equal_approx(left,truck.remaining),"the outbound trip clock and manifest survive reloading")
	step(478)
	await frames(3)
	var first := false
	for parcel in game.line.cargo:
		if parcel.express:
			first = parcel.kind==3 and parcel.node.get_node("Ore").get_child(3).visible and parcel.node.get_node("Express").visible
			break
	check(first and truck.stock[3]==2 and truck.reserved[3]>0 and game.vehicle.visible,"an actual ruby rides the starter conveyor while still unpaid")
	game._save()
	game.free()
	open_game()
	check(truck.state==F.UNLOADING and truck.reserved==[0,0,0,0] and truck.size()==12,"reload reissues only the unpaid stock")
	step(60*31)
	var premium := 2*(20+7*55+2*75+2*130)
	check(book.cash==book.sold*10+premium and truck.size()==0 and truck.reserved==[0,0,0,0],"all twelve crystals pay twice their bag price exactly once on top of regular income")
	check(truck.state==F.RETURNING and not truck.send(book),"truck returns empty after final settlement")
	step(60*6)
	check(truck.state==F.LOADING and truck.space()==12,"truck is ready for another trip")
	tap(ui.centers.bag)
	action("load")
	book.cash = 6600
	action("truck")
	check(truck.tier==1 and truck.space()==32 and book.cash==6000,"Hauler keeps existing cargo and holds 36 ores")
	action("truck")
	action("truck")
	check(truck.tier==2 and truck.space()==76 and book.cash==0,"Titan holds 80 ores and charges only once")
	game.free()
	open_game()
	check(truck.tier==2 and truck.stock==[0,0,4,0] and book.bag.size()==0,"tier and partially loaded truck restore together")
	# Load the rest of a Titan in multiple bags. Exercise all gates and
	# the paid-only second belt with both permanent perks at full speed.
	book.cash = 150000
	book.bosses = 2
	for lane in range(4):
		while not book.offer(lane).is_empty():
			var next: String = book.offer(lane)[0]
			book.buy(lane)
			game.line.install(next,false)
	for n in range(76):
		book.bag.collect(n%4)
		if book.bag.full():
			truck.transfer(book.bag)
	truck.transfer(book.bag)
	check(truck.size()==80 and truck.send(book),"a full Titan ships from a multi-bag load")
	var expected: Array = truck.stock.duplicate()
	game.line.delivered.connect(func(value,_point): sales.append(value))
	var balance: int = book.cash
	step(60*38)
	var valid := true
	for amount in sales:
		balance += amount
		if amount in [960,1440,4800]:
			continue
		var found := false
		for kind in range(expected.size()):
			var premium_unit: int = 3*book.bag.price(kind,book.rate())
			if amount-premium_unit in [960,1440,4800]:
				expected[kind] -= 1
				found = true
				break
		if not found:
			valid = false
	check(valid and expected==[0,0,0,0] and balance==book.cash,"exact 3× premiums on all 80 ores across three droppers and three gates")
	check(truck.state==F.LOADING and game.line.loaded>0 and game.line.cargo.size()+game.line.outgoing.size()+game.line.pool.size()==16,"full speed returns the truck, reuses all carriers and never pays for air cargo twice")
	for row in [null,{"tier":2,"stock":[1,2,3,-1],"state":0,"remaining":0},
		{"tier":0,"stock":[12,1,0,0],"state":0,"remaining":0},
		{"tier":0,"stock":[0,1,0,0],"state":3,"remaining":1}]:
		var fresh := F.new()
		fresh.restore(row)
		check(fresh.tier==0 and fresh.size()==0 and fresh.state==F.LOADING,"invalid or missing truck data defaults to a parked Scout")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Failures = ",failed)
	quit(1 if failed else 0)

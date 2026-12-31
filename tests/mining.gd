# End-to-end checks with a private legacy save and real physics steps.
extends SceneTree

const Economy = preload("res://tycoon/economy.gd")
const Kit = preload("res://mining/inventory.gd")
var failed := 0
var game
var site
var pilot
var ui
var bag
var path := ""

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

func touch(point: Vector2, down: bool, finger := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = point
	event.pressed = down
	ui._input(event)

func tap(action: String) -> void:
	var at: Vector2 = ui._bag_regions()[action].get_center() if ui.bag_open else ui.centers[action]
	touch(at,true)
	touch(at,false)

func visit(point: Vector3) -> void:
	pilot.position = point+Vector3.UP*0.022
	pilot.velocity = Vector3.ZERO
	await frames(11)

func test() -> void:
	path = "user://mine-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var legacy := FileAccess.open(path,FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"version":1,"levels":[1,0,0,0],"cash":25,"sold":1,"audio":false,"stars":["Tail"]}))
	legacy.close()
	game = load("res://Skypark.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	site = game.mine
	pilot = game.pilot
	ui = game.ui
	bag = game.account.bag
	await frames(10)
	check(game.account.bought.has("starter") and game.account.cash==25 and bag.size()==0 and bag.tool==0 and not ui.sound_on and game.account.stars==["Tail"],"pre-mining saves retain all their progress")
	check(site.deposits.is_empty(),"cavern geometry loads only on first visit")
	tap("view")
	await frames(1)
	tap("travel")
	await frames(18)
	var rock = site.deposits[0]
	check(site.active and site.visible and site.deposits.size()==12 and not ui.overview and pilot.camera.current and not game.get_node("Sun").visible,"travel leaves overview and switches lighting")
	check(site.nearest==rock and pilot.is_on_floor() and pilot.rig.equipped==0,"arrive within steel pickaxe reach")
	var r: float = rock.hull.radius
	tap("strike")
	await frames(15)
	check(rock.health==3 and pilot.rig.swing_phase>0.18 and pilot.rig.tool.global_position.y>0.92,"wind-up raises the tool before damage")
	await frames(17)
	check(rock.health==2 and not rock.chunks[0].visible and rock.chunks[1].visible and rock.hull.radius<r and rock.cracks[0].visible,"66 percent exposes a seam and removes one chunk")
	check(site.particles.size()>=9 and bag.size()==0,"impact creates chips before payout")
	await frames(57)
	check(rock.health==2 and site.particles.is_empty() and site.phase<0,"short tap strikes exactly once and debris expires")
	touch(ui.centers.strike,true)
	await frames(11)
	tap("bag")
	await frames(30)
	check(rock.health==2 and ui.bag_open and ui.strike_id==ui.FREE and site.phase<0,"opening the bag cancels an unfinished strike")
	tap("close")
	touch(ui.centers.strike,true,2)
	touch(Vector2(762,271),true,4)
	await frames(33)
	check(rock.health==1 and rock.stage==2 and not rock.chunks[1].visible and rock.cracks[1].visible and ui.view_id==4,"33 percent removes second chunk while another finger controls the camera")
	touch(Vector2(762,271),false,4)
	await frames(53)
	check(rock.health==0 and rock.timer>0 and rock.body.collision_layer==0 and not rock.rock.visible and bag.stock==[1,0,0,0] and not site.particles.is_empty(),"last strike yields a single ore and clears the collision")
	await frames(66)
	touch(ui.centers.strike,false,2)
	check(bag.size()==1 and bag.mined==1,"holding over an exhausted vein cannot duplicate loot")
	var recovered := Economy.new()
	check(recovered.restore(path) and recovered.bag.stock==[1,0,0,0],"unsold ore survives a save and restore")
	await visit(rock.global_position)
	await frames(11*60)
	check(site.exhausted==rock and rock.timer<=0 and rock.health==0 and rock.body.collision_layer==0,"regrowth waits for the pilot to step clear")
	await visit(site.to_global(site.START))
	await frames(22)
	check(rock.health==3 and rock.hull.radius==r and rock.chunks[0].visible and rock.chunks[1].visible and rock.body.collision_layer==1 and rock.rock.scale.y==1,"regrowth restores both visible chunks and full collision")
	check(game.account.sold>1,"factory pays while underground")
	tap("strike")
	await frames(10)
	tap("jump")
	await frames(50)
	check(rock.health==3,"jumping interrupts the swing before contact")
	await frames(18)
	tap("strike")
	await frames(10)
	ui.stick = Vector2.DOWN
	await frames(47)
	ui.stick = Vector2.ZERO
	check(rock.health==3,"walking away cancels pending damage")
	await visit(site.to_global(site.START))
	for i in range(7):
		bag.collect(1)
	tap("strike")
	await frames(40)
	check(bag.full() and not bag.collect(2) and rock.health==3,"full inventory rejects hits without consuming ore")
	var total: int = bag.value(game.account.rate())
	var money: int = game.account.cash
	tap("bag")
	tap("sell")
	check(game.account.cash==money+total and total==405 and bag.size()==0 and bag.mined==8,"sell uses each mineral price and preserves lifetime progress")
	tap("sell")
	check(game.account.cash==money+total,"empty bag cannot sell twice")
	tap("pick")
	tap("capacity")
	check(bag.tool==1 and pilot.rig.equipped==1 and bag.backpack==1 and game.account.cash==money+total-350,"both upgrade cards deduct their cost and equip immediately")
	game.account.cash = 4000
	tap("pick")
	check(bag.tool==1 and game.account.cash==4000,"the final tool requires twelve mined ores even with enough money")
	tap("close")
	await visit(site.deposits[1].global_position+Vector3.BACK*1.63)
	touch(ui.centers.strike,true)
	await frames(27)
	check(absf(pilot.yaw)>0.4,"auto-framing reveals a head-on ore during the first swing")
	check(site.deposits[1].health==4 and site.deposits[1].stage==1,"gold pick removes two points without skipping a break")
	await frames(90)
	touch(ui.centers.strike,false)
	check(bag.stock==[0,1,0,0],"amethyst is stored in its own slot")
	tap("travel")
	await frames(5)
	check(not site.active and not site.visible and pilot.position.distance_to(site.runway)<0.2 and pilot.rig.equipped<0 and game.get_node("Sun").visible,"return to the airfield removes equipment and restores daylight")
	check(site.deposits[1].timer>0 and bag.size()==1,"leaving preserves ore and the regrowth timer")
	await frames(16*60)
	check(site.deposits[1].health==6,"a spent crystal regrows during factory play")
	tap("travel")
	await frames(16)
	check(pilot.rig.equipped==1 and site.deposits.size()==12,"second visit keeps tool and reuses the same mine")
	for i in range(3):
		bag.collect(3)
	tap("bag")
	tap("pick")
	tap("capacity")
	tap("close")
	check(pilot.rig.equipped==2 and bag.tool==2 and bag.backpack==2 and bag.CAPACITY[bag.backpack]==36,"Prism and the largest bag unlock")
	var final_cash: int = game.account.cash
	check(not bag.upgrade(game.account,true) and not bag.upgrade(game.account,false) and game.account.cash==final_cash,"max level cannot be charged again")
	check(recovered.restore(path) and recovered.bag.mined==12 and recovered.bag.tool==2 and recovered.bag.backpack==2 and recovered.bag.stock==[0,1,0,3],"a new account restores equipment and individual ore counts")
	await visit(site.deposits[3].global_position+Vector3.BACK*1.64)
	touch(Vector2(760,270),true,4)
	touch(ui.centers.strike,true)
	await frames(21)
	check(is_zero_approx(pilot.yaw),"held camera touch suppresses auto-framing")
	touch(Vector2(760,270),false,4)
	check(site.deposits[3].health==6,"Prism strikes a ruby down to 66 percent")
	await frames(33)
	check(site.deposits[3].health==3,"ruby drops to 33 percent")
	await frames(33)
	touch(ui.centers.strike,false)
	check(site.deposits[3].health==0 and bag.stock[3]==4,"third Prism strike collects the ruby")
	for i in range(site.deposits.size()):
		var vein = site.deposits[i]
		if vein.health<=0:
			continue
		await visit(vein.global_position+Vector3.BACK*1.5)
		check(site.nearest==vein and pilot.is_on_floor(),"deposit %d reachable on foot"%i)
	var bad := Kit.new()
	bad.restore({"mined":5,"tool":0,"bag":0,"stock":[1,2,3,1000]})
	check(bad.size()==0,"invalid inventory is discarded")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Failures = ",failed)
	quit(1 if failed else 0)

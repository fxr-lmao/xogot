# Integration and economic regression checks. Uses an isolated save file.
extends SceneTree
const Economy = preload("res://tycoon/economy.gd")
const Scene = preload("res://Skypark.tscn")
var failed := 0
var game
var account
var actor
var track
var seconds := 0.0
var sales := []
var scans := []
var test_path := ""

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, title: String) -> void:
	if ok:
		print("pass  ",title)
	else:
		push_error(title)
		failed += 1

func frames(n: int) -> void:
	for frame in range(n):
		await physics_frame

func visit(at: Vector3) -> void:
	actor.position = at + Vector3.UP*0.015
	actor.velocity = Vector3.ZERO
	await frames(5)

func step_on(lane: int) -> void:
	await visit(game.pads[lane].position)

func advance(n: int) -> void:
	# Fast-forward the real conveyor, including processing and settlement.
	# No grant of extra cash. Keep the visual effects bounded like the game.
	for i in range(n):
		track.advance(1.0/60.0)
		game._particles(1.0/60.0)
		seconds += 1.0/60.0
	game.ui.pops.clear()

func wait_for(price: int) -> bool:
	var guard := 60*120
	while account.cash<price and guard>0:
		advance(1)
		guard -= 1
	return account.cash>=price

func test() -> void:
	test_path = "user://test-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	game = Scene.instantiate()
	game.save_path = test_path
	root.add_child(game)
	account = game.account
	actor = game.pilot
	track = game.line
	track.delivered.connect(func(value, _pos): sales.append(value))
	track.processed.connect(func(value, _pos, _tint): scans.append(value))
	await frames(18)
	check(game.pads.size()==4 and game.pads[0].affordable and account.cash==0, "a free green starter and no initial cash")
	check(not game.pads[1].affordable and game.pads[1].neon.albedo_color==Color("ff274c"), "unaffordable switch glows red")
	await step_on(1)
	check(account.cash==0 and account.bought.is_empty(),"red pad does not charge or install")
	await step_on(0)
	check(account.bought.has("starter") and track.pistons.size()==1,"walk onto free pad to install dropper")
	advance(180)
	check(track.cargo.size()>0 and account.cash==0,"cargo visible before payment")
	await step_on(1)
	check(wait_for(40) and account.cash==40 and account.sold==4,"four deliveries pay exactly $40")
	check(game.pads[1].affordable and game.pads[1].neon.albedo_color==Color("22ff86"),"red turns green at exact price")
	await frames(6)
	check(account.cash==40 and not account.bought.has("parcel"),"waiting on red cannot trigger an unrequested sale")
	await visit(Vector3(0,0,9))
	await step_on(1)
	check(account.bought.has("parcel") and account.cash==0 and track.pistons.size()==2,"second footfall charges once and installs Dropper II")
	check(wait_for(120),"second dropper earns enough for the scanner")
	var prior: int = account.cash
	await step_on(2)
	check(account.cash==prior-120 and track.scanners.size()==1,"scanner costs the displayed price")
	advance(720)
	check(scans.has(20) and scans.has(30) and sales.has(20) and sales.has(30),"both parcel types double exactly once on crossing")
	check(is_equal_approx(account.rate(),25.0),"two droppers and scanner produce $25 per second")
	# Always buy the next cheapest item. Complete the line from delivery income alone.
	var all_ok := true
	for turn in range(9):
		var lane := -1
		var cheapest := 1000000
		for i in range(4):
			var offer: Array = account.offer(i)
			if not offer.is_empty() and offer[2]<cheapest:
				lane = i
				cheapest = offer[2]
		if lane<0 or not wait_for(cheapest):
			all_ok = false
			break
		await visit(Vector3(0,0,9))
		var count: int = account.bought.size()
		await step_on(lane)
		if account.bought.size()!=count+1:
			all_ok = false
			break
		print("  t=%.1f s, paid %d, remaining %d"%[seconds,cheapest,account.cash])
	check(all_ok and account.bought.size()==12,"all twelve upgrades reachable without bonus stars")
	check(track.pistons.size()==3 and track.scanners.size()==3 and account.production()>3.0,"all chutes, scanners and speed upgrades installed")
	check(game.pads.all(func(pad): return not pad.visible),"completed lanes close")
	check(game.departure>0 and game.touring,"completed line queues cargo flight and overview")
	advance(600)
	sales.clear()
	var balance: int = account.cash
	advance(3600)
	check(sales.has(960) and sales.has(1440) and sales.has(2880),"fully processed values include three gates and dispatch bonuses")
	var observed: float = (account.cash-balance)/60.0
	check(absf(observed-account.rate())<account.rate()*0.02,"measured production matches the HUD within a parcel cycle")
	check(track.loaded>0 and track.outgoing.size()>0,"second belt loads already paid parcels into air cargo")
	check(track.pool.size()+track.cargo.size()+track.outgoing.size()==16 and track.pool.size()>0,"parcel pool stays bounded at full speed")
	game.departure = 0.01
	await frames(3)
	check(game.jet.flight>=0 and game.jet.get_child_count()>0,"the jet starts its departure after completion")
	game.jet._process(3.4)
	check(game.jet.position.y>4.0 and game.jet.position.x< -8.0,"the cargo jet lifts off the runway")
	actor.reset()
	check(account.bought.size()==12 and account.cash>0,"respawn preserves progress")
	await visit(Vector3(-10.75,0,-9.8))
	check(account.stars.has("Tower"),"bonus star stored by name")
	game.ui._activate("sound")
	await frames(3)
	game._save()
	var copy := Economy.new()
	check(copy.restore(test_path) and copy.cash==account.cash and copy.bought.size()==12 and not copy.audio_on,"cash, upgrades and mute survive save and reload")
	var old_cash: int = account.cash
	game.free()
	game = Scene.instantiate()
	game.save_path = test_path
	root.add_child(game)
	check(game.line.scanners.size()==3 and game.line.pistons.size()==3 and game.account.cash==old_cash,"new scene restores production without another charge")
	check(game.get_node("Stars/Tower").taken and not game.get_node("Stars/Tower").visible,"collected star cannot pay twice")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	print("Failures = ",failed)
	quit(1 if failed else 0)

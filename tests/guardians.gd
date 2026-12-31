# Exercise the arena with the real player controller, swing clock and menus.
extends SceneTree
const World = preload("res://Skypark.tscn")
const Economy = preload("res://tycoon/economy.gd")
var failed := 0
var game
var fight
var book
var ui
var path := ""

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("pass  ",label)
	else:
		failed += 1
		push_error(label)

func frames(count: int) -> void:
	for n in range(count):
		await physics_frame

func tap(point: Vector2) -> void:
	ui._press(2,point)
	ui._release(2,point,false)

func enter(index: int) -> void:
	tap(ui.centers.view)
	tap(ui._boss_cards()[index].get_center())
	await frames(6)

func windup() -> void:
	for n in range(400):
		if fight.state==fight.WINDUP or not fight.active:
			return
		await physics_frame

func challenge() -> void:
	# Follow on foot, keep the attack button down, jump before impact.
	ui._press(1,ui.centers.strike)
	for n in range(2400):
		if not fight.active:
			break
		var goal: Vector3 = fight.boss.global_position-game.pilot.position
		var flat := Vector2(goal.x,goal.z)
		ui.stick = flat.normalized() if flat.length()>1.92 else Vector2.ZERO
		if fight.state==fight.WINDUP and fight.timer<0.22 and game.pilot.is_on_floor():
			tap(ui.centers.jump)
		await physics_frame
	ui._release(1,ui.centers.strike,false)

func test() -> void:
	path = "user://guardian-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	game = World.instantiate()
	game.save_path = path
	root.add_child(game)
	fight = game.arena
	book = game.account
	ui = game.ui
	ui.sound_on = false
	await frames(10)
	tap(ui.centers.travel)
	await frames(8)
	tap(ui.centers.view)
	await frames(2)
	tap(ui._boss_cards()[1].get_center())
	await frames(3)
	check(ui.boss_open and ui.modal() and not fight.active,"the second arena is locked until the first victory")
	tap(ui._boss_cards()[0].get_center())
	await frames(8)
	check(fight.active and fight.camera.current and game.pilot.is_on_floor() and not ui.modal(),"enter a separate arena using touch")
	var north: Vector2 = fight.camera.unproject_position(fight.to_global(Vector3(0,1.86,-7.7)))
	var south: Vector2 = fight.camera.unproject_position(fight.to_global(Vector3(0,0,7.7)))
	check(north.y>158 and south.y<ui.size.y-109,"standing pilot fits between both health panels at arena edges")
	tap(ui.centers.strike)
	await frames(44)
	check(fight.health==fight.HP[0],"a swing cannot hit from across the arena")
	await windup()
	check(fight.ring.visible and fight.gap()<fight.REACH and fight.life==100,"warden pursues and warns before damaging the pilot")
	var timer: float = fight.timer
	ui._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(10)
	check(fight.timer==timer and ui.modal(),"loss of app focus pauses a pending attack")
	ui._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	tap(ui.centers.bag)
	await frames(80)
	check(fight.timer==timer and fight.life==100,"opening a menu pauses the attack")
	tap(ui._bag_regions().close.get_center())
	await frames(78)
	check(fight.life==75 and not fight.ring.visible,"a grounded pilot takes one hit per slam")
	await windup()
	await frames(51)
	tap(ui.centers.jump)
	await frames(27)
	check(fight.life==75 and fight.state==fight.REST,"a well-timed jump avoids damage")
	for n in range(8):
		book.bag.collect(0)
	for n in range(650):
		if not fight.active:
			break
		await physics_frame
	check(not fight.active and game.pilot.camera.current and book.bosses==0 and book.cash==0 and book.bag.full(),"defeat returns to the mine without loss or reward")
	await enter(0)
	await challenge()
	check(not fight.active and book.bosses==1 and book.cash==150 and book.freight_multiplier()==3,"steel pick and a full bag can win the first truck bonus")
	await enter(1)
	await windup()
	check(fight.rush and fight.lane.visible and not fight.ring.visible,"Lancer locks a charge lane")
	ui.stick = Vector2.RIGHT
	await frames(110)
	ui.stick = Vector2.ZERO
	check(fight.life==100 and fight.boss.position.z>4.0,"moving sideways dodges a charge aimed at the previous position")
	tap(ui.centers.view)
	await frames(5)
	check(not fight.active and game.mine.active and not ui.boss_open and book.bosses==1,"Retreat returns safely without crediting a win")
	book.bag.sell(book)
	for n in range(4):
		book.bag.collect(2)
	book.cash = 2400
	game.bag_action("pick")
	game.bag_action("pick")
	book.buy(0)
	game.line.install("starter",false)
	book.buy(0)
	game.line.install("heavy",false)
	await enter(1)
	var sold: int = book.sold
	await windup()
	await frames(106)
	check(fight.life==66 and not fight.lane.visible,"charge damages a stationary pilot just once")
	tap(ui.centers.reset)
	await frames(4)
	await enter(1)
	await challenge()
	check(not fight.active and book.bosses==2 and book.mineral(2)==3 and book.crate_value(2)==50 and book.rate()==30.0,"second victory converts the existing heavy dropper to rubies")
	check(book.sold>sold,"factory pays while fighting")
	var copy := Economy.new()
	check(copy.restore(path) and copy.bosses==2 and copy.freight_multiplier()==3 and copy.mineral(2)==3,"both bonuses persist")
	await enter(0)
	tap(ui.centers.travel)
	await frames(8)
	check(not fight.active and not game.mine.active and game.pilot.camera.current and game.pilot.rig.equipped<0,"airfield travel exits combat and restores the chase camera")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Failures = ",failed)
	quit(1 if failed else 0)

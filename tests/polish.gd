# Regression coverage for touch menus, recovery taps and persisted settings.
extends SceneTree

const World = preload("res://Skypark.tscn")
const Economy = preload("res://tycoon/economy.gd")
var game
var pilot
var ui
var site
var book
var failed := 0
var path := ""

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("pass  ", label)
	else:
		push_error(label)
		failed += 1

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func load_game() -> void:
	game = World.instantiate()
	game.save_path = path
	root.add_child(game)
	pilot = game.pilot
	site = game.mine
	book = game.account
	ui = game.ui
	book.audio_on = false
	ui.sound_on = false
	game.chimes.enabled = false

func tap(point: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.index = 3
		e.position = point
		e.pressed = down
		ui._input(e)

func setting(button: String) -> void:
	tap(ui.locker.regions()[button].get_center())

func test() -> void:
	path = "user://pilot-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	load_game()
	await frames(12)
	check(book.style==0 and is_equal_approx(pilot.sensitivity,1.0),"legacy defaults keep the original camera")
	var distance: float = pilot.camera_distance
	tap(ui.centers.run)
	tap(ui.centers.bag)
	tap(ui._bag_regions().close.get_center())
	check(ui.run_toggle and not ui.modal(),"bag preserves the run toggle")
	tap(ui.centers.duck)
	tap(ui.centers.pilot)
	await frames(2)
	check(ui.locker.active and ui.locker.preview and ui.locker.model and ui.crouch_toggle,"Pilot opens a real second rig without losing crouch")
	var start: float = ui.locker.model.rotation.y
	var point: Vector2 = ui.locker.regions().turn.get_center()
	ui._press(2,point)
	ui._drag(2,point+Vector2(143,2),Vector2(143,2))
	ui._release(2,point,false)
	await frames(3)
	check(absf(ui.locker.model.rotation.y-start)>1.2 and is_zero_approx(pilot.yaw),"swiping the preview never turns the gameplay camera")
	for i in range(5):
		setting("color"+str(i))
		check(book.style==i and pilot.rig.suit.index==i and ui.locker.model.suit.index==i,"palette %d updates both models"%i)
	setting("zoom0")
	setting("speed2")
	check(pilot.sensitivity>1.1 and pilot.camera_distance<distance,"sensitivity and framing applied")
	setting("done")
	check(not ui.modal() and ui.locker.preview.render_target_update_mode==SubViewport.UPDATE_DISABLED,"preview stops rendering when closed")
	tap(ui.centers.duck)
	pilot.position = game.pads[0].position
	tap(ui.centers.bag)
	await frames(5)
	check(book.bought.is_empty() and pilot.position.is_equal_approx(game.pads[0].position),"no hidden pad purchase while bag is open")
	tap(ui._bag_regions().close.get_center())
	await frames(6)
	check(book.bought.is_empty(),"closing a menu cannot confirm a queued purchase")
	tap(ui._purchase_rect().get_center())
	await frames(3)
	check(book.bought.has("starter") and book.bought.size()==1,"explicit on-pad touch buys a single displayed item")
	pilot.position = game.pads[1].position
	await frames(5)
	book.cash = 40
	game.refresh()
	ui.toast_time = 0
	await frames(6)
	check(not book.bought.has("parcel") and game.pads[1].affordable,"turning green while occupied does not auto-spend")
	tap(ui._purchase_rect().get_center())
	pilot.position = Vector3(0,0,10)
	await frames(3)
	check(not book.bought.has("parcel") and book.cash==40,"leaving the pad invalidates an in-flight purchase")
	pilot.position = game.pads[1].position
	await frames(4)
	check(book.bought.has("parcel") and book.cash==0,"new footfalls still work normally")
	ui.pops.clear()
	ui.delivery_popup(Vector3.ZERO,10)
	ui.delivery_popup(Vector3.ZERO,15)
	check(ui.pops.size()==1 and ui.pops[0].label=="+$25","rapid deliveries share one correct receipt")
	tap(ui.centers.travel)
	await frames(4)
	check(site.active and pilot.is_on_floor() and pilot.position.y<0.01,"mine floor is correctly positioned on the first visit")
	check(pilot.camera_distance<3.95 and pilot.rig.suit.lamp.visible,"mine respects camera preference and turns on the headlamp")
	var vein = site.deposits[0]
	tap(ui.centers.strike)
	await frames(41)
	tap(ui.centers.strike)
	await frames(60)
	check(vein.health==1 and vein.stage==2,"second tap during recovery delivers exactly one more swing")
	tap(ui.centers.bag)
	await frames(3)
	tap(ui._bag_regions().close.get_center())
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.free()
	load_game()
	await frames(8)
	check(book.style==4 and book.zoom==0 and book.sensitivity==2 and pilot.rig.suit.index==4,"suit and both camera choices survive relaunch")
	game._save()
	tap(ui.centers.travel)
	await frames(5)
	vein = site.deposits[0]
	check(vein.health==1 and not vein.chunks[0].visible and not vein.chunks[1].visible,"partial ore damage survives relaunch and a save before cave creation")
	tap(ui.centers.strike)
	await frames(55)
	check(vein.health==0 and book.bag.size()==1 and pilot.rig.suit.display_width>0,"backpack gauge follows actual inventory")
	var left: float = vein.timer
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.free()
	load_game()
	await frames(60)
	check(site.deposits.is_empty() and absf(book.veins[0][2]-(left-1))<0.08,"saved cooldowns advance at the airport before cave geometry loads")
	tap(ui.centers.travel)
	await frames(8)
	vein = site.deposits[0]
	check(vein.health==0 and absf(left-1.0-vein.timer)<0.25 and book.bag.size()==1,"depleted ore, loot and remaining time survive relaunch together")
	tap(ui.centers.reset)
	await frames(7)
	check(absf(pilot.rig.rotation.y+0.78)<0.01 and not ui.run_toggle and pilot.is_on_floor(),"mine respawn faces the original vein and stays grounded")
	for i in range(7):
		book.bag.collect(0)
	ui.toast_time = 0
	tap(ui._full_rect().get_center())
	check(ui.bag_open and book.bag.size()==8,"full-bag shortcut opens inventory without selling")
	tap(ui._bag_regions().sell.get_center())
	check(book.bag.size()==0 and book.cash>0,"sale still requires an explicit tap")
	tap(ui._bag_regions().close.get_center())
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	load_game()
	book.cash = 10000
	for i in range(3):
		var key = book.offer(0)[0]
		book.buy(0)
		game.line.install(key,false)
	check(game.line.has_node("TwinBadge0") and not game.line.has_node("TwinBadge1") and game.line.has_node("TwinBadge2"),"Twin Cargo cannot put a floating sign over a missing dropper")
	book.buy(1)
	game.line.install("parcel",false)
	check(game.line.has_node("TwinBadge1"),"a later dropper receives its multiplier sign")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Failures = ",failed)
	quit(1 if failed else 0)

extends "res://world/game.gd"

const Pack = preload("res://islands/inventory.gd")
const Art = preload("res://islands/art.gd")
const Gate = preload("res://islands/gate.gd")
const Layout = preload("res://islands/layout.gd")
const SAVE_PATH := "user://driftgarden-v1.json"
enum { HOME, HOLLOW, MARKET, AIRFIELD }
var home := preload("res://islands/garden.gd").new()
var village := Node3D.new()
var zone := HOME
var portals := []
var gate_wait := 0.0

func _init() -> void:
	save_path = SAVE_PATH
	account.bag = Pack.new()

func _ready() -> void:
	# Adopt old mining and factory progress once. Keep the original save intact.
	if save_path==SAVE_PATH and not FileAccess.file_exists(save_path):
		account.restore(Economy.SAVE)
	super._ready()
	ui.panels.setup(ui)
	home.name = "Garden"
	home.position.x = -300
	add_child(home)
	home.setup(self)
	village.name = "Market"
	village.position.x = -640
	add_child(village)
	Art.bazaar(village)
	for i in range(3):
		_gate(home,Vector3((i-1)*5.5,0,-6.1),i+1)
	_gate(village,Vector3(-4,0,5.2),HOME)
	_gate($Island,Vector3(-4.6,0,10.45),HOME)
	_enter(HOME)
	if save_path==SAVE_PATH and not FileAccess.file_exists(save_path):
		_save()

func _gate(parent: Node3D,at: Vector3,target: int) -> void:
	var arch := Gate.new()
	parent.add_child(arch)
	arch.position = at
	arch.build(target)
	portals.append(arch)

func _enter(target: int) -> void:
	if target<HOME or target>AIRFIELD:
		return
	if arena.active:
		arena.leave()
	if home.building:
		home.set_mode("hand")
	ui.overview = false
	ui.close_panels()
	ui.pops.clear()
	ui.toast_time = 0
	if mine.active!=(target==HOLLOW):
		var first := mine.deposits.is_empty()
		mine.travel()
		if first:
			_gate(mine,Vector3(3.4,0,6.65),HOME)
	zone = target
	home.visible = zone==HOME
	village.visible = zone==MARKET
	for part in [$Island,$Course,$Production,$Freighter,$Flyby,$Stars,$Switches]:
		part.visible = zone==AIRFIELD
	match zone:
		HOME: pilot.spawn = home.to_global(Layout.SPAWN)
		MARKET: pilot.spawn = village.to_global(Vector3(0,0.01,4.25))
		AIRFIELD: pilot.spawn = mine.runway
	pilot.reset()
	pilot.camera.make_current()
	gate_wait = 0.6
	if zone==MARKET:
		ui.message("Visit a striped stall or tap Trade",3.0)

func _physics_process(dt: float) -> void:
	gate_wait = maxf(0,gate_wait-dt)
	if ui.destination>=0:
		_enter(ui.destination)
		chimes.cue("purchase")
	elif gate_wait<=0 and not ui.modal() and not ui.overview and not home.building and not arena.active and not ui.respawn:
		for gate in portals:
			if not gate.is_visible_in_tree():
				continue
			var foot: Vector3 = gate.to_local(pilot.position)
			if absf(foot.x)<1.08 and absf(foot.z)<0.56 and foot.y>=-0.15 and foot.y<1.78:
				_enter(gate.destination)
				chimes.cue("purchase")
				break
	if zone==MARKET and ui.strike_tap:
		ui.strike_tap = false
		ui.open_trade()
	if ui.bar_choice!="":
		var choice: String = ui.bar_choice
		ui.bar_choice = ""
		if zone==HOME and not ui.modal():
			home.set_mode(choice)
	super._physics_process(dt)
	# Keep the economy running off-screen without flying receipts on the farm.
	if zone==HOME or zone==MARKET:
		vehicle.hide()
	home.advance(dt)

func _delivered(value: int,point: Vector3) -> void:
	if zone==AIRFIELD:
		super._delivered(value,point)
	else:
		dirty = true
		refresh()
		ui.cash_flash = 1.0

func _processed(value: int,point: Vector3,tint: Color) -> void:
	if zone==AIRFIELD:
		super._processed(value,point,tint)

func inventory_action(action: String,id: String) -> void:
	var pack = account.bag
	var result := ""
	match action:
		"craft":
			if pack.craft(id):
				result = "Crafted %d × %s"%[pack.YIELD_COUNT[id],pack.title(id)]
		"buy","sell","all":
			if zone!=MARKET:
				return
			var count: int = pack.amount(id) if action=="all" else 1
			if pack.trade(id,account,action=="buy",count):
				result = ("Bought " if action=="buy" else "Sold ")+"%d × %s"%[count,pack.title(id)]
		"deliver":
			if zone==MARKET:
				var pay: int = pack.order()[2]
				if pack.deliver(account):
					result = "Order delivered   +"+Economy.money(pay)
		"pick","truck","send","load","sell_ore":
			bag_action("sell" if action=="sell_ore" else action)
			return
	if result.is_empty():
		ui.message("Not enough coins" if action=="buy" else "Check the required items")
		chimes.cue("denied")
		return
	refresh()
	ui.message(result)
	chimes.cue("purchase")
	_save()

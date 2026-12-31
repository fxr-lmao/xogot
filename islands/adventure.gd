extends Node3D

const Economy = preload("res://tycoon/economy.gd")
const Pack = preload("res://islands/inventory.gd")
const Art = preload("res://islands/art.gd")
const Gate = preload("res://islands/gate.gd")
const Layout = preload("res://islands/layout.gd")
const S = preload("res://world/shapes.gd")
const SAVE_PATH := "user://driftgarden-v1.json"
const TRANSIT_TIME := 1.18
enum { HOME, MARKET }
@onready var pilot = $Pilot
@onready var ui = $HUD/Controls
var account := Economy.new()
var save_path := SAVE_PATH
var chimes := preload("res://tycoon/chimes.gd").new()
var home := preload("res://islands/garden.gd").new()
var gathering := preload("res://islands/gathering.gd").new()
var village := Node3D.new()
var zone := HOME
var portals := []
var transit := -1.0
var destination := -1
var dirty := false
var autosave := 0.0
var default_distance := 5.55

func _ready() -> void:
	account.bag = Pack.new()
	var first := save_path==SAVE_PATH and not FileAccess.file_exists(save_path)
	if first:
		_import_progress()
	elif not save_path.is_empty():
		account.restore(save_path)
	add_child(chimes)
	chimes.enabled = account.audio_on
	ui.sound_on = account.audio_on
	ui.player = pilot
	ui.factory = self
	pilot.controls = ui
	pilot.took_off.connect(func(): chimes.cue("launch"))
	default_distance = pilot.camera_distance
	apply_preferences()
	ui.panels.setup(ui)
	home.name = "Garden"
	add_child(home)
	home.setup(self)
	village.name = "KiteIsland"
	village.position.x = 320
	add_child(village)
	Art.bazaar(village)
	Art.quarry(village)
	_gate(home,Layout.GATE,MARKET,0)
	_gate(village,Layout.MARKET_GATE,HOME,PI)
	add_child(gathering)
	gathering.setup(self)
	village.hide()
	pilot.spawn = home.to_global(Layout.SPAWN)
	pilot.reset()
	ui.message("Follow the path and bridge to the gold portal",5)
	if first:
		_save()

func _import_progress() -> void:
	# The first island release used the old project title. On systems
	# that use it for user://, look alongside this project's directory.
	var here := ProjectSettings.globalize_path("user://").trim_suffix("/")
	if here.get_file()=="Driftgarden":
		var old := here.get_base_dir().path_join("Skypark Tycoon")
		for name in [SAVE_PATH.get_file(),Economy.SAVE.get_file()]:
			if account.restore(old.path_join(name)):
				return
	account.restore(Economy.SAVE)

func apply_preferences() -> void:
	pilot.sensitivity = [0.64,1.0,1.45][account.sensitivity]
	pilot.camera_distance = default_distance*[0.84,1.0,1.28][account.zoom]
	pilot.rig.suit.set_palette(account.style)

func _gate(parent: Node3D,at: Vector3,target: int,angle: float) -> void:
	var arch := Gate.new()
	parent.add_child(arch)
	arch.position = at
	arch.rotation.y = angle
	arch.build(target)
	portals.append(arch)

func _travel(dt: float) -> void:
	if transit<0:
		var gate = portals[zone]
		var foot: Vector3 = gate.to_local(pilot.position)
		# Keep the destination arch out of the camera when walking away.
		gate.visible = not (foot.z>0.56 and gate.to_local(pilot.camera.global_position).z<0.0 and absf(foot.x)<2.6)
		if ui.modal() or ui.respawn or absf(foot.x)>1.05 or absf(foot.z)>0.56 or foot.y< -0.15 or foot.y>1.78:
			return
		transit = 0.0
		destination = gate.destination
		gathering.cancel()
		home.set_mode("hand")
		ui.clear_input()
		ui.pops.clear()
		ui.toast_time = 0
		chimes.cue("flight")
		return
	transit += dt/TRANSIT_TIME
	if zone!=destination and transit>=0.5:
		zone = destination
		home.visible = zone==HOME
		village.visible = zone==MARKET
		var exit_gate = portals[zone]
		var arrival: Vector3 = exit_gate.to_global(Vector3(0,0.02,2))
		# A fall uses the island checkpoint. A crossing always exits the arch.
		pilot.spawn = home.to_global(Layout.SPAWN) if zone==HOME else arrival
		pilot.reset_at(arrival,PI if zone==HOME else 0.0)
		exit_gate.hide()
	if transit>=1.0:
		transit = -1.0
		ui.clear_input()
		if zone==MARKET:
			ui.message("Market ahead    •    Follow the rails right to Sunrise Quarry",4)

func _physics_process(dt: float) -> void:
	_travel(dt)
	if ui.bar_choice!="":
		if zone==HOME and not ui.modal():
			home.set_mode(ui.bar_choice)
		ui.bar_choice = ""
	home.advance(dt)
	gathering.advance(dt)
	if account.audio_on!=ui.sound_on:
		account.audio_on = ui.sound_on
		chimes.enabled = ui.sound_on
		chimes.cue("income")
		dirty = true
	autosave += dt
	if dirty and autosave>=4.0:
		_save()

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
		"pick":
			if pack.upgrade(account,true):
				result = "New pickaxe equipped"
			else:
				ui.message("Fully upgraded" if pack.tool>=2 else "Check the mining and coin requirements")
				return
	if result.is_empty():
		ui.message("Not enough coins" if action=="buy" else "Check the required items")
		chimes.cue("denied")
		return
	ui.message(result)
	chimes.cue("purchase")
	_save()

func _burst(point: Vector3,tint: Color,count: int) -> void:
	for i in range(count):
		var d := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/count)
		var chip := S.shape(self,"rock",point,Vector3.ONE*0.13,tint.to_html(false))
		var duration := 0.32+0.08*sin(i*3.0)
		var impulse := d*(1.6+sin(i*2.1))+Vector3.UP*(2.0+0.8*cos(i*4.3))
		var tween := chip.create_tween()
		tween.tween_method(func(t: float):
			chip.position = point+impulse*t+Vector3.DOWN*6.5*t*t
			chip.scale = Vector3.ONE*0.13*(1.0-t/duration)
		,0.0,duration,duration)
		tween.tween_callback(chip.queue_free)

func _save() -> void:
	if save_path.is_empty():
		return
	dirty = not account.store(save_path)
	autosave = 0.0
	if dirty:
		ui.message("Could not save locally")

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST] and dirty:
		_save()

func _exit_tree() -> void:
	if dirty and not save_path.is_empty():
		account.store(save_path)

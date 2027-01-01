extends Node3D

const Economy = preload("res://tycoon/economy.gd")
const Pack = preload("res://islands/inventory.gd")
const Art = preload("res://islands/art.gd")
const Gate = preload("res://islands/gate.gd")
const Layout = preload("res://islands/layout.gd")
const G = preload("res://mining/gems.gd")
const S = preload("res://world/shapes.gd")
const SAVE_PATH := "user://driftgarden-v2.json"
const TRANSIT_TIME := 1.18
enum { HOME, MARKET }
@onready var pilot = $Pilot
@onready var ui = $HUD/Controls
var account := Economy.new()
var save_path := SAVE_PATH
var chimes := preload("res://tycoon/chimes.gd").new()
var home := preload("res://islands/garden.gd").new()
var gathering := preload("res://islands/gathering.gd").new()
var village := preload("res://islands/market.gd").new()
var zone: int = HOME
var portals := []
var transit := -1.0
var destination := -1
var dirty := false
var autosave := 0.0
var default_distance := 5.55

func _ready() -> void:
	account.bag = Pack.new()
	var first := save_path==SAVE_PATH and not FileAccess.file_exists(save_path)
	# This season starts fresh once. Older save files are never rewritten.
	if not first and not save_path.is_empty():
		account.restore(save_path)
	add_child(chimes)
	chimes.enabled = account.audio_on
	ui.sound_on = account.audio_on
	ui.player = pilot
	ui.factory = self
	pilot.controls = ui
	pilot.took_off.connect(func(): chimes.cue("launch"))
	pilot.camera.near = 0.13
	default_distance = pilot.camera_distance
	apply_preferences()
	ui.panels.setup(ui)
	home.name = "Garden"
	add_child(home)
	home.setup(self)
	village.name = "KiteIsland"
	village.position.x = 320
	add_child(village)
	village.setup(self)
	_gate(home,Layout.GATE,MARKET,0)
	_gate(village,Layout.MARKET_GATE,HOME,PI)
	add_child(gathering)
	gathering.setup(self)
	village.hide()
	pilot.spawn = home.to_global(Layout.SPAWN)
	pilot.reset()
	if first:
		ui.message("Chop the cedar and take its logs to the blueprint table",5)
		_save()

func apply_preferences() -> void:
	pilot.sensitivity = [0.64,1.0,1.45][account.sensitivity]
	pilot.camera_distance = default_distance*[0.84,1.0,1.28][account.zoom]
	pilot.rig.set_astronaut(account.astronaut)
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
		gate.clear_sight(pilot.camera.global_position,pilot.position+Vector3.UP*1.1)
		if ui.modal() or ui.respawn or absf(foot.x)>1.05 or absf(foot.z)>0.56 or foot.y< -0.15 or foot.y>1.78:
			return
		transit = 0.0
		destination = gate.destination
		gathering.cancel()
		home.set_mode("axe")
		ui.clear_input()
		ui.pops.clear()
		ui.toast_time = 0
		chimes.cue("flight")
		return
	transit += dt/TRANSIT_TIME
	if zone!=destination and transit>=0.5:
		zone = destination
		ui.align_navigation()
		home.visible = zone==HOME
		village.visible = zone==MARKET
		var exit_gate = portals[zone]
		var arrival: Vector3 = exit_gate.to_global(Vector3(0,0.02,2))
		# A fall uses the island checkpoint. A crossing always exits the arch.
		pilot.spawn = home.to_global(Layout.SPAWN) if zone==HOME else arrival
		pilot.reset_at(arrival,PI if zone==HOME else 0.0)
		exit_gate.clear_sight(pilot.camera.global_position,pilot.position+Vector3.UP*1.1)
	if transit>=1.0:
		transit = -1.0
		ui.clear_input()
		if zone==MARKET:
			ui.message("Shops ahead   •   Open Map to explore Kite Island",4)

func _physics_process(dt: float) -> void:
	_travel(dt)
	if ui.bar_choice!="":
		if zone==HOME and not ui.modal():
			home.set_mode(ui.bar_choice)
		ui.bar_choice = ""
	if zone==MARKET:
		village.advance(dt)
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

func at_table() -> bool:
	return zone==HOME and transit<0 and home.bench.nearby(pilot.position)

func reset_save() -> void:
	# Replace the save only after the player confirms. A failed write leaves
	# the current world running, and exit handlers must never overwrite it.
	var fresh := Economy.new()
	fresh.bag = Pack.new()
	if save_path.is_empty() or not fresh.store(save_path):
		ui.message("Could not reset this save")
		return
	dirty = false
	set_physics_process(false)
	ui.close_panels()
	if get_tree().current_scene==self:
		get_tree().reload_current_scene()

func inventory_action(action: String,id: String) -> void:
	var pack = account.bag
	var result := ""
	if action in ["craft","upgrade_table"]:
		if not at_table():
			ui.message("Stand beside your crafting table at home")
			return
	elif zone!=MARKET or not village.allows(action,id):
		ui.message("Visit the matching stall on Kite Island")
		return
	match action:
		"upgrade_table":
			if pack.start_upgrade():
				result = "Building "+pack.STATIONS[pack.tier]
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
			if pack.amount("pick")==0:
				ui.message("Craft your first pick at home")
				return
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

func chip_burst(point: Vector3,kind: String,toward: Vector3) -> void:
	var index: int = Pack.MINERALS.find(kind)
	var wood := kind=="log"
	for i in range(12):
		var shard: MeshInstance3D
		var width := randf_range(0.068,0.16)
		if wood:
			shard = S.box(self,point,Vector3(width*0.34,width*0.43,width*1.7),"f9b571" if i%2 else "b57140")
		elif index>=0 and i%3!=0:
			shard = G.crystal(self,index,point,width*1.85,width)
		else:
			shard = G.stone(self,point,Vector3.ONE*width,"aec8df" if i%2 else "687f99")
		shard.name = "Chip"
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var impulse := toward*1.7+Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)*randf_range(1.2,2.7)
		impulse.y = randf_range(1.4,3.8)
		var spin := Vector3(randf_range(-15,15),randf_range(4,13),randf_range(-8,8))
		var initial := shard.scale
		var height := point.y
		var bounce := (impulse.y+sqrt(impulse.y*impulse.y+36.0*height))/18.0
		var tween := shard.create_tween()
		tween.tween_method(func(t: float):
			var pos := point+impulse*t-Vector3.UP*9.0*t*t
			if t>bounce:
				var after := t-bounce
				pos.y = maxf(0.0,(18.0*bounce-impulse.y)*0.32*after-9.0*after*after)
			shard.position = pos
			shard.rotation = spin*t
			shard.scale = initial*maxf(0.001,1.0-smoothstep(bounce,bounce+0.26,t))
		,0.0,bounce+0.26,bounce+0.26)
		tween.tween_callback(shard.queue_free)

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

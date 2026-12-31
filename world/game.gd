extends Node3D

const Economy = preload("res://tycoon/economy.gd")
const Switch = preload("res://tycoon/switch.gd")
const Sound = preload("res://tycoon/chimes.gd")
const S = preload("res://world/shapes.gd")
@onready var pilot = $Pilot
@onready var ui = $HUD/Controls
@onready var line = $Production
@onready var jet = $Freighter
@onready var arena := preload("res://mining/arena.gd").new()
@onready var mine := preload("res://mining/mine.gd").new()
var account := Economy.new()
@onready var vehicle := preload("res://tycoon/truck.gd").new()
var pads := []
@onready var chimes := Sound.new()
var save_path := Economy.SAVE
var dirty := false
var autosave := 0.0
@onready var panorama := Camera3D.new()
var confetti := []
var departure := -1.0
var touring := false
var message_delay := 0.0
var confirmed_pad
var confirmed_key := ""

func _ready() -> void:
	if not save_path.is_empty():
		account.restore(save_path)
	add_child(chimes)
	chimes.enabled = account.audio_on
	ui.player = pilot
	ui.factory = self
	ui.sound_on = account.audio_on
	pilot.controls = ui
	pilot.took_off.connect(func(): chimes.cue("launch"))
	pilot.landed_hard.connect(_landed)
	add_child(mine)
	mine.setup(self)
	add_child(vehicle)
	add_child(arena)
	arena.setup(self)
	apply_preferences()
	add_child(panorama)
	panorama.position = Vector3(0,13.5,19.8)
	panorama.fov = 53.0
	panorama.look_at(Vector3(0,1.45,0))
	for item in $Stars.get_children():
		if str(item.name) in account.stars:
			item.taken = true
			item.hide()
	for i in range(Economy.LANES.size()):
		var pad := Switch.new()
		pad.lane = i
		$Switches.add_child(pad)
		pad.position = Vector3(-5.55+3.70*i,0,6.34)
		pads.append(pad)
	line.setup(account)
	line.delivered.connect(_delivered)
	line.processed.connect(_processed)
	refresh()

func apply_preferences() -> void:
	mine.camera_preferences()
	pilot.rig.suit.set_palette(account.style)

func refresh() -> void:
	for pad in pads:
		pad.sync(account)

func _physics_process(dt: float) -> void:
	if ui.travel_requested and not ui.modal():
		ui.travel_requested = false
		arena.leave()
		mine.travel()
	if ui.boss_request>=0:
		arena.start(ui.boss_request)
		ui.boss_request = -1
	mine.advance(dt)
	if arena.active:
		arena.advance(dt)
	pilot.rig.suit.gauge(account.bag.size(),account.bag.ore_limit(account.bag.backpack))
	if account.truck.remaining>0:
		dirty = true
	line.advance(dt)
	vehicle.sync(self)
	if departure>=0:
		departure -= dt
		if departure<0:
			jet.depart()
	if ui.overview and (ui.movement().length()>0.05 or ui.look.length()>0.1 or ui.jump or ui.respawn):
		ui.overview = false
	if ui.overview != touring:
		touring = ui.overview
		if touring:
			panorama.make_current()
			pilot.rig.show()
		else:
			pilot.camera.make_current()
	if account.audio_on != ui.sound_on:
		account.audio_on = ui.sound_on
		chimes.enabled = ui.sound_on
		chimes.cue("income")
		dirty = true
	var foot_height := 0.0
	for pad in pads:
		if pad.visible:
			var gap := Vector2(pad.position.x-pilot.position.x,pad.position.z-pilot.position.z).length()
			foot_height = maxf(foot_height,(1.0-smoothstep(0.85,1.38,gap))*0.222)
		if pad.entered(pilot) and not ui.modal():
			_buy(pad)
	# A waiting player can explicitly buy the offer they saw. Check it
	# again in physics in case they moved or the offer already changed.
	if confirmed_pad:
		if confirmed_pad==standing_pad() and confirmed_pad.affordable and confirmed_key==confirmed_pad.offer[0]:
			_buy(confirmed_pad)
		confirmed_pad = null
		confirmed_key = ""
	pilot.rig.position.y = maxf(0,foot_height-maxf(0,pilot.position.y))
	var chest: Vector3 = pilot.global_position + Vector3.UP*pilot.capsule.height*0.5
	for item in $Stars.get_children():
		if item.taken or ui.modal():
			continue
		var offset: Vector3 = item.global_position-chest
		if absf(offset.y)<pilot.capsule.height*0.5+0.12 and Vector2(offset.x,offset.z).length()<0.78:
			item.collect()
			account.stars.append(str(item.name))
			account.cash += Economy.STAR_BONUS
			refresh()
			ui.message("Bonus star   +$5")
			chimes.cue("star")
			_save()
	autosave += dt
	if dirty and autosave>=2.0:
		_save()
	message_delay = maxf(0,message_delay-dt)
	_particles(dt)

func standing_pad():
	if mine.active or ui.modal() or ui.overview or ui.respawn or ui.travel_requested or ui.jump or not pilot.is_on_floor():
		return null
	for pad in pads:
		if pad.visible and pad.occupied and pilot.position.distance_to(pad.position)<=Switch.RADIUS:
			return pad
	return null

func confirm_purchase() -> void:
	var pad = standing_pad()
	if pad and pad.affordable and ui.toast_time<=0:
		confirmed_pad = pad
		confirmed_key = pad.offer[0]

func _buy(pad) -> void:
	var item: Array = pad.offer
	if not account.buy(pad.lane):
		ui.message("Need "+Economy.money(item[2]-account.cash)+" more for "+item[1])
		chimes.cue("denied")
		return
	line.install(item[0])
	refresh()
	_burst(pad.global_position+Vector3.UP*0.35,Color("45ffe5"),22)
	ui.message(item[1]+"   •   "+item[3],2.1)
	chimes.cue("purchase")
	if account.bought.size() == Economy.COUNT:
		ui.message("All 12 upgrades installed!   Flight cleared for takeoff",5.5)
		ui.overview = true
		departure = 2.7
		chimes.cue("flight")
		for x in [-6,0,6]:
			_burst(Vector3(x,3,0),Color("ffd335"),32)
	_save()

func _delivered(value: int, point: Vector3) -> void:
	dirty = true
	refresh()
	ui.cash_flash = 1.0
	if mine.active:
		return
	ui.delivery_popup(point,value)
	if message_delay<=0:
		chimes.cue("income")
		message_delay = 0.29
	_burst(point-Vector3.UP*0.55,Color("62ffc7"),5)

func _processed(_value: int, point: Vector3, tint: Color) -> void:
	if not mine.active:
		_burst(point,tint,4)

func _burst(at: Vector3, tint: Color, count: int) -> void:
	for i in range(count):
		if confetti.size()>=96:
			break
		var part := S.box(self,at,Vector3(0.073,0.13,0.049),"ffc53b" if i%3==0 else tint.to_html(false))
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var v := Vector3(randf_range(-1.9,1.9),randf_range(2.2,5.4),randf_range(-1.8,1.8))
		confetti.append({"part":part,"v":v,"life":0.88 if count>8 else 0.37})

func _landed(point: Vector3) -> void:
	chimes.cue("land")
	# Use the bounded effects list and fade these puffs before they
	# fall through the surface. No rigid bodies or decal accumulation.
	for i in range(9):
		if confetti.size()>=96:
			break
		var out := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/9)
		var puff := S.shape(self,"rock",point+out*0.168+Vector3.UP*0.049,Vector3(0.135,0.082,0.135),"abb8de" if mine.active else "e0faff")
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var speed := out*randf_range(1.08,2.2)+Vector3.UP*randf_range(0.91,1.49)
		confetti.append({"part":puff,"v":speed,"life":0.195})

func _particles(dt: float) -> void:
	for i in range(confetti.size()-1,-1,-1):
		var data: Dictionary = confetti[i]
		data.life -= dt
		if data.life<=0:
			data.part.queue_free()
			confetti.remove_at(i)
			continue
		data.v.y -= 11.0*dt
		data.part.position += data.v*dt
		data.part.rotation += Vector3(6,9,2.5)*dt
		if data.life<0.18:
			data.part.scale *= exp(-9*dt)

func bag_action(action: String) -> void:
	var bag = account.bag
	var truck = account.truck
	if action=="sell":
		var amount: int = bag.sell(account)
		if amount==0:
			return
		ui.cash_flash = 1.0
		ui.message("Ore sold   +"+Economy.money(amount),2)
	elif action=="load":
		var moved: int = truck.transfer(bag)
		if moved==0:
			if truck.state!=truck.LOADING:
				ui.message("Wait for the truck to return")
			else:
				ui.message("Truck full" if bag.size() else "No ore to load")
			return
		ui.message("Loaded %d   •   Send the truck to start processing"%moved,2.0)
	elif action=="send":
		if truck.state!=truck.LOADING:
			return
		if not truck.send(account):
			ui.message("Install a dropper first" if account.rate()==0 else "Load the truck before sending")
			return
		ui.message("Truck en route   •   Watch the droppers at the airfield",2.0)
	elif action=="truck":
		if not truck.upgrade(account):
			if truck.tier==truck.MODELS.size()-1:
				ui.message("Truck fully upgraded")
			else:
				ui.message("Need "+Economy.money(truck.COST[truck.tier+1]-account.cash)+" more")
			return
		ui.message("New truck   •   "+truck.MODELS[truck.tier])
	elif action in ["pick","capacity"]:
		var pick := action=="pick"
		if not bag.upgrade(account,pick):
			var level: int = bag.tool if pick else bag.backpack
			if level>=2:
				ui.message("Already fully upgraded")
			elif pick and bag.mined<bag.REQUIRED[level+1]:
				var needed: int = bag.REQUIRED[level+1]-bag.mined
				ui.message("Mine %d more to unlock this pickaxe"%needed)
			else:
				var price: int = bag.PICK_COST[level+1] if pick else bag.BAG_COST[level+1]
				ui.message("Need "+Economy.money(price-account.cash)+" more")
			chimes.cue("denied")
			return
		if mine.active:
			pilot.rig.equip(bag.tool)
		ui.message("New pickaxe equipped" if action=="pick" else "Bag upgraded")
	else:
		return
	refresh()
	chimes.cue("purchase")
	_save()

func _save() -> void:
	if save_path.is_empty():
		return
	mine.snapshot()
	dirty = not account.store(save_path)
	autosave = 0.0
	if dirty:
		ui.message("Could not save locally")

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST] and dirty:
		_save()

func _exit_tree() -> void:
	if dirty and not save_path.is_empty():
		mine.snapshot()
		account.store(save_path)

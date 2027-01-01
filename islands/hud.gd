extends "res://interface/controls.gd"

const Icons = preload("res://islands/icons.gd")
const Gate = preload("res://islands/gate.gd")
const Pack = preload("res://islands/inventory.gd")
const INK := Color("16273bf2")
const SEA := Color("29455a")
const RIM := Color("fff2cbac")
const HONEY := Color("ffca57")
const JADE := Color("79efbf")
const CLOUD := Color("fdf6e1")
const LABELS := {"travel":"Guide","bag":"Inventory","pilot":"Outfit","view":"Break"}
var panels := preload("res://islands/panels.gd").new()
var guide_open := false
var bar_choice := ""
var paint_id := FREE
var paint_point := Vector2.ZERO
var place_request := false
var key_held := false
var paused := false

func _ready() -> void:
	super._ready()
	face.base_font = preload("res://interface/fredoka/Fredoka.ttf")
	face.variation_embolden = 0.0
	face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 580}

func _layout() -> void:
	super._layout()
	centers.stick = Vector2(125,size.y-131)
	joystick_home = centers.stick
	centers.strike = size-Vector2(80,279)
	centers.run = size-Vector2(183,206)
	centers.duck = size-Vector2(202,98)
	centers.jump = size-Vector2(83,135)
	centers.sound = Vector2(size.x-108,52)
	centers.reset = Vector2(size.x-48,52)
	align_navigation()

func align_navigation() -> void:
	# The market has a contextual Trade action instead of a Build tab.
	var offset := 1 if factory and factory.zone==factory.MARKET else 0
	var i := offset
	for key in LABELS:
		centers[key] = Vector2(size.x-438+(i%4)*85,55)
		i += 1

func modal() -> bool:
	return guide_open or bag_open or locker.active or paused or (factory and factory.transit>=0)

func _focus_changed(focused: bool) -> void:
	paused = not focused
	if not focused and factory:
		factory.gathering.cancel()

func clear_input(keep_modes := false) -> void:
	super.clear_input(keep_modes)
	paint_id = FREE
	place_request = false
	bar_choice = ""
	key_held = false

func close_panels() -> void:
	bag_open = false
	guide_open = false
	toast_time = 0
	clear_input(true)

func open_trade() -> void:
	var stall: String = factory.village.vendor()
	if stall=="":
		return
	_activate("bag")
	panels.store = stall
	panels.page = {"orders":"Orders","forge":"Tools"}.get(stall,"Items")
	var stock: Array = factory.village.SHOPS[stall].stock
	if not stock.is_empty():
		panels.item = stock[0]
	elif stall=="exchange":
		panels.item = "wheat"
		for id in Pack.ITEMS:
			if id not in ["pick","axe"] and factory.account.bag.amount(id)>0:
				panels.item = id
				if id=="wheat":
					break

func _activate(action: String) -> void:
	match action:
		"travel","bag","pilot":
			factory.gathering.cancel()
			clear_input(true)
			toast_time = 0
			if action=="travel":
				guide_open = not guide_open
			elif action=="bag":
				bag_open = not bag_open
				panels.store = ""
				panels.confirming = false
				panels.page = "Items"
			else:
				locker.toggle()
				if not locker.active and factory.dirty:
					factory._save()
		"view":
			if factory.zone==factory.HOME:
				bar_choice = "axe" if factory.home.building else "remove"
			else:
				open_trade()
		"strike":
			strike_tap = true
		_:
			super._activate(action)

func _input(event: InputEvent) -> void:
	if not factory or factory.transit>=0 or paused:
		return
	if panels.confirming and event is InputEventKey:
		if event.pressed and event.keycode==KEY_ESCAPE:
			panels.confirming = false
		return
	if event is InputEventKey:
		if event.keycode==KEY_E and not event.pressed:
			key_held = false
		if not event.pressed or event.echo or event.keycode==KEY_F:
			return
		if guide_open:
			if event.keycode in [KEY_ESCAPE,KEY_T]:
				close_panels()
			return
		if event.keycode==KEY_I and (not modal() or bag_open):
			_activate("bag")
			return
		if not modal():
			if event.keycode==KEY_E:
				key_held = true
			var num: int = event.keycode-KEY_1
			if factory.zone==factory.HOME:
				if num>=0 and num<factory.account.bag.bar.size():
					bar_choice = factory.account.bag.bar[num]
					return
				if event.keycode==KEY_ESCAPE and factory.home.building:
					bar_choice = "axe"
					return
	super._input(event)

func bar_rect(i: int) -> Rect2:
	return Rect2(Vector2(size.x*0.5-32*factory.account.bag.bar.size()+3+i*64,size.y-89),Vector2(58,62))

func aim() -> Vector2:
	return size*Vector2(0.5,0.51)

func _press(id: int,point: Vector2) -> void:
	if bag_open or guide_open:
		panels.press(point,guide_open)
		return
	if locker.active:
		locker.press(id,point)
		return
	if absf(point.y-55)<38:
		for button in ["travel","bag","pilot"]:
			if absf(point.x-centers[button].x)<=41:
				_activate(button)
				return
	if factory.zone==factory.HOME:
		for i in range(factory.account.bag.bar.size()):
			if bar_rect(i).has_point(point):
				bar_choice = factory.account.bag.bar[i]
				return
	if point.distance_to(centers.strike)<=61 and (factory.zone==factory.HOME or factory.gathering.action!=""):
		if strike_id==FREE:
			strike_id = id
			_activate("strike")
		return
	if factory.home.building and point.distance_to(centers.stick)>102:
		if _button_press(point) or point.y<100:
			return
		if paint_id==FREE and view_id==FREE and not place_request:
			paint_id = id
			paint_point = point
		return
	_movement_press(id,point,true)

func _drag(id: int,point: Vector2,delta: Vector2) -> void:
	if id==paint_id:
		# A swipe orbits the player and never spends a block on release.
		if point.distance_to(paint_point)>12:
			paint_id = FREE
			view_id = id
			look += point-paint_point
	else:
		super._drag(id,point,delta)

func _release(id: int,point: Vector2,cancelled: bool) -> void:
	if id==paint_id:
		paint_id = FREE
		place_request = not cancelled and point.distance_to(paint_point)<=12 and not modal()
	else:
		super._release(id,point,cancelled)

func _button_press(point: Vector2) -> bool:
	if factory.zone==factory.HOME and Rect2(centers.view-Vector2(41,38),Vector2(82,76)).has_point(point):
		_activate("view")
		return true
	for key in ["jump","run","duck","sound","reset"]:
		var r := 30 if key in ["sound","reset"] else (65 if key=="jump" else 48)
		if point.distance_to(centers[key])<=r:
			_activate(key)
			return true
	return false

func _navigation(title: String) -> void:
	var w := maxf(196,face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+95)
	_board(Rect2(22,20,w,70),INK,RIM,23,2)
	var emblem := Vector2(58,55)
	draw_circle(emblem,26,Color("38726e"),true,-1,true)
	draw_circle(emblem,25,Color("8de7b5"),false,1.5,true)
	Icons.item(self,emblem+Vector2(0,5),16,"turf")
	Icons.item(self,emblem-Vector2(0,8),11,"sapling")
	draw_string(face,Vector2(93,51),title,HORIZONTAL_ALIGNMENT_LEFT,-1,22,CLOUD)
	Icons.coin(self,Vector2(103,70),9)
	draw_string(face,Vector2(119,77),Economy.money(factory.account.cash),HORIZONTAL_ALIGNMENT_LEFT,-1,18,HONEY)
	var market: bool = factory.zone==factory.MARKET
	for id in LABELS:
		if id=="view" and market:
			continue
		var c: Vector2 = centers[id]
		var label: String = LABELS[id]
		if market and id=="travel":
			label = "Map"
		var active: bool = id=="view" and factory.home.building
		_board(Rect2(c-Vector2(39,35),Vector2(78,70)),HONEY if active else INK,RIM,19,2)
		if active:
			label = "Done"
			_line(c-Vector2(0,9),[Vector2(-12,0),Vector2(-3,9),Vector2(12,-9)],INK,5)
		else:
			Icons.nav(self,c-Vector2(0,9),"astro" if id=="pilot" and factory.account.astronaut else id)
		_text(c+Vector2(0,18),label,15,INK if active else CLOUD)
	var reset: Vector2 = centers.reset
	_round(reset,25,INK,RIM)
	draw_arc(reset,10,-PI*0.70,PI*0.97,30,CLOUD,2.8,true)
	_line(reset,[Vector2(-1,-15),Vector2(-9,-9),Vector2(1,-5)],CLOUD,2.8)
	var audio: Vector2 = centers.sound
	_round(audio,25,INK,RIM)
	Icons._poly(self,audio,1,[-11,-4,-6,-4,0,-11,0,11,-6,4,-11,4],"fff6e2")
	if sound_on:
		for rad in [6,11]:
			draw_arc(audio,rad,-0.87,0.87,14,CLOUD,2.4,true)
	else:
		for d in [-1,1]:
			draw_line(audio+Vector2(4,4*d),audio+Vector2(12,-4*d),CLOUD,2.4,true)

func _round(c: Vector2,r: float,fill: Color,edge: Color) -> void:
	draw_circle(c+Vector2(0,4),r,Color("11192c60"),true,-1,true)
	draw_circle(c,r,fill,true,-1,true)
	draw_circle(c,r-1,edge,false,2,true)
	draw_arc(c,r-4,3.96,5.43,32,Color("ffffff35"),2.0,true)

func _movement() -> void:
	var base: Vector2 = centers.stick
	_round(base,82,Color("122d3e46"),Color("fffff0ad"))
	for i in range(4):
		var axis := Vector2.UP.rotated(i*PI*0.5)
		var side := axis.orthogonal()
		_line(base,[axis*59-side*8,axis*66,axis*59+side*8],CLOUD,3.5)
	var knob := base+stick*57
	_round(knob,32,Color("fff9eadd"),CLOUD)
	draw_circle(knob,25,Color("3c687639"),false,2,true)
	var jump_at: Vector2 = centers.jump
	_round(jump_at,56,CLOUD if flash>0 else HONEY,CLOUD)
	var a := jump_at-Vector2(0,9)
	_line(a,[Vector2(-16,1),Vector2(0,-15),Vector2(16,1)],INK,5)
	draw_line(a+Vector2(0,-13),a+Vector2(0,11),INK,5,true)
	draw_line(a+Vector2(-15,15),a+Vector2(15,15),INK,3,true)
	_text(jump_at+Vector2(0,24),"Jump",18,INK)
	for key in ["run","duck"]:
		var c: Vector2 = centers[key]
		var on := running() if key=="run" else ducking()
		var col := INK if on else CLOUD
		_round(c,39,JADE if on else Color("16273bb8"),RIM)
		for d in [-1,1]:
			if key=="run":
				_line(c+Vector2(d*6,-7),[Vector2(-5,-10),Vector2(5,0),Vector2(-5,10)],col,4)
			else:
				_line(c+Vector2(0,-7+d*5),[Vector2(-10,-4),Vector2(0,3),Vector2(10,-4)],col,3.4)
		_text(c+Vector2(0,15),"Run" if key=="run" else "Crouch",14,col)

func _hint(words: String,pos: Vector2,ink := CLOUD) -> void:
	var w := face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+34
	_board(Rect2(pos-Vector2(w/2,17),Vector2(w,34)),INK,Color("ffffff54"),16,1)
	_text(pos,words,17,ink)

func _draw() -> void:
	if not player or not factory or not panels.pack:
		return
	if factory.transit>=0:
		_crossing()
		return
	if locker.active:
		locker.draw_panel()
		return
	if guide_open or bag_open:
		panels.draw(guide_open)
		return
	if factory.home.building:
		_edges()
	var work = factory.gathering
	if not factory.home.building and work.timer_text!="" and not player.camera.is_position_behind(work.timer_point):
		var at: Vector2 = player.camera.unproject_position(work.timer_point)
		if at.x>100 and at.x<size.x-160 and at.y>218 and at.y<size.y-162:
			var w := face.get_string_size(work.timer_text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+24
			_plate(at,w,33,DARK)
			_text(at,work.timer_text,16,MINT)
	_draw_pops(player.camera)
	var title: String = Gate.NAMES[factory.zone]
	if factory.zone==factory.MARKET:
		var foot: Vector3 = factory.village.to_local(player.position)
		if foot.x>10 and foot.x<24 and absf(foot.z)<=5.5:
			title = "Sunrise Quarry"
		elif foot.x< -12 and foot.z>3:
			title = "Bloom Orchard"
	_navigation(title)
	_movement()
	if show_hitbox:
		_plate(Vector2(149,142),230,45,DARK)
		_text(Vector2(149,142),"%s   %.2f m"%[player.state,player.capsule.height],17)
	if factory.zone==factory.HOME:
		_hotbar()
	_action_button()
	if toast_time>0:
		_hint(toast,Vector2(size.x*0.5,120),HONEY)

func _edges() -> void:
	# Keep the next bridge square visible even when the pilot stands in
	# front of it. World taps use the same projected point.
	var home = factory.home
	for cell in home.grid.edges:
		var at: Vector3 = home.to_global(Vector3(cell))
		if at.distance_to(player.position)>home.REACH or player.camera.is_position_behind(at):
			continue
		var p: Vector2 = player.camera.unproject_position(at)
		if p.y<110 or p.y>size.y-149 or p.x<20 or p.x>size.x-20:
			continue
		draw_circle(p,11,Color("103442db"),true,-1,true)
		draw_line(p-Vector2(6,0),p+Vector2(6,0),MINT,2.5,true)
		draw_line(p-Vector2(0,6),p+Vector2(0,6),MINT,2.5,true)

func _crossing() -> void:
	# A coloured iris covers the camera cut, then opens onto the exit.
	var t: float = factory.transit
	var k := smoothstep(0.0,0.43,minf(t,1.0-t))
	var c := size*0.5
	var r := c.length()*k
	var tint := Color(Gate.COLORS[factory.destination])
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b1737",k*0.84))
	draw_circle(c,r+12,Color(tint,k),true,-1,true)
	draw_circle(c,r,Color("10243d"),true,-1,true)
	for i in range(24):
		var a := i*TAU/24+5.4*t
		var radius := r*(0.34+0.64*fposmod(0.71*i+t*2.3,1.0))
		draw_arc(c,radius,a,a+0.44,18,Color(tint,k*(0.24+0.15*(i%4))),3+i%5,true)
	if k>0.55:
		_text(c,Gate.NAMES[factory.destination],33,Color(ICE,(k-0.55)/0.45))

func _action_button() -> void:
	var work = factory.gathering
	var c: Vector2 = centers.strike
	var action: String = work.action
	var icon: String = {"Craft":"plans","Harvest":work.kind,"Chop":"axe","Mine":"pick","Trade":"seed","Talk":"hand"}.get(action,"hand")
	if factory.zone==factory.MARKET:
		if action=="":
			return
		if action=="Trade" or action=="Talk":
			var market = factory.village
			var label := ""
			var stall: String = market.vendor()
			if action=="Trade" and stall!="":
				label = market.SHOPS[stall].title
			elif action=="Talk" and market.friend>=0:
				label = market.ROUTES[market.friend][0]
			else:
				return
			_plate(c-Vector2(17,86),175,32,DARK)
			_text(c-Vector2(17,86),label,15,GOLD)
	if factory.home.building:
		icon = factory.account.bag.selected
		action = "Break" if icon=="remove" else ("Plant" if icon in Pack.Layout.GROW or icon in Pack.Layout.SAPLINGS else "Place")
		draw_circle(aim(),7,DARK,false,4,true)
		draw_circle(aim(),7,MINT if factory.home.border.visible else ICE,false,2,true)
		draw_circle(aim(),2,ICE,true,-1,true)
	_round(c,53,INK,JADE)
	draw_circle(c,47,Color("6becb749"),false,1.5,true)
	if work.progress>0:
		draw_arc(c,51,-PI/2,TAU*work.progress-PI/2,48,GOLD,7,true)
	Icons.item(self,c-Vector2(0,10),20,icon)
	_text(c+Vector2(0,21),action,17,JADE)
	if action in ["Chop","Mine"]:
		var desc: String = "Hold   •   "+factory.account.bag.title(work.kind)
		if work.progress>0:
			desc = "%d%%"%roundi(work.progress*100)
		_plate(c-Vector2(10,85),183,33,DARK)
		_text(c-Vector2(10,85),desc,15,GOLD)

func _hotbar() -> void:
	var pack = factory.account.bag
	var home = factory.home
	var selected: String = pack.selected
	var desc := "Chop the cedar, then craft at the table" if not pack.amount("pick") else "Build a bridge with planks or grass"
	if home.building:
		desc = pack.title(selected)+"   •   Tap a square or drag to look"
		if selected=="remove":
			desc = "Break   •   Tap a block to collect it"
		elif selected in Pack.Layout.GROW or selected in Pack.Layout.SAPLINGS:
			desc = pack.title(selected)+"   •   Tap empty grass"
		elif selected in Pack.BLOCKS:
			desc = pack.title(selected)+"   •   Tap + to extend the edge"
		if selected!="remove" and pack.amount(selected)==0:
			desc = "Out of "+pack.title(selected)+"   •   Open Inventory"
	elif factory.gathering.action=="Mine" and pack.amount("pick")==0:
		desc = "Use one log to craft a pick at the blueprint table"
	elif factory.gathering.action=="Craft":
		desc = pack.STATIONS[pack.tier-1]+"   •   Craft or upgrade"
	elif factory.gathering.focus!=factory.gathering.NONE:
		desc = "Harvest   •   "+pack.title(factory.gathering.kind) if factory.gathering.action=="Harvest" else "Hold "+factory.gathering.action+" or E"
	elif player.position.z< -8:
		desc = "Walk through the gold portal to Kite Island"
	if toast_time<=0 or home.building:
		_hint(desc,Vector2(size.x*0.5,size.y-125))
	var w: float = 12+64*pack.bar.size()
	_board(Rect2((size.x-w)*0.5,size.y-98,w,80),INK,RIM,22,2)
	for i in range(pack.bar.size()):
		var id: String = pack.bar[i]
		var slot := bar_rect(i)
		var on := selected==id
		var count: int = pack.amount(id)
		_board(slot,Color("336762") if on else SEA,HONEY if on else Color("ffffff27"),14,3 if on else 1)
		var c := slot.get_center()
		Icons.item(self,c-Vector2(0,4),18,id)
		_text(slot.position+Vector2(10,11),str(i+1),11,HONEY if on else Color("acc6ce"))
		var n: String = str(count) if id not in ["axe","pick"] else ("Axe" if id=="axe" else "Pick")
		_text(c+Vector2(0,19),n,14,HONEY if on else CLOUD)

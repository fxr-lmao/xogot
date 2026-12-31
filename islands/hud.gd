extends "res://interface/controls.gd"

const Icons = preload("res://islands/icons.gd")
const Gate = preload("res://islands/gate.gd")
const Pack = preload("res://islands/inventory.gd")
var panels := preload("res://islands/panels.gd").new()
var guide_open := false
var bar_choice := ""
var paint_id := FREE
var paint_point := Vector2.ZERO
var place_request := false
var key_held := false
var paused := false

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
			if id!="pick" and factory.account.bag.amount(id)>0:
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
				panels.page = "Items"
			else:
				locker.toggle()
				if not locker.active and factory.dirty:
					factory._save()
		"view":
			if factory.zone==factory.HOME:
				bar_choice = "hand" if factory.home.building else "turf"
			else:
				open_trade()
		"strike":
			strike_tap = true
		_:
			super._activate(action)

func _input(event: InputEvent) -> void:
	if not factory or factory.transit>=0 or paused:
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
					bar_choice = "hand"
					return
	super._input(event)

func bar_rect(i: int) -> Rect2:
	return Rect2(Vector2(size.x*0.5-279+i*62,size.y-96),Vector2(58,71))

func aim() -> Vector2:
	return size*Vector2(0.5,0.51)

func _press(id: int,point: Vector2) -> void:
	if bag_open or guide_open:
		panels.press(point,guide_open)
		return
	if locker.active:
		locker.press(id,point)
		return
	if absf(point.y-56)<32:
		for button in ["travel","bag","pilot"]:
			if absf(point.x-centers[button].x)<={"travel":70,"bag":86,"pilot":62}[button]:
				_activate(button)
				return
	if factory.zone==factory.HOME:
		for i in range(factory.account.bag.bar.size()):
			if bar_rect(i).has_point(point):
				bar_choice = factory.account.bag.bar[i]
				return
	if point.distance_to(centers.strike)<=66 and (factory.zone==factory.HOME or factory.gathering.action!=""):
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
	if factory.zone==factory.MARKET and absf(point.x-centers.view.x)<=64 and absf(point.y-centers.view.y)<30:
		return false
	return super._button_press(point)

func _view_button() -> void:
	if factory.zone==factory.MARKET:
		return
	var label := "Done" if factory.home.building else "Build"
	_plate(centers.view,125,54,GOLD)
	_text(centers.view,label,19,DARK)

func _travel_buttons() -> void:
	var c: Vector2 = centers.travel
	_plate(c,134,54,MINT)
	draw_circle(c-Vector2(40,0),13,DARK,false,2,true)
	_text(c-Vector2(40,0),"?",18,DARK)
	_text(c+Vector2(15,0),"Map" if factory.zone==factory.MARKET else "Guide",18,DARK)
	c = centers.bag
	_plate(c,164,54,DARK)
	for i in range(4):
		draw_rect(Rect2(c+Vector2(-64+11*(i%2),-10+11*floori(i/2.0)),Vector2(8,8)),GOLD if i==0 else ICE)
	_text(c+Vector2(14,0),"Inventory",18)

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
	_board(Rect2(24,25,264,74),DARK,Color("ffffff44"),19,1)
	var title: String = Gate.NAMES[factory.zone]
	if factory.zone==factory.MARKET:
		var foot: Vector3 = factory.village.to_local(player.position)
		if foot.x>10 and foot.x<24 and absf(foot.z)<=5.5:
			title = "Sunrise Quarry"
		elif foot.x< -12 and foot.z>3:
			title = "Bloom Orchard"
	_text(Vector2(156,47),title,17,MINT)
	_text(Vector2(156,76),Economy.money(factory.account.cash),21,GOLD)
	_toolbar()
	_mine_tools()
	_stick()
	_actions()
	if show_hitbox:
		_plate(Vector2(149,142),230,45,DARK)
		_text(Vector2(149,142),"%s   %.2f m"%[player.state,player.capsule.height],17)
	if factory.zone==factory.HOME:
		_hotbar()
	_action_button()
	if toast_time>0:
		var w := face.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+42
		_plate(Vector2(size.x*0.5,188),w,43,DARK)
		_text(Vector2(size.x*0.5,188),toast,18,ICE)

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
	var icon: String = {"Harvest":work.kind,"Chop":"log","Mine":"pick","Trade":"seed","Talk":"hand"}.get(action,"hand")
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
	_button(c,59,DARK)
	draw_arc(c,56,0,TAU,48,MINT if work.progress==0 else EDGE,3,true)
	if work.progress>0:
		draw_arc(c,56,-PI/2,TAU*work.progress-PI/2,48,GOLD,7,true)
	Icons.item(self,c-Vector2(0,11),23,icon)
	_text(c+Vector2(0,25),action.to_upper(),15,MINT)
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
	var desc := "Follow the path and bridge to the portal"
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
	elif factory.gathering.focus!=factory.gathering.NONE:
		desc = "Harvest   •   "+pack.title(factory.gathering.kind) if factory.gathering.action=="Harvest" else "Hold "+factory.gathering.action+" or E"
	elif player.position.z< -8:
		desc = "Walk through the gold portal to Kite Island"
	var label := Vector2(size.x*0.5,size.y-125)
	_plate(label,face.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32,36,DARK)
	_text(label,desc,16,ICE)
	for i in range(factory.account.bag.bar.size()):
		var id: String = factory.account.bag.bar[i]
		var slot := bar_rect(i)
		var on := selected==id
		_board(slot,Color("215769") if on else DARK,MINT if on else Color("ffffff47"),12,3 if on else 1)
		Icons.item(self,slot.get_center()+Vector2(0,-5),18,id)
		_text(slot.position+Vector2(10,12),str(i+1),11,Color("add0db"))
		var n := str(pack.amount(id)) if id not in ["hand","remove"] else ("Hand" if id=="hand" else "Break")
		_text(slot.get_center()+Vector2(0,22),n,14,GOLD if n!="0" else EDGE)

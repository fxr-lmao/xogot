extends "res://interface/controls.gd"

const Icons = preload("res://islands/icons.gd")
const Gate = preload("res://islands/gate.gd")
const Pack = preload("res://islands/inventory.gd")
var panels := preload("res://islands/panels.gd").new()
var map_open := false
var destination := -1
var bar_choice := ""
var paint_id := FREE
var paint_point := Vector2.ZERO
var place_request := false

func modal() -> bool:
	return map_open or super.modal()

func clear_input(keep_modes := false) -> void:
	super.clear_input(keep_modes)
	destination = -1
	paint_id = FREE
	place_request = false
	bar_choice = ""

func close_panels() -> void:
	bag_open = false
	map_open = false
	boss_open = false
	toast_time = 0
	clear_input(true)

func open_trade() -> void:
	var pos: Vector3 = factory.village.to_local(player.position)
	_activate("bag")
	panels.page = "Orders" if absf(pos.x)<2.55 else "Items"
	panels.item = "seed" if pos.x<0 else "wheat"

func _activate(action: String) -> void:
	if action=="travel":
		if factory.arena.active:
			# Travel is also a way to quit a fight. Confirm by picking a destination.
			factory.arena.cancel_swing()
		factory.mine.cancel()
		clear_input(true)
		overview = false
		map_open = not map_open
		toast_time = 0
	elif action=="view" and factory.zone==factory.HOME:
		bar_choice = "hand" if factory.home.building else "turf"
	elif action=="view" and factory.zone==factory.MARKET:
		open_trade()
	elif action=="strike" and factory.zone in [factory.HOME,factory.MARKET]:
		strike_tap = true
	else:
		if action=="bag" and not bag_open:
			panels.page = "Freight" if factory.account.bag.full() else "Items"
		super._activate(action)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and factory:
		var num: int = event.keycode-KEY_1
		if map_open:
			if event.keycode in [KEY_ESCAPE,KEY_T]:
				close_panels()
			elif num>=0 and num<4:
				destination = num
			return
		if event.keycode==KEY_I and (not modal() or bag_open):
			_activate("bag")
			return
		if not modal() and factory.zone==factory.HOME:
			if num>=0 and num<Pack.BAR.size():
				bar_choice = Pack.BAR[num]
				return
			if event.keycode==KEY_ESCAPE and factory.home.building:
				bar_choice = "hand"
				return
	super._input(event)

func bar_rect(i: int) -> Rect2:
	return Rect2(Vector2(size.x*0.5-264+i*66,size.y-96),Vector2(62,71))

func _press(id: int,point: Vector2) -> void:
	if not factory:
		return
	if bag_open or map_open:
		panels.press(point,map_open)
		return
	if not modal() and factory.zone in [factory.HOME,factory.MARKET]:
		var home: bool = factory.zone==factory.HOME
		if home:
			for i in range(Pack.BAR.size()):
				if bar_rect(i).has_point(point):
					bar_choice = Pack.BAR[i]
					return
		if home and factory.home.building:
			# Leave the joystick and movement buttons free for other fingers.
			if point.y>105 and point.distance_to(centers.stick)>105 and point.distance_to(centers.jump)>73 and point.distance_to(centers.run)>56 and point.distance_to(centers.duck)>56:
				if paint_id==FREE and not place_request:
					paint_id = id
					paint_point = point
				return
		elif point.distance_to(centers.strike)<=66:
			_activate("strike")
			return
	super._press(id,point)

func _drag(id: int,point: Vector2,delta: Vector2) -> void:
	if id==paint_id:
		paint_point = point
	elif id!=view_id or not factory.home.building:
		super._drag(id,point,delta)

func _release(id: int,point: Vector2,cancelled: bool) -> void:
	if id==paint_id:
		paint_id = FREE
		paint_point = point
		place_request = not cancelled and point.y>105 and point.y<size.y-102 and not modal()
	else:
		super._release(id,point,cancelled)

func _view_button() -> void:
	if factory.zone in [factory.HOME,factory.MARKET]:
		var label := "Trade" if factory.zone==factory.MARKET else ("Done" if factory.home.building else "Build")
		_plate(centers.view,125,54,GOLD)
		_text(centers.view,label,19,DARK)
	else:
		super._view_button()

func _travel_buttons() -> void:
	var c: Vector2 = centers.travel
	_plate(c,134,54,MINT)
	draw_circle(c-Vector2(42,0),12,DARK,false,3,true)
	draw_arc(c-Vector2(42,0),7,time,time+4.9,24,DARK,2,true)
	_text(c+Vector2(13,0),"Portals",18,DARK)
	c = centers.bag
	_plate(c,164,54,DARK)
	for i in range(4):
		draw_rect(Rect2(c+Vector2(-64+11*(i%2),-10+11*floori(i/2.0)),Vector2(8,8)),GOLD if i==0 else ICE)
	_text(c+Vector2(14,0),"Inventory",18)

func _draw_bag() -> void:
	panels.draw(false)

func _draw() -> void:
	if not player or not factory or not panels.pack:
		return
	if map_open:
		panels.draw(true)
		return
	if factory.zone in [factory.AIRFIELD,factory.HOLLOW]:
		super._draw()
		return
	if locker.active:
		locker.draw_panel()
		return
	if bag_open:
		_draw_bag()
		return
	_draw_pops(get_viewport().get_camera_3d())
	_board(Rect2(24,25,264,74),DARK,Color("ffffff44"),19,1)
	_text(Vector2(156,47),Gate.NAMES[factory.zone],17,MINT)
	_text(Vector2(156,76),Economy.money(factory.account.cash),21,GOLD)
	_toolbar()
	_mine_tools()
	_stick()
	_actions()
	if show_hitbox:
		_plate(Vector2(149,142),230,45,DARK)
		_text(Vector2(149,142),"%s   %.2f m"%[player.state,player.capsule.height],17)
	elif not factory.home.building:
		_freight_status()
	if factory.zone==factory.HOME:
		_hotbar()
		if not factory.home.building:
			_gather_button(factory.home.action)
	else:
		_gather_button("Trade")
	var message_text := toast if toast_time>0 else ""
	if factory.home.building and factory.home.cursor!=factory.home.NONE:
		message_text = factory.home.problem(factory.home.cursor,factory.account.bag.selected)
	if not message_text.is_empty():
		var w := face.get_string_size(message_text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+42
		_plate(Vector2(size.x*0.5,139),w,43,DARK)
		_text(Vector2(size.x*0.5,139),message_text,18,ICE)

func _gather_button(action: String) -> void:
	var c: Vector2 = centers.strike
	_button(c,59,DARK)
	draw_arc(c,56,0,TAU,48,EDGE if action=="" else MINT,3,true)
	var icon: String = {"Harvest":"wheat","Break":"stone","Chop":"log","Trade":"seed"}.get(action,"hand")
	Icons.item(self,c-Vector2(0,11),23,icon)
	_text(c+Vector2(0,25),action.to_upper() if action!="" else "GATHER",15,MINT if action!="" else ICE)

func _hotbar() -> void:
	var pack = factory.account.bag
	var home = factory.home
	var selected: String = pack.selected if home.building else "hand"
	var desc := "Tap a slot to build or plant"
	if home.building:
		desc = pack.title(selected)+"   •   Tap a square"
		if selected=="remove":
			desc = "Reclaim   •   Tap a placed piece"
		elif selected=="seed":
			desc = "Plant   •   Tap empty grass"
		elif selected in Pack.BLOCKS:
			desc = pack.title(selected)+"   •   Tap + to extend the edge"
		if selected!="remove" and pack.amount(selected)==0:
			desc = "Out of "+pack.title(selected)+"   •   Open Inventory"
	elif home.focus!=home.NONE:
		desc = home.action+"   •   Tap the right button or press E"
	elif not pack.crops.is_empty():
		var earliest: float = pack.crops.values().min()
		if earliest>0:
			desc = "Next wheat in %ds   •   Select seeds to plant"%ceili(earliest)
	var label := Vector2(size.x*0.5,size.y-125)
	_plate(label,face.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32,36,DARK)
	_text(label,desc,16,ICE)
	for i in range(Pack.BAR.size()):
		var id: String = Pack.BAR[i]
		var slot := bar_rect(i)
		var on := selected==id
		_board(slot,Color("215769") if on else DARK,MINT if on else Color("ffffff47"),12,3 if on else 1)
		Icons.item(self,slot.get_center()+Vector2(0,-5),18,id)
		_text(slot.position+Vector2(10,12),str(i+1),11,Color("add0db"))
		var n := str(pack.amount(id)) if id not in ["hand","remove"] else ("Hand" if id=="hand" else "Remove")
		_text(slot.get_center()+Vector2(0,22),n,14,GOLD if n!="0" else EDGE)

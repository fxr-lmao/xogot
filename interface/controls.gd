extends Control
# Touch IDs are tracked independently. The joystick, orbit camera and action
# buttons can all stay down at once. A mouse can use the same interface.
const DARK := Color("10283fe8")
const FAINT := Color("112d47ab")
const GLASS := Color("112d4773")
const ICE := Color("fffef4")
const MINT := Color("4af3d0")
const GOLD := Color("ffca46")
const EDGE := Color("ffffff70")
const FREE := -99
var player
const Economy = preload("res://tycoon/economy.gd")
const Kit = preload("res://mining/inventory.gd")
var bag_open := false
var boss_open := false
var boss_request := -1
@onready var locker := preload("res://interface/locker.gd").new()
var strike_id := FREE
var strike_tap := false
var travel_requested := false
var factory
var overview := false
var sound_on := true
var cash_flash := 0.0
var time := 0.0
var pops := []
var joystick_home := Vector2.ZERO
var jump := false
var run_toggle := false
var crouch_toggle := false
var show_hitbox := false
var respawn := false
var look := Vector2.ZERO
var stick := Vector2.ZERO
var stick_id := FREE
var view_id := FREE
var centers := {}
var flash := 0.0
var toast := ""
var toast_time := 0.0
var face := FontVariation.new()
var plates := {}

func _ready() -> void:
	add_child(locker)
	face.base_font = ThemeDB.fallback_font
	face.variation_embolden = 0.72
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	centers = {
		"stick": Vector2(143,size.y-145), "jump":size-Vector2(106,145),
		"run":size-Vector2(206,241), "duck":size-Vector2(227,93),
		"reset":Vector2(size.x-57,56), "hit":Vector2(size.x-128,56),
		"travel":Vector2(370,56), "bag":Vector2(533,56),
		"strike":size-Vector2(85,302),
		"view":Vector2(size.x-303,56), "sound":Vector2(size.x-199,56),
		"pilot":Vector2(690,56)
	}
	joystick_home = centers.stick
	clear_input()
	queue_redraw()

func modal() -> bool:
	return bag_open or locker.active or boss_open or (factory and factory.arena.active and factory.arena.paused)

func clear_input(keep_modes := false) -> void:
	locker.finger = FREE
	travel_requested = false
	boss_request = -1
	strike_id = FREE
	strike_tap = false
	stick_id = FREE
	view_id = FREE
	stick = Vector2.ZERO
	look = Vector2.ZERO
	jump = false
	respawn = false
	if not keep_modes:
		crouch_toggle = false
		run_toggle = false
	centers.stick = joystick_home

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		clear_input()
		_focus_changed(false)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		_focus_changed(true)

func _focus_changed(focused: bool) -> void:
	if factory and factory.mine.pilot:
		factory.arena.paused = not focused
		if not focused:
			factory.mine.cancel()
			factory.arena.cancel_swing()

func movement() -> Vector2:
	if modal():
		return Vector2.ZERO
	var keyboard := Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var axis := stick
	if axis.length() < 0.12:
		axis = Vector2.ZERO
	else:
		axis = axis.normalized() * (axis.length()-0.12)/0.88
	return (keyboard+axis).limit_length(1.0)

func running() -> bool:
	return run_toggle or Input.is_key_pressed(KEY_SHIFT)

func ducking() -> bool:
	return crouch_toggle or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index,event.position)
		else:
			_release(event.index,event.position,event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index,event.position,event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(-1,event.position)
		else:
			_release(-1,event.position,false)
	elif event is InputEventMouseMotion:
		_drag(-1,event.position,event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if boss_open:
			match event.keycode:
				KEY_V,KEY_ESCAPE: _activate("view")
				KEY_1: boss_request = 0
				KEY_2: boss_request = 1
			return
		if locker.active:
			if event.keycode in [KEY_P,KEY_ESCAPE]:
				_activate("pilot")
			return
		if bag_open:
			if event.keycode in [KEY_B,KEY_ESCAPE]:
				_activate("bag")
			return
		match event.keycode:
			KEY_B: _activate("bag")
			KEY_P: _activate("pilot")
			KEY_F: factory.confirm_purchase()
			KEY_T: _activate("travel")
			KEY_E: _activate("strike")
			KEY_SPACE: _activate("jump")
			KEY_H: _activate("hit")
			KEY_R: _activate("reset")
			KEY_V: _activate("view")
			KEY_M: _activate("sound")

func _press(id: int, point: Vector2) -> void:
	if not factory:
		return
	if boss_open:
		var cards := _boss_cards()
		if cards.close.has_point(point) or not cards.panel.has_point(point):
			_activate("view")
		else:
			for i in range(2):
				if cards[i].has_point(point) and i<=factory.account.bosses:
					boss_request = i
		return
	if locker.active:
		locker.press(id,point)
		return
	if bag_open:
		var buttons := _bag_regions()
		for action in buttons:
			if buttons[action].has_point(point):
				if action=="close":
					_activate("bag")
				else:
					factory.bag_action(action)
				return
		if not _bag_rect().has_point(point):
			_activate("bag")
		return
	if absf(point.y-56)<32:
		if absf(point.x-centers.pilot.x)<=62:
			_activate("pilot")
			return
		if absf(point.x-centers.travel.x)<=70:
			_activate("travel")
			return
		if absf(point.x-centers.bag.x)<=86:
			_activate("bag")
			return
	if not factory.arena.active and not overview and not show_hitbox and Rect2(25,133,244,48).has_point(point):
		var truck = factory.account.truck
		if truck.size()>0 or truck.state!=truck.LOADING:
			_activate("bag")
			return
	if not factory.mine.active and _purchase_rect().has_point(point):
		var pad = factory.standing_pad()
		if pad and pad.affordable and toast_time<=0:
			factory.confirm_purchase()
			return
	if factory.mine.active and not factory.arena.active and factory.account.bag.full() and toast_time<=0 and _full_rect().has_point(point):
		_activate("bag")
		return
	if factory.mine.active and point.distance_to(centers.strike)<=66:
		if strike_id==FREE:
			strike_id = id
			_activate("strike")
		return
	_movement_press(id,point,not factory.arena.active)

func _movement_press(id: int,point: Vector2,allow_look: bool) -> void:
	if _button_press(point):
		return
	# First touch anchors the stick without moving. Pull beyond the ring
	# to slide the anchor, then reverse direction without a long dead zone.
	if stick_id==FREE and point.x<size.x*0.47 and point.y>size.y*0.26:
		stick_id = id
		centers.stick = point
		stick = Vector2.ZERO
	elif view_id==FREE and allow_look:
		view_id = id

func _button_press(point: Vector2) -> bool:
	for action in ["jump","run","duck","hit","sound","view","reset"]:
		if overview and action in ["jump","run","duck"]:
			continue
		var offset: Vector2 = point-centers[action]
		if action=="view":
			if absf(offset.x)<=64 and absf(offset.y)<30:
				_activate(action)
				return true
		elif offset.length() <= (73 if action=="jump" else (34 if action in ["reset","sound","hit"] else 56)):
			_activate(action)
			return true
	return false

func _drag(id: int, point: Vector2, delta: Vector2) -> void:
	if locker.active:
		locker.drag(id,delta.x)
		return
	if id==stick_id:
		var axis: Vector2 = (point-centers.stick).limit_length(69.0)
		centers.stick = point-axis
		stick = axis/69.0
	elif id==view_id:
		look += delta

func _release(id: int, _point: Vector2, _cancelled: bool) -> void:
	if id==locker.finger:
		locker.finger = FREE
	elif id==strike_id:
		strike_id = FREE
		if _cancelled:
			strike_tap = false
	elif id==stick_id:
		stick_id = FREE
		stick = Vector2.ZERO
		centers.stick = joystick_home
	elif id==view_id:
		view_id = FREE

func _activate(action: String) -> void:
	match action:
		"jump":
			jump = true
			flash = 0.16
		"run":
			run_toggle = not run_toggle
			crouch_toggle = false
		"duck":
			crouch_toggle = not crouch_toggle
			run_toggle = false
		"hit": show_hitbox = not show_hitbox
		"reset": respawn = true
		"view":
			if factory.arena.active:
				respawn = true
			elif factory.mine.active:
				clear_input(true)
				factory.mine.cancel()
				boss_open = not boss_open
			else:
				overview = not overview
		"strike":
			if factory.mine.active:
				strike_tap = true
		"travel":
			travel_requested = true
		"bag","pilot":
			toast_time = 0.0
			overview = false
			clear_input(true)
			factory.mine.cancel()
			factory.arena.cancel_swing()
			if action=="bag":
				bag_open = not bag_open
			else:
				locker.toggle()
				if not locker.active and factory.dirty:
					factory._save()
		"sound": sound_on = not sound_on

func delivery_popup(point: Vector3, amount: int) -> void:
	# High-speed crystals can arrive a fraction of a second apart. Share
	# one receipt for a short batch instead of stacking identical labels.
	if modal():
		return
	for existing in pops:
		if existing.has("total"):
			if existing.life>0.29:
				existing.total += amount
				existing.label = "+"+Economy.money(existing.total)
				return
			pops.erase(existing)
			break
	pops.append({"at":point,"label":"+"+Economy.money(amount),"color":Color("51ffac"),"life":0.88,"total":amount})

func popup(pos: Vector3, value: String, hue: Color) -> void:
	for existing in pops:
		existing.life = minf(existing.life,0.27)
	pops.append({"at":pos,"label":value,"color":hue,"life":0.88})

func message(value: String, duration := 1.5) -> void:
	toast = value
	toast_time = duration

func _process(dt: float) -> void:
	time += dt
	cash_flash = maxf(0,cash_flash-3.55*dt)
	for i in range(pops.size()-1,-1,-1):
		pops[i].life -= dt
		if pops[i].life<=0:
			pops.remove_at(i)
	flash = maxf(0,flash-dt)
	toast_time = maxf(0,toast_time-dt)
	queue_redraw()

func _plate(center: Vector2, w: float, h: float, fill: Color) -> void:
	var key := Vector2i(int(h),int(w))
	if not plates.has(key):
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(int(h*0.5))
		style.corner_detail = 12
		plates[key] = style
	var plate: StyleBoxFlat = plates[key]
	plate.bg_color = fill
	var extent := Vector2(w,h)
	draw_style_box(plate, Rect2(center-extent*0.5,extent))

func _text(center: Vector2, value: String, px: int, color: Color = ICE) -> void:
	var baseline := (face.get_ascent(px) - face.get_descent(px))*0.5
	var w := face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(face,(center+Vector2(-w*0.5,baseline)).round(),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _star(center: Vector2, r: float) -> void:
	var polygon := PackedVector2Array()
	for i in range(10):
		polygon.append(center+Vector2.UP.rotated(i*PI/5)*r*(1.0 if i%2==0 else 0.51))
	draw_colored_polygon(polygon,GOLD)
	draw_polyline(PackedVector2Array([polygon[8],polygon[9],polygon[0]]),Color("fffbb0"),2.4,true)

func _line(c: Vector2, points: Array, color: Color, width := 4.0) -> void:
	var path := PackedVector2Array()
	for p in points:
		path.append(c + p)
	draw_polyline(path,color,width,true)

func _button(c: Vector2, radius: float, fill: Color) -> void:
	draw_circle(c+Vector2(0,3),radius,Color("10243947"),true,-1,true)
	draw_circle(c,radius,fill,true,-1,true)
	draw_circle(c,radius-1.5,EDGE,false,2,true)

func _board(rect: Rect2, fill: Color, edge: Color, radius := 14, stroke := 2) -> void:
	var key := str(radius)+"/"+str(stroke)+"/"+fill.to_html()+edge.to_html()
	if not plates.has(key):
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(radius)
		style.corner_detail = 9
		style.bg_color = fill
		style.set_border_width_all(stroke)
		style.border_color = edge
		style.shadow_offset = Vector2(0,3)
		style.shadow_color = Color("0011264a")
		style.shadow_size = 2
		plates[key] = style
	draw_style_box(plates[key],rect)

func _tags() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var occupied: Array[Rect2] = []
	var sorted: Array = factory.pads.duplicate()
	sorted.sort_custom(func(a,b): return a.position.distance_squared_to(player.position)<b.position.distance_squared_to(player.position))
	for pad in sorted:
		if not pad.visible:
			continue
		var pos: Vector3 = pad.global_position
		if cam.is_position_behind(pos) or cam.global_position.distance_to(pos)>30:
			continue
		var base := cam.unproject_position(pos+Vector3.UP*0.35)
		if base.x<0 or base.x>size.x or base.y>size.y+32 or base.y<136:
			continue
		var falloff := clampf(12.0/cam.global_position.distance_to(pos),0.73,1.02)
		var width := 157.0*falloff
		var height := 68.0*falloff
		var center := base-Vector2(0,72*falloff+sin(time*2.8+pad.lane)*2.6)
		center.x = clampf(center.x,width*0.5+6,size.x-width*0.5-6)
		# Lift the local tag if the character steps in front of the sign.
		if not overview and absf(base.x-size.x*0.5)<width*0.5+46 and base.y>size.y*0.51:
			center.y = minf(center.y,size.y*0.372)
		if not overview:
			if center.x>size.x-324:
				center.y = minf(center.y,size.y-341)
			elif center.x<260:
				center.y = minf(center.y,size.y-282)
		var extent := Vector2(width,height)
		var box := Rect2(center-extent*0.5,extent)
		for other in occupied:
			if box.grow(5).intersects(other):
				box.position.y = other.position.y-height-8
		var truck = factory.account.truck
		var bottom := 185 if not overview and (truck.size()>0 or truck.state!=truck.LOADING) else 126
		if box.position.y<96 or (box.position.x<288 and box.position.y<bottom):
			continue
		center = box.get_center()
		occupied.append(box)
		var accent := Color("46ff9c") if pad.affordable else Color("ff6072")
		var pointer := center+Vector2(0,height*0.5)
		if base.y-pointer.y<102:
			draw_line(pointer,base-Vector2(0,4),Color(accent,0.70),2.0,true)
		draw_colored_polygon(PackedVector2Array([pointer+Vector2(-10,-1),pointer+Vector2(10,-1),pointer+Vector2(0,9)]),accent)
		_board(box,Color("0c213af7"),accent)
		var price := "FREE" if pad.offer[2]==0 else Economy.money(pad.offer[2])
		_text(center-Vector2(0,15*falloff),pad.offer[1],int(18*falloff),ICE)
		_text(center+Vector2(0,13*falloff),price,int(27*falloff),accent)
		if not pad.affordable and pad.offer[2]>0:
			var saved := clampf(float(factory.account.cash)/pad.offer[2],0,1)
			var start := center+Vector2(-width*0.37,height*0.5-5*falloff)
			draw_line(start,start+Vector2(width*0.74,0),Color("45556b"),2.4,true)
			if saved>0:
				draw_line(start,start+Vector2(width*0.74*saved,0),GOLD,2.4,true)
	_draw_pops(cam)

func _draw_pops(cam: Camera3D) -> void:
	if not cam:
		return
	for pop in pops:
		if cam.is_position_behind(pop.at):
			continue
		var point := cam.unproject_position(pop.at)-Vector2(0,(0.88-pop.life)*71)
		if point.y<115 or (point.x<300 and point.y<146):
			continue
		var label: String = pop.label
		var fade := clampf(pop.life*5,0,1)
		_plate(point,face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+24,32,Color(DARK,fade))
		_text(point,label,19,Color(pop.color,fade))

func _wallet() -> void:
	var account = factory.account
	var rect := Rect2(24,23,264,86)
	_board(rect,DARK,Color("ffffff44"),20,1)
	var coin := Vector2(59,55)
	draw_circle(coin+Vector2(0,2),19,Color("cc7612"),true,-1,true)
	draw_circle(coin,19,GOLD,true,-1,true)
	draw_circle(coin,15,Color("ffe78c"),false,2,true)
	_text(coin,"$",23,Color("754421"))
	var value := Economy.money(account.cash)
	var px := 29 if value.length()<11 else 22
	draw_string(face,Vector2(89,65),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ICE.lerp(MINT,cash_flash))
	var amount: float = account.rate()
	var per_sec := "+$%.1f/s"%amount if amount<1000 else "+$%.2fk/s"%(amount/1000)
	draw_string(face,Vector2(43,94),per_sec,HORIZONTAL_ALIGNMENT_LEFT,-1,17,MINT)
	_star(Vector2(212,88),11.5)
	_text(Vector2(247,88),"%d/8"%account.stars.size(),16)
	var count: int = account.bought.size()
	for i in range(12):
		var x := 33+i*21
		draw_rect(Rect2(x,117,17,5),Color("092338a1"))
		if i<count:
			draw_rect(Rect2(x,117,17,5),MINT)

func _purchase_rect() -> Rect2:
	return Rect2(Vector2(size.x*0.5-207,size.y-89),Vector2(414,63))

func _full_rect() -> Rect2:
	return Rect2(centers.bag-Vector2(139,-39),Vector2(278,51))

func _draw() -> void:
	if not player or not factory or centers.is_empty():
		return
	if not factory.mine.active:
		_tags()
	else:
		_draw_pops(get_viewport().get_camera_3d())
	_wallet()
	_toolbar()
	_mine_tools()
	if locker.active:
		locker.draw_panel()
		return
	if bag_open:
		_draw_bag()
		return
	if boss_open:
		_draw_bosses()
		return
	if factory.arena.active:
		_combat_hud()
	elif factory.mine.active:
		_mining_hud()
	if not overview:
		_stick()
		_actions()
	if not factory.arena.active and not overview and not show_hitbox:
		_freight_status()
	if show_hitbox:
		var status := "%s    %.2f m    %.1f m/s"%[player.state.to_upper(),player.capsule.height,player.speed]
		_plate(Vector2(167,158),284,44,DARK)
		_text(Vector2(167,158),status,18,MINT)
	var prompt := ""
	if factory.mine.active:
		prompt = ""
	elif overview:
		prompt = "Factory view   •   Move to return"
	elif not factory.account.bought.has("starter"):
		prompt = "Step on the green pad to start"
	elif factory.account.sold==0:
		prompt = "Crystals earn cash at dispatch"
	elif factory.account.bought.size()==1 and factory.account.cash>=40:
		prompt = "Dropper II is ready"
	var pad = factory.standing_pad()
	if pad and toast_time<=0:
		if pad.affordable:
			var area := _purchase_rect()
			_board(area,MINT,Color("b3ffeb"),20)
			var cost := "Free" if pad.offer[2]==0 else Economy.money(pad.offer[2])
			_text(area.get_center(),"Buy "+pad.offer[1]+"    "+cost,21,DARK)
			return
		prompt = Economy.money(pad.offer[2]-factory.account.cash)+" to go for "+pad.offer[1]
	if toast_time>0:
		prompt = toast
	if player.blocked:
		prompt = "Low ceiling"
	if not prompt.is_empty():
		var w := face.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x + 45
		var y := 148.0 if factory.mine.active else size.y-56
		_plate(Vector2(size.x*0.5,y),w,44,DARK)
		_text(Vector2(size.x*0.5,y),prompt,18)

func _freight_status() -> void:
	var truck = factory.account.truck
	if truck.size()==0 and truck.state==truck.LOADING:
		return
	var label := "Loaded   %d / %d"%[truck.size(),truck.CAPACITY[truck.tier]]
	match truck.state:
		truck.OUTBOUND: label = "To airfield   %ds"%ceili(truck.remaining)
		truck.UNLOADING: label = "Unpaid ore   %d"%truck.size()
		truck.RETURNING: label = "Returning   %ds"%ceili(truck.remaining)
	var p := Vector2(147,157)
	_plate(p,244,47,DARK)
	_truck_icon(p-Vector2(87,0),GOLD)
	_text(p+Vector2(20,0),label,17,ICE)

func _stick() -> void:
	var joystick: Vector2 = centers.stick
	draw_circle(joystick,98,GLASS,true,-1,true)
	draw_circle(joystick,96,EDGE,false,2.4,true)
	for i in range(4):
		var dir := Vector2.UP.rotated(PI*0.5*i)
		var perp := dir.orthogonal()
		_line(joystick,[dir*69+perp*9,dir*77,dir*69-perp*9],Color("ffffffc9"),3.4)
	var knob := joystick+stick*65
	draw_circle(knob+Vector2(0,5),39,GLASS,true,-1,true)
	draw_circle(knob,39,Color("f7fcf7ef"),true,-1,true)
	draw_circle(knob,32,Color("cfdfdf"),false,2,true)

func _toolbar() -> void:
	var c: Vector2 = centers.reset
	_button(c,27,DARK)
	draw_arc(c,11,-PI*0.70,PI*0.97,30,ICE,2.9,true)
	_line(c,[Vector2(-1,-16),Vector2(-9,-9),Vector2(1,-5)],ICE,2.9)
	c = centers.hit
	var col := DARK if show_hitbox else ICE
	_button(c,27,MINT if show_hitbox else DARK)
	var a := c
	draw_arc(a-Vector2(0,5),6.5,PI,TAU,18,col,2.3,true)
	draw_arc(a+Vector2(0,5),6.5,0,PI,18,col,2.3,true)
	for side in [-1,1]:
		draw_line(a+Vector2(6.5*side,-5),a+Vector2(6.5*side,5),col,2.3,true)
	_view_button()
	c = centers.sound
	_button(c,27,DARK)
	draw_colored_polygon(PackedVector2Array([c+Vector2(-12,-5),c+Vector2(-7,-5),c+Vector2(0,-12),c+Vector2(0,12),c+Vector2(-7,5),c+Vector2(-12,5)]),ICE)
	if sound_on:
		for rad in [6,11]:
			draw_arc(c,rad,-0.87,0.87,14,ICE,2.3,true)
	else:
		_line(c,[Vector2(4,-4),Vector2(12,4)],ICE,2.4)
		_line(c,[Vector2(4,4),Vector2(12,-4)],ICE,2.4)

func _view_button() -> void:
	var c: Vector2 = centers.view
	if factory.mine.active:
		_plate(c,125,53,Color("ff846a") if factory.arena.active else GOLD)
		_text(c,"Retreat" if factory.arena.active else "Bosses",18,DARK)
	else:
		var col := DARK if overview else ICE
		_plate(c,125,53,MINT if overview else DARK)
		_text(c+Vector2(13,0),"Back" if overview else "View",18,col)
		var a := c-Vector2(30,0)
		_line(a,[Vector2(-12,0),Vector2(-6,-6),Vector2(0,-8),Vector2(6,-6),Vector2(12,0),Vector2(6,6),Vector2(0,8),Vector2(-6,6),Vector2(-12,0)],col,2.2)
		draw_circle(a,3.6,col,true,-1,true)

func _actions() -> void:
	var c: Vector2 = centers.jump
	_button(c,66,ICE if flash>0 else GOLD)
	_text(c+Vector2(0,24),"JUMP",17,DARK)
	c.y -= 10
	_line(c,[Vector2(-20,0),Vector2(0,-21),Vector2(20,0)],DARK,6)
	draw_line(c-Vector2(0,19),c+Vector2(0,13),DARK,6,true)
	draw_line(c-Vector2(17,-16),c+Vector2(17,16),DARK,3.5,true)
	c = centers.run
	var col := DARK if running() else ICE
	_button(c,48,MINT if running() else FAINT)
	for x in [-13,3]:
		_line(c,[Vector2(x,-23),Vector2(x+12,-10),Vector2(x,3)],col,5)
	_text(c+Vector2(0,18),"RUN",15,col)
	c = centers.duck
	col = DARK if ducking() else ICE
	_button(c,48,MINT if ducking() else FAINT)
	draw_circle(c+Vector2(8,-23),5.6,col,true,-1,true)
	_line(c,[Vector2(18,-6),Vector2(10,-6),Vector2(4,-14),Vector2(-9,-5),Vector2(3,-3),Vector2(-4,5),Vector2(5,5)],col,4.2)
	_line(c,[Vector2(-8,-5),Vector2(-15,4),Vector2(-22,4)],col,4.2)
	_text(c+Vector2(0,20),"CROUCH",13,col)

func _gem(c: Vector2, r: float, kind: int) -> void:
	var ore: Array = Kit.ORES[kind]
	var top := c+Vector2(0.12,-1.08)*r
	var left := c+Vector2(-0.83,-0.22)*r
	var right := c+Vector2(0.83,-0.22)*r
	var foot := c+Vector2(0,1.03)*r
	var joint := c+Vector2(-0.21,-0.15)*r
	draw_colored_polygon(PackedVector2Array([left,top,right,foot]),Color(ore[5]))
	draw_colored_polygon(PackedVector2Array([left,top,joint]),Color(ore[6]))
	draw_colored_polygon(PackedVector2Array([left,joint,foot]),Color(ore[4]))
	draw_colored_polygon(PackedVector2Array([right,top,joint]),Color(ore[6]).lerp(Color(ore[5]),0.5))

func _pick(c: Vector2, r: float, tint: Color) -> void:
	draw_line(c+Vector2(-0.66,0.73)*r,c+Vector2(0.42,-0.53)*r,Color("f4ac53"),r*0.27,true)
	_line(c,[Vector2(-0.57,-0.73)*r,Vector2(-0.13,-0.78)*r,Vector2(0.35,-0.54)*r,Vector2(0.75,-0.12)*r,Vector2(0.88,0.34)*r],tint,0.23*r)
	draw_circle(c+Vector2(0.31,-0.55)*r,0.23*r,tint,true,-1,true)

func _mine_tools() -> void:
	var suit: Array = preload("res://player/suit.gd").PALETTES[factory.account.style]
	var p: Vector2 = centers.pilot
	_plate(p,119,54,DARK)
	_text(p+Vector2(16,0),"Pilot",18)
	p.x -= 30
	draw_circle(p,16,Color(suit[4]),true,-1,true)
	_plate(p+Vector2(0,2),30,16,Color("0d1d36"))
	for d in [-1,1]:
		_plate(p+Vector2(d*5,2),3.5,7,Color(suit[5]))
		draw_circle(p+Vector2(d*16,1),4,Color(suit[1]),true,-1,true)
	_plate(p+Vector2(0,14),22,5,Color(suit[3]))
	_travel_buttons()

func _travel_buttons() -> void:
	var bag = factory.account.bag
	var travel: Vector2 = centers.travel
	_plate(travel,134,54,Color("38e0cd"))
	if factory.mine.active:
		_text(travel,"Airfield",19,DARK)
	else:
		_pick(travel-Vector2(36,0),16,DARK)
		_text(travel+Vector2(12,0),"Mine",19,DARK)
	var c: Vector2 = centers.bag
	_plate(c,164,54,DARK)
	_gem(c-Vector2(56,0),14,1)
	_text(c-Vector2(17,0),"Bag",18)
	_text(c+Vector2(37,0),"%d/%d"%[bag.size(),Kit.CAPACITY[bag.backpack]],18,GOLD if bag.full() else MINT)

func _mining_hud() -> void:
	var site = factory.mine
	var bag = factory.account.bag
	var focus = site.nearest
	var c: Vector2 = centers.strike
	var can_act: bool = focus!=null and not bag.full()
	_strike_button(can_act,site.phase,"MINE")
	var center := Vector2(size.x*0.5,size.y-66)
	if focus:
		var ore: Array = Kit.ORES[focus.kind]
		var accent := Color(ore[5])
		_board(Rect2(center-Vector2(179,42),Vector2(358,84)),DARK,accent,19)
		_gem(center+Vector2(-146,-13),17,focus.kind)
		draw_string(face,center+Vector2(-118,-5),ore[0],HORIZONTAL_ALIGNMENT_LEFT,-1,21,ICE)
		_text(center+Vector2(123,-13),"%d%%"%floori(100.0*focus.health/focus.maximum),20,accent)
		for i in range(3):
			var left := center+Vector2(-152+103*i,13)
			var filled := clampf(3.0*focus.health/focus.maximum-i,0.0,1.0)
			draw_rect(Rect2(left,Vector2(98,10)),Color("40546a"))
			draw_rect(Rect2(left,Vector2(98*filled,10)),accent)
	elif site.exhausted:
		var rock = site.exhausted
		var gap: Vector3 = player.position-rock.global_position
		var label := "Step away to regrow" if rock.timer<=0 and gap.length()<1.25 else "Respawns in %ds"%ceili(rock.timer)
		_plate(center,368,53,DARK)
		_gem(center-Vector2(147,0),15,rock.kind)
		_text(center+Vector2(12,0),label,19)
	else:
		_plate(center,350,50,DARK)
		_text(center,"Walk up to a crystal to mine",18)
	if bag.full() and toast_time<=0:
		_board(_full_rect(),DARK,GOLD,18)
		_text(_full_rect().get_center(),bag.storage_hint(),18,GOLD)
	elif can_act and bag.mined==0 and site.phase<0 and toast_time<=0:
		_plate(c-Vector2(40,96),207,40,DARK)
		_text(c-Vector2(40,96),"Hold to swing",18,MINT)

func _bag_rect() -> Rect2:
	return Rect2(size*0.5-Vector2(360,337),Vector2(720,674))

func _bag_regions() -> Dictionary:
	var p := _bag_rect().position
	return {"close":Rect2(p+Vector2(640,11),Vector2(66,64)),
		"sell":Rect2(p+Vector2(30,271),Vector2(323,58)),
		"load":Rect2(p+Vector2(367,271),Vector2(323,58)),
		"send":Rect2(p+Vector2(492,360),Vector2(181,69)),
		"pick":Rect2(p+Vector2(30,468),Vector2(212,138)),
		"capacity":Rect2(p+Vector2(254,468),Vector2(212,138)),
		"truck":Rect2(p+Vector2(478,468),Vector2(212,138))}

func _close_button(close: Vector2) -> void:
	_button(close,23,FAINT)
	for d in [-1,1]:
		draw_line(close-Vector2(8*d,8),close+Vector2(8*d,8),ICE,3,true)

func _truck_icon(c: Vector2, paint: Color) -> void:
	draw_rect(Rect2(c+Vector2(-19,-9),Vector2(23,15)),paint)
	draw_rect(Rect2(c+Vector2(6,-5),Vector2(12,11)),paint)
	draw_rect(Rect2(c+Vector2(8,-3),Vector2(7,5)),DARK)
	for x in [-11,10]:
		draw_circle(c+Vector2(x,7),5,DARK,true,-1,true)
		draw_circle(c+Vector2(x,7),3,ICE,true,-1,true)

func _draw_bag() -> void:
	var account = factory.account
	var bag = account.bag
	var truck = account.truck
	var rect := _bag_rect()
	var p := rect.position
	var buttons := _bag_regions()
	draw_rect(Rect2(Vector2.ZERO,size),Color("04091bd9"))
	_board(rect,Color("10243b"),Color("577292"),29)
	draw_string(face,p+Vector2(32,54),"Ore bag",HORIZONTAL_ALIGNMENT_LEFT,-1,31)
	_text(p+Vector2(215,43),"%d / %d"%[bag.size(),Kit.CAPACITY[bag.backpack]],21,MINT)
	_text(p+Vector2(517,43),Economy.money(account.cash),22,GOLD)
	_close_button(buttons.close.get_center())
	for i in range(4):
		var row := p+Vector2(30,75+i*47)
		var ore: Array = Kit.ORES[i]
		_board(Rect2(row,Vector2(660,42)),Color("1c3651"),Color.TRANSPARENT,11,0)
		_gem(row+Vector2(28,21),15,i)
		draw_string(face,row+Vector2(56,28),ore[0],HORIZONTAL_ALIGNMENT_LEFT,-1,19)
		_text(row+Vector2(253,21),"× %d"%bag.stock[i],19,Color(ore[6]))
		var unit: int = bag.price(i,account.rate())
		_text(row+Vector2(402,21),Economy.money(unit)+" each",17,Color("bad0e4"))
		_text(row+Vector2(570,21),Economy.money(unit*bag.stock[i]),19,GOLD)
	var total: int = bag.value(account.rate())
	var amount := mini(bag.size(),truck.space())
	var off := Color("284862")
	_board(buttons.sell,MINT if total else off,Color.TRANSPARENT,16,0)
	_text(buttons.sell.get_center(),"Sell all   +"+Economy.money(total) if total else "Bag empty",20,DARK if total else ICE)
	_board(buttons.load,GOLD if amount else off,Color.TRANSPARENT,16,0)
	_text(buttons.load.get_center(),"Load truck   +%d"%amount if amount else "Load truck",20,DARK if amount else ICE)
	_board(Rect2(p+Vector2(30,343),Vector2(660,104)),Color("193950"),Color("3d6383"),16)
	_truck_icon(p+Vector2(72,376),GOLD)
	var label := "%s   %d / %d"%[truck.MODELS[truck.tier],truck.size(),truck.CAPACITY[truck.tier]]
	draw_string(face,p+Vector2(104,383),label,HORIZONTAL_ALIGNMENT_LEFT,-1,20,ICE)
	for i in range(4):
		_gem(p+Vector2(294+49*i,376),10,i)
		_text(p+Vector2(316+49*i,376),str(truck.stock[i]),15,ICE)
	var status := "Dispatch adds %d× the ore sale price"%account.freight_multiplier()
	var send := "Send truck"
	var can_act: bool = truck.size()>0 and truck.state==truck.LOADING and account.rate()>0
	match truck.state:
		truck.OUTBOUND: send = "Arrives in %ds"%ceili(truck.remaining)
		truck.UNLOADING: send = "Processing"
		truck.RETURNING: send = "Back in %ds"%ceili(truck.remaining)
		_:
			if account.rate()==0:
				status = "Install a dropper to send this truck"
			elif truck.size()>0:
				var bonus := 0
				for i in range(truck.stock.size()):
					bonus += truck.stock[i]*bag.price(i,account.rate())*account.freight_multiplier()
				status = "Truck bonus   ×%d    +%s"%[account.freight_multiplier(),Economy.money(bonus)]
	draw_string(face,p+Vector2(55,423),status,HORIZONTAL_ALIGNMENT_LEFT,-1,17,MINT)
	_board(buttons.send,MINT if can_act else off,Color.TRANSPARENT,15,0)
	_text(buttons.send.get_center(),send,18,DARK if can_act else ICE)
	_upgrade_card(buttons.pick,bag.tool,Kit.PICK_COST,["Steel pick","Gold pick","Prism pick"],true)
	var bags := []
	for capacity in Kit.CAPACITY:
		bags.append("%d-slot bag"%capacity)
	_upgrade_card(buttons.capacity,bag.backpack,Kit.BAG_COST,bags)
	var trucks := []
	for i in range(truck.MODELS.size()):
		trucks.append("%s · %d"%[truck.MODELS[i],truck.CAPACITY[i]])
	_upgrade_card(buttons.truck,truck.tier,truck.COST,trucks)
	_text(p+Vector2(360,637),toast if toast_time>0 else "%d mined    •    Tap a card to upgrade"%bag.mined,17,MINT)

func _upgrade_card(panel: Rect2, level: int, prices: Array, names: Array, pick := false) -> void:
	var at := panel.get_center()
	var status := "Max level"
	var tip := "Fully upgraded"
	var accent := MINT
	if level+1<names.size():
		var price: int = prices[level+1]
		var needed: int = Kit.REQUIRED[level+1]-factory.account.bag.mined if pick else 0
		tip = "Next   "+names[level+1]
		status = "Upgrade  "+Economy.money(price)
		if needed>0:
			status = "Mine %d more · "%needed+Economy.money(price)
		if factory.account.cash<price or needed>0:
			accent = GOLD
	_board(panel,Color("1a344e"),accent,16)
	_text(at-Vector2(0,36),names[level],20)
	_text(at,tip,17,Color("c0d0e1"))
	_text(at+Vector2(0,36),status,16,accent)

func _strike_button(can_act: bool, phase: float, label: String) -> void:
	var bag = factory.account.bag
	var c: Vector2 = centers.strike
	var tint := Color(Kit.METAL[bag.tool])
	_button(c,60,Color("173951ed") if can_act else DARK)
	draw_arc(c,57,0,TAU,64,MINT if can_act else EDGE,3,true)
	if phase>=0:
		draw_arc(c,62,-PI/2,TAU*phase-PI/2,54,GOLD,5,true)
	_pick(c-Vector2(0,10),25,tint)
	_text(c+Vector2(0,26),label,17,MINT if can_act else ICE)

func _boss_cards() -> Dictionary:
	var p := size*0.5-Vector2(332,240)
	return {"panel":Rect2(p,Vector2(664,480)),
		"close":Rect2(p+Vector2(585,11),Vector2(66,64)),
		0:Rect2(p+Vector2(28,102),Vector2(608,137)),
		1:Rect2(p+Vector2(28,254),Vector2(608,137))}

func _draw_bosses() -> void:
	var fight = factory.arena
	var cards := _boss_cards()
	var p: Vector2 = cards.panel.position
	draw_rect(Rect2(Vector2.ZERO,size),Color("04091bd9"))
	_board(cards.panel,Color("10243b"),Color("577292"),29)
	_close_button(cards.close.get_center())
	draw_string(face,p+Vector2(31,55),"Crystal guardians",HORIZONTAL_ALIGNMENT_LEFT,-1,31)
	draw_string(face,p+Vector2(33,84),"Choose a challenge. You keep your ore even if you lose.",HORIZONTAL_ALIGNMENT_LEFT,-1,17,MINT)
	for i in range(2):
		var rect: Rect2 = cards[i]
		var done: bool = factory.account.bosses>i
		var locked: bool = factory.account.bosses<i
		var kind := 1 if i==0 else 3
		var accent := Color("889eb2") if locked else Color(Kit.ORES[kind][5])
		_board(rect,Color("193450"),accent,18)
		_gem(rect.position+Vector2(44,45),22,kind)
		var at := rect.position+Vector2(84,43)
		draw_string(face,at,fight.TITLES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,24,ICE)
		var help := "Jump over ground slams" if i==0 else "Sidestep charges and jump over slams"
		draw_string(face,at+Vector2(0,30),help,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("c2d5ea"))
		var bonus := "3× truck bonus" if i==0 else "$50 rubies from the heavy dropper"
		var reward := "+$%d   •   "%fight.REWARD[i]+("Bonus earned" if done else bonus)
		if locked:
			reward = "Defeat the Amethyst Warden first"
		draw_string(face,at+Vector2(0,65),reward,HORIZONTAL_ALIGNMENT_LEFT,-1,17,GOLD if not locked else accent)
		var play := rect.get_center()+Vector2(223,0)
		_plate(play,120,51,accent if locked else MINT)
		_text(play,"Locked" if locked else ("Rematch" if done else "Fight"),17,DARK)
	_text(p+Vector2(332,433),"Hold HIT near a guardian. Stronger picks do more damage.",17,ICE)

func _combat_hud() -> void:
	var fight = factory.arena
	if fight.hurt>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1.0,0.16,0.16,fight.hurt*0.16))
	var can_act: bool = fight.gap()<=fight.REACH
	_strike_button(can_act,fight.strike,"HIT")
	var p := Vector2(size.x*0.5,126)
	_board(Rect2(p-Vector2(247,34),Vector2(494,62)),DARK,Color("ffffff55"),17,1)
	var health := "%s    %d / %d"%[fight.TITLES[fight.index],fight.health,fight.HP[fight.index]]
	_text(p-Vector2(0,12),health,19)
	_plate(p+Vector2(0,12),444,14,Color("492f47"))
	var fraction: float = float(fight.health)/fight.HP[fight.index]
	draw_rect(Rect2(p+Vector2(-221,6),Vector2(442*fraction,12)),Color("ff687e"))
	var foot := Vector2(size.x*0.5,size.y-67)
	_board(Rect2(foot-Vector2(195,42),Vector2(390,84)),DARK,MINT,19,1)
	var hint := "Hold HIT to swing" if can_act else "Move closer to hit"
	if fight.state==fight.WINDUP or fight.state==fight.DASH:
		hint = "Dodge the charge!" if fight.rush else "Jump as the rings meet!"
	_text(foot-Vector2(0,16),hint,19,GOLD if fight.state==fight.WINDUP else ICE)
	_text(foot+Vector2(-122,14),"HP   %d"%fight.life,17,MINT)
	draw_rect(Rect2(foot+Vector2(-65,8),Vector2(229,13)),Color("2f5b65"))
	draw_rect(Rect2(foot+Vector2(-65,8),Vector2(229.0*fight.life/fight.LIFE,13)),MINT)

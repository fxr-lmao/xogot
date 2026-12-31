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
	face.base_font = ThemeDB.fallback_font
	face.variation_embolden = 0.72
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	centers = {
		"stick": Vector2(143,size.y-145), "jump":size-Vector2(106,145),
		"run":size-Vector2(206,241), "duck":size-Vector2(227,93),
		"reset":Vector2(size.x-57,56), "hit":Vector2(size.x-165,56),
		"view":Vector2(size.x-305,56), "sound":Vector2(size.x-410,56)
	}
	joystick_home = centers.stick
	clear_input()
	queue_redraw()

func clear_input() -> void:
	stick_id = FREE
	view_id = FREE
	stick = Vector2.ZERO
	look = Vector2.ZERO
	jump = false
	respawn = false
	crouch_toggle = false
	run_toggle = false
	centers.stick = joystick_home

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_input()

func movement() -> Vector2:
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
		match event.keycode:
			KEY_SPACE: _activate("jump")
			KEY_H: _activate("hit")
			KEY_R: _activate("reset")
			KEY_V: _activate("view")
			KEY_M: _activate("sound")

func _press(id: int, point: Vector2) -> void:
	for action in ["jump","run","duck","hit","sound","view","reset"]:
		if overview and action in ["jump","run","duck"]:
			continue
		var offset: Vector2 = point-centers[action]
		if action in ["hit","view"]:
			if absf(offset.x)<=64 and absf(offset.y)<30:
				_activate(action)
				return
		elif offset.length() <= (73 if action=="jump" else (34 if action in ["reset","sound"] else 56)):
			_activate(action)
			return
	# First touch anchors the stick without moving. Pull beyond the ring
	# to slide the anchor, then reverse direction without a long dead zone.
	if stick_id==FREE and point.x<size.x*0.47 and point.y>size.y*0.26:
		stick_id = id
		centers.stick = point
		stick = Vector2.ZERO
	elif view_id==FREE:
		view_id = id

func _drag(id: int, point: Vector2, delta: Vector2) -> void:
	if id==stick_id:
		var axis: Vector2 = (point-centers.stick).limit_length(69.0)
		centers.stick = point-axis
		stick = axis/69.0
	elif id==view_id:
		look += delta

func _release(id: int, _point: Vector2, _cancelled: bool) -> void:
	if id==stick_id:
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
		"view": overview = not overview
		"sound": sound_on = not sound_on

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
		polygon.append(center+Vector2.UP.rotated(i*PI/5)*r*(1 if i%2==0 else 0.51))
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
		if box.position.y<96 or (box.position.x<288 and box.position.y<126):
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
	for pop in pops:
		if cam.is_position_behind(pop.at):
			continue
		var point := cam.unproject_position(pop.at)-Vector2(0,(0.88-pop.life)*71)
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

func _draw() -> void:
	if not player or not factory or centers.is_empty():
		return
	_tags()
	_wallet()
	_toolbar()
	if not overview:
		_stick()
		_actions()
	if show_hitbox:
		var status := "%s    %.2f m    %.1f m/s"%[player.state.to_upper(),player.capsule.height,player.speed]
		_plate(Vector2(167,158),284,44,DARK)
		_text(Vector2(167,158),status,18,MINT)
	var prompt := ""
	if overview:
		prompt = "Factory view   •   Move to return"
	elif not factory.account.bought.has("starter"):
		prompt = "Step on the green pad to start"
	elif factory.account.sold==0:
		prompt = "Crates earn cash at dispatch"
	elif factory.account.bought.size()==1 and factory.account.cash>=40:
		prompt = "Dropper II is ready"
	for pad in factory.pads:
		if pad.occupied and pad.visible and pad.affordable and not overview:
			prompt = "Step off and back on to buy "+pad.offer[1]
	if toast_time>0:
		prompt = toast
	if player.blocked:
		prompt = "Low ceiling"
	if not prompt.is_empty():
		var w := face.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x + 45
		_plate(Vector2(size.x*0.5,size.y-56),w,44,DARK)
		_text(Vector2(size.x*0.5,size.y-56),prompt,18)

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
	_plate(c,127,53,MINT if show_hitbox else DARK)
	_text(c+Vector2(14,0),"Hitbox",18,col)
	var a := c-Vector2(38,0)
	draw_arc(a-Vector2(0,5),6.5,PI,TAU,18,col,2.3,true)
	draw_arc(a+Vector2(0,5),6.5,0,PI,18,col,2.3,true)
	for side in [-1,1]:
		draw_line(a+Vector2(6.5*side,-5),a+Vector2(6.5*side,5),col,2.3,true)
	c = centers.view
	col = DARK if overview else ICE
	_plate(c,125,53,MINT if overview else DARK)
	_text(c+Vector2(13,0),"Back" if overview else "View",18,col)
	a = c-Vector2(30,0)
	_line(a,[Vector2(-12,0),Vector2(-6,-6),Vector2(0,-8),Vector2(6,-6),Vector2(12,0),Vector2(6,6),Vector2(0,8),Vector2(-6,6),Vector2(-12,0)],col,2.2)
	draw_circle(a,3.6,col,true,-1,true)
	c = centers.sound
	_button(c,27,DARK)
	draw_colored_polygon(PackedVector2Array([c+Vector2(-12,-5),c+Vector2(-7,-5),c+Vector2(0,-12),c+Vector2(0,12),c+Vector2(-7,5),c+Vector2(-12,5)]),ICE)
	if sound_on:
		for rad in [6,11]:
			draw_arc(c,rad,-0.87,0.87,14,ICE,2.3,true)
	else:
		_line(c,[Vector2(4,-4),Vector2(12,4)],ICE,2.4)
		_line(c,[Vector2(4,4),Vector2(12,-4)],ICE,2.4)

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

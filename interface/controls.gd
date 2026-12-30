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
var stars := 0
var total := 0
var jump := false
var run_toggle := false
var crouch_toggle := false
var show_hitbox := false
var respawn := false
var building := false
var erasing := false
var edit_taps: Array[Vector2] = []
var look := Vector2.ZERO
var stick := Vector2.ZERO
var stick_id := FREE
var view_id := FREE
var view_origin := Vector2.ZERO
var dragged := false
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
		"build":Vector2(size.x-304,56), "erase":Vector2(size.x-304,123)
	}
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
	edit_taps.clear()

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
			KEY_B: _activate("build")
			KEY_E:
				if building:
					_activate("erase")

func _press(id: int, point: Vector2) -> void:
	for action in ["jump","run","duck","hit","build","erase","reset"]:
		if action == "erase" and not building:
			continue
		var offset: Vector2 = point - centers[action]
		if action in ["build","hit","erase"]:
			if absf(offset.x) <= 65 and absf(offset.y) < 30:
				_activate(action)
				return
		elif offset.length() <= (73 if action == "jump" else (34 if action == "reset" else 56)):
			_activate(action)
			return
	if stick_id == FREE and point.distance_to(centers.stick) < 116:
		stick_id = id
		_drag(id, point,Vector2.ZERO)
	elif view_id == FREE:
		view_id = id
		view_origin = point
		dragged = false

func _drag(id: int, point: Vector2, delta: Vector2) -> void:
	if id == stick_id:
		stick = ((point - centers.stick)/69.0).limit_length(1.0)
	elif id == view_id:
		if point.distance_to(view_origin) > 9:
			dragged = true
		if not building or dragged:
			look += delta

func _release(id: int, point: Vector2, cancelled: bool) -> void:
	if id == stick_id:
		stick_id = FREE
		stick = Vector2.ZERO
	elif id == view_id:
		view_id = FREE
		if building and not cancelled and not dragged and point.distance_to(view_origin) <= 9:
			edit_taps.append(point)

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
		"build":
			building = not building
			erasing = false
		"erase": erasing = not erasing

func message(value: String, duration := 1.5) -> void:
	toast = value
	toast_time = duration

func _process(dt: float) -> void:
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

func _draw() -> void:
	if not player or centers.is_empty():
		return
	_plate(Vector2(96,56),139,53,DARK)
	_star(Vector2(58,56),18.5)
	_text(Vector2(115,55),"%d / %d"%[stars,total],23)
	_toolbar()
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
	_actions()
	if show_hitbox:
		var status := "%s    %.2f m    %.1f m/s"%[player.state.to_upper(),player.capsule.height,player.speed]
		_plate(Vector2(169,120),284,44,DARK)
		_text(Vector2(169,120),status,18,MINT)
	var prompt := ""
	if building:
		prompt = "Tap a purple block to remove it" if erasing else "Tap ground or a block to build"
	if toast_time > 0:
		prompt = toast
	if player.blocked:
		prompt = "Low ceiling"
	if not prompt.is_empty():
		var w := face.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x + 45
		_plate(Vector2(size.x*0.5,size.y-59),w,44,DARK)
		_text(Vector2(size.x*0.5,size.y-59),prompt,18)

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
	c = centers.build
	col = DARK if building else ICE
	_plate(c,125,53,MINT if building else DARK)
	_text(c+Vector2(15,0),"Build",18,col)
	a = c - Vector2(31,0)
	_line(a,[Vector2(0,-12),Vector2(11,-6),Vector2(11,6),Vector2(0,12),Vector2(-11,6),Vector2(-11,-6),Vector2(0,-12)],col,2.2)
	_line(a,[Vector2(-11,-6),Vector2(0,0),Vector2(11,-6)],col,2.2)
	draw_line(a,a+Vector2(0,12),col,2.2,true)
	if building:
		_plate(centers.erase,125,48,GOLD if erasing else DARK)
		_text(centers.erase,"Erase",18,DARK if erasing else ICE)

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

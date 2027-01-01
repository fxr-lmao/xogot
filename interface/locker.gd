extends Node
const Suit = preload("res://player/suit.gd")
const Rig = preload("res://player/animator.gd")
const FREE := -99
const PANEL := Color("16273b")
const LIGHT := Color("b8d4e6")
const DIM := Color("284459")
var active := false
var preview: SubViewport
var model
var finger := FREE
var speed := 0.0
var ui
var touched := false
var greeting := 0.0

func _ready() -> void:
	ui = get_parent()
	set_process(false)

func _studio() -> void:
	preview = SubViewport.new()
	preview.size = Vector2i(512,640)
	preview.own_world_3d = true
	preview.transparent_bg = true
	preview.msaa_3d = Viewport.MSAA_2X
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(preview)
	model = Rig.new()
	preview.add_child(model)
	model.rotation.y = PI-0.44
	var cam := Camera3D.new()
	preview.add_child(cam)
	cam.fov = 32.0
	cam.position = Vector3(0,1.39,4.1)
	cam.look_at(Vector3(0,1.035,0))
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("c6dcff")
	cam.environment.ambient_light_energy = 0.46
	for j in range(2):
		var key := DirectionalLight3D.new()
		key.rotation_degrees = Vector3(-34,-28 if j==0 else 137,0)
		key.light_color = Color("ffedda") if j==0 else Color("77e6ff")
		key.light_energy = 0.48 if j==0 else 0.6
		preview.add_child(key)

func toggle() -> void:
	active = not active
	if not preview:
		_studio()
	preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	finger = FREE
	speed = 0
	greeting = 0.0
	touched = false
	model.rotation.y = PI-0.44
	model.set_astronaut(ui.factory.account.astronaut)
	model.suit.set_palette(ui.factory.account.style)
	set_process(active)

func _process(dt: float) -> void:
	greeting += dt
	if finger==FREE:
		model.rotation.y += speed*dt
		speed *= exp(-dt*6.1)
	model.animate(dt,"Idle",0.0,0.0,1.86)
	if not touched:
		var wave := smoothstep(0.11,0.43,greeting)*(1.0-smoothstep(1.22,1.61,greeting))
		model.arms[1].rotation.z += wave*(1.75+0.24*sin(13*greeting))
		model.elbows[1].rotation.z = wave*1.14
		model.helmet.rotation.z = 0.086*wave
	else:
		model.elbows[1].rotation.z = 0.0

func frame() -> Rect2:
	return Rect2(ui.size*0.5-Vector2(416,284),Vector2(832,568))

func regions() -> Dictionary:
	var p := frame().position
	var list := {"close":Rect2(p+Vector2(748,14),Vector2(68,66)),
		"done":Rect2(p+Vector2(430,467),Vector2(364,65)),
		"fox":Rect2(p+Vector2(36,494),Vector2(150,50)),
		"astro":Rect2(p+Vector2(196,494),Vector2(186,50)),
		"hit":Rect2(p+Vector2(24,26),Vector2(85,38)),
		"turn":Rect2(p+Vector2(12,12),Vector2(393,544))}
	for i in range(5):
		list["color"+str(i)] = Rect2(p+Vector2(428+i*75,145),Vector2(65,72))
	for j in range(3):
		list["speed"+str(j)] = Rect2(p+Vector2(430+j*124,270),Vector2(116,57))
		list["zoom"+str(j)] = Rect2(p+Vector2(430+j*124,379),Vector2(116,57))
	return list

func press(id: int, point: Vector2) -> void:
	if not frame().has_point(point):
		ui._activate("pilot")
		return
	var buttons := regions()
	var book = ui.factory.account
	for key in buttons:
		if not buttons[key].has_point(point):
			continue
		if key in ["close","done"]:
			ui._activate("pilot")
			return
		if key=="hit":
			ui._activate("hit")
			return
		if key in ["fox","astro"]:
			book.astronaut = key=="astro"
			model.set_astronaut(book.astronaut)
			ui.factory.apply_preferences()
			ui.factory.dirty = true
			return
		if key=="turn":
			if finger==FREE:
				finger = id
				speed = 0
			return
		var choice := int(key.right(1))
		if key.begins_with("color"):
			book.style = choice
			model.suit.set_palette(choice)
		elif key.begins_with("speed"):
			book.sensitivity = choice
		elif key.begins_with("zoom"):
			book.zoom = choice
		ui.factory.apply_preferences()
		ui.factory.dirty = true
		ui.factory.chimes.cue("income")
		return

func drag(id: int, dx: float) -> void:
	if id!=finger or is_zero_approx(dx):
		return
	touched = true
	model.rotation.y += dx*0.012
	speed = clampf(dx*0.19,-3.8,3.8)

func draw_panel() -> void:
	var book = ui.factory.account
	var rect := frame()
	var p := rect.position
	var buttons := regions()
	var tone: Array = Suit.PALETTES[book.style]
	var accent := Color(tone[5])
	var focus := p+Vector2(207,261)
	ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("041329d6"))
	ui._board(rect,PANEL,Color("e5dabe"),27)
	ui._board(buttons.turn,Color("23485a"),Color.TRANSPARENT,22,0)
	# A halo behind the turntable and a soft shadow beneath the boots.
	for circle in [143,162]:
		ui.draw_circle(focus,circle,Color(accent,0.14),false,1.6,true)
	for i in range(48):
		var axis := Vector2.UP.rotated(i*TAU/48)
		ui.draw_line(focus+axis*165,focus+axis*(178 if i%6==0 else 170),Color(accent,0.39),2.0,true)
	ui.draw_set_transform(focus+Vector2(0,205),0,Vector2(1,0.19))
	ui.draw_circle(Vector2.ZERO,142,Color("0a213b"),true,-1,true)
	ui.draw_circle(Vector2.ZERO,142,Color(accent,0.65),false,4,true)
	ui.draw_circle(Vector2.ZERO,96,Color("071730"),true,-1,true)
	ui.draw_set_transform(Vector2.ZERO)
	var extent := Vector2(378,472.5)
	ui.draw_texture_rect(preview.get_texture(),Rect2(focus-extent*0.5,extent),false)
	ui._board(buttons.hit,ui.GOLD if ui.show_hitbox else PANEL,Color("a3d3d444"),14,1)
	ui._text(buttons.hit.get_center(),"Hitbox",15,PANEL if ui.show_hitbox else LIGHT)
	ui._text(p+Vector2(324,45),"Drag to turn",15,LIGHT)
	for key in ["fox","astro"]:
		var chosen: bool = book.astronaut==(key=="astro")
		ui._board(buttons[key],accent if chosen else PANEL,Color("a3d3d444"),14,1)
		ui._text(buttons[key].get_center(),"Fox" if key=="fox" else "Astronaut",18,PANEL if chosen else ui.ICE)
	ui.draw_string(ui.face,p+Vector2(430,65),"Outfit",HORIZONTAL_ALIGNMENT_LEFT,-1,36,ui.ICE)
	var c: Vector2 = buttons.close.get_center()
	ui._button(c,23,DIM)
	for d in [-1,1]:
		ui.draw_line(c-Vector2(8*d,8),c+Vector2(8*d,8),ui.ICE,3,true)
	ui.draw_string(ui.face,p+Vector2(433,128),"Flight suit" if book.astronaut else "Fur & scarf",HORIZONTAL_ALIGNMENT_LEFT,-1,20,LIGHT)
	ui._text(p+Vector2(723,121),tone[0],20,accent)
	for i in range(5):
		var mid: Vector2 = buttons["color"+str(i)].get_center()
		var row: Array = Suit.PALETTES[i]
		if i==book.style:
			ui.draw_circle(mid,31,accent,false,3.1,true)
		ui.draw_circle(mid,25,Color(row[1]),true,-1,true)
		ui.draw_arc(mid,21,0.16,2.98,32,Color(row[3]),6.8,true)
		if i==book.style:
			ui._line(mid,[Vector2(-10,-2),Vector2(-3,5),Vector2(11,-9)],ui.ICE,4.3)
	for j in range(2):
		var title := "Look sensitivity" if j==0 else "Camera distance"
		ui.draw_string(ui.face,p+Vector2(433,254+j*109),title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,LIGHT)
		for i in range(3):
			var selected: bool = (book.sensitivity if j==0 else book.zoom)==i
			var tab: Rect2 = buttons[("speed" if j==0 else "zoom")+str(i)]
			var label: String = ["Slow","Normal","Fast"][i] if j==0 else ["Close","Normal","Far"][i]
			ui._board(tab,Color("285269") if selected else DIM,Color("86f0c8") if selected else Color.TRANSPARENT,14,2)
			ui._text(tab.get_center(),label,18,Color("86f0c8") if selected else ui.ICE)
	ui._board(buttons.done,Color("86f0c8"),Color.TRANSPARENT,16,0)
	ui._text(buttons.done.get_center(),"Done",23,PANEL)

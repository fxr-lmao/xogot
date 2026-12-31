@tool
extends Node3D

# Distances are integrated once for the belt and all freight. The slots
# are interleaved so the three chutes never land on the same parcel.
const M = preload("res://tycoon/machines.gd")
const S = preload("res://world/shapes.gd")
const E = preload("res://tycoon/economy.gd")
const SPACING := 5.2
const FALL := 0.24
signal delivered(value: int, point: Vector3)
signal processed(value: int, point: Vector3, color: Color)
var book
var surface: ShaderMaterial
var loader: ShaderMaterial
var outgoing := []
var loaded := 0
var carrier: StaticBody3D
var beacon: Node3D
var pistons := {}
var scanners := {}
var next := {}
var cargo := []
var pool := []
var distance := 0.0
var pulse := 0.0
var built := {}
var elapsed := 0.0
var sale_marker: Label3D

func _ready() -> void:
	surface = M.belt(self)
	carrier = $Conveyor/Carrier
	beacon = M.dispatch(self)
	if not Engine.is_editor_hint():
		for i in range(16):
			var package := M.shipment(self)
			package.hide()
			pool.append(package)

func setup(account) -> void:
	book = account
	for key in book.bought:
		install(key, false)

func install(key: String, animate := true) -> void:
	if built.has(key):
		return
	built[key] = true
	var machine: Node3D
	var i := E.DROPS.find(key)
	if i >= 0:
		pistons[i] = M.dropper(self,i)
		label_dropper(i)
		machine = pistons[i].get_parent()
		if book.bought.has("twin"):
			_badge(i)
		var offset: float = fposmod(i*2.6 + i*SPACING/3,SPACING)
		next[i] = distance+fposmod(offset-distance,SPACING)
	elif key in E.GATES:
		i = E.GATES.find(key)
		scanners[i] = M.gate(self,i)
		machine = scanners[i].get_parent()
	elif key in E.MOTORS:
		i = E.MOTORS.find(key)
		surface.set_shader_parameter("stripe",Color(M.GLASS[i]))
		machine = S.joint(self,Vector3(-7.81,0,1.66),"Drive"+str(i+1))
		machine.position.x += i*0.87
		S.solid(machine,Vector3.UP*0.54,Vector3(0.79,1.08,0.69),M.MID)
		S.box(machine,Vector3.UP*1.09,Vector3(0.82,0.109,0.71),M.GATE[i])
		S.tube(machine,Vector3(0,0.57,0.35),Vector3(0.715,0.104,0.715),M.BLACK,Vector3(90,0,0))
		for n in range(3):
			M.light(machine,Vector3(0,0.438+n*0.127,0.415),Vector3(0.39,0.065,0.035),M.GLASS[i])
	elif key in ["priority","fleet"]:
		if key=="priority":
			loader = surface.duplicate() as ShaderMaterial
			loader.set_shader_parameter("dimensions",Vector2(8.1,2.0))
			loader.set_shader_parameter("stripe",Color("ffc141"))
			M.loading_belt(self,loader)
		var pos := Vector3(M.END,3.33,0)
		machine = S.joint(self,pos,"Freight")
		var side := -1 if key=="priority" else 1
		S.box(machine,Vector3(side*0.74,0.16,0),Vector3(0.57,0.32,0.69),M.MID)
		S.oval(machine,Vector3(side*0.74,0.55,0),Vector3(0.88,0.33,0.78),M.MILK,Vector3(0,0,side*34))
		if not sale_marker:
			sale_marker = M.signboard(self,Vector3(M.END,3.65,1.36),"×2",0.38,M.GOLD)
			S.box(self,Vector3(M.END,3.64,1.22),Vector3(1.22,0.64,0.217),M.BLACK)
		sale_marker.text = "×4" if book.bought.has("fleet") else "×2"
	elif key == "twin":
		for j in pistons:
			_badge(j)
	if machine and animate:
		var end := machine.position.y
		machine.position.y = end - 2.8
		var tween := machine.create_tween()
		tween.tween_property(machine,"position:y",end,0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func label_dropper(source: int) -> void:
	var tag: Label3D = pistons[source].get_parent().get_node("OreLabel")
	var kind: int = book.mineral(source)
	tag.text = ["AQUA","AMETH","SUN","RUBY"][kind]
	tag.modulate = Color(book.bag.ORES[kind][6])
	tag.outline_modulate = tag.modulate
	tag.pixel_size = 0.26/54

func _badge(j: int) -> void:
	# Mining can fund Twin Cargo before a second dropper exists.
	var label := "TwinBadge"+str(j)
	if has_node(label):
		return
	var mount := S.joint(self,Vector3(M.DROP_X[j],4.39,0),label)
	S.box(mount,Vector3.ZERO,Vector3(1.32,0.43,0.92),M.BLACK)
	M.signboard(mount,Vector3(0,0,0.47),"×2",0.33,M.GOLD)

func advance(dt: float) -> void:
	book.truck.advance(dt)
	var speed: float = 2.6*book.production()
	if not is_equal_approx(carrier.constant_linear_velocity.x,speed):
		carrier.constant_linear_velocity = Vector3.RIGHT*speed
	elapsed += dt
	distance += dt*speed
	surface.set_shader_parameter("distance_m",fmod(distance,29.9))
	if loader:
		loader.set_shader_parameter("distance_m",fmod(distance,29.9))
		_load_aircraft(dt*speed)
	for id in pistons:
		if distance >= next[id]:
			_release(id)
			next[id] += SPACING
		var seconds: float = (SPACING-(next[id]-distance))/speed
		pistons[id].position.y = 2.72 - 0.29*sin(PI*clampf((seconds+0.08)/0.32,0,1))
	for idx in scanners:
		scanners[idx].position.y = 1.715 + 0.605*sin(elapsed*4.1+idx)
	for n in range(cargo.size()-1,-1,-1):
		var parcel: Dictionary = cargo[n]
		var body: Node3D = parcel.node
		parcel.age += dt
		var progress: float = clampf(parcel.age/FALL,0,1)
		var rolling: float = maxf(0,parcel.age-FALL)
		var prev := body.position.x
		if rolling>0:
			body.position.x += speed*minf(dt,rolling)
		body.position.y = M.HEIGHT+0.351+0.78*(1.0-progress*progress)+0.061*sin(PI*clampf(rolling*8.0,0,1))
		for index in scanners:
			var gate: float = M.GATE_X[index]
			if prev < gate and body.position.x >= gate:
				parcel.value *= E.MULT[index]
				body.get_node("Rim").material_override = S.material(M.GATE[index])
				body.scale = Vector3.ONE*1.12
				processed.emit(parcel.value,body.global_position+Vector3.UP*0.5,Color(M.GLASS[index]))
		body.scale = body.scale.lerp(Vector3.ONE,1-exp(-12.0*dt))
		if body.position.x >= M.END-0.48:
			var value: int = book.payout(parcel.value)
			if parcel.express:
				# The bag price already scales with installed machinery. Add
				# this premium once, outside the normal gate multipliers.
				value += book.bag.price(parcel.kind,book.rate())*book.freight_multiplier()
				book.truck.settle(parcel.kind)
			book.cash += value
			book.sold += 1
			pulse = 1.0
			if loader:
				body.position = Vector3(M.END,1.19,-1.5)
				outgoing.append(body)
			else:
				body.hide()
				pool.append(body)
			cargo.remove_at(n)
			delivered.emit(value,global_position+Vector3(M.END,3.87,0.6))
	pulse = maxf(0.0,pulse-dt*3.3)
	beacon.scale.y = 1.0+pulse*1.65
	beacon.rotate_y(dt*(2.5+12*pulse))

func _release(source: int) -> void:
	if pool.is_empty():
		return
	var node: Node3D = pool.pop_back()
	node.position = Vector3(M.DROP_X[source],2.01,0)
	var kind: int = book.truck.reserve()
	var express := kind>=0
	if not express:
		kind = book.mineral(source)
	node.get_node("Rim").material_override = S.material(M.PAINT[kind])
	node.get_node("Express").visible = express
	var ore := node.get_node("Ore")
	for i in range(ore.get_child_count()):
		ore.get_child(i).visible = i==kind
	node.scale = Vector3.ONE
	node.show()
	cargo.append({"node":node,"kind":kind,"express":express,"value":book.crate_value(source),"age":0.0})

func _load_aircraft(travel: float) -> void:
	for i in range(outgoing.size()-1,-1,-1):
		var parcel: Node3D = outgoing[i]
		parcel.position.z -= travel
		parcel.position.y = 1.2+(-1.5-parcel.position.z)*0.123
		if parcel.position.z < -9.53:
			parcel.hide()
			pool.append(parcel)
			outgoing.remove_at(i)
			loaded += 1

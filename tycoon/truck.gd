extends Node3D

# One vehicle travels up the mine railway, then out of the west freight
# lift. Its transform is derived from the saved trip clock in either view.
const S = preload("res://world/shapes.gd")
const M = preload("res://tycoon/machines.gd")
const G = preload("res://mining/gems.gd")
const F = preload("res://tycoon/freight.gd")
const TRACK = preload("res://mining/cavern.gd").TRACK
const PAINT := ["ff982e","19c7ba","be71ff"]
const TIRES := "141d31"
const GLASS := "225173"
var tier := -1
var body: Node3D
var wheels := []
var load_bed: Node3D
var last_stock := []
var count: Label3D
var block: StaticBody3D

func _build(level: int) -> void:
	if body:
		body.free()
	wheels.clear()
	last_stock.clear()
	tier = level
	var paint: String = PAINT[tier]
	body = S.joint(self,Vector3.ZERO,"Truck")
	block = S.solid(body,Vector3(0,0.82,0),Vector3(1.86,1.64,3.57))
	block.collision_layer = 0
	# Cab faces the tunnel (-Z), with a separate tilting dump bed behind.
	S.box(body,Vector3(0,0.61,0),Vector3(1.66,0.43,3.44),M.MID)
	S.box(body,Vector3(0,1.05,-1.11),Vector3(1.75,0.66,1.39),paint)
	S.box(body,Vector3(0,1.61,-1.04),Vector3(1.61,0.61,1.14),GLASS)
	S.box(body,Vector3(0,1.66,-1.62),Vector3(1.56,0.15,0.03),"4785a5")
	S.box(body,Vector3(0,1.96,-1.07),Vector3(1.85,0.14,1.42),M.MILK)
	S.box(body,Vector3(0,0.70,-1.83),Vector3(1.97,0.25,0.23),M.BLACK)
	for y in [0.94,1.07,1.20]:
		S.box(body,Vector3(0,y,-1.814),Vector3(0.89,0.072,0.045),M.BLACK)
	for d in [-1,1]:
		M.light(body,Vector3(0.65*d,1.07,-1.814),Vector3(0.28,0.22,0.052),"ffefad")
		S.box(body,Vector3(0.797*d,1.61,-1.59),Vector3(0.076,0.57,0.078),paint)
		S.box(body,Vector3(d*0.97,1.6,-1.4),Vector3(0.16,0.29,0.11),M.BLACK)
		S.tube(body,Vector3(d*0.57,2.13,-1.09),Vector3(0.19,0.24,0.19),M.GOLD)
		M.light(body,Vector3(d*0.58,0.75,1.76),Vector3(0.31,0.14,0.07),"ff5355")
		S.box(body,Vector3(d*0.91,0.98,-1.14),Vector3(0.12,0.117,1.12),M.MILK)
		for z in ([-1.15,1.07] if tier==0 else [-1.15,0.32,1.26]):
			var wheel := S.joint(body,Vector3(0.872*d,0.458,z))
			S.tube(wheel,Vector3.ZERO,Vector3(0.885,0.38,0.885),TIRES,Vector3(0,0,90))
			S.tube(wheel,Vector3(0.2*d,0,0),Vector3(0.48,0.08,0.48),M.SILVER,Vector3(0,0,90))
			S.box(wheel,Vector3(0.253*d,0,0),Vector3(0.05,0.29,0.146),M.MID)
			wheels.append(wheel)
	S.batch(body)
	var bed := S.joint(body,Vector3(0,0.89,1.78),"Bed")
	var height := 0.55+0.14*tier
	S.box(bed,Vector3(0,0,-1.01),Vector3(1.92,0.21,2.13),M.BLACK)
	for d in [-1,1]:
		var mid := Vector3(d*0.92,height*0.5,-1.01)
		S.box(bed,mid,Vector3(0.115,height,2.12),paint)
		S.box(bed,mid+Vector3.UP*height*0.5,Vector3(0.19,0.102,2.26),M.MILK)
		for n in range(4):
			S.box(bed,mid+Vector3(d*0.065,0,n*0.48-0.72),Vector3(0.085,height,0.09),M.MID)
	for z in [-2.02,0]:
		S.box(bed,Vector3(0,height*0.5,z),Vector3(1.85,height,0.12),paint)
	M.stripes(bed,Vector3(0,0.14,0.073),1.81)
	S.box(bed,Vector3(0,0.41,0.079),Vector3(1.31,0.32,0.054),M.BLACK)
	count = M.signboard(bed,Vector3(0,0.41,0.117),"",0.174,M.MILK)
	S.batch(bed)
	load_bed = S.joint(bed,Vector3(0,height,-1.02),"Payload")

func _cargo(truck) -> void:
	last_stock = truck.stock.duplicate()
	for item in load_bed.get_children():
		item.free()
	var total: int = truck.size()
	count.text = "%s  %d/%d"%[F.MODELS[tier].to_upper(),total,F.CAPACITY[tier]]
	# Show each mineral present, then distribute the remaining display slots.
	var sample := []
	var left := last_stock.duplicate()
	while sample.size()<mini(total,12):
		for kind in range(left.size()):
			if left[kind]>0 and sample.size()<12:
				sample.append(kind)
				left[kind] -= 1
	for i in range(sample.size()):
		var row := floori(i/3.0)
		var at := Vector3((i%3-1)*0.52,-0.21,(row-1.5)*0.405)
		if total<3:
			at.x += (3-total)*0.26
		if total<10:
			at.z += (4-ceilf(total/3.0))*0.2025
		G.crystal(load_bed,sample[i],at,0.75+0.22*cos(i*3.7),0.43,Vector3(11,22,i%3*16-16))
	S.batch(load_bed,false)

func sync(game) -> void:
	var truck = game.account.truck
	var underground: bool = game.mine.active
	var travel: float = 1.0-truck.remaining/F.TRIP
	if truck.state==F.LOADING:
		travel = 0.0
	elif truck.state==F.UNLOADING:
		travel = 1.0
	elif truck.state==F.RETURNING:
		travel = 1.0-travel
	visible = not game.arena.active and underground==(travel<0.5)
	if not visible:
		if block:
			block.collision_layer = 0
		return
	if tier!=truck.tier:
		_build(truck.tier)
	if truck.stock!=last_stock:
		_cargo(truck)
	var shift := 0.0
	if underground:
		shift = 18.6*smoothstep(0,0.5,travel)
		position = game.mine.position+Vector3(TRACK,0.12,2.9-shift)
		rotation.y = 0
	else:
		shift = 5.2*(1.0-smoothstep(0.5,1,travel))
		position = Vector3(-10.04-shift,0.03,3.45)
		rotation.y = -PI/2
	for wheel in wheels:
		wheel.rotation.x = (shift if not underground else -shift)/0.45
	load_bed.get_parent().rotation.x = 0.23 if truck.state==F.UNLOADING else 0.0
	# Only parked vehicles block movement. Wait for a clear berth on arrival.
	var local := to_local(game.pilot.position)
	if truck.remaining>0:
		block.collision_layer = 0
	elif absf(local.x)>1.33 or absf(local.z)>2.2:
		block.collision_layer = 1

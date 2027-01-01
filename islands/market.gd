extends Node3D

const Art = preload("res://islands/art.gd")
const S = preload("res://world/shapes.gd")
const M = preload("res://tycoon/machines.gd")
const Layout = preload("res://islands/layout.gd")
const SHOPS := {
	"seeds":{"at":Vector3(-6,0,-1),"title":"Fern’s Seeds","tint":"278b75","stock":["seed","carrot_seed","potato_seed"]},
	"orders":{"at":Vector3(0,0,-3),"title":"Pip’s Orders","tint":"e5594d","stock":[]},
	"exchange":{"at":Vector3(6,0,-1),"title":"Exchange","tint":"7b65c1","stock":[]},
	"nursery":{"at":Vector3(-17,0,-1),"title":"Bloom Nursery","tint":"d14376","stock":["sapling","cherry_pit"]},
	"supplies":{"at":Vector3(-16,0,-12),"title":"Oak Supply","tint":"c87d37","stock":["log","stone","turf"]},
	"forge":{"at":Vector3(14,0,-12),"title":"Sky Forge","tint":"3e73af","stock":[]},
}
# Couriers follow paths clear of the stalls, stopping to look at passers-by.
const ROUTES := [
	["Tilly","429da8",[Vector2(-4,5),Vector2(-11,5),Vector2(-11,11),Vector2(-4,11)]],
	["Jun","e66865",[Vector2(-11,1),Vector2(-11,-9),Vector2(-18,-9),Vector2(-11,-9)]],
	["Orin","4671b0",[Vector2(8,7),Vector2(9,2),Vector2(9,-9),Vector2(15,-9),Vector2(9,-9),Vector2(9,2)]],
	["Lark","a857a9",[Vector2(-9,-18),Vector2(0,-18),Vector2(9,-18),Vector2(9,-9),Vector2(0,-9),Vector2(-9,-9)]],
	["Bee","df8c31",[Vector2(-22,2),Vector2(-15,2),Vector2(-12,2),Vector2(-15,2)]],
]
var game
var vendors := {}
var locals := []
var clock := 0.0
var friend := -1
var windmill: Node3D

func setup(world) -> void:
	game = world
	Art.market_land(self)
	Art.quarry(self)
	for id in SHOPS:
		vendors[id] = Art.stall(self,id,SHOPS[id])
	for i in range(ROUTES.size()):
		var data: Array = ROUTES[i]
		var at: Vector2 = data[2][0]
		var visitor := S.joint(self,Vector3(at.x,0,at.y),data[0])
		var body := Art.bird(visitor,Vector3.ZERO,data[1])
		var tag := Art.signpost(visitor,Vector3.UP*2.04,data[0],0.24)
		tag.visibility_range_end = 7
		locals.append({"node":visitor,"body":body,"stop":1,"wait":0.0})
	_landmarks()

func vendor() -> String:
	if game.zone!=game.MARKET or game.transit>=0:
		return ""
	var foot := to_local(game.pilot.position)
	for id in SHOPS:
		var d: Vector3 = foot-SHOPS[id].at
		if absf(d.x)<=2.38 and absf(d.y)<1.25 and d.z>=0.78 and d.z<=3.95:
			return id
	return ""

func allows(action: String,id := "") -> bool:
	var stall := vendor()
	match action:
		"sell","all": return stall=="exchange" and id!="pick"
		"deliver": return stall=="orders"
		"pick": return stall=="forge"
		"buy": return stall!="" and id in SHOPS[stall].stock
	return false

func prompt() -> String:
	if not vendor().is_empty():
		return "Trade"
	return "Talk" if friend>=0 else ""

func talk() -> void:
	if friend<0:
		return
	var bag = game.account.bag
	var tip := ""
	match friend:
		0:
			if bag.enough(bag.order()[1]):
				tip = "Pip’s order is ready! Visit the red stall."
			elif bag.amount("wheat")>0:
				tip = "Save three wheat for Pip, or sell them at the purple stall."
			else:
				tip = "Try the quarry for quick coins. Sell crystals at the Exchange."
		1:
			tip = "Oak Supply has grass blocks. Use them to grow your island."
		2:
			tip = "Visit the blue forge after mining four crystals." if bag.mined<4 else "Upgraded picks break crystal layers faster."
		3:
			tip = "A Breeze mill replants with spare seeds. Keep some in reserve."
		4:
			tip = "Bloom sells cherry trees. Pick fruit every minute once grown."
	game.ui.message(ROUTES[friend][0]+"   •   "+tip,4.3)

func advance(dt: float) -> void:
	clock += dt
	windmill.rotate_z(dt*0.64)
	var foot := to_local(game.pilot.position)
	var closest := 2.45
	friend = -1
	for id in vendors:
		var actor: Node3D = vendors[id]
		var d: Vector3 = foot-SHOPS[id].at
		var facing := clampf(atan2(d.x,d.z),-1.0,1.0) if d.length()<5 and d.z>0 else 0.0
		actor.rotation.y = lerp_angle(actor.rotation.y,facing,1.0-exp(-7*dt))
		actor.position.y = 1.0+0.045*sin(clock*3.1+actor.position.x+d.x)
	for i in range(locals.size()):
		var npc: Dictionary = locals[i]
		var actor: Node3D = npc.node
		var visitor: Node3D = npc.body
		var path: Array = ROUTES[i][2]
		var point: Vector2 = path[npc.stop]
		var d := Vector3(point.x,0,point.y)-actor.position
		var gap := foot.distance_to(actor.position)
		var moving := false
		if gap<closest:
			friend = i
			closest = gap
		if gap<2.65:
			d = foot-actor.position
			npc.wait = 0.65
		elif npc.wait>0:
			npc.wait -= dt
		elif d.length()<0.09:
			npc.stop = (npc.stop+1)%path.size()
			npc.wait = 1.1+i*0.23
		else:
			actor.position = actor.position.move_toward(actor.position+d,dt*(1.12+i*0.08))
			moving = true
		if d.length()>0.01:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(d.x,d.z),1-exp(-9.0*dt))
		visitor.position.y = 0.13*absf(sin(clock*6.2+i)) if moving else 0.035*absf(sin(clock*2.7+i))
		visitor.rotation.z = 0.12*sin(clock*6.2+i) if moving else 0.0

func _landmarks() -> void:
	var park := S.joint(self,Vector3.ZERO,"Market gardens")
	# Nursery demonstration beds and a flowering orchard on the west lawn.
	for i in range(9):
		var tree := S.joint(park,Vector3(-26+(i%3)*4,0,6+floori(i/3.0)*4))
		if i%3==1:
			Art.tree(tree,0)
		else:
			Art.cherry(tree,i%2==0)
	for i in range(12):
		var bed := S.joint(park,Vector3(-8+i%4,0,-6+floori(i/4.0)))
		Art.crop(bed,3,["seed","carrot_seed","potato_seed"][floori(i/4.0)])
	for x in [-24,-18,-6,6,18,24]:
		for z in [-20,14]:
			if x< -10 and z>0:
				continue
			_hut(park,Vector3(x,0,z),"5583a1" if x%4==0 else "c75a4b")
	for d in [-1,1]:
		for j in range(12):
			var k := float(j)/12.0
			var at := Vector3(d*9*k,5.4-sin(k*PI)*0.7,-4.3+3.5*k)
			S.box(park,at,Vector3(0.87,0.04,0.04),Art.BARK,Vector3(0,-21*d,0))
			S.shape(park,"pine",at-Vector3.UP*0.3,Vector3(0.55,0.59,0.08),["ffc842","ef6975","69dcb2"][j%3],Vector3(180,0,0))
		S.box(park,Vector3(d*9,2.7,-0.8),Vector3(0.14,5.4,0.14),Art.BARK)
		for z in [-17,-7,4,12]:
			var at := Vector3(3*d,0,z)
			S.box(park,at+Vector3.UP,Vector3(0.14,2,0.14),Art.BARK)
			M.light(park,at+Vector3.UP*2.2,Vector3(0.43,0.54,0.43),"ffe49d")
			S.shape(park,"pine",at+Vector3.UP*2.66,Vector3(0.82,0.43,0.82),Art.NAVY)
	var mill := S.joint(park,Vector3(0,0,-22),"North mill")
	windmill = Art.piece(mill,"mill")
	mill.position.y = 3.7
	mill.scale = Vector3.ONE*3.7
	S.solid(park,Vector3(0,2.5,-22),Vector3(3,5,3))
	# Pond and stepping stones in the south-east park.
	var pool := Vector3(16,0.01,10)
	S.tube(park,pool,Vector3(10,0.13,6),"448ba0")
	S.tube(park,pool+Vector3.UP*0.06,Vector3(9.65,0.04,5.65),"61d4df")
	for i in range(12):
		var a := TAU*i/12
		S.shape(park,"rock",pool+Vector3(cos(a)*4.8,0,sin(a)*2.91),Vector3(1.38,0.68,0.96),"77849b")
		if i%2==0:
			S.tube(park,pool+Vector3(cos(a)*3.4,0.1,sin(a)*1.5),Vector3(0.78,0.04,0.61),"5ca760")
			S.shape(park,"rock",pool+Vector3(cos(a)*3.4,0.18,sin(a)*1.5),Vector3(0.27,0.23,0.24),"ff97bd")
	for i in range(6):
		S.shape(park,"rock",pool+Vector3(i*1.42-3.62,0.12,0.37*sin(i)),Vector3(1.21,0.24,1.13),"c5c3b7")
	S.batch(park)

func _hut(park: Node3D,at: Vector3,color: String) -> void:
	S.solid(park,at+Vector3.UP*1.68,Vector3(4.6,3.36,3.9),Art.CLOTH)
	for d in [-1,1]:
		S.box(park,at+Vector3(d*1.26,4.03,0),Vector3(3.28,0.44,4.65),color,Vector3(0,0,-d*32))
		S.box(park,at+Vector3(d*1.37,1.91,1.98),Vector3(0.99,1.13,0.12),Art.NAVY)
		M.light(park,at+Vector3(d*1.37,1.91,2.05),Vector3(0.82,0.92,0.04),"ffd17d")
		S.box(park,at+Vector3(d*1.37,1.91,2.11),Vector3(0.058,0.93,0.066),Art.BARK)
	S.box(park,at+Vector3(0,1.1,2.01),Vector3(1.19,2.22,0.19),Art.OAK)
	S.box(park,at+Vector3(1.44,4.2,-1.13),Vector3(0.65,2.15,0.62),Art.BARK)
	for j in range(5):
		S.box(park,at+Vector3(0,3.5+j*0.28,0),Vector3(4.36-j*0.89,0.31,3.88),Art.OAK)

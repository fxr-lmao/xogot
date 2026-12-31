extends Node3D
const Kit = preload("res://mining/inventory.gd")
const S = preload("res://world/shapes.gd")
const G = preload("res://mining/gems.gd")
const M = preload("res://tycoon/machines.gd")
var kind: int
var health: int
var maximum: int
var timer := 0.0
var rock: Node3D
var chunks := []
var cracks := []
var hull := CylinderShape3D.new()
var body := StaticBody3D.new()
var flash: MeshInstance3D
var stage := 0

func build(index: int, turn: float) -> void:
	kind = index
	maximum = Kit.ORES[kind][1]
	health = maximum
	var tint: String = Kit.ORES[kind][5]
	rock = S.joint(self,Vector3.ZERO,"Vein")
	rock.rotation.y = turn
	var foot := S.joint(self)
	G.stone(foot,Vector3(0,0.01,0),Vector3(1.72,0.3,1.55),"354260")
	for i in range(8):
		var a := i*TAU/8
		G.stone(foot,Vector3(cos(a)*0.74,0.053,sin(a)*0.66),Vector3(0.31,0.19,0.35),"4b5779",Vector3(0,27*i,0))
	S.batch(foot)
	var core := S.joint(rock)
	G.stone(core,Vector3(0,0.34,0.02),Vector3(1.10,1.02,1.14),"535c80")
	G.crystal(core,kind,Vector3(0,0.56,0.01),0.65,0.33,Vector3(7,5,-12))
	G.crystal(core,kind,Vector3(-0.22,0.35,0.29),0.41,0.19,Vector3(45,0,26))
	G.crystal(core,kind,Vector3(0.33,0.36,0.19),0.37,0.16,Vector3(28,0,-50))
	for side in [-1,1]:
		G.crystal(core,kind,Vector3(0.25*side,0.26,-0.24),0.41,0.22,Vector3(-38,13,side*-37))
	G.halo(core,Vector3(0,0.81,0),2.64,tint,0.31)
	G.halo(core,Vector3(0,0.016,0),3.85,tint,0.41,true)
	S.batch(core)
	for side in [-1,1]:
		var chunk := S.joint(rock)
		chunks.append(chunk)
		G.stone(chunk,Vector3(0.375*side,0.45,-0.12),Vector3(0.91,1.19,1.16),"687596",Vector3(5,side*22,side*-10))
		G.stone(chunk,Vector3(0.485*side,0.224,0.295),Vector3(0.72,0.58,0.76),"505a7a",Vector3(-7,-22,6))
		G.crystal(chunk,kind,Vector3(0.26*side,0.74,-0.13),0.9 if side<0 else 0.72,0.40,Vector3(-7,23,side*-22))
		G.crystal(chunk,kind,Vector3(0.53*side,0.54,0),0.6,0.28,Vector3(12,10,side*-47))
		G.crystal(chunk,kind,Vector3(0.39*side,0.39,0.25),0.63,0.24,Vector3(39,21,side*-9))
		G.crystal(chunk,kind,Vector3(0.48*side,0.34,-0.35),0.54,0.23,Vector3(-48,31,side*-27))
		S.batch(chunk)
		var seam := S.joint(rock)
		cracks.append(seam)
		for j in range(3):
			M.light(seam,Vector3(side*(0.20+0.056*(j%2)),0.25+j*0.144,0.486-0.035*j),Vector3(0.035,0.179,0.058),tint,Vector3(-10,0,side*(23 if j%2 else -23)))
		S.batch(seam,false)
		seam.hide()
	flash = G.halo(self,Vector3.UP*0.98,2.65,Kit.ORES[kind][6],0.86)
	flash.hide()
	var collider := CollisionShape3D.new()
	hull.radius = 0.74
	hull.height = 1.35
	collider.shape = hull
	body.add_child(collider)
	body.position.y = hull.height*0.5
	add_child(body)

func strike(power: int) -> bool:
	if health<=0:
		return false
	# A higher-tier tool can break a layer in one swing, never skip one.
	var boundary := roundi(maximum*(2-stage)/3.0)
	health = maxi(boundary,health-power)
	flash.scale = Vector3.ONE*2.65
	flash.show()
	if health==boundary:
		stage += 1
		if stage==3:
			rock.hide()
			body.collision_layer = 0
			timer = Kit.ORES[kind][3]
			return true
		chunks[stage-1].hide()
		cracks[stage-1].show()
		hull.radius = 0.74-0.11*stage
		hull.height = 1.35-0.15*stage
		body.position.y = hull.height*0.5
	return false

func advance(dt: float, distance: float) -> void:
	if flash.visible:
		flash.scale *= exp(-16.0*dt)
		flash.visible = flash.scale.x>0.1
	if health>0:
		if rock.scale.y<1:
			rock.scale = Vector3.ONE*minf(1,rock.scale.y+dt*3.6)
		return
	timer = maxf(0,timer-dt)
	# Never enclose the pilot in a new collider.
	if timer>0 or distance<1.24:
		return
	stage = 0
	health = maximum
	rock.scale = Vector3.ONE*0.1
	rock.show()
	for i in range(2):
		chunks[i].show()
		cracks[i].hide()
	hull.radius = 0.74
	hull.height = 1.35
	body.position.y = hull.height*0.5
	body.collision_layer = 1

# A save records the mineral, remaining health, and remaining regrowth
# time. Reject stale entries if the layout or the ore table has changed.
static func valid(row, index: int) -> bool:
	if not row is Array or row.size()!=3:
		return false
	if not (row[0] is int or row[0] is float) or row[0]!=index:
		return false
	var hp = row[1]
	var left = row[2]
	if not (hp is float or hp is int) or hp<0 or hp>Kit.ORES[index][1] or hp!=floor(hp):
		return false
	if not (left is float or left is int) or left<0 or left>Kit.ORES[index][3]:
		return false
	return hp==0 or left==0

func restore(row) -> void:
	if not valid(row,kind):
		return
	while health>row[1]:
		strike(1)
	if health==0:
		timer = float(row[2])
	flash.hide()

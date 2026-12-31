extends Node3D

const S = preload("res://world/shapes.gd")
const G = preload("res://mining/gems.gd")
const M = preload("res://tycoon/machines.gd")
const Kit = preload("res://mining/inventory.gd")
var chest: Node3D
var arms := []
var feet := []
var flare: Node3D
var ruby := false
var block := StaticBody3D.new()

# The warden walks on stone greaves. The lancer floats between two
# crystal fins. Both rigs face +Z and pivot their fists at the shoulders.
func build(index: int) -> void:
	ruby = index==1
	add_child(block)
	var hull := CylinderShape3D.new()
	hull.height = 3.1
	hull.radius = 0.82
	var collider := CollisionShape3D.new()
	collider.shape = hull
	collider.position.y = 1.55
	block.add_child(collider)
	var kind := 3 if ruby else 1
	var light: String = Kit.ORES[kind][5]
	var rock := "682d48" if ruby else "484474"
	var bevel := "ce655e" if ruby else "8584c0"
	var metal := "ffb552" if ruby else "9fccea"
	chest = S.joint(self,Vector3.UP*1.78,"Shoulders")
	G.stone(chest,Vector3.ZERO,Vector3(2.03,1.86,1.5),rock)
	G.stone(chest,Vector3(0,0.19,0.34),Vector3(1.83,0.94,1.15),bevel)
	G.stone(chest,Vector3.UP*0.94,Vector3(1.5,1.24,1.32),rock)
	S.box(chest,Vector3(0,1,0.57),Vector3(1.19,0.41,0.31),"17142e")
	for d in [-1,1]:
		M.light(chest,Vector3(0.275*d,1,0.74),Vector3(0.34,0.117,0.065),"fff696",Vector3(0,0,14*d))
		G.crystal(chest,kind,Vector3(0.43*d,1.21,0),0.94,0.45,Vector3(-16,0,-31*d))
		S.box(chest,Vector3(0.41*d,0.11,0.85),Vector3(0.79,0.14,0.21),metal,Vector3(0,0,25*d))
		var arm := S.joint(chest,Vector3(1.11*d,0.28,0),"Arm")
		arms.append(arm)
		G.stone(arm,Vector3.ZERO,Vector3(1.17,1.04,1.23),bevel)
		G.stone(arm,Vector3(0.06*d,-0.82,0.21),Vector3(1.21,1.41,1.22),rock)
		S.shape(arm,"hex",Vector3(0.06*d,-0.58,0.18),Vector3(1.19,0.22,1.14),metal)
		for i in range(3):
			G.crystal(arm,kind,Vector3(d*0.22,0.18,-0.23*i),1.0+0.18*i if ruby else 0.58,0.39,Vector3(-16*i,14,-d*(55 if ruby else 26)))
			G.stone(arm,Vector3(d*0.06+(i-1)*0.31,-1.04,0.62),Vector3(0.37,0.58,0.46),bevel)
		S.batch(arm)
		if ruby:
			G.crystal(chest,kind,Vector3(0.45*d,-0.39,0.13),1.14,0.64,Vector3(175,0,d*17))
		else:
			var boot := S.joint(self,Vector3(d*0.44,0.0,0),"Boot")
			G.stone(boot,Vector3(0,0.72,0),Vector3(0.83,1.14,0.81),rock)
			G.stone(boot,Vector3(0,0.3,0.18),Vector3(1.01,0.73,1.21),bevel)
			feet.append(boot)
	G.crystal(chest,kind,Vector3(0,-0.27,0.82),0.81,0.54,Vector3(23,0,0))
	G.halo(chest,Vector3(0,0.23,1.0),2.62,light,0.62)
	S.batch(chest)
	flare = G.halo(self,Vector3.UP*1.66,5,"fff8e2",0.89)
	flare.hide()

func pose(clock: float, moving: bool, wind: float, impact: float, hit: float) -> void:
	var stride := sin(clock*9.0) if moving else 0.0
	chest.position.y = 1.78+0.085*absf(stride)+0.16*wind-0.53*impact
	if ruby:
		chest.position.y += 0.23+0.14*sin(clock*3.1)
	chest.rotation.x = 0.46*impact-0.24*wind-0.18*hit
	chest.rotation.z = stride*0.038+hit*0.16
	for i in range(2):
		var side := 2*i-1
		arms[i].rotation.x = -2.2*wind-0.43*impact+side*stride*0.26
		arms[i].rotation.z = side*(0.18+wind*0.42+sin(clock*3.0)*0.093)
		if not ruby:
			feet[i].position.y = maxf(0,side*stride)*0.26
			feet[i].position.z = side*stride*0.28
	flare.visible = hit>0.01
	flare.scale = Vector3.ONE*(1.0+hit*4.1)

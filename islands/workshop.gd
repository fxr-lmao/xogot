extends Node3D

const S = preload("res://world/shapes.gd")
const Art = preload("res://islands/art.gd")
const Pack = preload("res://islands/inventory.gd")
var parts: Node3D
var label: Label3D
var wheel: Node3D
var saved_seconds := -1

# An older save may have used the default site. Keep the chosen footprint
# stable across reloads and never remove a player's building or plant.
func setup(pack) -> void:
	if not _clear(pack,pack.bench_at):
		for z in range(-5,8):
			for x in range(-7,8):
				var pos := Vector3i(x,0,z)
				if absi(x)>1 and _clear(pack,pos):
					pack.bench_at = pos
					break
			if _clear(pack,pack.bench_at):
				break
	position = Vector3(pack.bench_at)
	S.solid(self,Vector3.UP*0.51,Vector3(1.85,1.02,0.94))
	label = Art.signpost(self,Vector3.UP*2.05,"",0.25)
	label.visibility_range_end = 11.0
	rebuild(pack)

func _clear(pack,c: Vector3i) -> bool:
	for i in range(-1,2):
		var cell := c+Vector3i(i,0,0)
		if not Art.Layout.core(cell) or Art.Layout.protected(cell) or pack.holes.has(cell) or pack.trees.has(cell) or pack.rocks.has(cell) or pack.builds.has(cell+Vector3i.UP) or pack.crops.has(cell):
			return false
	return true

func nearby(foot: Vector3) -> bool:
	return global_position.distance_to(foot)<2.75 and absf(foot.y-global_position.y)<1.45

func rebuild(pack) -> void:
	if parts:
		parts.queue_free()
	parts = S.joint(self,Vector3.ZERO,"Station")
	saved_seconds = -1
	wheel = null
	var tier: int = pack.tier
	for d in [-1,1]:
		for f in [-1,1]:
			S.box(parts,Vector3(d*0.77,0.46,f*0.33),Vector3(0.15,0.92,0.15),Art.BARK)
		S.box(parts,Vector3(0,0.83,0.33*d),Vector3(1.75,0.16,0.12),"a05b32")
	for i in range(-1,2):
		S.box(parts,Vector3(0,0.956,i*0.32),Vector3(1.9,0.127,0.315),"c57841" if i else "d88f51")
	# A rolled architectural drawing with an ink grid and a pencil.
	var plan := S.joint(parts,Vector3(-0.19,1.036,0.055),"Plans")
	plan.rotation.y = -0.12
	S.box(plan,Vector3.ZERO,Vector3(0.95,0.025,0.58),"227bbb")
	for d in [-1,1]:
		S.tube(plan,Vector3(0.48*d,0.041,0),Vector3(0.09,0.63,0.09),"abdfff",Vector3(90,0,0))
		S.box(plan,Vector3(0,0.019,0.18*d),Vector3(0.63,0.01,0.024),"eeffff")
	for j in range(-2,3):
		S.box(plan,Vector3(j*0.15,0.018,0),Vector3(0.018,0.011,0.44),"97eaff")
	S.box(parts,Vector3(0.56,1.062,0.12),Vector3(0.052,0.052,0.46),"ffbd40",Vector3(0,-25,0))
	S.batch(plan,false)
	if tier>=2:
		S.box(parts,Vector3(0,0.44,0),Vector3(1.43,0.64,0.64),"724532")
		for i in range(2):
			S.box(parts,Vector3(0,0.32+i*0.3,0.34),Vector3(1.32,0.255,0.11),"bb6b39")
			S.box(parts,Vector3(0,0.32+i*0.3,0.43),Vector3(0.32,0.056,0.08),"ffd073")
		for j in range(3):
			S.box(parts,Vector3(0,1.15+j*0.22,-0.43),Vector3(1.84,0.21,0.11),"744239")
		for i in range(4):
			var x := 0.32*i-0.49
			S.box(parts,Vector3(x,1.36,-0.33),Vector3(0.06,0.39,0.06),"e39a54")
			S.box(parts,Vector3(x,1.55,-0.302),Vector3(0.22,0.1+i*0.022,0.096),"bcd4df")
		label.position.y = 2.23
	if tier>=3:
		for side in [-1,1]:
			S.box(parts,Vector3(0.84*side,0.88,0),Vector3(0.27,1.76,0.86),Art.NAVY)
			S.box(parts,Vector3(0.84*side,1.59,0),Vector3(0.29,0.07,0.88),"ffbb42")
			Art.G.crystal(parts,1,Vector3(0.84*side,1.74,0),0.59,0.33)
		wheel = S.joint(parts,Vector3(0,0.49,0.52),"Drive")
		S.tube(wheel,Vector3.ZERO,Vector3(0.55,0.09,0.55),"de892f",Vector3(90,0,0))
		S.tube(wheel,Vector3.BACK*0.074,Vector3(0.32,0.07,0.32),Art.NAVY,Vector3(90,0,0))
		for j in range(8):
			S.box(wheel,Vector3.UP.rotated(Vector3.BACK,j*PI/4)*0.29,Vector3(0.09,0.1,0.09),"ffd06a",Vector3(0,0,j*45))
		S.batch(wheel)
		label.position.y = 2.68
	S.batch(parts)
	refresh(pack,0.0)

func refresh(pack,dt: float) -> void:
	if wheel:
		wheel.rotate_z(dt*0.85)
	var seconds := ceili(pack.upgrade_left)
	if saved_seconds==seconds:
		return
	saved_seconds = seconds
	label.text = Pack.STATIONS[pack.tier-1]
	if seconds:
		label.text += "   %d:%02d"%[floori(seconds/60.0),seconds%60]

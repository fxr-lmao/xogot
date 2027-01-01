extends MultiMeshInstance3D
const L = preload("res://islands/layout.gd")
var edges := []
var center := Vector3i(100,0,100)

func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE
	multimesh.mesh = tile
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://islands/grid.gdshader")
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func follow(pack,foot: Vector3) -> void:
	var cell := Vector3i(foot.round())
	if cell!=center:
		center = cell
		sync(pack)

# Only show nearby squares in the regular third-person view.
func sync(pack) -> void:
	edges.clear()
	var cells := {}
	var tool: String = pack.selected
	visible = tool not in ["axe","pick"]
	if not visible:
		return
	for x in range(center.x-7,center.x+8):
		for z in range(center.z-7,center.z+8):
			var c := Vector3i(x,0,z)
			if L.protected(c) or pack.at_bench(c):
				continue
			var kind := L.below(c,pack.builds,pack.holes)
			if kind=="":
				if tool in L.SOLID and L.supported(c,tool,pack.builds,pack.holes):
					cells[c] = true
					edges.append(c)
				continue
			while pack.builds.has(c+Vector3i.UP):
				c += Vector3i.UP
				kind = pack.builds[c]
			if tool=="remove":
				if pack.cherries.has(c) or (not pack.rocks.has(c) and pack.trees.get(c,1)>0):
					cells[c] = false
			elif pack.crops.has(c) or pack.rocks.has(c) or pack.trees.has(c):
				continue
			elif tool in L.GROW or tool in L.SAPLINGS:
				if kind=="turf":
					cells[c] = false
			elif kind in L.SOLID and c.y<L.HEIGHT:
				cells[c] = false
	multimesh.instance_count = cells.size()
	var i := 0
	for c in cells:
		var pos := Vector3(c)+Vector3.UP*(0.115 if pack.crops.has(c) else 0.035)
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		multimesh.set_instance_custom_data(i,Color(1 if cells[c] else 0,0,0))
		i += 1

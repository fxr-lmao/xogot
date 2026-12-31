extends MultiMeshInstance3D
const L = preload("res://islands/layout.gd")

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

# One draw call for the complete editable surface, rebuilt only on edits
# and tool changes. The highlighted fringe is where a bridge can begin.
func sync(pack) -> void:
	var cells := {}
	var tool: String = pack.selected
	visible = tool!="hand"
	if not visible:
		return
	var blocks: Dictionary = pack.builds
	if tool=="remove":
		for c in blocks:
			if not blocks.has(c+Vector3i.UP):
				cells[c] = false
		for c in pack.crops:
			cells[c] = false
	else:
		for x in range(-11,12):
			for z in range(-9,10):
				var c := Vector3i(x,0,z)
				if L.core(c):
					if not L.protected(c) and not blocks.has(c+Vector3i.UP) and not pack.crops.has(c):
						cells[c] = false
				elif tool in L.SOLID and L.supported(c,tool,blocks):
					cells[c] = true
		for c in blocks:
			if blocks[c] not in L.SOLID:
				continue
			if c.y==0 and tool in L.SOLID:
				for side in L.SIDES:
					if L.supported(c+side,tool,blocks):
						cells[c+side] = true
			if blocks.has(c+Vector3i.UP) or pack.crops.has(c):
				continue
			if (tool=="seed" and blocks[c]=="turf") or (tool!="seed" and c.y<L.HEIGHT):
				cells[c] = false
	multimesh.instance_count = cells.size()
	var i := 0
	for c in cells:
		var pos := Vector3(c)+Vector3.UP*(0.115 if pack.crops.has(c) else 0.035)
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		multimesh.set_instance_custom_data(i,Color(1 if cells[c] else 0,0,0))
		i += 1

@tool
extends RefCounted

# All shapes use local coordinates. Shared unit meshes let the island batch
# scenery into one MultiMesh per shape and material.
static var meshes: Dictionary = {}
static var materials: Dictionary = {}

static func material(color: String) -> StandardMaterial3D:
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.78
		materials[color] = mat
	return materials[color]

static func joint(parent: Node, pos := Vector3.ZERO, label := "Pivot") -> Node3D:
	var node := Node3D.new()
	node.name = label
	parent.add_child(node)
	node.position = pos
	return node

static func shape(parent: Node, form: String, pos: Vector3, size: Vector3, color: String, angles := Vector3.ZERO) -> MeshInstance3D:
	if not meshes.has(form):
		var mesh: PrimitiveMesh
		match form:
			"box":
				mesh = BoxMesh.new()
			"oval", "rock":
				var ball := SphereMesh.new()
				ball.radial_segments = 20 if form == "oval" else 8
				ball.rings = 10 if form == "oval" else 4
				mesh = ball
			_:
				var cylinder := CylinderMesh.new()
				cylinder.height = 1.0
				cylinder.top_radius = 0.5
				cylinder.bottom_radius = 0.5
				cylinder.radial_segments = 20
				cylinder.rings = 1
				if form == "pine":
					cylinder.radial_segments = 8
					cylinder.top_radius = 0.015
				if form == "cliff":
					cylinder.radial_segments = 9
					cylinder.bottom_radius = 0.29
				if form == "hex":
					cylinder.radial_segments = 6
				mesh = cylinder
		meshes[form] = mesh
	var part := MeshInstance3D.new()
	part.mesh = meshes[form]
	part.material_override = material(color)
	parent.add_child(part)
	part.position = pos
	part.rotation_degrees = angles
	part.scale = size
	return part

static func box(parent: Node, pos: Vector3, size: Vector3, color: String, angles := Vector3.ZERO) -> MeshInstance3D:
	return shape(parent, "box", pos, size, color, angles)

static func oval(parent: Node, pos: Vector3, size: Vector3, color: String, angles := Vector3.ZERO) -> MeshInstance3D:
	return shape(parent, "oval", pos, size, color, angles)

static func tube(parent: Node, pos: Vector3, size: Vector3, color: String, angles := Vector3.ZERO) -> MeshInstance3D:
	return shape(parent, "tube", pos, size, color, angles)

static func solid(parent: Node3D, pos: Vector3, size: Vector3, color := "", angles := Vector3.ZERO) -> StaticBody3D:
	if not color.is_empty():
		box(parent, pos, size, color, angles)
	var wall := StaticBody3D.new()
	# Position before entering the tree so the first physics tick sees
	# the final collider, including during a mine teleport or purchase.
	wall.position = pos
	wall.rotation_degrees = angles
	parent.add_child(wall)
	var collider := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = size
	collider.shape = hull
	wall.add_child(collider)
	return wall

static func batch(parent: Node3D, shadows := true) -> void:
	var groups := {}
	for item in parent.get_children():
		if item is MeshInstance3D:
			var key := ("flat" if item.scale.y < 0.1 else "") + str(item.mesh.get_instance_id()) + "/" + str(item.material_override.get_instance_id())
			if not groups.has(key):
				groups[key] = []
			groups[key].append(item)
	for group in groups.values():
		var draw := MultiMeshInstance3D.new()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = group[0].mesh
		multi.instance_count = group.size()
		draw.multimesh = multi
		draw.material_override = group[0].material_override
		if not shadows or group[0].scale.y < 0.1:
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in range(group.size()):
			multi.set_instance_transform(i, group[i].transform)
			group[i].free()
		parent.add_child(draw)

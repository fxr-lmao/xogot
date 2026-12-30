extends Node3D

const S = preload("res://world/shapes.gd")
const BLOCK_LIMIT := 180
@onready var pilot = $Pilot
@onready var ui = $HUD/Controls
@onready var blocks = $Blocks
var check := BoxShape3D.new()

func _ready() -> void:
	ui.player = pilot
	pilot.controls = ui
	ui.total = $Stars.get_child_count()
	check.size = Vector3.ONE * 0.984

func _physics_process(_delta: float) -> void:
	if ui.building:
		for point in ui.edit_taps:
			edit(point,ui.erasing)
	ui.edit_taps.clear()
	var chest: Vector3 = pilot.global_position + Vector3.UP * pilot.capsule.height * 0.5
	for item in $Stars.get_children():
		if item.taken:
			continue
		var offset: Vector3 = item.global_position - chest
		if absf(offset.y) < pilot.capsule.height*0.5 + 0.12 and Vector2(offset.x,offset.z).length() < 0.78:
			item.collect()
			ui.stars += 1
			if ui.stars == ui.total:
				ui.message("All %d stars collected!" % ui.total, 4.0)

func edit(pixel: Vector2, erase: bool) -> bool:
	var cam: Camera3D = pilot.camera
	var origin := cam.project_ray_origin(pixel)
	var end := origin + cam.project_ray_normal(pixel) * 30.0
	var physics := get_world_3d().direct_space_state
	var hit := physics.intersect_ray(PhysicsRayQueryParameters3D.create(origin,end,1))
	if hit.is_empty():
		return false
	var custom: bool = hit.collider.get_parent() == blocks
	if erase:
		if custom:
			hit.collider.free()
			return true
		ui.message("Only purple blocks can be removed")
		return false
	if blocks.get_child_count() >= BLOCK_LIMIT:
		ui.message("Block limit reached")
		return false
	var center: Vector3
	if custom:
		center = hit.collider.position + hit.normal.round()
	elif hit.normal.y > 0.99 and absf(hit.position.y) < 0.02:
		center = hit.position.round() + Vector3.UP*0.5
	else:
		ui.message("Start on flat ground or a purple block")
		return false
	if absf(center.x)>17 or absf(center.z)>19 or center.y>9 or center.y<0:
		ui.message("Outside the building area")
		return false
	if Vector2(center.x-pilot.spawn.x,center.z-pilot.spawn.z).length() < 1.5 and center.y<3:
		ui.message("Keep the start clear")
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = check
	query.transform = Transform3D(Basis.IDENTITY,center)
	query.collision_mask = 3
	if not physics.intersect_shape(query,1).is_empty():
		ui.message("Space occupied")
		return false
	for star in $Stars.get_children():
		if not star.taken and star.position.distance_to(center)<1.06:
			ui.message("Collect the star first")
			return false
	var block := StaticBody3D.new()
	blocks.add_child(block)
	block.position = center
	var wall := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	cube.size = Vector3.ONE
	wall.shape = cube
	block.add_child(wall)
	S.box(block,Vector3.ZERO,Vector3.ONE*0.996,"754fc3")
	S.box(block,Vector3.UP*0.41,Vector3(1,0.18,1),"b8a0ff")
	S.box(block,Vector3.UP*0.28,Vector3(1,0.064,1),"493493")
	return true

extends RefCounted

# Cell coordinates refer to the centre of the TOP face, in metres.
const LIMIT := 24
const HEIGHT := 7
const MAX_BLOCKS := 480
const MAX_CROPS := 72
const GROW := 24.0
const SPAWN := Vector3(0,0.015,5)
const TREES := [Vector3i(-5,0,3),Vector3i(-7,0,0),Vector3i(7,0,-1),Vector3i(-7,0,6),Vector3i(8,0,4)]
const ROCKS := [Vector3i(5,0,1),Vector3i(-5,0,-1),Vector3i(6,0,5),Vector3i(-8,0,4)]
const SIDES := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
const SOLID := ["turf","brick","plank"]

static func core(c: Vector3i) -> bool:
	return c.y==0 and absi(c.x)<=10 and absi(c.z)<=8 and absi(c.x)+absi(c.z)<=15

static func protected(c: Vector3i) -> bool:
	var foot := Vector3i(c.x,0,c.z)
	# Keep the spawn, gate plaza, path and renewing deposits accessible.
	return (absi(c.x)<=8 and c.z<=-4 and c.z>=-8) or (absi(c.x)<=1 and c.z>=-3 and c.z<=6) or foot in TREES or foot in ROCKS

static func below(c: Vector3i,blocks: Dictionary) -> String:
	return "turf" if core(c) else blocks.get(c,"")

static func supported(c: Vector3i,kind: String,blocks: Dictionary) -> bool:
	if absi(c.x)>LIMIT or absi(c.z)>LIMIT or c.y<0 or c.y>HEIGHT:
		return false
	if protected(c) or core(c) or blocks.has(c):
		return false
	if c.y==0:
		if kind in SOLID:
			for side in SIDES:
				if below(c+side,blocks) in SOLID:
					return true
		return false
	return below(c+Vector3i.DOWN,blocks) in SOLID

static func fertile(c: Vector3i,blocks: Dictionary) -> bool:
	return not protected(c) and below(c,blocks)=="turf" and not blocks.has(c+Vector3i.UP)

static func connected_after_removal(c: Vector3i,blocks: Dictionary) -> bool:
	if c.y!=0:
		return true
	# Search from each adjacent deck section back to the permanent island.
	for side in SIDES:
		var root: Vector3i = c+side
		if not blocks.has(root):
			continue
		var stack := [root]
		var seen := {c:true,root:true}
		var attached := false
		while not stack.is_empty() and not attached:
			var cell: Vector3i = stack.pop_back()
			for offset in SIDES:
				var other: Vector3i = cell+offset
				if core(other):
					attached = true
					break
				if blocks.has(other) and not seen.has(other):
					seen[other] = true
					stack.append(other)
		if not attached:
			return false
	return true

static func _valid(row) -> bool:
	if not row is Array or row.size()!=4:
		return false
	for i in range(3):
		var n = row[i]
		if not (n is int or n is float) or absf(n)>LIMIT or n!=floor(n):
			return false
	return row[1]>=0 and row[1]<=HEIGHT

static func restore_blocks(rows: Array) -> Dictionary:
	var blocks := {}
	var pending := {}
	for row in rows.slice(0,MAX_BLOCKS):
		if _valid(row) and (row[3] in SOLID or row[3] in ["lamp","mill"]):
			pending[Vector3i(row[0],row[1],row[2])] = row[3]
	# Removing and rebuilding a bridge can change insertion order.
	while not pending.is_empty():
		var count := pending.size()
		for c in pending.keys():
			if supported(c,pending[c],blocks):
				blocks[c] = pending[c]
				pending.erase(c)
		if pending.size()==count:
			break
	return blocks

static func restore_crops(rows: Array,blocks: Dictionary) -> Dictionary:
	var crops := {}
	for row in rows.slice(0,MAX_CROPS):
		if not _valid(row) or not (row[3] is int or row[3] is float):
			continue
		var c := Vector3i(row[0],row[1],row[2])
		if fertile(c,blocks) and row[3]>=0 and row[3]<=GROW:
			crops[c] = float(row[3])
	return crops

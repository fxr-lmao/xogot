extends RefCounted

# Cell coordinates refer to the centre of the TOP face, in metres.
const LIMIT := 24
const HEIGHT := 7
const MAX_BLOCKS := 480
const MAX_CROPS := 72
const GROW := {"seed":24.0,"carrot_seed":40.0,"potato_seed":55.0,"bell_seed":70.0,"kite_seed":95.0,"moon_seed":120.0}
const PRODUCE := {"seed":"wheat","carrot_seed":"carrot","potato_seed":"potato","bell_seed":"bell","kite_seed":"kitefruit","moon_seed":"moonpod"}
const SAPLING_TIME := 180.0
const FRUIT_TIME := 60.0
const SAPLINGS := ["sapling","cherry_pit"]
const MAX_TREES := 24
const GATE := Vector3(0,0,-22)
const MARKET_GATE := Vector3(0,0,10)
const SPAWN_TILE := Vector3i(0,0,5)
const SPAWN := Vector3(0,0.015,5)
const TREES := [Vector3i(-5,0,3)]
const ROCKS := [Vector3i(5,0,1),Vector3i(-5,0,-1),Vector3i(6,0,5),Vector3i(-8,0,4)]
const SIDES := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
const SOLID := ["turf","brick","plank"]

static func core(c: Vector3i) -> bool:
	return c.y==0 and absi(c.x)<=10 and absi(c.z)<=8 and absi(c.x)+absi(c.z)<=15

static func islet(c: Vector3i) -> bool:
	var z := absi(c.z-int(GATE.z))
	return absi(c.x)<=4 and z<=4 and absi(c.x)+z<=7

static func protected(c: Vector3i) -> bool:
	return (c.x==SPAWN_TILE.x and c.z==SPAWN_TILE.z) or islet(c)

static func below(c: Vector3i,blocks: Dictionary,holes: Dictionary) -> String:
	return "turf" if core(c) and not holes.has(c) else blocks.get(c,"")

static func supported(c: Vector3i,kind: String,blocks: Dictionary,holes: Dictionary) -> bool:
	if absi(c.x)>LIMIT or absi(c.z)>LIMIT or c.y<0 or c.y>HEIGHT:
		return false
	if protected(c) or below(c,blocks,holes)!="":
		return false
	if c.y==0:
		if kind in SOLID:
			for side in SIDES:
				if below(c+side,blocks,holes) in SOLID:
					return true
		return false
	return below(c+Vector3i.DOWN,blocks,holes) in SOLID

static func fertile(c: Vector3i,blocks: Dictionary,holes: Dictionary) -> bool:
	return not protected(c) and below(c,blocks,holes)=="turf" and not blocks.has(c+Vector3i.UP)

static func connected_after_removal(c: Vector3i,blocks: Dictionary,holes: Dictionary) -> bool:
	if c.y!=0:
		return true
	# Search from each adjacent deck section back to intact ground.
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
				if other!=c and core(other) and not holes.has(other):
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

static func restore_holes(rows: Array) -> Dictionary:
	var holes := {}
	for row in rows.slice(0,357):
		if _valid(row):
			var c := Vector3i(row[0],row[1],row[2])
			if core(c) and not protected(c):
				holes[c] = true
	return holes

static func restore_blocks(rows: Array,holes: Dictionary) -> Dictionary:
	var blocks := {}
	var pending := {}
	for row in rows.slice(0,MAX_BLOCKS):
		if _valid(row) and (row[3] in SOLID or row[3] in ["lamp","mill"]):
			pending[Vector3i(row[0],row[1],row[2])] = row[3]
	# Removing and rebuilding a bridge can change insertion order.
	while not pending.is_empty():
		var count := pending.size()
		for c in pending.keys():
			if supported(c,pending[c],blocks,holes):
				blocks[c] = pending[c]
				pending.erase(c)
		if pending.size()==count:
			break
	return blocks

static func restore_crops(rows: Array,blocks: Dictionary,holes: Dictionary) -> Dictionary:
	var crops := {}
	for row in rows.slice(0,MAX_CROPS):
		if not _valid(row) or not row[3] is Dictionary:
			continue
		var id = row[3].get("id")
		var left = row[3].get("left")
		if not GROW.has(id) or not (left is float or left is int):
			continue
		var c := Vector3i(row[0],row[1],row[2])
		if fertile(c,blocks,holes) and left>=0 and left<=GROW[id]:
			crops[c] = {"id":id,"left":float(left)}
	return crops

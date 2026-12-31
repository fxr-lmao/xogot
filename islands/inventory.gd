extends "res://mining/inventory.gd"

# Keep existing ore counters and tool progress when importing older islands.
# The other slots store island supplies. No copying between containers.
const Layout = preload("res://islands/layout.gd")
const MINERALS := ["aqua","amethyst","sunstone","ruby"]
const ITEMS := ["pick","log","stone","seed","wheat","turf","plank","brick","lamp","mill","aqua","amethyst","sunstone","ruby","sapling"]
const BAR := ["hand","seed","turf","plank","brick","lamp","mill","remove","sapling"]
const BLOCKS := ["turf","plank","brick"]
const PLACED := ["turf","plank","brick","lamp","mill"]
const NAMES := {
	"pick":"Pickaxe","log":"Cedar log","stone":"Stone","seed":"Wheat seed","wheat":"Wheat",
	"turf":"Grass block","plank":"Cedar plank","brick":"Slate brick","lamp":"Tide lantern",
	"mill":"Breeze mill","hand":"Gather","remove":"Break","sapling":"Sapling",
	"aqua":"Aquamarine","amethyst":"Amethyst","sunstone":"Sunstone","ruby":"Ruby"
}
const NOTES := {
	"pick":"Hold Mine at the Kite Island quarry. Upgrade in Tools.",
	"log":"Gather at a cedar. Cut into planks or make lanterns.",
	"stone":"Break pale boulders at home. Craft bricks and grass blocks.",
	"sapling":"Plant on open grass at home. A cedar grows in 36 seconds.",
	"seed":"Plant on grass. Each crop yields wheat and fresh seed.",
	"wheat":"Deliver to Pip or sell at the striped market stall.",
	"turf":"Extend the island at its edge. Supports crops and buildings.",
	"plank":"Build wooden paths, bridges and walls. Also used for mills.",
	"brick":"A strong stone building block. Also used for mills.",
	"lamp":"A glowing lantern made from a crystal. Set it on a block.",
	"mill":"Harvests and replants ripe wheat within four squares.",
}
const CRAFT := ["plank","turf","brick","lamp","mill"]
const COSTS := {
	"plank":{"log":1}, "turf":{"stone":1,"seed":1}, "brick":{"stone":1},
	"lamp":{"log":1,"aqua":1}, "mill":{"plank":6,"brick":4,"amethyst":1}
}
const YIELD_COUNT := {"plank":4,"turf":3,"brick":2,"lamp":1,"mill":1}
const SELL := {"sapling":5,"log":6,"stone":5,"wheat":18,"seed":2,"turf":3,"plank":2,"brick":3,"lamp":48,"mill":140}
const BUY := {"sapling":14,"seed":4,"turf":8,"log":16,"stone":12}
const ORDERS := [
	["Bakery run",{"wheat":3},95],
	["Dock repairs",{"plank":8,"brick":4},130],
	["Beacon festival",{"lamp":2,"wheat":2},220],
	["Sun tea",{"sunstone":1,"wheat":4},280],
	["Ruby sails",{"ruby":1,"plank":6},390]
]
var supplies := {"sapling":1,"seed":6,"turf":10,"plank":6}
var jobs := 0
var builds := {}
var crops := {Vector3i(2,0,3):0.0,Vector3i(3,0,3):0.0,Vector3i(2,0,2):10.0}
var holes := {}
var trees := {}
var rocks := {}
var quarry_timers := {}
var selected := "hand"

func _init() -> void:
	for c in Layout.TREES:
		trees[c] = 0.0
	for c in Layout.ROCKS:
		rocks[c] = true

func ore_limit(_level: int) -> int:
	return 9999

func storage_hint() -> String:
	return "Ore full    •    Open inventory   ›"

func first_hint() -> String:
	return "Open Inventory to craft with this crystal"

func title(id: String) -> String:
	return TOOLS[tool]+" pick" if id=="pick" else NAMES[id]

func amount(id: String) -> int:
	if id=="pick":
		return 1
	var i := MINERALS.find(id)
	return stock[i] if i>=0 else supplies.get(id,0)

func adjust(id: String, count: int) -> void:
	var i := MINERALS.find(id)
	if i>=0:
		stock[i] += count
	else:
		supplies[id] = amount(id)+count

func enough(cost: Dictionary) -> bool:
	for id in cost:
		if amount(id)<cost[id]:
			return false
	return true

func spend(cost: Dictionary) -> bool:
	if not enough(cost):
		return false
	for id in cost:
		adjust(id,-cost[id])
	return true

func craft(id: String) -> bool:
	if not COSTS.has(id) or not spend(COSTS[id]):
		return false
	adjust(id,YIELD_COUNT[id])
	return true

func order() -> Array:
	return ORDERS[jobs%ORDERS.size()]

func deliver(book) -> bool:
	var request := order()
	if not spend(request[1]):
		return false
	book.cash += request[2]
	jobs += 1
	return true

func unit_price(id: String) -> int:
	var i := MINERALS.find(id)
	return price(i,0.0) if i>=0 else SELL.get(id,0)

func trade(id: String, book, buy: bool, count: int) -> bool:
	if count<=0:
		return false
	if buy:
		if not BUY.has(id) or book.cash<BUY[id]*count:
			return false
		book.cash -= BUY[id]*count
		adjust(id,count)
	else:
		var unit := unit_price(id)
		if unit==0 or amount(id)<count:
			return false
		book.cash += unit*count
		adjust(id,-count)
	return true

func _rows(cells: Dictionary) -> Array:
	var rows := []
	for key in cells:
		rows.append([key.x,key.y,key.z,cells[key]])
	return rows

func pack() -> Dictionary:
	var data := super.pack()
	data.garden = {"supplies":supplies,"jobs":jobs,
		"builds":_rows(builds),"crops":_rows(crops),"holes":_rows(holes),
		"trees":_rows(trees),"rocks":_rows(rocks),"quarry":quarry_timers}
	return data

static func whole(n,limit: int) -> bool:
	return (n is int or n is float) and n>=0 and n<=limit and n==floor(n)

func restore(data) -> void:
	super.restore(data)
	if not data is Dictionary or not data.get("garden") is Dictionary:
		return
	var garden: Dictionary = data.garden
	if garden.get("supplies") is Dictionary:
		supplies.clear()
		for id in SELL:
			var n = garden.supplies.get(id,0)
			if whole(n,2147483647):
				supplies[id] = int(n)
	if whole(garden.get("jobs"),2147483647):
		jobs = int(garden.jobs)
	if garden.get("holes") is Array:
		holes = Layout.restore_holes(garden.holes)
	if garden.get("builds") is Array:
		builds = Layout.restore_blocks(garden.builds,holes)
		# Refund pieces inside the new portal islet when upgrading older saves.
		if not garden.has("holes"):
			for row in garden.builds.slice(0,Layout.MAX_BLOCKS):
				if Layout._valid(row) and Layout.islet(Vector3i(row[0],row[1],row[2])) and row[3] in PLACED:
					adjust(row[3],1)
	if garden.get("crops") is Array:
		crops = Layout.restore_crops(garden.crops,builds,holes)
	if garden.get("trees") is Array:
		trees.clear()
		for row in garden.trees.slice(0,Layout.MAX_TREES):
			if not Layout._valid(row) or not (row[3] is int or row[3] is float):
				continue
			var c := Vector3i(row[0],row[1],row[2])
			if Layout.fertile(c,builds,holes) and not crops.has(c) and row[3]>=0 and row[3]<=Layout.SAPLING_TIME:
				trees[c] = float(row[3])
	if garden.get("rocks") is Array:
		rocks.clear()
		for row in garden.rocks.slice(0,Layout.ROCKS.size()):
			if not Layout._valid(row):
				continue
			var c := Vector3i(row[0],row[1],row[2])
			if c in Layout.ROCKS and Layout.fertile(c,builds,holes) and not crops.has(c) and not trees.has(c):
				rocks[c] = true
	elif garden.get("cooldowns") is Dictionary:
		# In the first version, cleared home resources were on a respawn timer.
		for c in Layout.TREES+Layout.ROCKS:
			if garden.cooldowns.has(str(c.x)+"/"+str(c.z)):
				trees.erase(c)
				rocks.erase(c)
	if garden.get("quarry") is Dictionary:
		for key in garden.quarry:
			var seconds = garden.quarry[key]
			if (seconds is float or seconds is int) and seconds>0 and seconds<=60:
				quarry_timers[key] = float(seconds)

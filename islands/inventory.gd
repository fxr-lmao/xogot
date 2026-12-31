extends "res://mining/inventory.gd"

# Ore stacks are the very same counters used by deposits and freight.
# The other slots store island supplies. No copying between containers.
const MINERALS := ["aqua","amethyst","sunstone","ruby"]
const ITEMS := ["pick","log","stone","seed","wheat","turf","plank","brick","lamp","mill","aqua","amethyst","sunstone","ruby"]
const BAR := ["hand","seed","turf","plank","brick","lamp","mill","remove"]
const BLOCKS := ["turf","plank","brick"]
const PLACED := ["turf","plank","brick","lamp","mill"]
const NAMES := {
	"pick":"Pickaxe","log":"Cedar log","stone":"Stone","seed":"Wheat seed","wheat":"Wheat",
	"turf":"Grass block","plank":"Cedar plank","brick":"Slate brick","lamp":"Tide lantern",
	"mill":"Breeze mill","hand":"Gather","remove":"Reclaim",
	"aqua":"Aquamarine","amethyst":"Amethyst","sunstone":"Sunstone","ruby":"Ruby"
}
const NOTES := {
	"pick":"Equips automatically in Crystal Hollow. Upgrade it in Freight.",
	"log":"Gather at a cedar. Cut into planks or make lanterns.",
	"stone":"Break pale boulders at home. Craft bricks and grass blocks.",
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
const SELL := {"log":6,"stone":5,"wheat":18,"seed":2,"turf":3,"plank":2,"brick":3,"lamp":48,"mill":140}
const BUY := {"seed":4,"turf":8,"log":16,"stone":12}
const ORDERS := [
	["Bakery run",{"wheat":3},95],
	["Dock repairs",{"plank":8,"brick":4},130],
	["Beacon festival",{"lamp":2,"wheat":2},220],
	["Sun tea",{"sunstone":1,"wheat":4},280],
	["Ruby sails",{"ruby":1,"plank":6},390]
]
var supplies := {"seed":6,"turf":10,"plank":6}
var jobs := 0
var builds := {}
var crops := {Vector3i(2,0,3):0.0,Vector3i(3,0,3):0.0,Vector3i(2,0,2):10.0}
var cooldowns := {}
var selected := "hand"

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

func unit_price(id: String, book) -> int:
	var i := MINERALS.find(id)
	return price(i,book.rate()) if i>=0 else SELL.get(id,0)

func trade(id: String, book, buy: bool, count: int) -> bool:
	if count<=0:
		return false
	if buy:
		if not BUY.has(id) or book.cash<BUY[id]*count:
			return false
		book.cash -= BUY[id]*count
		adjust(id,count)
	else:
		var unit := unit_price(id,book)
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
		"builds":_rows(builds),"crops":_rows(crops),"cooldowns":cooldowns}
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
	if garden.get("cooldowns") is Dictionary:
		for id in garden.cooldowns:
			var seconds = garden.cooldowns[id]
			if (seconds is float or seconds is int) and seconds>0 and seconds<=60:
				cooldowns[id] = float(seconds)
	# Validate coordinates and occupancy using the same rules as live placement.
	var layout = preload("res://islands/layout.gd")
	if garden.get("builds") is Array:
		builds = layout.restore_blocks(garden.builds)
	if garden.get("crops") is Array:
		crops = layout.restore_crops(garden.crops,builds)

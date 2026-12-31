extends "res://mining/inventory.gd"

const Layout = preload("res://islands/layout.gd")
const MINERALS := ["aqua","amethyst","sunstone","ruby"]
const ITEMS := [
	"pick","log","stone","sapling","cherry_pit",
	"seed","carrot_seed","potato_seed","wheat","carrot",
	"potato","cherry","turf","plank","brick",
	"lamp","mill","aqua","amethyst","sunstone","ruby"
]
const BAR := ["hand","seed","turf","plank","brick","lamp","mill","remove","sapling"]
const BLOCKS := ["turf","plank","brick"]
const PLACED := ["turf","plank","brick","lamp","mill"]
const NAMES := {
	"carrot_seed":"Carrot seed","potato_seed":"Potato seed","cherry_pit":"Cherry tree",
	"carrot":"Carrot","potato":"Potato","cherry":"Cherry",
	"pick":"Pickaxe","log":"Cedar log","stone":"Stone","seed":"Wheat seed","wheat":"Wheat",
	"turf":"Grass block","plank":"Cedar plank","brick":"Slate brick","lamp":"Tide lantern",
	"mill":"Breeze mill","hand":"Gather","remove":"Break","sapling":"Sapling",
	"aqua":"Aquamarine","amethyst":"Amethyst","sunstone":"Sunstone","ruby":"Ruby"
}
const NOTES := {
	"pick":"Hold Mine at Sunrise Quarry. Visit the forge for upgrades.",
	"carrot_seed":"Plant on grass. Carrots ripen in 40 seconds.",
	"potato_seed":"Plant on grass. Potatoes ripen in 55 seconds.",
	"cherry_pit":"Grows in 3 minutes. Pick 3 cherries every minute without replanting.",
	"carrot":"Take fresh carrots to the Exchange or fill an order.",
	"potato":"Sell at the Exchange or save for Pip’s deliveries.",
	"cherry":"Sweet fruit from your orchard. More will grow on the same tree.",
	"log":"Gather at a cedar. Cut into planks or make lanterns.",
	"stone":"Break pale boulders at home. Craft bricks and grass blocks.",
	"sapling":"Grows in 3 minutes. Chop for 3 logs and 1 or 2 saplings.",
	"seed":"Ripens in 24 seconds. Harvest for wheat and 0–2 seeds.",
	"wheat":"Deliver to Pip or sell at the striped market stall.",
	"turf":"Extend the island at its edge. Supports crops and buildings.",
	"plank":"Build wooden paths, bridges and walls. Also used for mills.",
	"brick":"A strong stone building block. Also used for mills.",
	"lamp":"A glowing lantern made from a crystal. Set it on a block.",
	"mill":"Harvests crops within four squares and uses one seed to replant.",
}
const CRAFT := ["plank","turf","brick","lamp","mill"]
const COSTS := {
	"plank":{"log":1}, "turf":{"stone":1,"seed":1}, "brick":{"stone":1},
	"lamp":{"log":1,"aqua":1}, "mill":{"plank":6,"brick":4,"amethyst":1}
}
const YIELD_COUNT := {"plank":4,"turf":3,"brick":2,"lamp":1,"mill":1}
const SELL := {"carrot":25,"potato":36,"cherry":15,"carrot_seed":5,"potato_seed":8,"cherry_pit":75,"sapling":5,"log":6,"stone":5,"wheat":18,"seed":2,"turf":3,"plank":2,"brick":3,"lamp":48,"mill":140}
const BUY := {"carrot_seed":12,"potato_seed":20,"cherry_pit":160,"sapling":14,"seed":4,"turf":8,"log":16,"stone":12}
const ORDERS := [
	["Bakery run",{"wheat":3},95],
	["Garden soup",{"carrot":2,"potato":2},185],
	["Cherry pie",{"cherry":3,"wheat":2},155],
	["Dock repairs",{"plank":8,"brick":4},130],
	["Beacon festival",{"lamp":2,"wheat":2},220],
	["Sun tea",{"sunstone":1,"wheat":4},280],
	["Ruby sails",{"ruby":1,"plank":6},390]
]
var supplies := {"turf":10,"plank":6}
var bar := BAR.duplicate()
var jobs := 0
var builds := {}
var crops := {}
var cherries := {}
var damage := {}
var holes := {}
var trees := {}
var rocks := {}
var quarry_timers := {}
var selected := "hand"

func _init() -> void:
	for c in [Vector3i(2,0,3),Vector3i(3,0,3),Vector3i(2,0,2)]:
		crops[c] = {"id":"seed","left":0.0}
	for c in Layout.TREES:
		trees[c] = 0.0
	for c in Layout.ROCKS:
		rocks[c] = true

func ore_limit(_level: int) -> int:
	return 9999

static func seed_count(roll: int) -> int:
	# A roll is an integer from 0 through 99, including both endpoints.
	return 0 if roll<5 else (1 if roll<70 else 2)

static func sapling_count(roll: int) -> int:
	return 2 if roll<10 else 1

static func selectable(id: String) -> bool:
	return id in BAR or id in Layout.GROW or id in Layout.SAPLINGS

func select(id: String) -> void:
	selected = id
	if id in Layout.GROW:
		bar[1] = id
	elif id in Layout.SAPLINGS:
		bar[8] = id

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
		"trees":_rows(trees),"rocks":_rows(rocks),"quarry":quarry_timers,
		"fruit":_rows(cherries),"damage":damage,"slots":[bar[1],bar[8]]}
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
			var n = garden.supplies.get(id)
			if whole(n,2147483647):
				supplies[id] = int(n)
	if whole(garden.get("jobs"),2147483647):
		jobs = int(garden.jobs)
	if garden.get("holes") is Array:
		holes = Layout.restore_holes(garden.holes)
	if garden.get("builds") is Array:
		builds = Layout.restore_blocks(garden.builds,holes)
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
	if garden.get("fruit") is Array:
		for row in garden.fruit.slice(0,Layout.MAX_TREES):
			if not Layout._valid(row) or not (row[3] is int or row[3] is float):
				continue
			var c := Vector3i(row[0],row[1],row[2])
			if trees.has(c) and row[3]>=0 and row[3]<=Layout.FRUIT_TIME:
				cherries[c] = float(row[3])
	if garden.get("slots") is Array and garden.slots.size()==2:
		if garden.slots[0] in Layout.GROW and garden.slots[1] in Layout.SAPLINGS:
			bar[1] = garden.slots[0]
			bar[8] = garden.slots[1]
	if garden.get("damage") is Dictionary:
		for key in garden.damage:
			if whole(garden.damage[key],9):
				damage[key] = int(garden.damage[key])
	if garden.get("quarry") is Dictionary:
		for key in garden.quarry:
			var seconds = garden.quarry[key]
			if (seconds is float or seconds is int) and seconds>0 and seconds<=60:
				quarry_timers[key] = float(seconds)

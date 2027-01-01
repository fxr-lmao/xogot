extends "res://mining/inventory.gd"

const Layout = preload("res://islands/layout.gd")
const MINERALS := ["aqua","amethyst","sunstone","ruby"]
const ITEMS := [
	"axe","pick","log","stone","sapling","cherry_pit",
	"seed","carrot_seed","potato_seed","wheat","carrot",
	"potato","cherry","turf","plank","brick",
	"lamp","mill","aqua","amethyst","sunstone","ruby",
	"bell_seed","bell","kite_seed","kitefruit","moon_seed","moonpod"
]
const BAR_SIZE := 9
const BLOCKS := ["turf","plank","brick"]
const PLACED := ["turf","plank","brick","lamp","mill"]
const NAMES := {
	"bell_seed":"Bell seed","bell":"Honeybell","kite_seed":"Kite seed","kitefruit":"Kitefruit",
	"moon_seed":"Moon seed","moonpod":"Moonpod",
	"carrot_seed":"Carrot seed","potato_seed":"Potato seed","cherry_pit":"Cherry tree",
	"carrot":"Carrot","potato":"Potato","cherry":"Cherry",
	"pick":"Pickaxe","log":"Cedar log","stone":"Stone","seed":"Wheat seed","wheat":"Wheat",
	"turf":"Grass block","plank":"Cedar plank","brick":"Slate brick","lamp":"Tide lantern",
	"mill":"Breeze mill","axe":"Axe","remove":"Break","sapling":"Sapling",
	"aqua":"Aquamarine","amethyst":"Amethyst","sunstone":"Sunstone","ruby":"Ruby"
}
const NOTES := {
	"axe":"Hold Chop near a cedar. Use its logs to craft a pick and bridge planks.",
	"bell_seed":"Honeybells grow on curved stems in 70 seconds. Pick the hanging bells.",
	"bell":"Golden nectar bells. Sell them or use them for the final workshop upgrade.",
	"kite_seed":"A climbing vine. Its paper-thin sails fill with fruit in 95 seconds.",
	"kitefruit":"A winged fruit. Sell it or combine it with amethyst to grow Moonpods.",
	"moon_seed":"A moonlit rosette. Its glowing pod opens in 2 minutes.",
	"moonpod":"A rare floating seed pearl. Bring it to the Exchange for a premium.",

	"pick":"Craft from one cedar log at the table. Hold Mine at Sunrise Quarry. Visit the forge for upgrades.",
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
const STATIONS := ["Blueprint table","Carpenter’s bench","Crystal workshop"]
const UPGRADE_TIME := [180.0,480.0]
const UPGRADE_COST := [{"log":3,"stone":6},{"plank":12,"brick":8,"amethyst":2,"bell":3}]
const CRAFT := ["plank","pick","turf","brick","lamp","mill","moon_seed"]
const TIER := {"plank":1,"pick":1,"turf":1,"brick":2,"lamp":2,"mill":3,"moon_seed":3}
const COSTS := {
	"plank":{"log":1}, "pick":{"log":1}, "turf":{"stone":1,"seed":1}, "brick":{"stone":1},
	"lamp":{"log":1,"aqua":1}, "mill":{"plank":6,"brick":4,"amethyst":1},
	"moon_seed":{"kitefruit":2,"amethyst":1}
}
const YIELD_COUNT := {"plank":5,"pick":1,"turf":3,"brick":2,"lamp":1,"mill":1,"moon_seed":2}
const SELL := {"bell_seed":8,"bell":58,"kite_seed":12,"kitefruit":82,"moon_seed":48,"moonpod":240,"carrot":25,"potato":36,"cherry":15,"carrot_seed":5,"potato_seed":8,"cherry_pit":75,"sapling":5,"log":6,"stone":5,"wheat":18,"seed":2,"turf":3,"plank":2,"brick":3,"lamp":48,"mill":140}
const BUY := {"bell_seed":30,"kite_seed":45,"carrot_seed":12,"potato_seed":20,"cherry_pit":160,"sapling":14,"seed":4,"turf":8,"log":16,"stone":12}
const ORDERS := [
	["Bakery run",{"wheat":3},95],
	["Garden soup",{"carrot":2,"potato":2},185],
	["Cherry pie",{"cherry":3,"wheat":2},155],
	["Dock repairs",{"plank":8,"brick":4},130],
	["Beacon festival",{"lamp":2,"wheat":2},220],
	["Sun tea",{"sunstone":1,"wheat":4},280],
	["Garden chimes",{"bell":3,"kitefruit":2},475],
	["Midnight mail",{"moonpod":2,"cherry":3},650],
	["Ruby sails",{"ruby":1,"plank":6},390]
]
var supplies := {"axe":1}
var bar := ["axe"]
var tier := 1
var upgrade_left := 0.0
var bench_at := Vector3i(-3,0,-2)
var jobs := 0
var builds := {}
var crops := {}
var cherries := {}
var damage := {}
var holes := {}
var trees := {}
var rocks := {}
var quarry_timers := {}
var selected := "axe"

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
	return id in ["axe","pick"] or id in PLACED or id in Layout.GROW or id in Layout.SAPLINGS

func owned() -> Array:
	return ITEMS.filter(func(id): return amount(id)>0)

func update_bar() -> void:
	bar = bar.filter(func(id): return selectable(id) and amount(id)>0)
	for id in ITEMS:
		if bar.size()>=BAR_SIZE:
			break
		if selectable(id) and amount(id)>0 and not bar.has(id):
			bar.append(id)

func select(id: String) -> bool:
	if id!="remove":
		if not selectable(id) or amount(id)<=0:
			return false
		if not bar.has(id):
			if bar.size()>=BAR_SIZE:
				bar.pop_back()
			bar.append(id)
	selected = id
	return true

func at_bench(c: Vector3i) -> bool:
	return c.z==bench_at.z and absi(c.x-bench_at.x)<=1

func start_upgrade() -> bool:
	if tier>=STATIONS.size() or upgrade_left>0 or not spend(UPGRADE_COST[tier-1]):
		return false
	upgrade_left = UPGRADE_TIME[tier-1]
	return true

func advance_upgrade(dt: float) -> bool:
	if upgrade_left<=0:
		return false
	upgrade_left = maxf(0,upgrade_left-dt)
	if upgrade_left>0:
		return false
	tier += 1
	return true

func title(id: String) -> String:
	return TOOLS[tool]+" pick" if id=="pick" else NAMES[id]

func amount(id: String) -> int:
	var i := MINERALS.find(id)
	return stock[i] if i>=0 else supplies.get(id,0)

func adjust(id: String, count: int) -> void:
	var i := MINERALS.find(id)
	if i>=0:
		stock[i] += count
	else:
		var total := amount(id)+count
		if total>0:
			supplies[id] = total
		else:
			supplies.erase(id)
		if selectable(id):
			update_bar()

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
	if not COSTS.has(id) or TIER[id]>tier or (id=="pick" and amount(id)>0) or not spend(COSTS[id]):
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
		"fruit":_rows(cherries),"damage":damage,"bar":bar,"tier":tier,
		"upgrade":upgrade_left,"table":[bench_at.x,bench_at.z]}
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
			if whole(n,2147483647) and n>0:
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
	supplies.axe = 1
	# Existing harvest saves always owned a pick. Fresh saves must craft one.
	if not garden.has("tier") or (garden.get("supplies") is Dictionary and garden.supplies.get("pick",0)==1) or tool>0:
		supplies.pick = 1
	if whole(garden.get("tier"),STATIONS.size()) and garden.tier>0:
		tier = int(garden.tier)
	var seconds_left = garden.get("upgrade")
	if tier<STATIONS.size() and (seconds_left is float or seconds_left is int) and seconds_left>0 and seconds_left<=UPGRADE_TIME[tier-1]:
		upgrade_left = float(seconds_left)
	var desk = garden.get("table")
	if desk is Array and desk.size()==2 and Layout._valid([desk[0],0,desk[1],true]):
		var pos := Vector3i(desk[0],0,desk[1])
		if Layout.core(pos) and not Layout.protected(pos):
			bench_at = pos
	bar = ["axe"]
	if garden.get("bar") is Array:
		for id in garden.bar.slice(0,BAR_SIZE):
			if id is String and selectable(id) and amount(id)>0 and not bar.has(id) and bar.size()<BAR_SIZE:
				bar.append(id)
	update_bar()
	if garden.get("damage") is Dictionary:
		for key in garden.damage:
			if whole(garden.damage[key],9):
				damage[key] = int(garden.damage[key])
	if garden.get("quarry") is Dictionary:
		for key in garden.quarry:
			var seconds = garden.quarry[key]
			if (seconds is float or seconds is int) and seconds>0 and seconds<=60:
				quarry_timers[key] = float(seconds)

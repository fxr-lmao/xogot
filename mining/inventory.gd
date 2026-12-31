extends RefCounted

# Colours run from the deep base of a crystal to its bright crown.
const ORES := [
	["Aquamarine",3,20,11.0,"007cd4","20e3ff","baffff"],
	["Amethyst",6,55,16.0,"6212bc","c777ff","ffdbff"],
	["Sunstone",6,75,21.0,"ee5712","ffbf26","fff8ac"],
	["Ruby",9,130,28.0,"aa073b","ff4264","ffd5bd"],
]
const TOOLS := ["Steel","Gold","Prism"]
const METAL := ["d6edff","ffc32d","4fffee"]
const PERIOD := [0.86,0.68,0.54]
const PICK_COST := [0,150,1200]
const REQUIRED := [0,4,12]
const CAPACITY := [8,18,36]
const BAG_COST := [0,200,1800]

var stock := [0,0,0,0]
var tool := 0
var backpack := 0
var mined := 0

func size() -> int:
	var total := 0
	for amount in stock:
		total += amount
	return total

func ore_limit(level: int) -> int:
	return CAPACITY[level]

func full() -> bool:
	return size() >= ore_limit(backpack)

func storage_hint() -> String:
	return "Bag full    •    Open bag   ›"

func first_hint() -> String:
	return "Open Bag to load your first truck"

func collect(kind: int) -> bool:
	if full() or kind < 0 or kind >= ORES.size():
		return false
	stock[kind] += 1
	mined += 1
	return true

# The airport pays more for minerals as its freight operation grows.
func price(kind: int, rate: float) -> int:
	return ORES[kind][2] * (1+floori(rate/10.0))

func value(rate: float) -> int:
	var total := 0
	for i in range(stock.size()):
		total += stock[i]*price(i,rate)
	return total

func sell(account) -> int:
	var money := value(account.rate())
	stock.fill(0)
	account.cash += money
	return money

func upgrade(account, is_pick: bool) -> bool:
	var next := (tool if is_pick else backpack)+1
	var prices := PICK_COST if is_pick else BAG_COST
	if next >= prices.size() or account.cash < prices[next]:
		return false
	if is_pick and mined < REQUIRED[next]:
		return false
	account.cash -= prices[next]
	if is_pick:
		tool = next
	else:
		backpack = next
	return true

func pack() -> Dictionary:
	return {"stock":stock,"tool":tool,"bag":backpack,"mined":mined}

func restore(data) -> void:
	# A pre-mining save or invalid optional section gets a fresh kit.
	if not data is Dictionary:
		return
	var items = data.get("stock")
	if not items is Array or items.size()!=ORES.size():
		return
	for number in items+[data.get("tool"),data.get("bag"),data.get("mined")]:
		if not (number is int or number is float) or number < 0 or number != floor(number) or number>2147483647:
			return
	if data.tool >= TOOLS.size() or data.bag >= CAPACITY.size():
		return
	var total := 0
	for n in items:
		total += int(n)
	if total>ore_limit(int(data.bag)) or total>data.mined or data.mined<REQUIRED[int(data.tool)]:
		return
	for i in range(items.size()):
		stock[i] = int(items[i])
	tool = int(data.tool)
	backpack = int(data.bag)
	mined = int(data.mined)

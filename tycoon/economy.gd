extends RefCounted

# Each column belongs to one floor switch. Advance independently, with no
# random rewards. A dropped parcel stores its actual value at every stage.
const LANES := [
	[
		["starter", "Dropper I", 0, "Aquamarine  +$10"],
		["heavy", "Heavy dropper", 320, "Sunstone  +$30"],
		["twin", "Twin cargo", 5400, "New cargo value ×2"],
	],
	[
		["parcel", "Dropper II", 40, "Amethyst  +$15"],
		["priority", "Priority freight", 1600, "Loading belt + payout ×2"],
		["fleet", "Air freight", 48000, "Dispatch payout ×2"],
	],
	[
		["scanner", "Upgrader ×2", 120, "Every scanned crystal doubles in value"],
		["press", "Gold press ×2", 1100, "Gold plating doubles value again"],
		["plasma", "Plasma gate ×3", 12500, "Plasma triples cargo value"],
	],
	[
		["fast", "Fast belt", 240, "50% faster belt and droppers"],
		["boost", "Super belt", 3600, "50% faster belt and droppers"],
		["hyper", "Hyper belt", 24000, "50% faster belt and droppers"],
	]
]
const DROPS := ["starter","parcel","heavy"]
const VALUES := [10,15,30]
const GATES := ["scanner","press","plasma"]
const MULT := [2,2,3]
const MOTORS := ["fast","boost","hyper"]
const SAVE := "user://freight-v1.json"
const STAR_BONUS := 5
const COUNT := 12
const Inventory = preload("res://mining/inventory.gd")
const Freight = preload("res://tycoon/freight.gd")
var bag := Inventory.new()
var truck := Freight.new()
var bosses := 0
var levels := [0,0,0,0]
var bought := {}
var cash := 0
var stars := []
var audio_on := true
var sold := 0
var astronaut := false
var style := 0
var sensitivity := 1
var zoom := 1
var veins := []

static func _option(value, upper: int, fallback: int) -> int:
	if (value is int or value is float) and value>=0 and value<=upper and value==floor(value):
		return int(value)
	return fallback

func offer(lane: int) -> Array:
	if levels[lane] >= LANES[lane].size():
		return []
	var item: Array = LANES[lane][levels[lane]]
	if item[0]=="heavy" and bosses==2:
		item = item.duplicate()
		item[3] = "Ruby  +$50"
	return item

func buy(lane: int) -> bool:
	var next := offer(lane)
	if next.is_empty() or cash < next[2]:
		return false
	cash -= int(next[2])
	bought[next[0]] = true
	levels[lane] += 1
	return true

func mineral(source: int) -> int:
	return 3 if source==2 and bosses==2 else source

func freight_multiplier() -> int:
	return 3 if bosses>=1 else 2

func crate_value(source: int) -> int:
	var base: int = 50 if mineral(source)==3 else VALUES[source]
	return base * (2 if bought.has("twin") else 1)

func payout(value: int) -> int:
	return value * (2 if bought.has("priority") else 1) * (2 if bought.has("fleet") else 1)

func production() -> float:
	return pow(1.5, levels[3])

func rate() -> float:
	var sum := 0
	for i in range(3):
		if bought.has(DROPS[i]):
			sum += crate_value(i)
	for i in range(3):
		if bought.has(GATES[i]):
			sum *= MULT[i]
	return payout(sum) * production() / 2.0

static func money(value: int) -> String:
	var s := str(value)
	var at := s.length()-3
	while at > 0:
		s = s.insert(at,",")
		at -= 3
	return "$" + s

func store(path: String = SAVE) -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify({"version":1,"levels":levels,"cash":cash,
		"stars":stars,"audio":audio_on,"sold":sold,"mining":bag.pack(),
		"truck":truck.pack(),"bosses":bosses,
		"style":style,"astronaut":astronaut,"sensitivity":sensitivity,"zoom":zoom,"veins":veins}))
	file.flush()
	var success := file.get_error() == OK
	file.close()
	if not success:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"), ProjectSettings.globalize_path(path)) == OK

func restore(path: String = SAVE) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return false
	var data = json.data
	if not data is Dictionary or data.get("version",0)!=1:
		return false
	var progress = data.get("levels",[])
	if not progress is Array or progress.size() != LANES.size():
		return false
	for n in progress:
		if not (n is float or n is int) or n<0 or n>3 or n!=floor(n):
			return false
	if not (data.get("cash") is float or data.get("cash") is int) or data.cash<0:
		return false
	if not data.get("stars") is Array or not data.get("audio") is bool:
		return false
	if not (data.get("sold") is float or data.get("sold") is int):
		return false
	bought.clear()
	for i in range(LANES.size()):
		levels[i] = int(progress[i])
		for j in range(levels[i]):
			bought[LANES[i][j][0]] = true
	cash = int(data.cash)
	sold = int(data.sold)
	stars = data.stars.duplicate()
	audio_on = data.audio
	bag = bag.get_script().new()
	bag.restore(data.get("mining"))
	truck = Freight.new()
	truck.restore(data.get("truck"))
	bosses = _option(data.get("bosses"),2,0)
	astronaut = data.get("astronaut",false) == true
	style = _option(data.get("style"),preload("res://player/suit.gd").PALETTES.size()-1,0)
	sensitivity = _option(data.get("sensitivity"),2,1)
	zoom = _option(data.get("zoom"),2,1)
	veins = data.veins if data.get("veins") is Array else []
	return true

extends RefCounted

# A load stays on the manifest until Dispatch actually pays for it.
# Reservations are only for the current conveyor pool. A fresh line can
# safely re-issue unpaid ore after a restart, even halfway through a trip.
const MODELS := ["Scout","Hauler","Titan"]
const CAPACITY := [12,36,80]
const COST := [0,600,6000]
const TRIP := 6.0
enum { LOADING, OUTBOUND, UNLOADING, RETURNING }
var tier := 0
var stock := [0,0,0,0]
var reserved := [0,0,0,0]
var state: int = LOADING
var remaining := 0.0

func size() -> int:
	return stock[0]+stock[1]+stock[2]+stock[3]

func space() -> int:
	return CAPACITY[tier]-size() if state==LOADING else 0

func transfer(bag) -> int:
	var moved := 0
	# If only part of a bag fits, ship the most valuable ore first.
	for i in range(stock.size()-1,-1,-1):
		var count := mini(space(),bag.stock[i])
		bag.stock[i] -= count
		stock[i] += count
		moved += count
	return moved

func upgrade(account) -> bool:
	if tier+1>=CAPACITY.size() or account.cash<COST[tier+1]:
		return false
	tier += 1
	account.cash -= COST[tier]
	return true

func send(account) -> bool:
	if state!=LOADING or size()==0 or account.rate()<=0:
		return false
	state = OUTBOUND
	remaining = TRIP
	return true

func advance(dt: float) -> void:
	if remaining<=0:
		return
	remaining = maxf(0,remaining-dt)
	if remaining==0:
		state = UNLOADING if state==OUTBOUND else LOADING

func reserve() -> int:
	if state==UNLOADING:
		for i in range(stock.size()-1,-1,-1):
			if stock[i]>reserved[i]:
				reserved[i] += 1
				return i
	return -1

func settle(kind: int) -> void:
	reserved[kind] -= 1
	stock[kind] -= 1
	if size()==0:
		state = RETURNING
		remaining = TRIP

func pack() -> Dictionary:
	return {"tier":tier,"stock":stock,"state":state,"remaining":remaining}

func restore(data) -> void:
	if not data is Dictionary or not data.get("stock") is Array or data.stock.size()!=stock.size():
		return
	var total := 0
	for n in data.stock+[data.get("tier"),data.get("state")]:
		if not (n is int or n is float) or n<0 or n>CAPACITY.back() or n!=floor(n):
			return
	if data.tier>=CAPACITY.size() or data.state>RETURNING:
		return
	for n in data.stock:
		total += int(n)
	if total>CAPACITY[int(data.tier)] or (data.state==RETURNING and total!=0):
		return
	if total==0 and int(data.state) in [OUTBOUND,UNLOADING]:
		return
	var left = data.get("remaining")
	if not (left is int or left is float) or left<0 or left>TRIP:
		return
	if (left>0)!=(int(data.state) in [OUTBOUND,RETURNING]):
		return
	tier = int(data.tier)
	state = int(data.state)
	remaining = float(left)
	for i in range(stock.size()):
		stock[i] = int(data.stock[i])

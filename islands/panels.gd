extends RefCounted

const Icons = preload("res://islands/icons.gd")
const Gate = preload("res://islands/gate.gd")
const Economy = preload("res://tycoon/economy.gd")
const Pack = preload("res://islands/inventory.gd")
const PAGES := ["Items","Craft","Freight","Orders"]
const TIPS := ["Build, plant and harvest","Mine and fight guardians","Trade with the couriers","Send ore by truck"]
const INK := Color("10263c")
const PANEL := Color("193751")
const TILE := Color("254762")
const PALE := Color("b1ccdf")
const FADED := Color("52728a")
const WHITE := Color("fff9e9")
const GREEN := Color("58edc3")
const ORANGE := Color("ffca55")
var page := "Items"
var item := "seed"
var recipe := "plank"
var ui
var game
var pack

func setup(host) -> void:
	ui = host
	game = ui.factory
	pack = game.account.bag

func frame() -> Rect2:
	return Rect2(ui.size*0.5-Vector2(455,319),Vector2(910,638))

func regions(map: bool) -> Dictionary:
	var p := frame().position
	var buttons := {"close":Rect2(p+Vector2(831,12),Vector2(68,62))}
	if map:
		for i in range(4):
			buttons[i] = Rect2(p+Vector2(32+i%2*431,108+floori(i/2.0)*225),Vector2(415,208))
		return buttons
	for i in range(PAGES.size()):
		buttons[PAGES[i]] = Rect2(p+Vector2(32+214*i,88),Vector2(202,51))
	match page:
		"Items":
			for i in range(Pack.ITEMS.size()):
				buttons["item_"+Pack.ITEMS[i]] = Rect2(p+Vector2(32+i%4*125,161+floori(i/4.0)*106),Vector2(117,98))
			if item in Pack.BAR or item=="pick" or item in Pack.MINERALS or item in ["log","stone"]:
				buttons.use = Rect2(p+Vector2(566,375),Vector2(292,49))
			if game.zone==game.MARKET:
				if Pack.BUY.has(item):
					buttons.buy = Rect2(p+Vector2(566,438),Vector2(292,52))
				if item!="pick":
					buttons.sell = Rect2(p+Vector2(566,502),Vector2(141,55))
					buttons.all = Rect2(p+Vector2(717,502),Vector2(141,55))
			else:
				buttons.market = Rect2(p+Vector2(566,490),Vector2(292,58))
		"Craft":
			for i in range(Pack.CRAFT.size()):
				buttons["recipe_"+Pack.CRAFT[i]] = Rect2(p+Vector2(32,161+85*i),Vector2(344,76))
			buttons.craft = Rect2(p+Vector2(422,497),Vector2(423,62))
		"Freight":
			for i in range(2):
				buttons[["sell_ore","load"][i]] = Rect2(p+Vector2(32+219*i,413),Vector2(209,61))
			buttons.send = Rect2(p+Vector2(32,486),Vector2(428,78))
			buttons.pick = Rect2(p+Vector2(482,163),Vector2(396,171))
			buttons.truck = Rect2(p+Vector2(482,353),Vector2(396,211))
		"Orders":
			buttons["deliver" if game.zone==game.MARKET else "market"] = Rect2(p+Vector2(485,479),Vector2(358,68))
	return buttons

func press(point: Vector2,map: bool) -> void:
	var areas := regions(map)
	if not frame().has_point(point) or areas.close.has_point(point):
		ui.close_panels()
		return
	for key in areas:
		if not areas[key].has_point(point):
			continue
		if map:
			ui.destination = key
		elif key in PAGES:
			page = key
			ui.toast_time = 0
		elif key.begins_with("item_"):
			item = key.trim_prefix("item_")
			ui.toast_time = 0
		elif key.begins_with("recipe_"):
			recipe = key.trim_prefix("recipe_")
			ui.toast_time = 0
		elif key=="use":
			if item in Pack.BAR:
				if game.zone==game.HOME:
					ui.close_panels()
					ui.bar_choice = item
				else:
					ui.destination = game.HOME
			else:
				page = "Craft" if item in ["log","stone"] else "Freight"
		elif key=="market":
			ui.destination = game.MARKET
		else:
			game.inventory_action(key,recipe if key=="craft" else item)
		return

func _left(at: Vector2,label: String,px: int,col:=WHITE) -> void:
	ui.draw_string(ui.face,at+Vector2(0,px*0.35),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _button(area: Rect2,label: String,col:=GREEN,px:=17) -> void:
	ui._board(area,col,Color.TRANSPARENT,14,0)
	ui._text(area.get_center(),label,px,WHITE if col==TILE or col==PANEL else INK)

func _note(at: Vector2,words: String,width: int) -> void:
	ui.draw_multiline_string(ui.face,at,words,HORIZONTAL_ALIGNMENT_CENTER,width,17,3,PALE,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)

func draw(map: bool) -> void:
	var box := frame()
	var p := box.position
	var buttons := regions(map)
	ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("071526c9"))
	ui._board(box,INK,Color("527990"),29)
	_left(p+Vector2(35,45),"Portals" if map else "Inventory",31)
	_left(p+Vector2(277,46),Gate.NAMES[game.zone],18,GREEN)
	ui._text(p+Vector2(698,45),Economy.money(game.account.cash),22,ORANGE)
	ui._close_button(buttons.close.get_center())
	if map:
		_map(buttons)
		return
	for caption in PAGES:
		_button(buttons[caption],caption,GREEN if caption==page else PANEL,19)
	match page:
		"Items": _items(p,buttons)
		"Craft": _craft(p,buttons)
		"Freight": _freight(p,buttons)
		"Orders": _orders(p,buttons)
	var hint := "Tap a stack to inspect it"
	match page:
		"Craft": hint = "Craft anywhere. Select a finished item at home to build."
		"Freight": hint = "%d minerals mined   •   Shipped ore earns a %d× bonus"%[pack.mined,game.account.freight_multiplier()]
		"Orders": hint = "Deliver the listed goods at Kite Market"
	if game.zone==game.MARKET and page=="Items":
		hint = "Kite Market   •   Choose a stack to buy or sell"
	ui._text(p+Vector2(455,607),ui.toast if ui.toast_time>0 else hint,17,GREEN if ui.toast_time>0 else PALE)

func _map(b: Dictionary) -> void:
	for i in range(4):
		var card: Rect2 = b[i]
		var p := card.position
		var tint := Color(Gate.COLORS[i])
		ui._board(card,PANEL,tint,21)
		var c := p+Vector2(70,97)
		ui.draw_circle(c,43,INK,true,-1,true)
		ui.draw_circle(c,41,tint,false,4,true)
		ui.draw_arc(c,49,ui.time,ui.time+2.4,32,tint,3,true)
		ui.draw_arc(c,49,ui.time+PI,ui.time+PI+2.4,32,tint,3,true)
		Icons.item(ui,c,25,["seed","amethyst","wheat","aqua"][i])
		_left(p+Vector2(142,45),Gate.NAMES[i],24)
		_left(p+Vector2(142,85),TIPS[i],16,PALE)
		var label := "Travel   ›" if game.zone!=i else "Return to spawn"
		_button(Rect2(p+Vector2(142,120),Vector2(236,53)),label,tint,18)
	ui._text(frame().position+Vector2(455,589),"Walk through a glowing arch or choose a destination here",18,PALE)

func _items(p: Vector2,b: Dictionary) -> void:
	for id in Pack.ITEMS:
		var rect: Rect2 = b["item_"+id]
		var n: int = pack.amount(id)
		var active: bool = item==id
		ui._board(rect,TILE if active else PANEL,GREEN if active else Color.TRANSPARENT,14)
		var c := rect.get_center()
		Icons.item(ui,c+Vector2(-6,-9),24,id)
		ui._text(c+Vector2(0,29),pack.title(id),14,WHITE if n else PALE)
		if id!="pick":
			ui._text(c+Vector2(33,-28),str(n),14,ORANGE if n else PALE)
	ui._board(Rect2(p+Vector2(544,161),Vector2(335,416)),PANEL,Color.TRANSPARENT,19,0)
	var center := p+Vector2(712,216)
	Icons.item(ui,center,36,item)
	ui._text(center+Vector2(0,62),pack.title(item)+"   ×%d"%pack.amount(item),20)
	_note(p+Vector2(564,316),Pack.NOTES.get(item,"Use in recipes, sell at the market or send by truck."),295)
	if b.has("use"):
		var action := "Select on hotbar" if game.zone==game.HOME else "Travel home to use"
		if item not in Pack.BAR:
			action = "See recipes" if item in ["log","stone"] else "Open freight"
		_button(b.use,action)
	if b.has("market"):
		_button(b.market,"Travel to market",ORANGE)
	if b.has("buy"):
		_button(b.buy,"Buy one   "+Economy.money(Pack.BUY[item]),ORANGE)
	if b.has("sell"):
		var price: int = pack.unit_price(item,game.account)
		var n: int = pack.amount(item)
		_button(b.sell,"Sell  "+Economy.money(price),GREEN if n else TILE,15)
		_button(b.all,"All  "+Economy.money(price*n),GREEN if n else TILE,15)

func _cost(at: Vector2,ingredients: Dictionary,width: float) -> void:
	var y := 0.0
	for id in ingredients:
		var n: int = pack.amount(id)
		Icons.item(ui,at+Vector2(19,y),18,id)
		_left(at+Vector2(54,y),pack.title(id),18)
		ui._text(at+Vector2(width-48,y),"%d / %d"%[n,ingredients[id]],18,GREEN if n>=ingredients[id] else ORANGE)
		y += 54

func _craft(p: Vector2,b: Dictionary) -> void:
	for id in Pack.CRAFT:
		var rect: Rect2 = b["recipe_"+id]
		ui._board(rect,TILE if recipe==id else PANEL,GREEN if recipe==id else Color.TRANSPARENT,15)
		Icons.item(ui,rect.position+Vector2(42,38),24,id)
		_left(rect.position+Vector2(89,38),pack.title(id),18)
		ui._text(rect.position+Vector2(300,38),"×%d"%Pack.YIELD_COUNT[id],18,ORANGE)
	ui._board(Rect2(p+Vector2(394,161),Vector2(485,416)),PANEL,Color.TRANSPARENT,19,0)
	ui._text(p+Vector2(636,206),pack.title(recipe),25)
	_note(p+Vector2(423,248),Pack.NOTES[recipe],422)
	_cost(p+Vector2(440,327),Pack.COSTS[recipe],395)
	var ready: bool = pack.enough(Pack.COSTS[recipe])
	_button(b.craft,"Craft   ×%d"%Pack.YIELD_COUNT[recipe] if ready else "Missing ingredients",GREEN if ready else TILE,20)

func _freight(p: Vector2,b: Dictionary) -> void:
	var book = game.account
	var truck = book.truck
	for i in range(4):
		var row := p+Vector2(32,165+i*60)
		ui._board(Rect2(row,Vector2(428,51)),PANEL,Color.TRANSPARENT,13,0)
		ui._gem(row+Vector2(26,25),16,i)
		_left(row+Vector2(54,25),pack.ORES[i][0],17)
		ui._text(row+Vector2(224,25),"×%d"%pack.stock[i],17)
		ui._text(row+Vector2(341,25),Economy.money(pack.price(i,book.rate()))+" each",15,ORANGE)
	var value: int = pack.value(book.rate())
	_button(b.sell_ore,"Sell ore  "+Economy.money(value),ORANGE if value>0 else TILE,16)
	var amount := mini(pack.size(),truck.space())
	_button(b.load,"Load truck   +%d"%amount,GREEN if amount else TILE)
	var status := "Send truck   •   %d ores"%truck.size()
	if book.rate()==0:
		status = "Install a Skypark dropper first"
	elif truck.state==truck.OUTBOUND:
		status = "To Skypark   %ds"%ceili(truck.remaining)
	elif truck.state==truck.RETURNING:
		status = "Returning   %ds"%ceili(truck.remaining)
	elif truck.state==truck.UNLOADING:
		status = "Processing   •   %d left"%truck.size()
	var ready: bool = book.rate()>0 and truck.state==truck.LOADING and truck.size()>0
	_button(b.send,status,GREEN if ready else TILE,19)
	ui._upgrade_card(b.pick,pack.tool,pack.PICK_COST,["Steel pick","Gold pick","Prism pick"],true)
	var models := []
	for i in range(truck.MODELS.size()):
		models.append("%s · %d slots"%[truck.MODELS[i],truck.CAPACITY[i]])
	ui._upgrade_card(b.truck,truck.tier,truck.COST,models)
	for i in range(4):
		var c: Vector2 = b.truck.position+Vector2(52+i*82,182)
		ui._gem(c,12,i)
		ui._text(c+Vector2(26,0),str(truck.stock[i]),16)

func _orders(p: Vector2,b: Dictionary) -> void:
	var order: Array = pack.order()
	ui._board(Rect2(p+Vector2(32,162),Vector2(390,415)),PANEL,Color.TRANSPARENT,19,0)
	ui._text(p+Vector2(227,216),"Pip’s deliveries",24)
	var bird := p+Vector2(227,345)
	ui.draw_circle(bird,75,WHITE,true,-1,true)
	for d in [-1,1]:
		ui.draw_circle(bird+Vector2(d*28,0),8,INK,true,-1,true)
	ui._plate(bird-Vector2(0,62),187,17,ORANGE)
	ui._plate(bird-Vector2(0,83),109,47,ORANGE)
	ui._plate(bird+Vector2(0,21),43,23,ORANGE)
	ui._text(p+Vector2(227,489),"%d orders filled"%pack.jobs,22,GREEN)
	ui._text(p+Vector2(227,533),"New request after each delivery",16,PALE)
	_left(p+Vector2(485,210),order[0],25)
	_left(p+Vector2(485,256),"Reward   +"+Economy.money(order[2]),20,ORANGE)
	_cost(p+Vector2(485,331),order[1],359)
	if b.has("market"):
		_button(b.market,"Travel to Kite Market")
	else:
		_button(b.deliver,"Deliver order",GREEN if pack.enough(order[1]) else TILE,20)

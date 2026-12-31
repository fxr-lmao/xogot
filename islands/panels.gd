extends RefCounted

const Icons = preload("res://islands/icons.gd")
const Gate = preload("res://islands/gate.gd")
const Economy = preload("res://tycoon/economy.gd")
const Pack = preload("res://islands/inventory.gd")
const PAGES := ["Items","Craft","Tools","Orders"]
const INK := Color("16273b")
const PANEL := Color("20394f")
const TILE := Color("316959")
const PALE := Color("bbd3d8")
const FADED := Color("52728a")
const WHITE := Color("fff9e9")
const GREEN := Color("84efc8")
const ORANGE := Color("ffce60")
var store := ""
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

func _stock() -> Array:
	if store!="" and game.village.vendor()==store:
		return game.village.SHOPS[store].stock
	return []

func regions(guide: bool) -> Dictionary:
	var p := frame().position
	var buttons := {"close":Rect2(p+Vector2(831,12),Vector2(68,62))}
	if guide:
		return buttons
	for i in range(PAGES.size()):
		buttons[PAGES[i]] = Rect2(p+Vector2(32+214*i,88),Vector2(202,51))
	match page:
		"Items":
			var stock := _stock()
			if stock.is_empty():
				for i in range(Pack.ITEMS.size()):
					buttons["item_"+Pack.ITEMS[i]] = Rect2(p+Vector2(32+i%5*100,161+floori(i/5.0)*83),Vector2(94,77))
			else:
				for i in range(stock.size()):
					buttons["item_"+stock[i]] = Rect2(p+Vector2(32,161+i*139),Vector2(490,128))
			if (game.zone==game.HOME and Pack.selectable(item)) or item=="pick" or item in Pack.MINERALS or item in ["log","stone"]:
				buttons.use = Rect2(p+Vector2(566,375),Vector2(292,49))
			if game.village.allows("buy",item):
				buttons.buy = Rect2(p+Vector2(566,438),Vector2(292,52))
			if game.village.allows("sell",item):
				buttons.sell = Rect2(p+Vector2(566,502),Vector2(141,55))
				buttons.all = Rect2(p+Vector2(717,502),Vector2(141,55))
		"Craft":
			for i in range(Pack.CRAFT.size()):
				buttons["recipe_"+Pack.CRAFT[i]] = Rect2(p+Vector2(32,161+85*i),Vector2(344,76))
			buttons.craft = Rect2(p+Vector2(422,497),Vector2(423,62))
		"Tools":
			if game.village.allows("pick"):
				buttons.pick = Rect2(p+Vector2(482,264),Vector2(396,171))
		"Orders":
			if game.village.allows("deliver"):
				buttons.deliver = Rect2(p+Vector2(485,479),Vector2(358,68))
	return buttons

func press(point: Vector2,guide: bool) -> void:
	var areas := regions(guide)
	if not frame().has_point(point) or areas.close.has_point(point):
		ui.close_panels()
		return
	for key in areas:
		if not areas[key].has_point(point):
			continue
		if key in PAGES:
			page = key
			ui.toast_time = 0
		elif key.begins_with("item_"):
			item = key.trim_prefix("item_")
			ui.toast_time = 0
		elif key.begins_with("recipe_"):
			recipe = key.trim_prefix("recipe_")
			ui.toast_time = 0
		elif key=="use":
			if Pack.selectable(item):
				ui.close_panels()
				ui.bar_choice = item
			else:
				page = "Craft" if item in ["log","stone"] else "Tools"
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

func draw(guide: bool) -> void:
	var box := frame()
	var p := box.position
	var buttons := regions(guide)
	ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("0a1727ac"))
	ui._board(box,INK,Color("e5dabe"),29,3)
	var title := "Inventory"
	if guide:
		title = "Kite Island" if game.zone==game.MARKET else "Field guide"
	elif store!="" and store==game.village.vendor():
		title = game.village.SHOPS[store].title
	Icons.nav(ui,p+Vector2(52,44),"travel" if guide else "bag")
	_left(p+Vector2(83,45),title,31)
	if not guide:
		_left(p+Vector2(355,46),Gate.NAMES[game.zone],18,GREEN)
	ui._plate(p+Vector2(697,45),184,46,PANEL)
	Icons.coin(ui,p+Vector2(631,44),13)
	ui._text(p+Vector2(711,45),Economy.money(game.account.cash),22,ORANGE)
	ui._close_button(buttons.close.get_center())
	if guide:
		if game.zone==game.MARKET:
			_map(p)
		else:
			_guide(p)
		return
	for caption in PAGES:
		_button(buttons[caption],"Shop" if caption=="Items" and not _stock().is_empty() else caption,GREEN if caption==page else PANEL,19)
	match page:
		"Items": _items(p,buttons)
		"Craft": _craft(p,buttons)
		"Tools": _tools(p,buttons)
		"Orders": _orders(p,buttons)
	var hint := "Tap a stack to inspect it"
	match page:
		"Craft": hint = "Craft anywhere. Select a finished item at home to build."
		"Tools": hint = "%d crystals mined   •   Sell them at Kite Island or use them in recipes"%pack.mined
		"Orders": hint = "Deliver the listed goods at Pip’s red stall"
	if page=="Items":
		if game.village.vendor()=="exchange":
			hint = "Choose any stack to sell one item or the whole stack"
		elif not _stock().is_empty():
			hint = "Choose an item and tap Buy one"
		elif game.zone==game.HOME:
			hint = "Select a seed or tree to put it on your hotbar"
	ui._text(p+Vector2(455,607),ui.toast if ui.toast_time>0 else hint,17,GREEN if ui.toast_time>0 else PALE)

func _guide(p: Vector2) -> void:
	var steps := [
		["plank","Build a bridge","Follow the path to the edge. Select grass or planks and tap the + squares to cross the nine-block gap."],
		["turf","Shape your island","Tap terrain with Break to collect it. Drag to look around. Your spawn square stays in place."],
		["sapling","Grow a forest","Select Hand and hold Chop or Mine near a resource. Home rocks are finite. Plant saplings on grass to grow cedars."],
		["amethyst","Visit Kite Island","Cross the gold arch and open Map to find the shops. Approach a counter to trade, or talk to a courier."]
	]
	for i in range(steps.size()):
		var at := p+Vector2(31,100+i*127)
		ui._board(Rect2(at,Vector2(848,115)),PANEL,Color.TRANSPARENT,17,0)
		Icons.item(ui,at+Vector2(57,57),28,steps[i][0])
		_left(at+Vector2(112,29),steps[i][1],21,GREEN)
		ui.draw_multiline_string(ui.face,at+Vector2(112,68),steps[i][2],HORIZONTAL_ALIGNMENT_LEFT,690,18,2,WHITE,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)

func _items(p: Vector2,b: Dictionary) -> void:
	var stock := _stock()
	var items: Array = Pack.ITEMS if stock.is_empty() else stock
	for id in items:
		var rect: Rect2 = b["item_"+id]
		var n: int = pack.amount(id)
		var active: bool = item==id
		ui._board(rect,TILE if active else PANEL,ORANGE if active else Color("aecfde24"),15,3 if active else 1)
		var c := rect.get_center()
		if not stock.is_empty():
			Icons.item(ui,c-Vector2(181,0),36,id)
			_left(c+Vector2(-120,-19),pack.title(id),23)
			_left(c+Vector2(-120,18),"%d in inventory"%n,16,PALE)
			ui._text(c+Vector2(167,0),Economy.money(Pack.BUY[id]),22,ORANGE)
		else:
			Icons.item(ui,c+Vector2(-6,-7),19,id)
			ui._text(c+Vector2(0,23),pack.title(id),13,WHITE if n else PALE)
			if id!="pick":
				ui._text(c+Vector2(24,-22),str(n),13,ORANGE if n else PALE)
	ui._board(Rect2(p+Vector2(544,161),Vector2(335,416)),PANEL,Color.TRANSPARENT,19,0)
	var center := p+Vector2(712,216)
	ui.draw_circle(center,43,INK,true,-1,true)
	ui.draw_circle(center,42,Color("ffffff29"),false,2,true)
	Icons.item(ui,center,32,item)
	ui._text(center+Vector2(0,62),pack.title(item)+"   ×%d"%pack.amount(item),20)
	_note(p+Vector2(564,316),Pack.NOTES.get(item,"Mine at Sunrise Quarry. Sell at the market or use in recipes."),295)
	if b.has("use"):
		var action := "Select on hotbar"
		if not Pack.selectable(item):
			action = "See recipes" if item in ["log","stone"] else "View tools"
		_button(b.use,action)
	if b.has("buy"):
		_button(b.buy,"Buy one   "+Economy.money(Pack.BUY[item]),ORANGE)
	if b.has("sell"):
		var price: int = pack.unit_price(item)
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

func _tools(p: Vector2,b: Dictionary) -> void:
	ui._board(Rect2(p+Vector2(32,162),Vector2(416,412)),PANEL,Color.TRANSPARENT,19,0)
	ui._text(p+Vector2(240,211),"Sunrise Quarry",24)
	for i in range(4):
		var row := p+Vector2(56,282+i*69)
		ui._gem(row,17,i)
		_left(row+Vector2(42,0),pack.ORES[i][0],18)
		ui._text(row+Vector2(221,0),"×%d"%pack.stock[i],17)
		ui._text(row+Vector2(312,0),Economy.money(pack.ORES[i][2]),17,ORANGE)
	Icons.item(ui,p+Vector2(680,203),34,"pick")
	if b.has("pick"):
		ui._upgrade_card(b.pick,pack.tool,pack.PICK_COST,["Steel pick","Gold pick","Prism pick"],true)
	else:
		ui._text(p+Vector2(680,295),pack.title("pick"),24)
		_note(p+Vector2(493,355),"Visit Sky Forge north of the quarry to upgrade your pick.",374)
	_note(p+Vector2(493,484),"Hold Mine to chip through layers. Damage stays on the deposit between swings.",374)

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
	if b.has("deliver"):
		_button(b.deliver,"Deliver order",GREEN if pack.enough(order[1]) else TILE,20)
	else:
		_note(p+Vector2(485,511),"Visit Pip’s red stall on Kite Island to deliver this order.",358)

func _map(p: Vector2) -> void:
	var market = game.village
	var center := p+Vector2(315,375)
	var scale := 9.05
	ui._board(Rect2(p+Vector2(22,92),Vector2(585,456)),PANEL,Color.TRANSPARENT,20,0)
	var land := PackedVector2Array()
	for corner in [Vector2(-20,-26),Vector2(20,-26),Vector2(30,-16),Vector2(30,8),Vector2(19,19),Vector2(-19,19),Vector2(-30,8),Vector2(-30,-16)]:
		land.append(center+corner*scale)
	ui.draw_colored_polygon(land,Color("326555"))
	for z in [2,-9,-18]:
		ui.draw_line(center+Vector2(-20,z)*scale,center+Vector2(20,z)*scale,Color("c1a174"),8)
	for x in [-11,0,9]:
		ui.draw_line(center+Vector2(x,-18)*scale,center+Vector2(x,10)*scale,Color("c1a174"),8)
	ui._board(Rect2(center+Vector2(10.5,-5.5)*scale,Vector2(13,11)*scale),Color("667290"),Color.TRANSPARENT,15,0)
	ui._text(center+Vector2(17,0)*scale,"Quarry",16)
	for x in [-25,-21,-17]:
		for z in [6,10,14]:
			ui.draw_circle(center+Vector2(x,z)*scale,13,Color("f49dac"),true,-1,true)
	ui._text(center+Vector2(-21,10)*scale,"Orchard",16,INK)
	ui.draw_circle(center+Vector2(16,10)*scale,32,Color("61b8cc"),true,-1,true)
	ui.draw_circle(center+Vector2(0,10)*scale,14,GREEN,false,4,true)
	ui._text(center+Vector2(0,13.8)*scale,"Home",16)
	var i := 0
	for id in market.SHOPS:
		var info: Dictionary = market.SHOPS[id]
		var at: Vector3 = info.at
		var on_map := center+Vector2(at.x,at.z)*scale
		var key := p+Vector2(650,125+i*68)
		for at_point in [on_map,key]:
			ui.draw_circle(at_point,17,Color(info.tint),true,-1,true)
			ui.draw_circle(at_point,17,WHITE,false,1.7,true)
			ui._text(at_point,str(i+1),16)
		_left(key+Vector2(32,-10),info.title,18)
		_left(key+Vector2(32,14),["Crop seeds","Deliveries","Sell goods","Trees","Building materials","Pick upgrades"][i],15,PALE)
		i += 1
	for npc in market.locals:
		var v: Vector3 = npc.node.position
		ui.draw_circle(center+Vector2(v.x,v.z)*scale,4,ORANGE,true,-1,true)
	var pos: Vector3 = market.to_local(game.pilot.position)
	var here := center+Vector2(pos.x,pos.z)*scale
	ui.draw_circle(here,9,INK,true,-1,true)
	ui.draw_circle(here,6,WHITE,true,-1,true)
	var arrow := Vector2.UP.rotated(-game.pilot.yaw)
	ui.draw_line(here+arrow*9,here+arrow*19,WHITE,4,true)
	ui._text(p+Vector2(455,590),"White marker   •   You                 Gold dots   •   Couriers                 Green ring   •   Portal",16,PALE)

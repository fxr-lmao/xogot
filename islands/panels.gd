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
var item := "axe"
var confirming := false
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

func _items_shown() -> Array:
	var stock := _stock()
	return pack.owned() if stock.is_empty() else stock

func regions(guide: bool) -> Dictionary:
	var p := frame().position
	if confirming:
		return {"cancel":Rect2(p+Vector2(216,365),Vector2(222,60)),
			"reset_now":Rect2(p+Vector2(470,365),Vector2(222,60))}
	var buttons := {"close":Rect2(p+Vector2(831,12),Vector2(68,62))}
	if guide:
		return buttons
	for i in range(PAGES.size()):
		buttons[PAGES[i]] = Rect2(p+Vector2(32+214*i,88),Vector2(202,51))
	match page:
		"Items":
			var items := _items_shown()
			if not items.has(item):
				item = items[0]
			var shop := not _stock().is_empty()
			var step := 69 if items.size()>25 else 83
			for i in range(items.size()):
				var tile := Rect2(p+Vector2(32+i%5*100,161+floori(i/5.0)*step),Vector2(94,step-6))
				if shop:
					tile = Rect2(p+Vector2(32,161+i*83),Vector2(490,77))
				buttons["item_"+items[i]] = tile
			if (game.zone==game.HOME and Pack.selectable(item)) or item=="pick" or item in Pack.MINERALS or item in ["log","stone"]:
				buttons.use = Rect2(p+Vector2(566,386),Vector2(292,49))
			if game.village.allows("buy",item):
				buttons.buy = Rect2(p+Vector2(566,438),Vector2(292,52))
			if game.village.allows("sell",item):
				buttons.sell = Rect2(p+Vector2(566,502),Vector2(141,55))
				buttons.all = Rect2(p+Vector2(717,502),Vector2(141,55))
		"Craft":
			for i in range(Pack.CRAFT.size()):
				buttons["recipe_"+Pack.CRAFT[i]] = Rect2(p+Vector2(32,161+51*i),Vector2(344,46))
			buttons.station = Rect2(p+Vector2(32,523),Vector2(344,54))
			if recipe=="station":
				if pack.tier<Pack.STATIONS.size() and pack.upgrade_left<=0:
					buttons.upgrade_table = Rect2(p+Vector2(422,505),Vector2(423,54))
			else:
				buttons.craft = Rect2(p+Vector2(422,505),Vector2(423,54))
		"Tools":
			if game.village.allows("pick") and pack.amount("pick")>0:
				buttons.pick = Rect2(p+Vector2(482,251),Vector2(396,158))
			buttons.reset_save = Rect2(p+Vector2(537,505),Vector2(290,49))
		"Orders":
			if game.village.allows("deliver"):
				buttons.deliver = Rect2(p+Vector2(485,479),Vector2(358,68))
	return buttons

func press(point: Vector2,guide: bool) -> void:
	var areas := regions(guide)
	if confirming:
		confirming = false
		if areas.reset_now.has_point(point):
			game.reset_save()
		return
	if not frame().has_point(point) or areas.close.has_point(point):
		ui.close_panels()
		return
	for key in areas:
		if not areas[key].has_point(point):
			continue
		if key=="reset_save":
			confirming = true
		elif key=="station":
			recipe = "station"
			ui.toast_time = 0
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
			if Pack.selectable(item) and game.zone==game.HOME:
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
	if confirming:
		ui._board(Rect2(p+Vector2(174,178),Vector2(562,282)),INK,ORANGE,25,2)
		ui._text(p+Vector2(455,230),"Reset this save?",31,ORANGE)
		_note(p+Vector2(208,279),"This permanently clears your island, money, items, upgrades and settings. You’ll start again with one axe.",494)
		_button(buttons.cancel,"Keep playing",PANEL)
		_button(buttons.reset_now,"Reset everything",Color("ff9279"))
		return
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
		"Craft": hint = "Use the table beside the path at home. Upgrades run while you play."
		"Tools": hint = "%d crystals mined   •   Sell them at Kite Island or use them in recipes"%pack.mined
		"Orders": hint = "Deliver the listed goods at Pip’s red stall"
	if page=="Items":
		if store=="exchange" and game.village.vendor()=="exchange":
			hint = "Choose any stack to sell one item or the whole stack"
		elif not _stock().is_empty():
			hint = "Choose an item and tap Buy one"
		elif game.zone==game.HOME:
			hint = "Select a tool, seed or block to use it"
	ui._text(p+Vector2(455,607),ui.toast if ui.toast_time>0 else hint,17,GREEN if ui.toast_time>0 else PALE)

func _guide(p: Vector2) -> void:
	var steps := [
		["axe","Start with your axe","Hold Chop near the cedar. Replant the sapling. Take three logs to the blueprint table on the left of the path."],
		["plans","Build a bridge","Craft one pick and two batches of planks. Select planks and tap the + squares to bridge the nine-block gap."],
		["turf","Shape your island","Tap Break, then tap terrain to collect grass. Select a block to build. Upgrade the table under Craft to unlock new recipes."],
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
	var items := _items_shown()
	for id in items:
		var rect: Rect2 = b["item_"+id]
		var n: int = pack.amount(id)
		var active: bool = item==id
		ui._board(rect,TILE if active else PANEL,ORANGE if active else Color("aecfde24"),15,3 if active else 1)
		var c := rect.get_center()
		if not stock.is_empty():
			Icons.item(ui,c-Vector2(181,0),26,id)
			_left(c+Vector2(-120,-19),pack.title(id),23)
			_left(c+Vector2(-120,18),"%d in inventory"%n,16,PALE)
			ui._text(c+Vector2(167,0),Economy.money(Pack.BUY[id]),22,ORANGE)
		else:
			Icons.item(ui,c+Vector2(-6,-7),16 if items.size()>25 else 19,id)
			ui._text(c+Vector2(0,rect.size.y*0.5-15),pack.title(id),13,WHITE if n else PALE)
			if id not in ["pick","axe"]:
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
		if not Pack.selectable(item) or game.zone!=game.HOME:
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
		var locked: bool = pack.tier<Pack.TIER[id]
		ui._board(rect,TILE if recipe==id else PANEL,GREEN if recipe==id else Color.TRANSPARENT,13)
		Icons.item(ui,rect.position+Vector2(31,23),16,id)
		_left(rect.position+Vector2(64,23),pack.title(id),17,PALE if locked else WHITE)
		var note := "Tier %d"%Pack.TIER[id] if locked else "×%d"%Pack.YIELD_COUNT[id]
		ui._text(rect.position+Vector2(300,23),note,15,PALE if locked else ORANGE)
	var title := "Upgrade table"
	if pack.upgrade_left>0:
		var secs := ceili(pack.upgrade_left)
		title = "Building   %d:%02d"%[floori(secs/60.0),secs%60]
	elif pack.tier==3:
		title = "Tier 3 complete"
	_button(b.station,title,ORANGE,19)
	ui._board(Rect2(p+Vector2(394,161),Vector2(485,416)),PANEL,Color.TRANSPARENT,19,0)
	ui._text(p+Vector2(636,190),"Tier %d   •   %s"%[pack.tier,Pack.STATIONS[pack.tier-1]],17,GREEN)
	var near: bool = game.at_table()
	if recipe=="station":
		if pack.tier==3:
			Icons.item(ui,p+Vector2(636,328),64,"moonpod")
			ui._text(p+Vector2(636,446),"All recipes unlocked",24)
			return
		var next: String = Pack.STATIONS[pack.tier]
		ui._text(p+Vector2(636,235),next,25)
		var unlock := "Slate bricks and Tide lanterns" if pack.tier==1 else "Breeze mills and Moon seeds"
		_note(p+Vector2(413,273),unlock+"   •   %d min"%roundi(Pack.UPGRADE_TIME[pack.tier-1]/60.0),446)
		if pack.upgrade_left>0:
			Icons.item(ui,p+Vector2(636,363),44,"plans")
			var fill: float = 1.0-pack.upgrade_left/Pack.UPGRADE_TIME[pack.tier-1]
			ui._plate(p+Vector2(636,448),389,15,INK)
			ui._plate(p+Vector2(442+194*fill,448),maxf(2,388*fill),15,GREEN)
			ui._text(p+Vector2(636,508),title,22,ORANGE)
			return
		var cost: Dictionary = Pack.UPGRADE_COST[pack.tier-1]
		for i in range(cost.size()):
			var id: String = cost.keys()[i]
			var at := p+Vector2(433,317+i*49)
			Icons.item(ui,at,16,id)
			_left(at+Vector2(34,0),pack.title(id),17)
			ui._text(at+Vector2(356,0),"%d / %d"%[pack.amount(id),cost[id]],17,GREEN if pack.amount(id)>=cost[id] else ORANGE)
		_button(b.upgrade_table,"Start upgrade" if near else "Return to your table",GREEN if near and pack.enough(cost) else TILE,19)
		return
	ui._text(p+Vector2(636,232),pack.title(recipe),24)
	_note(p+Vector2(423,271),Pack.NOTES[recipe],422)
	_cost(p+Vector2(440,337),Pack.COSTS[recipe],395)
	var caption := "Craft   ×%d"%Pack.YIELD_COUNT[recipe]
	if pack.tier<Pack.TIER[recipe]:
		caption = "Requires tier %d"%Pack.TIER[recipe]
	elif recipe=="pick" and pack.amount("pick")>0:
		caption = "Already owned"
	elif not near:
		caption = "Return to your table"
	elif not pack.enough(Pack.COSTS[recipe]):
		caption = "Missing ingredients"
	_button(b.craft,caption,GREEN if caption.begins_with("Craft") else TILE,19)

func _tools(p: Vector2,b: Dictionary) -> void:
	ui._board(Rect2(p+Vector2(32,162),Vector2(416,412)),PANEL,Color.TRANSPARENT,19,0)
	ui._text(p+Vector2(240,211),"Sunrise Quarry",24)
	var stacks := 0
	for i in range(4):
		if pack.stock[i]==0:
			continue
		var row := p+Vector2(56,282+stacks*69)
		ui._gem(row,17,i)
		_left(row+Vector2(42,0),pack.ORES[i][0],18)
		ui._text(row+Vector2(221,0),"×%d"%pack.stock[i],17)
		ui._text(row+Vector2(312,0),Economy.money(pack.ORES[i][2]),17,ORANGE)
		stacks += 1
	if stacks==0:
		Icons.item(ui,p+Vector2(241,330),47,"plans")
		_note(p+Vector2(69,425),"No crystals collected. Follow the rails on Kite Island to reach the quarry.",342)
	Icons.item(ui,p+Vector2(680,203),34,"pick" if pack.amount("pick") else "axe")
	if not pack.amount("pick"):
		ui._text(p+Vector2(680,270),"Axe",23)
		_note(p+Vector2(493,315),"Hold Chop beside a cedar. Take one log to the blueprint table to make your first pick.",374)
	elif b.has("pick"):
		ui._upgrade_card(b.pick,pack.tool,pack.PICK_COST,["Steel pick","Gold pick","Prism pick"],true)
	else:
		ui._text(p+Vector2(680,295),pack.title("pick"),24)
		_note(p+Vector2(493,355),"Visit Sky Forge north of the quarry to upgrade your pick.",374)
	_button(b.reset_save,"Reset save",Color("ff9b84"))
	_note(p+Vector2(493,446),"Hold Mine to chip through layers. Damage stays on the deposit between swings.",374)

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
	var center := p+Vector2(315,355)
	var scale := 6.08
	ui._board(Rect2(p+Vector2(22,92),Vector2(585,456)),PANEL,Color.TRANSPARENT,20,0)
	var land := PackedVector2Array()
	for corner in [Vector2(-20,-26),Vector2(20,-26),Vector2(30,-16),Vector2(30,8),Vector2(19,19),Vector2(-19,19),Vector2(-30,8),Vector2(-30,-16)]:
		land.append(center+corner*scale)
	ui.draw_colored_polygon(land,Color("326555"))
	for side in [-1,1]:
		var tip := center+Vector2(42*side,2)*scale
		ui.draw_line(center+Vector2(30*side,2)*scale,tip,Color("c1a174"),9)
		ui.draw_rect(Rect2(tip-Vector2(25,25),Vector2(50,50)),Color("ac7443" if side>0 else "307659"))
		Icons.item(ui,tip,16,"sunstone" if side>0 else "amethyst")
		ui._text(tip-Vector2(0,45),"Mesa" if side>0 else "Grove",14)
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

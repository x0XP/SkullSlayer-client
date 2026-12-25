extends Control




const Win: = preload("res://osrs_window.gd")
const Items: = preload("res://items_ui.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(480, 314)
const CELL: = Vector2(74, 44)
const GRID: = Vector2(18, 40)
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)

var main
var added: = {}
var prices: = {}
var _cells: Control
var _total: Label


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Win.frame(self, SIZE, "Guide Prices", close, 262.0)
	_cells = Control.new()
	_cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cells)
	_total = Win.label("", Rect2(55, 270, 370, 36), Win.ORANGE)
	add_child(_total)
	var add_all: = Control.new()
	add_all.position = Vector2(434, 270)
	add_all.size = Vector2(36, 36)
	add_all.tooltip_text = "Add All"
	add_child(add_all)
	var face: = TextureRect.new()
	face.texture = Win.sprite("miscgraphics_0")
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_all.add_child(face)
	var bag: = TextureRect.new()
	bag.texture = Win.sprite("bankbuttons_0")
	bag.position = Vector2(3, 8)
	bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_all.add_child(bag)
	add_all.mouse_entered.connect( func(): face.modulate = Color(1.3, 1.2, 1.1))
	add_all.mouse_exited.connect( func(): face.modulate = WHITE)
	add_all.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			add_everything())


func is_open() -> bool:
	return visible


func open() -> void :
	scale = Vector2(US.s, US.s)
	position = ((get_viewport_rect().size - SIZE * US.s) * 0.5).round()
	added.clear()
	visible = true
	if main.current_page != "inventory":
		main.show_page("inventory")
	main.items_ui.price_open = true
	main.net.send_line("guideprices")
	_refresh()


func close() -> void :
	visible = false
	added.clear()
	main.items_ui.price_open = false
	main.items_ui.set_trade_held({})



func on_prices(msg: Dictionary) -> void :
	var raw: Array = msg.get("items", [])
	for i in range(0, raw.size() - 1, 2):
		prices[int(raw[i])] = int(raw[i + 1])
	if visible:
		_refresh()



func on_inv() -> void :
	if not visible:
		return
	for id in added.keys():
		added[id] = mini(int(added[id]), _carried(id))
		if int(added[id]) <= 0:
			added.erase(id)
	main.net.send_line("guideprices")
	_refresh()


func _carried(id: int) -> int:
	var raw: Array = main.items_ui._raw_inv
	var n: = 0
	for i in range(0, raw.size() - 1, 2):
		if int(raw[i]) == id:
			n += int(raw[i + 1])
	return n



func add_slot(slot: int, qty: int) -> void :
	if qty == -1:
		_ask_amount( func(n: int): add_slot(slot, n))
		return
	var it: Array = main.items_ui.inv_items[slot]
	var id: int = it[0]
	if id <= 0:
		return
	var free: int = _carried(id) - int(added.get(id, 0))
	var take: int = free if qty <= 0 else mini(qty, free)
	if take > 0:
		added[id] = int(added.get(id, 0)) + take
		_refresh()



func _ask_amount(cb: Callable) -> void :
	main.chat.prompt("Enter amount:", func(t: String):
		var n: int = main.trade_ui._amount(t)
		if n > 0:
			cb.call(n), 12)


func add_everything() -> void :
	var raw: Array = main.items_ui._raw_inv
	for i in range(0, raw.size() - 1, 2):
		var id: = int(raw[i])
		if id > 0:
			added[id] = _carried(id)
	_refresh()


func remove(id: int, qty: int) -> void :
	if qty == -1:
		_ask_amount( func(n: int): remove(id, n))
		return
	var left: int = 0 if qty <= 0 else int(added.get(id, 0)) - qty
	if left > 0:
		added[id] = left
	else:
		added.erase(id)
	_refresh()


func _refresh() -> void :
	main.items_ui.set_trade_held(added)
	for c in _cells.get_children():
		_cells.remove_child(c)
		c.queue_free()
	var total: = 0
	var i: = 0
	var items: Control = main.items_ui
	for id in added:
		var count: int = added[id]
		var worth: int = int(prices.get(id, 0)) * count
		total += worth
		var cell: = Control.new()
		cell.position = GRID + Vector2((i % 6) * CELL.x, (i / 6) * CELL.y)
		cell.size = CELL
		cell.tooltip_text = "%s: %s each" % [items.item_name(id), Items._fmt(int(prices.get(id, 0)))]
		cell.gui_input.connect(_cell_input.bind(id))
		_cells.add_child(cell)
		var icon: = TextureRect.new()
		icon.texture = items.icon_for(id, count)
		icon.position = Vector2(19, 0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		if count > 1:
			var f: Array = Items.format_count(count)
			var n: = Win.label(str(f[0]), Rect2(19, -2, 36, 14), f[1], "p11", 12)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cell.add_child(n)
		cell.add_child(Win.label(Items._fmt(worth), Rect2(0, 30, CELL.x, 14), WHITE, "p11", 12))
		i += 1
	_total.text = "Total guide price:\n%s" % Items._fmt(total)


func _cell_input(ev: InputEvent, id: int) -> void :
	if not (ev is InputEventMouseButton and ev.pressed):
		return
	get_viewport().set_input_as_handled()
	var items: Control = main.items_ui
	if ev.button_index == MOUSE_BUTTON_LEFT:
		remove(id, 1)
	elif ev.button_index == MOUSE_BUTTON_RIGHT:
		var nm: String = items.item_name(id)
		items._open_menu([["Remove", nm, func(): remove(id, 1)], ["Remove-5", nm, func(): remove(id, 5)], 
			["Remove-10", nm, func(): remove(id, 10)], ["Remove-X", nm, func(): remove(id, -1)], 
			["Remove-All", nm, func(): remove(id, 0)]])


func _process(_delta: float) -> void :
	if visible and main.trade_ui != null and main.trade_ui.is_open():
		close()


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

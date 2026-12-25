extends Control








signal command(line: String)
var ask: Callable
signal closed
signal message(text: String)

const US: = preload("res://ui_scale.gd")
const Classic: = preload("res://osrs_window.gd")
const UiFont: = preload("res://ui_font.gd")
const SIZE: = Vector2(488, 300)
const COLS: = 8
const PITCH: = 47.0
const STOCK: = Rect2(58, 36, 405, 216)
const QTYS: = [1, 5, 10, 50]
const ORANGE: = Color8(255, 152, 31)
const YELLOW: = Color(1.0, 1.0, 0.0)
const FILL: = Color8(73, 64, 52)

var items_ui: Control
var root: Control
var scroll: ScrollContainer
var grid: Control
var title: Label
var currency: = "coins"
var shop_items: Array = []
var left_qty: = 0
var _buttons: = {}
var _tiles: = {}
var _open_at: = Vector2.ZERO


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	root = Control.new()
	root.scale = Vector2(US.s, US.s)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	_build()


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(SIZE, vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]


func is_open() -> bool:
	return visible


func opened_at() -> Vector2:
	return _open_at



func on_shop(msg: Dictionary) -> void :
	if int(msg.get("open", 1)) == 0:
		_hide()
		return
	shop_items.clear()
	for e in msg.get("items", []):
		shop_items.append([int(e[0]), int(e[1]), int(e[2]), int(e[3])])
	title.text = String(msg.get("title", "Shop"))
	currency = String(msg.get("cur", "coins"))
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		scroll.scroll_vertical = 0
	_refresh()


func close() -> void :
	if visible:
		command.emit("shop close")
		_hide()


func _hide() -> void :
	if not visible:
		return
	visible = false
	_open_at = Vector2.ZERO
	if items_ui != null:
		items_ui.close_menu()
	closed.emit()




func _sprite(name: String) -> Texture2D:
	return Classic.sprite(name)



func _tile(name: String, rect: Rect2, region: = Rect2()) -> void :
	Classic.tile(root, name, rect, region)



func _button_style(colour: String) -> StyleBox:
	return preload("res://polished_ui.gd").box(colour == "red")




func _label(text: String, rect: Rect2, colour: Color, font: = "p12", size: = 16) -> Label:
	return Classic.label(text, rect, colour, font, size)


func _build() -> void :
	_frame()
	scroll = ScrollContainer.new()
	scroll.position = STOCK.position
	scroll.size = STOCK.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(grid)
	_build_bar()




func _frame() -> void :
	title = preload("res://polished_ui.gd").frame(root, SIZE, "Shop", close, 253)



func _build_bar() -> void :
	_tiles = {"grey": _button_style("grey"), "red": _button_style("red")}
	root.add_child(_label("Value check:", Rect2(8, 262, 120, 30), ORANGE))
	var bag: = _button("", Rect2(110, 262, 30, 30), 0, "Left click an item: its price in the chat")
	var icon: = TextureRect.new()
	icon.texture = _sprite("options_icons_28")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(3, 3)
	icon.size = Vector2(24, 24)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag.add_child(icon)
	root.add_child(_label("Quantity:", Rect2(198, 262, 120, 30), ORANGE))
	for n in QTYS.size():
		_button(str(QTYS[n]), Rect2(291 + n * 40, 262, 30, 30), QTYS[n], "Left click an item: buy %d" % QTYS[n])
	_style_bar()


func _button(text: String, rect: Rect2, q: int, tip: String) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.pressed.connect( func():
		left_qty = q
		_style_bar())
	if text != "":
		b.add_child(_label(text, Rect2(Vector2(1 if q == 1 else 0, 1 if q == 5 else 0), rect.size), ORANGE))
	root.add_child(b)
	_buttons[q] = b
	return b


func _style_bar() -> void :
	for q in _buttons:
		var sb: StyleBox = _tiles["red" if q == left_qty else "grey"]
		for st in ["normal", "hover", "pressed"]:
			(_buttons[q] as Button).add_theme_stylebox_override(st, sb)


func _refresh() -> void :
	for c in grid.get_children():
		c.queue_free()
	var rows: = int(ceil(shop_items.size() / float(COLS)))
	grid.custom_minimum_size = Vector2(COLS * PITCH, rows * PITCH + 4)
	for n in shop_items.size():
		var e: Array = shop_items[n]
		var cell: = Control.new()
		cell.position = Vector2(4, 4) + Vector2(n % COLS, n / COLS) * PITCH
		cell.size = Vector2(36, 32)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		var slot: int = e[0]
		var id: int = e[1]
		cell.tooltip_text = "%s - %s %s" % [_item_name(id), _commas(e[3]), currency]
		cell.gui_input.connect( func(ev): _on_cell(ev, slot))
		var icon: = TextureRect.new()
		icon.texture = items_ui.icon_for(id, 1) if items_ui != null else null
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		var cnt: = _label(str(e[2]), Rect2(-1, -1, 40, 16), YELLOW, "p11", 12)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		cell.add_child(cnt)
		grid.add_child(cell)



func _commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _item_name(id: int) -> String:
	return items_ui.item_name(id) if items_ui != null else "Item %d" % id




func _on_cell(ev: InputEvent, slot: int) -> void :
	if not (ev is InputEventMouseButton and ev.pressed):
		return
	if ev.button_index == MOUSE_BUTTON_LEFT:
		if left_qty == 0:
			_tell_value(slot)
		else:
			command.emit("shop buy %d %d" % [slot, left_qty])
	elif ev.button_index == MOUSE_BUTTON_RIGHT:
		_popup(0, slot)



func _tell_value(slot: int) -> void :
	for e in shop_items:
		if e[0] == slot:
			message.emit("%s: currently costs %s %s." % [_item_name(e[1]), _commas(e[3]), currency])
			return



func sell_menu(slot: int, left: bool) -> void :
	if not visible:
		return
	if left:
		command.emit("shop sell %d 0" % slot)
	else:
		_popup(1, slot)



func _popup(kind: int, slot: int) -> void :
	if items_ui == null:
		return
	var id: = 0
	if kind == 0:
		for e in shop_items:
			if e[0] == slot:
				id = e[1]
	else:
		id = items_ui.inv_items[slot][0]
	var nm: = _item_name(id)
	var value: = func():
		if kind == 0:
			_tell_value(slot)
		else:
			command.emit("shop sell %d 0" % slot)
	var options: = [["Value", nm, value]]
	var verb: = "buy" if kind == 0 else "sell"
	for q in QTYS:
		options.append(["%s %d" % [verb.capitalize(), q], nm, func(): command.emit("shop %s %d %d" % [verb, slot, q])])
	options.append(["%s X" % verb.capitalize(), nm, func(): _ask_quantity(verb, slot)])
	items_ui._open_menu(options)



func _ask_quantity(verb: String, slot: int) -> void :
	if not ask.is_valid():
		return
	ask.call("Enter amount:", func(t: String):
		var n: int = load("res://trade_ui.gd")._amount(t)
		if n > 0:
			command.emit("shop %s %d %d" % [verb, slot, n]), 12)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

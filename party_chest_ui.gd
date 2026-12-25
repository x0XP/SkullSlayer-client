extends "res://shop_ui.gd"





const WIN: = Vector2(470, 330)
const GRID_AT: = Vector2(18, 40)
const COLS_P: = 10
const PITCH_P: = 44.0
const PQTYS: = [1, 5, -1, 0]

var items: Array = []
var size_cap: = 216
var _scroll: ScrollContainer
var _count_label: Label


func _build() -> void :
	title = preload("res://polished_ui.gd").frame(root, WIN, "Party chest", close, WIN.y - 76)
	var well: = Panel.new()
	well.position = GRID_AT - Vector2(6, 6)
	well.size = Vector2(COLS_P * PITCH_P + 12, WIN.y - 76 - GRID_AT.y + 2)
	well.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(well)
	_scroll = ScrollContainer.new()
	_scroll.position = GRID_AT
	_scroll.size = well.size - Vector2(12, 12)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)
	preload("res://groups_ui.gd").style_scroll(_scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(grid)
	_tiles = {"grey": _button_style("grey"), "red": _button_style("red")}
	var hint: = _label("Whatever goes in stays in the chest until the balloons take it.", Rect2(14, WIN.y - 72, WIN.x - 28, 18), Color.WHITE, "p11", 12)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	root.add_child(hint)
	_count_label = _label("", Rect2(WIN.x - 150, WIN.y - 36, 136, 30), ORANGE)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_count_label)
	root.add_child(_label("Deposit:", Rect2(14, WIN.y - 36, 90, 30), ORANGE))
	for n in PQTYS.size():
		var q: int = PQTYS[n]
		var text: = "X" if q == -1 else ("All" if q == 0 else str(q))
		var b: = _button("", Rect2(104 + n * 44, WIN.y - 36, 38, 30), q, "Left click an item in your pack: put in %s" % ("an amount you type" if q == -1 else ("all of it" if q == 0 else str(q))))
		b.add_child(_label(text, Rect2(Vector2.ZERO, Vector2(38, 30)), ORANGE))
	left_qty = 1
	_style_bar()


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(WIN, vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]



func on_chest(msg: Dictionary) -> void :
	if int(msg.get("open", 1)) == 0:
		_hide()
		return
	items = msg.get("items", [])
	size_cap = int(msg.get("size", 216))
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void :
	if visible:
		command.emit("partychest close")
		_hide()


func _refresh() -> void :
	for c in grid.get_children():
		c.queue_free()
	for n in items.size():
		var e: Array = items[n]
		var id: = int(e[0])
		var count: = int(e[1])
		var cell: = Control.new()
		cell.position = Vector2(n % COLS_P, n / COLS_P) * PITCH_P
		cell.size = Vector2(36, 32)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.tooltip_text = "%s: %s" % [_item_name(id), _commas(count)]
		var icon: = TextureRect.new()
		icon.texture = items_ui.icon_for(id, count) if items_ui != null else null
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		if count > 1:
			var cnt: = _label(_commas(count), Rect2(-1, -1, 44, 16), YELLOW, "p11", 12)
			cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cnt.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			cell.add_child(cnt)
		grid.add_child(cell)
	grid.custom_minimum_size = Vector2(COLS_P * PITCH_P, ceili(items.size() / float(COLS_P)) * PITCH_P)
	_count_label.text = "%d / %d items" % [items.size(), size_cap]


func _deposit(inv_slot: int, q: int) -> void :
	if q == -1:
		if not ask.is_valid():
			return
		ask.call("Enter amount:", func(t: String):
			var n: int = load("res://trade_ui.gd")._amount(t)
			if n > 0:
				command.emit("partychest dep %d %d" % [inv_slot, n]), 12)
	else:
		command.emit("partychest dep %d %d" % [inv_slot, q])



func sell_menu(slot: int, left: bool) -> void :
	if not visible:
		return
	if left:
		_deposit(slot, left_qty)
	elif items_ui != null:
		var nm: = _item_name(items_ui.inv_items[slot][0])
		items_ui._open_menu([["Deposit-1", nm, func(): _deposit(slot, 1)], ["Deposit-5", nm, func(): _deposit(slot, 5)], 
			["Deposit-X", nm, func(): _deposit(slot, -1)], ["Deposit-All", nm, func(): _deposit(slot, 0)]])

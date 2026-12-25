extends "res://shop_ui.gd"






const WIN: = Vector2(330, 178)
const GRID_AT: = Vector2(25, 40)
const COLS_T: = 6
const PITCH_T: = 47.0
const TQTYS: = [1, 5, -1, 0]

var slots: Array = []


func _build() -> void :
	title = preload("res://polished_ui.gd").frame(root, WIN, "Tool Leprechaun", close, WIN.y - 42)
	grid = Control.new()
	grid.position = GRID_AT
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(grid)
	_tiles = {"grey": _button_style("grey"), "red": _button_style("red")}
	root.add_child(_label("Quantity:", Rect2(20, WIN.y - 36, 110, 30), ORANGE))
	for n in TQTYS.size():
		var q: int = TQTYS[n]
		var text: = "X" if q == -1 else ("All" if q == 0 else str(q))
		var b: = _button("", Rect2(140 + n * 44, WIN.y - 36, 38, 30), q, "Left click a tool: take out %s" % ("an amount you type" if q == -1 else ("all of it" if q == 0 else str(q))))
		b.add_child(_label(text, Rect2(Vector2.ZERO, Vector2(38, 30)), ORANGE))
	left_qty = 1
	_style_bar()


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(WIN, vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]



func on_tools(msg: Dictionary) -> void :
	if int(msg.get("open", 1)) == 0:
		_hide()
		return
	slots = msg.get("slots", [])
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void :
	if visible:
		command.emit("tools close")
		_hide()


func _refresh() -> void :
	for c in grid.get_children():
		c.queue_free()
	for n in slots.size():
		var e: Array = slots[n]
		var slot: = int(e[0])
		var id: = int(e[1])
		var count: = int(e[2])
		var cell: = Control.new()
		cell.position = Vector2(n % COLS_T, n / COLS_T) * PITCH_T
		cell.size = Vector2(36, 32)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.tooltip_text = "%s: %s / %s" % [_item_name(id), _commas(count), _commas(int(e[3]))]
		cell.gui_input.connect( func(ev): _on_tool(ev, slot))
		var icon: = TextureRect.new()
		icon.texture = items_ui.icon_for(id, 1) if items_ui != null else null
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if count == 0:
			icon.modulate = Color(1, 1, 1, 0.3)
		cell.add_child(icon)
		if count > 0:
			var cnt: = _label(str(count), Rect2(-1, -1, 40, 16), YELLOW, "p11", 12)
			cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cnt.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			cell.add_child(cnt)
		grid.add_child(cell)


func _slot_id(slot: int) -> int:
	for e in slots:
		if int(e[0]) == slot:
			return int(e[1])
	return 0


func _slot_count(slot: int) -> int:
	for e in slots:
		if int(e[0]) == slot:
			return int(e[2])
	return 0


func _withdraw(slot: int, q: int, noted: = false) -> void :
	if q == -1:
		_ask( func(n: int): command.emit("tools wd %d %d %d" % [slot, n, 1 if noted else 0]))
	else:
		command.emit("tools wd %d %d %d" % [slot, q, 1 if noted else 0])


func _deposit(inv_slot: int, q: int) -> void :
	if q == -1:
		_ask( func(n: int): command.emit("tools dep %d %d" % [inv_slot, n]))
	else:
		command.emit("tools dep %d %d" % [inv_slot, q])


func _ask(cb: Callable) -> void :
	if not ask.is_valid():
		return
	ask.call("Enter amount:", func(t: String):
		var n: int = load("res://trade_ui.gd")._amount(t)
		if n > 0:
			cb.call(n), 12)


func _on_tool(ev: InputEvent, slot: int) -> void :
	if not (ev is InputEventMouseButton and ev.pressed) or _slot_count(slot) <= 0:
		return
	if ev.button_index == MOUSE_BUTTON_LEFT:
		_withdraw(slot, left_qty)
	elif ev.button_index == MOUSE_BUTTON_RIGHT and items_ui != null:
		var nm: = _item_name(_slot_id(slot))
		items_ui._open_menu([["Remove-1", nm, func(): _withdraw(slot, 1)], ["Remove-5", nm, func(): _withdraw(slot, 5)], 
			["Remove-X", nm, func(): _withdraw(slot, -1)], ["Remove-All", nm, func(): _withdraw(slot, 0)], 
			["Remove-All as notes", nm, func(): _withdraw(slot, 0, true)]])



func sell_menu(slot: int, left: bool) -> void :
	if not visible:
		return
	if left:
		_deposit(slot, left_qty)
	elif items_ui != null:
		var nm: = _item_name(items_ui.inv_items[slot][0])
		items_ui._open_menu([["Store-1", nm, func(): _deposit(slot, 1)], ["Store-5", nm, func(): _deposit(slot, 5)], 
			["Store-X", nm, func(): _deposit(slot, -1)], ["Store-All", nm, func(): _deposit(slot, 0)]])

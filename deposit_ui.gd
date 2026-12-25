extends Control









signal command(line: String)
signal closed

const Remember: = preload("res://remember.gd")
const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const S: = preload("res://bank_style.gd")
const BankUi: = preload("res://bank_ui.gd")
const Classic: = preload("res://osrs_window.gd")
const SIZE: = Vector2(412, 332)
const FOOT_DIVIDER: = 288.0
const CELL: = Vector2(40, 34)
const INV_WELL: = Rect2(12, 40, 168, 246)
const WORN_WELL: = Rect2(192, 68, 208, 110)
const WORN_COLS: = 5
const BUTTON_X: = 192.0
const BUTTON_SIZE: = Vector2(208, 28)
const QTY: = [["1", 1], ["5", 5], ["10", 10], ["X", -1], ["All", 0]]
const LOOTING_BAGS: = [11941, 22586]

var items_ui: Control
var root: Control
var frame: Control
var qty_buttons: Array = []
var loot_btn: Control
var dep_worn_btn: Control
var qty_mode: int = Remember.value("deposit_qty", 4)
var x_amount: int = Remember.value("deposit_x", 0)
var slots: Array = []
var _button_styles: = {}
var _prompt: Control
var _open_at: = Vector2.ZERO
var _seen: = 0
var imp_mode: = false
var _heading: Label
var _imp_note: Label
var _imp_icon: TextureRect
var _imp_left: Label
var _bank_only: Array = []



class Frame extends Control:
	const S: = preload("res://bank_style.gd")
	var ui

	func _draw() -> void :
		S.well(self, ui.INV_WELL)
		if ui.imp_mode:
			return
		S.well(self, ui.WORN_WELL)
		S.text(self, ui.font(), Vector2(ui.BUTTON_X, 60), "Worn items:", 16, Color("ff981f"))
		S.text(self, ui.font(), Vector2(16, 317), "Quantity:", 16, Color("ff981f"))



class Slot extends Control:
	const S: = preload("res://bank_style.gd")
	var ui
	var worn: = false
	var idx: = 0
	var icon: Texture2D
	var count_text: = ""
	var count_col: = Color.YELLOW
	var hot: = false

	func _gui_input(ev: InputEvent) -> void :
		if icon == null or not (ev is InputEventMouseButton):
			return
		if ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed and Rect2(Vector2.ZERO, size).has_point(ev.position):
			if worn:
				ui.command.emit("bank depwornslot %d" % idx)
			else:
				ui.slot_click(idx)
		elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed and not worn:
			ui.slot_menu(idx)

	func _notification(what: int) -> void :
		if what == NOTIFICATION_MOUSE_ENTER:
			hot = true
			queue_redraw()
		elif what == NOTIFICATION_MOUSE_EXIT:
			hot = false
			queue_redraw()

	func _draw() -> void :
		if hot and icon != null and not worn:
			draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(1, 1, 1, 0.08))
		if icon != null:
			draw_texture(icon, ((size - icon.get_size()) / 2.0).floor())
		S.text(self, preload("res://ui_font.gd").get_font("p11"), Vector2(4, 11), count_text, 12, count_col)


func font() -> Font:
	return UiFont.get_font("p12")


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



func on_box(msg: Dictionary) -> void :
	if int(msg.get("open", 1)) == 0:
		_hide()
		return
	_set_imp(int(msg.get("imp", 0)) == 1)
	dep_worn_btn.visible = not imp_mode and int(msg.get("pot", 0)) != 1
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void :
	if visible:
		if not imp_mode:
			command.emit("bank close")
		_hide()



func _set_imp(on: bool) -> void :
	imp_mode = on
	_heading.text = "Imp Release Negotiation Form" if on else "The Bank of Skull Slayer - Deposit Box"
	for c in _bank_only:
		(c as Control).visible = not on
	_imp_note.visible = on
	_imp_icon.visible = on
	_imp_left.visible = on
	frame.queue_redraw()


func _hide() -> void :
	if not visible:
		return
	visible = false
	_open_at = Vector2.ZERO
	if items_ui != null:
		items_ui.close_menu()
	if _prompt != null:
		_prompt.queue_free()
		_prompt = null
	closed.emit()


func _btn(kind: String, label: String, rect: Rect2, cb: Callable, tip: = "") -> Control:
	var b: = BankUi.Btn.new()
	b.ui = self
	b.kind = kind
	b.label = label
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


func _build() -> void :
	_button_styles = {"grey": Classic.button_style("grey"), "red": Classic.button_style("red")}
	root.add_child(preload("res://bank_style.gd").backing(SIZE))
	_heading = Classic.frame(root, SIZE, "The Bank of Skull Slayer - Deposit Box", close, FOOT_DIVIDER)
	frame = Frame.new()
	frame.ui = self
	frame.size = SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	for i in 28:
		var s: = _slot(false, i, INV_WELL.position + Vector2(4 + (i % 4) * CELL.x, 4 + (i / 4) * CELL.y))
		slots.append(s)
	for i in 14:
		var s: = _slot(true, i, WORN_WELL.position + Vector2(4 + (i % WORN_COLS) * CELL.x, 4 + (i / WORN_COLS) * CELL.y))
		slots.append(s)
		_bank_only.append(s)
	var dep_inv: = _btn("text", "Deposit inventory", Rect2(Vector2(BUTTON_X, 186), BUTTON_SIZE), func(): command.emit("bank depinv"), "Deposit everything you carry")
	var dep_worn: = _btn("text", "Deposit worn items", Rect2(Vector2(BUTTON_X, 218), BUTTON_SIZE), func(): command.emit("bank depworn"), "Deposit everything you wear")
	root.add_child(dep_inv)
	root.add_child(dep_worn)
	dep_worn_btn = dep_worn
	_bank_only += [dep_inv, dep_worn]
	loot_btn = _btn("text", "Deposit loot", Rect2(Vector2(BUTTON_X, 250), BUTTON_SIZE), func(): command.emit("bank loot 0 0"), "Deposit everything in your looting bag")
	root.add_child(loot_btn)
	var x: = 96.0
	for i in QTY.size():
		var idx: = i
		var w: = 26.0 if QTY[i][0].length() < 2 else (30.0 if QTY[i][0] == "10" else 34.0)
		var b: = _btn("text", QTY[i][0], Rect2(x, 298, w, 28), func(): _set_qty(idx), "Deposit %s at a time" % QTY[i][0] if QTY[i][0] != "X" else "Deposit an amount you type")
		root.add_child(b)
		qty_buttons.append(b)
		_bank_only.append(b)
		x += w + 2.0
	_set_qty(qty_mode)

	_imp_note = Classic.label("""The imp will take two items
or stacks to your bank in
exchange for its freedom.

Click an item in your pack
to send it.""", Rect2(BUTTON_X, 44, 208, 110), Color.WHITE, "p12")
	_imp_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_imp_note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_imp_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_imp_note.visible = false
	root.add_child(_imp_note)
	_imp_icon = TextureRect.new()
	_imp_icon.position = Vector2(BUTTON_X + 68, 166)
	_imp_icon.size = Vector2(72, 64)
	_imp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_imp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imp_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_imp_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_imp_icon.visible = false
	root.add_child(_imp_icon)
	_imp_left = Classic.label("", Rect2(BUTTON_X, 236, 208, 20), Classic.ORANGE, "p12")
	_imp_left.visible = false
	root.add_child(_imp_left)




func draw_skin(canvas: CanvasItem, rect: Rect2, _kind: String, selected: = false) -> void :
	canvas.draw_style_box(_button_styles["red" if selected else "grey"], rect)


func _slot(worn: bool, idx: int, at: Vector2) -> Control:
	var s: = Slot.new()
	s.ui = self
	s.worn = worn
	s.idx = idx
	s.position = at
	s.size = CELL


	s.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(s)
	return s


func _set_qty(i: int) -> void :
	qty_mode = i
	Remember.keep("deposit_qty", i)
	for k in qty_buttons.size():
		(qty_buttons[k] as Control).selected = k == i
		(qty_buttons[k] as Control).queue_redraw()




func _process(_delta: float) -> void :
	if visible and items_ui != null and hash([items_ui.inv_items, items_ui.worn_items]) != _seen:
		_refresh()


func _refresh() -> void :
	if items_ui == null:
		return
	_seen = hash([items_ui.inv_items, items_ui.worn_items])
	var bag: = false
	for i in slots.size():
		var s: Control = slots[i]
		var e: Array = items_ui.worn_items[i - 28] if s.worn else items_ui.inv_items[i]
		var id: = int(e[0])
		var count: = int(e[1])
		bag = bag or ( not s.worn and id in LOOTING_BAGS)
		s.icon = items_ui.icon_for(id, count) if id > 0 else null
		var f: Array = items_ui.format_count(count) if count > 1 else ["", S.YELLOW]
		s.count_text = str(f[0])
		s.count_col = f[1]
		s.tooltip_text = items_ui.item_name(id) + (" x %d" % count if count > 1 else "") if id > 0 else ""
		s.queue_redraw()
	loot_btn.visible = bag and not imp_mode
	if imp_mode:
		var box: = 0
		for e in items_ui.inv_items:
			if int(e[0]) == 10027 or int(e[0]) == 10028:
				box = int(e[0])
				break
		_imp_icon.texture = items_ui.icon_for(box, 1) if box > 0 else null
		_imp_left.text = ("%d item%s or stack%s left" % [2 if box == 10027 else 1, "s" if box == 10027 else "", "s" if box == 10027 else ""]) if box > 0 else ""




func slot_click(slot: int) -> void :
	if imp_mode:
		command.emit("impbank %d" % slot)
		return
	var q: = int(QTY[qty_mode][1])
	_deposit(slot, x_amount if q == -1 and x_amount > 0 else q)


func slot_menu(slot: int) -> void :
	if items_ui == null:
		return
	var nm: String = items_ui.menu_name(int(items_ui.inv_items[slot][0]))
	if imp_mode:
		items_ui._open_menu([["Bank", nm, func(): command.emit("impbank %d" % slot)]])
		return
	var options: Array = []
	var amounts: Array = QTY.duplicate()
	if x_amount > 0 and not x_amount in [1, 5, 10]:
		amounts.insert(3, [str(x_amount), x_amount])
	for q in amounts:
		var value: = int(q[1])
		options.append(["Deposit-%s" % str(q[0]), nm, func(): _deposit(slot, value)])
	items_ui._open_menu(options)


func _deposit(slot: int, qty: int) -> void :
	if qty == -1:
		_ask("Enter amount:", func(n): command.emit("bank dep %d %d" % [slot, n]))
	else:
		command.emit("bank dep %d %d" % [slot, qty])



func _ask(text: String, cb: Callable) -> void :
	if _prompt != null:
		_prompt.queue_free()
	_prompt = Panel.new()
	_prompt.add_theme_stylebox_override("panel", S.box(S.FRAME, S.GOLD_DIM, 4))
	_prompt.position = Vector2(SIZE.x / 2.0 - 100, SIZE.y / 2.0 - 40)
	_prompt.size = Vector2(200, 80)
	_prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_prompt)
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", S.GOLD)
	l.position = Vector2(12, 8)
	_prompt.add_child(l)
	var edit: = LineEdit.new()
	edit.position = Vector2(12, 40)
	edit.size = Vector2(176, 28)
	edit.text = str(x_amount) if x_amount > 0 else ""
	edit.select_all_on_focus = true
	_prompt.add_child(edit)
	edit.text_submitted.connect( func(t):
		var n: int = preload("res://trade_ui.gd")._amount(t)
		if n > 0:
			x_amount = n
			Remember.keep("deposit_x", n)
			cb.call(n)
		_prompt.queue_free()
		_prompt = null)
	edit.grab_focus()
	edit.caret_column = edit.text.length()
	edit.select_all.call_deferred()


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if items_ui != null and items_ui.menu.visible:
			items_ui.close_menu()
		elif _prompt != null:
			_prompt.queue_free()
			_prompt = null
		else:
			close()
		get_viewport().set_input_as_handled()

extends Control






const Remember: = preload("res://remember.gd")
const Polished: = preload("res://polished_ui.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const FIT: = preload("res://window_fit.gd")
const COLS: = 6
const MIN_COLS: = 3
const CELL: = Vector2(128, 92)
const HEAD: = 66.0
const PAD: = 14.0
const SCROLL_W: = 14.0
const QTYS: = [[1, "1"], [5, "5"], [10, "10"], [-1, "X"], [0, "All"]]

var root: Control
var qty: int = Remember.value("make_qty", 1)
var x_amount: int = Remember.value("make_x", 14)
var _on_make: = Callable()
var _qty_buttons: Array = []
var _prompt: LineEdit
var _args: Array = []
var scroll: ScrollContainer
var grid: Control
var _max_h: = 100000.0


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect( func():
		if visible and _prompt == null and not _args.is_empty():
			open.callv(_args))



func open(title: String, items: Array, icon: Callable, on_make: Callable) -> void :
	qty = Remember.value("make_qty", qty)
	x_amount = Remember.value("make_x", x_amount)
	close()
	_args = [title, items, icon, on_make]
	_on_make = on_make
	var vp: = get_viewport_rect().size
	_max_h = floorf((vp.y - 24.0) / US.s)
	var cols: = COLS
	var win: = _window(items.size(), cols)
	var f: = FIT.fit(win, vp)
	while cols > MIN_COLS and f["scale"] < US.s - 0.001:
		cols -= 1
		win = _window(items.size(), cols)
		f = FIT.fit(win, vp)
	root = Control.new()
	root.size = win
	root.scale = Vector2(f["scale"], f["scale"])
	root.position = (f["pos"] as Vector2).floor()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	Polished.frame(root, win, title, close)
	_build_quantities(win)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(8, HEAD + 2)
	scroll.size = Vector2(win.x - 18 - SCROLL_W, win.y - HEAD - 10)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	root.add_child(scroll)
	var body: = Control.new()
	body.custom_minimum_size = Vector2(cols * CELL.x + 2 * PAD - 16, ceili(items.size() / float(cols)) * CELL.y + 2 * PAD - 12)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(body)
	grid = body
	if body.custom_minimum_size.y > scroll.size.y:
		var bar = preload("res://bank_ui.gd").Bar.new()
		bar.ui = self
		bar.position = Vector2(win.x - 8 - SCROLL_W, scroll.position.y)
		bar.size = Vector2(SCROLL_W, scroll.size.y)
		root.add_child(bar)
	var order: = range(items.size())
	order = order.filter( func(k): return _can(items[k])) + order.filter( func(k): return not _can(items[k]))
	for n in order.size():
		var i: int = order[n]
		var it: Array = items[i]
		var c: = Cell.new()
		c.position = Vector2(PAD - 8 + (n % cols) * CELL.x, PAD - 6 + (n / cols) * CELL.y)
		c.size = CELL - Vector2(6, 6)
		c.icon = icon.call(int(it[0])) if icon.is_valid() else null
		c.label = String(it[1])
		c.note = String(it[2]) if it.size() > 2 else ""
		c.ok = _can(it)
		c.tooltip_text = c.label + ("\n" + c.note if c.note != "" else "")
		var idx: = i
		c.pressed.connect( func(): _make(idx))
		body.add_child(c)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


static func _can(it: Array) -> bool:
	return it.size() < 4 or int(it[3]) != 0


func _window(count: int, cols: int) -> Vector2:
	return Vector2(cols * CELL.x + 2 * PAD + SCROLL_W, minf(HEAD + ceili(count / float(cols)) * CELL.y + 2 * PAD, _max_h))


func is_open() -> bool:
	return visible


func close() -> void :
	_args = []
	_on_make = Callable()
	_qty_buttons.clear()
	_prompt = null
	if root != null:
		root.queue_free()
		root = null
	visible = false


func _build_quantities(win: Vector2) -> void :
	var x: = win.x - 10.0
	for k in range(QTYS.size() - 1, -1, -1):
		var w: = 44.0 if String(QTYS[k][1]).length() > 1 else 34.0
		x -= w + 4.0
		var b: = Btn.new()
		b.label = String(QTYS[k][1])
		b.position = Vector2(x, 36)
		b.size = Vector2(w, 24)
		var q: int = QTYS[k][0]
		b.pressed.connect( func(): _pick_quantity(q))
		root.add_child(b)
		_qty_buttons.append([b, q])
	_show_quantity()


func _pick_quantity(q: int) -> void :
	if q == -1:
		_ask_amount()
		return
	qty = q
	Remember.keep("make_qty", q)
	_show_quantity()


func _show_quantity() -> void :
	for e in _qty_buttons:
		var b: Btn = e[0]
		var q: int = e[1]
		b.selected = q == qty or (q == -1 and qty not in [0, 1, 5, 10])
		if q == -1:
			b.label = str(qty) if b.selected else "X"
		b.queue_redraw()


func _ask_amount() -> void :
	if _prompt != null:
		return
	_prompt = LineEdit.new()
	_prompt.position = Vector2((_qty_buttons[0][0] as Control).position.x - 60, 64)
	_prompt.size = Vector2(120, 26)
	_prompt.placeholder_text = "Enter amount:"
	_prompt.text = str(x_amount)
	_prompt.select_all_on_focus = true
	root.add_child(_prompt)
	_prompt.text_submitted.connect( func(t):
		var n: int = preload("res://trade_ui.gd")._amount(t)
		if n > 0:
			x_amount = n
			qty = n
			Remember.keep("make_x", n)
			Remember.keep("make_qty", n)
		_prompt.queue_free()
		_prompt = null
		_show_quantity())
	_prompt.grab_focus()


func _make(i: int) -> void :
	var cb: = _on_make
	var q: = qty
	close()
	if cb.is_valid():
		cb.call(i, q)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _prompt != null:
			_prompt.queue_free()
			_prompt = null
		else:
			close()
		get_viewport().set_input_as_handled()


static func font() -> Font:
	return UiFont.get_font("p12")



static func fitted(f: Font, text: String, size: int, w: float) -> String:
	if f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= w:
		return text
	var t: = text
	while t.length() > 1 and f.get_string_size(t + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w:
		t = t.substr(0, t.length() - 1)
	return t.strip_edges() + "..."



static func shadowed(c: CanvasItem, f: Font, at: Vector2, text: String, size: int, col: Color, width: float) -> void :
	c.draw_string(f, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, Color(0, 0, 0, 0.9))
	c.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, col)



class Btn extends Control:
	const Polished: = preload("res://polished_ui.gd")
	const UiFont: = preload("res://ui_font.gd")
	signal pressed
	var label: = ""
	var selected: = false
	var hot: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect( func():
			hot = true
			queue_redraw())
		mouse_exited.connect( func():
			hot = false
			queue_redraw())

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()

	func _draw() -> void :
		var MG = load("res://make_grid.gd")
		var f: Font = UiFont.get_font("b12")
		draw_style_box(Polished.box(selected), Rect2(Vector2.ZERO, size))
		MG.shadowed(self, f, Vector2(0, size.y / 2.0 + 6), MG.fitted(f, label, 16, size.x - 6), 16, 
			Polished.GOLD if selected or hot else Polished.ORANGE, size.x)



class Cell extends Control:
	const Polished: = preload("res://polished_ui.gd")
	const UiFont: = preload("res://ui_font.gd")
	const GREY: = Color8(150, 142, 128)
	const RED: = Color("e54b23")
	signal pressed
	var icon: Texture2D
	var label: = ""
	var note: = ""
	var ok: = true
	var hot: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect( func():
			hot = true
			queue_redraw())
		mouse_exited.connect( func():
			hot = false
			queue_redraw())

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()

	func _draw() -> void :
		var MG = load("res://make_grid.gd")
		var f: Font = UiFont.get_font("p12")
		draw_style_box(Polished.box(hot and ok, true), Rect2(Vector2.ZERO, size))
		if icon != null:
			draw_texture(icon, Vector2((size.x - icon.get_width()) / 2.0, 6), Color(1, 1, 1, 1.0 if ok else 0.35))
		var notes: = [note]
		if f.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > size.x - 8 and ", " in note:
			notes = [note.get_slice(", ", 0) + ",", note.substr(note.find(", ") + 2)]
		MG.shadowed(self, f, Vector2(0, size.y - (22 if notes.size() == 1 else 33)), MG.fitted(f, label, 16, size.x - 8), 16, Polished.ORANGE if ok else GREY, size.x)
		for k in notes.size():
			MG.shadowed(self, f, Vector2(0, size.y - (7 if notes.size() == 1 else 19 - 13 * k)), MG.fitted(f, notes[k], 16, size.x - 8), 16, Color.WHITE if ok else RED, size.x)

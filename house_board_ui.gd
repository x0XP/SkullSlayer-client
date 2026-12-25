extends Control









const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const Bank: = preload("res://bank_ui.gd")
const SIZE: = Vector2(510, 330)
const CELL: = Vector2(0, 24)
const LIST: = Rect2(8, 62, 476, 222)
const NAME_W: = 168.0
const COL_X: = 178.0
const COL_W: = 38.0
const ARROW_X: = 446.0
const FOOT_Y: = 292.0
const WHITE: = Color(1, 1, 1)
const LINE: = Color8(46, 39, 30)


const COLUMNS: = [["level", "Sort by Construction level", 0], ["altar", "Sort by Gilded altar", 1], ["nexus", "Sort by nexus tier", 3], 
	["jewellery", "Sort by jewellery box", 3], ["pool", "Sort by tier of pool", 5], ["occult", "Sort by occult altar", 4], ["armour", "Sort by armour stand", 1]]
const YES_NO: = [2, 7]

var main
var scroll: ScrollContainer
var grid: Control
var _town: = ""
var _rows: Array = []
var _sort: = 0
var _down: = false
var _only_here: = false
var _tick: TextureButton
var _post: Button
var _heads: Array = []


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "House Advertisement", close, FOOT_Y - 4)
	var well: = Panel.new()
	well.position = Vector2(LIST.position.x - 4, 34)
	well.size = Vector2(LIST.size.x + 26, LIST.end.y - 30)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(well)
	_header()
	scroll = ScrollContainer.new()
	scroll.position = LIST.position
	scroll.size = LIST.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(grid)
	var bar = Bank.Bar.new()
	bar.ui = self
	bar.position = Vector2(LIST.end.x + 2, LIST.position.y)
	bar.size = Vector2(16, LIST.size.y)
	add_child(bar)
	_footer()


func is_open() -> bool:
	return visible


func close() -> void :
	visible = false


func _label(text: String, rect: Rect2, colour: Color, align: = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: = Win.label(text, rect, colour, "p12")
	l.horizontal_alignment = align
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


func _line(parent: Control, x: float, y: float, h: float) -> void :
	var r: = ColorRect.new()
	r.color = LINE
	r.position = Vector2(x, y)
	r.size = Vector2(1, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)



func _header() -> void :
	var y: = 36.0
	_heads.clear()
	for i in COLUMNS.size() + 1:
		var rect: = Rect2(LIST.position.x, y, NAME_W, 24) if i == 0 else Rect2(COL_X + (i - 1) * COL_W, y, COL_W, 24)
		var b: = Button.new()
		b.position = rect.position
		b.size = rect.size
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.tooltip_text = "Sort by name" if i == 0 else String(COLUMNS[i - 1][1])
		var n: = i
		b.pressed.connect( func(): _sort_by(n))
		add_child(b)
		if i == 0:
			b.add_child(_label("Player Name", Rect2(4, 0, NAME_W - 16, 24), Win.ORANGE, HORIZONTAL_ALIGNMENT_LEFT))
		else:
			var icon: = TextureRect.new()
			icon.texture = Win.sprite("poh_board_" + String(COLUMNS[i - 1][0]))
			icon.position = Vector2((COL_W - 17) / 2 - 3, 3)
			icon.size = Vector2(17, 17)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(icon)
		var arrow: = TextureRect.new()
		arrow.position = Vector2(rect.size.x - 9, 10)
		arrow.size = Vector2(7, 5)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(arrow)
		_heads.append(arrow)
	var rule: = ColorRect.new()
	rule.color = LINE
	rule.position = Vector2(LIST.position.x, y + 24)
	rule.size = Vector2(LIST.size.x, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)
	_mark_sort()


func _footer() -> void :
	var y: = FOOT_Y + 6
	_tick = TextureButton.new()
	_tick.position = Vector2(12, y + 5)
	_tick.size = Vector2(16, 16)
	_tick.focus_mode = Control.FOCUS_NONE
	_tick.texture_normal = Win.sprite("checkbox_0")
	_tick.pressed.connect( func():
		_only_here = not _only_here
		_tick.texture_normal = Win.sprite("checkbox_1" if _only_here else "checkbox_0")
		_fill())
	add_child(_tick)
	var cap: = _label("Only houses from this portal", Rect2(32, y + 3, 176, 20), Win.ORANGE, HORIZONTAL_ALIGNMENT_LEFT)
	add_child(cap)
	_post = _button("Add House", Rect2(212, y + 1, 140, 24), func(): _send("add"))
	var r: = _button("Refresh Data", Rect2(358, y + 1, 140, 24), func(): _send("refresh"))
	r.icon = Win.sprite("poh_board_refresh")



func _button(text: String, rect: Rect2, on_press: Callable) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.clip_text = true
	Polished.button(b)
	b.pressed.connect(on_press)
	add_child(b)
	return b


func _send(what: String) -> void :
	if main != null:
		main.net.send_line("houseboard " + what)



func on_board(msg: Dictionary) -> void :
	if int(msg.get("close", 0)) == 1:
		close()
		return
	_town = String(msg.get("town", ""))
	_rows = msg.get("rows", [])
	_post.text = "Remove House" if int(msg.get("listed", 0)) == 1 else "Add House"
	_fill()
	if not visible:
		var vp: = get_viewport_rect().size
		var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
		scale = Vector2(fit, fit)
		position = ((vp - SIZE * fit) * 0.5).round()
		visible = true


func _sort_by(column: int) -> void :
	_down = not _down if _sort == column else column > 0
	_sort = column
	_mark_sort()
	_fill()


func _mark_sort() -> void :
	for i in _heads.size():
		(_heads[i] as TextureRect).texture = Win.sprite("poh_board_sort_down" if _down else "poh_board_sort_up") if i == _sort else null


func _fill() -> void :
	for c in grid.get_children():
		c.free()
	var rows: = _rows.filter( func(r): return not _only_here or String(r[8]) == _town)
	rows.sort_custom( func(a, b):
		if _sort > 0 and int(a[_sort]) != int(b[_sort]):
			return (int(a[_sort]) > int(b[_sort])) == _down
		return (String(a[0]).nocasecmp_to(String(b[0])) < 0) != (_sort == 0 and _down))
	if rows.is_empty():
		grid.add_child(_label("No houses are currently listed.", Rect2(0, 8, LIST.size.x, 20), Win.ORANGE))
	for i in rows.size():
		var r: Array = rows[i]
		var y: = i * CELL.y
		var name: = _label(String(r[0]), Rect2(4, y, NAME_W - 8, CELL.y), Win.ORANGE, HORIZONTAL_ALIGNMENT_LEFT)
		name.set_meta("row_name", true)
		grid.add_child(name)
		for c in COLUMNS.size():
			var v: = int(r[c + 1])
			var text: = ("Y" if v > 0 else "N") if (c + 1) in YES_NO else str(v)
			var colour: Color = WHITE if c > 0 and v >= int(COLUMNS[c][2]) else Win.ORANGE
			grid.add_child(_label(text, Rect2(COL_X - LIST.position.x + c * COL_W, y, COL_W, CELL.y), colour))
		var town: = String(r[8])
		var go: = TextureButton.new()
		go.texture_normal = Win.sprite("poh_board_enter_0")
		go.texture_hover = Win.sprite("poh_board_enter_1")
		go.position = Vector2(ARROW_X - LIST.position.x, y + 1)
		go.size = Vector2(32, 21)
		go.focus_mode = Control.FOCUS_NONE
		go.tooltip_text = "Enter House" if town == _town else """Enter House
""" + (("This house is located on %s." if town == "Aldarin" else "This house is located in %s.") % town)
		var owner: = String(r[0])
		go.pressed.connect( func(): _send("go " + owner))
		grid.add_child(go)
		var rule: = ColorRect.new()
		rule.color = LINE
		rule.position = Vector2(0, y + CELL.y - 1)
		rule.size = Vector2(LIST.size.x, 1)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(rule)
	var h: = maxf(rows.size() * CELL.y, LIST.size.y)
	for c in COLUMNS.size() + 1:
		_line(grid, COL_X - LIST.position.x + c * COL_W - 1, 0, h)
	grid.custom_minimum_size = Vector2(LIST.size.x, rows.size() * CELL.y)
	grid.size = Vector2(LIST.size.x, h)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

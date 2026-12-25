extends Control





const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const Bank: = preload("res://bank_ui.gd")
const SIZE: = Vector2(440, 330)
const CELL: = Vector2(0, 24)
const LIST: = Rect2(8, 62, 406, 222)
const NAME_W: = 150.0
const FOOT_Y: = 292.0
const WHITE: = Color(1, 1, 1)
const LINE: = Color8(46, 39, 30)

var main
var scroll: ScrollContainer
var grid: Control
var _rows: Array = []
var _sort: = 0
var _down: = false
var _heads: Array = []
var _count: Label


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "Players Online", close, FOOT_Y - 4)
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
	_count = _label("", Rect2(12, FOOT_Y + 7, SIZE.x - 24, 22), Win.ORANGE)
	add_child(_count)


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



func _header() -> void :
	var y: = 36.0
	_heads.clear()
	for i in 2:
		var rect: = Rect2(LIST.position.x, y, NAME_W, 24) if i == 0 else Rect2(LIST.position.x + NAME_W, y, LIST.size.x - NAME_W, 24)
		var b: = Button.new()
		b.position = rect.position
		b.size = rect.size
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.tooltip_text = "Sort by name" if i == 0 else "Sort by location"
		var n: = i
		b.pressed.connect( func(): _sort_by(n))
		add_child(b)
		var cap: = _label("Player Name" if i == 0 else "Location", Rect2(4, 0, rect.size.x - 16, 24), Win.ORANGE, HORIZONTAL_ALIGNMENT_LEFT)
		b.add_child(cap)
		var arrow: = TextureRect.new()
		arrow.position = Vector2(4 + cap.label_settings.font.get_string_size(cap.text, HORIZONTAL_ALIGNMENT_LEFT, -1, cap.label_settings.font_size).x + 6, 10)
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



func on_players(msg: Dictionary) -> void :
	if int(msg.get("close", 0)) == 1:
		close()
		return
	_rows = msg.get("rows", [])
	_fill()
	if not visible:
		var vp: = get_viewport_rect().size
		var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
		scale = Vector2(fit, fit)
		position = ((vp - SIZE * fit) * 0.5).round()
		visible = true


func _sort_by(column: int) -> void :
	_down = not _down if _sort == column else false
	_sort = column
	_mark_sort()
	_fill()


func _mark_sort() -> void :
	for i in _heads.size():
		(_heads[i] as TextureRect).texture = Win.sprite("poh_board_sort_down" if _down else "poh_board_sort_up") if i == _sort else null


func _fill() -> void :
	for c in grid.get_children():
		c.free()
	var rows: = _rows.duplicate()
	rows.sort_custom( func(a, b):
		var k: = String(a[_sort]).nocasecmp_to(String(b[_sort]))
		if k == 0:
			k = String(a[0]).nocasecmp_to(String(b[0]))
		return (k < 0) != _down)
	_count.text = "1 player online" if rows.size() == 1 else "%d players online" % rows.size()
	for i in rows.size():
		var r: Array = rows[i]
		var y: = i * CELL.y
		var badge: Texture2D = preload("res://chat.gd").rank_texture(int(r[2])) if r.size() > 2 else null
		var nx: = 4.0
		if badge != null:
			var b: = TextureRect.new()
			b.texture = badge
			b.position = Vector2(4, y + 6)
			b.size = Vector2(13, 11)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid.add_child(b)
			nx = 21.0
		var name: = _label(String(r[0]), Rect2(nx, y, NAME_W - 4 - nx, CELL.y), Win.ORANGE, HORIZONTAL_ALIGNMENT_LEFT)
		name.set_meta("row_name", true)
		grid.add_child(name)
		var place: = _label(String(r[1]), Rect2(NAME_W + 4, y, LIST.size.x - NAME_W - 8, CELL.y), WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		place.tooltip_text = String(r[1])
		place.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(place)
		var rule: = ColorRect.new()
		rule.color = LINE
		rule.position = Vector2(0, y + CELL.y - 1)
		rule.size = Vector2(LIST.size.x, 1)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(rule)
	var h: = maxf(rows.size() * CELL.y, LIST.size.y)
	var split: = ColorRect.new()
	split.color = LINE
	split.position = Vector2(NAME_W - 1, 0)
	split.size = Vector2(1, h)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(split)
	grid.custom_minimum_size = Vector2(LIST.size.x, rows.size() * CELL.y)
	grid.size = Vector2(LIST.size.x, h)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

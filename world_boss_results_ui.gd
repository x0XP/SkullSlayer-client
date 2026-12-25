extends Control




const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const Bank: = preload("res://bank_ui.gd")
const SIZE: = Vector2(440, 330)
const CELL: = Vector2(0, 24)
const LIST: = Rect2(8, 62, 406, 222)
const RANK_W: = 34.0
const DEALT_W: = 92.0
const TAKEN_W: = 92.0
const FOOT_Y: = 292.0
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color("ffff00")
const RED: = Color("ff6a5a")
const LINE: = Color8(46, 39, 30)

var main
var my_name: = ""
var scroll: ScrollContainer
var grid: Control
var _rows: Array = []
var _count: Label


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "World Boss Results", close, FOOT_Y - 4)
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


func _name_w() -> float:
	return LIST.size.x - RANK_W - DEALT_W - TAKEN_W



func _header() -> void :
	var y: = 36.0
	var x: = LIST.position.x
	add_child(_label("#", Rect2(x, y, RANK_W, 24), Win.ORANGE))
	add_child(_label("Player Name", Rect2(x + RANK_W + 4, y, _name_w() - 4, 24), Win.ORANGE, HORIZONTAL_ALIGNMENT_LEFT))
	add_child(_label("Damage dealt", Rect2(x + RANK_W + _name_w(), y, DEALT_W, 24), Win.ORANGE, HORIZONTAL_ALIGNMENT_RIGHT))
	add_child(_label("Damage taken", Rect2(x + RANK_W + _name_w() + DEALT_W, y, TAKEN_W - 4, 24), Win.ORANGE, HORIZONTAL_ALIGNMENT_RIGHT))
	var rule: = ColorRect.new()
	rule.color = LINE
	rule.position = Vector2(x, y + 24)
	rule.size = Vector2(LIST.size.x, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)


static func number(v: int) -> String:
	return preload("res://world_boss_dmg_ui.gd").number(v)



func on_wbresult(msg: Dictionary) -> void :
	_rows = msg.get("rows", [])
	_fill(str(msg.get("boss", "World boss")))
	if not visible:
		var vp: = get_viewport_rect().size
		var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
		scale = Vector2(fit, fit)
		position = ((vp - SIZE * fit) * 0.5).round()
		visible = true



func state_text() -> String:
	var t: = PackedStringArray([_count.text])
	for r in _rows.size():
		t.append("%d. %s %s %s" % [r + 1, _rows[r][0], number(int(_rows[r][1])), number(int(_rows[r][2]))])
	return "\n".join(t)


func _fill(boss: String) -> void :
	for c in grid.get_children():
		c.free()
	var total: = 0
	for r in _rows:
		total += int(r[1])
	_count.text = "%s: %d player%s, %s damage" % [boss, _rows.size(), "" if _rows.size() == 1 else "s", number(total)]
	for i in _rows.size():
		var r: Array = _rows[i]
		var y: = i * CELL.y
		var me: = str(r[0]).to_lower() == my_name.to_lower() and my_name != ""
		var col: = YELLOW if me else WHITE
		grid.add_child(_label(str(i + 1), Rect2(0, y, RANK_W, CELL.y), Win.ORANGE))
		grid.add_child(_label(str(r[0]), Rect2(RANK_W + 4, y, _name_w() - 8, CELL.y), YELLOW if me else Win.ORANGE, HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(_label(number(int(r[1])), Rect2(RANK_W + _name_w(), y, DEALT_W - 4, CELL.y), col, HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(_label(number(int(r[2])), Rect2(RANK_W + _name_w() + DEALT_W, y, TAKEN_W - 8, CELL.y), YELLOW if me else RED, HORIZONTAL_ALIGNMENT_RIGHT))
		var rule: = ColorRect.new()
		rule.color = LINE
		rule.position = Vector2(0, y + CELL.y - 1)
		rule.size = Vector2(LIST.size.x, 1)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(rule)
	var h: = maxf(_rows.size() * CELL.y, LIST.size.y)
	grid.custom_minimum_size = Vector2(LIST.size.x, _rows.size() * CELL.y)
	grid.size = Vector2(LIST.size.x, h)
	scroll.scroll_vertical = 0


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

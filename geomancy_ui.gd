extends Control




const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const Bank: = preload("res://bank_ui.gd")
const Bundle: = preload("res://asset_bundle.gd")
const SIZE: = Vector2(800, 420)
const CELL: = Vector2(0, 30)
const LIST: = Rect2(8, 62, 746, 312)
const FOOT_Y: = 382.0
const COLS: = [34.0, 214.0, 126.0, 122.0, 250.0]
const WHITE: = Color(1, 1, 1)
const GREEN: = Color8(0, 255, 0)
const RED: = Color8(255, 60, 40)
const LINE: = Color8(46, 39, 30)
const COMPOST: = ["", "Compost", "Supercompost", "Ultracompost"]

var main
var scroll: ScrollContainer
var grid: Control
var _rows: Array = []
var _count: Label
var _tex: = {}


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "Geomancy", close, FOOT_Y - 4)
	var well: = Panel.new()
	well.position = Vector2(LIST.position.x - 4, 34)
	well.size = Vector2(LIST.size.x + 26, LIST.end.y - 30)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(well)
	var x: = LIST.position.x + COLS[0]
	var heads: = ["Place", "Crop", "Status", "Details"]
	for i in 4:
		var w: float = COLS[i + 1] if i < 3 else LIST.end.x - x
		add_child(_label(heads[i], Rect2(x + 4, 36, w - 8, 24), Win.ORANGE, HORIZONTAL_ALIGNMENT_LEFT))
		x += w
	var rule: = ColorRect.new()
	rule.color = LINE
	rule.position = Vector2(LIST.position.x, 60)
	rule.size = Vector2(LIST.size.x, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)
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


func _icon(item: int) -> Texture2D:
	if item <= 0:
		return null
	if not _tex.has(item):
		var img: Image = Bundle.image("res://assets/ui/items/%d.png" % item)
		_tex[item] = ImageTexture.create_from_image(img) if img != null else null
	return _tex[item]



func on_geomancy(msg: Dictionary) -> void :
	var rows: Array = msg.get("rows", [])
	var order: Array = range(rows.size())
	order.sort_custom( func(a, b):
		var pa: = not String(rows[a][3]) in ["empty", "weeds"]
		var pb: = not String(rows[b][3]) in ["empty", "weeds"]
		return a < b if pa == pb else pa)
	_rows = order.map( func(i): return rows[i])
	_fill()
	if not visible:
		var vp: = get_viewport_rect().size
		var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
		scale = Vector2(fit, fit)
		position = ((vp - SIZE * fit) * 0.5).round()
		visible = true


func _status(r: Array) -> Array:
	var phase: = String(r[3])
	match phase:
		"grow":
			return ["Growing %d / %d" % [int(r[4]), int(r[5])], WHITE]
		"sick":
			return ["Diseased", RED]
		"dead":
			return ["Dead", RED]
		"ready":
			return ["Ready", GREEN]
		"weeds":
			return ["Weeds", WHITE]
	return ["Empty", WHITE]


func _details(r: Array) -> String:
	var parts: = PackedStringArray()
	if int(r[7]) > 0:
		parts.append(COMPOST[clampi(int(r[7]), 0, 3)])
	if int(r[8]) == 1:
		parts.append("Watered")
	if int(r[6]) == 1:
		parts.append("Protected")
	if int(r[9]) >= 0 and String(r[3]) in ["grow", "sick", "ready"]:
		parts.append("%d left" % int(r[9]))
	return ", ".join(parts)


func _fill() -> void :
	for c in grid.get_children():
		c.free()
	var planted: = 0
	for i in _rows.size():
		var r: Array = _rows[i]
		var y: = i * CELL.y
		if not String(r[3]) in ["empty", "weeds"]:
			planted += 1
		var tex: = _icon(int(r[10]))
		if tex != null:
			var ic: = TextureRect.new()
			ic.texture = tex
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.position = Vector2(4, y + 2)
			ic.size = Vector2(26, 26)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid.add_child(ic)
		var st: = _status(r)
		var details: = _details(r)
		var x: = COLS[0]
		var cells: = [["%s (%s)" % [r[0], r[1]], WHITE, COLS[1]], [String(r[2]) if not String(r[3]) in ["empty", "weeds"] else "", Win.ORANGE, COLS[2]], [String(st[0]), st[1], COLS[3]], [details, WHITE, COLS[4]]]
		for c in cells:
			var l: = _label(String(c[0]), Rect2(x + 4, y, float(c[2]) - 8, CELL.y), c[1], HORIZONTAL_ALIGNMENT_LEFT)
			l.tooltip_text = String(c[0])
			l.mouse_filter = Control.MOUSE_FILTER_PASS
			grid.add_child(l)
			x += float(c[2])
		var rule: = ColorRect.new()
		rule.color = LINE
		rule.position = Vector2(0, y + CELL.y - 1)
		rule.size = Vector2(LIST.size.x, 1)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(rule)
	_count.text = "%d patches, %d planted" % [_rows.size(), planted]
	var h: = maxf(_rows.size() * CELL.y, LIST.size.y)
	grid.custom_minimum_size = Vector2(LIST.size.x, _rows.size() * CELL.y)
	grid.size = Vector2(LIST.size.x, h)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

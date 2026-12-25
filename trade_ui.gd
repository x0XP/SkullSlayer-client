extends Control







signal command(line: String)
signal ended

const US: = preload("res://ui_scale.gd")
const Classic: = preload("res://osrs_window.gd")
const SIZE: = Vector2(488, 318)
const COLS: = 4
const PITCH: = Vector2(44, 34)
const MINE: = Rect2(8, 54, 230, 218)
const THEIRS: = Rect2(250, 54, 230, 218)
const ORANGE: = Color8(255, 152, 31)
const YELLOW: = Color(1.0, 1.0, 0.0)
const WHITE: = Color(1, 1, 1)
const GREEN: = Color(0.0, 1.0, 0.0)
const RED: = Color(1.0, 0.0, 0.0)

var items_ui: Control
var ask: Callable
var menu: Callable
var root: Control
var title: Label
var stage: = 0
var partner: = ""
var _mine: Array = []
var _theirs: Array = []
var _removed: Array = []
var _acc: = [false, false]
var _mine_grid: Control
var _theirs_grid: Control
var _mine_title: Label
var _theirs_title: Label
var _mine_value: Label
var _theirs_value: Label
var _free_slots: Label
var _status: Label
var _question: Label
var _give: RichTextLabel
var _get: RichTextLabel
var _accept: Button
var _flash: = 0.0


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	title = preload("res://polished_ui.gd").frame(root, SIZE, "Trading With:", decline, SIZE.y - 14.0)
	var divider: = ColorRect.new()
	divider.color = Color("82745c")
	divider.position = Vector2(243, 34)
	divider.size = Vector2(2, SIZE.y - 48)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(divider)
	_mine_title = _label("Your Offer:", Rect2(MINE.position.x, 34, MINE.size.x, 18), ORANGE)
	_theirs_title = _label("Their Offer:", Rect2(THEIRS.position.x, 34, THEIRS.size.x, 18), ORANGE)
	_mine_grid = _box(MINE)
	_theirs_grid = _box(THEIRS)
	_mine_value = _label("", Rect2(MINE.position.x, MINE.end.y + 2, MINE.size.x, 16), YELLOW, "p11", 12)
	_theirs_value = _label("", Rect2(THEIRS.position.x, THEIRS.end.y + 2, THEIRS.size.x, 16), YELLOW, "p11", 12)
	_question = _label("Are you sure you want to make this trade?", Rect2(0, 34, SIZE.x, 18), WHITE)
	_give = _text_box(MINE)
	_get = _text_box(THEIRS)
	_free_slots = _label("", Rect2(194, 58, 100, 52), YELLOW, "p11", 12)
	_free_slots.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_free_slots.add_theme_stylebox_override("normal", preload("res://polished_ui.gd").box(false, true))
	_accept = _button("Accept", Rect2(204, 146, 80, 34), "grey", accept)
	_button("Decline", Rect2(204, 220, 80, 34), "red", decline)
	_status = _label("", Rect2(8, SIZE.y - 25, SIZE.x - 16, 18), WHITE, "p12", 16)


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(SIZE, vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]


func is_open() -> bool:
	return visible


func _label(text: String, rect: Rect2, colour: Color, font: = "p12", size: = 16) -> Label:
	var l: = Classic.label(text, rect, colour, font, size)
	root.add_child(l)
	return l



func _box(rect: Rect2) -> Control:
	var back: = Panel.new()
	back.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, true))
	back.position = rect.position
	back.size = rect.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)
	var scroll: = ScrollContainer.new()
	scroll.position = rect.position + Vector2(2, 2)
	scroll.size = rect.size - Vector2(4, 4)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var grid: = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(grid)
	return grid


func _text_box(rect: Rect2) -> RichTextLabel:
	var t: = RichTextLabel.new()
	t.bbcode_enabled = true
	t.position = rect.position + Vector2(4, 2)
	t.size = rect.size - Vector2(8, 4)
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.add_theme_font_override("normal_font", preload("res://ui_font.gd").get_font("p12"))
	t.add_theme_font_size_override("normal_font_size", 16)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	t.add_theme_constant_override("shadow_offset_x", 1)
	t.add_theme_constant_override("shadow_offset_y", 1)
	t.visible = false
	root.add_child(t)
	return t


func _button(text: String, rect: Rect2, colour: String, cb: Callable) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, preload("res://polished_ui.gd").box(st == "pressed"))
	b.add_child(Classic.label(text, Rect2(Vector2.ZERO, rect.size), GREEN if colour == "grey" else RED))
	b.pressed.connect(cb)
	root.add_child(b)
	return b


func accept() -> void :
	command.emit("trade accept")




func decline() -> void :
	if visible:
		command.emit("trade decline")
		ended.emit()



func on_trade(msg: Dictionary) -> void :
	stage = int(msg.get("stage", 0))
	if stage == 0:
		visible = false
		return
	partner = str(msg.get("name", ""))
	_mine = _pairs(msg.get("mine", []))
	_theirs = _pairs(msg.get("theirs", []))
	_removed = msg.get("rm", [])
	var acc: Array = msg.get("acc", [0, 0])
	_acc = [int(acc[0]) == 1, int(acc[1]) == 1]
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	title.text = "Trading With: " + partner
	_theirs_title.text = partner + "'s Offer:"
	var first: = stage == 1
	_free_slots.visible = first
	_free_slots.text = "%s has %d free inventory slots." % [partner, int(msg.get("free", 0))]
	for n in [_mine_grid.get_parent(), _theirs_grid.get_parent(), _mine_value, _theirs_value, _mine_title, _theirs_title]:
		(n as CanvasItem).visible = first
	_question.visible = not first
	_give.visible = not first
	_get.visible = not first
	_mine_value.text = "Value: %s coins" % _commas(int(msg.get("mv", 0)))
	_theirs_value.text = "Value: %s coins" % _commas(int(msg.get("tv", 0)))
	if first:
		_fill(_mine_grid, _mine, true)
		_fill(_theirs_grid, _theirs, false)
	else:
		_give.text = ""
		_give.append_text("[color=#ff981f]You are about to give:[/color]\n" + _written(_mine))
		_get.text = ""
		_get.append_text("[color=#ff981f]In return you will receive:[/color]\n" + _written(_theirs))
	if _acc[1]:
		_status.text = "Other player has accepted."
	elif _acc[0]:
		_status.text = "Waiting for other player..."
	elif first:
		var free: = int(msg.get("free", 0))
		_status.text = ""
	else:
		_status.text = ""


func _pairs(flat: Array) -> Array:
	var out: Array = []
	for i in range(0, flat.size() - 1, 2):
		out.append([int(flat[i]), int(flat[i + 1])])
	return out



func _written(list: Array) -> String:
	if list.is_empty():
		return "Absolutely nothing!"
	var lines: Array = []
	for e in list:
		var nm: = _item_name(int(e[0])).replace("[", "[lb]")
		lines.append(nm + (" x [color=#ffff00]%s[/color]" % _commas(int(e[1])) if int(e[1]) > 1 else ""))
	return "\n".join(lines)


func _fill(grid: Control, list: Array, mine: bool) -> void :
	for c in grid.get_children():
		c.queue_free()
	var cells: Array = list.duplicate()
	if not mine:
		for id in _removed:
			cells.append([int(id), -1])
	grid.custom_minimum_size = Vector2(COLS * PITCH.x, ceili(cells.size() / float(COLS)) * PITCH.y + 2)


	var x0: = 4.0 if mine else THEIRS.size.x - 8.0 - (COLS - 1) * PITCH.x - 36.0
	for n in cells.size():
		var e: Array = cells[n]
		var id: int = e[0]
		var count: int = e[1]
		var cell: = Control.new()
		cell.position = Vector2(x0, 2) + Vector2(n % COLS, n / COLS) * PITCH
		cell.size = Vector2(36, 32)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.tooltip_text = _item_name(id) + (" x %s" % _commas(count) if count > 1 else "")
		if count < 0:
			cell.tooltip_text = "%s took back %s" % [partner, _item_name(id)]
		var icon: = TextureRect.new()
		icon.texture = items_ui.icon_for(id, maxi(count, 1)) if items_ui != null else null
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if count < 0:
			icon.modulate = Color(1, 1, 1, 0.35)
		cell.add_child(icon)
		if count > 1:
			var cnt: = Classic.label(_short(count), Rect2(-1, -1, 40, 16), YELLOW, "p11", 12)
			cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cnt.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			cell.add_child(cnt)
		if count < 0:
			var bang: = Classic.label("!", Rect2(0, 0, 36, 32), RED, "b12", 32)
			bang.name = "Bang"
			cell.add_child(bang)
		if mine:
			cell.gui_input.connect( func(ev): _on_mine(ev, id, count))
		grid.add_child(cell)


func _on_mine(ev: InputEvent, id: int, count: int) -> void :
	if not (ev is InputEventMouseButton and ev.pressed):
		return
	if ev.button_index == MOUSE_BUTTON_LEFT:
		command.emit("trade remove %d 1" % id)
	elif ev.button_index == MOUSE_BUTTON_RIGHT and menu.is_valid():
		var nm: = _item_name(id)
		var opts: Array = [["Remove", nm, func(): command.emit("trade remove %d 1" % id)]]
		if count > 1:
			opts.append(["Remove-5", nm, func(): command.emit("trade remove %d 5" % id)])
			opts.append(["Remove-10", nm, func(): command.emit("trade remove %d 10" % id)])
			opts.append(["Remove-All", nm, func(): command.emit("trade remove %d 0" % id)])
			opts.append(["Remove-X", nm, func(): ask.call("Enter amount:", func(t: String):
				var n: = _amount(t)
				if n > 0:
					command.emit("trade remove %d %d" % [id, n]), 12)])
		menu.call(opts)




static func _amount(t: String) -> int:
	var s: = t.strip_edges().to_lower().replace(",", "")
	var mul: = 1
	if s.ends_with("k"):
		mul = 1000
	elif s.ends_with("m"):
		mul = 1000000
	elif s.ends_with("b"):
		mul = 1000000000
	if mul > 1:
		s = s.substr(0, s.length() - 1)
	if not s.is_valid_float():
		return 0
	return clampi(int(s.to_float() * mul), 0, 2147483647)


func _process(delta: float) -> void :
	if not visible or _removed.is_empty():
		return
	_flash += delta
	var on: = int(_flash * 3.0) % 2 == 0
	for c in _theirs_grid.get_children():
		var b: = c.get_node_or_null("Bang")
		if b != null:
			(b as CanvasItem).visible = on


func _item_name(id: int) -> String:
	return items_ui.item_name(id) if items_ui != null else "Item %d" % id


func _commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out



func _short(n: int) -> String:
	if n >= 10000000:
		return "%dM" % (n / 1000000)
	if n >= 100000:
		return "%dK" % (n / 1000)
	return str(n)

extends "res://shop_ui.gd"







const WINDOW_SIZE: = Vector2(640, 460)
const GRID: = Rect2(14, 40, 446, 362)
const CELL: = Vector2(104, 82)
const GRID_COLS: = 4
const SIDE: = Rect2(470, 40, 156, 362)
const FOOTER: = 410.0
const WHITE: = Color(1.0, 1.0, 1.0)
const NAME_OFF: = Color8(200, 196, 186)
const Polished: = preload("res://polished_ui.gd")

var data: = {}
var _icons: = {}
var _grid: GridContainer
var _level: Label
var _mode: Label
var _facts: Label
var _footer_line: Label
var _clear: Button


func _build() -> void :
	root.size = WINDOW_SIZE
	title = Polished.frame(root, WINDOW_SIZE, "Invocation Board", close, FOOTER)
	var f: = FileAccess.open("res://assets/ui/toa_invocations.json", FileAccess.READ)
	if f != null:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary: _icons = parsed
	scroll = ScrollContainer.new()
	scroll.position = GRID.position
	scroll.size = GRID.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = GRID_COLS
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_grid)
	var side: = Panel.new()
	side.position = SIDE.position
	side.size = SIDE.size
	side.add_theme_stylebox_override("panel", Polished.box(false, true))
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(side)
	root.add_child(_label("Raid Level", Rect2(SIDE.position.x, 50, SIDE.size.x, 20), ORANGE, "b12"))
	_level = _label("", Rect2(SIDE.position.x, 72, SIDE.size.x, 40), Polished.GOLD, "b12", 32)
	_level.label_settings.font = UiFont.get_scaled("b12")
	root.add_child(_level)
	_mode = _label("", Rect2(SIDE.position.x, 114, SIDE.size.x, 20), WHITE)
	root.add_child(_mode)
	_facts = _label("", Rect2(SIDE.position.x + 8, 146, SIDE.size.x - 16, 248), ORANGE)
	_facts.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_facts.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_facts)
	_clear = Button.new()
	_clear.position = Vector2(14, FOOTER + 12)
	_clear.size = Vector2(110, 28)
	_clear.focus_mode = Control.FOCUS_NONE
	_clear.text = "Clear All"
	Polished.button(_clear)
	_clear.pressed.connect( func(): command.emit("say /toa inv clear"))
	root.add_child(_clear)
	_footer_line = _label("", Rect2(136, FOOTER + 12, WINDOW_SIZE.x - 150, 28), ORANGE)
	_footer_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_footer_line.clip_text = true
	_footer_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	root.add_child(_footer_line)


func place(vp: Vector2) -> void :
	var scale_factor: = preload("res://ui_scale.gd").window(vp, WINDOW_SIZE)
	root.scale = Vector2.ONE * scale_factor
	position = ((vp - WINDOW_SIZE * scale_factor) / 2).round()



func on_board(msg: Dictionary) -> void :
	data = msg
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		scroll.scroll_vertical = 0
	_refresh_board()


func close() -> void :
	_hide()


func _refresh_board() -> void :
	var on: Array = data.get("on", [])
	var can: = int(data.get("can", 0)) == 1
	var level: = int(data.get("level", 0))
	_level.text = str(level)
	_mode.text = "%s mode" % String(data.get("mode", ""))
	var attempts: = int(data.get("attempts", -1))
	var time: = int(data.get("time", -1))
	var lines: = [
		"Invocations: %d" % on.size(), 
		"Attempts: %s" % ("Unlimited" if attempts < 0 else str(attempts)), 
		"Time limit: %s" % ("None" if time < 0 else "%d minutes" % time), 
		"Path level: %d" % int(data.get("path", 0)), 
	]
	if not can:
		lines.append("\nSet by %s." % String(data.get("leader", "")))
	_facts.text = "\n".join(lines)
	_clear.visible = can
	_footer_line.text = "Mode: %s    Raid Level: %d" % [String(data.get("mode", "")), level]
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for row in data.get("list", []):
		_card(row, String(row[0]) in on, can)


class InvocationCard extends Button:
	var head: = ""
	var body: = ""
	func _make_custom_tooltip(_text: String) -> Object:
		var box: = VBoxContainer.new()
		box.add_child(preload("res://skin_tooltip.gd").tip(head, Color("ffe04a")))
		box.add_child(preload("res://skin_tooltip.gd").tip(body, Color.WHITE, 270))
		for line in box.get_children():
			line.set_meta("no_pixel_aa", true)
			line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			line.add_theme_font_override("font", preload("res://ui_font.gd").get_font("p12"))
			line.add_theme_font_size_override("font_size", 16)
			line.add_theme_color_override("font_shadow_color", Color.BLACK)
			line.add_theme_constant_override("shadow_offset_x", 1)
			line.add_theme_constant_override("shadow_offset_y", 1)
		return box



func _card(row: Array, active: bool, can: bool) -> void :
	var key: = String(row[0])
	var card: = InvocationCard.new()
	card.head = "%s (+%d)" % [String(row[1]), int(row[2])]
	card.body = String(row[3])
	if int(row[4]) == 0:
		card.body += "\n\nCounts in the raid level; its room's change is not built yet."
	card.tooltip_text = card.body
	card.custom_minimum_size = CELL
	card.focus_mode = Control.FOCUS_NONE
	Polished.button(card, active)
	if can:
		card.pressed.connect( func(): command.emit("say /toa inv toggle " + key))
	else:
		card.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var pair: Array = _icons.get(key, [])
	var icon: = TextureRect.new()
	icon.position = Vector2((CELL.x - 35) / 2, 6)
	icon.size = Vector2(35, 35)
	icon.texture = Classic.sprite(String(pair[0 if active else 1])) if pair.size() == 2 else null
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	var name_label: = _label("", Rect2(2, 42, CELL.x - 4, 36), Polished.GOLD if active else NAME_OFF, "p11", 14)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	name_label.text = String(row[1])
	card.add_child(name_label)
	_grid.add_child(card)

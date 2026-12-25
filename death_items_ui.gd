extends Control



const Win: = preload("res://osrs_window.gd")
const Items: = preload("res://items_ui.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(530, 322)
const SIDE_X: = 344.0
const SIDE: = Rect2(SIDE_X, 0, SIZE.x - SIDE_X - 6, 0)
const CELL: = Vector2(41, 36)
const COLUMNS: = 8
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)
const RED: = Color(1, 0.2, 0.2)

var main
var _keep: Control
var _lost: Control
var _info: Control


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Win.frame(self, SIZE, "Items Kept on Death", close, 29.0)
	Win.tile(self, "miscgraphics_2", Rect2(SIDE_X - 6, 33, 6, SIZE.y - 39), Rect2(15, 0, 6, 36))
	add_child(_heading("Items you will keep on death:", 38))
	_keep = _grid(Vector2(12, 56))
	add_child(_keep)
	add_child(_heading("Items you will lose on death:", 98))
	var scroll: = ScrollContainer.new()
	scroll.position = Vector2(12, 116)
	scroll.size = Vector2(SIDE_X - 22, SIZE.y - 124)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_lost = _grid(Vector2.ZERO)
	scroll.add_child(_lost)
	_info = Control.new()
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)


func _heading(text: String, y: float) -> Label:
	var l: = Win.label(text, Rect2(12, y, SIDE_X - 24, 16), Win.ORANGE, "b12")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _grid(at: Vector2) -> Control:
	var g: = Control.new()
	g.position = at
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	return g


func is_open() -> bool:
	return visible


func open() -> void :
	scale = Vector2(US.s, US.s)
	position = ((get_viewport_rect().size - SIZE * US.s) * 0.5).round()
	visible = true
	main.net.send_line("deathinfo")


func close() -> void :
	visible = false



func refresh() -> void :
	if visible:
		main.net.send_line("deathinfo")



func on_deathinfo(msg: Dictionary) -> void :
	_fill(_keep, msg.get("kept", []))
	_fill(_lost, msg.get("lost", []))
	for c in _info.get_children():
		c.free()
	var y: = 38.0
	y = _info_line("Showing info for:", "Wilderness PvP", y)
	y = _info_line("Items kept:", str(int(msg.get("keep", 0))), y)
	var skulled: = int(msg.get("skull", 0)) == 1
	y = _info_line("Skull:", "Skulled" if skulled else "None", y, RED if skulled else WHITE)
	y = _info_line("Protect Item:", "On" if int(msg.get("protect", 0)) == 1 else "Off", y)
	y = _info_line("Guide risk value:", Items._fmt(int(msg.get("risk", 0))), y)
	var note: = "These are borrowed items:\ndying costs you nothing." if int(msg.get("safe", 0)) == 1 else "Applies when another\nplayer kills you in\nthe Wilderness."
	var l: = Win.label(note, Rect2(SIDE.position.x, y + 4, SIDE.size.x, 70), Win.ORANGE, "p11", 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(SIDE.size.x, 70)
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_info.add_child(l)


func _info_line(title: String, value: String, y: float, colour: = WHITE) -> float:
	_info.add_child(Win.label(title, Rect2(SIDE.position.x, y, SIDE.size.x, 16), Win.ORANGE, "p12"))
	_info.add_child(Win.label(value, Rect2(SIDE.position.x, y + 15, SIDE.size.x, 16), colour, "p12"))
	return y + 36.0


func _fill(grid: Control, raw: Array) -> void :
	for c in grid.get_children():
		c.free()
	var items: Control = main.items_ui
	var n: = raw.size() / 2
	for i in n:
		var id: = int(raw[i * 2])
		var count: = int(raw[i * 2 + 1])
		var icon: = preload("res://skin_tooltip.gd").new()
		icon.colour = items.name_colour(id, Color(0, 0, 0, 0))
		icon.texture = items.icon_for(id, count)
		icon.position = Vector2((i % COLUMNS) * CELL.x, (i / COLUMNS) * CELL.y)
		icon.tooltip_text = items.item_name(id)
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(icon)
		if count > 1:
			var f: Array = Items.format_count(count)
			var lab: = Win.label(str(f[0]), Rect2(0, -2, 36, 14), f[1], "p11", 12)
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			icon.add_child(lab)
	grid.custom_minimum_size = Vector2(COLUMNS * CELL.x, ceili(float(n) / COLUMNS) * CELL.y)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

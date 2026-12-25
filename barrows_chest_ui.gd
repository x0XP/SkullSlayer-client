extends "res://shop_ui.gd"






const Polished: = preload("res://polished_ui.gd")
const WIN: = Vector2(230, 200)
const GRID: = Vector2(86, 38)
const STEP: = Vector2(44, 42)
const GRID_COLS: = 3

var loot: Array = []
var claim: = "barrowsclaim"
var _choice: = false
const CHOICE_H: = 38.0


func _win() -> Vector2:
	return WIN + Vector2(0, CHOICE_H if _choice else 0.0)


func _build() -> void :
	title = Classic.frame(root, _win(), "Barrows chest", close, WIN.y - 6)
	var chest: = TextureRect.new()
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/barrows_chest.png"))
	if img != null and not img.is_empty():
		chest.texture = ImageTexture.create_from_image(img)
	chest.position = Vector2(8, WIN.y - 6 - 129)
	chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chest)
	grid = Control.new()
	grid.position = GRID
	root.add_child(grid)
	if _choice:
		_send_button("Send to bag", Rect2(7, WIN.y + 4, 105, 28), claim)
		_send_button("Send to bank", Rect2(118, WIN.y + 4, 105, 28), claim + " bank")



func _send_button(text: String, rect: Rect2, line: String) -> void :
	var b: = Button.new()
	Polished.button(b)
	b.text = text
	b.clip_text = true
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect( func():
		command.emit(line)
		_hide())
	root.add_child(b)


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(_win(), vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]



func on_chest(msg: Dictionary) -> void :
	loot = msg.get("items", [])
	claim = String(msg.get("claim", "barrowsclaim"))
	var choice: = bool(msg.get("choice", false))
	if choice != _choice:
		_choice = choice
		for c in root.get_children():
			c.free()
		_build()
	if title != null:
		title.text = String(msg.get("title", "Barrows chest"))
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void :
	if visible:
		command.emit(claim)
		_hide()


func _refresh() -> void :
	for c in grid.get_children():
		c.queue_free()
	for n in loot.size():
		var id: = int(loot[n][0])
		var count: = int(loot[n][1])
		var cell: = Control.new()
		cell.position = Vector2(n % GRID_COLS, n / GRID_COLS) * STEP
		cell.size = Vector2(36, 32)
		cell.tooltip_text = "%s x %s" % [_item_name(id), _commas(count)] if count > 1 else _item_name(id)
		var icon: = TextureRect.new()
		icon.texture = items_ui.icon_for(id, count) if items_ui != null else null
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		if count > 1:
			var cnt: = _label(str(count), Rect2(-1, -1, 40, 16), YELLOW, "p11", 12)
			cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cnt.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			cell.add_child(cnt)
		grid.add_child(cell)

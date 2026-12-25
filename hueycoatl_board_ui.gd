extends "res://shop_ui.gd"








const TEXT: = Color8(153, 231, 255)
const BOARD: = Vector2(536, 337)
const MODAL: = Vector2(10, 2)
const BLOCK: = Vector2(58, 58)
const ROWS: = Vector2(60, 107)
const KEYS: = [["Personal Killcount", "pk"], ["Personal Deaths", "pd"], ["Personal Best Time", "pb"], 
	["Global Killcount", "gk"], ["Global Deaths", "gd"], ["Global Best Time", "gb"]]

var _values: = {}
var _board: TextureRect
var _title: Label
var _heads: Array = []
var _cells: Array = []


func _build() -> void :
	var board: = TextureRect.new()
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.stretch_mode = TextureRect.STRETCH_SCALE
	board.texture = _png("board")
	_board = board
	board.size = BOARD
	board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	board.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(board)

	_title = _label("Hueycoatl Statistics", Rect2(MODAL + BLOCK + Vector2(2 + 103.5, 2 + 5), Vector2(190, 14)), TEXT, "b12", 16)
	root.add_child(_title)
	for i in KEYS.size():
		var at: = MODAL + ROWS + Vector2(8 if i < 3 else 197, 4 + 63 * (i % 3))
		var head: = _label(KEYS[i][0], Rect2(at, Vector2(190, 14)), TEXT, "b12", 16)
		root.add_child(head)
		var value: = _label("-", Rect2(at + Vector2(0, 17), Vector2(190, 14)), TEXT, "p12", 16)
		value.clip_text = true
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		root.add_child(value)
		_values[KEYS[i][1]] = value
		_heads.append(head)
		_cells.append(value)
	var x: = TextureButton.new()
	x.texture_normal = _png("close")
	x.position = MODAL + Vector2(458 + 4, 27 + 5)
	x.tooltip_text = "Close"
	x.pressed.connect(close)
	root.add_child(x)


func _png(name: String) -> Texture2D:
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/hueycoatl/%s.png" % name))
	return ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(BOARD, vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]



func on_board(msg: Dictionary) -> void :
	if _title != null:
		_title.text = String(msg.get("title", "Hueycoatl Statistics"))
		_title.position = MODAL + BLOCK + Vector2(2 + 103.5, float(msg.get("title_top", 2)) + 5)
	if _board != null:
		_board.texture = _png(String(msg.get("art", "board")))
	var colour: = Color(String(msg.get("color", "99e7ff")))
	var rows: Array = msg.get("rows", [])
	if rows.is_empty():
		for i in KEYS.size():
			_heads[i].text = KEYS[i][0]
		for k in _values:
			_values[k].text = String(msg.get(k, "-"))

	var per: = ceili(rows.size() / 2.0) if not rows.is_empty() else 3
	var top: = float(msg.get("rows_top", ROWS.y - BLOCK.y)) if not rows.is_empty() else ROWS.y - BLOCK.y
	for i in _heads.size():
		var used: = rows.is_empty() or i < rows.size()
		_heads[i].visible = used
		_cells[i].visible = used
		if not rows.is_empty() and used:
			var at: = MODAL + Vector2(ROWS.x, BLOCK.y + top) + Vector2(8 if i < per else 197, 4 + 63 * (i % per))
			_heads[i].position = at
			_cells[i].position = at + Vector2(0, 17)
			_heads[i].text = String(rows[i][0])
			_cells[i].text = String(rows[i][1])
		elif rows.is_empty():
			var at: = MODAL + ROWS + Vector2(8 if i < 3 else 197, 4 + 63 * (i % 3))
			_heads[i].position = at
			_cells[i].position = at + Vector2(0, 17)
	for l in _heads + _cells + [_title]:
		(l as Label).add_theme_color_override("font_color", colour)
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void :
	_hide()

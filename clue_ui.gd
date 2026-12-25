extends Control










const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const OsrsWindow: = preload("res://osrs_window.gd")
const DIR: = "res://assets/ui/clue/"
const SIZE: = Vector2(512, 334)
const CLOSE_AT: = Vector2(401, 17)
const SCROLL_INK: = Color8(64, 16, 0)
const BOARD: = Color8(55, 28, 0)
const ORANGE: = Color8(255, 152, 31)
const WHITE: = Color8(255, 255, 255)
const LIGHT_SIZE: = Vector2(338, 290)
const BULB: = Vector2(36, 32)
const PIECE: = Vector2(40, 40)
const SWITCH: = Vector2(68, 31)
const SWITCH_X: = [8.0, 84.0, 160.0, 236.0]
const ITEM: = Vector2(36, 32)
const ITEM_SHADOW: = Color8(51, 51, 51)

var main
var kind: = ""
var _tex: = {}
var _index: = {}
var _root: Control
var _pieces: Array = []
var _bulbs: Array = []
var _status: Label
var _image: = 1
var _shadow: ShaderMaterial


func _ready() -> void :
	visible = false
	z_index = 85
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path: = preload("res://asset_path.gd").of(DIR + "clue_ui.json")
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_index = parsed


func is_open() -> bool:
	return visible


func _texture(name: String) -> Texture2D:
	if _tex.has(name):
		return _tex[name]
	var path: = preload("res://asset_path.gd").of(DIR + name)
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		t = ImageTexture.create_from_image(Image.load_from_file(path))
	_tex[name] = t
	return t


func _picture(parent: Control, name: String, at: Vector2) -> TextureRect:
	var r: = TextureRect.new()
	r.texture = _texture(name)
	if r.texture != null:
		r.size = r.texture.get_size()
	r.position = at
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _label(text: String, rect: Rect2, font: String, size: int, colour: Color, shadow: = false) -> Label:
	var l: = Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	var s: = LabelSettings.new()
	s.font = UiFont.get_font(font)
	s.font_size = size
	s.font_color = colour
	if shadow:
		s.shadow_color = Color(0, 0, 0)
		s.shadow_offset = Vector2(1, 1)
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _hotspot(parent: Control, rect: Rect2, tip: String, on_click: Callable) -> Control:
	var c: = Control.new()
	c.position = rect.position
	c.size = rect.size
	c.tooltip_text = tip
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())
	parent.add_child(c)
	return c


func _fresh(dimensions: Vector2) -> Control:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.size = dimensions
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	size = dimensions
	scale = Vector2(US.s, US.s)
	position = ((get_viewport_rect().size - dimensions * US.s) * 0.5).round()
	_pieces = []
	_bulbs = []
	_status = null
	return _root


func _close_button(parent: Control, at: Vector2) -> void :
	_picture(parent, "sprite_539.png", at)
	_hotspot(parent, Rect2(at, Vector2(26, 23)), "Close", close_window)



func on_clue(msg: Dictionary) -> void :
	var k: = String(msg.get("k", ""))
	match k:
		"text":
			_open_text(String(msg.get("text", "")))
		"map":
			_open_map(String(msg.get("row", "")))
		"puzzle":
			if kind != "puzzle" or not visible or _image != int(msg.get("image", 1)):
				_open_puzzle(int(msg.get("image", 1)))
			_show_board(msg.get("board", []), int(msg.get("solved", 0)) == 1)
		"reward":
			_open_reward(msg.get("items", []))
		"light":
			if kind != "light" or not visible:
				_open_light()
			_show_lights(int(msg.get("unlit", 0)), int(msg.get("solved", 0)) == 1)
		_:
			close_window()
			return
	kind = k
	visible = true


func _open_text(text: String) -> void :
	var root: = _fresh(SIZE)
	_picture(root, "scroll.png", Vector2.ZERO)
	var box: Array = _index.get("text", [126, 37, 266, 256])
	var area: = Rect2(float(box[0]) + 14, float(box[1]) + 10, float(box[2]) - 28, float(box[3]) - 20)
	var body: = _label(text.replace("<br>", """
"""), area, "q8", 20, SCROLL_INK)
	body.clip_text = false
	body.custom_minimum_size = area.size
	root.add_child(body)
	body.size = area.size
	_fit(body)
	_close_button(root, CLOSE_AT)



func _fit(l: Label) -> void :
	for size in [20, 18, 16]:
		l.label_settings.font_size = size
		var need: = l.label_settings.font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, l.size.x, size).y
		if need <= l.size.y:
			return


func _open_map(row: String) -> void :
	var root: = _fresh(SIZE)
	if _texture("map_%s.png" % row) == null:
		_open_text("The map is too faded to read.")
		return
	_picture(root, "map_%s.png" % row, Vector2.ZERO)
	var entry: Dictionary = (_index.get("maps", {}) as Dictionary).get(row, {})
	for l in entry.get("labels", []):
		var colour: = Color8((int(l[5]) >> 16) & 255, (int(l[5]) >> 8) & 255, int(l[5]) & 255)
		var label: = _label(String(l[0]), Rect2(float(l[1]) - 6, float(l[2]) - 3, float(l[3]) + 12, float(l[4]) + 6), "p11", 16, colour)
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = false
		root.add_child(label)
	_close_button(root, CLOSE_AT)




func _open_reward(items: Array) -> void :
	var root: = _fresh(SIZE)
	_picture(root, "reward.png", Vector2.ZERO)
	var entry: Dictionary = _index.get("reward", {"items": [240, 88, 112, 192], "close": [473, 13]})
	var box: = Rect2(float(entry["items"][0]), float(entry["items"][1]), float(entry["items"][2]), float(entry["items"][3]))
	var step: = ITEM.y + floorf((box.size.x - ITEM.x * 3.0) / 2.0)
	var col_x: = [0.0, floorf((box.size.x - ITEM.x) / 2.0), box.size.x - ITEM.x]
	for i in items.size():
		var id: = int(items[i][0])
		var count: = int(items[i][1])
		var at: = box.position + Vector2(col_x[i % 3], (i / 3) * step)
		var tex: Texture2D = main.items_ui.icon_for(id, count) if main != null and main.items_ui != null else null
		var shadow: = TextureRect.new()
		shadow.texture = tex
		shadow.position = at + Vector2(1, 1)
		shadow.size = ITEM
		shadow.material = _shadow_material()
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(shadow)
		var icon: = TextureRect.new()
		icon.texture = tex
		icon.position = at
		icon.size = ITEM
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(icon)
		if count > 1:
			var f: Array = main.items_ui.format_count(count) if main != null and main.items_ui != null else [str(count), Color(1, 1, 0)]
			var label: = _label(String(f[0]), Rect2(at + Vector2(0, -2), Vector2(ITEM.x + 8, 14)), "p11", 12, f[1], true)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			label.clip_text = false
			root.add_child(label)
	_close_button(root, Vector2(float(entry["close"][0]), float(entry["close"][1])))



func _shadow_material() -> ShaderMaterial:
	if _shadow == null:
		var sh: = Shader.new()
		sh.code = "shader_type canvas_item;\r\nuniform vec4 tint : source_color;\r\nvoid fragment() { COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a); }\r\n"



		_shadow = ShaderMaterial.new()
		_shadow.shader = sh
		_shadow.set_shader_parameter("tint", ITEM_SHADOW)
	return _shadow


func _open_puzzle(image: int) -> void :
	_image = image
	var frame: Dictionary = _index.get("puzzle_frame", {"size": [272, 271], "cols": [], "rows": []})
	var fsize: = Vector2(float(frame["size"][0]), float(frame["size"][1]))
	var root: = _fresh(fsize + Vector2(0, 26))
	var board: = ColorRect.new()
	board.color = BOARD
	board.position = Vector2(4, 4)
	board.size = fsize - Vector2(8, 8)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(board)
	var cols: Array = frame["cols"]
	var rows: Array = frame["rows"]
	for slot in 25:
		var cx: = (float(cols[slot % 5][0]) + float(cols[slot % 5][1]) + 1.0) * 0.5
		var cy: = (float(rows[slot / 5][0]) + float(rows[slot / 5][1]) + 1.0) * 0.5
		var piece: = TextureRect.new()
		piece.size = PIECE
		piece.position = Vector2(cx, cy) - PIECE * 0.5
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(piece)
		_pieces.append(piece)
	_picture(root, "puzzle_frame.png", Vector2.ZERO)
	for slot in 25:
		var at: = Vector2(float(cols[slot % 5][0]), float(rows[slot / 5][0]))
		var wide: = Vector2(float(cols[slot % 5][1]) - at.x + 1.0, float(rows[slot / 5][1]) - at.y + 1.0)
		_hotspot(root, Rect2(at, wide), "", func(): main.net.send_line("cluepuzzle %d" % slot))
	_status = _label("", Rect2(0, fsize.y + 2, fsize.x - 30, 22), "p12", 16, WHITE, true)
	root.add_child(_status)
	_close_button(root, Vector2(fsize.x - 28, fsize.y + 2))


func _show_board(board: Array, solved: bool) -> void :
	for slot in mini(board.size(), _pieces.size()):
		var piece: = int(board[slot])
		(_pieces[slot] as TextureRect).texture = _texture("puzzle_%d_%d.png" % [_image, piece]) if piece >= 0 else null
	if _status != null:
		_status.text = "Well done, hand this back!" if solved else ""


func _open_light() -> void :
	var root: = _fresh(LIGHT_SIZE)
	OsrsWindow.frame(root, LIGHT_SIZE, "Light box", close_window, LIGHT_SIZE.y - 6)
	var grid: = Vector2(LIGHT_SIZE.x * 0.5 - BULB.x * 2.5, 44)
	var dark: = ColorRect.new()
	dark.color = Color(0, 0, 0)
	dark.position = grid - Vector2(6, 6)
	dark.size = Vector2(BULB.x * 5 + 12, BULB.y * 5 + 12)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dark)
	for i in 25:
		_bulbs.append(_picture(root, "light_unlit.png", grid + Vector2((i % 5) * BULB.x, (i / 5) * BULB.y)))
	var left: = (LIGHT_SIZE.x - 312.0) * 0.5
	for i in 8:
		var at: = Vector2(left + SWITCH_X[i % 4], 216 + (i / 4) * 35)
		var b: = Button.new()
		b.position = at
		b.size = SWITCH
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = "Press Button %s" % char(65 + i)
		for state in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, OsrsWindow.button_style("grey"))
		var n: = i + 1
		b.pressed.connect( func(): main.net.send_line("cluelight %d" % n))
		root.add_child(b)
		var letter: = _label(char(65 + i), Rect2(at, SWITCH), "b12", 16, ORANGE, true)
		b.mouse_entered.connect( func(): letter.label_settings.font_color = WHITE)
		b.mouse_exited.connect( func(): letter.label_settings.font_color = ORANGE)
		root.add_child(letter)
	_status = null


func _show_lights(unlit: int, _solved: bool) -> void :
	for i in mini(25, _bulbs.size()):
		(_bulbs[i] as TextureRect).texture = _texture("light_unlit.png" if (unlit >> i) & 1 == 1 else "light_lit.png")


func close_window() -> void :
	if visible and (kind == "puzzle" or kind == "light"):
		main.net.send_line("clueclose")
	visible = false


func _unhandled_key_input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_window()

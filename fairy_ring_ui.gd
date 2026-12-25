extends Control






const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const DIR: = "res://assets/ui/fairy_ring/"
const SIZE: = Vector2(512, 334)
const LETTERS: = [["A", "D", "C", "B"], ["I", "L", "K", "J"], ["P", "S", "R", "Q"]]
const WHEEL_X: = [88.0, 258.0, 425.0]
const WHEEL_Y: = 168.0
const SLOTS: = [Vector2(0, 46), Vector2(-44, -9), Vector2(0, -48), Vector2(44, -9)]
const MUSHROOMS: = [["a", "b", "c", "d"], ["i", "j", "k", "l"], ["p", "q", "r", "s"]]
const SCROLL_INK: = Color8(64, 16, 0)
const ORANGE: = Color8(255, 152, 31)
const GREEN: = Color8(0, 255, 0)
const WHITE: = Color8(255, 255, 255)
const ROW_W: = 147.0
const LOG_W: = 163.0

var main
var turns: = [0, 0, 0]
var rings: Array = []
var filter: = ""
var _tex: = {}
var _caps: Array = []
var _destination: Label
var _page: Control
var _list: VBoxContainer
var _title_filter: Label
var _before_page: = ""
var _built: = false


func _ready() -> void :
	visible = false
	z_index = 85
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP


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



func _picture(parent: Control, name: String, cx: float, cy: float) -> TextureRect:
	var r: = TextureRect.new()
	r.texture = _texture(name)
	if r.texture != null:
		r.size = r.texture.get_size()
		r.position = Vector2(cx, cy) - r.size * 0.5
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


func _hotspot(rect: Rect2, tip: String, on_click: Callable) -> Control:
	var c: = Control.new()
	c.position = rect.position
	c.size = rect.size
	c.tooltip_text = tip
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())
	add_child(c)
	return c


func _build() -> void :
	_built = true
	size = SIZE
	var dim: = ColorRect.new()
	dim.color = Color(0.25, 0.25, 0.25, 0.8)
	dim.size = SIZE
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_picture(self, "scroll_title.png", 258, 50)
	add_child(_label("Choose a combination", Rect2(178, 27, 160, 45), "q8", 20, SCROLL_INK))
	for d in 3:
		_picture(self, "wheel_base.png", WHEEL_X[d], WHEEL_Y - 10)
		var caps: = [null, null, null, null]
		for slot in [2, 1, 3, 0]:
			caps[slot] = _picture(self, "mushroom_a.png", WHEEL_X[d] + SLOTS[slot].x, WHEEL_Y + SLOTS[slot].y)
		_caps.append(caps)
	_picture(self, "bar.png", 258, 173)
	for d in 3:
		var x0: float = [8.0, 178.0, 346.0][d]
		_hotspot(Rect2(x0, 82, 80, 160), "Rotate counter-clockwise", func(): _turn(d, -1))
		_hotspot(Rect2(x0 + 80, 82, 80, 160), "Rotate clockwise", func(): _turn(d, 1))
	_picture(self, "scroll_confirm.png", 258, 281)
	_destination = _label("", Rect2(180, 257, 156, 48), "q8", 20, SCROLL_INK)
	add_child(_destination)
	_hotspot(Rect2(172, 254, 169, 53), "Confirm", _confirm)
	var close: = TextureRect.new()
	close.texture = _texture("sprite_539.png")
	close.position = Vector2(476, 10)
	close.size = Vector2(26, 23)
	close.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(close)
	_hotspot(Rect2(476, 10, 26, 23), "Close", close_window)
	_build_log()


func code() -> String:
	return "%s%s%s" % [LETTERS[0][turns[0]], LETTERS[1][turns[1]], LETTERS[2][turns[2]]]


func _ring(c: String) -> Array:
	for r in rings:
		if r[0] == c:
			return r
	return []


func _turn(dial: int, by: int) -> void :
	turns[dial] = posmod(int(turns[dial]) + by, 4)
	_refresh()



func _confirm() -> void :
	main.net.send_line("fairygo " + code())
	close_window()


func _refresh() -> void :
	for d in 3:
		for slot in 4:
			(_caps[d][slot] as TextureRect).texture = _texture("mushroom_%s.png" % MUSHROOMS[d][posmod(slot - int(turns[d]), 4)])
	var ring: = _ring(code())
	_destination.text = String(ring[2]) if not ring.is_empty() else "Invalid location"
	_fit_destination()
	_fill_log()



func _fit_destination() -> void :
	var s: = _destination.label_settings
	s.font = UiFont.get_font("q8")
	s.font_size = 20
	if s.font.get_multiline_string_size(_destination.text, HORIZONTAL_ALIGNMENT_CENTER, _destination.size.x, s.font_size).y > _destination.size.y:
		s.font = UiFont.get_font("p12")
		s.font_size = 16


func _place() -> void :
	scale = Vector2(US.s, US.s)
	position = ((get_viewport_rect().size - SIZE * US.s) * 0.5).round()



func on_fairy(msg: Dictionary) -> void :
	if not msg.has("show"):
		return
	if not _built:
		_build()
	rings = msg.get("list", [])
	var last: = String(msg.get("last", ""))
	if last.length() == 3:
		for d in 3:
			var at: = (LETTERS[d] as Array).find(last.substr(d, 1))
			turns[d] = maxi(at, 0)
	filter = ""
	_place()
	visible = true
	_refresh()
	if main.current_page != "fairylog":
		_before_page = main.current_page
		main.show_page("fairylog")


func close_window() -> void :
	visible = false
	if main.current_page == "fairylog":
		main.show_page(_before_page)


func _unhandled_key_input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_window()




func _build_log() -> void :
	_page = main.side._new_page("fairylog")
	_page.add_child(_label("Travel log", Rect2(0, 0, 190, 40), "q8", 20, ORANGE, true))
	_title_filter = _label("", Rect2(36, 26, 120, 14), "p11", 12, WHITE, true)
	_page.add_child(_title_filter)
	var search: = TextureRect.new()
	search.texture = _texture("sprite_1043.png")
	search.position = Vector2(6, 9)
	search.tooltip_text = "Search"
	search.mouse_filter = Control.MOUSE_FILTER_STOP
	search.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	search.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			main.chat.search("Filter fairy rings", func(t: String):
				filter = t.strip_edges().to_lower()
				_fill_log(), func(_t: String): main.chat.stop_typing()))
	_page.add_child(search)
	var scroll: = ScrollContainer.new()
	scroll.position = Vector2(6, 42)
	scroll.size = Vector2(172, 215)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(LOG_W, 0)
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)


func _matches(r: Array) -> bool:
	return filter == "" or filter in String(r[0]).to_lower() or filter in String(r[1]).to_lower() or filter in String(r[2]).to_lower()


func _fill_log() -> void :
	if _list == null:
		return
	for c in _list.get_children():
		c.queue_free()
	_title_filter.text = "" if filter == "" else "Filter: " + filter
	var current: = code()
	var shown: = 0
	for r in rings:
		if not _matches(r):
			continue
		shown += 1
		var row: = VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.tooltip_text = "Use code"
		var colour: = GREEN if String(r[0]) == current else ORANGE
		var spaced: = " ".join(String(r[0]).split(""))
		var head: = _label(spaced, Rect2(), "p12", 16, colour, true)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.custom_minimum_size = Vector2(ROW_W, 16)
		head.clip_text = false
		var line: = _label(String(r[1]), Rect2(), "p12", 16, colour, true)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		line.custom_minimum_size = Vector2(ROW_W, 0)
		line.clip_text = false
		row.add_child(head)
		row.add_child(line)
		var code_text: = String(r[0])
		row.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_set_code(code_text))
		_list.add_child(row)
	if shown == 0:
		var none: = _label("No fairy rings match.", Rect2(), "p12", 16, WHITE, true)
		none.custom_minimum_size = Vector2(ROW_W, 16)
		_list.add_child(none)


func _set_code(c: String) -> void :
	for d in 3:
		turns[d] = maxi((LETTERS[d] as Array).find(c.substr(d, 1)), 0)
	_refresh()

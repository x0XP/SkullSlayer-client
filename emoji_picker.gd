extends Control





const Emojis: = preload("res://emojis.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const BODY: = Color("5d5447")
const TITLE_H: = 18.0
const ROW_H: = 18.0
const ICON: = 16.0
const MAX_ROWS: = 11
const TEXT_X: = 25.0

signal shown_changed(on: bool)

var input: LineEdit
var names: Array = []
var selected: = 0
var top: = 0
var _rows: = 1
var _names_w: = 0.0
var _part: = ""
var _start: = -1
var _closed_at: = -1
var _word: RegEx


func _init(line: LineEdit) -> void :
	input = line
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_word = RegEx.create_from_string("(?:^|\\s)(:[A-Za-z0-9_+\\-]*[A-Za-z0-9][A-Za-z0-9_+\\-]*)$")



func refresh(on: bool, home: Vector2, max_w: float) -> void :
	var m: = _word.search(input.text.left(input.caret_column)) if on else null
	var part: = m.get_string(1) if m != null else ""
	var start: = m.get_start(1) if m != null else -1
	if start != _closed_at:
		_closed_at = -1
	if part == "" or _closed_at >= 0 or Emojis.CODES.has(part):
		_part = ""
		_show(false)
		return
	if part != _part or start != _start:
		_part = part
		_start = start
		var room: = input.max_length - (input.text.length() - part.length())
		names = Emojis.matches(part.substr(1)).filter( func(n): return input.max_length <= 0 or n.length() <= room)
		selected = 0
		top = 0
		_names_w = 0.0
		queue_redraw()
	if names.is_empty():
		_show(false)
		return
	var above: = (get_parent() as Control).global_position.y / US.s + home.y
	var rows: = clampi(int((above - TITLE_H - 4.0) / ROW_H), 1, mini(MAX_ROWS, names.size()))
	if rows != _rows:
		_rows = rows
		_scroll_to(selected)
		queue_redraw()
	var font: = UiFont.get_font("b12")
	_names_w = maxf(_names_w, _width(font, _title()) + 8.0)
	for n in names.slice(top, top + _rows):
		_names_w = maxf(_names_w, _width(font, n) + TEXT_X + 6.0)
	size = Vector2(ceilf(minf(_names_w, max_w)), TITLE_H + ROW_H * _rows + 4.0)
	position = (home - Vector2(0, size.y)).floor()
	_show(true)



func dismiss() -> void :
	var m: = _word.search(input.text.left(input.caret_column))
	_closed_at = m.get_start(1) if m != null else -1
	_part = ""
	_show(false)



func key(ev: InputEventKey) -> bool:
	if not visible or not ev.pressed or ev.ctrl_pressed or ev.alt_pressed:
		return false
	match ev.keycode:
		KEY_UP, KEY_DOWN:
			_select(posmod(selected + (-1 if ev.keycode == KEY_UP else 1), names.size()))
		KEY_TAB, KEY_ENTER, KEY_KP_ENTER:
			if not ev.echo:
				pick(selected)
		KEY_ESCAPE:
			dismiss()
		_:
			return false
	return true


func pick(i: int) -> void :
	if i < 0 or i >= names.size():
		return
	var after: = input.text.substr(_start + _part.length())
	var line: = input.text.left(_start) + str(names[i])
	if not after.begins_with(" ") and (input.max_length <= 0 or line.length() + after.length() < input.max_length):
		line += " "
	input.text = line + after
	input.caret_column = line.length()
	_part = ""
	_show(false)


func _show(on: bool) -> void :
	if visible != on:
		visible = on
		shown_changed.emit(on)


func _select(i: int) -> void :
	selected = i
	_scroll_to(i)
	queue_redraw()



func _scroll_to(i: int) -> void :
	top = clampi(clampi(top, i - _rows + 1, i), 0, maxi(0, names.size() - _rows))


func _title() -> String:
	return "Emoji matching %s" % _part


func _row_at(y: float) -> int:
	var r: = floori((y - TITLE_H - 1.0) / ROW_H)
	return top + r if r >= 0 and r < _rows else -1


func _gui_input(ev: InputEvent) -> void :
	if ev is InputEventMouseMotion:
		var over: = _row_at(ev.position.y)
		if over >= 0 and over != selected:
			_select(over)
	elif ev is InputEventMouseButton and ev.pressed:
		match ev.button_index:
			MOUSE_BUTTON_LEFT:
				pick(_row_at(ev.position.y))
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				top = clampi(top + (-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1), 0, maxi(0, names.size() - _rows))
				selected = clampi(selected, top, top + _rows - 1)
				queue_redraw()
	accept_event()


func _width(font: Font, text: String) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x



func _fit(font: Font, text: String, w: float) -> String:
	if _width(font, text) <= w:
		return text
	var cut: = text
	while cut.length() > 1 and _width(font, cut + "...") > w:
		cut = cut.left(-1)
	return cut + "..."


func _draw() -> void :
	var font: = UiFont.get_font("b12")
	var look: Array = preload("res://polished_ui.gd").menu_colours(BODY)
	draw_rect(Rect2(Vector2.ZERO, size), look[0])
	draw_rect(Rect2(1, 1, size.x - 2, TITLE_H - 2), look[1])
	draw_rect(Rect2(1.5, TITLE_H + 0.5, size.x - 3, size.y - TITLE_H - 2), Color.BLACK, false, 1.0)
	draw_string(font, Vector2(3, 14), _fit(font, _title(), size.x - 6.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BODY)
	for r in _rows:
		var i: = top + r
		if i >= names.size():
			break
		var y: = TITLE_H + 1.0 + ROW_H * r
		if i == selected:
			draw_rect(Rect2(2, y, size.x - 4, ROW_H), Color(0, 0, 0, 0.35))
		var tex: = Emojis.texture(Emojis.key_for(str(names[i])))
		if tex != null:
			var s: = tex.get_size()
			s *= ICON / maxf(s.x, s.y)
			draw_texture_rect(tex, Rect2((Vector2(5, y + 1) + (Vector2(ICON, ICON) - s) * 0.5).floor(), s), false)
		var text: = _fit(font, str(names[i]), size.x - TEXT_X - 5.0)
		draw_string(font, Vector2(TEXT_X + 1, y + 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
		draw_string(font, Vector2(TEXT_X, y + 14), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 0) if i == selected else Color.WHITE)

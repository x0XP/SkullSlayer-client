extends Control




const Remember: = preload("res://remember.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const BOX_H: = 142.0
const INK: = Color(0.29, 0.2, 0.1)
const NAME: = Color(0.5, 0.0, 0.0)
const HOVER: = Color(1.0, 1.0, 1.0)
const SLOT: = Vector2(64, 64)
const QTYS: = [[1, "1"], [5, "5"], [10, "10"], [-1, "X"], [0, "All"]]

var root: Control
var count: = 0
var qty: int = Remember.value("make_qty", 1)
var x_amount: int = Remember.value("make_x", 14)
var _tex: Texture2D
var items_shown: Array = []
var _on_make: = Callable()
var _qty_buttons: Array = []
var _prompt: LineEdit


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE



func open(chat: Control, title: String, items: Array, icon: Callable, on_make: Callable) -> void :
	qty = Remember.value("make_qty", qty)
	x_amount = Remember.value("make_x", x_amount)
	close()
	_on_make = on_make
	items_shown = items
	count = mini(items.size(), 9)
	var box_w: float = float(chat.get("box_w"))
	size = Vector2(box_w * US.s, BOX_H * US.s)
	position = preload("res://window_fit.gd").clear(Rect2(chat.position, size), get_viewport_rect().size)
	root = Control.new()
	root.scale = Vector2(US.s, US.s)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var bg: = NinePatchRect.new()
	bg.texture = _sprite()
	for side in ["left", "right", "top", "bottom"]:
		bg.set("patch_margin_" + side, 9)
	bg.size = Vector2(box_w, BOX_H)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bg)
	var head: = _label(title, INK, "b12")
	head.position = Vector2(14, 9)
	root.add_child(head)
	_build_quantities(box_w)
	var gap: = 40.0
	var left: = (box_w - count * SLOT.x - (count - 1) * gap) / 2.0
	for i in count:
		_build_slot(i, Vector2(left + i * (SLOT.x + gap), 46), items[i], icon)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func is_open() -> bool:
	return visible


func close() -> void :
	_on_make = Callable()
	_qty_buttons.clear()
	_prompt = null
	if root != null:
		root.queue_free()
		root = null
	visible = false


func _build_quantities(box_w: float) -> void :
	var x: = box_w - 16.0
	for k in range(QTYS.size() - 1, -1, -1):
		var q: int = QTYS[k][0]
		var w: = 34.0 if String(QTYS[k][1]).length() > 1 else 26.0
		x -= w
		var b: = Panel.new()
		b.position = Vector2(x, 7)
		b.size = Vector2(w, 22)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var l: = _label(String(QTYS[k][1]), INK, "p12")
		l.size = b.size
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		b.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_pick_quantity(q))
		root.add_child(b)
		_qty_buttons.append([b, l, q])
		x -= 4.0
	_show_quantity()


func _build_slot(i: int, at: Vector2, item: Array, icon: Callable) -> void :
	var name: = String(item[1])
	var slot: = Panel.new()
	slot.position = at
	slot.size = SLOT
	slot.add_theme_stylebox_override("panel", _box(Color(0.0, 0.0, 0.0, 0.12), Color(0.36, 0.27, 0.16), 1))
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.add_child(slot)
	var tex: Texture2D = icon.call(int(item[0])) if icon.is_valid() else null
	if tex != null:
		var t: = TextureRect.new()
		t.texture = tex
		t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		t.size = SLOT
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(t)
	var key: = _label(str(i + 1), INK, "p11")
	key.position = Vector2(4, 1)
	slot.add_child(key)
	var l: = _label("", NAME, "p11")
	l.position = Vector2(at.x - 19, at.y + SLOT.y + 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.ellipsis_char = "."
	l.text = name
	l.size = Vector2(SLOT.x + 38, 14)
	slot.tooltip_text = name
	root.add_child(l)
	slot.mouse_entered.connect( func():
		slot.add_theme_stylebox_override("panel", _box(Color(1.0, 1.0, 1.0, 0.18), Color(1.0, 1.0, 1.0), 1))
		l.add_theme_color_override("font_color", HOVER))
	slot.mouse_exited.connect( func():
		slot.add_theme_stylebox_override("panel", _box(Color(0.0, 0.0, 0.0, 0.12), Color(0.36, 0.27, 0.16), 1))
		l.add_theme_color_override("font_color", NAME))
	slot.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_make(i))


func _pick_quantity(q: int) -> void :
	if q == -1:
		_ask_amount()
		return
	qty = q
	Remember.keep("make_qty", q)
	_show_quantity()


func _show_quantity() -> void :
	for b in _qty_buttons:
		var on: bool = int(b[2]) == qty or (int(b[2]) == -1 and qty not in [0, 1, 5, 10])
		(b[0] as Panel).add_theme_stylebox_override("panel", _box(Color(0.42, 0.33, 0.2) if on else Color(0.0, 0.0, 0.0, 0.1), 
			Color(1.0, 1.0, 1.0) if on else Color(0.36, 0.27, 0.16), 1))
		(b[1] as Label).add_theme_color_override("font_color", HOVER if on else INK)
		if int(b[2]) == -1:
			(b[1] as Label).text = "X" if not on else str(qty)



func _ask_amount() -> void :
	if _prompt != null:
		return
	_prompt = LineEdit.new()
	_prompt.position = Vector2(float((_qty_buttons[0][0] as Panel).position.x) - 70, 32)
	_prompt.size = Vector2(110, 24)
	_prompt.placeholder_text = "Enter amount:"
	_prompt.text = str(x_amount)
	_prompt.select_all_on_focus = true
	_prompt.add_theme_font_override("font", UiFont.get_font("p12"))
	_prompt.add_theme_font_size_override("font_size", 16)
	root.add_child(_prompt)
	_prompt.text_submitted.connect( func(t):
		var n: int = preload("res://trade_ui.gd")._amount(t)
		if n > 0:
			x_amount = n
			qty = n
			Remember.keep("make_x", n)
			Remember.keep("make_qty", n)
		_prompt.queue_free()
		_prompt = null
		_show_quantity())
	_prompt.grab_focus()


func _make(i: int) -> void :
	var cb: = _on_make
	var q: = qty
	close()
	if cb.is_valid():
		cb.call(i, q)


func _input(event: InputEvent) -> void :
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if k == KEY_ESCAPE:
		if _prompt != null:
			_prompt.queue_free()
			_prompt = null
		else:
			close()
		get_viewport().set_input_as_handled()
	elif _prompt == null and k >= KEY_1 and k <= KEY_9 and k - KEY_1 < count:
		get_viewport().set_input_as_handled()
		_make(k - KEY_1)


func _label(text: String, colour: Color, font: String) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFont.get_font(font))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _box(fill: Color, edge: Color, w: int) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(w)
	return s


func _sprite() -> Texture2D:
	if _tex == null:
		var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/chat_background.png")
		if FileAccess.file_exists(path):
			_tex = ImageTexture.create_from_image(Image.load_from_file(path))
	return _tex

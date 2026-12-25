extends Control



signal chosen(index: int)
signal closed

const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const BLUE: = Color(0.0, 0.0, 0.5)
const HOVER: = Color(1.0, 1.0, 1.0)
const BOX_H: = 142.0

var root: Control
var rows: Array = []
var count: = 0
var _tex: Texture2D
var _on_pick: = Callable()


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE



func open(chat: Control, title: String, options: Array, on_pick: = Callable()) -> void :
	close(false)
	_on_pick = on_pick
	count = options.size()
	var vp: = get_viewport().get_visible_rect().size
	var box_w: float = float(chat.get("box_w"))
	position = chat.position
	size = Vector2(box_w * US.s, BOX_H * US.s)
	root = Control.new()
	root.scale = Vector2(US.s, US.s)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var bg: = NinePatchRect.new()
	bg.texture = _sprite("chat_background")
	for side in ["left", "right", "top", "bottom"]:
		bg.set("patch_margin_" + side, 9)
	bg.size = Vector2(box_w, BOX_H)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bg)
	var head: = _label(title, BLUE)
	head.position = Vector2(0, 8)
	head.size = Vector2(box_w, 20)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(head)
	var line: = ColorRect.new()
	line.color = Color(0.2, 0.15, 0.1, 0.6)
	line.position = Vector2(18, 29)
	line.size = Vector2(box_w - 36, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(line)
	rows.clear()
	var step: = minf(22.0, (BOX_H - 44.0) / maxf(float(count), 1.0))
	for i in count:
		var l: = _label("%d. %s" % [i + 1, options[i]], BLUE)
		l.position = Vector2(0, 36 + i * step)
		l.size = Vector2(box_w, step)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx: = i
		l.mouse_entered.connect( func(): l.add_theme_color_override("font_color", HOVER))
		l.mouse_exited.connect( func(): l.add_theme_color_override("font_color", BLUE))
		l.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_pick(idx))
		root.add_child(l)
		rows.append(l)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func is_open() -> bool:
	return visible


func close(notify: = true) -> void :
	_on_pick = Callable()
	if root != null:
		root.queue_free()
		root = null
	rows.clear()
	var was: = visible
	visible = false
	if was and notify:
		closed.emit()


func _pick(i: int) -> void :
	var cb: = _on_pick
	close()
	if cb.is_valid():
		cb.call(i)
	else:
		chosen.emit(i)


func _input(event: InputEvent) -> void :
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if k == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif k >= KEY_1 and k <= KEY_9 and k - KEY_1 < count:
		var i: = k - KEY_1
		get_viewport().set_input_as_handled()
		_pick(i)


func _label(text: String, colour: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFont.get_font("p12"))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _sprite(name: String) -> Texture2D:
	if _tex != null and name == "chat_background":
		return _tex
	var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name)
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		t = ImageTexture.create_from_image(Image.load_from_file(path))
	if name == "chat_background":
		_tex = t
	return t

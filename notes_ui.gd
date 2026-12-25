extends ColorRect





const Mods: = preload("res://mods.gd")
const Win: = preload("res://osrs_window.gd")
const BankStyle: = preload("res://bank_style.gd")
const UiFont: = preload("res://ui_font.gd")
const MOD: = "mod_notes"
const W: = 242.0
const LIMIT: = 4000
const SAVE_DELAY: = 0.8
const BACK: = Color("282828")
const DARK: = Color("1e1e1e")
const LINE: = Color("3c3c3c")
const DIM: = Color("7c7c7c")
const ACCENT: = Color("dc8a00")
const WHITE: = Color(1, 1, 1)

var main
var _title: Label
var _edit: TextEdit
var _count: Label
var _timer: Timer
var _dirty: = false
var _loaded: = false
var _asked: = false
var _built: = false


func _ready() -> void :
	color = BACK
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_title = _label("Notes", Rect2(10, 6, W - 20, 20), WHITE, "b12")
	add_child(_title)
	var line: = ColorRect.new()
	line.color = LINE
	line.position = Vector2(8, 30)
	line.size = Vector2(W - 16, 1)
	add_child(line)
	_edit = TextEdit.new()
	_edit.placeholder_text = "Write your notes here."
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.add_theme_font_override("font", UiFont.get_font("p12"))
	_edit.add_theme_font_size_override("font_size", 16)
	_edit.add_theme_color_override("font_color", WHITE)
	_edit.add_theme_color_override("font_placeholder_color", DIM)
	_edit.add_theme_color_override("caret_color", WHITE)
	_edit.add_theme_color_override("selection_color", Color(ACCENT, 0.45))
	for state in [["normal", LINE], ["focus", ACCENT], ["read_only", LINE]]:
		var sb: StyleBoxFlat = BankStyle.box(DARK, state[1], 0).duplicate()
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		sb.content_margin_top = 3
		_edit.add_theme_stylebox_override(state[0], sb)
	_edit.text_changed.connect(_on_typed)
	_edit.focus_entered.connect( func(): set_process(true))
	_edit.focus_exited.connect(save)
	_edit.editable = false
	add_child(_edit)
	_count = _label("", Rect2(8, 0, W - 16, 16), DIM, "p11")
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_count)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = SAVE_DELAY
	_timer.timeout.connect(save)
	add_child(_timer)
	visibility_changed.connect( func():
		if not is_visible_in_tree():
			save())
	_built = true
	set_process(false)
	place(position, size.y)
	_update_count()


func place(at: Vector2, h: float) -> void :
	position = at
	size = Vector2(W, h)
	if _built:
		_edit.position = Vector2(8, 38)
		_edit.size = Vector2(W - 16, maxf(40.0, h - 38.0 - 26.0))
		_count.position = Vector2(8, h - 22.0)



func on_shown() -> void :
	if not _asked and main != null and main.net != null:
		_asked = true
		main.net.send_line("notesget")



func on_notes(msg: Dictionary) -> void :
	if _dirty:
		return
	_loaded = true
	_edit.text = str(msg.get("text", ""))
	_edit.editable = true
	_update_count()


func on_logout() -> void :
	_asked = false
	_loaded = false
	_dirty = false
	if _built:
		_edit.text = ""
		_edit.editable = false
		_update_count()



func _process(_d: float) -> void :
	if not _edit.has_focus():
		set_process(false)
		return
	var clicked: = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not _edit.is_visible_in_tree() or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED\
	or (clicked and not _edit.get_global_rect().has_point(get_viewport().get_mouse_position())):
		_edit.release_focus()
		set_process(false)


func _on_typed() -> void :
	if _edit.text.length() > LIMIT:
		var line: = _edit.get_caret_line()
		var col: = _edit.get_caret_column()
		_edit.text = _edit.text.left(LIMIT)
		_edit.set_caret_line(line)
		_edit.set_caret_column(col)
	_dirty = true
	_update_count()
	_timer.start()


func _update_count() -> void :
	if _count != null:
		_count.text = "%d / %d" % [_edit.text.length(), LIMIT]



func save() -> void :
	if not _dirty or not _loaded or main == null or main.net == null:
		return
	_dirty = false
	_timer.stop()
	main.net.send_line("notesput " + JSON.stringify(_edit.text))


func _label(text: String, rect: Rect2, colour: Color, font: String) -> Label:
	var l: = Win.label(text, rect, colour, font, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.ellipsis_char = "."
	l.clip_text = true
	l.size = rect.size
	l.set_deferred("size", rect.size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

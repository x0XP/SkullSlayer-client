extends Control







signal command(line: String)
signal open_requested(what: String)

const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Bundle: = preload("res://asset_bundle.gd")
const US: = preload("res://ui_scale.gd")
const W: = 400.0
const PAD: = 16.0
const PIC: = 80.0
const TOP: = 42.0
const FOOT: = 40.0
const LINE: = 17.0
const TEXT_X: = 108.0

var blocked: = Callable()
var _queue: Array = []
var _id: = ""
var _open: = ""


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP


func on_tip(msg: Dictionary) -> void :
	var id: = str(msg.get("id", ""))
	if id == "" or id == _id:
		return
	for q in _queue:
		if str(q.get("id", "")) == id:
			return
	_queue.append(msg)


func is_open() -> bool:
	return visible


func _process(_delta: float) -> void :
	if visible:
		_keep_place()
	elif not _queue.is_empty() and not (blocked.is_valid() and blocked.call()):
		_show(_queue.pop_front())



func _show(m: Dictionary) -> void :
	for c in get_children():
		c.free()
	_id = str(m.get("id", ""))
	_open = str(m.get("open", ""))
	var text: = str(m.get("text", ""))
	var room: = W - TEXT_X - PAD - 2.0
	var words: = Win.label("", Rect2(TEXT_X, TOP - 2.0, room, 20.0), Color(1, 1, 1), "p12")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(room, 0)
	words.text = text
	words.size = Vector2(room, 20.0)
	var text_h: = maxf(16.0, words.get_minimum_size().y)
	words.size = Vector2(room, text_h)
	var body: = maxf(TOP + PIC, TOP - 2.0 + text_h) + 12.0
	size = Vector2(W, body + FOOT)
	Polished.frame(self, size, str(m.get("head", "")), func(): _answer("later"), body)
	var tex: = _icon(int(m.get("obj", -1)))
	if tex != null:
		var well: = Panel.new()
		well.position = Vector2(PAD, TOP)
		well.size = Vector2(PIC, PIC)
		well.add_theme_stylebox_override("panel", Polished.box(false, true))
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(well)
		var pic: = TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size = Vector2(tex.get_width(), tex.get_height()) * 2.0
		pic.position = Vector2(PAD, TOP) + (Vector2(PIC, PIC) - pic.size) * 0.5
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
	add_child(words)
	var go: = _button(str(m.get("button", "OK")), Rect2(PAD, body + 7.0, 190.0, 26.0), "go")
	add_child(go)
	var later_text: = str(m.get("later", "Later"))
	var lw: = 150.0
	var later: = _button(later_text, Rect2(W - PAD - lw, body + 7.0, lw, 26.0), "later")
	add_child(later)
	_keep_place()
	visible = true


func _button(text: String, rect: Rect2, how: String) -> Button:
	var b: = Button.new()
	Polished.button(b)
	b.text = text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect( func(): _answer(how))
	return b


func _icon(id: int) -> Texture2D:
	if id < 0:
		return null
	var img: Image = Bundle.image("res://assets/ui/items/%d.png" % id)
	return ImageTexture.create_from_image(img) if img != null else null



func _keep_place() -> void :
	var vp: = get_viewport_rect().size
	var s: = minf(US.s, (vp.x - 16.0) / size.x)
	scale = Vector2(s, s)
	position = Vector2(roundf((vp.x - size.x * s) * 0.5), 8.0)


func _answer(how: String) -> void :
	if not visible:
		return
	visible = false
	command.emit("tip %s %s" % [_id, how])
	if how == "go" and _open != "":
		open_requested.emit(_open)
	_id = ""

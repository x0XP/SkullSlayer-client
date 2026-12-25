extends Control




const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Binds: = preload("res://binds.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(300, 92)
const TOP: = 120.0

signal answered(id: int, yes: bool)

var _queue: Array = []
var _line: Label
var _time: Label

func _ready() -> void :
	visible = false
	size = SIZE
	z_index = 70
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back: = Panel.new()
	back.size = SIZE
	back.add_theme_stylebox_override("panel", Polished.box(false, false, true))
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var icon: = TextureRect.new()
	icon.texture = Win.sprite("side_icons_8")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.position = Vector2(10, 10)
	icon.size = Vector2(36, 36)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	_line = Win.label("", Rect2(50, 9, SIZE.x - 60, 20), Polished.GOLD, "b12")
	_line.clip_text = true
	_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_line)
	_time = Win.label("", Rect2(50, 29, SIZE.x - 60, 20), Color.WHITE, "p12")
	add_child(_time)
	_button("Accept", 12.0, "yes", true)
	_button("Decline", SIZE.x * 0.5 + 4.0, "no", false)

func _button(text: String, x: float, key: String, yes: bool) -> void :
	var b: = Button.new()
	Polished.button(b)
	var bound: = String(Binds.key_name(key))
	b.text = "%s (%s)" % [text, bound] if bound != "" else text
	b.clip_text = true
	b.position = Vector2(x, 54)
	b.size = Vector2(SIZE.x * 0.5 - 16.0, 28)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(answer.bind(yes))
	add_child(b)

func ask(m: Dictionary) -> void :
	_queue.append({"id": int(m.get("id", 0)), "name": str(m.get("name", "")), 
		"until": Time.get_ticks_msec() + int(float(m.get("secs", 30)) * 1000.0)})
	_show()


func drop(id: int) -> void :
	_queue = _queue.filter( func(r): return r.id != id)
	_show()

func asking() -> bool:
	return visible

func answer(yes: bool) -> void :
	if _queue.is_empty():
		return
	var r: Dictionary = _queue.pop_front()
	answered.emit(r.id, yes)
	_show()

func _show() -> void :
	visible = not _queue.is_empty()
	if visible:
		_line.text = "%s wants to join" % _queue[0].name

func _process(_delta: float) -> void :
	if not visible:
		return
	var left: = maxi(0, int(ceil((_queue[0].until - Time.get_ticks_msec()) / 1000.0)))
	_time.text = "your instance. %d s" % left
	var k: = US.overlay()
	scale = Vector2(k, k)
	var vp: = get_viewport_rect().size
	position = Vector2((vp.x - SIZE.x * k) * 0.5, TOP * k).round()

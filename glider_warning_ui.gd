extends Control




const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(400, 224)
const SKULL: = 64.0
const TEXT: = "The glider is riskable in the Wilderness and can be lost. Be careful where you choose to fly!"

var main
var _panel: Control
var _tick: TextureButton
var _ok: Button
var _read: = false


func _ready() -> void :
	visible = false
	z_index = 100
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel = Control.new()
	_panel.size = SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	Polished.frame(_panel, SIZE, "Glider", func(): pass, SIZE.y - 44, false)
	for c in _panel.get_children():
		if c is Button:
			c.queue_free()
	var skull: = TextureRect.new()
	skull.texture = Win.sprite("headicons_pk_0")
	skull.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skull.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	skull.position = Vector2(20, 46)
	skull.size = Vector2(SKULL, SKULL)
	skull.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(skull)
	var words: = Win.label("", Rect2(96, 38, SIZE.x - 112, 84), Color.WHITE, "p12")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.text = TEXT
	words.size = Vector2(SIZE.x - 112, 84)
	_panel.add_child(words)
	_tick = TextureButton.new()
	_tick.position = Vector2(96, 140)
	_tick.size = Vector2(16, 16)
	_tick.focus_mode = Control.FOCUS_NONE
	_tick.texture_normal = Win.sprite("checkbox_0")
	_tick.pressed.connect(_toggle)
	_panel.add_child(_tick)
	var caption: = Button.new()
	caption.flat = true
	caption.position = Vector2(116, 136)
	caption.size = Vector2(SIZE.x - 132, 24)
	caption.focus_mode = Control.FOCUS_NONE
	caption.pressed.connect(_toggle)
	_panel.add_child(caption)
	var said: = Win.label("I have read this warning.", Rect2(116, 136, SIZE.x - 132, 24), Win.ORANGE, "p12")
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(said)
	_ok = Button.new()
	_ok.position = Vector2((SIZE.x - 110.0) * 0.5, SIZE.y - 36)
	_ok.size = Vector2(110, 26)
	_ok.text = "OK"
	_ok.focus_mode = Control.FOCUS_NONE
	Polished.button(_ok)
	_ok.disabled = true
	_ok.pressed.connect(_done)
	_panel.add_child(_ok)


func on_warn(_msg: Dictionary) -> void :
	_read = false
	_show_tick()
	var vp: = get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
	_panel.scale = Vector2(fit, fit)
	_panel.position = ((vp - SIZE * fit) * 0.5).round()
	visible = true


func is_open() -> bool:
	return visible


func _toggle() -> void :
	_read = not _read
	_show_tick()


func _show_tick() -> void :
	_tick.texture_normal = Win.sprite("checkbox_2" if _read else "checkbox_0")
	_ok.disabled = not _read


func _done() -> void :
	if not _read:
		return
	visible = false
	main.net.send_line("gliderread")



func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()

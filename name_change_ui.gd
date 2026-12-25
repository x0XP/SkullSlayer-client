extends Control

signal command(line: String)
const Win: = preload("res://osrs_window.gd")
const P: = preload("res://polished_ui.gd")
const Style: = preload("res://ui_style.gd")
const EXTENT: = Vector2(330, 330)
var entry: LineEdit
var status: Label
var current: Label
var wait_label: Label
var confirm: Button
var checked: = ""
var remaining: = 0
var received_at: = 0
var pending: = false
var requested: = false

func _ready() -> void :
	size = EXTENT
	z_index = 80
	mouse_filter = Control.MOUSE_FILTER_STOP
	P.frame(self, EXTENT, "Check Names", close, 294)
	current = _label("", Rect2(16, 40, 298, 20), Win.ORANGE)
	_label("Enter a name", Rect2(16, 69, 298, 20))
	entry = LineEdit.new()
	entry.position = Vector2(22, 94)
	entry.size = Vector2(286, 30)
	entry.max_length = 12
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	Style.apply(entry, "caption")
	entry.add_theme_stylebox_override("normal", P.box(false, true))
	entry.add_theme_stylebox_override("focus", P.box(true, true))
	add_child(entry)
	entry.text_changed.connect( func(_t):
		checked = ""
		confirm.disabled = true
		status.text = "Check availability before confirming."
		status.modulate = Color.WHITE)
	_button("Check availability", Rect2(22, 135, 286, 34), _check)
	status = _label("", Rect2(22, 176, 286, 38))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wait_label = _label("", Rect2(22, 217, 286, 34), Win.ORANGE)
	wait_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm = _button("Confirm name change", Rect2(22, 254, 286, 32), func():
		if pending or checked != entry.text or remaining > 0:
			return
		pending = true
		confirm.disabled = true
		command.emit("namechange confirm " + checked))
	_label("Use your new name to log in.", Rect2(12, 300, 306, 20))
	visible = false

func _label(text: String, rect: Rect2, color: = Color.WHITE) -> Label:
	var l: = Style.label(text, "caption", color)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l

func _button(text: String, rect: Rect2, cb: Callable) -> Button:
	var b: = Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	Style.apply(b, "label")
	P.button(b, false, true)
	b.pressed.connect(cb)
	add_child(b)
	return b

func _check() -> void :
	checked = ""
	confirm.disabled = true
	status.text = "Checking..."
	command.emit("namechange check " + entry.text)

func open() -> void :
	requested = true
	command.emit("namechange open")

func on_state(m: Dictionary) -> void :
	if not requested:
		return
	pending = false
	current.text = "Current name: " + String(m.get("name", ""))
	remaining = int(m.get("remaining", 0))
	received_at = Time.get_ticks_msec()
	var candidate: = String(m.get("candidate", ""))
	if not visible:
		entry.text = ""
		show()
		place(get_viewport_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		entry.grab_focus()
	checked = candidate if m.get("available", false) and candidate == entry.text else ""
	confirm.disabled = checked == "" or remaining > 0
	status.text = String(m.get("message", "")) if candidate == entry.text else "Check availability before confirming."
	status.modulate = Color.GREEN if m.get("available", false) or m.get("changed", false) else Color.WHITE
	_update_wait()

func _update_wait() -> void :
	var left: = maxi(0, remaining - int((Time.get_ticks_msec() - received_at) / 1000))
	wait_label.text = "One free name change every 3 days." if left == 0 else "Next change in %dd %dh %dm." % [left / 86400, (left % 86400) / 3600, (left % 3600) / 60]

func _process(_delta: float) -> void :
	if visible:
		_update_wait()

func place(vp: Vector2) -> void :
	var fit: Dictionary = preload("res://window_fit.gd").fit(EXTENT, vp)
	scale = Vector2.ONE * float(fit["scale"])
	position = fit["pos"]

func is_open() -> bool:
	return visible

func close() -> void :
	requested = false
	hide()
	entry.release_focus()
	checked = ""

func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

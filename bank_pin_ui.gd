extends Control










signal command(line: String)
signal closed

const Win: = preload("res://osrs_window.gd")
const UiFont: = preload("res://ui_font.gd")
const DIR: = "res://assets/ui/random_events/"
const KEYPAD: = Vector2(440, 300)
const SETTINGS: = Vector2(488, 330)
const RED: = Color8(255, 0, 0)
const YELLOW: = Color8(255, 255, 0)
const HINTS: = ["First click the FIRST digit.", "Now click the SECOND digit.", "Time for the THIRD digit.", "Finally, the FOURTH digit.", "Submitting..."]
const DIGIT: = Vector2(56, 52)

var root: Control
var side: Node
var _kind: = ""
var _size: = KEYPAD
var _entered: = ""
var _digits: Array = []
var _hint: Label
var _button_labels: Array = []


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)


static func _tex(name: String) -> Texture2D:
	var img: = Image.load_from_file(preload("res://asset_path.gd").of(DIR + name + ".png"))
	return ImageTexture.create_from_image(img) if img != null else null


func _picture(name: String, at: Vector2) -> void :
	var t: = TextureRect.new()
	t.texture = _tex(name)
	t.position = at
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(t)


func _text(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", wrap: = false) -> Label:
	var l: = Win.label("" if wrap else text, rect, colour, font)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(rect.size.x, 0)
		l.size = rect.size
		l.text = text
	parent.add_child(l)
	return l



func _button(text: String, rect: Rect2, on_press: Callable) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "pressed"]:
		b.add_theme_stylebox_override(st, Win.button_style("grey"))
	b.add_theme_stylebox_override("hover", Win.button_style("red"))
	b.pressed.connect(on_press)
	b.add_child(Win.label(text, Rect2(Vector2.ZERO, rect.size), Win.ORANGE))
	root.add_child(b)
	return b



func _panel(rect: Rect2) -> Control:
	var edge: = ColorRect.new()
	edge.color = Color.BLACK
	edge.position = rect.position - Vector2(1, 1)
	edge.size = rect.size + Vector2(2, 2)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(edge)
	var fill: = ColorRect.new()
	fill.color = Color8(62, 53, 41)
	fill.position = rect.position
	fill.size = rect.size
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	return fill


func _clear() -> void :
	for c in root.get_children():
		c.queue_free()
	_digits = []
	_button_labels = []
	_hint = null



func on_bankpin(msg: Dictionary) -> void :
	match String(msg.get("k", "")):
		"keypad":
			_open_keypad(String(msg.get("title", "")), String(msg.get("instruction", "")), bool(msg.get("forgot", false)))
		"settings":
			_open_settings(msg)
		_:
			close()


func _show(kind: String, dimensions: Vector2) -> void :
	_kind = kind
	_size = dimensions
	root.size = dimensions
	if not visible:
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	place(get_viewport().get_visible_rect().size)


func _open_keypad(title: String, instruction: String, forgot: bool) -> void :
	_clear()
	_entered = ""
	Win.frame(root, KEYPAD, title, _send.bind("bank pin exit"), KEYPAD.y - 6)
	_text(root, instruction, Rect2(10, 36, KEYPAD.x - 20, 18), Win.ORANGE)
	_hint = _text(root, HINTS[0], Rect2(10, 56, KEYPAD.x - 20, 18), Color.WHITE)
	for i in 4:
		var box: = _panel(Rect2(318 + i * 26, 84, 22, 22))
		_digits.append(_text(box, "?", Rect2(Vector2.ZERO, box.size), YELLOW, "b12"))
	_picture("chest", Vector2(340, 118))
	for i in 10:
		var col: = i % 4 if i < 8 else i - 8 + 1
		var row: = i / 4
		var b: = _button("", Rect2(20 + col * (DIGIT.x + 10), 84 + row * (DIGIT.y + 10), DIGIT.x, DIGIT.y), _press.bind(i))
		var l: = Label.new()
		l.size = DIGIT
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiFont.hud(l, 32, Win.ORANGE)
		b.add_child(l)
		_button_labels.append(l)
	_button("Exit", Rect2(300, 214, 120, 26), _send.bind("bank pin exit"))
	if forgot:
		_button("I don't know it.", Rect2(300, 246, 120, 26), _send.bind("bank pin forgot"))
	_shuffle()
	_show("keypad", KEYPAD)



func _shuffle() -> void :
	var order: = range(10)
	order.shuffle()
	for i in _button_labels.size():
		(_button_labels[i] as Label).text = str(order[i])


func _press(i: int) -> void :
	if _kind != "keypad" or _entered.length() >= 4:
		return
	_entered += (_button_labels[i] as Label).text
	(_digits[_entered.length() - 1] as Label).text = "*"
	_hint.text = HINTS[_entered.length()]
	if _entered.length() == 4:
		var pin: = _entered
		_kind = ""
		command.emit("bank pin digits " + pin)
		close()
		return
	_shuffle()


func _open_settings(msg: Dictionary) -> void :
	_clear()
	Win.frame(root, SETTINGS, "Bank of Gielinor", _dismiss, SETTINGS.y - 6)
	var status: = _panel(Rect2(12, 40, 240, 150))
	_text(status, "Your Bank PIN status:", Rect2(0, 6, 240, 18), Win.ORANGE, "b12")
	_text(status, String(msg.get("status", "")), Rect2(0, 24, 240, 18), Color.WHITE)
	_text(status, "Recovery delay:", Rect2(0, 54, 240, 18), Win.ORANGE, "b12")
	_text(status, String(msg.get("delay", "")), Rect2(0, 72, 240, 18), Color.WHITE)
	_text(status, "On login from the same place:", Rect2(0, 102, 240, 18), Win.ORANGE, "b12")
	_text(status, String(msg.get("logout", "")), Rect2(0, 120, 240, 18), Color.WHITE)
	_picture("keys", Vector2(262, 76))
	var messages: = _panel(Rect2(322, 40, 154, 276))
	_text(messages, "Messages", Rect2(0, 4, 154, 20), Win.ORANGE, "b12")
	var m: = _text(messages, String(msg.get("message", "")), Rect2(6, 28, 142, 244), Color8(255, 255, 127), "p12", true)
	m.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text(root, "Use the buttons below to change your settings:", Rect2(12, 196, 296, 18), YELLOW, "p11").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var rows: Array = []
	match String(msg.get("layer", "noPin")):
		"noPin":
			rows = [["Set a PIN", "bank pin set"], ["Change your recovery delay", "bank pin delay"]]
		"hasPin":
			rows = [["Change your PIN", "bank pin change"], ["Delete your PIN", "bank pin delete"], ["Change your recovery delay", "bank pin delay"], 
				["Change logout behaviour", "bank pin logout"]]
		"pending":
			rows = [["Cancel the PIN that's pending", "bank pin cancel"]]
	for i in rows.size():
		_button(rows[i][0], Rect2(12, 218 + i * 25, 296, 22), _send.bind(rows[i][1]))
	var question = msg.get("question")
	if question is String and question != "":
		var cover: = _panel(Rect2(6, 34, SETTINGS.x - 12, SETTINGS.y - 46))
		_text(cover, question, Rect2(0, 70, cover.size.x, 20), Color.WHITE, "b12")
		_button("Yes", Rect2(SETTINGS.x / 2 - 90, 160, 180, 26), _send.bind("bank pin yes"))
		_button("No", Rect2(SETTINGS.x / 2 - 90, 196, 180, 26), _send.bind("bank pin no"))
	_show("settings", SETTINGS)


func _send(line: String) -> void :
	command.emit(line)
	if line == "bank pin exit" or line == "bank pin forgot":
		_kind = ""
		close()


func _dismiss() -> void :
	command.emit("bank pin close")
	close()


func is_open() -> bool:
	return visible


func close() -> void :
	if visible:
		visible = false
		_kind = ""
		_clear()
		closed.emit()


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(_size, vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]


func _input(event: InputEvent) -> void :
	if visible and _kind == "keypad" and event is InputEventKey and event.pressed and not event.echo and side != null and preload("res://mods.gd").on(side, "mod_bank") and preload("res://mods.gd").on(side, "bk_pin_keys"):
		var k: int = event.keycode
		var d: = k - KEY_0 if k >= KEY_0 and k <= KEY_9 else (k - KEY_KP_0 if k >= KEY_KP_0 and k <= KEY_KP_9 else -1)
		if d >= 0:
			for i in _button_labels.size():
				if (_button_labels[i] as Label).text == str(d):
					_press(i)
					break
			get_viewport().set_input_as_handled()
			return
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _kind == "keypad":
			_send("bank pin exit")
		else:
			_dismiss()
		get_viewport().set_input_as_handled()

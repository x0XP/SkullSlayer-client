extends Control








signal command(line: String)
signal closed

const Win: = preload("res://osrs_window.gd")
const DIR: = "res://assets/ui/random_events/"
const CERTER: = Vector2(340, 316)
const TRAY: = Vector2(420, 336)
const SPIN_FRAMES: = 16
const SPIN_SECONDS: = 3.2
const TILE: = Vector2(84, 82)

const NAMES: = {10730: "Meat Pie", 10729: "Kebab", 10728: "Chocolate Bar", 10726: "Baguette", 10732: "Triangle Sandwich", 10731: "Square Sandwich", 
	10727: "Roll"}

var root: Control
var _kind: = ""
var _size: = CERTER
var _spin: TextureRect
var _spin_model: = 0
var _spin_t: = 0.0
var _frames: = {}
var _names: Array = []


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


func _picture(parent: Control, tex: Texture2D, rect: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = tex
	t.position = rect.position
	t.size = rect.size
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t



func _button(parent: Control, text: String, rect: Rect2, on_press: Callable) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "pressed"]:
		b.add_theme_stylebox_override(st, Win.button_style("grey"))
	b.add_theme_stylebox_override("hover", Win.button_style("red"))
	b.pressed.connect(on_press)
	if text != "":
		b.add_child(Win.label(text, Rect2(Vector2.ZERO, rect.size), Win.ORANGE))
	parent.add_child(b)
	return b



func _inset(rect: Rect2) -> void :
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


func _clear() -> void :
	for c in root.get_children():
		c.queue_free()
	_spin = null
	_names = []



func on_randev(msg: Dictionary) -> void :
	match String(msg.get("k", "")):
		"certer":
			_open_certer(String(msg.get("name", "Certer")), int(msg.get("model", 8828)), msg.get("choices", []))
		"tray":
			_open_tray(String(msg.get("title", "")), msg.get("models", []))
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


func _open_certer(npc: String, model: int, choices: Array) -> void :
	_clear()
	Win.frame(root, CERTER, npc, _dismiss, CERTER.y - 6)
	root.add_child(Win.label("Is this:", Rect2(0, 36, CERTER.x, 20), Color.WHITE, "b12"))
	var box: = Rect2((CERTER.x - 150) / 2, 60, 150, 140)
	_inset(box)
	_spin_model = model
	if not _frames.has(model):
		var turns: = []
		for f in SPIN_FRAMES:
			turns.append(_tex("certer_%d_%d" % [model, f]))
		_frames[model] = turns
	_spin = _picture(root, _frames[model][0], Rect2(box.position + (box.size - Vector2(133, 133)) / 2, Vector2(133, 133)))
	_spin_t = 0.0
	for i in mini(3, choices.size()):
		_button(root, String(choices[i]), Rect2(30, 212 + i * 30, CERTER.x - 60, 26), _answer.bind("certer", i))
	_show("certer", CERTER)


func _open_tray(title: String, models: Array) -> void :
	_clear()
	Win.frame(root, TRAY, title, _dismiss, TRAY.y - 6)
	root.add_child(Win.label("Choose your refreshment from the sandwich tray", Rect2(0, 36, TRAY.x, 20), Color.WHITE))
	for i in models.size():
		var row: = 0 if i < 4 else 1
		var in_row: = 4 if row == 0 else models.size() - 4
		var x: float = (TRAY.x - in_row * TILE.x - (in_row - 1) * 10) / 2 + (i if row == 0 else i - 4) * (TILE.x + 10)
		var rect: = Rect2(x, 62 + row * (TILE.y + 34), TILE.x, TILE.y)
		var b: = _button(root, "", rect, _answer.bind("tray", i))
		_picture(b, _tex("tray_%d" % int(models[i])), Rect2(Vector2.ZERO, TILE))
		var name: = Win.label("", Rect2(rect.position.x, rect.end.y + 1, TILE.x, 30), Win.ORANGE, "p11", 12)
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name.custom_minimum_size = Vector2(TILE.x, 0)
		name.size = Vector2(TILE.x, 30)
		name.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		name.text = NAMES.get(int(models[i]), "")
		name.visible = false
		root.add_child(name)
		_names.append(name)
	_button(root, "Key", Rect2(TRAY.x / 2 - 40, TRAY.y - 38, 80, 26), _toggle_key)
	_show("tray", TRAY)



func _toggle_key() -> void :
	for l in _names:
		(l as Label).visible = not (l as Label).visible


func _answer(kind: String, i: int) -> void :
	if _kind != kind:
		return
	command.emit("randev %s %d" % [kind, i])
	close()


func _dismiss() -> void :
	command.emit("randev close")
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


func _process(delta: float) -> void :
	if not visible or _spin == null or not _frames.has(_spin_model):
		return
	_spin_t = fmod(_spin_t + delta, SPIN_SECONDS)
	_spin.texture = _frames[_spin_model][int(_spin_t / SPIN_SECONDS * SPIN_FRAMES) % SPIN_FRAMES]


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_dismiss()
		get_viewport().set_input_as_handled()

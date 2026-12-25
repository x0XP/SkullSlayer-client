extends Control





signal command(line: String)
signal closed

const Win: = preload("res://osrs_window.gd")
const Body: = preload("res://character.gd")
const Boss: = preload("res://boss_arena_ui.gd")
const SIZE: = Vector2(600, 480)
const PREVIEW: = Rect2(14, 42, 170, 330)
const COLUMN_X: = 200
const ROWS_Y: = 44
const ROW_PITCH: = 24
const SWATCH: = 16
const SWATCH_PITCH: = 18
const SWATCH_X: = 262
const SWATCHES_PER_LINE: = 18
const HIGHLIGHT: = Color8(255, 255, 0)

const STYLES: = [["Hair", "Hair"], ["Facial hair", "Jaw"], ["Torso", "Torso"], ["Arms", "Arms"], ["Hands", "Hands"], ["Legs", "Legs"], ["Feet", "Feet"]]
const COLOURS: = ["Hair", "Torso", "Legs", "Feet", "Skin"]

var player: Node3D
var root: Control
var _look: Array = []
var _captions: = []
var _values: = []
var _swatches: = []
var _types: = []
var _pivot: Node3D
var _model: Node3D
var _cam: Camera3D
var _dragging: = false



class Swatch extends Control:
	signal picked
	var colour: = Color.BLACK
	var chosen: = false

	func _draw() -> void :
		draw_rect(Rect2(Vector2.ZERO, size), HIGHLIGHT if chosen else Color.BLACK)
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), colour)



	func _gui_input(event: InputEvent) -> void :
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if not event.pressed and Rect2(Vector2.ZERO, size).has_point(event.position):
				picked.emit()


var defer_preview: = false


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not defer_preview:
		_build_controls()


func _build_controls() -> void :
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	Win.frame(root, SIZE, "Makeover Mage", close, SIZE.y - 42)
	_look = Body.default_look(0)
	_build_preview()
	for r in STYLES.size():
		var y: int = ROWS_Y + r * ROW_PITCH
		var caption: = Win.label("", Rect2(COLUMN_X, y, 84, 20), Win.ORANGE)
		root.add_child(caption)
		_captions.append(caption)
		_button("<", Rect2(COLUMN_X + 90, y, 24, 20), _step.bind(r, -1))
		var value: = Win.label("", Rect2(COLUMN_X + 118, y, 90, 20), Color.WHITE)
		root.add_child(value)
		_values.append(value)
		_button(">", Rect2(COLUMN_X + 212, y, 24, 20), _step.bind(r, 1))
	var y2: int = ROWS_Y + STYLES.size() * ROW_PITCH + 12
	for slot in COLOURS.size():
		var count: int = Body.palette_size(slot)
		root.add_child(Win.label(COLOURS[slot], Rect2(COLUMN_X, y2, 60, SWATCH), Win.ORANGE))
		var row: = []
		for i in count:
			var s: = Swatch.new()
			s.colour = Body.palette_colour(slot, i)
			s.position = Vector2(SWATCH_X + (i % SWATCHES_PER_LINE) * SWATCH_PITCH, y2 + (i / SWATCHES_PER_LINE) * (SWATCH + 2))
			s.size = Vector2(SWATCH, SWATCH)
			s.picked.connect(_pick.bind(slot, i))
			root.add_child(s)
			row.append(s)
		_swatches.append(row)
		y2 += ((count - 1) / SWATCHES_PER_LINE + 1) * (SWATCH + 2) + 8
	_types = [_button("Body type A", Rect2(PREVIEW.position.x, PREVIEW.end.y + 12, 82, 24), _set_type.bind(0)), 
		_button("Body type B", Rect2(PREVIEW.position.x + 88, PREVIEW.end.y + 12, 82, 24), _set_type.bind(1))]
	_button("Confirm", Rect2(SIZE.x / 2 - 60, SIZE.y - 34, 120, 26), _confirm)
	_show_chosen()


func _build_preview() -> void :
	var vc: = SubViewportContainer.new()
	vc.position = PREVIEW.position
	vc.size = PREVIEW.size
	vc.stretch = true
	vc.gui_input.connect(_preview_input)
	root.add_child(vc)
	var view: = SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	vc.add_child(view)
	Boss._stage(view)
	_pivot = Node3D.new()
	view.add_child(_pivot)
	_cam = view.get_node("cam")
	_model = Body.new()
	_pivot.add_child(_model)
	_model.load_from(preload("res://asset_path.gd").of("res://assets/char_man.json"))
	_model.play("ready")
	_model.set_look(_look)
	Boss._frame(_model, _cam, _pivot, 3.7)
	_cam.position.y -= 0.02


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


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(SIZE, vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]


func is_open() -> bool:
	return visible



func on_look(msg: Dictionary) -> void :
	if int(msg.get("open", 1)) == 0:
		close()
		return
	if root == null:
		_build_controls()
	_look = player.look.duplicate() if player.look.size() >= Body.LOOK_SIZE else Body.default_look(0)
	_show_chosen()
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void :
	if visible:
		visible = false
		closed.emit()



func _step(row: int, dir: int) -> void :
	var kits: Array = Body.kits_of(row, int(_look[0]))
	if kits.is_empty():
		return
	var at: int = kits.find(int(_look[1 + row]))
	_look[1 + row] = kits[posmod(at + dir, kits.size())]
	_show_chosen()


func _set_type(type: int) -> void :
	if int(_look[0]) == type:
		return
	var fresh: Array = Body.default_look(type)
	for i in 8:
		_look[i] = fresh[i]
	_show_chosen()


func _pick(slot: int, index: int) -> void :
	_look[8 + slot] = index
	_show_chosen()


func _confirm() -> void :
	command.emit("say /makeover " + ",".join(_look.map( func(v): return str(int(v)))))


func _show_chosen() -> void :
	var type: = int(_look[0])
	for r in STYLES.size():
		var kits: Array = Body.kits_of(r, type)
		(_captions[r] as Label).text = STYLES[r][type]
		(_values[r] as Label).text = "None" if int(_look[1 + r]) == Body.NO_KIT else "%d / %d" % [kits.find(int(_look[1 + r])) + 1, kits.size()]
	for slot in _swatches.size():
		for i in _swatches[slot].size():
			_swatches[slot][i].chosen = i == int(_look[8 + slot])
			_swatches[slot][i].queue_redraw()
	for t in _types.size():
		_types[t].modulate = HIGHLIGHT if t == type else Color.WHITE
	if _model != null:
		_model.set_look(_look)


func _preview_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_pivot.rotation.y += event.relative.x * 0.012


func _process(delta: float) -> void :
	if visible and _pivot != null and not _dragging:
		_pivot.rotation.y += delta * 0.5


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

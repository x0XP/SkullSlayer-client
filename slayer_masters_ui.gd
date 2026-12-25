extends Control

signal command(line: String)
signal closed

const Classic: = preload("res://osrs_window.gd")
const BASE: = Vector2(536, 552)

const STEP: = 128.0
var SIZE: = BASE
const CARD: = Vector2(116, 184)
const WHITE: = Color("e9dfc3")
const MUTED: = Color("a39878")
const RED: = Color("ff8c73")
const GOLD: = Color("ffe04a")

var root: Control
var grid: Control
var status: Label
var selected_label: Label
var action: Button
var data: = {}
var selected: = ""
var cards: Array[Button] = []
var grey: StyleBox
var reference: Texture2D
var card_reference: Texture2D
var button_reference: Texture2D
var frame: Control
var title: Label
var close_x: TextureButton


const ConceptPanel: = preload("res://concept_skin.gd")

func _skin(parent: Control, kind: String) -> ConceptPanel:
	var skin: = ConceptPanel.new()
	skin.texture = reference
	skin.reference_texture = reference
	skin.card_texture = card_reference
	skin.button_texture = button_reference
	skin.kind = kind
	skin.size = parent.size
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(skin)
	return skin

func _label(text: String, rect: Rect2, colour: Color, font: = "p12", px: = 16) -> Label:

	var l: = Classic.label("", rect, colour, font, px)
	l.set_meta("no_pixel_aa", true)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if px > 16: l.label_settings.font = Classic.UiFont.get_scaled(font)
	l.text = text
	l.size = rect.size
	return l

func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.size = SIZE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(root)
	reference = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/slayer/selector_reference.png")))
	card_reference = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/slayer/card_reference.png")))
	button_reference = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/slayer/button_reference.png")))
	frame = _skin(root, "frame")
	title = _label("Slayer Masters", Rect2(24, 8, 488, 36), GOLD, "b12", 32)
	root.add_child(title)
	var x: = TextureButton.new()
	close_x = x
	var atlas: = AtlasTexture.new()
	atlas.atlas = reference
	atlas.region = Rect2(842, 108, 48, 47)
	x.texture_normal = atlas
	x.position = Vector2(488, 12)
	x.scale = Vector2.ONE * 0.65
	x.pressed.connect(close)
	root.add_child(x)
	Classic.draggable(root, SIZE.x, "Slayer Masters")
	status = _label("", Rect2(20, 50, 496, 28), Classic.ORANGE)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(status)
	grid = Control.new()
	grid.position = Vector2(18, 82)
	grid.size = Vector2(500, 376)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(grid)
	grey = StyleBoxEmpty.new()
	selected_label = _label("", Rect2(24, 490, 288, 38), Classic.ORANGE)
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	selected_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(selected_label)
	action = Button.new()
	action.position = Vector2(326, 490)
	action.size = Vector2(190, 46)
	action.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled"]:
		action.add_theme_stylebox_override(state, grey)
	action.set_meta("no_pixel_aa", true)
	action.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	action.add_theme_font_override("font", Classic.UiFont.get_font("b12"))
	action.add_theme_font_size_override("font_size", 16)
	action.add_theme_color_override("font_color", Classic.ORANGE)
	action.add_theme_color_override("font_hover_color", GOLD)
	action.add_theme_color_override("font_disabled_color", MUTED)
	action.add_theme_color_override("font_shadow_color", Color.BLACK)
	action.add_theme_constant_override("shadow_offset_x", 1)
	action.add_theme_constant_override("shadow_offset_y", 1)
	action.pressed.connect( func():
		if not String(data.get("task", "")).is_empty():
			command.emit("say /slayer tp")
			close()
		else:
			command.emit("slayer select " + selected))
	root.add_child(action)
	_skin(action, "button").show_behind_parent = true

func place(vp: Vector2) -> void :
	if root == null: return
	size = SIZE
	var fit: = preload("res://window_fit.gd").fit(SIZE, vp)

	root.scale = Vector2.ONE * minf(preload("res://ui_scale.gd").window(vp, SIZE), float(fit.scale))
	position = fit.pos
	position.x += (SIZE.x * float(fit.scale) - SIZE.x * root.scale.x) * 0.5
	position = position.round()
	position.y = roundf(maxf(8.0, (vp.y - SIZE.y * root.scale.y) * 0.5 - 40.0))
	position.y = clampf(position.y, 8.0, maxf(8.0, vp.y - SIZE.y * root.scale.y - 8.0))

func is_open() -> bool:
	return visible

func on_masters(msg: Dictionary) -> void :
	if int(msg.get("open", 1)) == 0:
		close()
		return
	data = msg
	selected = String(msg.get("selected", ""))
	_resize(int(ceil(float((msg.get("list", []) as Array).size()) / 2.0)))
	_build_cards()
	visible = true
	place(get_viewport().get_visible_rect().size)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()

func _resize(columns: int) -> void :
	var extra: = maxf(0.0, float(columns - 4)) * STEP
	SIZE = BASE + Vector2(extra, 0)
	root.size = SIZE
	frame.size = SIZE
	title.size.x = 488 + extra
	close_x.position.x = 488 + extra
	status.size.x = 496 + extra
	grid.size.x = 500 + extra
	action.position.x = 326 + extra
	selected_label.size.x = 288 + extra

func close() -> void :
	if not visible: return
	visible = false
	_clear_cards()
	data = {}
	closed.emit()

func _clear_cards() -> void :
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	cards.clear()

func _build_cards() -> void :
	_clear_cards()
	var rows: Array = data.get("list", [])
	for i in rows.size():
		var row: Dictionary = rows[i]
		var b: = Button.new()
		var columns: = maxi(4, (rows.size() + 1) / 2)
		b.position = Vector2(i % columns, i / columns) * Vector2(STEP, 192)
		b.size = CARD
		b.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, grey)
		b.pressed.connect( func():
			selected = String(row.key)
			_refresh())
		grid.add_child(b)
		cards.append(b)
		var skin: = _skin(b, "card")
		b.set_meta("skin", skin)
		var portrait: = TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var path: = "res://assets/ui/slayer/%s.png" % String(row.key)
		var png: = Image.load_from_file(preload("res://asset_path.gd").of(path))
		if png != null: portrait.texture = ImageTexture.create_from_image(png)
		portrait.position = Vector2(10, 8)
		portrait.size = Vector2(96, 92)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(portrait)
		var name_label: = _label("", Rect2(5, 100, 106, 32), Classic.ORANGE, "b12")
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.text = String(row.name).replace("Konar quo Maten", "Konar quo\nMaten")
		b.add_child(name_label)
		var requirement: = "Any level" if int(row.combat) == 0 else "Combat level %d" % int(row.combat)
		if int(row.slayer) > 0: requirement += "\nSlayer level %d" % int(row.slayer)
		var req: = _label(requirement, Rect2(5, 134, 106, 26), WHITE if bool(row.eligible) else RED, "p11", 12)
		b.add_child(req)
		var note: = "Coming soon" if not bool(row.ready) else ("Wilderness" if String(row.key) == "krystilia" else "")
		b.add_child(_label(note, Rect2(5, 160, 106, 24), MUTED, "p11", 12))

func _refresh() -> void :
	var task: = String(data.get("task", ""))
	status.text = "Choose your Slayer master." if task.is_empty() else "Current task: %s — %d remaining" % [task, int(data.get("left", 0))]
	action.text = "Get task" if task.is_empty() else "Teleport to task"
	action.disabled = true
	selected_label.text = "Choose a master"
	for i in cards.size():
		var row: Dictionary = data.list[i]
		var skin: ConceptPanel = cards[i].get_meta("skin")
		skin.selected = String(row.key) == selected
		skin.queue_redraw()
		if String(row.key) == selected:
			selected_label.text = "Selected: " + String(row.name)
			action.disabled = task.is_empty() and ( not bool(row.ready) or not bool(row.eligible))

func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

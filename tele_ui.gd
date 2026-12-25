extends Control

signal command(line: String)
signal closed
const US: = preload("res://ui_scale.gd")
const Classic: = preload("res://osrs_window.gd")
const Surface: = preload("res://polished_ui.gd")
const SIZE: = Vector2(740, 570)
const CATEGORIES: = [["places", "Places"], ["bosses", "Bosses"], ["minigames", "Minigames"]]
const LIST: = Rect2(152, 86, 578, 402)
var root: Control
var scroll: ScrollContainer
var grid: GridContainer
var search: LineEdit
var _list: Array = []
var _category: = "places"
var _selected: = ""
var _selected_name: = ""
var _categories: = {}
var _action: Button
var _selection: Label
var _none: Label
var keys: = preload("res://better_teleport_menu.gd").new()

func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	root = Control.new()
	root.size = SIZE
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	Surface.frame(root, SIZE, "Teleports", close, 514)
	search = LineEdit.new()
	search.position = Vector2(16, 43)
	search.size = Vector2(708, 30)
	search.placeholder_text = "Search teleports..."
	search.clear_button_enabled = true
	search.add_theme_font_override("font", Classic.UiFont.get_font("p12"))
	search.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "focus"]: search.add_theme_stylebox_override(state, Surface.box(state == "focus", true))
	search.text_changed.connect( func(_text): _fill(_list))
	root.add_child(search)
	for i in CATEGORIES.size():
		var key: String = CATEGORIES[i][0]
		var button: = Button.new()
		button.text = CATEGORIES[i][1]
		button.position = Vector2(16, 86 + i * 44)
		button.size = Vector2(122, 36)
		Surface.button(button)
		button.pressed.connect( func():
			_category = key
			_selected = ""
			scroll.scroll_vertical = 0
			_fill(_list))
		root.add_child(button)
		_categories[key] = button
	scroll = ScrollContainer.new()
	scroll.position = LIST.position
	scroll.size = LIST.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	_none = Classic.label("No destinations found.", LIST, Classic.ORANGE)
	_none.visible = false
	root.add_child(_none)
	_selection = Classic.label("Choose a destination", Rect2(16, 525, 484, 28), Classic.ORANGE)
	_selection.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_selection.clip_text = true
	_selection.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	root.add_child(_selection)
	_action = Button.new()
	_action.text = "Teleport"
	_action.position = Vector2(534, 525)
	_action.size = Vector2(190, 30)
	Surface.button(_action)
	_action.pressed.connect( func():
		if not _selected.is_empty(): command.emit("say /tele " + _selected))
	root.add_child(_action)

func place(vp: Vector2) -> void :
	if root == null: return
	root.scale = Vector2.ONE * preload("res://ui_scale.gd").window(vp, SIZE)
	position = ((vp - SIZE * root.scale) / 2).round()

func is_open() -> bool: return visible

func on_tele(msg: Dictionary) -> void :
	if int(msg.get("open", 1)) == 0:
		close()
		return
	_list = msg.get("list", [])
	_category = String(msg.get("category", "places"))
	_selected = ""
	search.text = ""
	_fill(_list)
	visible = true
	place(get_viewport_rect().size)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	scroll.scroll_vertical = 0
	search.call_deferred("grab_focus")

func _fill(list: Array) -> void :
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for key in _categories: Surface.button(_categories[key], key == _category)
	grid.columns = 4 if _category == "places" else 3
	grid.add_theme_constant_override("h_separation", 6 if _category == "places" else 8)
	grid.add_theme_constant_override("v_separation", 6 if _category == "places" else 10)
	var query: = search.text.strip_edges()
	keys.begin("tele")
	for row in list:
		var key: = String(row[0])
		var text: = String(row[1])
		var category: = String(row[2]) if row.size() > 2 else "places"
		if category != _category or ( not query.is_empty() and not (text.containsn(query) or key.containsn(query))): continue
		var button: = Button.new()
		button.tooltip_text = text
		Surface.button(button, key == _selected)
		if _category == "places":
			button.custom_minimum_size = Vector2(136, 94)
			var picture: = TextureRect.new()
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.position = Vector2(4, 4)
			picture.size = Vector2(128, 86)
			picture.texture = preload("res://activity_art.gd").texture(key, true)
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			picture.clip_contents = true
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(picture)
			var strip: = ColorRect.new()
			strip.position = Vector2(4, 46)
			strip.size = Vector2(128, 44)
			strip.color = Color(0.08, 0.065, 0.045, 0.92)
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(strip)
			var place_name: = Classic.label("", Rect2(6, 47, 124, 44), Classic.ORANGE, "b12")
			place_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			place_name.text = text
			place_name.clip_text = true
			button.add_child(place_name)
		else:
			button.custom_minimum_size = Vector2(182, 196)
			var image: = TextureRect.new()
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.position = Vector2(8, 9)
			image.size = Vector2(166, 140)
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.texture = preload("res://activity_art.gd").texture(key)
			image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			image.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(image)
			var name_label: = Classic.label("", Rect2(6, 153, 170, 36), Classic.ORANGE, "b12")
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_label.text = text
			name_label.clip_text = true
			button.add_child(name_label)
		button.pressed.connect( func():
			_selected = key
			_selected_name = text
			_fill(_list))
		if keys.main != null:
			keys.add(button, grid.get_child_count(), text, button.custom_minimum_size.x, func(): command.emit("say /tele " + key), key)
		grid.add_child(button)
	_none.visible = grid.get_child_count() == 0
	_selection.text = "Choose a destination" if _selected.is_empty() else "Selected: " + _selected_name
	_action.disabled = _selected.is_empty()

func close() -> void :
	if not visible: return
	search.release_focus()
	visible = false
	closed.emit()

func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif visible and keys.key(event, search.has_focus()):
		get_viewport().set_input_as_handled()

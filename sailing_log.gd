extends CanvasLayer

signal closed
signal command(line: String)

const UiStyle: = preload("res://ui_style.gd")
const MainMenu: = preload("res://main_menu.gd")
const SIZE: = Vector2(1160, 760)

var _panel: Control
var _title: Label
var _areas: OptionButton
var _search: LineEdit
var _hide: CheckBox
var _reveal: CheckBox
var _tree: Tree
var _details: Label
var _seas: = {}
var _tasks: Array = []


func _ready() -> void :
	layer = 112
	visible = false
	var root: = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_panel = MainMenu.Plate.new()
	_panel.interactive = false
	root.add_child(_panel)
	var body: = VBoxContainer.new()
	body.position = Vector2(24, 20)
	body.size = SIZE - Vector2(48, 40)
	body.add_theme_constant_override("separation", 12)
	_panel.add_child(body)
	var head: = HBoxContainer.new()
	body.add_child(head)
	_title = UiStyle.label("Captain's log", "heading", UiStyle.GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_button(head, "Port tasks", func(): command.emit("say /sail tasks");close())
	_button(head, "Refresh", func(): command.emit("say /sail log"))
	_button(head, "Close", close)
	var filters: = HBoxContainer.new()
	filters.add_theme_constant_override("separation", 12)
	body.add_child(filters)
	_areas = OptionButton.new()
	_areas.custom_minimum_size.x = 310
	_areas.focus_mode = Control.FOCUS_NONE
	_areas.get_popup().max_size = Vector2i(600, 500)
	UiStyle.apply(_areas, "body")
	filters.add_child(_areas)
	_areas.item_selected.connect( func(_i): _render())
	_search = LineEdit.new()
	_search.placeholder_text = "Search charts..."
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.apply(_search, "body")
	filters.add_child(_search)
	_search.text_changed.connect( func(_text): _render())
	_hide = CheckBox.new()
	_hide.text = "Hide completed"
	_hide.focus_mode = Control.FOCUS_NONE
	UiStyle.apply(_hide, "body")
	filters.add_child(_hide)
	_hide.toggled.connect( func(_on): _render())
	_reveal = CheckBox.new()
	_reveal.text = "Reveal uncharted hints"
	_reveal.focus_mode = Control.FOCUS_NONE
	UiStyle.apply(_reveal, "body")
	body.add_child(_reveal)
	_reveal.toggled.connect( func(_on): _render())
	_tree = Tree.new()
	_tree.columns = 3
	_tree.hide_root = true
	_tree.column_titles_visible = true
	_tree.set_column_title(0, "Chart entry")
	_tree.set_column_title(1, "Activity")
	_tree.set_column_title(2, "Sea / group")
	_tree.set_column_expand_ratio(0, 3)
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.focus_mode = Control.FOCUS_NONE
	UiStyle.apply(_tree, "body")
	body.add_child(_tree)
	_tree.item_selected.connect(_select)
	_details = UiStyle.label("Choose a chart entry. Hints stay hidden until charted or revealed above.", "body", UiStyle.TEXT, 1.0, true)
	_details.custom_minimum_size.y = 110
	body.add_child(_details)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _button(parent: Control, text: String, action: Callable) -> void :
	var button: = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	UiStyle.apply(button, "body")
	parent.add_child(button)
	button.pressed.connect(action)


func _layout() -> void :
	var viewport: = get_viewport().get_visible_rect().size
	var scale_factor: float = preload("res://ui_scale.gd").window(viewport, SIZE, 40.0)
	_panel.size = SIZE
	_panel.scale = Vector2(scale_factor, scale_factor)
	_panel.position = (viewport - SIZE * scale_factor) / 2


func is_open() -> bool:
	return visible


func close() -> void :
	if not visible:
		return
	visible = false
	_search.release_focus()
	closed.emit()


func on_log(message: Dictionary) -> void :
	var area: int = int(_areas.get_selected_metadata()) if _areas.item_count > 0 else -1
	_seas.clear()
	_areas.clear()
	_areas.add_item("All seas and oceans")
	_areas.set_item_metadata(0, -1)
	for sea: Dictionary in message.get("seas", []):
		_seas[int(sea["id"])] = sea
		_areas.add_item("%s (%d/%d)" % [sea["name"], sea["done"], sea["total"]])
		var index: = _areas.item_count - 1
		_areas.set_item_metadata(index, int(sea["id"]))
		if int(sea["id"]) == area:
			_areas.select(index)
	_tasks = message.get("tasks", [])
	_title.text = "Captain's log: %d / %d charts" % [int(message.get("count", 0)), int(message.get("total", 0))]
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_search.grab_focus()
	_render()


func _render() -> void :
	_tree.clear()
	var root: = _tree.create_item()
	var selected_area: int = int(_areas.get_selected_metadata()) if _areas.item_count > 0 else -1
	var query: = _search.text.strip_edges().to_lower()
	_details.text = "Choose a chart entry. Reveal uncharted hints above to see its directions."
	for task: Dictionary in _tasks:
		var sea: Dictionary = _seas.get(int(task["sea"]), {})
		var done: bool = bool(task.get("done", false))
		if selected_area >= 0 and int(task["sea"]) != selected_area and int(sea.get("ocean", -1)) != selected_area:
			continue
		if _hide.button_pressed and done:
			continue
		var hint: String = str(task["hint"]) if done or _reveal.button_pressed else "Uncharted location"
		var kind: = str(task["type"]).replace("_", " ").capitalize()
		if not query.is_empty() and not (hint + " " + kind + " " + str(sea.get("name", ""))).to_lower().contains(query):
			continue
		var row: = _tree.create_item(root)
		row.set_text(0, ("Charted: " if done else "") + UiStyle.untag(hint))
		row.set_text(1, kind)
		row.set_text(2, str(sea.get("name", "")))
		row.set_metadata(0, task)
		if done:
			row.set_custom_color(0, Color(0.5, 0.85, 0.4))


func _select() -> void :
	var row: = _tree.get_selected()
	if row == null:
		return
	var task: Dictionary = row.get_metadata(0)
	if not bool(task.get("done", false)) and not _reveal.button_pressed:
		_details.text = "This location is uncharted. Reveal uncharted hints above to see its directions."
		return
	_details.text = "%s\nLocation: %d, %d. %s" % [UiStyle.untag(str(task["hint"])), int(task["x"]), int(task["y"]), "Charted." if bool(task.get("done", false)) else "Not charted yet."]


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _unhandled_input(_event: InputEvent) -> void :
	if visible:
		get_viewport().set_input_as_handled()

extends CanvasLayer

signal command(line: String)
signal closed
const Style: = preload("res://ui_style.gd")
const Menu: = preload("res://main_menu.gd")
const SIZE: = Vector2(680, 560)
var main: Node3D
var _panel: Control
var _riddle: Label
var _search: LineEdit
var _list: ItemList
var _submit: Button
var _token: = 0
var _diving: = false
var _ids: Array[int] = []
var _last_message: = 0
var _dim: ColorRect
var _dive_caption: Label
var _fade: Tween


func _ready() -> void :
	layer = 113
	visible = false
	var root: = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.9)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_dim)
	_dive_caption = Style.label("", "body", Color.WHITE)
	_dive_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dive_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dive_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dive_caption.anchor_left = 0.1
	_dive_caption.anchor_right = 0.9
	_dive_caption.offset_top = -110
	_dive_caption.offset_bottom = -20
	_dive_caption.visible = false
	root.add_child(_dive_caption)
	_panel = Menu.Plate.new()
	_panel.interactive = false
	root.add_child(_panel)
	var body: = VBoxContainer.new()
	body.position = Vector2(24, 20)
	body.size = SIZE - Vector2(48, 40)
	body.add_theme_constant_override("separation", 12)
	_panel.add_child(body)
	body.add_child(Style.label("Mermaid guide", "heading", Style.GOLD))
	_riddle = Style.label("", "body", Color.WHITE)
	_riddle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_riddle)
	_search = LineEdit.new()
	_search.placeholder_text = "Search for an item to answer the riddle"
	Style.apply(_search, "body")
	body.add_child(_search)
	_search.text_changed.connect( func(_text): _render())
	_search.text_submitted.connect( func(_text): _answer())
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.custom_minimum_size.y = 180
	Style.apply(_list, "body")
	body.add_child(_list)
	_list.item_activated.connect( func(_index): _answer())
	var buttons: = HBoxContainer.new()
	body.add_child(buttons)
	_submit = Button.new()
	_submit.text = "Submit answer"
	Style.apply(_submit, "body")
	buttons.add_child(_submit)
	_submit.pressed.connect(_answer)
	var cancel: = Button.new()
	cancel.text = "Cancel"
	Style.apply(cancel, "body")
	buttons.add_child(cancel)
	cancel.pressed.connect( func(): close(true))
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void :
	var viewport: = get_viewport().get_visible_rect().size
	var factor: = preload("res://ui_scale.gd").window(viewport, SIZE, 40.0)
	_panel.size = SIZE
	_panel.scale = Vector2(factor, factor)
	_panel.position = (viewport - SIZE * factor) / 2


func on_mermaid(message: Dictionary) -> void :
	if not bool(message.get("on", false)):
		close()
		return
	_token = int(message["token"])
	_diving = bool(message.get("diving", false))
	_panel.visible = not _diving
	_dive_caption.visible = _diving
	if _fade != null:
		_fade.kill()
	if _diving:
		_dive_caption.text = str(message.get("riddle", ""))
		_fade = create_tween()
		if str(message.get("stage", "descend")) == "return":
			_fade.tween_property(_dim, "color:a", 0.0, 1.2)
		else:
			_dim.color.a = 0.0
			_fade.tween_interval(0.4)
			_fade.tween_property(_dim, "color:a", 1.0, 0.8)
	else:
		_dim.color.a = 0.9
	_last_message = Time.get_ticks_msec()
	_riddle.text = str(message.get("riddle", ""))
	if not _diving:
		_riddle.text += "\nAnswer %d of %d. Select an item name; you do not need to own it." % [int(message["answer"]), int(message["total"])]
	_search.editable = not _diving
	_list.visible = not _diving
	_submit.disabled = _diving
	_search.text = ""
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not _diving:
		_search.grab_focus()
	_render()


func _render() -> void :
	_list.clear()
	_ids.clear()
	if _diving or main.items_ui == null:
		return
	var query: = _search.text.strip_edges().to_lower()
	if query.length() < 2:
		return
	for id in main.items_ui.meta:
		if int(main.items_ui.meta[id].get("c", 0)) > 0:
			continue
		var name: = Style.untag(str(main.items_ui.meta[id].get("n", "")))
		if name.to_lower().contains(query):
			_ids.append(int(id))
			_list.add_item(name)
			if _ids.size() >= 150:
				break
	if not _ids.is_empty():
		_list.select(0)


func _answer() -> void :
	if _diving or _list.get_selected_items().is_empty():
		return
	var index: = int(_list.get_selected_items()[0])
	if index >= 0 and index < _ids.size():
		command.emit("mermaidanswer %d %d" % [_token, _ids[index]])
		_submit.disabled = true


func is_open() -> bool:
	return visible


func close(cancel: = false) -> void :
	if not visible:
		return
	if cancel:
		command.emit("mermaidstop %d" % _token)
	if _fade != null:
		_fade.kill()
	_diving = false
	_dive_caption.visible = false
	visible = false
	_search.release_focus()
	closed.emit()


func _process(_delta: float) -> void :
	if visible and _diving and Time.get_ticks_msec() - _last_message > 15000:
		close(true)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close(true)
		get_viewport().set_input_as_handled()


func _unhandled_input(_event: InputEvent) -> void :
	if visible:
		get_viewport().set_input_as_handled()

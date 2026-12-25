extends Control


const Win: = preload("res://osrs_window.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(512, 334)
const INK: = Color8(255, 152, 31)

var guides: Array = []
var skill: = -1
var category: = "All unlocks"
var shown: Array = []
var title: Label
var subtitle: Label
var search: LineEdit
var list: VBoxContainer
var scroll: ScrollContainer
var credit: Button
var categories: VBoxContainer
var category_scroll: ScrollContainer
var _icons: = {}
var _category_buttons: = {}
var xp_button: Button
var xp_mask: = 0
signal xp_request(skill: int, off: int)


func _ready() -> void :
	visible = false
	z_index = 90
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://skill_guides.json"))
	if data is Dictionary:
		guides = data.get("skills", [])
	title = Win.frame(self, SIZE, "", close, 328)
	var backing: = Panel.new()
	backing.position = Vector2(164, 43)
	backing.size = Vector2(334, 279)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: = StyleBoxFlat.new()
	box.bg_color = Color8(57, 51, 40)
	box.border_color = Color8(130, 117, 92)
	box.set_border_width_all(1)
	backing.add_theme_stylebox_override("panel", box)
	add_child(backing)
	Win.tile(self, "quest_backing", Rect2(166, 45, 330, 275))
	subtitle = _label("", Rect2(0, 0, 0, 0))
	subtitle.visible = false
	scroll = _scroll(Rect2(169, 51, 325, 266))
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	category_scroll = _scroll(Rect2(9, 67, 147, 186))
	categories = VBoxContainer.new()
	categories.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	categories.add_theme_constant_override("separation", 0)
	category_scroll.add_child(categories)
	search = LineEdit.new()
	search.position = Vector2(14, 260)
	search.size = Vector2(136, 32)
	search.placeholder_text = "Search..."
	search.add_theme_font_override("font", UiFont.get_font("p12"))
	search.add_theme_font_size_override("font_size", 16)
	search.add_theme_color_override("font_color", INK)
	search.add_theme_color_override("font_placeholder_color", Color8(145, 132, 107))
	search.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	search.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	search.add_theme_color_override("font_placeholder_color", INK)
	search.text_changed.connect( func(_text): _refresh())
	add_child(search)
	xp_button = _button("", func(): xp_request.emit(skill, 0 if _xp_off() else 1))
	xp_button.position = Vector2(14, 43)
	xp_button.size = Vector2(136, 22)
	xp_button.clip_text = true
	xp_button.tooltip_text = "Turn off XP gain for this skill.\r\nNothing is lost: turn it back on at any time."

	add_child(xp_button)
	credit = _button("OSRS Wiki", func(): OS.shell_open(guides[skill]["source"]))
	credit.position = Vector2(14, 295)
	credit.size = Vector2(136, 32)
	credit.tooltip_text = "OSRS Wiki contributors, CC BY-NC-SA 3.0\nhttps://creativecommons.org/licenses/by-nc-sa/3.0/"
	add_child(credit)
	get_viewport().size_changed.connect(_place)


func _label(text: String, rect: Rect2, font: = "p12", font_size: = 16) -> Label:
	var label: = Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_override("font", UiFont.get_font(font))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _button(text: String, callback: Callable) -> Button:
	var button: = Button.new()
	button.text = text
	button.add_theme_font_override("font", UiFont.get_font("p12"))
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color8(255, 255, 255))
	button.add_theme_color_override("font_pressed_color", INK)
	for style in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for style_name in ["normal", "hover", "pressed"]:
		var style: = StyleBoxFlat.new()
		style.bg_color = Color8(73, 64, 52) if style_name == "normal" else Color8(89, 78, 61)
		style.border_color = Color8(130, 117, 92)
		style.set_border_width_all(1)
		style.content_margin_left = 6
		button.add_theme_stylebox_override(style_name, style)
	button.custom_minimum_size = Vector2(0, 19)
	button.pressed.connect(callback)
	return button


func _scroll(rect: Rect2) -> ScrollContainer:
	var container: = ScrollContainer.new()
	container.position = rect.position
	container.size = rect.size
	container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(container)
	var bar: = container.get_v_scroll_bar()
	for name in ["increment", "decrement", "increment_highlight", "decrement_highlight", "increment_pressed", "decrement_pressed"]:
		bar.add_theme_icon_override(name, Win.sprite("skill_guide_down" if name.begins_with("increment") else "skill_guide_up"))
	for name in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		var style: = StyleBoxTexture.new()
		style.texture = Win.sprite("skill_guide_track" if name.begins_with("scroll") else "skill_guide_thumb")
		style.set_texture_margin_all(5 if not name.begins_with("scroll") else 0)
		bar.add_theme_stylebox_override(name, style)
	return container


func open_skill(index: int) -> void :
	if index < 0 or index >= guides.size():
		return
	skill = index
	title.text = guides[skill]["name"]
	search.text = ""
	category = "Burning" if index == 11 else "All unlocks"
	for child in categories.get_children():
		child.free()
	_category_buttons.clear()
	var names: = ["All unlocks"]
	for entry in guides[skill]["entries"]:
		if not entry["category"] in names:
			names.append(entry["category"])
	for name in names:
		var button: = _button(name, func():
			category = name
			_refresh())
		categories.add_child(button)
		_category_buttons[name] = button
	category_scroll.scroll_vertical = 0
	_refresh()
	_xp_refresh()
	xp_request.emit(-1, 0)
	_place()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _xp_off() -> bool:
	return skill >= 0 and (xp_mask >> skill) & 1 == 1


func on_xpoff(msg: Dictionary) -> void :
	xp_mask = int(msg.get("mask", 0))
	_xp_refresh()


func _xp_refresh() -> void :
	if xp_button == null:
		return
	xp_button.text = "XP gain: OFF" if _xp_off() else "XP gain: On"
	xp_button.add_theme_color_override("font_color", Color8(255, 80, 60) if _xp_off() else INK)
	xp_button.tooltip_text = ("XP gain is off for this skill: click to turn it back on." if _xp_off() else """Click to stop gaining XP in this skill.
Nothing is lost: turn it back on any time.""")


func _place() -> void :
	scale = Vector2(US.s, US.s)
	position = ((get_viewport_rect().size - SIZE * US.s) * 0.5).round()


func close() -> void :
	visible = false
	search.release_focus()


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _icon(item: int) -> Texture2D:
	var path: = "res://assets/ui/items/%d.png" % item
	var Bundle: = preload("res://asset_bundle.gd")
	if item < 0 or not Bundle.has(path):
		path = "res://assets/ui/skill_%s.png" % String(guides[skill]["name"]).to_lower()
	if not _icons.has(path):
		var image: = Bundle.image(path)
		_icons[path] = ImageTexture.create_from_image(image) if image != null else null
	return _icons[path]


func _refresh() -> void :
	if skill < 0:
		return
	for child in list.get_children():
		child.free()
	shown.clear()
	var query: = search.text.strip_edges().to_lower()
	for entry in guides[skill]["entries"]:
		if category != "All unlocks" and category != entry["category"]:
			continue
		if not query.is_empty() and not query in String(entry["text"]).to_lower() and query != str(int(entry["level"])):
			continue
		shown.append(entry)
		var text: = ("Members: " if entry["members"] else "") + String(entry["text"])
		var row: = Control.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(row)
		var level_label: = _label(str(int(entry["level"])), Rect2(0, 4, 24, 22))
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		remove_child(level_label)
		row.add_child(level_label)
		var icon: = TextureRect.new()
		icon.texture = _icon(int(entry["item"]))
		icon.position = Vector2(28, 1)
		icon.size = Vector2(36, 32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var label: = _label("", Rect2(68, 4, 234, 0))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = text
		label.size = Vector2(234, 0)

		var height: = maxf(28, label.get_minimum_size().y)
		label.size = Vector2(234, height)
		row.custom_minimum_size = Vector2(308, height + 6)
		remove_child(label)
		row.add_child(label)
	if shown.is_empty():
		var empty: = _label("No matching unlocks.", Rect2(0, 0, 294, 32))
		remove_child(empty)
		list.add_child(empty)
	subtitle.text = category
	title.text = "%s - %s%s" % [guides[skill]["name"], category, " (Members Only)" if skill in [15, 16, 17, 18, 19, 21, 22, 23] else ""]
	scroll.scroll_vertical = 0
	for name in _category_buttons:
		_category_buttons[name].add_theme_color_override("font_color", Color.WHITE if name == category else INK)

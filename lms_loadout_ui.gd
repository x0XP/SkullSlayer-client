extends Control







signal command(line: String)

const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(500, 330)
const TITLE_BAR: = 28.0
const ORANGE: = Color("ff981f")
const WHITE: = Color(1, 1, 1)
const BLACK: = Color(0, 0, 0)
const PANEL: = Color(0.16, 0.14, 0.11, 0.55)
const EDGE: = Color(0.33, 0.29, 0.22)
const KITS: = ["Max/Med kit", "Zerker kit", "1 Def Pure kit"]
const BOOKS: = ["Standard spellbook", "Ancient Magicks", "Lunar spellbook"]
const LEFT: = Rect2(8, 60, 156, 240)
const MIDDLE: = Rect2(170, 60, 160, 240)
const RIGHT: = Rect2(336, 60, 156, 240)
const CELL: = Vector2(40, 33)

const WORN_AT: = {0: Vector2(60, 6), 1: Vector2(16, 44), 2: Vector2(60, 44), 13: Vector2(104, 44), 3: Vector2(16, 82), 
	4: Vector2(60, 82), 5: Vector2(104, 82), 7: Vector2(60, 120), 9: Vector2(16, 158), 10: Vector2(60, 158), 12: Vector2(104, 158)}
const LINKS: = [[0, 10], [1, 13], [3, 5], [3, 9], [5, 12]]
const WORN_NAMES: = {0: "Head", 1: "Cape", 2: "Neck", 13: "Ammo", 3: "Weapon", 4: "Body", 5: "Shield", 7: "Legs", 9: "Hands", 
	10: "Feet", 12: "Ring"}

var main: Node3D
var _build: = 0
var _preferred: = 0
var _choices: Array = []
var _inventory: Array = []
var _worn: = {}
var _tabs: Array = []
var _slots: = {}
var _book: OptionButton
var _list: VBoxContainer
var _prefer: Button
var _tex_cache: = {}
var _dragging: = false
var _drag_offset: = Vector2.ZERO
var _holders: = {}
var _bin: Control
var _press: = {}
var _drag_icon: TextureRect


func _ready() -> void :
	visible = false
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	preload("res://polished_ui.gd").frame(self, SIZE, "Last Man Standing — Loadouts", close, SIZE.y - 28)
	var header: = Control.new()
	header.size = Vector2(SIZE.x - 32, TITLE_BAR)
	header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	header.gui_input.connect(_drag_input)
	add_child(header)
	for i in KITS.size():
		var tab: = Button.new()
		tab.position = Vector2(8 + i * 162, 34)
		tab.size = Vector2(158, 24)
		tab.focus_mode = Control.FOCUS_NONE
		_style_button(tab)
		tab.pressed.connect( func(): command.emit("say /lms loadout %d" % i))
		add_child(tab)
		_tabs.append(tab)
	for r in [LEFT, MIDDLE, RIGHT]:
		add_child(_panel(r))
	_build_worn()
	_build_bin()
	_build_inventory()
	_build_list()
	var footer: = _label("You will receive these items when a game begins.", ORANGE)
	footer.position = Vector2(0, SIZE.y - 24)
	footer.size = Vector2(SIZE.x, 18)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(footer)


func _panel(r: Rect2) -> Control:
	var p: = Panel.new()
	var sb: = preload("res://polished_ui.gd").box(false, true)
	p.add_theme_stylebox_override("panel", sb)
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_worn() -> void :
	for link in LINKS:
		var a: Vector2 = WORN_AT[link[0]] + LEFT.position + Vector2(17, 17)
		var b: Vector2 = WORN_AT[link[1]] + LEFT.position + Vector2(17, 17)
		var line: = ColorRect.new()
		line.color = Color(0.2, 0.18, 0.15)
		line.position = Vector2(minf(a.x, b.x), minf(a.y, b.y))
		line.size = Vector2(absf(b.x - a.x), absf(b.y - a.y)) + Vector2(2, 2)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
	for slot in WORN_AT:
		var plate: = NinePatchRect.new()
		plate.texture = _sprite("stat_plate")
		for side in ["left", "right", "top", "bottom"]:
			plate.set("patch_margin_" + side, 7)
		plate.modulate = Color(0.78, 0.78, 0.78)
		plate.position = WORN_AT[slot] + LEFT.position
		plate.size = Vector2(36, 36)
		add_child(plate)
		_slot(plate, "eq%d" % slot, Vector2(0, 2))


func _build_bin() -> void :
	var bin: = Control.new()
	bin.position = LEFT.position + Vector2(6, 200)
	bin.size = Vector2(LEFT.size.x - 12, 34)
	bin.tooltip_text = "Drag items here to discard them."
	add_child(bin)
	_bin = bin
	var icon: = TextureRect.new()
	icon.texture = _sprite("close_buttons_0")
	icon.position = Vector2(2, 4)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bin.add_child(icon)
	var text: = _label("Drag items here to\ndiscard them.", ORANGE, 12)
	text.position = Vector2(34, 0)
	bin.add_child(text)


func _build_inventory() -> void :
	for i in 28:
		var cell: = Control.new()
		cell.position = MIDDLE.position + Vector2(2 + (i % 4) * CELL.x, 3 + (i / 4) * CELL.y)
		cell.size = CELL
		add_child(cell)
		_slot(cell, "inv%d" % i, Vector2(4, 1))



func _slot(holder: Control, key: String, icon_at: Vector2) -> void :
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	var icon: = TextureRect.new()
	icon.position = icon_at
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(icon)
	_slots[key] = icon
	_holders[key] = holder
	holder.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed and _item_at(key) > 0:
			_pick_up(key, _item_at(key))
			holder.accept_event())


func _build_list() -> void :
	_book = OptionButton.new()
	_book.position = RIGHT.position + Vector2(4, 4)
	_book.size = Vector2(RIGHT.size.x - 8, 22)
	_book.focus_mode = Control.FOCUS_NONE
	_book.fit_to_longest_item = false
	_book.clip_text = true
	_style_button(_book)
	for i in BOOKS.size():
		_book.add_item(BOOKS[i], i)
	_book.item_selected.connect( func(index: int): command.emit("say /lms book %d %d" % [_build, index]))
	add_child(_book)
	var scroll: = ScrollContainer.new()
	scroll.position = RIGHT.position + Vector2(2, 30)
	scroll.size = Vector2(RIGHT.size.x - 4, RIGHT.size.y - 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = RIGHT.size.x - 18
	_list.add_theme_constant_override("separation", 0)
	scroll.add_child(_list)
	_prefer = Button.new()
	_prefer.position = RIGHT.position + Vector2(4, RIGHT.size.y - 27)
	_prefer.size = Vector2(RIGHT.size.x - 8, 22)
	_prefer.focus_mode = Control.FOCUS_NONE
	_prefer.tooltip_text = "The kit you would like when a game assigns them (the most wanted kit is the most likely)."
	_style_button(_prefer)
	_prefer.pressed.connect( func(): command.emit("say /lms prefer %d" % _build))
	add_child(_prefer)



func _list_row(entry: Array) -> Control:
	var id: = int(entry[0])
	var row: = Control.new()
	row.custom_minimum_size = Vector2(RIGHT.size.x - 26, 34)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = str(entry[1])
	var icon: = TextureRect.new()
	icon.texture = main.items_ui.icon_for(id, 1) if main != null and main.items_ui != null else null
	icon.position = Vector2(2, 1)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var name: = _label(str(entry[1]), ORANGE, 14)
	name.position = Vector2(40, 8)
	name.size = Vector2(row.custom_minimum_size.x - 42, 18)
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name)
	row.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_pick_up("list", id)
			row.accept_event())
	row.mouse_entered.connect( func(): name.modulate = WHITE * 1.3)
	row.mouse_exited.connect( func(): name.modulate = WHITE)
	return row






func _pick_up(from: String, id: int) -> void :
	_press = {"from": from, "id": id, "at": get_local_mouse_position()}


func _drag_move() -> void :
	var at: = get_local_mouse_position()
	if _drag_icon == null:
		if at.distance_to(_press["at"]) < 6.0:
			return
		_drag_icon = TextureRect.new()
		_drag_icon.texture = main.items_ui.icon_for(int(_press["id"]), 1)
		_drag_icon.modulate = Color(1, 1, 1, 0.85)
		_drag_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_drag_icon.z_index = 10
		add_child(_drag_icon)
		var source = _slots.get(_press["from"])
		if source != null:
			(source as TextureRect).modulate = Color(1, 1, 1, 0.3)
	_drag_icon.position = at - (_drag_icon.texture.get_size() if _drag_icon.texture != null else Vector2(32, 32)) * 0.5



func _let_go() -> void :
	var held: = _press
	_press = {}
	var dragged: = _drag_icon != null
	if dragged:
		_drag_icon.queue_free()
		_drag_icon = null
		var source = _slots.get(held["from"])
		if source != null:
			(source as TextureRect).modulate = Color(1, 1, 1, 1)
	var from: = str(held["from"])
	if not dragged:
		if from == "list":
			_add(int(held["id"]))
		else:
			_discard(from)
		return
	var mouse: = get_global_mouse_position()
	if _bin.get_global_rect().has_point(mouse):
		if from != "list":
			_discard(from)
		return
	for key in _holders:
		if (_holders[key] as Control).get_global_rect().has_point(mouse):
			_drop(key, {"from": from, "id": held["id"]})
			return




func _drop(key: String, data: Dictionary) -> void :
	var from: = str(data.get("from", ""))
	if from == key:
		return
	if from == "list":
		command.emit("say /lms edit %d %s %d" % [_build, key, int(data["id"])])
	elif from.begins_with("inv") and key.begins_with("inv"):
		command.emit("say /lms swap %d %s %s" % [_build, from.substr(3), key.substr(3)])
	elif from.begins_with("eq") and key.begins_with("eq"):
		return
	else:
		command.emit("say /lms move %d %s %s" % [_build, from, key])


func _discard(key: String) -> void :
	if _item_at(key) > 0:
		command.emit("say /lms edit %d %s 0" % [_build, key])


func _add(id: int) -> void :
	var free: = -1
	for i in _inventory.size():
		if int(_inventory[i]) == 0:
			free = i
			break
	if free < 0:
		if main != null and main.chat != null:
			main.chat.add_message("Your load-out has no free inventory space.")
		return
	command.emit("say /lms edit %d inv%d %d" % [_build, free, id])


func _item_at(key: String) -> int:
	if key.begins_with("inv"):
		var i: = int(key.substr(3))
		return int(_inventory[i]) if i < _inventory.size() else 0
	return int(_worn.get(int(key.substr(2)), 0))





func on_loadout(msg: Dictionary) -> void :
	_build = int(msg.get("build", 0))
	_preferred = int(msg.get("preferred", 0))
	_choices = msg.get("choices", [])
	_inventory = msg.get("inventory", [])
	_worn = {}
	var worn: Dictionary = msg.get("worn", {})
	for k in worn:
		_worn[int(k)] = int(worn[k])
	for i in _tabs.size():
		var tab: Button = _tabs[i]
		tab.text = KITS[i]
		tab.disabled = i == _build
	var book: = int(msg.get("book", 1))
	_book.select(book)
	_book.set_item_disabled(2, _build == 2)
	_prefer.text = "Preferred kit" if _preferred == _build else "Prefer this kit"
	_prefer.disabled = _preferred == _build
	for key in _slots:
		var id: = _item_at(key)
		var icon: TextureRect = _slots[key]
		icon.texture = main.items_ui.icon_for(id, 1) if id > 0 else null
		var holder: = icon.get_parent() as Control
		holder.tooltip_text = main.items_ui.item_name(id) if id > 0 else (WORN_NAMES.get(int(key.substr(2)), "") if key.begins_with("eq") else "")
	for c in _list.get_children():
		c.queue_free()
	for entry: Array in _choices:
		_list.add_child(_list_row(entry))
	if not visible:
		open()




func is_open() -> bool:
	return visible


func open() -> void :
	var viewport: = get_viewport_rect().size
	scale = Vector2.ONE * preload("res://ui_scale.gd").window(viewport, SIZE)
	position = ((viewport - SIZE * scale) * 0.5).round()
	visible = true


func close() -> void :
	_dragging = false
	if _drag_icon != null:
		_drag_icon.queue_free()
		_drag_icon = null
	_press = {}
	visible = false


func _drag_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_drag_offset = get_global_mouse_position() - global_position
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var limit: = (get_viewport_rect().size - SIZE * scale).max(Vector2.ZERO)
		global_position = (get_global_mouse_position() - _drag_offset).clamp(Vector2.ZERO, limit).round()
		accept_event()


func _input(event: InputEvent) -> void :
	if not _press.is_empty():
		if event is InputEventMouseMotion:
			_drag_move()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_let_go()
			get_viewport().set_input_as_handled()
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()




func _label(text: String, color: Color, px: = 16) -> Label:
	var l: = Label.new()
	l.set_meta("no_pixel_aa", true)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.text = text
	var s: = LabelSettings.new()
	s.font = UiFont.get_font("b12" if px >= 16 else "p11")
	s.font_size = px
	s.font_color = color
	s.shadow_color = BLACK
	s.shadow_offset = Vector2(1, 1)
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l



func _style_button(b: Control) -> void :
	preload("res://polished_ui.gd").button(b)


func _sprite(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name))
		_tex_cache[name] = ImageTexture.create_from_image(img) if img != null else null
	return _tex_cache[name]

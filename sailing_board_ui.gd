extends CanvasLayer




signal closed
signal command(line: String)

const OsrsWindow: = preload("res://osrs_window.gd")
const UiStyle: = preload("res://ui_style.gd")
const SIZE: = Vector2(868, 500)
const POSTER: = Vector2(180, 188)
const GAP: = 12.0
const PAPER: = Color8(221, 206, 168)
const PAPER_HOVER: = Color8(238, 225, 190)
const INK: = Color8(66, 47, 26)
const WOOD: = Color8(98, 83, 56)
const WOOD_DARK: = Color8(54, 43, 28)
const MET: = Color8(255, 255, 255)

var _panel: Control
var _title: Label
var _slots: Label
var _grid: Control
var _detail: Control
var _hover: Label
var _data: = {}
var _info: = {}


const HINT: = "Click a poster to accept it, right-click for the details."

func _ready() -> void :
	layer = 112
	visible = false
	var f: = FileAccess.open("res://assets/ui/sailing_board.json", FileAccess.READ)
	if f != null:
		_info = JSON.parse_string(f.get_as_text())
	var root: = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", _box(WOOD, WOOD_DARK, 4))
	_panel.size = SIZE
	root.add_child(_panel)
	for x in [0.0, SIZE.x - 30.0]:
		var roller: = Panel.new()
		roller.add_theme_stylebox_override("panel", _box(WOOD_DARK, Color8(30, 24, 16), 2))
		roller.position = Vector2(x, 0)
		roller.size = Vector2(30, SIZE.y)
		_panel.add_child(roller)
	_title = UiStyle.label("", "heading", UiStyle.GOLD)
	_title.position = Vector2(48, 12)
	_title.size = Vector2(SIZE.x - 96 - 150, 30)
	_title.clip_text = true
	_panel.add_child(_title)
	_slots = UiStyle.label("", "body", UiStyle.TEXT)
	_slots.position = Vector2(SIZE.x - 48 - 190, 16)
	_slots.size = Vector2(150, 24)
	_slots.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_slots.clip_text = true
	_panel.add_child(_slots)
	var close_button: = Button.new()
	close_button.text = "X"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.position = Vector2(SIZE.x - 48 - 24, 12)
	close_button.size = Vector2(28, 28)
	UiStyle.apply(close_button, "body")
	close_button.pressed.connect(close)
	_panel.add_child(close_button)
	_grid = Control.new()
	_grid.position = Vector2(48, 50)
	_grid.size = Vector2(SIZE.x - 96, SIZE.y - 100)
	_panel.add_child(_grid)
	_detail = Control.new()
	_detail.position = _grid.position
	_detail.size = _grid.size
	_detail.visible = false
	_panel.add_child(_detail)
	_hover = UiStyle.label("", "body", UiStyle.TEXT)
	_hover.position = Vector2(48, SIZE.y - 42)
	_hover.size = Vector2(SIZE.x - 96, 26)
	_hover.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hover.clip_text = true
	_hover.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_panel.add_child(_hover)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _box(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var b: = StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(width)
	b.set_corner_radius_all(3)
	return b


func _layout() -> void :
	var viewport: = get_viewport().get_visible_rect().size
	var k: float = preload("res://ui_scale.gd").window(viewport, SIZE, 30.0)
	_panel.scale = Vector2(k, k)
	_panel.position = (viewport - SIZE * k) / 2


func is_open() -> bool:
	return visible


func close() -> void :
	if not visible:
		return
	visible = false
	command.emit("say /sail board close")
	closed.emit()



func on_board(msg: Dictionary) -> void :
	var was_detail: = _detail.visible
	var open_id: = int(_detail.get_meta("task", -1)) if was_detail else -1
	_data = msg
	_title.text = "%s notice board" % str(msg.get("port", ""))
	var slots: Array = msg.get("slots", [0, 1])
	_slots.text = "Tasks: %d/%d" % [int(slots[0]), int(slots[1])]
	_hover.text = HINT
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill_grid()
	_detail.visible = false
	_hover.visible = true
	_grid.visible = true
	for t: Dictionary in msg.get("tasks", []):
		if open_id >= 0 and int(t["id"]) == open_id:
			_show_detail(t)


func _crest(port: String, size: float) -> TextureRect:
	var tex: = OsrsWindow.sprite(str(_info.get("crests", {}).get(port, ""))) if port != "" else null
	var r: = TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = Vector2(size, size * 1.1)
	r.size = r.custom_minimum_size
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _sprite(key: String, at: Vector2, size: Vector2) -> TextureRect:
	var r: = TextureRect.new()
	r.texture = OsrsWindow.sprite(str(_info.get(key, "")))
	r.position = at
	r.size = size
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _text(text: String, kind: String, colour: Color, rect: Rect2, align: = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: = UiStyle.label(text, kind, colour)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _fill_grid() -> void :
	for c in _grid.get_children():
		c.queue_free()
	var tasks: Array = _data.get("tasks", [])
	var cols: = 4
	var x0: = (_grid.size.x - (POSTER.x * cols + GAP * (cols - 1))) / 2.0
	for i in mini(tasks.size(), 8):
		var at: = Vector2(x0 + (i % cols) * (POSTER.x + GAP), (i / cols) * (POSTER.y + GAP))
		_grid.add_child(_poster(tasks[i], at))


func _poster(t: Dictionary, at: Vector2) -> Control:
	var wanted: = str(t["k"]) == "wanted"
	var met: = int(_data.get("level", 1)) >= int(t["level"])
	var b: = Button.new()
	b.position = at
	b.size = POSTER
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, _box(PAPER, INK, 2))
	b.add_theme_stylebox_override("hover", _box(PAPER_HOVER, UiStyle.EDGE_GOLD, 3))
	b.add_child(_text("WANTED" if wanted else "COURIER", "heading", INK, Rect2(8, 6, POSTER.x - 16, 26)))
	if wanted:
		b.add_child(_sprite("swords", Vector2(40, 40), Vector2(100, 70)))
		b.add_child(_text(str(t.get("creature", "")), "body", INK, Rect2(8, 112, POSTER.x - 16, 22)))
	else:
		b.add_child(_sprite("crate", Vector2(40, 36), Vector2(100, 84)))
		b.add_child(_text("%dx crate" % int(t["amount"]), "body", INK, Rect2(8, 112, POSTER.x - 16, 22)))
	var seal: = _sprite("seal_met" if met else "seal_unmet", Vector2(6, 30), Vector2(40, 40))
	b.add_child(seal)
	b.add_child(_text(str(int(t["level"])), "body", MET, Rect2(6, 40, 40, 20)))

	var from: = _crest(str(t["from"]), 30.0)
	from.position = Vector2(28, 140)
	b.add_child(from)
	if wanted:
		b.add_child(_sprite("swords", Vector2(POSTER.x - 28 - 34, 140), Vector2(34, 34)))
	else:
		b.add_child(_text(">", "heading", INK, Rect2(POSTER.x / 2.0 - 12, 142, 24, 26)))
		var to: = _crest(str(t["to"]), 30.0)
		to.position = Vector2(POSTER.x - 28 - 30, 140)
		b.add_child(to)
	if bool(t.get("accepted", false)):
		var shade: = ColorRect.new()
		shade.color = Color(0.08, 0.06, 0.03, 0.62)
		shade.position = Vector2.ZERO
		shade.size = POSTER
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(shade)
		b.add_child(_text("Accepted", "heading", UiStyle.GOLD, Rect2(8, POSTER.y / 2.0 - 14, POSTER.x - 16, 28)))

	var slots: Array = _data.get("slots", [0, 1])
	var quick: = met and not bool(t.get("accepted", false)) and int(slots[0]) < int(slots[1])
	b.mouse_entered.connect( func(): _hover.text = "%s (Sailing %d): %s" % [str(t["name"]), int(t["level"]), "click to accept, right-click for details" if quick else "click for details"])
	b.mouse_exited.connect( func(): _hover.text = HINT)
	b.gui_input.connect( func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			_show_detail(t)
			b.accept_event())
	b.pressed.connect( func():
		if quick:
			command.emit("say /sail board accept %d" % int(t["id"]))
		else:
			_show_detail(t))
	return b


func _show_detail(t: Dictionary) -> void :
	for c in _detail.get_children():
		c.queue_free()
	_detail.set_meta("task", int(t["id"]))
	_grid.visible = false
	_hover.visible = false
	_detail.visible = true
	var wanted: = str(t["k"]) == "wanted"
	var met: = int(_data.get("level", 1)) >= int(t["level"])
	var w: = _detail.size.x
	_detail.add_child(_sprite("seal_met" if met else "seal_unmet", Vector2(0, 0), Vector2(64, 64)))
	_detail.add_child(_text(str(int(t["level"])), "heading", MET, Rect2(0, 20, 64, 26)))
	_detail.add_child(_text(str(t["name"]), "heading", UiStyle.GOLD, Rect2(80, 4, w - 80, 30), HORIZONTAL_ALIGNMENT_LEFT))
	var need: = "You need Sailing %d." % int(t["level"]) if not met else "Sailing %d: you meet it." % int(t["level"])
	var need_label: = _text(need, "body", UiStyle.OK if met else UiStyle.ERROR, Rect2(80, 38, w - 80, 24), HORIZONTAL_ALIGNMENT_LEFT)
	_detail.add_child(need_label)
	var body: = UiStyle.label(str(t["text"]), "body", UiStyle.HEAD)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(0, 0)
	body.position = Vector2(0, 84)
	body.size = Vector2(w, 110)
	body.max_lines_visible = 5
	body.clip_text = true
	_detail.add_child(body)
	var route_y: = 206.0
	if wanted:
		_detail.add_child(_text("Posted at %s" % str(t["from"]), "body", UiStyle.TEXT, Rect2(60, route_y + 8, w - 60, 24), HORIZONTAL_ALIGNMENT_LEFT))
	else:
		_detail.add_child(_text("%s  >  %s" % [str(t["from"]), str(t["to"])], "body", UiStyle.TEXT, Rect2(60, route_y + 8, w - 60, 24), HORIZONTAL_ALIGNMENT_LEFT))
	var crest: = _crest(str(t["from"]), 40.0)
	crest.position = Vector2(0, route_y)
	_detail.add_child(crest)
	_detail.add_child(_text("Reward: %d Sailing XP and coins." % int(t["xp"]), "body", UiStyle.HEAD, Rect2(0, route_y + 52, w, 24), HORIZONTAL_ALIGNMENT_LEFT))
	var slots: Array = _data.get("slots", [0, 1])
	var taken: = bool(t.get("accepted", false))
	var full: = int(slots[0]) >= int(slots[1])
	var accept: = Button.new()
	accept.text = "Accepted" if taken else "Accept"
	accept.disabled = taken or not met or full
	accept.focus_mode = Control.FOCUS_NONE
	accept.position = Vector2(0, route_y + 96)
	accept.size = Vector2(150, 34)
	UiStyle.apply(accept, "body")
	accept.pressed.connect( func(): command.emit("say /sail board accept %d" % int(t["id"])))
	_detail.add_child(accept)
	if not taken and met and full:
		_detail.add_child(_text("All your task slots are in use.", "body", UiStyle.ERROR, Rect2(164, route_y + 102, w - 164, 24), HORIZONTAL_ALIGNMENT_LEFT))
	var back: = Button.new()
	back.text = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.position = Vector2(w - 150, route_y + 96)
	back.size = Vector2(150, 34)
	UiStyle.apply(back, "body")
	back.pressed.connect( func():
		_detail.visible = false
		_detail.set_meta("task", -1)
		_hover.visible = true
		_grid.visible = true)
	_detail.add_child(back)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _unhandled_input(_event: InputEvent) -> void :
	if visible:
		get_viewport().set_input_as_handled()

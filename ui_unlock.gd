extends Control










const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const Layout: = preload("res://ui_layout.gd")
const Tabs: = preload("res://tabs.gd")
const SNAP: = 8.0
const GOLD: = Color(0.95, 0.71, 0.24)
const GREY: = Color(0.62, 0.64, 0.68)
const BOX_Z: = 60

var groups_cb: Callable
var relayout_cb: Callable
var locked: = true

var _pad: Control
var _hint: Label
var _reset: Button
var _boxes: = {}
var _drag: = ""
var _drag_mouse: = Vector2.ZERO
var _drag_start: = Vector2.ZERO
var _pad_moved: = false
var _pad_hovered: = false
var _marks: Control
var _cue_layer: Control
var _cue: = {}


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad = Control.new()
	_pad.mouse_filter = Control.MOUSE_FILTER_STOP
	_pad.z_index = BOX_Z + 1
	_pad.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pad.draw.connect(_draw_pad)
	_pad.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if locked:
				set_locked(false)
			else:
				_drag = "padlock"
				_drag_mouse = ev.global_position
				_drag_start = _pad.position
				_pad_moved = false
			accept_event())
	_pad.mouse_entered.connect( func():
		_pad_hovered = true
		_update_pad_tooltip()
		_pad.queue_redraw())
	_pad.mouse_exited.connect( func():
		_pad_hovered = false
		_pad.tooltip_text = ""
		_pad.queue_redraw())
	add_child(_pad)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_cue_layer = Control.new()
	_cue_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cue_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cue_layer.draw.connect(_draw_cue)
	add_child(_cue_layer)
	_hint = Label.new()
	_hint.text = "Interface unlocked: drag a gold box to move it. Click the padlock to lock it."
	_hint.add_theme_font_override("font", UiFont.get_font("b12"))
	_hint.add_theme_color_override("font_color", Color.WHITE)
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_hint.add_theme_constant_override("shadow_offset_x", 1)
	_hint.add_theme_constant_override("shadow_offset_y", 1)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	_reset = Button.new()
	_reset.text = "Reset layout"
	_reset.focus_mode = Control.FOCUS_NONE
	_reset.pressed.connect( func():
		Layout.reset()
		_relayout())
	add_child(_reset)
	_apply()


func set_locked(value: bool) -> void :
	locked = value
	Engine.set_meta("ui_unlocked", not value)
	if not locked:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Layout.save()
	_apply()


func pad_size() -> Vector2:
	var side: = 26.0 * US.s * 0.85
	return Vector2(side, side)




func pad_home() -> Vector2:
	return Vector2(308.0 - pad_size().x, maxf(0.0, 28.0 - pad_size().y))


func _place_pad() -> void :
	var vp: = get_viewport().get_visible_rect().size
	_pad.size = pad_size()
	_pad.position = Layout.pos("padlock", pad_home(), _pad.size, vp)
	_hint.position = _pad.position + Vector2(_pad.size.x + 8.0, _pad.size.y * 0.5 - 9.0)
	_reset.position = _hint.position + Vector2(_hint.get_combined_minimum_size().x + 12.0, -4.0)


func _apply() -> void :
	_update_pad_tooltip()
	_pad.queue_redraw()
	_hint.visible = not locked
	_reset.visible = not locked
	_marks.visible = not locked
	_cue_layer.visible = not locked
	_place_pad()
	for k in _boxes:
		(_boxes[k] as Control).visible = not locked
	if not locked:
		_sync()


func _update_pad_tooltip(pointer_mode: = -1) -> void :
	if pointer_mode == -1:
		pointer_mode = Input.mouse_mode
	var pointer_visible: = pointer_mode in [Input.MOUSE_MODE_VISIBLE, Input.MOUSE_MODE_CONFINED]
	var filter: = Control.MOUSE_FILTER_STOP if pointer_visible else Control.MOUSE_FILTER_IGNORE
	if _pad.mouse_filter != filter:
		_pad.mouse_filter = filter
	if not pointer_visible:
		_pad_hovered = false
	var text: = ("Lock the interface" if not locked else "Unlock the interface to move it around") if _pad_hovered else ""
	if _pad.tooltip_text != text:
		_pad.tooltip_text = text


func _relayout() -> void :
	if relayout_cb.is_valid():
		relayout_cb.call()
	_sync()



func _draw_pad() -> void :
	var s: = _pad.size
	var col: = GREY if locked else GOLD
	if _pad.get_global_rect().has_point(get_global_mouse_position()):
		col = col.lightened(0.25)
	var alpha: = 0.7 if locked else 1.0
	col.a = alpha
	var cx: = s.x * 0.5
	var r: = s.x * 0.24
	var top: = s.y * 0.46
	var lift: = 0.0 if locked else s.y * 0.16
	var w: = maxf(2.0, s.x * 0.1)
	var dark: = Color(0.1, 0.1, 0.12, alpha)

	draw_arc_on(_pad, Vector2(cx, top - lift), r, PI, TAU, col, w)
	_pad.draw_line(Vector2(cx + r, top - lift), Vector2(cx + r, top + s.y * 0.06), col, w)
	_pad.draw_line(Vector2(cx - r, top - lift), Vector2(cx - r, top + (s.y * 0.06 if locked else - lift * 0.35)), col, w)

	var body: = StyleBoxFlat.new()
	body.bg_color = col
	body.set_corner_radius_all(int(s.x * 0.1))
	body.border_color = dark
	body.set_border_width_all(1)
	_pad.draw_style_box(body, Rect2(s.x * 0.16, top, s.x * 0.68, s.y * 0.44))
	_pad.draw_circle(Vector2(cx, top + s.y * 0.19), s.x * 0.07, dark)
	_pad.draw_rect(Rect2(cx - s.x * 0.025, top + s.y * 0.2, s.x * 0.05, s.y * 0.14), dark)


func draw_arc_on(c: Control, centre: Vector2, radius: float, from: float, to: float, col: Color, width: float) -> void :
	c.draw_arc(centre, radius, from, to, 20, col, width, true)


func _make_box(group: String, label: String) -> Panel:
	var box: = Panel.new()
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.13)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.mouse_default_cursor_shape = Control.CURSOR_MOVE
	box.z_index = BOX_Z
	var l: = Label.new()
	l.text = label
	l.add_theme_font_override("font", UiFont.get_font("b12"))
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.position = Vector2(5, 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	box.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_drag = group
			_drag_mouse = ev.global_position
			_drag_start = box.position
			accept_event())
	add_child(box)
	return box



func _sync() -> void :
	if locked or not groups_cb.is_valid():
		return
	var groups: Dictionary = groups_cb.call()
	for k in _boxes.keys():
		if not groups.has(k):
			(_boxes[k] as Control).queue_free()
			_boxes.erase(k)
	for k in groups:
		var g: Dictionary = groups[k]
		if not _boxes.has(k):
			_boxes[k] = _make_box(k, str(g["label"]))
		var box: Panel = _boxes[k]
		box.visible = true


		var rect: Rect2 = Layout.placed.get(k, Rect2(g["home"], g["size"]))
		box.position = rect.position
		box.size = rect.size

	var order: = groups.keys()
	order.sort_custom( func(a, b): return (_boxes[a] as Control).size.x * (_boxes[a] as Control).size.y > (_boxes[b] as Control).size.x * (_boxes[b] as Control).size.y)
	for k in order:
		move_child(_boxes[k], get_child_count() - 1)
	move_child(_marks, 0)
	move_child(_cue_layer, get_child_count() - 1)
	move_child(_pad, get_child_count() - 1)
	_place_pad()



func _view() -> Vector2:
	return Tabs.game_view(get_viewport().get_visible_rect().size)




func _anchors(dragging: String, vp: Vector2) -> Array:
	var side: = "side_dock" if Tabs.split_rows else "panel"
	var rows: = [
		["Top left", ["screen", 0.0, 0.0, 0.0], ["screen", 0.0, 0.0, 0.0]], 
		["Top centre", ["screen", 0.5, 0.5, 0.0], ["screen", 0.0, 0.0, 0.0]], 
		["Top right", ["screen", 1.0, 1.0, 0.0], ["screen", 0.0, 0.0, 0.0]], 
		["Bottom left", ["screen", 0.0, 0.0, 0.0], ["screen", 1.0, 1.0, 0.0]], 
		["Bottom centre", ["screen", 0.5, 0.5, 0.0], ["screen", 1.0, 1.0, 0.0]], 
		["Bottom right", ["screen", 1.0, 1.0, 0.0], ["screen", 1.0, 1.0, 0.0]], 
		["Under the minimap", ["orbs", 1.0, 1.0, 0.0], ["orbs", 0.0, 1.0, 0.0]], 
		["Left of the minimap", ["orbs", 1.0, 0.0, 0.0], ["orbs", 0.0, 0.0, 0.0]], 
		["Above the chat", ["chat", 0.0, 0.0, 0.0], ["chat", 1.0, 0.0, 0.0]], 
		["Beside the chat", ["chat", 0.0, 1.0, 0.0], ["chat", 1.0, 1.0, 0.0]], 
		["Above the inventory", [side, 1.0, 1.0, 0.0], [side, 1.0, 0.0, 0.0]], 
		["Left of the inventory", [side, 1.0, 0.0, 0.0], [side, 1.0, 1.0, 0.0]], 
	]
	var out: = []
	for row in rows:
		var to: String = row[1][0]
		if to != "screen" and (to == dragging or not _boxes.has(to) or Layout.depends_on(to, dragging)):
			continue
		var t = Layout.target_rect(to, vp)
		if t == null:
			continue
		var r: Rect2 = t
		var point: = Vector2(r.position.x + r.size.x * float(row[1][2]), r.position.y + r.size.y * float(row[2][2]))
		var mine: = Vector2(float(row[1][1]), float(row[2][1]))
		var probe: = point + Vector2(signf(0.5 - mine.x), signf(0.5 - mine.y)) * 4.0
		var taken: = false
		for k in _boxes:
			var b: Control = _boxes[k]
			if k != dragging and k != "padlock" and b.visible and b.get_rect().has_point(probe):
				taken = true
				break
		if not taken:
			out.append([row[0], row[1], row[2], point, mine])
	return out




func _snap(group: String, p: Vector2, size: Vector2, vp: Vector2) -> Dictionary:
	var pull: = SNAP * US.s
	_cue = {}
	var best: = pull * 2.0
	var hit: Array = []
	for an in _anchors(group, vp):
		var d: float = (p + size * (an[4] as Vector2)).distance_to(an[3])
		if d < best:
			best = d
			hit = an
	if not hit.is_empty():
		_cue = {"lines": [], "anchor": [hit[0], hit[3], hit[4]]}
		return {"pos": (hit[3] as Vector2) - size * (hit[4] as Vector2), "x": hit[1], "y": hit[2]}
	var rects: = {"screen": Rect2(Vector2.ZERO, vp)}
	for k in _boxes:
		var b: Control = _boxes[k]
		if k == group or k == "padlock" or not b.visible or Layout.depends_on(k, group):
			continue
		rects[k] = b.get_rect()
	var d_axis: = [pull, pull]
	var pick: Array = [null, null]
	var near: = [{}, {}]
	for k in rects:
		var r: Rect2 = rects[k]
		for axis in 2:
			var other: = 1 - axis
			var opts: = []
			if k == "screen":
				opts = [[0.0, 0.0], [1.0, 1.0]]
				if axis == 0:
					opts.append([0.5, 0.5])
			else:
				var overlap: bool = p[other] < r.end[other] + pull and p[other] + size[other] > r.position[other] - pull
				var touching: bool = absf(p[other] - r.end[other]) <= pull or absf(p[other] + size[other] - r.position[other]) <= pull
				if overlap:
					opts += [[0.0, 1.0], [1.0, 0.0]]
				if touching:
					opts += [[0.0, 0.0], [1.0, 1.0]]
			for o in opts:
				var at: float = r.position[axis] + r.size[axis] * float(o[1]) - size[axis] * float(o[0])
				var d: = absf(at - p[axis])
				if d > pull:
					continue
				if o[0] == o[1] and ( not near[axis].has(k) or d < absf(float(near[axis][k][3]) - p[axis])):
					near[axis][k] = [k, o[0], o[1], at]
				if d < float(d_axis[axis]):
					d_axis[axis] = d
					pick[axis] = [k, o[0], o[1], at]


	for axis in 2:
		var other: = 1 - axis
		var fl = pick[other]
		if fl != null and fl[0] != "screen" and fl[1] != fl[2] and near[axis].has(fl[0]):
			pick[axis] = near[axis][fl[0]]
	var q: = p
	var rows: Array = [null, null]
	for axis in 2:
		if pick[axis] != null:
			q[axis] = pick[axis][3]
			rows[axis] = [pick[axis][0], pick[axis][1], pick[axis][2], 0.0]
	var lines: = []
	for axis in 2:
		if pick[axis] == null:
			continue
		var pk: Array = pick[axis]
		var r: Rect2 = rects[pk[0]]
		var other: = 1 - axis
		var edge: float = r.position[axis] + r.size[axis] * float(pk[2])
		var a: = q[other]
		var b: = q[other] + size[other]
		if pk[0] != "screen":
			a = minf(a, r.position[other])
			b = maxf(b, r.end[other])

			if rows[other] == null:
				rows[other] = [pk[0], 0.0, 0.0, (q[other] - r.position[other]) / US.s]
		lines.append([Vector2(edge, a), Vector2(edge, b)] if axis == 0 else [Vector2(a, edge), Vector2(b, edge)])
	_cue = {"lines": lines, "anchor": []}
	return {"pos": q, "x": rows[0], "y": rows[1]}



func _draw_mark(c: CanvasItem, point: Vector2, mine: Vector2, bright: bool) -> void :
	var arm: = 12.0 * US.s
	var w: = maxf(2.0, roundf(US.s * 1.5))
	var col: = GOLD.lightened(0.35) if bright else GOLD
	var dir: = Vector2(signf(0.5 - mine.x), signf(0.5 - mine.y))
	var segs: = []
	segs.append([point, point + Vector2(dir.x * arm, 0.0)] if dir.x != 0.0 else [point - Vector2(arm, 0.0), point + Vector2(arm, 0.0)])
	segs.append([point, point + Vector2(0.0, dir.y * arm)] if dir.y != 0.0 else [point - Vector2(0.0, arm), point + Vector2(0.0, arm)])
	for sg in segs:
		c.draw_line(sg[0] + Vector2.ONE, sg[1] + Vector2.ONE, Color(0, 0, 0, 0.9), w)
	for sg in segs:
		c.draw_line(sg[0], sg[1], col, w)


func _draw_marks() -> void :
	if locked or _drag == "" or _drag == "padlock":
		return
	for an in _anchors(_drag, _view()):
		_draw_mark(_marks, an[3], an[4], false)


func _draw_cue() -> void :
	if locked or _drag == "" or _cue.is_empty():
		return
	var w: = maxf(2.0, roundf(US.s * 1.5))
	for ln in _cue.get("lines", []):
		_cue_layer.draw_line(ln[0] + Vector2.ONE, ln[1] + Vector2.ONE, Color(0, 0, 0, 0.9), w)
		_cue_layer.draw_line(ln[0], ln[1], GOLD.lightened(0.35), w)
	var an: Array = _cue.get("anchor", [])
	if an.is_empty():
		return
	_draw_mark(_cue_layer, an[1], an[2], true)
	var font: = UiFont.get_font("b12")
	var text: String = an[0]
	var tw: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var vp: = _view()
	var at: Vector2 = an[1] + Vector2(6.0, -6.0)
	at.x = clampf(at.x, 4.0, vp.x - tw - 4.0)
	at.y = clampf(at.y, 16.0, vp.y - 4.0)
	_cue_layer.draw_string(font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0, 0, 0, 0.95))
	_cue_layer.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)




func test_drag(group: String, delta: Vector2, release: = true) -> void :
	if not _boxes.has(group):
		return
	var box: Control = _boxes[group]
	var c: = box.position + box.size * 0.5
	var down: = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = c
	down.global_position = c
	Input.parse_input_event(down)
	for step in 6:
		var mv: = InputEventMouseMotion.new()
		mv.position = c + delta * (float(step + 1) / 6.0)
		mv.global_position = mv.position
		mv.relative = delta / 6.0
		Input.parse_input_event(mv)
	if not release:
		return
	var up: = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = c + delta
	up.global_position = up.position
	Input.parse_input_event(up)


func _process(_delta: float) -> void :
	_update_pad_tooltip()
	if not locked:
		_sync()
		_pad.queue_redraw()
	else:
		_place_pad()


func _input(event: InputEvent) -> void :
	if _drag == "":
		return
	if event is InputEventMouseMotion:
		var groups: Dictionary = groups_cb.call()
		if not groups.has(_drag):
			_drag = ""
			return
		var g: Dictionary = groups[_drag]
		var context: Dictionary = Layout.contexts.get(_drag, {})
		var vp: Vector2 = context.get("view", _view() if _drag != "padlock" else get_viewport().get_visible_rect().size)
		var rect: Rect2 = Layout.placed.get(_drag, Rect2(g["home"], g["size"]))
		var size: Vector2 = rect.size
		var home: Vector2 = context.get("home", g["home"])
		var target: Vector2 = _drag_start + ((event as InputEventMouseMotion).position - _drag_mouse)
		target = Vector2(
			clampf(target.x, minf(0.0, home.x), maxf(vp.x - size.x, home.x)), 
			clampf(target.y, minf(0.0, home.y), maxf(vp.y - size.y, home.y)))
		if _drag == "padlock" and target.distance_to(_drag_start) > 4.0:
			_pad_moved = true
		if _drag != "padlock":
			var snap: = _snap(_drag, target, size, vp)
			target = snap["pos"]
			Layout.set_attach(_drag, snap["x"], snap["y"])
		Layout.set_off(_drag, (target - home) / US.s)
		_relayout()
		_marks.queue_redraw()
		_cue_layer.queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var click_pad: = _drag == "padlock" and not _pad_moved
		_drag = ""
		_cue = {}
		_marks.queue_redraw()
		_cue_layer.queue_redraw()
		Layout.save()
		if click_pad:
			set_locked(true)
		get_viewport().set_input_as_handled()

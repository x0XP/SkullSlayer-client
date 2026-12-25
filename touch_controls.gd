extends CanvasLayer
















const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const LONG_PRESS: = 0.5
const STILL_PX: = 14.0
const LOOK: = 0.006
const ART: = 4
const USE_TEXT_SECS: = 0.3
const ORBS: = [["attack", "orb_filler_1", "orb_icon_6", 4, "Attack"], ["special", "orb_filler_8", "orb_icon_7", 4, "Special"], 
	["dodge", "orb_filler_17", "options_icons_11", 3, "Dodge"], ["jump", "orb_filler_15", "emotes_16", 2, "Jump"], 
	["interact", "orb_filler_4", "HAND", 4, "Use"], ["lock_on", "orb_filler_0", "orb_icon_18", 4, "Lock on"], 
	["sprint", "orb_filler_3", "orb_icon_3", 4, "Sprint"]]
const TOUCH_DEVICE: = -7

var main: Node
var _stick: Control
var _knob_at: = Vector2.ZERO
var _stick_finger: = -1
var _buttons: Array = []
var _names: = {}
var _use_t: = 0.0
var _looks: = {}
var _chat_at: = -1
var _keyboard: = 0.0
var _press: = {}
var _mouse_finger: = -1
var _held_back: = false
var _no_release: = false
var _claimed: = {}



var _own_mouse: = OS.has_feature("android")



var _button_frame: = -1
var _stick_home: = Vector2.ZERO
var _button_took: = false
var _took_button: BaseButton = null
var _scroll: ScrollContainer = null


func setup(m: Node) -> void :
	main = m
	layer = 0
	main.player.touch_play = true
	if not OS.has_feature("android"):
		Input.emulate_touch_from_mouse = true
	Input.emulate_mouse_from_touch = not _own_mouse
	if _own_mouse:
		for b in get_tree().root.find_children("*", "BaseButton", true, false):
			_watch_button(b)
		get_tree().node_added.connect(_watch_button)
	_stick = _orb_control(_orb("orb_filler_0", "", 1))
	add_child(_stick)
	_stick.gui_input.connect(_stick_input)
	_stick.draw.connect(_draw_knob)
	for b in ORBS:
		var c: = _orb_control(_orb(b[1], b[2], b[3]))
		add_child(c)
		c.gui_input.connect(_button_input.bind(c, b[0]))
		_buttons.append([c, b[0]])
		var l: = UiStyle.label(b[4], "label", UiStyle.HEAD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		c.add_child(l)
		_names[b[0]] = l
	get_viewport().size_changed.connect(_layout)
	_layout()
	if main.chat != null:
		main.chat.touch_typing()
		main.chat.set_open.call_deferred(false)



func _layout() -> void :
	var s: = get_viewport().get_visible_rect().size
	var unit: = maxf(1.0, round(s.y / 270.0))
	var place: = func(c: Control, scale: int, fx: float, fy: float):
		c.size = Vector2(35, 34) * unit * scale / 3.0
		c.position = Vector2(s.x * fx, s.y * fy) - c.size * 0.5
	place.call(_stick, 7, 0.106, 0.693)
	_stick_home = _stick.position
	var at: = {"attack": [0.912, 0.73], "special": [0.814, 0.846], "dodge": [0.824, 0.631], "jump": [0.74, 0.74], "interact": [0.912, 0.509], "lock_on": [0.824, 0.435], 
		"sprint": [0.739, 0.531]}
	var sizes: = {"attack": 5, "special": 3, "dodge": 3, "jump": 3, "interact": 3, "lock_on": 3, "sprint": 3}
	for b in _buttons:
		place.call(b[0], sizes[b[1]], at[b[1]][0], at[b[1]][1])
		var l: Label = _names[b[1]]
		UiStyle.apply(l, "label", US.s)
		var w: float = b[0].size.x * (2.6 if b[1] == "interact" else 1.2)
		l.size = Vector2(w, l.get_line_height())
		l.position = Vector2((b[0].size.x - w) * 0.5, b[0].size.y - l.size.y * 0.45)




func _stick_input(ev: InputEvent) -> void :
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_claimed[ev.index] = true
		if ev.pressed and _stick_finger < 0:
			_stick_finger = ev.index
			_steer(ev.position)
		elif not ev.pressed and ev.index == _stick_finger:
			_stick_finger = -1
			_knob_at = Vector2.ZERO
			main.player.synthetic_input = Vector2.ZERO
			main.player.use_synthetic = false
			_stick.queue_redraw()
		_stick.accept_event()
	elif ev is InputEventScreenDrag and ev.index == _stick_finger:
		_steer(ev.position)
		_stick.accept_event()
	elif ev is InputEventMouseButton or ev is InputEventMouseMotion:
		_stick.accept_event()


func _steer(local: Vector2) -> void :
	var r: = _stick.size.x * 0.5
	var v: = (local - _stick.size * 0.5) / (r * 0.75)
	if v.length() > 1.0:
		v = v.normalized()
	_knob_at = v
	main.player.use_synthetic = true
	main.player.synthetic_input = Vector2(v.x, - v.y) if v.length() > 0.12 else Vector2.ZERO
	_stick.queue_redraw()


func _draw_knob() -> void :
	var t: Texture2D = _stick.get_meta("knob")
	var r: = _stick.size.x * 0.5
	var k: = _stick.size * 0.3
	var c: = _stick.size * 0.5 + _knob_at * r * 0.45
	_stick.draw_texture_rect(t, Rect2(c - k * 0.5, k), false)




func _button_input(ev: InputEvent, c: Control, action: String) -> void :
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_claimed[ev.index] = true
		c.modulate = Color(0.7, 0.7, 0.7) if ev.pressed else Color.WHITE
		if action == "interact":
			if ev.pressed and main.online and (main.aim == null or not main.aim.pick()):
				main.world_act.take_nearest()
		else:
			main.player.touch_action(action, ev.pressed)
	c.accept_event()




func _unhandled_input(ev: InputEvent) -> void :
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_looks[ev.index] = ev.position
		else:
			_looks.erase(ev.index)
	elif ev is InputEventScreenDrag and _looks.has(ev.index):
		var before: Vector2 = _looks[ev.index]
		_looks[ev.index] = ev.position
		if _looks.size() >= 2:
			var other: Vector2 = Vector2.ZERO
			for k in _looks:
				if k != ev.index:
					other = _looks[k]
			var d0: float = before.distance_to(other)
			var d1: float = (ev.position as Vector2).distance_to(other)
			if d0 > 1.0 and d1 > 1.0:
				var p = main.player
				p.cam_distance = clampf(p.cam_distance * d0 / d1, p.CAM_ZOOM_MIN, p.CAM_ZOOM_MAX)
		else:
			var p = main.player
			p.cam_yaw -= ev.relative.x * LOOK
			p.cam_pitch = clampf(p.cam_pitch + ev.relative.y * LOOK, p.cam_pitch_min, 1.25)


func _input(ev: InputEvent) -> void :
	if ev is InputEventScreenTouch and ev.pressed and main.chat != null and main.chat.is_typing() and not main.chat.prompting() and not Rect2(main.chat.position, main.chat.block_size()).has_point(ev.position):
		main.chat.stop_typing()
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_finger_down.call_deferred(ev.index, ev.position)
		else:
			_finger_up.call_deferred(ev.index, ev.position, ev.canceled)
	elif ev is InputEventScreenDrag and ev.index == _mouse_finger:
		var moved: bool = not _press.is_empty() and ev.position.distance_to(_press["at"]) > STILL_PX
		if moved and _held_back:
			_held_back = false
			_scroll = _list_under(_press["at"])
			if _scroll != null:
				_no_release = true
				if _button_took and is_instance_valid(_took_button) and not _took_button.disabled:
					_took_button.disabled = true
					_took_button.disabled = false
			elif _button_took:
				_no_release = true
			else:
				_mouse_button(MOUSE_BUTTON_LEFT, true, _press["at"])
		if moved:
			_press = {}
		if _scroll != null and is_instance_valid(_scroll):
			_scroll.scroll_vertical -= int(round(ev.relative.y))
			_scroll.scroll_horizontal -= int(round(ev.relative.x))
		elif _own_mouse and not _held_back and not _no_release:
			_mouse_move(ev.position, MOUSE_BUTTON_MASK_LEFT)


func _watch_button(n: Node) -> void :
	if n is BaseButton and not n.button_down.is_connected(_on_button_down):
		n.button_down.connect(_on_button_down.bind(n))


func _on_button_down(b: BaseButton) -> void :
	if _held_back and _button_took:
		return
	_button_frame = Engine.get_process_frames()
	_took_button = b



func _finger_down(index: int, at: Vector2) -> void :
	if _claimed.has(index) or _mouse_finger >= 0:
		return
	_mouse_finger = index
	_press = {"at": at, "t": 0.0, "fired": false}
	_scroll = null
	if _own_mouse:
		_mouse_move(at, 0)
		_held_back = true
		_no_release = false
		_button_took = _button_frame == Engine.get_process_frames()


func _finger_up(index: int, at: Vector2, canceled: bool) -> void :
	_claimed.erase(index)
	if index != _mouse_finger:
		return
	_mouse_finger = -1
	_press = {}
	_scroll = null
	if not _own_mouse or _no_release:
		_no_release = false
		return
	if _held_back:
		_held_back = false
		if canceled or _button_took:
			return
		_mouse_button(MOUSE_BUTTON_LEFT, true, at)
	_mouse_button(MOUSE_BUTTON_LEFT, false, at, canceled)




func _list_under(at: Vector2) -> ScrollContainer:
	var n: Node = _took_button if _button_took and is_instance_valid(_took_button) else get_viewport().gui_get_hovered_control()
	if n is Range or n is LineEdit or n is TextEdit:
		return null
	while n != null:
		if n is ScrollContainer and n.is_visible_in_tree():
			var sc: = n as ScrollContainer
			if sc.get_v_scroll_bar().max_value > sc.size.y + 1.0 or sc.get_h_scroll_bar().max_value > sc.size.x + 1.0:
				return sc
		n = n.get_parent()
	return null


func _mouse_move(at: Vector2, mask: int) -> void :
	var m: = InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = at - get_viewport().get_mouse_position()
	m.button_mask = mask
	m.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(m)


func _mouse_button(button: MouseButton, down: bool, at: Vector2, canceled: = false) -> void :
	var mb: = InputEventMouseButton.new()
	mb.button_index = button
	mb.pressed = down
	mb.canceled = canceled
	mb.position = at
	mb.global_position = at
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if down and button == MOUSE_BUTTON_LEFT else 0
	mb.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(mb)


func _process(delta: float) -> void :
	var stick_y: = _stick_home.y
	if main.chat != null and main.chat.open and main.chat.is_visible_in_tree() and main.chat.position.x < _stick_home.x + _stick.size.x:
		stick_y = minf(stick_y, main.chat.position.y - _stick.size.y - 8.0)
	_stick.position.y = maxf(0.0, stick_y)
	_stick.visible = _keyboard <= 0.0
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var panel_open: bool = str(main.current_page) != ""
	for b in _buttons:
		if (b[0] as Control).visible == panel_open:
			(b[0] as Control).visible = not panel_open
			if panel_open:
				(b[0] as Control).modulate = Color.WHITE
				if b[1] != "interact":
					main.player.touch_action(b[1], false)
	_use_t -= delta
	if _use_t <= 0.0 and not panel_open and main.online:
		_use_t = USE_TEXT_SECS
		var does: String = main.hud.use_text()
		var hand: Label = _names["interact"]
		hand.text = does if does != "" else "Use"
		hand.add_theme_color_override("font_color", UiStyle.GOLD if does != "" else UiStyle.MUTED)
	_lift_chat()
	if not _press.is_empty() and not _press["fired"]:
		_press["t"] += delta
		if _press["t"] >= LONG_PRESS:
			_press["fired"] = true
			if _held_back:
				_held_back = false
				_no_release = true
			for down in [true, false]:
				_mouse_button(MOUSE_BUTTON_RIGHT, down, _press["at"])






func _lift_chat() -> void :
	var typing: bool = main.chat != null and main.chat.is_typing()
	var kb: = float(DisplayServer.virtual_keyboard_get_height()) if typing and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0
	if typing and kb <= 0.0 and _keyboard > 0.0 and not main.chat.prompting():
		main.chat.stop_typing()
		typing = false
	var on_top: bool = typing and (kb > 0.0 or main.chat.prompting())
	if on_top != (main.chat.z_index > 0):
		var layer: Node = main.chat.get_parent()
		if on_top:
			_chat_at = main.chat.get_index()
			layer.move_child(main.chat, -1)
		elif _chat_at >= 0:
			layer.move_child(main.chat, mini(_chat_at, layer.get_child_count() - 1))
		main.chat.z_index = 100 if on_top else 0
	if kb != _keyboard:
		_keyboard = kb
		var s: = get_viewport().get_visible_rect().size
		main.chat.place(s)
		if kb > 0.0:
			main.chat.position.y = maxf(0.0, minf(main.chat.position.y, s.y - kb - main.chat.block_size().y))




static func _img(name: String) -> Image:
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/%s.png" % (name if name.begins_with("skill_") else "sprites/" + name)))
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	return img



const HAND_FROM: = [19, 19, 19, 20, 20, 20, 21, 20, 19, 18, 18, 18, 18]
static func _hand() -> Image:
	var src: = _img("options_icons_40")
	if src == null:
		return null
	var out: = src.get_region(Rect2i(18, 10, 14, 20))
	for y in HAND_FROM.size():
		for x in HAND_FROM[y] - 18:
			out.set_pixel(x, y, Color(0, 0, 0, 0))
	return out




static func _orb(filler: String, icon: String, icon_scale: int) -> Image:
	var frame: = _img("orb_frame_0")
	var out: = Image.create(35, 34, false, Image.FORMAT_RGBA8)
	if frame == null:
		return out
	var c: = Vector2(17.0, 17.0)
	for y in 34:
		for x in 35:
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= 17.2:
				out.set_pixel(x, y, frame.get_pixel(x + 22, y))
	var f: = _img(filler)
	if f != null:
		out.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i(5, 4))
	out.resize(35 * ART, 34 * ART, Image.INTERPOLATE_NEAREST)
	var ic: = null if icon == "" else (_hand() if icon == "HAND" else _img(icon))
	if ic != null:
		ic = ic.get_region(ic.get_used_rect())
		ic.resize(ic.get_width() * icon_scale, ic.get_height() * icon_scale, Image.INTERPOLATE_NEAREST)
		out.blend_rect(ic, Rect2i(Vector2i.ZERO, ic.get_size()), Vector2i(18 * ART, 17 * ART) - ic.get_size() / 2)
	return out


func _orb_control(img: Image) -> Control:
	var c: = TextureRect.new()
	c.texture = ImageTexture.create_from_image(img)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.stretch_mode = TextureRect.STRETCH_SCALE
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	var knob: = _img("orb_filler_16")
	if knob != null:
		c.set_meta("knob", ImageTexture.create_from_image(knob))
	return c

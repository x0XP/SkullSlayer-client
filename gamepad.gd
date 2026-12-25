extends Node

















signal controller_active(active: bool)

var _using_pad: = false

const Binds: = preload("res://binds.gd")
const PadBinds: = preload("res://pad_binds.gd")
const US: = preload("res://ui_scale.gd")
const CAM_YAW: = 3.2
const CAM_PITCH: = 1.8
const POINTER: = 950.0
const REPEAT: = 0.12
const BUTTONS: = {"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y, "lb": JOY_BUTTON_LEFT_SHOULDER, 
	"rb": JOY_BUTTON_RIGHT_SHOULDER, "view": JOY_BUTTON_BACK, "start": JOY_BUTTON_START, "l3": JOY_BUTTON_LEFT_STICK, 
	"r3": JOY_BUTTON_RIGHT_STICK, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, 
	"home": JOY_BUTTON_GUIDE, "misc": JOY_BUTTON_MISC1, "touch": JOY_BUTTON_TOUCHPAD, "p1": JOY_BUTTON_PADDLE1, "p2": JOY_BUTTON_PADDLE2, 
	"p3": JOY_BUTTON_PADDLE3, "p4": JOY_BUTTON_PADDLE4}
const HOLD_MENU: = 0.5
const REPEATING: = ["zoom_in", "zoom_out", "scroll_up", "scroll_down", "snap_up", "snap_down", "snap_left", "snap_right"]
const PadSnap: = preload("res://pad_snap.gd")
const PadPage: = preload("res://pad_page.gd")
const SNAPS: = {"snap_up": Vector2.UP, "snap_down": Vector2.DOWN, "snap_left": Vector2.LEFT, "snap_right": Vector2.RIGHT}
const GLOW: = Color("ffff00")

var main: Node
var _held: = {}
var _as: = {}
var _repeat: = {}
var _walking: = false
var _sprint: = false
var _tab_focus: = false
var _cursor_mode: = false
var _pointer: = Vector2(-1, -1)
var _mask: = 0
var _hp: = -1
var _frame: = Rect2()
var _frame_node: WeakRef
var _frame_box: Control
var _rehover: = false
var _press_ms: = 0
var _modal_was: = false
var _menu_scope: Control
var _menu_focused: = false
var _menu_selection: = {}
var _active: = -1
var _held_t: = {}
var _swap_checked: = false
var _cursor: Texture2D


var quick_chat: Control
var quick_menu: Control


func setup(m: Node) -> void :
	main = m
	quick_chat = preload("res://quick_chat_ui.gd").new()
	main.hud_layer.add_child(quick_chat)
	quick_chat.setup(m)
	quick_menu = preload("res://quick_menu_ui.gd").new()
	main.hud_layer.add_child(quick_menu)
	quick_menu.setup(m)
	var layer: = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_frame_box = Control.new()
	_frame_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame_box.draw.connect(_draw_glow)
	layer.add_child(_frame_box)
	if _drawn_pointer():
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/cursor_arrow.png"))
		_cursor = ImageTexture.create_from_image(img) if img != null else null


	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for dev in Input.get_connected_joypads():
		print("Controller connected: #%d %s" % [dev, describe(dev)])


func _on_joy_connection_changed(dev: int, on: bool) -> void :
	print("Controller %s: #%d %s" % ["connected" if on else "gone", dev, describe(dev) if on else ""])



static func describe(dev: int) -> String:
	var known: = Input.is_joy_known(dev)
	return "%s (%s, %s)" % [Input.get_joy_name(dev), "known layout" if known else "UNKNOWN layout: raw axes", Input.get_joy_guid(dev)]



static func report() -> String:
	var out: PackedStringArray = []
	for dev in Input.get_connected_joypads():
		out.append(("* " if dev == PadBinds.active_pad else "") + describe(dev))
	return "; ".join(out)


func _drawn_pointer() -> bool:
	return OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("ios")


func _opt(key: String, fallback: Variant) -> Variant:
	if main.side == null:
		return fallback
	return main.side.settings.get(key, fallback)


func _pad() -> int:
	var pads: = Input.get_connected_joypads()
	if pads.is_empty():
		return -1
	return _active if _active in pads else int(pads[0])


func _set_using_pad(on: bool) -> void :
	if on != _using_pad:
		_using_pad = on
		PadBinds.pad_in_use = on
		if not on:
			PadBinds.layer_down = false
		controller_active.emit(on)



func _input(ev: InputEvent) -> void :
	if _using_pad and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if (ev is InputEventKey or ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.is_pressed():
			_set_using_pad(false)
		elif ev is InputEventMouseMotion and ev.relative.length_squared() > 4.0:
			if _pointer.x < 0.0 or ev.position.distance_to(_pointer) > 3.0:
				_set_using_pad(false)
	if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
		var moved: bool = ev is InputEventJoypadButton and ev.pressed or ev is InputEventJoypadMotion and ev.axis <= JOY_AXIS_RIGHT_Y and absf(ev.axis_value) > 0.6
		if moved and ev.device != _active and ev.device >= 0:
			_active = ev.device
			PadBinds.active_pad = ev.device
			print("Controller in use: #%d %s" % [ev.device, describe(ev.device)])
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and _pointer.x >= 0.0:
		if (ev.position as Vector2).distance_to(_pointer) > 3.0:
			_pointer = Vector2(-1, -1)
			_set_frame(Rect2(), null)


func _stick(d: int, x: JoyAxis, y: JoyAxis) -> Vector2:
	var dead: = clampf(float(_opt("pad_dead", 0.2)), 0.0, 0.9)
	var v: = Vector2(Input.get_joy_axis(d, x), Input.get_joy_axis(d, y))
	if v.length() < maxf(dead, 0.02):
		return Vector2.ZERO
	return v.normalized() * minf(1.0, (v.length() - dead) / (1.0 - dead))




func _send(action: String, pressed: bool) -> void :
	var c: = Binds.code(action)
	if c == 0:
		return
	if c < 0:
		main.player.touch_action(action, pressed)
		return
	_key(c as Key, pressed)


func _tap(action: String) -> void :
	_send(action, true)
	_send(action, false)


func _key(code: Key, pressed: bool, back_only: = false) -> void :
	var k: = InputEventKey.new()
	if back_only:
		k.set_meta(&"pad_back_only", true)
	k.keycode = code
	k.device = InputEvent.DEVICE_ID_EMULATION
	k.physical_keycode = code
	k.pressed = pressed
	Input.parse_input_event(k)


func _click(button: MouseButton, pressed: bool) -> void :
	var at: = _pointer if _pointer.x >= 0.0 else get_viewport().get_mouse_position()
	var mb: = InputEventMouseButton.new()
	mb.button_index = button
	mb.pressed = pressed
	mb.position = at
	mb.global_position = at
	mb.button_mask = (1 << (button - 1)) if pressed else 0
	if button == MOUSE_BUTTON_LEFT or button == MOUSE_BUTTON_RIGHT:
		_mask = (_mask | mb.button_mask) if pressed else (_mask & ~ (1 << (button - 1)))
	mb.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(mb)


func _settings_waiting() -> Control:
	var em = main.get("esc_menu")
	if em == null or not is_instance_valid(em) or not ("settings_win" in em):
		return null
	var sw = em.settings_win
	return sw if sw != null and sw.visible and str(sw.capture).begins_with("pad:") else null



func _pad_page() -> Control:
	var em = main.get("esc_menu")
	if em == null or not is_instance_valid(em) or not ("settings_win" in em):
		return null
	var sw = em.settings_win
	if sw == null or not sw.visible or not bool(sw.get("pad_page")):
		return null
	var pages: Array = sw.find_children("*", "", true, false).filter( func(n): return n.get_script() == PadPage)
	return pages[0] if not pages.is_empty() else null


func cursor_changed(active: bool) -> void :

	if not active:
		_cursor_mode = false
		_tab_focus = false
		_pointer = Vector2(-1, -1)
		_rehover = false
		_set_frame(Rect2(), null)
		if _frame_box != null:
			_frame_box.queue_redraw()


func _menu_buttons(auto: bool, modal: bool) -> bool:
	if main.current_page == "":
		_tab_focus = false
	return _cursor_mode or _tab_focus or _menu_scope != null or (auto and (modal or main.keys.window_open()))


func _sync_menu_focus() -> void :
	var scope: Control = null
	if quick_menu.is_open():
		scope = quick_menu.get("_win") as Control
	elif main.esc_menu != null:
		scope = main.esc_menu.pad_scope()
	if scope == _menu_scope and (scope != null or not _menu_focused):
		return
	if not _menu_focused and scope != null:
		if not _using_pad:
			return
		_menu_selection = {"page": main.current_page, "rect": _frame, "node": _frame_node, "tab": _tab_focus}
	_menu_scope = scope
	_menu_focused = scope != null
	_set_frame(Rect2(), null)
	if scope != null:
		var first: Control = null if quick_menu.is_open() else main.esc_menu.pad_first()
		if first != null:
			_snap_control(first)
		else:
			_snap_to(PadSnap.first(PadSnap.targets(get_tree(), scope)))
	elif not _menu_selection.is_empty():
		var previous: = _menu_selection
		_menu_selection = {}
		var rect: Rect2 = previous.rect
		if previous.page != main.current_page or not rect.has_area():
			return
		var node: Control = previous.node.get_ref() if previous.node != null else null
		if node != null and node.is_visible_in_tree():
			main.keys.set_mouse_free(true)
			_tab_focus = previous.tab
			_snap_control(node)
		elif previous.node == null:
			var target: = PadSnap.under(PadSnap.targets(get_tree()), rect.get_center())
			if not target.is_empty() and target.rect == rect:
				main.keys.set_mouse_free(true)
				_tab_focus = previous.tab
				_snap_to(target)


func _binding_set(set_name: String, slot: String) -> String:
	if slot in ["lb", "rb"] and main.current_page != "" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return "menu"
	return set_name


func _route_look(look: Vector2, delta: float) -> void :
	if look == Vector2.ZERO:
		return
	if _cursor_mode:
		_move_pointer(look, delta)
		return
	var p = main.player
	var free_look: bool = p.cam_style == 2
	var tilt: = look.y * (-1.0 if bool(_opt("pad_inv", false)) else 1.0)
	p.cam_yaw -= look.x * CAM_YAW * float(_opt("pad_camx", 0.5)) * 2.0 * delta
	p.cam_pitch = clampf(p.cam_pitch + tilt * CAM_PITCH * float(_opt("pad_camy", 0.5)) * 2.0 * delta, 
		-1.45 if free_look else p.cam_pitch_min, 1.45 if free_look else 1.25)


func _process(delta: float) -> void :
	if (_cursor_mode or _tab_focus) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		main.keys.cursor_toggled.emit(false)
	if not _swap_checked and main.side != null:
		_swap_checked = true
		if bool(main.side.settings.get("pad_swap", false)):
			PadBinds.put("play", "ls", "stick_camera")
			main.side.settings["pad_swap"] = false
			if main.side.has_method("_save_settings"):
				main.side._save_settings()
	var d: = _pad()
	if d < 0 or main.player == null:
		_set_using_pad(false)
		if _walking:
			_stop_walking()
		_set_frame(Rect2(), null)
		return
	var p = main.player
	var auto: = bool(_opt("pad_auto", true))
	_sync_menu_focus()
	var modal: = PadSnap.modal_shown(get_tree()) != null
	var menus: = _menu_buttons(auto, modal)
	var set_name: = "menu" if menus else "play"
	var typing: bool = get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit


	var walk: = Vector2.ZERO
	var look: = Vector2.ZERO
	for st in [["ls", JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y], ["rs", JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]]:
		var v: = _stick(d, st[1], st[2])
		match PadBinds.action("play", st[0]):
			"stick_walk":
				walk += v
			"stick_camera":
				look += v
	walk = walk.limit_length(1.0)
	look = look.limit_length(1.0)
	if walk != Vector2.ZERO or look != Vector2.ZERO:
		_set_using_pad(true)
	if walk != Vector2.ZERO and not typing:
		_walking = true
		p.use_synthetic = true
		p.synthetic_input = Vector2(walk.x, - walk.y)
	elif _walking:
		_stop_walking()
	if int(_opt("pad_curve", 1)) == 1:
		look = Vector2(look.x * absf(look.x), look.y * absf(look.y))
	_route_look(look, delta)
	if menus:
		_keep_frame()
		if _rehover and _pointer.x >= 0.0:
			_rehover = false
			_hover(_pointer, Vector2.ZERO)
	else:
		_set_frame(Rect2(), null)
	if modal and not _modal_was and menus and not quick_menu.is_open() and Time.get_ticks_msec() - _press_ms < 800:
		_snap_to(PadSnap.first(PadSnap.targets(get_tree(), _menu_scope)))
	_modal_was = modal

	var trig: = clampf(float(_opt("pad_trig", 0.4)), 0.05, 0.95)
	var now: = {"lt": Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > trig, "rt": Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > trig}
	for slot in BUTTONS:
		now[slot] = Input.is_joy_button_pressed(d, BUTTONS[slot])
	var waiting: = _settings_waiting()
	var layer: = false
	for slot in now:
		if now[slot] and PadBinds.action(_binding_set(set_name, slot), slot) == "hotbar_layer":
			layer = true
	PadBinds.layer_down = layer
	for slot in now:
		var was: bool = _held.get(slot, false)
		_held[slot] = now[slot]
		if now[slot] == was:
			if now[slot] and str(_as.get(slot, "")) in REPEATING and _repeating(slot, delta):
				_do(str(_as[slot]), true, slot)
			if now[slot] and str(_as.get(slot, "")) == "mouse" and _held_t.get(slot, 0.0) >= 0.0:
				_held_t[slot] = float(_held_t.get(slot, 0.0)) + delta
				if _held_t[slot] >= HOLD_MENU:
					_held_t[slot] = -1.0
					if not quick_menu.is_open():
						quick_menu.toggle()
			continue
		if now[slot]:
			_set_using_pad(true)
			var page = _pad_page() if waiting == null else null
			if page != null:
				page.flash(slot)
			if waiting != null:
				waiting.pad_pressed(slot)
				_as[slot] = "none"
				continue
			if quick_chat.is_open() and quick_chat.pad(slot):
				_as[slot] = "none"
				continue
			if quick_menu.is_open() and quick_menu.pad(slot):
				_as[slot] = "none"
				continue
			_press_ms = Time.get_ticks_msec()
			var active_set: = "menu" if _menu_buttons(auto, modal) else "play"
			var a: = _button_action(_binding_set(active_set, slot), slot, layer)
			_as[slot] = a
			_held_t[slot] = 0.0
			_repeat[slot] = REPEAT * 2.5
			_do(a, true, slot)
		else:
			_do(str(_as.get(slot, "none")), false, slot)
			_as.erase(slot)
	if _sprint and ( not _walking or (int(_opt("pad_sprint", 0)) == 1 and not _sprint_held())):
		_sprint = false
		Binds.touch_held.erase("sprint")
	_rumble_on_hit()


func _button_action(set_name: String, slot: String, layer: bool) -> String:
	var action: = PadBinds.action(set_name, slot)
	var hotbar_slot: = PadBinds.hotbar_slot(slot) if layer else 0
	if hotbar_slot > 0 and action != "hotbar_layer":
		return "hotbar_%d" % hotbar_slot
	return "none" if layer and action == "focus_inventory" else action


func _sprint_held() -> bool:
	for slot in _as:
		if _as[slot] == "sprint":
			return true
	return false


func _repeating(slot: String, delta: float) -> bool:
	_repeat[slot] = float(_repeat.get(slot, REPEAT)) - delta
	if _repeat[slot] <= 0.0:
		_repeat[slot] = REPEAT
		return true
	return false



func _do(a: String, pressed: bool, _slot: String) -> void :
	var p = main.player
	if a.begins_with("hotbar_") and a != "hotbar_layer":
		if pressed:
			_tap(a)
		return
	match a:
		"attack", "block", "jump", "dodge", "use", "take", "cycle_target", "auto_attack":
			_send(a, pressed)
		"special":
			_send(a, pressed)
			if pressed:
				_rumble(0.35, 0.0, 0.12)
		"zoom_in", "zoom_out":
			if pressed:
				_tap(a)
		"scroll_up", "scroll_down":
			if pressed:
				_click(MOUSE_BUTTON_WHEEL_UP if a == "scroll_up" else MOUSE_BUTTON_WHEEL_DOWN, true)
				_click(MOUSE_BUTTON_WHEEL_UP if a == "scroll_up" else MOUSE_BUTTON_WHEEL_DOWN, false)
		"menu", "back":
			if pressed:
				_set_using_pad(true)
				if main.esc_menu != null and main.esc_menu.is_open():
					main.esc_menu.back()
				elif a == "menu" and main.esc_menu != null and not (main.menu != null and main.menu.visible) and PadSnap.modal_shown(get_tree()) == null:
					main.esc_menu.open()
				else:
					_key(KEY_ESCAPE, true, a == "back")
					_key(KEY_ESCAPE, false, a == "back")
				_sync_menu_focus()
		"mouse":
			if pressed:
				if _cursor_mode:
					main.keys.capture_camera()
				else:
					main.keys.set_mouse_free(true)
					_cursor_mode = true
					main.keys.cursor_toggled.emit(true)
		"lock_on":
			var hold: = int(_opt("pad_lock", 0)) == 0
			if pressed and ( not hold or p.lock_key == null):
				_tap("lock_on")
			elif not pressed and hold and p.lock_key != null:
				_tap("lock_on")
		"sprint":
			if pressed and (_walking or int(_opt("pad_sprint", 0)) == 1):
				_sprint = true
				Binds.touch_held["sprint"] = true
		"walk_toggle":
			if pressed and main.orbs != null:
				main.orbs.set_walk_mode( not p.walk_mode)
				main.orbs.run_toggled.emit(main.orbs.walk_mode)
		"focus_inventory":
			if pressed:
				_focus_inventory()
		"click":
			var aim = _hover_menu() if pressed else null
			if aim != null:
				aim.pick()
			elif pressed or (_mask & (1 << (MOUSE_BUTTON_LEFT - 1))) != 0:
				_click(MOUSE_BUTTON_LEFT, pressed)
		"right_click":
			_click(MOUSE_BUTTON_RIGHT, pressed)
		"quick_chat":
			if pressed:
				quick_chat.toggle()
		"quick_menu":
			if pressed:
				quick_menu.toggle()
		"next_tab", "prev_tab":
			if pressed:
				_next_tab(1 if a == "next_tab" else -1)
		"snap_up", "snap_down", "snap_left", "snap_right":
			if pressed:
				_snap(SNAPS[a])
		"none", "same", "hotbar_layer", "stick_walk", "stick_camera":
			pass
		_:
			_press_action(a, pressed)




func _press_action(a: String, pressed: bool) -> void :
	if pressed:
		Binds.touch_held[a] = true
	else:
		Binds.touch_held.erase(a)
	var c: = Binds.code(a)
	var k: = InputEventKey.new()
	k.keycode = (c as Key) if c > 0 else KEY_NONE
	k.physical_keycode = k.keycode
	k.pressed = pressed
	k.device = InputEvent.DEVICE_ID_EMULATION
	k.set_meta("pad_action", a)
	Input.parse_input_event(k)


func _stop_walking() -> void :
	_walking = false
	main.player.synthetic_input = Vector2.ZERO
	main.player.use_synthetic = false





func _move_pointer(v: Vector2, delta: float) -> void :
	if v == Vector2.ZERO:
		return
	var from: = _pointer if _pointer.x >= 0.0 else get_viewport().get_mouse_position()
	var limit: = get_viewport().get_visible_rect().size - Vector2.ONE
	_set_frame(Rect2(), null)
	_place((from + v * POINTER * float(_opt("pad_ptr", 0.5)) * 2.0 * US.s * delta).clamp(Vector2.ZERO, limit), from)



func _place(to: Vector2, from: Vector2) -> void :
	_pointer = to
	get_viewport().warp_mouse(_pointer)
	if _cursor != null:
		_frame_box.queue_redraw()
	_hover(_pointer, _pointer - from)


func _hover(at: Vector2, relative: Vector2) -> void :
	var m: = InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = relative
	m.button_mask = _mask
	m.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(m)



func _focus_inventory() -> bool:
	if main.items_ui == null or (main.menu != null and main.menu.visible):
		return false
	if main.keys.window_open() or PadSnap.modal_shown(get_tree()) != null:
		return false
	if main.items_ui.bank_open or main.items_ui.trade_open or main.items_ui.ge_open or main.items_ui.price_open:
		return false
	if main.current_page != "inventory":
		main.show_page("inventory")
	var slots: Array = main.items_ui.pad_snap_rects()
	if slots.is_empty():
		return false
	main.keys.set_mouse_free(true)
	_tab_focus = true
	_snap_to(slots[0])
	return true



func _hover_menu() -> Control:
	if not _cursor_mode or _menu_scope != null or PadSnap.modal_shown(get_tree()) != null or main.keys.window_open():
		return null
	var aim = main.get("aim")
	return aim if aim != null and aim.pad_options_open() else null


func _snap(dir: Vector2) -> void :
	var aim: = _hover_menu()
	if aim != null:
		if dir.y != 0.0:
			_set_frame(Rect2(), null)
			aim.pad_step(1 if dir.y > 0.0 else -1)
		return
	var modal: = PadSnap.modal_shown(get_tree())
	if _cursor_mode and modal == null and _menu_scope == null and main.current_page == "" and not main.keys.window_open():
		return
	var from: = _pointer if _pointer.x >= 0.0 else get_viewport().get_mouse_position()
	var all: = PadSnap.targets(get_tree(), _menu_scope)
	if dir.x != 0.0 and main.current_page == "inventory" and not _frame.has_area() and PadSnap.under(all, from).is_empty():
		if _focus_inventory():
			return
	var t: = PadSnap.pick(all, from, dir)
	if t.is_empty() and PadSnap.under(all, from).is_empty():
		t = PadSnap.nearest(all, from)
	if t.is_empty():
		if dir.y != 0.0:
			_pointer = from
			var wheel: = MOUSE_BUTTON_WHEEL_UP if dir.y < 0.0 else MOUSE_BUTTON_WHEEL_DOWN
			_click(wheel, true)
			_click(wheel, false)
		return
	_snap_to(t)


func _snap_to(t: Dictionary) -> void :
	if t.is_empty():
		return
	var before: Rect2 = t["rect"]
	var r: = PadSnap.into_view(t)
	var from: = _pointer if _pointer.x >= 0.0 else get_viewport().get_mouse_position()
	_place(r.get_center(), from)
	_rehover = r != before
	_set_frame(r, t.get("node"))


func _set_frame(r: Rect2, node: Variant) -> void :
	if _frame_box == null or (r == _frame and not r.has_area()):
		return
	_frame = r
	_frame_node = weakref(node) if node != null else null
	_frame_box.queue_redraw()



func _draw_glow() -> void :
	if _cursor_mode and _cursor != null and _pointer.x >= 0.0 and _using_pad:
		_frame_box.draw_texture_rect(_cursor, Rect2(_pointer - Vector2(2, 2) * US.s, _cursor.get_size() * US.s), false)
	if not _frame.has_area():
		return
	var breathe: = 0.85 + 0.15 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 0.6)
	_frame_box.draw_rect(_frame, Color(GLOW, 0.1 * breathe))
	for i in 4:
		var w: = float(i + 1) * US.s
		_frame_box.draw_rect(_frame.grow(w), Color(GLOW, (0.22 - 0.05 * i) * breathe), false, US.s)
	_frame_box.draw_rect(_frame, Color(GLOW, breathe), false, 2.0 * US.s)



func _keep_frame() -> void :
	if not _frame.has_area():
		return
	_frame_box.queue_redraw()
	var gone: = _pointer.x < 0.0 or not _frame.grow(2.0).has_point(_pointer)
	if _frame_node != null:
		var n = _frame_node.get_ref()
		gone = gone or n == null or not (n as CanvasItem).is_visible_in_tree()
	if gone:
		_set_frame(Rect2(), null)



func _next_tab(step: int) -> void :
	if _menu_scope != null or PadSnap.modal_shown(get_tree()) != null:
		return
	var bank = main.get("bank_ui")
	if bank != null and is_instance_valid(bank) and bank.is_open() and bank.has_method("pad_tab"):
		_snap_control(bank.pad_tab(step))
		return
	var pages: Array = []
	for t in Binds.TABS:
		pages.append(str(t[3]))
	var at: int = pages.find(str(main.current_page))
	var to: int = (0 if step > 0 else pages.size() - 1) if at < 0 else posmod(at + step, pages.size())
	if main.keys.window_open():
		return
	main.show_page(pages[to])
	focus_tab()


func focus_tab() -> void :
	if main.current_page == "":
		return
	_tab_focus = true
	_snap_control(main.tabs.buttons.get(main.current_page))


func _snap_control(button: Control) -> void :
	if button == null or not button.is_visible_in_tree():
		return
	var rect: = button.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, button.size)
	_snap_to({"node": button, "rect": rect})



func on_attack_landed() -> void :
	if _using_pad:
		_rumble(0.3, 0.08, 0.1)


func _rumble_on_hit() -> void :
	var hp: = int(main.hp)
	if _hp >= 0 and hp < _hp and int(main.max_hp) > 0:
		var share: = clampf(float(_hp - hp) / float(main.max_hp) * 4.0, 0.15, 1.0)
		_rumble(0.3 * share, share, 0.22)
	_hp = hp


func _rumble(weak: float, strong: float, secs: float) -> void :
	var d: = _pad()
	if d < 0 or not bool(_opt("pad_rumble", true)):
		return
	var s: = clampf(float(_opt("pad_rumble_s", 0.7)), 0.0, 1.0)
	if s > 0.0:
		Input.start_joy_vibration(d, weak * s, strong * s, secs)

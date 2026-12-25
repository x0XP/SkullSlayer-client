extends Control




signal text_reply(value: String)
signal reply(sub: int)
signal cancelled
signal closed

const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const Chathead: = preload("res://chathead.gd")
const Polished: = preload("res://polished_ui.gd")
const BOX_H: = 142.0
const BLUE: = Color(0.0, 0.0, 0.5)
const BLACK: = Color(0, 0, 0)
const HOVER: = Color(0.75, 0.0, 0.0)

var items_ui: Control
var player: Node
var root: Control
var kind: = ""
var count: = 0
var chat_ref: Control
var _bg: Texture2D
var _heads: = {}
var _close_timer: = -1.0
var _waiting: = false
var _continue: Label
var opened_at: = Vector2.ZERO
var _choices: Array = []
var _chat_hidden: = false
var _lair_win: Control
const INSTANCE: = preload("res://boss_instance_ui.gd")
var _instance_m: = {}
var _leave_until: = 0
var _leave_from: = Vector2.INF
var _name_step: = false


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_open() -> bool:
	return kind != "" and not _waiting




func holds_player(pos: Vector2) -> bool:
	if kind != "" and not _instance_m.is_empty():
		return true
	if _leave_until > 0:
		if Time.get_ticks_msec() > _leave_until:
			_leave_until = 0
			return false
		if _leave_from == Vector2.INF:
			_leave_from = pos
		if pos.distance_to(_leave_from) > 3.0:
			_leave_until = 0
			return false
		return true
	return false




func _window() -> void :
	if _lair_win != null:
		return
	var layer: = CanvasLayer.new()
	layer.layer = 31
	add_child(layer)
	_lair_win = Control.new()
	layer.add_child(_lair_win)




func _over_windows() -> void :
	_lair_win.z_index = 90
	add_to_group("over_windows")
	var p: = get_parent()
	if p != null:
		p.move_child(self, p.get_child_count() - 1)



func on_dlg(chat: Control, m: Dictionary, player_pos: Vector2) -> void :
	var k: = String(m.get("k", ""))
	if k == "free":
		_leave_until = 0
		return
	if k == "close":
		if kind == "" and _close_timer < 0.0:
			return
		_clear()
		_close_timer = 0.3
		return
	_close_timer = -1.0
	_clear()
	chat_ref = chat
	kind = k
	if opened_at == Vector2.ZERO:
		opened_at = player_pos
	var box_w: float = float(chat.get("box_w"))
	position = chat.position
	size = Vector2(box_w * US.s, BOX_H * US.s)
	root = Control.new()
	root.scale = Vector2(US.s, US.s)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	if k == "choice" and String(m.get("look", "")) == "map" and preload("res://travel_map_ui.gd").has_map(String(m.get("art", ""))):
		count = m.get("opts", []).size()
		_window()
		preload("res://travel_map_ui.gd").build(_lair_win, m, _answer, _cancel_window)
		_over_windows()
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if k == "choice" and String(m.get("look", "")) == "skills":
		count = m.get("opts", []).size()
		_window()
		preload("res://xp_lamp_ui.gd").build(_lair_win, m, _answer, _cancel_window)
		_over_windows()
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if k == "choice" and String(m.get("look", "")) == "instance":
		count = m.get("opts", []).size()
		_window()
		_instance(m, String(m.get("step", "")) == "friend", String(m.get("error", "")))
		_over_windows()
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if k == "choice" and String(m.get("look", "")) in ["lair", "menu"]:
		count = m.get("opts", []).size()
		_window()
		preload("res://lair_mode_ui.gd").build(_lair_win, m, _clean, _answer, _cancel_window)
		_over_windows()
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	var bg: = NinePatchRect.new()
	bg.texture = _background()
	for side in ["left", "right", "top", "bottom"]:
		bg.set("patch_margin_" + side, 9)
	bg.size = Vector2(box_w, BOX_H)
	if Polished.glass:
		bg.self_modulate = Color(0.16, 0.15, 0.13, clampf(Polished.glass_alpha * 1.45, 0.35, 0.95))
		_hide_chat(true)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(bg)
	match k:
		"npc":
			_speech(box_w, String(m.get("title", "")), _clean(String(m.get("text", ""))), _head_for(int(m.get("npc", -1))), false, 
				int(m.get("npc", -1)), int(m.get("anim", -1)))
		"player":
			_speech(box_w, String(m.get("title", "")), _clean(String(m.get("text", ""))), _head_for(-2), true, -2, int(m.get("anim", -1)))
		"mes":
			_message(box_w, _clean(String(m.get("text", ""))), null, null)
		"obj":
			var o1: = _item_icon(int(m.get("obj", -1)))
			var o2: = _item_icon(int(m.get("obj2", -1)))
			_message(box_w, _clean(String(m.get("text", ""))), o1, o2)
		"input":
			_text_input(box_w, String(m.get("title", "")))
		"choice":
			_choice(box_w, String(m.get("title", "")), m.get("opts", []))
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE




func _instance(m: Dictionary, friend: bool, error: = "") -> void :
	_instance_m = m
	_name_step = friend
	if friend:
		var join: = func(name: String) -> void :
			if name == "" or _waiting:
				return
			_answer(INSTANCE.KEYS.find("join_friend") + 1)
			text_reply.emit(name)
		var back: = func() -> void : _instance(m, false)
		var entry: LineEdit = INSTANCE.build_join_friend(_lair_win, m, join, back, _cancel_window, error)
		entry.grab_focus()
		return
	var pick: = func(key: String) -> void :
		if key == "join_friend":
			_instance(m, true)
		else:
			_answer(INSTANCE.KEYS.find(key) + 1)
	INSTANCE.build(_lair_win, m, pick, _cancel_window)


func close_now() -> void :
	_clear()
	_close_timer = -1.0
	opened_at = Vector2.ZERO
	closed.emit()


func _process(delta: float) -> void :
	if _close_timer >= 0.0:
		_close_timer -= delta
		if _close_timer < 0.0:
			close_now()


func _clear() -> void :
	if root != null:
		root.queue_free()
		root = null
	kind = ""
	count = 0
	_waiting = false
	_name_step = false
	_instance_m = {}
	if _lair_win != null:
		_lair_win.visible = false
	_continue = null
	visible = false
	_hide_chat(false)




func _hide_chat(on: bool) -> void :
	if chat_ref == null or not is_instance_valid(chat_ref) or on == _chat_hidden:
		return
	_chat_hidden = on
	if on:
		for n in [chat_ref.log_view, chat_ref.name_label, chat_ref.input_rule, chat_ref.track, chat_ref.thumb] + chat_ref.arrows:
			(n as CanvasItem).visible = false
	elif chat_ref.get("open") != null:
		chat_ref.set_open(chat_ref.open)





func _speech(box_w: float, title: String, text: String, head: Texture2D, head_right: bool, npc_id: = -1, mesanim: = -1) -> void :
	var head_w: = 100.0
	var text_x: = 8.0 if head_right else head_w + 6.0
	var text_w: = box_w - head_w - 14.0
	var body: = _wrapped(text, Vector2(text_x, 28), Vector2(text_w, BOX_H - 56))
	var worn: Array = items_ui.worn_items if items_ui != null else []
	var look: Array = player.look if player != null else []
	var talking: Control = Chathead.make(npc_id, mesanim, body.get_line_count(), 96, head_right, worn, look) if npc_id >= 0 or npc_id == -2 else null
	if talking != null:
		talking.position = Vector2(box_w - head_w - 2.0 if head_right else 6.0, 14)
		root.add_child(talking)
		head = null
	if head != null:
		var h: = TextureRect.new()
		h.texture = head
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.size = Vector2(96, 96)
		h.position = Vector2(box_w - head_w - 2.0 if head_right else 6.0, 14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(h)
	var name: = _label(title, BLUE, true)
	name.position = Vector2(text_x, 6)
	name.size = Vector2(text_w, 20)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(name)
	root.add_child(body)
	_continue_link(text_x, text_w)


func _message(box_w: float, text: String, a: Texture2D, b: Texture2D) -> void :
	var left: = 14.0
	var icons: Array = []
	for t in [a, b]:
		if t != null:
			icons.append(t)
	for i in icons.size():
		var ic: = TextureRect.new()
		ic.texture = icons[i]
		ic.position = Vector2(26 + i * 44, 52)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(ic)
	if icons.size() > 0:
		left = 26.0 + icons.size() * 44.0
	var body: = _wrapped(text, Vector2(left, 14), Vector2(box_w - left - 14.0, BOX_H - 40))
	root.add_child(body)
	_continue_link(left, box_w - left - 14.0)


func _text_input(box_w: float, title: String) -> void :
	root.add_child(_wrapped(title, Vector2(18, 8), Vector2(box_w - 36, 35)))
	var field: = LineEdit.new()
	field.name = "NameInput"
	field.position = Vector2(24, 48)
	field.size = Vector2(box_w - 48, 30)
	field.max_length = 24
	var house: = "house" in title.to_lower()
	field.placeholder_text = "Enter the house owner's name" if house else ""
	field.add_theme_font_override("font", UiFont.get_font("p12"))
	field.add_theme_font_size_override("font_size", 16)
	field.add_theme_color_override("font_color", _ink(BLUE))
	root.add_child(field)
	var submit: = func():
		if _waiting or field.text.strip_edges().is_empty():
			return
		_waiting = true
		_close_timer = 1.5
		text_reply.emit(field.text.strip_edges())
	field.text_submitted.connect( func(_value): submit.call())
	var go: = Button.new()
	go.text = "Visit house" if house else "OK"
	go.position = Vector2(24, 91)
	go.size = Vector2(box_w - 48, 28)
	go.add_theme_font_override("font", UiFont.get_font("p12"))
	go.add_theme_font_size_override("font_size", 16)
	go.pressed.connect(submit)
	root.add_child(go)
	field.grab_focus.call_deferred()


func _choice(box_w: float, title: String, opts: Array) -> void :
	count = opts.size()
	_choices = []
	var head: = _label(_clean(title), BLUE, true)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.position = Vector2(18, 8)
	head.size = Vector2(box_w - 36, 20)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(head)
	head.size.y = maxf(20.0, head.get_minimum_size().y)
	var options_top: = head.position.y + head.size.y + 6.0
	var line: = ColorRect.new()
	line.color = Color(0.2, 0.15, 0.1, 0.6)
	line.position = Vector2(18, options_top - 5.0)
	line.size = Vector2(box_w - 36, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(line)
	var step: = minf(26.0, (BOX_H - options_top - 6.0) / maxf(float(count), 1.0))
	for i in count:
		var l: = _label("%d. %s" % [i + 1, _clean(String(opts[i]))], BLUE, false)
		l.position = Vector2(0, options_top + i * step)
		l.size = Vector2(box_w, step)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx: = i + 1
		l.mouse_entered.connect( func(): l.add_theme_color_override("font_color", _ink(HOVER)))
		l.mouse_exited.connect( func(): l.add_theme_color_override("font_color", _ink(BLUE)))
		l.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_answer(idx))
		root.add_child(l)
		_choices.append(l)



func outline_choice(i: int, colour: Color) -> void :
	if _lair_win != null and _lair_win.visible:
		for b in _lair_win.get_children():
			if b is Button and int(b.get_meta("n", -1)) == i + 1:
				var f: = ReferenceRect.new()
				f.editor_only = false
				f.border_color = colour
				f.border_width = 2.0
				f.mouse_filter = Control.MOUSE_FILTER_IGNORE
				f.size = b.size
				b.add_child(f)
		return
	if i < 0 or i >= _choices.size() or not is_instance_valid(_choices[i]):
		return
	var l: Label = _choices[i]
	var w: float = l.label_settings.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.label_settings.font_size).x if l.label_settings != null else l.get_minimum_size().x
	var frame: = ReferenceRect.new()
	frame.editor_only = false
	frame.border_color = colour
	frame.border_width = 1.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2((l.size.x - w) / 2.0 - 4.0, 1.0)
	frame.size = Vector2(w + 8.0, l.size.y - 2.0)
	l.add_child(frame)


func _continue_link(x: float, w: float) -> void :
	var l: = _label("Click here to continue", BLUE, false)
	l.position = Vector2(x, BOX_H - 24)
	l.size = Vector2(w, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	l.mouse_entered.connect( func(): l.add_theme_color_override("font_color", _ink(HOVER)))
	l.mouse_exited.connect( func(): l.add_theme_color_override("font_color", _ink(BLUE)))
	l.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_answer(-1))
	root.add_child(l)
	_continue = l



func _cancel_window() -> void :
	if kind == "" or _waiting:
		return
	if not _instance_m.is_empty():
		_leave_until = Time.get_ticks_msec() + 6000
		_leave_from = Vector2.INF
	cancelled.emit()
	_clear()
	opened_at = Vector2.ZERO
	closed.emit()


func _answer(sub: int) -> void :
	if _waiting:
		return
	_waiting = true
	if _continue != null:
		_continue.text = "Please wait..."
	_close_timer = 1.5
	reply.emit(sub)


func _input(event: InputEvent) -> void :
	if kind == "" or _waiting or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if k == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cancelled.emit()
		_clear()
		opened_at = Vector2.ZERO
		closed.emit()
	elif kind == "input":
		return
	elif kind == "choice" and not _name_step:
		if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < count:
			get_viewport().set_input_as_handled()
			if not _instance_m.is_empty() and k - KEY_1 == INSTANCE.KEYS.find("join_friend"):
				_instance(_instance_m, true)
			elif not _instance_m.is_empty() and k - KEY_1 < INSTANCE.KEYS.size() and INSTANCE.why(_instance_m.get("off", {}), INSTANCE.KEYS[k - KEY_1]) != "":
				pass
			else:
				_answer(k - KEY_1 + 1)
	elif k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		_answer(-1)





func _clean(t: String) -> String:
	var s: = t.replace("<br>", "\n").replace("<BR>", "\n")
	var re: = RegEx.new()
	re.compile("<[^>]*>")
	return re.sub(s, "", true)


func _wrapped(text: String, pos: Vector2, area: Vector2) -> Label:
	var l: = _label(text, BLACK, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = pos
	l.size = area
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _label(text: String, colour: Color, bold: bool) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFont.get_font("b12" if bold else "p12"))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", _ink(colour))
	if Polished.glass:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return l




func _ink(c: Color) -> Color:
	if not Polished.glass:
		return c
	if c == BLACK:
		return Color(1, 1, 1)
	if c == BLUE:
		return Color("8fb8ff")
	if c == HOVER:
		return Color("ff7a66")
	return c


func _head_for(npc_id: int) -> Texture2D:
	var file: = "player" if npc_id == -2 else str(npc_id)
	if _heads.has(file):
		return _heads[file]
	var path: = preload("res://asset_path.gd").of("res://assets/chatheads/%s.png" % file)
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		t = ImageTexture.create_from_image(Image.load_from_file(path))
	_heads[file] = t
	return t


func _item_icon(id: int) -> Texture2D:
	if id < 0 or items_ui == null:
		return null
	return items_ui.icon_for(id, 1)


func _background() -> Texture2D:
	if _bg == null:
		var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/chat_background.png")
		if FileAccess.file_exists(path):
			_bg = ImageTexture.create_from_image(Image.load_from_file(path))
	return _bg

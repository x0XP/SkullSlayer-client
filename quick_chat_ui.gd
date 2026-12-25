extends Control







const Polished: = preload("res://polished_ui.gd")
const Win: = preload("res://osrs_window.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(340, 250)
const ROW: = 17.0
const TYPE: = "Type..."
const PAGES: = [
	["Greetings", ["Hi!", "Thanks!", "gg", "Good luck!", "Bye!", "No thanks", "Yes", "No", "One moment", "lol"]], 
	["Trade", ["Selling", "Buying", "What is your price?", "Too much", "Deal", "Trade me", "Anyone selling food?", "Check the G.E."]], 
	["Combat", ["Help!", "Ready?", "Go!", "Wait", "Attack {target}", "Run!", "Pray melee", "Pray range", "Pray mage", "Spec now"]], 
	["Clan", ["Join my clan chat", "Anyone want to team?", "Meet at the Bastion", "Boss trip?", "On my way", "Afk for a bit"]], 
	[TYPE, []], 
]
const CHANNELS: = ["Public", "Clan", "Reply"]

var main: Node
var page: = 0
var row: = 0
var channel: = 0
var _rows: Array = []
var _body: Control


func setup(m: Node) -> void :
	main = m
	visible = false
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func is_open() -> bool:
	return visible


func open() -> void :
	if main.chat == null or not main.online:
		return
	page = 0
	row = 0
	visible = true
	_place()
	_build()
	main.keys.set_mouse_free(true)


func close() -> void :
	if not visible:
		return
	visible = false
	if main.session != null:
		main.session.overlay_closed()


func toggle() -> void :
	if visible:
		close()
	else:
		open()



func _place() -> void :
	var s: = US.s
	scale = Vector2(s, s)
	var chat: Control = main.chat
	position = (chat.position - Vector2(0, SIZE.y * s + 4)).max(Vector2.ZERO).round()


func _target() -> String:
	var key: Variant = main.player.lock_key if main.player != null else null
	if key == null or main.npcs == null:
		return ""
	var n: Dictionary = main.npcs.npcs.get(key, {})
	return "" if n.is_empty() else str(main.npcs.names.get(int(n["id"]), ""))


func _lines() -> Array:
	var out: = []
	for t in PAGES[page][1]:
		var s: = str(t)
		if s.contains("{target}"):
			var who: = _target()
			if who == "":
				continue
			s = s.replace("{target}", who)
		out.append(s)
	return out


func _label(parent: Control, text: String, rect: Rect2, col: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Win.label(text, rect, col, font)
	l.horizontal_alignment = align
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	l.size = rect.size
	return l


func _plate(parent: Control, rect: Rect2, text: String, selected: bool, font: = "p11") -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Polished.button(b, selected)
	b.text = text
	b.add_theme_font_override("font", Win.UiFont.get_font(font))
	b.add_theme_font_size_override("font_size", 16)
	parent.add_child(b)
	return b


func _build() -> void :
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_rows.clear()
	var bg: = Panel.new()
	bg.size = SIZE
	bg.add_theme_stylebox_override("panel", Polished.box())
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_label(self, "Quick chat", Rect2(8, 4, 110, 20), Polished.GOLD, "b12")
	var x: = SIZE.x - 8.0
	for i in range(CHANNELS.size() - 1, -1, -1):
		var w: = Win.UiFont.get_font("p11").get_string_size(CHANNELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 14.0
		x -= w
		var b: = _plate(self, Rect2(x, 6, w, 18), CHANNELS[i], channel == i)
		var ci: int = i
		b.pressed.connect( func():
			channel = ci
			_build())
		x -= 2.0
	var tab_w: = (SIZE.x - 12.0 - 2.0 * (PAGES.size() - 1)) / PAGES.size()
	for i in PAGES.size():
		var t: = _plate(self, Rect2(6 + i * (tab_w + 2), 28, tab_w, 20), PAGES[i][0], page == i)
		var pi: int = i
		t.pressed.connect( func(): _page(pi))
	_body = Panel.new()
	_body.position = Vector2(6, 52)
	_body.size = Vector2(SIZE.x - 12, SIZE.y - 52 - 26)
	_body.add_theme_stylebox_override("panel", Polished.box(false, true))
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_body)
	if PAGES[page][0] == TYPE:
		var hint: = _label(_body, "", Rect2(8, 6, _body.size.x - 16, 60), Color.WHITE)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		hint.text = "Type with a keyboard, or the on-screen one (Steam: Steam + X). A starts typing in the chat line."
		var go: = _plate(_body, Rect2((_body.size.x - 110) / 2.0, _body.size.y - 30, 110, 22), "Start typing", false, "p12")
		go.pressed.connect(_type)
	else:
		var lines: = _lines()
		row = clampi(row, 0, maxi(0, lines.size() - 1))
		for i in lines.size():
			var r: = Control.new()
			r.position = Vector2(3, 3 + i * ROW)
			r.size = Vector2(_body.size.x - 6, ROW)
			r.mouse_filter = Control.MOUSE_FILTER_STOP
			_body.add_child(r)
			var lit: = ColorRect.new()
			lit.color = Color(1, 0.88, 0.29, 0.14)
			lit.size = r.size
			lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.add_child(lit)
			var l: = _label(r, str(lines[i]), Rect2(8, 0, r.size.x - 16, ROW), Color.WHITE)
			_rows.append([lit, l, not str(lines[i]) in PAGES[page][1]])
			var ri: int = i
			r.mouse_entered.connect( func(): _pick(ri))
			r.gui_input.connect( func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					r.accept_event()
					_pick(ri)
					send(str(lines[ri])))
		_pick(row)
	var hints: = _label(self, "A  Send     B  Close     Y  Type     LB / RB  Page", Rect2(8, SIZE.y - 22, SIZE.x - 16, 16), Polished.ORANGE, "p11")
	hints.set_meta("hints", true)


func _pick(i: int) -> void :
	row = i
	for k in _rows.size():
		(_rows[k][0] as ColorRect).visible = k == i
		var filled: bool = _rows[k][2]
		(_rows[k][1] as Label).label_settings.font_color = Color(1, 1, 0) if k == i else (Color("00dcff") if filled else Color.WHITE)


func _page(i: int) -> void :
	page = posmod(i, PAGES.size())
	row = 0
	_build()


func _type() -> void :
	close()
	main.chat.start_typing()



func send(text: String) -> void :
	match CHANNELS[channel]:
		"Clan":
			main.chat.group_said.emit("Clan", text)
		"Reply":
			var who: String = str(main.social.last_from) if main.social != null else ""
			if who == "":
				main.chat.add_message("Nobody has sent you a private message yet.")
				return
			main.net.send_line("pm %s %s" % [who.replace(" ", "_"), text])
		_:
			main.net.send_line("say " + text)
	close()



func pad(slot: String) -> bool:
	match slot:
		"up", "down":
			if not _rows.is_empty():
				_pick(posmod(row + (1 if slot == "down" else -1), _rows.size()))
		"a":
			if PAGES[page][0] == TYPE:
				_type()
			elif not _rows.is_empty():
				send(str((_rows[row][1] as Label).text))
		"b":
			close()
		"y":
			_page(PAGES.size() - 1)
		"lb", "rb":
			_page(page + (1 if slot == "rb" else -1))
		"left", "right":
			channel = posmod(channel + (1 if slot == "right" else -1), CHANNELS.size())
			_build()
		_:
			return false
	return true


func _unhandled_input(ev: InputEvent) -> void :
	if visible and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

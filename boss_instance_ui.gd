extends RefCounted








const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Art: = preload("res://activity_art.gd")
const US: = preload("res://ui_scale.gd")
const W: = 600.0
const PAD: = 16.0
const TOP: = 44.0
const PIC_W: = 190.0
const GAP: = 8.0
const FOOT: = 52.0
const ROW_IN: = 8.0
const HEAD: = 50.0
const CHOICE_H: = 58.0
const PUBLIC_H: = 52.0
const CANCEL: = Vector2(120, 28)
const JOIN_PIC: = 150.0
const MUTED: = preload("res://ui_style.gd").MUTED
const ERROR: = preload("res://ui_style.gd").ERROR
const GREY: = Color(0.55, 0.55, 0.55)
const WHITE: = Color(1, 1, 1)


const ROWS: = [
	["1. Create instance", "Choose who can join your instance.", [["solo", "Solo", "side_icons_4"], ["friends", "Friends Only", "side_icons_8"], ["clan", "Clan Only", "side_icons_7"]]], 
	["2. Join a fight", "Join an existing instance.", [["join_friend", "Join a Friend", "side_icons_8"], ["join_clan", "Join your Clan", "side_icons_7"]]], 
]
const PUBLIC: = ["public", "3. Join the public fight", "Join the public instance.", "worldmap_icon_0"]
const KEYS: = ["solo", "friends", "clan", "join_friend", "join_clan", "public"]



static func build(win: Control, m: Dictionary, answer: Callable, cancel: Callable) -> void :
	for c in win.get_children():
		c.free()
	var caption: = String(m.get("caption", "Boss"))
	var question: = String(m.get("title", ""))
	if question == "":
		question = "How would you like to fight %s?" % caption
	var off: Dictionary = m.get("off", {}) if m.get("off", {}) is Dictionary else {}
	var note: = String(m.get("note", ""))
	var font: = Win.UiFont.get_font("p12")
	var q_h: = maxf(22.0, font.get_multiline_string_size(question, HORIZONTAL_ALIGNMENT_CENTER, W - 2 * PAD, 16).y + 2.0)
	var top: = TOP + q_h + GAP
	var x: = PAD + PIC_W + GAP * 1.5
	var area: = W - PAD - x
	var row_h: = HEAD + CHOICE_H + ROW_IN
	var col_h: = ROWS.size() * (row_h + GAP) + PUBLIC_H
	var body: = top + col_h + 12.0
	var size: = Vector2(W, body + FOOT)

	win.top_level = true
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.size = size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.z_index = 80
	Polished.frame(win, size, caption, cancel, body)
	win.add_child(_wrapped(question, Rect2(PAD, TOP, W - 2 * PAD, q_h), "p12", Polished.ORANGE))
	_picture(win, Art.texture(String(m.get("art", ""))), Rect2(PAD, top, PIC_W, col_h))
	var y: = top

	for row in ROWS:
		var panel: = Panel.new()
		panel.position = Vector2(x, y)
		panel.size = Vector2(area, row_h)
		panel.add_theme_stylebox_override("panel", Polished.box(false, true))
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		win.add_child(panel)
		panel.add_child(_wrapped(String(row[0]), Rect2(ROW_IN, 4, area - ROW_IN * 2, 23), "b12", Polished.GOLD))
		var line: = note if note != "" and row == ROWS[0] else String(row[1])
		panel.add_child(_wrapped(line, Rect2(ROW_IN, 25, area - ROW_IN * 2, 22), "p12", WHITE))
		var choices: Array = row[2]
		var bw: = (area - ROW_IN * 2 - (choices.size() - 1) * GAP) / choices.size()
		for k in choices.size():
			var ch: Array = choices[k]
			var rect: = Rect2(ROW_IN + k * (bw + GAP), HEAD, bw, CHOICE_H)
			panel.add_child(_choice(String(ch[1]), rect, Win.sprite(String(ch[2])), answer.bind(String(ch[0])), why(off, String(ch[0]))))
		y += row_h + GAP
	win.add_child(_public(Rect2(x, y, area, PUBLIC_H), answer.bind(String(PUBLIC[0])), why(off, String(PUBLIC[0]))))

	var c: = Button.new()
	Polished.button(c)
	c.text = "Cancel"
	c.position = Vector2(((W - CANCEL.x) * 0.5), body + 4.0 + ((FOOT - 13.0 - CANCEL.y) * 0.5)).round()
	c.size = CANCEL
	c.focus_mode = Control.FOCUS_NONE
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.pressed.connect(cancel)
	win.add_child(c)

	var vp: = win.get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / size.x, (vp.y - 16) / size.y))
	win.scale = Vector2(fit, fit)
	win.position = ((vp - size * fit) * 0.5).round()
	win.visible = true


static func _picture(win: Control, tex: Texture2D, rect: Rect2) -> void :
	var well: = Panel.new()
	well.position = rect.position
	well.size = rect.size
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(well)
	if tex == null:
		return
	var pic: = TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = tex
	pic.position = rect.position + Vector2(6, 6)
	pic.size = rect.size - Vector2(12, 12)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(pic)


static func why(off: Dictionary, key: String) -> String:
	return String(off.get(str(KEYS.find(key) + 1), ""))



static func _grey(b: Button, reason: String) -> void :
	if reason == "":
		return
	b.disabled = true
	b.modulate = GREY
	b.tooltip_text = reason
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW



static func _choice(text: String, rect: Rect2, icon: Texture2D, pressed: Callable, off: = "") -> Button:
	var b: = _stone(rect, text, pressed)
	if icon != null:
		var pic: = TextureRect.new()
		pic.texture = icon
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.position = Vector2((rect.size.x - 36.0) * 0.5, 2)
		pic.size = Vector2(36, 36)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
	var words: = _wrapped(text, Rect2(4, 35, rect.size.x - 8, 23), "b12", Polished.ORANGE)
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hover(b, words)
	b.add_child(words)
	_grey(b, off)
	return b


static func _public(rect: Rect2, pressed: Callable, off: = "") -> Button:
	var b: = _stone(rect, String(PUBLIC[1]), pressed)
	var pic: = TextureRect.new()
	pic.texture = Win.sprite(String(PUBLIC[3]))
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(14, (rect.size.y - 33.0) * 0.5).round()
	pic.size = Vector2(33, 33)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var words: = _wrapped(String(PUBLIC[1]), Rect2(56, 3, rect.size.x - 64, 23), "b12", Polished.GOLD)
	b.add_child(words)
	b.add_child(_wrapped(String(PUBLIC[2]), Rect2(56, 25, rect.size.x - 64, 22), "p12", WHITE))
	_grey(b, off)
	return b


static func _stone(rect: Rect2, text: String, pressed: Callable) -> Button:
	var b: = Button.new()
	Polished.button(b)
	b.text = text
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color", "font_shadow_color"]:
		b.add_theme_color_override(c, Color(0, 0, 0, 0))
	b.position = rect.position
	b.size = rect.size
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = text
	b.pressed.connect(pressed)
	return b

static func _hover(b: Button, words: Label) -> void :
	b.mouse_entered.connect( func(): words.label_settings.font_color = Polished.GOLD)
	b.mouse_exited.connect( func(): words.label_settings.font_color = Polished.ORANGE)


static func _wrapped(text: String, rect: Rect2, font: String, colour: Color) -> Label:
	var l: = Win.label("", Rect2(rect.position, Vector2.ONE), colour, font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(rect.size.x, 0)
	l.text = text
	l.size = rect.size
	return l




static func build_join_friend(win: Control, m: Dictionary, join: Callable, back: Callable, cancel: Callable, error: = "") -> LineEdit:
	for c in win.get_children():
		c.free()
	var caption: = String(m.get("caption", "Boss"))
	var x: = PAD + JOIN_PIC + GAP * 1.5
	var area: = W - PAD - x
	var col_h: = 150.0
	var top: = TOP
	var body: = top + col_h + 12.0
	var size: = Vector2(W, body + FOOT)
	win.top_level = true
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.size = size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.z_index = 80
	Polished.frame(win, size, caption, cancel, body)
	_picture(win, Art.texture(String(m.get("art", ""))), Rect2(PAD, top, JOIN_PIC, col_h))

	var panel: = Panel.new()
	panel.position = Vector2(x, top)
	panel.size = Vector2(area, col_h)
	panel.add_theme_stylebox_override("panel", Polished.box(false, true))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(panel)
	panel.add_child(_wrapped("Join a Friend", Rect2(ROW_IN, 6, area - ROW_IN * 2, 23), "b12", Polished.GOLD))
	var hint: = _wrapped(error if error != "" else "Type your friend's name to join their fight.", Rect2(ROW_IN, 28, area - ROW_IN * 2, 22), "p12", ERROR if error != "" else WHITE)
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.clip_text = true
	hint.tooltip_text = error
	hint.mouse_filter = Control.MOUSE_FILTER_PASS if error != "" else Control.MOUSE_FILTER_IGNORE
	panel.add_child(hint)
	var entry: = LineEdit.new()
	entry.name = "NameInput"
	entry.position = Vector2(ROW_IN * 3, 60)
	entry.size = Vector2(area - ROW_IN * 6, 32)
	entry.max_length = 12
	entry.placeholder_text = "Friend's name"
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.context_menu_enabled = false
	entry.set_meta("no_pixel_aa", true)
	entry.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	entry.add_theme_font_override("font", Win.UiFont.get_font("p12"))
	entry.add_theme_font_size_override("font_size", 16)
	entry.add_theme_color_override("font_color", WHITE)
	entry.add_theme_color_override("font_placeholder_color", MUTED)
	entry.add_theme_color_override("caret_color", WHITE)
	entry.add_theme_stylebox_override("normal", Polished.box(false, true))
	entry.add_theme_stylebox_override("focus", Polished.box(true, true))
	entry.add_theme_stylebox_override("read_only", Polished.box(false, true))
	entry.text_submitted.connect( func(t): join.call(String(t).strip_edges()))
	panel.add_child(entry)
	var go: = _plain("Join", Rect2((area - 140.0) * 0.5, 104, 140, 30), func(): join.call(entry.text.strip_edges()))
	panel.add_child(go)

	var both: = CANCEL.x * 2 + GAP * 2
	var fy: = (body + 4.0 + ((FOOT - 13.0 - CANCEL.y) * 0.5))
	win.add_child(_plain("Back", Rect2(Vector2((W - both) * 0.5, fy).round(), CANCEL), back))
	win.add_child(_plain("Cancel", Rect2(Vector2((W - both) * 0.5 + CANCEL.x + GAP * 2, fy).round(), CANCEL), cancel))

	var vp: = win.get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / size.x, (vp.y - 16) / size.y))
	win.scale = Vector2(fit, fit)
	win.position = ((vp - size * fit) * 0.5).round()
	win.visible = true
	return entry



static func _plain(text: String, rect: Rect2, pressed: Callable) -> Button:
	var b: = Button.new()
	Polished.button(b)
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(pressed)
	return b

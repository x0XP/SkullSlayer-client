extends RefCounted








const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const DIR: = "res://assets/ui/travel_map/"
const LINE: = 17.0



static func has_map(art: String) -> bool:
	return art != "" and FileAccess.file_exists(DIR + art + ".json")



static func build(win: Control, m: Dictionary, answer: Callable, cancel: Callable) -> void :
	for c in win.get_children():
		c.free()
	var art: = String(m.get("art", ""))
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + art + ".json"))
	var opts: Array = m.get("opts", [])
	if String(layout.get("kind", "map")) == "list":
		_list(win, layout, art, opts, answer, cancel)
		return
	var size: = Vector2(layout["size"][0], layout["size"][1])
	var ink: = Color("#" + String(layout.get("ink", "2b1c0f")))
	win.top_level = true
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.size = size
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.z_index = 80
	var map: = _picture(DIR + art + "/map.png", Vector2(layout["map"][0], layout["map"][1]))
	map.mouse_filter = Control.MOUSE_FILTER_STOP
	win.add_child(map)
	for s: Dictionary in layout["stops"]:
		var n: = -1
		for i in opts.size():
			if String(opts[i]).strip_edges().to_lower() == String(s["name"]).to_lower():
				n = i + 1
		var r: Array = s["rect"]
		var glow: TextureRect = null
		if layout.has("hover"):
			glow = _picture(DIR + art + "/" + String(layout["hover"][0]), Vector2(r[0] + layout["hover"][1], r[1] + layout["hover"][2]))
			glow.visible = false
			win.add_child(glow)
		if s.has("icon"):
			win.add_child(_picture(DIR + art + "/" + String(s["icon"]), Vector2(s["at"][0], s["at"][1])))
		if n < 0 and layout.has("here"):
			win.add_child(_picture(DIR + art + "/" + String(layout["here"][0]), Vector2(r[0] + layout["here"][1], r[1] + layout["here"][2])))
		for t: Array in s["labels"]:
			var lines: = String(t[0]).split("\n")
			var top: = float(t[2]) + (float(t[4]) - lines.size() * LINE) * 0.5
			for i in lines.size():
				win.add_child(_label(lines[i], Rect2(t[1], top + i * LINE, t[3], LINE), ink))
		var b: = Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.position = Vector2(r[0], r[1])
		b.size = Vector2(r[2], r[3])
		if n > 0:
			b.tooltip_text = String(s["name"])
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.pressed.connect( func(): answer.call(n))
			if glow != null:
				b.mouse_entered.connect( func(): glow.visible = true)
				b.mouse_exited.connect( func(): glow.visible = false)
		else:
			b.tooltip_text = "You are here"
			b.disabled = true
		win.add_child(b)
	var cancel_at: = _cancel_at(opts)
	var cl: Array = layout.get("close", [])
	if cl.size() == 5:
		var x: = TextureButton.new()
		x.texture_normal = _texture(DIR + art + "/" + String(cl[4]))
		x.position = Vector2(cl[0], cl[1])
		x.focus_mode = Control.FOCUS_NONE
		x.tooltip_text = "Close"
		x.pressed.connect( func():
			if cancel_at > 0:
				answer.call(cancel_at)
			else:
				cancel.call())
		win.add_child(x)
	_show(win, size)



static func _list(win: Control, layout: Dictionary, art: String, opts: Array, answer: Callable, cancel: Callable) -> void :
	var W: = 340.0
	var PAD: = 12.0
	var TOP: = 38.0
	var row: Array = layout["row"]
	var step: = float(layout["step"])
	var cancel_at: = _cancel_at(opts)
	var shown: = []
	for i in opts.size():
		if i + 1 != cancel_at:
			shown.append(i)
	var size: = Vector2(W, TOP + shown.size() * step - (step - float(row[3])) + PAD)
	win.top_level = true
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.size = size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.z_index = 80
	Polished.frame(win, size, String(layout["title"]), func():
		if cancel_at > 0:
			answer.call(cancel_at)
		else:
			cancel.call())
	var icon: = _texture(DIR + art + "/" + String(layout["icon"]))
	for j in shown.size():
		var n: int = shown[j] + 1
		var b: = Button.new()
		Polished.button(b)
		b.position = Vector2(PAD, TOP + j * step)
		b.size = Vector2(W - 2 * PAD, float(row[3]))
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = String(opts[n - 1])
		b.pressed.connect( func(): answer.call(n))
		var pic: = TextureRect.new()
		pic.texture = icon
		pic.position = Vector2(layout["icon_at"][0], roundf((b.size.y - icon.get_height()) * 0.5))
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var text_x: = float(layout["text_x"])
		var l: = Win.label("%d. %s" % [j + 1, String(opts[n - 1])], Rect2(text_x, 0, b.size.x - text_x - 8, b.size.y), Polished.ORANGE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_child(l)
		win.add_child(b)
	_show(win, size)


static func _cancel_at(opts: Array) -> int:
	for i in opts.size():
		if String(opts[i]).strip_edges().to_lower() == "cancel":
			return i + 1
	return -1



static func _show(win: Control, size: Vector2) -> void :
	var vp: = win.get_viewport_rect().size
	var k: = US.s
	while k > 1.0 and (size.x * k > vp.x - 16 or size.y * k > vp.y - 16):
		k -= 1.0
	if size.x * k > vp.x - 16 or size.y * k > vp.y - 16:
		k = minf((vp.x - 16) / size.x, (vp.y - 16) / size.y)
	win.scale = Vector2(k, k)
	win.position = ((vp - size * k) * 0.5).round()
	win.visible = true


static func _texture(path: String) -> Texture2D:
	var p: = preload("res://asset_path.gd").of(path)
	return ImageTexture.create_from_image(Image.load_from_file(p)) if FileAccess.file_exists(p) else null


static func _picture(path: String, at: Vector2) -> TextureRect:
	var r: = TextureRect.new()
	r.texture = _texture(path)
	r.position = at
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r



static func _label(text: String, rect: Rect2, ink: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var s: = LabelSettings.new()
	s.font = UiFont.get_font("q8")
	s.font_size = 20
	s.font_color = ink
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

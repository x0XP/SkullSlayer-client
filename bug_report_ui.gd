extends Control





const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const Mods: = preload("res://mods.gd")

const SIZE: = Vector2(560, 512)
const PAD: = 14.0

const TYPES: = [
	["exploit", "Exploit", "Free items, gold or XP", "options_icons_18"], 
	["perf", "Performance", "Low FPS, lag or delays", "options_icons_57"], 
	["osrs", "Not like OSRS", "Stats, drops or mechanics differ", "orb_icon_12"], 
	["broken", "Broken feature", "An option, item or quest fails", "options_icons_51"], 
	["visual", "Visual", "Wrong models, textures or UI", "options_icons_22"], 
	["crash", "Crash", "The game closed or froze", "options_icons_56"], 
	["other", "Other", "Anything else", "mapfunction_55"], 
]
const TITLE_MAX: = 80
const TEXT_MAX: = 1000
const SHOT_W: = 1280
const SHOT_MAX: = 380000
const QUALITY: = ["Low", "Medium", "High", "Ultra"]
const UI_SIZES: = ["Tiny", "Small", "Medium", "Large"]
const MUTED: = Color("a8a391")
const TEXT: = Color("dbd6c2")
const GREEN: = Color("3b7833")
const GREEN_EDGE: = Color("73b359")

var main
var _panel: Control
var _type: = ""
var _tiles: = {}
var _kind_name: Label
var _kind_hint: Label
var _title: LineEdit
var _title_n: Label
var _text: TextEdit
var _text_n: Label
var _slots: Array[Control] = [null, null]
var _shots: Array = [null, null]
var _note: Label
var _fps: Array[float] = []
var _fps_t: = 0.0


func _ready() -> void :
	visible = false
	z_index = 90
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel = Control.new()
	_panel.size = SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	Polished.frame(_panel, SIZE, "Report a bug", close, SIZE.y - 46, false)

	_label("What kind of problem?", Rect2(PAD, 40, SIZE.x - 2 * PAD, 20), Win.ORANGE, "b12")
	var gap: = 4.0
	var tw: = floorf((SIZE.x - 2 * PAD - gap * (TYPES.size() - 1)) / TYPES.size())
	for i in TYPES.size():
		var t: Array = TYPES[i]
		var tile: = Button.new()
		tile.position = Vector2(PAD + i * (tw + gap), 62)
		tile.size = Vector2(tw, 66)
		tile.focus_mode = Control.FOCUS_NONE
		tile.tooltip_text = t[2]
		Polished.button(tile)
		var key: String = t[0]
		tile.pressed.connect( func(): _pick(key))
		_panel.add_child(tile)
		_tiles[key] = tile
		var ic: = _icon(Rect2((tw - 36) / 2.0, 6, 36, 32), tile)
		ic.texture = _sprite(t[3])
		var name: = _label(t[1], Rect2(2, 38, tw - 4, 26), Win.ORANGE, "p11", HORIZONTAL_ALIGNMENT_CENTER, tile)
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name.clip_text = false
		name.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_kind_name = _label("", Rect2(PAD, 132, 120, 20), Polished.GOLD, "b12")
	_kind_hint = _label("", Rect2(PAD, 132, SIZE.x - 2 * PAD, 20), TEXT, "p12")

	var y: = 158.0
	var iw: = SIZE.x - 2 * PAD
	_label("Title", Rect2(PAD, y, 200, 18), Win.ORANGE, "b12")
	_title_n = _label("0/%d" % TITLE_MAX, Rect2(PAD + iw - 80, y + 2, 80, 16), MUTED, "p11", HORIZONTAL_ALIGNMENT_RIGHT)
	_title = LineEdit.new()
	_title.position = Vector2(PAD, y + 18)
	_title.size = Vector2(iw, 24)
	_title.max_length = TITLE_MAX
	_title.placeholder_text = "A few words, like: Stuck behind the bank booth"
	_style_edit(_title)
	_title.text_changed.connect( func(t: String): _title_n.text = "%d/%d" % [t.length(), TITLE_MAX])
	_panel.add_child(_title)
	y += 50
	_label("What happened?", Rect2(PAD, y, 200, 18), Win.ORANGE, "b12")
	_text_n = _label("0/%d" % TEXT_MAX, Rect2(PAD + iw - 80, y + 2, 80, 16), MUTED, "p11", HORIZONTAL_ALIGNMENT_RIGHT)
	_text = TextEdit.new()
	_text.position = Vector2(PAD, y + 18)
	_text.size = Vector2(iw, 72)
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.placeholder_text = "What you did, what you expected and what happened instead."
	_style_edit(_text)
	_text.text_changed.connect(_text_changed)
	_panel.add_child(_text)
	y += 98

	_label("Screenshots", Rect2(PAD, y, 110, 18), Win.ORANGE, "b12")
	_label("up to 2, they show us what you saw", Rect2(PAD + 104, y + 2, iw - 104, 16), MUTED, "p11")
	y += 20
	var sw: = (iw - 10) / 2.0
	for i in 2:
		var slot: = Control.new()
		slot.position = Vector2(PAD + i * (sw + 10), y)
		slot.size = Vector2(sw, 100)
		_panel.add_child(slot)
		_slots[i] = slot
		_fill_slot(i)
	y += 108
	_note = _label("Sent with it: where you stand, your client version, ping, FPS and graphics settings.", Rect2(PAD, y, iw, 16), MUTED, "p11")

	var cancel: = _button("Cancel", Rect2(PAD, SIZE.y - 40, 110, 32))
	cancel.pressed.connect(close)

	var send: = _button("", Rect2(SIZE.x - PAD - 170, SIZE.y - 40, 170, 32))
	var fill: = ColorRect.new()
	fill.color = GREEN
	fill.position = Vector2(2, 2)
	fill.size = send.size - Vector2(4, 4)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	send.add_child(fill)
	var edge: = ReferenceRect.new()
	edge.border_color = GREEN_EDGE
	edge.border_width = 1.0
	edge.editor_only = false
	edge.position = Vector2(2, 2)
	edge.size = send.size - Vector2(4, 4)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	send.add_child(edge)
	var word: = _label("Send report", Rect2(0, 0, send.size.x, send.size.y), Color.WHITE, "b12", HORIZONTAL_ALIGNMENT_CENTER, send)
	send.mouse_entered.connect( func(): word.label_settings.font_color = Polished.GOLD)
	send.mouse_exited.connect( func(): word.label_settings.font_color = Color.WHITE)
	send.pressed.connect(_send)
	_pick("")


func _process(delta: float) -> void :
	_fps_t += delta
	if _fps_t >= 1.0:
		_fps_t = 0.0
		_fps.append(Engine.get_frames_per_second())
		if _fps.size() > 60:
			_fps.pop_front()


func is_open() -> bool:
	return visible


func open() -> void :
	place(get_viewport_rect().size)
	visible = true
	_note.text = "Sent with it: where you stand, your client version, ping, FPS and graphics settings."
	_note.label_settings.font_color = MUTED


func close() -> void :
	visible = false


func place(vp: Vector2) -> void :
	var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
	_panel.scale = Vector2(fit, fit)
	_panel.position = ((vp - SIZE * fit) * 0.5).round()


func _input(event: InputEvent) -> void :
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_ESCAPE:
		return
	close()
	get_viewport().set_input_as_handled()




func _pick(key: String) -> void :
	_type = key
	var t: Array = []
	for row in TYPES:
		if row[0] == key:
			t = row
	for k in _tiles:
		Polished.button(_tiles[k], k == key)
		for c in _tiles[k].get_children():
			if c is Label:
				c.label_settings.font_color = Polished.GOLD if k == key else Win.ORANGE
	if t.is_empty():
		_kind_name.text = ""
		_kind_hint.position.x = PAD
		_kind_hint.text = "Pick the closest one. It helps us sort the reports."
		_kind_hint.label_settings.font_color = MUTED
	else:
		_kind_name.text = t[1] + ":"
		_kind_hint.position.x = PAD + _text_width(_kind_name.text, "b12") + 6.0
		_kind_hint.text = t[2]
		_kind_hint.label_settings.font_color = TEXT
	_kind_hint.size.x = SIZE.x - PAD - _kind_hint.position.x




func _fill_slot(i: int) -> void :
	var slot: Control = _slots[i]
	for c in slot.get_children():
		c.queue_free()
	var w: = Panel.new()
	w.size = slot.size
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_theme_stylebox_override("panel", Polished.box(false, true))
	slot.add_child(w)
	if _shots[i] != null:
		var img: = Image.new()
		img.load_jpg_from_buffer(_shots[i])
		var pic: = TextureRect.new()
		pic.texture = ImageTexture.create_from_image(img)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.position = Vector2(4, 4)
		pic.size = slot.size - Vector2(8, 8)
		pic.clip_contents = true
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(pic)
		var x: = _button("X", Rect2(slot.size.x - 25, 6, 19, 19), slot)
		x.add_theme_color_override("font_color", Color("e54b23"))
		x.pressed.connect( func():
			_shots[i] = null
			_fill_slot(i))
	else:
		var bw: = slot.size.x - 24
		var cap: = _button("Capture the game", Rect2(12, slot.size.y / 2 - 30, bw, 26), slot)
		cap.pressed.connect(_capture.bind(i))
		var pick: = _button("Pick a file", Rect2(12, slot.size.y / 2 + 4, bw, 26), slot)
		pick.pressed.connect(_pick_file.bind(i))



func _capture(i: int) -> void :
	visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: = get_viewport().get_texture().get_image()
	visible = true
	_set_shot(i, img)


func _pick_file(i: int) -> void :
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		_say("This client can't open files. Use Capture the game instead.", true)
		return
	DisplayServer.file_dialog_show("Pick a screenshot", OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "", false, 
		DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.png, *.jpg, *.jpeg ; Pictures"]), 
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if not ok or paths.is_empty():
				return
			var img: = Image.load_from_file(paths[0])
			if img == null or img.is_empty():
				_say("That file is not a picture the game can read (PNG or JPEG).", true)
				return
			_set_shot(i, img))


func _set_shot(i: int, img: Image) -> void :
	if img == null or img.is_empty():
		return
	_shots[i] = _encode(img)
	_fill_slot(i)



static func _encode(src: Image) -> PackedByteArray:
	var img: = src.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() > SHOT_W:
		img.resize(SHOT_W, maxi(1, int(img.get_height() * SHOT_W / float(img.get_width()))), Image.INTERPOLATE_BILINEAR)
	for q in [0.85, 0.7, 0.55]:
		var b: = img.save_jpg_to_buffer(q)
		if b.size() <= SHOT_MAX:
			return b
	img.resize(maxi(1, img.get_width() / 2), maxi(1, img.get_height() / 2), Image.INTERPOLATE_BILINEAR)
	return img.save_jpg_to_buffer(0.6)




func _text_changed() -> void :
	if _text.text.length() > TEXT_MAX:
		_text.text = _text.text.substr(0, TEXT_MAX)
		_text.set_caret_line(_text.get_line_count() - 1)
		_text.set_caret_column(_text.get_line(_text.get_line_count() - 1).length())
	_text_n.text = "%d/%d" % [_text.text.length(), TEXT_MAX]


func _send() -> void :
	if _type == "":
		_say("Pick what kind of problem it is first.", true)
		return
	if _title.text.strip_edges() == "":
		_say("Give the report a title first.", true)
		_title.grab_focus()
		return
	var n: = 0
	for i in 2:
		if _shots[i] != null:
			n += 1
			main.net.send_line("bugshot %d %s" % [n, Marshalls.raw_to_base64(_shots[i])])
	main.net.send_line("bugsend " + JSON.stringify({"type": _type, "title": _title.text.strip_edges(), "text": _text.text.strip_edges(), 
		"shots": n, "client": _client(), "log": _log_tail()}))
	_title.text = ""
	_text.text = ""
	_title_n.text = "0/%d" % TITLE_MAX
	_text_n.text = "0/%d" % TEXT_MAX
	_shots = [null, null]
	for i in 2:
		_fill_slot(i)
	_pick("")
	close()



func _client() -> Dictionary:
	var c: = {"os": "%s %s" % [OS.get_name(), OS.get_version()], "gpu": RenderingServer.get_video_adapter_name(), 
		"renderer": RenderingServer.get_current_rendering_driver_name(), "res": "%dx%d" % [get_window().size.x, get_window().size.y], 
		"fps_now": int(Engine.get_frames_per_second())}
	var pads: = preload("res://gamepad.gd").report()
	if pads != "":
		c["pads"] = pads
	if not _fps.is_empty():
		var lo: = 1000000000.0
		var sum: = 0.0
		for f in _fps:
			lo = minf(lo, f)
			sum += f
		c["fps_min"] = int(lo)
		c["fps_avg"] = int(round(sum / _fps.size()))
	var menu = main.get("esc_menu")
	if menu != null:
		var gq = menu._val("gq")
		c["preset"] = QUALITY[clampi(int(gq if gq != null else 2), 0, 3)]
		var hs = menu._val("hud_size")
		if hs != null:
			c["ui"] = UI_SIZES[clampi(int(hs), 0, 3)]
	var gfx = main.get("gfx")
	if gfx != null and "p" in gfx:
		c["texpack"] = str(gfx.p.get("tex_pack", ""))
	var side = main.get("side")
	if side != null:
		var on: = []
		for m in Mods.LIST:
			if Mods.on(side, m[0]):
				on.append(m[1])
		c["mods"] = ", ".join(on)
	return c



static func _log_tail(lines: = 30) -> Array:

	var f: = FileAccess.open(str(ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/skullslayer.log")), FileAccess.READ)
	if f == null:
		return []
	var size: = f.get_length()
	f.seek(maxi(0, size - 12000))
	var text: = f.get_buffer(size - f.get_position()).get_string_from_utf8()
	var all: = text.split("\n", false)
	var out: = []
	for i in range(maxi(0, all.size() - lines), all.size()):
		out.append(all[i].substr(0, 300))
	return out


func _say(text: String, warn: = false) -> void :
	_note.text = text
	_note.label_settings.font_color = Color("ff7b5a") if warn else MUTED




func _sprite(name: String) -> Texture2D:
	return Win.sprite(name)


func _label(text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT, parent: Control = null) -> Label:
	var l: = Win.label(text, rect, colour, font, 12 if font == "p11" else 16)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else _panel).add_child(l)
	l.position = rect.position
	l.size = rect.size
	return l


func _icon(rect: Rect2, parent: Control = null) -> TextureRect:
	var t: = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.position = rect.position
	t.size = rect.size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else _panel).add_child(t)
	return t


func _button(text: String, rect: Rect2, parent: Control = null) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Polished.button(b)
	(parent if parent != null else _panel).add_child(b)
	return b


func _style_edit(edit: Control) -> void :
	edit.add_theme_font_override("font", UiFont.get_font("p12"))
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_color_override("font_placeholder_color", MUTED)
	edit.add_theme_color_override("caret_color", Polished.GOLD)
	for st in ["normal", "focus", "read_only"]:
		var b: = Polished.box(false, true)
		b.content_margin_left = 6
		b.content_margin_right = 6
		b.content_margin_top = 3
		b.content_margin_bottom = 3
		edit.add_theme_stylebox_override(st, b)


func _text_width(text: String, font: String) -> float:
	return UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x

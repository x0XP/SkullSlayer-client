extends Control



const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const Scroll: = preload("res://quest_scroll.gd")
const INK: = Color8(50, 30, 37)
const CENTRE_X: = 245.0
const TEXT_W: = 200.0
const WIDE: = 340.0
const ICON_AT: = Vector2(106, 160)
const FONT: = "p12"
const LINE: = 15.0

signal track_requested(quest: String)

var side: Control
var tracked_quest: = ""
var journal: Control
var popup: Control
var _popup_timer: = -1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 40


func is_open() -> bool:
	return journal != null or popup != null



static func bb(t: String) -> String:
	var re: = RegEx.new()
	re.compile("<col=([0-9a-fA-F]{6})>")
	var s: = re.sub(t, "[color=#$1]", true)
	return s.replace("</col>", "[/color]").replace("<str>", "[s][color=#7a1b0c]").replace("</str>", "[/color][/s]")\
	.replace("<br>", "\n").replace("<BR>", "\n")


func open_journal(q: Dictionary) -> void :
	close_journal()
	var state: = int(q.get("s", 0))
	var sc: = _scroll(Vector2(0, 360), false)
	journal = sc
	var title: = _line(sc, String(q["n"]), 54, WIDE)
	title.add_theme_color_override("font_color", Color(0.5, 0.0, 0.0))
	var top: = 80.0 if q.get("text", false) else 100.0
	if not q.get("text", false):
		var status: String = ["Not started", "In progress", "Complete"][clampi(state, 0, 2)]
		_line(sc, "%s  -  %d quest point%s%s" % [status, int(q.get("p", 0)), "" if int(q.get("p", 0)) == 1 else "s", "  -  Members" if q.get("m", false) else ""], 74, WIDE)
	var body: = RichTextLabel.new()
	body.bbcode_enabled = true
	body.position = Vector2(CENTRE_X - (WIDE) / 2.0, top)
	body.size = Vector2(WIDE, sc.size.y - top - 74)
	body.scroll_active = true
	body.add_theme_font_override("normal_font", UiFont.get_font(FONT))
	body.add_theme_font_size_override("normal_font_size", 16)
	body.add_theme_constant_override("line_separation", int(LINE) - 16)
	body.add_theme_color_override("default_color", INK)
	var text: = ""
	for l in q.get("j", []):
		text += bb(String(l)) + "\r\n"

	var rewards: Array = q.get("r", [])
	if not rewards.is_empty():
		text += "\r\n[color=#7a1b0c]Rewards[/color]\r\n"


		for r in rewards:
			text += String(r) + "\r\n"

	body.append_text("[center]" + text + "[/center]")
	sc.inner.add_child(body)
	_close_mark(sc, close_journal)
	if q.get("g", false) and state != 2 and preload("res://mods.gd").on(side, "mod_quest_helper"):
		var tracked: bool = tracked_quest == String(q["n"])
		sc.inner.add_child(_link("Stop tracking" if tracked else "Track quest", Vector2(CENTRE_X - 75, sc.size.y - 70), Vector2(150, 20), HORIZONTAL_ALIGNMENT_CENTER, 
			func():
				track_requested.emit("" if tracked else String(q["n"]))
				close_journal()))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE




func open_text(msg: Dictionary) -> void :
	open_journal({"n": String(msg.get("n", "")), "j": msg.get("j", []), "text": true})


func close_journal() -> void :
	if journal != null:
		journal.get_parent().queue_free()
		journal = null



func on_done(msg: Dictionary) -> void :
	close_popup()
	var lines: Array[String] = []
	for r in msg.get("r", []):
		lines.append_array(_wrap(String(r)))
	var sc: = _scroll(Vector2(0, 320 + maxf(0.0, (lines.size() - 5) * LINE)), true)
	popup = sc
	_line(sc, "Congratulations!", 64)
	_line(sc, "You have completed %s!" % String(msg["n"]), 85, WIDE)
	_line(sc, "You are awarded:", 109)
	var y: = 126.0
	for l in lines:
		_line(sc, l, y, WIDE)
		y += LINE
	_line(sc, "Total Quest Points: %d" % int(msg.get("qp", 0)), maxf(239.0, y + 38.0))
	_icon(sc, int(msg.get("i", -1)))
	_close_mark(sc, close_popup)
	sc.mouse_filter = Control.MOUSE_FILTER_STOP
	sc.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			close_popup())
	_popup_timer = 14.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_popup() -> void :
	if popup != null:
		popup.get_parent().queue_free()
		popup = null
	_popup_timer = -1.0


func _process(delta: float) -> void :
	if _popup_timer >= 0.0:
		_popup_timer -= delta
		if _popup_timer < 0.0:
			close_popup()


func _input(event: InputEvent) -> void :
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
		if popup != null:
			close_popup()
			get_viewport().set_input_as_handled()
		elif journal != null:
			close_journal()
			get_viewport().set_input_as_handled()




func _scroll(size_px: Vector2, rosette: bool) -> Control:
	size_px = Vector2(Scroll.WIDTH, maxf(size_px.y, Scroll.ART_H))
	var holder: = Control.new()
	holder.size = size_px
	var f: = preload("res://window_fit.gd").fit(size_px, get_viewport_rect().size)
	holder.scale = Vector2(f["scale"], f["scale"])
	holder.position = f["pos"]
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sc: = Scroll.new()
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(sc)
	sc.setup(size_px, rosette)
	add_child(holder)
	return sc



func _line(sc: Control, text: String, y: float, w: = TEXT_W) -> Label:
	var l: = _label(text, FONT, INK, 16)
	l.position = Vector2(CENTRE_X - w / 2.0, y)
	l.size = Vector2(w, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sc.inner.add_child(l)
	return l



func _wrap(text: String) -> Array[String]:
	var font: = UiFont.get_font(FONT)
	var out: Array[String] = []
	var cur: = ""
	for word in text.split(" ", false):
		var next: = word if cur == "" else cur + " " + word
		if cur != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > TEXT_W:
			out.append(cur)
			next = word
		cur = next
	out.append(cur)
	return out



func _icon(sc: Control, item: int) -> void :
	var img: Image = preload("res://asset_bundle.gd").image("res://assets/ui/items/%d.png" % item) if item >= 0 else null
	if img == null:
		return
	var r: = TextureRect.new()
	r.texture = ImageTexture.create_from_image(img)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.position = ICON_AT - r.texture.get_size()
	r.size = r.texture.get_size() * 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc.inner.add_child(r)



func _close_mark(sc: Control, on_click: Callable) -> void :
	var c: = Control.new()
	c.position = Scroll.CLOSE.position
	c.size = Scroll.CLOSE.size
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())
	sc.inner.add_child(c)


func _link(text: String, pos: Vector2, size_px: Vector2, align: int, on_click: Callable) -> Label:
	var l: = _label(text, "p12", Color(0, 0, 0.5), 16)
	l.position = pos
	l.size = size_px
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	l.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())
	return l


func _label(text: String, font_name: String, colour: Color, size_px: int) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFont.get_font(font_name))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

extends Control








const UiFont: = preload("res://ui_font.gd")
const GOLD: = Color(0.89, 0.71, 0.33)
const HEAD: = Color(0.92, 0.88, 0.74)
const MUTED: = Color(0.64, 0.62, 0.54)
const EPIC: = Color("c06bff")
const ACH_SECONDS: = 4.5
const SKIN_SECONDS: = 8.0
const SLIDE: = 0.35
const BANNER_FADE: = 0.3

var blocked: = Callable()
var _queue: Array = []
var _hold: = 0.0
var _plate: PanelContainer
var _scroll: Control
var _scroll_up: = false
var _rank: = ""
var _big: Label
var _small: Label
var _banner_left: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 45
	_big = _banner_label()
	_small = _banner_label()
	_small.add_theme_color_override("font_color", Color(1, 1, 1))
	get_viewport().size_changed.connect(_layout)
	_layout()






func toast(head: String, title: String, lines: Array = [], secs: float = ACH_SECONDS, delay: float = 0.0, icon: Texture2D = null, title_col: Color = HEAD) -> void :
	_queue.append({"head": head, "title": title, "lines": lines, "secs": secs, "icon": icon, "title_col": title_col})
	_hold = maxf(_hold, delay)


func announce(text: String) -> void :
	text = text.strip_edges().replace("\n", " ")
	if text == "":
		return
	if _scroll_up:
		_scroll.show_text(text)
	elif not _queue.is_empty() and _queue[0].has("announce"):
		_queue[0] = {"announce": text}
	else:
		_queue.push_front({"announce": text})



func on_ach(msg: Dictionary) -> void :
	_rank = str(msg.get("rank", ""))



func on_done(msg: Dictionary) -> bool:
	var rank: = str(msg.get("rank", ""))
	var up: = _rank != "" and rank != "" and rank != _rank
	_rank = rank
	var sub: = "+%d points" % int(msg.get("pts", 0))
	if up:
		sub += "  -  New rank: %s" % rank
	toast("ACHIEVEMENT UNLOCKED", str(msg.get("n", "")), [sub])
	return up



func on_skinbound(msg: Dictionary) -> void :
	var img: = preload("res://asset_bundle.gd").image("res://assets/ui/items/%d.png" % int(msg.get("item", 0)))
	var tex: Texture2D = ImageTexture.create_from_image(img) if img != null else null
	toast("BOUND TO ACCOUNT", str(msg.get("name", "")), ["Right-click your %s and pick Skin to apply it." % str(msg.get("base", "item"))], 
		SKIN_SECONDS, 0.0, tex, EPIC)


func _process(delta: float) -> void :
	var real: = delta / maxf(Engine.time_scale, 0.001)
	if _banner_left > 0.0:
		_banner_left -= real
		var a: = clampf(_banner_left / BANNER_FADE, 0.0, 1.0)
		_big.modulate.a = a
		_small.modulate.a = a
		if _banner_left <= 0.0:
			banner_clear()
	_hold = maxf(_hold - real, 0.0)
	if _hold > 0.0 or _queue.is_empty() or _plate != null or _scroll_up:
		return
	if blocked.is_valid() and blocked.call():
		return
	var next: Dictionary = _queue.pop_front()
	if next.has("announce"):
		_show_scroll(next["announce"])
	else:
		_show_plate(next)


func _show_scroll(text: String) -> void :
	if _scroll == null:
		_scroll = preload("res://announce.gd").new()
		add_child(_scroll)
		_scroll.finished.connect( func(): _scroll_up = false)
	_scroll_up = true
	_scroll.show_text(text)


func _show_plate(a: Dictionary) -> void :
	var vp: = get_viewport_rect().size
	var s: = clampf(preload("res://ui_scale.gd").screen(), 0.6, 4.0)
	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.075, 0.06, 0.96)
	sb.border_color = GOLD
	sb.set_border_width_all(maxi(int(2.0 * s), 2))
	sb.set_corner_radius_all(int(4.0 * s))
	sb.content_margin_left = 22.0 * s
	sb.content_margin_right = 22.0 * s
	sb.content_margin_top = 12.0 * s
	sb.content_margin_bottom = 12.0 * s
	_plate.add_theme_stylebox_override("panel", sb)
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", int(2.0 * s))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon: Texture2D = a.get("icon")
	if icon != null:
		var row: = HBoxContainer.new()
		row.add_theme_constant_override("separation", int(16.0 * s))
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_plate.add_child(row)
		row.add_child(_plate_icon(icon, a.get("title_col", HEAD), s))
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(col)
	else:
		_plate.add_child(col)
	col.add_child(_plate_label(a["head"], 14.0 * s, GOLD))
	col.add_child(_plate_label(a["title"], 26.0 * s, a.get("title_col", HEAD), true))
	for line in a["lines"]:
		col.add_child(_plate_label(line, 16.0 * s, MUTED))
	add_child(_plate)
	_plate.reset_size()
	var w: = _plate.size.x
	_plate.position = Vector2((vp.x - w) / 2.0, - _plate.size.y - 10.0)
	var rest: = Vector2(_plate.position.x, 70.0 * s)
	var tw: = create_tween()
	tw.tween_property(_plate, "position", rest, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(a["secs"])
	tw.tween_property(_plate, "modulate:a", 0.0, SLIDE)
	tw.finished.connect( func():
		_plate.queue_free()
		_plate = null)



func _plate_icon(tex: Texture2D, glow: Color, s: float) -> Control:
	var box: = Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = tex.get_size() * 2.0 * s
	var halo: = TextureRect.new()
	halo.texture = preload("res://weapon_skin_fx.gd")._soft()
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.stretch_mode = TextureRect.STRETCH_SCALE
	halo.modulate = Color(glow, 0.35)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.set_anchors_preset(Control.PRESET_FULL_RECT)
	halo.offset_left = -10.0 * s
	halo.offset_top = -10.0 * s
	halo.offset_right = 10.0 * s
	halo.offset_bottom = 10.0 * s
	box.add_child(halo)
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(t)
	return box


func _plate_label(text: String, px: float, col: Color, big: = false) -> Label:
	var l: = Label.new()
	l.text = text
	UiFont.hud(l, UiFont.snap(px) if big else 16, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l




func banner(big: String, small: String = "", secs: float = 3.0, colour: Color = GOLD) -> void :
	_big.text = big
	_big.add_theme_color_override("font_color", colour)
	_small.text = small
	_big.visible = true
	_small.visible = small != ""
	_big.modulate.a = 1.0
	_small.modulate.a = 1.0
	_banner_left = secs


func banner_text(big: String) -> void :
	_big.text = big


func banner_small(small: String) -> void :
	_small.text = small
	_small.visible = small != "" and _banner_left > 0.0


func banner_clear() -> void :
	_banner_left = 0.0
	_big.visible = false
	_small.visible = false



func banner_visible() -> bool:
	return _banner_left > 0.0


func _banner_label() -> Label:
	var l: = Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiFont.hud(l, 24, GOLD)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	add_child(l)
	return l


func _layout() -> void :
	var vp: = get_viewport().get_visible_rect().size
	var s: = clampf(preload("res://ui_scale.gd").screen(941.0), 0.6, 4.0)
	UiFont.resize(_big, UiFont.snap(58.0 * s))
	UiFont.resize(_small, UiFont.snap(24.0 * s))
	_big.size = Vector2(vp.x, 58.0 * s * 1.5)
	_small.size = Vector2(vp.x, 24.0 * s * 1.5)
	_big.position = Vector2(0, vp.y * 0.2)
	_small.position = Vector2(0, vp.y * 0.2 + 84.0 * s)

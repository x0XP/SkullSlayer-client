extends Control







const Polished: = preload("res://polished_ui.gd")
const Win: = preload("res://osrs_window.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(660, 430)
const CATS: = Rect2(16, 42, 150, 336)
const SEARCH: = Rect2(176, 42, 468, 26)
const GRID: = Rect2(176, 74, 468, 304)
const CARD: = Vector2(146, 146)

var main
var _msg: = {}
var _cat: = 0
var _turn: = 0
var _armed: = -1
var _cat_box: VBoxContainer
var _cards: GridContainer
var _hint: Label
var _turn_label: Label
var _search: LineEdit
var _query: = ""


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func is_open() -> bool:
	return visible


func close() -> void :
	if _search != null and _search.has_focus():
		_search.release_focus()
	visible = false



func on_build(msg: Dictionary) -> void :
	if msg.get("close", false):
		close()
		return
	_msg = msg
	_armed = -1
	_cat = clampi(_cat, 0, maxi(0, (msg.get("cats", []) as Array).size() - 1))
	for c in get_children():
		c.free()
	Polished.frame(self, SIZE, String(msg.get("title", "Build furniture")), close, 382)
	_cat_box = VBoxContainer.new()
	_cat_box.add_theme_constant_override("separation", 4)
	_scroll(CATS).add_child(_cat_box)
	_search = LineEdit.new()
	_search.position = SEARCH.position
	_search.size = SEARCH.size
	_search.placeholder_text = "Search rooms..." if String(msg.get("target", "")).begins_with("r") else "Search furniture..."
	_search.text = _query
	_search.focus_mode = Control.FOCUS_CLICK
	_search.add_theme_font_override("font", preload("res://ui_font.gd").get_font("p12"))
	_search.add_theme_font_size_override("font_size", 16)
	_search.add_theme_color_override("font_color", Polished.ORANGE)
	_search.add_theme_color_override("font_placeholder_color", Color("9a8a6a"))
	_search.add_theme_stylebox_override("normal", Polished.box(false, true))
	_search.add_theme_stylebox_override("focus", Polished.box(true, true))
	_search.text_changed.connect( func(t: String):
		_query = t
		_armed = -1
		_fill.call_deferred())
	_search.text_submitted.connect( func(_t: String): _search.release_focus())
	add_child(_search)
	_cards = GridContainer.new()
	_cards.columns = 3
	_cards.add_theme_constant_override("h_separation", 8)
	_cards.add_theme_constant_override("v_separation", 8)
	_scroll(GRID).add_child(_cards)
	_hint = _label("", Rect2(16, 389, 628, 24), Polished.ORANGE, "p12")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hint.clip_text = true
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_hint)
	_fill()
	var vp: = get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
	scale = Vector2(fit, fit)
	position = ((vp - SIZE * fit) * 0.5).round()
	visible = true


func _scroll(rect: Rect2) -> Control:
	var scroll: = ScrollContainer.new()
	scroll.position = rect.position
	scroll.size = rect.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	return scroll


func _label(text: String, rect: Rect2, colour: Color, font: = "b12") -> Label:
	var l: = Win.label(text, rect, colour, font)
	l.set_meta("no_pixel_aa", true)
	return l


func _button(text: String, rect: Rect2, on_click: Callable, selected: = false) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Polished.button(b, selected)
	b.pressed.connect(on_click)
	add_child(b)
	return b


func _fill() -> void :
	for c in _cat_box.get_children():
		c.free()
	for c in _cards.get_children():
		c.free()
	var cats: Array = _msg.get("cats", [])
	for i in cats.size():
		var b: = _button(String(cats[i][0]), Rect2(0, 0, CATS.size.x - 14, 28), func():
			_cat = i
			_armed = -1
			_query = ""
			_search.text = ""
			_fill.call_deferred(), i == _cat and _query.strip_edges() == "")
		remove_child(b)
		_cat_box.add_child(b)
	if cats.is_empty():
		_hint.text = "Nothing can be built here."
		return
	var q: = _query.strip_edges().to_lower()
	var shown: = 0
	for c in cats:
		if q == "" and c != cats[_cat]:
			continue
		for it in c[1]:
			if q == "" or q in String(it[1]).to_lower():
				_card(it)
				shown += 1
	if shown == 0:
		_hint.text = "No furniture matches your search."
		return
	if _armed < 0:
		_hint.text = "Click a piece to see its materials, again to place it with the mouse." if bool(_msg.get("free", false)) else ("Click a room to see its cost, again to build it." if String(_msg.get("target", "")).begins_with("r") else "Click a piece to see its materials, again to build it.")


func _card(it: Array) -> void :
	var id: = int(it[0])
	var card: = Button.new()
	card.custom_minimum_size = CARD
	card.focus_mode = Control.FOCUS_NONE
	card.tooltip_text = "%s\n%s%s" % [it[1], it[4], _xp_text(float(it[3]), "\n")]
	Polished.button(card, _armed == id)
	card.pressed.connect( func(): _pick(it))
	var icon: = TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

	icon.position = Vector2((CARD.x - 72) / 2, 6)
	icon.size = Vector2(72, 64)
	var items = main.items_ui if main != null and "items_ui" in main else null
	icon.texture = items.icon_for(int(it[7]), 1) if items != null and it.size() > 7 and int(it[7]) > 0 else null
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	if icon.texture == null and String(it[4]) != "":
		var cost: = _label(String(it[4]), Rect2(4, 28, CARD.x - 8, 20), Color.WHITE, "p12")
		cost.clip_text = true
		cost.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cost)
	var name_label: = _label(_two_lines(String(it[1]), CARD.x - 12), Rect2(4, 72, CARD.x - 8, 40), Polished.ORANGE)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(name_label)
	var level: = _label("Level %d" % int(it[2]), Rect2(4, 118, CARD.x - 8, 20), Polished.GOLD)
	level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(level)
	_cards.add_child(card)



func _two_lines(text: String, width: float) -> String:
	var font: = preload("res://ui_font.gd").get_font("b12")
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= width:
		return text
	var words: = text.split(" ")
	for cut in range(words.size() - 1, 0, -1):
		var first: = " ".join(words.slice(0, cut))
		if font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= width:
			return first + "\n" + " ".join(words.slice(cut))
	return text


func _xp(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.1))



func _xp_text(v: float, sep: String) -> String:
	return "" if v <= 0.0 else "%s%s XP" % [sep, _xp(v)]



func _pick(it: Array) -> void :
	var id: = int(it[0])
	if _armed == id:
		if String(it[4]).begins_with("Upgrade of"):
			_hint.text = String(it[4]).split(":")[0] + ": build that first, then use its Upgrade option in building mode."
			_hint.tooltip_text = _hint.text
			return
		if bool(_msg.get("free", false)) and main != null and "house_place" in main and main.house_place != null:
			main.house_place.start(it)
			close()
			return
		main.net.send_line("housebuild place %s %d %d" % [String(_msg.get("target", "")), id, _turn])
		return
	_armed = id
	_hint.text = "%s%s. Click again to %s." % [it[4], _xp_text(float(it[3]), ", "), "place it" if bool(_msg.get("free", false)) else "build"]
	_hint.tooltip_text = _hint.text
	_fill.call_deferred()


func _input(event: InputEvent) -> void :

	if _search != null and _search.has_focus() and event is InputEventMouseButton and event.pressed and not _search.get_global_rect().has_point(event.position):
		_search.release_focus()
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

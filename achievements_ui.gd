extends CanvasLayer







signal closed
signal wardrobe_requested
signal refresh_requested

const MainMenu: = preload("res://main_menu.gd")
const UiStyle: = preload("res://ui_style.gd")
const UiFont: = preload("res://ui_font.gd")
const Bundle: = preload("res://asset_bundle.gd")
const DESIGN: = Vector2(1672, 941)
const SIZE: = Vector2(1160, 732)
const GOLD: = UiStyle.GOLD
const HEAD: = UiStyle.HEAD
const TEXT: = UiStyle.TEXT
const MUTED: = UiStyle.MUTED
const DIM: = UiStyle.DIM
const GREEN: = Color(0.29, 0.48, 0.21)
const CRIMSON: = Color(0.62, 0.11, 0.12)
const LINE: = Color(0.23, 0.21, 0.14)
const BRASS: = Color(0.36, 0.3, 0.16)
const TIERS: = {"easy": 1, "medium": 2, "hard": 3, "elite": 4}

const RANKS: = [
	["Bronze", 0, Color("c88a4a"), Color("7a4a20"), Color("20130a")], 
	["Iron", 100, Color("a3a39e"), Color("55554f"), Color("141413")], 
	["Steel", 300, Color("c9d3da"), Color("6b757c"), Color("1d2328")], 
	["Mithril", 700, Color("6372d4"), Color("27306a"), Color("ffffff")], 
	["Adamant", 1200, Color("5a9a62"), Color("234a29"), Color("ffffff")], 
	["Rune", 1900, Color("4fa8bd"), Color("1a4f5c"), Color("ffffff")], 
	["Dragon", 2600, Color("c2382e"), Color("5a1310"), Color("ffffff")], 
]

const RANK_HELMS: = [1139, 1137, 1141, 1143, 1145, 1147, 1149]

const RANKED: = [
	["First Rating", "easy", "Win a ranked match."], 
	["Climber", "hard", "Win 25 ranked matches."], 
	["Every Kit", "hard", "Win a ranked match in Pure, Zerker, Max main and F2P."], 
	["Top Ten", "elite", "Reach the top 10 of a ranked ladder."], 
]
const MONTHS: = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var rows: Array = []
var points: = 0
var rank_name: = "Bronze"
var player_name: = ""
var show_rank: = true
var show_title: = true
var worn_title: = ""
var role_titles: Array = []
var _cat: = "all"
var _show: = "all"
var _root: Control
var _panel: Panel
var _x: Button
var _body: Control
var _s: = 1.0
var _extent: = SIZE
var _helms: = {}
var lazy: = OS.has_feature("web")
var _later: Array = []
const LAZY_FIRST: = 14
const LAZY_USEC: = 5000
var _nav_scroll: = 0


func _ready() -> void :
	layer = 112
	visible = false
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = Theme.new()
	_root.theme.default_font = UiStyle.font("p12")
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	var dim: = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.015, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, false, true))
	_root.add_child(_panel)
	get_viewport().size_changed.connect(_layout)



func _process(_delta: float) -> void :
	if _later.is_empty():
		return
	var t0: = Time.get_ticks_usec()
	while not _later.is_empty() and Time.get_ticks_usec() - t0 < LAZY_USEC:
		var l: Array = _later.pop_front()
		(l[0] as Control).add_child(_row(l[1]))


func is_open() -> bool:
	return visible


func open() -> void :
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_layout()
	refresh_requested.emit()


func close() -> void :
	if not visible:
		return
	visible = false
	_later = []
	closed.emit()



func on_ach(msg: Dictionary) -> void :
	rows = []
	role_titles = msg.get("role_titles", [])
	for a in msg.get("list", []):
		rows.append(a)
	for r in RANKED:
		rows.append({"id": "ranked_" + str(r[0]), "c": "Ranked", "t": r[1], "n": r[0], "d": r[2], "cur": 0, "goal": 1, "done": false, "soon": true, "title": ""})
	points = int(msg.get("pts", 0))
	rank_name = str(msg.get("rank", "Bronze"))
	worn_title = str(msg.get("title", ""))
	show_rank = bool(msg.get("show_rank", true))
	show_title = bool(msg.get("show_title", true))
	_layout()



func on_achp(msg: Dictionary) -> void :
	for pair in msg.get("p", []):
		for a in rows:
			if a.get("id", "") == pair[0]:
				a["cur"] = pair[1]




func _live() -> Array:
	return rows.filter( func(a): return not a.get("soon", false))


func _earned(list: Array) -> int:
	return list.filter( func(a): return a.get("done", false)).size()


func _categories() -> Array:
	var out: Array = []
	for a in rows:
		if not out.has(str(a["c"])):
			out.append(str(a["c"]))
	return out


func _rank_index() -> int:
	var idx: = 0
	for i in RANKS.size():
		if points >= int(RANKS[i][1]):
			idx = i
	return idx


static func day_text(day: int) -> String:
	var d: = Time.get_date_dict_from_unix_time(day * 86400)
	return "%d %s" % [int(d["day"]), MONTHS[int(d["month"]) - 1]]




func _layout() -> void :
	if not visible:
		return
	var vp: = get_viewport().get_visible_rect().size
	_s = 1.0
	var k: float = maxf(1.0, preload("res://ui_scale.gd").window(vp, SIZE, 24.0))
	_extent = Vector2(minf(SIZE.x, (vp.x - 24) / k), minf(SIZE.y, (vp.y - 24) / k))
	_root.theme.default_font_size = 16
	_panel.scale = Vector2(k, k)
	_panel.size = _extent
	_panel.position = ((vp - _extent * k) * 0.5).floor()
	_rebuild()


func _rebuild() -> void :
	if _body != null:
		_body.queue_free()
	if _x != null:
		_x.queue_free()
	var m: = MarginContainer.new()
	m.size = _extent
	for edge in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + edge, _px(18.0))
	_body = m
	_panel.add_child(m)
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", _px(12.0))
	m.add_child(col)
	col.add_child(_head())
	col.add_child(_summary())
	var body: = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", _px(20.0))
	col.add_child(body)
	body.add_child(_nav())
	body.add_child(_list())
	_x = Button.new()
	_x.text = "X"
	_x.focus_mode = Control.FOCUS_NONE
	_x.tooltip_text = "Close"
	_font(_x, 18.0, true)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		_x.add_theme_color_override(k, Color(0.95, 0.9, 0.7))
	_x.add_theme_stylebox_override("normal", _box(Color(0.06, 0.06, 0.055, 0.95), Color(0.4, 0.34, 0.2), 2.0, 0.0))
	_x.add_theme_stylebox_override("hover", _box(Color(0.13, 0.13, 0.11, 0.97), Color(0.8, 0.64, 0.28), 2.0, 0.0))
	_x.add_theme_stylebox_override("pressed", _box(Color(0.13, 0.13, 0.11, 0.97), Color(0.8, 0.64, 0.28), 2.0, 0.0))
	_x.position = Vector2(_extent.x - 54.0, 18.0)
	_x.size = Vector2(28.0, 28.0)
	_x.pressed.connect(close)
	_panel.add_child(_x)



func _head() -> Control:
	var h: BoxContainer = VBoxContainer.new() if _extent.x < 850 else HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var live: = _live()
	var t: = _label("Achievements", 40.0, GOLD)
	h.add_child(t)
	var n: = _label("%d of %d earned" % [_earned(live), live.size()], 17.0, MUTED)
	n.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(n)
	var fill: = Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(fill)
	var seg: = HBoxContainer.new()
	seg.add_theme_constant_override("separation", 0)
	for opt in [["all", "All"], ["open", "In progress"], ["done", "Earned"]]:
		var b: = _toggle(str(opt[1]), _show == opt[0])
		var key: String = opt[0]
		b.pressed.connect( func():
			_show = key
			_rebuild())
		seg.add_child(b)
	h.add_child(seg)
	var room: = Control.new()
	room.custom_minimum_size = Vector2(56.0 * _s, 0)
	h.add_child(room)
	return h






func _summary() -> Control:
	var p: = PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color("30281e"), LINE, 1, 8))
	var idx: = _rank_index()
	var next: Variant = RANKS[idx + 1] if idx + 1 < RANKS.size() else null
	var left: = VBoxContainer.new()
	left.add_child(_label("%d points  |  %s rank" % [points, rank_name], 16, GOLD))
	left.add_child(_label("%d points until %s" % [int(next[1]) - points, next[0]], 16, MUTED) if next != null else _label("The top rank", 16, MUTED))
	var room: = _extent.x - _px(18.0) * 2 - 16.0
	var ladder: = _ladder(idx, true)
	var side: = left.get_combined_minimum_size().x + _px(26.0) + ladder.get_combined_minimum_size().x <= room
	if not side and ladder.get_combined_minimum_size().x > room:
		ladder = _ladder(idx, false)
	var box: BoxContainer = HBoxContainer.new() if side else VBoxContainer.new()
	box.add_theme_constant_override("separation", _px(26.0) if side else _px(8.0))
	box.add_child(left)
	box.add_child(ladder)
	p.add_child(box)
	return p



func _ladder(idx: int, names: bool) -> HBoxContainer:
	var ladder: = HBoxContainer.new()
	ladder.set_meta("rank_ladder", true)
	ladder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ladder.add_theme_constant_override("separation", _px(6.0))
	for i in RANKS.size():
		var r: Array = RANKS[i]
		var cell: = VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", _px(4.0))
		var bar: = PanelContainer.new()
		var sb: = StyleBoxFlat.new()
		sb.bg_color = r[2].lerp(r[3], 0.45)
		sb.border_color = r[3]
		sb.set_border_width_all(1)
		sb.content_margin_left = 4.0
		sb.content_margin_right = 4.0
		sb.content_margin_top = 5.0
		sb.content_margin_bottom = 5.0
		if i == idx:
			sb.border_color = GOLD
			sb.border_width_bottom = 3
		bar.add_theme_stylebox_override("panel", sb)
		bar.modulate.a = 1.0 if i <= idx else 0.32
		var inner: = HBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", _px(3.0))
		var helm: = TextureRect.new()
		helm.texture = _helm(int(RANK_HELMS[i]))
		helm.custom_minimum_size = Vector2(26.0, 23.0)
		helm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		helm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		helm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(helm)
		if names:
			var nm: = _label(str(r[0]), 16.0, r[4])
			nm.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
			nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			inner.add_child(nm)
		else:
			helm.tooltip_text = str(r[0])
		bar.add_child(inner)
		cell.add_child(bar)
		var pts: = _label("%d pts" % int(r[1]), 13.0, DIM if i > idx else MUTED)
		pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(pts)
		ladder.add_child(cell)
	return ladder



func _helm(id: int) -> Texture2D:
	if not _helms.has(id):
		var img: = Bundle.image("res://assets/ui/items/%d.png" % id)
		_helms[id] = ImageTexture.create_from_image(img) if img != null else null
	return _helms[id]



func _nav() -> Control:
	var v: = VBoxContainer.new()
	v.custom_minimum_size = Vector2(190.0, 0)
	v.add_theme_constant_override("separation", _px(2.0))
	var who: = HBoxContainer.new()
	who.add_theme_constant_override("separation", _px(10.0))
	who.add_child(_rank_tag(rank_name))
	var nm: = _label(player_name if player_name != "" else "You", 24.0, HEAD)
	nm.clip_text = true
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(nm)
	v.add_child(who)
	var titled: Array = rows.filter( func(a): return str(a.get("title", "")) != "")
	if not titled.is_empty() or not role_titles.is_empty():
		v.add_child(_label("Title: [%s]" % worn_title if worn_title != "" else "No title worn", 16.0, GOLD if worn_title != "" else MUTED))
		var change: = _toggle("Change title (%d of %d)" % [_earned(titled) + role_titles.size(), titled.size() + role_titles.size()], false)
		change.set_meta("change_title", true)
		change.pressed.connect( func():
			close()
			wardrobe_requested.emit())
		v.add_child(change)
	var gap: = Control.new()
	gap.custom_minimum_size = Vector2(0, 10.0 * _s)
	v.add_child(gap)
	var cat_scroll: = ScrollContainer.new()
	cat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_bar(cat_scroll)
	v.add_child(cat_scroll)
	var cat_list: = VBoxContainer.new()
	cat_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_list.add_theme_constant_override("separation", _px(2.0))
	cat_scroll.add_child(cat_list)
	var cats: = ["all"]
	cats.append_array(_categories())
	for c in cats:
		var list: Array = _live() if c == "all" else rows.filter( func(a): return str(a["c"]) == c)
		var soon: bool = c != "all" and list.size() > 0 and list[0].get("soon", false)
		var label: = "Everything" if c == "all" else str(c)
		var count: = "soon" if soon else "%d/%d" % [_earned(list), list.size()]
		var on: bool = _cat == c
		var b: = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s   %s" % [label, count]
		b.custom_minimum_size = Vector2(0, 40.0 * _s)
		_font(b, 19.0, true)
		var col: = GOLD if on else TEXT
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, col)
		var sb: = _box(Color(0.14, 0.145, 0.12, 0.9) if on else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0, 6.0)
		sb = _box(Color(0.14, 0.13, 0.1), GOLD if on else LINE, 1, 6)
		var hov: = _box(Color(0.14, 0.13, 0.1), GOLD, 1, 6)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", hov)
		b.add_theme_stylebox_override("pressed", hov)
		var key: String = c
		b.pressed.connect( func():
			_cat = key
			_nav_scroll = cat_scroll.scroll_vertical
			_rebuild())
		cat_list.add_child(b)
	cat_scroll.set_deferred("scroll_vertical", _nav_scroll)
	return v


func _style_bar(scroll: ScrollContainer) -> void :
	var bar: = scroll.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(10.0 * _s, 0)
	bar.add_theme_stylebox_override("scroll", _box(Color(0.06, 0.06, 0.055, 0.9), Color(0.3, 0.27, 0.19), 1.0, 0.0))
	bar.add_theme_stylebox_override("grabber", _box(Color(0.8, 0.64, 0.28, 0.7), Color(0.8, 0.64, 0.28, 0.7), 1.0, 0.0))
	for k in ["grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(k, _box(GOLD, GOLD, 1.0, 0.0))



func _list() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_bar(scroll)
	var pad: = MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", _px(16.0))
	scroll.add_child(pad)
	var list: = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", _px(16.0))
	pad.add_child(list)
	if rows.is_empty():
		list.add_child(_label("Loading ...", 18.0, MUTED))
	var shown: = 0
	var made: = 0
	_later = []
	for c in _categories():
		if _cat != "all" and _cat != c:
			continue
		var all: Array = rows.filter( func(a): return str(a["c"]) == c)
		var keep: Array = all.filter( func(a):
			return _show == "all" or (_show == "done" and a.get("done", false)) or (_show == "open" and not a.get("done", false)))
		if keep.is_empty():
			continue
		shown += 1
		var sec: = VBoxContainer.new()
		sec.add_theme_constant_override("separation", 0)
		var head: = HBoxContainer.new()
		head.add_theme_constant_override("separation", _px(12.0))
		head.add_child(_label(c, 24.0, HEAD))
		var soon: bool = all[0].get("soon", false)
		var note: = _label("Coming soon, when ranked matches arrive" if soon else "%d of %d earned" % [_earned(all), all.size()], 15.0, MUTED)
		note.size_flags_vertical = Control.SIZE_SHRINK_END
		head.add_child(note)
		sec.add_child(head)
		sec.add_child(_rule(BRASS))
		for a in keep:
			made += 1
			if lazy and made > LAZY_FIRST:
				_later.append([sec, a])
			else:
				sec.add_child(_row(a))
		list.add_child(sec)
	if shown == 0 and not rows.is_empty():
		list.add_child(_label("Nothing here yet.", 18.0, MUTED))
	return scroll


func _row(a: Dictionary) -> Control:
	var soon: bool = a.get("soon", false)
	var done: bool = a.get("done", false)
	var goal: = maxi(int(a["goal"]), 1)
	var cur: = mini(int(a["cur"]), goal)
	var tier: int = TIERS.get(str(a["t"]), 1)
	var pts: int = [5, 10, 25, 50][tier - 1]
	var wrap: = PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, true))
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", _px(16.0))
	var m: = MarginContainer.new()
	m.add_theme_constant_override("margin_top", _px(9.0))
	m.add_theme_constant_override("margin_bottom", _px(9.0))
	m.add_child(h)
	wrap.add_child(m)
	var badge: = Badge.new()
	badge.kind = "soon" if soon else ("done" if done else "open")
	badge.frac = float(cur) / float(goal)
	badge.s = _s
	badge.custom_minimum_size = Vector2(40.0, 40.0) * _s
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(badge)
	var mid: = VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", _px(1.0))
	var top: = VBoxContainer.new()
	top.add_theme_constant_override("separation", 2)
	var name_label: = _label(str(a["n"]), 21.0, HEAD if done else (DIM if soon else TEXT))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(name_label)
	top.add_child(_tier_tag(str(a["t"]).to_upper(), GOLD if done else (DIM if soon else MUTED)))
	if str(a.get("title", "")) != "":
		var t: = _label("unlocks [%s]" % a["title"], 14.0, GOLD)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(t)
	mid.add_child(top)
	var description: = _label(str(a["d"]), 15.0, MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.custom_minimum_size.x = 80
	mid.add_child(description)
	h.add_child(mid)
	var prog: = VBoxContainer.new()
	prog.custom_minimum_size = Vector2(105.0, 0)
	prog.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prog.add_theme_constant_override("separation", _px(5.0))
	var pt: = "Coming with ranked" if soon else ("Earned " + day_text(int(a["day"])) if done and a.has("day") else ("Earned" if done else "%s of %s" % [_num(cur), _num(goal)]))
	var ptl: = _label(pt, 14.0, MUTED)
	ptl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ptl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prog.add_child(ptl)
	var track: = ColorRect.new()
	track.color = Color(0.08, 0.085, 0.07)
	track.custom_minimum_size = Vector2(0, 6.0 * _s)
	var fill: = ColorRect.new()
	fill.color = Color(0.54, 0.43, 0.18) if done else GREEN
	fill.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	fill.anchor_right = 0.0 if soon else (1.0 if done else float(cur) / float(goal))
	fill.offset_right = 0
	track.add_child(fill)
	prog.add_child(track)
	h.add_child(prog)
	var pl: = _label("" if soon else str(pts), 26.0, GOLD if done else DIM)
	pl.custom_minimum_size = Vector2(46.0 * _s, 0)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(pl)
	return wrap





func _input(event: InputEvent) -> void :
	if not visible or not (event is InputEventKey):
		return
	if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
	get_viewport().set_input_as_handled()




func _px(v: float) -> int:
	return int(round(v * _s))


func _num(n: int) -> String:
	var t: = str(n)
	var out: = ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0:
			out += ","
		out += t[i]
	return out




func _font(c: Control, px: float, bold: bool) -> void :
	var size: = 32 if px >= 30 else 16
	c.set_meta("no_pixel_aa", true)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.add_theme_font_override("font", UiFont.get_font("b12" if bold else "p12") if size == 16 else UiFont.get_scaled("b12" if bold else "p12"))
	c.add_theme_font_size_override("font_size", size)
	c.add_theme_color_override("font_shadow_color", Color.BLACK)
	c.add_theme_constant_override("shadow_offset_x", 1 if size == 16 else 2)
	c.add_theme_constant_override("shadow_offset_y", 1 if size == 16 else 2)




func _label(text: String, px: float, col: Color) -> Label:
	var l: = Label.new()
	l.text = text
	_font(l, px, px >= 19.0 or col == GOLD or col == HEAD)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _box(fill: Color, border: Color, bw: = 2.0, pad: = 10.0) -> StyleBox:
	var b: = preload("res://polished_ui.gd").box(border.r > 0.6 and border.g > 0.4, fill.get_luminance() < 0.08)
	b.set_content_margin_all(pad * _s)
	return b



func _rule(col: Color) -> ColorRect:
	var r: = ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0, maxf(1.0, _s))
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r



func _toggle(text: String, on: bool) -> Button:
	var b: = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40.0 * _s)
	_font(b, 16.0, true)
	var fg: = GOLD if on else preload("res://polished_ui.gd").ORANGE
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	var sb: = _box(GOLD if on else Color(0.09, 0.095, 0.075), BRASS, 1.0, 12.0)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb if on else _box(Color(0.15, 0.155, 0.125), BRASS, 1.0, 12.0))
	b.add_theme_stylebox_override("pressed", sb)
	return b



func _tier_tag(text: String, col: Color) -> Control:
	var p: = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sb: = _box(UiStyle.BG_SLOT, UiStyle.EDGE_BRASS, 1.0, 0.0)
	sb.content_margin_left = 6.0 * _s
	sb.content_margin_right = 6.0 * _s
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: = _label(text, 13.0, col)
	_font(l, 13.0, true)
	p.add_child(l)
	return p



func _rank_tag(name: String) -> Control:
	var r: Array = RANKS[0]
	for x in RANKS:
		if x[0] == name:
			r = x
	var p: = PanelContainer.new()
	var sb: = _box(r[2].lerp(r[3], 0.45), r[3], 1.0, 0.0)
	sb.content_margin_left = 8.0 * _s
	sb.content_margin_right = 8.0 * _s
	sb.content_margin_top = 2.0 * _s
	sb.content_margin_bottom = 2.0 * _s
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l: = _label(name, 13.0, GOLD)
	_font(l, 13.0, true)
	p.add_child(l)
	return p



class Badge extends Control:
	var kind: = "open"
	var frac: = 0.0
	var s: = 1.0

	func _draw() -> void :
		var c: = size / 2.0
		var r: = minf(size.x, size.y) / 2.0 - 1.0
		if kind == "done":
			draw_circle(c, r + 1.0, Color(0.29, 0.055, 0.047))
			draw_circle(c, r - 1.0, Color(0.55, 0.13, 0.11))
			draw_circle(c + Vector2( - r * 0.15, - r * 0.18), r * 0.55, Color(0.69, 0.16, 0.15, 0.55))
			var gold: = Color(0.94, 0.78, 0.4)
			var w: = maxf(2.0, 2.6 * s)
			draw_polyline(PackedVector2Array([c + Vector2( - r * 0.42, 0.0), c + Vector2( - r * 0.1, r * 0.34), c + Vector2(r * 0.46, - r * 0.34)]), gold, w, true)
		elif kind == "soon":
			draw_arc(c, r - 1.0, 0.0, TAU, 32, Color(0.29, 0.275, 0.23), maxf(1.5, 2.0 * s), true)
			var lock: = Color(0.44, 0.42, 0.36)
			draw_rect(Rect2(c + Vector2( - r * 0.38, - r * 0.05), Vector2(r * 0.76, r * 0.58)), lock)
			draw_arc(c + Vector2(0, - r * 0.05), r * 0.27, PI, TAU, 12, lock, maxf(1.5, 1.8 * s), true)
		else:
			draw_circle(c, r, Color(0.2, 0.19, 0.16))
			if frac > 0.0:
				draw_arc(c, r - 2.0, - PI / 2.0, - PI / 2.0 + TAU * clampf(frac, 0.0, 1.0), 48, Color(0.29, 0.48, 0.21), maxf(3.0, 4.0 * s), true)
			draw_circle(c, r - 5.0 * s, Color(0.14, 0.145, 0.12))
			var pct: = "%d%%" % int(floor(clampf(frac, 0.0, 1.0) * 100.0))
			var f: = UiStyle.font("b12")
			var fs: = 16 * maxi(1, int(round(s)))
			var w: = f.get_string_size(pct, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, c + Vector2( - w / 2.0, fs * 0.36), pct, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.64, 0.62, 0.54))

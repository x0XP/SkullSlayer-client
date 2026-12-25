extends ColorRect


















const Mods: = preload("res://mods.gd")
const Win: = preload("res://osrs_window.gd")
const BankStyle: = preload("res://bank_style.gd")
const UiFont: = preload("res://ui_font.gd")
const Items: = preload("res://items_ui.gd")
const W: = 242.0
const BACK: = Color("282828")
const DARK: = Color("1e1e1e")
const HOVER: = Color("323232")
const LINE: = Color("3c3c3c")
const TEXT: = Color("c6c6c6")
const DIM: = Color("7c7c7c")
const ACCENT: = Color("dc8a00")
const WHITE: = Color(1, 1, 1)
const RED: = Color("ff4040")
const GOLD: = Color("ffd24a")
const BOOKS: = ["Standard", "Ancient", "Lunar", "Arceuus"]
const STACKS: = ["None", "Standard", "Less than", "Greater than"]
const STACK_IDS: = ["None", "Standard", "Less_Than", "Greater_Than"]
const SLOT: = Vector2(42, 36)
const BOLT_POUCH: = 9433
const UNASSIGNED: = "Unassigned"

const PRESET_WORN: = {0: [1, 0], 1: [0, 1], 2: [1, 1], 13: [2, 1], 3: [0, 2], 4: [1, 2], 5: [2, 2], 7: [1, 3], 9: [0, 4], 10: [1, 4], 12: [2, 4]}

var main
var sets: Array = []
var current: = ""
var bolts: Array = []
var _asked: = false
var _want: = ""
var _naming: = ""
var _naming_arg: = ""
var _collapsed: = {}
var _title: Label
var _back: Label
var _add: Label
var _field: LineEdit
var _tools: Array = []
var _hint: Label
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _tex: = {}
var _overlays: Array = []
var _seen: = ""
var _check_at: = 0.0
static var _base_re: RegEx


func _ready() -> void :
	color = BACK
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back = _label("<", Rect2(10, 6, 14, 20), ACCENT, "b12")
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back.gui_input.connect( func(ev):
		if _left(ev):
			show_list())
	add_child(_back)
	_title = _label("Inventory Setups", Rect2(10, 6, W - 44, 20), WHITE, "b12")
	add_child(_title)
	_add = _label("+", Rect2(W - 26, 4, 18, 22), Color("39d439"), "b12")
	_add.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add.mouse_filter = Control.MOUSE_FILTER_STOP
	_add.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_add.tooltip_text = "Save what you wear and carry as a new setup"
	_add.gui_input.connect( func(ev):
		if _left(ev):
			_start_naming("new"))
	add_child(_add)
	var line: = ColorRect.new()
	line.color = LINE
	line.position = Vector2(8, 30)
	line.size = Vector2(W - 16, 1)
	add_child(line)
	_field = _edit("Search setups")
	_field.position = Vector2(8, 36)
	_field.size = Vector2(W - 16 - 4 * 22, 24)
	_field.text_changed.connect( func(_t):
		if _naming == "":
			show_list())
	_field.text_submitted.connect( func(_t): _submit_name())
	_field.tooltip_text = "A setup's name, item:<an item's name> or notes:<words in its notes>"
	add_child(_field)
	var x: = W - 8 - 4 * 22 + 4
	for kind in ["view", "sort", "sections", "import"]:
		_tools.append(_tool(kind, Vector2(x, 37)))
		x += 22
	_hint = _label("", Rect2(8, 62, W - 16, 18), RED, "p12")
	_hint.visible = false
	add_child(_hint)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_bar(_scroll.get_v_scroll_bar())
	add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size.x = W - 16 - 8
	_rows.add_theme_constant_override("separation", 4)
	_scroll.add_child(_rows)
	place(position, size.y)
	show_list()



func add_overlays(items_ui) -> void :
	for worn in [false, true]:
		var o: = Overlay.new()
		o.ui = self
		o.worn = worn
		var host: Control = items_ui.eq_panel if worn else items_ui.inv_panel
		o.size = host.size
		host.add_child(o)
		_overlays.append(o)



func ask() -> void :
	if _asked or main == null or main.net == null:
		return
	_asked = true
	main.net.send_line("isetget")



func on_sets(msg: Dictionary) -> void :
	sets = msg.get("sets", []) if msg.get("sets") is Array else []
	for s in sets:
		for k in ["eq", "inv", "pouch", "bolts", "quiver"]:
			s[k] = (s.get(k, []) as Array).map( func(r): return (r as Array).map( func(v): return int(v)))
		s["extra"] = (s.get("extra", []) as Array).map( func(v): return int(v))
		for k in ["book", "icon"]:
			s[k] = int(s.get(k, 0))
	if _want != "" and _find(_want) != null:
		current = _want
	_want = ""
	if current != "" and _find(current) == null:
		current = ""
	_apply_filter()
	if current == "":
		show_list()
	else:
		_redraw_page()



func on_bolts(msg: Dictionary) -> void :
	bolts = msg.get("b", []) if msg.get("b") is Array else []


func place(at: Vector2, h: float) -> void :
	position = at
	size = Vector2(W, h)
	if _scroll != null:
		_layout_scroll()


func _layout_scroll() -> void :
	var top: = 36.0 if current != "" and _naming == "" else (84.0 if _hint.visible else 66.0)
	_scroll.position = Vector2(8, top)
	_scroll.size = Vector2(W - 16, maxf(size.y - top - 8, 40))



func _process(delta: float) -> void :
	_check_at -= delta
	if _check_at <= 0.0 and current != "" and is_visible_in_tree() and main != null and main.items_ui != null:
		_check_at = 0.25
		if _have() != _seen and not (get_viewport().gui_get_focus_owner() is LineEdit):
			_redraw_page()
	var f: = get_viewport().gui_get_focus_owner()
	if not ((f is LineEdit) and is_ancestor_of(f)):
		return
	var clicked: = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not f.is_visible_in_tree() or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED\
	or (clicked and not f.get_global_rect().has_point(get_viewport().get_mouse_position())):
		f.release_focus()


func _redraw_page() -> void :
	var keep: = _scroll.scroll_vertical
	show_setup(current)
	_scroll.set_deferred("scroll_vertical", keep)





func toggle_filter() -> void :
	var s = _find(current) if current != "" else null
	if s != null:
		_toggle(s, "filter")


func toggle_sections() -> void :
	_set_val("is_sections", not bool(_val("is_sections")))
	if current == "":
		show_list()




func show_list() -> void :
	if current != "":
		current = ""
		_apply_filter()
	_naming = "" if _naming in ["rename"] else _naming
	_title.text = "Inventory Setups"
	_title.position.x = 10
	_back.visible = false
	_add.visible = true
	_field.visible = true
	for t in _tools:
		(t as Control).visible = _naming == ""
		(t as Control).queue_redraw()
	_field.size.x = W - 16 - (4 * 22 if _naming == "" else 0)
	if _naming == "":
		_field.placeholder_text = "Search setups"
	_clear()
	var query: = _field.text.strip_edges().to_lower() if _naming == "" else ""
	var shown: Array = sets.filter( func(s): return _matches(s, query))
	if int(_val("is_sort")) == 1:
		shown.sort_custom( func(a, b): return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0)
	if query.is_empty():
		var favs: = shown.filter( func(s): return bool(s.get("fav", false)))
		shown = favs + shown.filter( func(s): return not bool(s.get("fav", false)))
	if shown.is_empty():
		var none: = _label("""No setups yet. Press + to save what you
wear and carry.""" if sets.is_empty() else "No setup matches your search.", Rect2(0, 0, W - 24, 40), DIM, "p12")
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.clip_text = false
		none.custom_minimum_size = Vector2(W - 24, 40)
		_rows.add_child(none)
	elif bool(_val("is_sections")):
		for sec in _sections() + [UNASSIGNED]:
			var mine: = shown.filter( func(s): return (s.get("sec", []) as Array).has(sec) if sec != UNASSIGNED else (s.get("sec", []) as Array).is_empty())
			if mine.is_empty() and sec == UNASSIGNED:
				continue
			_rows.add_child(_section_head(sec, mine.size()))
			if not _collapsed.has(sec):
				_add_rows(mine)
	else:
		_add_rows(shown)
	_layout_scroll()
	_scroll.scroll_vertical = 0



func _add_rows(list: Array) -> void :
	if int(_val("is_view")) != 2:
		for s in list:
			_rows.add_child(_setup_row(s))
		return
	var grid: = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for s in list:
		grid.add_child(_setup_icon(s))
	_rows.add_child(grid)



func _sections() -> Array:
	var out: = []
	for s in sets:
		for sec in s.get("sec", []):
			if not out.has(str(sec)):
				out.append(str(sec))
	if int(_val("is_sort")) == 1:
		out.sort_custom( func(a, b): return str(a).naturalnocasecmp_to(str(b)) < 0)
	return out


func _section_head(sec: String, n: int) -> Control:
	var head: = Panel.new()
	head.custom_minimum_size = Vector2(W - 24, 22)
	head.add_theme_stylebox_override("panel", BankStyle.box(BACK, LINE, 0))
	head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	head.add_child(_label(("+ " if _collapsed.has(sec) else "- ") + sec, Rect2(4, 1, W - 24 - 40, 20), ACCENT, "b12"))
	var count: = _label(str(n), Rect2(W - 24 - 36, 1, 32, 20), DIM, "p11")
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(count)
	head.gui_input.connect( func(ev):
		if _left(ev):
			if _collapsed.has(sec):
				_collapsed.erase(sec)
			else:
				_collapsed[sec] = true
			show_list()
		elif _right(ev) and sec != UNASSIGNED and main != null:
			main.items_ui._open_menu([["Rename section", sec, func(): _start_naming("section_rename", sec)], 
				["Delete section", sec, func(): _delete_section(sec)]]))
	return head



func _matches(s: Dictionary, query: String) -> bool:
	if query.is_empty():
		return true
	if query.begins_with("item:"):
		var want: = query.substr(5).strip_edges()
		for id in _ids(s):
			if _name(id).to_lower().contains(want):
				return true
		return false
	if query.begins_with("notes:"):
		return str(s.get("notes", "")).to_lower().contains(query.substr(6).strip_edges())
	return str(s.get("name", "")).to_lower().contains(query)


func _setup_row(s: Dictionary) -> Control:
	var compact: = int(_val("is_view")) == 1
	var h: = 22.0 if compact else 40.0
	var row: = Panel.new()
	row.custom_minimum_size = Vector2(W - 24, h)
	var normal: = BankStyle.box(DARK, DARK, 0)
	var hover: = BankStyle.box(HOVER, HOVER, 0)
	row.add_theme_stylebox_override("panel", normal)
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.mouse_entered.connect( func(): row.add_theme_stylebox_override("panel", hover))
	row.mouse_exited.connect( func(): row.add_theme_stylebox_override("panel", normal))
	_wire_setup_clicks(row, str(s.get("name", "")))
	var name: = str(s.get("name", ""))
	var right: = 20.0 if bool(s.get("fav", false)) else 4.0
	if compact:
		row.add_child(_label(name, Rect2(6, 1, W - 24 - 6 - right, 20), WHITE, "p12"))
	else:
		var icon: = TextureRect.new()
		icon.texture = _icon(_face(s), 1)
		icon.position = Vector2(4, 2)
		icon.size = Vector2(36, 36)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		row.add_child(_label(name, Rect2(46, 2, W - 24 - 46 - right, 18), WHITE, "p12"))
		var n: = (s.get("inv", []) as Array).size() + (s.get("eq", []) as Array).size()
		row.add_child(_label("%d item%s" % [n, "" if n == 1 else "s"], Rect2(46, 20, W - 24 - 46 - right, 16), DIM, "p11"))
	if bool(s.get("fav", false)):
		row.add_child(_star(Vector2(W - 24 - 18, (h - 14) / 2.0)))
	return row


func _setup_icon(s: Dictionary) -> Control:
	var c: = Panel.new()
	c.custom_minimum_size = Vector2(40, 40)
	var normal: = BankStyle.box(DARK, DARK, 0)
	var hover: = BankStyle.box(HOVER, HOVER, 0)
	c.add_theme_stylebox_override("panel", normal)
	c.mouse_entered.connect( func(): c.add_theme_stylebox_override("panel", hover))
	c.mouse_exited.connect( func(): c.add_theme_stylebox_override("panel", normal))
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.tooltip_text = str(s.get("name", ""))
	_wire_setup_clicks(c, str(s.get("name", "")))
	var icon: = TextureRect.new()
	icon.texture = _icon(_face(s), 1)
	icon.size = Vector2(40, 40)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(icon)
	if bool(s.get("fav", false)):
		c.add_child(_star(Vector2(26, 1)))
	return c


func _wire_setup_clicks(c: Control, name: String) -> void :
	c.gui_input.connect( func(ev):
		if _left(ev):
			show_setup(name)
		elif _right(ev) and main != null:
			main.items_ui._open_menu(_setup_menu(name)))



func _setup_menu(name: String) -> Array:
	var s: Dictionary = _find(name)
	var out: = [["View", name, func(): show_setup(name)], 
		["Unfavourite" if bool(s.get("fav", false)) else "Favourite", name, func(): _toggle(s, "fav")]]
	var at: = sets.find(s)
	if int(_val("is_sort")) == 0:
		if at > 0:
			out.append(["Move up", name, func(): _move(name, at - 1)])
		if at < sets.size() - 1:
			out.append(["Move down", name, func(): _move(name, at + 1)])
	out.append(["Add to section", name, func(): main.items_ui._open_menu.call_deferred(_section_menu(name))])
	for sec in s.get("sec", []):
		var sn: = str(sec)
		out.append(["Remove from %s" % sn, name, func(): _set_sections(name, (s.get("sec", []) as Array).filter( func(x): return str(x) != sn))])
	out.append(["Export", name, func(): _export([s])])
	out.append(["Delete", name, func(): _delete(name)])
	return out


func _section_menu(name: String) -> Array:
	var s: Dictionary = _find(name)
	var out: = []
	for sec in _sections():
		if not (s.get("sec", []) as Array).has(sec):
			var sn: String = sec
			out.append([sn, name, func(): _set_sections(name, (s.get("sec", []) as Array) + [sn])])
	out.append(["New section...", name, func(): _start_naming("section", name)])
	return out



func _face(s: Dictionary) -> int:
	if int(s.get("icon", 0)) > 0:
		return int(s["icon"])
	for r in s.get("eq", []):
		if int(r[0]) == 3:
			return int(r[1])
	var inv: Array = s.get("inv", [])
	return int(inv[0][1]) if not inv.is_empty() else 0




func _tool(kind: String, at: Vector2) -> Control:
	var c: = Control.new()
	c.position = at
	c.size = Vector2(20, 22)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.tooltip_text = {"view": "View: Standard, Compact or Icon", "sort": "Sort: default order or A to Z", "sections": "Section mode", 
		"import": "Import a setup from the clipboard (right click: more)"}[kind]
	c.draw.connect( func(): _draw_tool(c, kind))
	c.gui_input.connect( func(ev):
		if _left(ev):
			match kind:
				"view":
					_set_val("is_view", (int(_val("is_view")) + 1) % 3)
				"sort":
					_set_val("is_sort", 1 - int(_val("is_sort")))
				"sections":
					_set_val("is_sections", not bool(_val("is_sections")))
				"import":
					_import()
			show_list()
		elif _right(ev) and kind == "import" and main != null:
			main.items_ui._open_menu([["Import from clipboard", "", _import], ["Export all to clipboard", "", func(): _export(sets)]]))
	add_child(c)
	return c


func _draw_tool(c: Control, kind: String) -> void :
	var lit: = WHITE
	match kind:
		"view":
			match int(_val("is_view")):
				0:
					for y in [5, 10, 15]:
						c.draw_rect(Rect2(4, y, 12, 3), lit)
				1:
					for y in [5, 9, 13, 17]:
						c.draw_rect(Rect2(4, y, 12, 1), lit)
				2:
					for p in [Vector2(4, 5), Vector2(11, 5), Vector2(4, 12), Vector2(11, 12)]:
						c.draw_rect(Rect2(p, Vector2(5, 5)), lit)
		"sort":
			var col: = lit if int(_val("is_sort")) == 1 else DIM
			var f: = UiFont.get_font("p11")
			c.draw_string(f, Vector2(1, 16), "AZ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
		"sections":
			var col: = lit if bool(_val("is_sections")) else DIM
			c.draw_rect(Rect2(3, 6, 6, 3), col)
			c.draw_rect(Rect2(3, 8, 14, 10), col, false, 1.5)
		"import":
			c.draw_line(Vector2(10, 3), Vector2(10, 13), lit, 2.0)
			c.draw_polyline(PackedVector2Array([Vector2(6, 9), Vector2(10, 13), Vector2(14, 9)]), lit, 2.0)
			c.draw_polyline(PackedVector2Array([Vector2(3, 13), Vector2(3, 18), Vector2(17, 18), Vector2(17, 13)]), lit, 1.5)


func _star(at: Vector2) -> Control:
	var c: = Control.new()
	c.position = at
	c.size = Vector2(14, 14)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.tooltip_text = "Favourite"
	c.draw.connect( func():
		var pts: = PackedVector2Array()
		for i in 10:
			var r: = 7.0 if i % 2 == 0 else 3.0
			var a: = - PI / 2 + i * PI / 5
			pts.append(Vector2(7, 7) + Vector2(cos(a), sin(a)) * r)
		c.draw_colored_polygon(pts, GOLD))
	return c




func _start_naming(job: String, arg: = "") -> void :
	_naming = job
	_naming_arg = arg
	_field.visible = true
	_field.text = current if job == "rename" else (arg if job == "section_rename" else "")
	_field.placeholder_text = {"new": "Name of the new setup, then Enter", "rename": "New name, then Enter", "section": "Name of the new section, then Enter", 
		"section_rename": "New section name, then Enter"}.get(job, "")
	_hint.visible = false
	if job != "rename":
		show_list()
	_field.size.x = W - 16
	for t in _tools:
		(t as Control).visible = false
	_layout_scroll()
	_field.grab_focus()
	_field.select_all()


func _submit_name() -> void :
	if _naming == "":
		return
	var name: = _field.text.strip_edges().left(50)
	if name.is_empty():
		_say("Type a name first.")
		return
	var job: = _naming
	var arg: = _naming_arg
	if job in ["new", "rename"]:
		var other = _find(name)
		if other != null and not (job == "rename" and name.to_lower() == current.to_lower()):
			_say("A setup already has that name.")
			return
	if job == "section_rename" and name.to_lower() != arg.to_lower() and _sections().any( func(x): return str(x).to_lower() == name.to_lower()):
		_say("A section already has that name.")
		return
	_naming = ""
	_naming_arg = ""
	_hint.visible = false
	_field.text = ""
	_field.release_focus()
	match job:
		"new":
			var s: = capture(name)
			s["filter"] = bool(_val("is_def_filter"))
			s["hl"] = bool(_val("is_def_hl"))
			s["col"] = str(_val("is_def_col"))
			s["unord"] = bool(_val("is_def_unord"))
			_want = name
			_send_put(s, "")
		"rename":
			var s: Dictionary = _find(current).duplicate(true)
			var old: = current
			s["name"] = name
			_want = name
			_send_put(s, old)
		"section":
			var s = _find(arg)
			if s != null and not (s.get("sec", []) as Array).any( func(x): return str(x).to_lower() == name.to_lower()):
				_set_sections(arg, (s.get("sec", []) as Array) + [name])
			_set_val("is_sections", true)
			show_list()
		"section_rename":
			for s in sets:
				var sec: Array = s.get("sec", [])
				if sec.has(arg):
					_set_sections(str(s["name"]), sec.map( func(x): return name if str(x) == arg else x))
			show_list()


func _say(text: String) -> void :
	_hint.text = text
	_hint.visible = true
	_layout_scroll()




func show_setup(name: String) -> void :
	var s = _find(name)
	if s == null:
		show_list()
		return
	current = str(s["name"])
	_seen = _have()
	_apply_filter()
	_naming = ""
	_hint.visible = false
	_title.text = current
	_title.position.x = 24
	_back.visible = true
	_add.visible = false
	_field.visible = false
	for t in _tools:
		(t as Control).visible = false
	_clear()
	var toggles: = HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 10)
	toggles.add_child(_check("Filter bank", "filter", s, "Show this setup's items in the bank while it is open on this page."))
	toggles.add_child(_check("Highlight", "hl", s, "Fill the inventory and worn slots that differ from this setup."))
	var swatch: = ColorRect.new()
	swatch.color = Color.from_string(str(s.get("col", "#ff0000")), Color.RED)
	swatch.custom_minimum_size = Vector2(16, 16)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.tooltip_text = "Highlight colour"
	swatch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	swatch.gui_input.connect( func(ev):
		if _left(ev):
			_colour_menu())
	toggles.add_child(swatch)
	_rows.add_child(toggles)
	var toggles2: = HBoxContainer.new()
	toggles2.add_theme_constant_override("separation", 10)
	toggles2.add_child(_check("Unordered", "unord", s, "Highlight: mark only the items you lack, wherever they are in the pack, and what the pack has that the setup does not."))
	toggles2.add_child(_check("Favourite", "fav", s, "Listed first."))
	_rows.add_child(toggles2)
	_rows.add_child(_heading("Equipment"))
	var eq: = Control.new()
	eq.custom_minimum_size = Vector2(W - 24, 200)
	var dx: = (W - 24 - 148) / 2.0 - 21.0
	var eq_rows: = _by_slot(s.get("eq", []))
	for slot in Items.WORN_LAYOUT:
		var r: Array = eq_rows.get(slot, [0, 0, 0, 0])
		eq.add_child(_cell(Rect2(Items.WORN_LAYOUT[slot] + Vector2(dx, 0), Vector2(36, 36)), r, _differs(s, slot, true), "eq", slot))
	_rows.add_child(eq)
	_rows.add_child(_heading("Inventory"))
	var inv: = Control.new()
	inv.custom_minimum_size = Vector2(W - 24, SLOT.y * 7)
	var ix: = (W - 24 - SLOT.x * 4) / 2.0
	var inv_rows: = _by_slot(s.get("inv", []))
	for slot in 28:
		var r: Array = inv_rows.get(slot, [0, 0, 0, 0])
		inv.add_child(_cell(Rect2(Vector2(ix + (slot % 4) * SLOT.x, (slot / 4) * SLOT.y), SLOT - Vector2(2, 2)), r, _differs(s, slot, false), "inv", slot))
	_rows.add_child(inv)
	for part in [["pouch", "Rune pouch"], ["bolts", "Bolt pouch"], ["quiver", "Quiver"], ["extra", "Also in the bank filter"]]:
		var list: Array = s.get(part[0], [])
		if list.is_empty():
			continue
		_rows.add_child(_heading(part[1]))
		var p: = Control.new()
		var per_row: = 5
		p.custom_minimum_size = Vector2(W - 24, SLOT.y * ceili(list.size() / float(per_row)))
		for i in list.size():
			var r: Array = [int(list[i]), 1, 0, 0] if part[0] == "extra" else [int(list[i][0]), int(list[i][1]), 0, 0]
			p.add_child(_cell(Rect2(Vector2(4 + (i % per_row) * SLOT.x, (i / per_row) * SLOT.y), SLOT - Vector2(2, 2)), r, false, part[0], i))
		_rows.add_child(p)
	var book: = int(s.get("book", -1))
	if book >= 0 and book < BOOKS.size():
		var bl: = _line("Spellbook: " + BOOKS[book])
		if main != null and main.side != null and int(main.side.gear_info.get("spellbook", 0)) != book:
			bl.tooltip_text = "You are on the %s spellbook." % BOOKS[clampi(int(main.side.gear_info.get("spellbook", 0)), 0, 3)]
			bl.mouse_filter = Control.MOUSE_FILTER_PASS
			bl.add_theme_color_override("font_color", RED)
		_rows.add_child(bl)
	var atk: = str(s.get("atk", ""))
	if atk != "":
		var al: = _line("Attack style: " + atk)
		var mine: = _attack_style()
		if mine != "" and mine != atk:
			al.tooltip_text = "Your attack style is %s." % mine
			al.mouse_filter = Control.MOUSE_FILTER_PASS
			al.add_theme_color_override("font_color", RED)
		_rows.add_child(al)
	_rows.add_child(_heading("Notes"))
	var notes: = _edit("Notes for this setup")
	notes.max_length = 500
	notes.text = str(s.get("notes", ""))
	notes.custom_minimum_size = Vector2(W - 24, 24)
	var save_notes: = func():
		var now = _find(current)
		if now != null and str(now.get("notes", "")) != notes.text:
			var c: Dictionary = now.duplicate(true)
			c["notes"] = notes.text
			_send_put(c, "")
	notes.text_submitted.connect( func(_t): save_notes.call())
	notes.focus_exited.connect(save_notes)
	_rows.add_child(notes)
	var buttons: = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	buttons.add_child(_button("Update", "Replace this setup with what you wear and carry now (its settings stay)", func():
		var c: = capture(current)
		var now: Dictionary = _find(current)
		for k in ["notes", "col", "hl", "filter", "unord", "fav", "sec", "icon", "extra"]:
			c[k] = now.get(k)
		c["eq"] = _keep_flags(c["eq"], now.get("eq", []))
		c["inv"] = _keep_flags(c["inv"], now.get("inv", []))
		_send_put(c, "")))
	buttons.add_child(_button("Rename", "Give this setup a new name", func(): _start_naming("rename")))
	buttons.add_child(_button("Delete", "Delete this setup", func(): _delete(current)))
	_rows.add_child(buttons)
	var buttons2: = HBoxContainer.new()
	buttons2.add_theme_constant_override("separation", 4)
	buttons2.add_child(_button("Export", "Copy this setup to the clipboard (RuneLite's format)", func(): _export([_find(current)])))
	_rows.add_child(buttons2)
	_layout_scroll()



func _keep_flags(rows: Array, old: Array) -> Array:
	var was: = _by_slot(old)
	for r in rows:
		var o: Array = was.get(int(r[0]), [])
		if not o.is_empty() and int(o[0]) == int(r[1]):
			r[3] = int(o[2])
			r[4] = int(o[3])
	return rows


func _heading(text: String) -> Label:
	var l: = _label(text, Rect2(0, 0, W - 24, 20), ACCENT, "b12")
	l.custom_minimum_size = Vector2(W - 24, 20)
	return l


func _line(text: String) -> Label:
	var l: = _label(text, Rect2(0, 0, W - 24, 20), TEXT, "p12")
	l.custom_minimum_size = Vector2(W - 24, 20)
	return l




func _cell(rect: Rect2, r: Array, differs: bool, part: String, slot: int) -> Control:
	var id: = int(r[0])
	var count: = int(r[1])
	var c: = ColorRect.new()
	c.position = rect.position
	c.size = rect.size
	var s = _find(current)
	var col: = Color.from_string(str(s.get("col", "#ff0000")) if s != null else "#ff0000", Color.RED)
	c.color = Color(col.r, col.g, col.b, 0.45) if differs else DARK
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	if id > 0:
		var tip: = _name(id) + (" x %d" % count if count > 1 else "")
		if int(r[2]) != 0:
			tip += "\nFuzzy: any variant matches"
		if int(r[3]) != 0:
			tip += "\nStack compare: " + STACKS[int(r[3])]
		c.tooltip_text = tip
		var icon: = TextureRect.new()
		icon.texture = _icon(id, count)
		icon.size = rect.size
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(icon)
		if count > 1:
			var f: Array = Items.format_count(count)
			var n: = Win.label(str(f[0]), Rect2(1, -1, rect.size.x, 14), f[1], "p11", 16)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(n)
		if int(r[2]) != 0:
			var star: = Win.label("*", Rect2(rect.size.x - 10, -2, 10, 14), WHITE, "p11", 16)
			star.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(star)
	c.gui_input.connect( func(ev):
		if _right(ev) and main != null:
			var menu: = _slot_menu(part, slot, id)
			if not menu.is_empty():
				main.items_ui._open_menu(menu))
	return c



func _slot_menu(part: String, slot: int, id: int) -> Array:
	var nm: = _name(id) if id > 0 else "Empty slot"
	var out: = []
	if part in ["inv", "eq"]:
		var have: Array = _have_rows(part == "eq")
		var now: Array = have[slot] if slot < have.size() else [0, 0]
		out.append(["Update from %s" % ("worn" if part == "eq" else "inventory"), nm, func(): _set_slot(part, slot, int(now[0]), int(now[1]))])
		if id > 0 and int(now[0]) > 0 and int(now[0]) != id:
			var to: = int(now[0])
			out.append(["Update in every setup", nm, func(): _replace_everywhere(id, to)])
		if id > 0:
			var r: Array = _by_slot(_find(current).get(part, [])).get(slot, [0, 0, 0, 0])
			out.append(["Fuzzy off" if int(r[2]) != 0 else "Fuzzy on", nm, func(): _set_flag(part, slot, 2, 1 - int(r[2]))])
			out.append(["Stack compare", nm, func(): main.items_ui._open_menu.call_deferred(_stack_menu(part, slot, nm))])
			out.append(["Remove", nm, func(): _set_slot(part, slot, 0, 0)])
	elif part == "extra" and id > 0:
		out.append(["Remove from bank filter", nm, func(): set_extra(id, false)])
	if id > 0:
		out.append(["Use as icon", nm, func():
			var c: Dictionary = _find(current).duplicate(true)
			c["icon"] = id
			_send_put(c, "")])
	return out


func _stack_menu(part: String, slot: int, nm: String) -> Array:
	var out: = []
	for i in STACKS.size():
		var v: = i
		out.append([STACKS[i], nm, func(): _set_flag(part, slot, 3, v)])
	return out



func _set_slot(part: String, slot: int, id: int, count: int) -> void :
	var c: Dictionary = _find(current).duplicate(true)
	var rows: Array = (c.get(part, []) as Array).filter( func(r): return int(r[0]) != slot)
	if id > 0:
		rows.append([slot, id, maxi(count, 1), 1 if bool(_val("is_def_fuzzy")) else 0, int(_val("is_def_stack"))])
		rows.sort_custom( func(a, b): return int(a[0]) < int(b[0]))
	c[part] = rows
	_send_put(c, "")



func _set_flag(part: String, slot: int, which: int, value: int) -> void :
	var c: Dictionary = _find(current).duplicate(true)
	for r in c.get(part, []):
		if int(r[0]) == slot:
			while (r as Array).size() < 5:
				r.append(0)
			r[which + 1] = value
	_send_put(c, "")



func _replace_everywhere(from_id: int, to_id: int) -> void :
	for s in sets:
		var changed: = false
		var c: Dictionary = s.duplicate(true)
		for part in ["inv", "eq"]:
			for r in c.get(part, []):
				if int(r[1]) == from_id:
					r[1] = to_id
					changed = true
		if changed:
			_send_put(c, "")



func set_extra(id: int, add: bool) -> void :
	var s = _find(current) if current != "" else null
	if s == null:
		return
	var c: Dictionary = s.duplicate(true)
	var extra: Array = (c.get("extra", []) as Array).filter( func(x): return int(x) != id)
	if add:
		extra.append(id)
	c["extra"] = extra
	_send_put(c, "")


func has_extra(id: int) -> bool:
	var s = _find(current) if current != "" else null
	return s != null and (s.get("extra", []) as Array).any( func(x): return int(x) == id)


func _check(text: String, key: String, s: Dictionary, tip: String) -> Control:
	var box: = HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.tooltip_text = tip
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var t: = TextureRect.new()
	t.texture = _sprite("checkbox_2" if s.get(key, false) else "checkbox_0")
	t.custom_minimum_size = Vector2(16, 16)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(t)
	var l: = _label(text, Rect2(0, 0, 0, 20), TEXT, "p12")
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.custom_minimum_size = Vector2(0, 20)
	box.add_child(l)
	box.gui_input.connect( func(ev):
		if _left(ev):
			_toggle(_find(current), key))
	return box


func _toggle(s: Dictionary, key: String) -> void :
	var c: Dictionary = s.duplicate(true)
	c[key] = not bool(c.get(key, false))
	_send_put(c, "")


func _button(text: String, tip: String, cb: Callable) -> Control:
	var b: = Panel.new()
	b.custom_minimum_size = Vector2((W - 24 - 8) / 3.0, 24)
	var normal: = BankStyle.box(DARK, LINE, 0)
	var hover: = BankStyle.box(HOVER, LINE, 0)
	b.add_theme_stylebox_override("panel", normal)
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_entered.connect( func(): b.add_theme_stylebox_override("panel", hover))
	b.mouse_exited.connect( func(): b.add_theme_stylebox_override("panel", normal))
	b.gui_input.connect( func(ev):
		if _left(ev):
			cb.call())
	var l: = _label(text, Rect2(0, 0, (W - 24 - 8) / 3.0, 24), WHITE, "p12")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	return b


func _colour_menu() -> void :
	if main == null:
		return
	var out: = []
	for c in Mods.COLOURS:
		var hex: String = c[1]
		out.append([c[0], "Highlight colour", func():
			var s: Dictionary = _find(current).duplicate(true)
			s["col"] = hex
			_send_put(s, "")])
	main.items_ui._open_menu(out)


func _delete(name: String) -> void :
	if main == null:
		return
	main.items_ui._open_menu([["Yes, delete", name, func():
		if current == name:
			current = ""
		main.net.send_line("isetdel " + name)]])


func _delete_section(sec: String) -> void :
	main.items_ui._open_menu([["Yes, delete the section", sec, func():
		for s in sets:
			var list: Array = s.get("sec", [])
			if list.has(sec):
				_set_sections(str(s["name"]), list.filter( func(x): return str(x) != sec))]])


func _set_sections(name: String, list: Array) -> void :
	var s = _find(name)
	if s == null:
		return
	var c: Dictionary = s.duplicate(true)
	c["sec"] = list
	_send_put(c, "")


func _move(name: String, index: int) -> void :
	if main != null and main.net != null:
		main.net.send_line("isetmove %d %s" % [index, name])




func _export(list: Array) -> void :
	var out: = []
	for s in list:
		if s != null:
			out.append(to_runelite(s))
	DisplayServer.clipboard_set(JSON.stringify(out[0] if out.size() == 1 else out))
	_toast("%d setup%s copied to the clipboard." % [out.size(), "" if out.size() == 1 else "s"])


func _import() -> void :
	var text: = DisplayServer.clipboard_get().strip_edges()
	var data = JSON.parse_string(text) if text != "" else null
	var list: Array = data if data is Array else ([data] if data is Dictionary else [])
	var n: = 0
	var names: = sets.map( func(s): return str(s["name"]).to_lower())
	for d in list:
		if not (d is Dictionary):
			continue
		var s: = from_runelite(d)
		if s.is_empty():
			continue
		var base: = str(s["name"])
		var k: = 1
		while names.has(str(s["name"]).to_lower()):
			k += 1
			s["name"] = "%s (%d)" % [base.left(44), k]
		names.append(str(s["name"]).to_lower())
		_send_put(s, "")
		n += 1
	_toast("Imported %d setup%s." % [n, "" if n == 1 else "s"] if n > 0 else "The clipboard holds no setup.")


func _toast(text: String) -> void :
	if main != null and main.get("chat") != null and main.chat.has_method("add_message"):
		main.chat.add_message(text)




static func to_runelite(s: Dictionary) -> Dictionary:
	var item: = func(id: int, q: int, f: int, sc: int):
		var o: = {"id": id}
		if q != 1:
			o["q"] = q
		if f != 0:
			o["f"] = true
		if sc != 0:
			o["sc"] = STACK_IDS[clampi(sc, 0, 3)]
		return o
	var page: = func(rows: Array, n: int):
		var out: = []
		out.resize(n)
		for r in rows:
			if int(r[0]) < n:
				out[int(r[0])] = item.call(int(r[1]), int(r[2]), int(r[3]) if r.size() > 3 else 0, int(r[4]) if r.size() > 4 else 0)
		return out
	var plain: = func(rows: Array):
		return rows.map( func(r): return item.call(int(r[0]), int(r[1]), 0, 0))
	var colour: = Color.from_string(str(s.get("col", "#ff0000")), Color.RED)
	var argb: = 4278190080 | (colour.r8 << 16) | (colour.g8 << 8) | colour.b8
	if argb >= 2147483648:
		argb -= 4294967296
	var o: = {"inv": page.call(s.get("inv", []), 28), "eq": page.call(s.get("eq", []), 14), "name": str(s.get("name", "")), 
		"hc": {"value": argb, "falpha": 0.0}, "dc": {"value": argb, "falpha": 0.0}, "afi": {}}
	for part in [["pouch", "rp"], ["bolts", "bp"], ["quiver", "qv"]]:
		if not (s.get(part[0], []) as Array).is_empty():
			o[part[1]] = plain.call(s[part[0]])
	for id in s.get("extra", []):
		o["afi"][str(int(id))] = {"id": int(id)}
	if str(s.get("notes", "")) != "":
		o["notes"] = str(s["notes"])
	for f in [["hl", "hd"], ["filter", "fb"], ["unord", "uh"], ["fav", "fv"]]:
		if bool(s.get(f[0], false)):
			o[f[1]] = true
	if int(s.get("book", 0)) > 0:
		o["sb"] = int(s["book"])
	if int(s.get("icon", 0)) > 0:
		o["iId"] = int(s["icon"])
	if str(s.get("atk", "")) != "":
		o["ao"] = str(s["atk"])
	return {"setup": o, "layout": []}



static func from_runelite(d: Dictionary) -> Dictionary:
	var src: Dictionary = d["setup"] if d.get("setup") is Dictionary else d
	var name: = str(src.get("name", "")).strip_edges().left(50)
	if name.is_empty():
		return {}
	var ours: bool = src.get("inv") is Array and (src["inv"] as Array).any( func(x): return x is Array)
	if ours:
		var c: Dictionary = src.duplicate(true)
		c["name"] = name
		return c
	var sc_of: = func(v) -> int:
		return maxi(STACK_IDS.find(str(v)), 0) if v != null else 0
	var page: = func(list) -> Array:
		var out: = []
		if list is Array:
			for i in (list as Array).size():
				var it = list[i]
				if it is Dictionary and int(it.get("id", -1)) > 0:
					out.append([i, int(it["id"]), maxi(int(it.get("q", 1)), 1), 1 if bool(it.get("f", false)) else 0, sc_of.call(it.get("sc"))])
		return out
	var plain: = func(list) -> Array:
		var out: = []
		if list is Array:
			for it in list:
				if it is Dictionary and int(it.get("id", -1)) > 0:
					out.append([int(it["id"]), maxi(int(it.get("q", 1)), 1)])
		return out
	var col: = "#ff0000"
	if src.get("hc") is Dictionary and src["hc"].has("value"):
		col = "#" + ("%06x" % (int(src["hc"]["value"]) & 16777215))
	var extra: = []
	if src.get("afi") is Dictionary:
		for k in src["afi"]:
			var v = src["afi"][k]
			var id: = int(v.get("id", k)) if v is Dictionary else int(k)
			if id > 0:
				extra.append(id)
	return {"name": name, "inv": page.call(src.get("inv")), "eq": page.call(src.get("eq")), "pouch": plain.call(src.get("rp")), "bolts": plain.call(src.get("bp")), 
		"quiver": plain.call(src.get("qv")), "extra": extra, "notes": str(src.get("notes", "")) if src.get("notes") != null else "", "col": col, 
		"hl": bool(src.get("hd", false)), "filter": bool(src.get("fb", false)), "unord": bool(src.get("uh", false)), "fav": bool(src.get("fv", false)), 
		"book": int(src.get("sb", 0)) if src.get("sb") != null else 0, "icon": int(src.get("iId", 0)) if src.get("iId") != null else 0, 
		"atk": str(src.get("ao", "")) if src.get("ao") != null else "", "sec": []}





func capture(name: String) -> Dictionary:
	var eq: = []
	var inv: = []
	var pouch: = []
	var bolt_rows: = []
	var quiver: = []
	var iu = main.items_ui
	var fz: = 1 if bool(_val("is_def_fuzzy")) else 0
	var sc: = int(_val("is_def_stack"))
	for slot in iu.worn_items.size():
		var r: Array = iu.worn_items[slot]
		if int(r[0]) > 0:
			eq.append([slot, int(r[0]), maxi(int(r[1]), 1), fz, sc])
	var has_pouch: = false
	var has_bolts: = false
	for slot in iu.inv_items.size():
		var r: Array = iu.inv_items[slot]
		if int(r[0]) > 0:
			inv.append([slot, int(r[0]), maxi(int(r[1]), 1), fz, sc])
			if iu.pouch != null and (iu.pouch.pouches as Array).has(int(r[0])):
				has_pouch = true
			has_bolts = has_bolts or int(r[0]) == BOLT_POUCH
	if has_pouch:
		for r in iu.pouch.runes:
			if int(r[0]) > 0 and int(r[1]) > 0:
				pouch.append([int(r[0]), int(r[1])])
	if has_bolts:
		for r in bolts:
			if int(r[0]) > 0 and int(r[1]) > 0:
				bolt_rows.append([int(r[0]), int(r[1])])
	if bool(iu.get("quiver_shown")) and int(iu.quiver_item[0]) > 0:
		quiver.append([int(iu.quiver_item[0]), maxi(int(iu.quiver_item[1]), 1)])
	var book: = int(main.side.gear_info.get("spellbook", 0)) if main.side != null else -1
	return {"name": name, "eq": eq, "inv": inv, "pouch": pouch, "bolts": bolt_rows, "quiver": quiver, "book": book, "atk": _attack_style(), "notes": "", 
		"sec": [], "extra": [], "icon": 0, "fav": false}



func _attack_style() -> String:
	var side = main.side if main != null else null
	if side == null or not side.has_method("_style_key"):
		return ""
	var list: Array = side.STYLES.get(side._style_key(), [])
	return str(list[clampi(int(side.style_index), 0, list.size() - 1)][0]) if not list.is_empty() else ""


func _send_put(s: Dictionary, old: String) -> void :
	if main == null or main.net == null:
		return
	var out: = {}
	for k in ["name", "eq", "inv", "pouch", "bolts", "quiver", "book", "atk", "notes", "col", "hl", "filter", "unord", "fav", "sec", "icon", "extra"]:
		if s.has(k) and s[k] != null:
			out[k] = s[k]
	if old != "" and old != str(s.get("name", "")):
		out["old"] = old
	main.net.send_line("isetput " + JSON.stringify(out))


func _find(name: String):
	for s in sets:
		if str(s.get("name", "")).to_lower() == name.to_lower():
			return s
	return null



func _by_slot(rows: Array) -> Dictionary:
	var out: = {}
	for r in rows:
		out[int(r[0])] = [int(r[1]), int(r[2]), int(r[3]) if r.size() > 3 else 0, int(r[4]) if r.size() > 4 else 0]
	return out


func _have_rows(worn: bool) -> Array:
	return main.items_ui.worn_items if worn else main.items_ui.inv_items


func _have() -> String:
	return str(main.items_ui.inv_items) + str(main.items_ui.worn_items) + str(_attack_style()) if main != null and main.items_ui != null else ""



func _ids(s: Dictionary) -> Array:
	var out: = []
	for k in ["eq", "inv"]:
		for r in s.get(k, []):
			if not out.has(int(r[1])):
				out.append(int(r[1]))
	for k in ["pouch", "bolts", "quiver"]:
		for r in s.get(k, []):
			if not out.has(int(r[0])):
				out.append(int(r[0]))
	for id in s.get("extra", []):
		if not out.has(int(id)):
			out.append(int(id))
	return out




static func base_name(n: String) -> String:
	if _base_re == null:
		_base_re = RegEx.create_from_string("(\\s*\\([^)]*\\))+$|\\s+\\d+$")
	var out: = n.to_lower().strip_edges()
	for i in 2:
		out = _base_re.sub(out, "").strip_edges()
	return out



func _same(want: int, have: int, fuzzy: bool) -> bool:
	if want == have:
		return true
	return fuzzy and want > 0 and have > 0 and base_name(_name(want)) == base_name(_name(have))



static func count_ok(want: int, have: int, sc: int) -> bool:
	match sc:
		1:
			return have == want
		2:
			return have >= want
		3:
			return have <= want
	return true



func highlighting():
	if current == "" or main == null or not Mods.on(main.side, "mod_inventory_setups"):
		return null
	var s = _find(current)
	return s if s != null and bool(s.get("hl", false)) else null




func _differs(s: Dictionary, slot: int, worn: bool, on_pack: = false) -> bool:
	if not bool(s.get("hl", false)) or main == null:
		return false
	var want: Array = _by_slot(s.get("eq" if worn else "inv", [])).get(slot, [0, 0, 0, 0])
	var have_rows: Array = _have_rows(worn)
	var have: Array = have_rows[slot] if slot < have_rows.size() else [0, 0]
	if not worn and bool(s.get("unord", false)):
		if on_pack:
			if int(have[0]) <= 0:
				return false
			for r in s.get("inv", []):
				if _same(int(r[1]), int(have[0]), int(r[3]) != 0 if r.size() > 3 else false):
					return false
			return true
		if int(want[0]) <= 0:
			return false
		var total: = 0
		for h in have_rows:
			if int(h[0]) > 0 and _same(int(want[0]), int(h[0]), int(want[2]) != 0):
				total += maxi(int(h[1]), 1)
		return total == 0 or not count_ok(int(want[1]), total, int(want[3]))
	if int(want[0]) <= 0:
		return int(have[0]) > 0
	return not _same(int(want[0]), int(have[0]), int(want[2]) != 0) or not count_ok(int(want[1]), int(have[1]), int(want[3]))



func _apply_filter() -> void :
	if main == null or main.get("bank_ui") == null or not main.bank_ui.has_method("set_setup_filter"):
		return
	var s: Variant = _find(current) if current != "" else null
	var on: bool = s != null and bool(s.get("filter", false)) and Mods.on(main.side, "mod_inventory_setups")
	main.bank_ui.setup_extra = set_extra if on else Callable()
	main.bank_ui.setup_has_extra = has_extra if on else Callable()
	main.bank_ui.set_setup_filter(str(s["name"]) if on else "", bank_entries(s) if on else [], int(_val("is_layout")) == 0)



func bank_entries(s: Dictionary) -> Array:
	var out: = []
	for r in s.get("eq", []):
		var at = PRESET_WORN.get(int(r[0]))
		out.append({"id": int(r[1]), "fz": r.size() > 3 and int(r[3]) != 0, "at": at})
	for r in s.get("inv", []):
		out.append({"id": int(r[1]), "fz": r.size() > 3 and int(r[3]) != 0, "at": [4 + int(r[0]) % 4, int(r[0]) / 4]})
	var col: = 9
	for k in ["pouch", "bolts", "quiver"]:
		var i: = 0
		for r in s.get(k, []):
			out.append({"id": int(r[0]), "fz": false, "at": [col, i]})
			i += 1
		col += 1
	for id in s.get("extra", []):
		out.append({"id": int(id), "fz": false, "at": null})
	return out




func ground_pick(item_id: int) -> int:
	if main == null or not Mods.on(main.side, "mod_inventory_setups") or current == "":
		return 0
	var hl: = bool(_val("is_gi_hl"))
	var swap: = bool(_val("is_gi_swap"))
	if not hl and not swap:
		return 0
	var s = _find(current)
	if s == null:
		return 0
	for k in ["eq", "inv"]:
		for r in s.get(k, []):
			if _same(int(r[1]), item_id, r.size() > 3 and int(r[3]) != 0):
				return 2 if swap else 1
	return 2 if swap and _ids(s).has(item_id) else (1 if _ids(s).has(item_id) else 0)


func ground_colour() -> Color:
	return Color.from_string(str(_val("is_gi_col")), Color("87cefa"))




func _val(key: String) -> Variant:
	var d = Mods.defaults().get(key)
	if main == null or main.side == null:
		return d
	var v = main.side.settings.get(key)
	return d if v == null else v


func _set_val(key: String, v: Variant) -> void :
	if main == null or main.side == null:
		return
	main.side.settings[key] = v
	if main.side.has_method("_save_settings"):
		main.side._save_settings()
	for t in _tools:
		(t as Control).queue_redraw()


func _clear() -> void :
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()


func _name(id: int) -> String:
	return main.items_ui.item_name(id) if main != null and main.items_ui != null else str(id)


func _icon(id: int, count: int) -> Texture2D:
	return main.items_ui.icon_for(id, count) if id > 0 and main != null and main.items_ui != null else null


func _edit(placeholder: String) -> LineEdit:
	var edit: = LineEdit.new()
	edit.placeholder_text = placeholder
	edit.max_length = 50
	edit.add_theme_font_override("font", UiFont.get_font("p12"))
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", WHITE)
	edit.add_theme_color_override("font_placeholder_color", DIM)
	for state in [["normal", LINE], ["focus", ACCENT]]:
		var sb: StyleBoxFlat = BankStyle.box(DARK, state[1], 0).duplicate()
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		edit.add_theme_stylebox_override(state[0], sb)
	return edit


func _style_bar(bar: VScrollBar) -> void :
	bar.custom_minimum_size.x = 6
	bar.add_theme_stylebox_override("scroll", BankStyle.box(DARK, DARK, 0))
	bar.add_theme_stylebox_override("grabber", BankStyle.box(LINE, LINE, 0))
	bar.add_theme_stylebox_override("grabber_highlight", BankStyle.box(DIM, DIM, 0))
	bar.add_theme_stylebox_override("grabber_pressed", BankStyle.box(DIM, DIM, 0))


func _left(ev: InputEvent) -> bool:
	return ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT


func _right(ev: InputEvent) -> bool:
	return ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT


func _label(text: String, rect: Rect2, colour: Color, font: String) -> Label:
	var l: = Win.label(text, rect, colour, font, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.ellipsis_char = "."
	l.clip_text = true
	l.size = rect.size
	l.set_deferred("size", rect.size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _sprite(n: String) -> Texture2D:
	if not _tex.has(n):
		var p: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % n)
		_tex[n] = ImageTexture.create_from_image(Image.load_from_file(p)) if FileAccess.file_exists(p) else null
	return _tex[n]



class Overlay extends Control:
	var ui
	var worn: = false
	var _was: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 4

	func _process(_d: float) -> void :
		var on: bool = ui.highlighting() != null
		if on or _was:
			queue_redraw()
		_was = on

	func _draw() -> void :
		var s = ui.highlighting()
		if s == null:
			return
		var col: = Color.from_string(str(s.get("col", "#ff0000")), Color.RED)
		var fill: = Color(col.r, col.g, col.b, 0.35)
		if worn:
			for slot in Items.WORN_LAYOUT:
				if ui._differs(s, slot, true):
					var r: = Rect2(Items.WORN_LAYOUT[slot], Vector2(36, 36))
					draw_rect(r, fill)
					draw_rect(r, col, false, 1.0)
		else:
			var origin: = Vector2((Items.PANEL_SIZE.x - Items.SLOT.x * 4) / 2.0, 6.0)
			for slot in 28:
				if ui._differs(s, slot, false, true):
					var r: = Rect2(origin + Vector2((slot % 4) * Items.SLOT.x, (slot / 4) * Items.SLOT.y), Items.SLOT)
					draw_rect(r, fill)
					draw_rect(r, col, false, 1.0)

extends ColorRect














const Mods: = preload("res://mods.gd")
const Win: = preload("res://osrs_window.gd")
const BankStyle: = preload("res://bank_style.gd")
const UiFont: = preload("res://ui_font.gd")
const MOD: = "mod_bank_memory"
const W: = 242.0
const BACK: = Color("282828")
const DARK: = Color("1e1e1e")
const HOVER: = Color("323232")
const LINE: = Color("3c3c3c")
const KEY: = Color("a5a5a5")
const DIM: = Color("7c7c7c")
const ACCENT: = Color("dc8a00")
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)
const GREEN: = Color(0, 1, 0)
const RED: = Color(1, 0, 0)
const TIP: = Color8(238, 238, 238)
const ROW_H: = 38.0
const SAVE_H: = 50.0
const CASKET: = 405
const CERT_CASKET: = 406
const BANK_FILLER: = 20594
const COINS: = 995
const MONTHS: = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const NO_DATA: = "Log in to a character and open a bank window to populate bank data for that character."

var main
var path: = "user://bank_memory.json"
var account: = ""
var current: Array = []
var snapshots: Array = []
var _counts: = {}
var _next_id: = 0
var _tab: = "current"
var _sub: = "list"
var _open_id: = 0
var _before_id: = 0
var _after_id: = 0
var _naming_id: = 0
var _built: = false
var _back: Label
var _title: Label
var _tabs: Array = []
var _values: Control
var _field: LineEdit
var _scroll: ScrollContainer
var _list: Control
var _time: Label
var _empty: Label
var _compare: Control
var _saves_scroll: ScrollContainer
var _saves: VBoxContainer
var _pick_before: Control
var _pick_after: Control
var _swap: Control
var _prices_hooked: = false


func _ready() -> void :
	color = BACK
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back = _label("<", Rect2(10, 6, 14, 20), ACCENT, "b12")
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back.gui_input.connect( func(ev):
		if _left(ev):
			_show_saves_list())
	add_child(_back)
	_title = _label("Bank Memory", Rect2(10, 6, W - 20, 20), WHITE, "b12")
	add_child(_title)
	var line: = ColorRect.new()
	line.color = LINE
	line.position = Vector2(8, 30)
	line.size = Vector2(W - 16, 1)
	add_child(line)
	for t in [["current", "Current bank"], ["saves", "Saved banks"]]:
		var b: = _button(t[1], func(): _select_tab(t[0]))
		b.set_meta("tab", t[0])
		_tabs.append(b)
		add_child(b)
	_values = Values.new()
	_values.ui = self
	add_child(_values)
	_field = _edit("Search items")
	_field.text_changed.connect( func(_t):
		if _naming_id == 0:
			_apply_filter())
	_field.text_submitted.connect( func(_t): _submit_name())
	_field.focus_entered.connect( func(): set_process(true))
	add_child(_field)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_bar(_scroll.get_v_scroll_bar())
	add_child(_scroll)
	_list = ItemRows.new()
	_list.ui = self
	_scroll.add_child(_list)
	_scroll.get_v_scroll_bar().value_changed.connect( func(_v): _list.queue_redraw())
	_time = _label("", Rect2(8, 0, W - 16, 18), DIM, "p11")
	add_child(_time)
	_empty = _label(NO_DATA, Rect2(8, 0, W - 16, 60), DIM, "p12")
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.clip_text = false
	_empty.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	add_child(_empty)
	_compare = _button("Compare bank saves", func(): _show_diff())
	add_child(_compare)
	_saves_scroll = ScrollContainer.new()
	_saves_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_bar(_saves_scroll.get_v_scroll_bar())
	add_child(_saves_scroll)
	_saves = VBoxContainer.new()
	_saves.custom_minimum_size.x = W - 16 - 8
	_saves.add_theme_constant_override("separation", 4)
	_saves_scroll.add_child(_saves)
	_pick_before = Picker.new()
	_pick_before.ui = self
	_pick_before.before = true
	add_child(_pick_before)
	_pick_after = Picker.new()
	_pick_after.ui = self
	add_child(_pick_after)
	_swap = _button("Swap", func(): _swap_picks())
	_swap.tooltip_text = "Swap Before and After"
	add_child(_swap)
	_built = true
	set_process(false)
	place(position, size.y)
	refresh()


func place(at: Vector2, h: float) -> void :
	position = at
	size = Vector2(W, h)
	if _built:
		_layout()



func on_shown() -> void :
	refresh()



func _process(_d: float) -> void :
	if not _field.has_focus():
		set_process(false)
		return
	var clicked: = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not _field.is_visible_in_tree() or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED\
	or (clicked and not _field.get_global_rect().has_point(get_viewport().get_mouse_position())):
		_field.release_focus()
		if _naming_id != 0:
			_end_naming()
		set_process(false)




func _val(key: String) -> Variant:
	var d = Mods.defaults().get(key)
	if main == null or main.side == null:
		return d
	var v = main.side.settings.get(key)
	return d if v == null else v


func _on() -> bool:
	return main == null or main.side == null or Mods.on(main.side, MOD)


func on_welcome(msg: Dictionary) -> void :
	account = str(msg.get("name", ""))
	if current.is_empty() and snapshots.is_empty():
		load_saves()
	_recount()
	if is_visible_in_tree():
		refresh()


func load_saves() -> void :
	if not FileAccess.file_exists(path):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary):
		return
	current = (d.get("current", []) as Array).filter( func(s): return s is Dictionary)
	snapshots = (d.get("snapshots", []) as Array).filter( func(s): return s is Dictionary)
	for s in current + snapshots:
		s["id"] = int(s.get("id", 0))
		_next_id = maxi(_next_id, int(s["id"]))
	_recount()


func write_saves() -> void :
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"current": current, "snapshots": snapshots}))



func on_bank_closed(bank_items: Array, cargo: bool) -> void :
	if not _on() or account == "" or cargo:
		return
	var rows: = bank_items.duplicate()
	rows.sort_custom( func(a, b): return int(a[0]) < int(b[0]))
	var items: Array = []
	for e in rows:
		var id: = _canon(int(e[1]))
		var n: = int(e[2])
		if n <= 0 or id <= 0 or id == BANK_FILLER:
			continue
		items.append(id)
		items.append(n)
	for s in current.duplicate():
		if str(s.get("account", "")).to_lower() == account.to_lower():
			current.erase(s)
	current.push_front({"id": _new_id(), "account": account, "time": time_string(), "items": items})
	write_saves()
	_recount()
	if is_visible_in_tree():
		refresh()


func _new_id() -> int:
	_next_id = maxi(_next_id + 1, int(Time.get_unix_time_from_system() * 1000.0))
	return _next_id



static func time_string() -> String:
	var t: = Time.get_datetime_dict_from_system()
	return "%02d:%02d:%02d, %d %s %d" % [t["hour"], t["minute"], t["second"], t["day"], MONTHS[int(t["month"]) - 1], t["year"]]



func _canon(id: int) -> int:
	if main != null and main.items_ui != null:
		var m = main.items_ui.meta.get(id)
		if m != null and m.has("c"):
			return int(m["c"])
	return id


func mine() -> Dictionary:
	for s in current:
		if str(s.get("account", "")).to_lower() == account.to_lower():
			return s
	return {}


func save_by_id(id: int) -> Dictionary:
	for s in current + snapshots:
		if int(s["id"]) == id:
			return s
	return {}


func _recount() -> void :
	_counts.clear()
	var items: Array = mine().get("items", [])
	for i in range(0, items.size() - 1, 2):
		_counts[int(items[i])] = int(items[i + 1])



func tooltip_lines(id: int) -> Array:
	if not _on() or not bool(_val("bm_tooltips")):
		return []
	var c: = _canon(id)
	return [["Banked: %d" % int(_counts[c]), TIP]] if _counts.has(c) else []


func snapshot(from_id: int, nm: String) -> void :
	var s: = save_by_id(from_id)
	if s.is_empty() or nm.strip_edges() == "":
		return
	snapshots.push_front({"id": _new_id(), "account": s["account"], "name": nm.strip_edges(), "time": s["time"], "items": (s["items"] as Array).duplicate()})
	write_saves()
	refresh()


func delete_save(id: int) -> void :
	var s: = save_by_id(id)
	if s.is_empty():
		return
	current.erase(s)
	snapshots.erase(s)
	write_saves()
	_recount()
	if _open_id == id and _sub == "save":
		_sub = "list"
	refresh()



static func diff(before: Array, after: Array) -> Array:
	var a: = {}
	for i in range(0, after.size() - 1, 2):
		a[int(after[i])] = int(after[i + 1])
	var seen: = {}
	var out: Array = []
	for i in range(0, before.size() - 1, 2):
		var id: = int(before[i])
		seen[id] = true
		var d: int = int(a.get(id, 0)) - int(before[i + 1])
		if d != 0:
			out.append(id)
			out.append(d)
	for i in range(0, after.size() - 1, 2):
		if not seen.has(int(after[i])):
			out.append(int(after[i]))
			out.append(int(after[i + 1]))
	return out



func tsv(items: Array) -> String:
	var lines: = ["Item id\tItem name\tItem quantity"]
	for i in range(0, items.size() - 1, 2):
		lines.append("%d\t%s\t%d" % [int(items[i]), _name(int(items[i])), int(items[i + 1])])
	return "\n".join(lines) + "\n"




func _prices() -> Node:
	return main.items_ui.prices if main != null and main.items_ui != null else null



func each(id: int) -> Array:
	if id == COINS:
		return [1, 1]
	var p: = _prices()
	if p == null:
		return [0, 0]
	if p.prices.has(id):
		return p.prices[id]
	p.want([id])
	return [0, 0]



static func abbr(v: int, signed: = false) -> String:
	var a: = absi(v)
	var div: = 1
	var suf: = ""
	if a >= 1000000000:
		div = 1000000000
		suf = "B"
	elif a >= 1000000:
		div = 1000000
		suf = "M"
	elif a >= 10000:
		div = 1000
		suf = "K"
	var whole: = a / div
	var hundredths: = int((a % div) * 100 / div) if div > 1 else 0
	var s: = commas(whole)
	if hundredths > 0:
		s += ("." + ("%02d" % hundredths)).trim_suffix("0")
	return ("-" if v < 0 else ("+" if signed and v > 0 else "")) + s + suf


static func commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out



static func stack(n: int) -> String:
	var a: = absi(n)
	var s: = str(a)
	if a >= 10000000:
		s = "%dM" % (a / 1000000)
	elif a >= 100000:
		s = "%dK" % (a / 1000)
	return ("-" if n < 0 else "") + s


static func stack_colour(n: int) -> Color:
	if n >= 10000000:
		return Color(0, 1, 0.5)
	if n >= 100000:
		return WHITE
	return YELLOW




func _select_tab(t: String) -> void :
	_tab = t
	if t == "saves" and _sub != "list":
		_show_saves_list()
		return
	_end_naming()
	_field.text = ""
	refresh()


func _show_saves_list() -> void :
	_tab = "saves"
	_sub = "list"
	_end_naming()
	_field.text = ""
	refresh()


func _open_save(id: int) -> void :
	_tab = "saves"
	_sub = "save"
	_open_id = id
	_end_naming()
	_field.text = ""
	_scroll.scroll_vertical = 0
	refresh()


func _show_diff() -> void :
	_tab = "saves"
	_sub = "diff"
	_before_id = 0
	_after_id = 0
	_end_naming()
	_field.text = ""
	refresh()


func _swap_picks() -> void :
	var b: = _before_id
	_before_id = _after_id
	_after_id = b
	refresh()


func pick(before: bool) -> void :
	var opts: Array = []
	for s in current:
		opts.append(["Current bank", "<col=ff9040>%s</col>" % s["account"], func(): _set_pick(before, int(s["id"]))])
	for s in snapshots:
		opts.append(["Snapshot", "<col=ff9040>%s</col>" % s["name"], func(): _set_pick(before, int(s["id"]))])
	_menu(opts)


func _set_pick(before: bool, id: int) -> void :
	if before:
		_before_id = id
	else:
		_after_id = id
	_scroll.scroll_vertical = 0
	refresh()



static func label_of(s: Dictionary) -> String:
	return str(s["name"]) if s.has("name") else "Current bank"


func refresh() -> void :
	if not _built:
		return
	var p: = _prices()
	if p != null and not _prices_hooked:
		_prices_hooked = true
		p.changed.connect( func():
			if is_visible_in_tree():
				_fill_list())
	for b in _tabs:
		b.set_meta("on", b.get_meta("tab") == _tab)
		b.queue_redraw()
	_fill_list()
	if _tab == "saves" and _sub == "list":
		_fill_saves()
	_layout()



func _fill_list() -> void :
	var items: Array = []
	var is_diff: = false
	var shown: = {}
	if _tab == "current":
		shown = mine()
	elif _sub == "save":
		shown = save_by_id(_open_id)
	elif _sub == "diff":
		var b: = save_by_id(_before_id)
		var a: = save_by_id(_after_id)
		if not b.is_empty() and not a.is_empty():
			items = diff(b["items"], a["items"])
			is_diff = true
	if not shown.is_empty():
		items = shown["items"]
	var rows: Array = []
	var ge: = 0
	var ha: = 0
	for i in range(0, items.size() - 1, 2):
		var id: = int(items[i])
		var n: = int(items[i + 1])
		var e: Array = each(id)
		rows.append([id, n, _name(id), int(e[0]) * n, int(e[1]) * n])
		ge += int(e[0]) * n
		ha += int(e[1]) * n
	_list.all = rows
	_list.diff = is_diff
	_values.ge = ge
	_values.ha = ha
	_values.signed = is_diff
	_values.tooltip_text = "Grand Exchange value: %s gp\nHigh Alchemy value: %s gp" % [commas(ge), commas(ha)]
	_values.queue_redraw()
	_time.text = "Data from: " + str(shown["time"]) if not shown.is_empty() else ""
	_apply_filter()


func _apply_filter() -> void :
	var q: = _field.text.strip_edges().to_lower() if _naming_id == 0 else ""
	_list.rows = _list.all if q == "" else _list.all.filter( func(r): return (r[2] as String).to_lower().contains(q))
	_list.custom_minimum_size = Vector2(W - 16 - 8, _list.rows.size() * ROW_H)
	_list.size = _list.custom_minimum_size
	_list.queue_redraw()


func _fill_saves() -> void :
	for c in _saves.get_children():
		_saves.remove_child(c)
		c.queue_free()
	for s in current + snapshots:
		var r: = SaveRow.new()
		r.ui = self
		r.save = s
		r.custom_minimum_size = Vector2(W - 16 - 8, SAVE_H)
		_saves.add_child(r)


func _layout() -> void :
	var h: = size.y
	var in_saves: = _tab == "saves"
	_back.visible = in_saves and _sub != "list"
	_title.position.x = 26.0 if _back.visible else 10.0
	_title.size.x = W - _title.position.x - 10.0
	_title.text = "Bank Memory"
	if in_saves and _sub == "save":
		_title.text = label_of(save_by_id(_open_id))
	elif in_saves and _sub == "diff":
		_title.text = "Bank comparison"
	var tw: = (W - 16.0 - 4.0) / 2.0
	for i in _tabs.size():
		_tabs[i].position = Vector2(8 + i * (tw + 4.0), 36)
		_tabs[i].size = Vector2(tw, 22)
	var top: = 64.0
	var list_mode: = not in_saves or _sub != "list"
	var naming: = _naming_id != 0
	_compare.visible = in_saves and _sub == "list" and not naming
	_saves_scroll.visible = in_saves and _sub == "list"
	_pick_before.visible = in_saves and _sub == "diff"
	_pick_after.visible = _pick_before.visible
	_swap.visible = _pick_before.visible
	if _pick_before.visible:
		_pick_before.position = Vector2(8, top)
		_pick_before.size = Vector2(W - 16 - 48, 22)
		_pick_after.position = Vector2(8, top + 26)
		_pick_after.size = _pick_before.size
		_swap.position = Vector2(W - 8 - 44, top)
		_swap.size = Vector2(44, 48)
		_pick_before.queue_redraw()
		_pick_after.queue_redraw()
		top += 54.0
	if _saves_scroll.visible:
		_compare.position = Vector2(8, top)
		_compare.size = Vector2(W - 16, 24)
		_field.visible = naming
		_field.position = Vector2(8, top)
		_field.size = Vector2(W - 16, 24)
		_saves_scroll.position = Vector2(8, top + 30)
		_saves_scroll.size = Vector2(W - 16, maxf(h - top - 30 - 8, 40))
		_empty.text = "You currently do not have any bank saves."
		_empty.visible = current.is_empty() and snapshots.is_empty()
		_empty.position = Vector2(8, top + 34)
	var has_data: bool = not _list.all.is_empty() or (in_saves and _sub == "diff" and _before_id != 0 and _after_id != 0)
	if not _saves_scroll.visible:
		var none: = _tab == "current" and mine().is_empty()
		_empty.text = NO_DATA if none else ("Pick two bank saves to compare." if _sub == "diff" and not has_data else "")
		_empty.visible = _empty.text != ""
		_empty.position = Vector2(8, top + 4)
		var shows: = list_mode and not _empty.visible
		_values.visible = shows
		_field.visible = shows
		_scroll.visible = shows
		_time.visible = shows and not (in_saves and _sub == "diff")
		if shows:
			_values.position = Vector2(8, top)
			_values.size = Vector2(W - 16, 18)
			_field.position = Vector2(8, top + 22)
			_field.size = Vector2(W - 16, 24)
			_field.placeholder_text = "Search items"
			var bottom: = h - (26.0 if _time.visible else 8.0)
			_scroll.position = Vector2(8, top + 52)
			_scroll.size = Vector2(W - 16, maxf(bottom - top - 52, 40))
			_time.position = Vector2(8, h - 22)
		_list.queue_redraw()
	else:
		_values.visible = false
		_scroll.visible = false
		_time.visible = false


func save_menu(s: Dictionary) -> void :
	var nm: = "<col=ff9040>%s</col>" % label_of(s)
	var id: = int(s["id"])
	_menu([["Open", nm, func(): _open_save(id)], ["Save snapshot", nm, func(): _start_naming(id)], 
		["Copy item data", nm, func(): DisplayServer.clipboard_set(tsv(s["items"]))], 
		["Delete save", nm, func(): _menu([["Delete", nm, func(): delete_save(id)]])]])


func list_menu() -> void :
	var items: Array = []
	if _tab == "current":
		items = mine().get("items", [])
	elif _sub == "save":
		items = save_by_id(_open_id).get("items", [])
	if not items.is_empty():
		_menu([["Copy item data", "", func(): DisplayServer.clipboard_set(tsv(items))]])


func _start_naming(id: int) -> void :
	_naming_id = id
	_field.text = ""
	_field.placeholder_text = "Snapshot name, then Enter"
	_layout()
	_field.grab_focus()


func _submit_name() -> void :
	if _naming_id == 0:
		return
	var id: = _naming_id
	var nm: = _field.text.strip_edges().left(50)
	_end_naming()
	_field.release_focus()
	if nm != "":
		snapshot(id, nm)
	else:
		refresh()


func _end_naming() -> void :
	if _naming_id == 0:
		return
	_naming_id = 0
	_field.text = ""
	_field.placeholder_text = "Search items"
	_layout()


func _menu(opts: Array) -> void :
	if main != null and main.items_ui != null:
		main.items_ui._open_menu(opts)


func _name(id: int) -> String:
	return main.items_ui.item_name(id) if main != null and main.items_ui != null else "Item %d" % id


func icon(id: int, n: int) -> Texture2D:
	return main.items_ui.icon_for(id, n) if main != null and main.items_ui != null else null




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



func _button(text: String, cb: Callable) -> Control:
	var b: = Control.new()
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta("hover", false)
	b.mouse_entered.connect( func(): b.set_meta("hover", true);b.queue_redraw())
	b.mouse_exited.connect( func(): b.set_meta("hover", false);b.queue_redraw())
	b.gui_input.connect( func(ev):
		if _left(ev):
			cb.call())
	b.draw.connect( func():
		var tab: = b.has_meta("tab")
		var on: bool = b.get_meta("on", false)
		b.draw_rect(Rect2(Vector2.ZERO, b.size), HOVER if b.get_meta("hover") else DARK)
		if tab:
			if on:
				b.draw_rect(Rect2(0, b.size.y - 2, b.size.x, 2), ACCENT)
		else:
			b.draw_rect(Rect2(Vector2.ZERO, b.size), LINE, false, 1.0)
		var t: = fit(text, b.size.x - 6.0, "p12")
		var w: = text_w(t, "p12")
		put(b, t, Vector2((b.size.x - w) / 2.0, b.size.y / 2.0 + 5.0), WHITE if (on or not tab) else KEY, "p12"))
	return b


static func text_w(text: String, font: = "p11") -> float:
	return UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x



static func put(c: CanvasItem, text: String, at: Vector2, col: Color, font: = "p11") -> void :
	var f: Font = UiFont.get_font(font)
	c.draw_string(f, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
	c.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)



static func fit(text: String, width: float, font: = "p11") -> String:
	if text_w(text, font) <= width:
		return text
	var n: = text.length()
	while n > 1 and text_w(text.substr(0, n) + "..", font) > width:
		n -= 1
	return text.substr(0, n) + ".."


static func value_colour(v: int) -> Color:
	return WHITE if v == 0 else (GREEN if v > 0 else RED)



class Values extends Control:
	var ui
	var ge: = 0
	var ha: = 0
	var signed: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _make_custom_tooltip(for_text: String) -> Object:
		return preload("res://skin_tooltip.gd").tip(for_text, Color(0, 0, 0, 0)) if for_text.strip_edges() != "" else null

	func _draw() -> void :
		var half: = size.x / 2.0
		for k in 2:
			var head: String = ["GE: ", "HA: "][k]
			var v: int = [ge, ha][k]
			var num: String = ui.abbr(v, signed)
			var w: float = ui.text_w(head + num, "p12")
			var x: = half * k + (half - w) / 2.0
			ui.put(self, head, Vector2(x, 14), WHITE, "p12")
			ui.put(self, num, Vector2(x + ui.text_w(head, "p12"), 14), ui.value_colour(v) if signed else WHITE, "p12")



class ItemRows extends Control:
	var ui
	var all: Array = []
	var rows: Array = []
	var diff: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = " "

	func _row_at(at: Vector2) -> int:
		var i: = int(at.y / ROW_H)
		return i if i >= 0 and i < rows.size() else -1

	func _get_tooltip(at: Vector2) -> String:
		var i: = _row_at(at)
		if i < 0:
			return ""
		var r: Array = rows[i]
		var q: String = ("+" if diff and int(r[1]) > 0 else "") + ui.commas(int(r[1]))
		return "%s x %s\nGE: %s gp\nHA: %s gp" % [r[2], q, ui.commas(int(r[3])), ui.commas(int(r[4]))]

	func _make_custom_tooltip(for_text: String) -> Object:
		return preload("res://skin_tooltip.gd").tip(for_text, Color(0, 0, 0, 0)) if for_text.strip_edges() != "" else null

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			ui.list_menu()

	func _draw() -> void :
		var sc: = get_parent() as ScrollContainer
		var top: = float(sc.scroll_vertical) if sc != null else 0.0
		var view: = sc.size.y if sc != null else size.y
		var first: = maxi(0, int(top / ROW_H))
		var last: = mini(rows.size(), int((top + view) / ROW_H) + 1)
		for i in range(first, last):
			var r: Array = rows[i]
			var y: = i * ROW_H
			draw_rect(Rect2(0, y, size.x, ROW_H - 2), DARK)
			var id: = int(r[0])
			var n: = int(r[1])
			var tex: Texture2D = ui.icon(id, absi(n))
			if tex != null:
				var ts: = tex.get_size()
				draw_texture(tex, Vector2(2, y + 2) + (Vector2(36, 32) - ts) / 2.0)
			if diff:
				ui.put(self, ("+" if n > 0 else "") + ui.stack(n), Vector2(2, y + 11), ui.value_colour(n))
			elif n > 1:
				ui.put(self, ui.stack(n), Vector2(2, y + 11), ui.stack_colour(n))
			var room: = size.x - 44.0 - 4.0
			ui.put(self, ui.fit(str(r[2]), room, "p12"), Vector2(44, y + 15), WHITE, "p12")
			var ge: = int(r[3])
			var ha: = int(r[4])
			var ge_t: String = "GE: " + ui.abbr(ge, diff)
			ui.put(self, ui.fit(ge_t, room / 2.0), Vector2(44, y + 31), ui.value_colour(ge) if diff else KEY)
			ui.put(self, ui.fit("HA: " + ui.abbr(ha, diff), room / 2.0), Vector2(44 + room / 2.0, y + 31), ui.value_colour(ha) if diff else KEY)



class SaveRow extends Control:
	var ui
	var save: = {}
	var _hover: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect( func(): _hover = true;queue_redraw())
		mouse_exited.connect( func(): _hover = false;queue_redraw())

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton and ev.pressed:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				ui._open_save(int(save["id"]))
			elif ev.button_index == MOUSE_BUTTON_RIGHT:
				ui.save_menu(save)

	func _draw() -> void :
		draw_rect(Rect2(Vector2.ZERO, size), HOVER if _hover else DARK)
		var tex: Texture2D = ui.icon(CERT_CASKET if save.has("name") else CASKET, 1)
		if tex != null:
			draw_texture(tex, Vector2(2, 2) + (Vector2(36, 32) - tex.get_size()) / 2.0)
		var room: = size.x - 44.0 - 4.0
		ui.put(self, ui.fit(ui.label_of(save), room, "p12"), Vector2(44, 15), WHITE, "p12")
		ui.put(self, ui.fit(str(save.get("account", "")), room), Vector2(44, 30), KEY)
		ui.put(self, ui.fit(str(save.get("time", "")), room), Vector2(44, 44), DIM)



class Picker extends Control:
	var ui
	var before: = false
	var _hover: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect( func(): _hover = true;queue_redraw())
		mouse_exited.connect( func(): _hover = false;queue_redraw())

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			ui.pick(before)

	func _draw() -> void :
		draw_rect(Rect2(Vector2.ZERO, size), HOVER if _hover else DARK)
		draw_rect(Rect2(Vector2.ZERO, size), LINE, false, 1.0)
		var head: = "Before: " if before else "After: "
		ui.put(self, head, Vector2(5, 15), KEY, "p12")
		var s: Dictionary = ui.save_by_id(ui._before_id if before else ui._after_id)
		var t: = "(pick a save)"
		if not s.is_empty():
			t = str(s["name"]) if s.has("name") else "%s (current)" % s["account"]
		var x: float = 5.0 + ui.text_w(head, "p12")
		ui.put(self, ui.fit(t, size.x - x - 5.0, "p12"), Vector2(x, 15), WHITE if not s.is_empty() else DIM, "p12")

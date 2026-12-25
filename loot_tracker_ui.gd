extends Control







const Win: = preload("res://osrs_window.gd")
const Mods: = preload("res://mods.gd")
const BankStyle: = preload("res://bank_style.gd")
const UiFont: = preload("res://ui_font.gd")
const Tabs: = preload("res://tabs.gd")
const PANEL_W: = 242.0
const STRIP_W: = 28.0
const BUTTON_Y: = 190.0
const TOP: = 96.0
const COLUMNS: = 5
const CELL: = Vector2(42, 42)
const LOOTING_BAG: = 11941
const MAX_KILLS: = 2000
const MAX_ROWS: = 60
const BACK: = Color("282828")
const DARK: = Color("1e1e1e")
const LINE: = Color("3c3c3c")
const TEXT: = Color("c6c6c6")
const DIM: = Color("7c7c7c")
const ACCENT: = Color("dc8a00")
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)

var main
var kills: Array = []
var by_kill: = false
var show_hidden: = false
var collapsed: = {}
var _asked: = false
var _got: = false
var _asked_at: = -1000000000.0
var _open: = false
var _panel: ColorRect
var _strip: ColorRect
var _button: Control
var _button_mark: ColorRect
var _wrench: Control
var _plugins: Control
var setups: Control
var _setups_tab: Control
var _tab: = "loot"
var _tabs: = {}
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _count: Label
var _value: Label
var _empty: Label
var _bag: TextureRect
var _icons: = {}


func _ready() -> void :
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 70
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip = ColorRect.new()
	_strip.color = DARK
	_strip.visible = false
	_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_strip)
	_panel = ColorRect.new()
	_panel.color = BACK
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	var x: = 62.0
	for kind in ["collapse", "source", "kill", "eye"]:
		_icons[kind] = _top_icon(kind, Vector2(x, 6))
		x += 32.0
	var summary: = Panel.new()
	summary.position = Vector2(8, 40)
	summary.size = Vector2(PANEL_W - 16, 48)
	summary.add_theme_stylebox_override("panel", BankStyle.box(DARK, DARK, 0))
	summary.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			main.items_ui._open_menu([["Reset All", "", reset_all]]))
	_panel.add_child(summary)
	_bag = TextureRect.new()
	_bag.position = Vector2(6, 8)
	_bag.size = Vector2(36, 32)
	_bag.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary.add_child(_bag)
	_count = _text("", Rect2(50, 6, 170, 18), TEXT, "p12")
	summary.add_child(_count)
	_value = _text("", Rect2(50, 24, 170, 18), TEXT, "p12")
	summary.add_child(_value)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(8, TOP)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var bar: = _scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 6
	bar.add_theme_stylebox_override("scroll", BankStyle.box(DARK, DARK, 0))
	bar.add_theme_stylebox_override("grabber", BankStyle.box(LINE, LINE, 0))
	bar.add_theme_stylebox_override("grabber_highlight", BankStyle.box(DIM, DIM, 0))
	bar.add_theme_stylebox_override("grabber_pressed", BankStyle.box(DIM, DIM, 0))
	_panel.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size.x = _list_width()
	_rows.add_theme_constant_override("separation", 6)
	_scroll.add_child(_rows)
	_empty = _text("""You have not received
any loot yet.""", Rect2(16, TOP + 8, PANEL_W - 32, 40), DIM, "p12")
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_empty)
	_button = Control.new()
	_button.size = Vector2(STRIP_W, STRIP_W)
	_button.tooltip_text = "Loot Tracker"
	_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(_button)
	_button_mark = ColorRect.new()
	_button_mark.color = ACCENT
	_button_mark.size = Vector2(2, STRIP_W)
	_button_mark.visible = false
	_button_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.add_child(_button_mark)
	var icon: = TextureRect.new()
	icon.name = "Icon"
	icon.size = _button.size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.add_child(icon)
	_button.mouse_entered.connect( func(): icon.modulate = Color(1.35, 1.3, 1.2))
	_button.mouse_exited.connect( func(): icon.modulate = WHITE)
	_button.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			toggle("loot"))
	_plugins = preload("res://plugins_panel.gd").new()
	_plugins.main = main
	_plugins.visible = false
	add_child(_plugins)
	_wrench = _strip_button("side_icons_11", "Plugins", "plugins")
	setups = preload("res://inventory_setups_ui.gd").new()
	setups.main = main
	setups.visible = false
	add_child(setups)
	_setups_tab = _strip_button("side_icons_4", "Inventory Setups", "setups")
	_set_pictures.call_deferred()
	place(get_viewport_rect().size)




func add_tab(tab: String, node: Control, sprite: String, tip: String, mod: String) -> void :
	node.visible = false
	add_child(node)
	_tabs[tab] = {"node": node, "button": _strip_button(sprite, tip, tab), "mod": mod}
	place(get_viewport_rect().size)


func tab_node(tab: String) -> Control:
	return _tabs[tab]["node"] if _tabs.has(tab) else null



func _strip_button(sprite: String, tip: String, tab: String) -> Control:
	var b: = Control.new()
	b.size = Vector2(STRIP_W, STRIP_W)
	b.tooltip_text = tip
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(b)
	var icon: = TextureRect.new()
	var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % sprite)
	if FileAccess.file_exists(path):
		icon.texture = ImageTexture.create_from_image(Image.load_from_file(path))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = b.size
	if icon.texture != null and icon.texture.get_width() <= 14:
		var k: = floorf(STRIP_W / icon.texture.get_width())
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.size = icon.texture.get_size() * k
		icon.position = ((b.size - icon.size) * 0.5).floor()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	b.mouse_entered.connect( func(): icon.modulate = Color(1.35, 1.3, 1.2))
	b.mouse_exited.connect( func(): icon.modulate = WHITE)
	b.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			toggle(tab))
	return b


func _set_pictures() -> void :
	if main == null or main.items_ui == null:
		return
	var bag: Texture2D = main.items_ui.icon_for(LOOTING_BAG, 1)
	_bag.texture = bag
	(_button.get_node("Icon") as TextureRect).texture = bag
	if main.orbs != null and main.orbs.loot_button != null:
		(main.orbs.loot_button.get_node("Icon") as TextureRect).texture = bag


func _text(text: String, rect: Rect2, colour: Color, font: String, size_px: = 16) -> Label:
	var l: = Win.label(text, rect, colour, font, size_px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _list_width() -> float:
	return PANEL_W - 16.0 - 8.0



func _top_icon(kind: String, at: Vector2) -> Control:
	var c: = Control.new()
	c.position = at
	c.size = Vector2(26, 26)
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.tooltip_text = {"collapse": "Collapse or expand all", "source": "Group loot by source", "kill": "Show each kill", "eye": "Show hidden loot"}[kind]
	c.draw.connect( func(): _draw_icon(c, kind))
	c.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_press_icon(kind))
	_panel.add_child(c)
	return c


func _press_icon(kind: String) -> void :
	match kind:
		"collapse":
			collapse_all()
		"source":
			_set_group(false)
		"kill":
			_set_group(true)
		"eye":
			_toggle_hidden()


func _draw_icon(c: Control, kind: String) -> void :
	var on: bool = (kind == "source" and not by_kill) or (kind == "kill" and by_kill) or (kind == "eye" and show_hidden) or kind == "collapse"
	var col: Color = WHITE if on else DIM
	match kind:
		"collapse":
			c.draw_polyline(PackedVector2Array([Vector2(7, 10), Vector2(13, 16), Vector2(19, 10)]), col, 2.0)
		"source":
			c.draw_rect(Rect2(7, 7, 12, 5), col)
			c.draw_rect(Rect2(7, 14, 12, 5), col)
		"kill":
			for y in [8, 12, 16]:
				c.draw_rect(Rect2(7, y, 12, 2), col)
		"eye":
			c.draw_polyline(PackedVector2Array([Vector2(4, 13), Vector2(9, 8), Vector2(17, 8), Vector2(22, 13), Vector2(17, 18), Vector2(9, 18), Vector2(4, 13)]), col, 1.5)
			c.draw_circle(Vector2(13, 13), 3.0, col)
			if not show_hidden:
				c.draw_line(Vector2(5, 20), Vector2(21, 6), col, 1.5)


func _redraw_icons() -> void :
	for k in _icons:
		(_icons[k] as Control).queue_redraw()



func dock_width() -> float:
	return (PANEL_W + STRIP_W) * scale.x if _open else 0.0




func place(screen: Vector2) -> void :
	if _panel == null:
		return
	var k: float = preload("res://ui_scale.gd").whole_screen()
	scale = Vector2(k, k)
	position = Vector2.ZERO
	var vp: = screen / k
	_panel.position = Vector2(vp.x - PANEL_W - STRIP_W, 0)
	_panel.size = Vector2(PANEL_W, vp.y)
	_strip.position = Vector2(vp.x - STRIP_W, 0)
	_strip.size = Vector2(STRIP_W, vp.y)
	_scroll.size = Vector2(PANEL_W - 16.0, maxf(vp.y - TOP - 8.0, 40.0))
	_button.position = Vector2(vp.x - STRIP_W, 8.0 if _open else BUTTON_Y)
	var on: bool = main == null or Mods.on(_side(), "mod_loot_tracker")
	_button.visible = on and _open
	if main != null and main.orbs != null and main.orbs.loot_button != null:
		main.orbs.loot_button.visible = on
		main.orbs.dps_button.visible = Mods.on(_side(), "mod_dps_calculator")
	_plugins.place(_panel.position, vp.y)
	_wrench.position = Vector2(vp.x - STRIP_W, 40.0)
	_wrench.visible = _open
	setups.place(_panel.position, vp.y)
	_setups_tab.position = Vector2(vp.x - STRIP_W, 72.0)
	_setups_tab.visible = _open and (main == null or Mods.on(_side(), "mod_inventory_setups"))
	var marks: = {"plugins": _wrench, "setups": _setups_tab}
	var y: = 104.0
	for t in _tabs:
		var e: Dictionary = _tabs[t]
		e["node"].place(_panel.position, vp.y)
		e["button"].position = Vector2(vp.x - STRIP_W, y)
		e["button"].visible = _open and (main == null or Mods.on(_side(), e["mod"]))
		if e["button"].visible:
			y += 32.0
		marks[t] = e["button"]
	_button_mark.reparent(marks.get(_tab, _button), false)
	_button_mark.visible = _open


func is_open() -> bool:
	return _open



func open(tab: = "loot") -> void :
	_tab = tab
	if tab == "loot":
		_ask()
	elif tab == "setups":
		setups.ask()
	elif _tabs.has(tab):
		pass
	elif _plugins.has_method("show_list") and not _open:
		_plugins.show_list()
	_set_open(true)
	refresh()


func close() -> void :
	_set_open(false)



func toggle(tab: = "loot") -> void :
	if _open and _tab == tab:
		close()
	else:
		open(tab)


func _set_open(on: bool) -> void :
	_open = on
	_panel.visible = on and _tab == "loot"
	_plugins.visible = on and _tab == "plugins"
	setups.visible = on and _tab == "setups"
	for t in _tabs:
		_tabs[t]["node"].visible = on and _tab == t
		if on and _tab == t and _tabs[t]["node"].has_method("on_shown"):
			_tabs[t]["node"].on_shown()
	_strip.visible = on
	Tabs.reserved = dock_width()
	if main != null and main.hud != null:
		main.hud.relayout()
	place(get_viewport_rect().size)


func _set_group(kills_each: bool) -> void :
	by_kill = kills_each
	_redraw_icons()
	refresh()


func _toggle_hidden() -> void :
	show_hidden = not show_hidden
	_redraw_icons()
	refresh()


func collapse_all() -> void :
	var all_shut: = true
	for g in _groups():
		if not collapsed.has(g["key"]):
			all_shut = false
	collapsed.clear()
	if not all_shut:
		for g in _groups():
			collapsed[g["key"]] = true
	refresh()


func reset_all() -> void :
	kills.clear()
	collapsed.clear()
	main.net.send_line("lootreset")
	refresh()



func reset_source(src: String) -> void :
	kills = kills.filter( func(e): return e["src"] != src)
	main.net.send_line("lootreset %s" % src)
	refresh()





func on_loot(msg: Dictionary) -> void :
	if not Mods.on(_side(), "mod_loot_tracker"):
		return
	_ask()
	var e: = {"src": str(msg.get("src", "")), "lv": int(msg.get("lv", 0)), "at": Time.get_unix_time_from_system(), "items": msg.get("items", [])}
	kills.push_front(e)
	_fold()
	if _side() != null and bool(_side().settings.get("lt_chat", false)) and not _source_hidden(e["src"]):
		if int(msg.get("kc", 0)) > 0:
			main.chat.add_message("Your %s kill count is: <col=ff0000>%d</col>." % [str(msg.get("kcname", e["src"])), int(msg.get("kc", 0))])
		main.chat.add_message("Loot: %s (%s gp): %s" % [e["src"], _short(_value_of(e["items"])), _item_words(e["items"])])
	if _open:
		refresh()



func _item_words(items: Array) -> String:
	var rows: = items.duplicate()
	rows.sort_custom( func(a, b): return int(a[1]) * int(a[2]) > int(b[1]) * int(b[2]))
	var out: Array = []
	for r in rows:
		var nm: String = main.items_ui.item_name(int(r[0])) if main.items_ui != null else "item %d" % int(r[0])
		out.append(nm if int(r[1]) == 1 else "%s x %s" % [_thousands(int(r[1])), nm])
	return ", ".join(out)


func _thousands(n: int) -> String:
	var t: = str(n)
	var out: = ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return t + out


func _side():
	return main.side if main != null else null



func _ask() -> void :
	if _got or main == null or main.net == null:
		return
	var now: = Time.get_ticks_msec() / 1000.0
	if _asked and now - _asked_at < 5.0:
		return
	_asked = true
	_asked_at = now
	main.net.send_line("lootget")




func _fold() -> void :
	var singles: = 0
	for e in kills:
		if int(e.get("n", 0)) == 0:
			singles += 1
	if singles <= MAX_KILLS:
		return
	var sums: = {}
	for e in kills:
		if int(e.get("n", 0)) > 0:
			sums["%s|%d" % [e["src"], int(e["lv"])]] = e
	var i: = kills.size() - 1
	while singles > MAX_KILLS and i >= 0:
		var e: Dictionary = kills[i]
		if int(e.get("n", 0)) == 0:
			var k: = "%s|%d" % [e["src"], int(e["lv"])]
			if not sums.has(k):
				sums[k] = {"src": e["src"], "lv": int(e["lv"]), "at": e["at"], "n": 0, "items": []}
				kills.append(sums[k])
			var s: Dictionary = sums[k]
			var d: = _merge(s["items"])
			_add(d, e["items"])
			s["items"] = d.values()
			s["n"] = int(s["n"]) + 1
			s["at"] = maxf(float(s["at"]), float(e["at"]))
			kills.remove_at(i)
			singles -= 1
		i -= 1



func on_list(msg: Dictionary) -> void :
	var from_server: Array = msg.get("kills", [])
	var seen: = {}
	for e in from_server:
		seen["%s@%s" % [e["src"], str(e["at"])]] = true
	var newer: = kills.filter( func(e): return not seen.has("%s@%s" % [e["src"], str(int(e["at"]))]))
	kills = newer + from_server
	_got = true
	_fold()
	refresh()



func reset_login() -> void :
	_asked = false
	_got = false
	_asked_at = -1000000000.0
	kills = []




func _names(key: String) -> Array:
	var out: = []
	if _side() != null:
		for part in String(_side().settings.get(key, "")).split(",", false):
			if part.strip_edges() != "":
				out.append(part.strip_edges().to_lower())
	return out


func _source_hidden(src: String) -> bool:
	return src.to_lower() in _names("lt_sources")


func _item_hidden(id: int) -> bool:
	return main.items_ui.item_name(id).to_lower() in _names("lt_items")



func _toggle_name(key: String, name_text: String) -> void :
	var s = _side()
	if s == null:
		return
	var parts: = []
	var found: = false
	for part in String(s.settings.get(key, "")).split(",", false):
		if part.strip_edges().to_lower() == name_text.to_lower():
			found = true
		elif part.strip_edges() != "":
			parts.append(part.strip_edges())
	if not found:
		parts.append(name_text)
	s.settings[key] = ", ".join(parts)
	s._save_settings()
	refresh()




func _unit(row: Array) -> int:
	var type: = int(_side().settings.get("lt_price", 0)) if _side() != null else 0
	return int(row[3]) if type == 1 and row.size() > 3 else int(row[2])


func _value_of(items: Array) -> int:
	var total: = 0
	for r in items:
		if not _item_hidden(int(r[0])):
			total += int(r[1]) * _unit(r)
	return total



func _groups() -> Array:
	var out: = []
	if by_kill:
		var n: = 0
		for e in kills:
			if _visible_source(e["src"]):
				var title: String = e["src"] + (" (lvl %d)" % int(e["lv"]) if int(e["lv"]) > 0 else "")
				out.append({"key": "%s@%s" % [e["src"], str(e["at"])], "src": e["src"], "title": title, "kills": maxi(1, int(e.get("n", 1))), "items": _sorted(_merge(e["items"]))})
				n += 1
				if n >= MAX_ROWS:
					break
		return out
	var by: = {}
	for e in kills:
		if not _visible_source(e["src"]):
			continue
		var k: = "%s|%d" % [e["src"], int(e["lv"])]
		if not by.has(k):
			var title: String = e["src"] + (" (lvl %d)" % int(e["lv"]) if int(e["lv"]) > 0 else "")
			by[k] = {"key": k, "src": e["src"], "title": title, "kills": 0, "items": {}, "newest": float(e["at"])}
			out.append(by[k])
		by[k]["kills"] = int(by[k]["kills"]) + maxi(1, int(e.get("n", 1)))
		_add(by[k]["items"], e["items"])
	for g in out:
		g["items"] = _sorted(g["items"])
	return out


func _visible_source(src: String) -> bool:
	return show_hidden or not _source_hidden(src)


func _merge(items: Array) -> Dictionary:
	var d: = {}
	_add(d, items)
	return d


func _add(into: Dictionary, items: Array) -> void :
	for r in items:
		var id: = int(r[0])
		if into.has(id):
			into[id][1] = int(into[id][1]) + int(r[1])
		else:
			into[id] = [id, int(r[1]), int(r[2]), int(r[3]) if r.size() > 3 else 0]


func _sorted(d: Dictionary) -> Array:
	var rows: Array = d.values()
	rows.sort_custom( func(a, b): return int(a[1]) * _unit(a) > int(b[1]) * _unit(b))
	return rows


func refresh() -> void :
	if _rows == null:
		return
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var total: = 0
	var count: = 0
	var groups: = _groups()
	for g in groups:
		count += int(g["kills"])
		if not _source_hidden(g["src"]):
			total += _value_of(g["items"])
		_rows.add_child(_heading(g))
		if not collapsed.has(g["key"]):
			var grid: = _grid(g)
			if grid != null:
				_rows.add_child(grid)
	_empty.visible = groups.is_empty()
	var type: = ""
	if _side() != null and bool(_side().settings.get("lt_show_type", false)):
		type = " (HA)" if int(_side().settings.get("lt_price", 0)) == 1 else " (GE)"
	_count.text = "Total count: %s" % _commas(count)
	_value.text = "Total value: %s%s" % [_short(total), type]


func _text_width(text: String, font: = "b12") -> float:
	return UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x



func _fit(text: String, width: float, font: = "b12") -> String:
	if _text_width(text, font) <= width:
		return text
	var n: = text.length()
	while n > 1 and _text_width(text.substr(0, n) + "..", font) > width:
		n -= 1
	return text.substr(0, n).strip_edges() + ".."


func _heading(g: Dictionary) -> Control:
	var src: String = g["src"]
	var hidden: = _source_hidden(src)
	var p: = Panel.new()
	p.custom_minimum_size = Vector2(_list_width(), 26)
	p.add_theme_stylebox_override("panel", BankStyle.box(DARK, DARK, 0))
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var money: = _short(_value_of(g["items"])) + " gp"
	var kills_text: = (" x %s" % _commas(int(g["kills"]))) if int(g["kills"]) > 1 else ""
	var room: = _list_width() - 16.0 - _text_width(money, "p12") - 4.0
	p.add_child(_text(_fit(g["title"], room - _text_width(kills_text, "p12"), "p12") + kills_text, Rect2(6, 3, room, 20), DIM if hidden else WHITE, "p12"))
	var value: = _text(money, Rect2(_list_width() - 96, 3, 90, 20), DIM, "p12")
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.add_child(value)
	p.gui_input.connect( func(ev):
		if not (ev is InputEventMouseButton and ev.pressed):
			return
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if collapsed.has(g["key"]):
				collapsed.erase(g["key"])
			else:
				collapsed[g["key"]] = true
			refresh()
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			main.items_ui._open_menu([["Show" if hidden else "Hide", src, func(): _toggle_name("lt_sources", src)], ["Delete", src, func(): reset_source(src)]]))
	return p


func _grid(g: Dictionary) -> Control:
	var grid: = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	var any: = false
	for r in g["items"]:
		var id: = int(r[0])
		var hidden: = _item_hidden(id)
		if hidden and not show_hidden:
			continue
		any = true
		grid.add_child(_cell(r, hidden))
	return grid if any else null


func _cell(r: Array, hidden: bool) -> Control:
	var id: = int(r[0])
	var count: = int(r[1])
	var cell: = ColorRect.new()
	cell.color = DARK
	cell.custom_minimum_size = CELL
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	var item_name: String = main.items_ui.item_name(id)
	cell.tooltip_text = "%s x %s\n%s gp" % [item_name, _commas(count), _commas(count * _unit(r))]
	var icon: = TextureRect.new()
	icon.texture = main.items_ui.icon_for(id, count)
	icon.position = Vector2(3, 5)
	icon.size = Vector2(36, 32)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hidden:
		icon.modulate = Color(1, 1, 1, 0.4)
	cell.add_child(icon)
	if count > 1:
		cell.add_child(_text(_stack(count), Rect2(2, 0, 40, 14), _stack_colour(count), "p11"))
	cell.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			main.items_ui._open_menu([["Show" if hidden else "Hide", item_name, func(): _toggle_name("lt_items", item_name)]]))
	return cell


static func _stack(n: int) -> String:
	if n >= 10000000:
		return "%dM" % (n / 1000000)
	if n >= 100000:
		return "%dK" % (n / 1000)
	return str(n)


static func _stack_colour(n: int) -> Color:
	if n >= 10000000:
		return Color(0, 1, 0.5)
	if n >= 100000:
		return WHITE
	return YELLOW


static func _commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out



static func _short(n: int) -> String:
	if n >= 1000000000:
		return "%.2fB" % (n / 1000000000.0)
	if n >= 1000000:
		return "%.2fM" % (n / 1000000.0)
	if n >= 1000:
		return "%.1fK" % (n / 1000.0)
	return str(n)

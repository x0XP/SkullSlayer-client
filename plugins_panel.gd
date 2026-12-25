extends ColorRect




const Mods: = preload("res://mods.gd")
const Win: = preload("res://osrs_window.gd")
const BankStyle: = preload("res://bank_style.gd")
const UiFont: = preload("res://ui_font.gd")
const W: = 242.0
const ROW_H: = 26.0
const BACK: = Color("282828")
const DARK: = Color("1e1e1e")
const HOVER: = Color("323232")
const LINE: = Color("3c3c3c")
const TEXT: = Color("c6c6c6")
const DIM: = Color("7c7c7c")
const ACCENT: = Color("dc8a00")
const WHITE: = Color(1, 1, 1)

var main
var _page: = ""
var _title: Label
var _back: Label
var _master: TextureRect
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _tex: = {}
var _names: = {}
var _il: = {}
var _notes: = {}
var _loot_mode: = "items"
var _picker_only: = false
var _party_loot_blocked: = false
var _pickers: Array = []


func _ready() -> void :
	if _picker_only:
		visible = false
		set_process(false)
		return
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
	_title = _label("Plugins", Rect2(10, 6, W - 54, 20), WHITE, "b12")
	_title.mouse_filter = Control.MOUSE_FILTER_STOP
	_title.gui_input.connect( func(ev):
		if _left(ev) and _page != "":
			show_list())
	add_child(_title)
	_master = _box_icon(false)
	_master.position = Vector2(W - 32, 8)
	_master.gui_input.connect( func(ev):
		if _left(ev) and _page != "":
			_put(_page, not _on(_page))
			_master.texture = _tick(_on(_page)))
	add_child(_master)
	var line: = ColorRect.new()
	line.color = LINE
	line.position = Vector2(8, 30)
	line.size = Vector2(W - 16, 1)
	add_child(line)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(8, 36)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_bar(_scroll.get_v_scroll_bar())
	add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size.x = W - 16 - 8
	_rows.add_theme_constant_override("separation", 4)
	_scroll.add_child(_rows)
	place(position, size.y)
	show_list()
	_wire_net()



func _wire_net() -> void :
	var net = main.get("net") if main != null else null
	if net != null and net.has_signal("loottable") and not net.loottable.is_connected(on_loottable):
		net.lootsearch.connect(on_lootsearch)
		net.loottable.connect(on_loottable)




func _process(_delta: float) -> void :
	var blocked: = Mods.auto_loot_blocked(main)
	if blocked != _party_loot_blocked:
		_party_loot_blocked = blocked
		if _page == "" or _page == "mod_auto_loot":
			show_list()
	var f: = get_viewport().gui_get_focus_owner()
	if not ((f is LineEdit or f is TextEdit) and is_ancestor_of(f)):
		return
	var clicked: = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not f.is_visible_in_tree() or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED\
	or (clicked and not f.get_global_rect().has_point(get_viewport().get_mouse_position()))\
	or Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_KP_ENTER):
		f.release_focus()


func place(at: Vector2, h: float) -> void :
	position = at
	size = Vector2(W, h)
	if _scroll != null:
		_scroll.size = Vector2(W - 16, maxf(h - 44, 40))


func show_list() -> void :
	_page = ""
	_title.text = "Plugins"
	_title.position.x = 10
	_back.visible = false
	_master.visible = false
	_clear()
	var list: Array = Mods.LIST.duplicate()
	list.sort_custom( func(a, b): return str(a[1]).naturalnocasecmp_to(str(b[1])) < 0)
	for m in list:
		_rows.add_child(_plugin_row(m))
	_scroll.scroll_vertical = 0


func show_page(mod_key: String) -> void :
	if mod_key == "mod_auto_loot" and Mods.auto_loot_blocked(main):
		show_list()
		return
	var m: Array = []
	for row in Mods.LIST:
		if row[0] == mod_key:
			m = row
	if m.is_empty():
		return
	_page = mod_key
	_title.text = m[1]
	_title.position.x = 24
	_back.visible = true
	_master.visible = true
	_master.texture = _tick(_on(mod_key))
	_clear()
	var about: = _label(m[2], Rect2(0, 0, W - 32, 0), DIM, "p12")
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.clip_text = false
	about.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	about.custom_minimum_size = Vector2(W - 32, 0)
	_rows.add_child(about)
	var rows: = Mods.page(mod_key)
	if not rows.is_empty():
		var sep: = ColorRect.new()
		sep.color = LINE
		sep.custom_minimum_size = Vector2(0, 1)
		_rows.add_child(sep)
	for r in rows:
		match r[0]:
			"button":
				var button: = Button.new()
				button.text = r[2]
				button.custom_minimum_size = Vector2(W - 24, 24)
				preload("res://ui_style.gd").apply(button, "label")
				preload("res://polished_ui.gd").button(button, false, true)
				button.pressed.connect( func():
					if r[1] == "isk_open" and main != null and main.immersive_skilling != null:
						main.immersive_skilling.show_panel()
					elif r[1] == "dps_open" and main != null and main.dps_ui != null:
						main.dps_ui.open()
					elif r[1] == "item_find_open" and main != null and main.wiring.item_find != null:
						main.wiring.item_find.open()
					elif r[1] == "boss_guide_open" and main != null and main.wiring.boss_guide != null:
						main.wiring.boss_guide.open())
				_rows.add_child(button)
			"check":
				_rows.add_child(_check_row(r))
			"choice":
				_rows.add_child(_choice_row(r))
			"text":
				_rows.add_child(_text_row(r))
			"items":
				_rows.add_child(_items_row(r))
			"num":
				_rows.add_child(_num_row(r))
			"col":
				_rows.add_child(_colour_row(r))
	_scroll.scroll_vertical = 0




func _plugin_row(m: Array) -> Control:
	var key: String = m[0]
	var row: = ColorRect.new()
	row.color = DARK
	row.custom_minimum_size = Vector2(W - 24, ROW_H)
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.tooltip_text = m[2]
	if key == "mod_auto_loot" and Mods.auto_loot_blocked(main):
		row.mouse_default_cursor_shape = Control.CURSOR_ARROW
		row.tooltip_text = "Auto-loot is unavailable in the Falador Party Room. Pick up balloon drops by hand."
		row.add_child(_label("Auto-loot (unavailable)", Rect2(8, 3, W - 40, 20), DIM, "p12"))
		return row
	var mark: = ColorRect.new()
	mark.color = ACCENT
	mark.size = Vector2(2, ROW_H)
	mark.visible = false
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var title: = _label(m[1], Rect2(8, 3, W - 24 - 72, 20), TEXT if _on(key) else DIM, "p12")
	row.add_child(title)
	var wrench: = TextureRect.new()
	wrench.texture = _sprite("side_icons_11")
	wrench.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wrench.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wrench.position = Vector2(W - 24 - 58, 1)
	wrench.size = Vector2(24, 24)
	wrench.modulate = Color(1, 1, 1, 0.55)
	wrench.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(wrench)
	var box: = _box_icon(_on(key))
	box.position = Vector2(W - 24 - 26, 5)
	box.gui_input.connect( func(ev):
		if _left(ev):
			_put(key, not _on(key))
			box.texture = _tick(_on(key))
			title.label_settings.font_color = TEXT if _on(key) else DIM
			box.accept_event())
	row.add_child(box)
	row.mouse_entered.connect( func():
		row.color = HOVER
		mark.visible = true
		wrench.modulate = WHITE)
	row.mouse_exited.connect( func():
		row.color = DARK
		mark.visible = false
		wrench.modulate = Color(1, 1, 1, 0.55))
	row.gui_input.connect( func(ev):
		if _left(ev):
			show_page.call_deferred(key))
	return row


func _check_row(r: Array) -> Control:
	var key: String = r[1]
	var row: = _setting_row(r, 24.0)
	var box: = _box_icon(bool(_val(key, false)))
	box.position = Vector2(6, 3)
	box.gui_input.connect( func(ev):
		if _left(ev):
			_put(key, not bool(_val(key, false)))
			box.texture = _tick(bool(_val(key, false))))
	row.get_child(1).add_child(box)
	return row


func _choice_row(r: Array) -> Control:
	var key: String = r[1]
	var choices: Array = r[4]
	var widest: = 0.0
	for c in choices:
		var probe: = Win.label(str(c), Rect2(), WHITE, "p12", 16)
		widest = maxf(widest, probe.get_minimum_size().x)
		probe.free()
	var box_w: = ceilf(widest) + 22.0
	var row: = _setting_row(r, box_w + 2.0)
	var pick: = ColorRect.new()
	pick.color = DARK
	pick.position = Vector2(2, 1)
	pick.size = Vector2(box_w, 20)
	pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var shown: = _label(_choice_name(choices, key), Rect2(4, 0, box_w - 16, 20), WHITE, "p12")
	pick.add_child(shown)
	pick.add_child(_label("v", Rect2(box_w - 12, 0, 10, 20), DIM, "p11"))
	pick.gui_input.connect( func(ev):
		if _left(ev) and main != null and main.items_ui != null:
			var opts: = []
			for i in choices.size():
				var idx: int = i
				opts.append([str(choices[i]), "", func():
					_put(key, idx)
					shown.text = _choice_name(choices, key)])
			main.items_ui._open_menu(opts))
	row.get_child(1).add_child(pick)
	return row


func _text_row(r: Array) -> Control:
	var key: String = r[1]
	var box: = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(_setting_row(r, 0.0))
	var edit: = TextEdit.new()
	edit.text = str(_val(key, ""))
	edit.custom_minimum_size = Vector2(W - 24, 22)
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	edit.scroll_fit_content_height = true
	edit.add_theme_font_override("font", UiFont.get_font("p12"))
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", WHITE)
	for state in [["normal", LINE], ["focus", ACCENT]]:
		var sb: StyleBoxFlat = BankStyle.box(DARK, state[1], 0).duplicate()
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		edit.add_theme_stylebox_override(state[0], sb)
	edit.tooltip_text = r[3]
	edit.text_changed.connect( func():
		if "\n" in edit.text:
			var at: = edit.get_caret_column()
			edit.text = edit.text.replace("\n", "")
			edit.set_caret_column(maxi(at - 1, 0))
			edit.release_focus()
		_put(key, edit.text))
	box.add_child(edit)
	return box



func _style_bar(bar: VScrollBar) -> void :
	bar.custom_minimum_size.x = 6
	bar.add_theme_stylebox_override("scroll", BankStyle.box(DARK, DARK, 0))
	bar.add_theme_stylebox_override("grabber", BankStyle.box(LINE, LINE, 0))
	bar.add_theme_stylebox_override("grabber_highlight", BankStyle.box(DIM, DIM, 0))
	bar.add_theme_stylebox_override("grabber_pressed", BankStyle.box(DIM, DIM, 0))





func _items_row(r: Array) -> Control:
	if r[1] != "al_items" and not _picker_only:


		var picker = get_script().new()
		picker._picker_only = true
		picker.main = main
		add_child(picker)
		_pickers.append(picker)
		var control: Control = picker._items_row(r)
		picker._scroll = _scroll
		return control
	var w: = W - 24
	_il = {"key": r[1]}
	var box: = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var head: = Control.new()
	head.custom_minimum_size = Vector2(w, 20)
	head.tooltip_text = r[3]
	head.add_child(_label(r[2], Rect2(0, 0, w - 50, 20), TEXT, "p12"))
	var count: = _label("", Rect2(w - 46, 0, 46, 20), DIM, "p12")
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(count)
	box.add_child(head)
	var switch: = HBoxContainer.new()
	switch.add_theme_constant_override("separation", 2)
	box.add_child(switch)
	var search: = HBoxContainer.new()
	search.add_theme_constant_override("separation", 4)
	box.add_child(search)
	var edit: = LineEdit.new()
	edit.custom_minimum_size = Vector2(w - 24, 24)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.placeholder_text = "Search for a monster..." if _loot_mode == "monsters" else "Search for an item..."
	edit.max_length = 40
	edit.clear_button_enabled = true
	var cross: = _sprite("close_buttons_0")
	if cross != null:
		var img: = cross.get_image()
		img.resize(16, 16, Image.INTERPOLATE_NEAREST)
		edit.add_theme_icon_override("clear", ImageTexture.create_from_image(img))
	edit.add_theme_font_override("font", UiFont.get_font("p12"))
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", WHITE)
	edit.add_theme_color_override("font_placeholder_color", DIM)
	for state in [["normal", LINE], ["focus", ACCENT]]:
		var sb: StyleBoxFlat = BankStyle.box(DARK, state[1], 0).duplicate()
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		edit.add_theme_stylebox_override(state[0], sb)
	var glass: = TextureRect.new()
	var gp: = preload("res://asset_path.gd").of("res://assets/ui/bank/bankbuttons_2.png")
	glass.texture = ImageTexture.create_from_image(Image.load_from_file(gp)) if FileAccess.file_exists(gp) else null
	glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glass.custom_minimum_size = Vector2(20, 24)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	search.add_child(glass)
	edit.text_changed.connect( func(_t):
		if _loot_mode == "monsters":
			_monster_search()
		else:
			_items_refresh())
	edit.text_submitted.connect( func(_t):
		if _loot_mode == "monsters":
			if not _il.get("monsters", []).is_empty():
				_send("loottable %d" % int(_il["monsters"][0][0]))
			return
		if "*" in edit.text and edit.text.replace("*", "").strip_edges().length() >= 2:
			_item_add(edit.text.strip_edges().replace(",", ""))
			edit.text = ""
			_items_refresh(true)
			return
		var first: = _item_matches(edit.text)
		if not first.is_empty():
			_item_add(_names[first[0]][1]))
	search.add_child(edit)
	var pick: = ScrollContainer.new()
	pick.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pick.custom_minimum_size = Vector2(w, 0)
	_style_bar(pick.get_v_scroll_bar())
	box.add_child(pick)
	var found: = VBoxContainer.new()
	found.add_theme_constant_override("separation", 0)
	pick.add_child(found)
	pick.get_v_scroll_bar().value_changed.connect( func(v: float):
		if v + pick.size.y >= found.size.y - 64.0:
			_item_more())
	var more: = _label("", Rect2(0, 0, w, 16), DIM, "p11")
	more.custom_minimum_size = Vector2(w, 16)
	box.add_child(more)
	var table: = VBoxContainer.new()
	table.add_theme_constant_override("separation", 2)
	table.visible = false
	box.add_child(table)
	var line: = ColorRect.new()
	line.color = LINE
	line.custom_minimum_size = Vector2(0, 1)
	box.add_child(line)
	var list: = VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	box.add_child(list)
	var hint: = _label("Your list is empty, so nothing is picked up. Type an item's name above and click it to add it. Use * as a wildcard: rune*, *rune, *rune*, then press Enter.", Rect2(0, 0, w, 0), DIM, "p12")
	if _picker_only:
		hint.text = "Type an item's name above and click a match to add it."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.clip_text = false
	hint.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	hint.custom_minimum_size = Vector2(w, 0)
	box.add_child(hint)
	var note: = _label("Click a listed item to pick up only its noted or unnoted form.", Rect2(0, 0, w, 0), DIM, "p11")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.clip_text = false
	note.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	note.custom_minimum_size = Vector2(w, 0)
	box.add_child(note)
	_il.merge({"edit": edit, "pick": pick, "hits": [], "lower": {}, "found": found, "more": more, "line": line, "list": list, "hint": hint, "note": note, "count": count, 
		"switch": switch, "table": table, "monsters": [], "asked": "", "loot": {}})
	if _picker_only:
		switch.visible = false
		var raw: = _text_row(["text", r[1], "Edit list / rules", r[3]])
		box.add_child(raw)
		_il["raw"] = raw.get_child(1)
		_il["raw"].text_changed.connect( func(): _items_refresh(true))
	else:
		_mode_switch()
	_items_refresh()
	return box



func _item_entries() -> Array:
	var out: = []
	for n in str(_val(_il["key"], "")).split(","):
		if n.strip_edges() != "":
			out.append(n.strip_edges())
	return out



func _entry(e: String) -> Array:
	var low: = e.to_lower()
	if low.ends_with(" (unnoted)"):
		return [e.left(-10), 1]
	if low.ends_with(" (noted)"):
		return [e.left(-8), 2]
	return [e, 3]



func _entry_forms(have: Array) -> Dictionary:
	var out: = {}
	for e in have:
		var p: = _entry(e)
		out[p[0].to_lower()] = int(out.get(p[0].to_lower(), 0)) | int(p[1])
	return out



func _set_forms(forms: Dictionary) -> void :
	var left: = {}
	for n in forms:
		left[n.to_lower()] = [n, forms[n]]
	var done: = {}
	var out: = []
	for e in _item_entries():
		var key: String = _entry(e)[0].to_lower()
		if not left.has(key) and not done.has(key):
			out.append(e)
		elif left.has(key):
			done[key] = true
			if left[key][1] > 0:
				out.append(_entry(e)[0] + ["", " (unnoted)", " (noted)", ""][left[key][1]])
			left.erase(key)
	for key in left:
		if left[key][1] > 0:
			out.append(left[key][0] + ["", " (unnoted)", " (noted)", ""][left[key][1]])
	_put(_il["key"], ", ".join(out))
	_items_refresh(true)



func _item_matches(query: String) -> Array:
	var q: = query.strip_edges().to_lower()
	if q.length() < 2 or "*" in q:
		return []
	var out: = []
	for n in _names:
		if q in n:
			out.append(n)
	out.sort_custom( func(a, b):
		var sa: bool = a.begins_with(q)
		return sa if sa != b.begins_with(q) else a < b)
	return out


func _item_add(name: String) -> void :
	if _picker_only:
		var entries: = _item_entries()
		if not entries.any( func(e): return e.to_lower() == name.to_lower()):
			entries.append(name)
			_put(_il["key"], ", ".join(entries))
			_items_refresh(true)
		return
	if int(_entry_forms(_item_entries()).get(name.to_lower(), 0)) != 3:
		_set_forms({name: 3})



func _item_form(entry: String) -> void :
	if _picker_only:
		return
	var p: = _entry(entry)
	if _notes.has(p[0].to_lower()):
		_set_forms({p[0]: {3: 2, 2: 1, 1: 3}[p[1]]})


func _item_remove(name: String) -> void :
	_put(_il["key"], ", ".join(_item_entries().filter( func(e): return e != name)))
	_items_refresh(true)



func _items_refresh(keep: = false) -> void :
	if _il.is_empty() or not is_instance_valid(_il["list"]):
		return
	if _il.has("raw"):
		var raw: TextEdit = _il["raw"]
		var saved: = str(_val(_il["key"], ""))
		if raw.text != saved:
			raw.set_block_signals(true)
			raw.text = saved
			raw.set_block_signals(false)
	var shown: int = _il["found"].get_child_count() if keep else 0
	var at: int = _il["pick"].scroll_vertical if keep else 0
	var outer: int = _scroll.scroll_vertical if keep and _scroll != null else 0
	if _names.is_empty() and main != null and main.items_ui != null:
		for id in main.items_ui.meta:
			var m: Dictionary = main.items_ui.meta[id]
			var n: = str(m.get("n", ""))
			if m.has("c"):
				_notes[n.to_lower()] = int(id)
			elif n != "" and n.to_lower() != "null" and not _names.has(n.to_lower()):
				_names[n.to_lower()] = [int(id), n]
	var have: = _item_entries()
	var lower: = _entry_forms(have)
	for c in _il["list"].get_children():
		_il["list"].remove_child(c)
		c.queue_free()
	_il["lower"] = lower
	if _loot_mode == "monsters":
		if keep and _scroll != null:
			_items_scroll_back.call_deferred(_il["pick"].scroll_vertical, outer)
		_items_list(have)
		return
	for c in _il["found"].get_children():
		_il["found"].remove_child(c)
		c.queue_free()
	var hits: = _item_matches(_il["edit"].text)
	_il["hits"] = hits
	_il["lower"] = lower
	_il["pick"].custom_minimum_size.y = mini(hits.size(), 6) * 32
	_il["pick"].scroll_vertical = 0
	_item_more()
	while _il["found"].get_child_count() < mini(shown, hits.size()):
		_item_more()
	if keep:
		_items_scroll_back.call_deferred(at, outer)
	_il["more"].text = "%d matches: scroll for more" % hits.size() if hits.size() > 6 else ""
	_il["more"].visible = hits.size() > 6
	if "*" in _il["edit"].text:
		_il["more"].text = "Press Enter to add this * rule."
		_il["more"].visible = true
	elif _il["edit"].text.strip_edges().length() >= 2 and hits.is_empty():
		_il["more"].text = "No items match your search."
		_il["more"].visible = true
	_il["line"].visible = not hits.is_empty()
	_items_list(have)



func _items_list(have: Array) -> void :
	for e in have:
		var key: String = _entry(e)[0].to_lower()
		var id: = int(e) if e.is_valid_int() else (int(_names[key][0]) if _names.has(key) else 0)
		if _entry(e)[1] == 2:
			id = int(_notes.get(key, id))
		_il["list"].add_child(_item_line(id, main.items_ui.item_name(id) if e.is_valid_int() and main != null and main.items_ui != null else e, "listed", e))
	_il["hint"].visible = have.is_empty()
	_il["note"].visible = not _picker_only and have.any( func(e): return _notes.has(_entry(e)[0].to_lower()))
	_il["count"].text = str(have.size()) if not have.is_empty() else ""



func _mode_switch() -> void :
	var switch: HBoxContainer = _il["switch"]
	for c in switch.get_children():
		switch.remove_child(c)
		c.queue_free()
	var half: = (W - 24 - 2) / 2.0
	for m in [["items", "Items", "Search items by name."], ["monsters", "Monsters", "Pick a monster, then tick what to pick up from everything it can drop."]]:
		var on: bool = _loot_mode == m[0]
		var b: = ColorRect.new()
		b.color = HOVER if on else DARK
		b.custom_minimum_size = Vector2(half, 22)
		b.tooltip_text = m[2]
		if not on:
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var l: = _label(m[1], Rect2(0, 1, half, 20), WHITE if on else DIM, "p12")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(l)
		if on:
			var u: = ColorRect.new()
			u.color = ACCENT
			u.position = Vector2(0, 20)
			u.size = Vector2(half, 2)
			u.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(u)
		var mode: String = m[0]
		b.gui_input.connect( func(ev):
			if _left(ev) and _loot_mode != mode:
				_set_loot_mode.call_deferred(mode))
		switch.add_child(b)


func _set_loot_mode(mode: String) -> void :
	if _il.is_empty() or not is_instance_valid(_il["edit"]):
		return
	_loot_mode = mode
	_il["edit"].text = ""
	_il["edit"].placeholder_text = "Search for a monster..." if mode == "monsters" else "Search for an item..."
	_il["monsters"] = []
	_il["asked"] = ""
	_il["loot"] = {}
	_il["table"].visible = false
	_il["pick"].visible = true
	for c in _il["found"].get_children():
		_il["found"].remove_child(c)
		c.queue_free()
	_il["pick"].custom_minimum_size.y = 0
	_il["more"].visible = false
	_il["line"].visible = false
	_mode_switch()
	_items_refresh()



func _monster_search() -> void :
	var q: String = _il["edit"].text.strip_edges().to_lower()
	_il["table"].visible = false
	_il["pick"].visible = true
	_il["asked"] = q if q.length() >= 2 else ""
	if q.length() < 2:
		_show_monsters([])
		return
	_send("lootsearch " + q)



func on_lootsearch(msg: Dictionary) -> void :
	if _il.is_empty() or not is_instance_valid(_il["found"]) or _loot_mode != "monsters" or str(msg.get("q", "")) != _il["asked"]:
		return
	_show_monsters(msg.get("m", []))


func _show_monsters(list: Array) -> void :
	_il["monsters"] = list
	var found: VBoxContainer = _il["found"]
	for c in found.get_children():
		found.remove_child(c)
		c.queue_free()
	var tall: = 0.0
	for m in list:
		var row: = _monster_line(int(m[0]), str(m[1]), int(m[2]), str(m[3]) if m.size() > 3 else "", W - 32)
		found.add_child(row)
		if found.get_child_count() <= 6:
			tall += row.custom_minimum_size.y
	_il["pick"].custom_minimum_size.y = tall
	_il["pick"].scroll_vertical = 0
	var more: = ""
	if list.size() > 6:
		more = "%d monsters: scroll for more" % list.size()
	elif _il["asked"] != "" and list.is_empty():
		more = "No monsters match your search."
	_il["more"].text = more
	_il["more"].visible = more != ""
	_il["line"].visible = not list.is_empty()



func _flat_row(width: float, left: = 8.0) -> PanelContainer:
	var row: = PanelContainer.new()
	row.custom_minimum_size = Vector2(width, 26)
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb: = StyleBoxFlat.new()
	sb.bg_color = DARK
	sb.border_color = ACCENT
	sb.content_margin_left = left
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	row.add_theme_stylebox_override("panel", sb)
	row.mouse_entered.connect( func():
		sb.bg_color = HOVER
		sb.border_width_left = 2)
	row.mouse_exited.connect( func():
		sb.bg_color = DARK
		sb.border_width_left = 0)
	return row



func _cell(text: String, colour: Color, font: String, width: = 0.0) -> Label:
	var l: = Win.label(text, Rect2(), colour, font, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	if width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(width, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l




func _monster_line(type: int, name: String, lv: int, at: String, width: float) -> Control:
	var row: = _flat_row(width)
	row.tooltip_text = name if at == "" else "%s, %s" % [name, at]
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if at == "":
		row.add_child(h)
	else:
		row.custom_minimum_size.y = 36
		var words: = VBoxContainer.new()
		words.add_theme_constant_override("separation", -2)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(h)
		words.add_child(_cell(at, DIM, "p11", width - 12.0))
		row.add_child(words)
	var level: = _cell("(level-%d)" % lv if lv > 0 else "", Color("ffff00"), "p12")
	var room: = width - 12.0 - (level.get_minimum_size().x + 4.0 if lv > 0 else 0.0)
	h.add_child(_cell(name, TEXT, "p12", room))
	if lv > 0:
		h.add_child(level)
	else:
		level.free()
	row.gui_input.connect( func(ev):
		if _left(ev):
			_send("loottable %d" % type))
	return row



func on_loottable(msg: Dictionary) -> void :
	if _il.is_empty() or not is_instance_valid(_il["table"]) or _loot_mode != "monsters":
		return
	_il["loot"] = msg
	_il["pick"].visible = false
	_il["more"].visible = false
	_il["line"].visible = true
	_loot_table()
	_il["table"].visible = true



func _loot_table() -> void :
	var table: VBoxContainer = _il["table"]
	for c in table.get_children():
		table.remove_child(c)
		c.queue_free()
	var msg: Dictionary = _il["loot"]
	var w: = W - 24
	var head: = HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	var back: = _cell("<", ACCENT, "b12")
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back.tooltip_text = "Back to the monsters"
	back.gui_input.connect( func(ev):
		if _left(ev):
			_close_table.call_deferred())
	head.add_child(back)
	var lv: = int(msg.get("lv", 0))
	var level: = _cell("(level-%d)" % lv if lv > 0 else "", Color("ffff00"), "p12")
	head.add_child(_cell(str(msg.get("name", "")), WHITE, "b12", w - 16 - level.get_minimum_size().x - 8))
	head.add_child(level)
	table.add_child(head)
	if str(msg.get("at", "")) != "":
		table.add_child(_cell(str(msg["at"]), DIM, "p11", w))
	var tools: = HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	var rows: Array = msg.get("rows", []).map( func(r): return _loot_form(r))
	for t in [["Tick all", true], ["Untick all", false]]:
		var b: = ColorRect.new()
		b.color = DARK
		b.custom_minimum_size = Vector2(70, 20)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var l: = _label(t[0], Rect2(0, 0, 70, 20), ACCENT, "p11")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(l)
		var on: bool = t[1]
		b.mouse_entered.connect( func(): b.color = HOVER)
		b.mouse_exited.connect( func(): b.color = DARK)
		b.gui_input.connect( func(ev):
			if _left(ev):
				_loot_set.call_deferred(rows, on))
		tools.add_child(b)
	var ticked: = _cell("", DIM, "p11")
	ticked.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ticked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(ticked)
	table.add_child(tools)
	var list: = VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	_il["lootrows"] = []
	_il["ticked"] = ticked
	for r in msg.get("rows", []):
		list.add_child(_loot_line(r))
	if rows.is_empty():
		var none: = _cell("This monster drops nothing to pick up.", DIM, "p12", w)
		list.add_child(none)
	table.add_child(list)
	_loot_marks()


func _close_table() -> void :
	if _il.is_empty() or not is_instance_valid(_il["table"]):
		return
	_il["loot"] = {}
	_il["table"].visible = false
	_il["pick"].visible = true
	_show_monsters(_il["monsters"])




func _loot_line(r: Array) -> Control:
	var form: = _loot_form(r)
	var name: String = form[0] + (" (noted)" if form[1] == 2 else "")
	var row: = _flat_row(W - 24, 4)
	row.tooltip_text = name
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)
	var tick: = TextureRect.new()
	tick.custom_minimum_size = Vector2(16, 16)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(tick)
	var icon: = TextureRect.new()
	icon.texture = main.items_ui.icon_for(int(r[0]), 1) if main != null and main.items_ui != null else null
	icon.custom_minimum_size = Vector2(36, 32)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icon)
	var words: = VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var room: = W - 24 - 4 - 4 - 16 - 4 - 36 - 4
	var nm: = _cell(name, TEXT, "p12", room)
	words.add_child(nm)
	var p: = float(r[2])
	var sub: = []
	if int(r[3]) != 1 or int(r[4]) != 1:
		sub.append("x%d" % int(r[3]) if int(r[3]) == int(r[4]) else "x%d-%d" % [int(r[3]), int(r[4])])
	sub.append(_odds(p))
	if str(r[5]) != "":
		sub.append(str(r[5]))
	words.add_child(_cell("  ".join(sub), Color(0, 1, 0) if p >= 0.9995 else DIM, "p11", room))
	h.add_child(words)
	_il["lootrows"].append([form, tick, nm])
	row.gui_input.connect( func(ev):
		if _left(ev):
			_loot_set.call_deferred([form], not _loot_on(form)))
	return row




func _loot_form(r: Array) -> Array:
	var name: = str(r[1])
	if _is_note(int(r[0])):
		return [name, 2]
	return [name, 1 if _il["loot"].get("rows", []).any( func(o): return str(o[1]) == name and _is_note(int(o[0]))) else 3]


func _is_note(id: int) -> bool:
	return main != null and main.items_ui != null and main.items_ui.meta.get(id, {}).has("c")


func _loot_on(form: Array) -> bool:
	return (int(_il.get("lower", {}).get(form[0].to_lower(), 0)) & (2 if form[1] == 2 else 1)) != 0



func _loot_set(rows: Array, on: bool) -> void :
	if _il.is_empty():
		return
	var now: = _entry_forms(_item_entries())
	var forms: = {}
	for f in rows:
		if _loot_on(f) != on:
			var was: = int(forms.get(f[0], now.get(f[0].to_lower(), 0)))
			forms[f[0]] = was | int(f[1]) if on else was & ~ int(f[1])
	_set_forms(forms)
	_loot_marks()



func _loot_marks() -> void :
	var n: = 0
	for lr in _il.get("lootrows", []):
		if not is_instance_valid(lr[1]):
			continue
		var on: = _loot_on(lr[0])
		n += 1 if on else 0
		lr[1].texture = _tick(on)
		lr[2].label_settings.font_color = WHITE if on else TEXT
	if _il.has("ticked") and is_instance_valid(_il["ticked"]):
		_il["ticked"].text = "%d ticked" % n



func _odds(p: float) -> String:
	if p >= 0.9995:
		return "Always"
	var d: = 1.0 / maxf(p, 1e-09)
	if d < 10.0:
		return "1/" + ("%.1f" % d).trim_suffix("0").trim_suffix(".")
	var s: = str(roundi(d))
	var out: = ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return "1/" + s + out


func _send(line: String) -> void :
	_wire_net()
	var net = main.get("net") if main != null else null
	if net != null:
		net.send_line(line)



func _items_scroll_back(at: int, outer: int) -> void :
	await get_tree().process_frame
	if _il.is_empty() or not is_instance_valid(_il["pick"]):
		return
	_il["pick"].scroll_vertical = at
	if _scroll != null:
		_scroll.scroll_vertical = outer



func _item_more() -> void :
	if _loot_mode != "items":
		return
	var found: VBoxContainer = _il["found"]
	var hits: Array = _il["hits"]
	for n in hits.slice(found.get_child_count(), found.get_child_count() + 40):
		found.add_child(_item_line(_names[n][0], _names[n][1], "on list" if n in _il["lower"] else "add", "", W - 32))



func _item_line(id: int, name: String, kind: String, entry: = "", width: = 0.0) -> Control:
	var w: = width if width > 0.0 else W - 24.0
	var row: = ColorRect.new()
	row.color = DARK
	row.custom_minimum_size = Vector2(w, 32)
	row.tooltip_text = name
	var dim: = kind == "on list"
	if kind != "on list":
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var mark: = ColorRect.new()
	mark.color = ACCENT
	mark.size = Vector2(2, 32)
	mark.visible = false
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var icon: = TextureRect.new()
	icon.texture = main.items_ui.icon_for(id, 1) if id > 0 and main != null and main.items_ui != null else null
	icon.position = Vector2(4, 0)
	icon.size = Vector2(36, 32)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dim:
		icon.modulate = Color(1, 1, 1, 0.45)
	row.add_child(icon)
	var room: = 22.0 if dim else 0.0
	var nm: = _label(name, Rect2(44, 0, w - 48 - room, 32), DIM if dim else TEXT, "p12")
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	nm.clip_text = false
	nm.label_settings.line_spacing = -4.0
	row.add_child(nm)
	if dim:
		var tick: = TextureRect.new()
		tick.texture = _tick(true)
		tick.position = Vector2(w - 20, 8)
		tick.size = Vector2(16, 16)
		tick.modulate = Color(1, 1, 1, 0.6)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tick)
		row.tooltip_text = name + " is on your list."
	var x: = TextureRect.new()
	if kind == "listed":
		x.texture = _sprite("close_buttons_0")
		x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		x.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		x.position = Vector2(w - 22, 8)
		x.size = Vector2(16, 16)
		x.visible = false
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(x)
	row.mouse_entered.connect( func():
		if dim:
			return
		row.color = HOVER
		mark.visible = true
		nm.label_settings.font_color = WHITE
		if kind == "listed":
			x.visible = true
			nm.size.x = w - 48 - 24)
	row.mouse_exited.connect( func():
		row.color = DARK
		mark.visible = false
		nm.label_settings.font_color = DIM if dim else TEXT
		x.visible = false
		nm.size.x = w - 48 - room)
	row.gui_input.connect( func(ev):
		if not _left(ev):
			return
		if kind == "add":
			_item_add.call_deferred(name)
		elif kind == "listed" and ev.position.x >= w - 26:
			_item_remove.call_deferred(entry)
		elif kind == "listed":
			_item_form.call_deferred(entry))
	if not _picker_only and kind == "listed" and _notes.has(_entry(entry)[0].to_lower()):
		row.tooltip_text = name + ["", "\nOnly the item itself, not its notes.", "\nOnly its notes.", "\nNoted and unnoted."][_entry(entry)[1]] + " Click to change."
	return row



func _colour_row(r: Array) -> Control:
	var key: String = r[1]
	var row: = _setting_row(r, 24.0)
	var edge: = ColorRect.new()
	edge.color = LINE
	edge.position = Vector2(4, 2)
	edge.size = Vector2(18, 18)
	edge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var swatch: = ColorRect.new()
	swatch.position = Vector2(1, 1)
	swatch.size = Vector2(16, 16)
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shown: = func(): swatch.color = Color.from_string(str(_val(key, "#ffffff")), WHITE)
	shown.call()
	if swatch.color.a < 1.0:
		swatch.color.a = maxf(swatch.color.a, 0.6)
	edge.add_child(swatch)
	edge.gui_input.connect( func(ev):
		if _left(ev) and main != null and main.items_ui != null:
			var opts: = []
			var alpha: = Color.from_string(str(_val(key, "#ffffff")), WHITE).a
			for c in Mods.COLOURS:
				var col: = Color.from_string(c[1], WHITE)
				col.a = alpha
				opts.append([str(c[0]), "", func():
					_put(key, "#" + col.to_html(alpha < 1.0))
					shown.call()
					swatch.color.a = maxf(swatch.color.a, 0.6)])
			main.items_ui._open_menu(opts))
	row.get_child(1).add_child(edge)
	return row



func _num_row(r: Array) -> Control:
	var key: String = r[1]
	var row: = _setting_row(r, 54.0)
	var edit: = LineEdit.new()
	edit.text = str(int(_val(key, 0)))
	edit.position = Vector2(2, 0)
	edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	edit.max_length = 4
	edit.add_theme_constant_override("minimum_character_width", 0)
	edit.add_theme_font_override("font", UiFont.get_font("p12"))
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", WHITE)
	for state in [["normal", LINE], ["focus", ACCENT]]:
		var sb: StyleBoxFlat = BankStyle.box(DARK, state[1], 0).duplicate()
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		edit.add_theme_stylebox_override(state[0], sb)
	edit.text_changed.connect( func(t: String):
		if t.is_valid_int():
			_put(key, int(t)))
	row.get_child(1).add_child(edit)
	edit.size = Vector2(50, 22)
	edit.set_deferred("size", Vector2(50, 22))
	return row




func _setting_row(r: Array, room: float) -> Control:
	var row: = HBoxContainer.new()
	row.custom_minimum_size = Vector2(W - 24, 22)
	row.add_theme_constant_override("separation", 4)
	row.tooltip_text = r[3]
	var l: = _label(r[2], Rect2(0, 0, W - 24 - room - 4, 20), TEXT, "p12")
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(W - 24 - room - 4, 20)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.tooltip_text = r[3]
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(l)
	var slot: = Control.new()
	slot.custom_minimum_size = Vector2(room, 22)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slot)
	return row




func _clear() -> void :
	for picker in _pickers:
		picker.queue_free()
	_pickers.clear()
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()


func _choice_name(choices: Array, key: String) -> String:
	return str(choices[clampi(int(_val(key, 0)), 0, choices.size() - 1)])


func _side():
	return main.side if main != null else null


func _on(key: String) -> bool:
	return Mods.on(_side(), key)


func _val(key: String, fallback: Variant) -> Variant:
	var s = _side()
	return s.settings.get(key, Mods.defaults().get(key, fallback)) if s != null else Mods.defaults().get(key, fallback)



func _put(key: String, value: Variant) -> void :
	if key in ["mod_auto_loot", "al_items"] and Mods.auto_loot_blocked(main):
		return
	var s = _side()
	if s == null:
		return
	s.settings[key] = value
	s._refresh(key)
	s._save_settings()
	s.setting_changed.emit(key, value)


func _left(ev: InputEvent) -> bool:
	return ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT


func _label(text: String, rect: Rect2, colour: Color, font: String) -> Label:
	var l: = Win.label(text, rect, colour, font, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.size = rect.size
	l.set_deferred("size", rect.size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _box_icon(on: bool) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = _tick(on)
	t.size = Vector2(16, 16)
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return t


func _tick(on: bool) -> Texture2D:
	return _sprite("checkbox_2" if on else "checkbox_0")


func _sprite(n: String) -> Texture2D:
	if not _tex.has(n):
		var p: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % n)
		_tex[n] = ImageTexture.create_from_image(Image.load_from_file(p)) if FileAccess.file_exists(p) else null
	return _tex[n]

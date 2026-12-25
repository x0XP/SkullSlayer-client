extends Control













signal command(line: String)
signal closed

const Remember: = preload("res://remember.gd")
const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const S: = preload("res://bank_style.gd")
const Classic: = preload("res://osrs_window.gd")
const ConceptSkin: = preload("res://concept_skin.gd")
const COLS: = 12
const ROWS: = 8
const CELL: = Vector2(54, 38)
const WELL: = Rect2(50, 78, COLS * 54 + 18, ROWS * 38)
const SIZE: = Vector2(WELL.position.x + WELL.size.x + 12, WELL.position.y + WELL.size.y + 50)
const TAB_SIZE: = Vector2(37, 38)
const TAB_Y: = 36.0
const MAX_TABS: = 9
const FOOT_Y: = WELL.position.y + WELL.size.y + 8
const FOOT_H: = 32.0
const QTY: = [["1", 1], ["5", 5], ["10", 10], ["X", -1], ["All", 0]]
const MENU_OUT: = 200
const MENU_NEW: = 210

var items_ui: Control
var side: Node
var root: Control
var frame: Control
var scroll: ScrollContainer
var grid: Control
var bar: Control
var tab_row: Control
var qty_buttons: Array = []
var item_btn: Control
var note_btn: Control
var swap_btn: Control
var insert_btn: Control
var bank_items: Array = []
var tabs: Array = []
var cur_tab: = 0
var placeholders: = false
var cap: = 800
var qty_mode: int = Remember.value("bank_qty", 4)
var x_amount: int = Remember.value("bank_x", 0)
var note_mode: = false
var rearrange: String = Remember.value("bank_rearrange", "swap")
var confirm: = Callable()
var _prompt: Control
var _open_at: = Vector2.ZERO
var _menu_slot: = 0
var _menu_id: = 0
var _tab_menu_tab: = 0
var _ph_btn: Control
var _reference: Texture2D
var _card_reference: Texture2D
var _button_reference: Texture2D
var cargo_mode: = false
var _heading: Label
var _view: = ""
var _title: = "Bank of Skull Slayer"
var _worn_button: Control
var search: LineEdit
var _no_results: Label
var _setup_name: = ""
var _setup_entries: Array = []
var _setup_preset: = true
var _cell_at: Array = []
var setup_extra: = Callable()
var setup_has_extra: = Callable()





class Frame extends Control:
	const S: = preload("res://bank_style.gd")
	var ui
	var used: = 0
	var capacity: = 0

	func _draw() -> void :
		var small: Font = preload("res://ui_font.gd").get_font("p11")
		S.text(self, small, Vector2(18, 16), str(used), 12, Color.YELLOW)
		draw_rect(Rect2(17, 18, 30, 1), Color("b8a17a"))
		S.text(self, small, Vector2(18, 29), str(capacity), 12, Color("ff981f"))




class Btn extends Control:
	const S: = preload("res://bank_style.gd")
	signal pressed
	signal secondary
	var ui
	var kind: = "text"
	var label: = ""
	var selected: = false
	var icon: Texture2D
	var hot: = false
	var drop_hot: = false
	var can_cb: = Callable()
	var drop_cb: = Callable()

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed and Rect2(Vector2.ZERO, size).has_point(ev.position):
				pressed.emit()
			elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
				secondary.emit()

	func _notification(what: int) -> void :
		if what == NOTIFICATION_MOUSE_ENTER:
			hot = true
			queue_redraw()
		elif what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
			hot = false
			drop_hot = false
			queue_redraw()

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		var ok: = can_cb.is_valid() and bool(can_cb.call(data))
		if ok != drop_hot:
			drop_hot = ok
			queue_redraw()
		return ok

	func _drop_data(_at: Vector2, data: Variant) -> void :
		drop_hot = false
		queue_redraw()
		if drop_cb.is_valid():
			drop_cb.call(data)

	func _draw() -> void :
		var f: Font = ui.font()
		var top: = 0.0
		var rect: = Rect2(0, top, size.x, size.y - top)
		ui.draw_skin(self, rect, "button", selected)
		if hot or drop_hot:
			draw_rect(rect.grow(-2), Color(1, 1, 1, 0.08))
		if drop_hot:
			draw_rect(rect.grow(-1), S.DROP, false)
		var ink: = Color("e54b23") if kind == "close" else Color("ff981f")
		var centre: = rect.get_center()
		match kind:
			"all": S.infinity(self, centre, ink)
			"add": S.plus(self, centre, ink)
			"tab", "icon":
				if icon != null:
					draw_texture(icon, (centre - icon.get_size() / 2.0).floor())
			"swap": S.swap_icon(self, centre, ink)
			"insert": S.insert_icon(self, centre, ink)
			"close": S.cross(self, centre, ink)
			_:
				S.text(self, f, Vector2(0, centre.y + 5), label, 16, ink, size.x, HORIZONTAL_ALIGNMENT_CENTER)



class ItemTooltip extends VBoxContainer:
	var items: Control
	var item_id: = 0
	var count: = 1
	var stat_rows: Array = []
	var last_lines: Array = []

	func _process(_delta: float) -> void :
		if not is_instance_valid(items) or items.item_stats == null:
			return
		var lines: Array = items.item_stats.lines(item_id, false, items.worn_items)
		if items.prices != null:
			lines = lines + items.prices.tooltip_lines(item_id, count, false)
		if lines == last_lines:
			return
		last_lines = lines
		while stat_rows.size() < lines.size():
			var row: = preload("res://skin_tooltip.gd").tip("", Color.TRANSPARENT)
			add_child(row)
			stat_rows.append(row)
		for i in stat_rows.size():
			var row: Label = stat_rows[i]
			row.visible = i < lines.size()
			if row.visible:
				row.text = str(lines[i][0])
				row.add_theme_color_override("font_color", lines[i][1])
		reset_size()



class Cell extends Control:
	const S: = preload("res://bank_style.gd")
	var ui
	var slot: = 0
	var id: = 0
	var count: = 0
	var icon: Texture2D
	var count_text: = ""
	var count_col: = Color.YELLOW
	var hot: = false
	var drop_hot: = false
	var dragged: = false

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					dragged = false
					preload("res://anti_drag.gd").press()
				elif not dragged and not preload("res://anti_drag.gd").release_is_drag(true) and Rect2(Vector2.ZERO, size).has_point(ev.position):
					ui.cell_click(self)
			elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
				ui.cell_menu(self)

	func _notification(what: int) -> void :
		if what == NOTIFICATION_MOUSE_ENTER:
			hot = true
			queue_redraw()
		elif what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
			hot = false
			drop_hot = false
			queue_redraw()

	func _make_custom_tooltip(for_text: String) -> Object:
		var c: Color = ui.items_ui.name_colour(id, Color(0, 0, 0, 0)) if ui != null and ui.items_ui != null else Color(0, 0, 0, 0)
		var tip: = ItemTooltip.new()
		tip.items = ui.items_ui if ui != null else null
		tip.item_id = id
		tip.count = maxi(1, count)
		tip.add_child(preload("res://skin_tooltip.gd").tip(for_text, c))
		return tip

	func _get_drag_data(_at: Vector2) -> Variant:
		if slot < 0 or ui._setup_name != "":
			return null
		if preload("res://anti_drag.gd").holds(true):
			return null
		dragged = true
		var pv: = TextureRect.new()
		pv.texture = icon
		pv.modulate = Color(1, 1, 1, 0.85)
		set_drag_preview(pv)
		return {"bank_slot": slot, "id": id}

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		var ok: bool = data is Dictionary and data.has("bank_slot") and int(data["bank_slot"]) != slot and slot >= 0
		if ok != drop_hot:
			drop_hot = ok
			queue_redraw()
		return ok

	func _drop_data(_at: Vector2, data: Variant) -> void :
		drop_hot = false
		queue_redraw()
		ui.rearrange_drop(int(data["bank_slot"]), slot)

	func _draw() -> void :
		var f: Font = ui.font()
		var r: = Rect2(2, 2, size.x - 4, size.y - 4)
		if hot or drop_hot:
			draw_rect(r, Color(1, 1, 1, 0.08))
		if drop_hot:
			draw_rect(r, S.DROP, false)
		if icon != null:
			draw_texture(icon, ((size - icon.get_size()) / 2.0).floor() + Vector2(0, 3), Color(1, 1, 1, 0.3) if count == 0 else Color.WHITE)
		S.text(self, preload("res://ui_font.gd").get_font("p11"), Vector2(6, 12), count_text, 12, count_col)



class Bar extends Control:
	const S: = preload("res://bank_style.gd")
	const END: = 16.0
	var ui
	var _grab: = -1.0

	func _process(_d: float) -> void :
		if is_visible_in_tree():
			queue_redraw()

	func _range() -> float:
		return maxf(0.0, float(ui.grid.custom_minimum_size.y) - float(ui.scroll.size.y))

	func _track() -> Rect2:
		return Rect2(0, END + 2, size.x, size.y - 2 * END - 4)

	func _thumb() -> Rect2:
		var t: = _track()
		var total: = maxf(float(ui.grid.custom_minimum_size.y), 1.0)
		var len: = clampf(t.size.y * float(ui.scroll.size.y) / total, 26.0, t.size.y)
		var span: = t.size.y - len
		var y: = t.position.y + (span * float(ui.scroll.scroll_vertical) / _range() if _range() > 0.0 else 0.0)
		return Rect2(t.position.x + 2, y, t.size.x - 4, len)

	func _draw() -> void :
		var assets = preload("res://osrs_window.gd")
		draw_texture(assets.sprite("scrollbar_v2_0"), Vector2.ZERO)
		draw_texture(assets.sprite("scrollbar_v2_1"), Vector2(0, size.y - END))
		draw_rect(_track(), Color(0, 0, 0, S.glass_alpha() * 0.6) if S.glass() else Color("3d3525"))
		if _range() > 0.0:
			draw_style_box(S.box(Color("887751"), Color("b2a17c"), 0), _thumb())


	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				if ev.position.y < END:
					ui.scroll.scroll_vertical -= int(ui.CELL.y)
				elif ev.position.y > size.y - END:
					ui.scroll.scroll_vertical += int(ui.CELL.y)
				elif _thumb().has_point(ev.position):
					_grab = ev.position.y - _thumb().position.y
				else:
					ui.scroll.scroll_vertical += int(ui.scroll.size.y) * (1 if ev.position.y > _thumb().position.y else -1)
			else:
				_grab = -1.0
		elif ev is InputEventMouseMotion and _grab >= 0.0:
			var t: = _track()
			var span: = t.size.y - _thumb().size.y
			if span > 0.0:
				ui.scroll.scroll_vertical = int(clampf((ev.position.y - _grab - t.position.y) / span, 0.0, 1.0) * _range())




func font() -> Font:
	return UiFont.get_font("p12")


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	root = Control.new()
	root.scale = Vector2(US.s, US.s)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.set_meta("no_pixel_aa", true)
	root.size = SIZE
	add_child(root)
	_build()



func place(vp: Vector2) -> void :
	if root == null:
		return




	var Fit: = preload("res://window_fit.gd")
	var room: Vector2 = Fit.span(SIZE, vp, US.s)
	var s: = minf(float(US.s), minf((room.y - room.x) / SIZE.x, vp.y * 0.8 / SIZE.y))
	s = maxf(s, Fit.MIN_SCALE)
	root.scale = Vector2.ONE * s
	position.x = roundf(clampf((vp.x - SIZE.x * s) / 2.0, room.x, maxf(room.x, room.y - SIZE.x * s)))
	position.y = roundf(maxf(8.0, (vp.y - SIZE.y * s) / 2.0 - 40.0))


func is_open() -> bool:
	return visible


func opened_at() -> Vector2:
	return _open_at



func on_bank(msg: Dictionary) -> void :
	if int(msg.get("open", 1)) == 0:
		_hide()
		return
	cargo_mode = int(msg.get("cargo", 0)) == 1
	_title = str(msg.get("title", "Bank of Skull Slayer"))
	note_btn.visible = not cargo_mode
	_worn_button.visible = not cargo_mode
	if cargo_mode:
		_set_note(false)
	cap = int(msg.get("cap", cap))
	placeholders = int(msg.get("ph", 0)) == 1
	if _ph_btn != null:
		_ph_btn.tooltip_text = "Always set placeholders: " + ("On" if placeholders else "Off")
		_ph_btn.selected = placeholders
		_ph_btn.queue_redraw()
	var raw: Array = msg.get("items", [])
	bank_items.clear()
	for i in range(0, raw.size(), 3):
		bank_items.append([int(raw[i]), int(raw[i + 1]), int(raw[i + 2])])
	_show_value()
	tabs.clear()
	for t in msg.get("tabs", []):
		var ids: Array = []
		for v in t:
			ids.append(int(v))
		tabs.append(ids)
	if cur_tab > tabs.size():
		cur_tab = 0
	var fresh: = not visible
	if fresh:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		cur_tab = 0
		search.text = ""
		search.visible = false
	_refresh(fresh)
	_show_value()


func close() -> void :
	if visible:
		command.emit("bank close")
		_hide()


func _hide() -> void :
	if not visible:
		return
	visible = false
	_open_at = Vector2.ZERO
	if note_mode:
		_set_note(false)
	if items_ui != null:
		items_ui.close_menu()
	search.release_focus()
	if _prompt != null:
		_prompt.queue_free()
		_prompt = null
	closed.emit()





func draw_skin(canvas: CanvasItem, rect: Rect2, kind: String, selected: = false) -> void :
	var key: = "skin_" + kind
	var skin: Control
	if canvas.has_meta(key):
		skin = canvas.get_meta(key)
	else:
		skin = ConceptSkin.new()
		skin.texture = _reference
		skin.reference_texture = _reference
		skin.card_texture = _card_reference
		skin.button_texture = _button_reference
		skin.kind = kind
		skin.plain_buttons = true
		skin.set_meta("no_pixel_aa", true)
		skin.red_selected = canvas in qty_buttons or canvas == _ph_btn
		skin.size = rect.size
		skin.position = rect.position
		skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		skin.show_behind_parent = true
		canvas.add_child(skin)
		canvas.set_meta(key, skin)
	skin.selected = selected
	skin.queue_redraw()

func _icon_button(sprite: int, rect: Rect2, cb: Callable, tip: String) -> Control:
	var b: = _btn("icon", "", rect, cb, tip)
	b.icon = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/bank/bankbuttons_%d.png" % sprite)))
	return b

func _toggle_search() -> void :
	search.visible = not search.visible
	if search.visible:
		search.grab_focus()
	else:
		search.text = ""
		_refresh(true)

func _btn(kind: String, label: String, rect: Rect2, cb: Callable, tip: = "") -> Control:
	var b: = Btn.new()
	b.ui = self
	b.set_meta("no_pixel_aa", true)
	b.kind = kind
	b.label = label
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


func _build() -> void :
	_reference = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/slayer/selector_reference.png")))
	_card_reference = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/slayer/card_reference.png")))
	_button_reference = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/slayer/button_reference.png")))
	root.add_child(preload("res://bank_style.gd").backing(SIZE))
	var skin: = ConceptSkin.new()
	skin.texture = _reference
	skin.reference_texture = _reference
	skin.card_texture = _card_reference
	skin.button_texture = _button_reference
	skin.size = SIZE
	skin.set_meta("no_pixel_aa", true)
	skin.footer_inset = 12
	skin.header_y = 32
	skin.footer_y = FOOT_Y - 6
	skin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(skin)
	_heading = Classic.label("Bank of Skull Slayer", Rect2(78, 7, SIZE.x - 162, 24), S.YELLOW, "b12")
	_heading.set_meta("no_pixel_aa", true)
	_heading.clip_text = true
	_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	root.add_child(_heading)
	var close_button: = _btn("close", "", Rect2(SIZE.x - 34, 8, 25, 24), close, "Close bank")
	root.add_child(close_button)
	Classic.draggable(root, SIZE.x, "Bank of Skull Slayer")
	frame = Frame.new()
	frame.ui = self
	frame.size = SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)

	tab_row = Control.new()
	tab_row.position = Vector2(WELL.position.x, TAB_Y)
	tab_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tab_row)
	root.add_child(_icon_button(8, Rect2(SIZE.x - 48, TAB_Y, 36, 38), func():
		if items_ui != null: items_ui.stats_requested.emit(), "View equipment stats"))

	scroll = ScrollContainer.new()
	scroll.position = WELL.position
	scroll.size = Vector2(COLS * CELL.x, WELL.size.y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	root.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(grid)
	bar = Bar.new()
	bar.ui = self
	bar.position = Vector2(scroll.position.x + scroll.size.x + 4, scroll.position.y)
	bar.size = Vector2(16, scroll.size.y)
	root.add_child(bar)

	swap_btn = _icon_button(12, Rect2(10, FOOT_Y, 39, FOOT_H), func(): _set_rearrange("insert" if rearrange == "swap" else "swap"), "Rearrange: click to toggle Swap / Insert")
	root.add_child(swap_btn)
	insert_btn = _icon_button(11, Rect2(10, FOOT_Y - 78, 32, 32), func(): _set_rearrange("insert"), "Insert: drag an item into a position")
	root.add_child(insert_btn)
	note_btn = _icon_button(13, Rect2(51, FOOT_Y, 39, FOOT_H), func(): _set_note( not note_mode), "Withdraw as: click to toggle Item / Note")
	item_btn = note_btn
	root.add_child(note_btn)
	var x: = 92.0
	for i in QTY.size():
		var idx: = i
		var b: = _btn("text", QTY[i][0], Rect2(x, FOOT_Y, 39, FOOT_H), func(): _pick_qty(idx), "Withdraw %s at a time" % QTY[i][0])
		root.add_child(b)
		qty_buttons.append(b)
		x += 41
	root.add_child(_icon_button(2, Rect2(SIZE.x - 215, FOOT_Y, 39, FOOT_H), _toggle_search, "Search all bank tabs"))
	var ph_cb: = func(): command.emit("bank ph %d" % (0 if placeholders else 1))
	_ph_btn = _icon_button(7, Rect2(SIZE.x - 174, FOOT_Y, 39, FOOT_H), _guarded("bk_rc_ph", ph_cb), "Always set placeholders")
	_right_click_action(_ph_btn, "Always set placeholders", ph_cb)
	root.add_child(_ph_btn)
	var inv_cb: = func(): command.emit("bank depinv %d" % cur_tab)
	var worn_cb: = func(): command.emit("bank depworn %d" % cur_tab)
	var inv_btn: = _icon_button(3, Rect2(SIZE.x - 133, FOOT_Y, 39, FOOT_H), _guarded("bk_rc_inv", inv_cb), "Deposit everything you carry")
	_right_click_action(inv_btn, "Deposit inventory", inv_cb)
	root.add_child(inv_btn)
	_worn_button = _icon_button(1, Rect2(SIZE.x - 92, FOOT_Y, 39, FOOT_H), _guarded("bk_rc_worn", worn_cb), "Deposit everything you wear")
	_right_click_action(_worn_button, "Deposit worn items", worn_cb)
	root.add_child(_worn_button)
	root.add_child(_icon_button(6, Rect2(SIZE.x - 51, FOOT_Y, 39, FOOT_H), _ask_release_all, "Release every placeholder"))
	root.add_child(_icon_button(0, Rect2(10, FOOT_Y - 42, 32, 32), func(): command.emit("bank depinv %d" % cur_tab), "Deposit everything you carry"))
	search = LineEdit.new()
	search.position = Vector2(96, FOOT_Y - 34)
	search.size = Vector2(340, 24)
	search.visible = false
	search.placeholder_text = "Search your bank..."
	search.clear_button_enabled = true
	search.add_theme_icon_override("clear", Classic.sprite("close_buttons_0"))
	search.add_theme_font_override("font", font())
	search.add_theme_font_size_override("font_size", 16)
	search.add_theme_color_override("font_color", Color("ff981f"))
	search.add_theme_stylebox_override("normal", S.box(Color("302b23"), Color("181610"), 0))
	search.add_theme_stylebox_override("focus", S.box(Color("302b23"), Color("b8a17a"), 0))
	root.add_child(search)
	search.text_changed.connect( func(_text):
		_refresh(true)
		_show_value())
	_no_results = Classic.label("No items match your search.", WELL, Color("ff981f"))
	_no_results.visible = false
	root.add_child(_no_results)
	_set_qty(qty_mode)
	_set_note(note_mode)
	_set_rearrange(rearrange)



func _pick_qty(i: int) -> void :
	_set_qty(i)
	if int(QTY[i][1]) == -1:
		_ask("Enter amount:", func(_n): pass)


func _set_qty(i: int) -> void :
	qty_mode = i
	Remember.keep("bank_qty", i)
	for k in qty_buttons.size():
		(qty_buttons[k] as Control).selected = k == i
		(qty_buttons[k] as Control).queue_redraw()


func _set_note(on: bool) -> void :
	note_mode = on
	note_btn.selected = on
	note_btn.tooltip_text = "Withdraw as: %s (click to toggle)" % ("Note" if on else "Item")
	item_btn.queue_redraw()
	note_btn.queue_redraw()


func _set_rearrange(mode: String) -> void :
	rearrange = mode
	Remember.keep("bank_rearrange", mode)
	swap_btn.selected = mode == "swap"
	swap_btn.tooltip_text = "Rearrange: %s (click to toggle)" % mode.capitalize()
	insert_btn.selected = mode == "insert"
	swap_btn.queue_redraw()
	insert_btn.queue_redraw()





func _plugin() -> bool:
	return side == null or preload("res://mods.gd").on(side, "mod_bank")


func _set_on(key: String) -> bool:
	return side == null or preload("res://mods.gd").on(side, key)



func _each(id: int, k: int) -> int:
	var prices: Node = items_ui.prices if items_ui != null else null
	if prices == null:
		return 0
	if id == prices.COINS:
		return 1
	if prices.prices.has(id):
		return int(prices.prices[id][k])
	prices.want([id])
	return 0



func _value_text(ge: int, ha: int) -> String:
	if not _plugin():
		return ""
	var exact: = _set_on("bk_exact")
	var prices: Node = items_ui.prices if items_ui != null else null
	var fmt: = func(v: int) -> String: return prices.commas(v) if exact and prices != null else short_gp(v)
	var parts: Array = []
	if _set_on("bk_ge"):
		parts.append("EX: " + fmt.call(ge))
	if _set_on("bk_ha"):
		parts.append("HA: " + fmt.call(ha))
	return "" if parts.is_empty() else " (" + ", ".join(parts) + ")"



func _guarded(setting: String, cb: Callable) -> Callable:
	return func():
		if _plugin() and side != null and preload("res://mods.gd").on(side, setting):
			return
		cb.call()


func _right_click_action(b: Control, label: String, cb: Callable) -> void :
	b.secondary.connect( func():
		if items_ui != null:
			items_ui._open_menu([[label, "", cb]]))


func _visible_items() -> Array:
	var query: = search.text.strip_edges() if search != null else ""
	if not query.is_empty():
		var q: RegExMatch = preload("res://bank_query.gd").parse(query) if _plugin() else null
		if q != null:
			return bank_items.filter( func(e): return preload("res://bank_query.gd").matches(q, int(e[2]), _each(int(e[1]), 0), _each(int(e[1]), 1)))
		return bank_items.filter( func(e): return _item_name(int(e[1])).containsn(query))
	if _setup_name != "":
		return _setup_items()
	if cur_tab == 0 or cur_tab > tabs.size():
		return bank_items.filter( func(e): return _tab_of(int(e[1])) == 0)
	var ids: Array = tabs[cur_tab - 1]
	var mine: Array = bank_items.filter( func(e): return ids.has(e[1]))
	mine.sort_custom( func(a, b): return ids.find(a[1]) < ids.find(b[1]))
	return mine





func _setup_items() -> Array:
	var Setups = load("res://inventory_setups_ui.gd")
	var bases: = {}
	var find: = func(e: Dictionary):
		for b in bank_items:
			if int(b[1]) == int(e["id"]):
				return b
		if bool(e["fz"]):
			var want: String = Setups.base_name(_item_name(int(e["id"])))
			for b in bank_items:
				if not bases.has(int(b[1])):
					bases[int(b[1])] = Setups.base_name(_item_name(int(b[1])))
				if bases[int(b[1])] == want:
					return b
		return null
	var out: Array = []
	_cell_at = []
	var used: = {}
	var next: = ROWS * COLS
	for e in _setup_entries:
		var b = find.call(e)
		if not _setup_preset:
			if b != null and not used.has(int(b[0])):
				used[int(b[0])] = true
				out.append(b)
			continue
		var at = e["at"]
		var place: = int(at[1]) * COLS + int(at[0]) if at is Array else next
		if not (at is Array):
			next += 1
		out.append(b if b != null else [-1, int(e["id"]), 0])
		_cell_at.append(place)
	return out


func _tab_of(id: int) -> int:
	for i in tabs.size():
		if (tabs[i] as Array).has(id):
			return i + 1
	return 0


func _slot_of(id: int) -> int:
	for e in bank_items:
		if int(e[1]) == id:
			return int(e[0])
	return -1


func _refresh(reset_scroll: = false) -> void :
	_rebuild_tabs()
	var keep: = 0 if reset_scroll else scroll.scroll_vertical
	var shown: = {}
	for c in grid.get_children():
		shown[c.id] = true
		grid.remove_child(c)
		c.queue_free()
	_cell_at = []
	var items: = _visible_items()
	var spread: = _cell_at.size() == items.size() and not items.is_empty()
	var view: = "%d|%s" % [cur_tab, search.text]
	var arrived: = -1
	if not reset_scroll and view == _view:
		for n in items.size():
			if not shown.has(int(items[n][1])):
				arrived = n
	_view = view
	_no_results.visible = not search.text.strip_edges().is_empty() and items.is_empty()
	var rows: = int(ceil(items.size() / float(COLS)))
	if spread:
		rows = int(_cell_at.max()) / COLS + 1
	grid.custom_minimum_size = Vector2(COLS * CELL.x, maxi(rows, ROWS) * CELL.y)
	for n in items.size():
		var e: Array = items[n]
		var cell: = Cell.new()
		cell.ui = self
		cell.slot = int(e[0])
		cell.id = int(e[1])
		cell.count = int(e[2])
		var g: int = _cell_at[n] if spread else n
		cell.position = Vector2((g % COLS) * CELL.x, (g / COLS) * CELL.y)
		cell.size = CELL
		cell.icon = items_ui.icon_for(cell.id, cell.count) if items_ui != null else null
		var f: Array = items_ui.format_count(cell.count) if items_ui != null else [str(cell.count), S.YELLOW]
		cell.count_text = str(f[0]) if cell.count > 1 or (cell.count == 1 and items_ui != null and int(items_ui.meta.get(cell.id, {}).get("s", 0)) == 1) else ""
		cell.count_col = f[1]
		cell.tooltip_text = _item_name(cell.id) + (" x %d" % cell.count if cell.count > 1 else "") if cell.count > 0 else ("Not in your bank: " if cell.slot < 0 else "Placeholder: ") + _item_name(cell.id)
		grid.add_child(cell)
	scroll.scroll_vertical = keep
	if arrived >= 0:
		_reveal(int(arrived / COLS) * CELL.y)
	frame.used = bank_items.size()
	frame.capacity = cap
	frame.queue_redraw()




func _reveal(y: float) -> void :
	for i in 4:
		if scroll.get_v_scroll_bar().max_value >= grid.custom_minimum_size.y:
			break
		await get_tree().process_frame
	if y < scroll.scroll_vertical:
		scroll.scroll_vertical = int(y)
	elif y + CELL.y > scroll.scroll_vertical + scroll.size.y:
		scroll.scroll_vertical = int(y + CELL.y - scroll.size.y)


func _rebuild_tabs() -> void :
	for c in tab_row.get_children():
		tab_row.remove_child(c)
		c.queue_free()
	if cargo_mode:
		return
	var x: = 0.0
	var all: = _btn("all", "", Rect2(x, 0, TAB_SIZE.x, TAB_SIZE.y), func(): _select_tab(0), "Everything in the bank")
	all.selected = cur_tab == 0
	all.can_cb = func(d): return _data_slot(d) >= 0 and _tab_of(int(d["id"])) != 0
	all.drop_cb = func(d): command.emit("bank tab %d 0" % int(d["bank_slot"]))
	tab_row.add_child(all)
	for i in tabs.size():
		x += TAB_SIZE.x + 2.0
		var n: = i + 1
		var t: = _btn("tab", "", Rect2(x, 0, TAB_SIZE.x, TAB_SIZE.y), func(): _select_tab(n))
		var first: int = (tabs[i] as Array)[0] if (tabs[i] as Array).size() > 0 else -1
		t.icon = items_ui.icon_for(first, 1) if items_ui != null and first >= 0 else null
		t.tooltip_text = "Tab %d: %s%s" % [n, _item_name(first), " and %d more" % ((tabs[i] as Array).size() - 1) if (tabs[i] as Array).size() > 1 else ""]
		t.selected = cur_tab == n
		t.can_cb = func(d): return _data_slot(d) >= 0 and _tab_of(int(d["id"])) != n
		t.drop_cb = func(d): command.emit("bank tab %d %d" % [int(d["bank_slot"]), n])
		t.secondary.connect( func(): _open_tab_menu(n))
		tab_row.add_child(t)
	if not cargo_mode and tabs.size() < MAX_TABS:
		x += TAB_SIZE.x + 2.0
		var plus: = _btn("add", "", Rect2(x, 0, TAB_SIZE.x, TAB_SIZE.y), Callable(), "Drag an item here to start a new tab")
		plus.can_cb = func(d): return _data_slot(d) >= 0
		plus.drop_cb = func(d): command.emit("bank tab %d %d" % [int(d["bank_slot"]), tabs.size() + 1])
		tab_row.add_child(plus)


func _data_slot(d) -> int:
	return int(d["bank_slot"]) if d is Dictionary and d.has("bank_slot") else -1



func pad_tab(step: int) -> Control:
	if cargo_mode:
		return null
	_select_tab(posmod(cur_tab + step, tabs.size() + 1))
	return tab_row.get_child(cur_tab) as Control


func _select_tab(n: int) -> void :
	if _setup_name != "":
		set_setup_filter("", [], _setup_preset)
	cur_tab = n
	scroll.scroll_vertical = 0
	_refresh(true)
	_show_value()


func _item_name(id: int) -> String:
	return items_ui.item_name(id) if items_ui != null and id >= 0 else "Empty"




func cell_click(cell: Control) -> void :
	if cell.count == 0:
		return
	var q: = int(QTY[qty_mode][1])
	_withdraw(cell.slot, x_amount if q == -1 and x_amount > 0 else q)


func cell_menu(cell: Control) -> void :
	_menu_slot = cell.slot
	_menu_id = cell.id
	if items_ui == null:
		return
	var target: String = items_ui.menu_name(cell.id) if items_ui != null and cell.id >= 0 else _item_name(cell.id)
	var options: Array = []
	var setup_rows: Array = []
	if _setup_name != "" and setup_extra.is_valid():
		var cid: int = int(cell.id)
		var has: bool = setup_has_extra.is_valid() and setup_has_extra.call(cid)
		setup_rows.append(["Remove from setup filter" if has else "Add to setup filter", target, func(): setup_extra.call(cid, not has)])
	if cell.count == 0:
		var rows: Array = [] if cell.slot < 0 else [["Release", target, func(): command.emit("bank release %d" % cell.slot)]]
		items_ui._open_menu(rows + setup_rows + [["Examine", target, func(): _examine(cell.id, 1)]])
		return
	var amounts: Array = [["1", 1], ["5", 5], ["10", 10]]
	if x_amount > 0 and not x_amount in [1, 5, 10]:
		amounts.append([str(x_amount), x_amount])
	amounts.append_array([["X", -1], ["All", 0]])
	if cell.count > 1:
		amounts.append(["All-but-1", cell.count - 1])
	for quantity in amounts:
		var value: = int(quantity[1])
		options.append(["Withdraw-%s" % str(quantity[0]), target, func(): _on_menu(value)])
	var in_tab: = _tab_of(cell.id)
	if in_tab != 0:
		options.append(["Take out of tab %d" % in_tab, "", func(): _on_menu(MENU_OUT)])
	for i in tabs.size():
		if i + 1 != in_tab:
			var action: = MENU_OUT + 1 + i
			options.append(["Put in tab %d" % (i + 1), "", func(): _on_menu(action)])
	if not cargo_mode and tabs.size() < MAX_TABS:
		options.append(["Put in a new tab", "", func(): _on_menu(MENU_NEW)])
	options.append_array(setup_rows)
	options.append(["Examine", target, func(): _examine(cell.id, cell.count)])
	items_ui._open_menu(options)



func _examine(id: int, qty: int) -> void :
	if items_ui != null and id >= 0:
		items_ui.examine.emit(items_ui._examine_text(id, maxi(1, qty)))


func _on_menu(id: int) -> void :
	if id == MENU_OUT:
		command.emit("bank tab %d 0" % _menu_slot)
	elif id == MENU_NEW:
		command.emit("bank tab %d %d" % [_menu_slot, tabs.size() + 1])
	elif id > MENU_OUT and id < MENU_NEW:
		command.emit("bank tab %d %d" % [_menu_slot, id - MENU_OUT])
	else:
		_withdraw(_menu_slot, id)


func _open_tab_menu(n: int) -> void :
	_tab_menu_tab = n
	if items_ui != null:
		items_ui._open_menu([
			["Open", "Tab %d" % n, func(): _on_tab_menu(1)], 
			["Empty", "Tab %d (move items to main tab)" % n, func(): _on_tab_menu(2)], 
		])


func _on_tab_menu(id: int) -> void :
	if _tab_menu_tab < 1 or _tab_menu_tab > tabs.size():
		return
	if id == 1:
		_select_tab(_tab_menu_tab)
	else:
		for item_id in (tabs[_tab_menu_tab - 1] as Array).duplicate():
			var slot: = _slot_of(int(item_id))
			if slot >= 0:
				command.emit("bank tab %d 0" % slot)



func rearrange_drop(from_slot: int, to_slot: int) -> void :
	command.emit("bank %s %d %d %d" % [rearrange, from_slot, to_slot, cur_tab if search.text.strip_edges().is_empty() else 0])


func _withdraw(slot: int, qty: int) -> void :
	if qty == -1:
		_ask("Enter amount:", func(n): command.emit("bank wd %d %d %d" % [slot, n, 1 if note_mode else 0]))
	else:
		command.emit("bank wd %d %d %d" % [slot, qty, 1 if note_mode else 0])



func deposit_slot(slot: int, q: int) -> void :
	if not visible:
		return
	var qty: = q
	if q == -99:
		qty = int(QTY[qty_mode][1])
		if qty == -1 and x_amount > 0:
			qty = x_amount
	var tab: = cur_tab
	if qty == -1:
		_ask("Enter amount:", func(n): command.emit("bank dep %d %d %d" % [slot, n, tab]))
	else:
		command.emit("bank dep %d %d %d" % [slot, qty, tab])




func set_setup_filter(setup_name: String, entries: Array, preset: bool) -> void :
	if setup_name == _setup_name and entries == _setup_entries and preset == _setup_preset:
		return
	_setup_name = setup_name
	_setup_entries = entries.duplicate(true)
	_setup_preset = preset
	if grid != null:
		_show_value()
		if visible:
			_refresh(true)




func _show_value() -> void :
	if _heading == null:
		return
	if _setup_name != "":
		_heading.text = "Inventory setup: " + _setup_name
		_heading.tooltip_text = "Only this setup's items are shown. Click a bank tab to see everything."
		return
	var prices: Node = items_ui.prices if items_ui != null else null
	if prices == null or cargo_mode:
		_heading.text = _title
		return
	if not prices.is_connected("changed", _show_value):
		prices.connect("changed", _show_value)
	var ids: = []
	var ge: = 0
	var ha: = 0
	var scoped: bool = _plugin() and ((search != null and search.text.strip_edges() != "") or (cur_tab > 0 and cur_tab <= tabs.size()))
	for e in (_visible_items() if scoped else bank_items):
		var id: = int(e[1])
		var n: = int(e[2])
		if n <= 0:
			continue
		if id == prices.COINS:
			ge += n
			ha += n
		elif prices.prices.has(id):
			ge += int(prices.prices[id][0]) * n
			ha += int(prices.prices[id][1]) * n
		else:
			ids.append(id)
	if not ids.is_empty():
		prices.want(ids)
	_heading.text = _title + _value_text(ge, ha)
	_heading.tooltip_text = "Bank value: %s gp on the G.E., %s gp high alched" % [prices.commas(ge), prices.commas(ha)]
	_heading.mouse_filter = Control.MOUSE_FILTER_PASS



static func short_gp(n: int) -> String:
	for u in [[1000000000, "B"], [1000000, "M"], [1000, "K"]]:
		if n >= int(u[0]):
			var v: = float(n) / float(u[0])
			return ("%.1f" % v).trim_suffix(".0") + str(u[1]) if v < 100.0 else "%d%s" % [int(v), u[1]]
	return str(n)





func _ask_release_all() -> void :
	var held: = 0
	for entry in bank_items:
		if int(entry[2]) == 0:
			held += 1
	if held == 0:
		return
	if not confirm.is_valid():
		command.emit("bank release -1")
		return
	confirm.call("Release %s?" % ("your placeholder" if held == 1 else "all %d placeholders" % held), ["Yes, release them" if held > 1 else "Yes, release it", "No, keep them" if held > 1 else "No, keep it"], 
		func(i: int) -> void :
			if i == 0:
				command.emit("bank release -1"))


func _ask(text: String, cb: Callable) -> void :
	if _prompt != null:
		_prompt.queue_free()
	_prompt = Panel.new()
	_prompt.add_theme_stylebox_override("panel", S.box(S.FRAME, S.GOLD_DIM, 4))
	_prompt.position = Vector2(SIZE.x / 2.0 - 100, SIZE.y / 2.0 - 40)
	_prompt.size = Vector2(200, 80)
	_prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_prompt)
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", S.GOLD)
	l.position = Vector2(12, 8)
	_prompt.add_child(l)
	var edit: = LineEdit.new()
	edit.position = Vector2(12, 40)
	edit.size = Vector2(176, 28)
	edit.text = str(x_amount) if x_amount > 0 else ""
	edit.select_all_on_focus = true
	_prompt.add_child(edit)
	edit.text_submitted.connect( func(t):
		var n: int = preload("res://trade_ui.gd")._amount(t)
		if n > 0:
			x_amount = n
			Remember.keep("bank_x", n)
			cb.call(n)
		_prompt.queue_free()
		_prompt = null)
	edit.grab_focus()
	edit.caret_column = edit.text.length()
	edit.select_all.call_deferred()


func _input(event: InputEvent) -> void :
	if visible and _plugin() and event is InputEventKey and event.pressed and not event.echo and preload("res://binds.gd").is_event(event, "bank_search"):
		if not search.visible:
			_toggle_search()
		else:
			search.grab_focus()
		get_viewport().set_input_as_handled()
		return
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if items_ui != null and items_ui.menu.visible:
			items_ui.close_menu()
		elif _prompt != null:
			_prompt.queue_free()
			_prompt = null
		elif search.visible:
			_toggle_search()
		else:
			close()
		get_viewport().set_input_as_handled()

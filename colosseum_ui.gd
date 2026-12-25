extends "res://shop_ui.gd"








const WIN: = Vector2(560, 372)
const SIDE_W: = 120.0
const LEFT_X: = 12.0
const RIGHT_X: = WIN.x - 12.0 - SIDE_W
const MID_X: = LEFT_X + SIDE_W + 12.0
const MID_W: = RIGHT_X - 12.0 - MID_X
const TAB_Y: = 40.0
const TAB_H: = 26.0
const BODY: = Rect2(MID_X, TAB_Y + TAB_H, MID_W, 192)
const MOD_Y: = BODY.position.y + BODY.size.y + 8
const MOD_H: = WIN.y - 10 - MOD_Y
const BADGE: = 64.0
const WHITE: = Color(1.0, 1.0, 1.0)
const TABS: = ["Modifiers", "Loot", "Summary"]
const Polished: = preload("res://polished_ui.gd")
const Card: = preload("res://toa_invocations_ui.gd").InvocationCard

var data: = {}
var tab: = 0
var picked: = -1
var _art: = {}
var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _last_items: Control
var _last_value: Label
var _next_items: Control
var _next_value: Label
var _total: Label
var _claim: Button
var _continue: Button
var _active: HBoxContainer
var _active_scroll: ScrollContainer
var _hint_title: Label
var _hint: Label
var _loot_grid: Control
var _loot_total: Label
var _summary: Label
var _mods: Array[Button] = []


func _build() -> void :
	root.size = WIN
	title = Polished.frame(root, WIN, "Fortis Colosseum", close)
	var f: = FileAccess.open("res://assets/ui/colosseum_modifiers.json", FileAccess.READ)
	if f != null:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary: _art = parsed

	var left: = _side(LEFT_X, "Last wave:")
	_last_items = left[0]
	_last_value = left[1]
	var right: = _side(RIGHT_X, "Next wave:")
	_next_items = right[0]
	_next_value = right[1]
	root.add_child(_label("Total:", Rect2(LEFT_X, 262, SIDE_W, 18), ORANGE, "b12"))
	_total = _label("", Rect2(LEFT_X, 280, SIDE_W, 18), WHITE)
	root.add_child(_total)
	_claim = _big_button("Claim", LEFT_X)
	_claim.pressed.connect( func(): command.emit("say /colosseum claim"))
	_continue = _big_button("Continue", RIGHT_X)
	_continue.pressed.connect( func():
		if picked >= 0: command.emit("say /colosseum pick %d" % (picked + 1)))

	var tab_w: = (MID_W - 8) / 3.0
	for i in TABS.size():
		var b: = Button.new()
		b.position = Vector2(MID_X + i * (tab_w + 4), TAB_Y)
		b.size = Vector2(tab_w, TAB_H)
		b.focus_mode = Control.FOCUS_NONE
		b.text = TABS[i]
		b.pressed.connect( func(): _show_tab(i))
		root.add_child(b)
		_tabs.append(b)
		var page: = Panel.new()
		page.position = BODY.position
		page.size = BODY.size
		page.add_theme_stylebox_override("panel", Polished.box(false, true))
		root.add_child(page)
		_pages.append(page)
	_build_modifiers_page(_pages[0])
	_build_loot_page(_pages[1])
	_summary = _label("", Rect2(10, 8, BODY.size.x - 20, BODY.size.y - 16), ORANGE)
	_summary.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pages[2].add_child(_summary)

	var mod_w: = (MID_W - 8) / 3.0
	for i in 3:
		var card: = Card.new()
		card.position = Vector2(MID_X + i * (mod_w + 4), MOD_Y)
		card.size = Vector2(mod_w, MOD_H)
		card.focus_mode = Control.FOCUS_NONE
		card.pressed.connect( func():
			picked = i
			_style_choice())
		root.add_child(card)
		_mods.append(card)
	_show_tab(0)



func _side(x: float, caption: String) -> Array:
	root.add_child(_label(caption, Rect2(x, TAB_Y, SIDE_W, 20), ORANGE, "b12"))
	var box: = Panel.new()
	box.position = Vector2(x, TAB_Y + 24)
	box.size = Vector2(SIDE_W, 190)
	box.add_theme_stylebox_override("panel", Polished.box(false, true))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	var items: = Control.new()
	items.position = Vector2(10, 10)
	box.add_child(items)
	var value: = _label("", Rect2(4, 190 - 26, SIDE_W - 8, 20), WHITE)
	value.clip_text = true
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(value)
	return [items, value]


func _big_button(text: String, x: float) -> Button:
	var b: = Button.new()
	b.position = Vector2(x, WIN.y - 10 - 44)
	b.size = Vector2(SIDE_W, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	Polished.button(b)
	b.add_theme_color_override("font_disabled_color", Color8(120, 110, 96))
	root.add_child(b)
	return b


func _build_modifiers_page(page: Control) -> void :
	_active_scroll = ScrollContainer.new()
	_active_scroll.position = Vector2(8, 6)
	_active_scroll.size = Vector2(BODY.size.x - 16, 52)
	_active_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_hbar(_active_scroll.get_h_scroll_bar())
	page.add_child(_active_scroll)
	_active = HBoxContainer.new()
	_active.add_theme_constant_override("separation", 4)
	_active_scroll.add_child(_active)
	_hint_title = _label("Select a modifier", Rect2(6, 64, BODY.size.x - 12, 20), ORANGE, "b12")
	page.add_child(_hint_title)
	_hint = _label("", Rect2(10, 86, BODY.size.x - 20, BODY.size.y - 90), ORANGE)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_hint)



func _style_hbar(bar: HScrollBar) -> void :
	bar.custom_minimum_size.y = 16
	var left: = _turned("scrollbar_v2_0")
	var right: = _turned("scrollbar_v2_1")
	for k in ["decrement", "decrement_highlight", "decrement_pressed"]: bar.add_theme_icon_override(k, left)
	for k in ["increment", "increment_highlight", "increment_pressed"]: bar.add_theme_icon_override(k, right)
	var track: = StyleBoxTexture.new()
	track.texture = _turned("quest_scroll_track")
	track.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	var thumb: = StyleBoxTexture.new()
	thumb.texture = _turned("quest_scroll_thumb")
	thumb.texture_margin_left = 5
	thumb.texture_margin_right = 5
	thumb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]: bar.add_theme_stylebox_override(k, thumb)



func _turned(name: String) -> Texture2D:
	var tex: = Classic.sprite(name)
	if tex == null:
		return null
	var img: = tex.get_image()
	img.rotate_90(COUNTERCLOCKWISE)
	return ImageTexture.create_from_image(img)


func _build_loot_page(page: Control) -> void :
	var sc: = ScrollContainer.new()
	sc.position = Vector2(8, 6)
	sc.size = Vector2(BODY.size.x - 16, BODY.size.y - 34)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(sc)
	_loot_grid = Control.new()
	sc.add_child(_loot_grid)
	_loot_total = _label("", Rect2(4, BODY.size.y - 26, BODY.size.x - 8, 20), WHITE)
	page.add_child(_loot_total)


func place(vp: Vector2) -> void :
	if root == null:
		return
	var fit: = preload("res://window_fit.gd").fit(WIN, vp)
	root.scale = Vector2(fit["scale"], fit["scale"])
	position = fit["pos"]



func on_window(msg: Dictionary) -> void :
	if int(msg.get("close", 0)) == 1:
		_hide()
		return
	data = msg
	if not visible:
		visible = true
		picked = -1
		_show_tab(0)
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_window()


func close() -> void :
	_hide()


func _show_tab(i: int) -> void :
	tab = i
	for n in _pages.size():
		_pages[n].visible = n == i
		Polished.button(_tabs[n], n == i)


func _refresh_window() -> void :
	var wave: = int(data.get("wave", 0))
	title.text = "Wave %d Completed!" % wave if wave > 0 else "Fortis Colosseum"
	_items(_last_items, data.get("last", []), 2)
	_last_value.text = "%s GP" % _commas(int(data.get("lastValue", 0))) if wave > 0 else ""
	_items(_next_items, data.get("next", []), 2)
	_next_value.text = "%s GP" % _commas(int(data.get("nextValue", 0)))
	_total.text = "%s GP" % _commas(int(data.get("total", 0)))
	_claim.disabled = wave == 0

	for c in _active.get_children():
		_active.remove_child(c)
		c.queue_free()
	for row in data.get("active", []):
		_active.add_child(_icon_card(row, 44))
	_hint.text = ("Use the buttons below to select a modifier before continuing to the next wave.\nAlternatively, you may end this run now and claim the loot you've earned so far."
		if wave > 0 else "Use the buttons below to select a modifier before starting the first wave.")
	if not _can():
		_hint_title.text = "%s selects the modifier" % String(data.get("leader", ""))
		_hint.text = "Your group's leader picks the modifier and starts the next wave." + ("\nClaim leaves the run with the loot you've earned so far." if wave > 0 else "")
	else:
		_hint_title.text = "Select a modifier"

	_items(_loot_grid, data.get("loot", []), 5)
	_loot_total.text = "%s GP" % _commas(int(data.get("total", 0)))
	var names: = []
	for row in data.get("active", []):
		names.append(_title(row))
	_summary.text = "Waves completed: %d\nTotal Glory: %s\nTotal time: %s\n\nModifiers: %s" % [
		wave, _commas(int(data.get("glory", 0))), String(data.get("time", "0:00")), ", ".join(names) if names.size() > 0 else "None"]

	var offer: Array = data.get("offer", [])
	for i in 3:
		var card: Button = _mods[i]
		for c in card.get_children():
			card.remove_child(c)
			c.queue_free()
		card.visible = i < offer.size()
		if not card.visible:
			continue
		var row: Array = offer[i]
		card.head = "%s (+%d Glory)" % [_title(row), int(row[5])]
		card.body = String(row[4])
		card.tooltip_text = card.body
		var badge: = _badge(row, BADGE)
		badge.position = Vector2((card.size.x - BADGE) / 2, 4)
		card.add_child(badge)
		var name_label: = _label("", Rect2(2, BADGE + 6, card.size.x - 4, card.size.y - BADGE - 8), ORANGE, "p11", 14)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		name_label.text = _title(row)
		card.add_child(name_label)
	if picked >= offer.size():
		picked = -1
	_style_choice()


func _style_choice() -> void :
	if not _can():
		picked = -1
	for i in _mods.size():
		Polished.button(_mods[i], i == picked)
		_mods[i].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _can() else Control.CURSOR_ARROW
	_continue.disabled = picked < 0



func _can() -> bool:
	return int(data.get("can", 1)) == 1



func _title(row: Array) -> String:
	return String(row[1]) + (" " + "I".repeat(int(row[2])) if int(row[3]) == 1 else "")



func _badge(row: Array, side: float) -> Control:
	var t: = clampi(int(row[2]), 1, 3) - 1
	var holder: = Control.new()
	holder.size = Vector2(side, side)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badges: Array = _art.get("badges", [])
	var icons: Array = _art.get("icons", {}).get(String(row[0]), [])
	for name in [badges[t] if t < badges.size() else "", icons[t] if t < icons.size() else ""]:
		var tex: = Classic.sprite(name) if name != "" else null
		if tex == null:
			continue
		var r: = TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var k: = side / 64.0
		r.size = tex.get_size() * k
		r.position = (Vector2(side, side) - r.size) / 2
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(r)
	return holder



func _icon_card(row: Array, side: float) -> Control:
	var card: = Card.new()
	card.custom_minimum_size = Vector2(side, side)
	card.flat = true
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_ARROW
	card.head = _title(row)
	card.body = String(row[4])
	card.tooltip_text = card.body
	var icons: Array = _art.get("icons", {}).get(String(row[0]), [])
	var t: = clampi(int(row[2]), 1, 3) - 1
	var r: = TextureRect.new()
	r.texture = Classic.sprite(icons[t]) if t < icons.size() else null
	r.size = Vector2(side, side)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(r)
	return card



func _items(holder: Control, list: Array, cols: int) -> void :
	for c in holder.get_children():
		holder.remove_child(c)
		c.queue_free()
	for n in list.size():
		var id: = int(list[n][0])
		var count: = int(list[n][1])
		var cell: = Control.new()
		cell.position = Vector2(n % cols, n / cols) * Vector2(48, 40)
		cell.size = Vector2(36, 32)
		cell.tooltip_text = "%s x %s" % [_item_name(id), _commas(count)] if count > 1 else _item_name(id)
		var icon: = TextureRect.new()
		icon.texture = items_ui.icon_for(id, count) if items_ui != null else null
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		if count > 1:
			var cnt: = _label(_commas(count), Rect2(-1, -1, 48, 16), YELLOW, "p11", 12)
			cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cnt.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			cell.add_child(cnt)
		holder.add_child(cell)
	holder.custom_minimum_size = Vector2(cols * 48, ceili(list.size() / float(cols)) * 40)

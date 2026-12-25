extends Control








const Win: = preload("res://osrs_window.gd")
const Items: = preload("res://items_ui.gd")
const Trade: = preload("res://trade_ui.gd")
const US: = preload("res://ui_scale.gd")
const Bank: = preload("res://bank_style.gd")
const Polished: = preload("res://polished_ui.gd")
const SIZE: = Vector2(484, 304)
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)
const ORANGE: = Color8(255, 152, 31)
const GREY: = Color8(160, 160, 160)
const PANEL: = Color8(62, 53, 41)
const EDGE: = Color8(38, 32, 25)
const LIGHT: = Color8(92, 81, 66)
const BAR_BACK: = Color8(45, 40, 33)
const BAR_DONE: = Color8(0, 95, 0)
const BAR_PART: = Color8(216, 128, 32)
const BAR_ABORT: = Color8(143, 0, 0)
const SLOTS: = 8
const SND_CLICK: = 2266
const SND_UP: = 3929
const SND_DOWN: = 3930

signal closed

var main
var slots: = {}
var prices: = {}
var screen: = "home"
var sel_slot: = 0
var sell: = false
var item: = -1
var qty: = 1
var price: = 1
var modifying: = false
var _modify_sent: = false
var _glass_built: = false
var _body: Control
var _heading: Label
var _search: Array = []


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_heading = Win.frame(self, SIZE, "Grand Exchange", close, SIZE.y - 6)
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)


func is_open() -> bool:
	return visible



func on_ge(msg: Dictionary) -> void :
	slots.clear()
	for o in msg.get("slots", []):
		slots[int(o["s"])] = o
	if int(msg.get("open", 0)) == 0:
		_hide()
		return
	if not visible:
		scale = Vector2(US.s, US.s)
		position = ((get_viewport_rect().size - SIZE * US.s) * 0.5).round()
		visible = true
		screen = "home"
		if main.current_page != "inventory":
			main.show_page("inventory")
		main.keys.set_mouse_free(true)
		main.items_ui.ge_open = true
	elif screen == "setup" and slots.has(sel_slot) and ( not modifying or _modify_sent):
		screen = "home"
		modifying = false
	elif screen == "status" and not slots.has(sel_slot):
		screen = "home"
	_redraw()


func on_price(msg: Dictionary) -> void :
	var id: = int(msg.get("id", -1))
	prices[id] = msg
	if visible and screen == "setup" and sell and _base(item) == id and int(msg.get("ok", 1)) == 0:
		main.chat.add_message("That item can't be traded on the Grand Exchange.", 0)
		item = -1
		_go_home()
		return
	if visible and screen == "setup" and _base(item) == id and price <= 1:
		price = maxi(1, int(msg.get("guide", 1)))
	if visible and screen != "home":
		_redraw()


func on_search(msg: Dictionary) -> void :
	_search = msg.get("ids", [])
	if visible and screen == "setup":
		_fill_results()


func close() -> void :
	main.net.send_line("ge close")
	_hide()


func _hide() -> void :
	var was_open: = visible
	visible = false
	_end_search()
	if main != null:
		main.items_ui.ge_open = false
	if was_open:
		closed.emit()


func _end_search() -> void :
	_search = []
	if main != null and main.chat.search_area != null and main.chat.search_area.visible:
		main.chat.stop_typing()



func offer_slot(slot: int) -> void :
	var it: Array = main.items_ui.inv_items[slot]
	var id: int = it[0]
	if id <= 0:
		return
	if screen != "setup" or not sell:
		var free: = _free_slot()
		if free < 0:
			main.chat.add_message("Collect an offer before setting up another one.", 0)
			return
		sel_slot = free
	_snd(SND_CLICK)
	screen = "setup"
	sell = true
	item = id
	qty = _carried(id)
	price = 1
	_ask_price()
	_redraw()


func _free_slot() -> int:
	for s in SLOTS:
		if not slots.has(s):
			return s
	return -1


func _carried(id: int) -> int:
	var raw: Array = main.items_ui._raw_inv
	var n: = 0
	for i in range(0, raw.size() - 1, 2):
		if int(raw[i]) == id:
			n += int(raw[i + 1])
	return n



func _base(id: int) -> int:
	var m = main.items_ui.meta.get(id)
	return int(m["c"]) if m != null and m.has("c") else id


func _ask_price() -> void :
	if item > 0:
		main.net.send_line("ge price %d" % _base(item))




func _redraw() -> void :
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	match screen:
		"home": _draw_home()
		"setup": _draw_offer(true)
		"status": _draw_offer(false)
	_glass_built = Polished.glass
	if Polished.glass:
		Polished.restyle(_body)


func _set_title(text: String) -> void :
	_heading.text = text


func _draw_home() -> void :
	_set_title("Grand Exchange")
	_text("Select an offer slot to set up or view an offer.", Rect2(96, 38, 296, 20), ORANGE, "p11", 12)
	var all: = _button("Collect", Rect2(398, 37, 78, 22), func(): _collect_all(""), "Collect to inventory (right-click: to bank)")
	all.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			main.items_ui._open_menu([["Collect to inventory", "", func(): _collect_all("")], 
				["Collect to bank", "", func(): _collect_all(" bank")]]))
	for s in SLOTS:
		var at: = Vector2(7 + (s % 4) * 118, 62 + (s / 4) * 119)
		var box: = _panel(Rect2(at, Vector2(114, 116)))
		var o = slots.get(s)
		if o == null:
			_text("Empty", Rect2(at.x, at.y + 3, 114, 18), ORANGE, "b12")
			_line(at + Vector2(3, 22), 108)
			_bag(at + Vector2(14, 52), false, s)
			_bag(at + Vector2(64, 52), true, s)
			continue
		var is_sell: = int(o["sell"]) == 1
		_text("Sell" if is_sell else "Buy", Rect2(at.x, at.y + 3, 114, 18), ORANGE, "b12")
		_line(at + Vector2(3, 22), 108)
		_item_box(at + Vector2(5, 28), int(o["id"]), int(o["q"]))
		var nm: = _text(main.items_ui.item_name(int(o["id"])), Rect2(at.x + 48, at.y + 26, 63, 42), ORANGE, "p11", 12)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.max_lines_visible = 3
		_trim(nm)
		_bar(Rect2(at.x + 5, at.y + 74, 104, 14), o)
		_text(_coins(int(o["p"])), Rect2(at.x, at.y + 92, 114, 16), ORANGE, "p11", 12)
		box.tooltip_text = "View offer: " + main.items_ui.item_name(int(o["id"]))
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.gui_input.connect(_slot_click.bind(s))


func _draw_offer(setting: bool) -> void :
	var o = slots.get(sel_slot)
	var id: int = item if setting else int(o["id"])
	var is_sell: bool = sell if setting else int(o["sell"]) == 1
	var n: int = qty if setting else int(o["q"])
	var each: int = price if setting else int(o["p"])
	var info: Dictionary = prices.get(_base(id), {}) if id > 0 else {}
	_set_title(("Grand Exchange: Modify offer" if modifying else "Grand Exchange: Set up offer") if setting else "Grand Exchange: Offer status")

	_panel(Rect2(7, 36, 163, 100))
	_text("Sell offer" if is_sell else "Buy offer", Rect2(12, 40, 120, 18), ORANGE, "b12")
	_sprite("ge_smallicons_7" if is_sell else "ge_smallicons_6", Vector2(134, 39))
	var box: = _item_box(Vector2(68, 60), id, 0)
	if setting and not is_sell and not modifying:
		box.tooltip_text = "Choose an item to buy"
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.gui_input.connect( func(ev): if _clicked(ev): _ask_search())
	if id > 0 and info.has("guide"):
		_sprite("ge_smallicons_0", Vector2(40, 108))
		var gl: = _text(Items._fmt(int(info["guide"])), Rect2(63, 108, 100, 18), ORANGE, "p11", 12)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	_panel(Rect2(172, 36, 305, 100))
	if id <= 0:
		var hint: = "Choose an item from your inventory to sell." if is_sell else "Type the name of the item you want in the chat box."
		var hl: = _text(hint, Rect2(180, 40, 290, 90), WHITE, "p12", 16)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		var nl: = _text(main.items_ui.item_name(_base(id)), Rect2(180, 40, 290, 18), ORANGE, "b12")
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_trim(nl)
		var ex: = _text(main.items_ui._examine_text(_base(id)), Rect2(180, 58, 290, 30), WHITE, "p11", 12)
		ex.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ex.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ex.max_lines_visible = 2
		_trim(ex)
		if is_sell:
			var fl: = _text("Convenience fee: 2%" + (" (none when sold to the game)" if int(info.get("gbuy", 0)) > 0 else ""), Rect2(180, 92, 290, 16), ORANGE, "p11", 12)
			fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var limit: = int(info.get("limit", 0))
		if not is_sell and limit > 0:
			var lim: = "Buy limit: %s every 4 hours" % Items._fmt(limit)
			if int(info.get("reset", 0)) > 0:
				var secs: = int(info["reset"])
				lim = "Buy limit: %s (%s left, resets in %dh %02dm)" % [Items._fmt(limit), Items._fmt(int(info.get("left", 0))), secs / 3600, (secs % 3600) / 60]
			var bl: = _text(lim, Rect2(180, 92, 290, 16), ORANGE, "p11", 12)
			bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_trim(bl)
		if info.has("gbuy"):
			var gs: = int(info.get("gsell", 0))
			var line: = "Game buys at %s, sells at %s" % [Items._fmt(int(info["gbuy"])), Items._fmt(gs) if gs > 0 else "-"]
			if int(info["gbuy"]) <= 0 and gs <= 0:
				line = "Traded between players only"
			var pl: = _text(line, Rect2(180, 112, 290, 16), YELLOW, "p11", 12)
			pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	_panel(Rect2(7, 138, 234, 72 if setting else 56))
	_panel(Rect2(243, 138, 234, 72 if setting else 56))
	_text("Quantity:", Rect2(7, 141, 234, 18), ORANGE, "b12")
	_text("Price per item:", Rect2(243, 141, 234, 18), ORANGE, "b12")
	_field(Rect2(36, 160, 176, 20), Items._fmt(n))
	_field(Rect2(272, 160, 176, 20), _coins(each))
	if setting:
		_small(Vector2(13, 161), "ge_smallicons_4", func(): _set_qty(qty - 1), "-1")
		_small(Vector2(215, 161), "ge_smallicons_5", func(): _set_qty(qty + 1), "+1")
		_small(Vector2(249, 161), "ge_smallicons_4", func(): _set_price(price - 1), "-1 coin")
		_small(Vector2(451, 161), "ge_smallicons_5", func(): _set_price(price + 1), "+1 coin")
		var labels: = ["+1", "+10", "+100", "All" if is_sell else "+1K", "..."]
		for i in 5:
			var l: String = labels[i]
			_button(l, Rect2(16 + i * 43, 185, 38, 20), func(): _qty_button(l), "")
		_button("-5%", Rect2(256, 185, 46, 20), func(): _set_price(int(floor(price * 0.95))), "Lower the price by 5%")
		var game_key: = "gbuy" if is_sell else "gsell"
		_icon_button("ge_smallicons_0", Rect2(306, 185, 46, 20), func(): _set_price(int(info.get(game_key, 0)) if int(info.get(game_key, 0)) > 0 else int(info.get("guide", price))), "The guide price" if int(info.get(game_key, 0)) <= 0 else "The game's buy price" if is_sell else "The game's sell price")
		_button("...", Rect2(356, 185, 46, 20), _ask_price_entry, "Enter a price")
		_button("+5%", Rect2(406, 185, 46, 20), func(): _set_price(int(ceil(price * 1.05))), "Raise the price by 5%")

	var total: = n * each
	var total_text: = _coins(total)
	if is_sell and setting:
		total_text = "%s (%s - 2%%)" % [_coins(total - n * mini(each / 50, 5000000)), Items._fmt(total)]
	_field(Rect2(36, 213 if setting else 197, 412, 20), total_text)

	var back: = _sprite_button("ge_backbutton", Vector2(14, 256), _go_home, "Back")
	back.modulate = Color(1, 1, 1)
	if setting:
		var ok: = _button("Confirm", Rect2(166, 246, 152, 40), _confirm, "", "b12")
		ok.disabled = item <= 0 or qty <= 0 or price <= 0
		return
	var done: = int(o["done"])
	var spent: = int(o["spent"])
	var verb: = "sold" if is_sell else "bought"
	_text("You have %s a total of %s\nfor %s." % [verb, Items._fmt(done), _coins(spent)], Rect2(56, 226, 300, 34), ORANGE, "p11", 12)
	var live: = int(o["ab"]) == 0 and done < int(o["q"])
	_bar(Rect2(60, 264, 268 if live else 292, 16), o)
	if live:
		_sprite_button("ge_modify_0", Vector2(334, 262), func(): _modify(sel_slot), "Modify offer")
		_sprite_button("ge_cancel_0", Vector2(358, 262), func():
			_snd(SND_CLICK)
			main.net.send_line("ge abort %d" % sel_slot), "Abort offer")
	var ci: = int(o["ci"])
	var cc: = int(o["cc"])
	var b1: = _item_box(Vector2(388, 244), int(o["id"]) if ci > 0 else -1, ci)
	var b2: = _item_box(Vector2(432, 244), 995 if cc > 0 else -1, cc)
	if ci > 0:
		b1.tooltip_text = _collect_ops(int(o["id"]), ci)[0][0]
		b1.mouse_filter = Control.MOUSE_FILTER_STOP
		b1.gui_input.connect(_collect_click.bind(int(o["id"]), ci, "items"))
	if cc > 0:
		b2.tooltip_text = "Collect"
		b2.mouse_filter = Control.MOUSE_FILTER_STOP
		b2.gui_input.connect(_collect_click.bind(995, cc, "coins"))






func _trim(l: Label, width: = 0.0) -> void :
	var full: = l.text
	if _fits_in(l, width):
		return
	l.tooltip_text = full
	var n: = full.length()
	while n > 1:
		n -= 1
		l.text = full.left(n).strip_edges() + "..."
		if _fits_in(l, width):
			return


func _fits_in(l: Label, width: = 0.0) -> bool:
	var s: = l.label_settings
	var box: Vector2 = l.get_parent().size if l.get_parent() is Control and l.anchor_right == 1.0 else l.size
	if width > 0.0:
		box.x = width
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return s.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s.font_size).x <= box.x
	var lines: = l.max_lines_visible if l.max_lines_visible > 0 else int(box.y / s.font.get_height(s.font_size))
	var at: = s.font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, box.x, s.font_size, -1, 
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	return at.y <= lines * s.font.get_height(s.font_size) + 0.5


func _coins(n: int) -> String:
	return Items._fmt(n) + (" coin" if n == 1 else " coins")


func _text(t: String, r: Rect2, colour: Color, font: = "p12", sz: = 16) -> Label:
	var box: = Control.new()
	box.position = r.position
	box.size = r.size
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(box)
	var l: = Win.label(t, Rect2(Vector2.ZERO, r.size), colour, font, sz)
	l.clip_text = true
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(l)
	return l


func _panel(r: Rect2) -> Panel:
	var p: = Panel.new()
	p.add_theme_stylebox_override("panel", _box(PANEL))
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(p)
	var hi: = ColorRect.new()
	hi.color = LIGHT
	hi.position = r.position + Vector2(1, 1)
	hi.size = Vector2(r.size.x - 2, 1)
	hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stone(hi)
	_body.add_child(hi)
	return p



func _box(fill: Color) -> StyleBox:
	if Polished.glass:
		var g: = Polished.glass_box(false, true)
		g.set_corner_radius_all(0)
		g.set_content_margin_all(0)
		return g
	return Bank.box(fill, EDGE, 0)



func _draw() -> void :
	if visible and _glass_built != Polished.glass:
		_redraw.call_deferred()



func _stone(c: CanvasItem) -> void :
	c.set_meta("classic_skin", true)
	c.visible = not Polished.glass


func _line(at: Vector2, w: float) -> void :
	for k in 2:
		var c: = ColorRect.new()
		c.color = EDGE if k == 0 else LIGHT
		c.position = at + Vector2(0, k)
		c.size = Vector2(w, 1)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if k == 1:
			_stone(c)
		_body.add_child(c)


func _sprite(name: String, at: Vector2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = Win.sprite(name)
	t.position = at
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(t)
	return t


func _sprite_button(name: String, at: Vector2, cb: Callable, tip: String) -> TextureRect:
	var t: = _sprite(name, at)
	t.tooltip_text = tip
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	t.mouse_entered.connect( func(): t.modulate = Color(1.3, 1.25, 1.15))
	t.mouse_exited.connect( func(): t.modulate = WHITE)
	t.gui_input.connect( func(ev): if _clicked(ev): cb.call())
	return t


func _small(at: Vector2, name: String, cb: Callable, tip: String) -> void :
	_sprite_button(name, at, cb, tip)



func _bag(at: Vector2, is_sell: bool, s: int) -> void :
	_sprite("ge_icons_5", at + Vector2(0, 0))
	var bag: = _sprite("ge_icons_0" if is_sell else "ge_icons_2", at)
	bag.tooltip_text = "Create %s offer" % ("Sell" if is_sell else "Buy")
	bag.mouse_filter = Control.MOUSE_FILTER_STOP
	bag.mouse_entered.connect( func(): bag.texture = Win.sprite("ge_icons_1" if is_sell else "ge_icons_3"))
	bag.mouse_exited.connect( func(): bag.texture = Win.sprite("ge_icons_0" if is_sell else "ge_icons_2"))
	bag.gui_input.connect( func(ev): if _clicked(ev): _start(s, is_sell))



func _item_box(at: Vector2, id: int, n: int) -> TextureRect:
	var back: = _sprite("ge_itembackdrop_0", at)
	back.set_meta("glass_stone", true)
	if id > 0:
		var icon: = TextureRect.new()
		icon.texture = main.items_ui.icon_for(id, maxi(n, 1))
		icon.position = Vector2(4, 2)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_meta("glass_skip", true)
		back.add_child(icon)
	if n > 1 or (n == 1 and id == 995):
		var f: Array = Items.format_count(n)
		var q: = Win.label(str(f[0]), Rect2(2, -1, 40, 14), f[1], "p11", 12)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		back.add_child(q)
	return back


func _field(r: Rect2, t: String) -> void :
	var tile_l: = Win.sprite("ge_textbackdrop_0")
	var tile_m: = Win.sprite("ge_textbackdrop_1")
	var tile_r: = Win.sprite("ge_textbackdrop_2")
	var well: = Panel.new()
	well.add_theme_stylebox_override("panel", Bank.box(Bank.WELL, Bank.WELL_LO, 0))
	well.position = r.position
	well.size = Vector2(r.size.x, 20)
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(well)
	var first: = _body.get_child_count()
	if tile_m != null:
		Win.tile(_body, "ge_textbackdrop_1", Rect2(r.position + Vector2(4, 0), Vector2(r.size.x - 8, 20)))
		if tile_l != null:
			_sprite("ge_textbackdrop_0", r.position)
		if tile_r != null:
			_sprite("ge_textbackdrop_2", r.position + Vector2(r.size.x - 4, 0))
	for i in range(first, _body.get_child_count()):
		_stone(_body.get_child(i))
	var l: = _text(t, Rect2(r.position.x + 4, r.position.y + 1, r.size.x - 8, 18), WHITE, "p12", 16)
	l.clip_text = true



func _bar(r: Rect2, o: Dictionary) -> void :
	var back: = Panel.new()
	back.add_theme_stylebox_override("panel", _box(BAR_BACK))
	back.position = r.position
	back.size = r.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(back)
	var inner: = Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2))
	var q: = maxi(1, int(o["q"]))
	var done: = int(o["done"])
	var fill: = ColorRect.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.position = inner.position
	if int(o["ab"]) == 1:
		fill.color = BAR_ABORT
		fill.size = inner.size
	else:
		fill.color = BAR_DONE if done >= q else BAR_PART
		fill.size = Vector2(inner.size.x * done / q, inner.size.y)
	_body.add_child(fill)


func _button(t: String, r: Rect2, cb: Callable, tip: String, font: = "p11") -> Button:
	var b: = Button.new()
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	var st: = Win.button_style("grey")
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, st)
	b.add_child(Win.label(t, Rect2(Vector2.ZERO, r.size), ORANGE if font == "p11" else WHITE, font, 12 if font == "p11" else 16))
	b.mouse_entered.connect( func(): b.modulate = Color(1.2, 1.15, 1.1))
	b.mouse_exited.connect( func(): b.modulate = WHITE)
	b.pressed.connect(cb)
	_body.add_child(b)
	return b


func _icon_button(name: String, r: Rect2, cb: Callable, tip: String) -> void :
	var b: = _button("", r, cb, tip)
	var t: = TextureRect.new()
	t.texture = Win.sprite(name)
	t.position = ((r.size - Vector2(20, 18)) * 0.5).round()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)


func _clicked(ev: InputEvent) -> bool:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		return true
	return false




func _start(s: int, is_sell: bool) -> void :
	_snd(SND_CLICK)
	sel_slot = s
	sell = is_sell
	item = -1
	qty = 1
	price = 1
	screen = "setup"
	_redraw()
	if not is_sell:
		_ask_search()


func _slot_click(ev: InputEvent, s: int) -> void :
	if _clicked(ev):
		_view(s)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		var o: Dictionary = slots[s]
		var nm: String = main.items_ui.menu_name(int(o["id"]))
		var opts: Array = [["View offer", nm, func(): _view(s)]]
		if int(o["ab"]) == 0 and int(o["done"]) < int(o["q"]):
			opts.append(["Abort offer", nm, func(): main.net.send_line("ge abort %d" % s)])
			opts.append(["Modify offer", nm, func(): _modify(s)])
		main.items_ui._open_menu(opts)


func _view(s: int) -> void :
	_snd(SND_CLICK)
	sel_slot = s
	screen = "status"
	main.net.send_line("ge price %d" % int(slots[s]["id"]))
	_redraw()



func _modify(s: int) -> void :
	var o = slots.get(s)
	if o == null:
		return
	_snd(SND_CLICK)
	sel_slot = s
	modifying = true
	_modify_sent = false
	sell = int(o["sell"]) == 1
	item = int(o["id"])
	qty = int(o["q"])
	price = int(o["p"])
	screen = "setup"
	_ask_price()
	_redraw()


func _go_home() -> void :
	_snd(SND_CLICK)
	screen = "home"
	modifying = false
	_end_search()
	_redraw()


func _set_qty(n: int) -> void :
	n = clampi(n, 1, 2147483647)
	_plop(n, qty)
	qty = n
	_redraw()


func _set_price(n: int) -> void :
	n = clampi(n, 1, 2147483647)
	_plop(n, price)
	price = n
	_redraw()


func _plop(now: int, was: int) -> void :
	if now != was:
		_snd(SND_UP if now > was else SND_DOWN)


func _snd(id: int) -> void :
	var sfx = main.get("sfx")
	if sfx != null:
		sfx.play_ui(id)


func _qty_button(l: String) -> void :
	match l:
		"+1": _set_qty(qty + 1 if qty > 1 else 2)
		"+10": _set_qty(qty + 10 if qty > 1 else 10)
		"+100": _set_qty(qty + 100 if qty > 1 else 100)
		"+1K": _set_qty(qty + 1000 if qty > 1 else 1000)
		"All":
			var held: = 0
			if modifying and slots.has(sel_slot):
				held = int(slots[sel_slot]["q"])
			_set_qty(maxi(1, held + _carried(item) + (_carried(_other_form(item)) if _other_form(item) > 0 else 0)))
		"...":
			_snd(SND_CLICK)
			main.chat.prompt("How many do you wish to %s?" % ("sell" if sell else "buy"), func(t: String):
				var n: = Trade._amount(t)
				if n > 0:
					_set_qty(n), 12)



func _other_form(id: int) -> int:
	var m = main.items_ui.meta.get(id)
	if m != null and m.has("c"):
		return int(m["c"])
	for k in main.items_ui.meta:
		var o = main.items_ui.meta[k]
		if o.has("c") and int(o["c"]) == id:
			return int(k)
	return -1


func _ask_price_entry() -> void :
	_snd(SND_CLICK)
	main.chat.prompt("Set a price for each item:", func(t: String):
		var n: = Trade._amount(t)
		if n > 0:
			_set_price(n), 14)




func _ask_search() -> void :
	_search = []
	main.chat.search("What would you like to buy?", func(t: String):
		if t.length() >= 2:
			main.net.send_line("ge search %s" % t.left(40))
		else:
			_search = []
			_fill_results(), func(_t: String):
		if not _search.is_empty():
			_pick(int(_search[0])))



func _fill_results() -> void :
	var area: Control = main.chat.search_area
	if area == null or not area.visible:
		return
	for c in area.get_children():
		area.remove_child(c)
		c.queue_free()
	var pane: = ScrollContainer.new()
	pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pane.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.add_child(pane)
	var grid: = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 0)
	pane.add_child(grid)
	var w: = floorf((area.size.x - 20.0) / 3.0)
	for raw_id in _search:
		var id: = int(raw_id)
		var cell: = Control.new()
		cell.custom_minimum_size = Vector2(w, 32)
		cell.clip_contents = true
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.tooltip_text = main.items_ui.item_name(id)
		var icon: = TextureRect.new()
		icon.texture = main.items_ui.icon_for(id, 1)
		icon.position = Vector2(0, 0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_meta("glass_skip", true)
		cell.add_child(icon)
		var nm: = Win.label(main.items_ui.item_name(id), Rect2(36, 0, w - 36, 32), Color(0, 0, 0), "p12", 16)
		nm.label_settings.shadow_color = Color(0, 0, 0, 0)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nm.clip_text = true
		_trim(nm, w - 36.0)
		nm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		nm.offset_left = 36
		cell.add_child(nm)
		cell.mouse_entered.connect( func(): nm.label_settings.font_color = Color8(255, 255, 255))
		cell.mouse_exited.connect( func(): nm.label_settings.font_color = Color(0, 0, 0))
		cell.gui_input.connect( func(ev):
			if _clicked(ev):
				main.chat.stop_typing()
				_pick(id))
		grid.add_child(cell)


func _pick(id: int) -> void :
	_snd(SND_CLICK)
	_search = []
	item = id
	qty = 1
	price = 1
	_ask_price()
	_redraw()


func _confirm() -> void :
	if item <= 0:
		return
	if modifying:
		_modify_sent = true
		main.net.send_line("ge modify %d %d %d" % [sel_slot, qty, price])
		return
	main.net.send_line("ge place %d %s %d %d %d" % [sel_slot, "sell" if sell else "buy", item, qty, price])




func _collect_ops(id: int, n: int) -> Array:
	var ops: Array = [["Collect", "items"]]
	if id != 995 and _other_form(id) > 0:
		ops = [["Collect-item", "items"], ["Collect-note", "notes"]] if n == 1 else [["Collect-notes", "notes"], ["Collect-items", "items"]]
	ops.append(["Bank", "bank"])
	return ops



func _collect_click(ev: InputEvent, id: int, n: int, part: String) -> void :
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]):
		return
	get_viewport().set_input_as_handled()
	var ops: = _collect_ops(id, n)
	if ev.button_index == MOUSE_BUTTON_LEFT:
		_collect_part(ops[0][1], part)
		return
	var nm: String = main.items_ui.menu_name(id)
	var opts: Array = []
	for op in ops:
		var mode: String = op[1]
		opts.append([op[0], nm, func(): _collect_part(mode, part)])
	opts.append(["Examine", nm, func(): main.chat.add_message(main.items_ui._examine_text(id), 0)])
	main.items_ui._open_menu(opts)


func _collect_part(mode: String, part: String) -> void :
	main.net.send_line("ge collect %d %s %s" % [sel_slot, mode, part])



func _collect_all(where: String) -> void :
	for s in slots:
		var o: Dictionary = slots[s]
		if int(o["ci"]) > 0 or int(o["cc"]) > 0:
			main.net.send_line("ge collect %d%s" % [s, where])


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

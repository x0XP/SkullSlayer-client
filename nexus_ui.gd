extends Control










const Polished: = preload("res://polished_ui.gd")
const Win: = preload("res://osrs_window.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = Vector2(660, 430)
const SIZE_MENU: = SIZE
const SIZE_CONFIG: = SIZE
const CARD: = Vector2(146, 146)
const KEYS: = "123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const GREEN: = Color8(0, 255, 0)

var main
var _msg: = {}
var _rows: Array = []
var keys: = preload("res://better_teleport_menu.gd").new()


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func is_open() -> bool:
	return visible


func close() -> void :
	visible = false



func on_nexus(msg: Dictionary) -> void :
	if msg.get("mode", "") == "close":
		close()
		return
	_msg = msg
	for c in get_children():
		c.free()
	var config: bool = msg.get("mode", "") == "config"
	Polished.frame(self, SIZE, "Portal Nexus Configuration" if config else "Portal Nexus", close, 382)
	if config:
		_build_config()
	else:
		_build_menu()
	var vp: = get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
	scale = Vector2(fit, fit)
	position = ((vp - SIZE * fit) * 0.5).round()
	visible = true


func _grid(rect: Rect2, columns: int) -> GridContainer:
	var scroll: = ScrollContainer.new()
	scroll.position = rect.position
	scroll.size = rect.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var g: = GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	scroll.add_child(g)
	return g


func _label(text: String, rect: Rect2, colour: Color, font: = "b12") -> Label:
	var l: = Win.label(text, rect, colour, font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l



func _card(parent: Control, title: String, sub: String, icon_id: int, on_click: Callable, title_colour: = Polished.ORANGE) -> Button:
	var card: = Button.new()
	card.custom_minimum_size = CARD
	card.focus_mode = Control.FOCUS_NONE
	card.tooltip_text = title
	Polished.button(card)
	card.pressed.connect(on_click)
	var icon: = TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2((CARD.x - 72) / 2, 6)
	icon.size = Vector2(72, 64)
	var items = main.items_ui if main != null and "items_ui" in main else null
	icon.texture = items.icon_for(icon_id, 1) if items != null and icon_id > 0 else null
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	card.add_child(_label(_two_lines(title, CARD.x - 12), Rect2(4, 72, CARD.x - 8, 40), title_colour))
	var s: = _label(sub, Rect2(4, 118, CARD.x - 8, 20), Polished.GOLD)
	s.clip_text = true
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	card.add_child(s)
	parent.add_child(card)
	return card


func _button(text: String, rect: Rect2, on_click: Callable) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	Polished.button(b)
	b.pressed.connect(on_click)
	add_child(b)
	return b


func _hint(text: String, width: float, colour: = Polished.ORANGE) -> Label:
	var h: = Win.label(text, Rect2(16, 389, width, 24), colour, "p12")
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.clip_text = true
	h.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(h)
	return h


func _build_menu() -> void :
	var scry: = int(_msg.get("scry", 0)) == 1
	var grid: = _grid(Rect2(16, 42, 628, 336), 4)
	_rows.clear()
	var slots: Array = _msg.get("slots", [])
	var left: = int(_msg.get("left", 0))
	keys.main = main
	keys.begin("telenexus")
	var mod: bool = keys.enabled()
	for i in slots.size():
		var s: Array = slots[i]
		var key: = KEYS[i] if i < KEYS.length() else ""
		var id: = int(s[0])
		_rows.append([key, id])
		var sub: = "Key %s" % key + (" · left click" if left == id else "")
		var title: = String(s[1])
		if mod:
			var readable: String = keys.alt_name(main.side, id)
			var parts: = ([] if readable == "" else ["(%s)" % title]) + ([] if left != id else ["left click"])
			sub = " · ".join(parts)
			if _too_wide(sub):
				sub = parts[0]
			title = title if readable == "" else readable
		var card: = _card(grid, title, sub, int(s[4]) if s.size() > 4 else -1, func(): _send("go %d" % id), GREEN if left == id else Polished.ORANGE)
		keys.add(card, i, String(s[1]), CARD.x, func(): _send("go %d" % id))
		if s.size() > 3 and int(s[2]) > 0:
			var alt: = int(s[2])
			var alt_card: = _card(grid, String(s[3]), "Alternate", int(s[5]) if s.size() > 5 else -1, func(): _send("go %d" % alt), GREEN if left == alt else Polished.ORANGE)
			keys.add(alt_card, -1, String(s[3]), CARD.x, func(): _send("go %d" % alt))
	_hint("No destinations yet: the owner adds them in Configuration." if slots.is_empty() else ("Pick a place to scry." if scry else "Pick a destination, or press its key."), 460, Polished.GOLD if scry else Polished.ORANGE)
	_button("Teleport mode" if scry else "Scry mode", Rect2(488, 388, 156, 26), func(): _send("scry"))


func _build_config() -> void :
	var slots: Array = _msg.get("slots", [])
	var left: = int(_msg.get("left", 0))
	add_child(_label("Slots (%d / %d)" % [slots.size(), int(_msg.get("max", 0))], Rect2(16, 40, 306, 18), Polished.GOLD))
	add_child(_label("Available", Rect2(338, 40, 306, 18), Polished.GOLD))
	var slot_grid: = _grid(Rect2(16, 60, 306, 318), 2)
	var add_grid: = _grid(Rect2(338, 60, 306, 318), 2)
	_drop(slot_grid, "add", func(id): _send("add %d" % id))
	_drop(slot_grid.get_parent(), "add", func(id): _send("add %d" % id))
	_drop(add_grid, "slot", func(id): _send("remove %d" % id))
	_drop(add_grid.get_parent(), "slot", func(id): _send("remove %d" % id))
	var names: = {}
	for s in slots:
		var id: = int(s[0])
		names[id] = String(s[1])
		var card: = _card(slot_grid, String(s[1]), "", int(s[4]) if s.size() > 4 else -1, func(): _send("left %d" % id), GREEN if left == id else Polished.ORANGE)
		card.tooltip_text = "Click or drag onto the left-click box: left click. Drag onto Available: remove."
		var rm: = Button.new()
		rm.text = "Remove"
		rm.position = Vector2(28, 116)
		rm.size = Vector2(CARD.x - 56, 24)
		rm.focus_mode = Control.FOCUS_NONE
		Polished.button(rm)
		rm.tooltip_text = "Remove without refunding the runes"
		rm.pressed.connect( func(): _send("remove %d" % id))
		card.add_child(rm)
		_drag(card, "slot", id, String(s[1]), "add", func(d): _send("add %d" % d))
	for a in _msg.get("add", []):
		var id: = int(a[0])
		var card: = _card(add_grid, String(a[1]), "Magic %d" % int(a[2]) if int(a[2]) > 0 else "Salts", int(a[3]) if a.size() > 3 else -1, func(): _send("add %d" % id))
		card.tooltip_text = "Click or drag onto Slots to add"
		_drag(card, "add", id, String(a[1]), "slot", func(d): _send("remove %d" % d))
	var box: = _hint("Left click: %s" % names.get(left, "none"), 300, GREEN if left > 0 else Polished.ORANGE)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.tooltip_text = "Drag a slot here to make it the left-click destination"
	_drop(box, "slot", func(id): _send("left %d" % id))
	_button("No left-click", Rect2(330, 388, 150, 26), func(): _send("left 0"))
	_button("Done", Rect2(494, 388, 150, 26), close)



func _drag(card: Control, kind: String, id: int, name: String, accepts: String, on_drop: Callable) -> void :
	var get_data: = func(_at: Vector2):
		card.set_drag_preview(Win.label(name, Rect2(0, 0, 160, 18), Polished.ORANGE, "b12"))
		return {"nexus": kind, "id": id}
	var can: = func(_at: Vector2, data) -> bool: return data is Dictionary and data.get("nexus", "") == accepts
	var drop: = func(_at: Vector2, data): on_drop.call(int(data["id"]))
	card.set_drag_forwarding(get_data, can, drop)
	card.set_meta("nexus_drag", [get_data, can, drop])



func _drop(target: Control, accepts: String, on_drop: Callable) -> void :
	var can: = func(_at: Vector2, data) -> bool: return data is Dictionary and data.get("nexus", "") == accepts
	var drop: = func(_at: Vector2, data): on_drop.call(int(data["id"]))
	target.set_drag_forwarding(Callable(), can, drop)
	target.set_meta("nexus_drag", [Callable(), can, drop])



func _too_wide(text: String) -> bool:
	return preload("res://ui_font.gd").get_font("b12").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > CARD.x - 8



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


func _send(what: String) -> void :
	main.net.send_line("nexus " + what)


func _input(event: InputEvent) -> void :
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
		return
	if _msg.get("mode", "") != "teleport":
		return
	if keys.enabled():
		if keys.key(event):
			get_viewport().set_input_as_handled()
		return
	var ch: = String.chr(event.unicode).to_upper()
	for r in _rows:
		if r[0] != "" and r[0] == ch:
			_send("go %d" % int(r[1]))
			get_viewport().set_input_as_handled()
			return

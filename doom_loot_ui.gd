extends "res://shop_ui.gd"






const Polished: = preload("res://polished_ui.gd")
const Bundle: = preload("res://asset_bundle.gd")
const W: = 368.0
const HOLE_H: = 270.0
const CLAIM_H: = 200.0
const LEFT: = 15.0
const WIDE: = 338.0
const LOOT_COLS: = 8
const CELL: = Vector2(36, 32)
const PITCH_L: = Vector2(40, 36)
const WHITE: = Color(1, 1, 1)
const BORDER_DARK: = Color("2e2b23")
const BORDER_LIGHT: = Color("726451")

var mode: = ""
var loot: Array = []
var _scroll_at: = 0


func _build() -> void :
	pass


func place(vp: Vector2) -> void :
	if root == null:
		return
	var f: = preload("res://window_fit.gd").fit(Vector2(W, _height()), vp)
	root.scale = Vector2(f["scale"], f["scale"])
	position = f["pos"]


func _height() -> float:
	return HOLE_H if mode == "hole" else CLAIM_H



func on_loot(msg: Dictionary) -> void :
	var next: = String(msg.get("mode", "close"))
	if next == "close":
		_hide()
		return
	_scroll_at = scroll.scroll_vertical if visible and next == mode and is_instance_valid(scroll) else 0
	var was: = mode if visible else ""
	mode = next
	loot = msg.get("items", [])
	_draw_window(int(msg.get("level", 0)), int(msg.get("value", 0)))
	visible = true
	if was != mode:
		place(get_viewport().get_visible_rect().size)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE



func close() -> void :
	if visible:
		command.emit("doomloot close")
		_hide()


func _draw_window(level: int, value: int) -> void :
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	var size_now: = Vector2(W, _height())
	root.size = size_now
	var caption: = "Doom of Mokhaiotl" if mode == "chest" else "Level %s Complete!" % _commas(level)
	title = Polished.frame(root, size_now, caption, close)

	if mode == "hole":
		root.add_child(_text("Earned Loot", Rect2(LEFT, 41, 88, 17), ORANGE, "b12"))
		root.add_child(_text("Leave now to claim your loot.", Rect2(LEFT + 92, 41, WIDE - 92, 17), WHITE, "p12"))
	else:
		root.add_child(_text("Claim Loot", Rect2(LEFT, 41, 80, 17), ORANGE, "b12"))
	_box(Rect2(LEFT, 59, WIDE, 99))
	scroll = ScrollContainer.new()
	scroll.position = Vector2(LEFT + 11, 69)
	scroll.size = Vector2(WIDE - 12, 68)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	preload("res://groups_ui.gd").style_scroll(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.custom_minimum_size = Vector2(LOOT_COLS * PITCH_L.x - 4, maxf(0.0, ceili(loot.size() / float(LOOT_COLS)) * PITCH_L.y - 4))
	scroll.add_child(grid)
	for n in loot.size():
		grid.add_child(_cell(int(loot[n][0]), int(loot[n][1]), Vector2(n % LOOT_COLS, n / LOOT_COLS) * PITCH_L))
	scroll.set_deferred("scroll_vertical", _scroll_at)
	var worth: = _text("Value: %s GP" % _commas(value), Rect2(LEFT + 4, 140, WIDE - 8, 17), WHITE, "p11")
	worth.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(worth)

	if mode == "hole":
		_stone("Claim & Leave", Rect2(LEFT + WIDE - 108, 160, 108, 30), "doomloot claim")
		root.add_child(_text("Delve Deeper", Rect2(LEFT, 197, 90, 17), ORANGE, "b12"))
		root.add_child(_text("Risk your loot for even greater rewards.", Rect2(LEFT + 92, 197, WIDE - 92, 17), WHITE, "p12"))
		_box(Rect2(LEFT, 215, WIDE, 43))
		_stone("Descend", Rect2(LEFT + (WIDE - 100) * 0.5, 222, 100, 30), "doomloot descend")
		return
	if mode == "claim":
		var leave: = _stone("Leave", Rect2(LEFT + (WIDE - 100) * 0.5, 160, 100, 30), "")
		leave.pressed.connect(close)
	_icon_button("bankbuttons_4", Rect2(LEFT + WIDE - 40, 160, 40, 30), "Take-all", "doomloot all")
	_icon_button("bankbuttons_5", Rect2(LEFT + WIDE - 85, 160, 40, 30), "Bank-all", "doomloot bank")



func _box(rect: Rect2) -> void :
	Classic.tile(root, "tradebacking_dark", rect)
	for i in 2:
		var edge: = ReferenceRect.new()
		edge.position = rect.position + Vector2(i, i)
		edge.size = rect.size - Vector2(i, i) * 2.0
		edge.border_color = BORDER_DARK if i == 0 else BORDER_LIGHT
		edge.border_width = 1.0
		edge.editor_only = false
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(edge)


func _text(text: String, rect: Rect2, colour: Color, font: String) -> Label:
	var l: = _label("", Rect2(rect.position, Vector2.ONE), colour, font, 12 if font == "p11" else 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.text = text
	l.size = rect.size
	return l


func _stone(text: String, rect: Rect2, line: String) -> Button:
	var b: = Button.new()
	Polished.button(b)
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if line != "":
		b.pressed.connect( func(): command.emit(line))
	root.add_child(b)
	return b



func _icon_button(sprite_name: String, rect: Rect2, tip: String, line: String) -> void :
	var b: = _stone("", rect, line)
	b.tooltip_text = tip
	b.set_meta("tip_name", tip)
	var img: Image = Bundle.image("res://assets/ui/bank/%s.png" % sprite_name)
	if img == null:
		return
	var icon: = TextureRect.new()
	icon.texture = ImageTexture.create_from_image(img)
	icon.position = ((rect.size - icon.texture.get_size()) * 0.5).floor()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)


func _cell(id: int, count: int, at: Vector2) -> Control:
	var cell: = Control.new()
	cell.position = at
	cell.size = CELL
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	cell.tooltip_text = "%s x %s" % [_item_name(id), _commas(count)] if count > 1 else _item_name(id)
	cell.set_meta("loot_item", id)
	cell.gui_input.connect( func(ev): _on_loot(ev, id))
	var icon: = TextureRect.new()
	icon.texture = items_ui.icon_for(id, count) if items_ui != null else null
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(icon)
	if count > 1:
		var shown: = "%dM" % (count / 1000000) if count >= 10000000 else ("%dK" % (count / 1000) if count >= 100000 else str(count))
		var colour: = Color(0, 1, 0.5) if count >= 10000000 else (WHITE if count >= 100000 else YELLOW)
		var cnt: = _label(shown, Rect2(0, -1, CELL.x, 14), colour, "p11", 12)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cell.add_child(cnt)
	return cell


func _on_loot(ev: InputEvent, id: int) -> void :
	if not (ev is InputEventMouseButton and ev.pressed) or items_ui == null:
		return
	var take: = func(n: int): command.emit("doomloot take %d %d" % [id, n])
	if ev.button_index == MOUSE_BUTTON_LEFT:
		if mode != "hole":
			take.call(1)
	elif ev.button_index == MOUSE_BUTTON_RIGHT:
		var nm: = _item_name(id)
		var options: = []
		if mode != "hole":
			options = [["Take", nm, func(): take.call(1)], ["Take-5", nm, func(): take.call(5)], ["Take-All", nm, func(): take.call(0)], 
				["Take-X", nm, func(): _ask_take(id)]]
		options.append(["Examine", nm, func(): items_ui.examine.emit(items_ui._examine_text(id))])
		items_ui._open_menu(options)


func _ask_take(id: int) -> void :
	if not ask.is_valid():
		return
	ask.call("Enter amount:", func(t: String):
		var n: int = load("res://trade_ui.gd")._amount(t)
		if n > 0:
			command.emit("doomloot take %d %d" % [id, n]), 12)

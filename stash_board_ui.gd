extends "res://shop_ui.gd"






const TIERS: = ["Beginner", "Easy", "Medium", "Hard", "Elite", "Master"]
const TIER_IDS: = [0, 1, 2, 3, 4, 5]
const SCROLLS: = [23182, 2677, 2801, 2722, 12073, 19835]
const TAB_STEP: = 71
const WINDOW_SIZE: = Vector2(660, 430)
const LIST: = Rect2(16, 82, 636, 288)
const CARD: = Vector2(96, 96)
const SPRITES: = "res://assets/ui/sprites/"
const BADGE: = {"filled": "checkbox_2.png", "built": "checkbox_0.png", "unbuilt": "checkbox_1.png"}
const WHITE: = Color(1.0, 1.0, 1.0)
const GREY_TEXT: = Color8(150, 140, 120)

var units: Array = []
var tab: = 0
var _tab_buttons: Array = []
var _tab_counts: Array = []
var _cards: GridContainer
var _summary: HBoxContainer
var _hint: Label
var _badges: = {}


func _build() -> void :
	root.size = WINDOW_SIZE
	title = preload("res://polished_ui.gd").frame(root, WINDOW_SIZE, "STASH Units", close, 382)
	_tiles = {"grey": _button_style("grey"), "red": _button_style("red")}
	_summary = HBoxContainer.new()
	_summary.position = Vector2(16, 40)
	_summary.size = Vector2(200, 28)
	_summary.add_theme_constant_override("separation", 6)
	root.add_child(_summary)
	for i in TIERS.size():
		var b: = Button.new()
		b.position = Vector2(226 + i * TAB_STEP, 40)
		b.size = Vector2(TAB_STEP - 5, 30)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "%s STASH units" % TIERS[i]
		preload("res://polished_ui.gd").button(b)
		var icon: = _icon(SCROLLS[i], Rect2(3, 2, 24, 26))
		b.add_child(icon)
		var count: = _label("", Rect2(26, 6, TAB_STEP - 33, 18), ORANGE, "p11", 14)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(count)
		b.pressed.connect( func():
			tab = i
			_refresh())
		root.add_child(b)
		_tab_buttons.append(b)
		_tab_counts.append(count)
	scroll = ScrollContainer.new()
	scroll.position = LIST.position
	scroll.size = LIST.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_cards = GridContainer.new()
	_cards.columns = 6
	_cards.add_theme_constant_override("h_separation", 8)
	_cards.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_cards)
	_hint = _label("Build a unit at its emote spot with a hammer, a saw, planks and nails.", Rect2(16, 389, 628, 24), ORANGE)
	root.add_child(_hint)


func place(vp: Vector2) -> void :
	var k: = preload("res://ui_scale.gd").window(vp, WINDOW_SIZE)
	root.scale = Vector2.ONE * k
	position = ((vp - WINDOW_SIZE * k) / 2).round()



func on_board(msg: Dictionary) -> void :
	units = msg.get("units", [])
	if not visible:
		visible = true
		tab = 0
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		scroll.scroll_vertical = 0
	_refresh()


func close() -> void :
	_hide()


func _icon(item: int, rect: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = rect.position
	t.size = rect.size
	t.texture = items_ui.icon_for(item, 1) if items_ui != null else null
	return t


func _badge(file: String, rect: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = rect.position
	t.size = rect.size
	if not _badges.has(file):
		var img: Image = preload("res://asset_bundle.gd").image(SPRITES + file)
		_badges[file] = ImageTexture.create_from_image(img) if img != null else null
	t.texture = _badges[file]
	return t


func _state(u: Array) -> String:
	return "filled" if int(u[3]) == 1 else ("built" if int(u[2]) == 1 else "unbuilt")


func _refresh() -> void :
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	for child in _summary.get_children():
		_summary.remove_child(child)
		child.queue_free()
	var counts: = {"filled": 0, "built": 0, "unbuilt": 0}
	for i in TIERS.size():
		var mine: = units.filter( func(u): return int(u[0]) == TIER_IDS[i])
		var built: = mine.filter( func(u): return int(u[2]) == 1).size()
		_tab_counts[i].text = "%d/%d" % [built, mine.size()]
		_tab_buttons[i].add_theme_stylebox_override("normal", _tiles["red" if i == tab else "grey"])
		_tab_buttons[i].add_theme_stylebox_override("hover", _tiles["red" if i == tab else "grey"])
		_tab_buttons[i].add_theme_stylebox_override("pressed", _tiles["red"])
	for u in units:
		if int(u[0]) == TIER_IDS[tab]:
			counts[_state(u)] += 1
			_card(u)
	for state in ["filled", "built", "unbuilt"]:
		var holder: = Control.new()
		holder.custom_minimum_size = Vector2(58, 28)
		holder.tooltip_text = {"filled": "Filled", "built": "Built, empty", "unbuilt": "Not built"}[state]
		holder.add_child(_badge(BADGE[state], Rect2(0, 3, 22, 22)))
		holder.add_child(_label(str(counts[state]), Rect2(24, 5, 34, 18), WHITE if state != "unbuilt" else GREY_TEXT, "p12", 16))
		_summary.add_child(holder)


class UnitCard extends Button:
	var lines: Array = []
	func _make_custom_tooltip(_text: String) -> Object:
		var box: = VBoxContainer.new()
		for l in lines:
			var line: Control = preload("res://skin_tooltip.gd").tip(str(l[0]), l[1], 260)
			line.set_meta("no_pixel_aa", true)
			line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			line.add_theme_font_override("font", preload("res://ui_font.gd").get_font("p12"))
			line.add_theme_font_size_override("font_size", 16)
			line.add_theme_color_override("font_shadow_color", Color.BLACK)
			line.add_theme_constant_override("shadow_offset_x", 1)
			line.add_theme_constant_override("shadow_offset_y", 1)
			box.add_child(line)
		return box



func _card(u: Array) -> void :
	var state: = _state(u)
	var card: = UnitCard.new()
	card.custom_minimum_size = CARD
	card.focus_mode = Control.FOCUS_NONE
	card.tooltip_text = " "
	preload("res://polished_ui.gd").button(card, state == "filled")
	var items: Array = u[4]
	var shown: = mini(items.size(), 4)
	for k in shown:
		var at: = Vector2(10 + (k % 2) * 38, 24 + (k / 2) * 34) if shown > 1 else Vector2(26, 30)
		card.add_child(_icon(int(items[k]), Rect2(at, Vector2(36, 32) if shown > 1 else Vector2(44, 40))))
	if items.size() > 4:
		var more: = _label("+%d" % (items.size() - 4), Rect2(58, 74, 32, 16), ORANGE, "p11", 14)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		card.add_child(more)
	card.add_child(_badge(BADGE[state], Rect2(CARD.x - 24, 4, 20, 20)))
	if state == "unbuilt":
		card.modulate = Color(0.62, 0.62, 0.62)
	card.lines.append([str(u[5]), preload("res://polished_ui.gd").GOLD])
	for id in items:
		card.lines.append([items_ui.item_name(int(id)) if items_ui != null else str(id), WHITE])
	card.lines.append([{"filled": "Filled", "built": "Built, empty", "unbuilt": "Not built"}[state], ORANGE])
	_cards.add_child(card)

extends Control




const Polished: = preload("res://polished_ui.gd")
const Win: = preload("res://osrs_window.gd")
const US: = preload("res://ui_scale.gd")
const Chathead: = preload("res://chathead.gd")
const SIZE: = Vector2(660, 430)
const GRID: = Rect2(16, 42, 628, 336)
const CARD: = Vector2(146, 146)

var main
var _msg: = {}
var _cards: GridContainer
var keys: = preload("res://better_teleport_menu.gd").new()


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 81
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func is_open() -> bool:
	return visible


func close() -> void :
	visible = false



func on_menu(msg: Dictionary) -> void :
	if msg.get("close", false):
		close()
		return
	_msg = msg
	for c in get_children():
		c.free()
	Polished.frame(self, SIZE, String(msg.get("title", "")), close, 382)
	var scroll: = ScrollContainer.new()
	scroll.position = GRID.position
	scroll.size = GRID.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_cards = GridContainer.new()
	_cards.columns = 4
	_cards.add_theme_constant_override("h_separation", 8)
	_cards.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_cards)
	var cards: Array = msg.get("cards", [])
	keys.main = main
	keys.begin(String(msg.get("title", "")))
	for i in cards.size():
		_card(i, cards[i])
	var hint: = Win.label(String(msg.get("hint", "")), Rect2(16, 389, 628, 24), Polished.ORANGE, "p12")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint.clip_text = true
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(hint)
	var vp: = get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / SIZE.x, (vp.y - 16) / SIZE.y))
	scale = Vector2(fit, fit)
	position = ((vp - SIZE * fit) * 0.5).round()
	visible = true


func _card(index: int, c: Array) -> void :
	var card: = Button.new()
	card.custom_minimum_size = CARD
	card.focus_mode = Control.FOCUS_NONE
	card.tooltip_text = String(c[0]) + ("\n" + String(c[1]) if String(c[1]) != "" else "")
	Polished.button(card)
	card.pressed.connect( func(): main.net.send_line("cardpick %d %d" % [int(_msg.get("id", 0)), index]))
	keys.add(card, index, String(c[0]), CARD.x, func(): main.net.send_line("cardpick %d %d" % [int(_msg.get("id", 0)), index]))
	var icon: = TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

	icon.position = Vector2((CARD.x - 72) / 2, 6)
	icon.size = Vector2(72, 64)
	var items = main.items_ui if main != null and "items_ui" in main else null
	icon.texture = items.icon_for(int(c[2]), 1) if items != null and int(c[2]) > 0 else null
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


	var key: = String(c[3]) if c.size() > 3 else ""
	var art: Texture2D = null
	if key.begins_with("map:"):
		art = _map_piece(key.trim_prefix("map:").split(","))
	elif key != "":
		art = preload("res://activity_art.gd").texture(key)
	if art != null:
		icon.texture = art
		icon.position = Vector2(6, 6)
		icon.size = Vector2(CARD.x - 12, 64)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if art.get_height() <= 64:
			icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	if int(c[2]) < 0:
		var head: Control = Chathead.make( - int(c[2]), -1, 1, 64)
		if head != null:
			head.position = Vector2((CARD.x - 64) / 2, 6)
			head.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(head)
	var name_label: = Win.label(_two_lines(String(c[0]), CARD.x - 24), Rect2(4, 72, CARD.x - 8, 40), Polished.ORANGE, "b12")
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(name_label)
	var sub: = Win.label(String(c[1]), Rect2(4, 118, CARD.x - 8, 20), Polished.GOLD, "b12")
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(sub)
	_cards.add_child(card)



func _map_piece(at: PackedStringArray) -> Texture2D:
	const Data: = preload("res://world_map_data.gd")
	if at.size() < 2 or not Data.load_map():
		return null
	var area: = Rect2i(int(at[0]) * 4 - 134, - int(at[1]) * 4 - 66, 268, 128)
	var out: = Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	out.fill(Color.BLACK)
	var any: = false
	for sx in range(floori(area.position.x / 256.0), floori((area.end.x - 1) / 256.0) + 1):
		for sy in range(floori(area.position.y / 256.0), floori((area.end.y - 1) / 256.0) + 1):
			var tex: = Data.square(Vector2i(sx, - sy - 1), true)
			if tex == null:
				continue
			var img: = tex.get_image()
			img.convert(Image.FORMAT_RGBA8)
			out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(sx, sy) * 256 - area.position)
			any = true
	return ImageTexture.create_from_image(out) if any else null



func _two_lines(text: String, width: float) -> String:
	var font: = preload("res://ui_font.gd").get_font("b12")
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= width:
		return text
	var words: = text.split(" ")
	for cut in range(words.size() - 1, 0, -1):
		var first: = " ".join(words.slice(0, cut))
		if font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= width:
			var second: = " ".join(words.slice(cut))
			if font.get_string_size(second, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > width:
				while second != "" and font.get_string_size(second + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > width:
					second = second.left(-1).strip_edges()
				second += "..."
			return first + "\n" + second
	return text


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif visible and keys.key(event):
		get_viewport().set_input_as_handled()

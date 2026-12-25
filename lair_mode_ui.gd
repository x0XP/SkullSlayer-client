extends RefCounted






const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Art: = preload("res://activity_art.gd")
const Bundle: = preload("res://asset_bundle.gd")
const Chathead: = preload("res://chathead.gd")
const US: = preload("res://ui_scale.gd")
const W: = 420.0
const PIC: = 112.0
const PAD: = 14.0
const TOP: = 40.0
const GAP: = 6.0
const FOOT: = 40.0
const COL_W: = 230.0
const ROWS: = 6
const CARD: = Vector2(128, 120)
const CARD_PIC: = 78.0
const WHITE: = Color(1, 1, 1)
const ICON: = Vector2(36, 32)
const ICON_GAP: = 4.0






static func build(win: Control, m: Dictionary, clean: Callable, answer: Callable, cancel: Callable) -> void :
	for c in win.get_children():
		c.free()
	var opts: Array = m.get("opts", [])
	var icons: Array = m.get("icons", [])
	var places: Array = m.get("places", [])
	var menu: = String(m.get("look", "")) == "menu"
	var cancel_at: = -1
	for i in opts.size():
		if String(opts[i]).strip_edges().to_lower() == "cancel":
			cancel_at = i
	var shown: = []
	for i in opts.size():
		if i != cancel_at:
			shown.append(i)
	var cards: = shown.size() > 0
	for i in shown:
		if i >= places.size() or Art.texture(String(places[i]), true) == null:
			cards = false
	var art: = String(m.get("art", ""))
	var pet: = art.begins_with("pet:")
	var tex: Texture2D = (preload("res://cosmetics_fx.gd").pet_card("npc:" + art.get_slice(":", 1)) if pet else Art.texture(art)) if art != "" else null
	var obj: = int(m.get("obj", -1)) if menu and tex == null else -1
	if obj >= 0:
		var img: Image = Bundle.image("res://assets/ui/items/%d.png" % obj)
		tex = ImageTexture.create_from_image(img) if img != null else null
		if tex == null:
			obj = -1
	var npc: = int(m.get("npc", -1)) if menu and tex == null else -1
	var has_pic: = tex != null or npc >= 0
	var cols: = 1
	if cards:
		cols = clampi(int(ceil(sqrt(shown.size() * 1.3))), 2, 5)
	elif shown.size() > ROWS:
		cols = 2 if shown.size() <= ROWS * 2 else 3
	var x: = PAD * 2 + PIC if has_pic else PAD * 2
	var area: = W - PAD - x if has_pic else W - 2.0 * x
	if cards:
		area = cols * CARD.x + (cols - 1) * GAP
	elif cols > 1:
		area = cols * COL_W + (cols - 1) * GAP
	var width: = x + area + (PAD if has_pic else x)
	var col_w: = (area - (cols - 1) * GAP) / cols
	var font: = Win.UiFont.get_font("p12")
	var bold: = Win.UiFont.get_font("b12")
	var caption: = String(m.get("caption", ""))
	if caption == "" and menu:
		caption = String(m.get("name", ""))
	var question: = String(clean.call(String(m.get("title", ""))))
	if caption == "" and menu:
		caption = question
	if menu and (question.to_lower() == caption.to_lower() or question.to_lower() == "select an option"):
		question = ""
	var q_h: = maxf(18.0, font.get_multiline_string_size(question, HORIZONTAL_ALIGNMENT_CENTER, area, 16).y + 2.0) if question != "" else 0.0
	var top: = TOP + q_h + (8.0 if question != "" else 0.0)
	var heights: = []
	for r in int(ceil(shown.size() / float(cols))):
		var h: = CARD.y if cards else 34.0
		for c in cols:
			var k: = r * cols + c
			if k >= shown.size():
				break
			var i: int = shown[k]
			var text: = "%d. %s" % [i + 1, String(clean.call(String(opts[i])))]
			if cards:
				h = maxf(h, CARD_PIC + 12.0 + bold.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 12.0, 16).y + 6.0)
			else:
				var bh: = maxf(34.0, bold.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, col_w - 16.0, 16).y + 14.0)
				if _icons_of(icons, i).size() > 0:
					bh += ICON.y + 4.0
				h = maxf(h, bh)
		heights.append(h)
	var y: = top
	for h in heights:
		y += h + GAP
	var body: = maxf(y - GAP, TOP + PIC if has_pic else 0.0) + 10.0
	var size: = Vector2(width, body + FOOT)

	win.top_level = true
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.size = size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.z_index = 80
	Polished.frame(win, size, caption if caption != "" else ("Choose an option" if menu else "Choose your fight"), cancel, body)

	if tex != null:
		_picture(win, tex, obj >= 0, pet)
	elif npc >= 0:
		_head(win, npc)
	if question != "":
		win.add_child(_wrapped(question, Rect2(x, TOP, area, q_h), "p12"))
	y = top
	for k in shown.size():
		var r: = k / cols
		var i: int = shown[k]
		var at: = Vector2(x + (k % cols) * (col_w + GAP), y)
		var text: = "%d. %s" % [i + 1, String(clean.call(String(opts[i])))]
		var rect: = Rect2(at, Vector2(col_w, heights[r]))
		var b: = _card(text, rect, i + 1, answer, Art.texture(String(places[i]), true)) if cards else _button(text, rect, i + 1, answer, _icons_of(icons, i))
		win.add_child(b)
		if k % cols == cols - 1 or k == shown.size() - 1:
			y += heights[r] + GAP
	if cancel_at >= 0:
		win.add_child(_button("%d. Cancel" % (cancel_at + 1), Rect2((width - 110.0) * 0.5, body + 7.0, 110.0, 26.0), cancel_at + 1, answer))

	var vp: = win.get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / size.x, (vp.y - 16) / size.y))
	win.scale = Vector2(fit, fit)
	win.position = ((vp - size * fit) * 0.5).round()
	win.visible = true



static func _well(win: Control) -> void :
	var well: = Panel.new()
	well.position = Vector2(PAD - 3, TOP - 3)
	well.size = Vector2(PIC + 6, PIC + 6)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(well)



static func _picture(win: Control, tex: Texture2D, sprite: = false, pixel: = false) -> void :
	_well(win)
	var pic: = TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = tex
	pic.position = Vector2(PAD, TOP)
	pic.size = Vector2(PIC, PIC)
	if sprite:
		pic.size = ICON * 2.0
		pic.position = Vector2(PAD, TOP) + (Vector2(PIC, PIC) - pic.size) * 0.5
	elif pixel:
		pic.size = Vector2(96, 96)
		pic.position = Vector2(PAD, TOP) + (Vector2(PIC, PIC) - pic.size) * 0.5
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if sprite or pixel else CanvasItem.TEXTURE_FILTER_LINEAR
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(pic)



static func _head(win: Control, npc: int) -> void :
	_well(win)
	var head: Control = Chathead.make(npc, -1, 1, int(PIC))
	if head == null:
		return
	head.position = Vector2(PAD, TOP)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(head)



static func _icons_of(icons: Array, i: int) -> Array:
	return icons[i] if i < icons.size() and icons[i] is Array else []



static func _card(text: String, rect: Rect2, n: int, answer: Callable, tex: Texture2D) -> Button:
	var b: = Button.new()
	Polished.button(b)
	b.position = rect.position
	b.size = rect.size
	var well: = Panel.new()
	well.position = Vector2(4, 4)
	well.size = Vector2(rect.size.x - 8, CARD_PIC + 2)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(well)
	var pic: = TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture = tex
	pic.position = Vector2(5, 5)
	pic.size = Vector2(rect.size.x - 10, CARD_PIC)
	pic.clip_contents = true
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var words: = _wrapped(text, Rect2(6, CARD_PIC + 8, rect.size.x - 12, rect.size.y - CARD_PIC - 12), "b12")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(words)
	b.mouse_entered.connect( func(): words.label_settings.font_color = Polished.GOLD)
	b.mouse_exited.connect( func(): words.label_settings.font_color = Polished.ORANGE)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "%d. %s" % [n, text] if n <= 9 else text
	b.set_meta("n", n)
	b.pressed.connect(answer.bind(n))
	return b




static func _button(text: String, rect: Rect2, n: int, answer: Callable, items: Array = []) -> Button:
	var b: = Button.new()
	Polished.button(b)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.text = text
	b.position = rect.position
	b.size = rect.size
	if items.size() > 0:
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_shadow_color"]:
			b.add_theme_color_override(c, Color(0, 0, 0, 0))
		var words: = _wrapped(text, Rect2(8, 4, rect.size.x - 16, rect.size.y - ICON.y - 10), "b12")
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(words)
		b.mouse_entered.connect( func(): words.label_settings.font_color = Polished.GOLD)
		b.mouse_exited.connect( func(): words.label_settings.font_color = Polished.ORANGE)
		var row: = items.size() * ICON.x + (items.size() - 1) * ICON_GAP
		var ix: = (rect.size.x - row) * 0.5
		for id in items:
			var img: Image = Bundle.image("res://assets/ui/items/%d.png" % int(id))
			if img == null:
				continue
			var pic: = TextureRect.new()
			pic.texture = ImageTexture.create_from_image(img)
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			pic.position = Vector2(ix, rect.size.y - ICON.y - 5)
			pic.size = ICON
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(pic)
			ix += ICON.x + ICON_GAP
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "%d. %s" % [n, text] if n <= 9 else text
	b.set_meta("n", n)
	b.pressed.connect(answer.bind(n))
	return b



static func _wrapped(text: String, rect: Rect2, font: String) -> Label:
	var l: = Win.label("", Rect2(rect.position, Vector2.ONE), Polished.ORANGE, font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(rect.size.x, 0)
	l.text = text
	l.size = rect.size
	return l

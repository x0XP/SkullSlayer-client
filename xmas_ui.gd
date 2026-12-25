extends CanvasLayer







signal closed

const Polished: = preload("res://polished_ui.gd")
const Win: = preload("res://osrs_window.gd")
const UiStyle: = preload("res://ui_style.gd")
const MainMenu: = preload("res://main_menu.gd")
const US: = preload("res://ui_scale.gd")
const Bundle: = preload("res://asset_bundle.gd")
const BANNER: = "res://assets/menu/xmas_banner.png"
const HAT: = 1050
const CRACKER: = 60080
const PRESENTS: = [60081, 60082, 60083, 60084, 60085]
const LINES: = ["It's the festive season", "at the Bastion in Skull Slayer!"]
const EYEBROW: = "FESTIVE SEASON"
const CARDS: = [["FREE GIFTS", "Enjoy 5 free gifts on us."], 
	["CRACKERS", "Also look out for crackers that may randomly drop from skilling and fighting in the world."]]
const BUTTON: = "Thanks, Merry Christmas!"

const TIP: = "Tip: not a fan of the snow? Pick a weather in Settings > Graphics > World."
const W: = 520.0
const PAD: = 14.0
const TOP: = 40.0
const PIC: = Vector2(486, 240)
const WORDS: = Rect2(20, 80, 300, 82)
const WELL_H: = 72.0
const CARD_GAP: = 8.0
const BTN: = Vector2(220, 30)

var main: Node
var win: Control
var labels: Array = []
var view: = Vector2.ZERO
var _pending: = false
var _wait: = 0.0


func _ready() -> void :
	layer = 114
	_ensure()


func _ensure() -> void :
	if win == null:
		win = Control.new()
		win.visible = false
		add_child(win)


func is_open() -> bool:
	return win != null and win.visible



func request() -> void :
	_pending = true
	_wait = 0.4


func _process(delta: float) -> void :
	if not _pending:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	if main != null and ((main.menu != null and main.menu.visible) or (main.welcome != null and main.welcome.is_open())
			or (main.new_options != null and main.new_options.is_open())):
		return
	_pending = false
	open()


func open() -> void :
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void :
	if not is_open():
		return
	win.visible = false
	closed.emit()


func _input(event: InputEvent) -> void :
	if is_open() and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
		close()
		get_viewport().set_input_as_handled()


func _icon(id: int) -> Texture2D:
	var img: = Bundle.image("res://assets/ui/items/%d.png" % id)
	return ImageTexture.create_from_image(img) if img != null else null


func _pic(tex: Texture2D, r: Rect2, filter: = CanvasItem.TEXTURE_FILTER_NEAREST) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = filter
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(t)
	return t


func _text(text: String, r: Rect2, col: Color, font: String, size: int, align: = HORIZONTAL_ALIGNMENT_CENTER, wrap: = false) -> Label:


	var l: = Label.new()
	l.set_meta("no_pixel_aa", true)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s: = LabelSettings.new()
	s.font = Win.UiFont.get_font(font)
	s.font_size = size
	s.font_color = col
	s.shadow_color = Color(0, 0, 0)
	s.shadow_offset = Vector2(1, 1)
	l.label_settings = s
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	else:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = text
	l.position = r.position
	l.size = r.size
	l.set_meta("box", r)
	win.add_child(l)
	labels.append(l)
	return l


func _well(r: Rect2, recessed: bool) -> void :
	var p: = Panel.new()
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel", Polished.box(false, recessed, false, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(p)


func _build() -> void :
	_ensure()
	for c in win.get_children():
		win.remove_child(c)
		c.queue_free()
	labels.clear()

	var pic: = Rect2(PAD, TOP, PIC.x + 6.0, PIC.y + 6.0)
	_well(pic, true)
	var at: = pic.position + Vector2(3, 3)
	var banner: = Bundle.image(BANNER)
	if banner != null:
		_pic(ImageTexture.create_from_image(banner), Rect2(at, PIC), CanvasItem.TEXTURE_FILTER_LINEAR)
	var wx: = at.x + WORDS.position.x
	var wy: = at.y + WORDS.position.y
	_pic(_icon(HAT), Rect2(wx, wy, 36, 32))
	_text(EYEBROW, Rect2(wx + 42, wy, WORDS.size.x - 42, 32), Polished.GOLD, "p11", 12, HORIZONTAL_ALIGNMENT_LEFT)
	var rule: = ColorRect.new()
	rule.color = Color(0.83, 0.68, 0.25, 0.85)
	rule.position = Vector2(wx, wy + 36)
	rule.size = Vector2(150, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(rule)
	for i in LINES.size():
		_text(LINES[i], Rect2(wx, wy + 42 + i * 20, WORDS.size.x, 20), Color.WHITE, "b12", 16, HORIZONTAL_ALIGNMENT_LEFT)

	var cy: = pic.end.y + 10.0
	var cw: = (W - 2.0 * PAD - CARD_GAP) * 0.5
	var ch: = 8.0 + WELL_H + 6.0 + 20.0 + 3.0 * 14.0 + 8.0
	for i in CARDS.size():
		var cx: = PAD + i * (cw + CARD_GAP)
		_well(Rect2(cx, cy, cw, ch), false)
		var well: = Rect2(cx + 8, cy + 8, cw - 16, WELL_H)
		_well(well, true)
		if i == 0:
			for j in PRESENTS.size():
				var px: = well.position.x + well.size.x * (j + 0.5) / PRESENTS.size()
				_pic(_icon(PRESENTS[j]), Rect2(px - 18, well.position.y + (WELL_H - 32) * 0.5, 36, 32))
		else:
			_pic(_icon(CRACKER), Rect2(well.get_center().x - 36, well.position.y + (WELL_H - 64) * 0.5, 72, 64))
		_text(CARDS[i][0], Rect2(cx + 8, well.end.y + 6, cw - 16, 20), Polished.ORANGE, "b12", 16)
		_text(CARDS[i][1], Rect2(cx + 12, well.end.y + 26, cw - 24, 3 * 14), UiStyle.TEXT, "p11", 12, HORIZONTAL_ALIGNMENT_CENTER, true)

	_text(TIP, Rect2(PAD, cy + ch + 6.0, W - 2.0 * PAD, 14), UiStyle.MUTED, "p11", 12)
	var foot: = cy + ch + 26.0
	var size: = Vector2(W, foot + BTN.y + 18.0)
	var go: = MainMenu.Plate.new()
	go.polished = true
	go.go = true
	go.title = BUTTON
	go.s = 0.5
	go.title_cap = 16
	go.position = Vector2((W - BTN.x) * 0.5, foot + 9.0)
	go.size = BTN
	go.pressed.connect(close)
	win.add_child(go)
	win.top_level = true
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.size = size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	var cap: = Polished.frame(win, size, "Merry Christmas!", close, foot, false)
	labels.append(cap)
	win.move_child(win.get_child(win.get_child_count() - 3), 0)
	var vp: = view if view != Vector2.ZERO else win.get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / size.x, (vp.y - 16) / size.y))
	win.scale = Vector2(fit, fit)
	win.position = ((vp - size * fit) * 0.5).round()
	win.visible = true

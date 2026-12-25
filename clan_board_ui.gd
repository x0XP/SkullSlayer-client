extends Control





const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const Bundle: = preload("res://asset_bundle.gd")
const SIZE: = Vector2(600, 440)

const PIC: = 56
const ADVERT_MAX: = 80

const INTERESTS: = ["F2P", "Newbie-friendly", "Socialising", "Diversity", "Pure", "PvP", "Boss-hunting", "Raiding", "Slayer", "Skilling", 
	"Role-playing", "Ironmen", "Ultimate Ironmen", "Hardcore Ironmen", "Castle Wars", "Soul Wars"]
const RED: = Color("e54b23")
var main: Node
var board: = {}
var wanted: = 0
var unwanted: = 0
var buttons: = {}
var _list: VBoxContainer

func _ready() -> void :
	visible = false
	z_index = 85
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func on_board(msg: Dictionary) -> void :
	board = msg
	if int(msg.get("open", 0)) == 1 or visible:
		_build()
		_place()
		show()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _place() -> void :
	scale = Vector2(US.s, US.s)
	var fit: = minf(US.s, minf((get_viewport_rect().size.x - 16) / SIZE.x, (get_viewport_rect().size.y - 16) / SIZE.y))
	scale = Vector2(fit, fit)
	position = ((get_viewport_rect().size - SIZE * fit) * 0.5).round()

func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()

func _send(line: String) -> void :
	if main != null:
		main.net.send_line(line)

func _button(parent: Control, id: String, rect: Rect2, text: String, press: Callable, selected: = false) -> Button:
	var b: = Button.new()
	Polished.button(b, selected)
	b.text = text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = text
	b.pressed.connect(press)
	parent.add_child(b)
	buttons[id] = b
	return b

func _label(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12") -> Label:
	var l: = Win.label("", Rect2(rect.position, Vector2.ONE), colour, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = rect.size
	l.text = text
	l.size = rect.size
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

static var _textures: = {}
static func _tex(path: String) -> Texture2D:
	if not _textures.has(path):
		var img: Image = Bundle.image(path)
		_textures[path] = ImageTexture.create_from_image(img) if img != null else null
	return _textures[path]

static func interest_text(bits: int) -> String:
	var names: = []
	for i in INTERESTS.size():
		if bits & (1 << i):
			names.append(INTERESTS[i])
	return ", ".join(names) if not names.is_empty() else "No interests listed"

func _build() -> void :
	for c in get_children():
		c.free()
	buttons.clear()
	Polished.frame(self, SIZE, "Clan recruitment board", hide, SIZE.y - 46)

	for i in INTERESTS.size():
		var bit: = 1 << i
		var state: = 1 if wanted & bit else (2 if unwanted & bit else 0)
		var b: = _button(self, "interest_%d" % i, Rect2(14 + (i % 4) * 143, 40 + (i / 4) * 27, 139, 25), INTERESTS[i], func():
			if wanted & bit:
				wanted &= ~ bit;unwanted |= bit
			elif unwanted & bit:
				unwanted &= ~ bit
			else:
				wanted |= bit
			_build.call_deferred(), state == 1)
		b.add_theme_font_size_override("font_size", 13)
		if state == 2:
			b.add_theme_color_override("font_color", RED)
		b.tooltip_text = INTERESTS[i] + (": wanted" if state == 1 else (": not wanted" if state == 2 else ""))
	var well: = Panel.new()
	well.position = Vector2(12, 152)
	well.size = Vector2(SIZE.x - 24, SIZE.y - 152 - 52)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(well)
	var scroll: = ScrollContainer.new()
	scroll.position = well.position + Vector2(6, 6)
	scroll.size = well.size - Vector2(12, 12)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	preload("res://groups_ui.gd").style_scroll(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var w: float = scroll.size.x - 16
	var shown: = 0
	var Settings: GDScript = load("res://groups_settings.gd")
	var GroupsUi: GDScript = load("res://groups_ui.gd")
	for c in board.get("clans", []):
		var bits: = int(c.get("interests", 0))
		if (bits & wanted) != wanted or (bits & unwanted) != 0:
			continue
		shown += 1
		var row: = Control.new()
		_list.add_child(row)
		var apply_w: = 0.0 if bool(board.get("member", false)) else 110.0

		var frame: = Panel.new()
		frame.position = Vector2(2, 4)
		frame.size = Vector2(PIC + 6, PIC + 6)
		frame.add_theme_stylebox_override("panel", Polished.box(false, true))
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(frame)
		var symbol: = int(c.get("symbol", 0))
		var pic: = TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(5, 7)
		pic.size = Vector2(PIC, PIC)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if symbol > 0 and symbol < Settings.SYMBOL_TEX.size():
			pic.texture = _tex("res://assets/tex/%d.png" % int(Settings.SYMBOL_TEX[symbol]))
			pic.modulate = Settings.TINTS[clampi(int(c.get("tint", 0)), 0, Settings.TINTS.size() - 1)]
		else:
			pic.texture = _tex("res://assets/ui/items/%d.png" % int(GroupsUi.CLOAKS[clampi(int(c.get("colour", 0)), 0, GroupsUi.CLOAKS.size() - 1)]))
		row.add_child(pic)
		var tx: = PIC + 16.0
		var tw: = w - apply_w - tx - 6
		_label(row, String(c["name"]), Rect2(tx, 2, tw, 18), Polished.GOLD, "b12")
		_label(row, "Led by %s   Members: %d" % [String(c.get("leader", c["owner"])), int(c.get("size", 0))], Rect2(tx, 20, tw, 16), Color.WHITE, "p11")
		var since: = ""
		if int(c.get("created", 0)) > 0:
			since = "Since " + Time.get_date_string_from_unix_time(int(c["created"]) / 1000)
		var mins: = ""
		if int(c.get("minCombat", 0)) > 0 or int(c.get("minTotal", 0)) > 0:
			mins = "Needs combat %d, total %d" % [int(c.get("minCombat", 0)), int(c.get("minTotal", 0))]
		var y: = 35.0
		if not (since + mins).is_empty():
			_label(row, "   ".join([since, mins]).strip_edges(), Rect2(tx, y, tw, 16), Color.WHITE, "p11")
			y += 15

		for part in [[String(c.get("advert", "")), Color.WHITE], [interest_text(bits), Polished.ORANGE]]:
			if String(part[0]).is_empty():
				continue
			var l: = _label(row, String(part[0]), Rect2(tx, y, tw, 16), part[1], "p11")
			l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			l.clip_text = false
			var lines: = maxi(1, l.get_line_count())
			var h: = lines * l.get_line_height() + (lines - 1) * l.label_settings.line_spacing
			l.custom_minimum_size.y = h
			l.size.y = h
			y += h
		row.custom_minimum_size = Vector2(w, maxf(y + 4, PIC + 14))
		if apply_w > 0:
			var owner: = String(c["owner"])
			_button(row, "apply_" + owner, Rect2(w - apply_w + 4, 10, apply_w - 6, 30), "Withdraw" if bool(c.get("applied", false)) else "Apply", func():
				_send("clan apply " + owner)
				_send("clan board"))
	if shown == 0:
		_label(_list, "No clans are inviting applications right now." if (board.get("clans", []) as Array).is_empty() else "No clans match these interests.", 
			Rect2(4, 4, w, 20), Color.WHITE, "p12")
	var foot: = SIZE.y - 40
	_button(self, "refresh", Rect2(14, foot, 110, 30), "Refresh", func(): _send("clan board"))
	_button(self, "reset", Rect2(130, foot, 110, 30), "Reset filters", func(): wanted = 0;unwanted = 0;_build.call_deferred())
	if bool(board.get("recruiter", false)):
		_button(self, "recruiting", Rect2(SIZE.x - 14 - 130, foot, 130, 30), "Recruiting", func():
			hide()
			var g = main.side.groups_ui if main != null else null
			if g != null:
				g.mode = "clan"
				g.settings_window.open()
				g.settings_window.show_view("Recruiting"))

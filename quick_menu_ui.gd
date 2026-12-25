extends Control






const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Art: = preload("res://activity_art.gd")
const Bundle: = preload("res://asset_bundle.gd")
const US: = preload("res://ui_scale.gd")
const COLS: = 4
const CARD: = Vector2(96, 70)
const PIC: = 34.0
const GAP: = 4.0
const PAD: = 10.0
const TOP: = 34.0
const FOOT: = 30.0


const ENTRIES: = [
	["Teleport", "std2_on_70", "/tele"], 
	["Bastion", "place:bastion", "/hub"], 
	["Unfreeze", "anc2_on_3", "/unfreeze"], 
	["Minigames", "std2_on_76", "/minigames"], 
	["Slayer task", "res:res://assets/ui/skill_slayer.png", "/slayer tp"], 
	["World boss", "side_icons_61", "/wb"], 
	["Players", "side_icons_8", "/players"], 
	["Report bug", "options_icons_56", "/bug"], 
	["Collection log", "item:22711", "/log"], 
	["Hiscores", "side_icons_51", "/hiscores"], 
	["Settings", "side_icons_11", "settings"], 
	["Log out", "sideicons_logout", "logout"], 
]

var main: Node
var _win: Control


func setup(m: Node) -> void :
	main = m
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func is_open() -> bool:
	return visible


func toggle() -> void :
	if visible:
		close()
	else:
		open()


func open() -> void :
	if main == null or not bool(main.get("online")):
		return
	visible = true
	_build()
	main.keys.set_mouse_free(true)


func close() -> void :
	if not visible:
		return
	visible = false
	if _win != null:
		_win.queue_free()
		_win = null
	if main.session != null:
		main.session.overlay_closed()



func pad(slot: String) -> bool:
	if slot == "b":
		close()
		return true
	return false


func _unhandled_input(ev: InputEvent) -> void :
	if visible and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _build() -> void :
	if _win != null:
		_win.free()
	var rows: = ceili(ENTRIES.size() / float(COLS))
	var size_px: = Vector2(PAD * 2 + COLS * CARD.x + (COLS - 1) * GAP, TOP + rows * CARD.y + (rows - 1) * GAP + 8.0 + FOOT)
	_win = Control.new()
	_win.top_level = true
	_win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_win.size = size_px
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_win.z_index = 80
	_win.add_to_group("pad_modal")
	add_child(_win)
	Polished.frame(_win, size_px, "Quick menu", close, size_px.y - FOOT)
	for k in ENTRIES.size():
		var at: = Vector2(PAD + (k % COLS) * (CARD.x + GAP), TOP + (k / COLS) * (CARD.y + GAP))
		_win.add_child(_card(ENTRIES[k], Rect2(at, CARD)))
	var hint: = Win.label("A  use      B  close      Home  open or close", Rect2(PAD, size_px.y - FOOT + 8.0, size_px.x - 2 * PAD, 14), Polished.ORANGE, "p11")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(hint)
	place(get_viewport_rect().size)



func place(vp: Vector2) -> void :
	if _win == null:
		return
	var fit: = minf(US.s, minf((vp.x - 16) / _win.size.x, (vp.y - 16) / _win.size.y))
	_win.scale = Vector2(fit, fit)
	_win.position = ((vp - _win.size * fit) * 0.5).round()


func _card(e: Array, rect: Rect2) -> Button:
	var b: = Button.new()
	Polished.button(b)
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = str(e[0])
	var pic: = TextureRect.new()
	pic.texture = picture(str(e[1]))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if str(e[1]).begins_with("place:") else CanvasItem.TEXTURE_FILTER_NEAREST
	pic.position = Vector2((rect.size.x - PIC * 1.4) * 0.5, 6)
	pic.size = Vector2(PIC * 1.4, PIC)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var words: = Win.label(str(e[0]), Rect2(2, PIC + 12, rect.size.x - 4, 16), Polished.ORANGE, "p12")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(words)
	b.mouse_entered.connect( func(): words.add_theme_color_override("font_color", Polished.GOLD))
	b.mouse_exited.connect( func(): words.add_theme_color_override("font_color", Polished.ORANGE))
	b.set_meta("quick", str(e[2]))
	b.pressed.connect(use.bind(str(e[2])))
	return b



static func picture(key: String) -> Texture2D:
	if key.begins_with("place:"):
		return Art.texture(key.trim_prefix("place:"), true)
	var path: = "res://assets/ui/sprites/%s.png" % key
	if key.begins_with("item:"):
		path = "res://assets/ui/items/%s.png" % key.trim_prefix("item:")
	elif key.begins_with("res:"):
		path = key.trim_prefix("res:")
	var img: Image = Bundle.image(path)
	return ImageTexture.create_from_image(img) if img != null else null



func use(what: String) -> void :
	close()
	match what:
		"settings":
			main.esc_menu.open_settings()
		"logout":
			main.esc_menu.logout_requested.emit()
		_:
			main.chat.said.emit(what)

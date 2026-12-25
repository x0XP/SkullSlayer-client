extends Control




const Bundle: = preload("res://asset_bundle.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const Binds: = preload("res://binds.gd")
const Items: = preload("res://items_ui.gd")
const Boss: = preload("res://boss_arena_ui.gd")
const SIZE: = Vector2(560, 300)
const SLOTS_AT: = Vector2(12, 34)
const MODEL: = Rect2(212, 34, 136, 250)
const STATS_X: = 358.0
const COLUMN_2: = 100.0
const TITLE_BAR: = 28.0
const ROW: = 14.0
const PLAYER_BODY: = 900000
const ORANGE: = Color("ff981f")
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1.0, 1.0, 0.0)
const BLACK: = Color(0, 0, 0)

const LINKS: = [[0, 10], [1, 13], [3, 5], [3, 9], [5, 12]]

const COLUMNS: = [[["Stab", 0], ["Magic", 3]], [["Slash", 1], ["Range", 4]], [["Crush", 2]]]

var main: Node3D
var _slot_icons: = {}
var _slot_plates: = {}
var _values: = {}
var _speed: Label
var _actual: Label
var _maxhit: Label
var _maxhit_note: Label
var _view: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _dress_left: = 0.0
var _tex_cache: = {}
var _dragging: = false
var _drag_offset: = Vector2.ZERO


func _ready() -> void :
	visible = false
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg: = TextureRect.new()
	var stone: = AtlasTexture.new()
	stone.atlas = _sprite("side_background")
	stone.region = Rect2(10, 10, 170, 241)
	bg.texture = stone
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.clip_contents = true
	bg.size = SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	add_child(preload("res://panel_frame.gd").make(SIZE))
	for line in [[0.0, Color(0.16, 0.14, 0.11)], [1.0, Color(0.47, 0.41, 0.31)]]:
		var r: = ColorRect.new()
		r.color = line[1]
		r.position = Vector2(2, TITLE_BAR + line[0])
		r.size = Vector2(SIZE.x - 4, 1)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
	var title: = _label("Equip Your Character...", ORANGE)
	title.position = Vector2(0, 6)
	title.size = Vector2(SIZE.x, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var header: = Control.new()
	header.name = "drag_header"
	header.size = Vector2(SIZE.x - 32, TITLE_BAR)
	header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	header.gui_input.connect(_drag_input)
	add_child(header)
	var x: = TextureRect.new()
	x.texture = _sprite("close_buttons_0")
	x.position = Vector2(SIZE.x - 30, 3)
	x.mouse_filter = Control.MOUSE_FILTER_STOP
	x.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close())
	x.mouse_entered.connect( func(): x.texture = _sprite("close_buttons_1"))
	x.mouse_exited.connect( func(): x.texture = _sprite("close_buttons_0"))
	add_child(x)
	for link in LINKS:
		var a: Vector2 = Items.WORN_LAYOUT[link[0]] + SLOTS_AT + Vector2(17, 17)
		var b: Vector2 = Items.WORN_LAYOUT[link[1]] + SLOTS_AT + Vector2(17, 17)
		var r: = ColorRect.new()
		r.color = Color(0.2, 0.18, 0.15)
		r.position = Vector2(minf(a.x, b.x), minf(a.y, b.y))
		r.size = Vector2(absf(b.x - a.x), absf(b.y - a.y)) + Vector2(2, 2)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
	for slot in Items.WORN_LAYOUT:
		var pos: Vector2 = Items.WORN_LAYOUT[slot] + SLOTS_AT
		var plate: = NinePatchRect.new()
		plate.texture = _sprite("stat_plate")
		for side in ["left", "right", "top", "bottom"]:
			plate.set("patch_margin_" + side, 7)
		plate.modulate = Color(0.78, 0.78, 0.78)
		plate.position = pos
		plate.size = Vector2(36, 36)
		plate.mouse_filter = Control.MOUSE_FILTER_STOP
		plate.gui_input.connect( func(event): _slot_input(slot, event))
		add_child(plate)
		var icon: = TextureRect.new()
		icon.position = Vector2(0, 2)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(icon)
		_slot_icons[slot] = icon
		_slot_plates[slot] = plate
	_build_model()
	var y: = 32.0
	y = _bonuses("Attack bonus", y, "a")
	y = _bonuses("Defence bonus", y + 6, "d")
	_heading("Other bonuses", y + 6)
	y += 6 + ROW
	for r in [["Melee STR", "str"], ["Ranged STR", "rstr"], ["Magic DMG", "mdmg"], ["Prayer", "pray"]]:
		_stat("o" + r[1], r[0], STATS_X, y)
		y += ROW
	_heading("Weapon speed", y + 6)
	_speed = _label("", ORANGE)
	_speed.position = Vector2(STATS_X, y + 6 + ROW)
	add_child(_speed)
	_actual = _label("", ORANGE)
	_actual.position = Vector2(STATS_X + COLUMN_2, y + 6 + ROW)
	add_child(_actual)
	_maxhit = _label("", ORANGE)
	_maxhit.position = Vector2(STATS_X, y + 6 + ROW * 2)
	_maxhit.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_maxhit)
	_maxhit_note = _label("Attack/target bonuses excluded", ORANGE)
	_maxhit_note.label_settings = _maxhit_note.label_settings.duplicate()
	_maxhit_note.label_settings.font = UiFont.get_font("p11")
	_maxhit_note.label_settings.font_size = 12
	_maxhit_note.position = _maxhit.position + Vector2(0, ROW + 2)
	_maxhit_note.size = Vector2(SIZE.x - STATS_X - 8, 14)
	_maxhit_note.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_maxhit_note)
	var hint: = _label("", ORANGE)
	hint.name = "hint"
	hint.position = Vector2(12, SIZE.y - 20)
	hint.size = Vector2(STATS_X - 16, 16)
	add_child(hint)


func _build_model() -> void :
	var vc: = SubViewportContainer.new()
	vc.position = MODEL.position
	vc.size = MODEL.size
	vc.stretch = true
	vc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vc)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.transparent_bg = true
	vc.add_child(_view)
	Boss._stage(_view)
	for env in _view.find_children("*", "WorldEnvironment", false, false):
		(env as WorldEnvironment).environment.background_mode = Environment.BG_CLEAR_COLOR
	_pivot = Node3D.new()
	_view.add_child(_pivot)
	_cam = _view.get_node("cam")



func _bonuses(name: String, y: float, prefix: String) -> float:
	_heading(name, y)
	y += ROW
	for row in COLUMNS:
		for i in row.size():
			_stat("%s%d" % [prefix, row[i][1]], row[i][0], STATS_X + i * COLUMN_2, y)
		y += ROW
	return y



func _stat(key: String, name: String, x: float, y: float) -> void :
	var l: = _label("", ORANGE)
	l.position = Vector2(x, y)
	add_child(l)
	_values[key] = [l, name]


func _heading(text: String, y: float) -> void :
	var l: = _label(text, ORANGE)
	l.position = Vector2(STATS_X, y)
	add_child(l)


func _label(text: String, color: Color) -> Label:
	var l: = Label.new()
	l.text = text
	var s: = LabelSettings.new()
	s.font = UiFont.get_font("b12")
	s.font_size = 16
	s.font_color = color
	s.shadow_color = BLACK
	s.shadow_offset = Vector2(1, 1)
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _sprite(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name))
		_tex_cache[name] = ImageTexture.create_from_image(img) if img != null else null
	return _tex_cache[name]




func is_open() -> bool:
	return visible


func open() -> void :
	scale = Vector2(US.s, US.s)
	position = ((get_viewport_rect().size - SIZE * US.s) * 0.5).round()
	(get_node("hint") as Label).text = "%s or the X closes" % Binds.key_name("i:menu")
	visible = true
	refresh()


func close() -> void :
	_dragging = false
	visible = false
	for c in _pivot.get_children():
		c.queue_free()



func refresh() -> void :
	if not visible:
		return
	var worn: Array = main.items_ui.worn_items
	for slot in _slot_icons:
		var id: int = worn[slot][0]
		(_slot_icons[slot] as TextureRect).texture = main.items_ui.icon_for(id, worn[slot][1]) if id > 0 else null
		(_slot_plates[slot] as Control).tooltip_text = "Remove " + main.items_ui.item_name(id) if id > 0 else ""
	var g: Dictionary = main.side.gear_info
	var atk: Array = g.get("atk", [0, 0, 0, 0, 0])
	var df: Array = g.get("def", [0, 0, 0, 0, 0])
	for r in [0, 1, 2, 3, 4]:
		_put("a%d" % r, int(atk[r]))
		_put("d%d" % r, int(df[r]))
	_put("ostr", int(g.get("str", 0)))
	_put("orstr", int(g.get("rstr", 0)))
	var mdmg: = int(g.get("mdmg", 0))
	(_values["omdmg"][0] as Label).text = "%s: %s%.1f%%" % [_values["omdmg"][1], "+" if mdmg >= 0 else "", mdmg / 10.0]
	_put("opray", int(g.get("pray", 0)))
	var base: = ""
	var wid: int = worn[3][0]
	if wid > 0:
		var d = main.items_ui.item_stats._item(wid)
		if d != null:
			base = "Base: %.1fs" % (int(d.get("spd", 4)) * 0.6)
	_speed.text = base
	_actual.text = "Actual: %.1fs" % float(g.get("swing", 0.6))
	main.net.send_line("maxhit")
	_dress()



func on_maxhit(msg: Dictionary) -> void :
	if visible:
		_maxhit.text = "Base max hit: %d" % int(msg.get("v", 0))
		var details: = "\n".join(msg.get("details", ["Attack and target bonuses can increase the final damage."]))
		_maxhit.tooltip_text = details
		_maxhit_note.tooltip_text = details


func _put(key: String, n: int, unit: = "") -> void :
	var v: Array = _values[key]
	(v[0] as Label).text = "%s: %s%d%s" % [v[1], "+" if n >= 0 else "", n, unit]





func _dress() -> void :
	for c in _pivot.get_children():
		c.queue_free()
	var npcs = main.npcs
	if npcs == null or not npcs.has_method("_make_visual"):
		return
	var model: Node3D = npcs._make_visual(PLAYER_BODY)
	if model == null:
		return
	var holder: = Node3D.new()
	_pivot.add_child(holder)
	holder.add_child(model)
	model.rotation.y = deg_to_rad(20)
	var ids: Array = []
	for it in main.items_ui.worn_items:
		ids.append(int(it[0]))
	var n: = {"visual": model, "id": -1, "node": holder}
	npcs._dress(n, {"worn": ids, "name": "", "look": main.player.look})
	var tag = n.get("tag")
	if tag != null:
		(tag as Node).queue_free()
	Boss._frame(model, _cam, _pivot, 3.1)
	_dress_left = 2.0


func _missing_wear() -> bool:
	for it in main.items_ui.worn_items:
		var m = main.items_ui.meta.get(int(it[0]), {})
		if m.has("m") and not Bundle.has(preload("res://asset_path.gd").of("res://assets/wear/%d.json" % int(it[0]))):
			return true
	return false


func _process(delta: float) -> void :
	if not visible:
		return
	_pivot.rotation.y += delta * 0.4
	if _dress_left > 0.0:
		_dress_left -= delta
		if _dress_left <= 0.0 and _missing_wear():
			_dress()



func _drag_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_drag_offset = get_global_mouse_position() - global_position
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var limit: = (get_viewport_rect().size - SIZE * scale).max(Vector2.ZERO)
		global_position = (get_global_mouse_position() - _drag_offset).clamp(Vector2.ZERO, limit).round()
		accept_event()



func _slot_input(slot: int, event: InputEvent) -> void :
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if main.items_ui.worn_items[slot][0] > 0:
			main.items_ui.remove_worn.emit(slot)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var id: int = int(main.items_ui.worn_items[slot][0])
		if id > 0:
			main.items_ui._open_menu(main.items_ui._worn_options(slot, id))
		accept_event()


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

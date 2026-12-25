extends CanvasLayer













const Menu: = preload("res://dev_menu.gd")
const Combat: = preload("res://dev_combat.gd")
const Anim: = preload("res://dev_animation.gd")
const Binds: = preload("res://binds.gd")
const SAVE_FILE: = "user://dev_tools.json"
const MIN_SIZE: = Vector2(860, 520)
const GOLD: = Color(0.86, 0.72, 0.44)
const DIM: = Color(0.62, 0.66, 0.74)
const BG: = Color(0.075, 0.085, 0.105)
const PAGES: = ["Overworld", "World", "Combat", "Items", "NPCs", "Animation", "AI", "Settings"]

const ADMIN_PAGES: = ["World", "Combat", "Animation"]
const OW_HOW: = "While you are in the overworld: teleport anywhere in it (World > Teleport), spawn items (Items) and npcs (NPCs), and switch god mode on. When you leave (Home, a knockout, logging out) god mode goes off, what you spawned goes and your own pack and gear come back. Your bank takes nothing in while the tools are on."
const ADMIN_TABS: = {"NPCs": ["Crowd", "Player model"], "AI": ["Bot moves", "Bosses", "TzTok-Jad"], "Settings": ["Player", "Energy", "Impact", "Diagnostics"]}

var menu: Control
var combat: Control
var _key_hint: Label
var _key_close: Button
var info_cb: Callable
var items_cb: Callable
const MY_LOADOUTS: = "user://my_loadouts.json"
const MY_SLOTS: = 3
var _my_loads: Array = []
var clog: Control
var lag: Node
var impact: Node
var _impact_on: CheckButton
var _impact_sliders: = {}
var _diag_text: Label
var _diag_on: CheckButton
var _diag_t: = 0.0
var _lag_slider: HSlider
var _lag_label: Label
var _clog_box: CheckButton
var _clog_saved: = false
var _hitbox_box: CheckButton
var hitbox_cb: Callable
var _colliders_box: CheckButton
var _rise_slider: HSlider
var _rise_label: Label
var colliders_cb: Callable

var _root: Control
var _win: Panel
var _body: MarginContainer
var _nav: = {}
var _glyphs: = {}
var _blank: ImageTexture
var _pages: = {}
var _sections: = {}
var _subtabs: = {}
var _page: = "Combat"
var _admin: = true
var _brand_sub: Label
var _ow_god: CheckButton
var _live_note: Label
var _status: Label
var _drag: = false
var _drag_from: = Vector2.ZERO
var _resize: = 0
var _resize_from: = Vector2.ZERO
var _size_from: = Vector2.ZERO
var _opacity: = 1.0
var _play_opacity: = 0.82
var _anim_page: Control


func setup(m: Control, fast_boot: = false) -> void :
	menu = m
	layer = 90
	visible = false
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _theme()
	add_child(_root)
	_root.add_child(menu)
	combat = Combat.new()
	combat.defer_controls = fast_boot
	combat.info_cb = func(): return _info()
	combat.hitbox_cb = func(on: bool): _hitbox_box.button_pressed = on
	combat.command.connect( func(line: String): menu.command.emit(line))
	combat.note.connect( func(text: String): _say(text))
	_build()
	_load_geometry()
	get_viewport().size_changed.connect(_clamp)
	var cli: = OS.get_cmdline_user_args()
	var ti: = cli.find("--devopen")
	if ti >= 0:
		if ti + 1 < cli.size() and PAGES.has(cli[ti + 1]):
			_page = cli[ti + 1]
		_open.call_deferred()


func _info() -> Dictionary:
	if info_cb.is_valid():
		var d = info_cb.call()
		if typeof(d) == TYPE_DICTIONARY:
			return d
	return {}


func _say(text: String) -> void :
	if _status != null:
		_status.text = text




func _flat(color: Color, radius: = 4, border: = 0, border_color: = Color.BLACK, margins: = Vector4(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_color
	sb.content_margin_left = margins.x
	sb.content_margin_top = margins.y
	sb.content_margin_right = margins.z
	sb.content_margin_bottom = margins.w
	return sb



func _theme() -> Theme:
	var t: Theme = menu._make_theme()
	t.default_font_size = 14
	t.set_stylebox("panel", "Card", _flat(Color(0.105, 0.12, 0.15), 6, 1, Color(0.18, 0.21, 0.27)))
	var pad: = Vector4(11, 6, 11, 6)
	for kind in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", kind, _flat(Color(0.16, 0.185, 0.235), 5, 1, Color(0.24, 0.28, 0.35), pad))
		t.set_stylebox("hover", kind, _flat(Color(0.21, 0.245, 0.31), 5, 1, Color(0.32, 0.37, 0.46), pad))
		t.set_stylebox("pressed", kind, _flat(Color(0.14, 0.33, 0.58), 5, 1, Color(0.3, 0.5, 0.8), pad))
		t.set_stylebox("disabled", kind, _flat(Color(0.12, 0.14, 0.17), 5, 1, Color(0.18, 0.2, 0.25), pad))
		t.set_stylebox("focus", kind, _flat(Color(0, 0, 0, 0), 5, 1, Color(0.4, 0.65, 1.0), pad))

	for kind in ["TopNav", "SubTab"]:
		var np: = Vector4(14, 9, 14, 9) if kind == "TopNav" else Vector4(14, 7, 14, 7)
		t.set_type_variation(kind, "Button")
		t.set_stylebox("normal", kind, _flat(Color(0, 0, 0, 0), 4, 0, Color.BLACK, np))
		t.set_stylebox("hover", kind, _flat(Color(1, 1, 1, 0.05), 4, 0, Color.BLACK, np))
		var on: = _flat(Color(0.86, 0.72, 0.44, 0.1), 4, 0, Color.BLACK, np)
		on.border_width_bottom = 2
		on.border_color = GOLD
		t.set_stylebox("pressed", kind, on)
		t.set_stylebox("hover_pressed", kind, on)
		t.set_stylebox("focus", kind, _flat(Color(0, 0, 0, 0), 4, 0, Color.BLACK, np))
		t.set_color("font_color", kind, DIM)
		t.set_color("font_hover_color", kind, Color(0.92, 0.94, 0.98))
		t.set_color("font_pressed_color", kind, GOLD)
		t.set_color("font_hover_pressed_color", kind, GOLD)
	var nav_on: = _flat(Color(0.86, 0.72, 0.44, 0.13), 4, 1, Color(0.86, 0.72, 0.44, 0.55), Vector4(10, 6, 10, 6))
	t.set_stylebox("normal", "NavButton", _flat(Color(0, 0, 0, 0), 4, 0, Color.BLACK, Vector4(10, 6, 10, 6)))
	t.set_stylebox("hover", "NavButton", _flat(Color(1, 1, 1, 0.05), 4, 0, Color.BLACK, Vector4(10, 6, 10, 6)))
	t.set_stylebox("pressed", "NavButton", nav_on)
	t.set_stylebox("hover_pressed", "NavButton", nav_on)
	t.set_color("font_pressed_color", "NavButton", GOLD)
	t.set_color("font_hover_pressed_color", "NavButton", GOLD)
	t.set_type_variation("Accent", "Button")
	t.set_stylebox("normal", "Accent", _flat(Color(0.8, 0.66, 0.38), 5, 0, Color.BLACK, pad))
	t.set_stylebox("hover", "Accent", _flat(Color(0.9, 0.76, 0.46), 5, 0, Color.BLACK, pad))
	t.set_stylebox("pressed", "Accent", _flat(Color(0.7, 0.57, 0.32), 5, 0, Color.BLACK, pad))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(c, "Accent", Color(0.1, 0.09, 0.06))
	t.set_type_variation("Danger", "Button")
	t.set_stylebox("normal", "Danger", _flat(Color(0.3, 0.13, 0.13), 5, 1, Color(0.55, 0.24, 0.22), pad))
	t.set_stylebox("hover", "Danger", _flat(Color(0.4, 0.16, 0.15), 5, 1, Color(0.7, 0.3, 0.27), pad))
	t.set_stylebox("pressed", "Danger", _flat(Color(0.5, 0.18, 0.16), 5, 1, Color(0.8, 0.35, 0.3), pad))
	t.set_color("font_color", "Danger", Color(1.0, 0.72, 0.68))

	var track: = _flat(Color(0.2, 0.23, 0.29), 2)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var fill: = _flat(Color(0.3, 0.56, 0.92), 2)
	fill.content_margin_top = 2
	fill.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_stylebox("panel", "TooltipPanel", _flat(Color(0.05, 0.06, 0.08, 0.97), 5, 1, Color(0.3, 0.35, 0.45), Vector4(9, 6, 9, 6)))
	t.set_constant("separation", "VBoxContainer", 7)
	t.set_constant("separation", "HBoxContainer", 7)
	return t


func _build() -> void :
	_win = Panel.new()
	var frame: = _flat(BG, 8, 1, Color(0.25, 0.29, 0.37))
	frame.shadow_color = Color(0, 0, 0, 0.55)
	frame.shadow_size = 14
	_win.add_theme_stylebox_override("panel", frame)
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_win.clip_contents = false
	_root.add_child(_win)
	var col: = VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	_win.add_child(col)


	var bar: = PanelContainer.new()
	var bar_style: = _flat(Color(0.055, 0.062, 0.078), 8, 0, Color.BLACK, Vector4(14, 0, 8, 0))
	bar_style.corner_radius_bottom_left = 0
	bar_style.corner_radius_bottom_right = 0
	bar_style.border_width_bottom = 1
	bar_style.border_color = Color(0.2, 0.23, 0.3)
	bar.add_theme_stylebox_override("panel", bar_style)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	bar.gui_input.connect(_bar_input)
	col.add_child(bar)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(row)
	var brand: = VBoxContainer.new()
	brand.add_theme_constant_override("separation", -4)
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	var b1: = Label.new()
	b1.text = "SKULL SLAYER"
	b1.add_theme_font_size_override("font_size", 19)
	b1.add_theme_color_override("font_color", Color(0.93, 0.9, 0.82))
	brand.add_child(b1)
	var b2: = Label.new()
	_brand_sub = b2
	b2.text = "D E V   T O O L S"
	b2.add_theme_font_size_override("font_size", 10)
	b2.add_theme_color_override("font_color", GOLD)
	brand.add_child(b2)
	row.add_child(brand)
	var gap: = Control.new()
	gap.custom_minimum_size = Vector2(22, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var navigation: = HFlowContainer.new()
	navigation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(navigation)
	var group: = ButtonGroup.new()
	for p in PAGES:
		var nb: = Button.new()
		nb.text = str(p)
		nb.toggle_mode = true
		nb.button_group = group
		nb.theme_type_variation = "TopNav"
		nb.focus_mode = Control.FOCUS_NONE
		nb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var name_of: = str(p)
		nb.pressed.connect( func(): _show_page(name_of))
		nb.icon = _blank_icon()
		nb.add_theme_constant_override("h_separation", 7)
		var g: = Control.new()
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		g.draw.connect( func(): _draw_glyph(g, name_of, GOLD if nb.button_pressed else (Color(0.92, 0.94, 0.98) if nb.is_hovered() else DIM)))
		nb.toggled.connect( func(_on): g.queue_redraw())
		nb.mouse_entered.connect(g.queue_redraw)
		nb.mouse_exited.connect(g.queue_redraw)
		nb.add_child(g)
		_glyphs[name_of] = g
		navigation.add_child(nb)
		_nav[name_of] = nb
	var stretch: = Control.new()
	stretch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stretch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stretch)
	var hint: = Label.new()
	_key_hint = hint
	hint.text = Binds.key_name("practice")
	hint.add_theme_color_override("font_color", Color(0.4, 0.44, 0.52))
	hint.add_theme_font_size_override("font_size", 12)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hint)
	var close: = Button.new()
	close.text = "x"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(34, 0)
	_key_close = close
	close.tooltip_text = "Close (%s)" % Binds.key_name("practice")
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.pressed.connect( func(): _set_open(false))
	row.add_child(close)


	_body = MarginContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.clip_contents = true
	for side in ["left", "right", "top"]:
		_body.add_theme_constant_override("margin_" + side, 12)
	_body.add_theme_constant_override("margin_bottom", 8)
	col.add_child(_body)
	var s: Dictionary = menu.sections()
	_sections = s
	_add_page("Overworld", _overworld_page())
	_add_page("World", _tabbed([["Teleport", s.get("Teleport")], ["Triggers", s.get("Triggers")], ["Bots", s.get("Bots")], ["Slayer", s.get("SlayerTps")], ["Players and arena", s.get("Players")], ["Graphics", s.get("Graphics")], ["Camera", s.get("Camera")]]))
	_add_page("Combat", combat)
	_add_page("Items", _tabbed([["Items", s.get("Items")], ["Loadouts", s.get("Loadouts")]]))
	_add_page("NPCs", _tabbed([["Spawn an NPC", s.get("NPCs")], ["Crowd", s.get("Crowd")], ["Player model", _model_page()]]))
	_add_page("Animation", _animation_page())
	_add_page("AI", _tabbed([["Test dummies", s.get("Dummies")], 
		["Bot moves", combat.group_panel([["bot", "Bot moves: how often a bot dodges, blocks and uses its special (times its skill)", Menu.TUNE_BOT]])], 
		["Bosses", combat.boss_panel()], 
		["TzTok-Jad", combat.group_panel([["jad", "TzTok-Jad", Menu.TUNE_JAD]])], 
		["Royal Titans", combat.group_panel([["titans", "Royal Titans: the fight's timings (each attack's damage and wind-up: Bosses)", Menu.TUNE_TITANS]])]]))
	_add_page("Settings", _tabbed([["Player", s.get("Player")], ["Skills", s.get("Skills")], ["Energy", combat.group_panel([["energy", "Shared stamina", Menu.TUNE_ENERGY, "Live server multipliers: 1 keeps the current balance. Higher duration means longer Shift running; higher regeneration means faster recovery. Travel keeps Agility, weight, graceful and potion effects. Combat includes the existing post-combat hold. Attacks, dodges and blocks retain their costs."]])], ["Hotkeys", s.get("Hotkeys")], ["Window", _window_page()], ["Impact", _impact_page()], ["Diagnostics", _diag_page()]]))


	var foot: = PanelContainer.new()
	var foot_style: = _flat(Color(0.055, 0.062, 0.078), 8, 0, Color.BLACK, Vector4(14, 5, 22, 5))
	foot_style.corner_radius_top_left = 0
	foot_style.corner_radius_top_right = 0
	foot_style.border_width_top = 1
	foot_style.border_color = Color(0.2, 0.23, 0.3)
	foot.add_theme_stylebox_override("panel", foot_style)
	col.add_child(foot)
	var frow: = HBoxContainer.new()
	foot.add_child(frow)
	var live: = Label.new()
	_live_note = live
	live.text = "Changes apply at once, for everyone on the server"
	live.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	live.custom_minimum_size.x = 120
	live.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	live.add_theme_color_override("font_color", Color(0.45, 0.78, 0.5))
	live.add_theme_font_size_override("font_size", 12)
	frow.add_child(live)
	_clog_box = CheckButton.new()
	_clog_box.text = "Combat log"
	_clog_box.focus_mode = Control.FOCUS_NONE
	_clog_box.add_theme_font_size_override("font_size", 12)
	_clog_box.tooltip_text = "Shows over the game what your swings, hits, dodges, parries and stamina really did, with the server's timings, and writes it to combat_log.txt in the game's settings folder."
	_clog_box.toggled.connect( func(on: bool):
		if clog != null:
			clog.set_on(on)
		_clog_saved = on
		_save_geometry())
	frow.add_child(_clog_box)
	_hitbox_box = CheckButton.new()
	_hitbox_box.text = "Hitbox"
	_hitbox_box.focus_mode = Control.FOCUS_NONE
	_hitbox_box.add_theme_font_size_override("font_size", 12)
	_hitbox_box.tooltip_text = "Draws the real hit cone of your melee swings on the ground: faint while the swing winds up, red while it can hit."
	_hitbox_box.toggled.connect( func(on: bool):
		if hitbox_cb.is_valid():
			hitbox_cb.call(on)
		_save_geometry())
	frow.add_child(_hitbox_box)
	_colliders_box = CheckButton.new()
	_colliders_box.text = "Colliders"
	_colliders_box.focus_mode = Control.FOCUS_NONE
	_colliders_box.add_theme_font_size_override("font_size", 12)
	_colliders_box.tooltip_text = "Draws my bounds (cyan ring) against the collision boxes next to me: red solid, amber low (a jump clears it), white touching me, yellow the Enclave's fence."
	_colliders_box.toggled.connect( func(on: bool):
		if colliders_cb.is_valid():
			colliders_cb.call(on))
	frow.add_child(_colliders_box)

	_rise_label = Label.new()
	_rise_label.add_theme_font_size_override("font_size", 12)
	_rise_label.tooltip_text = "The steepest hillside anyone can walk on: a tile whose ground rises more than this across it stays a cliff (slopecol.py's tiles)."
	frow.add_child(_rise_label)
	_rise_slider = HSlider.new()
	_rise_slider.min_value = 0.0
	_rise_slider.max_value = 10.0
	_rise_slider.step = 0.1
	_rise_slider.custom_minimum_size = Vector2(140, 0)
	_rise_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rise_slider.focus_mode = Control.FOCUS_NONE
	_rise_slider.tooltip_text = _rise_label.tooltip_text
	_rise_slider.value_changed.connect( func(v: float): _rise_label.text = "Slope %.1f" % v)
	_rise_slider.drag_ended.connect( func(changed: bool):
		if changed:
			menu.command.emit("tune terrain rise %.2f" % maxf(_rise_slider.value, 0.01)))
	frow.add_child(_rise_slider)
	on_rise(4.0)
	_status = menu.status
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.add_theme_font_size_override("font_size", 12)
	_status.clip_text = true
	frow.add_child(_status)


	for kind in [1, 2, 3]:
		var grip: = Control.new()
		grip.mouse_filter = Control.MOUSE_FILTER_STOP
		grip.mouse_default_cursor_shape = [Control.CURSOR_HSIZE, Control.CURSOR_VSIZE, Control.CURSOR_FDIAGSIZE][kind - 1]
		var k: int = kind
		grip.gui_input.connect( func(ev: InputEvent): _grip_input(ev, k))
		match kind:
			1:
				grip.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
				grip.offset_left = -5
				grip.offset_right = 3
				grip.offset_top = 40
				grip.offset_bottom = -16
			2:
				grip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
				grip.offset_top = -5
				grip.offset_bottom = 3
				grip.offset_right = -16
			3:
				grip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
				grip.offset_left = -18
				grip.offset_top = -18
				grip.offset_right = 3
				grip.offset_bottom = 3
				grip.draw.connect( func():
					for i in 3:
						var o: = 5.0 + i * 4.0
						grip.draw_line(Vector2(18.0 - o, 15.0), Vector2(15.0, 18.0 - o), Color(0.45, 0.5, 0.6), 1.0))
		_win.add_child(grip)
	set_access(true)



func _blank_icon() -> ImageTexture:
	if _blank == null:
		var img: = Image.create(18, 18, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		_blank = ImageTexture.create_from_image(img)
	return _blank




func _draw_glyph(g: Control, page: String, col: Color) -> void :
	var o: = Vector2(14.0 + 9.0, g.size.y * 0.5)
	var w: = 1.6
	match page:
		"Overworld":
			g.draw_arc(o, 7.5, 0.0, TAU, 28, col, w, true)
			g.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -5.5), o + Vector2(2.2, 0), o + Vector2(-2.2, 0)]), col)
			g.draw_polyline(PackedVector2Array([o + Vector2(-2.2, 0), o + Vector2(0, 5.5), o + Vector2(2.2, 0)]), col, w, true)
		"World":
			g.draw_arc(o, 7.5, 0.0, TAU, 28, col, w, true)
			g.draw_line(o + Vector2(-7.5, 0), o + Vector2(7.5, 0), col, w, true)
			g.draw_arc(o + Vector2(-9.0, 0), 11.5, -0.7, 0.7, 12, col, w, true)
			g.draw_arc(o + Vector2(9.0, 0), 11.5, PI - 0.7, PI + 0.7, 12, col, w, true)
		"Combat":
			for s in [-1.0, 1.0]:
				g.draw_line(o + Vector2(-7.0 * s, 7.0), o + Vector2(7.0 * s, -7.0), col, w, true)
				g.draw_line(o + Vector2(-6.5 * s, 2.0), o + Vector2(-2.0 * s, 6.5), col, w, true)
		"Items":
			g.draw_polyline(PackedVector2Array([o + Vector2(-6.5, -2.5), o + Vector2(6.5, -2.5), o + Vector2(7.5, 7.5), o + Vector2(-7.5, 7.5), o + Vector2(-6.5, -2.5)]), col, w, true)
			g.draw_arc(o + Vector2(0, -2.5), 3.5, PI, TAU, 10, col, w, true)
		"NPCs":
			g.draw_arc(o + Vector2(0, -3.5), 3.5, 0.0, TAU, 16, col, w, true)
			g.draw_arc(o + Vector2(0, 8.5), 7.0, PI + 0.25, TAU - 0.25, 14, col, w, true)
		"Animation":
			g.draw_arc(o, 7.5, 0.0, TAU, 28, col, w, true)
			g.draw_colored_polygon(PackedVector2Array([o + Vector2(-2.5, -4.0), o + Vector2(4.5, 0.0), o + Vector2(-2.5, 4.0)]), col)
		"AI":
			var pts: = [o + Vector2(-6.0, 5.0), o + Vector2(0.0, -6.0), o + Vector2(6.0, 5.0)]
			for i in 3:
				g.draw_line(pts[i], pts[(i + 1) % 3], col, w, true)
			for pt in pts:
				g.draw_circle(pt, 2.6, col)
		"Settings":
			g.draw_arc(o, 4.0, 0.0, TAU, 18, col, w, true)
			for i in 8:
				var d: = Vector2.from_angle(TAU * i / 8.0)
				g.draw_line(o + d * 5.5, o + d * 8.0, col, 2.4, true)


func _add_page(page: String, content: Control) -> void :
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.visible = false
	_body.add_child(content)
	_pages[page] = content


func _show_page(page: String) -> void :
	if not _pages.has(page) or not (_nav[page] as Button).visible:
		page = _first_page()
	_page = page
	for p in _pages:
		(_pages[p] as Control).visible = p == page
	for p in _nav:
		(_nav[p] as Button).set_pressed_no_signal(p == page)
		if _glyphs.has(p):
			(_glyphs[p] as Control).queue_redraw()
	if page == "Animation":
		_anim_page.refresh()



func _first_page() -> String:
	if _nav.has("Combat") and (_nav["Combat"] as Button).visible:
		return "Combat"
	for p in PAGES:
		if _nav.has(p) and (_nav[p] as Button).visible:
			return p
	return "Items"




func set_access(admin: bool, overworld: = false) -> void :
	_admin = admin
	var ow_only: = overworld and not admin
	for p in _nav:
		var show: = true
		if p == "Overworld":
			show = ow_only
		elif ow_only:
			show = p in ["World", "Items", "NPCs"]
		elif not admin and ADMIN_PAGES.has(p):
			show = false
		(_nav[p] as Button).visible = show
	for page in ADMIN_TABS:
		for title in ADMIN_TABS[page]:
			_tab_visible(str(page), str(title), admin)
	for title in ["Triggers", "Bots", "Slayer", "Players and arena", "Graphics", "Camera"]:
		_tab_visible("World", title, admin)
	_tab_visible("Items", "Loadouts", admin)
	if not ow_only and _ow_god != null:
		_ow_god.set_pressed_no_signal(false)
	for box in [_clog_box, _hitbox_box, _colliders_box, _diag_on]:
		if box != null:
			if not admin and (box as CheckButton).button_pressed:
				(box as CheckButton).button_pressed = false
			if box != _diag_on:
				(box as CheckButton).visible = admin
	if menu.pvp_scale_row != null:
		menu.pvp_scale_row.visible = admin
	if combat != null:
		combat.set_admin(admin)
	if _brand_sub != null:
		_brand_sub.text = "D E V   T O O L S" if admin else ("O V E R W O R L D" if ow_only else "P R A C T I C E")
	if _live_note != null:
		_live_note.text = "Changes apply at once, for everyone on the server" if admin else\
		("What you spawn stays in the overworld: your own things come back when you leave" if ow_only else "Your own room: nothing here touches anyone else")
	_show_page(_page)



func _tab_visible(page: String, title: String, on: bool) -> void :
	var v = _pages.get(page)
	if v == null or not _subtabs.has(v):
		return
	var first: Button = null
	var hid_current: = false
	for b in _subtabs[v]:
		var btn: = b as Button
		if btn.text == title:
			btn.visible = on
			if not on and btn.button_pressed:
				hid_current = true
		if btn.visible and first == null:
			first = btn
	if hid_current and first != null:
		first.button_pressed = true
		first.pressed.emit()



func open_page(page: String) -> void :
	_page = page
	_set_open(true)
	_show_page(page)



func _host(section: Control) -> Control:
	if section is ScrollContainer and section.get_child_count() > 0:
		var inner: = section.get_child(0)
		if not (inner is MarginContainer):
			section.remove_child(inner)
			var m: = MarginContainer.new()
			m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for side in ["right", "bottom"]:
				m.add_theme_constant_override("margin_" + side, 10)
			(inner as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			m.add_child(inner)
			section.add_child(m)

		(section as ScrollContainer).horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return section



func _tabbed(pairs: Array) -> Control:
	var have: Array = []
	for p in pairs:
		if p[1] != null:
			have.append(p)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	v.add_child(tabs)
	var stack: = MarginContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(stack)
	var group: = ButtonGroup.new()
	var buttons: Array = []
	for i in have.size():
		var content: Control = _host(have[i][1])
		content.visible = i == 0
		stack.add_child(content)
		var b: = Button.new()
		b.text = str(have[i][0])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		b.theme_type_variation = "SubTab"
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect( func():
			for k in stack.get_child_count():
				(stack.get_child(k) as Control).visible = k == i)
		tabs.add_child(b)
		buttons.append(b)
	tabs.visible = have.size() > 1
	_subtabs[v] = buttons
	return v



func test(arg: String) -> void :
	if PAGES.has(arg):
		_set_open(true)
		_show_page(arg)
	elif arg.begins_with("size="):
		var wh: = arg.get_slice("=", 1).split("x")
		_win.size = Vector2(float(wh[0]), float(wh[1]))
		_win.position = ((_root.size - _win.size) * 0.5).round()
		_clamp()
	elif arg.begins_with("tab=") and _subtabs.has(_pages.get(_page)):
		var bs: Array = _subtabs[_pages[_page]]
		var i: = clampi(int(arg.get_slice("=", 1)), 0, bs.size() - 1)
		(bs[i] as Button).button_pressed = true
		(bs[i] as Button).pressed.emit()
	elif arg.begins_with("drag="):
		var parts: = arg.get_slice("=", 1).split(":")
		var d: = parts[1].split(",") if parts.size() > 1 else PackedStringArray(["0", "0"])
		_test_drag(parts[0], Vector2(float(d[0]), float(d[1])))
	elif arg == "key=F10":
		for down in [true, false]:
			var ev: = InputEventKey.new()
			ev.keycode = KEY_F10
			ev.physical_keycode = KEY_F10
			ev.pressed = down
			Input.parse_input_event(ev)
	elif arg == "state":
		_test_state("state")
	elif arg.begins_with("click="):
		_test_click(arg.substr(6))
	elif arg.begins_with("slider="):
		_test_slider(arg.substr(7))
	elif arg.begins_with("item="):
		_test_item(arg.substr(5))
	elif arg == "probe":
		var info: = _info()
		var crowd_tab = _sections.get("Crowd")
		print("DEVPROBE bar=%s glow=%s keys=%d mix=%d preview=%s turn=%.2f sound=%s heard=%s" % [
			str(menu.hotkeys.show_bar) if menu.hotkeys != null else "-", str(menu.gfx.p.get("glow")) if menu.gfx != null else "-", 
			menu.director.keys.size() if menu.director != null else -1, (crowd_tab.cfg.get("mix", []) as Array).size() if crowd_tab != null else -1, 
			_anim_page.preview.shown(), _anim_page.preview._pivot.rotation.y, str(info.get("last_sound", "")), str(info.get("heard", ""))])
	elif arg.begins_with("wheel="):
		_test_wheel(int(arg.get_slice("=", 1)))
	elif arg.begins_with("diag="):
		if arg == "diag=print":
			print("DEVDIAG " + lag.line())
			print(lag.report())
			for sp in lag._spikes:
				print("DEVSPIKE %.0f ms  %s" % [float(sp[1]), str(sp[2])])
		elif arg == "diag=rec":
			lag.set_on(true)
			lag.set_recording(true)
		else:
			_diag_on.button_pressed = arg == "diag=1"
	elif arg.begins_with("clog="):
		if arg == "clog=print":
			print("DEVCLOG " + (clog.summary() if clog != null else "-"))
		else:
			_clog_box.button_pressed = arg == "clog=1"
	elif arg.begins_with("impact="):
		if arg == "impact=print":
			print("DEVIMPACT " + impact.summary())
		elif arg == "impact=log":
			impact.log_on = true
		else:
			_impact_on.button_pressed = arg == "impact=1"
	elif arg.begins_with("hitbox="):
		_hitbox_box.button_pressed = arg == "hitbox=1"
	elif arg.begins_with("colliders="):
		_colliders_box.button_pressed = arg == "colliders=1"
	elif arg == "pages":
		var nav: Array = []
		for p in PAGES:
			if _nav.has(p) and (_nav[p] as Button).visible:
				nav.append(p)
		var tabs: Array = []
		for page in nav:
			var names: Array = []
			for b in _subtabs.get(_pages.get(page), []):
				if (b as Button).visible:
					names.append((b as Button).text)
			tabs.append("%s:%s" % [page, "+".join(names)])
		print("DEVPAGES %s | %s" % [",".join(nav), " ".join(tabs)])
	elif arg == "where":
		var info: = _info()
		var at: Vector2 = info.get("pos", Vector2.ZERO)
		print("DEVWHERE %d,%d  weapon %s  class %s  status %s" % [int(at.x), int(at.y), str(info.get("weapon", "")), str(info.get("cls", "")), _status.text])
	else:
		combat.test(arg)


func _test_wheel(notches: int) -> void :
	var at: = _win.global_position + _win.size * 0.5
	for i in notches:
		for down in [true, false]:
			var ev: = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_WHEEL_DOWN
			ev.pressed = down
			ev.position = at
			ev.global_position = at
			Input.parse_input_event(ev)
		await get_tree().process_frame


func _find_button(node: Node, text: String) -> BaseButton:
	if node is BaseButton and (node as Control).is_visible_in_tree() and str(node.get("text")) == text:
		return node
	for c in node.get_children():
		var hit: = _find_button(c, text)
		if hit != null:
			return hit
	return null



func _reveal(c: Control) -> void :
	var n: Node = c.get_parent()
	while n != null and n != _win:
		if n is ScrollContainer:
			(n as ScrollContainer).ensure_control_visible(c)
		n = n.get_parent()


func _test_click(text: String) -> void :
	var b: = _find_button(_win, text)
	if b == null:
		print("DEVCLICK %s: no such button on screen" % text)
		return
	_reveal(b)
	await get_tree().process_frame
	await get_tree().process_frame


	b.notification(Control.NOTIFICATION_MOUSE_ENTER)
	await _mouse(b.global_position + b.size * 0.5, Vector2.ZERO)
	await get_tree().create_timer(0.7).timeout
	print("DEVCLICK %s: status %s" % [text, _status.text])
	if OS.has_environment("DEV_CLICK_DEBUG"):
		print("DEVCLICKDBG %s at %s size %s pressed %s win %s %s" % [text, b.global_position, b.size, b.button_pressed, _win.position, _win.size])


func _find_list(node: Node) -> ItemList:
	if node is ItemList and (node as Control).is_visible_in_tree():
		return node
	for c in node.get_children():
		var hit: = _find_list(c)
		if hit != null:
			return hit
	return null


func _test_item(prefix: String) -> void :
	var list: = _find_list(_win)
	if list == null:
		print("DEVITEM %s: no list on screen" % prefix)
		return
	for i in list.item_count:
		if list.get_item_text(i).begins_with(prefix):
			var r: = list.get_item_rect(i)
			await _mouse(list.global_position + r.get_center(), Vector2.ZERO)
			await get_tree().create_timer(0.7).timeout
			print("DEVITEM %s: clicked '%s'  status %s" % [prefix, list.get_item_text(i), _status.text])
			return
	print("DEVITEM %s: no such item (%d in the list)" % [prefix, list.item_count])


func _test_slider(spec: String) -> void :
	var gk: = spec.get_slice(":", 0).split("/")
	var ratio: = float(spec.get_slice(":", 1))
	for id in combat._rows:
		var e: Dictionary = combat._rows[id]
		var sl: HSlider = e["slider"]
		if str(e["key"]) != gk[1] or str((e["group"] as Callable).call()) != gk[0] or not sl.is_visible_in_tree():
			continue
		_reveal(sl)
		await get_tree().process_frame
		await get_tree().process_frame
		var now: = (sl.value - sl.min_value) / (sl.max_value - sl.min_value)
		var y: = sl.global_position.y + sl.size.y * 0.5
		var x0: = sl.global_position.x + 8.0 + (sl.size.x - 16.0) * now
		var x1: = sl.global_position.x + 8.0 + (sl.size.x - 16.0) * ratio
		await _mouse(Vector2(x0, y), Vector2(x1 - x0, 0.0))
		await get_tree().create_timer(0.7).timeout
		print("DEVSLIDER %s/%s: slider %s  server %s" % [gk[0], gk[1], combat._num(sl.value), combat._num(combat._value(gk[0], gk[1]))])
		return
	print("DEVSLIDER %s: not on screen" % spec)


func _test_state(what: String) -> void :
	print("DEVWIN %s: open %s  pos %d,%d  size %dx%d  mouse %s  page %s" % [what, visible, int(_win.position.x), int(_win.position.y), int(_win.size.x), int(_win.size.y), 
		"captured" if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else "free", _page])



func _test_drag(what: String, by: Vector2) -> void :
	var from: = _win.position + Vector2(60, 18)
	match what:
		"corner": from = _win.position + _win.size - Vector2(6, 6)
		"right": from = _win.position + Vector2(_win.size.x - 2, _win.size.y * 0.5)
		"bottom": from = _win.position + Vector2(_win.size.x * 0.5, _win.size.y - 2)
		"at":
			from = by
			by = Vector2.ZERO
		"outside": from = Vector2(_win.position.x - 70.0, _win.position.y + 200.0) if _win.position.x > 90.0 else Vector2(_win.position.x + _win.size.x + 60.0, _win.position.y + 200.0)
		"preview": from = _anim_page.preview.global_position + _anim_page.preview.size * 0.5 - by * 0.5
		"nav": from = (_nav["World"] as Control).global_position + (_nav["World"] as Control).size * 0.5
	await _mouse(from, by)
	_test_state("%s by %d,%d" % [what, int(by.x), int(by.y)])



func _mouse(from: Vector2, by: Vector2) -> void :
	var press: = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.position = from
	press.global_position = from
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame
	var steps: = 6 if by.length() > 0.0 else 0
	for i in steps:
		var mv: = InputEventMouseMotion.new()
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		mv.position = from + by * float(i + 1) / float(steps)
		mv.global_position = mv.position
		mv.relative = by / float(steps)
		Input.parse_input_event(mv)
		await get_tree().process_frame
	var up: = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = from + by
	up.global_position = from + by
	Input.parse_input_event(up)
	await get_tree().process_frame
	await get_tree().process_frame





func _at(ev: InputEvent) -> Vector2:
	return (ev as InputEventMouse).global_position


func _bar_input(ev: InputEvent) -> void :
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_drag = ev.pressed
		_drag_from = _at(ev) - _win.position
		if not ev.pressed:
			_save_geometry()
		if ev.pressed and ev.double_click:
			_fill()
	elif ev is InputEventMouseMotion and _drag:
		_win.position = _at(ev) - _drag_from
		_clamp()


func _grip_input(ev: InputEvent, kind: int) -> void :
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_resize = kind if ev.pressed else 0
		_resize_from = _at(ev)
		_size_from = _win.size
		if not ev.pressed:
			_save_geometry()
	elif ev is InputEventMouseMotion and _resize != 0:
		var d: = _at(ev) - _resize_from
		var want: = _size_from
		if _resize & 1:
			want.x += d.x
		if _resize & 2:
			want.y += d.y
		_win.size = want
		_clamp()



func _fill() -> void :
	var vp: = _root.size
	if _win.size.x >= vp.x - 40.0 and _win.size.y >= vp.y - 40.0:
		_win.size = Vector2(minf(1240.0, vp.x - 60.0), minf(800.0, vp.y - 60.0))
		_win.position = ((vp - _win.size) * 0.5).round()
	else:
		_win.position = Vector2(12, 12)
		_win.size = vp - Vector2(24, 24)
	_clamp()
	_save_geometry()



func _clamp() -> void :
	if _win == null:
		return
	var vp: = _root.size if _root.size.x > 0.0 else get_viewport().get_visible_rect().size
	var mn: = Vector2(minf(MIN_SIZE.x, vp.x), minf(MIN_SIZE.y, vp.y))
	_win.size = Vector2(clampf(_win.size.x, mn.x, vp.x), clampf(_win.size.y, mn.y, vp.y))
	_win.position = Vector2(clampf(_win.position.x, 120.0 - _win.size.x, vp.x - 120.0), clampf(_win.position.y, 0.0, vp.y - 40.0)).round()


func _save_geometry() -> void :
	var f: = FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"x": _win.position.x, "y": _win.position.y, "w": _win.size.x, "h": _win.size.y, "page": _page, 
			"opacity": _opacity, "play_opacity": _play_opacity, "clog": _clog_saved, "hitbox": _hitbox_box.button_pressed}))


func _load_geometry() -> void :
	var vp: = get_viewport().get_visible_rect().size
	_win.size = Vector2(minf(1240.0, vp.x - 60.0), minf(800.0, vp.y - 60.0))
	_win.position = ((vp - _win.size) * 0.5).round()
	var f: FileAccess = null
	if FileAccess.file_exists(SAVE_FILE):
		f = FileAccess.open(SAVE_FILE, FileAccess.READ)
	if f != null:
		var d = JSON.parse_string(f.get_as_text())
		if typeof(d) == TYPE_DICTIONARY:
			_win.size = Vector2(float(d.get("w", _win.size.x)), float(d.get("h", _win.size.y)))
			_win.position = Vector2(float(d.get("x", _win.position.x)), float(d.get("y", _win.position.y)))
			_opacity = clampf(float(d.get("opacity", 1.0)), 0.4, 1.0)
			_play_opacity = clampf(float(d.get("play_opacity", 0.82)), 0.15, 1.0)
			if bool(d.get("clog", false)):
				_clog_box.set_pressed.call_deferred(true)
			if bool(d.get("hitbox", false)):
				_hitbox_box.set_pressed.call_deferred(true)
			if not OS.get_cmdline_user_args().has("--devopen"):
				_page = str(d.get("page", _page))
	_clamp()
	_show_page(_page)




func is_open() -> bool:
	return visible



func toggle() -> void :
	if not visible:
		_set_open(true)
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_set_open(false)


func _open() -> void :
	_set_open(true)


func close() -> void :
	_set_open(false)


func _set_open(on: bool) -> void :
	if on == visible:
		return
	visible = on
	if on:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_key_hint.text = Binds.key_name("practice")
		_key_close.tooltip_text = "Close (%s)" % Binds.key_name("practice")
		_clamp()
		if menu.has_method("on_shown"):
			menu.on_shown()
		_show_page(_page)
	else:
		_drop_focus()
		_save_geometry()
		_drag = false
		_resize = 0



func _drop_focus() -> void :
	var owner_ctrl: = _root.get_viewport().gui_get_focus_owner()
	if owner_ctrl != null and _win.is_ancestor_of(owner_ctrl):
		owner_ctrl.release_focus()


func _process(_delta: float) -> void :
	if lag != null and _diag_text != null and visible and _diag_text.is_visible_in_tree():
		_diag_t -= _delta
		if _diag_t <= 0.0:
			_diag_t = 0.25
			_diag_text.text = lag.report() if lag.on else "Switch Measure on. Nothing is measured, asked of the server or written while it is off."
	if not visible:
		_anim_page.loop_anim = ""
		return
	var playing: = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if playing:
		_drop_focus()
		_drag = false
		_resize = 0
	_win.modulate.a = _opacity * (_play_opacity if playing else 1.0)

	if "mouse_behavior_recursive" in _win:
		_win.set("mouse_behavior_recursive", 1 if playing else 2)
	_anim_page.tick()



func set_on_top(_on: bool) -> void :
	pass




func on_tune(table: Dictionary) -> void :
	combat.on_tune(table)



func on_rise(v: float) -> void :
	if _rise_slider == null:
		return
	_rise_slider.set_value_no_signal(v)
	_rise_label.text = "Slope %.1f" % v


func on_tune_name(live: String) -> void :
	combat.on_name(live)


func on_defaults(table: Dictionary) -> void :
	combat.on_defaults(table)


func on_animpacks(m: Dictionary) -> void :
	combat.on_animpacks(m)


func on_weapon_tune(w: Dictionary) -> void :
	combat.on_weapon_tune(w)


func on_kinds(m: Dictionary) -> void :
	combat.on_kinds(m)


func on_anims(table: Dictionary) -> void :
	combat.on_anims(table)


func login_lines() -> Array:
	return combat.login_lines()


func _model_page() -> Control:
	var box: = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var note: = Label.new()
	note.text = "Cosmetic NPC appearance, visible to other players. Equipment and combat stats stay unchanged. Resets on logout."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var search: = LineEdit.new()
	search.placeholder_text = "Search available models by name or NPC ID"
	box.add_child(search)
	var list: = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.y = 180
	list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(list)
	var selected: = Label.new()
	selected.text = "Select a model below."
	selected.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(selected)
	var row: = HBoxContainer.new()
	var apply: = Button.new()
	apply.text = "Use selected model"
	apply.disabled = true
	apply.pressed.connect( func():
		var picks: = list.get_selected_items()
		if not picks.is_empty():
			menu.command.emit("devmodel %d" % int(list.get_item_metadata(picks[0]))))
	row.add_child(apply)
	var restore: = Button.new()
	restore.text = "Restore player"
	restore.pressed.connect( func(): menu.command.emit("devmodel -1"))
	row.add_child(restore)
	box.add_child(row)
	list.item_selected.connect( func(i):
		selected.text = list.get_item_text(i)
		apply.disabled = false)
	var available: Array = []
	var refill: = func(query: String):
		list.clear()
		apply.disabled = true
		selected.text = "Select a model below."
		for id in available:
			var title: = "%s (%d)" % [str(menu.npc_names[id]), id]
			if query.strip_edges().is_empty() or query.to_lower() in title.to_lower():
				list.add_item(title)
				list.set_item_metadata(list.item_count - 1, id)
				list.set_item_tooltip(list.item_count - 1, title)

	var fill: = func():
		if not available.is_empty() or not box.is_visible_in_tree():
			return
		var pack = preload("res://npc_pack.gd").shared()
		for id in menu.npc_names:
			if FileAccess.file_exists("res://assets/npc/npc_%d.json" % int(id)) or pack.has(int(id)):
				available.append(int(id))
		available.sort()
		refill.call(search.text)
	box.visibility_changed.connect(fill)
	search.text_changed.connect(refill)
	return box




func _overworld_page() -> Control:
	var scroll: = ScrollContainer.new()
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)
	var card: VBoxContainer = menu._card(v, "Exploring")
	var how: = Label.new()
	how.text = OW_HOW
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(420, 0)
	card.add_child(how)
	var god: = CheckButton.new()
	god.text = "God mode"
	god.tooltip_text = "Monsters can not hurt you"
	god.toggled.connect( func(on): menu._send("devgod %d" % (1 if on else 0), "God mode %s" % ("on" if on else "off")))
	_ow_god = god
	card.add_child(god)
	var row: = HFlowContainer.new()
	row.add_child(menu._button("Heal to full", func(): menu._send("devheal", "Healed")))
	row.add_child(menu._button("Restore special", func(): menu._send("devspecfill", "Special attack full")))
	row.add_child(menu._button("Despawn my last npc", func(): menu._send("devundo")))
	row.add_child(menu._button("Home", func(): menu._send("home", "Home")))
	card.add_child(row)
	return scroll




func _animation_page() -> Control:
	_anim_page = Anim.new()
	_anim_page.info_cb = func(): return _info()
	_anim_page.note.connect( func(text: String): _say(text))
	return _anim_page






func _impact_page() -> Control:
	var scroll: = ScrollContainer.new()
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	if impact == null:
		return scroll
	var card: VBoxContainer = menu._card(v, "Impact feedback")
	var how: = Label.new()
	how.text = "What a hit that landed looks and feels like: the two models hold for a moment, the one hit leans away, the camera gets a knock. It is drawn only: no damage, speed, stamina or timing changes, and nobody is stunned. Off shows hits as they were before."
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(420, 0)
	card.add_child(how)
	var row: = HBoxContainer.new()
	_impact_on = CheckButton.new()
	_impact_on.text = "Impact feedback"
	_impact_on.focus_mode = Control.FOCUS_NONE
	_impact_on.button_pressed = impact.is_on()
	_impact_on.toggled.connect( func(on: bool):
		impact.cfg["on"] = on
		impact.save())
	row.add_child(_impact_on)
	var reset: = Button.new()
	reset.text = "Reset the values"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect( func():
		impact.reset()
		for k in _impact_sliders:
			var parts: PackedStringArray = str(k).split(".")
			(_impact_sliders[k][0] as HSlider).set_value_no_signal(float(impact.cfg[parts[0]][parts[1]]))
			(_impact_sliders[k][1] as Label).text = _impact_num(float(impact.cfg[parts[0]][parts[1]])))
	row.add_child(reset)
	card.add_child(row)
	for t in impact.TIERS:
		var tc: VBoxContainer = menu._card(v, str(t[1]))
		for r in impact.ROWS:
			_impact_row(tc, str(t[0]), r)
	var gc: VBoxContainer = menu._card(v, "Specials, blocks, parries")
	for r in impact.GENERAL:
		_impact_row(gc, "general", r)
	return scroll


func _impact_num(x: float) -> String:
	return ("%.2f" % x) if absf(x) < 10.0 and absf(x - roundf(x)) > 0.001 else str(int(roundf(x)))


func _impact_row(card: VBoxContainer, group: String, r: Array) -> void :
	var row: = HBoxContainer.new()
	var l: = Label.new()
	l.text = str(r[1])
	l.custom_minimum_size = Vector2(300, 0)
	row.add_child(l)
	var sl: = HSlider.new()
	sl.min_value = float(r[2])
	sl.max_value = float(r[3])
	sl.step = float(r[4])
	sl.custom_minimum_size = Vector2(240, 18)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.focus_mode = Control.FOCUS_NONE
	sl.value = float(impact.cfg[group][str(r[0])])
	var num: = Label.new()
	num.custom_minimum_size = Vector2(60, 0)
	num.text = _impact_num(sl.value)
	var key: = str(r[0])
	sl.value_changed.connect( func(x: float):
		impact.cfg[group][key] = x
		num.text = _impact_num(x)
		impact.save())
	row.add_child(sl)
	row.add_child(num)
	card.add_child(row)
	_impact_sliders[group + "." + key] = [sl, num]



func _diag_page() -> Control:
	var scroll: = ScrollContainer.new()
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)
	_lag_card(v)
	var card: VBoxContainer = menu._card(v, "Timing diagnostics")
	var row: = HFlowContainer.new()
	_diag_on = CheckButton.new()
	_diag_on.text = "Measure"
	_diag_on.focus_mode = Control.FOCUS_NONE
	_diag_on.tooltip_text = "Frame times, a ping twice a second, the server's own pace and the fate of each of my inputs. It only measures."
	row.add_child(_diag_on)
	var rec: = CheckButton.new()
	rec.text = "Record to lag_trace.jsonl"
	rec.focus_mode = Control.FOCUS_NONE
	rec.tooltip_text = "Every input, what the server did with it and when (on one clock), corrections and long frames: one line each, in the game's settings folder. A new file each time it is switched on."
	row.add_child(rec)
	var over: = CheckButton.new()
	over.text = "One line over the game"
	over.focus_mode = Control.FOCUS_NONE
	row.add_child(over)
	_diag_on.toggled.connect( func(on: bool):
		if lag != null:
			lag.set_on(on)
		if not on:
			rec.set_pressed_no_signal(false))
	rec.toggled.connect( func(on: bool):
		if on and not _diag_on.button_pressed:
			_diag_on.button_pressed = true
		if lag != null:
			lag.set_recording(on))
	over.toggled.connect( func(on: bool):
		if on and not _diag_on.button_pressed:
			_diag_on.button_pressed = true
		if lag != null:
			lag.overlay = on)
	card.add_child(row)
	_diag_text = Label.new()
	_diag_text.add_theme_font_size_override("font_size", 13)
	_diag_text.text = "Switch Measure on."
	card.add_child(_diag_text)
	var how: = Label.new()
	how.text = "Lag from the network shows as a long round trip. A stutter that is only on this PC shows as long frames with a normal round trip. A server that falls behind shows as late or missed steps. Gear, food and prayers are carried out on the 600 ms game cycle on purpose: their wait is the rule, not lag."
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(420, 0)
	how.add_theme_color_override("font_color", DIM)
	card.add_child(how)
	return scroll


const LAG_PRESETS: = [0, 100, 200, 300, 450, 600, 1000]


func _lag_card(v: VBoxContainer) -> void :
	var card: VBoxContainer = menu._card(v, "Fake latency")
	var row: = HFlowContainer.new()
	for ms in LAG_PRESETS:
		var b: Button = menu._button("Off" if ms == 0 else "%d ms" % ms, func(): _ask_lag(ms))
		b.focus_mode = Control.FOCUS_NONE
		row.add_child(b)
	card.add_child(row)
	var line: = HBoxContainer.new()
	_lag_slider = HSlider.new()
	_lag_slider.max_value = 1000.0
	_lag_slider.step = 10.0
	_lag_slider.custom_minimum_size = Vector2(240, 18)
	_lag_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lag_slider.focus_mode = Control.FOCUS_NONE
	var dragging: = [false]
	_lag_slider.drag_started.connect( func(): dragging[0] = true)
	_lag_slider.drag_ended.connect( func(_changed: bool):
		dragging[0] = false
		_ask_lag(int(_lag_slider.value)))
	_lag_slider.value_changed.connect( func(x: float):
		_lag_label.text = "%d ms" % int(x)
		if not dragging[0]:
			_ask_lag(int(x)))
	line.add_child(_lag_slider)
	_lag_label = Label.new()
	_lag_label.text = "Off"
	line.add_child(_lag_label)
	card.add_child(line)
	var how: = Label.new()
	how.text = "Added to your real ping, half on the way out and half on the way back. Only you get it, and it ends when you log out. Test servers only."
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(420, 0)
	how.add_theme_color_override("font_color", DIM)
	card.add_child(how)


func _ask_lag(ms: int) -> void :
	_lag_label.text = "Asking the server..."
	menu.command.emit("testlag %d" % ms)



func on_testlag(ms: int) -> void :
	_lag_slider.set_value_no_signal(maxi(ms, 0))
	_lag_label.text = "Not allowed: this is not a test server" if ms < 0 else ("Off" if ms == 0 else "%d ms added" % ms)


func _window_page() -> Control:
	var scroll: = ScrollContainer.new()
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)
	var card: VBoxContainer = menu._card(v, "This window")
	var how: = Label.new()
	how.text = "Drag the top bar to move it; drag the right edge, the bottom edge or the corner to resize it; double click the top bar to fill the view. Click the game to play with the window still up, press the dev tools key to get the cursor back, and again to close it."
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(420, 0)
	card.add_child(how)
	for spec in [["Opacity", "_opacity", 0.4], ["Opacity while you play (x)", "_play_opacity", 0.15]]:
		var row: = HBoxContainer.new()
		var l: = Label.new()
		l.text = str(spec[0])
		l.custom_minimum_size = Vector2(240, 0)
		row.add_child(l)
		var sl: = HSlider.new()
		sl.min_value = float(spec[2])
		sl.max_value = 1.0
		sl.step = 0.01
		sl.custom_minimum_size = Vector2(240, 18)
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.focus_mode = Control.FOCUS_NONE
		var prop: = str(spec[1])
		sl.value = float(get(prop))
		sl.value_changed.connect( func(x: float):
			set(prop, x)
			_save_geometry())
		row.add_child(sl)
		card.add_child(row)

	var ui_card: VBoxContainer = menu._card(v, "Game interface")
	var ui_note: = Label.new()
	ui_note.text = "Makes everything of the game's interface (the tabs, the minimap, the chat, the orbs, the panels) smaller or bigger. 100 % is the UI size picked in Settings; this is for testing and is not saved."
	ui_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui_note.custom_minimum_size = Vector2(420, 0)
	ui_card.add_child(ui_note)
	var us: = preload("res://ui_scale.gd")
	var ui_row: = HBoxContainer.new()
	var ui_label: = Label.new()
	ui_label.text = "UI scale"
	ui_label.custom_minimum_size = Vector2(240, 0)
	ui_row.add_child(ui_label)
	var ui_slider: = HSlider.new()
	ui_slider.min_value = us.USER_MIN * 100.0
	ui_slider.max_value = us.USER_MAX * 100.0
	ui_slider.step = 5.0
	ui_slider.custom_minimum_size = Vector2(240, 18)
	ui_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ui_slider.focus_mode = Control.FOCUS_NONE
	ui_slider.value = us.user_scale() * 100.0
	var ui_value: = Label.new()
	ui_value.text = "%d %%" % int(ui_slider.value)
	ui_value.custom_minimum_size = Vector2(60, 0)
	ui_slider.value_changed.connect( func(x: float):
		ui_value.text = "%d %%" % int(x)
		us.set_user(x / 100.0, false))
	ui_slider.drag_ended.connect( func(_changed: bool): us.save_user())
	ui_row.add_child(ui_slider)
	ui_row.add_child(ui_value)
	var ui_reset: = Button.new()
	ui_reset.text = "100 %"
	ui_reset.focus_mode = Control.FOCUS_NONE
	ui_reset.pressed.connect( func(): ui_slider.value = 100.0)
	ui_row.add_child(ui_reset)
	ui_card.add_child(ui_row)
	var reset: = Button.new()
	reset.text = "Reset the size and position"
	reset.focus_mode = Control.FOCUS_NONE
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect( func():
		var vp: = _root.size
		_win.size = Vector2(minf(1240.0, vp.x - 60.0), minf(800.0, vp.y - 60.0))
		_win.position = ((vp - _win.size) * 0.5).round()
		_clamp()
		_save_geometry())
	card.add_child(reset)
	return scroll




func _load_my() -> void :
	_my_loads.clear()
	var data = null
	if FileAccess.file_exists(MY_LOADOUTS):
		data = JSON.parse_string(FileAccess.get_file_as_string(MY_LOADOUTS))
	for i in MY_SLOTS:
		var e: Dictionary = {"name": "Loadout %d" % (i + 1), "worn": [], "inv": [], "auto": false}
		if data is Array and i < (data as Array).size() and data[i] is Dictionary:
			e.merge(data[i], true)
		_my_loads.append(e)


func _save_my() -> void :
	var f: = FileAccess.open(MY_LOADOUTS, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_my_loads, " "))


func _my_empty(e: Dictionary) -> bool:
	for it in e.get("worn", []) + e.get("inv", []):
		if int(it[0]) > 0:
			return false
	return true



func _my_summary(e: Dictionary) -> String:
	var worn: Array = e.get("worn", [])
	var meta: Dictionary = items_cb.call().get("meta", {}) if items_cb.is_valid() else {}
	var weapon: = ""
	if worn.size() > 3 and int(worn[3][0]) > 0:
		weapon = str(meta.get(int(worn[3][0]), {}).get("n", "item %d" % int(worn[3][0])))
	var nw: = worn.filter( func(it): return int(it[0]) > 0).size()
	var ni: int = (e.get("inv", []) as Array).filter( func(it): return int(it[0]) > 0).size()
	return "%s%d worn, %d in the pack" % [(weapon + ", ") if weapon != "" else "", nw, ni]



static func my_line(e: Dictionary) -> String:
	var worn: Array = []
	for it in e.get("worn", []):
		if int(it[0]) > 0:
			worn.append("%d:%d" % [int(it[0]), maxi(int(it[1]), 1)])
	var pack: Array = []
	var inv: Array = e.get("inv", [])
	for s in inv.size():
		if int(inv[s][0]) > 0:
			pack.append("%d:%d:%d" % [s, int(inv[s][0]), maxi(int(inv[s][1]), 1)])
	return "myload %s %s" % [",".join(worn) if not worn.is_empty() else "-", ",".join(pack) if not pack.is_empty() else "-"]


func save_my(i: int) -> void :
	if not items_cb.is_valid():
		return
	var now: Dictionary = items_cb.call()
	_my_loads[i]["worn"] = (now.get("worn", []) as Array).duplicate(true)
	_my_loads[i]["inv"] = (now.get("inv", []) as Array).duplicate(true)
	_save_my()
	_status.text = "Saved %s: %s" % [str(_my_loads[i].get("name", "")), _my_summary(_my_loads[i])]

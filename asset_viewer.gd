extends Control












const Style: = preload("res://arena_style.gd")
const UiStyle: = preload("res://ui_style.gd")
const Win: = preload("res://osrs_window.gd")
const Character: = preload("res://character.gd")
const NpcPack: = preload("res://npc_pack.gd")
const Fx: = preload("res://fx.gd")
const LIFTS: = [["Ground", 0.0], ["Chest", 92.0 / 128.0], ["Head", 124.0 / 128.0]]

const ROWS: = 400
const SIDE_W: = 350.0
const BODY_ROW: = -1

var _items: Array = []
var _npcs: Array = []
var _gfx: Array = []
var _fx: Node3D
var _lift: = -1.0
var _lift_buttons: = {}
var _cycle: = 0.0
var _want_guess: = false
var _whole: = false
var _whole_button: Button
var _chain: Array = []
var _chain_at: = -1
var _anim_names: = {}
var _mode: = "item"
var _sel: = BODY_ROW
var _sel_name: = "Player body"
var _body: = "a"
var _clip: = ""
var _rate: = 1.0
var _paused: = false
var _with_clip: = true

var _search: LineEdit
var _list: ItemList
var _anim_search: LineEdit
var _anim_list: ItemList
var _anim_title: Label
var _name_label: Label
var _clip_label: Label
var _status: Label
var _body_buttons: = {}
var _rate_buttons: = {}
var _pause: Button
var _play_buttons: Array = []
var _clip_toggle: Button
var _tabs: = {}

var _vp: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _ch: Node3D
var _static: Node3D
var _yaw: = 0.35
var _pitch: = 0.18
var _dist: = 3.5
var _centre: = Vector3(0, 0.8, 0)

var _python: = "?"
var _python_mutex: = Mutex.new()
var _thread: Thread
var _job: = 0


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().title = "Skull Slayer - Asset viewer"
	Style.k = 1.0
	UiStyle.osrs_popups(1080.0)
	_load_data()
	_build()
	_fill_list()
	_show()
	_self_check()




func _self_check() -> void :
	var args: = OS.get_cmdline_user_args()
	var at: = args.find("--shot")
	if at < 0 or at + 1 >= args.size():
		return
	var pick: = args.find("--pick")
	if pick >= 0 and pick + 1 < args.size():
		var parts: = args[pick + 1].split(":")
		_set_mode(parts[0])
		_sel = int(parts[1])
		_sel_name = "%s %d" % [parts[0], _sel]
		for row in _rows():
			if int(row[0]) == _sel:
				_sel_name = str(row[1])
		_want_guess = _mode == "gfx"
		_whole = args.has("--whole")
		_show()
	var find: = args.find("--find")
	if find >= 0 and find + 1 < args.size():
		_search.text = args[find + 1]
		_fill_list()
	var clip: = args.find("--clip")
	if clip >= 0 and clip + 1 < args.size() and _ch != null:
		_want_guess = false
		_clip = args[clip + 1]
		_restart()
		_fill_anims()
		if _whole and _mode == "gfx":
			_build_chain(false)
	var settled: = 0
	while settled < 10:
		settled = 0 if _status.text.begins_with("Reading the graphic") else settled + 1
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	if args.has("--export"):
		_export(false)
		while _status.text == "Exporting ...":
			await get_tree().process_frame
		print("VIEWER export: ", _status.text)
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if img != null:
		img.save_png(args[at + 1])
	print("VIEWER shot: ", args[at + 1] if img != null else "(headless, none)", " shown: ", _name_label.text, " clips: ", _anim_list.item_count, 
		" clip: ", _clip, " ", _anim_names.get(_clip, ""), " graphic: ", "shown, %.2f s" % _fx_length() if _fx != null else "none", " status: ", _status.text, 
		" stages: ", _chain.map( func(s): return "%s%s@%.1f" % [s[0], "+graphic" if s[1] != null else "", s[2]]))
	get_tree().quit()




func _json(path: String):
	var f: = FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f != null else null


func _load_data() -> void :
	var worn: = {}
	for n in DirAccess.get_files_at("res://assets/wear"):
		if n.ends_with(".json"):
			worn[n.get_basename()] = true
	for path in ["res://assets/ui/items.json", "res://assets/original/items.json"]:
		var raw = _json(path)
		if not (raw is Dictionary):
			continue
		for k in raw:
			var e = raw[k]
			if e is Dictionary and not e.has("c") and str(e.get("n", "")) != "" and str(e.get("n", "")) != "null":
				_items.append([int(k), str(e["n"]), worn.has(str(k))])
	_items.sort_custom( func(a, b): return a[1].naturalnocasecmp_to(b[1]) < 0 if a[1] != b[1] else a[0] < b[0])
	var pack = NpcPack.shared()
	var names = _json("res://assets/npc_all.json")
	if names is Dictionary:
		for k in names:
			var nm: = UiStyle.untag(str(names[k]))
			if nm != "" and nm != "null" and (pack.has(int(k)) or FileAccess.file_exists("res://assets/npc/npc_%d.json" % int(k))):
				_npcs.append([int(k), nm])
	_npcs.sort_custom( func(a, b): return a[1].naturalnocasecmp_to(b[1]) < 0 if a[1] != b[1] else a[0] < b[0])
	var labels = _json("res://anim_labels.json")
	if labels is Dictionary:
		for k in labels:
			if labels[k] is Dictionary and labels[k].has("s"):
				_anim_names[str(k)] = str(labels[k]["s"])

	var game: = {}
	for n in DirAccess.get_files_at("res://assets/gfx"):
		if n.ends_with(".json") and n.get_basename().is_valid_int():
			game[int(n.get_basename())] = true
	var sym: = FileAccess.open(_repo().path_join("rsmod/.data/symbols/spotanim.sym"), FileAccess.READ)
	while sym != null and not sym.eof_reached():
		var p: = sym.get_line().strip_edges().split("\t")
		if p.size() == 2 and p[0].is_valid_int():
			_gfx.append([int(p[0]), p[1], game.has(int(p[0]))])
			game.erase(int(p[0]))
	for id in game:
		_gfx.append([id, "graphic %d" % id, true])
	_gfx.sort_custom( func(a, b): return a[0] < b[0])



func _rows() -> Array:
	return _items if _mode == "item" else (_npcs if _mode == "npc" else _gfx)




func _build() -> void :
	var back: = ColorRect.new()
	back.color = UiStyle.BG_WINDOW
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var margin: = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	add_child(margin)
	var rows: = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	margin.add_child(rows)
	var cols: = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8)
	rows.add_child(cols)


	var left: = _panel(cols, SIDE_W)
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	left.add_child(tabs)
	for t in [["item", "Items"], ["npc", "NPCs"], ["gfx", "Graphics"]]:
		var b: = Style.button(t[1], _set_mode.bind(t[0]), true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
		_tabs[t[0]] = b
	_search = _field("Search by name or id")
	_search.text_changed.connect( func(_t): _fill_list())
	left.add_child(_search)
	_list = _item_list()
	_list.item_selected.connect(_picked)
	left.add_child(_list)


	var mid: = VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 8)
	cols.add_child(mid)
	mid.add_child(_stage())
	var bar: = HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 6)
	mid.add_child(bar)
	for t in [["a", "Male"], ["b", "Female"], ["", "No body"]]:
		var b: = _small(Style.button(t[1], _set_body.bind(t[0]), true))
		bar.add_child(b)
		_body_buttons[t[0]] = b
	var gap: = Control.new()
	gap.custom_minimum_size = Vector2(18, 0)
	bar.add_child(gap)
	_pause = _small(Style.button("Pause", _toggle_pause, true))
	_play_buttons = [_pause, _small(Style.button("Frame back", _step.bind(-1))), _small(Style.button("Frame on", _step.bind(1)))]
	for b in _play_buttons:
		bar.add_child(b)
	for r in [0.25, 0.5, 1.0]:
		var b: = _small(Style.button("%sx" % str(r).trim_suffix(".0"), _set_rate.bind(r), true))
		b.tooltip_text = "Playback speed"
		bar.add_child(b)
		_rate_buttons[r] = b
	var gap2: = Control.new()
	gap2.custom_minimum_size = Vector2(18, 0)
	bar.add_child(gap2)
	for l in LIFTS:
		var b: = _small(Style.button(l[0], _set_lift.bind(l[1]), true))
		b.tooltip_text = "Where the graphic sits on the player"
		bar.add_child(b)
		_lift_buttons[l[1]] = b
	var replay: = _small(Style.button("Replay", _restart))
	replay.tooltip_text = "Start the move and the graphic again, together"
	bar.add_child(replay)
	_play_buttons.append(replay)
	_whole_button = _small(Style.button("Every stage", _toggle_whole, true))
	_whole_button.tooltip_text = "Play the move's numbered stages one after another (stage 1, 2, 3 ...), each with the graphic of the same number"
	bar.add_child(_whole_button)


	var right: = _panel(cols, SIDE_W)
	_anim_title = Style.label("Animations", 24, Style.GOLD)
	_anim_title.clip_text = true
	right.add_child(_anim_title)
	_anim_search = _field("Search clips")
	_anim_search.text_changed.connect( func(_t): _fill_anims())
	right.add_child(_anim_search)
	_anim_list = _item_list()
	_anim_list.item_selected.connect(_anim_picked)
	right.add_child(_anim_list)


	var foot: = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	rows.add_child(foot)
	var export: = Style.button("Export .glb", _export.bind(false))
	Style.go_button(export)
	foot.add_child(export)
	foot.add_child(Style.button("Open in Blender", _export.bind(true)))
	foot.add_child(Style.button("Open folder", _open_folder))
	_clip_toggle = Style.button("With skeleton and clip", func(): _with_clip = _clip_toggle.button_pressed, true)
	_clip_toggle.button_pressed = true
	_clip_toggle.tooltip_text = "On: the export has one bone per body part and the animation that is playing. Off: the model only."
	foot.add_child(_clip_toggle)
	_status = Style.label("Pick something on the left. Drag the model to turn it, wheel to zoom.", 14, Style.TEXT)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.size_flags_vertical = Control.SIZE_FILL
	foot.add_child(_status)
	_sync_buttons()



func _small(b: Button) -> Button:
	Style.osrs(b, 14, true)
	return b


func _panel(parent: Control, width: float) -> VBoxContainer:
	var p: = PanelContainer.new()
	var sb: StyleBox = Style.box(Style.PANEL, Style.EDGE, 2, 3)
	if sb is StyleBoxFlat:
		(sb as StyleBoxFlat).shadow_size = 0
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(width, 0)
	parent.add_child(p)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	return v


func _flat(bg: Color, edge: Color, border: = 1) -> StyleBox:
	var sb: StyleBox = Style.box(bg, edge, border, 2)
	if sb is StyleBoxFlat:
		(sb as StyleBoxFlat).shadow_size = 0
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _field(hint: String) -> LineEdit:
	var e: = LineEdit.new()
	e.placeholder_text = hint
	e.clear_button_enabled = false
	e.context_menu_enabled = false
	e.caret_blink = true
	Style.osrs(e, 14, true)
	e.add_theme_color_override("font_color", Style.TEXT)
	e.add_theme_color_override("font_placeholder_color", UiStyle.MUTED)
	e.add_theme_color_override("caret_color", Style.GOLD)
	e.add_theme_color_override("selection_color", Color(0.45, 0.36, 0.16))
	e.add_theme_stylebox_override("normal", _flat(Style.SLOT, Style.EDGE))
	e.add_theme_stylebox_override("focus", _flat(Style.SLOT, Style.GOLD.darkened(0.25)))
	return e


func _item_list() -> ItemList:
	var l: = ItemList.new()
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.focus_mode = Control.FOCUS_NONE
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Style.osrs(l, 14, true)
	l.add_theme_color_override("font_color", Style.TEXT)
	l.add_theme_color_override("font_hovered_color", Color(1, 1, 1))
	l.add_theme_color_override("font_selected_color", Style.GOLD)
	l.add_theme_color_override("font_hovered_selected_color", Style.GOLD)
	l.add_theme_color_override("guide_color", Color(0, 0, 0, 0))
	l.add_theme_constant_override("v_separation", 4)
	l.add_theme_stylebox_override("panel", _flat(Style.SLOT, Style.EDGE))
	var none: = StyleBoxEmpty.new()
	var hover: = StyleBoxFlat.new()
	hover.bg_color = Style.CARD
	var on: = StyleBoxFlat.new()
	on.bg_color = Style.CARD_ON
	on.border_color = UiStyle.EDGE_GOLD
	on.border_width_left = 3
	for st in ["focus", "cursor", "cursor_unfocused"]:
		l.add_theme_stylebox_override(st, none)
	for st in ["hovered"]:
		l.add_theme_stylebox_override(st, hover)
	for st in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		l.add_theme_stylebox_override(st, on)
	_scrollbar(l.get_v_scroll_bar())
	return l



func _scrollbar(bar: VScrollBar) -> void :
	bar.custom_minimum_size.x = 16
	for st in ["decrement", "decrement_highlight", "decrement_pressed"]:
		bar.add_theme_icon_override(st, Win.sprite("scrollbar_v2_0"))
	for st in ["increment", "increment_highlight", "increment_pressed"]:
		bar.add_theme_icon_override(st, Win.sprite("scrollbar_v2_1"))
	var track: = StyleBoxTexture.new()
	track.texture = Win.sprite("quest_scroll_track")
	track.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	var thumb: = StyleBoxTexture.new()
	thumb.texture = Win.sprite("quest_scroll_thumb")
	thumb.texture_margin_top = 5
	thumb.texture_margin_bottom = 5
	thumb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(st, thumb)


func _stage() -> Control:
	var frame: = PanelContainer.new()
	var sb: StyleBox = Style.box(Style.SLOT, Style.EDGE, 2, 3)
	if sb is StyleBoxFlat:
		(sb as StyleBoxFlat).shadow_size = 0
	sb.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", sb)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var view: = SubViewportContainer.new()
	view.stretch = true
	view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	view.gui_input.connect(_stage_input)
	frame.add_child(view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(_vp)
	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.085, 0.09, 0.105)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.87, 0.95)
	env.ambient_light_energy = 0.9
	var we: = WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun: = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.1
	_vp.add_child(sun)
	var disc: = MeshInstance3D.new()
	var cyl: = CylinderMesh.new()
	cyl.top_radius = 1.25
	cyl.bottom_radius = 1.3
	cyl.height = 0.06
	disc.mesh = cyl
	disc.position = Vector3(0, -0.03, 0)
	var dm: = StandardMaterial3D.new()
	dm.albedo_color = Color(0.16, 0.17, 0.2)
	disc.material_override = dm
	_vp.add_child(disc)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	_vp.add_child(_cam)
	_cam.current = true

	var over: = MarginContainer.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		over.add_theme_constant_override("margin_" + side, 10)
	frame.add_child(over)
	var lines: = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(lines)
	_name_label = Style.label("", 24, Style.GOLD)
	_name_label.clip_text = true
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(_name_label)
	var spacer: = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(spacer)
	_clip_label = Style.label("", 14, Style.TEXT)
	_clip_label.clip_text = true
	_clip_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_clip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(_clip_label)
	return frame


func _stage_input(ev: InputEvent) -> void :
	if ev is InputEventMouseMotion:
		if ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_yaw -= ev.relative.x * 0.01
			_pitch = clampf(_pitch + ev.relative.y * 0.006, -1.2, 1.4)
		elif ev.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			_centre.y += ev.relative.y * _dist * 0.0015
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(0.4, _dist * 0.9)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(120.0, _dist * 1.1)


func _process(delta: float) -> void :
	if _cam == null:
		return
	var dir: = Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	_cam.position = _centre + dir * _dist
	_cam.look_at(_centre, Vector3.UP)
	var with_body: = _fx != null and _ch != null and _ch != _fx
	if not _chain.is_empty():
		if not _paused:
			_cycle += delta * _rate
			_chain_tick()
		var stage: Array = _chain[maxi(_chain_at, 0)]
		_clip_label.text = "Stage %d of %d   %s  (%s)   %.2f s   whole teleport %.2f s" % [maxi(_chain_at, 0) + 1, _chain.size(), stage[0], 
			_anim_names.get(stage[0], ""), fposmod(_cycle, 1000.0), _chain_end()]
		return
	if with_body and not _paused:

		_cycle += delta * _rate
		var whole: = maxf(_ch.anim_length(_clip) if _ch.anims.has(_clip) else 0.0, _fx_length())
		if whole > 0.0 and _cycle >= whole:
			_restart()
	if _ch != null and _clip != "" and _ch.anims.has(_clip):
		var a: Dictionary = _ch.anims[_clip]
		var length: float = _ch.anim_length(_clip)
		var frames: = int(a["count"])
		var at: = 1 + int(fposmod(_ch.time, maxf(length, 0.001)) / maxf(length, 0.001) * frames) if _ch.current == _clip else 1
		var known: = str(_anim_names.get(_clip, "")) if _mode != "npc" else ""
		_clip_label.text = "%s%s   frame %d of %d   %.2f s%s%s" % [_clip, "  (" + known + ")" if known != "" else "", mini(at, frames), frames, 
			length, "   cache sequence %d" % int(a["seq"]) if int(a.get("seq", -1)) >= 0 else "", 
			"   graphic %.2f s, sequence %d" % [_fx_length(), _fx_seq()] if with_body else ""]
	elif _static != null:
		_clip_label.text = "Inventory model: it has no animations of its own."




func _set_mode(mode: String) -> void :
	if mode != _mode:
		_mode = mode
		_search.text = ""
		_sel = BODY_ROW if mode == "item" else -2
		_fill_list()
		if mode == "item":
			_sel_name = "Player body"
			_show()
		elif mode == "gfx":
			_sel_name = "Graphics"
			if _body == "":
				_body = "a"
			_show()
			_say("Pick a graphic: it plays on the body with its matching move. No body shows it alone.")
	_sync_buttons()


func _fill_list() -> void :
	_list.clear()
	var q: = _search.text.strip_edges().to_lower()
	if _mode == "item" and q == "":
		_list.add_item("Player body only")
		_list.set_item_metadata(0, BODY_ROW)
	var shown: = 0
	var total: = 0
	for row in _rows():
		if q != "" and not (str(row[1]).to_lower().contains(q) or str(row[0]) == q):
			continue
		total += 1
		if shown >= ROWS:
			continue
		var i: = _list.add_item("%s  (%d)" % [row[1], row[0]])
		_list.set_item_metadata(i, int(row[0]))
		if _mode == "item" and not row[2]:
			_list.set_item_custom_fg_color(i, UiStyle.MUTED)
			_list.set_item_tooltip(i, "Not worn: its inventory model is shown")
		elif _mode == "gfx":
			_list.set_item_tooltip(i, "In the game already" if row[2] else "Not in the game yet: read from the cache when picked (about 2 s the first time)")
		if int(row[0]) == _sel:
			_list.select(i)
		shown += 1
	if total > shown:
		var i: = _list.add_item("%d more: type to narrow the list" % (total - shown))
		_list.set_item_disabled(i, true)
		_list.set_item_selectable(i, false)


func _picked(index: int) -> void :
	_sel = int(_list.get_item_metadata(index))
	var text: = _list.get_item_text(index)
	_sel_name = "Player body" if _sel == BODY_ROW else text.substr(0, text.rfind("  ("))
	_want_guess = _mode == "gfx"
	_lift = -1.0
	_show()


func _fill_anims() -> void :
	_anim_list.clear()
	if _ch == null:
		_anim_title.text = "Animations"
		return
	var q: = _anim_search.text.strip_edges().to_lower()
	var names: Array = _ch.anims.keys()
	var human: = _mode != "npc"
	var shown: = 0
	var total: = 0
	for n in names:
		var known: = str(_anim_names.get(n, "")) if human else ""
		if q != "" and not (str(n).to_lower().contains(q) or known.contains(q)):
			continue
		total += 1
		if shown >= ROWS:
			continue
		var i: = _anim_list.add_item(str(n) if known == "" else "%s  %s" % [n, known])
		_anim_list.set_item_metadata(i, str(n))
		if str(n) == _clip:
			_anim_list.select(i)
		shown += 1
	if total > shown:
		var i: = _anim_list.add_item("%d more: type to narrow the list" % (total - shown))
		_anim_list.set_item_disabled(i, true)
		_anim_list.set_item_selectable(i, false)
	_anim_title.text = "Animations (%d)" % names.size()


func _anim_picked(index: int) -> void :
	_clip = str(_anim_list.get_item_metadata(index))
	_restart()
	if _whole and _mode == "gfx":
		_build_chain(false)




func _is_worn(id: int) -> bool:
	return preload("res://asset_bundle.gd").has("res://assets/wear/%d.json" % id)


func _clear() -> void :
	for c in _pivot.get_children():
		_pivot.remove_child(c)
		c.queue_free()
	_ch = null
	_static = null
	_fx = null
	_chain = []
	_chain_at = -1


func _show() -> void :
	_job += 1
	_clear()
	var kind: = ""
	if _mode == "gfx":
		_show_gfx()
		return
	if _mode == "npc":
		if _sel < 0:
			return
		var ch: Node3D = Character.new()
		if ch.load_npc(_sel):
			_take(ch)
			kind = "npc %d" % _sel
		else:
			_say("This npc has no model to draw.", true)
	elif _sel == BODY_ROW or (_is_worn(_sel) and _body != ""):
		var ch: Node3D = Character.new()
		if ch.load_from(preload("res://asset_path.gd").of("res://assets/char_man.json")):
			_take(ch)
			if _body == "b":
				ch.set_look(Character.default_look(1))
			if _sel != BODY_ROW:
				ch.add_attachment(_sel, ch.wear_path(_sel))
				kind = "item %d, worn" % _sel
			else:
				kind = "body type %s" % ("B" if _body == "b" else "A")
	elif _is_worn(_sel):
		var ch: Node3D = Character.new()
		if ch.load_from(preload("res://asset_path.gd").of("res://assets/wear/%d.json" % _sel)):
			_take(ch)
			kind = "item %d, worn model alone" % _sel
	else:
		kind = "item %d, inventory model" % _sel
		_say("Reading the inventory model from the cache ...")
		_run([str(_sel), "--inv", "--out", _out_dir().path_join("_preview")], _preview_ready)
	_name_label.text = "%s   %s" % [_sel_name, kind] if kind != "" else _sel_name
	if _ch != null:
		if not _ch.anims.has(_clip):
			_clip = "ready" if _ch.anims.has("ready") else (str(_ch.anims.keys()[0]) if not _ch.anims.is_empty() else "")
		_play()
		_frame()
	_fill_anims()
	_sync_buttons()


func _take(ch: Node3D) -> void :
	_ch = ch
	_pivot.add_child(ch)


func _play() -> void :
	if _ch == null or _clip == "" or not _ch.anims.has(_clip):
		return
	_ch.release()
	_ch.current = ""
	_ch.play(_clip, 0.0 if _paused else _rate)





func _show_gfx() -> void :
	if _body != "":
		var ch: Node3D = Character.new()
		if ch.load_from(preload("res://asset_path.gd").of("res://assets/char_man.json")):
			_take(ch)
			if _body == "b":
				ch.set_look(Character.default_look(1))
	var kind: = ""
	if _sel >= 0:
		var game: = preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % _sel)
		var cached: = _gfx_dir().path_join("gfx/%d.json" % _sel)
		if FileAccess.file_exists(game):
			_put_fx(game)
			kind = "graphic %d, in the game" % _sel
		elif FileAccess.file_exists(cached):
			_put_fx(cached)
			kind = "graphic %d, from the cache" % _sel
		else:
			kind = "graphic %d, from the cache" % _sel
			_say("Reading the graphic from the cache ...")
			_run([str(_sel), "--out=" + _gfx_dir()], _fx_ready, "tools/extract/gfxexport.py")
	_name_label.text = "%s   %s" % [_sel_name, kind] if kind != "" else _sel_name
	_after_gfx()



func _after_gfx() -> void :
	if _ch != null and _ch != _fx:
		if _want_guess and _fx != null:
			_guess_clip()
			_want_guess = false
		if not _ch.anims.has(_clip):
			_clip = "ready" if _ch.anims.has("ready") else ""
	_restart()
	_frame()
	_fill_anims()
	if _whole:
		_build_chain(false)
	_sync_buttons()


func _put_fx(path: String) -> void :
	var c: Node3D = Character.new()
	_pivot.add_child(c)
	if not c.load_from(path):
		c.queue_free()
		_say("This graphic has no model to draw.", true)
		return
	_fx = c
	_place_fx()
	if _ch == null:
		_ch = c
		_clip = "loop"


func _fx_ready(job: int, code: int, lines: Array) -> void :
	if job != _job:
		return
	var path: = _written(lines)
	if code != 0 or path == "":
		_say(_last(lines, "The graphics tool did not answer."), true)
		return
	_put_fx(path)
	if _fx != null:
		_say("Read from the cache: %s" % _sel_name)
	_after_gfx()


func _gfx_dir() -> String:
	return _repo().path_join("scratch/gfx")


func _place_fx() -> void :
	if _fx == null:
		return
	_fx.position = Vector3(0, _lift if _lift >= 0.0 else float(Fx.GFX_LIFT.get(_sel, 0.0)), 0)
	_fx.scale = Vector3.ONE * float(Fx.GFX_SCALE.get(_sel, 1.0))


func _set_lift(lift: float) -> void :
	_lift = lift
	_place_fx()
	if not _chain.is_empty():
		_build_chain(true)
	_sync_buttons()


func _fx_length() -> float:
	return _fx.anim_length("loop") if _fx != null and _fx.anims.has("loop") else 0.0


func _fx_seq() -> int:
	return int(_fx.anims["loop"].get("seq", -1)) if _fx != null and _fx.anims.has("loop") else -1



func _restart() -> void :
	_cycle = 0.0
	if not _chain.is_empty():
		_chain_at = -1
		_chain_tick()
		return
	_play()
	if _fx != null and _fx != _ch and _fx.anims.has("loop"):
		_fx.release()
		_fx.current = ""
		_fx.play("loop", 0.0 if _paused else _rate)





func _guess_clip() -> void :
	var words: Array = []
	for w in _sel_name.to_lower().split("_"):
		if w != "" and not (w in ["spotanim", "vfx", "spot", "gfx", "anim"]):
			words.append(w)
	var tail: = ""
	if not words.is_empty() and str(words[-1]).is_valid_int():
		tail = str(int(words[-1]))
		words.pop_back()
	for n in range(mini(3, words.size()), 0, -1):
		var q: = "_".join(words.slice(0, n))
		var hits: Array = []
		for k in _ch.anims:
			if str(_anim_names.get(k, "")).contains(q):
				hits.append(k)
		if hits.is_empty():
			continue
		hits.sort_custom( func(a, b): return int(_ch.anims[a].get("seq", -1)) < int(_ch.anims[b].get("seq", -1)))
		var best = hits[0]
		if tail != "":
			for h in hits:
				var known: = str(_anim_names.get(h, ""))
				if known.ends_with("_" + tail) or known.ends_with("_0" + tail):
					best = h
					break
		_anim_search.text = q
		_clip = str(best)
		return









func _stem(name: String) -> Array:
	var words: = Array(name.to_lower().split("_"))
	if words.size() > 2 and str(words[-1]).is_valid_int() and words[-2] != "tier":
		var n: = int(words.pop_back())
		return ["_".join(words), n]
	return [name.to_lower(), -1]


func _toggle_whole() -> void :
	_whole = _whole_button.button_pressed
	if _whole:
		_build_chain(false)
	else:
		_end_chain()
		_restart()



func _build_chain(exported: bool) -> void :
	_end_chain()
	if _mode != "gfx" or _ch == null or _ch == _fx or _clip == "":
		return
	var body: = _stem(str(_anim_names.get(_clip, "")))
	if body[1] < 0:
		_say("This move has no numbered stages, so it already plays whole. For a staged one, pick a move ending in _1 on the right.", true)
		return
	var stages: Array = []
	for k in _ch.anims:
		var s: = _stem(str(_anim_names.get(k, "")))
		if s[0] == body[0] and s[1] >= 0:
			stages.append([s[1], str(k)])
	stages.sort_custom( func(a, b): return a[0] < b[0])
	var graphic: = _stem(_sel_name)
	var by_stage: = {}
	if graphic[1] >= 0:
		for row in _gfx:
			var s: = _stem(str(row[1]))
			if s[0] == graphic[0] and s[1] >= 0:
				by_stage[s[1]] = int(row[0])
	var missing: Array = []
	for n in by_stage:
		if _fx_path(by_stage[n]) == "":
			missing.append(str(by_stage[n]))
	if not missing.is_empty() and not exported:
		_say("Reading the graphic stages from the cache ...")
		_run(missing + ["--out=" + _gfx_dir()], _chain_ready, "tools/extract/gfxexport.py")
		return
	var at: = 0.0
	for st in stages:
		var node: Node3D = null
		if by_stage.has(st[0]) and _fx_path(by_stage[st[0]]) != "":
			node = Character.new()
			_pivot.add_child(node)
			if node.load_from(_fx_path(by_stage[st[0]])):
				node.position = Vector3(0, _lift if _lift >= 0.0 else float(Fx.GFX_LIFT.get(by_stage[st[0]], 0.0)), 0)
				node.visible = false
			else:
				node.queue_free()
				node = null
		_chain.append([st[1], node, at])
		at += _ch.anim_length(st[1])
	if _fx != null:
		_fx.visible = false
	_cycle = 0.0
	_chain_at = -1
	_chain_tick()
	_say("Every stage: %d stages of %s, %d with a graphic of the same number." % [_chain.size(), body[0], by_stage.size()])


func _chain_ready(job: int, _code: int, _lines: Array) -> void :
	if job == _job and _whole:
		_build_chain(true)


func _fx_path(id: int) -> String:
	var game: = preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % id)
	if FileAccess.file_exists(game):
		return game
	var cached: = _gfx_dir().path_join("gfx/%d.json" % id)
	return cached if FileAccess.file_exists(cached) else ""



func _chain_end() -> float:
	if _chain.is_empty():
		return 0.0
	var last: Array = _chain[-1]
	var node: Node3D = last[1]
	return float(last[2]) + maxf(_ch.anim_length(last[0]), node.anim_length("loop") if node != null and node.anims.has("loop") else 0.0)



func _chain_tick() -> void :
	if _cycle >= _chain_end():
		_cycle = 0.0
		_chain_at = -1
	var now: = 0
	for i in _chain.size():
		if _cycle >= float(_chain[i][2]):
			now = i
	if now == _chain_at:
		return
	if _chain_at >= 0 and _chain[_chain_at][1] != null:
		(_chain[_chain_at][1] as Node3D).visible = false
	_chain_at = now
	var stage: Array = _chain[now]
	_ch.release()
	_ch.current = ""
	_ch.play(stage[0], 0.0 if _paused else _rate)
	var node: Node3D = stage[1]
	if node != null:
		node.visible = true
		node.release()
		node.current = ""
		node.play("loop", 0.0 if _paused else _rate)


func _end_chain() -> void :
	for st in _chain:
		if st[1] != null:
			(st[1] as Node3D).queue_free()
	_chain = []
	_chain_at = -1
	if _fx != null:
		_fx.visible = true



func _players() -> Array:
	var out: Array = [_ch, _fx]
	for st in _chain:
		out.append(st[1])
	return out.filter( func(c): return c != null)



func _frame() -> void :
	var box: = AABB()
	var first: = true
	for n in _pivot.find_children("*", "MeshInstance3D", true, false):
		var m: = n as MeshInstance3D
		if m.mesh == null or (_fx != null and _fx != _ch and _fx.is_ancestor_of(m)):
			continue
		var a: AABB = m.mesh.get_aabb()
		if _ch != null:

			var mat: = m.mesh.surface_get_material(0) as ShaderMaterial if m.mesh.get_surface_count() > 0 else null
			var rs: Vector3 = mat.get_shader_parameter("rs") if mat != null and mat.get_shader_parameter("rs") != null else Vector3.ONE / 128.0
			a = AABB(Vector3(a.position.x, - a.end.y, a.position.z) * rs, a.size * rs)
		else:
			a = _pivot.global_transform.affine_inverse() * m.global_transform * a
		box = a if first else box.merge(a)
		first = false
	if first:
		box = AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.5, 1))
	_centre = box.get_center()
	_dist = clampf(maxf(box.size.length() * 0.5, 0.3) * 3.9, 0.6, 80.0)
	_yaw = 0.35
	_pitch = 0.18


func _preview_ready(job: int, code: int, lines: Array) -> void :
	if job != _job:
		return
	var path: = _written(lines)
	if code != 0 or path == "":
		_say(_last(lines, "The export tool did not answer."), true)
		return
	var doc: = GLTFDocument.new()
	var state: = GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		_say("The exported file could not be read back.", true)
		return
	_static = doc.generate_scene(state)
	_static.scale = Vector3.ONE * 0.5
	_pivot.add_child(_static)
	_frame()
	_say("Inventory model shown.")
	_sync_buttons()




func _set_body(body: String) -> void :
	_body = body
	if _mode == "item":
		if _sel == BODY_ROW and body == "":
			_body = "a"
		_show()
	elif _mode == "gfx":
		_show()
	_sync_buttons()


func _toggle_pause() -> void :
	_paused = _pause.button_pressed
	for c in _players():
		c.speed = 0.0 if _paused else _rate


func _set_rate(rate: float) -> void :
	_rate = rate
	for c in _players():
		if not _paused:
			c.speed = rate
	_sync_buttons()


func _step(by: int) -> void :
	if _ch == null or _clip == "" or not _ch.anims.has(_clip):
		return
	if not _paused:
		_pause.button_pressed = true
		_toggle_pause()
	var length: float = _ch.anim_length(_clip)
	var frames: = maxi(1, int(_ch.anims[_clip]["count"]))
	var by_s: = by * length / frames
	_ch.time = fposmod(_ch.time + by_s, maxf(length, 0.001))
	if _fx != null and _fx != _ch and _fx_length() > 0.0:
		_fx.time = fposmod(_fx.time + by_s, _fx_length())


func _sync_buttons() -> void :
	for k in _tabs:
		(_tabs[k] as Button).set_pressed_no_signal(k == _mode)
	var item: = _mode == "item"
	var gfx: = _mode == "gfx"
	var worn: = item and _sel != BODY_ROW and _is_worn(_sel)
	for k in _body_buttons:
		var b: Button = _body_buttons[k]
		b.set_pressed_no_signal((item and k == _body and (worn or _sel == BODY_ROW)) or (gfx and k == _body))
		b.disabled = not gfx and ( not item or (k == "" and not worn) or ( not worn and _sel != BODY_ROW))
	var lift: = _lift if _lift >= 0.0 else float(Fx.GFX_LIFT.get(_sel, 0.0))
	for l in _lift_buttons:
		var b: Button = _lift_buttons[l]
		b.disabled = not gfx or _fx == null
		b.set_pressed_no_signal(gfx and _fx != null and is_equal_approx(float(l), lift))
	_whole_button.disabled = not gfx or _ch == null or _ch == _fx
	_whole_button.set_pressed_no_signal(_whole)
	for r in _rate_buttons:
		(_rate_buttons[r] as Button).set_pressed_no_signal(is_equal_approx(r, _rate))
	_pause.set_pressed_no_signal(_paused)
	_clip_toggle.disabled = _ch == null
	for b in _play_buttons:
		(b as Button).disabled = _ch == null




func _repo() -> String:
	return preload("res://asset_path.gd").of("res://").trim_suffix("/").get_base_dir()


func _out_dir() -> String:
	return _repo().path_join("scratch/glb")



func _export_args() -> Array:
	var rig: = _with_clip and _ch != null and _clip != ""
	if _mode == "npc":
		return [] if _sel < 0 else ["--npc", str(_sel)] + (["--anim", "all"] if rig else [])
	var args: Array = []
	if _sel != BODY_ROW:
		args.append(str(_sel))
	if _static != null:
		return args + ["--inv"]
	if _body != "" or _sel == BODY_ROW:
		args += ["--body", _body if _body != "" else "a"]
	if rig:
		args += ["--anim", _clip]
	return args


func _export(to_blender: bool) -> void :
	if _mode == "gfx":
		_say("Graphics don't export to Blender yet: Items and NPCs do.", true)
		return
	var args: = _export_args()
	if args.is_empty():
		_say("Pick something to export first.", true)
		return
	_say("Exporting ...")
	_run(args + ["--out", _out_dir()], _exported.bind(to_blender))


func _exported(job: int, code: int, lines: Array, to_blender: bool) -> void :
	var path: = _written(lines)
	if code != 0 or path == "":
		_say(_last(lines, "The export tool did not answer."), true)
		return
	if not to_blender:
		_say("Exported to scratch/glb/" + path.get_file())
		return
	var blender: = _blender()
	if blender == "":
		_say("Exported, but Blender was not found (set BLENDER_EXE to its blender.exe): " + path, true)
		return
	var script: = "import bpy; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=r'%s')" % path
	OS.create_process(blender, ["--python-expr", script])
	_say("Opening in Blender: scratch/glb/" + path.get_file())


func _open_folder() -> void :
	DirAccess.make_dir_recursive_absolute(_out_dir())
	OS.shell_open(_out_dir())


func _blender() -> String:
	var env: = OS.get_environment("BLENDER_EXE")
	if env != "" and FileAccess.file_exists(env):
		return env
	var root: = "C:/Program Files/Blender Foundation"
	var dirs: = DirAccess.get_directories_at(root)
	dirs.sort()
	dirs.reverse()
	for d in dirs:
		if FileAccess.file_exists(root.path_join(d).path_join("blender.exe")):
			return root.path_join(d).path_join("blender.exe")
	return ""




func _run(args: Array, done: Callable, tool: = "tools/export_glb.py") -> void :
	if _thread != null:
		_thread.wait_to_finish()
	var all: Array = ["-X", "utf8", _repo().path_join(tool)] + args
	var job: = _job
	var log_path: = _out_dir().path_join("_viewer_export.log")
	DirAccess.make_dir_recursive_absolute(_out_dir())
	_thread = Thread.new()
	_thread.start( func():
		var python: = _find_python()
		var out: Array = []
		var code: = -1
		var lines: Array = []
		if python == "":
			lines.append("No Python with numpy was found (tried: %s). Install it, or set SKULL_PYTHON to a python.exe that has numpy." % ", ".join(_python_candidates()))
		else:
			code = OS.execute(python, PackedStringArray(all), out, true)
			for chunk in out:
				for line in str(chunk).split("\n"):
					if line.strip_edges() != "":
						lines.append(line.strip_edges())
			if lines.is_empty():
				lines.append("The export tool gave no output (exit code %d, %s). Details: scratch/glb/_viewer_export.log" % [code, python])
		var f: = FileAccess.open(log_path, FileAccess.WRITE)
		if f != null:
			f.store_string("python: %s\narguments: %s\nexit code: %d\n\n%s\n" % [python, " ".join(all), code, "\n".join(lines)])
		done.call_deferred(job, code, lines))



func _python_candidates() -> Array:
	var out: Array = []
	if OS.get_environment("SKULL_PYTHON") != "":
		out.append(OS.get_environment("SKULL_PYTHON"))
	out += ["python", "py", "python3"]
	var base: = OS.get_environment("LOCALAPPDATA").replace("\\", "/").path_join("Programs/Python")
	var dirs: = DirAccess.get_directories_at(base)
	dirs.sort()
	dirs.reverse()
	for d in dirs:
		out.append(base.path_join(d).path_join("python.exe"))
	return out



func _find_python() -> String:
	_python_mutex.lock()
	var found: = _python
	_python_mutex.unlock()
	if found != "?":
		return found
	found = ""
	for cand in _python_candidates():
		var out: Array = []
		if OS.execute(cand, PackedStringArray(["-c", "import numpy; print('ok')"]), out, true) == 0 and "ok" in "".join(out):
			found = cand
			break
	_python_mutex.lock()
	_python = found
	_python_mutex.unlock()
	return found


func _exit_tree() -> void :
	if _thread != null:
		_thread.wait_to_finish()



func _written(lines: Array) -> String:
	for line in lines:
		if str(line).begins_with("wrote "):
			var s: = str(line).substr(6)
			var end: = s.rfind(" (")
			return (s.substr(0, end) if end > 0 else s).replace("\\", "/")
	return ""


func _last(lines: Array, fallback: String) -> String:
	return str(lines[-1]) if not lines.is_empty() else fallback


func _say(text: String, bad: = false) -> void :
	_status.text = text
	_status.tooltip_text = text
	_status.add_theme_color_override("font_color", Style.ERROR if bad else Style.TEXT)

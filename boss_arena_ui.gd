extends Control









signal command(line: String)
signal panel_toggled(open: bool)
signal party_answered(from: String)

const Style: = preload("res://arena_style.gd")
const Binds: = preload("res://binds.gd")
const W: = 1120.0
const H: = 660.0
const BG: = Style.BG
const PANEL: = Style.PANEL
const SLOT: = Style.SLOT
const EDGE: = Style.EDGE
const GOLD: = Style.GOLD
const TEXT: = Style.TEXT
const DIM: = Style.DIM
const CRIMSON: = Style.CRIMSON
const GREEN: = Style.GREEN
const STYLE_COL: = {"Melee": Color(0.62, 0.15, 0.13), "Ranged": Color(0.28, 0.5, 0.2), "Magic": Color(0.25, 0.27, 0.62), 
	"Hybrid": Color(0.55, 0.35, 0.12), "Melee / Dragonfire": Color(0.66, 0.3, 0.1), "Dragonfire": Color(0.7, 0.32, 0.08), 
	"Typeless": Color(0.4, 0.4, 0.4)}

var near: = false
var npcs: Node
var items_ui: Node
var bosses: Array = []
var kits: Array = []
var boss_kits: Array = []
var _kits_of: = "?"
var in_run: = false

var _sel: = -1
var _mode: = "casual"
var _load: = "kit"
var _kit: = 0
var _busy: = false
var _tab: = "bosses"
var _top: = {}
var _group: = "solo"
var _record_group: = "solo"
var _party: = {}
var _party_label: Label
var _group_picker: OptionButton
var _rec_kit: = ""

var _root: Control
var _hint: Label
var _line: Label
var notify: Control
var _count_to: = 0.0
var _run_name: = ""
var _run_timed: = false
var _run_t0: = -1.0
var _final_ms: = -1

var _search: LineEdit
var _list: GridContainer
var _records: VBoxContainer
var _tab_btns: = {}
var _rows: Array = []
var _thumbs: = {}
var _thumb_todo: Array = []
var _name_lbl: Label
var _facts: Label
var _desc: Label
var _best: Label
var _portrait: TextureRect
var _load_btns: = {}
var _picker: OptionButton
var _load_note: Label
var _worn_grid: GridContainer
var _pack_grid: GridContainer
var _mode_btns: = {}
var _enter: Button
var _status: Label
var _invite_name: LineEdit
var _invite_button: Button
var _party_notice: Label
var _party_reply: HBoxContainer
var _party_accept: Button
var _party_decline: Button
var _party_inviter: = ""
var _party_invite_left: = 0.0
var _live_scroll: ScrollContainer
var _live: VBoxContainer
var _live_runs: Array = []
var _live_name: = ""
var _live_ask: = 0.0
var _live_at: = 0.0
var _load_title: Label
var _mode_title: Label
var _live_note: Label
var _load_only: Array = []


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	_hint = _float(22, Color(1, 1, 1))
	_hint.text = "F   Boss Arena"
	_line = _float(22, Color(1.0, 0.92, 0.7))
	for l in [_hint, _line]:
		l.visible = false
	_build()
	get_viewport().size_changed.connect(_layout)
	_layout()





func _float(px: int, col: Color) -> Label:
	var l: = Label.new()
	l.set_meta("px", px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preload("res://ui_font.gd").hud(l, 24, col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


static func _box(bg: Color, edge: Color, border: = 2, radius: = 4) -> StyleBox:
	return Style.box(bg, edge, border, radius)


func _label(text: String, px: int, col: Color, wrap: = false) -> Label:
	return Style.label(text, px, col, wrap)


func _button(text: String, cb: Callable, toggle: = false) -> Button:
	return Style.button(text, cb, toggle)


func _panel_at(r: Rect2) -> VBoxContainer:
	var pc: = PanelContainer.new()
	pc.position = r.position
	pc.size = r.size
	pc.add_theme_stylebox_override("panel", _box(PANEL, EDGE, 2, 6))
	_root.add_child(pc)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	return v


func _slot(tex: Texture2D, size: float, tip: = "") -> Control:
	return Style.slot(tex, size, tip)




func _build() -> void :
	_root = Control.new()
	_root.visible = false
	_root.size = Vector2(W, H)
	add_child(_root)
	preload("res://polished_ui.gd").frame(_root, Vector2(W, H), "Boss Arena", func(): set_panel(false), H - 52)
	var left: = _panel_at(Rect2(16, 44, 650, H - 108))
	var tabs: = HBoxContainer.new()
	for entry in [["bosses", "Bosses"], ["records", "Records"], ["live", "Live"]]:
		var key: String = entry[0]
		var button: = _button(entry[1], func(): _set_tab(key), true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(button)
		_tab_btns[key] = button
	left.add_child(tabs)
	_search = LineEdit.new()
	_search.placeholder_text = "Search bosses..."
	Style.osrs(_search, 16, false)
	_search.add_theme_stylebox_override("normal", preload("res://polished_ui.gd").box(false, true))
	_search.text_changed.connect( func(_text): _fill_list())
	left.add_child(_search)
	var scroll: = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = GridContainer.new()
	_list.columns = 3
	_list.add_theme_constant_override("h_separation", 8)
	_list.add_theme_constant_override("v_separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_records = VBoxContainer.new()
	_records.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_records)
	_live_scroll = ScrollContainer.new()
	_live_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_live_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(_live_scroll)
	_live = VBoxContainer.new()
	_live.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_live_scroll.add_child(_live)
	var right: = _panel_at(Rect2(682, 44, W - 698, H - 108))
	_name_lbl = _label("Choose a boss", 28, GOLD)
	right.add_child(_name_lbl)
	_load_title = _label("Preset kit", 16, GOLD)
	right.add_child(_load_title)
	_picker = OptionButton.new()
	preload("res://polished_ui.gd").button(_picker)
	_picker.item_selected.connect(_pick)
	right.add_child(_picker)
	var details_scroll: = ScrollContainer.new()
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(details_scroll)
	var details: = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_scroll.add_child(details)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.custom_minimum_size = Vector2(350, 190)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	details.add_child(_portrait)
	_facts = _label("", 16, TEXT, true)
	details.add_child(_facts)
	_desc = _label("", 16, DIM, true)
	details.add_child(_desc)
	_best = _label("", 16, GOLD, true)
	details.add_child(_best)
	_load_note = _label("", 16, DIM, true)
	details.add_child(_load_note)
	var gear_toggle: = _button("Show / hide kit contents", func():
		_worn_grid.visible = not _worn_grid.visible
		_pack_grid.visible = _worn_grid.visible)
	details.add_child(gear_toggle)
	_worn_grid = GridContainer.new()
	_worn_grid.columns = 7
	_worn_grid.hide()
	details.add_child(_worn_grid)
	_pack_grid = GridContainer.new()
	_pack_grid.columns = 7
	_pack_grid.hide()
	details.add_child(_pack_grid)
	_group_picker = OptionButton.new()
	for text in ["Solo", "Duo (2 players)", "Trio (3 players)", "Team (4-8 players)"]: _group_picker.add_item(text)
	preload("res://polished_ui.gd").button(_group_picker)
	_group_picker.item_selected.connect( func(index):
		_group = ["solo", "duo", "trio", "team"][index]
		_show_boss())
	right.add_child(_group_picker)
	_party_label = _label("Party: solo", 16, DIM, true)
	right.add_child(_party_label)
	_party_notice = _label("", 16, GOLD, true)
	_party_notice.hide()
	right.add_child(_party_notice)
	_party_reply = HBoxContainer.new()
	_party_accept = _button("Accept invitation", func(): _answer_party(true))
	_party_decline = _button("Decline", func(): _answer_party(false))
	_party_reply.add_child(_party_accept)
	_party_reply.add_child(_party_decline)
	_party_reply.hide()
	right.add_child(_party_reply)
	var invite_row: = HBoxContainer.new()
	_invite_name = LineEdit.new()
	_invite_name.placeholder_text = "Player name"
	_invite_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.osrs(_invite_name, 16, false)
	_invite_name.add_theme_stylebox_override("normal", preload("res://polished_ui.gd").box(false, true))
	_invite_name.text_submitted.connect( func(_text): _invite_party())
	invite_row.add_child(_invite_name)
	_invite_button = _button("Invite", _invite_party)
	invite_row.add_child(_invite_button)
	invite_row.add_child(_button("Leave", func(): command.emit("arena party leave")))
	right.add_child(invite_row)
	_mode_title = _label("Challenge mode", 16, GOLD)
	right.add_child(_mode_title)
	_live_note = _label("", 16, TEXT, true)
	_live_note.hide()
	right.add_child(_live_note)
	var modes: = HBoxContainer.new()
	for entry in [["casual", "Casual"], ["timed", "Timed"]]:
		var key: String = entry[0]
		var button: = _button(entry[1], func(): _set_mode(key), true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		modes.add_child(button)
		_mode_btns[key] = button
	right.add_child(modes)
	_status = _label("", 16, DIM, true)
	_status.position = Vector2(24, H - 44)
	_status.size = Vector2(700, 32)
	_root.add_child(_status)
	_enter = _button("Enter arena", _go)
	_enter.position = Vector2(W - 270, H - 44)
	_enter.size = Vector2(246, 32)
	_root.add_child(_enter)
	_load_only = [_picker, _load_note, _group_picker, invite_row, gear_toggle]
	_set_tab("bosses")
	_set_load("kit")
	_set_mode("casual")




static func _stage(vp: SubViewport) -> void :
	var env: = WorldEnvironment.new()
	var e: = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("40382c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.52, 0.5)
	e.ambient_light_energy = 0.8
	env.environment = e
	vp.add_child(env)
	var sun: = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.9, 0.8)
	vp.add_child(sun)
	var rim: = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.6
	rim.light_color = Color(1.0, 0.4, 0.35)
	vp.add_child(rim)
	var cam: = Camera3D.new()
	cam.name = "cam"
	cam.fov = 35.0
	vp.add_child(cam)


func _layout() -> void :
	var vp: = get_viewport_rect().size
	var k: = preload("res://ui_scale.gd").window(vp, Vector2(W, H), 40.0)
	Style.rescale(_root, k)
	_root.scale = Vector2(k, k)
	_root.position = ((vp - Vector2(W, H) * k) * 0.5).round()
	var s: = clampf(preload("res://ui_scale.gd").screen(), 0.75, 2.0)
	for l in [_hint, _line]:
		var px: = preload("res://ui_font.gd").snap(float(l.get_meta("px")) * s)
		preload("res://ui_font.gd").resize(l, px)
		(l as Label).size = Vector2(vp.x, px * 1.5)
	_hint.position = Vector2(0, vp.y * 0.62)
	_line.position = Vector2(0, 96 * s)




func on_list(m: Dictionary) -> void :
	bosses = m.get("bosses", [])
	kits = m.get("kits", [])
	if _sel < 0 or _sel >= bosses.size():
		_sel = 0
		for i in bosses.size():
			if str(bosses[i].get("k", "")) == "graardor":
				_sel = i
	_party = m.get("party", {})
	_sync_party_group()
	_party_label.text = "Party: " + ", ".join(PackedStringArray(_party.get("members", []))) if not (_party.get("members", []) as Array).is_empty() else "Party: solo"

	_fill_list()
	_set_load(_load)
	_show_boss()
	for i in bosses.size():
		if not _thumbs.has(i) and not (i in _thumb_todo):
			_thumb_todo.append(i)


func _fill_list() -> void :
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	var q: = _search.text.strip_edges().to_lower()
	for i in bosses.size():
		var b: Dictionary = bosses[i]
		if q != "" and not str(b.get("n", "")).to_lower().contains(q) and not str(b.get("style", "")).to_lower().contains(q):
			continue
		var row: = _boss_row(i, b)
		_list.add_child(row)
		_rows.append([row, i])
	_mark_rows()


func _boss_row(i: int, b: Dictionary) -> Control:
	var card: = PanelContainer.new()
	card.custom_minimum_size = Vector2(198, 198)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.gui_input.connect( func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: select(i))
	var column: = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var pic: = TextureRect.new()
	pic.name = "pic"
	pic.custom_minimum_size = Vector2(168, 128)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = _thumbs.get(i)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(pic)
	var title: = _label(str(b.get("n", "?")), 16, GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)
	var level: = _label("Level %d" % int(b.get("lv", 0)), 16, DIM)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(level)
	card.tooltip_text = "%s - %d hit points - %s" % [b.get("n", ""), b.get("hp", 0), b.get("style", "")]
	if not bool(b.get("avail", false)): card.modulate.a = 0.5
	return card



func _tag(text: String, col: Color) -> Control:
	return Style.tag(text, col)


func _mark_rows() -> void :
	for r in _rows:
		var on: bool = int(r[1]) == _sel
		(r[0] as PanelContainer).add_theme_stylebox_override("panel", _box(Color(0.2, 0.16, 0.13) if on else Color(0.17, 0.155, 0.145), 
			GOLD if on else EDGE, 2 if on else 1, 5))


func select(i: int) -> void :
	if i < 0 or i >= bosses.size():
		return
	_sel = i
	_mark_rows()
	_show_boss()
	if _tab == "records":
		_ask_top()


func _step_sel(d: int) -> void :
	if _rows.is_empty():
		return
	var at: = 0
	for k in _rows.size():
		if int(_rows[k][1]) == _sel:
			at = k
	select(int(_rows[clampi(at + d, 0, _rows.size() - 1)][1]))




func _show_boss() -> void :
	if _sel < 0 or _sel >= bosses.size():
		_name_lbl.text = "Loading bosses..."
		_facts.text = ""
		_desc.text = ""
		_best.text = ""
		_refresh_enter()
		return
	var b: Dictionary = bosses[_sel]
	var own: Array = b.get("kits", [])
	if _kits_of == "?" or own != boss_kits:
		_kits_of = str(b.get("k", ""))

		boss_kits = own
		_kit = 0
		var shown: = _kits()
		for i in shown.size():
			if str(shown[i].get("n", "")).contains("Max"):
				_kit = i
		if not own.is_empty() and _load != "kit" and _mode == "timed":
			_load = "kit"
		_set_load(_load)
	_name_lbl.text = str(b.get("n", ""))
	_facts.text = "Level: %d\nCombat style: %s\nHit points: %d\nPlayers: %s\n%s" % [int(b.get("lv", 0)), str(b.get("style", "")), int(b.get("hp", 0)) * (1 if _group == "solo" else maxi(1, (_party.get("members", []) as Array).size())), _group.capitalize(), 
		"Available" if bool(b.get("avail", false)) else "Unavailable: " + str(b.get("why", ""))]
	_desc.text = str(b.get("desc", ""))
	var best: = int(b.get("best", -1))
	_best.text = ("Your best (Timed): " + fmt_ms(best)) if best >= 0 else "No Timed clear yet"
	_portrait.texture = preload("res://activity_art.gd").texture(str(b.get("k", "")))
	_refresh_enter()



static func _frame(model: Node3D, cam: Camera3D, pivot: Node3D, dist: = 2.8) -> void :
	var box: = AABB()
	var first: = true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: = mi as MeshInstance3D
		if m.mesh == null:
			continue
		var a: AABB = m.mesh.get_aabb()
		if model.has_method("load_from"):

			a = AABB(Vector3(a.position.x, - a.end.y, a.position.z) / 128.0, a.size / 128.0)
		else:
			a = m.transform * a
		box = a if first else box.merge(a)
		first = false
	if first:
		box = AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
	var c: = box.get_center()
	var r: = maxf(box.size.length() * 0.5, 0.5)
	pivot.position = Vector3.ZERO
	cam.position = Vector3(c.x, c.y + r * 0.3, c.z + r * dist)
	cam.look_at(c, Vector3.UP)




func _thumb_next() -> void :
	if _thumb_todo.is_empty(): return
	var i: int = _thumb_todo.pop_front()
	if i >= bosses.size(): return
	var portrait: = preload("res://activity_art.gd").texture(str(bosses[i].get("k", "")))
	_thumbs[i] = portrait
	for row in _rows:
		if int(row[1]) == i:
			var pic: = row[0].find_child("pic", true, false) as TextureRect
			if pic != null:
				pic.texture = portrait
				pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR




func _set_load(kind: String) -> void :
	_load = kind
	for k in _load_btns:
		(_load_btns[k] as Button).set_pressed_no_signal(k == kind)
	_picker.clear()
	_picker.visible = true
	match kind:
		"kit":
			var shown: = _kits()
			for k in shown:
				_picker.add_item(str(k.get("n", "?")))
			if shown.size() > 0:
				_picker.select(clampi(_kit, 0, shown.size() - 1))
			if boss_kits.is_empty():
				_load_note.text = "A ladder's kit (the duel queue's builds), with its potions and food. Your own things come back afterwards."
			else:
				var k: Dictionary = shown[clampi(_kit, 0, shown.size() - 1)]
				_load_note.text = "%s Every level 99; a Timed run uses one of these." % str(k.get("d", ""))
	_show_load()


func _pick(i: int) -> void :
	if _load == "kit":
		_kit = i
		if not boss_kits.is_empty():
			_set_load("kit")
			return
	_show_load()



func _kits() -> Array:
	return kits if boss_kits.is_empty() else boss_kits


static func _filled(e: Dictionary) -> bool:
	for it in e.get("worn", []) + e.get("inv", []):
		if int(it[0]) > 0:
			return true
	return false



func _contents() -> Array:
	var worn: Array = []
	var pack: Array = []
	if _tab == "live":
		for id in _live_run().get("worn", []):
			worn.append([int(id), 1])
		return [worn, pack]
	match _load:
		"kit":
			var shown: = _kits()
			if _kit < shown.size():
				for id in shown[_kit].get("worn", []):
					worn.append([int(id[0]), int(id[1])] if id is Array else [int(id), 1])
				for p in shown[_kit].get("pack", []):
					pack.append([int(p[0]), int(p[1])])
	return [worn, pack]


func _show_load() -> void :
	for c in _worn_grid.get_children():
		c.queue_free()
	for c in _pack_grid.get_children():
		c.queue_free()
	var got: = _contents()
	var px: = 44
	for it in got[0]:
		_worn_grid.add_child(_slot(items_ui.icon_for(int(it[0]), int(it[1])) if items_ui != null else null, px))
	for k in range(got[0].size(), 14):
		_worn_grid.add_child(_slot(null, px))
	var pack: Array = got[1]
	for k in 28:
		var it = pack[k] if k < pack.size() else [0, 0]
		var id: = int(it[0])
		_pack_grid.add_child(_slot(items_ui.icon_for(id, int(it[1])) if id > 0 and items_ui != null else null, px))
	_refresh_enter()



func _blocker() -> String:
	if _tab == "live":
		if _live_runs.is_empty():
			return "Nobody is fighting a boss right now."
		return "" if not _live_run().is_empty() else "Pick a fight to watch."
	if bosses.is_empty():
		return "Waiting for the boss list..."
	if _sel < 0 or not bool(bosses[_sel].get("avail", false)):
		return "That boss is not available."
	if _load == "kit" and _kit >= _kits().size():
		return "Pick a kit."
	var members: = (_party.get("members", []) as Array).size()
	if (_group == "duo" and members != 2) or (_group == "trio" and members != 3) or (_group == "team" and (members < 4 or members > 8)):
		return "Invite a party matching the selected group."
	if _load != "kit" and _mode == "timed" and not boss_kits.is_empty():
		return "A Timed run of this boss uses one of its loadouts (Preset)."
	if _busy:
		return "Entering..."
	return ""


func _refresh_enter() -> void :
	if _enter == null:
		return
	var why: = _blocker()
	_enter.disabled = why != ""
	if _tab == "live":
		_enter.text = "WATCH " + _live_name.to_upper() if _live_name != "" else "WATCH"
	else:
		_enter.text = "ENTERING..." if _busy else "ENTER BOSS ARENA"
	if why != "" and not _busy and not _status.text.begins_with("Saved"):
		_status.add_theme_color_override("font_color", DIM)
		_status.text = why


func _set_mode(m: String) -> void :
	_mode = m
	for k in _mode_btns:
		(_mode_btns[k] as Button).set_pressed_no_signal(k == m)
	_refresh_enter()


func _set_tab(t: String) -> void :
	_tab = t
	for k in _tab_btns:
		(_tab_btns[k] as Button).set_pressed_no_signal(k == t)
	_search.visible = t == "bosses"
	_list.get_parent().visible = t == "bosses"
	_records.visible = t == "records"
	_live_scroll.visible = t == "live"
	if t == "records":
		_ask_top()
	var live: = t == "live"
	for n in _load_only:
		(n as Control).visible = not live
	for k in _mode_btns:
		(_mode_btns[k] as Control).visible = not live
	_live_note.visible = live
	if live:
		_live_note.text = "Watch from the hub: nobody sees you and nothing can touch you.\n" + Binds.watch_help("the interface", "stop")
	_mode_title.text = "SPECTATE" if live else "CHALLENGE MODE"
	if live:
		_live_ask = 0.0
		_fill_live()
	elif _picker != null and _picker.item_count > 0:
		_set_load(_load)
	_live_side()
	_refresh_enter()


func _ask_top() -> void :
	if _sel >= 0 and _sel < bosses.size():
		command.emit("arena top %s %s %s" % [str(bosses[_sel].get("k", "")), "all" if _rec_kit.is_empty() else _rec_kit, _record_group])
	_show_records()


func on_top(m: Dictionary) -> void :
	_top["%s|%s|%s" % [str(m.get("k", "")), str(m.get("kit", "")), str(m.get("group", "solo"))]] = m
	_show_records()


func _show_records() -> void :
	for c in _records.get_children():
		c.queue_free()
	if _sel < 0 or _sel >= bosses.size():
		return
	var b: Dictionary = bosses[_sel]
	_records.add_child(_label("%s: fastest Timed clears" % str(b.get("n", "")), 18, GOLD))
	var group_tabs: = HBoxContainer.new()
	for group in ["solo", "duo", "trio", "team"]:
		var key: String = group
		var button: = _button(group.capitalize(), func():
			_record_group = key
			_ask_top(), true)
		button.set_pressed_no_signal(group == _record_group)
		group_tabs.add_child(button)
	_records.add_child(group_tabs)
	if not (b.get("kits", []) as Array).is_empty():
		var kits: = HBoxContainer.new()
		for k in [["", "All"], ["budget", "Budget"], ["mid", "Mid"], ["max", "Max"]]:
			var key: String = k[0]
			var pick: = func():
				_rec_kit = key
				_ask_top()
			var kb: = _button(str(k[1]), pick, true)
			kb.set_pressed_no_signal(key == _rec_kit)
			kb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			kits.add_child(kb)
		_records.add_child(kits)
	else:
		_rec_kit = ""
	var t: Dictionary = _top.get("%s|%s|%s" % [str(b.get("k", "")), _rec_kit, _record_group], {})
	var rows: Array = t.get("rows", [])
	if rows.is_empty():
		_records.add_child(_label("No clean Timed clear yet. Be the first.", 16, DIM, true))
	for i in rows.size():
		_records.add_child(_label("%2d.  %-14s %s" % [i + 1, str(rows[i][0]), fmt_ms(int(rows[i][1]))], 17, TEXT, true))
	var mine: = int(t.get("mine", -1))
	_records.add_child(_label("Your best: %s" % (fmt_ms(mine) if mine >= 0 else "-"), 17, Color(1.0, 0.9, 0.6)))
	_records.add_child(_label("A time counts from the boss's appearance to its death, timed by the server; a run with a dev aid (god mode, infinite special, a damage scale) is not recorded.", 14, DIM, true))




func _go() -> void :
	if _blocker() != "":
		_refresh_enter()
		return
	if _tab == "live":
		command.emit("watch " + _live_name)
		set_panel(false)
		return
	var b: Dictionary = bosses[_sel]
	var how: = ""
	match _load:
		"kit":
			how = "kit %d" % int(_kits()[_kit].get("i", _kit))
	_busy = true
	_status.text = ""
	_refresh_enter()
	command.emit("arena enter %s %s %s group %s" % [str(b.get("k", "")), _mode, how, _group])


func on_arena(m: Dictionary) -> void :
	match str(m.get("state", "")):
		"err":
			_busy = false
			_status.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
			_status.text = str(m.get("msg", "That did not work."))
			_refresh_enter()
		"countdown":
			_busy = false
			in_run = true
			_run_name = str(m.get("name", ""))
			_run_timed = str(m.get("mode", "")) == "timed"
			_run_t0 = -1.0
			_final_ms = -1
			set_panel(false)
			_count_to = float(m.get("s", 3))
			_show(_run_name, "Timed: the clock starts when the boss appears" if _run_timed else "Casual: take your time", _count_to + 0.2)
		"start":
			_count_to = 0.0
			_run_t0 = Time.get_ticks_msec() / 1000.0
			_show("FIGHT!", "", 1.0, Color(1.0, 0.4, 0.3))
		"done":
			_run_t0 = -1.0
			_final_ms = int(m.get("ms", -1))
			var big: = "%s DEFEATED" % str(m.get("name", "")).to_upper()
			var small: = "Casual clear" if not bool(m.get("timed", false)) else "%s%s" % [fmt_ms(_final_ms), 
				"  NEW BEST!" if bool(m.get("record", false)) else ("  (%s)" % str(m.get("why", "")) if not bool(m.get("valid", false)) else "  best %s" % fmt_ms(int(m.get("best", -1))))]
			_show(big, small + "   Back to the hub in a moment...", 6.0)
		"failed":
			_run_t0 = -1.0
			var why: = str(m.get("why", ""))
			_show("DEFEATED" if why == "dead" else "RUN ENDED", "You died. Back to the hub in a moment..." if why == "dead" else "You left the arena.", 3.0, Color(1.0, 0.4, 0.35))
		"home":
			in_run = false
			_run_t0 = -1.0
			_line.visible = false
			command.emit("arena list")


func _show(big: String, small: String, secs: float, col: = GOLD) -> void :
	notify.banner(big, small, secs, col)


static func fmt_ms(ms: int) -> String:
	if ms < 0:
		return "-"
	return "%d:%02d.%d" % [ms / 60000, (ms / 1000) % 60, (ms % 1000) / 100]





func on_watch(m: Dictionary) -> void :
	if str(m.get("state", "")) != "list":
		return
	_live_runs = m.get("boss", [])
	_live_at = Time.get_ticks_msec() / 1000.0
	if _live_run().is_empty():
		_live_name = ""
	(_tab_btns["live"] as Button).text = "Live (%d)" % _live_runs.size() if not _live_runs.is_empty() else "Live"
	if _tab == "live":
		_fill_live()
		_live_side()
		_refresh_enter()



func _live_run() -> Dictionary:
	for r in _live_runs:
		if str(r.get("name", "")) == _live_name:
			return r
	return {}


func _boss_index(key: String) -> int:
	for i in bosses.size():
		if str(bosses[i].get("k", "")) == key:
			return i
	return -1



func _live_clock(r: Dictionary) -> String:
	var s: = int(r.get("s", -1))
	if s < 0:
		return "countdown"
	if bool(r.get("over", false)):
		return "finished"
	var t: = s + int(Time.get_ticks_msec() / 1000.0 - _live_at)
	return "%d:%02d" % [t / 60, t % 60]


func _fill_live() -> void :
	for c in _live.get_children():
		c.queue_free()
	if _live_runs.is_empty():
		_live.add_child(_label("Nobody is fighting a boss right now. Runs show here as they start.", 16, DIM, true))
		return
	_live.add_child(_label("Fights happening now. Pick one, then Watch.", 15, DIM, true))
	for r in _live_runs:
		var who: = str(r.get("name", ""))
		var pc: = PanelContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_STOP
		pc.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_pick_live(who))
		var on: = who == _live_name
		pc.add_theme_stylebox_override("panel", _box(Color(0.2, 0.16, 0.13) if on else Color(0.17, 0.155, 0.145), GOLD if on else EDGE, 2 if on else 1, 5))
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(h)
		var pic: = TextureRect.new()
		pic.custom_minimum_size = Vector2(96, 72)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = _thumbs.get(_boss_index(str(r.get("boss", ""))))
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(pic)
		var v: = VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		for l in [_label(who, 20, GOLD), _label("vs %s    %s" % [str(r.get("bname", "")), _live_clock(r)], 15, DIM)]:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		var tags: = HBoxContainer.new()
		tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tags)
		var timed: = str(r.get("mode", "")) == "timed"
		tags.add_child(_tag("Timed" if timed else "Casual", Color(0.35, 0.3, 0.12) if timed else Color(0.26, 0.24, 0.22)))
		if str(r.get("kit", "")) != "":
			tags.add_child(_tag("%s kit" % str(r.get("kit", "")).capitalize(), Color(0.26, 0.24, 0.22)))
		if int(r.get("hp", -1)) >= 0:
			tags.add_child(_tag("Boss %d%%" % int(r.get("hp", 0)), Color(0.45, 0.12, 0.12)))
		if int(r.get("w", 0)) > 0:
			tags.add_child(_tag("%d watching" % int(r.get("w", 0)), Color(0.26, 0.24, 0.22)))
		_live.add_child(pc)


func _pick_live(who: String) -> void :
	_live_name = who
	var i: = _boss_index(str(_live_run().get("boss", "")))
	if i >= 0 and i != _sel:
		select(i)
	_fill_live()
	_live_side()
	_refresh_enter()



func _live_side() -> void :
	if _tab != "live":
		_load_title.text = "LOADOUT"
		return
	var r: = _live_run()
	_load_title.text = "%s WEARS" % _live_name.to_upper() if not r.is_empty() else "WORN"
	if not r.is_empty():
		var hp: = int(r.get("hp", -1))
		_best.text = "%s: %d / %d hit points\n%s%s    %s" % [_live_name, int(r.get("php", 0)), int(r.get("pmax", 0)), 
			("Boss at %d%%    " % hp) if hp >= 0 else "", str(r.get("mode", "")).capitalize(), _live_clock(r)]
	_show_load()




func can_open() -> bool:
	return near and not in_run


func panel_open() -> bool:
	return _root.visible


func set_panel(on: bool) -> void :
	if on == _root.visible:
		return
	_root.visible = on
	if on:
		var p: = get_parent()
		if p != null:
			p.move_child(self, p.get_child_count() - 1)
		_status.text = ""
		command.emit("arena list")
		_live_ask = 0.0
	panel_toggled.emit(on)


var _leave_armed: = -1.0



func leave_key() -> void :
	if not in_run:
		return
	if _leave_armed > 0.0:
		_leave_armed = -1.0
		command.emit("arena leave")
	else:
		_leave_armed = 3.0


func _input(ev: InputEvent) -> void :
	if not _root.visible or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit and ev.keycode != KEY_ESCAPE:
		return
	match (ev as InputEventKey).keycode:
		KEY_ESCAPE:
			set_panel(false)
			get_viewport().set_input_as_handled()
		KEY_UP:
			if _tab == "bosses":
				_step_sel(-1)
				get_viewport().set_input_as_handled()
		KEY_DOWN:
			if _tab == "bosses":
				_step_sel(1)
				get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			_go()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void :
	if _party_invite_left > 0:
		_party_invite_left = maxf(0, _party_invite_left - delta)
		if _party_invite_left == 0:
			_party_inviter = ""
			_party_reply.hide()
			_party_feedback("That party invitation expired.", true)
	_hint.visible = near and not in_run and not _root.visible and not notify.banner_visible()
	if _hint.visible:
		_hint.text = "%s   Boss Arena" % Binds.key_name("use")
	if _root.visible:
		_thumb_next()
		if _tab == "live":
			_live_ask -= delta
			if _live_ask <= 0.0:
				_live_ask = 3.0
				command.emit("watch list")
	if _count_to > 0.0:
		_count_to -= delta
		notify.banner_text(str(maxi(1, ceili(_count_to))))
	if _leave_armed > 0.0:
		_leave_armed -= delta
	if in_run:
		_line.visible = true
		var t: = ""
		if _run_t0 >= 0.0 and _run_timed:
			t = "   " + fmt_ms(int((Time.get_ticks_msec() / 1000.0 - _run_t0) * 1000.0))
		elif _final_ms >= 0 and _run_timed:
			t = "   " + fmt_ms(_final_ms)
		_line.text = "%s  ·  %s%s      %s" % [_run_name, "Timed" if _run_timed else "Casual", t, 
			("Press %s again to leave" if _leave_armed > 0.0 else "(%s twice: leave)") % Binds.key_name("home")]

func _party_feedback(text: String, error: = false) -> void :
	_party_notice.text = text
	_party_notice.add_theme_color_override("font_color", Style.ERROR if error else GOLD)
	_party_notice.visible = not text.is_empty()

func _sync_party_group() -> void :
	var members: = (_party.get("members", []) as Array).size()
	_group = "solo" if members < 2 else ("duo" if members == 2 else ("trio" if members == 3 else "team"))
	_group_picker.select(["solo", "duo", "trio", "team"].find(_group))
	_group_picker.disabled = members > 1
	_group_picker.tooltip_text = "Your whole party enters together. Group size follows the party." if members > 1 else "Invite players to enter together."

func _invite_party() -> void :
	var who: = _invite_name.text.strip_edges()
	if who.is_empty():
		_party_feedback("Type the player's name first.", true)
		return
	_party_feedback("Sending invitation to %s..." % who)
	command.emit("arena party invite " + who.replace(" ", "_"))

func _answer_party(accept: bool) -> void :
	if _party_inviter.is_empty(): return
	party_answered.emit(_party_inviter)
	command.emit("duel party %s %s" % ["accept" if accept else "decline", _party_inviter.replace(" ", "_")])
	_party_inviter = ""
	_party_invite_left = 0
	_party_reply.hide()
	_party_feedback("Joining party..." if accept else "Invitation declined.")

func on_party(message: Dictionary) -> void :
	match str(message.get("state", "")):
		"psent": _party_feedback("Invitation sent to %s." % str(message.get("to", "")))
		"err":
			if panel_open(): _party_feedback(str(message.get("msg", "Invitation failed.")), true)
		"pdeclined": _party_feedback("%s declined your invitation." % str(message.get("by", "")))
		"pinvited":
			_party_inviter = str(message.get("from", ""))
			_party_invite_left = float(message.get("secs", 0))
			_party_feedback("%s invited you to their party." % _party_inviter)
			_party_reply.show()
		"party":
			_party = message
			_sync_party_group()
			_party_inviter = ""
			_party_invite_left = 0
			_party_reply.hide()
			_party_label.text = "Party: " + ", ".join(PackedStringArray(_party.get("members", []))) if not (_party.get("members", []) as Array).is_empty() else "Party: solo"
			_party_feedback(str(message.get("why", "")))
			_show_boss()

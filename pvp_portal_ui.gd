extends Control















const Bundle: = preload("res://asset_bundle.gd")
signal command(line: String)
signal close_asked

const Style: = preload("res://arena_style.gd")
const Binds: = preload("res://binds.gd")
const Boss: = preload("res://boss_arena_ui.gd")
const UiStyle: = preload("res://ui_style.gd")
const W: = 960.0
const H: = 640.0
const MY_SLOTS: = 3
const PLAYER_BODY: = 900000
const CRIMSON: = Color(0.62, 0.11, 0.12)
const FFA: = 10
const STYLE_HELP: = {"classic": "Classic: click to eat, pray and switch, like OSRS. No hotkey bar in the fight.", 
	"modern": "Modern: your hotkey bar holds prayers, food and spells in the fight.", "either": "Either: you wait in both queues and take the first match found."}
const PREFS: = "user://portal.cfg"
const TABS: = [["queue", "QUEUE"], ["bots", "BOT PRACTICE"], ["challenge", "CHALLENGE"], ["ffa", "FREE FOR ALL"], ["watch", "WATCH"]]
const INTRO: = {"queue": "Fight other players from the queue. You are called when a match is found, so you can walk away.", 
	"bots": "Practise a kit against a bot, 1v1.", 
	"challenge": "Challenge someone who is here to a 1v1, or invite them to your party for a 2v2 or 3v3.", 
	"ffa": "Everyone against everyone. Bots fill the empty places and you join at once."}
const FFA_HELP: = {"race": "Kill race: your own kit, first to the target in kills wins.", 
	"gun": "Gun Game: everyone starts on a bronze dagger and each kill moves you up a weapon."}
const SIZE_HELP: = ["Fight solo against one opponent.", "Two per team: your party, or players from the queue.", "Three per team: your party, or players from the queue."]
const BOT_HELP: = {"easy": "Never switches gear, eats or prays. Good for learning a kit.", "normal": "Switches styles, eats and uses specials. Good for practising your gear and mechanics.", 
	"hard": "Reacts at once, reads your prayers and goes for the kill. A real test."}
const SUPPLY_WORDS: = ["shark", "karambwan", "brew", "restore", "potion", "sanfew", "combat", "ranging", "swordfish", "strength", "pouch"]

const DOLL: = {0: Vector2i(1, 0), 1: Vector2i(0, 1), 2: Vector2i(1, 1), 13: Vector2i(2, 1), 3: Vector2i(0, 2), 4: Vector2i(1, 2), 5: Vector2i(2, 2), 
	7: Vector2i(1, 3), 9: Vector2i(0, 4), 10: Vector2i(1, 4), 12: Vector2i(2, 4)}

var items_ui: Node
var npcs: Node
var devwin: Node

var arenas: Array = []
var kits: Array = []
var allowed: = {}
var waiting: = {}
var online: = 0
var ffa_info: = {}
var party: = {}
var queued: = {}
var my_name: = ""

var _tab: = "queue"
var _arena: = "ring"
var _mode: = "casual"
var _style: = "either"
var _size: = 1
var _opp: = "players"
var _diff: = "normal"
var _kit: = "max"
var _busy: = false
var _queued_at: = 0.0
var _players: Array = []
var _pick_player: = ""
var _status_text: = ""
var _status_err: = false
var _refresh_left: = 0.0
var _dress_left: = 0.0

var _root: Control
var _frame: PanelContainer
var _kit_preview: PanelContainer
var _tabs: = {}
var _online: Label
var _intro: Label
var _right: Control
var _sec_players: VBoxContainer
var _sec_arena: VBoxContainer
var _sec_watch: VBoxContainer
var _spacer: Control
var _arena_list: GridContainer
var _arena_rows: = {}
var _arena_desc: Label
var _arena_warn: Label
var _live_box: VBoxContainer
var _live_count: = 0
const LIVE_ROWS: = 6
var _row_size: Control
var _row_diff: Control
var _row_style: Control
var _row_ffa: Control
var _ffa_cards: = {}
var _ffa_help: Label
var _ffa_mode: = "race"
var _pick_row: Control
var _look: Control
var _row_mode: Control
var _mode_cards: = {}
var _style_cards: = {}
var _style_help: Label
var _size_cards: = {}
var _diff_cards: = {}
var _size_help: Label
var _diff_help: Label
var _queue_line: Control
var _queue_info: Label
var _party_panel: Control
var _party_box: VBoxContainer
var _near_rows: VBoxContainer
var _picker: OptionButton
var _pick_keys: Array = []
var _edit_btn: Button
var _view: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _doll: GridContainer
var _pack: GridContainer
var _kit_info: Label
var _go: Button
var _go_title: Label
var _go_line: Label
var _status: Label


func _ready() -> void :
	var cfg: = ConfigFile.new()
	if cfg.load(PREFS) == OK and str(cfg.get_value("portal", "style", "")) in STYLE_HELP:
		_style = str(cfg.get_value("portal", "style"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	get_viewport().size_changed.connect(_layout)
	_layout()
	visible = false




func _move(control: Control, parent: Node) -> void :
	if control.get_parent() != null: control.get_parent().remove_child(control)
	parent.add_child(control)

func _settings_group(title: String, cards: Dictionary) -> VBoxContainer:
	var column: = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	column.add_child(Style.label(title, 16, Style.GOLD))
	var choices: = HBoxContainer.new()
	choices.add_theme_constant_override("separation", 4)
	column.add_child(choices)
	for key in cards:
		var button: Button = cards[key]
		button.custom_minimum_size = Vector2(72, 30)
		preload("res://polished_ui.gd").button(button)
		_move(button, choices)
	return column

func _build() -> void :
	Style.k = 1.0
	_root = Control.new()
	_root.size = Vector2(W, H)
	add_child(_root)

	var stash: = Control.new()
	stash.hide()
	_root.add_child(stash)
	var old_left: = _build_left()
	stash.add_child(old_left)
	var old_right: = _build_right()
	stash.add_child(old_right)
	_frame = PanelContainer.new()
	_frame.size = Vector2(W, H)
	_frame.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, false, true))
	_root.add_child(_frame)
	_frame.minimum_size_changed.connect(_layout.call_deferred)
	var column: = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_frame.add_child(column)
	var header: = HBoxContainer.new()
	header.add_child(Style.label("PvP Arena", 32, Style.GOLD))
	var space: = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(space)
	_online = Style.label("", 16, Style.DIM)
	header.add_child(_online)
	var close: = Style.button("X", func(): close_asked.emit())
	close.custom_minimum_size = Vector2(28, 28)
	header.add_child(close)
	column.add_child(header)

	_pick_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.osrs(_pick_row.get_child(0), 16, true)
	(_pick_row.get_child(0) as Label).text = "Loadout"
	_picker.custom_minimum_size = Vector2(240, 30)
	preload("res://polished_ui.gd").button(_picker)
	var preview: = Style.button("Preview kit", func(): _kit_preview.visible = not _kit_preview.visible)
	_pick_row.add_child(preview)
	_move(_pick_row, column)
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	for entry in TABS:
		var button: = _tab_button(entry[0], entry[1].capitalize())
		button.custom_minimum_size.y = 32
		tabs.add_child(button)
	column.add_child(tabs)
	var body: = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)
	var choices_scroll: = ScrollContainer.new()
	choices_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(choices_scroll)
	var choices: = VBoxContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices_scroll.add_child(choices)
	_move(_sec_arena, choices)
	_move(_sec_players, choices)
	_move(_sec_watch, choices)
	_arena_desc.hide()
	_arena_warn.hide()
	_arena_list.columns = 1
	(_arena_list.get_parent() as ScrollContainer).custom_minimum_size = Vector2(0, 240)
	_right = VBoxContainer.new()
	_right.custom_minimum_size = Vector2(280, 0)
	_right.add_theme_constant_override("separation", 8)
	body.add_child(_right)
	var party_scroll: = ScrollContainer.new()
	party_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	party_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(party_scroll)
	_party_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_move(_party_panel, party_scroll)
	var invite: = HBoxContainer.new()
	var player_name: = LineEdit.new()
	player_name.placeholder_text = "Player name"
	player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.osrs(player_name, 16, false)
	player_name.add_theme_stylebox_override("normal", preload("res://polished_ui.gd").box(false, true))
	invite.add_child(player_name)
	invite.add_child(Style.button("Invite", func():
		if not player_name.text.strip_edges().is_empty(): command.emit("duel party invite " + player_name.text.strip_edges().replace(" ", "_"))))
	_right.add_child(invite)
	var settings: = PanelContainer.new()
	settings.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, true))
	column.add_child(settings)
	var settings_row: = HBoxContainer.new()
	settings_row.add_theme_constant_override("separation", 16)
	settings.add_child(settings_row)
	_row_size = _settings_group("Team size", _size_cards)
	settings_row.add_child(_row_size)
	_row_diff = _settings_group("Bot difficulty", _diff_cards)
	settings_row.add_child(_row_diff)
	_row_style = _settings_group("Combat style", _style_cards)
	settings_row.add_child(_row_style)
	_row_mode = _settings_group("Game mode", _mode_cards)
	settings_row.add_child(_row_mode)
	_row_ffa = _settings_group("Game mode", _ffa_cards)
	settings_row.add_child(_row_ffa)
	var footer: = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	column.add_child(footer)
	_move(_queue_line, footer)
	_queue_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_queue_info.custom_minimum_size.x = 0
	_queue_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	_queue_info.clip_text = true
	_queue_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_move(_go, footer)
	_go.custom_minimum_size = Vector2(230, 38)

	_move(_go_title, stash)
	_move(_go_line, stash)
	for child in _go.get_children():
		_go.remove_child(child)
		child.queue_free()
	_move(_go_title, _go)
	_go_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_go_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_go_title.custom_minimum_size = Vector2.ZERO
	Style.osrs(_go_title, 16, true)
	_move(_status, column)
	_status.custom_minimum_size.y = 16

	_kit_preview = PanelContainer.new()
	_kit_preview.position = Vector2(W - 410, 100)
	_kit_preview.size = Vector2(390, 440)
	_kit_preview.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, false, true))
	_kit_preview.hide()
	_root.add_child(_kit_preview)
	var kit_column: = VBoxContainer.new()
	kit_column.add_child(Style.button("Close kit preview", func(): _kit_preview.hide()))
	_kit_preview.add_child(kit_column)
	_move(_look, kit_column)
	_move(_pack, kit_column)
	_move(_kit_info, kit_column)



func _keycap(key: String, what: String) -> Control:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var cap: = PanelContainer.new()
	var sb: = Style.box(Style.SLOT, UiStyle.EDGE_BRASS, 1, 3)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	cap.add_theme_stylebox_override("panel", sb)
	var k: = Style.label(key, 14, Style.GOLD)
	Style.osrs(k, 14, true)
	cap.add_child(k)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cap)
	h.add_child(Style.label(what, 18, Style.DIM))
	return h



func _tab_button(key: String, title: String) -> Button:
	var b: = Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	var flat: = Style.box(Style.SLOT, Style.EDGE.darkened(0.2), 1, 5)
	var on: = Style.box(Style.PANEL, Style.GOLD.darkened(0.15), 2, 5)
	b.add_theme_stylebox_override("normal", flat)
	b.add_theme_stylebox_override("hover", Style.box(Style.CARD, Style.GOLD.darkened(0.3), 1, 5))
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.pressed.connect( func(): _set_tab(key))
	var h: = HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: = Style.label(title, 24, Style.DIM)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	var badge: = Style.tag("", Style.CRIMSON.darkened(0.1))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.visible = false
	h.add_child(badge)
	b.add_child(h)
	h.minimum_size_changed.connect( func(): b.custom_minimum_size = Vector2(h.get_combined_minimum_size().x + 20, 32))
	b.custom_minimum_size = Vector2(h.get_combined_minimum_size().x + 20, 32)
	_tabs[key] = [b, l, badge]
	return b


func _icon(kind: String, px: float, col: = Style.GOLD) -> Control:
	var ic: = PortalIcon.new()
	ic.kind = kind
	ic.col = col
	ic.custom_minimum_size = Vector2(px, px)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return ic


func _heading(icon: String, text: String) -> Control:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(_icon(icon, 30))
	h.add_child(Style.label(text, 24, Style.GOLD))
	return h


func _rule() -> Control:
	var r: = ColorRect.new()
	r.color = UiStyle.RULE
	r.custom_minimum_size = Vector2(0, 2)
	return r



func _chip(title: String, cb: Callable) -> Button:
	var b: = Style.button(title, cb, true)
	Style.osrs(b, 24, true)
	b.custom_minimum_size = Vector2(90, 36)
	return b



func _form_row(title: String, cards: Dictionary, help: Label) -> HBoxContainer:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var l: = Style.label(title, 24, UiStyle.HEAD)
	l.custom_minimum_size = Vector2(120, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	for k in cards:
		h.add_child(cards[k])
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help.hide()
	h.add_child(help)
	return h


func _build_left() -> Control:
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_intro = Style.label("", 18, Style.DIM, true)
	v.add_child(_intro)

	_sec_players = VBoxContainer.new()
	_sec_players.add_theme_constant_override("separation", 8)
	_sec_players.add_child(_heading("people2", "PLAYERS HERE"))
	var ns: = ScrollContainer.new()
	ns.custom_minimum_size = Vector2(0, 230)
	ns.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_near_rows = VBoxContainer.new()
	_near_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_near_rows.add_theme_constant_override("separation", 8)
	ns.add_child(_near_rows)
	_sec_players.add_child(ns)
	v.add_child(_sec_players)

	_sec_arena = VBoxContainer.new()
	_sec_arena.add_theme_constant_override("separation", 10)
	_sec_arena.add_child(_heading("arena", "ARENA"))
	_arena_list = GridContainer.new()
	_arena_list.columns = 2
	_arena_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arena_list.add_theme_constant_override("h_separation", 8)
	_arena_list.add_theme_constant_override("v_separation", 8)
	_arena_list.add_child(Style.label("Loading the arenas...", 18, Style.DIM))
	var arena_scroll: = ScrollContainer.new()
	arena_scroll.custom_minimum_size = Vector2(0, 240)
	arena_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	arena_scroll.add_child(_arena_list)
	_sec_arena.add_child(arena_scroll)
	_arena_desc = Style.label("", 18, Style.TEXT, true)
	_sec_arena.add_child(_arena_desc)
	_arena_warn = Style.label("", 18, Style.ERROR, true)
	_sec_arena.add_child(_arena_warn)
	_sec_arena.add_child(_rule())
	v.add_child(_sec_arena)

	for n in [1, 2, 3]:
		var size: int = n
		_size_cards[n] = _chip("%dv%d" % [n, n], func(): _set_team(size))
	_size_help = Style.label("", 18, Style.DIM, true)
	_row_size = _form_row("Team size", _size_cards, _size_help)
	v.add_child(_row_size)
	var tints: = {"easy": Color(0.16, 0.3, 0.17), "normal": Color(0.36, 0.3, 0.14), "hard": Color(0.36, 0.12, 0.11)}
	for k in ["easy", "normal", "hard"]:
		var key: String = k
		var c: = _chip(key.capitalize(), func(): _set_diff(key))
		var tint: Color = tints[key]
		c.add_theme_stylebox_override("normal", Style.box(tint.darkened(0.35), tint, 2, 3))
		c.add_theme_stylebox_override("hover", Style.box(tint.darkened(0.15), tint.lightened(0.2), 2, 3))
		c.add_theme_stylebox_override("pressed", Style.box(tint, Style.GOLD, 3, 3))
		c.add_theme_stylebox_override("hover_pressed", Style.box(tint.lightened(0.06), Style.GOLD, 3, 3))
		_diff_cards[key] = c
	_diff_help = Style.label("", 18, Style.DIM, true)
	_row_diff = _form_row("Difficulty", _diff_cards, _diff_help)
	v.add_child(_row_diff)
	_ffa_cards["race"] = _chip("Kill race", func(): _set_ffa_mode("race"))
	_ffa_cards["gun"] = _chip("Gun Game", func(): _set_ffa_mode("gun"))
	_ffa_help = Style.label("", 18, Style.DIM, true)
	_row_ffa = _form_row("Mode", _ffa_cards, _ffa_help)
	v.add_child(_row_ffa)
	for k in ["classic", "modern", "either"]:
		var key: String = k
		_style_cards[key] = _chip(key.capitalize(), func(): _set_style(key))
	_style_help = Style.label("", 18, Style.DIM, true)
	_row_style = _form_row("Combat style", _style_cards, _style_help)
	v.add_child(_row_style)
	_mode_cards["casual"] = _chip("Casual", func(): _set_mode("casual"))
	_mode_cards["ranked"] = _chip("Ranked", func(): _set_mode("ranked"))
	_row_mode = _form_row("Game mode", _mode_cards, Style.label("Ranked comes later.", 18, Style.DIM, true))
	v.add_child(_row_mode)
	_spacer = Control.new()
	_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_spacer)

	_queue_line = HBoxContainer.new()
	_queue_line.add_theme_constant_override("separation", 12)
	_queue_line.add_child(_icon("hourglass", 30))
	_queue_info = Style.label("", 24, UiStyle.HEAD, true)
	_queue_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_queue_line.add_child(_queue_info)
	v.add_child(_queue_line)
	_party_panel = PanelContainer.new()
	var psb: = Style.box(Style.PANEL, Style.EDGE.darkened(0.2), 1, 4)
	psb.set_content_margin_all(16)
	_party_panel.add_theme_stylebox_override("panel", psb)
	var ph: = HBoxContainer.new()
	ph.add_theme_constant_override("separation", 14)
	ph.add_child(_icon("people2", 30))
	_party_box = VBoxContainer.new()
	_party_box.add_theme_constant_override("separation", 6)
	_party_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(_party_box)
	_party_panel.add_child(ph)
	v.add_child(_party_panel)

	_sec_watch = VBoxContainer.new()
	_sec_watch.add_theme_constant_override("separation", 10)
	_sec_watch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sec_watch.add_child(_heading("duel", "FIGHTING NOW"))
	_live_box = VBoxContainer.new()
	_live_box.add_theme_constant_override("separation", 10)
	_live_box.add_child(Style.label("Nobody is fighting right now.", 18, Style.DIM))
	_sec_watch.add_child(_live_box)
	v.add_child(_sec_watch)
	return v



func on_watch(m: Dictionary) -> void :
	if str(m.get("state", "")) != "list" or _live_box == null:
		return
	for c in _live_box.get_children():
		c.queue_free()
	var rows: Array = m.get("duels", [])
	_live_count = rows.size()
	if rows.is_empty():
		_live_box.add_child(Style.label("Nobody is fighting right now.", 18, Style.DIM))
		_refresh()
		return
	for i in mini(rows.size(), LIVE_ROWS):
		var d: Dictionary = rows[i]
		var sides: Array = d.get("sides", [])
		var names: Array = sides.map( func(sd): return " & ".join(sd))
		var first: = str((sides[0] as Array)[0]) if not sides.is_empty() and not (sides[0] as Array).is_empty() else ""
		var row: = PanelContainer.new()
		var sb: = Style.box(Style.CARD, Style.EDGE.darkened(0.2), 1, 4)
		row.add_theme_stylebox_override("panel", sb)
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var tv: = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(Style.label(" vs ".join(names), 24, UiStyle.HEAD, true))
		var n: = int(d.get("size", 1))
		var w: = int(d.get("w", 0))
		tv.add_child(Style.label("%dv%d  •  %s%s" % [n, n, str(d.get("score", "")), ("  •  %d watching" % w) if w > 0 else ""], 18, Style.DIM))
		h.add_child(tv)
		var b: = Style.button("Watch", func():
			command.emit("watch " + first)
			close_asked.emit())
		Style.osrs(b, 24, true)
		b.custom_minimum_size = Vector2(100, 36)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		row.add_child(h)
		_live_box.add_child(row)
	if rows.size() > LIVE_ROWS:
		_live_box.add_child(Style.label("+%d more (%s / %s while watching)" % [rows.size() - LIVE_ROWS, Binds.key_name("spec_prev"), Binds.key_name("spec_next")], 18, Style.DIM))
	_refresh()


func _build_right() -> Control:
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(360, 0)
	var pr: = HBoxContainer.new()
	pr.add_theme_constant_override("separation", 10)
	var pl: = Style.label("LOADOUT", 32, Style.GOLD)
	pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pr.add_child(pl)
	_picker = OptionButton.new()
	_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker.custom_minimum_size = Vector2(0, 36)
	_picker.focus_mode = Control.FOCUS_NONE
	Style.osrs(_picker, 24, true)
	_picker.add_theme_stylebox_override("normal", Style.box(Style.SLOT, Style.EDGE, 1, 3))
	_picker.add_theme_stylebox_override("hover", Style.box(Style.SLOT, Style.GOLD.darkened(0.3), 1, 3))
	_picker.add_theme_stylebox_override("pressed", Style.box(Style.SLOT, Style.GOLD.darkened(0.15), 1, 3))
	_picker.item_selected.connect( func(i): _pick_kit(i))
	pr.add_child(_picker)
	_edit_btn = Style.button("", func(): _edit())
	_edit_btn.custom_minimum_size = Vector2(36, 36)
	var pen: = _icon("pencil", 24, Style.TEXT)
	pen.anchor_left = 0.5
	pen.anchor_right = 0.5
	pen.anchor_top = 0.5
	pen.anchor_bottom = 0.5
	pen.offset_left = -12
	pen.offset_right = 12
	pen.offset_top = -12
	pen.offset_bottom = 12
	_edit_btn.add_child(pen)
	pr.add_child(_edit_btn)
	v.add_child(pr)
	_pick_row = pr
	var look: = HBoxContainer.new()
	look.add_theme_constant_override("separation", 16)
	var vc: = SubViewportContainer.new()
	vc.custom_minimum_size = Vector2(180, 170)
	vc.stretch = true
	look.add_child(vc)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = false
	_view.msaa_3d = Viewport.MSAA_4X
	vc.add_child(_view)
	Boss._stage(_view)
	_pivot = Node3D.new()
	_view.add_child(_pivot)
	_cam = _view.get_node("cam")
	_doll = GridContainer.new()
	_doll.columns = 3
	_doll.add_theme_constant_override("h_separation", 6)
	_doll.add_theme_constant_override("v_separation", 6)
	_doll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	look.add_child(_doll)
	v.add_child(look)
	_look = look
	_pack = GridContainer.new()
	_pack.columns = 7
	_pack.add_theme_constant_override("h_separation", 4)
	_pack.add_theme_constant_override("v_separation", 4)
	v.add_child(_pack)
	_kit_info = Style.label("", 18, Style.DIM, true)
	_kit_info.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(_kit_info)
	var spacer: = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	_go = Style.button("", func(): act(), false)
	_go.custom_minimum_size = Vector2(0, 64)
	Style.go_button(_go)
	var gh: = HBoxContainer.new()
	gh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gh.alignment = BoxContainer.ALIGNMENT_CENTER
	gh.add_theme_constant_override("separation", 18)
	gh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gh.add_child(_icon("swords", 48, Color(0.95, 0.92, 0.85)))
	var gv: = VBoxContainer.new()
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gv.custom_minimum_size = Vector2(260, 0)
	_go_title = Style.label("", 32, Color(0.97, 0.95, 0.88))
	_go_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gv.add_child(_go_title)
	_go_line = Style.label("", 18, Color(0.88, 0.95, 0.82))
	_go_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_go_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_go_line.custom_minimum_size = Vector2(260, 0)
	gv.add_child(_go_line)
	gh.add_child(gv)
	_go.add_child(gh)
	v.add_child(_go)
	_status = Style.label("", 18, Style.DIM, true)
	v.add_child(_status)
	return v




func _layout() -> void :
	var vp: = get_viewport_rect().size
	var minimum: = _frame.get_combined_minimum_size()
	var extent: = Vector2(maxf(W, minimum.x), maxf(H, minimum.y))
	var factor: = preload("res://ui_scale.gd").window(vp, extent, 24.0)
	_frame.size = extent
	_root.size = extent
	_root.scale = Vector2.ONE * factor
	_root.position = ((vp - extent * factor) / 2).round()





func on_list(m: Dictionary) -> void :
	var first: = kits.is_empty()
	var arenas_changed: = str(m.get("arenas", [])) != str(arenas)
	arenas = m.get("arenas", [])
	kits = m.get("kits", [])
	allowed.clear()
	for id in m.get("allowed", []):
		allowed[int(id)] = true
	waiting = m.get("waitingStyle", {})
	online = int(m.get("online", 0))
	ffa_info = m.get("ffa", {})
	party = m.get("party", {})
	var was_queued: = not queued.is_empty()
	queued = m.get("queued", {}) if m.has("queued") else {}
	if not was_queued and not queued.is_empty():
		_queued_at = Time.get_ticks_msec() / 1000.0
	if arenas_changed:
		_fill_arenas()
	if first:
		_fill_picker()
		_show_kit()
	_refresh()


func _fill_arenas() -> void :
	for c in _arena_list.get_children():
		c.queue_free()
	_arena_rows.clear()
	for a in arenas:
		var row: = _arena_row(a)
		_arena_list.add_child(row)
		_arena_rows[str(a.get("k", ""))] = row
	if _arena_by(_arena).is_empty() or not bool(_arena_by(_arena).get("avail", false)):
		for a in arenas:
			if bool(a.get("avail", false)):
				_arena = str(a.get("k", ""))
				break


func _arena_by(key: String) -> Dictionary:
	for a in arenas:
		if str(a.get("k", "")) == key:
			return a
	return {}



func _arena_row(a: Dictionary) -> Control:
	var key: = str(a.get("k", ""))
	var available: = bool(a.get("avail", false))
	var card: = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 78
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.tooltip_text = str(a.get("desc", "")) if available else str(a.get("why", "Unavailable"))
	card.gui_input.connect( func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: select_arena(key))
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var picture: = _thumb(key, available)
	picture.custom_minimum_size = Vector2(128, 64)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var words: = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	words.add_child(Style.label(str(a.get("n", "Arena")), 16, Style.GOLD))
	var sizes: Array = (a.get("sizes", []) as Array).map( func(n): return "%dv%d" % [n, n])
	if bool(a.get("ffa", false)): sizes.append("FFA")
	words.add_child(Style.label(" / ".join(sizes) if available else "Coming soon", 16, Style.DIM))
	if not available: card.modulate.a = 0.55
	return card




func _thumb(key: String, avail: bool) -> Control:
	var path: = preload("res://asset_path.gd").of("res://assets/ui/arenas/%s.png" % key)
	if FileAccess.file_exists(path):
		var t: = TextureRect.new()
		t.texture = ImageTexture.create_from_image(Image.load_from_file(path))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.clip_contents = true
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not avail:
			t.self_modulate = Color(0.55, 0.55, 0.55)
		return t
	var p: = PanelContainer.new()
	var sb: = Style.box(Style.SLOT, Style.EDGE.darkened(0.2), 1, 3)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic: = _icon("arena", 80, Style.GOLD.darkened(0.25) if avail else Style.DIM.darkened(0.3))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.add_child(ic)
	return p


func _mark_arenas() -> void :
	for key in _arena_rows:
		var on: bool = key == _arena
		var sb: = Style.box(Style.CARD_ON if on else Style.CARD, Style.GOLD if on else Style.EDGE.darkened(0.2), 2 if on else 1, 5)
		sb.set_content_margin_all(8)
		var row: PanelContainer = _arena_rows[key]
		row.add_theme_stylebox_override("panel", sb)
		row.visible = _tab != "ffa" or bool(_arena_by(key).get("ffa", false))


func select_arena(key: String) -> void :
	var a: = _arena_by(key)
	if a.is_empty():
		return
	if not bool(a.get("avail", false)):
		_say("%s is %s." % [str(a.get("n", "")), str(a.get("why", "not available"))], true)
		return
	if _size == FFA and not bool(a.get("ffa", false)):
		_say("%s has no free for all." % str(a.get("n", "")), true)
		return
	_arena = key
	_refresh()


func _step_arena(d: int) -> void :
	var keys: Array = []
	for a in arenas:
		if bool(a.get("avail", false)) and (_size != FFA or bool(a.get("ffa", false))):
			keys.append(str(a.get("k", "")))
	if keys.is_empty():
		return
	var at: = maxi(keys.find(_arena), 0)
	select_arena(keys[clampi(at + d, 0, keys.size() - 1)])




func _set_mode(m: String) -> void :
	if m == "ranked":
		_say("Ranked is not available yet.", true)
		_refresh()
		return
	_mode = m
	_refresh()


func _set_style(st: String) -> void :
	_style = st
	var cfg: = ConfigFile.new()
	cfg.load(PREFS)
	cfg.set_value("portal", "style", st)
	cfg.save(PREFS)
	_refresh()



func _set_team(n: int) -> void :
	if n == FFA:
		if arenas.any( func(a): return bool(a.get("ffa", false)) and bool(a.get("avail", false))):
			_set_tab("ffa")
		return
	if _tab != "queue":
		_set_tab("queue")
	_size = n
	_refresh()



func _set_tab(t: String) -> void :
	_tab = t
	match t:
		"queue":
			_opp = "players"
			if _size == FFA:
				_size = 1
		"bots":
			_opp = "bots"
			_size = 1
		"challenge":
			_opp = "nearby"
			_size = 1
			command.emit("plist")
		"ffa":
			_opp = "players"
			_size = FFA
			if not bool(_arena_by(_arena).get("ffa", false)):
				for a in arenas:
					if bool(a.get("ffa", false)) and bool(a.get("avail", false)):
						_arena = str(a.get("k", ""))
						break
		"watch":
			command.emit("watch list")
	_fill_picker()
	_show_kit()
	_refresh()



func _set_ffa_mode(k: String) -> void :
	_ffa_mode = k
	_show_kit()
	_refresh()


func _gun() -> bool:
	return _tab == "ffa" and _ffa_mode == "gun"



func _gun_text() -> String:
	var g: Dictionary = ffa_info.get("gun", {})
	var names: Array = g.get("weapons", [])
	return "GUN GAME\nEveryone starts on the first weapon with no armour, Defence 1 and 50 hit points. Each kill swaps your weapon for the next one, heals you and fills your special bar. The first kill with the last weapon wins. Prayers on, no food.\n\nThe weapons: %s." % ", ".join(names)


func _set_diff(d: String) -> void :
	_diff = d
	_refresh()


func _fill_picker() -> void :
	_picker.clear()
	_pick_keys.clear()
	for k in kits:
		_picker.add_item(str(k.get("n", "?")))
		_pick_keys.append(str(k.get("k", "")))
	if _opp == "players":
		var mine: = _my_loads()
		_picker.add_separator("Your loadouts")
		_pick_keys.append("")
		for i in MY_SLOTS:
			var e: Dictionary = mine[i] if i < mine.size() else {}
			_picker.add_item("%s%s" % [str(e.get("name", "Loadout %d" % (i + 1))), "" if Boss._filled(e) else "  (empty)"])
			_pick_keys.append("custom%d" % i)
	if not (_kit in _pick_keys):
		_kit = "max"
	_picker.select(maxi(_pick_keys.find(_kit), 0))


func _pick_kit(i: int) -> void :
	if i < 0 or i >= _pick_keys.size() or str(_pick_keys[i]) == "":
		return
	_kit = str(_pick_keys[i])
	_show_kit()
	_refresh()


func _my_loads() -> Array:
	if devwin != null and devwin.get("_my_loads") != null:
		if (devwin._my_loads as Array).is_empty() and devwin.has_method("_load_my"):
			devwin._load_my()
		return devwin._my_loads
	return []


func _custom_index() -> int:
	return int(_kit.trim_prefix("custom")) if _kit.begins_with("custom") else -1


func _kit_by(key: String) -> Dictionary:
	for k in kits:
		if str(k.get("k", "")) == key:
			return k
	return {}


func _kit_name() -> String:
	var ci: = _custom_index()
	if ci >= 0:
		var mine: = _my_loads()
		return str(mine[ci].get("name", "Loadout %d" % (ci + 1))) if ci < mine.size() else "Custom"
	return str(_kit_by(_kit).get("n", _kit))



func _contents() -> Array:
	var ci: = _custom_index()
	if ci >= 0:
		var mine: = _my_loads()
		if ci >= mine.size():
			return [[], []]
		return [(mine[ci].get("worn", []) as Array).filter( func(it): return int(it[0]) > 0), mine[ci].get("inv", [])]
	var k: = _kit_by(_kit)
	var worn: Array = []
	for id in k.get("worn", []):
		worn.append([int(id), 1])
	return [worn, k.get("pack", [])]


func _show_kit() -> void :
	for c in _doll.get_children():
		c.queue_free()
	for c in _pack.get_children():
		c.queue_free()
	var got: = _contents()
	var worn: Array = got[0]
	var at: = {}
	for it in worn:
		var slot: = int(_meta(int(it[0])).get("w", -1))
		if DOLL.has(slot):
			at[DOLL[slot]] = it
	for row in 5:
		for col in 3:
			var cell: = Vector2i(col, row)
			if at.has(cell):
				var it: Array = at[cell]
				_doll.add_child(Style.slot(_icon_of(int(it[0]), int(it[1])), 32, _name_of(int(it[0]))))
			elif cell in DOLL.values():
				_doll.add_child(Style.slot(null, 32))
			else:
				var gap: = Control.new()
				gap.custom_minimum_size = Vector2(32, 32)
				_doll.add_child(gap)
	var pack: Array = got[1]
	for i in 28:
		var it = pack[i] if i < pack.size() else [0, 0]
		var id: = int(it[0])
		_pack.add_child(Style.slot(_icon_of(id, int(it[1])) if id > 0 else null, 32, ("%s x%d" % [_name_of(id), int(it[1])]) if id > 0 and int(it[1]) > 1 else _name_of(id) if id > 0 else ""))
	_kit_info.text = _kit_text(worn, pack)
	_dress()


func _meta(id: int) -> Dictionary:
	if npcs != null and npcs.get("item_meta") != null:
		return npcs.item_meta.get(id, {})
	return {}


func _icon_of(id: int, count: int) -> Texture2D:
	return items_ui.icon_for(id, count) if items_ui != null else null


func _name_of(id: int) -> String:
	return items_ui.item_name(id) if items_ui != null else "item %d" % id



func _kit_text(worn: Array, pack: Array) -> String:
	var counts: = {}
	var order: Array = []
	for it in pack:
		var id: = int(it[0])
		if id <= 0:
			continue
		var n: = _name_of(id).replace("(4)", "").replace("(3)", "").replace("(2)", "").replace("(1)", "").strip_edges()
		var low: = n.to_lower()
		if not SUPPLY_WORDS.any( func(w): return low.contains(w)):
			continue
		if not counts.has(n):
			counts[n] = 0
			order.append(n)
		counts[n] += maxi(int(it[1]), 1) if low.contains("pouch") == false else 1
	var supplies: Array = []
	for n in order:
		supplies.append("%d %s" % [counts[n], n])
	var ci: = _custom_index()
	if ci >= 0:
		var bad: = 0
		for it in worn + pack:
			if int(it[0]) > 0 and not allowed.has(int(it[0])):
				bad += 1
		return "Your own loadout, at the Max/Med kit's levels (everything 99).%s\nSupplies: %s" % [
			("\n%d item(s) are not from the four kits: not allowed." % bad) if bad > 0 else "", ", ".join(supplies) if not supplies.is_empty() else "none"]
	var k: = _kit_by(_kit)
	if k.is_empty():
		return ""
	var lv: Array = k.get("lv", [0, 0, 0, 0, 0, 0])
	_kit_info.tooltip_text = """%s
%s
Supplies: %s""" %[str(k.get("desc", "")), str(k.get("rules", "")), ", ".join(supplies)]
	return """%s  •  Combat %d
Att %d • Str %d • Def %d • HP %d • Rng %d • Mag %d""" %[str(k.get("style", "")), int(k.get("cb", 0)), 
		int(lv[0]), int(lv[1]), int(lv[2]), int(lv[3]), int(lv[4]), int(lv[5])]



func _dress() -> void :
	for c in _pivot.get_children():
		c.queue_free()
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
	for it in _contents()[0]:
		ids.append(int(it[0]))
	var n: = {"visual": model, "id": -1, "node": holder}
	npcs._dress(n, {"worn": ids, "name": ""})
	var tag = n.get("tag")
	if tag != null:
		(tag as Node).queue_free()
	Boss._frame(model, _cam, _pivot, 3.1)
	_dress_left = 2.0





func blocker() -> String:
	if not queued.is_empty():
		return ""
	if arenas.is_empty():
		return "Loading the arenas..."
	var a: = _arena_by(_arena)
	if a.is_empty() or not bool(a.get("avail", false)):
		return "Pick an arena that is open."
	if _size == FFA:
		if not bool(a.get("ffa", false)):
			return "%s has no free for all: pick the Skullslayer Arena." % str(a.get("n", ""))
	elif not (_size in (a.get("sizes", []) as Array).map( func(x): return int(x))):
		return "%s does not hold %dv%d: pick another arena or team size." % [str(a.get("n", "")), _size, _size]
	if _mode != "casual":
		return "Ranked is not available yet."
	if _gun():
		return "Waiting for the server..." if _busy else ""
	var ci: = _custom_index()
	if ci >= 0:
		if _opp != "players" and _size != FFA:
			return "Bots and challenges use a preset kit."
		var mine: = _my_loads()
		if ci >= mine.size() or not Boss._filled(mine[ci]):
			return "That loadout slot is empty: save one first (the pencil)."
		var got: = _contents()
		for it in got[0] + got[1]:
			if int(it[0]) > 0 and not allowed.has(int(it[0])):
				return "Custom loadouts may only use items from the four kits (%s is not one)." % _name_of(int(it[0]))
	elif _kit_by(_kit).is_empty():
		return "Pick a kit."
	if _size == FFA:
		return "Waiting for the server..." if _busy else ""
	var members: Array = party.get("members", [])
	var leader: = str(party.get("leader", ""))
	match _opp:
		"bots":
			if _size != 1:
				return "Team bot practice is not available yet: pick 1v1."
			if members.size() > 1:
				return "Leave your party to practise against a bot."
		"players":
			if members.size() > 1 and leader != my_name:
				return "Only %s, your party's leader, can queue." % leader
			if members.size() > _size:
				return "Your party has %d: pick %dv%d or more." % [members.size(), members.size(), members.size()]
		"nearby":
			if _size != 1:
				return "Challenges are 1v1: pick 1v1."
			if _pick_player == "":
				return "Pick someone to challenge."
	if _busy:
		return "Waiting for the server..."
	return ""


func _config_line() -> String:
	if _gun():
		return "%s • %d weapons" % [_style.capitalize(), int((ffa_info.get("gun", {}) as Dictionary).get("steps", 15))]
	if _size == FFA:
		return "FFA • %s • first to %d • %s" % [_style.capitalize(), int(ffa_info.get("to", 20)), _kit_name()]
	var parts: Array = ["%dv%d" % [_size, _size], (_one_style() if _opp != "players" else _style).capitalize()]
	if _opp == "bots":
		parts[0] = "%s bot" % _diff.capitalize()
	parts.append(str(_arena_by(_arena).get("n", "")))
	parts.append(_kit_name())
	return " • ".join(parts)



func act() -> void :
	if not queued.is_empty():
		command.emit("duel leave")
		_busy = true
		_refresh()
		return
	var why: = blocker()
	if why != "":
		_say(why, true)
		return
	_busy = true
	_say("", false)
	if _gun():
		command.emit("duel ffa join gungame style=" + _style)
		_refresh()
		return
	if _size == FFA:
		var join: = "duel ffa join %s" % ("custom" if _custom_index() >= 0 else _kit)
		if _custom_index() >= 0:
			join += " " + str(devwin.my_line(_my_loads()[_custom_index()])).trim_prefix("myload ")
		command.emit(join + " style=" + _style)
		_refresh()
		return
	match _opp:
		"players":
			var line: = "duel queue %s %d %s %s" % ["custom" if _custom_index() >= 0 else _kit, _size, _arena, _mode]
			if _custom_index() >= 0:
				line += " " + str(devwin.my_line(_my_loads()[_custom_index()])).trim_prefix("myload ")
			command.emit(line + " style=" + _style)
		"bots":
			command.emit("duel bot %s %s %d %s style=%s" % [_kit, _diff, _size, _arena, _one_style()])
		"nearby":
			command.emit("duel challenge %s %s %s style=%s" % [_pick_player.replace(" ", "_"), _kit, _arena, _one_style()])
	_refresh()


func _edit() -> void :
	var ci: = _custom_index()
	if ci < 0:
		_say("Preset kits are the same for everyone who fights in them. Pick one of your own loadouts to change what you take.", false)
		return
	if devwin == null or not devwin.has_method("save_my"):
		return
	_my_loads()
	devwin.save_my(ci)
	_fill_picker()
	_show_kit()
	_say("Saved what you wear and carry now to %s." % _kit_name(), false)
	_refresh()


func _say(text: String, err: bool) -> void :
	_status_text = text
	_status_err = err
	_refresh()





func ffa_joined() -> void :
	_busy = false
	_refresh()



func reset() -> void :
	_busy = false
	queued = {}
	party = {}
	_refresh()



func on_duel(m: Dictionary) -> void :
	match str(m.get("state", "")):
		"list":
			on_list(m)
			return
		"queued":
			_busy = false
			if queued.is_empty():
				_queued_at = Time.get_ticks_msec() / 1000.0
			queued = m
			_say("", false)
		"idle":
			_busy = false
			queued = {}
			var why: = str(m.get("why", ""))
			match why:
				"party":
					_say("Your party changed: the queue was cancelled.", true)
				"gone":
					_say("%s left before the match began." % str(m.get("by", "Someone")), true)
				"left":
					_say("You left the queue." if str(m.get("by", "")) == my_name else "%s cancelled the queue." % str(m.get("by", "")), false)
		"err":
			_busy = false
			_say(str(m.get("msg", "That did not work.")), true)
		"sent":
			_busy = false
			_say("Challenge sent to %s." % str(m.get("to", "")), false)
		"declined":
			_say("%s declined." % str(m.get("by", "")), true)
		"expired":
			_say("%s did not answer." % str(m.get("to", "")), true)
		"party":
			party = m
			var why: = str(m.get("why", ""))
			if why == "kicked":
				_say("You were removed from the party.", true)
			elif why != "":
				_say(why + ".", false)
		"psent":
			_say("Party invitation sent to %s." % str(m.get("to", "")), false)
		"pdeclined":
			_say("%s declined your invitation." % str(m.get("by", "")), true)
		"found":
			_busy = false
			queued = {}
	_refresh()


func _key_of(m: Dictionary) -> String:
	return "%s/%s/%d/%s/%s" % [str(m.get("mode", "casual")), str(m.get("style", "classic")), int(m.get("size", 1)), str(m.get("arena", "ring")), str(m.get("ladder", ""))]



func _one_style() -> String:
	return "classic" if _style == "either" else _style



func _waiting_for(style: String, mode: String, size: int, arena: String, kit: String) -> int:
	var n: = 0
	for st in ["classic", "modern", "either"]:
		if style == "either" or st == style or st == "either":
			n += int(waiting.get("%s/%s/%d/%s/%s" % [mode, st, size, arena, kit], 0))
	return n



func on_players(msg: Dictionary) -> void :
	_players.clear()
	var me: = int(msg.get("me", -1))
	var mx: = 0.0
	var my: = 0.0
	for p in msg.get("p", []):
		if int(p[0]) == me:
			my_name = str(p[1])
			mx = float(p[2])
			my = float(p[3])
	for p in msg.get("p", []):
		if int(p[0]) != me:
			_players.append([str(p[1]), Vector2(float(p[2]) - mx, float(p[3]) - my).length()])
	_players.sort_custom( func(a, b): return a[1] < b[1])
	if not _players.any( func(p): return p[0] == _pick_player):
		_pick_player = ""
	_refresh()




func _refresh() -> void :
	if _go == null:
		return
	_mark_arenas()
	var a: = _arena_by(_arena)
	var sizes: Array = (a.get("sizes", []) as Array).map( func(x): return int(x))
	var desc: = str(a.get("desc", ""))
	_arena_desc.text = ("%s: %s" % [str(a.get("n", "")), desc.left(1).to_lower() + desc.substr(1)]) if not a.is_empty() else ""
	_arena_warn.text = ("%s does not hold %dv%d." % [str(a.get("n", "")), _size, _size]) if not a.is_empty() and _size != FFA and not (_size in sizes) else ""
	for k in _mode_cards:
		(_mode_cards[k] as Button).set_pressed_no_signal(k == _mode)
	var ranked: Button = _mode_cards["ranked"]
	ranked.tooltip_text = "Ranked is not available yet."
	ranked.modulate = Color(1, 1, 1, 0.5)
	(_mode_cards["casual"] as Button).tooltip_text = "Casual: best of three, no rating. Ranked comes later."
	var one: = _opp != "players"
	for k in _style_cards:
		(_style_cards[k] as Button).set_pressed_no_signal(k == (_one_style() if one else _style))
		(_style_cards[k] as Button).tooltip_text = STYLE_HELP[k]
		(_style_cards[k] as Button).visible = k != "either" or not one
	_style_help.text = STYLE_HELP[_one_style() if one else _style]
	for n in _size_cards:
		var c: Button = _size_cards[n]
		c.set_pressed_no_signal(n == _size)
		var ok: bool = a.is_empty() or (n in sizes)
		c.modulate = Color(1, 1, 1, 1.0 if ok else 0.5)
		c.tooltip_text = SIZE_HELP[n - 1] if ok else "%s does not hold %dv%d." % [str(a.get("n", "")), n, n]
	if _size != FFA:
		_size_help.text = SIZE_HELP[_size - 1]
	for k in _diff_cards:
		var c: Button = _diff_cards[k]
		c.set_pressed_no_signal(k == _diff)
		c.disabled = _size != 1
		c.tooltip_text = "Team bot practice is not available yet: bots do not know teams." if _size != 1 else ""
	_diff_help.text = BOT_HELP[_diff] if _size == 1 else "Team bot practice is not available yet: bots do not know teams. Pick 1v1."

	var watch: = _tab == "watch"
	_intro.text = Binds.watch_help("interface", "stop watching") if watch else str(INTRO[_tab])
	_sec_players.visible = _tab == "challenge"
	_sec_arena.visible = not watch
	_row_size.visible = _tab == "queue"
	_row_diff.visible = _tab == "bots"
	_row_style.visible = not watch
	_row_ffa.visible = _tab == "ffa"
	for k in _ffa_cards:
		(_ffa_cards[k] as Button).set_pressed_no_signal(k == _ffa_mode)
	_ffa_help.text = FFA_HELP[_ffa_mode]
	_pick_row.visible = true
	_look.visible = not _gun()
	_pack.visible = not _gun()
	if _gun():
		_kit_info.text = _gun_text()
	_row_mode.visible = _tab == "queue"
	_queue_line.visible = _tab == "queue" or _tab == "ffa"
	_party_panel.visible = true
	_sec_watch.visible = watch
	_spacer.visible = not watch
	_right.visible = true
	for k in _tabs:
		var tb: Array = _tabs[k]
		(tb[0] as Button).set_pressed_no_signal(k == _tab)
		(tb[1] as Label).add_theme_color_override("font_color", Style.GOLD if k == _tab else Style.DIM)
		var n: = int(ffa_info.get("players", 0)) + int((ffa_info.get("gun", {}) as Dictionary).get("players", 0)) if k == "ffa" else (_live_count if k == "watch" else 0)
		(tb[2] as Control).visible = n > 0
		((tb[2] as Control).get_child(0) as Label).text = ("%d in" if k == "ffa" else "%d live") % n
	_online.text = "%d online" % online
	_show_queue()
	_show_party()
	_show_nearby()

	var why: = blocker()
	if not queued.is_empty():
		_go_title.text = "CANCEL QUEUE"
		var secs: = int(Time.get_ticks_msec() / 1000.0 - _queued_at)
		_go_line.text = "Searching %d:%02d   %dv%d • %s • %s" % [secs / 60, secs % 60, int(queued.get("size", 1)), int(queued.get("size", 1)), str(queued.get("style", "classic")).capitalize(), str(_kit_by(str(queued.get("ladder", ""))).get("n", "Custom"))]
		_go.add_theme_stylebox_override("normal", Style.box(Style.CRIMSON, Style.GOLD.darkened(0.2), 2, 4))
		_go.add_theme_stylebox_override("hover", Style.box(Style.CRIMSON.lightened(0.1), Style.GOLD, 2, 4))
	else:
		Style.go_button(_go)
		match "ffa" if _size == FFA else _opp:
			"ffa":
				_go_title.text = "JOIN GUN GAME" if _gun() else "JOIN FREE FOR ALL"
			"bots":
				_go_title.text = "START BOT PRACTICE"
			"nearby":
				_go_title.text = ("CHALLENGE " + _pick_player.to_upper()) if _pick_player != "" else "CHALLENGE A PLAYER"
			_:
				_go_title.text = "JOIN %s QUEUE" % _mode.to_upper()
		_go_line.text = _config_line()
	_go.disabled = why != "" and queued.is_empty()
	_go.tooltip_text = _go_line.text
	_go_title.text = "Cancel queue" if not queued.is_empty() else {"queue": "Find match", "bots": "Start practice", "challenge": "Challenge player", "ffa": "Join Gun Game" if _gun() else "Join free for all", "watch": "Select a match"}.get(_tab, "Continue")
	_go.tooltip_text = why
	_edit_btn.tooltip_text = "Save what you wear and carry now to this loadout" if _custom_index() >= 0 else "Preset kits can not be changed"
	if _status_text != "":
		_status.text = _status_text
		_status.add_theme_color_override("font_color", Style.ERROR if _status_err else Style.OK)
	else:
		_status.text = why
		_status.add_theme_color_override("font_color", Style.DIM)


func _queue_description() -> void :
	if _size == FFA:
		var info: Dictionary = ffa_info.get("gun", {}) if _gun() else ffa_info
		var what: = "Gun Game" if _gun() else "free for all"
		var mx: = int(info.get("max", 10))
		var pl: = int(info.get("players", 0)) if _style == "either" else int((info.get("styles", {}) as Dictionary).get(_style, 0))
		var bots: = int(info.get("bots", 0)) if _style == "either" else maxi(mx - pl, 0)
		_queue_info.text = ("Nobody is in a %s %s yet: you open it, with %d bots." % [_one_style().capitalize(), what, mx - 1]) if pl == 0 else "%d %s and %d bots are fighting now. You join at once, in a bot's place." % [pl, "player" if pl == 1 else "players", bots]
		if _gun():
			_queue_info.text += "\nUp to %d fighters, %d weapons: the first kill with the last one wins." % [mx, int(info.get("steps", 15))]
		else:
			_queue_info.text += "\nUp to %d fighters, first to %d kills. Change your kit for the next life with %s." % [mx, int(ffa_info.get("to", 20)), Binds.key_name("take")]
		return
	var n: = _waiting_for(_style, _mode, _size, _arena, "custom" if _custom_index() >= 0 else _kit)
	var what: = "%dv%d • %s • %s • %s" % [_size, _size, _style.capitalize(), str(_arena_by(_arena).get("n", "")), _kit_name() if _custom_index() < 0 else "custom loadouts"]
	if not queued.is_empty():
		var qn: = maxi(_waiting_for(str(queued.get("style", "classic")), str(queued.get("mode", "casual")), int(queued.get("size", 1)), str(queued.get("arena", "ring")), str(queued.get("ladder", ""))), 1)
		_queue_info.text = "Searching for a match: %d waiting for %s. You can walk away: you will be called." % [qn, str(_kit_by(str(queued.get("ladder", ""))).get("n", "custom loadouts"))]
	elif n > 0:
		_queue_info.text = "%d waiting for %s." % [n, what]
	else:
		_queue_info.text = "Nobody is waiting for %s yet: you would be first." % what


func _show_party() -> void :
	for c in _party_box.get_children():
		c.queue_free()
	var members: Array = party.get("members", [])
	if members.size() <= 1:
		_party_box.add_child(Style.label("PARTY", 24, Style.GOLD))
		_party_box.add_child(Style.label("Invite a friend below, or queue on your own.", 18, Style.DIM, true))
		return
	var leader: = str(party.get("leader", ""))
	var h: = HBoxContainer.new()
	h.add_child(Style.label("PARTY", 24, Style.GOLD))
	var sp: = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	var leave: = Style.button("Leave party", func(): command.emit("duel party leave"))
	Style.osrs(leave, 24, true)
	h.add_child(leave)
	_party_box.add_child(h)
	for nm in members:
		var row: = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		if str(nm) == leader:
			row.add_child(_icon("crown", 24))
		var name_label: = Style.label(str(nm), 16, Style.TEXT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.tooltip_text = str(nm) + (" (leader)" if str(nm) == leader else "")
		row.add_child(name_label)
		if leader == my_name and str(nm) != my_name:
			var who: = str(nm)
			var kick: = Style.button("Remove", func(): command.emit("duel party kick " + who.replace(" ", "_")))
			Style.osrs(kick, 24, true)
			row.add_child(kick)
		_party_box.add_child(row)


func _show_nearby() -> void :
	if not _sec_players.visible:
		return
	for c in _near_rows.get_children():
		c.queue_free()
	if _players.is_empty():
		_near_rows.add_child(Style.label("Nobody else is online right now.", 18, Style.DIM))
		return
	var members: Array = party.get("members", [])
	for p in _players:
		var who: = str(p[0])
		var row: = PanelContainer.new()
		var on: = who == _pick_player
		var rsb: = Style.box(Style.CARD_ON if on else Style.CARD, Style.GOLD if on else Style.EDGE.darkened(0.2), 2 if on else 1, 4)
		row.add_theme_stylebox_override("panel", rsb)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_pick_player = who
				_refresh())
		var h: = HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 16)
		row.add_child(h)
		var nl: = Style.label(who, 24, Style.GOLD if on else UiStyle.HEAD)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(nl)
		var dl: = Style.label("%d tiles away" % int(p[1]), 18, Style.DIM)
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(dl)
		var inv: = Style.button("Invite to party", func(): command.emit("duel party invite " + who.replace(" ", "_")))
		Style.osrs(inv, 24, true)
		inv.disabled = who in members or members.size() >= 3
		inv.tooltip_text = "Invite to your party (up to 3)"
		h.add_child(inv)
		_near_rows.add_child(row)


func _process(delta: float) -> void :
	if not visible:
		return
	if _pivot.get_child_count() > 0:
		_pivot.rotation.y += delta * 0.4
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		_refresh_left = 3.0
		command.emit("duel list")
		command.emit("watch list")
		if _opp == "nearby":
			command.emit("plist")
	if not queued.is_empty():
		var secs: = int(Time.get_ticks_msec() / 1000.0 - _queued_at)
		_go_line.text = "Searching %d:%02d   %dv%d • %s • %s" % [secs / 60, secs % 60, int(queued.get("size", 1)), int(queued.get("size", 1)), str(queued.get("style", "classic")).capitalize(), str(_kit_by(str(queued.get("ladder", ""))).get("n", "Custom"))]
	if _dress_left > 0.0:

		_dress_left -= delta
		if _dress_left <= 0.0 and _missing_wear():
			_dress()


func _missing_wear() -> bool:
	for it in _contents()[0]:
		var m: = _meta(int(it[0]))
		if m.has("m") and not Bundle.has(preload("res://asset_path.gd").of("res://assets/wear/%d.json" % int(it[0]))):
			return true
	return false



func opened() -> void :
	visible = true
	_layout()
	_busy = false
	_status_text = ""
	_refresh_left = 3.0
	command.emit("duel list")
	command.emit("watch list")
	command.emit("plist")
	_fill_picker()
	_show_kit()
	_refresh()


func _input(ev: InputEvent) -> void :
	if not visible or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	match (ev as InputEventKey).keycode:
		KEY_ESCAPE:
			close_asked.emit()
		KEY_UP:
			_step_arena(-1)
		KEY_DOWN:
			_step_arena(1)
		KEY_1, KEY_2, KEY_3:
			_set_team(int((ev as InputEventKey).keycode - KEY_0))
		KEY_4:
			_set_team(FFA)
		KEY_ENTER, KEY_KP_ENTER:
			act()
		_:
			return
	get_viewport().set_input_as_handled()




class PortalIcon extends Control:
	var kind: = ""
	var col: = Color(0.86, 0.71, 0.42)

	func _draw() -> void :
		var s: = minf(size.x, size.y)
		var o: = (size - Vector2(s, s)) * 0.5
		var u: = s / 32.0
		var dark: = Color(0.08, 0.075, 0.07)
		match kind:
			"skull":
				draw_circle(o + Vector2(16, 13) * u, 10.5 * u, col)
				draw_rect(Rect2(o + Vector2(10, 18) * u, Vector2(12, 9) * u), col)
				draw_circle(o + Vector2(12, 14) * u, 3.2 * u, dark)
				draw_circle(o + Vector2(20, 14) * u, 3.2 * u, dark)
				draw_colored_polygon(PackedVector2Array([o + Vector2(16, 17) * u, o + Vector2(14.5, 20.5) * u, o + Vector2(17.5, 20.5) * u]), dark)
				for x in [12.5, 16.0, 19.5]:
					draw_line(o + Vector2(x, 23) * u, o + Vector2(x, 27) * u, dark, 1.2 * u)
			"crown":
				draw_colored_polygon(PackedVector2Array([o + Vector2(4, 24) * u, o + Vector2(4, 10) * u, o + Vector2(10, 17) * u, o + Vector2(16, 7) * u, 
					o + Vector2(22, 17) * u, o + Vector2(28, 10) * u, o + Vector2(28, 24) * u]), col)
				draw_rect(Rect2(o + Vector2(4, 25) * u, Vector2(24, 3) * u), col)
			"swords", "duel":
				for flip in [-1.0, 1.0]:
					var a: = o + Vector2(16 - 11 * flip, 5) * u
					var b: = o + Vector2(16 + 9 * flip, 25) * u
					draw_line(a, b, col, 2.6 * u)
					var g: = o + Vector2(16 + 6 * flip, 22) * u
					draw_line(g + Vector2(-4 * flip, 4) * u, g + Vector2(4 * flip, -4) * u, col, 2.4 * u)
					draw_circle(o + Vector2(16 + 11 * flip, 28) * u, 2.0 * u, col)
			"people1", "people2", "people3":
				var n: = int(kind.right(1))
				for i in n:
					var x: = 16.0 + (i - (n - 1) * 0.5) * 9.0
					var big: = 1.0 if (n == 1 or i == (n - 1) / 2) else 0.82
					draw_circle(o + Vector2(x, 11) * u, 4.4 * u * big, col)
					draw_colored_polygon(PackedVector2Array([o + Vector2(x - 7 * big, 28) * u, o + Vector2(x - 6 * big, 19) * u, 
						o + Vector2(x + 6 * big, 19) * u, o + Vector2(x + 7 * big, 28) * u]), col)
			"helm":
				draw_circle(o + Vector2(16, 15) * u, 10 * u, col)
				draw_rect(Rect2(o + Vector2(6, 15) * u, Vector2(20, 12) * u), col)
				draw_rect(Rect2(o + Vector2(9, 14) * u, Vector2(14, 3) * u), dark)
				draw_rect(Rect2(o + Vector2(14.5, 14) * u, Vector2(3, 11) * u), dark)
			"globe":
				draw_arc(o + Vector2(16, 16) * u, 11 * u, 0, TAU, 32, col, 2.2 * u)
				draw_line(o + Vector2(5, 16) * u, o + Vector2(27, 16) * u, col, 1.8 * u)
				draw_arc(o + Vector2(16, 16) * u, 11 * u, - PI / 2, PI / 2, 16, col, 1.8 * u)
				draw_line(o + Vector2(16, 5) * u, o + Vector2(16, 27) * u, col, 1.8 * u)
			"robot":
				draw_rect(Rect2(o + Vector2(7, 10) * u, Vector2(18, 15) * u), col)
				draw_circle(o + Vector2(12.5, 17) * u, 2.4 * u, dark)
				draw_circle(o + Vector2(19.5, 17) * u, 2.4 * u, dark)
				draw_line(o + Vector2(16, 10) * u, o + Vector2(16, 5) * u, col, 2 * u)
				draw_circle(o + Vector2(16, 4.5) * u, 2 * u, col)
				draw_rect(Rect2(o + Vector2(4, 14) * u, Vector2(3, 7) * u), col)
				draw_rect(Rect2(o + Vector2(25, 14) * u, Vector2(3, 7) * u), col)
			"bars":
				for i in 3:
					draw_rect(Rect2(o + Vector2(6 + i * 8, 24 - i * 7) * u, Vector2(5, 4 + i * 7) * u), col)
			"hourglass":
				draw_rect(Rect2(o + Vector2(8, 4) * u, Vector2(16, 2.5) * u), col)
				draw_rect(Rect2(o + Vector2(8, 25.5) * u, Vector2(16, 2.5) * u), col)
				draw_colored_polygon(PackedVector2Array([o + Vector2(10, 7) * u, o + Vector2(22, 7) * u, o + Vector2(16, 16) * u]), col)
				draw_colored_polygon(PackedVector2Array([o + Vector2(16, 16) * u, o + Vector2(22, 25) * u, o + Vector2(10, 25) * u]), col)
			"keys":
				for i in 3:
					draw_rect(Rect2(o + Vector2(2.5 + i * 9.5, 10) * u, Vector2(8, 11) * u), col, false, 1.8 * u)
					draw_rect(Rect2(o + Vector2(5.5 + i * 9.5, 13.5) * u, Vector2(2, 4) * u), col)
			"either":
				draw_line(o + Vector2(5, 11) * u, o + Vector2(25, 11) * u, col, 2.4 * u)
				draw_colored_polygon(PackedVector2Array([o + Vector2(28, 11) * u, o + Vector2(22, 6.5) * u, o + Vector2(22, 15.5) * u]), col)
				draw_line(o + Vector2(27, 21) * u, o + Vector2(7, 21) * u, col, 2.4 * u)
				draw_colored_polygon(PackedVector2Array([o + Vector2(4, 21) * u, o + Vector2(10, 16.5) * u, o + Vector2(10, 25.5) * u]), col)
			"pencil":
				draw_line(o + Vector2(8, 24) * u, o + Vector2(24, 8) * u, col, 4 * u)
				draw_colored_polygon(PackedVector2Array([o + Vector2(5, 27) * u, o + Vector2(6.5, 21.5) * u, o + Vector2(10.5, 25.5) * u]), col)
			"arena":
				draw_arc(o + Vector2(16, 18) * u, 12 * u, 0, TAU, 40, col, 2.4 * u)
				draw_arc(o + Vector2(16, 18) * u, 7 * u, 0, TAU, 32, col, 1.4 * u)
				for x in [6.0, 26.0]:
					draw_rect(Rect2(o + Vector2(x - 1.5, 3) * u, Vector2(3, 10) * u), col)
					draw_colored_polygon(PackedVector2Array([o + Vector2(x, 3) * u, o + Vector2(x + 6 * (1 if x < 16 else -1), 5) * u, o + Vector2(x, 8) * u]), Color(0.62, 0.11, 0.12))

func _show_queue() -> void :
	_queue_description()
	_queue_info.tooltip_text = _queue_info.text
	if not queued.is_empty():
		_queue_info.text = "Searching for a match..."
	elif _tab == "ffa":
		_queue_info.text = "Gun Game" if _gun() else "Free for all"
	else:
		_queue_info.text = "%s  |  %dv%d" % [_arena_by(_arena).get("n", "Choose an arena"), _size, _size]

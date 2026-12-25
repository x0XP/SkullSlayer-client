extends Control





signal command(line: String)

const Style: = preload("res://arena_style.gd")
const Hud: = preload("res://client_hud.gd")
const Binds: = preload("res://binds.gd")
const GOLD: = Color(0.95, 0.8, 0.42)
const BOX_W: = 260.0
const GAP: = 6.0

var ladder_name: Callable
var in_match: Callable
var ffa_active: Callable
var my_name: = ""
var _queued: = {}
var _since: = 0.0
var _party: = {}
var _box: PanelContainer
var _col: VBoxContainer
var _clock: Label
var _members: = 0
var _shown_key: = ""


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", Style.box(Color(0.08, 0.075, 0.07, 0.82), Style.EDGE, 1, 4))
	_box.custom_minimum_size = Vector2(BOX_W, 0)
	_box.visible = false
	add_child(_box)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 3)
	_box.add_child(_col)
	get_viewport().size_changed.connect( func(): place(preload("res://tabs.gd").game_view(get_viewport().get_visible_rect().size)))



func on_duel(m: Dictionary) -> void :
	match str(m.get("state", "")):
		"queued":
			if _queued.is_empty():
				_since = Time.get_ticks_msec() / 1000.0
			_queued = m
		"idle", "found":
			_queued = {}
		"party":
			_party = m
		"list":
			_party = m.get("party", {})
			var q: Dictionary = m.get("queued", {})
			if _queued.is_empty() and not q.is_empty():
				_since = Time.get_ticks_msec() / 1000.0
			_queued = q
	_refresh()



func reset() -> void :
	_queued = {}
	_party = {}
	_refresh()


func _in_party() -> bool:
	return (_party.get("members", []) as Array).size() > 1


func _wanted() -> bool:
	if (in_match.is_valid() and bool(in_match.call())) or (ffa_active.is_valid() and bool(ffa_active.call())):
		return false
	return not _queued.is_empty() or _in_party()


func _key() -> String:
	return "%s|%s|%s" % [str(_queued), str(_party), my_name]


func _refresh() -> void :
	if _box == null:
		return
	_box.visible = _wanted()
	if not _box.visible:
		return
	var key: = _key()
	if key != _shown_key:
		_shown_key = key
		_build()
	_update_clock()
	place(preload("res://tabs.gd").game_view(get_viewport().get_visible_rect().size))


func _build() -> void :
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	_clock = null
	var queued: = not _queued.is_empty()
	var head: = Style.hud_label("IN QUEUE" if queued else "PARTY", 16, GOLD)
	_col.add_child(head)
	if queued:
		_clock = Style.hud_label("", 15, Style.TEXT)
		_col.add_child(_clock)
		var size: = int(_queued.get("size", 1))
		var parts: Array = ["%dv%d" % [size, size], str(_queued.get("mode", "casual")).capitalize()]
		var style: = str(_queued.get("style", ""))
		if style != "":
			parts.append(style.capitalize())
		parts.append(str(ladder_name.call(str(_queued.get("ladder", "")))) if ladder_name.is_valid() else str(_queued.get("ladder", "")))
		var what: = Style.hud_label(" • ".join(parts), 13, Style.DIM, true)
		what.custom_minimum_size = Vector2(BOX_W - 16.0, 0)
		_col.add_child(what)
		_col.add_child(Style.hud_label("%d waiting for this match" % int(_queued.get("waiting", 1)), 13, Style.DIM))
	var members: Array = _party.get("members", [])
	if members.size() > 1:
		if queued:
			var sep: = ColorRect.new()
			sep.color = Style.EDGE
			sep.custom_minimum_size = Vector2(0, 1)
			_col.add_child(sep)
			_col.add_child(Style.hud_label("PARTY", 14, GOLD))
		var leader: = str(_party.get("leader", ""))
		for nm in members:
			var mine: = str(nm).to_lower() == my_name.to_lower()
			_col.add_child(Style.hud_label("%s%s" % [str(nm), "  (leader)" if str(nm) == leader else ""], 14, GOLD if mine else Style.TEXT))
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	if queued:
		var q: = Style.button("Leave queue", func(): command.emit("duel leave"))
		q.add_theme_font_size_override("font_size", 14)
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(q)
	if members.size() > 1:
		var p: = Style.button("Leave party", func(): command.emit("duel party leave"))
		p.add_theme_font_size_override("font_size", 14)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
	_col.add_child(row)
	_col.add_child(Style.hud_label("%s frees the mouse for the buttons" % Binds.key_name("mouse"), 11, Style.DIM))


func _update_clock() -> void :
	if _clock == null:
		return
	var secs: = int(maxf(0.0, Time.get_ticks_msec() / 1000.0 - _since))
	_clock.text = "Searching   %d:%02d" % [secs / 60, secs % 60]


func _process(_delta: float) -> void :
	var want: = _wanted()
	if want != _box.visible:
		_refresh()
	elif want:
		_update_clock()




func home(vp: Vector2) -> Vector2:
	var spell: Vector2 = (preload("res://ui_layout.gd").placed.get("spell", Rect2(Hud.SPELL_HOME, Hud.SPELL_SIZE)) as Rect2).position
	return spell + Vector2(0, Hud.SPELL_SIZE.y + GAP)


func box_size() -> Vector2:
	return Vector2(BOX_W, maxf(_box.size.y, 80.0)) * _box.scale.x


func place(vp: Vector2) -> void :
	_box.reset_size()
	var k: float = preload("res://ui_scale.gd").whole_screen()
	_box.scale = Vector2(k, k)
	_box.position = preload("res://ui_layout.gd").pos("queue", home(vp), _box.size * k, vp)


func showing() -> bool:
	return _box != null and _box.visible

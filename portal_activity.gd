extends Control




signal command(line: String)

const Style: = preload("res://arena_style.gd")
const REACH: = 14.0
const ASK_EVERY: = 3.0
const MAX_NAMES: = 3

var near: = false
var panel_open: Callable
var _box: PanelContainer
var _col: VBoxContainer
var _last: = {}
var _ask_in: = 0.0
var _was_near: = false


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", Style.box(Color(0.08, 0.075, 0.07, 0.82), Style.EDGE, 1, 4))
	_box.visible = false
	add_child(_box)
	_col = VBoxContainer.new()
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_theme_constant_override("separation", 2)
	_box.add_child(_col)
	get_viewport().size_changed.connect(_place)


func _process(delta: float) -> void :
	var on: = near and not (panel_open.is_valid() and bool(panel_open.call()))
	if on != _box.visible:
		_box.visible = on
		if on:
			_build()
	if near and not _was_near:
		_ask_in = 0.0
	_was_near = near
	if not near:
		return
	_ask_in -= delta
	if _ask_in <= 0.0:
		_ask_in = ASK_EVERY
		command.emit("duel activity")



func on_duel(m: Dictionary) -> void :
	if str(m.get("state", "")) != "activity":
		return
	_last = m
	if _box.visible:
		_build()


func _names(list: Array) -> String:
	var shown: Array = list.slice(0, MAX_NAMES)
	var s: = ", ".join(shown)
	if list.size() > MAX_NAMES:
		s += " +%d more" % (list.size() - MAX_NAMES)
	return s


func _build() -> void :
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	_col.add_child(Style.hud_label("PVP ARENA: FIGHTING NOW", 15, Style.GOLD))
	var duels: Dictionary = _last.get("duels", {})
	var any: = false
	for n in [1, 2, 3]:
		var rows: Array = duels.get(str(n), [])
		if rows.is_empty():
			continue
		any = true
		var names: Array = rows.map( func(r): return " vs ".join(r))
		_col.add_child(Style.hud_label("%dv%d: %s" % [n, n, _names(names)], 14, Style.TEXT))
	var ffa: Array = _last.get("ffa", [])
	if not ffa.is_empty():
		any = true
		_col.add_child(Style.hud_label("Free for all (%d): %s" % [ffa.size(), _names(ffa)], 14, Style.TEXT))
	if not any:
		_col.add_child(Style.hud_label("Nobody is fighting right now", 14, Style.DIM))
	_place()


func _place() -> void :
	if _box == null:
		return
	_box.reset_size()
	var vp: = get_viewport().get_visible_rect().size
	var k: float = preload("res://ui_scale.gd").whole_screen()
	_box.scale = Vector2(k, k)
	_box.position = Vector2((vp.x - _box.size.x * k) * 0.5, 80.0 * k)

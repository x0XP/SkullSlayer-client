extends Control






signal command(line: String)

const Style: = preload("res://arena_style.gd")
const Binds: = preload("res://binds.gd")

var main: Node3D
var on: = false
var _info: = {}
var _t0: = -1.0
var _hidden: = false
var _box: PanelContainer
var _who: Label
var _keys: Label
var _note: Label
var _note_left: = 0.0
var _count: Label


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", Style.box(Color(0.08, 0.075, 0.07, 0.85), Style.EDGE, 1, 4))
	_box.visible = false
	add_child(_box)
	var col: = VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	_box.add_child(col)
	_who = Style.hud_label("", 20, Style.TEXT)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_who)
	_keys = Style.hud_label(Binds.watch_help(), 14, Style.DIM)
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_keys)
	_note = _float(20, Color(1.0, 0.92, 0.7))
	_count = _float(16, Style.GOLD)
	get_viewport().size_changed.connect(_place)
	_place()


func _float(px: int, col: Color) -> Label:
	var l: = Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preload("res://ui_font.gd").hud(l, 16 if px <= 17 else 24, col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	add_child(l)
	return l



func on_watch(m: Dictionary) -> void :
	match str(m.get("state", "")):
		"on":
			var was: = str(_info.get("name", ""))
			_info = m
			var s: = int(m.get("s", -1))
			_t0 = Time.get_ticks_msec() / 1000.0 - s if s >= 0 and not bool(m.get("over", false)) else -1.0
			if not on:
				_start()
			if main.boss_ui != null and str(m.get("kind", "")) != "archive":
				main.boss_ui.on_boss({"name": str(m.get("bname", "")), "k": int(m.get("bk", -1))} if str(m.get("kind", "")) == "boss" else {"k": -1})
			if was != str(m.get("name", "")):
				main.player.spectate = null
				main.npcs.clear_corpses()
			_tell(str(m.get("msg", "")))
		"off":
			if on:
				_stop()
			_tell(str(m.get("msg", "")))
		"count":
			var n: = int(m.get("n", 0))
			_count.text = "%d watching" % n
			_count.visible = n > 0


func _start() -> void :
	on = true
	main.player.watching = true
	if main.player.character != null:
		main.player.character.visible = false
	_keys.text = Binds.watch_help()
	_box.visible = not _hidden
	_place()


func _stop() -> void :
	on = false
	_info = {}
	_t0 = -1.0
	main.player.watching = false
	main.npcs.clear_corpses()
	main.send_timer = -0.25
	main.player.spectate = null
	if main.player.character != null:
		main.player.character.visible = true
	if main.boss_ui != null:
		main.boss_ui.on_boss({"k": -1})
	_box.visible = false
	if _hidden:
		_toggle_hidden()


func _tell(msg: String) -> void :
	_note.text = msg
	_note.visible = msg != ""
	_note_left = 4.0



func key(ev: InputEvent) -> bool:
	if not on or not ev.is_pressed() or ev.is_echo():
		return false
	if ev is InputEventKey and ev.keycode == KEY_ESCAPE:
		command.emit("watch stop")
	elif Binds.is_event(ev, "spec_prev"):
		command.emit("watch prev")
	elif Binds.is_event(ev, "spec_next"):
		command.emit("watch next")
	elif Binds.is_event(ev, "spec_hide"):
		_toggle_hidden()
	else:
		return false
	return true



func _toggle_hidden() -> void :
	var hud: = get_parent()
	_hidden = not _hidden
	for c in hud.get_children():
		if c == self or not (c is CanvasItem):
			continue
		if _hidden:
			c.set_meta("spectate_was", (c as CanvasItem).visible)
			(c as CanvasItem).visible = false
		elif c.has_meta("spectate_was"):
			(c as CanvasItem).visible = bool(c.get_meta("spectate_was"))
			c.remove_meta("spectate_was")
	_box.visible = on and not _hidden


func _process(delta: float) -> void :
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0:
			_note.visible = false
	if not on:
		return
	var who: = str(_info.get("name", ""))
	if main.player.spectate == null or not is_instance_valid(main.player.spectate):
		main.player.spectate = main.npcs.node_of_player(who.to_lower())
	var what: = ""
	if str(_info.get("kind", "")) == "archive":
		what = "%s  -  %s" % [who, str(_info.get("bname", ""))]
	elif str(_info.get("kind", "")) == "duel":
		var mates: Array = _info.get("mates", [])
		var side: = who if mates.is_empty() else "%s & %s" % [who, " & ".join(mates)]
		what = "%s  vs  %s      %s" % [side, str(_info.get("vs", "")), str(_info.get("score", ""))]
	else:
		var clock: = ""
		if _t0 >= 0.0:
			var secs: = int(Time.get_ticks_msec() / 1000.0 - _t0)
			clock = "      %d:%02d" % [secs / 60, secs % 60]
		elif int(_info.get("s", -1)) < 0:
			clock = "      countdown"
		what = "%s  vs  %s   (%s)%s" % [who, str(_info.get("bname", "")), str(_info.get("mode", "")).capitalize(), clock]
	_who.text = "WATCHING   " + what
	_place()


func _place() -> void :
	var vp: = get_viewport().get_visible_rect().size
	if _box != null:
		_box.reset_size()
		var k: float = preload("res://ui_scale.gd").whole_screen()
		_box.scale = Vector2(k, k)
		_box.position = Vector2((vp.x - _box.size.x * k) * 0.5, vp.y * 0.82 - _box.size.y * k)
	if _note != null:
		_note.position = Vector2(0, vp.y * 0.72)
		_note.size = Vector2(vp.x, 30)
	if _count != null:
		_count.position = Vector2(0, 70)
		_count.size = Vector2(vp.x, 24)

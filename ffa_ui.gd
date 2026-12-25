extends Control













signal command(line: String)
signal mouse_wanted(on: bool)

const Style: = preload("res://arena_style.gd")
const UiFont: = preload("res://ui_font.gd")
const Orbs: = preload("res://orbs.gd")
const US: = preload("res://ui_scale.gd")
const Layout: = preload("res://ui_layout.gd")
const Hud: = preload("res://client_hud.gd")
const Binds: = preload("res://binds.gd")
const BOARD_W: = 260.0
const BOARD_GAP: = 6.0
const GOLD: = Color(0.95, 0.8, 0.42)
const FEED_W: = 300.0
const TOP: = 5
const FEED: = 4
const FEED_SECONDS: = 6.0
const RESPAWN: = 3.0

var my_name: = ""
var items_ui: Node
var kits: Callable
var _in: = false
var _to: = 20
var _secs: = 0.0
var _rows: Array = []
var _kit: = ""
var _next: = ""
var _s: = 1.0
var _board: PanelContainer
var _head: Label
var _clock: Label
var _grid: GridContainer
var _feed: VBoxContainer
var _feed_left: Array = []
var _next_line: Label
var _bar: PanelContainer
var _bar_row: HBoxContainer
var _bar_auto: = 0.0
var notify: Control
var _leave_armed: = 0.0
var _unstuck: Button
var _unstuck_fill: ColorRect
var _unstuck_left: = 0.0
var _unstuck_total: = 1.0
var _buff: PanelContainer
var _buff_label: Label
var _buff_fill: ColorRect
var _buff_left: = 0.0
var _buff_total: = 1.0
var _buff_mult: = 3
var _toast: Label
var _toast_left: = 0.0
var _gun: = false
var _weapons: Array = []
var _weapon_ids: Array = []
var _gun_line: HBoxContainer
var _gun_icon: TextureRect
var _gun_name: Label
var _gun_open: Label
var _gun_next: TextureRect
var _gun_close: Label
var _step: = 0


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_board = PanelContainer.new()
	_board.add_theme_stylebox_override("panel", Style.box(Color(0.08, 0.075, 0.07, 0.82), Style.EDGE, 1, 4))
	_board.custom_minimum_size = Vector2(BOARD_W, 0)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_board.add_child(v)
	_head = Style.hud_label("FREE FOR ALL", 16, GOLD)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_head)
	_clock = Style.hud_label("", 16, Style.TEXT)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_clock)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 1)
	v.add_child(_grid)
	_feed = VBoxContainer.new()
	_feed.custom_minimum_size = Vector2(FEED_W, 0)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed)
	_unstuck = Style.button("", func(): unstuck())
	_unstuck.custom_minimum_size = Vector2(BOARD_W, 30)
	UiFont.hud(_unstuck, 16, Style.TEXT)
	add_child(_unstuck)
	_unstuck_fill = ColorRect.new()
	_unstuck_fill.color = Color(0.95, 0.65, 0.2, 0.9)
	_unstuck_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unstuck_fill.size = Vector2(0, 3)
	_unstuck.add_child(_unstuck_fill)
	_buff = PanelContainer.new()
	_buff.add_theme_stylebox_override("panel", Style.box(Color(0.3, 0.06, 0.05, 0.88), Color(1.0, 0.45, 0.25), 2, 4))
	_buff.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff.visible = false
	add_child(_buff)
	var bf: = VBoxContainer.new()
	bf.add_theme_constant_override("separation", 4)
	_buff.add_child(bf)
	_buff_label = Style.hud_label("", 24, Color(1.0, 0.9, 0.75))
	_buff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buff_label.custom_minimum_size = Vector2(190, 0)
	bf.add_child(_buff_label)
	_buff_fill = ColorRect.new()
	_buff_fill.color = Color(1.0, 0.6, 0.2)
	_buff_fill.custom_minimum_size = Vector2(190, 6)
	_buff_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bf.add_child(_buff_fill)
	_toast = _text(26, GOLD)
	_next_line = _text(18, Color(1.0, 0.92, 0.7))
	_gun_line = HBoxContainer.new()
	_gun_line.alignment = BoxContainer.ALIGNMENT_CENTER
	_gun_line.add_theme_constant_override("separation", 6)
	_gun_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gun_line.visible = false
	add_child(_gun_line)
	_gun_icon = _item_icon()
	_gun_name = Style.hud_label("", 24, Color(1.0, 0.92, 0.7))
	_gun_open = Style.hud_label("(", 24, Color(1.0, 0.92, 0.7))
	_gun_next = _item_icon()
	_gun_close = Style.hud_label(")", 24, Color(1.0, 0.92, 0.7))
	for c: Control in [_gun_icon, _gun_name, _gun_open, _gun_next, _gun_close]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_gun_line.add_child(c)
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.GOLD.darkened(0.3), 2, 4))
	_bar.visible = false
	add_child(_bar)
	var bv: = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 8)
	_bar.add_child(bv)
	var bt: = Style.hud_label("KIT FOR YOUR NEXT LIFE", 16, GOLD)
	bt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(bt)
	_bar_row = HBoxContainer.new()
	_bar_row.add_theme_constant_override("separation", 10)
	bv.add_child(_bar_row)
	_set_unstuck_text()
	get_viewport().size_changed.connect(_layout)
	_layout()



func _item_icon() -> TextureRect:
	var t: = TextureRect.new()
	t.custom_minimum_size = Vector2(36, 32)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _text(size: int, col: Color) -> Label:
	var l: = Label.new()
	l.set_meta("px", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	add_child(l)
	return l


func _layout() -> void :
	var vp: = get_viewport().get_visible_rect().size
	_s = clampf(preload("res://ui_scale.gd").screen(941.0), 0.6, 1.6)
	var s: = _s
	for l in [_next_line, _toast]:
		(l as Label).add_theme_font_size_override("font_size", int(float(l.get_meta("px")) * s))
		(l as Label).size = Vector2(vp.x, float(l.get_meta("px")) * s * 1.5)
	place(preload("res://tabs.gd").game_view(vp))
	_next_line.position = Vector2(0, vp.y * 0.78)
	_gun_line.position = Vector2(0, vp.y * 0.78)
	_gun_line.size = Vector2(vp.x, 32)
	_buff.scale = Vector2(s, s)
	_buff.reset_size()
	_buff.position = Vector2((vp.x - _buff.size.x * s) * 0.5, vp.y * 0.7)
	_toast.position = Vector2(0, vp.y * 0.3)
	_bar.scale = Vector2(s, s)
	_bar.reset_size()
	_bar.position = Vector2((vp.x - _bar.size.x * s) * 0.5, vp.y * 0.62)




func place(vp: Vector2) -> void :
	var u: = 1.0
	_board.scale = Vector2(u, u)
	_board.reset_size()
	var at: Vector2 = preload("res://ui_layout.gd").pos("ffa", home(vp), _board.size * u, vp)
	_board.position = at
	_unstuck.position = at + Vector2(0, (_board.size.y + 4.0) * u)
	_unstuck_fill.position = Vector2(0, _unstuck.size.y - 3.0)
	var block: Vector2 = Orbs.BLOCK * US.s
	var map: Vector2 = (Layout.placed.get("orbs", Rect2(Orbs.home(vp), block)) as Rect2).position
	_feed.reset_size()
	var right: = minf(map.x + block.x, vp.x - preload("res://loot_tracker_ui.gd").STRIP_W - 8.0)
	_feed.position = Vector2(maxf(right - FEED_W, 0.0), map.y + block.y + 4.0)



func home(vp: Vector2) -> Vector2:
	var spell: Vector2 = (Layout.placed.get("spell", Rect2(Hud.SPELL_HOME, Hud.SPELL_SIZE)) as Rect2).position
	return spell + Vector2(0, Hud.SPELL_SIZE.y + BOARD_GAP)


func board_size() -> Vector2:
	return Vector2(BOARD_W, maxf(_board.size.y, 110.0))



func active() -> bool:
	return _in


func _kit_name(key: String) -> String:
	if key == "custom":
		return "Custom loadout"
	if kits.is_valid():
		for k in kits.call():
			if str(k.get("k", "")) == key:
				return str(k.get("n", key))
	return key



func on_ffa(m: Dictionary) -> void :
	match str(m.get("state", "")):
		"in":
			_in = true
			visible = true
			_to = int(m.get("to", 20))
			_secs = float(m.get("secs", 0))
			_kit = str(m.get("kit", ""))
			_next = ""
			_gun = bool(m.get("gun", false))
			_weapons = m.get("weapons", [])
			_weapon_ids = m.get("ids", [])
			_step = int(m.get("step", 0))
			_head.text = "GUN GAME" if _gun else "FREE FOR ALL"
			notify.banner_clear()
			_show_next()
		"board":
			_to = int(m.get("to", _to))
			_secs = float(m.get("secs", _secs))
			_rows = m.get("rows", [])
			_show_board()
		"kill":
			var by: = str(m.get("by", ""))
			var who: = str(m.get("who", ""))
			_add_feed(("%s  knocked out  %s" % [by, who]) if by != "" else ("%s  is down" % who), _is_me(by), _is_me(who))
			if _is_me(who) and not _gun:
				_open_bar(RESPAWN)
		"up":
			_step = int(m.get("step", _step))
			_show_next()
		"final":
			var on: = str(m.get("who", ""))
			var wpn: = str(m.get("weapon", ""))
			_say(("You have the %s: one more kill wins" % wpn) if _is_me(on) else ("%s has the %s" % [on, wpn]))
		"next":
			if str(m.get("now", "")) != "":
				_kit = str(m.get("now", ""))
			_next = str(m.get("kit", ""))
			_show_next()
		"over":
			var winner: = str(m.get("winner", ""))
			var big: = "You win!" if _is_me(winner) else "%s wins" % winner
			var small: = "You placed %s of %d   •   %d kills, %d deaths   •   next race in %d s" % [_ordinal(int(m.get("rank", 0))), int(m.get("of", 0)), 
				int(m.get("kills", 0)), int(m.get("deaths", 0)), int(m.get("secs", 10))]
			if bool(m.get("gun", false)):
				small = "You placed %s of %d   •   weapon %d of %d   •   %d kills   •   next race in %d s" % [_ordinal(int(m.get("rank", 0))), int(m.get("of", 0)), 
					int(m.get("step", 0)) + 1, _weapons.size(), int(m.get("kills", 0)), int(m.get("secs", 10))]
			notify.banner(big, small, float(m.get("secs", 10)), GOLD)
		"got":
			_say({"spec": "Special attack restored", "food": "Supplies restocked"}.get(str(m.get("kind", "")), ""))
		"buff":
			_buff_left = float(m.get("secs", 0))
			_buff_total = maxf(_buff_left, 0.1)
			_buff_mult = int(round(float(m.get("mult", _buff_mult))))
			if _buff_left > 0.0:
				_say("RAGE   x%d damage for %d s" % [_buff_mult, int(round(_buff_left))])
			_set_buff()
		"unstuck":
			_unstuck_left = float(m.get("left", 0))
			if bool(m.get("ok", false)):
				_unstuck_total = maxf(float(m.get("cd", _unstuck_left)), 0.1)
			elif _unstuck_left > 0.0:
				_unstuck_total = maxf(_unstuck_total, _unstuck_left)
			else:
				_say("No free ground nearby")
			_set_unstuck_text()
		"out":
			reset()



func reset() -> void :
	_in = false
	visible = false
	_rows = []
	for c in _feed.get_children():
		c.queue_free()
	_feed_left.clear()
	_close_bar()
	notify.banner_clear()
	_next_line.visible = false
	_gun_line.visible = false
	_gun = false
	_head.text = "FREE FOR ALL"
	_unstuck_left = 0.0
	_buff_left = 0.0
	_toast_left = 0.0
	_toast.visible = false
	_buff.visible = false
	_set_unstuck_text()



func unstuck() -> void :
	if _in and _unstuck_left <= 0.0:
		command.emit("duel ffa unstuck")


func _set_unstuck_text() -> void :
	var ready: = _unstuck_left <= 0.0
	_unstuck.disabled = not ready
	_unstuck.text = ("Unstuck   [%s]" % Binds.key_name("unstuck")) if ready else ("Unstuck   %d s" % int(ceil(_unstuck_left)))
	_unstuck_fill.size.x = 0.0 if ready else _unstuck.size.x * clampf(_unstuck_left / _unstuck_total, 0.0, 1.0)


func _set_buff() -> void :
	_buff.visible = _in and _buff_left > 0.0
	_buff_label.text = "x%d DAMAGE   %d s" % [_buff_mult, int(ceil(_buff_left))]
	_buff_fill.custom_minimum_size.x = 190.0 * clampf(_buff_left / _buff_total, 0.0, 1.0)
	_buff_fill.size.x = _buff_fill.custom_minimum_size.x



func _say(text: String) -> void :
	if text == "":
		return
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_left = 1.8


func _is_me(name: String) -> bool:
	return name != "" and name.to_lower() == my_name.to_lower()


func _ordinal(n: int) -> String:
	var suf: = "th"
	if n % 100 < 11 or n % 100 > 13:
		suf = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return "%d%s" % [n, suf]


func _show_board() -> void :
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_set_clock()
	var mine: = -1
	for i in _rows.size():
		if _is_me(str(_rows[i].get("n", ""))):
			mine = i
	_grid.add_child(Control.new())
	_grid.add_child(Control.new())
	_grid.add_child(_num("W" if _gun else "K", Style.TEXT))
	_grid.add_child(_num("K" if _gun else "D", Style.TEXT))
	for i in _rows.size():
		if i >= TOP and i != mine:
			continue
		var r: Dictionary = _rows[i]
		var me: = i == mine
		var col: = GOLD if me else (Style.DIM if bool(r.get("bot", false)) else Style.TEXT)
		var name: = Style.hud_label(str(r.get("n", "")) + (" (bot)" if bool(r.get("bot", false)) else ""), 16, col)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.clip_text = true
		_grid.add_child(Style.hud_label("%d." % (i + 1), 16, col))
		_grid.add_child(name)
		if _gun:
			_grid.add_child(_num("%d" % (int(r.get("s", 0)) + 1), col))
			_grid.add_child(_num("%d" % int(r.get("k", 0)), Style.DIM))
		else:
			_grid.add_child(_num("%d" % int(r.get("k", 0)), col))
			_grid.add_child(_num("%d" % int(r.get("d", 0)), Style.DIM))
	_layout()



func _num(text: String, col: Color) -> Label:
	var l: = Style.hud_label(text, 16, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _set_clock() -> void :
	var t: = int(maxf(_secs, 0.0))
	if _gun:
		_clock.text = "%d weapons   •   %d:%02d" % [_to, t / 60, t % 60]
	else:
		_clock.text = "First to %d kills   •   %d:%02d" % [_to, t / 60, t % 60]


func _add_feed(text: String, mine: bool, me_down: bool) -> void :
	var l: = Style.hud_label(text, 16, GOLD if mine else (Style.ERROR if me_down else Style.TEXT), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_feed.add_child(l)
	_feed_left.append(FEED_SECONDS)
	while _feed.get_child_count() > FEED:
		var old: = _feed.get_child(0)
		_feed.remove_child(old)
		old.queue_free()
		_feed_left.pop_front()


func _show_next() -> void :
	_next_line.visible = _in and not _gun
	_gun_line.visible = _in and _gun
	if _gun:
		_gun_name.text = str(_weapons[_step]) if _step < _weapons.size() else ""
		_gun_icon.texture = _weapon_icon(_step)
		_gun_next.texture = _weapon_icon(_step + 1)
		var more: = _step + 1 < _weapons.size()
		_gun_open.visible = more
		_gun_next.visible = more
		_gun_close.visible = more
		return
	if _next != "":
		_next_line.text = "Next life: %s        %s  change kit" % [_kit_name(_next), Binds.key_name("take")]
	else:
		_next_line.text = "%s        %s  change kit        %s  unstuck        %s %s  leave" % [_kit_name(_kit), Binds.key_name("take"), 
			Binds.key_name("unstuck"), Binds.key_name("home"), Binds.key_name("home")]


func _weapon_icon(step: int) -> Texture2D:
	if items_ui == null or step < 0 or step >= _weapon_ids.size():
		return null
	return items_ui.icon_for(int(_weapon_ids[step]), 1)





func toggle_bar() -> void :
	if not _in:
		return
	if _bar.visible:
		_close_bar()
	else:
		_open_bar(0.0)


func bar_open() -> bool:
	return _bar.visible


func _open_bar(auto_secs: float) -> void :
	if _bar.visible or _gun:
		return
	for c in _bar_row.get_children():
		c.queue_free()
	var list: Array = kits.call() if kits.is_valid() else []
	for k in list:
		var key: = str(k.get("k", ""))
		var b: = Style.button(str(k.get("n", key)), func(): _pick(key), true)
		UiFont.hud(b, 16, Style.TEXT)
		b.custom_minimum_size = Vector2(150, 52)
		b.set_pressed_no_signal(key == (_next if _next != "" else _kit))
		_bar_row.add_child(b)
	var leave: = Style.button("Leave", func(): leave())
	UiFont.hud(leave, 16, Style.TEXT)
	leave.custom_minimum_size = Vector2(110, 52)
	_bar_row.add_child(leave)
	_bar.visible = true
	_bar_auto = auto_secs
	mouse_wanted.emit(true)
	_layout()


func _close_bar() -> void :
	if not _bar.visible:
		return
	_bar.visible = false
	_bar_auto = 0.0
	mouse_wanted.emit(false)


func _pick(key: String) -> void :
	command.emit("duel ffa kit " + key)
	_close_bar()


func leave() -> void :
	_close_bar()
	command.emit("duel ffa leave")



func leave_key() -> void :
	if not _in:
		return
	if _leave_armed > 0.0:
		leave()
		return
	_leave_armed = 2.0
	_add_feed("Press %s again to leave the free for all" % Binds.key_name("home"), false, false)


func _process(delta: float) -> void :
	if not _in:
		return
	_secs = maxf(0.0, _secs - delta)
	if _clock != null:
		_set_clock()
	_leave_armed = maxf(0.0, _leave_armed - delta)
	if _unstuck_left > 0.0:
		_unstuck_left = maxf(0.0, _unstuck_left - delta)
		_set_unstuck_text()
	if _buff_left > 0.0:
		_buff_left = maxf(0.0, _buff_left - delta)
		_set_buff()
	if _toast.visible:
		_toast_left -= delta
		_toast.modulate.a = clampf(_toast_left / 0.5, 0.0, 1.0)
		if _toast_left <= 0.0:
			_toast.visible = false
	for i in range(_feed_left.size() - 1, -1, -1):
		_feed_left[i] -= delta
		if _feed_left[i] <= 0.0:
			var c: = _feed.get_child(i)
			_feed.remove_child(c)
			c.queue_free()
			_feed_left.remove_at(i)
	if _bar_auto > 0.0:
		_bar_auto -= delta
		if _bar_auto <= 0.0:
			_close_bar()

extends ColorRect








const Mods: = preload("res://mods.gd")
const Win: = preload("res://osrs_window.gd")
const BankStyle: = preload("res://bank_style.gd")
const UiFont: = preload("res://ui_font.gd")
const Skills: = preload("res://skills_ui.gd")
const XS: = preload("res://xp_session.gd")
const MOD: = "mod_xp_tracker"
const W: = 242.0
const BACK: = Color("282828")
const DARK: = Color("1e1e1e")
const LINE: = Color("3c3c3c")
const KEY: = Color("a5a5a5")
const DIM: = Color("7c7c7c")
const WHITE: = Color(1, 1, 1)
const BAR_BACK: = Color8(61, 56, 49)
const BOX_W: = W - 16 - 8
const BOX_H: = 66.0
const COMPACT_H: = 24.0
const LABELS: = ["TTL", "XP Gained", "XP/hr", "XP Left", "Actions", "Actions/hr", "Actions Done"]
const BAR_LABELS: = ["Percentage", "Time to level", "Hours to level"]

const COLOURS: = [Color8(155, 32, 7), Color8(98, 119, 190), Color8(4, 149, 90), Color8(131, 126, 126), Color8(109, 144, 23), Color8(159, 147, 35), 
	Color8(50, 80, 193), Color8(112, 35, 134), Color8(52, 140, 37), Color8(3, 141, 125), Color8(106, 132, 164), Color8(189, 120, 25), Color8(151, 110, 77), 
	Color8(108, 107, 82), Color8(93, 143, 167), Color8(7, 133, 9), Color8(58, 60, 137), Color8(108, 52, 87), Color8(100, 100, 100), Color8(101, 152, 63), 
	Color8(170, 141, 26), Color8(92, 89, 65), Color8(130, 116, 95), Color8(11, 165, 157)]

var main
var icon: = Callable()
var _overall: Control
var _empty: Label
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _boxes: = {}
var _drawn: = -1
var _timer: Timer
var _last_tick: = 0
var _seconds: = 0
var _tex: = {}


func _ready() -> void :
	color = BACK
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_label("XP Tracker", Rect2(10, 6, W - 20, 20), WHITE, "b12"))
	var line: = ColorRect.new()
	line.color = LINE
	line.position = Vector2(8, 30)
	line.size = Vector2(W - 16, 1)
	add_child(line)
	_overall = Overall.new()
	_overall.ui = self
	_overall.position = Vector2(8, 38)
	_overall.size = Vector2(W - 16, 48)
	_overall.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			_menu([["Reset All", "", func(): XS.reset_all()], ["Reset All/hr", "", func(): XS.reset_all_hour()], 
				["Pause All", "", func(): XS.pause_all(true)], ["Unpause All", "", func(): XS.pause_all(false)]]))
	add_child(_overall)
	_empty = _label("You have not gained experience yet.", Rect2(8, 44, W - 16, 36), DIM, "p12")
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.clip_text = false
	add_child(_empty)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar: = _scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 6
	bar.add_theme_stylebox_override("scroll", BankStyle.box(DARK, DARK, 0))
	bar.add_theme_stylebox_override("grabber", BankStyle.box(LINE, LINE, 0))
	bar.add_theme_stylebox_override("grabber_highlight", BankStyle.box(DIM, DIM, 0))
	bar.add_theme_stylebox_override("grabber_pressed", BankStyle.box(DIM, DIM, 0))
	add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size.x = BOX_W
	_rows.add_theme_constant_override("separation", 5)
	_scroll.add_child(_rows)
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.timeout.connect(_on_second)
	add_child(_timer)
	_timer.start()
	_last_tick = Time.get_ticks_msec()
	place(position, size.y)
	refresh()


func place(at: Vector2, h: float) -> void :
	position = at
	size = Vector2(W, h)
	if _scroll != null:
		_scroll.position = Vector2(8, 94)
		_scroll.size = Vector2(W - 16, maxf(h - 94 - 8, 40))



func on_shown() -> void :
	refresh()




func _val(key: String) -> Variant:
	var d = Mods.defaults().get(key)
	if main == null or main.side == null:
		return d
	var v = main.side.settings.get(key)
	return d if v == null else v


func _num(key: String) -> int:
	return maxi(0, str(_val(key)).to_int())


func _apply_settings() -> void :
	XS.saving = bool(_val("xt_save"))
	XS.recent_first = bool(_val("xt_recent"))


func on_welcome(msg: Dictionary) -> void :
	_apply_settings()
	XS.login(str(msg.get("name", "")))


func on_logout() -> void :
	_apply_settings()
	XS.logout()
	refresh()



func on_stats(msg: Dictionary) -> void :
	_apply_settings()
	var got: = XS.on_stats(msg.get("xp", []), bool(_val("xt_hide_maxed")))
	if not got.is_empty() and is_visible_in_tree():
		refresh()


func _on_second() -> void :
	var now: = Time.get_ticks_msec()
	var delta: = now - _last_tick
	_last_tick = now
	_apply_settings()
	XS.tick(delta, _num("xt_pause_after"), _num("xt_reset_after"), bool(_val("xt_logout_pause")))
	_seconds += 1
	if _seconds % 60 == 0:
		XS.save()
	if is_visible_in_tree():
		refresh()


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		XS.save()


func _exit_tree() -> void :
	XS.save()




func refresh() -> void :
	if _rows == null:
		return
	var total: = XS.snapshot(-1)
	var any: = not total.is_empty() and int(total["gained"]) > 0
	_overall.visible = any
	_empty.visible = not any
	if _drawn != XS.changed or _rows.get_child_count() != XS.order.size():
		_drawn = XS.changed
		for c in _rows.get_children():
			_rows.remove_child(c)
		for i in XS.order:
			if not _boxes.has(i):
				var b: = Box.new()
				b.ui = self
				b.skill = i
				b.tex = icon.call(i) if icon.is_valid() else null
				_boxes[i] = b
			_rows.add_child(_boxes[i])
		for i in _boxes.keys():
			if not XS.order.has(i):
				_boxes[i].queue_free()
				_boxes.erase(i)
	for i in _boxes:
		var b: Box = _boxes[i]
		b.snap = XS.snapshot(i)
		b.paused = XS.is_paused(i)
		var h: = BOX_H
		if bool(b.snap.get("compact", false)):
			h = COMPACT_H
		elif not b.snap.is_empty() and left_column(cells(i, b.snap)) < 0.0:
			h = BOX_H + 30.0
		b.custom_minimum_size = Vector2(BOX_W, h)
		b.queue_redraw()
	_overall.queue_redraw()



func stat(which: int, skill: int, s: Dictionary) -> Array:
	if which >= 4 and skill in XS.COMBAT:
		return []
	var v: = ""
	match which:
		0: v = XS.time_left(int(s["secs_left"]))
		1: v = XS.short(int(s["gained"]))
		2: v = XS.short(int(s["xp_hr"]))
		3: v = XS.short(int(s["left"]))
		4: v = "N/A" if int(s["actions_left"]) < 0 else XS.short(int(s["actions_left"]))
		5: v = XS.short(int(s["actions_hr"]))
		6: v = XS.short(int(s["actions"]))
	return [LABELS[which] + ": ", v]



func cells(skill: int, s: Dictionary) -> Array:
	var out: Array = []
	for n in 4:
		out.append(stat(int(_val("xt_label%d" % (n + 1))), skill, s))
	return out



func left_column(c: Array) -> float:
	var widths: = [0.0, 0.0, 0.0, 0.0]
	for n in 4:
		if not (c[n] as Array).is_empty():
			widths[n] = text_w(c[n][0] + c[n][1])
	var left: = maxf(widths[0], widths[2]) + 8.0
	return left if left + maxf(widths[1], widths[3]) <= BOX_W - 44.0 - 4.0 else -1.0



func bar_text(which: int, s: Dictionary) -> String:
	match which:
		1: return XS.time_left(int(s["secs_left"]), "DAYS")
		2: return XS.time_left(int(s["secs_left"]), "HOURS")
	return "%.2f%%" % (floorf(float(s["progress"]) * 100.0) / 100.0)


func tooltip_for(skill: int, s: Dictionary) -> String:
	var which: = int(_val("xt_tip"))
	var tail: = bar_text(which, s) + (" of goal" if which == 0 else " till goal lvl")
	if skill in XS.COMBAT:
		return tail
	return "%s Actions done\n%s Actions/hr\n%s" % [XS.short(int(s["actions"])), XS.short(int(s["actions_hr"])), tail]


func skill_menu(skill: int) -> void :
	var nm: String = "<col=ff9040>%s</col>" % Skills.SKILL_NAMES[skill]
	_menu([["Reset", nm, func(): XS.reset_skill(skill);refresh()], ["Reset others", nm, func(): XS.reset_others(skill);refresh()], 
		["Reset/hr", nm, func(): XS.reset_hour(skill);refresh()], 
		["Unpause" if XS.is_paused(skill) else "Pause", nm, func(): XS.pause(skill, not XS.is_paused(skill));refresh()]])


func _menu(opts: Array) -> void :
	if main != null and main.items_ui != null:
		main.items_ui._open_menu(opts.map( func(o): return [o[0], o[1], func(): o[2].call();refresh()]))


func sprite(n: String) -> Texture2D:
	if not _tex.has(n):
		var p: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % n)
		_tex[n] = ImageTexture.create_from_image(Image.load_from_file(p)) if FileAccess.file_exists(p) else null
	return _tex[n]


func _label(text: String, rect: Rect2, colour: Color, font: String) -> Label:
	var l: = Win.label(text, rect, colour, font, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func text_w(text: String, font: = "p11") -> float:
	return UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x



static func put(c: CanvasItem, text: String, at: Vector2, col: Color, font: = "p11") -> void :
	var f: Font = UiFont.get_font(font)
	c.draw_string(f, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
	c.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)



static func fit(text: String, width: float, font: = "p11") -> String:
	if text_w(text, font) <= width:
		return text
	var n: = text.length()
	while n > 1 and text_w(text.substr(0, n) + "..", font) > width:
		n -= 1
	return text.substr(0, n) + ".."



static func pair(c: CanvasItem, kv: Array, at: Vector2, width: float) -> void :
	if kv.is_empty():
		return
	var kw: = text_w(kv[0])
	put(c, fit(kv[0], width), at, KEY)
	if kw < width:
		put(c, fit(kv[1], width - kw), at + Vector2(kw, 0), WHITE)



class Box extends Control:
	var ui
	var skill: = 0
	var tex: Texture2D
	var snap: = {}
	var paused: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = " "

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton and ev.pressed:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				XS.set_compact(skill, not bool(snap.get("compact", false)))
				ui.refresh()
			elif ev.button_index == MOUSE_BUTTON_RIGHT:
				ui.skill_menu(skill)

	func _bar_rect() -> Rect2:
		if bool(snap.get("compact", false)):
			return Rect2(26, 4, size.x - 31, 16)
		return Rect2(7, size.y - 23, size.x - 14, 16)

	func _get_tooltip(at: Vector2) -> String:
		return ui.tooltip_for(skill, snap) if not snap.is_empty() and _bar_rect().has_point(at) else ""

	func _make_custom_tooltip(for_text: String) -> Object:
		return preload("res://skin_tooltip.gd").tip(for_text, Color(0, 0, 0, 0)) if for_text.strip_edges() != "" else null

	func _draw() -> void :
		draw_rect(Rect2(Vector2.ZERO, size), DARK)
		if snap.is_empty():
			return
		var compact: = bool(snap.get("compact", false))
		if tex != null:
			var r: = Rect2(4, 2, 20, 20) if compact else Rect2(4, 5, 35, 35)
			var ts: = tex.get_size()
			var k: = minf(r.size.x / ts.x, r.size.y / ts.y) if compact else 1.0
			draw_texture_rect(tex, Rect2(r.position + (r.size - ts * k) / 2.0, ts * k), false)
		if not compact:
			var cells: Array = ui.cells(skill, snap)
			var left: float = ui.left_column(cells)
			var room: float = size.x - 44.0 - 4.0
			if left < 0.0:
				var y: = 18.0
				for kv in cells:
					if not (kv as Array).is_empty():
						ui.pair(self, kv, Vector2(44, y), room)
						y += 15.0
			else:
				ui.pair(self, cells[0], Vector2(44, 20), left - 4.0)
				ui.pair(self, cells[1], Vector2(44 + left, 20), room - left)
				ui.pair(self, cells[2], Vector2(44, 36), left - 4.0)
				ui.pair(self, cells[3], Vector2(44 + left, 36), room - left)
		var bar: = _bar_rect()
		draw_rect(bar, BAR_BACK)
		var col: Color = COLOURS[skill] if skill < COLOURS.size() else WHITE
		if paused:
			col = col.darkened(0.5)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * int(snap["progress"]) / 100.0, bar.size.y)), col)
		var lo: = int(snap["start_level"])
		var hi: = int(snap["end_level"])
		if bool(ui._val("xt_levels")) and hi - lo > 1:
			for lv in range(lo + 1, hi):
				var x: = bar.position.x + bar.size.x * float(XS.xp_for(lv) - int(snap["lo"])) / float(maxi(int(snap["hi"]) - int(snap["lo"]), 1))
				draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color.BLACK, 1.0)
		var y: = bar.position.y + 12.0
		var tc: = DIM if paused else WHITE
		var right: String = "200M" if int(snap["hi"]) == XS.MAX_XP else "Lvl. %d" % hi
		var lt: = "Lvl. %d" % lo
		ui.put(self, lt, Vector2(bar.position.x + 3, y), tc)
		ui.put(self, right, Vector2(bar.end.x - 3 - ui.text_w(right), y), tc)
		var mid: String = "Paused" if paused else ui.bar_text(int(ui._val("xt_bar")), snap)
		var room2: float = bar.size.x - ui.text_w(lt) - ui.text_w(right) - 16.0
		mid = ui.fit(mid, room2)
		ui.put(self, mid, Vector2(bar.position.x + (bar.size.x - ui.text_w(mid)) / 2.0, y), tc)



class Overall extends Control:
	var ui

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void :
		draw_rect(Rect2(Vector2.ZERO, size), DARK)
		var t: Texture2D = ui.sprite("side_icons_1")
		if t != null:
			draw_texture(t, Vector2(6, (size.y - t.get_size().y) / 2.0))
		var s: Dictionary = XS.snapshot(-1)
		if s.is_empty():
			return
		var room: = size.x - 50.0 - 6.0
		ui.pair(self, ["Gained: ", XS.short(int(s["gained"]))], Vector2(50, 20), room)
		ui.pair(self, ["Per hour: ", XS.short(int(s["xp_hr"]))], Vector2(50, 37), room)

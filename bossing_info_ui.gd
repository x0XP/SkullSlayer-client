extends ColorRect













const Mods: = preload("res://mods.gd")
const Win: = preload("res://osrs_window.gd")
const BankStyle: = preload("res://bank_style.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const Art: = preload("res://activity_art.gd")
const BI: = preload("res://bossing_info.gd")
const MOD: = "mod_bossing_info"
const W: = 242.0
const LIST_W: = W - 16 - 8
const BACK: = Color("282828")
const DARK: = Color("1e1e1e")
const HOVER: = Color("323232")
const LINE: = Color("3c3c3c")
const KEY: = Color("a5a5a5")
const DIM: = Color("7c7c7c")
const WHITE: = Color(1, 1, 1)
const ACTIVE: = Color8(71, 226, 12)
const PAUSED: = Color8(167, 125, 38)
const GOAL: = Color8(91, 154, 47)
const NO_SESSION: = Color8(88, 88, 88)
const BAR_BACK: = Color8(61, 56, 49)
const COLUMNS: = 5
const CELL: = Vector2(42, 42)

const ART_ALIAS: = {"dagannoth_rex": "dagannoth_kings", "dagannoth_prime": "dagannoth_kings", "dagannoth_supreme": "dagannoth_kings"}

var main
var bi: = BI.new()
var box: Control
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _timer: Timer
var _hist_open: = false
var _lookup_open: = false
var _looked: = ""
var _dirty: = true
var _cards: Array = []
var _fight_said: = -1000000000.0
var _pending: Array = []


func _ready() -> void :
	color = BACK
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_label("Bossing Info", Rect2(10, 6, W - 20, 20), WHITE, "b12"))
	var line: = ColorRect.new()
	line.color = LINE
	line.position = Vector2(8, 30)
	line.size = Vector2(W - 16, 1)
	add_child(line)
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
	_rows.custom_minimum_size.x = LIST_W
	_rows.add_theme_constant_override("separation", 6)
	_scroll.add_child(_rows)
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.timeout.connect(_on_second)
	add_child(_timer)
	_timer.start()
	place(position, size.y)


func place(at: Vector2, h: float) -> void :
	position = at
	size = Vector2(W, h)
	if _scroll != null:
		_scroll.position = Vector2(8, 38)
		_scroll.size = Vector2(W - 16, maxf(h - 38 - 8, 40))


func on_shown() -> void :
	_dirty = true
	refresh()




func _val(key: String) -> Variant:
	var d = Mods.defaults().get(key)
	if main == null or main.side == null:
		return d
	var v = main.side.settings.get(key)
	return d if v == null else v


func _on() -> bool:
	return main == null or Mods.on(main.side, MOD)


func _now() -> float:
	return Time.get_unix_time_from_system()


func _apply_settings() -> void :
	bi.dks = int(_val("bi_dks"))
	bi.output_info = bool(_val("bi_output"))
	bi.kph_method = int(_val("bi_kph_method"))


func on_welcome(msg: Dictionary) -> void :
	bi.login(str(msg.get("name", "")))
	_dirty = true



func on_logout() -> void :
	bi.pause(_now())
	bi.save()
	_dirty = true



func on_loot(msg: Dictionary) -> void :
	if not _on():
		return
	_apply_settings()
	var was: = str(bi.session.get("boss", ""))
	if not bi.on_kill(msg, _now()):
		return
	bi.save()
	var s: = bi.session
	var t: = float(msg.get("ktime", 0)) / 1000.0
	if bool(_val("bi_kill_time")) and t > 0.0:
		_pending.append([_now() + 1.0, "%s Fight Duration: <col=ff0000>%s</col>" % [s["boss"], BI.clock(t)]])
	if bool(_val("bi_kph_chat")):
		_say("KPH: <col=ff0000>%s</col>" % bi.kph_text(bi.kph_method))
	if was != "" and was != str(s["boss"]):
		_flush_said()
	_dirty = true
	refresh()
	_hud()



func on_msg(text: String) -> void :
	if text.begins_with("Fight duration"):
		_fight_said = _now()


func _say(line: String) -> void :
	if main != null and main.chat != null:
		main.chat.add_message(line)


func _flush_said() -> void :
	for l in bi.said:
		_say(l)
	bi.said.clear()


func _on_second() -> void :
	var now: = _now()
	for p in _pending.duplicate():
		if now >= float(p[0]):
			_pending.erase(p)
			if now - _fight_said > 3.0:
				_say(p[1])
	if bi.check_timeout(now, maxi(0, str(_val("bi_timeout")).to_int())):
		_flush_said()
		_dirty = true
	_hud()
	if is_visible_in_tree():
		refresh()



func _hud() -> void :
	_infobox()
	if box != null:
		box.visible = _on() and box.has_content()
		if box.visible:
			box.size = box.box_size()
			box.queue_redraw()




func toggle_pause() -> void :
	if bi.session.is_empty():
		return
	if bool(bi.session["paused"]):
		bi.resume(_now())
		_say("Session Resumed")
	else:
		bi.pause(_now())
		_say("Session Paused")
	_dirty = true
	refresh()


func end_session() -> void :
	_apply_settings()
	bi.end(_now())
	_flush_said()
	_dirty = true
	refresh()


func toggle_mode() -> void :
	bi.virtual = not bi.virtual
	_dirty = true
	refresh()



func ask_goal() -> void :
	if bi.session.is_empty() or main == null or main.chat == null or not main.chat.has_method("prompt"):
		return
	var g: Array = bi.goals.get(bi.session["boss"], [int(bi.session["kc"]), 0])
	main.chat.prompt("Start KC for %s:" % bi.session["boss"], _goal_start.bind(str(bi.session["boss"]), int(g[1])), 9, str(int(g[0])))


func _goal_start(text: String, boss: String, end_was: int) -> void :
	var start: = text.strip_edges().to_int()
	main.chat.prompt("End KC for %s:" % boss, _goal_end.bind(boss, start), 9, str(maxi(end_was, start + 1)))


func _goal_end(text: String, boss: String, start: int) -> void :
	bi.set_goal(boss, start, text.strip_edges().to_int())
	_dirty = true
	refresh()


func reset_goal() -> void :
	if not bi.session.is_empty():
		bi.set_goal(bi.session["boss"], 0, 0)
	_dirty = true
	refresh()




func art(key: String) -> Texture2D:
	if key == "":
		return null
	return Art.texture(ART_ALIAS.get(key, key))


func refresh() -> void :
	if _rows == null:
		return
	if not _dirty:
		for c in _cards:
			c.update_lines()
		return
	_dirty = false
	_cards.clear()
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_rows.add_child(_session_card())
	_rows.add_child(_buttons())
	if not bi.session.is_empty():
		var lc: = _loot_card()
		_rows.add_child(lc)
		var grid: = _loot_grid()
		if grid != null:
			_rows.add_child(grid)
	if bool(_val("bi_goals_panel")):
		_rows.add_child(_goal_card())
	_rows.add_child(_heading("Historical Information", _hist_open, func(): _hist_open = not _hist_open;_dirty = true;refresh()))
	if _hist_open:
		_rows.add_child(_history_card())
	_rows.add_child(_heading("Boss Info Lookup", _lookup_open, func(): _lookup_open = not _lookup_open;_dirty = true;refresh()))
	if _lookup_open:
		if _looked != "" and bi.history.has(_looked):
			_rows.add_child(_lookup_card(_looked))
		else:
			_looked = ""
			var names: = bi.history.keys()
			names.sort_custom( func(a, b): return int(bi.history[a]["kills"]) > int(bi.history[b]["kills"]))
			for n in names:
				_rows.add_child(_lookup_row(n))
			if names.is_empty():
				_rows.add_child(_note("No bosses tracked yet."))



func session_lines() -> Array:
	var s: = bi.session
	if s.is_empty():
		return []
	var now: = _now()
	var out: = []
	if bool(_val("bi_session")):
		out.append(["Session Time: ", BI.clock(bi.session_time(now))])
	if bool(_val("bi_kills")):
		out.append(["Kills: ", str(int(s["kills"]))])
	out.append(["KPH: ", bi.kph_text(bi.kph_method)])
	if bool(_val("bi_avg")):
		out.append(["Average Kill: ", BI.clock(bi.average())])
	if bool(_val("bi_fastest")):
		out.append(["Fastest Kill: ", BI.clock(float(s["fastest"]))])
	if bool(_val("bi_idle")):
		out.append(["Idle Time: ", BI.clock(bi.idle())])
	return out


func _session_card() -> Control:
	var c: = Card.new()
	c.ui = self
	c.kind = "session"
	var s: = bi.session
	c.art = art(str(s.get("key", ""))) if not s.is_empty() else null
	_cards.append(c)
	c.update_lines()
	c.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and not bi.session.is_empty():
			_menu([["Pause" if not bool(bi.session["paused"]) else "Resume", "", toggle_pause], ["End session", "", end_session]]))
	return c


func _buttons() -> Control:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var paused: = not bi.session.is_empty() and bool(bi.session["paused"])
	row.add_child(_button("Resume" if paused else "Pause", "Pause or resume the session", toggle_pause))
	row.add_child(_button("End", "End the session", end_session))
	row.add_child(_button("Virtual" if bi.virtual else "Actual", "Actual counts the whole session, idle time too; Virtual only the kills' own times", toggle_mode))
	return row


func _loot_card() -> Control:
	var c: = Card.new()
	c.ui = self
	c.kind = "loot"
	_cards.append(c)
	c.update_lines()
	return c


func loot_lines() -> Array:
	var l: = bi.loot(int(_val("bi_loot")) == 1)
	if l.is_empty():
		return []
	var kills: int = maxi(int(l["kills"]), 1)
	var per_kill: = float(l["gp"]) / kills
	return [["Total Gp: ", BI.gp(float(l["gp"]))], ["Kills: ", str(int(l["kills"]) if int(l["gp"]) > 0 else 0)], 
		["GP/Hr: ", BI.gp(per_kill * bi.kph())], ["GP/Kill: ", BI.gp(per_kill)]]


func _loot_grid() -> Control:
	var l: = bi.loot(int(_val("bi_loot")) == 1)
	var rows: Array = (l.get("loot", {}) as Dictionary).values()
	if rows.is_empty() or main == null or main.items_ui == null:
		return null
	rows.sort_custom( func(a, b): return int(a[1]) * int(a[2]) > int(b[1]) * int(b[2]))
	var grid: = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	for r in rows:
		var cell: = ColorRect.new()
		cell.color = DARK
		cell.custom_minimum_size = CELL
		var nm: String = main.items_ui.item_name(int(r[0]))
		cell.tooltip_text = "%s x %s\nPrice: %s\nTotal: %s" % [nm, _commas(int(r[1])), BI.gp(float(r[2])), BI.gp(float(r[2]) * int(r[1]))]
		var icon: = TextureRect.new()
		icon.texture = main.items_ui.icon_for(int(r[0]), int(r[1]))
		icon.position = Vector2(3, 5)
		icon.size = Vector2(36, 32)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		if int(r[1]) > 1:
			var n: = _label(preload("res://loot_tracker_ui.gd")._stack(int(r[1])), Rect2(2, 0, 40, 14), preload("res://loot_tracker_ui.gd")._stack_colour(int(r[1])), "p11")
			cell.add_child(n)
		grid.add_child(cell)
	return grid


func goal_lines() -> Array:
	var g: = bi.goal()
	if g.is_empty():
		return [["KPH: ", "N/A"], ["Kills Done: ", "N/A"], ["Kills Left: ", "N/A"], ["TTG: ", "N/A"]]
	return [["KPH: ", bi.kph_text(bi.kph_method)], ["Kills Done: ", str(int(g["done"]))], ["Kills Left: ", str(int(g["left"]))], 
		["TTG: ", "00:00:00" if int(g["left"]) <= 0 else BI.clock(float(g["ttg"]))]]



func goal_bar() -> Array:
	var g: = bi.goal()
	if g.is_empty():
		return [0.0, GOAL, "", "Set a goal" if not bi.session.is_empty() else "No Session", ""]
	var rel: = bool(_val("bi_relative"))
	var mid: = "Completed" if int(g["left"]) <= 0 else BI._places(snappedf(float(g["pct"]), 0.1), 1) + "%"
	var col: = GOAL
	if bool(bi.session["paused"]):
		mid = "Paused"
		col = PAUSED
	return [float(g["pct"]), col, str(0 if rel else int(g["start"])), mid, str(int(g["total"]) if rel else int(g["end"]))]


func _goal_card() -> Control:
	var c: = Card.new()
	c.ui = self
	c.kind = "goal"
	_cards.append(c)
	c.update_lines()
	c.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and not bi.session.is_empty():
			_menu([["Set Boss Goal", "<col=ff9040>%s</col>" % bi.session["boss"], ask_goal], ["Reset Boss Goal", "<col=ff9040>%s</col>" % bi.session["boss"], reset_goal]]))
	return c


func history_lines() -> Array:
	var o: = bi.overall()
	return [["Time Tracked: ", BI.clock(float(o["time"]))], ["Kills Tracked: ", str(int(o["kills"]))], ["Average Kill: ", BI.clock(float(o["avg"]))], 
		["KPH: ", BI._places(float(o["kph"]), 1)], ["Fastest Kill: ", BI.clock(float(o["fastest"]))]]


func _history_card() -> Control:
	var c: = Card.new()
	c.ui = self
	c.kind = "history"
	_cards.append(c)
	c.update_lines()
	return c


func lookup_lines(boss: String) -> Array:
	var l: = bi.lookup(boss)
	if l.is_empty():
		return []
	return [["Total Session Time: ", BI.clock(float(l["actual"]))], ["Total Boss Time: ", BI.clock(float(l["virtual"]))], 
		["Tracked Kills: ", str(int(l["kills"]))], ["Fastest Kill: ", BI.clock(float(l["fastest"]))], ["KPH: ", BI._places(float(l["kph"]), 1)], 
		["Total KC: ", str(int(l["kc"]))], ["Average Kill: ", BI.clock(float(l["avg"]))], ["EST Bossing Time: ", BI.clock(float(l["est"]))]]


func _lookup_card(boss: String) -> Control:
	var c: = Card.new()
	c.ui = self
	c.kind = "lookup"
	c.boss = boss
	c.art = art(str(bi.history[boss].get("key", "")))
	_cards.append(c)
	c.update_lines()
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.tooltip_text = "Left click: back to the list. Right click: delete."
	c.gui_input.connect( func(ev):
		if not (ev is InputEventMouseButton and ev.pressed):
			return
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_looked = ""
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			_menu([["Delete Boss Info", "<col=ff9040>%s</col>" % boss, func(): bi.delete(boss);_looked = ""]])
			return
		_dirty = true
		refresh())
	return c


func _lookup_row(boss: String) -> Control:
	var c: = Card.new()
	c.ui = self
	c.kind = "row"
	c.boss = boss
	c.art = art(str(bi.history[boss].get("key", "")))
	c.update_lines()
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_looked = boss
			_dirty = true
			refresh()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			_menu([["Delete Boss Info", "<col=ff9040>%s</col>" % boss, func(): bi.delete(boss);_dirty = true;refresh()]]))
	return c


func _heading(text: String, open: bool, cb: Callable) -> Control:
	var p: = Panel.new()
	p.custom_minimum_size = Vector2(LIST_W, 24)
	p.add_theme_stylebox_override("panel", BankStyle.box(DARK, DARK, 0))
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.add_child(_label(("v  " if open else ">  ") + text, Rect2(8, 2, LIST_W - 16, 20), WHITE, "p12"))
	p.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			cb.call())
	return p


func _note(text: String) -> Label:
	var l: = _label(text, Rect2(0, 0, LIST_W, 20), DIM, "p12")
	l.custom_minimum_size = Vector2(LIST_W, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(text: String, tip: String, cb: Callable) -> Control:
	var b: = Panel.new()
	var w: = (LIST_W - 8) / 3.0
	b.custom_minimum_size = Vector2(w, 24)
	var normal: = BankStyle.box(DARK, LINE, 0)
	var hover: = BankStyle.box(HOVER, LINE, 0)
	b.add_theme_stylebox_override("panel", normal)
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_entered.connect( func(): b.add_theme_stylebox_override("panel", hover))
	b.mouse_exited.connect( func(): b.add_theme_stylebox_override("panel", normal))
	b.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			cb.call())
	var l: = _label(text, Rect2(0, 0, w, 24), WHITE, "p12")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	return b


func _menu(opts: Array) -> void :
	if main != null and main.items_ui != null:
		main.items_ui._open_menu(opts)





func _infobox() -> void :
	if main == null or main.get("infoboxes") == null:
		return
	if not _on() or not bool(_val("bi_infobox")) or bi.session.is_empty():
		main.infoboxes.drop("bossinginfo")
		return
	var s: = bi.session
	var text: = bi.kph_text(bi.kph_method)
	match int(_val("bi_infobox_content")):
		1: text = str(int(s["kills"]))
		2: text = BI.clock(bi.session_time(_now()))
		3: text = BI.clock(bi.average())
		4: text = BI.clock(float(s["fastest"]))
		5: text = BI.clock(bi.idle())
	var tip: = [str(s["boss"])]
	for kv in session_lines():
		tip.append(kv[0] + kv[1])
	main.infoboxes.put("bossinginfo", art(str(s.get("key", ""))), text, WHITE, "\n".join(tip), 40)




func _label(text: String, rect: Rect2, colour: Color, font: String) -> Label:
	var l: = Win.label(text, rect, colour, font, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _commas(n: int) -> String:
	var s: = str(n)
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


static func text_w(text: String, font: = "p11") -> float:
	return UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x


static func fit(text: String, width: float, font: = "p11") -> String:
	if text_w(text, font) <= width:
		return text
	var n: = text.length()
	while n > 1 and text_w(text.substr(0, n) + "..", font) > width:
		n -= 1
	return text.substr(0, n) + ".."


static func put(c: CanvasItem, text: String, at: Vector2, col: Color, font: = "p11") -> void :
	var f: Font = UiFont.get_font(font)
	c.draw_string(f, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
	c.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)



static func pair(c: CanvasItem, kv: Array, at: Vector2, width: float) -> void :
	var kw: = text_w(kv[0])
	put(c, fit(kv[0], width), at, KEY)
	if kw < width:
		put(c, fit(kv[1], width - kw), at + Vector2(kw, 0), WHITE)


static func draw_art(c: CanvasItem, tex: Texture2D, r: Rect2) -> void :
	if tex == null:
		return
	var ts: = tex.get_size()
	var s: = minf(r.size.x / ts.x, r.size.y / ts.y)
	c.draw_texture_rect(tex, Rect2(r.position + (r.size - ts * s) / 2.0, ts * s), false)


static func draw_bar(c: CanvasItem, r: Rect2, b: Array) -> void :
	c.draw_rect(r, BAR_BACK)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(b[0]) / 100.0, 0.0, 1.0), r.size.y)), b[1])
	var y: = r.position.y + 12.0
	put(c, b[2], Vector2(r.position.x + 3, y), WHITE)
	put(c, b[4], Vector2(r.end.x - 3 - text_w(b[4]), y), WHITE)
	var mid: = fit(b[3], r.size.x - text_w(b[2]) - text_w(b[4]) - 16.0)
	put(c, mid, Vector2(r.position.x + (r.size.x - text_w(mid)) / 2.0, y), WHITE)




class Card extends Control:
	var ui
	var kind: = ""
	var boss: = ""
	var art: Texture2D
	var lines: Array = []
	var title: = ""
	var title_col: = WHITE

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP

	func update_lines() -> void :
		match kind:
			"session":
				var s: Dictionary = ui.bi.session
				title = "No Session" if s.is_empty() else str(s["boss"])
				title_col = NO_SESSION if s.is_empty() else (PAUSED if bool(s["paused"]) else ACTIVE)
				lines = ui.session_lines()
				custom_minimum_size = Vector2(LIST_W, 30 + 15 * maxi(lines.size(), 1) + 6 if not s.is_empty() else 30)
			"loot":
				title = "Session Loot" if int(ui._val("bi_loot")) == 0 else "All Time Loot"
				lines = ui.loot_lines()
				custom_minimum_size = Vector2(LIST_W, 26 + 15 * 2 + 6)
			"goal":
				title = "Boss Goals"
				lines = ui.goal_lines()
				custom_minimum_size = Vector2(LIST_W, 26 + 15 * 2 + 6 + 22)
			"history":
				title = ""
				lines = ui.history_lines()
				custom_minimum_size = Vector2(LIST_W, 8 + 15 * lines.size() + 4)
			"lookup":
				title = boss
				lines = ui.lookup_lines(boss)
				custom_minimum_size = Vector2(LIST_W, 36 + 15 * lines.size() + 6)
			"row":
				title = boss
				lines = [["Kills: ", str(int(ui.bi.history[boss]["kills"]))]]
				custom_minimum_size = Vector2(LIST_W, 34)
		queue_redraw()

	func _draw() -> void :
		draw_rect(Rect2(Vector2.ZERO, size), DARK)
		var art_w: = 0.0
		match kind:
			"session":
				if art != null:
					art_w = 74.0
					ui.draw_art(self, art, Rect2(size.x - art_w - 4, 6, art_w, minf(size.y - 12, 60)))
			"lookup":
				if art != null:
					ui.draw_art(self, art, Rect2(size.x - 54, 3, 50, 30))
			"row":
				if art != null:
					art_w = 40.0
					ui.draw_art(self, art, Rect2(4, 3, art_w, 28))
		var x: = 8.0
		var room: = size.x - 16.0 - (art_w + 6.0 if kind == "session" and art != null else 0.0)
		if kind == "row":
			x = 8.0 + (art_w + 4.0 if art != null else 0.0)
			ui.put(self, ui.fit(title, size.x - x - 70, "p12"), Vector2(x, 21), WHITE, "p12")
			var v: String = lines[0][0] + lines[0][1]
			ui.put(self, v, Vector2(size.x - 8 - ui.text_w(v), 21), KEY)
			return
		var y: = 6.0
		if title != "":
			ui.put(self, ui.fit(title + ("  (Virtual)" if kind == "session" and ui.bi.virtual and not ui.bi.session.is_empty() else ""), room - (56.0 if kind == "lookup" and art != null else 0.0), "b12"), Vector2(x, y + 14), title_col, "b12")
			y += 30.0 if kind == "lookup" else 24.0
		if kind == "loot" or kind == "goal":
			var half: = (size.x - 16.0) / 2.0
			for i in lines.size():
				ui.pair(self, lines[i], Vector2(x + (i % 2) * half, y + 12 + 15 * (i / 2)), half - 4.0)
			if kind == "goal":
				ui.draw_bar(self, Rect2(8, size.y - 24, size.x - 16, 16), ui.goal_bar())
			return
		for kv in lines:
			ui.pair(self, kv, Vector2(x, y + 12), room)
			y += 15.0




class Overlay extends Control:
	const WIDTH: = 170.0
	var ui

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	static func home(vp: Vector2) -> Vector2:
		return preload("res://boss_timers.gd").home(vp) + Vector2(0.0, 130.0 * US.overlay())

	func _k() -> float:
		return US.overlay()

	func _session_on() -> bool:
		return bool(ui._val("bi_overlay")) and not ui.bi.session.is_empty()

	func _goal_on() -> bool:
		return bool(ui._val("bi_goals_overlay")) and not ui.bi.goal().is_empty()

	func has_content() -> bool:
		return _session_on() or _goal_on()

	func _goal_lines() -> Array:
		var all: Array = ui.goal_lines()
		var pick: = {0: all[1], 1: all[2], 2: all[0], 3: all[3]}
		return [pick[int(ui._val("bi_goal_top"))], pick[int(ui._val("bi_goal_bottom"))]]

	func box_size() -> Vector2:
		var h: = 8.0
		if _session_on():
			h += 18.0 + 15.0 * (ui.session_lines() as Array).size()
		if _goal_on():
			h += 15.0 * 2 + 22.0
		return Vector2(WIDTH, maxf(h, 30.0)) * _k()

	func _draw() -> void :
		if not has_content():
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _k())
		var r: = Rect2(Vector2.ZERO, box_size() / _k())
		draw_rect(r, Color(0.09, 0.08, 0.06, 0.72))
		draw_rect(r, Color(0.32, 0.27, 0.18, 0.9), false, 1.0)
		var y: = 4.0
		var room: = WIDTH - 10.0
		if _session_on():
			ui.put(self, ui.fit(str(ui.bi.session["boss"]), room, "p12"), Vector2(5, y + 13), Color("ff9040"), "p12")
			y += 18.0
			for kv in ui.session_lines():
				ui.pair(self, kv, Vector2(5, y + 11), room)
				y += 15.0
		if _goal_on():
			for kv in _goal_lines():
				ui.pair(self, kv, Vector2(5, y + 11), room)
				y += 15.0
			ui.draw_bar(self, Rect2(5, y + 3, room, 16), ui.goal_bar())

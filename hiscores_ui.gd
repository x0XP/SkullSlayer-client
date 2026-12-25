extends Control









signal command(line: String)
signal closed

const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const RankFx: = preload("res://rank_fx.gd")
const Art: = preload("res://hiscore_art.gd")
const Chat: = preload("res://chat.gd")
const SIZE: = Vector2(700, 504)
const EDGE: = 16.0
const FOOT_H: = 28.0
const FOOT_Y: = SIZE.y - 8 - FOOT_H
const TAB_Y: = 40.0
const TAB_H: = 26.0
const TAB_GAP: = 5.0
const BODY_Y: = TAB_Y + TAB_H + 7
const BODY_H: = FOOT_Y - 7 - BODY_Y
const WIDE: = SIZE.x - EDGE * 2
const SEARCH_W: = 122.0
const FIND_W: = 40.0
const LIST_W: = 140.0
const LIST: = Rect2(EDGE, BODY_Y, LIST_W, BODY_H)
const TABLE: = Rect2(EDGE + LIST_W + 6, BODY_Y, WIDE - LIST_W - 6, BODY_H)
const PIC_CELL: = 40.0
const CELL: = Vector2(0, 15)
const ROW_H: = 18.0
const ROWS: = 15
const YOU_H: = 22.0
const PAGER_H: = 22.0
const RANK_R: = 72.0
const NAME_X: = 78.0
const TABS: = [["skills", "Skills", "side_icons_1"], ["bosses", "Bosses", "side_icons_61"], ["activities", "Activities", "side_icons_37"], 
	["pvp", "PvP", "side_icons_59"], ["achievements", "Achievements", "side_icons_51"]]
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)
const MUTED: = Color("a8a391")
const SILVER: = Color("c9d3da")
const BRONZE: = Color("c88a4a")
const RING: = Color("d4ad40")
const SEND_GAP_MS: = 80

var main
var lookup: = Callable()
var my_name: = ""
var boards: Array = []
var shown: = true
var tab: = "skills"
var board: = "overall"
var page: = {}
var found: = {}
var from: = 1
var labels: Array = []
var names: Array = []
var scroll: ScrollContainer
var grid: Control
var _tabs: Array[Button] = []
var _field: LineEdit
var _body: Control
var _foot: Control
var _queue: Array[String] = []
var _sent_at: = 0
var _last_tab_board: = {}
var _pics: Array = []


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "Hiscores", close, FOOT_Y)
	_build_tabs()
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_body)
	_foot = Control.new()
	_foot.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_foot)



func _build_tabs() -> void :
	var font: Font = Win.UiFont.get_font("b12")
	var needs: Array = []
	var sum: = 0.0
	for t in TABS:
		var w: = 17.0 + 4.0 + font.get_string_size(String(t[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		needs.append(w)
		sum += w
	var room: = WIDE - SEARCH_W - FIND_W - TAB_GAP * 2 - TAB_GAP * (TABS.size() - 1)
	var pad: = (room - sum) / TABS.size()
	var x: = EDGE
	for i in TABS.size():
		var w: float = floorf(needs[i] + pad)
		var b: = Button.new()
		b.position = Vector2(x, TAB_Y)
		b.size = Vector2(w, TAB_H)
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("needs", needs[i])
		b.pressed.connect( func(): _show_tab(String(TABS[i][0])))
		add_child(b)
		Polished.button(b)
		var start: = floorf((w - needs[i]) * 0.5)
		_icon(b, Win.sprite(String(TABS[i][2])), Rect2(start, (TAB_H - 18.0) * 0.5, 17, 18))
		var l: = Win.label(String(TABS[i][1]), Rect2(start + 21, 0, needs[i] - 21 + 1, TAB_H), Polished.ORANGE, "b12")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.set_meta("tab", true)
		b.add_child(l)
		_tabs.append(b)
		x += w + TAB_GAP
	_field = LineEdit.new()
	_field.position = Vector2(SIZE.x - EDGE - FIND_W - TAB_GAP - SEARCH_W, TAB_Y)
	_field.size = Vector2(SEARCH_W, TAB_H)
	_field.placeholder_text = "Search a player"
	_field.max_length = 12
	_field.context_menu_enabled = false
	_field.set_meta("no_pixel_aa", true)
	_field.add_theme_font_override("font", Win.UiFont.get_font("p12"))
	_field.add_theme_font_size_override("font_size", 16)
	_field.add_theme_color_override("font_color", WHITE)
	_field.add_theme_color_override("font_placeholder_color", MUTED)
	_field.add_theme_color_override("caret_color", WHITE)
	for state in ["normal", "focus", "read_only"]:
		_field.add_theme_stylebox_override(state, Polished.box(false, true))
	_field.text_submitted.connect( func(_t): _find())
	add_child(_field)
	var find: = Button.new()
	find.position = Vector2(SIZE.x - EDGE - FIND_W, TAB_Y)
	find.size = Vector2(FIND_W, TAB_H)
	find.text = "Find"
	find.focus_mode = Control.FOCUS_NONE
	Polished.button(find)
	find.pressed.connect(_find)
	add_child(find)


func is_open() -> bool:
	return visible


func close() -> void :
	if visible:
		visible = false
		_queue.clear()
		if _field != null:
			_field.release_focus()
		closed.emit()



func ask_open() -> void :
	_send("hs list")



func on_hs(msg: Dictionary) -> void :
	if int(msg.get("open", 0)) == 1:
		if msg.has("board"):
			board = String(msg["board"])
			tab = String(msg.get("tab", tab))
			from = 1
		ask_open()
		return
	if msg.has("list"):
		boards = msg.get("list", [])
		shown = bool(msg.get("shown", true))
		if not visible:
			place(get_viewport_rect().size)
			visible = true
			found = {}
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_free_mouse.call_deferred()
		if _board(board).is_empty():
			board = "overall"
			tab = "skills"
		_ask_page()
		_rebuild()
	elif msg.has("b"):
		if String(msg.get("b", "")) == board:
			page = msg
			from = int(msg.get("from", from))
			if visible:
				_rebuild()
	elif msg.has("find"):
		found = msg
		if visible:
			_rebuild()
	elif msg.has("shown"):
		shown = bool(msg.get("shown", true))
		_ask_page()
		if visible:
			_rebuild()



func place(vp: Vector2) -> void :
	var f: = preload("res://window_fit.gd").fit(SIZE, vp)
	var s: float = f["scale"]
	var room: = (vp.y - 48.0) / SIZE.y
	if s > room:
		s = room
	scale = Vector2(s, s)
	var pos: Vector2 = f["pos"]
	pos.y = clampf((vp.y - SIZE.y * s) * 0.5, 24.0, maxf(24.0, vp.y - SIZE.y * s - 24.0))
	pos.x = clampf(pos.x, 0.0, maxf(0.0, vp.x - SIZE.x * s))
	position = pos.round()


func _free_mouse() -> void :
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE



func _send(line: String) -> void :
	_queue.append(line)


func _process(_d: float) -> void :
	if not _pics.is_empty():
		var t0: = Time.get_ticks_usec()
		while not _pics.is_empty() and Time.get_ticks_usec() - t0 < 8000:
			var p: Array = _pics.pop_front()
			if is_instance_valid(p[0]):
				(p[0] as TextureRect).texture = Art.boss(String(p[1]), String(p[2]), int(PIC_CELL))
	if _queue.is_empty():
		return
	var now: = Time.get_ticks_msec()
	if now - _sent_at >= SEND_GAP_MS:
		_sent_at = now
		command.emit(_queue.pop_front())


func _board(id: String) -> Dictionary:
	for b in boards:
		if String(b.get("id", "")) == id:
			return b
	return {}


func _tab_boards() -> Array:
	return boards.filter( func(b): return String(b.get("tab", "")) == tab)


func _ask_page() -> void :
	_send("hs board %s %d %d" % [board, from, ROWS])


func _show_tab(which: String) -> void :
	if which == tab and found.is_empty():
		return
	_last_tab_board[tab] = board
	tab = which
	found = {}
	var mine: = _tab_boards()
	var want: = String(_last_tab_board.get(tab, ""))
	board = want if not _board(want).is_empty() else (String(mine[0].get("id", "")) if not mine.is_empty() else "")
	page = {}
	from = 1
	_ask_page()
	_rebuild()


func _pick(id: String) -> void :
	found = {}
	if id == board and not page.is_empty():
		_rebuild()
		return
	board = id
	page = {}
	from = 1
	_ask_page()
	_rebuild()


func _go(to: int) -> void :
	var total: = int(page.get("total", 0))
	var top: = maxi(1, (maxi(total, 1) - 1) / ROWS * ROWS + 1)
	to = clampi(to, 1, top)
	if to == from and not page.is_empty():
		return
	from = to
	_ask_page()


func _find() -> void :
	var text: = _field.text.strip_edges()
	if text == "":
		found = {}
		_rebuild()
		return
	_send("hs find " + text)


func _label(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Win.label(text, rect, colour, font)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.size = rect.size
	l.set_meta("box", rect.size)
	parent.add_child(l)
	labels.append(l)
	return l


func _icon(parent: Control, tex: Texture2D, rect: Rect2) -> TextureRect:
	return Art.icon(parent, tex, rect)



func _well(parent: Control, rect: Rect2) -> Panel:
	var back: = ColorRect.new()
	back.color = Color(0.055, 0.047, 0.035, 0.9)
	back.set_meta("glass_skip", true)
	back.position = rect.position + Vector2(1, 1)
	back.size = rect.size - Vector2(2, 2)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(back)
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(false, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _button(parent: Control, text: String, rect: Rect2, on: Callable) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	Polished.button(b)
	b.pressed.connect(on)
	parent.add_child(b)
	return b


static func commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _rebuild() -> void :
	labels.clear()
	names.clear()
	for holder in [_body, _foot]:
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	scroll = null
	grid = null
	for i in _tabs.size():
		var on: bool = String(TABS[i][0]) == tab
		Polished.button(_tabs[i], on)
		for c in _tabs[i].get_children():
			if c is Label:
				(c as Label).label_settings.font_color = Polished.GOLD if on else Polished.ORANGE
	_build_lists()
	if found.is_empty():
		_build_table()
	else:
		_build_found()
	_build_foot()




func _build_lists() -> void :
	_well(_body, LIST)
	_pics.clear()
	var mine: = _tab_boards()
	var pics: = tab == "bosses"
	var cols: = 3 if pics else 1
	var row_h: = PIC_CELL if pics else CELL.y
	var inner: = Rect2(LIST.position + Vector2(3, 4), LIST.size - Vector2(6, 8))
	var lines: = ceili(float(mine.size()) / cols)
	var tall: = lines * row_h > inner.size.y
	scroll = ScrollContainer.new()
	scroll.position = inner.position
	scroll.size = inner.size - Vector2(14 if tall else 0, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_body.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(grid)
	scroll.gui_input.connect(_wheel)
	if tall:
		var bar = preload("res://bank_ui.gd").Bar.new()
		bar.ui = self
		bar.position = Vector2(LIST.end.x - 17, LIST.position.y + 2)
		bar.size = Vector2(16, LIST.size.y - 4)
		_body.add_child(bar)
	var w: = scroll.size.x
	var cell_w: = floorf(w / cols)
	var icons: = tab == "skills"
	for i in mine.size():
		var b: Dictionary = mine[i]
		var id: = String(b.get("id", ""))
		var row: = Button.new()
		row.flat = true
		row.position = Vector2((i % cols) * cell_w, (i / cols) * row_h)
		row.size = Vector2(cell_w, row_h)
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "focus"]:
			row.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		row.pressed.connect( func(): _pick(id))
		grid.add_child(row)
		if id == board:
			var ring: = Panel.new()
			var sb: = StyleBoxFlat.new()
			sb.bg_color = Color(RING, 0.16)
			sb.border_color = RING
			sb.set_border_width_all(1)
			ring.add_theme_stylebox_override("panel", sb)
			ring.size = Vector2(cell_w, row_h)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(ring)
		if pics:
			row.tooltip_text = String(b.get("title", ""))
			_pics.append([_icon(row, null, Rect2(2, 2, cell_w - 4, row_h - 4)), id.trim_prefix("boss."), String(b.get("title", ""))])
			continue
		var tx: = 6.0
		if icons:
			var tex: = _skill_icon(id, String(b.get("title", "")))
			if tex != null:
				_icon(row, tex, Rect2(3, 1, 13, 13))
			tx = 21.0
		var l: = _label(row, String(b.get("title", "")), Rect2(tx, -1, w - tx - 2, CELL.y + 2), Polished.GOLD if id == board else Polished.ORANGE)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.set_meta("may_trim", true)
	grid.custom_minimum_size = Vector2(w, lines * row_h)
	grid.size = Vector2(w, maxf(lines * row_h, scroll.size.y))
	_show_picked.call_deferred()



func _show_picked() -> void :
	if scroll == null:
		return
	var mine: = _tab_boards()
	var cols: = 3 if tab == "bosses" else 1
	var row_h: = PIC_CELL if tab == "bosses" else CELL.y
	for i in mine.size():
		if String(mine[i].get("id", "")) == board:
			var y: = (i / cols) * row_h
			if y < scroll.scroll_vertical or y + row_h > scroll.scroll_vertical + scroll.size.y:
				scroll.scroll_vertical = int(maxf(0.0, y - scroll.size.y * 0.5))


func _wheel(ev: InputEvent) -> void :
	if scroll == null or not (ev is InputEventMouseButton) or not ev.pressed:
		return
	if ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		scroll.scroll_vertical += int((PIC_CELL if tab == "bosses" else CELL.y * 3) * (-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
		scroll.accept_event()



func _skill_icon(id: String, title: String) -> Texture2D:
	var path: = "res://assets/ui/total_level.png" if id == "overall" else "res://assets/ui/skill_%s.png" % title.to_lower()
	var img: = preload("res://asset_bundle.gd").image(path)
	return ImageTexture.create_from_image(img) if img != null else null




func _col_pitch(n: int) -> float:
	return 108.0 if n <= 3 else 66.0


func _col_x(i: int, n: int) -> float:
	return TABLE.size.x - 12.0 - (n - 1 - i) * _col_pitch(n)



func _value(col: String, v: int) -> String:
	if col == "Minutes":
		return "%s h %02d m" % [commas(v / 60), v % 60]
	if col == "Time":
		if v <= 0:
			return "-"
		return ("%d:%02d:%02d" % [v / 3600, v / 60 % 60, v % 60]) if v >= 3600 else ("%d:%02d" % [v / 60, v % 60])
	if col == "Best invo":
		return "-" if v <= 0 else str(v)
	return commas(v)


func _col_title(col: String) -> String:
	return "Time" if col == "Minutes" else col



func _build_table() -> void :
	_well(_body, TABLE)
	var holder: = Control.new()
	holder.position = TABLE.position
	holder.size = TABLE.size
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.add_child(holder)
	var b: = _board(board)
	var cols: Array = page.get("cols", b.get("cols", []))
	var total: = int(page.get("total", 0))
	_label(holder, String(b.get("title", "")), Rect2(10, 4, TABLE.size.x - 200, 20), Polished.GOLD, "b12")
	_label(holder, ("%s players ranked" % commas(total)) if not page.is_empty() else "Loading...", Rect2(TABLE.size.x - 190, 4, 180, 20), MUTED, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
	var hy: = 28.0
	_label(holder, "Rank", Rect2(RANK_R - 66.0, hy, 66, 18), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_RIGHT)
	_label(holder, "Name", Rect2(NAME_X, hy, 60, 18), Polished.ORANGE, "b12")
	for i in cols.size():
		_label(holder, _col_title(String(cols[i])), Rect2(_col_x(i, cols.size()) - _col_pitch(cols.size()) + 4.0, hy, _col_pitch(cols.size()) - 4.0, 18), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_RIGHT)
	var rule: = ColorRect.new()
	rule.color = Color("756850")
	rule.position = Vector2(4, hy + 20)
	rule.size = Vector2(TABLE.size.x - 8, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(rule)
	var y0: = hy + 24.0
	var rows: Array = page.get("rows", [])
	var name_room: = _col_x(0, maxi(cols.size(), 1)) - _col_pitch(maxi(cols.size(), 1)) + 4.0 - NAME_X - 4.0
	for i in mini(rows.size(), ROWS):
		var r: Dictionary = rows[i]
		var y: = y0 + i * ROW_H
		if i % 2 == 0:
			var stripe: = ColorRect.new()
			stripe.color = Color(1, 1, 1, 0.045)
			stripe.position = Vector2(4, y)
			stripe.size = Vector2(TABLE.size.x - 8, ROW_H)
			stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(stripe)
		var place_n: = int(r.get("p", 0))
		_label(holder, commas(place_n), Rect2(RANK_R - 66.0, y, 66, ROW_H), {1: Polished.GOLD, 2: SILVER, 3: BRONZE}.get(place_n, WHITE), "p12", HORIZONTAL_ALIGNMENT_RIGHT)
		_name(holder, String(r.get("n", "")), int(r.get("rank", 0)), int(r.get("nc", 0)), Vector2(NAME_X, y), name_room)
		var vals: Array = r.get("v", [])
		for c in mini(vals.size(), cols.size()):
			_label(holder, _value(String(cols[c]), int(vals[c])), Rect2(_col_x(c, cols.size()) - _col_pitch(cols.size()) + 4.0, y, _col_pitch(cols.size()) - 4.0, ROW_H), WHITE if c == 0 else Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
	if not page.is_empty() and rows.is_empty():
		_label(holder, "Nobody is on this list yet.", Rect2(10, y0 + 6, TABLE.size.x - 20, ROW_H), MUTED)

	var yy: = TABLE.size.y - 4 - PAGER_H - 3 - YOU_H
	var you: = Panel.new()
	you.position = Vector2(4, yy)
	you.size = Vector2(TABLE.size.x - 8, YOU_H)
	you.add_theme_stylebox_override("panel", Polished.box(true))
	you.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(you)
	var me: Dictionary = page.get("me", {})
	var my_place: = int(me.get("p", 0))
	_label(holder, commas(my_place) if my_place > 0 else "--", Rect2(RANK_R - 66.0, yy, 66, YOU_H), WHITE, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
	if my_place > 0 or not shown or page.is_empty():
		_label(holder, ("%s (you)" % my_name) if shown else "Hidden: you are on no list", Rect2(NAME_X, yy, name_room, YOU_H), YELLOW if shown else MUTED)
		var mv: Array = me.get("v", [])
		for c in mini(mv.size(), cols.size()):
			_label(holder, _value(String(cols[c]), int(mv[c])), Rect2(_col_x(c, cols.size()) - _col_pitch(cols.size()) + 4.0, yy, _col_pitch(cols.size()) - 4.0, YOU_H), WHITE if c == 0 else Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_label(holder, "You are not on this list yet", Rect2(NAME_X, yy, TABLE.size.x - NAME_X - 10, YOU_H), MUTED)

	var py: = TABLE.size.y - 4 - PAGER_H
	_button(holder, "<", Rect2(4, py, 26, PAGER_H), func(): _go(from - ROWS))
	_button(holder, ">", Rect2(33, py, 26, PAGER_H), func(): _go(from + ROWS))
	var last: = mini(from + ROWS - 1, total)
	_label(holder, ("%s - %s of %s" % [commas(from), commas(last), commas(total)]) if total > 0 else "", Rect2(NAME_X, py, 290, PAGER_H), MUTED)
	_button(holder, "My rank", Rect2(TABLE.size.x - 4 - 74, py, 74, PAGER_H), func():
		if my_place > 0:
			_go((my_place - 1) / ROWS * ROWS + 1))
	_button(holder, "Top", Rect2(TABLE.size.x - 4 - 74 - 4 - 46, py, 46, PAGER_H), func(): _go(1))



func _build_found() -> void :
	_well(_body, TABLE)
	var holder: = Control.new()
	holder.position = TABLE.position
	holder.size = TABLE.size
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.add_child(holder)
	var hits: Array = found.get("names", [])
	var text: = String(found.get("find", ""))
	var head: = _label(holder, "Players matching \"%s\"" % text, Rect2(10, 4, TABLE.size.x - 20, 20), Polished.GOLD, "b12")
	head.clip_text = true
	if hits.is_empty():
		_label(holder, "No player by that name. A hidden player is not found.", Rect2(10, 34, TABLE.size.x - 20, ROW_H), MUTED)
	for i in hits.size():
		_name(holder, String(hits[i]), 0, 0, Vector2(10, 34 + i * ROW_H), TABLE.size.x - 20)
	_button(holder, "Back to the list", Rect2(4, TABLE.size.y - 4 - PAGER_H, 124, PAGER_H), func():
		found = {}
		_field.text = ""
		_rebuild())




func _name(parent: Control, who: String, rank: int, nc: int, at: Vector2, room: float) -> void :
	var b: = Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.position = at
	parent.add_child(b)
	var x: = 0.0
	var nf: int = RankFx.name_rank(rank, nc)
	var badge: Texture2D = Chat.rank_texture(rank)
	var fx: Texture2D = RankFx.piece(badge, null, "", 0, who, nf, false) if nf > 0 else null
	var line: = Polished.GOLD
	if fx != null:

		var one: = Vector2(fx.get_width(), fx.get_height() * 0.5)
		var t: = _icon(b, fx, Rect2( - RankFx.PAD, floorf((ROW_H - one.y) * 0.5), one.x, one.y))
		t.material = RankFx.material()
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		x = fx.get_width() - RankFx.PAD * 2
	else:
		if badge != null:
			var t: = _icon(b, badge, Rect2(0, floorf((ROW_H - badge.get_height()) * 0.5), badge.get_width(), badge.get_height()))
			t.stretch_mode = TextureRect.STRETCH_SCALE
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			x = badge.get_width() + 3
		var Sup: = preload("res://supporter_ranks.gd")
		var face: = "b12" if Sup.bold(nc) else "p12"
		var font: Font = Win.UiFont.get_font(face)
		var w: = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var lw: = ceilf(w * 1.06) + 1.0
		var col: Color = Sup.name_colour(nc, YELLOW)
		_label(b, who, Rect2(x, 0, lw, ROW_H), col, face)
		x += lw
		line = col
	b.size = Vector2(x, ROW_H)
	b.set_meta("room", room)
	var under: = ColorRect.new()
	under.color = line
	under.position = Vector2(0, ROW_H - 3)
	under.size = Vector2(x, 1)
	under.visible = false
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(under)
	b.set_meta("under", under)
	b.mouse_entered.connect( func(): under.visible = true)
	b.mouse_exited.connect( func(): under.visible = false)
	b.pressed.connect( func():
		if lookup.is_valid():
			lookup.call(who))
	names.append(b)



func _build_foot() -> void :
	var y: = FOOT_Y + 2
	var hit: = Button.new()
	hit.flat = true
	hit.position = Vector2(EDGE, y)
	hit.size = Vector2(210, FOOT_H - 4)
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		hit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	hit.pressed.connect( func(): _send("hs show %d" % (0 if shown else 1)))
	_foot.add_child(hit)
	var box: = TextureRect.new()
	box.texture = Win.sprite("checkbox_2" if shown else "checkbox_0")
	box.position = Vector2(2, (FOOT_H - 4 - 17) * 0.5)
	box.size = Vector2(16, 17)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit.add_child(box)
	_label(hit, "Show me on the hiscores", Rect2(23, 0, 185, FOOT_H - 4), Polished.ORANGE, "b12")
	_label(_foot, "Click a name to look the player up", Rect2(SIZE.x - EDGE - 250, y, 250, FOOT_H - 4), MUTED, "p12", HORIZONTAL_ALIGNMENT_RIGHT)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

extends Control







signal command(line: String)
signal closed

const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const SIZE: = Vector2(660, 420)
const EDGE: = 16.0
const TAB_Y: = 40.0
const TAB_H: = 26.0
const TAB_GAP: = 5.0
const BODY_Y: = TAB_Y + TAB_H + 7
const BODY_H: = SIZE.y - 14 - BODY_Y
const LIST_W: = 300.0
const LIST: = Rect2(EDGE, BODY_Y, LIST_W, BODY_H)
const PAGE: = Rect2(EDGE + LIST_W + 6, BODY_Y, SIZE.x - EDGE * 2 - LIST_W - 6, BODY_H)
const ROW_H: = 16.0
const COUNT_W: = 44.0
const CELL: = Vector2(36, 32)
const PITCH: = Vector2(40, 36)
const COLS: = 7
const TABS: = ["Bosses", "Raids", "Clues", "Minigames", "Other"]
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)
const GREEN: = Color("0dc10d")
const RED: = Color("ff0000")
const RING: = Color("d4ad40")
const FADED: = Color(1, 1, 1, 0.3)

var items_ui: Control
var data: = {}
var have: = {}
var tab: = 0
var picked: = {}
var labels: Array = []
var _tabs: Array[Button] = []
var _body: Control
var _title: Label
var _list_scroll: ScrollContainer
var _list_at: = {}


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_title = Polished.frame(self, SIZE, "Collection Log", close)
	var w: = floorf((SIZE.x - EDGE * 2 - TAB_GAP * (TABS.size() - 1)) / TABS.size())
	for i in TABS.size():
		var b: = Button.new()
		b.position = Vector2(EDGE + i * (w + TAB_GAP), TAB_Y)
		b.size = Vector2(w, TAB_H)
		b.text = TABS[i]
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect( func(): _show_tab(i))
		Polished.button(b)
		add_child(b)
		_tabs.append(b)
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_body)


func is_open() -> bool:
	return visible



func ask_open() -> void :
	command.emit("clogget")


func close() -> void :
	if visible:
		visible = false
		closed.emit()



func on_clog(msg: Dictionary) -> void :
	data = msg
	have.clear()
	for r in msg.get("have", []):
		have[int(r[0])] = [int(r[1]), int(r[2])]
	if not visible:
		place(get_viewport_rect().size)
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_free_mouse.call_deferred()
	_rebuild()



func on_new(msg: Dictionary) -> void :
	if visible and not data.has("of"):
		ask_open()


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


func _process(_d: float) -> void :
	if visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _entries() -> Array:
	var tabs: Array = data.get("tabs", [])
	for t in tabs:
		if String(t.get("n", "")) == TABS[tab]:
			return t.get("e", [])
	return []


func _show_tab(i: int) -> void :
	if i == tab:
		return
	if _list_scroll != null:
		_list_at[tab] = _list_scroll.scroll_vertical
	tab = i
	_rebuild()


func _pick(i: int) -> void :
	picked[tab] = i
	if _list_scroll != null:
		_list_at[tab] = _list_scroll.scroll_vertical
	_rebuild()



func _got(e: Dictionary) -> int:
	var n: = 0
	for id in e.get("i", []):
		if have.has(int(id)):
			n += 1
	return n


func _count_colour(got: int, total: int) -> Color:
	return GREEN if got >= total and total > 0 else (YELLOW if got > 0 else RED)


static func commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _label(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Win.label("", rect, colour, font, 12 if font == "p11" else 16)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.text = text
	l.size = rect.size
	parent.add_child(l)
	labels.append(l)
	return l



func _well(rect: Rect2) -> void :
	var back: = ColorRect.new()
	back.color = Color(0.055, 0.047, 0.035, 0.9)
	back.set_meta("glass_skip", true)
	back.position = rect.position + Vector2(1, 1)
	back.size = rect.size - Vector2(2, 2)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(back)
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(false, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(p)


func _scroll(rect: Rect2) -> ScrollContainer:
	var s: = ScrollContainer.new()
	s.position = rect.position
	s.size = rect.size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://groups_ui.gd").style_scroll(s)
	_body.add_child(s)
	return s


func _rebuild() -> void :
	labels.clear()
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var of: = String(data.get("of", ""))
	_title.text = ("Collection Log - " if of == "" else "%s's Collection Log - " % of) + "%s/%s" % [commas(int(data.get("got", 0))), commas(int(data.get("total", 0)))]
	for i in _tabs.size():
		Polished.button(_tabs[i], i == tab)
	var entries: = _entries()
	var at: = clampi(int(picked.get(tab, 0)), 0, maxi(0, entries.size() - 1))
	_build_list(entries, at)
	if not entries.is_empty():
		_build_page(entries[at])



func _build_list(entries: Array, at: int) -> void :
	_well(LIST)
	var inner: = Rect2(LIST.position + Vector2(3, 4), LIST.size - Vector2(6, 8))
	_list_scroll = _scroll(inner)
	var tall: = entries.size() * ROW_H > inner.size.y
	var w: = inner.size.x - (16.0 if tall else 0.0)
	var grid: = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.custom_minimum_size = Vector2(w, entries.size() * ROW_H)
	_list_scroll.add_child(grid)
	for i in entries.size():
		var e: Dictionary = entries[i]
		var total: int = e.get("i", []).size()
		var got: = _got(e)
		var row: = Button.new()
		row.flat = true
		row.position = Vector2(0, i * ROW_H)
		row.size = Vector2(w, ROW_H)
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		for state in ["normal", "hover", "pressed", "focus"]:
			row.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		row.pressed.connect( func(): _pick(i))
		grid.add_child(row)
		if i == at:
			var ring: = Panel.new()
			var sb: = StyleBoxFlat.new()
			sb.bg_color = Color(RING, 0.16)
			sb.border_color = RING
			sb.set_border_width_all(1)
			ring.add_theme_stylebox_override("panel", sb)
			ring.size = row.size
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(ring)
		var done: = got >= total and total > 0
		_label(row, String(e.get("n", "")), Rect2(5, -1, w - COUNT_W - 8, ROW_H + 2), GREEN if done else (Polished.GOLD if i == at else Polished.ORANGE))
		_label(row, "%d/%d" % [got, total], Rect2(w - COUNT_W - 3, -1, COUNT_W, ROW_H + 2), _count_colour(got, total), "p11", HORIZONTAL_ALIGNMENT_RIGHT)
	_list_scroll.set_deferred("scroll_vertical", int(_list_at.get(tab, maxf(0.0, (at + 1) * ROW_H - inner.size.y))))



func _build_page(e: Dictionary) -> void :
	_well(PAGE)
	var holder: = Control.new()
	holder.position = PAGE.position
	holder.size = PAGE.size
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.add_child(holder)
	var ids: Array = e.get("i", [])
	var got: = _got(e)
	var wide: = PAGE.size.x - 20
	_label(holder, String(e.get("n", "")), Rect2(10, 5, wide, 20), Polished.ORANGE, "b12")
	var lead: = "Obtained: "
	var font: Font = Win.UiFont.get_font("p12")
	var lead_w: = ceilf(font.get_string_size(lead, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	_label(holder, lead, Rect2(10, 25, lead_w + 1, 17), WHITE)
	_label(holder, "%d/%d" % [got, ids.size()], Rect2(10 + lead_w, 25, wide - lead_w, 17), _count_colour(got, ids.size()))
	var y: = 42.0
	for kc in e.get("kc", []):
		_label(holder, "%s: %s" % [String(kc[0]), commas(int(kc[1]))], Rect2(10, y, wide, 17), WHITE)
		y += 16.0
	var rule: = ColorRect.new()
	rule.color = Color(Polished.ORANGE, 0.35)
	rule.position = Vector2(8, y + 4)
	rule.size = Vector2(PAGE.size.x - 16, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(rule)
	var grid_w: = COLS * PITCH.x - (PITCH.x - CELL.x)
	var top: = y + 10
	var s: = ScrollContainer.new()
	s.position = Vector2(floorf((PAGE.size.x - grid_w - 16) * 0.5), top)
	s.size = Vector2(grid_w + 16, PAGE.size.y - top - 6)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://groups_ui.gd").style_scroll(s)
	holder.add_child(s)
	var grid: = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.custom_minimum_size = Vector2(grid_w, ceili(ids.size() / float(COLS)) * PITCH.y - (PITCH.y - CELL.y))
	s.add_child(grid)
	for n in ids.size():
		grid.add_child(_cell(int(ids[n]), Vector2(n % COLS, n / COLS) * PITCH))


func _cell(id: int, at: Vector2) -> Control:
	var cell: = Control.new()
	cell.position = at
	cell.size = CELL
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	var row: Array = have.get(id, [])
	var nm: String = items_ui.item_name(id) if items_ui != null else "Item %d" % id
	if row.is_empty():
		cell.tooltip_text = nm
	else:
		var first: = Time.get_date_string_from_unix_time(int(row[1])) if int(row[1]) > 0 else ""
		cell.tooltip_text = "%s\nLogged: %s%s" % [nm, commas(int(row[0])), (" (first %s)" % first) if first != "" else ""]
	cell.set_meta("clog_item", id)
	var icon: = TextureRect.new()
	icon.texture = items_ui.icon_for(id, maxi(1, int(row[0]) if not row.is_empty() else 1)) if items_ui != null else null
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if row.is_empty():
		icon.modulate = FADED
	cell.add_child(icon)
	var count: = int(row[0]) if not row.is_empty() else 0
	if count > 1:
		var shown: = "%dM" % (count / 1000000) if count >= 10000000 else ("%dK" % (count / 1000) if count >= 100000 else str(count))
		var colour: = Color(0, 1, 0.5) if count >= 10000000 else (WHITE if count >= 100000 else YELLOW)
		var cnt: = Win.label(shown, Rect2(0, -1, CELL.x, 14), colour, "p11", 12)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cell.add_child(cnt)
	return cell


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

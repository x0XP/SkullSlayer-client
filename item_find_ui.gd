extends Control






signal closed

const MOD: = "mod_item_find"
const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Art: = preload("res://activity_art.gd")
const Head: = preload("res://chathead.gd")
const Bundle: = preload("res://asset_bundle.gd")
const SOURCES: = "res://assets/ui/item_sources.txt"
const SIZE: = Vector2(660, 420)
const SEARCH: = Rect2(16, 40, 224, 30)
const LIST: = Rect2(16, 74, 224, 332)
const PAGE: = Rect2(246, 40, 398, 366)
const BAR: = 16.0
const RESULTS: = 60
const FEW: = 5
const AT_ONCE: = 10
const RECENT: = 12
const FACE: = 96
const PRICE_W: = 104.0
const COINS: = 995
const GLASS: = "res://assets/ui/fairy_ring/sprite_1043.png"
const SECTIONS: = {"B": "Buy it or be given it", "G": "Gather it", "M": "Make it", "O": "Other ways", "K": "Kill for it"}
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)
const GREEN: = Color("0dc10d")
const GREY: = Color("b9ad98")
const NOTE: = Color("d99a6c")
const RING: = Color("d4ad40")

var items_ui: Control
var picked: = -1
var search: LineEdit
var labels: Array = []
var _texts: PackedStringArray = []
var _lines: = {}
var _names: Array = []
var _recent: Array = []
var _open_sections: = {}
var _list: Control
var _page: Control
var _list_scroll: ScrollContainer
var _later: Array = []
var _list_y: = 0.0
var _list_total: = 0
var _page_scroll: ScrollContainer
static var _faces: = {}
var _waiting: Array = []
var _task: = -1
var _task_npc: = -1
var _view: Control
var _drawn: = 0


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "Item Find", close)
	search = LineEdit.new()
	search.position = SEARCH.position
	search.size = SEARCH.size
	search.placeholder_text = "Type an item's name..."
	search.max_length = 40
	search.clear_button_enabled = true
	search.add_theme_font_override("font", Win.UiFont.get_font("p12"))
	search.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "focus"]:
		search.add_theme_stylebox_override(state, Polished.box(state == "focus", true))
	search.text_changed.connect( func(_t): _build_list())
	search.text_submitted.connect( func(_t): _pick_first())
	add_child(search)
	_well(LIST)
	_well(PAGE)
	_list = _holder(LIST)
	_page = _holder(PAGE)


func is_open() -> bool:
	return visible


func toggle() -> void :
	if visible:
		close()
	else:
		open()



func open(item: = -1) -> void :
	_load()
	if not visible:
		place(get_viewport_rect().size)
		visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_free_mouse.call_deferred()
	_build_list()
	if item >= 0:
		pick(item)
	else:
		_build_page()
	search.grab_focus.call_deferred()
	search.select_all.call_deferred()


func close() -> void :
	if visible:
		search.release_focus()
		visible = false
		closed.emit()


func on_setting(key: String, value) -> void :
	if key == MOD and not bool(value):
		close()


func place(vp: Vector2) -> void :
	var f: = preload("res://window_fit.gd").fit(SIZE, vp)
	var s: float = minf(f["scale"], (vp.y - 48.0) / SIZE.y)
	scale = Vector2(s, s)
	var pos: Vector2 = f["pos"]
	pos.y = clampf((vp.y - SIZE.y * s) * 0.5, 24.0, maxf(24.0, vp.y - SIZE.y * s - 24.0))
	pos.x = clampf(pos.x, 0.0, maxf(0.0, vp.x - SIZE.x * s))
	position = pos.round()


func _free_mouse() -> void :
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_d: float) -> void :
	if not visible:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not _later.is_empty():
		_more_results(RESULTS, true)
	else:
		_next_face()


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()




func _load() -> void :
	if not _names.is_empty():
		return
	var f: = FileAccess.open(preload("res://asset_path.gd").of(SOURCES), FileAccess.READ)
	if f != null and f.get_line() == "item_find 1":
		_texts = f.get_line().split("\t")
		for line in f.get_as_text().split("\n", false).slice(2):
			_lines[line.get_slice("\t", 0).to_int()] = line
	elif f != null:
		push_warning("Item Find: item_sources.txt is of another version")
	var hidden: = {}
	var h: = FileAccess.open("res://hidden_items.txt", FileAccess.READ)
	while h != null and not h.eof_reached():
		hidden[h.get_line().strip_edges().to_int()] = true
	var first: = {}
	for id in items_ui.meta:
		var m: Dictionary = items_ui.meta[id]
		var nm: = String(m.get("n", ""))
		if nm == "" or nm == "null" or m.has("c") or hidden.has(id):
			continue
		var has: bool = _lines.has(id)
		var row = first.get(nm)
		if row == null:
			first[nm] = [nm.to_lower(), nm, id, has]
		elif has or ( not row[3] and id < row[2]):
			row[2] = id
			row[3] = has
	_names = first.values()
	_names.sort()



func info(id: int) -> Dictionary:
	if not _lines.has(id):
		return {"needs": "", "rows": [], "more": 0}
	var p: PackedStringArray = _lines[id].split("\t")
	var rows: Array = []
	for r in p[2].split("|"):
		var f: = r.split(",")
		rows.append({"section": f[0], "who": _text(f[1]), "sub": _text(f[2]), "place": _text(f[3]), "need": _text(f[4]), "note": _text(f[5]), "cost": f[6], "pic": f[7]})
	return {"needs": _text(p[1]), "rows": rows, "more": p[3].to_int()}


func _text(at: String) -> String:
	return _texts[at.to_int()] if at != "" else ""



func matches(typed: String) -> Array:
	var q: = typed.strip_edges().to_lower()
	if q == "":
		return []
	var groups: Array = [[], [], [], [], [], []]
	for row in _names:
		var at: int = row[0].find(q)
		if at >= 0:
			var rank: = 0 if at == 0 else (1 if row[0].contains(" " + q) else 2)
			groups[rank + (0 if row[3] else 3)].append(row)
	var out: Array = []
	for g in groups:
		out.append_array(g)
	return out




func _build_list() -> void :
	_clear(_list)
	var typed: = search.text.strip_edges()
	var found: = matches(typed)
	var total: = found.size()
	if typed == "":
		for id in _recent:
			found.append(["", _name_of(id), id, _lines.has(id)])
	var s: = _scroller(_list, Rect2(3, 3, LIST.size.x - 6, LIST.size.y - 6))
	_list_scroll = s
	var box: = _inner(s)
	var w: = s.size.x - BAR
	var y: = 0.0
	if typed != "" and total == 0:
		y += _para(box, "No item has that name.", 8, 6, w - 12, GREY) + 6
	elif typed == "" and not found.is_empty():
		y += _para(box, "Looked up before", 8, 3, w - 12, GREY) + 5
	_later = found.slice(0, RESULTS)
	_list_y = y
	_list_total = total
	_more_results(AT_ONCE)



func _more_results(most: int, hurry: = false) -> void :
	var box: Control = _list_scroll.get_child(0)
	var w: = _list_scroll.size.x - BAR
	var began: = Time.get_ticks_usec()
	for n in mini(most, _later.size()):
		if hurry and Time.get_ticks_usec() - began > 4000:
			break
		_list_y += _result(box, _later.pop_front(), _list_y, w)
	if _later.is_empty() and _list_total > RESULTS:
		_list_y += _para(box, "%d more. Type more of the name." % (_list_total - RESULTS), 8, _list_y + 4, w - 12, GREY) + 8
	box.custom_minimum_size = Vector2(w, _list_y)



func _result(box: Control, row: Array, y: float, w: float) -> float:
	var id: int = row[2]
	var on: = id == picked
	var b: = Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.position = Vector2(0, y)
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb: = StyleBoxFlat.new()
		sb.bg_color = Color(RING, 0.16) if on else Color(1, 1, 1, 0.06 if state == "hover" else 0.0)
		sb.border_color = RING
		sb.set_border_width_all(1 if on else 0)
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect( func(): pick(id))
	box.add_child(b)
	var h: = _para(b, row[1], 44, 3, w - 48, Polished.GOLD if on else (Polished.ORANGE if row[3] else GREY))
	var hint: = "No source known yet"
	var tint: = NOTE
	if row[3]:
		var rows: Array = info(id)["rows"]
		var free: bool = rows[0]["section"] == "B" and rows[0]["cost"] == "f"
		hint = ("Free: " + rows[0]["who"]) if free else (rows[0]["who"] if rows.size() == 1 else "%d ways to get it" % rows.size())
		tint = GREEN if free else WHITE
	h += _para(b, hint, 44, 3 + h, w - 48, tint, "p11") + 7
	h = maxf(h, 38)
	b.size = Vector2(w, h)
	var icon: = _picture(b, Rect2(4, floorf((h - 32) * 0.5), 36, 32), items_ui.icon_for(id, 1))
	if not row[3]:
		icon.modulate.a = 0.5
	return h


func _pick_first() -> void :
	var found: = matches(search.text)
	if not found.is_empty():
		pick(found[0][2])


func pick(id: int) -> void :
	picked = id
	_open_sections.clear()
	_recent.erase(id)
	_recent.push_front(id)
	_recent.resize(mini(_recent.size(), RECENT))
	if search.text.strip_edges() == "":
		_build_list()
	else:
		var at: = _list_scroll.scroll_vertical
		_build_list()
		while not _later.is_empty() and _list_y < at + LIST.size.y:
			_more_results(5)
		_list_scroll.set_deferred("scroll_vertical", at)
	_build_page()




func _build_page() -> void :
	var at: = _page_scroll.scroll_vertical if is_instance_valid(_page_scroll) and not _open_sections.is_empty() else 0
	_waiting.clear()
	_clear(_page)
	_page_scroll = null
	if picked < 0:
		var slot: = _slot(_page, Rect2(floorf(PAGE.size.x * 0.5) - 26, 92, 52, 48))
		_picture(slot, Rect2(8, 8, 36, 32), _file(GLASS))
		_para(_page, "What are you looking for?", 10, 150, PAGE.size.x - 20, Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
		_para(_page, "Type an item's name on the left to see who sells it, what drops it and how to make it here. Not everything is where it is in OSRS.", 
			30, 172, PAGE.size.x - 60, WHITE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		return
	var it: = info(picked)
	var rows: Array = it["rows"]
	_picture(_slot(_page, Rect2(8, 8, 48, 44)), Rect2(6, 6, 36, 32), items_ui.icon_for(picked, 1))
	var line: = "No source known yet" if rows.is_empty() else ("1 way to get it." if rows.size() == 1 else "%d ways to get it." % rows.size())
	if it["needs"] != "":
		line += " Needs %s to equip." % it["needs"]
	var wide: = PAGE.size.x - 76
	var h: = _para(_page, _name_of(picked), 66, 8, wide, Polished.GOLD, "b12")
	h += _para(_page, line, 66, 9 + h, wide, NOTE if rows.is_empty() else WHITE)
	var top: = maxf(58, 14 + h)
	if rows.is_empty():
		_para(_page, "Item Find does not know where this comes from here. It may be a quest or minigame reward, or it may not be in the game yet.\n\nFound one? Report a bug and say where, so it can be added.", 
			12, top + 6, PAGE.size.x - 24, GREY)
		return
	var s: = _scroller(_page, Rect2(6, top, PAGE.size.x - 10, PAGE.size.y - top - 6))
	_page_scroll = s
	var box: = _inner(s)
	var w: = s.size.x - BAR - 2
	var y: = 0.0
	for key: String in SECTIONS:
		var mine: = rows.filter( func(r): return r["section"] == key)
		if mine.is_empty():
			continue
		y += _para(box, SECTIONS[key], 2, y + 2, w - 4, Polished.GOLD) + 4
		var shown: int = mine.size() if _open_sections.has(key) or mine.size() == FEW + 1 else mini(FEW, mine.size())
		for r in mine.slice(0, shown):
			y += _card(box, r, y, w) + 4
		if shown < mine.size():
			var b: = Button.new()
			b.text = "Show %d more" % (mine.size() - shown)
			b.focus_mode = Control.FOCUS_NONE
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.position = Vector2(0, y)
			b.size = Vector2(w, 26)
			Polished.button(b)
			b.pressed.connect(_show_all.bind(key))
			box.add_child(b)
			y += 32
		elif key == "K" and it["more"] > 0:
			y += _para(box, "and %d more monsters, with a smaller chance" % it["more"], 4, y, w - 8, GREY) + 6
	box.custom_minimum_size = Vector2(w, y)
	s.set_deferred("scroll_vertical", at)


func _show_all(key: String) -> void :
	_open_sections[key] = true
	_build_page()



func _card(box: Control, r: Dictionary, y: float, w: float) -> float:
	var card: = Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", Polished.box())
	card.position = Vector2(0, y)
	box.add_child(card)
	var price: = _price(r["cost"])
	var tw: = w - 64 - (PRICE_W + 12 if price[0] != "" else 6.0)
	var at: = 6.0
	var text: Array = []
	for part in [["who", Polished.ORANGE, "b12"], ["sub", GREY, "p12"], ["place", WHITE, "p12"], ["need", YELLOW, "p12"], ["note", NOTE, "p12"]]:
		if r[part[0]] != "":
			var from: = labels.size()
			at += _para(card, r[part[0]], 64, at, tw, part[1], part[2])
			text.append(labels[from])
	var h: = maxf(58, at + 6)
	card.size = Vector2(w, h)
	if at + 6 < 58:
		for l: Label in text:
			l.position.y += floorf((58 - at - 6) * 0.5)
	_pictured(_slot(card, Rect2(5, 5, 52, 48)), r["pic"], r["section"])
	if price[0] != "":
		var x: = w - PRICE_W - 8
		var down: = _para(card, price[0], x, 6, PRICE_W, price[1], "b12", HORIZONTAL_ALIGNMENT_RIGHT)
		if price[2] != "":
			_para(card, price[2], x, 6 + down, PRICE_W, GREY, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
		if String(r["cost"]).begins_with("c"):
			var long: float = Win.UiFont.get_font("b12").get_string_size(price[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			_picture(card, Rect2(w - 8 - long - 24, 6, 20, 18), items_ui.icon_for(COINS, 1000))
	return h



func _price(cost: String) -> Array:
	match cost.left(1):
		"c": return [commas(cost.substr(1).to_int()), YELLOW, ""]
		"f": return ["Free", GREEN, ""]
		"l": return ["Live price", YELLOW, ""]
		"t": return [_text(cost.substr(1)), YELLOW, ""]
		"r":
			var p: = cost.substr(1).split(":")
			var lo: = p[1].to_int()
			var hi: = p[2].to_int()
			return [odds(p[0].to_float()), WHITE, "" if hi <= 1 else ("%s at a time" % commas(hi) if lo == hi else "%s to %s" % [commas(lo), commas(hi)])]
	return ["", WHITE, ""]



static func odds(p: float) -> String:
	if p >= 0.995:
		return "Always"
	var n: = 1.0 / maxf(p, 1e-09)
	if n < 9.95 and absf(n - roundf(n)) > 0.04:
		return "1 in %.1f" % n
	return "1 in " + commas(roundi(n))


static func commas(n: int) -> String:
	var s: = str(n)
	var at: = s.length() - 3
	while at > 0:
		s = s.insert(at, ",")
		at -= 3
	return s


func _name_of(id: int) -> String:
	return items_ui.item_name(id)




func _pictured(slot: Control, pic: String, section: String) -> void :
	var id: = pic.substr(1)
	var r: = _picture(slot, Rect2(2, 2, 48, 44), null)
	match pic.left(1):
		"i":
			r.position = Vector2(8, 8)
			r.size = Vector2(36, 32)
			r.texture = items_ui.icon_for(id.to_int(), 1)
		"a":
			r.texture = Art.texture(id)
			r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		"s":
			r.texture = _file("res://assets/ui/skill_%s.png" % id)
		"n":
			r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			r.set_meta("instead", "attack" if section == "K" else "")
			_face(r, id.to_int())


func _face(r: TextureRect, npc: int) -> void :
	if not _faces.has(npc):
		_waiting.append([npc, r])
	elif _faces[npc] != null:
		r.texture = _faces[npc]
	elif r.get_meta("instead") == "attack":
		r.texture = _file("res://assets/ui/skill_attack.png")
	else:
		r.texture = items_ui.icon_for(COINS, 1000)



func _next_face() -> void :
	if _view != null:
		_drawn += 1
		if _drawn >= 3:
			var shot: Image = _view._vp.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
			_keep(ImageTexture.create_from_image(shot) if shot != null and not shot.is_empty() else null)
			_view.queue_free()
			_view = null
		return
	if _task != -1:
		if _task == -2 or WorkerThreadPool.is_task_completed(_task):
			if _task >= 0:
				WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_view = Head.make(_task_npc, -1, 1, FACE)
			if _view == null:
				_view = Head.make_body(_task_npc, FACE)
			if _view == null:
				_keep(null)
				return
			_drawn = 0
			_view.position = Vector2(-9999, 0)
			add_child(_view)
		return
	while not _waiting.is_empty() and _faces.has(_waiting[0][0]):
		var w: Array = _waiting.pop_front()
		if is_instance_valid(w[1]):
			_face(w[1], w[0])
	if not _waiting.is_empty():
		_task_npc = _waiting[0][0]
		preload("res://npc_pack.gd").shared()
		if OS.has_feature("nothreads"):
			Head.prepare(_task_npc)
			_task = -2
			return
		_task = WorkerThreadPool.add_task(Head.prepare.bind(_task_npc), false, "Item Find picture")


func _keep(picture: Texture2D) -> void :
	_faces[_task_npc] = picture


func _exit_tree() -> void :
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static var _files: = {}


func _file(path: String) -> Texture2D:
	if not _files.has(path):
		var image: = Bundle.image(path)
		_files[path] = ImageTexture.create_from_image(image) if image != null else null
	return _files[path]




func _clear(box: Control) -> void :
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	labels = labels.filter( func(l): return is_instance_valid(l) and not l.is_queued_for_deletion() and l.is_inside_tree())


func _holder(rect: Rect2) -> Control:
	var c: = Control.new()
	c.position = rect.position
	c.size = rect.size
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(c)
	return c



func _para(parent: Control, text: String, x: float, y: float, w: float, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var px: = 12 if font == "p11" else 16
	var l: = Win.label("", Rect2(x, y, w, 10), colour, font, px)
	l.label_settings.line_spacing = 0
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = text
	var h: = ceilf(Win.UiFont.get_font(font).get_multiline_string_size(text, align, w, px, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y)
	parent.add_child(l)
	l.size = Vector2(w, h)
	labels.append(l)
	return h


func _picture(parent: Control, rect: Rect2, texture: Texture2D) -> TextureRect:
	var t: = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = rect.position
	t.size = rect.size
	t.texture = texture
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t



func _slot(parent: Control, rect: Rect2) -> Panel:
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(false, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p



func _well(rect: Rect2) -> void :
	_slot(self, rect)
	var back: = ColorRect.new()
	back.color = Color(0.055, 0.047, 0.035, 0.9)
	back.set_meta("glass_skip", true)
	back.position = rect.position + Vector2(2, 2)
	back.size = rect.size - Vector2(4, 4)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)


func _scroller(parent: Control, rect: Rect2) -> ScrollContainer:
	var s: = ScrollContainer.new()
	s.position = rect.position
	s.size = rect.size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://groups_ui.gd").style_scroll(s)
	parent.add_child(s)
	return s


func _inner(s: ScrollContainer) -> Control:
	var c: = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	s.add_child(c)
	return c

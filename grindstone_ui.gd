extends Control





const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const Bundle: = preload("res://asset_bundle.gd")
const SIZE: = Vector2(800, 560)
const FOOT: = 514.0
const LIST_W: = 440.0
const ROW_H: = 47.0
const ICON: = Vector2(36, 32)
const RED: = Color("ff8c73")
const GREEN: = Color("99e680")
const MUTED: = Color("a8a391")
const TABS: = ["missions", "path", "shop", "info"]

const CRATE: = 60079
var main: Node
var data: = {}
var chosen: = 0
var tab: = "missions"
var path_skill: = ""
var ware: = -1
var buttons: = {}
var _timers: Array = []
var _got_at: = 0.0
var _scrolls: = {}

func _ready() -> void :
	visible = false
	z_index = 85
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func on_message(msg: Dictionary) -> void :
	data = msg
	_got_at = Time.get_ticks_msec() / 1000.0
	if int(msg.get("open", 0)) == 1 and not visible:
		_scrolls.clear()
	if int(msg.get("open", 0)) == 1 or visible:
		var offers: Array = data.get("offers", [])
		chosen = clampi(chosen, 0, maxi(0, offers.size() - 1))
		_build()
		_place()
		show()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void :
	hide()
	_send("grind close")

func _place() -> void :
	var fit: = minf(US.s, minf((get_viewport_rect().size.x - 16) / SIZE.x, (get_viewport_rect().size.y - 16) / SIZE.y))
	scale = Vector2(fit, fit)
	position = ((get_viewport_rect().size - SIZE * fit) * 0.5).round()

func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void :
	if not visible:
		return
	var gone: = Time.get_ticks_msec() / 1000.0 - _got_at
	for t in _timers:
		if is_instance_valid(t[0]):
			t[0].text = left_text(maxf(0.0, float(t[1]) - gone))

static func left_text(secs: float) -> String:
	var s: = int(secs)
	if s <= 0:
		return "Out of time"
	return "%d h %02d m left" % [s / 3600, (s % 3600) / 60] if s >= 3600 else "%d m left" % maxi(1, s / 60)

static func commas(n: int) -> String:
	var s: = str(absi(n))
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

func _send(line: String) -> void :
	if main != null:
		main.net.send_line(line)

static var _textures: = {}
static func _tex(path: String) -> Texture2D:
	if not _textures.has(path):
		var img: Image = Bundle.image(path)
		_textures[path] = ImageTexture.create_from_image(img) if img != null else null
	return _textures[path]

static func item_tex(id: int) -> Texture2D:
	return _tex("res://assets/ui/items/%d.png" % id)

static func skill_tex(skill: String) -> Texture2D:
	return _tex("res://assets/ui/skill_%s.png" % skill)


static func _taken_text(o: Dictionary) -> String:
	match String(o.get("state", "")):
		"done": return "Completed"
		"used": return "Cancelled today"
	return "Taken"

func _tier_name(t: int) -> String:
	var tiers: Array = data.get("tiers", [])
	return String(tiers[t]["name"]) if t >= 0 and t < tiers.size() else ""

func _button(parent: Control, id: String, rect: Rect2, text: String, press: Callable, selected: = false) -> Button:
	var b: = Button.new()
	Polished.button(b, selected)
	b.text = text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = text
	b.pressed.connect(press)
	parent.add_child(b)
	buttons[id] = b
	return b

func _label(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", wrap: = false) -> Label:
	var l: = Win.label("", Rect2(rect.position, Vector2.ONE), colour, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.text = text
	l.size = rect.size
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = text
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(l)
	return l

func _well(parent: Control, rect: Rect2, recessed: = true, selected: = false) -> Panel:
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(selected, recessed))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func _pic(parent: Control, tex: Texture2D, rect: Rect2, k: = 1.0) -> TextureRect:
	var r: = TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var want: = (tex.get_size() * k) if tex != null else rect.size
	want = Vector2(minf(want.x, rect.size.x), minf(want.y, rect.size.y))
	r.position = rect.position + (rect.size - want) * 0.5
	r.size = want
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _bar(parent: Control, rect: Rect2, done: int, total: int) -> void :
	_well(parent, rect)
	var inner: = Rect2(rect.position + Vector2(3, 3), rect.size - Vector2(6, 6))
	var red: = ColorRect.new()
	red.color = Color("5a1210")
	red.position = inner.position
	red.size = inner.size
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(red)
	var green: = ColorRect.new()
	green.color = Color("3b7833")
	green.position = inner.position
	green.size = Vector2(inner.size.x * clampf(float(done) / maxf(1.0, float(total)), 0.0, 1.0), inner.size.y)
	green.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(green)


func _keep_scroll(scroll: ScrollContainer, list: Control, key: String) -> void :
	var bar: = scroll.get_v_scroll_bar()
	bar.max_value = list.get_combined_minimum_size().y
	bar.page = scroll.size.y
	scroll.scroll_vertical = int(_scrolls.get(key, 0))
	bar.value_changed.connect( func(v: float): _scrolls[key] = v)

func _build() -> void :
	for c in get_children():
		c.free()
	buttons.clear()
	_timers.clear()
	Polished.frame(self, SIZE, "The Grindstone", close, FOOT)
	for k in TABS.size():
		var t: String = TABS[k]
		_button(self, "tab_" + t, Rect2(14 + k * 124, 40, 118, 28), t.capitalize(), func(): tab = t;_build.call_deferred(), tab == t)
	var pts: = _label(self, "Points: " + commas(int(data.get("points", 0))), Rect2(SIZE.x - 16 - 220, 46, 220, 20), Polished.GOLD, "b12")
	pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	match tab:
		"path": _path_tab()
		"shop": _shop_tab()
		"info": _info_tab()
		_: _missions_tab()

func _missions_tab() -> void :
	var offers: Array = data.get("offers", [])

	_well(self, Rect2(12, 76, LIST_W + 4, 306))
	var scroll: = ScrollContainer.new()
	scroll.position = Vector2(18, 82)
	scroll.size = Vector2(LIST_W - 8, 294)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	preload("res://groups_ui.gd").style_scroll(scroll)
	var list: = VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	var row_w: = LIST_W - 8 - 16
	for i in offers.size():
		var o: Dictionary = offers[i]
		var row: = Control.new()
		row.custom_minimum_size = Vector2(row_w, ROW_H)
		list.add_child(row)
		var pick: = Button.new()
		Polished.button(pick, i == chosen)
		pick.position = Vector2.ZERO
		pick.size = Vector2(row_w, ROW_H)
		pick.focus_mode = Control.FOCUS_NONE
		pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx: = i
		pick.pressed.connect( func(): chosen = idx;_build.call_deferred())
		row.add_child(pick)
		buttons["offer_%d" % i] = pick
		_well(row, Rect2(5, 5, 42, 37))
		_pic(row, item_tex(int(o["icon"])), Rect2(5, 5, 42, 37))
		var taken: = bool(o.get("taken", false))
		var met: = bool(o.get("met", true))
		var title: = _label(row, String(o["text"]), Rect2(54, 5, row_w - 54 - 38, 18), MUTED if taken else (Polished.GOLD if i == chosen else Polished.ORANGE), "b12")
		var ls: LabelSettings = title.label_settings
		if ls.font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size).x > title.size.x:
			ls.font = Win.UiFont.get_font("p12")
		var sub: = _taken_text(o) if taken else "Level %d  %s  +%s XP" % [int(o["level"]), _tier_name(int(o["tier"])), commas(int(o["xp"]))]
		_label(row, sub, Rect2(54, 25, row_w - 54 - 38, 16), MUTED if taken else (Color.WHITE if met else RED), "p11")
		_pic(row, skill_tex(String(o["skill"])), Rect2(row_w - 34, 11, 26, 26))
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		for c in row.get_children():
			if c is Label:
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if offers.is_empty():
		_label(list, "No missions today.", Rect2(4, 4, row_w, 20), Color.WHITE)
	_keep_scroll(scroll, list, "missions")

	var dx: = LIST_W + 30.0
	var dw: = SIZE.x - dx - 14
	if chosen < offers.size():
		var o: Dictionary = offers[chosen]
		_well(self, Rect2(dx, 76, 118, 118))
		_pic(self, item_tex(int(o["icon"])), Rect2(dx + 3, 79, 112, 112), 3.0)
		var cx: = dx + 130
		_label(self, _tier_name(int(o["tier"])), Rect2(cx, 80, dw - 130, 20), Polished.GOLD, "b12")
		_pic(self, skill_tex(String(o["skill"])), Rect2(cx, 102, 26, 26))
		var met: = bool(o.get("met", true))
		_label(self, "Level %d" % int(o["level"]), Rect2(cx + 32, 107, dw - 162, 18), GREEN if met else RED, "p11")
		_label(self, "%d hours once taken" % int(data.get("hours", 24)), Rect2(cx, 134, dw - 130, 36), Color.WHITE, "p11", true)
		_label(self, String(o["text"]) + " anywhere. You keep what you make.", Rect2(dx, 200, dw, 36), Color.WHITE, "p12", true)
		_label(self, "Reward", Rect2(dx, 236, dw, 18), Polished.ORANGE, "b12")
		var skill: = String(o["skill"])
		_well(self, Rect2(dx, 254, 42, 37))
		_pic(self, skill_tex(skill), Rect2(dx, 254, 42, 37))
		_label(self, "+%s %s XP" % [commas(int(o["xp"])), skill.capitalize()], Rect2(dx + 48, 253, dw / 2 - 52, 40), Color.WHITE, "p12", true)
		var crate: = _crate_icon(skill)
		_well(self, Rect2(dx + dw / 2, 254, 42, 37))
		_pic(self, item_tex(CRATE), Rect2(dx + dw / 2, 254, 42, 37))
		_label(self, "Supply crate", Rect2(dx + dw / 2 + 50, 264, dw / 2 - 50, 18), Color.WHITE)
		if crate > 0:
			_label(self, "%d points, and a chance at the pet" % int(o["points"]), Rect2(dx, 296, dw, 18), Color.WHITE, "p11")
		else:
			_label(self, "%d points" % int(o["points"]), Rect2(dx, 296, dw, 18), Color.WHITE, "p11")
		var taken: = bool(o.get("taken", false))
		var idx: = int(o["index"])
		if bool(o.get("swap", false)) and not taken:
			var sc: = int(data.get("swapCost", 0))
			var sw: = _button(self, "swap", Rect2(dx, 318, dw, 26), "Reroll task" if sc == 0 else "Reroll task (%s coins)" % commas(sc), func(): _send("grind swap %d" % idx))
			sw.tooltip_text = "Another %s mission of this tier" % String(o["skill"]).capitalize()
		var take: = _button(self, "take", Rect2(dx, 350, dw, 30), _taken_text(o) if taken else "Take mission", func(): _send("grind take %d" % idx), not taken)
		take.disabled = taken

	var sy: = 394.0
	_label(self, "Your missions", Rect2(16, sy, 300, 18), Polished.ORANGE, "b12")
	var today: = _label(self, "Done today %d / %d" % [int(data.get("today", 0)), int(data.get("cap", 0))], Rect2(SIZE.x - 16 - 260, sy, 260, 18), Color.WHITE, "p11")
	today.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var active: Array = data.get("active", [])
	var held: = maxi(1, int(data.get("held", 2)))
	var cw: = (SIZE.x - 24 - (held - 1) * 8) / held
	for k in held:
		var mx: = 12 + k * (cw + 8)
		var my: = sy + 20
		var a: Dictionary = {}
		for x in active:
			if int(x["slot"]) == k:
				a = x
		_well(self, Rect2(mx, my, cw, 88), false)
		if a.is_empty():
			_label(self, "Empty: take a mission from the board.", Rect2(mx + 12, my + 34, cw - 24, 18), MUTED, "p11")
			continue
		_well(self, Rect2(mx + 6, my + 6, 42, 37))
		_pic(self, item_tex(int(a["icon"])), Rect2(mx + 6, my + 6, 42, 37))
		_label(self, String(a["text"]), Rect2(mx + 56, my + 6, cw - 56 - 70, 34), Polished.ORANGE, "p11", true)
		var slot: = int(a["slot"])
		var c: = _button(self, "cancel_%d" % slot, Rect2(mx + cw - 66, my + 6, 60, 22), "Cancel", func(): _send("grind cancel %d" % slot))
		c.add_theme_font_size_override("font_size", 13)
		c.tooltip_text = "Cancel this mission (your streak starts again)"
		var t: = _label(self, left_text(float(a.get("left", 0))), Rect2(mx + 56, my + 40, cw - 62, 16), Color.WHITE, "p11")
		_timers.append([t, float(a.get("left", 0))])
		_bar(self, Rect2(mx + 8, my + 64, cw - 16 - 126, 16), int(a["n"]), int(a["count"]))
		var n: = _label(self, "%s / %s" % [commas(int(a["n"])), commas(int(a["count"]))], Rect2(mx + cw - 126, my + 63, 118, 18), Color.WHITE, "p11")
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var streak: = int(data.get("streak", 0))
	_label(self, "Streak: %d in a row" % streak if streak > 0 else "Finish missions in a row for a streak.", Rect2(16, FOOT + 14, 300, 18), MUTED, "p11")
	var cost: = int(data.get("reroll", 0))
	_button(self, "reroll", Rect2(SIZE.x - 14 - 200, FOOT + 8, 200, 30), ("New board (%d free left)" % int(data.get("freeLeft", 0))) if cost == 0 else "New board (%s coins)" % commas(cost), func(): _send("grind reroll"))



func _crate_icon(skill: String) -> int:
	var c: Dictionary = data.get("crates", {}).get(skill, {})
	return int(c.get("pet", 0))

func _skills() -> Array:
	var out: = []
	for k in data.get("done", {}).keys():
		out.append(String(k))
	return out


func _path_tab() -> void :
	var skills: = _skills()
	if skills.is_empty():
		return
	if path_skill == "" or not skills.has(path_skill):
		path_skill = skills[0]
	var steps: Array = data.get("path", [])
	var last: = 1
	for st in steps:
		last = maxi(last, int(st["at"]))
	var done_all: Dictionary = data.get("done", {})
	var cw: = 48.0
	var x0: = (SIZE.x - (skills.size() * cw + (skills.size() - 1) * 3)) / 2.0
	for i in skills.size():
		var sk: String = skills[i]
		var n: = int(done_all.get(sk, 0))
		var b: = _button(self, "path_" + sk, Rect2(x0 + i * (cw + 3), 76, cw, 52), "", func(): path_skill = sk;_build.call_deferred(), sk == path_skill)
		b.tooltip_text = "%s: %d missions" % [sk.capitalize(), n]
		_pic(self, skill_tex(sk), Rect2(x0 + i * (cw + 3), 78, cw, 26))
		var l: = _label(self, str(n), Rect2(x0 + i * (cw + 3), 104, cw, 16), Polished.GOLD if sk == path_skill else Color.WHITE, "p11")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar(self, Rect2(x0 + i * (cw + 3) + 5, 119, cw - 10, 7), mini(n, last), last)
	var done: = int(done_all.get(path_skill, 0))
	_label(self, "%s path" % path_skill.capitalize(), Rect2(16, 140, 400, 20), Polished.GOLD, "b12")
	var dn: = _label(self, "%d mission%s done" % [done, "" if done == 1 else "s"], Rect2(SIZE.x - 16 - 300, 142, 300, 18), Color.WHITE, "p12")
	dn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var nw: = 68.0
	var gap: = 7.0
	var tx0: = (SIZE.x - (steps.size() * nw + (steps.size() - 1) * gap)) / 2.0
	var ty: = 186.0
	var next: Dictionary = {}
	for i in steps.size():
		var st: Dictionary = steps[i]
		var at: = int(st["at"])
		var got: = done >= at
		if not got and next.is_empty():
			next = st
		var x: = tx0 + i * (nw + gap)
		if i > 0:
			var line: = ColorRect.new()
			line.color = Color("3b7833") if got else Color("5a1210")
			line.position = Vector2(x - gap, ty + nw / 2 - 2)
			line.size = Vector2(gap, 4)
			add_child(line)
		var is_next: = next == st
		_well(self, Rect2(x, ty, nw, nw), not got and not is_next, is_next)
		var pic: = _pic(self, _step_tex(st), Rect2(x, ty + 2, nw, nw - 18), 1.0)
		if not got and not is_next:
			pic.modulate = Color(0.45, 0.45, 0.45)
		if got:
			var c: = _label(self, "Claimed", Rect2(x, ty + nw - 18, nw, 16), GREEN, "p11")
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var n: = _label(self, str(at), Rect2(x, ty - 22, nw, 20), Polished.GOLD if is_next else (Color.WHITE if got else MUTED), "b12")
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var w: = _label(self, _step_text(st), Rect2(x - 5, ty + nw + 6, nw + 10, 32), Color.WHITE if got or is_next else MUTED, "p11", true)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var py: = 310.0
	_well(self, Rect2(12, py, SIZE.x - 24, 112), false)
	if next.is_empty():
		_label(self, "Every step of the %s path is claimed." % path_skill.capitalize(), Rect2(28, py + 44, SIZE.x - 56, 20), Polished.GOLD, "b12")
	else:
		_well(self, Rect2(24, py + 12, 88, 88))
		_pic(self, _step_tex(next), Rect2(24, py + 12, 88, 88), 2.0)
		_label(self, "Next: %s at %d missions" % [_step_text(next).to_lower(), int(next["at"])], Rect2(124, py + 14, SIZE.x - 24 - 136, 20), Polished.GOLD, "b12")
		var left: = int(next["at"]) - done
		_label(self, "%d more %s mission%s to go" % [left, path_skill.capitalize(), "" if left == 1 else "s"], Rect2(124, py + 36, SIZE.x - 24 - 136, 18), Color.WHITE, "p11")
		_label(self, _step_long(next), Rect2(124, py + 56, SIZE.x - 24 - 136, 32), Color.WHITE, "p11", true)
		var prev: = 0
		for st in steps:
			if int(st["at"]) < int(next["at"]):
				prev = int(st["at"])
		_bar(self, Rect2(124, py + 90, 300, 14), done - prev, int(next["at"]) - prev)

	var show: Array = data.get("crates", {}).get(path_skill, {}).get("show", [])
	_label(self, "A %s crate can hold, for example:" % path_skill.capitalize(), Rect2(16, 432, SIZE.x - 32, 18), Polished.ORANGE, "b12")
	for k in show.size():
		_well(self, Rect2(16 + k * 52, 452, 46, 42))
		_pic(self, item_tex(int(show[k])), Rect2(16 + k * 52, 452, 46, 42))
	var tx: = 16 + maxi(1, show.size()) * 52 + 12
	_label(self, "Better tiers roll more and better loot.", Rect2(tx, 456, SIZE.x - tx - 16, 18), Color.WHITE, "p11")
	_label(self, "Rewards go to your pack, or your bank when full.", Rect2(tx, 474, SIZE.x - tx - 16, 18), Color.WHITE, "p11")

func _step_tex(st: Dictionary) -> Texture2D:
	match String(st["reward"]):
		"crate": return item_tex(CRATE)
		"bigcrate": return item_tex(CRATE)
		"lamp": return item_tex(int(data.get("lamp", 2528)))
		"pet":
			var pet: = _crate_icon(path_skill)
			return item_tex(pet) if pet > 0 else item_tex(CRATE)
		_: return skill_tex(path_skill)

func _title(st: Dictionary) -> String:
	var list: Array = data.get("titles", {}).get(path_skill, [])
	var n: = int(st.get("n", 0))
	return String(list[n]) if n >= 0 and n < list.size() else "a title"

func _step_text(st: Dictionary) -> String:
	match String(st["reward"]):
		"crate": return "Crate"
		"bigcrate": return "Two crates"
		"lamp": return "XP lamp" if int(st.get("n", 1)) <= 1 else "%d XP lamps" % int(st["n"])
		"pet": return "Pet chance x2"
		_: return "Title " + _title(st).trim_prefix("the ")

func _step_long(st: Dictionary) -> String:
	match String(st["reward"]):
		"crate": return "A Skiller supply crate (%s), on top of the mission's own." % path_skill.capitalize()
		"bigcrate": return "Two Skiller supply crates (%s)." % path_skill.capitalize()
		"lamp": return "Rub a lamp for XP in a skill of your choice."
		"pet": return "Every %s crate after this has twice the chance of holding the pet." % path_skill.capitalize()
		_: return "The title \"%s\", worn from the Achievements window." % _title(st)


func _shop_tab() -> void :
	var wares: Array = data.get("shop", [])
	_label(self, "Skilling outfits, bought with points. Each piece works on its own, the set gives more.", Rect2(16, 80, SIZE.x - 32, 18), Color.WHITE, "p11")
	var groups: = []
	for w in wares:
		if not groups.has(String(w["group"])):
			groups.append(String(w["group"]))
	_well(self, Rect2(12, 100, SIZE.x - 24, 6 * 62 + 10))
	var scroll: = ScrollContainer.new()
	scroll.position = Vector2(18, 106)
	scroll.size = Vector2(SIZE.x - 36, 6 * 62 - 2)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	preload("res://groups_ui.gd").style_scroll(scroll)
	var list: = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	var rw: = SIZE.x - 36 - 18
	for g in groups:
		var pieces: = wares.filter( func(w): return String(w["group"]) == g)
		var row: = Control.new()
		row.custom_minimum_size = Vector2(rw, 58)
		list.add_child(row)
		_well(row, Rect2(0, 0, rw, 58), false)
		var sk: = String(pieces[0].get("skill", ""))
		if sk != "":
			_pic(row, skill_tex(sk), Rect2(8, 16, 26, 26))
		else:
			_pic(row, item_tex(int(pieces[0]["item"])), Rect2(4, 12, 36, 32))
		_label(row, g, Rect2(44, 10, 230, 18), Polished.ORANGE, "b12")
		_label(row, String(pieces[0].get("effect", "")), Rect2(44, 27, 238, 31), Color.WHITE, "p11", true)
		for k in pieces.size():
			var w: Dictionary = pieces[k]
			var item: = int(w["item"])
			var bx: = 288 + k * 92
			var b: = _button(row, "ware_%d" % item, Rect2(bx, 6, 46, 46), "", func(): ware = item;_build.call_deferred(), ware == item)
			b.tooltip_text = "%s: %d points" % [String(w["name"]), int(w["price"])]
			_pic(row, item_tex(item), Rect2(bx, 6, 46, 46))
			_label(row, "%d pts" % int(w["price"]), Rect2(bx + 50, 18, 40, 18), Polished.GOLD if ware == item else Color.WHITE, "p11")
	_keep_scroll(scroll, list, "shop")
	var chosen_ware: Dictionary = {}
	for w in wares:
		if int(w["item"]) == ware:
			chosen_ware = w
	if chosen_ware.is_empty():
		_label(self, "Pick a piece to buy it.", Rect2(16, FOOT + 14, 400, 18), MUTED, "p11")
		return
	_well(self, Rect2(14, FOOT + 6, 42, 34))
	_pic(self, item_tex(ware), Rect2(14, FOOT + 6, 42, 34))
	var price: = int(chosen_ware["price"])
	var afford: = int(data.get("points", 0)) >= price
	_label(self, "%s: %d points" % [String(chosen_ware["name"]), price], Rect2(64, FOOT + 14, 400, 18), Color.WHITE if afford else RED, "p12")
	var item_id: = ware
	var b: = _button(self, "buy", Rect2(SIZE.x - 14 - 150, FOOT + 8, 150, 30), "Buy" if afford else "Not enough points", func(): _send("grind buy %d" % item_id), afford)
	b.disabled = not afford


func _info_tab() -> void :
	var steps: = [
		[1515, "Take a mission", "Pick one from today's board. Hold %d at once." % int(data.get("held", 2))], 
		[1359, "Do the work", "Anywhere in the world. Only what you make after taking it counts."], 
		[CRATE, "Get rewarded", "Bonus XP, points and a Skiller supply crate to open when you like."], 
		[10939, "Spend and unlock", "Points buy outfits. Each skill has a path of free rewards."], 
	]
	var cw: = 180.0
	var x0: = (SIZE.x - (4 * cw + 3 * 10)) / 2.0
	for i in steps.size():
		var x: = x0 + i * (cw + 10)
		_well(self, Rect2(x, 80, cw, 200), false)
		var n: = _label(self, str(i + 1), Rect2(x, 88, cw, 20), Polished.GOLD, "b12")
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_well(self, Rect2(x + (cw - 96) / 2, 108, 96, 84))
		_pic(self, item_tex(int(steps[i][0])), Rect2(x + (cw - 96) / 2, 108, 96, 84), 2.0)
		var h: = _label(self, String(steps[i][1]), Rect2(x + 4, 200, cw - 8, 18), Polished.ORANGE, "b12")
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var t: = _label(self, String(steps[i][2]), Rect2(x + 8, 222, cw - 16, 50), Color.WHITE, "p11", true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_well(self, Rect2(12, 294, SIZE.x - 24, 196))
	_label(self, "The rules", Rect2(24, 302, 300, 20), Polished.GOLD, "b12")
	var every: = int(data.get("streakEvery", 10))
	var first: = float(data.get("firstOfDay", 2.0))
	var free: = int(data.get("freeRerolls", 1))
	var rules: = [
		["Missions at once", str(int(data.get("held", 2)))], 
		["Time to finish", "%d hours once taken" % int(data.get("hours", 24))], 
		["Rewarded a day", "%d missions" % int(data.get("cap", 6))], 
		["New board", "Every day at 00:00 UTC"], 
		["Reroll task", "Another mission of its skill and tier: %s coins" % commas(int(data.get("swapCost", 0)))], 
		["New board early", ("%d free every %d hours, then coins" % [free, int(data.get("rerollHours", 6))]) if free > 0 else "Costs coins"], 
		["Streak", "Every %dth in a row: double points" % every], 
		["First mission each day", ("Double points" if is_equal_approx(first, 2.0) else "x%s points" % str(first))], 
	]
	for i in rules.size():
		var col: = i % 2
		var row: = i / 2
		_label(self, String(rules[i][0]), Rect2(24 + col * 384, 328 + row * 38, 360, 16), Polished.ORANGE, "p11")
		_label(self, String(rules[i][1]), Rect2(24 + col * 384, 344 + row * 38, 360, 16), Color.WHITE, "p11")

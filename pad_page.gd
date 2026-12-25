extends Control






const PadBinds: = preload("res://pad_binds.gd")
const Polished: = preload("res://polished_ui.gd")
const Win: = preload("res://osrs_window.gd")
const HEIGHT: = 330.0
const PAD: = Vector2(200, 136)
const PITCH: = 19.0
const TAG_W: = 42.0

const AT: = {"lt": Vector2(44, 4), "lb": Vector2(44, 14), "view": Vector2(84, 46), "ls": Vector2(48, 52), "l3": Vector2(48, 52), "up": Vector2(72, 72), 
	"left": Vector2(62, 82), "right": Vector2(82, 82), "down": Vector2(72, 92), "rt": Vector2(156, 4), "rb": Vector2(156, 14), "start": Vector2(116, 46), 
	"y": Vector2(152, 38), "x": Vector2(138, 52), "b": Vector2(166, 52), "a": Vector2(152, 66), "rs": Vector2(128, 82), "r3": Vector2(128, 82), 
	"home": Vector2(100, 62), "misc": Vector2(100, 46), "touch": Vector2(100, 30), "p1": Vector2(150, 108), "p2": Vector2(160, 120), 
	"p3": Vector2(50, 108), "p4": Vector2(40, 120)}

const ZONES: = [["lt", Rect2(28, -2, 32, 9)], ["rt", Rect2(140, -2, 32, 9)], ["lb", Rect2(22, 9, 46, 8)], ["rb", Rect2(132, 9, 46, 8)], 
	["view", Rect2(77, 42, 14, 8)], ["start", Rect2(109, 42, 14, 8)], ["up", Rect2(67, 67, 10, 10)], ["down", Rect2(67, 87, 10, 10)], 
	["left", Rect2(57, 77, 10, 10)], ["right", Rect2(77, 77, 10, 10)], ["y", Rect2(144, 30, 16, 16)], ["x", Rect2(130, 44, 16, 16)], 
	["b", Rect2(158, 44, 16, 16)], ["a", Rect2(144, 58, 16, 16)], ["l3", Rect2(32, 36, 32, 32)], ["r3", Rect2(112, 66, 32, 32)], 
	["home", Rect2(94, 56, 12, 12)], ["misc", Rect2(95, 42, 10, 9)], ["touch", Rect2(86, 24, 28, 12)], ["p1", Rect2(144, 104, 12, 8)], 
	["p2", Rect2(154, 116, 12, 8)], ["p3", Rect2(44, 104, 12, 8)], ["p4", Rect2(34, 116, 12, 8)]]
const LEFT: = ["lt", "lb", "view", "ls", "l3", "up", "left", "right", "down", "misc", "touch", "p3", "p4"]
const RIGHT: = ["rt", "rb", "start", "y", "x", "b", "a", "rs", "r3", "home", "p1", "p2"]
const TIPS: = {"stick": "Pick what this stick does: Walk, Camera (moves the pointer in cursor mode) or Nothing. Giving it the other stick's job swaps them. Speeds are under Camera and Pointer in menus.", 
	"stick_menu": "The camera stick keeps turning the camera. Toggle cursor mode to move the pointer.", 
	"extra": "Back paddles, Share and the touchpad, on pads that have them. A pad's own app (Steam, Armoury Crate) may keep some for itself.", 
	"same": "You can still walk and fight with a window open: this button does what it does in the Playing set.", 
	"hotbar": "While the hotbar button is held, a button with a slot uses that hotbar slot. Grey ones keep their Playing action. Click to pick a slot, or Playing action to clear it.", 
	"hotbar_held": "This is the button you hold for the hotbar (Hotbar (hold) in the Playing set), so it cannot be a slot."}

var ui
var set_name: = "play"
var hot: = ""
var _pad_at: = Vector2.ZERO
var _col_w: = 0.0
var _hint: Label
var _pad_line: Label
var _pad_name: = "-"
const GamePad: = preload("res://gamepad.gd")


func setup(settings_ui, w: float) -> void :
	ui = settings_ui
	set_name = ui.pad_set
	size = Vector2(w, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_pad_at = Vector2(roundf((w - PAD.x) / 2.0), 52)
	_col_w = (w - PAD.x) / 2.0 - 8.0
	var sw: = 92.0
	var sx: = roundf((w - 3 * sw - 4) / 2.0)
	var held: = PadBinds.layer_button()
	for i in 3:
		var k: String = ["play", "menu", "hotbar"][i]
		var b: Button = ui._plate(self, Rect2(sx + i * (sw + 2), 4, sw, 22), false, set_name == k)
		b.text = ["Playing", "In menus", "Hotbar (%s)" % PadBinds.slot_name(held, style(ui)) if held != "" else "Hotbar"][i]
		ui._small_font(b)
		b.pressed.connect( func():
			ui.pad_set = k
			ui.capture = ""
			ui._refresh())
	var pl_w: = _col_w - TAG_W - 4.0
	for side in [LEFT, RIGHT]:
		for i in side.size():
			var slot: String = side[i]
			var y: float = 36.0 + i * PITCH
			var left: bool = side == LEFT
			var pr: = Rect2(0, y, pl_w, 17) if left else Rect2(w - pl_w, y, pl_w, 17)
			var tr: = Rect2(pl_w + 4, y, TAG_W, 17) if left else Rect2(w - _col_w, y, TAG_W, 17)
			_callout(slot, pr, tr, left)
	_pad_line = ui._label(self, "", Rect2(0, HEIGHT - 38, w, 14), ui.WHITE, "p11", HORIZONTAL_ALIGNMENT_CENTER)
	_pad_line.clip_text = true
	_pad_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_show_pad_name()
	_hint = ui._label(self, "", Rect2(0, HEIGHT - 20, w, 14), Polished.GOLD if waiting() != "" else ui.GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)
	_hint.text = ("Press the pad button for %s (Esc cancels)" % _act_text(waiting())) if waiting() != "" else\
	("Held: a button with a slot uses the hotbar, the rest act as usual" if set_name == "hotbar" else "Click a button, or its box, to choose what it does")
	var art: = Control.new()
	art.position = _pad_at + Vector2(0, -4)
	art.size = PAD + Vector2(0, 8)
	art.mouse_filter = Control.MOUSE_FILTER_STOP
	art.gui_input.connect(_art_input.bind(art))
	art.mouse_exited.connect( func():
		hot = ""
		queue_redraw())
	add_child(art)



func _process(_delta: float) -> void :
	if is_visible_in_tree():
		_show_pad_name()
		queue_redraw()


func _show_pad_name() -> void :
	var d: = _pad()
	var n: = "" if d < 0 else Input.get_joy_name(d)
	if n == _pad_name or _pad_line == null:
		return
	_pad_name = n
	if d < 0:
		_pad_line.text = "No controller found: plug one in, or press a button on it"
		_pad_line.add_theme_color_override("font_color", ui.GREY)
	elif Input.is_joy_known(d):
		_pad_line.text = "In use: " + n
		_pad_line.add_theme_color_override("font_color", ui.WHITE)
	else:
		_pad_line.text = "In use: %s (layout not known: move each stick to check)" % n
		_pad_line.add_theme_color_override("font_color", Polished.GOLD)
	_pad_line.tooltip_text = GamePad.describe(d) if d >= 0 else ""


static func _pad() -> int:
	var pads: = Input.get_connected_joypads()
	if pads.is_empty():
		return -1
	return PadBinds.active_pad if PadBinds.active_pad in pads else int(pads[0])



static func _down(slot: String) -> bool:
	var d: = _pad()
	if d < 0:
		return false
	if slot in ["lt", "rt"]:
		return Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT if slot == "lt" else JOY_AXIS_TRIGGER_RIGHT) > 0.4
	return slot in GamePad.BUTTONS and Input.is_joy_button_pressed(d, GamePad.BUTTONS[slot])


func waiting() -> String:
	return str(ui.capture).trim_prefix("pad:") if str(ui.capture).begins_with("pad:") else ""


static func playstation(settings_ui) -> bool:
	return style(settings_ui) == 1



static func style(settings_ui) -> int:
	return PadBinds.style_for(int(settings_ui._val("pad_prompts")) if settings_ui._val("pad_prompts") != null else 0)


func _act_text(slot: String) -> String:
	if slot in PadBinds.STICKS:
		var job: = PadBinds.raw("play", slot)
		return "Pointer" if job == "stick_camera" and set_name == "menu" else PadBinds.act_name("play", job)
	if set_name == "hotbar":
		if PadBinds.is_fixed("hotbar", slot):
			return PadBinds.act_name("play", "hotbar_layer")
		if PadBinds.raw("hotbar", slot) == PadBinds.SAME:
			return PadBinds.act_name("play", PadBinds.action("play", slot))
	return PadBinds.act_name(set_name, PadBinds.raw(set_name, slot))


func _callout(slot: String, pr: Rect2, tr: Rect2, left: bool) -> void :
	var fixed: = PadBinds.is_fixed(set_name, slot)
	var listening: = waiting() == slot
	var b: Button = ui._plate(self, pr, false, listening)
	b.text = "Press a button" if listening else _act_text(slot)
	b.add_theme_font_override("font", Win.UiFont.get_font("p11"))
	b.add_theme_font_size_override("font_size", 16)
	var a: = PadBinds.raw(set_name, slot)
	var col: Color = Polished.GOLD if listening else (ui.GREY if fixed or a == "none" or (set_name == "hotbar" and a == PadBinds.SAME) else Polished.ORANGE)
	for st in ["font_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, col)
	b.add_theme_color_override("font_hover_color", ui.GREY if fixed else Polished.GOLD)
	if fixed:
		var dim: = ColorRect.new()
		dim.color = Color(0, 0, 0, 0.3)
		dim.position = Vector2(2, 2)
		dim.size = pr.size - Vector2(4, 4)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(dim)
	b.set_meta("pad_slot", slot)
	b.mouse_entered.connect( func():
		hot = slot
		queue_redraw()
		ui._hover({"name": "%s: %s" % [PadBinds.slot_name(slot, style(ui)), _act_text(slot)], "tip": _tip(slot)}, -1))
	b.mouse_exited.connect( func():
		hot = ""
		queue_redraw())
	b.pressed.connect( func():
		if fixed:
			ui.capture_note = TIPS["stick_menu"] if slot in PadBinds.STICKS else\
			("This button holds the hotbar." if set_name == "hotbar" else "This button does what it does in the Playing set.")
			ui._refresh()
		else:
			_open_list(slot, b.get_global_transform() * Vector2(b.size.x * 0.5, b.size.y)))
	if PadBinds.changed(set_name, slot):
		var pip: = ColorRect.new()
		pip.color = Polished.GOLD
		pip.position = Vector2(pr.position.x - 5 if left else pr.end.x + 2, pr.position.y + 6)
		pip.size = Vector2(3, 4)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pip)
	var tag: Label = ui._label(self, PadBinds.slot_name(slot, style(ui)), tr, ui.WHITE, "p11", HORIZONTAL_ALIGNMENT_RIGHT if left else HORIZONTAL_ALIGNMENT_LEFT)
	tag.set_meta("pad_tag", slot)


func _tip(slot: String) -> String:
	if slot in PadBinds.STICKS:
		return TIPS["stick" if set_name == "play" else "stick_menu"]
	if slot in ["misc", "touch", "p1", "p2", "p3", "p4"] and set_name != "hotbar":
		return TIPS["extra"]
	if set_name == "hotbar":
		if PadBinds.is_fixed("hotbar", slot):
			return TIPS["hotbar_held"]
		return TIPS["hotbar"]
	if PadBinds.raw(set_name, slot) == PadBinds.SAME:
		return TIPS["same"]
	return "Click it (or press A on it) for the list of what it can do. Press a button on your pad to find its box."



func press(slot: String) -> void :
	ui.pad_pressed(slot)



func flash(slot: String) -> void :
	if not slot in AT:
		return
	hot = slot
	queue_redraw()
	for n in find_children("*", "Button", false, false):
		if n.get_meta("pad_slot", "") == slot:
			(n as Button).add_theme_color_override("font_color", Polished.GOLD)
			var t: = create_tween()
			t.tween_interval(0.6)
			t.tween_callback( func():
				if is_instance_valid(n):
					(n as Button).remove_theme_color_override("font_color")
					_refresh_colour(n, slot))


func _refresh_colour(b: Button, slot: String) -> void :
	var a: = PadBinds.raw(set_name, slot)
	var fixed: = PadBinds.is_fixed(set_name, slot)
	b.add_theme_color_override("font_color", ui.GREY if fixed or a == "none" or (set_name == "hotbar" and a == PadBinds.SAME) else Polished.ORANGE)
	if hot == slot:
		hot = ""
		queue_redraw()


func _slot_at(p: Vector2) -> String:
	var q: = p - Vector2(0, 4)
	for z in ZONES:
		if (z[1] as Rect2).grow(1).has_point(q):
			return z[0]
	return ""


func _art_input(ev: InputEvent, art: Control) -> void :
	if ev is InputEventMouseMotion:
		var s: = _slot_at(ev.position)
		if s != hot:
			hot = s
			queue_redraw()
			if s != "":
				ui._hover({"name": "%s: %s" % [PadBinds.slot_name(s, style(ui)), _act_text(s)], "tip": _tip(s)}, -1)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var s2: = _slot_at(ev.position)
		art.accept_event()
		if s2 == "":
			return
		if PadBinds.is_fixed(set_name, s2):
			ui.capture_note = TIPS["stick_menu"] if s2 in PadBinds.STICKS else\
			("This button holds the hotbar." if set_name == "hotbar" else "This button does what it does in the Playing set.")
			ui._refresh()
		else:
			_open_list(s2, art.get_global_transform() * ev.position)



func _open_list(slot: String, at_global: Vector2) -> void :
	var list: = ChooseList.new()
	list.rows = PadBinds.acts(set_name, slot).duplicate()
	list.current = PadBinds.raw(set_name, slot)
	list.picked.connect( func(a: String):
		var had: = ""
		for s in PadBinds.SLOTS:
			if s[0] != slot and (s[0] in PadBinds.STICKS) == (slot in PadBinds.STICKS) and PadBinds.raw(set_name, s[0]) == a and a != PadBinds.SAME and a != "none":
				had = s[0]
		PadBinds.put(set_name, slot, a)
		ui.capture_note = "" if had == "" else "%s had %s: it is now %s." % [PadBinds.slot_name(had, style(ui)), PadBinds.act_name(set_name, a), _act_text(had)]
		ui._refresh())
	ui.add_child(list)
	list.open_at(ui.get_global_transform().affine_inverse() * at_global, ui.size)


func _draw() -> void :
	var font: = Win.UiFont.get_font("p11")
	for side in [LEFT, RIGHT]:
		for i in side.size():
			var slot: String = side[i]
			var y: float = 36.0 + i * PITCH + 8.0
			var left: bool = side == LEFT
			var from: = Vector2(_col_w, y) if left else Vector2(size.x - _col_w, y)
			var bend: = from + Vector2(6 if left else -6, 0)
			var lit: = hot == slot or waiting() == slot
			var col: = Polished.GOLD if lit else Color(0, 0, 0, 0.55)
			draw_line(from, bend, col, 1.0)
			draw_line(bend, _pad_at + AT[slot], col, 1.0)
	_draw_pad(font)


func _lit(slot: String) -> bool:
	return hot == slot or waiting() == slot or _down(slot)


func _draw_pad(font: Font) -> void :
	var o: = _pad_at
	var stone: = Color("5e5240")
	var light: = Color("6e614b")
	var shade: = Color("4a4033")
	var deep: = Color("2b241b")
	var cap: = Color("3e3529")
	var gold: = Color("d4ad40")
	var gold_hi: = Color("f0d070")
	for s in [["lt", Rect2(28, -2, 32, 9)], ["rt", Rect2(140, -2, 32, 9)], ["lb", Rect2(22, 9, 46, 8)], ["rb", Rect2(132, 9, 46, 8)]]:
		var r: Rect2 = s[1]
		draw_rect(Rect2(o + r.position - Vector2.ONE, r.size + Vector2(2, 2)), Color.BLACK)
		draw_rect(Rect2(o + r.position, r.size), gold if _lit(s[0]) else shade)
		draw_rect(Rect2(o + r.position, Vector2(r.size.x, 2)), gold_hi if _lit(s[0]) else light)
	var body: = _body(o)
	var outline: = body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, Color.BLACK, 3.0)
	draw_colored_polygon(body, stone)

	for band in [[Rect2(o.x - 4, o.y, PAD.x + 8, 28), light], [Rect2(o.x - 4, o.y + 92, PAD.x + 8, 60), shade]]:
		var r: Rect2 = band[0]
		var box: = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		for part in Geometry2D.intersect_polygons(body, box):
			draw_colored_polygon(part, band[1])
	draw_polyline(outline, Color.BLACK, 1.0)
	for s in [["view", Vector2(84, 46)], ["start", Vector2(116, 46)]]:
		draw_rect(Rect2(o + s[1] - Vector2(7, 4), Vector2(14, 8)), Color.BLACK)
		draw_rect(Rect2(o + s[1] - Vector2(6, 3), Vector2(12, 6)), gold if _lit(s[0]) else deep)
	var pd: = _pad()
	for s in [[["ls", "l3"], Vector2(48, 52), [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]], [["rs", "r3"], Vector2(128, 82), [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]]]:
		var tilt: = Vector2(Input.get_joy_axis(pd, s[2][0]), Input.get_joy_axis(pd, s[2][1])) if pd >= 0 else Vector2.ZERO
		var on: bool = _lit(s[0][0]) or _lit(s[0][1]) or tilt.length() > 0.3
		var c: Vector2 = o + s[1]
		draw_circle(c, 16, Color.BLACK)
		draw_circle(c, 15, deep)
		c += (tilt.limit_length(1.0) * 5.0).round()
		draw_circle(c, 10, gold if on else cap)
		draw_circle(c + Vector2(-1, -2), 7, gold_hi if on else stone)

	draw_circle(o + AT["home"], 5, Color.BLACK)
	draw_circle(o + AT["home"], 4, gold if _lit("home") else cap)
	draw_circle(o + AT["misc"], 3, Color.BLACK)
	draw_circle(o + AT["misc"], 2, gold if _lit("misc") else deep)
	draw_rect(Rect2(o + Vector2(87, 25), Vector2(26, 10)), Color.BLACK)
	draw_rect(Rect2(o + Vector2(88, 26), Vector2(24, 8)), gold if _lit("touch") else shade)
	for pk in ["p1", "p2", "p3", "p4"]:
		var pr: = Rect2(o + AT[pk] - Vector2(5, 3), Vector2(10, 6))
		draw_rect(pr, gold if _lit(pk) else Color(0, 0, 0, 0.35))
		draw_rect(pr, Color.BLACK, false, 1.0)
	var d: = o + Vector2(72, 82)
	draw_rect(Rect2(d - Vector2(16, 6), Vector2(32, 12)), Color.BLACK)
	draw_rect(Rect2(d - Vector2(6, 16), Vector2(12, 32)), Color.BLACK)
	draw_rect(Rect2(d - Vector2(15, 5), Vector2(30, 10)), deep)
	draw_rect(Rect2(d - Vector2(5, 15), Vector2(10, 30)), deep)
	for s in [["up", Vector2(0, -10)], ["down", Vector2(0, 10)], ["left", Vector2(-10, 0)], ["right", Vector2(10, 0)]]:
		draw_rect(Rect2(d + s[1] - Vector2(4, 4), Vector2(8, 8)), gold if _lit(s[0]) else cap)
	var look: = style(ui)
	var ps: = look == 1
	var face: = {"y": [Color("c9a02e"), Color("3c8a6e")], "x": [Color("2a5aa8"), Color("b0608a")], "b": [Color("a8322a"), Color("a8322a")], "a": [Color("3c8a2e"), Color("2a5aa8")]}
	for id in ["y", "x", "b", "a"]:
		var c: Vector2 = o + AT[id]
		var on: = _lit(id)
		var col: Color = face[id][1 if ps else 0] if look != 2 else Color.WHITE
		draw_circle(c, 8, Color.BLACK)
		draw_circle(c, 7, gold if on else (deep if ps or look == 2 else col))
		var ink: = Color.BLACK if on else col
		if ps:
			match id:
				"y": draw_polyline(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 3), c + Vector2(-4, 3), c + Vector2(0, -4)]), ink, 1.5)
				"x": draw_rect(Rect2(c - Vector2(3.5, 3.5), Vector2(7, 7)), ink, false, 1.5)
				"b": draw_arc(c, 3.8, 0, TAU, 16, ink, 1.5)
				"a":
					draw_line(c + Vector2(-3.5, -3.5), c + Vector2(3.5, 3.5), ink, 1.5)
					draw_line(c + Vector2(3.5, -3.5), c + Vector2(-3.5, 3.5), ink, 1.5)
		else:
			var t: String = PadBinds.slot_name(id, look)
			var tw: = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var base: = c + Vector2( - tw / 2.0, font.get_ascent(16) / 2.0 - 1)
			if not on:
				draw_string(font, base + Vector2.ONE, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
			draw_string(font, base, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK if on else Color.WHITE)



func _body(o: Vector2) -> PackedVector2Array:
	var pts: = PackedVector2Array()
	var path: = [[Vector2(40, 18)], [Vector2(160, 18)], [Vector2(194, 18), Vector2(197, 58)], [Vector2(201, 116), Vector2(184, 128)], 
		[Vector2(166, 140), Vector2(152, 118)], [Vector2(140, 102)], [Vector2(60, 102)], [Vector2(48, 118)], [Vector2(34, 140), Vector2(16, 128)], 
		[Vector2(-1, 116), Vector2(3, 58)], [Vector2(6, 18), Vector2(40, 18)]]
	var at: Vector2 = path[0][0]
	pts.append(o + at)
	for seg in path.slice(1):
		if seg.size() == 1:
			at = seg[0]
			pts.append(o + at)
		else:
			for k in range(1, 9):
				var t: = k / 8.0
				var p: Vector2 = at.lerp(seg[0], t).lerp(seg[0].lerp(seg[1], t), t)
				pts.append(o + p)
			at = seg[1]
	pts.remove_at(pts.size() - 1)
	return pts



class ChooseList extends Control:
	signal picked(action: String)
	const ROW: = 15.0
	const HEAD: = 19.0
	var rows: Array = []
	var current: = ""
	var _box: = Rect2()
	var _hot: = -1
	var _font: Font
	var _col_w: = 0.0
	var _per: = 1

	func _ready() -> void :
		add_to_group("pad_snap")
		add_to_group("pad_modal")

	func _row_rect(i: int) -> Rect2:
		return Rect2(_box.position + Vector2(1 + floori(i / float(_per)) * _col_w, HEAD + (i % _per) * ROW), Vector2(_col_w - 2, ROW))

	func pad_snap_rects() -> Array:
		var out: Array = []
		var to_screen: = get_global_transform_with_canvas()
		for i in rows.size():
			out.append({"rect": to_screen * _row_rect(i)})
		return out

	func open_at(at: Vector2, area: Vector2) -> void :
		_font = preload("res://ui_font.gd").get_font("b12")
		var title: = _font.get_string_size("Choose Option", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 8.0
		var widest: = 0.0
		for r in rows:
			widest = maxf(widest, _font.get_string_size(str(r[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
		var fit: = maxi(1, floori((area.y - HEAD - 3.0) / ROW))
		var cols: = ceili(rows.size() / float(fit))
		_per = ceili(rows.size() / float(cols))
		_col_w = widest + 12.0
		var w: = maxf(title, _col_w * cols)
		_col_w = w / cols
		var h: = HEAD + ROW * _per + 3.0
		_box = Rect2(Vector2(clampf(at.x - w * 0.5, 0.0, maxf(0.0, area.x - w)), clampf(at.y, 0.0, maxf(0.0, area.y - h))).floor(), Vector2(w, h))
		position = Vector2.ZERO
		size = area
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		queue_redraw()

	func _row_at(p: Vector2) -> int:
		for i in rows.size():
			if _row_rect(i).has_point(p):
				return i
		return -1

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseMotion:
			var i: = _row_at(ev.position)
			if i != _hot:
				_hot = i
				queue_redraw()
		elif ev is InputEventMouseButton and ev.pressed:
			accept_event()
			var i2: = _row_at(ev.position)
			queue_free()
			if i2 >= 0 and ev.button_index == MOUSE_BUTTON_LEFT:
				picked.emit(str(rows[i2][0]))

	func _draw() -> void :
		var menu_bg: = Color("5d5447")
		draw_rect(_box, menu_bg)
		draw_rect(Rect2(_box.position + Vector2(1, 1), Vector2(_box.size.x - 2, 16)), Color.BLACK)
		draw_rect(Rect2(_box.position + Vector2(1, HEAD - 1), _box.size - Vector2(2, HEAD)), Color.BLACK, false, 1.0)
		var asc: = _font.get_ascent(16)
		draw_string(_font, _box.position + Vector2(3, 1 + asc - 1), "Choose Option", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, menu_bg)
		for i in rows.size():
			var p: = _row_rect(i).position + Vector2(3, asc - 2)
			var col: = Color(1, 1, 0) if i == _hot else (Color("ff981f") if str(rows[i][0]) == current else Color.WHITE)
			draw_string(_font, p + Vector2.ONE, str(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
			draw_string(_font, p, str(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)

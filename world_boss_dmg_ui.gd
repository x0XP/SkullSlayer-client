extends Control





const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Orbs: = preload("res://orbs.gd")
const Layout: = preload("res://ui_layout.gd")
const LootTracker: = preload("res://loot_tracker_ui.gd")
const WIDTH: = 228.0
const PAD: = 4.0
const NAME_W: = 128.0
const DMG_W: = 50.0
const DPS_W: = 38.0
const MAX_ROWS: = 12
const HEAD_LINES: = 2
const LINE_MAX: = 20.0
const TITLE: = Color("ff981f")
const SLAIN: = Color8(120, 220, 110)
const TEXT: = Color8(255, 235, 200)
const ME: = Color("ffff00")
const MUTED: = Color8(190, 180, 150)

var msg: = {}
var _back: Panel
var _title: Label
var _total: Label
var _heads: Array = []
var _rows: Array = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = Panel.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: = StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.08, 0.06, 0.72)
	box.border_color = Color(0.32, 0.27, 0.18, 0.9)
	box.set_border_width_all(1)
	_back.add_theme_stylebox_override("panel", box)
	add_child(_back)
	_title = _label(TITLE, HORIZONTAL_ALIGNMENT_LEFT)
	_total = _label(TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	for t in ["Damage", "DPS"]:
		var h: = _label(MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		h.text = t
		_heads.append(h)
	for _i in MAX_ROWS:
		_rows.append([_label(TEXT, HORIZONTAL_ALIGNMENT_LEFT), _label(TEXT, HORIZONTAL_ALIGNMENT_RIGHT), _label(MUTED, HORIZONTAL_ALIGNMENT_RIGHT)])
	visible = false


func _k() -> float:
	return US.overlay()


func _label(colour: Color, align: int) -> Label:
	var l: = UiStyle.label("", "caption", colour, _k())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(l)
	return l



func box_size() -> Vector2:
	return Vector2(WIDTH, LINE_MAX * (HEAD_LINES + MAX_ROWS) + PAD * 2.0) * _k()



static func home(vp: Vector2) -> Vector2:
	var block: Vector2 = Orbs.BLOCK * US.s
	var map: Vector2 = (Layout.placed.get("orbs", Rect2(Orbs.home(vp), block)) as Rect2).position
	var right: = minf(map.x + block.x, vp.x - LootTracker.STRIP_W - 8.0)
	return Vector2(maxf(right - WIDTH * US.overlay(), 0.0), map.y + block.y + 22.0 * US.s)



func on_wbdmg(m: Dictionary) -> void :
	msg = {} if m.has("off") else m
	_refresh()


static func number(v: int) -> String:
	var s: = str(absi(v))
	var out: = ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if v < 0 else "") + s + out



func state_text() -> String:
	if msg.is_empty():
		return ""
	var t: = PackedStringArray([_title.text + " | " + _total.text])
	for r in _rows:
		if (r[0] as Label).visible:
			t.append("%s %s %s" % [(r[0] as Label).text, (r[1] as Label).text, (r[2] as Label).text])
	return "\n".join(t)


func _refresh() -> void :
	visible = not msg.is_empty()
	if msg.is_empty():
		return
	var k: = _k()
	var line: = _title.get_line_height() + _title.get_theme_constant("line_spacing")
	var inner: = (WIDTH - PAD * 2.0) * k
	var ended: = int(msg.get("end", 0)) == 1
	_title.text = str(msg.get("boss", "World boss")) + (" (slain)" if ended else "")
	_title.add_theme_color_override("font_color", SLAIN if ended else TITLE)
	_title.position = Vector2(PAD * k, PAD * k)
	_title.size = Vector2(inner, line)
	var y: = PAD * k + line
	var x_dmg: = (PAD + NAME_W + DMG_W) * k
	var x_dps: = (PAD + NAME_W + DMG_W + DPS_W) * k
	_total.text = "Total " + number(int(msg.get("tot", 0)))
	_total.position = Vector2(PAD * k, y)
	_total.size = Vector2(NAME_W * k, line)
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	(_heads[0] as Label).position = Vector2(x_dmg - DMG_W * k, y)
	(_heads[0] as Label).size = Vector2(DMG_W * k, line)
	(_heads[1] as Label).position = Vector2(x_dps - DPS_W * k, y)
	(_heads[1] as Label).size = Vector2(DPS_W * k, line)
	y += line
	var rows: Array = msg.get("rows", [])
	var me: = int(msg.get("me", -1))
	var lines: Array = []
	for i in rows.size():
		lines.append([i + 1, rows[i], i == me])
	if me >= rows.size() and msg.has("mine"):
		lines.append([-1, [], false])
		lines.append([me + 1, msg["mine"], true])
	for i in MAX_ROWS:
		var r: Array = _rows[i]
		var has: = i < lines.size()
		for l in r:
			(l as Label).visible = has
		if not has:
			continue
		var ln: Array = lines[i]
		if int(ln[0]) < 0:
			(r[0] as Label).text = "..."
			(r[1] as Label).text = ""
			(r[2] as Label).text = ""
		else:
			var row: Array = ln[1]
			(r[0] as Label).text = "%d. %s" % [int(ln[0]), str(row[0])]
			(r[1] as Label).text = number(int(row[1]))
			(r[2] as Label).text = "%.1f" % float(row[2])
		var col: Color = ME if bool(ln[2]) else TEXT
		(r[0] as Label).add_theme_color_override("font_color", col)
		(r[1] as Label).add_theme_color_override("font_color", col)
		(r[2] as Label).add_theme_color_override("font_color", ME if bool(ln[2]) else MUTED)
		(r[0] as Label).position = Vector2(PAD * k, y)
		(r[0] as Label).size = Vector2(NAME_W * k, line)
		(r[1] as Label).position = Vector2(x_dmg - DMG_W * k, y)
		(r[1] as Label).size = Vector2(DMG_W * k, line)
		(r[2] as Label).position = Vector2(x_dps - DPS_W * k, y)
		(r[2] as Label).size = Vector2(DPS_W * k, line)
		y += line
	_back.size = Vector2(WIDTH * k, y + PAD * k)
	size = _back.size

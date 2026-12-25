extends Control




signal refresh_wanted

const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const MOD: = "mod_farm_timers"
const WIDTH: = 245.0
const TIME_W: = 70.0
const ROW: = 18.0
const MAX_ROWS: = 10
const PAD: = 4.0
const ASK_EVERY: = 15.0
const GOOD: = Color8(120, 220, 110)
const BAD: = Color8(240, 110, 90)
const TEXT: = Color8(255, 235, 200)
const DIM: = Color8(190, 175, 150)

var side: Node
var icon: = Callable()
var _rows: Array = []
var _clock_gap: = 0
var _ask: = 1.0
var _tick: = 0.0
var _back: Panel
var _lines: Array = []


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
	for _i in MAX_ROWS:
		var pic: = TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var a: = _label(TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		var b: = _label(DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		add_child(pic)
		add_child(a)
		add_child(b)
		_lines.append([pic, a, b])
	_layout()
	visible = false



func _k() -> float:
	return US.overlay()


func _label(colour: Color, align: HorizontalAlignment) -> Label:
	var l: = UiStyle.label("", "caption", colour, _k())
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func box_size() -> Vector2:
	return Vector2(WIDTH, ROW * MAX_ROWS + PAD * 2.0) * _k()


static func home(vp: Vector2) -> Vector2:
	return Vector2(12.0, vp.y * 0.26)


func _layout() -> void :
	var k: = _k()
	var w: = WIDTH * k
	_back.size = Vector2(w, (ROW * mini(_rows.size(), MAX_ROWS) + PAD * 2.0) * k)
	for i in MAX_ROWS:
		var y: = (PAD + ROW * i) * k
		var line: Array = _lines[i]
		line[0].position = Vector2(PAD * k, y)
		line[0].size = Vector2(ROW, ROW) * k
		line[1].position = Vector2((PAD + ROW + 3.0) * k, y)
		line[1].size = Vector2(WIDTH - TIME_W - ROW - PAD * 2.0 - 5.0, ROW) * k
		line[2].position = Vector2((WIDTH - TIME_W - PAD) * k, y)
		line[2].size = Vector2(TIME_W, ROW) * k



func on_timers(msg: Dictionary) -> void :
	_clock_gap = int(msg.get("now", 0)) - int(Time.get_unix_time_from_system())
	_rows = msg.get("list", [])
	_rows.sort_custom( func(a, b): return _rank(a) < _rank(b))
	_draw_rows()


func _now() -> int:
	return int(Time.get_unix_time_from_system()) + _clock_gap



func _rank(r: Array) -> int:
	match String(r[3]):
		"sick":
			return -2000000000 + int(r[4])
		"dead":
			return -1500000000
		"ready":
			return -1000000000
	return int(r[4])


static func clock(seconds: int) -> String:
	if seconds >= 86400:
		return "%dd %02dh" % [seconds / 86400, seconds % 86400 / 3600]
	if seconds >= 3600:
		return "%dh %02dm" % [seconds / 3600, seconds % 3600 / 60]
	if seconds >= 60:
		return "%dm %02ds" % [seconds / 60, seconds % 60]
	return "%ds" % max(seconds, 0)


func _draw_rows() -> void :
	var on: bool = preload("res://mods.gd").on(side, MOD)
	visible = on and not _rows.is_empty()
	if not visible:
		return
	_layout()
	var now: = _now()
	for i in MAX_ROWS:
		var pic: TextureRect = _lines[i][0]
		var a: Label = _lines[i][1]
		var b: Label = _lines[i][2]
		if i >= _rows.size():
			pic.texture = null
			a.text = ""
			b.text = ""
			continue
		var r: Array = _rows[i]
		pic.texture = icon.call(int(r[6])) if icon.is_valid() and r.size() > 6 else null
		a.text = _fit(a, "%s, %s" % [String(r[2]).capitalize(), String(r[1])])
		match String(r[3]):
			"ready":
				b.text = "Ready"
				b.add_theme_color_override("font_color", GOOD)
			"dead":
				b.text = "Dead"
				b.add_theme_color_override("font_color", BAD)
			"sick":
				b.text = clock(int(r[4]) - now)
				b.add_theme_color_override("font_color", BAD)
			_:
				var left: = int(r[4]) - now
				b.text = clock(left) if left > 0 else "Ready"
				b.add_theme_color_override("font_color", DIM if left > 0 else GOOD)



func _fit(l: Label, text: String) -> String:
	var font: Font = l.get_theme_font("font")
	var px: int = l.get_theme_font_size("font_size")
	var room: = l.size.x
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room:
		return text
	while text.length() > 1 and font.get_string_size(text + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		text = text.left(text.length() - 1)
	return text + "..."


func _process(delta: float) -> void :
	if not preload("res://mods.gd").on(side, MOD):
		visible = false
		return
	_ask -= delta
	if _ask <= 0.0:
		_ask = ASK_EVERY
		refresh_wanted.emit()
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		_draw_rows()

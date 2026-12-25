extends Control





const FarmTimers: = preload("res://farm_timers_ui.gd")
const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Mods: = preload("res://mods.gd")
const MOD: = "mod_buff_timers"
const WIDTH: = 245.0
const TIME_W: = 64.0
const ROW: = 18.0
const MAX_ROWS: = 12
const PAD: = 4.0
const WARN_AT: = 10.0
const TEXT: = Color8(255, 235, 200)
const DIM: = Color8(190, 175, 150)
const CAUTION: = Color8(235, 165, 40)
const BAD: = Color8(240, 110, 90)
const HARMFUL: = ["tb_stat_drain", "tb_teleblock", "tb_freeze", "tb_venom", "tb_poison"]

var side: Node
var icon: = Callable()
var spell_icon: = Callable()
var _rows: Array = []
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
	return FarmTimers.home(vp) + Vector2((WIDTH + 8.0) * (US.overlay()), 0.0)


static func clock(seconds: float) -> String:
	var s: = int(ceil(seconds))
	if s >= 3600:
		return "%dh %02dm" % [s / 3600, s % 3600 / 60]
	return "%d:%02d" % [s / 60, s % 60]



func on_buffs(msg: Dictionary) -> void :
	var now: = Time.get_ticks_msec() / 1000.0
	_rows = []
	for e in msg.get("e", []):
		_rows.append([String(e[0]), String(e[1]), now + float(e[2]), int(e[3]), int(e[4])])
	_draw_rows()


func _shown() -> Array:
	var out: = []
	for r in _rows:
		if Mods.on(side, r[0]):
			out.append(r)
	out.sort_custom( func(a, b): return a[2] < b[2])
	return out


func _draw_rows() -> void :
	var on: = Mods.on(side, MOD)
	var list: = _shown() if on else []
	visible = on and not list.is_empty()
	if not visible:
		return
	var k: = _k()
	var now: = Time.get_ticks_msec() / 1000.0
	var count: = mini(list.size(), MAX_ROWS)
	_back.size = Vector2(WIDTH, ROW * count + PAD * 2.0) * k
	for i in MAX_ROWS:
		var pic: TextureRect = _lines[i][0]
		var a: Label = _lines[i][1]
		var b: Label = _lines[i][2]
		if i >= count:
			pic.texture = null
			a.text = ""
			b.text = ""
			continue
		var r: Array = list[i]
		var y: = (PAD + ROW * i) * k
		pic.position = Vector2(PAD * k, y)
		pic.size = Vector2(ROW, ROW) * k
		a.position = Vector2((PAD + ROW + 3.0) * k, y)
		a.size = Vector2(WIDTH - TIME_W - ROW - PAD * 2.0 - 5.0, ROW) * k
		b.position = Vector2((WIDTH - TIME_W - PAD) * k, y)
		b.size = Vector2(TIME_W, ROW) * k
		var tex: Texture2D = null
		if int(r[4]) >= 0 and spell_icon.is_valid():
			tex = spell_icon.call(int(r[4]))
		if String(r[0]) == "tb_worldboss":
			tex = preload("res://osrs_window.gd").sprite("headicons_pk_0")
		if tex == null and icon.is_valid():
			tex = icon.call(int(r[3]))
		pic.texture = tex
		a.text = _fit(a, String(r[1]))
		var left: float = float(r[2]) - now
		b.text = clock(maxf(left, 0.0))
		var harmful: bool = String(r[0]) in HARMFUL and not String(r[1]).ends_with("immunity")
		b.add_theme_color_override("font_color", BAD if harmful else (CAUTION if left <= WARN_AT else DIM))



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
	if not Mods.on(side, MOD):
		visible = false
		return
	_tick += delta
	if _tick >= 0.25:
		_tick = 0.0
		var now: = Time.get_ticks_msec() / 1000.0
		_rows = _rows.filter( func(r): return float(r[2]) > now - 1.0)
		_draw_rows()

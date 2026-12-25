extends Control









const US: = preload("res://ui_scale.gd")
const UiStyle: = preload("res://ui_style.gd")
const ORANGE: = Color("ff991f")
const CYAN: = Color("66ffff")
const RED: = Color("ff4747")
const WIDTH: = 120.0
const TITLE_H: = 20.0
const ROW: = 17.0
const FOOT: = 9.0
const MAX_COUNT: = 4000

var active: = false
var rows: Array = []
var need: = 40
var _title: Label
var _names: Array = []
var _counts: Array = []
var _back: Panel


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = Panel.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: = StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.08, 0.06, 0.72)
	box.border_color = Color(0.32, 0.27, 0.18, 0.9)
	box.set_border_width_all(1)
	_back.add_theme_stylebox_override("panel", box)
	add_child(_back)
	_title = UiStyle.label("Essence", "label", ORANGE, hud_scale())
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	hide()


static func hud_scale() -> float:
	return US.overlay()



static func count_text(n: int) -> String:
	if n >= MAX_COUNT:
		return "Max"
	var s: = str(n)
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func box_size() -> Vector2:
	return Vector2(WIDTH, TITLE_H + ROW * maxi(rows.size(), 1) + FOOT) * hud_scale()



static func home(_vp: Vector2) -> Vector2:
	return Vector2(12, 72)


func on_essence(msg: Dictionary) -> void :
	if msg.has("off"):
		active = false
		rows = []
	else:
		active = true
		rows = msg.get("rows", [])
		need = int(msg.get("need", 40))
	visible = active
	_rebuild()



func state_text() -> String:
	var out: Array = []
	for r in rows:
		out.append("%s %s" % [str(r[0]), count_text(int(r[1]))])
	return ", ".join(out)


func _rebuild() -> void :
	var k: = hud_scale()
	size = box_size()
	custom_minimum_size = size
	_back.position = Vector2.ZERO
	_back.size = size
	_title.position = Vector2(0, 1 * k)
	_title.size = Vector2(size.x, TITLE_H * k)
	for l in _names + _counts:
		l.queue_free()
	_names = []
	_counts = []
	for i in rows.size():
		var y: = (TITLE_H + ROW * i) * k
		var name_l: = UiStyle.label(str(rows[i][0]), "caption", ORANGE, k)
		var n: = int(rows[i][1])
		var count_l: = UiStyle.label(count_text(n), "caption", RED if n < need else CYAN, k)
		count_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_l.position = Vector2(5 * k, y)
		name_l.size = Vector2(63 * k, ROW * k)
		count_l.position = Vector2(size.x - (42 + 6) * k, y)
		count_l.size = Vector2(42 * k, ROW * k)
		for l in [name_l, count_l]:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.clip_text = true
			add_child(l)
		_names.append(name_l)
		_counts.append(count_l)
	queue_redraw()

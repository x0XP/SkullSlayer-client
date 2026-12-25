extends Control



const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Mods: = preload("res://mods.gd")
const FarmTimers: = preload("res://farm_timers_ui.gd")
const WIDTH: = 245.0
const PAD: = 4.0
const LINE: = 24.0
const MAX_STEP_LINES: = 6
const GOOD: = Color8(120, 220, 110)
const BAD: = Color8(240, 110, 90)
const TEXT: = Color8(255, 235, 200)
const TITLE: = Color("ff981f")

var side: Node
var main: Node
var msg: = {}
var _back: Panel
var _name: Label
var _step: Label
var _items: Label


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
	_name = _label(TITLE)
	_name.clip_text = true
	_step = _label(TEXT)
	_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_step.max_lines_visible = MAX_STEP_LINES
	_items = _label(GOOD)
	visible = false


func _k() -> float:
	return US.overlay()


func _label(colour: Color) -> Label:
	var l: = UiStyle.label("", "caption", colour, _k())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l



func box_size() -> Vector2:
	return Vector2(WIDTH, LINE * (MAX_STEP_LINES + 2) + PAD * 2.0) * _k()



static func home(vp: Vector2) -> Vector2:
	if OS.has_feature("android"):
		return FarmTimers.home(vp) + Vector2(FarmTimers.WIDTH + 8.0, FarmTimers.ROW * 7.0 + FarmTimers.PAD * 2.0 + 6.0) * US.overlay()
	return FarmTimers.home(vp) + Vector2(0, (FarmTimers.ROW * FarmTimers.MAX_ROWS + FarmTimers.PAD * 2.0 + 6.0) * (US.overlay()))


func on_guide(m: Dictionary) -> void :
	msg = {} if m.has("off") else m
	_refresh()


func _refresh() -> void :
	if msg.is_empty():
		return
	var k: = _k()
	var inner: = (WIDTH - PAD * 2.0) * k
	var line: = _step.get_line_height() + _step.get_theme_constant("line_spacing")
	_name.text = String(msg["quest"])
	_name.position = Vector2(PAD * k, PAD * k)
	_name.size = Vector2(inner, line)
	_step.text = String(msg["text"])
	_step.position = Vector2(PAD * k, PAD * k + line)
	_step.size = Vector2(inner, 0)
	var rows: = mini(_step.get_line_count(), MAX_STEP_LINES)
	_step.size = Vector2(inner, line * rows)
	var y: = PAD * k + line * (rows + 1)
	var items: Array = msg.get("items", [])
	_items.visible = not items.is_empty()
	if _items.visible:
		var held: = 0
		for it in items:
			if int(it[2]) >= int(it[1]):
				held += 1
		_items.text = "Items: %d/%d" % [held, items.size()]
		_items.add_theme_color_override("font_color", GOOD if held == items.size() else BAD)
		_items.position = Vector2(PAD * k, y)
		_items.size = Vector2(inner, line)
		y += line
	_back.size = Vector2(WIDTH * k, y + PAD * k)


func _process(_delta: float) -> void :
	visible = not msg.is_empty() and Mods.on(side, "mod_quest_helper") and Mods.on(side, "mod_quest_step")

extends PanelContainer

const US: = preload("res://ui_scale.gd")
const UI: = preload("res://ui_style.gd")
const Polished: = preload("res://polished_ui.gd")

var _rows: = VBoxContainer.new()
var _amount: Label
var _sack: Label
var _hint: Label
var _scale: = 0.0


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)
	_line("Jail  ·  Mining duty", UI.GOLD)
	_amount = _line("", UI.HEAD)
	_sack = _line("", UI.HEAD)
	_hint = _line("", UI.GOLD)
	_line("Only mods and admins see your chat.", UI.TEXT)
	clear()


func _line(text: String, colour: Color) -> Label:
	var label: = UI.label(text, "caption", colour, US.overlay())
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(label)
	return label


func clear() -> void :
	hide()
	set_process(false)


func on_jail(msg: Dictionary) -> void :
	if msg.has("off"):
		clear()
		return
	var sack: = int(msg["sack"])
	var delivered: = int(msg["delivered"])
	var total: = int(msg["total"])
	_amount.text = "Delivered  %d / %d" % [delivered, total]
	_sack.text = "Rock sack  %d / 50" % sack
	_hint.text = "Hand in rocks at the Jail Guard" if sack >= 50 or delivered + sack >= total else "Mine rocks nearby · 10 per click"
	show()
	set_process(true)
	_process(0.0)


func _process(_delta: float) -> void :
	var k: = US.overlay()
	if _scale != k:
		_scale = k
		var stone: = Polished.box(false, true).duplicate() as StyleBox
		stone.set_content_margin_all(9.0 * k)
		add_theme_stylebox_override("panel", stone)
		_rows.add_theme_constant_override("separation", int(2 * k))
		for label in _rows.get_children():
			UI.apply(label, "caption", k)
		reset_size()
	position = Vector2(10.0, 70.0) * k

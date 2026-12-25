extends PanelContainer




const Binds: = preload("res://binds.gd")
const UiFont: = preload("res://ui_font.gd")

const ROWS: = [
	[["forward", "left", "back", "right"], "Move"], [["attack"], "Attack"], [["special"], "Arm spec"], 
	[["dodge"], "Dodge"], [["sprint"], "Sprint"], [["i:mouse"], "Toggle cursor"], 
]
const SHORT: = {"Left click": "LMB", "Right click": "RMB", "Middle click": "MMB"}
const CAP_FILL: = Color(0.06, 0.06, 0.055, 0.95)
const CAP_EDGE: = Color(0.4, 0.34, 0.2)
const CAP_TEXT: = Color(0.95, 0.9, 0.7)
const TEXT: = Color(0.86, 0.84, 0.76)
const GOLD: = Color(0.95, 0.8, 0.42)


static var enabled: = true

var _row: HBoxContainer
var _extra: = ""
var _seen: = -1


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(8, 26)
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.085, 0.82)
	sb.border_color = Color(0.3, 0.27, 0.19)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	add_theme_stylebox_override("panel", sb)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 12)
	add_child(_row)


func _process(_delta: float) -> void :
	visible = enabled
	if _seen != Binds.version:
		_build()


func set_extra(text: String) -> void :
	_extra = text
	_build()


func _build() -> void :
	_seen = Binds.version
	for c in _row.get_children():
		c.queue_free()
		_row.remove_child(c)
	for r in ROWS:
		var names: = []
		for id in r[0]:
			var n: = Binds.key_name(str(id))
			if n != "":
				names.append(str(SHORT.get(n, n)))
		if names.is_empty():
			continue
		var pair: = HBoxContainer.new()
		pair.add_theme_constant_override("separation", 4)
		var all_letters: = names.size() > 1
		for n in names:
			all_letters = all_letters and str(n).length() == 1
		if all_letters:
			pair.add_child(_cap("".join(names)))
		else:
			for n in names:
				pair.add_child(_cap(str(n)))
		pair.add_child(_label(str(r[1]), TEXT))
		_row.add_child(pair)
	if _extra != "":
		_row.add_child(_label(_extra.format({"practice": Binds.key_name("practice")}), GOLD))


func _label(text: String, col: Color) -> Label:
	var l: = Label.new()
	l.text = text
	UiFont.hud(l, 16, col)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _cap(text: String) -> PanelContainer:
	var p: = PanelContainer.new()
	var sb: = StyleBoxFlat.new()
	sb.bg_color = CAP_FILL
	sb.border_color = CAP_EDGE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: = _label(text, CAP_TEXT)
	p.add_child(l)
	return p

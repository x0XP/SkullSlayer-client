extends Control



const Style: = preload("res://arena_style.gd")
const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const Binds: = preload("res://binds.gd")
const HintStrip: = preload("res://hint_strip.gd")
const YELLOW: = Color(1.0, 0.92, 0.0)
const ORANGE: = Color(1.0, 0.596, 0.122)

signal command(line: String)

var on: = false
var _bar: PanelContainer
var _where: Label
var _hint: Label
var _armed: = -1.0
var _px: = -1
var _where_was: = ""


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar = PanelContainer.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: = Style.box(Color(0.11, 0.105, 0.1, 0.9), Style.EDGE, 2, 3)
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	_bar.add_theme_stylebox_override("panel", sb)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(row)
	_where = _text("Gielinor  ·  exploring", YELLOW)
	_hint = _text("", ORANGE)
	row.add_child(_where)
	row.add_child(_hint)
	add_child(_bar)
	visible = false



func _text(text: String, col: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiFont.hud(l, 24, col)
	return l


func set_on(v: bool) -> void :
	on = v
	visible = v
	_armed = -1.0



func home_key() -> void :
	if not on:
		return
	if _armed > 0.0:
		_armed = -1.0
		command.emit("home")
	else:
		_armed = 3.0


func _process(delta: float) -> void :
	if not visible:
		return
	if _armed > 0.0:
		_armed -= delta
	_bar.visible = HintStrip.enabled
	var s: float = US.s
	var vp: = get_viewport_rect().size
	var key: = Binds.key_name("i:home")
	var hint: = ("Press %s again to go home" if _armed > 0.0 else "(%s twice: Home)") % key
	var px: = 16 if s < 1.4 else 24

	if px != _px or hint != _hint.text or _where.text != _where_was:
		_px = px
		_hint.text = hint
		_where_was = _where.text
		for l in [_where, _hint]:
			UiFont.resize(l, px)
		_bar.reset_size()
	_bar.position = Vector2((vp.x - _bar.size.x) * 0.5, 62.0 * s)

extends PanelContainer


const Style: = preload("res://ui_style.gd")
const Mods: = preload("res://mods.gd")
const US: = preload("res://ui_scale.gd")
const WIDTH: = 245.0
var side: Node
var plugin: Node
var _task: = ""
var _left: = 0
var _scale: = 0.0
var _name: Label
var _count: Label

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE


	minimum_size_changed.connect(reset_size.call_deferred)

	var box: = StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.08, 0.06, 0.72)
	box.border_color = Color(0.32, 0.27, 0.18, 0.9)
	box.set_border_width_all(1)
	box.set_content_margin_all(6)
	add_theme_stylebox_override("panel", box)
	var column: = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	_name = Style.label("", "caption", Color("ff981f"))
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_name)
	_count = Style.label("", "caption", Color8(255, 235, 200))
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_count)
	_refresh()
	hide()

static func hud_scale() -> float:
	return US.overlay()

func box_size() -> Vector2:
	return Vector2(WIDTH, 80) * hud_scale()

static func home(vp: Vector2) -> Vector2:
	return Vector2(12, maxf(72.0, vp.y * 0.26 - 86.0 * hud_scale()))

func on_task(msg: Dictionary) -> void :
	_task = Style.untag(str(msg.get("name", "")))
	_left = maxi(0, int(msg.get("left", 0)))
	_refresh()

func _refresh() -> void :
	if _name == null: return
	_scale = hud_scale()
	custom_minimum_size.x = WIDTH * _scale
	Style.apply(_name, "caption", _scale)
	Style.apply(_count, "caption", _scale)
	_name.text = _task
	_count.text = "%d remaining" % _left
	reset_size.call_deferred()
	visible = _shown()

func _shown() -> bool:
	return not _task.is_empty() and _left > 0 and Mods.on(side, "mod_slayer_task") and (plugin == null or plugin.box_shown())

func _process(_delta: float) -> void :
	if _scale != hud_scale(): _refresh()
	visible = _shown()
	if plugin != null:
		tooltip_text = plugin.box_tooltip()
		mouse_filter = Control.MOUSE_FILTER_PASS if tooltip_text != "" else Control.MOUSE_FILTER_IGNORE

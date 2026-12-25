extends CanvasLayer






const TRANSPARENCY: = [50, 150, 200]
const TICK: = 0.6
const HOLD: = 2.0

var _rect: ColorRect
var _tween: Tween
var _expire: SceneTreeTimer


func _ready() -> void :
	layer = 0
	_rect = preload("res://tint_rect.gd").new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func on_dark(m: Dictionary) -> void :
	if m.has("a"):
		_ease_to((255 - clampi(int(m["a"]), 0, 255)) / 255.0)
		return
	var b: = int(m.get("b", -1))
	_rect.color.a = (255 - int(TRANSPARENCY[b])) / 255.0 if b >= 0 and b < TRANSPARENCY.size() else 0.0



func _ease_to(alpha: float) -> void :
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_rect, "color:a", alpha, TICK)
	var mine: = get_tree().create_timer(HOLD)
	_expire = mine
	mine.timeout.connect( func() -> void :
		if _expire == mine and _rect.color.a > 0.0:
			_ease_to_clear())


func _ease_to_clear() -> void :
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_rect, "color:a", 0.0, 0.5)

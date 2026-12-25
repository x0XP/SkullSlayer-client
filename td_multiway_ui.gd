extends Control







const OsrsWindow: = preload("res://osrs_window.gd")
const US: = preload("res://ui_scale.gd")
const Orbs: = preload("res://orbs.gd")
const ICON: = Vector2(25, 25)
const AT: = Vector2(8, 148)

var limit: = 0


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()


static func hud_scale() -> float:
	return US.s


func box_size() -> Vector2:
	return ICON * hud_scale()



static func home(vp: Vector2) -> Vector2:
	return Orbs.home(vp) + AT * US.s


func on_room(msg: Dictionary) -> void :
	limit = 0 if msg.has("off") else clampi(int(msg.get("n", 0)), 0, 3)
	visible = limit > 0
	size = box_size()
	custom_minimum_size = size
	queue_redraw()



func state_text() -> String:
	return ["", "I", "II", "III"][limit]


func _draw() -> void :
	if limit < 1:
		return
	var tex: = OsrsWindow.sprite("overlay_td_multiway_%d" % (limit - 1))
	if tex != null:
		draw_texture_rect(tex, Rect2(Vector2.ZERO, box_size()), false)

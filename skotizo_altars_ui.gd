extends Control






const OsrsWindow: = preload("res://osrs_window.gd")
const US: = preload("res://ui_scale.gd")
const BOX: = Vector2(100, 100)
const DISC: = Rect2(24, 24, 52, 52)
const ICON: = Vector2(24, 24)
const SPOTS: = [Vector2(5, 38), Vector2(71, 38), Vector2(38, 71), Vector2(38, 5)]
const NAMES: = ["West", "East", "South", "North"]

var awake: Array = [false, false, false, false]
var active: = false


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()


static func hud_scale() -> float:
	return US.overlay()


func box_size() -> Vector2:
	return BOX * hud_scale()



static func home(vp: Vector2) -> Vector2:
	return Vector2((vp.x - BOX.x * hud_scale()) * 0.5, 68.0)


func on_altars(msg: Dictionary) -> void :
	if msg.has("off"):
		active = false
		awake = [false, false, false, false]
	else:
		active = true
		var a: Array = msg.get("a", [])
		for i in 4:
			awake[i] = i < a.size() and int(a[i]) == 1
	visible = active
	size = box_size()
	custom_minimum_size = size
	queue_redraw()



func state_text() -> String:
	var out: Array = []
	for i in 4:
		out.append("%s %s" % [NAMES[i], "awake" if awake[i] else "asleep"])
	return ", ".join(out)


func _draw() -> void :
	var sc: = hud_scale()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
	var disc: = OsrsWindow.sprite("orb_filler_5")
	if disc != null:
		draw_texture_rect(disc, DISC, false)
	for i in 4:
		var icon: = OsrsWindow.sprite("magicon_9" if awake[i] else "magicoff_9")
		if icon != null:
			draw_texture_rect(icon, Rect2(SPOTS[i], ICON), false)

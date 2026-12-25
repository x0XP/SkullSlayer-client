extends Control




const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const BOX: = Vector2(129, 80)
const ORANGE: = Color("ff981f")

var _labels: Array = []
var _back: Texture2D


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 4:
		var l: = Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", ORANGE if i % 2 == 0 else Color.WHITE)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
		l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		l.clip_text = true
		add_child(l)
		_labels.append(l)
	var p: = preload("res://asset_path.gd").of("res://assets/ui/tempoross/lobby_back.png")
	if FileAccess.file_exists(p):
		var img: = Image.load_from_file(p)
		if img != null:
			_back = ImageTexture.create_from_image(img)
	hide()


static func hud_scale() -> float:
	return maxf(1.0, round(US.s))


func box_size() -> Vector2:
	return BOX * hud_scale()


static func home(_vp: Vector2) -> Vector2:
	return Vector2(12, 72)


func on_lobby(msg: Dictionary) -> void :
	visible = not msg.has("off")
	if not visible:
		return
	var k: = hud_scale()
	size = box_size()
	custom_minimum_size = size
	var px: = 16 * int(k)
	var texts: = ["Players Ready", str(msg.get("ready", "None")), "Next Departure", str(msg.get("next", "Awaiting players"))]
	for i in 4:
		var l: Label = _labels[i]
		l.add_theme_font_override("font", UiFont.get_font("p12") if px <= 16 else UiFont.get_scaled("p12"))
		UiFont.resize(l, px)
		l.text = texts[i]
		l.position = Vector2(4, (6 if i < 2 else 41) + (i % 2) * 16) * k
		l.size = Vector2(BOX.x - 8, 16) * k
	queue_redraw()



func state_text() -> String:
	return " | ".join(_labels.map( func(l): return l.text))


func _draw() -> void :
	if _back != null:
		draw_texture_rect(_back, Rect2(Vector2.ZERO, box_size()), false)

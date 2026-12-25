extends CanvasLayer



var _rect: ColorRect
var _tween: Tween
var _glow: TextureRect
var _glow_tween: Tween
var _portal: TextureRect
var _portal_tween: Tween


const PORTAL_ART_ZOOM: = 70.0
const PORTAL_ZOOM: = 4000.0
const PORTAL_STEP: = 0.6464
const PORTAL_CYCLES: = 20.0


func _ready() -> void :
	layer = 100
	_rect = preload("res://tint_rect.gd").new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


func on_fade(m: Dictionary) -> void :
	if m.has("glow"):
		_screen_glow(m["glow"])
		return
	if _tween != null:
		_tween.kill()

	var rgb: = int(m.get("rgb", 0))
	_rect.color = Color(float((rgb >> 16) & 255) / 255.0, float((rgb >> 8) & 255) / 255.0, float(rgb & 255) / 255.0, _rect.color.a)
	_tween = create_tween()
	_tween.tween_property(_rect, "color:a", 240.0 / 255.0 if int(m.get("model", 0)) > 0 else 1.0, maxf(float(m.get("out", 0.8)), 0.01))
	_tween.tween_interval(maxf(float(m.get("hold", 1.0)), 0.0))
	_tween.tween_property(_rect, "color:a", 0.0, maxf(float(m.get("in", 0.8)), 0.01))
	_portal_model(int(m.get("model", 0)), float(m.get("out", 0.8)), float(m.get("hold", 1.0)), float(m.get("in", 0.8)))




func _portal_model(model: int, out: float, hold: float, back: float) -> void :
	if _portal_tween != null:
		_portal_tween.kill()
	if _portal != null:
		_portal.hide()
	if model <= 0:
		return
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/gotr/portal_%d.png" % model))
	if img == null or img.is_empty():
		return
	if _portal == null:
		_portal = TextureRect.new()
		_portal.name = "GotrPortal"
		_portal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_portal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_portal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_portal)
		move_child(_portal, 0)
	_portal.texture = ImageTexture.create_from_image(img)
	_portal.show()
	_portal_at(0.0)
	_portal_tween = create_tween()
	_portal_tween.tween_method(_portal_at, 0.0, PORTAL_CYCLES, maxf(out, 0.01))
	_portal_tween.tween_interval(maxf(hold, 0.0))
	_portal_tween.tween_method(_portal_at, PORTAL_CYCLES, 0.0, maxf(back, 0.01))
	_portal_tween.tween_callback(_portal.hide)



func _portal_at(cycles: float) -> void :
	var zoom: = maxf(1.0, PORTAL_ZOOM * pow(PORTAL_STEP, floorf(cycles)))
	var size: = Vector2(_portal.texture.get_size()) * (PORTAL_ART_ZOOM / zoom) * preload("res://ui_scale.gd").s
	var vp: = get_viewport().get_visible_rect().size
	size = size.min(Vector2.ONE * vp.length() * 8.0)
	_portal.size = size
	_portal.position = (vp - size) / 2.0




func _screen_glow(args: Array) -> void :
	if _glow_tween != null:
		_glow_tween.kill()
	if args.is_empty():
		if _glow != null:
			_glow.hide()
		return
	if args.size() != 6 or int(args[0]) not in [3128, 3129]:
		return
	if _glow == null:
		_glow = TextureRect.new()
		_glow.name = "NativeScreenGlow"
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
		_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_glow)
	var colour: = Color.hex((int(args[1]) << 8) | 255)
	var gradient: = Gradient.new()
	gradient.colors = PackedColorArray([colour, Color(colour, 0.0)])
	var texture: = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2.ZERO
	texture.fill_to = Vector2(0, 1)
	texture.width = 4
	texture.height = 64
	_glow.texture = texture
	var ending: = int(args[0]) == 3129
	var from_alpha: = 1.0 - float(args[5] if ending else args[4]) / 255.0
	var to_alpha: = 1.0 - float(args[4] if ending else args[5]) / 255.0
	_glow.modulate.a = from_alpha
	_glow.show()
	_glow_tween = create_tween()
	_glow_tween.tween_interval(maxf(0.0, float(args[2]) * 0.02))
	_glow_tween.tween_property(_glow, "modulate:a", to_alpha, maxf(0.01, float(args[3] - args[2]) * 0.02))
	if ending:
		_glow_tween.tween_callback(_glow.hide)

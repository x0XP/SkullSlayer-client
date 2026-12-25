extends Control





signal finished

const UiFont: = preload("res://ui_font.gd")
const Scroll: = preload("res://quest_scroll.gd")
const HOLD: = 6.0
const SIZES: = [32, 24, 16]
const INK: = Color8(50, 30, 37)
const ART: = 0.5


const LEFT: = 56.0
const MID_END: = 396.0
const RIGHT: = 436.0
const TOP: = 90.0
const BOTTOM: = 200.0
const TEXT_PAD: = 70.0
const INK_MID: = 105.0

var _text: = ""
var _size: = 32
var _k: = ART
var _tween: Tween


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	modulate.a = 0.0


func show_text(text: String) -> void :
	text = text.strip_edges().replace("\n", " ")
	if text == "":
		return
	_text = text
	_layout()
	queue_redraw()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(HOLD)
	_tween.tween_property(self, "modulate:a", 0.0, 0.8)
	_tween.finished.connect( func(): finished.emit())



func _layout() -> void :
	var font: = UiFont.get_scaled("b12")
	var vw: = get_viewport_rect().size
	_k = ART * clampf(preload("res://ui_scale.gd").screen(), 0.6, 4.0)
	var ends: = (LEFT + 488.0 - RIGHT + 2.0 * TEXT_PAD) * _k
	var max_w: = vw.x * 0.85 - ends
	var tw: = 0.0
	for px in SIZES:
		_size = px
		tw = font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x
		if tw <= max_w:
			break
	size = Vector2(roundf(maxf(minf(tw, max_w) + ends, 300.0 * _k)), roundf((TOP + 320.0 - BOTTOM) * _k))
	position = Vector2(roundf((vw.x - size.x) / 2.0), roundf(vw.y * 0.12))


func _draw() -> void :
	if _text == "":
		return
	var tex: = Scroll.art("quest_scroll")
	if tex != null:
		var lw: = LEFT * _k
		var rw: = (488.0 - RIGHT) * _k
		var th: = TOP * _k
		var bh: = (320.0 - BOTTOM) * _k
		var cols: = [[0.0, lw, 0.0, LEFT], [lw, size.x - lw - rw, LEFT, MID_END - LEFT], [size.x - rw, rw, RIGHT, 488.0 - RIGHT]]
		for c in cols:
			draw_texture_rect_region(tex, Rect2(c[0], 0, c[1], th), Rect2(c[2], 0, c[3], TOP))
			draw_texture_rect_region(tex, Rect2(c[0], th, c[1], bh), Rect2(c[2], BOTTOM, c[3], 320.0 - BOTTOM))

	var font: = UiFont.get_scaled("b12")
	var max_w: = size.x - (LEFT + 488.0 - RIGHT + 2.0 * TEXT_PAD) * _k
	var tw: = minf(font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x, max_w)
	var base: = roundf(INK_MID * _k - font.get_height(_size) / 2.0 + font.get_ascent(_size))
	draw_string(font, Vector2(roundf((size.x - tw) / 2.0), base), _text, HORIZONTAL_ALIGNMENT_LEFT, max_w, _size, INK, 
		TextServer.JUSTIFICATION_NONE)

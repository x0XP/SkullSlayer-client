extends Control




const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const SIZE: = 35.0
const GAP: = 2.0
const PER_ROW: = 10

var _boxes: = {}
var _nodes: = {}


class Box extends Control:
	var tex: Texture2D
	var text: = ""
	var colour: = Color.WHITE
	var tip: = ""

	func _draw() -> void :
		var r: = Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.09, 0.08, 0.06, 0.72))
		draw_rect(r, Color(0.32, 0.27, 0.18, 0.9), false, 1.0)
		if tex != null:
			var ts: = tex.get_size()
			var s: = minf((size.x - 6.0) / maxf(ts.x, 1.0), (size.y - 6.0) / maxf(ts.y, 1.0))
			var d: = ts * s
			draw_texture_rect(tex, Rect2((size - d) / 2.0, d), false)
		if text != "":
			var font: Font = UiFont.get_font("p11")
			var w: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var at: = Vector2(size.x - w - 2.0, size.y - 3.0)
			draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, colour)

	func _make_custom_tooltip(_for_text: String) -> Object:
		return preload("res://skin_tooltip.gd").tip(tip, Color.WHITE) if tip != "" else null


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func hud_scale() -> float:
	return US.overlay()


func box_size() -> Vector2:
	return Vector2((SIZE + GAP) * PER_ROW, SIZE * 2 + GAP) * hud_scale()



static func home(_vp: Vector2) -> Vector2:
	return Vector2(12, 34)



func put(id: String, tex: Texture2D, text: String, colour: Color, tip: String, order: = 0) -> void :
	_boxes[id] = {"tex": tex, "text": text, "colour": colour, "tip": tip, "order": order}
	_layout()


func drop(id: String) -> void :
	if _boxes.erase(id):
		_layout()



func drop_all(prefix: String, keep: Array = []) -> void :
	var gone: = false
	for id in _boxes.keys():
		if String(id).begins_with(prefix) and not keep.has(id):
			_boxes.erase(id)
			gone = true
	if gone:
		_layout()


func has_box(id: String) -> bool:
	return _boxes.has(id)


func box(id: String) -> Dictionary:
	return _boxes.get(id, {})


func _layout() -> void :
	var ids: = _boxes.keys()
	ids.sort_custom( func(a, b): return [_boxes[a]["order"], a] < [_boxes[b]["order"], b])
	for id in _nodes.keys():
		if not _boxes.has(id):
			(_nodes[id] as Node).queue_free()
			_nodes.erase(id)
	var k: = hud_scale()
	for i in ids.size():
		var id: String = ids[i]
		var b: Box = _nodes.get(id)
		if b == null:
			b = Box.new()
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.tooltip_text = " "
			add_child(b)
			_nodes[id] = b
		var d: Dictionary = _boxes[id]
		b.tex = d["tex"]
		b.text = d["text"]
		b.colour = d["colour"]
		b.tip = d["tip"]
		b.size = Vector2(SIZE, SIZE)
		b.scale = Vector2(k, k)
		b.position = Vector2((i % PER_ROW) * (SIZE + GAP), (i / PER_ROW) * (SIZE + GAP)) * k
		b.queue_redraw()

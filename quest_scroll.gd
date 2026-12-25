extends Control




const PARCHMENT: = Color("d9cba2")
const PARCHMENT_DARK: = Color("b9a374")
const ROLLER_W: = 34.0
const EDGE: = Color("4a3a1c")
const WIDTH: = 488.0
const ART_H: = 320.0
const BAND: = Vector2(80, 200)
const CLOSE: = Rect2(404, 48, 32, 30)

static var _art: = {}

var rosette: = false
var inner: Control


static func art(name: String) -> Texture2D:
	if not _art.has(name):
		var path: = preload("res://asset_path.gd").of("res://assets/ui/%s.png" % name)
		_art[name] = ImageTexture.create_from_image(Image.load_from_file(path)) if FileAccess.file_exists(path) else null
	return _art[name]


func setup(size_px: Vector2, with_rosette: bool) -> void :
	size = Vector2(WIDTH, maxf(size_px.y, ART_H))
	custom_minimum_size = size
	rosette = with_rosette
	if inner == null:
		inner = Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(inner)
	inner.position = Vector2.ZERO
	inner.size = size
	queue_redraw()


func _draw() -> void :
	var tex: = art("quest_scroll")
	if tex != null:
		var grow: = size.y - ART_H
		draw_texture_rect_region(tex, Rect2(0, 0, WIDTH, BAND.x), Rect2(0, 0, WIDTH, BAND.x))
		draw_texture_rect_region(tex, Rect2(0, BAND.x, WIDTH, BAND.y - BAND.x + grow), Rect2(0, BAND.x, WIDTH, BAND.y - BAND.x))
		draw_texture_rect_region(tex, Rect2(0, BAND.y + grow, WIDTH, ART_H - BAND.y), Rect2(0, BAND.y, WIDTH, ART_H - BAND.y))
		if rosette and art("quest_scroll_rosette") != null:
			draw_texture(art("quest_scroll_rosette"), Vector2(0, grow))
		return
	_draw_plain()


func _draw_plain() -> void :
	var w: = size.x
	var h: = size.y
	var x0: = ROLLER_W * 0.6
	var x1: = w - ROLLER_W * 0.6

	var top: PackedVector2Array = [Vector2(x0, 10)]
	var bottom: PackedVector2Array = [Vector2(x1, h - 10)]
	var n: = 24
	for i in range(1, n + 1):
		var t: = float(i) / n
		top.append(Vector2(lerpf(x0, x1, t), 10 + 4.0 * sin(i * 1.9) + 3.0 * sin(i * 0.7)))
		bottom.append(Vector2(lerpf(x1, x0, t), h - 10 + 4.0 * sin(i * 2.3) + 3.0 * sin(i * 0.9)))
	var shape: = PackedVector2Array()
	shape.append_array(top)
	shape.append_array(bottom)
	draw_colored_polygon(shape, PARCHMENT_DARK)
	var inset: = PackedVector2Array()
	for p in shape:
		inset.append(Vector2(clampf(p.x, x0 + 8, x1 - 8), clampf(p.y, 22, h - 22)))
	draw_colored_polygon(inset, PARCHMENT)
	draw_polyline(shape, EDGE, 1.0)
	_roller(0.0, h)
	_roller(w - ROLLER_W, h)
	if rosette:
		_rosette(Vector2(w - ROLLER_W - 52, h - 72))



func _roller(x: float, h: float) -> void :
	var bands: = 8
	for i in bands:
		var t: = float(i) / (bands - 1)
		var shade: = 1.0 - absf(t - 0.4) * 0.9
		var c: = Color("c8b685").darkened(clampf(1.0 - shade, 0.0, 0.7) * 0.8)
		draw_rect(Rect2(x + ROLLER_W * i / bands, 14, ROLLER_W / bands + 1.0, h - 28), c)
	draw_rect(Rect2(x, 14, ROLLER_W, h - 28), EDGE, false, 1.0)
	for cy in [14.0, h - 14.0]:
		draw_ellipse_cap(Vector2(x + ROLLER_W * 0.5, cy), ROLLER_W * 0.5, 9.0)


func draw_ellipse_cap(centre: Vector2, rx: float, ry: float) -> void :
	var pts: = PackedVector2Array()
	for i in 24:
		var a: = TAU * i / 24.0
		pts.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, Color("a89466"))
	draw_polyline(pts + PackedVector2Array([pts[0]]), EDGE, 1.0)
	var inner_pts: = PackedVector2Array()
	for p in pts:
		inner_pts.append(centre + (p - centre) * 0.55)
	draw_colored_polygon(inner_pts, Color("d9cba2"))



func _rosette(c: Vector2) -> void :
	var red: = Color("8e1a10")
	var gold: = Color("f0c520")
	for tail in [-1.0, 1.0]:
		var tp: PackedVector2Array = [c + Vector2(tail * 4, 8), c + Vector2(tail * 22, 8), c + Vector2(tail * 30, 46), c + Vector2(tail * 18, 38), c + Vector2(tail * 8, 50)]
		draw_colored_polygon(tp, red)
		draw_polyline(tp, EDGE, 1.0)
	var ring: = PackedVector2Array()
	for i in 32:
		var a: = TAU * i / 32.0
		var r: = 28.0 + (3.0 if i % 2 == 0 else -1.0)
		ring.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(ring, red)
	draw_polyline(ring + PackedVector2Array([ring[0]]), EDGE, 1.0)
	draw_circle(c, 17.0, gold)
	draw_arc(c, 17.0, 0.0, TAU, 32, EDGE, 1.0)
	draw_circle(c, 9.0, Color("c9971a"))

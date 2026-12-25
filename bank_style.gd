extends RefCounted



const GOLD: = Color("f2a52b")
const GOLD_DIM: = Color("b58224")
const GOLD_FILL: = Color("c58d27")
const INK: = Color("2a2110")
const YELLOW: = Color("ffe04a")
const TEXT: = Color("e9dfc3")
const TEXT_DIM: = Color("a39878")
const FRAME: = Color("453e2e")
const FRAME_HI: = Color("6f664a")
const FRAME_LO: = Color("1a1710")
const BAND: = Color("3a3426")
const WELL: = Color("211d15")
const WELL_LO: = Color("15120c")
const CELL: = Color("2d281d")
const CELL_HI: = Color("40382a")
const CELL_LINE: = Color("3b3425")
const BTN: = Color("3b3629")
const BTN_HI: = Color("4d4635")
const TAB: = Color("36322a")
const TAB_ON: = Color("51431f")
const DROP: = Color("e8b13a")

static var _boxes: = {}
static var _polished: GDScript = null



static func glass() -> bool:
	if _polished == null:
		_polished = load("res://polished_ui.gd")
	return _polished.glass



static func glass_alpha() -> float:
	glass()
	return clampf(_polished.glass_alpha * 1.45, 0.25, 0.95)




static func backing(size: Vector2) -> ColorRect:
	var r: = ColorRect.new()
	r.name = "Backing"
	r.color = Color("14110c")
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_meta("glass_skip", true)
	return r



static func box(fill: Color, line: Color, radius: = 3, top: = false) -> StyleBoxFlat:
	var g: = glass()
	var key: = "%s%s%d%s%s" % [fill.to_html(), line.to_html(), radius, str(top), ("g%.2f" % glass_alpha()) if g else ""]
	if _boxes.has(key):
		return _boxes[key]
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(fill, fill.a * glass_alpha() * 0.8) if g else fill
	sb.set_meta("bank_box", [fill, line, radius, top])
	sb.border_color = line
	sb.set_border_width_all(1)
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = 0 if top else radius
	sb.corner_radius_bottom_right = 0 if top else radius
	sb.anti_aliasing = false
	_boxes[key] = sb
	return sb



static func text(c: CanvasItem, font: Font, at: Vector2, s: String, size: int, col: Color, width: = -1.0, align: = HORIZONTAL_ALIGNMENT_LEFT) -> void :
	c.draw_string(font, at + Vector2(1, 1), s, align, width, size, Color(0, 0, 0, 0.9))
	c.draw_string(font, at, s, align, width, size, col)


static func infinity(c: CanvasItem, centre: Vector2, col: Color) -> void :
	c.draw_arc(centre + Vector2(-6, 0), 6.0, 0.0, TAU, 28, col, 3.0)
	c.draw_arc(centre + Vector2(6, 0), 6.0, 0.0, TAU, 28, col, 3.0)


static func plus(c: CanvasItem, centre: Vector2, col: Color) -> void :
	c.draw_rect(Rect2(centre + Vector2(-9, -2), Vector2(18, 4)), col)
	c.draw_rect(Rect2(centre + Vector2(-2, -9), Vector2(4, 18)), col)


static func cross(c: CanvasItem, centre: Vector2, col: Color) -> void :
	c.draw_line(centre + Vector2(-7, -7), centre + Vector2(7, 7), col, 4.0)
	c.draw_line(centre + Vector2(-7, 7), centre + Vector2(7, -7), col, 4.0)



static func arrow(c: CanvasItem, centre: Vector2, dir: int, col: Color, half: = 6.0) -> void :
	var d: = float(dir)
	c.draw_colored_polygon(PackedVector2Array([centre + Vector2( - half, - d * half * 0.5), centre + Vector2(half, - d * half * 0.5), centre + Vector2(0, d * half * 0.7)]), col)



static func swap_icon(c: CanvasItem, centre: Vector2, col: Color) -> void :
	arrow(c, centre + Vector2(-5, 0), -1, col, 5.0)
	c.draw_rect(Rect2(centre + Vector2(-6.5, 1), Vector2(3, 7)), col)
	arrow(c, centre + Vector2(5, 0), 1, col, 5.0)
	c.draw_rect(Rect2(centre + Vector2(3.5, -8), Vector2(3, 7)), col)


static func insert_icon(c: CanvasItem, centre: Vector2, col: Color) -> void :
	c.draw_rect(Rect2(centre + Vector2(-2, -9), Vector2(4, 8)), col)
	arrow(c, centre + Vector2(0, -1), 1, col, 7.0)
	c.draw_rect(Rect2(centre + Vector2(-9, 7), Vector2(18, 3)), col)



static func plate(c: CanvasItem, r: Rect2) -> void :
	if glass():
		c.draw_rect(r, Color(0, 0, 0, glass_alpha()))
		c.draw_rect(r, Color("2e271c"), false, 1.0)
		return
	c.draw_rect(r, FRAME_LO)
	c.draw_rect(r.grow(-2), FRAME)
	c.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 1)), FRAME_HI)
	c.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(1, r.size.y - 4)), FRAME_HI)
	c.draw_rect(Rect2(r.position + Vector2(2, r.size.y - 3), Vector2(r.size.x - 4, 1)), FRAME_LO)
	c.draw_rect(Rect2(r.position + Vector2(r.size.x - 3, 2), Vector2(1, r.size.y - 4)), FRAME_LO)
	for p in [Vector2(6, 6), Vector2(r.size.x - 12, 6), Vector2(6, r.size.y - 12), Vector2(r.size.x - 12, r.size.y - 12)]:
		c.draw_rect(Rect2(p, Vector2(6, 6)), FRAME_LO)
		c.draw_rect(Rect2(p + Vector2(1, 1), Vector2(4, 4)), FRAME_HI)
		c.draw_rect(Rect2(p + Vector2(2, 2), Vector2(2, 2)), BAND)



static func well(c: CanvasItem, r: Rect2) -> void :
	if glass():
		c.draw_rect(r, Color(0, 0, 0, glass_alpha() * 0.45))
		c.draw_rect(r.grow(1), Color("14110c", 0.7), false, 1.0)
		return
	c.draw_rect(r.grow(1), FRAME_LO)
	c.draw_rect(r, WELL)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), WELL_LO)
	c.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), WELL_LO)

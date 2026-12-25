extends Control










const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const BOX: = Vector2(261, 87)
const BAR: = Vector2(172, 17)
const BARS: = [["Energy", "618c90", "00cce0"], ["Essence", "cc0000", "00cc00"], ["Storm Intensity", "9b9b9b", "dbdbdb"]]
const ISLAND: = Vector2(175, -2)
const SITES: = [Vector2(28, 9), Vector2(6, 36), Vector2(49, 35), Vector2(28, 63)]
const SLASHES: = [Vector2(39, 8), Vector2(17, 35), Vector2(60, 35), Vector2(39, 62)]
const FIRES: = [Vector2(27, 14), Vector2(5, 41), Vector2(68, 40), Vector2(47, 67)]

var showing: = false
var intro: = false
var points: = 0
var values: = [[0, 1], [0, 1], [0, 350]]
var sites: Array = [1, 1, 1, 1]
var fires: Array = [0, 0, 0, 0]
var _titles: Array = []
var _points: Label
var _tex: = {}


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 3:
		_titles.append(_label("p11", Color(0, 0, 0), false))
	_points = _label("p12", Color.WHITE, true)
	for n in ["middle", "site", "fire", "north"]:
		var p: = "res://assets/ui/tempoross/%s.png" % n
		if FileAccess.file_exists(preload("res://asset_path.gd").of(p)):
			var img: = Image.load_from_file(preload("res://asset_path.gd").of(p))
			if img != null:
				_tex[n] = ImageTexture.create_from_image(img)
	hide()


func _label(font: String, col: Color, shadow: bool) -> Label:
	var l: = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_meta("font", font)
	l.add_theme_color_override("font_color", col)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.clip_text = true
	add_child(l)
	return l


static func hud_scale() -> float:
	return maxf(1.0, round(US.s))


func box_size() -> Vector2:
	return BOX * hud_scale()


static func home(_vp: Vector2) -> Vector2:
	return Vector2(12, 72)


func on_tp(msg: Dictionary) -> void :
	if msg.has("off"):
		showing = false
	else:
		showing = true
		intro = int(msg.get("intro", 0)) == 1
		points = int(msg.get("pts", 0))
		values = [[int(msg.get("e", 0)), maxi(1, int(msg.get("emax", 1)))], [int(msg.get("ess", 0)), maxi(1, int(msg.get("essmax", 1)))], 
			[int(msg.get("storm", 0)), maxi(1, int(msg.get("stormmax", 350)))]]
		sites = msg.get("sites", sites)
		fires = msg.get("fires", fires)
	visible = showing
	_layout()


static func percent(v: int, top: int) -> int:
	return int(clampi(v, 0, top) * 100 / top)



func state_text() -> String:
	return "%s | %s | %s | %s" % [_titles[0].text, _titles[1].text, _titles[2].text, _points.text]


func _layout() -> void :
	var k: = hud_scale()
	size = box_size()
	custom_minimum_size = size
	var px: = 16 * int(k)
	for l in _titles + [_points]:
		var f: String = l.get_meta("font")
		l.add_theme_font_override("font", UiFont.get_font(f) if px <= 16 else UiFont.get_scaled(f))
		UiFont.resize(l, px)
	for i in 3:
		_titles[i].text = "%s: %d%%" % [BARS[i][0], percent(values[i][0], values[i][1])]
		_titles[i].position = Vector2(0, 5 + 19 * i) * k
		_titles[i].size = BAR * k
	_points.text = "Points: %d" % points
	_points.add_theme_color_override("font_color", Color.WHITE if points >= 2000 else Color("ff0000"))
	_points.position = Vector2(83.5 - 60, 62) * k
	_points.size = Vector2(120, 22) * k
	queue_redraw()


func _draw() -> void :
	if not showing:
		return
	var k: = hud_scale()
	for i in 3:
		var r: = Rect2(Vector2(0, 5 + 19 * i) * k, BAR * k)
		draw_rect(r, Color(BARS[i][1]))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(values[i][0]) / values[i][1], 0.0, 1.0), r.size.y)), Color(BARS[i][2]))
		draw_rect(r, Color(0, 0, 0), false, k)
	var o: = ISLAND * k
	if _tex.has("middle"):
		draw_texture_rect(_tex["middle"], Rect2(o + Vector2(27.5, 27) * k, Vector2(31, 31) * k), false)
	if _tex.has("north"):
		draw_texture_rect(_tex["north"], Rect2(o + Vector2(27, 26.5) * k, Vector2(32, 32) * k), false)
	for i in 4:
		if _tex.has("site"):
			draw_texture_rect(_tex["site"], Rect2(o + SITES[i] * k, Vector2(32, 32) * k), false)
		if int(sites[i]) == 0:
			var a: Vector2 = o + (SLASHES[i] as Vector2) * k
			draw_line(a, a + Vector2(11, 18) * k, Color("ff0000"), maxf(1.0, k))
		if int(fires[i]) == 1 and _tex.has("fire"):
			draw_texture_rect(_tex["fire"], Rect2(o + FIRES[i] * k, Vector2(14, 14) * k), false)

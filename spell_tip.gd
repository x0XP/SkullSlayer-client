extends Control




const UiFont: = preload("res://ui_font.gd")
const WIDTH: = 180.0
const TITLE: = Color("ff981f")
const DESC: = Color("af6a1a")
const EDGE_DARK: = Color("2e2b23")
const EDGE_LIGHT: = Color("726451")
const ENOUGH: = Color("00ff00")
const SHORT: = Color("ff0000")
const LINE: = {"p11": 12, "p12": 13}


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100



func show_spell(title: String, desc: String, runes: Array) -> void :
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	var title_lines: = _wrap(title, 177.0, "p12")
	var desc_lines: = _wrap(desc, 175.0, "p11")
	var title_h: = 2 + 13 * title_lines.size()
	var desc_h: = 2 + 13 * desc_lines.size()
	var h: = 2 + title_h + desc_h + 32 + 14 + 2
	if runes.is_empty():
		h -= 46
	size = Vector2(WIDTH, h)
	var fill: = ColorRect.new()
	fill.color = Color(0, 0, 0, (255 - 42) / 255.0)
	fill.size = size
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	_edge(Rect2(1, 1, 179, h - 1), EDGE_DARK)
	_edge(Rect2(0, 0, 179, h - 1), EDGE_LIGHT)
	_lines(title_lines, "p12", TITLE, 2, 177, 2, title_h)
	_lines(desc_lines, "p11", DESC, 2, 175, 3 + title_h, desc_h)
	var n: = runes.size()
	if n == 0:
		return
	var gap: = (190 - n * 35) / (n + 1)
	for i in n:
		var r: Array = runes[i]
		var x: = gap * (i + 1) + 35 * i - 5
		var skill: = r.size() > 3
		var icon: = TextureRect.new()
		icon.texture = r[0]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(x, 2 + title_h + desc_h)
		icon.size = Vector2(26, 26) if skill else Vector2(35, 32)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
		_lines(["%s/%d" % [_short(int(r[1])), int(r[2])]], "p11", ENOUGH if int(r[1]) < 0 or int(r[1]) >= int(r[2]) else SHORT, x, 35, 2 + title_h + desc_h + 32, 14)



static func _short(n: int) -> String:
	if n < 0 or n >= 2147483647:
		return "*"
	if n >= 10000000:
		return "%dM" % (n / 1000000)
	if n >= 10000:
		return "%dK" % (n / 1000)
	return str(n)


func _wrap(text: String, width: float, font: String) -> Array:
	var f: = UiFont.get_font(font)
	var marks: = RegEx.create_from_string("\\[[^\\]]*\\]")
	var out: = []
	for part in text.split("<br>", false):
		var cur: = ""
		for word in part.split(" ", false):
			var t: = word if cur == "" else cur + " " + word
			if cur != "" and f.get_string_size(marks.sub(t, "", true), HORIZONTAL_ALIGNMENT_LEFT, -1, 12 if font == "p11" else 16).x > width:
				out.append(cur)
				cur = word
			else:
				cur = t
		if cur != "":
			out.append(cur)
	return out



func _lines(lines: Array, font: String, colour: Color, x: float, width: float, y: float, height: float) -> void :
	var step: int = LINE[font]
	var top: = y + floorf((height - step * lines.size()) / 2.0)
	for i in lines.size():
		var l: = RichTextLabel.new()
		l.bbcode_enabled = true
		l.scroll_active = false
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_contents = false
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_override("normal_font", UiFont.get_font(font))
		l.add_theme_font_size_override("normal_font_size", 12 if font == "p11" else 16)
		l.add_theme_color_override("default_color", colour)
		l.text = "[center]%s[/center]" % str(lines[i])
		l.position = Vector2(x, top + i * step)
		l.size = Vector2(width, step + 4)
		add_child(l)


func _edge(r: Rect2, colour: Color) -> void :
	for side in [Rect2(r.position, Vector2(r.size.x, 1)), Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), 
			Rect2(r.position, Vector2(1, r.size.y)), Rect2(r.position + Vector2(r.size.x - 1, 0), Vector2(1, r.size.y))]:
		var line: = ColorRect.new()
		line.color = colour
		line.position = side.position
		line.size = side.size
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)

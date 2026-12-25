extends RefCounted





const UiStyle: = preload("res://ui_style.gd")
const UiFont: = preload("res://ui_font.gd")

const BG: = Color(0.11, 0.105, 0.1, 0.96)
const PANEL: = Color(0.15, 0.14, 0.13, 0.97)
const CARD: = Color(0.17, 0.155, 0.145)
const CARD_ON: = Color(0.2, 0.16, 0.13)
const SLOT: = Color(0.09, 0.085, 0.08)
const EDGE: = UiStyle.EDGE_STONE
const GOLD: = UiStyle.GOLD
const TEXT: = UiStyle.TEXT
const DIM: = UiStyle.MUTED
const CRIMSON: = UiStyle.CRIMSON
const GREEN: = UiStyle.GREEN
const ERROR: = Color(1.0, 0.55, 0.45)
const OK: = Color(0.6, 0.9, 0.5)



static func box(bg: Color, edge: Color, border: = 2, radius: = 4) -> StyleBox:
	var sb: = preload("res://polished_ui.gd").box(edge.r > 0.6 and edge.g > 0.4, bg.get_luminance() < 0.12, border >= 3 and edge == EDGE)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb




static var k: = 1.0







static func osrs(c: Control, px: int, bold: bool) -> void :
	c.set_meta("osrs", [px, bold])
	var native: = 32 if px >= 28 else 16
	var screen: = maxi(16, int(round(native * k / 16.0)) * 16)
	UiStyle.apply_px(c, "b12" if bold or screen <= 16 else "p12", maxi(1, int(round(screen / k))))
	c.add_theme_constant_override("shadow_offset_x", maxi(1, int(round(screen / 16.0 / k))))
	c.add_theme_constant_override("shadow_offset_y", maxi(1, int(round(screen / 16.0 / k))))
	c.set_meta("no_pixel_aa", true)
	c.material = null
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST



static func rescale(root: Node, scale: float) -> void :
	k = scale
	for c in root.find_children("*", "Control", true, false):
		if c.has_meta("osrs"):
			var m: Array = c.get_meta("osrs")
			osrs(c, int(m[0]), bool(m[1]))



static func label(text: String, px: int, col: Color, wrap: = false) -> Label:
	var l: = Label.new()
	l.text = text
	osrs(l, px, px >= 20 or col == GOLD)
	l.add_theme_color_override("font_color", TEXT if px <= 14 and col == DIM else col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l



static func hud_label(text: String, px: int, col: Color, wrap: = false) -> Label:
	var l: = label(text, px, col, wrap)
	preload("res://ui_font.gd").hud(l, 16 if px <= 17 else 24, col)
	return l



static func button(text: String, cb: Callable, toggle: = false) -> Button:
	var b: = Button.new()
	b.text = text
	b.toggle_mode = toggle
	b.focus_mode = Control.FOCUS_NONE
	osrs(b, 18, true)
	b.add_theme_color_override("font_color", preload("res://polished_ui.gd").ORANGE)
	b.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.85))
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.85))
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.4, 0.37))
	b.add_theme_stylebox_override("normal", box(Color(0.19, 0.17, 0.16), EDGE, 2, 3))
	b.add_theme_stylebox_override("hover", box(Color(0.25, 0.21, 0.19), GOLD.darkened(0.3), 2, 3))
	b.add_theme_stylebox_override("pressed", box(CRIMSON, GOLD.darkened(0.15), 2, 3))
	b.add_theme_stylebox_override("hover_pressed", box(CRIMSON.lightened(0.08), GOLD, 2, 3))
	b.add_theme_stylebox_override("disabled", box(Color(0.13, 0.12, 0.11), Color(0.22, 0.2, 0.19), 2, 3))
	b.pressed.connect(cb)
	return b



static func go_button(b: Button) -> void :
	b.add_theme_stylebox_override("normal", box(PANEL, EDGE, 2))
	b.add_theme_stylebox_override("hover", box(PANEL, GOLD, 2))
	b.add_theme_stylebox_override("pressed", box(PANEL, GOLD, 2))




static func slot(tex: Texture2D, size: float, tip: = "") -> Control:
	var p: = PanelContainer.new()
	var sb: = box(SLOT, Color(0.26, 0.24, 0.22), 1, 3)
	sb.set_content_margin_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(size, size)
	p.tooltip_text = tip
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t)
	return p



static func tag(text: String, col: Color) -> Control:
	var p: = PanelContainer.new()
	var sb: = box(col, col.lightened(0.15), 1, 3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: = label(text, 14, Color(0.95, 0.92, 0.85))
	osrs(l, 14, true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

extends RefCounted






const UiFont: = preload("res://ui_font.gd")


static var _col_re: RegEx
static var _tag_re: RegEx


static func _tag_res() -> void :
	if _col_re == null:
		_col_re = RegEx.create_from_string("<col=([0-9a-fA-F]{6})>")
		_tag_re = RegEx.create_from_string("<[^>]*>")



static func tags_bb(s: String) -> String:
	_tag_res()
	var out: = _col_re.sub(s, "[color=#$1]", true).replace("</col>", "[/color]").replace("<str>", "[s]").replace("</str>", "[/s]")
	return _tag_re.sub(out.replace("<br>", " "), "", true)



static func untag(s: String) -> String:
	_tag_res()
	return _tag_re.sub(s, "", true)



static func tag_colour(s: String, fallback: Color) -> Color:
	_tag_res()
	var m: = _col_re.search(s)
	return Color("#" + m.get_string(1)) if m != null else fallback


const BG_SLOT: = Color("171614")
const BG_WINDOW: = Color("1c1b1a")
const BG_PANEL: = Color("262423")
const BG_CARD: = Color("2b2825")
const BG_CARD_ON: = Color("332921")

const EDGE_STONE: = Color("544d45")
const EDGE_BRASS: = Color("665733")
const EDGE_GOLD: = Color("cca347")
const RULE: = Color(0.8, 0.64, 0.28, 0.35)

const GOLD: = Color("f2cc6b")
const HEAD: = Color("ebe0bd")
const TEXT: = Color("dbd6c2")
const MUTED: = Color("a8a391")
const DIM: = Color("6e6b5c")

const CRIMSON: = Color("9e1c1f")
const GREEN: = Color("3b7833")
const GREEN_EDGE: = Color("73b359")
const FIX_RED: = Color("e07a6b")
const OK: = Color("99e680")
const ERROR: = Color("ff8c73")


const STYLES: = {
	"display": ["b12", 48], "title": ["b12", 40], "heading": ["b12", 32], "subheading": ["b12", 24], "body": ["p12", 24], 
	"caption": ["p12", 16], "tag_small": ["b12", 16], "label": ["b12", 16], "chat": ["p12", 16], 
}



static func size_of(style: String, k: = 1.0) -> int:
	var px: int = STYLES.get(style, STYLES["body"])[1]
	if px <= 16:
		return 16 * maxi(1, int(round(k)))
	return maxi(24, int(round(px * k / 8.0)) * 8)



static func filter_for(px: int) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_NEAREST if px % 16 == 0 else CanvasItem.TEXTURE_FILTER_LINEAR



static func font(kind: String) -> Font:
	return UiFont.get_scaled(kind)



static func apply_px(c: Control, kind: String, px: int) -> void :
	c.add_theme_font_override("font", font(kind))
	c.add_theme_font_size_override("font_size", px)
	c.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	c.add_theme_constant_override("shadow_offset_x", maxi(1, px / 16))
	c.add_theme_constant_override("shadow_offset_y", maxi(1, px / 16))
	c.texture_filter = filter_for(px)



static func apply(c: Control, style: String, k: = 1.0) -> void :
	apply_px(c, str(STYLES.get(style, STYLES["body"])[0]), size_of(style, k))


static func label(text: String, style: String, col: Color, k: = 1.0, wrap: = false) -> Label:
	var l: = Label.new()
	l.text = text
	apply(l, style, k)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l






static var _popup_k: = 0

static func osrs_popups(vh: float) -> void :


	var k: = maxi(1, int(round(preload("res://ui_scale.gd").screen())))
	if k == _popup_k:
		return
	_popup_k = k
	var t: = ThemeDB.get_default_theme()
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.2, 0.15, 0.97)
	sb.border_color = Color(0, 0, 0)
	sb.set_border_width_all(k)
	sb.content_margin_left = 4 * k
	sb.content_margin_right = 4 * k
	sb.content_margin_top = 2 * k
	sb.content_margin_bottom = 2 * k
	t.set_stylebox("panel", "TooltipPanel", sb)
	t.set_font("font", "TooltipLabel", UiFont.get_scaled("p12"))
	t.set_font_size("font_size", "TooltipLabel", 16 * k)
	t.set_color("font_color", "TooltipLabel", Color.WHITE)
	t.set_color("font_shadow_color", "TooltipLabel", Color(0, 0, 0, 0))

	var img: = Image.create(7 * k, 7 * k, false, Image.FORMAT_RGBA8)
	img.fill(Color("5d5447"))
	for i in range(k, 6 * k):
		for j in range(k, 2 * k):
			for p in [Vector2i(i, j), Vector2i(i, 7 * k - 1 - j), Vector2i(j, i), Vector2i(7 * k - 1 - j, i)]:
				img.set_pixelv(p, Color(0, 0, 0))
	var menu: = StyleBoxTexture.new()
	menu.texture = ImageTexture.create_from_image(img)
	menu.set_texture_margin_all(3 * k)
	menu.set_content_margin_all(4 * k)
	t.set_stylebox("panel", "PopupMenu", menu)
	t.set_stylebox("hover", "PopupMenu", StyleBoxEmpty.new())
	t.set_font("font", "PopupMenu", UiFont.get_scaled("b12"))
	t.set_font_size("font_size", "PopupMenu", 16 * k)
	t.set_color("font_color", "PopupMenu", Color(1, 1, 1))
	t.set_color("font_hover_color", "PopupMenu", Color(1, 1, 0))
	t.set_color("font_disabled_color", "PopupMenu", Color("a8a391"))
	t.set_color("font_outline_color", "PopupMenu", Color(0, 0, 0))
	t.set_constant("outline_size", "PopupMenu", 0)
	t.set_constant("v_separation", "PopupMenu", 2 * k)

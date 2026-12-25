extends CanvasLayer








signal play(player_name: String, password: String, invite: String)
signal mail_requested(player_name: String)
signal quit_requested
signal settings_requested

const UiFont: = preload("res://ui_font.gd")
const UiStyle: = preload("res://ui_style.gd")
const FONT: = "b12"
const Updater: = preload("res://updater.gd")
const DESIGN: = Vector2(1672, 941)
const SAVE: = "user://menu.cfg"
const PolishedUi: = preload("res://polished_ui.gd")
const AssetBundle: = preload("res://asset_bundle.gd")
const LOGO_AR: = 1100.0 / 573.0
const RAIL_W: = 540.0
const RAIL_FADE: = 400.0


const SEA_SHADER: = "shader_type canvas_item;\r\nuniform sampler2D fog_tex : repeat_enable, filter_linear;\r\nconst float HORIZON = 575.0 / 1008.0;\r\nconst vec2 FOCUS = vec2(0.45, 0.56);\r\nvec2 zoomed(vec2 uv) { return FOCUS + (uv - FOCUS) / (1.0 + 0.03 * (0.5 - 0.5 * cos(TIME * 6.2831853 / 44.0))); }\r\nfloat fog(vec2 uv, float y0, float speed) {\r\n\tfloat v = (uv.y - y0) / 0.297;\r\n\tif (v <= 0.0 || v >= 1.0) return 0.0;\r\n\tfloat n = texture(fog_tex, vec2(uv.x / 0.747 + TIME * speed, v)).r;\r\n\tfloat env = sin(3.14159265 * v);\r\n\treturn clamp((n - 0.35) * 2.2, 0.0, 1.0) * env * env;\r\n}\r\nvoid fragment() {\r\n\tvec2 uv = zoomed(UV);\r\n\tif (uv.y > HORIZON) {\r\n\t\tfloat k = (uv.y - HORIZON) / (1.0 - HORIZON);\r\n\t\tfloat amp = 0.3 + 3.2 * k * k;\r\n\t\tfloat iy = uv.y / TEXTURE_PIXEL_SIZE.y;\r\n\t\tuv.x += TEXTURE_PIXEL_SIZE.x * amp * (sin(iy * 0.11 + TIME * 1.9) + 0.6 * sin(iy * 0.031 - TIME * 1.2));\r\n\t\tuv.y = max(HORIZON, uv.y + TEXTURE_PIXEL_SIZE.y * 0.6 * amp * sin(iy * 0.07 + TIME * 1.3));\r\n\t}\r\n\tvec4 c = texture(TEXTURE, uv);\r\n\tfloat past_bow = smoothstep(820.0 / 1920.0, 1010.0 / 1920.0, uv.x);\r\n\tfloat y0 = HORIZON - 0.297 * 0.62;\r\n\tc.rgb = mix(c.rgb, vec3(0.925), fog(uv, y0, 0.0059) * 0.2 * past_bow);\r\n\tc.rgb = mix(c.rgb, vec3(0.925), fog(uv + vec2(0.31, 0.0), y0 + 0.037, 0.0111) * 0.13 * past_bow);\r\n\tCOLOR = c;\r\n}\r\n"




























const FG_SHADER: = "shader_type canvas_item;\r\nconst vec2 FOCUS = vec2(0.45, 0.56);\r\nvoid fragment() {\r\n\tCOLOR = texture(TEXTURE, FOCUS + (UV - FOCUS) / (1.0 + 0.03 * (0.5 - 0.5 * cos(TIME * 6.2831853 / 44.0))));\r\n}\r\n"





const BONE: = Color(0.86, 0.83, 0.72)
const GOLD: = UiStyle.GOLD
const BUTTONS: = [
	["settings", "Settings", ""], 
	["exit", "Exit", ""], 
]

var _bg: TextureRect
var _fg: TextureRect
var _rail: Control
var _skin: Control
var _logo: TextureRect
var _buttons: Array = []
var _panel: Control
var _panel_title: Label
var _panel_text: Label
var _name_edit: LineEdit
var _go: Control
var _pass_edit: LineEdit
var _code_edit: LineEdit
var _again_edit: LineEdit
var _show_pw: Button
var _mode: Button
var _forgot: Button
var _mailme: Button
var _creating: = false
var resetting: = false
var in_lobby: = false
var _foot: Label
var _s: = 1.0
var waiting: = false
var _wait_t: = 0.0
var updater: Updater
var _upd_open: = false
var _upd_bar: ProgressBar
var _zip: Button



class Plate extends Control:
	signal pressed
	var kind: = ""
	var title: = ""
	var sub: = ""
	var s: = 1.0
	var hover: = false
	var down: = false
	var enabled: = true
	var selected: = false
	var font_px: = 31.0
	var interactive: = true
	var go: = false
	var centered: = false
	var title_cap: = 0
	var sub_cap: = 0
	var polished: = false
	var row_px: = Vector2i.ZERO
	var red: = false
	var _sub_layer: Control
	var sub_filter: = CanvasItem.TEXTURE_FILTER_LINEAR
	static var _stone: Texture2D

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect( func():
			hover = interactive
			queue_redraw())
		mouse_exited.connect( func():
			hover = false
			down = false
			queue_redraw())

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and enabled and interactive:
			if ev.pressed:
				down = true
			elif down:
				down = false
				pressed.emit()
			queue_redraw()

	func _draw() -> void :
		if polished:
			_draw_polished()
			return
		var r: = Rect2(Vector2.ZERO, size)
		var lit: = (hover and enabled) or selected
		var sb: = StyleBoxFlat.new()
		sb.bg_color = Color(0.215, 0.225, 0.19, 0.96) if lit else Color(0.135, 0.145, 0.125, 0.93)
		if down:
			sb.bg_color = Color(0.1, 0.105, 0.09, 0.96)
		sb.border_color = Color(0.8, 0.64, 0.28) if lit else Color(0.045, 0.045, 0.04)
		if go:
			sb.bg_color = UiStyle.GREEN.darkened(0.15) if down else (UiStyle.GREEN.lightened(0.12) if lit else UiStyle.GREEN)
			sb.border_color = UiStyle.GREEN_EDGE.lightened(0.25) if lit else UiStyle.GREEN_EDGE
		elif load("res://polished_ui.gd").glass:
			sb.bg_color.a = clampf(load("res://polished_ui.gd").glass_alpha * 1.45, 0.25, 0.95)
		sb.set_border_width_all(maxi(int(round(3.0 * s)), 2))
		sb.set_corner_radius_all(int(round(7.0 * s)))
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = int(round(6.0 * s))
		sb.shadow_offset = Vector2(0, 3.0 * s)
		draw_style_box(sb, r)

		var inset: = 5.0 * s
		var a: = Vector2(inset, inset)
		var b: = Vector2(size.x - inset, size.y - inset)
		var w: = maxf(1.0, round(1.5 * s))
		draw_line(a, Vector2(b.x, a.y), Color(1, 1, 1, 0.13), w)
		draw_line(a, Vector2(a.x, b.y), Color(1, 1, 1, 0.09), w)
		draw_line(Vector2(a.x, b.y), b, Color(0, 0, 0, 0.35), w)
		draw_line(Vector2(b.x, a.y), b, Color(0, 0, 0, 0.3), w)
		var off: = Vector2(0, 2.0 * s) if down else Vector2.ZERO
		if kind != "":
			_icon(Vector2(size.y * 0.63, size.y * 0.5) + off, size.y * 0.3)
		var tx: = _text_x()
		var col: = (Color(1, 1, 1) if go else GOLD) if enabled else Color(0.6, 0.58, 0.5)
		var ft: = _capped(UiFont.snap(font_px * s * 1.2), title_cap)
		var fs: = _capped(UiFont.snap(18.0 * s), sub_cap)

		var tp: = title_px()
		var sp: = sub_px()
		if centered:
			tx = (size.x - UiFont.get_scaled(FONT).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, tp).x) * 0.5
		if sub == "":
			_text(title, Vector2(tx, size.y * 0.5 + tp * 0.36) + off, tp, col)
		else:


			var cap: = UiFont.get_scaled(FONT).get_ascent(ft) * 0.9
			var base: = (size.y - block_height(ft, fs)) * 0.5 + cap
			_text(title, Vector2(tx, base) + off, tp, col)
			_text(sub, Vector2(tx, base + fs) + off, sp, UiStyle.TEXT if enabled else Color(0.55, 0.54, 0.5), "p12")



	func _draw_polished() -> void :
		if _stone == null:
			_stone = ImageTexture.create_from_image(AssetBundle.image("res://assets/ui/slayer/button_reference.png"))
		var r: = Rect2(Vector2.ZERO, size)
		var lit: = (hover and enabled) or selected
		var patch: = Rect2(28, 18, 32, 36)
		var w: = maxf(1.0, round(1.5 * s))
		var P = load("res://polished_ui.gd")
		if P.glass and not go:
			var sb: StyleBoxFlat = P.glass_box(lit)
			if red:
				sb.bg_color = Color(0.42, 0.07, 0.05, maxf(sb.bg_color.a, 0.7))
			if down:
				sb.bg_color = sb.bg_color.darkened(0.3)
			sb.set_border_width_all(int(w))
			draw_style_box(sb, r)
		else:
			if go:
				draw_rect(r, UiStyle.GREEN.darkened(0.15) if down else (UiStyle.GREEN.lightened(0.12) if lit else UiStyle.GREEN))
				draw_texture_rect_region(_stone, r, patch, Color(1, 1, 1, 0.22))
			else:
				draw_texture_rect_region(_stone, r, patch, Color(0.8, 0.8, 0.8) if down else Color(1, 1, 1))
			draw_rect(r, Color("1d1913"), false, w)
			draw_rect(Rect2(w, w, size.x - 2.0 * w, w), Color("82745c"))
			draw_rect(Rect2(w, w, w, size.y - 2.0 * w), Color("756850"))
			draw_rect(Rect2(w, size.y - 2.0 * w, size.x - 2.0 * w, w), Color("282119"))
			draw_rect(Rect2(size.x - 2.0 * w, w, w, size.y - 2.0 * w), Color("282119"))
			if red:
				draw_rect(Rect2(w * 2.0, w * 2.0, size.x - 4.0 * w, size.y - 4.0 * w), Color(0.42, 0.07, 0.05, 0.85))
			if lit and not go:
				draw_rect(Rect2(w, w, size.x - 2.0 * w, size.y - 2.0 * w), Color("d4ad40"), false, w)
		if row_px != Vector2i.ZERO:
			_draw_row(lit, w)
			return
		var tp: = fit_px(FONT, title, _capped(UiFont.snap(font_px * s * 1.2), title_cap), size.x - 16.0 * s)
		var tw: = UiFont.get_scaled(FONT).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, tp).x
		var col: = Color(1, 1, 1) if go else (PolishedUi.GOLD if lit else PolishedUi.ORANGE)
		if not enabled:
			col = Color(0.6, 0.58, 0.5)
		var off: = Vector2(0, 2.0 * s) if down else Vector2.ZERO
		_text(title, Vector2((size.x - tw) * 0.5, size.y * 0.5 + tp * 0.36) + off, tp, col)



	func _draw_row(lit: bool, w: float) -> void :
		var off: = Vector2(0, w) if down else Vector2.ZERO
		if kind != "":
			_icon(Vector2(size.y * 0.62, size.y * 0.5) + off, size.y * 0.27)
		var col: = PolishedUi.GOLD if lit or red else PolishedUi.ORANGE
		if not enabled:
			col = Color(0.6, 0.58, 0.5)
		var f: = UiFont.get_scaled(FONT)
		_text(title, Vector2(row_text_x(), (size.y - f.get_height(row_px.x)) * 0.5 + f.get_ascent(row_px.x)) + off, row_px.x, col)
		if sub == "":
			return
		if _sub_layer == null:
			_sub_layer = Control.new()
			_sub_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_sub_layer.draw.connect( func():
				var p: = UiFont.get_scaled("p12")
				var room: = size.x - row_text_x() - row_title_w() - size.y * 0.4
				var shown: = sub_fitted(room)
				var sw: = p.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, row_px.y).x
				var at: = Vector2(size.x - size.y * 0.3 - sw, (size.y - p.get_height(row_px.y)) * 0.5 + p.get_ascent(row_px.y))
				var d: = Vector2(0, w) if down else Vector2.ZERO
				var font: = p
				_sub_layer.draw_string(font, (at + d).floor() + Vector2(1, 1), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, row_px.y, Color(0, 0, 0, 0.9))
				_sub_layer.draw_string(font, (at + d).floor(), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, row_px.y, UiStyle.MUTED if enabled else Color(0.55, 0.54, 0.5)))
			add_child(_sub_layer)
		_sub_layer.texture_filter = sub_filter
		_sub_layer.size = size
		_sub_layer.queue_redraw()


	func row_text_x() -> float:
		return size.y * 1.3 if kind != "" else size.y * 0.4

	func row_title_w() -> float:
		return UiFont.get_scaled(FONT).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, row_px.x).x

	func sub_fitted(room: float) -> String:
		var p: = UiFont.get_scaled("p12")
		var shown: = sub
		while shown != "" and p.get_string_size(shown + ("" if shown == sub else "..."), HORIZONTAL_ALIGNMENT_LEFT, -1, row_px.y).x > room:
			shown = shown.substr(0, shown.length() - 1).strip_edges()
		return sub if shown == sub else (shown + "..." if shown != "" else "")


	func _text_x() -> float:
		return size.y * 1.28 if kind != "" else size.y * 0.32


	static func fit_px(font_kind: String, text: String, px: int, room: float) -> int:
		if text == "":
			return px
		var f: = UiFont.get_scaled(font_kind)
		while px > 16 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 8
		return px


	func text_room() -> float:
		return size.x - 8.0 * s if centered else size.x - _text_x() - size.y * 0.25

	func _capped(px: int, cap: int) -> int:
		return mini(px, cap) if cap > 0 else px


	func title_px() -> int:
		return fit_px(FONT, title, _capped(UiFont.snap(font_px * s * 1.2), title_cap), text_room())

	func sub_px() -> int:
		return fit_px("p12", sub, _capped(UiFont.snap(18.0 * s), sub_cap), text_room())


	static func text_sizes(font_px: float, s: float) -> Vector2i:
		return Vector2i(UiFont.snap(font_px * s * 1.2), UiFont.snap(18.0 * s))


	static func block_height(ft: int, fs: int) -> float:
		return UiFont.get_scaled(FONT).get_ascent(ft) * 0.9 + fs + UiFont.get_scaled("p12").get_descent(fs)



	func _text(text: String, at: Vector2, px: int, col: Color, kind: = FONT) -> void :
		var font: = UiFont.get_scaled(kind)
		at = at.floor()
		var d: = maxf(1.0, float(px / 16))
		draw_string(font, at + Vector2(d, d), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0, 0, 0.9))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

	func _icon(c: Vector2, r: float) -> void :
		var col: = BONE if enabled else Color(0.55, 0.54, 0.48)
		var dark: = Color(0.09, 0.09, 0.08)
		match kind:
			"play":

				for sgn in [-1.0, 1.0]:
					var dir: = Vector2(sgn * 0.72, -0.72)
					var side: = Vector2(dir.y, - dir.x)
					var tip: Vector2 = c + dir * r * 1.15
					var hilt: Vector2 = c - dir * r * 0.55
					draw_line(hilt, tip, dark, r * 0.34)
					draw_line(hilt, tip, col, r * 0.2)
					draw_colored_polygon(PackedVector2Array([tip + dir * r * 0.22, tip + side * r * 0.1, tip - side * r * 0.1]), col)
					draw_line(hilt + side * r * 0.38, hilt - side * r * 0.38, dark, r * 0.3)
					draw_line(hilt + side * r * 0.34, hilt - side * r * 0.34, col, r * 0.17)
					draw_line(hilt, hilt - dir * r * 0.42, dark, r * 0.26)
					draw_line(hilt, hilt - dir * r * 0.4, col.darkened(0.25), r * 0.14)
					draw_circle(hilt - dir * r * 0.47, r * 0.11, col)
			"practice":

				var pts: = PackedVector2Array()
				for i in 13:
					var ang: = PI + PI * float(i) / 12.0
					pts.append(c + Vector2(cos(ang) * r * 0.86, sin(ang) * r * 1.0 - r * 0.05))
				pts.append(c + Vector2(r * 0.86, r * 0.55))
				pts.append(c + Vector2(r * 0.42, r * 1.05))
				pts.append(c + Vector2(0, r * 0.78))
				pts.append(c + Vector2( - r * 0.42, r * 1.05))
				pts.append(c + Vector2( - r * 0.86, r * 0.55))
				draw_colored_polygon(pts, col)
				draw_rect(Rect2(c + Vector2( - r * 0.62, - r * 0.16), Vector2(r * 1.24, r * 0.2)), dark)
				draw_rect(Rect2(c + Vector2( - r * 0.07, - r * 0.16), Vector2(r * 0.14, r * 0.95)), dark)
				draw_line(c + Vector2(0, - r * 1.05), c + Vector2(0, - r * 0.2), col.darkened(0.3), r * 0.1)
				for k in 3:
					draw_rect(Rect2(c + Vector2( - r * 0.48, r * (0.22 + 0.2 * k)), Vector2(r * 0.26, r * 0.08)), dark)
					draw_rect(Rect2(c + Vector2(r * 0.22, r * (0.22 + 0.2 * k)), Vector2(r * 0.26, r * 0.08)), dark)
			"leaderboards":
				var hs: = [0.75, 1.55, 1.1]
				for k in 3:
					var bw: = r * 0.52
					var x: = c.x - r * 0.95 + k * r * 0.68
					var bh: float = r * hs[k]
					draw_rect(Rect2(x, c.y + r * 0.85 - bh, bw, bh), col)
					draw_rect(Rect2(x + bw * 0.72, c.y + r * 0.85 - bh, bw * 0.28, bh), col.darkened(0.25))
				draw_rect(Rect2(c.x - r * 1.1, c.y + r * 0.85, r * 2.2, r * 0.12), col.darkened(0.15))
			"settings":
				var teeth: = 8
				var pts2: = PackedVector2Array()
				for i in teeth * 4:
					var ang2: = TAU * float(i) / float(teeth * 4) - TAU / float(teeth * 8)
					var rad: = r * (1.08 if (i % 4) < 2 else 0.8)
					pts2.append(c + Vector2(cos(ang2), sin(ang2)) * rad)
				draw_colored_polygon(pts2, col)
				draw_circle(c, r * 0.36, dark)
			"exit":

				draw_rect(Rect2(c + Vector2( - r * 0.95, - r * 1.0), Vector2(r * 1.25, r * 2.0)), col, false, maxf(r * 0.16, 1.5))
				draw_colored_polygon(PackedVector2Array([c + Vector2( - r * 0.95, - r * 1.0), c + Vector2( - r * 0.15, - r * 0.72), c + Vector2( - r * 0.15, r * 1.25), c + Vector2( - r * 0.95, r * 1.0)]), col)
				draw_circle(c + Vector2( - r * 0.33, r * 0.2), r * 0.09, dark)
				draw_line(c + Vector2(r * 0.15, 0), c + Vector2(r * 1.0, 0), col, r * 0.2)
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 1.3, 0), c + Vector2(r * 0.85, - r * 0.36), c + Vector2(r * 0.85, r * 0.36)]), col)
			"controls":

				var body: = Rect2(c + Vector2( - r * 0.62, - r * 1.0), Vector2(r * 1.24, r * 2.0))
				var sb: = StyleBoxFlat.new()
				sb.bg_color = col
				sb.set_corner_radius_all(int(r * 0.6))
				draw_style_box(sb, body)
				draw_line(c + Vector2( - r * 0.62, - r * 0.2), c + Vector2(r * 0.62, - r * 0.2), dark, maxf(r * 0.12, 1.5))
				draw_line(c + Vector2(0, - r * 1.0), c + Vector2(0, - r * 0.2), dark, maxf(r * 0.12, 1.5))
				draw_line(c + Vector2(0, - r * 0.78), c + Vector2(0, - r * 0.45), col.darkened(0.35), maxf(r * 0.2, 2.0))
			"graphics":

				draw_circle(c + Vector2(r * 0.45, - r * 0.55), r * 0.32, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2( - r * 1.1, r * 0.9), c + Vector2( - r * 0.35, - r * 0.45), c + Vector2(r * 0.4, r * 0.9)]), col)
				draw_colored_polygon(PackedVector2Array([c + Vector2( - r * 0.05, r * 0.9), c + Vector2(r * 0.55, r * 0.05), c + Vector2(r * 1.1, r * 0.9)]), col.darkened(0.2))
			"sound":

				draw_rect(Rect2(c + Vector2( - r * 1.0, - r * 0.32), Vector2(r * 0.45, r * 0.64)), col)
				draw_colored_polygon(PackedVector2Array([c + Vector2( - r * 0.6, - r * 0.32), c + Vector2(r * 0.05, - r * 0.85), c + Vector2(r * 0.05, r * 0.85), c + Vector2( - r * 0.6, r * 0.32)]), col)
				draw_arc(c + Vector2(r * 0.05, 0), r * 0.5, -0.9, 0.9, 12, col, maxf(r * 0.14, 1.5))
				draw_arc(c + Vector2(r * 0.05, 0), r * 0.9, -0.9, 0.9, 16, col, maxf(r * 0.14, 1.5))
			"help":

				for sgn in [-1.0, 1.0]:
					draw_colored_polygon(PackedVector2Array([c + Vector2(sgn * r * 0.08, - r * 0.62), c + Vector2(sgn * r * 1.1, - r * 0.82), 
						c + Vector2(sgn * r * 1.1, r * 0.78), c + Vector2(sgn * r * 0.08, r * 0.95)]), col)
					for k in 3:
						var y: = - r * 0.38 + k * r * 0.38
						draw_line(c + Vector2(sgn * r * 0.3, y), c + Vector2(sgn * r * 0.88, y - r * 0.1), dark, maxf(r * 0.1, 1.2))
			"mods":

				var sq: = Rect2(c + Vector2( - r * 0.8, - r * 0.6), Vector2(r * 1.4, r * 1.4))
				draw_rect(sq, col)
				draw_circle(c + Vector2( - r * 0.1, - r * 0.72), r * 0.3, col)
				draw_circle(c + Vector2(r * 0.72, r * 0.1), r * 0.3, col)
			"notes":

				draw_rect(Rect2(c + Vector2( - r * 0.72, - r * 0.8), Vector2(r * 1.44, r * 1.8)), col)
				draw_rect(Rect2(c + Vector2( - r * 0.88, - r * 1.05), Vector2(r * 1.76, r * 0.34)), col.darkened(0.25))
				for k in 4:
					var y2: = - r * 0.32 + k * r * 0.34
					draw_line(c + Vector2( - r * 0.45, y2), c + Vector2(r * (0.45 if k < 3 else 0.1), y2), dark, maxf(r * 0.12, 1.2))
			"bug":

				for sgn in [-1.0, 1.0]:
					for k in 3:
						var y3: = - r * 0.2 + k * r * 0.45
						draw_line(c + Vector2(sgn * r * 0.4, y3), c + Vector2(sgn * r * 1.0, y3 + (k - 1) * r * 0.25), col, maxf(r * 0.12, 1.5))
				draw_circle(c + Vector2(0, - r * 0.72), r * 0.3, col)
				draw_circle(c + Vector2(0, r * 0.22), r * 0.62, col)
				draw_line(c + Vector2(0, - r * 0.3), c + Vector2(0, r * 0.8), dark, maxf(r * 0.1, 1.2))
			"store":

				for k in 3:
					var cr: = Rect2(c + Vector2( - r * 1.1 + k * r * 0.06, r * (0.45 - k * 0.48)), Vector2(r * 1.15, r * 0.38))
					draw_rect(cr.grow(maxf(r * 0.06, 1.0)), dark)
					draw_rect(cr, col.darkened(0.12 * (2 - k)))
					draw_line(Vector2(cr.position.x, cr.end.y - r * 0.12), Vector2(cr.end.x, cr.end.y - r * 0.12), col.darkened(0.35), maxf(r * 0.06, 1.0))
				var cc: = c + Vector2(r * 0.45, 0)
				draw_circle(cc, r * 0.76, dark)
				draw_circle(cc, r * 0.66, col)
				draw_arc(cc, r * 0.42, 0.0, TAU, 20, dark, maxf(r * 0.1, 1.2))
				draw_circle(cc, r * 0.15, col.darkened(0.3))
			"power":

				draw_arc(c, r * 0.85, - PI * 0.5 + 0.6, PI * 1.5 - 0.6, 32, col, maxf(r * 0.2, 2.0))
				draw_line(c + Vector2(0, - r * 1.05), c + Vector2(0, - r * 0.1), col, maxf(r * 0.2, 2.0))



func _new_theme() -> Theme:
	var t: = Theme.new()
	t.default_font = UiFont.get_scaled(FONT)
	return t




func _style_child(c: Node) -> void :
	if c is Control and c != _bg and c != _fg and c != _logo:
		var ctl: = c as Control
		ctl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if ctl.theme == null:
			ctl.theme = _new_theme()


func _ready() -> void :
	layer = 120
	_hide_world.call_deferred()
	child_entered_tree.connect(_style_child)
	_bg = TextureRect.new()
	_bg.texture = _texture("sea_back.jpg")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	var still: = OS.has_feature("android")

	if not still:
		_bg.material = _shader(SEA_SHADER)
		var fog: = NoiseTexture2D.new()
		fog.width = 512
		fog.height = 160
		fog.seamless = true
		fog.normalize = true
		var noise: = FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
		noise.frequency = 0.016
		noise.fractal_octaves = 3
		fog.noise = noise
		(_bg.material as ShaderMaterial).set_shader_parameter("fog_tex", fog)
	add_child(_bg)
	if _bg.texture == null:
		var plain: = ColorRect.new()
		plain.color = Color(0.06, 0.07, 0.1)
		plain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(plain)
	_fg = TextureRect.new()
	_fg.texture = _texture("sea_fg.png")
	_fg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not still:
		_fg.material = _shader(FG_SHADER)
	add_child(_fg)
	_rail = Control.new()
	_rail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail.draw.connect(_draw_rail)
	add_child(_rail)
	_logo = TextureRect.new()
	_logo.texture = _texture("logo_skull.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	for d in BUTTONS:
		if d[0] == "exit" and OS.has_feature("web"):
			continue
		var p: = Plate.new()
		p.polished = true
		p.title = d[1]
		p.sub = d[2]
		p.pressed.connect(_on_button.bind(d[0]))
		add_child(p)
		_buttons.append(p)

	_panel = Control.new()
	_panel.visible = false
	add_child(_panel)
	_skin = preload("res://concept_skin.gd").new()
	_skin.texture = ImageTexture.create_from_image(AssetBundle.image("res://assets/ui/slayer/selector_reference.png"))
	_skin.mouse_filter = Control.MOUSE_FILTER_STOP
	_skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(_skin)
	_panel_title = Label.new()
	_panel_title.add_theme_color_override("font_color", PolishedUi.GOLD)
	_panel_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_panel_title.clip_text = true
	_panel.add_child(_panel_title)
	_panel_text = Label.new()
	_panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_text.add_theme_color_override("font_color", PolishedUi.ORANGE)
	_panel_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_panel_text.add_theme_font_override("font", UiFont.get_scaled(FONT))
	_panel.add_child(_panel_text)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Your name"
	_name_edit.max_length = 12
	_name_edit.text = _saved_name()
	_name_edit.text_submitted.connect( func(_t): _enter())
	var box: = PolishedUi.box(false, true)
	box.content_margin_left = 12
	box.content_margin_right = 12
	_name_edit.add_theme_stylebox_override("normal", box)
	_name_edit.add_theme_stylebox_override("focus", box)
	_name_edit.add_theme_font_override("font", UiFont.get_scaled("p12"))
	_name_edit.add_theme_color_override("font_color", Color(0.95, 0.93, 0.85))
	_name_edit.add_theme_color_override("font_placeholder_color", UiStyle.MUTED)
	_panel.add_child(_name_edit)
	_pass_edit = _name_edit.duplicate() as LineEdit
	_pass_edit.placeholder_text = "Password"
	_pass_edit.secret = true
	_pass_edit.max_length = 64
	_pass_edit.text = ""
	_pass_edit.select_all_on_focus = true
	_pass_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	_panel.add_child(_pass_edit)
	_code_edit = _name_edit.duplicate() as LineEdit
	_code_edit.placeholder_text = "Invite code"
	_code_edit.max_length = 24
	_code_edit.text = ""
	_panel.add_child(_code_edit)
	_mode = Button.new()
	_mode.flat = true
	_mode.focus_mode = Control.FOCUS_NONE
	_mode.add_theme_color_override("font_color", PolishedUi.ORANGE)
	_mode.add_theme_color_override("font_hover_color", PolishedUi.GOLD)
	_mode.add_theme_color_override("font_pressed_color", PolishedUi.GOLD)
	_mode.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_mode.add_theme_constant_override("shadow_offset_x", 1)
	_mode.add_theme_constant_override("shadow_offset_y", 1)
	_mode.pressed.connect( func():
		if resetting:
			resetting = false
		else:
			_creating = not _creating
		_show_panel(_title(), _play_text(), true))
	_panel.add_child(_mode)
	_again_edit = _pass_edit.duplicate() as LineEdit
	for f: LineEdit in [_pass_edit, _code_edit, _again_edit]:
		f.text_submitted.connect( func(_t): _enter())
	_show_pw = _mode.duplicate(0) as Button
	_show_pw.pressed.connect( func(): _hide_password( not _pass_edit.secret))
	_panel.add_child(_show_pw)
	_hide_password(true)
	_panel.add_child(_again_edit)
	_forgot = _mode.duplicate(0) as Button
	_forgot.text = "Forgot password?"
	_forgot.pressed.connect( func():
		resetting = true
		_creating = false
		_show_panel(_title(), _play_text(), true)
		_code_edit.grab_focus())
	_panel.add_child(_forgot)
	_mailme = _mode.duplicate(0) as Button
	_mailme.text = "Email me a code"
	_mailme.pressed.connect(_ask_mail)
	_panel.add_child(_mailme)
	var go: = Plate.new()
	go.title = "Enter the Bastion"
	go.go = true
	go.polished = true
	go.pressed.connect(_enter)
	_panel.add_child(go)
	_go = go
	_upd_bar = ProgressBar.new()
	_upd_bar.show_percentage = false
	_upd_bar.max_value = 1.0
	var bar_fill: = StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.8, 0.64, 0.28)
	bar_fill.set_corner_radius_all(3)
	_upd_bar.add_theme_stylebox_override("background", box)
	_upd_bar.add_theme_stylebox_override("fill", bar_fill)
	_upd_bar.visible = false
	_panel.add_child(_upd_bar)
	_zip = _mode.duplicate(0) as Button
	_zip.text = "Download the full game instead"
	_zip.visible = false
	_zip.pressed.connect( func(): OS.shell_open(updater.zip_url()))
	_panel.add_child(_zip)
	_foot = Label.new()
	_foot.text = "Skull Slayer  -  " + _version()
	_foot.add_theme_color_override("font_color", UiStyle.TEXT)
	_foot.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_foot.add_theme_font_override("font", UiStyle.font("p12"))
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_foot)
	get_viewport().size_changed.connect(_layout)
	_layout()
	updater = Updater.new()
	updater.changed.connect(_on_update)
	add_child(updater)



func _version() -> String:
	if not OS.has_feature("editor"):
		var vf: = Updater.install_dir().path_join("version.txt")
		var baked: = Updater.build_version()
		if baked != "" or FileAccess.file_exists(vf):
			var offline: = updater != null and updater.state == Updater.OFFLINE
			return (baked if baked != "" else FileAccess.get_file_as_string(vf).strip_edges()) + ("  (could not check for updates)" if offline else "")
	return "alpha"


func _texture(file: String) -> Texture2D:
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/" + file))
	return ImageTexture.create_from_image(img) if img != null else null


func _shader(code: String) -> ShaderMaterial:
	var sh: = Shader.new()
	sh.code = code
	var m: = ShaderMaterial.new()
	m.shader = sh
	return m



func _draw_rail() -> void :
	var vp: = _rail.size
	var u: = vp.y / 1080.0
	var x1: = vp.x - RAIL_W * u
	var x0: = x1 - RAIL_FADE * u
	var dark: = Color(12.0 / 255.0, 10.0 / 255.0, 8.0 / 255.0, 0.9)
	var clear: = Color(dark, 0.0)
	_rail.draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, vp.y), Vector2(x0, vp.y)]), 
		PackedColorArray([clear, dark, dark, clear]))
	_rail.draw_rect(Rect2(x1, 0, vp.x - x1, vp.y), dark)
	_rail.draw_rect(Rect2(x1, 0, maxf(1.0, round(2.0 * u)), vp.y), Color(204.0 / 255.0, 163.0 / 255.0, 71.0 / 255.0, 0.28))



func _rail_col() -> Vector2:
	var vp: = get_viewport().get_visible_rect().size
	var u: = vp.y / 1080.0
	return Vector2(vp.x - (RAIL_W - 30.0) * u, 480.0 * u)


func _saved_name() -> String:
	var cf: = ConfigFile.new()
	if cf.load(SAVE) == OK:
		return str(cf.get_value("player", "name", ""))
	return ""



func remember_name(player_name: String) -> void :
	_name_edit.text = player_name
	var cf: = ConfigFile.new()
	cf.load(SAVE)
	cf.set_value("player", "name", player_name)
	cf.save(SAVE)




func _layout() -> void :
	var vp: = get_viewport().get_visible_rect().size
	_s = minf(vp.y / DESIGN.y, vp.x / DESIGN.x * 1.25)
	var s: = _s
	var u: = vp.y / 1080.0
	var col: = _rail_col()
	_rail.queue_redraw()
	_logo.position = Vector2(col.x, 70.0 * u)
	_logo.size = Vector2(col.y, col.y / LOGO_AR)
	for c in _panel.get_children():
		if c is Plate:
			(c as Plate).s = s
			(c as Plate).queue_redraw()
	_panel_title.add_theme_font_size_override("font_size", UiFont.snap(24.0 * s))
	_panel_text.add_theme_font_size_override("font_size", UiFont.snap(16.0 * s))
	var fp: = UiFont.snap(16.0 * s)
	_foot.add_theme_font_size_override("font_size", fp)
	_foot.add_theme_constant_override("shadow_offset_x", maxi(1, fp / 16))
	_foot.add_theme_constant_override("shadow_offset_y", maxi(1, fp / 16))
	_foot.size = Vector2(col.y, 80.0 * u)
	_foot.position = Vector2(col.x, vp.y - 14.0 * u - _foot.size.y)
	_layout_play()
	if _upd_open:
		_show_update()
	_place_buttons()




func _fit_panel(body_h: float) -> void :
	var vp: = get_viewport().get_visible_rect().size
	var u: = vp.y / 1080.0
	var col: = _rail_col()
	var head: = 56.0 * u
	_panel.size = Vector2(col.y, head + body_h + 12.0 * u)
	_panel_title.position = Vector2(24.0 * u, 2.0 * u)
	_panel_title.size = Vector2(col.y - 48.0 * u, head - 4.0 * u)
	_skin.set("header_y", head)
	_skin.set("footer_y", _panel.size.y - 8.0)
	_skin.queue_redraw()
	var limit: = _buttons_top() - 14.0 * u
	var y: = minf(380.0 * u, limit - _panel.size.y)
	var logo_top: = 70.0 * u
	var logo_h: = col.y / LOGO_AR
	if y < logo_top + logo_h + 10.0 * u:
		logo_top = 24.0 * u
		logo_h = clampf(y - 10.0 * u - logo_top, 60.0 * u, logo_h)
	_logo.position = Vector2(col.x + (col.y - logo_h * LOGO_AR) * 0.5, logo_top)
	_logo.size = Vector2(logo_h * LOGO_AR, logo_h)
	_panel.position = Vector2(col.x, maxf(y, logo_top + logo_h + 10.0 * u))



func _buttons_top() -> float:
	var vp: = get_viewport().get_visible_rect().size
	var u: = vp.y / 1080.0
	return vp.y - (28.0 + 56.0 + 34.0) * u



func _text_h(text: String, width: float) -> float:
	var px: = _panel_text.get_theme_font_size("font_size")
	return UiFont.get_scaled(FONT).get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, px).y


func _on_button(kind: String) -> void :
	if waiting:
		return
	if kind == "play" and updater != null and updater.blocks():
		_show_update()
		return
	match kind:
		"play":
			_show_panel(_title(), _play_text(), true)
			_name_edit.grab_focus()
			_name_edit.caret_column = _name_edit.text.length()
		"settings":
			settings_requested.emit()
		"exit":
			quit_requested.emit()


func _show_panel(title: String, text: String, with_name: bool) -> void :
	_upd_open = false
	_upd_bar.visible = false
	_zip.visible = false
	_panel.visible = true
	_panel_title.text = title
	_panel_text.text = text
	_name_edit.visible = with_name
	_pass_edit.visible = with_name
	_code_edit.visible = with_name and (_creating or resetting)
	_code_edit.placeholder_text = "Reset code" if resetting else "Invite code"
	_pass_edit.placeholder_text = "New password" if resetting else "Password"
	_again_edit.visible = with_name and (_creating or resetting)
	_again_edit.placeholder_text = "New password again" if resetting else "Password again"
	_show_pw.visible = with_name
	_mode.visible = with_name
	_mode.text = "Back to log in" if resetting else ("I have an account" if _creating else "New here? Create an account")
	_forgot.visible = with_name and not _creating and not resetting
	_mailme.visible = with_name and resetting
	(_go as Plate).title = "Set Password" if resetting else ("Create Account" if _creating else "Enter the Bastion")
	_go.visible = with_name
	_layout_play()



func _say(text: String) -> void :
	_panel_text.text = text
	_layout_play()



func _enter() -> void :
	if waiting:
		return
	if _upd_open:
		updater.start()
		return
	var n: = _name_edit.text.strip_edges()
	var clean: = ""
	for ch in n:
		if ch.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789_ -":
			clean += ch
	clean = clean.strip_edges().replace(" ", "_")
	if clean.length() < 1:
		_say("Type a name first (letters and numbers, up to 12).")
		return
	_name_edit.text = clean
	var pw: = _pass_edit.text
	var code: = _code_edit.text.strip_edges().to_upper() if _creating or resetting else ""
	if pw.contains(" "):
		_say("A password cannot have spaces in it.")
		return
	if (_creating or resetting) and pw.length() < 6:
		_say("Pick a password of at least 6 characters.")
		return
	if _creating and code == "":
		_say("Type the invite code you were given.")
		return
	if resetting and code == "":
		_say("Type the reset code an admin gave you.")
		return
	if (_creating or resetting) and pw != _again_edit.text:
		_say("The two passwords are not the same.")
		return
	var cf: = ConfigFile.new()
	cf.set_value("player", "name", clean)
	cf.save(SAVE)
	waiting = true
	_wait_t = 0.0
	_say("Connecting...")
	_name_edit.release_focus()
	play.emit(clean, pw, code)



func _ask_mail() -> void :
	if waiting:
		return
	var clean: = ""
	for ch in _name_edit.text:
		if ch.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789_ -":
			clean += ch
	clean = clean.strip_edges().replace(" ", "_")
	if clean.length() < 1:
		_say("Type your name first, then press Email me a code.")
		return
	waiting = true
	_wait_t = 0.0
	_say("Asking the server...")
	mail_requested.emit(clean)



var _shot_t: = 0.0
var _play_t: = 0.0


func _process(delta: float) -> void :
	var cli: = OS.get_cmdline_user_args()
	var pi: = cli.find("--menuplay")
	if pi >= 0 and pi + 1 < cli.size() and _play_t >= 0.0:
		_play_t += delta
		if _play_t > 1.0:
			_play_t = -1.0
			_on_button("play")
			_name_edit.text = cli[pi + 1]
			var ppi: = cli.find("--menupass")
			_pass_edit.text = cli[ppi + 1] if ppi >= 0 and ppi + 1 < cli.size() else ""
			_enter()
	var i: = cli.find("--menushot")
	if i < 0 or i + 1 >= cli.size() or _shot_t < 0.0:
		return
	if _shot_t == 0.0:
		var mp: = cli.find("--menupage")
		_on_button(cli[mp + 1] if mp >= 0 and mp + 1 < cli.size() else "play")
	_shot_t += delta
	if _shot_t > 2.0:
		_shot_t = -1.0
		get_viewport().get_texture().get_image().save_png(cli[i + 1])
		get_tree().quit()



func tick(delta: float) -> float:
	if waiting:
		_wait_t += delta
	return _wait_t


func open(message: = "") -> void :
	visible = true
	waiting = false
	set_lobby(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if message != "":
		_show_panel(_title(), message, true)
	else:
		_on_button("play")


func failed(message: String) -> void :
	waiting = false
	set_lobby(false)
	_show_panel(_title(), message, true)
	_pass_edit.release_focus()
	if message == "Wrong password.":
		_pass_edit.text = ""
		_say("Wrong password. Check Caps Lock, or press Show password as you type it.")
		_pass_edit.grab_focus()



func _logged_in() -> void :
	resetting = false
	_creating = false
	_code_edit.text = ""
	_again_edit.text = ""
	_hide_password(true)


func _hide_password(hide: bool) -> void :
	_pass_edit.secret = hide
	_again_edit.secret = hide
	_show_pw.text = "Show password" if hide else "Hide password"



func set_lobby(on: bool) -> void :
	in_lobby = on
	for c: Control in [_bg, _fg, _rail, _logo, _foot]:
		c.visible = not on
	for b in _buttons:
		b.visible = not on
	if on:
		_panel.visible = false
		_logged_in()
	_layout()
	_hide_world()




func _hide_world() -> void :
	if OS.has_feature("android"):
		get_viewport().disable_3d = visible and not in_lobby



func begin_wait() -> void :
	waiting = true
	_wait_t = 0.0


func close() -> void :
	waiting = false
	visible = false
	in_lobby = false
	_hide_world()
	_logged_in()
	var f: = get_viewport().gui_get_focus_owner()
	if f != null:
		f.release_focus()





func _title() -> String:
	if resetting:
		return "New password"
	return "New account" if _creating else "Log in"


func _play_text() -> String:
	if resetting:
		return "Type your name and press Email me a code (needs an email linked with /email in game), or ask an admin on Discord. Then type the code and a new password."
	if _creating:
		return "A new account: pick a name and a password, and type your invite code."
	return "Your name and password."



func _on_update() -> void :
	var u: = updater
	if u.state == Updater.OFFLINE:
		_foot.text = "Skull Slayer  -  " + _version()
	if in_lobby or waiting or not _panel.visible:
		return
	if u.blocks():
		_show_update()
	elif _upd_open:
		_on_button("play")



func _show_update() -> void :
	var u: = updater
	if not (_upd_open and _panel.visible):
		_show_panel("Update", "", false)
		_upd_open = true
	var mb: = "%.1f MB" % (u.total_bytes / 1000000.0)
	var have: String = u.installed if u.installed != "" else "an older version"
	match u.state:
		Updater.CHECKING:
			_panel_text.text = ("Checking your files against the new version... %d of %d" % [u.scan_done, u.scan_total]
				if u.scan_total > 0 else "Checking for updates...")
		Updater.APPLYING:
			_panel_text.text = "Download finished. The game closes and restarts by itself in a moment, please wait..."
		Updater.NEEDED:
			_panel_text.text = "Skull Slayer %s is out (you have %s). The update downloads %d files (%s), then the game restarts." % [
				u.manifest.get("version", ""), have, u.todo.size(), mb]
		Updater.DOWNLOADING:
			_panel_text.text = "Downloading %d of %d files (%.1f of %s)..." % [u.done_files, u.todo.size(), 
				u.progress() * u.total_bytes / 1000000.0, mb]
		Updater.FAILED:
			_panel_text.text = u.message
	(_go as Plate).title = "Retry" if u.state == Updater.FAILED else "Update"
	_go.visible = u.state == Updater.NEEDED or (u.state == Updater.FAILED and not u.fatal_error)
	var scanning: bool = u.state == Updater.CHECKING and u.scan_total > 0
	_upd_bar.visible = u.state == Updater.DOWNLOADING or u.state == Updater.APPLYING or scanning
	_upd_bar.value = float(u.scan_done) / float(u.scan_total) if scanning else (1.0 if u.state == Updater.APPLYING else u.progress())
	_zip.visible = u.state == Updater.FAILED and u.zip_url() != ""
	_layout_update()



func _layout_update() -> void :
	var k: = get_viewport().get_visible_rect().size.y / 1080.0
	var pad: = 24.0 * k
	var inner: = _rail_col().y - 2.0 * pad
	var y: = 56.0 * k + 18.0 * k
	_panel_text.position = Vector2(pad, y)
	_panel_text.size = Vector2(inner, _text_h(_panel_text.text, inner))
	y += _panel_text.size.y + 14.0 * k
	if _upd_bar.visible:
		_upd_bar.position = Vector2(pad, y)
		_upd_bar.size = Vector2(inner, 24.0 * k)
		y += 24.0 * k + 16.0 * k
	if _go.visible:
		_go.position = Vector2(pad, y)
		_go.size = Vector2(inner, 64.0 * k)
		(_go as Plate).font_px = 20.0
		_go.queue_redraw()
		y += 64.0 * k + 12.0 * k
	if _zip.visible:
		y += _fit_link(_zip, Vector2(pad, y), inner, HORIZONTAL_ALIGNMENT_CENTER)
	_fit_panel(y - 56.0 * k)
	_place_buttons()




func _fit_link(b: Button, at: Vector2, room: float, align: HorizontalAlignment) -> float:
	var k: = get_viewport().get_visible_rect().size.y / 1080.0
	b.add_theme_font_size_override("font_size", Plate.fit_px(FONT, b.text, UiFont.snap(16.0 * _s), room))
	b.alignment = align
	b.position = at
	var h: = maxf(32.0 * k, b.get_combined_minimum_size().y)
	b.size = Vector2(room, h)
	return h



func _layout_play() -> void :
	var k: = get_viewport().get_visible_rect().size.y / 1080.0
	var pad: = 24.0 * k
	var inner: = _rail_col().y - 2.0 * pad
	var y: = 56.0 * k + 18.0 * k
	_panel_text.position = Vector2(pad, y)
	_panel_text.size = Vector2(inner, _text_h(_panel_text.text, inner))
	y += _panel_text.size.y + 14.0 * k
	var fields: Array = []
	if _name_edit.visible:
		fields = [_name_edit, _pass_edit]
		if _creating:
			fields.append_array([_again_edit, _code_edit])
		if resetting:
			fields = [_name_edit, _code_edit, _pass_edit, _again_edit]
	for f in [_name_edit, _pass_edit, _code_edit, _again_edit]:
		(f as LineEdit).add_theme_font_size_override("font_size", UiFont.snap(18.0 * _s))
	for i in fields.size():
		(fields[i] as LineEdit).focus_next = (fields[(i + 1) % fields.size()] as LineEdit).get_path()
	for f in fields:
		(f as LineEdit).position = Vector2(pad, y)
		(f as LineEdit).size = Vector2(inner, 50.0 * k)
		y += 50.0 * k + 12.0 * k
	if _show_pw.visible:
		y += _fit_link(_show_pw, Vector2(pad, y - 8.0 * k), inner, HORIZONTAL_ALIGNMENT_RIGHT) - 8.0 * k
	if _go.visible:
		_go.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_go.position = Vector2(pad, y + 4.0 * k)
		_go.size = Vector2(inner, 64.0 * k)
		(_go as Plate).font_px = 20.0
		_go.queue_redraw()
		y += 4.0 * k + 64.0 * k + 12.0 * k

	var links: Array = [_mode]
	var second: Button = _forgot if _forgot.visible else _mailme
	if second.visible:
		links.append(second)
	if _mode.visible:
		var half: = (inner - 16.0 * k) * 0.5
		var px: = UiFont.snap(16.0 * _s)
		var side: = links.size() == 2
		for l in links:
			side = side and UiFont.get_scaled(FONT).get_string_size((l as Button).text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= half
		if side:
			var h: = _fit_link(_mode, Vector2(pad, y), half, HORIZONTAL_ALIGNMENT_LEFT)
			y += maxf(h, _fit_link(second, Vector2(pad + half + 16.0 * k, y), half, HORIZONTAL_ALIGNMENT_RIGHT))
		else:
			for l in links:
				y += _fit_link(l, Vector2(pad, y), inner, HORIZONTAL_ALIGNMENT_CENTER)
	_fit_panel(y - 56.0 * k)
	_place_buttons()



func _place_buttons() -> void :
	var k: = get_viewport().get_visible_rect().size.y / 1080.0
	var col: = _rail_col()
	var gap: = 12.0 * k
	var n: = maxi(1, _buttons.size())
	var w: = (col.y - gap * (n - 1)) / n
	for i in _buttons.size():
		var p: Plate = _buttons[i]
		p.s = _s
		p.font_px = 15.0
		p.position = Vector2(col.x + i * (w + gap), _buttons_top())
		p.size = Vector2(w, 56.0 * k)
		p.queue_redraw()



func show_top(msg: Dictionary) -> void :
	if msg.has("online"):
		_foot.text = "Online players: %d  -  %s" % [int(msg.get("online", 0)), _version()]


func top_failed() -> void :
	_foot.text = "Skull Slayer  -  " + _version()

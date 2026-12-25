extends Control

var texture: Texture2D
var reference_texture: Texture2D
var kind: = "frame"
var selected: = false
var red_selected: = false
var plain_buttons: = false
var footer_inset: = 20.0
var header_y: = 46.0
var footer_y: = 474.0
var card_texture: Texture2D
var button_texture: Texture2D
func patch(target: Rect2, source: Rect2) -> void :
	draw_texture_rect_region(texture, target, source)
func _draw() -> void :
	var P = load("res://polished_ui.gd")
	if P.glass:
		_draw_glass(P)
		return
	if kind != "frame":
		if plain_buttons:

			texture = reference_texture
			patch(Rect2(Vector2.ZERO, size), Rect2(76, 487, 168, 10))
			if kind == "button":
				texture = button_texture
				patch(Rect2(Vector2.ZERO, size), Rect2(28, 18, 32, 36))
			if selected and red_selected:
				draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(0.42, 0.07, 0.05, 0.85))

			draw_rect(Rect2(Vector2.ZERO, size), Color("1d1913"), false, 1.0)
			draw_line(Vector2(1, 1), Vector2(size.x - 2, 1), Color("82745c"), 1.0)
			draw_line(Vector2(1, 1), Vector2(1, size.y - 2), Color("756850"), 1.0)
			draw_line(Vector2(2, size.y - 2), Vector2(size.x - 2, size.y - 2), Color("282119"), 2.0)
			draw_line(Vector2(size.x - 2, 2), Vector2(size.x - 2, size.y - 2), Color("282119"), 2.0)
			if selected:
				draw_rect(Rect2(Vector2(1.5, 1.5), size - Vector2(3, 3)), Color("d4ad40"), false, 1.2)
			return

		var src: = Rect2(4, 7, 121, 160)
		texture = reference_texture
		patch(Rect2(5, 5, size.x - 10, size.y - 10), Rect2(76, 487, 168, 10))
		texture = card_texture
		if kind == "button":
			texture = button_texture
			src = Rect2(18, 10, 206, 52)
			patch(Rect2(5, 5, size.x - 10, size.y - 10), Rect2(28, 18, 32, 36))
		var a: = 9.0
		for corner in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
			patch(Rect2(corner * (size - Vector2.ONE * a), Vector2.ONE * a), Rect2(src.position + corner * (src.size - Vector2.ONE * 12), Vector2.ONE * 12))
		patch(Rect2(a, 0, size.x - 2 * a, 6), Rect2(src.position + Vector2(12, 0), Vector2(src.size.x - 24, 7)))
		patch(Rect2(a, size.y - 6, size.x - 2 * a, 6), Rect2(src.position + Vector2(12, src.size.y - 7), Vector2(src.size.x - 24, 7)))
		patch(Rect2(0, a, 6, size.y - 2 * a), Rect2(src.position + Vector2(0, 12), Vector2(7, src.size.y - 24)))
		patch(Rect2(size.x - 6, a, 6, size.y - 2 * a), Rect2(src.position + Vector2(src.size.x - 7, 12), Vector2(7, src.size.y - 24)))
		if selected:
			draw_rect(Rect2(Vector2(1.5, 1.5), size - Vector2(3, 3)), Color("d4ad40"), false, 1.2)
		return
	patch(Rect2(Vector2.ZERO, size), Rect2(340, 866, 240, 75))
	for corner in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
		patch(Rect2(corner * (size - Vector2(16, 16)), Vector2(16, 16)), Rect2(Vector2(34, 92) + corner * Vector2(854, 855), Vector2(24, 24)))
	patch(Rect2(16, 0, size.x - 32, 9), Rect2(70, 92, 200, 14))
	patch(Rect2(16, size.y - 9, size.x - 32, 9), Rect2(70, 957, 200, 14))
	patch(Rect2(0, 16, 9, size.y - 32), Rect2(34, 180, 14, 200))
	patch(Rect2(size.x - 9, 16, 9, size.y - 32), Rect2(898, 180, 14, 200))
	patch(Rect2(12, header_y, size.x - 24, 5), Rect2(50, 159, 840, 11))
	patch(Rect2(footer_inset, footer_y, size.x - 2 * footer_inset, 4), Rect2(64, 845, 820, 8))




func _draw_glass(P) -> void :
	if kind == "frame":
		var a: = clampf(P.glass_alpha, 0.0, 1.0)
		var steps: = 16
		for i in steps:
			var t: = float(i) / float(steps - 1)
			var y0: = floorf(size.y * float(i) / float(steps))
			var y1: = floorf(size.y * float(i + 1) / float(steps))
			draw_rect(Rect2(0, y0, size.x, y1 - y0), Color(0, 0, 0, lerpf(a * 0.7, a * 1.15, t)))
		draw_rect(Rect2(Vector2.ZERO, size), Color("2e271c"), false, 1.0)
		draw_rect(Rect2(12, header_y + 2, size.x - 24, 1), Color("d4ad40", 0.35))
		draw_rect(Rect2(footer_inset, footer_y + 1, size.x - 2 * footer_inset, 1), Color("d4ad40", 0.35))
		return
	var sb: StyleBoxFlat = P.glass_box(selected and not red_selected)
	if selected and red_selected:
		sb.bg_color = Color(0.42, 0.07, 0.05, 0.85)
		sb.border_color = Color("d4ad40", 0.8)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))

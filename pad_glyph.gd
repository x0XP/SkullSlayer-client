extends Control





const PadBinds: = preload("res://pad_binds.gd")
const UiFont: = preload("res://ui_font.gd")
const CAP: = Color("3e3529")
const CAP_HI: = Color("6e614b")
const GOLD: = Color("d4ad40")
const GOLD_HI: = Color("f0d070")
const LETTER: = Color("ffff00")
const DPAD: = ["up", "right", "down", "left"]
const H: = 13.0

var slot: = ""
var look: = 0
var playstation: = false



func show_button(s: String, st) -> void :
	var lk: = (1 if st else 0) if st is bool else int(st)
	if s == slot and lk == look:
		return
	slot = s
	look = lk
	playstation = lk == 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(width(s, lk), H)
	queue_redraw()


static func width(s: String, st) -> float:
	var lk: = (1 if st else 0) if st is bool else int(st)
	if s == "" or s in DPAD or (lk == 1 and s in ["a", "b", "x", "y"]):
		return H
	return maxf(H, UiFont.get_font("p11").get_string_size(_text(s, lk), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 6.0)


static func _text(s: String, st: int) -> String:
	return PadBinds.slot_name(s, st).replace(" stick", "")



static func style(pick: int) -> int:
	return PadBinds.style_for(pick)


func _draw() -> void :
	if slot == "":
		return
	if slot in DPAD:
		_draw_dpad()
		return
	var w: = size.x
	var r: = H * 0.5
	_capsule(Rect2(-1, -1, w + 2, H + 2), Color.BLACK)
	_capsule(Rect2(0, 0, w, H), CAP)
	draw_line(Vector2(r * 0.6, 1.5), Vector2(w - r * 0.6, 1.5), CAP_HI, 1.0)
	if playstation and slot in ["a", "b", "x", "y"]:
		_draw_shape(Vector2(w, H) * 0.5)
		return
	var font: = UiFont.get_font("p11")
	var text: = _text(slot, look)
	var tw: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var at: = Vector2(roundf((w - tw) * 0.5), H - 2.0)
	draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, LETTER)


func _capsule(r: Rect2, col: Color) -> void :
	var rad: = r.size.y * 0.5
	draw_circle(r.position + Vector2(rad, rad), rad, col)
	draw_circle(r.position + Vector2(r.size.x - rad, rad), rad, col)
	if r.size.x > r.size.y:
		draw_rect(Rect2(r.position + Vector2(rad, 0), Vector2(r.size.x - r.size.y, r.size.y)), col)



func _draw_shape(c: Vector2) -> void :
	match slot:
		"a":
			draw_line(c + Vector2(-3, -3), c + Vector2(3, 3), Color("7fb2ff"), 1.5)
			draw_line(c + Vector2(3, -3), c + Vector2(-3, 3), Color("7fb2ff"), 1.5)
		"b":
			draw_arc(c, 3.5, 0.0, TAU, 16, Color("ff6a6a"), 1.5)
		"x":
			draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), Color("f29ad8"), false, 1.5)
		"y":
			draw_polyline(PackedVector2Array([c + Vector2(0, -3.5), c + Vector2(3.5, 3), c + Vector2(-3.5, 3), c + Vector2(0, -3.5)]), Color("6fd6a8"), 1.5)



func _draw_dpad() -> void :
	draw_rect(Rect2(4, -1, 5, H + 2), Color.BLACK)
	draw_rect(Rect2(-1, 4, H + 2, 5), Color.BLACK)
	draw_rect(Rect2(5, 0, 3, H), CAP)
	draw_rect(Rect2(0, 5, H, 3), CAP)
	var arm: Rect2 = {"up": Rect2(5, 0, 3, 5), "down": Rect2(5, 8, 3, 5), "left": Rect2(0, 5, 5, 3), "right": Rect2(8, 5, 5, 3)}[slot]
	draw_rect(arm, GOLD_HI)

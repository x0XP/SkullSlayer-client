extends Control











const OsrsWindow: = preload("res://osrs_window.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const BOX: = Vector2(200, 84)
const BAR_H: = 15.0
const ICON: = 24.0
const BAR_BACK: = Color("636353")
const BAR_FILL: = Color("fad74a")
const ELEMENTAL_ALTARS: = {1: 4353, 2: 4355, 3: 4356, 4: 4357}
const CATALYTIC_ALTARS: = {1: 4354, 2: 4358, 3: 4359, 4: 4360, 5: 4361, 6: 4362, 7: 4363, 8: 4364}

var showing: = false
var energy_e: = 0
var energy_c: = 0
var power: = 0
var power_max: = 1
var portal_dir: = 0
var altar_e: = 0
var altar_c: = 0
var guardians: = 0
var guardians_max: = 0
var timer: = -1
var portal_ticks: = -1
var _power_l: Label
var _timer_l: Label
var _e_l: Label
var _c_l: Label
var _g_l: Label
var _p_l: Label


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_power_l = _label(Color(0, 0, 0), false, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_l = _label(Color("ffff00"), true, HORIZONTAL_ALIGNMENT_LEFT)
	_e_l = _label(Color.WHITE, true, HORIZONTAL_ALIGNMENT_LEFT)
	_c_l = _label(Color.WHITE, true, HORIZONTAL_ALIGNMENT_LEFT)
	_g_l = _label(Color.WHITE, true, HORIZONTAL_ALIGNMENT_LEFT)
	_p_l = _label(Color.WHITE, true, HORIZONTAL_ALIGNMENT_LEFT)
	hide()


func _label(col: Color, shadow: bool, align: int) -> Label:
	var l: = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UiFont.get_font("p11"))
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


func on_gotr(msg: Dictionary) -> void :
	if msg.has("off"):
		showing = false
	else:
		showing = true
		energy_e = int(msg.get("e", 0))
		energy_c = int(msg.get("c", 0))
		power = int(msg.get("p", 0))
		power_max = maxi(1, int(msg.get("pm", 1)))
		portal_dir = int(msg.get("dir", 0))
		altar_e = int(msg.get("ea", 0))
		altar_c = int(msg.get("ca", 0))
		guardians = int(msg.get("rg", 0))
		guardians_max = int(msg.get("rgm", 0))
		timer = int(msg.get("tm", -1))
		portal_ticks = int(msg.get("pt", -1))
	visible = showing
	_layout()


static func percent(v: int, top: int) -> int:
	return int(clampi(v, 0, top) * 100 / maxi(1, top))



static func timer_text(ticks: int) -> String:
	var secs: = int(ticks * 0.6)
	return "%d:%02d" % [secs / 60, secs % 60]



func state_text() -> String:
	return "%s | %s | %s | %s | %s" % [_power_l.text, _e_l.text.replace("\n", " "), _c_l.text.replace("\n", " "), _g_l.text, _timer_l.text if _timer_l.visible else ""]


func _layout() -> void :
	var k: = hud_scale()
	size = box_size()
	custom_minimum_size = size
	var px: = 16 * int(k)
	for l in [_power_l, _timer_l, _e_l, _c_l, _g_l, _p_l]:
		l.add_theme_font_override("font", UiFont.get_font("p11") if px <= 16 else UiFont.get_scaled("p11"))
		UiFont.resize(l, px)
	_power_l.text = "Guardian's Power: %d%%" % percent(power, power_max)
	_power_l.position = Vector2.ZERO
	_power_l.size = Vector2(BOX.x, BAR_H) * k
	_e_l.text = "Elemental\nEnergy: %d" % energy_e
	_e_l.position = Vector2(ICON + 2, BAR_H + 2) * k
	_e_l.size = Vector2(BOX.x / 2.0 - ICON - 2, 30) * k
	_c_l.text = "Catalytic\nEnergy: %d" % energy_c
	_c_l.position = Vector2(BOX.x / 2.0 + ICON + 2, BAR_H + 2) * k
	_c_l.size = Vector2(BOX.x / 2.0 - ICON - 2, 30) * k
	_g_l.text = "%d/%d" % [guardians, guardians_max]
	_g_l.position = Vector2(ICON + 2, BAR_H + 38) * k
	_g_l.size = Vector2(40, ICON) * k
	_p_l.visible = portal_ticks >= 0 and portal_dir > 0
	_p_l.text = timer_text(portal_ticks)
	_p_l.position = Vector2(BOX.x / 2.0 + ICON + 2, BAR_H + 38) * k
	_p_l.size = Vector2(BOX.x / 2.0 - ICON - 2, ICON) * k
	_timer_l.visible = timer >= 0
	_timer_l.text = timer_text(timer)
	_timer_l.position = Vector2(0, BOX.y - 14) * k
	_timer_l.size = Vector2(BOX.x, 14) * k
	queue_redraw()


func _sprite(id: int, at: Vector2, sz: Vector2) -> void :
	var tex: = OsrsWindow.sprite("gotr_%d" % id)
	if tex != null:
		draw_texture_rect(tex, Rect2(at, sz), false)


func _draw() -> void :
	var k: = hud_scale()
	var r: = Rect2(Vector2.ZERO, Vector2(BOX.x, BAR_H) * k)
	draw_rect(r, BAR_BACK)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(power) / power_max, 0.0, 1.0), r.size.y)), BAR_FILL)
	draw_rect(r, Color(0, 0, 0), false, k)
	var icon: = Vector2(ICON, ICON) * k
	_sprite(4370, Vector2(0, BAR_H + 2) * k, icon)
	_sprite(4369, Vector2(BOX.x / 2.0, BAR_H + 2) * k, icon)
	_sprite(4368, Vector2(0, BAR_H + 38) * k, icon)
	if portal_ticks >= 0 and portal_dir > 0:
		_sprite(4371, Vector2(BOX.x / 2.0, BAR_H + 38) * k, icon)
	if altar_e > 0:
		_sprite(ELEMENTAL_ALTARS.get(altar_e, 4353), Vector2(BOX.x - 2 * ICON - 2, BAR_H + 38) * k, icon)
	if altar_c > 0:
		_sprite(CATALYTIC_ALTARS.get(altar_c, 4354), Vector2(BOX.x - ICON, BAR_H + 38) * k, icon)

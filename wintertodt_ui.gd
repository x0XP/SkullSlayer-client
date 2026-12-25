extends Control





















const OsrsWindow: = preload("res://osrs_window.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const BOX: = Vector2(200, 132)
const BAR_H: = 15.0
const DIAGRAM: = 100.0
const ICON: = 24.0
const WARM_BACK: = Color("007462")
const WARM_BAR: = Color("f46100")
const ENERGY_BACK: = Color("cc0000")
const ENERGY_BAR: = Color("00cc00")
const POINTS_LOW: = Color("ff0000")
const BRAZIER_SPRITES: = ["wint_1397", "wint_1398", "wint_1399"]
const Mods: = preload("res://mods.gd")
const MOD: = "mod_wintertodt"
const ROOT: = 20695
const KINDLING: = 20696

const ACTIVITY: = {"chop": "Woodcutting", "fletch": "Fletching", "feed": "Feeding", "fix": "Fixing", "light": "Lighting"}

const INTERRUPTS: = [["The cold of", "Damaged by Wintertodt Cold"], ["The freezing cold attack", "Damaged by Wintertodt Snowfall"], 
	["The brazier is broken and shrapnel", "Brazier Shattered"], ["You have run out of bruma roots", "Out of Bruma Roots"], 
	["Your inventory is too full", "Inventory full of Bruma Roots"], ["The brazier has gone out.", "Brazier went out"]]
const PANEL_ROWS: = 4
const PANEL_BACK: = Color(0.09, 0.08, 0.06, 0.72)
const PANEL_EDGE: = Color(0.32, 0.27, 0.18, 0.9)

const CORNERS: = [[false, true], [false, false], [true, false], [true, true]]

var showing: = false
var inside: = false
var energy: = 0
var max_energy: = 3500
var points: = 0
var warmth: = 1000
var timer: = 0
var pyro: Array = [1, 1, 1, 1]
var braz: Array = [1, 1, 1, 1]
var side: Node
var act: = ""
var roots: = 0
var kindling: = 0
var interrupt: = ""
var _pending: = ""
var _pending_act: = ""
var _p_title: Label
var _p_rows: Array = []
var _p_cause: Label
var _warm_l: Label
var _energy_l: Label
var _points_l: Label
var _timer_l: Label
var _north: Texture2D


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_warm_l = _label(Color(0, 0, 0), false)
	_energy_l = _label(Color(0, 0, 0), false)
	_points_l = _label(Color.WHITE, true)
	_timer_l = _label(Color("ffff00"), true)
	_p_title = _label(Color.GREEN, true)
	for _i in 2:
		var a: = _label(Color.WHITE, true)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var b: = _label(Color.GREEN, true)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_p_rows.append([a, b])
	_p_cause = _label(Color.RED, true)
	hide()


func _label(col: Color, shadow: bool) -> Label:
	var l: = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	return (BOX + Vector2(0, BAR_H + (BAR_H * PANEL_ROWS + 8.0 if panel_on() else 0.0))) * hud_scale()


func _val(key: String) -> Variant:
	return side.settings.get(key, Mods.defaults().get(key)) if side != null else Mods.defaults().get(key)



func panel_on() -> bool:
	return inside and Mods.on(side, MOD) and bool(_val("wt_overlay"))


static func activity_name(kind: String) -> String:
	return ACTIVITY.get(kind, "IDLE")



func on_pack(items: Array) -> void :
	var r: = 0
	var k: = 0
	for it in items:
		r += 1 if int(it[0]) == ROOT else 0
		k += 1 if int(it[0]) == KINDLING else 0
	if r != roots or k != kindling:
		roots = r
		kindling = k
		if visible:
			_layout()



func on_msg(text: String) -> void :
	if not inside:
		return
	for row in INTERRUPTS:
		if text.begins_with(row[0]):
			_pending = row[1]
			_pending_act = act
			return



func recolor(text: String) -> String:
	if not inside or not Mods.on(side, MOD):
		return text
	for i in 3:
		if text.begins_with(INTERRUPTS[i][0]):
			return "<col=%s>%s</col>" % [str(_val("wt_damage_col")).trim_prefix("#").left(6), text]
	return text



static func home(_vp: Vector2) -> Vector2:
	return Vector2(12, 72)


func on_wt(msg: Dictionary) -> void :
	if msg.has("off"):
		showing = false
	else:
		showing = true
		inside = int(msg.get("in", 0)) == 1
		energy = int(msg.get("e", 0))
		max_energy = maxi(1, int(msg.get("max", 3500)))
		points = int(msg.get("pts", 0))
		warmth = int(msg.get("warm", 1000))
		timer = int(msg.get("timer", 0))
		pyro = msg.get("pyro", pyro)
		braz = msg.get("braz", braz)
		var was: = act
		act = str(msg.get("act", "")) if inside else ""
		if act != "" or not inside:
			interrupt = ""
		elif _pending != "" and _pending_act != "" and was != "":
			interrupt = _pending
		_pending = ""
	visible = showing and (inside or timer > 0)
	_layout()



static func timer_text(ticks: int) -> String:
	var secs: = int(ticks * 0.6)
	return "The Wintertodt returns in: %d:%02d" % [secs / 60, secs % 60]


static func percent(v: int, top: int) -> int:
	return int(clampi(v, 0, top) * 100 / top)



func state_text() -> String:
	if not inside:
		return _timer_l.text
	return "%s | %s | %s | %s" % [_warm_l.text, _energy_l.text, _points_l.text.replace("\n", " "), _timer_l.text if _timer_l.visible else ""]


func _layout() -> void :
	var k: = hud_scale()
	size = box_size()
	custom_minimum_size = size
	var px: = 16 * int(k)
	for l in [_warm_l, _energy_l, _points_l, _timer_l, _p_title, _p_rows[0][0], _p_rows[0][1], _p_rows[1][0], _p_rows[1][1], _p_cause]:
		l.add_theme_font_override("font", UiFont.get_font("p11") if px <= 16 else UiFont.get_scaled("p11"))
		UiFont.resize(l, px)
	_warm_l.visible = inside
	_energy_l.visible = inside
	_points_l.visible = inside
	_warm_l.text = "Your Warmth: %d%%" % percent(warmth, 1000)
	_warm_l.position = Vector2.ZERO
	_warm_l.size = Vector2(BOX.x, BAR_H) * k
	_energy_l.text = "Wintertodt's Energy: %d%%" % percent(energy, max_energy)
	_energy_l.position = Vector2(0, BAR_H) * k
	_energy_l.size = Vector2(BOX.x, BAR_H) * k
	_points_l.text = "Points\n%d" % points
	_points_l.add_theme_color_override("font_color", Color.WHITE if points >= 500 else POINTS_LOW)
	_points_l.position = (Vector2(0, BOX.y - DIAGRAM) + Vector2(25, 50) - Vector2(0, 6)) * k
	_points_l.size = Vector2(50, 31) * k
	_timer_l.visible = timer > 0
	_timer_l.text = timer_text(timer)
	_timer_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_timer_l.position = Vector2(0, (2 * BAR_H if inside else 0.0)) * k
	_timer_l.size = Vector2(BOX.x, BAR_H) * k
	_layout_panel(k)
	queue_redraw()



func _layout_panel(k: float) -> void :
	var on: = panel_on()
	for l in [_p_title, _p_rows[0][0], _p_rows[0][1], _p_rows[1][0], _p_rows[1][1], _p_cause]:
		(l as Label).visible = on
	if not on:
		return
	var y0: = BOX.y + BAR_H
	var pad: = 4.0
	_p_title.text = activity_name(act)
	_p_title.add_theme_color_override("font_color", Color.GREEN if act in ACTIVITY else Color.RED)
	var score: = roots * 10 + kindling * 25
	var potential: = (roots + kindling) * 25
	var lines: = [["Inventory:", ("%d (%d) pts" % [score, potential]) if roots > 0 else "%d pts" % score, score > 0], 
		["Kindling:", ("%d (%d)" % [kindling, roots + kindling]) if roots > 0 else str(kindling), roots + kindling > 0]]
	_p_title.position = Vector2(pad, y0 + pad) * k
	_p_title.size = Vector2(BOX.x - pad * 2.0, BAR_H) * k
	for i in 2:
		var a: Label = _p_rows[i][0]
		var b: Label = _p_rows[i][1]
		a.text = lines[i][0]
		b.text = lines[i][1]
		b.add_theme_color_override("font_color", Color.GREEN if lines[i][2] else Color.RED)
		a.position = Vector2(pad, y0 + pad + BAR_H * (i + 1)) * k
		a.size = Vector2(70.0, BAR_H) * k
		b.position = Vector2(pad + 70.0, y0 + pad + BAR_H * (i + 1)) * k
		b.size = Vector2(BOX.x - pad * 2.0 - 70.0, BAR_H) * k
	_p_cause.text = interrupt
	_p_cause.position = Vector2(pad, y0 + pad + BAR_H * 3.0) * k
	_p_cause.size = Vector2(BOX.x - pad * 2.0, BAR_H) * k


func _bar(y: float, back: Color, bar: Color, frac: float) -> void :
	var k: = hud_scale()
	var r: = Rect2(Vector2(0, y) * k, Vector2(BOX.x, BAR_H) * k)
	draw_rect(r, back)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), bar)
	draw_rect(r, Color(0, 0, 0), false, k)


func _sprite(name: String, at: Vector2, sz: Vector2) -> void :
	var tex: = OsrsWindow.sprite(name)
	if tex != null:
		draw_texture_rect(tex, Rect2(at, sz), false)


func _draw() -> void :
	if not inside:
		return
	var k: = hud_scale()
	if panel_on():
		var r: = Rect2(Vector2(0, BOX.y + BAR_H) * k, Vector2(BOX.x, BAR_H * PANEL_ROWS + 8.0) * k)
		draw_rect(r, PANEL_BACK)
		draw_rect(r, PANEL_EDGE, false, k)
	_bar(0, WARM_BACK, WARM_BAR, warmth / 1000.0)
	_bar(BAR_H, ENERGY_BACK, ENERGY_BAR, float(energy) / max_energy)
	var o: = Vector2(0, BOX.y - DIAGRAM + (BAR_H if timer > 0 else 0.0)) * k
	_points_l.position.y = o.y + (50 - 6) * k
	_sprite("wint_1064", o + Vector2(24, 24) * k, Vector2(52, 52) * k)
	var north: = preload("res://asset_path.gd").of("res://assets/ui/tempoross/north.png")
	if _north == null and FileAccess.file_exists(north):
		_north = ImageTexture.create_from_image(Image.load_from_file(north))
	if _north != null:
		draw_texture_rect(_north, Rect2(o + Vector2(34, 25) * k, Vector2(32, 32) * k), false)
	for i in 4:
		var c: Array = CORNERS[i]
		var hat: = Vector2(DIAGRAM - ICON if c[0] else 0.0, DIAGRAM - ICON if c[1] else 0.0)
		var pot: = Vector2(DIAGRAM - ICON - 10 if c[0] else 10.0, DIAGRAM - ICON - 10 if c[1] else 10.0)
		if int(pyro[i]) == 0:
			_sprite("wint_1400", o + hat * k, Vector2(ICON, ICON) * k)
		_sprite(BRAZIER_SPRITES[clampi(int(braz[i]), 0, 2)], o + pot * k, Vector2(ICON, ICON) * k)

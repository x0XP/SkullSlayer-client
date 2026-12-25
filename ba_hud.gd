extends Control










const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const Orbs: = preload("res://orbs.gd")
const BOX: = Vector2(184, 98)
const ORANGE: = Color("ff981f")
const CALLED: = Color("ffff00")

const ROWS: = {
	"attacker": [[1, -9], [28, 10], [56, 45], [75, 66]], 
	"collector": [[1, -9], [24, 11], [44, 32], [64, 54]], 
	"defender": [[1, -9], [24, 11], [46, 33], [66, 56]], 
	"healer": [[0, -9], [22, 11], [46, 34], [67, 57]], 
}
const TEAM_COL: = 116.0
const TEAM_SIZE: = Vector2(465, 43)

var showing: = false
var role: = "attacker"
var wave: = 1
var hear: = ""
var call: = ""
var called: = false
var partner: = "collector"
var team: Array = []
var _tex: = {}
var _labels: Array = []
var _team_labels: Array = []
var _blink: = 0.0
var team_box: Control


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for n in ["wave", "hear", "call", "attacker", "defender", "collector", "healer"]:
		var p: = "res://assets/ui/minigames/ba_icon_%s.png" % n
		if FileAccess.file_exists(preload("res://asset_path.gd").of(p)):
			var img: = Image.load_from_file(preload("res://asset_path.gd").of(p))
			if img != null:
				_tex[n] = ImageTexture.create_from_image(img)
	for i in 5:
		_labels.append(_label(self, "b12", HORIZONTAL_ALIGNMENT_LEFT))
	team_box = Control.new()
	team_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	team_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	team_box.top_level = true
	team_box.draw.connect(_draw_team)
	add_child(team_box)
	for i in 4:
		_team_labels.append([_label(team_box, "p12", HORIZONTAL_ALIGNMENT_CENTER), _label(team_box, "p12", HORIZONTAL_ALIGNMENT_CENTER)])
	hide()


func _label(parent: Control, font: String, align: int) -> Label:
	var l: = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_meta("font", font)
	l.add_theme_color_override("font_color", ORANGE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	return l


static func hud_scale() -> float:
	return maxf(1.0, round(US.s))


func box_size() -> Vector2:
	return BOX * hud_scale()



static func home(vp: Vector2) -> Vector2:
	return Vector2(Orbs.home(vp).x - (BOX.x + 8.0) * hud_scale(), 8.0)


func on_bahud(msg: Dictionary) -> void :
	showing = int(msg.get("on", 0)) == 1
	if showing:
		role = str(msg.get("role", role))
		wave = int(msg.get("wave", wave))
		hear = str(msg.get("hear", ""))
		call = str(msg.get("call", ""))
		called = int(msg.get("called", 0)) == 1
		partner = str(msg.get("partner", partner))
		team = msg.get("team", []) if role == "healer" else []
	visible = showing
	_layout()



func state_text() -> String:
	var t: = PackedStringArray()
	for l in _labels:
		t.append((l as Label).text)
	for row in _team_labels:
		t.append("%s %s" % [(row[0] as Label).text, (row[1] as Label).text])
	return " | ".join(t)


func _process(delta: float) -> void :
	if showing and team.any( func(m): return int(m[3]) == 1):
		_blink += delta
		team_box.queue_redraw()


func _font(l: Label, px: int) -> void :
	var f: String = l.get_meta("font")
	l.add_theme_font_override("font", UiFont.get_font(f) if px <= 16 else UiFont.get_scaled(f))
	UiFont.resize(l, px)


func _layout() -> void :
	var k: = hud_scale()
	size = box_size()
	custom_minimum_size = size
	var px: = 16 * int(k)
	var rows: Array = ROWS.get(role, ROWS["attacker"])
	var split: = role == "attacker" and hear.find("/") >= 0
	var texts: = ["Wave %d" % wave, hear.substr(0, hear.find("/") + 1) if split else hear, hear.substr(hear.find("/") + 1) if split else "", call, partner.capitalize()]
	var ys: = [rows[0][1], rows[1][1], 25, rows[2][1], rows[3][1]]
	for i in 5:
		var l: Label = _labels[i]
		_font(l, px)
		l.text = texts[i]
		l.position = Vector2(24, ys[i]) * k
		l.size = Vector2(BOX.x - 26, 32) * k
	(_labels[3] as Label).add_theme_color_override("font_color", CALLED if called else Color.WHITE)

	var vp: = get_viewport_rect().size if is_inside_tree() else Vector2(1920, 1080)
	team_box.visible = showing and not team.is_empty()
	team_box.size = TEAM_SIZE * k
	team_box.position = Vector2((vp.x - TEAM_SIZE.x * k) * 0.5, vp.y - (TEAM_SIZE.y + 190.0) * k)
	for i in 4:
		var row: Array = _team_labels[i]
		var has: = i < team.size()
		for j in 2:
			var l: Label = row[j]
			l.visible = has
			_font(l, px)
			l.size = Vector2(TEAM_COL - 4, 15) * k
		if has:
			var m: Array = team[i]
			(row[0] as Label).text = str(m[0])
			(row[1] as Label).text = "HP %d/%d" % [int(m[1]), int(m[2])]
			(row[0] as Label).position = Vector2(TEAM_COL * i + 2, 3) * k
			(row[1] as Label).position = Vector2(TEAM_COL * i + 2, 24) * k
	queue_redraw()
	team_box.queue_redraw()


func _draw() -> void :
	if not showing:
		return
	var k: = hud_scale()
	var rows: Array = ROWS.get(role, ROWS["attacker"])
	var icons: = ["wave", "hear", "call", partner]
	for i in 4:
		if _tex.has(icons[i]):
			draw_texture_rect(_tex[icons[i]], Rect2(Vector2(3, rows[i][0]) * k, Vector2(17, 13) * k), false)


func _draw_team() -> void :
	if team.is_empty():
		return
	var k: = hud_scale()
	for i in team.size():
		if i > 0:
			team_box.draw_line(Vector2(TEAM_COL * i, 0) * k, Vector2(TEAM_COL * i, TEAM_SIZE.y) * k, Color(0, 0, 0), maxf(1.0, k))
		if int(team[i][3]) == 1 and int(_blink * 2.0) % 2 == 0 and _tex.has("healer"):
			team_box.draw_texture_rect(_tex["healer"], Rect2(Vector2(TEAM_COL * i + 6, 25) * k, Vector2(17, 13) * k), false, Color(1, 0.3, 0.3))

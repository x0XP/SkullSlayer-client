extends Control










const BuffTimers: = preload("res://buff_timers_ui.gd")
const Skills: = preload("res://skills_ui.gd")
const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Mods: = preload("res://mods.gd")
const MOD: = "mod_boosts"
const WIDTH: = 200.0
const COMPACT_W: = 96.0
const ROW: = 18.0
const PAD: = 4.0
const MAX_ROWS: = 26
const CYCLE: = 60.0

const COMBAT: = [0, 2, 1, 4, 6]
const NON_COMBAT: = [14, 16, 13, 15, 10, 17, 7, 12, 11, 9, 8, 20, 18, 19, 22, 21, 23]
const DOWN: = Color8(238, 51, 51)
const LOW: = Color(1, 1, 0)
const UP: = Color(0, 1, 0)
const TEXT: = Color8(255, 235, 200)
const RESTORE_ROW: = "Next restore in"
const RESTORE_ICON: = "sprites/prayeron_6.png"
const BOOST_ROW: = "Boosts drop in"
const DRAIN_ROW: = "Drains restore in"
const BOOST_ICON: = "sprites/prayeron_27.png"
const TIMER_ROWS: = [RESTORE_ROW, BOOST_ROW, DRAIN_ROW]

var side: Node
var chat: Node
var infoboxes: Control
var _lv: = PackedInt32Array()
var _base: = PackedInt32Array()
var _last_boost: = {}
var _restore_at: = -1.0
var _restore_r: = 0.0
var _restore_i: = CYCLE
var _drain_r: = 0.0
var _drain_i: = CYCLE
var _tick: = 0.0
var _back: Panel
var _lines: Array = []
var _tex: = {}


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = Panel.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: = StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.08, 0.06, 0.72)
	box.border_color = Color(0.32, 0.27, 0.18, 0.9)
	box.set_border_width_all(1)
	_back.add_theme_stylebox_override("panel", box)
	add_child(_back)
	for _i in MAX_ROWS:
		var pic: = TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var a: = _label(TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		var b: = _label(TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		b.clip_text = false
		add_child(pic)
		add_child(a)
		add_child(b)
		_lines.append([pic, a, b])
	visible = false


func _k() -> float:
	return US.overlay()


func _label(colour: Color, align: HorizontalAlignment) -> Label:
	var l: = UiStyle.label("", "caption", colour, _k())
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func box_size() -> Vector2:
	return Vector2(WIDTH, ROW * 8 + PAD * 2.0) * _k()



static func home(vp: Vector2) -> Vector2:
	return BuffTimers.home(vp) + Vector2((BuffTimers.WIDTH + 8.0) * (US.overlay()), 0.0)


func _val(key: String) -> Variant:
	return side.settings.get(key, Mods.defaults()[key]) if side != null else Mods.defaults()[key]



func on_stats(msg: Dictionary) -> void :
	_lv = PackedInt32Array(msg.get("lv", []))
	_base = PackedInt32Array(msg.get("base", []))
	var threshold: = int(_val("bo_threshold"))
	for s in COMBAT + NON_COMBAT:
		if s >= _lv.size() or s >= _base.size():
			continue
		var boost: = _lv[s] - _base[s]
		if _last_boost.has(s) and bool(_val("bo_notify")) and Mods.on(side, MOD) and chat != null:
			if boost <= threshold and threshold < int(_last_boost[s]):
				chat.add_message("%s level is getting low!" % Skills.SKILL_NAMES[s])
		_last_boost[s] = boost
	_draw_rows()




func on_buffs(msg: Dictionary) -> void :
	if msg.has("r"):
		_restore_r = float(msg["r"])
		_restore_i = float(msg.get("ri", CYCLE))
		_drain_r = float(msg.get("rd", msg["r"]))
		_drain_i = float(msg.get("rdi", CYCLE))
		_restore_at = Time.get_ticks_msec() / 1000.0



func _next_restore(drain: = false) -> float:
	if _restore_at < 0.0:
		return -1.0
	var gone: = Time.get_ticks_msec() / 1000.0 - _restore_at
	return fposmod(_drain_r - gone, maxf(_drain_i, 0.6)) if drain else fposmod(_restore_r - gone, maxf(_restore_i, 0.6))


func _skills() -> Array:
	match int(_val("bo_show")):
		0:
			return []
		1:
			return COMBAT
		2:
			return NON_COMBAT
	return COMBAT + NON_COMBAT



func _rows() -> Array:
	var out: = []
	var up: = false
	var down: = false
	var relative: = bool(_val("bo_relative"))
	var threshold: = int(_val("bo_threshold"))
	for s in _skills():
		if s >= _lv.size() or s >= _base.size() or _lv[s] == _base[s]:
			continue
		var boost: = _lv[s] - _base[s]
		up = up or boost > 0
		down = down or boost < 0
		var col: = DOWN if boost < 0 else (LOW if boost <= threshold else UP)
		var value: = ("+%d" % boost if boost > 0 else str(boost)) if relative else "%d/%d" % [_lv[s], _base[s]]
		out.append(["skill_%s.png" % Skills.FILE_NAMES[s], Skills.SKILL_NAMES[s], value, col, _lv[s], boost])


	var when : = int(_val("bo_next"))
	var next: = _next_restore()
	var drain: = _next_restore(true)
	if next < 0.0 or when == 2 or ( when == 1 and not (up or down)):
		return out
	var both: = up == down
	if both and (absf(next - drain) > 1.0 or absf(_restore_i - _drain_i) > 0.1):
		out.append([BOOST_ICON, BOOST_ROW, BuffTimers.clock(next), TEXT])
		out.append([RESTORE_ICON, DRAIN_ROW, BuffTimers.clock(drain), TEXT])
	else:
		out.append([RESTORE_ICON, RESTORE_ROW, BuffTimers.clock(drain if down and not up else next), TEXT])
	return out


func _draw_rows() -> void :
	if _back == null:
		return
	var on: = Mods.on(side, MOD)
	var list: = _rows() if on else []
	_update_infoboxes(list if on and bool(_val("bo_infobox")) else [])
	visible = on and bool(_val("bo_panel")) and not list.is_empty()
	if not visible:
		return
	var k: = _k()
	var compact: = bool(_val("bo_compact"))
	var w: = COMPACT_W if compact else WIDTH
	var count: = mini(list.size(), MAX_ROWS)
	_back.size = Vector2(w, ROW * count + PAD * 2.0) * k
	for i in MAX_ROWS:
		var pic: TextureRect = _lines[i][0]
		var a: Label = _lines[i][1]
		var b: Label = _lines[i][2]
		if i >= count:
			pic.texture = null
			a.text = ""
			b.text = ""
			continue
		var r: Array = list[i]
		var y: = (PAD + ROW * i) * k
		var has_icon: = String(r[0]) != ""
		pic.position = Vector2(PAD * k, y)
		pic.size = Vector2(ROW, ROW) * k
		pic.texture = _icon(r[0]) if has_icon else null

		var name_x: = PAD + (ROW + 3.0 if has_icon else 0.0)
		a.position = Vector2(name_x * k, y)
		a.size = Vector2(w - name_x - PAD - 56.0, ROW) * k
		a.text = "" if compact else String(r[1])
		b.position = Vector2((w - PAD - 56.0) * k, y)
		b.size = Vector2(56.0, ROW) * k
		b.text = r[2]
		b.add_theme_color_override("font_color", r[3])



func _update_infoboxes(list: Array) -> void :
	if infoboxes == null:
		return
	var keep: = []
	for i in list.size():
		var r: Array = list[i]
		var id: = "boost:" + String(r[1])
		keep.append(id)
		if not String(r[1]) in TIMER_ROWS:
			var boost: = int(r[5])
			var text: = ("+%d" % boost if boost > 0 else str(boost)) if bool(_val("bo_relative")) else str(int(r[4]))
			infoboxes.put(id, _icon(r[0]), text, r[3], "%s boost" % r[1], 10 + i)
		else:
			infoboxes.put(id, _icon(r[0]), String(r[2]), r[3], String(r[1]), 10 + i)
	infoboxes.drop_all("boost:", keep)


func _icon(file: String) -> Texture2D:
	if not _tex.has(file):
		var p: = preload("res://asset_path.gd").of("res://assets/ui/" + file)
		_tex[file] = ImageTexture.create_from_image(Image.load_from_file(p)) if FileAccess.file_exists(p) else null
	return _tex[file]


func _process(delta: float) -> void :
	if not Mods.on(side, MOD):
		visible = false
		return
	_tick += delta
	if _tick >= 0.25:
		_tick = 0.0
		_draw_rows()

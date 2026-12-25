extends Control












const Mods: = preload("res://mods.gd")
const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Chat: = preload("res://chat.gd")
const MOD: = "mod_zalcano"
const WIDTH: = 170.0
const ROW: = 18.0
const PAD: = 4.0
const MAX_ROWS: = 8
const TEXT: = Color8(255, 235, 200)
const FIRST_PHASE: = 640
const SECOND_PHASE: = 360

var side: Node
var state: = {}
var _back: Panel
var _rows: Array = []


func _init() -> void :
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
		var a: = UiStyle.label("", "caption", TEXT, _k())
		var b: = UiStyle.label("", "caption", TEXT, _k())
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for c in [a, b]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(c)
		_rows.append([a, b])
	visible = false


func _k() -> float:
	return US.overlay()


func box_size() -> Vector2:
	return Vector2(WIDTH, ROW * MAX_ROWS + PAD * 2.0) * _k()



static func home(vp: Vector2) -> Vector2:
	return preload("res://barrows_plugin.gd").home(vp)


func _val(key: String) -> Variant:
	return side.settings.get(key, Mods.defaults().get(key)) if side != null else Mods.defaults().get(key)


func on_zal(msg: Dictionary) -> void :
	state = {} if msg.has("off") else msg
	refresh()


func clear() -> void :
	state = {}
	refresh()



static func colour(v: int, good: int, some: int) -> Color:
	if v >= good:
		return Color.GREEN
	if v > some:
		return Color.YELLOW
	return Color.RED



func lines() -> Array:
	var out: = []
	var s: = state
	if s.is_empty():
		return out
	out.append(["Zalcano", "", UiStyle.GOLD])
	if bool(_val("zl_players")):
		out.append(["Players:", str(int(s.get("n", 0))), TEXT])
	if int(s.get("up", 0)) == 0:
		out.append(["Respawning", "", TEXT])
		return out
	if bool(_val("zl_health")):
		var hp: = int(s.get("hp", 1000))
		out.append(["Mining HP:", "%d / 1000" % hp, colour(hp, FIRST_PHASE, SECOND_PHASE)])
		out.append(["Phase:", str(int(s.get("phase", 1))), TEXT])
		if int(s.get("down", 0)) == 0:
			out.append(["Throwing HP:", "%d / 300" % int(s.get("arm", 300)), TEXT])
	if bool(_val("zl_damage")):
		var sh: = int(s.get("sh", 0))
		var mi: = int(s.get("mi", 0))
		var loot: = int(s.get("loot", 5))
		var uniq: = int(s.get("uniq", 31))
		out.append(["Shield damage:", "%d / %d" % [sh, loot], Color.GREEN if sh >= loot else Color.RED])
		out.append(["Total damage:", "%d / %d" % [sh + mi, uniq], Color.GREEN if sh >= loot and sh + mi >= uniq else (Color.YELLOW if sh >= loot else Color.RED)])
	if bool(_val("zl_seed")):
		out.append(["Tool seed:", seed_text(float(s.get("seed", 0.0))), TEXT])
	return out



static func seed_text(chance: float) -> String:
	var pc: = chance * 100.0
	if pc <= 0.0:
		return "0%"
	var digits: = clampi(2 - int(floor(log(pc) / log(10.0))), 0, 6)
	return ("%." + str(digits) + "f%%") % pc


func refresh() -> void :
	var list: = lines() if Mods.on(side, MOD) else []
	visible = not list.is_empty()
	if not visible:
		return
	place(get_viewport_rect().size if is_inside_tree() else Vector2(1920, 1080))
	var k: = _k()
	var count: = mini(list.size(), MAX_ROWS)

	var gap: = 6.0 * k
	var width: = WIDTH * k

	var row: = ROW * k
	for i in count:
		var r: Array = list[i]
		for c in _rows[i]:
			UiStyle.apply(c, "caption", k)
		_rows[i][0].text = r[0]
		_rows[i][1].text = r[1]
		row = maxf(row, ceilf(_rows[i][0].get_minimum_size().y))
		width = maxf(width, _rows[i][0].get_minimum_size().x + (gap + _rows[i][1].get_minimum_size().x if r[1] != "" else 0.0) + PAD * 2.0 * k)
	width = ceilf(width)
	_back.size = Vector2(width, row * count + PAD * 2.0 * k)
	for i in MAX_ROWS:
		var a: Label = _rows[i][0]
		var b: Label = _rows[i][1]
		if i >= count:
			a.text = ""
			b.text = ""
			continue
		var r: Array = list[i]
		var y: = PAD * k + row * i
		var title: bool = i == 0
		var right: = b.get_minimum_size().x
		a.position = Vector2(PAD * k, y)
		a.size = Vector2(width - PAD * 2.0 * k - (0.0 if title else right + gap), row)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if title else HORIZONTAL_ALIGNMENT_LEFT
		a.add_theme_color_override("font_color", r[2] if title else TEXT)
		b.position = Vector2(width - PAD * k - right, y)
		b.size = Vector2(right, row)
		b.add_theme_color_override("font_color", r[2])
	place(get_viewport_rect().size if is_inside_tree() else Vector2(1920, 1080))



func place(vp: Vector2) -> void :
	var at: = home(vp)

	var chat_top: = vp.y - (Chat.BOX_H + Chat.BUTTON_H) * US.s
	var h: = _back.size.y if _back.size.y > 0.0 else box_size().y
	at.y = maxf(0.0, minf(at.y, chat_top - 4.0 * _k() - h))
	position = at



func on_setting(key: String, _value: Variant) -> void :
	if key == MOD or key.begins_with("zl_"):
		refresh()

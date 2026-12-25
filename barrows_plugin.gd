extends Control










const Mods: = preload("res://mods.gd")
const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const MOD: = "mod_barrows"

const BROTHERS: = [["Ahrim", 3565, 3288, 0], ["Dharok", 3575, 3298, 1], ["Guthan", 3577, 3282, 2], ["Karil", 3566, 3275, 3], ["Torag", 3553, 3283, 4], ["Verac", 3557, 3298, 5]]
const FULL: = 1012.0
const WIDTH: = 150.0
const ROW: = 18.0
const PAD: = 4.0
const TEXT: = Color8(255, 235, 200)

var main: Node
var killed: = 0
var potential: = 0
var drain_at: = -1.0
var _chest: Array = []
var _back: Panel
var _rows: Array = []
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
	for _i in 8:
		var a: = UiStyle.label("", "caption", TEXT, _k())
		var b: = UiStyle.label("", "caption", TEXT, _k())
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var pic: = TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		for c in [a, b, pic]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(c)
		_rows.append([a, b, pic])
	visible = false


func _k() -> float:
	return US.overlay()


func box_size() -> Vector2:
	return Vector2(WIDTH, ROW * 8 + PAD * 2.0) * _k()



static func home(vp: Vector2) -> Vector2:
	return preload("res://buff_timers_ui.gd").home(vp) + Vector2(0.0, 240.0 * (US.overlay()))


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)


func on_barrows(msg: Dictionary) -> void :
	killed = int(msg.get("killed", 0))
	potential = int(msg.get("pot", 0))


func on_drain(msg: Dictionary) -> void :
	var s: = float(msg.get("s", -1))
	drain_at = Time.get_ticks_msec() / 1000.0 + s if s >= 0.0 else -1.0



func on_chest(msg: Dictionary) -> void :
	if not Mods.on(main.side, MOD) or not bool(_val("ba_chest")):
		return
	_chest = (msg.get("items", []) as Array).map( func(r): return [int(r[0]), int(r[1])])
	if main.item_prices != null:
		main.item_prices.want(_chest.map( func(r): return r[0]))
	_say_chest()


func _say_chest() -> void :
	if _chest.is_empty() or main.item_prices == null:
		return
	var total: = 0
	for r in _chest:
		if not main.item_prices.prices.has(int(r[0])):
			return
		total += int(main.item_prices.prices[int(r[0])][0]) * int(r[1])
	_chest = []
	main.chat.add_message("Your chest is worth around %s coins." % preload("res://item_prices.gd").commas(total))



func on_puzzle(msg: Dictionary) -> void :
	if Mods.on(main.side, MOD) and bool(_val("ba_puzzle")) and main.dialogue != null and main.dialogue.has_method("outline_choice"):
		main.dialogue.outline_choice(int(msg.get("i", -1)), Color.GREEN)


func in_barrows() -> bool:
	if main == null or main.player == null:
		return false
	var p: Vector2 = main.player.pos
	var sq: = Vector2i(floori(p.x / 64.0), floori( - p.y / 64.0))
	return sq == Vector2i(55, 51) or sq == Vector2i(55, 151)



func minimap_marks() -> Array:
	if not Mods.on(main.side if main != null else null, MOD) or not bool(_val("ba_loc")) or not in_barrows():
		return []
	var out: = []
	for b in BROTHERS:
		var dead: = (killed >> int(b[3])) & 1 == 1
		out.append([float(b[1]) + 0.5, float(b[2]) + 0.5, String(b[0]).left(1), Color.from_string(str(_val("ba_dead_col" if dead else "ba_loc_col")), Color.CYAN)])
	return out


func _process(_delta: float) -> void :
	_say_chest()
	var on: bool = main != null and Mods.on(main.side, MOD) and in_barrows()
	visible = on
	if not on or _back == null:
		return
	var k: = _k()
	var lines: = []
	for b in BROTHERS:
		lines.append([b[0], "", "checkbox_2" if (killed >> int(b[3])) & 1 == 1 else "checkbox_1", TEXT])
	var pc: = potential / FULL
	var pcol: = Color.GREEN if potential >= 756 and potential < 881 else (Color.WHITE if potential < 631 else Color.YELLOW)
	lines.append(["Potential", "%.2f%%" % (pc * 100.0), "", pcol])
	if drain_at >= 0.0 and bool(_val("ba_drain")):
		var left: = maxf(0.0, drain_at - Time.get_ticks_msec() / 1000.0)
		lines.append(["Prayer drain", "0:%02d" % int(ceil(left)), "", TEXT])
	_back.size = Vector2(WIDTH, ROW * lines.size() + PAD * 2.0) * k
	for i in _rows.size():
		var a: Label = _rows[i][0]
		var b: Label = _rows[i][1]
		var pic: TextureRect = _rows[i][2]
		if i >= lines.size():
			a.text = ""
			b.text = ""
			pic.texture = null
			continue
		var y: = (PAD + ROW * i) * k
		a.position = Vector2(PAD * k, y)
		a.size = Vector2(WIDTH - 70.0, ROW) * k
		a.text = lines[i][0]
		b.position = Vector2((WIDTH - 66.0 - PAD) * k, y)
		b.size = Vector2(66.0, ROW) * k
		b.text = lines[i][1]
		b.add_theme_color_override("font_color", lines[i][3])
		pic.position = Vector2((WIDTH - PAD - 16.0) * k, y + 1.0 * k)
		pic.size = Vector2(16, 16) * k
		pic.texture = _sprite(lines[i][2]) if lines[i][2] != "" else null


func _sprite(n: String) -> Texture2D:
	if not _tex.has(n):
		var p: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % n)
		_tex[n] = ImageTexture.create_from_image(Image.load_from_file(p)) if FileAccess.file_exists(p) else null
	return _tex[n]

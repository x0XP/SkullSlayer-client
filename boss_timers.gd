extends Control






const BuffTimers: = preload("res://buff_timers_ui.gd")
const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Mods: = preload("res://mods.gd")
const MOD: = "mod_boss_timers"
const WIDTH: = 200.0
const TIME_W: = 50.0
const ROW: = 18.0
const PAD: = 4.0
const MAX_ROWS: = 6
const TEXT: = Color8(255, 235, 200)
const DIM: = Color8(190, 175, 150)

var side: Node
var timers: = {}
var pets: = {}
var infoboxes: Control
var icon: = Callable()
var _back: Panel
var _lines: Array = []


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
		var a: = UiStyle.label("", "caption", TEXT, _k())
		var b: = UiStyle.label("", "caption", DIM, _k())
		a.clip_text = true
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for c in [a, b]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(c)
		_lines.append([a, b])
	visible = false


func _k() -> float:
	return US.overlay()


func box_size() -> Vector2:
	return Vector2(WIDTH, ROW * MAX_ROWS + PAD * 2.0) * _k()



static func home(vp: Vector2) -> Vector2:
	return preload("res://boosts_ui.gd").home(vp) + Vector2(0.0, 180.0 * (US.overlay()))



func on_timer(msg: Dictionary) -> void :
	var name: = str(msg.get("name", "Boss"))
	timers[name] = Time.get_ticks_msec() / 1000.0 + float(msg.get("s", 0))
	pets[name] = int(msg.get("pet", -1))


func clear() -> void :
	timers.clear()


func _process(_delta: float) -> void :
	var now: = Time.get_ticks_msec() / 1000.0
	for k in timers.keys():
		if float(timers[k]) <= now:
			timers.erase(k)
	if infoboxes != null:
		visible = false
		var keep: = []
		if Mods.on(side, MOD):
			for name in timers:
				var id: = "bosstimer:" + str(name)
				keep.append(id)
				var pet: = int(pets.get(name, -1))
				infoboxes.put(id, icon.call(pet) if pet > 0 and icon.is_valid() else null, BuffTimers.clock(maxf(0.0, float(timers[name]) - now)), Color.WHITE, str(name), 30)
		infoboxes.drop_all("bosstimer:", keep)
		return
	visible = Mods.on(side, MOD) and not timers.is_empty()
	if not visible or _back == null:
		return
	var k: = _k()
	var names: = timers.keys()
	names.sort_custom( func(a, b): return timers[a] < timers[b])
	var count: = mini(names.size(), MAX_ROWS)
	_back.size = Vector2(WIDTH, ROW * count + PAD * 2.0) * k
	for i in MAX_ROWS:
		var a: Label = _lines[i][0]
		var b: Label = _lines[i][1]
		if i >= count:
			a.text = ""
			b.text = ""
			continue
		var y: = (PAD + ROW * i) * k
		a.position = Vector2(PAD * k, y)
		a.size = Vector2(WIDTH - TIME_W - PAD * 2.0 - 4.0, ROW) * k
		a.text = String(names[i])
		b.position = Vector2((WIDTH - TIME_W - PAD) * k, y)
		b.size = Vector2(TIME_W, ROW) * k
		b.text = BuffTimers.clock(maxf(0.0, float(timers[names[i]]) - now))

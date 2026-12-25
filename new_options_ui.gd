extends CanvasLayer








signal closed

const Polished: = preload("res://polished_ui.gd")
const Win: = preload("res://osrs_window.gd")
const Ranks: = preload("res://supporter_ranks.gd")
const US: = preload("res://ui_scale.gd")
const SAVE: = "user://welcome.cfg"
const UPDATE: = "2026-11-27"

const ROWS: = [
	["#Over npcs"], 
	["hp_bar_style", "standard_health_30_0"], 
	["npc_levels", "options_icons_9"], 
	["#Supporter ranks"], 
	["chat_rank_fx", "badge:godslayer"], 
	["tag_rank_fx", "badge:mythic"], 
	["#Other players"], 
	["cos_all", "side_icons_4"], 
]

const PARTS: = ["cos_gear", "cos_skins", "cos_hair", "cos_eyes", "cos_glow", "cos_wings", "cos_pets", "cos_tele", "cos_ranks"]
const W: = 640.0
const PAD: = 14.0
const TOP: = 40.0
const PIC: = 36.0
const ROW: = 44.0
const HEAD: = 24.0
const BTN_H: = 28.0
const TICK_H: = 22.0
const FOOT: = 44.0

var main: Node
var win: Control
var _rows: = {}


func _ready() -> void :
	layer = 113
	win = Control.new()
	win.visible = false
	add_child(win)


func is_open() -> bool:
	return win != null and win.visible



static func should_show() -> bool:
	var cf: = ConfigFile.new()
	cf.load(SAVE)
	return str(cf.get_value("new_options", "seen", "")) != UPDATE


func open() -> void :
	_rows.clear()
	for c in main.esc_menu.settings_win.cats():
		for section in c[4]:
			for r in section[1]:
				if r is Dictionary and r.has("key"):
					_rows[str(r["key"])] = r
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void :
	if not is_open():
		return
	win.visible = false
	var cf: = ConfigFile.new()
	cf.load(SAVE)
	cf.set_value("new_options", "seen", UPDATE)
	cf.save(SAVE)
	closed.emit()


func _input(event: InputEvent) -> void :
	if is_open() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _val(key: String) -> Variant:
	return main.esc_menu._val(key)


func _choices(key: String) -> Array:
	var r: Dictionary = _rows.get(key, {})
	return ["On", "Off"] if str(r.get("kind", "")) == "toggle" else Array(r.get("opts", []))


func _build() -> void :
	for c in win.get_children():
		win.remove_child(c)
		c.queue_free()
	var body: = TOP + 22.0
	for r in ROWS:
		body += HEAD if str(r[0]).begins_with("#") else ROW
	body += ceil(PARTS.size() / 3.0) * TICK_H + 10.0
	var size: = Vector2(W, body + FOOT)
	win.top_level = true
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.size = size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(win, size, "New look options", close, body)
	win.add_child(Win.label("This update adds these. Pick what you see; Settings changes them any time.", Rect2(PAD, TOP - 4, W - 2 * PAD, 20), Polished.ORANGE, "p12"))
	var y: = TOP + 22.0
	for r in ROWS:
		var key: = str(r[0])
		if key.begins_with("#"):
			win.add_child(Win.label(key.substr(1), Rect2(PAD, y + 4, W - 2 * PAD, 18), Polished.GOLD, "b12"))
			y += HEAD
			continue
		_row(key, str(r[1]), y)
		y += ROW
		if key == "cos_all":
			_parts(y)
	var all: = Button.new()
	all.text = "All settings"
	Polished.button(all)
	all.position = Vector2(PAD, body + 8)
	all.size = Vector2(130, BTN_H)
	all.focus_mode = Control.FOCUS_NONE
	all.pressed.connect( func():
		close()
		main.esc_menu.open("interface"))
	win.add_child(all)
	var done: = Button.new()
	done.text = "Done"
	Polished.button(done)
	done.position = Vector2(W - PAD - 110, body + 8)
	done.size = Vector2(110, BTN_H)
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(close)
	win.add_child(done)
	var vp: = win.get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / size.x, (vp.y - 16) / size.y))
	win.scale = Vector2(fit, fit)
	win.position = ((vp - size * fit) * 0.5).round()
	win.visible = true



func _row(key: String, pic: String, y: float) -> void :
	var r: Dictionary = _rows.get(key, {})
	var well: = Panel.new()
	well.position = Vector2(PAD, y + 2)
	well.size = Vector2(PIC + 4, PIC + 4)
	well.add_theme_stylebox_override("panel", Polished.box(false, true, false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(well)
	var tex: Texture2D = Ranks.badge(pic.substr(6)) if pic.begins_with("badge:") else Win.sprite(pic)
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.position = Vector2(PAD + 4, y + 6)
	t.size = Vector2(PIC - 4, PIC - 4)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(t)
	var choices: = _choices(key)
	var bw: = 104.0 if choices.size() <= 2 else 96.0
	var bx: = W - PAD - choices.size() * (bw + 4) + 4
	var name: = Win.label(str(r.get("name", key)), Rect2(PAD + PIC + 14, y + 4, bx - (PAD + PIC + 22), PIC), Polished.ORANGE, "b12")
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.tooltip_text = str(r.get("tip", ""))
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	win.add_child(name)
	var cur: Variant = _val(key)
	for i in choices.size():
		var b: = Button.new()
		b.text = str(choices[i])
		var value: Variant = (i == 0) if cur is bool else i
		Polished.button(b, cur == value)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.position = Vector2(bx + i * (bw + 4), y + 6)
		b.size = Vector2(bw, BTN_H)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = str(r.get("tip", ""))
		b.pressed.connect( func():
			main.esc_menu._put(key, value)
			_build())
		win.add_child(b)



func _parts(y0: float) -> void :
	var on: = bool(_val("cos_all"))
	var col_w: = (W - 2 * PAD) / 3.0
	for i in PARTS.size():
		var key: String = PARTS[i]
		var r: Dictionary = _rows.get(key, {})
		var at: = Vector2(PAD + 4 + (i % 3) * col_w, y0 + (i / 3) * TICK_H)
		var tick: = TextureButton.new()
		var lit: = bool(_val(key))
		tick.texture_normal = Win.sprite("checkbox_2" if lit else "checkbox_0")
		tick.texture_hover = Win.sprite("checkbox_5" if lit else "checkbox_3")
		tick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tick.position = at + Vector2(0, 2)
		tick.size = Vector2(16, 16)
		tick.focus_mode = Control.FOCUS_NONE
		tick.disabled = not on
		tick.modulate = Color(1, 1, 1, 1.0 if on else 0.45)
		tick.tooltip_text = str(r.get("tip", ""))
		tick.pressed.connect( func():
			main.esc_menu._put(key, not lit)
			_build())
		win.add_child(tick)
		var l: = Win.label(str(r.get("name", key)), Rect2(at + Vector2(22, 0), Vector2(col_w - 26, 20)), Polished.ORANGE if on else Color(0.55, 0.5, 0.42), "p12")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.tooltip_text = tick.tooltip_text
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		win.add_child(l)

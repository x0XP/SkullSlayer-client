extends "res://shop_ui.gd"









const WINDOW_SIZE: = Vector2(480, 316)
const LEFT: = Rect2(8, 36, 140, 272)
const RIGHT: = Rect2(154, 36, 318, 272)
const ROW_H: = 44.0
const ROWS_Y: = 96.0
const WHITE: = Color(1.0, 1.0, 1.0)
const GREY: = Color8(150, 150, 150)
const INFO: = "Select the rank you'd like to attempt for this trial. Higher ranks are more challenging and require completion of the previous rank. XP is awarded on trial completion regardless of the time taken. Bonus XP is awarded for your first completion of each rank."
const Polished: = preload("res://polished_ui.gd")
const Bundle: = preload("res://asset_bundle.gd")

var data: = {}
var _body: Control


func _build() -> void :
	root.size = WINDOW_SIZE
	title = Polished.frame(root, WINDOW_SIZE, "Barracuda Trials", close)
	for rect in [LEFT, RIGHT]:
		var panel: = Panel.new()
		panel.position = rect.position
		panel.size = rect.size
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", Polished.box(false, true))
		root.add_child(panel)
	var info: = _label(INFO, Rect2(RIGHT.position.x + 6, RIGHT.position.y + 4, RIGHT.size.x - 12, 80), ORANGE)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	info.label_settings.line_spacing = -4.0
	root.add_child(info)
	info.size = Vector2(RIGHT.size.x - 12, 90)
	root.add_child(_label("Current Rank", Rect2(LEFT.position.x, LEFT.position.y + 6, LEFT.size.x, 20), Polished.GOLD, "b12"))
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_body)


func place(vp: Vector2) -> void :
	var scale_factor: = preload("res://ui_scale.gd").window(vp, WINDOW_SIZE)
	root.scale = Vector2.ONE * scale_factor
	position = ((vp - WINDOW_SIZE * scale_factor) / 2).round()



func on_select(msg: Dictionary) -> void :
	data = msg
	if not visible:
		visible = true
		place(get_viewport().get_visible_rect().size)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void :
	_hide()



static func ticks_text(ticks: int) -> String:
	var seconds: = int(round(ticks * 0.6))
	return "%d:%02d" % [seconds / 60, seconds % 60]


static func thousands(n: int) -> String:
	var s: = str(n)
	var out: = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _icon(name: String, at: Vector2, size: = Vector2.ZERO, parent: Control = _body) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = Classic.sprite("bt_" + name)
	t.position = at
	if size != Vector2.ZERO:
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size = size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _refresh() -> void :
	title.text = "The %s" % String(data.get("name", ""))
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var ranks: Array = data.get("ranks", [])
	var current: = 0
	for i in ranks.size():
		if int(ranks[i][7]) == 1:
			current = i

	_icon("big_%d" % current, Vector2(LEFT.position.x + 38, LEFT.position.y + 30), Vector2(64, 64))
	for i in range(1, ranks.size()):
		var y: = LEFT.position.y + 120 + (i - 1) * 46
		_icon("rank_%d" % i, Vector2(LEFT.position.x + 3, y + 2), Vector2(28, 28))
		var best: = int(ranks[i][5])
		var l: = _label("Best Time: %s" % (ticks_text(best) if best > 0 else "-"), Rect2(LEFT.position.x + 35, y + 8, LEFT.size.x - 37, 16), WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.clip_text = true
		_body.add_child(l)
	for i in ranks.size():
		_row(i, ranks[i], RIGHT.position.y + ROWS_Y + i * ROW_H)


func _row(rank: int, row: Array, y: float) -> void :
	var x: = RIGHT.position.x
	var limit: = int(row[1])
	var open: = int(row[6]) == 1
	var achieved: = int(row[7]) == 1
	var line: = ColorRect.new()
	line.color = Color(0, 0, 0, 0.35)
	line.position = Vector2(x + 2, y - 4)
	line.size = Vector2(RIGHT.size.x - 4, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(line)
	_icon("rank_%d" % rank, Vector2(x + 4, y + 2), Vector2(34, 34))
	var start: = Button.new()
	start.position = Vector2(x + 41, y + 7)
	start.size = Vector2(73, 24)
	start.focus_mode = Control.FOCUS_NONE
	start.text = String(row[0])
	start.disabled = not open
	start.tooltip_text = ("Start the %s rank." % String(row[0])) if open else ("Achieve the %s rank first." % String(data["ranks"][rank - 1][0]))
	Polished.button(start)
	start.add_theme_font_override("font", UiFont.get_font("p12"))
	start.add_theme_color_override("font_disabled_color", GREY)
	var key: = String(data.get("key", ""))
	start.pressed.connect( func():
		command.emit("say /sail trial start %s %d" % [key, rank])
		close())
	_body.add_child(start)
	_icon("flag", Vector2(x + 118, y + 10), Vector2(16, 16))
	_value(ticks_text(limit) if limit > 0 else "-", Rect2(x + 136, y + 10, 34, 16))
	_icon("crate", Vector2(x + 173, y + 9), Vector2(18, 18))
	_value(str(int(row[2])), Rect2(x + 193, y + 10, 24, 16))


	var bonus: = int(row[4])
	var one: = bonus <= 0
	_icon("xp", Vector2(x + 215, y + (10 if one else 1)), Vector2(18, 18))
	_value(thousands(int(row[3])), Rect2(x + 234, y + (11 if one else 2), 42, 16))
	if not one:
		_icon("xp", Vector2(x + 215, y + 21), Vector2(18, 18))
		if achieved:
			_icon("tick", Vector2(x + 236, y + 23), Vector2(16, 14))
		else:
			_value(thousands(bonus), Rect2(x + 234, y + 22, 42, 16))
	var reward: = int(row[8])
	if reward > 0:
		var slot: = Panel.new()
		slot.position = Vector2(x + 278, y + 1)
		slot.size = Vector2(36, 34)
		slot.add_theme_stylebox_override("panel", Polished.box(false, true))
		slot.tooltip_text = "This rank's reward (not given in Skull Slayer yet)."
		_body.add_child(slot)
		var icon: = TextureRect.new()
		var img: = Bundle.image("res://assets/ui/items/%d.png" % reward)
		icon.texture = ImageTexture.create_from_image(img) if img != null else null
		icon.position = Vector2(2, 1)
		icon.size = Vector2(32, 32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)


func _value(text: String, rect: Rect2) -> void :
	var l: = _label(text, rect, WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.clip_text = true
	_body.add_child(l)

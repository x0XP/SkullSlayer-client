extends RefCounted





const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const US: = preload("res://ui_scale.gd")
const COLS: = 6
const CELL: = 40.0
const GAP: = 6.0
const PAD: = 18.0
const TOP: = 40.0
const Q_H: = 20.0
const FOOT: = 42.0

const FILES: = {"runecraft": "runecrafting"}


static func build(win: Control, m: Dictionary, answer: Callable, cancel: Callable) -> void :
	for c in win.get_children():
		c.free()
	var opts: Array = m.get("opts", [])
	var rows: = int(ceil(opts.size() / float(COLS)))
	var grid_w: = COLS * CELL + (COLS - 1) * GAP
	var title: = String(m.get("title", ""))
	var probe: = Win.label(title, Rect2(0, 0, 1, 1), Polished.ORANGE, "p12")
	var text_w: float = probe.get_minimum_size().x + 8.0
	probe.free()
	var line_w: = maxf(grid_w, text_w)
	var width: = line_w + PAD * 2
	var gx: = PAD + (line_w - grid_w) * 0.5
	var body: = TOP + Q_H + 8.0 + rows * CELL + (rows - 1) * GAP + 12.0
	var size: = Vector2(width, body + FOOT)
	var caption: = String(m.get("name", ""))
	win.top_level = true
	win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	win.size = size
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.z_index = 80
	Polished.frame(win, size, caption if caption != "" else "Lamp", cancel, body)
	var q: = Win.label(title, Rect2(PAD, TOP, line_w, Q_H), Polished.ORANGE, "p12")
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.clip_text = true
	q.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	win.add_child(q)
	q.size = Vector2(line_w, Q_H)

	var confirm: = Button.new()
	Polished.button(confirm)
	confirm.text = "Confirm"
	confirm.position = Vector2((width - 120.0) * 0.5, body + 8.0)
	confirm.size = Vector2(120, 26)
	confirm.disabled = true
	confirm.focus_mode = Control.FOCUS_NONE
	confirm.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	win.add_child(confirm)
	var picked: = [0]
	var boxes: Array = []
	confirm.pressed.connect( func():
		if picked[0] > 0:
			answer.call(picked[0]))
	for i in opts.size():
		var name: = String(opts[i])
		var b: = Button.new()
		Polished.button(b, false, true)
		b.position = Vector2(gx + (i % COLS) * (CELL + GAP), TOP + Q_H + 8.0 + (i / COLS) * (CELL + GAP))
		b.size = Vector2(CELL, CELL)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = name
		b.set_meta("n", i + 1)
		b.set_meta("skill", name)
		var file: = String(FILES.get(name.to_lower(), name.to_lower()))
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/skill_%s.png" % file))
		if img != null:
			var pic: = TextureRect.new()
			pic.texture = ImageTexture.create_from_image(img)
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			pic.size = Vector2(CELL, CELL)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(pic)
		else:
			b.text = name.substr(0, 3)
		var n: = i + 1
		b.pressed.connect( func():
			picked[0] = n
			confirm.disabled = false
			for k in boxes.size():
				Polished.button(boxes[k], k == n - 1, true))
		b.gui_input.connect( func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
				answer.call(n))
		win.add_child(b)
		boxes.append(b)

	var vp: = win.get_viewport_rect().size
	var fit: = minf(US.s, minf((vp.x - 16) / size.x, (vp.y - 16) / size.y))
	win.scale = Vector2(fit, fit)
	win.position = ((vp - size * fit) * 0.5).round()
	win.visible = true

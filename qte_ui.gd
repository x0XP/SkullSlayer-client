extends Control








const UiFont: = preload("res://ui_font.gd")
const Binds: = preload("res://binds.gd")
const OsrsCharacter: = preload("res://character.gd")
const TENDRILS: = 248281
const SPORE_MODEL: = 248285
const SPORE: = Color(0.55, 0.78, 0.32)
const SPORE_DARK: = Color(0.22, 0.36, 0.12)
const TENDRIL: = Color(0.45, 0.05, 0.07, 0.3)
const VIEW: = 10.0

var net: Node
var player: Node
var _id: = 0
var _left: = 0.0
var _total: = 1.0
var _spores: Array = []
var _bar: ColorRect
var _bar_back: ColorRect
var _label: Label
var _tint: ColorRect
var _mouse_before: = Input.MOUSE_MODE_VISIBLE
var _view: SubViewport
var _vc: SubViewportContainer
var _stage: Node3D
var _front: Node3D
var _art: = false


class Spore extends Control:
	var popped: = false
	var drawn: = true
	var phase: = randf() * TAU

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _process(delta: float) -> void :
		if drawn:
			phase += delta * 5.0
			queue_redraw()

	func _draw() -> void :
		if popped or not drawn:
			return
		var c: = size / 2.0
		var r: = size.x * 0.42 * (1.0 + 0.06 * sin(phase))
		draw_circle(c, r, SPORE_DARK)
		draw_circle(c, r * 0.82, SPORE)
		for k in 6:
			var a: = k * TAU / 6.0 + phase * 0.2
			draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.5, r * 0.12, SPORE_DARK)

	func _gui_input(event: InputEvent) -> void :
		if not popped and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			popped = true
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			queue_redraw()
			accept_event()


func _ready() -> void :
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	visible = false
	_art = FileAccess.file_exists(_path(TENDRILS)) and FileAccess.file_exists(_path(SPORE_MODEL))
	_tint = ColorRect.new()
	_tint.color = TENDRIL
	_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_tint)
	if _art:
		_vc = SubViewportContainer.new()
		_vc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_vc)
		_view = SubViewport.new()
		_view.own_world_3d = true
		_view.transparent_bg = true
		_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		_vc.add_child(_view)
		var cam: = Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = VIEW
		cam.position = Vector3(0, 0, 50)
		_view.add_child(cam)
		_stage = Node3D.new()
		_view.add_child(_stage)
	_label = Label.new()
	_label.text = "Destroy the spores!"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiFont.hud(_label, 32, Color(0.95, 0.85, 0.6))
	add_child(_label)
	_bar_back = ColorRect.new()
	_bar_back.color = Color(0, 0, 0, 0.6)
	_bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_back)
	_bar = ColorRect.new()
	_bar.color = Color(0.8, 0.12, 0.1)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)



func on_qte(msg: Dictionary) -> void :
	_clear()
	_id = int(msg.get("id", 0))
	_total = maxf(float(msg.get("ms", 5000)) / 1000.0, 0.5)
	_left = _total

	var vp: = get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	if _art:
		_vc.position = Vector2.ZERO
		_vc.size = vp
		_view.size = Vector2i(vp)

		_front = _model(TENDRILS, Vector2(0, - VIEW * 0.05), VIEW * 0.9, "spawn", false, 0.0)
	var side: = clampf(vp.y * 0.11, 56.0, 120.0)
	var n: = clampi(int(msg.get("n", 5)), 1, 12)
	for k in n:
		var s: = Spore.new()
		s.size = Vector2(side, side)

		var a: = k * TAU / n + randf_range(-0.1, 0.1)
		var d: = maxf(n * side * 1.15 / TAU, vp.y * randf_range(0.08, 0.16))
		s.position = vp / 2.0 + Vector2(cos(a), sin(a)) * d - s.size / 2.0
		var model: Node3D = null
		if _art:
			var at: = s.position + s.size / 2.0
			model = _model(SPORE_MODEL, Vector2((at.x - vp.x / 2.0) / vp.y * VIEW, - (at.y - vp.y / 2.0) / vp.y * VIEW), side / vp.y * VIEW, "spawn", true, 10.0)
			s.drawn = model == null
		add_child(s)
		_spores.append([s, model])
	move_child(_label, get_child_count() - 1)
	_label.position = Vector2(0, vp.y * 0.16)
	_label.size = Vector2(vp.x, 40)
	_bar_back.position = Vector2(vp.x * 0.3, vp.y * 0.16 + 48)
	_bar_back.size = Vector2(vp.x * 0.4, 12)
	_bar.position = _bar_back.position
	_bar.size = _bar_back.size
	move_child(_bar_back, get_child_count() - 1)
	move_child(_bar, get_child_count() - 1)
	if player != null:
		player.frozen_left = maxf(player.frozen_left, _total)
	if not visible:
		_mouse_before = Input.mouse_mode
	visible = true
	_free_mouse_centered()
	_free_mouse_centered.call_deferred()



func _free_mouse_centered() -> void :
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if visible:
		get_viewport().warp_mouse(get_viewport_rect().size / 2.0)



func _input(event: InputEvent) -> void :
	if visible and is_processing() and event is InputEventKey and event.pressed and Binds.is_event(event, "mouse"):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void :
	if not visible:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_left -= delta
	_bar.size.x = _bar_back.size.x * clampf(_left / _total, 0.0, 1.0)
	for e in _spores:
		var s: Spore = e[0]
		if s.popped and e[1] != null and not (e[1] as Node).has_meta("dying"):
			(e[1] as Node).set_meta("dying", true)
			((e[1] as Node).get_meta("model") as Node3D).call("play_once", "death", 1.0)


			var entry: Array = e
			get_tree().create_timer(0.35).timeout.connect( func():
				if entry[1] != null and is_instance_valid(entry[1]):
					(entry[1] as Node).queue_free()
				entry[1] = null)
	if _spores.all( func(e): return (e[0] as Spore).popped):
		if net != null:
			net.send_line("qte %d" % _id)
		_close()
	elif _left <= 0.0:
		_close()


func _close() -> void :
	Input.mouse_mode = _mouse_before
	if not _art or _front == null:
		visible = false
		_clear()
		return

	set_process(false)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
	_bar.visible = false
	_bar_back.visible = false
	for m in [_front]:
		if m != null:
			(m.get_meta("model") as Node3D).call("play_once", "despawn", 1.0)
	var tw: = create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback( func():
		visible = false
		_clear()
		_tint.mouse_filter = Control.MOUSE_FILTER_STOP
		_label.visible = true
		_bar.visible = true
		_bar_back.visible = true
		set_process(true))


func _clear() -> void :
	for e in _spores:
		(e[0] as Node).queue_free()
		if e[1] != null:
			(e[1] as Node).queue_free()
	_spores.clear()
	if _front != null and is_instance_valid(_front):
		_front.queue_free()
	_front = null




func _model(id: int, at: Vector2, tall: float, first: String, wide: bool, depth: float) -> Node3D:
	var pivot: = Node3D.new()
	_stage.add_child(pivot)
	var c: Node3D = OsrsCharacter.new()
	pivot.add_child(c)
	if not c.load_from(_path(id)):
		pivot.queue_free()
		return null
	var box: = _bounds(id)
	var k: = tall / maxf(box.size.x if wide else box.size.y, 0.001)
	pivot.scale = Vector3.ONE * k
	c.position = - box.get_center()
	pivot.position = Vector3(at.x, at.y, depth)
	c.call("play", "idle")
	c.call("play_once", first, 1.0)
	pivot.set_meta("model", c)
	return pivot



func _bounds(id: int) -> AABB:
	var f: = FileAccess.open(_path(id), FileAccess.READ)
	var data = JSON.parse_string(preload("res://asset_bundle.gd").inflated(f.get_buffer(f.get_length())).get_string_from_utf8()) if f != null else null
	if typeof(data) != TYPE_DICTIONARY:
		return AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	var rs: Array = data.get("rs", [0.0078125, 0.0078125, 0.0078125])
	var p: Array = data.get("pos", [])
	var lo: = Vector3(INF, INF, INF)
	var hi: = - lo
	for i in range(0, p.size() - 2, 3):
		var v: = Vector3(float(p[i]) * float(rs[0]), - float(p[i + 1]) * float(rs[1]), - float(p[i + 2]) * float(rs[2]))
		lo = lo.min(v)
		hi = hi.max(v)
	return AABB(lo, hi - lo) if lo.x != INF else AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)


func _path(id: int) -> String:
	return preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % id)

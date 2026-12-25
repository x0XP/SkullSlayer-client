extends Node










const Binds: = preload("res://binds.gd")
const WI: = preload("res://world_interact.gd")
const FREE_STEP: = 10

var main
var piece: Array = []
var deg: = 0
var snap: = true
var grid: = true
var _ghost: Node3D
var _at: = Vector2i(-1, -1)
var _off: = Vector2i.ZERO
var _base: = Vector3.ZERO
var _shown_deg: = -1
var _hint: Label


func active() -> bool:
	return not piece.is_empty()


func start(it: Array) -> void :
	stop()
	piece = it
	if _hint == null and main != null and main.hud_layer != null:
		_hint = preload("res://osrs_window.gd").label("", Rect2(0, 0, 900, 22), Color8(255, 255, 0), "b12")
		main.hud_layer.add_child(_hint)
	_update_hint()


func stop() -> void :
	piece = []
	if is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	_at = Vector2i(-1, -1)
	_shown_deg = -1
	if _hint != null:
		_hint.visible = false


func _update_hint() -> void :
	if _hint == null:
		return
	_hint.visible = active()

	_hint.text = """
""".join(["Placing %s" % (String(piece[1]) if active() else ""), 
		"%s: place it" % Binds.key_name("take"), 
		"%s: use what you aim at (Remove)" % Binds.key_name("use"), 
		"Mouse wheel: turn it", 
		"%s: turning in %s" % [Binds.key_name("house_snap"), "quarter turns" if snap else "free steps"], 
		"%s: snap to tiles %s" % [Binds.key_name("house_grid"), "on" if grid else "off (slides freely)"], 
		"Esc: stop placing"])
	_hint.size = Vector2(900, 22 * 7)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	_hint.position = Vector2((vp.x - _hint.size.x) * 0.5, vp.y * 0.12)



func _tile() -> Vector2i:
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null or main.player == null:
		return Vector2i(-1, -1)
	var at: Vector2 = main.get_viewport().get_mouse_position()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		at = main.get_viewport().get_visible_rect().size * 0.5
	var o: Vector3 = cam.project_ray_origin(at)
	var d: Vector3 = cam.project_ray_normal(at)
	var y: float = (main.player as Node3D).global_position.y
	if absf(d.y) < 0.0001:
		return Vector2i(-1, -1)
	var t: float = (y - o.y) / d.y
	if t <= 0.0:
		return Vector2i(-1, -1)
	var p: Vector3 = o + d * t
	var w: = int(piece[5]); var l: = int(piece[6])
	if _quarter() % 2 == 1:
		var k: = w;w = l;l = k

	var corner: = Vector2(p.x - w / 2.0, - p.z - l / 2.0)
	var tile: = Vector2i(floori(corner.x + 0.5), floori(corner.y + 0.5))
	_off = Vector2i.ZERO if grid else Vector2i(clampi(roundi((corner.x - tile.x) * 8.0), -4, 4), clampi(roundi((corner.y - tile.y) * 8.0), -4, 4))
	return tile


func _quarter() -> int:
	return int(floor((deg + 45) / 90.0)) % 4


func _process(_delta: float) -> void :
	if not active() or main == null or main.world_pack == null or not main.world_pack.ok:
		return
	var at: = _tile()
	if at.x < 0:
		return
	if at == _at and deg == _shown_deg and is_instance_valid(_ghost):
		_ghost.position = _base + Vector3(_off.x / 8.0, 0.0, - _off.y / 8.0)
		return
	_at = at
	_shown_deg = deg
	if is_instance_valid(_ghost):
		_ghost.queue_free()

	_ghost = main.world_pack.spawn_loc(int(piece[0]), int(piece[8]) if piece.size() > 8 else 10, _quarter(), at.x, at.y, 0)
	if _ghost == null:
		return
	_ghost.position = Vector3(floori(at.x / 64.0) * 64, 0, - floori(at.y / 64.0) * 64)
	var w: = int(piece[5]); var l: = int(piece[6])
	if _quarter() % 2 == 1:
		var k: = w;w = l;l = k
	WI.turn_free(_ghost, at.x, at.y, w, l, deg - _quarter() * 90)
	_base = _ghost.position
	_ghost.position = _base + Vector3(_off.x / 8.0, 0.0, - _off.y / 8.0)
	for mi in _ghost.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).transparency = 0.45
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(_ghost)


func _input(event: InputEvent) -> void :
	if not active():
		return
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and main.get_viewport().gui_get_hovered_control() != null\
	and Binds.interface_event(event):
		return
	var handled: = true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		stop()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		stop()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var step: = 90 if snap else FREE_STEP
		var dir: = 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
		deg = ((deg + dir * step) % 360 + 360) % 360
		if snap:
			deg = _quarter() * 90
	elif Binds.is_event(event, "house_snap") and event.is_pressed() and not event.is_echo():
		snap = not snap
		if snap:
			deg = _quarter() * 90
		_update_hint()
	elif Binds.is_event(event, "house_grid") and event.is_pressed() and not event.is_echo():
		grid = not grid
		_update_hint()
	elif Binds.is_event(event, "take") and event.is_pressed() and not event.is_echo():
		if _at.x >= 0:
			main.net.send_line("housebuild place t%d,%d %d %d deg %d %d" % [_at.x, _at.y, int(piece[0]), deg, _off.x, _off.y])
	else:
		handled = false
	if handled:
		main.get_viewport().set_input_as_handled()

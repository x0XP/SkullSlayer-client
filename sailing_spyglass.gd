extends Node

signal command(line: String)
const UiStyle: = preload("res://ui_style.gd")
var cam: Camera3D
var player: Node3D
var _active: = false
var _age: = 0.0
var _fade_out: = 20.0
var _shots: Array = []
var _panel: ColorRect
var _caption: Label
var _material: ShaderMaterial
var _position: = Vector3.ZERO
var _look: = Vector3.ZERO
var _have_pose: = false


func _ready() -> void :
	process_priority = 110
	var overlay: = CanvasLayer.new()
	overlay.layer = 105
	add_child(overlay)
	_panel = ColorRect.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	overlay.add_child(_panel)
	var shader: = Shader.new()
	shader.code = "shader_type canvas_item;\r\nuniform vec2 screen_size = vec2(1920.0,1080.0);\r\nuniform float black = 0.0;\r\nuniform float lens = 0.0;\r\nvoid fragment() {\r\n    vec2 p = (FRAGCOORD.xy-screen_size*0.5)/min(screen_size.x,screen_size.y);\r\n    float edge = smoothstep(0.43,0.45,length(p));\r\n    COLOR = vec4(0.0,0.0,0.0,max(black,edge*lens));\r\n}"








	_material = ShaderMaterial.new()
	_material.shader = shader
	_panel.material = _material
	_caption = UiStyle.label("", "body", UiStyle.TEXT, 1.0, true)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_caption)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void :
	var size: = get_viewport().get_visible_rect().size
	_material.set_shader_parameter("screen_size", size)
	_caption.position = Vector2(size.x * 0.15, size.y - 100)
	_caption.size = Vector2(size.x * 0.7, 80)


func on_view(message: Dictionary) -> void :
	if int(message.get("on", 0)) == 0:
		stop()
		return
	var view: Dictionary = message.get("view", {})
	_shots = view.get("shots", [])
	_fade_out = float(view.get("fadeOut", 20))
	_caption.text = UiStyle.untag(str(message.get("hint", "Observing the coast...")))
	_age = 0.0
	_have_pose = false
	_active = true
	_panel.visible = true


func stop() -> void :
	_active = false
	_have_pose = false
	_panel.visible = false


func _point(shot: Array) -> Vector3:
	var x: = float(shot[2]) + 0.5
	var y: = float(shot[3]) + 0.5
	return Vector3(x, float(player.height_at(x, y)) + float(shot[4]) / 128.0, - y)


func _process(delta: float) -> void :
	if not _active or cam == null or player == null:
		return
	var dt: float = delta / maxf(Engine.time_scale, 0.02)
	_age += dt
	var tick: = _age / 0.6
	var ending: = tick - 3.0 - _fade_out
	var black: float = clampf((tick - 1.0) / 1.5, 0.0, 1.0) if tick < 3.0 else clampf(1.0 - (tick - 3.0), 0.0, 1.0)
	var lens: float = clampf(tick - 5.0, 0.0, 1.0)
	if ending >= 0.0:
		black = clampf(ending / 2.0, 0.0, 1.0)
	if ending >= 3.0:
		black = clampf(1.0 - (ending - 3.0) / 2.0, 0.0, 1.0)
		lens = 0.0
	_material.set_shader_parameter("black", black)
	_material.set_shader_parameter("lens", lens)
	_caption.visible = tick >= 5.0 and ending < 0.0
	if tick >= 3.0 and ending < 3.0:
		var move: Array = []
		var look: Array = []
		for shot: Array in _shots:
			if float(shot[0]) > tick - 3.0:
				continue
			if str(shot[1]) == "moveto":
				move = shot
			elif str(shot[1]) == "lookat":
				look = shot
		if not move.is_empty() and not look.is_empty():
			var position_goal: = _point(move)
			var look_goal: = _point(look)
			if not _have_pose:
				_position = position_goal
				_look = look_goal
				_have_pose = true
			var move_step: float = (float(move[5]) / 128.0 + _position.distance_to(position_goal) * float(move[6]) / 1000.0) * dt / 0.02
			var look_step: float = (float(look[5]) / 128.0 + _look.distance_to(look_goal) * float(look[6]) / 1000.0) * dt / 0.02
			_position = _position.move_toward(position_goal, move_step)
			_look = _look.move_toward(look_goal, look_step)
			cam.global_position = _position
			if _position.distance_squared_to(_look) > 0.001:
				var direction: = (_look - _position).normalized()
				cam.look_at(_look, Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.999 else Vector3.UP)
	if ending > 10.0:
		stop()


func _input(event: InputEvent) -> void :
	if _active and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		command.emit("say /sail cancelview")
		stop()
		get_viewport().set_input_as_handled()

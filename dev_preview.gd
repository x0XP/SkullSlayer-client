extends SubViewportContainer




const Bundle: = preload("res://asset_bundle.gd")
const Character: = preload("res://character.gd")

var _vp: SubViewport
var _ch: Node3D
var _pivot: Node3D
var _anim: = ""
var _worn: Array = []
var _label: Label


func _ready() -> void :
	stretch = true
	custom_minimum_size = Vector2(0, 250)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	visibility_changed.connect(_ensure_preview)
	_ensure_preview.call_deferred()


var _pending_anim: = ""
var _pending_rate: = 1.0
var _pending_worn: Array = []


func _ensure_preview() -> void :
	if _vp != null or not is_visible_in_tree():
		return
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.085, 0.095, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.87, 0.95)
	env.ambient_light_energy = 0.9
	var we: = WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun: = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.1
	_vp.add_child(sun)
	var disc: = MeshInstance3D.new()
	var cyl: = CylinderMesh.new()
	cyl.top_radius = 1.25
	cyl.bottom_radius = 1.3
	cyl.height = 0.06
	disc.mesh = cyl
	disc.position = Vector3(0, -0.03, 0)
	var dm: = StandardMaterial3D.new()
	dm.albedo_color = Color(0.16, 0.18, 0.22)
	disc.material_override = dm
	_vp.add_child(disc)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_ch = Character.new()
	if _ch.load_from(preload("res://asset_path.gd").of("res://assets/char_man.json")):
		_pivot.add_child(_ch)
		_ch.play("ready")
	else:
		_ch = null
	var cam: = Camera3D.new()
	cam.fov = 34.0
	_vp.add_child(cam)
	cam.position = Vector3(0.0, 1.15, 3.5)
	cam.look_at(Vector3(0.0, 0.9, 0.0))
	cam.current = true
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
	_label.position = Vector2(8, 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	set_worn(_pending_worn)
	show_anim(_pending_anim, _pending_rate)
	_pending_worn.clear()



func show_anim(anim: String, rate: = 1.0) -> void :
	if _vp == null:
		_pending_anim = anim
		_pending_rate = rate
		return
	if _ch == null or anim == "" or not _ch.has_anim(anim):
		return
	_anim = anim
	_ch.release()
	_ch.current = ""
	_ch.play(anim, rate)
	_label.text = anim


func shown() -> String:
	return _anim



func set_worn(ids: Array) -> void :
	if _vp == null:
		_pending_worn = ids.duplicate()
		return
	if _ch == null or ids == _worn:
		return
	for id in _worn:
		_ch.remove_attachment(int(id))
	_worn = ids.duplicate()
	for id in _worn:
		var path: = preload("res://asset_path.gd").of("res://assets/wear/%d.json" % int(id))
		if Bundle.has(path):
			_ch.add_attachment(int(id), path)


func _gui_input(ev: InputEvent) -> void :
	if ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and _pivot != null:
		_pivot.rotation.y += ev.relative.x * 0.012

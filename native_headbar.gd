extends MeshInstance3D

static var _styles: Dictionary = {}
var source: Node3D
var start: = 0.0
var finish: = 0.0
var elapsed: = 0.0
var seconds: = 0.0
var fraction: = 0.0

static func styles() -> Dictionary:
	if _styles.is_empty():
		var path: = preload("res://asset_path.gd").of("res://assets/ui/headbars.json")
		var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
		if raw is Dictionary: _styles = raw
	return _styles

func update_bar(row: Dictionary, from_fill: float, to_fill: float, milliseconds: int) -> void :
	if mesh == null:
		var quad: = QuadMesh.new()
		quad.size = Vector2(float(row.width), float(row.height)) / 30.0
		mesh = quad
		var mat: = preload("res://hp_bar.gd").osrs_material()
		mat.set_shader_parameter("front", preload("res://osrs_window.gd").sprite(str(row.front)))
		mat.set_shader_parameter("back", preload("res://osrs_window.gd").sprite(str(row.back)))
		mat.set_shader_parameter("pixels", float(row.width))
		material_override = mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layers = 1
	start = clampf(from_fill / float(row.width), 0.0, 1.0)
	finish = clampf(to_fill / float(row.width), 0.0, 1.0)
	seconds = maxf(0.0, milliseconds / 1000.0)
	elapsed = 0.0
	_process(0.0)

func _process(delta: float) -> void :
	elapsed += delta
	fraction = lerpf(start, finish, minf(1.0, elapsed / seconds) if seconds > 0 else 1.0)
	(material_override as ShaderMaterial).set_shader_parameter("frac", fraction)
	if is_instance_valid(source): visible = source.is_visible_in_tree()

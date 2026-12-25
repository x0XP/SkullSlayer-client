extends Node3D




const Mods: = preload("res://mods.gd")
const LootBeam: = preload("res://loot_beam.gd")
const RING: = 1.1
const DIAMOND: = 2.6
const LIFT: = 0.45
const PATH_COLOUR: = Color8(0, 255, 0, 180)
const PATH_WIDTH: = 2.5
const PATH_SKIP: = 5.0
const PATH_STEP: = 2.0
const BEAM_SCALE: = Vector3(3.0, 1.6, 3.0)
const SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;\r\nuniform vec4 col : source_color = vec4(0.0, 1.0, 0.0, 1.0);\r\nuniform float diamond = 0.0;\r\nvoid vertex() {\r\n\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\r\n}\r\nvoid fragment() {\r\n\tvec2 p = UV * 2.0 - 1.0;\r\n\tfloat d = diamond > 0.5 ? abs(p.x) + abs(p.y) : length(p);\r\n\tif (d > 1.0) {\r\n\t\tdiscard;\r\n\t}\r\n\tALBEDO = col.rgb;\r\n\tALPHA = (d < 0.78 ? 0.12 : 0.95) * col.a;\r\n}\r\n"


















const CHART_COLOURS: = [Color8(0, 255, 0), Color8(255, 255, 0), Color8(255, 0, 0)]

const CHART_HINT: = ["Use: Spyglass", "Use: Current duck", "Sample the sealed crate", 
	"Wear a fishbowl helmet or Medallion of the Deep, then Dive", "Weather troll: Collect-data, then use the weather station", "Inspect"]
const HINT_WIDTH: = 230.0
const HINT_NEAR: = 24.0
const UiFont: = preload("res://ui_font.gd")
const CHART_KEYS: = ["sh_chart_new", "sh_chart_done", "sh_chart_locked"]
const WRECK_COLOURS: = [Color8(0, 255, 0), Color8(90, 90, 90), Color(1.0, 0.0, 0.0, 0.32)]
const WRECK_KEYS: = ["sh_wreck_active", "sh_wreck_sunken", "sh_wreck_high"]

var main: Node
var _shader: Shader
var _mats: = {}
var _msg: = {}
var _sig: = ""
var _nodes: Array = []
var _hints: Array = []
var _layer: CanvasLayer
var _path: PackedVector2Array = []
var _path_line: Control
var _beams: = {}



func _init(m: Node = null) -> void :
	main = m
	_shader = Shader.new()
	_shader.code = SHADER
	_layer = CanvasLayer.new()
	_layer.layer = 0
	add_child(_layer)



func on_sh(msg: Dictionary) -> void :
	_msg = msg
	_sig = ""


func clear() -> void :
	_msg = {}
	_sig = ""
	_path = []
	for key in _beams.keys():
		_set_beams(key, [])




func on_marks(msg: Dictionary) -> void :
	_set_beams(str(msg.get("key", "")), msg.get("list", []))





func on_path(msg: Dictionary) -> void :
	if _path_line == null:
		_path_line = Control.new()
		_path_line.set_anchors_preset(Control.PRESET_FULL_RECT)
		_path_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_path_line.draw.connect(_draw_path)
		_layer.add_child(_path_line)
	_path = PackedVector2Array()
	for p in msg.get("pts", []):
		_path.append(Vector2(float(p[0]), float(p[1])))




func _draw_path() -> void :
	var cam: = get_viewport().get_camera_3d()
	if _path.size() < 2 or main == null or main.player == null or cam == null:
		return
	var me: = Vector2(main.player.global_position.x, - main.player.global_position.z)
	var best: = 0
	var best_d: = INF
	var from: = _path[0]
	for i in _path.size() - 1:
		var q: = Geometry2D.get_closest_point_to_segment(me, _path[i], _path[i + 1])
		var d: = q.distance_to(me)
		if d < best_d:
			best_d = d
			best = i
			from = q
	var pts: = PackedVector2Array([from])
	pts.append_array(_path.slice(best + 1))
	var h: = float(_msg.get("h", main.player.global_position.y - 0.5)) + 0.15
	var width: = PATH_WIDTH * maxf(1.0, get_viewport().get_visible_rect().size.y / 1080.0)
	var run: = PackedVector2Array()
	var walked: = 0.0
	for i in pts.size() - 1:
		var a: = pts[i]
		var b: = pts[i + 1]
		var length: = a.distance_to(b)
		var n: = maxi(1, ceili(length / PATH_STEP))
		for k in n + 1:
			if k == 0 and i > 0:
				continue
			var t: = float(k) / n
			var at: = a.lerp(b, t)
			if walked + length * t < PATH_SKIP:
				continue
			var world: = Vector3(at.x, h, - at.y)
			if cam.is_position_behind(world):
				if run.size() > 1:
					_path_line.draw_polyline(run, PATH_COLOUR, width, true)
				run = PackedVector2Array()
				continue
			run.append(cam.unproject_position(world))
		walked += length
	if run.size() > 1:
		_path_line.draw_polyline(run, PATH_COLOUR, width, true)


func _set_beams(key: String, list: Array) -> void :
	for n in _beams.get(key, []):
		(n as Node).queue_free()
	_beams[key] = []
	var height_at: = func(e: float, n: float) -> float:
		return float(main.player.height_at(e, n)) if main != null and main.player != null and main.player.has_method("height_at") else 0.0
	for r in list:
		var east: = float(r[0]) + 0.5
		var north: = float(r[1]) + 0.5
		var beam: = LootBeam.build(LootBeam.MARK, east, north, height_at)
		beam.position = Vector3(east, float(height_at.call(east, north)), - north)
		beam.scale = BEAM_SCALE
		add_child(beam)
		_beams[key].append(beam)


func _settings_sig() -> String:
	var out: = ""
	for k in ["sh_charting", "sh_chart_text", "sh_wrecks", "mod_sailing_helper"] + CHART_KEYS + WRECK_KEYS:
		out += "1" if Mods.on(main.side, k) else "0"
	return out


func _process(_delta: float) -> void :
	_show_hints()
	if _path_line != null:
		_path_line.queue_redraw()
	var sig: = _settings_sig()
	if sig == _sig:
		return
	_sig = sig
	for n in _nodes:
		(n as Node).queue_free()
	_nodes.clear()
	_hints.clear()
	if _msg.is_empty() or not Mods.on(main.side, "mod_sailing_helper"):
		return
	var h: = float(_msg.get("h", 0.0)) + LIFT
	if Mods.on(main.side, "sh_charting"):
		for r in _msg.get("c", []):
			var state: = clampi(int(r[2]), 0, 2)
			if Mods.on(main.side, CHART_KEYS[state]):
				_mark(float(r[0]) + 0.5, float(r[1]) + 0.5, h, 0, state, RING, false)
				if state != 1 and Mods.on(main.side, "sh_chart_text") and r.size() > 3:
					_hint(float(r[0]) + 0.5, float(r[1]) + 0.5, h, String(CHART_HINT[clampi(int(r[3]), 0, CHART_HINT.size() - 1)]))
	if Mods.on(main.side, "sh_wrecks"):
		for r in _msg.get("w", []):
			var state: = clampi(int(r[2]), 0, 2)
			if Mods.on(main.side, WRECK_KEYS[state]):
				_mark(float(r[0]), float(r[1]), h, 1, state, DIAMOND, true)


func _mark(east: float, north: float, height: float, kind: int, state: int, size: float, diamond: bool) -> void :
	var key: = "%d:%d" % [kind, state]
	var mat: ShaderMaterial = _mats.get(key)
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("col", (CHART_COLOURS if kind == 0 else WRECK_COLOURS)[state])
		mat.set_shader_parameter("diamond", 1.0 if diamond else 0.0)
		_mats[key] = mat
	var quad: = QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = mat
	var mi: = MeshInstance3D.new()
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(east, height, - north)
	add_child(mi)
	_nodes.append(mi)




func _hint(east: float, north: float, height: float, text: String) -> void :
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFont.get_font("p12"))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	var plate: = StyleBoxFlat.new()
	plate.bg_color = Color(0.0, 0.0, 0.0, 0.62)
	plate.set_content_margin_all(4)
	l.add_theme_stylebox_override("normal", plate)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var w: = UiFont.get_font("p12").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 8.0
	l.custom_minimum_size.x = minf(w, HINT_WIDTH)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	_layer.add_child(l)
	_nodes.append(l)
	_hints.append([l, east, north, height])



func _show_hints() -> void :
	if _hints.is_empty() or main.player == null:
		return
	var cam: = get_viewport().get_camera_3d()
	var me: Vector3 = main.player.global_position
	for h in _hints:
		var l: = h[0] as Label
		var at: = Vector3(float(h[1]), float(h[3]) + 0.6, - float(h[2]))
		var show: = Vector2(float(h[1]) - me.x, float(h[2]) + me.z).length() <= HINT_NEAR and cam != null and not cam.is_position_behind(at)
		l.visible = show
		if show:
			l.reset_size()
			l.position = (cam.unproject_position(at) - Vector2(l.size.x / 2.0, l.size.y + 4.0)).round()

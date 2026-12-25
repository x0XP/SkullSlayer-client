extends Node3D




const Mods: = preload("res://mods.gd")
const MOD: = "mod_resource_timers"
const SHOW_RANGE: = 26.0
const LIFT: = 1.15
const SIZE: = 0.32
const PIE: = "\r\nshader_type spatial;\r\nrender_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;\r\nuniform vec4 col : source_color = vec4(0.0, 1.0, 0.0, 1.0);\r\nuniform float frac = 1.0;\r\nvoid vertex() {\r\n\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\r\n}\r\nvoid fragment() {\r\n\tvec2 p = UV * 2.0 - 1.0;\r\n\tfloat r = length(p);\r\n\tif (r > 1.0) {\r\n\t\tdiscard;\r\n\t}\r\n\tfloat a = atan(p.x, -p.y);\r\n\tfloat turn = (a < 0.0 ? a + TAU : a) / TAU;\r\n\tvec3 c = col.rgb;\r\n\tfloat alpha = 0.95;\r\n\tif (turn > frac) {\r\n\t\tc = vec3(0.12);\r\n\t\talpha = 0.6;\r\n\t}\r\n\tif (r > 0.86) {\r\n\t\tc = vec3(0.0);\r\n\t\talpha = 0.9;\r\n\t}\r\n\tALBEDO = c;\r\n\tALPHA = alpha;\r\n}\r\n"






























var main: Node
var _timers: = {}
var _shader: Shader


func _init(m: Node = null) -> void :
	main = m
	_shader = Shader.new()
	_shader.code = PIE



func on_rt(msg: Dictionary) -> void :
	var now: = Time.get_ticks_msec() / 1000.0
	for e in msg.get("list", []):
		var key: = str(e[0])
		var total: = maxf(0.1, float(e[2]) / 1000.0)
		var t: Dictionary = _timers.get(key, {})
		if t.is_empty():
			t = _build(key)
			_timers[key] = t
		t["end"] = now + float(e[1]) / 1000.0
		t["total"] = total


func clear() -> void :
	for k in _timers:
		(_timers[k]["node"] as Node3D).queue_free()
	_timers.clear()


func _build(key: String) -> Dictionary:
	var node: = Node3D.new()
	var quad: = QuadMesh.new()
	quad.size = Vector2(SIZE, SIZE)
	var mat: = ShaderMaterial.new()
	mat.shader = _shader
	quad.material = mat
	var pie: = MeshInstance3D.new()
	pie.mesh = quad
	pie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(pie)
	var text: = Label3D.new()
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.no_depth_test = true
	text.fixed_size = false
	text.pixel_size = 0.0028
	text.font_size = 40
	text.outline_size = 10
	text.modulate = Color(1, 1, 1)
	text.outline_modulate = Color(0, 0, 0, 0.95)
	text.position = Vector3(0, - SIZE * 0.5 - 0.12, 0)
	node.add_child(text)
	add_child(node)
	return {"end": 0.0, "total": 1.0, "node": node, "pie": mat, "text": text}


func _process(_delta: float) -> void :
	if _timers.is_empty():
		return
	var on: bool = Mods.on(main.side, MOD)
	var now: = Time.get_ticks_msec() / 1000.0
	var me: Vector2 = main.player.pos
	var done: = []
	for key in _timers:
		var t: Dictionary = _timers[key]
		var left: float = float(t["end"]) - now
		var node: Node3D = t["node"]
		if left <= 0.0:
			done.append(key)
			continue
		var p: = _anchor(key)
		var level: = int(String(key).get_slice(",", 2))
		var near: bool = on and level == int(main.player.level) and Vector2(p.x, - p.y).distance_to(me) <= SHOW_RANGE
		node.visible = near
		if not near:
			continue
		node.position = Vector3(p.x, main.player.height_at(p.x, p.y, level) + LIFT, - p.y)
		var frac: = clampf(left / float(t["total"]), 0.0, 1.0)
		(t["pie"] as ShaderMaterial).set_shader_parameter("frac", frac)
		(t["pie"] as ShaderMaterial).set_shader_parameter("col", _colour(frac))
		(t["text"] as Label3D).text = _clock(left)
	for key in done:
		(_timers[key]["node"] as Node3D).queue_free()
		_timers.erase(key)



func _anchor(key: String) -> Vector2:
	var r = main.resources.get(key)
	if r != null:
		return r["pos"]
	var p: = key.split(",")
	return Vector2(float(p[0]) + 0.5, float(p[1]) + 0.5)



func _colour(frac: float) -> Color:
	if frac < 0.15:
		return Color8(0, 255, 0)
	if frac < 0.4:
		return Color8(230, 230, 0)
	if frac < 0.8:
		return Color8(230, 160, 0)
	return Color8(220, 0, 0)


func _clock(seconds: float) -> String:
	var s: = int(ceil(seconds))
	return "%d:%02d" % [floori(s / 60.0), s % 60]

extends Node3D




const Highlights: = preload("res://highlights.gd")
const NameTag: = preload("res://name_tag.gd")
const MOD: = "mod_quest_helper"
const CYAN: = Color(0.0, 1.0, 1.0)
const NPC_GLOW: = Color(0.0, 0.28, 0.32)
const FAR: = 64.0
const ARROW_Y: = 2.4
const MAX_TRIES: = 3
const LOC_ARROW_Y: = 3.2

var side: Control
var npcs: Node3D
var player: Node3D
var main: Node3D
var msg: = {}
var _arrow: Node3D
var _label: Sprite3D
var _label_text: = ""
var _squares: Array = []
var _hl: Array = []
var _lit: Array = []
var _built: = {}
var _t: = 0.0
var _clock: = 0.0
var _square_mesh: ArrayMesh
static var _mat: ShaderMaterial


func _ready() -> void :
	_arrow = make_arrow()
	add_child(_arrow)
	_label = NameTag.make()
	add_child(_label)
	_square_mesh = _make_square()
	_hide_all()


func on_guide(m: Dictionary) -> void :
	_clear_targets()
	msg = {} if m.has("off") else m
	for key in ["npcs", "locs"]:
		if msg.has(key) and msg[key] == null:
			msg[key] = []
	_t = 0.0


func enabled() -> bool:
	return not msg.is_empty() and preload("res://mods.gd").on(side, MOD)



func target() -> Array:
	if not enabled() or player == null:
		return []
	var p: Vector3 = player.global_position
	var at: = Vector2(p.x, - p.z)
	var n = _nearest_npc()
	if n != null:
		var w: Vector3 = (n["node"] as Node3D).global_position
		return [w.x, - w.z, int(player.get("level"))]
	var best: = []
	var best_d: = INF
	for l in msg.get("locs", []):
		var d: = at.distance_to(Vector2(float(l[1]) + 0.5, float(l[2]) + 0.5))
		if d < best_d:
			best_d = d
			best = [float(l[1]) + 0.5, float(l[2]) + 0.5, int(l[3])]
	if not best.is_empty():
		return best
	var t: Array = msg.get("tile", [])
	return [] if t.is_empty() else [float(t[0]) + 0.5, float(t[1]) + 0.5, int(t[2])]



func minimap_target() -> Variant:
	var t: = target()
	return null if t.is_empty() else Vector3(t[0], 0.0, - float(t[1]))



func map_pin() -> Variant:
	var t: = target()
	return null if t.is_empty() else Vector2(t[0], t[1])


func _nearest_npc() -> Variant:
	if npcs == null or (msg.get("npcs", []) as Array).is_empty():
		return null
	var best = null
	var best_d: = INF
	var p: Vector3 = player.global_position
	for key in npcs.npcs:
		var n: Dictionary = npcs.npcs[key]
		if not (msg["npcs"] as Array).has(float(n["id"])) and not (msg["npcs"] as Array).has(int(n["id"])):
			continue
		if npcs.off_floor(n):
			continue
		var d: = p.distance_squared_to((n["node"] as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func _process(delta: float) -> void :
	_clock += delta
	if not enabled() or player == null:
		_hide_all()
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_refresh()
	var t: = target()
	var level: = int(player.get("level"))
	if t.is_empty() or int(t[2]) != level or Vector2(t[0], t[1]).distance_to(Vector2(player.global_position.x, - player.global_position.z)) > FAR:
		_arrow.visible = false
		_label.visible = false
		return
	var n = _nearest_npc()
	var base: Vector3 = (n["node"] as Node3D).global_position if n != null else npcs._ground(float(t[0]), float(t[1]), level)
	var above: = ARROW_Y if n != null else LOC_ARROW_Y
	_arrow.visible = true
	_arrow.global_position = base + Vector3(0, above + sin(_clock * 3.5) * 0.14, 0)
	_arrow.rotation.y = _clock * 1.5
	var nm: = String(msg.get("name", ""))
	_label.visible = nm != ""
	if nm != _label_text:
		_label_text = nm
		NameTag.draw_runs(_label, [[nm, CYAN]])
	_label.global_position = base + Vector3(0, above + 0.75, 0)



func _refresh() -> void :
	var level: = int(player.get("level"))
	var here: = Vector2(player.global_position.x, - player.global_position.z)
	var tiles: = []
	for l in msg.get("locs", []):
		tiles.append([int(l[1]), int(l[2]), int(l[3])])
	var t: Array = msg.get("tile", [])
	if tiles.is_empty() and not t.is_empty() and _nearest_npc() == null:
		tiles.append([int(t[0]), int(t[1]), int(t[2])])
	var n = _nearest_npc()
	if n != null:
		var w: Vector3 = (n["node"] as Node3D).global_position
		tiles.append([floori(w.x), floori( - w.z), level])
	for i in tiles.size():
		if i >= _squares.size():
			var m: = MeshInstance3D.new()
			m.mesh = _square_mesh
			m.material_override = _unshaded(CYAN)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_squares.append(m)
		var q: MeshInstance3D = _squares[i]
		var c: Array = tiles[i]
		q.visible = int(c[2]) == level and here.distance_to(Vector2(c[0], c[1])) <= FAR
		if q.visible:
			q.global_position = npcs._ground(float(c[0]) + 0.5, float(c[1]) + 0.5, level) + Vector3(0, 0.06, 0)
	for i in range(tiles.size(), _squares.size()):
		(_squares[i] as MeshInstance3D).visible = false
	_light_npcs()
	_build_rims(here)
	for h in _hl:
		(h as MeshInstance3D).visible = int(h.get_meta("level")) == level


func _light_npcs() -> void :
	var now: = []
	for key in npcs.npcs:
		var e: Dictionary = npcs.npcs[key]
		if (msg.get("npcs", []) as Array).has(float(e["id"])) or (msg.get("npcs", []) as Array).has(int(e["id"])):
			Highlights.of(main, npcs).light("quest_helper", key, {"glow": NPC_GLOW})
			now.append(key)
	for k in _lit:
		if not now.has(k):
			Highlights.of(main, npcs).clear("quest_helper", k)
	_lit = now


func _build_rims(here: Vector2) -> void :
	if main.world_pack == null:
		return
	for l in msg.get("locs", []):
		var key: = "%d,%d,%d" % [int(l[0]), int(l[1]), int(l[2])]
		if int(_built.get(key, 0)) >= MAX_TRIES or here.distance_to(Vector2(l[1], l[2])) > FAR:
			continue
		var x: = int(l[1])
		var z: = int(l[2])
		var mesh: ArrayMesh = main.world_pack.highlight_mesh(x, z, int(l[3]), 1, 1, int(l[0]))
		if mesh == null:
			_built[key] = int(_built.get(key, 0)) + 1
			continue
		_built[key] = MAX_TRIES
		var m: = MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = _rim_material()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(floori(x / 64.0) * 64, 0, - floori(z / 64.0) * 64)
		m.set_meta("level", int(l[3]))
		add_child(m)
		_hl.append(m)


func _clear_targets() -> void :
	for h in _hl:
		(h as Node).queue_free()
	_hl.clear()
	_built.clear()
	for k in _lit:
		Highlights.of(main, npcs).clear("quest_helper", k)
	_lit.clear()
	for q in _squares:
		(q as MeshInstance3D).visible = false


func _hide_all() -> void :
	_arrow.visible = false
	_label.visible = false
	if not _hl.is_empty() or not _lit.is_empty() or _squares.any( func(q): return q.visible):
		_clear_targets()




static func _unshaded(c: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m



static func make_arrow() -> Node3D:
	var holder: = Node3D.new()
	var yellow: = _unshaded(Color(1.0, 0.9, 0.0))
	yellow.no_depth_test = true
	yellow.render_priority = 1
	var edge: = _unshaded(Color(0, 0, 0))
	edge.no_depth_test = true
	for part in [[Vector3(0.4, 0.34, 0.4), Vector3(0.28, 0.4, 0.28), edge], [Vector3(0.32, 0.26, 0.32), Vector3(0.18, 0.34, 0.18), yellow]]:
		var head: = MeshInstance3D.new()
		var prism: = PrismMesh.new()
		prism.size = part[0]
		head.mesh = prism
		head.material_override = part[2]
		head.rotation_degrees.x = 180.0
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(head)
		var shaft: = MeshInstance3D.new()
		var box: = BoxMesh.new()
		box.size = part[1]
		shaft.mesh = box
		shaft.material_override = part[2]
		shaft.position.y = 0.3
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(shaft)
	return holder



static func _make_square() -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a: = 0.5
	var b: = 0.44
	for r in [[ - a, - a, a, - b], [ - a, b, a, a], [ - a, - b, - b, b], [b, - b, a, b]]:
		var v: = [Vector3(r[0], 0, r[1]), Vector3(r[2], 0, r[1]), Vector3(r[2], 0, r[3]), Vector3(r[0], 0, r[3])]
		for i in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(v[i])
	return st.commit()



static func _rim_material() -> ShaderMaterial:
	if _mat != null:
		return _mat
	var lift: = Shader.new()
	lift.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;\n"\
	+ "void vertex() { VERTEX += NORMAL * 0.004; }\n"\
	+ "void fragment() { float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); ALBEDO = vec3(0.0, 1.0, 1.0) * (0.06 + 0.4 * rim); }\n"
	var edge: = Shader.new()
	edge.code = "shader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;\n"\
	+ "void vertex() { VERTEX += NORMAL * 0.03; }\n"\
	+ "void fragment() { ALBEDO = vec3(0.0, 1.0, 1.0); ALPHA = 0.75; }\n"
	_mat = ShaderMaterial.new()
	_mat.shader = lift
	var e: = ShaderMaterial.new()
	e.shader = edge
	_mat.next_pass = e
	return _mat

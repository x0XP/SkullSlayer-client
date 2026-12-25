extends Node

















const NameTag: = preload("res://name_tag.gd")
const PRIORITY: = {"quest_helper": 100, "clue_helper": 90, "better_npc_highlight": 80, "slayer": 70, "implings": 60, 
	"house_thieving": 50, "runecraft": 50}
const MARKS: = ["tile", "true_tile", "sw_tile", "sw_true_tile"]
const PASS: = 0.1
const MAX_LIT: = 96
const PX: = 0.02
const NO_LINE: = Color(0, 0, 0, 0)
const OFF: = Color.BLACK

var npcs
var _styles: = {}
var _won: = {}
var _drawn: = {}
var _corpses: Array = []
var _t: = 0.0
static var _shader: Shader



static func of(main: Node, npcs_node: Node = null) -> Node:
	if main == null:
		return null
	if main.has_meta("highlights"):
		var hl = main.get_meta("highlights")
		if is_instance_valid(hl):
			if hl.npcs == null and npcs_node != null:
				hl.bind(npcs_node)
			return hl
	var made: Node = load("res://highlights.gd").new()
	made.name = "Highlights"
	main.set_meta("highlights", made)
	main.add_child(made)
	var n = npcs_node if npcs_node != null else main.get("npcs")
	if n != null:
		made.bind(n)
	return made


func bind(npcs_node: Node) -> void :
	npcs = npcs_node
	for pair in [["npc_died", _on_died], ["npc_removed", _on_gone], ["npc_changed", _on_changed], ["npc_added", _on_changed]]:
		if npcs.has_signal(pair[0]) and not npcs.is_connected(pair[0], pair[1]):
			npcs.connect(pair[0], pair[1])


func light(source: String, key, style: Dictionary) -> void :
	var by: Dictionary = _styles.get(key, {})
	if by.get(source) == style:
		_check_body(key)
		return
	by[source] = style
	_styles[key] = by
	_apply(key)


func clear(source: String, key) -> void :
	var by = _styles.get(key)
	if by == null or not (by as Dictionary).has(source):
		return
	by.erase(source)
	if by.is_empty():
		_styles.erase(key)
	_apply(key)


func clear_source(source: String) -> void :
	for key in _styles.keys():
		clear(source, key)



func has(source: String, key) -> bool:
	return _styles.has(key) and (_styles[key] as Dictionary).has(source)



func keys_of(source: String) -> Array:
	return _styles.keys().filter( func(k): return (_styles[k] as Dictionary).has(source))



func style_of(key) -> Dictionary:
	return _won.get(key, {})



func dot_colour(e: Dictionary) -> Variant:
	return e.get("hl_dot")



func dot_name(e: Dictionary) -> String:
	return str(e.get("hl_name", ""))




func _merge(by: Dictionary) -> Dictionary:
	var sources: Array = by.keys()
	sources.sort_custom( func(a, b):
		var pa: = int(PRIORITY.get(a, 0))
		var pb: = int(PRIORITY.get(b, 0))
		return pa > pb if pa != pb else str(a) < str(b))
	var out: = {}
	for s in sources:
		for prop in by[s]:
			if not out.has(prop):
				out[prop] = by[s][prop]
	return out


func _entry(key) -> Variant:
	if npcs == null:
		return null
	return npcs.npcs.get(key)


func _apply(key) -> void :
	var want: Dictionary = _merge(_styles.get(key, {}))
	if want.is_empty():
		_won.erase(key)
	else:
		_won[key] = want
	var e = _entry(key)
	var d: Dictionary = _drawn.get(key, {"visual": null, "marks": {}, "name": null, "name_text": ""})

	var v = e.get("visual") if e != null else d["visual"]
	var glow: Color = want.get("glow", OFF)
	if is_instance_valid(d["visual"]) and d["visual"] != v and d["visual"].has_method("guide_glow"):
		d["visual"].guide_glow(OFF)
		_outline(d["visual"], NO_LINE)
	if is_instance_valid(v) and v.has_method("guide_glow"):
		v.guide_glow(glow)
		_outline(v, want.get("outline", NO_LINE))
		d["visual"] = v if want.has("glow") or want.has("outline") else null
	else:
		d["visual"] = null
	if e != null:
		d["holder"] = e.get("node")

		if want.has("minimap"):
			e["hl_dot"] = want["minimap"]
		else:
			e.erase("hl_dot")
		if str(want.get("minimap_name", "")) != "":
			e["hl_name"] = want["minimap_name"]
		else:
			e.erase("hl_name")
	_marks(key, e, want, d)
	_name(key, e, want, d)
	if d["visual"] == null and (d["marks"] as Dictionary).is_empty() and d["name"] == null:
		_drawn.erase(key)
	else:
		_drawn[key] = d


func _outline(v, colour: Color) -> void :
	if v.has_method("guide_outline"):
		v.guide_outline(colour)


func _marks(key, e, want: Dictionary, d: Dictionary) -> void :
	var marks: Dictionary = d["marks"]
	for kind in MARKS:
		var m: MeshInstance3D = marks.get(kind)
		var spec = want.get(kind)
		if spec == null or e == null or not is_instance_valid(e.get("node")) or (m == null and _drawn.size() >= MAX_LIT and not _drawn.has(key)):
			if m != null:
				if is_instance_valid(m):
					m.queue_free()
				marks.erase(kind)
			continue
		var size: = _size(e)
		var tiles: = 1 if kind.begins_with("sw") else size
		if m == null or not is_instance_valid(m):
			m = MeshInstance3D.new()
			var plane: = PlaneMesh.new()
			m.mesh = plane
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.material_override = ShaderMaterial.new()
			(m.material_override as ShaderMaterial).shader = _tile_shader()
			if kind.ends_with("true_tile"):
				add_child(m)
			else:
				(e["node"] as Node3D).add_child(m)
			marks[kind] = m
		(m.mesh as PlaneMesh).size = Vector2(tiles, tiles)
		var mat: = m.material_override as ShaderMaterial
		mat.set_shader_parameter("line", spec.get("line", Color.CYAN))
		mat.set_shader_parameter("fill", spec.get("fill", Color(0, 1, 1, 20.0 / 255.0)))
		mat.set_shader_parameter("width", float(spec.get("width", 2.0)) * PX)
		mat.set_shader_parameter("tiles", float(tiles))
		_place(kind, m, e, size)



func _place(kind: String, m: MeshInstance3D, e: Dictionary, size: int) -> void :
	var half: = (size - 1) * 0.5
	match kind:
		"tile":
			m.position = Vector3(0, 0.05, 0)
		"sw_tile":
			m.position = Vector3( - half, 0.05, half)
		_:
			var to: Vector3 = e.get("to", (e["node"] as Node3D).position)
			var sw: = Vector2(floorf(to.x - half), floorf( - to.z - half))
			var c: = sw + (Vector2(0.5, 0.5) if kind == "sw_true_tile" else Vector2(size * 0.5, size * 0.5))
			m.position = Vector3(c.x, to.y + 0.05, - c.y)


func _size(e: Dictionary) -> int:
	if npcs != null and npcs.has_method("footprint"):
		return maxi(1, int(npcs.footprint(int(e.get("id", 0)))))
	return 1


func _name(key, e, want: Dictionary, d: Dictionary) -> void :
	var text: = str(want.get("name", ""))
	var spr = d["name"]
	if text == "" or e == null or not is_instance_valid(e.get("node")) or (spr == null and _drawn.size() >= MAX_LIT and not _drawn.has(key)):
		if spr != null and is_instance_valid(spr):
			spr.queue_free()
		d["name"] = null
		d["name_text"] = ""
		return
	if spr == null or not is_instance_valid(spr):
		spr = NameTag.make()
		(e["node"] as Node3D).add_child(spr)
		d["name"] = spr
		d["name_text"] = ""
	var col: Color = want.get("name_colour", Color.WHITE)
	var stamp: = "%s|%s" % [text, col.to_html()]
	if stamp != d["name_text"]:
		d["name_text"] = stamp
		NameTag.draw_runs(spr, [[text, col]])
	spr.position = Vector3(0, (npcs._npc_bar_y(e) if npcs.has_method("_npc_bar_y") else 1.75) + 0.45, 0)



func _check_body(key) -> void :
	var d = _drawn.get(key)
	var e = _entry(key)
	if e == null or not _won.has(key) or not ((_won[key] as Dictionary).has("glow") or (_won[key] as Dictionary).has("outline")):
		return
	if d == null or d["visual"] != e.get("visual"):
		_apply(key)
	elif (_won[key] as Dictionary).has("outline") and is_instance_valid(d["visual"]):
		_outline(d["visual"], _won[key]["outline"])


func _on_changed(key, _id = 0) -> void :
	if _styles.has(key):
		_apply(key)



func _on_died(key, _id = 0) -> void :
	if not bool(_won.get(key, {}).get("dead", false)) or not _drawn.has(key):
		_on_gone(key)
		return
	_corpses.append(_drawn[key])
	_drawn.erase(key)
	_styles.erase(key)
	_won.erase(key)



func _on_gone(key, _id = 0) -> void :
	_styles.erase(key)
	_won.erase(key)
	var d = _drawn.get(key)
	_drawn.erase(key)
	if d == null:
		return
	if is_instance_valid(d["visual"]) and d["visual"].has_method("guide_glow"):
		d["visual"].guide_glow(OFF)
		_outline(d["visual"], NO_LINE)
	for m in (d["marks"] as Dictionary).values():
		if is_instance_valid(m):
			m.queue_free()
	if d["name"] != null and is_instance_valid(d["name"]):
		d["name"].queue_free()




func _process(delta: float) -> void :
	_t += delta
	if _t < PASS or npcs == null:
		return
	_t = 0.0
	for key in _styles.keys():
		if not npcs.npcs.has(key):
			_on_gone(key)
	for i in range(_corpses.size() - 1, -1, -1):
		var c: Dictionary = _corpses[i]
		var body = c.get("holder")
		if not is_instance_valid(body) or body.is_queued_for_deletion():
			_corpses.remove_at(i)
			for m in (c["marks"] as Dictionary).values():
				if is_instance_valid(m):
					m.queue_free()
	for key in _drawn.keys():
		var e = _entry(key)
		if e == null:
			continue
		_check_body(key)
		var d = _drawn.get(key)
		if d == null:
			continue
		for kind in ["true_tile", "sw_true_tile"]:
			var m = d["marks"].get(kind)
			if m != null and is_instance_valid(m):
				_place(kind, m, e, _size(e))


static func _tile_shader() -> Shader:
	if _shader != null:
		return _shader
	_shader = Shader.new()
	_shader.code = """shader_type spatial;
""" + "render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;\n"\
	+ "uniform vec4 line : source_color = vec4(0.0, 1.0, 1.0, 1.0);\nuniform vec4 fill : source_color = vec4(0.0, 1.0, 1.0, 0.08);\n"\
	+ "uniform float width = 0.04;\nuniform float tiles = 1.0;\n"\
	+ "void fragment() { vec2 d = min(UV, 1.0 - UV) * tiles; vec4 c = min(d.x, d.y) <= width ? line : fill; ALBEDO = c.rgb; ALPHA = c.a; }\n"
	return _shader

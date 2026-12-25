extends Node




















const Mods: = preload("res://mods.gd")
const Highlights: = preload("res://highlights.gd")
const NameTag: = preload("res://name_tag.gd")
const MOD: = "mod_better_npc_highlight"
const SOURCE: = "better_npc_highlight"

const STYLES: = [["tile", "tile", "Tile"], ["true", "true_tile", "True tile"], ["sw", "sw_tile", "SW tile"], ["swtrue", "sw_true_tile", "SW true tile"], 
	["hull", "glow", "Hull"], ["area", "area", "Area"], ["outline", "glow", "Outline"], ["click", "glow", "Clickbox"]]
const TAG_STYLES: = ["Tile", "True tile", "SW tile", "SW true tile", "Hull", "Area", "Outline", "Clickbox", "None"]
const FILL_ALPHA: = 20.0 / 255.0
const AREA_ALPHA: = 50.0 / 255.0
const VIEW_RANGE: = 15
const MAX_RESPAWN: = 500 * 0.6
const TICK: = 0.6
const DISTANCES: = [7, 11, 0]
const PASS: = 0.5
const MAX_MATCHED: = 200

var main
var _lists: = {}
var _matched: = {}
var _memo: = {}
var _dead: = {}
var _t: = 0.0
var _rx_cache: = {}


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)


func _on() -> bool:
	return main != null and Mods.on(main.side, MOD)


func _hl():
	return Highlights.of(main)





static func parse_list(text: String) -> Array:
	var out: Array = []
	var cur: = ""
	var esc: = false
	for ch in text:
		if esc:
			cur += ch
			esc = false
		elif ch == "\\":
			esc = true
		elif ch == ",":
			out.append(cur)
			cur = ""
		else:
			cur += ch
	if esc:
		cur += "\\"
	out.append(cur)
	return out.map( func(s): return String(s).strip_edges().to_lower()).filter( func(s): return s != "")



static func to_csv(list: Array) -> String:
	return ",".join(list.map( func(s): return String(s).replace("\\", "\\\\").replace(",", "\\,")))



func wildcard(pattern: String, text: String) -> bool:
	var rx: RegEx = _rx_cache.get(pattern)
	if rx == null:
		var parts: = pattern.split("*")
		var body: = ".*".join(Array(parts).map( func(p): return _quote(p)))
		rx = RegEx.create_from_string("(?i)^" + body + "$")
		_rx_cache[pattern] = rx
	return rx.search(text) != null


static func _quote(s: String) -> String:
	var out: = ""
	for ch in s:
		out += ("\\" + ch) if ".^$|?*+()[]{}\\/-".contains(ch) else ch
	return out


static func norm(name: String) -> String:
	return name.to_lower().replace("_", " ").replace(char(160), " ").strip_edges()


func _reload_lists() -> void :
	_lists.clear()
	for st in STYLES:
		for part in ["names", "ids"]:
			var k: = "bn_%s_%s" % [st[0], part]
			_lists[k] = parse_list(str(_val(k)))
	for k in ["bn_display", "bn_dead_names", "bn_dead_ids"]:
		_lists[k] = parse_list(str(_val(k)))



func _preset(p: String, base: Color) -> Color:
	if p.begins_with("#") and (p.length() == 7 or p.length() == 9) and p.substr(1).is_valid_hex_number():
		return Color.html(p.substr(3) if p.length() == 9 else p.substr(1))
	if p in ["1", "2", "3", "4", "5"]:
		return Color.from_string(str(_val("bn_preset_" + p)), base)
	return base



func _resolve(stem: String, id: int, name: String, base: Color) -> Variant:
	for entry in _lists.get("bn_%s_ids" % stem, []):
		var e: = String(entry)
		var preset: = ""
		var idstr: = e
		if e.contains(":"):
			idstr = e.get_slice(":", 0)
			preset = e.get_slice(":", 1)
		if idstr.is_valid_int() and int(idstr) == id:
			return _preset(preset, base)
	if name != "":
		for entry in _lists.get("bn_%s_names" % stem, []):
			var e: = String(entry)
			var preset: = ""
			if e.contains(":"):
				preset = e.get_slice(":", 1)
				e = e.get_slice(":", 0)
			if wildcard(e, name):
				return _preset(preset, base)
	return null


func _in_name_list(key: String, name: String) -> bool:
	for entry in _lists.get(key, []):
		if name != "" and wildcard(String(entry).get_slice(":", 0), name):
			return true
	return false


func _in_id_list(key: String, id: int) -> bool:
	for entry in _lists.get(key, []):
		var s: = String(entry).get_slice(":", 0)
		if s.is_valid_int() and int(s) == id:
			return true
	return false



func in_any_list(id: int, name: String) -> bool:
	for st in STYLES:
		if _in_name_list("bn_%s_names" % st[0], name) or _in_id_list("bn_%s_ids" % st[0], id):
			return true
	return false




func _name_of(e: Dictionary) -> String:
	return norm(str(main.npcs.names.get(int(e.get("id", -1)), ""))) if main.npcs != null and "names" in main.npcs else ""



func style_for(key, e: Dictionary) -> Dictionary:
	if not _on():
		return {}
	var id: = int(e.get("id", -1))
	var name: = _name_of(e)
	var pet: bool = main.npcs.has_method("is_pet") and main.npcs.is_pet(int(key))
	if pet and not bool(_val("bn_pets")):
		return {}
	var glob: = Color.from_string(str(_val("bn_global_col")), Color.CYAN)
	var hits: = {}
	for st in STYLES:
		var stem: String = st[0]
		if not bool(_val("bn_" + stem)):
			continue
		var base: = glob if bool(_val("bn_%s_global" % stem)) else Color.from_string(str(_val("bn_%s_col" % stem)), Color.CYAN)
		var c = _resolve(stem, id, name, base)
		if c != null:
			hits[stem] = c
	var task: bool = bool(_val("bn_slayer")) and main.get("slayer_plugin") != null and (main.slayer_plugin.npcs as Array).has(id)\
	and main.slayer_plugin.left > 0
	if task and ( not bool(_val("bn_slayer_dep")) or hits.is_empty()):
		var tc: = Color.from_string(str(_val("bn_task_col")), Color(224 / 255.0, 60 / 255.0, 49 / 255.0))
		hits = {}
		var ts: = int(_val("bn_task_style"))
		if ts >= 0 and ts < STYLES.size():
			hits[STYLES[ts][0]] = tc
		if hits.is_empty():
			hits["_task"] = tc
	if hits.is_empty():
		return {}
	var out: = {}
	var specific: Color = hits.values()[0]
	for st in STYLES:
		if not hits.has(st[0]):
			continue
		var c: Color = hits[st[0]]
		match st[1]:
			"glow":
				if not out.has("glow"):
					out["glow"] = c
			"area":
				if not out.has("tile"):
					out["tile"] = {"line": Color(c, 0.0), "fill": Color(c, AREA_ALPHA), "width": 0.0}
			_:
				out[st[1]] = {"line": c, "fill": Color(c, FILL_ALPHA), "width": float(_val("bn_%s_width" % st[0]))}
	for d in _lists.get("bn_display", []):
		if name != "" and wildcard(String(d), name):
			out["name"] = str(main.npcs.names.get(id, name))
			out["name_colour"] = specific
			break
	var mm: = int(_val("bn_minimap"))
	if mm > 0:
		out["minimap"] = specific
		if mm >= 2:
			out["minimap_name"] = str(main.npcs.names.get(id, name))
	out["dead"] = not bool(_val("bn_ignore_dead")) or _in_name_list("bn_dead_names", name) or _in_id_list("bn_dead_ids", id)
	return out


func _decide(key) -> void :
	if _lists.is_empty():
		_reload_lists()
	var e = main.npcs.npcs.get(key) if main != null and main.npcs != null else null
	var want: Dictionary = style_for(key, e) if e != null else {}
	if want.is_empty():
		_matched.erase(key)
		_hl().clear(SOURCE, key)
		return
	_matched[key] = want
	if _memo.has(key) == false and int(_val("bn_respawn")) > 0:
		_memo[key] = {"died": -1.0, "respawn": -1.0, "locs": [], "size": _size(e)}
	_show(key, e, want)


func _show(key, e: Dictionary, want: Dictionary) -> void :
	if _within(e):
		_hl().light(SOURCE, key, want)
	else:
		_hl().clear(SOURCE, key)



func refresh() -> void :
	if main == null or main.npcs == null:
		return
	_reload_lists()
	for key in main.npcs.npcs:
		_decide(key)
	for key in _matched.keys():
		if not main.npcs.npcs.has(key):
			_matched.erase(key)
	if not _on() or int(_val("bn_respawn")) == 0:
		for key in _dead.keys():
			_drop_dead(key)
		if not _on():
			_memo.clear()


func on_setting(key: String, _v = null) -> void :
	if key == MOD or key.begins_with("bn_"):
		refresh()


func on_task(_msg = null) -> void :
	if bool(_val("bn_slayer")):
		refresh()


func on_npc(key, _id = 0) -> void :
	_decide(key)
	_respawned(key)


func on_npc_changed(key, _id = 0) -> void :
	_decide(key)


func on_npc_died(key, _id = 0) -> void :
	_matched.erase(key)
	var m = _memo.get(key)
	if m == null or not _on() or int(_val("bn_respawn")) == 0:
		return
	var at = _tile_of_memo(key)
	if at == null or _player_tile().distance_to(at) >= VIEW_RANGE:
		return
	m["died"] = _now()
	if not (m["locs"] as Array).is_empty():
		_show_dead(key, m)


func clear() -> void :
	for key in _dead.keys():
		_drop_dead(key)
	for d in _memo.values():
		d["died"] = -1.0
	_matched.clear()
	if main != null:
		_hl().clear_source(SOURCE)




func _process(delta: float) -> void :
	_t += delta
	if not _dead.is_empty():
		_tick_dead()
	if _t < PASS or main == null or main.npcs == null:
		return
	_t = 0.0
	if int(_val("bn_distance")) < 2:
		var n: = 0
		for key in _matched.keys():
			var e = main.npcs.npcs.get(key)
			if e == null:
				_matched.erase(key)
				continue
			_show(key, e, _matched[key])
			n += 1
			if n >= MAX_MATCHED:
				break


func _within(e: Dictionary) -> bool:
	var limit: int = DISTANCES[clampi(int(_val("bn_distance")), 0, 2)]
	if limit == 0 or main.player == null:
		return true
	var sw: = _sw_tile(e)
	var size: = _size(e)
	var me: = _player_tile()
	var dx: = maxi(0, maxi(sw.x - int(me.x), int(me.x) - (sw.x + size - 1)))
	var dz: = maxi(0, maxi(sw.y - int(me.y), int(me.y) - (sw.y + size - 1)))
	return maxi(dx, dz) - 1 <= limit


func _player_tile() -> Vector2:
	if main.player == null:
		return Vector2(-9999, -9999)
	var p: Vector2 = main.player.pos
	return Vector2(floorf(p.x), floorf( - p.y))


func _size(e: Dictionary) -> int:
	return maxi(1, int(main.npcs.footprint(int(e.get("id", 0))))) if main.npcs.has_method("footprint") else 1


func _sw_tile(e: Dictionary) -> Vector2i:
	var to: Vector3 = e.get("to", (e["node"] as Node3D).position)
	var half: = (_size(e) - 1) * 0.5
	return Vector2i(floori(to.x - half), floori( - to.z - half))


func _tile_of_memo(key) -> Variant:
	var e = main.npcs.npcs.get(key)
	if e != null:
		return Vector2(_sw_tile(e))
	var m: Dictionary = _memo[key]
	return Vector2(m["last"]) if m.has("last") else null


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0



func _respawned(key) -> void :
	var m = _memo.get(key)
	var e = main.npcs.npcs.get(key)
	if m == null or e == null:
		return
	var here: = _sw_tile(e)
	m["last"] = here
	if _player_tile().distance_to(Vector2(here)) >= VIEW_RANGE:
		return
	if float(m["died"]) >= 0.0:
		var took: = _now() - float(m["died"])
		if (float(m["respawn"]) < 0.0 or took < float(m["respawn"])) and took <= MAX_RESPAWN:
			m["respawn"] = took
		m["died"] = -1.0
	var locs: Array = m["locs"]
	if not locs.has(here):
		locs.clear()
		locs.append(here)
	_drop_dead(key)



func _show_dead(key, m: Dictionary) -> void :
	if float(m["respawn"]) < 0.0:
		return
	_drop_dead(key)
	var at: Vector2i = (m["locs"] as Array)[0]
	var size: = int(m["size"])
	var mark: = MeshInstance3D.new()
	var plane: = PlaneMesh.new()
	plane.size = Vector2(size, size)
	mark.mesh = plane
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: = ShaderMaterial.new()
	mat.shader = Highlights._tile_shader()
	var line: = Color.from_string(str(_val("bn_respawn_line")), Color.CYAN)
	mat.set_shader_parameter("line", line)
	mat.set_shader_parameter("fill", Color(line, FILL_ALPHA))
	mat.set_shader_parameter("width", float(_val("bn_respawn_width")) * Highlights.PX)
	mat.set_shader_parameter("tiles", float(size))
	mark.material_override = mat
	var c: = Vector2(at) + Vector2(size * 0.5, size * 0.5)
	var ground: Vector3 = main.npcs._ground(c.x, c.y) if main.npcs.has_method("_ground") else Vector3(c.x, 0, - c.y)
	mark.position = ground + Vector3(0, 0.05, 0)
	add_child(mark)
	var text: = NameTag.make()
	text.position = ground + Vector3(0, 0.3, 0)
	add_child(text)
	_dead[key] = {"mark": mark, "text": text, "shown": "", "until": float(m["died"]) + float(m["respawn"])}
	_tick_dead()


func _tick_dead() -> void :
	var now: = _now()
	var secs: = int(_val("bn_respawn")) == 2
	var col: = Color.from_string(str(_val("bn_respawn_col")), Color.WHITE)
	for key in _dead.keys():
		var d: Dictionary = _dead[key]
		var left: = float(d["until"]) - now
		if left <= TICK:
			_drop_dead(key)
			continue
		var s: = ("%.1f" % maxf(0.0, left)) if secs else str(maxi(0, ceili(left / TICK)))
		if s != d["shown"]:
			d["shown"] = s
			NameTag.draw_runs(d["text"], [[s, col]])


func _drop_dead(key) -> void :
	var d = _dead.get(key)
	if d == null:
		return
	for n in [d["mark"], d["text"]]:
		if is_instance_valid(n):
			n.queue_free()
	_dead.erase(key)





func tagging() -> bool:
	return _on() and int(_val("bn_tag_style")) < STYLES.size() and not bool(_val("bn_hide_tag"))



func _input(event: InputEvent) -> void :
	if not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_RIGHT or not event.shift_pressed:
		return
	if not tagging() or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	var key = npc_at(event.position)
	if key == null:
		return
	toggle_tag(key)
	get_viewport().set_input_as_handled()



func npc_at(at: Vector2) -> Variant:
	var cam: = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or main.npcs == null:
		return null
	var best = null
	var best_d: = INF
	for key in main.npcs.npcs:
		var e: Dictionary = main.npcs.npcs[key]
		var node: Node3D = e["node"]
		if not node.is_visible_in_tree() or main.npcs.off_floor(e):
			continue
		var p: = node.global_position
		var w: = float(_size(e))
		var box: = AABB(p + Vector3( - w * 0.5, 0, - w * 0.5), Vector3(w, 1.5 + w * 0.5, w))
		var r: Rect2 = preload("res://aim_pick.gd")._screen_rect(cam, box)
		if r.size != Vector2.ZERO and r.has_point(at):
			var d: = cam.global_position.distance_to(p)
			if d < best_d:
				best_d = d
				best = key
	return best



func toggle_tag(key) -> void :
	var e = main.npcs.npcs.get(key)
	if e == null:
		return
	var name: = _name_of(e)
	if name == "":
		return
	_reload_lists()
	if in_any_list(int(e.get("id", -1)), name):
		for st in STYLES:
			var k: = "bn_%s_names" % st[0]
			var list: Array = _lists[k].filter( func(s): return not (String(s).begins_with(name + ":") or String(s) == name))
			if list.size() != (_lists[k] as Array).size():
				_put(k, to_csv(list))
		return
	var stem: String = STYLES[int(_val("bn_tag_style"))][0]
	var k2: = "bn_%s_names" % stem
	var l2: Array = (_lists[k2] as Array).duplicate()
	l2.append(name)
	_put(k2, to_csv(l2))



func _put(key: String, value: Variant) -> void :
	var s = main.side
	s.settings[key] = value
	if s.has_method("_refresh"):
		s._refresh(key)
	if s.has_method("_save_settings"):
		s._save_settings()
	if s.has_signal("setting_changed"):
		s.setting_changed.emit(key, value)
	else:
		refresh()

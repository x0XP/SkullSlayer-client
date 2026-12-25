extends PanelContainer












const Style: = preload("res://ui_style.gd")
const Mods: = preload("res://mods.gd")
const Highlights: = preload("res://highlights.gd")
const US: = preload("res://ui_scale.gd")
const MOD: = "mod_clue_scroll"
const WIDTH: = 245.0
const SPADE: = 952
const MASTER_CLUE: = 19835
const ORANGE: = Color(1.0, 0.784, 0.0)
const FILL: = Color(0, 1, 0, 20.0 / 255.0)
const NPC_GLOW: = Color(0.32, 0.2, 0.0)
const FAR: = 64.0

var main: Node
var arrow: Node3D
var help: = {}
var _emotes: = {}
var _column: VBoxContainer
var _tick: = 0.0
var _sig: = ""
var _clues: = {}
var _first_look: = true
var _was_on: = true
var _marks: Array = []
var _lit: Array = []
var _rims: = {}
var _rim_mat: ShaderMaterial


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimum_size_changed.connect(reset_size.call_deferred)
	var box: = StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.08, 0.06, 0.72)
	box.border_color = Color(0.32, 0.27, 0.18, 0.9)
	box.set_border_width_all(1)
	box.set_content_margin_all(6)
	add_theme_stylebox_override("panel", box)
	_column = VBoxContainer.new()
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", 2)
	add_child(_column)
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://emote_catalog.json"))
	if raw is Array:
		for e in raw:
			_emotes[int(e.get("slot", -1))] = str(e.get("name", ""))
	hide()


static func hud_scale() -> float:
	return US.overlay()


func box_size() -> Vector2:
	return Vector2(WIDTH, 140) * hud_scale()



static func home(vp: Vector2) -> Vector2:
	return preload("res://slayer_task_ui.gd").home(vp) + Vector2(0, 90.0 * hud_scale())


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)



func on_help(msg: Dictionary) -> void :
	if msg.has("off"):
		clear()
		return
	_highlight([], [])
	help = msg
	_build()


func clear() -> void :
	help = {}
	if arrow != null:
		arrow.on_hint({"off": 1})
	_highlight([], [])
	_mark_tabs()
	hide()



func targets() -> Array:
	if help.is_empty():
		return []
	var parts: Array = help.get("parts", [])
	if parts.is_empty():
		return [help]
	return parts.filter( func(p): return not _has(int(p.get("torn", -1)), false))



func map_pins() -> Array:
	if main == null or not Mods.on(main.side, MOD):
		return []
	var icon: Texture2D = main.items_ui.icon_for(MASTER_CLUE, 1) if main.items_ui != null else null
	var out: = []
	for t in targets():
		if int(t.get("x", 0)) > 0:
			out.append([Vector2(float(t["x"]) + 0.5, float(t["z"]) + 0.5), icon])
	return out


func _line(text: String, colour: Color) -> Label:
	var l: = Style.label(text, "caption", colour, hud_scale())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH * hud_scale() - 12
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(l)
	return l



func _has(id: int, worn: bool) -> bool:
	if main == null or main.items_ui == null or id <= 0:
		return false
	for row in main.items_ui.inv_items:
		if int(row[0]) == id:
			return true
	return worn and _worn(id)


func _worn(id: int) -> bool:
	for row in main.items_ui.worn_items:
		if row is Array and not row.is_empty() and int(row[0]) == id:
			return true
	return false


func _build() -> void :
	for c in _column.get_children():
		_column.remove_child(c)
		c.queue_free()
	if help.is_empty():
		hide()
		return
	_sig = _items_sig()
	_line("Clue scroll", Color("ff981f"))
	var shown: = targets()
	if help.has("parts"):
		for t in shown:
			_line(Style.untag(str(t.get("text", "")).replace("<br>", " ")), Color8(255, 235, 200))
			_notes(t)
		if shown.is_empty():
			_line("Combine the torn clue scroll parts.", Color8(255, 235, 200))
	else:
		_line(Style.untag(str(help.get("text", "")).replace("<br>", " ")), Color8(255, 235, 200))
	if str(help.get("answer", "")) != "":
		_line("Answer: %s" % str(help["answer"]), Color(1, 1, 0))
	var emotes: Array = help.get("emotes", [])
	if not emotes.is_empty():
		_line("Emote: " + ", then ".join(emotes.map( func(e): return _emotes.get(int(e), "?"))), Color(1, 1, 0))
	var wear: Array = help.get("wear", [])
	if not wear.is_empty() and main != null and main.items_ui != null:
		_line("Equip:", Color8(255, 235, 200))
		for set in wear:
			var ids: Array = (set as Array).map( func(i): return int(i))
			if ids.is_empty():
				continue
			var col: = Color.RED
			if ids.any( func(i): return _worn(i)):
				col = Color.GREEN
			elif ids.any( func(i): return _has(i, false)):
				col = ORANGE
			_line("  " + main.items_ui.item_name(ids[0]) + (" (or another)" if ids.size() > 1 else ""), col)
	var bare: Array = help.get("bare", [])
	if not bare.is_empty() and main != null and main.items_ui != null:
		var clear_now: bool = bare.all( func(sl): return int(sl) >= main.items_ui.worn_items.size() or not (main.items_ui.worn_items[int(sl)] is Array) or int((main.items_ui.worn_items[int(sl)] as Array)[0]) <= 0)
		_line("Nothing worn: " + ", ".join(bare.map( func(sl): return str(main.items_ui.WORN_NAMES.get(int(sl), "?")))), Color.GREEN if clear_now else Color.RED)
	if not help.has("parts"):
		_notes(help)
	visible = Mods.on(main.side if main != null else null, MOD)
	_mark_tabs()



func _notes(t: Dictionary) -> void :
	if int(t.get("dig", 0)) == 1 and not _has(SPADE, false):
		_line("Requires Spade!", Color.RED)
	if str(t.get("enemy", "")) != "":
		_line("Fight: " + str(t["enemy"]), Color(1, 1, 0))



func _items_sig() -> String:
	if main == null or main.items_ui == null:
		return ""
	var ids: = PackedStringArray()
	for row in main.items_ui.inv_items:
		ids.append(str(int(row[0])))
	for row in main.items_ui.worn_items:
		ids.append(str(int(row[0])) if row is Array and not row.is_empty() else "0")
	return ",".join(ids)


func _process(delta: float) -> void :
	_tick += delta
	if _tick < 0.5 or main == null:
		return
	_tick = 0.0
	_identify()
	if help.is_empty():
		return
	if not _carries_clue():
		clear()
		return
	var on: bool = Mods.on(main.side, MOD)
	visible = on
	if on != _was_on:
		_was_on = on
		_mark_tabs()
	if _items_sig() != _sig:
		_build()
	elif on and _marks.any( func(m): return not is_instance_valid(m)):
		_mark_tabs()
	var shown: = targets()
	var npc_ids: = []
	var locs: = []
	if on:
		for t in shown:
			npc_ids.append_array(t.get("npcs", []))
			for l in t.get("locs", []):
				locs.append([int(l), int(t["x"]), int(t["z"]), int(t.get("level", 0))])
	_highlight(npc_ids, locs)
	if arrow == null:
		return
	if not on or not bool(_val("cs_arrows")) or shown.is_empty() or int(shown[0].get("x", 0)) <= 0:
		arrow.on_hint({"off": 1})
		return
	var t0: Dictionary = shown[0]
	var hint: = {"x": int(t0["x"]), "y": int(t0["z"]), "lv": int(t0.get("level", 0))}
	var ids: Array = t0.get("npcs", [])
	if not ids.is_empty() and main.npcs != null:
		for key in main.npcs.npcs:
			if ids.has(int(main.npcs.npcs[key].get("id", -1))) or ids.has(float(main.npcs.npcs[key].get("id", -1))):
				hint["k"] = key
				break
	arrow.on_hint(hint)




func _highlight(npc_ids: Array, locs: Array) -> void :
	var now: = []
	if not npc_ids.is_empty() and main != null and main.npcs != null:
		for key in main.npcs.npcs:
			var e: Dictionary = main.npcs.npcs[key]
			if npc_ids.has(int(e.get("id", -1))) or npc_ids.has(float(e.get("id", -1))):
				Highlights.of(main).light("clue_helper", key, {"glow": NPC_GLOW})
				now.append(key)
	for k in _lit:
		if not now.has(k):
			Highlights.of(main).clear("clue_helper", k)
	_lit = now
	var keep: = {}
	for l in locs:
		keep["%d,%d,%d" % [l[0], l[1], l[2]]] = l
	for key in _rims.keys():
		if not keep.has(key):
			if _rims[key] is Node:
				(_rims[key] as Node).queue_free()
			_rims.erase(key)
	if locs.is_empty() or main == null or main.world_pack == null or main.player == null:
		return
	var p: Vector3 = main.player.global_position
	var level: = int(main.player.get("level"))
	for key in keep:
		var l: Array = keep[key]
		if _rims.get(key) is Node:
			(_rims[key] as Node3D).visible = int(l[3]) == level
			continue
		if int(_rims.get(key, 0)) >= 3 or Vector2(p.x, - p.z).distance_to(Vector2(l[1], l[2])) > FAR:
			continue
		var mesh: ArrayMesh = main.world_pack.highlight_mesh(int(l[1]) - 1, int(l[2]) - 1, int(l[3]), 3, 3, int(l[0]))
		if mesh == null:
			_rims[key] = int(_rims.get(key, 0)) + 1
			continue
		var m: = MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = _rim()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var k: = Vector2i(floori((int(l[1]) - 1) / 64.0), floori((int(l[2]) - 1) / 64.0))
		m.position = Vector3(k.x * 64, 0, - k.y * 64)
		m.visible = int(l[3]) == level
		main.add_child(m)
		_rims[key] = m


func _rim() -> ShaderMaterial:
	if _rim_mat != null:
		return _rim_mat
	var lift: = Shader.new()
	lift.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;\n"\
	+ "void vertex() { VERTEX += NORMAL * 0.004; }\n"\
	+ "void fragment() { float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); ALBEDO = vec3(1.0, 0.78, 0.0) * (0.06 + 0.4 * rim); }\n"
	var edge: = Shader.new()
	edge.code = "shader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;\n"\
	+ "void vertex() { VERTEX += NORMAL * 0.03; }\n"\
	+ "void fragment() { ALBEDO = vec3(1.0, 0.78, 0.0); ALPHA = 0.75; }\n"
	_rim_mat = ShaderMaterial.new()
	_rim_mat.shader = lift
	var e: = ShaderMaterial.new()
	e.shader = edge
	_rim_mat.next_pass = e
	return _rim_mat




func _mark_tabs() -> void :
	for m in _marks:
		if is_instance_valid(m):
			(m as Node).queue_free()
	_marks.clear()
	if help.is_empty() or main == null or main.side == null or not Mods.on(main.side, MOD):
		return
	var emotes: Array = help.get("emotes", [])
	var grid: Node = main.side.find_child("EmoteGrid", true, false) if not emotes.is_empty() else null
	for i in emotes.size():
		var cell: = grid.get_node_or_null("Emote%d" % int(emotes[i])) as Control if grid != null else null
		if cell == null:
			continue
		_marks.append(_mark(cell, ("1st" if i == 0 else "2nd") if emotes.size() > 1 else ""))
		if i == 0 and cell.get_parent() != null and cell.get_parent().get_parent() is ScrollContainer:
			(cell.get_parent().get_parent() as ScrollContainer).ensure_control_visible.call_deferred(cell)
	var song: = str(help.get("song", ""))
	var rows = main.side.get("music_rows")
	if song != "" and rows is Dictionary and rows.has(song) and is_instance_valid(rows[song]):
		var row: Control = rows[song]
		_marks.append(_mark(row, ""))
		var sc: = row.get_parent().get_parent() if row.get_parent() != null else null
		if sc is ScrollContainer:
			(sc as ScrollContainer).ensure_control_visible.call_deferred(row)


func _mark(on: Control, text: String) -> Control:
	var m: = Mark.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	on.add_child(m)
	if text != "":
		var l: = Style.label(text, "caption", ORANGE)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
		m.add_child(l)
	return m


class Mark extends Control:
	func _draw() -> void :
		draw_rect(Rect2(Vector2.ZERO, size), FILL)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), ORANGE, false, 1.0)



func _identify() -> void :
	if main.items_ui == null or main.net == null:
		return
	var now: = {}
	var inv: Array = main.items_ui.inv_items
	for i in inv.size():
		var id: = int(inv[i][0])
		if id > 0 and _is_clue(id):
			now[i] = id
	var mode: = int(_val("cs_identify"))
	if not _first_look and mode > 0 and Mods.on(main.side, MOD) and (mode == 2 or help.is_empty()):
		for slot in now:
			if _clues.get(slot, -1) != now[slot]:
				main.net.send_line("clueid %d" % slot)
				break
	_clues = now
	_first_look = false


static func _clue_name(n: String) -> bool:
	return n.begins_with("clue scroll") or n.begins_with("challenge scroll") or n.begins_with("torn clue") or n == "strange device" or n.begins_with("clue nest")


func _is_clue(id: int) -> bool:
	return str(main.items_ui.item_name(id)).to_lower().begins_with("clue scroll")



func _carries_clue() -> bool:
	if main.items_ui == null:
		return true
	for row in main.items_ui.inv_items:
		var id: = int(row[0])
		if id > 0 and _clue_name(str(main.items_ui.item_name(id)).to_lower()):
			return true
	return false

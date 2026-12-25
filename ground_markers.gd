extends Node3D














const Mods: = preload("res://mods.gd")
const Binds: = preload("res://binds.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const Lair: = preload("res://lair_mode_ui.gd")
const MOD: = "mod_ground_markers"
const DRAW: = 32
const MAP: = 56
const SCENE: = 52
const PX: = 0.02
const LIFT: = 0.05
const PASS: = 0.2
const BLOCK: = 8
const BUILDS: = 4
const BUDGET: = 1500
const AGAIN: = 8
const REACH: = 96.0
const LABEL_MAX: = 80
const COLOURS_MAX: = 12
const SPOTS: = [0.0, 0.5, 1.0]
const NOWHERE: = Vector3i(-1, -1, -1)

static var path: = "user://ground_markers.cfg"

var main
var regions: = {}
var near: Array = []
var _outlines: Array = []
var _heights: = {}
var _first: Array = []
var _again: Array = []
var _blocks: = {}
var _stale: = {}
var _mat: ShaderMaterial
var _labels: Control
var _confirm: Control
var _answer: = Callable()
var _here: = NOWHERE
var _dirty: = true
var _pass: = 0.0
static var _shader: Shader


func _ready() -> void :
	_load()
	_mat = ShaderMaterial.new()
	_mat.shader = _tile_shader()
	var layer: = CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_labels = Labels.new()
	_labels.markers = self
	layer.add_child(_labels)
	_apply_settings()


func _val(key: String) -> Variant:
	var v = main.side.settings.get(key) if main != null and main.side != null else null
	return Mods.defaults().get(key) if v == null else v


func on() -> bool:
	return main != null and Mods.on(main.side, MOD) and main.online and main.player != null


func on_setting(key: String, _v = null) -> void :
	if key == MOD or key.begins_with("gm_"):
		_apply_settings()


func _apply_settings() -> void :
	_mat.set_shader_parameter("width", clampi(int(_val("gm_border")), 0, 50) * PX)
	_mat.set_shader_parameter("fill", clampi(int(_val("gm_fill")), 0, 255) / 255.0)
	_changed()



func _changed() -> void :
	_dirty = true
	for b in _blocks:
		_stale[b] = true
	if _labels != null:
		_labels.queue_redraw()



func tile_colour() -> Color:
	return Color(Color.from_string(str(_val("gm_col")), Color.YELLOW), clampi(int(_val("gm_alpha")), 0, 255) / 255.0)



func colour_of(m: Dictionary) -> Color:
	return m["color"] if m["color"] != null and bool(_val("gm_remember")) else tile_colour()




static func region_of(x: int, north: int) -> int:
	return ((x >> 6) << 8) | (north >> 6)


func marker(tile: Vector3i) -> Variant:
	return (regions.get(region_of(tile.x, tile.y), {}) as Dictionary).get(tile)



func toggle(tile: Vector3i) -> void :
	if tile == NOWHERE:
		return
	var id: = region_of(tile.x, tile.y)
	if marker(tile) != null:
		(regions[id] as Dictionary).erase(tile)
	else:
		_put(tile, tile_colour(), "")
	_save([id])


func set_label(tile: Vector3i, text: String) -> void :
	var m = marker(tile)
	if m != null:
		m["label"] = text.strip_edges().left(LABEL_MAX)
		_save([region_of(tile.x, tile.y)])


func set_colour(tile: Vector3i, c: Color) -> void :
	var m = marker(tile)
	if m != null:
		m["color"] = c
		_save([region_of(tile.x, tile.y)])


func _put(tile: Vector3i, c: Variant, label: String) -> void :
	var id: = region_of(tile.x, tile.y)
	if not regions.has(id):
		regions[id] = {}
	regions[id][tile] = {"color": c, "label": label}



func loaded_regions() -> Array:
	var me: = _my_tile()
	var out: = []
	for rx in range((me.x - SCENE) >> 6, ((me.x + SCENE - 1) >> 6) + 1):
		for ry in range((me.y - SCENE) >> 6, ((me.y + SCENE - 1) >> 6) + 1):
			if regions.has((rx << 8) | ry):
				out.append((rx << 8) | ry)
	return out




static func hex(c: Color) -> String:
	return "#%02X%02X%02X%02X" % [c.a8, c.r8, c.g8, c.b8]



static func unhex(text: Variant) -> Variant:
	var s: = str(text).strip_edges().trim_prefix("#")
	if not s.is_valid_hex_number() or not s.length() in [6, 8]:
		return null
	return Color.html(s.substr(2) + s.left(2) if s.length() == 8 else s)


static func to_points(id: int, tiles: Dictionary) -> Array:
	var out: = []
	for t: Vector3i in tiles:
		var p: = {"regionId": id, "regionX": t.x & 63, "regionY": t.y & 63, "z": t.z}
		if tiles[t]["color"] != null:
			p["color"] = hex(tiles[t]["color"])
		if tiles[t]["label"] != "":
			p["label"] = tiles[t]["label"]
		out.append(p)
	return out



static func from_json(text: String) -> Array:
	var json: = JSON.new()
	if text.strip_edges() == "" or json.parse(text) != OK or not json.data is Array:
		return []
	var out: = []
	for p in json.data:
		if not p is Dictionary:
			continue
		var n: = []
		for f in [["regionId", 65535], ["regionX", 63], ["regionY", 63], ["z", 3]]:
			var v = p.get(f[0])
			if (v is float or v is int) and v >= 0 and v <= f[1]:
				n.append(int(v))
		if n.size() == 4:
			var label = p.get("label")
			out.append([Vector3i((n[0] >> 8) * 64 + n[1], (n[0] & 255) * 64 + n[2], n[3]), unhex(p.get("color")), 
				label.strip_edges().left(LABEL_MAX) if label is String else ""])
	return out


func _load() -> void :
	regions.clear()
	var cfg: = ConfigFile.new()
	cfg.load(path)
	for key in cfg.get_section_keys("groundMarker") if cfg.has_section("groundMarker") else PackedStringArray():
		for p in from_json(str(cfg.get_value("groundMarker", key))):
			_put(p[0], p[1], p[2])


func _save(ids: Array) -> void :
	_changed()
	var cfg: = ConfigFile.new()
	cfg.load(path)
	for id in ids:
		if (regions.get(id, {}) as Dictionary).is_empty():
			regions.erase(id)
			if cfg.has_section_key("groundMarker", "region_%d" % id):
				cfg.erase_section_key("groundMarker", "region_%d" % id)
		else:
			cfg.set_value("groundMarker", "region_%d" % id, JSON.stringify(to_points(id, regions[id])))
	if cfg.save(path) != OK:
		_say("Your ground markers could not be saved.")


func _say(text: String) -> void :
	main.chat.add_message(text)



func export_text() -> String:
	var points: = []
	for id in loaded_regions():
		points.append_array(to_points(id, regions[id]))
	return "" if points.is_empty() else JSON.stringify(points)


func export_markers() -> void :
	var text: = export_text()
	if text == "":
		_say("You have no ground markers to export.")
		return
	DisplayServer.clipboard_set(text)
	_say("%d ground markers were copied to your clipboard." % from_json(text).size())


func import_markers(text: String) -> void :
	var points: = from_json(text)
	if points.is_empty():
		_say("You do not have any ground markers copied in your clipboard.")
		return
	_ask("Are you sure you want to import %d ground markers?" % points.size(), func():
		var ids: = {}
		for p in points:
			if marker(p[0]) == null:
				_put(p[0], p[1], p[2])
				ids[region_of(p[0].x, p[0].y)] = true
		_save(ids.keys())
		_say("%d ground markers were imported from the clipboard." % points.size()))


func clear_markers() -> void :
	var ids: = loaded_regions()
	var n: = 0
	for id in ids:
		n += (regions[id] as Dictionary).size()
	if n == 0:
		_say("You have no ground markers to clear.")
		return
	_ask("Are you sure you want to clear the %d currently loaded ground markers?" % n, func():
		for id in ids:
			regions.erase(id)
		_save(ids)
		_say("%d ground marker%s cleared." % [n, " was" if n == 1 else "s were"]))




func menu_options(tile: Vector3i) -> Array:
	if marker(tile) == null:
		return [["Mark", "Tile", toggle.bind(tile)]]
	var out: = [["Unmark", "Tile", toggle.bind(tile)], ["Label", "Tile", func():
		var m = marker(tile)
		if m != null:
			main.chat.prompt("Tile label", func(t: String): set_label(tile, t), LABEL_MAX, m["label"])]]
	if bool(_val("gm_remember")):
		out.append(["Color", "Tile", func(): main.items_ui._open_menu(colour_options(tile))])
	return out


func colour_options(tile: Vector3i) -> Array:
	var id: = region_of(tile.x, tile.y)
	var m = marker(tile)
	if m == null:
		return []
	var out: = []
	var count: = (regions[id] as Dictionary).size()
	if count > 1:
		out.append(["Reset all", "", func(): _ask("Are you sure you want to reset the color of %d tiles?" % count, func():
			for t in regions.get(id, {}):
				regions[id][t]["color"] = tile_colour()
			_save([id]))])
	out.append(["Pick", "", func(): main.items_ui._open_menu(_pick_options(tile))])
	var seen: = [colour_of(m).to_html()]
	for r in loaded_regions():
		for t in regions[r]:
			var c: = colour_of(regions[r][t])
			if not c.to_html() in seen and seen.size() <= COLOURS_MAX:
				seen.append(c.to_html())
				out.append(["Use", "<col=%s>Color</col>" % c.to_html(false), set_colour.bind(tile, c)])
	return out



func _pick_options(tile: Vector3i) -> Array:
	var out: = []
	for c in Mods.COLOURS:
		var col: = Color.from_string(c[1], Color.WHITE)
		out.append(["Use", "<col=%s>%s</col>" % [col.to_html(false), c[0]], set_colour.bind(tile, col)])
	out.append(["Custom", "", func(): main.chat.prompt("Tile marker color (#RRGGBB or #AARRGGBB)", func(t: String):
		var c = unhex(t)
		if c != null:
			set_colour(tile, c)
		elif t.strip_edges() != "":
			_say("That is not a color. Type it as #RRGGBB, or #AARRGGBB for a see-through one."), 9, hex(colour_of(marker(tile))) if marker(tile) != null else "")])
	return out



func orb_menu() -> void :
	if not on() or not bool(_val("gm_share")):
		return
	main.items_ui._open_menu([["World Map", "", func(): main.world_map.toggle()], ["Export", "Ground Markers", export_markers], 
		["Import", "Ground Markers", func(): import_markers(DisplayServer.clipboard_get())], ["Clear", "Ground Markers", clear_markers]])



func _unhandled_input(event: InputEvent) -> void :
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and event.shift_pressed):
		return
	if not on() or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Binds.interface_event(event) or Binds.ACTIONS.any( func(a): return Binds.is_event(event, a[0])):
		return
	var tile: = tile_at(event.position)
	if tile != NOWHERE:
		main.items_ui._open_menu(menu_options(tile))
		get_viewport().set_input_as_handled()



func mark_aimed() -> void :
	if on():
		var vp: = get_viewport()
		toggle(tile_at(vp.get_visible_rect().size * 0.5 if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else vp.get_mouse_position()))




func _ask(question: String, yes: Callable) -> void :
	if _confirm == null:
		_confirm = Control.new()
		_confirm.visible = false
		main.hud_layer.add_child(_confirm)
		main.keys.track_window(_confirm, true)
	_answer = func(n: int):
		_close_question()
		if n == 1:
			yes.call()
	Lair.build(_confirm, {"look": "menu", "title": question, "caption": "Ground Markers", "opts": ["Yes", "No"]}, func(t): return t, _answer, _close_question)
	_confirm.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_question() -> void :
	if _confirm != null:
		_confirm.visible = false


func _input(event: InputEvent) -> void :
	if _confirm == null or not _confirm.visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_ESCAPE: _close_question()
		KEY_1, KEY_KP_1: _answer.call(1)
		KEY_2, KEY_KP_2: _answer.call(2)
		_: return
	get_viewport().set_input_as_handled()




func _my_tile() -> Vector3i:
	var p = main.player
	return Vector3i(floori(p.pos.x), floori( - p.pos.y), int(p.level))



func _aboard() -> bool:
	return main.player.sailing_driven or main.player.deck_boat != null


func _height(east: float, north: float) -> float:
	return main.player.height_at(east, north, -1, false) if _aboard() else main.player.surface_at(east, north)


func _has_ground(x: int, north: int) -> bool:
	return main.player.regions.has(Vector3i(x >> 6, north >> 6, 0))



func tile_at(at: Vector2) -> Vector3i:
	var cam: = get_viewport().get_camera_3d()
	if cam == null or _aboard():
		return NOWHERE
	var o: = cam.project_ray_origin(at)
	var d: = cam.project_ray_normal(at)
	var over: = func(t: float) -> bool:
		var p: = o + d * t
		return p.y > _height(p.x, - p.z)
	var was_over: bool = over.call(0.0)
	var t: = 0.0
	while t < REACH:
		var next: = t + 0.5
		var is_over: bool = over.call(next)
		if was_over and not is_over:
			var lo: = t
			for i in 6:
				var mid: = (lo + next) * 0.5
				if over.call(mid):
					lo = mid
				else:
					next = mid
			var p: = o + d * next
			var me: = _my_tile()
			var tile: = Vector3i(floori(p.x), floori( - p.z), me.z)
			return tile if _has_ground(tile.x, tile.y) and maxi(absi(tile.x - me.x), absi(tile.y - me.y)) < SCENE else NOWHERE
		was_over = is_over
		t = next
	return NOWHERE


func _measure(tile: Vector3i) -> PackedFloat32Array:
	var out: = PackedFloat32Array()
	for v in SPOTS:
		for u in SPOTS:
			out.append(_height(tile.x + clampf(u, 0.02, 0.98), tile.y + clampf(v, 0.02, 0.98)))
	return out




func _process(delta: float) -> void :
	var shown: = on()
	visible = shown
	_labels.visible = shown
	if not shown:
		_here = NOWHERE
		_close_question()
		return
	var here: = _my_tile()
	if here != _here:
		if here.z != _here.z:
			_drop_blocks()
		_here = here
		_mat.set_shader_parameter("here", Vector2(here.x, here.y))
		_dirty = true
	if _dirty:
		_dirty = false
		_find_near()
	_pass += delta
	_measure_some()
	for b in _stale.keys().slice(0, BUILDS):
		_stale.erase(b)
		_build(b)


func _drop_blocks() -> void :
	for b in _blocks.values():
		b.queue_free()
	_blocks.clear()
	_stale.clear()
	_heights.clear()
	_again.clear()



func _find_near() -> void :
	near.clear()
	_outlines.clear()
	_first.clear()
	for rx in range((_here.x - MAP) >> 6, ((_here.x + MAP) >> 6) + 1):
		for ry in range((_here.y - MAP) >> 6, ((_here.y + MAP) >> 6) + 1):
			var tiles: Dictionary = regions.get((rx << 8) | ry, {})
			for t: Vector3i in tiles:
				if t.z == _here.z and _far(t) <= MAP:
					near.append([t, tiles[t]])
					_outlines.append([t.x, t.y, colour_of(tiles[t])])
					if _far(t) < DRAW and not _heights.has(t):
						_first.append(t)
	for b: Vector2i in _blocks.keys():
		if _far(Vector3i(b.x * BLOCK, b.y * BLOCK, 0)) > DRAW + BLOCK * 2:
			_blocks[b].queue_free()
			_blocks.erase(b)
			_stale.erase(b)


func _far(t: Vector3i) -> int:
	return maxi(absi(t.x - _here.x), absi(t.y - _here.y))



func _measure_some() -> void :
	var until: = Time.get_ticks_usec() + BUDGET
	while not _first.is_empty() and Time.get_ticks_usec() < until:
		_measured(_first.pop_back())
	if _pass < PASS or near.is_empty():
		return
	_pass = 0.0
	if _again.is_empty():
		for t in _heights.keys():
			if _far(t) >= DRAW or marker(t) == null:
				_heights.erase(t)
		for e in near:
			if _far(e[0]) < DRAW:
				_again.append(e[0])
	for i in mini(AGAIN, _again.size()):
		_measured(_again.pop_back())


func _measured(t: Vector3i) -> void :
	if not _has_ground(t.x, t.y):
		return
	var h: = _measure(t)
	if _heights.get(t) != h:
		_heights[t] = h
		_stale[Vector2i(t.x / BLOCK, t.y / BLOCK)] = true
		_labels.queue_redraw()



func _build(b: Vector2i) -> void :
	var at: = Vector3(b.x * BLOCK, 0, - b.y * BLOCK)
	var verts: = PackedVector3Array()
	var uvs: = PackedVector2Array()
	var tiles: = PackedVector2Array()
	var cols: = PackedColorArray()
	var idx: = PackedInt32Array()
	for n in BLOCK * BLOCK:
		var t: = Vector3i(b.x * BLOCK + n % BLOCK, b.y * BLOCK + n / BLOCK, _here.z)
		var m = marker(t)
		var h = _heights.get(t)
		if m == null or h == null:
			continue
		var c: = colour_of(m).srgb_to_linear()
		var base: = verts.size()
		for i in 9:
			var u: float = SPOTS[i % 3]
			var v: float = SPOTS[i / 3]
			verts.append(Vector3(t.x + u, h[i] + LIFT, - (t.y + v)) - at)
			uvs.append(Vector2(u, v))
			tiles.append(Vector2(t.x, t.y))
			cols.append(c)
		for q in [0, 1, 3, 4]:
			for k in [0, 1, 3, 3, 1, 4]:
				idx.append(base + q + k)
	var node: MeshInstance3D = _blocks.get(b)
	if verts.is_empty():
		if node != null:
			node.queue_free()
			_blocks.erase(b)
		return
	if node == null:
		node = MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = _mat
		node.position = at
		add_child(node)
		_blocks[b] = node
	var a: = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_TEX_UV2] = tiles
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_INDEX] = idx
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	node.mesh = mesh



func minimap_tiles() -> Array:
	return _outlines if on() and bool(_val("gm_minimap")) else []



static func _tile_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type spatial;
""" + "render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;\n"\
		+ """uniform float width = 0.04;
uniform float fill = 0.2;
uniform vec2 here;
""" + "void vertex() { vec2 d = abs(UV2 - here); if (max(d.x, d.y) > %d.5) { VERTEX = vec3(0.0); } }\n" % (DRAW - 1)\
		+ "void fragment() { vec2 d = min(UV, 1.0 - UV); vec2 px = width > 0.0 ? max(vec2(width), fwidth(UV)) : vec2(-1.0);\n"\
		+ "\tbool line = d.x <= px.x || d.y <= px.y; ALBEDO = line ? COLOR.rgb : vec3(0.0); ALPHA = line ? COLOR.a : fill; }\n"
	return _shader



class Labels extends Control:
	const FONT: = "b12"
	const SIZE: = 16
	var markers
	var _cam_at: = Transform3D()

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(_delta: float) -> void :
		var cam: = get_viewport().get_camera_3d()
		if visible and cam != null and cam.global_transform != _cam_at:
			_cam_at = cam.global_transform
			queue_redraw()

	func _draw() -> void :
		var cam: = get_viewport().get_camera_3d()
		if cam == null:
			return
		var font: Font = UiFont.get_font(FONT)
		var k: = US.overlay()
		var screen: = get_viewport_rect().grow(200.0)
		for e in markers.near:
			var text: String = e[1]["label"]
			var h = markers._heights.get(e[0])
			if text == "" or h == null or markers._far(e[0]) >= DRAW:
				continue
			var p: = Vector3(e[0].x + 0.5, h[4], - (e[0].y + 0.5))
			if cam.is_position_behind(p):
				continue
			var at: = cam.unproject_position(p)
			if not screen.has_point(at):
				continue
			var col: Color = markers.colour_of(e[1])
			draw_set_transform(at.round(), 0.0, Vector2(k, k))
			var x: = - roundf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x * 0.5)
			draw_string(font, Vector2(x + 1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color.BLACK)
			draw_string(font, Vector2(x, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(col, 1.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

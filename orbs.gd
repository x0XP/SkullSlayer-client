extends Control










signal run_toggled(walk_mode: bool)
signal xp_toggled(show_drops: bool)
signal spec_clicked
signal world_map_clicked
signal world_map_menu
signal plugins_clicked
signal loot_clicked
signal boss_clicked
signal dps_clicked
var dps_button: Control

const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const MapData: = preload("res://world_map_data.gd")
const BLOCK: = Vector2(232, 176)
const CENTRE: = Vector2(150, 84)
const RADIUS: = 76.0
const MAP_TILES: = 40.0
const ZOOM_MIN: = 16.0
const ZOOM_MAX: = 110.0
const ZOOM_STEP: = 1.2
static var MAP_HZ: = 8.0 if OS.has_feature("android") else 20.0
const VIEW_PX: = 420
const BAKE_PX: = 512
const BAKE_HIDE: = 1 << 18
const BAKE_AT: = [4.0, 16.0]
const GLOBE: = Vector2(204, 152)
const PLUGINS: = Vector2(204, 16)
const LOOT: = Vector2(183, 160)
const BOSS: = Vector2(118, 163)
const ORB: = Vector2(57, 34)
const ORB_DISC: = Vector2(40, 17)

const ORB_DEFS: = [["hp", 1, 0, Vector2(54, 66)], ["prayer", 7, 1, Vector2(55, 98)], ["run", 3, 3, Vector2(64, 130)], 
	["spec", 2, 4, Vector2(86, 153)]]

const SOULS_AT: = Vector2(114, 173)
const SOULS_ASIDE: = Vector2(-20, 24)
var player: Node3D
var _v_helm_icon: Texture2D
var npcs: Node3D
var ground: Node3D
var quest_helper: Node3D
var hint_arrow: Node3D
var main_cam: Camera3D
var sub: SubViewport
var mini_cam: Camera3D
var root: Control
var walker
var map_tiles: = MAP_TILES
var dots: Control
var compass: TextureRect
var orbs: = {}
var _souls: = {}
var overworld: = false
var hub: Node3D
var boss_button: Control
var loot_button: Control
var flat_sub: SubViewport
var flat: Node2D
var map_rect: TextureRect
var _flat_on: = false
var _baked: = {}
var _baked_level: = -1
var _bakes: = 0
var _bake_t: = 0.0
var _baking: = false
var _last_pose: = Vector4.INF
var _still: = 0.0
var _here: = Vector2.ZERO
var walk_mode: = false
var _xp_button: TextureRect
var show_xp: = false
var targets: Array = []
var marks: Array = []
var lines: Array = []
var outlines: Array = []
var npc_colour: = Callable()
var npc_name: = Callable()
var coords: Label
var _tex_cache: = {}
var _font: Font


var wild_panel: Control
var _cursor_badge: Control
var _cursor_ring: Control
var _cursor_time: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = BLOCK
	add_child(root)
	_font = UiFont.get_font("p11")
	_build_map()
	_build_orbs()
	_build_xp_button()
	_build_boss()
	_build_loot()
	_build_globe()
	_build_plugins()
	_build_coords()
	_cursor_badge = Control.new()
	_cursor_badge.name = "CursorMode"
	_cursor_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_badge.hide()
	_cursor_badge.draw.connect(_draw_cursor_mode)
	_cursor_ring = Control.new()
	_cursor_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_ring.draw.connect( func():
		_cursor_ring.draw_circle(Vector2.ZERO, 14.0, Color("ffca45"), false, 1.0, true))
	_cursor_badge.add_child(_cursor_ring)
	root.add_child(_cursor_badge)
	apply_scale()




func show_cursor_mode(free: bool) -> void :
	_cursor_badge.visible = free
	if free:
		_cursor_time = 0.0
		_place_cursor_mode()
		_cursor_ring.modulate.a = 0.0


func _place_cursor_mode() -> void :
	var occupied: = coords.visible or (wild_panel != null and wild_panel.visible)
	var at: = Vector2(54 if occupied else CENTRE.x, CENTRE.y + RADIUS + 23.0)

	if (root.get_global_transform() * (at + Vector2(0, 21))).y > get_viewport_rect().size.y:
		at = Vector2(18, 158)
	_cursor_badge.position = at


func _draw_cursor_mode() -> void :
	var c: = _cursor_badge
	c.draw_circle(Vector2.ZERO, 14.0, Color("1a1107"), true, -1, true)
	c.draw_circle(Vector2.ZERO, 13.0, Color("ffdf80"), true, -1, true)
	c.draw_circle(Vector2.ZERO, 11.5, Color("271707"), true, -1, true)
	c.draw_circle(Vector2(0, -1), 10.0, Color("68400e"), true, -1, true)
	var arrow: = PackedVector2Array([Vector2(-6, -8), Vector2(7, 1), Vector2(2, 2), Vector2(6, 7), 
		Vector2(2, 9), Vector2(-1, 4), Vector2(-5, 7), Vector2(-6, -8)])
	c.draw_polyline(arrow, Color("170f06"), 2.4, true)
	c.draw_colored_polygon(arrow.slice(0, 7), Color("fff5cd"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-6, -8), Vector2(7, 1), Vector2(2, 2), Vector2(4, 0)]), Color("efba50"))



func coords_text() -> String:
	if player == null:
		return ""
	var p: Vector3 = player.global_position
	return "x %d y %d floor %d" % [floori(p.x), floori( - p.z), int(player.get("level"))]


func set_show_coords(on: bool) -> void :
	coords.visible = on


func _build_coords() -> void :
	coords = Label.new()
	coords.visible = false
	coords.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coords.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coords.position = Vector2(CENTRE.x - 70.0, BLOCK.y + 2.0)
	coords.size = Vector2(140, 18)
	coords.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coords.add_theme_font_override("font", _font)
	coords.add_theme_font_size_override("font_size", 11)
	coords.add_theme_color_override("font_color", Color(1, 1, 1))
	var bg: = StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.65)
	bg.set_corner_radius_all(3)
	coords.add_theme_stylebox_override("normal", bg)
	root.add_child(coords)


func apply_scale() -> void :
	root.scale = Vector2(US.s, US.s)



static func home(vp: Vector2) -> Vector2:
	return Vector2(vp.x - (BLOCK.x - 4.0) * US.s, 4.0)


func place(vp: Vector2) -> void :
	apply_scale()
	position = preload("res://ui_layout.gd").pos("orbs", home(vp), BLOCK * US.s, vp)


func _sprite(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name]
	var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name)
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		t = ImageTexture.create_from_image(Image.load_from_file(path))
	_tex_cache[name] = t
	return t





func _input(event: InputEvent) -> void :
	if map_rect == null or not (event is InputEventMouseButton and event.pressed) or not map_rect.is_visible_in_tree():
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		if _minimap_click(event.position):
			get_viewport().set_input_as_handled()
		return
	var up: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
	if not up and event.button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return
	var r: = map_rect.get_global_rect()
	if event.position.distance_to(r.get_center()) > r.size.x * 0.5:
		return
	zoom_map(map_tiles / ZOOM_STEP if up else map_tiles * ZOOM_STEP)
	get_viewport().set_input_as_handled()



func _minimap_click(at: Vector2) -> bool:
	if walker == null or player == null or mini_cam == null:
		return false
	var r: = map_rect.get_global_rect()
	if at.distance_to(r.get_center()) > r.size.x * 0.5:
		return false
	var v: = (at - r.get_center()) / (r.size.x / (RADIUS * 2.0)) / (RADIUS * 2.0 / map_tiles)
	var b: = mini_cam.global_transform.basis
	var d: = b.x * v.x + b.y * - v.y
	var origin: = player.global_position
	walker.go(origin.x + d.x, - (origin.z + d.z))
	return true


func zoom_map(tiles: float) -> void :
	map_tiles = clampf(tiles, ZOOM_MIN, ZOOM_MAX)
	mini_cam.size = map_tiles
	flat.scale = Vector2.ONE * (VIEW_PX / map_tiles / 4.0)
	flat.queue_redraw()

func _build_map() -> void :
	sub = SubViewport.new()
	sub.size = Vector2i(VIEW_PX, VIEW_PX)
	sub.world_3d = get_viewport().world_3d
	sub.msaa_3d = Viewport.MSAA_DISABLED
	sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sub)
	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.55
	mini_cam = Camera3D.new()
	mini_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	mini_cam.size = map_tiles
	mini_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	mini_cam.near = 1.0
	mini_cam.far = 400.0
	mini_cam.environment = env
	sub.add_child(mini_cam)
	mini_cam.current = true

	flat_sub = SubViewport.new()
	flat_sub.size = Vector2i(VIEW_PX, VIEW_PX)
	flat_sub.disable_3d = true
	flat_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(flat_sub)
	flat = Node2D.new()
	flat.position = Vector2(VIEW_PX, VIEW_PX) * 0.5
	flat.scale = Vector2.ONE * (VIEW_PX / map_tiles / 4.0)
	flat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	flat.draw.connect(_draw_flat)
	flat_sub.add_child(flat)

	map_rect = TextureRect.new()
	map_rect.texture = sub.get_texture()
	map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_rect.position = CENTRE - Vector2(RADIUS, RADIUS)
	map_rect.size = Vector2(RADIUS, RADIUS) * 2.0
	map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: = Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); if (length(UV - vec2(0.5)) > 0.5) discard; COLOR = c; }\n"
	var mat: = ShaderMaterial.new()
	mat.shader = sh
	map_rect.material = mat
	root.add_child(map_rect)

	dots = Control.new()
	dots.position = Vector2.ZERO
	dots.size = BLOCK
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots)
	root.add_child(dots)


	var cpos: = CENTRE + Vector2(-58, -50)
	var holder: = Control.new()
	holder.position = cpos - Vector2(18, 18)
	holder.size = Vector2(36, 36)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	compass = TextureRect.new()
	compass.texture = _sprite("compass")
	compass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	compass.size = Vector2(36, 36)
	compass.pivot_offset = Vector2(18, 18)
	preload("res://polished_ui.gd").tint(compass)
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csh: = Shader.new()
	csh.code = "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); if (length(UV - vec2(0.5)) > 0.5) discard; COLOR = c; }\n"
	var cmat: = ShaderMaterial.new()
	cmat.shader = csh
	compass.material = cmat
	holder.add_child(compass)
	var ring: = Control.new()
	ring.position = cpos - Vector2(20, 20)
	ring.size = Vector2(40, 40)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect( func():
		ring.draw_arc(Vector2(20, 20), 18.0, 0.0, TAU, 40, Color(0.17, 0.14, 0.1), 2.5, true)
		ring.draw_arc(Vector2(20, 20), 20.0, 0.0, TAU, 40, Color(0.45, 0.4, 0.3), 1.0, true))
	root.add_child(ring)



func _draw_flat() -> void :
	flat.draw_rect(Rect2( - Vector2(VIEW_PX, VIEW_PX), Vector2(VIEW_PX, VIEW_PX) * 2.0), Color(0, 0, 0))
	var c: = Vector2i(floori(_here.x / 64.0), floori(_here.y / 64.0))
	var baked: = _in_baked()
	var loads: = 2
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k: = c + Vector2i(dx, dy)
			if baked:
				var bt: Texture2D = _baked.get(k)
				if bt != null:
					flat.draw_texture_rect(bt, Rect2(Vector2(k.x * 64 - _here.x, _here.y - k.y * 64 - 64) * 4.0, Vector2(256, 256)), false)
				continue
			if not MapData.loaded(k):
				if loads <= 0 or not MapData.have.has(k):
					continue
				loads -= 1
			var t: = MapData.square(k, true)
			if t != null:
				flat.draw_texture(t, Vector2(k.x * 64 - _here.x, _here.y - k.y * 64 - 64) * 4.0)



func _want_flat() -> bool:
	if _in_baked():
		return true
	if not overworld or player == null or int(player.get("level")) != 0 or not MapData.load_map():
		return false
	var p: Vector3 = player.global_position
	return MapData.have.has(Vector2i(floori(p.x / 64.0), floori( - p.z / 64.0)))



func _in_baked() -> bool:
	if _baked.is_empty() or hub == null or not is_instance_valid(hub) or player == null:
		return false
	var p: Vector3 = player.global_position
	return int(player.get("level")) == _baked_level and hub.contains(p.x, - p.z)



func _bake_step(delta: float) -> void :
	var p: Vector3 = player.global_position
	if hub == null or not is_instance_valid(hub) or not hub.loaded or not hub.contains(p.x, - p.z):
		_bake_t = 0.0
		_bakes = 0
		if not _baking:
			_baked.clear()
		return
	_bake_t += delta
	if _baking:
		return
	var lv: = int(player.get("level"))
	if (_bakes < BAKE_AT.size() and _bake_t >= BAKE_AT[_bakes]) or (_bakes >= BAKE_AT.size() and lv != _baked_level):
		_bake_hub(lv)




func _bake_hub(level: int) -> void :
	_web_map_env()
	_baking = true
	_bakes += 1
	var vp: = SubViewport.new()
	vp.size = Vector2i(BAKE_PX, BAKE_PX)
	vp.world_3d = get_viewport().world_3d
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var cam: = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 64.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = 1.0
	cam.far = 400.0
	cam.environment = mini_cam.environment
	cam.cull_mask = _map_mask(level) & ~ BAKE_HIDE
	vp.add_child(cam)
	cam.current = true
	var y: float = player.global_position.y
	var b: Rect2 = hub.bounds.grow(64.0)
	var kept: = _hide_movers()
	var out: = {}
	for kx in range(floori(b.position.x / 64.0), floori(b.end.x / 64.0) + 1):
		for ky in range(floori(b.position.y / 64.0), floori(b.end.y / 64.0) + 1):
			var c: = Vector3(kx * 64 + 32, y, - (ky * 64 + 32))
			cam.look_at_from_position(c + Vector3(0, 40, 0), c, Vector3(0, 0, -1))
			await get_tree().process_frame
			if not is_instance_valid(vp):
				_show_movers(kept)
				return
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if not is_instance_valid(vp):
				_show_movers(kept)
				return
			var img: = vp.get_texture().get_image()
			if img != null:
				out[Vector2i(kx, ky)] = ImageTexture.create_from_image(img)
	_show_movers(kept)
	vp.queue_free()
	_baked = out
	_baked_level = level
	_baking = false
	_map_t = 0.0






func _web_map_env() -> void :
	if not OS.has_feature("web") or mini_cam == null:
		return
	var we: Environment = get_viewport().world_3d.environment
	var e: Environment = mini_cam.environment
	if we == null or e == null:
		return
	e.sky = we.sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if we.sky != null else Environment.REFLECTION_SOURCE_BG
	e.fog_enabled = we.fog_enabled
	e.fog_density = 0.0
	e.fog_mode = we.fog_mode
	e.fog_sun_scatter = we.fog_sun_scatter
	e.adjustment_enabled = true




func _hide_movers() -> Array:
	var kept: = []
	for top in [npcs, player, ground]:
		if top != null and is_instance_valid(top):
			for n in (top as Node).find_children("*", "VisualInstance3D", true, false):
				kept.append([n, (n as VisualInstance3D).layers])
				(n as VisualInstance3D).layers = BAKE_HIDE
	for n in hub.find_children("*", "SpriteBase3D", true, false):
		kept.append([n, (n as VisualInstance3D).layers])
		(n as VisualInstance3D).layers = BAKE_HIDE
	return kept


func _show_movers(kept: Array) -> void :
	for k in kept:
		if is_instance_valid(k[0]):
			(k[0] as VisualInstance3D).layers = int(k[1])



static func _map_mask(level: int) -> int:
	var mask: = 1048575 & ~ (1 << 19)
	for floor_level in range(level + 1, 4):
		mask &= ~ (1 << (9 + floor_level))
	return mask


var _dot_tex: ImageTexture


func _item_dot() -> ImageTexture:
	if _dot_tex == null:
		var img: = Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var r: = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(8, 8)) / 4.0
				var a: = clampf((2.0 - r) * 4.0 + 0.5, 0.0, 1.0)
				var red: = clampf((1.2 - r) * 4.0 + 0.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(red, 0, 0, a))
		_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex



var _unit_tex: ImageTexture

func _unit_dot() -> ImageTexture:
	if _unit_tex == null:
		var img: = Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var r: = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(8, 8))
				var a: = clampf(8.0 - r + 0.5, 0.0, 1.0)
				var w: = clampf(5.1 - r + 0.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(w, w, w, a))
		_unit_tex = ImageTexture.create_from_image(img)
	return _unit_tex


func _draw_dots() -> void :
	if player == null or mini_cam == null:
		return

	dots.draw_arc(CENTRE, RADIUS + 1.0, 0.0, TAU, 96, Color(0.12, 0.1, 0.07), 3.0, true)
	dots.draw_arc(CENTRE, RADIUS + 3.0, 0.0, TAU, 96, Color(0.42, 0.37, 0.28), 1.2, true)
	var b: = mini_cam.global_transform.basis
	var px_per_tile: = RADIUS * 2.0 / map_tiles
	var origin: Vector3 = player.global_position
	if walker != null and walker.active():
		var gd: = Vector3(walker.goal.x - origin.x, 0.0, - walker.goal.y - origin.z)
		var gp: = Vector2(gd.dot(b.x), - gd.dot(b.y)) * px_per_tile + CENTRE
		if gp.distance_to(CENTRE) < RADIUS - 3.0:
			dots.draw_line(gp + Vector2(-3, -3), gp + Vector2(3, 3), Color(0, 0, 0), 3.0)
			dots.draw_line(gp + Vector2(-3, 3), gp + Vector2(3, -3), Color(0, 0, 0), 3.0)
			dots.draw_line(gp + Vector2(-3, -3), gp + Vector2(3, 3), Color(1, 0.9, 0.1), 1.5)
			dots.draw_line(gp + Vector2(-3, 3), gp + Vector2(3, -3), Color(1, 0.9, 0.1), 1.5)


	var dot_tex: = _unit_dot()
	if overworld and not MapData.meta.is_empty():
		var sq: = Vector2i(floori(origin.x / 64.0), floori( - origin.z / 64.0))
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for ic in MapData.icons_on.get(sq + Vector2i(dx, dy), []):
					var d: = Vector3(float(ic[0]) + 0.5, origin.y, - float(ic[1]) - 0.5) - origin
					var p: = Vector2(d.dot(b.x), - d.dot(b.y)) * px_per_tile + CENTRE
					var t: = MapData.icon(int(ic[2]))
					if t != null and p.distance_to(CENTRE) < RADIUS - 5.0:
						dots.draw_texture(t, (p - t.get_size() * 0.5).floor())
	if not overworld and hub != null and hub.loaded and hub.contains(origin.x, - origin.z):
		for pe in hub.people:
			if int(pe["icon"]) < 0:
				continue
			var d: = Vector3(float(pe["x"]), origin.y, - float(pe["y"])) - origin
			var p: = Vector2(d.dot(b.x), - d.dot(b.y)) * px_per_tile + CENTRE
			var t: = MapData.icon(int(pe["icon"]))
			if t != null and p.distance_to(CENTRE) < RADIUS - 5.0:
				dots.draw_texture(t, (p - t.get_size() * 0.5).floor())
	if npcs != null:
		for key in npcs.npcs:
			var e: Dictionary = npcs.npcs[key]
			if not npcs.off_floor(e):
				var c = npc_colour.call(e) if npc_colour.is_valid() else null
				var at: Vector3 = (e["node"] as Node3D).global_position
				var d: = at - origin
				var p: = Vector2(d.dot(b.x), - d.dot(b.y)) * px_per_tile + CENTRE
				if p.distance_to(CENTRE) < RADIUS - 2.0:
					dots.draw_texture_rect(dot_tex, Rect2(p - Vector2(2.2, 2.2), Vector2(4.4, 4.4)), false, c if c is Color else Color(1, 1, 0))
				var label: String = npc_name.call(e) if npc_name.is_valid() else ""
				if label != "":
					if p.distance_to(CENTRE) < RADIUS - 2.0:
						dots.draw_string(_font, p + Vector2(4, -3) + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0))
						dots.draw_string(_font, p + Vector2(4, -3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
		for slot in npcs.others:
			if not npcs.off_floor(npcs.others[slot]):
				var d: = (npcs.others[slot]["node"] as Node3D).global_position - origin
				var p: = Vector2(d.dot(b.x), - d.dot(b.y)) * px_per_tile + CENTRE
				if p.distance_to(CENTRE) < RADIUS - 2.0:
					dots.draw_texture_rect(dot_tex, Rect2(p - Vector2(2.2, 2.2), Vector2(4.4, 4.4)), false, Color(1, 1, 1))
	if ground != null:

		var tiles: = {}
		for gid in ground.items:
			var it: Dictionary = ground.items[gid]
			var k: = Vector2i(floori(it["x"]), floori(it["y"]))
			if tiles.has(k):
				continue
			tiles[k] = true
			var d: = Vector3(it["x"], origin.y, - it["y"]) - origin
			var p: = Vector2(d.dot(b.x), - d.dot(b.y)) * px_per_tile + CENTRE
			if p.distance_to(CENTRE) < RADIUS - 2.0:
				dots.draw_texture_rect(_item_dot(), Rect2(p - Vector2(2, 2), Vector2(4, 4)), false)
	for source in outlines:
		_draw_outlines((source as Callable).call(), b, px_per_tile, origin)
	for source in marks:
		for m in (source as Callable).call():
			var d: = Vector3(float(m[0]), origin.y, - float(m[1])) - origin
			var p: = Vector2(d.dot(b.x), - d.dot(b.y)) * px_per_tile + CENTRE
			if p.distance_to(CENTRE) < RADIUS - 4.0 and m[2] is Texture2D:
				dots.draw_texture_rect(m[2], Rect2(p - Vector2(7.5, 7.0), Vector2(15, 14)), false)
			elif p.distance_to(CENTRE) < RADIUS - 4.0:
				var w: = _font.get_string_size(str(m[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
				dots.draw_string(_font, p + Vector2( - w / 2.0 + 1, 5 + 1), str(m[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0))
				dots.draw_string(_font, p + Vector2( - w / 2.0, 5), str(m[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, m[3])
	for source in lines:
		var pts: = PackedVector2Array()
		for q in (source as Callable).call():
			var d: = Vector3(q.x, origin.y, - q.y) - origin
			var p: = Vector2(d.dot(b.x), - d.dot(b.y)) * px_per_tile + CENTRE
			if p.distance_to(CENTRE) > RADIUS - 4.0:
				break
			pts.append(p)
		if pts.size() >= 2:
			dots.draw_polyline(pts, Color(0, 0, 0), 4.0)
			dots.draw_polyline(pts, Color(1, 0.9, 0), 2.0)
	dots.draw_circle(CENTRE, 2.6, Color(0, 0, 0))
	dots.draw_circle(CENTRE, 1.8, Color(1, 1, 1))
	if quest_helper != null:
		_draw_quest_target(quest_helper.minimap_target(), b, px_per_tile, origin)
	if hint_arrow != null:
		_draw_quest_target(hint_arrow.minimap_target(), b, px_per_tile, origin)
	for t in targets:
		if is_instance_valid(t):
			_draw_quest_target(t.minimap_target(), b, px_per_tile, origin)



func _draw_outlines(tiles: Array, b: Basis, px_per_tile: float, origin: Vector3) -> void :
	var room: = (RADIUS - 2.0) / px_per_tile - 0.71
	var room2: = room * room
	var pts: = PackedVector2Array()
	var cols: = PackedColorArray()
	for m in tiles:
		var x: float = m[0] - origin.x
		var y: float = m[1] + origin.z
		if (x + 0.5) * (x + 0.5) + (y + 0.5) * (y + 0.5) > room2:
			continue
		var p: = Vector2(x, y)
		var q: = Vector2(x + 1.0, y)
		var r: = Vector2(x + 1.0, y + 1.0)
		var s: = Vector2(x, y + 1.0)
		pts.append_array([p, q, q, r, r, s, s, p])
		for i in 4:
			cols.append(m[2])
	if pts.is_empty():
		return
	dots.draw_set_transform_matrix(Transform2D(Vector2(b.x.x, - b.y.x) * px_per_tile, Vector2( - b.x.z, b.y.z) * px_per_tile, CENTRE))
	dots.draw_multiline_colors(pts, cols, 1.0 / px_per_tile)
	dots.draw_set_transform_matrix(Transform2D.IDENTITY)



func _draw_quest_target(t: Variant, b: Basis, px_per_tile: float, origin: Vector3) -> void :
	if t == null:
		return
	var d: Vector3 = t - origin
	var off: = Vector2(d.dot(b.x), - d.dot(Vector3(b.y.x, 0.0, b.y.z))) * px_per_tile
	var edge: = RADIUS - 8.0
	if off.length() < edge:
		var p: = CENTRE + off
		dots.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -9), p + Vector2(5, -9), p]), Color(0, 0, 0))
		dots.draw_colored_polygon(PackedVector2Array([p + Vector2(-3.5, -8), p + Vector2(3.5, -8), p + Vector2(0, -1.5)]), Color(1, 0.9, 0))
		return
	var dir: = off.normalized()
	var side_v: = Vector2( - dir.y, dir.x)
	var tip: = CENTRE + dir * (RADIUS - 2.0)
	dots.draw_colored_polygon(PackedVector2Array([tip + dir, tip - dir * 12.0 + side_v * 7.0, tip - dir * 12.0 - side_v * 7.0]), Color(0, 0, 0))
	dots.draw_colored_polygon(PackedVector2Array([tip - dir, tip - dir * 10.5 + side_v * 5.0, tip - dir * 10.5 - side_v * 5.0]), Color(1, 0.9, 0))




func _build_orbs() -> void :
	for d in ORB_DEFS:
		var holder: = Control.new()
		holder.position = (d[3] as Vector2) - ORB_DISC
		holder.size = ORB
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		root.add_child(holder)
		var frame: = TextureRect.new()
		frame.texture = _sprite("orb_frame_0")
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(frame)
		preload("res://polished_ui.gd").tint(frame)
		var clip: = Control.new()
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(clip)
		var fill: = TextureRect.new()
		fill.texture = _sprite("orb_filler_%d" % d[1])
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(fill)
		var icon: = TextureRect.new()
		icon.texture = _sprite("orb_icon_%d" % d[2])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.size = Vector2(18, 18)
		icon.position = ORB_DISC - Vector2(9, 9)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)
		var label: = Label.new()
		var ls: = LabelSettings.new()
		ls.font = _font
		ls.font_size = 12
		ls.font_color = Color(0, 1, 0)
		ls.shadow_color = Color(0, 0, 0)
		ls.shadow_offset = Vector2(1, 1)
		label.label_settings = ls
		label.position = Vector2(0, 15)
		label.size = Vector2(27, 12)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(label)
		orbs[d[0]] = {"clip": clip, "fill": fill, "label": label, "icon": icon, "holder": holder, "frame": frame}
		if d[0] == "hp":
			holder.mouse_entered.connect( func(): _hp_hover = true;_hp_frame())
			holder.mouse_exited.connect( func(): _hp_hover = false;_hp_frame())
		if d[0] == "spec":
			holder.gui_input.connect( func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					spec_clicked.emit())
		if d[0] == "run":
			holder.gui_input.connect( func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					set_walk_mode( not walk_mode)
					run_toggled.emit(walk_mode))
		set_orb(d[0], 100, 100)
	_build_souls_orb()




func _build_souls_orb() -> void :
	var holder: = Control.new()
	holder.position = SOULS_AT - ORB_DISC
	holder.size = ORB
	holder.visible = false
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	var frame: = TextureRect.new()
	frame.texture = _sprite("orb_frame_0")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(frame)
	preload("res://polished_ui.gd").tint(frame)
	var disc: = TextureRect.new()
	disc.texture = _sprite("orb_filler_0")
	disc.position = ORB_DISC - Vector2(13, 13)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(disc)
	var icon: = TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(26, 26)
	icon.position = ORB_DISC - Vector2(13, 13)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(icon)
	var label: = Label.new()
	var ls: = LabelSettings.new()
	ls.font = _font
	ls.font_size = 12
	ls.shadow_color = Color(0, 0, 0)
	ls.shadow_offset = Vector2(1, 1)
	label.label_settings = ls
	label.position = Vector2(0, 15)
	label.size = Vector2(27, 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(label)
	_souls = {"holder": holder, "disc": disc, "icon": icon, "label": label, "ls": ls}



func set_souls(souls: int, icon: Texture2D) -> void :
	if _souls.is_empty():
		return
	(_souls["holder"] as Control).visible = souls >= 0
	if souls < 0:
		return
	(_souls["icon"] as TextureRect).texture = icon
	(_souls["disc"] as TextureRect).texture = _sprite("orb_filler_17" if souls > 0 else "orb_filler_0")
	(_souls["label"] as Label).text = str(souls)
	(_souls["ls"] as LabelSettings).font_color = Color(0, 1, 0) if souls > 0 else Color(1, 0.1, 0.1)


func _build_xp_button() -> void :
	var b: = TextureRect.new()
	b.texture = _sprite("orb_xp_0" if show_xp else "orb_xp_2")
	b.position = Vector2(32, 43) - Vector2(13.5, 13.5)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(b)
	_xp_button = b
	preload("res://polished_ui.gd").tint(b)
	b.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			set_show_xp( not show_xp, true))



func set_show_xp(on: bool, announce: = false) -> void :
	show_xp = on
	if _xp_button != null:
		_xp_button.texture = _sprite("orb_xp_0" if show_xp else "orb_xp_2")
	if announce:
		xp_toggled.emit(show_xp)


func _build_globe() -> void :
	var ring: = Control.new()
	ring.position = GLOBE - Vector2(14, 14)
	ring.size = Vector2(28, 28)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect( func():
		ring.draw_circle(Vector2(14, 14), 13.0, Color(0.12, 0.1, 0.07))
		ring.draw_arc(Vector2(14, 14), 13.0, 0.0, TAU, 32, Color(0.42, 0.37, 0.28), 1.2, true))
	root.add_child(ring)
	preload("res://polished_ui.gd").tint(ring)
	var b: = TextureRect.new()
	b.texture = _sprite("worldmap_icon_0")
	b.position = GLOBE - Vector2(11, 11)
	b.size = Vector2(22, 22)
	b.tooltip_text = "World Map"
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(b)
	b.mouse_entered.connect( func(): b.texture = _sprite("worldmap_icon_1"))
	b.mouse_exited.connect( func(): b.texture = _sprite("worldmap_icon_0"))
	b.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			world_map_clicked.emit()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			world_map_menu.emit())



func _build_plugins() -> void :
	var ring: = Control.new()
	ring.position = PLUGINS - Vector2(16, 16)
	ring.size = Vector2(32, 32)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect( func():
		ring.draw_circle(Vector2(16, 16), 15.0, Color(0.12, 0.1, 0.07))
		ring.draw_arc(Vector2(16, 16), 15.0, 0.0, TAU, 32, Color(0.42, 0.37, 0.28), 1.2, true))
	root.add_child(ring)
	preload("res://polished_ui.gd").tint(ring)
	var b: = TextureRect.new()
	b.texture = _sprite("side_icons_11")
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.position = PLUGINS - Vector2(13, 13)
	b.size = Vector2(26, 26)
	b.tooltip_text = "Plugins"
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(b)
	b.mouse_entered.connect( func(): b.modulate = Color(1.35, 1.3, 1.2))
	b.mouse_exited.connect( func(): b.modulate = Color(1, 1, 1))
	b.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			plugins_clicked.emit())



func _build_boss() -> void :
	boss_button = Control.new()
	boss_button.position = BOSS - Vector2(12, 12)
	boss_button.size = Vector2(24, 24)
	boss_button.tooltip_text = "Boss Guide"
	boss_button.mouse_filter = Control.MOUSE_FILTER_STOP
	boss_button.draw.connect( func():
		boss_button.draw_circle(Vector2(12, 12), 11.0, Color(0.12, 0.1, 0.07))
		boss_button.draw_arc(Vector2(12, 12), 11.0, 0.0, TAU, 32, Color(0.42, 0.37, 0.28), 1.2, true))
	root.add_child(boss_button)
	var icon: = TextureRect.new()
	icon.texture = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/boss_guide.png")))
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = Vector2(2, 2)
	icon.size = Vector2(20, 20)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_button.add_child(icon)
	boss_button.mouse_entered.connect( func(): icon.modulate = Color(1.35, 1.3, 1.2))
	boss_button.mouse_exited.connect( func(): icon.modulate = Color(1, 1, 1))
	boss_button.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			boss_clicked.emit())



func set_boss_button(on: bool) -> void :
	boss_button.visible = on
	(_souls["holder"] as Control).position = SOULS_AT + (SOULS_ASIDE if on else Vector2.ZERO) - ORB_DISC



func _build_loot() -> void :
	loot_button = Control.new()
	loot_button.position = LOOT - Vector2(12, 12)
	loot_button.size = Vector2(24, 24)
	loot_button.tooltip_text = "Loot Tracker"
	loot_button.mouse_filter = Control.MOUSE_FILTER_STOP
	loot_button.draw.connect( func():
		loot_button.draw_circle(Vector2(12, 12), 11.0, Color(0.12, 0.1, 0.07))
		loot_button.draw_arc(Vector2(12, 12), 11.0, 0.0, TAU, 32, Color(0.42, 0.37, 0.28), 1.2, true))
	root.add_child(loot_button)
	dps_button = Control.new()
	dps_button.position = LOOT + Vector2(-37, -8)
	dps_button.size = Vector2(24, 24)
	dps_button.tooltip_text = "DPS Calculator"
	dps_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	dps_button.mouse_filter = Control.MOUSE_FILTER_STOP
	dps_button.draw.connect( func():
		dps_button.draw_circle(Vector2(12, 12), 11.0, Color(0.12, 0.1, 0.07))
		dps_button.draw_arc(Vector2(12, 12), 11.0, 0.0, TAU, 32, Color(0.55, 0.45, 0.28), 1.2, true))
	root.add_child(dps_button)
	var letters: = preload("res://osrs_window.gd").label("DPS", Rect2(0, 0, 24, 24), Color("ffcf50"), "b12")
	letters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letters.pivot_offset = Vector2(12, 12)
	letters.scale = Vector2(0.72, 0.85)
	letters.position.x = -2
	dps_button.add_child(letters)
	dps_button.mouse_entered.connect( func(): letters.modulate = Color(1.35, 1.3, 1.2))
	dps_button.mouse_exited.connect( func(): letters.modulate = Color.WHITE)
	dps_button.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			dps_clicked.emit())
	var icon: = TextureRect.new()
	icon.name = "Icon"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(2, 2)
	icon.size = Vector2(20, 20)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loot_button.add_child(icon)
	loot_button.mouse_entered.connect( func(): icon.modulate = Color(1.35, 1.3, 1.2))
	loot_button.mouse_exited.connect( func(): icon.modulate = Color(1, 1, 1))
	loot_button.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			loot_clicked.emit())


func set_spec_armed(armed: bool) -> void :
	if orbs.has("spec"):
		(orbs["spec"]["icon"] as TextureRect).modulate = Color(1.6, 1.4, 0.4) if armed else Color(1, 1, 1)


func set_spec_free(free: bool) -> void :
	if orbs.has("spec"):

		if free and _v_helm_icon == null:
			var ids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/sprites/_ids.json"))
			for sprite_name in ids:
				if int(ids[sprite_name]) == 5759:
					_v_helm_icon = _sprite(str(sprite_name).replace(",", "_"))
					break
		(orbs["spec"]["icon"] as TextureRect).texture = _v_helm_icon if free else _sprite("orb_icon_4")


func set_orb(name: String, value: int, maximum: int) -> void :
	if not orbs.has(name):
		return
	var o: Dictionary = orbs[name]
	var frac: = clampf(float(value) / maxf(float(maximum), 1.0), 0.0, 1.0)
	var circle_top: = ORB_DISC.y - 13.0
	var shown: = 26.0 * frac
	var clip: Control = o["clip"]
	clip.position = Vector2(ORB_DISC.x - 13.0, circle_top + 26.0 - shown)
	clip.size = Vector2(26.0, shown)
	(o["fill"] as TextureRect).position = Vector2(0, - (26.0 - shown))
	(o["label"] as Label).text = str(value)


var _hp_filler: = 1
var _hp_hover: = false




func on_buffs(msg: Dictionary) -> void :
	if not orbs.has("hp"):
		return
	_hp_filler = int(msg.get("o", 1))
	(orbs["hp"]["fill"] as TextureRect).texture = _sprite("orb_filler_%d" % _hp_filler)
	_hp_frame()



func _hp_frame() -> void :
	if orbs.has("hp"):
		(orbs["hp"]["frame"] as TextureRect).texture = _sprite("orb_frame_%d" % (1 if _hp_hover and _hp_filler != 1 else 0))


var _map_t: = 0.0


func _process(delta: float) -> void :
	if _cursor_badge.visible:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_cursor_badge.hide()
		else:
			_place_cursor_mode()
			_cursor_time = fmod(_cursor_time + delta, 1.65)
			var t: = _cursor_time / 1.65
			_cursor_ring.scale = Vector2.ONE * (1.0 + 0.5 * t)
			_cursor_ring.modulate.a = 0.85 * sin(PI * t)
			_cursor_badge.self_modulate = Color.WHITE.lerp(Color("ffce87"), 0.35 * (1.0 + cos(TAU * t)))
	if player == null or main_cam == null or mini_cam == null:
		return
	var p: Vector3 = player.global_position
	var fwd: = - main_cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.001:
		fwd = Vector3(0, 0, -1)
	fwd = fwd.normalized()
	_bake_step(delta)
	var want: = _want_flat()
	if want != _flat_on:
		_flat_on = want
		map_rect.texture = flat_sub.get_texture() if want else sub.get_texture()
		_last_pose = Vector4.INF
	_map_t -= delta
	_still += delta
	if _map_t <= 0.0:
		_map_t = 1.0 / MAP_HZ
		if _flat_on:
			_here = Vector2(p.x, - p.z)
			flat.queue_redraw()
			flat_sub.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			var pose: = Vector4(p.x, p.z, atan2(fwd.x, - fwd.z), map_tiles)
			if not pose.is_equal_approx(_last_pose) or _still >= 1.0:
				_last_pose = pose
				_still = 0.0
				_web_map_env()
				sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _flat_on:
		flat.rotation = - atan2(fwd.x, - fwd.z)
	mini_cam.look_at_from_position(p + Vector3(0, 40, 0), p, fwd)
	mini_cam.cull_mask = _map_mask(int(player.get("level")))
	compass.rotation = - atan2(fwd.x, - fwd.z)
	if coords.visible:
		coords.text = coords_text()
	dots.queue_redraw()


func set_walk_mode(walking: bool) -> void :
	walk_mode = walking
	if orbs.has("run"):
		(orbs["run"]["icon"] as TextureRect).texture = _sprite("orb_icon_2" if walk_mode else "orb_icon_3")

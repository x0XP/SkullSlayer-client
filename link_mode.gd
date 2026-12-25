extends Node3D









const UiStyle: = preload("res://ui_style.gd")
const Binds: = preload("res://binds.gd")
const RADIUS: = 40.0
const REDRAW: = 0.25
const POLE: = 3.0
const GREEN: = Color(0.35, 0.95, 0.4)
const AMBER: = Color(1.0, 0.7, 0.2)
const WHITE: = Color(0.92, 0.92, 0.92)
const BLUE: = Color(0.35, 0.7, 1.0)
const CYAN: = Color(0.3, 1.0, 1.0)
const RED: = Color(1.0, 0.3, 0.25)
const OFF_LEVEL: = -2

var main: Node3D
var on: = false
var hand: = {}
var off: = {}
var pending: = ""
var _mesh: = ImmediateMesh.new()
var _pts: = PackedVector3Array()
var _cols: = PackedColorArray()
var _banner: Label
var _wait: = 0.0


func _ready() -> void :
	var mi: = MeshInstance3D.new()
	mi.mesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mi.material_override = mat
	add_child(mi)
	_banner = UiStyle.label("", "label", UiStyle.GOLD)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.position.y = 64
	_banner.visible = false
	main.hud_layer.add_child(_banner)



func key() -> void :
	if not main.is_admin:
		return
	if on and pending != "":
		main.net.send_line("link here")
		return
	on = not on
	if on:
		main.net.send_line("link list")
	_rebuild()
	_show_banner()



func cancel() -> bool:
	if not on or pending == "":
		return false
	main.net.send_line("link cancel")
	return true




func drop() -> void :
	if not main.is_admin or not on or pending != "":
		return
	main.net.send_line("link drop")



func _ahead() -> Vector2i:
	var me: Vector2 = main.player.pos
	var yaw: float = main.player.cam_yaw
	return Vector2i(floori(me.x - sin(yaw)), floori( - me.y + cos(yaw)))



func add() -> void :
	if not main.is_admin or not on or pending != "":
		return
	var at: = _ahead()
	main.net.send_line("link add %d %d %d" % [at.x, at.y, int(main.player.level)])



func remove_added(x: int, z: int, level: int, option: String) -> void :
	main.net.send_line("link del %d %d %d %s" % [x, z, level, option])





func free_ahead(block: = false) -> void :
	if not main.is_admin or not on or pending != "":
		return
	var at: = _ahead()
	main.net.send_line("link %s %d %d %d" % ["block" if block else "free", at.x, at.y, int(main.player.level)])
	_wait = 0.0



func _on_landing() -> bool:
	if main.player == null:
		return false
	var me: Vector2 = main.player.pos
	var tx: = floori(me.x)
	var tz: = floori( - me.y)
	for k in hand:
		for d in hand[k]:
			if int(d[1]) == tx and int(d[2]) == tz and int(d[3]) == int(main.player.level):
				return true
	return false




func guessed(k: String) -> bool:
	return main.climbs.has(k) and bool(main.climbs[k].get("link", false)) and not off.has(k)



func is_off(x: int, z: int, level: int, option: String) -> bool:
	return option in off.get("%d,%d,%d" % [x, z, level], [])




func guess_rows(x: int, z: int, level: int, option: String) -> Array:
	if is_off(x, z, level, option):
		return [["Restore guess: " + option, func(): remove_added(x, z, level, option)]]
	if guessed("%d,%d,%d" % [x, z, level]) and option.begins_with("Climb"):
		return [["Unlink guess: " + option, func(): remove_added(x, z, level, option)]]
	return []



func is_set(x: int, z: int, level: int, option: String) -> bool:
	for d in hand.get("%d,%d,%d" % [x, z, level], []):
		if String(d[0]) == option:
			return true
	return false



func pick(x: int, z: int, level: int, option: String) -> void :
	main.net.send_line("link from %d %d %d %s" % [x, z, level, option])



static func climb_op(dir: int) -> String:
	match dir:
		2: return "Top-floor"
		-2: return "Bottom-floor"
		-1: return "Climb-down"
	return "Climb-up"


func on_links(msg: Dictionary) -> void :
	hand = {}
	off = {}
	var added: = {}
	for r in msg.get("l", []):
		var k: = "%d,%d,%d" % [int(r[0]), int(r[1]), int(r[2])]
		if int(r[6]) == OFF_LEVEL:
			if not off.has(k):
				off[k] = []
			off[k].append(String(r[3]))
			continue
		if not hand.has(k):
			hand[k] = []
		hand[k].append([String(r[3]), int(r[4]), int(r[5]), int(r[6])])
		if r.size() > 7:
			added["%s,%s" % [k, String(r[3])]] = {"x": int(r[0]), "z": int(r[1]), "level": int(r[2]), "op": String(r[3]), "name": String(r[7])}
	main.interact.added = added
	if msg.has("p"):
		pending = String(msg["p"])
	_rebuild()
	_show_banner()


func _show_banner() -> void :
	_banner.visible = on
	if pending != "":
		_banner.text = "Linking %s: stand on the landing tile and press %s. Esc cancels." % [pending, Binds.key_name("i:link")]
	elif _on_landing():
		_banner.text = "A link lands here: %s removes it. %s turns link mode off." % [Binds.key_name("i:link_drop"), Binds.key_name("i:link")]
	else:
		_banner.text = "Link mode: pick \"Link\" on a ladder or entrance. Orange tile: %s adds one, %s frees it, %s blocks it. %s: off." % [Binds.key_name("i:link_add"), Binds.key_name("i:link_free"), Binds.key_name("i:link_block"), Binds.key_name("i:link")]

	_banner.autowrap_mode = TextServer.AUTOWRAP_OFF
	_banner.custom_minimum_size.x = 0.0
	_banner.reset_size()
	var room: float = get_viewport().get_visible_rect().size.x - 32.0
	if _banner.size.x > room:
		_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_banner.custom_minimum_size.x = room
		_banner.size.x = room
		_banner.reset_size()
	_banner.position.x = (room + 32.0 - _banner.size.x) / 2.0


func _process(delta: float) -> void :
	if not on:
		return
	_wait -= delta
	if _wait <= 0.0:
		_rebuild()
		_show_banner()


func _rebuild() -> void :
	_wait = REDRAW
	_mesh.clear_surfaces()
	if not on or main.player == null:
		return
	var me: Vector2 = main.player.pos
	var lv: int = main.player.level
	_pts.clear()
	_cols.clear()
	var drawn: = {}
	for k in main.climbs:
		var kp: = String(k).split(",")
		if int(kp[2]) != lv:
			continue
		var c: Dictionary = main.climbs[k]
		var cx: = float(kp[0]) + float(c["w"]) / 2.0
		var cz: = float(kp[1]) + float(c["l"]) / 2.0
		if Vector2(cx, - cz).distance_to(me) > RADIUS:
			continue
		drawn[k] = true
		_marker(cx, cz, GREEN if hand.has(k) else (AMBER if guessed(k) else WHITE))
	for k in hand:
		var kp: = String(k).split(",")
		var sx: = float(kp[0]) + 0.5
		var sz: = float(kp[1]) + 0.5
		if int(kp[2]) != lv or Vector2(sx, - sz).distance_to(me) > RADIUS:
			continue
		if not drawn.has(k):
			_marker(sx, sz, GREEN)
		for d in hand[k]:
			if int(d[3]) != lv:
				continue
			var top: = Vector3(sx, main.player.height_at(sx, sz) + POLE, - sz)
			var land: = _tile_square(int(d[1]), int(d[2]), GREEN)
			_line(top, land, GREEN)
	for t in main.player.freed:
		if t.z == lv and Vector2(t.x + 0.5, - (t.y + 0.5)).distance_to(me) <= RADIUS:
			_tile_square(t.x, t.y, CYAN)
	for t in main.player.blocked:
		if t.z == lv and Vector2(t.x + 0.5, - (t.y + 0.5)).distance_to(me) <= RADIUS:
			_tile_square(t.x, t.y, RED)
	if pending != "":
		_tile_square(floori(me.x), floori( - me.y), BLUE)
	else:
		_tile_square(_ahead().x, _ahead().y, AMBER)
	if _pts.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in _pts.size():
		_mesh.surface_set_color(_cols[i])
		_mesh.surface_add_vertex(_pts[i])
	_mesh.surface_end()



func _marker(east: float, north: float, col: Color) -> void :
	var h: float = main.player.height_at(east, north)
	var top: = Vector3(east, h + POLE, - north)
	_line(Vector3(east, h, - north), top, col)
	var r: = 0.35
	var pts: = [top + Vector3(r, 0, 0), top + Vector3(0, r, 0), top + Vector3( - r, 0, 0), top + Vector3(0, - r, 0)]
	for i in 4:
		_line(pts[i], pts[(i + 1) % 4], col)



func _tile_square(x: int, z: int, col: Color) -> Vector3:
	var pts: = []
	for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var e: float = x + c.x
		var n: float = z + c.y
		pts.append(Vector3(e, main.player.height_at(e, n) + 0.05, - n))
	for i in 4:
		_line(pts[i], pts[(i + 1) % 4], col)
	return Vector3(x + 0.5, main.player.height_at(x + 0.5, z + 0.5) + 0.05, - (z + 0.5))


func _line(a: Vector3, b: Vector3, col: Color) -> void :
	_pts.append(a)
	_pts.append(b)
	_cols.append(col)
	_cols.append(col)

extends Node3D




const QuestHelper: = preload("res://quest_helper.gd")
const AHEAD: = 32
const FADE: = 10
const OFF_ROUTE: = 6.0
const ASK_EVERY: = 4.0
const ARRIVED: = 1.6
const ARROW_Y: = 2.2

var player: Node3D
var send: Callable = func(_line: String): pass
var shown: Callable = func(): return true

var goal: = Vector2i(-1, -1)
var level: = 0
var corners: Array = []
var _tiles: Array[Vector2i] = []
var _at: = 0
var _drawn_at: = -1
var _ask_in: = 0.0
var _clock: = 0.0
var _arrow: Node3D
var _trail: MeshInstance3D


func _ready() -> void :
	_arrow = QuestHelper.make_arrow()
	_arrow.visible = false
	add_child(_arrow)
	_trail = MeshInstance3D.new()
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.material_override = mat
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)


func active() -> bool:
	return goal.x >= 0



func set_goal(x: int, north: int) -> void :
	goal = Vector2i(x, north)
	corners = []
	_tiles.clear()
	_drawn_at = -1
	_ask_in = ASK_EVERY
	send.call("waypoint %d %d" % [x, north])


func clear() -> void :
	if active():
		send.call("waypoint off")
	goal = Vector2i(-1, -1)
	corners = []
	_tiles.clear()
	_trail.mesh = null
	_arrow.visible = false



func on_route(m: Dictionary) -> void :
	if not active() or Vector2i(int(m["x"]), int(m["y"])) != goal:
		return
	level = int(m.get("lv", 0))
	corners = m.get("path", [])
	_tiles.clear()
	for i in corners.size():
		var c: = Vector2i(int(corners[i][0]), int(corners[i][1]))
		if _tiles.is_empty():
			_tiles.append(c)
			continue
		var from: Vector2i = _tiles[_tiles.size() - 1]
		var d: = c - from
		var n: = maxi(absi(d.x), absi(d.y))
		var s: = Vector2i(signi(d.x), signi(d.y))
		for k in n:
			_tiles.append(from + s * (k + 1))
	_at = 0
	_drawn_at = -1


func _me() -> Vector2:
	return Vector2(player.global_position.x, - player.global_position.z)


func _here() -> bool:
	return active() and player != null and shown.call() and int(player.get("level")) == level


func _process(delta: float) -> void :
	_clock += delta
	if not _here():
		_arrow.visible = false
		_trail.visible = false
		return
	var me: = _me()
	if me.distance_to(Vector2(goal) + Vector2(0.5, 0.5)) < ARRIVED:
		clear()
		return
	_arrow.visible = true
	_arrow.global_position = Vector3(goal.x + 0.5, player.height_at(goal.x + 0.5, goal.y + 0.5, level) + ARROW_Y + sin(_clock * 3.5) * 0.14, - (goal.y + 0.5))
	_arrow.rotation.y = _clock * 1.5
	_trail.visible = true
	if _tiles.is_empty():
		return
	var best: = INF
	for i in range(maxi(0, _at - 4), mini(_tiles.size(), _at + AHEAD)):
		var d: = me.distance_to(Vector2(_tiles[i]) + Vector2(0.5, 0.5))
		if d < best:
			best = d
			_at = i
	_ask_in -= delta
	if best > OFF_ROUTE and _ask_in <= 0.0:
		_ask_in = ASK_EVERY
		send.call("waypoint %d %d" % [goal.x, goal.y])
	if _at != _drawn_at or fmod(_clock, 1.0) < delta:
		_drawn_at = _at
		_draw_trail()



func _draw_trail() -> void :
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: = false
	for i in range(_at + 1, mini(_tiles.size(), _at + 1 + AHEAD)):
		var fade: = clampf(float(_at + AHEAD - i) / FADE, 0.0, 1.0)
		var c: = Vector2(_tiles[i]) + Vector2(0.5, 0.5)
		_quad(st, c, 0.17, Color(0, 0, 0, 0.7 * fade))
		_quad(st, c, 0.12, Color(1, 1, 0, 0.95 * fade))
		any = true
	_trail.mesh = st.commit() if any else null


func _quad(st: SurfaceTool, c: Vector2, r: float, col: Color) -> void :
	var vs: Array[Vector3] = []
	for q in [Vector2( - r, - r), Vector2(r, - r), Vector2(r, r), Vector2( - r, r)]:
		var p: Vector2 = c + q
		vs.append(Vector3(p.x, player.height_at(p.x, p.y, level) + 0.05, - p.y))
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.add_vertex(vs[k])



func minimap_target() -> Variant:
	if not _here():
		return null
	return Vector3(goal.x + 0.5, player.global_position.y, - (goal.y + 0.5))



func minimap_line() -> PackedVector2Array:
	var out: = PackedVector2Array()
	if not _here():
		return out
	out.append(_me())
	for i in range(_at + 1, mini(_tiles.size(), _at + 40)):
		out.append(Vector2(_tiles[i]) + Vector2(0.5, 0.5))
	return out

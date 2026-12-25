extends SubViewportContainer






const NpcPack: = preload("res://npc_pack.gd")
const Character: = preload("res://character.gd")
const GOBLIN: = [580, 581, 582, 583]
const TOP_PART: = 0.45
const NEUTRAL: = [588, 589, 590, 591]

static var _pack: NpcPack
static var _expressions: = {}

var _vp: SubViewport
var _cam: Camera3D
var _head: Node3D
var _rs: = Vector3.ONE
var _top_only: = false



func _ready() -> void :
	var box: = AABB()
	var first: = true
	for mi in _head.find_children("*", "MeshInstance3D", true, false):

		var raw: AABB = (mi as MeshInstance3D).get_aabb()
		var lo: = Vector3(raw.position.x, - raw.end.y, - raw.end.z) * _rs
		var b: = (mi as MeshInstance3D).global_transform * AABB(lo, raw.size * _rs)
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	_cam.size = maxf(box.size.y, box.size.x) * 1.08
	var centre: = box.get_center()

	if _top_only and box.size.y * TOP_PART > maxf(box.size.x, box.size.z):
		_cam.size = minf(box.size.y * TOP_PART, maxf(box.size.x, box.size.z)) * 1.08
		centre.y = box.end.y - _cam.size * 0.5
	_cam.position = Vector3(centre.x, centre.y, centre.z + 10.0)
	_cam.look_at(centre)



static func make(type_id: int, mesanim: int, lines: int, px: int, face_left: = false, worn: Array = [], look: Array = []) -> Control:
	if _pack == null:
		_pack = NpcPack.shared()
		var raw: = _pack.expressions_json()
		if raw != "":
			var parsed = JSON.parse_string(raw)
			if parsed is Dictionary:
				_expressions = parsed
	if not _pack.ok or (type_id != -2 and not _pack.has_head(type_id)):
		return null
	var built: Array = _pack.build_player_head(worn, look) if type_id == -2 else _pack.build_head(type_id)
	if built.is_empty():
		return null
	var key: = "head:%d" % type_id
	if type_id == -2:
		key += ":%s:%s" % [worn.map( func(e): return int(e[0]) if e is Array and not e.is_empty() else -1), look]
	var c: = Character.new()
	if not c.load_from_data(key, built[0], built[1]):
		c.free()
		return null
	var seqs: Array = _expressions.get(str(mesanim), NEUTRAL)
	var seq: = str(int(seqs[clampi(lines, 1, 4) - 1]))
	if not _expressions.has(str(mesanim)) and c.anims.has(str(mesanim)):
		seq = str(mesanim)
	var view: = new()
	var rs: Array = built[0]["rs"]
	view._rs = Vector3(float(rs[0]), float(rs[1]), float(rs[2]))
	var fallback: = GOBLIN if c.anims.has(str(GOBLIN[0])) else NEUTRAL
	view._build(c, seq if c.anims.has(seq) else str(fallback[clampi(lines, 1, 4) - 1]), px, face_left)
	return view




static func prepare(type_id: int) -> void :
	var pack: NpcPack = NpcPack.shared()
	if not pack.ok:
		return
	if pack.has_head(type_id) and not pack.build_head(type_id).is_empty():
		return
	if pack.has(type_id):
		pack.build(type_id)



static func make_body(type_id: int, px: int) -> Control:
	if _pack == null:
		make(-3, -1, 1, 1)
	if not _pack.ok or not _pack.has(type_id):
		return null
	var built: Array = _pack.build(type_id)
	if built.is_empty():
		return null
	var c: = Character.new()
	if not c.load_from_data("npcpack:%d" % type_id, built[0], built[1]):
		c.free()
		return null
	var view: = new()
	var rs: Array = built[0].get("rs", [1.0, 1.0, 1.0])
	view._rs = Vector3(float(rs[0]), float(rs[1]), float(rs[2]))
	view._top_only = true
	view._build(c, "ready", px, false)
	return view


func _build(c: Node3D, seq: String, px: int, face_left: bool) -> void :
	stretch = true
	size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.size = Vector2i(px * 2, px * 2)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var pivot: = Node3D.new()
	_vp.add_child(pivot)
	pivot.add_child(c)
	pivot.rotation.y = deg_to_rad(-18.0 if face_left else 18.0)
	if c.anims.has(seq):
		c.play(seq)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_head = c
	var light: = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -25, 0)
	_vp.add_child(light)
	var env: = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.75)
	_vp.add_child(env)

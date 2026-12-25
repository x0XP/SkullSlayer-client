extends Node3D







const Mods: = preload("res://mods.gd")
const MOD: = "mod_hunter"
const SHOW_RANGE: = 26.0
const LIFT: = 0.9
const SIZE: = 0.32
const LIFE: = 60.0
const PIT_LIFE: = 120.0
const PIT_SET: = 19228

var main: Node
var _state: = {}
var _traps: = {}
var _shader: Shader
var mine: = {}


func _ready() -> void :
	_shader = Shader.new()
	_shader.code = preload("res://resource_timers.gd").PIE
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://hunter_traps.json"))
	if data is Dictionary:
		for k in data:
			for id in data[k]:
				_state[int(id)] = String(k)



func on_loc(msg: Dictionary) -> void :
	var now: = Time.get_ticks_msec() / 1000.0
	for r in msg.get("list", []):
		var key: = "%d,%d,%d" % [int(r[0]), int(r[1]), int(r[2])]
		var id: = int(r[3])
		var shown: = int(r[4]) != 0
		var t: Dictionary = _traps.get(key, {})
		if not shown or not _state.has(id):
			if not t.is_empty() and ( not shown and int(t["id"]) == id or shown):
				(t["node"] as Node3D).queue_free()
				_traps.erase(key)
			continue
		if t.is_empty():
			t = _build()
			_traps[key] = t
		if int(t.get("id", -1)) != id:
			t["id"] = id
			t["since"] = now



func on_mine(msg: Dictionary) -> void :
	mine = {}
	for k in msg.get("list", []):
		mine[str(k)] = true


func clear() -> void :
	for k in _traps:
		(_traps[k]["node"] as Node3D).queue_free()
	_traps.clear()


func _build() -> Dictionary:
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
	add_child(node)
	return {"id": -1, "since": 0.0, "node": node, "pie": mat}


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main.side != null else Mods.defaults().get(key)


func state_of(id: int) -> String:
	return str(_state.get(id, ""))


func _process(_delta: float) -> void :
	if _traps.is_empty() or main == null or main.player == null:
		return
	var on: bool = Mods.on(main.side, MOD)
	var now: = Time.get_ticks_msec() / 1000.0
	var me: Vector2 = main.player.pos
	for key in _traps:
		var t: Dictionary = _traps[key]
		var p: = String(key).split(",")
		var x: = float(p[0]) + 0.5
		var z: = float(p[1]) + 0.5
		var level: = int(p[2])
		var node: Node3D = t["node"]
		node.visible = on and mine.has(key) and level == int(main.player.level) and Vector2(x, - z).distance_to(me) <= SHOW_RANGE
		if not node.visible:
			continue
		node.position = Vector3(x, main.player.height_at(x, z, level) + LIFT, - z)
		var st: = state_of(int(t["id"]))
		var frac: = 1.0
		if st == "open":
			var life: = PIT_LIFE if int(t["id"]) == PIT_SET else LIFE
			frac = clampf(1.0 - (now - float(t["since"])) / life, 0.0, 1.0)
		var col: = Color.from_string(str(_val({"open": "hu_open", "full": "hu_full", "empty": "hu_empty", "trans": "hu_trans"}.get(st, "hu_open"))), Color.YELLOW)
		(t["pie"] as ShaderMaterial).set_shader_parameter("frac", frac)
		(t["pie"] as ShaderMaterial).set_shader_parameter("col", col)

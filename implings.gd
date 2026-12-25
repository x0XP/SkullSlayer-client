extends Node3D







const Mods: = preload("res://mods.gd")
const Highlights: = preload("res://highlights.gd")
const MOD: = "mod_implings"

const TYPES: = {1: "Baby", 2: "Young", 3: "Gourmet", 4: "Earth", 5: "Essence", 6: "Eclectic", 7: "Nature", 8: "Magpie", 9: "Ninja", 10: "Dragon", 11: "Lucky", 12: "Crystal"}
const PURO: = Rect2(2560, 4288, 64, 64)
const SPAWN_RANGE: = 32.0

const SPAWNS: = [
	[1, 2563, 4291], [1, 2563, 4348], [1, 2568, 4323], [1, 2571, 4305], [1, 2571, 4337], [1, 2581, 4300], 
	[1, 2584, 4344], [1, 2596, 4296], [1, 2609, 4339], [1, 2610, 4304], [1, 2615, 4322], [1, 2620, 4291], 
	[1, 2620, 4348], [2, 2564, 4321], [2, 2574, 4321], [2, 2574, 4331], [2, 2587, 4300], [2, 2590, 4348], 
	[2, 2592, 4291], [2, 2595, 4343], [2, 2612, 4309], [2, 2612, 4327], [2, 2619, 4322], [3, 2568, 4296], 
	[3, 2568, 4327], [3, 2574, 4311], [3, 2580, 4343], [3, 2585, 4296], [3, 2597, 4293], [3, 2602, 4346], 
	[3, 2609, 4317], [3, 2615, 4298], [3, 2615, 4342], [3, 2618, 4321], [4, 2568, 4317], [4, 2570, 4330], 
	[4, 2574, 4305], [4, 2587, 4342], [4, 2590, 4298], [4, 2598, 4340], [4, 2611, 4334], [4, 2612, 4310], 
	[5, 2574, 4317], [5, 2576, 4337], [5, 2585, 4298], [5, 2601, 4343], [5, 2612, 4318], [6, 2567, 4319], 
	[6, 2591, 4295], [6, 2591, 4340], [6, 2615, 4326], 
]

var main: Node
var _lit: = {}
var _seen: = {}
var _spawn_marks: Array = []
var _tick: = 0.0


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)



static func type_of(id: int) -> int:
	if id >= 1635 and id <= 1644:
		return id - 1634
	if id >= 1645 and id <= 1654:
		return id - 1644
	if id == 7233 or id == 7302:
		return 11
	if id >= 8741 and id <= 8757:
		return 12
	return 0


func mode(t: int) -> int:
	return int(_val("imp_mode_%d" % t)) if Mods.on(main.side, MOD) else 0


func colour(t: int) -> Color:
	return Color.from_string(str(_val("imp_col_%d" % t)), Color.WHITE)



func dot_colour(e: Dictionary) -> Variant:
	var t: = type_of(int(e.get("id", 0)))
	return colour(t) if t > 0 and mode(t) > 0 else null



func dot_name(e: Dictionary) -> String:
	var t: = type_of(int(e.get("id", 0)))
	return TYPES[t] if t > 0 and mode(t) > 0 and bool(_val("imp_minimap_names")) else ""


func _process(delta: float) -> void :
	_tick += delta
	if _tick < 0.25 or main == null or main.npcs == null:
		return
	_tick = 0.0
	var now: = {}
	for key in main.npcs.npcs:
		var e: Dictionary = main.npcs.npcs[key]
		var t: = type_of(int(e.get("id", 0)))
		if t == 0:
			continue
		var m: = mode(t)
		if m == 2 and not _seen.has(key) and main.chat != null:
			main.chat.add_message("%s impling is in the area" % TYPES[t])
		now[key] = true
		var v = e.get("visual")
		if m == 0 or not is_instance_valid(v):
			_unlight(key, v)
			continue
		Highlights.of(main).light("implings", key, {"glow": colour(t), "minimap": colour(t), "minimap_name": TYPES[t] if bool(_val("imp_minimap_names")) else ""})
		var name: Label3D = _lit.get(key)
		if name == null:
			name = _label()
			(e["node"] as Node3D).add_child(name)
			_lit[key] = name
		name.text = "%s impling" % TYPES[t]
		name.modulate = colour(t)
	for key in _lit.keys():
		if not now.has(key):
			_unlight(key, null)
	_seen = now
	_spawns()


func _unlight(key, _v) -> void :
	if _lit.has(key):
		Highlights.of(main).clear("implings", key)
	var name = _lit.get(key)
	if is_instance_valid(name):
		name.queue_free()
	_lit.erase(key)


func _label() -> Label3D:
	var l: = Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.004
	l.font_size = 32
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.95)
	l.position = Vector3(0, 1.4, 0)
	return l



func _spawns() -> void :
	var me: Vector2 = main.player.pos if main.player != null else Vector2(-1, -1)
	var here: = Vector2(me.x, - me.y)
	var show: bool = Mods.on(main.side, MOD) and bool(_val("imp_spawns")) and PURO.has_point(here) and int(main.player.level) == 0
	if show and _spawn_marks.is_empty():
		for s in SPAWNS:
			var mark: = Node3D.new()
			var tile: = MeshInstance3D.new()
			var quad: = PlaneMesh.new()
			quad.size = Vector2(0.95, 0.95)
			var mat: = StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.no_depth_test = true
			quad.material = mat
			tile.mesh = quad
			mark.add_child(tile)
			var name: = _label()
			name.position = Vector3(0, 0.3, 0)
			name.text = TYPES[int(s[0])]
			mark.add_child(name)
			add_child(mark)
			_spawn_marks.append([int(s[0]), mark, mat, name, Vector2(float(s[1]) + 0.5, float(s[2]) + 0.5)])
	for m in _spawn_marks:
		var p: Vector2 = m[4]
		var on: bool = show and mode(int(m[0])) > 0 and p.distance_to(here) < SPAWN_RANGE
		(m[1] as Node3D).visible = on
		if on:
			var c: = Color.from_string(str(_val("imp_spawn_col")), Color.WHITE)
			(m[1] as Node3D).position = Vector3(p.x, main.player.height_at(p.x, p.y, 0) + 0.05, - p.y)
			(m[2] as StandardMaterial3D).albedo_color = Color(c, 0.35)
			(m[3] as Label3D).modulate = c

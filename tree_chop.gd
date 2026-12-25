extends RefCounted





const CHOP_SOUND: = 2735
const FALL_SOUND: = 2734
const TILT: = 0.07
const SECONDS: = 0.6
const HATCHETS: = [1351, 1349, 1353, 1361, 1355, 1357, 1359, 6739]
const CHIP_COLOURS: = [Color(0.55, 0.38, 0.2), Color(0.42, 0.28, 0.14), Color(0.68, 0.5, 0.3)]

var main: Node3D
var _rocking: = {}


func _init(game: Node3D) -> void :
	main = game



func wielding_hatchet() -> bool:
	var worn: Array = main.items_ui.worn_items if main.items_ui != null else []
	return worn.size() > 3 and HATCHETS.has(int(worn[3][0]))



func on_chop(e: Array) -> void :
	var key: = "%d,%d,0" % [int(e[1]), int(e[2])]
	var r = main.resources.get(key)
	if r == null or r["depleted"] or r.get("gone", false):
		return
	var box: = _world_box(r["a"])
	if box.size == Vector3.ZERO:
		return
	var yaw: = float(e[4])
	var away: = Vector3(sin(yaw), 0.0, - cos(yaw))
	var base: = Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var at: = base + Vector3(0.0, minf(1.1, box.size.y * 0.4), 0.0) - away * 0.45
	if main.sfx != null:
		main.sfx.play_at(CHOP_SOUND, at, -3.0)
	_chips(at, - away, 7, 0.9)
	_rock(key, r["a"], base, Vector3.UP.cross(away))



func on_fall(key: String) -> void :
	var r = main.resources.get(key)
	if r == null:
		return
	var box: = _world_box(r["a"])
	if box.size == Vector3.ZERO:
		return
	var at: = box.get_center()
	if main.sfx != null:
		main.sfx.play_at(FALL_SOUND, at, 0.0)
	_chips(Vector3(at.x, box.position.y + 0.8, at.z), Vector3.ZERO, 12, 1.6)


func _world_box(meshes: Array) -> AABB:
	var box: = AABB()
	var first: = true
	for m in meshes:
		if not is_instance_valid(m):
			continue
		var mi: = m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box



func _rock(key: String, meshes: Array, base: Vector3, axis: Vector3) -> void :
	if axis.length() < 0.01:
		return
	axis = axis.normalized()
	if _rocking.has(key):
		(_rocking[key] as Tween).kill()
		_settle(meshes)
	for m in meshes:
		if is_instance_valid(m) and not (m as MeshInstance3D).has_meta("chop_home"):
			(m as MeshInstance3D).set_meta("chop_home", (m as MeshInstance3D).global_transform)
			preload("res://map_batch.gd").touch(m)
	var tw: Tween = main.get_tree().create_tween()
	_rocking[key] = tw
	tw.tween_method(_lean.bind(meshes, base, axis), 0.0, 1.0, SECONDS)
	tw.tween_callback( func():
		_settle(meshes)
		_rocking.erase(key))


func _lean(t: float, meshes: Array, base: Vector3, axis: Vector3) -> void :
	var turn: = Transform3D(Basis(axis, TILT * sin(t * TAU * 2.2) * (1.0 - t) * (1.0 - t)), Vector3.ZERO)
	var about: = Transform3D(Basis.IDENTITY, base) * turn * Transform3D(Basis.IDENTITY, - base)
	for m in meshes:
		var mi: = m as MeshInstance3D
		if is_instance_valid(mi) and mi.has_meta("chop_home"):
			mi.global_transform = about * (mi.get_meta("chop_home") as Transform3D)


func _settle(meshes: Array) -> void :
	for m in meshes:
		var mi: = m as MeshInstance3D
		if is_instance_valid(mi) and mi.has_meta("chop_home"):
			mi.global_transform = mi.get_meta("chop_home")
			mi.remove_meta("chop_home")
			preload("res://map_batch.gd").touch(mi)



func _chips(at: Vector3, dir: Vector3, count: int, spread: float) -> void :
	if main.player != null and main.player.position.distance_to(at) > 40.0:
		return
	var rng: = RandomNumberGenerator.new()
	rng.randomize()
	for i in count:
		var m: = MeshInstance3D.new()
		var box: = BoxMesh.new()
		box.size = Vector3(0.08, 0.03, 0.14)
		m.mesh = box
		var mat: = StandardMaterial3D.new()
		mat.albedo_color = CHIP_COLOURS[rng.randi() % CHIP_COLOURS.size()]
		mat.roughness = 1.0
		m.material_override = mat
		main.add_child(m)
		m.global_position = at
		m.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		var d: = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		d = (d * 0.5 + dir).normalized() if dir != Vector3.ZERO else d.normalized()
		var land: = at + d * rng.randf_range(0.3, 1.0) * spread
		var peak: = at + d * rng.randf_range(0.2, 0.6) * spread + Vector3(0.0, rng.randf_range(0.35, 0.8), 0.0)
		var tw: = m.create_tween()
		tw.tween_property(m, "global_position", peak, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "global_position", Vector3(land.x, at.y - 0.9, land.z), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(m, "scale", Vector3.ZERO, 0.12).set_delay(0.2)
		tw.tween_callback(m.queue_free)

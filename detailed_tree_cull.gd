extends Node3D


static var enabled: = true
var rows: Array = []
var _wait: = 0.0
var _previous: = Vector3.INF
var _distance: = -1.0
var _enabled: = true
var _transform: = Transform3D()


static func prepare(roots: Dictionary) -> void :
	if DisplayServer.get_name() == "headless":
		return
	for square in roots.values():
		for node in square.find_children("proctree_*", "MultiMeshInstance3D", true, false):
			var mm: MultiMesh = node.multimesh
			if mm == null or mm.instance_count == 0: continue
			var positions: = PackedVector3Array()
			for i in mm.instance_count:
				positions.append(mm.get_instance_transform(i).origin)
			node.set_meta("tree_cull_data", [mm.buffer, positions])
			mm.custom_aabb = mm.get_aabb()

static func attach(square: Node3D) -> Node3D:
	var host: = new()
	square.add_child(host)
	for node in square.find_children("proctree_*", "MultiMeshInstance3D", true, false):
		if node.has_meta("tree_cull_data"):
			var data: Array = node.get_meta("tree_cull_data")
			host.rows.append({"node": node, "buffer": data[0], "positions": data[1], "selection": [-1]})
			node.remove_meta("tree_cull_data")
	if host.rows.is_empty():
		host.queue_free()
	return host

func _process(delta: float) -> void :
	var camera: = get_viewport().get_camera_3d()
	if camera == null: return
	var at: = camera.global_position
	var distance: = float(preload("res://proc_trees.gd").distance)
	_wait -= delta

	if _wait > 0.0 and at.distance_squared_to(_previous) < 1.0 and distance == _distance and enabled == _enabled and global_transform == _transform:
		return
	_wait = 0.1
	_previous = at
	_distance = distance
	_enabled = enabled
	_transform = global_transform
	for row in rows:
		var node: MultiMeshInstance3D = row.node
		if not is_instance_valid(node): continue
		var picked: Array = []
		var radius_squared: = pow(distance + 2.0, 2)
		for i in row.positions.size():
			var position: Vector3 = node.global_transform * row.positions[i]
			if not enabled or (distance > 0.0 and at.distance_squared_to(position) < radius_squared):
				picked.append(i)
		if picked == row.selection: continue
		row.selection = picked
		var mm: MultiMesh = node.multimesh
		if picked.is_empty():
			mm.visible_instance_count = 0
			continue
		var original: PackedFloat32Array = row.buffer
		var stride: int = original.size() / row.positions.size()
		var buffer: = PackedFloat32Array()
		for i in picked:
			buffer.append_array(original.slice(i * stride, (i + 1) * stride))
		buffer.resize(original.size())
		mm.buffer = buffer
		mm.visible_instance_count = picked.size()

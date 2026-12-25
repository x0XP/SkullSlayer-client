extends RefCounted





const KEY: = "front_z"
const SEEN: = "front_seen"


static func watch(layer: CanvasLayer) -> void :
	var tree: = layer.get_tree()
	var added: = func(node: Node):
		if is_instance_valid(layer) and node is Control and layer.is_ancestor_of(node):
			_hook.call_deferred(layer, node)
	tree.node_added.connect(added)
	layer.tree_exiting.connect( func():
		if tree.node_added.is_connected(added): tree.node_added.disconnect(added), CONNECT_ONE_SHOT)


static func _hook(layer, c) -> void :


	if not is_instance_valid(layer) or not is_instance_valid(c) or not layer.is_ancestor_of(c):
		return
	if c.get_parent() != layer and c.z_index == 0:
		return
	if not c.visibility_changed.is_connected(_changed):
		c.visibility_changed.connect(_changed.bind(layer, c))
	c.set_meta(SEEN, c.visible)
	if c.visible:
		_shown(layer, c)




static func _changed(layer, c) -> void :
	if not is_instance_valid(c) or bool(c.get_meta(SEEN, false)) == c.visible:
		return
	c.set_meta(SEEN, c.visible)
	_shown.call_deferred(layer, c)


static func _shown(layer, c) -> void :
	if not is_instance_valid(layer) or not is_instance_valid(c) or not layer.is_ancestor_of(c):
		return
	var top: Node = c
	while top.get_parent() != layer:
		top = top.get_parent()
	if not top is CanvasItem:
		return
	if c.visible:
		top.set_meta(KEY, maxi(z_of(c), (top as CanvasItem).z_index))
		layer.move_child(top, -1)
	elif top == c or top.get_meta(KEY, 0) == z_of(c):
		top.set_meta(KEY, (top as CanvasItem).z_index)
	_sort(layer)



static func z_of(c: CanvasItem) -> int:
	var z: = 0
	var n: Node = c
	while n is CanvasItem:
		z += (n as CanvasItem).z_index
		if not (n as CanvasItem).z_as_relative:
			break
		n = n.get_parent()
	return z



static func _sort(layer: CanvasLayer) -> void :
	var kids: = layer.get_children()
	var order: = range(kids.size())
	order.sort_custom( func(a: int, b: int):
		var za: = _key(kids[a])
		var zb: = _key(kids[b])
		return za < zb or (za == zb and a < b))
	for i in order.size():
		if kids[order[i]].get_index() != i:
			layer.move_child(kids[order[i]], i)


static func _key(n: Node) -> int:
	return int(n.get_meta(KEY, (n as CanvasItem).z_index if n is CanvasItem else 0))

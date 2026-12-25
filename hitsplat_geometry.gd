extends Node3D



const LIMIT: = 256
var templates: = {}
static func for_parent(parent: Node) -> Node:
	var window: = parent.get_tree().root
	var cache: = window.get_node_or_null("SharedSplatTemplates")
	if cache == null:
		cache = load("res://hitsplat_geometry.gd").new()
		cache.name = "SharedSplatTemplates"
		window.add_child(cache)
	return cache
func acquire(parent: Node, key: Array, make_template: Callable, at: Vector3, offset: Vector2) -> Node3D:
	if not templates.has(key):
		if templates.size() >= LIMIT: return null
		var template: Node3D = make_template.call(self)
		template.hide()
		templates[key] = template
	var template: Node3D = templates[key]
	var node: = Node3D.new()
	parent.add_child(node)
	node.global_position = at
	for child in template.get_children():
		var proxy: = MeshInstance3D.new()
		proxy.name = child.name
		node.add_child(proxy)
		proxy.set_base(child.get_base())
		proxy.transform = child.transform
		proxy.position += Vector3(offset.x, offset.y, 0)
		proxy.layers = child.layers
		proxy.cast_shadow = child.cast_shadow
		proxy.gi_mode = child.gi_mode
		proxy.sorting_offset = child.sorting_offset
		proxy.sorting_use_aabb_center = child.sorting_use_aabb_center
		proxy.ignore_occlusion_culling = child.ignore_occlusion_culling
	return node

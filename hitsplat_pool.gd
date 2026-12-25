extends Node3D


const LIMIT: = 256
var idle: = {}
var idle_count: = 0
var reused: = 0
var created: = 0

static func for_parent(parent: Node) -> Node:
	if not parent.is_inside_tree(): return null
	var tree_root: = parent.get_tree().root
	var pool: = tree_root.get_node_or_null("CombatSplatPool")
	if pool == null:
		pool = load("res://hitsplat_pool.gd").new()
		pool.name = "CombatSplatPool"
		tree_root.add_child(pool)
	return pool

func acquire(key: Array, parent: Node) -> Node3D:
	var available: Array = idle.get(key, [])
	if available.is_empty():
		created += 1
		return null
	var node: Node3D = available.pop_back()
	if available.is_empty(): idle.erase(key)
	idle_count -= 1
	reused += 1
	node.reparent(parent, false)
	node.transform = Transform3D.IDENTITY
	node.show()
	for child in node.get_children():
		if child is Sprite3D or child is Label3D:
			child.modulate.a = 1.0
			child.transparency = 0.0
	return node

func recycle(node: Node3D, key: Array) -> void :
	if node.is_queued_for_deletion(): return
	if idle_count >= LIMIT:
		node.queue_free()
		return
	node.hide()
	node.reparent(self, false)
	if not idle.has(key): idle[key] = []
	(idle[key] as Array).append(node)
	idle_count += 1

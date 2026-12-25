extends RefCounted




static func at(main: Node, point: Vector2) -> bool:
	var view: Rect2 = main.get_viewport().get_visible_rect()
	if not view.has_point(point):
		return false

	var chat: Control = main.chat
	if chat != null and chat.is_visible_in_tree() and chat.open and Rect2(chat.position, chat.block_size()).has_point(point):
		return false
	var orbs: Control = main.orbs
	if orbs != null and orbs.is_visible_in_tree() and Rect2(orbs.position, orbs.BLOCK * preload("res://ui_scale.gd").s).has_point(point):
		return false
	var tabs: Control = main.tabs
	if tabs != null and tabs.backdrop.is_visible_in_tree() and tabs.backdrop.get_global_rect().has_point(point):
		return false
	return takes_mouse(main.get_tree().root, point, view.size) == null



static func takes_mouse(node: Node, point: Vector2, view: Vector2) -> Control:
	if node is SubViewport or (node is Window and node != node.get_tree().root) or node.is_queued_for_deletion():
		return null
	if (node is CanvasItem or node is CanvasLayer or node is Node3D) and not node.visible:
		return null
	var mine: Control = null
	if node is Control:
		var c: = node as Control
		var inside: = Rect2(Vector2.ZERO, c.size).has_point(c.get_global_transform_with_canvas().affine_inverse() * point)
		if c.clip_contents and not inside:
			return null

		if inside and (c.mouse_filter == Control.MOUSE_FILTER_STOP or (c.mouse_filter == Control.MOUSE_FILTER_PASS and c.size.x * c.size.y < view.x * view.y * 0.9)):
			mine = c
	for child in node.get_children():
		var found: = takes_mouse(child, point, view)
		if found != null:
			return found
	return mine

extends RefCounted







const BACKDROP: = 0.6
const BIG: = 6.0
const ACROSS: = 3.0

static var _clicky: = {}



static func targets(tree: SceneTree, scope: Control = null) -> Array:
	var screen: = tree.root.get_visible_rect().size
	var modal: = modal_shown(tree)
	if scope != null and (modal == null or not scope.is_ancestor_of(modal)):
		modal = scope
	var found: Array = []
	_walk(modal if modal != null else tree.root, screen, found, Rect2(-1000000000.0, -1000000000.0, 2000000000.0, 2000000000.0), null)
	for n in tree.get_nodes_in_group("pad_snap"):
		if n.has_method("pad_snap_rects") and (modal == null or n == modal or modal.is_ancestor_of(n)):
			for r in n.pad_snap_rects():
				found.append({"rect": r["rect"], "scroll": r.get("scroll")})
	var least: = INF
	for t in found:
		least = minf(least, (t["rect"] as Rect2).get_area())
	var out: Array = []
	for t in found:
		var r: Rect2 = t["rect"]
		if t.has("node") and r.get_area() > least * BIG:
			var held: = 0
			for o in found:
				if o != t and r.has_point((o["rect"] as Rect2).get_center()):
					held += 1
			if held >= 2:
				continue
		out.append(t)
	return out


static func modal_shown(tree: SceneTree) -> Control:
	for m in tree.get_nodes_in_group("pad_modal"):
		if m is Control and (m as Control).is_visible_in_tree() and _layer_shown(m):
			return m
	return null


static func _layer_shown(n: Node) -> bool:
	while n != null:
		if n is CanvasLayer and not (n as CanvasLayer).visible:
			return false
		n = n.get_parent()
	return true


static func _walk(n: Node, screen: Vector2, found: Array, clip: Rect2, scroll: ScrollContainer) -> void :
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is Viewport and n != n.get_tree().root:
		return
	if n is Control:
		var c: = n as Control
		var r: = c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
		if _takes_clicks(c) and r.size.x >= 4.0 and r.size.y >= 4.0 and not (r.size.x > screen.x * BACKDROP and r.size.y > screen.y * BACKDROP):
			var shown: = r if scroll != null else r.intersection(clip)
			if shown.has_area():
				var t: = {"rect": shown, "node": c}
				if scroll != null:
					t["scroll"] = scroll
				found.append(t)
		if c is ScrollContainer:
			scroll = c
		elif c.clip_contents and scroll == null:
			clip = clip.intersection(r)
			if not clip.has_area():
				return
	for ch in n.get_children():
		_walk(ch, screen, found, clip, scroll)


static func _takes_clicks(c: Control) -> bool:
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	if c is BaseButton:
		return not (c as BaseButton).disabled
	if c is LineEdit:
		return true
	if not c.gui_input.get_connections().is_empty():
		return true
	var s: Script = c.get_script()
	if s == null:
		return false
	if not _clicky.has(s):
		var own: = false
		var at: = s
		while at != null and not own:
			for m in at.get_script_method_list():
				if str(m["name"]) == "_gui_input":
					own = true
					break
			at = at.get_base_script()
		_clicky[s] = own
	return _clicky[s]




static func pick(all: Array, from: Vector2, dir: Vector2) -> Dictionary:
	var best: = {}
	var best_score: = INF
	for t in all:
		var r: Rect2 = t["rect"]
		if r.has_point(from):
			continue
		var along: = (r.get_center() - from).dot(dir)
		if along <= 2.0:
			continue
		var gap: float
		if dir.x != 0.0:
			gap = maxf(0.0, maxf(r.position.y - from.y, from.y - r.end.y))
		else:
			gap = maxf(0.0, maxf(r.position.x - from.x, from.x - r.end.x))
		var score: = along + gap * ACROSS
		if score < best_score:
			best_score = score
			best = t
	return best


static func under(all: Array, at: Vector2) -> Dictionary:
	for t in all:
		if (t["rect"] as Rect2).has_point(at):
			return t
	return {}


static func nearest(all: Array, at: Vector2) -> Dictionary:
	var best: = {}
	var best_d: = INF
	for t in all:
		var d: = (t["rect"] as Rect2).get_center().distance_squared_to(at)
		if d < best_d:
			best_d = d
			best = t
	return best



static func first(all: Array) -> Dictionary:
	var best: = {}
	for t in all:
		if best.is_empty():
			best = t
			continue
		var r: Rect2 = t["rect"]
		var b: Rect2 = best["rect"]
		if r.position.y < b.position.y - 1.0 or (absf(r.position.y - b.position.y) <= 1.0 and r.position.x < b.position.x):
			best = t
	return best



static func into_view(t: Dictionary) -> Rect2:
	var r: Rect2 = t["rect"]
	var sc = t.get("scroll")
	if sc == null or not is_instance_valid(sc):
		return r
	var box: = (sc as Control).get_global_transform_with_canvas() * Rect2(Vector2.ZERO, (sc as Control).size)
	var k: = (sc as Control).get_global_transform_with_canvas().get_scale().y
	var need: = 0.0
	if r.position.y < box.position.y:
		need = r.position.y - box.position.y
	elif r.end.y > box.end.y:
		need = minf(r.end.y - box.end.y, r.position.y - box.position.y)
	if need == 0.0 or k <= 0.0:
		return r
	var before: int = sc.scroll_vertical
	sc.scroll_vertical = before + int(ceilf(need / k) if need > 0.0 else floorf(need / k))
	var moved: = float(int(sc.scroll_vertical) - before) * k
	return Rect2(r.position - Vector2(0.0, moved), r.size)

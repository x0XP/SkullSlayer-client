extends RefCounted




const US: = preload("res://ui_scale.gd")
const Tabs: = preload("res://tabs.gd")
const Orbs: = preload("res://orbs.gd")
const GAP: = 8.0
const MIN_SCALE: = 0.5



static func fit(size: Vector2, vp: Vector2) -> Dictionary:
	var s: = US.s
	var top: = maxf(8.0, (vp.y - size.y * s) / 2.0 - 40.0)
	var span: = Vector2(top, top + size.y * s)
	var lo: = 0.0
	var hi: = vp.x
	for o: Rect2 in _obstacles(vp):
		if o.end.y <= span.x or o.position.y >= span.y:
			continue
		if o.get_center().x > vp.x / 2.0:
			hi = minf(hi, o.position.x - GAP)
		else:
			lo = maxf(lo, o.end.x + GAP)
	if (hi - lo) / size.x < s:
		s = clampf(US.whole_down((hi - lo) / size.x), MIN_SCALE, s)
	var x: = clampf((vp.x - size.x * s) / 2.0, lo, maxf(lo, hi - size.x * s))
	top = maxf(8.0, (vp.y - size.y * s) / 2.0 - 40.0)
	return {"pos": Vector2(x, top).round(), "scale": s}




static func span(size: Vector2, vp: Vector2, s: float) -> Vector2:
	var top: = maxf(8.0, (vp.y - size.y * s) / 2.0 - 40.0)
	var lo: = 0.0
	var hi: = vp.x
	for o: Rect2 in _obstacles(vp):
		if o.end.y <= top or o.position.y >= top + size.y * s:
			continue
		if o.get_center().x > vp.x / 2.0:
			hi = minf(hi, o.position.x - GAP)
		else:
			lo = maxf(lo, o.end.x + GAP)
	return Vector2(lo, hi)




static func clear(r: Rect2, vp: Vector2) -> Vector2:
	var x: = r.position.x
	for o: Rect2 in _obstacles(vp):
		if o.end.y <= r.position.y or o.position.y >= r.end.y or o.end.x <= x or o.position.x >= x + r.size.x:
			continue
		if o.get_center().x > vp.x / 2.0:
			x = o.position.x - GAP - r.size.x
		else:
			x = o.end.x + GAP
	return Vector2(maxf(0.0, x), r.position.y)


static func _obstacles(vp: Vector2) -> Array[Rect2]:
	var panel_size: = Tabs.PANEL * US.s
	var orbs_size: = Orbs.BLOCK * US.s
	var layout: = preload("res://ui_layout.gd")
	return [
		Rect2(Tabs.panel_origin(vp), panel_size), 
		Rect2(layout.pos("orbs", Orbs.home(vp), orbs_size, vp), orbs_size), 
	]

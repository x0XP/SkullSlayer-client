extends RefCounted











const PATH: = "user://ui_layout.json"
const US: = preload("res://ui_scale.gd")

static var offsets: = {}
static var attach: = {}
static var placed: = {}
static var contexts: = {}
static var moved: = false
static var _loaded: = false


static func _ensure() -> void :
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var f: = FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var raw = data.get("offsets", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return
	for k in raw:
		var v = raw[k]
		if typeof(v) == TYPE_ARRAY and v.size() == 2:
			offsets[str(k)] = Vector2(float(v[0]), float(v[1]))
	var at = data.get("attach", {})
	if typeof(at) != TYPE_DICTIONARY:
		return
	for k in at:
		var a = at[k]
		if typeof(a) != TYPE_DICTIONARY:
			continue
		var clean: = {}
		for axis in ["x", "y"]:
			var r = a.get(axis)
			if typeof(r) == TYPE_ARRAY and r.size() == 4:
				clean[axis] = [str(r[0]), float(r[1]), float(r[2]), float(r[3])]
		if not clean.is_empty():
			attach[str(k)] = clean


static func save() -> void :
	var out: = {}
	for k in offsets:
		var v: Vector2 = offsets[k]
		if v != Vector2.ZERO:
			out[k] = [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]
	var f: = FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"offsets": out, "attach": attach}, "  "))


static func get_off(group: String) -> Vector2:
	_ensure()
	return offsets.get(group, Vector2.ZERO)


static func set_off(group: String, logical: Vector2) -> void :
	_ensure()
	offsets[group] = logical



static func reset(group: = "") -> void :
	_ensure()
	if group == "":
		offsets.clear()
		attach.clear()
	else:
		offsets.erase(group)
		attach.erase(group)
	save()



static func set_attach(group: String, x, y) -> void :
	_ensure()
	var a: = {}
	if x != null:
		a["x"] = x
	if y != null:
		a["y"] = y
	if a.is_empty():
		attach.erase(group)
	else:
		attach[group] = a



static func depends_on(group: String, to: String) -> bool:
	_ensure()
	var seen: = {}
	var todo: = [group]
	while not todo.is_empty():
		var g: String = todo.pop_back()
		if g == to:
			return true
		if seen.has(g):
			continue
		seen[g] = true
		for axis in attach.get(g, {}):
			todo.append(str(attach[g][axis][0]))
	return false


static func _has_dependents(group: String) -> bool:
	for g in attach:
		for axis in attach[g]:
			if attach[g][axis][0] == group:
				return true
	return false



static func target_rect(to: String, vp: Vector2):
	if to == "screen":
		return Rect2(Vector2.ZERO, vp)
	return placed.get(to)



static func attached_at(r: Rect2, axis: int, mine: float, theirs: float, gap: float, size: Vector2) -> float:
	return r.position[axis] + r.size[axis] * theirs - size[axis] * mine + gap * US.s



static func take_moved() -> bool:
	var m: = moved
	moved = false
	return m




static func pos(group: String, home: Vector2, size: Vector2, vp: Vector2) -> Vector2:
	var off: = get_off(group)
	var a: Dictionary = attach.get(group, {})
	var p: = home
	if off != Vector2.ZERO or not a.is_empty():
		p = home + off * US.s
		for axis in 2:
			var r = a.get("x" if axis == 0 else "y")
			if r == null:
				continue
			var t = target_rect(str(r[0]), vp)
			if t != null:
				p[axis] = attached_at(t, axis, r[1], r[2], r[3], size)
		p = Vector2(
			clampf(p.x, minf(0.0, home.x), maxf(vp.x - size.x, home.x)), 
			clampf(p.y, minf(0.0, home.y), maxf(vp.y - size.y, home.y)))
	var rect: = Rect2(p, size)
	contexts[group] = {"home": home, "view": vp}
	var was = placed.get(group)
	placed[group] = rect
	if (was == null or not (was as Rect2).is_equal_approx(rect)) and _has_dependents(group):
		moved = true
	return p

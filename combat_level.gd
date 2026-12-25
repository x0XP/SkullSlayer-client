extends RefCounted








const MAX: = 99
const MAX_COMBAT: = 126
const COLOUR: = Color("ff981f")


static func precise(b: Array) -> float:
	if b.size() < 7:
		return 3.0
	var base: float = 0.25 * (float(b[1]) + float(b[3]) + floorf(float(b[5]) / 2.0))
	var melee: float = 0.325 * (float(b[0]) + float(b[2]))
	var ranged: float = 0.325 * floorf(float(b[4]) * 1.5)
	var magic: float = 0.325 * floorf(float(b[6]) * 1.5)
	return base + maxf(melee, maxf(ranged, magic))


static func level(b: Array) -> int:
	return int(floorf(precise(b) + 1e-06))



static func text(v: float) -> String:
	var s: = "%.3f" % (floorf(v * 1000.0 + 0.0001) / 1000.0)
	while s.ends_with("0"):
		s = s.left(-1)
	return s.trim_suffix(".")



static func _need(b: Array, skills: Array) -> int:
	var now: = level(b)
	var room: = 0
	for s in skills:
		room += MAX - int(b[s])
	var trial: = b.duplicate()
	for n in range(1, room + 1):
		var left: = n
		trial = b.duplicate()
		for s in skills:
			var add: = mini(left, MAX - int(b[s]))
			trial[s] = int(b[s]) + add
			left -= add
		if level(trial) > now:
			return n
	return -1



static func next_lines(b: Array) -> Array:
	if b.size() < 7 or level(b) >= MAX_COMBAT:
		return []
	var out: = ["Next combat level:"]
	if int(b[0]) + int(b[2]) < MAX * 2:
		out.append("%d Attack/Strength" % _need(b, [0, 2]))
	if int(b[1]) + int(b[3]) < MAX * 2:
		out.append("%d Defence/Hitpoints" % _need(b, [1, 3]))
	if int(b[4]) < MAX:
		out.append("%d Ranged" % _need(b, [4]))
	if int(b[6]) < MAX:
		out.append("%d Magic" % _need(b, [6]))
	if int(b[5]) < MAX:
		out.append("%d Prayer" % _need(b, [5]))
	return out.filter( func(l): return not String(l).begins_with("-1"))



class Hover extends Control:
	var lines: = Callable()

	func _make_custom_tooltip(_for_text: String) -> Object:
		var out: Array = lines.call() if lines.is_valid() else []
		if out.is_empty():
			return null
		var box: = VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		for i in out.size():
			box.add_child(preload("res://skin_tooltip.gd").tip(str(out[i]), Color("ff981f") if i == 0 else Color(1, 1, 1)))
		return box

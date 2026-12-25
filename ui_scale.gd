extends RefCounted









static var s: = 1.0



const SIZES: = [1.0, 1.25, 1.5, 2.0]
const NAMES: = ["Tiny", "Small", "Medium", "Large"]
const DEFAULT_SIZE: = 2
const MIN: = 0.6
const MAX: = 8.0

const WINDOW_REF: = 1.5
const OVERLAY: = 0.75
const OVERLAY_PHONE: = 1.0
const PAA: = preload("res://pixel_aa.gd")





static func whole(v: float) -> float:
	if PAA.smooth:
		return v
	var n: = roundf(v)
	return n if n >= 1.0 and absf(v - n) <= SNAP * n else v





const SNAP: = 0.1



static func whole_down(v: float) -> float:
	if PAA.smooth or v < 1.0:
		return v
	var n: = floorf(v)
	return n if v - n <= SNAP * n else v

static var size: = DEFAULT_SIZE

static var user: = 1.0
const USER_MIN: = 0.5
const USER_MAX: = 1.25

static var on_change: = Callable()
static var _read: = true


static func user_scale() -> float:
	return user



static func set_size(v: int) -> void :
	v = clampi(v, 0, SIZES.size() - 1)
	if v == size:
		return
	size = v
	if on_change.is_valid():
		on_change.call()



static func set_user(v: float, _save: = true) -> void :
	user = clampf(snappedf(v, 0.01), USER_MIN, USER_MAX)
	if on_change.is_valid():
		on_change.call()


static func save_user() -> void :
	pass




static func migrated_size() -> int:
	var cf: = ConfigFile.new()
	if cf.load("user://view.cfg") != OK or not cf.has_section_key("ui", "scale"):
		return DEFAULT_SIZE
	var old: = float(cf.get_value("ui", "scale", 1.0))
	if old >= 0.995:
		return 3
	return 0 if old < 0.6 else (1 if old < 0.7 else 2)




static func fit(vp: Vector2) -> float:
	var room: = _room(vp)
	var v: = _stepless(vp, size)
	if OS.has_feature("android"):
		return phone_fit(vp, size)
	var n: = whole(v)
	if n != v:
		for z in SIZES.size():
			var o: = _stepless(vp, z)
			if o != v and (absf(o - n) < absf(v - n) - 0.001 or (z < size and absf(absf(o - n) - absf(v - n)) <= 0.001)):
				return v
	return n if n <= room else whole_down(v)



static func phone_fit(vp: Vector2, z: int) -> float:
	var factor: = [1.0, 1.4, 1.75, 2.16]
	var limit: = minf(vp.x / 880.0, vp.y / 485.0)
	return minf(limit, clampf(vp.y / 1080.0 * float(factor[z]) * user, MIN, MAX))


static func _room(vp: Vector2) -> float:
	return minf(vp.x / 880.0, vp.y / 485.0) * 1.1


static func _stepless(vp: Vector2, z: int) -> float:
	return snappedf(clampf(minf(vp.y / 1080.0 * float(SIZES[z]) * user, _room(vp)), MIN, MAX), 0.01)




static func readable(v: float) -> float:
	return maxf(v, minf(1.0, s))





static func screen(drawn_for: = 1080.0) -> float:
	if OS.has_feature("android"):
		return readable(s / 1.3 * 1080.0 / drawn_for)
	return readable(whole(s / WINDOW_REF * 1080.0 / drawn_for))



static func whole_screen() -> float:
	return screen()



static func window(vp: Vector2, size_px: Vector2, margin: = 16.0) -> float:
	var room: = minf((vp.x - margin) / size_px.x, (vp.y - margin) / size_px.y)
	return screen() if screen() <= room else whole_down(room)



static func overlay() -> float:
	return readable(whole(s * (OVERLAY_PHONE if OS.has_feature("android") else OVERLAY)))

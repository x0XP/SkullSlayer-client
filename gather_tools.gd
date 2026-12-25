extends RefCounted





const FILE: = "res://anim_hands.json"
static var _table: = {}
static var _loaded: = false
static var _memo: = {}
const WEAPON_SLOT: = 3
const OFF_HAND_SLOT: = 5


const HOLD_FRAMES: = {"a618": [20, 28], "a619": [12, 23], "a620": [12, 23], "a621": [12, 23], "a622": [6, 10]}
const RECAST_SECONDS: = 60.0



static func hands_for(anim: String) -> Vector2i:
	if anim == "":
		return Vector2i.ZERO
	var hit = _memo.get(anim)
	if hit != null:
		return hit
	var got: = _hands_for(anim)
	_memo[anim] = got
	return got


static func _hands_for(anim: String) -> Vector2i:
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(FILE):
			var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if typeof(d) == TYPE_DICTIONARY:
				_table = d
	if not anim.begins_with("a") or not _table.has(anim.substr(1)):
		return Vector2i.ZERO
	var pair: Array = _table[anim.substr(1)]
	var weapon: = int(pair[0])
	var off: = int(pair[1])
	if off == weapon:
		off = 0
	if weapon == 0:
		weapon = off
		off = 0
	return Vector2i(weapon, off)



static func hold_times(anim: String, delays: PackedInt32Array, tick_seconds: float) -> Vector2:
	var frames: Array = HOLD_FRAMES[anim]
	var t: = 0.0
	var start: = 0.0
	for i in int(frames[1]):
		if i == int(frames[0]):
			start = t
		t += delays[i] * tick_seconds
	return Vector2(start, t)

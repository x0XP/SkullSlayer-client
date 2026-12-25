extends RefCounted






var main: Node3D
var data: = {}
var _asked: = {}

const GREEN: = Color(0.0, 0.88, 0.0)
const RED: = Color(1.0, 0.19, 0.19)
const YELLOW: = Color(1.0, 1.0, 0.0)
const ORANGE: = Color(1.0, 0.565, 0.251)
const WHITE: = Color(1, 1, 1)
const USE_COLOURS: = {"g": GREEN, "y": YELLOW, "r": RED, "w": WHITE}
const ASK_AGAIN: = 250
const WEAPON_SLOT: = 3
const SHIELD_SLOT: = 5
const UNARMED_SPEED: = 4
const ATK_NAMES: = ["Stab", "Slash", "Crush", "Magic", "Ranged"]


func on_istat(msg: Dictionary) -> void :
	msg["_at"] = Time.get_ticks_msec()
	msg["_state"] = _state()
	data[int(msg["id"])] = msg



func _state() -> Array:
	return [main.hp, main.max_hp, main.skills_ui.bases.duplicate(), main.skills_ui.levels.duplicate()]



func _item(id: int) -> Variant:
	if id <= 0:
		return null
	if data.has(id):
		var d: Dictionary = data[id]


		var age: = Time.get_ticks_msec() - int(d.get("_at", 0))
		if ((d.has("live") or d.has("use")) and age > 1000) or (d.has("use") and age > ASK_AGAIN and d.get("_state") != _state()):
			d["_at"] = Time.get_ticks_msec()
			main.net.send_line("istat %d" % id)
		return d
	if not _asked.has(id):
		_asked[id] = true
		main.net.send_line("istat %d" % id)
	return null




func lines(id: int, worn: bool, worn_items: Array) -> Array:
	if not preload("res://mods.gd").on(main.side, "mod_item_stats"):
		return []
	var d = _item(id)
	if d == null:
		return []
	var out: = []
	if not worn:
		for use in d.get("use", []):
			out.append([str(use[0]), USE_COLOURS.get(str(use[1]), WHITE)])
	if d.has("slot"):
		out.append_array(_gear(d, worn, worn_items))
	return out




static func _blank() -> Dictionary:
	return {"atk": [0, 0, 0, 0, 0], "def": [0, 0, 0, 0, 0], "str": 0, "rstr": 0, "mdmg": 0, "pray": 0, "spd": 0}


static func _add(total: Dictionary, d, sign: int) -> void :
	for i in 5:
		total["atk"][i] += sign * int(d["atk"][i])
		total["def"][i] += sign * int(d["def"][i])
	for k in ["str", "rstr", "mdmg", "pray"]:
		total[k] += sign * int(d[k])


func _gear(d: Dictionary, worn: bool, worn_items: Array) -> Array:
	var slot: = int(d["slot"])
	var sum: = _blank()
	_add(sum, d, 1)
	if worn:
		if slot == WEAPON_SLOT:
			sum["spd"] = int(d.get("spd", UNARMED_SPEED))
		return _rows(sum, false)

	var weapon = _item(int(worn_items[WEAPON_SLOT][0]))
	var leaving: = [int(worn_items[slot][0])]
	if slot == WEAPON_SLOT and bool(d["two"]):
		leaving.append(int(worn_items[SHIELD_SLOT][0]))
	if slot == SHIELD_SLOT and weapon != null and bool(weapon["two"]):
		leaving.append(int(worn_items[WEAPON_SLOT][0]))
	for wid in leaving:
		if wid > 0:
			var wd = _item(wid)
			if wd == null:
				return []
			_add(sum, wd, -1)
	var speed_now: int = int(weapon.get("spd", UNARMED_SPEED)) if weapon != null else UNARMED_SPEED
	var speed_after: = speed_now
	if slot == WEAPON_SLOT:
		speed_after = int(d.get("spd", UNARMED_SPEED))
	elif slot == SHIELD_SLOT and weapon != null and bool(weapon["two"]):
		speed_after = UNARMED_SPEED
	sum["spd"] = speed_after - speed_now
	return _rows(sum, true)



func _rows(sum: Dictionary, diff: bool) -> Array:
	var out: = []
	for r in [["Prayer", "pray", false, ""], ["Speed", "spd", true, ""], ["Strength", "str", false, ""], 
			["Ranged strength", "rstr", false, ""], ["Magic damage", "mdmg", false, "%"]]:
		if int(sum[r[1]]) != 0:
			out.append(_row(r[0], int(sum[r[1]]), r[3], diff, r[2]))
	for part in [["Attack bonus", "atk"], ["Defence bonus", "def"]]:
		var sub: = []
		for i in 5:
			if int(sum[part[1]][i]) != 0:
				sub.append(_row(ATK_NAMES[i], int(sum[part[1]][i]), "", diff, false))
		if not sub.is_empty():
			out.append([part[0], ORANGE])
			out.append_array(sub)
	return out


func _row(label: String, change: int, unit: String, diff: bool, inverse: bool) -> Array:
	var shown: = ("%.1f" % (change / 10.0)) if unit == "%" else str(change)
	var text: = "%s: %s%s%s" % [label, "+" if diff and change > 0 else "", shown, unit]
	if not diff:
		return [text, WHITE]
	var good: = change < 0 if inverse else change > 0
	return [text, GREEN if good else RED]

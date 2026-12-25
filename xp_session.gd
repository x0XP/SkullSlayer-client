extends RefCounted








const COUNT: = 24
const MAX_VIRT: = 126
const MAX_XP: = 200000000
const HISTORY: = 10
const COMBAT: = [0, 1, 2, 3, 4]

static var path: = "user://xp_tracker.cfg"
static var account: = ""
static var skills: = {}
static var overall: = {}
static var order: Array = []
static var logged_in: = false
static var saving: = true
static var recent_first: = false
static var changed: = 0
static var _pause: = {}
static var _pending: = true
static var _xp: Array = []
static var _levels: PackedInt32Array




static func xp_for(level: int) -> int:
	_table()
	return _levels[clampi(level, 1, MAX_VIRT) - 1]


static func level_for(xp: int) -> int:
	_table()
	var lv: = 1
	while lv < MAX_VIRT and xp >= _levels[lv]:
		lv += 1
	return lv


static func _table() -> void :
	if not _levels.is_empty():
		return
	_levels.resize(MAX_VIRT)
	var points: = 0.0
	for lv in range(1, MAX_VIRT + 1):
		_levels[lv - 1] = int(floor(points / 4.0))
		points += floor(lv + 300.0 * pow(2.0, lv / 7.0))




static func _new(start: int) -> Dictionary:
	return {"start": start, "before": 0, "since": 0, "time": 0, "last": 0, "actions": 0, "actions_since": 0, 
		"hist": [], "hist_i": 0, "lo": 0, "hi": 0, "compact": false}


static func _now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


static func _current(s: Dictionary) -> int:
	return int(s["start"]) + int(s["before"]) + int(s["since"])


static func _update(s: Dictionary, xp: int) -> bool:
	var action: = xp - _current(s)
	if action == 0:
		return false
	var hist: Array = s["hist"]
	if hist.is_empty():
		for i in HISTORY:
			hist.append(action)
	else:
		hist[int(s["hist_i"])] = action
	s["hist_i"] = (int(s["hist_i"]) + 1) % HISTORY
	s["actions"] = int(s["actions"]) + 1
	s["actions_since"] = int(s["actions_since"]) + 1
	s["since"] = xp - (int(s["start"]) + int(s["before"]))
	s["last"] = _now_ms()
	return true


static func _goals(s: Dictionary, xp: int) -> void :
	var lv: = level_for(xp)
	s["lo"] = xp_for(lv)
	s["hi"] = xp_for(lv + 1) if lv + 1 <= MAX_VIRT else MAX_XP


static func _reset_hour(s: Dictionary) -> void :
	s["actions_since"] = 0
	s["before"] = int(s["before"]) + int(s["since"])
	s["since"] = 0
	s["last"] = _now_ms()
	s["time"] = 0


static func _seconds(s: Dictionary) -> int:
	return maxi(60, int(s["time"]) / 1000)


static func _hourly(s: Dictionary, v: int) -> int:
	return int((1.0 / (_seconds(s) / 3600.0)) * v)


static func _actions_left(s: Dictionary) -> int:
	var hist: Array = s["hist"]
	if hist.is_empty():
		return -1
	var left: = (int(s["hi"]) - _current(s)) * HISTORY
	var total: = 0
	for a in hist:
		total += int(a)
	if total <= 0:
		return -1
	return left / total + (1 if left % total > 0 else 0)



static func snapshot(skill: int) -> Dictionary:
	var s: Dictionary = overall if skill < 0 else skills.get(skill, {})
	if s.is_empty() or int(s["start"]) < 0:
		return {}
	var cur: = _current(s)
	var lo: = int(s["lo"])
	var hi: = int(s["hi"])
	var secs: = -1
	if int(s["since"]) > 0:
		secs = (hi - cur) * _seconds(s) / int(s["since"])
	return {"start_level": level_for(lo), "end_level": level_for(hi), "gained": int(s["before"]) + int(s["since"]), "left": hi - cur, 
		"xp_hr": _hourly(s, int(s["since"])), "progress": clampf(float(cur - lo) / float(maxi(hi - lo, 1)) * 100.0, 0.0, 100.0), 
		"actions": int(s["actions"]), "actions_left": _actions_left(s), "actions_hr": _hourly(s, int(s["actions_since"])), 
		"secs_left": secs, "lo": lo, "hi": hi, "compact": bool(s.get("compact", false))}



static func xp_hr(skill: int) -> int:
	var s: Dictionary = skills.get(skill, {})
	return 0 if s.is_empty() or int(s["start"]) < 0 else _hourly(s, int(s["since"]))





static func login(name: String) -> void :
	var who: = name.strip_edges().to_lower()
	if who != account:
		save()
		_reset_state()
		account = who
	_pending = true
	logged_in = true


static func logout() -> void :
	logged_in = false
	save()



static func on_stats(xp: Array, hide_maxed: = false) -> Array:
	_xp = xp.map( func(v): return int(v))
	if _xp.size() < COUNT:
		return []
	if _pending:
		_start()
		return []
	var out: = []
	for i in COUNT:
		var cur: int = _xp[i]
		if hide_maxed and level_for(cur) >= 99:
			if order.has(i):
				reset_skill(i)
			continue
		var s: Dictionary = skills.get(i, {})
		if s.is_empty() or int(s["start"]) < 0 or _current(s) > cur:
			skills[i] = _new(cur)
			continue
		if _update(s, cur):
			_goals(s, cur)
			if recent_first:
				order.erase(i)
				order.push_front(i)
			elif not order.has(i):
				order.append(i)
			out.append(i)
	var total: = _total()
	if overall.is_empty() or _current(overall) > total:
		overall = _new(total)
	else:
		_update(overall, total)
	if not out.is_empty():
		changed += 1
	return out


static func _total() -> int:
	var t: = 0
	for i in mini(COUNT, _xp.size()):
		t += int(_xp[i])
	return t



static func _start() -> void :
	_pending = false
	if overall.is_empty() and saving:
		_restore()
	for i in skills.keys():
		var s: Dictionary = skills[i]
		if int(s["start"]) < 0:
			skills.erase(i)
			continue
		var cur: int = _xp[i]
		if cur < _current(s):
			_reset_state()
			_clear_save()
			break
		s["start"] = int(s["start"]) + cur - _current(s)
		_goals(s, cur)
	for i in COUNT:
		if not skills.has(i):
			skills[i] = _new(int(_xp[i]))
	if overall.is_empty():
		overall = _new(_total())
	else:
		overall["start"] = int(overall["start"]) + _total() - _current(overall)
	changed += 1



static func tick(delta_ms: int, pause_after_min: int, reset_after_min: int, pause_on_logout: bool) -> void :
	if _xp.size() < COUNT or _pending:
		return
	var now: = _now_ms()
	for i in COUNT:
		_tick_pause(i, int(_xp[i]), pause_after_min, now)
	_tick_pause(-1, _total(), pause_after_min, now)
	_tick_logout(pause_on_logout)
	for i in skills:
		if not is_paused(i):
			_tick_state(skills[i], delta_ms, reset_after_min, now)
	if not overall.is_empty() and not is_paused(-1):
		_tick_state(overall, delta_ms, reset_after_min, now)


static func _tick_state(s: Dictionary, delta_ms: int, reset_after_min: int, now: int) -> void :
	if int(s["since"]) > 0:
		s["time"] = int(s["time"]) + delta_ms
	if reset_after_min > 0 and int(s["last"]) != 0 and now - int(s["last"]) >= reset_after_min * 60000:
		_reset_hour(s)


static var _was_in: = false

static func _tick_logout(pause_on_logout: bool) -> void :
	if logged_in and not _was_in:
		_was_in = true
		for k in _pause:
			(_pause[k]["why"] as Dictionary).erase("logout")
	elif not logged_in and _was_in:
		_was_in = false
		if pause_on_logout:
			for i in range(-1, COUNT):
				_pstate(i)["why"]["logout"] = true


static func _pstate(k: int) -> Dictionary:
	if not _pause.has(k):
		_pause[k] = {"why": {}, "xp": 0, "at": 0}
	return _pause[k]


static func _tick_pause(k: int, xp: int, after_min: int, now: int) -> void :
	var p: = _pstate(k)
	if int(p["xp"]) != xp:
		p["xp"] = xp
		p["at"] = now
		(p["why"] as Dictionary).clear()
	elif after_min > 0 and int(p["at"]) != 0 and now - int(p["at"]) >= after_min * 60000:
		p["why"]["timeout"] = true


static func is_paused(k: int) -> bool:
	return _pause.has(k) and not (_pause[k]["why"] as Dictionary).is_empty()




static func pause(k: int, on: bool) -> void :
	var p: = _pstate(k)
	if on:
		p["why"]["manual"] = true
	else:
		p["at"] = _now_ms()
		(p["why"] as Dictionary).clear()
	changed += 1


static func pause_all(on: bool) -> void :
	for i in range(-1, COUNT):
		pause(i, on)



static func reset_skill(i: int) -> void :
	skills[i] = _new(int(_xp[i]) if i < _xp.size() else -1)
	order.erase(i)
	changed += 1


static func reset_others(keep: int) -> void :
	for i in COUNT:
		if i != keep:
			reset_skill(i)


static func reset_hour(i: int) -> void :
	if skills.has(i):
		_reset_hour(skills[i])
	changed += 1


static func reset_all_hour() -> void :
	for i in skills:
		_reset_hour(skills[i])
	if not overall.is_empty():
		_reset_hour(overall)
	changed += 1



static func reset_all() -> void :
	_clear_save()
	skills.clear()
	order.clear()
	for i in mini(COUNT, _xp.size()):
		skills[i] = _new(int(_xp[i]))
	overall = _new(_total()) if _xp.size() >= COUNT else {}
	changed += 1


static func set_compact(i: int, on: bool) -> void :
	if skills.has(i):
		skills[i]["compact"] = on
	changed += 1


static func _reset_state() -> void :
	skills.clear()
	overall = {}
	order.clear()
	_pause.clear()
	changed += 1




static func save() -> void :
	if not saving or account == "" or overall.is_empty() or int(overall["start"]) < 0:
		return
	var out: = {"skills": {}, "overall": _save_one(overall), "order": order.duplicate()}
	for i in order:
		out["skills"][str(i)] = _save_one(skills[i])
	var cfg: = ConfigFile.new()
	cfg.load(path)
	cfg.set_value(account.replace(" ", "_"), "save", out)
	cfg.save(path)


static func _save_one(s: Dictionary) -> Array:
	return [int(s["start"]), int(s["before"]), int(s["since"]), int(s["time"]), bool(s.get("compact", false))]


static func _restore() -> void :
	var cfg: = ConfigFile.new()
	if account == "" or cfg.load(path) != OK:
		return
	var section: = account.replace(" ", "_")
	if not cfg.has_section_key(section, "save"):
		return
	var d = cfg.get_value(section, "save")
	if not (d is Dictionary):
		return
	for k in (d.get("skills", {}) as Dictionary):
		var s: = _new(0)
		_load_one(s, d["skills"][k])
		skills[int(k)] = s
	for i in d.get("order", []):
		if skills.has(int(i)):
			order.append(int(i))
	if d.get("overall") is Array:
		overall = _new(0)
		_load_one(overall, d["overall"])


static func _load_one(s: Dictionary, a: Array) -> void :
	s["start"] = int(a[0])
	s["before"] = int(a[1])
	s["since"] = int(a[2])
	s["time"] = int(a[3])
	s["compact"] = bool(a[4]) if a.size() > 4 else false


static func _clear_save() -> void :
	var cfg: = ConfigFile.new()
	if account == "" or cfg.load(path) != OK or not cfg.has_section(account.replace(" ", "_")):
		return
	cfg.erase_section(account.replace(" ", "_"))
	cfg.save(path)





static func short(n: int) -> String:
	var t: = str(n)
	if t.length() <= 4:
		return t
	var power: = t.length() - 1
	var unit: int = mini(power / 3, 3)
	var places: = 3 if power >= 6 else 1
	var div: = int(pow(10, unit * 3))
	var digits: = str((n % div) / int(pow(10, unit * 3 - places))).pad_zeros(places).rstrip("0")
	return _commas(str(n / div)) + ("." + digits if digits != "" else "") + ["", "K", "M", "B"][unit]


static func _commas(t: String) -> String:
	var out: = ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return t + out




static func time_left(secs: int, kind: = "SHORT") -> String:
	if secs < 0:
		return "N/A"
	var days: = secs / 86400
	var hours: = (secs % 86400) / 3600
	var hours_all: = secs / 3600
	var mins: = (secs % 3600) / 60
	var s: = secs % 60
	if kind == "DAYS" and days > 1:
		return "%d days %02d:%02d:%02d" % [days, hours, mins, s]
	if kind == "DAYS" and days == 1:
		return "1 day %02d:%02d:%02d" % [hours, mins, s]
	if (kind == "DAYS" or kind == "HOURS") and hours_all > 1:
		return "%d hours %02d:%02d" % [hours_all, mins, s]
	if (kind == "DAYS" or kind == "HOURS") and hours_all == 1:
		return "1 hour %02d:%02d" % [mins, s]
	if hours_all > 0:
		return "%d:%02d:%02d" % [hours_all, mins, s]
	return "%02d:%02d" % [mins, s]

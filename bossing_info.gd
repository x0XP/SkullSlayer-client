extends RefCounted










const KPH_METHODS: = ["Precise", "Rounded", "Round up", "Traditional"]
const DKS: = ["Rex", "Prime", "Supreme", "Kings"]
const DK_NAMES: = ["Dagannoth Rex", "Dagannoth Prime", "Dagannoth Supreme"]

var path: = "user://bossing_info.cfg"
var account: = ""
var session: = {}
var history: = {}
var goals: = {}
var virtual: = false
var dks: = 3
var said: Array = []
var output_info: = false
var kph_method: = 0





func on_kill(msg: Dictionary, now: float) -> bool:
	if int(msg.get("kc", 0)) <= 0:
		return false
	var boss: = str(msg.get("kcname", msg.get("src", "")))
	var key: = str(msg.get("key", ""))
	if boss in DK_NAMES:
		if dks == 3:
			boss = "Dagannoth Kings"
			key = "dagannoth_kings"
		elif boss != DK_NAMES[dks]:
			return false
	var t: = float(msg.get("ktime", 0)) / 1000.0
	if not session.is_empty() and bool(session["paused"]):
		resume(now)
	var delta: = t
	if session.is_empty() or session["boss"] != boss:
		if not session.is_empty():
			end(now, true)
		session = {"boss": boss, "key": key, "start": now, "first": t, "kills": 0, "timed": 0, "kill_sum": 0.0, "fastest": -1.0, "last_total": 0.0, 
			"pause_total": 0.0, "paused": false, "pause_at": 0.0, "kc": 0, "loot": {}, "gp": 0}
	else:
		delta = session_time(now) - float(session["last_total"])
	session["kills"] = int(session["kills"]) + 1
	session["kc"] = int(msg.get("kc", 0))
	session["last_kill"] = now
	if t > 0.0:
		session["timed"] = int(session["timed"]) + 1
		session["kill_sum"] = float(session["kill_sum"]) + t
		if float(session["fastest"]) < 0.0 or t < float(session["fastest"]):
			session["fastest"] = t
	session["last_total"] = session_time(now)
	var items: Array = msg.get("items", [])
	session["gp"] = int(session["gp"]) + _add(session["loot"], items)
	var h: Dictionary = history.get(boss, {"key": key, "kills": 0, "actual": 0.0, "virtual": 0.0, "fastest": -1.0, "kc": 0, "loot": {}, "gp": 0})
	h["key"] = key
	h["kills"] = int(h["kills"]) + 1
	h["actual"] = float(h["actual"]) + maxf(delta, 0.0)
	h["virtual"] = float(h["virtual"]) + t
	if t > 0.0 and (float(h["fastest"]) < 0.0 or t < float(h["fastest"])):
		h["fastest"] = t
	h["kc"] = int(msg.get("kc", 0))
	h["gp"] = int(h["gp"]) + _add(h["loot"], items)
	history[boss] = h
	return true



static func _add(into: Dictionary, items: Array) -> int:
	var worth: = 0
	for r in items:
		var id: = int(r[0])
		var n: = int(r[1])
		var ge: = int(r[2]) if r.size() > 2 else 0
		worth += n * ge
		if into.has(id):
			into[id][1] = int(into[id][1]) + n
		else:
			into[id] = [id, n, ge, int(r[3]) if r.size() > 3 else 0]
	return worth



func session_time(now: float) -> float:
	if session.is_empty():
		return 0.0
	var paused: = now - float(session["pause_at"]) if bool(session["paused"]) else 0.0
	return maxf(0.0, now - float(session["start"]) + float(session["first"]) - float(session["pause_total"]) - paused)


func pause(now: float) -> void :
	if session.is_empty() or bool(session["paused"]):
		return
	session["paused"] = true
	session["pause_at"] = now


func resume(now: float) -> void :
	if session.is_empty() or not bool(session["paused"]):
		return
	session["pause_total"] = float(session["pause_total"]) + now - float(session["pause_at"])
	session["paused"] = false
	session["last_kill"] = now



func end(now: float, _switching: = false) -> void :
	if output_info and not session.is_empty():
		said.append_array(["Session Info", "-------------------------", "KPH: " + kph_text(kph_method), "Kills: %d" % int(session["kills"]), 
			"Avg Kill: " + clock(average()), "Idle Time: " + clock(idle()), "Session Time: " + clock(session_time(now)), "-------------------------"])
	session = {}



func check_timeout(now: float, minutes: int) -> bool:
	if minutes <= 0 or session.is_empty() or bool(session["paused"]):
		return false
	if now - float(session.get("last_kill", now)) >= minutes * 60.0:
		end(now)
		return true
	return false





func total_time() -> float:
	if session.is_empty():
		return 0.0
	return float(session["kill_sum"]) if virtual else float(session["last_total"])


func average() -> float:
	if session.is_empty():
		return -1.0
	var n: = int(session["timed"]) if virtual else int(session["kills"])
	return total_time() / n if n > 0 and total_time() > 0.0 else -1.0


func kph() -> float:
	var a: = average()
	return 3600.0 / a if a > 0.0 else 0.0



func kph_text(method: int) -> String:
	var k: = kph()
	match method:
		1: return str(int(round(k)))
		2: return str(int(ceil(k)))
		3: return str(int(k))
	return _places(k, 1)



func idle() -> float:
	if session.is_empty() or int(session["timed"]) < int(session["kills"]):
		return -1.0
	return maxf(0.0, float(session["last_total"]) - float(session["kill_sum"]))



func loot(all_time: bool) -> Dictionary:
	if session.is_empty():
		return {}
	if all_time:
		var h: Dictionary = history.get(session["boss"], {})
		return {"loot": h.get("loot", {}), "gp": int(h.get("gp", 0)), "kills": int(h.get("kills", 0)), "hours": float(h.get("actual", 0.0)) / 3600.0}
	return {"loot": session["loot"], "gp": int(session["gp"]), "kills": int(session["kills"]), "hours": float(session["last_total"]) / 3600.0}



func goal() -> Dictionary:
	if session.is_empty() or not goals.has(session["boss"]):
		return {}
	var g: Array = goals[session["boss"]]
	var total: = int(g[1]) - int(g[0])
	var done: = int(session["kc"]) - int(g[0])
	var left: = total - done
	var k: = kph()
	return {"start": int(g[0]), "end": int(g[1]), "done": clampi(done, 0, total), "left": maxi(left, 0), "total": total, 
		"pct": clampf(100.0 * done / maxf(total, 1), 0.0, 100.0), "ttg": (left / k * 3600.0) if k > 0.0 and left > 0 else (0.0 if left <= 0 else -1.0)}


func set_goal(boss: String, start: int, finish: int) -> void :
	if finish > start:
		goals[boss] = [start, finish]
	else:
		goals.erase(boss)
	save()



func overall() -> Dictionary:
	var t: = 0.0
	var n: = 0
	var fastest: = -1.0
	for b in history:
		var h: Dictionary = history[b]
		t += float(h["actual"])
		n += int(h["kills"])
		if float(h["fastest"]) > 0.0 and (fastest < 0.0 or float(h["fastest"]) < fastest):
			fastest = float(h["fastest"])
	return {"time": t, "kills": n, "avg": t / n if n > 0 else -1.0, "kph": n / (t / 3600.0) if t > 0.0 else 0.0, "fastest": fastest}



func lookup(boss: String) -> Dictionary:
	var h: Dictionary = history.get(boss, {})
	if h.is_empty():
		return {}
	var n: = int(h["kills"])
	var avg: = float(h["actual"]) / n if n > 0 else -1.0
	return {"key": h["key"], "actual": float(h["actual"]), "virtual": float(h["virtual"]), "kills": n, "fastest": float(h["fastest"]), 
		"kph": n / (float(h["actual"]) / 3600.0) if float(h["actual"]) > 0.0 else 0.0, "kc": int(h["kc"]), "avg": avg, 
		"est": avg * int(h["kc"]) if avg > 0.0 else -1.0}


func delete(boss: String) -> void :
	history.erase(boss)
	save()




func login(name: String) -> void :
	var who: = name.strip_edges().to_lower()
	if who == account:
		return
	save()
	account = who
	session = {}
	history = {}
	goals = {}
	var cfg: = ConfigFile.new()
	if account != "" and cfg.load(path) == OK:
		var sec: = account.replace(" ", "_")
		var h = cfg.get_value(sec, "history", {})
		var g = cfg.get_value(sec, "goals", {})
		history = h if h is Dictionary else {}
		goals = g if g is Dictionary else {}
		for b in history:
			var d: = {}
			for id in (history[b].get("loot", {}) as Dictionary):
				d[int(id)] = history[b]["loot"][id]
			history[b]["loot"] = d


func save() -> void :
	if account == "":
		return
	var cfg: = ConfigFile.new()
	cfg.load(path)
	var sec: = account.replace(" ", "_")
	cfg.set_value(sec, "history", history)
	cfg.set_value(sec, "goals", goals)
	cfg.save(path)





static func clock(secs: float) -> String:
	if secs < 0.0:
		return "N/A"
	var t: = int(secs)
	if t > 3600:
		return "%02d:%02d:%02d" % [t / 3600, (t % 3600) / 60, t % 60]
	return "%02d:%02d" % [t / 60, t % 60]



static func gp(n: float) -> String:
	if n >= 1000000000.0:
		return _places(n / 1000000000.0, 2) + "B"
	if n >= 1000000.0:
		return _places(n / 1000000.0, 2) + "M"
	if n >= 1000.0:
		return _places(n / 1000.0, 1) + "K"
	return _places(n, 1)


static func _places(v: float, n: int) -> String:
	var s: = String.num(v, n)
	if s.contains("."):
		s = s.rstrip("0").rstrip(".")
	return s

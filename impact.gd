extends Node
















const SAVE: = "user://impact.json"
const FX: = preload("res://fx.gd")


const TIER_OF: = {"unarmed": "light", "dagger": "light", "sword": "medium", "whip": "medium", "spear": "medium", "staff": "medium", 
	"axe": "axe", "blunt": "axe", "twohand": "heavy", "maul": "maul"}
const TIERS: = [["light", "Light (dagger, fists)"], ["medium", "Medium (sword, whip, spear)"], ["axe", "Axe, mace"], 
	["heavy", "Heavy (2h sword, godsword)"], ["maul", "Maul"]]

const ROWS: = [["stop", "Hitstop (ms)", 0.0, 200.0, 5.0], ["lean", "Lean of the one hit (degrees)", 0.0, 30.0, 1.0], 
	["push", "Slide of the one hit (tiles, drawn only)", 0.0, 0.6, 0.02], ["back", "Time to recover (ms)", 60.0, 600.0, 10.0], 
	["shake", "Camera impulse", 0.0, 0.3, 0.01], ["pitch", "Impact sound: pitch (x)", 0.4, 1.6, 0.05], ["gain", "Impact sound: volume (dB)", -30.0, 6.0, 1.0]]
const GENERAL: = [["spec", "Special attack: hitstop (x)", 1.0, 3.0, 0.05], ["block_stop", "Blocked: hitstop (ms)", 0.0, 200.0, 5.0], 
	["block_lean", "Blocked: recoil of the guard (degrees)", 0.0, 20.0, 1.0], ["parry_stop", "Parry: hitstop (ms)", 0.0, 250.0, 5.0], 
	["parry_lean", "Parry: recoil of the attacker (degrees)", 0.0, 30.0, 1.0], ["taken", "When I am hit: camera impulse (x)", 0.0, 3.0, 0.1], 
	["gap", "Hits this close count as one impact (ms)", 0.0, 400.0, 10.0], ["flash_ms", "Hit flash: length (ms)", 0.0, 300.0, 5.0], 
	["flash", "Hit flash: strength on whoever is hit (0 = off)", 0.0, 3.0, 0.05], ["flash_me", "Hit flash: strength on me, red (0 = off)", 0.0, 3.0, 0.05], 
	["kb_ease", "Knockback: time of the slide after the hold (ms)", 40.0, 400.0, 10.0], ["kb_dust", "Knockback: dust at the feet (radius, 0 = off)", 0.0, 2.0, 0.05], 
	["kb_wall", "Knockback into a wall: extra hold (ms)", 0.0, 200.0, 5.0], 
	["shot_stop", "Arrow or spell hit: hold of whoever is hit (ms)", 0.0, 120.0, 5.0], ["monster_stop", "A monster's blow: hold of both, the monster when it is close (ms)", 0.0, 150.0, 5.0], 
	["dodge_hold", "Perfect dodge: everyone else holds (ms)", 0.0, 300.0, 10.0], ["whiff_lean", "A swing that hits nothing: stumble forward (degrees, 0 = off)", 0.0, 25.0, 1.0], 
	["squash", "Hit: squash of the model at a medium weight (x, 0 = off)", 0.0, 0.4, 0.01]]
const DEFAULTS: = {
	"on": true, 
	"light": {"stop": 25.0, "lean": 4.0, "push": 0.0, "back": 140.0, "shake": 0.02, "pitch": 1.25, "gain": -12.0}, 
	"medium": {"stop": 40.0, "lean": 8.0, "push": 0.0, "back": 200.0, "shake": 0.035, "pitch": 1.0, "gain": -8.0}, 
	"axe": {"stop": 60.0, "lean": 11.0, "push": 0.06, "back": 240.0, "shake": 0.05, "pitch": 0.85, "gain": -6.0}, 
	"heavy": {"stop": 85.0, "lean": 15.0, "push": 0.14, "back": 320.0, "shake": 0.07, "pitch": 0.72, "gain": -4.0}, 
	"maul": {"stop": 100.0, "lean": 18.0, "push": 0.2, "back": 380.0, "shake": 0.09, "pitch": 0.6, "gain": -3.0}, 
	"general": {"spec": 1.5, "block_stop": 50.0, "block_lean": 6.0, "parry_stop": 110.0, "parry_lean": 14.0, "taken": 1.5, "gap": 120.0, "flash_ms": 90.0, "flash": 0.9, "flash_me": 0.5, "kb_ease": 140.0, "kb_dust": 0.6, "kb_wall": 50.0, "shot_stop": 30.0, "monster_stop": 45.0, "dodge_hold": 220.0, "whiff_lean": 9.0, "squash": 0.08}}

var cfg: Dictionary = {}
var player: Node3D
var sfx: Node
var log_on: = false
var counts: = {"hit": 0, "merged": 0, "block": 0, "parry": 0, "skipped": 0}
var _last: = {}
var _leans: = {}
var _t: = 0.0
var no_flash: = false


func _ready() -> void :
	process_priority = 1000
	cfg = DEFAULTS.duplicate(true)
	if FileAccess.file_exists(SAVE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if typeof(d) == TYPE_DICTIONARY:
			for k in d:
				if typeof(d[k]) == TYPE_DICTIONARY and cfg.has(k):
					for kk in d[k]:
						if (cfg[k] as Dictionary).has(kk):
							cfg[k][kk] = float(d[k][kk])
				elif k == "on":
					cfg["on"] = bool(d[k])


func save() -> void :
	var f: = FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(cfg))


func reset() -> void :
	var on: bool = cfg["on"]
	cfg = DEFAULTS.duplicate(true)
	cfg["on"] = on
	save()


func is_on() -> bool:
	return bool(cfg["on"])


func tier_of(cls: String) -> String:
	if cls.begins_with("@"):
		return cls.substr(1) if cfg.has(cls.substr(1)) else "medium"
	return str(TIER_OF.get(cls, ""))



func weight_up(cls: String, up: int) -> String:
	var order: = ["light", "medium", "axe", "heavy", "maul"]
	return order[mini(order.find(str(TIER_OF.get(cls, "medium"))) + up, order.size() - 1)]


func _g(key: String) -> float:
	return float(cfg["general"][key])





func hit(attacker: Node3D, target: Node3D, cls: String, special: bool, mine: bool, on_me: bool, stop_ms: = 0.0, from_npc: = false) -> bool:
	if not is_on():
		return false
	_flash(target, on_me)
	var tier: = tier_of(cls)
	if tier == "":

		counts["skipped"] += 1
		var stop_s: = _g("monster_stop" if from_npc else "shot_stop") / 1000.0
		_hold(target, stop_s)
		if from_npc and attacker != null and target != null and attacker.global_position.distance_to(target.global_position) < 3.5:
			_hold(attacker, stop_s)
		if target != null and _fresh(target):
			_lean(target, _dir(attacker, target), 4.0, 0.0, 0.03, 0.16, _g("squash") * 0.5)
		if on_me and player != null:
			player.shake(0.08 * _g("taken"), 0.2)
		return true
	var c: Dictionary = cfg[tier]
	var stop: = (stop_ms if stop_ms > 0.0 else float(c["stop"])) / 1000.0 * (_g("spec") if special else 1.0)
	_hold(attacker, stop)
	_hold(target, stop)
	if target != null and not _fresh(target):
		counts["merged"] += 1
		if log_on:
			print("IMPACT merged %s" % cls)
		return true
	counts["hit"] += 1
	if target != null:
		_lean(target, _dir(attacker, target), float(c["lean"]), float(c["push"]), maxf(stop, 0.03), float(c["back"]) / 1000.0, _g("squash") * float(c["lean"]) / 8.0)
	if (mine or on_me) and player != null:
		player.shake(float(c["shake"]) * (_g("taken") if on_me else 1.0), 0.1 + stop)
	if sfx != null and (mine or on_me) and target != null:
		sfx.play_at("c_hit", target.global_position, float(c["gain"]), float(c["pitch"]))
	if log_on:
		print("IMPACT hit %s %s stop=%d spec=%d mine=%d on_me=%d" % [cls, tier, int(stop * 1000.0), int(special), int(mine), int(on_me)])
	return true




func blocked(attacker: Node3D, blocker: Node3D, parry: bool) -> bool:
	if not is_on():
		return false
	var stop: = _g("parry_stop" if parry else "block_stop") / 1000.0
	_hold(attacker, stop)
	_hold(blocker, stop)
	if blocker != null:
		_last[blocker.get_instance_id()] = _t
	counts["parry" if parry else "block"] += 1
	if parry:
		if attacker != null:
			_lean(attacker, _dir(blocker, attacker), _g("parry_lean"), 0.1, maxf(stop, 0.03), 0.35)
		if blocker != null:
			var at: = blocker.global_position + Vector3(0, 1.3, 0)
			FX.hit_spark(blocker.get_parent(), at)
			FX.hit_spark(blocker.get_parent(), at + Vector3(0, 0.25, 0))
			FX.shockwave(blocker.get_parent(), blocker.global_position + Vector3(0, 0.1, 0), 1.4)
	elif blocker != null:
		_lean(blocker, _dir(attacker, blocker), _g("block_lean"), 0.05, maxf(stop, 0.03), 0.16)
	if log_on:
		print("IMPACT %s stop=%d" % ["parry" if parry else "block", int(stop * 1000.0)])
	return true



func knocked(n: Dictionary, wall: bool) -> void :
	var v: Node3D = n["visual"]
	if wall:
		_hold(v, _g("kb_wall") / 1000.0)
	var held: = float(v.get("stop_left")) if v != null and "stop_left" in v else 0.0
	var ease_s: = _g("kb_ease") / 1000.0
	var now: = Time.get_ticks_msec() / 1000.0
	n["kb_hold"] = now + held
	n["kb_end"] = now + held + ease_s
	n["kb_rate"] = 3.0 / ease_s
	var dust: = _g("kb_dust")
	if dust > 0.0:
		var node: Node3D = n["node"]
		FX.shockwave(node.get_parent(), node.global_position + Vector3(0, 0.1, 0), dust * (1.6 if wall else 1.0))



func stumble(v: Node3D, seconds: float) -> void :
	if is_on() and v != null:
		_lean(v, - _dir(null, v), _g("whiff_lean"), 0.0, 0.1, maxf(seconds, 0.2))



func active() -> int:
	return _leans.size()


func summary() -> String:
	return "on=%d hit=%d merged=%d block=%d parry=%d skipped=%d leaning=%d" % [int(is_on()), counts["hit"], counts["merged"], counts["block"], counts["parry"], counts["skipped"], _leans.size()]


func _flash(v: Node3D, on_me: bool) -> void :
	if v == null or not is_instance_valid(v) or not v.has_method("flash") or no_flash:
		return
	var k: = _g("flash_me" if on_me else "flash")
	if k > 0.0:
		v.flash((Color(1.0, 0.2, 0.15) if on_me else Color.WHITE) * k, _g("flash_ms") / 1000.0)


func _hold(v: Node3D, seconds: float) -> void :
	if v != null and is_instance_valid(v) and seconds > 0.0 and v.has_method("hitstop") and not v.has_meta("steady"):
		v.hitstop(seconds)



func _fresh(v: Node3D) -> bool:
	var id: = v.get_instance_id()
	var fresh: = _t - float(_last.get(id, -10.0)) >= _g("gap") / 1000.0
	if fresh:
		_last[id] = _t
	return fresh



func _dir(from: Node3D, to: Node3D) -> Vector3:
	if to == null:
		return Vector3.ZERO
	var d: = Vector3.ZERO
	if from != null and is_instance_valid(from):
		d = to.global_position - from.global_position
	d.y = 0.0
	if d.length() < 0.05:
		var yaw: = to.global_rotation.y
		d = - Vector3(sin(yaw), 0.0, cos(yaw))
	return d.normalized()


func _lean(v: Node3D, dir: Vector3, deg: float, push: float, out: float, back: float, squash: = 0.0) -> void :
	if v == null or (deg <= 0.0 and push <= 0.0) or v.has_meta("steady"):
		return
	var id: = v.get_instance_id()
	var off: = Vector3.ZERO
	var size: = v.scale
	if _leans.has(id):
		off = _leans[id]["off"]
		size = _leans[id]["size"]
	_leans[id] = {"v": v, "dir": dir, "deg": deg, "push": push, "out": out, "back": maxf(back, 0.05), "t": 0.0, "off": off, "size": size, "squash": squash}


func _process(delta: float) -> void :
	_t += delta
	if _leans.is_empty():
		return
	for id in _leans.keys():
		var l: Dictionary = _leans[id]
		var v = l["v"]
		if not is_instance_valid(v):
			_leans.erase(id)
			continue
		l["t"] = float(l["t"]) + delta
		var t: float = l["t"]
		var out: float = l["out"]
		var k: = 0.0
		if t < out:
			k = 1.0 - pow(1.0 - t / out, 3.0)
		elif t < out + float(l["back"]):
			var b: = (t - out) / float(l["back"])
			k = 1.0 - b * b * (3.0 - 2.0 * b)
		var done: = t >= out + float(l["back"])
		_pose(v as Node3D, l, 0.0 if done else k)
		var sq: float = float(l["squash"]) * (0.0 if done else k)
		(v as Node3D).scale = (l["size"] as Vector3) * Vector3(1.0 + sq * 0.5, 1.0 - sq, 1.0 + sq * 0.5)
		if done:
			_leans.erase(id)




func _pose(v: Node3D, l: Dictionary, k: float) -> void :
	if player != null and v == player.get("character") and float(player.get("roll_u")) >= 0.0:
		return
	var yaw: = v.rotation.y
	var local: Vector3 = (l["dir"] as Vector3).rotated(Vector3.UP, - yaw)
	var a: = deg_to_rad(float(l["deg"])) * k
	v.rotation.x = a * local.z
	v.rotation.z = - a * local.x
	var parent: = v.get_parent() as Node3D
	var world_off: Vector3 = (l["dir"] as Vector3) * float(l["push"]) * k
	var off: Vector3 = parent.global_transform.basis.inverse() * world_off if parent != null else world_off
	if player != null and v == player.get("character"):
		v.position = off
	else:
		v.position += off - (l["off"] as Vector3)
	l["off"] = off

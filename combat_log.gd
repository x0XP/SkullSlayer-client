extends Control





signal command(line: String)

const FILE: = "user://combat_log.txt"
const MAX_BYTES: = 10 * 1024 * 1024
const LINES: = 16
const DPS_SPAN: = 10.0

var on: = false
var preset: = ""
var _panel: PanelContainer
var _head: Label
var _body: Label
var _lines: Array = []
var _file: FileAccess
var _t0: = -1.0
var _now: = 0.0
var _hits: Array = []
var _first_hit: = -1.0
var _s: = {}
var _swing: = {}


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.06, 0.72)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = Vector2(8, 104)
	add_child(_panel)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(v)
	_head = _label(Color(0.95, 0.82, 0.5))
	v.add_child(_head)
	_body = _label(Color(0.86, 0.9, 0.96))
	v.add_child(_body)
	_reset_totals()
	visible = false


func _label(col: Color) -> Label:
	var l: = Label.new()
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _reset_totals() -> void :
	_s = {"swings": 0, "hit": 0, "zero": 0, "miss": 0, "dodged": 0, "parried": 0, "blocked": 0, "whiff": 0, "dmg": 0, "spent": 0.0, "back": 0.0, 
		"stack": 0, "specials": 0, "taken": 0, "mydodge": 0, "myperfect": 0, "myparry": 0, "myblock": 0}
	_hits.clear()
	_first_hit = -1.0
	_t0 = -1.0



func set_on(want: bool) -> void :
	on = want
	visible = want
	command.emit("combatlog %d" % (1 if want else 0))
	if want:
		_lines.clear()
		_reset_totals()
		_open_file()
		_write("---- combat log on: %s, preset %s ----" % [Time.get_datetime_string_from_system(false, true), preset if preset != "" else "?"])
		_show()
	elif _file != null:
		_file.close()
		_file = null



func resend() -> void :
	if on:
		command.emit("combatlog 1")




func set_preset(to: String) -> void :
	_pending = to
	_pending_left = 0.5
	if preset == "":
		preset = to


var _pending: = ""
var _pending_left: = 0.0


func _process(delta: float) -> void :
	if _pending_left <= 0.0:
		return
	_pending_left -= delta
	if _pending_left > 0.0 or _pending == preset:
		return
	preset = _pending
	if on:
		_reset_totals()
		_push("==== preset: %s ====" % preset)
		_show()


func _open_file() -> void :
	if FileAccess.file_exists(FILE):
		_file = FileAccess.open(FILE, FileAccess.READ_WRITE)
		if _file != null and _file.get_length() < MAX_BYTES:
			_file.seek_end()
			return
	_file = FileAccess.open(FILE, FileAccess.WRITE)


func _write(line: String) -> void :
	if _file != null:
		_file.store_line(line)
		_file.flush()


func _push(line: String) -> void :
	_lines.append(line)
	while _lines.size() > LINES:
		_lines.pop_front()
	_write(line)


func _who(kind, id) -> String:
	return ("player %d" % int(id)) if str(kind) == "p" else ("bot" if int(id) >= 4000000 else "npc")



func on_clog(msg: Dictionary) -> void :
	if not on:
		return
	_now = float(msg.get("k", 0)) / 30.0
	if _t0 < 0.0:
		_t0 = _now
	var stamp: = "%7.2f " % (_now - _t0)
	for e in msg.get("l", []):
		var line: = _format(e)
		if line != "":
			_push(stamp + line)
	_show()


func _format(e: Array) -> String:
	match str(e[0]):
		"swing":
			_s["swings"] += 1
			var kind: = str(e[2])
			if kind == "spec" or kind == "instant":
				_s["specials"] += 1
			_swing[int(e[1])] = kind
			if _swing.size() > 40:
				_swing.erase(_swing.keys()[0])
			var gap: = int(e[10])
			return "#%d %s%s  startup %d | active %d | recovery %d = %d ms   %s  x%s  stamina %d%s" % [int(e[1]), kind.to_upper() if kind in ["spec", "instant", "power", "jump"] else kind, 
				(" %d" % int(e[3])) if kind in ["opener", "middle", "finisher"] else "", int(e[4]), int(e[5]), int(e[6]), int(e[7]), str(e[8]), _num(float(e[13])), int(float(e[11])), 
				"  (cut in)" if gap < 0 and kind == "spec" else ("  (%d ms after the last)" % gap if gap >= 0 and gap < 2000 else "")]
		"cut":
			return "     #%d cut short at %d ms by the special" % [int(e[1]), int(e[2])]
		"contact", "fire":
			return ""
		"hit":
			var res: = str(e[4])
			var dmg: = int(e[5])
			var mods: = str(e[12])
			var at: = (" at %d ms" % int(e[8])) if int(e[8]) >= 0 else ""
			var what: = ""
			if res == "hit" or res == "zero":
				if mods.contains("block") and not mods.contains("guardbreak"):
					_s["blocked"] += 1
				_s["hit" if dmg > 0 else "zero"] += 1
				_s["dmg"] += dmg
				if dmg > 0:
					_hits.append([_now, dmg])
					if _first_hit < 0.0:
						_first_hit = _now
				what = "HIT %d (of %d, max %d)" % [dmg, int(e[6]), int(e[7])] if dmg != int(e[6]) else "HIT %d (max %d)" % [dmg, int(e[7])]
				if mods != "":
					what += "  [%s]" % mods.replace("+", ", ")
				if int(e[9]) >= 2:
					_s["stack"] = maxi(int(_s["stack"]), int(e[10]))
					what += "  STACK %d" % int(e[10])
			else:
				_s[res if _s.has(res) else "miss"] += 1
				what = {"miss": "miss", "dodged": "DODGED", "parried": "PARRIED (I am staggered)", "immune": "no effect (protected)"}.get(res, res)
			return "     %s on %s%s%s" % [what, _who(e[2], e[3]), at, "  special" if int(e[11]) == 1 else ""]
		"end":
			if int(e[3]) == 0:
				_s["whiff"] += 1
				return "     whiff (nothing in reach)"
			return ""
		"stam":
			var change: = float(e[2])
			if change < 0.0:
				_s["spent"] -= change
			else:
				_s["back"] += change
			var why: = str(e[1])
			if why in ["swing", "finisher", "power"]:
				return ""
			return "     stamina %s%s %s -> %d" % ["+" if change >= 0.0 else "", _num(change), {"perfectdodge": "perfect dodge", "recover": "out of exhaustion"}.get(why, why), int(float(e[3]))]
		"exh":
			return "     EXHAUSTED for %d ms" % int(e[1])
		"dash":
			return "%s %d ms: untouchable %d - %d ms, perfect within %d ms" % [str(e[1]), int(e[2]), int(e[3]), int(e[4]), int(e[5])]
		"def":
			var w: = str(e[1])
			if w == "dodge":
				_s["mydodge"] += 1
			elif w == "perfectdodge":
				_s["myperfect"] += 1
			elif w == "parry":
				_s["myparry"] += 1
			elif w == "block":
				_s["myblock"] += 1
			return "     %s  (%d ms %s)" % [{"dodge": "I DODGED", "perfectdodge": "PERFECT DODGE", "parry": "I PARRIED", "block": "I blocked", "guardbreak": "MY GUARD BROKE"}.get(w, w), 
				int(e[3]), "into the dodge" if w.contains("dodge") else "after raising the guard"]
		"taken":
			_s["taken"] += int(e[3])
			return "     took %d  (hp %d)%s" % [int(e[3]), int(e[4]), ("  [%s]" % str(e[5])) if str(e[5]) != "" else ""]
	return ""


func _num(v: float) -> String:
	var s: = "%.2f" % v
	while s.ends_with("0") and not s.ends_with(".0"):
		s = s.substr(0, s.length() - 1)
	return s.trim_suffix(".0")


func _show() -> void :
	while not _hits.is_empty() and _now - float(_hits[0][0]) > DPS_SPAN:
		_hits.pop_front()
	var recent: = 0
	for h in _hits:
		recent += int(h[1])
	var span: = clampf(_now - _first_hit, 1.0, DPS_SPAN) if _first_hit >= 0.0 else 1.0
	var total_span: = maxf(_now - _first_hit, 1.0) if _first_hit >= 0.0 else 1.0
	var landed: int = int(_s["hit"]) + int(_s["zero"])
	var rolled: int = landed + int(_s["miss"])
	_head.text = "COMBAT LOG   preset: %s\nswings %d (specials %d, whiffs %d)   landed %d / %d rolls (%d%%)   dodged %d  parried %d  blocked %d\ndamage %d   per second: %.1f now, %.1f overall   biggest stack %d\nstamina spent %d, back %d   me: dodges %d (perfect %d), parries %d, blocks %d, taken %d" % [
		preset if preset != "" else "?", int(_s["swings"]), int(_s["specials"]), int(_s["whiff"]), landed, rolled, (landed * 100 / rolled) if rolled > 0 else 0, 
		int(_s["dodged"]), int(_s["parried"]), int(_s["blocked"]), int(_s["dmg"]), float(recent) / span, float(_s["dmg"]) / total_span, int(_s["stack"]), 
		int(float(_s["spent"])), int(float(_s["back"])), int(_s["mydodge"]) + int(_s["myperfect"]), int(_s["myperfect"]), int(_s["myparry"]), int(_s["myblock"]), int(_s["taken"])]
	_body.text = "\n".join(_lines)



func summary() -> String:
	return "swings=%d hits=%d miss=%d dmg=%d lines=%d preset=%s" % [int(_s["swings"]), int(_s["hit"]), int(_s["miss"]), int(_s["dmg"]), _lines.size(), preset]

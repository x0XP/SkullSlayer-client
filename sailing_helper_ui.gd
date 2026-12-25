extends "res://quest_step_ui.gd"






const MOD: = "mod_sailing_helper"
const LOW_HULL: = 0.5
const RAPID_NEAR: = 40.0
const SAFE: = Color8(80, 220, 235)
const DANGER: = Color8(240, 80, 70)
const CAUTION: = Color8(235, 165, 40)
const PARTS: = ["sh_heading", "sh_boost", "sh_rapids", "sh_hull", "sh_hull_warn"]

var chat: Node
var player: Node3D
var _warned: = false
var _lines: = ""
var _hull: = Color.WHITE
var _hull_text: = ""
var _rapid_text: = ""
var _rapid_colour: = SAFE
var _rapid: Label
var _last: = {}
var _sig: = ""


func _ready() -> void :
	super._ready()
	_rapid = _label(SAFE)


func _on(part: String) -> bool:
	return Mods.on(side, part)


func _settings_sig() -> String:
	var out: = ""
	for k in PARTS:
		out += "1" if _on(k) else "0"
	return out



func on_sailing_state(m: Dictionary) -> void :
	if int(m.get("on", 0)) != 1:
		msg = {}
		_last = {}
		_warned = false
		return
	_last = m
	_sig = _settings_sig()
	var frame: Array = m.get("frame", [0.0, 0.0, 0.0, 0.0])
	var lines: Array = []
	if _on("sh_heading"):
		var yaw: = float(frame[2])

		var heading: = fposmod(rad_to_deg(atan2( - sin(yaw), - cos(yaw))), 360.0)
		var points: = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
		lines.append("Heading %d %s" % [int(round(heading)) % 360, points[int(round(heading / 45.0)) % 8]])
		lines.append("Speed %.1f tiles/s" % absf(float(m.get("speed", 0.0))))
	var boost: = float(m.get("boostLeft", 0.0))
	if _on("sh_boost") and boost > 0.0:
		lines.append("Speed boost %s" % _clock(boost))
	_lines = "\n".join(lines)
	var rapid: = _nearest_rapid(m, float(frame[0]), float(frame[1])) if _on("sh_rapids") else []
	_rapid_text = String(rapid[0]) if not rapid.is_empty() else ""
	_rapid_colour = rapid[1] if not rapid.is_empty() else SAFE
	var max_hp: = float(m.get("hullMax", 0.0))
	var hp: = float(m.get("hullHp", max_hp))
	_hull_text = ""
	if max_hp > 0.0:
		var share: = hp / max_hp
		if _on("sh_hull"):
			_hull_text = "Hull %d / %d" % [int(hp), int(max_hp)]
			_hull = GOOD if share > 0.6 else (CAUTION if share > LOW_HULL * 0.6 else DANGER)
		if share < LOW_HULL and not _warned and chat != null and Mods.on(side, MOD) and _on("sh_hull_warn"):
			_warned = true
			chat.add_message("<col=ff3030>Your boat's hull is low: %d / %d.</col>" % [int(hp), int(max_hp)])
		elif share >= LOW_HULL:
			_warned = false
	msg = {"quest": "Sailing"}
	_refresh()



func _nearest_rapid(m: Dictionary, x: float, y: float) -> Array:
	var best: = RAPID_NEAR
	var out: = []
	var resist: = int(m.get("rapidResistance", 0))
	for r in m.get("rapids", []):
		var d: = Vector2(float(r[0]) + float(r[2]) * 0.5 - x, float(r[1]) + float(r[3]) * 0.5 - y).length()
		if d < best:
			best = d
			var safe: = resist >= int(r[4])
			out = ["Rapids %d tiles: %s" % [int(round(d)), "safe" if safe else "dangerous"], SAFE if safe else DANGER]
	return out


func _clock(seconds: float) -> String:
	var s: = int(ceil(seconds))
	return "%d:%02d" % [floori(s / 60.0), s % 60]


func box_size() -> Vector2:
	return Vector2(WIDTH, LINE * 7 + PAD * 2.0) * _k()



static func home_below(vp: Vector2) -> Vector2:
	return preload("res://courier_step_ui.gd").home_below(vp) + Vector2(0, 150.0 * preload("res://ui_scale.gd").overlay())


func _refresh() -> void :
	if msg.is_empty():
		return
	var k: = _k()
	var inner: = (WIDTH - PAD * 2.0) * k
	var line: = _step.get_line_height() + _step.get_theme_constant("line_spacing")
	_name.text = "Sailing"
	_name.position = Vector2(PAD * k, PAD * k)
	_name.size = Vector2(inner, line)
	_step.text = _lines
	_step.add_theme_color_override("font_color", TEXT)
	_step.position = Vector2(PAD * k, PAD * k + line)
	_step.size = Vector2(inner, 0)
	var rows: = mini(_step.get_line_count(), 5) if _lines != "" else 0
	_step.size = Vector2(inner, line * rows)
	var y: = PAD * k + line * (rows + 1)
	_rapid.visible = _rapid_text != ""
	if _rapid.visible:
		_rapid.text = _rapid_text
		_rapid.add_theme_color_override("font_color", _rapid_colour)
		_rapid.position = Vector2(PAD * k, y)
		_rapid.size = Vector2(inner, line)
		_rapid.clip_text = true
		y += line
	_items.visible = _hull_text != ""
	if _items.visible:
		_items.text = _hull_text
		_items.add_theme_color_override("font_color", _hull)
		_items.position = Vector2(PAD * k, y)
		_items.size = Vector2(inner, line)
		y += line
	_back.size = Vector2(WIDTH * k, y + PAD * k)


func _process(_delta: float) -> void :
	if not _last.is_empty() and _settings_sig() != _sig:
		on_sailing_state(_last)
	visible = not msg.is_empty() and Mods.on(side, MOD) and (_lines != "" or _rapid_text != "" or _hull_text != "")

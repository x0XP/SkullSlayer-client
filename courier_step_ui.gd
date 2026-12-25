extends "res://quest_step_ui.gd"




var player: Node3D
var _base: = ""
var _clock: = 0.0


func _ready() -> void :
	super._ready()
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func on_courier(m: Dictionary) -> void :
	if m.has("off"):
		msg = {}
		_base = ""
		return
	_base = String(m["text"])
	msg = {"quest": String(m["title"]), "text": _base, "x": float(m["x"]), "y": float(m["y"])}
	_update_text()



static func home_below(vp: Vector2) -> Vector2:
	return preload("res://quest_step_ui.gd").home(vp) + Vector2(0, 150.0 * preload("res://ui_scale.gd").overlay())



func _where() -> String:
	if player == null or msg.is_empty():
		return ""
	var dx: = float(msg["x"]) - player.global_position.x
	var dy: = float(msg["y"]) + player.global_position.z
	var dist: = Vector2(dx, dy).length()
	if dist < 6.0:
		return "you are here"
	var dirs: = ["east", "north-east", "north", "north-west", "west", "south-west", "south", "south-east"]
	var angle: = fposmod(atan2(dy, dx), TAU)
	return "%d tiles %s" % [int(round(dist)), dirs[int(round(angle / (TAU / 8.0))) % 8]]


func _update_text() -> void :
	if msg.is_empty():
		return
	var w: = _where()
	msg["text"] = _base + ("\n" + w.capitalize() if w != "" else "")
	_refresh()


func _process(delta: float) -> void :
	visible = not msg.is_empty() and Mods.on(side, "mod_sailing_helper") and Mods.on(side, "sh_courier")
	_clock += delta
	if _clock >= 0.5:
		_clock = 0.0
		_update_text()

extends RefCounted






const Mods: = preload("res://mods.gd")

const SETTING: = {"price": "cc_price", "lvl": "cc_lvl", "clues": "cc_clues", "kc": "cc_kc", "qp": "cc_qp", "pb": "cc_pb", "duels": "cc_duels", "lms": "cc_lms", 
	"sw": "cc_sw", "cmb": "cc_cmb", "task": "sl_task_cmd"}



static func text_for(m: Dictionary, side: Node) -> String:
	var typed: = str(m.get("text", ""))
	if not m.has("ans") or not Mods.on(side, "mod_chat_commands"):
		return typed
	var key: String = SETTING.get(str(m.get("cmd", "")), "")
	if key == "":
		return typed
	if key == "sl_task_cmd" and not Mods.on(side, "mod_slayer"):
		return typed
	var on = side.settings.get(key, Mods.defaults().get(key, true)) if side != null else Mods.defaults().get(key, true)
	return str(m["ans"]) if bool(on) else typed

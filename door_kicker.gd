extends Node






const Mods: = preload("res://mods.gd")
const MOD: = "mod_door_kicker"
const ANIM: = "a423"

var main: Node


func on_door(x: int, z: int, level: int) -> void :
	if main == null or main.player == null or not Mods.on(main.side, MOD):
		return
	var key: = "%d,%d,%d" % [x, z, level]
	if main.doors.has(key) and bool(main.doors[key].get("open", false)):
		return
	if not _name_at(x, z, level).ends_with("Door"):
		return
	main.player.character.play_once(ANIM)


func _name_at(x: int, z: int, level: int) -> String:
	var it = main.interact
	if it == null:
		return ""
	for r in it._region(floori(x / 64.0), floori(z / 64.0)):
		if int(r[0]) == x and int(r[1]) == z and int(r[2]) == level:
			var d = it.defs.get(str(int(r[3])))
			if d != null:
				return str(d[0])
	return ""

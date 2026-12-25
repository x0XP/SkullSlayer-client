extends Node













const Mods: = preload("res://mods.gd")
const Swim: = preload("res://swimming.gd")

const THRALLS: = [10878, 10879, 10880, 10881, 10882, 10883, 10884, 10885, 10886]

const RANDOM_EVENTS: = [307, 312, 314, 322, 326, 327, 375, 376, 380, 390, 5426, 5429, 5430, 5431, 5432, 5436, 5437, 5438, 5439, 5440, 5441, 5510, 
	6738, 6743, 6744, 6746, 6747, 6748, 6749, 6750, 6751, 6752, 6753, 6754, 6755, 12551, 12552, 13443, 13444, 13445, 13446]
const THRALL_KEY0: = 12000000
const EVENT_KEY0: = 13000000
const PET_KEY0: = 8000000
const WILD_NEAR: = 40

var main
var _active: = false
var _inputs: = ""
var _dead: = {}
var _self_hidden: = false
var _mates: = false


func _on() -> bool:
	return main != null and main.side != null and Mods.on(main.side, "mod_entity_hider")


func _opt(key: String) -> bool:
	return Mods.on(main.side, key)



func on_world(msg: Dictionary) -> void :
	if not _on():
		if _active:
			refresh()
		return
	var npcs = main.npcs
	var wild: int = int(main.player.wild_level) if main.player != null else 0
	_mates = not (msg.get("mate", []) as Array).is_empty()
	var inputs: = "%d|%s|%s|%s|%s" % [wild, npcs.foes.keys(), npcs.targeting_me.keys(), _mates, npcs.force_tags]
	if inputs != _inputs:
		_inputs = inputs
		refresh()
		return
	var near_wild: = _near_wild()
	for slot in npcs.others:
		if near_wild or not npcs.others[slot].has("eh_seen"):
			_player(slot)



func refresh() -> void :
	if main == null or main.npcs == null:
		return
	var on: = _on()
	if not on and not _active:
		return
	_active = on
	var npcs = main.npcs
	for key in npcs.npcs:
		_show(npcs.npcs, key, on and _npc_hidden(key, npcs.npcs[key]))
	for slot in npcs.others:
		_player(slot)
	if npcs.projectiles != null:
		npcs.projectiles.visible = not (on and _opt("eh_projectiles"))
	_mine(on and _opt("eh_self"))


func on_setting(key: String, _value) -> void :
	if key == "mod_entity_hider" or key.begins_with("eh_"):
		_inputs = ""
		refresh()


func on_npc(key: int, _id: = 0) -> void :
	_dead.erase(key)
	if main.npcs.npcs.has(key):
		_show(main.npcs.npcs, key, _on() and _npc_hidden(key, main.npcs.npcs[key]))


func on_npc_changed(key: int, _id: = 0) -> void :
	if main.npcs.npcs.has(key):
		_show(main.npcs.npcs, key, _on() and _npc_hidden(key, main.npcs.npcs[key]))


func on_npc_died(key: int, _id: = 0) -> void :
	_dead[key] = true
	on_npc_changed(key)


func on_pview(msg: Dictionary) -> void :
	var slot: = int(msg.get("slot", -1))
	if main.npcs.others.has(slot):
		_player(slot)


func clear() -> void :
	_dead.clear()
	_inputs = ""


func _player(slot: int) -> void :
	main.npcs.others[slot]["eh_seen"] = true
	_show(main.npcs.others, slot, _active and _player_hidden(slot))


func _show(table: Dictionary, key: int, hide: bool) -> void :
	var n: Dictionary = table[key]
	if bool(n.get("eh_hide", false)) == hide:
		return
	n["eh_hide"] = hide
	var npcs = main.npcs
	(n["node"] as Node3D).visible = not hide and bool(n.get("floor_shown", true)) and (table != npcs.npcs or npcs._store_pet_shown(key))


func _mine(hide: bool) -> void :
	if main.player == null or main.player.character == null:
		return
	if hide:
		main.player.character.visible = false
	elif _self_hidden:
		main.player.character.visible = true
	_self_hidden = hide


func _near_wild() -> bool:
	if main.player == null:
		return false
	var x: = int(main.player.pos.x)
	var y: = int( - main.player.pos.y)
	return x >= 2944 - WILD_NEAR and x < 3392 + WILD_NEAR and ((y >= 3520 - WILD_NEAR and y < 3968 + WILD_NEAR) or (y >= 9920 - WILD_NEAR and y < 10368 + WILD_NEAR))


func _pvp_here() -> bool:
	return (main.player != null and int(main.player.wild_level) > 0) or not main.npcs.foes.is_empty() or main.npcs.force_tags or _mates


static func _norm(name: String) -> String:
	return name.to_lower().replace("_", " ").replace(char(160), " ").strip_edges()


func _player_hidden(slot: int) -> bool:
	var npcs = main.npcs
	if npcs.foes.has(slot) or _pvp_here():
		return false
	var node: Node3D = npcs.others[slot]["node"]
	if Swim.wilderness_tile(int(floor(node.position.x)), int(floor( - node.position.z))):
		return false
	var name: = _norm(str(npcs.player_info.get(slot, {}).get("name", "")))
	if name == "":
		return _opt("eh_others")
	if main.social != null and main.social.friends.any( func(f): return _norm(str(f[0])) == name):
		return _opt("eh_friends")
	var channel = main.side.groups_ui.state.get("channel") if main.side.groups_ui != null else null
	if channel is Dictionary and (channel.get("members", []) as Array).any( func(m): return _norm(str(m[0])) == name):
		return _opt("eh_channel")
	if npcs.clan_members.has(name):
		return _opt("eh_clan")
	if main.social != null and main.social.ignores.any( func(i): return _norm(str(i)) == name):
		return _opt("eh_ignores")
	return _opt("eh_others")



func _npc_hidden(key: int, n: Dictionary) -> bool:
	var npcs = main.npcs
	var id: = int(n["id"])
	if npcs.is_pet(key) and ((key - PET_KEY0) % 500000) % 4096 != npcs.my_slot:
		return _opt("eh_pets")
	if _dead.has(key) and _opt("eh_dead"):
		return true
	if npcs.targeting_me.has(key):
		return _opt("eh_attackers")
	if id in THRALLS or (key >= THRALL_KEY0 and key < THRALL_KEY0 + 1000000):
		return _opt("eh_thralls")
	if (id in RANDOM_EVENTS or (key >= EVENT_KEY0 and key < EVENT_KEY0 + 1000000)) and key != EVENT_KEY0 + npcs.my_slot:
		return _opt("eh_random")
	if _opt("eh_npcs"):
		return true
	var list: = str(main.side.settings.get("eh_npc_names", "")).strip_edges()
	if list == "":
		return false
	var name: = _norm(str(npcs.names.get(id, "")))
	for part in list.split(","):
		if _norm(part) == name and name != "":
			return true
	return false

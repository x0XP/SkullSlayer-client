@tool
extends RefCounted







const L: = preload("res://world/wb_level.gd")


const TYPES: = {
	"player_spawn": {"label": "Player spawn", "color": Color(0.25, 0.95, 0.35), "area": false, "help": "Where a player appears (facing = its turn)", 
		"props": [["team", "int", 0, "0 = any side"]]}, 
	"team_spawn": {"label": "Team spawn", "color": Color(0.3, 0.6, 1.0), "area": false, "help": "Where one team appears", 
		"props": [["team", "int", 1, "team number, 1 to 4"]]}, 
	"boss_spawn": {"label": "Boss spawn", "color": Color(0.85, 0.15, 0.15), "area": false, "help": "Where a boss appears", 
		"props": [["npc", "string", "", "npc id or name"], ["respawn_s", "int", 0, "seconds, 0 = once"]]}, 
	"npc_spawn": {"label": "NPC spawn", "color": Color(1.0, 0.65, 0.2), "area": false, "help": "Where an NPC stands or wanders", 
		"props": [["npc", "string", "", "npc id or name"], ["wander", "int", 3, "tiles"], ["respawn_s", "int", 30, "seconds"]]}, 
	"arena_boundary": {"label": "Arena boundary", "color": Color(1.0, 0.3, 0.3), "area": true, "help": "The fighting area of an arena", 
		"props": []}, 
	"safe_zone": {"label": "Safe zone", "color": Color(0.35, 1.0, 0.85), "area": true, "help": "No player damage inside", "props": []}, 
	"portal": {"label": "Portal", "color": Color(0.7, 0.35, 1.0), "area": false, "help": "A way to another place", 
		"props": [["destination", "string", "", "level id or place"], ["label", "string", "", "shown to players"]]}, 
	"interaction": {"label": "Interaction point", "color": Color(1.0, 0.9, 0.3), "area": false, "help": "Something to click: bank, queue, board", 
		"props": [["action", "enum", "bank", ["bank", "queue_1v1", "queue_lms", "leaderboard", "wardrobe", "shop", "custom"]], 
			["label", "string", "", "shown to players"]]}, 
	"trigger": {"label": "Trigger area", "color": Color(1.0, 0.55, 0.85), "area": true, "help": "Fires an event when a player walks in", 
		"props": [["event", "string", "", "event name"], ["once", "bool", false, "only the first time"]]}, 
	"spectator_camera": {"label": "Spectator camera", "color": Color(0.8, 0.8, 0.8), "area": false, "help": "A camera for watching", 
		"props": [["height", "float", 8.0, "metres up"], ["pitch_deg", "float", -35.0, "degrees"], ["fov", "float", 60.0, "degrees"]]}, 
	"nav_blocker": {"label": "Nav blocker", "color": Color(0.15, 0.15, 0.15), "area": true, "help": "Nobody walks here (baked as blocked)", 
		"props": []}, 
	"loot": {"label": "Loot", "color": Color(1.0, 0.8, 0.1), "area": false, "help": "A chest or drop spot", 
		"props": [["table", "string", "", "loot table"], ["respawn_s", "int", 60, "seconds"]]}, 
	"party_area": {"label": "Party area", "color": Color(0.5, 0.85, 1.0), "area": true, "help": "Where a group waits together", 
		"props": [["capacity", "int", 4, "players"]]}, 
	"instance_transition": {"label": "Instance transition", "color": Color(0.95, 0.45, 0.1), "area": false, "help": "Moves players to another level", 
		"props": [["target_level", "string", "", "level id"], ["target_marker", "string", "", "marker uid there"]]}, 
	"marker": {"label": "Marker", "color": Color(0.9, 0.9, 0.9), "area": false, "help": "A named point (imported places keep theirs). In the hub, Zipline_Top and Zipline_Bottom are where a zipline rider stands at each end", 
		"props": [["name", "string", "", "the point's name"]]}, 

	"hub_npc": {"label": "Hub person", "color": Color(1.0, 0.45, 0.75), "area": false, 
		"help": "A person of the hub (facing = its turn). role: banker; vendor (shop = its shop inv); slayer_master (shop = the master: turael ...); teleporter; makeover; exchange (a Grand Exchange clerk: npc 2148); fishing_spot (npc = a Fishing spot id: 1530 net / bait, 3914 cage / harpoon, 3419 big net / harpoon, 4316 monkfish net / harpoon)", 
		"props": [["npc", "string", "", "cache npc id"], ["name", "string", "", "shown to players"], 
			["role", "enum", "vendor", ["banker", "vendor", "slayer_master", "teleporter", "makeover", "exchange", "fishing_spot"]], ["shop", "string", "", "shop inv, or the Slayer master's key"]]}, 
	"hub_loc": {"label": "Hub object", "color": Color(0.6, 0.4, 1.0), "area": false, 
		"help": "A cache object the server puts in the hub (the Altar of the Occult): its south-west tile, its front facing its turn", 
		"props": [["loc", "int", 0, "cache loc id"], ["name", "string", "", "shown to players"], ["w", "int", 1, "tiles east"], ["l", "int", 1, "tiles north"]]}, 
}


const REQUIRED: = {
	"arena_1v1": [[["player_spawn", "team_spawn"], 2, "error"], [["arena_boundary"], 1, "warn"]], 
	"arena_ranked": [[["player_spawn", "team_spawn"], 2, "error"], [["arena_boundary"], 1, "warn"], [["spectator_camera"], 1, "warn"]], 
	"lms": [[["player_spawn", "team_spawn"], 4, "error"], [["arena_boundary"], 1, "warn"]], 
	"boss": [[["player_spawn"], 1, "error"], [["boss_spawn"], 1, "error"]], 
	"dungeon": [[["player_spawn"], 1, "error"], [["instance_transition", "portal"], 1, "warn"]], 
	"hub": [[["player_spawn"], 1, "error"], [["safe_zone"], 1, "warn"]], 
	"housing": [[["player_spawn"], 1, "warn"]], 
	"other": [[["player_spawn"], 1, "warn"]], 
}

const ON_FOOT: = ["player_spawn", "team_spawn", "boss_spawn", "npc_spawn", "hub_npc"]

const NEAR_FOOT: = ["portal", "interaction", "loot", "instance_transition"]

const NEEDS: = {"boss_spawn": ["npc", "error"], "npc_spawn": ["npc", "error"], "hub_npc": ["npc", "error"], "hub_loc": ["loc", "error"], "portal": ["destination", "warn"], 
	"instance_transition": ["target_level", "warn"], "trigger": ["event", "warn"], "loot": ["table", "warn"]}


static func info(type_name: String) -> Dictionary:
	return TYPES.get(type_name, TYPES["marker"])


static func is_area(type_name: String) -> bool:
	return bool(info(type_name)["area"])


static func default_props(type_name: String) -> Dictionary:
	var out: = {}
	for p in info(type_name)["props"]:
		out[p[0]] = p[2]
	return out



static func make(level, type_name: String, tile: Vector2i, size: = Vector2i(1, 1)) -> Dictionary:
	var m: = {"uid": level.new_uid("m"), "type": type_name, "tile": [tile.x, tile.y], "rot_deg": 0, "props": default_props(type_name)}
	if is_area(type_name):
		m["size"] = [maxi(size.x, 1), maxi(size.y, 1)]
	return L.integral(m)


static func tile_of(m: Dictionary) -> Vector2i:
	var t: Array = m.get("tile", [0, 0])
	return Vector2i(int(t[0]), int(t[1]))


static func size_of(m: Dictionary) -> Vector2i:
	var s: Array = m.get("size", [1, 1])
	return Vector2i(maxi(int(s[0]), 1), maxi(int(s[1]), 1))




static func position(level, m: Dictionary) -> Vector3:
	var pos: Array = m.get("pos", [])
	if pos.size() == 3:
		var c: Array = level.base.get("centre", [0, 0])
		var o: Vector2i = level.origin_tile()
		return Vector3(float(pos[0]) + int(c[0]) - o.x, float(pos[2]), - (float(pos[1]) + int(c[1]) - o.y))
	var t: = tile_of(m)
	var half: Vector2 = Vector2(size_of(m)) * 0.5 if is_area(str(m.get("type", ""))) else Vector2(0.5, 0.5)
	return Vector3(t.x + half.x, level.height_at(t.x + half.x, t.y + half.y), - (t.y + half.y))



static func tiles(m: Dictionary) -> Array:
	var t: = tile_of(m)
	if not is_area(str(m.get("type", ""))):
		return [t]
	var s: = size_of(m)
	var out: = []
	for y in s.y:
		for x in s.x:
			out.append(t + Vector2i(x, y))
	return out




static func validate(level, registry, levels = null, kinds_rows = null) -> Array:
	var out: = []
	for e in level.validate():
		out.append({"level": e["level"], "text": e["text"], "uid": ""})
	if kinds_rows == null:
		kinds_rows = load("res://world/wb_bake.gd").kinds(level, registry)[0]
	var counts: = {}
	for m in level.markers:
		counts[str(m.get("type", ""))] = int(counts.get(str(m.get("type", "")), 0)) + 1
	for need in REQUIRED.get(level.type, []):
		var n: = 0
		for ty in need[0]:
			n += int(counts.get(ty, 0))
		if n < int(need[1]):
			var names: = (need[0] as Array).map( func(ty): return str(TYPES[ty]["label"]).to_lower())
			out.append({"level": need[2], "uid": "", "text": "a %s level needs %d %s (has %d)" % [level.type, need[1], " or ".join(names), n]})
	var t: Vector2i = level.tiles()
	var walk: = func(v: Vector2i) -> bool:
		return v.x >= 0 and v.y >= 0 and v.x < t.x and v.y < t.y and str(kinds_rows[v.y]).unicode_at(v.x) == 46

	var reach: = {}
	var start = null
	for m in level.markers:
		if str(m.get("type")) == "player_spawn" and walk.call(tile_of(m)):
			start = tile_of(m)
			break
	if start != null:
		var todo: Array = [start]
		reach[start] = true
		while not todo.is_empty():
			var v: Vector2i = todo.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = v + d
				if not reach.has(n) and walk.call(n):
					reach[n] = true
					todo.append(n)
	for m in level.markers:
		var ty: = str(m.get("type", ""))
		var uid: = str(m.get("uid", ""))
		var name: = "%s %s" % [str(info(ty)["label"]).to_lower(), uid]
		if not TYPES.has(ty):
			out.append({"level": "warn", "uid": uid, "text": "%s: unknown marker type '%s'" % [uid, ty]})
		if is_area(ty):
			var a: = tile_of(m)
			var b: = a + size_of(m) - Vector2i.ONE
			if not (level.in_bounds(a) and level.in_bounds(b)):
				out.append({"level": "error", "uid": uid, "text": "%s reaches outside the level" % name})
		if ty in ON_FOOT or ty in NEAR_FOOT:
			var v: = tile_of(m)
			var severe: = "error" if ty in ON_FOOT else "warn"

			if (m as Dictionary).has("pos"):
				severe = "warn"
			if not walk.call(v):
				out.append({"level": severe, "uid": uid, "text": "%s stands on a tile nobody can walk on (%d, %d)" % [name, v.x, v.y]})
			elif start != null and not reach.has(v):
				out.append({"level": "warn", "uid": uid, "text": "%s cannot be reached on foot from the player spawn" % name})
		if NEEDS.has(ty):
			var key: String = NEEDS[ty][0]
			if str((m.get("props", {}) as Dictionary).get(key, "")).strip_edges() == "":
				out.append({"level": NEEDS[ty][1], "uid": uid, "text": "%s has no %s" % [name, key.replace("_", " ")]})
		if levels != null and ty in ["portal", "instance_transition"]:
			var dest: = str((m.get("props", {}) as Dictionary).get("target_level" if ty == "instance_transition" else "destination", ""))
			if dest != "" and ty == "instance_transition" and not (dest in levels):
				out.append({"level": "warn", "uid": uid, "text": "%s goes to level '%s', which does not exist" % [name, dest]})

	if registry != null:
		var missing: = {}
		for p in level.placements:
			var a: = str(p.get("asset", ""))
			if a != "" and not registry.has(a):
				missing[a] = int(missing.get(a, 0)) + 1
		for a in missing:
			out.append({"level": "error", "uid": "", "text": "asset '%s' (used %d times) is not in the registry" % [a, missing[a]]})
	return out

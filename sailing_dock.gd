extends Node3D


signal command(line: String)

const Character: = preload("res://character.gd")
const CustomMap: = preload("res://custom_map.gd")
const Binds: = preload("res://binds.gd")
const FX: = preload("res://fx.gd")
const SeaScenery: = preload("res://sea_scenery.gd")
const BoatFloat: = preload("res://sailing_float.gd")
const WIND_EVERY: = 0.6

const GUST_GFX: = {"raft": 3529, "skiff": 3533, "sloop": 3544}
const BOOST_GFX: = {"raft": 3530, "skiff": 3534, "sloop": 3545}
const DIR: = "res://assets/original/sailing"
const BOAT_SPLAT: = 1.6
const LEAD_MAX: = 0.3
const MOTION_SMOOTH: = 8.0
var _player: Node3D
var _boats: Array[Node3D] = []
var _aboard: = false
var _interact: Node
var _targets: Array[Dictionary] = []
var _park_targets: Array[Dictionary] = []
const GET_IN_ID: = -73004
var _sail_parts: = {}
var _wind_until: = 0.0
var _boost_until: = 0.0
var _wind_tick: = 0.0
var _sail_key: = ""
var _sails_set: = false
var _reverse: = false
var _drive_clock: = 0.0
var _driving: = false
var _controller: = false
var _stick_way: = 0
var _can_trim: = false
var _motion_boat: = ""
var _motion_target: = Vector3.ZERO
var _motion_yaw: = 0.0
var _frame_at: = 0
var _frame_velocity: = Vector3.ZERO
var _camera_heading: = 0.0
var _homes: = {}
var _saved_cam_collide: = true
var _deck_solids_signature: = 0
var _defs: = {}
var _part_tiers: = {}
var _facility_defs: = {}
var _crew_pack: RefCounted
var _others: = {}
var _chart_rapids: Node3D
var _chart_rapids_key: = ""
var _crew_slots: Array = []
var _actors: Node3D
var _loot: Node3D
var _float_time: = 0.0
var _speed_now: = 0.0

func bind_visuals(actors: Node3D, loot: Node3D) -> void :
	_actors = actors
	_loot = loot

func _boat_offset(boat: Node3D, at_sea: bool) -> Transform3D:
	var key: = boat.name.to_lower()
	var centre: = Vector3.ZERO
	for part: Dictionary in _defs[key]["parts"]:
		if part["role"] == "hull":
			var at: Array = part["at"]
			centre = Vector3(float(at[0]), float(at[1]), float(at[2]))
	var frame: = global_transform * boat.transform
	return BoatFloat.pose(frame * centre, frame.basis, _float_time, 1.0 if at_sea else 0.3)

func _own_offset() -> Transform3D:
	if _aboard:
		for boat in _boats:
			if boat.name.to_lower() == _motion_boat:
				return _boat_offset(boat, _driving)
	return Transform3D.IDENTITY

func _crew_offset(slot: int) -> Transform3D:
	if _aboard and slot in _crew_slots:
		return _own_offset()
	for other: Dictionary in _others.values():
		if slot in other.get("crew", []):
			return _boat_offset(other["node"], true)
	return Transform3D.IDENTITY

func _loot_offset(gid: int) -> Transform3D:
	if is_instance_valid(_loot) and _loot.items.has(gid) and bool(_loot.items[gid].get("deck", false)):
		return _own_offset()
	return Transform3D.IDENTITY

func _float_actors() -> void :
	var body = _player.get("character")
	if _aboard and is_instance_valid(body):
		BoatFloat.attach(body, _own_offset)
		var floating: = body.get_parent() as BoatFloat
		if not floating.pose_changed.is_connected(_follow_first_person):
			floating.pose_changed.connect(_follow_first_person)
	if is_instance_valid(_actors):
		for slot in _actors.others:
			if slot in _crew_slots or _others.values().any( func(other): return slot in other.get("crew", [])):
				BoatFloat.attach(_actors.others[slot]["visual"], _crew_offset.bind(slot))
	if is_instance_valid(_loot):
		for gid in _loot.items:
			if bool(_loot.items[gid].get("deck", false)):
				BoatFloat.attach(_loot.items[gid]["node"], _loot_offset.bind(gid))


func _follow_first_person() -> void :
	if _player.has_method("refresh_first_person_pose"):
		_player.refresh_first_person_pose()


func _exit_tree() -> void :
	if is_instance_valid(_chart_rapids):
		_chart_rapids.queue_free()

func _apply_rapids(rows: Array) -> void :
	var key: = JSON.stringify(rows)
	if key == _chart_rapids_key:
		return
	_chart_rapids_key = key
	if is_instance_valid(_chart_rapids):
		_chart_rapids.queue_free()
	_chart_rapids = null
	if rows.is_empty():
		return
	var origin: = Vector3(float(rows[0][0]), 0, - float(rows[0][1]))
	var effects: = SeaScenery.new()
	effects.position = origin
	for row in rows:
		var gfx: = 360351 + int(row[4])
		if not effects.placements.has(gfx):
			effects.placements[gfx] = []
		effects.placements[gfx].append(Transform3D(Basis.IDENTITY, Vector3(float(row[0]) + float(row[2]) / 2.0, float(row[5]), - float(row[1]) - float(row[3]) / 2.0) - origin))
	get_tree().root.add_child(effects)
	_chart_rapids = effects


func setup(player: Node3D) -> void :
	_player = player
	var file: = FileAccess.open(DIR + "/boats.json", FileAccess.READ)
	if file == null:
		return
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	var tier_file: = FileAccess.open(DIR + "/part_tiers.json", FileAccess.READ)
	if tier_file != null:
		_part_tiers = JSON.parse_string(tier_file.get_as_text())
	var facility_file: = FileAccess.open(DIR + "/facilities.json", FileAccess.READ)
	if facility_file != null:
		_facility_defs = JSON.parse_string(facility_file.get_as_text())
	for boat: Dictionary in data["boats"]:
		_defs[str(boat["name"]).to_lower()] = boat
		var grid: = CustomMap.new()
		grid.dir = DIR
		grid.grid = str(boat["name"]).to_lower() + ".grid"
		grid.build = false
		add_child(grid)
		grid.setup(player)
		if not grid.loaded:
			continue
		var root: = _boat_model(boat)
		root.position = Vector3(float(boat["centre"][0]), 0, - float(boat["centre"][1]))
		_homes[str(boat["name"]).to_lower()] = root.position
		add_child(root)
		BoatFloat.attach(root, func(): return _boat_offset(root, _aboard and root.name.to_lower() == _motion_boat and _driving))
		_sail_parts[str(boat["name"]).to_lower()] = root.get_meta("sails")
		root.visible = false
		_boats.append(root)
	set_process( not _boats.is_empty())



func part_meshes(loc: int) -> Array:
	for root in _boats:
		if root.visible and (root.get_meta("part_meshes", {}) as Dictionary).has(loc):
			return root.get_meta("part_meshes")[loc]
	return []



func _boat_model(boat: Dictionary, packed: int = 0) -> Node3D:
	var root: = Node3D.new()
	root.name = str(boat["name"])
	root.set_meta("parts", packed)
	var sails: Array = []
	var helms: Array = []
	var bodies: = {}
	var parts: Array = boat["parts"].duplicate(true)
	var tiers: Dictionary = _part_tiers.get(str(boat["name"]).to_lower(), {})
	var names: = ["hull", "keel", "sails", "helm"]
	for index in names.size():
		var choices: Array = tiers.get(names[index], [])
		var tier: = (packed >> (index * 3)) & 7
		if tier >= choices.size():
			continue
		for replacement: Dictionary in choices[tier]:
			for p in parts.size():
				if parts[p]["role"] == replacement["role"]:
					parts[p] = replacement
	var cloths: Array = []
	for part: Dictionary in parts:
		var body: = Character.new()
		var cloth: = str(part["role"]) == "cloth"
		var pivot: Node3D = null
		if cloth:
			pivot = Node3D.new()
			root.add_child(pivot)
			pivot.add_child(body)
			pivot.set_meta("phase", float(cloths.size()) * 1.7)
			cloths.append(pivot)
		else:
			root.add_child(body)
		if not body.load_from(str(part["path"])):
			push_error("Missing boat component: " + str(part["path"]))
			body.queue_free()
			continue
		var at: Array = part["at"]
		body.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
		body.rotation.y = - int(part["angle"]) * PI / 2
		if pivot != null:
			pivot.position = Vector3(float(at[0]), float(part.get("pivot", at[1])), float(at[2]))
			pivot.rotation.y = body.rotation.y
			body.position = Vector3(0, float(at[1]) - pivot.position.y, 0)
			body.rotation.y = 0.0
		if body.anims.has("ready"):
			body.play("ready")
		if str(part["role"]) in ["mast", "sail"]:
			sails.append(body)
		if str(part["role"]) == "helm":
			helms.append(body)
		if body.mi != null:
			for key in [int(part["loc"]), int(part.get("resolved_loc", part["loc"]))]:
				bodies[key] = bodies.get(key, []) + [body.mi]
	root.set_meta("sails", sails)
	root.set_meta("cloths", cloths)
	root.set_meta("helms", helms)
	root.set_meta("part_meshes", bodies)
	return root



func _animate_cloth(root: Node3D, raised: bool, speed: float, delta: float) -> void :
	for pivot: Node3D in root.get_meta("cloths", []):
		var furl: = move_toward(float(pivot.get_meta("furl", 0.12)), 1.0 if raised else 0.12, delta * 1.5)
		pivot.set_meta("furl", furl)
		var pace: = clampf(absf(speed) / 4.0, 0.0, 1.0) if raised else 0.0
		var phase: = float(pivot.get_meta("phase", 0.0))
		var breath: = 1.0 + (0.02 + 0.05 * pace) * sin(_float_time * (1.2 + pace) + phase)
		pivot.scale = Vector3(breath, furl, breath)
		pivot.visible = furl > 0.13
		pivot.rotation.z = sin(_float_time * 0.8 + phase) * (0.01 + 0.025 * pace)

func _apply_helm(boat: Node3D, occupied: bool) -> void :
	if boat.has_meta("helm_active") and bool(boat.get_meta("helm_active")) == occupied:
		return
	boat.set_meta("helm_active", occupied)
	for body in boat.get_meta("helms", []):
		body.release()
		body.play("loop" if occupied else "ready")
		if occupied:
			body.play_once("active")



func on_boats(message: Dictionary) -> void :
	var seen: = {}
	if _interact != null:
		var mine: = _targets
		_targets = _park_targets
		_clear_targets()
		_targets = mine
	for e: Array in message.get("b", []):
		var slot: = int(e[0])
		var key: = str(e[1])
		var packed: = int(e[10]) if e.size() > 10 else 0
		if not _defs.has(key):
			continue
		if e.size() > 15 and e[15] is Array and _interact != null and not _aboard:

			var c: Array = e[15]
			var r: = float(c[2])
			var mine: = _targets
			_targets = _park_targets
			_target([float(c[0]) - r, float(c[1]) - r, 0, GET_IN_ID, r * 2.0, r * 2.0], "Boat", ["Get-in", null, null, null, null])
			_targets = mine
		seen[slot] = true
		var target: = Vector3(float(e[2]), 0, - float(e[3]))
		var other: Dictionary = _others.get(slot, {})
		if other.is_empty() or other["boat"] != key or int(other.get("parts", 0)) != packed:
			if not other.is_empty():
				(other["node"] as Node3D).queue_free()
			var node: = _boat_model(_defs[key], packed)
			add_child(node)
			node.position = target
			node.rotation.y = - float(e[4])
			BoatFloat.attach(node, func(): return _boat_offset(node, true))
			other = {"node": node, "boat": key, "parts": packed, "sail_key": ""}
			_others[slot] = other
		other["target"] = target
		other["crew"] = e[9]
		_apply_helm(other["node"], e.size() > 13 and int(e[13]) == 1)
		if e.size() > 11:
			_apply_hired(other["node"], key, e[11])
		if e.size() > 12:
			_apply_facilities(other["node"], key, e[12])
		other["yaw"] = - float(e[4])
		other["gusting"] = str(e[7]) in ["gust", "gusting"] and int(e[6]) == 1
		other["sails_set"] = int(e[6]) == 1
		var sail_key: = "%s:%s" % [str(e[8]), str(e[7])]
		if sail_key != other["sail_key"]:
			other["sail_key"] = sail_key
			var animation: = str(e[7])
			var rest: = "gust" if animation == "gust" else "set" if int(e[6]) == 1 else "ready"
			for body in (other["node"] as Node3D).get_meta("sails"):
				if body.anims.has(rest):
					body.release()
					body.play(rest)
				if animation != rest and body.anims.has(animation):
					body.play_once(animation)
	for slot in _others.keys():
		if not seen.has(slot):
			(_others[slot]["node"] as Node3D).queue_free()
			_others.erase(slot)


func bind_interactions(interact: Node) -> void :
	_interact = interact



func _apply_hired(root: Node3D, key: String, crew: Array) -> void :
	var signature: = JSON.stringify(crew)
	if str(root.get_meta("hired_state", "")) == signature:
		return
	root.set_meta("hired_state", signature)
	var old: = root.get_node_or_null("HiredCrew")
	if old != null:
		root.remove_child(old)
		old.queue_free()
	var group: = Node3D.new()
	group.name = "HiredCrew"
	root.add_child(group)
	if _crew_pack == null:
		_crew_pack = preload("res://npc_pack.gd").new()
		_crew_pack.load_pack()
	for member: Array in crew:
		if member.size() < 5:
			continue
		var id: = int(member[0])
		var built: Array = _crew_pack.build(id)
		if built.is_empty():
			continue
		var body: = Character.new()
		group.add_child(body)
		if not body.load_from_data("sailingcrew:%d" % id, built[0], built[1]):
			body.queue_free()
			continue
		body.position = Vector3(float(member[3]), float(_defs[key].get("deck_height", 0)) + 0.02, - float(member[4]))
		body.play("ready")


func _apply_facilities(root: Node3D, key: String, facilities: Array) -> void :

	var signature: = JSON.stringify(facilities.map( func(entry): return entry.slice(0, 7)))
	if str(root.get_meta("facility_state", "")) == signature:
		_animate_facilities(root, facilities)
		return
	root.set_meta("facility_state", signature)
	var old: = root.get_node_or_null("Facilities")
	if old != null:
		root.remove_child(old)
		old.queue_free()
	var group: = Node3D.new()
	group.name = "Facilities"
	root.add_child(group)
	for entry: Array in facilities:
		var definition: Dictionary = _facility_defs.get(str(int(entry[0])), {})
		if definition.is_empty():
			continue
		var body: = Character.new()
		body.set_meta("facility_row", entry[0])
		body.set_meta("facility_x", entry[1])
		body.set_meta("facility_y", entry[2])
		group.add_child(body)
		var on: bool = entry.size() > 6 and int(entry[6]) == 1
		if not body.load_from(str(definition.get("on_path", definition["path"]) if on else definition["path"])):
			body.queue_free()
			continue
		body.position = Vector3(float(entry[1]) + float(entry[4]) / 2.0, float(_defs[key].get("deck_height", 0)), - float(entry[2]) - float(entry[5]) / 2.0)
		body.rotation.y = - int(entry[3]) * PI / 2
		if body.anims.has("ready"):
			body.play("ready")
	_animate_facilities(root, facilities)


func _animate_facilities(root: Node3D, facilities: Array) -> void :
	var group: = root.get_node_or_null("Facilities")
	if group == null:
		return
	for actor in group.get_children():
		var matches: Array = facilities.filter( func(entry): return entry[0] == actor.get_meta("facility_row", -1) and entry[1] == actor.get_meta("facility_x", -999) and entry[2] == actor.get_meta("facility_y", -999))
		if matches.is_empty() or not actor.anims.has("working"):
			continue
		var entry: Array = matches[0]
		if entry.size() < 10:
			continue
		var action: = str(entry[7])
		var state: = "%s:%s" % [action, str(entry[8])]
		if str(actor.get_meta("hook_state", "")) == state:
			continue
		var previous: = str(actor.get_meta("hook_action", "ready"))
		actor.set_meta("hook_state", state)
		actor.set_meta("hook_action", action)
		actor.release()
		if action == "ready":
			actor.play("ready")
			if previous != "ready":
				actor.play_once("reset")
		elif action == "drop":
			actor.play("working")
			actor.play_once("drop")
			actor.time = minf(float(entry[9]), maxf(0.0, actor.anim_length("drop") - 0.001))
		elif action == "working":
			actor.play("working")
			actor.time = fposmod(maxf(0.0, float(entry[9]) - 1.8), actor.anim_length("working"))


func _clear_targets() -> void :
	if _interact == null:
		return
	for entry in _targets:
		var row: Array = entry["row"]
		var key: = "%d,%d" % [floori(float(row[0]) / 64), floori(float(row[1]) / 64)]
		var rows: Array = _interact.locs.get(key, [])
		rows.erase(row)
		var id: = str(int(row[3]))
		if entry["before"] == null:
			_interact.defs.erase(id)
		else:
			_interact.defs[id] = entry["before"]
	_targets.clear()


func _target(data: Array, title: String, ops: Array) -> void :
	var row: = data.duplicate()
	var rx: = floori(float(row[0]) / 64)
	var ry: = floori(float(row[1]) / 64)
	var rows: Array = _interact._region(rx, ry)
	rows.append(row)
	_interact.locs["%d,%d" % [rx, ry]] = rows
	var id: = str(int(row[3]))
	_targets.append({"row": row, "before": _interact.defs.get(id)})
	_interact.defs[id] = [title, ops]


func _apply_sails(message: Dictionary) -> void :
	var key: = str(message.get("sailKey", ""))
	if key.is_empty() or key == _sail_key:
		return
	_sail_key = key
	var target: = "gust" if float(message.get("windLeft", 0)) > 0 else "set" if _sails_set else "ready"
	var animation: = str(message.get("sailAnim", target))
	var age: = maxf(0, float(message.get("sailAge", 0)))
	for body in _sail_parts.get(str(message.get("boat", "")), []):
		if not body.anims.has(target) or not body.anims.has(animation):
			push_error("Missing sail states: refresh boat assets with tools/extract/sailing_art.py")
			continue
		body.release()
		body.play(target)
		if animation != target:
			body.play_once(animation)
		body.time = age




func deck_ref() -> Array:
	if not _aboard:
		return []
	for boat in _boats:
		if boat.name.to_lower() == _motion_boat:
			return [boat, _motion_target, _motion_yaw]
	return []



func boat_node_for(owner: String) -> Node3D:
	if owner == "mine":
		var ref: = deck_ref()
		return ref[0] if not ref.is_empty() else null
	var other: Dictionary = _others.get(int(owner), {})
	return other["node"] if not other.is_empty() and is_instance_valid(other["node"]) else null



func _set_deck_frame(on: bool, message: Dictionary) -> void :
	var signature: = hash(message.get("facilities", []))
	if on and signature != _deck_solids_signature:
		_deck_solids_signature = signature
		var solids: = []
		var centre_row: Array = _defs.get(str(message["boat"]).to_lower(), {}).get("centre", [0, 0])
		for entry: Array in message.get("facilities", []):
			var definition: Dictionary = _facility_defs.get(str(int(entry[0])), {})
			if bool(definition.get("blocks", false)):
				var x0: = float(centre_row[0]) + float(entry[1])
				var y0: = float(centre_row[1]) + float(entry[2])
				solids.append([x0, y0, x0 + float(entry[4]), y0 + float(entry[5])])
		_player.deck_solids = solids
	if on and _player.deck_boat == null:
		var node: Node3D = null
		for boat in _boats:
			if boat.name.to_lower() == str(message["boat"]).to_lower():
				node = boat
		if node == null:
			return
		var at: Array = message["deckAt"]
		var centre: Array = _defs[str(message["boat"]).to_lower()]["centre"]
		process_priority = -50
		_player.enter_deck(node, Vector2(float(centre[0]), float(centre[1])), Vector2(float(at[0]), - float(at[1])), PI - float(at[2]))
		command.emit("say /sail deck on")
	elif not on and _player.deck_boat != null:
		_player.leave_deck()
		command.emit("say /sail deck off")



func trim_first() -> bool:
	if not _can_trim:
		return false
	_can_trim = false
	command.emit("say /sail trim")
	return true


func on_sailing(message: Dictionary) -> void :
	_clear_targets()
	_apply_rapids(message.get("rapids", []))
	_aboard = int(message.get("on", 0)) == 1
	preload("res://interact.gd").aboard = _aboard
	_crew_slots = message.get("crew", []).map( func(seat): return int(seat[0])) if _aboard else []
	_controller = _aboard and int(message.get("atHelm", 0)) == 1
	_player.sailing_at_helm = _controller
	var was_carried: bool = _player.sailing_driven
	_player.sailing_walking = _aboard and int(message.get("walking", 0)) == 1
	_driving = _aboard and int(message.get("driving", 0)) == 1

	var framed: = _aboard and not _controller and int(message.get("deckFrame", 0)) == 1 and message.has("deckAt") and message.has("boat")
	_player.sailing_driven = (_driving and not framed) or _controller
	if not framed:
		_set_deck_frame(false, message)
	if _player.sailing_driven and not was_carried:
		_saved_cam_collide = _player.cam_collide
		_player.cam_collide = false
	elif was_carried and not _player.sailing_driven:
		_player.cam_collide = _saved_cam_collide
	if framed:
		_set_deck_frame(true, message)

	_reverse = _aboard and int(message.get("reverse", 0)) == 1
	if _aboard and message.has("frame"):
		_motion_boat = str(message["boat"])
		var packed: = int(message.get("parts", 0))
		for i in _boats.size():
			var old: = _boats[i]
			if old.name.to_lower() != _motion_boat or int(old.get_meta("parts", 0)) == packed:
				continue
			var rebuilt: = _boat_model(_defs[_motion_boat], packed)
			rebuilt.position = old.position
			rebuilt.rotation = old.rotation
			rebuilt.visible = old.visible
			old.get_parent().remove_child(old)
			old.queue_free()
			add_child(rebuilt)
			BoatFloat.attach(rebuilt, func(): return _boat_offset(rebuilt, _driving))
			_boats[i] = rebuilt
			_sail_parts[_motion_boat] = rebuilt.get_meta("sails")
			_sail_key = ""
		for own_boat in _boats:
			if own_boat.name.to_lower() == _motion_boat:
				_apply_helm(own_boat, str(message.get("pilot", "")) != "")
				_apply_hired(own_boat, _motion_boat, message.get("hired", []))
				_apply_facilities(own_boat, _motion_boat, message.get("facilities", []))
		var frame: Array = message["frame"]
		_motion_target = Vector3(float(frame[0]), 0, - float(frame[1]))
		_motion_yaw = - float(frame[2])

		var speed: = 0.0 if int(message.get("blocked", 0)) == 1 else float(message.get("speed", 0.0))
		_frame_velocity = Vector3( - sin(float(frame[2])) * speed, 0, cos(float(frame[2])) * speed)
		_frame_at = Time.get_ticks_msec()
		_player.sailing_height = float(frame[3])
		var seat: Array = message["seat"]
		_player.sailing_target = Vector2(float(seat[0]), - float(seat[1]))
		_player.sailing_yaw = PI - float(seat[2])

		if _player.pos.distance_to(_player.sailing_target) > 64:
			_player.pos = _player.sailing_target
			_player._apply_transform()
		for boat in _boats:
			if boat.name.to_lower() == _motion_boat and boat.position.distance_to(_motion_target) > 64:
				boat.position = _motion_target
				boat.rotation.y = _motion_yaw
		if _player.sailing_driven:
			var heading: = float(frame[2]) + PI
			if not was_carried:
				_player.cam_yaw = - heading
				_camera_heading = heading

		if was_carried and not _player.sailing_driven:
			_player.pos = _player.sailing_target
			_player._apply_transform()
	if _aboard and _interact != null and message.has("helm"):
		if message.has("fishEdge") and not _controller:
			_target(_placed(message["fishEdge"], message), "Boat edge", ["Fish", null, null, null, null])
		_target(_placed(message["helm"], message), "Helm", [str(message.get("helmop", "Navigate")), null, null, "Escape", null])
	if _aboard and _interact != null:
		var boat: Dictionary = _defs.get(str(message.get("boat", "")), {})
		for entry: Array in message.get("facilities", []):
			var definition: Dictionary = _facility_defs.get(str(int(entry[0])), {})
			if definition.is_empty() or definition.has("flag"):
				continue
			var on: bool = entry.size() > 6 and int(entry[6]) == 1
			var loc: = int(definition.get("on_loc", definition["loc"]) if on else definition["loc"])
			var row: = [float(boat["centre"][0]) + float(entry[1]), float(boat["centre"][1]) + float(entry[2]), 0, loc, entry[4], entry[5]]
			var actions: Array = ["Cook" if str(definition["name"]) == "Range" else "Open", null, null, null, null]
			if str(definition["name"]).ends_with("salvaging hook"):
				actions = ["Deploy", null, null, null, null]
			if str(definition["name"]) == "Salvaging station":
				actions = ["Sort-salvage", null, null, null, null]
			if definition.has("on_loc"):
				actions = ["Release-mote" if on else "Activate", "Deactivate" if on else null, null, null, null]
			if str(definition["name"]) == "Crystal extractor":
				actions = ["Harvest" if on else "Activate", "Deactivate" if on else null, null, null, null]
			_target(_placed(row, message), str(definition["name"]), actions)
	_sails_set = int(message.get("sailsSet", 0)) == 1
	_speed_now = float(message.get("speed", 0.0)) if int(message.get("driving", 0)) == 1 else 0.0
	_can_trim = _aboard and _controller and float(message.get("windLeft", 0)) > 0 and int(message.get("canTrim", 0)) == 1
	var clock: = Time.get_ticks_msec() / 1000.0
	_wind_until = clock + float(message.get("windLeft", 0)) if _aboard and _sails_set else 0.0
	_boost_until = clock + float(message.get("boostLeft", 0)) if _aboard and _sails_set else 0.0
	var animation: = str(message.get("sailAnim", "ready"))
	var changing: = animation in ["setting", "unsetting", "unsetting_gust"]
	if not _aboard:
		for boat in _boats:
			_apply_helm(boat, false)
		_sail_key = ""
		if _homes.has(_motion_boat):
			_motion_target = _homes[_motion_boat]
			_motion_yaw = 0.0
	elif message.has("sails"):
		if _interact != null:
			var ops: Array = [null, null, null, null, null]
			if not changing:
				ops[4 if _sails_set else 1] = "Un-set" if _sails_set else "Set"
			if float(message.get("windLeft", 0)) > 0 and int(message.get("canTrim", 0)) == 1:
				ops[0] = "Trim"
			_target(_placed(message["sails"], message), "Sails", ops)
		_apply_sails(message)




func _placed(row: Array, message: Dictionary) -> Array:
	if not _driving or not message.has("frame"):
		return row
	var boat: Dictionary = _defs.get(str(message.get("boat", "")), {})
	if boat.is_empty():
		return row
	var frame: Array = message["frame"]
	var yaw: = float(frame[2])
	var w: = float(row[4])
	var l: = float(row[5])
	var lx: = float(row[0]) + w / 2.0 - float(boat["centre"][0])
	var ly: = float(row[1]) + l / 2.0 - float(boat["centre"][1])
	var x: = float(frame[0]) + cos(yaw) * lx + sin(yaw) * ly
	var y: = float(frame[1]) - sin(yaw) * lx + cos(yaw) * ly
	return [x - w / 2.0, y - l / 2.0, row[2], row[3], row[4], row[5], [int(row[0]), int(row[1])]]



func _unhandled_input(event: InputEvent) -> void :
	if not _controller or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit:
		return
	if not event.is_pressed() or (event is InputEventKey and event.echo):
		return
	if Binds.is_event(event, "forward"):
		_helm_push(1)
	elif Binds.is_event(event, "back"):
		_helm_push(-1)
	else:
		return
	get_viewport().set_input_as_handled()



func _helm_push(way: int) -> void :
	if way > 0:
		if not _driving:
			command.emit("say /sail depart")
		if _reverse:
			command.emit("say /sail forward")
		command.emit("say /sail set")
	elif _sails_set:
		command.emit("say /sail unset")
	elif _driving and not _reverse:
		command.emit("say /sail reverse")




func _stick_helm() -> int:
	var stick: Vector2 = _player.synthetic_input if _controller and _player.use_synthetic else Vector2.ZERO
	var way: = 1 if stick.y > 0.6 else -1 if stick.y < -0.6 else 0
	if way != 0 and way != _stick_way:
		_helm_push(way)
	_stick_way = way
	return 1 if stick.x > 0.5 else -1 if stick.x < -0.5 else 0



func _blow(node: Node3D, key: String, boost: bool) -> void :
	var id: int = (BOOST_GFX if boost else GUST_GFX).get(key, -1)
	var sails: Array = node.get_meta("sails", [])
	if id >= 0 and not sails.is_empty():
		FX.gfx_on(sails.back() as Node3D, id, 1.4)


func _wind_effects() -> void :
	var clock: = Time.get_ticks_msec() / 1000.0
	if _aboard and _motion_boat != "":
		for boat in _boats:
			if boat.name.to_lower() == _motion_boat and boat.visible:
				if clock < _boost_until:
					_blow(boat, _motion_boat, true)
				elif clock < _wind_until:
					_blow(boat, _motion_boat, false)
	for slot in _others:
		var other: Dictionary = _others[slot]
		if bool(other.get("gusting", false)):
			_blow(other["node"], str(other["boat"]), false)



func on_boathit(message: Dictionary) -> void :
	for boat in _boats:
		if boat.name.to_lower() == _motion_boat and boat.visible:
			var amount: = int(message.get("d", 0))
			FX.hitsplat(self, boat.global_position + Vector3(0, BOAT_SPLAT, 0), amount, 1 if amount > 0 else 0, "boat:" + _motion_boat, boat, BOAT_SPLAT)
			return



func _lead() -> Vector3:
	if not _driving or _frame_at == 0:
		return Vector3.ZERO
	return _frame_velocity * minf((Time.get_ticks_msec() - _frame_at) / 1000.0, LEAD_MAX)




const WEB_REST_TILES: = 90.0
var _web_rest: = false
var _web_rest_t: = 0.0


func _web_resting(delta: float) -> bool:
	if not OS.has_feature("web"):
		return false
	if _aboard or _driving or not _others.is_empty():
		_web_rest = false
		return false
	_web_rest_t -= delta
	if _web_rest_t <= 0.0:
		_web_rest_t = 0.5
		var near: = false
		for boat in _boats:
			if boat.visible or boat.position.distance_to(_player.position) < WEB_REST_TILES:
				near = true
				break
		if not near and not _web_rest:
			_player.sailing_lead = Vector2.ZERO
		_web_rest = not near
	return _web_rest


func _process(delta: float) -> void :
	if _web_resting(delta):
		return
	_float_time = Time.get_ticks_msec() / 1000.0
	_float_actors()
	_wind_tick -= delta
	if _wind_tick <= 0.0:
		_wind_tick = WIND_EVERY
		_wind_effects()
	for slot in _others:
		var other: Dictionary = _others[slot]
		var node: Node3D = other["node"]
		node.position = node.position.lerp(other["target"], 1.0 - exp( - MOTION_SMOOTH * delta))
		node.rotation.y = lerp_angle(node.rotation.y, other["yaw"], 1.0 - exp( - MOTION_SMOOTH * delta))
		_animate_cloth(node, bool(other.get("sails_set", false)), 2.5, delta)
	var lead: = _lead()
	_player.sailing_lead = Vector2(lead.x, lead.z)
	for boat in _boats:
		boat.visible = boat.position.distance_to(_player.position) < 60.0 and ( not _aboard or boat.name.to_lower() == _motion_boat)
		if boat.visible:
			_animate_cloth(boat, _aboard and _sails_set and boat.name.to_lower() == _motion_boat, _speed_now, delta)
		if boat.name.to_lower() == _motion_boat:
			boat.position = boat.position.lerp(_motion_target + lead, 1.0 - exp( - MOTION_SMOOTH * delta))
			boat.rotation.y = lerp_angle(boat.rotation.y, _motion_yaw, 1.0 - exp( - MOTION_SMOOTH * delta))
			if _player.sailing_driven:

				var heading: = - boat.rotation.y + PI
				_player.cam_yaw -= angle_difference(_camera_heading, heading)
				_camera_heading = heading
	var stick_steer: = _stick_helm()
	_drive_clock -= delta
	if _driving and _drive_clock <= 0:
		_drive_clock = 0.1
		if not _controller:
			if _player.deck_boat != null:
				return
			var input: Vector2 = _player._input_vector().limit_length(1.0)
			var yaw: float = _player.cam_yaw
			var direction: = Vector2( - sin(yaw), cos(yaw)) * input.y + Vector2(cos(yaw), sin(yaw)) * input.x
			command.emit("say /sail walk %.4f %.4f" % [direction.x, direction.y])
			return
		var direction: = 0
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not ((get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit)):
			direction = int(Binds.down("right")) - int(Binds.down("left"))
		if stick_steer != 0:
			direction = stick_steer
		command.emit("say /sail steer %d" % direction)

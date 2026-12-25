extends Node3D







const Bundle: = preload("res://asset_bundle.gd")
const PosePick: = preload("res://pose_pick.gd")
const NativeNpcCrawl: = preload("res://native_npc_crawl.gd")
signal hit_landed(dmg: int, at: Vector3)
signal me_hit(dmg: int)
signal my_anim(anim_name: String)
signal me_dodged(perfect: bool)
signal me_blocked(parry: bool, stam: float)
signal me_guard_broken
signal camera_shake(axis: int, jitter: int, amplitude: int, frequency: int, seconds: float)
signal ground_shake(amount: float, seconds: float)
signal loc_fired(key: String, dir: int)
signal knockout(killer: int, victim: int, killer_kills: int, victim_kills: int)
signal npc_added(key: int, id: int)
signal npc_died(key: int, id: int)
signal attack_landed
signal my_spec_hit(key: int, id: int, dmg: int)
signal npc_changed(key: int, id: int)
signal npc_removed(key: int)

const OsrsCharacter: = preload("res://character.gd")
const FX: = preload("res://fx.gd")
const EvilChickenFx: = preload("res://evil_chicken_fx.gd")
var _view_context: = Vector2i(0, -1)
var _view_epoch: = 0
const Skydive: = preload("res://skydive.gd")
const Zipline: = preload("res://zipline.gd")
const GatherTools: = preload("res://gather_tools.gd")
const HpBar: = preload("res://hp_bar.gd")
const Chat: = preload("res://chat.gd")
const OverheadText: = preload("res://overhead_text.gd")
const UiFont: = preload("res://ui_font.gd")
const NameTag: = preload("res://name_tag.gd")
const Supporter: = preload("res://supporter_ranks.gd")
const RankFx: = preload("res://rank_fx.gd")
const CosFx: = preload("res://cosmetics_fx.gd")
const CosView: = preload("res://cosmetic_view.gd")
const MAX_SPAWNS_PER_FRAME: = 3
const SPAWN_BUDGET_USEC: = 4000
const HUB_SPOT_LIFT: = 0.3
const SPOT_LIFT: = 0.12
const SMOOTH_RATE: = 22.0
const WALK_ANIM_TILES_PER_SECOND: = 1.67


const RUN_ANIM_TILES_PER_SECOND: = 3.6
const RUN_PACE: = 2.2
const JUMP_V: = 7.4
const GRAVITY: = 22.0

const CAST_ANIMS: = ["a1162", "a1167", "a711", "a1979", "a1978"]

var player: Node3D
var make_glider: Callable
var tree_chop: RefCounted
var ffa_pickups: Node3D
var sfx: Node
var impact: Node
var my_slot: = -1
var my_lit: = 0
var my_lito: = -1
var npcs: = {}
var others: = {}
var pending: = []
const DUKE_ASLEEP: = 12167
const NO_FLINCH: = [12167, 12191]
const HUEY_BARS: = [14014, 14015, 14017, 14018]
const HUEY_TAILS: = [14014, 14015]
const HUEY_HEADS: = [14009, 14011, 14012]
const DUKE_DEATH: = "a10181"
var _duke_sleepers: Array = []
const CORPSE_MAX: = 8.0
var queued: = {}
var pending_named: = {}
var type_missing: = {}
var invisible: = {}
var names: = {}
var foes: = {}
var attackable: = {}
var targeting_me: = {}
var far_reach: = {}
var native_crawl: = {}
var native_walk: = {}
var steady: = {}
var levels: = {}
var floors_above: = true

const PVP_TYPE_BASE: = 900000
const KIT_PART: = {4: "torso", 6: "arms", 7: "legs", 8: "hair", 9: "hands", 10: "feet", 11: "jaw"}
const PRAY_NAMES: = ["", "Protect from Melee", "Protect from Missiles", "Protect from Magic"]
var player_info: = {}
var npc_worn: = {}
var pvp_info: = {}
var item_meta: = {}
var _magic_frame: = -1
var shots: = {}
var projectiles: Node3D
var world_effects: Node3D
var nex_fx: Node3D
const WearExport: = preload("res://wear_export.gd")
var wear_requests: = {}


var last_other_sound: = ""

func _ready() -> void :
	projectiles = Node3D.new()
	projectiles.name = "Projectiles"
	add_child(projectiles)
	world_effects = Node3D.new()
	world_effects.name = "WorldEffects"
	add_child(world_effects)
	nex_fx = preload("res://nex_fx.gd").new(self)
	add_child(nex_fx)
	FX.ground_h = func(east: float, south: float) -> float: return player.surface_at(east, - south) if player != null and player.has_method("surface_at") else 0.0
	var nf: = FileAccess.open("res://assets/npc/names.json", FileAccess.READ)
	if nf != null:
		var raw = JSON.parse_string(nf.get_as_text())
		for k in raw:
			names[int(k)] = raw[k]
	var all: = FileAccess.open("res://assets/npc_all.json", FileAccess.READ)
	if all != null:
		var every = JSON.parse_string(all.get_as_text())
		for k in every:
			if not names.has(int(k)):
				names[int(k)] = every[k]
	var own: Dictionary = load("res://npc_pack.gd").custom()
	for id in own:
		names[int(id)] = String(own[id].get("name", "?"))




func on_world(msg: Dictionary) -> void :
	var context: = Vector2i(int(msg.get("viewPhase", _view_context.x)), int(msg.get("lv", _view_context.y)))
	if context != _view_context:
		clear_corpses()
		for host in [projectiles, world_effects]:
			for effect in host.get_children():
				effect.queue_free()
		shots.clear()
		_view_epoch += 1
		_view_context = context

	var swimmers: Array[int] = []
	for slot in msg.get("swim", []):
		swimmers.append(int(slot))
	if player != null:
		player.swimming = swimmers.has(my_slot)
		player.world_swimming_enabled = int(msg.get("wswim", 0)) == 1
		player.wild_fence = int(msg.get("wfence", 0))

	var announced: = {}
	for row in msg["n"]:
		var actor_key: = int(row[0])
		var actor_type: = int(row[1])
		announced[actor_key] = true

		if npcs.has(actor_key) and int(npcs[actor_key]["id"]) != actor_type:
			_reform(npcs[actor_key], actor_type)
			npc_changed.emit(actor_key, actor_type)
	var part_at: = Time.get_ticks_usec()
	steady.clear()
	for k in msg.get("nsteady", []):
		steady[int(k)] = true
		if npcs.has(int(k)):
			(npcs[int(k)]["visual"] as Node).set_meta("steady", true)
	_apply_events(msg["ev"], announced)
	preload("res://chunk_audit.gd").add("s events", part_at)
	part_at = Time.get_ticks_usec()
	var npc_floor: = {}
	for f in msg.get("nf", []):
		npc_floor[int(f[0])] = int(f[1])
	far_reach.clear()
	for f in msg.get("nr", []):
		far_reach[int(f[0])] = float(f[1])
	native_crawl.clear()
	for f in msg.get("ncrawl", []):
		native_crawl[int(f[0])] = int(f[1])
	native_walk.clear()
	for f in msg.get("nwalk", []):
		native_walk[int(f[0])] = int(f[1])
	var other_floor: = {}
	for f in msg.get("pf", []):
		other_floor[int(f[0])] = int(f[1])
	var seen: = {}
	targeting_me.clear()
	for e in msg["n"]:
		var key: int = int(e[0])
		var id: int = int(e[1])
		if invisible.has(id) and not (e.size() > 9 and int(e[9]) == 1) and not clickable(id) and not (e.size() > 6 and int(e[5]) < int(e[6])):
			continue
		seen[key] = true
		levels[key] = int(e[8]) if e.size() > 8 else 1
		attackable[key] = int(e[9]) == 1 if e.size() > 9 else levels[key] > 0
		if e.size() > 10 and int(e[10]) == 1:
			targeting_me[key] = true
		if npcs.has(key):
			if key >= 10000000 and key < 12000000:
				npcs[key]["sailing_walk"] = false
			if int(npcs[key]["id"]) != id:
				var reform_at: = Time.get_ticks_usec()
				_reform(npcs[key], id)
				npc_changed.emit(key, id)
				preload("res://chunk_audit.gd").add("s reform npc %d" % id, reform_at)
			_update(npcs[key], float(e[2]), float(e[3]), float(e[4]), int(e[5]), int(e[6]), int(e[7]), npc_floor.get(key, -1))
			_sync_crawl(npcs[key], key)
			npcs[key]["idle_override"] = str(e[11]) if e.size() > 11 else ""
			_level_tag(npcs[key], key)
		elif not queued.has(key):
			queued[key] = true
			pending.append([key, id, float(e[2]), float(e[3]), float(e[4]), int(e[5]), int(e[6]), npc_floor.get(key, -1), str(e[11]) if e.size() > 11 else ""])
			_prebuild(id)
	for key in npcs.keys():
		if not seen.has(key):
			_remove(npcs, key)
	for key in pending_named.keys():
		if not seen.has(key):
			pending_named.erase(key)
	if not pending.is_empty():
		pending = pending.filter( func(p): return seen.has(p[0]))
		queued.clear()
		for p in pending:
			queued[p[0]] = true
	preload("res://chunk_audit.gd").add("s npcs", part_at)
	part_at = Time.get_ticks_usec()

	var seen_p: = {}
	for e in msg["p"]:
		var slot: int = int(e[0])
		seen_p[slot] = true
		if others.has(slot):
			_update(others[slot], float(e[1]), float(e[2]), float(e[3]), int(e[4]), int(e[5]), int(e[6]), other_floor.get(slot, -1))
		else:
			_create(others, slot, -1, float(e[1]), float(e[2]), float(e[3]), int(e[4]), int(e[5]), other_floor.get(slot, -1))
		if others.has(slot):
			var was_in = others[slot].get("swimming")
			others[slot]["swimming"] = swimmers.has(slot)
			if was_in == false and swimmers.has(slot) and not _start_dive(others[slot]):
				_splash(others[slot])
			if not swimmers.has(slot):
				_note_feet(others[slot], float(e[8]) if e.size() > 8 else 0.0)
				others[slot].erase("dive_y")
			if _sailing_crew.has(slot):
				others[slot]["sailing_walk"] = _sailing_crew[slot]
				if player != null and (player.sailing_driven or player.deck_boat != null) and not is_nan(player.sailing_height):
					var deck: Vector3 = others[slot]["to"]
					deck.y = player.sailing_height
					others[slot]["to"] = deck
			elif _boat_decks.has(slot):
				var to: Vector3 = others[slot]["to"]
				to.y = _boat_decks[slot]
				others[slot]["to"] = to
				others[slot]["sailing_walk"] = false
			elif others[slot].has("sailing_walk"):
				others[slot].erase("sailing_walk")
			if _sailing_crew.has(slot) and _places_mine.has(slot):
				others[slot]["deck_place"] = _places_mine[slot]
			elif _places_other.has(slot):
				others[slot]["deck_place"] = _places_other[slot]
			else:
				others[slot].erase("deck_place")
				others[slot].erase("deck_smooth")
			var held_clip: String = str(e[7]) if e.size() > 7 else ""
			others[slot]["carried"] = held_clip.begins_with("~")
			others[slot]["gather"] = held_clip.trim_prefix("~")
			others[slot]["jh"] = float(e[8]) if e.size() > 8 else 0.0
			others[slot]["on_top"] = e.size() > 9 and int(e[9]) == 1
	for slot in others.keys():
		if not seen_p.has(slot):
			_remove(others, slot)

	var looping: = {}
	for e in msg.get("el", []):
		looping[int(e[0])] = e
	for slot in others.keys():
		var loop_clip: String = str(looping[slot][1]) if looping.has(slot) else ""
		others[slot]["seat_lift"] = float(looping[slot][3]) if looping.has(slot) and looping[slot].size() > 3 else 0.0
		if "seat_clip" in others[slot]["visual"]:
			others[slot]["visual"].seat_clip = loop_clip if looping.has(slot) and looping[slot].size() > 4 and int(looping[slot][4]) == 1 else ""
		if loop_clip != str(others[slot].get("emote_loop", "")):
			others[slot]["emote_loop"] = loop_clip
			others[slot]["emote_step"] = int(looping[slot][2]) if looping.has(slot) else 0
			if loop_clip != "":
				others[slot]["visual"].release()

	var falling: = {}
	for e in msg.get("sd", []):
		falling[int(e[0])] = e
	for slot in others.keys():
		if falling.has(slot):
			others[slot]["sky"] = falling[slot]
		elif others[slot].has("sky"):
			others[slot].erase("sky")
	foes.clear()
	for s in msg.get("foe", []):
		foes[int(s)] = true
	var skulled: = {}
	for s in msg.get("sk", []):
		skulled[int(s)] = true
	var mates: = {}
	for s in msg.get("mate", []):
		mates[int(s)] = true
	for slot in others.keys():
		FX.skull(others[slot]["node"], skulled.has(slot))
		_set_friend(others[slot], mates.has(slot))
	var friendly: = {}
	for k in msg.get("fn", []):
		friendly[int(k)] = true
	for key in npcs.keys():
		_set_friend(npcs[key], friendly.has(key))
	var praying: = {}
	for f in msg.get("np", []):
		praying[int(f[0])] = int(f[1])
	for key in npcs.keys():
		var nd: Dictionary = npcs[key]
		if not praying.has(key) and not nd.has("np"):
			continue
		var want: int = int(praying.get(key, 0))
		if int(nd.get("np", -1)) != want:
			FX.overhead(nd["node"], want - 1, _npc_bar_y(nd) + FX.HEAD_PRAYER - FX.HEAD_BAR, FX.OVERHEAD_TOP)
			if want > 0:
				nd["np"] = want
			else:
				nd.erase("np")
	_apply_ghosts(msg.get("gh", []))
	preload("res://chunk_audit.gd").add("s players", part_at)


var _sailing_crew: = {}
var _boat_decks: = {}



func on_boats(message: Dictionary) -> void :
	_boat_decks.clear()
	_places_other.clear()
	for b: Array in message.get("b", []):
		for slot in b[9]:
			_boat_decks[int(slot)] = float(b[5])
		if b.size() > 14:
			for pl: Array in b[14]:
				if pl.size() >= 4:
					_places_other[int(pl[0])] = [str(int(b[0])), Vector3(float(pl[1]), float(pl[2]), float(pl[3]))]


var _places_mine: = {}
var _places_other: = {}
var _dock: Node




func _deck_boat(owner: String) -> Node3D:
	if _dock == null or not is_instance_valid(_dock):
		_dock = get_tree().get_first_node_in_group("sailing_dock")
	return _dock.boat_node_for(owner) if _dock != null and _dock.has_method("boat_node_for") else null


func on_sailing(message: Dictionary) -> void :
	_sailing_crew.clear()
	_places_mine.clear()
	if int(message.get("on", 0)) == 1 and int(message.get("driving", 0)) == 1:
		for seat: Array in message.get("crew", []):
			_sailing_crew[int(seat[0])] = int(seat[1]) == 1
			if seat.size() >= 7:
				_places_mine[int(seat[0])] = ["mine", Vector3(float(seat[4]), float(seat[5]), float(seat[6]))]
	for slot in others:
		if _sailing_crew.has(slot):
			others[slot]["sailing_walk"] = _sailing_crew[slot]
		else:
			others[slot].erase("sailing_walk")


func _remove(table: Dictionary, key: int) -> void :
	(table[key]["node"] as Node3D).queue_free()
	table.erase(key)
	if table == npcs:
		npc_removed.emit(key)



func _sunk(id: int, east: float, north: float, lv: = -1) -> Vector3:
	var g: = _ground(east, north, lv, false)
	var p: = _lifted(id, g)
	if p.y == g.y and player != null and player.has_method("snow_sink"):
		p.y -= player.snow_sink(east, north, lv)
	return p




const DIVE_DROP: = 0.5
const FEET_MSEC: = 250


func _note_feet(n: Dictionary, jump: float) -> void :
	var now: = Time.get_ticks_msec()
	var feet: Array = n.get("feet", [])
	var y: float = n["to"].y + jump
	var v: = 0.0
	if not feet.is_empty() and now > int(feet[-1][0]):
		v = (y - float(feet[-1][1])) * 1000.0 / float(now - int(feet[-1][0])) if jump > 0.0 else 0.0
	feet.append([now, y, clampf(v, - JUMP_V * 2.0, JUMP_V), Vector2(n["to"].x, n["to"].z)])
	while now - int(feet[0][0]) > FEET_MSEC:
		feet.pop_front()
	n["feet"] = feet


func _start_dive(n: Dictionary) -> bool:
	var feet: Array = n.get("feet", [])
	n.erase("feet")
	if feet.is_empty() or Vector2(n["to"].x, n["to"].z).distance_to(feet[-1][3]) > 2.0 or Time.get_ticks_msec() - int(feet[-1][0]) > FEET_MSEC:
		return false
	var top: Array = feet[-1]
	for f in feet:
		if float(f[1]) > float(top[1]) and float(top[2]) == 0.0:
			top = f
	if float(top[1]) - float(n["to"].y) < DIVE_DROP:
		return false
	n["dive_y"] = float(top[1])
	n["dive_v"] = float(top[2])
	if n["visual"].has_method("release"):
		n["visual"].release()
	return true



func _splash(n: Dictionary) -> void :
	var at: Vector3 = _ground(float(n["to"].x), - float(n["to"].z))
	FX.gfx_burst(world_effects, 68, at)
	if sfx != null:
		sfx.play_at("c_water_plop", at)


func _ground(east: float, north: float, lv: = -1, mine: = true) -> Vector3:
	var h: = 0.0
	if player != null and player.has_method("height_at"):
		h = player.height_at(east, north, lv, mine)
	return Vector3(east, h, - north)




func _set_floor(n: Dictionary, lv: int) -> void :
	n["lv"] = lv
	var shown: bool = lv < 0 or player == null or lv < int(player.level) or floors_above
	if shown != bool(n.get("floor_shown", true)):
		n["floor_shown"] = shown
		(n["node"] as Node3D).visible = shown and not hidden(n)



static func hidden(n: Dictionary) -> bool:
	return bool(n.get("eh_hide", false))


static func off_floor(n: Dictionary) -> bool:
	return int(n.get("lv", -1)) >= 0



func _lifted(id: int, p: Vector3) -> Vector3:
	if not String(names.get(id, "")).contains("ishing spot"):
		return p

	var hub_pond: bool = player != null and (player.confine as Rect2).size.x > 0.0 and (player.confine as Rect2).has_point(Vector2(p.x, - p.z))
	return p + Vector3(0, HUB_SPOT_LIFT if hub_pond else SPOT_LIFT, 0)


func _update(n: Dictionary, east: float, north: float, yaw: float, hp: int, maxhp: int, state: int, lv: = -1) -> void :
	var ground_started: = Time.get_ticks_usec() if profile_crowd_parts else 0
	var v: Node3D = n["visual"]
	if int(n["id"]) < 0 and v.has_method("has_anim"):

		if state == 5 and v.has_anim("a836") and not v.hold:
			v.play_hold("a836", 1.0)
		elif state != 5 and v.hold:
			v.release()
	n["to"] = _sunk(int(n["id"]), east, north, lv)
	if profile_crowd_parts and slow.is_valid(): slow.call("snapshot ground", (Time.get_ticks_usec() - ground_started) / 1000.0)
	if bool(n.get("swimming", false)) and player != null and player.has_method("under_deck_h"):
		var wet: float = player.under_deck_h(east, north)
		if not is_nan(wet):
			var at: Vector3 = n["to"]
			at.y = wet
			n["to"] = at

	if int(n["id"]) >= 0 and Vector2(n["node"].position.x, n["node"].position.z).distance_to(Vector2(n["to"].x, n["to"].z)) > 32.0:
		n["node"].position = n["to"]
	elif int(n["id"]) >= 0 and String(names.get(int(n["id"]), "")).contains("ishing spot")\
	and Vector2(n["node"].position.x, n["node"].position.z).distance_to(Vector2(n["to"].x, n["to"].z)) > 0.75:
		n["node"].position = n["to"]
	_set_floor(n, lv)
	n["yaw"] = PI - yaw
	n["hp"] = hp
	n["maxhp"] = maxhp
	n["state"] = state
	var bar_started: = Time.get_ticks_usec() if profile_crowd_parts else 0
	_update_bar(n)
	if profile_crowd_parts and slow.is_valid(): slow.call("snapshot bar", (Time.get_ticks_usec() - bar_started) / 1000.0)


func _sync_crawl(n: Dictionary, key: int) -> void :
	var crawling: = native_crawl.has(key)
	if not crawling and not native_walk.has(key):
		n.erase("crawl_motion")
		return
	var node: Node3D = n["node"]
	var point: = Vector2(node.position.x, - node.position.z)
	var motion = n.get("crawl_motion")
	var turning: = int(native_crawl[key] if crawling else native_walk[key])
	if motion == null or motion.crawling != crawling or int(n.get("crawl_epoch", -1)) != _view_epoch or (motion.frozen and int(n["hp"]) > 0) or point.distance_to(motion.point()) > 32.0:
		motion = NativeNpcCrawl.new(point, float(n["yaw"]), turning, crawling)
		n["crawl_motion"] = motion
		n["crawl_epoch"] = _view_epoch
	motion.turn_speed = turning
	if int(n["hp"]) <= 0 or int(n["state"]) == 5:
		motion.freeze(point, float((n["visual"] as Node3D).rotation.y))
		return
	motion.push(Vector2(n["to"].x, - n["to"].z))


func _create(table: Dictionary, key: int, id: int, east: float, north: float, yaw: float, hp: int, maxhp: int, lv: = -1) -> void :
	if table == npcs and id in NO_FLINCH:
		for body in _duke_sleepers:
			if is_instance_valid(body):
				(body as Node).queue_free()
		_duke_sleepers.clear()
	var holder: = Node3D.new()
	var visual: Node3D = _make_visual(id)
	if invisible.has(id):
		if not (table == npcs and (attackable.get(key, false) or clickable(id) or hp < maxhp)):
			holder.free()
			return
		visual = _ghost(id)
	var placeholder: = false
	if visual == null:
		placeholder = true
		_request_model(id)
		visual = _capsule(id)
	holder.add_child(visual)
	add_child(holder)
	var p: = _sunk(id, east, north, lv)
	holder.position = p
	visual.rotation.y = PI - yaw
	table[key] = {"node": holder, "visual": visual, "id": id, "to": p, "yaw": PI - yaw, "hp": hp, "maxhp": maxhp, 
		"state": 0, "bar": null, "tele": null, "placeholder": placeholder, "pet": table == npcs and is_pet(key)}
	_fit_pet(table[key], visual)
	if table == npcs and id in HUEY_BARS:
		table[key]["bar_top"] = 2.6
	if table == npcs:
		_sync_crawl(table[key], key)
		npc_added.emit(key, id)
	_set_floor(table[key], lv)
	_update_bar(table[key])
	if table == npcs and pending_named.has(key):
		var named: String = pending_named[key]
		pending_named.erase(key)
		_npc_anim(key, named)
	if id >= PVP_TYPE_BASE and table == npcs:
		_dress_dummy(key)
	elif table == npcs and npc_worn.has(key):
		_wear_npc(key)
	elif table == others and player_info.has(key):
		_dress(table[key], player_info[key])





func on_pvpbot(msg: Dictionary) -> void :
	var key: = int(msg.get("key", -1))
	if key < 0:
		return
	var switched: bool = pvp_info.has(key) and str(pvp_info[key].get("worn", [])) != str(msg.get("worn", []))
	var spec_only: bool = pvp_info.has(key) and _only_spec_changed(pvp_info[key], msg)
	pvp_info[key] = msg
	if spec_only:
		return
	if npcs.has(key):
		_dress_dummy(key)
		if switched and sfx != null:
			sfx.play_at(sfx.id_of("default_equipment"), (npcs[key]["node"] as Node3D).global_position, -3.0)



const SANTA_HAT: = 1050
func on_npcworn(msg: Dictionary) -> void :
	var key: = int(msg.get("key", -1))
	if key < 0:
		return
	var worn: Array = (msg.get("worn", []) as Array).duplicate()
	if SANTA_HAT not in worn and preload("res://xmas_fx.gd").on():
		worn.append(SANTA_HAT)
	npc_worn[key] = worn
	_wear_npc(key)




func _wear_npc(key: int) -> void :
	if not npcs.has(key) or not npc_worn.has(key):
		return
	var n: Dictionary = npcs[key]
	var visual = n["visual"]
	if visual == null or not visual.has_method("add_attachment"):
		return
	var id: = int(n["id"])
	var ids: Array = npc_worn[key]
	var tag: = ",".join(ids.map( func(v): return str(int(v))))
	if str(n.get("worn_rig", "")) != tag and id >= 0 and id < PVP_TYPE_BASE:
		if npc_pack == null:
			npc_pack = preload("res://npc_pack.gd").shared()
		var items: Array = []
		for raw in ids:
			var path: String = visual.wear_path(int(raw))
			if Bundle.has(path):
				var d = JSON.parse_string(Bundle.text(path))
				if d is Dictionary and d.has("pos"):
					items.append(d)
		if items.size() == ids.size() and npc_pack.has(id):
			var built: Array = npc_pack.build_wearing(id, items, tag)
			var pc: = OsrsCharacter.new()
			if not built.is_empty() and not built[0].get("invisible", false) and pc.load_from_data("npcpack:%d+%s" % [id, tag], built[0], built[1]):
				pc.play("ready")
				pc.rotation.y = (visual as Node3D).rotation.y
				(visual as Node3D).queue_free()
				(n["node"] as Node3D).add_child(pc)
				n["visual"] = pc
				n["placeholder"] = false
				n["worn_rig"] = tag
				visual = pc
			else:
				pc.free()
	for raw in ids:
		var item_id: = int(raw)
		var m: Dictionary = item_meta.get(item_id, {})
		if m.has("m"):
			_attach(visual, int(m.get("w", -1)), item_id)




func _dress_dummy(key: int) -> void :
	if not npcs.has(key) or not pvp_info.has(key):
		return
	_dress(npcs[key], pvp_info[key])



func node_of_player(lower_name: String) -> Node3D:
	for slot in player_info:
		if str(player_info[slot].get("name", "")).to_lower() == lower_name and others.has(slot):
			return others[slot]["node"]
	return null



var _cos_tele_until: = {}


func _cos_tele_hides(slot: int) -> bool:
	return slot != my_slot and int(_cos_tele_until.get(slot, 0)) > Time.get_ticks_msec()



func cosmetics_changed() -> void :
	for slot in others:
		if player_info.has(slot):
			_dress(others[slot], player_info[slot])
	_redraw_tags()



func _store_pet_shown(key: Variant) -> bool:
	var k: = int(key)
	return not (k >= 8500000 and k < 9000000 and (k - 8500000) % 4096 != my_slot and not CosView.shows("pets"))



func on_pview(msg: Dictionary) -> void :
	var slot: = int(msg.get("slot", -1))
	if slot == my_slot and player != null and msg.has("look"):
		player.on_look(msg["look"])
		if msg.has("cs"):
			player.character.set_look(CosFx.look(msg["look"], msg["cs"]))
			CosFx.apply(player.character, msg["cs"])
		player.character.set_npc_form(int(msg.get("modelNpc", -1)), msg)
		player.character.set_mount(int(msg.get("mountNpc", -1)), msg)
		if OS.has_feature("web") and (_web_lib(int(msg.get("modelNpc", -1))) != "" or _web_lib(int(msg.get("mountNpc", -1))) != ""):
			_web_looks[slot] = msg
	if slot == my_slot and player != null:
		var mine: Array = msg.get("motif", [-1, -1])
		player.character.set_motif(int(mine[0]), int(mine[1]), int(mine[2]) if mine.size() > 3 else 0, int(mine[3]) if mine.size() > 3 else 0)
	if slot == my_slot:
		my_lit = int(msg.get("lit", 0))
		my_lito = int(msg.get("lito", -1))
	if slot < 0 or slot == my_slot:
		return
	var switched: bool = player_info.has(slot) and str(player_info[slot].get("worn", [])) != str(msg.get("worn", []))
	var spec_only: bool = player_info.has(slot) and _only_spec_changed(player_info[slot], msg)
	player_info[slot] = msg
	if spec_only:
		return
	if others.has(slot):
		_dress(others[slot], msg)
		if switched and sfx != null:
			sfx.play_at(sfx.id_of("default_equipment"), (others[slot]["node"] as Node3D).global_position, -3.0)



func _dress(n: Dictionary, info: Dictionary) -> void :
	var visual = n["visual"]
	if visual == null or not visual.has_method("add_attachment"):
		return
	var other: = int(n["id"]) == -1
	var cs: Dictionary = CosView.cs_of(info.get("cs", {})) if other else info.get("cs", {})
	if other and not CosView.shows("gear") and info.has("real"):
		info = info.merged(info["real"], true)
	visual.set_npc_form(int(info.get("modelNpc", -1)), info)
	visual.set_mount(int(info.get("mountNpc", -1)), info)
	if OS.has_feature("web") and int(info.get("slot", -1)) >= 0 and (_web_lib(int(info.get("modelNpc", -1))) != "" or _web_lib(int(info.get("mountNpc", -1))) != ""):
		_web_looks[int(info["slot"])] = info
	if int(n["id"]) >= 0:
		names[int(n["id"])] = str(info.get("name", "Dummy"))
	if info.has("look"):
		visual.set_look(CosFx.look(info["look"], cs))
	var hidden: Array = []
	var slots: = {}
	var skins: = not other or CosView.shows("skins")
	for raw in info.get("worn", []):
		var id: = int(raw)
		if not skins and item_meta.get(id, {}).has("sk"):
			id = int(item_meta[id]["sk"])
		var m: Dictionary = item_meta.get(id, {})
		if not m.has("m"):
			continue
		var slot: = int(m.get("w", -1))
		slots[slot] = true
		_attach(visual, slot, id)
		for s in [slot, int(m.get("w2", -1)), int(m.get("w3", -1))]:
			if KIT_PART.has(s) and not (KIT_PART[s] in hidden):
				hidden.append(KIT_PART[s])
		if (8 in [int(m.get("w2", -1)), int(m.get("w3", -1))]) and not ("head" in hidden) and not m.has("face"):
			hidden.append("head")

	for slot in visual.attachments.keys():
		if slot is int and not slots.has(slot):
			visual.remove_attachment(slot)
	visual.set_hidden_parts(hidden)
	for k in ["stand", "walk", "atk", "run"]:
		var a: = str(info.get(k, ""))
		if a != "" and visual.has_anim(a):
			n[k] = a
	if not n.has("run") and visual.has_anim("run"):
		n["run"] = "run"
	var tag: Sprite3D = n.get("tag")
	if tag == null:
		tag = NameTag.make()
		tag.position = Vector3(0, TAG_Y, 0)
		tag.add_to_group("bot_tag")
		tag.visible = read_bot_tags()
		(n["node"] as Node3D).add_child(tag)
		n["tag"] = tag
	var pray: = clampi(int(info.get("pray", 0)), 0, 3)
	_tag_text(n, info)
	FX.overhead(n["node"], pray - 1, FX.HEAD_PRAYER, FX.OVERHEAD_TOP)
	CosFx.apply(visual, cs)
	if visual.has_method("set_motif"):
		var motif: Array = info.get("motif", [-1, -1])
		visual.set_motif(int(motif[0]), int(motif[1]), int(motif[2]) if motif.size() > 3 else 0, int(motif[3]) if motif.size() > 3 else 0)



var clan_members: = {}
var _clan_icon: Texture2D
var team_tint: = {}
var my_level: = 3



func on_clan_state(message: Dictionary) -> void :
	var members: = {}
	var clan = message.get("clan")
	if clan is Dictionary:
		for member in clan.get("members", []):
			members[String(member[0]).to_lower()] = true
	if members == clan_members:
		return
	clan_members = members
	if _clan_icon == null and not clan_members.is_empty():
		_clan_icon = preload("res://osrs_window.gd").sprite("group_clanmate")
	_redraw_tags()



func _set_friend(n: Dictionary, on: bool) -> void :
	if bool(n.get("friend", false)) == on:
		return
	n["friend"] = on
	if n.has("tag_info"):
		_tag_text(n, n["tag_info"])


func set_team_tints(tints: Dictionary) -> void :
	team_tint = tints
	_redraw_tags()



func set_my_level(level: int) -> void :
	if level != my_level:
		my_level = level
		_redraw_tags()


func _redraw_tags() -> void :
	for group in [npcs, others]:
		for k in group:
			if group[k].has("tag_info"):
				_tag_text(group[k], group[k]["tag_info"])
	for k in npcs:
		_level_tag(npcs[k], k)




func _level_tag(n: Dictionary, key: int) -> void :
	if n.has("tag_info") or int(n.get("id", 0)) < 0:
		return
	var lv: = int(levels.get(key, 0))
	var tag: Sprite3D = n.get("tag")
	if lv <= 0 or (lv <= my_level and not npc_levels_all) or not bool(attackable.get(key, false)):
		if tag != null and n.has("level_tag"):
			tag.queue_free()
			n.erase("tag")
			n.erase("level_tag")
		return
	if tag == null:
		tag = NameTag.make()
		tag.no_depth_test = false
		tag.visible = read_bot_tags()
		(n["node"] as Node3D).add_child(tag)
		n["tag"] = tag
		n["level_tag"] = -1
	var half_bar: = 0.12 if int(n["maxhp"]) >= 300 else 0.085
	var native_height: = 0.0
	for native_bar in n.get("native_headbars", {}).values():
		if is_instance_valid(native_bar): native_height += native_bar.mesh.size.y + 2.0 / 30.0
	tag.position = Vector3(0, _npc_bar_y(n) + half_bar + 0.2 + native_height, 0)
	if int(n["level_tag"]) != lv * 1000 + my_level:
		n["level_tag"] = lv * 1000 + my_level
		NameTag.draw_runs(tag, [["(level-%d)" % lv, NameTag.level_colour(lv, my_level)]])



func _npc_bar_y(n: Dictionary) -> float:
	if n.has("bar_top"):
		return float(n["bar_top"])
	return maxf(_top_of(n), 1.5) + 0.25



static var bot_tags: = true
static var _tags_read: = false
const VIEW_CFG: = "user://view.cfg"


static func read_bot_tags() -> bool:
	if not _tags_read:
		_tags_read = true
		var cf: = ConfigFile.new()
		if cf.load(VIEW_CFG) == OK:
			bot_tags = bool(cf.get_value("bots", "tags", true))
	return bot_tags



static func set_bot_tags(tree: SceneTree, on: bool) -> void :
	bot_tags = on
	_tags_read = true
	var cf: = ConfigFile.new()
	cf.load(VIEW_CFG)
	cf.set_value("bots", "tags", on)
	cf.save(VIEW_CFG)
	tree.call_group("bot_tag", "set", "visible", on)






func _tag_text(n: Dictionary, info: Dictionary) -> void :
	var tag: Sprite3D = n.get("tag")
	if tag == null:
		return
	var nm: = str(info.get("name", ""))
	n["tag_info"] = info
	var mode: int = Supporter.tag_mode
	var nc: = CosView.nc_of(int(info.get("nc", 0)))
	if mode == 2 and nc >= 4:
		nc = 0
	var rank: = CosView.rank_of(int(info.get("rank", 0)))


	var icon: = []
	var badge: Texture2D = Chat.rank_texture(rank) if crowns_on and rank >= 2 else null
	if badge != null:
		icon.append(badge)
	if int(n.get("id", 0)) == -1 and clan_members.has(nm.to_lower()) and _clan_icon != null:
		icon.append(_clan_icon)
	_drop_crown(n["node"])

	var tinted: = team_tint.has(nm.to_lower()) or bool(n.get("friend", false))
	var col: Color = team_tint.get(nm.to_lower(), preload("res://duel_ui.gd").TEAM_GREEN if tinted else NameTag.NAME_COLOUR)
	var nf: = RankFx.name_rank(rank, nc, true) if not tinted and mode == 0 else 0
	var fx: Texture2D = RankFx.piece(null, null, "", 0, nm, nf, false, "b12") if nf > 0 else null
	if fx != null:
		var cb_fx: = int(info.get("cb", 0))
		NameTag.draw_runs(tag, [[nm, NameTag.NAME_COLOUR, fx], [" ", NameTag.NAME_COLOUR], ["(level-%d)" % cb_fx, NameTag.level_colour(cb_fx, my_level)]], icon)
		return
	if not tinted and nc == 4:
		col = Supporter.FOUNDER_COLOUR
	if not tinted and Supporter.GAME.has(nc):
		var cols: Array = Supporter.two_tone(nc)
		if not cols.is_empty():
			var runs: = []
			var i: = 0
			var letters: = nm.replace(" ", "").length()
			for ch in nm:
				runs.append([ch, Supporter.blend(cols, i, letters)])
				if ch != " ":
					i += 1
			runs.append([" ", NameTag.NAME_COLOUR])
			var cb: = int(info.get("cb", 0))
			runs.append(["(level-%d)" % cb, NameTag.level_colour(cb, my_level)])
			NameTag.draw_runs(tag, runs, icon)
			return
		col = Color(Supporter.GAME[nc])
	NameTag.draw_name(tag, nm, col, int(info.get("cb", 0)), my_level, icon)



static func _drop_crown(node: Node3D) -> void :
	var spr: = node.get_node_or_null("crown") if node != null else null
	if spr != null:
		spr.free()



enum {TAGS_ALL, TAGS_HOVER, TAGS_OFF}
const TAG_PIXEL: = NameTag.PIXEL
const TAG_Y: = 1.84
const TAG_FAR_REF: = 14.0
const TAG_FAR_MIN: = 0.75
const TAG_HOVER_PX: = 80.0
static var tag_size: = 1.0
static var tag_mode: = TAGS_ALL
static var npc_timers: = false
var force_tags: = false




func _update_tags() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var hovered: Node3D = null
	if tag_mode == TAGS_HOVER and bot_tags and not force_tags:
		var mouse: = get_viewport().get_mouse_position()
		var best: = TAG_HOVER_PX
		for group in [npcs, others]:
			for k in group:
				var node: Node3D = group[k].get("node")
				if node == null or not group[k].has("tag") or cam.is_position_behind(node.global_position):
					continue
				var d: = cam.unproject_position(node.global_position + Vector3(0, 1.0, 0)).distance_to(mouse)
				if d < best:
					best = d
					hovered = node
	for group in [npcs, others]:
		for key in group:
			var n: Dictionary = group[key]
			var tag: Sprite3D = n.get("tag")
			var node: Node3D = n.get("node")
			if tag == null or node == null or not is_instance_valid(node):
				continue
			var show: bool = bot_tags and (force_tags or tag_mode == TAGS_ALL or (tag_mode == TAGS_HOVER and node == hovered))
			var crown: Sprite3D = node.get_node_or_null("crown")
			if crown != null and crown.visible != (show and crowns_on):
				crown.visible = show and crowns_on
			if not show and not tag.visible:
				continue
			var k_size: = tag_size * clampf(TAG_FAR_REF / maxf(cam.global_position.distance_to(node.global_position), 0.1), TAG_FAR_MIN, 1.0)
			var changed: bool = show != tag.visible or absf(k_size - float(n.get("tag_scale", 1.0))) > 0.01
			if show != tag.visible:
				tag.visible = show
			if changed:
				n["tag_scale"] = k_size
				tag.pixel_size = TAG_PIXEL * k_size
				if crown != null:
					crown.pixel_size = BADGE_PIXEL * k_size
				if group == others:
					_place_say(key)


const BADGE_PIXEL: = TAG_PIXEL
const OWN_BAR: = Vector2(0.55, 0.09)
const OWN_STAM_H: = 0.036
var crowns_on: = true




func _crown(node: Node3D, rank: int, lines: int, height: float) -> void :
	var spr: Sprite3D = node.get_node_or_null("crown")
	var tex: Texture2D = Chat.rank_texture(rank)
	if tex == null:
		if spr != null:
			spr.queue_free()
		return
	if spr == null:
		spr = Sprite3D.new()
		spr.name = "crown"
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.fixed_size = true
		spr.no_depth_test = true
		spr.shaded = false
		spr.pixel_size = BADGE_PIXEL
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.render_priority = 30
		spr.add_to_group("rank_crown")
		node.add_child(spr)
	spr.texture = tex
	spr.visible = crowns_on
	spr.position = Vector3(0, height, 0)

	spr.offset = Vector2(0, ((13.0 * lines + 6.0) * 1.375 + 8.0) * (0.0008 / BADGE_PIXEL))



func set_crowns(on: bool) -> void :
	if on == crowns_on:
		return
	crowns_on = on
	get_tree().call_group("rank_crown", "set", "visible", on)
	_redraw_tags()
	for slot in [my_slot] + others.keys():
		_place_say(slot)



func set_own_rank(rank: int) -> void :
	if player != null:
		_crown(player, rank if rank == 2 or rank == 3 else 0, 0, 2.0)



func say(slot: int, text: String) -> void :
	var node: = _slot_node(slot)
	if node == null:
		return
	var old: = node.get_node_or_null("say")
	if old != null:
		old.name = "say_old"
		old.queue_free()
	var l: = OverheadText.build(text)
	l.name = "say"
	node.add_child(l)
	_place_say(slot)
	OverheadText.run(l)



func _npc_say(key: int, text: String) -> void :
	if not npcs.has(key):
		return
	var node: Node3D = npcs[key]["node"]
	var old: = node.get_node_or_null("say")
	if old != null:
		old.name = "say_old"
		old.queue_free()
	var l: = OverheadText.build(text)
	l.name = "say"
	node.add_child(l)
	l.position = Vector3(0, TAG_Y + 0.3, 0)
	OverheadText.run(l)


const TAG_HALF_LINE: = 13.0 * 1.375 * 0.0008
const SAY_GAP: = 0.006





func _place_say(slot: int) -> void :
	var node: = _slot_node(slot)
	if node == null:
		return
	var l: Node3D = node.get_node_or_null("say")
	if l == null:
		return
	var mine: = slot == my_slot
	var n: Dictionary = _me if mine else others.get(slot, {})
	var head: = 2.0 if mine else TAG_Y
	var y: = head
	var bar: Node3D = n.get("bar")
	if bar != null and bar.visible and bar.get_child_count() > 0:
		var q: = (bar.get_child(0) as MeshInstance3D).mesh as QuadMesh
		y = maxf(y, bar.position.y + q.size.y * 0.5)

	var bottom: = (0.022 if mine else 0.0946) if y == head else SAY_GAP
	var tag: Sprite3D = n.get("tag")
	if tag != null and tag.visible:
		bottom = maxf(bottom, TAG_HALF_LINE * (tag.pixel_size / TAG_PIXEL) + SAY_GAP)
	var crown: Sprite3D = node.get_node_or_null("crown")
	if crown != null and crown.visible and crown.texture != null:
		bottom = maxf(bottom, (crown.offset.y + crown.texture.get_height() * 0.5) * crown.pixel_size + SAY_GAP)
	l.position = Vector3(0, y, 0)
	OverheadText.set_bottom(l, bottom)



func _only_spec_changed(a: Dictionary, b: Dictionary) -> bool:
	var x: = a.duplicate()
	var y: = b.duplicate()
	x.erase("spec")
	y.erase("spec")
	return x == y


func _attach(visual, slot: int, id: int) -> void :
	var path: String = visual.wear_path(id)
	if Bundle.has(path):
		visual.add_attachment(slot, path)
		wear_requests.erase(id)
		return
	visual.remove_attachment(slot)
	if wear_requests.has(id):
		return
	WearExport.start(id, path)
	wear_requests[id] = path



func _poll_wear() -> void :
	if wear_requests.is_empty() or Engine.get_process_frames() % 30 != 0:
		return
	var ready: = false
	for id in wear_requests.keys():
		if FileAccess.file_exists(wear_requests[id]):
			wear_requests.erase(id)
			ready = true
		elif WearExport.gave_up(id):
			wear_requests.erase(id)
		else:
			WearExport.start(id, wear_requests[id])
	if ready:
		for key in npcs:
			if int(npcs[key]["id"]) >= PVP_TYPE_BASE:
				_dress_dummy(key)
			elif npc_worn.has(key):
				_wear_npc(key)
		for slot in others:
			if player_info.has(slot):
				_dress(others[slot], player_info[slot])



var npc_pack



func melee_reach(key: Variant, swing_reach: float) -> float:
	var radius: float = 0.2 + 0.25 * footprint(int(npcs.get(key, {}).get("id", -1)))
	return maxf(swing_reach + radius, float(far_reach.get(key, 0.0)))




func melee_dist(key: Variant, me: Vector2, at: Vector2) -> float:
	var d: = me.distance_to(at)
	var fp: = footprint(int(npcs.get(key, {}).get("id", -1)))
	if fp < 2:
		return d
	var h: = fp / 2.0
	var gap: = Vector2(maxf(0.0, absf(me.x - at.x) - h), maxf(0.0, absf(me.y - at.y) - h)).length()
	return minf(d, gap + 0.2 + 0.25 * fp)


func footprint(id: int) -> int:
	if npc_pack == null:
		npc_pack = preload("res://npc_pack.gd").shared()
	return npc_pack.footprint(id) if npc_pack.ok else 1






const GHOSTS: = {945: 232.0 / 255.0, 5622: 232.0 / 255.0, 5623: 232.0 / 255.0, 5624: 232.0 / 255.0}
const GROUND_FX_LIFT: = 0.04




var _ghost_slots: = {}
var _ghost_models: = {}
const GHOST_NPC: = 10538


func _apply_ghosts(list: Array) -> void :
	var now: = {}
	for s in list:
		now[int(s)] = true
	if now.is_empty() and _ghost_slots.is_empty():
		return
	for slot in now.keys() + _ghost_slots.keys():
		var visual: Node3D = null
		if slot == my_slot and player != null:
			visual = player.character
		elif others.has(slot):
			visual = others[slot].get("visual")
		if visual == null or not is_instance_valid(visual):
			continue
		for mi in visual.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).transparency = 0.6 if now.has(slot) else 0.0


		var model = _ghost_models.get(slot)
		if now.has(slot):
			if model == null and visual.is_inside_tree() and FileAccess.file_exists("res://assets/npc/npc_%d.json" % GHOST_NPC):
				model = _make_visual(GHOST_NPC)
				if model != null:
					visual.get_parent().add_child(model)
					_ghost_models[slot] = model
			if model != null and is_instance_valid(model):
				(model as Node3D).transform = visual.transform
				visual.visible = false
		elif model != null:
			if is_instance_valid(model):
				(model as Node3D).queue_free()
			_ghost_models.erase(slot)
			visual.visible = true
	_ghost_slots = now





var _tints: = {}
var _tint_wait: = 0.0


func _on_tint(e: Array) -> void :
	var id: = "%s:%d" % [str(e[1]), int(e[2])]
	var ms: = int(e[7]) if e.size() > 7 else 0
	if _tints.has(id):
		_tint_visual_set(_tint_visual(id), Color(0, 0, 0, 0))
		_tints.erase(id)
	if ms <= 0:
		return
	var c: = _osrs_hsl(int(e[3]), int(e[4]), int(e[5]))
	c.a = clampf(float(e[6]) / 128.0, 0.0, 1.0)
	_tints[id] = {"colour": c, "until": Time.get_ticks_msec() + ms}
	_tint_visual_set(_tint_visual(id), c)


func _tint_visual(id: String) -> Node3D:
	var key: = int(id.substr(2))
	var v = null
	if id.begins_with("n:") and npcs.has(key):
		v = npcs[key].get("visual")
	elif id.begins_with("p:"):
		if key == my_slot and player != null:
			v = player.get("character")
		elif others.has(key):
			v = others[key].get("visual")
	return v if v is Node3D and is_instance_valid(v) else null


static func _tint_visual_set(visual: Node3D, c: Color) -> void :
	if visual != null and visual.has_method("set_tint"):
		visual.set_tint(c)



func _keep_tints(delta: float) -> void :
	if _tints.is_empty():
		return
	_tint_wait -= delta
	if _tint_wait > 0.0:
		return
	_tint_wait = 0.2
	var now: = Time.get_ticks_msec()
	for id in _tints.keys():
		var t: Dictionary = _tints[id]
		if now >= int(t["until"]):
			_tint_visual_set(_tint_visual(id), Color(0, 0, 0, 0))
			_tints.erase(id)
		else:
			_tint_visual_set(_tint_visual(id), t["colour"])



static func _osrs_hsl(h: int, s: int, l: int) -> Color:
	var hh: = float(h) / 64.0
	var ss: = float(s) / 8.0
	var ll: = float(l) / 128.0
	var q: = ll * (1.0 + ss) if ll < 0.5 else ll + ss - ll * ss
	var p: = 2.0 * ll - q
	var f: = func(t: float) -> float:
		t = fposmod(t, 1.0)
		if t < 1.0 / 6.0: return p + (q - p) * 6.0 * t
		if t < 0.5: return q
		if t < 2.0 / 3.0: return p + (q - p) * (2.0 / 3.0 - t) * 6.0
		return p
	return Color(f.call(hh + 1.0 / 3.0), f.call(hh), f.call(hh - 1.0 / 3.0))


func _make_visual(id: int) -> Node3D:
	var v: = _make_visual_raw(id)
	if v != null and GHOSTS.has(id):
		for mi in v.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).transparency = GHOSTS[id]
	return v


func _make_visual_raw(id: int) -> Node3D:
	var path: = "res://assets/npc/npc_%d.json" % id if (id >= 0 and id < PVP_TYPE_BASE) else "res://assets/char_man.json"
	if id in [9021, 9022, 9023, 9025, 9035, 9036, 9037, 9039, 9049, 9050, 9051] or not FileAccess.file_exists(path):


		if npc_pack == null:
			npc_pack = preload("res://npc_pack.gd").shared()
		if id >= 0 and id < PVP_TYPE_BASE and npc_pack.has(id):
			var built: Array = npc_pack.build(id)
			if not built.is_empty():
				if built[0].get("invisible", false):
					invisible[id] = true
					return null
				var pc: = OsrsCharacter.new()
				if pc.load_from_data("npcpack:%d" % id, built[0], built[1]):
					pc.play("ready")
					return pc
		return null
	if _is_marker(id):
		return null
	var c: = OsrsCharacter.new()
	if c.load_from(preload("res://asset_path.gd").of(path)):
		c.play("ready")
		return c
	return null



func clickable(id: int) -> bool:
	var raw = ops.get(str(id))
	return raw is Array and (raw as Array).any( func(o): return o != null and String(o) != "hidden")



func _is_marker(id: int) -> bool:
	if invisible.has(id):
		return true
	if id < 0:
		return false
	var f: = FileAccess.open("res://assets/npc/npc_%d.json" % id, FileAccess.READ)
	if f == null or f.get_length() > 2000:
		return false
	var marker = JSON.parse_string(f.get_as_text())
	if typeof(marker) == TYPE_DICTIONARY and marker.get("invisible", false):
		invisible[id] = true
		return true
	return false




func _ghost(id: int) -> Node3D:
	var mi: = MeshInstance3D.new()
	var w: = float(footprint(id))
	var box: = BoxMesh.new()
	box.size = Vector3(w, 1.6, w)
	mi.mesh = box
	mi.position.y = 0.8
	var mat: = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var v: = Node3D.new()
	v.add_child(mi)
	return v


func _capsule(id: int) -> Node3D:
	var mi: = MeshInstance3D.new()
	var cap: = CapsuleMesh.new()
	cap.radius = 0.25
	cap.height = 1.0
	mi.mesh = cap
	mi.position.y = 0.5
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = Color.from_hsv(fmod(maxi(id, 1) * 0.137, 1.0), 0.6, 0.9)
	mi.material_override = mat
	var v: = Node3D.new()
	v.add_child(mi)
	return v






const MAX_EXPORTS: = 3
var export_queue: Array = []
var export_running: = {}
var export_checked: = 0.0


func _request_model(id: int) -> void :
	if id < 0 or export_running.has(id) or id in export_queue or exports_failed.has(id):
		return
	if OS.has_feature("web"):
		var lib: = _web_lib(id)
		if lib != "":
			_web_models[id] = lib
			return
		exports_failed[id] = true
		return
	export_queue.append(id)


var exports_failed: = {}


var _web_models: = {}
var _web_looks: = {}



func _web_lib(id: int) -> String:
	if id < 0:
		return ""
	var lib: = str(OsrsCharacter._path_libs.get(preload("res://asset_path.gd").of("res://assets/npc/npc_%d.json" % id), ""))
	return lib if lib != "" and OsrsCharacter.lib_waiting(lib) else ""



func _web_arrivals() -> void :
	for id in _web_models.keys():
		if not OsrsCharacter.lib_waiting(_web_models[id]):
			_web_models.erase(id)
			_model_ready(id)
			if _web_lib(id) != "":
				_web_models[id] = _web_lib(id)
			else:
				print("[npcs] %s (%d): its animations came, the model is in" % [str(names.get(id, "?")), id])
	for slot in _web_looks.keys():
		var msg: Dictionary = _web_looks[slot]
		if _web_lib(int(msg.get("modelNpc", -1))) != "" or _web_lib(int(msg.get("mountNpc", -1))) != "":
			continue
		_web_looks.erase(slot)
		if slot == my_slot and player != null:
			player.character.set_npc_form(int(msg.get("modelNpc", -1)), msg)
			player.character.set_mount(int(msg.get("mountNpc", -1)), msg)
		elif others.has(slot):
			_dress(others[slot], player_info.get(slot, msg))



func web_waiting() -> int:
	return _web_models.size()


const WEB_NPCS_KEPT: = 40
var _web_trim: = 0.0


func _pump_exports(delta: float) -> void :
	if OS.has_feature("web"):
		_web_arrivals()
		_web_trim += delta
		if _web_trim >= 5.0:
			_web_trim = 0.0
			OsrsCharacter.trim_npcs(WEB_NPCS_KEPT)
	while export_running.size() < MAX_EXPORTS and export_queue.size() > 0:
		var id: int = export_queue.pop_front()
		var path: = preload("res://asset_path.gd").of("res://assets/npc/npc_%d.json" % id)
		var script: = preload("res://asset_path.gd").of("res://").path_join("../tools/extract/charexport.py").simplify_path()
		var pid: = OS.create_process("python", [script, str(id), path]) if FileAccess.file_exists(script) else -1
		if pid <= 0:
			exports_failed[id] = true
		else:
			export_running[id] = {"path": path, "t": 0.0}
	export_checked += delta
	if export_checked < 0.7:
		return
	export_checked = 0.0
	for id in export_running.keys():
		var info: Dictionary = export_running[id]
		info["t"] += 0.7
		if FileAccess.file_exists(info["path"]):
			export_running.erase(id)
			_model_ready(id)
		elif info["t"] > 120.0:
			export_running.erase(id)
			exports_failed[id] = true


static var _type_tops: = {}









func _top_of(n: Dictionary) -> float:
	if n.has("top"):
		return float(n["top"])
	var visual: Node = n["visual"]
	var key: = int(n.get("id", -1))
	var top: = 0.0
	if _type_tops.has(key) and not bool(n.get("pet", false)):
		top = float(_type_tops[key])
	else:
		for mi in visual.find_children("*", "MeshInstance3D", true, false):
			var c: Node = (mi as Node).get_parent()
			while c != null and c != visual and not (c.get("lib") is Dictionary):
				c = c.get_parent()
			if (mi as MeshInstance3D).visible:
				top = maxf(top, _posed_top(c, mi as MeshInstance3D))
		if not bool(n.get("placeholder", false)) and not bool(n.get("pet", false)):
			_type_tops[key] = top
	if top > 12.0:
		top = 0.0
	if not bool(n.get("placeholder", false)):
		n["top"] = top
	return top



func _posed_top(c: Variant, m: MeshInstance3D) -> float:
	var mat: = m.get_active_material(0) as ShaderMaterial
	if mat == null or m.mesh == null:
		return 0.0
	var rs = mat.get_shader_parameter("rs")
	if not (rs is Vector3):
		return 0.0
	var tex: Variant = mat.get_shader_parameter("anim_tex")
	var library: Variant = c.get("lib") if c != null else null
	var clips: Variant = c.get("anims") if c != null else null
	if tex == null or not (library is Dictionary) or not (clips is Dictionary) or not (clips as Dictionary).has("ready"):
		return - m.mesh.get_aabb().position.y * (rs as Vector3).y
	var f: = int(clips["ready"]["start"])
	var ctx: = {"lib": library, "tex": tex, "m": {}, "a": Vector4(f, f, 0.0, 1.0), "b": Vector4.ZERO, "legs": Vector4.ZERO}
	var low: = 0.0
	for d in PosePick._surfaces_of(m.mesh):
		var v: PackedVector3Array = d["v"]
		var multi: bool = d["c0"] != null
		for i in v.size():
			var q: Vector3 = PosePick._skinned_multi(ctx, v[i], i, d) if multi else PosePick._skinned(ctx, v[i], d["uv"][i] if d["uv"] != null else Vector2.ZERO)
			low = minf(low, q.y)
	return - low * (rs as Vector3).y



const PET_SCALE: = {14779: 0.16, 
	7881: 0.9, 7931: 0.9, 7932: 0.85, 7933: 0.8, 7934: 0.6, 7935: 0.65, 7936: 0.6, 7937: 0.6, 7938: 0.6, 7939: 0.8, 7940: 0.4, 11246: 0.35}


func _fit_pet(n: Dictionary, visual: Node3D) -> void :
	if n.get("pet", false):
		visual.scale = Vector3.ONE * float(PET_SCALE.get(int(n["id"]), 1.0))



const SCUTTLE_RATE: = 14.0
const SCUTTLE_HOP: = 0.025
const SCUTTLE_ROCK: = 0.05


func _scuttle(n: Dictionary, visual: Node3D, moving: bool, delta: float) -> void :
	var phase: float = float(n.get("scuttle", 0.0))
	if moving:
		phase += SCUTTLE_RATE * delta
		n["scuttle"] = phase
		visual.position.y = absf(sin(phase)) * SCUTTLE_HOP
		visual.rotation.z = sin(phase) * SCUTTLE_ROCK
	else:
		visual.rotation.z = lerpf(visual.rotation.z, 0.0, 1.0 - exp(-12.0 * delta))


func _reform(n: Dictionary, id: int) -> void :


	var old_id: = int(n["id"])
	if not bool(n.get("placeholder", false)) and ((old_id in [9021, 9022, 9023] and id in [9021, 9022, 9023]) or (old_id in [9035, 9036, 9037] and id in [9035, 9036, 9037]) or (old_id in [12204, 12205] and id in [12204, 12205])):
		n["id"] = id
		return
	var v: Node3D = _make_visual(id)
	var placeholder: = v == null
	if placeholder:
		_request_model(id)
		v = _capsule(id)
	var old: Node3D = n["visual"]
	v.rotation.y = old.rotation.y
	old.queue_free()
	(n["node"] as Node3D).add_child(v)
	n["visual"] = v
	n["id"] = id
	n["placeholder"] = placeholder
	_fit_pet(n, v)
	n.erase("top")


func _model_ready(id: int) -> void :
	var path: = preload("res://asset_path.gd").of("res://assets/npc/npc_%d.json" % id)
	var f: = FileAccess.open(path, FileAccess.READ)
	if f != null and f.get_length() < 2000:
		var marker = JSON.parse_string(f.get_as_text())
		if typeof(marker) == TYPE_DICTIONARY and marker.get("invisible", false):
			invisible[id] = true
			for key in npcs.keys():
				if int(npcs[key]["id"]) != id:
					continue
				var n: Dictionary = npcs[key]
				if attackable.get(key, false) or clickable(id) or int(n.get("hp", 0)) < int(n.get("maxhp", 0)):
					var ghost: = _ghost(id)
					ghost.rotation.y = (n["visual"] as Node3D).rotation.y
					(n["visual"] as Node3D).queue_free()
					(n["node"] as Node3D).add_child(ghost)
					n["visual"] = ghost
					n["placeholder"] = false
				else:
					_remove(npcs, key)
			return
	for key in npcs:
		var n: Dictionary = npcs[key]
		if int(n["id"]) == id and n["placeholder"]:
			var v: = _make_visual(id)
			if v == null:
				continue
			var holder: Node3D = n["node"]
			var old: Node3D = n["visual"]
			v.rotation.y = old.rotation.y
			old.queue_free()
			holder.add_child(v)
			n["visual"] = v
			n["placeholder"] = false
			_fit_pet(n, v)
			_wear_npc(key)


var slow: = Callable()
var profile_crowd_parts: = false
var diagnostic_skip_events: = PackedStringArray()
var diagnostic_freeze_movement: = false
var skip_unchanged_transforms: = true





const WEB_NEAR: = 20.0
const WEB_FAR_EVERY: = 3
var _web_frame: = 0



func _web_step(n: Dictionary, key: int, delta: float, me: Vector3) -> float:
	var due: = float(n.get("web_dt", 0.0)) + delta

	if due < 0.25 and (_web_frame + key) % WEB_FAR_EVERY != 0\
	and (n["node"] as Node3D).position.distance_squared_to(me) > WEB_NEAR * WEB_NEAR:
		n["web_dt"] = due
		return -1.0
	n["web_dt"] = 0.0
	return due


func _process(delta: float) -> void :
	var began: = Time.get_ticks_usec()
	_process_frame(delta)
	preload("res://chunk_audit.gd").add("npcs", began)
	if slow.is_valid():
		slow.call("npcs frame", float(Time.get_ticks_usec() - began) / 1000.0)


func _process_frame(delta: float) -> void :
	var parts_started: = Time.get_ticks_usec() if profile_crowd_parts else 0
	_pump_exports(delta)
	_keep_tints(delta)
	_poll_wear()
	var spawned: = 0
	var spawn_t0: = Time.get_ticks_usec()
	var waiting: = 0
	while pending.size() > waiting and spawned < MAX_SPAWNS_PER_FRAME\
	and (spawned == 0 or Time.get_ticks_usec() - spawn_t0 < SPAWN_BUDGET_USEC):
		var p: Array = pending.pop_front()
		if not _type_ready(int(p[1])):
			pending.append(p)
			waiting += 1
			continue
		queued.erase(p[0])
		if _is_marker(int(p[1])) and not attackable.get(p[0], false) and not clickable(int(p[1])) and not int(p[5]) < int(p[6]):
			continue
		if not npcs.has(p[0]):
			_create(npcs, p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7])
			if npcs.has(p[0]):
				npcs[p[0]]["idle_override"] = str(p[8]) if p.size() > 8 else ""
		spawned += 1
	if profile_crowd_parts and slow.is_valid(): slow.call("npc prelude", (Time.get_ticks_usec() - parts_started) / 1000.0)
	parts_started = Time.get_ticks_usec() if profile_crowd_parts else 0
	var web_me: = player.global_position if OS.has_feature("web") and player != null else Vector3.INF
	_web_frame += 1
	for key in npcs:
		var step: = delta if web_me == Vector3.INF else _web_step(npcs[key], int(key), delta, web_me)
		if step < 0.0:
			continue
		_animate(npcs[key], step)
		_lift_overhead(npcs[key])
		if int(key) >= 8500000 and int(key) < 9000000:
			(npcs[key]["node"] as Node3D).visible = bool(npcs[key].get("floor_shown", true)) and _store_pet_shown(key) and not hidden(npcs[key])
	for slot in others:
		_animate(others[slot], delta)
		_lift_overhead(others[slot])
	if profile_crowd_parts and slow.is_valid(): slow.call("actor interpolation and overlays", (Time.get_ticks_usec() - parts_started) / 1000.0)
	parts_started = Time.get_ticks_usec() if profile_crowd_parts else 0
	_update_tags()
	if profile_crowd_parts and slow.is_valid(): slow.call("name tags", (Time.get_ticks_usec() - parts_started) / 1000.0)
	if not _me.is_empty():
		_tick_bar(_me, delta)





var _prebuilds: = {}
var _own_export: = {}


func _prebuild(id: int) -> void :
	if id < 0 or id >= PVP_TYPE_BASE or _prebuilds.has(id) or OS.has_feature("nothreads"):
		return
	if not _own_export.has(id):
		_own_export[id] = FileAccess.file_exists("res://assets/npc/npc_%d.json" % id)
	if _own_export[id]:
		return
	if npc_pack == null:
		npc_pack = preload("res://npc_pack.gd").shared()
	if npc_pack.is_built(id):
		return
	_prebuilds[id] = WorkerThreadPool.add_task(npc_pack.build.bind(id), false, "npc type %d" % id)



func _type_ready(id: int) -> bool:
	if not _prebuilds.has(id):
		return true
	var task: int = _prebuilds[id]
	if not WorkerThreadPool.is_task_completed(task):
		return false
	WorkerThreadPool.wait_for_task_completion(task)
	_prebuilds.erase(id)
	return true


func _exit_tree() -> void :
	for id in _prebuilds:
		WorkerThreadPool.wait_for_task_completion(_prebuilds[id])
	_prebuilds.clear()
	if FX.ground_h.is_valid() and FX.ground_h.get_object() == self:
		FX.ground_h = Callable()


var _me: = {}



func own_stamina_on() -> bool:
	return _me.has("stam_mat") and _me["bar"] != null and (_me["bar"] as Node3D).visible




func own_bar(on: bool, hp: int, maxhp: int, prayer: = 1.0) -> void :
	if player == null:
		return
	if _me.is_empty():
		if not on:
			return
		_me = {"node": player, "id": -1, "hp": hp, "maxhp": maxhp, "bar": null, "always": true, "own": true}
	_me["hp"] = hp
	_me["maxhp"] = maxhp if on else 0
	_me["pray"] = prayer
	_update_bar(_me)





func _lift_overhead(n: Dictionary, now: = false) -> void :
	var visual: Node3D = n.get("visual")
	var node: Node3D = n.get("node")
	if visual == null or node == null or not is_instance_valid(visual) or not is_instance_valid(node):
		return
	var lift: = visual.position.y
	if lift == 0.0 and not bool(n.get("lifted", false)) and not now:
		return
	n["lifted"] = lift != 0.0
	for c in node.get_children():
		if c == visual or c == n.get("glider") or c == n.get("slip") or not (c is Node3D) or c is CPUParticles3D or c is GPUParticles3D:
			continue
		var c3: = c as Node3D
		var applied: float = c3.get_meta("lift", 0.0)
		var base: float = c3.position.y - applied if is_equal_approx(c3.position.y, c3.get_meta("lift_y", INF)) else c3.position.y
		c3.position.y = base + lift
		c3.set_meta("lift", lift)
		c3.set_meta("lift_y", c3.position.y)




func _splat_anchor(n: Dictionary) -> Node3D:
	var node: Node3D = n["node"]
	var a: Node3D = node.get_node_or_null("splat_at")
	if a == null:
		a = Node3D.new()
		a.name = "splat_at"
		node.add_child(a)
		_lift_overhead(n, true)
	return a


func _animate(n: Dictionary, delta: float) -> void :
	var node: Node3D = n["node"]
	var visual: Node3D = n["visual"]
	if visual is OsrsCharacter:
		visual.cull_unseen = true
	_tick_bar(n, delta)
	if profile_crowd_parts and diagnostic_freeze_movement: return
	var blend: = 1.0 - exp( - SMOOTH_RATE * delta)
	if n.has("kb_end"):

		var kb_now: = Time.get_ticks_msec() / 1000.0
		if kb_now < float(n["kb_hold"]):
			blend = 0.0
		elif kb_now < float(n["kb_end"]):
			blend = 1.0 - exp( - float(n["kb_rate"]) * delta)
		else:
			n.erase("kb_end")
	var before: = node.position
	var next_position: = before.lerp(n["to"], blend)
	var crawl = n.get("crawl_motion")
	if crawl != null:
		crawl.advance(delta, float(n["yaw"]))
		var crawl_point: Vector2 = crawl.point()
		next_position.x = crawl_point.x
		next_position.z = - crawl_point.y
	if not skip_unchanged_transforms or next_position != before:
		node.position = next_position
	if visual is OsrsCharacter:
		var above: = player != null and int(n.get("lv", -1)) > int(player.level)
		var floor_y: = _ground(node.position.x, - node.position.z, int(n.get("lv", -1))).y if above and not n.has("sky") and not bool(n.get("swimming", false)) else -1000000000.0
		visual.set_floor_occlusion(floor_y)
	var deck_moved: = Vector3.ZERO
	var on_deck: = false
	if n.has("deck_place"):
		var place: Array = n["deck_place"]
		var boat: = _deck_boat(str(place[0]))
		if boat != null:
			on_deck = true
			var at: Vector3 = place[1]
			var local: = Vector2(at.x, - at.y)
			var prev: Vector2 = n.get("deck_smooth", local)
			var smooth: = prev.lerp(local, blend)
			n["deck_smooth"] = smooth
			var turn: = Basis(Vector3.UP, boat.rotation.y)
			var on_boat: = boat.position + turn * Vector3(smooth.x, 0.0, smooth.y)
			node.position = Vector3(on_boat.x, node.position.y, on_boat.z)
			deck_moved = turn * Vector3(smooth.x - prev.x, 0.0, smooth.y - prev.y)
	if player != null and int(n.get("lv", -1)) == 0 and str(n.get("gather", "")) == "a762":
		node.position.y = player.balance_surface_height(node.position.x, - node.position.z, node.position.y)
	if str(n.get("gather", "")) == Zipline.SLIDE and Zipline.over(node.position.x, - node.position.z):
		node.position.y = Zipline.feet_at(node.position.x, - node.position.z)
	var rotation_before: = visual.rotation
	var rotation_after: = rotation_before
	rotation_after.y = lerp_angle(rotation_before.y, n["yaw"], 1.0 - exp(-14.0 * delta))
	if crawl != null: rotation_after.y = crawl.yaw()
	if not skip_unchanged_transforms or rotation_after != rotation_before:
		visual.rotation = rotation_after
	var vel: = (node.position - before).length() / maxf(delta, 0.0001)
	if on_deck:

		vel = float((n["deck_place"][1] as Vector3).z)
		if vel <= 0.35:
			deck_moved = Vector3.ZERO
	elif n.has("sailing_walk"):
		vel = WALK_ANIM_TILES_PER_SECOND if bool(n["sailing_walk"]) else 0.0


	var pace: float = float(n.get("pace", 0.0))
	pace += (minf(vel, 12.0) - pace) * (1.0 - exp(-8.0 * delta))
	n["pace"] = pace
	if vel > 0.35:
		n["moved_ms"] = Time.get_ticks_msec()
	var stepping: bool = Time.get_ticks_msec() - int(n.get("moved_ms", -100000)) < 150
	if crawl != null: stepping = bool(crawl.walking)
	if vel > 0.35 and bool(n.get("emoting", false)):
		n.erase("emoting")
		if visual.has_method("release"):
			visual.release()

	var sky = n.get("sky")
	if sky != null:

		var hy: float = float(sky[3]) - node.position.y if sky.size() > 8 and int(sky[8]) == 1 else float(sky[3])
		var h: float = lerpf(float(n.get("sky_h", visual.position.y)), hy, 1.0 - exp(-10.0 * delta))
		n["sky_h"] = h

		var spread: float = float(sky[9]) if sky.size() > 12 else 0.0
		var glider = n.get("glider")
		if spread > 0.0:
			var wings: = Skydive.wings_of(visual)
			if glider == null and wings == null and make_glider.is_valid():
				glider = make_glider.call()
				node.add_child(glider)
				n["glider"] = glider
			if glider != null:
				glider.visible = wings == null
			n["soared"] = wings != null
			var k: = 1.0 - exp(-8.0 * delta)
			n["g_roll"] = lerpf(float(n.get("g_roll", 0.0)), float(sky[10]), k)
			n["g_fpa"] = lerpf(float(n.get("g_fpa", 0.0)), float(sky[11]), k)
			if wings != null:
				Skydive.soar(visual, wings, float(n["yaw"]), float(n["g_fpa"]), float(n["g_roll"]), 1.0, Vector3(0.0, h, 0.0))
			else:
				Skydive.hang(visual, glider, float(n["yaw"]), float(n["g_fpa"]), float(n["g_roll"]), spread, Vector3(0.0, h, 0.0))
			if not n.has("slip"):
				n["slip"] = Skydive.Slipstream.new()
				node.add_child(n["slip"])
			n["slip"].step(Skydive.tips_of(wings if wings != null else glider), Skydive.slip_strength(spread, float(sky[12]), float(n["g_roll"])), delta)
			var fly_clip: String = Skydive.SOAR_CLIP if wings != null else Skydive.HANG_CLIP
			if visual.has_method("play") and visual.has_anim(fly_clip):
				visual.play(fly_clip, 1.0)
			if not n.has("sky_trail"):
				n["sky_trail"] = Skydive.trail(visual)
			(n["sky_trail"] as CPUParticles3D).emitting = true
			return
		if n.has("slip"):
			n["slip"].step([], 0.0, delta)
		if (glider != null and glider.visible) or bool(n.get("soared", false)):
			if glider != null:
				glider.visible = false
			n["soared"] = false
			visual.rotation = Vector3(0.0, visual.rotation.y, 0.0)
			visual.position = Vector3.ZERO
			n["g_roll"] = 0.0
			n["g_fpa"] = 0.0
		visual.position.y = h
		var clip: = Skydive.pose_clip(float(sky[4]), float(sky[5]))
		if visual.has_method("play") and visual.has_anim(clip):
			visual.play(clip, 1.0)
		if not n.has("sky_trail"):
			n["sky_trail"] = Skydive.trail(visual)
		(n["sky_trail"] as CPUParticles3D).emitting = true
		return
	if n.has("sky_trail"):
		(n["sky_trail"] as CPUParticles3D).emitting = false
		if visual.position.y > 0.5:
			visual.position.y = 0.0
	if n.has("sky_h"):
		n.erase("sky_h")
		if n.get("glider") != null:
			(n["glider"] as Node3D).visible = false
		if n.has("slip"):
			n["slip"].step([], 0.0, Skydive.SLIP_LIFE + 1.0)
		visual.rotation = Vector3(0.0, visual.rotation.y, 0.0)
		visual.position = Vector3(0.0, visual.position.y, 0.0)

	if n.has("dive_y"):
		n["dive_v"] = float(n["dive_v"]) - GRAVITY * delta
		n["dive_y"] = float(n["dive_y"]) + float(n["dive_v"]) * delta
		if float(n["dive_y"]) > float(n["to"].y):
			visual.position.y = float(n["dive_y"]) - node.position.y
			if visual.has_method("play") and visual.has_anim("a766"):
				visual.play("a766", 1.0)
			return
		n.erase("dive_y")
		visual.position.y = 0.0
		node.position.y = n["to"].y
		_splash(n)

	var jh: float = float(n.get("jh", 0.0))
	var stands: = jh > 0.0 and bool(n.get("on_top", false))
	if jh > 0.0 and not stands:
		if not bool(n.get("jump_up", false)):
			n["jump_up"] = true
			_jump_clip(n, visual, vel > 0.35)
		visual.position.y = lerpf(visual.position.y, jh, 1.0 - exp(-30.0 * delta))
		return
	n["jump_up"] = false
	if stands:
		visual.position.y = lerpf(visual.position.y, jh, 1.0 - exp(-30.0 * delta))

	var air_left: float = float(n.get("air_until", 0.0)) - Time.get_ticks_msec() / 1000.0
	if air_left > 0.0:
		var span: float = maxf(float(n.get("air_len", 0.67)), 0.1)
		var u: float = clampf(1.0 - air_left / span, 0.0, 1.0)
		visual.position.y = 4.0 * (JUMP_V * JUMP_V / (2.0 * GRAVITY)) * u * (1.0 - u)
		return
	elif not stands:
		var seat_y: float = float(n.get("seat_lift", 0.0)) if str(n.get("emote_loop", "")) != "" else 0.0
		if visual.position.y != seat_y:
			visual.position.y = seat_y
	if bool(n.get("pet", false)) and visual.has_method("has_anim") and not visual.has_anim("walk"):
		_scuttle(n, visual, vel > 0.35, delta)
	if visual.has_method("play"):
		if bool(n.get("swimming", false)):
			var swim_clip: = "a772" if visual.has_anim("a772") else "a773"
			visual.play(swim_clip if visual.has_anim(swim_clip) else ("walk" if stepping else "ready"), 1.0)
			return

		var walk: String = n.get("walk", "walk")
		var stand: String = n.get("stand", "ready")
		var idle_override: String = n.get("idle_override", "")
		if idle_override != "" and visual.has_anim(idle_override):
			stand = idle_override
		if int(n["id"]) == 16660 and visual.has_anim("npc_archive_guardian_ground_idle01"):
			stand = "npc_archive_guardian_ground_idle01"
		var run: String = n.get("run", "")
		var guard_left: float = float(n.get("guard_until", 0.0)) - Time.get_ticks_msec() / 1000.0
		var carried_clip: String = str(n.get("gather", "")) if bool(n.get("carried", false)) else ""
		if carried_clip != "" and visual.has_anim(carried_clip):
			visual.play(carried_clip, 1.0)
		elif guard_left > 0.0 and not stepping:
			visual.play("u_idle_shield_loop" if visual.has_anim("u_idle_shield_loop") else stand, 1.0)
		elif stepping:
			if crawl != null:
				visual.play(walk, 1.0)
				return
			var running: bool = bool(n.get("running", false))
			if pace > (RUN_PACE - 0.3 if running else RUN_PACE + 0.1):
				n["ran_ms"] = Time.get_ticks_msec()
			running = Time.get_ticks_msec() - int(n.get("ran_ms", -100000)) < 200
			n["running"] = running
			var gait: = walk if n.has("sailing_walk") and not on_deck else _gait(n, visual, deck_moved if on_deck else node.position - before, walk)
			if running and run != "" and gait == walk:
				visual.play(run, clampf(pace / RUN_ANIM_TILES_PER_SECOND, 0.8, 1.7))
			elif running and gait != walk:
				visual.play(gait, clampf(pace / WALK_ANIM_TILES_PER_SECOND, 0.8, 0.85 if gait == "left" or gait == "right" else 1.8))
			else:
				visual.play(gait, clampf(pace / WALK_ANIM_TILES_PER_SECOND, 0.7, 1.4))
		else:
			n["running"] = false
			var gather: String = n.get("gather", "")
			var held: = gather
			if held == "" and n.has("hand_anim"):
				if Time.get_ticks_msec() < int(n["hand_until"]):
					held = str(n["hand_anim"])
				else:
					n.erase("hand_anim")
			_show_gather_tool(n, visual, held)
			var emote_loop: = str(n.get("emote_loop", ""))
			if emote_loop != "" and visual.has_anim(emote_loop):
				visual.play_loop(emote_loop, int(n.get("emote_step", 0)))
			else:
				visual.play(gather if gather != "" and visual.has_anim(gather) else stand, 1.0)



func _jump_clip(n: Dictionary, visual: Node3D, moving: bool) -> void :
	var clip: = "u_ninjajump_start" if _has_anim(n, "u_ninjajump_start") else ("a807" if moving else "a741")
	if moving and player != null and _has_anim(n, player.VAULT_CLIP):
		var at: Vector3 = (n["node"] as Node3D).position
		if player.vault_ahead(Vector2(at.x, - at.z), Vector2(sin(visual.rotation.y), - cos(visual.rotation.y))):
			clip = player.VAULT_CLIP
	if visual.has_method("play_once") and _has_anim(n, clip):
		visual.play_once(clip, maxf(visual.anim_length(clip) / (2.0 * JUMP_V / GRAVITY * 0.95), 0.4))



func _show_gather_tool(n: Dictionary, visual: Node3D, gather: String) -> void :
	var want: Vector2i = GatherTools.hands_for(gather)
	if want == n.get("gather_tool", Vector2i.ZERO) or not visual.has_method("add_attachment"):
		return
	n["gather_tool"] = want
	if want != Vector2i.ZERO:
		if want.x > 0:
			_attach(visual, GatherTools.WEAPON_SLOT, want.x)
		if want.y > 0:
			_attach(visual, GatherTools.OFF_HAND_SLOT, want.y)
		return
	for slot in others:
		if others[slot] == n and player_info.has(slot):
			_dress(n, player_info[slot])




func _gait(n: Dictionary, visual: Node3D, moved: Vector3, walk: String) -> String:
	moved.y = 0.0
	if moved.length() < 0.0001 or not visual.has_method("has_anim"):
		return walk
	var fwd: = Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y))
	var ang: = fwd.signed_angle_to(moved, Vector3.UP)
	var was: = str(n.get("gait", "walk"))
	var slack: = 0.15
	var back_at: = 2.1 - (slack if was == "back" else 0.0)
	var side_at: = 0.9 - (slack if was == "left" or was == "right" else 0.0)
	var g: = "walk"
	if absf(ang) > back_at:
		g = "back"
	elif absf(ang) > side_at:
		g = "left" if ang > 0.0 else "right"
	n["gait"] = g
	if g == "walk" or not visual.has_anim(g):
		return walk
	return g




func _apply_events(events: Array, announced: Dictionary = {}) -> void :
	for e in events:
		if profile_crowd_parts and str(e[0]) in diagnostic_skip_events: continue
		var event_started: = Time.get_ticks_usec() if profile_crowd_parts or preload("res://chunk_audit.gd").on else 0
		if nex_fx != null and nex_fx.takes(e): continue
		match e[0]:
			"h":
				_on_hit(e)
			"skyland":

				var land_at: Vector3 = _ground(float(e[2]), float(e[3]))
				FX.shockwave(world_effects, land_at, 3.5)
				if sfx != null:
					sfx.play_at("c_sky_landing", land_at, -5.5)
			"ch":
				if tree_chop != null:
					tree_chop.on_chop(e)
			"pkget", "rage":
				if ffa_pickups != null:
					ffa_pickups.on_event(e)
			"hl":

				if npcs.has(int(e[3])) and int(npcs[int(e[3])]["id"]) in [3123, 3128]:
					_npc_anim(int(e[3]), "heal")
					if npcs.has(int(e[2])):
						FX.gfx_on(npcs[int(e[2])]["visual"], 444)
			"wu":
				if player != null and targeting_me.has(int(e[2])):
					player.lock_activity(int(e[2]))
				if npcs.has(int(e[2])):
					var style: = int(e[4]) if e.size() > 4 else 0

					_windup(npcs[int(e[2])], float(e[3]) / 1000.0, style, str(e[5]) if e.size() > 5 else "", float(e[6]) / 1000.0 if e.size() > 6 else 0.0, str(e[7]) if e.size() > 7 else "")
			"tint":

				_on_tint(e)
			"chick":
				EvilChickenFx.handle(self, e)
			"na":

				_npc_anim(int(e[1]), str(e[2]), announced.has(int(e[1])))
			"st":
				if npcs.has(int(e[2])) and not _has_anim(npcs[int(e[2])], "atk") and not npcs[int(e[2])].has("atk"):
					_lunge(npcs[int(e[2])])
			"d":
				if e[1] == "n" and npcs.has(int(e[2])):
					_kill(int(e[2]))
			"lie":


				if npcs.has(int(e[1])):
					npcs[int(e[1])]["lying"] = true
					var lie_visual: Node3D = npcs[int(e[1])]["visual"]
					if lie_visual.has_method("has_anim") and lie_visual.has_anim("pit_death"):
						lie_visual.play_once("pit_death", 1.0)
						var lie_tween: = lie_visual.create_tween()
						lie_tween.tween_interval(maxf(lie_visual.anim_length("pit_death"), 0.1))
						lie_tween.tween_callback( func():
							if is_instance_valid(lie_visual) and lie_visual.has_anim("pit_dead"):
								lie_visual.play_hold("pit_dead", 1.0))
			"bdash":


				if npcs.has(int(e[1])):
					npcs[int(e[1])]["guard_until"] = 0.0
					_play_dash(npcs[int(e[1])]["visual"], float(e[2]) / 1000.0, e.size() > 3 and int(e[3]) == 1, e.size() > 4 and int(e[4]) == 1)
					if sfx != null:
						sfx.play_at("c_dash", (npcs[int(e[1])]["node"] as Node3D).global_position, -2.0)
			"bjump":

				if npcs.has(int(e[1])):
					var jn: Dictionary = npcs[int(e[1])]
					var air: = float(e[2]) / 1000.0
					jn["air_until"] = Time.get_ticks_msec() / 1000.0 + air
					jn["air_len"] = air
					jn["guard_until"] = 0.0
					var jv: Node3D = jn["visual"]
					var jclip: = "u_ninjajump_start" if _has_anim(jn, "u_ninjajump_start") else ("a807" if _has_anim(jn, "a807") else "")
					if jclip != "":
						jv.play_once(jclip, maxf(jv.anim_length(jclip) / (air * 0.95), 0.4))
			"bslam":

				if npcs.has(int(e[1])):
					var sn2: Dictionary = npcs[int(e[1])]
					sn2["air_until"] = 0.0
					var sv: Node3D = sn2["visual"]
					sv.position.y = 0.0
					var slam: = "u_ninjajump_land" if _has_anim(sn2, "u_ninjajump_land") else ("a406" if _has_anim(sn2, "a406") else "")
					if slam != "":
						sv.play_once(slam, maxf(sv.anim_length(slam) / 0.5, 0.8))
					FX.shockwave(world_effects, (sn2["node"] as Node3D).global_position, 2.5)
					if sfx != null:
						sfx.play_at("c_guardbreak", (sn2["node"] as Node3D).global_position, -4.0)
			"bblk":

				if npcs.has(int(e[1])):
					npcs[int(e[1])]["guard_until"] = Time.get_ticks_msec() / 1000.0 + float(e[2]) / 1000.0
			"dgn":

				if npcs.has(int(e[1])):
					FX.damage_number(world_effects, (npcs[int(e[1])]["node"] as Node3D).global_position + Vector3(0, 2.75, 0), "DODGE", Color(0.75, 0.85, 1.0))
			"bbk":

				if npcs.has(int(e[1])):
					var broke: = int(e[2]) == 1
					if broke:
						npcs[int(e[1])]["guard_until"] = 0.0
						if _has_anim(npcs[int(e[1])], "u_idle_shield_break"):
							(npcs[int(e[1])]["visual"] as Node3D).play_once("u_idle_shield_break", 1.4)
					if impact != null and not broke:
						impact.blocked(_model_of("p", int(e[3])) if e.size() > 3 else null, npcs[int(e[1])]["visual"], false)
					if sfx != null:
						sfx.play_at("c_guardbreak" if broke else "c_block", (npcs[int(e[1])]["node"] as Node3D).global_position, 0.0)
					FX.damage_number(world_effects, (npcs[int(e[1])]["node"] as Node3D).global_position + Vector3(0, 2.75, 0), 
						"GUARD BREAK" if broke else "BLOCK", Color(1.0, 0.5, 0.2) if broke else Color(0.8, 0.8, 0.85))
			"bsp":

				if npcs.has(int(e[1])):
					var sn: Node3D = npcs[int(e[1])]["node"]
					if int(e[2]) >= 0:
						FX.gfx_burst(world_effects, int(e[2]), sn.global_position)
					FX.damage_number(world_effects, sn.global_position + Vector3(0, 2.75, 0), "SPECIAL", Color(1.0, 0.3, 0.3))
					if sfx != null and pvp_info.has(int(e[1])):
						for wid in pvp_info[int(e[1])].get("worn", []):
							if sfx.SPECIAL_SOUNDS.has(int(wid)):
								sfx.special(int(wid), sn.global_position)
			"stk":

				if int(e[2]) == my_slot and player != null:
					FX.damage_number(world_effects, player.global_position + Vector3(0, 2.3, 0), "STACKED %d" % int(e[3]), Color(1.0, 0.45, 0.25))
					if sfx != null:
						sfx.play_ui("c_stack", -2.0, 0.8)
			"pr":

				var pk: = int(e[2])
				if pvp_info.has(pk):
					pvp_info[pk]["pray"] = int(e[3])
				if npcs.has(pk):
					FX.overhead(npcs[pk]["node"], int(e[3]) - 1, _npc_bar_y(npcs[pk]) + FX.HEAD_PRAYER - FX.HEAD_BAR, FX.OVERHEAD_TOP)
					if sfx != null:
						var pname: String = ["", "Protect from Melee", "Protect from Missiles", "Protect from Magic"][clampi(int(e[3]), 0, 3)]
						sfx.prayer(pname, int(e[3]) > 0, (npcs[pk]["node"] as Node3D).global_position)
			"eat":

				var ek: = int(e[2])
				if npcs.has(ek):
					var en2: Dictionary = npcs[ek]
					var ev: Node3D = en2["visual"]
					if _has_anim(en2, "a829") and not ev.is_busy():
						ev.play_once("a829", 1.4)
					if sfx != null:
						sfx.play_at(sfx.EAT, (en2["node"] as Node3D).global_position, -1.0)
					FX.damage_number(world_effects, (en2["node"] as Node3D).global_position + Vector3(0, 2.75, 0), "+%d  (%d left)" % [int(e[3]), int(e[4])], Color(0.4, 1.0, 0.45))
			"heal":
				_on_heal(e)
			"meter":

				if e.size() >= 4 and npcs.has(int(e[1])):
					var meter_actor: Dictionary = npcs[int(e[1])]
					if int(e[2]) < 0:
						meter_actor.erase("meter")
					else:
						meter_actor["meter"] = Vector2i(clampi(int(e[2]), 0, maxi(1, int(e[3]))), maxi(1, int(e[3])))
						if e.size() >= 5:
							meter_actor["bar_top"] = float(e[4])
					_update_bar(meter_actor)
			"headbar":
				_native_headbar(e)
			"ctele":


				var tslot: = int(e[2])
				if tslot != my_slot and others.has(tslot) and not CosView.shows("tele"):
					_cos_tele_until[tslot] = Time.get_ticks_msec() + int(e[3]) + 400
					if str(e[4]) != "":
						_player_anim(tslot, str(e[4]), 1.0)
					if int(e[5]) >= 0:
						FX.gfx_on(others[tslot]["visual"], int(e[5]), 0.0, 4.0)
			"an":
				if not _cos_tele_hides(int(e[2])):
					_player_anim(int(e[2]), str(e[3]), 1.0, str(e[5]) if e.size() > 5 else "")
			"em":


				var eslot: = int(e[2])
				var anim: = "a%d" % int(e[3])
				var loops: bool = e.size() > 6 and int(e[6]) == 1
				var host: Node3D = null
				if eslot == my_slot and player != null:
					player.play_emote(anim, loops, int(e[7]) if e.size() > 7 else 0, float(e[8]) if e.size() > 8 else 0.0, float(e[9]) if e.size() > 9 else NAN, Vector2(float(e[10]), float(e[11])) if e.size() > 11 else Vector2.INF)
					host = player.character
				elif others.has(eslot):
					host = others[eslot]["visual"]
					others[eslot]["emoting"] = true
				if host != null:
					_emote_token[eslot] = int(_emote_token.get(eslot, 0)) + 1
					_emote_repeat(eslot, host, anim, int(e[5]), loops, int(_emote_token[eslot]))
			"say":


				if str(e[1]) == "n":
					_npc_say(int(e[2]), str(e[3]))
				else:
					say(int(e[2]), str(e[3]))
			"orbq":
				FX.orb_queue(_effect_host(str(e[1]), int(e[2])), str(e[3]), e[4], float(e[5]) / 1000.0)
			"orbqh":
				FX.orb_queue_hit(_effect_host(str(e[1]), int(e[2])), str(e[3]), int(e[4]), int(e[5]), int(e[6]))
			"sgfx":


				var gslot: = int(e[2])
				var ghost: Node3D = null
				if str(e[1]) == "n":
					if npcs.has(gslot):
						ghost = npcs[gslot]["visual"]
				else:

					ghost = player.character if gslot == my_slot and player != null else (others[gslot]["visual"] if others.has(gslot) and not _cos_tele_hides(gslot) else null)
				if ghost != null:
					if e.size() > 5 and int(e[5]) == 1:
						FX.gfx_loop(ghost, int(e[3]), float(e[4]) / 1000.0)
					elif e.size() > 7:
						FX.gfx_on(ghost, int(e[3]), float(e[4]) / 1000.0, 4.0, float(e[6]) / 1000.0, float(e[7]) / 1000.0)
					else:
						FX.gfx_on(ghost, int(e[3]), float(e[4]) / 1000.0 if e.size() > 4 else 0.0, 14.0 if str(e[1]) == "n" else 4.0)
			"sw":
				if int(e[2]) == my_slot and player != null:
					player.lock_activity(player.lock_key)
				if int(e[2]) != my_slot and e.size() > 5:
					_swing_other(int(e[2]), float(e[3]), str(e[4]), float(e[5]) / 1000.0, str(e[8]) if e.size() > 8 else "", str(e[9]) if e.size() > 9 else "", 
						(float(e[10]) + float(e[11]) * 0.5) / 1000.0 if e.size() > 11 else -1.0, float(e[10]) / 1000.0 if e.size() > 10 else -1.0)

					if e.size() > 11 and str(e[9]) != "" and player != null and others.has(int(e[2])):
						var hop: float = clampf(player.tu("hop", 0.0, str(e[9])), 0.0, 3.0)
						if hop > 0.0:
							var hv: Node3D = others[int(e[2])]["visual"]
							var h0: float = float(e[5]) / 1000.0 * 0.05
							var h1: float = (float(e[10]) + float(e[11]) * 0.4) / 1000.0
							var ht: = hv.create_tween()
							ht.tween_interval(h0)
							ht.tween_property(hv, "position:y", hop, (h1 - h0) * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
							ht.tween_property(hv, "position:y", 0.0, (h1 - h0) * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				elif int(e[2]) == my_slot and e.size() > 12 and int(e[12]) == 1 and player != null and player.character != null:

					var vis: Node3D = player.character
					player.facing = PI - float(e[3]) - (player.deck_boat.rotation.y if player.deck_boat != null and is_instance_valid(player.deck_boat) else 0.0)
					player.face_hold = maxf(player.face_hold, float(e[5]) / 1000.0)
					vis.play_once(str(e[4]), vis.anim_length(str(e[4])) / maxf(float(e[5]) / 1000.0, 0.01))
					if sfx != null:
						if str(e[8]) != "":
							sfx.play_at(sfx.ref_of(str(e[8])), vis.global_position, -2.0)
						else:
							var seq_info: Array = vis.anim_seq_info(str(e[4]))
							var played: = false
							if seq_info.size() > 1:
								played = sfx.play_seq(int(seq_info[0]), vis.global_position, seq_info[1], vis.speed, 
									float(seq_info[2]) if seq_info.size() > 3 else 0.0, float(seq_info[3]) if seq_info.size() > 3 else 0.0)
							if not played:
								sfx.player_swing(player.weapon_id, 0, false)
				elif int(e[2]) == my_slot and e.size() > 9 and player != null and player.has_method("on_server_swing"):
					player.on_server_swing(str(e[9]), str(e[4]), float(e[5]) / 1000.0, int(e[13]) if e.size() > 13 else -1, int(e[14]) if e.size() > 14 else -1)
			"srec":
				if e.size() > 3 and str(e[1]) == "p" and int(e[2]) == my_slot and player != null:
					player.on_swing_recovered(int(e[3]))
			"kb":

				if npcs.has(int(e[2])) and impact != null and impact.is_on():
					impact.knocked(npcs[int(e[2])], int(e[3]) == 1)
			"wf":

				if int(e[2]) == my_slot and player != null and player.has_method("on_whiff"):
					player.on_whiff(float(e[3]) / 1000.0)
				if impact != null:
					impact.stumble(_model_of("p", int(e[2])), float(e[3]) / 1000.0)
			"aoe":

				var aoe_kind: = int(e[5]) if e.size() > 5 else 0
				FX.ground_circle(world_effects, _ground(float(e[1]), float(e[2])), float(e[3]), float(e[4]) / 1000.0, aoe_kind == 1, aoe_kind == 2)
			"tell":

				if npcs.has(int(e[1])):
					var tn: Dictionary = npcs[int(e[1])]
					if tn["tele"] != null and is_instance_valid(tn["tele"]):
						(tn["tele"] as Node).queue_free()
					if e.size() > 6 and int(e[6]) == 1:
						if sfx != null:
							sfx.play_at("c_charge", (tn["node"] as Node3D).global_position, 0.0)
						FX.lane_telegraph(tn, float(e[2]), float(e[3]), float(e[4]) / 1000.0, float(e[5]))
					else:
						FX.cone_telegraph(tn, float(e[2]), float(e[3]), float(e[4]) / 1000.0, float(e[5]))
			"ex":

				if npcs.has(int(e[1])):
					var en: Dictionary = npcs[int(e[1])]
					FX.exposed(en["node"], float(e[2]) / 1000.0)
					if sfx != null:
						sfx.play_at("c_exposed", (en["node"] as Node3D).global_position, 0.0)
			"dg":

				if int(e[2]) == my_slot:
					me_dodged.emit(int(e[3]) == 1)
					if player != null and e.size() > 4 and npcs.has(int(e[4])):
						player.lock_note(int(e[4]), false)
						player.retaliation.note("n", int(e[4]))
				elif others.has(int(e[2])):
					FX.damage_number(world_effects, _slot_node(int(e[2])).global_position + Vector3(0, 2.1, 0), "DODGE", Color(0.75, 0.85, 1.0))
			"bk":

				if impact != null:
					impact.blocked(_model_of("n", int(e[4])), _model_of("p", int(e[2])), int(e[3]) == 1)
				if int(e[2]) == my_slot:
					me_blocked.emit(int(e[3]) == 1, float(e[5]))
					if player != null:
						player.lock_activity(int(e[4]))
						player.retaliation.note("n", int(e[4]))
				elif others.has(int(e[2])):
					var bn: = _slot_node(int(e[2]))
					FX.damage_number(world_effects, bn.global_position + Vector3(0, 2.1, 0), "PARRY" if int(e[3]) == 1 else "BLOCK", Color(0.8, 0.8, 0.85))
					if sfx != null:
						sfx.play_at("c_block", bn.global_position, 0.0)
			"bb":
				if int(e[2]) == my_slot:
					me_guard_broken.emit()
			"jst":

				if npcs.has(int(e[1])):
					var jn: Dictionary = npcs[int(e[1])]
					var jv: Node3D = jn["visual"]
					var crouch: = float(e[2]) / 1000.0
					var air: = float(e[3]) / 1000.0
					if sfx != null:
						sfx.play_at("c_charge", (jn["node"] as Node3D).global_position, 0.0)
					var jt: = jv.create_tween()
					jt.tween_property(jv, "scale", Vector3(1.1, 0.8, 1.1), crouch).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					jt.tween_property(jv, "scale", Vector3(0.94, 1.12, 0.94), 0.12)
					jt.parallel().tween_property(jv, "position:y", 4.0, air * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					jt.tween_property(jv, "position:y", 0.0, air * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					jt.tween_property(jv, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			"jland":


				if npcs.has(int(e[1])):
					var land: = _ground(float(e[2]), float(e[3]))
					FX.gfx_burst(world_effects, 451, land + Vector3(0, 0.3, 0), 2.5)
					FX.hit_spark(world_effects, land + Vector3(0, 0.5, 0))
					if sfx != null:
						sfx.play_at("c_guardbreak", land, 4.0, 0.6)
					ground_shake.emit(0.35, 0.6)
			"exh":

				var xn: Node3D = null
				if str(e[1]) == "p":
					xn = _slot_node(int(e[2]))
				elif npcs.has(int(e[2])):
					xn = npcs[int(e[2])]["node"]
				if xn != null:
					FX.damage_number(world_effects, xn.global_position + Vector3(0, 2.75, 0), "EXHAUSTED", Color(1.0, 0.75, 0.2))
			"stg":

				if int(e[2]) == my_slot and player != null:
					player.frozen_left = maxf(player.frozen_left, float(e[3]) / 1000.0)
					player.stun_left = maxf(player.stun_left, float(e[3]) / 1000.0)
				var sn: = _slot_node(int(e[2]))
				if sn != null:
					FX.damage_number(world_effects, sn.global_position + Vector3(0, 2.1, 0), "STAGGERED", Color(1.0, 0.5, 0.2))
			"kill":

				var vn: = _slot_node(int(e[2]))
				if vn != null:
					FX.damage_number(world_effects, vn.global_position + Vector3(0, 2.5, 0), "KNOCKED OUT", Color(1.0, 0.25, 0.2))
				if sfx != null and vn != null:
					sfx.play_at(sfx.id_of("human_death"), vn.global_position, 0.0)
				knockout.emit(int(e[1]), int(e[2]), int(e[3]), int(e[4]))
			"dash":

				if int(e[2]) != my_slot:
					if others.has(int(e[2])):
						_play_dash(others[int(e[2])]["visual"], float(e[4]) / 1000.0, e.size() > 5 and int(e[5]) == 1, e.size() > 6 and int(e[6]) == 1)
					else:
						_player_anim(int(e[2]), "u_sword_dash", 1.2)
			"pj":


				var launch_h: = 1.3


				if e.size() > 8 and str(e[7]) == "n" and npcs.has(int(e[8])) and int(npcs[int(e[8])]["maxhp"]) >= 300:
					launch_h = 2.4
				var a: Vector3 = _ground(float(e[2]), float(e[3])) + Vector3(0, launch_h, 0)
				var b: Vector3 = _ground(float(e[4]), float(e[5])) + Vector3(0, 1.1, 0)
				if int(e[1]) == 143:
					b = _ground(float(e[4]), float(e[5])) + Vector3(0, 0.38, 0)
				if int(e[1]) == 448:

					a.y = _ground(float(e[2]), float(e[3])).y + 3.1
					FX.gfx_burst(world_effects, 447, a)
				if e.size() > 9 and typeof(e[9]) == TYPE_DICTIONARY:

					a.y = _ground(float(e[2]), float(e[3])).y + float(e[9]["sh"])
					b.y = _ground(float(e[4]), float(e[5])).y + float(e[9]["eh"])
					var follow: = Callable()
					if e[9].has("target"):
						follow = _native_player_target(int(e[9]["target"]), float(e[9]["eh"]))
						var destination = follow.call()
						if destination is Vector3:
							b = destination
					FX.projectile(projectiles, a, b, int(e[1]), float(e[6]) / 1000.0, false, int(e[9].get("slope", -1)), bool(e[9].get("native", false)), int(e[9].get("progress", 0)), follow)
				elif e.size() > 9:

					if int(e[1]) != 448:
						a.y = a.y - launch_h + 1.1
					var follow: Node3D = null
					var turn: = 0.0
					var home_time: = 0.0
					var fly_speed: = 0.0
					if e.size() > 13:


						var tslot: = int(e[10])
						if e.size() > 14 and str(e[14]) == "n":
							if npcs.has(tslot):
								follow = npcs[tslot]["node"]
						elif tslot == my_slot and player != null:
							follow = player
						elif others.has(tslot):
							follow = others[tslot]["node"]
						turn = float(e[11])
						home_time = float(e[12])
						fly_speed = float(e[13])
					shots[int(e[9])] = [FX.shot(projectiles, a, b, int(e[1]), float(e[6]) / 1000.0, follow, turn, home_time, fly_speed), int(e[1])]
					_cast_released(str(e[7]), int(e[8]))
					if sfx != null:
						sfx.cast(int(e[1]), a, false)
					if shots.size() > 200:
						shots.clear()
				else:
					FX.projectile(projectiles, a, b, int(e[1]), float(e[6]) / 1000.0)
					if sfx != null:
						sfx.cast(int(e[1]), a, false)
						sfx.impact(int(e[1]), b, float(e[6]) / 1000.0)
			"pjx":

				var sid: = int(e[1])
				if shots.has(sid):
					var entry: Array = shots[sid]
					if int(e[4]) == 1 and int(entry[1]) >= 10:
						_magic_frame = Engine.get_process_frames()
					var at2: Vector3 = _ground(float(e[2]), float(e[3])) + Vector3(0, 1.1, 0)
					FX.shot_end(world_effects, entry[0], at2, int(entry[1]), int(e[5]), int(e[4]) == 1)
					if sfx != null and int(e[4]) == 1:
						sfx.impact(int(entry[1]), at2, 0.0)
					shots.erase(sid)
			"pbk":

				if int(e[2]) == my_slot and player != null:
					FX.damage_number(world_effects, player.global_position + Vector3(0, FX.HEAD_PRAYER + 0.35, 0), "Prayer block", Color(0.8, 0.95, 1.0))
			"snd":

				if sfx != null:
					var sound_at: = _ground(float(e[2]), float(e[3])) + Vector3(0, 1.0, 0)
					var sound_gain: = 0.0
					if e.size() > 4:
						if player == null: continue

						var sound_level: float = sfx.heard(int(e[4]), sound_at, player.global_position)
						if sound_level <= 0.0: continue
						sound_gain = linear_to_db(sound_level)
					sfx.play_at(int(e[1]), sound_at, sound_gain)
			"gfx":

				if int(e[1]) == 451 and sfx != null:
					sfx.play_at("c_guardbreak", _ground(float(e[2]), float(e[3])), -2.0, 0.8)
				if int(e[1]) in FX.ICE_IMPACTS:
					FX.ice_hit(world_effects, _ground(float(e[2]), float(e[3])), int(e[1]))
				else:
					FX.gfx_burst(world_effects, int(e[1]), _ground(float(e[2]), float(e[3])) + Vector3(0, float(e[4]) if e.size() > 4 else 0.0, 0))
			"locfire":

				loc_fired.emit("%d,%d,%d,%d" % [int(e[1]), int(e[2]), int(e[3]), int(e[4])], int(e[5]))
			"camshake":
				if int(e[2]) == my_slot:
					camera_shake.emit(int(e[3]), int(e[4]), int(e[5]), int(e[6]), float(e[7]) / 1000.0)
			"groundshake":
				if player != null:
					player.shake(float(e[1]), float(e[2]))
			"groundfx":

				var owner = npcs.get(int(e[1]))


				var keep: bool = e.size() > 7 and bool(e[7])
				var host: Node3D = owner["node"] if owner != null and not keep else world_effects
				if host != null:
					var effect: = FX.gfx_node(host, int(e[3]))
					if effect != null:
						effect.name = "groundfx_%d" % int(e[2])
						effect.set_meta("owner", int(e[1]))
						if keep: effect.set_meta("encounter_ground", true)
						if e.size() > 7 and int(e[7]) == 1:


							var tile: = MeshInstance3D.new()
							var quad: = QuadMesh.new()
							quad.size = Vector2(1.2, 1.2)
							quad.orientation = PlaneMesh.FACE_Y
							tile.mesh = quad
							var light: = StandardMaterial3D.new()
							light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
							light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
							light.no_depth_test = false
							light.render_priority = 10
							light.albedo_color = Color(1.0, 1.0, 1.0, 0.1)

							var edge: = Gradient.new()
							edge.offsets = PackedFloat32Array([0.0, 0.45, 0.8, 1.0])
							edge.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
							var disc: = GradientTexture2D.new()
							disc.gradient = edge
							disc.fill = GradientTexture2D.FILL_RADIAL
							disc.fill_from = Vector2(0.5, 0.5)
							disc.fill_to = Vector2(1.0, 0.5)
							disc.width = 128
							disc.height = 128
							light.albedo_texture = disc
							tile.material_override = light
							tile.position.y = 0.3
							effect.add_child(tile)
						effect.top_level = true


						effect.global_position = _ground(float(e[4]), float(e[5])) + Vector3(0, GROUND_FX_LIFT, 0)
						var life: = effect.create_tween()
						life.tween_interval(float(e[6]) / 1000.0)
						life.tween_callback(effect.queue_free)
			"groundfxclear":
				var owner = npcs.get(int(e[1]))
				for host in ([world_effects, owner["node"]] if owner != null else [world_effects]):
					for effect in host.get_children():
						if int(effect.get_meta("owner", -1)) == int(e[1]):
							effect.queue_free()
			"cint":

				var rec: = float(e[3]) / 1000.0
				var ihost: Node3D = null
				var ivis: Node3D = null
				if str(e[1]) == "p" and int(e[2]) == my_slot and player != null:
					ihost = player
					FX.cast_end(player, false)
					player.on_cast_interrupted(rec, float(e[4]) / 1000.0)
				elif str(e[1]) == "p" and others.has(int(e[2])):
					ihost = others[int(e[2])]["node"]
					ivis = others[int(e[2])]["visual"]
				elif str(e[1]) == "n" and npcs.has(int(e[2])):
					ihost = npcs[int(e[2])]["node"]
					ivis = npcs[int(e[2])]["visual"]
				if ivis != null:
					FX.cast_end(ivis, false)
					if rec > 0.0:
						for recoil in ["a415", "block", "a424"]:
							if ivis.has_method("has_anim") and ivis.has_anim(recoil):
								ivis.play_once(recoil, 1.6)
								break
				if ihost != null and rec > 0.0:
					FX.damage_number(world_effects, ihost.global_position + Vector3(0, 2.9, 0), "INTERRUPTED", Color(1.0, 0.6, 0.2))
					if sfx != null:
						sfx.play_at("c_guardbreak", ihost.global_position, 0.0, 1.3)
			"cst":

				var chost: Node3D = player if int(e[2]) == my_slot else (others[int(e[2])]["node"] if others.has(int(e[2])) else null)
				if chost != null:
					FX.damage_number(world_effects, chost.global_position + Vector3(0, 2.9, 0), "CAUGHT CASTING", Color(1.0, 0.55, 0.3))
			"fz":




				var fsec: = float(e[3]) / 1000.0
				if e.size() > 4 and int(e[4]) == 1:
					var stun: bool = e.size() > 5 and str(e[5]) == "STUNNED"
					var hhost: Node3D = null
					if str(e[1]) == "p" and int(e[2]) == my_slot and player != null:
						player.frozen_left = 0.0 if fsec <= 0.0 else maxf(player.frozen_left, fsec)
						if stun:
							player.stun_left = 0.0 if fsec <= 0.0 else maxf(player.stun_left, fsec)
						hhost = player
					elif stun and str(e[1]) == "p" and others.has(int(e[2])):
						hhost = others[int(e[2])]["node"]
					if fsec <= 0.0 and hhost != null and not stun:
						FX.clear_timer_bars(hhost)
					if fsec <= 0.0 or (e.size() > 5 and (str(e[5]) == "VINES" or str(e[5]) == "QUIET")):
						continue
					if hhost != null and stun:
						FX.damage_number(world_effects, hhost.global_position + Vector3(0, 2.6, 0), "STUNNED", Color(0.95, 0.7, 0.4))
						if sfx != null:
							if hhost == player:
								sfx.play_ui(2727)
							else:
								sfx.play_at(2727, hhost.global_position)
					elif hhost != null:
						FX.timer_bar(hhost, fsec, Color(0.85, 0.55, 0.3), 2.45)
						FX.damage_number(world_effects, hhost.global_position + Vector3(0, 2.6, 0), "HELD", Color(0.95, 0.7, 0.4))
				else:
					var fhost: Node3D = null
					if str(e[1]) == "n" and npcs.has(int(e[2])):
						fhost = npcs[int(e[2])]["node"]
					elif str(e[1]) == "p" and int(e[2]) == my_slot and player != null:
						player.frozen_left = fsec
						fhost = player
					elif str(e[1]) == "p" and others.has(int(e[2])):
						fhost = others[int(e[2])]["node"]
					if fhost != null and fsec <= 0.0:
						FX.clear_timer_bars(fhost)
					elif fhost != null:


						if nex_fx == null or not nex_fx.freezes(fhost, fsec):
							FX.ice_freeze(world_effects, fhost)

						FX.timer_bar(fhost, fsec, Color(0.55, 0.85, 1.0), 2.45)
						FX.damage_number(world_effects, fhost.global_position + Vector3(0, 2.6, 0), "FROZEN", Color(0.55, 0.85, 1.0))
						if sfx != null:
							if fhost == player:
								sfx.play_ui(sfx.id_of("ice_barrage_impact"), 0.0)
							else:
								sfx.play_at(sfx.id_of("ice_barrage_impact"), fhost.global_position, 0.0)
							sfx.play_at(sfx.id_of("ice_rush_impact"), fhost.global_position, -2.0, 1.0, maxf(fsec - 0.05, 0.0))
		if profile_crowd_parts and slow.is_valid(): slow.call("event " + str(e[0]), (Time.get_ticks_usec() - event_started) / 1000.0)
		preload("res://chunk_audit.gd").add("event " + str(e[0]), event_started)



var _emote_token: = {}



func _emote_repeat(slot: int, host: Node3D, anim: String, gfx: int, loops: bool, token: int) -> void :
	if not loops:
		host.play_once(anim)
	if gfx >= 0:
		FX.gfx_on(host, gfx)
	if not loops or gfx < 0:
		return
	var wait: float = host.anim_length(anim)
	while true:
		await get_tree().create_timer(maxf(wait, 0.3)).timeout
		if not is_instance_valid(host) or int(_emote_token.get(slot, 0)) != token:
			return
		var active: bool = (player != null and player.emote_loop == anim) if slot == my_slot else (others.has(slot) and str(others[slot].get("emote_loop", "")) == anim)
		if not active:
			return
		FX.gfx_on(host, gfx)
		wait = host.loop_seconds(anim)


func _effect_host(kind: String, id: int) -> Node3D:
	if kind == "n":
		return npcs[id]["visual"] if npcs.has(id) else null
	return player.character if id == my_slot and player != null else (others[id]["visual"] if others.has(id) else null)


func _slot_node(slot: int) -> Node3D:
	if slot == my_slot:
		return player
	if others.has(slot):
		return others[slot]["node"]
	return null


func _native_player_target(slot: int, height: float) -> Callable:
	var expected: = [_slot_node(slot)]
	var context: = _view_context
	var epoch: = _view_epoch
	var floor_id: int = context.y
	return func():

		if _view_epoch != epoch:
			return false
		var actor: = _slot_node(slot)
		if not is_instance_valid(actor):
			return null
		if typeof(expected[0]) == TYPE_NIL:
			expected[0] = actor
		elif not is_instance_valid(expected[0]) or actor != expected[0]:
			return null
		var lv: int = int(player.level) if slot == my_slot and player != null else int(others.get(slot, {}).get("lv", -1))
		if lv >= 0 and floor_id >= 0 and lv != floor_id:
			return null
		return _ground(actor.global_position.x, - actor.global_position.z, floor_id) + Vector3.UP * height




func _play_dash(vis: Node3D, seconds: float, rolls: bool, back: bool) -> void :
	if vis == null or not vis.has_method("play_once"):
		return
	var span: = maxf(seconds, 0.1)
	var er_clip: String = player.elden_clip("back" if back else "roll") if (player != null and player.has_method("elden_clip")) else ""
	if er_clip != "" and vis.has_anim(er_clip):
		vis.play_once(er_clip, maxf(vis.anim_length(er_clip) / (span * 1.15), 0.5))
	elif back and vis.has_anim("u_slide_start"):
		vis.play_once("u_slide_start", maxf(vis.anim_length("u_slide_start") / (span * 1.15), 0.5))
	elif rolls and vis.has_anim("u_roll"):
		vis.play_once("u_roll", maxf(vis.anim_length("u_roll") / (span * 1.3), 0.5))
	elif vis.has_anim("u_sword_dash"):
		vis.play_once("u_sword_dash", 1.2)



func _player_anim(slot: int, anim_name: String, speed: float, sound: = "") -> void :
	var host: Node3D = null
	if slot == my_slot:
		my_anim.emit(anim_name)
		if player != null:
			host = player.character
	elif others.has(slot):
		var v: Node3D = others[slot]["visual"]
		if v.has_method("has_anim") and v.has_anim(anim_name):
			v.play_once(anim_name, speed)
			host = v
			others[slot].erase("hand_anim")
			if GatherTools.hands_for(anim_name) != Vector2i.ZERO:
				others[slot]["hand_anim"] = anim_name
				others[slot]["hand_until"] = Time.get_ticks_msec() + int((v.anim_length(anim_name) / maxf(speed, 0.1) + 1.5) * 1000.0)
	if sfx == null or host == null:
		return
	if sound != "":
		if slot == my_slot:
			sfx.play_ui(sfx.ref_of(sound), -1.0)
		else:
			sfx.play_at(sfx.ref_of(sound), host.global_position, -1.0)
	elif host.has_method("anim_seq_info"):
		var info: Array = host.anim_seq_info(anim_name)
		var ear = player.global_position if slot != my_slot and player != null else null
		sfx.play_seq(int(info[0]), host.global_position, info[1], speed, float(info[2]) if info.size() > 3 else 0.0, float(info[3]) if info.size() > 3 else 0.0, ear)






func _swing_other(slot: int, yaw: float, anim_name: String, seconds: float, sound: = "", profile: = "", hit_at: = -1.0, windup: = -1.0) -> void :
	if not others.has(slot):
		return
	others[slot].erase("emoting")
	if not CosView.shows("gear") and player_info.has(slot):
		var swings: Dictionary = (player_info[slot].get("real", {}) as Dictionary).get("swings", {})
		anim_name = str(swings.get(anim_name, anim_name))
	var v: Node3D = others[slot]["visual"]
	if sound != "" and sfx != null:
		last_other_sound = sound
		sfx.play_at(sfx.ref_of(sound), v.global_position, -2.0)
	if not v.has_method("has_anim"):
		return
	var pd: Dictionary = player.prof_def(profile) if (profile != "" and player != null and player.has_method("prof_def")) else {}
	if anim_name in CAST_ANIMS and windup > 0.0:
		FX.cast_charge(v, windup)
	elif preload("res://weapon_skin_fx.gd").skin_of(v) != "":


		preload("res://weapon_skin_fx.gd").infernal_arc(v, 0.0, 1.6, deg_to_rad(110.0), 0, 
			maxf(windup if windup > 0.0 else hit_at, 0.0), 0.18)
	if not v.has_anim(anim_name):

		anim_name = str(pd.get("fallback", "u_ninjajump_land" if anim_name.begins_with("u_er_") else ""))
		if not v.has_anim(anim_name):
			return
	if pd.is_empty() or (str(pd.get("anim", "")) != anim_name and not player.clip_marks.has(anim_name)):
		v.play_once(anim_name, maxf(v.anim_length(anim_name) / maxf(seconds * 0.95, 0.2), 0.5))
		if sound == "" and sfx != null:
			var info: Array = v.anim_seq_info(anim_name)
			sfx.play_seq(int(info[0]), v.global_position, info[1], v.speed, float(info[2]) if info.size() > 3 else 0.0, float(info[3]) if info.size() > 3 else 0.0)
		return
	var lay: Array = player.prof_layout(pd, anim_name, v.anim_length(anim_name))
	var from: float = lay[0]
	var end: float = lay[1]
	var rate: = maxf((v.anim_length(anim_name) * end - from) / maxf(seconds, 0.2), 0.2)

	var st: Array = player.strike_start(pd, anim_name, v.anim_length(anim_name), hit_at, clampf(player.tu("animspeed", 1.0, profile), 0.2, 4.0))
	if not st.is_empty():
		from = st[0]
		rate = st[1]
	v.play_once(anim_name, rate, 0.1)
	if from > 0.0:
		v.time = from
	var serial: = int(others[slot].get("swing_serial", 0)) + 1
	others[slot]["swing_serial"] = serial
	var tail: = str(pd.get("tail", ""))
	var tail_from: = float(pd.get("tail_from", 0.0))
	var v_ref: WeakRef = weakref(v)
	get_tree().create_timer(seconds).timeout.connect( func():
		var vis = v_ref.get_ref()
		if not others.has(slot) or int(others[slot].get("swing_serial", 0)) != serial or vis == null:
			return
		if tail != "" and vis.has_anim(tail):
			vis.play_once(tail, 1.0, 0.1)
			vis.time = tail_from
		elif end < 0.999 and vis.is_busy():
			vis.speed = 1.0)



func _cast_released(kind: String, id: int) -> void :
	if kind == "p" and id == my_slot and player != null:
		FX.cast_end(player, true)
	elif kind == "p" and others.has(id):
		FX.cast_end(others[id]["visual"], true)
	elif kind == "n" and npcs.has(id):
		FX.cast_end(npcs[id]["visual"], true)



func _model_of(kind: String, id: int) -> Node3D:
	if kind == "p":
		if id == my_slot:
			return player.get("character") if player != null else null
		return others[id]["visual"] if others.has(id) else null
	return npcs[id]["visual"] if npcs.has(id) else null


func _on_heal(e: Array) -> void :
	if e.size() < 6:
		return
	var key: = int(e[2])
	var node: Node3D
	var lift: = FX.HEAD_SPLAT
	var bucket: Variant
	if str(e[1]) == "p":
		if key == my_slot:
			node = player
			bucket = "me"
		elif others.has(key) and not off_floor(others[key]):
			node = _splat_anchor(others[key])
			bucket = "p%d" % key
	elif str(e[1]) == "n" and npcs.has(key) and not off_floor(npcs[key]):
		node = _splat_anchor(npcs[key])
		lift = 2.2 if int(npcs[key]["maxhp"]) >= 300 else 1.4
		bucket = key
	if node != null and FX.splat_shown(["h", e[1], key, 0, "", -1], my_slot):
		var hold: = float(e[5]) / 1000.0 if float(e[5]) > 0 else FX.SPLAT_HOLD
		FX.hitsplat(world_effects, node.global_position + Vector3(0, lift, 0), int(e[3]), int(e[4]), bucket, node, lift, hold, node == player)


func _on_hit(e: Array) -> void :
	var dmg: int = int(e[3])

	var cls: = str(e[9]) if e.size() > 9 else ""
	var special: = e.size() > 10 and int(e[10]) == 1
	var by_me: bool = str(e[4]) == "p" and int(e[5]) == my_slot

	var stun: = e.size() > 11 and str(e[11]) == "stun"


	var swing_hit: = e.size() <= 11 or str(e[11]) == ""
	if by_me and dmg > 0 and swing_hit and not stun and (e[1] == "n" or (e[1] == "p" and int(e[2]) != my_slot)):
		attack_landed.emit()
		if special:
			my_spec_hit.emit(int(e[2]), int(npcs[int(e[2])]["id"]) if npcs.has(int(e[2])) else -1, dmg)
	if player != null:
		if str(e[1]) == "p" and int(e[2]) == my_slot and not stun:
			player.retaliation.player = player
			player.retaliation.note(str(e[4]), int(e[5]))
		if by_me and str(e[1]) == "n" and swing_hit:
			player.lock_note(int(e[2]), true)
			player.retaliation.engage("n", int(e[2]))
		elif by_me and str(e[1]) == "p" and int(e[2]) != my_slot and swing_hit:
			player.lock_note(-1 - int(e[2]), true)
		elif str(e[1]) == "p" and int(e[2]) == my_slot and str(e[4]) == "n" and not stun:
			player.lock_note(int(e[5]), false)
		elif str(e[1]) == "p" and int(e[2]) == my_slot and str(e[4]) == "p" and not stun:
			player.lock_note(-1 - int(e[5]), false)
	if by_me and cls != "" and player != null and player.has_method("prof_react") and player.prof_react() != "":
		var up: int = player.prof_weight_up()
		if up >= 0 and impact != null:
			cls = "@" + str(impact.weight_up(cls, up))
		else:
			cls = "@" + str(player.prof_react())
	var felt: = false
	if dmg > 0 and impact != null:
		var target: Node3D = _model_of(str(e[1]), int(e[2]))
		if target != null and str(e[1]) == "n" and npcs.has(int(e[2])) and (int(npcs[int(e[2])]["id"]) in NO_FLINCH or int(npcs[int(e[2])]["id"]) in HUEY_HEADS):
			target = null
		if target != null:
			var stop_ms: float = player.prof_hitstop() if (by_me and player != null and player.has_method("prof_hitstop")) else 0.0
			felt = impact.hit(_model_of(str(e[4]), int(e[5])), target, cls, special, by_me, str(e[1]) == "p" and int(e[2]) == my_slot, stop_ms, str(e[4]) == "n")
	if e[1] == "n":
		var key: int = int(e[2])
		if not npcs.has(key):
			return
		var node: = _splat_anchor(npcs[key])
		var big: bool = int(npcs[key]["maxhp"]) >= 300
		var lift: = 2.2 if big else (FX.HEAD_SPLAT if int(npcs[key]["id"]) >= PVP_TYPE_BASE else 1.4)
		var at: Vector3 = node.global_position + Vector3(0, lift, 0)
		var vis: Node3D = npcs[key]["visual"]
		if _has_anim(npcs[key], "block") and not vis.is_busy() and not steady.has(key) and not int(npcs[key]["id"]) in NO_FLINCH and not int(npcs[key]["id"]) in HUEY_HEADS:
			vis.play_once("block", clampf(vis.anim_length("block") / 0.45, 0.8, 3.0))

		var here: = not off_floor(npcs[key])
		var splats: = here and FX.splat_shown(e, my_slot)
		if splats:
			FX.hitsplat(world_effects, at, dmg, FX.splat_kind_for(e, dmg, my_slot), key, node, lift, FX.SPLAT_HOLD, by_me)
		if e.size() > 8 and int(e[7]) >= 2 and dmg > 0:

			if splats:
				FX.stack_splat(world_effects, at, int(e[8]), key, node, lift)
			if sfx != null and e[4] == "p" and int(e[5]) == my_slot:
				sfx.play_ui("c_stack", -2.0)
		if sfx != null and int(npcs[key]["id"]) >= PVP_TYPE_BASE:
			if dmg > 0:
				sfx.human_hit(node.global_position)
			elif _magic_frame == Engine.get_process_frames():
				sfx.play_at(sfx.id_of("spellfail"), node.global_position, -2.0)
		if sfx != null and dmg > 0:
			sfx.npc_hit(int(npcs[key]["id"]), node.global_position, by_me and not (felt and cls != "") and (player == null or player.combat_mode != 2))
		if dmg > 0 and here:
			FX.hit_spark(world_effects, node.global_position + Vector3(0, 1.0, 0))
		if e[4] == "p" and int(e[5]) == my_slot:
			hit_landed.emit(dmg, at)
	elif e[1] == "p" and int(e[2]) == my_slot:
		me_hit.emit(dmg)
		if player != null:
			var kind: = FX.splat_kind(e, dmg, int(e[5]) < 0)
			FX.hitsplat(world_effects, player.global_position + Vector3(0, FX.HEAD_SPLAT, 0), dmg, kind, "me", player, FX.HEAD_SPLAT)
	elif e[1] == "p" and others.has(int(e[2])):
		var ov: Node3D = others[int(e[2])]["visual"]
		var onode: = _splat_anchor(others[int(e[2])])
		var okind: = FX.splat_kind_for(e, dmg, my_slot, int(e[5]) < 0)
		var ohere: = not off_floor(others[int(e[2])])
		if ohere and FX.splat_shown(e, my_slot):
			FX.hitsplat(world_effects, onode.global_position + Vector3(0, FX.HEAD_SPLAT, 0), dmg, okind, "p%d" % int(e[2]), onode, FX.HEAD_SPLAT, FX.SPLAT_HOLD, by_me)
		if ov.has_method("has_anim") and ov.has_anim("a424") and not ov.is_busy():
			ov.play_once("a424", 1.6)
		if dmg > 0:
			var hp3: Vector3 = (others[int(e[2])]["node"] as Node3D).global_position
			if ohere:
				FX.hit_spark(world_effects, hp3 + Vector3(0, 1.0, 0))
			if sfx != null:
				sfx.human_hit(hp3)



func hold_others(seconds: float) -> void :
	for group in [npcs, others]:
		for n in group.values():
			var v: Node3D = n["visual"]
			if v != null and v.has_method("hitstop"):
				v.hitstop(seconds)


func _has_anim(n: Dictionary, anim_name: String) -> bool:
	var v: Node3D = n["visual"]
	return v.has_method("has_anim") and v.has_anim(anim_name)



func _attack_anim(n: Dictionary, style: int) -> String:
	if n.has("atk"):
		return n["atk"]
	if style in [3, 6] and _has_anim(n, "atk_m"):
		return "atk_m"
	if style == 4 and _has_anim(n, "atk_r"):
		return "atk_r"
	if _has_anim(n, "atk2") and randf() < 0.4:
		return "atk2"
	return "atk" if _has_anim(n, "atk") else ""






func _npc_anim(key: int, named: String, announced: = false) -> void :
	if not npcs.has(key):
		if queued.has(key) or announced:
			pending_named[key] = named
		return
	var visual: Node3D = npcs[key]["visual"]
	if visual.has_method("has_anim") and not visual.has_anim(named) and named.begins_with("a") and named.substr(1).is_valid_int():
		FX.missing("anim", "%s on npc %d" % [named, int(npcs[key]["id"])])
	if visual.has_method("has_anim") and visual.has_anim(named):
		if sfx != null and visual.has_method("anim_seq_info"):
			var info: Array = visual.anim_seq_info(named)
			var played: bool = sfx.play_seq(int(info[0]), visual.global_position, info[1], 1.0, float(info[2]) if info.size() > 3 else 0.0, float(info[3]) if info.size() > 3 else 0.0)
			if named == "death" and played: visual.set_meta("native_death_audio", true)
		if named == "death":
			visual.play_hold(named, 1.0)
		else:
			visual.play_once(named, 1.0)


func _windup(n: Dictionary, seconds: float, style: int, named: = "", total: = 0.0, profile: = "") -> void :
	var node: Node3D = n["node"]
	if n["tele"] != null and is_instance_valid(n["tele"]):
		(n["tele"] as Node).queue_free()
	if int(n["id"]) < PVP_TYPE_BASE and int(n["id"]) != 3127 and not (nex_fx.on and int(n["id"]) in nex_fx.FORMS) and (npc_timers or int(n["maxhp"]) >= 300):
		n["tele"] = FX.telegraph(node, seconds)
	var visual: Node3D = n["visual"]
	var anim: = _attack_anim(n, style)
	if named != "" and _has_anim(n, named):
		anim = named
	if anim in CAST_ANIMS:
		FX.cast_charge(visual, seconds)
	if anim != "" and profile == "own":

		visual.play_once(anim, 1.0, 0.12)
		return
	var pd: Dictionary = player.prof_def(profile) if (profile != "" and player != null and player.has_method("prof_def")) else {}
	if not pd.is_empty() and named != "" and not _has_anim(n, named) and _has_anim(n, str(pd.get("fallback", ""))):
		anim = str(pd.get("fallback", ""))
	if sfx != null:
		var big: bool = int(n["maxhp"]) >= 300
		var info: Array = visual.anim_seq_info(anim) if (anim != "" and visual.has_method("anim_seq_info")) else [-1, PackedInt32Array()]
		if not sfx.play_seq(int(info[0]), node.global_position, info[1], 1.0, float(info[2]) if info.size() > 3 else 0.0, float(info[3]) if info.size() > 3 else 0.0):
			sfx.npc_attack(int(n["id"]), node.global_position, style, big)
	if anim != "" and not pd.is_empty() and total > seconds:


		var plen: float = visual.anim_length(anim)
		var lay: Array = player.prof_layout(pd, anim, plen)
		var from: float = lay[0]
		var rate: = clampf((plen * float(lay[1]) - from) / maxf(total, 0.05), 0.2, 4.0)
		var st: Array = player.strike_start(pd, anim, plen, seconds, clampf(player.tu("animspeed", 1.0, profile), 0.2, 4.0))
		if not st.is_empty():
			from = st[0]
			rate = st[1]
		visual.play_once(anim, rate, 0.12)
		if from > 0.0:
			visual.time = from
		return
	if anim != "":
		var length: float = visual.anim_length(anim)
		visual.play_once(anim, clampf(length / (total if total > 0.0 else seconds + 0.35), 0.5, 3.0))
		return
	var tw: = visual.create_tween()
	tw.tween_property(visual, "scale", Vector3(1.08, 0.9, 1.08), seconds * 0.9)


func _lunge(n: Dictionary) -> void :
	var visual: Node3D = n["visual"]
	var fwd: = Vector3(sin(visual.rotation.y), 0, cos(visual.rotation.y)) * 0.35
	visual.scale = Vector3.ONE
	var tw: = visual.create_tween()
	tw.tween_property(visual, "position", fwd, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(visual, "position", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)



var _corpses: Array = []



func clear_corpses() -> void :
	for effect in world_effects.get_children():
		if bool(effect.get_meta("encounter_ground", false)):
			effect.queue_free()
	for c in _corpses:
		if is_instance_valid(c):
			(c as Node).queue_free()
	_corpses.clear()


func _kill(key: int) -> void :
	var n: Dictionary = npcs[key]
	npc_died.emit(key, int(n["id"]))
	npcs.erase(key)
	var node: Node3D = n["node"]
	if int(n["id"]) in NO_FLINCH:

		for part in ["bar", "tele"]:
			if n[part] != null and is_instance_valid(n[part]):
				(n[part] as Node).queue_free()
		if sfx != null:
			sfx.npc_dies(int(n["id"]), node.global_position, true)
		if int(n["id"]) != DUKE_ASLEEP:
			var dv: Node3D = n["visual"]
			if dv.has_method("has_anim") and dv.has_anim(DUKE_DEATH):
				dv.scale = Vector3.ONE
				dv.play_hold(DUKE_DEATH, 1.0)
				var dt: = node.create_tween()
				dt.tween_interval(maxf(dv.anim_length(DUKE_DEATH), 0.1))
				dt.tween_callback( func():
					if is_instance_valid(node):
						_reform(n, DUKE_ASLEEP))
			else:
				_reform(n, DUKE_ASLEEP)
		_duke_sleepers = _duke_sleepers.filter( func(c): return is_instance_valid(c))
		_duke_sleepers.append(node)
		_corpses.append(node)
		var sleeper: WeakRef = weakref(node)
		get_tree().create_timer(120.0).timeout.connect( func():
			var body = sleeper.get_ref()
			if body != null:
				body.queue_free())
		return
	_corpses = _corpses.filter( func(c): return is_instance_valid(c))
	_corpses.append(node)
	var corpse: WeakRef = weakref(node)
	get_tree().create_timer(CORPSE_MAX).timeout.connect( func():
		var body = corpse.get_ref()
		if body != null:
			body.queue_free())
	var visual: Node3D = n["visual"]
	if sfx != null and not (visual.get_meta("native_death_audio", false) and str(visual.get("current")) == "death"):
		var played: = false
		if visual.has_method("has_anim") and visual.has_anim("death") and visual.has_method("anim_seq_info"):
			var info: Array = visual.anim_seq_info("death")
			played = sfx.play_seq(int(info[0]), visual.global_position, info[1], 1.0, float(info[2]) if info.size() > 3 else 0.0, float(info[3]) if info.size() > 3 else 0.0)
		if not played: sfx.npc_dies(int(n["id"]), node.global_position, int(n["maxhp"]) >= 300)
	if n["bar"] != null:
		(n["bar"] as Node).queue_free()
	if n["tele"] != null and is_instance_valid(n["tele"]):
		(n["tele"] as Node).queue_free()
	if int(n["id"]) >= PVP_TYPE_BASE and visual.has_method("has_anim") and visual.has_anim("a836"):

		if sfx != null:
			sfx.play_at(sfx.id_of("human_death"), node.global_position, 0.0)
		visual.play_hold("a836", 1.0)
		var twd: = node.create_tween()
		twd.tween_interval(2.4)
		twd.tween_callback(node.queue_free)
		return
	if visual.has_method("has_anim") and visual.has_anim("death"):

		visual.scale = Vector3.ONE
		visual.play_hold("death", 1.0)
		var tw: = node.create_tween()
		tw.tween_interval(minf(visual.anim_length("death"), 3.0) + 1.0)
		tw.tween_property(node, "position:y", node.position.y - 0.7, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(node.queue_free)
		return
	var tw2: = node.create_tween().set_parallel(true)
	tw2.tween_property(node, "scale", Vector3(1.0, 0.05, 1.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.chain().tween_callback(node.queue_free)




func _native_headbar(e: Array) -> void :
	if e.size() < 6 or not npcs.has(int(e[1])): return
	var actor: Dictionary = npcs[int(e[1])]
	var id: = str(int(e[2]))
	if not actor.has("native_headbars"): actor["native_headbars"] = {}
	var bars: Dictionary = actor["native_headbars"]
	if float(e[3]) < 0:
		if bars.has(id) and is_instance_valid(bars[id]): bars[id].queue_free()
		bars.erase(id)
		_level_tag(actor, int(e[1]))
		return
	var NativeBar: = preload("res://native_headbar.gd")
	var styles: Dictionary = NativeBar.styles()
	if not styles.has(id): return
	if not bars.has(id) or not is_instance_valid(bars[id]):
		bars[id] = NativeBar.new()
		(actor["node"] as Node3D).add_child(bars[id])
	var bar = bars[id]
	bar.source = actor.get("visual")

	var health_half: = 0.12 if int(actor.get("maxhp", 0)) >= 300 else 0.085
	bar.position.y = _npc_bar_y(actor) + health_half + (float(styles[id].height) * 0.5 + 2.0) / 30.0
	bar.update_bar(styles[id], float(e[3]), float(e[4]), int(e[5]))
	_level_tag(actor, int(e[1]))


func _update_bar(n: Dictionary) -> void :
	var hp: int = n["hp"]
	var maxhp: int = n["maxhp"]
	var meter: bool = n.has("meter")
	if meter:
		hp = int(n["meter"].x)
		maxhp = int(n["meter"].y)
	var person: = int(n["id"]) < 0 or int(n["id"]) >= PVP_TYPE_BASE

	var always: bool = bool(n.get("always", false)) or (person and not crowns_on)
	var show: bool = maxhp > 0 and (meter or ((hp < maxhp or always) and hp > 0))
	var own: = bool(n.get("own", false))
	if person and maxhp > 0:
		var body = player.character if own and player != null else n.get("visual", null)
		if body != null and is_instance_valid(body):
			body.set_meta("hp_frac", clampf(float(hp) / float(maxhp), 0.0, 1.0))
	if hp < int(n.get("bar_hp", hp)):
		n["hurt_at"] = Time.get_ticks_msec() / 1000.0
	n["bar_hp"] = hp
	n["person"] = person
	if off_floor(n) or (person and crowns_on):
		show = false
	var hp_on: = show and (meter or _bar_wanted(n))
	var bar: Node3D = n["bar"]
	if not show or ( not hp_on and not own):
		if bar != null:
			bar.visible = false
		return
	if bar == null:

		var elite: = maxhp >= 300 and not person
		var w: = 1.9 if elite else (OWN_BAR.x if own else (1.3 if person else 1.0))
		var h: = 0.24 if elite else (OWN_BAR.y if own else (0.22 if person else 0.17))
		var osrs: = osrs_bars and not person and not own
		if osrs:
			w = 1.0
			h = 1.0 / 6.0
		n["osrs_bar"] = osrs
		var mi: = MeshInstance3D.new()
		var q: = QuadMesh.new()
		q.size = Vector2(w, h)
		mi.mesh = q
		var mat: ShaderMaterial = HpBar.osrs_material() if osrs else HpBar.world_material(elite, w, h)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1
		bar = Node3D.new()
		bar.add_child(mi)
		n["hp_parts"] = [mi]

		var text_k: float = OWN_BAR.y / 0.22 if own else (1.0 if person or elite else 0.17 / 0.22)
		var label: = Label3D.new()
		label.font = UiFont.get_font("b12")
		label.font_size = 12
		label.pixel_size = 0.017 * text_k
		label.outline_size = 0
		label.modulate = Color(1, 1, 1)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		label.no_depth_test = true
		label.shaded = false
		label.render_priority = 3
		label.position = Vector3(0, 0.0, 0.01)
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.add_child(label)
		var shadow: = label.duplicate() as Label3D
		shadow.modulate = Color(0, 0, 0)
		shadow.render_priority = 2
		shadow.position = label.position + Vector3(0.016, -0.016, -0.005) * text_k
		bar.add_child(shadow)
		n["bar_labels"] = [label, shadow]
		n["hp_parts"].append_array([label, shadow])

		if own:
			var sq: = QuadMesh.new()
			sq.size = Vector2(w, OWN_STAM_H)
			var smi: = MeshInstance3D.new()
			smi.mesh = sq
			var smat: ShaderMaterial = HpBar.stamina_material(w, OWN_STAM_H)
			smi.material_override = smat
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			smi.layers = 1
			smi.position = Vector3(0, - (h + OWN_STAM_H) * 0.5 - 0.008, 0)
			bar.add_child(smi)
			n["stam_mat"] = smat
			n["stam_node"] = smi
			n["stam_shown"] = 100.0
			n["stam_top"] = smi.position.y

			var pq: = QuadMesh.new()
			pq.size = Vector2(w, OWN_STAM_H)
			var pmi: = MeshInstance3D.new()
			pmi.mesh = pq
			var pmat: ShaderMaterial = HpBar.stamina_material(w, OWN_STAM_H)
			pmi.material_override = pmat
			pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pmi.layers = 1
			pmi.position = smi.position
			bar.add_child(pmi)
			n["pray_mat"] = pmat
			n["pray_node"] = pmi
			n["pray_shown"] = float(n.get("pray", 1.0))
		bar.position = Vector3(0, 3.2 if elite else (FX.HEAD_BAR if person else 2.0), 0)
		(n["node"] as Node3D).add_child(bar)
		n["bar"] = bar
		n["bar_mat"] = mat
		if int(n["id"]) in HUEY_BARS:
			mat.render_priority = 20
			for l in bar.find_children("*", "Label3D", true, false):
				(l as Label3D).render_priority += 20
		n["bar_state"] = {"shown": float(hp) / float(maxhp), "trail": float(hp) / float(maxhp), "delay": 0.0, "flash": 1.0}
	if not person and not own:
		bar.position.y = _npc_bar_y(n)
	bar.visible = true
	_set_hp_parts(n, hp_on)
	if n.has("bar_labels"):
		for l in n["bar_labels"]:
			(l as Label3D).text = "%d/%d" % [hp, maxhp]
			(l as Label3D).visible = hp_on and not meter and not bool(n.get("osrs_bar", false))



const TARGET_FRAME: = 0
const TARGET_BARS: = 1
static var target_mode: = TARGET_FRAME


static var npc_levels_all: = false
static var osrs_bars: = false



func rebuild_bars() -> void :
	for key in npcs:
		var n: Dictionary = npcs[key]
		var bar = n.get("bar")
		if bar != null and is_instance_valid(bar):
			(bar as Node).queue_free()
		n["bar"] = null
		for k in ["bar_mat", "bar_state", "bar_labels", "hp_parts", "osrs_bar"]:
			n.erase(k)
		_update_bar(n)


func refresh_bars() -> void :
	for table in [npcs, others]:
		for key in table:
			_update_bar(table[key])


const HURT_SHOW: = 10.0
var overworld: = false


func set_overworld(on: bool) -> void :
	if on == overworld:
		return
	overworld = on
	for table in [npcs, others]:
		for key in table:
			_update_bar(table[key])
	if not _me.is_empty():
		_update_bar(_me)



func _bar_wanted(n: Dictionary) -> bool:
	if not bool(n.get("person", false)) and not bool(n.get("own", false)):
		var unlocked: = player == null or player.lock_key == null
		if bool(n.get("boss_bar", false)) or (target_mode != TARGET_BARS and not (target_mode == TARGET_FRAME and unlocked)):
			return false
	if not overworld or not bool(n.get("person", false)):
		return true
	return Time.get_ticks_msec() / 1000.0 - float(n.get("hurt_at", -1000.0)) < HURT_SHOW


func _set_hp_parts(n: Dictionary, on: bool) -> void :
	n["hp_on"] = on
	for part in n.get("hp_parts", []):
		(part as Node3D).visible = on



func _tick_bar(n: Dictionary, delta: float) -> void :
	var bar: Node3D = n["bar"]
	if bar == null or not bar.visible:
		return
	if overworld and bool(n.get("person", false)) and _bar_wanted(n) != bool(n.get("hp_on", true)):
		if n.has("stam_mat"):
			_set_hp_parts(n, not bool(n.get("hp_on", true)))
		else:
			bar.visible = false
			n["hp_on"] = false
			return
	var maxhp: int = maxi(int(n["maxhp"]), 1)
	var fraction: float = float(n["hp"]) / float(maxhp)
	if n.has("meter"): fraction = float(n["meter"].x) / float(n["meter"].y)
	HpBar.tick(n["bar_mat"], n["bar_state"], clampf(fraction, 0.0, 1.0), delta)
	if n.has("stam_mat") and player != null:

		n["stam_shown"] = lerpf(float(n["stam_shown"]), player.stamina, clampf(delta * 18.0, 0.0, 1.0))
		var cd: float = player.tu("dodgecd", 0.5, "stam")
		var waiting: bool = player.dash_left <= 0.0 and player.dash_ago < cd and not player.dead
		var tired: bool = player.exhausted_left > 0.0
		HpBar.stamina_tick(n["stam_mat"], clampf(float(n["stam_shown"]) / 100.0, 0.0, 1.0), tired, clampf(player.dash_ago / maxf(cd, 0.01), 0.0, 1.0) if waiting else -1.0)
		(n["stam_node"] as Node3D).visible = not overworld or float(n["stam_shown"]) < 99.5 or tired or waiting

		n["pray_shown"] = lerpf(float(n["pray_shown"]), float(n.get("pray", 1.0)), clampf(delta * 18.0, 0.0, 1.0))
		HpBar.prayer_tick(n["pray_mat"], clampf(float(n["pray_shown"]), 0.0, 1.0))
		var pray_on: bool = not overworld or float(n["pray_shown"]) < 0.995
		(n["pray_node"] as Node3D).visible = pray_on
		(n["stam_node"] as Node3D).position.y = float(n["stam_top"]) - ((OWN_STAM_H + 0.008) if pray_on else 0.0)



func nearest_info(pos: Vector2, reach: float) -> Dictionary:
	var best: = {}
	var best_d: = reach
	for key in npcs:
		var n: Dictionary = npcs[key]
		if off_floor(n):
			continue
		var p: Vector3 = (n["node"] as Node3D).position
		var d: = Vector2(p.x, p.z).distance_to(pos)
		if d <= best_d and names.has(int(n["id"])):
			best_d = d
			var nm: String = names[int(n["id"])]
			best = {"name": nm, "attackable": bool(attackable.get(key, false)), "level": int(levels.get(key, 1))}
	return best


var ops: = {}


static func is_pet(key: int) -> bool:
	return key >= 8000000 and key < 9000000


func load_ops() -> void :
	var f: = FileAccess.open("res://assets/npc_ops.json", FileAccess.READ)
	if f != null:
		ops = JSON.parse_string(f.get_as_text())
	var own: Dictionary = load("res://npc_pack.gd").custom()
	for id in own:
		if own[id].has("ops"):
			ops[str(int(id))] = own[id]["ops"]



func nearest_with_op(pos: Vector2, reach: float, op: String) -> Dictionary:
	var best: = {}
	var best_d: = reach
	for key in npcs:
		if is_pet(int(key)):
			continue
		var n: Dictionary = npcs[key]
		var o = ops.get(str(int(n["id"])))
		if o == null or not (o as Array).has(op):
			continue
		var p: Vector3 = (n["node"] as Node3D).position
		var d: = Vector2(p.x, p.z).distance_to(pos)
		if d <= best_d:
			best_d = d
			best = {"key": key, "name": names.get(int(n["id"]), "?"), "id": int(n["id"])}
	return best



func nearest_named(pos: Vector2, reach: float, part: String) -> Dictionary:
	var best: = {}
	var best_d: = reach
	for key in npcs:
		var n: Dictionary = npcs[key]
		var nm: String = names.get(int(n["id"]), "")
		if not nm.contains(part) or off_floor(n):
			continue
		var p: Vector3 = (n["node"] as Node3D).position
		var d: = Vector2(p.x, p.z).distance_to(pos)
		if d <= best_d:
			best_d = d
			best = {"key": key, "name": nm, "dist": d}
	return best




const NO_LOCK_TYPES: = [14152, 14153]

const MANUAL_LOCK_TYPES: = [11735, 11736, 14714]

const PRIORITY_LOCK_TYPES: = [8063]




func is_boss(key: Variant) -> bool:
	var n: Variant = npcs.get(key)
	return n != null and (bool(n.get("boss_bar", false)) or int(n["maxhp"]) >= 300)


func lock_manual_only(key: Variant) -> bool:
	var n: Variant = npcs.get(key)
	return n != null and MANUAL_LOCK_TYPES.has(int(n["id"]))


func lock_priority(key: Variant) -> bool:
	var n: Variant = npcs.get(key)
	return n != null and PRIORITY_LOCK_TYPES.has(int(n["id"]))



func lock_targets() -> Dictionary:
	var out: = {}
	for slot in foes:
		var o: Dictionary = others.get(slot, {})
		if not o.is_empty() and int(o.get("hp", 0)) > 0 and not off_floor(o):
			out[-1 - int(slot)] = (o["node"] as Node3D).position
	for key in npcs:
		var n: Dictionary = npcs[key]
		if NO_LOCK_TYPES.has(int(n["id"])):
			continue
		if not off_floor(n) and not hidden(n) and int(n["hp"]) > 0 and bool(attackable.get(key, false)):
			out[key] = (n["node"] as Node3D).position
	return out


func positions() -> Dictionary:
	var out: = {}
	for key in npcs:
		if not off_floor(npcs[key]):
			out[key] = (npcs[key]["node"] as Node3D).position
	return out

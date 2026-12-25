extends Node3D






const Bundle: = preload("res://asset_bundle.gd")
const Binds: = preload("res://binds.gd")
const TouchControls: = preload("res://touch_controls.gd")
const OsrsCharacter: = preload("res://character.gd")
const FX: = preload("res://fx.gd")

signal swing_requested(server_yaw: float, step: int, jump: bool)
signal pvp_target_changed(slot: int)
signal npc_target_changed(key: int)
signal dash_requested(server_yaw: float, back: bool)
signal auto_lock_changed(text: String)
signal jump_requested
signal deck_jump_off(dir: Vector2)
signal block_changed(on: bool)
signal sprint_changed(on: bool)
signal power_swing_requested(server_yaw: float, power: float)
signal special_used
signal spec_disarm_requested
signal spec_toggle_requested
signal camera_style_changed(style: int)

const RADIUS: = 0.28
const WALL_HALF_THICKNESS: = 0.05
const RUN_SPEED: = 3.6
const WALK_SPEED: = 1.7
const TURN_RATE: = 14.0
const CAM_DISTANCE: = 5.0
var cam_distance: = CAM_DISTANCE
const CAM_ZOOM_MIN: = 1.5
const CAM_ZOOM_MAX: = 14.0
const CAM_ZOOM_STEP: = 0.9
const CAM_HEIGHT: = 1.5
const CAM_CLEARANCE: = 2.6
var cam_collide: = true
var cam_collide_on: = false
var cam_walls: = false
var _cam_block: = 0.0
var cam_through: = {}
var cam_in_rate: = 12.0
var cam_out_rate: = 2.5
var _cam_dist_now: = -1.0
var _cam_third_style: = 0
var first_person_enabled: = true:
	set(value):
		first_person_enabled = value
		if not value and cam_style == 2:
			cam_style = _cam_third_style
			_cam_dist_now = -1.0
			camera_style_changed.emit(cam_style)
var cam_style: = 0:
	set(value):
		cam_style = _cam_third_style if value == 2 and not first_person_enabled else value
		if cam_style in [0, 1]:
			_cam_third_style = cam_style
var cam_follow_view: = true
var _cam_near_saved: = -1.0
var _cam_eye_fallback: Array = []
var _cam_first_position: = Vector3.ZERO
var sailing_at_helm: = false
var cam_shoulder_offset: = 0.5
var _cam_hold: = 0.0
const SENSITIVITY: = 0.0028
var sensitivity: = SENSITIVITY
var sky = null
var cam_pitch_min: = -0.15
var ground_multiplier := 1.0
var fly_mode: = false
var fly_speed: = 40.0
var fly_alt: = 0.0
var cast_tot: = -1.0
var interrupt_left: = 0.0
var cast_block_left: = 0.0
var last_cast_at: = -100000
var cast_wu: = 0.45
var cast_speed: = 1.0
var cast_windup: = 0.0
var combat_mode: = 0
var aim_range: = 3.0
var gather_anim: = ""
var gather_srv: = ""
var cross_left: = 0.0
var cross_total: = 1.0
var cross_from: = Vector2.ZERO
var cross_to: = Vector2.ZERO
var cross_anim: = ""
var cross_course: = ""
var cross_loop: = false
var cross_outro: = ""
var cross_outro_done: = false
var cross_snap: = false
var cross_lift: = 0.0
var cross_lift_to: = 0.0
var cross_drop: = 0.0
var cross_to_level: = -1
var cross_via: = Vector2.INF
var cross_end: = Vector2.INF
var cross_outro_at: = 1.1
var cross_rope: = false
var cross_line: = false
var cross_line_h0: = 0.0
var cross_line_h1: = 0.0
var extra_solids: Array = []
var confine: = Rect2()
var travel_sprint: = false
var travel_sprint_rate: = 1.0
var travel_energy: = 10000
var travel_active: = false
var walk_mode: = false
var swing_seconds: = 0.5
var attack_anim: = "a390"
var alternate_anim: = ""
var next_alt: = false
var stand_anim: = "ready"
var peaceful: = false
const ROOM_BODY: = 0.18
var lair_room: = {}
var low_hop: = true
var training_dummy_near: = false
const NO_GUARD: = ["bow", "staff", "unarmed"]
var walk_anim: = "walk"
var swimming: = false:
	set(value):
		if value and not swimming:
			dash_left = 0.0
			roll_u = -1.0
			if not airborne:
				jump_h = 0.0
				jump_v = 0.0
			perch = 0.0
			plunging = false
			hop_h = 0.0
			hop_top = 0.0
			swing_left = 0.0
			combo_buffered = false
			heavy_buffered = false
			attack_down = false
			tail_clip = ""
			sprinting = false
			set_block(false)
			_cancel_charge()
			if character != null:
				character.release()
		swimming = value
var world_swimming_enabled: = false
var hold_mouse_free: = false
var wild_level: = 0
var lock_players_first: = true
var wild_fence: = 0
const SwimWater = preload("res://swimming.gd")
var run_anim: = "run"
var block_anim: = "a424"
var swing_sounds: Array = ["", "", ""]
var spec_secs: = 0.0
var spec_anim: = ""
var spec_armed: = false
var spec_queued: = false
var _spec_mark_on: = false
var spec_energy: = 100
var spec_free: = false
var spec_gfx: = -1
var spec_target_gfx: = -1
var spec_cost: = 0
var emote_loop: = ""
var seat_lift: = 0.0
var seat_from: = Vector2.INF
var emote_step: = 0
var swing_reach: = 1.9
var swing_arc: = 140.0
var show_hitbox: = false
var show_colliders: = false:
	set(v):
		show_colliders = v
		if v and tall_tops.is_empty():
			_run(_load_tall)
		if not v and _col_view != null:
			_col_view.queue_free()
			_col_view = null
			_col_labels.clear()
			_col_layer.queue_free()
var _col_view: MeshInstance3D
var _col_layer: CanvasLayer
var _col_hud: Label
var server_col: = {}
var server_col_at: = 0
var fix_count: = 0
var last_fix: = {}
var _col_labels: Array[Label3D] = []
var _bare_shapes: = {}
const TileTable = preload("res://tile_table.gd")
var shape_tiles: = TileTable.new()
var _scenery_shapes: = preload("res://scenery_shapes.gd").new()
const CollisionIndex = preload("res://collision_index.gd")
const WALL_STEP: = 0.3
const BODY_H: = 1.75
var tall_tops: = TileTable.new()
const WearExport: = preload("res://wear_export.gd")
const GatherTools: = preload("res://gather_tools.gd")
var _hands: = Vector2i.ZERO
var _hand_until: = 0
const HAND_LINGER: = 1.5
var _hand_anim: = ""
var _worn_last: Array = []
var _meta_last: Dictionary = {}
var wear_requests: = {}
const SWING_MOVE_FACTOR: = 0.45
const AIM_RANGE: = 3.0
const AIM_CONE: = 0.9

var character: Node3D
var cam: Camera3D
var regions: = {}
var level: = 0
var sailing_driven: = false
var sailing_walking: = false
var sailing_height: = NAN
var sailing_target: = Vector2.ZERO
var sailing_lead: = Vector2.ZERO
var sailing_yaw: = 0.0




var deck_boat: Node3D
var deck_centre: = Vector2.ZERO
var deck_pos: = Vector2.ZERO
var _deck_swap: = false
var _deck_rot_prev: = 0.0
var _deck_saved_cam_collide: = true
var deck_solids: Array = []
var pos: = Vector2.ZERO
var cam_yaw: = 0.0
var spectate: Node3D
var watching: = false
var cam_pitch: = 0.35
var facing: = 0.0
var retaliation: = preload("res://auto_retaliate.gd").new()
var click_walk
var synthetic_input: = Vector2.ZERO
var use_synthetic: = false
var touch_play: = false
var npcs_ref: Node3D
var crowd_ref: Node3D
var swing_left: = 0.0
var swing_total: = 0.5
var server_swing_seq: = -1
var swing_request_id: = 0
var swing_hit_at: = 0.0


const COMBO_WINDOW: = 0.5
const COMBO_BUFFER: = 0.4
const STEP_TIME: = [1.0, 0.9, 1.3]
const STEP_REACH: = [1.0, 1.0, 1.25]
const STEP_ARC: = [1.0, 1.15, 1.7]
const STEP_LUNGE: = [0.0, 0.0, 0.0]
var combo_anims: Array = []


var tune: = {}
var tune_w: = {}
var weapon_kind: = "unarmed"
var weapon_id: = -1
var weapon_class: = "unarmed"
var prof_class: = "unarmed"
var rapid_fire: = false
var frozen_left: = 0.0
var held: = false
var stun_left: = 0.0
var race_speed: = -1.0
var mount_speed: = 1.0
var mount_sprint: = 1.0
var spec_instant: = false
var spec_self: = false
var weapon_name: = ""
var _instant_cd: = 0.0
var spec_pending: = 0.0
var combo_step: = 0
var combo_clock: = 99.0
var combo_buffered: = false


var profiles: = {}
var profiles_e: = {}
var clip_marks: = {}
var swing_rate_at: = -1.0
var swing_rate2: = 1.0
var prof_converted: = ""
var prof_from: = ""
var elden_clips: = {}
var dash_back: = false
var run_slow: = 0.0
var sprinting: = false
var sprint_sent: = false
var sprint_synthetic: = false
var run_pos: = Vector2.ZERO
var run_for: = 0.0
const RUN_PACE: = 2.2
var dash_ago: = 60.0
var prof_cur: = ""
var prof_last: = ""
var swaps: = {}
var profile_overrides: = {}
var prof_anims: = {}
var prof_mismatch: = 0
var swing_power: = 1.0
var swing_heavy: = false
var swing_windup: = 0.0
var swing_branch_at: = 0.0
var swing_cost: = 0.0
var attack_held: = false
var hold_fire: = true
var attack_down: = false
var attack_hold: = 0.0
var heavy_sent: = false
var hop_h: = 0.0
var hop_top: = 0.0
var hop_from: = 0.0
var hop_to: = 0.0
var swing_input: = 0.0
var tail_plan: = {}
var tail_clip: = ""
var tail_walk_left: = 0.0
var heavy_buffered: = false
var lunge_left: = 0.0
var lunge_speed: = 0.0
var lunge_dir: = Vector2.ZERO


const JUMP_V: = 7.4
const GRAVITY: = 22.0
const PLUNGE_V: = -16.0
const PLUNGE_FORWARD: = 3.2
const JUMP_APEX: = JUMP_V * JUMP_V / (2.0 * GRAVITY)
const PERCH_HOP: = 0.1
var jump_h: = 0.0
var jump_v: = 0.0
var _mantle_cap: = INF
var airborne: = false
var _feet_ground: = NAN
var _feet_at: = Vector2.INF
var _feet_level: = -1
const LEDGE: = WALL_STEP
var falling: = false
const FALL_CLIP: = "a766"
const FALL_END_CLIP: = "a767"
const SPLASH_GFX: = 68
var vault_ready_at: = 0
var lock_before_priority: Variant = null
var lock_key: Variant = null
var pvp_target_sent: = -1
var npc_target_sent: = -1
var _lock_ring: MeshInstance3D = null
var lock_turn: = 8.0
var dash_orbit: = 0
var dash_radius: = 0.0
var lock_face: = true
var lock_nearest: = true
var _lock_chosen: Variant = null
var _lock_round: = {}
var lock_mode: = 1:
	set(value):
		lock_mode = value
		if lock_mode == LOCK_OFF:
			_clear_lock()
var lock_aimed: Variant = null
var _lock_gait_now: = ""
var lock_recent: = {}
const LOCK_IDLE_SECONDS: = 3.0
var lock_idle_left: = LOCK_IDLE_SECONDS
var lock_auto_off_until: = 0
var perch: = 0.0
const LOW_FILE: = "res://assets/world/low.bin"
const VAULT_ON: = false
const VAULT_CLIP: = "a1603"
const VAULT_REACH: = 1.1
const VAULT_LAND: = 1.2
const VAULT_TOP_MIN: = 0.25
const VAULT_TOP_MAX: = 1.1
const LOCK_RANGE: = 6.0
const AUTO_RETARGET_RANGE: = 6.0
const LOCK_SWITCH_MARGIN: = 1.5
const ORBIT_RANGE: = 8.0
const LOCK_RING_SCALE: = Vector3(1.0, 0.25, 1.0)
const LOCK_CONE: = 1.2
const LOCK_DIRECT: = 0.12
const LOCK_OFF: = 0
const LOCK_ON_HIT: = 2
const LOCK_FIGHT_MS: = 8000
const LOCK_AUTO_OFF_MS: = 5000
const LOCK_SIDE: = 0.95
const LOCK_SIDE_RATE: = 0.85
const LOCK_BACK: = 0.9
var _map_low_tops: = {}
var roof_tops: = TileTable.new()
const ROOF_NONE: = -32768
const ROOF_MANTLE: = 0.35
var _roof_outside: = false
var _jump_indoors: = false
const ROOF_SLOPE: = 2.9
var low_tops: = TileTable.new()
var plunging: = false
var last_moving: = false
var last_move_input: = Vector2.ZERO


const DASH_TIME: = 0.39
const DASH_DISTANCE: = 3.3
const DASH_CHARGES: = 2.0
const DASH_RECHARGE: = 1.6

const HEAVY_DASH_TIME: = 0.62
const HEAVY_DASH_DISTANCE: = 2.5
const HEAVY_DASH_RECHARGE: = 2.2

const CHARGE_TAP: = 0.18
const CHARGE_TIME: = 1.1
const CHARGE_MIN: = 0.28
const CHARGE_POSE: = "u_sword_regular_c"
const CHARGE_HOLD_AT: = 0.54
var heavy: = false
var rolls: = false
var charge_down: = false
var charge_hold: = 0.0
var charging: = false
var charge: = 0.0
var charge_fx: MeshInstance3D


const BLOCK_MOVE_FACTOR: = 0.4
var blocking: = false
var block_lock: = 0.0
var roll_u: = -1.0
var dash_left: = 0.0
var dash_dir: = Vector2.ZERO
var stamina: = 100.0
var exhausted_left: = 0.0
var stam_stale: = 1.0
var eat_left: = 0.0
var stam_hold: = 0.0
var face_hold: = 0.0
const FACE_HOLD_SECONDS: = 0.45
var shake_amount: = 0.0
var shake_time: = 0.0
var shake_total: = 0.01
var shake_scale: = 1.0
var dead: = false:
	set(v):
		if v == dead:
			return
		dead = v
		if character != null:
			if v:
				character.play_hold("a836", 1.0)
			else:
				character.release()
var auto_attack: = false
const AUTO_LOCK_MAX_MS: = 15 * 60 * 1000
var afk_started_ms: = 0
var auto_switch_paused: = false
var auto_lock_target: Variant = null


func setup(camera: Camera3D, collision_json: String, char_json: String, start_east: float, start_north: float) -> bool:
	cam = camera
	var f: = FileAccess.open(collision_json, FileAccess.READ)
	if f == null:
		push_error("missing collision file " + collision_json)
		return false
	_add_region(JSON.parse_string(f.get_as_text()))



	var base: = collision_json.get_base_dir()
	var dir: = DirAccess.open(base)
	if dir == null:
		base = "res://assets"
		dir = DirAccess.open(base)
	if dir != null:
		for name in dir.get_files():
			if name.begins_with("col_") and name.ends_with(".json") and collision_json.get_file() != name:
				var nf: = FileAccess.open(base + "/" + name, FileAccess.READ)
				if nf != null:
					_add_region(JSON.parse_string(nf.get_as_text()))
	character = preload("res://character.gd").new()
	if not character.load_from(char_json):
		return false
	add_child(character)
	character.pose_changed.connect(refresh_first_person_pose)
	pos = Vector2(start_east, - start_north)
	_apply_transform()
	character.play("ready")


	_run(_load_low)
	_run(_load_tall)
	_run(_load_shapes)
	_run(_load_roofs)
	return true



func _run(job: Callable) -> void :
	if OS.has_feature("nothreads"):
		job.call()
	else:
		WorkerThreadPool.add_task(job)



func _load_low() -> void :
	_set_low_tops.call_deferred(TileTable.rows(LOW_FILE, 827805516, TileTable.BYTE))


func _set_low_tops(tops: TileTable) -> void :
	for key in _map_low_tops:
		if tops.at(key) == null:
			tops.put(key, _map_low_tops[key])
	low_tops = tops




func _load_roofs() -> void :
	_set_roofs.call_deferred(TileTable.rows("res://assets/world/roofs.bin", 826691410, TileTable.ROOF))


func _set_roofs(tiles: TileTable) -> void :
	roof_tops = tiles



func roof_at(east: float, north: float, on_level: = -1) -> float:
	var tx: = floori(east)
	var ty: = floori(north)
	var s: Variant = roof_tops.at((tx * 16384 + ty) * 4 + (level if on_level < 0 else on_level))
	if s == null:
		return NAN
	var fx: = east - tx
	var fy: = north - ty
	var qi: = 0 if fx < 0.5 else 1
	var qj: = 0 if fy < 0.5 else 1
	var u: = (fx - qi * 0.5) * 2.0
	var v: = (fy - qj * 0.5) * 2.0
	var h00: int = s[qi * 3 + qj]
	var h10: int = s[(qi + 1) * 3 + qj]
	var h01: int = s[qi * 3 + qj + 1]
	var h11: int = s[(qi + 1) * 3 + qj + 1]
	if h00 != ROOF_NONE and h10 != ROOF_NONE and h01 != ROOF_NONE and h11 != ROOF_NONE:
		return ((h00 * (1.0 - u) + h10 * u) * (1.0 - v) + (h01 * (1.0 - u) + h11 * u) * v) / 64.0
	var near: int = s[roundi(fx * 2.0) * 3 + roundi(fy * 2.0)]
	if near != ROOF_NONE:
		return near / 64.0

	var distance: = RADIUS * RADIUS
	var edge: = NAN
	for ix in 3:
		for iz in 3:
			var h: int = s[ix * 3 + iz]
			var d: = Vector2(fx - ix * 0.5, fy - iz * 0.5).length_squared()
			if h != ROOF_NONE and d <= distance:
				distance = d
				edge = h / 64.0
	for i in 9:
		if s[i] == ROOF_NONE:
			continue
		var a: = Vector2(floori(i / 3.0), i % 3) * 0.5
		for j in range(i + 1, 9):
			if s[j] == ROOF_NONE:
				continue
			var b: = Vector2(floori(j / 3.0), j % 3) * 0.5
			var ab: = b - a
			if ab.length_squared() > 0.50001:
				continue
			var t: = clampf((Vector2(fx, fy) - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var d: = (Vector2(fx, fy) - (a + ab * t)).length_squared()
			if d <= distance:
				distance = d
				edge = lerpf(s[i], s[j], t) / 64.0
	return edge




func _indoors_under_roof() -> bool:
	if on_roof():
		return false
	var r: = roof_at(pos.x, - pos.y)
	return not is_nan(r) and r > jump_h + 0.05 and roofed_at(floori(pos.x), floori( - pos.y))





func up_by_roof() -> bool:
	if _roof_outside and jump_h > 0.05 and not _jump_indoors:
		return true
	if jump_h < 1.0 or (airborne and _jump_indoors):
		return false
	var r: = roof_at(pos.x, - pos.y)
	if is_nan(r):
		for d in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
			var near: = roof_at(pos.x + d.x, - pos.y + d.y)
			if not is_nan(near):
				r = near if is_nan(r) else minf(r, near)
	return not is_nan(r) and jump_h >= r - ROOF_MANTLE



func on_roof() -> bool:
	if perch <= 0.0 or airborne:
		return false
	var r: = roof_at(pos.x, - pos.y)
	return not is_nan(r) and absf(r - jump_h) < 0.3



func add_low_top(tx: int, ty: int, top: float) -> void :
	var key: = (tx * 16384 + ty) * 4
	_map_low_tops[key] = top * 64.0
	low_tops.put(key, top * 64.0)




func _load_shapes() -> void :
	_set_shapes.call_deferred(TileTable.shapes("res://assets/world/shapes.bin"))




func _set_shapes(tiles: TileTable) -> void :
	_bare_shapes = tiles.bare
	shape_tiles = tiles
	apply_rise(tu("rise", 4.0, "terrain"))



func face_point(east: float, north: float) -> void :
	var d: = Vector2(east - pos.x, north + pos.y)
	if d.length() < 0.05:
		return
	facing = atan2(d.x, - d.y)
	if character != null:
		character.rotation.y = facing



func look_to(east: float, north: float) -> void :
	var d: = Vector2(east - pos.x, north + pos.y)
	if d.length() < 0.05:
		return
	cam_yaw = atan2( - d.x, d.y)
	face_point(east, north)




func apply_rise(limit: float) -> void :
	for code in _bare_shapes:
		if code >= 2 and code < 254:
			_bare_shapes[code]["free"] = (code - 2) / 10.0 <= limit + 0.0001


func _load_tall() -> void :
	_set_tall_tops.call_deferred(TileTable.rows("res://assets/world/tops.bin", 827346772, TileTable.BYTE))


func _set_tall_tops(tops: TileTable) -> void :
	tall_tops = tops






func apply_door_flags(list: Array) -> void :
	for e in list:
		var tx: = int(e[0])
		var ty: = int(e[1])
		door_overrides[Vector3i(tx, ty, int(e[2]))] = int(e[3])
		var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), int(e[2]))
		if not regions.has(key):
			continue
		var fl: PackedInt32Array = regions[key]["flags"]
		var idx: = (tx - key.x * 64) * 64 + (ty - key.y * 64)
		fl[idx] = (fl[idx] & 16) | int(e[3])
		regions[key]["flags"] = fl


var tile_overrides: = {}
var door_overrides: = {}
var inst_base: = {}
var freed: = {}
var blocked: = {}
var wall_cut: = {}
const _FREE_NB: = [[1, 0, 8], [-1, 0, 2], [0, 1, 4], [0, -1, 1]]



func reapply_tiles(key: Vector3i) -> void :
	if (tile_overrides.is_empty() and door_overrides.is_empty()) or not regions.has(key):
		return
	var fl: PackedInt32Array = regions[key]["flags"]
	for t in door_overrides:
		if floori(t.x / 64.0) == key.x and floori(t.y / 64.0) == key.y and t.z == key.z:
			var i: int = (t.x - key.x * 64) * 64 + (t.y - key.y * 64)
			fl[i] = (fl[i] & 16) | int(door_overrides[t])
	for t in tile_overrides:
		if floori(t.x / 64.0) == key.x and floori(t.y / 64.0) == key.y and t.z == key.z:
			var j: int = (t.x - key.x * 64) * 64 + (t.y - key.y * 64)
			if int(inst_base.get(t, 0)) == -1:
				inst_base[t] = fl[j]
			if int(freed.get(t, 0)) == -1:
				freed[t] = fl[j]
			if int(blocked.get(t, 0)) == -1:
				blocked[t] = fl[j]
			fl[j] = int(tile_overrides[t])
	regions[key]["flags"] = fl
	if not freed.is_empty():
		for n in wall_cut.keys():
			if floori(n.x / 64.0) == key.x and floori(n.y / 64.0) == key.y and n.z == key.z:
				wall_cut.erase(n)
		for t in freed:
			if t.z == key.z and t.x >= key.x * 64 - 1 and t.x <= key.x * 64 + 64 and t.y >= key.y * 64 - 1 and t.y <= key.y * 64 + 64:
				_cut_walls(t, true)






func set_tiles(list: Array, inst: = false, free: = false) -> void :
	for e in list:
		var tx: = int(e[0])
		var ty: = int(e[1])
		var t: = Vector3i(tx, ty, int(e[2]))
		var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), int(e[2]))
		if inst and not inst_base.has(t):
			inst_base[t] = int(regions[key]["flags"][(tx - key.x * 64) * 64 + (ty - key.y * 64)]) if regions.has(key) else -1
		if free:
			var block: = int(e[3]) != 0
			var was: = -1
			if freed.has(t):
				was = int(freed[t])
				if block:
					freed.erase(t)
					_cut_walls(t, false)
			elif blocked.has(t):
				was = int(blocked[t])
				if not block:
					blocked.erase(t)
			elif regions.has(key):
				was = int(regions[key]["flags"][(tx - key.x * 64) * 64 + (ty - key.y * 64)])
			if block:
				blocked[t] = was
			else:
				freed[t] = was
		tile_overrides[t] = int(e[3])
		if regions.has(key):
			var fl: PackedInt32Array = regions[key]["flags"]
			fl[(tx - key.x * 64) * 64 + (ty - key.y * 64)] = int(e[3])
			regions[key]["flags"] = fl
		if free and int(e[3]) == 0:
			_cut_walls(t, true)



func unfree_tiles(list: Array) -> void :
	for e in list:
		var t: = Vector3i(int(e[0]), int(e[1]), int(e[2]))
		if not freed.has(t) and not blocked.has(t):
			continue
		var base: int = int(freed[t]) if freed.has(t) else int(blocked[t])
		if freed.has(t):
			_cut_walls(t, false)
		freed.erase(t)
		blocked.erase(t)
		tile_overrides.erase(t)
		var key: = Vector3i(floori(t.x / 64.0), floori(t.y / 64.0), t.z)
		if base < 0 or not regions.has(key):
			continue
		var fl: PackedInt32Array = regions[key]["flags"]
		fl[(t.x - key.x * 64) * 64 + (t.y - key.y * 64)] = base
		regions[key]["flags"] = fl



func _cut_walls(t: Vector3i, on: bool) -> void :
	for nb in _FREE_NB:
		var n: = Vector3i(t.x + int(nb[0]), t.y + int(nb[1]), t.z)
		var key: = Vector3i(floori(n.x / 64.0), floori(n.y / 64.0), n.z)
		if not regions.has(key):
			continue
		var bit: int = int(nb[2])
		var fl: PackedInt32Array = regions[key]["flags"]
		var i: int = (n.x - key.x * 64) * 64 + (n.y - key.y * 64)
		if on and fl[i] & bit:
			fl[i] &= ~ bit
			wall_cut[n] = int(wall_cut.get(n, 0)) | bit
		elif not on and int(wall_cut.get(n, 0)) & bit:
			fl[i] |= bit
			wall_cut[n] = int(wall_cut[n]) & ~ bit
			if int(wall_cut[n]) == 0:
				wall_cut.erase(n)
		regions[key]["flags"] = fl




func clear_instance_tiles() -> void :
	for t in inst_base:
		tile_overrides.erase(t)
		var base: int = int(inst_base[t])
		var key: = Vector3i(floori(t.x / 64.0), floori(t.y / 64.0), t.z)
		if base < 0 or not regions.has(key):
			continue
		var fl: PackedInt32Array = regions[key]["flags"]
		fl[(t.x - key.x * 64) * 64 + (t.y - key.y * 64)] = base
		regions[key]["flags"] = fl
	inst_base.clear()



func add_cam_through(rects: Array) -> void :
	for r in rects:
		for x in range(int(r[0]), int(r[2]) + 1):
			for y in range(int(r[1]), int(r[3]) + 1):
				cam_through[Vector2i(x, y)] = true


func _add_region(d: Dictionary) -> void :

	var fl: = PackedInt32Array(d["flags"])
	var hs: = PackedFloat32Array(d["heights"])
	var roof: = PackedByteArray(d.get("roof", []))
	var floors: = PackedByteArray(d.get("floor", []))
	regions[Vector3i(int(d["rx"]), int(d["ry"]), int(d.get("level", 0)))] = {"flags": fl, "heights": hs, "roof": roof, "floor": floors}




func tile_flags(tx: int, ty: int) -> int:

	var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), level)
	if not regions.has(key):
		return 16
	return regions[key]["flags"][(tx - key.x * 64) * 64 + (ty - key.y * 64)]



func map_blocked(tx: int, ty: int) -> bool:
	var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), level)
	var mb: PackedByteArray = regions.get(key, {}).get("mapblock", PackedByteArray())
	return not mb.is_empty() and mb[(tx - key.x * 64) * 64 + (ty - key.y * 64)] != 0



func covered_above() -> bool:
	var tx: = floori(pos.x)
	var ty: = floori( - pos.y)
	for lv in range(level + 1, 4):
		var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), lv)
		if not regions.has(key):
			continue
		var floors: PackedByteArray = regions[key]["floor"]
		var idx: = (tx - key.x * 64) * 64 + (ty - key.y * 64)
		if idx < floors.size() and floors[idx] != 0:
			return true
	return false



func roofed_at(tx: int, ty: int) -> bool:
	var rx: = floori(tx / 64.0)
	var ry: = floori(ty / 64.0)
	var here: = Vector3i(rx, ry, level)
	if not regions.has(here):
		return false
	var roof: PackedByteArray = regions[here]["roof"]
	var i: = (tx - rx * 64) * 64 + (ty - ry * 64)
	return i < roof.size() and roof[i] != 0






func covered_area(tx: int, ty: int, radius: = 60, eaves: = 2) -> Dictionary:
	var out: = {}
	if not roofed_at(tx, ty):
		return out
	var from: = Vector2i(tx, ty)
	var todo: Array[Vector2i] = [from]
	out[from] = true
	while not todo.is_empty():
		var t: Vector2i = todo.pop_back()
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = t + step
			if out.has(n) or absi(n.x - tx) > radius or absi(n.y - ty) > radius or not _roof_cover_at(n.x, n.y):
				continue
			out[n] = true
			todo.append(n)


	var own: = out.duplicate()
	for t in out:
		for dx in range( - eaves - 1, eaves + 2):
			for dy in range( - eaves - 1, eaves + 2):
				var n: Vector2i = t + Vector2i(dx, dy)
				if not own.has(n) and not _roof_cover_at(n.x, n.y) and _floor_above_at(n.x, n.y) and not _near_other(n, out, false):
					own[n] = true


	var ring: = {}
	for t in own:
		for dx in range( - eaves, eaves + 1):
			for dy in range( - eaves, eaves + 1):
				var n: Vector2i = t + Vector2i(dx, dy)
				if own.has(n) or ring.has(n) or _near_other(n, own):
					continue
				ring[n] = true
	own.merge(ring)
	return own




func _roof_cover_at(tx: int, ty: int) -> bool:
	var rx: = floori(tx / 64.0)
	var ry: = floori(ty / 64.0)
	var i: = (tx - rx * 64) * 64 + (ty - ry * 64)
	for lv in range(level, 4):
		var key: = Vector3i(rx, ry, lv)
		if regions.has(key):
			var roof: PackedByteArray = regions[key]["roof"]
			if i < roof.size() and roof[i] != 0:
				return true
	return false



func _floor_above_at(tx: int, ty: int) -> bool:
	var rx: = floori(tx / 64.0)
	var ry: = floori(ty / 64.0)
	var i: = (tx - rx * 64) * 64 + (ty - ry * 64)
	for lv in range(level + 1, 4):
		var key: = Vector3i(rx, ry, lv)
		if regions.has(key):
			var floors: PackedByteArray = regions[key]["floor"]
			if i < floors.size() and floors[i] != 0:
				return true
	return false



func _near_other(n: Vector2i, own: Dictionary, floors: = true) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var m: = n + Vector2i(dx, dy)
			if not own.has(m) and (_roof_cover_at(m.x, m.y) or (floors and _floor_above_at(m.x, m.y))):
				return true
	return false



func under_roof() -> bool:
	if up_by_roof():
		return false
	var tx: = floori(pos.x)
	var ty: = floori( - pos.y)
	var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), level)
	if not regions.has(key):
		return false
	var roof: PackedByteArray = regions[key]["roof"]
	var idx: = (tx - key.x * 64) * 64 + (ty - key.y * 64)
	return idx < roof.size() and roof[idx] != 0




const SNOW_SINK: = 0.06
func snow_sink(east: float, north: float, on_level: = -1) -> float:
	var gfx = preload("res://world_fx.gd").gfx
	var cover: float = gfx.snow_now() if gfx != null else 0.0
	if cover <= 0.0:
		return 0.0
	var tx: = floori(east)
	var ty: = floori(north)
	var lv: = level if on_level < 0 else on_level
	var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), lv)
	if not regions.has(key):
		return 0.0
	var roof: PackedByteArray = regions[key]["roof"]
	var idx: = (tx - key.x * 64) * 64 + (ty - key.y * 64)
	if (idx < roof.size() and roof[idx] != 0) or SwimWater.water(tx, ty, lv):
		return 0.0
	return SNOW_SINK * cover




func surface_at(east: float, north: float) -> float:
	var ground: = height_at(east, north)
	var frame: = Engine.get_process_frames()
	if frame != _surface_frame:
		_surface_frame = frame
		_surface_cache.clear()
	var ck: = Vector2i(roundi(east * 4.0), roundi(north * 4.0))
	if _surface_cache.has(ck):
		return maxf(ground, float(_surface_cache[ck]))
	var limit: = maxf(ground, position.y - fly_alt - hop_h) + 0.35
	var best: = -1000000000.0
	var cx: = floori(east)
	var cz: = floori(north)
	for tx in range(cx - 1, cx + 2):
		for tz in range(cz - 1, cz + 2):
			var sh: Variant = _collision_shape(tx, tz)
			if sh != null:
				best = maxf(best, _mesh_support_abs(sh, east, north, limit, ground - 0.05))
	_surface_cache[ck] = best
	return maxf(ground, best)


var _surface_frame: = -1
var _surface_cache: = {}




func height_at(east: float, north: float, on_level: = -1, mine: = true) -> float:
	if mine and swimming and on_level <= 0 and level == 0 and Vector2(east, north).distance_to(Vector2(pos.x, - pos.y)) < 1.5:
		var wet: = under_deck_h(east, north)
		if not is_nan(wet):
			return wet

	if mine and (sailing_driven or deck_boat != null) and not is_nan(sailing_height) and Vector2(east, north).distance_to(Vector2(pos.x, - pos.y)) < 1.5:
		return sailing_height
	var key: = Vector3i(floori(east / 64.0), floori(north / 64.0), level if on_level < 0 else on_level)
	if not regions.has(key):
		key.z = 0
		if not regions.has(key):
			return 0.0
	var hs: PackedFloat32Array = regions[key]["heights"]
	var lx: = clampf(east - key.x * 64, 0.0, 63.999)
	var ly: = clampf(north - key.y * 64, 0.0, 63.999)
	if _shore_tile(floori(east), floori(north), key.z):
		if SwimWater.water(floori(east), floori(north), key.z):
			var wx: = int(lx)
			var wy: = int(ly)
			var hw: = _water_heights(key, hs)
			var wet: = SwimWater.surface(hw[wx * 65 + wy], hw[(wx + 1) * 65 + wy], hw[wx * 65 + wy + 1], hw[(wx + 1) * 65 + wy + 1], lx - wx, ly - wy)
			if not is_nan(wet):
				return wet

		else:
			lx = floorf(lx) + 0.5
			ly = floorf(ly) + 0.5
	var x0: = int(lx)
	var y0: = int(ly)
	var fx: = lx - x0
	var fy: = ly - y0
	var h00: = hs[x0 * 65 + y0]
	var h10: = hs[(x0 + 1) * 65 + y0]
	var h01: = hs[x0 * 65 + y0 + 1]
	var h11: = hs[(x0 + 1) * 65 + y0 + 1]
	return (h00 * (1.0 - fx) + h10 * fx) * (1.0 - fy) + (h01 * (1.0 - fx) + h11 * fx) * fy


var _shore: = {}



func under_deck_h(east: float, north: float) -> float:
	var tx: = floori(east)
	var ty: = floori(north)
	if not SwimWater.under(tx, ty):
		return NAN
	var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), 0)
	var h0: PackedFloat32Array = regions.get(key, {}).get("h0", PackedFloat32Array())
	if h0.is_empty():
		return NAN
	var i: = (tx - key.x * 64) * 65 + (ty - key.y * 64)
	return minf(minf(h0[i], h0[i + 65]), minf(h0[i + 1], h0[i + 66]))



func _shore_tile(tx: int, ty: int, lv: int) -> bool:
	var k: = (tx * 16384 + ty) * 4 + lv
	var known: Variant = _shore.get(k)
	if known != null:
		return known
	var wet: = SwimWater.water(tx, ty, lv)
	var edge: = false
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if (dx != 0 or dy != 0) and SwimWater.water(tx + dx, ty + dy, lv) != wet:
				edge = true
	_shore[k] = edge
	return edge


var _body_outline_source_size: = -1
var _body_outline: = {}




func _static_shape(tx: int, ty: int) -> Variant:
	var base: Variant = shape_tiles.at((tx * 16384 + ty) * 4 + level)


	if base != null and bool(base.get("native", false)):
		base = null

	if base != null and not bool(base.get("native", false)) and ( not base["w"].is_empty() or not base["t"].is_empty()):
		return base
	var refined: Variant = _scenery_shapes.at(tx, ty, level)
	if refined != null and base != null:
		if not refined.has("own_free"):
			refined["own_free"] = refined["free"]
		refined["free"] = bool(refined["own_free"]) or bool(base["free"])
	if refined != null and ty >= UNDERGROUND and refined["free"] and not refined.has("rock") and regions.has(Vector3i(tx >> 6, ty >> 6, level)):
		refined["rock"] = _rock(refined, tx, ty)
		if refined["rock"]:
			refined["own_free"] = false
			refined["free"] = base != null and bool(base["free"])
	return refined if refined != null else base



const UNDERGROUND: = 6400
const CAVE_HOP: = JUMP_V * JUMP_V / (2.0 * GRAVITY) + 0.12


static func _cave(tx: int, ty: int) -> bool:
	return ty >= UNDERGROUND and not (tx >= 6656 and tx <= 6783 and ty >= 6656 and ty <= 6911)




static func _cox_pillar_plaza(tx: int, ty: int) -> bool:
	return tx >= 1216 and tx <= 1265 and ty >= 3541 and ty <= 3584



func _rock(sh: Dictionary, tx: int, ty: int) -> bool:
	if sh["t"].is_empty() or not _cave(tx, ty):
		return false
	for i in 3:
		for j in 3:
			var x: = tx + 0.1 + i * 0.4
			var z: = ty + 0.1 + j * 0.4
			if _mesh_support_abs(sh, x, z, INF, height_at(x, z, level) + CAVE_HOP) < -100000000.0:
				return false
	return true



func _climb(up: float, tx: int, ty: int) -> float:

	return CAVE_HOP if up > CAVE_HOP and _cave(tx, ty) and (tile_flags(tx, ty) != 0 or float(low_tops.at((tx * 16384 + ty) * 4 + level, 0)) / 64.0 > CAVE_HOP) else up





const TALL_WALLS_EDGES: = "2945,3820,S 2945,3820,W 2945,3821,N 2945,3821,W 2946,3818,S 2946,3818,W 2946,3819,W 2946,3822,W 2946,3823,N " + \
"2946,3823,W 2947,3818,S 2947,3823,N 2948,3816,S 2948,3816,W 2948,3817,W 2948,3824,W 2948,3825,N 2948,3825,W " + \
"2949,3816,S 2949,3825,N 2950,3815,S 2950,3815,W 2950,3826,N 2950,3826,W 2951,3815,E 2951,3815,S 2951,3826,N " + \
"2951,3826,E 2952,3816,S 2952,3825,N 2953,3816,E 2953,3816,S 2953,3817,E 2953,3824,E 2953,3825,N 2953,3825,E " + \
"2954,3818,S 2954,3823,N 2955,3818,S 2955,3823,N 2956,3818,S 2956,3823,N 2957,3818,S 2957,3823,N 2958,3818,E " + \
"2958,3818,S 2958,3819,E 2958,3822,E 2958,3823,N 2958,3823,E"
const TALL_BOTTOM: = 9.3
const TALL_TOP: = 15.9

const TALL_STAIRS: = "1667,3089,1668,3091 1639,3096,1640,3098"
const STAIR_BOTTOM: = -64.0
const STAIR_TOP: = 64.0
var _tall_walls: = {}

func _tall_walls_build() -> void :
	var out: = {}
	var tokens: Array = []
	for token in TALL_WALLS_EDGES.split(" ", false):
		tokens.append([token, TALL_BOTTOM, TALL_TOP])
	for r in TALL_STAIRS.split(" ", false):
		var q: = r.split(",")
		for x in range(int(q[0]), int(q[2]) + 1):
			tokens.append(["%d,%s,S" % [x, q[1]], STAIR_BOTTOM, STAIR_TOP])
			tokens.append(["%d,%s,N" % [x, q[3]], STAIR_BOTTOM, STAIR_TOP])
		for z in range(int(q[1]), int(q[3]) + 1):
			tokens.append(["%s,%d,W" % [q[0], z], STAIR_BOTTOM, STAIR_TOP])
			tokens.append(["%s,%d,E" % [q[2], z], STAIR_BOTTOM, STAIR_TOP])
	for tk in tokens:
		var p: = String(tk[0]).split(",")
		var x: = int(p[0])
		var z: = int(p[1])
		var v: Array
		match p[2]:
			"N": v = [x, z + 1, x + 1, z + 1, 0, 1]
			"S": v = [x, z, x + 1, z, 0, -1]
			"E": v = [x + 1, z, x + 1, z + 1, 1, 0]
			_: v = [x, z, x, z + 1, -1, 0]
		for tile in [Vector2i(x, z), Vector2i(x + int(v[4]), z + int(v[5]))]:
			if not out.has(tile):
				out[tile] = PackedFloat32Array()
			out[tile].append_array(PackedFloat32Array([v[0], v[1], v[2], v[3], tk[1], tk[2], v[4], v[5]]))
			out[tile].append_array(PackedFloat32Array([v[0], v[1], v[2], v[3], tk[1], tk[2], - v[4], - v[5]]))
	_tall_walls = out



func _collision_shape(tx: int, ty: int) -> Variant:
	var base: Variant = _collision_shape_base(tx, ty)
	if level != 0 or (tx < 2944 or tx > 2959 or ty < 3814 or ty > 3827) and (tx < 1638 or tx > 1669 or ty < 3088 or ty > 3099):
		return base
	if _tall_walls.is_empty():
		_tall_walls_build()
	var extra: Variant = _tall_walls.get(Vector2i(tx, ty))
	if extra == null:
		return base
	if base == null:
		return {"free": false, "w": extra, "t": PackedFloat32Array()}
	var merged: Dictionary = base.duplicate()
	var w: PackedFloat32Array = base["w"].duplicate()
	w.append_array(extra)
	merged["w"] = w
	return merged


func _collision_shape_base(tx: int, ty: int) -> Variant:
	if not tile_overrides.is_empty() and int(tile_overrides.get(Vector3i(tx, ty, level), -1)) == 0:
		return null
	if not blocked.is_empty() and blocked.has(Vector3i(tx, ty, level)):
		return null
	if level != 0 or tx < 2264 or tx > 2281 or ty < 4057 or ty > 4074 or npcs_ref == null or shape_tiles.is_empty():
		return _static_shape(tx, ty)
	var awake: = false
	for n in npcs_ref.npcs.values():
		if int(n["id"]) == 8061:
			awake = true
			break
	if not awake:
		return _static_shape(tx, ty)
	if _body_outline_source_size != shape_tiles.size():
		_body_outline = _square_body_outline(Rect2(2269.0, 4062.0, 7.0, 7.0))
		_body_outline_source_size = shape_tiles.size()
	return _body_outline.get(Vector2i(tx, ty), {"free": false, "w": PackedFloat32Array(), "t": PackedFloat32Array()})



func _square_body_outline(body: Rect2) -> Dictionary:
	var out: = {}
	for tx in range(2264, 2282):
		for ty in range(4057, 4075):
			var sh: Variant = shape_tiles.at((tx * 16384 + ty) * 4)
			if sh != null and sh["free"]:
				out[Vector2i(tx, ty)] = {"free": true, "w": PackedFloat32Array(), "t": PackedFloat32Array()}
	var a: = body.position
	var b: = body.end
	for side in [[Vector2(a.x, b.y), Vector2(a.x, a.y), Vector2(-1, 0)], [Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(1, 0)], 
			[Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(0, -1)], [Vector2(b.x, b.y), Vector2(a.x, b.y), Vector2(0, 1)]]:
		var from: Vector2 = side[0]
		var to: Vector2 = side[1]
		var normal: Vector2 = side[2]
		var n: = maxi(1, ceili(maxf(absf(to.x - from.x), absf(to.y - from.y))))
		for j in range(n):
			var p: = from.lerp(to, float(j) / n)
			var q: = from.lerp(to, float(j + 1) / n)
			var wall: = PackedFloat32Array([p.x, p.y, q.x, q.y, 0.0, 4.5, normal.x, normal.y])
			for x in range(floori(minf(p.x, q.x)), floori(maxf(p.x, q.x)) + 1):
				for y in range(floori(minf(p.y, q.y)), floori(maxf(p.y, q.y)) + 1):
					var entry: Dictionary = out.get(Vector2i(x, y), {"free": false, "w": PackedFloat32Array(), "t": PackedFloat32Array()})
					var w: PackedFloat32Array = entry["w"]
					w.append_array(wall)
					entry["w"] = w
					out[Vector2i(x, y)] = entry
	return out



func _open_air(tx: int, ty: int) -> bool:
	if level <= 0:
		return false
	var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), level)
	if not regions.has(key):
		return false
	var floors: PackedByteArray = regions[key]["floor"]
	var idx: = (tx - key.x * 64) * 64 + (ty - key.y * 64)
	return idx < floors.size() and floors[idx] == 0



func _deck(tx: int, ty: int) -> bool:
	var key: = Vector3i(floori(tx / 64.0), floori(ty / 64.0), 0)
	var deck: PackedByteArray = regions.get(key, {}).get("deck", PackedByteArray())
	return not deck.is_empty() and deck[(tx - key.x * 64) * 64 + (ty - key.y * 64)] != 0



func _above_roof_tile(east: float, north: float, tx: int, ty: int) -> bool:
	if jump_h <= 0.0:
		return false
	var sx: = clampf(east, tx + 0.001, tx + 0.999)
	var sy: = clampf(north, ty + 0.001, ty + 0.999)
	var roof: = roof_at(sx, sy)
	return not is_nan(roof) and roof > 0.0 and height_at(east, north) + jump_h + 0.02 >= height_at(sx, sy) + roof




func _deck_side(fl: int, tx: int, ty: int) -> int:
	if level != 0 or fl <= 0:
		return fl
	var deck: = _deck(tx, ty)
	for side in [[1, 0, 1], [2, 1, 0], [4, 0, -1], [8, -1, 0]]:
		if fl & side[0] and ( not _deck(tx + side[1], ty + side[2]) if deck else _deck(tx + side[1], ty + side[2])):
			fl &= ~ side[0]
	return fl


func _solids_near(east: float, north: float, reach: = 2, include_mesh: = true) -> Array:

	var out: = []
	var feet: = height_at(east, north) + jump_h
	var body_height: = 0.35 if swimming else BODY_H
	for b in extra_solids:
		if b.size() == 5 and jump_h > 0.0 and float(b[4]) <= jump_h + 0.02:
			continue
		if east > float(b[0]) - 4.0 and east < float(b[2]) + 4.0 and north > float(b[1]) - 4.0 and north < float(b[3]) + 4.0:
			out.append(b)
	if deck_boat != null:
		for b in deck_solids:
			if absf(float(b[0]) - east) < 4.0 and absf(float(b[1]) - north) < 4.0:
				out.append(b)
	var cx: = int(floor(east))
	var cy: = int(floor(north))
	for tx in range(cx - reach, cx + reach + 1):
		for ty in range(cy - reach, cy + reach + 1):
			if world_swimming_enabled and wild_fence != 0 and SwimWater.fenced(0, wild_fence, tx, ty, level) != 0:
				out.append([tx, ty, tx + 1, ty + 1])
				continue
			var hop: = _climb(jump_h, tx, ty)
			var sh: Variant = _collision_shape(tx, ty)
			if sh != null:
				if include_mesh:
					var mesh_feet: = feet - jump_h + hop
					for wall in CollisionIndex.walls(sh, mesh_feet):
						if wall[5] > mesh_feet + WALL_STEP and wall[4] < mesh_feet + body_height:
							if stairs.active.is_empty() or not stairs.clears_wall(PackedFloat32Array(wall), 0):
								out.append(wall)
				if sh["free"] and not tile_overrides.has(Vector3i(tx, ty, level)):
					continue
			var fl: = tile_flags(tx, ty)
			fl = stairs.tile_flags(tx, ty, level, fl)
			if world_swimming_enabled and regions.has(Vector3i(tx >> 6, ty >> 6, level)) and not tile_overrides.has(Vector3i(tx, ty, level)):
				fl = SwimWater.fenced(SwimWater.flags(fl, tx, ty, level), wild_fence, tx, ty, level)
				if jump_h > 0.0:
					fl = _deck_side(fl, tx, ty)
				if swimming and level == 0:
					fl = SwimWater.under_flags(fl, tx, ty, floori(pos.x), floori( - pos.y))
			if fl == 0:
				continue
			if low_hop and hop == jump_h and not tile_overrides.has(Vector3i(tx, ty, level)) and _above_roof_tile(east, north, tx, ty):
				continue
			var tall: float = float(tall_tops.at((tx * 16384 + ty) * 4 + level, 255))
			if low_hop and not tile_overrides.has(Vector3i(tx, ty, level)) and hop > 2.0 and tall < 255 and tall / 64.0 <= hop + 0.02:
				continue
			if low_hop and jump_h > 0.0 and float(low_tops.at((tx * 16384 + ty) * 4 + level, 9999)) / 64.0 <= hop + 0.02:
				continue
			if airborne and _open_air(tx, ty):
				continue
			if fl & 16:
				out.append([tx, ty, tx + 1, ty + 1])
				continue
			if fl & 1:
				out.append([tx, ty + 1 - WALL_HALF_THICKNESS, tx + 1, ty + 1 + WALL_HALF_THICKNESS])
			if fl & 4:
				out.append([tx, ty - WALL_HALF_THICKNESS, tx + 1, ty + WALL_HALF_THICKNESS])
			if fl & 2:
				out.append([tx + 1 - WALL_HALF_THICKNESS, ty, tx + 1 + WALL_HALF_THICKNESS, ty + 1])
			if fl & 8:
				out.append([tx - WALL_HALF_THICKNESS, ty, tx + WALL_HALF_THICKNESS, ty + 1])
	return out






const MOVE_STEP: = 0.15
var _near_solids: = []


func _move_clear(from: Vector2, to: Vector2) -> Vector2:
	var parts: = maxi(1, ceili(from.distance_to(to) / MOVE_STEP))
	var step: = (to - from) / parts
	var p: = from
	for _part in parts:
		var q: = _resolve(p.x + step.x, p.y + step.y)
		if _through(p, q, _near_solids):
			break
		if jump_h > 0.0 and _leaves_room(p, q):
			break
		p = q
	return p



func set_lair_room(msg: Dictionary) -> void :
	if not msg.has("b"):
		lair_room = {}
		return
	lair_room = {"x": int(msg["x"]), "y": int(msg["y"]), "w": int(msg["w"]), "h": int(msg["h"]), "l": int(msg["l"]), 
		"bits": Marshalls.base64_to_raw(String(msg["b"]))}


func _in_room(tx: int, ty: int) -> bool:
	var i: int = tx - int(lair_room["x"])
	var j: int = ty - int(lair_room["y"])
	var w: int = lair_room["w"]
	if i < 0 or j < 0 or i >= w or j >= int(lair_room["h"]):
		return false
	var n: = j * w + i
	var bits: PackedByteArray = lair_room["bits"]
	return n >> 3 < bits.size() and (bits[n >> 3] >> (n & 7)) & 1 == 1





func _leaves_room(a: Vector2, b: Vector2) -> bool:
	if lair_room.is_empty() or level != int(lair_room["l"]) or not _in_room(floori(a.x), floori(a.y)):
		return false
	for dx in [ - ROOM_BODY, ROOM_BODY]:
		for dy in [ - ROOM_BODY, ROOM_BODY]:
			var t: = Vector2i(floori(b.x + dx), floori(b.y + dy))
			if _in_room(t.x, t.y):
				continue
			var before: = false
			for ex in [ - ROOM_BODY, ROOM_BODY]:
				for ey in [ - ROOM_BODY, ROOM_BODY]:
					if floori(a.x + ex) == t.x and floori(a.y + ey) == t.y:
						before = true
			if not before:
				return true
	return false



static func _through(a: Vector2, b: Vector2, solids: Array) -> bool:
	var lo: = a.min(b)
	var hi: = a.max(b)
	for s in solids:
		if s.size() == 8:
			if hi.x < minf(s[0], s[2]) or lo.x > maxf(s[0], s[2]) or hi.y < minf(s[1], s[3]) or lo.y > maxf(s[1], s[3]):
				continue
			var o: = Vector2(s[0], s[1])
			var n: = Vector2(s[6], s[7])
			if (a - o).dot(n) >= 0.0 and (b - o).dot(n) < 0.0 and Geometry2D.segment_intersects_segment(a, b, o, Vector2(s[2], s[3])) != null:
				return true
		elif hi.x > s[0] and lo.x < s[2] and hi.y > s[1] and lo.y < s[3]:
			var r: = Rect2(s[0], s[1], s[2] - s[0], s[3] - s[1])
			if r.has_point(a):
				continue
			if r.has_point(b):
				return true
			var c: = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			for i in 4:
				if Geometry2D.segment_intersects_segment(a, b, c[i], c[(i + 1) % 4]) != null:
					return true
	return false


func _resolve(east: float, north: float) -> Vector2:
	if confine.size.x > 0.0 and confine.has_point(Vector2(pos.x, - pos.y)):

		east = clampf(east, confine.position.x + RADIUS, confine.end.x - RADIUS)
		north = clampf(north, confine.position.y + RADIUS, confine.end.y - RADIUS)
	var p: = Vector2(east, north)
	var solids: = _solids_near(east, north)
	_near_solids = solids
	for _iter in 4:
		var moved: = false
		for b in solids:
			if b.size() == 8:

				var ax: = float(b[0])
				var az: = float(b[1])


				if p.x < minf(ax, b[2]) - RADIUS or p.x > maxf(ax, b[2]) + RADIUS or p.y < minf(az, b[3]) - RADIUS or p.y > maxf(az, b[3]) + RADIUS:
					continue
				var sx: = float(b[2]) - ax
				var sz: = float(b[3]) - az
				var wnx: = float(b[6])
				var wnz: = float(b[7])
				if (p.x - ax) * wnx + (p.y - az) * wnz < -0.02:
					continue
				var len2: = sx * sx + sz * sz
				var u: = 0.0 if len2 < 1e-12 else clampf(((p.x - ax) * sx + (p.y - az) * sz) / len2, 0.0, 1.0)
				var wd: = p - Vector2(ax + u * sx, az + u * sz)
				var wl: = wd.length()
				if wl < RADIUS:
					if wl > 1e-05:
						p += wd / wl * (RADIUS - wl)
					else:
						p += Vector2(wnx, wnz) * RADIUS
					moved = true
				continue
			var bx0: float = b[0]
			var by0: float = b[1]
			var bx1: float = b[2]
			var by1: float = b[3]
			var nx: = clampf(p.x, bx0, bx1)
			var ny: = clampf(p.y, by0, by1)
			var delta: = p - Vector2(nx, ny)
			var dist: = delta.length()
			if dist < RADIUS:
				if dist > 1e-05:
					p += delta / dist * (RADIUS - dist)
				else:

					var d_left: float = p.x - bx0
					var d_right: float = bx1 - p.x
					var d_down: float = p.y - by0
					var d_up: float = by1 - p.y
					var m: = minf(minf(d_left, d_right), minf(d_down, d_up))
					if m == d_left:
						p.x = bx0 - RADIUS
					elif m == d_right:
						p.x = bx1 + RADIUS
					elif m == d_down:
						p.y = by0 - RADIUS
					else:
						p.y = by1 + RADIUS
				moved = true
		if not moved:
			break
	return p












func _col_label(i: int, text: String, at: Vector3, col: Color) -> void :
	while _col_labels.size() <= i:
		var l: = Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.pixel_size = 0.0036
		l.font_size = 30
		l.outline_size = 8
		l.shaded = false
		_col_view.add_child(l)
		_col_labels.append(l)
	var lab: Label3D = _col_labels[i]
	lab.visible = true
	lab.text = text
	lab.position = at
	lab.modulate = col



func on_colsnap(m: Dictionary) -> void :
	server_col = m
	server_col_at = Time.get_ticks_msec()



func note_fix(at: Vector2, dist: float) -> void :
	fix_count += 1
	last_fix = {"x": at.x, "y": at.y, "d": dist, "at": Time.get_ticks_msec()}


func _draw_colliders() -> void :
	if _col_view == null:
		_col_view = MeshInstance3D.new()
		_col_view.top_level = true
		_col_view.mesh = ImmediateMesh.new()
		var mat: = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_col_view.material_override = mat
		_col_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_col_view)
		_col_layer = CanvasLayer.new()
		_col_layer.layer = 100
		add_child(_col_layer)
		_col_hud = Label.new()
		_col_hud.position = Vector2(12, 96)
		_col_hud.add_theme_font_size_override("font_size", 13)
		_col_hud.add_theme_color_override("font_color", Color(0.85, 1.0, 1.0))
		_col_hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_col_hud.add_theme_constant_override("outline_size", 6)
		_col_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_col_layer.add_child(_col_hud)
	var east: = pos.x
	var north: = - pos.y
	var kept: = jump_h
	jump_h = 0.0
	var boxes: = _solids_near(east, north, 5)
	jump_h = kept
	var lines: = PackedVector3Array()
	var line_cols: = PackedColorArray()
	var tris: = PackedVector3Array()
	var tri_cols: = PackedColorArray()
	var line: = func(a: Vector3, b: Vector3, c: Color) -> void :
		lines.append(a)
		lines.append(b)
		line_cols.append(c)
		line_cols.append(c)
	var ref_h: = height_at(east, north)
	var corner: = func(x: float, n: float, up: float) -> Vector3:
		return Vector3(x, maxf(height_at(x, n), ref_h - 1.0) + up, - n)
	var label_i: = 0
	var client_touch: = PackedStringArray()
	for b in boxes:
		if b.size() == 8:

			var wy0: = float(b[4])
			var wy1: = float(b[5])
			var ax: = float(b[0])
			var az: = float(b[1])
			var bx2: = float(b[2])
			var bz2: = float(b[3])
			var nxw: = float(b[6])
			var nzw: = float(b[7])
			var blocks: = wy1 > ref_h + jump_h + WALL_STEP and wy0 < ref_h + jump_h + BODY_H
			var wtouch: = blocks and _box_dist(b, east, north) < RADIUS + 0.03 and (east - ax) * nxw + (north - az) * nzw >= -0.02
			var wcol: = Color(1.0, 1.0, 1.0) if wtouch else (Color(1.0, 0.45, 0.2) if blocks else Color(0.55, 0.5, 0.45))
			var w0: = Vector3(ax, wy0, - az)
			var w1: = Vector3(bx2, wy0, - bz2)
			var w2: = Vector3(bx2, wy1, - bz2)
			var w3: = Vector3(ax, wy1, - az)
			line.call(w0, w1, wcol)
			line.call(w3, w2, wcol)
			line.call(w0, w3, wcol)
			line.call(w1, w2, wcol)
			var mx: = (ax + bx2) * 0.5
			var mz: = (az + bz2) * 0.5
			var my: = (wy0 + wy1) * 0.5
			line.call(Vector3(mx, my, - mz), Vector3(mx + nxw * 0.3, my, - (mz + nzw * 0.3)), wcol)
			for q in [w0, w1, w2, w0, w2, w3]:
				tris.append(q)
				tri_cols.append(Color(wcol.r, wcol.g, wcol.b, 0.12))
			if wtouch:
				client_touch.append("wall (%.1f, %.1f) %.2f..%.2f" % [mx, mz, wy0, wy1])
			continue
		var x0: float = b[0]
		var n0: float = b[1]
		var x1: float = b[2]
		var n1: float = b[3]
		var cs: Array = [[x0, n0], [x1, n0], [x1, n1], [x0, n1]]
		var mid: = Vector2((x0 + x1) * 0.5, (n0 + n1) * 0.5)
		var real: = _box_top(b)
		var low: = real > 0.0
		var top: = real if low else 1.0
		var col: = Color(1.0, 0.25, 0.25)
		if low:
			col = Color(0.3, 1.0, 0.4) if real <= jump_h + 0.02 else Color(1.0, 0.7, 0.1)
		var tall: = _box_top(b, tall_tops)
		var tag: = ("invisible ledge %.2f" % real) if low and real < 0.1 else "%.2f" % real
		if not low:
			tag = "solid, height unknown" if tall <= 0.0 else ("tall 4+" if tall >= 3.9 else "tall %.2f" % tall)
			if tall > 0.0:
				top = minf(tall, 4.0)
		var dist_b: = _box_dist(b, east, north)
		var touching: = dist_b < RADIUS + 0.03
		if touching:
			client_touch.append("(%.1f, %.1f) %s%s" % [mid.x, mid.y, tag, "" if not low or real > jump_h + 0.02 else " (cleared)"])
			line.call(corner.call(x0, n0, top + 0.02), corner.call(x1, n1, top + 0.02), Color(1, 1, 1))
			line.call(corner.call(x1, n0, top + 0.02), corner.call(x0, n1, top + 0.02), Color(1, 1, 1))
		if dist_b < 3.5:
			_col_label(label_i, tag, corner.call(mid.x, mid.y, top + 0.15), col)
			label_i += 1
		for i in 4:
			var a: Array = cs[i]
			var c2: Array = cs[(i + 1) % 4]
			line.call(corner.call(a[0], a[1], 0.03), corner.call(c2[0], c2[1], 0.03), col)
			line.call(corner.call(a[0], a[1], top), corner.call(c2[0], c2[1], top), col)
			line.call(corner.call(a[0], a[1], 0.03), corner.call(a[0], a[1], top), col)
			var fill: = Color(col.r, col.g, col.b, 0.16)
			var p0: Vector3 = corner.call(a[0], a[1], 0.03)
			var p1: Vector3 = corner.call(c2[0], c2[1], 0.03)
			var p2: Vector3 = corner.call(c2[0], c2[1], top)
			var p3: Vector3 = corner.call(a[0], a[1], top)
			for q in [p0, p1, p2, p0, p2, p3]:
				tris.append(q)
				tri_cols.append(fill)

	var tcx: = floori(east)
	var tcz: = floori(north)
	for tx in range(tcx - 2, tcx + 3):
		for tz in range(tcz - 2, tcz + 3):
			var tsh: Variant = _collision_shape(tx, tz)
			if tsh == null:
				continue
			var tt: PackedFloat32Array = tsh["t"]
			var tcol: = Color(0.3, 0.9, 0.7)
			for i in range(0, tt.size(), 9):
				var t0: = Vector3(tt[i], tt[i + 2], - tt[i + 1])
				var t1: = Vector3(tt[i + 3], tt[i + 5], - tt[i + 4])
				var t2: = Vector3(tt[i + 6], tt[i + 8], - tt[i + 7])
				line.call(t0, t1, tcol)
				line.call(t1, t2, tcol)
				line.call(t2, t0, tcol)

	var ring: = func(cx: float, cz: float, r: float, up: float, c: Color) -> void :
		for i in 40:
			var a0: = TAU * i / 40.0
			var a1: = TAU * (i + 1) / 40.0
			line.call(corner.call(cx + cos(a0) * r, cz + sin(a0) * r, up), corner.call(cx + cos(a1) * r, cz + sin(a1) * r, up), c)
	var cyan: = Color(0.2, 0.95, 1.0)
	ring.call(east, north, RADIUS, 0.04, cyan)
	if jump_h > 0.0:
		ring.call(east, north, RADIUS, 0.04 + jump_h, cyan)
	line.call(corner.call(east, north, 0.04), corner.call(east, north, 1.0), cyan)
	var state: = "ground" if jump_h <= 0.0 else ("on top (%.2f)" % perch if perch > 0.0 and not airborne else "air")
	_col_label(label_i, "feet %.2f  %s" % [jump_h, state], corner.call(east, north, jump_h + 2.1), cyan)
	label_i += 1

	var age: = Time.get_ticks_msec() - server_col_at
	var fresh: = not server_col.is_empty() and age < 1500
	var server_touch: = PackedStringArray()
	var off: = -1.0
	if fresh:
		var sx: = float(server_col.get("x", 0.0))
		var sz: = float(server_col.get("y", 0.0))
		var sh: = float(server_col.get("jh", 0.0))
		off = Vector2(sx, sz).distance_to(Vector2(east, north))
		var red: = Color(1.0, 0.3, 0.3)
		ring.call(sx, sz, RADIUS, 0.1 + sh, red)
		line.call(corner.call(sx, sz, 0.1), corner.call(sx, sz, 1.4 + sh), red)
		line.call(corner.call(east, north, 0.5), corner.call(sx, sz, 0.5), Color(1, 1, 1))
		if off > 0.05:
			_col_label(label_i, "server (off %.2f)" % off, corner.call(sx, sz, sh + 1.6), red)
			label_i += 1
		for e in server_col.get("b", []):
			var tx: int = int(e[0])
			var tz: int = int(e[1])
			var dl: int = int(e[2])
			var edges: int = int(e[3])
			var src: String = str(e[4])
			var etop: float = float(e[5])
			var skip: bool = int(e[6]) == 1
			var touch: bool = int(e[7]) == 1
			var scol: = Color(1.0, 0.25, 1.0)
			if dl < 0:
				scol = Color(0.3, 0.5, 1.0)
			elif dl > 0:
				scol = Color(0.7, 0.35, 1.0)
			elif skip:
				scol = Color(0.3, 1.0, 0.4)
			var h: = etop if etop > 0.0 else 1.0
			if dl != 0:
				h = minf(h, 0.7)
			var segs: Array = []
			var pad: = 0.06
			if edges & 16:
				segs = [[tx + pad, tz + pad, tx + 1 - pad, tz + pad], [tx + 1 - pad, tz + pad, tx + 1 - pad, tz + 1 - pad], [tx + 1 - pad, tz + 1 - pad, tx + pad, tz + 1 - pad], [tx + pad, tz + 1 - pad, tx + pad, tz + pad]]
			else:
				if edges & 1:
					segs.append([tx, tz + 1.0 + 0.03, tx + 1.0, tz + 1.0 + 0.03])
				if edges & 4:
					segs.append([tx, tz - 0.03, tx + 1.0, tz - 0.03])
				if edges & 2:
					segs.append([tx + 1.0 + 0.03, tz, tx + 1.0 + 0.03, tz + 1.0])
				if edges & 8:
					segs.append([tx - 0.03, tz, tx - 0.03, tz + 1.0])
			for sg in segs:
				var up_h: = h if dl == 0 else 0.5
				line.call(corner.call(sg[0], sg[1], 0.06), corner.call(sg[2], sg[3], 0.06), scol)
				line.call(corner.call(sg[0], sg[1], up_h), corner.call(sg[2], sg[3], up_h), scol)
				line.call(corner.call(sg[0], sg[1], 0.06), corner.call(sg[0], sg[1], up_h), scol)
				if dl == 0:
					var q0: Vector3 = corner.call(sg[0], sg[1], 0.06)
					var q1: Vector3 = corner.call(sg[2], sg[3], 0.06)
					var q2: Vector3 = corner.call(sg[2], sg[3], up_h)
					var q3: Vector3 = corner.call(sg[0], sg[1], up_h)
					for q in [q0, q1, q2, q0, q2, q3]:
						tris.append(q)
						tri_cols.append(Color(scol.r, scol.g, scol.b, 0.1))
			if touch and dl == 0:
				server_touch.append("(%d, %d) %s%s" % [tx, tz, src, " top %.2f" % etop if etop > 0.0 else ""])
				line.call(corner.call(tx + 0.1, tz + 0.1, h + 0.04), corner.call(tx + 0.9, tz + 0.9, h + 0.04), Color(1, 1, 1))
				line.call(corner.call(tx + 0.9, tz + 0.1, h + 0.04), corner.call(tx + 0.1, tz + 0.9, h + 0.04), Color(1, 1, 1))
			if dl == 0 and Vector2(tx + 0.5, tz + 0.5).distance_to(Vector2(east, north)) < 3.0:
				_col_label(label_i, "S:" + src + (" %.2f" % etop if etop > 0.0 else "") + (" (jump clears)" if skip else ""), corner.call(tx + 0.5, tz + 0.5, h + 0.45), scol)
				label_i += 1
	if fresh:
		for o in server_col.get("o", []):
			var ocol: = Color(1.0, 0.25, 1.0)
			var oa: = Vector3(float(o[0]), float(o[4]), - float(o[1]))
			var ob: = Vector3(float(o[2]), float(o[4]), - float(o[3]))
			var oc: = Vector3(float(o[2]), float(o[5]), - float(o[3]))
			var od: = Vector3(float(o[0]), float(o[5]), - float(o[1]))
			line.call(od, oc, ocol)
			line.call(oa, od, ocol)
			line.call(ob, oc, ocol)
			if int(o[8]) == 1:
				server_touch.append("wall (%.1f, %.1f) %.2f..%.2f" % [(float(o[0]) + float(o[2])) * 0.5, (float(o[1]) + float(o[3])) * 0.5, float(o[4]), float(o[5])])
		for t in server_col.get("fr", []):
			var fcol: = Color(0.4, 0.95, 0.95)
			var fx0: = float(t[0])
			var fz0: = float(t[1])
			for sg in [[0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0], [1.0, 1.0, 0.0, 1.0], [0.0, 1.0, 0.0, 0.0]]:
				line.call(corner.call(fx0 + float(sg[0]), fz0 + float(sg[1]), 0.12), corner.call(fx0 + float(sg[2]), fz0 + float(sg[3]), 0.12), fcol)
			if Vector2(fx0 + 0.5, fz0 + 0.5).distance_to(Vector2(east, north)) < 2.0:
				_col_label(label_i, "S:free", corner.call(fx0 + 0.5, fz0 + 0.5, 0.4), fcol)
				label_i += 1
	if not last_fix.is_empty() and Time.get_ticks_msec() - int(last_fix["at"]) < 5000:
		var fx: = float(last_fix["x"])
		var fz: = float(last_fix["y"])
		ring.call(fx, fz, 0.45, 0.15, Color(1.0, 0.55, 0.1))
		line.call(corner.call(fx, fz, 0.1), corner.call(fx, fz, 2.0), Color(1.0, 0.55, 0.1))
		_col_label(label_i, "FIX: moved me %.1f tiles" % float(last_fix["d"]), corner.call(fx, fz, 2.2), Color(1.0, 0.55, 0.1))
		label_i += 1
	for i in range(label_i, _col_labels.size()):
		_col_labels[i].visible = false
	if confine.size.x > 0.0:
		var cr: = [[confine.position.x, confine.position.y], [confine.end.x, confine.position.y], [confine.end.x, confine.end.y], [confine.position.x, confine.end.y]]
		for i in 4:
			var a: Array = cr[i]
			var c2: Array = cr[(i + 1) % 4]
			line.call(corner.call(a[0], a[1], 0.08), corner.call(c2[0], c2[1], 0.08), Color(1.0, 0.95, 0.2))
	var im: = _col_view.mesh as ImmediateMesh
	im.clear_surfaces()
	if lines.size() > 0:
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		for i in lines.size():
			im.surface_set_color(line_cols[i])
			im.surface_add_vertex(lines[i])
		im.surface_end()
	if tris.size() > 0:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in tris.size():
			im.surface_set_color(tri_cols[i])
			im.surface_add_vertex(tris[i])
		im.surface_end()

	var txt: = PackedStringArray()
	txt.append("COLLIDERS   (client: cyan ring, amber / red / green boxes   server: red ring, magenta tiles)")
	txt.append("CLIENT  at %.2f, %.2f  level %d  feet %.2f  %s" % [east, north, level, jump_h, state])
	if fresh:
		txt.append("SERVER  at %.2f, %.2f  level %d  feet %.2f  %s   off by %.2f tiles   (%d ms old)" % [float(server_col.get("x", 0.0)), float(server_col.get("y", 0.0)), int(server_col.get("lv", 0)), float(server_col.get("jh", 0.0)), "standing" if int(server_col.get("st", 0)) == 1 else "-", off, age])
	else:
		txt.append("SERVER  no answer yet (the view needs an admin account)")
	var fix_line: = "none yet"
	if not last_fix.is_empty():
		fix_line = "%.1f s ago, moved me %.2f tiles to %.1f, %.1f" % [(Time.get_ticks_msec() - int(last_fix["at"])) / 1000.0, float(last_fix["d"]), float(last_fix["x"]), float(last_fix["y"])]
	txt.append("FIXES   %d snaps back so far; last: %s" % [fix_count, fix_line])
	txt.append("CLIENT touching: " + (", ".join(client_touch) if client_touch.size() > 0 else "nothing"))
	txt.append("SERVER touching: " + (", ".join(server_touch) if server_touch.size() > 0 else "nothing"))
	_col_hud.text = "\n".join(txt)




var middle_mouse_camera: = false:
	set(value):
		middle_mouse_camera = value
		_end_middle_look()
		if value:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
var free_camera: = false
var _middle_look: = false
var _middle_down: = false
var _middle_pressed_at: = 0
const MIDDLE_LOOK_HOLD_MS: = 50
var _middle_position: = Vector2.ZERO
var _middle_was_captured: = false


func _end_middle_look(restore_capture: = false) -> void :
	_middle_down = false
	if not _middle_look:
		return
	_middle_look = false
	if restore_capture and _middle_was_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_viewport().warp_mouse(_middle_position.clamp(Vector2.ZERO, get_viewport().get_visible_rect().size - Vector2.ONE))


func _notification(what: int) -> void :
	if what == NOTIFICATION_PREDELETE:
		_scenery_shapes.close()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_end_middle_look()


func set_free_camera(enabled: bool) -> void :
	free_camera = enabled
	if not enabled:
		return
	_end_middle_look()
	_key_look_held.clear()
	attack_down = false
	attack_held = false
	combo_buffered = false
	heavy_buffered = false
	spec_pending = 0.0
	_cancel_charge()
	set_block(false)
	_update_sprint(false, 0.0)
	if character != null:
		character.set_first_person_view(false)


func _input(event: InputEvent) -> void :
	if free_camera:
		return
	if _middle_down and event is InputEventKey and event.pressed and Binds.needs_ui(event):
		_end_middle_look()

	if _middle_down and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		var tap: = not _middle_look and Time.get_ticks_msec() - _middle_pressed_at < MIDDLE_LOOK_HOLD_MS
		_end_middle_look(true)
		if tap:
			var press: = event.duplicate() as InputEventMouseButton
			press.pressed = true
			_action_input(press)
			_action_input(event)
			if Binds.interface_event(press) and get_parent().get("keys") != null:
				get_parent().keys.handle(press)
		get_viewport().set_input_as_handled()
		return


	if (event is InputEventKey or event is InputEventMouseButton) and not event.pressed and not _key_look_held.is_empty():
		for a in KEY_LOOK:
			if Binds.is_event(event, a):
				_key_look_held.erase(a)




const KEY_LOOK: = ["cam_left", "cam_right", "cam_up", "cam_down"]
const KEY_LOOK_YAW: = 2.2
const KEY_LOOK_PITCH: = 1.3
var _key_look_held: = {}


func _key_look(delta: float) -> void :
	if _key_look_held.is_empty():
		return
	if not get_window().has_focus() or watching:
		_key_look_held.clear()
		return
	if _key_look_held.has("cam_left"): cam_yaw += KEY_LOOK_YAW * delta
	if _key_look_held.has("cam_right"): cam_yaw -= KEY_LOOK_YAW * delta
	var p: = 0.0
	if _key_look_held.has("cam_up"): p += 1.0
	if _key_look_held.has("cam_down"): p -= 1.0
	if p != 0.0:
		cam_pitch = clampf(cam_pitch + p * KEY_LOOK_PITCH * delta, -1.45 if cam_style == 2 else cam_pitch_min, 1.45 if cam_style == 2 else 1.25)


func _unhandled_input(event: InputEvent) -> void :
	if deck_boat != null and is_instance_valid(deck_boat) and not sailing_driven:

		var r: = deck_boat.rotation.y
		var world_pos: = pos
		pos = deck_pos
		cam_yaw -= r
		_deck_swap = true
		_unhandled_input_body(event)
		_deck_swap = false
		cam_yaw += r
		deck_pos = pos
		pos = world_pos
		return
	_unhandled_input_body(event)


func _unhandled_input_body(event: InputEvent) -> void :
	if free_camera:
		return
	if middle_mouse_camera and not touch_play and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_middle_position = get_viewport().get_mouse_position()
			_middle_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			_middle_down = true
			_middle_pressed_at = Time.get_ticks_msec()
		get_viewport().set_input_as_handled()
		return
	if (event is InputEventKey or event is InputEventMouseButton) and not event.is_echo():
		for a in KEY_LOOK:
			if Binds.is_event(event, a):
				if event.pressed:
					_key_look_held[a] = true
				else:
					_key_look_held.erase(a)
	if event is InputEventMouseMotion:
		if middle_mouse_camera and _middle_down and not _middle_look and Time.get_ticks_msec() - _middle_pressed_at >= MIDDLE_LOOK_HOLD_MS:
			_middle_look = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			cam_yaw -= event.relative.x * sensitivity
			cam_pitch = clampf(cam_pitch + event.relative.y * sensitivity, -1.45 if cam_style == 2 else cam_pitch_min, 1.45 if cam_style == 2 else 1.25)
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and Binds.esc_free():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if not (event is InputEventKey or event is InputEventMouseButton) or (event is InputEventKey and event.echo):
		return
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and Binds.interface_event(event):
		return

	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and event.device != TouchControls.TOUCH_DEVICE and not middle_mouse_camera:

		var wheel: bool = event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
		if event.pressed and not wheel and not touch_play and not hold_mouse_free:

			if OS.has_feature("web") and get_parent().get("keys") != null:
				get_parent().keys.capture_camera()
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if Binds.is_event(event, "zoom_in") or Binds.is_event(event, "zoom_out"):
		if event.pressed:
			if fly_mode:
				fly_speed = clampf(fly_speed * (1.25 if Binds.is_event(event, "zoom_in") else 0.8), 0.25, 200.0)
				get_viewport().set_input_as_handled()
			else:
				_zoom_camera(Binds.is_event(event, "zoom_in"))
		return
	_action_input(event)


func _action_input(event: InputEvent) -> void :
	if watching or sailing_driven or race_speed >= 0.0 or sky != null:
		if race_speed > 0.0 and Binds.is_event(event, "jump") and event.pressed:
			try_jump()
		return

	if event.is_pressed() and ["attack", "forward", "back", "left", "right"].any( func(a): return Binds.is_event(event, a)):
		_afk_restart()

	if Binds.is_event(event, "block"):
		set_block(event.pressed)
	elif Binds.is_event(event, "special"):
		if event.pressed:
			use_special()
	elif Binds.is_event(event, "attack"):
		if _prof_on() and not spec_armed and not airborne and not _prof_charges():

			attack_down = event.pressed
			if event.pressed:
				attack_hold = 0.0
				heavy_sent = false
				try_attack()
		elif heavy and combat_mode == 0 and not spec_armed and not airborne:
			if event.pressed and ( not peaceful or training_dummy_near):
				charge_down = true
				charge_hold = 0.0
			else:
				_charge_release()
		elif event.pressed:
			attack_held = true
			try_attack()
		else:
			attack_held = false
	elif Binds.is_event(event, "jump"):
		if event.pressed:
			try_jump()
	elif Binds.is_event(event, "lock_on"):
		if event.pressed:
			toggle_lock()
	elif Binds.is_event(event, "cycle_target"):
		if event.pressed:
			if lock_key != null:
				_cycle_lock(1)
			else:
				toggle_lock()
	elif Binds.is_event(event, "auto_attack"):
		if event.pressed:
			toggle_auto_lock()
	elif Binds.is_event(event, "dodge"):
		if event.pressed:
			try_dash()




func touch_action(action: String, pressed: bool) -> void :
	var c: = Binds.code(action)
	if c == 0:
		return
	if pressed:
		Binds.touch_held[action] = true
	else:
		Binds.touch_held.erase(action)
	var ev: InputEvent
	if c > 0:
		var k: = InputEventKey.new()
		k.physical_keycode = c as Key
		ev = k
	else:
		var b: = InputEventMouseButton.new()
		b.button_index = - c as MouseButton
		ev = b
	ev.pressed = pressed
	ev.device = TouchControls.TOUCH_DEVICE
	_unhandled_input_body(ev)



func running_for_inventory() -> bool:
	return sprinting or ((last_moving or _input_vector().length_squared() > 0.0001) and not swimming and not (Binds.down("walk") != walk_mode))


func _input_vector(turn_only: = false) -> Vector2:
	if free_camera or race_speed == 0.0:
		return Vector2.ZERO
	if watching:
		return Vector2.ZERO
	if held:
		if click_walk != null and click_walk.active():
			click_walk.cancel()
		return Vector2.ZERO
	if frozen_left > 0.0 and not turn_only:
		return Vector2.ZERO
	if use_synthetic:
		return synthetic_input
	var v: = Vector2.ZERO

	var typing: bool = get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit
	if not typing:
		if Binds.down("forward"): v.y += 1.0
		if Binds.down("back"): v.y -= 1.0
		if Binds.down("right"): v.x += 1.0
		if Binds.down("left"): v.x -= 1.0
	retaliation.player = self
	if v != Vector2.ZERO:
		retaliation.cancel(true)
	if click_walk != null and click_walk.active():
		retaliation.cancel(true)
		if v != Vector2.ZERO:
			click_walk.cancel()
		else:
			return click_walk.steer(cam_yaw)
	if v == Vector2.ZERO:
		return retaliation.input
	return v


func _process(delta: float) -> void :
	_scenery_shapes.prefetch(pos.x, - pos.y)
	if middle_mouse_camera and not touch_play:
		if _middle_look and ( not get_window().has_focus() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
			_end_middle_look()
	if not free_camera:
		_key_look(delta)
	if sky != null:
		var t0: = Time.get_ticks_usec()
		sky.drive(self, delta)
		preload("res://chunk_audit.gd").add("fall", t0)
		return
	if deck_boat != null and not is_instance_valid(deck_boat):
		deck_boat = null
	if deck_boat != null and not sailing_driven and race_speed < 0.0 and character != null:
		_process_deck(delta)
		return
	_process_walk(delta)



func enter_deck(boat: Node3D, centre: Vector2, at: Vector2, face: float) -> void :
	if deck_boat == null:
		_deck_saved_cam_collide = cam_collide
		cam_collide = false
	deck_boat = boat
	deck_centre = centre
	deck_pos = at
	facing = face
	_deck_rot_prev = boat.rotation.y
	jump_h = 0.0
	dash_left = 0.0


func leave_deck() -> void :
	if deck_boat == null:
		return
	deck_boat = null
	cam_collide = _deck_saved_cam_collide
	facing = facing + _deck_rot_prev



func deck_fix(at: Vector2) -> void :
	deck_pos = at



func _world_facing() -> float:
	return facing + (deck_boat.rotation.y if deck_boat != null and is_instance_valid(deck_boat) else 0.0)



func _world_vec(v: Vector3) -> Vector3:
	if deck_boat != null and is_instance_valid(deck_boat):
		return Basis(Vector3.UP, deck_boat.rotation.y) * v
	return v



func net_pose() -> Array:
	if deck_boat != null:
		return [deck_pos.x, - deck_pos.y, PI - facing]
	return [pos.x, - pos.y, PI - facing]




func _process_deck(delta: float) -> void :
	var r: = deck_boat.rotation.y
	var world_cam: = cam_yaw + angle_difference(_deck_rot_prev, r)
	_deck_rot_prev = r
	pos = deck_pos
	cam_yaw = world_cam - r
	_deck_swap = true
	_process_walk(delta)
	_deck_swap = false
	deck_pos = pos
	cam_yaw = cam_yaw + r
	var rel: = Vector2(deck_pos.x - deck_centre.x, deck_pos.y + deck_centre.y)
	pos = Vector2(deck_boat.position.x + rel.x * cos(r) + rel.y * sin(r), deck_boat.position.z - rel.x * sin(r) + rel.y * cos(r))
	_apply_transform()
	_update_camera()


var stairs: = preload("res://stair_surface.gd").new()

func _process_walk(delta: float) -> void :
	if race_speed >= 0.0 and character != null:
		_process_race(delta)
		return
	if sailing_driven:
		pos = pos.lerp(sailing_target + sailing_lead, 1.0 - exp(-8.0 * delta))
		facing = lerp_angle(facing, sailing_yaw, 1.0 - exp(-8.0 * delta))
		jump_h = 0.0
		dash_left = 0.0
		roll_u = -1.0
		hop_h = 0.0
		cross_lift = 0.0
		if character != null:
			_sync_gather_tool()
			if wear_requests.size() > 0 and Engine.get_process_frames() % 30 == 0:
				_check_wear_requests()
			var steering: = gather_anim if gather_anim != "" else gather_srv
			if sailing_walking:
				character.play(_anim(walk_anim, "walk"), 1.0)
			elif steering != "" and character.has_anim(steering):
				if not character.is_busy():
					character.play(steering, 1.0)
			else:
				character.play(_anim(stand_anim, "ready"), 1.0)
		_apply_transform()
		_update_camera()
		return
	if show_colliders:
		_draw_colliders()
	if attack_down:
		attack_hold += delta
		var hold_at: = tu("hold", 0.16, "profiles")
		if prof_cur != "" and swing_left > 0.0:
			hold_at = minf(hold_at, maxf(swing_windup * 0.85, 0.06))
		if not heavy_sent and attack_hold >= hold_at:
			heavy_sent = true
			_prof_heavy()

	hop_h = 0.0
	if hop_top > 0.0 and swing_left > 0.0 and prof_cur != "":
		var hu: = (swing_total - swing_left - hop_from) / maxf(hop_to - hop_from, 0.05)
		if hu > 0.0 and hu < 1.0:
			hop_h = hop_top * 4.0 * hu * (1.0 - hu)
	elif swing_left <= 0.0:
		hop_top = 0.0
	dash_ago = 0.0 if dash_left > 0.0 else minf(dash_ago + delta, 60.0)
	interrupt_left = maxf(interrupt_left - delta, 0.0)
	cast_block_left = maxf(cast_block_left - delta, 0.0)


	var pace: = (pos - run_pos).length() / maxf(delta, 0.001)
	run_pos = pos
	if dash_left > 0.0 or swing_left > 0.0 or fly_mode:
		run_for = 0.0
	elif pace > RUN_PACE and sprinting:
		run_for = minf(run_for + delta, 60.0)
		run_slow = 0.0
	else:
		run_slow += delta
		if run_slow > 0.2:
			run_for = 0.0
	if swing_rate_at >= 0.0 and prof_cur != "" and swing_left > 0.0 and swing_total - swing_left >= swing_rate_at:
		swing_rate_at = -1.0
		if character != null:
			character.speed = swing_rate2
	if heavy_buffered and (swing_left <= 0.0 or swing_total - swing_left >= swing_branch_at):
		heavy_buffered = false
		if _prof_on() and not _prof_pick(true).is_empty():
			_prof_start(_prof_pick(true), false)
	if charge_down:
		charge_hold += delta
		if not charging and charge_hold >= CHARGE_TAP and _can_charge():
			if _prof_on() and str(_prof_pick(true).get("from", "")) == "run":
				charge_down = false
				_prof_start(_prof_pick(true), false)
			else:
				_begin_charge()
	if charging:
		_step_charge(delta)
	_instant_cd = maxf(_instant_cd - delta, 0.0)
	var want_mark: = spec_queued and not dead
	if want_mark != _spec_mark_on:
		_spec_mark_on = want_mark
		FX.spec_mark(self, want_mark)
	frozen_left = maxf(frozen_left - delta, 0.0)
	stun_left = maxf(stun_left - delta, 0.0)
	if cross_left > 0.0:
		_step_cross(delta)
		return
	if spec_pending > 0.0:
		spec_pending -= delta

		if spec_armed and (swing_left <= 0.0 or _spec_cuts()) and dash_left <= 0.0 and not blocking:
			spec_pending = 0.0
			try_attack()
	var was_swinging: = swing_left > 0.0
	swing_left = maxf(swing_left - delta, 0.0)
	if swing_left > 0.0:
		combo_clock = 0.0
	else:
		combo_clock += delta
		if was_swinging and combo_buffered:
			combo_buffered = false
			try_attack(true)
		elif hold_fire and combat_mode == 1 and attack_held and Binds.down("attack") and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or touch_play or middle_mouse_camera) and not spec_armed:
			try_attack()

	if swing_left <= 0.0 and not tail_plan.is_empty() and not dead:
		_start_tail()
	_step_lock(delta)
	var pvp_slot: = -1 - int(lock_key) if lock_key != null and int(lock_key) < 0 else -1
	if pvp_slot != pvp_target_sent:
		pvp_target_sent = pvp_slot
		pvp_target_changed.emit(pvp_slot)
	var npc_key: = int(lock_key) if lock_key != null and int(lock_key) >= 0 else -1
	if npc_key != npc_target_sent:
		npc_target_sent = npc_key
		npc_target_changed.emit(npc_key)
	_step_jump(delta)
	_step_lunge(delta)
	_step_dash(delta)
	face_hold = maxf(face_hold - delta, 0.0)
	if fly_mode and not free_camera and not ((get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit)):
		var lift: = 0.0
		if Binds.down("jump"): lift += 1.0
		if Binds.down("dodge"): lift -= 1.0
		fly_alt = clampf(fly_alt + lift * fly_speed * 0.6 * delta, 0.0, 400.0)
	elif not fly_mode:
		fly_alt = 0.0
	_sync_gather_tool()
	if wear_requests.size() > 0 and Engine.get_process_frames() % 30 == 0:
		_check_wear_requests()
	if auto_attack:
		try_attack(true)
	_step_auto_lock()
	_input_vector()
	retaliation.player = self
	retaliation.input = retaliation.step(cam_yaw)
	var input: = _input_vector()
	if frozen_left > 0.0 and not dead and dash_left <= 0.0:
		_turn_bound_input(_input_vector(true), delta)
	last_move_input = input
	if dead or dash_left > 0.0:
		input = Vector2.ZERO
	block_lock = maxf(block_lock - delta, 0.0)
	exhausted_left = maxf(exhausted_left - delta, 0.0)
	eat_left = maxf(eat_left - delta, 0.0)
	stam_hold = maxf(stam_hold - delta, 0.0)
	stam_stale += delta
	if stam_stale > 0.5:
		stamina = minf(100.0, stamina + 28.0 * delta)
	if blocking and (dead or airborne or block_lock > 0.0 or exhausted_left > 0.0 or eat_left > 0.0):
		set_block(false)
	var moving: = input.length() > 0.01

	if tail_clip != "":
		if character.current != tail_clip or not character.is_busy():
			tail_clip = ""
		elif dash_left > 0.0 or blocking or (moving and tail_walk_left <= 0.0):
			character.release()
			tail_clip = ""
		elif moving:
			tail_walk_left -= delta
	last_moving = moving
	var legs: = ""
	var legs_rate: = 1.0
	var walking: = requested_walking()
	_update_sprint(moving and not walking, delta)
	if moving:
		input = input.normalized()

		var fwd: = Vector2( - sin(cam_yaw), cos(cam_yaw))
		var right: = Vector2(cos(cam_yaw), sin(cam_yaw))
		var dir: = fwd * input.y + right * input.x

		var speed: = ground_multiplier * (WALK_SPEED if walking else RUN_SPEED) * clampf(tu("move", 1.0), 0.3, 2.0) * clampf(mount_speed, 1.0, 2.0)
		if swing_left > 0.0:
			if combat_mode == 2:
				if swing_total - swing_left <= cast_windup:
					speed *= clampf(tu("expmove" if cast_tot > 0.0 else "move", 0.3, "magic"), 0.0, 1.5)
			else:
				speed *= clampf(tu("move", 0.45, prof_cur), 0.0, 1.5) if prof_cur != "" else clampf(tu("swingmove", SWING_MOVE_FACTOR), 0.0, 1.5)
		if blocking:
			speed *= clampf(tu("blockmove", BLOCK_MOVE_FACTOR), 0.0, 1.5)
		if charging:
			speed *= 0.3
		if sprinting:
			speed *= 1.0 + (clampf(tu("speed", 1.35, "sprint"), 1.0, 2.5) - 1.0) * clampf(tu("sprintx", 1.0), 0.0, 1.0)
			speed *= clampf(mount_sprint, 1.0, 2.0)
		var lock_clip: = _lock_gait(dir)
		if lock_clip != "":
			speed *= LOCK_BACK if lock_clip == "back" else LOCK_SIDE
		if exhausted_left > 0.0 and not peaceful:
			speed *= clampf(tu("walk", 0.5, "stam"), 0.2, 1.0)
		if fly_mode:
			speed = fly_speed * (2.5 if Binds.down("sprint") else 1.0)
		var step: = dir.normalized() * speed * delta
		_leave_seat()
		var p: = Vector2(pos.x, - pos.y)

		if stairs.active.is_empty() and sprinting and not airborne and perch <= 0.0 and Time.get_ticks_msec() >= vault_ready_at and vault_ahead(p, dir.normalized(), 0.6):
			vault_ready_at = Time.get_ticks_msec() + 500
			try_jump()

		if fly_mode:
			p += step
		else:
			var wanted: = stairs.move(self, p, p + step)
			p = _move_clear(p, Vector2(wanted.x, p.y))
			p = _move_clear(p, Vector2(p.x, wanted.y))
		pos = Vector2(p.x, - p.y)
		if world_swimming_enabled:
			swimming = _world_swimming_at(p.x, p.y)
		var target_yaw: = atan2(dir.x, - dir.y)
		if blocking or first_person_active():
			facing = lerp_angle(facing, atan2( - sin(cam_yaw), - cos(cam_yaw)), clampf(TURN_RATE * delta, 0.0, 1.0))
		elif face_hold <= 0.0 and not _lock_turns():
			facing = lerp_angle(facing, target_yaw, clampf(TURN_RATE * delta, 0.0, 1.0))
		gather_anim = ""
		emote_loop = ""
		if character.is_busy() and not dead and swing_left <= 0.0 and character.current_is_emote:
			character.release()
		if blocking:
			character.play(_anim("u_idle_shield_loop", "ready"), 1.0)
		elif lock_clip != "" and not swimming:
			character.play(lock_clip, clampf(speed / 1.67, 0.7, LOCK_SIDE_RATE if lock_clip != "back" else 2.6))
		else:
			character.play(_swim_clip("walk") if swimming or falling else _anim(walk_anim if walking else run_anim, "walk" if walking else "run"), clampf(tu("speed", 1.35, "sprint"), 1.0, 2.5) if sprinting and not swimming else 1.0)
			if (swing_left > 0.0 and combat_mode == 1) or tail_clip != "":
				legs = _anim(walk_anim, "walk")
				legs_rate = clampf(speed / 1.67, 0.5, 1.5)
	elif swimming:

		character.play(_swim_clip(_anim("a773", "ready")), 1.0)
	elif (gather_anim != "" or gather_srv != "") and swing_left <= 0.0:
		character.play(gather_anim if gather_anim != "" else gather_srv, 1.0)
	elif emote_loop != "" and swing_left <= 0.0:
		character.play_loop(emote_loop, emote_step)
	elif blocking:
		facing = lerp_angle(facing, atan2( - sin(cam_yaw), - cos(cam_yaw)), clampf(TURN_RATE * _turn_scale() * delta, 0.0, 1.0))
		character.play(_anim("u_idle_shield_loop", "ready"), 1.0)
	else:
		character.play(_anim(stand_anim, "ready"), 1.0)
	character.set_legs(legs, legs_rate)
	character.seat_clip = emote_loop if seat_from != Vector2.INF else ""
	_apply_transform()
	_update_camera()



func start_cross(m: Dictionary) -> void :
	if bool(m.get("cancel", false)):
		cross_left = 0.0
		cross_lift = 0.0
		cross_lift_to = 0.0
		if character != null:
			character.release()
		return
	if dead or character == null:
		return
	if m.has("sx"):
		pos = Vector2(float(m["sx"]), - float(m["sy"]))
	cross_from = pos
	cross_to = Vector2(float(m["x"]), - float(m["y"]))
	cross_total = maxf(float(m.get("secs", 1.0)), 0.2)
	cross_left = cross_total
	cross_anim = walk_anim if bool(m.get("walk", false)) else str(m.get("anim", ""))
	cross_course = str(m.get("course", ""))
	var down: = str(m.get("down", ""))
	if down != "" and character != null and character.has_anim(down):

		if height_at(float(m["x"]), float(m["y"])) < height_at(pos.x, - pos.y) - 0.25:
			cross_anim = down
	cross_loop = int(m.get("loop", 0)) == 1
	cross_outro = str(m.get("outro", ""))
	cross_outro_done = false
	cross_outro_at = float(m.get("oat", 1.1))
	cross_snap = int(m.get("snap", 0)) == 1
	cross_lift = 0.0
	cross_lift_to = 0.0
	cross_drop = float(m.get("drop", 0.0))
	cross_via = Vector2(float(m["vx"]), - float(m["vy"])) if m.has("vx") else Vector2.INF
	cross_to_level = int(m.get("tlv", level))
	cross_end = Vector2(float(m["ex"]), - float(m["ey"])) if m.has("ex") else Vector2.INF
	cross_rope = int(m.get("rope", 0)) == 1
	cross_line = m.has("line")
	if cross_line:
		cross_line_h0 = height_at(pos.x, - pos.y, int(m["line"]))
		cross_line_h1 = cross_line_h0 if cross_from.distance_to(cross_to) < 0.05 else height_at(cross_to.x, - cross_to.y, int(m.get("tlv", level)))
	if m.has("tlv"):

		var here: = level
		var h0: = height_at(pos.x, - pos.y)
		level = int(m["tlv"])
		cross_lift_to = height_at(cross_to.x, - cross_to.y) - h0
		level = here
	gather_anim = ""
	gather_srv = ""
	emote_loop = ""
	var d: = cross_to - cross_from
	if d.length_squared() > 0.0001:
		facing = atan2(d.x, d.y)
	if m.has("fx"):
		facing = atan2(float(m["fx"]), - float(m["fy"]))
	character.release()
	var intro: = str(m.get("intro", ""))
	if intro != "" and character.has_anim(intro):
		character.play_once(intro, 1.0)
	elif not cross_loop and character.has_anim(cross_anim):
		var rate: float = character.anim_length(cross_anim) / cross_total if bool(m.get("fit", false)) else 1.0
		character.play_once(cross_anim, rate)


func _step_cross(delta: float) -> void :
	cross_left = maxf(cross_left - delta, 0.0)
	var u: = 1.0 - cross_left / cross_total
	if cross_drop > 0.0:
		const OUT: = 0.55
		pos = cross_from.lerp(cross_to, clampf(u / OUT, 0.0, 1.0))
		var down: = clampf((u - OUT) / (1.0 - OUT), 0.0, 1.0)
		cross_lift = - cross_drop * down * down
	elif cross_via != Vector2.INF:
		const STEP: = 0.15
		var along: = clampf((u - STEP) / (1.0 - 2.0 * STEP), 0.0, 1.0)
		var stop: = cross_via if cross_end == Vector2.INF else cross_end
		cross_lift = cross_lift_to * along
		if u < STEP:
			pos = cross_from.lerp(cross_via, u / STEP)
		elif u < 1.0 - STEP:
			pos = cross_via.lerp(stop, along)
		else:
			pos = stop.lerp(cross_to, (u - 1.0 + STEP) / STEP)
	elif cross_lift_to != 0.0 and not cross_snap:
		var rise: = clampf(u / 0.6, 0.0, 1.0)
		cross_lift = cross_lift_to * rise
		pos = cross_from.lerp(cross_to, 0.12 * rise + 0.88 * clampf((u - 0.6) / 0.4, 0.0, 1.0))
	elif not cross_snap:
		pos = cross_from.lerp(cross_to, u)
	if cross_snap and cross_via == Vector2.INF and cross_left <= 0.0:
		pos = cross_to
		level = cross_to_level
		cross_lift = 0.0
	if cross_outro != "" and not cross_outro_done and cross_left < cross_outro_at and character.has_anim(cross_outro):
		cross_outro_done = true
		character.release()
		character.play_once(cross_outro, 1.0)
	elif cross_loop and not cross_outro_done and not character.is_busy() and character.has_anim(cross_anim):
		character.play(cross_anim, 1.0)
	_apply_transform()
	_update_camera()



func _turn_bound_input(input: Vector2, delta: float) -> void :
	if input.length_squared() <= 0.0001 or _lock_turns():
		return
	var dir: = Vector2( - sin(cam_yaw), cos(cam_yaw)) * input.y + Vector2(cos(cam_yaw), sin(cam_yaw)) * input.x
	facing = lerp_angle(facing, atan2(dir.x, - dir.y), clampf(TURN_RATE * delta * _turn_scale(), 0.0, 1.0))



func _turn_scale() -> float:
	return clampf(tu("frozenturn", 0.5, "magic"), 0.05, 1.0) if frozen_left > 0.0 else 1.0



func _frozen_aim(dir: Vector2) -> Vector2:
	if frozen_left <= 0.0:
		return dir
	var lim: = PI * _turn_scale()
	var f: = facing + clampf(angle_difference(facing, atan2(dir.x, - dir.y)), - lim, lim)
	return Vector2(sin(f), - cos(f))




func _assist_dir(aim: Vector2, any_direction: bool) -> Vector2:

	if lock_key != null and npcs_ref != null:
		var held: Variant = npcs_ref.positions().get(lock_key) if int(lock_key) >= 0 else npcs_ref.lock_targets().get(lock_key)
		if held != null and Vector2(held.x - pos.x, - held.z + pos.y).length() > 0.01:
			lock_aimed = null
			return Vector2(held.x - pos.x, - held.z + pos.y).normalized()
	var retaliated: = retaliation.target()
	if not retaliated.is_empty():
		lock_aimed = null
		var at: Vector3 = retaliated["node"].position
		return Vector2(at.x - pos.x, - at.z + pos.y).normalized()
	if npcs_ref == null and crowd_ref == null:
		return aim
	lock_aimed = null
	var best: = aim
	var best_score: = INF
	var me: = Vector2(pos.x, - pos.y)
	var targets: Dictionary = npcs_ref.lock_targets() if npcs_ref != null else {}
	for key in targets:
		if _manual_only(key):
			continue
		var p3: Vector3 = targets[key]
		var d: = Vector2(p3.x, - p3.z) - me
		var dist: = d.length()
		if dist > aim_range or dist < 0.01:
			continue
		var angle: = absf(aim.angle_to(d))
		if not any_direction and angle > AIM_CONE:
			continue
		var score: = angle * 2.0 + dist * 0.4 if not any_direction else dist
		if score < best_score:
			best_score = score
			best = d.normalized()
			lock_aimed = key
	if crowd_ref != null:
		var r: Array = crowd_ref.assist(me, aim, aim_range, AIM_CONE, any_direction)
		if r.size() == 2 and float(r[0]) < best_score:
			best = r[1]
			lock_aimed = null
	return best






func _heavy_committed() -> bool:
	if prof_cur == "" or swing_left <= 0.0:
		return false
	var c: = clampf(tu("commit", 0.0, prof_cur), 0.0, 3.0)
	if c <= 0.0:
		return false
	var t: float = swing_seconds * tu("speed", 1.0)
	var windup: = t * clampf(tu("windup", 0.2, prof_cur), 0.02, 3.0)
	var elapsed: = swing_total - swing_left
	return elapsed > windup and elapsed < windup + t * clampf(tu("active", 0.28, prof_cur), 0.05, 3.0) + t * c + 0.05


func try_dash() -> void :
	if race_speed >= 0.0 or held:
		return
	if swimming:
		return
	if peaceful:
		return
	if character == null or dead or fly_mode or airborne or dash_left > 0.0 or stamina <= 0.0 or exhausted_left > 0.0 or frozen_left > 0.0 or eat_left > 0.0:
		return
	if interrupt_left > 0.0:
		return
	if dash_ago < tu("dodgecd", 0.5, "stam"):
		return
	if cast_tot <= 0.0 and cast_windup > 0.0 and cast_wu > tu("windup", 0.45, "magic") + 0.01 and swing_left > 0.0 and swing_total - swing_left < cast_windup:
		return
	if _heavy_committed():
		return
	if (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):
		return
	var aim: = Vector2( - sin(cam_yaw), cos(cam_yaw))
	var right: = Vector2(cos(cam_yaw), sin(cam_yaw))
	var input: = _input_vector()
	var dir: = - aim
	if input.length() > 0.01:
		input = input.normalized()
		dir = (aim * input.y + right * input.x).normalized()
	if blocking:
		set_block(false)
	_cancel_charge()
	spend_stamina(tu("roll" if rolls else "dodge", 25.0 if rolls else 20.0, "stam") * tu("dodgecost", 1.0))
	dash_left = _dash_time()
	dash_dir = dir
	_start_dash_orbit(dir)

	var real_roll: bool = rolls and character.has_anim("u_roll")
	dash_back = input.length() < 0.01 or dir.dot( - aim) > 0.55


	var er_dodge: = elden_clip("back" if dash_back else "roll")
	if er_dodge != "":
		real_roll = not dash_back
	var back: bool = dash_back and not real_roll
	roll_u = 0.0 if (back and er_dodge == "") else -1.0
	swing_left = 0.0
	combo_buffered = false
	combo_clock = 0.0
	lunge_left = 0.0
	face_hold = 0.0
	facing = atan2(aim.x, - aim.y) if back else atan2(dir.x, - dir.y)
	character.rotation.y = facing
	character.release()
	character.current_is_emote = false
	var anim: = "u_sword_dash" if character.has_anim("u_sword_dash") else ("run" if character.has_anim("run") else "")
	if heavy and not back and character.has_anim("u_shield_dash"):
		anim = "u_shield_dash"
	if back and character.has_anim("u_slide_start"):
		anim = "u_slide_start"
	if real_roll:
		anim = "u_roll"
	if er_dodge != "":
		anim = er_dodge
	if anim != "":
		var length: float = character.anim_length(anim)
		var span: = _dash_time() * (1.3 if real_roll else 1.15)
		if er_dodge != "":
			span = _dash_time() / 0.65
		character.play_once(anim, maxf(length / span, 0.5) if length > 0.0 else 1.0)
	dash_requested.emit(PI - atan2(dir.x, - dir.y), dash_back)




func _start_dash_orbit(_dir: Vector2) -> void :
	dash_orbit = 0



func spend_stamina(cost: float) -> void :
	stamina = maxf(stamina - cost, 0.0)
	stam_hold = 0.25



func server_stamina(value: float, exhausted_ms: float) -> void :
	if stam_hold <= 0.0 or value < stamina:
		stamina = value
	exhausted_left = exhausted_ms / 1000.0
	stam_stale = 0.0



func server_eating(ms: float) -> void :
	if ms > 0.0 and eat_left <= 0.0:
		swing_left = 0.0
		combo_buffered = false
		_cancel_charge()
	eat_left = ms / 1000.0



func set_block(on: bool) -> void :
	if on == blocking:
		return
	if on and (swimming or not Binds.BLOCK_ENABLED or peaceful or weapon_class in NO_GUARD):
		return
	if on:
		if character == null or dead or fly_mode or airborne or dash_left > 0.0 or swing_left > 0.0 or block_lock > 0.0 or stamina <= 0.0 or exhausted_left > 0.0 or eat_left > 0.0:
			return
		if (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):
			return
		combo_buffered = false
		_cancel_charge()
		character.release()
		character.current_is_emote = false
	blocking = on
	block_changed.emit(on)



func guard_broken() -> void :
	set_block(false)
	block_lock = 0.9
	if character != null and character.has_anim("u_idle_shield_break"):
		character.release()
		character.current_is_emote = false
		character.play_once("u_idle_shield_break", 1.4)
	shake(0.12, 0.2)


func _step_dash(delta: float) -> void :
	var dg: = "roll" if rolls else "dash"
	if dash_left <= 0.0:
		roll_u = -1.0
		return
	var dt: = minf(delta, dash_left)
	var u: = 1.0 - dash_left / _dash_time()
	dash_left -= dt

	var mean: = tu("dist", HEAVY_DASH_DISTANCE if rolls else DASH_DISTANCE, dg) / _dash_time()
	var speed: = mean * 1.43 * (1.0 - 0.6 * u)
	if rolls:
		speed = mean * 1.6 * (1.0 - 0.8 * u)
	var orbit: Variant = npcs_ref.positions().get(lock_key) if dash_orbit != 0 and lock_key != null else null
	if orbit != null:
		var to: = Vector2(orbit.x, - orbit.z) - Vector2(pos.x, - pos.y)
		dash_dir = Vector2( - to.y, to.x).normalized() * dash_orbit
	var from: = Vector2(pos.x, - pos.y)
	var p: = from + dash_dir * speed * dt
	if orbit != null:
		var c: = Vector2(orbit.x, - orbit.z)
		p = c + (p - c).normalized() * dash_radius
		if roll_u < 0.0:
			facing = atan2(dash_dir.x, - dash_dir.y)
	var q: = _move_clear(from, p)
	pos = Vector2(q.x, - q.y)
	if roll_u >= 0.0:
		roll_u = 1.0 - maxf(dash_left, 0.0) / _dash_time()
	if dash_left <= 0.0:
		dash_left = 0.0
		roll_u = -1.0
		character.release()
		if rolls:
			FX.shockwave(get_parent(), position, 1.0)
			shake(0.06, 0.15)




func _dash_time() -> float:
	return tu("time", HEAVY_DASH_TIME if rolls else DASH_TIME, "roll" if rolls else "dash")




func tu(key: String, fallback: float, group: = "") -> float:
	if group == "":
		for wg in ["item_%d" % weapon_id, weapon_kind]:
			var w: Dictionary = tune_w.get(wg, {})
			if w.has(key):
				return float(w[key])
	var g: Dictionary = tune.get(group if group != "" else weapon_class, {})
	return float(g.get(key, fallback))


func _can_charge() -> bool:
	return character != null and not _riding() and not dead and not fly_mode and not airborne and not blocking and swing_left <= 0.0\
	and dash_left <= 0.0 and eat_left <= 0.0 and character.has_anim(CHARGE_POSE)


func _begin_charge() -> void :
	charging = true
	charge = 0.0
	combo_buffered = false
	character.release()
	character.current_is_emote = false

	var pose: = CHARGE_POSE
	var pose_at: = CHARGE_HOLD_AT
	if _prof_on():
		var hp: = _prof_pick(true)
		var cc: = str(hp.get("anim_charged", ""))
		if str(hp.get("set", "")) == "elden" and cc != "" and character.has_anim(cc):
			pose = cc
			pose_at = float((clip_marks.get(cc, {}) as Dictionary).get("from", 0.3))
	character.play_once(pose, 0.0, 0.2)
	character.time = pose_at
	charge_fx = MeshInstance3D.new()
	var torus: = TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.rings = 28
	torus.ring_segments = 6
	charge_fx.mesh = torus
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.45, 0.1, 0.3)
	charge_fx.material_override = mat
	charge_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light: = OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.2)
	light.omni_range = 4.0
	light.light_energy = 0.0
	light.position = Vector3(0, 0.8, 0)
	charge_fx.add_child(light)
	get_parent().add_child(charge_fx)


func _step_charge(delta: float) -> void :
	if dead or not charge_down:
		_cancel_charge()
		return
	charge = clampf((charge_hold - CHARGE_TAP) / tu("time", CHARGE_TIME, "power"), 0.0, 1.0)
	facing = lerp_angle(facing, atan2( - sin(cam_yaw), - cos(cam_yaw)), clampf(TURN_RATE * _turn_scale() * delta, 0.0, 1.0))
	if charge_fx != null:
		var r: = lerpf(0.5, 2.2, charge)
		charge_fx.scale = Vector3(r, 1.0, r)
		charge_fx.global_position = position + Vector3(0, 0.1, 0)
		var mat: = charge_fx.material_override as StandardMaterial3D
		var pulse: = 0.12 * sin(Time.get_ticks_msec() * 0.02) if charge >= 1.0 else 0.0
		mat.albedo_color = Color(1.0, lerpf(0.45, 0.95, charge), lerpf(0.1, 0.65, charge), lerpf(0.25, 0.75, charge) + pulse)
		(charge_fx.get_child(0) as OmniLight3D).light_energy = charge * 2.2
	if charge >= 1.0 and fmod(Time.get_ticks_msec() * 0.001, 0.12) < delta:
		shake(0.025, 0.1)


func _cancel_charge() -> void :
	var was: = charging
	charge_down = false
	charging = false
	if charge_fx != null:
		charge_fx.queue_free()
		charge_fx = null
	if was and character != null and swing_left <= 0.0:
		character.release()


func _charge_release() -> void :
	if not charge_down:
		return
	charge_down = false
	if stun_left > 0.0:
		charging = false
	if not charging:
		try_attack()
		return
	var c: = charge
	charging = false
	if charge_fx != null:
		charge_fx.queue_free()
		charge_fx = null
	if c < CHARGE_MIN:
		character.release()
		try_attack()
	else:
		_power_swing(c)



func _power_swing(c: float) -> void :
	if _riding():
		return
	if _prof_on():


		var pick: = _prof_pick(true)
		if pick.is_empty():
			character.release()
			return
		_prof_start(pick, false, c)
		var reach_c: = swing_reach * tu("reach", 1.0) * clampf(tu("reach", 1.0, str(pick["id"])), 0.2, 4.0) * (1.0 + 0.27 * c)
		var at_c: = position + Vector3(sin(_world_facing()), 0, cos(_world_facing())) * reach_c * 0.7
		get_tree().create_timer(0.2).timeout.connect( func():
			FX.shockwave(get_parent(), at_c, 1.8 + 2.2 * c)
			shake(0.12 + 0.18 * c, 0.22 + 0.15 * c))
		return
	var aim: = Vector2( - sin(cam_yaw), cos(cam_yaw))
	var dir: = _assist_dir(aim, false)
	dir = _frozen_aim(dir)
	facing = atan2(dir.x, - dir.y)
	character.rotation.y = facing
	swing_total = 0.95 * tu("speed", 1.0) * tu("heavyspeed", 1.0)
	swing_left = swing_total
	prof_cur = ""
	prof_last = ""
	combo_step = 0
	combo_buffered = false
	combo_clock = 0.0
	character.release()
	character.current_is_emote = false
	character.play_once(CHARGE_POSE, 0.9)
	character.time = CHARGE_HOLD_AT - 0.02
	var reach: = swing_reach * tu("reach", 1.0) * (1.3 + 0.35 * c)
	_swing_fx(reach, minf(TAU, deg_to_rad(swing_arc) * tu("arc", 1.0) * (1.6 + 0.9 * c)), 2, swing_total * clampf(tu("hit", 0.2), 0.02, 0.7), swing_total * 0.28)
	lunge_left = 0.25
	lunge_speed = (0.8 + 0.8 * c) / 0.25 * tu("lunge", 0.0, "profiles")
	lunge_dir = dir
	var at: = position + _world_vec(Vector3(dir.x, 0, - dir.y)) * reach * 0.7
	get_tree().create_timer(0.2).timeout.connect( func():
		FX.shockwave(get_parent(), at, 1.8 + 2.2 * c)
		shake(0.12 + 0.18 * c, 0.22 + 0.15 * c))
	server_swing_seq = -1
	swing_request_id += 1
	power_swing_requested.emit(PI - facing, c)
	spend_stamina(tu("power", 20.0, "stam") * tu("cost", 1.0))




func _swing_fx(reach: float, arc: float, kind: int, windup: float, active: float, offset: = 0.0) -> void :
	FX.slash_arc(self, _world_facing(), reach, arc, kind, windup, active, offset)
	if show_hitbox:
		FX.hit_cone(self, _world_facing(), reach, arc, windup, active, offset)





func _prof_on() -> bool:
	return combat_mode == 0 and not _prof_list().is_empty() and (prof_class.begins_with("pack.") or tu("on", 0.0, "profiles") >= 0.5)




func _prof_list() -> Array:
	if prof_class == "":
		return []

	for c in [prof_class, weapon_class]:
		if profiles.has(c):
			return profiles[c]
	return []


func _prof(id: String) -> Dictionary:
	for p in _prof_list():
		if str(p["id"]) == id:
			return p
	return {}



func load_clip_marks() -> void :
	var path: = "res://assets/anims/er_marks.json"
	if not clip_marks.is_empty() or not FileAccess.file_exists(path):
		return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if j is Dictionary:
		clip_marks = j





func prof_layout(p: Dictionary, anim: String, length: float) -> Array:
	if clip_marks.has(anim) and length > 0.0:
		var m: Dictionary = clip_marks[anim]
		return [clampf(float(m.get("from", 0.0)), 0.0, length), clampf(float(m.get("end", length)) / length, 0.05, 1.0), float(m.get("peak", -1.0))]
	if anim == str(p.get("anim", "")):
		return [float(p.get("anim_from", 0.0)), clampf(float(p.get("anim_end", 1.0)), 0.05, 1.0), -1.0]
	return [0.0, 1.0, -1.0]




func on_cast_interrupted(recover: float, cooldown: float) -> void :
	swing_left = 0.0
	swing_total = 0.0
	cast_windup = 0.0
	combo_buffered = false
	interrupt_left = recover
	cast_block_left = cooldown
	last_cast_at = -100000
	if character != null and recover > 0.0:
		character.release()
		var recoil: = block_anim if character.has_anim(block_anim) else "a424"
		if character.has_anim(recoil):
			character.play_once(recoil, 1.6)






func strike_start(p: Dictionary, anim: String, length: float, hit_at: float, rate: = 1.0) -> Array:
	var peak: float = prof_layout(p, anim, length)[2]
	if peak <= 0.0 or hit_at <= 0.0 or length <= 0.0:
		return []
	var from: = peak - hit_at * rate
	if from >= 0.0:
		return [from, rate]
	return [0.0, maxf(peak / hit_at, 0.2)]




func prof_anim(p: Dictionary, power: = 0.0) -> String:
	if profile_overrides.has(str(p["id"])):
		return str(profile_overrides[str(p["id"])])
	if str(p.get("set", "skull")) == "elden":
		var charged: = str(p.get("anim_charged", ""))
		if power >= 0.95 and charged != "" and character.has_anim(charged):
			return charged
		if character.has_anim(str(p["anim"])):
			return str(p["anim"])
		return str(p.get("fallback", ""))
	return str(p["anim"])



func _prof_pick(want_heavy: bool) -> Dictionary:
	var list: = _prof_list()
	var last: = _prof(prof_last)
	var chained: = not last.is_empty() and (swing_left > 0.0 or combo_clock <= tu("combo", 0.5, prof_last))
	var opener: = _prof_opener()
	if want_heavy:
		var h: = {}
		for p in list:
			if str(p["type"]) == "heavy" and str(p.get("from", "")) == "":
				h = p
				break
		if opener != "":
			for p in list:
				if str(p["type"]) == "heavy" and str(p.get("from", "")) == opener:
					return p
		if h.is_empty() or not chained:
			return h
		if tu("heavy", 1.0, "profiles") < 0.5 or not bool(last["heavy"]):
			return {}
		var nh: = _prof(str(last.get("next_heavy", "")))
		return h if nh.is_empty() else nh
	if opener != "":
		for p in list:
			if str(p["type"]) != "heavy" and str(p.get("from", "")) == opener:
				return p
	if chained and tu("chain", 1.0, "profiles") >= 0.5 and (last["next"] as Array).size() > 0:
		var n: = _prof(str(last["next"][0]))
		if not n.is_empty():
			return n
	for p in list:
		if int(p["stage"]) == 0 and str(p.get("from", "")) == "":
			return p
	return {}





func _update_sprint(running: bool, delta: float) -> void :
	var held: = not free_camera and (sprint_synthetic or (Binds.down("sprint") and not (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit)))
	if held != sprint_sent:
		sprint_sent = held
		sprint_changed.emit(held)

	sprinting = not swimming and held and running and tu("on", 1.0, "sprint") >= 0.5 and (peaceful or (exhausted_left <= 0.0 and stamina > 0.0)) and swing_left <= 0.0\
	and dash_left <= 0.0 and not blocking and not charging and eat_left <= 0.0 and not fly_mode and frozen_left <= 0.0\
	and (peaceful or sprinting or stamina >= tu("start", 10.0, "sprint"))
	if sprinting and not peaceful:
		stamina = maxf(stamina - (travel_sprint_rate if travel_sprint else tu("drain", 10.0, "sprint") / tu("combattime", 1.0, "energy")) * delta, 0.0)
		stam_hold = 0.25




func _prof_opener() -> String:
	if swing_left > 0.0:
		return ""
	if dash_ago <= tu("roll", 0.4, "profiles"):
		return "back" if dash_back else "dodge"
	var run_at: = tu("run", 0.6, "profiles")
	return "run" if (run_at > 0.0 and run_for >= run_at) else ""



func elden_on() -> bool:
	return prof_class.begins_with("pack.elden_")



const ELDEN_PACKS: = {"pack.elden_curved_sword": "sword", "pack.elden_greatsword": "twohand", "pack.elden_colossal_sword": "godsword"}




func elden_clip(what: String, cls: = "") -> String:
	if not elden_on() or character == null:
		return ""
	var c: = str((elden_clips.get(str(ELDEN_PACKS.get(prof_class, prof_class)) if cls == "" else cls, {}) as Dictionary).get(what, (elden_clips.get("*", {}) as Dictionary).get(what, "")))
	return c if (c != "" and character.has_anim(c)) else ""




func _prof_heavy() -> void :
	if character == null or dead or not _prof_on() or spec_armed or airborne or dash_left > 0.0 or blocking or eat_left > 0.0:
		return
	var pick: = _prof_pick(true)
	if pick.is_empty():
		return
	if swing_left <= 0.0:
		_prof_start(pick, false)
		return
	var cur: = _prof(prof_cur)
	if cur.is_empty():
		return
	if str(cur["type"]) == "heavy":
		if swing_total - swing_left >= swing_input:
			heavy_buffered = true
			combo_buffered = false
		return
	var elapsed: = swing_total - swing_left
	if bool(cur["convert"]) and elapsed <= swing_windup:

		if str(cur.get("from", "")) == "run":
			for p in _prof_list():
				if str(p["type"]) == "heavy" and str(p.get("from", "")) == "run":
					pick = p
		var before: = _prof(prof_from)
		if not before.is_empty() and str(before["type"]) == "heavy" and bool(before["heavy"]) and tu("heavy", 1.0, "profiles") >= 0.5:
			var nh: = _prof(str(before.get("next_heavy", "")))
			if not nh.is_empty():
				pick = nh
		stamina = minf(100.0, stamina + swing_cost)
		var was: = prof_cur
		_prof_start(pick, false)
		prof_converted = was
	elif elapsed >= swing_branch_at:
		_prof_start(pick, false)
	else:
		heavy_buffered = true



func _prof_start(p: Dictionary, any_direction: bool, power: = 0.0) -> void :
	if p.is_empty():
		return
	var id: = str(p["id"])
	var t: float = swing_seconds * tu("speed", 1.0) * (tu("heavyspeed", 1.0) if str(p["type"]) == "heavy" else 1.0)
	var windup: = t * clampf(tu("windup", 0.2, id), 0.02, 3.0)
	var active: = t * clampf(tu("active", 0.28, id), 0.05, 3.0)
	var secs: = windup + active + t * clampf(tu("recovery", 0.5, id), 0.0, 5.0)
	var is_heavy: = str(p["type"]) == "heavy"
	var kind: = 2 if str(p["type"]) != "light" else (0 if int(p["stage"]) == 0 else 1)
	prof_converted = ""
	prof_from = prof_last if ( not _prof(prof_last).is_empty() and (swing_left > 0.0 or combo_clock <= tu("combo", 0.5, prof_last))) else ""
	prof_cur = id
	prof_last = id
	emote_loop = ""
	character.seat_clip = ""
	swing_total = secs
	swing_left = secs
	swing_windup = windup
	swing_hit_at = windup + active + 0.05
	swing_branch_at = maxf(windup + active + 0.034, secs * clampf(tu("branch", 1.0, id), 0.0, 1.0))
	combo_buffered = false
	heavy_buffered = false
	hop_top = clampf(tu("hop", 0.0, id), 0.0, 3.0)
	hop_from = secs * 0.05
	hop_to = windup + active * 0.4
	combo_step = maxi(int(p["stage"]), 0)
	var dir: = _assist_dir(Vector2( - sin(cam_yaw), cos(cam_yaw)), any_direction)
	dir = _frozen_aim(dir)
	facing = atan2(dir.x, - dir.y)
	character.rotation.y = facing

	var anim: = prof_anim(p, power)
	if not character.has_anim(anim):
		anim = attack_anim
	var length: float = character.anim_length(anim)
	character.current_is_emote = false
	var anim_rate: = clampf(tu("animspeed", 1.0, id), 0.2, 4.0)



	var own: = anim == str(p["anim"])
	var lay: = prof_layout(p, anim, length)
	var anim_from: float = lay[0]
	var anim_end: float = lay[1]
	var span: = maxf(length * anim_end - anim_from, 0.05)
	var play_rate: = maxf(span / secs, 0.2) * anim_rate
	swing_rate_at = -1.0

	var st: = strike_start(p, anim, length, windup + active * 0.5, anim_rate)
	if not st.is_empty():
		anim_from = st[0]
		play_rate = st[1]
	character.play_once(anim if length > 0.0 else "a390", play_rate if length > 0.0 else anim_rate, clampf(tu("blend", 0.1, id), 0.01, 0.6))
	if anim_from > 0.0 and length > 0.0:
		character.time = anim_from


	character.hold = true
	swing_input = secs * clampf(tu("input", 0.3, id), 0.0, 1.0)
	tail_plan = {"anim": str(p.get("tail", "")) if own else "", "from": float(p.get("tail_from", 0.0)), "rate": anim_rate, "same": anim_end < 0.999}
	tail_clip = ""
	var charged: = bool(p.get("charges", false)) and power > 0.0
	var grow: = 1.0 + 0.27 * power if charged else 1.0
	var widen: = 1.0 + 0.5625 * power if charged else 1.0
	_swing_fx(swing_reach * tu("reach", 1.0) * clampf(tu("reach", 1.0, id), 0.2, 4.0) * grow, minf(TAU, deg_to_rad(clampf(tu("arc", 140.0, id), 5.0, 360.0)) * clampf(tu("arc", 1.0), 0.1, 4.0) * widen), kind, windup, active, clampf(tu("offset", 0.0, id), 0.0, 3.0))
	var lunge_time: float = secs * 0.35
	lunge_left = lunge_time
	lunge_speed = clampf(tu("lunge", 0.4, id) * tu("lungex", 1.0) * tu("lunge", 0.0, "profiles"), 0.0, 6.0) / lunge_time
	lunge_dir = dir
	if kind == 2:
		shake(0.07, 0.14)
	swing_heavy = is_heavy
	swing_power = clampf(power, 0.3, 1.0) if charged else 1.0
	server_swing_seq = -1
	swing_request_id += 1
	swing_requested.emit(PI - facing, 2 if kind == 2 else 0, false)
	swing_heavy = false
	swing_cost = tu("stam", 4.0, id) * tu("cost", 1.0)
	spend_stamina(swing_cost)


const TAIL_WALK: = 0.3




func _start_tail() -> void :
	if tail_plan.is_empty() or character == null:
		return
	tail_walk_left = TAIL_WALK
	if prof_cur == "":
		tail_plan = {}
		return
	var t: = str(tail_plan["anim"])
	if t != "" and character.has_anim(t):
		character.play_once(t, float(tail_plan["rate"]), 0.1)
		character.time = float(tail_plan["from"])
		tail_clip = t
	elif bool(tail_plan["same"]) and character.is_busy():
		character.hold = false
		character.speed = float(tail_plan["rate"])
		tail_clip = character.current
	else:
		character.hold = false
	tail_plan = {}



func prof_def(id: String) -> Dictionary:
	for set in [profiles, profiles_e]:
		for cls in set:
			for p in set[cls]:
				if str(p["id"]) == id:
					return p
	return {}




func on_server_swing(id: String, anim: = "", accepted_seconds: = -1.0, sequence: = -1, request_id: = -1) -> void :
	if request_id == swing_request_id:
		server_swing_seq = sequence

	if weapon_id == 30374 and accepted_seconds > 0.0 and swing_left > 0.0:
		var elapsed: = maxf(0.0, swing_total - swing_left)
		swing_total = accepted_seconds
		swing_left = maxf(0.0, swing_total - elapsed)
	if alternate_anim != "" and anim in [attack_anim, alternate_anim]:
		next_alt = anim == attack_anim
		if swing_left > 0.0 and character != null and character.current != anim and character.has_anim(anim):
			var rate: = maxf(character.anim_length(anim) / maxf(swing_total * 0.95, 0.01), 0.5)
			character.play_once(anim, rate)
			character.time = maxf(0.0, swing_total - swing_left) * rate
	if id != "" and anim != "":
		prof_anims[id] = anim
	if not _prof_on() and id == "":
		return
	if id != "" and id == prof_converted:
		prof_converted = ""
		return
	if id != prof_cur:
		prof_mismatch += 1
		if id != "" and swing_left > 0.0:
			prof_cur = id
		prof_last = id



func on_swing_recovered(sequence: int) -> void :
	if sequence != server_swing_seq or sequence < 0:
		return
	server_swing_seq = -1

	swing_left = minf(swing_left, 1e-06)
	lunge_left = 0.0
	last_cast_at = -100000
	if character != null:
		character.hold = false



func on_whiff(seconds: float) -> void :
	if swing_left > 0.0:
		swing_left += seconds
		swing_total += seconds



func _prof_charges() -> bool:
	if not _prof_on():
		return false
	for p in _prof_list():
		if str(p["type"]) == "heavy" and bool(p.get("charges", false)):
			return true
	return false



func prof_hitstop() -> float:
	if prof_last == "" or not _prof_on():
		return 0.0
	return clampf(tu("hitstop", 0.0, prof_last), 0.0, 250.0)




func prof_weight_up() -> int:
	var p: = _prof(prof_last)
	if p.is_empty() or not _prof_on() or not prof_class.begins_with("pack.") or prof_class.begins_with("pack.elden_"):
		return -1
	return 0 if str(p["type"]) == "light" else 1



func prof_react() -> String:
	var p: = _prof(prof_last)
	return str(p.get("react", "")) if not p.is_empty() and _prof_on() else ""




func use_special() -> void :
	if _riding():
		return
	if (peaceful and not training_dummy_near and not spec_self) or character == null or dead or spec_cost <= 0 or stun_left > 0.0:
		return
	if spec_self:
		if _instant_cd > 0.0:
			return
		_instant_cd = 0.25
		spec_toggle_requested.emit()
		return
	if spec_instant:

		if _instant_cd > 0.0 or dash_left > 0.0 or eat_left > 0.0:
			return
		_instant_cd = 0.25
		var dir: = _assist_dir(Vector2( - sin(cam_yaw), cos(cam_yaw)), true)
		facing = atan2(dir.x, - dir.y)
		character.rotation.y = facing
		var anim: = spec_anim if (spec_anim != "" and character.has_anim(spec_anim)) else attack_anim
		if character.has_anim(anim):
			character.current_is_emote = false
			character.play_once(anim, maxf(character.anim_length(anim) / 0.5, 1.0))
		_special_effects(dir)
		shake(0.08, 0.16)
		spec_toggle_requested.emit()
		return
	if tu("specqueue", 1.0, "stack") >= 0.5:

		if spec_queued:
			spec_queued = false
			spec_armed = false
			spec_disarm_requested.emit()
		else:
			if spec_free or spec_energy >= maxi(spec_cost, 25):
				spec_queued = true
				spec_armed = spec_cost > 0
			spec_toggle_requested.emit()
		return
	spec_pending = 1.5
	if not spec_armed:
		spec_toggle_requested.emit()



func _spec_cuts() -> bool:
	return spec_armed and spec_cost > 0 and not spec_instant and swing_left > 0.0 and swing_total - swing_left > swing_hit_at and tu("speccut", 1.0, "stack") >= 0.5



func _step_kind(step: int) -> int:
	var n: = combo_anims.size()
	if n < 3:
		return step
	return 2 if step == n - 1 else (0 if step == 0 else 1)




func _riding() -> bool:
	return character != null and character.mount_npc >= 0


var _riding_said: = -100000

func try_attack(any_direction: = false) -> void :
	if held:
		return
	if free_camera or race_speed >= 0.0:
		return
	if _riding():
		if race_speed < 0.0 and Time.get_ticks_msec() - _riding_said > 3000:
			_riding_said = Time.get_ticks_msec()
			auto_lock_changed.emit("You can't attack while riding. Blow your mount whistle to get off first.")
		return
	if swimming:
		return
	if (peaceful and not training_dummy_near) or character == null or dead or rapid_fire:
		return
	if stun_left > 0.0:
		return
	if frozen_left > 0.0 and tu("lock", 0.0, "magic") >= 0.5:
		return
	if interrupt_left > 0.0:
		return
	if combat_mode == 2 and not spec_armed and cast_tot > 0.0 and swing_left <= 0.0:
		if cast_block_left > 0.0 or Time.get_ticks_msec() - last_cast_at < int(tu("recast", 1.6, "magic") * 1000.0):
			return
	if spec_queued and spec_instant and spec_cost > 0 and swing_left <= 0.0 and tu("specqueue", 1.0, "stack") >= 0.5:

		spec_queued = false
		use_special()
		return
	if dash_left > 0.0 or blocking or eat_left > 0.0:
		return
	if airborne:
		if tu("slam", 0.0, "power") >= 0.5:
			_start_plunge()
		return
	var combo: = combo_anims.size() >= 3 and combat_mode == 0 and not spec_armed
	if swing_left > 0.0 and not _spec_cuts():


		if (prof_cur != "" and swing_total - swing_left >= swing_input) or (prof_cur == "" and combo and swing_left <= swing_total * COMBO_BUFFER):
			combo_buffered = true
		return
	if _prof_on() and not spec_armed:
		_prof_start(_prof_pick(false), any_direction)
		return
	prof_cur = ""
	prof_last = ""
	hop_top = 0.0
	var step: = 0
	if combo and combo_clock <= tu("window", COMBO_WINDOW):
		step = (combo_step + 1) % combo_anims.size()
	combo_step = step if combo else 0
	combo_buffered = false
	var kind: = _step_kind(step) if combo else 0
	var secs: float = swing_seconds * tu("speed", 1.0) * tu("t%d" % kind, STEP_TIME[kind])

	var spec_swing: bool = spec_armed and spec_anim != "" and character.has_anim(spec_anim)
	var spec_rate: = clampf(tu("spec", 1.0), 0.2, 5.0)
	if spec_swing:

		secs = (spec_secs if spec_secs > 0.0 else maxf(character.anim_length(spec_anim), 0.5)) / spec_rate
	elif combat_mode == 2 and cast_tot > 0.0:
		secs = cast_tot * tu("speed", 1.0) / cast_speed
		last_cast_at = Time.get_ticks_msec()
	elif combat_mode == 2 and not spec_armed and tu("cooldown", 0.0, "magic") >= 0.3:
		secs = minf(tu("cooldown", 0.0, "magic"), 5.0) * tu("speed", 1.0)
	emote_loop = ""
	character.seat_clip = ""
	swing_total = secs
	swing_left = secs

	swing_hit_at = secs * clampf(tu("hit", 0.2), 0.02, 0.7)
	if spec_swing:
		swing_hit_at = minf(swing_hit_at, tu("spechit", 0.25, "stack"))
	swing_hit_at += secs * 0.28 + 0.05
	var aim: = Vector2( - sin(cam_yaw), cos(cam_yaw))
	var dir: = _assist_dir(aim, any_direction)
	dir = _frozen_aim(dir)
	facing = atan2(dir.x, - dir.y)
	character.rotation.y = facing
	if combat_mode > 0:
		face_hold = maxf(FACE_HOLD_SECONDS, swing_seconds * 0.9)
	var anim: = spec_anim if (spec_armed and spec_anim != "" and character.has_anim(spec_anim)) else attack_anim
	if combo:
		anim = combo_anims[step] if character.has_anim(combo_anims[step]) else attack_anim
	elif combat_mode == 1 and not spec_swing and alternate_anim != "":
		anim = alternate_anim if next_alt and character.has_anim(alternate_anim) else attack_anim
		next_alt = not next_alt
	var length: float = character.anim_length(anim)
	character.current_is_emote = false
	var rate: = (length / secs) if (spec_swing and length > 0.0) else (maxf(length / (secs * 0.95), 0.5) if length > 0.0 else 1.0)
	cast_windup = 0.0
	if combat_mode == 2 and not spec_swing:

		cast_windup = minf(cast_wu * tu("speed", 1.0) / cast_speed, secs * 0.9)
		if length > 0.0:
			rate = clampf(length * 0.6 / cast_windup, 0.3, 3.0)
		FX.cast_charge(self, cast_windup)
	character.play_once(anim if length > 0.0 else "a390", rate)
	if combat_mode == 0:
		var windup: = secs * clampf(tu("hit", 0.2), 0.02, 0.7)
		if spec_swing:
			windup = minf(windup, tu("spechit", 0.25, "stack"))
		var arc: = deg_to_rad(swing_arc) * tu("arc", 1.0) * (tu("fa", STEP_ARC[2]) if kind == 2 else (tu("ma", STEP_ARC[1]) if kind == 1 else 1.0))
		_swing_fx(swing_reach * tu("reach", 1.0) * (tu("fr", STEP_REACH[2]) if kind == 2 else 1.0), minf(TAU, arc), kind, windup, secs * 0.28)
	if spec_armed and anim == spec_anim:
		_special_effects(dir)
	if combo:

		var lunge_time: float = secs * 0.35
		lunge_left = lunge_time
		lunge_speed = tu("l%d" % kind, STEP_LUNGE[kind]) / lunge_time
		lunge_dir = dir
		if kind == 2:
			shake(0.07, 0.14)
	server_swing_seq = -1
	swing_request_id += 1
	swing_requested.emit(PI - facing, step if combo else 0, false)

	if combat_mode == 2 and cast_tot > 0.0 and not spec_swing:
		spend_stamina(tu("expstam", 22.0, "magic"))
		return
	spend_stamina((tu("finisher", 8.0, "stam") if (combo and kind == 2 and not spec_swing and combat_mode == 0) else tu("swing", 4.0, "stam")) * tu("cost", 1.0))



func _special_effects(dir: Vector2) -> void :
	special_used.emit()

	if spec_target_gfx >= 0:
		var ahead: = _world_vec(Vector3(dir.x, 0.0, - dir.y)) * minf(swing_reach, 1.8)
		FX.gfx_burst(get_parent(), spec_target_gfx, global_position + ahead)


func _step_lunge(delta: float) -> void :
	if lunge_left <= 0.0 or fly_mode:
		lunge_left = 0.0
		return
	var dt: = minf(delta, lunge_left)
	lunge_left -= dt
	var from: = Vector2(pos.x, - pos.y)
	var q: = _move_clear(from, from + lunge_dir * lunge_speed * dt)
	pos = Vector2(q.x, - q.y)




func vault_ahead(from: Vector2, dir: Vector2, reach: = VAULT_REACH) -> bool:
	if not VAULT_ON:
		return false
	var kept: = jump_h
	jump_h = 0.0
	var boxes: = _solids_near(from.x, from.y)
	var far: = from + dir * (reach + VAULT_LAND)
	var landing: = _solids_near(far.x, far.y)
	jump_h = kept
	var d: = 0.2
	while d <= reach:
		var at: = from + dir * d
		for b in boxes:
			if _box_dist(b, at.x, at.y) > 0.12:
				continue
			var top: = _box_top(b)
			if top < VAULT_TOP_MIN or top > VAULT_TOP_MAX:
				return false
			for l in landing:
				if _box_dist(l, far.x, far.y) < RADIUS and _box_top(l) <= 0.0:
					return false
			return true
		d += 0.2
	return false



func _move_dir() -> Vector2:
	var input: = _input_vector()
	if input.length() < 0.01:
		return Vector2.ZERO
	return (Vector2( - sin(cam_yaw), cos(cam_yaw)) * input.y + Vector2(cos(cam_yaw), sin(cam_yaw)) * input.x).normalized()



func toggle_lock() -> void :
	if lock_mode == LOCK_OFF:
		return
	if lock_key != null:
		_clear_lock()
		lock_auto_off_until = Time.get_ticks_msec() + LOCK_AUTO_OFF_MS
		return
	if npcs_ref == null or dead or watching or (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):
		return
	_acquire_lock()



func toggle_auto_lock() -> void :
	if auto_lock_target != null:
		auto_lock_target = null
		auto_lock_changed.emit("Auto-attack off.")
		return
	if lock_key == null:
		auto_lock_changed.emit("Lock on to a target first (%s)." % Binds.key_name("lock_on"))
		return
	auto_lock_target = lock_key
	_afk_restart()
	auto_lock_changed.emit("Auto-attack on.")


func _step_auto_lock() -> void :
	if auto_lock_target == null:
		return
	if _afk_expired():
		return
	var targets: Dictionary = npcs_ref.lock_targets() if npcs_ref != null else {}
	if not dead and not watching and lock_mode != LOCK_OFF and lock_key != null and targets.has(lock_key):
		auto_lock_target = lock_key
	var t: Variant = targets.get(auto_lock_target) if lock_key == auto_lock_target and not dead and not watching and lock_mode != LOCK_OFF else null
	if t == null:
		auto_lock_target = null
		auto_lock_changed.emit("Auto-attack off: your target is gone.")
		return
	if combat_mode > 0 and not shot_in_range("n", auto_lock_target, Vector2(t.x, - t.z)):
		return
	if combat_mode == 0:
		var me: = Vector2(pos.x, - pos.y)
		var at: = Vector2(t.x, - t.z)
		if npcs_ref.melee_dist(auto_lock_target, me, at) > npcs_ref.melee_reach(auto_lock_target, swing_reach):
			return
	try_attack(true)




func shot_in_range(kind: String, key: Variant, target: Vector2) -> bool:
	var body: = 0.45
	if kind == "n" and npcs_ref != null:
		body = maxf(body, 0.5 * npcs_ref.footprint(int(npcs_ref.npcs.get(key, {}).get("id", -1))))
	return Vector2(pos.x, - pos.y).distance_to(target) <= swing_reach + body


func _auto_lock_in_range(key: Variant, target: Vector3) -> bool:
	return Vector2(pos.x, - pos.y).distance_to(Vector2(target.x, - target.z)) <= minf(LOCK_RANGE, maxf(AUTO_RETARGET_RANGE, npcs_ref.melee_reach(key, swing_reach)))


var _sight: = preload("res://click_walk.gd").new()




func _in_sight(key: Variant, at: Vector3) -> bool:
	_sight.player = self
	var me: = Vector2(pos.x, - pos.y)
	var t: = Vector2(at.x, - at.z)
	if me.distance_to(t) < 0.01 or _sight._clear(me, t, true):
		return true
	var r: float = 0.5 * npcs_ref.footprint(int(npcs_ref.npcs.get(key, {}).get("id", -1))) - 0.2 if npcs_ref != null else 0.0
	if r <= 0.3:
		return false
	var u: = (t - me).normalized()
	var side: = Vector2( - u.y, u.x) * r
	return _sight._clear(me, t - u * r, true) or _sight._clear(me, t + side, true) or _sight._clear(me, t - side, true)




func _afk_restart() -> void :
	afk_started_ms = Time.get_ticks_msec()
	auto_switch_paused = false



func _afk_expired() -> bool:
	if afk_started_ms == 0 or Time.get_ticks_msec() - afk_started_ms < AUTO_LOCK_MAX_MS:
		return false
	auto_lock_target = null
	if not auto_switch_paused:
		auto_switch_paused = true
		auto_lock_changed.emit("Auto-attack and Auto-switch target ended after 15 minutes. Lock on again to keep going.")
	return true


func _acquire_lock() -> void :
	_afk_restart()
	lock_idle_left = LOCK_IDLE_SECONDS
	var aim: = Vector2( - sin(cam_yaw), cos(cam_yaw))
	var me: = Vector2(pos.x, - pos.y)
	var targets: Dictionary = npcs_ref.lock_targets()
	var best_score: = INF
	var on_boss: = false
	var boss_angle: = INF
	for key in targets:
		var to: = Vector2(targets[key].x, - targets[key].z) - me
		if npcs_ref.is_boss(key) and to.length() <= LOCK_RANGE and absf(aim.angle_to(to)) <= LOCK_DIRECT and _in_sight(key, targets[key]):
			on_boss = true
			boss_angle = minf(boss_angle, absf(aim.angle_to(to)))
	for key in targets:
		var p3: Vector3 = targets[key]
		var d: = Vector2(p3.x, - p3.z) - me
		var angle: = absf(aim.angle_to(d))
		var priority: bool = npcs_ref.lock_priority(key)
		if d.length() > LOCK_RANGE or (angle > LOCK_CONE and not priority) or not _in_sight(key, p3):
			continue
		var first: bool = npcs_ref.is_boss(key) or ( not on_boss and angle <= LOCK_DIRECT)
		if _manual_only(key):
			if angle > LOCK_DIRECT:
				continue
			first = angle < boss_angle
		var wild_foe: = int(key) < 0 and _wild_players_first()
		var score: = angle * 2.0 + d.length() * 0.4 + (0.0 if first else 1000.0) - (5000.0 if priority else 0.0) - (10000.0 if wild_foe else 0.0)
		if score < best_score:
			best_score = score
			lock_key = key
	_lock_chosen = lock_key
	_show_lock_ring()



func _wild_players_first() -> bool:
	return wild_level > 0 and lock_players_first




func _take_wild_foe(targets: Dictionary) -> bool:
	var me: = Vector2(pos.x, - pos.y)
	var next: Variant = null
	var nearest: = LOCK_RANGE * LOCK_RANGE
	for key in targets:
		if int(key) >= 0:
			continue
		var target: Vector3 = targets[key]
		var distance: = me.distance_squared_to(Vector2(target.x, - target.z))
		if distance <= nearest and _in_sight(key, target):
			nearest = distance
			next = key
	if next == null:
		return false
	lock_key = next
	_lock_chosen = next
	lock_idle_left = LOCK_IDLE_SECONDS
	_show_lock_ring()
	return true



func lock_note(key: int, by_me: bool) -> void :
	lock_recent[key] = Time.get_ticks_msec()
	lock_activity(key)
	if by_me and key == lock_aimed and lock_mode == LOCK_ON_HIT and lock_key == null and ( not peaceful or training_dummy_near) and not dead and not watching and Time.get_ticks_msec() >= lock_auto_off_until:
		lock_key = key
		_lock_chosen = key
		lock_idle_left = LOCK_IDLE_SECONDS
		_show_lock_ring()



func lock_activity(key: Variant) -> void :
	if lock_key != null and key == lock_key:
		lock_idle_left = LOCK_IDLE_SECONDS



func _manual_only(key: Variant) -> bool:
	return npcs_ref != null and npcs_ref.has_method("lock_manual_only") and npcs_ref.lock_manual_only(key)



func _lock_engaged(key: Variant, now: int) -> bool:
	return (lock_recent.has(key) and now - int(lock_recent[key]) <= LOCK_FIGHT_MS) or npcs_ref.targeting_me.has(key)


func _show_lock_ring() -> void :
	if _lock_ring != null and not is_instance_valid(_lock_ring):
		_lock_ring = null
	if lock_key != null and _lock_ring == null:
		_lock_ring = MeshInstance3D.new()
		var ring: = TorusMesh.new()
		ring.inner_radius = 0.62
		ring.outer_radius = 0.72
		_lock_ring.mesh = ring
		var mat: = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.25, 0.15)
		_lock_ring.material_override = mat
		get_parent().add_child(_lock_ring)
	if lock_key != null:
		var t: Variant = npcs_ref.lock_targets().get(lock_key) if npcs_ref != null else null
		if t != null:
			_lock_ring.position = t + Vector3(0.0, 0.08, 0.0)
		_lock_ring.visible = true
		_lock_pulse()



func _lock_pulse() -> void :
	_lock_ring.scale = LOCK_RING_SCALE * 2.2
	var mat: StandardMaterial3D = _lock_ring.material_override
	mat.albedo_color = Color.WHITE
	var tw: = _lock_ring.create_tween().set_parallel()
	tw.tween_property(_lock_ring, "scale", LOCK_RING_SCALE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color", Color(1.0, 0.25, 0.15), 0.25)





func _cycle_lock(way: int) -> void :
	var me: = Vector2(pos.x, - pos.y)
	var targets: Dictionary = npcs_ref.lock_targets()
	if not targets.has(lock_key):
		return
	if _lock_chosen != lock_key:
		_lock_round.clear()
	_lock_round[lock_key] = true
	var aim: = Vector2( - sin(cam_yaw), cos(cam_yaw))
	var others: = []
	for key in targets:
		var d: = Vector2(targets[key].x, - targets[key].z) - me
		if key != lock_key and d.length() <= LOCK_RANGE and absf(aim.angle_to(d)) <= LOCK_CONE and _in_sight(key, targets[key]):
			others.append([0, d.length(), key])
	if others.is_empty():
		return
	others.sort_custom( func(a, b): return a[1] < b[1])
	var fresh: = others.filter( func(o): return not _lock_round.has(o[2]))
	if fresh.is_empty():
		_lock_round = {lock_key: true}
		fresh = others
	lock_key = fresh[0][2]
	_afk_restart()
	_lock_chosen = lock_key
	lock_idle_left = LOCK_IDLE_SECONDS
	_lock_pulse()



func _lock_turns() -> bool:
	return lock_key != null and lock_face and ( not sprinting or swing_left > 0.0) and not blocking and dash_left <= 0.0



func _lock_faces() -> bool:
	return _lock_turns() and swing_left <= 0.0 and face_hold <= 0.0



func _lock_gait(dir: Vector2) -> String:
	if not _lock_faces() and not first_person_active():
		return ""
	var ang: = Vector3(sin(facing), 0.0, cos(facing)).signed_angle_to(Vector3(dir.x, 0.0, - dir.y), Vector3.UP)
	var back_at: = 2.1 - (0.15 if _lock_gait_now == "back" else 0.0)
	var side_at: = 0.9 - (0.15 if _lock_gait_now == "left" or _lock_gait_now == "right" else 0.0)
	_lock_gait_now = "back" if absf(ang) > back_at else (("left" if ang > 0.0 else "right") if absf(ang) > side_at else "")
	return _lock_gait_now if _lock_gait_now != "" and character.has_anim(_lock_gait_now) else ""


func _clear_lock() -> void :
	lock_key = null
	lock_before_priority = null
	lock_idle_left = LOCK_IDLE_SECONDS
	if _lock_ring != null and is_instance_valid(_lock_ring):
		_lock_ring.visible = false



func _lock_priority_step(targets: Dictionary) -> void :
	if npcs_ref == null or (npcs_ref.lock_priority(lock_key) and targets.has(lock_key)):
		return
	if not targets.has(lock_key) and targets.has(lock_before_priority):
		lock_key = lock_before_priority
		lock_before_priority = null
		lock_idle_left = LOCK_IDLE_SECONDS
		_show_lock_ring()
		return
	var me: = Vector2(pos.x, - pos.y)
	for key in targets:
		if npcs_ref.lock_priority(key) and me.distance_to(Vector2(targets[key].x, - targets[key].z)) <= LOCK_RANGE and _in_sight(key, targets[key]):
			lock_before_priority = lock_key
			lock_key = key
			lock_idle_left = LOCK_IDLE_SECONDS
			_show_lock_ring()
			return



func _step_lock(delta: float) -> void :
	if lock_key == null:
		return


	var holds_player: = int(lock_key) < 0
	lock_idle_left = maxf(0.0, lock_idle_left - delta)
	if lock_idle_left <= 0.0 and not holds_player:
		_clear_lock()
		lock_aimed = null
		return
	if dead or watching or lock_mode == LOCK_OFF:
		_clear_lock()
		return
	var targets: Dictionary = npcs_ref.lock_targets() if npcs_ref != null else {}



	var player_held: = int(lock_key) < 0
	var auto_retarget: = not player_held and auto_lock_target != null and not targets.has(auto_lock_target)
	if auto_retarget:
		var next: Variant = null
		var nearest: = INF
		for key in targets:
			var target: Vector3 = targets[key]
			var distance: = Vector2(pos.x, - pos.y).distance_squared_to(Vector2(target.x, - target.z))
			if distance < nearest and not _manual_only(key) and _auto_lock_in_range(key, target) and _in_sight(key, target):
				nearest = distance
				next = key
		if next != null:
			lock_key = next
			auto_lock_target = next
			lock_idle_left = LOCK_IDLE_SECONDS
			_show_lock_ring()
	if not player_held and lock_nearest and _wild_players_first() and _take_wild_foe(targets):
		return
	if not auto_retarget and not player_held:
		_lock_priority_step(targets)
	if not auto_retarget and not player_held and lock_nearest and not _afk_expired() and not auto_switch_paused and not (_manual_only(lock_key) and targets.has(lock_key)) and not (npcs_ref != null and npcs_ref.lock_priority(lock_key)):
		var me: = Vector2(pos.x, - pos.y)
		var next: Variant = null
		var distance: = LOCK_RANGE * LOCK_RANGE
		var next_boss: = false
		var holding: = false
		var held_reach: = 0.0


		if targets.has(lock_key):
			var held: Vector3 = targets[lock_key]
			var held_distance: = me.distance_squared_to(Vector2(held.x, - held.z))
			if held_distance <= distance:
				distance = held_distance
				next = lock_key
				next_boss = npcs_ref.is_boss(lock_key)
				holding = true
				held_reach = sqrt(held_distance) - LOCK_SWITCH_MARGIN

		var chosen: bool = holding and _lock_chosen != null and _lock_chosen == lock_key
		for key in targets:
			var target: Vector3 = targets[key]
			var candidate: = me.distance_squared_to(Vector2(target.x, - target.z))
			if candidate > LOCK_RANGE * LOCK_RANGE or _manual_only(key):
				continue
			var boss: bool = npcs_ref.is_boss(key)
			var beats_held: bool = not holding or next != lock_key or (last_moving and sqrt(candidate) < held_reach)


			if (next == null or (boss and not next_boss and not chosen) or (boss == next_boss and candidate < distance - 0.0001 and beats_held)) and (key == lock_key or _in_sight(key, target)):
				distance = candidate
				next = key
				next_boss = boss
		if next != null and next != lock_key:
			if afk_started_ms == 0:
				afk_started_ms = Time.get_ticks_msec()
			lock_key = next
			_show_lock_ring()
	var t: Variant = targets.get(lock_key)
	if t == null:
		_clear_lock()
		return
	var d: = Vector2(t.x, - t.z) - Vector2(pos.x, - pos.y)
	if d.length() > LOCK_RANGE * 1.4 and not holds_player:
		_clear_lock()
		return
	if d.length() > 0.3:
		if lock_turn > 0.0 and not hold_mouse_free and not _middle_look and not _middle_down and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			cam_yaw = lerp_angle(cam_yaw, atan2( - d.x, d.y), 1.0 - exp( - lock_turn * delta))
		if _lock_turns() and face_hold <= 0.0:
			facing = lerp_angle(facing, atan2(d.x, - d.y), clampf(TURN_RATE * delta, 0.0, 1.0))
	_lock_ring.position = t + Vector3(0.0, 0.08, 0.0)



func _leave_seat() -> void :
	if seat_from == Vector2.INF:
		return
	if emote_loop != "":
		pos = Vector2(seat_from.x, - seat_from.y)
	seat_from = Vector2.INF
	seat_lift = 0.0
	emote_loop = ""
	if character != null:
		character.seat_clip = ""
		character.set_legs("")
		character.release()





func _jump_speed() -> float:
	_mantle_cap = INF
	if perch <= 0.0 or not SwimWater.wilderness_tile(floori(pos.x), floori( - pos.y)):
		return JUMP_V
	_mantle_cap = height_at(pos.x, - pos.y) + JUMP_APEX + WALL_STEP
	return sqrt(2.0 * GRAVITY * clampf(JUMP_APEX - perch, PERCH_HOP, JUMP_APEX))



func try_jump() -> void :
	if held:
		return
	if race_speed >= 0.0:
		if race_speed > 0.0 and not airborne and character != null and not (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):
			_jump_indoors = _indoors_under_roof()
			_leave_seat()
			airborne = true
			jump_v = JUMP_V
			_mantle_cap = INF
			jump_h = perch + 0.001
			perch = 0.0
			jump_requested.emit()
		return
	if swimming:
		return
	if character == null or dead or fly_mode or airborne or swing_left > 0.0 or dash_left > 0.0 or blocking or character.is_busy():
		return
	if (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):
		return

	var jump_cost: = 0.0 if peaceful else tu("jump", 6.0, "stam")
	if jump_cost > 0.0 and (stamina < jump_cost or exhausted_left > 0.0):
		return
	_leave_seat()
	_cancel_charge()
	if jump_cost > 0.0:
		spend_stamina(jump_cost)
	jump_requested.emit()
	_jump_indoors = _indoors_under_roof()
	airborne = true
	jump_v = _jump_speed()
	jump_h = perch + 0.001
	perch = 0.0
	var air_time: = 2.0 * JUMP_V / GRAVITY
	var anim: = "u_ninjajump_start" if character.has_anim("u_ninjajump_start") else ("a807" if last_moving else "a741")
	var way: = _move_dir()
	if way != Vector2.ZERO and character.has_anim(VAULT_CLIP) and vault_ahead(Vector2(pos.x, - pos.y), way):
		anim = VAULT_CLIP
	if character.has_anim(anim):
		var length: float = character.anim_length(anim)
		character.current_is_emote = false
		character.play_once(anim, maxf(length / (air_time * 0.95), 0.4))
	_deck_jump_off()




func _deck_jump_off() -> void :
	if deck_boat == null or not is_instance_valid(deck_boat) or sailing_driven:
		return
	var a: = Vector2(deck_pos.x, - deck_pos.y)
	var fwd: = Vector2(sin(facing), - cos(facing))
	var b: = a + fwd * 0.75
	if Vector2i(floori(b.x), floori(b.y)) == Vector2i(floori(a.x), floori(a.y)) or not _line_blocked(a, b):
		return
	deck_jump_off.emit(fwd)


func _start_plunge() -> void :
	if plunging or not airborne:
		return
	plunging = true
	jump_v = PLUNGE_V
	var aim: = Vector2( - sin(cam_yaw), cos(cam_yaw))
	var dir: = _assist_dir(aim, true)
	dir = _frozen_aim(dir)
	facing = atan2(dir.x, - dir.y)
	character.rotation.y = facing
	lunge_dir = dir
	var dive: = "u_ninjajump_idle_loop" if character.has_anim("u_ninjajump_idle_loop") else "a12199"
	if elden_clip("jump") != "" and _prof_on():
		dive = elden_clip("jump")
	if character.has_anim(dive):
		character.release()
		character.current_is_emote = false
		character.play_once(dive, 1.0)



func _box_top(b: Array, table: = low_tops) -> float:
	if b.size() == 5:
		return float(b[4])
	if b.size() > 4:
		return 0.0
	var top: = 0.0
	var mx: = (float(b[0]) + float(b[2])) * 0.5
	var mz: = (float(b[1]) + float(b[3])) * 0.5
	for ox in [-0.1, 0.1]:
		for oz in [-0.1, 0.1]:
			top = maxf(top, float(table.at((floori(mx + ox) * 16384 + floori(mz + oz)) * 4 + level, 0)) / 64.0)
	return top



func _world_swimming_at(east: float, north: float) -> bool:
	var above_water: = jump_h > 0.001 and ( not swimming or perch > 0.0)
	return not above_water and (_wet_at(east, north, level) or (swimming and level == 0 and SwimWater.under(floori(east), floori(north))))




func _water_heights(key: Vector3i, hs: PackedFloat32Array) -> PackedFloat32Array:
	if key.z == 0:
		var h0: PackedFloat32Array = regions.get(key, {}).get("h0", PackedFloat32Array())
		if h0.size() == hs.size():
			return h0
	return hs




func _wet_at(east: float, north: float, lv: int) -> bool:
	var tx: = floori(east)
	var ty: = floori(north)
	if not SwimWater.water(tx, ty, lv):
		return false
	var key: = Vector3i(tx >> 6, ty >> 6, lv)
	if not regions.has(key):
		return true
	var hs: = _water_heights(key, regions[key]["heights"])
	var wx: = tx - key.x * 64
	var wy: = ty - key.y * 64
	return not is_nan(SwimWater.surface(hs[wx * 65 + wy], hs[(wx + 1) * 65 + wy], hs[wx * 65 + wy + 1], hs[(wx + 1) * 65 + wy + 1], east - tx, north - ty))


func _mesh_support_abs(sh: Dictionary, east: float, north: float, from_abs: float, to_abs: float) -> float:
	var t: PackedFloat32Array = sh["t"]
	var best: = -1000000000.0
	if t.is_empty():
		return best
	if not sh.has("support_bounds"):
		var lo: = INF
		var hi: = - INF
		for i in range(2, t.size(), 3):
			lo = minf(lo, t[i])
			hi = maxf(hi, t[i])
		sh["support_bounds"] = Vector2(lo, hi)
	var bounds: Vector2 = sh["support_bounds"]
	if bounds.x > from_abs + 0.02 or bounds.y < to_abs - 0.001:
		return best
	for sample in 5:
		var offset: = Vector2(-0.1 if sample == 1 else 0.1 if sample == 2 else 0.0, -0.1 if sample == 3 else 0.1 if sample == 4 else 0.0)
		for i in CollisionIndex.tops(sh, east + offset.x, north + offset.y):
			var y: = _top_y(t, i, east + offset.x, north + offset.y)
			if not is_nan(y) and y <= from_abs + 0.02 and y >= to_abs - 0.001:
				best = maxf(best, y)
		if sample == 0 and best > -1000000000.0:
			return best
	return best



func _upper_floor_abs(from_abs: float, to_abs: float) -> float:
	if not low_hop or SwimWater.under(floori(pos.x), floori( - pos.y)) or sailing_driven or deck_boat != null or (pos.x >= 6656 and pos.x < 6784 and - pos.y >= 6656 and - pos.y < 6912):
		return -1000000000.0
	var tx: = floori(pos.x)
	var tz: = floori( - pos.y)
	if level == 0 and _cox_pillar_plaza(tx, tz):
		return -1000000000.0
	var best: = -1000000000.0
	for lv in range(level + 1, 4):
		var key: = Vector3i(floori(tx / 64.0), floori(tz / 64.0), lv)
		var reg: Dictionary = regions.get(key, {})
		if reg.is_empty():
			continue
		var tiles: PackedByteArray = reg["floor"]
		var i: = (tx - key.x * 64) * 64 + tz - key.y * 64
		if i >= tiles.size() or tiles[i] == 0:
			continue
		var h: = height_at(pos.x, - pos.y, lv)
		if h <= from_abs + 0.02 and h >= to_abs - 0.001:
			best = maxf(best, h)
	return best


func accept_floor(to_level: int) -> void :
	var feet: = height_at(pos.x, - pos.y) + jump_h
	var landed: = to_level > level and perch > 0.0 and not airborne and absf(feet - height_at(pos.x, - pos.y, to_level)) < 0.06
	level = to_level
	if landed:
		jump_h = 0.0
		perch = 0.0
		jump_v = 0.0
		_feet_ground = NAN


func _support_abs(from_abs: float, to_abs: float) -> float:
	var east: = pos.x
	var north: = - pos.y
	var ground: = height_at(east, north)
	var best: = _upper_floor_abs(from_abs, to_abs)
	if low_hop and not low_tops.is_empty():
		var kept: = jump_h
		jump_h = 0.0
		var boxes: = _solids_near(east, north, 2, false)
		jump_h = kept
		for b in boxes:
			var top: = _box_top(b)
			if top <= 0.0:
				continue
			var t_abs: = ground + top
			if t_abs > from_abs + 0.02 or t_abs < to_abs - 0.001:
				continue
			if top > CAVE_HOP and b.size() == 4 and _cave(floori((float(b[0]) + float(b[2])) * 0.5), floori((float(b[1]) + float(b[3])) * 0.5)):
				continue
			if _box_dist(b, east, north) < RADIUS:
				best = maxf(best, t_abs)
	var roof: = roof_at(east, north)
	if not is_nan(roof) and ground + roof <= from_abs + 0.02 and ground + roof >= to_abs - 0.001:
		best = maxf(best, ground + roof)
	var cx: = floori(east)
	var cz: = floori(north)
	for tx in range(cx - 1, cx + 2):
		for tz in range(cz - 1, cz + 2):
			var sh: Variant = _collision_shape(tx, tz)
			if sh == null:
				continue
			best = maxf(best, _mesh_support_abs(sh, east, north, ground + _climb(from_abs - ground, tx, tz), to_abs))
	return best



func _top_y(t: PackedFloat32Array, i: int, x: float, z: float) -> float:
	var ax: = t[i]
	var az: = t[i + 1]
	var bx: = t[i + 3]
	var bz: = t[i + 4]
	var cx: = t[i + 6]
	var cz: = t[i + 7]


	var x0: = minf(ax, minf(bx, cx))
	var x1: = maxf(ax, maxf(bx, cx))
	var z0: = minf(az, minf(bz, cz))
	var z1: = maxf(az, maxf(bz, cz))
	var ex: = (x1 - x0) * 0.04 + 1e-06
	var ez: = (z1 - z0) * 0.04 + 1e-06
	if x < x0 - ex or x > x1 + ex or z < z0 - ez or z > z1 + ez:
		return NAN
	var d: = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz)
	if absf(d) < 1e-09:
		return NAN
	var l1: = ((bz - cz) * (x - cx) + (cx - bx) * (z - cz)) / d
	var l2: = ((cz - az) * (x - cx) + (ax - cx) * (z - cz)) / d
	var l3: = 1.0 - l1 - l2
	if l1 < -0.02 or l2 < -0.02 or l3 < -0.02:
		return NAN
	return l1 * t[i + 2] + l2 * t[i + 5] + l3 * t[i + 8]



func _box_dist(b: Array, east: float, north: float) -> float:
	if b.size() == 8:
		var ax: = float(b[0])
		var az: = float(b[1])
		var sx: = float(b[2]) - ax
		var sz: = float(b[3]) - az
		var len2: = sx * sx + sz * sz
		var u: = 0.0 if len2 < 1e-12 else clampf(((east - ax) * sx + (north - az) * sz) / len2, 0.0, 1.0)
		return Vector2(east - (ax + u * sx), north - (az + u * sz)).length()
	return Vector2(clampf(east, float(b[0]), float(b[2])) - east, clampf(north, float(b[1]), float(b[3])) - north).length()



func stand_on_ground() -> void :
	stairs.active = {}
	jump_h = 0.0
	jump_v = 0.0
	perch = 0.0
	airborne = false
	falling = false
	plunging = false
	_feet_ground = NAN



func begin_floor_drop(east: float, north: float, to_level: int, feet: float) -> void :
	level = to_level
	jump_h = maxf(feet - height_at(east, north), 0.0)
	perch = 0.0
	_jump_indoors = false
	_feet_ground = NAN
	if jump_h > 0.0:
		if not airborne:
			jump_v = 0.0
		airborne = true
		falling = true


func _step_jump(delta: float) -> void :
	if seat_from != Vector2.INF and emote_loop != "":

		jump_h = 0.0
		jump_v = 0.0
		perch = 0.0
		airborne = false
		falling = false
		_roof_outside = false
		_feet_ground = NAN
		return
	if stairs.refresh(self, delta):
		return
	var east: = pos.x
	var north: = - pos.y


	var g_now: = height_at(east, north)
	var moved: = Vector2(east, north).distance_to(_feet_at) if not is_nan(_feet_ground) else 0.0


	if moved >= 2.0 or _feet_level != level or jump_h <= 0.0:
		_roof_outside = false
	var roof_from_above: = false
	var previous_roof_abs: = NAN
	if not _jump_indoors and not is_nan(_feet_ground) and _feet_level == level and moved < 2.0:
		var previous_roof: = roof_at(_feet_at.x, _feet_at.y)
		if not is_nan(previous_roof):
			previous_roof_abs = _feet_ground + previous_roof
			roof_from_above = _feet_ground + jump_h >= previous_roof_abs - 0.02
			if roof_from_above:
				_roof_outside = true
			var next_roof: = roof_at(east, north)
			if roof_from_above and not is_nan(next_roof) and _feet_ground + jump_h < g_now + next_roof and g_now + next_roof > previous_roof_abs + moved * ROOF_SLOPE + 0.02:

				east = _feet_at.x
				north = _feet_at.y
				pos = Vector2(east, - north)
				g_now = _feet_ground
				moved = 0.0
	var drop: = 0.0
	if not is_nan(_feet_ground) and _feet_level == level and deck_boat == null and not sailing_driven and not fly_mode and Vector2(east, north).distance_to(_feet_at) < 2.0:
		drop = _feet_ground - g_now
	_feet_ground = g_now
	_feet_at = Vector2(east, north)
	_feet_level = level
	if airborne:
		jump_h += drop
	elif perch <= 0.0 and drop > LEDGE:
		_jump_indoors = _indoors_under_roof()
		airborne = true
		falling = true
		jump_v = 0.0
		jump_h = drop
		return
	if not airborne:
		var g: = height_at(east, north)
		var feet: = g + jump_h
		if perch > 0.0:
			var s: = _support_abs(feet + 0.02, feet - 0.03)
			var roof: = roof_at(east, north)
			if not is_nan(roof) and moved < 2.0 and absf(g + roof - feet) <= maxf(0.03, moved * ROOF_SLOPE + 0.02) and g + roof >= s - 0.001:
				s = g + roof
			if s < -100000000.0:
				_jump_indoors = _indoors_under_roof()
				airborne = true
				jump_v = 0.0
				perch = 0.0
			else:
				jump_h = s - g
				perch = jump_h
				return
		else:
			var up: = _support_abs(feet + WALL_STEP, feet + 0.02)
			if up > -100000000.0 and up - g > 0.0:
				jump_h = up - g
				perch = jump_h
			return
	var from_abs: = height_at(east, north) + jump_h
	jump_v -= GRAVITY * delta * (1.8 if plunging else 1.0)
	jump_h += jump_v * delta
	if jump_v > 0.0:
		var ceiling: = _upper_floor_abs(height_at(east, north) + jump_h, from_abs + 0.001)
		if ceiling > -100000000.0:
			jump_h = ceiling - height_at(east, north) - 0.05
			jump_v = 0.0
	var over: = roof_at(pos.x, - pos.y)
	if not is_nan(over):
		if _jump_indoors:
			if jump_v > 0.0 and from_abs - height_at(east, north) < over - 0.05 and jump_h > over - 0.05:
				jump_h = over - 0.05
				jump_v = 0.0
		elif jump_h < over and (jump_h + ROOF_MANTLE >= over or (roof_from_above and g_now + over <= previous_roof_abs + moved * ROOF_SLOPE + 0.02)) and not plunging:
			jump_h = over
			perch = over
			jump_v = 0.0
			airborne = false
			falling = false
			return
	if plunging:
		var from: = Vector2(pos.x, - pos.y)
		var q: = _move_clear(from, from + lunge_dir * PLUNGE_FORWARD * delta)
		pos = Vector2(q.x, - q.y)
		var g_moved: = height_at(pos.x, - pos.y)
		jump_h += g_now - g_moved
		_feet_ground = g_moved
		_feet_at = Vector2(pos.x, - pos.y)
	if jump_v < 0.0:
		var g2: = height_at(pos.x, - pos.y)


		var support_from: = from_abs
		if low_hop and not falling and not plunging and jump_v >= - GRAVITY * delta * 2.0:
			support_from = maxf(from_abs, minf(from_abs + WALL_STEP, _mantle_cap))
			if _jump_indoors and not is_nan(over):
				support_from = minf(support_from, g2 + over - 0.05)
		var s2: = _support_abs(support_from, g2 + jump_h)
		if s2 > -100000000.0:
			jump_h = s2 - g2
			perch = jump_h
			jump_v = 0.0
			airborne = false
			if plunging:
				plunging = false
				_land_slam()
			return
	if jump_h <= 0.0:
		jump_h = 0.0
		perch = 0.0
		airborne = false
		_landed(falling)
		falling = false
		if plunging:
			plunging = false
			_land_slam()



func _swim_clip(fallback: String) -> String:
	if airborne and (falling or swimming) and character != null and character.has_anim(FALL_CLIP):
		return FALL_CLIP
	return _anim("a772", fallback) if swimming else _anim(run_anim, "run")


func _landed(fell: bool) -> void :
	if world_swimming_enabled:
		swimming = _world_swimming_at(pos.x, - pos.y)
	if swimming:
		FX.gfx_burst(get_parent(), SPLASH_GFX, position)
		var sfx = get_parent().get("sfx") if get_parent() != null else null
		if sfx != null:
			sfx.play_at("c_water_plop", position)
	elif fell and character != null and character.has_anim(FALL_END_CLIP) and not character.is_busy():
		character.current_is_emote = false
		character.play_once(FALL_END_CLIP, 1.6)


func _land_slam() -> void :
	swing_total = 0.5
	swing_left = 0.5
	combo_clock = 0.0
	var slam: = "u_ninjajump_land" if character.has_anim("u_ninjajump_land") else "a406"
	if elden_clip("land") != "" and _prof_on():
		slam = elden_clip("land")
	if character.has_anim(slam):
		character.release()
		character.current_is_emote = false
		character.play_once(slam, maxf(character.anim_length(slam) / 0.5, 0.8))
	FX.shockwave(get_parent(), position, 2.5)
	shake(0.22, 0.28)
	server_swing_seq = -1
	swing_request_id += 1
	swing_requested.emit(PI - facing, 0, true)
	spend_stamina(tu("finisher", 8.0, "stam") * tu("cost", 1.0))



func set_gear(msg: Dictionary) -> void :
	heavy = bool(msg.get("heavy", false))
	rolls = bool(msg.get("rolls", false))
	if not heavy:
		_cancel_charge()
	swing_seconds = float(msg["swing"])
	attack_anim = str(msg["anim"])
	alternate_anim = str(msg.get("altanim", ""))
	next_alt = false if int(msg.get("wid", -1)) != weapon_id else bool(msg.get("altnext", false))
	stand_anim = str(msg.get("stand", "ready"))
	walk_anim = str(msg.get("walk", "walk"))
	run_anim = str(msg.get("run", "run"))
	block_anim = str(msg.get("block", "a424"))
	spec_anim = str(msg.get("specanim", ""))
	spec_secs = float(msg.get("specsecs", 0.0))
	var snd: Array = msg.get("snd", [])
	swing_sounds = [str(snd[0]), str(snd[1]), str(snd[2])] if snd.size() >= 3 else ["", "", ""]
	spec_cost = int(msg.get("spec", 0))
	spec_instant = bool(msg.get("specinstant", false))
	spec_self = bool(msg.get("specself", false))
	spec_armed = spec_queued and spec_cost > 0 and not spec_instant

	var weapon_now: = str(msg.get("weapon", ""))
	if weapon_now != weapon_name:
		if swing_left > 0.0 and swing_total - swing_left > swing_total * clampf(tu("hit", 0.2), 0.02, 0.7) + 0.04 and tu("cancel", 0.0, "stack") >= 0.5:
			swing_left = 0.0
			combo_buffered = false
		weapon_name = weapon_now
	weapon_class = str(msg.get("cls", weapon_class))
	weapon_kind = str(msg.get("kind", weapon_class))
	weapon_id = int(msg.get("wid", -1))
	prof_class = str(msg.get("pcls", weapon_class))
	profile_overrides = msg.get("profile_anims", {})
	cast_wu = float(msg.get("castwu", 0.45))
	cast_speed = maxf(float(msg.get("castspeed", 1.0)), 0.01)
	cast_tot = float(msg.get("casttot", -1.0))
	var sg: Array = msg.get("specgfx", [-1, -1])
	spec_gfx = int(sg[0])
	spec_target_gfx = int(sg[1])
	combo_anims = msg.get("combo", [])
	swing_reach = float(msg["reach"])
	swing_arc = float(msg.get("arc", 140.0))
	combat_mode = int(msg.get("mode", 0))
	aim_range = swing_reach if combat_mode > 0 else AIM_RANGE



func _anim(anim_name: String, fallback: String) -> String:
	return anim_name if character.has_anim(anim_name) else fallback



func play_oneshot(anim_name: String, speed: = 1.0, emote: = false) -> void :
	if character == null or dead or swing_left > 0.0 or not character.has_anim(anim_name):
		return
	if emote_loop == anim_name or (character.current == anim_name and character.is_busy()):
		return
	character.release()
	character.current_is_emote = emote
	character.play_once(anim_name, speed)
	_hand_anim = ""
	if not emote and GatherTools.hands_for(anim_name) != Vector2i.ZERO:

		_hand_anim = anim_name
		_hand_until = Time.get_ticks_msec() + int((character.anim_length(anim_name) / maxf(speed, 0.1) + HAND_LINGER) * 1000.0)



func play_emote(anim_name: String, loops: bool, step: = 0, lift: = 0.0, seat_yaw: = NAN, from: = Vector2.INF) -> void :
	if character == null or dead or not character.has_anim(anim_name):
		return
	gather_anim = ""
	gather_srv = ""
	character.release()
	character.current_is_emote = true
	emote_loop = anim_name if loops else ""
	emote_step = step
	seat_lift = lift if loops else 0.0
	seat_from = from if loops else Vector2.INF
	if seat_from != Vector2.INF:
		_step_jump(0.0)
	if not is_nan(seat_yaw):

		facing = atan2( - sin(cam_yaw), - cos(cam_yaw)) if seat_yaw < -9.0 else PI - seat_yaw




func stop_loops() -> void :
	gather_anim = ""
	gather_srv = ""
	emote_loop = ""
	cross_left = 0.0
	if character != null and not dead:
		character.release()



func play_block() -> void :
	if character == null or dead or swing_left > 0.0 or character.is_busy():
		return
	if character.has_anim(block_anim):
		character.current_is_emote = false
		character.play_once(block_anim, maxf(character.anim_length(block_anim) / 0.45, 0.8))




func on_worn(worn: Array, meta: Dictionary) -> void :
	_worn_last = worn
	_meta_last = meta
	var wanted: = {}
	for slot in worn.size():
		var id: int = int(worn[slot][0])
		if id > 0 and meta.has(id) and meta[id].has("m"):
			wanted[slot] = id
	for slot in character.attachments.keys():
		if slot is int and not wanted.has(slot):
			character.remove_attachment(slot)
	for slot in wanted:
		_ensure_attachment(slot, wanted[slot])

	var kit_part: = {4: "torso", 6: "arms", 7: "legs", 8: "hair", 9: "hands", 10: "feet", 11: "jaw"}
	var hidden: Array = []
	for slot in wanted:
		var m: Dictionary = meta[wanted[slot]]
		for s in [slot, int(m.get("w2", -1)), int(m.get("w3", -1))]:
			if kit_part.has(s) and not (kit_part[s] in hidden):
				hidden.append(kit_part[s])


		if (8 in [int(m.get("w2", -1)), int(m.get("w3", -1))]) and not ("head" in hidden) and not m.has("face"):
			hidden.append("head")
	character.set_hidden_parts(hidden)
	if _hands.x > 0:
		_ensure_attachment(GatherTools.WEAPON_SLOT, _hands.x)
	if _hands.y > 0:
		_ensure_attachment(GatherTools.OFF_HAND_SLOT, _hands.y)



var look: Array = []
var _worn_type: = 0


func on_look(saved: Array) -> void :
	look = saved
	character.set_look(look)
	if character._look_type != _worn_type:
		_worn_type = character._look_type
		if not _worn_last.is_empty():
			on_worn(_worn_last, _meta_last)




func _sync_gather_tool() -> void :
	var anim: = gather_anim if gather_anim != "" else gather_srv
	if anim == "" and _hand_anim != "":
		if Time.get_ticks_msec() < _hand_until and not last_moving and swing_left <= 0.0:
			anim = _hand_anim
		else:
			_hand_anim = ""
	var want: Vector2i = GatherTools.hands_for(anim) if not dead else Vector2i.ZERO
	if want == _hands:
		return
	_hands = want
	if not _worn_last.is_empty():
		on_worn(_worn_last, _meta_last)
	else:
		if want.x > 0:
			_ensure_attachment(GatherTools.WEAPON_SLOT, want.x)
		if want.y > 0:
			_ensure_attachment(GatherTools.OFF_HAND_SLOT, want.y)


func _ensure_attachment(slot: int, id: int) -> void :
	var path: String = character.wear_path(id)
	if Bundle.has(path):
		character.add_attachment(slot, path)
		wear_requests.erase(id)
		return

	character.remove_attachment(slot)
	if wear_requests.has(id):
		return
	WearExport.start(id, path)
	wear_requests[id] = [slot, path]


func _check_wear_requests() -> void :
	for id in wear_requests.keys():
		var r: Array = wear_requests[id]
		if FileAccess.file_exists(r[1]):
			if character.add_attachment(r[0], r[1]):
				wear_requests.erase(id)
		elif WearExport.gave_up(id):
			wear_requests.erase(id)
		else:
			WearExport.start(id, r[1])



func _process_race(delta: float) -> void :
	sprinting = false
	blocking = false
	charging = false
	attack_down = false
	charge_down = false
	swing_left = 0.0
	dash_left = 0.0
	hop_h = 0.0
	roll_u = -1.0
	plunging = false
	if race_speed == 0.0:
		jump_h = 0.0
		airborne = false
		jump_v = 0.0
		perch = 0.0
	else:
		_step_jump(minf(delta, 0.1))
	cross_left = 0.0
	cross_lift = 0.0
	fly_alt = 0.0
	var input: = _input_vector()
	last_moving = input.length_squared() > 0.0001 and race_speed > 0.0
	if last_moving:
		var direction: = (Vector2( - sin(cam_yaw), cos(cam_yaw)) * input.y + Vector2(cos(cam_yaw), sin(cam_yaw)) * input.x).normalized()
		var step: = direction * race_speed * minf(delta, 0.1)
		var p: = Vector2(pos.x, - pos.y)
		p = _move_clear(p, p + Vector2(step.x, 0.0))
		p = _move_clear(p, p + Vector2(0.0, step.y))
		pos = Vector2(p.x, - p.y)
		facing = lerp_angle(facing, atan2(direction.x, - direction.y), clampf(TURN_RATE * delta, 0.0, 1.0))
	character.play(_anim(run_anim, "run") if last_moving else _anim(stand_anim, "ready"), 1.2 if last_moving else 1.0)
	character.set_legs("")
	if wear_requests.size() > 0 and Engine.get_process_frames() % 30 == 0:
		_check_wear_requests()
	_apply_transform()
	_update_camera()

func _apply_transform() -> void :
	if _deck_swap:
		return
	if first_person_active() and not character.is_busy() and emote_loop == "" and gather_anim == "" and gather_srv == "" and cross_left <= 0.0 and not sailing_driven:
		facing = cam_yaw + PI - (deck_boat.rotation.y if deck_boat != null else 0.0)
	var north: = - pos.y
	var floor_height: = height_at(pos.x, north)
	if cross_left > 0 and cross_course == "gnome" and cross_anim == "a762" and level == 0:
		floor_height = balance_surface_height(pos.x, north, floor_height)
	if cross_left > 0.0 and cross_rope:
		floor_height = preload("res://zipline.gd").feet_at(pos.x, north)
	if cross_left > 0.0 and cross_line:
		floor_height = lerpf(cross_line_h0, cross_line_h1, clampf(1.0 - cross_left / cross_total, 0.0, 1.0))
	if fly_alt == 0.0 and cross_left <= 0.0 and not sailing_driven and deck_boat == null:
		floor_height -= snow_sink(pos.x, north)
	position = Vector3(pos.x, floor_height + fly_alt + jump_h + hop_h + cross_lift + (seat_lift if emote_loop != "" else 0.0), pos.y)
	if roll_u >= 0.0:

		var b: = Basis(Vector3.UP, facing + (deck_boat.rotation.y if deck_boat != null else 0.0)) * Basis(Vector3.RIGHT, - TAU * roll_u)
		var centre: = Vector3(0, 0.55, 0)
		character.transform = Transform3D(b, centre + Vector3(0, 0.22 * sin(PI * roll_u), 0) - b * centre)
		return
	if character.position != Vector3.ZERO:
		character.position = Vector3.ZERO
	character.rotation = Vector3(0, facing + (deck_boat.rotation.y if deck_boat != null else 0.0), 0)


func balance_surface_height(east: float, north: float, floor_height: float) -> float:
	var game: = get_parent()
	var map = game.get("world_pack") if game != null else null
	return map.gnome_log_height(east, north, floor_height) if map != null and map.ok else floor_height


func shake(amount: float, seconds: float) -> void :
	if shake_scale <= 0.0:
		return
	shake_amount = maxf(shake_amount, amount)
	shake_time = maxf(shake_time, seconds)
	shake_total = maxf(shake_time, 0.01)


func _zoom_camera(inward: bool) -> void :
	if cam_style == 2:
		if not inward:
			cam_style = _cam_third_style
			cam_distance = CAM_ZOOM_MIN
			camera_style_changed.emit(cam_style)
		return
	var distance: = cam_distance * (CAM_ZOOM_STEP if inward else 1.0 / CAM_ZOOM_STEP)
	cam_distance = clampf(distance, CAM_ZOOM_MIN, CAM_ZOOM_MAX)
	if inward and first_person_enabled and distance <= CAM_ZOOM_MIN and not watching and spectate == null and cam_follow_view:
		cam_style = 2
		camera_style_changed.emit(cam_style)




func _posed_camera_eye() -> Vector3:

	var body: = preload("res://character_body_mesh.gd").source(character.mi.mesh)
	var eyes: Array = body.get_meta("eye_at", [])
	if eyes.size() < 2:
		if _cam_eye_fallback.is_empty():
			_cam_eye_fallback = OsrsCharacter.compose(OsrsCharacter.default_look(0))["eye_at"]
		eyes = _cam_eye_fallback
	var rest: Vector3 = ((eyes[0] as Vector3) + (eyes[1] as Vector3)) * 0.5
	var q: = preload("res://weapon_skin_fx.gd").label_transform(character, 1) * rest
	var units: Vector3 = body.surface_get_material(0).get_shader_parameter("rs")

	return transform.basis * to_local(character.to_global(Vector3(q.x, - q.y, - q.z) * units + character._mount_seat))


func first_person_active() -> bool:
	return first_person_enabled and cam_style == 2 and cam_follow_view and not watching and spectate == null and not dead and (character == null or character._npc_form == null)


func _first_person_camera_position() -> Vector3:
	var forward: = Vector3( - sin(cam_yaw), 0, - cos(cam_yaw))
	if character != null and character.mi != null:
		return position + _posed_camera_eye() + forward * 0.08
	var seat: Vector3 = character._mount_seat if character != null else Vector3.ZERO
	return position + Vector3(0, CAM_HEIGHT, 0) + seat + forward * 0.28



func refresh_first_person_pose() -> void :
	if not first_person_active() or _cam_near_saved < 0.0:
		return
	var at: = _first_person_camera_position()
	cam.position += at - _cam_first_position
	cam.rotation = Vector3( - cam_pitch, cam_yaw, 0)
	_cam_first_position = at


func _update_camera() -> void :
	if free_camera or _deck_swap:
		return
	var first: = first_person_active()
	if character != null:
		character.set_first_person_view(first)
	if first:
		if _cam_near_saved < 0.0:
			_cam_near_saved = cam.near
		cam.near = 0.04
		_cam_first_position = _first_person_camera_position()
		cam.position = _cam_first_position
		cam.rotation = Vector3( - cam_pitch, cam_yaw, 0)
		_cam_dist_now = -1.0
		_shake_camera()
		return
	if _cam_near_saved >= 0.0:
		cam.near = _cam_near_saved
		_cam_near_saved = -1.0
	cam_pitch = clampf(cam_pitch, cam_pitch_min, 1.25)
	var target: = (spectate.position if spectate != null and is_instance_valid(spectate) else position) + Vector3(0, CAM_HEIGHT, 0)
	var off: = Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_distance
	var shoulder: = Vector3(cos(cam_yaw), 0, - sin(cam_yaw)) * (minf(1.6, cam_distance * 0.5) * clampf(cam_shoulder_offset, 0.0, 1.0) if cam_style == 1 else 0.0)
	if sailing_at_helm:
		shoulder *= 2
	off += shoulder
	var ray_length: = off.length()
	var dir: = off.normalized()


	var dist: = ray_length
	var prev: = Vector2(target.x, - target.z)
	var steps: = int(ceil(ray_length / 0.2))
	for i in range(1, steps + 1):
		if not cam_collide or not (cam_collide_on or cam_walls):
			break
		var t: = minf(i * 0.2, ray_length)
		var q: = target + dir * t
		var qn: = Vector2(q.x, - q.z)
		var ground_q: = height_at(qn.x, qn.y)
		if q.y - ground_q < CAM_CLEARANCE and _line_blocked(prev, qn):
			dist = maxf(t - 0.6, 1.2)
			break
		prev = qn


	var dt: = get_process_delta_time()
	if _cam_dist_now < 0.0:
		_cam_dist_now = dist
	_cam_dist_now = minf(_cam_dist_now, ray_length)
	if dist < _cam_dist_now:
		_cam_block += dt
		if _cam_block >= 0.12:
			_cam_dist_now = lerpf(_cam_dist_now, dist, 1.0 - exp( - cam_in_rate * dt))
			_cam_hold = 0.6
	elif dist > _cam_dist_now:
		_cam_block = 0.0
		_cam_hold -= dt
		if _cam_hold <= 0.0:
			_cam_dist_now = lerpf(_cam_dist_now, dist, 1.0 - exp( - cam_out_rate * dt))
	dist = _cam_dist_now
	var p: = target + dir * dist
	var ground: = height_at(p.x, - p.z) + 0.4
	if p.y < ground and sky == null:
		p.y = ground
	cam.position = p


	cam.look_at(target + shoulder * (dist / ray_length))
	_shake_camera()


func _shake_camera() -> void :
	if shake_time > 0.0:

		cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake_amount * shake_scale * clampf(shake_time / shake_total, 0.0, 1.0)
		shake_time -= get_process_delta_time()
		if shake_time <= 0.0:
			shake_amount = 0.0


func _line_blocked(a: Vector2, b: Vector2) -> bool:

	var ta: = Vector2i(int(floor(a.x)), int(floor(a.y)))
	var tb: = Vector2i(int(floor(b.x)), int(floor(b.y)))
	if cam_through.has(tb) or cam_through.has(ta):
		return false
	if tile_flags(tb.x, tb.y) & 16:
		return true
	if ta == tb:
		return false
	var fa: = tile_flags(ta.x, ta.y)
	if tb.x > ta.x and (fa & 2): return true
	if tb.x < ta.x and (fa & 8): return true
	if tb.y > ta.y and (fa & 1): return true
	if tb.y < ta.y and (fa & 4): return true
	return false



func requested_walking() -> bool:
	return swimming or (( not free_camera and Binds.down("walk")) != walk_mode)

func server_run_energy(value: int, active: bool) -> void :
	travel_energy = clampi(value, 0, 10000)
	travel_active = active


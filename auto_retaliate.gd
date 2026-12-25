extends RefCounted






var player
var input: = Vector2.ZERO
var enabled: = true
var kind: = ""
var key: = -1
var floor_at_start: = 0
var manual_until: = 0
var route: = preload("res://click_walk.gd").new()
var next_route: = 0
var last_goal: = Vector2.INF
var missing_since: = 0
var route_fails: = 0
var settled: = false
var pending_kind: = ""
var pending_key: = -1
var pending_until: = 0
var noted: = 0
var seen_until: = 0

const MISSING_GRACE_MS: = 1500
const CLOSE_GAP: = 0.5
const MAX_ROUTE_FAILS: = 5
const SEEN_MS: = 4000
const PENDING_MS: = 3000

func cancel(manual: = false) -> void :
	kind = ""
	key = -1
	route.cancel()
	last_goal = Vector2.INF
	input = Vector2.ZERO
	missing_since = 0
	route_fails = 0
	settled = false
	seen_until = 0
	if manual:
		manual_until = Time.get_ticks_msec() + 600

func target() -> Dictionary:
	if player == null or player.npcs_ref == null or key < 0:
		return {}
	var view = player.npcs_ref
	var table: Dictionary = view.npcs if kind == "n" else view.others
	var row: Dictionary = table.get(key, {})
	if row.is_empty() or int(row.get("hp", 0)) <= 0 or view.off_floor(row):
		return {}
	if kind == "n" and not bool(view.attackable.get(key, false)):
		return {}
	return row


func _idle() -> bool:
	return player.swing_left <= 0.0 and not player.last_moving and Time.get_ticks_msec() >= manual_until and not (player.click_walk != null and player.click_walk.active())


func _dead() -> bool:
	if player == null or player.npcs_ref == null or key < 0:
		return true
	var view = player.npcs_ref
	var row: Dictionary = (view.npcs if kind == "n" else view.others).get(key, {})
	return not row.is_empty() and int(row.get("hp", 0)) <= 0




func note(attacker_kind: String, attacker: int) -> void :
	noted += 1
	if not enabled or attacker < 0 or attacker_kind not in ["n", "p"]:
		return
	if kind != "":
		if attacker_kind == kind and attacker == key:
			seen_until = Time.get_ticks_msec() + SEEN_MS
		if not target().is_empty():
			return
		cancel()


	if player == null or player.dead or player.watching or player.peaceful:
		return
	if not _idle():


		pending_kind = attacker_kind
		pending_key = attacker
		pending_until = Time.get_ticks_msec() + PENDING_MS
		return
	pending_kind = ""
	kind = attacker_kind
	key = attacker
	if player.lock_key != null:
		kind = _lock_kind()
		key = _lock_id()
		if target().is_empty():
			kind = attacker_kind
			key = attacker
	floor_at_start = player.level
	route.player = player
	next_route = 0
	missing_since = 0
	route_fails = 0
	settled = false
	seen_until = Time.get_ticks_msec() + SEEN_MS if (kind == attacker_kind and key == attacker) else 0
	if target().is_empty():
		cancel()


func engage(target_kind: String, target_key: int) -> void :
	if kind == target_kind and key == target_key:
		seen_until = Time.get_ticks_msec() + SEEN_MS
	if not enabled or target_key < 0 or (kind == target_kind and key == target_key):
		return
	if player == null or player.dead or player.watching or player.peaceful or Time.get_ticks_msec() < manual_until:
		return
	if player.click_walk != null and player.click_walk.active():
		return
	if player.lock_key != null and (target_kind != _lock_kind() or target_key != _lock_id()):
		return
	cancel()
	kind = target_kind
	key = target_key
	floor_at_start = player.level
	route.player = player
	seen_until = Time.get_ticks_msec() + SEEN_MS
	if target().is_empty():
		cancel()

func step(yaw: float) -> Vector2:
	if kind == "" and pending_kind != "" and player != null and _idle():
		var pk: = pending_kind
		pending_kind = ""
		if Time.get_ticks_msec() < pending_until:
			note(pk, pending_key)
	if kind == "":
		return Vector2.ZERO
	if not enabled or player.dead or player.watching or player.peaceful or player.sailing_driven or player.sky != null or player.level != floor_at_start:
		cancel()
		return Vector2.ZERO
	var now: = Time.get_ticks_msec()
	if player.lock_key != null and (kind != _lock_kind() or key != _lock_id()):
		var was_kind: = kind
		var was_key: = key
		kind = _lock_kind()
		key = _lock_id()
		if target().is_empty():
			kind = was_kind
			key = was_key
		else:
			route.cancel()
			last_goal = Vector2.INF
			settled = false
			seen_until = 0
	var row: = target()
	if row.is_empty():
		if _dead():
			cancel()
			return Vector2.ZERO
		if missing_since == 0:
			missing_since = now
		elif now - missing_since > MISSING_GRACE_MS:
			cancel()
		return Vector2.ZERO
	missing_since = 0
	var node: Node3D = row["node"]
	var goal: = Vector2(node.position.x, - node.position.z)
	var me: = Vector2(player.pos.x, - player.pos.y)
	if me.distance_to(goal) > player.LOCK_RANGE:
		cancel()
		return Vector2.ZERO
	var radius: = 0.45
	if kind == "n":
		radius = 0.2 + 0.25 * player.npcs_ref.footprint(int(row["id"]))
	var shot: bool = player.combat_mode > 0

	var dist: float = player.npcs_ref.melee_dist(key, me, goal) if kind == "n" and not shot else me.distance_to(goal)


	var walk_to: = goal
	if kind == "n" and not shot and me.distance_to(goal) > radius:
		walk_to = goal + (me - goal).normalized() * radius
	var reach: float = player.swing_reach + radius
	if kind == "n" and player.npcs_ref.far_reach.has(key):
		reach = player.npcs_ref.melee_reach(key, player.swing_reach)
		radius = reach


	var in_reach: bool = player.shot_in_range(kind, key, goal) if shot else (dist <= reach)
	if not in_reach:
		settled = false

	if in_reach and (shot or dist <= minf(reach, radius + CLOSE_GAP) or settled or player.frozen_left > 0.0) and ((shot and now < seen_until) or route._clear(me, walk_to)):
		route.cancel()
		last_goal = Vector2.INF
		player.try_attack(true)
		return Vector2.ZERO
	if player.frozen_left > 0.0:
		return Vector2.ZERO
	if now >= next_route and (last_goal == Vector2.INF or walk_to.distance_to(last_goal) >= 0.5 or not route.active()):
		next_route = now + 600
		last_goal = walk_to
		if route.go(walk_to.x, walk_to.y):
			route_fails = 0
		else:
			route_fails += 1
			settled = true
			if route_fails >= MAX_ROUTE_FAILS:
				cancel()
			return Vector2.ZERO
	var input: = route.steer(yaw)
	if not route.active():
		last_goal = Vector2.INF
		settled = true
	return input



func _lock_kind() -> String:
	return "p" if int(player.lock_key) < 0 else "n"

func _lock_id() -> int:
	return -1 - int(player.lock_key) if int(player.lock_key) < 0 else int(player.lock_key)

extends RefCounted




const FX: = preload("res://fx.gd")
const FADE: = 0.18
const W: = FX.SPLAT_W
const H: = FX.SPLAT_H

const SLOTS: = [Vector2(0, 0), Vector2( - W, 0), Vector2(W, 0), Vector2(0, H), Vector2( - W, H), Vector2(W, H), Vector2(0, 2.0 * H), Vector2( - W, 2.0 * H), Vector2(W, 2.0 * H)]
const STACK_LIFT: = 1.32
const FRONT: = 3
const OTHERS: = {0: 9, 1: 10}


const TIMES: = [0.5, 0.8, FX.SPLAT_HOLD, 1.5, 2.0, 3.0]

static var grid: = true
static var others: = true
static var colours: = true
static var first: = true
static var time: = FX.SPLAT_HOLD
static var _until: = {}
static var _own: = {}
static var _nodes: = {}



static func apply(side: Node) -> void :
	const Mods: = preload("res://mods.gd")
	grid = Mods.on(side, "hc_grid")
	others = Mods.on(side, "hc_others")
	colours = Mods.on(side, "hc_colours")
	first = Mods.on(side, "hc_first")
	time = TIMES[clampi(int(side.settings.get("hc_time", 2)), 0, TIMES.size() - 1)]



static func theirs(e: Array, my_slot: int) -> bool:
	var dealt: = str(e[4]) == "p" and int(e[5]) >= 0
	var taken: = str(e[1]) == "p"
	var mine: = (dealt and int(e[5]) == my_slot) or (taken and int(e[2]) == my_slot)
	return (dealt or taken) and not mine


static func shown(e: Array, my_slot: int) -> bool:
	return others or not theirs(e, my_slot)



static func tint(e: Array, kind: int, my_slot: int) -> int:
	return OTHERS.get(kind, kind) if colours and theirs(e, my_slot) else kind




static func free_slot(target: Variant, now: int, mine: = true) -> int:
	if not _until.has(target):
		var none: = PackedInt64Array()
		none.resize(SLOTS.size())
		_until[target] = none
		var nobody: = PackedByteArray()
		nobody.resize(SLOTS.size())
		_own[target] = nobody
		var nodes: = []
		nodes.resize(SLOTS.size())
		_nodes[target] = nodes
	var until: PackedInt64Array = _until[target]
	var own: PackedByteArray = _own[target]
	var oldest: = -1
	for i in SLOTS.size():
		if until[i] <= now:
			return i
		if own[i] == 1 and not mine:
			continue
		if oldest < 0 or own[i] < own[oldest] or (own[i] == own[oldest] and until[i] < until[oldest]):
			oldest = i
	return oldest



static func hitsplat(parent: Node, at: Vector3, tex: Texture2D, amount: int, target: Variant, follow: Node3D, height: float, hold: float, mine: bool) -> void :
	mine = mine and first
	hold *= time / FX.SPLAT_HOLD
	var now: = Time.get_ticks_msec()
	var i: = free_slot(target, now, mine)
	if i < 0:
		return
	_own[target][i] = 1 if mine else 0
	_until[target][i] = now + int((hold + FADE) * 1000.0)
	var showing: Array = _nodes[target]
	if showing[i] != null and is_instance_valid(showing[i]):
		(showing[i] as Node).queue_free()
	var root: = FX._splat_node(parent, tex, amount, at, SLOTS[i] if grid else FX.SPLAT_SLOTS[i], 1.0, false, FRONT if mine else 0)
	showing[i] = root
	_face(root, follow, height, hold)

	FX._splat_life(root, null, height, hold, func():
		if is_same(showing[i], root): showing[i] = null)



static func stack(parent: Node, at: Vector3, tex: Texture2D, total: int, target: Variant, follow: Node3D, height: float) -> Node3D:
	var root: = FX._splat_node(parent, tex, total, at, Vector2(0, STACK_LIFT if grid else FX.STACK_LIFT), 1.3)
	_face(root, follow, height, time + 0.2)

	FX._splat_life(root, null, height, time + 0.2, func():
		if is_same(FX._stack_live.get(target), root): FX._stack_live.erase(target))
	return root




static func _face(root: Node3D, follow: Node3D, height: float, hold: float) -> void :
	var target_ref: WeakRef = weakref(follow) if follow != null else null
	var place: = func(_t: float):
		if not is_instance_valid(root) or not root.is_inside_tree():
			return
		var cam: = root.get_viewport().get_camera_3d() if grid else null
		if cam != null and root.global_rotation != cam.global_rotation:
			root.global_rotation = cam.global_rotation
		var target = target_ref.get_ref() if target_ref != null else null
		if target != null and root.global_position != target.global_position + Vector3(0, height, 0):
			root.global_position = target.global_position + Vector3(0, height, 0)
	place.call(0.0)
	FX.VisualTweens.create(root).tween_method(place, 0.0, 1.0, hold + FADE)

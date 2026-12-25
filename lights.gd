extends Node3D













const KINDS: = {
	"lamp": {"energy": 2.6, "range": 10.0, "flicker": 0.0, "warm": Color(1.0, 0.86, 0.58)}, 
	"lantern": {"energy": 2.8, "range": 8.0, "flicker": 0.05, "warm": Color(1.0, 0.78, 0.45)}, 
	"chandelier": {"energy": 3.2, "range": 10.0, "flicker": 0.04, "warm": Color(1.0, 0.85, 0.55)}, 
	"candle": {"energy": 1.5, "range": 5.0, "flicker": 0.14, "warm": Color(1.0, 0.7, 0.35)}, 
	"torch": {"energy": 4.2, "range": 10.0, "flicker": 0.18, "warm": Color(1.0, 0.62, 0.25)}, 
	"brazier": {"energy": 5.0, "range": 12.0, "flicker": 0.15, "warm": Color(1.0, 0.58, 0.22)}, 
	"fire": {"energy": 6.0, "range": 13.0, "flicker": 0.2, "warm": Color(1.0, 0.55, 0.2)}, 
	"hearth": {"energy": 2.6, "range": 6.5, "flicker": 0.1, "warm": Color(1.0, 0.5, 0.2)}, 
}
const WorldFx: = preload("res://world_fx.gd")
const SCAN_SECS: = 0.25
const SHADOW_SLACK: = 2
static var _phone: = OS.has_feature("android")
static var CLOSE_FIRE: = 7.0 if _phone else 14.0
static var MAX_FIRES: = (3 if preload("res://render_quality.gd").phone_lite() else 6) if _phone else 16
static var FIRE_NEAR: = 24.0 if _phone else 42.0
const NEAR: = 42.0
const FADE_RATE: = 5.0
const CARRY_KIND: = ["", "candle", "lantern", "torch"]
const CARRY_NEAR: = 20.0
const CARRY_Y: = 1.1
const W: = preload("res://weapon_skin_fx.gd")

var gfx
var cam: Camera3D
var _owners: Array = []
var _src: Array = []
var _pool: Array = []
var _slot_src: Array = []
var _target: PackedFloat32Array = PackedFloat32Array()
var _phase: PackedFloat32Array = PackedFloat32Array()
var _scan: = 0.0
var _time: = 0.0
var _dirty: = true
var _carry: Array = []
var _carry_who: Array = []
var _carry_target: PackedFloat32Array = PackedFloat32Array()
var _carry_flick: PackedFloat32Array = PackedFloat32Array()
var _carry_vis: Array = []
var _carry_wear: PackedInt32Array = PackedInt32Array()
var _smoke: Node3D


func setup(g, c: Camera3D) -> void :
	gfx = g
	cam = c
	gfx.changed.connect( func(): _dirty = true)
	_smoke = preload("res://fire_smoke.gd").new()
	add_child(_smoke)
	if OS.has_feature("android"):



		get_tree().node_added.connect(_phone_light)
		for n in get_tree().root.find_children("*", "Light3D", true, false):
			_phone_light(n)


func _phone_light(n: Node) -> void :
	if (n is OmniLight3D or n is SpotLight3D) and n.get_parent() != self:
		(n as Light3D).light_cull_mask = 0



func add_region(node: Node3D, list: Array) -> void :
	for e in list:
		var kind: String = e[1]
		if not KINDS.has(kind):
			continue
		var col: Color = e[2]
		var mx: = maxf(col.r, maxf(col.g, col.b))
		if mx > 0.001:
			col = Color(col.r / mx, col.g / mx, col.b / mx)
		var warm: Color = KINDS[kind]["warm"]
		_src.append({"pos": node.to_global(e[0]), "kind": kind, "color": col.lerp(warm, 0.55), "owner": node, 
			"fire": e[4] if e.size() > 4 else [], "wicks": e[5] if e.size() > 5 else [], "flame_color": col, "effect": null, 
			"floor": int(node.get_meta("floor", 0))})
	_owners.append(node)
	_dirty = true


func remove_region(node: Node) -> void :
	_owners.erase(node)
	for i in range(_src.size() - 1, -1, -1):
		if _src[i]["owner"] == node:
			var effect = _src[i]["effect"]
			if is_instance_valid(effect):
				effect.queue_free()
			_src.remove_at(i)
	for s in _slot_src.size():
		_slot_src[s] = -1
	if _smoke != null:
		_smoke.reset()
	_dirty = true


func _process(delta: float) -> void :
	_time += delta
	var boost: = float(gfx.p.get("light_boost", 0.35))
	if gfx.dungeon or gfx.cave:
		boost = maxf(boost, 1.0)
	RenderingServer.global_shader_parameter_set("light_glow", clampf(boost * 0.8, 0.0, 1.6))
	var want: = int(gfx.p.get("lights", 8))
	if _pool.size() != want:
		_resize(want)
	var carry: = 0 if want == 0 else clampi(roundi(want / 4.0), 1, 6)
	if _carry.size() != carry:
		_resize_carry(carry)
	_scan -= delta
	if _scan <= 0.0 or _dirty:
		_scan = SCAN_SECS
		_dirty = false
		_update_fires()
		if want > 0:
			_assign(boost)
		_assign_carry(boost)
	_follow_carry(delta)
	if want == 0:
		_smoke.assign([], _src, false)
		return
	var rate: = minf(1.0, delta * FADE_RATE)
	for i in _pool.size():
		var l: OmniLight3D = _pool[i]
		var si: int = _slot_src[i]
		if si < 0 or si >= _src.size():
			l.light_energy = lerpf(l.light_energy, 0.0, rate)
			l.visible = l.light_energy > 0.01
			continue
		var k: Dictionary = KINDS[_src[si]["kind"]]
		var f: = 1.0
		if float(k["flicker"]) > 0.0:
			var ph: = _phase[i]
			f = 1.0 + float(k["flicker"]) * (sin(_time * 13.0 + ph) * 0.5 + sin(_time * 7.9 + ph * 2.3) * 0.35 + sin(_time * 29.0 + ph * 0.7) * 0.15)
		l.light_energy = lerpf(l.light_energy, _target[i] * f, rate)
		l.visible = true



func _update_fires() -> void :
	var live: = 0
	for s in _src:
		if is_instance_valid(s["effect"]):
			live += 1
	for s in _src:
		var fire: Array = s["fire"]
		if fire.is_empty():
			continue
		var owner: Node3D = s["owner"]
		var near: = is_instance_valid(owner) and owner.is_visible_in_tree() and cam.global_position.distance_squared_to(s["pos"]) < FIRE_NEAR * FIRE_NEAR and not WorldFx.roof_cut_hides(s["pos"], s["floor"])
		var effect = s["effect"]
		if not near:
			if is_instance_valid(effect):
				effect.queue_free()
				s["effect"] = null
			continue
		if not is_instance_valid(effect):
			if live >= MAX_FIRES and cam.global_position.distance_squared_to(s["pos"]) > CLOSE_FIRE * CLOSE_FIRE:
				continue
			live += 1
			if not (s["wicks"] as Array).is_empty():
				effect = Node3D.new()
				for wick in s["wicks"]:
					effect.add_child(preload("res://map_effects.gd").campfire((wick as Vector3) - (fire[0] as Vector3), float(fire[1]), float(fire[2]), true, s["flame_color"]))
			else:
				effect = preload("res://map_effects.gd").campfire(Vector3.ZERO, float(fire[1]), float(fire[2]), s["kind"] in ["torch", "candle"], s["flame_color"], true)
			add_child(effect)
			effect.global_position = owner.to_global(fire[0])
			s["effect"] = effect


func _resize(n: int) -> void :
	while _pool.size() > n:
		(_pool.pop_back() as Node).queue_free()
		_slot_src.pop_back()
	while _pool.size() < n:
		var l: = OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_attenuation = 1.5
		l.light_specular = 0.35
		l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		l.shadow_bias = 0.05
		l.visible = false
		add_child(l)
		_pool.append(l)
		_slot_src.append(-1)
	_target.resize(n)
	_phase.resize(n)
	for i in n:
		_phase[i] = float(i) * 1.913
	_dirty = true



func _assign(boost: float) -> void :
	var focus: = cam.global_position - cam.global_transform.basis.z * 12.0
	var cand: Array = []
	for i in _src.size():
		var s: Dictionary = _src[i]
		var o: Node3D = s["owner"]
		if not is_instance_valid(o) or not o.is_visible_in_tree() or WorldFx.roof_cut_hides(s["pos"], s["floor"]):
			continue
		var d2: = focus.distance_squared_to(s["pos"])
		if d2 < NEAR * NEAR:
			cand.append([d2, i])
	cand.sort_custom( func(a, b): return a[0] < b[0])
	_smoke.assign(cand, _src, true)
	var n: = _pool.size()
	var keep: = {}
	for k in mini(cand.size(), n):
		keep[int(cand[k][1])] = true
	var free_slots: Array = []
	for s in n:
		var si: int = _slot_src[s]
		if si >= 0 and keep.has(si):
			keep.erase(si)
			_slot_src[s] = si
		else:
			_slot_src[s] = -1
			free_slots.append(s)
	for si in keep:
		if free_slots.is_empty():
			break
		var s: int = free_slots.pop_back()
		_slot_src[s] = si
		(_pool[s] as OmniLight3D).light_energy = 0.0
	var shadows: = int(gfx.p.get("light_shadows", 0))
	var scale: = 0.2 + boost * 0.8
	var rank_of: = {}
	for r in cand.size():
		rank_of[int(cand[r][1])] = r
	for s in n:
		var si: int = _slot_src[s]
		var l: OmniLight3D = _pool[s]
		if si < 0:
			_target[s] = 0.0
			continue
		var src: Dictionary = _src[si]
		var k: Dictionary = KINDS[src["kind"]]
		l.global_position = src["pos"]
		l.light_color = src["color"]
		l.omni_range = float(k["range"])
		var d: = sqrt(float(cand[int(rank_of.get(si, 0))][0])) if rank_of.has(si) else NEAR
		var fade: = 1.0 - smoothstep(NEAR * 0.6, NEAR, d)
		_target[s] = float(k["energy"]) * scale * fade
	_assign_shadows(n, shadows, rank_of, cand)





func _assign_shadows(n: int, shadows: int, rank_of: Dictionary, cand: Array) -> void :
	var allow: = shadows > 0 and RenderingServer.get_current_rendering_method() != "gl_compatibility"
	var slot_of: = {}
	var lit: = 0
	for s in n:
		var si: int = _slot_src[s]
		var l: OmniLight3D = _pool[s]
		var keep: = allow and si >= 0 and l.shadow_enabled and int(rank_of.get(si, 99)) < shadows + SHADOW_SLACK
		if l.shadow_enabled != keep:
			l.shadow_enabled = keep
		if keep:
			lit += 1
		if si >= 0:
			slot_of[si] = s
	if not allow:
		return
	for r in mini(cand.size(), shadows):
		if lit >= shadows:
			break
		var s: int = int(slot_of.get(int(cand[r][1]), -1))
		if s < 0 or (_pool[s] as OmniLight3D).shadow_enabled:
			continue
		(_pool[s] as OmniLight3D).shadow_enabled = true
		lit += 1



func _resize_carry(n: int) -> void :
	while _carry.size() > n:
		(_carry.pop_back() as Node).queue_free()
		_carry_who.pop_back()
	while _carry.size() < n:
		var l: = OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_attenuation = 1.5
		l.light_specular = 0.35
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_carry.append(l)
		_carry_who.append(null)
		_carry_vis.append(null)
	_carry_vis.resize(n)
	_carry_wear.resize(n)
	_carry_target.resize(n)
	_carry_flick.resize(n)



func _assign_carry(boost: float) -> void :
	var n: = _carry.size()
	if n == 0:
		return
	var npcs = get_parent().get("npcs") if get_parent() != null else null
	var cand: Array = []
	if npcs != null:
		var me = npcs.player
		if is_instance_valid(me) and me.is_visible_in_tree() and int(npcs.my_lit) > 0:
			cand.append([-1.0, me, int(npcs.my_lit), me.get("character"), _wear_slot(npcs, int(npcs.my_lito))])
		var focus: = cam.global_position - cam.global_transform.basis.z * 12.0
		for slot in npcs.others:
			var b: = int((npcs.player_info.get(slot, {}) as Dictionary).get("lit", 0))
			var node = (npcs.others[slot] as Dictionary).get("node")
			if b <= 0 or not is_instance_valid(node) or not (node as Node3D).is_visible_in_tree():
				continue
			var d2: = focus.distance_squared_to((node as Node3D).global_position)
			if d2 < CARRY_NEAR * CARRY_NEAR:
				var info: Dictionary = npcs.player_info.get(slot, {})
				cand.append([d2, node, b, (npcs.others[slot] as Dictionary).get("visual"), _wear_slot(npcs, int(info.get("lito", -1)))])
	cand.sort_custom( func(a, b): return a[0] < b[0])
	var lit: = {}
	var row: = {}
	for k in mini(cand.size(), n):
		lit[cand[k][1]] = cand[k][2]
		row[cand[k][1]] = cand[k]
	var free_slots: Array = []
	for s in n:
		var who = _carry_who[s]
		if who != null and is_instance_valid(who) and lit.has(who):
			continue
		_carry_who[s] = null
		free_slots.append(s)
	for who in lit:
		if _carry_who.has(who) or free_slots.is_empty():
			continue
		var s: int = free_slots.pop_back()
		_carry_who[s] = who
		(_carry[s] as OmniLight3D).light_energy = 0.0
	var scale: = 0.2 + boost * 0.8
	for s in n:
		var who = _carry_who[s]
		if who == null:
			_carry_target[s] = 0.0
			continue
		var k: Dictionary = KINDS[CARRY_KIND[clampi(int(lit[who]), 1, 3)]]
		var l: OmniLight3D = _carry[s]
		_carry_vis[s] = row[who][3]
		_carry_wear[s] = int(row[who][4])
		l.light_color = k["warm"]
		l.omni_range = float(k["range"])
		_carry_target[s] = float(k["energy"]) * scale
		_carry_flick[s] = float(k["flicker"])



func _follow_carry(delta: float) -> void :
	var rate: = minf(1.0, delta * FADE_RATE)
	for s in _carry.size():
		var l: OmniLight3D = _carry[s]
		var who = _carry_who[s]
		var target: = _carry_target[s]
		if who != null and is_instance_valid(who):
			l.global_position = _held_at(s, who)
			var f: = 1.0 + _carry_flick[s] * (sin(_time * 13.0 + s * 1.7) * 0.5 + sin(_time * 7.9 + s * 2.9) * 0.35 + sin(_time * 29.0 + s) * 0.15)
			target *= f
		else:
			_carry_who[s] = null
			target = 0.0
		l.light_energy = lerpf(l.light_energy, target, rate)
		l.visible = l.light_energy > 0.01



func _wear_slot(npcs, item: int) -> int:
	if item < 0:
		return -1
	return int((npcs.item_meta.get(item, {}) as Dictionary).get("w", -1))




func _held_at(s: int, who: Node3D) -> Vector3:
	var vis = _carry_vis[s]
	var wear: = _carry_wear[s]
	if wear >= 0 and vis != null and is_instance_valid(vis):
		var mi = (vis.get("attachments") as Dictionary).get(wear) if vis.get("attachments") != null else null
		if mi != null and is_instance_valid(mi) and (mi as MeshInstance3D).is_visible_in_tree():
			var a: = _anchor(mi)
			var mat: = (mi as MeshInstance3D).get_active_material(0) as ShaderMaterial
			var rs = mat.get_shader_parameter("rs") if mat != null else null
			var r: = (rs as Vector3).x if rs is Vector3 else 0.0078125
			return (mi as MeshInstance3D).global_transform * Transform3D(Basis.from_scale(Vector3(r, - r, - r)), Vector3.ZERO) * W.label_transform(vis, int(a[0])) * (a[1] as Vector3)
	return who.global_position + Vector3(0, CARRY_Y, 0)




func _anchor(mi: MeshInstance3D) -> Array:
	var mesh: = mi.mesh
	if mesh.has_meta("light_anchor"):
		return mesh.get_meta("light_anchor")
	var count: = {}
	var sum: = {}
	for si in mesh.get_surface_count():
		var arr: = mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in mini(v.size(), uv.size()):
			var slot: = int(uv[i].x)
			count[slot] = int(count.get(slot, 0)) + 1
			sum[slot] = (sum.get(slot, Vector3.ZERO) as Vector3) + v[i]
	var out: = [0, Vector3.ZERO]
	if not count.is_empty():
		var best: int = count.keys().reduce( func(x, y): return x if count[x] >= count[y] else y)
		var label: = 0
		var vis_lib = mi.get_parent().get("lib") if mi.get_parent() != null else null
		if vis_lib is Dictionary and vis_lib.has("slots"):
			for k in vis_lib["slots"]:
				if int(vis_lib["slots"][k]) == best:
					label = int(k)
					break
		out = [label, (sum[best] as Vector3) / float(count[best])]
	mesh.set_meta("light_anchor", out)
	return out


func debug_state() -> String:
	var a: = 0
	var e: = 0.0
	for i in _pool.size():
		if _slot_src[i] >= 0:
			a += 1
			e += (_pool[i] as OmniLight3D).light_energy
	var c: = 0
	var ce: = 0.0
	for i in _carry.size():
		if _carry_who[i] != null:
			c += 1
			ce += (_carry[i] as OmniLight3D).light_energy
	var off: = Vector3.ZERO
	for i in _carry.size():
		if _carry_who[i] != null and is_instance_valid(_carry_who[i]):
			off = (_carry[i] as Node3D).global_position - (_carry_who[i] as Node3D).global_position
			break
	return "lights: pool %d assigned %d sources %d energy sum %.2f boost %.2f carried %d/%d energy %.2f off %.2f,%.2f,%.2f" % [_pool.size(), a, _src.size(), e, 
		float(gfx.p.get("light_boost", 0)), c, _carry.size(), ce, off.x, off.y, off.z]

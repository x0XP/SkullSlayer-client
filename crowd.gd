extends Node3D












signal swing_result(kills: int, at: Vector3)
signal wave_started(wave: int, waves: int, count: int)
signal finished(slain: int, total: int, reason: String)
signal message(text: String)
signal boss_died(at: Vector3)

const OsrsCharacter: = preload("res://character.gd")
const FX: = preload("res://fx.gd")
const STRIDE: = 20
const IPR: = 800
const CLIPS: = ["ready", "walk", "atk", "atk2", "death"]
const LOOPING: = [1.0, 1.0, 1.0, 1.0, 0.0]
const C_READY: = 0
const C_WALK: = 1
const C_ATK: = 2
const C_ATK2: = 3
const C_DEATH: = 4
const MAX_AGENTS: = 4000
const GRID: = 64
const CELL: = 1.5
const SEP: = 0.85
const ATTACK_RANGE: = 1.35
const WALK_TPS: = 1.67
const S_FREE: = 0
const S_MOVE: = 1
const S_IDLE: = 2
const S_ATTACK: = 3
const S_DEAD: = 4
const BOSS_SHOT_MULT: = 0.35
const BOSS_SWING_MULT: = 4.0
const BOSS_HIT_MULT: = 6
const SHOT_SPLATS_PER_SEC: = 45.0
const GOBLINS: = [3029, 3030, 3031, 3032, 3033, 3034, 3035, 3036]


const PARAMS: = {
	"speed_min": ["Run speed min (tiles/s)", 0.5, 8.0, 0.1, 2.7], 
	"speed_max": ["Run speed max (tiles/s)", 0.5, 8.0, 0.1, 3.6], 
	"hp": ["Monster hit points", 1.0, 200.0, 1.0, 5.0], 
	"max_hit": ["Your hit on the crowd: 0 to this", 1.0, 500.0, 1.0, 45.0], 
	"splats": ["Hitsplats per swing (nearest victims)", 0.0, 20.0, 1.0, 6.0], 
	"dmg": ["Monster max hit on you (0 = harmless)", 0.0, 50.0, 1.0, 3.0], 
	"hit_chance": ["Monster chance to hit you", 0.0, 1.0, 0.05, 0.55], 
	"attack_secs": ["Seconds between a monster's attacks", 0.6, 8.0, 0.1, 2.4], 
	"fling": ["How far the dead fly (0 = drop on the spot)", 0.0, 3.0, 0.1, 1.0], 
	"arc": ["Swing arc (degrees)", 30.0, 360.0, 5.0, 150.0], 
	"reach_mult": ["Swing reach multiplier", 0.5, 4.0, 0.05, 1.35], 
	"max_kills": ["Most kills per swing", 1.0, 200.0, 1.0, 40.0], 
	"spawn_min": ["Spawn distance min", 8.0, 80.0, 1.0, 24.0], 
	"spawn_max": ["Spawn distance max", 10.0, 100.0, 1.0, 34.0], 
	"wave_arc": ["Width of a wave (degrees each side)", 5.0, 180.0, 5.0, 55.0], 
	"stagger": ["Seconds a wave takes to stream in", 0.0, 20.0, 0.5, 3.0], 
	"linger": ["Seconds the dead stay", 0.5, 20.0, 0.5, 3.0], 
	"shadows": ["Monsters cast shadows (0/1)", 0.0, 1.0, 1.0, 1.0], 
	"scale_var": ["Size variation (+/- fraction)", 0.0, 0.5, 0.01, 0.12], 
}

class CrowdType extends RefCounted:
	var id: = 0
	var mmi: MultiMeshInstance3D
	var mm: MultiMesh
	var mat: ShaderMaterial
	var buf: = PackedFloat32Array()
	var tex: ImageTexture
	var rows: = 1
	var cap: = 0
	var free_slots: = PackedInt32Array()
	var used: = 0
	var dirty: = false

var player: Node3D
var hud: CanvasLayer
var hurt_cb: Callable
var p: = {}
var running: = false
var types: Array = []
var type_ids: Array = GOBLINS.duplicate()
var rng: = RandomNumberGenerator.new()

var _t: = 0.0
var _total: = 0
var _waves: = 0
var _every: = 6.0
var _per: = 0
var _wave: = 0
var _wave_timer: = 0.0
var _scheduled: = 0
var _bearing: = 0.0
var _q_due: = PackedFloat32Array()
var _q_ang: = PackedFloat32Array()
var cfg: = {}
var _pending: = false
var _pending_t: = 0.0
var _export_queue: Array = []
var _export_running: = {}
var _mix: Array = []
var _mix_sum: = 0.0
var _wave_counts: Array = []
var _trickle: = false
var _endless: = false
var _trickle_acc: = 0.0
var _cap_alive: = 0
var _elapsed: = 0.0
var _end_text: = ""
var _q_go: = PackedFloat32Array()
var _q_k: = PackedInt32Array()
var _q_n: = PackedInt32Array()
var _alive: = 0
var _killed: = 0
var _done: = false
var _cost: = 0.0
var _label: Label
var _label_t: = 0.0
var _stats: = false
var _boot: = -1.0
var _boot_args: Array = []
var _boot_cfg: = {}
var _swings: Array = []
var _cur: = 0
var _hw: = 0
var _free_ids: = PackedInt32Array()


var a_type: = PackedInt32Array()
var a_slot: = PackedInt32Array()
var a_state: = PackedInt32Array()
var a_hp: = PackedInt32Array()
var a_cd: = PackedFloat32Array()
var a_rad: = PackedFloat32Array()
var a_beh: = PackedInt32Array()
var a_wait: = PackedFloat32Array()
var a_clip: = PackedInt32Array()
var a_x: = PackedFloat32Array()
var a_y: = PackedFloat32Array()
var a_z: = PackedFloat32Array()
var a_vx: = PackedFloat32Array()
var a_vy: = PackedFloat32Array()
var a_vz: = PackedFloat32Array()
var a_t0: = PackedFloat32Array()
var a_hor: = PackedFloat32Array()
var a_next: = PackedFloat32Array()
var a_speed: = PackedFloat32Array()
var a_scale: = PackedFloat32Array()
var a_yaw: = PackedFloat32Array()
var a_cstart: = PackedFloat32Array()
var a_cspeed: = PackedFloat32Array()
var a_rm: = PackedFloat32Array()
var a_spin: = PackedFloat32Array()
var a_tint: = PackedFloat32Array()
var a_e: = PackedInt32Array()
var a_stamp: = PackedInt32Array()
var _script: = false
var _q_e: = PackedInt32Array()
var _boss_i: = -1
var _boss_max: = 1
var _shot_kills: = 0
var _shot_at: = Vector3.ZERO
var _shot_splats: = 0
var _shot_budget: = 0.0


var g_start: = PackedInt32Array()
var g_items: = PackedInt32Array()
var g_cell: = PackedInt32Array()
var g_px: = PackedFloat32Array()
var g_pz: = PackedFloat32Array()
var _grid_t: = 0.0
var _gx: = 0.0
var _gz: = 0.0
var _centre: = Vector3.ZERO
var _spread: = 0.0
var _sepx: = 0.0
var _sepz: = 0.0


func _ready() -> void :
	process_priority = 90
	for k in PARAMS:
		p[k] = PARAMS[k][4]
	rng.randomize()
	a_type.resize(MAX_AGENTS)
	a_slot.resize(MAX_AGENTS)
	a_state.resize(MAX_AGENTS)
	a_hp.resize(MAX_AGENTS)
	a_clip.resize(MAX_AGENTS)
	a_cd.resize(MAX_AGENTS)
	a_rad.resize(MAX_AGENTS)
	a_beh.resize(MAX_AGENTS)
	a_wait.resize(MAX_AGENTS)
	a_x.resize(MAX_AGENTS)
	a_y.resize(MAX_AGENTS)
	a_z.resize(MAX_AGENTS)
	a_vx.resize(MAX_AGENTS)
	a_vy.resize(MAX_AGENTS)
	a_vz.resize(MAX_AGENTS)
	a_t0.resize(MAX_AGENTS)
	a_hor.resize(MAX_AGENTS)
	a_next.resize(MAX_AGENTS)
	a_speed.resize(MAX_AGENTS)
	a_scale.resize(MAX_AGENTS)
	a_yaw.resize(MAX_AGENTS)
	a_cstart.resize(MAX_AGENTS)
	a_cspeed.resize(MAX_AGENTS)
	a_rm.resize(MAX_AGENTS)
	a_spin.resize(MAX_AGENTS)
	a_tint.resize(MAX_AGENTS)
	a_e.resize(MAX_AGENTS)
	a_stamp.resize(MAX_AGENTS)
	g_px.resize(MAX_AGENTS)
	g_pz.resize(MAX_AGENTS)
	g_cell.resize(MAX_AGENTS)
	g_items.resize(MAX_AGENTS)
	g_start.resize(GRID * GRID + 1)
	var cli: = OS.get_cmdline_user_args()
	var i: = cli.find("--crowd")
	if i >= 0 and i + 1 < cli.size():
		_boot_args = Array(cli[i + 1].split(","))
		_boot = 3.0
	var pi: = cli.find("--crowdparam")
	if pi >= 0 and pi + 1 < cli.size():
		for pair in cli[pi + 1].split(","):
			var kv: = pair.split("=")
			if kv.size() == 2 and p.has(kv[0]):
				p[kv[0]] = float(kv[1])
	_stats = cli.has("--crowdstats")
	var ci: = cli.find("--crowdcfg")
	if ci >= 0 and ci + 1 < cli.size():
		var parsed = JSON.parse_string(cli[ci + 1])
		if typeof(parsed) == TYPE_DICTIONARY:
			_boot_cfg = parsed
			_boot = 3.0
	var ki: = cli.find("--crowdkillframe")
	if ki >= 0 and ki + 1 < cli.size():
		_kill_frame = int(cli[ki + 1])


func setup(p_player: Node3D, p_hud: CanvasLayer) -> void :
	player = p_player
	hud = p_hud
	player.swing_requested.connect(_on_swing)
	player.power_swing_requested.connect(_on_power_swing)




func alive_count() -> int:
	return _alive


func centre() -> Vector3:
	return _centre


func spread() -> float:
	return _spread


func slain() -> int:
	return _killed


func elapsed() -> float:
	return _elapsed




func spawn_group(entry: int, n: int, over: = 0.0) -> void :
	if not running or entry < 0 or entry >= _mix.size():
		return
	_bearing += rng.randf_range(1.5, 3.5)
	for k in n:
		if _alive + _q_due.size() >= _cap_alive:
			break
		_scheduled += 1
		_q_due.append(_t + rng.randf() * over)
		_q_ang.append(_bearing)
		_q_go.append(_t)
		_q_k.append(k)
		_q_n.append(n)
		_q_e.append(entry)



func boss_state() -> Array:
	if _boss_i < 0 or a_state[_boss_i] < S_MOVE or a_state[_boss_i] > S_ATTACK:
		return []
	return [a_hp[_boss_i], _boss_max]


func boss_position() -> Vector3:
	return _pos_of(_boss_i) if _boss_i >= 0 else Vector3.ZERO



func kill_all(origin: Vector3) -> void :
	var was: = running
	running = false
	for i in _hw:
		var st: = a_state[i]
		if st < S_MOVE or st > S_ATTACK:
			continue
		var c: = _pos_of(i)
		var away: = Vector2(c.x - origin.x, c.z - origin.z)
		away = away.normalized() if away.length() > 0.01 else Vector2(1, 0)
		_kill(i, c, away, true)
	running = was




func shot_hit(x: float, z: float, radius: float, max_dmg: int, dir: Vector2, stamp: int) -> bool:
	if types.is_empty():
		return false
	var cx: = int((x - _gx) / CELL)
	var cz: = int((z - _gz) / CELL)
	if cx < 1 or cz < 1 or cx >= GRID - 1 or cz >= GRID - 1:
		return false
	for gz in range(cz - 1, cz + 2):
		for gx in range(cx - 1, cx + 2):
			var idx: = gz * GRID + gx
			for q in range(g_start[idx], g_start[idx + 1]):
				var j: = g_items[q]
				var st: = a_state[j]
				if st < S_MOVE or st > S_ATTACK or a_stamp[j] == stamp:
					continue
				var c: = _pos_of(j)
				var r: float = radius + 0.35 * a_rad[j]
				var dx: = c.x - x
				var dz: = c.z - z
				if dx * dx + dz * dz > r * r:
					continue
				a_stamp[j] = stamp
				var boss: = _is_boss(j)
				var dmg: = rng.randi_range(1, max_dmg)
				if boss:
					dmg = maxi(1, int(dmg * BOSS_SHOT_MULT))
				a_hp[j] -= dmg

				if _shot_budget >= 1.0:
					_shot_budget -= 1.0
					_shot_splats = (_shot_splats + 1) % 64
					FX.hitsplat(self, Vector3(c.x, c.y + 1.3 * a_scale[j], c.z), dmg, 1, "shot%d" % _shot_splats)
				if a_hp[j] <= 0:
					_kill(j, c, dir, false)
					_shot_kills += 1
					_shot_at = c
				elif not boss:
					_knock(j, c, dir)
				return true
	return false


func _is_boss(i: int) -> bool:
	var e: int = a_e[i]
	return e >= 0 and e < _mix.size() and bool(_mix[e].get("boss", false))







static func default_config() -> Dictionary:
	var mix: = []
	for id in GOBLINS:
		mix.append({"id": id, "w": 1.0, "hp": 5, "scale": 1.0})
	return {"mix": mix, "mode": "waves", "total": 1000, "waves": 8, "every": 6.0, "growth": 1.0, "rate": 25.0, "max_alive": 1500, 
		"limit": 0.0, "pattern": "sides", "rmin": 24.0, "rmax": 34.0, "width": 55.0, "stagger": 3.0, "behaviour": "chase", "aggro": 10.0, 
		"speed_mult": 1.0, "hp_mult": 1.0, "scale_mult": 1.0, "end_on_death": true, "dismiss_on_time": true}



func start(total: int, waves: int, every: float, npc_id: = 0) -> void :
	var c: = default_config()
	if npc_id > 0:
		c["mix"] = [{"id": npc_id, "w": 1.0, "hp": 5, "scale": 1.0}]
	c["total"] = total
	c["waves"] = waves
	c["every"] = every
	c["rmin"] = p["spawn_min"]
	c["rmax"] = p["spawn_max"]
	c["width"] = p["wave_arc"]
	c["stagger"] = p["stagger"]
	for e in c["mix"]:
		e["hp"] = int(p["hp"])
	start_config(c)



func start_config(c: Dictionary) -> void :
	clear()
	cfg = default_config()
	for k in c:
		cfg[k] = c[k]
	var ids: Array = []
	for e in cfg["mix"]:
		if (float(e.get("w", 1.0)) > 0.0 or String(cfg["mode"]) == "script") and not ids.has(int(e["id"])):
			ids.append(int(e["id"]))
	if ids.is_empty():
		message.emit("The mix is empty: add a monster first.")
		return
	type_ids = ids
	_export_queue.clear()
	_export_running.clear()
	for id in ids:
		if _model_state(int(id)) == 0:
			_export_queue.append(int(id))
	_pending = true
	_pending_t = 0.0
	if not _export_queue.is_empty():
		message.emit("Exporting %d monster model(s), the crowd starts when they are ready..." % _export_queue.size())
	_ensure_label()



func _model_state(id: int) -> int:
	var path: = "res://assets/npc/npc_%d.json" % id
	if not FileAccess.file_exists(path):
		return 0
	var f: = FileAccess.open(path, FileAccess.READ)
	if f != null and f.get_length() < 2000:
		var marker = JSON.parse_string(f.get_as_text())
		if typeof(marker) == TYPE_DICTIONARY and marker.get("invisible", false):
			return 2
	return 1


func _check_pending(delta: float) -> void :
	_pending_t += delta
	var script: = preload("res://asset_path.gd").of("res://").path_join("../tools/extract/charexport.py").simplify_path()
	while _export_running.size() < 3 and not _export_queue.is_empty():
		var id: int = _export_queue.pop_front()
		var out: = preload("res://asset_path.gd").of("res://assets/npc/npc_%d.json" % id)
		if FileAccess.file_exists(script) and OS.create_process("python", [script, str(id), out]) > 0:
			_export_running[id] = _pending_t
	for id in _export_running.keys():
		if FileAccess.file_exists("res://assets/npc/npc_%d.json" % int(id)) or _pending_t - float(_export_running[id]) > 150.0:
			_export_running.erase(id)
	if _export_queue.is_empty() and _export_running.is_empty():
		_pending = false
		_begin()


func _begin() -> void :
	var ids: Array = []
	for id in type_ids:
		if _model_state(int(id)) == 1:
			ids.append(int(id))
		else:
			message.emit("No visible model for npc %d: skipped." % int(id))
	if ids.is_empty():
		message.emit("None of those monsters has a model to draw.")
		if _label != null:
			_label.visible = false
		return
	type_ids = ids
	_trickle = String(cfg["mode"]) == "trickle"
	_script = String(cfg["mode"]) == "script"
	_boss_i = -1
	var total: = int(cfg["total"])
	_endless = _trickle and total <= 0
	_total = 0 if (_endless or _script) else clampi(maxi(total, 1), 1, MAX_AGENTS)
	_cap_alive = clampi(int(cfg["max_alive"]), 50, MAX_AGENTS) if (_trickle or _script) else _total
	if not _shadows_set:
		p["shadows"] = 1.0 if _cap_alive <= 600 else 0.0
	_build_types(_cap_alive)
	_mix.clear()
	_mix_sum = 0.0
	for e in cfg["mix"]:
		var w: = float(e.get("w", 1.0))
		var tidx: = -1
		for k in types.size():
			if (types[k] as CrowdType).id == int(e["id"]):
				tidx = k
		if (w > 0.0 or _script) and tidx >= 0:
			_mix_sum += w
			_mix.append({"w": _mix_sum, "hp": int(e.get("hp", 5)), "scale": float(e.get("scale", 1.0)), "t": tidx, 
				"speed": float(e.get("speed", 1.0)), "split": int(e.get("split", -1)), "split_n": int(e.get("split_n", 2)), 
				"boss": bool(e.get("boss", false))})
		elif _script:
			_mix.append({"w": _mix_sum, "hp": 1, "scale": 1.0, "t": 0, "speed": 1.0, "split": -1, "split_n": 0, "boss": false})
	if _mix.is_empty():
		message.emit("Nothing to spawn.")
		clear()
		return
	_waves = 0 if _script else clampi(int(cfg["waves"]), 1, maxi(_total, 1))
	_every = maxf(float(cfg["every"]), 0.5)
	_wave_counts = [] if _script else _counts(_total, _waves, float(cfg["growth"]))
	_wave = 0
	_scheduled = 0
	_killed = 0
	_done = false
	_elapsed = 0.0
	_trickle_acc = 0.0
	_end_text = ""
	_wave_timer = 1.0
	_bearing = rng.randf() * TAU
	running = true



func _counts(total: int, waves: int, growth: float) -> Array:
	var out: Array = []
	var weights: Array = []
	var sum: = 0.0
	for k in waves:
		weights.append(pow(maxf(growth, 0.05), k))
		sum += float(weights[k])
	var left: = total
	for k in waves:
		var n: = left if k == waves - 1 else clampi(int(round(total * float(weights[k]) / sum)), 0, left)
		out.append(n)
		left -= n
	return out


func stop() -> void :
	_pending = false
	_export_queue.clear()
	_export_running.clear()
	clear()
	if _label != null:
		_label.visible = false


func clear() -> void :
	running = false
	for ty in types:
		(ty as CrowdType).mmi.queue_free()
	types.clear()
	_q_due.resize(0)
	_q_ang.resize(0)
	_q_go.resize(0)
	_q_k.resize(0)
	_q_n.resize(0)
	_q_e.resize(0)
	_boss_i = -1
	_swings.clear()
	_free_ids.resize(0)
	_hw = 0
	_alive = 0
	for i in MAX_AGENTS:
		a_state[i] = S_FREE



func _end(reason: String) -> void :
	if not running or _done:
		return
	running = false
	_done = true
	_q_due.resize(0)
	_q_ang.resize(0)
	_q_go.resize(0)
	_q_k.resize(0)
	_q_n.resize(0)
	_q_e.resize(0)
	if reason == "death" or (reason == "time" and bool(cfg["dismiss_on_time"])):
		_dismiss_all()
	_end_text = {"clear": "CROWD DEFEATED", "time": "TIME UP", "death": "YOU DIED"}.get(reason, "ENDED")
	finished.emit(_killed, _scheduled, reason)



func _dismiss_all() -> void :
	for i in _hw:
		var st: = a_state[i]
		if st < S_MOVE or st > S_ATTACK:
			continue
		var c: = _pos_of(i)
		a_x[i] = c.x
		a_y[i] = c.y
		a_z[i] = c.z
		a_vx[i] = 0.0
		a_vy[i] = 0.0
		a_vz[i] = 0.0
		a_t0[i] = _t
		a_hor[i] = 0.0
		a_spin[i] = 0.0
		a_clip[i] = C_READY
		a_cstart[i] = _t
		a_cspeed[i] = 1.0
		a_rm[i] = _t + 0.6 + rng.randf() * 0.5
		a_state[i] = S_DEAD
		_alive -= 1
		_put(i)


var _shadows_set: = false


func set_shadows(on: bool) -> void :
	_shadows_set = true
	p["shadows"] = 1.0 if on else 0.0
	for ty in types:
		(ty as CrowdType).mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF




static var _shaders: = {}
static var _luts: = {}


func _build_types(capacity: int) -> void :
	for id in type_ids:
		var path: = preload("res://asset_path.gd").of("res://assets/npc/npc_%d.json" % int(id))
		var f: = FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var data = JSON.parse_string(preload("res://asset_bundle.gd").inflated(f.get_buffer(f.get_length())).get_string_from_utf8())
		if typeof(data) != TYPE_DICTIONARY or not data.has("lib"):
			continue
		var lib: Dictionary = OsrsCharacter._load_lib(str(data["lib"]))
		if lib.is_empty():
			continue
		var multi: bool = data.has("bone4")
		var mesh: ArrayMesh = OsrsCharacter._mesh_from(data, lib, false)
		var ty: = CrowdType.new()
		ty.id = int(id)
		var rsv: Array = data["rs"]
		ty.mat = ShaderMaterial.new()
		ty.mat.shader = _crowd_shader(multi)
		OsrsCharacter.bind_anim(ty.mat, lib["tex"])
		ty.mat.set_shader_parameter("rs", Vector3(rsv[0], rsv[1], rsv[2]))
		var lut: = _clip_lut(str(data["lib"]), lib)
		ty.mat.set_shader_parameter("clip_lut", lut["tex"])
		ty.mat.set_shader_parameter("clip_ticks", lut["ticks"])
		ty.mat.set_shader_parameter("clip_loop", lut["loops"])
		for si in mesh.get_surface_count():
			mesh.surface_set_material(si, ty.mat)
		ty.mm = MultiMesh.new()
		ty.mm.transform_format = MultiMesh.TRANSFORM_3D
		ty.mm.mesh = mesh
		ty.mm.instance_count = capacity
		ty.cap = capacity
		var ident: = PackedFloat32Array()
		ident.resize(capacity * 12)
		for k in capacity:
			ident[k * 12] = 1.0
			ident[k * 12 + 5] = 1.0
			ident[k * 12 + 10] = 1.0
		ty.mm.buffer = ident
		ty.mm.visible_instance_count = 0
		ty.rows = int(ceil(float(capacity) / IPR))
		ty.buf.resize(ty.rows * IPR * STRIDE)
		ty.buf.fill(0.0)
		ty.tex = ImageTexture.create_from_image(Image.create_from_data(IPR * 5, ty.rows, false, Image.FORMAT_RGBAF, ty.buf.to_byte_array()))
		ty.mat.set_shader_parameter("inst_tex", ty.tex)
		ty.mmi = MultiMeshInstance3D.new()
		ty.mmi.multimesh = ty.mm
		ty.mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		ty.mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if p["shadows"] > 0.5 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ty.mmi)
		types.append(ty)



func _clip_lut(lib_name: String, lib: Dictionary) -> Dictionary:
	if _luts.has(lib_name):
		return _luts[lib_name]
	var anims: Dictionary = lib["anims"]
	var width: = 8
	var totals: = []
	for c in CLIPS.size():
		var total: = 0
		if anims.has(CLIPS[c]):
			for d in anims[CLIPS[c]]["delays"]:
				total += int(d)
		totals.append(maxi(total, 1))
		width = maxi(width, total)
	var img: = Image.create(width, CLIPS.size(), false, Image.FORMAT_RGBAF)
	var ticks: = PackedFloat32Array()
	var loops: = PackedFloat32Array()
	ticks.resize(8)
	loops.resize(8)
	for c in CLIPS.size():
		var cname: String = CLIPS[c]
		if cname == "atk2" and not anims.has(cname):
			cname = "atk"
		ticks[c] = float(totals[c])
		loops[c] = LOOPING[c]
		if not anims.has(cname):
			for t in int(totals[c]):
				img.set_pixel(t, c, Color(0, 0, 0, 1))
			continue
		var a: Dictionary = anims[cname]
		var delays: PackedInt32Array = a["delays"]
		var n: = delays.size()
		var start: int = a["start"]
		var t: = 0
		for k in n:
			var d: = delays[k]
			var nxt: = (k + 1) % n if LOOPING[c] > 0.5 else mini(k + 1, n - 1)
			for tick in range(t, t + d):
				img.set_pixel(tick, c, Color(start + k, start + nxt, t, d))
			t += d
		ticks[c] = float(maxi(t, 1))
	if lib.has("pager"):
		for c in CLIPS.size():
			lib["pager"].need(CLIPS[c] if anims.has(CLIPS[c]) or CLIPS[c] != "atk2" else "atk")
	var out: = {"tex": ImageTexture.create_from_image(img), "ticks": ticks, "loops": loops}
	_luts[lib_name] = out
	return out



func _crowd_shader(multi: bool) -> Shader:
	if _shaders.has(multi):
		return _shaders[multi]
	var code: String = OsrsCharacter._shader().code
	var lines: = code.split("\n")
	var kept: = PackedStringArray()
	for l in lines:
		if not l.begins_with("instance uniform"):
			kept.append(l)
	code = "\n".join(kept)
	code = code.replace("varying vec3 objp;", """uniform sampler2D clip_lut : filter_nearest, repeat_disable;
uniform sampler2D inst_tex : filter_nearest, repeat_disable;
uniform float crowd_time = 0.0;
uniform float gravity = 22.0;
uniform float clip_ticks[8];
uniform float clip_loop[8];
varying vec3 objp;""")
	var skin: = "vec3 q = vec3(0.0);\r\n\t{\r\n\t\tint slot = int(UV.x + 0.5);\r\n\t\tq = skin_pose(VERTEX, slot, pose);\r\n\t}"




	if multi:
		skin = "vec3 q = vec3(0.0);\r\n\tfor (int i = 0; i < 4; i++) {\r\n\t\tfloat w = CUSTOM1[i];\r\n\t\tif (w > 0.0) {\r\n\t\t\tq += skin_pose(VERTEX, int(CUSTOM0[i] + 0.5), pose) * w;\r\n\t\t}\r\n\t}"






	var a: = code.find("void vertex() {")
	var b: = code.find("void fragment()")
	code = code.substr(0, a) + """void vertex() {
	// instance data: 5 texels per instance in inst_tex
	ivec2 ib = ivec2((INSTANCE_ID % 800) * 5, INSTANCE_ID / 800);
	vec4 d0 = texelFetch(inst_tex, ib, 0);
	vec4 d1 = texelFetch(inst_tex, ib + ivec2(1, 0), 0);
	vec4 d2 = texelFetch(inst_tex, ib + ivec2(2, 0), 0);
	vec4 d3 = texelFetch(inst_tex, ib + ivec2(3, 0), 0);
	vec4 d4 = texelFetch(inst_tex, ib + ivec2(4, 0), 0);
	vec3 vel = d0.xyz;
	float yaw = d0.w;
	float scl = d1.x;
	float t0 = d1.y;
	vec3 aux = vec3(d1.w, d2.w, d1.z);                 // flips, unused, movement length | removal time
	vec3 p0 = d2.xyz;
	int clip = int(d3.x + 0.5);
	bool dead = d3.w > 0.5;
	COLOR.rgb *= d4.x;

	// animation: ticks into the clip -> frame rows from the lookup texture
	float tt = max(crowd_time - d3.y, 0.0) * d3.z * 50.0;
	float total = clip_ticks[clip];
	tt = clip_loop[clip] > 0.5 ? mod(tt, total) : min(tt, total - 0.001);
	vec4 e = texelFetch(clip_lut, ivec2(int(tt), clip), 0);
	vec4 pose = vec4(e.x, e.y, clamp((tt - e.z) / max(e.w, 1.0), 0.0, 1.0), 1.0);
	objp = VERTEX;
	""" + skin + "\r\n\tvec3 local = vec3(q.x, -q.y, -q.z) * rs * scl;\r\n\r\n\t// placement: dead reckoning from the crowd clock\r\n\tfloat dt = max(crowd_time - t0, 0.0);\r\n\tvec3 pos = p0;\r\n\tfloat cy = cos(yaw);\r\n\tfloat sy = sin(yaw);\r\n\tmat3 rot = mat3(vec3(cy, 0.0, -sy), vec3(0.0, 1.0, 0.0), vec3(sy, 0.0, cy));\r\n\tif (!dead) {\r\n\t\tpos = p0 + vel * min(dt, aux.z);\r\n\t} else {\r\n\t\tfloat t_air = 2.0 * max(vel.y, 0.0) / gravity;\r\n\t\tfloat ta = min(dt, t_air);\r\n\t\tpos.xz += vel.xz * min(dt, t_air + 0.3);\r\n\t\tpos.y += vel.y * ta - 0.5 * gravity * ta * ta;\r\n\t\t// a backflip over the flight (aux.x = number of turns), about the middle of the body, landing upright so the\r\n\t\t// death animation decides how the body lies\r\n\t\tfloat ang = t_air > 0.0 ? 6.2832 * aux.x * min(dt / t_air, 1.0) : 0.0;\r\n\t\tfloat s = sin(ang);\r\n\t\tfloat c = cos(ang);\r\n\t\tvec3 pivot = vec3(0.0, 0.6 * scl, 0.0);\r\n\t\tlocal = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, -s), vec3(0.0, s, c)) * (local - pivot) + pivot;\r\n\t\tlocal *= 1.0 - smoothstep(aux.z - 0.6, aux.z, crowd_time);                      // then shrink away\r\n\t}\r\n\tVERTEX = rot * local + pos;                        // the instance matrix is the identity: model space = world space\r\n}\r\n\r\n"\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
\
	+ code.substr(b)
	var sh: = Shader.new()
	sh.code = code
	_shaders[multi] = sh
	return sh




func _process(delta: float) -> void :
	if player == null:
		return
	var t_us: = Time.get_ticks_usec()
	if _boot >= 0.0:
		_boot -= delta
		if _boot < 0.0 and not _boot_cfg.is_empty():
			start_config(_boot_cfg)
		elif _boot < 0.0 and _boot_args.size() >= 1:
			start(int(_boot_args[0]), int(_boot_args[1]) if _boot_args.size() > 1 else 8, float(_boot_args[2]) if _boot_args.size() > 2 else 6.0)
	if _pending:
		_check_pending(delta)
	if types.is_empty():
		_update_label(delta)
		return
	_t += delta
	for ty in types:
		(ty as CrowdType).mat.set_shader_parameter("crowd_time", _t)
	_waves_step(delta)
	_spawn_due()
	if _t >= _grid_t:
		_rebuild_grid()
		_grid_t = _t + 0.12
	if _kill_frame >= 0 and Engine.get_frames_drawn() >= _kill_frame:
		_kill_frame = -1
		_cleave(player.position, Vector2(0, -1), 2.0, true, false)
	_decisions()
	_attacks(delta)
	_run_swings()
	_shot_budget = minf(_shot_budget + SHOT_SPLATS_PER_SEC * delta, 6.0)
	if _shot_kills > 0:
		swing_result.emit(_shot_kills, _shot_at)
		_shot_kills = 0
	_reap()
	_upload()
	_update_label(delta)
	var aabb_c: Vector3 = player.position
	for ty in types:
		(ty as CrowdType).mmi.custom_aabb = AABB(aabb_c - Vector3(160, 60, 160), Vector3(320, 140, 320))
	_cost = lerpf(_cost, float(Time.get_ticks_usec() - t_us) / 1000.0, 0.1)
	if _stats:
		_stats_t -= delta
		if _stats_t <= 0.0:
			_stats_t = 2.0
			print("CROWD fps %d alive %d slain %d crowd %.2f ms draw calls %d objects %d" % [Engine.get_frames_per_second(), _alive, _killed, _cost, 
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), 
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])


var _stats_t: = 2.0
var _kill_frame: = -1


func _waves_step(delta: float) -> void :
	if not running:
		return
	_elapsed += delta
	if float(cfg["limit"]) > 0.0 and _elapsed >= float(cfg["limit"]):
		_end("time")
		return
	if bool(cfg["end_on_death"]) and bool(player.get("dead")):
		_end("death")
		return
	if _script:
		return
	if _trickle:
		_bearing += delta * 0.35
		_trickle_acc += float(cfg["rate"]) * delta
		while _trickle_acc >= 1.0:
			_trickle_acc -= 1.0
			if _alive + _q_due.size() >= _cap_alive or ( not _endless and _scheduled >= _total):
				break
			_scheduled += 1
			_q_due.append(_t)
			_q_ang.append(_bearing)
			_q_go.append(_t)
			_q_k.append(_scheduled)
			_q_n.append(40)
			_q_e.append(-1)
		if not _endless and _scheduled >= _total and _alive == 0 and _q_due.is_empty():
			_end("clear")
		return
	if _wave < _waves:
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			_wave_timer = _every
			_launch_wave()
	elif _alive == 0 and _q_due.is_empty():
		_end("clear")


func _launch_wave() -> void :
	_wave += 1
	var n: int = int(_wave_counts[_wave - 1])
	_scheduled += n
	_bearing += rng.randf_range(2.1, 4.2)
	var stagger: = float(cfg["stagger"])
	var go: = _t + stagger + 1.0
	for k in n:
		_q_due.append(_t + rng.randf() * stagger)
		_q_ang.append(_bearing)
		_q_go.append(go)
		_q_k.append(k)
		_q_n.append(n)
		_q_e.append(-1)
	wave_started.emit(_wave, _waves, n)


func _spawn_due() -> void :
	var k: = _q_due.size() - 1
	while k >= 0:
		if _q_due[k] <= _t:
			_spawn(_q_ang[k], _q_go[k], _q_k[k], _q_n[k], _q_e[k] if k < _q_e.size() else -1)
			_q_due.remove_at(k)
			_q_ang.remove_at(k)
			_q_go.remove_at(k)
			_q_k.remove_at(k)
			_q_n.remove_at(k)
			if k < _q_e.size():
				_q_e.remove_at(k)
		k -= 1


func _spawn(bearing: float, go: float, k: int, n: int, forced: = -1, at: = Vector3.INF) -> void :
	var pp: Vector3 = player.position
	var x: = 0.0
	var z: = 0.0
	var ok: = false
	if at != Vector3.INF:
		x = at.x + rng.randf_range(-0.6, 0.6)
		z = at.z + rng.randf_range(-0.6, 0.6)
		ok = int(player.tile_flags(int(floor(x)), int(floor( - z)))) == 0
		if not ok:
			x = at.x
			z = at.z
			ok = true
	var pattern: = String(cfg["pattern"])
	var rmin: = float(cfg["rmin"])
	var rmax: = maxf(float(cfg["rmax"]), rmin + 1.0)
	var width: = deg_to_rad(float(cfg["width"]))
	for tries in (0 if ok else 14):
		var r: = rng.randf_range(rmin, rmax)
		var ang: = bearing
		match pattern:
			"sides":
				ang = bearing + rng.randf_range(-1.0, 1.0) * width
			"ring":
				ang = rng.randf() * TAU
			"front":
				ang = atan2( - sin(float(player.get("cam_yaw"))), - cos(float(player.get("cam_yaw")))) + rng.randf_range(-1.0, 1.0) * width
			"scatter":
				ang = rng.randf() * TAU
				r = rng.randf_range(3.0, rmax)
		if pattern == "line":

			var lat: = (float(k % 40) - 19.5) * 1.1
			var depth: = rmin + float(k / 40) * 1.4
			x = pp.x + sin(bearing) * depth + cos(bearing) * lat
			z = pp.z + cos(bearing) * depth - sin(bearing) * lat
		else:
			x = pp.x + sin(ang) * r
			z = pp.z + cos(ang) * r
		if int(player.tile_flags(int(floor(x)), int(floor( - z)))) == 0:
			ok = true
			break
	if not ok:
		return

	var pick: = rng.randf() * _mix_sum
	var entry: Dictionary = _mix[_mix.size() - 1]
	var eidx: = _mix.size() - 1
	if forced >= 0 and forced < _mix.size():
		entry = _mix[forced]
		eidx = forced
	else:
		for ek in _mix.size():
			if pick <= float(_mix[ek]["w"]):
				entry = _mix[ek]
				eidx = ek
				break
	var tidx: int = int(entry["t"])
	var ty: CrowdType = types[tidx]
	if ty.free_slots.is_empty() and ty.used >= ty.cap:
		return
	var i: = _new_agent()
	if i < 0:
		return
	var slot: = -1
	if ty.free_slots.size() > 0:
		slot = ty.free_slots[ty.free_slots.size() - 1]
		ty.free_slots.resize(ty.free_slots.size() - 1)
	else:
		slot = ty.used
		ty.used += 1
		ty.mm.visible_instance_count = ty.used
	var size_mult: = float(entry["scale"]) * float(cfg["scale_mult"])
	a_type[i] = tidx
	a_slot[i] = slot
	a_state[i] = S_MOVE
	a_e[i] = eidx
	a_stamp[i] = -1
	a_hp[i] = maxi(1, int(round(float(entry["hp"]) * float(cfg["hp_mult"]))))
	if bool(entry.get("boss", false)):
		_boss_i = i
		_boss_max = a_hp[i]
	a_cd[i] = _t + rng.randf() * float(p["attack_secs"])
	a_rad[i] = size_mult
	a_beh[i] = {"chase": 0, "hold": 1, "charge": 2}.get(String(cfg["behaviour"]), 0)
	a_wait[i] = go
	a_x[i] = x
	a_z[i] = z
	a_y[i] = player.height_at(x, - z)
	a_vx[i] = 0.0
	a_vy[i] = 0.0
	a_vz[i] = 0.0
	a_t0[i] = _t
	a_hor[i] = 0.1
	a_next[i] = _t
	a_speed[i] = rng.randf_range(p["speed_min"], maxf(p["speed_max"], p["speed_min"])) * float(cfg["speed_mult"]) * float(entry.get("speed", 1.0))
	a_scale[i] = size_mult * (1.0 + rng.randf_range(-1.0, 1.0) * p["scale_var"])
	a_yaw[i] = atan2(pp.x - x, pp.z - z)
	a_clip[i] = -1
	a_tint[i] = rng.randf_range(0.82, 1.12)
	_alive += 1
	_decide(i)


func _new_agent() -> int:
	if _free_ids.size() > 0:
		var i: = _free_ids[_free_ids.size() - 1]
		_free_ids.resize(_free_ids.size() - 1)
		return i
	if _hw >= MAX_AGENTS:
		return -1
	_hw += 1
	return _hw - 1




func _decisions() -> void :
	var n: = _hw
	if n == 0:
		return
	var budget: = 220
	var T: = _t
	for k in n:
		var i: = (_cur + k) % n
		var st: = a_state[i]
		if st >= S_MOVE and st <= S_ATTACK and a_next[i] <= T:
			_decide(i)
			budget -= 1
			if budget <= 0:
				_cur = (i + 1) % n
				return
	_cur = 0



func _pos_of(i: int) -> Vector3:
	var dt: = clampf(_t - a_t0[i], 0.0, a_hor[i])
	return Vector3(a_x[i] + a_vx[i] * dt, a_y[i] + a_vy[i] * dt, a_z[i] + a_vz[i] * dt)


func _decide(i: int) -> void :
	var T: = _t
	var pp: Vector3 = player.position
	var cur: = _pos_of(i)
	var dx: = pp.x - cur.x
	var dz: = pp.z - cur.z
	var d: = sqrt(dx * dx + dz * dz)
	var speed: float = a_speed[i]
	var vx: = 0.0
	var vz: = 0.0
	var h: = 0.4
	var clip: = C_READY
	var yaw: float = a_yaw[i]
	var to_yaw: = atan2(dx, dz)
	var st: = S_IDLE
	var rad: float = a_rad[i]
	var waiting: = false
	if a_beh[i] == 1:
		if d <= float(cfg["aggro"]):
			a_beh[i] = 0
		else:
			waiting = true
	elif a_beh[i] == 2:
		if T >= a_wait[i]:
			a_beh[i] = 0
		else:
			waiting = true
	if waiting:
		yaw = lerp_angle(yaw, to_yaw, 0.3)
		h = 0.5
	elif d <= ATTACK_RANGE * rad:
		st = S_ATTACK
		clip = C_ATK if (i & 1) == 0 else C_ATK2
		yaw = lerp_angle(yaw, to_yaw, 0.6)
		h = 0.5
	else:
		var inv: = 1.0 / maxf(d, 0.001)
		vx = dx * inv * speed
		vz = dz * inv * speed
		h = 0.18 if d < 14.0 else 0.4
		if d < 20.0:
			_separation(i, cur.x, cur.z)
			vx += _sepx * speed * 1.6
			vz += _sepz * speed * 1.6
			var l: = sqrt(vx * vx + vz * vz)
			if l > speed:
				vx *= speed / l
				vz *= speed / l

		var room: = d - ATTACK_RANGE * rad * 0.85
		var step: = sqrt(vx * vx + vz * vz) * h
		if step > room and step > 0.001:
			var s: = maxf(room / step, 0.0)
			vx *= s
			vz *= s

		if (vx != 0.0 or vz != 0.0) and player._line_blocked(Vector2(cur.x, - cur.z), Vector2(cur.x + vx * h, - (cur.z + vz * h))):
			var done: = false
			for turn in [0.9, -0.9, 1.6, -1.6]:
				var cs: = cos(turn)
				var sn: = sin(turn)
				var rx: float = vx * cs - vz * sn
				var rz: float = vx * sn + vz * cs
				if not player._line_blocked(Vector2(cur.x, - cur.z), Vector2(cur.x + rx * h, - (cur.z + rz * h))):
					vx = rx
					vz = rz
					done = true
					break
			if not done:
				vx = 0.0
				vz = 0.0
		var sp2: = vx * vx + vz * vz
		if sp2 > 0.06:
			st = S_MOVE
			clip = C_WALK
			yaw = lerp_angle(yaw, atan2(vx, vz), 0.55)
		else:
			vx = 0.0
			vz = 0.0
			yaw = lerp_angle(yaw, to_yaw, 0.4)
	var y0: float = player.height_at(cur.x, - cur.z)
	var y1: float = player.height_at(cur.x + vx * h, - (cur.z + vz * h))
	a_x[i] = cur.x
	a_y[i] = y0
	a_z[i] = cur.z
	a_vx[i] = vx
	a_vz[i] = vz
	a_vy[i] = (y1 - y0) / h
	a_t0[i] = T
	a_hor[i] = h
	a_next[i] = T + h * 0.97
	a_yaw[i] = yaw
	a_state[i] = st
	if clip != a_clip[i]:
		a_clip[i] = clip
		a_cstart[i] = T - rng.randf() * 0.6
		a_cspeed[i] = clampf(sqrt(vx * vx + vz * vz) / WALK_TPS, 0.6, 2.4) if clip == C_WALK else rng.randf_range(0.9, 1.15)
	_put(i)



func _separation(i: int, x: float, z: float) -> void :
	_sepx = 0.0
	_sepz = 0.0
	var sep: float = SEP * a_rad[i]
	var cx: = int((x - _gx) / CELL)
	var cz: = int((z - _gz) / CELL)
	if cx < 1 or cz < 1 or cx >= GRID - 1 or cz >= GRID - 1:
		return
	for gz in range(cz - 1, cz + 2):
		for gx in range(cx - 1, cx + 2):
			var idx: = gz * GRID + gx
			for q in range(g_start[idx], g_start[idx + 1]):
				var j: = g_items[q]
				if j == i:
					continue
				var ox: = x - g_px[j]
				var oz: = z - g_pz[j]
				var d2: = ox * ox + oz * oz
				if d2 < sep * sep:
					if d2 < 0.0001:
						var a: = rng.randf() * TAU
						_sepx += cos(a)
						_sepz += sin(a)
					else:
						var d: = sqrt(d2)
						var w: = (sep - d) / sep / d
						_sepx += ox * w
						_sepz += oz * w


func _rebuild_grid() -> void :
	var pp: Vector3 = player.position
	_gx = pp.x - GRID * CELL * 0.5
	_gz = pp.z - GRID * CELL * 0.5
	g_start.fill(0)
	var sum: = Vector3.ZERO
	var n: = 0
	for i in _hw:
		var st: = a_state[i]
		g_cell[i] = -1
		if st < S_MOVE or st > S_ATTACK:
			continue
		var c: = _pos_of(i)
		g_px[i] = c.x
		g_pz[i] = c.z
		var cx: = int((c.x - _gx) / CELL)
		var cz: = int((c.z - _gz) / CELL)
		if cx >= 0 and cz >= 0 and cx < GRID and cz < GRID:
			var cell: = cz * GRID + cx
			g_cell[i] = cell
			g_start[cell + 1] += 1
		if absf(c.x - pp.x) < 70.0 and absf(c.z - pp.z) < 70.0:
			sum += c
			n += 1
	for k in GRID * GRID:
		g_start[k + 1] += g_start[k]
	var fill: = g_start.duplicate()
	for i in _hw:
		var cell: = g_cell[i]
		if cell >= 0:
			g_items[fill[cell]] = i
			fill[cell] += 1
	if n > 0:
		_centre = sum / n
		var s2: = 0.0
		for i in _hw:
			if g_cell[i] >= 0:
				var ddx: = g_px[i] - _centre.x
				var ddz: = g_pz[i] - _centre.z
				s2 += ddx * ddx + ddz * ddz
		_spread = sqrt(s2 / n) * 2.2
	else:
		_centre = pp
		_spread = 0.0





func _put(i: int) -> void :
	var ty: CrowdType = types[a_type[i]]
	var o: int = a_slot[i] * STRIDE
	var dead: = a_state[i] == S_DEAD
	ty.buf[o] = a_vx[i]
	ty.buf[o + 1] = a_vy[i]
	ty.buf[o + 2] = a_vz[i]
	ty.buf[o + 3] = a_yaw[i]
	ty.buf[o + 4] = a_scale[i]
	ty.buf[o + 5] = a_t0[i]
	ty.buf[o + 6] = a_rm[i] if dead else a_hor[i]
	ty.buf[o + 7] = a_spin[i] if dead else 0.0
	ty.buf[o + 8] = a_x[i]
	ty.buf[o + 9] = a_y[i]
	ty.buf[o + 10] = a_z[i]
	ty.buf[o + 11] = 1.5 if dead else 0.0
	ty.buf[o + 12] = float(a_clip[i])
	ty.buf[o + 13] = a_cstart[i]
	ty.buf[o + 14] = a_cspeed[i]
	ty.buf[o + 15] = 1.0 if dead else 0.0
	ty.buf[o + 16] = a_tint[i]
	ty.dirty = true


func _release(i: int) -> void :
	var ty: CrowdType = types[a_type[i]]
	var o: int = a_slot[i] * STRIDE
	for k in STRIDE:
		ty.buf[o + k] = 0.0
	ty.free_slots.append(a_slot[i])
	ty.dirty = true
	a_state[i] = S_FREE
	_free_ids.append(i)


func _reap() -> void :
	for i in _hw:
		if a_state[i] == S_DEAD and _t >= a_rm[i]:
			_release(i)


func _upload() -> void :
	for ty in types:
		var t: CrowdType = ty
		if t.dirty and t.rows > 0:
			t.tex.update(Image.create_from_data(IPR * 5, t.rows, false, Image.FORMAT_RGBAF, t.buf.to_byte_array()))
			t.dirty = false




func _on_swing(server_yaw: float, step: int, jump: bool) -> void :
	if not running or types.is_empty():
		return
	var origin: Vector3 = player.position
	var dir: = Vector2(sin(server_yaw), - cos(server_yaw))
	var delay: = maxf(float(player.get("swing_seconds")) * 0.3, 0.12)
	var chain: Array = player.get("combo_anims")
	var finisher: bool = chain.size() >= 3 and step == chain.size() - 1
	_swings.append([_t + delay, origin, dir, float(player.get("swing_reach")), jump, finisher])


func _on_power_swing(server_yaw: float, power: float) -> void :
	if not running or types.is_empty():
		return
	var dir: = Vector2(sin(server_yaw), - cos(server_yaw))
	_swings.append([_t + 0.2, player.position, dir, float(player.get("swing_reach")), false, true, power])


func _run_swings() -> void :
	var k: = _swings.size() - 1
	while k >= 0:
		var s: Array = _swings[k]
		if _t >= float(s[0]):
			_cleave(player.position, s[2], float(s[3]), bool(s[4]), bool(s[5]), float(s[6]) if s.size() > 6 else 0.0)
			_swings.remove_at(k)
		k -= 1


func _cleave(origin: Vector3, dir: Vector2, reach: float, jump: bool, finisher: bool, power: = 0.0) -> void :
	var r: = reach * float(p["reach_mult"]) * (1.35 if finisher else 1.0) * (1.1 + 0.25 * power if power > 0.0 else 1.0)
	if jump:
		r = maxf(r, 4.5)
	var cos_half: = -2.0 if jump else cos(minf(deg_to_rad(float(p["arc"])) * (1.3 if finisher else 1.0) * (1.05 + 0.5 * power if power > 0.0 else 1.0), TAU) * 0.5)
	var hits: Array = []
	for i in _hw:
		var st: = a_state[i]
		if st < S_MOVE or st > S_ATTACK:
			continue
		var c: = _pos_of(i)
		var dx: = c.x - origin.x
		var dz: = c.z - origin.z
		var d2: = dx * dx + dz * dz
		if d2 > r * r:
			continue
		if not jump and d2 > 0.01:
			var inv: = 1.0 / sqrt(d2)
			if (dx * dir.x + dz * dir.y) * inv < cos_half:
				continue
		hits.append([d2, i])
	hits.sort()
	var kills: = 0
	var maxk: = int(float(p["max_kills"]) * (1.5 if power > 0.0 else 1.0))
	var splats: = int(p["splats"])
	var max_hit: = int(p["max_hit"])
	for n in mini(hits.size(), maxk):
		var i: int = hits[n][1]
		var c: = _pos_of(i)
		var away: = Vector2(c.x - origin.x, c.z - origin.z)
		if away.length() < 0.01:
			away = dir
		away = away.normalized()
		var dmg: = int(rng.randi_range(0, max_hit) * (1.8 + 1.6 * power if power > 0.0 else 1.0))
		if _is_boss(i):
			dmg = int(dmg * BOSS_SWING_MULT)
		if n < splats:
			FX.hitsplat(self, Vector3(c.x, c.y + 1.3, c.z), dmg, 1 if dmg > 0 else 0, "c%d" % i)
		a_hp[i] -= dmg
		if a_hp[i] <= 0:
			_kill(i, c, away, jump or power > 0.5)
			kills += 1
		elif dmg > 0:
			_knock(i, c, away)
	if kills > 0:
		swing_result.emit(kills, origin)


func _knock(i: int, c: Vector3, away: Vector2) -> void :
	if _is_boss(i):
		return
	a_x[i] = c.x
	a_y[i] = c.y
	a_z[i] = c.z
	a_vx[i] = away.x * 6.0
	a_vz[i] = away.y * 6.0
	a_vy[i] = 0.0
	a_t0[i] = _t
	a_hor[i] = 0.22
	a_next[i] = _t + 0.3
	a_state[i] = S_MOVE
	_put(i)


func _kill(i: int, c: Vector3, away: Vector2, jump: bool) -> void :
	var fling: float = p["fling"] * (1.4 if jump else 1.0)
	var boss: = _is_boss(i)
	var e: int = a_e[i]
	if boss:
		fling = 0.0
	elif running and e >= 0 and e < _mix.size() and int(_mix[e]["split"]) >= 0:
		for _k in int(_mix[e]["split_n"]):
			if _alive < _cap_alive:
				_scheduled += 1
				_spawn(0.0, _t, 0, 1, int(_mix[e]["split"]), c)
	a_state[i] = S_DEAD
	_alive -= 1
	_killed += 1
	a_x[i] = c.x
	a_y[i] = c.y
	a_z[i] = c.z
	a_t0[i] = _t
	if fling > 0.01:
		var s: = rng.randf_range(5.0, 9.0) * fling
		a_vx[i] = away.x * s
		a_vz[i] = away.y * s
		a_vy[i] = rng.randf_range(4.5, 8.0) * fling
		a_spin[i] = 2.0 if (jump or rng.randf() < 0.3) else 1.0
		a_cspeed[i] = 2.2
	else:
		a_vx[i] = 0.0
		a_vz[i] = 0.0
		a_vy[i] = 0.0
		a_spin[i] = 0.0
		a_cspeed[i] = 1.0
	a_hor[i] = 0.0
	a_rm[i] = _t + p["linger"] + 2.0 * a_vy[i] / 22.0 + (4.0 if boss else 0.0)
	a_clip[i] = C_DEATH
	a_cstart[i] = _t
	_put(i)
	if boss:
		_boss_i = -1
		boss_died.emit(c)



func end_run(reason: String) -> void :
	_end(reason)




var _atk_t: = 0.0


func _attacks(delta: float) -> void :
	_atk_t -= delta
	if _atk_t > 0.0:
		return
	_atk_t = 0.25
	var max_dmg: = int(p["dmg"])
	var immune: bool = max_dmg <= 0 or not hurt_cb.is_valid() or bool(player.get("dead")) or float(player.get("dash_left")) > 0.0
	var hits: Array = []
	for i in _hw:
		if a_state[i] != S_ATTACK or a_cd[i] > _t:
			continue
		a_cd[i] = _t + float(p["attack_secs"]) * rng.randf_range(0.85, 1.2)
		if immune or rng.randf() > float(p["hit_chance"]):
			continue
		var d: = rng.randi_range(1, max_dmg)
		if _is_boss(i):
			d *= BOSS_HIT_MULT
		if bool(player.get("blocking")):
			d = int(d * 0.3)
		if d > 0:
			hits.append(d)
	if hits.is_empty():
		return
	var extra: = 0
	for k in range(6, hits.size()):
		extra += int(hits[k])
	for k in mini(6, hits.size()):
		var d: int = hits[k] + (extra if k == 5 else 0)
		hurt_cb.call(d)



func assist(me: Vector2, aim: Vector2, max_range: float, cone: float, any_direction: bool) -> Array:
	var best: = []
	var best_score: = INF
	for i in _hw:
		var st: = a_state[i]
		if st < S_MOVE or st > S_ATTACK:
			continue
		var c: = _pos_of(i)
		var d: = Vector2(c.x - me.x, - c.z - me.y)
		var dist: = d.length()
		if dist > max_range or dist < 0.01:
			continue
		var angle: = absf(aim.angle_to(d))
		if not any_direction and angle > cone:
			continue
		var score: = angle * 2.0 + dist * 0.4 if not any_direction else dist
		if score < best_score:
			best_score = score
			best = [score, d.normalized()]
	return best




func _ensure_label() -> void :
	if hud == null:
		return
	if _label == null:
		_label = Label.new()
		preload("res://ui_font.gd").hud(_label, 32, Color(1.0, 0.92, 0.0))
		_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_label.position.y = 8
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(_label)
	_label.visible = true


func _update_label(delta: float) -> void :
	if _label == null or not _label.visible:
		return
	_label_t -= delta
	if _label_t > 0.0:
		return
	_label_t = 0.2
	var secs: = _elapsed
	var tag: = "TIME"
	if float(cfg.get("limit", 0.0)) > 0.0:
		secs = maxf(float(cfg["limit"]) - _elapsed, 0.0)
		tag = "LEFT"
	var clock: = "%s %d:%02d" % [tag, int(secs) / 60, int(secs) % 60]
	if _pending:
		_label.text = "GETTING THE MONSTERS READY..."
	elif not running and _done:
		_label.text = "%s     SLAIN %d     %s" % [_end_text, _killed, clock]
	elif _script:
		_label.text = "SLAIN %d     %s" % [_killed, clock]
	elif _trickle:
		_label.text = "ALIVE %d     SLAIN %d     %s" % [_alive, _killed, clock]
	else:
		_label.text = "WAVE %d / %d     ALIVE %d     SLAIN %d     %s" % [_wave, _waves, _alive, _killed, clock]

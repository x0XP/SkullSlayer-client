extends Node








signal changed

enum Mode{FOLLOW, DRONE, ORBIT, CRANE, FREE, PATH, AUTO}
const MODE_NAMES: = ["Follow (game)", "Drone chase", "Orbit", "Crane", "Free fly", "Path", "Auto director"]
const LETTERBOX: = [0.0, 2.39, 2.0, 1.85]
const LETTERBOX_NAMES: = ["Letterbox off", "2.39:1", "2:1", "1.85:1"]
const TIME_SCALES: = [1.0, 0.5, 0.25, 0.1]
const BLEND_TIME: = 0.9
const SETTINGS_FILE: = "user://camera_director.json"
const PATHS_FILE: = "user://camera_paths.json"


const PARAMS: = {
	"drone_dist": ["Distance behind", 2.0, 40.0, 0.5, 8.0], 
	"drone_height": ["Height", 0.5, 30.0, 0.25, 4.0], 
	"drone_lag": ["Follow tightness (low = floaty)", 0.5, 10.0, 0.1, 2.2], 
	"drone_roll": ["Bank in turns (degrees)", 0.0, 25.0, 0.5, 7.0], 
	"drone_ahead": ["Look ahead (seconds of movement)", 0.0, 1.5, 0.05, 0.4], 
	"orbit_speed": ["Speed (degrees / s, negative = other way)", -90.0, 90.0, 1.0, 14.0], 
	"orbit_radius": ["Radius", 2.0, 80.0, 0.5, 10.0], 
	"orbit_height": ["Height", 0.0, 40.0, 0.25, 3.5], 
	"orbit_crowd": ["Orbit the crowd centre instead of you (0/1)", 0.0, 1.0, 1.0, 0.0], 
	"crane_seconds": ["Duration (s)", 2.0, 40.0, 0.5, 9.0], 
	"crane_height": ["Top height", 4.0, 150.0, 1.0, 45.0], 
	"crane_radius": ["Top distance", 3.0, 100.0, 1.0, 26.0], 
	"crane_spin": ["Spin (degrees / s)", -45.0, 45.0, 1.0, 9.0], 
	"crane_down": ["Come down instead of rising (0/1)", 0.0, 1.0, 1.0, 0.0], 
	"free_speed": ["Fly speed (scroll wheel changes it)", 1.0, 150.0, 0.5, 9.0], 
	"free_smooth": ["Smoothing (0 = raw, higher = snappier)", 0.0, 20.0, 0.5, 5.0], 
	"path_seconds": ["Duration (s)", 2.0, 180.0, 0.5, 14.0], 
	"path_loop": ["Loop (0/1)", 0.0, 1.0, 1.0, 0.0], 
	"path_ease": ["Ease in and out when not looping (0/1)", 0.0, 1.0, 1.0, 1.0], 
	"fx_fov": ["Field of view offset", -30.0, 45.0, 0.5, 0.0], 
	"fx_punch": ["Zoom punch on big hits", 0.0, 25.0, 0.5, 7.0], 
	"fx_bighit": ["What counts as a big hit (damage)", 1.0, 200.0, 1.0, 20.0], 
	"fx_shake": ["Shake on big hits", 0.0, 0.5, 0.01, 0.07], 
	"fx_dof": ["Depth of field amount", 0.0, 1.0, 0.01, 0.15], 
	"fx_shorts_dim": ["9:16 guide: dim outside", 0.0, 1.0, 0.05, 0.6], 
	"follow_collide": ["Pull in at walls and blocked tiles (0/1)", 0.0, 1.0, 1.0, 1.0], 
	"follow_in": ["Pull-in speed (higher = snappier)", 1.0, 40.0, 0.5, 12.0], 
	"follow_out": ["Ease-out speed (lower = calmer)", 0.5, 20.0, 0.5, 2.5], 
	"auto_cut": ["Seconds per shot", 2.0, 30.0, 0.5, 6.0], 
	"auto_hard": ["Hard cuts instead of blends (0/1)", 0.0, 1.0, 1.0, 1.0], 
}
const GROUP_TITLES: = {"drone": "Drone chase", "orbit": "Orbit", "crane": "Crane", "free": "Free fly", "path": "Path", 
	"fx": "Effects", "follow": "Follow camera (game view)", "auto": "Auto director"}

var cam: Camera3D
var player: Node3D
var npcs: Node3D
var crowd: Node3D
var hud: CanvasLayer
var p: = {}
var mode: = Mode.FOLLOW
var ui_hidden: = false
var letterbox: = 0
var time_index: = 0
var shorts_guide: = false
var dof_on: = false
var keys: Array = []
var path_playing: = false

var _last_xf: = Transform3D.IDENTITY
var _have_last: = false
var _blend: = 1.0
var _kind: = "follow"
var _base_fov: = 0.0
var _last_fov: = -1.0
var _punch: = 0.0
var _native_shakes: Dictionary = {}
var _shake_amt: = 0.0
var _shake_t: = 0.0
var _toast: = ""
var _toast_t: = 0.0
var _bars: = 0.0
var _overlay: Control
var _attrs: CameraAttributesPractical
var _frozen: = false
var _synth_before: = false
var _save_t: = -1.0

var _pos: = Vector3.ZERO
var _look: = Vector3.ZERO
var _prev_pp: = Vector3.ZERO
var _vel: = Vector3.ZERO
var _heading: = Vector3.FORWARD
var _yaw_off: = 0.0
var _roll: = 0.0

var _orbit_a: = 0.0
var _cs: = Vector3.ZERO
var _crane_t: = 0.0
var _crane_a: = 0.0
var _crowd_t: = 0.0
var _crowd_c: = Vector3.ZERO
var _crowd_r: = 0.0
var _crowd_n: = 0

var _fp: = Vector3.ZERO
var _fyaw: = 0.0
var _fpitch: = 0.0
var _fyaw_t: = 0.0
var _fpitch_t: = 0.0
var _fvel: = Vector3.ZERO

var _path_t: = 0.0
var _path_fov: = -1.0

var _shot: = "drone"
var _auto_t: = 0.0
var _auto_dir: = 1.0
var _auto_r: = 10.0
var _auto_h: = 3.0
var _hero_t: = 0.0


func _ready() -> void :
	process_priority = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in PARAMS:
		p[k] = PARAMS[k][4]
	_load_settings()
	_build_overlay()
	var cli: = OS.get_cmdline_user_args()
	var i: = cli.find("--director")
	if i >= 0 and i + 1 < cli.size():
		var m: = int(cli[i + 1])
		_apply_cli.call_deferred(m, cli)


func _apply_cli(m: int, cli: PackedStringArray) -> void :
	if cli.has("--dirdemopath"):
		var pp: Vector3 = player.position
		for off in [Vector3(-8, 3, 8), Vector3(0, 6, 10), Vector3(8, 2, 6)]:
			var xf: = _look_xf(pp + off, pp + Vector3(0, 1.3, 0))
			keys.append({"p": xf.origin, "q": xf.basis.get_rotation_quaternion(), "fov": 60.0 - off.y * 2.0})
	set_mode(m)
	if cli.has("--dirhide"):
		set_ui_hidden(true)
	var li: = cli.find("--dirletterbox")
	if li >= 0 and li + 1 < cli.size():
		letterbox = clampi(int(cli[li + 1]), 0, LETTERBOX.size() - 1)
	if cli.has("--dirshorts"):
		shorts_guide = true
	if cli.has("--dirdof"):
		set_dof(true)
	var pi: = cli.find("--dirparam")
	if pi >= 0 and pi + 1 < cli.size():
		for pair in cli[pi + 1].split(","):
			var kv: = pair.split("=")
			if kv.size() == 2 and p.has(kv[0]):
				p[kv[0]] = float(kv[1])
	changed.emit()




func set_mode(m: int) -> void :
	m = clampi(m, 0, MODE_NAMES.size() - 1)
	mode = m as Mode
	path_playing = false
	_freeze(mode == Mode.FREE)
	if mode == Mode.FREE:
		_fp = cam.global_position
		var e: = cam.global_transform.basis.get_euler()
		_fyaw = e.y
		_fpitch = e.x
		_fyaw_t = _fyaw
		_fpitch_t = _fpitch
		_fvel = Vector3.ZERO
	if mode == Mode.PATH:
		if keys.size() >= 2:
			path_playing = true
			_path_t = 0.0
		else:
			mode = Mode.FREE
			_freeze(true)
			_fp = cam.global_position
			var e2: = cam.global_transform.basis.get_euler()
			_fyaw = e2.y
			_fpitch = e2.x
			_fyaw_t = _fyaw
			_fpitch_t = _fpitch
			say("Path needs 2 keys: fly with Free fly, F4 adds a key")
	_blend = 0.0
	_kind = ""
	if mode == Mode.AUTO:
		_auto_t = 0.0
	say(MODE_NAMES[mode])
	changed.emit()


func cycle_mode(dir: int) -> void :
	var m: = posmod(int(mode) + dir, MODE_NAMES.size())
	if m == int(Mode.PATH) and keys.size() < 2:
		m = posmod(m + dir, MODE_NAMES.size())
	set_mode(m)


func set_ui_hidden(on: bool) -> void :
	ui_hidden = on
	if hud != null:
		hud.visible = not on
	if on:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode != Mode.FREE else Input.mouse_mode
	changed.emit()


func set_dof(on: bool) -> void :
	dof_on = on
	if on:
		if _attrs == null:
			_attrs = CameraAttributesPractical.new()
		cam.attributes = _attrs
	else:
		cam.attributes = null
	say("Depth of field " + ("on" if on else "off"))
	changed.emit()


func set_time_index(i: int) -> void :
	time_index = posmod(i, TIME_SCALES.size())
	Engine.time_scale = TIME_SCALES[time_index]
	say("Time x%s" % str(TIME_SCALES[time_index]))
	changed.emit()


func set_letterbox(i: int) -> void :
	letterbox = posmod(i, LETTERBOX.size())
	say(LETTERBOX_NAMES[letterbox])
	changed.emit()


func set_param(key: String, value: float) -> void :
	p[key] = value
	_save_t = 1.0


func say(text: String) -> void :
	_toast = text
	_toast_t = 2.2


func punch(amount: float) -> void :
	_punch = - absf(amount) * _motion()




func _motion() -> float:
	return clampf(float(player.get("shake_scale")), 0.0, 1.0) if player != null and player.get("shake_scale") != null else 1.0



func native_shake(axis: int, jitter: int, amplitude: int, frequency: int, seconds: float) -> void :
	if axis < 0 or axis > 4 or _motion() <= 0.0:
		return
	if seconds <= 0 or (jitter == 0 and amplitude == 0):
		_native_shakes.erase(axis)
	else:
		_native_shakes[axis] = {"jitter": jitter, "amplitude": amplitude, "frequency": frequency, "left": seconds, "cycle": 0.0, "sample": -1, "offset": 0.0}


func _native_shake_pose(pose: Transform3D, dt: float) -> Transform3D:
	for axis in _native_shakes.keys():
		var effect: Dictionary = _native_shakes[axis]
		effect["left"] -= dt
		if effect["left"] <= 0:
			_native_shakes.erase(axis)
			continue
		effect["cycle"] += dt * 50.0
		var cycle: = int(effect["cycle"])
		if cycle != effect["sample"]:
			effect["sample"] = cycle
			effect["offset"] = randi_range( - int(effect["jitter"]), int(effect["jitter"])) + sin(float(cycle) * float(effect["frequency"]) / 100.0) * float(effect["amplitude"])
		var offset: = float(effect["offset"]) * _motion()
		if axis < 3:
			pose.origin[axis] += offset / 128.0 * (-1.0 if axis == 2 else 1.0)
		else:
			pose.basis = pose.basis * Basis(Vector3.UP if axis == 3 else Vector3.RIGHT, offset * TAU / 2048.0)
	return pose


func shake(amount: float, seconds: float) -> void :
	if _motion() <= 0.0:
		return
	_shake_amt = maxf(_shake_amt, amount)
	_shake_t = maxf(_shake_t, seconds)



func on_hit(dmg: int, _at: Vector3) -> void :
	if dmg <= 0:
		return
	if float(dmg) >= p["fx_bighit"]:
		punch(p["fx_punch"])
		shake(p["fx_shake"], 0.28)
		if mode == Mode.AUTO and _shot != "hero":
			_start_shot("hero")
			_hero_t = 2.4
	else:
		punch(p["fx_punch"] * 0.15)


func on_me_hit(dmg: int) -> void :
	if dmg > 0:
		shake(p["fx_shake"] * 0.5, 0.18)



func on_wave() -> void :
	if mode == Mode.AUTO:
		_start_shot("wide")
		_auto_t = p["auto_cut"]




func add_key() -> void :
	var fov: = _base_fov + float(p["fx_fov"])
	keys.append({"p": cam.global_position, "q": cam.global_transform.basis.get_rotation_quaternion(), "fov": fov})
	say("Path key %d" % keys.size())
	changed.emit()


func remove_key() -> void :
	if keys.size() > 0:
		keys.pop_back()
	say("Path keys: %d" % keys.size())
	changed.emit()


func clear_keys() -> void :
	keys.clear()
	path_playing = false
	say("Path cleared")
	changed.emit()



func cycle_view() -> void :
	if mode == Mode.FREE and keys.size() >= 2:
		set_mode(Mode.PATH)
	elif mode == Mode.FOLLOW or (mode != Mode.FREE and mode != Mode.PATH):
		set_mode(Mode.FREE)
	else:
		set_mode(Mode.FOLLOW)


func toggle_path() -> void :
	if mode == Mode.PATH:
		set_mode(Mode.FOLLOW)
	elif keys.size() >= 2:
		set_mode(Mode.PATH)
	else:
		say("Path needs 2 keys (F4)")


func path_names() -> Array:
	return _read_paths().keys()


func save_path(path_name: String) -> void :
	if path_name == "" or keys.is_empty():
		return
	var all: = _read_paths()
	var ks: = []
	for k in keys:
		var q: Quaternion = k["q"]
		var v: Vector3 = k["p"]
		ks.append([v.x, v.y, v.z, q.x, q.y, q.z, q.w, k["fov"]])
	all[path_name] = {"keys": ks, "seconds": p["path_seconds"], "loop": p["path_loop"]}
	var f: = FileAccess.open(PATHS_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(all))
	say("Saved path '%s'" % path_name)
	changed.emit()


func load_path(path_name: String) -> void :
	var all: = _read_paths()
	if not all.has(path_name):
		return
	keys.clear()
	for a in all[path_name]["keys"]:
		keys.append({"p": Vector3(a[0], a[1], a[2]), "q": Quaternion(a[3], a[4], a[5], a[6]), "fov": float(a[7])})
	p["path_seconds"] = float(all[path_name].get("seconds", p["path_seconds"]))
	p["path_loop"] = float(all[path_name].get("loop", p["path_loop"]))
	say("Loaded path '%s' (%d keys)" % [path_name, keys.size()])
	changed.emit()


func _read_paths() -> Dictionary:
	var f: = FileAccess.open(PATHS_FILE, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else {}


func _load_settings() -> void :
	var f: = FileAccess.open(SETTINGS_FILE, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	for k in d:
		if p.has(k):
			p[k] = clampf(float(d[k]), float(PARAMS[k][1]), float(PARAMS[k][2]))


func _save_settings() -> void :
	var f: = FileAccess.open(SETTINGS_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(p))




func _unhandled_input(event: InputEvent) -> void :
	if cam == null or (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):
		return
	if not bool(get_parent().get("is_admin")):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if preload("res://binds.gd").tab_page(event) != "":
			return
		var shift: bool = event.shift_pressed
		match event.keycode:
			KEY_F2:
				cycle_mode(-1 if shift else 1)
			KEY_HOME:
				set_mode(Mode.FOLLOW)
			KEY_F4:
				if shift:
					clear_keys()
				else:
					add_key()
			KEY_F5:
				cycle_view()
			KEY_F6:
				set_letterbox(letterbox + 1)
			KEY_F7:
				set_time_index(time_index + 1)
			KEY_F8:
				shorts_guide = not shorts_guide
				say("9:16 guide " + ("on" if shorts_guide else "off"))
				changed.emit()
			KEY_F9:
				set_dof( not dof_on)
			_:
				if mode == Mode.FREE and (event.keycode == KEY_E or event.keycode == KEY_Q):
					get_viewport().set_input_as_handled()
				return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel: Vector2 = event.relative
		match mode:
			Mode.FREE:
				_fyaw_t -= rel.x * 0.0025
				_fpitch_t = clampf(_fpitch_t - rel.y * 0.0025, -1.55, 1.55)
			Mode.DRONE:
				_yaw_off -= rel.x * 0.003
				p["drone_height"] = clampf(p["drone_height"] + rel.y * 0.02, 0.5, 30.0)
			Mode.ORBIT:
				_orbit_a -= rel.x * 0.003
				p["orbit_height"] = clampf(p["orbit_height"] + rel.y * 0.02, 0.0, 40.0)
	elif event is InputEventMouseButton and mode == Mode.FREE:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			p["free_speed"] = minf(p["free_speed"] * 1.15, 150.0)
			say("Fly speed %.1f" % p["free_speed"])
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			p["free_speed"] = maxf(p["free_speed"] / 1.15, 1.0)
			say("Fly speed %.1f" % p["free_speed"])




func _process(delta: float) -> void :
	if cam == null or player == null:
		return
	var real_dt: = delta / maxf(Engine.time_scale, 0.02)
	player.set("cam_collide", float(p["follow_collide"]) >= 0.5)
	player.set("cam_in_rate", float(p["follow_in"]))
	player.set("cam_out_rate", float(p["follow_out"]))
	if TIME_SCALES[time_index] < 1.0 and Engine.time_scale >= 0.999:
		Engine.time_scale = TIME_SCALES[time_index]
	if _save_t > 0.0:
		_save_t -= real_dt
		if _save_t <= 0.0:
			_save_settings()

	if _last_fov < 0.0 or absf(cam.fov - _last_fov) > 0.01:
		_base_fov = cam.fov
	var follow_xf: = cam.global_transform
	if not _have_last:
		_last_xf = follow_xf
		_have_last = true

	var want: = _kind_for_mode()
	player.cam_follow_view = want == "follow"
	if player.character != null:
		player.character.set_first_person_view(player.first_person_active())
	if want != _kind:
		_kind = want
		_enter_kind(want)
	_path_fov = -1.0
	var target: = follow_xf
	if _kind != "follow":
		target = _view(_kind, delta, real_dt, follow_xf)

	var out: = target
	if _blend < 1.0:
		_blend = minf(_blend + real_dt / BLEND_TIME, 1.0)
		out = _last_xf.interpolate_with(target, _blend * _blend * (3.0 - 2.0 * _blend))
	_last_xf = out


	if _kind != "follow" and player.get("shake_time") != null and float(player.get("shake_time")) > 0.0:
		_shake_amt = maxf(_shake_amt, float(player.get("shake_amount")))
		_shake_t = maxf(_shake_t, float(player.get("shake_time")))
	if _shake_t > 0.0:
		_shake_t -= real_dt
		var s: = _shake_amt * _motion() * clampf(_shake_t / 0.3, 0.0, 1.0)
		out.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * s
		if _shake_t <= 0.0:
			_shake_amt = 0.0


	if _kind != "follow" and _kind != "free":
		var g: float = player.height_at(out.origin.x, - out.origin.z) + 0.5
		if out.origin.y < g:
			out.origin.y = g
	cam.global_transform = _native_shake_pose(out, real_dt)


	if _kind != "follow" and _kind != "free":
		var f: = - out.basis.z
		player.set("cam_yaw", atan2( - f.x, - f.z))
		player.set("cam_pitch", clampf( - asin(clampf(f.y, -1.0, 1.0)), -0.15, 1.25))

	_punch = _punch * exp(-6.0 * real_dt)
	var fov: = (_base_fov + float(p["fx_fov"]) + _punch) if _path_fov < 0.0 else (_path_fov + _punch)
	cam.fov = clampf(fov, 15.0, 120.0)
	_last_fov = cam.fov

	if dof_on and _attrs != null:
		_update_dof(out)
	_update_overlay(real_dt)


func _kind_for_mode() -> String:
	match mode:
		Mode.DRONE: return "drone"
		Mode.ORBIT: return "orbit"
		Mode.CRANE: return "crane"
		Mode.FREE: return "free"
		Mode.PATH: return "path"
		Mode.AUTO: return _shot
	return "follow"


func _freeze(on: bool) -> void :
	if on == _frozen or player == null:
		return
	_frozen = on
	if on:
		_synth_before = bool(player.get("use_synthetic"))
		player.set("use_synthetic", true)
		player.set("synthetic_input", Vector2.ZERO)
	else:
		player.set("use_synthetic", _synth_before)
	player.set_process_unhandled_input( not on)



func _enter_kind(kind: String) -> void :
	var pp: Vector3 = player.position
	var cur: = _last_xf
	var fwd: = - cur.basis.z
	match kind:
		"drone":
			_pos = cur.origin
			_look = pp + Vector3(0, 1.3, 0)
			_prev_pp = pp
			_vel = Vector3.ZERO
			_heading = Vector3(fwd.x, 0, fwd.z).normalized() if Vector2(fwd.x, fwd.z).length() > 0.01 else Vector3.FORWARD
			_yaw_off = 0.0
			_roll = 0.0
		"orbit", "hero", "wide":
			var c: = _center(kind == "wide" or float(p["orbit_crowd"]) > 0.5)
			_cs = c
			_orbit_a = atan2(cur.origin.x - c.x, cur.origin.z - c.z)
		"crane":
			_cs = pp
			_crane_t = 0.0
			_crane_a = atan2(cur.origin.x - pp.x, cur.origin.z - pp.z)
	if kind == "follow":
		_blend = 0.0
	if mode == Mode.AUTO and p["auto_hard"] > 0.5 and kind != "follow":
		_blend = 1.0


func _view(kind: String, delta: float, real_dt: float, follow_xf: Transform3D) -> Transform3D:
	match kind:
		"drone": return _drone(delta)
		"orbit": return _orbit(delta, p["orbit_radius"], p["orbit_height"], p["orbit_speed"] * _auto_mul(), float(p["orbit_crowd"]) > 0.5)
		"hero": return _orbit(delta, 4.2, 0.9, 22.0 * _auto_dir, false)
		"wide": return _orbit(delta, 32.0, 16.0, 3.0 * _auto_dir, true)
		"crane": return _crane(delta)
		"free": return _free(real_dt)
		"path": return _path(real_dt, follow_xf)
	return follow_xf


func _auto_mul() -> float:
	return _auto_dir if mode == Mode.AUTO else 1.0


func _look_xf(pos: Vector3, at: Vector3, roll: = 0.0) -> Transform3D:
	var d: = at - pos
	if d.length() < 0.01:
		d = Vector3.FORWARD
	var b: = Basis.looking_at(d.normalized(), Vector3.UP)
	if absf(roll) > 0.0001:
		b = b * Basis(Vector3.BACK, roll)
	return Transform3D(b, pos)




func _drone(dt: float) -> Transform3D:
	var pp: Vector3 = player.position
	dt = maxf(dt, 0.0001)
	_vel = _vel.lerp((pp - _prev_pp) / dt, 1.0 - exp(-8.0 * dt))
	_prev_pp = pp
	var hv: = Vector3(_vel.x, 0, _vel.z)
	if hv.length() > 0.8:
		_heading = _heading.lerp(hv.normalized(), 1.0 - exp(-2.2 * dt))
		if _heading.length() < 0.001:
			_heading = hv.normalized()
		_heading = _heading.normalized()
	var h: = _heading.rotated(Vector3.UP, _yaw_off)
	var want: = pp + Vector3.UP * float(p["drone_height"]) - h * float(p["drone_dist"])
	_pos = _pos.lerp(want, 1.0 - exp( - float(p["drone_lag"]) * dt))
	var aim: = pp + Vector3(0, 1.3, 0) + _vel * float(p["drone_ahead"])
	_look = _look.lerp(aim, 1.0 - exp( - float(p["drone_lag"]) * 1.6 * dt))
	var right: = Vector3.UP.cross(_pos - _look).normalized()
	var lateral: = _vel.dot(right)
	var lim: = deg_to_rad(float(p["drone_roll"]))
	_roll = lerpf(_roll, clampf(lateral * lim / 7.0, - lim, lim), 1.0 - exp(-3.0 * dt))
	return _look_xf(_pos, _look, _roll)





func _center(crowd: bool) -> Vector3:
	var pp: Vector3 = player.position
	if crowd and self.crowd != null and self.crowd.alive_count() >= 3:
		_crowd_c = self.crowd.centre()
		_crowd_r = self.crowd.spread()
		_crowd_n = self.crowd.alive_count()
		return _crowd_c.lerp(pp, 0.2)
	if not crowd or npcs == null:
		return pp
	_crowd_t -= get_process_delta_time()
	if _crowd_t <= 0.0:
		_crowd_t = 0.25
		var table: Dictionary = npcs.get("npcs")
		var pts: = PackedVector3Array()
		var horde: = PackedVector3Array()
		for key in table:
			var node: Node3D = table[key]["node"]
			if node.position.distance_squared_to(pp) < 2500.0 and int(table[key].get("state", 0)) != 5:
				pts.append(node.position)
				if int(key) >= 3000000:
					horde.append(node.position)
		var use: = horde if horde.size() >= 3 else pts
		_crowd_n = use.size()
		if _crowd_n >= 3:
			var sum: = Vector3.ZERO
			for q in use:
				sum += q
			_crowd_c = sum / _crowd_n
			var spread: = 0.0
			for q in use:
				spread = maxf(spread, q.distance_to(_crowd_c))
			_crowd_r = spread
	return _crowd_c.lerp(pp, 0.25) if _crowd_n >= 3 else pp


func _orbit(dt: float, radius: float, height: float, speed_deg: float, crowd: bool) -> Transform3D:
	var c: = _center(crowd)
	_cs = _cs.lerp(c, 1.0 - exp(-3.0 * dt))
	_orbit_a += deg_to_rad(speed_deg) * dt
	var r: = radius
	if crowd and _crowd_n >= 3:
		r = maxf(radius, _crowd_r * 1.5)
	var pos: = _cs + Vector3(sin(_orbit_a), 0, cos(_orbit_a)) * r + Vector3.UP * height
	return _look_xf(pos, _cs + Vector3(0, 1.2, 0))


func _crane(dt: float) -> Transform3D:
	_crane_t += dt
	var u: = clampf(_crane_t / maxf(float(p["crane_seconds"]), 0.1), 0.0, 1.0)
	var e: = u * u * (3.0 - 2.0 * u)
	if float(p["crane_down"]) > 0.5:
		e = 1.0 - e
	var c: Vector3 = player.position
	_cs = _cs.lerp(c, 1.0 - exp(-5.0 * dt))
	var h: = lerpf(2.0, float(p["crane_height"]), e)
	var r: = lerpf(5.0, float(p["crane_radius"]), e)
	var a: = _crane_a + deg_to_rad(float(p["crane_spin"])) * _crane_t
	var pos: = _cs + Vector3(sin(a), 0, cos(a)) * r + Vector3.UP * h
	return _look_xf(pos, _cs + Vector3(0, 1.2, 0))




func _free(real_dt: float) -> Transform3D:
	var smooth: = float(p["free_smooth"])
	if smooth > 0.0:
		var k: = 1.0 - exp( - smooth * 2.0 * real_dt)
		_fyaw = lerp_angle(_fyaw, _fyaw_t, k)
		_fpitch = lerpf(_fpitch, _fpitch_t, k)
	else:
		_fyaw = _fyaw_t
		_fpitch = _fpitch_t
	var b: = Basis.from_euler(Vector3(_fpitch, _fyaw, 0.0))
	var d: = Vector3.ZERO
	if not ((get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit)):
		if Input.is_physical_key_pressed(KEY_W): d -= b.z
		if Input.is_physical_key_pressed(KEY_S): d += b.z
		if Input.is_physical_key_pressed(KEY_A): d -= b.x
		if Input.is_physical_key_pressed(KEY_D): d += b.x
		if Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E): d += Vector3.UP
		if Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_Q): d += Vector3.DOWN
	var speed: = float(p["free_speed"])
	if Input.is_physical_key_pressed(KEY_SHIFT): speed *= 4.0
	if Input.is_physical_key_pressed(KEY_ALT): speed *= 0.25
	var want: = d.normalized() * speed if d.length() > 0.01 else Vector3.ZERO
	if smooth > 0.0:
		_fvel = _fvel.lerp(want, 1.0 - exp( - smooth * real_dt))
	else:
		_fvel = want
	_fp += _fvel * real_dt
	var g: float = player.height_at(_fp.x, - _fp.z) + 0.4
	if _fp.y < g:
		_fp.y = g
	return Transform3D(b, _fp)




func _path(real_dt: float, follow_xf: Transform3D) -> Transform3D:
	var n: = keys.size()
	if n < 2:
		return follow_xf
	var loop: = float(p["path_loop"]) > 0.5
	if path_playing:
		_path_t += real_dt
		if _path_t >= float(p["path_seconds"]):
			if loop:
				_path_t = fmod(_path_t, float(p["path_seconds"]))
			else:
				_path_t = float(p["path_seconds"])
				path_playing = false
				changed.emit()
	var prog: = clampf(_path_t / maxf(float(p["path_seconds"]), 0.1), 0.0, 1.0)
	if not loop and float(p["path_ease"]) > 0.5:
		prog = prog * prog * (3.0 - 2.0 * prog)
	var segs: = n if loop else n - 1
	var u: = prog * segs
	var i: = mini(int(floor(u)), segs - 1)
	var w: = u - i
	var ia: = _key_index(i - 1, n, loop)
	var ib: = _key_index(i, n, loop)
	var ic: = _key_index(i + 1, n, loop)
	var id: = _key_index(i + 2, n, loop)
	var ka: Dictionary = keys[ia]
	var kb: Dictionary = keys[ib]
	var kc: Dictionary = keys[ic]
	var kd: Dictionary = keys[id]
	var pos: Vector3 = (kb["p"] as Vector3).cubic_interpolate(kc["p"], ka["p"], kd["p"], w)
	var q: Quaternion = (kb["q"] as Quaternion).spherical_cubic_interpolate(kc["q"], ka["q"], kd["q"], w).normalized()
	_path_fov = cubic_interpolate(float(kb["fov"]), float(kc["fov"]), float(ka["fov"]), float(kd["fov"]), w)
	return Transform3D(Basis(q), pos)


func _key_index(i: int, n: int, loop: bool) -> int:
	return posmod(i, n) if loop else clampi(i, 0, n - 1)




func _start_shot(kind: String) -> void :
	_shot = kind
	_auto_t = float(p["auto_cut"]) * randf_range(0.75, 1.3)
	_auto_dir = 1.0 if randf() < 0.5 else -1.0
	_kind = ""


func _process_auto(real_dt: float) -> void :
	if mode != Mode.AUTO:
		return
	if _hero_t > 0.0:
		_hero_t -= real_dt
		if _hero_t <= 0.0:
			_auto_t = 0.0
	_auto_t -= real_dt
	if _auto_t <= 0.0:
		var shots: = ["drone", "orbit", "crane", "hero", "wide"]
		shots.erase(_shot)
		_start_shot(shots[randi() % shots.size()])
		if _shot == "crane":
			_crane_t = 0.0




func _update_dof(out: Transform3D) -> void :
	var focus_at: Vector3 = _cs if (_kind == "orbit" or _kind == "wide") else player.position
	var focus: = maxf(out.origin.distance_to(focus_at), 1.0)
	_attrs.dof_blur_amount = float(p["fx_dof"])
	_attrs.dof_blur_far_enabled = true
	_attrs.dof_blur_far_distance = focus + 3.0
	_attrs.dof_blur_far_transition = maxf(focus * 1.5, 12.0)
	_attrs.dof_blur_near_enabled = focus > 3.0
	_attrs.dof_blur_near_distance = maxf(focus - 2.0, 0.2)
	_attrs.dof_blur_near_transition = maxf(focus * 0.4, 2.0)




func _build_overlay() -> void :
	var layer: = CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	layer.add_child(_overlay)


func _update_overlay(real_dt: float) -> void :
	_process_auto(real_dt)
	var size: = get_viewport().get_visible_rect().size
	var ratio: float = LETTERBOX[letterbox]
	var want: = 0.0
	if ratio > 0.0 and size.x / size.y < ratio:
		want = (size.y - size.x / ratio) * 0.5 / size.y
	_bars = lerpf(_bars, want, 1.0 - exp(-8.0 * real_dt))
	if _toast_t > 0.0:
		_toast_t -= real_dt
	_overlay.queue_redraw()


func _draw_overlay() -> void :
	var size: = _overlay.size
	if _bars > 0.0005:
		var bh: = _bars * size.y
		_overlay.draw_rect(Rect2(0, 0, size.x, bh), Color.BLACK)
		_overlay.draw_rect(Rect2(0, size.y - bh, size.x, bh), Color.BLACK)
	if shorts_guide:
		var w: = size.y * 9.0 / 16.0
		var x0: = (size.x - w) * 0.5
		var dim: = Color(0, 0, 0, float(p["fx_shorts_dim"]))
		_overlay.draw_rect(Rect2(0, 0, x0, size.y), dim)
		_overlay.draw_rect(Rect2(x0 + w, 0, size.x - x0 - w, size.y), dim)
		var line: = Color(1, 1, 1, 0.55)
		_overlay.draw_rect(Rect2(x0, 0, w, size.y), line, false, 2.0)

		_overlay.draw_line(Vector2(x0, size.y * 0.1), Vector2(x0 + w, size.y * 0.1), Color(1, 0.8, 0.2, 0.5), 1.0)
		_overlay.draw_line(Vector2(x0, size.y * 0.76), Vector2(x0 + w, size.y * 0.76), Color(1, 0.8, 0.2, 0.5), 1.0)
	if _toast_t > 0.0 and not ui_hidden:
		var font: = ThemeDB.fallback_font
		var a: = clampf(_toast_t / 0.6, 0.0, 1.0)
		_overlay.draw_string(font, Vector2(size.x * 0.5 - 150, size.y - 120), "Camera: " + _toast, 
			HORIZONTAL_ALIGNMENT_LEFT, 300.0, 22, Color(1, 1, 1, a))

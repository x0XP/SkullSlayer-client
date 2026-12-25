extends Node3D






const MAX_ARROWS: = 900
const SPEED: = 34.0
const LIFE: = 0.8
const RADIUS: = 0.4
const FAN_EVERY: = 0.085
const FAN_COUNT: = 7
const FAN_ARC: = 46.0
const FAN_DMG: = 14
const FAN_PIERCE: = 3
const RING_DMG: = 20
const RING_PIERCE: = 7
const RING_COOLDOWN: = 2.5
const SPIN_SECS: = 1.4
const SPIN_TURNS: = 4.5
const SPIN_ARMS: = 4
const SPIN_RATE: = 70.0

const ARROW_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, shadows_disabled;\r\nuniform vec3 tint : source_color = vec3(1.0, 0.86, 0.45);\r\nvarying float along;\r\n\r\nvoid vertex() {\r\n\talong = VERTEX.z;                              // -0.5 (tail) .. 0.5 (head) before the mesh scale\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat head = smoothstep(-0.7, 0.7, along);\r\n\tALBEDO = tint * mix(0.9, 4.0, head);            // a bright head (blooms), a dimmer shaft\r\n}\r\n"















var player: Node3D
var crowd: Node
var sfx: Node
var enabled: = true
var ring_ready_in: = 0.0

var _mm: MultiMesh
var _mmi: MultiMeshInstance3D
var _n: = 0
var _px: = PackedFloat32Array()
var _pz: = PackedFloat32Array()
var _py: = PackedFloat32Array()
var _dx: = PackedFloat32Array()
var _dz: = PackedFloat32Array()
var _life: = PackedFloat32Array()
var _dmg: = PackedInt32Array()
var _pierce: = PackedInt32Array()
var _stamp: = PackedInt32Array()
var _buf: = PackedFloat32Array()
var _next_stamp: = 1
var _fan_t: = 0.0
var _anim_t: = 0.0
var _snd_t: = 0.0
var _spin_left: = 0.0
var _spin_angle: = 0.0
var _spin_acc: = 0.0
var _spin_snd: = 0.0
var _was_synth: = false
var _hold_test: = 0.0


func setup(p: Node3D, c: Node, s: Node) -> void :
	player = p
	crowd = c
	sfx = s
	_px.resize(MAX_ARROWS)
	_pz.resize(MAX_ARROWS)
	_py.resize(MAX_ARROWS)
	_dx.resize(MAX_ARROWS)
	_dz.resize(MAX_ARROWS)
	_life.resize(MAX_ARROWS)
	_dmg.resize(MAX_ARROWS)
	_pierce.resize(MAX_ARROWS)
	_stamp.resize(MAX_ARROWS)
	_buf.resize(MAX_ARROWS * 12)
	var box: = BoxMesh.new()
	box.size = Vector3(0.07, 0.07, 1.5)
	var m: = ShaderMaterial.new()
	var sh: = Shader.new()
	sh.code = ARROW_SHADER
	m.shader = sh
	box.material = m
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = box
	_mm.instance_count = MAX_ARROWS
	_mm.visible_instance_count = 0
	_mmi = MultiMeshInstance3D.new()
	_mmi.multimesh = _mm
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mmi.custom_aabb = AABB(Vector3(-4000, -200, -8000), Vector3(8000, 400, 16000))
	add_child(_mmi)
	process_priority = 85



func active() -> bool:
	return enabled and player != null and crowd != null and bool(crowd.get("running")) and int(player.get("combat_mode")) == 1\
	and not bool(player.get("dead"))


func _unhandled_input(event: InputEvent) -> void :
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R and active():
		if not ((get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit)):
			ring()



func ring() -> void :
	if not active() or ring_ready_in > 0.0 or _spin_left > 0.0:
		return
	_spin_left = SPIN_SECS
	_spin_angle = float(player.get("facing"))
	_spin_acc = 0.0
	_spin_snd = 0.0
	_was_synth = bool(player.get("use_synthetic"))
	player.set("use_synthetic", true)
	player.set("synthetic_input", Vector2.ZERO)
	if player.has_method("shake"):
		player.shake(0.05, SPIN_SECS)


func _spin_step(delta: float) -> void :
	_spin_left -= delta
	_spin_angle = fmod(_spin_angle + TAU * SPIN_TURNS * delta, TAU)
	_spin_acc += SPIN_RATE * delta
	var n: = int(_spin_acc)
	_spin_acc -= n
	for k in n:

		var back: = TAU * SPIN_TURNS * delta * (float(k) / float(maxi(n, 1)))
		for arm in SPIN_ARMS:
			var a: = _spin_angle - back + TAU * float(arm) / SPIN_ARMS + randf_range(-0.05, 0.05)
			_add(sin(a), cos(a), RING_DMG, RING_PIERCE)
	player.set("facing", _spin_angle)
	player.set("face_hold", 0.2)
	var ch = player.get("character")
	if ch != null:
		ch.rotation.y = _spin_angle
		_anim_t -= delta
		if _anim_t <= 0.0:
			_anim_t = 0.25
			var anim: = String(player.get("attack_anim"))
			if ch.has_anim(anim):
				var length: float = ch.anim_length(anim)
				ch.current_is_emote = false
				ch.play_once(anim, maxf(length / 0.25, 0.5) if length > 0.0 else 1.0)
	_spin_snd -= delta
	if _spin_snd <= 0.0 and sfx != null:
		_spin_snd = 0.09
		sfx.player_swing(861, 0, false)
	if _spin_left <= 0.0:
		_spin_left = 0.0
		ring_ready_in = RING_COOLDOWN
		if not _was_synth:
			player.set("use_synthetic", false)


func _add(dx: float, dz: float, dmg: int, pierce: int) -> void :
	if _n >= MAX_ARROWS:
		return
	var i: = _n
	_n += 1
	var pp: Vector3 = player.position
	_px[i] = pp.x + dx * 0.6
	_pz[i] = pp.z + dz * 0.6
	_py[i] = pp.y + 1.05
	_dx[i] = dx
	_dz[i] = dz
	_life[i] = LIFE
	_dmg[i] = dmg
	_pierce[i] = pierce
	_stamp[i] = _next_stamp
	_next_stamp += 1
	if _next_stamp > 2000000000:
		_next_stamp = 1


func _process(delta: float) -> void :
	if player == null:
		return
	ring_ready_in = maxf(ring_ready_in - delta, 0.0)
	var on: = active()
	player.set("rapid_fire", on)
	if _spin_left > 0.0:
		if on:
			_spin_step(delta)
		else:
			_spin_left = 0.0
			if not _was_synth:
				player.set("use_synthetic", false)
	_hold_test = maxf(_hold_test - delta, 0.0)
	var held: = _hold_test > 0.0 or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if on and held and _spin_left <= 0.0:
		_fan_t -= delta
		_anim_t -= delta
		_snd_t -= delta
		var yaw: float = player.get("cam_yaw")
		var east: = - sin(yaw)
		var north: = cos(yaw)
		while _fan_t <= 0.0:
			_fan_t += FAN_EVERY
			var base: = atan2(east, - north)
			var jitter: = randf_range(-0.03, 0.03)
			for k in FAN_COUNT:
				var a: = base + jitter + deg_to_rad(FAN_ARC) * (float(k) / float(FAN_COUNT - 1) - 0.5)
				_add(sin(a), cos(a), FAN_DMG, FAN_PIERCE)

		player.set("facing", atan2(east, - north))
		player.set("face_hold", 0.25)
		var ch = player.get("character")
		if ch != null:
			ch.rotation.y = atan2(east, - north)
			if _anim_t <= 0.0:
				_anim_t = 0.3
				var anim: = String(player.get("attack_anim"))
				if ch.has_anim(anim):
					var length: float = ch.anim_length(anim)
					ch.current_is_emote = false
					ch.play_once(anim, maxf(length / 0.3, 0.5) if length > 0.0 else 1.0)
		if _snd_t <= 0.0 and sfx != null:
			_snd_t = 0.17
			sfx.player_swing(861, 0, false)
	else:
		_fan_t = 0.0
	_step(delta)


func _step(delta: float) -> void :
	var i: = 0
	var step: = SPEED * delta
	while i < _n:
		var x: = _px[i]
		var z: = _pz[i]
		var nx: = x + _dx[i] * step
		var nz: = z + _dz[i] * step
		var dead: = false
		_life[i] -= delta
		if _life[i] <= 0.0 or player._line_blocked(Vector2(x, - z), Vector2(nx, - nz)):
			dead = true
		elif crowd.shot_hit(nx, nz, RADIUS, _dmg[i], Vector2(_dx[i], _dz[i]), _stamp[i]):
			_pierce[i] -= 1
			dead = _pierce[i] <= 0
		if dead:
			_n -= 1
			if i < _n:
				_px[i] = _px[_n]
				_pz[i] = _pz[_n]
				_py[i] = _py[_n]
				_dx[i] = _dx[_n]
				_dz[i] = _dz[_n]
				_life[i] = _life[_n]
				_dmg[i] = _dmg[_n]
				_pierce[i] = _pierce[_n]
				_stamp[i] = _stamp[_n]
			continue
		_px[i] = nx
		_pz[i] = nz
		var o: = i * 12
		_buf[o] = _dz[i]
		_buf[o + 1] = 0.0
		_buf[o + 2] = _dx[i]
		_buf[o + 3] = nx
		_buf[o + 4] = 0.0
		_buf[o + 5] = 1.0
		_buf[o + 6] = 0.0
		_buf[o + 7] = _py[i]
		_buf[o + 8] = - _dx[i]
		_buf[o + 9] = 0.0
		_buf[o + 10] = _dz[i]
		_buf[o + 11] = nz
		i += 1
	if _n > 0 or _mm.visible_instance_count > 0:
		_mm.buffer = _buf
		_mm.visible_instance_count = _n

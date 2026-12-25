extends Node














const Binds: = preload("res://binds.gd")
const ALTITUDE: = 300.0
const ANCHOR: = Vector2(3213.0, 3428.0)
const G: = 9.8
const VT_SPREAD: = 53.0
const VT_DIVE: = 80.0
const VT_FLARE: = 42.0
const PITCH_RATE: = 2.2
const BANK_RATE: = 4.0
const GLIDE: = 32.0
const BACK: = 10.0
const SIDE: = 24.0
const H_ACCEL: = 16.0
const SLOW_FROM: = 45.0
const LAND_SPEED: = 16.0
const TURN: = 3.5
const CAM_DISTANCE: = 8.0
const INTRO: = "u_fall_MT_FallingArtIntro"



const GLIDE_MIN_ALT: = 10.0
const GLIDE_UNFOLD: = 0.5
const GLIDE_V_TRIM: = 14.78
const GLIDE_C_DIVE: = 0.375
const GLIDE_C_UP: = 2.43
const GLIDE_K_DRAG: = 0.002269
const GLIDE_K_INDUCED: = 2.387
const GLIDE_N_MAX: = 2.5
const GLIDE_STALL: = 6.0
const GLIDE_STALL_LOW: = 3.5
const GLIDE_STALL_LIFT: = 0.2
const GLIDE_ROLL_MAX: = 0.8
const GLIDE_ROLL_RATE: = 1.6
const GLIDE_LOOK_BANK: = 0.5
const GLIDE_LOOK_MAX: = 0.3
const GLIDE_GAMMA_MAX: = 1.5
const GLIDE_K_BRAKE: = 0.025
const GLIDE_BRAKE_LIFT: = 2.5
const GLIDE_BRAKE_FADE: = 1.0
const GLIDE_BRAKE_SPAN: = 5.0
const GLIDE_RANGE: = 650.0
const NORTH: = 3967.0
const GLIDE_TIRE: = 60.0
const GLIDE_K_SPENT: = 0.2

const GLIDER_LOC: = 187
const GLIDER_HANG: = 1.8


const GLIDER_PITCH_DRAWN: = 0.6

const GLIDER_FLUTTER: = 0.07
const PROMPT_ALT: = GLIDE_MIN_ALT + 2.0
const SLIP_LIFE: = 0.6
const SLIP_WIDTH: = 0.04
const SLIP_ALPHA: = 0.55
const GLIDER_SCALE: = 1.0
const GLIDER_TURN: = PI
const GLIDER_FOLD: = 0.3
const HANG_CLIP: = "a745"
const GLIDE_CAM_DISTANCE: = 7.0
const GLIDE_FOV: = 6.0
const GLIDE_WIND_DB: = -8.0

var player: Node3D
var net: Node
var hub: Node3D
var hub_map: Node3D
var sky_world: Node3D
var gfx: RefCounted

var active: = false
var warm: Callable
var _warm_in: = 0.0 if OS.has_feature("web") else 4.0

var x: = 0.0
var y: = 0.0
var alt: = 0.0
var vz: = 0.0
var vx: = 0.0
var vy: = 0.0
var pitch: = 0.0
var bank: = 0.0
var yaw: = 0.0
var t: = 0.0
var _srv: = []
var _seen_ms: = 0
const LOST_MS: = 1500
var _send: = 0.0
var _sent: = ""
var _shift: = Vector3.ZERO
var _shifted: = false
var _overworld: = false
var _cam: = {}
var _behind: = false
var _zoom: = 1.0
var _zoom_set: = -1.0
var _wisps: CPUParticles3D
var _lines: CPUParticles3D
var _wind: AudioStreamPlayer
var _wind_pb: AudioStreamGeneratorPlayback
var _lp: = 0.0
var _lp2: = 0.0
var _fov: = -1.0
var make_glider: Callable
var gliding: = false
var open: = 0.0
var gv: = 0.0
var gamma: = 0.0
var heading: = 0.0
var roll: = 0.0
var open_t: = 0.0
var travel: = 0.0
var stopped: = false
var _glide_armed: = false
var _glide_want: = false
var _wing: = 0
var _glider: Node3D
var _shown: = 0.0
var _slip: Slipstream
var _prompt_layer: CanvasLayer
var _prompt: Label


func _ready() -> void :
	net.skydive.connect(_on_skydive)
	net.ow.connect(_on_ow)
	net.world.connect(_on_world)
	net.disconnected.connect( func() -> void :
		if active:
			_stop())
	net.eq.connect( func(msg: Dictionary) -> void : _wing = int(msg.get("wing", 0)))


func _on_skydive(msg: Dictionary) -> void :
	if int(msg.get("on", 0)) == 1:
		_start(msg)
	elif active:
		_stop()

		var perch: = float(msg.get("perch", 0.0))


		if msg.has("x") and msg.has("y"):
			player.pos = Vector2(float(msg["x"]), - float(msg["y"]))
		player.level = int(msg.get("lv", player.level))
		player.jump_h = perch
		player.perch = perch
		player.airborne = false
		player._feet_ground = NAN


func _start(msg: Dictionary) -> void :
	active = true
	x = float(msg.get("x", 0.0))
	y = float(msg.get("y", 0.0))
	alt = float(msg.get("alt", ALTITUDE))
	yaw = PI - player.facing
	vx = sin(yaw) * 4.0
	vy = cos(yaw) * 4.0
	vz = -3.0
	pitch = 0.0
	bank = 0.0
	t = 0.0
	travel = 0.0
	stopped = false
	gliding = false
	open = 0.0
	roll = 0.0
	_shown = 0.0
	_glide_armed = false
	_glide_want = false
	_srv = []
	_sent = ""
	_seen_ms = Time.get_ticks_msec()
	var centre: Vector2 = hub.bounds.get_center() if hub != null and hub.bounds.size.x > 0.0 else Vector2(1253.0, 711.5)
	var d: = ANCHOR - centre
	_shift = Vector3(d.x, ALTITUDE, - d.y)
	_shifted = true
	if hub_map != null:
		hub_map.position = _shift
		hub_map.sky_shift = d
	sky_world.set_shift(_shift)
	player.pos = Vector2(x, - y)
	player.position = Vector3(x, alt, - y)
	_cam = {"distance": player.cam_distance, "pitch": player.cam_pitch, "collide": player.cam_collide}
	player.cam_collide = false
	player.cam_yaw = - yaw
	_behind = true
	_zoom = 1.0
	_zoom_set = -1.0
	player.jump_h = 0.0
	player.airborne = false
	player.hop_h = 0.0
	player.sky = self
	net.falling = true
	if player.click_walk != null:
		player.click_walk.cancel()
	player.attack_held = false
	sky_world.falling = true
	if player.character != null and player.character.has_anim(INTRO):
		player.character.play(INTRO, 1.0)
	_fx_on()





func _update_prompt() -> void :
	var want: bool = active and not gliding and not stopped and _wing > 0 and alt > PROMPT_ALT
	if not want:
		if _prompt_layer != null:
			_prompt_layer.visible = false
		return
	if _prompt_layer == null:
		_prompt_layer = CanvasLayer.new()
		_prompt_layer.layer = 105
		_prompt = Label.new()
		_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt.add_theme_color_override("font_color", Color.WHITE)
		_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_prompt_layer.add_child(_prompt)
		add_child(_prompt_layer)
	var vp: = get_viewport().get_visible_rect().size
	var k: float = preload("res://ui_scale.gd").screen()
	_prompt.text = "Hold %s to glide" % Binds.key_name("jump")
	preload("res://ui_style.gd").apply(_prompt, "body", k)
	_prompt.position = Vector2(0.0, roundf(vp.y * 0.74))
	_prompt.size = Vector2(vp.x, preload("res://ui_style.gd").size_of("body", k) * 1.5)
	_prompt_layer.visible = true


func _stop() -> void :
	active = false
	player.sky = null
	net.falling = false
	sky_world.falling = false
	if not _cam.is_empty():
		player.cam_distance = _cam["distance"]
		player.cam_pitch = _cam["pitch"]
		player.cam_collide = _cam["collide"]
	gfx.set_fog_lift(0.0)
	_fx_off()
	gliding = false
	_shown = 0.0
	if _glider != null:
		_glider.visible = false
	if _slip != null:
		_slip.step([], 0.0, SLIP_LIFE + 1.0)
	_update_prompt()
	if player.character != null:
		player.character.transform = Transform3D(Basis(Vector3.UP, float(player.facing)), Vector3.ZERO)
	player.shake(0.35, 0.4)
	_sky(true)




func _process(_delta: float) -> void :
	if active:
		return


	if _warm_in >= 0.0 and warm.is_valid() and hub != null and hub.contains(player.pos.x, - player.pos.y) and not OS.has_feature("android"):
		_warm_in -= _delta
		if _warm_in < 0.0:
			var k: = Vector2i(floori(ANCHOR.x / 64.0), floori(ANCHOR.y / 64.0))


			if not OS.has_feature("web"):
				warm.call([k, k + Vector2i(0, -1), k + Vector2i(1, 0)])
			preload("res://world_fx.gd").warm_shaders()
			if hub_map != null and hub_map.has_method("warm_fogless"):
				hub_map.warm_fogless()
	var want: bool = _overworld and not (hub != null and hub.contains(player.pos.x, - player.pos.y))
	if want != _shifted:
		_sky(want)


func _sky(on: bool) -> void :
	_shifted = on
	var centre: Vector2 = hub.bounds.get_center() if hub != null and hub.bounds.size.x > 0.0 else Vector2(1253.0, 711.5)
	var d: = ANCHOR - centre if on else Vector2.ZERO
	_shift = Vector3(d.x, ALTITUDE, - d.y) if on else Vector3.ZERO
	if hub_map != null:
		hub_map.position = _shift
		hub_map.sky_shift = d
		hub_map.sky_quiet = on and not active
	sky_world.set_shift(_shift)
	player.cam_pitch_min = -0.55 if on and not active else -0.15
	player.cam_pitch = maxf(float(player.cam_pitch), float(player.cam_pitch_min))
	gfx.set_far_extra(500.0 if on and not active else 0.0)


func _on_ow(msg: Dictionary) -> void :
	_overworld = int(msg.get("on", 0)) == 1



func _on_world(msg: Dictionary) -> void :
	if not active:
		return
	var me: Array = msg.get("me", [])
	if me.size() < 2:
		return
	for e in msg.get("sd", []):
		if absf(float(e[1]) - float(me[0])) < 0.02 and absf(float(e[2]) - float(me[1])) < 0.02:
			_srv = e
			_seen_ms = Time.get_ticks_msec()
			return
	if Time.get_ticks_msec() - _seen_ms > LOST_MS:
		_stop()



func drive(p: Node3D, delta: float) -> void :
	delta = minf(delta, 0.1)
	t += delta
	var keys: Vector2 = p._input_vector()
	var fwd: = clampf(roundf(keys.y), -1.0, 1.0)
	var side: = clampf(roundf(keys.x), -1.0, 1.0)

	if not (p.get_viewport().gui_get_focus_owner() is LineEdit):
		var space: bool = not p.free_camera and Binds.down("jump")
		if not space:
			_glide_armed = true
		_glide_want = space and _glide_armed
	var look: = - float(p.cam_yaw)
	if _behind and not gliding:

		yaw = lerp_angle(yaw, look, 1.0 - exp( - TURN * delta))
	_step(fwd, side, look, delta)

	if _srv.size() >= 8:
		var k: = 1.0 - exp(-3.0 * delta)
		x += (float(_srv[1]) - x) * k
		y += (float(_srv[2]) - y) * k
		alt += (float(_srv[3]) - alt) * k
		if gliding and _srv.size() >= 13 and float(_srv[9]) > 0.0:
			heading = lerp_angle(heading, float(_srv[6]), k)
			roll += (float(_srv[10]) - roll) * k
			gamma += (float(_srv[11]) - gamma) * k
			gv += (float(_srv[12]) - gv) * k
			yaw = heading
	_send += delta
	var line: = "sky %d %d %.3f %d" % [int(fwd), int(side), look if gliding else yaw, 1 if _glide_want else 0]
	if _send >= 0.05 and (line != _sent or _send >= 0.25):
		_send = 0.0
		_sent = line
		net.send_line(line)

	var lift: = clampf(alt - 8.0, 0.0, ALTITUDE)
	if absf(lift - float(gfx.fog_lift)) > 1.0 or (lift == 0.0 and gfx.fog_lift != 0.0):
		gfx.set_fog_lift(lift)

	sky_world.falling = alt > 45.0

	p.pos = Vector2(x, - y)
	p.facing = PI - yaw

	var roof: float = float(_srv[13]) if _srv.size() >= 14 else 0.0
	p.position = Vector3(x, p.height_at(x, y) + maxf(alt, roof), - y)

	_shown = clampf(_shown + delta / (GLIDE_UNFOLD if gliding else - GLIDER_FOLD), 0.0, 1.0)
	var wings: = wings_of(p.character)
	if _shown > 0.0 and wings == null and _glider == null and make_glider.is_valid():
		_glider = make_glider.call()
		p.add_child(_glider)
	if _glider != null:
		_glider.visible = _shown > 0.0 and wings == null
	if _slip == null and _shown > 0.0:
		_slip = Slipstream.new()
		p.add_child(_slip)
	if p.character != null:
		if _shown > 0.0:
			var flutter: = sin(t * 23.0) * GLIDER_FLUTTER * spent() if gliding else 0.0
			if wings != null:
				soar(p.character, wings, p.facing, gamma if gliding else 0.0, roll + flutter if gliding else 0.0, 1.0 if gliding else 0.0, Vector3.ZERO)
			else:
				hang(p.character, _glider, p.facing, gamma if gliding else 0.0, roll + flutter if gliding else 0.0, _shown, Vector3.ZERO)
			if wings != null:
				if p.character.has_anim(SOAR_CLIP):
					p.character.play(SOAR_CLIP, 1.0)
			elif p.character.has_anim(HANG_CLIP):
				p.character.play(HANG_CLIP, 1.0)
			else:
				_pose(p.character)
		else:
			p.character.transform = Transform3D(Basis(Vector3.UP, float(p.facing)), Vector3.ZERO)
			_pose(p.character)
	_update_prompt()
	if _slip != null:
		_slip.step(tips_of(wings if wings != null else _glider) if _shown > 0.0 else [], slip_strength(_shown, gv, roll) if gliding else 0.0, delta)

	var base: = GLIDE_CAM_DISTANCE if gliding else CAM_DISTANCE + 1.5 * maxf(pitch, 0.0)
	if _zoom_set > 0.0 and absf(float(p.cam_distance) - _zoom_set) > 0.001:
		_zoom = clampf(_zoom * float(p.cam_distance) / _zoom_set, p.CAM_ZOOM_MIN / base, 3.0)
	var want: = clampf(base * _zoom, p.CAM_ZOOM_MIN, p.CAM_ZOOM_MAX * 1.5)
	p.cam_distance = lerpf(float(p.cam_distance), want, 1.0 - exp(-6.0 * delta))
	_zoom_set = float(p.cam_distance)
	p._update_camera()
	_fx(p, delta)




func _step(fwd: float, side: float, look: float, dt: float) -> void :
	if not gliding and _glide_want and not stopped and _wing > 0 and alt > GLIDE_MIN_ALT:
		_open_glider()
	elif gliding and not _glide_want:
		gliding = false
	var used: = spent()
	if gliding:
		_glide_step(fwd, side, look, dt, used)
		yaw = heading
	else:
		_fall_step(fwd, side, dt, used)
	if stopped:
		vx = 0.0
		vy = 0.0
	travel += Vector2(vx, vy).length() * dt
	x += vx * dt
	y += vy * dt
	if y > NORTH:
		y = NORTH
		vx = 0.0
		vy = 0.0
		gliding = false
		stopped = true
	alt = maxf(alt - vz * dt, 0.0)



func _open_glider() -> void :
	var h: = Vector2(vx, vy).length()
	gv = maxf(Vector2(h, vz).length(), 1.0)
	gamma = clampf(atan2( - vz, h), - GLIDE_GAMMA_MAX, GLIDE_GAMMA_MAX)
	heading = atan2(vx, vy) if h > 3.0 else yaw
	roll = 0.0
	open = 0.0
	open_t = 0.0
	gliding = true



func _glide_step(fwd: float, side: float, look: float, dt: float, used: float) -> void :
	open = minf(1.0, open + dt / GLIDE_UNFOLD)
	open_t += dt
	pitch += clampf(fwd - pitch, - PITCH_RATE * dt, PITCH_RATE * dt)
	bank += clampf(side - bank, - BANK_RATE * dt, BANK_RATE * dt)
	var lean: = clampf(wrapf(look - heading, - PI, PI) * GLIDE_LOOK_BANK, - GLIDE_LOOK_MAX, GLIDE_LOOK_MAX)
	var want_roll: = clampf(side * GLIDE_ROLL_MAX + lean, - GLIDE_ROLL_MAX, GLIDE_ROLL_MAX)
	roll += clampf(want_roll - roll, - GLIDE_ROLL_RATE * dt, GLIDE_ROLL_RATE * dt)
	var c: = 1.0 + (GLIDE_C_DIVE - 1.0) * pitch if pitch >= 0.0 else 1.0 + (GLIDE_C_UP - 1.0) * - pitch
	var stall: = clampf((gv - GLIDE_STALL_LOW) / (GLIDE_STALL - GLIDE_STALL_LOW), GLIDE_STALL_LIFT, 1.0)
	var r: = gv / GLIDE_V_TRIM
	var lift: = minf(G * c * r * r * stall * open, G * GLIDE_N_MAX) * (1.0 - used)
	var n: = lift / G
	var window: = open if open_t < GLIDE_UNFOLD else maxf(0.0, 1.0 - (open_t - GLIDE_UNFOLD) / GLIDE_BRAKE_FADE)
	var brake: = window * clampf((gv - GLIDE_V_TRIM) / GLIDE_BRAKE_SPAN, 0.0, 1.0)
	var drag: = GLIDE_K_DRAG * gv * gv + GLIDE_K_INDUCED * n * n + GLIDE_K_BRAKE * gv * gv * brake + GLIDE_K_SPENT * gv * gv * used
	gv = maxf(1.0, gv + ( - G * sin(gamma) - drag) * dt)
	var up: = lift + G * GLIDE_BRAKE_LIFT * brake
	gamma = clampf(gamma + (up * cos(roll) - G * cos(gamma)) / gv * dt, - GLIDE_GAMMA_MAX, GLIDE_GAMMA_MAX)
	heading = wrapf(heading + lift * sin(roll) / (gv * maxf(cos(gamma), 0.2)) * dt, - PI, PI)
	if alt < SLOW_FROM:
		var cap: = LAND_SPEED + (VT_DIVE - LAND_SPEED) * maxf(alt, 0.0) / SLOW_FROM
		if - gv * sin(gamma) > cap:
			gamma = - asin(clampf(cap / gv, 0.0, 1.0))
	var across: = gv * cos(gamma)
	vx = across * sin(heading)
	vy = across * cos(heading)
	vz = - gv * sin(gamma)





func spent() -> float:
	return 1.0 if stopped else clampf((travel - (GLIDE_RANGE - GLIDE_TIRE)) / GLIDE_TIRE, 0.0, 1.0)


func _fall_step(fwd: float, side: float, dt: float, used: float) -> void :
	pitch += clampf(fwd - pitch, - PITCH_RATE * dt, PITCH_RATE * dt)
	bank += clampf(side - bank, - BANK_RATE * dt, BANK_RATE * dt)
	var vt: = VT_SPREAD + (VT_DIVE - VT_SPREAD) * pitch if pitch >= 0.0 else VT_SPREAD + (VT_SPREAD - VT_FLARE) * pitch
	if alt < SLOW_FROM:
		vt = LAND_SPEED + (vt - LAND_SPEED) * maxf(alt, 0.0) / SLOW_FROM
	vz += G * (1.0 - (vz / vt) * absf(vz / vt)) * dt
	if vz > vt:
		vz = maxf(vt, vz - (vz - vt) * 3.0 * dt - G * dt)
	var ahead: = (GLIDE * pitch if pitch >= 0.0 else BACK * pitch) * (1.0 - used)
	var across: = SIDE * bank * (1.0 - used)
	var sx: = sin(yaw)
	var sy: = cos(yaw)
	var wx: = sx * ahead + sy * across
	var wy: = sy * ahead - sx * across
	var a: = H_ACCEL * dt
	vx += clampf(wx - vx, - a, a)
	vy += clampf(wy - vy, - a, a)



func _pose(c: Node) -> void :
	if t < 0.9 and c.has_anim(INTRO):
		return
	var clip: = pose_clip(pitch, bank)
	if c.has_anim(clip):
		c.play(clip, 1.0)



static func pose_clip(pitch_now: float, bank_now: float) -> String:
	if pitch_now > 0.65:
		return "u_fall_Skydiving_Accelerate"
	if pitch_now > 0.15:
		return "u_fall_Skydiving_ForwardFast" if pitch_now > 0.4 else "u_fall_Skydiving_Forward"
	if pitch_now < -0.25:
		return "u_fall_Skydiving_BackwardFast" if pitch_now < -0.6 else "u_fall_Skydiving_Backward"
	if bank_now > 0.3:
		return "u_fall_Skydiving_RightFast" if bank_now > 0.75 else "u_fall_Skydiving_Right"
	if bank_now < -0.3:
		return "u_fall_Skydiving_LeftFast" if bank_now < -0.75 else "u_fall_Skydiving_Left"
	return "u_fall_MT_FallingArtLoop"





static func hang(c: Node3D, g: Node3D, facing_now: float, fpa: float, bank_rad: float, spread: float, base: Vector3) -> void :
	var b: = Basis.from_euler(Vector3( - clampf(fpa, - GLIDER_PITCH_DRAWN, GLIDER_PITCH_DRAWN), facing_now, bank_rad))
	var pivot: = Vector3(0.0, GLIDER_HANG, 0.0)
	c.transform = Transform3D(b, base + pivot - b * pivot)
	if g != null:
		var s: = GLIDER_SCALE
		var shape: = Basis(Vector3.UP, GLIDER_TURN).scaled(Vector3(s * maxf(spread, 0.05), s, s * (0.4 + 0.6 * spread)))
		g.transform = Transform3D(b * shape, base + pivot)


const SOAR_CLIP: = "u_fall_MT_FallingArtLoop"
const SOAR_PIVOT: = 0.9



static func wings_of(c: Node) -> Node3D:
	return c.get_node_or_null("Wings") as Node3D if c != null else null



static func soar(c: Node3D, w: Node3D, facing_now: float, fpa: float, bank_rad: float, amount: float, base: Vector3) -> void :
	var b: = Basis.from_euler(Vector3( - clampf(fpa, - GLIDER_PITCH_DRAWN, GLIDER_PITCH_DRAWN), facing_now, bank_rad))
	var pivot: = Vector3(0.0, SOAR_PIVOT, 0.0)
	c.transform = Transform3D(b, base + pivot - b * pivot)
	if amount > 0.0:
		w.fly(fpa)





static func glider_node(pack: Object, dress: Callable) -> Node3D:
	var g: = Node3D.new()
	g.name = "Glider"
	if pack == null:
		return g
	var m: Node3D = pack.spawn_loc(GLIDER_LOC, 10, 0, int(ANCHOR.x), int(ANCHOR.y), 0)
	if m == null:
		return g
	if dress.is_valid():
		dress.call(m)
	var box: = AABB()
	var first: = true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
		box = bb if first else box.merge(bb)
		first = false
		(mi as MeshInstance3D).material_override = two_sided((mi as MeshInstance3D).material_override)
	var centre: = box.get_center()
	m.position = - Vector3(centre.x, box.position.y, centre.z)

	var tz: = 54.0 / 128.0 - centre.z
	g.set_meta("tips", [Vector3(box.position.x - centre.x, 0.06, tz), Vector3(box.end.x - centre.x, 0.06, tz)])
	g.add_child(m)
	return g


static var _two_sided: = {}




static func two_sided(mat: Material) -> Material:
	if mat is BaseMaterial3D:
		var bm: = (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		return bm
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null:
		var sh: Shader = (mat as ShaderMaterial).shader
		if not _two_sided.has(sh):
			var code: String = sh.code
			if code.contains("cull_back"):
				code = code.replace("cull_back", "cull_disabled")
			elif code.contains("render_mode "):
				code = code.replace("render_mode ", "render_mode cull_disabled, ")
			else:
				code = code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
			code = code.replace("void fragment() {", "void fragment() {\n\tif (!FRONT_FACING) { NORMAL = -NORMAL; }")
			var copy: = Shader.new()
			copy.code = code
			_two_sided[sh] = copy
		var sm: = (mat as ShaderMaterial).duplicate() as ShaderMaterial
		sm.shader = _two_sided[sh]
		return sm
	return mat



static func tips_of(g: Node3D) -> Array:
	var out: = []
	if g == null or not g.is_inside_tree():
		return out
	for t in g.get_meta("tips", []):
		out.append(g.global_transform * (t as Vector3))
	return out




static func slip_strength(spread: float, airspeed: float, bank_rad: float) -> float:
	var s: = clampf((airspeed - GLIDE_STALL) / (GLIDE_V_TRIM * 1.6 - GLIDE_STALL), 0.15, 1.0)
	return clampf(spread * (s + 0.6 * absf(bank_rad) / GLIDE_ROLL_MAX), 0.0, 1.0)




class Slipstream extends MeshInstance3D:
	var _pts: = [[], []]
	var _im: = ImmediateMesh.new()

	func _init() -> void :
		top_level = true
		mesh = _im
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m: = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = m


	func step(tips: Array, strength: float, delta: float) -> void :
		for i in 2:
			var a: Array = _pts[i]
			for e in a:
				e[1] += delta
			while not a.is_empty() and float(a[0][1]) > SLIP_LIFE:
				a.pop_front()
			if strength > 0.02 and i < tips.size():
				a.append([tips[i], 0.0, strength])
		global_transform = Transform3D.IDENTITY
		_im.clear_surfaces()
		var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		for a in _pts:
			if a.size() < 2:
				continue
			_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for k in a.size():
				var p: Vector3 = a[k][0]
				var along: Vector3 = a[mini(k + 1, a.size() - 1)][0] - a[maxi(k - 1, 0)][0]
				var to_cam: Vector3 = cam.global_position - p if cam != null else Vector3.UP
				var side: = along.cross(to_cam)
				var u: = float(a[k][1]) / SLIP_LIFE
				side = side.normalized() * SLIP_WIDTH * (0.6 + 1.4 * u) if side.length() > 0.0001 else Vector3.ZERO
				var alpha: = float(a[k][2]) * SLIP_ALPHA * (1.0 - u) * (1.0 - u) * clampf(u * 10.0, 0.3, 1.0)
				_im.surface_set_color(Color(1, 1, 1, alpha))
				_im.surface_add_vertex(p + side)
				_im.surface_set_color(Color(1, 1, 1, alpha))
				_im.surface_add_vertex(p - side)
			_im.surface_end()






static func streaks(parent: Node3D, radius: float, length: float, alpha: float, amount: int) -> CPUParticles3D:
	var c: = CPUParticles3D.new()
	c.local_coords = false
	c.amount = amount
	c.lifetime = 0.35
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = radius
	c.gravity = Vector3.ZERO
	c.direction = Vector3.UP
	c.spread = 0.0
	c.initial_velocity_min = 0.0
	c.initial_velocity_max = 0.0
	var q: = QuadMesh.new()
	q.size = Vector2(0.035, length)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.disable_fog = true
	q.material = m
	c.mesh = q
	var g: = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, alpha))
	c.color_ramp = g
	c.emitting = false
	parent.add_child(c)
	return c



static func trail(parent: Node3D) -> CPUParticles3D:
	var c: = CPUParticles3D.new()
	c.local_coords = false
	c.amount = 160
	c.lifetime = 3.0
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = 0.0
	c.initial_velocity_max = 0.0
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.2
	var curve: = Curve.new()
	curve.max_value = 3.0
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(1.0, 2.2))
	c.scale_amount_curve = curve
	var q: = QuadMesh.new()
	q.size = Vector2(1.8, 1.8)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var tex: = GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var tg: = Gradient.new()
	tg.set_color(0, Color(1, 1, 1, 1))
	tg.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = tg
	m.albedo_texture = tex
	q.material = m
	c.mesh = q
	var g: = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.55))
	g.set_color(1, Color(1, 1, 1, 0))
	c.color_ramp = g
	c.preprocess = c.lifetime
	c.emitting = false
	parent.add_child(c)
	return c


func _fx_on() -> void :
	if _wisps == null:
		_wisps = streaks(player, 1.6, 1.4, 0.25, 14)
		_lines = streaks(player, 7.0, 2.4, 0.16, 20)
		_wind = AudioStreamPlayer.new()
		var gen: = AudioStreamGenerator.new()
		gen.mix_rate = 22050.0
		gen.buffer_length = 0.15
		_wind.stream = gen
		_wind.volume_db = -80.0
		add_child(_wind)
	for c in [_wisps, _lines]:
		c.emitting = true
	_wind.play()
	_wind_pb = _wind.get_stream_playback()
	if player.cam != null:
		_fov = player.cam.fov


func _fx_off() -> void :
	for c in [_wisps, _lines]:
		if c != null:
			c.emitting = false
	if _wind != null:
		_wind.stop()
	_wind_pb = null
	if player.cam != null and _fov > 0.0:
		player.cam.fov = _fov



func _fx(p: Node3D, delta: float) -> void :
	var speed: = clampf(Vector3(vx, vz, vy).length() / VT_DIVE, 0.0, 1.0)

	var fast: = clampf((gv - 16.0) / 7.5, 0.0, 1.0) if gliding else speed
	if _wisps != null:
		_wisps.color = Color(1, 1, 1, (0.2 + 0.8 * speed) * (0.5 if gliding else 1.0))
		_lines.color = Color(1, 1, 1, fast * fast)
		_lines.position = Vector3(0, -4.0, 0) if not gliding else Vector3.ZERO
	if p.cam != null and _fov > 0.0:
		var wide: = GLIDE_FOV * fast * fast if gliding else 14.0 * speed * speed
		p.cam.fov = lerpf(p.cam.fov, _fov + wide, 1.0 - exp(-3.0 * delta))
	if gliding:
		if gv < GLIDE_STALL + 3.0:
			p.shake(0.01 + 0.03 * clampf((GLIDE_STALL + 3.0 - gv) / 6.0, 0.0, 1.0), 0.08)
		elif fast > 0.5:
			p.shake(0.01 + 0.02 * (fast - 0.5), 0.08)
	elif speed > 0.35:
		p.shake(0.015 + 0.05 * (speed - 0.35), 0.08)
	if _wind_pb != null:
		var vol: = lerpf(-34.0, -9.0, speed) + (GLIDE_WIND_DB if gliding else 0.0) if alt > 2.0 else -80.0
		_wind.volume_db = lerpf(_wind.volume_db, vol, 1.0 - exp(-4.0 * delta))
		var a: = 0.02 + 0.1 * speed
		for i in _wind_pb.get_frames_available():
			var n: = randf() * 2.0 - 1.0
			_lp += (n - _lp) * a
			_lp2 += (_lp - _lp2) * a
			var v: = _lp2 * 6.0
			_wind_pb.push_frame(Vector2(v, v))

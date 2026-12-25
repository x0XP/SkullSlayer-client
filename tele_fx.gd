extends RefCounted




























const BASE: = 200000
const IDS: = [200001, 200002, 200003, 200004, 200005, 200006, 200007, 200008, 200009, 200010, 200011, 200012, 200013, 200014, 
	200015, 200016, 200017, 200018, 200019, 200020, 200021, 200022, 200023, 200024, 
	200025, 200026, 200027, 200028, 200029, 200030, 200031, 200032]
const CAST: = 1.8
const LAND: = 0.8

const GHOST: = Color(0.45, 1.0, 0.82)
const GHOST_DEEP: = Color(0.15, 0.85, 0.75)
const FLAME: = Color(1.0, 0.45, 0.08)
const FLAME_HOT: = Color(1.0, 0.85, 0.3)
const PIT: = Color(0.16, 0.02, 0.0)
const WATER: = Color(0.12, 0.5, 0.95)
const FOAM: = Color(0.85, 0.97, 1.0)
const FORGE: = Color(1.0, 0.42, 0.1)
const WHITE_HOT: = Color(1.0, 0.95, 0.78)
const STEEL: = Color(0.6, 0.64, 0.68)
const SMOKE: = Color(0.36, 0.29, 0.42)
const SMOKE_LIGHT: = Color(0.6, 0.56, 0.66)
const SMOKE_DARK: = Color(0.17, 0.13, 0.21)
const SMOKE_FLASH: = Color(0.86, 0.78, 1.0)
const PUFF: = Color(0.45, 0.45, 0.47)
const PUFF_LIGHT: = Color(0.78, 0.78, 0.8)
const PUFF_DARK: = Color(0.16, 0.16, 0.18)
const GOLD: = Color(0.95, 0.79, 0.3)
const HERB: = Color(0.25, 0.64, 0.3)
const POTION: = Color(0.76, 0.36, 0.84)
const GLASS: = Color(0.81, 0.91, 1.0)
const FEATHER: = Color(0.96, 0.95, 0.92)
const FEATHER_GREY: = Color(0.65, 0.65, 0.65)
const HEART: = Color(0.85, 0.06, 0.18)
const HEART_PINK: = Color(1.0, 0.54, 0.63)
const HOLY: = Color(1.0, 0.95, 0.77)
const HOLY_GOLD: = Color(0.91, 0.78, 0.35)
const ARCANE: = Color(0.2, 0.3, 0.75)
const ARCANE_VIOLET: = Color(0.54, 0.31, 0.84)


static func has(id: int) -> bool:
	return id in IDS


const CARDS: = "res://assets/ui/tele/"
static var _cards: = {}


static func card(asset: String) -> Texture2D:
	if not asset.begins_with("tele:") or asset.get_slice_count(":") < 3:
		return null
	var id: = int(asset.get_slice(":", 8) if asset.get_slice_count(":") > 8 else asset.get_slice(":", 2))
	if not has(id):
		return null
	if not _cards.has(id):
		var img: Image = preload("res://asset_bundle.gd").image(CARDS + "%d.png" % id)
		_cards[id] = ImageTexture.create_from_image(img) if img != null else null
	return _cards[id]



static func play(host: Node3D, id: int) -> bool:
	if host == null or not has(id):
		return false
	var root: = Node3D.new()
	root.set_meta("tele_fx", true)
	host.add_child(root)
	match id:
		200001: _haunted_cast(host, root)
		200002: _haunted_land(host, root)
		200003: _infernal_cast(host, root)
		200004: _infernal_land(host, root)
		200005: _tsunami_cast(host, root)
		200006: _tsunami_land(host, root)
		200007: _forge_cast(host, root)
		200008: _forge_land(host, root)
		200009: _smoke_cast(host, root)
		200010: _smoke_land(host, root)
		200011: _alchemist_cast(host, root)
		200012: _alchemist_land(host, root)
		200013: _feather_cast(host, root)
		200014: _feather_land(host, root)
		200015: _heart_cast(host, root)
		200016: _heart_land(host, root)
		200017: _ascension_cast(host, root)
		200018: _ascension_land(host, root)
		200019: _sigil_cast(host, root)
		200020: _sigil_land(host, root)
		200021: _puff_cast(host, root)
		200022: _puff_land(host, root)
		200023: _wraith_cast(host, root)
		200024: _wraith_land(host, root)
		200025, 200026, 200027, 200028, 200029, 200030, 200031, 200032:
			var effect = preload("res://rank_teleport.gd").new()
			root.add_child(effect)
			effect.start(host, id)
	var life: = (CAST if id % 2 == 1 else LAND) + 0.6
	root.create_tween().tween_interval(life).finished.connect(root.queue_free)
	return true





static func _char(host: Node) -> Node:
	if host.has_method("set_tint"):
		return host
	for c in host.get_children():
		if c.has_method("set_tint"):
			return c
	return null



static func _parts(host: Node3D) -> Dictionary:
	var ch: = _char(host)
	if ch == null:
		return {}
	if not ch.has_meta("tele_rest"):
		var rest: = {}
		for c in ch.get_children():
			if c is MeshInstance3D:
				rest[c] = [(c as Node3D).position, (c as Node3D).scale]
		ch.set_meta("tele_rest", rest)
	return ch.get_meta("tele_rest")



static func _pose(host: Node3D, drop: float, squash: float, tint: Color) -> void :
	var rest: = _parts(host)
	for m in rest:
		if is_instance_valid(m):
			(m as Node3D).position = rest[m][0] - Vector3(0, drop, 0)
			(m as Node3D).scale = Vector3(rest[m][1].x, rest[m][1].y * maxf(squash, 0.001), rest[m][1].z)
	var ch: = _char(host)
	if ch != null:
		ch.set_tint(tint)



static func _rest(host: Node3D) -> void :
	if not is_instance_valid(host):
		return
	_pose(host, 0.0, 1.0, Color(0, 0, 0, 0))
	var ch: = _char(host)
	if ch != null:
		ch.remove_meta("tele_rest")




static func _drive(host: Node3D, root: Node3D, secs: float, f: Callable, keep: = false) -> void :
	var token: = int(host.get_meta("tele_token", 0)) + 1
	host.set_meta("tele_token", token)
	var tw: = host.create_tween()
	tw.tween_method( func(u: float):
		if is_instance_valid(host) and int(host.get_meta("tele_token", 0)) == token:
			var p: Array = f.call(u)
			_pose(host, p[0], p[1], p[2]), 0.0, 1.0, secs)
	tw.tween_interval(0.9 if keep else 0.05)
	tw.tween_callback( func():
		if is_instance_valid(host) and int(host.get_meta("tele_token", 0)) == token:
			_rest(host))




static func _mat(colour: Color, additive: = true) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = colour
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = false
	m.disable_receive_shadows = true
	return m


static func _mesh(parent: Node3D, mesh: Mesh, colour: Color, additive: = true) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(colour, additive)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _disc(parent: Node3D, radius: float, colour: Color, additive: = true, y: = 0.03) -> MeshInstance3D:
	var c: = CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 0.01
	c.radial_segments = 24
	c.rings = 1
	var mi: = _mesh(parent, c, colour, additive)
	mi.position.y = y
	return mi


static func _ring(parent: Node3D, radius: float, width: float, colour: Color, y: = 0.05) -> MeshInstance3D:
	var t: = TorusMesh.new()
	t.inner_radius = radius - width
	t.outer_radius = radius
	t.rings = 28
	t.ring_segments = 4
	var mi: = _mesh(parent, t, colour)
	mi.position.y = y
	mi.scale = Vector3(1, 0.3, 1)
	return mi



static func _sparks(parent: Node3D, amount: int, colour: Color, radius: float, speed: float, size: = 0.06, life: = 0.8, gravity: = 0.0) -> CPUParticles3D:
	var p: = CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.0
	p.local_coords = false
	var q: = QuadMesh.new()
	q.size = Vector2(size, size)
	p.mesh = q
	var m: = _mat(colour)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	p.material_override = m
	if radius > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_radius = radius
		p.emission_ring_inner_radius = radius * 0.6
		p.emission_ring_height = 0.05
		p.emission_ring_axis = Vector3.UP
	p.direction = Vector3.UP
	p.spread = 18.0
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var fade: = Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	p.scale_amount_curve = fade
	parent.add_child(p)
	return p



static func _burst(parent: Node3D, count: int, colour: Color, at: Vector3, speed: float, size: = 0.08, gravity: = -4.0) -> void :
	var p: = _sparks(parent, count, colour, 0.0, speed, size, 0.7, gravity)
	p.position = at
	p.one_shot = true
	p.explosiveness = 0.95
	p.spread = 80.0
	p.emitting = true


static func _fade_in(mi: GeometryInstance3D, alpha: float, secs: float, delay: = 0.0) -> void :
	var m: = mi.material_override as StandardMaterial3D
	var c: = m.albedo_color
	m.albedo_color = Color(c, 0.0)
	mi.create_tween().tween_property(m, "albedo_color:a", alpha, secs).set_delay(delay)


static func _fade_out(mi: GeometryInstance3D, secs: float, delay: = 0.0) -> void :
	var m: = mi.material_override as StandardMaterial3D
	mi.create_tween().tween_property(m, "albedo_color:a", 0.0, secs).set_delay(delay)




static func _ghoul(parent: Node3D) -> Node3D:
	var g: = Node3D.new()
	parent.add_child(g)
	var glow: = QuadMesh.new()
	glow.size = Vector2(0.62, 0.62)
	var halo: = _mesh(g, glow, Color(GHOST, 0.55))
	var hm: = halo.material_override as StandardMaterial3D
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.billboard_keep_scale = true
	hm.albedo_texture = preload("res://weapon_skin_fx.gd")._soft()
	var quad: = QuadMesh.new()
	quad.size = Vector2(0.3, 0.4)
	var skull: = _mesh(g, quad, Color(1, 1, 1, 0.88), false)
	var sm: = skull.material_override as StandardMaterial3D
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.billboard_keep_scale = true
	sm.albedo_texture = _skull()
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sm.render_priority = 1
	var tail: = _sparks(g, 18, GHOST_DEEP, 0.0, 0.15, 0.09, 0.5)
	tail.spread = 30.0
	return g


static var _skull_tex: Texture2D

static func _skull() -> Texture2D:
	if _skull_tex == null:
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/original/fx/haunted_skull.png"))
		_skull_tex = ImageTexture.create_from_image(img) if img != null else null
	return _skull_tex



static func _fish(parent: Node3D, colour: Color) -> Node3D:
	var f: = Node3D.new()
	parent.add_child(f)
	var body: = SphereMesh.new()
	body.radius = 0.07
	body.height = 0.14
	body.radial_segments = 6
	body.rings = 3
	var b: = _mesh(f, body, colour, false)
	b.scale = Vector3(0.8, 0.9, 2.2)
	var fin: = PrismMesh.new()
	fin.size = Vector3(0.14, 0.12, 0.02)
	var t: = _mesh(f, fin, colour.darkened(0.25), false)
	t.position = Vector3(0, 0, 0.18)
	t.rotation_degrees = Vector3(0, 90, 90)
	var back: = _mesh(f, fin, Color(1.0, 0.55, 0.15), false)
	back.position = Vector3(0, 0.07, 0.02)
	back.scale = Vector3(0.6, 0.5, 1)
	back.rotation_degrees = Vector3(0, 90, 0)
	return f



const WRAITH: = Color(0.55, 0.82, 1.0)
const WRAITH_LIFT: = 0.3
const AZURE: = Color(0.1, 0.4, 0.96)

static func _wraith_cast(host: Node3D, root: Node3D) -> void :
	_billow(root, 25, AZURE, Vector3.UP * 0.08, 2.5, 0.75, 1.35, true)
	_sparks(root, 30, WRAITH, 0.65, 1.7, 0.046, 0.9)

	var camera: = root.get_viewport().get_camera_3d()
	var right: = Vector3.RIGHT
	if camera:
		right = root.global_basis.inverse() * camera.global_basis.x
		right.y = 0.0
		right = right.normalized()
	var wings: Array[CPUParticles3D] = []
	for side in 2:
		for j in 6:
			var mist: = _billow(root, 12, AZURE.lerp(WRAITH, j * 0.13), Vector3.UP, 0.55, 0.54, 0.62)
			mist.one_shot = false
			mist.explosiveness = 0.0
			wings.append(mist)
	var quad: = QuadMesh.new()
	var badge: = preload("res://supporter_ranks.gd").badge("wraith")
	quad.size = Vector2(0.54, 0.54 / badge.get_size().aspect()) if badge else Vector2.ZERO
	var emblem: = _mesh(root, quad, Color(Color.WHITE, 0.0), false)
	var mat: = emblem.material_override as StandardMaterial3D
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = badge
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.render_priority = 1
	var haze: = _billow(root, 12, Color(AZURE, 0.14), Vector3.UP * 2.0, 0.85, 0.62, 0.55, false, 0.9)
	haze.one_shot = false
	haze.explosiveness = 0.0
	root.create_tween().tween_method( func(u: float):
		var span: = sin(PI * u)
		for i in wings.size():
			var j: = i % 6
			var lateral: = right * (-1.0 if i < 6 else 1.0)
			wings[i].position = lateral * (1.5 - j * 0.15) * span + Vector3.UP * (1.0 + span * (1.42 - j * 0.34))
			if u > 0.88: wings[i].emitting = false
		emblem.position.y = 1.97 + 0.47 * u
		haze.position.y = emblem.position.y - 0.16
		if u > 0.66: haze.emitting = false
		mat.albedo_color = Color(Color.WHITE, 0.78 * smoothstep(0.08, 0.4, u) * (1.0 - smoothstep(0.56, 0.85, u))), 0.0, 1.0, CAST)


	var ch: = _char(host)
	if ch != null and ch.has_method("play_once") and ch.has_method("has_anim") and ch.has_anim("a5372") and not ch.is_busy():
		ch.play_once("a5372@0+0.36", 0.36 / CAST, 0.78)
	_vanish(host, root, WRAITH, 0.78, - WRAITH_LIFT)


static func _wraith_land(host: Node3D, root: Node3D) -> void :
	_billow(root, 28, AZURE, Vector3.UP * 0.12, 3.0, 0.68, 0.95, true)
	_billow(root, 18, WRAITH, Vector3.UP * 0.65, 1.7, 0.52, 0.72)
	_pulse(root, WRAITH, 0.3, 3.8, 0.52)
	_sparks(root, 18, WRAITH, 0.58, 1.2, 0.05, 0.7)
	_appear(host, root, WRAITH, 0.78, - WRAITH_LIFT)




static func _haunted_cast(host: Node3D, root: Node3D) -> void :
	var floor_glow: = _disc(root, 1.0, Color(GHOST_DEEP, 0.35))
	_fade_in(floor_glow, 0.35, 0.3)
	var ring: = _ring(root, 1.0, 0.06, Color(GHOST, 0.9))
	ring.create_tween().tween_property(ring, "rotation:y", TAU, CAST)
	ring.create_tween().tween_property(ring, "scale", Vector3(0.45, 0.3, 0.45), CAST).set_trans(Tween.TRANS_SINE)
	var column: = CylinderMesh.new()
	column.top_radius = 0.42
	column.bottom_radius = 0.55
	column.height = 2.4
	column.radial_segments = 16
	column.cap_top = false
	column.cap_bottom = false
	var glow: = _mesh(root, column, Color(GHOST, 0.0))
	glow.position.y = 1.2
	_fade_in(glow, 0.28, 0.6, 0.2)
	_sparks(root, 30, GHOST, 0.8, 1.6, 0.07, 0.9)
	var ghouls: Array = []
	for i in 6:
		ghouls.append(_ghoul(root))
	root.create_tween().tween_method( func(u: float):
		for i in ghouls.size():
			var g: Node3D = ghouls[i]
			var a: = TAU * i / ghouls.size() + u * TAU * 2.2
			var r: = lerpf(1.05, 0.35, u)
			g.position = Vector3(cos(a) * r, 0.25 + u * 1.7 + 0.12 * sin(u * 18.0 + i), sin(a) * r)
			g.rotation.y = - a + PI * 0.5
			g.scale = Vector3.ONE * (0.6 + 0.6 * sin(PI * minf(u * 1.4, 1.0))), 0.0, 1.0, CAST)

	_drive(host, root, CAST, func(u: float) -> Array:
		var lift: = -0.5 * smoothstep(0.2, 1.0, u)
		var squash: = 1.0 - smoothstep(0.85, 1.0, u)
		return [lift, squash, Color(GHOST, 0.85 * smoothstep(0.0, 0.5, u))], true)
	root.create_tween().tween_callback( func(): _burst(root, 40, GHOST, Vector3(0, 1.4, 0), 3.0, 0.1, 0.0)).set_delay(CAST - 0.15)


static func _haunted_land(host: Node3D, root: Node3D) -> void :
	_burst(root, 36, GHOST, Vector3(0, 0.9, 0), 3.2, 0.1, 0.0)
	var ring: = _ring(root, 0.4, 0.07, Color(GHOST, 0.9))
	ring.create_tween().tween_property(ring, "scale", Vector3(3.0, 0.3, 3.0), LAND).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fade_out(ring, LAND)
	for i in 6:
		var g: = _ghoul(root)
		var a: = TAU * i / 6.0
		g.position = Vector3(0, 0.9, 0)
		g.rotation.y = - a + PI * 0.5
		var tw: = g.create_tween().set_parallel(true)
		tw.tween_property(g, "position", Vector3(cos(a) * 1.8, 1.6 + 0.3 * (i % 2), sin(a) * 1.8), LAND).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(g, "scale", Vector3.ONE * 0.05, LAND).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_drive(host, root, LAND, func(u: float) -> Array:
		return [-0.3 * (1.0 - u), smoothstep(0.0, 0.3, u), Color(GHOST, 0.85 * (1.0 - u))])





static func _pit(root: Node3D, secs: float, grow: float) -> Node3D:
	var pit: = Node3D.new()
	root.add_child(pit)
	pit.scale = Vector3.ONE * 0.2
	pit.create_tween().tween_property(pit, "scale", Vector3.ONE, grow).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_disc(pit, 0.95, Color(PIT, 0.95), false, 0.02)
	var hot: = _disc(pit, 0.75, Color(FLAME, 0.55), true, 0.035)
	hot.create_tween().set_loops(int(secs / 0.3) + 1).tween_property(hot, "scale", Vector3(0.85, 1, 0.85), 0.15).from(Vector3.ONE)
	var swirl: = Node3D.new()
	pit.add_child(swirl)
	swirl.create_tween().tween_property(swirl, "rotation:y", - TAU * secs * 0.6, secs)
	var tongue: = PrismMesh.new()
	tongue.size = Vector3(0.22, 0.6, 0.08)
	for i in 12:
		var a: = TAU * i / 12.0
		var t: = _mesh(swirl, tongue, Color(FLAME if i % 2 == 0 else FLAME_HOT, 0.85))
		t.position = Vector3(cos(a) * 0.95, 0.3, sin(a) * 0.95)
		t.rotation = Vector3(0, - a, 0.35)
		var tw: = t.create_tween().set_loops(int(secs / 0.24) + 1)
		tw.tween_property(t, "scale", Vector3(1, 1.35, 1), 0.12).set_delay(0.03 * (i % 4))
		tw.tween_property(t, "scale", Vector3(1, 0.75, 1), 0.12)
	_sparks(pit, 40, FLAME_HOT, 0.8, 2.2, 0.07, 0.8, 0.5)
	return pit


static func _infernal_cast(host: Node3D, root: Node3D) -> void :
	_pit(root, CAST + 0.5, 0.35)
	_sparks(root, 16, FLAME, 0.3, 1.0, 0.12, 1.0, 0.2)

	_drive(host, root, CAST, func(u: float) -> Array:
		var sink: = 1.7 * pow(smoothstep(0.15, 1.0, u), 1.6)
		return [sink, 1.0, Color(FLAME, 0.75 * smoothstep(0.0, 0.7, u))], true)


static func _infernal_land(host: Node3D, root: Node3D) -> void :
	var pit: = _pit(root, LAND + 0.4, 0.15)
	pit.create_tween().tween_property(pit, "scale", Vector3.ONE * 0.05, 0.3).set_delay(LAND + 0.1)
	_burst(root, 30, FLAME_HOT, Vector3(0, 0.3, 0), 3.5, 0.09, -3.0)
	_drive(host, root, LAND, func(u: float) -> Array:
		return [1.7 * pow(1.0 - u, 2.0), 1.0, Color(FLAME, 0.75 * (1.0 - u))])





static func _pool(root: Node3D, secs: float, fish_count: int) -> Node3D:
	var pool: = Node3D.new()
	root.add_child(pool)
	pool.scale = Vector3.ONE * 0.2
	pool.create_tween().tween_property(pool, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_disc(pool, 1.0, Color(WATER.darkened(0.35), 0.9), false, 0.02)
	_disc(pool, 0.8, Color(WATER, 0.5), true, 0.03)
	_ring(pool, 1.02, 0.08, Color(FOAM, 0.95), 0.04)
	for k in 3:
		var rip: = _ring(pool, 0.3, 0.04, Color(FOAM, 0.7), 0.045)
		var tw: = rip.create_tween().set_loops(int(secs / 0.7) + 1)
		tw.tween_property(rip, "scale", Vector3(3.2, 0.3, 3.2), 0.7).from(Vector3(1, 0.3, 1)).set_delay(0.23 * k)
	_sparks(pool, 24, FOAM, 0.9, 1.2, 0.05, 0.5, -3.0)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 7
	for i in fish_count:
		var f: = _fish(pool, Color(0.7, 0.85, 0.95) if i % 3 else Color(0.35, 0.6, 0.9))
		var a: = TAU * i / fish_count + rng.randf_range(-0.3, 0.3)
		var r: = rng.randf_range(0.35, 0.8)
		var from: = Vector3(cos(a) * r, 0.0, sin(a) * r)
		var to: = Vector3(cos(a + 1.3) * r, 0.0, sin(a + 1.3) * r)
		var hop: = rng.randf_range(0.6, 1.1)
		var t: = rng.randf_range(0.45, 0.6)
		f.visible = false
		var tw: = f.create_tween().set_loops(int(secs / (t + 0.25)) + 1)
		tw.tween_interval(rng.randf_range(0.0, 0.25))
		tw.tween_callback( func(): f.visible = true)
		tw.tween_method( func(u: float):
			f.position = from.lerp(to, u) + Vector3(0, 4.0 * hop * u * (1.0 - u), 0)
			var vel: = (to - from) + Vector3(0, 4.0 * hop * (1.0 - 2.0 * u), 0)
			if vel.length() > 0.001:
				f.look_at(f.global_position + f.get_parent_node_3d().global_basis * vel, Vector3.UP), 0.0, 1.0, t)
		tw.tween_callback( func(): f.visible = false)
	return pool


static func _tsunami_cast(host: Node3D, root: Node3D) -> void :
	_pool(root, CAST + 0.4, 7)

	_drive(host, root, CAST, func(u: float) -> Array:
		var sink: = 1.8 * pow(smoothstep(0.35, 1.0, u), 2.2)
		var wobble: = 0.06 * sin(u * 30.0) * (1.0 - smoothstep(0.4, 0.7, u))
		return [sink + wobble, 1.0, Color(WATER, 0.35 * smoothstep(0.3, 1.0, u))], true)
	root.create_tween().tween_callback( func(): _burst(root, 34, FOAM, Vector3(0, 0.1, 0), 3.0, 0.08, -6.0)).set_delay(CAST * 0.62)


static func _tsunami_land(host: Node3D, root: Node3D) -> void :
	var pool: = _pool(root, LAND + 0.3, 4)
	pool.create_tween().tween_property(pool, "scale", Vector3.ONE * 0.05, 0.3).set_delay(LAND)
	_burst(root, 44, FOAM, Vector3(0, 0.1, 0), 4.0, 0.09, -7.0)
	var spout: = CylinderMesh.new()
	spout.top_radius = 0.15
	spout.bottom_radius = 0.5
	spout.height = 2.0
	spout.radial_segments = 12
	var s: = _mesh(root, spout, Color(FOAM, 0.6))
	s.position.y = 1.0
	s.scale = Vector3(1, 0.05, 1)
	var tw: = s.create_tween()
	tw.tween_property(s, "scale", Vector3(1, 1, 1), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "scale", Vector3(0.2, 0.05, 0.2), 0.4)
	_drive(host, root, LAND, func(u: float) -> Array:
		return [1.8 * pow(1.0 - u, 3.0), 1.0, Color(WATER, 0.35 * (1.0 - u))])





static func _at(root: Node3D, delay: float, f: Callable) -> void :
	root.create_tween().tween_callback(f).set_delay(delay)



static func _pulse(root: Node3D, colour: Color, radius: float, grow: float, secs: float, width: = 0.07) -> MeshInstance3D:
	var ring: = _ring(root, radius, width, colour)
	ring.create_tween().tween_property(ring, "scale", Vector3(grow, 0.3, grow), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fade_out(ring, secs)
	return ring



static func _puff(root: Node3D, count: int, colour: Color, at: Vector3, speed: float, size: float, gravity: = 0.6, life: = 1.0) -> CPUParticles3D:
	var p: = _sparks(root, count, colour, 0.0, speed, size, life, gravity)
	var m: = _mat(colour, false)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = preload("res://weapon_skin_fx.gd")._soft()
	p.material_override = m
	p.position = at
	p.spread = 80.0
	p.one_shot = true
	p.explosiveness = 0.9
	return p



static func _flake(parent: Node3D, size: Vector2, colour: Color) -> MeshInstance3D:
	var q: = QuadMesh.new()
	q.size = size
	return _mesh(parent, q, colour, false)



static func _swirl(root: Node3D, flakes: Array, secs: float, r0: float, r1: float, h0: float, h1: float, turns: float) -> void :
	root.create_tween().tween_method( func(u: float):
		for i in flakes.size():
			var f: Node3D = flakes[i]
			if not is_instance_valid(f):
				continue
			var a: = TAU * i / flakes.size() + u * TAU * turns
			var r: = lerpf(r0, r1, u)
			f.position = Vector3(cos(a) * r, lerpf(h0, h1, u) + 0.15 * sin(u * 12.0 + i), sin(a) * r)
			f.rotation = Vector3(0.6 * sin(u * 9.0 + i), - a, 0.8 + 0.5 * sin(u * 7.0 + i * 2.0)), 0.0, 1.0, secs)



static func _vanish(host: Node3D, root: Node3D, tint: Color, strength: float, lift: = 0.0) -> void :
	_drive(host, root, CAST, func(u: float) -> Array:
		return [lift * smoothstep(0.1, 1.0, u), 1.0, Color(tint, strength * smoothstep(0.0, 0.6, u))], true)



static func _appear(host: Node3D, root: Node3D, tint: Color, strength: float, lift: = 0.0) -> void :
	_drive(host, root, LAND, func(u: float) -> Array:
		return [lift * (1.0 - smoothstep(0.0, 0.8, u)), 1.0, Color(tint, strength * (1.0 - u))])




static func _forge_cast(host: Node3D, root: Node3D) -> void :
	var glow: = _disc(root, 0.8, Color(FORGE, 0.45))
	_fade_in(glow, 0.45, 0.3)
	for k in 3:
		_at(root, 0.25 + 0.45 * k, func():
			_burst(root, 26 + 10 * k, WHITE_HOT, Vector3(0, 0.9, 0), 2.6 + 0.4 * k, 0.07, -5.0)
			_pulse(root, Color(FORGE, 0.9), 0.4, 3.0 + k, 0.45))
	_sparks(root, 18, FORGE, 0.5, 1.4, 0.06, 0.7, -1.0)

	_drive(host, root, CAST, func(u: float) -> Array:
		var beats: = clampf(floorf((u * CAST - 0.25) / 0.45) + 1.0, 0.0, 3.0)
		return [0.0, 1.0, Color(FORGE, 0.2 + 0.2 * beats)], true)
	_at(root, CAST - 0.35, func(): _burst(root, 60, WHITE_HOT, Vector3(0, 0.8, 0), 3.4, 0.08, -6.0))


static func _forge_land(host: Node3D, root: Node3D) -> void :
	_burst(root, 30, WHITE_HOT, Vector3(0, 0.4, 0), 2.8, 0.07, -6.0)
	_pulse(root, Color(FORGE, 0.9), 0.4, 3.5, LAND)

	_drive(host, root, LAND, func(u: float) -> Array:
		var c: = FORGE.lerp(STEEL, smoothstep(0.2, 0.7, u))
		return [0.0, 1.0, Color(c, 0.75 * (1.0 - smoothstep(0.6, 1.0, u)))])






static func _billow(root: Node3D, count: int, colour: Color, at: Vector3, speed: float, size: float, life: float, flat: = false, rise: = 0.5, swirl: = 0.0) -> CPUParticles3D:
	var p: = _puff(root, count, colour, at, speed, size, rise, life)
	if flat:
		p.direction = Vector3(1, 0, 0)
		p.spread = 180.0
		p.flatness = 1.0
	p.damping_min = speed * 0.9
	p.damping_max = speed * 1.5
	p.tangential_accel_min = swirl * 0.7
	p.tangential_accel_max = swirl
	var grow: = Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(0.45, 1.0))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var fade: = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.95))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.6, Color(1, 1, 1, 0.8))
	p.color_ramp = fade
	p.emitting = true
	return p


static func _smoke_bang(root: Node3D, at: Vector3, big: float) -> void :
	_pulse(root, Color(SMOKE_FLASH, 0.9), 0.3, 3.2 * big, 0.35, 0.06)
	_burst(root, int(14 * big), SMOKE_FLASH, at + Vector3(0, 0.25, 0), 2.6, 0.06, 0.0)
	_billow(root, int(26 * big), SMOKE_DARK, at + Vector3(0, 0.15, 0), 3.4 * big, 0.6, 1.1, true, 0.1)
	_billow(root, int(22 * big), SMOKE, at + Vector3(0, 0.5, 0), 2.2 * big, 0.7, 1.2, false, 0.9)
	_billow(root, int(12 * big), SMOKE_LIGHT, at + Vector3(0, 1.0, 0), 1.6 * big, 0.55, 1.0, false, 1.1)


static func _smoke_cast(host: Node3D, root: Node3D) -> void :
	var pouch: = SphereMesh.new()
	pouch.radius = 0.07
	pouch.height = 0.14
	pouch.radial_segments = 8
	pouch.rings = 4
	var bomb: = _mesh(root, pouch, Color(0.14, 0.11, 0.16), false)
	bomb.position = Vector3(0.18, 1.0, 0.18)
	var fall: = bomb.create_tween()
	fall.tween_property(bomb, "position", Vector3(0.18, 0.06, 0.18), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback( func(): bomb.visible = false)
	_at(root, 0.3, func():
		_smoke_bang(root, Vector3(0.18, 0, 0.18), 1.0)
		_burst(root, 10, GOLD, Vector3(0, 0.6, 0), 2.6, 0.06, -7.0))
	_at(root, 0.55, func():
		var plume: = _billow(root, 22, SMOKE, Vector3.ZERO, 1.1, 0.65, 1.1, false, 0.6, 2.0)
		plume.one_shot = false
		plume.explosiveness = 0.0
		plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		plume.emission_ring_radius = 0.55
		plume.emission_ring_inner_radius = 0.3
		plume.emission_ring_height = 0.1
		plume.emission_ring_axis = Vector3.UP
		plume.spread = 25.0
		plume.direction = Vector3.UP
		_at(root, CAST - 0.65, func(): plume.emitting = false))
	_at(root, CAST - 0.25, func(): _smoke_bang(root, Vector3.ZERO, 0.8))
	_drive(host, root, CAST, func(u: float) -> Array:
		return [0.0, 1.0, Color(SMOKE_DARK, 0.85 * smoothstep(0.2, 0.6, u))], true)


static func _smoke_land(host: Node3D, root: Node3D) -> void :
	_smoke_bang(root, Vector3.ZERO, 1.1)
	_burst(root, 10, GOLD, Vector3(0, 1.0, 0), 2.2, 0.06, -9.0)
	_appear(host, root, SMOKE_DARK, 0.85)





static func _poof(root: Node3D, at: Vector3, big: float) -> void :
	_billow(root, int(24 * big), PUFF, at + Vector3(0, 0.15, 0), 3.0 * big, 0.6, 1.0, true, 0.1)
	_billow(root, int(24 * big), PUFF, at + Vector3(0, 0.8, 0), 2.6 * big, 0.75, 1.0, false, 0.3)
	_billow(root, int(14 * big), PUFF_LIGHT, at + Vector3(0, 1.2, 0), 2.0 * big, 0.6, 0.9, false, 0.5)


static func _puff_cast(host: Node3D, root: Node3D) -> void :
	_billow(root, 14, PUFF, Vector3(0, 0.1, 0), 1.6, 0.5, 1.0, true, 0.1)
	var whirl: = _billow(root, 26, PUFF, Vector3.ZERO, 1.3, 0.5, 1.1, false, 0.9, 3.0)
	whirl.one_shot = false
	whirl.explosiveness = 0.0
	whirl.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	whirl.emission_ring_radius = 0.6
	whirl.emission_ring_inner_radius = 0.45
	whirl.emission_ring_height = 0.1
	whirl.emission_ring_axis = Vector3.UP
	whirl.direction = Vector3.UP
	whirl.spread = 15.0
	var light: = _billow(root, 14, PUFF_LIGHT, Vector3(0, 0.4, 0), 1.1, 0.4, 1.0, false, 0.9, 3.0)
	light.one_shot = false
	light.explosiveness = 0.0
	light.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	light.emission_ring_radius = 0.5
	light.emission_ring_inner_radius = 0.35
	light.emission_ring_height = 0.1
	light.emission_ring_axis = Vector3.UP
	light.direction = Vector3.UP
	light.spread = 15.0
	_at(root, CAST - 0.6, func():
		whirl.emitting = false
		light.emitting = false)
	_at(root, CAST - 0.3, func(): _poof(root, Vector3.ZERO, 1.0))
	_drive(host, root, CAST, func(u: float) -> Array:
		return [0.0, 1.0, Color(PUFF_DARK, 0.8 * smoothstep(0.25, 0.75, u))], true)


static func _puff_land(host: Node3D, root: Node3D) -> void :
	_poof(root, Vector3.ZERO, 1.1)
	_appear(host, root, PUFF_DARK, 0.8)




static func _leaf(root: Node3D) -> MeshInstance3D:
	return _flake(root, Vector2(0.09, 0.18), HERB.darkened(0.15))


static func _alchemist_cast(host: Node3D, root: Node3D) -> void :
	var glow: = _disc(root, 0.85, Color(HERB, 0.4))
	_fade_in(glow, 0.4, 0.3)
	var green: = _sparks(root, 26, HERB, 0.7, 1.3, 0.12, 1.0)
	green.spread = 35.0
	var pink: = _sparks(root, 16, POTION, 0.6, 1.1, 0.1, 1.0)
	pink.spread = 35.0
	var leaves: Array = []
	for i in 8:
		leaves.append(_leaf(root))
	_swirl(root, leaves, CAST, 0.95, 0.4, 0.15, 1.9, 1.8)
	_vanish(host, root, HERB, 0.8)
	_at(root, CAST - 0.25, func(): _puff(root, 34, Color(HERB, 0.8), Vector3(0, 0.9, 0), 1.6, 0.35, 0.4, 0.9))


static func _alchemist_land(host: Node3D, root: Node3D) -> void :
	_burst(root, 22, GLASS, Vector3(0, 0.15, 0), 2.6, 0.06, -8.0)
	_puff(root, 18, Color(POTION, 0.8), Vector3(0, 0.2, 0), 1.2, 0.3, 0.3, 0.8)
	for i in 6:
		var l: = _leaf(root)
		var a: = TAU * i / 6.0
		l.position = Vector3(cos(a) * 0.5, 1.9, sin(a) * 0.5)
		var tw: = l.create_tween().set_parallel(true)
		tw.tween_property(l, "position", Vector3(cos(a) * 1.0, 0.1, sin(a) * 1.0), LAND + 0.3)
		tw.tween_property(l, "rotation", Vector3(1.5, a * 2.0, 2.5), LAND + 0.3)
	_appear(host, root, HERB, 0.8)




static func _feather(root: Node3D, i: int) -> MeshInstance3D:
	return _flake(root, Vector2(0.07, 0.24), FEATHER if i % 3 else FEATHER_GREY)


static func _feather_cast(host: Node3D, root: Node3D) -> void :
	var ring: = _ring(root, 1.0, 0.05, Color(FEATHER, 0.8))
	ring.create_tween().tween_property(ring, "rotation:y", TAU * 1.5, CAST)
	ring.create_tween().tween_property(ring, "scale", Vector3(0.5, 0.3, 0.5), CAST).set_trans(Tween.TRANS_SINE)
	var feathers: Array = []
	for i in 14:
		feathers.append(_feather(root, i))
	_swirl(root, feathers, CAST, 1.0, 0.45, 0.1, 2.3, 2.6)
	_sparks(root, 14, FEATHER, 0.8, 1.8, 0.05, 0.6)
	_vanish(host, root, FEATHER, 0.35, -0.7)
	_at(root, CAST - 0.15, func(): _burst(root, 24, FEATHER, Vector3(0, 1.6, 0), 2.6, 0.07, -1.0))


static func _feather_land(host: Node3D, root: Node3D) -> void :
	for i in 10:
		var f: = _feather(root, i)
		var a: = TAU * i / 10.0
		var r: = 0.4 + 0.5 * float(i % 3) / 2.0
		f.position = Vector3(cos(a) * r, 2.0 + 0.2 * (i % 2), sin(a) * r)
		var tw: = f.create_tween().set_parallel(true)
		tw.tween_property(f, "position", Vector3(cos(a + 0.8) * (r + 0.3), 0.05, sin(a + 0.8) * (r + 0.3)), LAND + 0.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(f, "rotation", Vector3(1.2, a + 2.5, 1.6), LAND + 0.4)
	_pulse(root, Color(FEATHER, 0.8), 0.4, 3.0, LAND, 0.05)
	_appear(host, root, FEATHER, 0.35, -0.4)




static func _heart_cast(host: Node3D, root: Node3D) -> void :
	var glow: = _disc(root, 0.7, Color(HEART, 0.35))
	_fade_in(glow, 0.35, 0.2)
	var beats: = [0.2, 0.75, 1.3]
	for k in beats.size():
		_at(root, beats[k], func():
			_pulse(root, Color(HEART, 0.95), 0.45, 3.2 + 0.6 * k, 0.55, 0.09)
			_at(root, 0.14, func(): _pulse(root, Color(HEART_PINK, 0.8), 0.35, 2.4 + 0.5 * k, 0.45, 0.06))
			_burst(root, 10 + 6 * k, HEART_PINK, Vector3(0, 0.9, 0), 1.6, 0.07, 0.0))

	_drive(host, root, CAST, func(u: float) -> Array:
		var t: = u * CAST
		var n: = 0
		var swell: = 0.0
		for b in beats:
			if t >= b:
				n += 1
				swell = maxf(swell, 1.0 - clampf((t - b) / 0.25, 0.0, 1.0))
		return [0.0, 1.0, Color(HEART, 0.2 * n + 0.2 * swell)], true)


static func _heart_land(host: Node3D, root: Node3D) -> void :
	_pulse(root, Color(HEART, 0.95), 0.45, 4.5, LAND, 0.1)
	_pulse(root, Color(HEART_PINK, 0.8), 0.35, 3.0, LAND * 0.8, 0.06)
	_burst(root, 24, HEART_PINK, Vector3(0, 0.9, 0), 2.4, 0.08, 0.0)
	_appear(host, root, HEART, 0.7)





static func _beam(root: Node3D, alpha: float, fade: float, delay: = 0.0) -> MeshInstance3D:
	var column: = CylinderMesh.new()
	column.top_radius = 0.5
	column.bottom_radius = 0.5
	column.height = 4.0
	column.radial_segments = 16
	column.cap_top = false
	column.cap_bottom = false
	var beam: = _mesh(root, column, Color(HOLY, 0.0))
	beam.position.y = 2.0
	_fade_in(beam, alpha, fade, delay)
	return beam


static func _ascension_cast(host: Node3D, root: Node3D) -> void :
	_beam(root, 0.3, 0.4)
	var floor_glow: = _disc(root, 0.75, Color(HOLY_GOLD, 0.4))
	_fade_in(floor_glow, 0.4, 0.3)
	_sparks(root, 30, HOLY_GOLD, 0.45, 1.3, 0.06, 1.2)
	_sparks(root, 14, HOLY, 0.3, 1.8, 0.05, 1.0)
	_drive(host, root, CAST, func(u: float) -> Array:
		return [-0.9 * smoothstep(0.15, 1.0, u), 1.0, Color(HOLY, 0.75 * smoothstep(0.0, 0.6, u))], true)
	_at(root, CAST - 0.15, func(): _burst(root, 36, HOLY, Vector3(0, 2.0, 0), 2.2, 0.08, 0.0))


static func _ascension_land(host: Node3D, root: Node3D) -> void :
	var beam: = _beam(root, 0.3, 0.1)
	_fade_out(beam, 0.4, LAND - 0.3)
	_sparks(root, 20, HOLY_GOLD, 0.45, 1.0, 0.06, 0.9)
	_pulse(root, Color(HOLY_GOLD, 0.8), 0.4, 2.6, LAND, 0.05)
	_drive(host, root, LAND, func(u: float) -> Array:
		return [-0.6 * (1.0 - smoothstep(0.0, 0.9, u)), 1.0, Color(HOLY, 0.75 * (1.0 - u))])





static func _sigil(root: Node3D, secs: float) -> Node3D:
	var sigil: = Node3D.new()
	root.add_child(sigil)
	sigil.scale = Vector3.ONE * 0.2
	sigil.create_tween().tween_property(sigil, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_disc(sigil, 1.0, Color(ARCANE, 0.35), true, 0.02)
	var outer: = _ring(sigil, 1.05, 0.06, Color(ARCANE_VIOLET, 0.95))
	outer.create_tween().tween_property(outer, "rotation:y", TAU * secs * 0.5, secs)
	var inner: = Node3D.new()
	sigil.add_child(inner)
	inner.create_tween().tween_property(inner, "rotation:y", - TAU * secs * 0.7, secs)
	_ring(inner, 0.62, 0.05, Color(ARCANE, 0.95))
	for i in 8:
		var mark: = _flake(inner, Vector2(0.09, 0.22), GOLD)
		var a: = TAU * i / 8.0
		mark.position = Vector3(cos(a) * 0.84, 0.06, sin(a) * 0.84)
		mark.rotation = Vector3( - PI / 2, - a, 0)
		(mark.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return sigil


static func _sigil_cast(host: Node3D, root: Node3D) -> void :
	_sigil(root, CAST + 0.4)
	_sparks(root, 22, ARCANE_VIOLET, 0.8, 1.6, 0.06, 0.9)
	_sparks(root, 12, GOLD, 0.5, 1.2, 0.05, 0.9)
	_vanish(host, root, ARCANE_VIOLET, 0.7)
	_at(root, CAST - 0.3, func():
		_burst(root, 40, GOLD, Vector3(0, 1.0, 0), 2.6, 0.07, 0.5)
		_burst(root, 30, ARCANE_VIOLET, Vector3(0, 0.8, 0), 2.2, 0.07, 0.5))


static func _sigil_land(host: Node3D, root: Node3D) -> void :
	var sigil: = _sigil(root, LAND + 0.4)
	sigil.create_tween().tween_property(sigil, "scale", Vector3.ONE * 0.05, 0.3).set_delay(LAND)
	_pulse(root, Color(GOLD, 0.9), 0.5, 3.4, LAND * 0.8, 0.06)
	_burst(root, 28, GOLD, Vector3(0, 0.9, 0), 2.0, 0.07, 0.5)
	_appear(host, root, ARCANE_VIOLET, 0.7)

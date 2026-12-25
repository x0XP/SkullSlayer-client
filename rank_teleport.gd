extends Node3D


var T = load("res://tele_fx.gd")
var RIGHT = Vector3.RIGHT
var BACK = Vector3.BACK
var face_yaw = 0.0
var actor
var hidden_gear = {}


func start(host, id):
	var n = (id - 200023) / 2
	if id % 2 == 0:
		land(n)
		return
	var camera = get_viewport().get_camera_3d()
	if camera:
		var away = global_basis.inverse() * - camera.global_basis.z
		away.y = 0
		if away.length_squared() > 0.001:
			BACK = away.normalized()
			RIGHT = Vector3.UP.cross(BACK)
			face_yaw = atan2(BACK.x, BACK.z)
	cast(n)
	actor = T._char(host)
	var clip = "tele_%d" % id
	if not actor or not actor.has_method("has_anim") or not actor.has_anim(clip) or actor.is_busy():
		return
	actor.play_once(clip, 1.0, 0.14)
	if actor.current != clip:
		return
	build(n)
	for slot in [3, 5]:
		var item = actor.attachments.get(slot)
		if item and item.visible:
			hidden_gear[slot] = item
			item.hide()
	animate_props(0.0, n, clip)
	var tween = create_tween()
	tween.tween_method(animate_props.bind(n, clip), 0.0, 1.0, T.CAST)
	tween.tween_callback(finish)


func animate_props(t, n, clip):
	if not is_instance_valid(actor) or actor.current != clip:
		finish()
		return
	kit.global_transform = actor.global_transform
	pose(n, t)


func finish():
	if is_instance_valid(kit):
		kit.hide()
	if is_instance_valid(actor):
		for slot in hidden_gear:
			var item = actor.attachments.get(slot)
			if is_instance_valid(item) and item == hidden_gear[slot]:
				item.visible = actor._attachment_shown(slot)
	hidden_gear.clear()


func _exit_tree():
	finish()

const R = preload("res://supporter_ranks.gd")
const U = Vector3.UP

func group(p):
	var o = Node3D.new()
	p.add_child(o)
	return o

func bar(p, pos, size, col, ang = 0.0):
	var b = BoxMesh.new()
	b.size = size
	var m = T._mesh(p, b, col, false)
	m.position = pos
	m.rotation.z = ang
	return m

func gem(p, pos, r, h, col):
	var m = CylinderMesh.new()
	m.height = h
	m.radial_segments = 4
	m.top_radius = 0
	m.bottom_radius = r * 0.6
	var a = T._mesh(p, m, col, false)
	a.position = pos
	return a

static var star_mesh

func spark(p, pos, r, col):
	if not star_mesh:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 4:
			var tip = U.rotated(Z, j * PI / 2)
			var edge = X.rotated(Z, j * PI / 2) * 0.2
			for side in [-1, 1]:
				st.add_vertex(tip)
				st.add_vertex(edge * side)
				st.add_vertex(Vector3.ZERO)
		star_mesh = st.commit()
	var a = T._mesh(p, star_mesh, col, false)
	a.position = pos
	a.scale = Vector3.ONE * r
	return a

func sword(p, x):
	var a = group(p)
	a.position.x = x
	bar(a, U * 0.45, Vector3(0.085, 0.9, 0.04), Color("ffd24a"))
	bar(a, U * 0.45, Vector3(0.025, 0.9, 0.05), Color.WHITE)
	gem(a, U * 0.99, 0.09, 0.19, Color("fff1b0"))
	bar(a, Vector3.ZERO, Vector3(0.44, 0.06, 0.07), Color("ffaa13"))
	for s in [-1, 1]: bar(a, Vector3(s * 0.21, 0.05, 0), Vector3(0.045, 0.16, 0.05), Color("ffb118"), - s * 0.6)
	bar(a, - U * 0.13, Vector3(0.05, 0.24, 0.05), Color("bc6323"))
	spark(a, - U * 0.27, 0.086, Color("ffe486"))
	return a

func signet(p, id):
	var q = QuadMesh.new()
	var badge = R.badge(id)
	if not badge: return group(p)
	q.size = Vector2(0.59, 0.59 / badge.get_size().aspect())
	var m = T._mesh(p, q, Color.WHITE, false)
	m.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.material_override.billboard_keep_scale = true
	m.material_override.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.material_override.albedo_texture = badge
	m.material_override.render_priority = 3
	return m


const RANKS = ["", "skull_knight", "eternal", "mythic", "godslayer"]

func cast(n):
	var id = RANKS[n]
	var col = R.colour(id)
	var fx = group(self)
	var face = group(fx)
	face.rotation.y = face_yaw
	var mark = signet(fx, id)
	T._billow(fx, 18 + n * 5, col.darkened(0.36), U * 0.09, 2, 0.59, 1.4, true)
	T._sparks(fx, 22 + 6 * n, col, 0.85, 1.5, 0.047, 1.05)
	var base = T._ring(fx, 1.2, 0.035, col)
	var shapes = []
	var ribbons = []
	var halo = group(face)
	halo.position = Vector3(0, 1.28, 0.54)
	if n == 1:
		for side in [-1, 1]:
			for j in 2: shapes.append(sword(halo, side * (1.15 + j * 0.27)))
	elif n == 2:
		for i in 24:
			shapes.append(spark(halo, Vector3.ZERO, 0.06 + 0.08 * (i % 4) / 3.0, Color("f93999").lerp(Color("ffe8f6"), i % 3 * 0.4)))
		for side in [-1, 1]:
			var r = T._ring(halo, 1.29, 0.022, Color(1.0, 0.22, 0.59, 0.58), 0)
			r.rotation.x = 0.52
			r.rotation.z = side * 0.56
			ribbons.append(r)
	elif n == 3:
		for i in 16:
			var color = Color("9e5afe").lerp(Color("38c9ff"), (i % 4) / 3.0)
			var a = group(halo)
			for side in [-1, 1]:
				var crystal = gem(a, U * side * 0.19, 0.17, 0.39, color)
				crystal.rotation.z = PI if side < 0 else 0
				bar(a, U * side * 0.13, Vector3(0.018, 0.26, 0.02), Color.WHITE)
			shapes.append(a)
		for i in 3:
			var r = T._ring(halo, 1.34, 0.034, Color.from_hsv(0.52 + 0.13 * i, 0.75, 0.9), 0)
			r.position.z = 0.54
			ribbons.append(r)
	else:
		for i in 36:
			var a = group(halo)
			gem(a, U * 1.2, 0.15 if i % 3 == 0 else 0.068, 0.98 if i % 3 == 0 else 0.65, Color("ffd352") if i % 2 == 0 else Color("ff9133"))
			bar(a, U * 1.06, Vector3(0.026, 0.55, 0.03), Color("fffac9"))
			if i % 3 == 0: spark(a, U * 1.63, 0.072, Color("fff3a2"))
			shapes.append(a)
		for i in 3:
			var r = T._ring(halo, 0.71 + i * 0.09, 0.023, Color(1.0, 0.63, 0.09, 0.52), 0)
			r.rotation.x = PI / 2
			ribbons.append(r)
		for i in 32:
			var d = i * TAU / 32
			spark(halo, Vector3(sin(d), cos(d), -0.12) * 0.8, 0.058, Color.from_hsv(i / 32.0, 0.8, 1))
		for side in [-1, 1]:
			for j in 5:
				var plume = T._billow(fx, 10, Color("ff9c26").lerp(Color("fff1b0"), j * 0.2), U, 0.52, 0.4, 0.62)
				plume.one_shot = false
				plume.explosiveness = 0
				plume.create_tween().tween_method( func(t):
					plume.position = RIGHT * side * (1.5 - j * 0.19) * sin(PI * t) + U * (0.12 + (0.98 - j * 0.22) * sin(PI * t))
					if t > 0.8: plume.emitting = false, 0.0, 1.0, 1.8)
	if n == 2:
		for s in [-1, 1]:
			T._at(fx, 0.71, func(): flash(fx, Vector3(s * 0.14, 1.76, -0.21), Color("ff70be"), 8, 0.3))
	if n == 3:
		for j in 3:
			T._at(fx, 0.63 + 0.23 * j, func(): flash(fx, Vector3(-0.68 + j * 0.7, 0.98, -0.15), Color("6ee6ff"), 8, 0.4))
	if n == 4:
		T._at(fx, 0.91, func():
			T._pulse(fx, Color("fff1ab"), 0.41, 4.1, 0.55, 0.018)
			flash(fx, Vector3(0, 1.54, -0.19), Color("ffbc31"), 34, 1.75))
		T._at(fx, 1.61, func():
			for s in [-1, 1]: flash(fx, Vector3(0.49 * s, 1.92, -0.06), Color("ffe68d"), 18, 0.69))
	if n == 1:
		T._at(fx, 0.955, func():
			T._burst(fx, 75, Color("ffd244"), U * 1.12 - BACK * 0.58, 3.0, 0.068, -4)
			T._pulse(fx, col, 0.34, 4.2, 0.42, 0.024)
			flash(fx, Vector3(0, 1.24, -0.76), Color("ffbf32"), 24, 0.82))
	fx.create_tween().tween_method( func(t):
		var open = smoothstep(0, 0.42, t) * (1.0 - smoothstep(0.74, 1, t))
		var k = maxf(0.001, open)
		mark.visible = t > 0.01
		mark.position = U * (2.22 + 0.43 * t)
		mark.scale = Vector3.ONE * k
		halo.scale = Vector3.ONE * k
		base.scale = Vector3(k, 0.25, k)
		if n == 1:
			for i in shapes.size():
				var side = -1 if i < 2 else 1
				shapes[i].scale = Vector3.ONE * 0.56
				shapes[i].rotation.z = - side * (0.22 + 0.42 * (i % 2) + 0.26 * (1 - open))
				shapes[i].position.y = -0.25 - 0.45 * (i % 2) - 0.5 * (1 - open) + 0.08 * sin(t * 8 + i)
		elif n == 2:
			for i in shapes.size():
				var d = TAU * i / 24 + t * 2.2
				var r = 1.02 + 0.36 * sin(5 * d + t * 4)
				shapes[i].position = Vector3(cos(d), sin(d), 0) * r
				shapes[i].scale = Vector3.ONE * (0.06 + 0.08 * (i % 4) / 3.0) * (0.68 + 0.32 * sin(12 * t + i))
			for i in 2: ribbons[i].rotation.x = 0.58 + 0.27 * cos(t * 6 + i)
		elif n == 3:
			for i in 16:
				var d = TAU * i / 16 + 0.65 * t
				var r = 1.22 + 0.16 * sin(3 * d + 4 * t)
				shapes[i].position = Vector3(cos(d), sin(d), 0) * r
				shapes[i].basis = Basis(Vector3.BACK, d - PI / 2) * Basis(Vector3.UP, t * 6 + i)
			for i in 3:
				ribbons[i].rotation = Vector3(0.48 + 0.22 * sin(t * 6 + i), 0.0, i * PI / 3 + t * 0.9)
		else:
			for i in 36: shapes[i].rotation.z = TAU * i / 36 + t * 0.7
			halo.rotation.z = t * 0.24, 0.0, 1.0, 1.8)
	T._at(fx, 1.52, func(): T._burst(fx, 18 + n * 12, col, U * 1.6, 1.15 + 0.28 * n, 0.052, -2.7))

func land(n):
	var fx = group(self)
	var col = R.colour(RANKS[n])
	T._billow(fx, 22 + 4 * n, col.darkened(0.3), U * 0.11, 2.6, 0.62, 0.95, true)
	T._pulse(fx, col, 0.3, 4.2, 0.5)
	T._burst(fx, 22 + n * 8, col, U * 0.24, 1.7, 0.055, -2.6)
	if n >= 3: T._pulse(fx, Color.WHITE, 0.23, 6.2, 0.73)

var kit
var blade
var shield
var props = []
var rays = []
const X = Vector3.RIGHT
const Z = Vector3.BACK

func pivot(p, b):
	return Transform3D(b, p - b * p)

func joint(a, b, p, q):
	var r = Basis(Quaternion((b - a).normalized(), (q - p).normalized()))
	return Transform3D(r, p - r * a)

func build(n):
	kit = group(self)
	if n == 1:
		blade = sword(kit, 0)
		shield = group(kit)
		for j in 3:
			var m = CylinderMesh.new()
			m.radial_segments = 8
			m.top_radius = 0.345 - j * 0.033
			m.bottom_radius = m.top_radius
			m.height = 0.046
			var plate = T._mesh(shield, m, [Color("ffcd43"), Color("ffcd43"), Color("28223d")][j], false)
			plate.rotation.x = PI / 2
			plate.position.z = j * 0.04 + 0.08
		var badge = signet(shield, "skull_knight")
		badge.position.z = 0.22
		badge.scale = Vector3.ONE * 0.66
	if n == 2:
		for j in 2:
			var aura = group(kit)
			props.append(aura)
			spark(aura, Vector3.ZERO, 0.125, Color("fff8e8"))
			var r = T._ring(aura, 0.108, 0.015, Color("ff39a2"), 0)
			r.rotation.x = PI / 2
	if n == 3:
		var pillow = group(kit)
		var shades = group(kit)
		for s in [-1, 1]:
			bar(shades, Vector3(0.057 * s, 0, 0), Vector3(0.102, 0.061, 0.024), Color("090526"))
			bar(shades, Vector3(0.057 * s, 0, 0.017), Vector3(0.016, 0.043, 0.005), Color("75d9fa"), -0.5)
		bar(shades, U * 0.025, Vector3(0.25, 0.018, 0.026), Color("290d46"))
		props.append(pillow)
		props.append(shades)
		for j in 9:
			var q = SphereMesh.new()
			q.radius = 0.21
			q.height = 0.42
			q.radial_segments = 8
			q.rings = 4
			var ball = T._mesh(pillow, q, Color("673597").lerp(Color("77d3ff"), j / 10.0), false)
			ball.position = Vector3((j - 4) * 0.18, 0.03 * sin(j * 6.0), 0)
			ball.scale = Vector3(1.12, 0.54 + 0.15 * cos(j * 3.0), 1)
			var puff = T._billow(pillow, 5, Color(0.55, 0.35, 1, 0.43), ball.position, 0.38, 0.47, 0.7)
			puff.one_shot = false
			puff.explosiveness = 0.0
			puff.local_coords = true
	if n == 4:
		for side in [-1, 1]:
			var chain = group(kit)
			props.append(chain)
			for j in 12:
				var ring = T._ring(chain, 0.088 if j == 0 else 0.052, 0.032 if j == 0 else 0.016, Color("ffb738"), 0)
				ring.material_override.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
				ring.scale = Vector3(1, 1, 1.65) if j else Vector3.ONE
			var ray = group(kit)
			rays.append(ray)
			for j in 3:
				var rod = bar(ray, U * 0.5, Vector3([0.135, 0.055, 0.022][j], 1, 0.014), [Color(1, 0.18, 0.04, 0.39), Color("ff601c"), Color.WHITE][j])
				rod.material_override.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			spark(ray, Vector3.ZERO, 0.084, Color.WHITE)



func pose(n, t, bake = false):
	var a = smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(1.0, 1.34, t))
	var power = smoothstep(0.19, 0.6, t) * (1.0 - smoothstep(0.92, 1.25, t))
	var strike = smoothstep(0.39, 0.54, t) * (1 - smoothstep(0.59, 0.95, t))
	var rise = [0, 0.03, 0.29, 0.43, 0.37][n] * a
	var angle = [0, 0.08 * strike, 0, 1.36 * a, 0][n]
	var base = pivot(U * 0.86, Basis(Z, angle))
	base.origin += U * rise
	var head = base * pivot(U * 1.32, Basis(X, [-0.1, 0.2 * strike, 0.24 * a, 0.0, -0.96 * power][n]))
	if n == 3: head = base * pivot(U * 1.32, Basis(Z, -0.88 * a) * Basis(X, -0.2 * a))
	var bones = [base, head] if bake else []
	for side in [-1, 1]:
		var shoulder = Vector3(side * 0.19, 1.235, 0.0)
		var elbow = Vector3(side * 0.21, 1.025, 0.0)
		var hand = Vector3(side * 0.245, 0.755, 0.0)
		var target = hand
		var pole = Vector3(side * 0.55, -0.6, -0.15)
		if n == 1:
			target = Vector3(-0.6 + 0.46 * strike, 1.38 - 0.32 * strike, 0.16 + 0.44 * strike) if side < 0 else Vector3(0.44 - 0.26 * strike, 1.01, 0.31)
		elif n == 2:
			target = Vector3(side * 0.14, 1.47, 0.07)
			pole = Vector3(side * 0.9, -0.8, 0.25)
		elif n == 3:
			target = Vector3(-0.18, 1.34, 0.01) if side < 0 else Vector3(0.11, 0.97, 0.21)
			pole = Vector3(side, 0.65 if side < 0 else -0.6, 0.0)
		else:
			target = Vector3(side * (0.56 - 0.055 * power), 1.48 + 0.09 * power, 0.04)
			pole = Vector3(side, -1, 0.0)
		var h = hand.lerp(target, a)
		if bake:
			var axis = (h - shoulder).normalized()
			var e = shoulder.lerp(h, 0.45) + pole.slide(axis).normalized() * sqrt(max(0.0, 0.24 * 0.24 - 0.25 * shoulder.distance_squared_to(h))) * a
			bones.append(base * joint(shoulder, elbow, shoulder, e))
			bones.append(base * joint(elbow, hand, e, h))
			continue
		var pt = base * h
		var i = 0 if side < 0 else 1
		if n == 1:
			if i == 0:
				blade.rotation.z = 0.62 * a - 1.8 * strike
				blade.position = pt + blade.basis.y * 0.095 + Z * 0.16
				blade.scale = Vector3.ONE * max(0.001, 0.84 * a)
			else:
				shield.position = pt + Z * 0.13
				shield.scale = Vector3.ONE * max(0.001, a)
		if n == 2:
			props[i].position = pt + Z * 0.075
			props[i].scale = Vector3.ONE * max(0.001, power * (0.56 + 0.19 * sin(28 * t)))
		if n == 3 and i == 0:
			props[1].transform = head * Transform3D(Basis.IDENTITY, Vector3(0, 1.44, 0.188))
			props[1].scale = Vector3.ONE * max(0.001, power)
			props[0].position = Vector3(0, 0.93, -0.12)
			props[0].scale = Vector3.ONE * max(0.001, a)
		if n == 4:
			var v = Vector3(side * 0.86, 0.55, 0.0).normalized()
			var chain = props[i]
			chain.position = pt
			chain.scale = Vector3.ONE * max(0.001, a * (1.0 - smoothstep(0.92, 1.02, t)))
			for j in chain.get_child_count():
				var link = chain.get_child(j)
				link.position = v * j * 0.127 + Vector3(side * maxf(0, t - 0.88) * 3.8, 0, 0) * minf(j, 1)
				link.position.y -= 0.06 * sin(j * 0.28) * (1 - power)
				link.basis = Basis(Z, - side * 0.85) * Basis(U, 0.82 if j % 2 else 0) * Basis(X, PI / 2 if j else 0).scaled(Vector3(1, 1.55 if j else 1, 1))
			var ray = rays[i]
			ray.position = head * Vector3(side * 0.068, 1.414, 0.175)
			var dir = Vector3(side * (0.34 + 0.18 * power), 1.0, 0.17).normalized()
			var fire = smoothstep(0.4, 0.61, t) * (1.0 - smoothstep(0.88, 1.0, t))
			ray.basis = Basis(Quaternion(U, dir)) * Basis.from_scale(Vector3(1, 2.15, 1) * max(0.001, fire))
	if not bake: return []
	for side in [-1, 1]:
		var hip = Vector3(0.07 * side, 0.77, 0)
		var knee = Vector3(0.07 * side, 0.4, 0)
		var thigh = base * pivot(hip, Basis(Z, side * a * (0.12 if n != 3 else 0.06)) * Basis(X, (-0.4 if n == 3 and side == 1 else -0.17) * a))
		if n == 3 and side > 0: thigh = base * pivot(hip, Basis(Z, 1.13 * a))
		var shin = thigh * pivot(knee, Basis(X, (0.6 if n == 3 and side == 1 else 0.31) * a))
		if n == 3 and side > 0: shin = thigh * pivot(knee, Basis(Z, -1.99 * a))
		bones.append(thigh)
		bones.append(shin)
	return bones


func flash(parent, pt, col, count, radius):
	var pivot_node = group(parent)
	pivot_node.rotation.y = face_yaw
	pivot_node.position = pivot_node.basis * pt
	var sparks = []
	for i in count:
		var ang = i * TAU / count + randf_range(-0.1, 0.1)
		var streak = bar(pivot_node, Vector3.ZERO, Vector3(0.016, 0.23, 0.013), col if i % 3 else Color.WHITE, ang)
		sparks.append(streak)
	pivot_node.create_tween().tween_method( func(t):
		for i in count:
			var b = sparks[i]
			b.position = b.basis.y.normalized() * radius * (0.68 + 0.3 * sin(i * 7.0)) * (1 - pow(1 - t, 3)) - U * 0.16 * t * t
			b.scale = Vector3.ONE * max(0.001, 1.0 - t), 0.0, 1.0, 0.43)
	T._at(pivot_node, 0.45, pivot_node.queue_free)

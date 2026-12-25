extends RefCounted




const FX: = preload("res://fx.gd")
const VisualTweens: = preload("res://visual_tweens.gd")
const LEAN_RADIANS: = 0.95
const EGG_SIZE: = Vector3(1.15, 1.15, 1.15)

static func handle(host: Node, e: Array) -> void :
	match str(e[1]):
		"lean":
			_lean(host, int(e[2]), float(e[3]) / 1000.0, float(e[4]) / 1000.0 if e.size() > 4 else 0.6)
		"egg":
			_egg(host, int(e[2]), float(e[3]), float(e[4]), int(e[5]), float(e[6]) / 1000.0)
		"squawk":
			_squawk(host, int(e[2]))


static func _lean(host: Node, key: int, seconds: float, stand_seconds: = 0.6) -> void :
	if not host.npcs.has(key):
		return
	var visual: Node3D = host.npcs[key]["visual"]
	var tw: = visual.create_tween()
	tw.set_trans(Tween.TRANS_SINE)
	if seconds > 0.0:
		tw.set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(visual, "rotation:x", LEAN_RADIANS, seconds)
	else:
		tw.set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(visual, "rotation:x", 0.0, maxf(stand_seconds, 0.2))


static var _egg_mesh: ArrayMesh
static var _egg_mat: StandardMaterial3D



static func _egg_shape() -> ArrayMesh:
	if _egg_mesh != null:
		return _egg_mesh
	var rings: = 18
	var sides: = 20
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for i in range(rings + 1):
		var th: = PI * float(i) / rings
		var y: = - cos(th) * 0.5
		var r: = sin(th) * 0.38 * (1.0 - 0.22 * cos(th))
		pts.append([y, r])
	for i in range(rings):
		for j in range(sides):
			var a0: = TAU * float(j) / sides
			var a1: = TAU * float(j + 1) / sides
			var p00: = Vector3(cos(a0) * pts[i][1], pts[i][0], sin(a0) * pts[i][1])
			var p01: = Vector3(cos(a1) * pts[i][1], pts[i][0], sin(a1) * pts[i][1])
			var p10: = Vector3(cos(a0) * pts[i + 1][1], pts[i + 1][0], sin(a0) * pts[i + 1][1])
			var p11: = Vector3(cos(a1) * pts[i + 1][1], pts[i + 1][0], sin(a1) * pts[i + 1][1])
			var u0: = float(j) / sides
			var u1: = float(j + 1) / sides
			var v0: = float(i) / rings
			var v1: = float(i + 1) / rings
			for t in [[p00, u0, v0], [p10, u0, v1], [p01, u1, v0], [p01, u1, v0], [p10, u0, v1], [p11, u1, v1]]:
				st.set_uv(Vector2(t[1], t[2]))
				st.add_vertex(t[0])
	st.generate_normals()
	_egg_mesh = st.commit()
	return _egg_mesh



static func _egg_material() -> StandardMaterial3D:
	if _egg_mat != null:
		return _egg_mat
	var img: = Image.create(64, 64, false, Image.FORMAT_RGB8)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 2026
	for y in range(64):
		for x in range(64):
			var shade: = 0.93 + 0.07 * sin(float(y) / 64.0 * PI)
			img.set_pixel(x, y, Color(0.96, 0.89, 0.74) * shade)
	for i in range(110):
		var sx: = rng.randi_range(0, 63)
		var sy: = rng.randi_range(4, 59)
		var dark: = Color(0.52, 0.34, 0.2) if rng.randf() < 0.6 else Color(0.68, 0.5, 0.32)
		img.set_pixel(sx, sy, dark)
		if rng.randf() < 0.4:
			img.set_pixel((sx + 1) % 64, sy, dark)
	_egg_mat = StandardMaterial3D.new()
	_egg_mat.albedo_texture = ImageTexture.create_from_image(img)
	_egg_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_egg_mat.roughness = 0.55
	_egg_mat.metallic_specular = 0.6
	return _egg_mat


static func _egg(host: Node, key: int, fx: float, fy: float, slot: int, seconds: float) -> void :
	var from: Vector3 = host._ground(fx, fy) + Vector3(0, 0.9, 0)
	var mesh: = MeshInstance3D.new()
	mesh.mesh = _egg_shape()
	mesh.scale = EGG_SIZE
	mesh.material_override = _egg_material()
	host.projectiles.add_child(mesh)
	mesh.global_position = from
	var follow: Callable = host._native_player_target(slot, 1.0)
	var driver: = Node.new()
	driver.set_script(preload("res://evil_chicken_egg.gd"))
	mesh.add_child(driver)
	driver.setup(mesh, from, follow, seconds)


static func _squawk(host: Node, key: int) -> void :
	if not host.npcs.has(key) or host.sfx == null:
		return
	var at: Vector3 = (host.npcs[key]["node"] as Node3D).global_position
	host._npc_anim(key, "atk")

	host.sfx.play_seq(55, at, PackedInt32Array([0]), 0.55)

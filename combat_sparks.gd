extends Node3D

const VisualTweens: = preload("res://visual_tweens.gd")
const SHADER: = preload("res://combat_sparks.gdshader")
const LIFE: = 0.22
var instances: = MultiMesh.new()
var geometry: = MultiMeshInstance3D.new()
var material: = ShaderMaterial.new()
var transforms: Array[Transform3D] = []
var custom: Array[Color] = []
var colors: Array[Color] = []
var free_slots: Array[int] = []
var bursts: Array = []
var clock: = 0.0
var clock_tween: Tween
var elapsed_mode: = true
var emitted: = 0

static func supports(parent: Node) -> bool:
	if not parent is Node3D or not parent.is_inside_tree(): return false

	if parent.get_viewport().use_taa or parent.get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2: return false
	if parent is Node3D and parent.global_basis != Basis.IDENTITY: return false
	var cursor: = parent
	while cursor != parent.get_viewport():
		if cursor.process_mode not in [Node.PROCESS_MODE_INHERIT, Node.PROCESS_MODE_PAUSABLE]: return false
		cursor = cursor.get_parent()
		if cursor == null: return false
	return true

static func for_parent(parent: Node, mesh: Mesh, color: Color) -> Node:
	var viewport: = parent.get_viewport()
	var renderer: = viewport.get_node_or_null("CombatHitSparks")
	if renderer == null:
		renderer = load("res://combat_sparks.gd").new()
		renderer.name = "CombatHitSparks"
		viewport.add_child(renderer)
		renderer.setup(mesh, color)
	return renderer

func setup(mesh: Mesh, color: Color) -> void :
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_custom_data = true
	instances.use_colors = true
	instances.mesh = mesh
	geometry.multimesh = instances
	material.shader = SHADER
	material.set_shader_parameter("spark_color", color)
	geometry.material_override = material
	geometry.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(geometry)
	geometry.hide()
	grow(1024)
	start_clock()

func start_clock() -> void :
	if clock_tween != null and clock_tween.is_valid(): clock_tween.kill()
	elapsed_mode = VisualTweens.enabled
	clock_tween = VisualTweens.create(self)
	clock_tween.tween_method(advance, clock, 100000000.0, 100000000.0 - clock)

func grow(capacity: int) -> void :
	var previous: = transforms.size()
	transforms.resize(capacity)
	custom.resize(capacity)
	colors.resize(capacity)
	for index in range(previous, capacity):
		transforms[index] = Transform3D.IDENTITY
		custom[index] = Color(0, 0, 0, -1)
		colors[index] = Color.WHITE
		free_slots.append(index)
	instances.instance_count = capacity
	for index in capacity:
		instances.set_instance_transform(index, transforms[index])
		instances.set_instance_custom_data(index, custom[index])
		instances.set_instance_color(index, colors[index])

func burst(parent: Node, at: Vector3, rng: RandomNumberGenerator) -> void :
	if elapsed_mode != VisualTweens.enabled: start_clock()
	if free_slots.size() < 7: grow(maxi(1024, transforms.size() * 2))
	var slots: = PackedInt32Array()
	var visible: bool = parent.is_visible_in_tree()
	for index in 7:
		var direction: = Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.2), rng.randf_range(-1, 1)).normalized()
		var distance: = rng.randf_range(0.5, 1.1)
		var slot: int = free_slots.pop_back()

		transforms[slot] = Transform3D(Basis.looking_at((at + direction) - at, Vector3.UP), at)
		var endpoint: = at + direction * distance
		custom[slot] = Color(endpoint.x, endpoint.y, endpoint.z, clock)
		instances.set_instance_transform(slot, transforms[slot])
		instances.set_instance_custom_data(slot, custom[slot])
		colors[slot] = Color(1, 1, 1, 1 if visible else 0)
		instances.set_instance_color(slot, colors[slot])
		slots.append(slot)
	bursts.append({"parent": weakref(parent), "at": at, "born": clock, "expires": clock + LIFE, "slots": slots, "visible": visible})
	emitted += 1


	if visible:
		var box: = AABB(at - Vector3.ONE * 1.4, Vector3.ONE * 2.8)
		instances.custom_aabb = instances.custom_aabb.merge(box) if geometry.visible else box
		geometry.show()

func advance(value: float) -> void :
	var delta: = value - clock
	clock = value
	material.set_shader_parameter("spark_clock", clock)
	for index in range(bursts.size() - 1, -1, -1):
		var record: Dictionary = bursts[index]
		var parent = record.parent.get_ref()
		if parent != null and not parent.can_process():
			record.born += delta
			record.expires += delta
			for slot in record.slots:
				custom[slot].a = record.born
				instances.set_instance_custom_data(slot, custom[slot])
		if parent == null or clock >= float(record.expires):
			for slot in record.slots:
				custom[slot].a = -1.0
				instances.set_instance_custom_data(slot, custom[slot])
				free_slots.append(slot)
			bursts.remove_at(index)
			continue
		var visible: bool = parent.is_visible_in_tree()
		if visible != bool(record.visible):
			record.visible = visible
			for slot in record.slots:
				colors[slot] = Color(1, 1, 1, 1 if visible else 0)
				instances.set_instance_color(slot, colors[slot])
	update_bounds()

func update_bounds() -> void :
	var bounds: = AABB()
	var any: = false
	for record in bursts:
		if not record.visible: continue
		var box: = AABB(record.at - Vector3.ONE * 1.4, Vector3.ONE * 2.8)
		bounds = bounds.merge(box) if any else box
		any = true
	instances.custom_aabb = bounds
	geometry.visible = any

extends Node


static var enabled: = true
static var deduplicate_materials: = true
var buffer: Node
var materials: = {}
var bindings: = {}
var states: = {}
var sources: = {}
var shader: Shader
var active_instances: = 0
var vertex_colours: = {}
var colour_remaps: = {}

func _ready() -> void :
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		RenderingServer.frame_pre_draw.connect(flush)

func restore(mesh: Variant) -> void :
	if is_instance_valid(mesh) and bindings.has(mesh) and mesh.material_override == bindings[mesh]:
		mesh.material_override = null
		mesh.set_instance_shader_parameter("pose_slot", null)
	bindings.erase(mesh)

func _exit_tree() -> void :
	for mesh in bindings.keys(): restore(mesh)

func flush() -> void :
	var present: = {}
	var on: = enabled and RenderingServer.get_current_rendering_method() == "forward_plus"
	for owner in buffer.owners.values():
		var actor = owner.get_ref()
		if actor == null: continue
		var id: int = actor.get_instance_id()
		present[id] = true
		var plain: bool = on and actor._pose_via_buffer and actor._mount == null and actor._npc_form == null and not actor._legs_shown and actor._cape_w <= 0.0 and actor._tint.a == 0.0 and actor._flash_left <= 0.0 and actor._hint_glow == 0.0 and actor._guide_glow == Color(0, 0, 0, 0)
		var stamp: = [plain, actor._equipment_revision, actor._look_key, actor._pose_slot, deduplicate_materials]
		if states.get(id, []) == stamp: continue
		for mesh in sources.get(id, []): restore(mesh)
		sources[id] = []
		states[id] = stamp
		if not plain: continue
		for slot in actor.attachments:
			if not slot is int or slot == actor.HEAD_SLOT or slot == actor.GatherTools.WEAPON_SLOT: continue
			var mesh: MeshInstance3D = actor.attachments[slot]
			if mesh.mesh == null or mesh.mesh.get_surface_count() != 1 or mesh.get_child_count() > 0 or mesh.material_override != null: continue
			var mat: = mesh.get_surface_override_material(0) as ShaderMaterial
			if mat == null or mat.shader != actor._shader() or mat.next_pass != null: continue
			if shader == null:
				shader = Shader.new()
				shader.code = mat.shader.code.replace("uniform int pose_slot = -1;", "instance uniform int pose_slot : instance_index(1) = -1;").replace("instance uniform float actor_floor_y = -1.0e9;", "instance uniform float actor_floor_y : instance_index(0) = -1.0e9;")
			var key: = equivalent_key(mesh, mat) if deduplicate_materials else [mesh.mesh, actor._look_key]
			if not materials.has(key):
				var shared: = ShaderMaterial.new()
				shared.shader = shader
				shared.render_priority = mat.render_priority
				for uniform in mat.shader.get_shader_uniform_list():
					if uniform.name == "pose_slot": continue
					var value = mat.get_shader_parameter(uniform.name)
					if deduplicate_materials and uniform.name in ["pose_a", "pose_b"]: value = Vector4.ZERO
					if value != null: shared.set_shader_parameter(uniform.name, value)
				shared.set_shader_parameter("pose_buffer", buffer.texture)
				shared.set_shader_parameter("hit_flash", Vector3.ZERO)
				shared.set_shader_parameter("tint", Color(0, 0, 0, 0))
				if materials.size() >= 512: materials.erase(materials.keys()[0])
				materials[key] = shared
			mesh.material_override = materials[key]
			mesh.set_instance_shader_parameter("pose_slot", actor._pose_slot)
			bindings[mesh] = materials[key]
			sources[id].append(mesh)
	for id in states.keys():
		if not present.has(id):
			for mesh in sources[id]: restore(mesh)
			sources.erase(id)
			states.erase(id)
	active_instances = bindings.size()



func equivalent_key(mesh: MeshInstance3D, material: ShaderMaterial) -> Array:
	var mapped: = effective_colours(mesh.mesh, material)
	var canonical: = not mapped.is_empty()
	var signature: Array = [mesh.mesh, material.shader, material.render_priority, canonical, mapped]
	for uniform in material.shader.get_shader_uniform_list():
		if canonical and uniform.name in ["recolor", "re_from", "re_to"]: continue
		if uniform.name in ["pose_slot", "actor_floor_y", "pose_a", "pose_b", "pose_buffer", "hit_flash", "tint"]: continue
		var value = material.get_shader_parameter(uniform.name)
		if value is Array or value is Dictionary: value = value.duplicate(true)
		signature.append(value)
	return signature



func effective_colours(mesh: Mesh, material: ShaderMaterial) -> PackedVector3Array:
	if not vertex_colours.has(mesh):
		var unique: = {}
		var colours = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not colours is PackedColorArray: return PackedVector3Array()
		for colour in colours: unique[Vector3(colour.r, colour.g, colour.b)] = true
		if vertex_colours.size() >= 512: vertex_colours.erase(vertex_colours.keys()[0])
		vertex_colours[mesh] = PackedVector3Array(unique.keys())
	var original: PackedVector3Array = vertex_colours[mesh]
	if not material.get_shader_parameter("recolor"): return original
	var from = material.get_shader_parameter("re_from")
	var to = material.get_shader_parameter("re_to")
	if not from is PackedVector3Array or not to is PackedVector3Array or from.size() < 7 or to.size() < 7: return PackedVector3Array()
	var key: = [mesh, from, to]
	if colour_remaps.has(key): return colour_remaps[key]
	if colour_remaps.size() >= 4096: colour_remaps.erase(colour_remaps.keys()[0])
	var result: = original.duplicate()
	for index in original.size():
		for remap in 7:
			var delta: Vector3 = (original[index] - from[remap]).abs()
			if absf(delta.x - 0.006) < 1e-05 or absf(delta.y - 0.006) < 1e-05 or absf(delta.z - 0.006) < 1e-05:
				colour_remaps[key] = PackedVector3Array()
				return PackedVector3Array()
			if delta.x < 0.006 and delta.y < 0.006 and delta.z < 0.006:
				result[index] = to[remap]
				break
	colour_remaps[key] = result
	return result

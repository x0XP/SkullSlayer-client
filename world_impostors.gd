extends RefCounted


static var enabled: = true

static func prepare(roots: Dictionary) -> void :
	if not enabled or not roots.has(0) or DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() == "gl_compatibility": return
	for source: MeshInstance3D in roots[0].find_children("objects_*", "MeshInstance3D", true, false):
		if source.mesh == null or source.mesh.get_surface_count() != 1: continue
		if source.mesh.surface_get_array_len(0) < 6000: continue
		var arrays: = source.mesh.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		if colors.is_empty(): continue
		var opaque: = true
		for color in colors:
			if color.a < 0.6:
				opaque = false
				break
		if opaque:
			source.set_meta("world_impostor_candidate", true)

static func attach(root: Node3D) -> Node3D:
	if not enabled or DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() == "gl_compatibility": return null
	var sources: Array = []
	for source in root.find_children("objects_*", "MeshInstance3D", true, false):
		if not source.has_meta("world_impostor_candidate") or source.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: continue
		var material: = source.get_active_material(0) as ShaderMaterial
		if material != null and material.shader != null and material.shader.code == preload("res://world_fx.gd").object_material().shader.code:
			sources.append(source)
	return preload("res://scenery_impostors.gd").attach_sources(root, sources, true) if not sources.is_empty() else null

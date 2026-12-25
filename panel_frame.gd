extends RefCounted




static func make(size: Vector2) -> Control:
	var frame: = Control.new()
	frame.name = "SidebarFrame"
	frame.size = size
	frame.z_index = 20
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer in [[0.0, Color(0.16, 0.14, 0.11)], [1.0, Color(0.47, 0.41, 0.31)]]:
		var p: = Panel.new()
		var sb: = StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.set_border_width_all(1)
		sb.border_color = layer[1]
		p.add_theme_stylebox_override("panel", sb)
		p.position = Vector2(layer[0], layer[0])
		p.size = size - Vector2(layer[0] * 2.0, layer[0] * 2.0)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(p)
	return frame



static func background(texture: Texture2D, size: Vector2) -> TextureRect:
	var bg: = TextureRect.new()
	bg.name = "SidebarBackground"
	var atlas: = AtlasTexture.new()
	atlas.atlas = texture
	bg.texture = atlas
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = size
	bg.z_index = -20
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bg


static func apply_layout(panel: Control) -> void :
	var split: bool = preload("res://tabs.gd").split_rows
	var bg: = panel.get_node("SidebarBackground") as TextureRect
	var atlas: = bg.texture as AtlasTexture
	if atlas.atlas != null:
		var inset: = Vector2(8, 8) if split else Vector2.ZERO
		atlas.region = Rect2(inset, atlas.atlas.get_size() - inset * 2.0)
	var frame: = panel.get_node("SidebarFrame") as Control
	var glass: bool = preload("res://polished_ui.gd").glass
	frame.visible = not split and not glass
	frame.z_index = -19

	bg.visible = not glass
	var twin: = panel.get_node_or_null("GlassPanel") as Control
	if twin == null and glass:
		twin = preload("res://polished_ui.gd").glass_panel(panel.size)
		twin.set_meta("glass_twin", true)
		twin.z_index = bg.z_index
		panel.add_child(twin)
		panel.move_child(twin, bg.get_index())
	if twin != null:
		twin.visible = glass

extends Control







const Mods: = preload("res://mods.gd")

var items_ui
var side: Node
var _tags: = {}
var _ghost: TextureRect
var _grid_dragging: = false
static var _tag_shader: Shader


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	_ghost = TextureRect.new()
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.modulate = Color(1, 1, 1, 0.5)
	_ghost.visible = false
	add_child(_ghost)


func _val(key: String) -> Variant:
	return side.settings.get(key, Mods.defaults().get(key)) if side != null else Mods.defaults().get(key)


func _slot_rect(slot: int) -> Rect2:
	var origin: = Vector2((items_ui.PANEL_SIZE.x - items_ui.SLOT.x * 4) / 2.0, 6.0)
	return Rect2(origin + Vector2((slot % 4) * items_ui.SLOT.x, (slot / 4) * items_ui.SLOT.y), items_ui.SLOT)




func _process(_delta: float) -> void :
	var dragging: bool = items_ui != null and items_ui._dragging and Mods.on(side, "mod_inventory_grid")
	if dragging or _grid_dragging or _ghost.visible:
		queue_redraw()
	_grid_dragging = dragging
	if not dragging:
		_ghost.visible = false
		return
	var target: int = items_ui._inv_slot_at(get_local_mouse_position())
	var from: int = items_ui._press_slot
	_ghost.visible = bool(_val("ig_item")) and target >= 0 and target != from and from >= 0
	if _ghost.visible:
		var icon: TextureRect = items_ui.inv_icons[from]
		_ghost.texture = icon.texture
		_ghost.size = icon.size
		_ghost.position = _slot_rect(target).position + (icon.position - _slot_rect(from).position)


func _draw() -> void :
	if items_ui == null:
		return
	if Mods.on(side, "mod_inventory_tags") and bool(_val("itag_underline")):
		for i in _tags:
			var pic: TextureRect = _tags[i]
			if pic.visible:
				var r: = Rect2(pic.position + Vector2(4, pic.size.y - 3), Vector2(pic.size.x - 8, 2))
				draw_rect(r, (pic.material as ShaderMaterial).get_shader_parameter("tint"))
	if not items_ui._dragging or not Mods.on(side, "mod_inventory_grid"):
		return
	var target: int = items_ui._inv_slot_at(get_local_mouse_position())
	var grid: = Color.from_string(str(_val("ig_grid_col")), Color(1, 1, 1, 45 / 255.0))
	var hl: = Color.from_string(str(_val("ig_hl_col")), Color(0, 1, 0, 45 / 255.0))
	for i in 28:
		var r: = _slot_rect(i).grow(-1.0)
		if i == target and bool(_val("ig_highlight")):
			draw_rect(r, hl)
		if bool(_val("ig_grid")):
			draw_rect(r, grid, false, 1.0)




func tag_of(id: int) -> String:
	var tags = _val("itag_items")
	return str(tags.get(str(id), "")) if tags is Dictionary else ""


func set_tag(id: int, colour: String) -> void :
	if side == null:
		return
	var tags: Dictionary = (_val("itag_items") as Dictionary).duplicate() if _val("itag_items") is Dictionary else {}
	if colour == "":
		tags.erase(str(id))
	else:
		tags[str(id)] = colour
	side.settings["itag_items"] = tags
	side._save_settings()
	refresh()



func menu_entry(id: int, name: String) -> Array:
	return ["Inventory tag", name, func(): items_ui._open_menu.call_deferred(_colour_menu(id, name))]


func _colour_menu(id: int, name: String) -> Array:
	var out: = []
	for c in Mods.COLOURS:
		var hex: String = c[1]
		out.append(["Tag " + c[0], name, func(): set_tag(id, hex)])
	if tag_of(id) != "":
		out.append(["Reset", name, func(): set_tag(id, "")])
	return out



func refresh() -> void :
	if items_ui == null:
		return
	var on: = Mods.on(side, "mod_inventory_tags")
	for i in 28:
		var id: int = int(items_ui.inv_items[i][0]) if i < items_ui.inv_items.size() else 0
		var hex: = tag_of(id) if on and id > 0 else ""
		var pic: TextureRect = _tags.get(i)
		if hex == "":
			if pic != null:
				pic.visible = false
			continue
		if pic == null:
			pic = TextureRect.new()
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mat: = ShaderMaterial.new()
			mat.shader = _shader()
			pic.material = mat
			add_child(pic)
			_tags[i] = pic
		var icon: TextureRect = items_ui.inv_icons[i]
		pic.texture = icon.texture
		pic.position = icon.position
		pic.size = icon.size
		pic.expand_mode = icon.expand_mode
		pic.stretch_mode = icon.stretch_mode
		pic.visible = true
		var mat: ShaderMaterial = pic.material
		mat.set_shader_parameter("tint", Color.from_string(hex, Color.RED))
		mat.set_shader_parameter("outline", bool(_val("itag_outline")))
		mat.set_shader_parameter("fill", float(int(_val("itag_fill_opacity"))) / 255.0 if bool(_val("itag_fill")) else 0.0)
	queue_redraw()



static func _shader() -> Shader:
	if _tag_shader == null:
		_tag_shader = Shader.new()
		_tag_shader.code = "shader_type canvas_item;\r\nuniform vec4 tint : source_color = vec4(1.0, 0.0, 0.0, 1.0);\r\nuniform bool outline = true;\r\nuniform float fill = 0.0;\r\nvoid fragment() {\r\n\tvec2 px = TEXTURE_PIXEL_SIZE;\r\n\tfloat a = texture(TEXTURE, UV).a;\r\n\tvec4 o = vec4(0.0);\r\n\tif (a > 0.5) {\r\n\t\to = vec4(tint.rgb, fill);\r\n\t} else if (outline) {\r\n\t\tfloat n = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),\r\n\t\t\tmax(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));\r\n\t\tif (n > 0.5) o = vec4(tint.rgb, 1.0);\r\n\t}\r\n\tCOLOR = o;\r\n}\r\n"

















	return _tag_shader

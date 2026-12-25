extends RefCounted


const UiFont: = preload("res://ui_font.gd")
const ORANGE: = Color8(255, 152, 31)
const FILL: = Color8(73, 64, 52)
const Layout: = preload("res://ui_layout.gd")
const US: = preload("res://ui_scale.gd")
const TITLE_STRIP: = 30.0



static var _sprites: = {}


static func sprite(name: String) -> Texture2D:
	if _sprites.has(name):
		return _sprites[name]
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name))
	var texture: = ImageTexture.create_from_image(img) if img != null else null
	_sprites[name] = texture
	return texture


static func tile(root: Control, name: String, rect: Rect2, region: = Rect2()) -> void :
	var tex: = sprite(name)
	if tex == null:
		return
	if region.has_area():
		var a: = AtlasTexture.new()
		a.atlas = tex
		a.region = region
		tex = a
	var t: = TextureRect.new()
	t.texture = tex
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = rect.position
	t.size = rect.size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(t)




static func button_style(colour: String) -> StyleBox:
	var P = load("res://polished_ui.gd")
	if P.glass:
		var g: StyleBoxFlat = P.glass_box()
		if colour == "red":
			g.bg_color = Color(0.42, 0.07, 0.05, maxf(g.bg_color.a, 0.7))
			g.border_color = Color("5a1a14", 0.9)
		g.set_content_margin_all(0)
		g.set_meta("classic_button", colour)
		return g
	var sb: = _tiles_style(colour)
	sb.set_meta("classic_button", colour)
	return sb


static func _tiles_style(colour: String) -> StyleBox:
	var img: = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	var parts: = ["nw", "nc", "ne", "cw", "cc", "ce", "sw", "sc", "se"]
	var at: = [Vector2i(0, 0), Vector2i(6, 0), Vector2i(18, 0), Vector2i(0, 6), Vector2i(6, 6), Vector2i(18, 6), 
		Vector2i(0, 18), Vector2i(6, 18), Vector2i(18, 18)]
	for i in parts.size():
		var p: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/miscgraphics_buttontile_%s_%s.png" % [parts[i], colour]))
		if p == null:
			var flat: = StyleBoxFlat.new()
			flat.bg_color = Color8(115, 27, 25) if colour == "red" else Color8(77, 77, 73)
			return flat
		p.convert(Image.FORMAT_RGBA8)
		img.blit_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), at[i])
	var sb: = StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(6)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.set_content_margin_all(0)
	return sb


static func label(text: String, rect: Rect2, colour: Color, font: = "p12", size: = 16) -> Label:
	var l: = Label.new()
	l.set_meta("no_pixel_aa", true)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var s: = LabelSettings.new()
	s.font = UiFont.get_font(font)
	s.font_size = size
	s.font_color = colour
	s.shadow_color = Color(0, 0, 0)
	s.shadow_offset = Vector2(1, 1)
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func frame(root: Control, dimensions: Vector2, caption: String, on_close: Callable, footer_y: float) -> Label:
	var first: = root.get_child_count()
	var back: = ColorRect.new()
	back.color = FILL
	back.size = dimensions
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)
	tile(root, "tradebacking", Rect2(Vector2(1, 1), dimensions - Vector2(1, 1)))
	tile(root, "steelborder_divider_0", Rect2(5, 29, dimensions.x - 10, 6), Rect2(0, 15, 36, 6))
	tile(root, "steelborder2_0", Rect2(5, footer_y, dimensions.x - 10, 6), Rect2(0, 15, 36, 6))
	tile(root, "steelborder2_0", Rect2(25, 0, dimensions.x - 50, 6), Rect2(0, 15, 36, 6))
	tile(root, "miscgraphics_3", Rect2(25, dimensions.y - 6, dimensions.x - 50, 6), Rect2(0, 15, 36, 6))
	tile(root, "miscgraphics_2", Rect2(0, 30, 6, dimensions.y - 60), Rect2(15, 0, 6, 36))
	tile(root, "steelborder2_1", Rect2(dimensions.x - 6, 30, 6, dimensions.y - 60), Rect2(15, 0, 6, 36))
	tile(root, "steelborder_0", Rect2(0, 0, 25, 30))
	tile(root, "steelborder_1", Rect2(dimensions.x - 25, 0, 25, 30))
	tile(root, "steelborder_2", Rect2(0, dimensions.y - 30, 25, 30))
	tile(root, "steelborder_3", Rect2(dimensions.x - 25, dimensions.y - 30, 25, 30))
	load("res://polished_ui.gd").classic_skin(root, first, dimensions)
	var heading: = label(caption, Rect2(0, 7, dimensions.x, 20), ORANGE, "b12")
	root.add_child(heading)
	var x: = TextureButton.new()
	x.texture_normal = sprite("close_buttons_0")
	x.texture_hover = sprite("close_buttons_1")
	x.position = Vector2(dimensions.x - 29, 6)
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(on_close)
	root.add_child(x)
	draggable(root, dimensions.x, caption)
	return heading



static func place_draggable(root: Control, base: Vector2) -> void :
	var place: Callable = root.get_meta("window_drag")
	place.call(base)







static func draggable(root: Control, width: float, key: String, strip: = TITLE_STRIP, remember: = true) -> void :
	if key == "" or root.has_meta("window_drag"):
		return
	var group: = "win:" + key
	var st: = {"base": root.position, "set": Vector2.INF, "drag": false, "mouse": Vector2.ZERO, "from": Vector2.ZERO, "busy": false, "off": Vector2.ZERO}
	if root.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		root.mouse_filter = Control.MOUSE_FILTER_PASS


	var keep: = func() -> bool:
		var vp: = root.get_viewport_rect().size if root.is_inside_tree() else Vector2.ZERO
		if vp.x <= 120.0 or vp.y <= 60.0:
			return false
		var at: = root.global_position
		var kept: = Vector2(clampf(at.x, 60.0 - width * root.scale.x, vp.x - 60.0), clampf(at.y, 0.0, vp.y - 30.0))
		if kept.is_equal_approx(at):
			return false
		root.position += kept - at
		return true
	var put: = func():
		st["busy"] = true
		root.position = st["base"] + (Layout.get_off(group) if remember else st["off"]) * US.s
		keep.call()
		st["set"] = root.position
		st["busy"] = false
	put.call()
	if not remember:
		root.visibility_changed.connect( func():
			if is_instance_valid(root) and root.visible and not st["drag"]:
				if root.position != st["set"]:
					st["base"] = root.position
				st["off"] = Vector2.ZERO
				put.call())
	var place: = func(base: Vector2):
		st["base"] = base
		if not remember:
			st["off"] = Vector2.ZERO
		put.call()
	root.set_meta("window_drag", place)
	var watch: = func():
		if st["busy"] or st["drag"]:
			return
		if root.position == st["set"]:
			if root.is_visible_in_tree() and keep.call():
				st["set"] = root.position
			return
		place.call(root.position)


	var start: = func():
		if not root.get_tree().process_frame.is_connected(watch):
			root.get_tree().process_frame.connect(watch)
	root.tree_entered.connect(start)
	root.tree_exiting.connect( func():
		if root.get_tree().process_frame.is_connected(watch):
			root.get_tree().process_frame.disconnect(watch))
	if root.is_inside_tree():
		start.call()
	root.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed and ev.position.y >= 0.0 and ev.position.y < strip and ev.position.x >= 0.0 and ev.position.x <= width:
				st["drag"] = true
				st["mouse"] = ev.global_position
				st["from"] = root.position
				root.accept_event()
			elif not ev.pressed and st["drag"]:
				st["drag"] = false
				if remember:
					Layout.set_off(group, (root.position - st["base"]) / US.s)
					Layout.save()
				else:
					st["off"] = (root.position - st["base"]) / US.s
		elif ev is InputEventMouseMotion and st["drag"]:
			var want: Vector2 = st["from"] + (ev.global_position - st["mouse"])
			var vp: = root.get_viewport_rect().size
			var at: = root.global_position + (want - root.position)
			var kept: = at
			if vp.x > 120.0 and vp.y > 60.0:
				kept = Vector2(clampf(at.x, 60.0 - width * root.scale.x, vp.x - 60.0), clampf(at.y, 0.0, vp.y - 30.0))
			st["busy"] = true
			root.position = want + (kept - at)
			st["set"] = root.position
			st["busy"] = false)

extends RefCounted

const Classic: = preload("res://osrs_window.gd")
const ORANGE: = Color("ff981f")
const GOLD: = Color("ffe04a")
static var _textures: = {}

static func _image(path: String) -> Image:
	return preload("res://asset_bundle.gd").image(path)

static func _patch(target: Image, source: Image, region: Rect2i, at: Vector2i, extent: Vector2i) -> void :
	var part: = source.get_region(region)
	part.convert(target.get_format())
	part.resize(extent.x, extent.y, Image.INTERPOLATE_BILINEAR)
	target.blit_rect(part, Rect2i(Vector2i.ZERO, extent), at)



static var glass: = false
static var glass_alpha: = 0.4
const STATES: = ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus", "panel"]



static func glass_box(selected: = false, recessed: = false, frame: = false) -> StyleBoxFlat:
	var a: = clampf(glass_alpha * 1.45, 0.25, 0.95)
	var sb: = StyleBoxFlat.new()
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	if selected:
		sb.bg_color = Color("4a3a24", maxf(a, 0.75))
		sb.border_color = Color("d4ad40", 0.8)
	elif recessed:
		sb.bg_color = Color(0, 0, 0, a * 0.55)
		sb.border_color = Color("14110c", 0.7)
	else:
		sb.bg_color = Color(0, 0, 0, a)
		sb.border_color = Color("2e271c", maxf(a, 0.6))
	sb.set_content_margin_all(12 if frame else 6)
	return sb



static func glass_panel(size: Vector2) -> Control:
	var holder: = Control.new()
	holder.name = "GlassPanel"
	holder.size = size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g: = TextureRect.new()
	var grad: = GradientTexture2D.new()
	grad.gradient = Gradient.new()
	grad.fill_to = Vector2(0, 1)
	grad.width = 4
	grad.height = 64
	g.texture = grad
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(g)
	var edge: = Panel.new()
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color("2e271c")
	sb.set_border_width_all(1)
	edge.add_theme_stylebox_override("panel", sb)
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(edge)
	_shade(holder)
	return holder


static func _shade(holder: Control) -> void :
	var g: Gradient = ((holder.get_child(0) as TextureRect).texture as GradientTexture2D).gradient
	g.set_color(0, Color(0, 0, 0, clampf(glass_alpha * 0.7, 0.0, 1.0)))
	g.set_color(1, Color(0, 0, 0, clampf(glass_alpha * 1.15, 0.0, 1.0)))



static func set_glass(on: bool, alpha: float, root: Node) -> void :
	glass = on
	glass_alpha = clampf(alpha, 0.0, 1.0)
	if root == null:
		return
	restyle(root)

	var tree: = root.get_tree()
	if tree != null and not tree.node_added.is_connected(_on_added):
		tree.node_added.connect(_on_added)


static func _on_added(node: Node) -> void :
	if not glass or not (node is Control):
		return
	_restyle_later.call_deferred(node.get_instance_id())


static func _restyle_later(node_id: int) -> void :
	var node: = instance_from_id(node_id) as Node
	if is_instance_valid(node) and node.is_inside_tree():
		_restyle_one(node)



static func restyle(node: Node) -> void :


	if node is GeometryInstance3D or node is Light3D or node is CollisionObject3D or node is Camera3D:
		return
	if node is Control:
		_restyle_one(node)
	for ch in node.get_children():
		restyle(ch)









static func _restyle_one(c: Control) -> void :
	if c.has_meta("glass_skip"):
		return
	for state: String in STATES:
		if not c.has_theme_stylebox_override(state):
			continue
		var old: = c.get_theme_stylebox(state)
		if old == null:
			continue
		var fresh: StyleBox = null
		var orig_key: = "glass_orig_" + state
		if old.has_meta("polished"):
			var k: Array = old.get_meta("polished")
			fresh = box(k[0], k[1], k[2])
		elif old.has_meta("classic_button"):
			fresh = Classic.button_style(str(old.get_meta("classic_button")))
		elif old.has_meta("bank_box"):
			var b: Array = old.get_meta("bank_box")
			fresh = preload("res://bank_style.gd").box(b[0], b[1], b[2], b[3])
		elif old.has_meta("glass_made"):
			if not glass and c.has_meta(orig_key):
				c.add_theme_stylebox_override(state, c.get_meta(orig_key))
				c.remove_meta(orig_key)
			continue
		elif glass:
			fresh = _glass_of(old, state)
			if fresh != null:
				fresh.set_meta("glass_made", true)
				c.set_meta(orig_key, old)
		if fresh == null:
			continue
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			fresh.set_content_margin(side, old.get_content_margin(side))
		c.add_theme_stylebox_override(state, fresh)
	if c.has_meta("glass_plate"):
		_plate_look(c)
	elif c.has_meta("glass_tint"):
		_tint_look(c)
	elif c is TextureRect or c is NinePatchRect or c is TextureButton:
		var tex: = (c.get("texture_normal") if c is TextureButton else c.get("texture")) as Texture2D
		if c.has_meta("glass_stone") or (glass and stone_like(tex)):
			c.set_meta("glass_stone", true)
			c.self_modulate = Color(0.3, 0.28, 0.26, clampf(glass_alpha * 1.2, 0.3, 0.8)) if glass else Color(1, 1, 1)
	elif c is ColorRect:
		_colour_look(c as ColorRect)
	if c.has_meta("polished_skin") or c.has_meta("classic_skin"):
		c.visible = not glass
	c.queue_redraw()
	if c.name == "GlassPanel" and c.get_child_count() > 0:
		_shade(c)
		if c.has_meta("glass_twin"):
			c.visible = glass



static func _glass_of(old: StyleBox, state: String) -> StyleBox:
	if old is StyleBoxTexture:
		return glass_box(state in ["pressed", "hover_pressed"], false, false)
	if old is StyleBoxFlat:
		var f: = old as StyleBoxFlat
		var bg: = f.bg_color
		if bg.a < 0.6 or bg.get_luminance() > 0.45 or bg.s > 0.55:
			return null
		var g: = f.duplicate() as StyleBoxFlat
		g.bg_color = see_through(bg)
		return g
	return null




static func see_through(bg: Color) -> Color:
	if not glass:
		return bg
	var a: = clampf(glass_alpha * 1.45, 0.25, 0.95)
	return Color(bg.r * 0.8, bg.g * 0.8, bg.b * 0.8, minf(bg.a, a))


static var _stone_cache: = {}




static func stone_like(tex: Texture2D) -> bool:
	if tex == null or tex is ViewportTexture or tex.has_meta("art"):
		return false

	if tex.get_width() > 300 and tex.get_height() > 300:
		return false
	if tex is AtlasTexture and (tex as AtlasTexture).atlas != null:
		var whole: = (tex as AtlasTexture).atlas
		if whole.has_meta("art") or (whole.get_width() > 300 and whole.get_height() > 300):
			return false
	var id: = tex.get_instance_id()
	if _stone_cache.has(id):
		return _stone_cache[id]
	var out: = false
	var img: Image = null
	if tex is AtlasTexture and (tex as AtlasTexture).atlas != null:
		var at: = tex as AtlasTexture
		img = at.atlas.get_image()
		if img != null and at.region.has_area():
			img = img.get_region(Rect2i(at.region))
	else:
		img = tex.get_image()

	if img != null and mini(img.get_width(), img.get_height()) >= 4 and (mini(img.get_width(), img.get_height()) >= 20 or maxi(img.get_width(), img.get_height()) >= 40):
		if img.is_compressed():
			img = img.duplicate()
			img.decompress()
		var step: = maxi(1, int(sqrt(img.get_width() * img.get_height() / 400.0)))
		var n: = 0
		var solid: = 0
		var sat: = 0.0
		var lum: = 0.0
		for y in range(0, img.get_height(), step):
			for x in range(0, img.get_width(), step):
				var p: = img.get_pixel(x, y)
				n += 1
				if p.a > 0.9:
					solid += 1
					sat += p.s
					lum += p.get_luminance()
		if n > 0 and solid > 0:
			var cover: = float(solid) / n
			out = cover > 0.85 and sat / solid < 0.3 and lum / solid > 0.08 and lum / solid < 0.45
	_stone_cache[id] = out
	return out



static func _colour_look(r: ColorRect) -> void :
	if r.has_meta("glass_orig_colour"):
		if not glass:
			r.color = r.get_meta("glass_orig_colour")
			r.remove_meta("glass_orig_colour")
		return
	if not glass:
		return
	var col: = r.color
	if col.a < 0.9 or col.get_luminance() > 0.4 or col.s > 0.5 or r.size.x * r.size.y < 1500.0:
		return
	r.set_meta("glass_orig_colour", col)
	r.color = Color(col.r * 0.8, col.g * 0.8, col.b * 0.8, clampf(glass_alpha * 1.45, 0.25, 0.95))




static func menu_colours(body: Color) -> Array:
	if not glass:
		return [body, Color(0, 0, 0)]
	var a: = clampf(glass_alpha * 1.45, 0.25, 0.95)
	return [Color(0, 0, 0, maxf(a, 0.6)), Color(0, 0, 0, minf(1.0, maxf(a, 0.6) + 0.25))]




static func plate(n: Control) -> void :
	n.set_meta("glass_plate", true)
	_plate_look(n)



static func tint(n: Control) -> void :
	n.set_meta("glass_tint", true)
	_tint_look(n)


static func _tint_look(n: Control) -> void :
	n.self_modulate = Color(0.6, 0.56, 0.5, clampf(0.3 + glass_alpha * 0.6, 0.4, 0.85)) if glass else Color(1, 1, 1)



static func classic_skin(root: Control, first: int, size: Vector2) -> void :
	for i in range(first, root.get_child_count()):
		var ch: = root.get_child(i) as CanvasItem
		ch.set_meta("classic_skin", true)
		ch.visible = not glass
	var twin: = glass_panel(size)
	twin.set_meta("glass_twin", true)
	twin.visible = glass
	root.add_child(twin)
	root.move_child(twin, first)


static func _plate_look(n: Control) -> void :
	var pane: = n.get_node_or_null("GlassPlate") as Panel
	if pane == null and glass:
		pane = Panel.new()
		pane.name = "GlassPlate"
		pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pane.set_anchors_preset(Control.PRESET_FULL_RECT)
		n.add_child(pane)
		n.move_child(pane, 0)
	if pane != null:
		pane.visible = glass
		if glass:
			var sb: = glass_box()
			sb.bg_color = Color(0.3, 0.26, 0.2, clampf(glass_alpha * 1.45, 0.35, 0.9))
			pane.add_theme_stylebox_override("panel", sb)
	n.self_modulate.a = 0.0 if glass else 1.0


static func box(selected: = false, recessed: = false, frame: = false, stone: = false) -> StyleBox:
	if glass and not stone:
		var g: = glass_box(selected, recessed, frame)
		g.set_meta("polished", [selected, recessed, frame])
		return g
	var key: = "%s:%s:%s" % [selected, recessed, frame]
	if not _textures.has(key):
		var source: = _image("res://assets/ui/slayer/selector_reference.png")
		var img: = source.get_region(Rect2i(340, 866, 240, 75))
		img.convert(Image.FORMAT_RGBA8)
		img.resize(96, 96, Image.INTERPOLATE_BILINEAR)
		if not frame:
			var button: = _image("res://assets/ui/slayer/button_reference.png")
			_patch(img, button, Rect2i(28, 18, 32, 36), Vector2i.ZERO, Vector2i(96, 96))
			if recessed: img.adjust_bcs(0.72, 1.0, 1.0)
			for n in 96:
				img.set_pixel(n, 0, Color("1d1913"))
				img.set_pixel(0, n, Color("1d1913"))
				img.set_pixel(n, 95, Color("17130e"))
				img.set_pixel(95, n, Color("17130e"))
				if n > 0 and n < 95:
					img.set_pixel(n, 1, Color("30281d") if recessed else Color("82745c"))
					img.set_pixel(1, n, Color("30281d") if recessed else Color("756850"))
					img.set_pixel(n, 94, Color("756850") if recessed else Color("282119"))
					img.set_pixel(94, n, Color("756850") if recessed else Color("282119"))
			if selected:
				for n in range(1, 95):
					for v in [1, 2, 93, 94]:
						img.set_pixel(n, v, Color("d4ad40"))
						img.set_pixel(v, n, Color("d4ad40"))
		else:
			for corner in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE]:
				_patch(img, source, Rect2i(Vector2i(34, 92) + corner * Vector2i(854, 855), Vector2i(24, 24)), corner * 84, Vector2i(12, 12))
			_patch(img, source, Rect2i(70, 92, 200, 14), Vector2i(12, 0), Vector2i(72, 6))
			_patch(img, source, Rect2i(70, 957, 200, 14), Vector2i(12, 90), Vector2i(72, 6))
			_patch(img, source, Rect2i(34, 180, 14, 200), Vector2i(0, 12), Vector2i(6, 72))
			_patch(img, source, Rect2i(898, 180, 14, 200), Vector2i(90, 12), Vector2i(6, 72))
		_textures[key] = ImageTexture.create_from_image(img)
	var style: = StyleBoxTexture.new()
	style.texture = _textures[key]
	style.set_texture_margin_all(12 if frame else 4)
	style.set_content_margin_all(12 if frame else 6)
	style.set_meta("polished", [selected, recessed, frame])
	return style

static func button(control: Control, selected: = false, stone: = false) -> void :
	control.set_meta("no_pixel_aa", true)
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	control.add_theme_font_override("font", Classic.UiFont.get_font("b12"))
	control.add_theme_font_size_override("font_size", 16)
	control.add_theme_color_override("font_color", ORANGE)
	control.add_theme_color_override("font_hover_color", GOLD)
	control.add_theme_color_override("font_pressed_color", GOLD)
	control.add_theme_color_override("font_shadow_color", Color.BLACK)
	control.add_theme_constant_override("shadow_offset_x", 1)
	control.add_theme_constant_override("shadow_offset_y", 1)
	if control is OptionButton: control.add_theme_icon_override("arrow", Classic.sprite("scrollbar_v2_1"))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		control.add_theme_stylebox_override(state, box(selected or state in ["pressed", "hover_pressed", "focus"], false, false, stone))
	if stone: control.set_meta("glass_skip", true)

static func frame(parent: Control, extent: Vector2, caption: String, close: Callable, footer: = -1.0, remember: = true) -> Label:
	var skin: = preload("res://concept_skin.gd").new()
	skin.texture = ImageTexture.create_from_image(_image("res://assets/ui/slayer/selector_reference.png"))
	skin.size = extent
	skin.header_y = 30
	skin.footer_y = footer if footer >= 0 else extent.y - 8
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	skin.set_meta("no_pixel_aa", true)
	parent.add_child(skin)
	var label: = Classic.label(caption, Rect2(38, 7, extent.x - 76, 22), GOLD, "b12")
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	var x: = Button.new()
	x.position = Vector2(extent.x - 31, 7)
	x.size = Vector2(23, 23)
	x.text = "X"
	button(x)
	x.add_theme_color_override("font_color", Color("e54b23"))
	x.pressed.connect(close)
	parent.add_child(x)
	Classic.draggable(parent, extent.x, caption, Classic.TITLE_STRIP, remember)
	return label

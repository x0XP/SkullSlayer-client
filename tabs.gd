extends Control



signal page_selected(page: String)

const US: = preload("res://ui_scale.gd")
const Layout: = preload("res://ui_layout.gd")
const TAB: = Vector2(33, 36)
const PANEL: = Vector2(190, 261)
const PANEL_X: = 21.0
const MARGIN: = 12.0
const SHAFT_IN: = 2.0


const TOP_EDGES: = [7, 44, 77, 110, 143, 176, 209, 245]
const TOP_AT: = Vector2(-9, -2)
const BOTTOM_SOURCE_EDGES: = [5, 41, 74, 107, 140, 173, 206, 241]

const BOTTOM_EDGES: = [4, 41, 74, 107, 140, 173, 206, 242]
const BOTTOM_AT: = Vector2(-6, TAB.y + PANEL.y - 1.0)
const PICKED: = Color(0.84, 0.31, 0.28)

const PAGES: = ["combat", "skills", "quests", "inventory", "equipment", "prayer", "magic", 
	"clan", "friends", "ignore", "logout", "options", "emotes", "music"]
const ICON: = {"combat": 0, "skills": 1, "quests": 2, "inventory": 3, "equipment": 4, "prayer": 5, "magic": 6, 
	"clan": 7, "friends": 8, "ignore": 9, "logout": 10, "options": 11, "emotes": 12, "music": 13}
const Binds: = preload("res://binds.gd")

const KEYS: = {"combat": "tab_combat", "skills": "tab_skills", "quests": "tab_quests", "inventory": "tab_inventory", 
	"equipment": "tab_equipment", "prayer": "tab_prayer", "magic": "tab_magic", "options": "tab_options"}
const TITLES: = {"combat": "Combat Options", "skills": "Skills", "quests": "Quest List", "inventory": "Inventory", 
	"equipment": "Worn Equipment", "prayer": "Prayer", "magic": "Standard Spellbook", "clan": "Clan Chat", 
	"friends": "Friends List", "ignore": "Ignore List", "logout": "Logout", "options": "Settings", "emotes": "Emotes", 
	"music": "Music Player"}

var current: = ""
var buttons: = {}
var _tex_cache: = {}
var _vp: = Vector2(1280, 720)
var _binds_seen: = Binds.version
static var split_rows: = false
static var hide_closed: = false
var meters: Control
var backdrop: TextureRect
var _meters: Array = []




static func strip_width() -> float:
	return TAB.x * (7 if split_rows else 14) * US.s


static func strip_size() -> Vector2:
	return Vector2(strip_width(), (PANEL.y + TAB.y * 2.0 if split_rows else TAB.y) * US.s)


static func left_edge(vp: Vector2) -> float:
	return vp.x - strip_width()




static var reserved: = 0.0



static func game_view(vp: Vector2) -> Vector2:
	return Vector2(vp.x - reserved, vp.y)


static func panel_home(vp: Vector2) -> Vector2:
	if split_rows:
		return strip_home(vp) + Vector2(PANEL_X, TAB.y) * US.s
	return Vector2(vp.x - PANEL.x * US.s, vp.y - TAB.y * US.s - PANEL.y * US.s)



static func panel_origin(vp: Vector2) -> Vector2:
	if split_rows:
		return (strip_pos(vp) + Vector2(PANEL_X, TAB.y) * US.s).round()
	return Layout.pos("panel", panel_home(vp), PANEL * US.s, vp).round()



static func strip_home(vp: Vector2) -> Vector2:
	return Vector2(left_edge(vp), vp.y - strip_size().y)


static func strip_pos(vp: Vector2) -> Vector2:
	return Layout.pos("side_dock" if split_rows else "tabs", strip_home(vp), strip_size(), vp).round()


var _meter_fills: Array = []

func _ready() -> void :
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	backdrop = preload("res://panel_frame.gd").background(_sprite("side_background"), Vector2(TAB.x * 7.0 - 2.0 * SHAFT_IN, PANEL.y + 16.0))
	var backdrop_atlas: = backdrop.texture as AtlasTexture
	if backdrop_atlas.atlas != null:
		backdrop_atlas.region = Rect2(Vector2(8, 8), backdrop_atlas.atlas.get_size() - Vector2(16, 16))
	backdrop.z_index = -21
	backdrop.visible = false
	add_child(backdrop)
	_build_meters()
	for i in PAGES.size():
		var page: String = PAGES[i]
		var b: = Control.new()
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		var bg: = TextureRect.new()
		bg.name = "bg"
		bg.texture = _sprite("pre_eoc_stones_0")
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bg)
		var icon: = TextureRect.new()
		var tex: = _icon_sprite("side_icons_%d" % ICON[page])
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.name = "icon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		if KEYS.has(page):
			var key: = Label.new()
			key.text = Binds.short_label(Binds.code(KEYS[page]))
			var ls: = LabelSettings.new()
			ls.font = preload("res://ui_font.gd").get_font("p11")
			ls.font_size = 12
			ls.font_color = Color(1, 1, 0)
			ls.shadow_color = Color(0, 0, 0)
			ls.shadow_offset = Vector2(1, 1)
			key.label_settings = ls
			key.name = "key"
			key.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(key)
		b.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				page_selected.emit(page))
		b.mouse_entered.connect( func(): _hover(page, true))
		b.mouse_exited.connect( func(): _hover(page, false))
		add_child(b)
		buttons[page] = b
	set_current("")
	visible = true



func _build_meters() -> void :
	meters = Control.new()
	meters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meters.visible = false
	add_child(meters)
	for index in 2:
		var column: = Panel.new()

		var width: = BAR_W
		var corner: = _stone_rect(0 if index == 0 else 6)
		var cap_x: = corner.position.x if index == 0 else corner.end.x - CAP_W
		column.position = Vector2(cap_x + (CAP_W - BAR_W) / 2.0, TAB.y)
		column.size = Vector2(width, PANEL.y)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var border: = StyleBoxFlat.new()
		border.bg_color = Color("3e3529")
		border.border_color = Color("000000")
		border.border_width_left = 1
		border.border_width_right = 1
		column.add_theme_stylebox_override("panel", border)
		if index == 1:



			var gap: = column.position.x - (PANEL_X + PANEL.x)
			if gap > 0.0:
				var bridge: = preload("res://polished_ui.gd").glass_panel(Vector2(gap, PANEL.y))
				bridge.get_child(1).visible = false
				bridge.position = Vector2(PANEL_X + PANEL.x, TAB.y)
				bridge.set_meta("glass_twin", true)
				bridge.visible = preload("res://polished_ui.gd").glass
				meters.add_child(bridge)
		meters.add_child(column)
		var fill: = TextureRect.new()
		fill.texture = _sprite("side_background")
		fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var shader: = Shader.new()
		shader.code = "shader_type canvas_item; uniform vec4 tint : source_color; uniform float alpha = 1.0; void fragment() { vec4 stone = texture(TEXTURE, UV); float grain = dot(stone.rgb, vec3(0.333333)); COLOR = vec4(tint.rgb * (0.83 + 0.6 * grain) * (1.0 - 0.16 * UV.x), alpha); }"
		var material: = ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("tint", Color("912b17") if index == 0 else Color("36a29f"))
		fill.material = material
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(fill)
		_meter_fills.append(material)
		var atlas: = AtlasTexture.new()
		atlas.atlas = _sprite("orb_icon_%d" % index)
		atlas.region = Rect2(6, 6, 15, 14) if index == 0 else Rect2(3, 3, 20, 20)
		var icon: = TextureRect.new()
		icon.texture = atlas
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if index == 1:
			icon.scale = Vector2(0.5, 0.5)
		icon.position = Vector2(roundf((width - (15.0 if index == 0 else 10.0)) / 2.0), 9.0 if index == 0 else 10.0)
		column.add_child(icon)
		var label: = Label.new()
		label.add_theme_font_override("font", preload("res://ui_font.gd").get_font("p11"))
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_shadow_color", Color.BLACK)
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(0, 28)
		label.size = Vector2(width, 12)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)

		var cx: = column.position.x - (CAP_W - BAR_W) / 2.0
		for top in [true, false]:
			meters.add_child(_collar(index == 0, top, Vector2(cx, TAB.y - 2.0 if top else TAB.y + PANEL.y - 6.0)))
		_meters.append({"fill": fill, "label": label, "width": width})


const COLLAR_H: = 7
const BAR_W: = 20.0
const CAP_W: = 26





func _collar(left: bool, top: bool, at: Vector2) -> Control:
	var img: = Image.create(CAP_W, COLLAR_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0))
	var row_name: = "side_background_top" if top else "side_background_bottom"
	var row: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % row_name))
	var pillar_name: = "side_background_left%d" % (1 if top else 2) if left else "side_background_right"
	var pillar: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % pillar_name))
	if row != null and pillar != null:
		row.convert(Image.FORMAT_RGBA8)
		pillar.convert(Image.FORMAT_RGBA8)
		var row_x: = int(at.x - (TOP_AT.x if top else BOTTOM_AT.x))
		var shade_rows: = [36, 37] if top else [0, 1]
		var pillar_x: int = (8 if top else 5) if left else 0
		var pillar_rows: = [0, 1, 2, 3] if top else [pillar.get_height() - 5, pillar.get_height() - 4, pillar.get_height() - 3, pillar.get_height() - 2]
		for x in CAP_W:
			for k in 2:
				img.set_pixel(x, k if top else COLLAR_H - 2 + k, row.get_pixel(clampi(row_x + x, 0, row.get_width() - 1), shade_rows[k]))
			if x == 0 or x == CAP_W - 1:
				continue
			for k in 4:
				img.set_pixel(x, 2 + k if top else 1 + k, pillar.get_pixel(clampi(pillar_x + mini(x - 1, 22), 0, pillar.get_width() - 1), pillar_rows[k]))
		for x in [0, CAP_W - 1]:
			img.set_pixel(x, COLLAR_H - 1 if top else 0, Color(0, 0, 0, 0))
	var collar: = TextureRect.new()
	collar.texture = ImageTexture.create_from_image(img)
	collar.position = at
	collar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preload("res://polished_ui.gd").tint(collar)
	return collar


func update_meters(hp: int, max_hp: int, prayer: int, max_prayer: int) -> void :
	for index in _meters.size():
		var value: = hp if index == 0 else prayer
		var maximum: = max_hp if index == 0 else max_prayer
		var height: = roundf(PANEL.y * clampf(float(value) / maxf(maximum, 1), 0.0, 1.0))
		var fill: TextureRect = _meters[index]["fill"]
		fill.position = Vector2(1, PANEL.y - height)
		fill.size = Vector2(float(_meters[index]["width"]) - 2, height)
		(_meters[index]["label"] as Label).text = str(value)


func _hover(page: String, on: bool) -> void :
	if page != current:
		(buttons[page].get_node("bg") as TextureRect).modulate = Color(1.25, 1.25, 1.25) if on else Color(1, 1, 1)



func layout(viewport_size: Vector2, panel_open: bool) -> void :
	_vp = viewport_size
	var sc: float = US.s
	var origin: = strip_pos(viewport_size)
	var left: = origin.x
	var y: = origin.y
	meters.visible = split_rows and panel_open
	meters.position = origin
	meters.scale = Vector2(sc, sc)
	backdrop.visible = split_rows and panel_open
	backdrop.position = origin + Vector2(SHAFT_IN, TAB.y - 8.0) * sc
	backdrop.scale = Vector2(sc, sc)
	for i in PAGES.size():
		var b: Control = buttons[PAGES[i]]
		if split_rows:
			var r: = _stone_rect(i)
			b.position = (origin + r.position * sc).round()
			b.size = (origin + r.end * sc).round() - b.position
		else:
			b.position = Vector2(left + i * TAB.x * sc, y).round()
			b.size = Vector2(left + (i + 1) * TAB.x * sc, y + TAB.y * sc).round() - b.position
		var bg: TextureRect = b.get_node("bg")
		bg.size = b.size
		var icon: TextureRect = b.get_node("icon")
		if icon.texture != null:
			icon.size = icon.texture.get_size() * sc
			_center_icon(b, icon)
		if b.has_node("key"):
			var key: Label = b.get_node("key")
			key.scale = Vector2(sc, sc)
			key.position = (Vector2(3, -3) * sc).round()
			key.visible = not split_rows and not OS.has_feature("android")
	set_current(current)



func _process(_delta: float) -> void :
	if _binds_seen == Binds.version:
		return
	_binds_seen = Binds.version
	for page in KEYS:
		if buttons.has(page) and buttons[page].has_node("key"):
			(buttons[page].get_node("key") as Label).text = Binds.short_label(Binds.code(KEYS[page]))



func set_sailing(on: bool) -> void :
	_set_icon("combat", "sailing_side_icon" if on else "side_icons_%d" % ICON["combat"])



func set_spellbook(book: int) -> void :
	_set_icon("magic", "side_icons_%d" % {1: 19, 2: 20, 3: 21}.get(book, ICON["magic"]))


func _set_icon(page: String, sprite: String) -> void :
	var icon: TextureRect = buttons[page].get_node("icon")
	var tex: = _icon_sprite(sprite)
	if tex == null or icon.texture == tex:
		return
	icon.texture = tex
	icon.size = tex.get_size() * US.s
	_center_icon(buttons[page], icon)


func _center_icon(button: Control, icon: TextureRect) -> void :

	var shadow: = Vector2(0, 4.0 * US.s) if split_rows else Vector2.ZERO
	icon.position = ((button.size - shadow - icon.size) / 2.0).round()


func _icon_sprite(name: String) -> Texture2D:
	var key: = "icon_" + name
	if not _tex_cache.has(key):
		var texture: = _sprite(name)
		if texture == null:
			return null
		var atlas: = AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(texture.get_image().get_used_rect())
		_tex_cache[key] = atlas
	return _tex_cache[key]


func set_current(page: String) -> void :
	current = page

	meters.visible = split_rows and not page.is_empty()
	var glass: bool = preload("res://polished_ui.gd").glass
	for m in _meter_fills:
		(m as ShaderMaterial).set_shader_parameter("alpha", 0.55 if glass else 1.0)
	backdrop.visible = split_rows and not page.is_empty() and not glass
	for p in buttons:
		buttons[p].visible = not (hide_closed and page.is_empty())
		var bg: TextureRect = buttons[p].get_node("bg")

		bg.visible = not glass
		var pane: = buttons[p].get_node_or_null("glass") as Panel
		if pane == null and glass:
			pane = Panel.new()
			pane.name = "glass"
			pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pane.set_anchors_preset(Control.PRESET_FULL_RECT)
			buttons[p].add_child(pane)
			buttons[p].move_child(pane, 0)
		if pane != null:
			pane.visible = glass
			if glass:
				pane.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").glass_box(p == page))
		if split_rows:
			bg.texture = _stone_tex(PAGES.find(p))
			bg.modulate = PICKED if p == page else Color(1, 1, 1)
		else:
			bg.texture = _sprite("pre_eoc_stones_1") if p == page else _sprite("pre_eoc_stones_0")
			bg.modulate = Color(1, 1, 1)



static func _stone_rect(i: int) -> Rect2:
	var edges: Array = TOP_EDGES if i < 7 else BOTTOM_EDGES
	var at: Vector2 = TOP_AT if i < 7 else BOTTOM_AT
	var k: = i % 7
	return Rect2(at.x + edges[k], at.y, edges[k + 1] - edges[k], 38.0 if i < 7 else 37.0)


func _stone_tex(i: int) -> Texture2D:
	var key: = "stone_%d" % i
	if not _tex_cache.has(key):
		var row: = _row("side_background_top" if i < 7 else "side_background_bottom")
		var a: AtlasTexture = null
		if row != null:
			a = AtlasTexture.new()
			a.atlas = row
			var edges: Array = TOP_EDGES if i < 7 else BOTTOM_SOURCE_EDGES
			var k: = i % 7
			a.region = Rect2(edges[k], 0, edges[k + 1] - edges[k], 38 if i < 7 else 37)
		_tex_cache[key] = a
	return _tex_cache[key]





func _row(name: String) -> Texture2D:
	var key: = name + "_cut"
	if _tex_cache.has(key):
		return _tex_cache[key]
	var src: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name))
	var t: Texture2D = null
	if src != null:
		src.convert(Image.FORMAT_RGBA8)
		var w: = src.get_width()
		var h: = src.get_height()
		var top: = name == "side_background_top"
		var edges: Array = TOP_EDGES if top else BOTTOM_SOURCE_EDGES
		var last: = h - 4
		var inside: = PackedByteArray()
		inside.resize(w * h)
		for i in 7:
			var todo: Array[Vector2i] = [Vector2i((int(edges[i]) + int(edges[i + 1])) / 2, h / 2)]
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				if p.x < 0 or p.y < 0 or p.x >= w or p.y > last or inside[p.y * w + p.x] == 1 or _is_line(src.get_pixelv(p)):
					continue
				inside[p.y * w + p.x] = 1
				todo.append_array([p + Vector2i.LEFT, p + Vector2i.RIGHT, p + Vector2i.UP, p + Vector2i.DOWN])
		var out: = Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var c: = src.get_pixel(x, y)
				var keep: = inside[y * w + x] == 1
				if not keep and c.r + c.g + c.b < 170.0 / 255.0:
					var reach: = 1 if _is_line(c) else 0
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							if (dx == 0 or dy == 0 or reach == 1) and x + dx >= 0 and y + dy >= 0 and x + dx < w and y + dy < h and inside[(y + dy) * w + x + dx] == 1:
								keep = true
				if keep:
					out.set_pixel(x, y, c)
		t = ImageTexture.create_from_image(out)
	_tex_cache[key] = t
	return t


static func _is_line(c: Color) -> bool:
	return c.r + c.g + c.b < 90.0 / 255.0


func _sprite(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name]
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name))
	var t: Texture2D = ImageTexture.create_from_image(img) if img != null else null
	_tex_cache[name] = t
	return t

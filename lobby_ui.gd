extends Control











signal enter_requested(mode: String)
signal logout_requested
signal tab_requested(tab: String)
signal command(line: String)

const Menu: = preload("res://main_menu.gd")
const Bundle: = preload("res://asset_bundle.gd")
const Binds: = preload("res://binds.gd")
const UiFont: = preload("res://ui_font.gd")
const UiStyle: = preload("res://ui_style.gd")
const PAGE: = Vector2(1920, 1080)
const PLATE_S: = 1080.0 / 941.0
const PLAYER_BODY: = 900000
const TABS: = [["lobby", "Lobby"], ["hiscores", "Hiscores"], ["achievements", "Achievements"], ["settings", "Settings"]]

const TAB_ICONS: = {"lobby": "play", "hiscores": "res://assets/ui/sprites/side_icons_51.png", "achievements": "res://assets/ui/items/1141.png", "settings": "settings"}

const ROWS: = [["Combat level", "combat", "res://assets/ui/skill_attack.png"], ["Total level", "total", "res://assets/ui/skill_magic.png"], 
	["Total XP", "xp", "res://assets/ui/sprites/orb_xp_0.png"], ["Time played", "played", "res://assets/ui/items/5610.png"], 
	["Total gold", "gold", "coins"], ["Total worth", "worth", "res://assets/ui/sprites/options_icons_28.png"]]
const BACKDROP: = "res://assets/ui/places/bastion.png"
const CARD_W: = 240.0
const WORN_SIZE: = Vector2(200, 150)
const WIN_K: = 2.0
const BP: = 16
const PP: = 12
const WORN_TAB_ICON: = "res://assets/ui/sprites/side_icons_4.png"
const WORTH_ICON: = "res://assets/ui/sprites/options_icons_28.png"
const COINS: = 995

var npcs
var items_ui
var profile: = {}
var tab: = "lobby"
var _f: = 1.0
var _ui: Control
var _container: SubViewportContainer
var _view: SubViewport
var _pivot: Node3D
var _model: Node3D
var _dragging: = false
var _dress_left: = 0.0
var _online: Label
var _makeover: Control
var _look_holder: LookHolder
var _gear: Control
var _gear_catcher: Control
var _gear_at: = Vector2.ZERO
var _backdrop: TextureRect
var _labels: Array = []
static var _backdrop_tex: Texture2D
static var _rule_tex: Texture2D



class LookHolder extends Node3D:
	var look: Array = []


func _ready() -> void :
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout)


func open(msg: Dictionary) -> void :
	_close_gear()
	profile = msg
	tab = "lobby"
	visible = true
	if _view == null:
		_build_stage()
	_dress()
	_layout()


func close() -> void :
	visible = false
	_close_gear()
	if _makeover != null and _makeover.is_open():
		_makeover.close()
	if _container != null:
		_container.queue_free()
		_container = null
		_view = null
		_pivot = null
		_model = null
	if _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null
	if _ui != null:
		_ui.queue_free()
		_ui = null


func set_tab(which: String) -> void :
	tab = which
	_layout()



func set_online(n: int) -> void :
	profile["online"] = n
	if _online != null:
		_online.text = "Online players: %d" % n



func on_look(msg: Dictionary) -> void :
	if not visible or _makeover == null:
		return
	if int(msg.get("open", 1)) == 0 and _makeover.is_open():
		profile["look"] = _makeover._look.duplicate()
		_makeover.close()
		_dress()




func _build_stage() -> void :
	_backdrop = TextureRect.new()
	_backdrop.texture = _backdrop_texture()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	move_child(_backdrop, 0)
	_container = SubViewportContainer.new()
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container.stretch = true
	_container.gui_input.connect(_stage_input)
	add_child(_container)
	move_child(_container, 1)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_container.add_child(_view)
	var we: = WorldEnvironment.new()
	var e: = Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.45, 0.58)
	e.ambient_light_energy = 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	_view.add_child(we)
	var cam: = Camera3D.new()
	_view.add_child(cam)
	cam.fov = 27.0
	cam.position = Vector3(0, 0.98, 5.3)
	cam.look_at(Vector3(0, 1.0, 0))
	cam.current = true
	var spot: = SpotLight3D.new()
	_view.add_child(spot)
	spot.position = Vector3(0.0, 7.2, 2.2)
	spot.look_at(Vector3(0, 0.7, 0))
	spot.light_color = Color(1.0, 0.92, 0.8)
	spot.light_energy = 11.0
	spot.spot_range = 13.0
	spot.spot_angle = 17.0
	spot.spot_angle_attenuation = 1.6
	spot.spot_attenuation = 0.6
	spot.shadow_enabled = not OS.has_feature("web")
	spot.shadow_blur = 2.0
	_shadow()
	_embers()
	_pivot = Node3D.new()
	_view.add_child(_pivot)
	_pivot.rotation_degrees.y = -12.0



func _dress() -> void :
	if _pivot == null or npcs == null:
		return
	if _model != null:
		_model.queue_free()
	_model = npcs._make_visual(PLAYER_BODY)
	if _model == null:
		return
	_pivot.add_child(_model)
	var n: = {"visual": _model, "id": -1, "node": _pivot}
	npcs._dress(n, {"worn": profile.get("worn", []), "name": "", "look": profile.get("look", [])})
	var tag = n.get("tag")
	if tag != null:
		(tag as Node).queue_free()
	if _model.has_method("play"):
		_model.play("ready")
	_dress_left = 2.0 if _missing_wear() else 0.0



func _missing_wear() -> bool:
	for id in profile.get("worn", []):
		if not npcs.item_meta.get(int(id), {}).has("m"):
			continue
		if not Bundle.has(_model.wear_path(int(id))):
			return true
	return false


func _process(delta: float) -> void :
	if not visible or _dress_left <= 0.0:
		return
	_dress_left -= delta
	if _dress_left <= 0.0:
		_dress()


func _stage_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging and _pivot != null:
		_pivot.rotation.y += event.relative.x * 0.012


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	m.mesh = mesh
	if mat != null:
		m.material_override = mat
	_view.add_child(m)
	m.position = pos
	return m



static func _backdrop_texture() -> Texture2D:
	if _backdrop_tex != null:
		return _backdrop_tex
	var img: = Bundle.image(BACKDROP)
	if img == null:
		return null
	img.convert(Image.FORMAT_RGB8)
	img.resize(96, 72, Image.INTERPOLATE_LANCZOS)
	var dark: = Color(0.055, 0.043, 0.031)
	for y in img.get_height():
		for x in img.get_width():
			var c: = img.get_pixel(x, y)
			var l: = c.get_luminance()
			img.set_pixel(x, y, c.lerp(Color(l, l, l), 0.45).lerp(dark, 0.55))
	img.resize(512, 384, Image.INTERPOLATE_CUBIC)
	_backdrop_tex = ImageTexture.create_from_image(img)
	return _backdrop_tex



func _shadow() -> void :
	var g: = Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.5))
	g.set_color(1, Color(0, 0, 0, 0))
	var t: = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	var q: = PlaneMesh.new()
	q.size = Vector2(1.6, 1.6)
	_mesh(q, m, Vector3(0, 0.01, 0))


func _embers() -> void :
	var p: = CPUParticles3D.new()
	_view.add_child(p)
	p.position = Vector3(0, 1.0, 0)
	p.amount = 40
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.6, 1.5, 1.0)
	p.direction = Vector3(0.15, 1, 0)
	p.spread = 22.0
	p.gravity = Vector3(0, 0.03, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.42
	p.scale_amount_min = 0.3
	p.scale_amount_max = 1.0
	var q: = QuadMesh.new()
	q.size = Vector2(0.016, 0.016)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.2, 0.6, 0.22)
	q.material = m
	p.mesh = q




func _layout() -> void :
	if not visible:
		return
	if _ui != null:
		_ui.queue_free()
	_ui = Control.new()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ui)
	_labels.clear()
	if _makeover != null:
		move_child(_makeover, -1)
		_makeover.place(get_viewport().get_visible_rect().size)
	var vp: = get_viewport().get_visible_rect().size
	_f = minf(vp.y / PAGE.y, vp.x / PAGE.x)
	var right: = vp.x / _f - PAGE.x
	_vignette()
	var bar: = ColorRect.new()
	bar.color = Color(0.03, 0.03, 0.028, 0.85)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = Vector2(vp.x, 94.0 * _f)
	_ui.add_child(bar)
	_page_rule(Rect2(0, 92, vp.x / _f, 4))
	var logo: = TextureRect.new()
	var logo_img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/logo_skull.png"))
	logo.texture = ImageTexture.create_from_image(logo_img) if logo_img != null else null
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.position = Vector2(22, 4) * _f
	logo.size = Vector2(264, 132) * _f
	_ui.add_child(logo)
	var x: = 310.0
	var bold: = UiFont.get_scaled("b12")
	for t in TABS:
		var w: = ceilf(56.0 * 1.75 + bold.get_string_size(String(t[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.snap(24.0 * _f)).x / _f)
		var p: = _tab(Rect2(x, 20, w, 56), String(t[0]), String(t[1]))
		p.pressed.connect( func(): tab_requested.emit(t[0]))
		x += w + 10.0
	_online = _text("Online players: %d" % int(profile.get("online", 0)), 1560 + right, 34, 24, UiStyle.TEXT, "p12", 330, HORIZONTAL_ALIGNMENT_RIGHT)
	_card(Vector2(34, 140))
	_worn_window(Vector2(1486.0 + right, 140.0))
	_play_button(Rect2(1486 + right, 760, 400, 270))
	_place_gear()



func _tab(r: Rect2, which: String, title: String) -> Control:
	var p = Menu.Plate.new()
	p.polished = true
	var icon: = String(TAB_ICONS.get(which, ""))
	p.kind = "sprite" if icon.begins_with("res://") else icon
	p.title = title
	p.s = PLATE_S * _f
	p.row_px = Vector2i(UiFont.snap(24.0 * _f), UiFont.snap(18.0 * _f))
	p.selected = which == tab
	p.position = r.position * _f
	p.size = r.size * _f
	_ui.add_child(p)
	if icon.begins_with("res://"):
		var tex: = _image_texture(icon)
		if tex != null:
			var t: = TextureRect.new()
			t.texture = tex
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var side: float = p.size.y * 0.62
			t.size = Vector2(side, side)
			t.position = Vector2(p.size.y * 0.62 - side * 0.5, (p.size.y - side) * 0.5).round()
			p.add_child(t)
	return p






func _window(at: Vector2, extent: Vector2, header_y: float, footer_y: float) -> Control:
	var w: = Control.new()
	w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.size = extent
	w.scale = Vector2.ONE * WIN_K * _f
	w.position = (at * _f).round()
	w.set_meta("window", true)
	_ui.add_child(w)
	var skin: = preload("res://concept_skin.gd").new()
	skin.texture = _frame_texture()
	skin.size = extent
	skin.header_y = header_y
	skin.footer_y = footer_y
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	skin.set_meta("no_pixel_aa", true)
	w.add_child(skin)
	return w



func _card(at: Vector2) -> void :
	var chat: Dictionary = profile.get("chat", {})
	var pane: = Rect2(10, 10, CARD_W - 20.0, 0)
	var rows: = _strip_rows(chat, pane.size.x - 10.0)
	var strip_h: = float(BP + 12) if rows.size() == 1 else float(2 * (BP + 4) + 8)
	var rule1: = pane.position.y + 3.0 + strip_h + 2.0
	var ay: = rule1 + 7.0
	var hy: = ay + PP + 6.0
	var tag_h: = float(BP + 3)
	var by: = hy + 1.0 + tag_h + 5.0
	var rule2: = by + 10.0 + PP + 2.0 + 7.0
	var step: = float(BP + 8)
	var ry: = rule2 + 8.0
	var pane_end: = ry + ROWS.size() * step + 4.0
	pane.size.y = pane_end - pane.position.y
	var mh: = float(BP + 20)
	var lh: = float(BP + 14)
	var extent: = Vector2(CARD_W, pane_end + 8.0 + mh + 6.0 + lh + 10.0)
	var w: = _window(at, extent, 20.0, 20.0)
	var box: = Panel.new()
	box.position = pane.position
	box.size = pane.size
	box.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, true))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(box)
	var band: = ColorRect.new()
	band.color = Color(0.36, 0.31, 0.24, 0.42)
	band.position = pane.position + Vector2(3, 3)
	band.size = Vector2(pane.size.x - 6.0, strip_h)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(band)
	_place_strip(w, Rect2(band.position, band.size), rows)
	_rule(w, Rect2(pane.position.x + 8.0, rule1, pane.size.x - 16.0, 2.0))
	_wtext(w, "Achievement rank", Rect2(pane.position.x + 12.0, ay, pane.size.x - 24.0, PP + 2.0), UiStyle.MUTED, "p12", PP)
	_ach(w, pane, int(chat.get("pts", 0)), hy, tag_h, by)
	_rule(w, Rect2(pane.position.x + 8.0, rule2, pane.size.x - 16.0, 2.0))
	for i in ROWS.size():
		var row: Array = ROWS[i]
		var y: = ry + i * step
		var tex: Texture2D = null
		if row[2] == "coins":
			tex = items_ui.icon_for(COINS, maxi(1, int(profile.get("gold", 0)))) if items_ui != null else null
		else:
			tex = _image_texture(String(row[2]))
		_wicon(w, tex, Rect2(pane.position.x + 8.0, y + 1.0, 18, step - 6.0))
		var k: = _wtext(w, String(row[0]), Rect2(pane.position.x + 30.0, y, 0, step - 4.0), UiStyle.MUTED, "p12", PP)
		var vx: = k.position.x + k.size.x + 6.0
		_wtext(w, _row_value(String(row[1])), Rect2(vx, y, pane.end.x - 10.0 - vx, step - 4.0), UiStyle.GOLD, "b12", BP, HORIZONTAL_ALIGNMENT_RIGHT)
	var bx: = pane.position.x
	var b1: = _wplate(w, Rect2(bx, pane_end + 8.0, pane.size.x, mh), "Makeover", "Change your look", "practice")
	b1.pressed.connect(_open_makeover)
	var b2: = _wplate(w, Rect2(bx, pane_end + 8.0 + mh + 6.0, pane.size.x, lh), "Log out", "", "exit")
	b2.pressed.connect( func(): logout_requested.emit())



func _row_value(key: String) -> String:
	if not profile.has(key):
		return "..."
	var n: = int(profile[key])
	match key:
		"gold", "worth":
			return _gp(n)
		"played":
			return "%d h %d m" % [n / 3600, (n % 3600) / 60] if n >= 3600 else "%d m" % (n / 60)
	return preload("res://cosmetics_ui.gd").commas(n)




func _strip_rows(chat: Dictionary, room: float) -> Array:
	var one: = _strip_parts(chat, true, true)
	if _strip_width(one) <= room:
		return [one]
	for p in one:
		_labels.erase(p[0])
		(p[0] as Node).free()
	var head: = _strip_parts(chat, true, false)
	return [head, _strip_parts(chat, false, true)] if not head.is_empty() else [_strip_parts(chat, false, true)]


func _strip_width(parts: Array) -> float:
	var total: = 0.0
	for p in parts:
		total += float(p[1])
	return total - _space()


func _space() -> float:
	return UiFont.get_scaled("b12").get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, BP).x




func _strip_parts(chat: Dictionary, head: bool, with_name: bool) -> Array:
	var RankFx: = preload("res://rank_fx.gd")
	var Chat: = preload("res://chat.gd")
	var who: = str(profile.get("name", "")) if with_name else ""
	var rank: = int(chat.get("rank", 0))
	var nc: = int(chat.get("nc", 0))
	var title: = str(chat.get("title", "")) if head else ""
	var badge: Texture2D = Chat.rank_texture(rank) if head else null
	var helm: Texture2D = Chat.rank_icon(str(chat.get("tag", ""))) if head else null
	var parts: Array = []
	var nf: int = RankFx.name_rank(rank, nc) if with_name else 0
	var tf: int = RankFx.title_rank(title)
	var fx: Texture2D = RankFx.piece(badge, helm, title, tf, who if nf > 0 else "", nf, false, "b12") if nf > 0 or tf > 0 else null
	if fx != null:
		var t: = TextureRect.new()
		t.texture = fx
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.material = RankFx.material()
		t.size = Vector2(fx.get_width(), fx.get_height() / 2)
		parts.append([t, float(fx.get_width() - RankFx.PAD * 2) + _space()])
	else:
		for tex in [badge, helm]:
			if tex != null:
				var b: = TextureRect.new()
				b.texture = tex
				b.size = Vector2(tex.get_width(), tex.get_height())
				parts.append([b, float(tex.get_width()) + 4.0])
		if title != "":
			var l: = _wtext(null, "[%s]" % title, Rect2(0, 0, 0, BP + 2.0), preload("res://supporter_ranks.gd").title_colour(title, RankFx.TITLE_COLOUR), "b12", BP, HORIZONTAL_ALIGNMENT_LEFT, false)
			parts.append([l, l.size.x + _space()])
	if with_name and (fx == null or nf == 0):
		var staff: Dictionary = Chat.STAFF_NAME_GAME
		var col: = Color(staff[nc]) if staff.has(nc) else (Color.WHITE if nc == 1 else Color(staff.get(rank, "#ffffff")))
		if not staff.has(nc) and nc != 1:
			col = preload("res://supporter_ranks.gd").name_colour(nc, col)
		var l: = _wtext(null, who, Rect2(0, 0, 0, BP + 2.0), col, "b12", BP, HORIZONTAL_ALIGNMENT_LEFT, false)
		parts.append([l, l.size.x + _space()])
	return parts



func _place_strip(w: Control, r: Rect2, rows: Array) -> void :
	var RankFx: = preload("res://rank_fx.gd")
	var rh: = r.size.y / maxf(rows.size(), 1)
	for i in rows.size():
		var parts: Array = rows[i]
		var x: = r.position.x + maxf(0.0, floorf((r.size.x - _strip_width(parts)) * 0.5))
		var y0: = r.position.y + rh * i
		for p in parts:
			var c: Control = p[0]
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.position = Vector2(x - (RankFx.PAD if c.material != null else 0.0), y0 + floorf((rh - c.size.y) * 0.5))
			w.add_child(c)
			x += float(p[1])



func _ach(w: Control, pane: Rect2, pts: int, hy: float, tag_h: float, by: float) -> void :
	var AchUi: = preload("res://achievements_ui.gd")
	var Store: = preload("res://cosmetics_ui.gd")
	var idx: = 0
	for i in AchUi.RANKS.size():
		if pts >= int(AchUi.RANKS[i][1]):
			idx = i
	var r: Array = AchUi.RANKS[idx]
	_wicon(w, _image_texture("res://assets/ui/items/%d.png" % int(AchUi.RANK_HELMS[idx])), Rect2(pane.position.x + 12.0, hy, 36, 32))
	var tx: = pane.position.x + 56.0
	var tw: = maxf(54.0, UiFont.get_scaled("b12").get_string_size(String(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, BP).x + 14.0)
	var tag: = Control.new()
	tag.position = Vector2(tx, hy + 1.0)
	tag.size = Vector2(tw, tag_h)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.draw.connect( func():
		var n: = int(tag_h)
		for j in n:
			tag.draw_rect(Rect2(0, j, tw, 1), (r[2] as Color).lerp(r[3], float(j) / maxf(n - 1, 1)))
		tag.draw_rect(Rect2(Vector2.ZERO, tag.size), (r[3] as Color).darkened(0.6), false, 1.0))
	w.add_child(tag)
	_wtext(tag, String(r[0]), Rect2(0, 0, tw, tag_h), UiStyle.GOLD, "b12", BP, HORIZONTAL_ALIGNMENT_CENTER)
	var px: = tx + tw + 6.0
	_wtext(w, "%s points" % Store.commas(pts), Rect2(px, hy + 1.0 + floorf((tag_h - PP - 2.0) * 0.5), pane.end.x - 12.0 - px, PP + 2.0), UiStyle.TEXT, "p12", PP, HORIZONTAL_ALIGNMENT_RIGHT)
	var frac: = 1.0
	var line: = "The top rank"
	if idx + 1 < AchUi.RANKS.size():
		var lo: int = AchUi.RANKS[idx][1]
		var hi: int = AchUi.RANKS[idx + 1][1]
		frac = float(pts - lo) / float(hi - lo)
		line = "%s points to %s" % [Store.commas(hi - pts), AchUi.RANKS[idx + 1][0]]
	var bar: = Control.new()
	bar.position = Vector2(tx, by)
	bar.size = Vector2(pane.end.x - 12.0 - tx, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect( func():
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), UiStyle.BG_SLOT)
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color("1d1913"), false, 1.0)
		bar.draw_rect(Rect2(1, 1, (bar.size.x - 2.0) * clampf(frac, 0.0, 1.0), bar.size.y - 2.0), r[2]))
	w.add_child(bar)
	_wtext(w, line, Rect2(tx, by + 10.0, pane.end.x - 12.0 - tx, PP + 2.0), UiStyle.MUTED, "p12", PP)



func _worn_window(at: Vector2) -> void :
	var w: = _window(at, WORN_SIZE, 30.0, WORN_SIZE.y - 8.0)
	_wtext(w, "Worn items", Rect2(20, 7, WORN_SIZE.x - 40.0, 22), UiStyle.GOLD, "b12", BP, HORIZONTAL_ALIGNMENT_CENTER)
	var r: = Rect2(13, 42, WORN_SIZE.x - 26.0, 74)
	var p: = _wplate(w, r, "", "", "")
	p.pressed.connect(_open_gear)
	var tex: = _image_texture(WORN_TAB_ICON)
	if tex != null:
		var k: = maxf(1.0, floorf(r.size.y * 0.8 / maxf(tex.get_width(), tex.get_height())))
		var icon: = _wicon(w, tex, Rect2((r.position + (r.size - tex.get_size() * k) * 0.5).round(), tex.get_size() * k))
		icon.stretch_mode = TextureRect.STRETCH_SCALE
	_wtext(w, "Click to see what you wear", Rect2(10, 121, WORN_SIZE.x - 20.0, PP + 4.0), UiStyle.TEXT, "p12", PP, HORIZONTAL_ALIGNMENT_CENTER)
	_gear_at = Vector2(at.x - 12.0, at.y)





func _wtext(parent: Control, s: String, r: Rect2, col: Color, kind: String, px: int, align: = HORIZONTAL_ALIGNMENT_LEFT, add: = true) -> Label:
	var l: = Label.new()
	var ls: = LabelSettings.new()
	ls.font = UiFont.get_scaled(kind)
	ls.font_size = px
	ls.font_color = col
	ls.shadow_color = Color(0, 0, 0)
	ls.shadow_offset = Vector2(1, 1)
	l.label_settings = ls
	l.text = s
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = r.position
	l.size = Vector2(r.size.x if r.size.x > 0.0 else ceilf(ls.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 1.0, r.size.y)
	l.texture_filter = _filter(px)
	if add:
		parent.add_child(l)
	_labels.append(l)
	return l


func _wicon(parent: Control, tex: Texture2D, r: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t



func _wplate(parent: Control, r: Rect2, title: String, sub: String, kind: String) -> Control:
	var p = Menu.Plate.new()
	p.polished = true
	p.kind = kind
	p.title = title
	p.sub = sub
	p.s = 0.5
	if title != "":
		p.row_px = Vector2i(BP, PP)
	p.position = r.position
	p.size = r.size
	p.texture_filter = _filter(BP)
	p.sub_filter = _filter(PP)
	parent.add_child(p)
	return p


static func _frame_texture() -> Texture2D:
	if _rule_tex == null:
		_rule_tex = ImageTexture.create_from_image(Bundle.image("res://assets/ui/slayer/selector_reference.png"))
	return _rule_tex



func _rule(parent: Control, r: Rect2) -> void :
	var tex: = _frame_texture()
	var c: = Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.draw.connect( func(): c.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, c.size), Rect2(64, 845, 820, 8)))
	parent.add_child(c)



func _page_rule(r: Rect2) -> void :
	_rule(_ui, Rect2(r.position * _f, r.size * _f))



func _filter(px: int) -> CanvasItem.TextureFilter:
	var k: = WIN_K * _f * px / 16.0
	return CanvasItem.TEXTURE_FILTER_NEAREST if absf(k - roundf(k)) < 0.01 else CanvasItem.TEXTURE_FILTER_LINEAR



func _play_button(r: Rect2) -> void :
	var p = _plate(r, "", "", "", true, 64)
	p.polished = true
	p.pressed.connect( func(): enter_requested.emit(""))
	var line: = "Enter the world of Skull Slayer"
	var sub_px: = _whole_px(32.0)
	if UiFont.get_scaled("b12").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px).x > (r.size.x - 24.0) * _f:
		line = "Enter the world\nof Skull Slayer"
	var box: = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	box.position = r.position * _f
	box.size = r.size * _f
	_ui.add_child(box)
	box.add_child(_crisp_label("PLAY", _whole_px(96.0), Color(1, 1, 1)))
	box.add_child(_crisp_label(line, sub_px, Color(1.0, 0.93, 0.66)))


func _crisp_label(s: String, px: int, col: Color) -> Label:
	var l: = Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiFont.hud(l, px, col)
	return l


func _whole_px(px: float) -> int:
	return maxi(16, int(px * _f / 16.0) * 16)



static func _gp(n: int) -> String:
	if n >= 1000000000:
		return "%.2fB" % (float(n) / 1000000000.0)
	if n >= 10000000:
		return "%.1fM" % (float(n) / 1000000.0)
	return preload("res://items_ui.gd")._fmt(n)


func _image_texture(path: String) -> Texture2D:
	var img: = Bundle.image(path)
	return ImageTexture.create_from_image(img) if img != null else null




func _open_gear() -> void :
	if _gear != null:
		return
	_gear_catcher = Control.new()
	_gear_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gear_catcher.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_close_gear())
	add_child(_gear_catcher)
	_gear = preload("res://items_ui.gd").new()
	_gear.view_only = true
	_gear.z_index = 30
	add_child(_gear)
	preload("res://panel_frame.gd").apply_layout(_gear.eq_panel)
	var slots: Array = profile.get("eq", [])
	if slots.size() < 28:
		slots = []
		slots.resize(28)
		slots.fill(0)
	_gear.on_eq({"items": slots})
	_gear.eq_panel.visible = true
	_place_gear()


func _close_gear() -> void :
	if _gear == null:
		return
	_gear.queue_free()
	_gear_catcher.queue_free()
	_gear = null
	_gear_catcher = null



func _place_gear() -> void :
	if _gear == null:
		return
	move_child(_gear_catcher, -1)
	move_child(_gear, -1)
	var k: = maxf(1.0, floorf(2.0 * _f))
	_gear.eq_panel.scale = Vector2(k, k)
	_gear.tooltip.scale = Vector2(k, k)
	_gear.eq_panel.position = (_gear_at * _f - Vector2(_gear.PANEL_SIZE.x * k, 0.0)).round()


func _input(event: InputEvent) -> void :
	if _gear != null and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_close_gear()
		get_viewport().set_input_as_handled()


func _plate(r: Rect2, title: String, sub: String, kind: String, go: bool, font_px: float, selected: = false, backdrop: = false) -> Control:
	var p = Menu.Plate.new()
	p.s = PLATE_S * _f
	p.title = title
	p.sub = sub
	p.kind = kind
	p.go = go
	p.font_px = font_px
	p.selected = selected
	p.interactive = not backdrop
	p.position = r.position * _f
	p.size = r.size * _f
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ui.add_child(p)
	if backdrop:
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _text(s: String, x: float, y: float, px: int, col: = UiStyle.TEXT, kind: = "b12", w: = 0.0, align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Label.new()
	l.text = s
	UiStyle.apply_px(l, kind, UiFont.snap(px * _f))
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(x, y) * _f
	if w > 0.0:
		l.size = Vector2(w, 0) * _f
		l.horizontal_alignment = align
	_ui.add_child(l)
	return l



func _vignette() -> void :
	var g: = Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.9))
	g.add_point(0.62, Color(0, 0, 0, 0.0))
	var t: = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 512
	t.height = 288
	var r: = TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(r)



func _open_makeover() -> void :
	if _makeover == null:
		_look_holder = LookHolder.new()
		add_child(_look_holder)
		_makeover = preload("res://makeover_ui.gd").new()
		_makeover.player = _look_holder
		add_child(_makeover)
		_makeover.command.connect( func(line: String): command.emit(line))
	_look_holder.look = profile.get("look", []).duplicate()
	_makeover.on_look({"open": 1})

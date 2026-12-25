extends Node3D



















const Body: = preload("res://character.gd")
const SkinFx: = preload("res://weapon_skin_fx.gd")
const HairStyle: = preload("res://hair_style.gd")
const NODE: = "CosmeticsFx"
const HAND_LABEL: = 50
const GRIP: = Vector3(-29.0, -96.0, 0.0)
const UNITS: = 0.0078125
const PET_SPOT: = Vector3(1.0, 0.0, 0.35)
const PET_CARDS: = "res://assets/ui/pets/"
static var _pet_cards: = {}
const HEAD_LABEL: = 1
const EYE_OUT: = 0.7
const EYE_GLOW: = 0.03
const FAR: = 30.0








const EYE_STYLES: = {
	"": {"pupil": 0, "pupil_r": 0.3, "glow": 1.8, "pulse": 0.15, "halo": 1.0, "halo_a": 0.9}, 
	"ember": {"pupil": 0, "pupil_r": 0.3, "glow": 2.2, "flicker": 0.35, "pulse": 0.1, "halo": 1.2, "halo_a": 1.0, "fx": "sparks", "fx_col": "ffc04a"}, 
	"frost": {"pupil": 0, "pupil_r": 0.28, "glow": 1.9, "pulse": 0.12, "halo": 1.2, "halo_a": 0.85, "fx": "mist", "fx_col": "d8f6ff"}, 
	"gold": {"pupil": 1, "pupil_r": 0.5, "glow": 2.0, "pulse": 0.12, "halo": 1.1, "halo_a": 0.9}, 
	"toxic": {"pupil": 0, "pupil_r": 0.32, "glow": 2.0, "pulse": 0.22, "halo": 1.1, "halo_a": 0.9, "fx": "drips"}, 
	"trail": {"pupil": 0, "pupil_r": 0.22, "glow": 2.6, "pulse": 0.1, "halo": 1.4, "halo_a": 1.0, "fx": "trail"}, 
	"void": {"pupil": 1, "pupil_r": 0.4, "dark": 1.0, "glow": 2.2, "pulse": 0.2, "halo": 1.1, "halo_a": 0.7}, 
	"sockets": {"pupil": 2, "pupil_r": 0.3, "glow": 1.0, "pulse": 0.25, "halo": 0.45, "halo_a": 0.6, "fx": "wisps", "fx_col": "ff5a1a"}, 
	"love": {"pupil": 3, "pupil_r": 0.3, "pc": "7a1236", "pe": 0.5, "glow": 1.9, "pulse": 0.3, "speed": 5.0, "halo": 1.2, "halo_a": 0.9, "fx": "hearts", "fx_col": "ff8fbd"}, 
	"starry": {"pupil": 4, "pupil_r": 0.3, "pc": "fff6c8", "pe": 2.4, "iris": 1, "c2": "fff6c8", "glow": 1.7, "pulse": 0.1, "halo": 1.1, "halo_a": 0.8, "halo_col": "5a78ff", "fx": "twinkle", "fx_col": "fff6c8"}, 
	"hypno": {"pupil": 0, "pupil_r": 0.14, "iris": 2, "c2": "28e6d7", "glow": 1.9, "pulse": 0.1, "halo": 1.2, "halo_a": 0.9}, 
	"clock": {"pupil": 0, "pupil_r": 0.0, "iris": 3, "glow": 1.7, "pulse": 0.08, "halo": 1.0, "halo_a": 0.8}, 
	"target": {"pupil": 5, "pupil_r": 0.3, "pc": "ff2830", "pe": 3.0, "glow": 1.6, "pulse": 0.1, "halo": 1.0, "halo_a": 0.7, "halo_col": "ff4048"}, 
	"glitch": {"pupil": 0, "pupil_r": 0.22, "iris": 4, "c2": "ff28c8", "glow": 2.2, "pulse": 0.1, "flicker": 0.2, "halo": 1.1, "halo_a": 0.8, "fx": "pixels", "fx_col": "28ebff"}, 
	"prism": {"pupil": 0, "pupil_r": 0.26, "iris": 5, "glow": 1.8, "pulse": 0.1, "halo": 1.3, "halo_a": 0.8, "fx": "twinkle", "fx_col": "ffffff", "drive": "prism"}, 
	"vital": {"pupil": 0, "pupil_r": 0.3, "glow": 2.0, "pulse": 0.16, "halo": 1.2, "halo_a": 0.9, "drive": "vital"}, 
}
const HALO_PULSE: = 2.4

var cs: = {}
var character: Node3D
var _glow: OmniLight3D
var _aura: CPUParticles3D
var _eyes: Array = []
var _trails: Array = []
var _drive: = ""
var _style: = {}
var _vital: = -1
var _halo_a: Array = []
var _pet: Node3D
var _t: = 0.0




static func look(base: Array, wear: Variant) -> Array:
	var out: = _look(base, wear)
	var d: Dictionary = wear if wear is Dictionary else {}
	if HairStyle.key_of(str(d.get("hair", ""))) == "" and int(HairStyle.fx_of(str(d.get("hairfx", "")))[0]) > 0\
	and out.size() == Body.LOOK_SIZE and not HairStyle.kit_hair(out).is_empty():
		out = out.duplicate()
		out.append(1)
	return out


static func _look(base: Array, wear: Variant) -> Array:
	var asset: = str((wear as Dictionary).get("hair", "")) if wear is Dictionary else ""
	var eyes: = wear is Dictionary and str((wear as Dictionary).get("eyes", "")).begins_with("eyes:")
	if HairStyle.key_of(asset) != "":
		return HairStyle.bald(base.duplicate() if base.size() >= Body.LOOK_SIZE else Body.default_look(0))
	if not asset.begins_with("hair:") and not (eyes and base.size() < Body.LOOK_SIZE):
		return base
	var out: Array = base.duplicate() if base.size() >= Body.LOOK_SIZE else Body.default_look(0)
	if not asset.begins_with("hair:"):
		return out
	var p: = asset.split(":")
	var style: = int(p[1]) if p.size() > 1 else 0
	var colour: = int(p[2]) if p.size() > 2 else -1
	var kits: Array = Body.kits_of(0, int(out[0]))
	if style > 0 and style <= kits.size():
		out[1] = kits[style - 1]
	if colour >= 0 and colour < Body.palette_size(0):
		out[8] = colour
	return out



static func apply(visual: Node3D, wear: Variant) -> void :
	if visual == null or not is_instance_valid(visual):
		return
	var d: Dictionary = wear if wear is Dictionary else {}
	HairStyle.apply(visual, str(d.get("hair", "")), str(d.get("hairfx", "")))
	preload("res://wings.gd").apply(visual, str(d.get("wings", "")))
	var drawn: = {}
	for k in ["glow", "eyes", "aura", "pet"]:
		var slot: String = "weapon" if k == "glow" else k
		var a: = str(d.get(slot, ""))
		if a.begins_with(k + ":") or (k == "pet" and a.begins_with("npc:")):
			drawn[slot] = a
	if not drawn.has("eyes") and visual.has_method("set_eyes") and int(visual.get("eye_mode")) != 0:
		visual.call("set_eyes", Color.WHITE, Color.WHITE, 0)
	var fx: Node = visual.get_node_or_null(NODE)
	if drawn.is_empty():
		if fx != null:
			fx.queue_free()
		return
	if fx == null:
		fx = load("res://cosmetics_fx.gd").new()
		fx.name = NODE
		visual.add_child(fx)
	fx.call("set_wear", visual, drawn)



static func pet_card(asset: String) -> Texture2D:
	var id: = int(asset.get_slice(":", 1))
	if not _pet_cards.has(id):
		var img: Image = preload("res://asset_bundle.gd").image(PET_CARDS + "%d.png" % id)
		_pet_cards[id] = ImageTexture.create_from_image(img) if img != null else null
	return _pet_cards[id]


static func colour_of(asset: String) -> Color:
	var hex: = asset.get_slice(":", 1).get_slice(",", 0)
	return Color.html("#" + hex) if hex.is_valid_html_color() else Color.WHITE



static func eyes_of(asset: String) -> Array:
	var cols: = asset.get_slice(":", 1).split(",")
	var a: = Color.html("#" + cols[0]) if cols[0].is_valid_html_color() else Color.WHITE
	var b: = Color.html("#" + cols[1]) if cols.size() > 1 and cols[1].is_valid_html_color() else a
	return [a, b, asset.get_slice(":", 2) if asset.get_slice_count(":") > 2 else ""]


func set_wear(owner_character: Node3D, drawn: Dictionary) -> void :
	character = owner_character
	if drawn == cs:
		return
	cs = drawn
	for c in get_children():
		c.queue_free()
	_glow = null
	_aura = null
	_eyes = []
	_trails = []
	_halo_a = []
	_drive = ""
	_style = {}
	_vital = -1
	_pet = null
	if cs.has("weapon"):
		_glow = OmniLight3D.new()
		_glow.light_color = colour_of(cs["weapon"])
		_glow.light_energy = 1.1
		_glow.omni_range = 1.4
		add_child(_glow)
	if cs.has("eyes"):
		var e: Array = eyes_of(cs["eyes"])
		var style: Dictionary = EYE_STYLES.get(e[2], EYE_STYLES[""])
		if character.has_method("set_eyes"):
			character.call("set_eyes", e[0], e[1], 2 if int(style.get("pupil", 0)) == 2 else 1, style)
		var level: = _quality()
		_drive = str(style.get("drive", ""))
		_style = style
		var c2: Color = Color.html("#" + str(style["c2"])) if str(style.get("c2", "")).is_valid_html_color() else Color.WHITE
		for side in 2:
			var c: Color = e[side]
			if str(style.get("halo_col", "")).is_valid_html_color():
				c = Color.html("#" + str(style["halo_col"]))
			var g: = _glow_quad(EYE_GLOW * float(style.get("halo", 1.0)), c)
			add_child(g)
			_eyes.append(g)
			_halo_a.append(Color(c, float(style.get("halo_a", 0.9))))
			var fx: = str(style.get("fx", ""))
			var fc: Color = Color.html("#" + str(style["fx_col"])) if str(style.get("fx_col", "")).is_valid_html_color() else c
			var t: CPUParticles3D = null
			if fx == "trail":
				t = _trail(c)
			elif fx != "" and level > 0:
				t = _eye_fx(fx, fc, level, c2)
			if t != null:
				add_child(t)
				_trails.append(t)
	if cs.has("aura"):
		var aura: Node3D = preload("res://aura_styles.gd").make(cs["aura"], character)
		if aura != null:
			add_child(aura)
		else:
			_aura = _particles(colour_of(cs["aura"]))
			add_child(_aura)
	if cs.has("pet") and String(cs["pet"]).begins_with("npc:"):
		var c: = Body.new()
		var nid: = int(String(cs["pet"]).get_slice(":", 1))
		var ok: = FileAccess.file_exists("res://assets/npc/npc_%d.json" % nid) and c.load_from(preload("res://asset_path.gd").of("res://assets/npc/npc_%d.json" % nid))
		if not ok:
			var pack = preload("res://npc_pack.gd").shared()
			var built: Array = pack.build(nid) if pack.has(nid) else []
			ok = not built.is_empty() and c.load_from_data("npcpack:%d" % nid, built[0], built[1])
		if ok:
			c.play("ready")
			_pet = c
			_pet.position = PET_SPOT
			_pet.rotation.y = PI * 0.5
			add_child(_pet)
		else:
			c.free()
	elif cs.has("pet"):
		_pet = Node3D.new()
		var orb: = _dot(0.09, colour_of(cs["pet"]))
		_pet.add_child(orb)
		var light: = OmniLight3D.new()
		light.light_color = colour_of(cs["pet"])
		light.light_energy = 0.6
		light.omni_range = 1.2
		_pet.add_child(light)
		add_child(_pet)



func _glow_quad(size: float, colour: Color) -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	var q: = QuadMesh.new()
	q.size = Vector2(size, size)
	m.mesh = q
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = SkinFx._soft()
	mat.albedo_color = colour
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m



func _trail(colour: Color) -> CPUParticles3D:
	var p: = CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 0.45
	p.local_coords = false
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	var grad: = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(colour, 0.55), Color(colour, 0.0)])
	p.color_ramp = grad
	var curve: = Curve.new()
	curve.add_point(Vector2(0, 1.0))
	curve.add_point(Vector2(1, 0.3))
	p.scale_amount_curve = curve
	var quad: = QuadMesh.new()
	quad.size = Vector2(0.016, 0.016)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = SkinFx._soft()
	quad.material = mat
	p.mesh = quad
	return p




func _eye_fx(kind: String, colour: Color, level: int, colour2: = Color.WHITE) -> CPUParticles3D:
	var p: = CPUParticles3D.new()
	var many: = 1.0 if level >= 2 else 0.5
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.008
	var size: = 0.012
	var start: = 0.9
	var tex: Texture2D = SkinFx._soft()
	var fade_in: = false
	match kind:
		"sparks":
			p.amount = int(6 * many)
			p.lifetime = 0.7
			p.direction = Vector3.UP
			p.spread = 30.0
			p.gravity = Vector3(0, 0.12, 0)
			p.initial_velocity_min = 0.06
			p.initial_velocity_max = 0.14
			size = 0.008
		"mist":
			p.amount = int(8 * many)
			p.lifetime = 1.4
			p.direction = Vector3(0, -0.3, 1)
			p.spread = 50.0
			p.gravity = Vector3(0, -0.02, 0)
			p.initial_velocity_min = 0.01
			p.initial_velocity_max = 0.04
			size = 0.03
			start = 0.25
		"drips":
			p.amount = int(3 * many)
			p.lifetime = 0.9
			p.direction = Vector3.DOWN
			p.spread = 5.0
			p.gravity = Vector3(0, -0.35, 0)
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.01
			size = 0.009
		"wisps":
			p.amount = int(5 * many)
			p.lifetime = 1.0
			p.direction = Vector3.UP
			p.spread = 20.0
			p.gravity = Vector3(0, 0.05, 0)
			p.initial_velocity_min = 0.03
			p.initial_velocity_max = 0.07
			p.angular_velocity_min = -90.0
			p.angular_velocity_max = 90.0
			size = 0.014
			start = 0.7
		"hearts":
			p.amount = int(4 * many)
			p.lifetime = 1.6
			p.direction = Vector3.UP
			p.spread = 25.0
			p.gravity = Vector3(0, 0.04, 0)
			p.initial_velocity_min = 0.03
			p.initial_velocity_max = 0.07
			size = 0.026
			tex = _px_tex("heart")
		"twinkle":
			p.amount = int(5 * many)
			p.lifetime = 0.9
			p.emission_sphere_radius = 0.07
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.0
			size = 0.022
			tex = _px_tex("star")
			fade_in = true
		"pixels":
			p.amount = int(7 * many)
			p.lifetime = 0.55
			p.emission_sphere_radius = 0.03
			p.direction = Vector3.UP
			p.spread = 180.0
			p.gravity = Vector3(0, -0.12, 0)
			p.initial_velocity_min = 0.02
			p.initial_velocity_max = 0.07
			size = 0.012
			tex = _px_tex("square")
			start = 1.0
	p.amount = maxi(p.amount, 1)
	var grad: = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	grad.colors = PackedColorArray([Color(colour, start), Color(colour, start), Color(colour, 0.0)])
	if fade_in:
		grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		grad.colors = PackedColorArray([Color(colour, 0.0), Color(colour, start), Color(colour, 0.0)])
	if kind == "pixels":
		grad.colors = PackedColorArray([Color(1, 1, 1, start), Color(1, 1, 1, start), Color(1, 1, 1, 0.0)])
		var pick: = Gradient.new()
		pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		pick.offsets = PackedFloat32Array([0.0, 0.5])
		pick.colors = PackedColorArray([colour, colour2])
		p.color_initial_ramp = pick
	p.color_ramp = grad
	var quad: = QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	if tex != SkinFx._soft():
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	quad.material = mat
	p.mesh = quad
	return p



static var _px_cache: = {}
static func _px_tex(kind: String) -> Texture2D:
	if _px_cache.has(kind):
		return _px_cache[kind]
	var rows: Array = {"heart": ["01010", "11111", "11111", "01110", "00100"], "star": ["00100", "00100", "11111", "00100", "00100"], "square": ["11", "11"]}[kind]
	var img: = Image.create(str(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in str(rows[y]).length():
			if str(rows[y])[x] == "1":
				img.set_pixel(x, y, Color.WHITE)
	var t: = ImageTexture.create_from_image(img)
	_px_cache[kind] = t
	return t





static func eye_icon(asset: String) -> Texture2D:
	var e: Array = eyes_of(asset)
	var st: Dictionary = EYE_STYLES.get(e[2], EYE_STYLES[""])
	var img: = Image.create(EYE_ICON.x, EYE_ICON.y, false, Image.FORMAT_RGBA8)
	for side in 2:
		_icon_eye(img, Vector2i(12 if side == 0 else 32, 12), e[side], st)
	var fx: = str(st.get("fx", ""))
	var fc: Color = Color.html("#" + str(st["fx_col"])) if str(st.get("fx_col", "")).is_valid_html_color() else (e[0] as Color)
	for side in 2:
		var cx: = 12 if side == 0 else 32
		var col: Color = fc if str(st.get("fx_col", "")) != "" else (e[side] as Color)
		match fx:
			"sparks":
				for p in [Vector3(-3, 2, 1.0), Vector3(2, 4, 0.7), Vector3(5, 0, 0.5)]:
					_icon_px(img, cx + int(p.x), int(p.y), Color(col, p.z))
			"mist":
				for p in [Vector2i(-4, 20), Vector2i(-1, 21), Vector2i(2, 20), Vector2i(5, 22), Vector2i(0, 23), Vector2i(3, 22)]:
					_icon_px(img, cx + p.x, p.y, Color(col, 0.35))
			"drips":
				for y in range(19, 22):
					_icon_px(img, cx + 1, y, Color(col, 0.9))
				for p in [Vector2i(0, 22), Vector2i(1, 22), Vector2i(0, 23), Vector2i(1, 23)]:
					_icon_px(img, cx + p.x, p.y, Color(col, 0.9))
			"trail":
				for i in 8:
					_icon_px(img, cx - 7 - i, 12 - (i / 3), Color(col, 0.6 * (1.0 - i / 8.0)))
					_icon_px(img, cx - 7 - i, 13 - (i / 3), Color(col, 0.35 * (1.0 - i / 8.0)))
			"wisps":
				for p in [Vector3(-1, 4, 0.8), Vector3(1, 2, 0.6), Vector3(0, 0, 0.4)]:
					_icon_px(img, cx + int(p.x), int(p.y), Color(col, p.z))
			"hearts":
				for p in [Vector2i(-2, 2), Vector2i(3, 1)]:
					for q in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]:
						_icon_px(img, cx + p.x + q.x, p.y + q.y, Color(col, 0.85))
			"twinkle":
				for p in [Vector2i(-8, 3), Vector2i(8, 6), Vector2i(2, 21)]:
					for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						_icon_px(img, cx + p.x + q.x, p.y + q.y, Color(col, 0.8))
			"pixels":
				var c2: = _style_col(st, "c2", Color.WHITE)
				for k in 5:
					var p: = Vector2i(cx - 9 + k * 4, 1 + (k * 7) % 5 if k % 2 == 0 else 22 - (k * 3) % 3)
					_icon_px(img, p.x, p.y, Color(col if k % 2 == 0 else c2, 0.9))
					_icon_px(img, p.x + 1, p.y, Color(col if k % 2 == 0 else c2, 0.9))
	return ImageTexture.create_from_image(img)


const EYE_ICON: = Vector2i(44, 24)



static func _icon_eye(img: Image, at: Vector2i, c: Color, st: Dictionary) -> void :
	if int(st.get("iris", 0)) != 0 or int(st.get("pupil", 0)) >= 3:
		_icon_eye_look(img, at, c, st)
		return
	var pupil: = int(st.get("pupil", 0))
	var pr: = float(st.get("pupil_r", 0.3)) * 6.0 + 0.6
	var dark: = float(st.get("dark", 0.0))
	var halo: = float(st.get("halo_a", 0.9)) * clampf(float(st.get("halo", 1.0)), 0.4, 1.4) * 0.45
	for y in range(-11, 11):
		for x in range(-11, 11):
			var d: = Vector2(x + 0.5, y + 0.5).length()
			if d <= 10.5:
				_icon_px(img, at.x + x, at.y + y, Color(c, halo * pow(1.0 - d / 10.5, 2.0)))
			if pupil == 2:
				if d <= 6.0:
					_icon_px(img, at.x + x, at.y + y, Color(0.05, 0.04, 0.04))
				if d <= 1.6:
					_icon_px(img, at.x + x, at.y + y, c.lightened(0.3))
				elif d <= 2.9:
					_icon_px(img, at.x + x, at.y + y, Color(c, 0.5))
				continue
			if d > 6.0:
				continue
			var iris: = c.lerp(Color(0.04, 0.04, 0.05), dark)
			if dark > 0.0 and d > 4.2:
				iris = c.lightened(0.15)
			elif dark == 0.0 and d > 4.7:
				iris = c.darkened(0.35)
			_icon_px(img, at.x + x, at.y + y, iris)
			var in_pupil: = absf(x + 0.5) <= 1.0 and absf(y + 0.5) <= 4.5 if pupil == 1 else d <= pr
			if in_pupil:
				_icon_px(img, at.x + x, at.y + y, Color(0.02, 0.02, 0.02))
			elif (x == -3 or x == -2) and (y == -3 or y == -2):
				_icon_px(img, at.x + x, at.y + y, Color(1, 1, 1, 0.9))


const PUP_HEART: = [0, 0, 54, 126, 60, 24, 0, 0]
const PUP_STAR: = [0, 0, 24, 60, 60, 24, 0, 0]


static func _style_col(st: Dictionary, key: String, fallback: Color) -> Color:
	return Color.html("#" + str(st[key])) if str(st.get(key, "")).is_valid_html_color() else fallback




static func _icon_eye_look(img: Image, at: Vector2i, c: Color, st: Dictionary) -> void :
	var kind: = int(st.get("iris", 0))
	var pupil: = int(st.get("pupil", 0))
	var c2: = _style_col(st, "c2", Color.WHITE)
	var pc: = _style_col(st, "pc", Color(0.02, 0.02, 0.02))
	var halo_c: = _style_col(st, "halo_col", c)
	var halo: = float(st.get("halo_a", 0.9)) * clampf(float(st.get("halo", 1.0)), 0.4, 1.4) * 0.45
	for y in range(-11, 11):
		for x in range(-11, 11):
			var d: = Vector2(x + 0.5, y + 0.5).length()
			if d <= 10.5:
				_icon_px(img, at.x + x, at.y + y, Color(halo_c, halo * pow(1.0 - d / 10.5, 2.0)))
			if x < -8 or x >= 8 or y < -8 or y >= 8:
				continue
			var q: = Vector2(floorf((x + 0.5) / 2.0) + 0.5, floorf((y + 0.5) / 2.0) + 0.5) / 4.0
			if q.length() > 1.06:
				continue
			var cell: = Vector2i(int(floorf(q.x * 4.0)) + 4, int(floorf(q.y * 4.0)) + 4)
			var inside: = cell.x >= 0 and cell.x < 8 and cell.y >= 0 and cell.y < 8
			var r: = q.length()
			var ang: = atan2(q.y, q.x) / TAU
			var iris: = c
			match kind:
				0:
					iris = c.darkened(0.35) if r > 0.75 else c
				1:
					var h: = fposmod(sin(Vector2(cell).dot(Vector2(12.9898, 78.233))) * 43758.5453, 1.0)
					iris = c2 if h > 0.9 else c.darkened(0.45)
				2:
					iris = c if fposmod(ang * 2.0 + r * 1.8, 1.0) < 0.5 else c2
				3:
					iris = c.darkened(0.1)
					if r > 0.9:
						iris = c.darkened(0.45) if int(floorf((ang + 0.5) * 12.0)) % 2 == 0 else c
					elif r > 0.7:
						iris = c.darkened(0.55)
					if (q.y < 0.0 and q.y > -0.7 and absf(q.x) < 0.16) or r < 0.2:
						iris = c.darkened(0.8)
				4:
					var row: = fposmod(sin(Vector2(float(cell.y), 1.0).dot(Vector2(12.9898, 78.233))) * 43758.5453, 1.0)
					iris = c2 if row > 0.82 else (Color(0.02, 0.02, 0.03) if row < 0.1 else c)
				5:
					iris = Color.from_hsv(fposmod(ang + 0.5, 1.0), 0.8, 1.0)
			var in_pupil: = false
			match pupil:
				3:
					in_pupil = inside and ((PUP_HEART[cell.y] >> (7 - cell.x)) & 1) == 1
				4:
					in_pupil = inside and ((PUP_STAR[cell.y] >> (7 - cell.x)) & 1) == 1
				5:
					in_pupil = (r >= 0.46 and r <= 0.7) or (r < 0.2) or ((absf(q.x) < 0.13 or absf(q.y) < 0.13) and r > 0.7 and r <= 1.05)
				_:
					in_pupil = r <= float(st.get("pupil_r", 0.3))
			if in_pupil:
				_icon_px(img, at.x + x, at.y + y, pc)
			else:
				_icon_px(img, at.x + x, at.y + y, iris)
				if (kind == 0 or kind == 5) and (q - Vector2(-0.375, -0.375)).length() <= 0.2:
					_icon_px(img, at.x + x, at.y + y, Color(1, 1, 1, 0.9))


static func _icon_px(img: Image, x: int, y: int, col: Color) -> void :
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, img.get_pixel(x, y).blend(col))



func _quality() -> int:
	var scene: = get_tree().current_scene if is_inside_tree() else null
	var gfx = scene.get("gfx") if scene != null else null
	return int(gfx.quality) if gfx != null else 2



func _dot(radius: float, colour: Color) -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	var s: = SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 12
	s.rings = 6
	m.mesh = s
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colour.lightened(0.25)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _particles(colour: Color) -> CPUParticles3D:
	var p: = CPUParticles3D.new()
	p.amount = 18
	p.lifetime = 1.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.position = Vector3(0, 0.8, 0)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 0.35, 0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.2
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var curve: = Curve.new()
	curve.add_point(Vector2(0, 0.2))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curve
	var quad: = QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = SkinFx._soft()
	mat.albedo_color = colour
	quad.material = mat
	p.mesh = quad
	return p




func _drive_eyes() -> void :
	var col: = Color.WHITE
	if _drive == "prism":
		col = Color.from_hsv(fposmod(_t * 0.12, 1.0), 0.8, 1.0)
	else:
		var f: = clampf(float(character.get_meta("hp_frac", 1.0)), 0.0, 1.0) if character != null and is_instance_valid(character) else 1.0
		col = Color.from_hsv(0.33 * f, 0.85, 1.0)
		var step: = roundi(f * 20.0)
		if step != _vital and character != null and is_instance_valid(character) and character.has_method("set_eyes"):
			_vital = step
			var st: = _style.duplicate()
			st["speed"] = 2.4 + maxf(0.0, 0.6 - f) * 8.0
			character.call("set_eyes", col, col, 1, st)
	for side in _halo_a.size():
		_halo_a[side] = Color(col, (_halo_a[side] as Color).a)


func _process(delta: float) -> void :
	_t += delta
	var cam: = get_viewport().get_camera_3d() if is_inside_tree() else null
	var near: = cam == null or cam.global_position.distance_to(global_position) < FAR
	var formed: bool = character != null and is_instance_valid(character) and character.get("_npc_form") != null
	visible = near and not formed
	if not visible:
		return
	if _pet != null and not _pet is Body:
		_pet.position = Vector3(0.55, 0.75 + sin(_t * 2.6) * 0.08, -0.25)
	if _glow != null and character != null and is_instance_valid(character):
		var q: = SkinFx.label_transform(character, HAND_LABEL) * GRIP
		_glow.position = Vector3(q.x, - q.y, - q.z) * UNITS
	if not _eyes.is_empty() and character != null and is_instance_valid(character):
		var at: Array = character.call("eye_centres") if character.has_method("eye_centres") else []
		var shown: bool = not at.is_empty()
		var head: = SkinFx.label_transform(character, HEAD_LABEL)
		var beat: = 1.0 + 0.25 * sin(_t * HALO_PULSE)
		if _drive != "":
			_drive_eyes()
		for side in 2:
			(_eyes[side] as Node3D).visible = shown
			if side < _halo_a.size():
				var h: Color = _halo_a[side]
				((_eyes[side] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(h.r, h.g, h.b, h.a * clampf(beat, 0.0, 1.0))
				(_eyes[side] as Node3D).scale = Vector3.ONE * beat
			if side < _trails.size():
				(_trails[side] as CPUParticles3D).emitting = shown
			if not shown:
				continue
			var q: = head * ((at[side] as Vector3) - Vector3(0, 0, EYE_OUT))
			(_eyes[side] as Node3D).position = Vector3(q.x, - q.y, - q.z) * UNITS
			if side < _trails.size():
				(_trails[side] as CPUParticles3D).position = (_eyes[side] as Node3D).position

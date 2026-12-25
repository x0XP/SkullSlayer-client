extends Node3D










const LAYOUT: = "res://hub_layout.txt"
const UiFont: = preload("res://ui_font.gd")
const Zipline: = preload("res://zipline.gd")
const PORTAL_PLACES: = ["duel", "lms", "bosses"]
const PORTAL_LABEL_LIFT: = 9.0
const AWAY_MARGIN: = 24.0

var bounds: = Rect2()
var spawn: = Vector2.ZERO
var places: Array = []
var pads: Array = []
var solids: Array = []
var fires: Array = []
var signs: Array = []
var emblems: Array = []
var seats: = {}
var locs: Array = []
var people: Array = []




const SHOP_ICONS: = {"hub_shop_melee_weapons": 16, "hub_shop_melee_armour": 14, "hub_shop_ranged": 17, "hub_shop_mage": 13, 
	"hub_shop_tools": 3, "hub_shop_food": 36, "hub_shop_potions": 20}
const ROLE_ICONS: = {"npc": 5, "exchange": 83, "master": 51}
const LOC_ICONS: = {31858: 19}
const LOC_NAMED: = [31858, 39651, 13161]
var _flames: Array = []
var _fire_lights: Array = []
var _ft: = 0.0
var loaded: = false
var combat_dummies: Array[Vector2] = []
var player: Node3D
var _marks: Array = []
var _t: = 0.0
static var show_people_names: = true
var _people_labels: = {}
var zipline: = false
var _rope: MeshInstance3D


func load_layout() -> bool:
	var f: = FileAccess.open(LAYOUT, FileAccess.READ)
	if f == null:
		push_warning("hub_layout.txt is missing: no hub")
		return false
	for raw in f.get_as_text().split("\n"):
		var line: = raw.get_slice("#", 0).strip_edges()
		if line == "":
			continue
		var p: = line.split(" ", false)
		match p[0]:
			"bounds":
				bounds = Rect2(float(p[1]), float(p[2]), float(p[3]) - float(p[1]) + 1.0, float(p[4]) - float(p[2]) + 1.0)
			"spawn":
				spawn = Vector2(float(p[1]), float(p[2]))
			"place":
				places.append({"id": p[1], "x": float(p[2]), "y": float(p[3]), "label": " ".join(p.slice(4))})
			"solid":
				solids.append([float(p[1]), float(p[2]), float(p[1]) + float(p[3]), float(p[2]) + float(p[4])])
			"fire":
				fires.append(Vector2(float(p[1]), float(p[2])))
			"sign":
				signs.append({"x": float(p[1]), "y": float(p[2]), "face": float(p[3]), "arrow": p[4], "lift": float(p[5]), "letter": float(p[6]), "text": " ".join(p.slice(7))})
			"seat":
				var spots: Array = []
				for i in range(2, p.size(), 3):
					spots.append(Vector3(float(p[i]), float(p[i + 1]), float(p[i + 2])))
				seats[p[1]] = spots
			"loc":
				var w: = int(p[5]) if p.size() > 5 else 1
				var l: = int(p[6]) if p.size() > 6 else 1
				locs.append({"id": int(p[1]), "x": int(p[2]), "y": int(p[3]), "bearing": int(p[4]), "w": w, "l": l})
				people.append({"x": int(p[2]) + w * 0.5, "y": int(p[3]) + l * 0.5, "label": " ".join(p.slice(7)) if int(p[1]) in LOC_NAMED else "", "icon": int(LOC_ICONS.get(int(p[1]), -1))})
			"vendor":
				var kind: String = p[1].trim_prefix("hub_shop_").replace("_", " ").capitalize()
				var label: String = " ".join(p.slice(7)) if not p[1].begins_with("hub_shop_") else "%s (%s)" % [" ".join(p.slice(7)), kind]
				people.append({"x": float(p[3]), "y": float(p[4]), "label": label, "icon": int(SHOP_ICONS.get(p[1], -1))})
			"npc", "npcface":
				if int(p[1]) == 2668:
					combat_dummies.append(Vector2(float(p[2]), float(p[3])))
				else:
					people.append({"x": float(p[2]), "y": float(p[3]), "label": "", "icon": ROLE_ICONS["npc"]})
			"master":
				people.append({"x": float(p[3]), "y": float(p[4]), "label": " ".join(p.slice(7)), "icon": ROLE_ICONS["master"]})
			"exchange", "teleporter", "makeover":
				people.append({"x": float(p[2]), "y": float(p[3]), "label": " ".join(p.slice(6)), "icon": int(ROLE_ICONS.get(p[0], -1))})
			"emblem":
				emblems.append({"x": float(p[1]), "y": float(p[2]), "z": float(p[3]), "yaw": float(p[4]), "scale": float(p[5]), "kind": p[6]})
			"pad":
				pads.append({"x": float(p[1]), "y": float(p[2]), "w": float(p[3]), "h": float(p[4]), "label": " ".join(p.slice(7))})
			"zipline":
				Zipline.a = Vector2(float(p[1]), float(p[2]))
				Zipline.b = Vector2(float(p[3]), float(p[4]))
				pads.append({"x": float(p[1]) - 1.0, "y": float(p[2]) - 1.0, "w": 2.0, "h": 2.0, "label": " ".join(p.slice(5))})
				zipline = true
	loaded = bounds.size.x > 0.0
	return loaded



func near(id: String, east: float, north: float, reach: float) -> bool:
	for pl in places:
		if pl["id"] == id:
			return Vector2(east, north).distance_to(Vector2(pl["x"], pl["y"])) <= reach
	return false



func contains(east: float, north: float) -> bool:
	return loaded and bounds.has_point(Vector2(east, north))


func near_combat_dummy(east: float, north: float) -> bool:
	for point in combat_dummies:
		if point.distance_to(Vector2(east, north)) <= 8.0:
			return true
	return false


func setup(p: Node3D) -> void :
	player = p
	if not loaded and not load_layout():
		return
	player.confine = bounds
	player.extra_solids = solids
	for f in fires:
		_marks.append([_campfire(), f.x, f.y, 0.0])
	for sg in signs:
		_marks.append([_signpost(sg["face"], sg["arrow"], sg["lift"], sg["letter"], sg["text"]), sg["x"], sg["y"], 0.0])
	for em in emblems:
		if em["kind"] == "monster":
			var e: = _monster_emblem()
			e.position = Vector3(em["x"], em["z"], - em["y"])
			e.rotation.y = deg_to_rad(em["yaw"])
			e.scale = Vector3.ONE * float(em["scale"])
	for pl in places:
		var lift: = PORTAL_LABEL_LIFT if str(pl["id"]) in PORTAL_PLACES else 3.6
		var floor_y: = - INF
		if pl["id"] == "bosses":
			for em in emblems:
				floor_y = maxf(floor_y, float(em["z"]) + 2.7)
		_name_label(str(pl["label"]), Color(1.0, 0.92, 0.0), pl["x"], pl["y"], lift, floor_y)
	for pe in people:
		if str(pe["label"]) != "":
			_name_label(str(pe["label"]), Color(1.0, 1.0, 0.0), pe["x"], pe["y"], 2.6, - INF, 0.0011)
			_people_labels[_marks[_marks.size() - 1][0]] = true
	for pd in pads:
		var own_loc: = false
		for lc in locs:
			own_loc = own_loc or Rect2(pd["x"], pd["y"], pd["w"], pd["h"]).has_point(Vector2(lc["x"] + 0.5, lc["y"] + 0.5))
		if own_loc:
			_name_label(str(pd["label"]).get_slice(" (", 0), Color(1.0, 0.596, 0.122), pd["x"] + pd["w"] * 0.5, pd["y"] + pd["h"] * 0.5, 3.6)
			continue
		var plate: = MeshInstance3D.new()
		var pm: = PlaneMesh.new()
		pm.size = Vector2(pd["w"], pd["h"])
		plate.mesh = pm
		var gm: = StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.albedo_color = Color(1.7, 0.3, 0.2, 0.75)
		plate.material_override = gm
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plate)
		_marks.append([plate, pd["x"] + pd["w"] * 0.5, pd["y"] + pd["h"] * 0.5, 0.06])
		_name_label(str(pd["label"]).get_slice(" (", 0), Color(1.0, 0.596, 0.122), pd["x"] + pd["w"] * 0.5, pd["y"] + pd["h"] * 0.5, PORTAL_LABEL_LIFT)
	_place_marks()





func _name_label(text: String, col: Color, east: float, north: float, lift: float, floor_y: = - INF, pixel: = 0.0022) -> void :
	var l: = Label.new()
	l.text = text
	UiFont.hud(l, 32, col)
	var vp: = SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	vp.add_child(l)
	vp.size = Vector2i(UiFont.get_font("b12").get_string_size(text).x * 2.0 + 6.0, 38)
	var sp: = Sprite3D.new()
	sp.texture = vp.get_texture()
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.fixed_size = true
	sp.pixel_size = pixel
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sp.shaded = false
	sp.no_depth_test = true
	sp.render_priority = 100
	add_child(sp)
	_marks.append([sp, east, north, lift, floor_y])



func _place_marks() -> void :
	for m in _marks:
		var h: float = player.height_at(float(m[1]), float(m[2])) if player != null else 0.0
		var y: = h + float(m[3])
		if m.size() > 4:
			y = maxf(y, float(m[4]))
		(m[0] as Node3D).position = Vector3(float(m[1]), y, - float(m[2]))


const POST_H: = 3.0
var _posts: Array = []


func _zip_post() -> Node3D:
	var root: = Node3D.new()
	var wood: = _solid_mat(Color(0.36, 0.25, 0.14), 1.0)
	var dark: = _solid_mat(Color(0.24, 0.17, 0.1), 1.0)
	var parts: = [[Vector3(0.26, POST_H, 0.26), Vector3(0, POST_H * 0.5, 0), Vector3.ZERO, wood], 
		[Vector3(0.5, 0.18, 0.5), Vector3(0, 0.09, 0), Vector3.ZERO, dark], 
		[Vector3(0.36, 0.14, 0.36), Vector3(0, POST_H - 0.07, 0), Vector3.ZERO, dark], 
		[Vector3(0.12, 1.3, 0.12), Vector3(0.38, 0.55, 0), Vector3(0, 0, 0.6), wood], 
		[Vector3(0.12, 1.3, 0.12), Vector3(-0.38, 0.55, 0), Vector3(0, 0, -0.6), wood]]
	for pt in parts:
		var mi: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = pt[0]
		mi.mesh = bm
		mi.position = pt[1]
		mi.rotation = pt[2]
		mi.material_override = pt[3]
		root.add_child(mi)
	add_child(root)
	return root




func _rope_step() -> void :
	if not zipline or player == null:
		return
	var ha: float = player.height_at(Zipline.a.x, Zipline.a.y)
	var hb: float = player.height_at(Zipline.b.x, Zipline.b.y)
	if _rope != null and absf(ha - Zipline.ha) < 0.01 and absf(hb - Zipline.hb) < 0.01:
		return
	Zipline.ha = ha
	Zipline.hb = hb
	Zipline.on = true

	var tops: Array[Vector3] = []
	for top in [true, false]:
		var at: Vector2 = Zipline.post_at(top)
		var end_h: = ha if top else hb
		var g: float = player.height_at(at.x, at.y)
		if absf(g - end_h) > 1.5:
			g = end_h
		tops.append(Vector3(at.x, end_h + Zipline.GRIP + Zipline.POST_UP, - at.y))
		if _posts.size() < 2:
			_posts.append(_zip_post())
		var post: Node3D = _posts[0 if top else 1]
		post.position = Vector3(at.x, g, - at.y)
		post.scale.y = (tops[-1].y - g) / POST_H
		post.rotation.y = atan2(Zipline.b.x - Zipline.a.x, - (Zipline.b.y - Zipline.a.y)) + PI * 0.5
	Zipline.post_a = tops[0]
	Zipline.post_b = tops[1]
	if _rope == null:
		_rope = MeshInstance3D.new()
		_rope.material_override = _solid_mat(Color(0.33, 0.25, 0.16), 1.0)
		add_child(_rope)
	_rope.mesh = Zipline.rope_mesh()




func _solid_mat(c: Color, rough: = 0.95) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _glow_mat(c: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m




func _campfire() -> Node3D:
	var root: = Node3D.new()
	add_child(root)
	var stone: = _solid_mat(Color(0.3, 0.29, 0.28))
	for i in 10:
		var ang: = TAU * i / 10.0
		var st: = MeshInstance3D.new()
		var b: = BoxMesh.new()
		b.size = Vector3(0.3 + 0.07 * sin(i * 2.3), 0.2 + 0.05 * cos(i * 1.7), 0.24)
		st.mesh = b
		st.material_override = stone
		st.position = Vector3(cos(ang) * 0.66, 0.09, sin(ang) * 0.66)
		st.rotation = Vector3(0.1 * sin(i * 3.1), - ang + 0.25 * sin(i * 1.3), 0.12 * cos(i * 2.2))
		root.add_child(st)
	var ash: = MeshInstance3D.new()
	var disc: = CylinderMesh.new()
	disc.top_radius = 0.58
	disc.bottom_radius = 0.58
	disc.height = 0.04
	ash.mesh = disc
	ash.material_override = _solid_mat(Color(0.05, 0.045, 0.04))
	ash.position = Vector3(0, 0.03, 0)
	root.add_child(ash)
	var wood: = _solid_mat(Color(0.24, 0.14, 0.07))
	for i in 5:
		var ang: = TAU * i / 5.0 + 0.3
		var log: = MeshInstance3D.new()
		var c: = CylinderMesh.new()
		c.top_radius = 0.07
		c.bottom_radius = 0.09
		c.height = 1.05
		c.radial_segments = 6
		log.mesh = c
		log.material_override = wood
		log.position = Vector3(cos(ang) * 0.24, 0.42, sin(ang) * 0.24)
		log.rotation = Vector3(0, - ang, 0)
		log.rotate_object_local(Vector3(0, 0, 1), 0.62)
		root.add_child(log)

	var flame_specs: = [[0.36, 1.05, Color(2.6, 0.62, 0.1)], [0.25, 0.8, Color(3.3, 1.35, 0.22)], [0.13, 0.52, Color(3.8, 2.7, 0.85)]]
	for i in flame_specs.size():
		var fl: = MeshInstance3D.new()
		var cone: = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = flame_specs[i][0]
		cone.height = flame_specs[i][1]
		cone.radial_segments = 6
		fl.mesh = cone
		fl.material_override = _glow_mat(flame_specs[i][2])
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fl.position = Vector3(0, 0.22 + float(flame_specs[i][1]) * 0.5, 0)
		root.add_child(fl)
		_flames.append([fl, fl.position.y, i * 1.9])

	var sparks: = CPUParticles3D.new()
	sparks.amount = 26
	sparks.lifetime = 1.9
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.22
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 16.0
	sparks.initial_velocity_min = 0.7
	sparks.initial_velocity_max = 1.5
	sparks.gravity = Vector3(0.12, 0.35, 0.0)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var grad: = Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 0.4, 0.1, 0))
	sparks.color_ramp = grad
	var quad: = QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	var sm: = _glow_mat(Color(3.6, 1.6, 0.35))
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	quad.material = sm
	sparks.mesh = quad
	sparks.position = Vector3(0, 0.8, 0)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sparks)

	for i in 4:
		var ang: = PI * 0.25 + PI * 0.5 * i
		var seat: = MeshInstance3D.new()
		var sc: = CylinderMesh.new()
		sc.top_radius = 0.2
		sc.bottom_radius = 0.2
		sc.height = 1.7
		sc.radial_segments = 7
		seat.mesh = sc
		seat.material_override = wood
		seat.position = Vector3(cos(ang) * 2.35, 0.2, sin(ang) * 2.35)
		seat.rotation = Vector3(PI * 0.5, - ang + PI * 0.5, 0)
		root.add_child(seat)

	var l: = OmniLight3D.new()
	l.light_color = Color(1.0, 0.56, 0.24)
	l.light_energy = 5.0
	l.omni_range = 17.0
	l.omni_attenuation = 1.15
	l.shadow_enabled = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	l.position = Vector3(0, 1.15, 0)
	root.add_child(l)
	_fire_lights.append([l, 5.0, 0.0])
	return root




const SIGN_LETTER: = 0.5






func _signpost(face: float, arrow: String, lift: float, letter: float, text: String) -> Node3D:
	var root: = Node3D.new()
	add_child(root)
	var k: = letter / SIGN_LETTER
	root.scale = Vector3(k, k, k)
	lift /= k
	var holder: = Node3D.new()
	holder.rotation.y = PI - deg_to_rad(face)
	root.add_child(holder)
	var font: = ThemeDB.fallback_font
	var fsize: = 96
	var px: = SIGN_LETTER / float(fsize) * 1.35
	var text_w: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x * px
	var has_arrow: = arrow != "-"
	var arrow_w: = SIGN_LETTER * 1.5 if has_arrow else 0.0
	var gap: = SIGN_LETTER * 0.45 if has_arrow else 0.0
	var w: = text_w + gap + arrow_w + SIGN_LETTER * 1.4
	var h: = SIGN_LETTER * 2.0
	var cy: = lift + h * 0.5
	var dark_wood: = _solid_mat(Color(0.22, 0.13, 0.06))
	var paint: = _solid_mat(Color(0.09, 0.05, 0.02), 0.8)

	var posts: = [0.0] if w * k < 2.0 else [ - w * 0.5 + 0.35, w * 0.5 - 0.35]
	for x in posts:
		var post: = MeshInstance3D.new()
		var pb: = BoxMesh.new()
		pb.size = Vector3(0.18, cy + h * 0.5 + 0.15, 0.18)
		post.mesh = pb
		post.material_override = dark_wood
		post.position = Vector3(x, pb.size.y * 0.5 - 0.1, -0.13)
		holder.add_child(post)
		var cap: = MeshInstance3D.new()
		var cb: = BoxMesh.new()
		cb.size = Vector3(0.26, 0.08, 0.26)
		cap.mesh = cb
		cap.material_override = dark_wood
		cap.position = Vector3(x, pb.size.y - 0.06, -0.13)
		holder.add_child(cap)

	var frame: = MeshInstance3D.new()
	var fb: = BoxMesh.new()
	fb.size = Vector3(w + 0.16, h + 0.16, 0.08)
	frame.mesh = fb
	frame.material_override = dark_wood
	frame.position = Vector3(0, cy, -0.02)
	holder.add_child(frame)
	for i in 3:
		var plank: = MeshInstance3D.new()
		var b: = BoxMesh.new()
		b.size = Vector3(w, h / 3.0 - 0.025, 0.07)
		plank.mesh = b
		var shade: = 1.0 + 0.07 * (i - 1) * (1 if i % 2 == 0 else -1)
		plank.material_override = _solid_mat(Color(0.5 * shade, 0.33 * shade, 0.17 * shade))
		plank.position = Vector3(0, cy - h / 3.0 + h / 3.0 * i, 0.02)
		holder.add_child(plank)

	var left: = has_arrow and cos(deg_to_rad(float(arrow))) < -0.1
	var text_x: = - w * 0.5 + SIGN_LETTER * 0.7 + (arrow_w + gap if left else 0.0) + text_w * 0.5
	if has_arrow:
		var ar: = Node3D.new()
		var ax: = ( - w * 0.5 + SIGN_LETTER * 0.7 + arrow_w * 0.5) if left else (w * 0.5 - SIGN_LETTER * 0.7 - arrow_w * 0.5)
		ar.position = Vector3(ax, cy, 0.065)
		ar.rotation.z = deg_to_rad(float(arrow))
		holder.add_child(ar)
		var s: = arrow_w
		var shaft: = MeshInstance3D.new()
		var sb: = BoxMesh.new()
		sb.size = Vector3(s * 0.55, s * 0.17, 0.02)
		shaft.mesh = sb
		shaft.material_override = paint
		shaft.position = Vector3( - s * 0.2, 0, 0)
		ar.add_child(shaft)
		var head: = MeshInstance3D.new()
		var hm: = PrismMesh.new()
		hm.size = Vector3(s * 0.55, s * 0.45, 0.02)
		head.mesh = hm
		head.material_override = paint
		head.rotation.z = - PI * 0.5
		head.position = Vector3(s * 0.27, 0, 0)
		ar.add_child(head)
	var l: = Label3D.new()
	l.text = text
	l.font_size = fsize
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = Color(0.09, 0.05, 0.02)
	l.shaded = true
	l.double_sided = false
	l.position = Vector3(text_x, cy, 0.06)
	holder.add_child(l)
	return root






func _monster_emblem() -> Node3D:
	var root: = Node3D.new()
	add_child(root)
	var gold: = _solid_mat(Color(0.694, 0.397, 0.042), 0.9)
	gold.metallic = 0.4
	var dark: = _solid_mat(Color(0.082, 0.07, 0.067))
	var eye: = _glow_mat(Color(3.2, 0.35, 0.12))
	var part: = func(mesh: Mesh, mat: Material, at: Vector3, rot_z: = 0.0) -> MeshInstance3D:
		var mi: = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = at
		mi.rotation.z = rot_z
		root.add_child(mi)
		return mi

	var cr: = CylinderMesh.new()
	cr.top_radius = 0.55
	cr.bottom_radius = 0.55
	cr.height = 0.14
	cr.radial_segments = 8
	var cranium: MeshInstance3D = part.call(cr, gold, Vector3(0, 1.05, 0.07))
	cranium.rotation.x = PI * 0.5
	cranium.scale = Vector3(1.05, 1.0, 1.0)

	var jb: = BoxMesh.new()
	jb.size = Vector3(0.66, 0.42, 0.14)
	part.call(jb, gold, Vector3(0, 0.5, 0.07))
	var cb: = BoxMesh.new()
	cb.size = Vector3(0.44, 0.16, 0.14)
	part.call(cb, gold, Vector3(0, 0.23, 0.07))

	for side in [-1.0, 1.0]:
		var base: = Vector2(0.42 * side, 1.35)
		var d1: = Vector2(sin(0.9) * side, cos(0.9))
		var h1: = CylinderMesh.new()
		h1.top_radius = 0.08
		h1.bottom_radius = 0.15
		h1.height = 0.45
		h1.radial_segments = 6
		var c1: = base + d1 * 0.225
		part.call(h1, gold, Vector3(c1.x, c1.y, 0.07), -0.9 * side)
		var tip: = base + d1 * 0.45
		var d2: = Vector2(sin(0.2) * side, cos(0.2))
		var h2: = CylinderMesh.new()
		h2.top_radius = 0.0
		h2.bottom_radius = 0.08
		h2.height = 0.45
		h2.radial_segments = 6
		var c2: = tip + d2 * 0.225
		part.call(h2, gold, Vector3(c2.x, c2.y, 0.07), -0.2 * side)

		var sb: = BoxMesh.new()
		sb.size = Vector3(0.28, 0.17, 0.04)
		part.call(sb, dark, Vector3(0.23 * side, 1.0, 0.15), 0.35 * side)
		var eb: = BoxMesh.new()
		eb.size = Vector3(0.13, 0.07, 0.02)
		var e: MeshInstance3D = part.call(eb, eye, Vector3(0.23 * side, 0.99, 0.175), 0.35 * side)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var nm: = PrismMesh.new()
	nm.size = Vector3(0.17, 0.17, 0.04)
	part.call(nm, dark, Vector3(0, 0.76, 0.15), PI)

	var ml: = BoxMesh.new()
	ml.size = Vector3(0.5, 0.04, 0.04)
	part.call(ml, dark, Vector3(0, 0.58, 0.15))
	for x in [-0.15, 0.0, 0.15]:
		var tg: = BoxMesh.new()
		tg.size = Vector3(0.04, 0.22, 0.04)
		part.call(tg, dark, Vector3(x, 0.47, 0.15))
	return root


const LABEL_RANGE: = 9.0


func _process(delta: float) -> void :

	var away: bool = player != null and loaded and not bounds.grow(AWAY_MARGIN).has_point(Vector2(player.pos.x, - player.pos.y))
	if visible == away:
		visible = not away
	if away:
		return
	_t += delta
	_ft += delta
	for f in _flames:
		var ph: float = f[2]
		var k: = 1.0 + 0.16 * sin(_ft * 9.0 + ph) + 0.09 * sin(_ft * 17.0 + ph * 2.1)
		var fl: MeshInstance3D = f[0]
		fl.scale = Vector3(1.0 + 0.08 * sin(_ft * 13.0 + ph), k, 1.0 + 0.08 * cos(_ft * 11.0 + ph))
		fl.rotation.y = _ft * (0.9 + 0.3 * ph)
	for fl2 in _fire_lights:
		(fl2[0] as OmniLight3D).light_energy = float(fl2[1]) * (1.0 + 0.11 * sin(_ft * 10.0) + 0.07 * sin(_ft * 23.0) + 0.05 * sin(_ft * 6.1))
	if _t > 0.25:
		_t = 0.0
		_place_marks()
		_rope_step()
		if player != null:
			var here: = Vector2(player.pos.x, - player.pos.y)
			for m in _marks:
				if m[0] is Label3D or m[0] is Sprite3D:
					(m[0] as Node3D).visible = here.distance_to(Vector2(float(m[1]), float(m[2]))) < LABEL_RANGE and (show_people_names or not _people_labels.has(m[0]))


var _seat_picks: = {}


func seat_meshes(map: Node3D, key: String) -> Array:
	if _seat_picks.has(key):
		return _seat_picks[key]
	if map == null:
		return []
	var found: = map.find_children(key, "MeshInstance3D", true, false)
	if not found.is_empty():
		_seat_picks[key] = found
	return found

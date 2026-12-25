extends Node3D









const PICKUP_RANGE: = 2.0
const ICON_RANGE: = 28.0
const LootBeam: = preload("res://loot_beam.gd")
const Mods: = preload("res://mods.gd")
const Interact: = preload("res://interact.gd")
const WallReach: = preload("res://wall_reach.gd")
const GroundItems: = preload("res://ground_items.gd")
const WebColour: = preload("res://web_colour.gd")


const ICON_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, shadows_disabled;\r\nuniform sampler2D tex : source_color, filter_linear_mipmap;\r\nvoid vertex() {\r\n\tCOLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));\r\n\tvec4 at = MODEL_MATRIX[3];\r\n\tfloat phase = fract(sin(dot(at.xz, vec2(12.9898, 78.233))) * 43758.5453) * 6.2831853;\r\n\tat.y += 0.05 * sin(TIME * 2.5 + phase);\r\n\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), at);\r\n\tMODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));\r\n\tMODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);\r\n}\r\nvoid fragment() {\r\n\tvec4 c = texture(tex, UV) * COLOR;\r\n\tALBEDO = c.rgb;\r\n\tALPHA = c.a;\r\n\t//CUT ALPHA_SCISSOR_THRESHOLD = 0.5;\r\n}\r\n"




















var player: Node3D
var world_pack: RefCounted
var items_ui: Control
var side: Node
var _beams_on: = true
var _beam_list_text: = ""
var _beam_list: = {}
var _beam_untradeable: = true
var _beam_tiers: = 15
var _gi_rev: = -1
var labels: Control
var items: = {}
var _list: Array = []
var _piles: = {}
var _tiles: = {}
var _sorted: Array = []
var _sorted_dirty: = true
var _shadow_mesh: QuadMesh
var _shadow_mat: StandardMaterial3D
var _marks: Array[MeshInstance3D] = []
var _mark_mat: StandardMaterial3D
var _mark_mesh: QuadMesh
var _icon_shaders: = {}
var _icon_mats: = {}


func _ready() -> void :
	_shadow_mesh = QuadMesh.new()
	_shadow_mesh.size = Vector2(0.55, 0.55)
	_shadow_mesh.orientation = PlaneMesh.FACE_Y
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var grad: = Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.5))
	grad.set_color(1, Color(0, 0, 0, 0.0))
	var tex: = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_shadow_mat.albedo_texture = tex
	_shadow_mat.albedo_color = Color(1, 1, 1, 1)
	var layer: = CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	labels = GroundItems.new()
	labels.ground = self
	layer.add_child(labels)


func on_world(msg: Dictionary) -> void :
	var part_at: = Time.get_ticks_usec()
	var seen: = {}
	var lvl: = _level()
	for key in _piles:
		_piles[key]["left"] = 0
	_list = msg.get("g", _list)
	for e in _list:
		var gid: int = int(e[0])
		seen[gid] = true
		var east: = float(e[3])
		var north: = float(e[4])

		var on_deck: bool = e.size() > 7 and e[7] != null
		var dh: float = float(e[7]) if on_deck else 0.0
		if not items.has(gid):
			_create(gid, int(e[1]), int(e[2]), east, north, int(e[5]), int(e[6]) if e.size() > 6 else 0, 
				e.size() > 8 and e[8] != null and int(e[8]) == 1, on_deck, dh, lvl, e)
		var it: Dictionary = items[gid]
		if int(e[2]) != int(it["count"]):
			_recount(gid, it, e)
		it["left"] = int(e[5])
		_timers(it, e)

		var ready: = _ready_bits(east, north, lvl)
		if ready != it["ready"] or east != it["x"] or north != it["y"] or on_deck != it["deck"] or dh != it["dh"] or lvl != it["lvl"]:
			it["x"] = east
			it["y"] = north
			it["deck"] = on_deck
			it["dh"] = dh
			it["lvl"] = lvl
			it["ready"] = ready
			_place(it)
			if _pile_key(gid, it) != it["pile"]:
				_leave(gid, it, true)
				_join(gid, it, false)
		var p: Dictionary = _piles[it["pile"]]
		p["left"] = maxi(int(p["left"]), int(it["left"]))
	for gid in items.keys():
		if not seen.has(gid):
			_remove(gid)

	var blink_on: = int(Time.get_ticks_msec() / 250.0) % 2 == 0
	for key in _piles:
		var p: Dictionary = _piles[key]
		(items[p["gids"][0]]["node"] as Node3D).visible = int(p["left"]) > 15 or blink_on
	preload("res://chunk_audit.gd").add("s ground items (%d)" % items.size(), part_at)



func _recount(gid: int, it: Dictionary, e: Array) -> void :
	it["count"] = int(e[2])
	it["value"] = int(e[6]) if e.size() > 6 else 0
	_leave(gid, it, true)
	it["tier"] = _tier_of(it)
	_join(gid, it, false)
	_sorted_dirty = true
	if labels != null:
		labels.mark()




func _ready_bits(east: float, north: float, lvl: int) -> int:
	var regions = player.get("regions") if player != null else null
	if not regions is Dictionary:
		return 0
	var key: = Vector3i(floori(east / 64.0), floori(north / 64.0), 0)
	return (1 if regions.has(key) else 0) + (2 if regions.has(key + Vector3i(0, 0, lvl)) else 0)


func _level() -> int:
	var v = player.get("level") if player != null else null
	return int(v) if v != null else 0


func _place(it: Dictionary) -> void :


	var at: = _ground(it["x"], it["y"], not OS.has_feature("web") or int(it["ready"]) != 0)
	if it["deck"]:
		at.y = it["dh"]
	(it["node"] as Node3D).position = at


func _ground(east: float, north: float, furniture: = true) -> Vector3:
	var h: = 0.0
	if player != null and player.has_method("height_at"):
		h = player.height_at(east, north)
		if furniture and world_pack != null and world_pack.ok:
			h = world_pack.item_height(east, north, player.level, h)
	return Vector3(east, h, - north)


func _create(gid: int, item: int, count: int, east: float, north: float, left: int, value: int, untradeable: bool, 
		on_deck: bool, dh: float, lvl: int, row: Array = []) -> void :
	var node: = Node3D.new()
	add_child(node)
	var it: = {"gid": gid, "node": node, "item": item, "count": count, "x": east, "y": north, "left": left, "value": value, 
		"untr": untradeable, "deck": on_deck, "dh": dh, "lvl": lvl, "ready": _ready_bits(east, north, lvl)}
	items[gid] = it
	_sorted_dirty = true
	if labels != null:
		labels.mark()
	if not row.is_empty():
		_timers(it, row)
	it["tier"] = _tier_of(it)
	_place(it)
	_join(gid, it, true)





func _timers(it: Dictionary, e: Array) -> void :
	it["ha"] = int(e[9]) if e.size() > 9 and e[9] != null else 0
	it["own"] = int(e[11]) if e.size() > 11 else 0
	var now: = Time.get_ticks_msec()
	var left: = int(e[5])


	if left == 9999 and int(it.get("span", 0)) <= 0:
		it["until"] = 0
		it["span"] = 0
	else:
		var until: = now + left * 1000
		if absi(until - int(it.get("until", 0))) > 1500:
			it["until"] = until
		if int(it.get("span", 0)) <= 0:
			it["span"] = left * 1000
	var pub: = int(e[10]) if e.size() > 10 else 0
	if pub <= 0:
		it["pub_at"] = pub
	else:
		var at: = now + pub * 1000
		if absi(at - int(it.get("pub_at", 0))) > 1500:
			it["pub_at"] = at



func _pile_key(gid: int, it: Dictionary) -> String:
	if it["deck"]:
		return "d%d" % gid
	return "%d,%d,%d,%d" % [floori(it["x"]), floori(it["y"]), int(it["item"]), int(it["count"])]



func _join(gid: int, it: Dictionary, pop: bool) -> void :
	var key: = _pile_key(gid, it)
	it["pile"] = key
	if _piles.has(key):
		var p: Dictionary = _piles[key]
		p["gids"].append(gid)
		it["sprite"] = p["sprite"]
		if pop:
			_pop(p)
		return
	var node: Node3D = it["node"]
	var shadow: = MeshInstance3D.new()
	shadow.mesh = _shadow_mesh
	shadow.material_override = _shadow_mat
	shadow.position.y = 0.12
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visibility_range_end = ICON_RANGE
	node.add_child(shadow)
	var sprite: = Sprite3D.new()
	sprite.texture = items_ui.icon_for(int(it["item"]), int(it["count"])) if items_ui != null else null
	sprite.pixel_size = 0.016
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.visibility_range_end = ICON_RANGE
	sprite.extra_cull_margin = 0.5
	sprite.position.y = 0.38
	node.add_child(sprite)
	_set_icon(sprite, true)
	it["sprite"] = sprite
	var tile: = "" if it["deck"] else "%d,%d" % [floori(it["x"]), floori(it["y"])]
	var p: = {"gids": [gid], "sprite": sprite, "shadow": shadow, "tile": tile, "left": int(it["left"])}
	_piles[key] = p
	if tile != "":
		if not _tiles.has(tile):
			_tiles[tile] = []
		_tiles[tile].append(key)
		_shade(tile)
	if _beams_on:
		_add_beam(it)
	if pop:
		_pop(p)



func _pop(p: Dictionary) -> void :
	if p.has("tween") and (p["tween"] as Tween).is_valid():
		(p["tween"] as Tween).kill()
	var sprite: Sprite3D = p["sprite"]
	sprite.position.y = 1.3
	var tw: = sprite.create_tween()
	tw.tween_property(sprite, "position:y", 0.38, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	p["tween"] = tw




func _leave(gid: int, it: Dictionary, drop_visuals: bool) -> bool:
	var key: String = it["pile"]
	var p: Dictionary = _piles[key]
	var gids: Array = p["gids"]
	var first: bool = gids[0] == gid
	gids.erase(gid)
	if gids.is_empty():
		_piles.erase(key)
		var tile: String = p["tile"]
		if tile != "":
			_tiles[tile].erase(key)
			if _tiles[tile].is_empty():
				_tiles.erase(tile)
			else:
				_shade(tile)
		if drop_visuals:
			_drop_beam(it)
			(p["sprite"] as Node).queue_free()
			(p["shadow"] as Node).queue_free()
		return false
	if first:
		var next: Dictionary = items[gids[0]]
		var to: Node3D = next["node"]
		(p["sprite"] as Node3D).reparent(to, false)
		(p["shadow"] as Node3D).reparent(to, false)
		if it.has("beam"):
			(it["beam"] as Node3D).reparent(to, false)
			next["beam"] = it["beam"]
			it.erase("beam")
		to.visible = (it["node"] as Node3D).visible
	return true



func _shade(tile: String) -> void :
	var keys: Array = _tiles[tile]
	for i in keys.size():
		(_piles[keys[i]]["shadow"] as Node3D).visible = i == 0



func _set_icon(sprite: Sprite3D, cut: bool) -> void :
	var tex: = sprite.texture
	var key: = "%d,%d" % [tex.get_instance_id() if tex != null else 0, int(cut)]
	if not _icon_mats.has(key):
		if not _icon_shaders.has(cut):
			var sh: = Shader.new()
			WebColour.set_code(sh, ICON_SHADER.replace("//CUT ", "") if cut else ICON_SHADER)
			_icon_shaders[cut] = sh
		var mat: = ShaderMaterial.new()
		mat.shader = _icon_shaders[cut]
		mat.set_shader_parameter("tex", tex)
		if not cut:
			mat.render_priority = 5
		_icon_mats[key] = mat
	sprite.material_override = _icon_mats[key]




func _tier_of(it: Dictionary) -> int:
	var item: = int(it["item"])
	var gi: int = labels.beam_state(it) if labels != null else -1
	if gi >= 0:
		return LootBeam.SPECIAL if gi == 1 else -1
	if items_ui != null and not _beam_list.is_empty() and _beam_list.has(items_ui.item_name(item).to_lower()):
		return LootBeam.SPECIAL
	if _beam_untradeable and bool(it["untr"]) and not LootBeam.is_junk(item, items_ui.first_option(item) if items_ui != null else ""):
		return LootBeam.SPECIAL
	var tier: = LootBeam.tier_of(int(it["value"]))
	return tier if tier >= 0 and _beam_tiers & (1 << tier) else -1



func beam_colour(gid: int) -> Variant:
	var tier: = int(items[gid]["tier"]) if items.has(gid) else -1
	return LootBeam.TIERS[tier][1] if _beams_on and tier >= 0 else null




func mark(gids: Array) -> void :
	var n: = 0
	var lit: = {}
	for gid in gids:
		if not items.has(gid):
			continue
		var at: Vector3 = (items[gid]["node"] as Node3D).position
		if lit.has(at):
			continue
		lit[at] = true
		if n == _marks.size():
			_marks.append(_make_mark())
		_marks[n].position = at + Vector3(0, 0.03, 0)
		_marks[n].visible = true
		n += 1
	for i in range(n, _marks.size()):
		_marks[i].visible = false




func _make_mark() -> MeshInstance3D:
	if _mark_mesh == null:
		_mark_mesh = QuadMesh.new()
		_mark_mesh.size = Vector2(1.2, 1.2)
		_mark_mesh.orientation = PlaneMesh.FACE_Y
		_mark_mat = StandardMaterial3D.new()
		_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mark_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.1)
		var edge: = Gradient.new()
		edge.offsets = PackedFloat32Array([0.0, 0.45, 0.8, 1.0])
		edge.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
		var disc: = GradientTexture2D.new()
		disc.gradient = edge
		disc.fill = GradientTexture2D.FILL_RADIAL
		disc.fill_from = Vector2(0.5, 0.5)
		disc.fill_to = Vector2(1.0, 0.5)
		disc.width = 128
		disc.height = 128
		_mark_mat.albedo_texture = disc
	var m: = MeshInstance3D.new()
	m.mesh = _mark_mesh
	m.material_override = _mark_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


var _warmed: = false



func _warm_beams() -> void :
	_warmed = true
	var root: = Node3D.new()
	root.scale = Vector3.ONE * 0.001
	add_child(root)
	root.global_position = player.global_position
	for t in LootBeam.TIERS.size():
		root.add_child(LootBeam.build(t, 0.0, 0.0, func(_e: float, _n: float) -> float: return 0.0))
	get_tree().create_timer(0.4).timeout.connect(root.queue_free)



func _add_beam(it: Dictionary) -> void :
	if int(it["tier"]) < 0 or it.has("beam") or int(_piles[it["pile"]]["gids"][0]) != it["gid"]:
		return
	_set_icon(it["sprite"], false)


	var beam: = LootBeam.build(int(it["tier"]), it["x"], it["y"], func(e: float, n: float) -> float:
		return float(player.height_at(e, n)) if player != null and player.has_method("height_at") else 0.0)
	(it["node"] as Node3D).add_child(beam)
	it["beam"] = beam


func _drop_beam(it: Dictionary) -> void :
	if it.has("beam"):
		(it["beam"] as Node3D).queue_free()
		it.erase("beam")
		_set_icon(it["sprite"], true)


func _remove(gid: int) -> void :
	var it: Dictionary = items[gid]
	items.erase(gid)
	_sorted_dirty = true
	if labels != null:
		labels.mark()
	var node: Node3D = it["node"]
	if _leave(gid, it, false):
		node.queue_free()
		return
	var tw: = node.create_tween().set_parallel(true)
	tw.tween_property(node, "scale", Vector3(1.4, 1.4, 1.4), 0.12)
	tw.tween_property(it["sprite"], "modulate:a", 0.0, 0.12)
	tw.chain().tween_callback(node.queue_free)



func sorted_gids() -> Array:
	if _sorted_dirty:
		_sorted = items.keys()
		_sorted.sort()
		_sorted_dirty = false
	return _sorted



func within_height(it: Dictionary, reach: = PICKUP_RANGE) -> bool:
	if player == null:
		return true
	return absf(player.position.y - player.surface_at(float(it["x"]), float(it["y"]))) <= reach



func nearest(pos: Vector2, reach: = PICKUP_RANGE) -> int:
	var best: = -1
	var best_d: = reach
	for gid in items:
		var it: Dictionary = items[gid]
		var d: = Vector2(it["x"], - it["y"]).distance_to(pos)
		if d <= best_d and labels != null and labels.menu_state(it, 1)["hidden"]:
			continue
		if d <= best_d and not within_height(it, reach):
			continue
		if d <= best_d and (Interact.aboard or WallReach.clear(player, pos, floori(it["x"]), floori(it["y"]))):
			best_d = d
			best = gid
	return best


func describe(gid: int) -> String:
	if not items.has(gid):
		return ""
	return name_of(int(items[gid]["item"]), int(items[gid]["count"]))



func name_of(item: int, count: int) -> String:
	if items_ui == null:
		return "Item"
	var s: String = items_ui.item_name(item)
	if count > 1:
		s += " (%s)" % items_ui._fmt(count)
	return s


func _process(delta: float) -> void :
	if player == null:
		return
	var beams: = Mods.on(side, LootBeam.MOD)
	var list_text: String = str(side.settings.get(LootBeam.LIST_KEY, "")) if side != null else ""
	var untr: = Mods.on(side, LootBeam.UNTRADEABLE_KEY)
	var tiers: = 0
	for t in LootBeam.TIER_KEYS.size():
		if Mods.on(side, LootBeam.TIER_KEYS[t]):
			tiers |= 1 << t
	var gi_rev: int = labels.rev() if labels != null else 0
	if beams != _beams_on or list_text != _beam_list_text or untr != _beam_untradeable or tiers != _beam_tiers or gi_rev != _gi_rev:
		_gi_rev = gi_rev
		_beams_on = beams
		_beam_list_text = list_text
		_beam_list = LootBeam.parse_list(list_text)
		_beam_untradeable = untr
		_beam_tiers = tiers
		for gid in items:
			var it: Dictionary = items[gid]
			_drop_beam(it)
			it["tier"] = _tier_of(it)
			if beams:
				_add_beam(it)
	if _beams_on and not _warmed:
		_warm_beams()

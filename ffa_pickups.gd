extends Node3D






const FX: = preload("res://fx.gd")
const NAME_RANGE: = 9.0
const HOVER: = 1.05
const KINDS: = {
	"spec": {"name": "Special attack", "orb": 2648, "burst": 1228, "item": 1215, "col": Color(0.45, 0.75, 1.0)}, 
	"food": {"name": "Supplies", "orb": 2649, "burst": 444, "item": 385, "col": Color(0.55, 1.0, 0.5)}, 
	"rage": {"name": "Rage  x3 damage", "orb": 2650, "burst": 1793, "item": 6737, "col": Color(1.0, 0.35, 0.25)}, 
}
const AURA_GFX: = 1984

var npcs: Node3D
var sfx: Node
var items_ui: Control
var _orbs: = {}
var _auras: = {}
var _font: Font


func _ready() -> void :
	_font = preload("res://ui_font.gd").get_font("b12")



func on_ffa(m: Dictionary) -> void :
	match str(m.get("state", "")):
		"pk":
			_sync(m.get("list", []))
		"out":
			clear()


func clear() -> void :
	for i in _orbs.keys():
		_free_orb(i)
	for s in _auras.keys():
		_end_aura(s)


func _free_orb(i: int) -> void :
	(_orbs[i]["node"] as Node3D).queue_free()
	_orbs.erase(i)


func _sync(list: Array) -> void :
	var seen: = {}
	for e in list:
		var i: = int(e[0])
		seen[i] = true
		var kind: = str(e[1])
		if _orbs.has(i) and _orbs[i]["kind"] != kind:
			_free_orb(i)
		if not _orbs.has(i):
			_make(i, kind, float(e[2]), float(e[3]))
		var o: Dictionary = _orbs[i]
		if float(o["x"]) != float(e[2]) or float(o["y"]) != float(e[3]):
			o["x"] = float(e[2])
			o["y"] = float(e[3])
			(o["node"] as Node3D).position = _ground(float(e[2]), float(e[3]))
		_orbs[i]["left"] = float(e[4])
		_show_state(_orbs[i])
	for i in _orbs.keys():
		if not seen.has(i):
			_free_orb(i)


func _make(i: int, kind: String, east: float, north: float) -> void :
	var k: Dictionary = KINDS.get(kind, KINDS["spec"])
	var node: = Node3D.new()
	add_child(node)
	node.position = _ground(east, north)
	var spin: = Node3D.new()
	spin.position.y = HOVER
	node.add_child(spin)
	var orb: = FX.gfx_node(spin, int(k["orb"]))
	if orb == null:
		var mi: = MeshInstance3D.new()
		mi.mesh = SphereMesh.new()
		(mi.mesh as SphereMesh).radius = 0.3
		(mi.mesh as SphereMesh).height = 0.6
		var mat: = StandardMaterial3D.new()
		mat.albedo_color = k["col"]
		mat.emission_enabled = true
		mat.emission = k["col"]
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		spin.add_child(mi)
	var ring: = MeshInstance3D.new()
	var torus: = TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.7
	ring.mesh = torus
	var rmat: = StandardMaterial3D.new()
	rmat.albedo_color = Color(k["col"].r, k["col"].g, k["col"].b, 0.8)
	rmat.emission_enabled = true
	rmat.emission = k["col"]
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.position.y = 0.08
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(ring)
	var icon: = Sprite3D.new()
	icon.texture = items_ui.icon_for(int(k["item"]), 1) if items_ui != null else null
	icon.pixel_size = 0.014
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.shaded = false
	icon.no_depth_test = true
	icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	icon.position.y = HOVER
	node.add_child(icon)
	var label: = Label3D.new()
	label.font = _font
	label.font_size = 24
	label.pixel_size = 0.0085
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 6
	label.outline_modulate = Color(0, 0, 0)
	label.modulate = k["col"]
	label.position.y = HOVER + 0.75
	node.add_child(label)
	_orbs[i] = {"node": node, "spin": spin, "orb": orb, "icon": icon, "label": label, "ring": ring, "kind": kind, 
		"x": east, "y": north, "left": 0.0, "ready": true, "phase": randf() * TAU}


func _ground(east: float, north: float) -> Vector3:
	return npcs._ground(east, north) if npcs != null else Vector3(east, 0, - north)



func _show_state(o: Dictionary) -> void :
	var ready: = float(o["left"]) <= 0.0
	o["ready"] = ready
	(o["spin"] as Node3D).visible = ready
	(o["icon"] as Sprite3D).visible = ready
	var ring: MeshInstance3D = o["ring"]
	(ring.material_override as StandardMaterial3D).albedo_color.a = 0.8 if ready else 0.25


func _process(delta: float) -> void :
	if _orbs.is_empty():
		return
	var me: Vector3 = npcs.player.global_position if npcs != null and npcs.player != null else Vector3.INF
	for o in _orbs.values():
		var left: float = maxf(0.0, float(o["left"]) - delta)
		o["left"] = left
		var ready: = left <= 0.0
		if o["ready"] != ready:
			_show_state(o)
		o["phase"] += delta * 2.0
		(o["spin"] as Node3D).rotation.y += delta * 1.6
		var bob: = 0.12 * sin(float(o["phase"]))
		(o["spin"] as Node3D).position.y = HOVER + bob
		(o["icon"] as Sprite3D).position.y = HOVER + bob
		var label: Label3D = o["label"]
		var near: bool = me != Vector3.INF and me.distance_to((o["node"] as Node3D).global_position) <= NAME_RANGE
		label.visible = near
		if near:
			var nm: String = KINDS[o["kind"]]["name"]
			label.text = nm if ready else "%s  %d s" % [nm, int(ceil(left))]
			label.modulate.a = 1.0 if ready else 0.5



func on_event(e: Array) -> void :
	match str(e[0]):
		"pkget":
			var kind: = str(e[1])
			var at: = _ground(float(e[2]), float(e[3])) + Vector3(0, 0.3, 0)
			var k: Dictionary = KINDS.get(kind, KINDS["spec"])
			FX.gfx_burst(self, int(k["burst"]), at)
			if sfx != null:
				match kind:
					"food":
						sfx.play_at(sfx.EAT, at, -2.0)
					"spec":
						sfx.play_at(sfx.DRINK, at, -2.0, 1.2)
					_:
						sfx.play_at("c_guardbreak", at, -2.0, 0.6)
		"rage":
			var slot: = int(e[2])
			if float(e[3]) > 0.0:
				_start_aura(slot, float(e[3]))
			else:
				_end_aura(slot)


func _body_of(slot: int) -> Node3D:
	if npcs == null:
		return null
	if slot == npcs.my_slot:
		return npcs.player
	if npcs.others.has(slot):
		return npcs.others[slot]["node"]
	return null


func _start_aura(slot: int, secs: float) -> void :
	_end_aura(slot)
	var body: = _body_of(slot)
	if body == null:
		return
	var aura: = FX.gfx_node(body, AURA_GFX)
	if aura == null:
		return
	aura.position = Vector3(0, 0.1, 0)
	_auras[slot] = aura
	var tw: = aura.create_tween()
	tw.tween_interval(secs + 1.0)
	tw.tween_callback( func(): _end_aura(slot))


func _end_aura(slot: int) -> void :
	if _auras.has(slot):
		if is_instance_valid(_auras[slot]):
			(_auras[slot] as Node).queue_free()
		_auras.erase(slot)

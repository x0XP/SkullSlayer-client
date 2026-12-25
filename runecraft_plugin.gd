extends Node3D










const Mods: = preload("res://mods.gd")
const Highlights: = preload("res://highlights.gd")
const UiFont: = preload("res://ui_font.gd")
const MOD: = "mod_runecraft"
const ABYSS: = Vector2i(47, 75)
const DARK_MAGE: = 2583
const DEGRADED: = [5511, 5513, 5515, 26786]

const RIFTS: = {25378: ["rc_air", 556], 43848: ["rc_blood", 565], 24973: ["rc_body", 559], 24976: ["rc_chaos", 562], 24974: ["rc_cosmic", 564], 
	25035: ["rc_death", 560], 24972: ["rc_earth", 557], 24971: ["rc_fire", 554], 25034: ["rc_law", 563], 25379: ["rc_mind", 558], 
	24975: ["rc_nature", 561], 25377: ["rc_soul", 566], 25376: ["rc_water", 555]}

const DRAWN: = {43848: 43824}
const MAX_TRIES: = 20

var main: Node3D
var rows: = {}
var degraded: = false
var _layer: Control
var _in_abyss: = false
var _rifts: Array = []
var _rims: = {}
var _tries: = {}
var _lit: Array = []
var _icons: = {}
var _t: = 0.0
static var _mat: ShaderMaterial


func _ready() -> void :
	_layer = PouchLayer.new()
	_layer.plugin = self
	main.items_ui.inv_panel.add_child(_layer)


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)


func _on() -> bool:
	return Mods.on(main.side if main != null else null, MOD)



func on_esspouch(msg: Dictionary) -> void :
	rows.clear()
	degraded = false
	for r in msg.get("p", []):
		rows[int(r[0])] = [int(r[1]), int(r[2]), int(r[3])]
		degraded = degraded or DEGRADED.has(int(r[0]))
	if _layer != null:
		_layer.set_process( not rows.is_empty())
		_layer.queue_redraw()



func pouch_lines(id: int) -> Array:
	if not rows.has(id) or not _on():
		return []
	var r: Array = rows[id]
	var out: = []
	if bool(_val("rc_pouch")):
		out.append([str(r[0]), Color.YELLOW if r[0] != 0 and r[0] != r[1] else Color.CYAN])
	else:
		out.append(["", Color.CYAN])
	if bool(_val("rc_fills")) and int(r[2]) >= 0:
		out.append([str(r[2]), Color.RED if DEGRADED.has(id) else (Color.YELLOW if int(r[2]) <= 1 else Color.CYAN)])
	return out



func minimap_marks() -> Array:
	if not _in_abyss or not _on() or not bool(_val("rc_rifts")):
		return []
	var out: = []
	for r in _rifts:
		if bool(_val(RIFTS[r[4]][0])):
			out.append([float(r[0]) + float(r[2]) / 2.0, float(r[1]) + float(r[3]) / 2.0, _icon(int(RIFTS[r[4]][1])), Color.WHITE])
	return out


func _icon(rune: int) -> Texture2D:
	if not _icons.has(rune):
		_icons[rune] = main.items_ui.icon_for(rune, 1)
	return _icons[rune]



func _process(delta: float) -> void :
	_t -= delta
	if _t > 0.0 or main == null or main.player == null:
		return
	_t = 0.5
	var p: Vector2 = main.player.pos
	var here: = Vector2i(floori(p.x / 64.0), floori( - p.y / 64.0)) == ABYSS and int(main.player.level) == 0
	if here and _rifts.is_empty():
		for row in main.interact._region(ABYSS.x, ABYSS.y):
			if RIFTS.has(int(row[3])) and int(row[2]) == 0:
				_rifts.append([int(row[0]), int(row[1]), int(row[4]), int(row[5]), int(row[3])])
	_in_abyss = here
	var boxes: bool = here and _on() and bool(_val("rc_rifts")) and bool(_val("rc_clickbox"))
	for r in _rifts:
		var id: int = r[4]
		var show: bool = boxes and bool(_val(RIFTS[id][0]))
		if show and not _rims.has(id):
			_build_rim(r)
		if _rims.has(id):
			(_rims[id] as Node3D).visible = show
	_dark_mage(here and _on() and bool(_val("rc_dark_mage")) and degraded)


func _build_rim(r: Array) -> void :
	var id: int = r[4]
	if main.world_pack == null or int(_tries.get(id, 0)) >= MAX_TRIES:
		return
	_tries[id] = int(_tries.get(id, 0)) + 1
	var mesh: ArrayMesh = main.world_pack.highlight_mesh(int(r[0]), int(r[1]), 0, int(r[2]), int(r[3]), DRAWN.get(id, id))
	if mesh == null:
		return
	var m: = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _rim_material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(floori(r[0] / 64.0) * 64, 0, - floori(r[1] / 64.0) * 64)
	add_child(m)
	_rims[id] = m



func _dark_mage(on: bool) -> void :
	var now: Array = []
	if on and main.npcs != null:
		for key in main.npcs.npcs:
			var e: Dictionary = main.npcs.npcs[key]
			if int(e.get("id", 0)) == DARK_MAGE:
				Highlights.of(main).light("runecraft", key, {"glow": Color.GREEN})
				now.append(key)
	for k in _lit:
		if not now.has(k):
			Highlights.of(main).clear("runecraft", k)
	_lit = now



static func _rim_material() -> ShaderMaterial:
	if _mat != null:
		return _mat
	var lift: = Shader.new()
	lift.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;\n"\
	+ "void vertex() { VERTEX += NORMAL * 0.004; }\n"\
	+ "void fragment() { float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); ALBEDO = vec3(1.0, 0.0, 1.0) * (0.06 + 0.4 * rim); }\n"
	var edge: = Shader.new()
	edge.code = "shader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;\n"\
	+ "void vertex() { VERTEX += NORMAL * 0.03; }\n"\
	+ "void fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); ALPHA = 0.75; }\n"
	_mat = ShaderMaterial.new()
	_mat.shader = lift
	var e: = ShaderMaterial.new()
	e.shader = edge
	_mat.next_pass = e
	return _mat



class PouchLayer extends Control:
	var plugin

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 6
		set_process(false)

	func _process(_delta: float) -> void :
		queue_redraw()

	func _draw() -> void :
		var items_ui = plugin.main.items_ui
		if plugin.rows.is_empty():
			return
		var font: Font = UiFont.get_font("p11")
		for i in mini(28, items_ui.inv_items.size()):
			var icon: TextureRect = items_ui.inv_icons[i]
			if not icon.visible:
				continue
			var lines: Array = plugin.pouch_lines(int(items_ui.inv_items[i][0]))
			for n in lines.size():
				var at: = icon.position + Vector2(0, 15 * (n + 1))
				draw_string(font, at + Vector2(1, 1), lines[n][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
				draw_string(font, at, lines[n][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, lines[n][1])

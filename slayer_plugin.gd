extends Node3D










const Mods: = preload("res://mods.gd")
const Highlights: = preload("res://highlights.gd")
const UiFont: = preload("res://ui_font.gd")
const MOD: = "mod_slayer"
const RINGS: = [11866, 11867, 11868, 11869, 11870, 11871, 11872, 11873, 21268]
const ITEMS: = [4155, 21270, 11864, 11865, 19639, 19641, 19643, 19645, 19647, 19649, 21264, 21266, 21888, 21890, 23073, 23075, 24370, 24444, 
	25898, 25900, 25904, 25906, 25910, 25912, 29816, 29818]

var main: Node
var task: = ""
var left: = 0
var npcs: = []
var points: = 0
var streak: = 0
var weak: = []
var changed_at: = 0.0
var _lit: = {}
var _icons: = {}
var _tick: = 0.0


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)


func on_task(msg: Dictionary) -> void :
	var name: = str(msg.get("name", ""))
	var n: = int(msg.get("left", 0))
	if name != task or n != left:
		changed_at = Time.get_ticks_msec() / 1000.0
	task = name
	left = n
	npcs = (msg.get("npcs", []) as Array).map( func(i): return int(i))
	points = int(msg.get("pts", 0))
	streak = int(msg.get("streak", 0))
	weak = msg.get("weak", [])



func box_shown() -> bool:
	var mins: = int(_val("sl_expiry"))
	return not Mods.on(main.side if main != null else null, MOD) or mins <= 0 or Time.get_ticks_msec() / 1000.0 - changed_at < mins * 60.0


func box_tooltip() -> String:
	return "%s: %d left\nPoints: %d\nStreak: %d" % [task, left, points, streak] if task != "" else ""



func count_for(id: int) -> Array:
	if not Mods.on(main.side if main != null else null, MOD) or not bool(_val("sl_count")) or task == "" or left <= 0:
		return [-1, false]
	if id in RINGS:
		return [left, true]
	if id in ITEMS:
		return [left, false]
	return [-1, false]


func _process(delta: float) -> void :
	_tick += delta
	if _tick < 0.2 or main == null or main.npcs == null:
		return
	_tick = 0.0
	var on: bool = Mods.on(main.side, MOD) and task != "" and left > 0
	var glow: bool = on and (bool(_val("sl_hull")) or bool(_val("sl_outline")))
	var tile: bool = on and bool(_val("sl_tile"))
	var col: = Color.from_string(str(_val("sl_colour")), Color.RED)
	var seen: = {}
	for key in main.npcs.npcs:
		var e: Dictionary = main.npcs.npcs[key]
		if not on or not npcs.has(int(e.get("id", 0))):
			continue
		seen[key] = true
		if glow:
			Highlights.of(main).light("slayer", key, {"glow": col})
		else:
			Highlights.of(main).clear("slayer", key)
		var node: Node3D = e["node"]
		var mark: MeshInstance3D = _lit.get(key)
		if tile and mark == null:
			mark = _tile_mark()
			node.add_child(mark)
			_lit[key] = mark
		if mark != null:
			mark.visible = tile
			(mark.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(col, 0.35)
		_weakness(key, e, node, on and bool(_val("sl_weakness")))
	for key in _lit.keys() + _icons.keys() + Highlights.of(main).keys_of("slayer"):
		if not seen.has(key):
			_forget(key)


func _forget(key) -> void :
	Highlights.of(main).clear("slayer", key)
	for d in [_lit, _icons]:
		var n = d.get(key)
		if is_instance_valid(n):
			n.queue_free()
		d.erase(key)


func _tile_mark() -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	var plane: = PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	plane.material = mat
	m.mesh = plane
	m.position = Vector3(0, 0.05, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m



func _weakness(key, e: Dictionary, node: Node3D, on: bool) -> void :
	var stuck: bool = on and not weak.is_empty() and int(e.get("hp", 0)) == 1 and int(e.get("maxhp", 0)) > 1
	var icon: Sprite3D = _icons.get(key)
	if not stuck:
		if icon != null:
			icon.visible = false
		return
	if icon == null:
		icon = Sprite3D.new()
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test = true
		icon.pixel_size = 0.02
		icon.position = Vector3(0, 2.4, 0)
		icon.texture = main.items_ui.icon_for(int(weak[0][0]), 1) if main.items_ui != null else null
		node.add_child(icon)
		_icons[key] = icon
	icon.visible = true



class ItemCount extends Control:
	var plugin
	var items_ui
	var worn: = false

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 6

	func _process(_delta: float) -> void :
		queue_redraw()

	func _draw() -> void :
		if plugin == null or items_ui == null:
			return
		var font: Font = UiFont.get_font("p11")
		var list: Array = []
		if worn:
			for slot in items_ui.worn_icons:
				if slot < items_ui.worn_items.size():
					list.append([items_ui.worn_icons[slot], int(items_ui.worn_items[slot][0])])
		else:
			for i in mini(28, items_ui.inv_items.size()):
				list.append([items_ui.inv_icons[i], int(items_ui.inv_items[i][0])])
		for row in list:
			var icon: TextureRect = row[0]
			var c: Array = plugin.count_for(int(row[1]))
			if int(c[0]) < 0 or not icon.visible:
				continue

			var at: = icon.position + Vector2(-1, (icon.size.y - 1) if bool(c[1]) else 11.0)
			draw_string(font, at + Vector2(1, 1), str(c[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
			draw_string(font, at, str(c[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

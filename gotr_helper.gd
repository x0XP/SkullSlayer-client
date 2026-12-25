extends Node3D

















const Mods: = preload("res://mods.gd")
const Highlights: = preload("res://highlights.gd")
const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const OsrsWindow: = preload("res://osrs_window.gd")
const NameTag: = preload("res://name_tag.gd")
const MOD: = "mod_gotr"
const SRC: = "gotr_helper"

enum {LOBBY, PREPARE, ATTACK, CHARGED, CLOSING}
const TICK: = 0.6

const GUARDIANS: = {
	"Air": [43701, 3617, 9494, 1, 4353, false, 1], "Water": [43702, 3623, 9500, 5, 4355, false, 2], 
	"Earth": [43703, 3623, 9505, 9, 4356, false, 3], "Fire": [43704, 3617, 9511, 14, 4357, false, 4], 
	"Mind": [43705, 3612, 9494, 2, 4354, true, 1], "Body": [43709, 3608, 9496, 20, 4358, true, 1], 
	"Cosmic": [43710, 3621, 9496, 27, 4359, true, 2], "Chaos": [43706, 3606, 9500, 35, 4360, true, 2], 
	"Nature": [43711, 3621, 9509, 44, 4361, true, 3], "Law": [43712, 3608, 9509, 54, 4362, true, 3], 
	"Death": [43707, 3606, 9505, 65, 4363, true, 4], "Blood": [43708, 3612, 9511, 77, 4364, true, 4], 
}
const ELEMENTAL: = ["", "Air", "Water", "Earth", "Fire"]
const CATALYTIC: = ["", "Mind", "Body", "Cosmic", "Chaos", "Nature", "Law", "Death", "Blood"]
const CELL_TABLE: = [43732, 3618, 9488, 1, 2]
const POOL: = [43696, 3609, 9487, 1, 1]
const PILES: = [[43722, 3618, 9490, 2, 2], [43723, 3611, 9490, 2, 2]]
const PORTAL_TILES: = [Vector2i(3627, 9503), Vector2i(3627, 9493), Vector2i(3603, 9493), Vector2i(3615, 9487)]
const PORTAL_WORDS: = ["", "east", "south east", "south west", "south"]
const GREAT: = 11403
const GREAT_GLOW: = 0.3
const PORTAL: = 43729
const STONES: = [26880, 26881, 26941, 30887]
const UNCHARGED: = 26882
const OVERCHARGED: = 26886
const CELLS: = [26883, 26884, 26885, 26886]
const CHISEL: = 1755
const FRAGMENTS: = 26878
const GUARDIAN_ESSENCE: = 26879
const RUNES: = [554, 555, 556, 557, 558, 559, 560, 561, 562, 563, 564, 565]
const RUNECRAFT: = 20
const WIDTH: = 170.0
const ROW: = 18.0
const PAD: = 4.0
const TEXT: = Color8(255, 255, 255)
const GREEN: = Color(0, 1, 0)
const YELLOW: = Color(1, 1, 0)
const RED: = Color(1, 0, 0)

var main: Node
var showing: = false
var phase: = LOBBY
var points: = [0, 0]
var energy: = [0, 0]
var altar_e: = 0
var altar_c: = 0
var guardians: = 0
var guardians_max: = 0
var portal_dir: = 0
var timer_end: = -1.0
var portal_end: = -1.0
var portal_gone_at: = -1.0
var first_portal: = true
var _notified: = {}
var _frags: = 0
var _back: Panel
var _rows: Array = []
var _k: = 0.0
var _outlines: = {}
var _mats: = {}
var _icons: = {}
var _portal_label: Sprite3D
var _glowing: = false
var _portal_rims: Array = []
var _portal_node: Node = null
var _wait: = 0.0
var _step_scale: = 0.0


func _init(m: Node = null) -> void :
	main = m


func _ready() -> void :
	_back = Panel.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: = StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.08, 0.06, 0.72)
	box.border_color = Color(0.32, 0.27, 0.18, 0.9)
	box.set_border_width_all(1)
	_back.add_theme_stylebox_override("panel", box)
	_back.visible = false
	for _i in 4:
		var a: = UiStyle.label("", "caption", TEXT)
		var b: = UiStyle.label("", "caption", TEXT)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for c in [a, b]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_back.add_child(c)
		_rows.append([a, b])
	_portal_label = NameTag.make()
	_portal_label.visible = false
	add_child(_portal_label)



func panel() -> Panel:
	return _back


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)


func _on() -> bool:
	return main != null and Mods.on(main.side, MOD)


func _col(key: String) -> Color:
	return Color.from_string(str(_val(key)), Color.WHITE)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _say(text: String) -> void :
	if main != null and main.get("chat") != null:
		main.chat.add_message(text)



func on_gotr(msg: Dictionary) -> void :
	if msg.has("off"):
		showing = false
		portal_end = -1.0
		timer_end = -1.0
		return
	var now: = _now()
	showing = true
	var ph: = int(msg.get("ph", phase))
	if ph != phase:
		_notified.clear()
		if ph == PREPARE:
			portal_gone_at = now
			first_portal = true
	phase = ph
	if msg.has("rp"):
		points = [int(msg["rp"][0]), int(msg["rp"][1])]
	energy = [int(msg.get("e", 0)), int(msg.get("c", 0))]
	var ea: = int(msg.get("ea", 0))
	var ca: = int(msg.get("ca", 0))
	_altar_notices(ea, ca)
	altar_e = ea
	altar_c = ca
	guardians = int(msg.get("rg", 0))
	guardians_max = int(msg.get("rgm", 0))
	var tm: = int(msg.get("tm", -1))
	timer_end = now + tm * TICK if tm >= 0 else -1.0
	var dir: = int(msg.get("dir", 0))
	var pt: = int(msg.get("pt", -1))
	if dir > 0 and portal_dir <= 0:
		_portal_notice(dir)
	if dir <= 0 and portal_dir > 0:
		portal_gone_at = now
		first_portal = false
	if dir >= 0:
		portal_dir = dir
	portal_end = now + pt * TICK if pt >= 0 and dir > 0 else -1.0
	_wait = 0.0



func on_points(msg: Dictionary) -> void :
	var rp = msg.get("rp")
	if rp is Array and (rp as Array).size() >= 2:
		points = [int(rp[0]), int(rp[1])]


func clear() -> void :
	showing = false
	phase = LOBBY
	altar_e = 0
	altar_c = 0
	portal_dir = 0
	timer_end = -1.0
	portal_end = -1.0
	portal_gone_at = -1.0
	_notified.clear()
	_hide_all()


func _me() -> Vector2i:
	if main == null or main.player == null:
		return Vector2i(-1, -1)
	var p: Vector2 = main.player.pos
	return Vector2i(floori(p.x), floori( - p.y))


func in_temple() -> bool:
	var t: = _me()
	return main.player != null and int(main.player.level) == 0 and t.x >= 3584 and t.x <= 3647 and t.y >= 9472 and t.y <= 9535


func _count(ids: Array) -> int:
	var n: = 0
	if main == null or main.get("items_ui") == null:
		return 0
	for it in main.items_ui.inv_items:
		if not (it as Array).is_empty() and int(it[0]) in ids:
			n += int(it[1])
	return n


func _free_slots() -> int:
	var n: = 0
	for it in main.items_ui.inv_items:
		if (it as Array).is_empty() or int(it[0]) <= 0:
			n += 1
	return n


func _secs_left(end: float, now: float) -> float:
	return maxf(0.0, end - now)



func _process(delta: float) -> void :
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.25
	if not _on() or not in_temple():
		_hide_all()
		return
	var now: = _now()
	_timed_notices(now)
	_box(now)
	_marks(now)


func _hide_all() -> void :
	if _back != null:
		_back.visible = false
	for k in _outlines.keys():
		(_outlines[k] as Node).queue_free()
	_outlines.clear()
	for k in _icons.keys():
		(_icons[k] as Node).queue_free()
	_icons.clear()
	if _portal_label != null:
		_portal_label.visible = false
	_clear_portal_rims()
	if _glowing and main != null:
		Highlights.of(main).clear_source(SRC)
	_glowing = false




func _box(now: float) -> void :
	var lines: = []
	if bool(_val("gr_panel")):
		if phase == LOBBY and timer_end >= 0.0 and showing:
			lines.append(["Time to start:", "%d" % int(ceil(_secs_left(timer_end, now))), TEXT])
		elif showing and phase in [PREPARE, ATTACK, CHARGED] and portal_end < 0.0 and portal_gone_at >= 0.0:
			var s: = int(now - portal_gone_at)
			var c: = s - (40 if first_portal else 0)
			lines.append(["Time since portal:", "%d" % s, RED if c >= 108 else (YELLOW if c >= 85 else GREEN)])
		lines.append(["Reward points:", "%d/%d" % points, TEXT])
		if bool(_val("gr_potential")):
			var pe: int = points[0] * 100 + energy[0]
			var pc: int = points[1] * 100 + energy[1]
			var col: = TEXT
			if bool(_val("gr_potential_col")):
				col = _col("gr_balanced_col") if pe / 100 == pc / 100 else _col("gr_unbalanced_col")
			lines.append(["Potential:", "%d.%02d/%d.%02d" % [pe / 100, pe % 100, pc / 100, pc % 100], col])
	_back.visible = not lines.is_empty()
	if lines.is_empty():
		return
	var k: float = _step_scale if _step_scale > 0.0 else US.overlay()
	if k != _k:
		_k = k
		for r in _rows:
			UiStyle.apply(r[0], "caption", k)
			UiStyle.apply(r[1], "caption", k)
	var vp: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1920, 1080)
	_back.size = Vector2(WIDTH, ROW * lines.size() + PAD * 2.0) * k
	_back.position = Vector2(floorf((vp.x - _back.size.x) / 2.0), 8.0 * k)
	for i in _rows.size():
		var a: Label = _rows[i][0]
		var b: Label = _rows[i][1]
		a.visible = i < lines.size()
		b.visible = a.visible
		if not a.visible:
			continue
		var y: = (PAD + ROW * i) * k
		a.position = Vector2(PAD * k, y)
		a.size = Vector2(WIDTH - PAD * 2.0 - 64.0, ROW) * k
		a.text = lines[i][0]
		b.position = Vector2((WIDTH - 64.0 - PAD) * k, y)
		b.size = Vector2(64.0, ROW) * k
		b.text = lines[i][1]
		b.add_theme_color_override("font_color", lines[i][2])




func _active() -> Array:
	var out: = []
	if altar_e > 0 and altar_e < ELEMENTAL.size():
		out.append(ELEMENTAL[altar_e])
	if altar_c > 0 and altar_c < CATALYTIC.size():
		out.append(CATALYTIC[altar_c])
	return out if showing and phase in [ATTACK, CHARGED] else []


func _guardian_colour(name: String) -> Color:
	var g: Array = GUARDIANS[name]
	var levels: Array = main.side.levels if main.side != null else []
	if bool(_val("gr_unusable")) and levels.size() > RUNECRAFT and int(levels[RUNECRAFT]) < int(g[3]):
		return _col("gr_unusable_col")
	if bool(_val("gr_by_tier")):
		return _col(["", "gr_weak_col", "gr_medium_col", "gr_strong_col", "gr_over_col"][int(g[6])])
	return _col("gr_cat_col") if bool(g[5]) else _col("gr_elem_col")


func _marks(now: float) -> void :
	var want: = {}
	var active: = _active()
	if bool(_val("gr_guardians")):
		for name in active:
			var g: Array = GUARDIANS[name]
			want["%d,%d,%d" % [g[0], g[1], g[2]]] = [g[0], g[1], g[2], 2, 2, _guardian_colour(name)]
	if bool(_val("gr_cell_table")) and _count([UNCHARGED]) == 0:
		want["%d,%d,%d" % [CELL_TABLE[0], CELL_TABLE[1], CELL_TABLE[2]]] = CELL_TABLE + [_col("gr_main_col")]
	if bool(_val("gr_pool")) and _count(RUNES) > 0:
		want["%d,%d,%d" % [POOL[0], POOL[1], POOL[2]]] = POOL + [_col("gr_main_col")]
	if bool(_val("gr_piles")) and showing and _count([CHISEL]) > 0 and _count([OVERCHARGED]) > 0 and guardians < guardians_max:
		for p in PILES:
			want["%d,%d,%d" % [p[0], p[1], p[2]]] = p + [_col("gr_pile_col")]
	for k in _outlines.keys():
		if not want.has(k) or (_outlines[k] as MeshInstance3D).get_meta("col") != want[k][5]:
			(_outlines[k] as Node).queue_free()
			_outlines.erase(k)
	for k in want:
		if not _outlines.has(k):
			_outline(k, want[k])

	var glow: bool = bool(_val("gr_great")) and _count(STONES) > 0
	if glow or _glowing:
		if main.npcs != null:
			for key in main.npcs.npcs:
				if int(main.npcs.npcs[key].get("id", 0)) == GREAT:
					if glow:
						var c: = _col("gr_main_col")
						Highlights.of(main).light(SRC, key, {"glow": Color(c.r * GREAT_GLOW, c.g * GREAT_GLOW, c.b * GREAT_GLOW, c.a)})
					else:
						Highlights.of(main).clear(SRC, key)
		_glowing = glow
	_rune_icons(active if bool(_val("gr_icons")) else [], now)
	_portal_timer(now)
	_portal_outline()


func _outline(k: String, o: Array) -> void :
	if main.get("world_pack") == null or main.world_pack == null:
		return
	var x: = int(o[1])
	var z: = int(o[2])
	var mesh: ArrayMesh = main.world_pack.highlight_mesh(x, z, 0, int(o[3]), int(o[4]), int(o[0]))
	if mesh == null:
		return
	var m: = MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _edge(o[5])
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(floori(x / 64.0) * 64, 0, - floori(z / 64.0) * 64)
	m.set_meta("col", o[5])
	add_child(m)
	_outlines[k] = m




func _edge(c: Color) -> ShaderMaterial:
	var key: = c.to_html()
	if not _mats.has(key):
		var mark: = Shader.new()
		mark.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, cull_disabled;\n"\
		+ "stencil_mode write, compare_always, 64;\nvoid fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }\n"
		var rim: = Shader.new()
		rim.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, cull_disabled;\n"\
		+ "stencil_mode read, compare_not_equal, 64;\nuniform vec4 colour : source_color;\nvoid vertex() { VERTEX += NORMAL * 0.06; }\n"\
		+ "void fragment() { ALBEDO = colour.rgb; ALPHA = colour.a; }\n"
		var m: = ShaderMaterial.new()
		m.shader = mark
		m.render_priority = 1
		var r: = ShaderMaterial.new()
		r.shader = rim
		r.render_priority = 2
		r.set_shader_parameter("colour", c)
		m.next_pass = r
		_mats[key] = m
	return _mats[key]



func _timer_text(spr: Sprite3D, text: String) -> void :
	if str(spr.get_meta("text", "")) != text:
		spr.set_meta("text", text)
		NameTag.draw_runs(spr, [[text, TEXT]])


func _ground(x: float, z: float) -> Vector3:
	return main.npcs._ground(x, z, 0) if main.npcs != null else Vector3(x, 0, - z)



func _rune_icons(names: Array, now: float) -> void :
	for k in _icons.keys():
		if not k in names:
			(_icons[k] as Node).queue_free()
			_icons.erase(k)
	for name in names:
		var g: Array = GUARDIANS[name]
		var s: Sprite3D = _icons.get(name)
		if s == null:
			s = Sprite3D.new()
			s.texture = OsrsWindow.sprite("gotr_%d" % int(g[4]))
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.no_depth_test = true
			s.render_priority = 2
			s.pixel_size = 0.04
			var t: = NameTag.make()
			t.position = Vector3(0, -0.8, 0)
			s.add_child(t)
			add_child(s)
			s.global_position = _ground(float(g[1]) + 1.0, float(g[2]) + 1.0) + Vector3(0, 4.2, 0)
			_icons[name] = s
		var label: Sprite3D = s.get_child(0)
		label.visible = bool(_val("gr_timers")) and timer_end >= 0.0
		_timer_text(label, "%.1f" % _secs_left(timer_end, now))


func _portal_timer(now: float) -> void :
	var on: bool = bool(_val("gr_portal_timer")) and portal_end >= 0.0 and portal_dir >= 1 and portal_dir <= 4
	_portal_label.visible = on
	if not on:
		return
	var t: Vector2i = PORTAL_TILES[portal_dir - 1]
	_portal_label.global_position = _ground(t.x + 0.5, t.y + 0.5) + Vector3(0, 3.2, 0)
	_timer_text(_portal_label, "%.1f" % _secs_left(portal_end, now))



func _portal_outline() -> void :
	var node: Node = null
	if bool(_val("gr_portal")) and portal_end >= 0.0 and main.get("world_act") != null and main.world_act != null:
		for key in main.world_act.spawned:
			if str(key).ends_with(",0,%d" % PORTAL) and is_instance_valid(main.world_act.spawned[key]):
				node = main.world_act.spawned[key]
				break
	var col: = _col("gr_main_col")

	if node == _portal_node and (_portal_rims.is_empty() or is_instance_valid(_portal_rims[0]) and (_portal_rims[0] as Node).get_meta("col") == col) and (node == null or not _portal_rims.is_empty()):
		return
	_clear_portal_rims()
	_portal_node = node
	if node == null:
		return


	var root: = node as Node3D
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var src: = m as MeshInstance3D
		if src.mesh == null or _in_actor(src, node):
			continue
		var rim: = MeshInstance3D.new()
		rim.mesh = src.mesh
		rim.material_override = _edge(col)
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rim.set_meta("col", col)
		root.add_child(rim)
		rim.global_transform = src.global_transform
		_portal_rims.append(rim)


func _in_actor(n: Node, root: Node) -> bool:
	var at: = n.get_parent()
	while at != null and at != root:
		if String(at.name).begins_with("LocAnimation"):
			return true
		at = at.get_parent()
	return false


func _clear_portal_rims() -> void :
	for r in _portal_rims:
		if is_instance_valid(r):
			(r as Node).queue_free()
	_portal_rims.clear()
	_portal_node = null




func _once(key: String) -> bool:
	if _notified.has(key):
		return false
	_notified[key] = true
	return true


func _portal_notice(dir: int) -> void :
	var t: = _me()
	if not _on() or not bool(_val("gr_notify_portal")) or (t.x > 3587 and t.x < 3594 and t.y > 9496 and t.y < 9516):
		return
	_say("A portal has spawned in the %s." % PORTAL_WORDS[dir])



func _timed_notices(now: float) -> void :
	if showing and timer_end >= 0.0:
		var left: = _secs_left(timer_end, now) - 0.5
		if phase == LOBBY and bool(_val("gr_notify_start")) and left < float(_val("gr_start_secs")) and _once("start"):
			var n: = int(ceil(maxf(0.0, left)))
			_say("The next game is starting in %d seconds!" % n if n > 0 else "The next game is starting now!")
		if phase == PREPARE and bool(_val("gr_notify_altar")) and left < float(_val("gr_altar_secs")) and _once("altar"):
			var n: = int(ceil(maxf(0.0, left)))
			_say("The first altar is in %d seconds!" % n if n > 0 else "The first altar is opening now!")
	var frags: = _count([FRAGMENTS])
	var want: = int(_val("gr_frags"))
	if bool(_val("gr_notify_frags")) and want > 0 and _frags < want and frags >= want:
		_say("You have mined %d+ guardian fragments." % want)
	_frags = frags



func _altar_notices(ea: int, ca: int) -> void :
	if not _on() or not in_temple():
		return
	var names: = []
	if ea != altar_e and ea > 0 and ea < ELEMENTAL.size():
		names.append(ELEMENTAL[ea])
	if ca != altar_c and ca > 0 and ca < CATALYTIC.size():
		names.append(CATALYTIC[ca])
	if names.is_empty():
		return
	var when : = str(_val("gr_notify_when"))
	if when == "With guardian essence" and _count([GUARDIAN_ESSENCE]) == 0:
		return
	if when == "With a full pack" and _free_slots() > 0:
		return
	var wanted: = []
	for w in str(_val("gr_notify_altars")).split(",", false):
		wanted.append(w.strip_edges().to_lower())
	for name in names:
		if name.to_lower() in wanted:
			_say("A portal to the %s altar has opened." % name)

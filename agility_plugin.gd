extends Node3D











const Mods: = preload("res://mods.gd")
const Style: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const MOD: = "mod_agility"
const AGILITY: = 16
const MARK: = 11849
const TICKET: = 29480
const REACH: = 39.0
const START_REACH: = 8.0
const ORANGE: = Color(1.0, 0.784, 0.0)
const ARENA: = Rect2i(2759, 9544, 48, 49)
const ARENA_SECS: = 60.0
const BOX_W: = 150.0
const ROW: = 18.0
const PAD: = 4.0

var main: Node3D
var side: Node
var _course: = {}
var _short_at: = {}
var _short: = {}
var _rims: = {}
var _overlay: Control
var _chunk: = Vector3i(-99999, 0, 0)
var _t: = 0.0
var _sig: = ""
var _marks: Array = []
var _mark_count: = 0
var _square: ArrayMesh
var _mats: = {}

var session_course: = ""
var total_laps: = 0
var laps_hour: = 0
var laps_goal: = 0
var lap_xp: = 0.0
var _last_lap: = - INF
var _lap_times: Array = []
var _box: Panel
var _rows: Array = []
var _arena_at: = Vector2i(-1, -1)
var _arena_until: = 0.0


func _ready() -> void :
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_obstacles)
	if main != null and main.hud_layer != null:
		main.hud_layer.add_child(_overlay)
	_square = preload("res://quest_helper.gd")._make_square()
	_box = Panel.new()
	_box.name = "AgilityLaps"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.08, 0.06, 0.72)
	sb.border_color = Color(0.32, 0.27, 0.18, 0.9)
	sb.set_border_width_all(1)
	_box.add_theme_stylebox_override("panel", sb)
	for i in 3:
		var a: = Style.label("", "caption", Color8(255, 235, 200), 1.0)
		var b: = Style.label("", "caption", Color.WHITE, 1.0)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for c in [a, b]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_box.add_child(c)
		_rows.append([a, b])
	_box.visible = false
	if main != null and main.hud_layer != null:
		main.hud_layer.add_child(_box)


func _on() -> bool:
	return Mods.on(side, MOD)


func _cfg(key: String) -> Variant:
	var v = side.settings.get(key) if side != null else null
	return Mods.defaults().get(key) if v == null else v


func _col(key: String) -> Color:
	return Color.html(str(_cfg(key)))





func on_agi(m: Dictionary) -> bool:
	if m.has("locs"):
		_course.clear()
		_short_at.clear()
		_short.clear()
		var l: Dictionary = m["locs"]
		for r in l.get("course", []):
			_course["%d,%d,%d" % [int(r[0]), int(r[1]), int(r[2])]] = true
		for r in l.get("short_at", []):
			_short_at["%d,%d,%d" % [int(r[0]), int(r[1]), int(r[2])]] = int(r[4])
		for r in l.get("short", []):
			_short[int(r[0])] = int(r[1])
		_chunk = Vector3i(-99999, 0, 0)
		return true
	if m.has("lap"):
		_lap(str(m.get("course", "")), float(m.get("xp", 0.0)))
		return true
	return false



func _lap(course: String, xp: float) -> void :
	if course != session_course:
		session_course = course
		total_laps = 0
		laps_hour = 0
		_lap_times.clear()
		_last_lap = - INF
	var now: = Time.get_ticks_msec() / 1000.0
	if _last_lap > - INF:
		_lap_times.append(now - _last_lap)
		if _lap_times.size() > 30:
			_lap_times.pop_front()
		var sum: = 0.0
		for d in _lap_times:
			sum += float(d)
		var avg: = sum / _lap_times.size()
		laps_hour = int(3600.0 / avg) if avg > 0.0 else 0
	_last_lap = now
	total_laps += 1
	if xp > 0.0:
		lap_xp = xp
	recalc_goal()
	_draw_box()



func recalc_goal() -> void :
	var ui = main.skills_ui if main != null else null
	if ui == null or ui.xps.size() <= AGILITY or lap_xp <= 0.0:
		laps_goal = 0
		return
	var xp: = int(ui.xps[AGILITY])
	var goal: = mini(preload("res://skills_ui.gd").xp_for_level(mini(int(ui.bases[AGILITY]) + 1, 127)), 200000000)
	laps_goal = ceili((goal - xp) / lap_xp) if goal > xp else 0


func on_xp(skill: int, _amount: int, _xp: int, _base: int) -> void :
	if skill == AGILITY and total_laps > 0:
		recalc_goal()
		_draw_box()



func on_hint(m: Dictionary) -> void :
	var at: = Vector2i(floori(float(m.get("x", -1))), floori(float(m.get("y", -1))))
	if m.has("off") or int(m.get("lv", -1)) != 3 or not ARENA.has_point(at):
		_arena_at = Vector2i(-1, -1)
		_arena_until = 0.0
		if main != null and main.infoboxes != null:
			main.infoboxes.drop("agility_arena")
		return
	var moved: = _arena_at != Vector2i(-1, -1) and _arena_at != at
	_arena_at = at
	if not moved or not _on():
		return
	if bool(_cfg("ag_arena_notify")) and main.chat != null:
		main.chat.add_message("Ticket location changed")
	if bool(_cfg("ag_arena_timer")):
		_arena_until = Time.get_ticks_msec() / 1000.0 + ARENA_SECS



func on_world(m: Dictionary) -> void :
	if not m.has("g"):
		return
	_place_marks()


func _place_marks() -> void :
	var at: Array = []
	if _on() and bool(_cfg("ag_marks")) and main.ground != null:
		for gid in main.ground.items:
			var it: Dictionary = main.ground.items[gid]
			if int(it["item"]) == MARK:
				at.append((it["node"] as Node3D).global_position)
	var changed: = (at.size() > 0) != (_mark_count > 0)
	_mark_count = at.size()
	for i in at.size():
		if i >= _marks.size():
			var q: = MeshInstance3D.new()
			q.mesh = _square
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(q)
			_marks.append(q)
		var mi: MeshInstance3D = _marks[i]
		mi.material_override = _flat(_col("ag_mark_col"))
		mi.global_position = (at[i] as Vector3) + Vector3(0, 0.06, 0)
		mi.visible = true
	for i in range(at.size(), _marks.size()):
		(_marks[i] as MeshInstance3D).visible = false
	if changed:
		_recolour()




func _draw_box() -> void :
	var lines: Array = []
	if _on() and bool(_cfg("ag_lap_count")) and _last_lap > - INF and session_course != "":
		lines.append(["Total Laps:", str(total_laps)])
		if bool(_cfg("ag_laps_goal")) and laps_goal > 0:
			lines.append(["Laps until goal:", str(laps_goal)])
		if bool(_cfg("ag_laps_hour")) and laps_hour > 0:
			lines.append(["Laps per hour:", str(laps_hour)])
	_box.visible = not lines.is_empty()
	if not _box.visible:
		return
	var k: = US.overlay()
	_box.size = Vector2(BOX_W, ROW * lines.size() + PAD * 2.0) * k
	for i in _rows.size():
		var a: Label = _rows[i][0]
		var b: Label = _rows[i][1]
		Style.apply(a, "caption", k)
		Style.apply(b, "caption", k)
		a.text = lines[i][0] if i < lines.size() else ""
		b.text = lines[i][1] if i < lines.size() else ""
		a.position = Vector2(PAD, PAD + ROW * i) * k
		a.size = Vector2(BOX_W - PAD * 2.0, ROW) * k
		b.position = a.position
		b.size = a.size


func box_size() -> Vector2:
	return Vector2(BOX_W, ROW * 3 + PAD * 2.0) * US.overlay()



static func home(vp: Vector2) -> Vector2:
	return preload("res://boss_timers.gd").home(vp) + Vector2(0.0, 124.0 * US.overlay())


func lap_box() -> Panel:
	return _box




func _process(delta: float) -> void :
	if _overlay != null:
		_overlay.queue_redraw()
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	var now: = Time.get_ticks_msec() / 1000.0
	if _last_lap > - INF and now - _last_lap >= maxf(float(_cfg("ag_lap_timeout")), 0.0) * 60.0:
		_last_lap = - INF
		_draw_box()
	_arena_box(now)
	var sig: = "%s|%s|%s|%s|%s|%s|%s|%s" % [_on(), _cfg("ag_clickboxes"), _cfg("ag_shortcuts"), _cfg("ag_col"), _cfg("ag_marks"), _cfg("ag_mark_col"), _agility(), main.world_act.agility_next if main != null and main.world_act != null else []]
	if sig != _sig:
		_sig = sig
		_chunk = Vector3i(-99999, 0, 0)
		_place_marks()
		_recolour()
		_draw_box()
	var p = main.player if main != null else null
	if p == null:
		return
	var here: = Vector2(p.global_position.x, - p.global_position.z)
	var chunk: = Vector3i(floori(here.x), floori(here.y), int(p.level))
	if chunk != _chunk:
		_chunk = chunk
		_refresh(here, int(p.level))


func _arena_box(now: float) -> void :
	if main == null or main.infoboxes == null:
		return
	if _arena_until > now and _on() and bool(_cfg("ag_arena_timer")):
		var tex: Texture2D = main.items_ui.icon_for(TICKET, 1) if main.items_ui != null else null
		main.infoboxes.put("agility_arena", tex, preload("res://buff_timers_ui.gd").clock(_arena_until - now), Color.WHITE, "Time left until location changes", 40)
	elif main.infoboxes.has_box("agility_arena"):
		main.infoboxes.drop("agility_arena")


func _agility() -> int:
	var ui = main.skills_ui if main != null else null
	return int(ui.levels[AGILITY]) if ui != null and ui.levels.size() > AGILITY else 1






func _refresh(here: Vector2, level: int) -> void :
	var want: = {}
	var show_course: bool = _on() and bool(_cfg("ag_clickboxes"))
	var show_short: bool = _on() and bool(_cfg("ag_shortcuts"))
	var next: Array = main.world_act.agility_next if main.world_act != null else []
	var has_next: = next.any( func(at): return int(at[2]) in [level, level + 1] and Vector2(float(at[0]), float(at[1])).distance_to(here) <= REACH)
	var course_row: Array = []
	var nearest: = INF
	if (show_course or show_short) and main.interact != null and not (_course.is_empty() and _short.is_empty() and _short_at.is_empty()):
		var rx: = floori(here.x / 64.0)
		var ry: = floori(here.y / 64.0)
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for row in main.interact._region(rx + dx, ry + dy):
					var lv: = int(row[2])
					if lv != level and lv != level + 1:
						continue
					if Vector2(float(row[0]), float(row[1])).distance_to(here) > REACH:
						continue
					var id_xz: = "%d,%d,%d" % [int(row[3]), int(row[0]), int(row[1])]
					var kind: = -2
					if show_course and _course.has(id_xz):
						var distance: = Rect2(Vector2(float(row[0]), float(row[1])), Vector2(float(row[4]), float(row[5]))).get_center().distance_to(here)
						var follows: = next.has([int(row[0]), int(row[1]), lv])
						if (has_next and follows or not has_next and distance <= START_REACH and lv == level) and distance < nearest:
							nearest = distance
							course_row = row
					elif show_short and (_short_at.has(id_xz) or _short.has(int(row[3]))):
						kind = int(_short_at.get(id_xz, _short.get(int(row[3]), 1)))
					if kind != -2:
						want[id_xz + ",%d" % lv] = [row, kind]
	if not course_row.is_empty():
		want["%d,%d,%d,%d" % [int(course_row[3]), int(course_row[0]), int(course_row[1]), int(course_row[2])]] = [course_row, -1]
	_rims.clear()
	for key in want:
		var row: Array = want[key][0]
		var x: = int(row[0])
		var z: = int(row[1])
		var w: = float(row[4])
		var l: = float(row[5])
		var height: float = main.player.height_at(x + w * 0.5, z + l * 0.5, int(row[2]))
		_rims[key] = {"box": AABB(Vector3(x, height, - (z + l)), Vector3(w, 1.0, l)), "short": want[key][1]}


func _recolour() -> void :
	if _overlay != null:
		_overlay.queue_redraw()



func _colour(lvl: int) -> Color:
	var c: = _col("ag_col")
	if lvl > _agility():
		c = ORANGE
	if bool(_cfg("ag_marks")) and _mark_count > 0:
		c = _col("ag_mark_col")
	return c



func _draw_obstacles() -> void :
	if main == null or main.player == null or not _on():
		return
	var cam: = main.get_viewport().get_camera_3d()
	if cam == null:
		return
	for entry in _rims.values():
		var rect: Rect2 = preload("res://aim_pick.gd")._screen_rect(cam, entry["box"])
		if not rect.has_area():
			continue
		var colour: = _colour(int(entry["short"]))

		_overlay.draw_rect(rect, Color(colour, 0.03))
		_overlay.draw_rect(rect, Color(0, 0, 0, 0.35), false, 1.5 * US.s)
		_overlay.draw_rect(rect, Color(colour, 0.7), false, US.s)


func _flat(c: Color) -> StandardMaterial3D:
	var key: = "f" + c.to_html()
	if not _mats.has(key):
		var m: = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		_mats[key] = m
	return _mats[key]

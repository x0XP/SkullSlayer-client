extends Node3D















const Mods: = preload("res://mods.gd")
const QuestHelper: = preload("res://quest_helper.gd")
const NameTag: = preload("res://name_tag.gd")
const MOD: = "mod_tempoross"
const TICK: = 0.6
const COVE: = Rect2i(3008, 2816, 64, 64)
const RUINS: = Rect2i(3072, 2816, 128, 64)
const RAW: = 25564
const COOKED: = 25565
const CRYSTAL: = 25566
const DOUBLE_SPOT: = 10569
const ICON_FISH: = 25565
const ICON_TOTAL: = 6674
const ICON_DAMAGE: = 21028
const ICON_PHASE: = 25602
const ICON_REWARD: = 25574
const FIRE_SPREAD: = 40
const CLOUD_FIRE: = 16
const WAVE: = 13
const CLOUD_GAP: = 20.0
const LIFT: = 1.1
const PIE_SIZE: = 0.42

var main: Node
var showing: = false
var phase: = 1
var tied: = false
var dbl: = 0
var dbl_total: = 0
var energy: = 0
var intro: = true
var storm: = 0
var storm_max: = 350
var sites: Array = []
var fires: Array = []
var clouds: Array = []
var wave: = -1
var permits: = -1
var _ends: = {}
var _marks: = {}
var _square: ArrayMesh
var _pie_shader: Shader
var _mats: = {}
var _last_cloud: = -100.0
var _storm_told: = false
var _wait: = 0.0


func _init(m: Node = null) -> void :
	main = m


func _ready() -> void :
	_square = QuestHelper._make_square()
	_pie_shader = Shader.new()
	_pie_shader.code = preload("res://resource_timers.gd").PIE


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)


func _on() -> bool:
	return main != null and Mods.on(main.side, MOD)


func _col(key: String) -> Color:
	return Color.from_string(str(_val(key)), Color.WHITE)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _say(text: String) -> void :
	if _on() and main.get("chat") != null:
		main.chat.add_message(text)



func on_tp(msg: Dictionary) -> void :
	if msg.has("off"):
		showing = false
		_clear_marks()
		return
	var now: = _now()
	showing = true
	intro = int(msg.get("intro", 0)) == 1
	phase = int(msg.get("ph", phase))
	tied = int(msg.get("tied", 0)) == 1
	var e: = int(msg.get("e", 0))
	if not intro and energy > 0 and e <= 0 and bool(_val("tr_vuln_notify")):
		_say("Tempoross is vulnerable.")
	energy = e
	storm = int(msg.get("storm", 0))
	storm_max = maxi(1, int(msg.get("stormmax", 350)))
	if bool(_val("tr_storm_notify")) and not intro:
		if storm > roundi(storm_max * int(_val("tr_storm_pct")) / 100.0):
			if not _storm_told:
				_say("You are running out of time!")
				_storm_told = true
		else:
			_storm_told = false
	var d: = int(msg.get("dbl", 0))
	if d > 0 and dbl <= 0:
		dbl_total = d
		if bool(_val("tr_double_notify")):
			_say("A double Harpoonfish spot has appeared.")
	dbl = d
	var cl: Array = msg.get("cl", [])
	if not cl.is_empty() and clouds.is_empty() and now - _last_cloud > CLOUD_GAP:
		_last_cloud = now
		if bool(_val("tr_cloud_notify")):
			_say("A strong wind blows as clouds roll in...")
	clouds = cl
	var wv: = int(msg.get("wv", -1))
	if wv >= 0 and wave < 0 and bool(_val("tr_wave_notify")):
		_say("A colossal wave closes in...")
	wave = wv
	sites = msg.get("st", [])
	fires = msg.get("fi", [])
	_set_end("dbl", d, now)
	_set_end("wave", wv, now)
	for f in fires:
		_set_end("f%d,%d" % [int(f[0]), int(f[1])], int(f[2]), now)
	for c in clouds:
		_set_end("c%d,%d" % [int(c[0]), int(c[1])], int(c[2]), now)
	_wait = 0.0



func on_perm(msg: Dictionary) -> void :
	permits = int(msg.get("n", 0))
	_wait = 0.0


func clear() -> void :
	showing = false
	permits = -1
	dbl = 0
	wave = -1
	fires = []
	clouds = []
	sites = []
	_ends.clear()
	_clear_marks()
	_drop_boxes()



func _set_end(key: String, ticks: int, now: float) -> void :
	if ticks < 0:
		_ends.erase(key)
		return
	var end: = now + ticks * TICK
	if not _ends.has(key) or absf(float(_ends[key]) - end) > 0.5:
		_ends[key] = end


func _me() -> Vector2i:
	if main == null or main.player == null:
		return Vector2i(-1, -1)
	var p: Vector2 = main.player.pos
	return Vector2i(floori(p.x), floori( - p.y))


func in_cove() -> bool:
	return showing and COVE.has_point(_me())


func in_ruins() -> bool:
	return RUINS.has_point(_me()) and main.player != null and int(main.player.level) == 0


func _count(ids: Array) -> int:
	var n: = 0
	if main == null or main.get("items_ui") == null:
		return 0
	for it in main.items_ui.inv_items:
		if not (it as Array).is_empty() and int(it[0]) in ids:
			n += int(it[1])
	return n


func _icon(id: int) -> Texture2D:
	return main.items_ui.icon_for(id, 1) if main != null and main.get("items_ui") != null else null


func _process(delta: float) -> void :
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.1
	if not _on():
		_clear_marks()
		_drop_boxes()
		return
	_boxes()
	if in_cove():
		_draw_marks(_now())
	else:
		_clear_marks()




func _drop_boxes() -> void :
	if main != null and main.get("infoboxes") != null and main.infoboxes != null:
		main.infoboxes.drop_all("tr_")


func _boxes() -> void :
	if main.get("infoboxes") == null or main.infoboxes == null:
		return
	var ib = main.infoboxes
	var keep: = []
	if in_cove():
		var raw: = _count([RAW])
		var cooked: = _count([COOKED])
		var crystal: = _count([CRYSTAL])
		if bool(_val("tr_phase")):
			ib.put("tr_phase", _icon(ICON_PHASE), str(phase), Color.WHITE, "Phase %d" % phase, 40)
			keep.append("tr_phase")
		if bool(_val("tr_damage")):
			var dmg: = raw * 10 + cooked * 15 + crystal * 10
			ib.put("tr_damage", _icon(ICON_DAMAGE), str(dmg), Color.WHITE, "Damage: %d" % dmg, 41)
			keep.append("tr_damage")
		if bool(_val("tr_fish")):
			ib.put("tr_fish", _icon(ICON_FISH), "%d/%d" % [raw + crystal, cooked], Color.WHITE, "Uncooked fish: %d\nCooked fish: %d" % [raw + crystal, cooked], 42)
			ib.put("tr_total", _icon(ICON_TOTAL), str(raw + crystal + cooked), Color.WHITE, "Total: %d" % (raw + crystal + cooked), 43)
			keep.append_array(["tr_fish", "tr_total"])
	elif in_ruins() and permits >= 0 and bool(_val("tr_reward")):
		ib.put("tr_reward", _icon(ICON_REWARD), str(permits), Color.WHITE, "%d reward permit%s" % [permits, "" if permits == 1 else "s"], 44)
		keep.append("tr_reward")
	ib.drop_all("tr_", keep)




func _draw_marks(now: float) -> void :
	var want: = {}
	var fire_mode: = int(_val("tr_fires"))
	if fire_mode > 0:
		var fc: = _col("tr_fire_col")
		for f in fires:
			var k: = "f%d,%d" % [int(f[0]), int(f[1])]
			want[k] = [float(f[0]), float(f[1]), 2, fc, fire_mode if int(f[2]) >= 0 else 0, _left(k, now) / (FIRE_SPREAD * TICK), _left(k, now)]
		for c in clouds:
			var k: = "c%d,%d" % [int(c[0]), int(c[1])]
			want[k] = [float(c[0]), float(c[1]), 2, fc, fire_mode, _left(k, now) / (CLOUD_FIRE * TICK), _left(k, now)]
	if bool(_val("tr_double")) and dbl > 0:
		var spot: = _double_spot()
		if spot != Vector2i(-1, -1):
			want["dbl"] = [float(spot.x), float(spot.y), 1, _col("tr_double_col"), 1, _left("dbl", now) / maxf(TICK, dbl_total * TICK), _left("dbl", now)]
	var wave_mode: = int(_val("tr_wave"))
	if wave_mode > 0 and wave >= 0:
		var mine: = _my_site()
		for i in sites.size():
			var s: Array = sites[i]
			var col: = _col("tr_broken_col") if int(s[2]) == 1 else (_col("tr_tied_col") if i == mine else _col("tr_wave_col"))
			want["s%d,%d" % [int(s[0]), int(s[1])]] = [float(s[0]), float(s[1]), 1, col, wave_mode, _left("wave", now) / (WAVE * TICK), _left("wave", now)]
	for k in _marks.keys():
		if not want.has(k):
			_free_mark(k)
	for k in want:
		_show_mark(k, want[k])


func _left(key: String, now: float) -> float:
	return maxf(0.0, float(_ends.get(key, now)) - now)



func _double_spot() -> Vector2i:
	if main.get("npcs") == null or main.npcs == null:
		return Vector2i(-1, -1)
	for key in main.npcs.npcs:
		var n: Dictionary = main.npcs.npcs[key]
		if int(n.get("id", 0)) == DOUBLE_SPOT and n.get("node") is Node3D:
			var p: Vector3 = (n["node"] as Node3D).global_position
			return Vector2i(floori(p.x), floori( - p.z))
	return Vector2i(-1, -1)



func _my_site() -> int:
	if not tied:
		return -1
	var me: = _me()
	var best: = -1
	var far: = 1000000000.0
	for i in sites.size():
		var d: = Vector2(float(sites[i][0]) - me.x, float(sites[i][1]) - me.y).length()
		if d < far:
			far = d
			best = i
	return best


func _show_mark(k: String, w: Array) -> void :
	var m: Dictionary = _marks.get(k, {})
	var size: = int(w[2])
	var cx: float = float(w[0]) + size / 2.0
	var cz: float = float(w[1]) + size / 2.0
	var level: = int(main.player.level) if main.player != null else 0
	var ground: Vector3 = main.npcs._ground(cx, cz, level) if main.get("npcs") != null and main.npcs != null else Vector3(cx, 0, - cz)
	if m.is_empty():
		var node: = Node3D.new()
		add_child(node)
		var sq: = MeshInstance3D.new()
		sq.mesh = _square
		sq.scale = Vector3(size, 1, size)
		sq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(sq)
		var quad: = QuadMesh.new()
		quad.size = Vector2(PIE_SIZE, PIE_SIZE)
		var mat: = ShaderMaterial.new()
		mat.shader = _pie_shader
		quad.material = mat
		var pie: = MeshInstance3D.new()
		pie.mesh = quad
		pie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pie.position = Vector3(0, LIFT, 0)
		node.add_child(pie)
		var label: = NameTag.make()
		label.position = Vector3(0, LIFT, 0)
		node.add_child(label)
		m = {"node": node, "square": sq, "pie": pie, "mat": mat, "label": label}
		_marks[k] = m
	(m["node"] as Node3D).global_position = ground + Vector3(0, 0.06, 0)
	var col: Color = w[3]
	(m["square"] as MeshInstance3D).material_override = _mat(col)
	var mode: = int(w[4])
	var pie: MeshInstance3D = m["pie"]
	pie.visible = mode == 1
	if pie.visible:
		(m["mat"] as ShaderMaterial).set_shader_parameter("frac", clampf(float(w[5]), 0.0, 1.0))
		(m["mat"] as ShaderMaterial).set_shader_parameter("col", col)
	var label: Sprite3D = m["label"]
	label.visible = mode == 2 or mode == 3
	if label.visible:
		var secs: = float(w[6])
		var text: = str(int(ceil(secs / TICK))) if mode == 2 else "%.1f" % secs
		if str(label.get_meta("text", "")) != text:
			label.set_meta("text", text)
			NameTag.draw_runs(label, [[text, col]])


func _mat(c: Color) -> StandardMaterial3D:
	var key: = c.to_html()
	if not _mats.has(key):
		var m: = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if c.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
		m.no_depth_test = true
		m.render_priority = 1
		_mats[key] = m
	return _mats[key]


func _free_mark(k: String) -> void :
	(_marks[k]["node"] as Node).queue_free()
	_marks.erase(k)


func _clear_marks() -> void :
	for k in _marks.keys():
		_free_mark(k)

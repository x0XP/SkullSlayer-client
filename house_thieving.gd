extends Node3D


















const Mods: = preload("res://mods.gd")
const Highlights: = preload("res://highlights.gd")
const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const QuestHelper: = preload("res://quest_helper.gd")
const MOD: = "mod_house_thieving"
const CITIZENS: = [13302, 13303, 13304, 13305]

const HOUSES: = {
	"Lavinia": {"owner": 13312, "door": Vector2i(1668, 3094), "window": Vector2i(1670, 3088), "inside": [[1665, 3088, 1676, 3094]], 
		"chests": [Vector2i(1666, 3093), Vector2i(1669, 3089), Vector2i(1675, 3088), Vector2i(1676, 3091)]}, 
	"Victor": {"owner": 13313, "door": Vector2i(1636, 3103), "window": Vector2i(1637, 3094), "inside": [[1631, 3096, 1640, 3103], [1637, 3093, 1641, 3095]], 
		"chests": [Vector2i(1633, 3103), Vector2i(1640, 3094), Vector2i(1635, 3099), Vector2i(1631, 3101)]}, 
	"Caius": {"owner": 13314, "door": Vector2i(1631, 3121), "window": Vector2i(1638, 3124), "inside": [[1631, 3112, 1640, 3124]], 
		"chests": [Vector2i(1635, 3124), Vector2i(1640, 3122), Vector2i(1632, 3117), Vector2i(1636, 3123)]}, 
}
const STATUE_SOUND: = 2655
const VALUABLE: = 29332
const DISTANCE_OWNER: = 5
const DISTANCE_DOOR: = 8
const FLICK: = 0.45
const WIDTH: = 196.0
const ROW: = 18.0
const PAD: = 4.0
const TEXT: = Color8(255, 255, 255)
const ORANGE: = Color(1.0, 0.784, 0.0)
const RED: = Color(1, 0, 0)
const NONE: = -1000000000.0

var main: Node
var away: = ""
var back_at: = -1.0
var bonus: = Vector2i(-1, -1)
var bonus_since: = NONE
var distract_since: = NONE
var price: = 55
var _owner_said: = false
var _since_said: = false
var distracted: = {}
var arrow: Node3D
var _back: Panel
var _rows: Array = []
var _k: = 0.0
var _tiles: = {}
var _glowing: = {}
var _icons: = {}
var _mats: = {}
var _square: ArrayMesh
var _icon_tex: Texture2D
var _wait: = 0.0
var _step_scale: = 0.0


func _init(m: Node = null) -> void :
	main = m


func _ready() -> void :
	_square = QuestHelper._make_square()
	arrow = preload("res://hint_arrow.gd").new()
	arrow.npcs = main.get("npcs") if main != null else null
	arrow.player = main.get("player") if main != null else null
	add_child(arrow)
	_back = Panel.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: = StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.08, 0.06, 0.72)
	box.border_color = Color(0.32, 0.27, 0.18, 0.9)
	box.set_border_width_all(1)
	_back.add_theme_stylebox_override("panel", box)
	_back.visible = false
	for _i in 5:
		var a: = UiStyle.label("", "caption", TEXT)
		var b: = UiStyle.label("", "caption", TEXT)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for c in [a, b]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_back.add_child(c)
		_rows.append([a, b])



func panel() -> Panel:
	return _back


func _val(key: String) -> Variant:
	return main.side.settings.get(key, Mods.defaults().get(key)) if main != null and main.side != null else Mods.defaults().get(key)


func _on() -> bool:
	return main != null and Mods.on(main.side, MOD)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0



func on_hrob(msg: Dictionary) -> void :
	price = int(msg.get("price", price))
	var name: = str(msg.get("house", ""))
	if int(msg.get("away", 0)) == 1:
		away = name
		back_at = _now() + float(msg.get("back", 0)) / 1000.0
	elif name == away:
		away = ""
		back_at = -1.0
	var b = msg.get("bonus")
	var tile: = Vector2i(int(b[0]), int(b[1])) if b is Array and (b as Array).size() >= 2 else Vector2i(-1, -1)
	if tile != bonus and tile.x >= 0:
		bonus_since = _now()
		_notice("ht_say_bonus", "Bonus Loot opportunity!")
	bonus = tile
	_wait = 0.0



func on_distract(msg: Dictionary) -> void :
	var key: = int(msg.get("npc", -1))
	if int(msg.get("on", 0)) == 1:
		if distracted.is_empty() and (_in_house() == "" or (_in_house() == "Lavinia" and bool(_val("ht_in_house_box")) and bool(_val("ht_in_house_icon")))):
			_notice("ht_say_distract", "A Wealthy citizen is being distracted!")
		distracted[key] = _now() + float(msg.get("until", 0)) / 1000.0
		if (_in_house() == "" or (bool(_val("ht_in_house_box")) and _in_house() == "Lavinia")) and bool(_val("ht_distract_box")):
			distract_since = _now()
			_since_said = false
	else:
		distracted.erase(key)
	_wait = 0.0



func on_msg(msg: Dictionary) -> void :
	if str(msg.get("text", "")).to_lower().begins_with("you can't spot anything else worth taking"):
		_notice("ht_say_empty", "You can't spot anything else worth stealing.")



func _notice(key: String, text: String) -> void :
	if _on() and in_civitas() and bool(_val(key)) and main.get("chat") != null:
		main.chat.add_message(text, 1)



func tooltip_lines(id: int, count: int) -> Array:
	if id != VALUABLE or not _on() or not in_civitas():
		return []
	return [["Value: %s" % preload("res://item_prices.gd").commas(count * price), TEXT]]



func mute(id: int) -> bool:
	return id == STATUE_SOUND and _on() and bool(_val("ht_mute_statue")) and _in_house() != ""


func clear() -> void :
	away = ""
	back_at = -1.0
	bonus = Vector2i(-1, -1)
	bonus_since = NONE
	distract_since = NONE
	distracted.clear()
	_hide_all()


func _me() -> Vector2i:
	if main == null or main.player == null:
		return Vector2i(-1, -1)
	var p: Vector2 = main.player.pos
	return Vector2i(floori(p.x), floori( - p.y))


func in_civitas() -> bool:
	var t: = _me()
	return main.player != null and int(main.player.level) == 0 and t.y >= 3072 and t.y < 3136 and t.x >= 1600 and t.x < 1728



func _in_house() -> String:
	var t: = _me()
	for name in HOUSES:
		for r in HOUSES[name]["inside"]:
			if t.x >= r[0] and t.x <= r[2] and t.y >= r[1] and t.y <= r[3]:
				return name
	return ""


func _col(key: String) -> Color:
	return Color.from_string(str(_val(key)), Color.WHITE)



func _process(delta: float) -> void :
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.25
	if not _on() or not in_civitas():
		if _back.visible or not _tiles.is_empty() or not _glowing.is_empty() or not _icons.is_empty() or not arrow.target.is_empty():
			_hide_all()
		distract_since = NONE
		return
	var now: = _now()
	for k in distracted.keys():
		if now > float(distracted[k]) + 1.0:
			distracted.erase(k)
	var house: = _in_house()
	if house == "":
		bonus_since = NONE
	_box(house, now)
	_marks(house, now)
	_timed_notices(house, now)
	_door_arrow(house)


func _hide_all() -> void :
	_back.visible = false
	for k in _tiles.keys():
		_highlight("tile", k, null)
	for k in _glowing.keys():
		_highlight("npc", k, null)
	for k in _icons.keys():
		(_icons[k] as Node).queue_free()
	_icons.clear()
	arrow.on_hint({"off": 1})



func _timed_notices(house: String, now: float) -> void :
	var coming: = house != "" and house == away and _owner_near(house)
	if coming and not _owner_said:
		_notice("ht_say_owner", "The owner is coming home! RUUUUUUNN!")
	_owner_said = coming
	var after: = int(_val("ht_say_since"))
	if after > 0 and distract_since > NONE and not _since_said and int(now - distract_since) >= after and (house == "" or (house == "Lavinia" and bool(_val("ht_in_house_box")))):
		_since_said = true
		_notice("ht_say_distract", "It has been %d second%s since the last distraction" % [after, "" if after == 1 else "s"])




func _box(house: String, now: float) -> void :
	var lines: = []
	if distract_since > NONE and bool(_val("ht_distract_box")) and (house == "" or (house == "Lavinia" and bool(_val("ht_in_house_box")))):
		var s: = int(now - distract_since)
		lines.append(["Time since distraction:", "%ds" % s, RED if s > 90 else (ORANGE if s > 70 else TEXT)])
	if away != "" and bool(_val("ht_owner_box")):
		var left: = int(ceil(maxf(0.0, back_at - now)))
		lines.append(["Empty house:", away, TEXT])
		lines.append(["Owner back in:", "%ds" % left, RED if left <= 30 else (ORANGE if left <= 40 else TEXT)])
	if house != "" and bonus_since > NONE and bool(_val("ht_bonus_box")):
		var s: = int(now - bonus_since)
		lines.append(["Time since Bonus Chest:", "%ds" % s, RED if s > 45 else (ORANGE if s > 30 else TEXT)])
	if house != "" and house == away and _owner_near(house):
		lines.append(["The owner is coming home!", "", RED])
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
	_back.position = preload("res://barrows_plugin.gd").home(vp)
	_back.size = Vector2(WIDTH, ROW * lines.size() + PAD * 2.0) * k
	for i in _rows.size():
		var a: Label = _rows[i][0]
		var b: Label = _rows[i][1]
		a.visible = i < lines.size()
		b.visible = a.visible
		if not a.visible:
			continue
		var y: = (PAD + ROW * i) * k
		var full: bool = lines[i][1] == ""
		a.position = Vector2(PAD * k, y)
		a.size = Vector2(WIDTH - PAD * 2.0 - (0.0 if full else 50.0), ROW) * k
		a.text = lines[i][0]
		a.add_theme_color_override("font_color", lines[i][2] if full else TEXT)
		b.position = Vector2((WIDTH - 50.0 - PAD) * k, y)
		b.size = Vector2(50.0, ROW) * k
		b.text = lines[i][1]
		b.add_theme_color_override("font_color", lines[i][2])



func _owner_near(house: String) -> bool:
	if main.npcs == null:
		return false
	var h: Dictionary = HOUSES[house]
	for key in main.npcs.npcs:
		var e: Dictionary = main.npcs.npcs[key]
		if int(e.get("id", 0)) == int(h["owner"]):
			var at: Vector3 = (e["node"] as Node3D).global_position
			var d: Vector2i = h["door"]
			if maxi(absi(floori(at.x) - d.x), absi(floori( - at.z) - d.y)) < DISTANCE_OWNER:
				return true
	return false




func _marks(house: String, now: float) -> void :
	var want: = {}
	for name in HOUSES:
		var h: Dictionary = HOUSES[name]
		if bool(_val("ht_all_chests")):
			for c in h["chests"]:
				want["%d,%d" % [c.x, c.y]] = _col("ht_chest_col")
		if bool(_val("ht_windows")):
			want["%d,%d" % [h["window"].x, h["window"].y]] = _col("ht_window_col")
		if name == away and bool(_val("ht_doors")):
			want["%d,%d" % [h["door"].x, h["door"].y]] = _col("ht_door_col")
	if bonus.x >= 0 and bool(_val("ht_bonus")):
		want["%d,%d" % [bonus.x, bonus.y]] = _col("ht_bonus_col")
	for k in _tiles.keys():
		if not want.has(k):
			_highlight("tile", k, null)
	for k in want:
		_highlight("tile", k, want[k])

	var lit: = {}
	var icons: = {}
	var icon_ok: bool = house == "" or bool(_val("ht_in_house_icon"))
	if main.npcs != null:
		for key in main.npcs.npcs:
			var e: Dictionary = main.npcs.npcs[key]
			var id: = int(e.get("id", 0))
			var c = null
			if id in CITIZENS:
				if distracted.has(int(key)) and bool(_val("ht_distracted")):
					c = _col("ht_distract_col")
					if icon_ok:
						icons[key] = float(distracted[int(key)]) - now
				elif bool(_val("ht_citizens")):
					c = _col("ht_citizen_col")
			elif id >= 13312 and id <= 13314 and bool(_val("ht_owners")):
				c = _col("ht_owner_col")
			if c != null:
				lit[key] = true
				_highlight("npc", key, c, distracted.has(int(key)))
	for k in _glowing.keys():
		if not lit.has(k):
			_highlight("npc", k, null)
	_distract_icons(icons, now)



func _highlight(what: String, target, colour, dot: = false) -> void :
	if what == "npc":
		if colour == null:
			Highlights.of(main).clear("house_thieving", target)
			_glowing.erase(target)
		else:
			Highlights.of(main).light("house_thieving", target, {"outline": colour, "minimap": colour} if dot else {"outline": colour})
			_glowing[target] = true
		return
	var m: MeshInstance3D = _tiles.get(target)
	if colour == null:
		if m != null:
			m.queue_free()
		_tiles.erase(target)
		return
	if m == null:
		m = MeshInstance3D.new()
		m.mesh = _square
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_tiles[target] = m
		var xz: PackedStringArray = String(target).split(",")
		var x: = float(xz[0]) + 0.5
		var z: = float(xz[1]) + 0.5
		m.global_position = (main.npcs._ground(x, z, 0) if main.npcs != null else Vector3(x, 0, - z)) + Vector3(0, 0.06, 0)
	m.material_override = _mat(colour)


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



func _distract_icons(want: Dictionary, now: float) -> void :
	var as_arrow: = bool(_val("ht_arrow"))
	for k in _icons.keys():
		if not want.has(k) or not main.npcs.npcs.has(k) or (_icons[k] as Node).has_node("arrow") != as_arrow:
			(_icons[k] as Node).queue_free()
			_icons.erase(k)
	var shown: bool = bool(_val("ht_no_flash")) or int(now / FLICK) % 2 == 0
	for k in want:
		if not main.npcs.npcs.has(k):
			continue
		var s: Sprite3D = _icons.get(k)
		if s == null:
			s = Sprite3D.new()
			s.texture = null if as_arrow else _icon()
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.no_depth_test = true
			s.render_priority = 2
			s.pixel_size = 0.02
			s.position = Vector3(0, 2.4, 0)
			var t: = Label3D.new()
			t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			t.no_depth_test = true
			t.render_priority = 2
			t.pixel_size = 0.004
			t.font = UiStyle.font("b12")
			t.font_size = 32
			t.outline_size = 6
			t.outline_modulate = Color(0, 0, 0)
			t.position = Vector3(0, -0.42, 0)
			s.add_child(t)
			if as_arrow:
				var a: = QuestHelper.make_arrow()
				a.name = "arrow"
				s.add_child(a)
			(main.npcs.npcs[k]["node"] as Node3D).add_child(s)
			_icons[k] = s
		s.modulate = Color(1, 1, 1, 1 if shown else 0)
		if as_arrow:
			(s.get_node("arrow") as Node3D).visible = shown
		var t: Label3D = s.get_child(0)
		t.text = "%ds" % int(ceil(maxf(0.0, float(want[k]))))
		t.modulate = _col("ht_distract_col")


func _icon() -> Texture2D:
	if _icon_tex == null:
		var p: = preload("res://asset_path.gd").of("res://assets/ui/skill_thieving.png")
		var img: = Image.load_from_file(p) if FileAccess.file_exists(p) else null
		_icon_tex = ImageTexture.create_from_image(img) if img != null else null
	return _icon_tex





func _door_arrow(house: String) -> void :
	var server_arrow = main.orbs.hint_arrow if main.get("orbs") != null else null
	var busy: bool = server_arrow != null and not (server_arrow.target as Dictionary).is_empty()
	var want: = {}
	if away != "" and house == "" and not busy:
		var d: Vector2i = HOUSES[away]["door"]
		var me: = _me()
		if maxi(absi(me.x - d.x), absi(me.y - d.y)) > DISTANCE_DOOR:
			want = {"x": d.x + 0.5, "y": d.y + 0.5, "lv": 0}
	if want != arrow.target:
		arrow.on_hint(want if not want.is_empty() else {"off": 1})

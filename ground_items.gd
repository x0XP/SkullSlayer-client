extends Control












const Mods: = preload("res://mods.gd")
const LootBeam: = preload("res://loot_beam.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const Binds: = preload("res://binds.gd")

const MOD: = "mod_ground_items"
const BIND: = "ground_items"
const MAX_DISTANCE: = 2500.0 / 128.0
const STRING_GAP: = 15.0
const RECTANGLE_SIZE: = 8.0
const TIMER_D: = 10.0
const PUBLIC_TIMER: = Color(1, 1, 0)
const PRIVATE_TIMER: = Color(0, 1, 0)
const LIFT: = 0.75
const CAP: = 40
const REBUILD_S: = 0.25
const FONT: = "p12"
const PX: = 16
const COINS: = 995

const NONE: = 0
const HIGHLIGHTED: = 1
const HIDDEN: = 2

var ground: Node3D
var _rev: = 0
var _hl_list: Array = []
var _hidden_list: Array = []
var _lists_text: = ["", ""]
var _cls: = {}
var _labels: Array = []
var _dirty: = true
var _since: = 0.0
var _tile: = Vector2i(1 << 30, 0)
var _cam_xf: = Transform3D()
var _vp: = Vector2.ZERO
var _tick: = 0.0
var _hot: = false
var _hide_all: = false
var _last_press: = -1
var _boxes: Array = []
var _hover: = -1
var _connected: = false
var hold: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _side() -> Node:
	return ground.side if ground != null else null


func _cfg(key: String) -> Variant:
	var s: = _side()
	var v = s.settings.get(key) if s != null else null
	return Mods.defaults().get(key) if v == null else v


func on() -> bool:
	return Mods.on(_side(), MOD)



func mark() -> void :
	_dirty = true


func _on_setting(key: String, _v: Variant) -> void :
	if key.begins_with("gi_") or key == MOD:
		_reset()



func _reset() -> void :
	_lists_text = [str(_cfg("gi_highlighted")), str(_cfg("gi_hidden"))]
	_hl_list = parse_list(_lists_text[0])
	_hidden_list = parse_list(_lists_text[1])
	_cls.clear()
	_rev += 1
	_dirty = true
	queue_redraw()


func rev() -> int:
	return _rev





static func parse_list(text: String) -> Array:
	var out: Array = []
	for part in text.split(","):
		var t: = threshold(part.strip_edges())
		if not t.is_empty():
			out.append(t)
	return out



static func threshold(entry: String) -> Dictionary:
	if entry == "":
		return {}
	var less: = false
	var qty: = 0
	var wild: = entry.contains("*")
	for i in range(entry.length() - 1, -1, -1):
		var c: = entry[i]
		if (c >= "0" and c <= "9") or c == " " or c == "\t":
			continue
		if c == "<" or c == ">":
			less = c == "<"
			if i + 1 < entry.length():
				var n: = entry.substr(i + 1).strip_edges()
				if n.is_valid_int():
					qty = int(n)
				else:
					qty = 0
					less = false
				entry = entry.substr(0, i)
		break
	var name: = entry.strip_edges()
	var t: = {"name": name.to_lower(), "qty": qty, "less": less, "wild": wild}
	if wild:
		var rx: = RegEx.new()
		var parts: Array = []
		for part in name.to_lower().split("*"):
			parts.append(_quote(part))
		rx.compile("^" + ".*".join(parts) + "$")
		t["rx"] = rx
	return t


static func _quote(s: String) -> String:
	var out: = ""
	for c in s:
		out += ("\\" + c) if "\\^$.|?*+()[]{}".contains(c) else c
	return out



static func matches(list: Array, name: String, qty: int) -> int:
	var n: = name.to_lower()
	for t in list:
		if not t["wild"] and t["name"] == n and _holds(t, qty):
			return 2
	for t in list:
		if t["wild"] and (t["rx"] as RegEx).search(n) != null and _holds(t, qty):
			return 1
	return 0


static func _holds(t: Dictionary, qty: int) -> bool:
	return qty < int(t["qty"]) if t["less"] else qty > int(t["qty"])



func list_state(name: String, qty: int) -> int:
	if _lists_text[0] != str(_cfg("gi_highlighted")) or _lists_text[1] != str(_cfg("gi_hidden")):
		_reset()
	var hl: = matches(_hl_list, name, qty)
	if hl == 2:
		return HIGHLIGHTED
	var hi: = matches(_hidden_list, name, qty)
	if hi == 2:
		return HIDDEN
	if hl == 1:
		return HIGHLIGHTED
	if hi == 1:
		return HIDDEN
	return NONE



func _value(ge: int, ha: int) -> int:
	match int(_cfg("gi_value_mode")):
		0: return ha
		1: return ge
	return maxi(ge, ha)


const HIDE_UNDER: = [0, 100, 1000, 5000, 10000, 50000, 100000, 1000000]



func classify(item: int, qty: int, ge: int, ha: int, tradeable: bool) -> Array:
	var key: = "%d,%d,%d" % [item, qty, ge]
	if _cls.has(key):
		return _cls[key]
	var name: String = ground.items_ui.item_name(item) if ground != null and ground.items_ui != null else ""
	var state: = list_state(name, qty)
	var col = null
	if state == HIGHLIGHTED:
		col = Color.from_string(str(_cfg("gi_hl_col")), Color("#aa00ff"))
	elif state != HIDDEN:
		var tier: = LootBeam.tier_of(_value(ge, ha))
		if tier >= 0:
			col = LootBeam.TIERS[tier][1]
	var under: = int(HIDE_UNDER[clampi(int(_cfg("gi_hide_under")), 0, HIDE_UNDER.size() - 1)])
	var can_hide: bool = ge > 0 or tradeable or not bool(_cfg("gi_keep_untradeable"))
	var hidden: bool = state == HIDDEN or (state != HIGHLIGHTED and can_hide and ge < under and ha < under)
	var colour: Color = col if col != null else (Color.from_string(str(_cfg("gi_hidden_col")), Color(0.5, 0.5, 0.5)) if hidden
		else Color.from_string(str(_cfg("gi_default_col")), Color.WHITE))
	var out: = [state, col != null, hidden, colour]
	_cls[key] = out
	return out



func item_class(it: Dictionary) -> Array:
	var item: = int(it["item"])
	var count: = int(it["count"])
	return classify(item, count, int(it["value"]), _ha(it), not bool(it["untr"]))


static func _ha(it: Dictionary) -> int:
	return int(it["count"]) if int(it["item"]) == COINS else int(it.get("ha", 0))



func beam_state(it: Dictionary) -> int:
	if not on():
		return -1
	var c: = item_class(it)
	if int(c[0]) == HIDDEN:
		return 0
	if int(c[0]) == HIGHLIGHTED and bool(_cfg("gi_hl_beams")):
		return 1
	return -1




func menu_state(it: Dictionary, drops: int) -> Dictionary:
	var n: = maxi(drops, 1)
	var ge: = int(it["value"]) * n
	var ha: = _ha(it) * n
	if not on():
		return {"hidden": false, "col": null, "value": maxi(ge, ha), "sort": false}
	var c: = classify(int(it["item"]), int(it["count"]) * n, ge, ha, not bool(it["untr"]))
	var mode: = int(_cfg("gi_hl_mode"))
	var tint = c[3] if (mode == 2 or mode == 3) and bool(c[1]) else null
	return {"hidden": bool(c[2]) and not bool(c[1]) and bool(_cfg("gi_menu_hide")), "col": tint, "value": _value(ge, ha), "sort": bool(_cfg("gi_menu_sort"))}



func _owned_ok(own: int) -> bool:
	return int(_cfg("gi_ownership")) != 2 or own == 1





static func stack_size(q: int) -> String:
	if q < 0:
		return "-" + stack_size( - q)
	if q < 10000:
		return _commas(q)
	var suffixes: = ["", "K", "M", "B"]
	var div: = 1.0
	var suffix: = ""
	for i in range(3, -1, -1):
		div = pow(10.0, i * 3)
		if float(q) / div >= 1.0:
			suffix = suffixes[i]
			break
	var v: = float(q) / div
	var s: = _commas(int(v))
	var frac: = str(snappedf(v - floorf(v), 0.001)).substr(1) if v != floorf(v) else ""
	s += frac
	if s.length() > 4:
		s = s.substr(0, 4)
	if s.ends_with("."):
		s = s.substr(0, 3)
	return s + suffix


static func _commas(n: int) -> String:
	var s: = str(n)
	var out: = ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out



func label_text(item: int, qty: int, ge: int, ha: int) -> String:
	var s: String = ground.items_ui.item_name(item) if ground.items_ui != null else "Item"
	if qty > 1:
		s += " (%s)" % stack_size(qty)
	if item != COINS:
		match int(_cfg("gi_price")):
			2:
				if ge > 0:
					s += " (GE: %s gp)" % stack_size(ge)
				if ha > 0:
					s += " (HA: %s gp)" % stack_size(ha)
			0:
				if ha > 0:
					s += " (%s gp)" % stack_size(ha)
			1:
				if ge > 0:
					s += " (%s gp)" % stack_size(ge)
	return s


func _player_spot() -> Vector2:
	var p: Node3D = ground.player
	return Vector2(p.global_position.x, - p.global_position.z)




func _rebuild() -> void :
	_dirty = false
	_labels.clear()
	if ground == null or ground.player == null:
		return
	var me: = _player_spot()
	var groups: = {}
	for gid in ground.items:
		var it: Dictionary = ground.items[gid]
		var d: = Vector2(float(it["x"]), float(it["y"])).distance_to(me)
		if d > MAX_DISTANCE or not _owned_ok(int(it.get("own", 0))):
			continue
		var key: String = ("d%d" % gid) if it["deck"] else "%d,%d,%d" % [floori(it["x"]), floori(it["y"]), int(it["item"])]
		if not groups.has(key):
			groups[key] = {"item": int(it["item"]), "qty": 0, "ge": 0, "ha": 0, "untr": bool(it["untr"]), "gids": [], "d": d, 
				"tile": ("d%d" % gid) if it["deck"] else "%d,%d" % [floori(it["x"]), floori(it["y"])], "until": int(it.get("until", 0)), 
				"span": int(it.get("span", 0)), "pub": int(it.get("pub_at", 0))}
		var g: Dictionary = groups[key]
		g["qty"] += int(it["count"])
		g["ge"] += int(it["value"])
		g["ha"] += _ha(it)
		g["gids"].append(gid)
		if int(it.get("until", 0)) > 0 and (int(g["until"]) <= 0 or int(it["until"]) < int(g["until"])):
			g["until"] = it["until"]
			g["span"] = it["span"]
			g["pub"] = it.get("pub_at", 0)
	var list: = groups.values()
	list.sort_custom( func(a, b): return float(a["d"]) < float(b["d"]))
	for g in list:
		var c: = classify(int(g["item"]), int(g["qty"]), int(g["ge"]), int(g["ha"]), not bool(g["untr"]))
		g["hl"] = bool(c[1])
		g["hidden"] = bool(c[2])
		g["col"] = c[3]
		g["name"] = ground.items_ui.item_name(int(g["item"])) if ground.items_ui != null else ""
		g["text"] = label_text(int(g["item"]), int(g["qty"]), int(g["ge"]), int(g["ha"]))
		_labels.append(g)
		if _labels.size() >= CAP * 3:
			break
	queue_redraw()


func _process(delta: float) -> void :
	if ground == null:
		return
	var s: = _side()
	if not _connected and s != null:
		_connected = true
		if s.has_signal("setting_changed"):
			s.setting_changed.connect(_on_setting)
		_reset()
	if not on():
		if not _labels.is_empty() or _hot:
			_labels.clear()
			_hot = false
			queue_redraw()
		_dirty = true
		return
	if _hot and not hold and not Binds.down(BIND):
		_release()
	_since += delta
	var p: Node3D = ground.player
	if p != null:
		var t: = Vector2i(floori(p.global_position.x), floori(p.global_position.z))
		if t != _tile:
			_tile = t
			_dirty = true
	if _dirty and _since >= REBUILD_S:
		_since = 0.0
		_rebuild()
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var vp: = get_viewport_rect().size
	_tick += delta
	var timers: = int(_cfg("gi_timers")) != 0 or _hot
	if cam.global_transform != _cam_xf or vp != _vp or (timers and _tick >= 0.1):
		_cam_xf = cam.global_transform
		_vp = vp
		_tick = 0.0
		queue_redraw()


func _draw() -> void :
	_boxes.clear()
	if ground == null or _labels.is_empty() or not on():
		return
	var mode: = int(_cfg("gi_hl_mode"))
	if (mode == 0 or mode == 2 or _hide_all) and not _hot:
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var k: = US.overlay()
	var font: = UiFont.get_font(FONT)
	var outline: = bool(_cfg("gi_outline"))
	var timers: = int(_cfg("gi_timers"))
	var hl_only: = bool(_cfg("gi_hl_only"))
	var now: = Time.get_ticks_msec()
	var offsets: = {}
	var shown: = 0
	var pointer: = _pointer()
	for g in _labels:
		if shown >= CAP:
			break
		if not g["hl"] and not _hot and (g["hidden"] or hl_only):
			continue
		var node: = _node_of(g)
		if node == null:
			continue
		var at: = node.global_position + Vector3(0, LIFT, 0)
		if cam.is_position_behind(at):
			continue
		var sp: = cam.unproject_position(at)
		if sp.x < -200.0 or sp.y < -50.0 or sp.x > _vp.x + 200.0 or sp.y > _vp.y + 50.0:
			continue
		shown += 1
		var off: = int(offsets.get(g["tile"], 0))
		offsets[g["tile"]] = off + 1
		var text: String = g["text"]
		var w: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
		var origin: = (sp + Vector2(0, - STRING_GAP * off * k)).round()
		draw_set_transform(origin, 0.0, Vector2(k, k))
		var x: = - roundf(w * 0.5)
		var col: Color = g["col"]
		if _hot:
			var h: = float(PX)
			var item_box: = Rect2(x - 2, - h - 2 + 4, w + 4, h + 4)
			var hide_box: = Rect2(item_box.end.x + 2, - (RECTANGLE_SIZE + h) / 2.0 + 4, RECTANGLE_SIZE, RECTANGLE_SIZE)
			var hl_box: = Rect2(hide_box.end.x + 2, hide_box.position.y, RECTANGLE_SIZE, RECTANGLE_SIZE)
			var rects: = [item_box, hide_box, hl_box]
			var over: = -1
			for i in 3:
				var r: Rect2 = rects[i]
				var sr: = Rect2(origin + r.position * k, r.size * k)
				_boxes.append([sr, g, i])
				if sr.has_point(pointer):
					over = i
			if over >= 0:
				draw_rect(item_box, Color(0.27, 0.24, 0.2, 0.7))
			_box(hide_box, Color(1, 0, 0) if over == 1 else col, g["hidden"], true)
			_box(hl_box, Color(0, 1, 0) if over == 2 else col, g["hl"], false)
		if timers == 1 or _hot:
			_pie(g, Vector2(x - TIMER_D, - TIMER_D / 2.0 - 2), now)
		elif timers >= 2:
			var tc = _timer_colour(g, now)
			if tc != null:
				var left: = int(g["until"]) - now
				var t: = (" - %.1f" % (left / 1000.0)) if timers == 3 else (" - %d" % (left / 600))
				_text(font, Vector2(x + w, 0), t, tc, outline)
		_text(font, Vector2(x, 0), text, col, outline)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _node_of(g: Dictionary) -> Node3D:
	for gid in g["gids"]:
		var it = ground.items.get(gid)
		if it != null:
			return it["node"]
	return null



func _text(font: Font, at: Vector2, s: String, col: Color, outline: bool) -> void :
	if outline:
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_string(font, at + o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, PX, Color(0, 0, 0, col.a))
	else:
		draw_string(font, at + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, PX, Color(0, 0, 0, col.a))
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, PX, col)



func _box(r: Rect2, col: Color, in_list: bool, minus_only: bool) -> void :
	draw_rect(Rect2(r.position + Vector2(1, 1), r.size), Color.BLACK, false, 1.0)

	draw_rect(r, col, in_list, -1.0 if in_list and OS.has_feature("web") else 1.0)
	var mid: = r.position + r.size * 0.5
	draw_line(Vector2(r.position.x + 2, mid.y), Vector2(r.end.x - 2, mid.y), Color.WHITE, 1.0)
	if not minus_only:
		draw_line(Vector2(mid.x, r.position.y + 2), Vector2(mid.x, r.end.y - 2), Color.WHITE, 1.0)



func _timer_colour(g: Dictionary, now: int):
	var until: = int(g["until"])
	if until <= 0 or until <= now:
		return null
	var pub: = int(g["pub"])
	if pub < 0 or pub > now:
		return PRIVATE_TIMER
	return PUBLIC_TIMER



func _pie(g: Dictionary, at: Vector2, now: int) -> void :
	var tc = _timer_colour(g, now)
	var span: = int(g["span"])
	if tc == null or span <= 0:
		return
	var left: = clampf(float(int(g["until"]) - now) / span, 0.0, 1.0)
	var c: = at + Vector2(TIMER_D, TIMER_D) * 0.5
	var r: = TIMER_D * 0.5
	var pts: = PackedVector2Array([c])
	var steps: = 16
	for i in steps + 1:
		var a: = - PI / 2.0 + TAU * left * i / steps
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	if left > 0.0:
		draw_colored_polygon(pts, tc)
	draw_arc(c, r, 0.0, TAU, 20, tc, 1.0)


func _pointer() -> Vector2:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return get_viewport_rect().size * 0.5
	return get_viewport().get_mouse_position()




func _input(event: InputEvent) -> void :
	if ground == null or not on():
		return
	if event is InputEventKey and Binds.is_event(event, BIND):
		if event.pressed and not event.echo:
			_press()
		elif not event.pressed:
			_release()
		return
	if _hot and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var at: = _pointer()
		for i in range(_boxes.size() - 1, -1, -1):
			var b: Array = _boxes[i]
			if not (b[0] as Rect2).has_point(at):
				continue
			var nm: String = b[1]["name"]
			match int(b[2]):
				0: update_list(nm, event.button_index == MOUSE_BUTTON_RIGHT)
				1: if event.button_index == MOUSE_BUTTON_LEFT: update_list(nm, true)
				2: if event.button_index == MOUSE_BUTTON_LEFT: update_list(nm, false)
			get_viewport().set_input_as_handled()
			return
	elif _hot and event is InputEventMouseMotion:
		queue_redraw()


func _press() -> void :
	var now: = Time.get_ticks_msec()
	var delay: = int(_cfg("gi_double_tap"))
	if _hide_all:
		_hide_all = false
		_hot = true
		_last_press = -1
	elif _last_press >= 0 and not _hot and delay > 0 and now - _last_press < delay:
		_hide_all = true
		_last_press = -1
	else:
		_hot = true
		_last_press = now
	queue_redraw()


func _release() -> void :
	_hot = false
	_boxes.clear()
	queue_redraw()



func update_list(item: String, hidden_list: bool) -> void :
	var hidden: = _csv(str(_cfg("gi_hidden")))
	var hl: = _csv(str(_cfg("gi_highlighted")))
	var other: = hl if hidden_list else hidden
	var mine: = hidden if hidden_list else hl
	_erase_ci(other, item)
	if not _erase_ci(mine, item):
		mine.append(item)
	_put("gi_hidden", ", ".join(hidden))
	_put("gi_highlighted", ", ".join(hl))


static func _csv(s: String) -> Array:
	var out: Array = []
	for p in s.split(","):
		var t: = p.strip_edges()
		if t != "":
			out.append(t)
	return out


static func _erase_ci(list: Array, item: String) -> bool:
	var found: = false
	for i in range(list.size() - 1, -1, -1):
		if String(list[i]).to_lower() == item.to_lower():
			list.remove_at(i)
			found = true
	return found



func _put(key: String, value: Variant) -> void :
	var s: = _side()
	if s == null:
		return
	s.settings[key] = value
	if s.has_method("_save_settings"):
		s._refresh(key)
		s._save_settings()
		s.setting_changed.emit(key, value)
	else:
		_reset()

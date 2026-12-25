extends Control















const US: = preload("res://ui_scale.gd")
const Binds: = preload("res://binds.gd")
const Classic: = preload("res://osrs_window.gd")
const Items: = preload("res://items_ui.gd")
const GroundItems: = preload("res://ground_items.gd")
const WallReach: = preload("res://wall_reach.gd")
const Interact: = preload("res://interact.gd")
const Trade: = preload("res://trade_ui.gd")
const UiFont: = preload("res://ui_font.gd")
const Layout: = preload("res://ui_layout.gd")
const Tabs: = preload("res://tabs.gd")
const Fit: = preload("res://window_fit.gd")
const Choice: = preload("res://lair_mode_ui.gd")

const BIND: = "loot_window"
const OPEN_MS: = 20000
const SPOT: = "win_loot"
const ROWS: = 6
const WIDTH: = 260.0
const CHROME: = 118.0
const SOON_MS: = 15000
const MINE: = Color(0, 1, 0)
const PUBLIC: = Color(1, 1, 0)
const ROW: = 36.0
const REACH: = 2.2
const CLEARED_MS: = 3000
const TAKE_MS: = 500
const LOOK_MS: = 100
const POPUP_REFRESH_MS: = 100
const HURT_MS: = 5000
const DROP_MS: = 3000
const GIVE_UP_MS: = 2000
const PING_IDS: = 2000000
const PING_EVERY_MS: = 1000
const PING_LOST_MS: = 10000
const CLICK_MS: = 200
const PICKUP_SOUND: = 2582
const FLY_S: = 0.4
const BAR: = Color(1.0, 0.56, 0.25, 0.35)
const HELD: = Color(1.0, 0.56, 0.25, 0.1)
const BAGS: = [11941, 22586]
const BUSY: = "Close the bank, shop or trade first."
const COINS: = 995
const BLOCKED: = "You can't use the Loot window in this raid."

var main: Node3D
var root: Control
var key_down: Callable = func() -> bool: return Binds.down(BIND)
var _mouse: = false
var _seen: = {}
var _look_at: = 0
var _refresh_at: = 0
var _pointer_on: = true
var _hurt_until: = 0
var _dropped: = {}
var _rows: = 0
var _max_rows: = ROWS
var _scale: = 1.0
var _moving: = false
var _move_from: = Vector2.ZERO
var _move_mouse: = Vector2.ZERO
var _tick: = 0
var _ask: Control
var _ask_hl: = false
var _ask_name: = ""
var _ping_ms: = 0
var _ping_id: = PING_IDS
var _ping_at: = 0
var _ping_due: = 0
var _until: = 0
var _clock: Label
var _total: Label
var _flash: = {}
var _bar: = {}
var _pace_from: = 0
var _scroll: ScrollContainer
var _list: Control
var _empty: Label
var _take_all: Button
var _bag: Button
var _bag_text: Label
var _free: Label
var _click_at: = 0
var _order: Array = []
var _here: = {}
var _asked: = {}
var _wanted: = {}
var _shown: = ""
var _blocked: = false
var _captured: = false
var _press: = ""
var _hover: = ""
var _press_at: = Vector2.ZERO
var _drag: TextureRect
var _jobs: Array = []
var _sent: = {}
var _next_ms: = 0


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build(1)


func _build(rows: int) -> void :
	if root != null:
		root.hide()
		root.queue_free()
	_rows = rows
	_pointer_on = true
	_shown = "?"
	_flash.clear()
	_bar.clear()
	var size_now: = _size(rows)
	var list: = Rect2(9, 38, 242, rows * ROW)
	root = Control.new()
	root.size = size_now
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	if _ask != null:
		move_child(_ask, -1)
	root.set_meta("window_drag", func(_base: Vector2): pass)
	root.gui_input.connect(_on_title)
	_moving = false
	Classic.frame(root, size_now, "Loot", close, size_now.y - 48)
	_clock = Classic.label("", Rect2(10, 8, 40, 20), Color(1, 1, 1), "p12")
	root.add_child(_clock)
	_scroll = ScrollContainer.new()
	_scroll.position = list.position
	_scroll.size = list.size
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://groups_ui.gd").style_scroll(_scroll)
	root.add_child(_scroll)
	_list = Control.new()
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_list)
	_empty = Classic.label("Nothing to loot here.", list, Color(1, 1, 1), "p12")
	root.add_child(_empty)
	_take_all = _stone("Take All", list.end.y + 3, take_all)
	_bag = _stone("Open bag", list.end.y + 3, _toggle_bag)
	_bag_text = _bag.get_child(0)
	_free = Classic.label("", Rect2(176, size_now.y - 41, 70, 16), Color(1, 1, 1), "p12")
	_free.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_free)
	_total = Classic.label("", Rect2(8, size_now.y - 41, 244, 16), Color(1, 1, 0), "p12")
	root.add_child(_total)
	root.add_child(Classic.label("Click: take.  Drag: to inventory.", Rect2(8, size_now.y - 24, 244, 16), Color(1, 1, 1), "p11"))



func _stone(caption: String, y: float, on_press: Callable) -> Button:
	var b: = Button.new()
	b.position = Vector2(70, y)
	b.size = Vector2(120, 26)
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, Classic.button_style("red" if state == "pressed" else "grey"))
	b.add_child(Classic.label(caption, Rect2(0, 0, 120, 26), Classic.ORANGE, "b12"))
	b.pressed.connect( func():
		if _settled():
			on_press.call())
	root.add_child(b)
	return b


func _settled() -> bool:
	return Time.get_ticks_msec() >= _click_at



func _busy() -> bool:
	var ui = main.items_ui
	var box = main.get("deposit_ui")
	return ui.bank_open or ui.shop_open or ui.trade_open or ui.ge_open or (box != null and box.is_open())



func is_open() -> bool:
	return visible and _mouse


func _size(rows: int) -> Vector2:
	return Vector2(WIDTH, CHROME + rows * ROW)



func _resize() -> void :
	var rows: = clampi(_order.size(), 1, _max_rows)
	if rows == _rows or (_has_pointer() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		return
	_build(rows)
	_place()


func _view() -> Vector2:
	return Tabs.game_view(get_viewport_rect().size)


func _rows_for(vp: Vector2) -> int:
	return clampi(int((vp.y / US.s - CHROME - 16.0) / ROW), 1, ROWS)



func home(vp: Vector2) -> Vector2:
	var fit: Dictionary = Fit.fit(_size(_rows_for(vp)), vp)
	return Vector2(maxf(8.0, vp.x * 0.5 - (WIDTH + 150.0) * float(fit["scale"])), (fit["pos"] as Vector2).y).round()



func box_size(vp: Vector2) -> Vector2:
	var size_max: = _size(_rows_for(vp))
	return size_max * float(Fit.fit(size_max, vp)["scale"])



func spot(vp: Vector2) -> Vector2:
	return Layout.pos(SPOT, home(vp), _now_size(vp), vp).round()



func _now_size(vp: Vector2) -> Vector2:
	return _size(clampi(_rows, 1, _rows_for(vp))) * float(Fit.fit(_size(_rows_for(vp)), vp)["scale"])


func _place() -> void :
	var vp: = _view()
	_max_rows = _rows_for(vp)
	_scale = float(Fit.fit(_size(_max_rows), vp)["scale"])
	root.scale = Vector2(_scale, _scale)
	root.position = spot(vp)



func _on_title(ev: InputEvent) -> void :
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed and ev.position.y < Classic.TITLE_STRIP:
			_moving = true
			_move_from = root.position
			_move_mouse = ev.global_position
			root.accept_event()
		elif not ev.pressed and _moving:
			_moving = false
			Layout.set_attach(SPOT, null, null)
			Layout.set_off(SPOT, (root.position - home(_view())) / US.s)
			Layout.save()
	elif ev is InputEventMouseMotion and _moving:
		var vp: = _view()
		root.position = (_move_from + ev.global_position - _move_mouse).clamp(Vector2.ZERO, (vp - _now_size(vp)).max(Vector2.ZERO))


func _opt(key: String) -> int:
	var side = main.get("side")
	return int(side.settings.get(key, 0)) if side != null else 0



func toggle() -> void :
	if visible and _mouse:
		close()
		return
	if not visible:
		if main == null or not main.online or main.ground == null or main.player.dead:
			return
		if _blocked:
			main.chat.add_message(BLOCKED)
			return
		if _busy():
			main.chat.add_message(BUSY)
			return
		_open()
	_mouse = true
	_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	main.keys.set_mouse_free(true)
	main.player.hold_mouse_free = true
	_restart_clock()



func _open() -> void :
	visible = true
	_mouse = false
	_place()
	_restart_clock()
	_ping_at = 0
	_ping_due = 0
	_ping(_tick)
	_order.clear()
	_here.clear()
	_hover = ""
	_shown = "?"
	_scroll.scroll_vertical = 0
	_refresh()


func _restart_clock() -> void :
	_tick = Time.get_ticks_msec()
	_until = _tick + OPEN_MS
	_click_at = _tick + CLICK_MS
	_clock.text = "%ds" % (OPEN_MS / 1000)


func close() -> void :
	if not visible:
		return
	visible = false
	for key in _here:
		for gid in _here[key]["gids"]:
			_seen[gid] = true
	_jobs.clear()
	_sent = {}
	_moving = false
	_close_ask()
	_end_drag()
	if main.ground != null:
		main.ground.mark([])
	if _mouse or _hover != "":
		main.items_ui.close_menu()
	if _mouse:
		_mouse = false
		main.player.hold_mouse_free = false
		if _captured and not _busy():
			main.keys.restore_camera()



func _has_pointer() -> bool:
	return _mouse or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED



func on_use_item(slot: int, op: int) -> void :
	if op == 6 and slot >= 0 and slot < main.items_ui.inv_items.size():
		_dropped[int(main.items_ui.inv_items[slot][0])] = Time.get_ticks_msec()



func _look(now: int) -> void :
	if now < _look_at or _opt("loot_popup") == 0:
		return
	_look_at = now + LOOK_MS
	if main == null or not main.online or main.ground == null or main.player.dead or _blocked or _busy():
		return
	var near: = {}
	var fresh: = false
	var labels = main.ground.labels
	for gid in main.ground.items:
		var it: Dictionary = main.ground.items[gid]
		if not _in_reach(it):
			continue
		near[gid] = true
		if _seen.has(gid):
			continue
		if now - int(_dropped.get(int(it["item"]), - DROP_MS)) < DROP_MS:
			_seen[gid] = true
			continue
		var c: Array = labels.item_class(it) if labels != null else []
		fresh = fresh or c.is_empty() or not bool(c[2]) or bool(c[1])
	for gid in _seen.keys():
		if not near.has(gid):
			_seen.erase(gid)
	if fresh and now >= _hurt_until and not Engine.get_meta("ui_unlocked", false) and not main.keys.window_open():
		_open()



func on_world(msg: Dictionary) -> void :
	_blocked = int(msg.get("noloot", 0)) == 1
	if _blocked and visible:
		close()
		main.chat.add_message(BLOCKED)
	var me: Array = msg.get("me", [])
	if visible and me.size() > 5 and (int(me[3]) <= 0 or int(me[5]) == 5):
		close()



func on_me_hit(dmg: int) -> void :
	if dmg > 0:
		_hurt_until = Time.get_ticks_msec() + HURT_MS
		close()




func _in_reach(it: Dictionary) -> bool:
	var pos: Vector2 = main.player.pos
	if Vector2(it["x"], - it["y"]).distance_to(pos) > REACH:
		return false

	if not main.ground.within_height(it, REACH):
		return false
	return Interact.aboard or WallReach.clear(main.player, pos, floori(it["x"]), floori(it["y"]))


func _worth(it: Dictionary) -> int:
	if int(it["item"]) == COINS:
		return int(it["count"])
	var ge: = int(it["value"])
	return ge if ge > 0 else int(it.get("ha", 0))


func _stackable(item: int) -> bool:
	return int(main.items_ui.meta.get(item, {}).get("s", 0)) == 1



func _reach_rows() -> Dictionary:
	var out: = {}
	var gids: Array = main.ground.items.keys()
	gids.sort()
	for gid in gids:
		var it: Dictionary = main.ground.items[gid]
		if not _in_reach(it):
			continue
		var item: = int(it["item"])
		var stack: = _stackable(item)
		var key: = "g%d" % gid if stack else "i%d" % item
		if not out.has(key):
			out[key] = {"gids": [], "item": item, "count": 0, "worth": _worth(it) if stack else _worth(it) / maxi(1, int(it["count"]))}
		out[key]["gids"].append(gid)
		out[key]["count"] += int(it["count"])
	return out



func _class(key: String) -> Array:
	var labels = main.ground.labels
	var it: Dictionary = main.ground.items.get(_here.get(key, {}).get("gids", [-1])[0], {})
	return labels.item_class(it) if labels != null and not it.is_empty() else []



func _hidden(key: String) -> bool:
	var c: = _class(key)
	return not c.is_empty() and bool(c[2]) and not bool(c[1]) and (main.ground.labels.on() or int(c[0]) == GroundItems.HIDDEN)



func _pinned(key: String) -> bool:
	var c: = _class(key)
	return not c.is_empty() and int(c[0]) == GroundItems.HIGHLIGHTED




func _refresh() -> void :
	var before: = _here
	_here = _reach_rows()
	if _here.is_empty() and ( not _mouse or (_opt("loot_hold") == 0 and _took_all_of(before))):
		close()
		return
	var hid: = {}
	var pin: = {}
	for key in _here:
		var c: = _class(key)
		pin[key] = not c.is_empty() and int(c[0]) == GroundItems.HIGHLIGHTED
		hid[key] = not c.is_empty() and bool(c[2]) and not bool(c[1]) and (main.ground.labels.on() or int(c[0]) == GroundItems.HIDDEN)
	var steady: = not _order.is_empty() and (_press != "" or (_has_pointer() and _scroll.get_global_rect().has_point(get_viewport().get_mouse_position())))
	if steady:
		for key in _here:
			if not _order.has(key):
				_order.append(key)
	else:
		_order = _here.keys()
		_order.sort_custom( func(a, b):
			if pin[a] != pin[b]:
				return pin[a]
			if hid[a] != hid[b]:
				return hid[b]
			var va: int = _here[a]["worth"]
			var vb: int = _here[b]["worth"]
			return va > vb if va != vb else int(_here[a]["gids"][0]) < int(_here[b]["gids"][0]))
	_resize()
	var total: = 0
	for key in _here:
		total += int(_here[key]["worth"]) * (1 if _stackable(_here[key]["item"]) else int(_here[key]["count"]))
	_total.text = "Total: %s gp" % GroundItems.stack_size(total)
	var sig: = ""
	for key in _order:
		sig += str(_public(_here[key]["gids"])) + str(_room(_here[key]["item"])) + str(hid[key]) + str(pin[key]) + str(_waiting(key) > 0) if _here.has(key) else ""
		sig += "%s:%d:%d:%d:%s;" % [key, _here[key]["gids"][0], _here[key]["count"], _here[key]["worth"], main.ground.beam_colour(_here[key]["gids"][0])] if _here.has(key) else "-;"
	var wild: bool = int(main.player.wild_level) > 0
	_take_all.visible = not wild
	_take_all.disabled = _here.keys().all( func(key): return hid[key])
	if wild:
		_jobs = _jobs.filter( func(job): return not job["all"])
	_lay_buttons()
	_free.text = "%d free" % _free_slots()
	_empty.visible = _here.is_empty()
	if sig == _shown:
		return
	_shown = sig
	for c in _list.get_children():
		c.queue_free()
	_flash.clear()
	_bar.clear()
	var width: = _scroll.size.x - (_scroll.get_v_scroll_bar().get_combined_minimum_size().x if _order.size() * ROW > _scroll.size.y else 0.0)
	_list.custom_minimum_size = Vector2(width, _order.size() * ROW)
	for n in _order.size():
		if _here.has(_order[n]):
			_add_row(n, _order[n], width)



func _lay_buttons() -> void :
	var slot: = _bag_slot()
	_bag.visible = slot >= 0
	if slot >= 0:
		_bag_text.text = "Close bag" if int(main.items_ui.inv_items[slot][0]) == BAGS[1] else "Open bag"
	var both: = _bag.visible and _take_all.visible
	for b in [_take_all, _bag]:
		b.size.x = 104.0 if both else 120.0
		(b.get_child(0) as Control).size.x = b.size.x
	_take_all.position.x = 22.0 if both else 70.0
	_bag.position.x = 134.0 if both else 70.0



func _bag_slot() -> int:
	for i in main.items_ui.inv_items.size():
		if int(main.items_ui.inv_items[i][0]) in BAGS:
			return i
	return -1



func _toggle_bag() -> void :
	var slot: = _bag_slot()
	if slot < 0:
		return
	var id: = int(main.items_ui.inv_items[slot][0])
	var op: int = (main.items_ui.meta.get(id, {}).get("i", []) as Array).find("Close" if id == BAGS[1] else "Open") + 1
	if op > 0:
		main.items_ui.use_item.emit(slot, op)




func _room(item: int) -> bool:
	if _free_slots() > 0:
		return true
	var stack: = _stackable(item)
	var wild: bool = int(main.player.wild_level) > 0
	for e in main.items_ui.inv_items:
		if (stack and int(e[0]) == item) or (wild and int(e[0]) == BAGS[1]):
			return true
	return false



func _took_all_of(rows: Dictionary) -> bool:
	var now: = Time.get_ticks_msec()
	for key in rows:
		for gid in rows[key]["gids"]:
			if main.ground.items.has(gid) or now - int(_asked.get(gid, - CLEARED_MS)) >= CLEARED_MS:
				return false
	return not rows.is_empty()



func _row_under() -> String:
	if not _has_pointer() or not _scroll.get_global_rect().has_point(get_viewport().get_mouse_position()):
		return ""
	var n: = floori(_list.get_local_mouse_position().y / ROW)
	return _order[n] if n >= 0 and n < _order.size() else ""



func _light() -> void :
	if not main.items_ui.menu.visible:
		_hover = _row_under()
	var key: = _press if _press != "" else _hover
	var gids: Array = _here[key]["gids"] if _here.has(key) else []
	main.ground.mark(gids)


func _name_of(item: int) -> String:
	var meta: Dictionary = main.items_ui.meta.get(item, {})
	return main.items_ui.item_name(item) + (" (noted)" if meta.has("c") else "")


func _add_row(n: int, key: String, width: float) -> void :
	var data: Dictionary = _here[key]
	var item: int = data["item"]
	var count: int = data["count"]
	var gid: int = data["gids"][0]
	var stack: = _stackable(item)
	var row: = Panel.new()
	row.position = Vector2(0, n * ROW)
	row.size = Vector2(width, ROW - 2)
	var plain: = _box(Color8(62, 53, 41))
	var lit: = _box(Color8(94, 84, 69))
	row.add_theme_stylebox_override("panel", plain)
	row.mouse_entered.connect( func(): row.add_theme_stylebox_override("panel", lit))
	row.mouse_exited.connect( func(): row.add_theme_stylebox_override("panel", plain))
	var public: = _public(data["gids"])
	row.tooltip_text = "%s\n%s" % [_name_of(item), "Anyone can take it" if public else "Only you see it yet"]
	if not _room(item):
		row.modulate = Color(0.5, 0.5, 0.5)
		row.tooltip_text += "\nNo room"
	row.gui_input.connect(_on_row.bind(key))
	var wash: = ColorRect.new()
	wash.color = Color(0.55, 0.0, 0.0, 0.15)
	wash.size = row.size
	wash.visible = false
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(wash)
	_flash[key] = wash
	var waiting: = _waiting(key) > 0
	if waiting:
		var fill: = ColorRect.new()
		fill.size = Vector2(0, row.size.y)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(fill)
		_bar[key] = fill
	var dot: = Panel.new()
	var disc: = _box(PUBLIC if public else MINE)
	disc.set_corner_radius_all(4)
	disc.border_color = Color(0, 0, 0)
	dot.add_theme_stylebox_override("panel", disc)
	dot.position = Vector2(width - 12, 4)
	dot.size = Vector2(8, 8)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = not waiting
	row.add_child(dot)
	var icon: = TextureRect.new()
	icon.texture = main.items_ui.icon_for(item, count if stack else 1)
	icon.position = Vector2(3, 1)
	icon.size = Vector2(36, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	if stack and count > 1:
		var shown: Array = Items.format_count(count)
		row.add_child(_text(str(shown[0]), Rect2(3, -2, 44, 14), shown[1], "p11"))
	var beam = main.ground.beam_colour(gid)
	var colour: Color = beam if beam != null else Color(1, 1, 1)
	if _pinned(key):
		colour = _class(key)[3]
		row.tooltip_text += "\nHighlighted: listed first"
	if _hidden(key):
		colour = _class(key)[3]
		row.tooltip_text += "\nHidden: Take All leaves it"

	var left: = "[%d - Left]" % count if not stack and count > 1 else ""
	var font: = UiFont.get_font("p12")
	var left_w: = UiFont.get_font("p11").get_string_size(left, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 6.0 if left != "" else 0.0
	var name_w: = minf(font.get_string_size(_name_of(item), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 2.0, width - 62 - left_w - (20.0 if waiting else 0.0))
	row.add_child(_text(_name_of(item), Rect2(46, 1, name_w, 17), colour, "p12"))
	if left != "":
		row.add_child(_text(left, Rect2(46 + name_w + 5, 2, left_w, 16), Color(1, 1, 0), "p11"))
	var worth: int = data["worth"]
	if worth > 0:
		var each: = " each" if left != "" else ""
		row.add_child(_text("%s gp%s" % [GroundItems.stack_size(worth), each], Rect2(46, 17, width - (80 if waiting else 50), 15), beam if beam != null else Color8(190, 180, 160), "p11"))
	if waiting:
		var x: = TextureButton.new()
		x.texture_normal = Classic.sprite("close_buttons_0")
		x.texture_hover = Classic.sprite("close_buttons_1")
		x.position = Vector2(width - 30, 6)
		x.focus_mode = Control.FOCUS_NONE
		x.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		x.tooltip_text = "Cancel"
		x.pressed.connect( func():
			if _settled():
				cancel(key))
		row.add_child(x)
	_list.add_child(row)


static func _box(colour: Color) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = colour
	sb.set_border_width_all(1)
	sb.border_color = Color8(38, 32, 24)
	return sb



static func _text(text: String, rect: Rect2, colour: Color, font: String) -> Label:
	var l: = Classic.label(text, rect, colour, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size = rect.size
	return l





func take(key: String, amount: = 1, slot: = -1) -> void :
	if not visible or not _here.has(key):
		return
	var queued: = 0
	for job in _jobs:
		if job["key"] == key:
			queued += int(job["left"])
	var n: = mini(amount, int(_here[key]["count"]) - queued)
	if n <= 0:
		return
	_jobs.append({"key": key, "left": n, "slot": slot, "all": false})
	_pump()



func _waiting(key: String) -> int:
	var n: = 0
	for job in _jobs:
		if job["key"] == key:
			n += int(job["left"]) - (int(_sent["n"]) if not _sent.is_empty() and is_same(_sent["job"], job) else 0)
	return maxi(n, 0)



func cancel(key: String) -> void :
	for job in _jobs:
		if job["key"] == key:
			job["off"] = true
	_jobs = _jobs.filter( func(job): return not job.has("off"))



func _bars() -> void :
	var now: = Time.get_ticks_msec()
	var next: = ""
	for job in _jobs:
		if _waiting(job["key"]) > 0:
			next = job["key"]
			break
	for key in _bar:
		var fill: ColorRect = _bar[key]
		var done: = clampf(float(now - _pace_from) / maxf(1.0, _next_ms - _pace_from), 0.0, 1.0) if key == next else 1.0
		fill.color = BAR if key == next else HELD
		fill.size.x = (fill.get_parent() as Control).size.x * done



func _to_slot(item: int, slot: int) -> int:
	if slot >= 0:
		return slot
	var inv: Array = main.items_ui.inv_items
	if _stackable(item):
		for i in inv.size():
			if int(inv[i][0]) == item:
				return i
	for i in inv.size():
		if int(inv[i][0]) <= 0:
			return i
	return -1



func _row_point(key: String) -> Vector2:
	var box: = _scroll.get_global_rect()
	var at: Vector2 = _list.get_global_transform() * Vector2(21, maxi(_order.find(key), 0) * ROW + 17)
	at.y = clampf(at.y, box.position.y, box.end.y)
	return at



func on_took(msg: Dictionary) -> void :
	var gid: = int(msg.get("id", -1))
	var want: Dictionary = _wanted.get(gid, {})
	_wanted.erase(gid)
	if not want.is_empty() and Time.get_ticks_msec() - int(want["at"]) < PING_LOST_MS:
		_fly(want)



func _fly(want: Dictionary) -> void :
	var tex: Texture2D = main.items_ui.icon_for(want["item"], 1)
	var sfx = main.get("sfx")
	if sfx != null:
		sfx.play_ui(PICKUP_SOUND)
	if tex == null:
		return
	var from: Vector2 = want["from"]
	var to: Vector2 = main.items_ui.pack_slot_point(want["to"])
	var pic: = TextureRect.new()
	pic.texture = tex
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.scale = root.scale
	pic.z_index = 90
	pic.set_meta("loot_fly", true)
	get_parent().add_child(pic)
	var half: = tex.get_size() * 0.5 * pic.scale
	var lift: = 40.0 * US.s
	var move: = func(t: float): pic.global_position = from.lerp(to, t) - half + Vector2(0, - sin(t * PI) * lift)
	move.call(0.0)
	var tween: = pic.create_tween()
	tween.tween_method(move, 0.0, 1.0, FLY_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(pic.queue_free)


func take_all() -> void :
	if int(main.player.wild_level) > 0:
		return
	_jobs = []
	for key in _order:
		if _here.has(key) and not _hidden(key):
			_jobs.append({"key": key, "left": int(_here[key]["count"]), "slot": -1, "all": true})
	_pump()


func _free_slots() -> int:
	var free: = 0
	for e in main.items_ui.inv_items:
		if int(e[0]) <= 0:
			free += 1
	return free



func _public(gids: Array) -> bool:
	var now: = Time.get_ticks_msec()
	for gid in gids:
		var it: Dictionary = main.ground.items.get(gid, {})
		var at: = int(it.get("pub_at", 0))
		if not it.is_empty() and at >= 0 and at <= now:
			return true
	return false



func _blink() -> void :
	var now: = Time.get_ticks_msec()
	for key in _flash:
		var soon: = false
		for gid in _here.get(key, {}).get("gids", []):
			var until: = int(main.ground.items.get(gid, {}).get("until", 0))
			soon = soon or (until > 0 and until - now <= SOON_MS)
		_flash[key].visible = soon and (now / 400) % 2 == 0



func _pile_for(key: String) -> int:
	for gid in _here.get(key, {}).get("gids", []):
		if main.ground.items.has(gid) and _in_reach(main.ground.items[gid]):
			return gid
	return -1



func _ping(now: int) -> void :
	if now < _ping_due or (_ping_at > 0 and now - _ping_at < PING_LOST_MS):
		return
	_ping_id += 1
	_ping_at = now
	_ping_due = now + PING_EVERY_MS
	main.net.send_line("ping %d" % _ping_id)


func on_pong(m: Dictionary) -> void :
	if _ping_at > 0 and int(m.get("id", 0)) == _ping_id:
		_ping_ms = Time.get_ticks_msec() - _ping_at
		_ping_at = 0



func _wait_ms(now: int) -> int:
	return GIVE_UP_MS + maxi(_ping_ms, now - _ping_at if _ping_at > 0 else 0)



func _pump() -> void :
	var now: = Time.get_ticks_msec()
	if not _sent.is_empty():
		var lying: Dictionary = main.ground.items.get(_sent["gid"], {})
		var took: int = int(_sent["count"]) - (0 if lying.is_empty() else int(lying["count"]))
		if took > 0:
			_sent["job"]["left"] -= took
		elif now - int(_sent["at"]) < _wait_ms(now):
			return
		elif not _sent.has("again") and not _sent["job"].has("off") and _free_slots() > 0 and not lying.is_empty() and _in_reach(lying):


			_sent["again"] = true
			_sent["at"] = now
			_until = now + OPEN_MS
			_asked[_sent["gid"]] = now
			if _wanted.has(_sent["gid"]):
				_wanted[_sent["gid"]]["at"] = now
			if int(_sent["n"]) >= int(_sent["count"]):
				main.net.send_line(_sent["line"])
			return
		else:
			_jobs.erase(_sent["job"])
			if _free_slots() == 0:
				_jobs = _jobs.filter( func(job): return not job["all"])
		_sent = {}
	while not _jobs.is_empty():
		var job: Dictionary = _jobs[0]
		var gid: = _pile_for(job["key"])
		if int(job["left"]) <= 0 or gid < 0 or (job["all"] and _hidden(job["key"])):
			_jobs.pop_front()
			continue
		if now < _next_ms:
			return
		var it: Dictionary = main.ground.items[gid]
		var stack: = _stackable(int(it["item"]))
		var n: = mini(int(job["left"]), int(it["count"])) if stack else 1
		var slot: int = job["slot"]
		job["slot"] = -1
		var line: = "take %d %d" % [gid, n] + (" %d" % slot if slot >= 0 else "")
		main.net.send_line(line)
		_asked[gid] = now
		_until = now + OPEN_MS
		_sent = {"job": job, "gid": gid, "count": int(it["count"]), "at": now, "n": n, "line": line}
		_wanted[gid] = {"item": int(it["item"]), "from": _row_point(job["key"]), "to": _to_slot(int(it["item"]), slot), "at": now}
		_pace_from = now
		_next_ms = now + TAKE_MS
		return


func _menu(key: String) -> void :
	var item: int = _here[key]["item"]
	var label: String = main.items_ui.item_name(item)
	var beam = main.ground.beam_colour(_here[key]["gids"][0])
	if beam != null:
		label = "<col=%s>%s</col>" % [beam.to_html(false), label]
	var options: Array = []
	if int(_here[key]["count"]) > 1:
		for n in [1, 5, 10]:
			options.append(["Take-%d" % n, label, take.bind(key, n)])
		options.append(["Take-X", label, func():
			main.chat.prompt("Enter amount:", func(t: String):
				var n: int = Trade._amount(t)
				if n > 0:
					take(key, n), 12)])
		options.append(["Take-All", label, func():
			if _here.has(key):
				take(key, int(_here[key]["count"]))])
	else:
		options.append(["Take", label, take.bind(key, 1)])
	if main.ground.labels != null:
		var name: String = main.items_ui.item_name(item)
		if _listed(name, "gi_highlighted"):
			options.append(["Unhighlight", label, _set_list.bind(name, false)])
		else:
			options.append(["Highlight", label, _ask_hide.bind(item, true)])
		if _listed(name):
			options.append(["Unhide", label, _set_list.bind(name, true)])
		else:
			options.append(["Hide", label, _ask_hide.bind(item)])
	options.append(["Examine", label, func(): main.items_ui.examine.emit(main.items_ui._examine_text(item))])
	main.items_ui._open_menu(options)



func _listed(name: String, list: = "gi_hidden") -> bool:
	var csv: String = str(main.ground.labels._cfg(list))
	return GroundItems._csv(csv).any( func(p): return p.to_lower() == name.to_lower())



func _ask_hide(item: int, highlight: = false) -> void :
	if not visible:
		return
	if _ask == null:
		_ask = Control.new()
		add_child(_ask)
	_ask_name = main.items_ui.item_name(item)
	_ask_hl = highlight
	Choice.build(_ask, {"look": "menu", "caption": "Highlight item" if highlight else "Hide item", 
		"title": "Add %s to your Ground Items %s list?" % [_ask_name, "highlighted" if highlight else "hidden"], 
		"opts": ["Yes", "No"], "obj": item}, func(t: String) -> String: return t, _answer_hide, _close_ask)



func _set_list(name: String, hidden: bool) -> void :
	main.ground.labels.update_list(name, hidden)
	_order.clear()


func _answer_hide(n: int) -> void :
	if n == 1 and _ask_name != "" and not _listed(_ask_name, "gi_highlighted" if _ask_hl else "gi_hidden"):
		_set_list(_ask_name, not _ask_hl)
	_close_ask()


func _close_ask() -> void :
	_ask_name = ""
	if _ask != null:
		_ask.hide()


func _on_row(ev: InputEvent, key: String) -> void :
	if not (ev is InputEventMouseButton) or not ev.pressed or not _here.has(key):
		return
	if not _settled() and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		return
	if ev.button_index == MOUSE_BUTTON_LEFT:
		_press = key
		_press_at = get_viewport().get_mouse_position()
		accept_event()
	elif ev.button_index == MOUSE_BUTTON_RIGHT:
		_menu(key)
		accept_event()


func _input(event: InputEvent) -> void :
	if not visible:
		return
	if _ask != null and _ask.visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_1, KEY_2, KEY_ESCAPE]:
			_answer_hide(1 if event.keycode == KEY_1 else 2)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and _has_pointer():
		if get_viewport().gui_get_focus_owner() is LineEdit or main.items_ui.menu.visible:
			return
		close()
		get_viewport().set_input_as_handled()
		return
	if _press == "":
		return
	if event is InputEventMouseMotion:
		var at: = get_viewport().get_mouse_position()
		if _drag == null and at.distance_to(_press_at) >= 6.0 and _here.has(_press):
			_drag = TextureRect.new()
			_drag.texture = main.items_ui.icon_for(_here[_press]["item"], 1)
			_drag.modulate = Color(1, 1, 1, 0.85)
			_drag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_drag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_drag.scale = root.scale
			_drag.z_index = 50
			add_child(_drag)
		if _drag != null and _drag.texture != null:
			_drag.position = at - _drag.texture.get_size() * _drag.scale * 0.5
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var at: = get_viewport().get_mouse_position()
		if _drag == null:
			take(_press)
		else:
			var slot: int = main.items_ui.pack_slot_under(at)
			if slot >= -1:
				var free: bool = slot >= 0 and int(main.items_ui.inv_items[slot][0]) <= 0
				take(_press, 1, slot if free else -1)
		_end_drag()


func _end_drag() -> void :
	_press = ""
	if _drag != null:
		_drag.queue_free()
		_drag = null


func _process(_delta: float) -> void :
	if not visible:
		_look(Time.get_ticks_msec())
		return
	if not main.online or main.ground == null or _busy():
		close()
		return
	var now: = Time.get_ticks_msec()
	if _has_pointer() != _pointer_on:
		_pointer_on = _has_pointer()
		root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if _pointer_on else Control.MOUSE_BEHAVIOR_DISABLED
	if (_has_pointer() and root.get_global_rect().has_point(get_viewport().get_mouse_position())) or main.items_ui.menu.visible or (_ask != null and _ask.visible):
		_until += now - _tick
	_tick = now
	_ping(now)
	var held: = _mouse and _opt("loot_hold") == 1
	if held:
		_until = now + OPEN_MS
	var left: = _until - now
	if left <= 0 or (held and not key_down.call()):
		close()
		return

	if _mouse and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and main.player.get("_middle_look") != true:
		main.keys.set_mouse_free(true)
	if _press != "" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_end_drag()
	_pump()
	if _mouse or now >= _refresh_at:
		_refresh_at = now + POPUP_REFRESH_MS
		_refresh()
	if not visible:
		return
	_light()
	_clock.text = "" if held else "%ds" % ceili(left / 1000.0)
	_blink()
	_bars()

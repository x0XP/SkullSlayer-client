extends CanvasLayer





signal closed

const MainMenu: = preload("res://main_menu.gd")
const Style: = preload("res://arena_style.gd")
const UiFont: = preload("res://ui_font.gd")
const Data: = preload("res://world_map_data.gd")
const START: = Vector2(3222, 3218)
const ZOOM_MIN: = 0.3
const ZOOM_MAX: = 8.0
const LOADS_PER_FRAME: = 12
const MENU_ROW: = 15.0
const MENU_HEAD: = 19.0
const OsrsWindow: = preload("res://osrs_window.gd")

const NAMES: = {0: "General store", 1: "Sword shop", 2: "Magic shop", 3: "Axe shop", 4: "Helmet shop", 5: "Bank", 6: "Altar", 
	8: "Mining site", 9: "Furnace", 10: "Anvil", 11: "Archery shop", 12: "Quest start", 18: "Shield shop", 20: "Herbalist", 
	21: "Jewellery shop", 24: "Candle shop", 25: "Fishing shop", 26: "Fishing spot", 27: "Clothes shop", 28: "Apothecary", 
	31: "Pub", 34: "Rare trees", 35: "Spinning wheel", 39: "Water source", 40: "Cooking range", 44: "Mining shop", 
	49: "Agility training", 51: "Slayer master", 52: "Hairdresser", 53: "Farming patch", 54: "Makeover mage", 59: "Minigame", 
	63: "Hunter training", 70: "Transportation", 71: "Woodcutting stump"}


var where: Callable = func(): return Vector2(-1, -1)
var pin: Callable = func(): return null

var clue_pin: Callable = func(): return []

var ask_players: Callable = func(): pass
var players: Array = []
var _ask_in: = 0.0

var can_teleport: Callable = func(): return false
var teleport: Callable = func(_x: int, _y: int): pass

var waypoint: Node3D

var _root: Control
var _panel: MainMenu.Plate
var _view: View
var _title: Label
var _x: Button
var _hint: Label


func _ready() -> void :
	layer = 112
	visible = false
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim: = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.015, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close())
	_root.add_child(dim)
	_panel = MainMenu.Plate.new()
	_panel.interactive = false
	_root.add_child(_panel)
	_title = Style.label("World Map", 20, Style.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_title)
	_x = Style.button("X", close)
	_panel.add_child(_x)
	_view = View.new()
	_view.owner_ui = self
	_panel.add_child(_view)
	_hint = Style.label("Drag to move   ·   Wheel to zoom   ·   Right-click to set a waypoint", 14, Style.DIM)
	_panel.add_child(_hint)
	get_viewport().size_changed.connect(_layout)


func is_open() -> bool:
	return visible


func toggle() -> void :
	if visible:
		close()
	else:
		open()


func open() -> void :
	if not Data.load_map():
		return
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_layout()
	var me: Vector2 = where.call()
	var here: = me.x >= 0.0 and Data.shown(Vector2i(floori(me.x / 64.0), floori(me.y / 64.0)))
	_view.centre = me if here else START
	_view.menu_open = false
	_view.queue_redraw()
	_ask_in = 0.0


func on_players(msg: Dictionary) -> void :
	players = msg.get("p", [])
	if visible:
		_view.queue_redraw()


func close() -> void :
	if not visible:
		return
	visible = false
	closed.emit()


func _layout() -> void :
	if not visible:
		return
	var vp: = get_viewport().get_visible_rect().size
	var s: = clampf(preload("res://ui_scale.gd").screen(), 0.6, 4.0)
	_panel.s = s
	_panel.size = (vp * Vector2(0.78, 0.84)).floor()
	_panel.position = ((vp - _panel.size) * 0.5).floor()
	var pad: = 16.0 * s
	var head: = 40.0 * s
	_title.add_theme_font_size_override("font_size", int(22 * s))
	_title.position = Vector2(0, 8 * s)
	_title.size = Vector2(_panel.size.x, 28 * s)
	_x.add_theme_font_size_override("font_size", int(16 * s))
	_x.size = Vector2(32, 30) * s
	_x.position = Vector2(_panel.size.x - pad - _x.size.x, 6 * s)
	_hint.add_theme_font_size_override("font_size", int(14 * s))
	_hint.position = Vector2(pad, _panel.size.y - 26 * s)
	_view.position = Vector2(pad, head)
	_view.size = Vector2(_panel.size.x - pad * 2.0, _panel.size.y - head - 32 * s)


func _process(delta: float) -> void :
	if visible:
		_view.step()
		_ask_in -= delta
		if _ask_in <= 0.0:
			_ask_in = 3.0
			ask_players.call()



func _input(event: InputEvent) -> void :
	if not visible or not (event is InputEventKey):
		return
	if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
	get_viewport().set_input_as_handled()



class View extends Control:
	var owner_ui
	var centre: = Vector2.ZERO
	var zoom: = 2.0
	var want: Array[Vector2i] = []
	var want_small: Array[Vector2i] = []
	var fonts: = {}
	var drag: = false
	var hover_text: = ""
	var mouse: = Vector2(-1, -1)
	var menu_open: = false
	var menu_at: = Vector2.ZERO
	var menu_tile: = Vector2i.ZERO
	var menu_rows: Array = []
	var menu_w: = 0.0

	func _ready() -> void :
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		fonts = {0: UiFont.get_font("p11"), 1: UiFont.get_font("p12"), 2: UiFont.get_font("b12")}
		mouse_exited.connect( func():
			mouse = Vector2(-1, -1)
			queue_redraw())

	func to_screen(t: Vector2) -> Vector2:
		return size * 0.5 + Vector2(t.x - centre.x, centre.y - t.y) * zoom

	func to_tile(p: Vector2) -> Vector2:
		var d: = (p - size * 0.5) / zoom
		return Vector2(centre.x + d.x, centre.y - d.y)

	func step() -> void :
		for i in mini(want.size(), LOADS_PER_FRAME):
			Data.square(want[i], true)
		for i in mini(want_small.size(), LOADS_PER_FRAME):
			Data.small(want_small[i], true)
		var filt: = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if zoom <= 1.0 else (CanvasItem.TEXTURE_FILTER_NEAREST if zoom >= 4.0 else CanvasItem.TEXTURE_FILTER_LINEAR)
		if texture_filter != filt:
			texture_filter = filt
		queue_redraw()

	func _gui_input(ev: InputEvent) -> void :
		if ev is InputEventMouseButton:
			if ev.pressed and menu_open:
				menu_open = false
				var row: = _menu_row(ev.position)
				if ev.button_index == MOUSE_BUTTON_LEFT and row >= 0 and menu_rows[row][1] != null:
					(menu_rows[row][1] as Callable).call()
				accept_event()
				return
			if ev.button_index == MOUSE_BUTTON_LEFT:
				drag = ev.pressed
			elif ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				var t: = to_tile(ev.position)
				var tile: = Vector2i(floori(t.x), floori(t.y))
				if Data.shown(Vector2i(floori(tile.x / 64.0), floori(tile.y / 64.0))):
					_open_menu(tile, ev.position)
			elif ev.pressed and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN):
				var at: = to_tile(ev.position)
				zoom = clampf(zoom * (1.25 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), ZOOM_MIN, ZOOM_MAX)
				centre += at - to_tile(ev.position)
			accept_event()
		elif ev is InputEventMouseMotion:
			mouse = ev.position
			if drag:
				centre += Vector2( - ev.relative.x, ev.relative.y) / zoom
			accept_event()


	func _open_menu(tile: Vector2i, at: Vector2) -> void :
		var ui = owner_ui
		menu_tile = tile
		menu_rows = []
		if ui.waypoint != null:
			menu_rows.append(["Set waypoint", func(): ui.waypoint.set_goal(tile.x, tile.y)])
			if ui.waypoint.active():
				menu_rows.append(["Remove waypoint", func(): ui.waypoint.clear()])
		if ui.can_teleport.call():
			menu_rows.append(["Teleport here", func():
				ui.teleport.call(tile.x, tile.y)
				ui.close()])
		menu_rows.append(["Cancel", null])
		var f: Font = fonts[2]
		menu_w = f.get_string_size("Choose Option", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		for r in menu_rows:
			menu_w = maxf(menu_w, f.get_string_size(str(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
		menu_w += 8.0
		var h: = MENU_HEAD + MENU_ROW * menu_rows.size() + 3.0
		menu_at = Vector2(clampf(at.x - menu_w * 0.5, 0.0, size.x - menu_w), clampf(at.y, 0.0, size.y - h)).floor()
		menu_open = true

	func _menu_row(p: Vector2) -> int:
		var i: = floori((p.y - menu_at.y - MENU_HEAD) / MENU_ROW)
		return i if p.x >= menu_at.x and p.x < menu_at.x + menu_w and p.y >= menu_at.y + MENU_HEAD and i < menu_rows.size() else -1


	func _draw_waypoint() -> void :
		var wp = owner_ui.waypoint
		if wp == null or not wp.active():
			return
		var pts: = PackedVector2Array()
		for c in wp.corners:
			pts.append(to_screen(Vector2(float(c[0]) + 0.5, float(c[1]) + 0.5)))
		if pts.size() >= 2:
			draw_polyline(pts, Color(0, 0, 0), 5.0)
			draw_polyline(pts, Color(1, 0.9, 0), 3.0)
		var g: Vector2 = to_screen(Vector2(wp.goal) + Vector2(0.5, 0.5))
		var marker: = OsrsWindow.sprite("mapmarker")
		if marker != null:
			draw_texture(marker, (g - Vector2(marker.get_width() * 0.5, marker.get_height() - 2.0)).floor())

	func _draw() -> void :
		if Data.meta.is_empty():
			return
		var meta: = Data.meta
		var overview: = Data.overview
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0))
		var x0: = int(meta["x0"]) * 64
		var y1: = (int(meta["y1"]) + 1) * 64
		var lo: = to_tile(Vector2(0, size.y))
		var hi: = to_tile(Vector2(size.x, 0))
		want.clear()
		want_small.clear()
		if zoom <= 1.0 and overview != null:
			var tl: = to_screen(Vector2(x0, y1))
			draw_texture_rect(overview, Rect2(tl, overview.get_size() * zoom), false)



		var keys: Array[Vector2i] = []
		var offs: Array[Vector2i] = []
		var mid: = Vector2(centre.x / 64.0 - 0.5, centre.y / 64.0 - 0.5)
		for rx in range(floori(lo.x / 64.0), floori(hi.x / 64.0) + 1):
			for ry in range(floori(lo.y / 64.0), floori(hi.y / 64.0) + 1):
				var k: = Vector2i(rx, ry)
				if Data.beyond.has(k) and zoom <= 1.0:
					var sr: = Rect2(to_screen(Vector2(rx * 64, ry * 64 + 64)), Vector2(64, 64) * zoom)
					if Data.small_loaded(k):
						var st: = Data.small(k, false)
						if st != null:
							draw_texture_rect(st, sr, false)
					else:
						want_small.append(k)
				elif Data.beyond.has(k):
					offs.append(k)
				elif zoom > 1.0 and Data.have.has(k):
					keys.append(k)
		want_small.sort_custom( func(a: Vector2i, b: Vector2i): return Vector2(a).distance_squared_to(mid) < Vector2(b).distance_squared_to(mid))
		if offs.size() > Data.KEEP - 20:
			offs.sort_custom( func(a: Vector2i, b: Vector2i): return Vector2(a).distance_squared_to(mid) < Vector2(b).distance_squared_to(mid))
			offs.resize(Data.KEEP - 20)
		keys.append_array(offs)
		for k in keys:
			var rx: = k.x
			var ry: = k.y
			var off: = Data.beyond.has(k)
			var r: = Rect2(to_screen(Vector2(rx * 64, ry * 64 + 64)), Vector2(64, 64) * zoom)
			if Data.loaded(k):
				var t: = Data.square(k, false)
				if t != null:
					draw_texture_rect(t, r, false)
			else:
				if not off and overview != null:
					draw_texture_rect_region(overview, r, Rect2(Vector2(rx * 64 - x0, y1 - ry * 64 - 64), Vector2(64, 64)))
				want.append(k)
		hover_text = ""
		if zoom >= 1.0:
			var best: = 9.0
			for ic in meta["icons"]:
				var t: = Vector2(float(ic[0]) + 0.5, float(ic[1]) + 0.5)
				if t.x < lo.x - 2 or t.x > hi.x + 2 or t.y < lo.y - 2 or t.y > hi.y + 2:
					continue
				var tx: = Data.icon(int(ic[2]))
				if tx == null:
					continue
				var p: = to_screen(t)
				draw_texture(tx, (p - tx.get_size() * 0.5).floor())
				var d: = p.distance_to(mouse)
				if d < best and (ic.size() > 3 or NAMES.has(int(ic[2]))):
					best = d
					hover_text = str(ic[3]) if ic.size() > 3 else NAMES[int(ic[2])]
		for lb in meta["labels"]:
			var lsize: = int(lb[3])
			if (lsize == 0 and zoom < 1.5) or (lsize == 1 and zoom < 0.6):
				continue
			var t: = Vector2(float(lb[0]), float(lb[1]))
			if t.x < lo.x - 40 or t.x > hi.x + 40 or t.y < lo.y - 40 or t.y > hi.y + 40:
				continue
			var c: = int(lb[4])
			_text(to_screen(t), str(lb[2]).split("<br>"), lsize, Color8(c >> 16 & 255, c >> 8 & 255, c & 255))
		if zoom >= 1.5:
			var taken: Array[Rect2] = []
			var mf: Font = fonts.get(0, fonts[0])
			for mb in Data.spawns:
				var t: = Vector2(float(mb[0]) + 0.5, float(mb[1]) + 0.5)
				if t.x < lo.x - 6 or t.x > hi.x + 6 or t.y < lo.y - 3 or t.y > hi.y + 3:
					continue
				var p: = to_screen(t)
				var w: = mf.get_string_size(str(mb[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				var box: = Rect2(p.x - w * 0.5 - 1.0, p.y - 6.0, w + 2.0, 12.0)
				var clash: = false
				for r in taken:
					if r.intersects(box):
						clash = true
						break
				if clash:
					continue
				taken.append(box)
				_text(p, PackedStringArray([str(mb[2])]), 0, Color8(255, 152, 31))
		var near_player: = 9.0
		for pl in owner_ui.players:
			var t: = Vector2(float(pl[1]) + 0.5, float(pl[2]) + 0.5)
			if t.x < lo.x - 2 or t.x > hi.x + 2 or t.y < lo.y - 2 or t.y > hi.y + 2:
				continue
			var p: = to_screen(t)
			draw_circle(p, 4.0, Color(0, 0, 0))
			draw_circle(p, 2.8, Color(0.4, 0.85, 1.0))
			if p.distance_to(mouse) < near_player:
				near_player = p.distance_to(mouse)
				hover_text = str(pl[0])
		_draw_waypoint()
		var me: Vector2 = owner_ui.where.call()
		if me.x >= 0.0:
			var p: = to_screen(me)
			draw_circle(p, 5.0, Color(0, 0, 0))
			draw_circle(p, 3.6, Color(1, 1, 1))
		var pin = owner_ui.pin.call()
		if pin != null and Data.have.has(Vector2i(floori(pin.x / 64.0), floori(pin.y / 64.0))):
			var p: = to_screen(pin)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -13), p + Vector2(7, -13), p]), Color(0, 0, 0))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -12), p + Vector2(5, -12), p + Vector2(0, -2)]), Color(1, 0.9, 0))
		for cp in owner_ui.clue_pin.call():
			var t: Vector2 = cp[0]
			if not Data.have.has(Vector2i(floori(t.x / 64.0), floori(t.y / 64.0))):
				continue
			var p: = to_screen(t)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -13), p + Vector2(7, -13), p]), Color(0, 0, 0))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -12), p + Vector2(5, -12), p + Vector2(0, -2)]), Color(1, 0.784, 0))
			var icon: Texture2D = cp[1]
			if icon != null:
				draw_texture(icon, (p - Vector2(icon.get_width() * 0.5, icon.get_height() + 10.0)).floor())
		if menu_open:
			var f: Font = fonts[2]
			var body: = Color("5d5447")
			var h: = MENU_HEAD + MENU_ROW * menu_rows.size() + 3.0
			var look: Array = preload("res://polished_ui.gd").menu_colours(body)
			draw_rect(Rect2(menu_at, Vector2(menu_w, h)), look[0])
			draw_rect(Rect2(menu_at + Vector2(1, 1), Vector2(menu_w - 2, MENU_HEAD - 2)), look[1])
			draw_rect(Rect2(menu_at + Vector2(1.5, 1.5), Vector2(menu_w - 3, h - 3)), Color(0, 0, 0), false, 1.0)
			draw_string(f, menu_at + Vector2(3, 14), "Choose Option", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, body)
			var hover: = _menu_row(mouse)
			for i in menu_rows.size():
				var at: = menu_at + Vector2(3, MENU_HEAD + MENU_ROW * i + 12)
				draw_string(f, at + Vector2(1, 1), str(menu_rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0))
				draw_string(f, at, str(menu_rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 0) if i == hover else Color(1, 1, 1))
		elif hover_text != "":
			var f: Font = fonts[1]
			var shown: = hover_text
			while shown.length() > 1 and f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > size.x - 16:
				shown = shown.left(shown.length() - 2) + "…"
			var w: = f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var at: = Vector2(clampf(mouse.x + 14, 4, size.x - w - 4), clampf(mouse.y + 6, 14, size.y - 5))
			draw_rect(Rect2(at - Vector2(4, 14), Vector2(w + 8, 19)), Color(0.07, 0.06, 0.05, 0.9))
			draw_string(f, at + Vector2(1, 1), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0))
			draw_string(f, at, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 0))


	func _text(p: Vector2, lines: PackedStringArray, kind: int, col: Color) -> void :
		var f: Font = fonts.get(kind, fonts[0])
		var fs: = 12 if kind == 0 else 16
		var y: = p.y - lines.size() * fs * 0.5 + fs * 0.8
		for line in lines:
			var w: = f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at: = Vector2(roundf(p.x - w * 0.5), roundf(y))
			draw_string(f, at + Vector2(1, 1), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0))
			draw_string(f, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			y += fs

extends Control




signal use_item(slot: int, op: int)
signal worn_rub(slot: int)
signal worn_option(slot: int, op: int)
signal swap_slots(from_slot: int, to_slot: int)
signal dragged_out(id: int, at: Vector2)
signal remove_worn(slot: int)
signal cos_equip(slot: int)
signal skin_asked(slot: int, worn: bool)
signal cos_remove(slot: int)
signal cos_changed
signal hide_head_asked(on: bool)
signal wardrobe_requested
signal examine(text: String)
signal stats_requested
signal guide_requested
signal death_requested
signal follower_requested
signal pet_op(op: int)
signal price_add(slot: int, qty: int)
signal destroy_asked(slot: int, item_name: String)
signal use_armed(slot: int)
signal shop_sell(slot: int, left: bool)
signal loot_supply(op: int, id: int, qty: int)
signal loot_bank(id: int, qty: int)
signal bank_deposit(slot: int, qty: int)
signal trade_offer(slot: int, qty: int)
signal ge_offer(slot: int)

const UiFont: = preload("res://ui_font.gd")
const Bundle: = preload("res://asset_bundle.gd")
const US: = preload("res://ui_scale.gd")
const UiStyle: = preload("res://ui_style.gd")
const PANEL_SIZE: = Vector2(190, 261)
const SLOT: = Vector2(42, 36)
const YELLOW: = Color(1.0, 1.0, 0.0)
const WHITE: = Color(1, 1, 1)
const ORANGE: = Color(1.0, 0.565, 0.251)
const GREEN: = Color(0.0, 1.0, 0.5)
const BLACK: = Color(0, 0, 0)


const WORN_LAYOUT: = {0: Vector2(77, 4), 1: Vector2(36, 43), 2: Vector2(77, 43), 13: Vector2(118, 43), 
	3: Vector2(21, 82), 4: Vector2(77, 82), 5: Vector2(133, 82), 7: Vector2(77, 122), 9: Vector2(21, 162), 
	10: Vector2(77, 162), 12: Vector2(133, 162)}

const WORN_EMPTY: = {0: 0, 1: 1, 2: 2, 3: 3, 12: 4, 4: 5, 5: 6, 7: 7, 9: 8, 10: 9, 13: 10}

const WORN_LINES: = [["miscgraphics_2", Rect2(77, 39, 36, 124)], ["miscgraphics_2", Rect2(21, 118, 36, 45)], ["miscgraphics_2", Rect2(133, 118, 36, 45)], 
	["miscgraphics_3", Rect2(56, 81, 78, 36)], ["miscgraphics_3", Rect2(71, 42, 48, 36)]]

const EQ_BUTTONS: = [[7.0, "options_icons_16", "View equipment stats", "stats_requested"], 
	[52.0, "options_icons_28", "View guide prices", "guide_requested"], 
	[97.0, "options_icons_18", "View items kept on death", "death_requested"], 
	[142.0, "options_icons_37", "Call follower", "follower_requested"]]
const EQ_BUTTON_Y: = 208.0
const COS_SLOTS: = [0, 1, 2, 3, 4, 5, 7, 9, 10]
const CAPE_BOOST_IDS: = [9747, 9748, 9750, 9751, 9753, 9754, 9756, 9757, 9759, 9760, 9762, 9763, 9765, 9766, 9768, 9769, 9771, 9772, 9774, 9775, 9777, 9778, 9780, 9781, 9783, 9784, 
	9786, 9787, 9789, 9790, 9792, 9793, 9795, 9796, 9798, 9799, 9801, 9802, 9804, 9805, 9807, 9808, 9810, 9811, 9948, 9949, 13340, 13341]
const SKIN_COLOUR: = Color("8b3fd9")
var skins_owned: = {}
var _skin_family: = {}
const QUIVER_AT: = Vector2(133, 4)
const COS_BUTTON: = Rect2(21, 4, 36, 36)
const EYE_BUTTON: = Rect2(58, 13, 19, 19)
const WARDROBE_BUTTON: = Rect2(133, 122, 36, 36)
const WARDROBE_ICON: = 8044
const COS_TINT: = Color(0.86, 0.66, 1.0)
const COS_ICON_WORN: = 1038
const COS_ICON_COS: = 1042
const EQ_BUTTON_SIZE: = Vector2(40, 40)
const WORN_NAMES: = {0: "Head", 1: "Cape", 2: "Neck", 13: "Ammo", 3: "Weapon", 4: "Body", 5: "Shield", 7: "Legs", 
	9: "Hands", 10: "Feet", 12: "Ring", 16: "Wing"}



const WING_SLOT: = 16
const WING_AT: = Vector2(21, 122)
const WING_EMPTY: = 1
var wing_item: = 0

var view_only: = false
var meta: = {}
var _press_slot: = -1
var _press_pos: = Vector2.ZERO
var _dragging: = false
var _drag_icon: TextureRect
var _drag_slot: = -1
var inv_items: Array = []
var worn_items: Array = []
var inv_panel: Control
var eq_panel: Control
var loot_panel: Control
var last_menu: Array = []
var loot_supply_mode: = false
var loot_bank_mode: = false
var loot_cells: Array = []
var pouch: Control
var prices: Node
var bank_memory: Control
var last_examined: = [0, 1]
var extras: Control
var inv_icons: Array = []
var inv_counts: Array = []
var worn_icons: = {}
var quiver_item: Array = [0, 0]
var quiver_shown: = false
var _quiver_nodes: Array = []
var worn_counts: = {}
var cosmetic_view: = false
var cos_items: = {}
var cos_off: = false
var hide_head: = false
var _cos_plates: Array = []
var _cos_title: Label
var _cos_face: NinePatchRect
var _cos_logo: TextureRect
var _eye_icon: TextureRect
var worn_empty: = {}
var tooltip: Control
var tooltip_label: Label
var tooltip_box: VBoxContainer
var tooltip_rows: Array = []
var tooltip_lines: Array = []
var thieving: Node
var item_stats: RefCounted
var armed_slot: = -1
var pet_options: = Callable()
var use_on_item: = Callable()
var _tex_cache: = {}
var _font_cache: = {}
var shop_open: = false
var trade_open: = false
var ge_open: = false
var price_open: = false
var trade_held: = {}
var _raw_inv: Array = []
var running_now: = Callable()
var over_world: = Callable()
var shift_drops: = false
var hub_drops: = false
var storage_bags: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/original/storage_bags.json"))
var bank_open: = false
var menu: Control
var menu_catcher: Control


func _ready() -> void :
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_to_group("pad_snap")
	var f: = FileAccess.open("res://assets/ui/items.json", FileAccess.READ)
	if f != null:
		var raw = JSON.parse_string(f.get_as_text())
		for k in raw:
			meta[int(k)] = raw[k]

	var own: = FileAccess.open("res://assets/original/items.json", FileAccess.READ)
	if own != null:
		var own_raw = JSON.parse_string(own.get_as_text())
		for k in own_raw:
			meta[int(k)] = own_raw[k]
	for id in meta:
		var e = meta[id]
		if e is Dictionary and e.has("sk"):
			_skin_family[int(id)] = str(e.get("sf", ""))
			_skin_family[int(e["sk"])] = str(e.get("sf", ""))
	for i in 28:
		inv_items.append([0, 0])
	for i in 14:
		worn_items.append([0, 0])
	inv_panel = _make_panel(true)
	eq_panel = _make_panel(false)
	loot_panel = _make_loot_panel()
	loot_panel.gui_input.connect(_on_loot_input)
	_build_inventory()
	_build_equipment()
	_build_tooltip()
	_build_menu()
	inv_panel.visible = false
	eq_panel.visible = false
	loot_panel.visible = false


func panel_position() -> Vector2:
	return preload("res://tabs.gd").panel_origin(preload("res://tabs.gd").game_view(get_viewport_rect().size))


func relayout() -> void :
	for p in [inv_panel, eq_panel, loot_panel, tooltip, menu]:
		(p as Control).scale = Vector2(US.s, US.s)
	inv_panel.position = panel_position()
	eq_panel.position = panel_position()
	loot_panel.position = panel_position()
	for p in [inv_panel, eq_panel, loot_panel]:
		preload("res://panel_frame.gd").apply_layout(p)


func _sprite(name: String) -> Texture2D:
	if _tex_cache.has("sprite:" + name):
		return _tex_cache["sprite:" + name]
	var img: = Bundle.image("res://assets/ui/sprites/%s.png" % name)
	var t: Texture2D = ImageTexture.create_from_image(img) if img != null else null
	_tex_cache["sprite:" + name] = t
	return t


func _make_panel(is_inventory: bool) -> Control:
	var panel: = Control.new()
	panel.scale = Vector2(US.s, US.s)
	panel.size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.position = panel_position()
	add_child(panel)
	var bg: = preload("res://panel_frame.gd").background(_sprite("side_background"), PANEL_SIZE)
	panel.add_child(bg)
	panel.add_child(preload("res://panel_frame.gd").make(PANEL_SIZE))
	panel.gui_input.connect(_on_panel_input.bind(is_inventory))
	return panel




func _make_loot_panel() -> Control:
	var panel: = Control.new()
	panel.scale = Vector2(US.s, US.s)
	panel.size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.position = panel_position()
	panel.z_index = 5
	add_child(panel)
	panel.add_child(preload("res://panel_frame.gd").background(_sprite("side_background"), PANEL_SIZE))
	panel.add_child(preload("res://panel_frame.gd").make(PANEL_SIZE))
	return panel



func on_lootbag(msg: Dictionary) -> void :
	if msg.has("refresh") and ( not loot_panel.visible or loot_supply_mode):
		return
	for c in loot_panel.get_children():
		if c.has_meta("loot"):
			c.queue_free()
	var raw: Array = msg.get("items", [])
	loot_supply_mode = String(msg.get("kind", "")) == "supplies"
	loot_bank_mode = int(msg.get("bank", 0)) == 1 and not loot_supply_mode
	loot_cells.clear()
	if int(msg.get("close", 0)) == 1:
		if loot_supply_mode and loot_panel.visible:
			close_loot()
		return
	var title: = _label("Supplies" if loot_supply_mode else ("Bank your loot" if loot_bank_mode else "Looting bag"), "p12", ORANGE)
	title.set_meta("loot", true)
	title.position = Vector2(0, 5)
	title.size = Vector2(PANEL_SIZE.x, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loot_panel.add_child(title)
	var close: = Control.new()
	close.set_meta("loot", true)
	close.position = Vector2(PANEL_SIZE.x - 26, 5)
	close.size = Vector2(17, 17)
	close.mouse_filter = Control.MOUSE_FILTER_STOP
	var face: = ColorRect.new()
	face.color = Color(0.05, 0.04, 0.03)
	face.size = close.size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close.add_child(face)
	var edge: = ReferenceRect.new()
	edge.border_color = Color(0.55, 0.5, 0.4)
	edge.editor_only = false
	edge.size = close.size
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close.add_child(edge)
	var x: = _label("X", "p12", Color(0.85, 0.8, 0.7))
	x.position = Vector2(4, -1)
	close.add_child(x)
	close.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_loot())
	loot_panel.add_child(close)
	if loot_bank_mode:
		var all: = TextureRect.new()
		all.set_meta("loot", true)
		all.texture = icon_for(11941, 1)
		all.position = Vector2(6, 3)
		all.size = Vector2(24, 21)
		all.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		all.mouse_filter = Control.MOUSE_FILTER_IGNORE
		loot_panel.add_child(all)
		var arrow: = _label("<", "p12", GREEN)
		arrow.set_meta("loot", true)
		arrow.position = Vector2(2, 3)
		loot_panel.add_child(arrow)
	if raw.is_empty():
		var empty: = _label("The bag is empty.", "p12", ORANGE)
		empty.set_meta("loot", true)
		empty.position = Vector2(0, 120)
		empty.size = Vector2(PANEL_SIZE.x, 18)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		loot_panel.add_child(empty)

	var slot: = Vector2(SLOT.x, 30.0)
	var origin: = Vector2((PANEL_SIZE.x - slot.x * 4) / 2.0, 28.0)
	for i in mini(raw.size() / 2, 28):
		var id: = int(raw[i * 2])
		var count: = int(raw[i * 2 + 1])
		var cell: = origin + Vector2((i % 4) * slot.x, (i / 4) * slot.y)
		loot_cells.append([Rect2(cell, slot), id, count])
		var icon: = TextureRect.new()
		icon.set_meta("loot", true)
		icon.position = cell + Vector2(5, 1)
		icon.size = Vector2(32, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = icon_for(id, count)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		loot_panel.add_child(icon)
		if count > 1:
			var f: = format_count(count)
			var lab: = _label(str(f[0]), "p11", f[1])
			lab.set_meta("loot", true)
			lab.position = cell + Vector2(1, -2)
			loot_panel.add_child(lab)
	var value: = int(msg.get("value", 0))
	if loot_supply_mode:
		loot_panel.visible = true
		inv_panel.modulate.a = 0.0
		close_menu()
		return
	var val: = _label("Value: %s" % (_fmt(value) if value > 0 else "-"), "p12", ORANGE)
	val.set_meta("loot", true)
	val.position = Vector2(0, PANEL_SIZE.y - 22)
	val.size = Vector2(PANEL_SIZE.x, 18)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loot_panel.add_child(val)
	loot_panel.visible = true
	inv_panel.modulate.a = 0.0
	close_menu()



func _on_loot_input(event: InputEvent) -> void :
	if loot_supply_mode and event is InputEventMouseButton and event.pressed:
		_on_supply_input(event)
		return
	if not loot_bank_mode or not (event is InputEventMouseButton and event.pressed):
		return
	var left: bool = event.button_index == MOUSE_BUTTON_LEFT
	var right: bool = event.button_index == MOUSE_BUTTON_RIGHT
	if not (left or right):
		return
	close_menu()
	if Rect2(6, 3, 24, 21).has_point(event.position):
		if left:
			loot_bank.emit(0, 0)
		return
	for c in loot_cells:
		if (c[0] as Rect2).has_point(event.position):
			var id: int = c[1]
			if left:
				loot_bank.emit(id, 1)
			else:
				var nm: = item_name(id)
				_open_menu([["Deposit-1", nm, func(): loot_bank.emit(id, 1)], ["Deposit-5", nm, func(): loot_bank.emit(id, 5)], 
					["Deposit-10", nm, func(): loot_bank.emit(id, 10)], ["Deposit-X", nm, func(): loot_bank.emit(id, -1)], ["Deposit-All", nm, func(): loot_bank.emit(id, 0)], 
					["Examine", nm, func(): examine.emit(_examine_text(id))]])
			return



func _on_supply_input(event: InputEventMouseButton) -> void :
	var left: bool = event.button_index == MOUSE_BUTTON_LEFT
	if not left and event.button_index != MOUSE_BUTTON_RIGHT:
		return
	close_menu()
	for c in loot_cells:
		if (c[0] as Rect2).has_point(event.position):
			var id: int = c[1]
			if left:
				loot_supply.emit(1, id, 1)
			else:
				var nm: = item_name(id)
				_open_menu([["Withdraw-1", nm, func(): loot_supply.emit(1, id, 1)], ["Withdraw-5", nm, func(): loot_supply.emit(1, id, 5)], 
					["Withdraw-All", nm, func(): loot_supply.emit(1, id, 28)], ["Drop", nm, func(): loot_supply.emit(2, id, 1)], 
					["Examine", nm, func(): examine.emit(_examine_text(id))]])
			return


func close_loot() -> void :
	if loot_panel != null:
		loot_panel.visible = false
		inv_panel.modulate.a = 1.0




func _tex(file: String) -> Texture2D:
	if _tex_cache.has(file):
		return _tex_cache[file]
	var img: = Bundle.image("res://assets/ui/" + file)
	var t: Texture2D = ImageTexture.create_from_image(img) if img != null else null
	_tex_cache[file] = t
	return t


func _font(name: String) -> Font:
	return UiFont.get_font(name)


func _label(text: String, font_name: String, color: Color) -> Label:
	var l: = Label.new()
	l.text = text
	var s: = LabelSettings.new()
	s.font = _font(font_name)
	s.font_size = 12 if font_name == "p11" else 16
	s.font_color = color
	s.shadow_color = BLACK
	s.shadow_offset = Vector2(1, 1)
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l



func display_id(id: int, count: int) -> int:
	var m = meta.get(id)
	if m == null:
		return id
	if m.has("c"):
		return int(m["c"])
	var shown: = id
	if m.has("k"):
		for pair in m["k"]:
			if count >= int(pair[1]):
				shown = int(pair[0])
	return shown


func icon_for(id: int, count: int) -> Texture2D:
	var item = meta.get(id)
	if item != null and item.has("c"):
		return _noted_icon(int(item["c"]))
	return _tex("items/%d.png" % display_id(id, count))




func _noted_icon(base_id: int) -> Texture2D:
	var key: = "note:%d" % base_id
	if _tex_cache.has(key):
		return _tex_cache[key]
	var paper: = _tex("items/799.png")
	var base: = _tex("items/%d.png" % base_id)
	if paper == null or base == null:
		return base
	var image: = paper.get_image().duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	var original: = base.get_image()
	var used: = original.get_used_rect()
	if used.has_area():
		var small: = original.get_region(used)
		small.convert(Image.FORMAT_RGBA8)
		var ratio: = minf(20.0 / used.size.x, 16.0 / used.size.y)
		small.resize(maxi(1, roundi(used.size.x * ratio)), maxi(1, roundi(used.size.y * ratio)), Image.INTERPOLATE_NEAREST)
		var at: = Vector2i((Vector2(image.get_size()) - Vector2(small.get_size())) / 2.0)
		image.blend_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), at)
	var texture: = ImageTexture.create_from_image(image)
	_tex_cache[key] = texture
	return texture


func item_name(id: int) -> String:
	var m = meta.get(id)
	return m["n"] if m != null else "Item %d" % id



func is_skin(id: int) -> bool:
	var m = meta.get(id)
	return m != null and m.has("sk")



func skin_base(id: int) -> int:
	return int(meta[id]["sk"]) if is_skin(id) else id



func skin_guarded(id: int) -> bool:
	if id in NO_DROP:
		return true
	var m = meta.get(id)
	return m != null and (m.has("sk") or m.has("skk"))




const CORRUPTED: = [28531, 28534, 28537, 28540, 28543, 28545, 28547, 28549, 29599, 29602]

var NO_DROP: Array = [60000, 60021] + range(60046, 60079)



func name_colour(id: int, fallback: Color) -> Color:
	return SKIN_COLOUR if is_skin(id) else fallback



func menu_name(id: int) -> String:
	return "<col=%s>%s</col>" % [SKIN_COLOUR.to_html(false), item_name(id)] if is_skin(id) else item_name(id)



func can_skin(id: int) -> bool:
	var fam: = str(_skin_family.get(id, ""))
	return fam != "" and not (skins_owned.get(fam, []) as Array).is_empty()



func on_skins(msg: Dictionary) -> void :
	skins_owned = msg.get("own", {})


func first_option(id: int) -> String:
	var m = meta.get(id)
	if m == null or not m.has("i"):
		return ""
	for o in m["i"]:
		if o != null:
			return str(o)
	return ""



func first_option_index(id: int) -> int:
	var m = meta.get(id)
	if m == null or not m.has("i"):
		return 0
	var opts: Array = m["i"]
	for k in opts.size():
		if opts[k] != null:
			return k + 1
	return 0


static func format_count(n: int) -> Array:
	if n >= 10000000:
		return [str(n / 1000000) + "M", GREEN]
	if n >= 100000:
		return [str(n / 1000) + "K", WHITE]
	return [str(n), YELLOW]




func _build_inventory() -> void :
	var origin: = Vector2((PANEL_SIZE.x - SLOT.x * 4) / 2.0, 6.0)
	for i in 28:
		var cell: = origin + Vector2((i % 4) * SLOT.x, (i / 4) * SLOT.y)
		var icon: = TextureRect.new()
		icon.position = cell + Vector2(3, 2)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inv_panel.add_child(icon)
		inv_icons.append(icon)
		var cnt: = _label("", "p11", YELLOW)
		cnt.position = cell + Vector2(1, -2)
		inv_panel.add_child(cnt)
		inv_counts.append(cnt)


func on_inv(msg: Dictionary) -> void :
	_raw_inv = msg["items"]
	_show_inv()




func set_trade_held(held: Dictionary) -> void :
	trade_held = held
	if not _raw_inv.is_empty():
		_show_inv()


func _show_inv() -> void :
	var raw: Array = _raw_inv
	var left: = trade_held.duplicate()
	var shown: Array = []
	for i in 28:
		shown.append([int(raw[i * 2]), int(raw[i * 2 + 1])])
	for i in range(27, -1, -1):
		var hid: int = shown[i][0]
		if hid <= 0 or int(left.get(hid, 0)) <= 0:
			continue
		var take: int = mini(int(left[hid]), int(shown[i][1]))
		left[hid] = int(left[hid]) - take
		shown[i][1] = int(shown[i][1]) - take
		if int(shown[i][1]) <= 0:
			shown[i] = [0, 0]
	for i in 28:
		inv_items[i] = shown[i]
		var id: int = inv_items[i][0]
		var count: int = inv_items[i][1]
		if i == armed_slot and id <= 0:
			use_armed.emit(-1)
		(inv_icons[i] as TextureRect).texture = icon_for(id, count) if id > 0 else null
		var lab: Label = inv_counts[i]
		if id > 0 and meta.has(id) and int(meta[id].get("s", 0)) == 1 and count > 1:
			var f: = format_count(count)
			lab.text = f[0]
			lab.label_settings.font_color = f[1]
		else:
			lab.text = ""
	if extras != null:
		extras.refresh()



func set_armed(slot: int) -> void :
	if armed_slot >= 0 and armed_slot < inv_icons.size():
		(inv_icons[armed_slot] as TextureRect).material = null
	armed_slot = slot
	if slot >= 0 and slot < inv_icons.size():
		(inv_icons[slot] as TextureRect).material = _outline()


static var _outline_mat: ShaderMaterial



static func _outline() -> ShaderMaterial:
	if _outline_mat == null:
		var sh: = Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
""" + "\tfloat a = 0.0;\r\n\tvec2 px = TEXTURE_PIXEL_SIZE;\r\n"\
\
		+ "\ta = max(a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);\r\n\ta = max(a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);\r\n"\
\
		+ "\ta = max(a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);\r\n\ta = max(a, texture(TEXTURE, UV - vec2(0.0, px.y)).a);\r\n"\
\
		+ "\tCOLOR = c.a > 0.5 ? c : vec4(1.0, 1.0, 1.0, step(0.5, a));\r\n}\r\n"


		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = sh
	return _outline_mat




func _build_equipment() -> void :
	for line in WORN_LINES:
		preload("res://osrs_window.gd").tile(eq_panel, line[0], line[1])
	for slot in WORN_LAYOUT:
		var pos: Vector2 = WORN_LAYOUT[slot]
		var plate: = TextureRect.new()
		plate.texture = _sprite("miscgraphics_0")
		plate.position = pos
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eq_panel.add_child(plate)
		_cos_plates.append(plate)
		var empty: = TextureRect.new()
		empty.texture = _sprite("wornicons_%d" % WORN_EMPTY[slot])
		empty.position = pos + Vector2(2, 2)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eq_panel.add_child(empty)
		worn_empty[slot] = empty
		var icon: = TextureRect.new()
		icon.position = pos + Vector2(0, 2)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eq_panel.add_child(icon)
		worn_icons[slot] = icon
		var cnt: = _label("", "p11", YELLOW)
		cnt.position = pos + Vector2(-2, -2)
		eq_panel.add_child(cnt)
		worn_counts[slot] = cnt

	var qplate: = TextureRect.new()
	qplate.texture = _sprite("miscgraphics_0")
	var qempty: = TextureRect.new()
	qempty.texture = _sprite("wornicons_%d" % WORN_EMPTY[13])
	var qicon: = TextureRect.new()
	var qcount: = _label("", "p11", YELLOW)
	var qoffsets: = [Vector2.ZERO, Vector2(2, 2), Vector2(0, 2), Vector2(-2, -2)]
	_quiver_nodes = [qplate, qempty, qicon, qcount]
	for qi in _quiver_nodes.size():
		var qnode: Control = _quiver_nodes[qi]
		qnode.position = QUIVER_AT + qoffsets[qi]
		qnode.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qnode.visible = false
		eq_panel.add_child(qnode)
	if not view_only:
		_build_wing_slot()
	for b in ([] if view_only else EQ_BUTTONS):
		var btn: = Control.new()
		btn.position = Vector2(b[0], EQ_BUTTON_Y)
		btn.size = EQ_BUTTON_SIZE
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		var face: = NinePatchRect.new()
		face.texture = _sprite("miscgraphics_0")
		for side in ["left", "right", "top", "bottom"]:
			face.set("patch_margin_" + side, 9)
		face.size = btn.size
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(face)
		var logo: = TextureRect.new()
		logo.texture = _sprite(b[1])
		if logo.texture != null:
			logo.position = ((EQ_BUTTON_SIZE - logo.texture.get_size()) * 0.5).round()
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(logo)
		btn.mouse_entered.connect( func(): face.modulate = Color(1.3, 1.2, 1.1))
		btn.mouse_exited.connect( func(): face.modulate = Color.WHITE)
		var pressed: Signal = Signal(self, b[3])
		btn.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				close_menu()
				pressed.emit()
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and b[3] == "follower_requested":
				_open_menu(_follower_menu()))
		eq_panel.add_child(btn)
	if not view_only:
		_build_cosmetic_button()
		_build_wardrobe_button()
		_build_head_eye_button()




func _follower_menu() -> Array:
	var rows: Array = [["Call", "Follower", func(): follower_requested.emit()]]
	if pet_options.is_valid():
		for o in pet_options.call():
			var op: int = int(o[0])
			rows.append([String(o[1]), String(o[2]), func(): pet_op.emit(op)])
	return rows



func _build_wing_slot() -> void :
	var plate: = TextureRect.new()
	plate.texture = _sprite("miscgraphics_0")
	plate.position = WING_AT
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eq_panel.add_child(plate)
	_cos_plates.append(plate)
	var empty: = TextureRect.new()
	empty.texture = _sprite("wornicons_%d" % WING_EMPTY)
	empty.position = WING_AT + Vector2(2, 2)
	empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eq_panel.add_child(empty)
	worn_empty[WING_SLOT] = empty
	var icon: = TextureRect.new()
	icon.position = WING_AT + Vector2(0, 2)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eq_panel.add_child(icon)
	worn_icons[WING_SLOT] = icon
	var cnt: = _label("", "p11", YELLOW)
	cnt.position = WING_AT + Vector2(-2, -2)
	eq_panel.add_child(cnt)
	worn_counts[WING_SLOT] = cnt



func worn_at(slot: int) -> Array:
	if slot == WING_SLOT:
		return [wing_item, 1 if wing_item > 0 else 0]
	return worn_items[slot]



func _build_cosmetic_button() -> void :
	var btn: = Control.new()
	btn.position = COS_BUTTON.position
	btn.size = COS_BUTTON.size
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_cos_face = NinePatchRect.new()
	_cos_face.texture = _sprite("miscgraphics_0")
	for side in ["left", "right", "top", "bottom"]:
		_cos_face.set("patch_margin_" + side, 9)
	_cos_face.size = btn.size
	_cos_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(_cos_face)
	_cos_logo = TextureRect.new()
	_cos_logo.texture = icon_for(COS_ICON_COS if cosmetic_view else COS_ICON_WORN, 1)
	_cos_logo.position = Vector2(2, 3)
	_cos_logo.size = Vector2(32, 32)
	_cos_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cos_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cos_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(_cos_logo)
	btn.mouse_entered.connect( func(): _cos_face.modulate = Color(1.3, 1.2, 1.1))
	btn.mouse_exited.connect( func(): _cos_face.modulate = COS_TINT if cosmetic_view else Color.WHITE)
	btn.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_menu()
			cosmetic_view = not cosmetic_view
			_refresh_worn())
	eq_panel.add_child(btn)
	_cos_title = _label("Cosmetics", "p12", YELLOW)
	_cos_title.position = Vector2(118, 12)
	_cos_title.size = Vector2(70, 18)
	_cos_title.clip_text = true
	_cos_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cos_title.visible = false
	eq_panel.add_child(_cos_title)




func _build_head_eye_button() -> void :
	var btn: = Control.new()
	btn.position = EYE_BUTTON.position
	btn.size = EYE_BUTTON.size
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.set_meta("head_eye", true)
	_eye_icon = TextureRect.new()
	_eye_icon.position = Vector2(1, 1)
	_eye_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(_eye_icon)
	btn.mouse_entered.connect( func(): _eye_icon.modulate = Color(1.3, 1.3, 1.3))
	btn.mouse_exited.connect( func(): _eye_icon.modulate = Color.WHITE)
	btn.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_menu()
			hide_head_asked.emit( not hide_head))
	eq_panel.add_child(btn)
	_refresh_eye()



func _refresh_eye() -> void :
	if _eye_icon != null:
		_eye_icon.texture = _sprite("ground_items_visibility_1" if hide_head else "ground_items_visibility_0")


func _eye_tip() -> String:
	return "Show helmet" if hide_head else "Hide helmet"



func _build_wardrobe_button() -> void :
	var btn: = Control.new()
	btn.position = WARDROBE_BUTTON.position
	btn.size = WARDROBE_BUTTON.size
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.tooltip_text = "Wardrobe"
	btn.set_meta("wardrobe", true)
	var face: = NinePatchRect.new()
	face.texture = _sprite("miscgraphics_0")
	for side in ["left", "right", "top", "bottom"]:
		face.set("patch_margin_" + side, 9)
	face.size = btn.size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(face)
	var logo: = TextureRect.new()
	logo.texture = icon_for(WARDROBE_ICON, 1)
	logo.position = Vector2(2, 3)
	logo.size = Vector2(32, 32)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(logo)
	btn.mouse_entered.connect( func(): face.modulate = Color(1.3, 1.2, 1.1))
	btn.mouse_exited.connect( func(): face.modulate = Color.WHITE)
	btn.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_menu()
			wardrobe_requested.emit())
	eq_panel.add_child(btn)


func on_eq(msg: Dictionary) -> void :
	if msg.has("skins"):
		skins_owned = msg["skins"]
	quiver_shown = msg.has("quiver")
	quiver_item = [int(msg["quiver"][0]), int(msg["quiver"][1])] if quiver_shown else [0, 0]
	var raw: Array = msg["items"]
	for i in 14:
		worn_items[i] = [int(raw[i * 2]), int(raw[i * 2 + 1])]
	wing_item = int(msg.get("wing", 0))
	_refresh_worn()



func on_cos(msg: Dictionary) -> void :
	var raw: Array = msg.get("items", [])
	cos_items.clear()
	for i in range(0, raw.size() - 1, 2):
		cos_items[int(raw[i])] = int(raw[i + 1])
	cos_off = bool(msg.get("off", false))
	hide_head = bool(msg.get("hidehead", false))
	_refresh_worn()
	cos_changed.emit()



func visual_worn() -> Array:
	var out: = worn_items.duplicate(true)
	if cos_off:
		return out
	for slot in cos_items:
		out[int(slot)] = [int(cos_items[slot]), 1]
	if hide_head and not out.is_empty():
		out[0] = [0, 0]
	return out



func _refresh_worn() -> void :
	for i in worn_icons:
		var id: int = int(cos_items.get(i, 0)) if cosmetic_view else int(worn_at(i)[0])
		var count: int = 1 if cosmetic_view else int(worn_at(i)[1])
		(worn_icons[i] as TextureRect).texture = icon_for(id, count) if id > 0 else null
		(worn_empty[i] as TextureRect).visible = id <= 0
		var lab: Label = worn_counts[i]
		if not cosmetic_view and id > 0 and count > 1 and meta.has(id) and int(meta[id].get("s", 0)) == 1:
			var f: = format_count(count)
			lab.text = f[0]
			lab.label_settings.font_color = f[1]
		else:
			lab.text = ""
		var dim: = 0.3 if cosmetic_view and not (i in COS_SLOTS) else 1.0
		(worn_icons[i] as TextureRect).modulate.a = dim
		(worn_empty[i] as TextureRect).modulate.a = dim
	for plate in _cos_plates:
		(plate as TextureRect).modulate = COS_TINT if cosmetic_view else Color.WHITE
	if _quiver_nodes.size() == 4:
		var qon: = quiver_shown and not cosmetic_view
		var qid: int = int(quiver_item[0])
		(_quiver_nodes[0] as Control).visible = qon
		(_quiver_nodes[1] as Control).visible = qon and qid <= 0
		(_quiver_nodes[2] as TextureRect).texture = icon_for(qid, int(quiver_item[1])) if qid > 0 else null
		(_quiver_nodes[2] as Control).visible = qon and qid > 0
		var qlab: Label = _quiver_nodes[3]
		qlab.visible = qon and qid > 0
		if qid > 0:
			var qf: = format_count(int(quiver_item[1]))
			qlab.text = qf[0]
			qlab.label_settings.font_color = qf[1]
	if _cos_face != null:
		_cos_face.modulate = COS_TINT if cosmetic_view else Color.WHITE
	if _cos_logo != null:
		_cos_logo.texture = icon_for(COS_ICON_COS if cosmetic_view else COS_ICON_WORN, 1)
	if _cos_title != null:
		_cos_title.visible = cosmetic_view
	_refresh_eye()




func _build_tooltip() -> void :
	tooltip = PanelContainer.new()
	tooltip.z_index = 90
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.2, 0.15, 0.97)
	sb.border_color = Color(0, 0, 0)
	sb.set_border_width_all(1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	(tooltip as PanelContainer).add_theme_stylebox_override("panel", sb)
	tooltip_box = VBoxContainer.new()
	tooltip_box.add_theme_constant_override("separation", 0)
	tooltip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.add_child(tooltip_box)
	tooltip_label = _label("", "p12", WHITE)
	tooltip_box.add_child(tooltip_label)
	tooltip.scale = Vector2(US.s, US.s)
	tooltip.visible = false
	add_child(tooltip)



func item_at_global(p: Vector2) -> bool:
	if inv_panel == null or not inv_panel.is_visible_in_tree() or not inv_panel.get_global_rect().has_point(p):
		return false
	var slot: = _inv_slot_at(inv_panel.get_global_transform().affine_inverse() * p)
	return slot >= 0 and slot < inv_items.size() and int(inv_items[slot][0]) > 0




func pack_slot_under(at: Vector2) -> int:
	if inv_panel == null or not inv_panel.is_visible_in_tree():
		return -2
	var local: = inv_panel.get_global_transform().affine_inverse() * at
	return _inv_slot_at(local) if Rect2(Vector2.ZERO, PANEL_SIZE).has_point(local) else -2



func pack_slot_point(slot: int) -> Vector2:
	if slot >= 0 and inv_panel != null and inv_panel.is_visible_in_tree():
		var at: = Vector2((PANEL_SIZE.x - SLOT.x * 4) / 2.0, 6.0) + SLOT * Vector2(slot % 4 + 0.5, slot / 4 + 0.5)
		return inv_panel.get_global_transform() * at
	return panel_position() + PANEL_SIZE * US.s * 0.5


func _inv_slot_at(local: Vector2) -> int:
	var origin: = Vector2((PANEL_SIZE.x - SLOT.x * 4) / 2.0, 6.0)
	var rel: = local - origin
	if rel.x < 0 or rel.y < 0:
		return -1
	var col: = int(rel.x / SLOT.x)
	var row: = int(rel.y / SLOT.y)
	if col > 3 or row > 6:
		return -1
	return row * 4 + col



func pad_snap_rects() -> Array:
	var out: Array = []
	if inv_panel != null and inv_panel.is_visible_in_tree():
		var t: = inv_panel.get_global_transform_with_canvas()
		var origin: = Vector2((PANEL_SIZE.x - SLOT.x * 4) / 2.0, 6.0)
		for i in 28:
			out.append({"rect": t * Rect2(origin + Vector2(i % 4, floori(i / 4.0)) * SLOT, SLOT)})
	if eq_panel != null and eq_panel.is_visible_in_tree():
		var t: = eq_panel.get_global_transform_with_canvas()
		for slot in WORN_LAYOUT:
			out.append({"rect": t * Rect2(WORN_LAYOUT[slot], Vector2(36, 36))})
		if worn_icons.has(WING_SLOT):
			out.append({"rect": t * Rect2(WING_AT, Vector2(36, 36))})
	return out


func _worn_slot_at(local: Vector2) -> int:
	for slot in WORN_LAYOUT:
		if Rect2(WORN_LAYOUT[slot], Vector2(36, 36)).has_point(local):
			return slot
	if worn_icons.has(WING_SLOT) and Rect2(WING_AT, Vector2(36, 36)).has_point(local):
		return WING_SLOT
	return -1


func _on_panel_input(event: InputEvent, is_inventory: bool) -> void :
	if view_only or Engine.get_meta("ui_unlocked", false):
		return
	if is_inventory and _press_slot >= 0:

		if event is InputEventMouseMotion:
			_drag_motion(event.position)
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_drag_release(event.position)
			return
	if not (event is InputEventMouseButton and event.pressed):
		return
	var left: bool = event.button_index == MOUSE_BUTTON_LEFT
	var right: bool = event.button_index == MOUSE_BUTTON_RIGHT
	if not (left or right):
		return
	close_menu()
	if is_inventory:
		var slot: = _inv_slot_at(event.position)
		if slot < 0 or inv_items[slot][0] <= 0:
			return
		var id: int = inv_items[slot][0]
		if ge_open and not left:
			_open_menu([["Offer", item_name(id), func(): ge_offer.emit(slot)], ["Examine", item_name(id), func(): examine.emit(_examine_text(id))]])
			return
		if price_open:
			if left:
				_press_slot = slot
				_press_pos = event.position
				preload("res://anti_drag.gd").press()
				_dragging = false
			else:
				var pn: = item_name(id)
				_open_menu([["Add", pn, func(): price_add.emit(slot, 1)], ["Add-5", pn, func(): price_add.emit(slot, 5)], 
					["Add-10", pn, func(): price_add.emit(slot, 10)], ["Add-X", pn, func(): price_add.emit(slot, -1)], 
					["Add-All", pn, func(): price_add.emit(slot, 0)]])
			return
		if left and (shop_open or trade_open or bank_open or ge_open):
			_press_slot = slot
			_press_pos = event.position
			preload("res://anti_drag.gd").press()
			_dragging = false
			return
		if shop_open:
			shop_sell.emit(slot, left)
			return
		if trade_open:
			if left:
				trade_offer.emit(slot, 1)
			else:
				var tn: = item_name(id)
				_open_menu([["Offer", tn, func(): trade_offer.emit(slot, 1)], ["Offer-5", tn, func(): trade_offer.emit(slot, 5)], 
					["Offer-10", tn, func(): trade_offer.emit(slot, 10)], ["Offer-X", tn, func(): trade_offer.emit(slot, -1)], 
					["Offer-All", tn, func(): trade_offer.emit(slot, 0)]])
			return
		if bank_open:
			if left:
				bank_deposit.emit(slot, -99)
			else:
				_open_menu(_bank_inventory_options(slot, id))
			return
		if right:
			_open_menu(_swap_options(id) if Input.is_key_pressed(KEY_SHIFT) else _inventory_options(slot, id))
		else:
			_press_slot = slot
			_press_pos = event.position
			preload("res://anti_drag.gd").press()
			_dragging = false
	else:
		if cosmetic_view:
			var cslot: = _worn_slot_at(event.position)
			if cslot < 0 or not cos_items.has(cslot):
				return
			var cid: int = int(cos_items[cslot])
			if right:
				var cmenu: = [["Remove", "", func(): cos_remove.emit(cslot)], ["Examine", item_name(cid), func(): examine.emit(_examine_text(cid))]]
				if cslot == 0:
					cmenu.insert(1, _head_option())
				_open_menu(cmenu)
			else:
				cos_remove.emit(cslot)
			return
		if quiver_shown and Rect2(QUIVER_AT, Vector2(36, 36)).has_point(event.position):

			var qheld: int = int(quiver_item[0])
			if right:
				var qmenu: = [["Fill", "Dizana's quiver", func(): remove_worn.emit(15)]]
				if qheld > 0:
					qmenu = [["Remove", menu_name(qheld), func(): remove_worn.emit(14)], ["Swap", menu_name(qheld), func(): remove_worn.emit(15)], 
						["Examine", menu_name(qheld), func(): examine.emit(_examine_text(qheld))]]
				_open_menu(qmenu)
			else:
				remove_worn.emit(14 if qheld > 0 else 15)
			return
		var slot: = _worn_slot_at(event.position)
		if right and slot == 0 and worn_at(0)[0] <= 0 and cos_items.has(0):
			_open_menu([_head_option()])
			return
		if slot < 0 or worn_at(slot)[0] <= 0:
			return
		var id: int = worn_at(slot)[0]
		if right:
			_open_menu(_worn_options(slot, id))
		else:
			remove_worn.emit(slot)




func _head_option() -> Array:
	return ["Show headgear" if hide_head else "Hide headgear", "", func(): hide_head_asked.emit( not hide_head)]



func _worn_options(slot: int, id: int) -> Array:
	var worn_menu: = [["Remove", "", func(): remove_worn.emit(slot)], 
		["Examine", menu_name(id), func(): examine.emit(_examine_text(id, int(worn_at(slot)[1])))]]
	if can_skin(id):
		worn_menu.push_front(["Skin", menu_name(id), func(): skin_asked.emit(slot, true)])
	if slot == 0:
		worn_menu.insert(1, _head_option())
	var wm = meta.get(id)
	if id in [11283, 11284]:
		worn_menu.push_front(["Check", item_name(id), func(): worn_option.emit(slot, 2 if id == 11283 else 1)])
		if id == 11283:
			worn_menu.push_front(["Activate", item_name(id), func(): worn_option.emit(slot, 1)])
	if id == 21633 or id == 21634:
		var first: = 2 if id == 21633 else 1
		worn_menu.push_front(["Recharge", item_name(id), func(): worn_option.emit(slot, first + 1)])
		worn_menu.push_front(["Check", item_name(id), func(): worn_option.emit(slot, first)])
		if id == 21633:
			worn_menu.push_front(["Operate", item_name(id), func(): worn_option.emit(slot, 1)])
	if id == 22986:
		worn_menu.push_front(["Uncharge", item_name(id), func(): worn_option.emit(slot, 3)])
		worn_menu.push_front(["Activity", item_name(id), func(): worn_option.emit(slot, 2)])
		worn_menu.push_front(["Check", item_name(id), func(): worn_option.emit(slot, 1)])
	if id >= 13117 and id <= 13120:
		worn_menu.push_front(["Recharge Prayer", item_name(id), func(): worn_option.emit(slot, 1)])
	if id in [25459, 25461, 25463, 25465, 25467, 25469, 25470, 25471, 25472, 25473]:
		worn_menu.push_front(["Empty", item_name(id), func(): worn_option.emit(slot, 4)])
		worn_menu.push_front(["Close" if id >= 25469 else "Open", item_name(id), func(): worn_option.emit(slot, 3)])
		worn_menu.push_front(["Configure", item_name(id), func(): worn_option.emit(slot, 2)])
		worn_menu.push_front(["Fill", item_name(id), func(): worn_option.emit(slot, 1)])
	if id >= 13125 and id <= 13128:
		worn_menu.push_front(["Energy", item_name(id), func(): worn_option.emit(slot, 2)])
	if id in CAPE_BOOST_IDS:
		worn_menu.push_front(["Boost", item_name(id), func(): worn_option.emit(slot, 1)])
	if id == 22711:
		worn_menu.push_front(["Collections Overview", item_name(id), func(): worn_option.emit(slot, 2)])
		worn_menu.push_front(["Collection Log", item_name(id), func(): worn_option.emit(slot, 1)])
	if id in [13280, 13342]:
		worn_menu.push_front(["Features", item_name(id), func(): worn_option.emit(slot, 7)])
	if id == 33249:
		worn_menu.push_front(["Inspect", item_name(id), func(): worn_rub.emit(slot)])
	if id == 33251:
		worn_menu.push_front(["Toggle-Freeze", item_name(id), func(): worn_rub.emit(slot)])
	if wm != null and wm.has("i") and "Rub" in wm["i"]:
		worn_menu.push_front(["Rub", item_name(id), func(): worn_rub.emit(slot)])
	if id in CORRUPTED or (wm != null and wm.has("i") and "Check" in wm["i"] and not "Rub" in wm["i"]):
		worn_menu.push_front(["Check", item_name(id), func(): worn_rub.emit(slot)])
	if wm != null and wm.has("i") and "Toggle-activity" in wm["i"]:
		worn_menu.push_front(["Toggle-activity", item_name(id), func(): worn_option.emit(slot, 2)])
	if wm != null and wm.has("i") and "Kourend Woodland" in wm["i"]:
		worn_menu.push_front(["Teleport", item_name(id), func(): worn_rub.emit(slot)])
	if id in [26914, 26990, 26992, 26994]:
		worn_menu.push_front(["Teleport", item_name(id), func(): worn_option.emit(slot, 1)])
	if id in [25926, 25928, 25930, 25932, 25934, 25936, 27550, 27552]:
		if id >= 25932:
			worn_menu.push_front(["Mor Ul Rek", item_name(id), func(): worn_option.emit(slot, 2)])
		worn_menu.push_front(["Trollheim", item_name(id), func(): worn_option.emit(slot, 1)])
	return worn_menu



func _left_click(slot: int) -> void :
	var id: int = inv_items[slot][0]
	if id <= 0:
		return
	if price_open:
		price_add.emit(slot, 1)
		return
	if ge_open:
		ge_offer.emit(slot)
		return
	if shop_open:
		shop_sell.emit(slot, true)
		return
	if trade_open:
		trade_offer.emit(slot, 1)
		return
	if bank_open:
		bank_deposit.emit(slot, -99)
		return
	if use_on_item.is_valid() and use_on_item.call(slot):
		return
	if (shift_drops or hub_drops) and Input.is_key_pressed(KEY_SHIFT) and not (running_now.is_valid() and running_now.call()):
		_drop_or_destroy(slot, id)
		return
	var swapped: = swapped_option(id)
	if swapped == "Use":
		use_armed.emit(slot)
		return
	if swapped != "":
		use_item.emit(slot, option_index(id, swapped))
		return

	var op: = first_option_index(id)
	if op > 0:
		use_item.emit(slot, op)
	else:
		use_armed.emit(slot)


func _drag_motion(local: Vector2) -> void :
	if not _dragging:
		if local.distance_to(_press_pos) < 6.0 or preload("res://anti_drag.gd").holds(bank_open):
			return
		_cancel_drag()
		_dragging = true
		_drag_slot = _press_slot
		_drag_icon = TextureRect.new()
		_drag_icon.texture = (inv_icons[_press_slot] as TextureRect).texture
		_drag_icon.modulate = Color(1, 1, 1, 0.85)
		_drag_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_drag_icon.z_index = 10
		inv_panel.add_child(_drag_icon)
		(inv_icons[_press_slot] as TextureRect).modulate = Color(1, 1, 1, 0.3)
	_drag_icon.position = local - (_drag_icon.texture.get_size() if _drag_icon.texture != null else Vector2(32, 32)) * 0.5


func _drag_release(local: Vector2) -> void :
	var slot: = _press_slot
	_press_slot = -1
	if not _dragging:
		if _inv_slot_at(local) == slot and not preload("res://anti_drag.gd").release_is_drag(bank_open):
			_left_click(slot)
		return
	_cancel_drag()
	var target: = _inv_slot_at(local)
	if target < 0:
		var at: = inv_panel.get_global_transform() * local
		dragged_out.emit(int(inv_items[slot][0]), at)
		_drop_at(slot, int(inv_items[slot][0]), at)
		return
	if target == slot:
		return
	_swap_local(slot, target)
	swap_slots.emit(slot, target)




func _drop_at(slot: int, id: int, at: Vector2) -> void :
	if bank_open or shop_open or trade_open or ge_open or price_open:
		return
	if id <= 0 or pack_slot_under(at) != -2 or not over_world.is_valid() or not over_world.call(at):
		return
	_drop_or_destroy(slot, id)




func _cancel_drag() -> void :
	_dragging = false
	if _drag_icon != null:
		_drag_icon.queue_free()
		_drag_icon = null
	if _drag_slot >= 0 and _drag_slot < inv_icons.size():
		(inv_icons[_drag_slot] as TextureRect).modulate = Color(1, 1, 1, 1)
	_drag_slot = -1



func _swap_local(a: int, b: int) -> void :
	var items: Array = inv_items[a]
	inv_items[a] = inv_items[b]
	inv_items[b] = items
	var raw: Array = []
	for i in 28:
		raw.append(inv_items[i][0])
		raw.append(inv_items[i][1])
	on_inv({"items": raw})



func test_drag(from_slot: int, to_slot: int) -> void :
	var origin: = Vector2((PANEL_SIZE.x - SLOT.x * 4) / 2.0, 6.0)
	var centre_a: = origin + Vector2((from_slot % 4) * SLOT.x, (from_slot / 4) * SLOT.y) + SLOT * 0.5
	var centre_b: = origin + Vector2((to_slot % 4) * SLOT.x, (to_slot / 4) * SLOT.y) + SLOT * 0.5
	var xf: = inv_panel.get_global_transform()
	var down: = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = xf * centre_a
	down.global_position = down.position
	Input.parse_input_event(down)
	for step in 8:
		var mv: = InputEventMouseMotion.new()
		mv.position = xf * centre_a.lerp(centre_b, float(step + 1) / 8.0)
		mv.global_position = mv.position
		Input.parse_input_event(mv)
	var up: = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = xf * centre_b
	up.global_position = up.position
	Input.parse_input_event(up)


func _examine_text(id: int, qty: = 1) -> String:
	last_examined = [id, qty]
	var m = meta.get(id)
	if m != null and m.has("x"):
		return str(m["x"])
	return "It's a %s." % item_name(id).to_lower()




func _undroppable(id: int) -> bool:
	var m = meta.get(id)
	if m == null or not m.has("i"):
		return false
	var opts: Array = m["i"]
	return opts.size() >= 5 and opts[4] != null and str(opts[4]) == "Destroy"


func _drop_or_destroy(slot: int, id: int) -> void :
	if id in NO_DROP:
		return
	if _undroppable(id):
		destroy_asked.emit(slot, item_name(id))
	else:
		use_item.emit(slot, 6)


func _bank_inventory_options(slot: int, id: int) -> Array:
	var nm: = item_name(id)
	var opts: = [["Deposit-1", nm, func(): bank_deposit.emit(slot, 1)], ["Deposit-5", nm, func(): bank_deposit.emit(slot, 5)], 
		["Deposit-10", nm, func(): bank_deposit.emit(slot, 10)], ["Deposit-X", nm, func(): bank_deposit.emit(slot, -1)], 
		["Deposit-All", nm, func(): bank_deposit.emit(slot, 0)]]
	if storage_bags.has(str(id)):
		opts.push_front(["Empty contents", nm, func(): use_item.emit(slot, 8)])
	if id == 11941 or id == 22586:
		opts.push_front(["View", nm, func(): use_item.emit(slot, 2)])
	var bank_meta = meta.get(id)
	if id in [30795, 30798] and bank_meta != null:
		for action in ["Check", "Empty"]:
			var barrel_op: int = (bank_meta.get("i", []) as Array).find(action) + 1
			if barrel_op > 0:
				opts.push_front([action, nm, func(): use_item.emit(slot, barrel_op)])
	if bank_meta != null and bank_meta.has("i") and "Uncharge" in bank_meta["i"]:
		var uncharge_op: int = bank_meta["i"].find("Uncharge") + 1
		opts.push_front(["Uncharge", nm, func(): use_item.emit(slot, uncharge_op)])
	return opts


func _inventory_options(slot: int, id: int) -> Array:
	var out: = []
	var name: = menu_name(id)
	var m = meta.get(id)
	var opts: Array = m["i"] if m != null and m.has("i") else [null, null, null, null, null]
	var undroppable: = _undroppable(id)
	var guarded: = skin_guarded(id)
	for k in opts.size():
		if opts[k] != null and str(opts[k]) != "Drop":
			var op: = k + 1
			if undroppable and op == 5:
				out.append(["Destroy", name, func(): destroy_asked.emit(slot, name)])
			else:
				out.append([str(opts[k]), name, func(): use_item.emit(slot, op)])
	if id in CORRUPTED and not "Check" in opts:
		out.append(["Check", name, func(): use_item.emit(slot, 8)])
	if can_skin(id):
		out.append(["Skin", name, func(): skin_asked.emit(slot, false)])
	out.append(["Use", name, func(): use_armed.emit(slot)])
	if m != null and int(m.get("w", -1)) in COS_SLOTS and not m.has("skk"):
		out.append(["Cosmetic", name, func(): cos_equip.emit(slot)])
	if not undroppable and not guarded:
		out.append(["Drop", name, func(): use_item.emit(slot, 6)])
	out.append(["Examine", name, func(): examine.emit(_examine_text(id, int(inv_items[slot][1]) if slot < inv_items.size() else 1))])
	var swapped: = swapped_option(id)
	if swapped != "":
		for k in out.size():
			if str(out[k][0]) == swapped:
				out.push_front(out.pop_at(k))
				break
	return out




const SWAP_FILE: = "user://item_swaps.cfg"
var _swaps: = {}
var _swaps_loaded: = false
var _charge_re: = RegEx.create_from_string("\\s*\\(t?\\d*\\)$")




func _swap_key(id: int) -> String:
	return "n:" + _charge_re.sub(item_name(id), "").strip_edges().to_lower()


func _load_swaps() -> void :
	if _swaps_loaded:
		return
	_swaps_loaded = true
	var cf: = ConfigFile.new()
	if cf.load(SWAP_FILE) == OK and cf.has_section("swaps"):
		for k in cf.get_section_keys("swaps"):
			_swaps[k] = str(cf.get_value("swaps", k))


func _save_swaps() -> void :
	var cf: = ConfigFile.new()
	for k in _swaps:
		cf.set_value("swaps", k, _swaps[k])
	cf.save(SWAP_FILE)



func option_index(id: int, option: String) -> int:
	if option == "Drop":
		return 6
	var m = meta.get(id)
	if m == null or not m.has("i"):
		return 0
	return (m["i"] as Array).find(option) + 1



func swapped_option(id: int) -> String:
	_load_swaps()
	var key: = _swap_key(id)
	if not _swaps.has(key) and _swaps.has(str(id)):
		_swaps[key] = _swaps[str(id)]
		_swaps.erase(str(id))
		_save_swaps()
	var o: = str(_swaps.get(key, ""))
	if o == "":
		return ""
	if o == "Use":
		return o
	if o == "Drop":
		return "" if _undroppable(id) or skin_guarded(id) else o
	return o if option_index(id, o) > 0 else ""



func _swap_options(id: int) -> Array:
	_load_swaps()
	var name: = item_name(id)
	var out: = []
	var m = meta.get(id)
	var names: = []
	if m != null and m.has("i"):
		for o in m["i"]:
			if o != null and str(o) != "Drop" and not names.has(str(o)):
				names.append(str(o))
	if not names.has("Use"):
		names.append("Use")
	if not _undroppable(id) and not skin_guarded(id):
		names.append("Drop")
	var current: = swapped_option(id)
	for o in names:
		var chosen: = str(o)
		out.append(["Left-click: " + chosen + (" (set)" if chosen == current else ""), name, func():
			_swaps[_swap_key(id)] = chosen
			_swaps.erase(str(id))
			_save_swaps()])
	if current != "":
		out.append(["Reset left-click", name, func():
			_swaps.erase(_swap_key(id))
			_swaps.erase(str(id))
			_save_swaps()])
	if extras != null and preload("res://mods.gd").on(extras.side, "mod_inventory_tags"):
		out.append(extras.menu_entry(id, name))
	return out




const MENU_ROW: = 15.0
const MENU_BODY: = Color("5d5447")
const MENU_TARGET: = Color("ff9040")
var menu_hover: = -1

func _build_menu() -> void :
	menu_catcher = Control.new()
	menu_catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_catcher.visible = false
	menu_catcher.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			close_menu())


	var menu_layer: = CanvasLayer.new()
	menu_layer.layer = 64
	add_child(menu_layer)
	menu_layer.add_child(menu_catcher)
	menu = Control.new()
	menu.add_to_group("pad_modal")
	menu.scale = Vector2(US.s, US.s)
	menu.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	menu.visible = false
	menu.z_index = 90
	menu_catcher.z_index = 89
	menu_layer.add_child(menu)


func close_menu() -> void :
	if menu == null:
		return
	menu.visible = false
	menu_catcher.visible = false
	for c in menu.get_children():
		c.queue_free()



func _open_menu(options: Array) -> void :
	close_menu()
	options = options.duplicate()
	options.append(["Cancel", "", func(): pass])
	last_menu = options
	var font: = _font("b12")
	var width: = font.get_string_size("Choose Option", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	for o in options:
		var line: String = o[0] + (" " + UiStyle.untag(o[1]) if o[1] != "" else "")
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	width = ceilf(width) + 8.0
	var height: = MENU_ROW * options.size() + 22.0
	menu_hover = -1
	var canvas: = Control.new()
	canvas.size = Vector2(width, height)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect( func(): _draw_menu(canvas, options, width, height))
	menu.add_child(canvas)
	for i in options.size():
		var row: = Control.new()
		row.position = Vector2(0, 18.0 + MENU_ROW * i)
		row.size = Vector2(width, MENU_ROW)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		var cb: Callable = options[i][2]
		row.mouse_entered.connect( func():
			menu_hover = i
			canvas.queue_redraw())
		row.mouse_exited.connect( func():
			if menu_hover == i:
				menu_hover = -1
				canvas.queue_redraw())
		row.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				close_menu()
				cb.call())
		menu.add_child(row)
	menu.size = Vector2(width, height)
	var vp: = get_viewport_rect().size
	var k: = US.s
	if OS.has_feature("android"):
		for f in [2.0, 1.5]:
			if height * US.s * f <= vp.y - 8.0:
				k = US.s * f
				break
	menu.scale = Vector2(k, k)
	var mp: = get_viewport().get_mouse_position() - Vector2(width * k * 0.5, 8)
	mp.x = clampf(mp.x, 4.0, vp.x - width * k - 4.0)
	mp.y = clampf(mp.y, 4.0, vp.y - height * k - 4.0)
	menu.position = mp
	menu.visible = true
	menu_catcher.visible = true


func _draw_menu(c: Control, options: Array, width: float, height: float) -> void :
	var font: = _font("b12")
	var look: Array = preload("res://polished_ui.gd").menu_colours(MENU_BODY)
	c.draw_rect(Rect2(0, 0, width, height), look[0])
	c.draw_rect(Rect2(1, 1, width - 2, 16), look[1])
	c.draw_rect(Rect2(1.5, 18.5, width - 3, height - 20), BLACK, false, 1.0)
	c.draw_string(font, Vector2(3, 14), "Choose Option", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MENU_BODY)
	for i in options.size():
		var at: = Vector2(3, 31.0 + MENU_ROW * i)
		var verb: String = options[i][0] + " "
		_menu_text(c, font, at, verb, Color(1, 1, 0) if i == menu_hover else WHITE)
		_menu_text(c, font, at + Vector2(font.get_string_size(verb, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 0), UiStyle.untag(options[i][1]), 
			UiStyle.tag_colour(options[i][1], MENU_TARGET))


func _menu_text(c: Control, font: Font, at: Vector2, text: String, col: Color) -> void :
	c.draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BLACK)
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)


func _process(_delta: float) -> void :
	var moving: bool = Engine.get_meta("ui_unlocked", false)
	var filter: = Control.MOUSE_FILTER_IGNORE if moving else Control.MOUSE_FILTER_STOP
	if inv_panel.mouse_filter != filter:
		inv_panel.mouse_filter = filter
		eq_panel.mouse_filter = filter
	if _drag_icon != null and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_cancel_drag()
		_press_slot = -1
	var shown: = inv_panel.visible or eq_panel.visible
	if not shown or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or menu.visible:
		tooltip.visible = false
		return
	var text: = ""
	var stat_lines: = []
	var hover_id: = -1
	if loot_panel.visible:
		if loot_supply_mode:
			var sp: = loot_panel.get_local_mouse_position()
			for c in loot_cells:
				if (c[0] as Rect2).has_point(sp):
					text = "Withdraw-1 %s" % item_name(int(c[1]))
					break
		elif loot_bank_mode:
			var lp: = loot_panel.get_local_mouse_position()
			for c in loot_cells:
				if (c[0] as Rect2).has_point(lp):
					text = "Deposit-1 %s" % item_name(int(c[1]))
					if item_stats != null:
						stat_lines = item_stats.lines(int(c[1]), false, worn_items)
					break
			if text == "" and Rect2(6, 3, 24, 21).has_point(lp):
				text = "Deposit all"
	elif inv_panel.visible:
		var slot: = _inv_slot_at(inv_panel.get_local_mouse_position())
		if slot >= 0 and inv_items[slot][0] > 0:
			var id: int = inv_items[slot][0]
			var opt: = swapped_option(id)
			if opt == "":
				opt = first_option(id)
			if armed_slot >= 0 and armed_slot != slot and inv_items[armed_slot][0] > 0:
				text = "Use %s -> %s" % [item_name(int(inv_items[armed_slot][0])), item_name(id)]
			else:
				text = "%s %s" % [opt if opt != "" else "Use", item_name(id)]
				hover_id = id
			if inv_items[slot][1] > 1:
				text += " x %s" % _fmt(inv_items[slot][1])
			if item_stats != null:
				stat_lines = item_stats.lines(id, false, worn_items)
			if prices != null:
				stat_lines = stat_lines + prices.tooltip_lines(id, int(inv_items[slot][1]), true)
			if pouch != null:
				stat_lines = stat_lines + pouch.tooltip_lines(id)
			if thieving != null:
				stat_lines = stat_lines + thieving.tooltip_lines(id, int(inv_items[slot][1]))
			if bank_memory != null:
				stat_lines = stat_lines + bank_memory.tooltip_lines(id)
	elif eq_panel.visible and cosmetic_view:
		var cs: = _worn_slot_at(eq_panel.get_local_mouse_position())
		if cs >= 0:
			text = ("Remove " + item_name(int(cos_items[cs]))) if cos_items.has(cs) else ("Cosmetic " + String(WORN_NAMES[cs]).to_lower() if cs in COS_SLOTS else String(WORN_NAMES[cs]))
		elif COS_BUTTON.has_point(eq_panel.get_local_mouse_position()):
			text = "Show what you wear"
		elif EYE_BUTTON.has_point(eq_panel.get_local_mouse_position()):
			text = _eye_tip()
	elif eq_panel.visible:
		var slot: = _worn_slot_at(eq_panel.get_local_mouse_position())
		if slot >= 0:
			if worn_at(slot)[0] > 0:
				text = item_name(worn_at(slot)[0]) if view_only else "Remove " + item_name(worn_at(slot)[0])
				hover_id = int(worn_at(slot)[0])
				if item_stats != null and slot != WING_SLOT:
					stat_lines = item_stats.lines(int(worn_items[slot][0]), true, worn_items)
			else:
				text = String(WORN_NAMES[slot])
		elif not view_only:
			var at: = eq_panel.get_local_mouse_position()
			if COS_BUTTON.has_point(at):
				text = "Cosmetics tab: gear drawn over what you wear"
			elif EYE_BUTTON.has_point(at):
				text = _eye_tip()
			for b in EQ_BUTTONS:
				if Rect2(Vector2(b[0], EQ_BUTTON_Y), EQ_BUTTON_SIZE).has_point(at):
					text = b[2]
	if text == "":
		tooltip.visible = false
		return
	tooltip_label.text = text
	tooltip_label.label_settings.font_color = name_colour(hover_id, WHITE)
	_show_stat_lines(stat_lines)
	tooltip.reset_size()
	tooltip.position = _tooltip_position(get_viewport().get_mouse_position(), tooltip.get_combined_minimum_size() * tooltip.scale)
	tooltip.visible = true




func _tooltip_position(mouse: Vector2, box: Vector2) -> Vector2:
	var vp: = get_viewport_rect().size
	var p: = mouse + Vector2( - box.x - 8, 14)
	if p.x < 4.0:
		p.x = mouse.x + 16.0
	if p.y + box.y > vp.y - 4.0:
		p.y = mouse.y - box.y - 8.0
	p.x = clampf(p.x, 4.0, maxf(4.0, vp.x - box.x - 4.0))
	p.y = clampf(p.y, 4.0, maxf(4.0, vp.y - box.y - 4.0))
	return p



func _show_stat_lines(lines: Array) -> void :
	if lines == tooltip_lines:
		return
	tooltip_lines = lines
	while tooltip_rows.size() < lines.size():
		var row: = _label("", "p12", WHITE)
		tooltip_box.add_child(row)
		tooltip_rows.append(row)
	for i in tooltip_rows.size():
		var row: Label = tooltip_rows[i]
		row.visible = i < lines.size()
		if i < lines.size():
			row.text = lines[i][0]
			row.label_settings.font_color = lines[i][1]


static func _fmt(n: int) -> String:
	var s: = str(n)
	var out: = ""
	var c: = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return out

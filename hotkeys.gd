extends Node









signal changed

const PATH: = "user://hotkeys.json"
const TYPES: = ["gear", "spell", "pray", "spec", "quick", "loadout", "cmd"]
const TYPE_NAMES: = ["Gear set / weapon switch", "Spell", "Prayer", "Special attack", "Eat / drink", "PvP build (all gear + pack)", "Server command"]

const QUICK: = [["Eat food", 385], ["Prayer potion", 2434], ["Super restore", 3024], ["Saradomin brew", 6685], ["Ranging potion", 2444], ["Super combat", 12695], 
	["Karambwan (combo food)", 3144], ["Combo eat: food + karambwan", 3144]]

const BUILDS: = [
	["LMS Pure", [6109, 21793, 12002, 9243, 4675, 6107, 3842, 6108, 7458, 3105, 11773]], 
	["LMS Zerker", [3751, 21793, 1704, 9243, 4151, 2503, 8850, 1079, 7462, 3105, 11773]], 
	["Obby mauler", [11128, 544, 542, 2491, 3105, 6568, 6528]], 
	["Granite mauler", [1169, 1725, 544, 2497, 2491, 3105, 6570, 4153]], 
	["Range tank", [4732, 6585, 4736, 4738, 7462, 4131, 2414, 9185, 3842, 9244]], 
	["Hybrid", [4089, 1704, 4091, 1079, 7462, 4097, 2414, 4675, 3842]], 
	["Tribrid", [4708, 6585, 4712, 4738, 7462, 4097, 2412, 4675, 6889]], 
	["Dharok", [4716, 6585, 4720, 4722, 7462, 11840, 6570, 4718]], 
	["LMS Max/Med", [10828, 21793, 1704, 21932, 4151, 4736, 12954, 4751, 7462, 31088, 11773]], 
]

const PRESETS: = [
	["LMS Pure: mage (all it wears)", "Mage", [6109, 21793, 12002, 9243, 4675, 6107, 3842, 6108, 7458, 3105, 11773]], 
	["LMS Pure: melee (dragon scimitar, chaps, glory)", "Melee", [4587, 2497, 1704]], 
	["LMS Pure: range (rune crossbow, diamond bolts, chaps, glory)", "Range", [9185, 9243, 2497, 1704]], 
	["LMS Pure: back to mage (ancient staff, book, robes, occult)", "Mage", [4675, 3842, 6107, 6108, 12002]], 
	["LMS Zerker: melee (all it wears)", "Melee", [3751, 21793, 1704, 9243, 4151, 2503, 8850, 1079, 7462, 3105, 11773]], 
	["LMS Zerker: range (rune crossbow, diamond bolts, spirit shield)", "Range", [9185, 9243, 12829]], 
	["LMS Zerker: mage (Ahrim's staff, spirit shield, mystic)", "Mage", [4710, 12829, 4091, 4093]], 
	["LMS Zerker: back to melee (whip, defender, d'hide, rune legs)", "Melee", [4151, 8850, 2503, 1079]], 
	["LMS Max: melee (all it wears)", "Melee", [10828, 21793, 1704, 21932, 4151, 4736, 12954, 4751, 7462, 31088, 11773]], 
	["LMS Max: range (dragon crossbow, opal bolts, spirit shield)", "Range", [21902, 21932, 12829]], 
	["LMS Max: mage (staff of the dead, spirit shield, Ahrim's)", "Mage", [11791, 12829, 4712, 4714]], 
	["LMS Max: back to melee (whip, defender, Karil's, Torag's)", "Melee", [4151, 12954, 4736, 4751]], 
	["Heavy ballista and dragon javelins (45+ Defence)", "Ballista", [19481, 19484]], 
	["Light ballista and dragon javelins", "Ballista", [19478, 19484]], 
	["Eclipse atlatl and atlatl darts", "Atlatl", [29000, 28991]], 
	["Special: dragon claws", "Claws", [13652]], 
	["Obby mauler: all gear", "Obby", [11128, 544, 542, 2491, 3105, 6568, 6528]], 
	["Granite mauler: all gear", "Mauler", [1169, 1725, 544, 2497, 2491, 3105, 6570, 4153]], 
	["Range tank: all gear", "Range", [4732, 6585, 4736, 4738, 7462, 4131, 2414, 9185, 3842, 9244]], 
	["Hybrid: mage gear", "Mage", [4089, 1704, 4091, 1079, 7462, 4097, 2414, 4675, 3842]], 
	["Hybrid: melee switch (whip, defender, rune body)", "Melee", [4151, 12954, 1127]], 
	["Tribrid: mage gear", "Mage", [4708, 6585, 4712, 4738, 7462, 4097, 2412, 4675, 6889]], 
	["Tribrid: melee switch (whip, defender)", "Melee", [4151, 12954]], 
	["Tribrid: range switch (crossbow, bolts, Karil's top)", "Range", [9185, 9244, 4736]], 
	["Dharok: all gear", "Dharok", [4716, 6585, 4720, 4722, 7462, 11840, 6570, 4718]], 
	["Dharok: whip and defender", "Whip", [4151, 12954]], 
	["Dragon scimitar and book", "Scim", [4587, 3842]], 
	["Magic shortbow and arrows", "Bow", [861, 892]], 
	["Special: Armadyl godsword", "AGS", [11802]], 
	["Special: dragon dagger", "DDS", [5698]], 
	["Special: granite maul", "Maul", [4153]], 
]
const WIELD_OP: = 2

var net: Node
var items_ui: Node
var hud: CanvasLayer
var player: Node
var side: Node
var bindings: Array = []
var show_bar: = true
const BAR_OFF: = true


var fight_style: = ""

const MODERN_DEFAULT: = [{"key": KEY_1, "type": "quick", "items": [], "n": 0, "text": "", "name": "Eat"}, 
	{"key": KEY_2, "type": "quick", "items": [], "n": 7, "text": "", "name": "Combo eat", "short": "Combo"}, 
	{"key": KEY_3, "type": "quick", "items": [], "n": 3, "text": "", "name": "Brew"}, 
	{"key": KEY_4, "type": "quick", "items": [], "n": 2, "text": "", "name": "Restore"}, 
	{"key": KEY_5, "type": "pray", "items": [], "n": 12, "text": "", "name": "Protect from Magic", "short": "Magic"}, 
	{"key": KEY_6, "type": "pray", "items": [], "n": 13, "text": "", "name": "Protect from Missiles", "short": "Range"}, 
	{"key": KEY_7, "type": "pray", "items": [], "n": 14, "text": "", "name": "Protect from Melee", "short": "Melee"}, 
	{"key": KEY_8, "type": "spec", "items": [], "n": 0, "text": "", "name": "Special attack", "short": "Spec"}]
var _bar: PanelContainer
var _flash: = {}


func setup(p_net: Node, p_items: Node, p_hud: CanvasLayer) -> void :
	net = p_net
	items_ui = p_items
	hud = p_hud
	load_bindings()
	_rebuild_bar()


func load_bindings() -> void :
	bindings.clear()
	if not FileAccess.file_exists(PATH):
		return
	var f: = FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	show_bar = bool(data.get("bar", true))
	for b in data.get("bindings", []):
		if typeof(b) == TYPE_DICTIONARY:
			var items: Array = []
			for id in b.get("items", []):
				items.append(int(id))
			bindings.append({"key": int(b.get("key", 0)), "type": str(b.get("type", "gear")), "items": items, "n": int(b.get("n", 0)), 
				"text": str(b.get("text", "")), "name": str(b.get("name", ""))})


func save_bindings() -> void :
	var f: = FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"bar": show_bar, "bindings": bindings}, "  "))
	_rebuild_bar()
	changed.emit()


func add_binding(type: = "gear") -> int:
	bindings.append({"key": 0, "type": type, "items": [], "n": 0, "text": "", "name": ""})
	save_bindings()
	return bindings.size() - 1


func remove_binding(i: int) -> void :
	if i >= 0 and i < bindings.size():
		bindings.remove_at(i)
		save_bindings()



static func key_name(code: int) -> String:
	if code == 0:
		return ""
	if code < 0:
		return {MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5", MOUSE_BUTTON_MIDDLE: "Middle"}.get( - code, "Mouse %d" % - code)
	return OS.get_keycode_string(code)



func describe(b: Dictionary) -> String:
	if str(b.get("name", "")) != "":
		return str(b["name"])
	match str(b["type"]):
		"gear":
			var names: Array = []
			for id in b["items"]:
				names.append(items_ui.item_name(int(id)) if items_ui != null else str(id))
			return ", ".join(names) if not names.is_empty() else "(no items yet)"
		"spell":
			var spells: Array = preload("res://side_panels.gd").SPELLS
			return str(spells[clampi(int(b["n"]), 0, spells.size() - 1)][1])
		"pray":
			var prayers: Array = preload("res://side_panels.gd").PRAYERS
			return str(prayers[clampi(int(b["n"]), 0, prayers.size() - 1)][0])
		"spec":
			return "Special attack"
		"quick":
			return str(QUICK[clampi(int(b["n"]), 0, QUICK.size() - 1)][0])
		"loadout":
			return "Become " + str(BUILDS[clampi(int(b["n"]), 0, BUILDS.size() - 1)][0])
		"cmd":
			return str(b["text"])
	return ""


func _input(event: InputEvent) -> void :
	var code: = 0
	if event is InputEventKey and event.pressed and not event.echo:
		code = event.keycode
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
		code = - event.button_index
	var live: = _live()
	if code == 0 or live.is_empty():
		return
	if (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):
		return
	var hit: = false
	for i in live.size():
		if fight_style == "classic" and str(live[i]["type"]) != "spec":
			continue
		if int(live[i]["key"]) == code:
			run(i)
			hit = true
	if hit:
		get_viewport().set_input_as_handled()


func run(i: int) -> void :
	var live: = _live()
	if i < 0 or i >= live.size() or net == null:
		return
	var b: Dictionary = live[i]
	_flash[i] = 0.25
	match str(b["type"]):
		"gear":
			_wear(b["items"])
		"spell":
			net.send_line("spell %d" % int(b["n"]))
		"pray":
			net.send_line("pray %d" % int(b["n"]))
		"spec":
			if player != null:
				player.use_special()
			else:
				net.send_line("spec")
		"quick":
			net.send_line("quick %d" % int(b["n"]))
		"loadout":
			net.send_line("pvpkit %d 0" % int(b["n"]))
		"cmd":
			if str(b["text"]).strip_edges() != "":
				net.send_line(str(b["text"]).strip_edges())



func _wear(ids: Array) -> void :
	if items_ui == null:
		return
	var worn: = {}
	for w in items_ui.worn_items:
		worn[int(w[0])] = true
	var used: = {}
	for raw in ids:
		var id: = int(raw)
		if worn.has(id):
			continue
		for slot in items_ui.inv_items.size():
			if int(items_ui.inv_items[slot][0]) == id and not used.has(slot):
				used[slot] = true
				net.send_line("inv %d %d" % [slot, WIELD_OP])
				break



func _live() -> Array:
	if fight_style == "modern" and not bindings.any( func(b): return int(b["key"]) != 0):
		return MODERN_DEFAULT
	return bindings



func set_fight_style(st: String) -> void :
	if st == fight_style:
		return
	fight_style = st
	_rebuild_bar()



func worn_now(weapon_only: bool) -> Array:
	var out: Array = []
	if items_ui == null:
		return out
	for slot in items_ui.worn_items.size():
		var id: = int(items_ui.worn_items[slot][0])
		if id > 0 and ( not weapon_only or slot == 3 or slot == 5):
			out.append(id)
	return out







const US: = preload("res://ui_scale.gd")
const Polished: = preload("res://polished_ui.gd")
const UiFont: = preload("res://ui_font.gd")
const SLOT: = 42
const TRAY_FILL: = Color(0.075, 0.08, 0.095, 0.66)
const SLOT_FILL: = Color(0.15, 0.16, 0.18, 0.88)
const SLOT_EDGE: = Color(0.3, 0.31, 0.34, 0.95)
const SLOT_PRESSED: = Color(0.42, 0.33, 0.12, 0.95)
const GOLD: = Color(0.95, 0.71, 0.24)

var _cells: Array = []
var _sprites: = {}


func _sprite(sprite_name: String) -> Texture2D:
	if not _sprites.has(sprite_name):
		var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % sprite_name)
		_sprites[sprite_name] = ImageTexture.create_from_image(Image.load_from_file(path)) if FileAccess.file_exists(path) else null
	return _sprites[sprite_name]



func _icon(b: Dictionary) -> Texture2D:
	match str(b["type"]):
		"gear":
			if not (b["items"] as Array).is_empty() and items_ui != null:
				return items_ui.icon_for(_bar_item(b["items"]), 1)
		"spell":
			return side.spell_texture(int(b["n"])) if side != null else null
		"pray":
			return _sprite(preload("res://side_panels.gd").prayer_sprite(int(b["n"]), true))
		"spec":
			return _sprite("orb_icon_4")
		"quick":
			if items_ui != null:
				return items_ui.icon_for(int(QUICK[clampi(int(b["n"]), 0, QUICK.size() - 1)][1]), 1)
		"loadout":
			if items_ui != null:
				return items_ui.icon_for(_bar_item(BUILDS[clampi(int(b["n"]), 0, BUILDS.size() - 1)][1]), 1)
	return null



static func key_short(code: int) -> String:
	if code < 0:
		return {MOUSE_BUTTON_XBUTTON1: "M4", MOUSE_BUTTON_XBUTTON2: "M5", MOUSE_BUTTON_MIDDLE: "M3"}.get( - code, "M%d" % - code)
	return OS.get_keycode_string(code).left(3)


func _rebuild_bar() -> void :
	if hud == null:
		return
	if _bar != null:
		_bar.queue_free()
		_bar = null
	_cells.clear()
	if not show_bar or (BAR_OFF and fight_style != "modern"):
		return
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var live: = _live()
	for i in live.size():
		var b: Dictionary = live[i]
		if int(b["key"]) == 0:
			continue
		var col: = VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var slot: = Panel.new()
		slot.custom_minimum_size = Vector2(SLOT, SLOT)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb: = StyleBoxFlat.new()
		sb.bg_color = SLOT_FILL
		sb.border_color = SLOT_EDGE
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(5)
		sb.anti_aliasing_size = 0.6
		slot.add_theme_stylebox_override("panel", sb)
		slot.set_meta("glass_skip", true)
		var tex: = _icon(b)
		if tex != null:
			var icon: = TextureRect.new()
			icon.texture = tex
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon.offset_left = 4
			icon.offset_top = 7
			icon.offset_right = -3
			icon.offset_bottom = -3
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(icon)
		var key: = Label.new()
		key.text = key_short(int(b["key"]))
		key.add_theme_font_override("font", UiFont.get_font("b12"))
		key.add_theme_color_override("font_color", Color.WHITE)
		key.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		key.add_theme_constant_override("shadow_offset_x", 1)
		key.add_theme_constant_override("shadow_offset_y", 1)
		key.position = Vector2(4, 0)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(key)
		col.add_child(slot)
		var label: = Label.new()
		label.text = _short_name(b)
		label.add_theme_font_override("font", UiFont.get_font("p12"))
		label.add_theme_color_override("font_color", Color(0.93, 0.93, 0.93))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.custom_minimum_size = Vector2(SLOT + 4, 0)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(label)
		row.add_child(col)
		_cells.append({"index": i, "style": sb})
	if _cells.is_empty():
		row.free()
		return
	_bar = PanelContainer.new()
	var tray: = StyleBoxFlat.new()
	tray.bg_color = TRAY_FILL
	tray.set_corner_radius_all(8)
	tray.content_margin_left = 8
	tray.content_margin_right = 8
	tray.content_margin_top = 7
	tray.content_margin_bottom = 5
	tray.anti_aliasing_size = 0.6
	_bar.add_theme_stylebox_override("panel", tray)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(row)
	hud.add_child(_bar)
	_bar.resized.connect(_place_bar)
	_place_bar()



func _place_bar() -> void :
	if _bar == null:
		return
	var vp: = preload("res://tabs.gd").game_view(get_viewport().get_visible_rect().size)
	_bar.scale = Vector2(US.s, US.s)
	_bar.position = preload("res://ui_layout.gd").pos("hotbar", bar_home(vp), bar_size(), vp)


func has_bar() -> bool:
	return _bar != null


func bar_size() -> Vector2:
	return _bar.size * US.s if _bar != null else Vector2.ZERO


func bar_home(vp: Vector2) -> Vector2:
	var sz: = bar_size()
	return Vector2((vp.x - sz.x) * 0.5, vp.y - sz.y - 42.0 * US.s)



func _short_name(b: Dictionary) -> String:
	if str(b.get("short", "")) != "":
		return str(b["short"])
	if str(b.get("name", "")) != "":
		return str(b["name"])
	match str(b["type"]):
		"gear":
			if (b["items"] as Array).is_empty() or items_ui == null:
				return "Gear"
			var words: = str(items_ui.item_name(_bar_item(b["items"]))).get_slice("(", 0).strip_edges().split(" ")
			return words[words.size() - 1].capitalize()
		"spell":
			var sw: = describe(b).split(" ")
			return sw[sw.size() - 1]
		"pray":
			var pw: = describe(b).split(" ")
			return pw[pw.size() - 1]
		"spec":
			return "Spec"
		"quick":
			return ["Eat", "Prayer", "Restore", "Brew", "Ranging", "Combat", "Karamb", "Combo"][clampi(int(b["n"]), 0, 7)]
		"loadout":
			return str(BUILDS[clampi(int(b["n"]), 0, BUILDS.size() - 1)][0]).split(" ")[0]
	return describe(b).left(7)



func _bar_item(ids: Array) -> int:
	for raw in ids:
		var m: Dictionary = items_ui.meta.get(int(raw), {})
		if int(m.get("w", -1)) == 3:
			return int(raw)
	return int(ids[0])



func _active(b: Dictionary) -> bool:
	match str(b["type"]):
		"gear":
			if items_ui == null or (b["items"] as Array).is_empty():
				return false
			var worn: = {}
			for w in items_ui.worn_items:
				worn[int(w[0])] = true
			for id in b["items"]:
				if not worn.has(int(id)):
					return false
			return true
		"spec":
			return player != null and bool(player.spec_armed)
		"spell":
			return side != null and int(side.selected_spell) == int(b["n"])
		"pray":
			return side != null and side.prayer_active.has(int(b["n"]))
	return false


func _process(delta: float) -> void :
	if _bar == null:
		return
	if not is_equal_approx(_bar.scale.x, US.s) or Engine.get_process_frames() % 30 == 0:
		_place_bar()
	for cell in _cells:
		var i: int = cell["index"]
		var live: = _live()
		if i >= live.size():
			continue
		var sb: StyleBoxFlat = cell["style"]
		var left: = float(_flash.get(i, 0.0))
		if left > 0.0:
			left -= delta
			if left <= 0.0:
				_flash.erase(i)
			else:
				_flash[i] = left
		var on: = _active(live[i])
		sb.bg_color = SLOT_PRESSED if left > 0.0 else Polished.see_through(SLOT_FILL)
		sb.border_color = GOLD if on else SLOT_EDGE
		sb.set_border_width_all(2 if on else 1)



func demo() -> void :
	bindings.clear()
	var sample: = [[KEY_1, [4151], "Melee"], [KEY_2, [861], "Range"], [KEY_3, [4675], "Mage"], [KEY_4, [1127], "Tank"], [KEY_5, [11802], "Spec"]]
	for sm in sample:
		bindings.append({"key": sm[0], "type": "gear", "items": sm[1], "n": 0, "text": "", "name": sm[2]})
	_rebuild_bar()

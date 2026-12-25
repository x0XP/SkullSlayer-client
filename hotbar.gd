extends Control





const UiStyle: = preload("res://ui_style.gd")
const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const Binds: = preload("res://binds.gd")
const Polished: = preload("res://polished_ui.gd")
const PadBinds: = preload("res://pad_binds.gd")
const PadGlyph: = preload("res://pad_glyph.gd")
const SLOT: = 40.0
const GAP: = 3.0
const PAD: = 5.0

var main: Node3D
var enabled: = false
var slots: Array = []
var _drag: = {}
var _tray: PanelContainer
var _rows: VBoxContainer
var _back: Control
var _hold: Control
var _flowed: = ""
var _ignoring: = false


var _pad_held: = false
var _pad_tab: PadGlyph
var _all_shown: = false
var _cells: Array = []
var _flash: = {}



const GHOST: = 0.67
const HINT: = "Drag items, spells or prayers here"
var _ghost: = false
var _hint: PanelContainer
var _set_box: VBoxContainer
var _set_label: Label
var _keys_line: Label
var _close: TextureButton


func setup(p_main: Node3D) -> void :
	main = p_main
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 10:
		slots.append({})
	main.items_ui.dragged_out.connect(_dropped)
	_build()
	set_process(true)


func set_enabled(on: bool) -> void :
	enabled = on
	_refresh_slots()



func layout_columns() -> int:
	var st: Dictionary = main.side.settings
	match int(st.get("hotbar_layout", 0)):
		1:
			return 1
		2:
			return clampi(int(st.get("hotbar_cols", 4)) + 1, 1, 10)
	return 10



func layout_capacity() -> int:
	var st: Dictionary = main.side.settings
	if int(st.get("hotbar_layout", 0)) != 2:
		return 10
	return clampi(layout_columns() * clampi(int(st.get("hotbar_rows", 1)) + 1, 1, 10), 1, 10)


func apply_layout() -> void :
	if _rows != null:
		_flowed = ""
		_refresh_slots()
		_refresh_slots()



func toggle() -> void :
	var side = main.side
	side.settings["hotbar"] = not enabled
	side._save_settings()
	side.setting_changed.emit("hotbar", not enabled)


const EMOTE_BASE: = 3500000
const BEST_FOOD: = 4000000
const FOOD_RED: = Color("421e17")
const FOOD_RED_ACTIVE: = Color("5d2d1d")

var _food: = {}
var _best_food: = 0
var _best_heal: = 0
var _food_enabled: = true


func _use_best_food() -> bool:
	return main.side == null or bool(main.side.settings.get("mod_best_food", true))



func _active_slot(i: int) -> Dictionary:
	var slot: Dictionary = slots[i]
	if slot.get("type") == "food" and not _use_best_food():
		return {}
	return slot



static func encode(s: Dictionary) -> int:
	match str(s.get("type", "")):
		"item":
			return int(s["id"])
		"spell":
			return 1000000 + int(s["n"])
		"pray":
			return 2000000 + int(s["n"])
		"spec":
			return 3000000
		"emote":
			return EMOTE_BASE + int(s["n"])
		"food":
			return BEST_FOOD
	return 0


static func decode(v: int) -> Dictionary:
	if v == BEST_FOOD:
		return {"type": "food"}
	if v >= EMOTE_BASE:
		return {"type": "emote", "n": v - EMOTE_BASE}
	if v >= 3000000:
		return {"type": "spec", "n": 0}
	if v >= 2000000:
		return {"type": "pray", "n": v - 2000000}
	if v >= 1000000:
		return {"type": "spell", "n": v - 1000000}
	return {"type": "item", "id": v} if v > 0 else {}



func on_saved(msg: Dictionary) -> void :
	var ids: Array = msg.get("slots", [])
	for i in mini(10, ids.size()):
		slots[i] = decode(int(ids[i]))
	_store_set()
	_refresh_slots()


const SETS: = 5


func _set_index() -> int:
	return clampi(int(main.side.settings.get("hotbar_set", 0)), 0, SETS - 1)


func _sets() -> Array:
	var st: Dictionary = main.side.settings
	var all: Array = st.get("hotbar_sets", [])
	while all.size() < SETS:
		all.append([])
	st["hotbar_sets"] = all
	return all



func _store_set() -> void :
	var row: Array = []
	for s in slots:
		row.append(encode(s))
	_sets()[_set_index()] = row



func switch_set(step: int) -> void :
	if not enabled or not _drag.is_empty():
		return
	_store_set()
	var to: = posmod(_set_index() + step, SETS)
	var row: Array = _sets()[to]
	main.side.settings["hotbar_set"] = to
	for i in 10:
		var v: = int(row[i]) if i < row.size() else 0
		slots[i] = decode(v)
		main.net.send_line("hotbar %d %d" % [i, v])
	main.side._save_settings()
	_refresh_slots()
	if _set_label != null:
		_set_label.text = str(to + 1)



func on_inventory(msg: Dictionary) -> void :
	_food.clear()
	_best_food = 0
	_best_heal = 0
	var items: Array = msg.get("items", [])
	var healing: Array = msg.get("food", [])
	for i in mini(items.size() / 2, healing.size()):
		var heal: = int(healing[i])
		if heal <= 0:
			continue
		var id: = int(items[i * 2])
		_food[id] = int(_food.get(id, 0)) + int(items[i * 2 + 1])
		if heal > _best_heal:
			_best_food = id
			_best_heal = heal



func _save(i: int) -> void :
	main.net.send_line("hotbar %d %d" % [i, encode(slots[i])])
	_store_set()
	main.side._save_settings()
	_refresh_slots()




func _refresh_slots() -> void :
	var any: = false
	var room: = layout_capacity() if main.side != null else 10
	for i in _cells.size():
		var blank: bool = i < 3 and main.side != null and _set_index() > 0
		var show: bool = (_all_shown or blank or not _active_slot(i).is_empty()) and i < room
		(_cells[i]["panel"] as Control).visible = show
		any = any or show
	_flow()
	_ghost = not any
	if _tray != null:
		_tray.visible = enabled and any
		_tray.call_deferred("reset_size")
	if _hint != null:
		_hint.visible = enabled and _ghost
		_close.visible = enabled and _ghost
		if _set_box != null:
			_set_box.visible = enabled
			_set_label.text = str(_set_index() + 1)
		place.call_deferred()



func _flow() -> void :
	if _rows == null:
		return
	var shown: Array = []
	for i in _cells.size():
		if (_cells[i]["panel"] as Control).visible:
			shown.append(i)
	var cols: = layout_columns()
	var sig: = "%s|%d" % [shown, cols]
	if sig == _flowed:
		return
	_flowed = sig
	for i in _cells.size():
		var panel: = _cells[i]["panel"] as Control
		if panel.get_parent() != null:
			panel.get_parent().remove_child(panel)
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var row: HBoxContainer = null
	for n in shown.size():
		if n % cols == 0:
			row = HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", int(GAP))
			_rows.add_child(row)
		row.add_child(_cells[shown[n]]["panel"])
	for i in _cells.size():
		if not shown.has(i):
			_hold.add_child(_cells[i]["panel"])



func begin_drag(payload: Dictionary, from: = -1) -> void :
	if not enabled or payload.is_empty() or not _drag.is_empty():
		return
	var icon: = TextureRect.new()
	icon.texture = _picture(payload)
	icon.modulate = Color(1, 1, 1, 0.85)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.z_index = 20
	main.hud_layer.add_child(icon)
	_drag = {"slot": payload, "icon": icon, "from": from}
	_move_drag(get_viewport().get_mouse_position())


func _move_drag(at: Vector2) -> void :
	var icon: = _drag["icon"] as TextureRect
	icon.position = at - (icon.texture.get_size() * 0.5 if icon.texture != null else Vector2(16, 16))


func _input(event: InputEvent) -> void :
	if _drag.is_empty():
		return
	if event is InputEventMouseMotion:
		_move_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var from: int = _drag["from"]
		var target: = -1
		for i in _cells.size():
			if (_cells[i]["panel"] as Control).is_visible_in_tree() and (_cells[i]["panel"] as Control).get_global_rect().has_point(event.position):
				target = i
				break
		if from < 0:
			if target >= 0:
				slots[target] = _drag["slot"]
				_save(target)
		elif target < 0:
			slots[from] = {}
			_save(from)
		elif target != from:
			slots[from] = _active_slot(target)
			slots[target] = _drag["slot"]
			_save(from)
			_save(target)
		(_drag["icon"] as Control).queue_free()
		_drag = {}



func _picture(s: Dictionary) -> Texture2D:
	match str(s.get("type", "")):
		"item":
			return main.items_ui.icon_for(int(s["id"]), 1)
		"spell":
			return main.side.spell_texture(int(s["n"]))
		"pray":
			return main.side._prayer_texture(int(s["n"]), true)
		"food":
			return main.items_ui.icon_for(_best_food, 1) if _best_food > 0 else null
		"spec":
			return main.hotkeys._sprite("orb_icon_4")
		"emote":
			return main.side._sprite("emote_%d" % int(s["n"]))
	return null


class HotbarCell extends Panel:
	func _make_custom_tooltip(for_text: String) -> Object:
		var tip: = PanelContainer.new()
		tip.add_theme_stylebox_override("panel", Polished.box(false, true, false, true))
		var lines: = VBoxContainer.new()
		tip.add_child(lines)
		var rows: = for_text.split("\n")
		lines.add_child(UiStyle.label(rows[0], "label", UiStyle.GOLD, US.s))
		for row in rows.slice(1):
			lines.add_child(UiStyle.label(row, "caption", UiStyle.HEAD, US.s))
		return tip


func _build() -> void :
	_tray = PanelContainer.new()
	var tray: = StyleBoxEmpty.new()
	tray.content_margin_left = PAD
	tray.content_margin_right = PAD
	tray.content_margin_top = PAD
	tray.content_margin_bottom = PAD
	_tray.add_theme_stylebox_override("panel", tray)
	_tray.visible = enabled
	_back = Control.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(_back_draw)
	_tray.add_child(_back)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", int(GAP))
	_rows.sort_children.connect(_back_later)
	_rows.resized.connect(_back_later)
	_tray.sort_children.connect(_back_later)
	_tray.add_child(_rows)
	_hold = Control.new()
	_hold.visible = false
	add_child(_hold)
	for i in 10:
		var panel: = HotbarCell.new()
		panel.custom_minimum_size = Vector2(SLOT, SLOT)
		var sb: = StyleBoxFlat.new()
		sb.bg_color = UiStyle.BG_SLOT
		sb.border_color = UiStyle.EDGE_STONE
		sb.set_border_width_all(1)
		panel.add_theme_stylebox_override("panel", sb)
		panel.set_meta("glass_skip", true)
		panel.gui_input.connect(_slot_input.bind(i))
		var icon: = TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		panel.add_child(icon)
		var key: = Label.new()
		key.text = Binds.key_name("hotbar_%d" % (i + 1))
		key.position = Vector2(3, 0)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_style_label(key, UiStyle.GOLD)
		panel.add_child(key)
		var count: = Label.new()
		count.position = Vector2(3, SLOT - 15)
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_style_label(count, UiStyle.HEAD)
		panel.add_child(count)
		var food_mark: = Label.new()
		food_mark.text = "F"
		food_mark.position = Vector2(SLOT - 10, SLOT - 15)
		food_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_style_label(food_mark, UiStyle.GOLD)
		food_mark.hide()
		panel.add_child(food_mark)
		var glyph: = PadGlyph.new()
		glyph.hide()
		panel.add_child(glyph)
		_hold.add_child(panel)
		_cells.append({"panel": panel, "icon": icon, "count": count, "food_mark": food_mark, "style": sb, "glyph": glyph})
	main.hud_layer.add_child(_tray)
	_tray.resized.connect(place)
	_pad_tab = PadGlyph.new()
	_pad_tab.hide()
	main.hud_layer.add_child(_pad_tab)
	_build_ghost()
	_build_set_arrows()
	_refresh_slots()
	place()



func _build_set_arrows() -> void :
	_set_box = VBoxContainer.new()
	_set_box.add_theme_constant_override("separation", 0)
	_set_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_set_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var win: = preload("res://osrs_window.gd")
	var up: = TextureButton.new()
	up.texture_normal = win.sprite("scrollbar_v2_0")
	up.tooltip_text = "Next hotbar preset"
	up.focus_mode = Control.FOCUS_NONE
	up.pressed.connect(switch_set.bind(1))
	_set_box.add_child(up)
	_set_label = Label.new()
	_set_label.text = str(_set_index() + 1)
	_set_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_set_label, UiStyle.GOLD)
	_set_box.add_child(_set_label)
	var down: = TextureButton.new()
	down.texture_normal = win.sprite("scrollbar_v2_1")
	down.tooltip_text = "Previous hotbar preset"
	down.focus_mode = Control.FOCUS_NONE
	down.pressed.connect(switch_set.bind(-1))
	_set_box.add_child(down)
	main.hud_layer.add_child(_set_box)



func _back_later() -> void :
	_back.queue_redraw()
	_back_redraw_deferred.call_deferred()


func _back_redraw_deferred() -> void :
	if _back != null:
		_back.queue_redraw()



func _back_draw() -> void :
	var boxes: Array = []
	var to_back: = _back.get_global_transform().affine_inverse()
	for row in _rows.get_children():
		if row.get_child_count() == 0:
			continue
		var first: = row.get_child(0) as Control
		var last: = row.get_child(row.get_child_count() - 1) as Control
		var a: Vector2 = to_back * first.get_global_transform().origin
		var b: Vector2 = to_back * (last.get_global_transform() * last.size)
		boxes.append(Rect2(a, b - a).grow(PAD))
	for b in boxes:
		_back.draw_rect(b, UiStyle.EDGE_GOLD if _pad_held else UiStyle.EDGE_STONE)
	for b in boxes:
		_back.draw_rect((b as Rect2).grow(-2.0), UiStyle.BG_WINDOW)


func _build_ghost() -> void :
	_hint = PanelContainer.new()
	var plate: = StyleBoxFlat.new()
	plate.bg_color = Color(UiStyle.BG_WINDOW, GHOST)
	plate.border_color = Color(UiStyle.EDGE_STONE, GHOST)
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(2)
	plate.content_margin_left = PAD
	plate.content_margin_right = PAD + 10.0
	plate.content_margin_top = PAD
	plate.content_margin_bottom = PAD
	_hint.add_theme_stylebox_override("panel", plate)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(row)
	var slot: = PanelContainer.new()
	slot.custom_minimum_size = Vector2(SLOT, SLOT)
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(UiStyle.BG_SLOT, 0.8)
	sb.border_color = UiStyle.EDGE_GOLD
	sb.set_border_width_all(1)
	slot.add_theme_stylebox_override("panel", sb)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slot)
	var hand: = TextureRect.new()
	hand.texture = preload("res://osrs_window.gd").sprite("options_icons_44")
	hand.custom_minimum_size = Vector2(28, 28)
	hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hand.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(hand)
	var lines: = VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 1)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	var words: = Label.new()
	words.text = HINT
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(words, UiStyle.TEXT)
	lines.add_child(words)
	_keys_line = Label.new()
	_keys_line.text = _keys_text()
	_keys_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_keys_line, UiStyle.MUTED)
	lines.add_child(_keys_line)
	_hint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main.hud_layer.add_child(_hint)
	_close = TextureButton.new()
	_close.texture_normal = preload("res://osrs_window.gd").sprite("ge_cancel_0")
	_close.texture_hover = preload("res://osrs_window.gd").sprite("ge_cancel_1")
	_close.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_close.tooltip_text = "Hide the hotbar (Settings > Show hotbar)"
	_close.focus_mode = Control.FOCUS_NONE
	_close.pressed.connect( func():
		if enabled:
			toggle())
	main.hud_layer.add_child(_close)
	_hint.resized.connect(place)


func _keys_text() -> String:
	return "for the hotbar keys %s to %s" % [Binds.key_name("hotbar_1"), Binds.key_name("hotbar_10")]


static func _style_label(l: Label, col: Color) -> void :
	l.add_theme_font_override("font", UiFont.get_font("p12"))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)



func place(vp: = Vector2.ZERO) -> void :
	if _tray == null:
		return
	if vp == Vector2.ZERO:
		vp = preload("res://tabs.gd").game_view(get_viewport().get_visible_rect().size)
	var at: Vector2 = preload("res://ui_layout.gd").pos("hotbar_slots", home(vp), size_px(), vp)
	_tray.scale = Vector2(US.s, US.s)
	if _hint != null and _ghost:
		_hint.scale = Vector2(US.s, US.s)
		_hint.position = at
		_close.scale = Vector2(US.s, US.s)
		_close.position = at + Vector2(size_px().x - 14.0 * US.s, -6.0 * US.s)
	else:
		_tray.position = at
	if _set_box != null:
		_set_box.visible = enabled
		_set_box.scale = Vector2(US.s, US.s)
		var sz: = size_px()
		_set_box.position = at + Vector2(sz.x + (14.0 if _ghost else 3.0) * US.s, (sz.y - _set_box.size.y * US.s) * 0.5)



func _place_pad_tab(ps: int) -> void :
	var hold: = PadBinds.layer_button() if PadBinds.pad_in_use else ""
	_pad_tab.visible = hold != "" and _tray.visible
	if not _pad_tab.visible:
		return
	_pad_tab.show_button(hold, ps)
	_pad_tab.scale = Vector2(US.s, US.s)
	var tray: = Rect2(_tray.position, size_px())
	_pad_tab.position = Vector2(tray.position.x - (_pad_tab.size.x + 3.0) * US.s, tray.get_center().y - _pad_tab.size.y * 0.5 * US.s)
	_pad_tab.modulate.a = 1.0 if _pad_held else 0.75



func size_px() -> Vector2:
	if _hint != null and _ghost:
		return _hint.size * US.s
	return _tray.size * US.s if _tray != null else Vector2.ZERO


func home(vp: Vector2) -> Vector2:
	var sz: = size_px()
	return Vector2((vp.x - sz.x) * 0.5, vp.y - sz.y - 96.0 * US.s)


func showing() -> bool:
	return _tray != null and enabled



func _dropped(id: int, at: Vector2) -> void :
	if not enabled or id <= 0:
		return
	for i in _cells.size():
		if (_cells[i]["panel"] as Control).is_visible_in_tree() and (_cells[i]["panel"] as Control).get_global_rect().has_point(at):
			if _food.has(id) and _use_best_food() and not Input.is_physical_key_pressed(KEY_SHIFT):
				if not slots.has({"type": "food"}) or slots[i].get("type") == "food":
					slots[i] = {"type": "food"}
					_save(i)
					return
			slots[i] = {"type": "item", "id": id}
			_save(i)
			return


var _press: = -1
var _press_at: = Vector2.ZERO


func _slot_input(event: InputEvent, i: int) -> void :
	if _active_slot(i).is_empty():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		slots[i] = {}
		_save(i)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = i
			_press_at = event.global_position
		elif _press == i:
			_press = -1
			run(i)
	elif event is InputEventMouseMotion and _press == i and not slots[i].is_empty() and (event.global_position - _press_at).length() > 6.0:
		_press = -1
		begin_drag(slots[i], i)


func _unhandled_input(event: InputEvent) -> void :
	if not (event.is_pressed() and not (event is InputEventKey and event.echo)):
		return
	if Binds.is_event(event, "hotbar"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not enabled or (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit):
		return


	var mod: bool = event is InputEventKey and (event.ctrl_pressed or event.alt_pressed or event.meta_pressed)
	for i in 10:
		var act: = "hotbar_%d" % (i + 1)
		if Binds.is_event(event, act) and ( not mod or Binds.alt(act) == Binds.chord_of(event)):
			run(i)
			get_viewport().set_input_as_handled()
			return




func _family(id: int) -> String:
	var n: String = main.items_ui.item_name(id)
	var open: = n.rfind("(")
	if open > 0 and n.ends_with(")") and n.substr(open + 1, n.length() - open - 2).is_valid_int():
		return n.substr(0, open)
	return ""



func _in_pack(id: int) -> Array:
	var fam: = _family(id)
	var out: Array = []
	for s in main.items_ui.inv_items.size():
		var held: = int(main.items_ui.inv_items[s][0])
		if held > 0 and (held == id or (fam != "" and _family(held) == fam)):
			out.append(s)
	return out




func run(i: int) -> void :
	var s: Dictionary = _active_slot(i)
	var ui = main.items_ui
	if s.is_empty() or ui.bank_open or ui.shop_open or ui.trade_open or ui.price_open:
		return
	_flash[i] = 0.2
	match str(s["type"]):
		"spell":
			main.side.cast_spell(int(s["n"]))
		"pray":
			main.side._click_prayer(int(s["n"]))
		"spec":
			main.player.use_special()
		"emote":
			main.side.emote_requested.emit(int(s["n"]), false)
		"food":
			main.net.send_line("quick 8")
		"item":
			var id: = int(s["id"])
			var found: = _in_pack(id)
			if found.is_empty():
				return
			var pick: int = found[0]
			if _family(id) != "":
				for slot in found:
					if str(ui.item_name(int(ui.inv_items[slot][0]))) < str(ui.item_name(int(ui.inv_items[pick][0]))):
						pick = slot
			var op: int = ui.first_option_index(int(ui.inv_items[pick][0]))
			if op > 0:
				ui.use_item.emit(pick, op)




func holds(event: InputEvent, spell: int) -> bool:
	if not enabled or not (event is InputEventKey or event is InputEventMouseButton) or not event.is_pressed():
		return false
	if get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit:
		return false
	for i in _cells.size():
		if str(slots[i].get("type", "")) != "spell" or int(slots[i]["n"]) != spell:
			continue
		if event is InputEventKey and Binds.is_event(event, "hotbar_%d" % (i + 1)):
			return true
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and (_cells[i]["panel"] as Control).is_visible_in_tree() and (_cells[i]["panel"] as Control).get_global_rect().has_point(event.global_position):
			return true
	return false



func _on(s: Dictionary) -> bool:
	match str(s.get("type", "")):
		"pray":
			return main.side.prayer_active.has(int(s["n"]))
		"spell":
			return int(main.side.selected_spell) == int(s["n"]) or int(main.side.armed_util) == int(s["n"])
		"spec":
			return bool(main.player.spec_armed)
	return false


func _process(delta: float) -> void :
	if _tray == null or not enabled:
		return
	var unlocked: bool = main.ui_unlock != null and not main.ui_unlock.locked
	if unlocked != _ignoring:
		_ignoring = unlocked
		_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE if unlocked else Control.MOUSE_FILTER_STOP
		for c in _cells:
			(c["panel"] as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE if unlocked else Control.MOUSE_FILTER_STOP
	var dragging: bool = not _drag.is_empty() or main.items_ui._drag_icon != null
	var food_enabled: = _use_best_food()
	if dragging != _all_shown or food_enabled != _food_enabled:
		_food_enabled = food_enabled
		_all_shown = dragging
		_refresh_slots()
	if not is_equal_approx(_tray.scale.x, US.s) or Engine.get_process_frames() % 30 == 0:
		place()
		if _keys_line != null and _ghost:
			_keys_line.text = _keys_text()
	var held: bool = PadBinds.pad_in_use and PadBinds.layer_down
	if held != _pad_held:
		_pad_held = held
		_back.queue_redraw()
	var ps: = PadGlyph.style(int(main.side.settings.get("pad_prompts", 0))) if PadBinds.pad_in_use else 0
	_place_pad_tab(ps)
	var ui = main.items_ui
	for i in _cells.size():
		var cell: Dictionary = _cells[i]
		if Engine.get_process_frames() % 30 == 0:
			((cell["panel"] as Control).get_child(1) as Label).text = Binds.key_name("hotbar_%d" % (i + 1))
		var icon: = cell["icon"] as TextureRect
		var label: = cell["count"] as Label
		var s: Dictionary = _active_slot(i)
		var have: = 1
		var shown: Dictionary = s
		var smart: bool = s.get("type") == "food"
		var panel: = cell["panel"] as Control
		(cell["food_mark"] as Label).visible = smart
		label.text = ""
		if smart:
			have = int(_food.get(_best_food, 0))
			if have > 0:
				label.text = str(have)
				panel.tooltip_text = "Eat %s\nHeals %d HP · Best food" % [ui.item_name(_best_food), _best_heal]
			else:
				panel.tooltip_text = "Best food\nNo healing food in your inventory."
		else:
			panel.tooltip_text = ""
		if str(s.get("type", "")) == "item":
			var id: = int(s["id"])
			have = 0
			for slot in _in_pack(id):
				have += int(ui.inv_items[slot][1])
				shown = {"type": "item", "id": int(ui.inv_items[slot][0])}
			if have > 1:
				label.text = str(have)
		elif str(s.get("type", "")) == "spell":
			label.text = main.side.spell_mark(int(s["n"]))
		icon.texture = _picture(shown) if not s.is_empty() else null
		icon.modulate = Color(1, 1, 1, 1) if have > 0 else Color(1, 1, 1, 0.35)
		if not _drag.is_empty() and int(_drag["from"]) == i:
			icon.modulate = Color(1, 1, 1, 0.25)
		var left: = float(_flash.get(i, 0.0))
		if left > 0.0:
			_flash[i] = left - delta
		var sb: = cell["style"] as StyleBoxFlat
		sb.bg_color = UiStyle.BG_CARD_ON if left > 0.0 else Polished.see_through(UiStyle.BG_SLOT)
		var on: = _on(s)
		sb.border_color = UiStyle.EDGE_GOLD if left > 0.0 or on else UiStyle.EDGE_STONE
		sb.set_border_width_all(2 if on or smart else 1)
		if smart:
			sb.bg_color = FOOD_RED_ACTIVE if left > 0.0 else Polished.see_through(FOOD_RED)
			sb.border_color = UiStyle.EDGE_GOLD
		var glyph: PadGlyph = cell["glyph"]
		var button: = PadBinds.hotbar_button(i + 1) if held else ""
		glyph.visible = button != ""
		if button != "":
			glyph.show_button(button, ps)
			glyph.position = Vector2(SLOT - glyph.size.x - 2.0, 2.0)
			sb.border_color = UiStyle.EDGE_GOLD
		elif held:
			icon.modulate.a *= 0.35

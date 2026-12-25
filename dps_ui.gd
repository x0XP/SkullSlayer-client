extends Control
const W = preload("res://osrs_window.gd")
const P = preload("res://polished_ui.gd")
const U = preload("res://ui_style.gd")
const S = preload("res://ui_scale.gd")
const B = preload("res://asset_bundle.gd")
const GOLD = P.GOLD
const O = P.ORANGE
const T = Color.WHITE
const SIZE = Vector2(1064, 512)
var host: Control
const Mods = preload("res://mods.gd")
const Arena = preload("res://boss_arena_ui.gd")
const MOD = "mod_dps_calculator"
const STYLES = ["Stab", "Slash", "Crush"]
const METRICS = ["Damage per second", "Time to kill", "Accuracy", "Max hit", "Average damage", "Attack interval"]
const LETTERS = ["A", "B", "C"]
const PRAYERS = ["None", "Piety", "Rigour", "Augury"]
var main: Node
var bosses: Array = []
var target: Dictionary = {}
var setups: Array = [{}, {}, {}]
var active = 0
var other = 1
var count_slots = 2
var page = "Overview"
var serial = 0
var waiting = -1
var retry: Timer
var attempts = 0
var pending = ""
var in_flight = false
var problem = ""
var owned_only = false
var rank_dps = false
var spell_book = 0
var spell_sort = 0
var spell_page = 0
var preview_spell = -1
var trip = 5
var prices = {}
var supply_page = 0

var rows: GridContainer

func _ready():
	size = SIZE
	P.frame(self, SIZE, "DPS Calculator", close, 462, false)
	retry = Timer.new()
	retry.one_shot = true
	add_child(retry)
	retry.timeout.connect(_send)
	get_viewport().size_changed.connect(_layout)
	if main:
		main.net.disconnected.connect(_reset_session)
	hide()

func _reset_session():
	in_flight = false
	close()
	prices.clear()
	owned_only = false
	rank_dps = false
	setups = [{}, {}, {}]
	active = 0
	other = 1
	count_slots = 2
	bosses = []
	target = {}

func _layout():
	var extent = get_viewport_rect().size
	var factor = S.window(extent, SIZE, 20.0)
	scale = Vector2.ONE * factor
	W.place_draggable(self, ((extent - SIZE * factor) * 0.5).round())

func open():
	if not Mods.on(main.side, MOD):
		main.chat.add_message("Enable DPS Calculator in the Plugins sidebar.")
		return
	if visible: return
	_layout()
	show()
	main.keys.set_mouse_free(true)
	_page("Overview")

func _cancel_request():
	if in_flight:
		in_flight = false
		main.net.send_line("dps cancel")

func close():
	_cancel_request()
	hide()
	retry.stop()
	waiting = -1
	if is_instance_valid(host): host.queue_free()
	host = null

func on_setting(key: String, value: Variant):
	if key == MOD and not bool(value): close()

func _input(event: InputEvent):
	if visible and preload("res://binds.gd").is_menu(event):
		if page in ["Target", "Prayers", "Levels", "Duplicate", "Equipment", "Hits", "Spells", "Supplies"]: _page("Overview")
		else: close()
		get_viewport().set_input_as_handled()

func on_bosses(message: Dictionary):
	bosses = message.get("list", []).duplicate()
	bosses.sort_custom( func(a, b): return a.n.naturalnocasecmp_to(b.n) < 0)
	if visible and target.is_empty() and not bosses.is_empty():
		in_flight = false
		_page("Overview")

func _select(item):
	target = item
	for s in setups:
		if s: s.data = {}
	_page("Overview")

func _page(value):
	if page == "Spells" and value != "Spells":
		for setup in setups:
			if setup.has("original"):
				setup.data = setup.original
				setup.erase("original")
	page = value
	problem = ""
	if target.is_empty() and bosses.size():
		target = bosses[0]
		for b in bosses:
			if b.k == "vorkath": target = b
	_draw_page()

func _slot(i):
	if active != i:
		other = active
		active = i
	_page("Overview")

func _import(i):
	setups[i] = {"secondary": maxi(-1, int(main.items_ui.quiver_item[0])), "gear": main.items_ui.worn_items.duplicate(true), "source": -1, "options": [-1, -1, -1, -1, -1, -1], "data": {}}

func _duplicate(i):
	setups[i] = setups[active].duplicate(true)
	setups[i].source = active
	setups[i].data = {}
	count_slots = max(count_slots, i + 1)
	_slot(i)

func _change(index, value):
	var s = setups[active]
	s.options[index] = value
	s.data = {}
	_page("Overview")

func _send():
	if attempts >= 3:
		problem = "No response. Check the local server build, then retry."
		_draw_page()
		return
	attempts += 1
	in_flight = true
	main.net.send_line(pending)
	retry.start(15.0 if page == "Equipment" and rank_dps else 2.5)

func _request(i):
	waiting = i
	serial += 1
	pending = "dps list"
	if i >= 0:
		if not setups[i]: _import(i)
		var s = setups[i]
		pending = "dps %s %d %d %d" % [target.k, i, s.source, serial]
		for v in s.options: pending += " " + str(v)
		if s.has("changed") or page == "Spells" or s.has("spell"):
			var ids = []
			for slot in 14:
				var id = int(s.gear[slot][0]) if SLOT_NAMES.has(slot) and slot < s.gear.size() and s.gear[slot] else -1
				ids.append(str(id if id > 0 else -1))
			pending += " " + ",".join(ids) + " " + str(s.get("changed", 3))
		else: pending += " - -"
		pending += " %d %d %d" % [s.get("defLevel", -1), s.get("spell", -1), int(page == "Spells")]
		if s.get("secondary", -1) > 0: pending += " " + str(s.secondary)
	attempts = 0
	retry.start(0.33)

func on_result(msg: Dictionary):
	if msg.has("search"):
		if visible and page == "Equipment" and msg.search == serial: _matches(msg)
		return
	if not visible or waiting < 0 or msg.get("boss") != target.k: return
	if not msg.has("hits"):
		problem = "This server does not support the updated calculator yet."
	elif msg.id != serial or msg.slot != waiting: return
	else:
		in_flight = false
		while setups[waiting].gear.size() < 14: setups[waiting].gear.append([-1, 0])
		if page == "Spells" and setups[waiting].has("original"):
			var original = setups[waiting].original
			setups[waiting].erase("original")
			original.choices = msg.get("choices", [])
			setups[waiting].data = original
			_draw_page()
			return
		if msg.get("ids") is Array and msg.ids.size() == 14:
			for i in 14: setups[waiting].gear[i] = [int(msg.ids[i]), 1]
		if msg.get("dart", -1) > 0: setups[waiting].gear[13] = [int(msg.dart), 1]
		setups[waiting].data = msg
		setups[waiting].source = waiting
	_draw_page()

func put(c, x, y, w, h):
	host.add_child(c)
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	return c
func box(x, y, w, h, sel = false):
	var p = put(Panel.new(), x, y, w, h)
	p.add_theme_stylebox_override("panel", P.box(sel, true))
func line(x, y, w):
	var r = put(ColorRect.new(), x, y, w, 1)
	r.color = U.RULE
func txt(t, x, y, w, c = T, a = 1, kind = "b12", big = false):
	var h = 38 if big else 24
	var l = W.label(t, Rect2(x, y, w, h), c, kind)
	host.add_child(l)
	l.horizontal_alignment = a
	if big:
		l.label_settings.font = W.UiFont.get_scaled("b12")
		l.label_settings.font_size = 32
		l.label_settings.shadow_offset = Vector2(2, 2)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if scale.x < 1.0: l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
func btn(t, x, y, w, h, action: Callable, sel = false):
	var b = put(Button.new(), x, y, w, h)
	P.button(b, sel)
	txt(t, x + 2, y + (h - 24) / 2, w - 4, GOLD if sel else O)
	if sel: b.add_theme_color_override("font_color", GOLD)
	b.pressed.connect(action)
	return b
func icon(id, x, y, w = 36, h = 32):
	var texture
	if id is int:
		if id <= 0: return
		texture = main.items_ui.icon_for(id, 1)
	else:
		var im = B.image("res://assets/ui/" + id + ".png")
		if im: texture = ImageTexture.create_from_image(im)
	if not texture: return
	var r = put(TextureRect.new(), x, y, w, h)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.texture = texture
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE

func stage():
	var r = put(TextureRect.new(), 258, 119, 318, 194)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_model(r, target)

func _model(r, boss):
	var model = preload("res://character.gd").new()
	if not model.load_npc(int(boss.npc)):
		model.free()
		r.texture = preload("res://activity_art.gd").texture(boss.k)
		return
	var view = SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(r.size * 2)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	r.add_child(view)
	Arena._stage(view)
	var pivot = Node3D.new()
	view.add_child(pivot)
	pivot.add_child(model)
	var cam = view.get_node("cam")
	if boss.k == "vorkath":
		var aabb = AABB()
		for m in model.find_children("*", "MeshInstance3D", true, false):
			if not m.mesh: continue
			var a = m.mesh.get_aabb()
			var mat = m.mesh.surface_get_material(0)
			var rs = mat.get_shader_parameter("rs") if mat is ShaderMaterial else null
			if rs == null: rs = Vector3.ONE / 128.0
			a = AABB(Vector3(a.position.x, - a.end.y, a.position.z) * rs, a.size * rs)
			aabb = a if aabb.size == Vector3.ZERO else aabb.merge(a)
		var centre = aabb.get_center() + Vector3(0.22, -0.45, 0.15)
		cam.position = centre + Vector3(0.73, 0.56, 1).normalized() * aabb.size.length() * 0.97
		cam.look_at(centre, Vector3.UP)
	else:
		Arena._frame(model, cam, pivot, 2.35)
	r.texture = view.get_texture()

func _draw_page():
	_cancel_request()
	retry.stop()
	waiting = -1
	if is_instance_valid(host):
		remove_child(host)
		host.queue_free()
	host = Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(host)
	host.position = Vector2.ZERO
	host.size = SIZE
	for i in count_slots:
		var width = 104 if count_slots == 2 else 81
		btn("Loadout " + LETTERS[i], 14 + i * width, 41, width - 3, 30, _slot.bind(i), active == i)
	if count_slots == 2 and setups[active] and setups[active].data:
		btn("+", 222, 41, 29, 30, _duplicate.bind(2)).tooltip_text = "Copy this setup to C"
	btn("Import worn gear", 261, 41, 152, 30, func(): _import(active);_page("Overview")).tooltip_text = "Replace this setup with current equipment and levels"
	for i in 3:
		var title = ["Overview", "Compare", "Breakdown"][i]
		btn(title, 759 + i * 98, 41, 95, 30, _page.bind(title), page == title)
	if page == "Target" and not problem:
		_targets()
		return
	host.position.x = 230
	host.size.x = 834
	for control in host.get_children():
		if control is Control: control.position.x -= 230
	if setups[active] and setups[active].data:
		bonus_panel = put(Control.new(), -216, 80, 222, 374)
		bonus_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bonus_view()
	if setups[active] and setups[active].data and page != "Equipment":
		var d = setups[active].data
		if d.get("casting", false) and not d.get("powered", false):
			btn("Spells", 293, 41, 101, 30, _open_spells, page == "Spells")
		if d.style in ["Magic", "Ranged"] and d.has("supplies"):
			btn("Supplies", 398, 41, 111, 30, _open_supplies, page == "Supplies")
	if problem:
		txt(problem, 20, 210, 794, O)
		btn("Retry", 350, 253, 134, 30, _page.bind("Overview"))
		return
	if page == "Equipment":
		_equipment()
		return
	if target.is_empty():
		txt("Loading bosses...", 20, 212, 794, GOLD)
		_request(-1)
		return
	for i in ([active, other] if page == "Compare" else [active]):
		if not setups[i] or not setups[i].data:
			txt("Calculating loadout %s against %s..." % [LETTERS[i], target.n], 20, 210, 794, GOLD)
			_request(i)
			return
	if page in ["Compare", "Breakdown", "Hits"]:
		for i in ([active, other] if page == "Compare" else [active]):
			if setups[i].data.get("warning", "") != "":
				txt("Loadout " + LETTERS[i] + "   /   " + setups[i].data.warning, 25, 181, 784, O)
				btn("Edit loadout " + LETTERS[i], 315, 243, 204, 32, _slot.bind(i))
				return
	match page:
		"Spells": _spells(setups[active].data)
		"Supplies": _supplies(setups[active].data)
		"Hits": _hit_details(setups[active].data)
		"Overview": _overview(setups[active].data)
		"Compare": _compare()
		"Breakdown": _breakdown(setups[active].data)
		_: _edit(setups[active])

var bonus_panel: Control
var boss_scroll: ScrollContainer
var boss_count: Label
const GAIN = Color("90df70")
const LOSS = Color("ff826c")
const STAT_NAMES = ["Stab", "Slash", "Crush", "Magic", "Range", "Stab", "Slash", "Crush", "Magic", "Range", "Melee STR", "Ranged STR", "Magic DMG", "Prayer", "Base speed", "Base max hit"]

func _numbers(g):
	return g.atk + g.def + [g.str, g.rstr, g.mdmg, g.pray, g.spd * 0.6, g.baseMax]

func _number(i, value, delta = false):
	if i == 12: return "%+.1f%%" % (value / 10.0)
	if i == 14: return ("%+.1fs" if delta else "%.1fs") % value
	if i == 15 and not delta: return str(int(value))
	return "%+d" % int(value)

func _tone(i, value):
	if value == 0: return U.TEXT
	return GAIN if (value < 0 if i == 14 else value > 0) else LOSS

func _bonus_view(candidate = null):
	if not is_instance_valid(bonus_panel): return
	var original = host
	host = bonus_panel
	for child in host.get_children(): child.free()
	var d = setups[active].data
	var g = d.get("bonuses")
	box(0, 0, 222, 374)
	if g == null:
		txt("Equipment bonuses", 6, 9, 210, GOLD)
		txt("Server update needed", 6, 157, 210, U.TEXT)
		host = original
		return
	var values = _numbers(g)
	var compare = candidate != null
	var preview = _numbers(candidate.stats) if compare else values
	for section in 4:
		var y = [4, 87, 170, 274][section]
		if section: line(9, y - 2, 204)
		txt(["Attack bonus", "Defence bonus", "Other bonuses", "Weapon speed"][section], 9, y, 204, GOLD, 0)
		for idx in [5, 5, 4, 2][section]:
			var i = [0, 5, 10, 14][section] + idx
			var x = 9 + (104 if idx >= 3 and section < 2 else 0)
			var row = idx % 3 if section < 2 else idx
			var dif = preview[i] - values[i]
			var changed = compare and abs(dif) > 0.001
			var label = STAT_NAMES[i] if i != 14 else "Base"
			var colour = _tone(i, dif) if changed else T
			var val = _number(i, dif if changed else values[i], changed)
			if changed and section >= 2: val = _number(i, values[i]) + "  (" + val + ")"
			txt(label + ": " + val, x, y + 21 + row * 18, 101 if section < 2 else 205, colour, 0, "p12")
	if not compare:
		txt("Actual: %.2fs" % d.seconds if d.get("warning", "") == "" else "Actual: -", 110, 295, 106, T, 0, "p12")
		txt("Excludes target bonuses", 5, 341, 212, U.TEXT, 1, "p11")
	else:
		txt("Coloured values show change", 5, 341, 212, GOLD, 1, "p11")
	host = original

func _show_change(candidate):
	_bonus_view(candidate)

func _hide_change():
	_bonus_view()

func _card_changes(button, row, x, y):
	var candidate = row[4] if row.size() > 4 else null
	var g = setups[active].data.get("bonuses")
	var title = row[1]
	var details = [str(title)]
	var changes = []
	if g != null and candidate != null:
		var before = _numbers(g)
		var after = _numbers(candidate.stats)

		var style = ["Stab", "Slash", "Crush", "Magic", "Ranged"].find(setups[active].data.style)
		if gear_slot == 3: style = candidate.stats.atk.find(candidate.stats.atk.max())
		var order = [12, 3] if style == 3 else ([11, 4] if style == 4 else [10, maxi(style, 0)])
		for index in [10, 11, 12, 13, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 14, 15]:
			if index not in order: order.append(index)
		for i in order:
			var diff = after[i] - before[i]
			if abs(diff) < 0.001: continue
			var category = " atk" if i < 5 else (" def" if i < 10 else "")
			var desc = STAT_NAMES[i] + category + " " + _number(i, diff, true)
			details.append(desc)
			changes.append([desc, _tone(i, diff)])
		for slot in SLOT_NAMES:
			var gear = setups[active].gear
			if slot != 14 and slot != gear_slot and slot < gear.size() and gear[slot] and gear[slot][0] > 0 and candidate.ids[slot] < 0:
				details.append("Also removes " + SLOT_NAMES[slot].to_lower())
		if candidate.warning != "": details.append(candidate.warning)
		if candidate.get("dps") != null and setups[active].data.warning == "":
			var delta = candidate.dps - setups[active].data.dps
			details.append("%.2f DPS  (%+.2f)" % [candidate.dps, delta])
			if rank_dps: changes.push_front(["%+.2f DPS" % delta, GAIN if delta > 0 else LOSS if delta < 0 else T])
		elif rank_dps and candidate.get("dps") != null: changes.push_front(["%.2f DPS" % candidate.dps, GOLD])
		button.mouse_entered.connect(_show_change.bind(candidate))
		button.mouse_exited.connect(_hide_change)
		button.focus_entered.connect(_show_change.bind(candidate))
		button.focus_exited.connect(_hide_change)
	button.tooltip_text = "\n".join(details)
	txt(title, x + 43, y + 5, 202, T, 0)
	if changes.is_empty():
		txt("Same stats" if candidate != null else "Unavailable", x + 248, y + 5, 132, U.TEXT, 2, "p11")
	else:
		for j in min(2, changes.size()):
			txt(changes[j][0], x + 246, y + (5 if changes.size() == 1 else -3 + j * 15), 134, changes[j][1], 2, "p11")

func _targets():
	var search = put(LineEdit.new(), 20, 83, 1024, 30)
	U.apply(search, "label")
	search.add_theme_stylebox_override("normal", W.button_style("grey"))
	search.placeholder_text = "Search bosses"
	search.clear_button_enabled = true
	search.text_changed.connect(_filter)
	boss_scroll = put(ScrollContainer.new(), 20, 121, 1024, 332)
	boss_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows = GridContainer.new()
	rows.columns = 5
	rows.add_theme_constant_override("h_separation", 8)
	rows.add_theme_constant_override("v_separation", 8)
	boss_scroll.add_child(rows)
	boss_count = txt("", 22, 474, 320, GOLD, 0)
	_filter("")
	search.grab_focus()
	btn("Cancel", 924, 471, 120, 30, _page.bind("Overview"))

func _filter(query):
	var term = query.strip_edges()
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	boss_scroll.scroll_vertical = 0
	for b in bosses:
		if not term.is_empty() and not (b.n.containsn(term) or b.k.containsn(term)): continue
		var button = Button.new()
		button.custom_minimum_size = Vector2(193, 160)
		button.tooltip_text = "%s    /    Level %d    /    %d HP" % [b.n, b.lv, b.hp]
		P.button(button, b.k == target.k)
		var image = TextureRect.new()
		image.position = Vector2(6, 5)
		image.size = Vector2(181, 96)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var key = "dagannoth_kings" if b.k in ["dagannoth_rex", "dagannoth_prime", "dagannoth_supreme"] else b.k
		if key != "revenant_maledictus": image.texture = preload("res://activity_art.gd").texture(key)
		image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(image)
		var title = W.label(b.n, Rect2(4, 99, 185, 35), GOLD if b.k == target.k else O, "b12")
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.clip_text = true
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(title)
		var stats = W.label("Level %d   /   %d HP" % [b.lv, b.hp], Rect2(4, 133, 185, 21), U.TEXT, "p11")
		stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(stats)
		button.pressed.connect(_select.bind(b))
		rows.add_child(button)
		if image.texture == null: _model(image, b)
	var count = rows.get_child_count()
	boss_count.text = "%d of %d bosses" % [count, bosses.size()]
	if not count:
		var empty = W.label("No matching bosses", Rect2(0, 0, 990, 40), O)
		empty.custom_minimum_size = Vector2(990, 40)
		rows.add_child(empty)

func _weapon(d):
	return names.get(int(d.weapon), main.items_ui.item_name(int(d.weapon))) if d.weapon > 0 else "Unarmed"

func _time(seconds):
	if seconds <= 0: return "N/A"
	if seconds >= 3600: return "%dh %02dm" % [int(seconds / 3600), int(seconds / 60) % 60]
	if seconds >= 60: return "%dm %02ds" % [int(seconds / 60), int(seconds) % 60]
	return "%.1f s" % seconds

func _stats(d):
	return [d.dps, d.ttk, d.accuracy * 100, d.max, d.dps * d.seconds, d.seconds, d.get("incoming")]

func _format(d):
	return ["%.2f" % d.dps, _time(d.ttk), "%.1f%%" % (d.accuracy * 100), str(int(d.max)), "%.2f" % (d.dps * d.seconds), "%.2f s" % d.seconds, "%.2f" % d.incoming if d.get("incoming") != null else "N/A"]

func _reset():
	setups[active].options = [-1, -1, -1, -1, -1, -1]
	setups[active].defLevel = -1
	setups[active].erase("spell")
	setups[active].data = {}
	_page("Overview")


func _overview(d):
	box(14, 80, 230, 374)
	txt("Equipment", 20, 86, 218, GOLD)
	line(25, 112, 208)
	var gear = setups[active].gear
	var cells = [[1, 0, 0], [0, 1, 1], [1, 1, 2], [2, 1, 13], [0, 2, 3], [1, 2, 4], [2, 2, 5], [1, 3, 7], [0, 4, 9], [1, 4, 10], [2, 4, 12]]
	if d.get("quiver", false): cells.append([2, 0, 14])
	for cell in cells:
		var x = 46 + cell[0] * 57
		var y = 121 + cell[1] * 42
		var slot = cell[2]
		var pick = btn("", x, y, 52, 40, _pick.bind(slot), slot == 3)
		pick.tooltip_text = "Choose " + SLOT_NAMES[slot].to_lower()
		var id = int(gear[slot][0]) if gear.size() > slot and gear[slot] else -1
		if slot == 14:
			id = int(setups[active].get("secondary", -1))
			pick.tooltip_text = "Choose arrows or bolts for Dizana's quiver"
		if id > 0:
			pick.tooltip_text = names.get(id, main.items_ui.item_name(id)) + "  /  Change"
			icon(id, x + 8, y + 4)
			if slot == 14:
				pick.tooltip_text += " (used when worn ammo does not fit)"
			if slot in [13, 14] and d.get("quiver", false) and d.get("fired", -1) == id and d.warning == "":
				var primary = int(gear[13][0]) if gear.size() > 13 and gear[13] else -1
				if slot == 13 or primary != id:
					txt(">", x + 2, y + 8, 10, GOLD, 0, "p11")
					pick.tooltip_text += "  /  Firing"
		else:
			txt(SLOT_NAMES[slot], x + 1, y + 8, 50, U.TEXT, 1, "p11")
	txt(_weapon(d), 22, 332, 214, T)
	if d.get("casting", false) and not d.get("powered", false):
		btn("", 25, 360, 205, 32, _open_spells, true)
		_spell_icon(d.selected, 31, 361)
		txt(d.spell if d.spell != "" else "Choose spell", 63, 364, 149, GOLD)
		txt(">", 210, 364, 17, GOLD)
	elif d.style in STYLES:
		for i in 3:
			btn(STYLES[i], 25 + i * 69, 361, 66, 28, _change.bind(0, i), d.style == STYLES[i]).tooltip_text = "Simulate defence type with the imported stance"
	else: txt(d.spell if d.get("spell", "") != "" else d.style, 25, 362, 205, GOLD)
	line(25, 400, 208)
	var skills = [0, 1, 2] if d.style != "Magic" else [0, 1, 3]
	for i in 3:
		var x = 29 + 70 * i
		icon(["skill_attack", "skill_strength", "skill_ranged", "skill_magic"][skills[i]], x, 413, 23, 23)
		txt(str(int(d.levels[skills[i]])), x + 24, 414, 36, T)
	box(252, 80, 330, 374)
	btn(target.n, 261, 88, 212, 28, _page.bind("Target"), true).tooltip_text = target.n
	btn("Change", 477, 88, 96, 28, _page.bind("Target"))
	stage()
	txt("Level %d" % target.lv, 266, 123, 120, GOLD, 0)
	var tags = []
	if d.dragon: tags.append("Dragon")
	if d.undead: tags.append("Undead")
	if d.demon: tags.append("Demon")
	txt("  /  ".join(tags), 266, 287, 298, T, 1, "p12")
	for i in 3:
		var x = 266 + 101 * i
		icon(["skill_hitpoints", "skill_defence", "skill_magic"][i], x + 10, 322, 22, 22)
		txt(str(int([d.hp, d.defence, d.magic][i])), x + 37, 322, 60, T, 0)
	line(264, 352, 306)
	txt("Weaknesses & counters", 266, 358, 302, GOLD)
	var counters = []
	if d.meleeWeak >= 0: counters.append(STYLES[int(d.meleeWeak)])
	if d.weak > 0 and int(d.element) in range(4): counters.append("%s +%d%%" % [["Air", "Water", "Earth", "Fire"][int(d.element)], d.weak])
	if d.undead: counters.append("Salve")
	if d.dragon: counters.append("Dragonbane")
	if d.demon: counters.append("Demonbane")
	if counters.size() >= 2 and d.meleeWeak >= 0:
		icon([22978, 4151, 4153][int(d.meleeWeak)], 276, 381)
		txt(counters[0], 316, 386, 74, T, 0)
		icon("skill_magic" if d.weak > 0 else 12018, 405, 384, 25, 25)
		txt(counters[1], 439, 386, 134, T, 0)
	else:
		txt("  /  ".join(counters.slice(0, 2)) if counters else "No listed weakness", 265, 384, 305, T)
	txt("  /  ".join(counters.slice(2)) if counters.size() > 2 else "Solo   /   Opening phase", 263, 415, 306, U.TEXT, 1, "p12")
	box(590, 80, 230, 374)
	txt("Estimated damage", 597, 86, 216, GOLD)
	line(601, 112, 208)
	var values = _format(d)
	if d.get("warning", "") != "": values = ["-", "-", "-", "-", "-", "-", values[6]]
	txt(values[0], 594, 117, 110, GOLD, 1, "b12", true)
	txt("Your DPS", 594, 151, 110, T, 1, "p12")
	var incoming = txt(values[6], 706, 117, 110, Color("ff9574"), 1, "b12", true)
	var caption = txt("Boss DPS", 706, 151, 110, T, 1, "p12")
	for label in [incoming, caption]:
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.tooltip_text = "Regular opening attacks in melee range. No protection prayers, dodging or specials." if d.get("incoming") != null else "No supported regular attacks for this boss."
	line(602, 182, 206)
	for i in 5:
		var y = 192 + i * 26
		txt(("Attack maximum" if i == 2 else "First hit accuracy" if i == 1 else METRICS[i + 1]), 604, y, 124, O, 0, "p12")
		txt(values[i + 1], 725, y, 82, T, 2)
	line(602, 330, 206)
	txt("Active bonuses", 600, 333, 210, GOLD)
	var effects = []
	if d.bane: effects.append([int(d.weapon), "Dragonbane" if d.dragon else "Target bonus"])
	if d.salve: effects.append([12018, "Salve amulet"])
	if d.boosts.max() > 1:
		var prayer = setups[active].options[1]
		effects.append(["skill_prayer", PRAYERS[prayer] if prayer > 0 else "Worn setup prayer"])
	if d.get("effects", "") != "" and effects.size() < 3:
		effects.append(["skill_attack", d.effects.split(" / ")[0]])
	if not effects: txt("No target or prayer bonus", 599, 373, 212, U.TEXT, 1, "p12")
	for i in effects.size():
		var y = 358 + i * 30
		icon(effects[i][0], 607, y, 29, 26)
		txt(effects[i][1], 644, y + 2, 162, T, 0)
	btn("Levels & boosts", 14, 471, 141, 30, _page.bind("Levels"))
	btn("Prayers", 159, 471, 95, 30, _page.bind("Prayers"))
	if d.get("warning", "") != "": txt(d.warning, 255, 475, 322, O, 1, "p12")
	else: btn("Hits & procs", 319, 471, 196, 30, _page.bind("Hits"))
	btn("Duplicate setup", 581, 471, 145, 30, _page.bind("Duplicate"))
	btn("Reset", 730, 471, 90, 30, _reset).tooltip_text = "Clear this setup's overrides"

func _compare():
	box(14, 80, 806, 374)
	txt(target.n + "   /   Solo   /   Opening phase", 23, 87, 788, GOLD)
	line(27, 114, 780)
	var a = setups[active].data
	var b = setups[other].data
	for i in 2:
		var index = [active, other][i]
		var d = setups[index].data
		var x = 237 + i * 216
		box(x, 124, 208, 70, i == 0)
		icon(int(d.weapon), x + 3, 142)
		txt("Loadout " + LETTERS[index], x + 41, 132, 166, GOLD, 0)
		txt(_weapon(d), x + 41, 155, 164, T, 0, "p12")
		btn("Edit loadout " + LETTERS[index], 14 + i * 145, 471, 141, 30, _slot.bind(index))
	txt("Difference", 672, 148, 143, O)
	var art = put(TextureRect.new(), 40, 118, 164, 79)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = preload("res://activity_art.gd").texture(target.k)
	var left = _stats(a)
	var right = _stats(b)
	for i in 7:
		var y = 201 + i * 29
		line(30, y - 6, 771)
		txt(("First hit accuracy" if i == 2 else "Attack maximum" if i == 3 else "Boss DPS" if i == 6 else METRICS[i]), 44, y, 188, O, 0)
		txt(_format(a)[i], 237, y, 208, T)
		txt(_format(b)[i], 453, y, 208, T)
		if left[i] == null or right[i] == null:
			txt("N/A", 672, y, 143, U.TEXT)
			continue
		var diff = right[i] - left[i]
		var delta = ["%+.2f", "%+.1f s", "%+.1f pts", "%+d", "%+.2f", "%+.2f s", "%+.2f"][i] %diff
		if i == 0 and a.dps > 0: delta = "%+.1f%%" % (100 * diff / a.dps)
		if i == 1 and min(a.ttk, b.ttk) <= 0: delta = "N/A"
		var better = diff < 0 if i in [1, 5, 6] else diff > 0
		txt(delta, 672, y, 143, T if diff == 0 or delta == "N/A" else (GOLD if better else O))
	line(30, 406, 771)
	var summary = "Both setups deal the same damage per second."
	if a.dps != b.dps:
		summary = "Loadout %s deals %.2f more damage per second." % [LETTERS[active if a.dps > b.dps else other], abs(a.dps - b.dps)]
	txt(summary, 28, 418, 778, GOLD)
	txt("%s compared with %s" % [LETTERS[other], LETTERS[active]], 318, 475, 220, U.TEXT, 1, "p12")
	btn("Change target", 579, 471, 141, 30, _page.bind("Target"))
	btn("Reset", 724, 471, 96, 30, _reset)

func _breakdown(d):
	box(14, 80, 806, 374)
	txt("%s   /   %s   /   %s" % [target.n, _weapon(d), d.style], 22, 90, 790, GOLD)
	var values = _format(d)
	var details = [
		["Attack roll", "Before target modifiers", "%.0f" % d.attack], 
		["Prayer multipliers", "Accuracy  /  Damage", "%.2fx  /  %.2fx" % [d.boosts[0], d.boosts[1]]], 
		["Accuracy", "First hit, including procs", values[2]], 
		["Attack damage", "Sum of hit ranges", "%d to %d" % [d.min, d.max]], 
		["Average damage", "Weighted hits and procs", values[4]], 
		["Damage per second", "Average damage / " + values[5], values[0]], 
		["Time to kill", "%d HP / DPS" % d.hp, values[1]]]
	for i in details.size():
		var y = 128 + i * 39
		line(29, y - 6, 776)
		txt(details[i][0], 44, y, 218, O, 0)
		txt(details[i][1], 272, y, 310, T, 0)
		txt(details[i][2], 586, y, 201, GOLD, 2)
	txt("Boss DPS assumes regular attacks in melee range, no dodges, protection prayers or specials.", 24, 415, 786, U.TEXT, 1, "p12")
	btn("Overview", 14, 471, 141, 30, _page.bind("Overview"))
	btn("Hits & procs", 162, 471, 141, 30, _page.bind("Hits"))
	btn("Change target", 675, 471, 145, 30, _page.bind("Target"))

func _edit(s):
	box(14, 80, 806, 374)
	txt("Loadout " + LETTERS[active] + "   /   " + page, 24, 94, 786, GOLD)
	line(30, 126, 774)
	if page == "Duplicate":
		txt("Choose a slot to replace with a copy of this loadout.", 22, 154, 790)
		for i in 3:
			if i != active: btn("Replace " + LETTERS[i], 296, 205 + i * 48, 242, 32, _duplicate.bind(i))
	elif page == "Prayers":
		txt("Preview stat boosts only. Protection prayers are excluded.", 22, 147, 790)
		for i in range(-1, 4):
			btn("Imported prayers" if i < 0 else PRAYERS[i], 294, 236 + i * 42, 246, 32, _change.bind(1, i), s.options[1] == i)
	else:
		txt("Enter effective levels including potion boosts (1 to 150).", 24, 144, 786)
		var inputs = []
		for i in 5:
			var y = 179 + i * 36
			icon(["skill_attack", "skill_strength", "skill_ranged", "skill_magic", "skill_defence"][i], 266, y, 24, 24)
			txt(["Attack", "Strength", "Ranged", "Magic", "Defence"][i], 308, y, 133, T, 0)
			var field = put(LineEdit.new(), 448, y, 117, 28)
			U.apply(field, "label")
			field.add_theme_stylebox_override("normal", W.button_style("grey"))
			field.text = str(int(s.data.levels[i] if i < 4 else s.data.get("defLevel", 1)))
			field.max_length = 3
			inputs.append(field)
		var validation = txt("", 18, 406, 798, O)
		btn("Apply levels", 340, 366, 154, 31, func():
			for field in inputs:
				if not field.text.is_valid_int() or not int(field.text) in range(1, 151):
					validation.text = "Every level must be between 1 and 150."
					return
			for i in 4: s.options[2 + i] = int(inputs[i].text)
			s.defLevel = int(inputs[4].text)
			s.data = {}
			_page("Overview"))
	btn("Cancel", 700, 471, 120, 30, _page.bind("Overview"))

const SLOT_NAMES = {0: "Head", 1: "Cape", 2: "Neck", 3: "Weapon", 4: "Body", 5: "Shield", 7: "Legs", 9: "Hands", 10: "Feet", 12: "Ring", 13: "Ammo", 14: "Quiver"}
var gear_slot = 0
var gear_query = ""
var offset = 0
var results: Control
var names = {}

func _pick(slot):
	gear_slot = slot
	gear_query = ""
	_page("Equipment")

func _equipment():
	box(14, 80, 806, 374)
	txt(SLOT_NAMES[gear_slot] + "   /   Loadout " + LETTERS[active], 24, 90, 190, GOLD, 0)
	var search = put(LineEdit.new(), 214, 87, 441, 29)
	U.apply(search, "label")
	search.add_theme_stylebox_override("normal", W.button_style("grey"))
	search.placeholder_text = "Search equipment by name or ID"
	search.max_length = 60
	search.text = gear_query
	search.caret_column = gear_query.length()
	search.text_changed.connect(_lookup)
	search.grab_focus()
	btn("Clear slot", 667, 87, 138, 29, _equip.bind(-1))
	results = put(Control.new(), 25, 123, 784, 329)
	btn("Cancel", 700, 471, 120, 30, _page.bind("Overview"))
	for i in 2:
		var x = 16 + i * 167
		var tick = btn("", x, 471, 162, 30, _filter_gear.bind(i))
		tick.tooltip_text = "Backpack, worn gear, bank and house costume storage" if i == 0 else "Rank compatible items by DPS against " + target.n
		var enabled = owned_only if i == 0 else rank_dps
		icon("sprites/checkbox_2" if enabled else "sprites/checkbox_0", x + 9, 477, 18, 18)
		txt("Owned" if i == 0 else "Highest DPS", x + 30, 474, 126, GOLD if enabled else O)
	txt("Hover for changes against " + target.n, 355, 474, 330, U.TEXT, 1, "p12")
	_lookup(gear_query)

func _filter_gear(i):
	if i == 0: owned_only = not owned_only
	else: rank_dps = not rank_dps
	_draw_page()

func _lookup(query, start = 0):
	_cancel_request()
	gear_query = query
	offset = start
	serial += 1
	attempts = 0
	_bonus_view()
	var setup = setups[active]
	var ids = []
	for slot in 14:
		var id = int(setup.gear[slot][0]) if SLOT_NAMES.has(slot) and slot < setup.gear.size() and setup.gear[slot] else -1
		ids.append(str(id if id > 0 else -1))
	pending = "dps find %d %d %d @%d" % [gear_slot, serial, start, active]
	for option in setup.options: pending += " " + str(option)
	pending += " " + ",".join(ids) + " !%s:%d:%d:%d:%d " % [target.k, setup.get("spell", -1), int(owned_only), int(rank_dps), setup.get("secondary", -1)] + query.replace("\n", " ").replace("\r", " ").strip_edges()
	for child in results.get_children(): child.queue_free()
	var l = W.label("Ranking compatible gear against " + target.n + "..." if rank_dps else "Searching...", Rect2(0, 90, 784, 30), GOLD)
	results.add_child(l)
	retry.start(0.33)

func _matches(msg):
	in_flight = false
	retry.stop()
	for child in results.get_children(): child.queue_free()
	var parent = host
	host = results
	if msg.rows.is_empty(): txt("No matching gear", 0, 95, 784, U.TEXT)
	for i in msg.rows.size():
		var row = msg.rows[i]
		var id = int(row[0])
		names[id] = row[1]
		var x = (i % 2) * 395
		var y = floori(i / 2.0) * 36
		var button = btn("", x, y, 389, 35, _equip.bind(id))
		_card_changes(button, row, x, y)
		icon(id, x + 5, y + 2, 33, 30)
	if offset > 0: btn("Previous", 0, 294, 122, 29, _lookup.bind(gear_query, offset - 16))
	txt("Page %d" % (1 + int(offset / 16.0)), 245, 297, 294, GOLD)
	if msg.more: btn("Next", 661, 294, 122, 29, _lookup.bind(gear_query, offset + 16))
	host = parent

func _equip(id):
	var s = setups[active]
	while s.gear.size() < 14: s.gear.append([-1, 0])
	if gear_slot == 14: s.secondary = id
	else: s.gear[gear_slot] = [id, 1]
	s.changed = gear_slot
	if gear_slot == 3:
		s.options[0] = -1
		s.erase("spell")
	s.data = {}
	_page("Overview")

func _hit_details(d):
	box(14, 80, 806, 374)
	txt("%s   /   %s   /   %s" % [target.n, _weapon(d), d.get("spell", "") if d.get("spell", "") != "" else d.style], 22, 90, 790, GOLD)
	line(29, 119, 776)
	for i in 4:
		txt(["Per attack", "Land chance", "Max damage", "Mean damage"][i], 28 + 195 * i, 129, 188, O)
	for i in d.hits.size():
		var hit = d.hits[i]
		var y = 161 + i * 33
		for j in 4:
			txt(["Hit %d" % (i + 1), "%.1f%%" % (hit[1] * 100), str(int(hit[0])), "%.2f" % hit[2]][j], 28 + 195 * j, y, 188, T)
	line(29, 267, 776)
	txt("Passives & procs", 30, 276, 774, GOLD)
	txt(d.effects if d.effects != "" else "No additional procs modelled", 28, 303, 778, T)
	txt("Mean damage %.2f   /   %.2f s per attack   =   %.2f DPS" % [d.dps * d.seconds, d.seconds, d.dps], 24, 344, 786, GOLD)
	txt("Land chance includes any first-hit requirement or extra shot chance.", 24, 381, 786, U.TEXT, 1, "p12")
	txt("Opening HP, charged gear and continuous attacks. Excludes specials, damage over time and phases.", 24, 412, 786, U.TEXT, 1, "p12")
	btn("Overview", 14, 471, 141, 30, _page.bind("Overview"))
	btn("Base rolls", 162, 471, 141, 30, _page.bind("Breakdown"))
	btn("Change target", 675, 471, 145, 30, _page.bind("Target"))


func _spell_icon(id, x, y):
	var tex = main.side.spell_texture(int(id))
	if tex == null:
		icon("skill_magic", x, y, 30, 30)
		return
	var r = put(TextureRect.new(), x, y, 30, 30)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture = tex
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _open_spells():
	var s = setups[active]
	preview_spell = int(s.data.selected)
	spell_book = -1
	spell_page = 0
	if s.data.get("choices", []).is_empty():
		s.original = s.data
		s.data = {}
	_page("Spells")

func _cost(rows):
	var total = 0.0
	for row in rows:
		if row[2] == 0: continue
		var price = prices.get(int(row[0]), row[3])
		if price == null: return INF
		total += row[2] * price
	return total

func _amount(v):
	if not is_finite(v): return "N/A"
	if v >= 1000000: return "%.2fM" % (v / 1000000.0)
	if v >= 1000: return str(roundi(v))
	return ("%.2f" % v).trim_suffix("0").trim_suffix("0").trim_suffix(".")

func _pick_spell(id):
	preview_spell = id
	_draw_page()

func _spell_tab(book, sort_by, number):
	spell_book = book
	spell_sort = sort_by
	spell_page = number
	preview_spell = -1
	_draw_page()

func _use_spell(id):
	var s = setups[active]
	s.spell = int(id)
	s.data = {}
	_page("Overview")

func _tier(sp):

	if spell_book == 0:
		var order = [12, 13, 22, 23, 8, 9, 10, 11, 19, 24, 25, 26, 4, 5, 6, 7, 0, 1, 2, 3]
		var index = order.find(int(sp.id))
		if index >= 0: return index
	return 100 + sp.level

func _spells(d):
	btn("Back to overview", 14, 471, 162, 30, _page.bind("Overview"))
	if d.get("choices", []).is_empty():
		txt("No spells available for this setup.", 18, 220, 797, O)
		return
	var names_by_id = {}
	for sp in d.choices:
		names_by_id[int(sp.id)] = sp.name
		if sp.id == preview_spell and spell_book == -1: spell_book = int(sp.book)
	if spell_book == -1: spell_book = 0
	var choices = []
	for sp in d.choices:
		if sp.book != spell_book: continue
		sp.cost = _cost(sp.supplies) * d.hp / (sp.dps * sp.seconds) if sp.dps > 0 else INF
		choices.append(sp)
	if spell_sort == 0: choices.sort_custom( func(a, b): return _tier(a) < _tier(b))
	elif spell_sort == 1: choices.sort_custom( func(a, b): return a.dps > b.dps)
	else: choices.sort_custom( func(a, b): return a.cost < b.cost)
	box(14, 80, 510, 374)
	txt("Choose a spell", 26, 87, 170, GOLD, 0)
	var weak = "  /  %s +%d%%" % [["Air", "Water", "Earth", "Fire"][int(d.element)], d.weak] if d.weak > 0 and int(d.element) in range(4) else ""
	txt(target.n + weak, 183, 87, 326, GAIN, 2)
	for i in 3:
		var book = [0, 1, 3][i]
		btn(["Standard", "Ancient", "Arceuus"][i], 26 + i * 163, 119, 159, 29, _spell_tab.bind(book, spell_sort, 0), book == spell_book)
	if choices.is_empty():
		txt("No combat spells in this book.", 26, 215, 480, O)
		return
	for i in choices.size():
		if choices[i].id == preview_spell: spell_page = int(i / 12.0)
	var chosen = choices[spell_page * 12]
	for i in mini(12, choices.size() - spell_page * 12):
		var sp = choices[spell_page * 12 + i]
		if sp.id == preview_spell: chosen = sp
		var x = 26 + i % 4 * 122
		var y = 155 + floori(i / 4.0) * 84
		var selected = sp.id == preview_spell or (preview_spell < 0 and i == 0)
		var tile = btn("", x, y, 117, 80, _pick_spell.bind(sp.id), selected)
		tile.tooltip_text = sp.name + "   /   Level %d" % sp.level
		_spell_icon(sp.id, x + 43, y + 1)
		if sp.name.length() > 14:
			var split = sp.name.rfind(" ")
			txt(sp.name.left(split), x + 1, y + 21, 115, GOLD if selected else T, 1, "p11")
			txt(sp.name.substr(split + 1), x + 1, y + 34, 115, GOLD if selected else T, 1, "p11")
		else: txt(sp.name, x + 1, y + 29, 115, GOLD if selected else T, 1, "p12")
		var stat = _amount(sp.cost) + " gp" if spell_sort == 2 else "%.2f DPS" % sp.dps
		txt(stat if sp.warning == "" else "Unavailable", x + 1, y + 51, 115, GAIN if selected else GOLD)
	if spell_page > 0: btn("Previous", 26, 414, 104, 28, _spell_tab.bind(spell_book, spell_sort, spell_page - 1))
	txt("Page %d / %d" % [spell_page + 1, ceili(choices.size() / 12.0)], 144, 416, 250, GOLD)
	if (spell_page + 1) * 12 < choices.size(): btn("Next", 407, 414, 104, 28, _spell_tab.bind(spell_book, spell_sort, spell_page + 1))
	box(532, 80, 288, 374)
	_spell_icon(chosen.id, 547, 89)
	txt(chosen.name, 587, 93, 224, GOLD, 0)
	line(544, 126, 264)
	for i in 4:
		txt(["Magic level", "Maximum hit", "Time to kill", "Cost per kill"][i], 548, 132 + 24 * i, 146, O, 0)
		txt([str(int(chosen.level)), str(int(chosen.max)), _time(d.hp / chosen.dps) if chosen.dps > 0 else "-", _amount(chosen.cost) + " gp"][i], 691, 132 + 24 * i, 113, T, 2)
	line(544, 235, 264)
	var info = []
	if chosen.warning != "": info.append(chosen.warning)
	elif chosen.actual != chosen.id: info.append("Casts " + names_by_id.get(int(chosen.actual), ""))
	if chosen.level > d.levels[3]: info.append("Above your Magic level")
	if chosen.get("echo", false): info.append("Twinflame follow-up")
	if chosen.get("weak", false): info.append("Weakness" + weak)
	for row in chosen.supplies:
		if row[1] == "Tome charge": info.append("Tome bonus active")
	if info.is_empty(): info.append("Single target estimate")
	for i in mini(info.size(), 4): txt(info[i], 545, 239 + 23 * i, 262, GAIN if chosen.warning == "" else LOSS)
	line(544, 335, 264)
	txt("Per cast", 547, 341, 252, GOLD, 0)
	for i in mini(6, chosen.supplies.size()):
		var row = chosen.supplies[i]
		var x = 544 + i % 3 * 89
		var y = 372 + floori(i / 3.0) * 36
		icon(int(row[0]), x, y, 30, 27)
		txt("x " + _amount(row[2]), x + 31, y + 2, 57, T, 0, "p12")
	txt("Sort by", 188, 474, 76, GOLD)
	for i in 3: btn(["Tier", "DPS", "GP / kill"][i], 270 + i * 99, 471, 95, 30, _spell_tab.bind(spell_book, i, 0), i == spell_sort)
	if chosen.warning == "": btn("Use " + chosen.name, 578, 471, 242, 30, _use_spell.bind(chosen.id), true)

func _open_supplies():
	supply_page = 0
	_page("Supplies")

func _trip(delta):
	trip = clampi(trip + delta, 1, 999)
	_draw_page()

func _supply_page(delta):
	supply_page += delta
	_draw_page()

func _supplies(d):
	btn("Back to overview", 14, 471, 162, 30, _page.bind("Overview"))
	if d.warning != "" or d.dps <= 0:
		txt(d.warning if d.warning != "" else "No damage with this loadout.", 16, 207, 804, O)
		return
	var magic = d.style == "Magic"
	var attacks = d.ttk / d.seconds
	var cost = attacks * _cost(d.supplies)
	box(14, 80, 806, 87)
	if magic and not d.powered and d.selected >= 0: _spell_icon(d.selected, 31, 105)
	else: icon(int(d.weapon), 25, 105)
	txt(d.spell if magic else _weapon(d), 66, 98, 188, GOLD, 0, "p12")
	txt(target.n, 66, 122, 188, T, 0, "p12")
	for i in 3:
		var x = 254 + i * 186
		txt([_amount(attacks), _amount(cost), _amount(cost * trip)][i], x, 89, 186, GOLD, 1, "b12", true)
		txt(["Avg. casts per kill" if magic else "Avg. attacks per kill", "GP per kill", "GP for %d kills" % trip][i], x, 130, 186, T)
	box(14, 175, 806, 279)
	for i in 5: txt(["Supply", "Per cast" if magic else "Per attack", "Avg. per kill", "%d kills" % trip, "GP per kill"][i], [30, 257, 385, 525, 664][i], 184, 212 if i == 0 else 132, GOLD, 0 if i == 0 else 2)
	line(28, 213, 778)
	if d.supplies.is_empty(): txt("No consumable ammo or runes modelled.", 28, 267, 778, T)
	for i in mini(5, d.supplies.size() - supply_page * 5):
		var row = d.supplies[i + supply_page * 5]
		var y = 218 + i * 37
		icon(int(row[0]), 32, y, 36, 32)
		txt(row[1], 76, y + 4, 186, T, 0, "p12")
		var n = row[2] * attacks
		var price = prices.get(int(row[0]), row[3])
		var each = _amount(row[2]) if row[2] > 0 else row[4]
		if row[4].begins_with("Save"): each += " (" + row[4].substr(5) + " saved)"
		for j in 4: txt([each, _amount(n), _amount(n * trip), _amount(n * price) if price != null else "N/A"][j], [257, 385, 525, 664][j], y + 4, 132, GAIN if n == 0 else GOLD if j == 3 else T, 2)
	line(28, 406, 778)
	txt("Average use at current prices. Includes savings, excludes pickups and boss phases.", 32, 414, 770, U.TEXT, 0, "p12")
	txt("Trip length", 191, 474, 115, GOLD)
	btn("-", 308, 471, 32, 30, _trip.bind(-1))
	txt("%d kill%s" % [trip, "s" if trip != 1 else ""], 344, 474, 94, GOLD)
	btn("+", 442, 471, 32, 30, _trip.bind(1))
	if supply_page > 0: btn("Prev", 490, 471, 80, 30, _supply_page.bind(-1))
	if d.supplies.size() > (supply_page + 1) * 5: btn("Next", 574, 471, 80, 30, _supply_page.bind(1))
	if d.supplies.size(): btn("Edit prices", 666, 471, 154, 30, _prices.bind(d))

func _prices(d):
	_page("Supplies")
	for c in host.get_children():
		if c != bonus_panel and c.position.y > 75: c.free()
	box(14, 80, 806, 374)
	txt("Price per unit in GP   /   Leave blank to use the server price", 30, 98, 776, GOLD)
	var fields = {}
	for i in d.supplies.size():
		var row = d.supplies[i]
		var id = int(row[0])
		var y = 140 + 38 * i
		icon(id, 130, y)
		txt(row[1], 180, y + 4, 240, T, 0)
		var input = put(LineEdit.new(), 430, y, 170, 30)
		U.apply(input, "label")
		input.add_theme_stylebox_override("normal", W.button_style("grey"))
		input.max_length = 12
		input.placeholder_text = _amount(row[3]) if row[3] != null else "Unknown"
		if prices.has(id): input.text = str(prices[id])
		fields[id] = input
	var note = txt("", 28, 418, 771, LOSS)
	btn("Cancel", 14, 471, 162, 30, _page.bind("Supplies"))
	btn("Apply prices", 654, 471, 166, 30, func():
		for field in fields.values():
			if field.text != "" and ( not field.text.is_valid_float() or not is_finite(field.text.to_float()) or field.text.to_float() < 0 or field.text.to_float() > 2147483647):
				note.text = "Enter a valid price."
				return
		for id in fields:
			if fields[id].text == "": prices.erase(id)
			else: prices[id] = fields[id].text.to_float()
		_page("Supplies"))

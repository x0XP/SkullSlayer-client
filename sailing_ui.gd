extends RefCounted




signal command(line: String)
signal combat_requested
signal sailing_requested

const ORANGE: = Color(1.0, 0.565, 0.251)
const KEY: = Color("ff981f")
const WHITE: = Color(1, 1, 1)
const SIZES: = {"raft": "Tiny (1x3)", "skiff": "Small (2x5)", "sloop": "Medium (3x10)", "barge": "Large (5x12)"}
const CREW: = {"raft": 0, "skiff": 2, "sloop": 5, "barge": 5}
const SAILING: = 23

var side: Control
var aboard: = false
var page: Control
var _msg: = {}
var _tab: = 0
var _tabs: Array = []
var _views: Array = []
var _title: Label
var _name: Label
var _boat_icon: TextureRect
var _hull: Label
var _hull_fill: ColorRect
var _repairs: Label
var _sails_icon: TextureRect
var _steering: Label
var _log_label: Label
var _fish: Control
var _log_button: Panel
var _pulse: Tween
var _wind: TextureRect
var _boost: TextureRect
var _motes: Control
var _mote_count: Label
var _catcher_switch: Control
var _catcher_label: Label
var _arrows: Array = []
var _slots: Array = []
var _switch: Panel
var _switch_icon: TextureRect
var _moor: Control
var _disembark: Control
var _stats: RichTextLabel
var _crew: RichTextLabel


func build(panels: Control) -> void :
	side = panels
	page = side._new_page("sailing")

	var head: = _frame(page, Rect2(5, 4, 30, 30))
	head.tooltip_text = "Combat Options"
	head.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			combat_requested.emit()
			head.accept_event())
	_boat_icon = _icon(head, "sailing_swords", Rect2(3, 3, 24, 24))
	_name = side._label("", "p12", ORANGE)
	_name.position = Vector2(38, 7)
	_name.size = Vector2(148, 18)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_name)
	var bar: = Panel.new()
	bar.add_theme_stylebox_override("panel", _box(Color(0.04, 0.04, 0.03), Color(0, 0, 0), 1, 2))
	bar.position = Vector2(9, 36)
	bar.size = Vector2(172, 14)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(bar)
	var fill: = ColorRect.new()
	fill.color = Color(0.1, 0.75, 0.15)
	fill.position = Vector2(1, 1)
	fill.size = Vector2(170, 12)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)
	_hull_fill = fill
	_hull = side._label("0/0", "p11", WHITE)
	_hull.position = Vector2(0, 0)
	_hull.size = Vector2(172, 14)
	_hull.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hull.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(_hull)

	for i in 3:
		var idx: = i
		var tab: = Panel.new()
		tab.position = Vector2(5 + i * 62, 52)
		tab.size = Vector2(58, 22)
		tab.tooltip_text = ["Facilities", "Stats", "Crewmates"][i]
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		tab.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_show(idx)
				tab.accept_event())
		page.add_child(tab)
		_icon(tab, ["sailing_tab_facilities", "sailing_tab_stats", "sailing_tab_crew"][i], Rect2(20, 2, 18, 18))
		_tabs.append(tab)
	_title = side._label("Facilities", "p12", ORANGE)
	_title.position = Vector2(4, 74)
	_title.size = Vector2(182, 16)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_title)
	for i in 3:
		var view: = Control.new()
		view.position = Vector2(4, 91)
		view.size = Vector2(182, 166)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(view)
		_views.append(view)
	_build_facilities(_views[0])
	_build_stats(_views[1])
	_build_crew(_views[2])
	_show(0)



func _build_facilities(view: Control) -> void :
	var box: = Panel.new()
	box.add_theme_stylebox_override("panel", _box(Color(0.286, 0.251, 0.204), Color(0, 0, 0), 1, 0))
	box.size = Vector2(182, 166)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(box)
	var rule: = ColorRect.new()
	rule.color = Color(0, 0, 0)
	rule.position = Vector2(114, 1)
	rule.size = Vector2(1, 164)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(rule)
	var sails: = _plate(view, Rect2(5, 5, 28, 29), "Sails", func(): pass)
	_sails_icon = _icon(sails, "sailing_sails", Rect2(2, 2, 24, 24))
	_arrows.append(_plate(view, Rect2(38, 5, 28, 29), "Lower the sails", func(): _sails(-1)))
	_icon(_arrows[0], "sailing_chev_down", Rect2(6, 6, 16, 16))
	_arrows.append(_plate(view, Rect2(71, 5, 28, 29), "Raise the sails", func(): _sails(1)))
	_icon(_arrows[1], "sailing_chev_up", Rect2(6, 6, 16, 16))
	var helm: = _row(view, 38, "Navigate / Stop-navigating", func(): command.emit("say /sail release" if _at_helm() else "say /sail helm"))
	_icon(helm, "sailing_wheel", Rect2(4, 2, 24, 24))
	_steering = _row_label(helm, "Helm: free")
	_steering.label_settings.font_color = WHITE
	var repairs: = _row(view, 68, "Use a repair kit from your cargo hold", func(): command.emit("say /sail repair"))
	repairs.color = Color(1, 1, 1, 0.05)
	repairs.size = Vector2(113, 30)
	_icon(repairs, "sailing_repairs", Rect2(4, 3, 24, 24))
	_repairs = _row_label(repairs, "Repairs:\nNo kits")
	_repairs.size.y = 30
	_repairs.label_settings.font_color = Color(0.78, 0.76, 0.72)
	_repairs.label_settings.font_size = 12
	var wind: = _plate(view, Rect2(5, 100, 28, 29), "Trim the sails when a gust comes", func(): command.emit("say /sail trim"))
	_wind = _icon(wind, "sailing_wind_off", Rect2(2, 2, 24, 24))
	_motes = _plate(view, Rect2(38, 100, 28, 29), "Release a stored wind mote for a burst of speed", func(): command.emit("say /sail wind release"))
	_boost = _icon(_motes, "sailing_wind_off", Rect2(2, 0, 24, 24))
	_mote_count = side._label("", "p11", WHITE)
	_mote_count.position = Vector2(0, 14)
	_mote_count.size = Vector2(28, 14)
	_mote_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motes.add_child(_mote_count)
	_catcher_switch = _text_plate(view, Rect2(71, 104, 28, 20), "Off", "Enable wind catcher: store trimmed gusts", "say /sail wind toggle")
	_catcher_label = _catcher_switch.get_node("text") as Label
	_text_plate(view, Rect2(5, 132, 40, 15), "Escape", "Abandon ship and return to shore (asks for confirmation)", "say /sail escape")
	_log_button = _text_plate(view, Rect2(48, 132, 32, 15), "Log", "Captain's log, or tutorial guide while learning to sail", "say /sail log")
	_log_label = _log_button.get_node("text") as Label
	_text_plate(view, Rect2(83, 132, 28, 15), "Hold", "Open your boat's cargo hold and tools compartment", "say /sail cargo")
	_fish = _text_plate(view, Rect2(121, 132, 28, 15), "Fish", "Fish overboard with a fishing rod and bait; release the helm first", "say /sail fish")
	_moor = _text_plate(view, Rect2(5, 149, 48, 15), "Moor", "Tie up at the dock whose area you are in", "say /sail moor")
	_disembark = _text_plate(view, Rect2(56, 149, 55, 15), "Disembark", "Step ashore: tied up, or inside a dock's area", "say /sail leave")
	for i in 3:
		var slot: = _plate(view, Rect2(121, 5 + i * 34, 28, 29), "No crewmate assigned", func(): pass)
		_icon(slot, "sailing_crew_empty", Rect2(4, 5, 20, 20))
		_slots.append(slot)
	_scrollbar(view, Rect2(156, 4, 20, 158))



func _scrollbar(parent: Control, rect: Rect2) -> void :
	var up: = _icon(parent, "scrollbar_v2_0", Rect2(rect.position.x, rect.position.y, 20, 20))
	up.stretch_mode = TextureRect.STRETCH_SCALE
	var down: = _icon(parent, "scrollbar_v2_1", Rect2(rect.position.x, rect.end.y - 20, 20, 20))
	down.stretch_mode = TextureRect.STRETCH_SCALE
	var track: = NinePatchRect.new()
	track.texture = side._sprite("quest_scroll_track")
	track.position = Vector2(rect.position.x, rect.position.y + 20)
	track.size = Vector2(20, rect.size.y - 40)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(track)
	var thumb: = NinePatchRect.new()
	thumb.texture = side._sprite("quest_scroll_thumb")
	for edge in ["top", "bottom"]:
		thumb.set("patch_margin_" + edge, 4)
	thumb.position = track.position + Vector2(1, 1)
	thumb.size = track.size - Vector2(2, 2)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(thumb)


func _build_stats(view: Control) -> void :
	_stats = RichTextLabel.new()
	_stats.bbcode_enabled = true
	_stats.fit_content = false
	_stats.scroll_active = true
	_stats.position = Vector2(4, 2)
	_stats.size = Vector2(174, 168)
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.add_theme_font_override("normal_font", side._font("p12"))
	_stats.add_theme_font_size_override("normal_font_size", 16)
	_stats.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_stats.add_theme_constant_override("shadow_offset_x", 1)
	_stats.add_theme_constant_override("shadow_offset_y", 1)
	view.add_child(_stats)


func _build_crew(view: Control) -> void :
	_crew = RichTextLabel.new()
	_crew.position = Vector2(6, 2)
	_crew.size = Vector2(170, 168)
	_crew.bbcode_enabled = false
	_crew.scroll_active = true
	_crew.add_theme_font_override("normal_font", side._font("p12"))
	_crew.add_theme_font_size_override("normal_font_size", 16)
	_crew.add_theme_color_override("default_color", KEY)
	_crew.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_crew.add_theme_constant_override("shadow_offset_x", 1)
	_crew.add_theme_constant_override("shadow_offset_y", 1)
	view.add_child(_crew)
	_text_plate(view, Rect2(36, 146, 110, 22), "Assign crew", "Manage your recruited crew and their jobs", "say /sail crew")
	_crew.size.y = 140



func build_switch(combat_page: Control) -> void :
	_switch = _frame(combat_page, Rect2(5, 4, 30, 30))
	_switch.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if aboard:
				sailing_requested.emit()
			else:
				side.sailing_hint()
			_switch.accept_event())
	_switch_icon = _icon(_switch, "sailing_wheel_switch", Rect2(3, 3, 24, 24))
	_show_switch()


func _show_switch() -> void :
	if _switch == null:
		return
	_switch_icon.texture = side._sprite("sailing_wheel_switch_on" if aboard else "sailing_wheel_switch")
	_switch.tooltip_text = "Sailing Options" if aboard else "Sailing Options: board a boat first"


func on_sailing(msg: Dictionary) -> void :
	if _log_label != null:
		_log_label.text = "Guide" if bool(msg.get("lesson", false)) else "Log"
		_set_pulse(str(msg.get("hint", "")) == "guide")
	aboard = int(msg.get("on", 0)) == 1
	_show_switch()
	if not aboard:
		return
	_msg = msg
	var key: = str(msg.get("boat", "raft"))
	_name.text = str(msg.get("name", key.capitalize()))
	var hull_max: = int(msg.get("hullMax", 0))
	var hull_hp: = int(msg.get("hullHp", hull_max))
	_hull.text = "%d/%d" % [hull_hp, hull_max] if hull_max > 0 else "Hull intact"
	_hull_fill.size.x = 170.0 * (clampf(float(hull_hp) / maxf(1, hull_max), 0, 1) if hull_max > 0 else 1.0)
	_hull_fill.color = Color(0.1, 0.75, 0.15) if hull_max <= 0 or hull_hp > hull_max / 3 else Color(0.85, 0.15, 0.1)
	var kits: = int(msg.get("repairUses", 0))
	_repairs.text = "Repairs:\n" + ("No kits" if kits <= 0 else "%d HP in kits" % kits)
	var hired_now: Array = msg.get("hired", [])
	for n in _slots.size():
		var icon: = (_slots[n] as Control).get_child(-1) as TextureRect
		icon.texture = side._sprite("sailing_head_owner" if n == 0 else "sailing_crew_empty")
		icon.modulate = Color(1, 1, 1) if n == 0 or n - 1 < hired_now.size() else Color(0.5, 0.5, 0.5)
	var pilot: = str(msg.get("pilot", ""))
	_steering.text = "Steering" if _at_helm() else "Helm: free" if pilot.is_empty() else pilot + " steering"
	var sails_set: = int(msg.get("sailsSet", 0)) == 1
	var reverse: = int(msg.get("reverse", 0)) == 1
	_sails_icon.modulate = WHITE if sails_set else Color(0.6, 0.6, 0.6)
	for arrow in _arrows:
		arrow.modulate = WHITE if _at_helm() else Color(0.55, 0.55, 0.55)
	var at_sea: = int(msg.get("driving", 0)) == 1 and int(msg.get("tied", 0)) == 0
	var near: = int(msg.get("nearDock", 0)) == 1
	_moor.modulate = WHITE if at_sea and near else Color(0.5, 0.5, 0.5)
	_disembark.modulate = WHITE if not at_sea or near else Color(0.5, 0.5, 0.5)
	var dock: Dictionary = msg.get("dock", {})
	var dock_hint: = "Tie up at the dock whose area you are in"
	if not dock.is_empty():
		dock_hint = "%s: %.0f tiles %s\nRequires Sailing %d\n%s" % [str(dock.get("name", "")), float(dock.get("distance", 0)), str(dock.get("direction", "")), int(dock.get("level", 1)), "In docking range" if int(dock.get("inRange", 0)) == 1 else "Outside docking range"]
	_moor.tooltip_text = dock_hint
	_wind.texture = side._sprite("sailing_wind_on" if float(msg.get("windLeft", 0)) > 0 else "sailing_wind_off")
	_boost.texture = side._sprite("sailing_wind_on" if float(msg.get("boostLeft", 0)) > 0 or int(msg.get("rapidStacks", 0)) > 0 else "sailing_wind_off")
	_boost.tooltip_text = "Wind boost: %.1fs\nRapids: %d stacks, %.1fs until decay" % [float(msg.get("boostLeft", 0)), int(msg.get("rapidStacks", 0)), float(msg.get("rapidLeft", 0))]
	var mote_capacity: = int(msg.get("windMoteCapacity", 0))
	var motes: = int(msg.get("windMotes", 0))
	var catcher_on: = int(msg.get("windCatcherOn", 0)) == 1
	var can_wind: = int(msg.get("canWind", 0)) == 1
	_mote_count.text = "%d/%d" % [motes, mote_capacity] if mote_capacity > 0 else ""
	_motes.modulate = WHITE if can_wind and catcher_on and motes > 0 else Color(0.55, 0.55, 0.55)
	_motes.tooltip_text = "Release wind mote (%d/%d): a burst of speed" % [motes, mote_capacity] if mote_capacity > 0 else "Build a wind catcher to store and release gusts"
	_catcher_switch.modulate = WHITE if can_wind else Color(0.55, 0.55, 0.55)
	_catcher_label.text = "On" if catcher_on else "Off"
	_catcher_switch.tooltip_text = "Disable wind catcher: trims boost immediately" if catcher_on else "Enable wind catcher: store trimmed gusts"
	var speed: = float(msg.get("speed", 0))
	var lines: = [
		["Boat Size", SIZES.get(key, key.capitalize())], 
		["Crew Capacity", str(CREW.get(key, 0))], 
		["Player Capacity", "%d/%d" % [int(msg.get("n", 1)), int(msg.get("cap", 1))]], 
		["Sails", "Reversing" if reverse else "Set" if sails_set else "Un-set"], 
		["Speed", "%.1f tiles/s" % absf(speed)], 
		["Combat Facilities", "None"], 
		["Skilling Facilities", "Range" if int(msg.get("hasRange", 0)) == 1 else "None"], 
		["Misc Facilities", str(msg.get("cargoName", "Cargo hold"))], 
		["Cargo Capacity", "%d slots" % int(msg.get("cargoCapacity", 0))], 
		["Wind Catcher", str(msg.get("windCatcher", "")) if mote_capacity > 0 else "None"], 
		["Stored Wind", "%d/%d" % [motes, mote_capacity]], 
	]
	var part_names: Array = msg.get("partNames", [])
	if part_names.size() == 4:
		lines += [
			["Hull", str(part_names[0])], ["Keel", str(part_names[1])], 
			["Mast / Sails", str(part_names[2])], ["Helm", str(part_names[3])], 
			["Hull Hitpoints", str(int(msg.get("hullMax", 0)))], 
			["Armour", str(int(msg.get("armour", 0)))], 
			["Storm Resistance", str(int(msg.get("stormResistance", 0)))], 
			["Rapid Resistance", str(int(msg.get("rapidResistance", 0)))], 
		]
	if not dock.is_empty():
		lines = [
			["Nearest Dock", str(dock.get("name", ""))], 
			["Distance", "%.0f tiles %s" % [float(dock.get("distance", 0)), str(dock.get("direction", ""))]], 
			["Docking", "In range" if int(dock.get("inRange", 0)) == 1 else "Out of range"], 
			["Required Sailing", str(int(dock.get("level", 1)))], 
		] + lines
	var text: = ""
	for l in lines:
		text += "[color=#%s]%s: [/color][color=#ffffff]%s[/color]\n" % [KEY.to_html(false), l[0], l[1]]
	_stats.text = text
	var level: = int(side.levels[SAILING]) if side.levels.size() > SAILING else 1
	var roster: = "Players aboard: %d/%d\n" % [int(msg.get("n", 1)), int(msg.get("cap", 1))]
	for seat: Array in msg.get("crew", []):
		if seat.size() < 4:
			continue
		var roles: = int(seat[3])
		var role: = "Owner / Steering" if roles == 3 else "Owner" if roles == 1 else "Steering" if roles == 2 else "Passenger"
		roster += "\n%s\n%s\n" % [str(seat[2]), role]
	roster += "\nHired crew\n"
	var hired: Array = msg.get("hired", [])
	if hired.is_empty():
		roster += "Requires Sailing 40." if level < 40 else "No crew aboard. Recruit sailors and assign them with a Crew Registrar."
	for member: Array in hired:
		if member.size() >= 7:
			roster += "\n%s (H%d / D%d)\n%s\n" % [str(member[1]), int(member[5]), int(member[6]), ["Idle", "Trimming sails", "Hull repairs"][clampi(int(member[2]), 0, 2)]]
	if _crew.text != roster:
		_crew.text = roster



func _set_pulse(on: bool) -> void :
	if _log_button == null or on == (_pulse != null):
		return
	if _pulse != null:
		_pulse.kill()
		_pulse = null
		_paint_pulse(0.0)
	_log_button.tooltip_text = "Guide: press this to lower the salvaging hook" if on else "Captain's log, or tutorial guide while learning to sail"
	if on:
		_show(0)
		_pulse = side.create_tween().set_loops()
		_pulse.tween_method(_paint_pulse, 0.0, 1.0, 0.45)
		_pulse.tween_method(_paint_pulse, 1.0, 0.0, 0.45)


func _paint_pulse(w: float) -> void :
	var box: = _log_button.get_theme_stylebox("panel") as StyleBoxFlat
	box.bg_color = Color(0.29, 0.255, 0.21).lerp(Color(0.85, 0.08, 0.06), w)
	box.border_color = Color(0.02, 0.02, 0.01).lerp(Color(1, 0.35, 0.3), w)
	_log_label.label_settings.font_color = ORANGE.lerp(WHITE, w)


func _at_helm() -> bool:
	return int(_msg.get("atHelm", 0)) == 1



func _sails(step: int) -> void :
	var sails_set: = int(_msg.get("sailsSet", 0)) == 1
	var reverse: = int(_msg.get("reverse", 0)) == 1
	if step > 0:
		if int(_msg.get("driving", 0)) == 0 and _at_helm():
			command.emit("say /sail depart")
		command.emit("say /sail forward" if reverse else "say /sail set")
	elif sails_set:
		command.emit("say /sail unset")
	elif int(_msg.get("driving", 0)) == 1 and not reverse:
		command.emit("say /sail reverse")


func _show(i: int) -> void :
	_tab = i
	_title.text = ["Facilities", "Stats", "Crewmates"][i]
	for t in 3:
		(_views[t] as Control).visible = t == i
		(_tabs[t] as Panel).add_theme_stylebox_override("panel", _box(Color(0.286, 0.251, 0.204) if t == i else Color(0.17, 0.15, 0.125), Color(0, 0, 0), 1, 0, true))



func _box(fill: Color, line: Color, width: int, radius: int, tab: = false) -> StyleBoxFlat:
	var b: = StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = line
	b.set_border_width_all(width)
	if tab:
		b.corner_radius_top_left = 7
		b.corner_radius_top_right = 7
	else:
		b.set_corner_radius_all(radius)
	return b



func _frame(parent: Control, rect: Rect2, plain: = false) -> Panel:
	var back: = Panel.new()
	back.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, plain))
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.position = rect.position
	back.size = rect.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE if plain else Control.MOUSE_FILTER_STOP
	parent.add_child(back)
	return back



func _plate(parent: Control, rect: Rect2, tip: String, click: Callable) -> Panel:
	var back: = _frame(parent, rect)
	back.tooltip_text = tip
	back.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			click.call()
			back.accept_event())
	return back



func _text_plate(parent: Control, rect: Rect2, text: String, tip: String, line: String) -> Panel:
	var plate: = _plate(parent, rect, tip, func(): command.emit(line))
	var label: Label = side._label(text, "p11" if rect.size.y < 20 else "p12", ORANGE)
	label.name = "text"
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.add_child(label)
	return plate



func _row(parent: Control, y: float, tip: String, click: Callable) -> ColorRect:
	var row: = ColorRect.new()
	row.color = Color(0, 0, 0, 0)
	row.position = Vector2(1, y)
	row.size = Vector2(113, 28)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			click.call()
			row.accept_event())
	parent.add_child(row)
	return row


func _row_label(row: Control, text: String) -> Label:
	var l: Label = side._label(text, "p12", KEY)
	l.position = Vector2(34, 0)
	l.size = Vector2(78, 28)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	return l


func _icon(parent: Control, sprite: String, rect: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = side._sprite(sprite)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

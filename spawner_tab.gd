extends ScrollContainer





const PRESET_FILE: = "user://spawner_presets.json"
const LAST_FILE: = "user://spawner_last.json"
const PATTERNS: = [["sides", "From the sides (another side each wave)"], ["ring", "Surround (all around)"], 
	["front", "From where the camera looks"], ["scatter", "Scatter (everywhere nearby)"], ["line", "Battle line (ranks across)"]]
const BEHAVIOURS: = [["chase", "Run at you"], ["hold", "Hold until you come close"], ["charge", "Wait, then all charge together"]]
const MODES: = [["waves", "Waves"], ["trickle", "Trickle (a steady stream)"]]

var crowd: Node3D
var npc_names: = {}
var send: Callable
var cfg: = {}
var real_mode: = false

var _fields: = {}
var _mix_box: VBoxContainer
var _search: LineEdit
var _list: ItemList
var _list_ids: Array = []
var _status: Label
var _mode_opt: OptionButton
var _preset_name: LineEdit
var _preset_opt: OptionButton


func _ready() -> void :
	name = "Spawner"
	cfg = crowd.default_config()
	_load_last()
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	add_child(v)


	var setup: = _card(v, "Setup")
	var top: = HFlowContainer.new()
	_mode_opt = OptionButton.new()
	_mode_opt.add_item("Crowd (client only, up to 4000)")
	_mode_opt.add_item("Real mobs (server: first monster only, real drops)")
	_mode_opt.item_selected.connect( func(i): real_mode = i == 1)
	top.add_child(_mode_opt)
	_preset_name = LineEdit.new()
	_preset_name.placeholder_text = "preset name"
	_preset_name.custom_minimum_size = Vector2(150, 0)
	top.add_child(_preset_name)
	top.add_child(_button("Save", _save_preset))
	_preset_opt = OptionButton.new()
	_preset_opt.custom_minimum_size = Vector2(150, 0)
	top.add_child(_preset_opt)
	top.add_child(_button("Load", _load_preset))
	top.add_child(_button("Delete", _delete_preset))
	setup.add_child(top)
	var go: = HBoxContainer.new()
	go.add_child(_button("START", _start))
	go.add_child(_button("STOP", _stop))
	setup.add_child(go)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "Pick monsters below (double click a name to add it), then START. Damage and hit sizes are in the Player section."
	setup.add_child(_status)


	var mon: = _card(v, "Monsters (a monster's weight decides how often it is picked)")
	var pick: = HFlowContainer.new()
	_search = LineEdit.new()
	_search.placeholder_text = "search every monster by name..."
	_search.custom_minimum_size = Vector2(280, 0)
	_search.text_changed.connect( func(_t): _fill_list())
	pick.add_child(_search)
	pick.add_child(_button("Add to mix", _add_selected))
	pick.add_child(_button("+ Goblins (8 variants)", func():
		for id in crowd.GOBLINS:
			_add_monster(int(id))))
	pick.add_child(_button("Clear mix", func():
		cfg["mix"] = []
		_rebuild_mix()))
	mon.add_child(pick)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(0, 150)
	_list.item_activated.connect( func(i): _add_monster(int(_list_ids[i])))
	mon.add_child(_list)
	_mix_box = VBoxContainer.new()
	mon.add_child(_mix_box)


	var how: = _card(v, "How many, how often, how long")
	var q: = HFlowContainer.new()
	_opt(q, "mode", "Spawn", MODES)
	_spin(q, "total", "Total (0 = endless trickle)", 0, 4000, 10)
	_spin(q, "waves", "Waves", 1, 200, 1)
	_spin(q, "every", "Every (s)", 0.5, 300, 0.5)
	_spin(q, "growth", "Growth per wave (x)", 0.5, 3.0, 0.05)
	_spin(q, "rate", "Trickle per second", 0.5, 300, 0.5)
	_spin(q, "max_alive", "Most alive at once", 50, 4000, 50)
	_spin(q, "limit", "Time limit (s, 0 = none)", 0, 3600, 5)
	how.add_child(q)


	var where: = _card(v, "Where they appear")
	var wr: = HFlowContainer.new()
	_opt(wr, "pattern", "Pattern", PATTERNS)
	_spin(wr, "rmin", "Distance min", 3, 80, 1)
	_spin(wr, "rmax", "Distance max", 4, 100, 1)
	_spin(wr, "width", "Spread (degrees each side)", 5, 180, 5)
	_spin(wr, "stagger", "Stream in over (s)", 0, 20, 0.5)
	where.add_child(wr)


	var act: = _card(v, "How they act, and when it ends")
	var ar: = HFlowContainer.new()
	_opt(ar, "behaviour", "Behaviour", BEHAVIOURS)
	_spin(ar, "aggro", "Wake up within (tiles)", 2, 60, 1)
	_spin(ar, "speed_mult", "Speed x", 0.2, 4.0, 0.05)
	_spin(ar, "hp_mult", "Hit points x", 0.1, 50.0, 0.1)
	_spin(ar, "scale_mult", "Size x", 0.3, 6.0, 0.05)
	act.add_child(ar)
	var er: = HFlowContainer.new()
	_check(er, "end_on_death", "End when I die")
	_check(er, "dismiss_on_time", "Remove the rest when time is up")
	act.add_child(er)

	crowd.message.connect( func(t): _status.text = t)
	crowd.finished.connect( func(slain, total, reason): _status.text = "Finished (%s): %d of %d slain." % [reason, slain, total])
	_fill_list()
	_refresh_presets()
	_apply_to_ui()




func _button(text: String, cb: Callable) -> Button:
	var b: = Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b


func _header(text: String) -> Label:
	var l: = Label.new()
	l.text = "\n" + text
	return l


func _card(parent: Control, title_text: String) -> VBoxContainer:
	var card: = PanelContainer.new()
	card.theme_type_variation = "Card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m: = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	var body: = VBoxContainer.new()
	var h: = Label.new()
	h.text = title_text
	h.add_theme_font_size_override("font_size", 17)
	h.add_theme_color_override("font_color", Color(0.55, 0.75, 1.0))
	body.add_child(h)
	m.add_child(body)
	card.add_child(m)
	parent.add_child(card)
	return body


func _spin(parent: Control, key: String, label: String, lo: float, hi: float, step: float) -> void :
	var row: = HBoxContainer.new()
	var l: = Label.new()
	l.text = " " + label
	row.add_child(l)
	var sb: = SpinBox.new()
	sb.min_value = lo
	sb.max_value = hi
	sb.step = step
	sb.custom_minimum_size = Vector2(90, 0)
	sb.value_changed.connect( func(val): cfg[key] = val)
	row.add_child(sb)
	parent.add_child(row)
	_fields[key] = {"kind": "spin", "node": sb}


func _opt(parent: Control, key: String, label: String, options: Array) -> void :
	var row: = HBoxContainer.new()
	var l: = Label.new()
	l.text = " " + label
	row.add_child(l)
	var ob: = OptionButton.new()
	var keys: = []
	for o in options:
		ob.add_item(String(o[1]))
		keys.append(String(o[0]))
	ob.item_selected.connect( func(i): cfg[key] = keys[i])
	row.add_child(ob)
	parent.add_child(row)
	_fields[key] = {"kind": "opt", "node": ob, "keys": keys}


func _check(parent: Control, key: String, label: String) -> void :
	var cb: = CheckButton.new()
	cb.text = label
	cb.toggled.connect( func(on): cfg[key] = on)
	parent.add_child(cb)
	_fields[key] = {"kind": "check", "node": cb}



func _apply_to_ui() -> void :
	for key in _fields:
		var f: Dictionary = _fields[key]
		if not cfg.has(key):
			continue
		match String(f["kind"]):
			"spin":
				(f["node"] as SpinBox).set_value_no_signal(float(cfg[key]))
			"opt":
				var idx: int = (f["keys"] as Array).find(String(cfg[key]))
				(f["node"] as OptionButton).selected = maxi(idx, 0)
			"check":
				(f["node"] as CheckButton).set_pressed_no_signal(bool(cfg[key]))
	_mode_opt.selected = 1 if real_mode else 0
	_rebuild_mix()




func _fill_list() -> void :
	_list.clear()
	_list_ids.clear()
	var q: = _search.text.strip_edges().to_lower()
	var shown: = 0
	var ids: = npc_names.keys()
	ids.sort()
	for id in ids:
		var nm: = String(npc_names[id])
		if nm == "" or nm == "null":
			continue
		if q != "" and not (q in nm.to_lower() or q == str(id)):
			continue
		_list.add_item("%s  (%d)" % [nm, int(id)])
		_list_ids.append(int(id))
		shown += 1
		if shown >= 300:
			break


func _add_selected() -> void :
	for i in _list.get_selected_items():
		_add_monster(int(_list_ids[i]))


func _add_monster(id: int) -> void :
	for e in cfg["mix"]:
		if int(e["id"]) == id:
			e["w"] = float(e["w"]) + 1.0
			_rebuild_mix()
			return
	cfg["mix"].append({"id": id, "w": 1.0, "hp": 5, "scale": 1.0})
	_rebuild_mix()


func _rebuild_mix() -> void :
	for c in _mix_box.get_children():
		c.queue_free()
	var head: = Label.new()
	head.text = "Mix: %d monster type(s)   (weight / hit points / size)" % (cfg["mix"] as Array).size()
	_mix_box.add_child(head)
	for e in cfg["mix"]:
		var entry: Dictionary = e
		var row: = HBoxContainer.new()
		var l: = Label.new()
		l.text = "%s (%d)" % [String(npc_names.get(int(entry["id"]), "npc")), int(entry["id"])]
		l.custom_minimum_size = Vector2(230, 0)
		row.add_child(l)
		row.add_child(_mix_spin(entry, "w", 0, 1000, 1, "weight"))
		row.add_child(_mix_spin(entry, "hp", 1, 5000, 1, "hp"))
		row.add_child(_mix_spin(entry, "scale", 0.2, 8.0, 0.05, "size"))
		row.add_child(_button("remove", func():
			(cfg["mix"] as Array).erase(entry)
			_rebuild_mix()))
		_mix_box.add_child(row)


func _mix_spin(entry: Dictionary, key: String, lo: float, hi: float, step: float, label: String) -> Control:
	var row: = HBoxContainer.new()
	var l: = Label.new()
	l.text = " " + label
	row.add_child(l)
	var sb: = SpinBox.new()
	sb.min_value = lo
	sb.max_value = hi
	sb.step = step
	sb.value = float(entry[key])
	sb.custom_minimum_size = Vector2(80, 0)
	sb.value_changed.connect( func(val): entry[key] = val)
	row.add_child(sb)
	return row




func _start() -> void :
	_save_last()
	if (cfg["mix"] as Array).is_empty():
		_status.text = "The mix is empty: search a monster and add it first."
		return
	if real_mode:
		var first: Dictionary = (cfg["mix"] as Array)[0]
		var total: = mini(int(cfg["total"]), 400)
		if send.is_valid():
			send.call("devhorde %d %d %d %d" % [maxi(total, 1), int(cfg["waves"]), int(cfg["every"]), int(first["id"])], 
				"Real horde of %s: %d in %d waves (the server runs them)" % [String(npc_names.get(int(first["id"]), "npc")), total, int(cfg["waves"])])
		_status.text = "Real mobs started (server side, at most 400, first monster only)."
		return
	crowd.start_config(cfg.duplicate(true))
	_status.text = "Started."


func _stop() -> void :
	if real_mode and send.is_valid():
		send.call("devhorde 0 1 1", "Horde stopped")
	crowd.stop()
	_status.text = "Stopped."




func _read(path: String) -> Dictionary:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else {}


func _write(path: String, d: Dictionary) -> void :
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


func _clean(raw: Dictionary) -> Dictionary:
	var out: Dictionary = crowd.default_config()
	for k in raw:
		if out.has(k) and k != "mix":
			out[k] = raw[k]
	if raw.has("mix") and typeof(raw["mix"]) == TYPE_ARRAY:
		var mix: = []
		for e in raw["mix"]:
			if typeof(e) == TYPE_DICTIONARY and e.has("id"):
				mix.append({"id": int(e["id"]), "w": float(e.get("w", 1.0)), "hp": int(e.get("hp", 5)), "scale": float(e.get("scale", 1.0))})
		out["mix"] = mix
	return out


func _save_last() -> void :
	var d: Dictionary = cfg.duplicate(true)
	d["real_mode"] = real_mode
	_write(LAST_FILE, d)


func _load_last() -> void :
	var d: = _read(LAST_FILE)
	if d.is_empty():
		return
	real_mode = bool(d.get("real_mode", false))
	cfg = _clean(d)


func _refresh_presets() -> void :
	_preset_opt.clear()
	for n in _read(PRESET_FILE).keys():
		_preset_opt.add_item(String(n))


func _save_preset() -> void :
	var n: = _preset_name.text.strip_edges()
	if n == "":
		_status.text = "Type a preset name first."
		return
	var all: = _read(PRESET_FILE)
	all[n] = cfg.duplicate(true)
	_write(PRESET_FILE, all)
	_refresh_presets()
	_status.text = "Saved preset '%s'." % n


func _load_preset() -> void :
	if _preset_opt.selected < 0:
		return
	var n: = _preset_opt.get_item_text(_preset_opt.selected)
	var all: = _read(PRESET_FILE)
	if all.has(n):
		cfg = _clean(all[n])
		_apply_to_ui()
		_status.text = "Loaded preset '%s'." % n


func _delete_preset() -> void :
	if _preset_opt.selected < 0:
		return
	var n: = _preset_opt.get_item_text(_preset_opt.selected)
	var all: = _read(PRESET_FILE)
	all.erase(n)
	_write(PRESET_FILE, all)
	_refresh_presets()

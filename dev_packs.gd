extends RefCounted







const ROWS: = [
	["windup", "Wind-up (x swing time)", 0.02, 1.5, 0.01, "Before the hit window opens. A multiple of the weapon's own swing time, so a slower weapon is slower here too."], 
	["active", "Active window (x swing time)", 0.05, 1.0, 0.01, "How long the hit can land."], 
	["recovery", "Recovery (x swing time)", 0.0, 2.0, 0.01, "After the hit window, before anything else can start."], 
	["combo", "Combo input window (s)", 0.0, 2.0, 0.05, "Seconds after the attack ends in which the next click continues the chain."], 
	["whiff", "Whiff recovery (x swing time)", 0.0, 1.0, 0.01, "Added to the recovery when the attack touched nothing."], 
	["commit", "No dodge after the hit window (x swing time)", 0.0, 1.0, 0.01, "From the end of the wind-up until this long after the hit window closes, a dodge can not cancel it. 0 = free. Heavies start at 0.2."], 
	["branch", "A heavy may cut in from (0 - 1 of the attack)", 0.0, 1.0, 0.01, "1 = only when the attack is over. Never before the hit window has closed."], 
	["arc", "Hitbox arc (degrees)", 5.0, 360.0, 5.0, "Wide for a slash, narrow for a thrust or an overhead."], 
	["reach", "Reach (x the weapon's)", 0.2, 3.0, 0.05, ""], 
	["offset", "Hitbox starts this far ahead (tiles)", 0.0, 2.0, 0.05, ""], 
	["stam", "Stamina cost", 0.0, 50.0, 0.5, "Times the type's weight."], 
	["guard", "Guard pressure (x)", 0.0, 6.0, 0.1, "Blocking it costs the blocker this much more stamina."], 
	["move", "Movement speed during it (x)", 0.0, 1.5, 0.05, ""], 
	["lunge", "Step forward (tiles)", 0.0, 4.0, 0.1, ""], 
	["hop", "Jump height (tiles, drawn only)", 0.0, 2.5, 0.05, "The fighter leaves the ground by this much until its hit lands. The hit is judged on the ground as ever."], 
	["animspeed", "Animation speed (x)", 0.3, 3.0, 0.05, "How fast its animation plays on top of fitting the attack's length. Drawn only."], 
	["hitstop", "Hitstop (ms)", 0.0, 200.0, 5.0, "How long both fighters hold when this attack lands. 0 = what the weapon's weight gives. Drawn only."], 
	["input", "Input window opens at (0 - 1 of the attack)", 0.0, 1.0, 0.05, "A click before this point is lost; a click from it on is kept and starts the next attack the moment this one ends."], 
	["blend", "Blend into it (s)", 0.01, 0.5, 0.01, "How long the pose cross-fades from whatever was playing when this attack starts. Drawn only."]]

var combat
var packs: Array = []
var _pick: OptionButton
var _info: Label
var _list: VBoxContainer
var _playing: = 0
var _open: = {}
var _rows: = {}
var _now: = ""
var _my_rows: Array = []


func _init(c, parent: Control) -> void :
	combat = c
	var body: VBoxContainer = c._card(parent, "Attacks and animation pack", "Open a light or heavy attack below to change damage, timing, stamina and hitbox live. Attack numbers are shared by weapons using that chain; the Damage and Pace cards apply to this type or single weapon.")
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_pick = OptionButton.new()
	_pick.focus_mode = Control.FOCUS_NONE
	_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pick.clip_text = true
	_pick.item_selected.connect(_on_pick)
	row.add_child(_pick)
	row.add_child(c._button("Play the chain", _play))
	body.add_child(row)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 12)
	_info.add_theme_color_override("font_color", c.DIM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_info)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	body.add_child(_list)


func on_packs(m: Dictionary) -> void :
	packs = m.get("p", [])
	refresh()


func _current() -> String:
	return str((combat.swaps.get(combat.cls, {}) as Dictionary).get("pack", ""))


func _attacks(pack: String) -> Array:
	if pack == "":
		return combat._prof_data.get(combat._class_of(combat.cls), []) if combat._family() == "moveset" else []
	for set in combat._prof_sets:
		if (set as Dictionary).has("pack." + pack):
			return set["pack." + pack]
	return []


func refresh() -> void :
	if _pick == null:
		return
	var cur: = _current()
	_pick.clear()
	_pick.add_item("None: the weapon's own swing")
	_pick.set_item_metadata(0, "")
	for p in packs:
		_pick.add_item("%s  (%d lights, %d heavies)" % [str(p[1]), int(p[2]), int(p[3])])
		_pick.set_item_metadata(_pick.item_count - 1, str(p[0]))
		if str(p[0]) == cur:
			_pick.select(_pick.item_count - 1)
	if cur == "":
		_pick.select(0)
	var weapon_group: bool = combat._is_weapon_group(combat.cls)
	_pick.disabled = not weapon_group
	if not weapon_group:
		_info.text = "Packs go on a weapon type or one weapon (pick one in the list)."
	elif cur == "":
		_info.text = "Built-in chain: open a light or heavy below for its live numbers." if not _attacks(cur).is_empty() else "No active chain. Use the Damage and Pace cards for ordinary attacks; charged attacks also use Combat > Movement and stamina > Power attack."
	else:
		_info.text = "Clicks run the lights in order and round again; a held click is the heavy. Open an attack for its numbers. A pack's attacks are shared: every type playing the pack gets the same numbers."
	for k in _my_rows:
		combat._rows.erase(k)
	_my_rows.clear()
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	_rows.clear()
	for a in _attacks(cur):
		var id: = str(a.get("id", ""))
		var b: = Button.new()
		_rows[id] = [b, a]
		_label(id)
		b.tooltip_text = "Its numbers: the tuning group " + id
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.pressed.connect( func():
			_open[id] = not _open.get(id, false)
			refresh())
		_list.add_child(b)
		if _open.get(id, false):
			var box: = VBoxContainer.new()
			box.add_theme_constant_override("separation", 2)
			_list.add_child(box)
			for r in ROWS:
				combat._row(box, func(): return id, str(r[0]), str(r[1]), float(r[2]), float(r[3]), float(r[4]), str(r[5]))
				_my_rows.append("%s/%s" % [id, str(r[0])])


func _name(a: Dictionary) -> String:
	var from: = str(a.get("from", ""))
	if from == "dodge":
		return "Out of a roll"
	if from == "back":
		return "Out of a backstep"
	if from == "run":
		return "Running heavy" if str(a.get("type", "")) == "heavy" else "Running"
	if str(a.get("type", "")) == "heavy":
		return "Heavy"
	return "Light %d" % (int(a.get("stage", 0)) + 1)


func _on_pick(i: int) -> void :
	var id: = str(_pick.get_item_metadata(i))
	combat.command.emit("animset %s pack %s" % [combat.cls, id if id != "" else "-"])



func _label(id: String) -> void :
	if not _rows.has(id):
		return
	var b: Button = _rows[id][0]
	var a: Dictionary = _rows[id][1]
	b.text = "%s %s   %s%s" % ["v" if _open.get(id, false) else ">", _name(a), combat._attack_clip(a), "   < playing" if id == _now else ""]




func _play() -> void :
	if combat.preview == null:
		return
	_playing += 1
	var me: = _playing
	var all: = _attacks(_current())
	var order: Array = []
	for lap in 2:
		for a in all:
			if str(a.get("type", "")) != "heavy" and str(a.get("from", "")) == "":
				order.append(a)
	for a in all:
		if str(a.get("type", "")) == "heavy" and str(a.get("from", "")) == "":
			order.append(a)
	var ch = combat.preview.get("_ch")
	for a in order:
		if me != _playing:
			return
		var anim: String = combat._attack_clip(a)
		var before: = _now
		_now = str(a.get("id", ""))
		_label(before)
		_label(_now)
		combat.preview.show_anim(anim)
		var secs: = 1.0
		if ch != null and ch.has_method("anim_length"):
			secs = float(ch.anim_length(anim))
		await combat.get_tree().create_timer(clampf(secs, 0.3, 4.0)).timeout
	if me == _playing:
		var last: = _now
		_now = ""
		_label(last)
		combat._preview_idle()

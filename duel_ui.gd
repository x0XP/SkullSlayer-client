extends Control







signal command(line: String)
signal panel_toggled(open: bool)

const GOLD: = Color(0.95, 0.8, 0.42)
const Binds: = preload("res://binds.gd")
const TEAM_BLUE: = Color(0.45, 0.65, 1.0)
const TEAM_GREEN: = Color(0.45, 1.0, 0.45)
const TEAM_RED: = Color(1.0, 0.38, 0.33)
const LADDERS: = [["pure", "LMS Pure"], ["zerker", "LMS Zerker"], ["max", "LMS Max/Med"], ["f2p", "F2P"]]
const TOURNEY_KITS: = [["tpure", "1 Def Pure"], ["tzerker", "Zerker"], ["f2ppure", "F2P Pure"], ["nh", "Max NH"], ["veng", "Max Vengeance"], ["void", "Tribrid Void"]]

var items_ui: Node:
	set(v):
		items_ui = v
		if _panel != null:
			_panel.items_ui = v
var npcs: Node:
	set(v):
		npcs = v
		if _panel != null:
			_panel.npcs = v
var devwin: Node:
	set(v):
		devwin = v
		if _panel != null:
			_panel.devwin = v
var near: = false
var in_match: = false
var queued: = ""
var queue_ui: Control
var _queued_size: = 1
var my_name: = ""
var _s: = 1.0
var _hint: Label
var _panel: Control
var _line: Label
var notify: Control
var _ask: Label
var _ask_from: = ""
var _ask_kind: = ""
var _ask_left: = 0.0
var _count_to: = 0.0
var _count_kind: = ""
var _round_left: = 0.0
var _score: = ""
var _over_left: = 0.0
var _roster: Array = []
var _down: = {}
var _spec: = ""
var _spec_label: Label
var _spec_check: = 0.0


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint = _text(22, Color(1, 1, 1))
	_hint.text = "F   PvP Arena"
	_hint.visible = false
	_line = _text(20, Color(1.0, 0.92, 0.7))
	_ask = _text(22, Color(1.0, 0.9, 0.6))
	for l in [_line, _ask]:
		l.visible = false
	_spec_label = _text(22, Color(1.0, 0.92, 0.7))
	_spec_label.visible = false
	_build_panel()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _text(size: int, col: Color) -> Label:
	var l: = Label.new()
	l.set_meta("px", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preload("res://ui_font.gd").hud(l, 24, col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _build_panel() -> void :
	_panel = preload("res://pvp_portal_ui.gd").new()
	_panel.z_index = 100
	_panel.items_ui = items_ui
	_panel.npcs = npcs
	_panel.devwin = devwin
	_panel.command.connect( func(l: String): command.emit(l))
	_panel.close_asked.connect( func(): set_panel(false))
	add_child(_panel)


func _layout() -> void :
	var vp: = get_viewport().get_visible_rect().size
	_s = clampf(preload("res://ui_scale.gd").screen(941.0), 0.6, 4.0)
	var s: = _s
	for l in [_hint, _line, _ask, _spec_label]:
		preload("res://ui_font.gd").resize(l, preload("res://ui_font.gd").snap(float(l.get_meta("px")) * s))
		(l as Label).size = Vector2(vp.x, float(l.get_meta("px")) * s * 1.5)
	_line.position = Vector2(0, 62.0 * s)
	_ask.position = Vector2(0, vp.y * 0.34)
	_hint.position = Vector2(0, vp.y * 0.7)
	_spec_label.position = Vector2(0, vp.y * 0.86)


func _ladder_name(id: String) -> String:
	for l in LADDERS + TOURNEY_KITS:
		if l[0] == id:
			return l[1]
	return "Custom" if id == "custom" else id



func on_players(msg: Dictionary) -> void :
	_panel.on_players(msg)



func on_watch(msg: Dictionary) -> void :
	_panel.on_watch(msg)


func can_open() -> bool:
	return near and not in_match


func set_panel(on: bool) -> void :
	if on == _panel.visible or (on and not can_open()):
		return
	if on:
		_to_front()
		_panel.opened()
	else:
		_panel.visible = false
	panel_toggled.emit(on)


func panel_open() -> bool:
	return _panel.visible




func _to_front() -> void :
	var p: = get_parent()
	if p != null:
		p.move_child(self, p.get_child_count() - 1)


func asking() -> bool:
	return _ask.visible



func ffa_joined() -> void :
	_panel.ffa_joined()
	set_panel(false)



func kits() -> Array:
	return _panel.kits if _panel != null else []



func in_party() -> bool:
	return _panel != null and (_panel.party.get("members", []) as Array).size() > 1


func leave_party() -> void :
	command.emit("duel party leave")



func answer(yes: bool) -> void :
	if not _ask.visible:
		return
	if _ask_kind == "party":
		command.emit("duel party %s %s" % ["accept" if yes else "decline", _ask_from.replace(" ", "_")])
	else:
		command.emit("duel %s %s" % ["accept" if yes else "decline", _ask_from.replace(" ", "_")])
	_ask.visible = false


func dismiss_party_invite(from: String) -> void :
	if _ask_kind == "party" and _ask_from == from:
		_ask.visible = false
		_ask_left = 0




func spectating() -> bool:
	return _spec != ""


func _start_spec() -> void :
	_spec = ""
	cycle_spec(1)



func cycle_spec(dir: int) -> void :
	var alive: Array = []
	for nm in _roster:
		if not _down.has(nm):
			alive.append(nm)
	if alive.is_empty():
		_stop_spec()
		return
	var at: = alive.find(_spec)
	_spec = str(alive[posmod(at + dir if at >= 0 else 0, alive.size())])
	_follow_spec()


func _follow_spec() -> void :
	if _spec == "" or npcs == null or npcs.player == null:
		return
	npcs.player.set("spectate", npcs.node_of_player(_spec))
	_spec_label.text = "Watching %s        Left / Right  switch" % _spec.capitalize()
	_spec_label.visible = true


func _stop_spec() -> void :
	_spec = ""
	if _spec_label != null:
		_spec_label.visible = false
	if npcs != null and npcs.player != null:
		npcs.player.set("spectate", null)




func reset() -> void :
	in_match = false
	queued = ""
	_score = ""
	_count_kind = ""
	_round_left = 0.0
	_over_left = 0.0
	_ask_left = 0.0
	_ask.visible = false
	notify.banner_clear()
	set_panel(false)
	_panel.reset()
	_stop_spec()
	_roster = []
	_down.clear()
	if queue_ui != null:
		queue_ui.reset()
	if npcs != null:
		npcs.set_team_tints({})
	_update_line()



func say(text: String) -> void :
	_show("", text, 3.0)


func _show(big: String, small: String, secs: float, col: = GOLD) -> void :
	notify.banner(big, small, secs, col)



func _team_names(mates: Array, foes: Array, size: int) -> void :
	if npcs == null:
		return
	var tints: = {}
	if size >= 2:
		for nm in mates:
			tints[str(nm).to_lower()] = TEAM_GREEN if size >= 3 else TEAM_BLUE
		for nm in foes:
			tints[str(nm).to_lower()] = TEAM_RED
	npcs.set_team_tints(tints)


func _arena_name(key: String) -> String:
	match key:
		"skull":
			return "Skullslayer Arena"
		"emir":
			return "Emir's Arena"
	return "Duel Ring"



func on_duel(m: Dictionary) -> void :
	_panel.on_duel(m)
	if queue_ui != null:
		queue_ui.on_duel(m)
	match str(m.get("state", "")):
		"queued":
			queued = str(m.get("ladder", ""))
			_queued_size = int(m.get("size", 1))
		"idle":
			queued = ""
			var why: = str(m.get("why", ""))
			if not _panel.visible:
				if why == "gone":
					_show("Match cancelled", "%s left. Back in the queue." % str(m.get("by", "The other player")), 3.0, Color(0.9, 0.7, 0.5))
					_count_kind = ""
				elif why == "party":
					_show("", "Your party changed: the queue was cancelled.", 3.0)
		"err":
			if not _panel.visible:
				_show("", str(m.get("msg", "")), 3.0)
		"declined":
			if not _panel.visible:
				_show("", "%s declined your challenge." % str(m.get("by", "")), 3.0)
		"pdeclined":
			if not _panel.visible:
				_show("", "%s declined your invitation." % str(m.get("by", "")), 3.0)
		"party":
			var pwhy: = str(m.get("why", ""))
			if not _panel.visible and pwhy != "":
				_show("", pwhy + ".", 3.0)
		"challenged":
			_ask_kind = "duel"
			_ask_from = str(m.get("from", ""))
			_ask_left = float(m.get("secs", 20))
			_ask.set_meta("what", "%s duel in the %s" % [_ladder_name(str(m.get("ladder", ""))), _arena_name(str(m.get("arena", "ring")))])
			_ask.visible = true
		"pinvited":
			_ask_kind = "party"
			_ask_from = str(m.get("from", ""))
			_ask_left = float(m.get("secs", 20))
			_ask.visible = true
		"down":
			var gone: = str(m.get("who", "")).to_lower()
			_down[gone] = true
			if gone == my_name.to_lower():
				_start_spec()
			elif _spec != "" and gone == _spec:
				cycle_spec(1)
			if bool(m.get("left", false)):
				say("%s left the match" % str(m.get("who", "")))
			else:
				say("%s is down%s" % [str(m.get("who", "")), " (your team)" if bool(m.get("mine", false)) else ""])
		"found":
			queued = ""
			_roster = []
			for nm in m.get("mates", []) + m.get("foes", []):
				_roster.append(str(nm).to_lower())
			_down.clear()
			_stop_spec()
			set_panel(false)
			_ask.visible = false
			var mates: Array = m.get("mates", [])
			_team_names(mates, m.get("foes", []), int(m.get("size", 1)))
			var with_mates: = ("   with %s" % ", ".join(mates)) if not mates.is_empty() else ""
			var size: = int(m.get("size", 1))
			_show("Match found", "%dv%d   %s%s   -   %s   -   %s" % [size, size, str(m.get("vs", "")), with_mates, _ladder_name(str(m.get("ladder", ""))), _arena_name(str(m.get("arena", "ring")))], 
				float(m.get("secs", 5)) + 0.5)
			_count_to = float(m.get("secs", 5))
			_count_kind = "found"
		"round":
			_down.clear()
			_stop_spec()
			in_match = true
			queued = ""
			set_panel(false)
			_score = "%d : %d" % [int(m.get("you", 0)), int(m.get("them", 0))]
			_line.set_meta("vs", str(m.get("vs", "")))
			_line.set_meta("n", int(m.get("n", 1)))
			_show("Round %d" % int(m.get("n", 1)), "You  %s  %s" % [_score, str(m.get("vs", ""))], float(m.get("in", 3)) + 1.2)
			_count_to = float(m.get("in", 3))
			_count_kind = "round"
			_round_left = float(m.get("secs", 240)) + float(m.get("in", 3))
		"roundend":
			_stop_spec()
			var won: = int(m.get("won", 0))
			_score = "%d : %d" % [int(m.get("you", 0)), int(m.get("them", 0))]
			var why: = "Time!  " if str(m.get("why", "")) == "time" else ""
			_show(why + ("Round won" if won > 0 else ("Round lost" if won < 0 else "Round drawn")), "You  %s  %s" % [_score, str(_line.get_meta("vs", ""))], 2.6, 
				Color(0.55, 1.0, 0.55) if won > 0 else (Color(1.0, 0.45, 0.4) if won < 0 else Color(0.9, 0.9, 0.9)))
			_count_kind = ""
			_round_left = 0.0
		"over":
			var res: = int(m.get("result", 0))
			var how: = "  (forfeit)" if str(m.get("why", "")) == "forfeit" else ""
			_show("VICTORY" if res > 0 else ("DEFEAT" if res < 0 else "DRAW"), 
				"%d : %d   against %s   -   %s%s" % [int(m.get("you", 0)), int(m.get("them", 0)), str(m.get("vs", "")), _ladder_name(str(m.get("ladder", ""))), how], 5.0, 
				GOLD if res > 0 else (Color(1.0, 0.45, 0.4) if res < 0 else Color(0.9, 0.9, 0.9)))
			_count_kind = ""
			_round_left = 0.0
			_over_left = 1.0
			_stop_spec()
			_roster = []
			_team_names([], [], 1)
	_update_line()


func _update_line() -> void :
	if in_match:
		var secs: = int(maxf(_round_left, 0.0))
		_line.text = "Round %d      You  %s  %s      %d:%02d" % [int(_line.get_meta("n", 1)), _score, str(_line.get_meta("vs", "")), secs / 60, secs % 60]
		_line.visible = true
	elif queued != "":
		_line.text = "In the %dv%d %s queue: waiting for a match" % [_queued_size, _queued_size, _ladder_name(queued)]
		_line.visible = true
	else:
		_line.visible = false


func _process(delta: float) -> void :
	if _spec != "":
		_spec_check -= delta
		if _spec_check <= 0.0:
			_spec_check = 0.25
			_follow_spec()
	_hint.visible = near and not in_match and not _panel.visible and not notify.banner_visible()
	if _hint.visible:
		_hint.text = "%s   PvP Arena" % Binds.key_name("use")
	if _panel.visible and not near:
		set_panel(false)
	if _ask.visible:
		_ask_left -= delta
		if _ask_kind == "party":
			_ask.text = "%s invites you to their party        %s  accept        %s  decline        (%d)" % [_ask_from, Binds.key_name("yes"), Binds.key_name("no"), int(ceil(_ask_left))]
		else:
			_ask.text = "%s challenges you to a %s        %s  accept        %s  decline        (%d)" % [_ask_from, str(_ask.get_meta("what", "")), Binds.key_name("yes"), Binds.key_name("no"), int(ceil(_ask_left))]
		if _ask_left <= 0.0:
			_ask.visible = false
	if _count_kind != "":
		_count_to -= delta
		if _count_kind == "found":
			notify.banner_text("Match found   %d" % int(ceil(maxf(_count_to, 0.0))))
		elif _count_kind == "round":
			if _count_to > 0.0:
				notify.banner_small("%d" % int(ceil(_count_to)))
			else:
				notify.banner("FIGHT!", "", 0.9, GOLD)
				_count_kind = ""
	if _over_left > 0.0:
		_over_left -= delta
		if _over_left <= 0.0:
			in_match = false
			_update_line()
	if in_match and _round_left > 0.0:
		_round_left -= delta
		_update_line()

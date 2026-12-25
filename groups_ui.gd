extends RefCounted

const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Lair: = preload("res://lair_mode_ui.gd")
const INK: = Color8(255, 152, 31)
var side: Control
var send: Callable
var ask: Callable
var menu: Callable
var chat: Callable
var state: = {}
var mode: = "channel"
var page: Control
var heading: Label
var info: Label
var rows: VBoxContainer
var actions: Control
var controls: = {}
var primary: Button
var settings: Button

const CLOAKS: = [25712, 25714, 25715, 25716, 25717, 25718, 25719, 25720]
const VEXILLA: = [25721, 25723, 25724, 25725, 25726, 25727, 25728, 25729]

const RANKS: = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 110, 115, 120, 124, 125, 126]
const FIXED: = {100: -2, 125: -3, 126: -4}
const OWNER: = 126
const RECRUIT_TITLE: = 24

const PERMS: = [["permissions", "Permission access"], ["titles", "Edit rank titles"], ["assign", "Assign member ranks"], ["recruit", "Recruitment"], 
	["expel", "Expel members"], ["icons", "Icons"], ["profile", "Edit public profile"], ["hall", "Enter clan hall"], ["coffer", "Withdraw from coffer"], 
	["partydeposit", "Deposit in the party chest"], ["partylever", "Pull the party chest lever"], ["partydrops", "Get drops from party balloons"]]
static var _titles: = {}


static func titles() -> Dictionary:
	if _titles.is_empty():
		var parsed = JSON.parse_string(preload("res://asset_bundle.gd").text("res://assets/ui/clan_titles.json"))
		_titles = parsed.get("titles", {}) if parsed is Dictionary else {}
	return _titles


static func title_of(group: Dictionary, rank: int) -> int:
	if rank == -1:
		return -1
	if FIXED.has(rank):
		return FIXED[rank]
	var own: Dictionary = group.get("titles", {})
	if own.has(str(rank)):
		return int(own[str(rank)])
	return RECRUIT_TITLE if rank == 0 else 0

static func rank_name(group: Dictionary, rank: int) -> String:
	var t: = title_of(group, rank)
	return String(titles().get(str(t), ["Rank %d" % rank])[0]) if t != 0 else "Rank %d" % rank

static func title_icon(title: int) -> Texture2D:
	var file: = String(titles().get(str(title), ["", ""])[1])
	return Win.sprite(file) if file != "" else null


static func can(group: Dictionary, perm: String) -> bool:
	var mine: = int(group.get("rank", 0))
	return mine == OWNER or mine >= int((group.get("perms", {}) as Dictionary).get(perm, OWNER))
var settings_window: Control

func build(panels: Control) -> void :
	side = panels
	page = side._new_page("clan")
	_tab(page, "channel_tab", Rect2(5, 3, 44, 20), func(): mode = "channel";_refresh())
	_tab(page, "clan_tab", Rect2(51, 3, 44, 20), func(): mode = "clan";_refresh())
	for tab in ["channel", "clan"]:
		var button: Control = controls[tab + "_tab"]
		button.tooltip_text = "Chat-channel" if tab == "channel" else "Clan"
		for offset in [Vector2(15, 8), Vector2(21, 3)]:
			var icon: = TextureRect.new()
			icon.texture = Win.sprite("group_tab_" + tab)
			icon.position = offset
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(icon)
	heading = side._centered(page, "Chat-channel", 25, INK)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info = side._centered(page, "Not in a chat-channel", 43, Color.YELLOW, "p11")
	side._plate(page, Rect2(5, 60, 180, 158))
	var scroll: = ScrollContainer.new()
	scroll.position = Vector2(11, 66)
	scroll.size = Vector2(168, 146)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var frame: = NinePatchRect.new()
	frame.texture = Win.sprite("quest_frame")
	frame.position = Vector2(5, 60)
	frame.size = Vector2(180, 158)
	for edge in ["left", "right", "top", "bottom"]:
		frame.set("patch_margin_" + edge, 6)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(frame)
	style_scroll(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 0)
	scroll.add_child(rows)
	actions = Control.new()
	actions.position = Vector2.ZERO
	actions.visible = true
	actions.z_index = 2
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_window = preload("res://groups_settings.gd").new()
	settings_window.ui = self
	side.add_child(settings_window)
	settings_window.add_to_group("ui_solid")
	settings_window.add_child(actions)
	primary = _button(page, "primary", Rect2(5, 226, 88, 30), "Join", func():
		_primary_action())
	settings = _button(page, "settings", Rect2(97, 226, 88, 30), "Settings", func(): settings_window.open())
	_refresh()



static func style_scroll(scroll: ScrollContainer) -> void :
	var bar: = scroll.get_v_scroll_bar()
	for part in ["increment", "decrement", "increment_highlight", "decrement_highlight", "increment_pressed", "decrement_pressed"]:
		bar.add_theme_icon_override(part, Win.sprite("group_scroll_down" if part.begins_with("increment") else "group_scroll_up"))
	for part in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		var style: = StyleBoxTexture.new()
		style.texture = Win.sprite("group_scroll_track" if part.begins_with("scroll") else "group_scroll_thumb")
		style.set_texture_margin_all(0 if part.begins_with("scroll") else 5)
		bar.add_theme_stylebox_override(part, style)

func _button(parent: Control, id: String, rect: Rect2, text: String, callback: Callable, selected: = false) -> Button:
	var button: = Button.new()
	Polished.button(button, selected)
	button.text = text
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect( func():
		callback.call()
		if parent == actions: actions.visible = true)
	parent.add_child(button)
	controls[id] = button
	return button


func _tab(parent: Control, id: String, rect: Rect2, callback: Callable) -> Control:
	var button: = Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.position = rect.position
	button.size = rect.size
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var face: = Panel.new()
	face.size = rect.size
	face.add_theme_stylebox_override("panel", Win.button_style("grey"))
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(face)
	button.pressed.connect(callback)
	button.mouse_entered.connect( func(): face.modulate = Color(1.2, 1.2, 1.2))
	button.mouse_exited.connect( func(): face.modulate = Color.WHITE)
	parent.add_child(button)
	controls[id] = button
	return button

func on_state(message: Dictionary) -> void :
	state = message
	_refresh()

func _prompt(question: String, prefix: String, length: = 12, shape: = Callable()) -> void :
	if ask.is_valid():
		ask.call(question, func(value: String):
			if not value.strip_edges().is_empty():
				send.call(prefix + (shape.call(value.strip_edges()) if shape.is_valid() else value.strip_edges())), length)


var _confirm_win: Control

func _confirm(question: String, command: String) -> void :
	if _confirm_win == null:
		_confirm_win = Control.new()
		side.add_child(_confirm_win)
	var close: = func(): _confirm_win.visible = false
	var outfit: Array = (state.get("clan") as Dictionary).get("outfit", [0, 0, 0]) if state.get("clan") is Dictionary else [0, 0, 0]
	Lair.build(_confirm_win, {"look": "menu", "title": question, "caption": "Clan", "obj": VEXILLA[int(outfit[0])], "opts": ["Yes", "No"]}, 
		func(t): return t, func(n):
			close.call()
			if n == 1: send.call(command), close)

func _action(slot: int, id: String, text: String, callback: Callable) -> void :
	_button(actions, id, Rect2(12, 268 + slot * 34, 112, 30), text, callback)

func _refresh() -> void :
	if page == null:
		return
	for child in rows.get_children():
		child.free()
	for child in actions.get_children():
		child.free()
	for id in controls.keys():
		if id not in ["channel_tab", "clan_tab", "primary", "settings"] and not id.begins_with("settings_") and not id.begins_with("outfit_"):
			controls.erase(id)
	for tab in ["channel", "clan"]:
		var tab_style: = StyleBoxTexture.new()
		tab_style.texture = Win.sprite("quest_tab_on" if mode == tab else "quest_tab_off")
		(controls[tab + "_tab"].get_child(0) as Panel).add_theme_stylebox_override("panel", tab_style)
	var group = state.get(mode)
	heading.text = group.get("name", "Chat-channel" if mode == "channel" else "Clan") if group is Dictionary else ("Chat-channel" if mode == "channel" else "Clan")
	info.text = "Owner: %s" % group["owner"] if group is Dictionary else ("Not in a chat-channel" if mode == "channel" else "Not in a clan")
	if group is Dictionary:
		var members: Array = group.get("members", [])
		var count: = members.filter( func(member): return int(member[2]) > 0).size()
		var utc: = Time.get_datetime_dict_from_system(true)
		info.text = "%d/%d   W301   %02d:%02d UTC" % [count, members.size(), utc["hour"], utc["minute"]]
		info.tooltip_text = "Owner: " + String(group["owner"])
		for member in group.get("members", []):
			_member(member, int(group.get("rank", 0)))
		_action(0, "talk", "Chat", func():
			if chat.is_valid(): chat.call("Clan" if mode == "clan" else "Channel"))
		if mode == "clan":
			if can(group, "recruit"):
				_action(1, "invite", "Invite", func(): _prompt("Invite which player?", "clan invite "))
			_action(2, "leave", "Disband" if int(group["rank"]) == OWNER else "Leave clan", func():
				if int(group["rank"]) == OWNER: _confirm("Disband your clan?", "clan disband")
				else: _confirm("Leave this clan?", "clan leave"))
		else:
			_action(1, "leave", "Leave Chat", func(): send.call("channel leave"))
	else:
		if mode == "channel":
			_action(0, "join", "Join Chat", func(): _prompt("Enter the chat-channel name:", "channel join ", 20))
		else:
			_action(0, "create", "Create clan", func(): _prompt("Name your clan:", "clan create ", 20))
			for invite in state.get("invites", []):
				var row: = _button(rows, "invite_" + invite["owner"], Rect2(0, 0, 158, 24), "Join: " + invite["name"], func(): send.call("clan join " + invite["owner"]))
				row.custom_minimum_size = Vector2(158, 24)
				row.tooltip_text = "Invitation from " + invite["owner"] + "; right-click to decline"
				row.gui_input.connect( func(ev):
					if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and menu.is_valid():
						menu.call([["Decline", invite["name"], func(): send.call("clan decline " + invite["owner"])]]))
	if mode == "channel":
		if String(state.get("owned", "")).is_empty():
			_action(3, "setup", "Chat Setup", func(): _prompt("Name your chat-channel:", "channel create ", 20))
		else:
			_action(3, "setup", "Close Chat", func(): _confirm("Close your chat-channel?", "channel close"))
	var primary_text: = "Join" if mode == "channel" else "Create"
	if group is Dictionary:
		primary_text = "Chat" if mode == "clan" and int(group["rank"]) == OWNER else "Leave"
	primary.text = primary_text
	primary.add_theme_color_override("font_color", Color("e54b23") if primary_text == "Leave" else Polished.ORANGE)
	if rows.get_child_count() == 0:
		var label: = Win.label("Join a channel to chat." if mode == "channel" else "Clan invitations appear here.", Rect2(0, 0, 158, 40), Color.WHITE, "p11", 12)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(158, 40)
		rows.add_child(label)

	settings_window.refresh()
	if state.is_empty(): settings_window.hide()

func _primary_action() -> void :
	var group = state.get(mode)
	if group is Dictionary:
		if mode == "channel": send.call("channel leave")
		elif int(group["rank"]) == OWNER:
			if chat.is_valid(): chat.call("Clan")
		else: _confirm("Leave this clan?", "clan leave")
	elif mode == "channel": _prompt("Enter the chat-channel name:", "channel join ", 20)
	else: _prompt("Name your clan:", "clan create ", 20)

func _member(member: Array, my_rank: int, target: VBoxContainer = null) -> void :
	var row: = Control.new()
	row.custom_minimum_size = Vector2(152, 14)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	var rank: = int(member[1])
	var group: Dictionary = state.get(mode) if state.get(mode) is Dictionary else {}
	var icon: = TextureRect.new()
	icon.texture = title_icon(title_of(group, rank)) if mode == "clan" else Win.sprite("group_%s_%d" % [mode, rank])
	icon.position = Vector2(1, 2)
	icon.size = Vector2(12, 12)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var name_label: = Win.label(member[0], Rect2(15, 0, 89, 14), Color.WHITE if int(member[2]) > 0 else Color.GRAY, "p11", 12)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	row.add_child(Win.label("W301" if int(member[2]) > 0 else "Offline", Rect2(106, 0, 46, 14), Color.YELLOW if int(member[2]) > 0 else Color.RED, "p11", 12))
	row.tooltip_text = "%s - %s" % [member[0], rank_name(group, rank) if mode == "clan" else ["Member", "Member", "Owner"][clampi(rank, 0, 2)]]
	row.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and my_rank > rank and menu.is_valid():
			var options: = []
			if mode != "clan" or can(group, "expel"):
				options.append(["Kick", member[0], func(): send.call(mode + " kick " + member[0])])
			if mode == "clan" and can(group, "assign"):
				options.append(["Set rank", member[0], func(): settings_window.open();settings_window.pick_rank(String(member[0]), rank)])
			if not options.is_empty():
				menu.call(options))
	(rows if target == null else target).add_child(row)

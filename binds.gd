extends RefCounted








const SAVE: = "user://binds.cfg"



const BLOCK_ENABLED: = false

const ACTIONS: = [
	["forward", "Move forward", KEY_W], 
	["back", "Move back", KEY_S], 
	["left", "Move left", KEY_A], 
	["right", "Move right", KEY_D], 
	["sprint", "Sprint (hold)", KEY_SHIFT], 
	["walk", "Walk (hold)", 0], 
	["dodge", "Dodge", KEY_CTRL], 
	["jump", "Jump", KEY_SPACE], 
	["lock_on", "Lock on to a target", KEY_T], 
	["cycle_target", "Target lock + Next Target", KEY_Z], 
	["auto_attack", "Auto-attack the locked target", KEY_X], 
	["zoom_in", "Zoom in", - MOUSE_BUTTON_WHEEL_UP], 
	["zoom_out", "Zoom out", - MOUSE_BUTTON_WHEEL_DOWN], 
	["attack", "Attack", - MOUSE_BUTTON_LEFT], 
	["block", "Block (hold)", - MOUSE_BUTTON_RIGHT], 
	["special", "Special attack", - MOUSE_BUTTON_MIDDLE], 
	["hotbar", "Show or hide the hotbar", 0], 
	["hotbar_1", "Hotbar slot 1", KEY_1], ["hotbar_2", "Hotbar slot 2", KEY_2], ["hotbar_3", "Hotbar slot 3", KEY_3], 
	["hotbar_4", "Hotbar slot 4", KEY_4], ["hotbar_5", "Hotbar slot 5", KEY_5], ["hotbar_6", "Hotbar slot 6", KEY_6], 
	["hotbar_7", "Hotbar slot 7", KEY_7], ["hotbar_8", "Hotbar slot 8", KEY_8], ["hotbar_9", "Hotbar slot 9", KEY_9], 
	["hotbar_10", "Hotbar slot 10", KEY_0], 
]


const TABS: = [
	["tab_combat", "Combat tab", KEY_C, "combat"], 
	["tab_skills", "Skills tab", KEY_K, "skills"], 
	["tab_quests", "Quests tab", KEY_Q, "quests"], 
	["tab_inventory", "Inventory tab", KEY_I, "inventory"], 
	["tab_equipment", "Equipment tab", KEY_J, "equipment"], 
	["tab_prayer", "Prayer tab", KEY_P, "prayer"], 
	["tab_magic", "Magic tab", KEY_G, "magic"], 
	["tab_options", "Settings tab", KEY_O, "options"], 
]

const INTERFACE: = [
	["menu", "Menu", KEY_ESCAPE], 
	["chat", "Chat", KEY_ENTER], 
	["reply", "Reply to last private message", KEY_H], 
	["mouse", "Free or lock the mouse", KEY_TAB], 
	["use", "Interact", KEY_E], 
	["take", "Pick up", KEY_F], 
	["use_take", "Interact and pick up", 0], 
	["home", "Home", KEY_B], 
	["map", "World map", KEY_M], 
	["ground_items", "Ground Items: show all (hold)", KEY_ALT], 
	["mark_tile", "Ground Markers: mark tile", 0], 
	["loot_tracker", "Loot Tracker", 0], 
	["loot_window", "Loot window", 0], 
	["bug_report", "Report a bug", 0], 
	["inv_setups", "Inventory Setups", 0], 
	["xp_tracker", "XP Tracker", 0], 
	["bossing_info", "Bossing Info", 0], 
	["bank_memory", "Bank Memory", 0], 
	["item_find", "Item Find", 0], 
	["boss_guide", "Boss Guide", 0], 
	["setup_filter", "Setup: filter the bank", 0], 
	["setups_back", "Setup: back to the list", 0], 
	["setup_sections", "Setup: section mode", 0], 
	["bank_search", "Bank: search", 0, KEY_F | KEY_MASK_CTRL], 
	["mount", "Ride or leave your mount", 0], 
	["practice", "Dev tools", KEY_F10], 
	["freecam", "Free camera", KEY_F1], 
	["camera_style", "Cycle camera style", 0], 
	["cam_left", "Turn the camera left", KEY_LEFT], 
	["cam_right", "Turn the camera right", KEY_RIGHT], 
	["cam_up", "Raise the camera", KEY_UP], 
	["cam_down", "Lower the camera", KEY_DOWN], 
	["hide_ui", "Hide the interface", KEY_F3], 
	["fly", "Fly mode (no collision)", KEY_V], 
	["link", "Link mode, then link to here", KEY_L], 
	["link_add", "Link mode: add interaction ahead", KEY_INSERT], 
	["link_drop", "Link mode: remove this landing", KEY_BACKSPACE], 
	["link_free", "Link mode: free the tile ahead", KEY_DELETE], 
	["link_block", "Link mode: block the tile ahead", KEY_END], 
	["unstuck", "Free for all: Unstuck", KEY_U], 
	["stow_test", "Try the weapon stowed", KEY_F12], 
	["house_build", "House: build furniture", KEY_R], 
	["house_snap", "House: free or quarter turns", KEY_ALT], 
	["house_grid", "House: snap to tiles", KEY_CAPSLOCK], 
]

const WATCH: = [
	["yes", "Accept a challenge or invite", KEY_Y], 
	["no", "Decline a challenge or invite", KEY_N], 
	["spec_prev", "Watching: previous fighter", KEY_LEFT], 
	["spec_next", "Watching: next fighter", KEY_RIGHT], 
	["spec_hide", "Watching: hide the interface", KEY_H], 
]

const FIXED: = [
	["Esc", "Close a window or cancel"], ["1 to 9", "Pick a dialogue or menu line"], ["Enter", "Confirm in a window"], 
	["Up / Down", "Chat: your earlier lines"], 
]

static var _map: = {}



static var _alt: = {}
const MODS: = KEY_MASK_SHIFT | KEY_MASK_CTRL | KEY_MASK_ALT
static var touch_held: = {}
static var _loaded: = false

static var version: = 0



static func all() -> Array:
	return ACTIONS + TABS + INTERFACE + WATCH




static func of_interface(action: String) -> bool:
	for a in ACTIONS:
		if a[0] == action:
			return false
	return true



static func _is_left(c: int) -> bool:
	return c < 0 and (( - c) & ~ MODS) == MOUSE_BUTTON_LEFT



static func interface_event(event: InputEvent) -> bool:
	if code_of(event) == 0:
		return false
	for t in TABS + INTERFACE + WATCH:
		if is_event(event, t[0]):
			return true
	return false



static func _off(action: String) -> bool:
	return action == "block" and not BLOCK_ENABLED


static func _ensure() -> void :
	if _loaded:
		return
	_loaded = true
	for a in all():
		_map[a[0]] = 0 if _off(a[0]) else int(a[2])
		_alt[a[0]] = int(a[3]) if a.size() > 3 and not _off(a[0]) else 0
	var cf: = ConfigFile.new()
	if cf.load(SAVE) == OK:
		for a in all():
			if _off(a[0]):
				continue
			_map[a[0]] = int(cf.get_value("binds", a[0], _map[a[0]]))
			_alt[a[0]] = int(cf.get_value("alt", a[0], _alt[a[0]]))

		if not cf.has_section_key("binds", "sprint") and int(_map["walk"]) == int(_map["sprint"]):
			_map["walk"] = 0

		if not cf.has_section_key("binds", "map"):
			if int(_map["tab_magic"]) == KEY_M and not _map.values().has(KEY_G):
				_map["tab_magic"] = KEY_G
			for other in _map:
				if other != "map" and int(_map[other]) == int(_map["map"]):
					_map["map"] = 0

		if not cf.has_section_key("binds", "fly"):
			for other in _map:
				if other != "fly" and int(_map[other]) == int(_map["fly"]):
					_map["fly"] = 0

		if not cf.has_section_key("binds", "link"):
			for other in _map:
				if other != "link" and int(_map[other]) == int(_map["link"]):
					_map["link"] = 0

		if not cf.has_section_key("binds", "hide_ui"):
			for other in _map:
				if other != "hide_ui" and int(_map[other]) == int(_map["hide_ui"]):
					_map["hide_ui"] = 0

		if not cf.has_section_key("binds", "cycle_target"):
			for other in _map:
				if other != "cycle_target" and int(_map[other]) == int(_map["cycle_target"]):
					_map["cycle_target"] = 0

		if not cf.has_section_key("binds", "reply"):
			for other in _map:
				if not other in ["reply", "spec_hide"] and int(_map[other]) == int(_map["reply"]):
					_map["reply"] = 0

		for t in TABS:
			for f in ACTIONS:
				if int(_map[f[0]]) == int(_map[t[0]]):
					_map[t[0]] = 0



static func tab_page(event: InputEvent) -> String:
	if code_of(event) == 0 and not event.has_meta("pad_action"):
		return ""
	for t in TABS:
		if is_event(event, t[0]):
			return str(t[3])
	return ""


static func code(action: String) -> int:
	_ensure()
	return int(_map.get(action, 0))



static func down(action: String) -> bool:
	if touch_held.has(action):
		return true
	return _held(code(action)) or _held(alt(action))



static func _held(c: int) -> bool:
	if c == 0:
		return false
	var m: = absi(c) & MODS
	if (m & KEY_MASK_SHIFT and not Input.is_key_pressed(KEY_SHIFT)) or (m & KEY_MASK_CTRL and not Input.is_key_pressed(KEY_CTRL)) or (m & KEY_MASK_ALT and not Input.is_key_pressed(KEY_ALT)):
		return false
	var b: = absi(c) & ~ MODS
	return Input.is_physical_key_pressed(b) if c > 0 else Input.is_mouse_button_pressed(b)



static func alt(action: String) -> int:
	_ensure()
	return int(_alt.get(action, 0))



static func chord_of(event: InputEvent) -> int:
	var c: = code_of(event)
	if c == 0 or not event is InputEventWithModifiers:
		return c
	var m: = 0
	if event.shift_pressed and c != KEY_SHIFT:
		m |= KEY_MASK_SHIFT
	if event.ctrl_pressed and c != KEY_CTRL:
		m |= KEY_MASK_CTRL
	if event.alt_pressed and c != KEY_ALT:
		m |= KEY_MASK_ALT
	return (c | m) if c > 0 else - (( - c) | m)



static func _alt_taken(ch: int) -> bool:
	if absi(ch) & MODS == 0:
		return false
	for a in _alt:
		if int(_alt[a]) == ch:
			return true
	return false




static func code_of(event: InputEvent) -> int:
	if event is InputEventKey:
		var k: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		return KEY_ENTER if k == KEY_KP_ENTER else k
	if event is InputEventMouseButton:
		var b: int = event.button_index
		if b in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			return 0
		return - b
	return 0



static func is_event(event: InputEvent, action: String) -> bool:
	if event.has_meta("pad_action"):
		return str(event.get_meta("pad_action")) == action
	var c: = code_of(event)
	if c == 0:
		return false
	var ch: = chord_of(event)
	if alt(action) != 0 and alt(action) == ch:
		return true
	return c == code(action) and not _alt_taken(ch)


static func is_mouse(action: String) -> bool:
	return code(action) < 0



static func key_name(id: String) -> String:
	var c: = code(id.trim_prefix("i:"))
	return label(c) if c != 0 else ""



static func watch_help(interface: = "interface", stop: = "stop watching") -> String:
	return "%s / %s  other fighters      %s  hide %s      Esc  %s" % [key_name("spec_prev"), key_name("spec_next"), key_name("spec_hide"), interface, stop]



static func tab_name_of(c: int) -> String:
	if c == 0:
		return ""
	for t in TABS + INTERFACE + WATCH:
		if code(t[0]) == c:
			return str(t[1])
	return ""



static func esc_free() -> bool:
	_ensure()
	for a in _map:
		if a != "menu" and int(_map[a]) == KEY_ESCAPE:
			return false
	return true



static func needs_ui(event: InputEvent) -> bool:
	return is_menu(event) or is_event(event, "chat") or is_event(event, "loot_tracker") or is_event(event, "loot_window") or is_event(event, "inv_setups") or is_event(event, "xp_tracker") or is_event(event, "bossing_info") or is_event(event, "bank_memory") or is_event(event, "item_find") or is_event(event, "boss_guide") or tab_page(event) != ""



static func is_menu(event: InputEvent) -> bool:
	return is_event(event, "menu") or (event is InputEventKey and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE) and esc_free())



static func short_label(c: int) -> String:
	if c < 0 and absi(c) & MODS == 0:
		return {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB", MOUSE_BUTTON_WHEEL_UP: "WhU", 
			MOUSE_BUTTON_WHEEL_DOWN: "WhD", MOUSE_BUTTON_XBUTTON1: "M4", MOUSE_BUTTON_XBUTTON2: "M5"}.get( - c, "M%d" % - c)
	var s: = label(c) if c != 0 else ""
	return s.substr(0, 3) if s.length() > 3 else s



static func label(c: int) -> String:
	if c == 0:
		return "-"
	var m: = absi(c) & MODS
	if m != 0:
		var b: = absi(c) & ~ MODS
		return ("Ctrl + " if m & KEY_MASK_CTRL else "") + ("Alt + " if m & KEY_MASK_ALT else "") + ("Shift + " if m & KEY_MASK_SHIFT else "") + label(b if c > 0 else - b)
	if c < 0:
		match - c:
			MOUSE_BUTTON_LEFT:
				return "Left click"
			MOUSE_BUTTON_RIGHT:
				return "Right click"
			MOUSE_BUTTON_MIDDLE:
				return "Middle click"
			MOUSE_BUTTON_WHEEL_UP:
				return "Wheel up"
			MOUSE_BUTTON_WHEEL_DOWN:
				return "Wheel down"
			MOUSE_BUTTON_XBUTTON1:
				return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2:
				return "Mouse 5"
		return "Mouse %d" % ( - c)
	if c == KEY_ESCAPE:
		return "Esc"
	var s: = OS.get_keycode_string(c)
	return s if s != "" else "Key %d" % c





static func set_code(action: String, c: int) -> String:
	_ensure()
	if c == 0 or not _map.has(action):
		return ""
	if of_interface(action) and _is_left(c):
		return "Left click stays the pointer's"
	var old: = int(_map[action])
	if action != "menu" and int(_map["menu"]) == c and (old == 0 or _is_left(old)):
		return "Menu is on %s: give Menu another key first" % label(c)
	for other in _map:
		if other != action and int(_map[other]) == c:

			_map[other] = 0 if (_is_left(old) and of_interface(str(other))) else old
	for other in _alt:
		if int(_alt[other]) == c:
			_alt[other] = 0
	_map[action] = c
	_save()
	return ""




static func set_alt(action: String, ch: int) -> String:
	_ensure()
	if ch == 0 or not _alt.has(action):
		return ""
	if of_interface(action) and _is_left(ch):
		return "Left click stays the pointer's"
	if ch == code(action):
		return "That is its own key already"
	if absi(ch) & MODS == 0:
		for other in _map:
			if int(_map[other]) == ch:
				return "%s has %s" % [_name(str(other)), label(ch)]
	for other in _alt:
		if int(_alt[other]) == ch:
			_alt[other] = 0
	_alt[action] = ch
	_save()
	return ""



static func clear_alt(action: String) -> void :
	_ensure()
	if _alt.has(action):
		_alt[action] = 0
		_save()



static func _name(action: String) -> String:
	for a in all():
		if a[0] == action:
			return str(a[1])
	return action



static func clear(action: String) -> String:
	_ensure()
	if not _map.has(action):
		return ""
	if action == "menu":
		return "Menu always keeps a key"
	_map[action] = 0
	_save()
	return ""


static func reset() -> void :
	_ensure()
	for a in all():
		_map[a[0]] = 0 if _off(a[0]) else int(a[2])
		_alt[a[0]] = int(a[3]) if a.size() > 3 and not _off(a[0]) else 0
	_save()


static func _save() -> void :
	version += 1
	var cf: = ConfigFile.new()
	for a in all():
		if _off(a[0]):
			continue
		cf.set_value("binds", a[0], int(_map[a[0]]))
		if int(_alt.get(a[0], 0)) != 0:
			cf.set_value("alt", a[0], int(_alt[a[0]]))
	cf.save(SAVE)

extends RefCounted





const SAVE: = "user://pad_binds.cfg"



const SLOTS: = [
	["lt", "LT", "L2", "ZL"], ["lb", "LB", "L1", "L"], ["view", "View", "Create", "Minus"], ["ls", "L stick", "L stick", "L stick"], ["l3", "L3", "L3", "L3"], 
	["up", "Up", "Up", "Up"], ["left", "Left", "Left", "Left"], ["right", "Right", "Right", "Right"], ["down", "Down", "Down", "Down"], 
	["misc", "Share", "Mic", "Capture"], ["p3", "P3", "P3", "P3"], ["p4", "P4", "P4", "P4"], ["touch", "Touch", "Touch", "Touch"], 
	["rt", "RT", "R2", "ZR"], ["rb", "RB", "R1", "R"], ["start", "Menu", "Options", "Plus"], ["y", "Y", "Triangle", "X"], ["x", "X", "Square", "Y"], 
	["b", "B", "Circle", "A"], ["a", "A", "Cross", "B"], ["rs", "R stick", "R stick", "R stick"], ["r3", "R3", "R3", "R3"], 
	["home", "Xbox", "PS", "Home"], ["p1", "P1", "P1", "P1"], ["p2", "P2", "P2", "P2"], 
]
const STICKS: = ["ls", "rs"]
const STICK_ACTS: = [["stick_walk", "Walk"], ["stick_camera", "Camera"], ["none", "Nothing"]]

const PLAY_ACTS: = [
	["attack", "Attack"], ["block", "Block (hold)"], ["special", "Special attack"], ["lock_on", "Lock on"], ["cycle_target", "Next target"], 
	["auto_attack", "Auto-attack"], ["jump", "Jump"], ["dodge", "Dodge"], ["use", "Interact"], ["take", "Pick up"], ["use_take", "Interact + pick up"], 
	["sprint", "Sprint"], ["walk_toggle", "Walk / run"], ["mount", "Mount"], ["zoom_in", "Zoom in"], ["zoom_out", "Zoom out"], 
	["cam_left", "Camera left"], ["cam_right", "Camera right"], ["cam_up", "Camera up"], ["cam_down", "Camera down"], ["camera_style", "Camera style"], 
	["hotbar_layer", "Hotbar (hold)"], ["hotbar_1", "Hotbar 1"], ["hotbar_2", "Hotbar 2"], ["hotbar_3", "Hotbar 3"], ["hotbar_4", "Hotbar 4"], 
	["hotbar_5", "Hotbar 5"], ["hotbar_6", "Hotbar 6"], ["hotbar_7", "Hotbar 7"], ["hotbar_8", "Hotbar 8"], ["hotbar_9", "Hotbar 9"], 
	["hotbar_10", "Hotbar 10"], ["hotbar", "Show hotbar"], 
	["focus_inventory", "Focus inventory"], ["tab_inventory", "Inventory"], ["tab_equipment", "Equipment"], ["tab_prayer", "Prayer"], ["tab_magic", "Magic"], ["tab_combat", "Combat"], 
	["tab_skills", "Skills"], ["tab_quests", "Quests"], ["tab_options", "Settings tab"], ["map", "World map"], ["home", "Home"], 
	["chat", "Chat"], ["yes", "Accept invite"], ["no", "Decline invite"], ["hide_ui", "Hide interface"], ["menu", "Menu"], 
	["mouse", "Free the pointer"], ["quick_chat", "Quick chat"], ["quick_menu", "Quick menu"], ["none", "Nothing"], 
]
const MENU_ACTS: = [
	["click", "Click"], ["right_click", "Right click"], ["back", "Back"], ["next_tab", "Next tab"], ["prev_tab", "Previous tab"], 
	["snap_up", "Snap up"], ["snap_down", "Snap down"], ["snap_left", "Snap left"], ["snap_right", "Snap right"], 
	["scroll_up", "Scroll up"], ["scroll_down", "Scroll down"], ["tab_inventory", "Inventory"], ["tab_equipment", "Equipment"], 
	["tab_prayer", "Prayer"], ["tab_magic", "Magic"], ["map", "World map"], ["quick_chat", "Quick chat"], ["quick_menu", "Quick menu"], 
	["mouse", "Lock the pointer"], ["menu", "Menu"], ["same", "Same as Playing"], ["none", "Nothing"], 
]
const SAME: = "same"
const DEFAULTS: = {
	"play": {"lt": "lock_on", "lb": "hotbar_layer", "view": "mouse", "l3": "sprint", "up": "auto_attack", "left": "focus_inventory", "right": "focus_inventory", 
		"down": "walk_toggle", "rt": "attack", "rb": "special", "start": "menu", "y": "take", "x": "use", "b": "dodge", "a": "jump", "r3": "cycle_target", 
		"ls": "stick_walk", "rs": "stick_camera", "home": "quick_menu", "misc": "none", "touch": "none", "p1": "none", "p2": "none", "p3": "none", "p4": "none"}, 
	"menu": {"lt": SAME, "lb": "prev_tab", "view": "mouse", "l3": SAME, "up": "snap_up", "left": "snap_left", "right": "snap_right", "down": "snap_down", 
		"rt": SAME, "rb": "next_tab", "start": "menu", "y": "quick_chat", "x": "right_click", "b": "back", "a": "click", "r3": "none", 
		"ls": SAME, "rs": SAME, "home": SAME, "misc": SAME, "touch": SAME, "p1": SAME, "p2": SAME, "p3": SAME, "p4": SAME}, 
}

const LAYOUT: = 3
const LAYOUT_3_ZOOM: = {"left": "zoom_out", "right": "zoom_in"}
const LAYOUT_2_MENU: = ["up", "down", "left", "right", "y"]


const HOTBAR_ACTS: = [
	["hotbar_1", "Slot 1"], ["hotbar_2", "Slot 2"], ["hotbar_3", "Slot 3"], ["hotbar_4", "Slot 4"], ["hotbar_5", "Slot 5"], 
	["hotbar_6", "Slot 6"], ["hotbar_7", "Slot 7"], ["hotbar_8", "Slot 8"], ["hotbar_9", "Slot 9"], ["hotbar_10", "Slot 10"], 
	[SAME, "Playing action"], 
]
const HOTBAR_DEFAULTS: = {"a": "hotbar_1", "b": "hotbar_2", "x": "hotbar_3", "y": "hotbar_4", "up": "hotbar_5", "right": "hotbar_6", 
	"down": "hotbar_7", "left": "hotbar_8"}

static var layer_down: = false
static var pad_in_use: = false
static var active_pad: = -1

static var _map: = {}
static var _loaded: = false
static var version: = 0


static func _ensure() -> void :
	if _loaded:
		return
	_loaded = true
	_map = _defaults()
	var cfg: = ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return
	var layout: = int(cfg.get_value("meta", "layout", 1))
	for set_name in ["play", "menu", "hotbar"]:
		for slot in _map[set_name]:
			if layout < 2 and set_name == "menu" and slot in LAYOUT_2_MENU:
				continue
			var a: = str(cfg.get_value(set_name, slot, _map[set_name][slot]))

			if layout < 3 and set_name == "play" and LAYOUT_3_ZOOM.get(slot) == a:
				continue
			if a == SAME or _known(set_name, a, slot):
				_map[set_name][slot] = a



static func _defaults() -> Dictionary:
	var d: = DEFAULTS.duplicate(true)
	d["hotbar"] = {}
	for s in SLOTS:
		if not s[0] in STICKS:
			d["hotbar"][s[0]] = str(HOTBAR_DEFAULTS.get(s[0], SAME))
	return d


static func acts(set_name: String, slot: = "") -> Array:
	if slot in STICKS:
		return STICK_ACTS if set_name == "play" else []
	match set_name:
		"play":
			return PLAY_ACTS
		"hotbar":
			return HOTBAR_ACTS
	return MENU_ACTS


static func _known(set_name: String, a: String, slot: = "") -> bool:
	for r in acts(set_name, slot):
		if r[0] == a:
			return true
	return false


static func action(set_name: String, slot: String) -> String:
	_ensure()
	var a: = str(_map[set_name].get(slot, "none"))
	return action("play", slot) if a == SAME and set_name != "play" else a



static func raw(set_name: String, slot: String) -> String:
	_ensure()
	return str(_map[set_name].get(slot, "none"))


static func is_fixed(set_name: String, slot: String) -> bool:
	if set_name == "hotbar":
		return slot in STICKS or action("play", slot) == "hotbar_layer"
	return slot in STICKS and set_name != "play"



static func hotbar_slot(slot: String) -> int:
	var a: = raw("hotbar", slot)
	return int(a.trim_prefix("hotbar_")) if a.begins_with("hotbar_") and not is_fixed("hotbar", slot) else 0



static func hotbar_button(n: int) -> String:
	_ensure()
	for s in SLOTS:
		if hotbar_slot(s[0]) == n:
			return s[0]
	return ""



static func layer_button() -> String:
	for s in SLOTS:
		if action("play", s[0]) == "hotbar_layer":
			return s[0]
	return ""



static func put(set_name: String, slot: String, a: String) -> void :
	_ensure()
	if is_fixed(set_name, slot):
		return
	var empty: = SAME if set_name == "hotbar" else "none"
	if slot in STICKS:
		var other: String = STICKS[1] if slot == STICKS[0] else STICKS[0]
		if _map[set_name][other] == a and a != "none":
			_map[set_name][other] = _map[set_name][slot]
	elif a != empty and a != SAME and a != "focus_inventory":
		for k in _map[set_name]:
			if k != slot and not k in STICKS and _map[set_name][k] == a:
				_map[set_name][k] = empty
	_map[set_name][slot] = a
	_save()



static func swap(set_name: String, one: String, other: String) -> void :
	_ensure()
	if is_fixed(set_name, one) or is_fixed(set_name, other) or one == other or (one in STICKS) != (other in STICKS):
		return
	var t = _map[set_name][one]
	_map[set_name][one] = _map[set_name][other]
	_map[set_name][other] = t
	_save()


static func reset() -> void :
	_map = _defaults()
	_loaded = true
	_save()


static func changed(set_name: String, slot: String) -> bool:
	return raw(set_name, slot) != str(_defaults()[set_name].get(slot, "none"))


static func act_name(set_name: String, a: String) -> String:
	if a == SAME:
		return "Playing action" if set_name == "hotbar" else "Same as Playing"
	for r in acts(set_name) + STICK_ACTS:
		if r[0] == a:
			return str(r[1])
	return "Nothing"



static func slot_name(slot: String, style) -> String:
	var i: = (1 if style else 0) if style is bool else clampi(int(style), 0, 2)
	for s in SLOTS:
		if s[0] == slot:
			return str(s[1 + i])
	return slot




static func style_for(pick: int) -> int:
	if pick > 0:
		return [0, 1, 2][clampi(pick - 1, 0, 2)]
	var pads: = Input.get_connected_joypads()
	if pads.is_empty():
		return 0
	var d: = active_pad if active_pad in pads else int(pads[0])
	var n: = Input.get_joy_name(d).to_lower()
	for w in ["ps4", "ps5", "dualsense", "dualshock", "playstation", "054c"]:
		if n.contains(w):
			return 1
	for w in ["nintendo", "switch", "pro controller", "joy-con", "057e"]:
		if n.contains(w):
			return 2
	return 0


static func _save() -> void :
	version += 1
	var cfg: = ConfigFile.new()
	for set_name in _map:
		for slot in _map[set_name]:
			cfg.set_value(set_name, slot, _map[set_name][slot])
	cfg.set_value("meta", "layout", LAYOUT)
	cfg.save(SAVE)

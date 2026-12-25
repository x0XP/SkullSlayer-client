extends PanelContainer




signal command(line: String)
signal fly_toggled(on: bool)
signal fly_speed_changed(speed: float)

const SKILLS: = ["Attack", "Defence", "Strength", "Hitpoints", "Ranged", "Prayer", "Magic", "Cooking", "Woodcutting", 
	"Fletching", "Fishing", "Firemaking", "Crafting", "Smithing", "Mining", "Herblore", "Agility", "Thieving", "Slayer", 
	"Farming", "Runecraft", "Hunter", "Construction", "Sailing"]
const LEVEL_BUTTONS: = [1, 10, 30, 50, 70, 99]
const TELEPORTS: = preload("res://dev_teleports.gd")
const NPC_PICKER: = preload("res://npc_picker.gd")
const KITS: = {
	"Bronze": [1155, 1117, 1075, 1189, 4119, 1321, 1277], "Iron": [1153, 1115, 1067, 1191, 4121, 1323, 1279], 
	"Steel": [1157, 1119, 1069, 1193, 4123, 1325, 1281], "Mithril": [1159, 1121, 1071, 1197, 4127, 1329, 1285], 
	"Adamant": [1161, 1123, 1073, 1199, 4129, 1331, 1287], "Rune": [1163, 1127, 1079, 1201, 4131, 1333, 1303, 1359], 
	"Dragon": [11335, 3140, 4087, 1187, 4587, 5698, 6739, 4151], 
	"Tools": [1351, 1349, 1353, 1361, 1355, 1357, 1359, 6739, 1265, 1267, 1269, 1273, 1271, 1275, 11920, 590, 2347, 303, 307, 
		309, 301, 311, 946], 
	"Food": [379, 373, 361, 329, 333, 325, 347, 315, 2142, 2140, 2309], 
	"Raw food": [317, 327, 345, 335, 331, 359, 377, 371, 2132, 2138, 321, 353, 341, 349, 5001, 363, 2148, 7944, 383, 395, 389, 13439, 11934, 3142, 1859, 3226, 2876], 
	"Ranged": [841, 861, 849, 853, 877, 882, 884, 886, 888, 890, 892, 9185, 9242], 
	"Runes": [554, 555, 556, 557, 558, 559, 560, 561, 562, 563, 564, 565, 566, 9075], 
}
const STACKED: = {313: 200, 314: 200, 995: 100000, 877: 500, 882: 500, 884: 500, 886: 500, 888: 500, 890: 500, 892: 500, 
	9242: 500, 554: 1000, 555: 1000, 556: 1000, 557: 1000, 558: 1000, 559: 1000, 560: 1000, 561: 1000, 562: 1000, 563: 1000, 
	564: 1000, 565: 1000, 566: 1000, 9075: 1000}
const CATEGORIES: = {"All": -2, "Weapons": 3, "Head": 0, "Body": 4, "Legs": 7, "Feet": 10, "Hands": 9, "Shield": 5, 
	"Cape": 1, "Neck": 2, "Ring": 12, "Ammo": 13, "Wearable": -3, "Food": -4}

var items_ui: Control
var npc_names: = {}
var item_list: Tree
var weapon_types: = {}
var item_search: LineEdit
var item_cat: OptionButton
var item_qty: OptionButton
var item_ids: Array = []
var npc_list: ItemList
var npc_search: LineEdit
var npc_ids: Array = []
var gfx
var director: Node
var fly_check: CheckButton
var window: Node
var crowd: Node3D
var hotkeys: Node
var quests_cb: Callable
var _hk_box: VBoxContainer
var _hk_capture: = -1
var weapon_class_cb: Callable
var coords_cb: Callable
var coords_show_cb: Callable

const TUNE_DASH: = [
	["time", "Duration (s)", 0.15, 1.5, 0.01], ["dist", "Distance (tiles)", 1.0, 8.0, 0.1], 
	["i0", "Invulnerable from (s)", 0.0, 1.0, 0.01], ["i1", "Invulnerable until (s)", 0.05, 1.5, 0.01], 
	["perfect", "Perfect dodge within (s)", 0.05, 1.0, 0.01]]
const TUNE_SPRINT: = [
	["on", "Sprinting (1 on, 0 off)", 0.0, 1.0, 1.0], ["speed", "Speed (x the run)", 1.0, 2.0, 0.05], 
	["drain", "Stamina a second while sprinting", 0.0, 40.0, 1.0], ["start", "Stamina needed to start", 0.0, 50.0, 1.0]]

const TUNE_SAILING: = [
	["turn", "Turning (degrees a game tick; TSPS 22.5)", 5.0, 90.0, 0.75], ["pace", "Pace: speed, reverse and acceleration (x)", 0.1, 4.0, 0.05], 
	["speed", "Full sail speed (tiles a tick)", 0.5, 6.0, 0.1], ["acceleration", "Acceleration", 0.1, 5.0, 0.05], 
	["reverse", "Reverse speed (tiles a tick)", 0.1, 3.0, 0.05], ["trimSpeed", "Trimmed gust boost (tiles a tick)", 0.0, 2.0, 0.05]]
const TUNE_DUEL: = [
	["eatlock", "Eating takes (s): no swing, dodge or block, the food heals at the end", 0.0, 2.0, 0.05], 
	["specreset", "Special attack energy given back at a round reset (100 = all of it)", 0.0, 50.0, 5.0], 
	["showspec", "Everyone sees a fighter's special attack energy (1 on, 0 off)", 0.0, 1.0, 1.0]]
const TUNE_ENERGY: = [
	["traveltime", "Travel duration (x)", 0.1, 10.0, 0.1], 
	["combattime", "Combat duration (x)", 0.1, 10.0, 0.1], 
	["travelregen", "Travel regeneration (x)", 0.1, 10.0, 0.1], 
	["combatregen", "Combat regeneration (x)", 0.1, 10.0, 0.1]]
const TUNE_FFAPICK: = [
	["count", "Pickups in use (of the 7 fixed spawn points: Rage middle, Supplies west / east, Special north / south, Rage far north / south)", 0.0, 7.0, 1.0], 
	["respawn", "A taken pickup is back after (s)", 1.0, 120.0, 1.0], ["radius", "Taken within (tiles)", 0.5, 3.0, 0.1], 
	["rage", "Rage lasts (s)", 1.0, 60.0, 1.0], ["ragemult", "Rage multiplies your damage by (x)", 1.0, 10.0, 0.5], 
	["unstuckcd", "Unstuck: seconds before it works again", 1.0, 120.0, 1.0], ["unstuckdist", "Unstuck: moves you at most (tiles)", 2.0, 8.0, 0.5]]
const TUNE_STAM: = [
	["dodge", "Dash costs", 0.0, 50.0, 1.0], ["roll", "Two handed roll costs", 0.0, 50.0, 1.0], ["block", "A blocked hit costs (a parry is free)", 0.0, 50.0, 1.0], 
	["power", "Power attack costs", 0.0, 50.0, 1.0], ["finisher", "Combo finisher / jump slam costs", 0.0, 50.0, 1.0], ["swing", "Any other swing costs", 0.0, 20.0, 0.5], 
	["regen", "Comes back at (points a second, of 100)", 2.0, 50.0, 1.0], ["delay", "Seconds before it starts to come back (after a dodge, block or heavy swing)", 0.05, 3.0, 0.05], 
	["swingregen", "Comes back this much while swinging (x; 0 = not at all, so every swing shows its cost)", 0.0, 1.0, 0.05], ["runregen", "... and while running (x)", 0.05, 1.0, 0.05], 
	["exhaust", "Exhausted for (s) when it hits 0: no dodge, no block", 0.2, 5.0, 0.1], ["recover", "You come out of exhaustion with this much stamina", 0.0, 50.0, 1.0], ["weak", "Exhausted swings do this share of their damage", 0.1, 1.0, 0.05], 
	["walk", "Exhausted: you move at this share of your speed", 0.2, 1.0, 0.05], 
	["perfectdodge", "A perfect dodge gives back", 0.0, 50.0, 1.0], ["parry", "A parry gives back", 0.0, 50.0, 1.0], 
	["dodgecd", "Dodge cooldown: seconds after a dodge ends before the next (0.01 = off)", 0.01, 3.0, 0.05], 
	["jump", "A hop (Space) costs (the slam is the finisher cost on top; free in the hub)", 0.0, 50.0, 1.0]]
const TUNE_POWER: = [
	["min", "Damage at the shortest charge (x)", 1.0, 6.0, 0.1], ["max", "Damage at a full charge (x)", 1.0, 10.0, 0.1], 
	["time", "Seconds to charge fully", 0.3, 3.0, 0.05], 
	["drain", "Stamina a full charge takes (a partial charge that share; 100 = all of it)", 0.0, 200.0, 5.0], 
	["exhaust", "Exhausted this long after the swing when it empties the bar (s)", 0.01, 6.0, 0.1], 
	["slam", "Jump slam: a left click in the air of a hop (1 on, 0 off)", 0.0, 1.0, 1.0]]
const TUNE_STACK: = [
	["window", "Stack window: seconds before a bot can react to a hit", 0.1, 2.0, 0.05], 
	["cancel", "Switch cancel: a weapon switch ends the swing (1 on, 0 off = the swing you made sets the wait)", 0.0, 1.0, 1.0], 
	["speccut", "A special attack may start as soon as the swing before it has hit (1 on, 0 off)", 0.0, 1.0, 1.0], 
	["specqueue", "Middle mouse queues the special for the next click, and the queue survives a weapon switch (1 on, 0 = it swings at once)", 0.0, 1.0, 1.0], 
	["spechit", "A special attack's hit lands this many seconds after it starts", 0.02, 0.6, 0.01], 
	["eatat", "Bots eat below this share of their hit points", 0.1, 0.95, 0.05], ["heal", "Hit points per bite", 5.0, 40.0, 1.0], 
	["eatcd", "Seconds between bites", 0.6, 4.0, 0.1], ["food", "Bites in a bot's pack", 1.0, 28.0, 1.0]]
const TUNE_IMPACT: = [
	["on", "Melee hits throw small npcs back (1 on, 0 off; bosses and PvP bots never)", 0.0, 1.0, 1.0], 
	["light", "Light weapons (dagger, fists): tiles", 0.0, 2.0, 0.05], ["medium", "Medium (sword, whip, spear, staff): tiles", 0.0, 2.0, 0.05], 
	["axe", "Axe, mace: tiles", 0.0, 2.0, 0.05], ["heavy", "Heavy (2h sword, godsword): tiles", 0.0, 2.0, 0.05], ["maul", "Maul: tiles", 0.0, 2.0, 0.05], 
	["big", "Size 2 npcs go this much of it (x)", 0.0, 1.0, 0.05], 
	["stagger", "Seconds before it walks back (it can still attack)", 0.0, 1.5, 0.05]]
const TUNE_DEADLY: = [
	["on", "World npcs fight harder (1 on, 0 off; never bosses, PvP bots or the caves)", 0.0, 1.0, 1.0], 
	["level", "From this combat level", 1.0, 200.0, 1.0], 
	["track", "Keeps coming during a melee wind-up (tiles a second)", 0.0, 4.0, 0.1], 
	["chance", "Chance an attack is a chain of quick hits", 0.0, 1.0, 0.05], ["three", "Of those, the chance of three hits, not two", 0.0, 1.0, 0.05], 
	["wind", "Wind-up of a chain's next hit (s)", 0.1, 1.0, 0.05], ["opening", "After a chain or a missed pounce: stands open, takes x1.5 (s)", 0.1, 3.0, 0.05], 
	["pounce", "Pounces at you from a distance (1 on, 0 off)", 0.0, 1.0, 1.0], ["pmin", "Pounce from at least (tiles)", 1.0, 8.0, 0.25], ["pmax", "Pounce from at most (tiles)", 2.0, 12.0, 0.25], 
	["ptell", "Pounce: warning (s)", 0.2, 2.0, 0.05], ["pspeed", "Pounce: speed (tiles a second)", 4.0, 20.0, 0.5], ["pcd", "Pounce: about this long between them (s)", 2.0, 30.0, 0.5]]
const TUNE_BOT: = [
	["dodge", "Chance to dodge a swing with a dash", 0.0, 1.0, 0.05], ["block", "Chance to block it", 0.0, 1.0, 0.05], 
	["spec", "Chance per swing to use the special attack", 0.0, 1.0, 0.05], 
	["heavy", "Chance per swing of a heavy (with weapon profiles on)", 0.0, 1.0, 0.05], 
	["brawl", "Fighting bots fight each other too: each takes the nearest fighter, bot or player (1 on, 0 off)", 0.0, 1.0, 1.0], 
	["charge", "Charge: they sprint at whoever they fight, use their special whenever they are close and get up with a full bar (1 on, 0 off)", 0.0, 1.0, 1.0], 
	["magic", "Bots cast spells (Ice Barrage). Off: they never cast, and one holding a staff switches to its other gear (1 on, 0 off)", 0.0, 1.0, 1.0], 
	["footwork", "Footwork: between bursts of swings they move like a person: step back, circle, keep their range, run off to eat (1 on, 0 off: they stand and swing)", 0.0, 1.0, 1.0], 
	["smart", "Smart at range: they read how you move: reach for their bow when you run, sprint after a runner, lead their chase, back to melee when you rush them. Each has its own temper (1 on, 0 off)", 0.0, 1.0, 1.0], 
	["jump", "Jump attacks (off for now): a good bot leaps at you from 3 - 6 tiles and slams (it breaks your guard; it can not dodge in the air) (1 on, 0 off)", 0.0, 1.0, 0.0]]
const TUNE_JAD: = [
	["block", "Prayer block: share of each projectile the right prayer stops (1 = all of it, as in the game)", 0.0, 1.0, 0.05], 
	["volley", "Fireballs in a volley", 1.0, 16.0, 1.0], ["rocks", "Rocks in the ranged attack", 1.0, 16.0, 1.0], 
	["homing", "Fireballs: how fast they can turn toward you (radians a second)", 0.0, 3.0, 0.05], ["homet", "Fireballs: seconds they can turn for", 0.0, 3.0, 0.05], 
	["gap", "Seconds between projectiles", 0.05, 1.0, 0.01], 
	["shotmax", "One projectile's max hit (share of his 97)", 0.05, 1.0, 0.01], 
	["fall", "Rocks: seconds to fall", 0.4, 2.5, 0.05], ["radius", "Rocks: radius (tiles)", 0.5, 3.0, 0.1], 
	["scatter", "Rocks: spread around where you are heading (tiles)", 0.0, 5.0, 0.1], 
	["windup", "Wind up before an attack (s)", 0.4, 3.0, 0.05], 
	["takescale", "Damage we do to him (x; 0.25 = the real damage per second, 1 = full hits at our four times faster swings)", 0.05, 1.0, 0.05], 
	["judge", "Prayer checked when he releases the attack (1, as in the real fight) or when each projectile lands (0)", 0.0, 1.0, 1.0], 
	["healers", "Healers", 1.0, 8.0, 1.0], ["healat", "Healers come out at or below this share of his hit points (0.6 = 150 of 250, 0.5 = half)", 0.1, 1.0, 0.05], 
	["heal", "Hit points a healer heals", 1.0, 20.0, 1.0], ["healgap", "Seconds between a healer's heals (2.4 = 4 ticks)", 0.6, 6.0, 0.1], 
	["walk", "He walks toward you at this speed (tiles a second; you run at 4.2)", 0.0, 3.0, 0.05], ["stop", "He stops walking this close (tiles; his bite reaches about 4)", 2.0, 10.0, 0.1], 
	["stompcd", "Stomp: seconds between stomps (the first comes about 9 s into the fight)", 3.0, 40.0, 0.5], ["stompmax", "Stomp: he starts one from up to this far away (tiles)", 4.0, 20.0, 0.5], 
	["stompcrouch", "Stomp: the crouch before the leap (s); the landing spot locks when it ends", 0.4, 3.0, 0.05], ["stompair", "Stomp: seconds in the air (the circle shows for this long)", 0.4, 2.0, 0.05], 
	["stomprad", "Stomp: radius of the crushing circle (tiles)", 1.5, 6.0, 0.1]]
const TUNE_TITANS: = [
	["out", "Ranged stretch: how far into its pool a titan wades (tiles from the platform's edge, give or take one; bows reach about 7 to 9)", 1.0, 9.0, 0.5], 
	["open", "Opening: seconds they stay in melee before wading out", 0.0, 15.0, 0.5], 
	["ranged", "Ranged stretch: seconds out in the pool (from getting there)", 3.0, 60.0, 1.0], 
	["melee", "Melee stretch: seconds at the edge (from getting there)", 2.0, 30.0, 0.5], 
	["every", "Elementals: a wave of 3 for every this much damage a titan takes", 20.0, 300.0, 5.0], 
	["fuse", "Elementals: seconds before one explodes", 2.0, 40.0, 0.5], 
	["accx", "Your ranged accuracy on a titan out in its pool, and during a blast (x)", 1.0, 10.0, 0.5], 
	["grace", "Seconds that accuracy lasts after the last blast", 0.0, 10.0, 0.5], 
	["blasts", "Elemental Blast: blasts per cast", 1.0, 8.0, 1.0], ["blastgap", "Seconds between blasts (0.6 = a tick)", 0.3, 2.0, 0.1], 
	["gap", "Phase 2: seconds between the titans' turns", 1.0, 10.0, 0.5], 
	["walllife", "A wall's life (s) unless it is put out", 3.0, 40.0, 1.0], 
	["arrive", "Most damage when a titan lands on you in phase 2 (least is half)", 0.0, 60.0, 1.0], 
	["fury", "One titan down: most the stomp does through Protect from Melee", 0.0, 40.0, 1.0]]
var _pvp_arpg: CheckBox
var _pvp_skill: OptionButton
var _players_box: VBoxContainer
var _pvp_mode: OptionButton
var _pvp_pray: OptionButton
var _pvp_eat: CheckBox
var _pvp_scale: HSlider
var _pvp_scale_label: Label
var _live: = {}
var status: Label
var x_box: SpinBox
var z_box: SpinBox
var lvl_box: SpinBox
var tp_search: LineEdit
var tp_cats: VBoxContainer
var tp_body: VBoxContainer
var tp_selected: = -2
var tp_recent: Array = []
var _item_cache: = {}
var _hidden_items: = {}
const RECENT_FILE: = "user://dev_teleports.json"


func _ready() -> void :
	visible = false
	var f: = FileAccess.open("res://assets/npc_all.json", FileAccess.READ)
	if f != null:
		var raw = JSON.parse_string(f.get_as_text())
		for k in raw:
			npc_names[int(k)] = raw[k]



func sections() -> Dictionary:
	status = Label.new()
	status.add_theme_color_override("font_color", Color(0.6, 0.85, 0.6))
	var out: = {"Player": _player_tab(), "Skills": _skills_tab(), "Items": _items_tab(), "Teleport": _teleport_tab(), "NPCs": _npc_tab(), 
		"Players": _players_section(), "Loadouts": _loadouts_section(), "Dummies": _dummies_section(), "Triggers": _triggers_section(), "Bots": _bots_section(), 
		"SlayerTps": _slayer_tps_section()}
	if hotkeys != null:
		out["Hotkeys"] = _hotkeys_tab()
	if crowd != null:
		out["Crowd"] = _spawner_tab()
	if director != null:
		out["Camera"] = _camera_tab()
	if gfx != null:
		out["Graphics"] = _graphics_tab()
	return out



func on_tune(table: Dictionary) -> void :
	if window != null:
		window.on_tune(table)


func tune_lines() -> Array:
	return window.login_lines() if window != null else []



func _make_theme() -> Theme:
	var t: = Theme.new()
	t.default_font_size = 15
	t.set_color("font_color", "Label", Color(0.88, 0.9, 0.95))
	t.set_stylebox("panel", "PanelContainer", _flat(Color(0.09, 0.1, 0.13), 0, 0))
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", _flat(Color(0.13, 0.15, 0.19), 8, 1, Color(0.22, 0.25, 0.32)))
	for kind in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", kind, _flat(Color(0.2, 0.23, 0.3), 5, 0, Color.BLACK, Vector4(12, 7, 12, 7)))
		t.set_stylebox("hover", kind, _flat(Color(0.26, 0.31, 0.41), 5, 0, Color.BLACK, Vector4(12, 7, 12, 7)))
		t.set_stylebox("pressed", kind, _flat(Color(0.18, 0.42, 0.72), 5, 0, Color.BLACK, Vector4(12, 7, 12, 7)))
		t.set_stylebox("focus", kind, _flat(Color(0, 0, 0, 0), 5, 2, Color(0.4, 0.65, 1.0), Vector4(12, 7, 12, 7)))
	t.set_stylebox("normal", "LineEdit", _flat(Color(0.06, 0.07, 0.09), 5, 1, Color(0.25, 0.28, 0.35), Vector4(10, 6, 10, 6)))
	t.set_stylebox("focus", "LineEdit", _flat(Color(0.06, 0.07, 0.09), 5, 2, Color(0.4, 0.65, 1.0), Vector4(10, 6, 10, 6)))
	t.set_stylebox("panel", "ItemList", _flat(Color(0.06, 0.07, 0.09), 5, 1, Color(0.25, 0.28, 0.35)))
	t.set_stylebox("panel", "PopupPanel", _flat(Color(0.09, 0.1, 0.13), 6, 1, Color(0.3, 0.35, 0.45), Vector4(8, 8, 8, 8)))
	t.set_type_variation("NavButton", "Button")
	t.set_stylebox("normal", "NavButton", _flat(Color(0, 0, 0, 0), 5, 0, Color.BLACK, Vector4(14, 8, 14, 8)))
	t.set_stylebox("hover", "NavButton", _flat(Color(0.16, 0.19, 0.25), 5, 0, Color.BLACK, Vector4(14, 8, 14, 8)))
	t.set_stylebox("pressed", "NavButton", _flat(Color(0.18, 0.42, 0.72), 5, 0, Color.BLACK, Vector4(14, 8, 14, 8)))
	t.set_stylebox("hover_pressed", "NavButton", _flat(Color(0.2, 0.46, 0.78), 5, 0, Color.BLACK, Vector4(14, 8, 14, 8)))
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("h_separation", "HFlowContainer", 10)
	t.set_constant("v_separation", "HFlowContainer", 8)
	t.set_constant("h_separation", "GridContainer", 16)
	t.set_constant("v_separation", "GridContainer", 8)
	return t


func _flat(color: Color, radius: = 4, border: = 0, border_color: = Color.BLACK, margins: = Vector4(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_color
	sb.content_margin_left = margins.x
	sb.content_margin_top = margins.y
	sb.content_margin_right = margins.z
	sb.content_margin_bottom = margins.w
	return sb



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
	h.add_theme_font_size_override("font_size", 16)
	h.add_theme_color_override("font_color", Color(0.86, 0.72, 0.44))
	body.add_child(h)
	m.add_child(body)
	card.add_child(m)
	parent.add_child(card)
	return body



func is_open() -> bool:
	return window != null and window.is_open()


func _send(line: String, note: = "") -> void :
	command.emit(line)
	if note != "" and status != null:
		status.text = note


func _button(text: String, cb: Callable) -> Button:
	var b: = Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b




func _spin_row(parent: Control, specs: Array) -> Array:
	var row: = HFlowContainer.new()
	var vals: = []
	for spec in specs:
		var box: = HBoxContainer.new()
		var l: = Label.new()
		l.text = String(spec[0])
		box.add_child(l)
		var sb: = SpinBox.new()
		sb.min_value = spec[2]
		sb.max_value = spec[3]
		sb.value = spec[1]
		sb.custom_minimum_size = Vector2(100, 0)
		box.add_child(sb)
		row.add_child(box)
		vals.append(sb)
	parent.add_child(row)
	return vals


func _player_tab() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Player"
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)

	var me: = _card(v, "Character")
	var toggles: = HFlowContainer.new()
	var god: = CheckButton.new()
	god.text = "God mode"
	god.tooltip_text = "Monsters can not hurt you"
	god.toggled.connect( func(on): _send("devgod %d" % (1 if on else 0), "God mode %s" % ("on" if on else "off")))
	toggles.add_child(god)
	var tank: = CheckButton.new()
	tank.text = "Never die"
	tank.tooltip_text = "Every hit still lands (hitsplats, prayer, poison, the fight's mechanics); your hitpoints are topped up after it and you can not die. For testing bosses, unlike god mode."
	tank.toggled.connect( func(on): _send("devtank %d" % (1 if on else 0), "Never die %s" % ("on" if on else "off")))
	toggles.add_child(tank)
	var inf_spec: = CheckButton.new()
	inf_spec.text = "Infinite special attack"
	inf_spec.tooltip_text = "Middle mouse swings with the special; it never costs energy"
	inf_spec.toggled.connect( func(on): _send("devspec %d" % (1 if on else 0), "Infinite special %s" % ("on" if on else "off")))
	toggles.add_child(inf_spec)
	var no_runes: = CheckButton.new()
	no_runes.text = "Spells need no runes"
	no_runes.tooltip_text = "Every combat spell you have the Magic level for can be cast with an empty pack, and casting uses nothing up. (A PvP loadout also switches this on.)"
	no_runes.toggled.connect( func(on): _send("devrunes %d" % (1 if on else 0), "Spells need no runes: %s" % ("on" if on else "off")))
	toggles.add_child(no_runes)
	var fly: = CheckButton.new()
	fly.text = "Fly mode"
	fly.tooltip_text = "Move keys, Jump up, Dodge down, Sprint faster; no collision"
	fly.toggled.connect( func(on):
		fly_toggled.emit(on)
		_send("devfly %d" % (1 if on else 0), "Fly %s" % ("on" if on else "off")))
	toggles.add_child(fly)
	fly_check = fly
	me.add_child(toggles)
	var speed_row: = HBoxContainer.new()
	var sl: = Label.new()
	sl.text = "Fly speed"
	speed_row.add_child(sl)
	var slider: = HSlider.new()
	slider.min_value = 8
	slider.max_value = 200
	slider.value = 40
	slider.custom_minimum_size = Vector2(260, 20)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect( func(val): fly_speed_changed.emit(val))
	speed_row.add_child(slider)
	me.add_child(speed_row)
	var quick: = HFlowContainer.new()
	quick.add_child(_button("Heal to full", func(): _send("devheal", "Healed")))
	quick.add_child(_button("Combat build (80s, 75+ for godswords)", func():
		for i in [0, 1, 2, 3]:
			_send("devlevel %d 80" % i)
		_send("devlevel 5 52", "Combat build set")))
	quick.add_child(_button("All skills 99", func(): _send("devall 99", "All skills 99")))
	quick.add_child(_button("Reset skills", func(): _send("devreset", "Skills reset")))
	quick.add_child(_button("Clear inventory", func(): _send("devclear", "Inventory cleared")))
	me.add_child(quick)


	var hc: = _card(v, "Horde: real monsters (the server runs them: real combat, drops, XP)")
	var hpick_row: = HBoxContainer.new()
	var hl: = Label.new()
	hl.text = "Monster"
	hpick_row.add_child(hl)
	var hpick = NPC_PICKER.new()
	hpick.names = npc_names
	if OS.get_cmdline_user_args().has("--devpick"):
		hpick.call_deferred("_open")
	hpick_row.add_child(hpick)
	hc.add_child(hpick_row)
	var horde_vals: = _spin_row(hc, [["Monsters", 100, 1, 400], ["Waves", 10, 1, 100], ["Every (s)", 12, 1, 120]])
	var hbtn: = HBoxContainer.new()
	hbtn.add_child(_button("Start horde", func(): _send("devhorde %d %d %d %d" % [int(horde_vals[0].value), int(horde_vals[1].value), int(horde_vals[2].value), hpick.npc_id], "Horde started: %s" % hpick.text)))
	hbtn.add_child(_button("Stop", func(): _send("devhorde 0 1 1", "Horde stopped")))
	hc.add_child(hbtn)


	if crowd != null:
		var cc: = _card(v, "Crowd: thousands of monsters (client only; the Spawner section has every option)")
		var cpick_row: = HBoxContainer.new()
		var cl: = Label.new()
		cl.text = "Monster"
		cpick_row.add_child(cl)
		var cpick = NPC_PICKER.new()
		cpick.names = npc_names
		cpick_row.add_child(cpick)
		cc.add_child(cpick_row)
		var crowd_vals: = _spin_row(cc, [["Monsters", 1000, 1, 4000], ["Waves", 8, 1, 100], ["Every (s)", 6, 1, 120]])
		var cbtn: = HFlowContainer.new()
		cbtn.add_child(_button("Start crowd", func(): crowd.start(int(crowd_vals[0].value), int(crowd_vals[1].value), float(crowd_vals[2].value), cpick.npc_id)))
		cbtn.add_child(_button("Stop", func(): crowd.stop()))
		var cshadow: = CheckButton.new()
		cshadow.text = "Shadows"
		cshadow.button_pressed = crowd.p["shadows"] > 0.5
		cshadow.toggled.connect( func(on): crowd.set_shadows(on))
		cbtn.add_child(cshadow)
		cc.add_child(cbtn)
		var tune: = VBoxContainer.new()
		tune.visible = false
		var tune_btn: = _button("Crowd tuning (damage, hit sizes, swing arc...)", func(): tune.visible = not tune.visible)
		cc.add_child(tune_btn)
		for key in crowd.PARAMS:
			if key == "shadows":
				continue
			var spec: Array = crowd.PARAMS[key]
			var crow: = HBoxContainer.new()
			var clab: = Label.new()
			clab.text = String(spec[0])
			clab.custom_minimum_size = Vector2(340, 0)
			crow.add_child(clab)
			var cs: = HSlider.new()
			cs.min_value = spec[1]
			cs.max_value = spec[2]
			cs.step = spec[3]
			cs.value = crowd.p[key]
			cs.custom_minimum_size = Vector2(240, 0)
			cs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var cval: = Label.new()
			cval.text = "%.2f" % float(crowd.p[key])
			cval.custom_minimum_size = Vector2(60, 0)
			cs.value_changed.connect( func(val):
				crowd.p[key] = val
				cval.text = "%.2f" % val)
			crow.add_child(cs)
			crow.add_child(cval)
			tune.add_child(crow)
		cc.add_child(tune)

	var fc: = _card(v, "Fight Caves")
	var fk: = HFlowContainer.new()
	fk.add_child(_button("Fight Caves kit (all 99, ranged gear, potions, sharks)", func(): _send("devkit 0")))
	fk.add_child(_button("Leave the Fight Caves", func(): _send("cave leave", "Left the cave")))
	fc.add_child(fk)
	var wave_row: = HBoxContainer.new()
	var wave_box: = SpinBox.new()
	wave_box.min_value = 1
	wave_box.max_value = 63
	wave_box.value = 1
	wave_row.add_child(wave_box)
	wave_row.add_child(_button("Start the Fight Caves at this wave (63 = Jad)", func(): _send("cave wave %d" % int(wave_box.value), "Fight Caves wave %d" % int(wave_box.value))))
	fc.add_child(wave_row)

	var inferno_row: = HBoxContainer.new()
	var inferno_box: = SpinBox.new()
	inferno_box.min_value = 1
	inferno_box.max_value = 69
	inferno_box.value = 1
	inferno_row.add_child(inferno_box)
	inferno_row.add_child(_button("Start the Inferno at this wave (69 = Zuk)", func(): _send("devinferno %d" % int(inferno_box.value), "Inferno wave %d" % int(inferno_box.value))))
	fc.add_child(inferno_row)
	return scroll




func _players_section() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Players"
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)
	var ar: = _card(v, "Arena")
	var note: = Label.new()
	note.text = "A 24 x 24 tile duel ring outside the map: stone floor, braziers, dark surroundings."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(420, 0)
	ar.add_child(note)
	var row: = HFlowContainer.new()
	row.add_child(_button("Go to the arena", func(): _send("devtp 684 678 0", "Teleported to the PvP arena")))
	row.add_child(_button("Back to Lumbridge", func(): _send("devtp 3222 3218 0", "Teleported to Lumbridge")))
	ar.add_child(row)
	var sk: = _card(v, "Skullslayer Arena")
	var sknote: = Label.new()
	sknote.text = "The 48 m stone fortress built in Blender: a sand courtyard round a chasm, bridges up to the platform, cover in each quadrant. PvP counts there; a knockout gets up at the west or east end."
	sknote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sknote.custom_minimum_size = Vector2(420, 0)
	sk.add_child(sknote)
	var skrow: = HFlowContainer.new()
	skrow.add_child(_button("West spawn", func(): _send("devtp 781 672 0", "Teleported to the Skullslayer Arena (west spawn)")))
	skrow.add_child(_button("East spawn", func(): _send("devtp 818 672 0", "Teleported to the Skullslayer Arena (east spawn)")))
	skrow.add_child(_button("North gate", func(): _send("devtp 800 690 0", "Teleported to the Skullslayer Arena (north gate)")))
	sk.add_child(skrow)
	var ffa: = HFlowContainer.new()
	ffa.add_child(_button("Free for all: 6 bots", func(): _send("pvpffa 6", "Free for all: 6 bots in the Skullslayer Arena")))
	ffa.add_child(_button("Free for all: 4 bots", func(): _send("pvpffa 4", "Free for all: 4 bots in the Skullslayer Arena")))
	ffa.add_child(_button("End it", func():
		_send("pvpclear", "The bots are gone")
		_send("tune bot charge 0", "Bots no longer charge")
		_send("pvpscale 90", "The free for all is over: normal swings back to 90 %")))
	ffa.tooltip_text = "A deathmatch: a mix of kits round the courtyard, every one against everyone (you too). They switch gear, eat, dodge, sprint at their target and use specials; no protection prayers, and a normal swing deals its full max hit (End it puts it back to 90 %). A knockout gets up where it started. You go to the west end."
	sk.add_child(ffa)
	var cc: = _card(v, "Coordinates")
	var show_coords: = CheckBox.new()
	show_coords.text = "Show my world coordinates under the minimap"
	show_coords.toggled.connect( func(on: bool): if coords_show_cb.is_valid(): coords_show_cb.call(on))
	cc.add_child(show_coords)
	cc.add_child(_button("Copy my coordinates", func():
		var text: String = coords_cb.call() if coords_cb.is_valid() else ""
		if text != "":
			DisplayServer.clipboard_set(text)
			status.text = "Copied \"%s\"" % text))

	var pc: = _card(v, "Players online")
	var pnote: = Label.new()
	pnote.text = "Other players on this server. Inside the arena ring you can hurt each other (melee, arrows, spells, specials); knockouts reset the round."
	pnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pnote.custom_minimum_size = Vector2(420, 0)
	pc.add_child(pnote)
	_players_box = VBoxContainer.new()
	pc.add_child(_players_box)
	pc.add_child(_button("Refresh", func(): command.emit("plist")))
	return scroll


func _loadouts_section() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Loadouts"
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)
	var lo: = _card(v, "Loadouts")
	var lnote: = Label.new()
	lnote.text = "Become a build: everything you wear and carry is replaced by its gear, its switches (special weapons, the melee / ranged switch), potions and food. Pair the switches with Settings > Hotkeys."
	lnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lnote.custom_minimum_size = Vector2(420, 0)
	lo.add_child(lnote)
	var build_levels: = CheckBox.new()
	build_levels.text = "Also use the build's combat levels (a pure really has 1 Defence)"
	lo.add_child(build_levels)
	var lrow: = HFlowContainer.new()
	var lnames: = ["LMS Pure", "LMS Zerker", "Obby mauler", "Granite mauler", "Range tank", "Hybrid", "Tribrid", "Dharok", "LMS Max/Med"]
	for k in lnames.size():
		var li: int = k
		lrow.add_child(_button(lnames[k], func(): _send("pvpkit %d %d" % [li, 1 if build_levels.button_pressed else 0], "Loadout: " + lnames[li])))
	lo.add_child(lrow)
	return scroll




var pvp_scale_row: Control


func _dummies_section() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Dummies"
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)
	var du: = _card(v, "Test dummies")
	var dnote: = Label.new()
	dnote.text = "Spawns a player-like dummy four tiles in front of you, wearing the build's gear. It never attacks. Your hits roll real accuracy and max hit against its defence level and armour; it gets up three seconds after it dies."
	dnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dnote.custom_minimum_size = Vector2(420, 0)
	du.add_child(dnote)
	var kits: = HFlowContainer.new()
	var kit_names: = ["LMS Pure (1 Def)", "LMS Zerker (45 Def)", "Obby mauler", "Granite mauler", "Range tank", "Hybrid", "Tribrid", "Dharok", "LMS Max/Med"]
	for k in kit_names.size():
		var idx: int = k
		kits.add_child(_button(kit_names[k], func():
			_pvp_sync()
			_send("pvpbot %d" % idx, "Spawned: " + kit_names[idx])))
	du.add_child(kits)

	var drow: = HFlowContainer.new()
	var ml: = Label.new()
	ml.text = "They"
	drow.add_child(ml)
	var mode: = OptionButton.new()
	_pvp_mode = mode
	for nm in ["Stand still", "Wander", "Fight back"]:
		mode.add_item(nm)
	mode.tooltip_text = "Fight back: they chase you and attack with their weapon at its real speed (a whip every 4 ticks), with real accuracy and max hit against your gear. Your protection prayer takes 40 % off, a dash dodges, a block softens it."
	mode.item_selected.connect( func(i): _send("pvpmode %d" % i, "Dummies: " + mode.get_item_text(i)))
	drow.add_child(mode)
	var pl: = Label.new()
	pl.text = "   Prayer"
	drow.add_child(pl)
	var pray: = OptionButton.new()
	_pvp_pray = pray
	for nm in ["None", "Protect from Melee", "Protect from Missiles", "Protect from Magic", "Automatic (the style that last hit them)"]:
		pray.add_item(nm)
	pray.tooltip_text = "Automatic: they pray against the style of your last hit, one stack window (0.6 s) late. A hit from a different weapon inside that window lands before the switch."
	pray.item_selected.connect( func(i): _send("pvppray %d" % i, "Dummy prayer: " + pray.get_item_text(i)))
	drow.add_child(pray)
	var eat: = CheckBox.new()
	_pvp_eat = eat
	eat.text = "They eat"
	eat.tooltip_text = "They eat when they are low (settings under Combat > Stacking and magic). They cannot eat inside a stack window, so a stack is how you get a kill through the food."
	eat.toggled.connect( func(on): _send("pvpeat %d" % (1 if on else 0), "Dummies eat: " + ("yes" if on else "no")))
	drow.add_child(eat)
	var tags: = CheckBox.new()
	tags.text = "Name tags"
	tags.button_pressed = preload("res://npcs.gd").read_bot_tags()
	tags.tooltip_text = "The bots' name, level and special energy over their heads (off: a clean picture for filming). Their protection prayer still shows."
	tags.toggled.connect( func(on): preload("res://npcs.gd").set_bot_tags(get_tree(), on))
	drow.add_child(tags)
	var skl: = Label.new()
	skl.text = "Skill"
	drow.add_child(skl)
	var skill: = OptionButton.new()
	_pvp_skill = skill
	for nm in ["Novice", "Average", "Good", "Sweaty"]:
		skill.add_item(nm)
	skill.selected = 1
	skill.tooltip_text = "Novice: one weapon, slow to react. Average and up: they switch gear (on the game tick, like you), follow an arrow or spell with a melee hit or a special, save the special for when it can finish you, and pick a style you are not praying against. Higher means faster switches, more stacks, better reads, more dodges and blocks."
	skill.item_selected.connect( func(i): _send("pvpskill %d" % i, "Dummies' skill: " + skill.get_item_text(i)))
	drow.add_child(skill)
	var arpg: = CheckBox.new()
	_pvp_arpg = arpg
	arpg.text = "Our moves"
	arpg.button_pressed = true
	arpg.tooltip_text = "When they fight back they use our mechanics: fast swings and combo chains at the same damage share as yours, a dodge dash with its invulnerable moment, a block (a power attack or jump slam breaks it) and their weapon's special attack. Off: one real blow per weapon tick, as in OSRS. Chances are under AI > Bot moves."
	arpg.toggled.connect( func(on): _send("pvparpg %d" % (1 if on else 0), "Dummies use our moves: " + ("yes" if on else "no")))
	drow.add_child(arpg)
	drow.add_child(_button("Remove all dummies", func(): _send("pvpclear", "Dummies removed")))
	drow.add_child(_button("Despawn the last one I spawned", func(): _send("devundo")))
	du.add_child(drow)
	var srow: = HBoxContainer.new()
	var sl: = Label.new()
	sl.text = "Damage of a normal swing (% of the real max hit)"
	sl.custom_minimum_size = Vector2(330, 0)
	srow.add_child(sl)
	var scale: = HSlider.new()
	scale.min_value = 5
	scale.max_value = 150
	scale.step = 5
	scale.value = 90
	scale.custom_minimum_size = Vector2(170, 20)
	var sval: = Label.new()
	sval.text = "90 %"
	scale.value_changed.connect( func(x):
		sval.text = "%d %%" % int(x)
		_send("pvpscale %d" % int(x)))
	_pvp_scale = scale
	_pvp_scale_label = sval
	on_live({})
	srow.add_child(scale)
	srow.add_child(sval)
	du.add_child(srow)
	pvp_scale_row = srow
	var snote: = Label.new()
	snote.text = "We swing about four times as fast as the real weapons, so 25 % keeps the damage per second real. Special attacks always deal one full real blow.\nStacking: your first hit opens a 0.6 s window in which the dummy cannot eat or change its prayer. A hit from a different weapon inside it is a stack (shown as STACK and the total). Hitting again with the same weapon lets the dummy react first."
	snote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	snote.custom_minimum_size = Vector2(420, 0)
	du.add_child(snote)
	return scroll





func _hotkeys_tab() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Hotkeys"
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)
	var c: = _card(v, "Hotkeys")
	var note: = Label.new()
	note.text = "One key (or a mouse side button) per action. A gear set wears its items from your pack in one press: put on what you want, then press \"All I am wearing\" or \"Weapon + shield\". A bound key wins over the game's own shortcut for that key."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(420, 0)
	c.add_child(note)
	var add: = HFlowContainer.new()
	for k in hotkeys.TYPES.size():
		var type: String = hotkeys.TYPES[k]
		add.add_child(_button("+ " + str(hotkeys.TYPE_NAMES[k]), func():
			hotkeys.add_binding(type)
			_refresh_hotkeys()))
	var bar: = CheckButton.new()
	bar.text = "Show the bar"
	bar.button_pressed = hotkeys.show_bar
	bar.toggled.connect( func(on):
		hotkeys.show_bar = on
		hotkeys.save_bindings())
	add.add_child(bar)
	c.add_child(add)
	_hk_box = VBoxContainer.new()
	_hk_box.add_theme_constant_override("separation", 8)
	c.add_child(_hk_box)
	_refresh_hotkeys()
	return scroll


func _refresh_hotkeys() -> void :
	if _hk_box == null:
		return
	for ch in _hk_box.get_children():
		ch.queue_free()
	var sp: = preload("res://side_panels.gd")
	for i in hotkeys.bindings.size():
		var idx: int = i
		var b: Dictionary = hotkeys.bindings[i]
		var row: = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var key: = Button.new()
		key.custom_minimum_size = Vector2(110, 0)
		var kn: String = hotkeys.key_name(int(b["key"]))
		key.text = "Press a key..." if _hk_capture == idx else (kn if kn != "" else "Set key")
		key.tooltip_text = "Click, then press the key or mouse side button (Esc cancels, Backspace clears)"
		key.pressed.connect( func():
			_hk_capture = idx
			_refresh_hotkeys())
		row.add_child(key)
		var kind: = Label.new()
		kind.text = str(hotkeys.TYPE_NAMES[hotkeys.TYPES.find(str(b["type"]))]).get_slice(" /", 0)
		kind.custom_minimum_size = Vector2(110, 0)
		row.add_child(kind)
		var nm: = LineEdit.new()
		nm.text = str(b.get("name", ""))
		nm.placeholder_text = "Name"
		nm.tooltip_text = "The name under the slot on the bar (empty: a short one is made up)"
		nm.max_length = 8
		nm.custom_minimum_size = Vector2(76, 0)
		nm.text_changed.connect( func(t):
			hotkeys.bindings[idx]["name"] = t
			hotkeys.save_bindings())
		row.add_child(nm)
		match str(b["type"]):
			"gear":

				var held: = HFlowContainer.new()
				held.custom_minimum_size = Vector2(230, 0)
				held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				for item_id in b["items"]:
					var ic: = TextureRect.new()
					ic.texture = hotkeys.items_ui.icon_for(int(item_id), 1) if hotkeys.items_ui != null else null
					ic.tooltip_text = hotkeys.items_ui.item_name(int(item_id)) if hotkeys.items_ui != null else str(item_id)
					ic.custom_minimum_size = Vector2(32, 28)
					ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					held.add_child(ic)
				if (b["items"] as Array).is_empty():
					var none: = Label.new()
					none.text = "(nothing yet: wear it, then press a button)"
					held.add_child(none)
				row.add_child(held)
				row.add_child(_button("All I am wearing", func():
					hotkeys.bindings[idx]["items"] = hotkeys.worn_now(false)
					hotkeys.save_bindings()
					_refresh_hotkeys()))
				row.add_child(_button("Weapon + shield", func():
					hotkeys.bindings[idx]["items"] = hotkeys.worn_now(true)
					hotkeys.save_bindings()
					_refresh_hotkeys()))
				var preset: = OptionButton.new()
				preset.add_item("From a build...")
				for pr in hotkeys.PRESETS:
					preset.add_item(str(pr[0]))
				preset.tooltip_text = "Fills this slot with a build's gear or one of its switches. The key wears whatever of it is in your pack, so carry the items (a PvP loadout does)."
				preset.item_selected.connect( func(n):
					if n <= 0:
						return
					var pr: Array = hotkeys.PRESETS[n - 1]
					hotkeys.bindings[idx]["items"] = (pr[2] as Array).duplicate()
					if str(hotkeys.bindings[idx].get("name", "")) == "":
						hotkeys.bindings[idx]["name"] = str(pr[1])
					hotkeys.save_bindings()
					_refresh_hotkeys())
				row.add_child(preset)
			"spell":
				var pick: = OptionButton.new()
				for s in sp.SPELLS:
					pick.add_item(str(s[1]))
				pick.selected = clampi(int(b["n"]), 0, sp.SPELLS.size() - 1)
				pick.item_selected.connect( func(n):
					hotkeys.bindings[idx]["n"] = n
					hotkeys.save_bindings())
				pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(pick)
			"pray":
				var ppick: = OptionButton.new()
				for p in sp.PRAYERS:
					ppick.add_item(str(p[0]))
				ppick.selected = clampi(int(b["n"]), 0, sp.PRAYERS.size() - 1)
				ppick.item_selected.connect( func(n):
					hotkeys.bindings[idx]["n"] = n
					hotkeys.save_bindings())
				ppick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(ppick)
			"spec":
				var sl: = Label.new()
				sl.text = "Uses the special attack"
				sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(sl)
			"quick":
				var qpick: = OptionButton.new()
				for q in hotkeys.QUICK:
					qpick.add_item(str(q[0]))
				qpick.selected = clampi(int(b["n"]), 0, hotkeys.QUICK.size() - 1)
				qpick.item_selected.connect( func(n):
					hotkeys.bindings[idx]["n"] = n
					hotkeys.save_bindings())
				qpick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(qpick)
			"loadout":
				var bpick: = OptionButton.new()
				for bd in hotkeys.BUILDS:
					bpick.add_item(str(bd[0]))
				bpick.selected = clampi(int(b["n"]), 0, hotkeys.BUILDS.size() - 1)
				bpick.tooltip_text = "Replaces everything you wear and carry with that build's loadout (as the PvP tab's Loadouts buttons do)"
				bpick.item_selected.connect( func(n):
					hotkeys.bindings[idx]["n"] = n
					hotkeys.save_bindings())
				bpick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(bpick)
			"cmd":
				var le: = LineEdit.new()
				le.text = str(b["text"])
				le.placeholder_text = "a server command, e.g. devheal"
				le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				le.text_changed.connect( func(t):
					hotkeys.bindings[idx]["text"] = t
					hotkeys.save_bindings())
				row.add_child(le)
		row.add_child(_button("Test", func(): hotkeys.run(idx)))
		row.add_child(_button("Remove", func():
			hotkeys.remove_binding(idx)
			_refresh_hotkeys()))
		_hk_box.add_child(row)
	if hotkeys.bindings.is_empty():
		var none: = Label.new()
		none.text = "No hotkeys yet: add one with the buttons above."
		_hk_box.add_child(none)



func _input(event: InputEvent) -> void :
	if _hk_capture < 0 or hotkeys == null:
		return
	var code: = 0
	if event is InputEventKey and event.pressed and not event.echo:
		code = event.keycode
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
		code = - event.button_index
	if code == 0:
		return
	if code != KEY_ESCAPE and _hk_capture < hotkeys.bindings.size():
		hotkeys.bindings[_hk_capture]["key"] = 0 if code == KEY_BACKSPACE else code
		hotkeys.save_bindings()
	_hk_capture = -1
	accept_event()
	_refresh_hotkeys()






func on_live(v: Dictionary) -> void :
	_live.merge(v, true)
	v = _live
	if _pvp_mode == null:
		return
	if v.has("dummy.mode"):
		_pvp_mode.select(int(v["dummy.mode"]))
	if v.has("dummy.pray"):
		_pvp_pray.select(int(v["dummy.pray"]))
	if v.has("dummy.skill"):
		_pvp_skill.select(int(v["dummy.skill"]))
	if v.has("dummy.eat"):
		_pvp_eat.set_pressed_no_signal(float(v["dummy.eat"]) >= 0.5)
	if v.has("dummy.arpg"):
		_pvp_arpg.set_pressed_no_signal(float(v["dummy.arpg"]) >= 0.5)
	if v.has("dummy.damage") and _pvp_scale != null:
		_pvp_scale.set_value_no_signal(float(v["dummy.damage"]))
		_pvp_scale_label.text = "%d %%" % int(v["dummy.damage"])



func _pvp_sync() -> void :
	if _pvp_mode == null:
		return
	command.emit("pvpmode %d" % maxi(_pvp_mode.selected, 0))
	command.emit("pvppray %d" % maxi(_pvp_pray.selected, 0))
	command.emit("pvpeat %d" % (1 if _pvp_eat.button_pressed else 0))
	command.emit("pvparpg %d" % (1 if _pvp_arpg.button_pressed else 0))
	command.emit("pvpskill %d" % maxi(_pvp_skill.selected, 0))



func on_players(msg: Dictionary) -> void :
	if _players_box == null:
		return
	for c in _players_box.get_children():
		c.queue_free()
	var others: = 0
	for p in msg.get("p", []):
		if int(p[0]) == int(msg.get("me", -1)):
			continue
		others += 1
		var row: = HBoxContainer.new()
		var l: = Label.new()
		l.text = "%s  (level %d)  at %d, %d" % [str(p[1]), int(p[5]), int(p[2]), int(p[3])]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var tx: = int(p[2]) + 1
		var tz: = int(p[3])
		var lv: = int(p[4])
		row.add_child(_button("Go to", func(): _send("devtp %d %d %d" % [tx, tz, lv], "Teleported next to " + str(p[1]))))
		_players_box.add_child(row)
	if others == 0:
		var none: = Label.new()
		none.text = "Nobody else is online."
		_players_box.add_child(none)


func _skills_tab() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Skills"
	var v: = VBoxContainer.new()
	scroll.add_child(v)
	var all_row: = HBoxContainer.new()
	var al: = Label.new()
	al.text = "ALL"
	al.custom_minimum_size = Vector2(96, 0)
	all_row.add_child(al)
	for l in LEVEL_BUTTONS:
		var level: int = l
		all_row.add_child(_button(str(level), func(): _send("devall %d" % level, "All skills %d" % level)))
	v.add_child(all_row)
	v.add_child(_button("Farming: grow all my planted crops now", func(): _send("devfarm", "Crops fully grown")))
	var grid: = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	v.add_child(grid)
	for i in SKILLS.size():
		var idx: = i
		var row: = HBoxContainer.new()
		var lab: = Label.new()
		lab.text = SKILLS[i]
		lab.custom_minimum_size = Vector2(96, 0)
		row.add_child(lab)
		for l in LEVEL_BUTTONS:
			var level: int = l
			row.add_child(_button(str(level), func(): _send("devlevel %d %d" % [idx, level], "%s %d" % [SKILLS[idx], level])))
		grid.add_child(row)
	return scroll






const TRIGGERS: = [
	["Woodcutting", "A bird's nest falls by your feet, as if a log had just rolled it.", [
		["Nest (random roll)", "nest"], ["Seed nest", "nest_seed"], ["Ring nest", "nest_ring"], 
		["Red egg nest", "nest_red"], ["Green egg nest", "nest_green"], ["Blue egg nest", "nest_blue"]]], 
	["Mining", "The gem table an ore rock rolls, without the 1 in 256 wait.", [["Gem drop", "gem"]]], 
	["Farming", "Your own patches and seedlings only.", [
		["Grow all my crops and compost bins", "farm_grow"], ["Seedlings to saplings now", "farm_saplings"], 
		["Farming test kit (tools, seeds, pots, sacks, baskets)", "farm_kit"]]], 
	["Slayer", "Your own task.", [
		["New task", "slayer_new"], ["Down to the last kill", "slayer_last"], ["Finish my task now", "slayer_done"], 
		["+100 Slayer points", "slayer_points"]]], 
]


func _triggers_section() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Triggers"
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var intro: = Label.new()
	intro.text = "Force the rare things a skill or system rolls, to test them without waiting. They happen to you, where you stand."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
	v.add_child(intro)
	for group in TRIGGERS:
		var card: = _card(v, str(group[0]))
		var note: = Label.new()
		note.text = str(group[1])
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
		card.add_child(note)
		var row: = HFlowContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for b in group[2]:
			var label: = str(b[0])
			var key: = str(b[1])
			row.add_child(_button(label, func(): _send("devtrig " + key, "Triggered: " + label)))
		card.add_child(row)
	_quest_card(v)
	return scroll




func _quest_card(v: VBoxContainer) -> void :
	var card: = _card(v, "Quests")
	var note: = Label.new()
	note.text = "Pick a quest. \"Next step\" needs its Quest Helper guide; without one it takes you to the quest giver. Also on the quest list: right-click a quest."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
	card.add_child(note)
	var pick: = OptionButton.new()
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.clip_text = true
	card.add_child(pick)
	var fill: = func():
		var names: Array = quests_cb.call() if quests_cb.is_valid() else []
		var was: = pick.get_item_text(pick.selected) if pick.selected >= 0 else ""
		pick.clear()
		for n in names:
			pick.add_item(str(n))
			if str(n) == was:
				pick.select(pick.item_count - 1)
	card.visibility_changed.connect(fill)
	fill.call()
	var row: = HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b in QUEST_TOOLS:
		var label: = str(b[0])
		var action: = str(b[1])
		row.add_child(_button(label, func():
			if pick.selected >= 0:
				var q: = pick.get_item_text(pick.selected)
				_send("devquest %s %s" % [action, q], "%s: %s" % [label, q])))
	card.add_child(row)



const QUEST_TOOLS: = [["Teleport to quest giver", "giver"], ["Teleport to next step", "next"], ["Give me its items", "items"], 
	["Complete it", "done"], ["Reset it", "reset"]]





const BOT_SCENES: = [
	["Slayer tasks", "slayer"], ["Brutus", "brutus"], ["Vorkath", "vorkath"], ["General Graardor", "graardor"], ["King Black Dragon", "kbd"], 
	["Scurrius", "scurrius"], ["Giant Mole", "giant_mole"], ["Corporeal Beast", "corporeal_beast"], ["Vardorvis", "vardorvis"], ["Zulrah", "zulrah"], ["Nex", "nex"], 
	["World boss event", "worldboss"], ["Gemstone Crab", "gemstonecrab"], 
	["Pest Control", "pestcontrol"], ["Castle Wars", "castlewars"], ["Soul Wars", "soulwars"], 
	["Bankstanding", "bank"], ["Skilling", "skilling"], ["Lumbridge cows", "cows"], ["High Alchemy", "alch"], 
]
var bot_count: SpinBox
var bot_status: Label


func _bots_section() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Bots"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var card: = _card(v, "Stress-test bots")
	card.add_child(_bot_note("Real players for the server with nobody behind them: they fight, queue, bank and skill. Nothing of them is saved. The live server refuses this."))
	bot_count = _spin_row(card, [["How many", 20, 1, 400]])[0]
	var row: = HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_button("Spawn mix", func(): _send("bots spawn %d" % int(bot_count.value), "Spawning bots")))
	row.add_child(_button("Clear all", func(): _send("bots clear", "Clearing the bots")))
	row.add_child(_button("Refresh status", func(): _send("bots status")))
	row.add_child(_button("Where are they", func(): _send("bots where", "A few bots' place and task: in the chat box")))
	row.add_child(_button("Network ticket", func(): _send("bots net %d" % int(bot_count.value), "A ticket for bots over real connections: tools/stress_net.py")))
	card.add_child(row)
	card.add_child(_bot_note("30% bosses, 20% cows, 20% skilling, 10% alching, 10% banking, 5% Slayer and 5% minigames."))
	card.add_child(_bot_note("Network ticket: the same bots, each on a real connection from another PC (python tools/stress_net.py --host <server> --ticket <ticket>)."))
	bot_status = _bot_note("Press Refresh status.")
	bot_status.add_theme_color_override("font_color", Color(0.6, 0.85, 0.6))
	card.add_child(bot_status)
	var list: = _card(v, "Scenarios")
	for b in BOT_SCENES:
		var scene: = str(b[1])
		var line: = HFlowContainer.new()
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lab: = Label.new()
		lab.text = str(b[0])
		lab.custom_minimum_size = Vector2(170, 0)
		line.add_child(lab)
		line.add_child(_button("Move here", func(): _send("bots move %d %s" % [int(bot_count.value), scene], "Moving bots")))
		line.add_child(_button("Spawn here", func(): _send("bots spawn %d %s" % [int(bot_count.value), scene], "Spawning bots")))
		line.add_child(_button("Clear", func(): _send("bots clear " + scene, "Clearing bots")))
		list.add_child(line)
	return scroll


func _bot_note(text: String) -> Label:
	var l: = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
	return l



func on_botstat(msg: Dictionary) -> void :
	if bot_status != null:
		bot_status.text = str(msg.get("text", ""))




var slayer_tps_rows: Array = []
var slayer_tps_list: VBoxContainer
var slayer_tps_search: LineEdit
var slayer_tps_status: Label




func _slayer_tps_section() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "SlayerTps"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var card: = _card(v, "Slayer teleports")
	card.add_child(_bot_note("Where /slayer tp can land for each task (as a combat 126 player). The player picks one of a task's places, so each place has its own button. Red: the teleport skips it (no route to the monsters). \"Real tp\" replaces your task with that one and casts the real teleport."))
	var top: = HFlowContainer.new()
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_button("Load list", func(): _send("devslayerlist", "Asking the server for the Slayer teleports")))
	slayer_tps_search = LineEdit.new()
	slayer_tps_search.placeholder_text = "search task"
	slayer_tps_search.clear_button_enabled = true
	slayer_tps_search.custom_minimum_size = Vector2(200, 0)
	slayer_tps_search.text_changed.connect( func(_t): _slayer_tps_fill())
	top.add_child(slayer_tps_search)
	card.add_child(top)
	slayer_tps_status = _bot_note("Press Load list.")
	slayer_tps_status.add_theme_color_override("font_color", Color(0.6, 0.85, 0.6))
	card.add_child(slayer_tps_status)
	slayer_tps_list = VBoxContainer.new()
	slayer_tps_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(slayer_tps_list)
	return scroll



func on_slayertps(msg: Dictionary) -> void :
	slayer_tps_rows = msg.get("rows", []) as Array
	var places: = 0
	var bad: = 0
	for r in slayer_tps_rows:
		var spots: Array = (r as Dictionary).get("spots", [])
		places += spots.size()
		if str(r.get("error", "")) != "" or spots.is_empty():
			bad += 1
		for sp in spots:
			if not bool((sp as Dictionary).get("ok", false)):
				bad += 1
	if slayer_tps_status != null:
		slayer_tps_status.text = "%d tasks, %d places, %d with a problem (red)." % [slayer_tps_rows.size(), places, bad]
	_slayer_tps_fill()


func _slayer_tps_fill() -> void :
	if slayer_tps_list == null:
		return
	for c in slayer_tps_list.get_children():
		c.queue_free()
	var find: = slayer_tps_search.text.strip_edges().to_lower() if slayer_tps_search != null else ""
	var red: = Color(1.0, 0.45, 0.4)
	for r in slayer_tps_rows:
		var task: = str(r.get("task", ""))
		var master: = str(r.get("master", ""))
		if find != "" and not task.to_lower().contains(find):
			continue
		var line: = HFlowContainer.new()
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lab: = Label.new()
		lab.text = task + (" (Krystilia)" if master != "" else "")
		lab.custom_minimum_size = Vector2(190, 0)
		lab.clip_text = true
		lab.tooltip_text = lab.text
		line.add_child(lab)
		var err: = str(r.get("error", ""))
		var spots: Array = r.get("spots", [])
		if err != "" or spots.is_empty():
			var e: = Label.new()
			e.text = err if err != "" else "no landing"
			e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			e.custom_minimum_size = Vector2(240, 0)
			e.add_theme_color_override("font_color", red)
			line.add_child(e)
		for sp in spots:
			var x: = int(sp.get("x", 0))
			var z: = int(sp.get("z", 0))
			var l: = int(sp.get("l", 0))
			var b: = _button("%d, %d%s" % [x, z, ", lvl %d" % l if l > 0 else ""], func(): _tp_go("%s landing" % task, x, z, l))
			b.tooltip_text = "Go to this landing tile" if bool(sp.get("ok", false)) else "The teleport skips this place: no route from it to the monsters"
			if not bool(sp.get("ok", false)):
				b.add_theme_color_override("font_color", red)
			line.add_child(b)
		if err == "" and task != "Boss":
			var who: = master if master != "" else "duradel"
			line.add_child(_button("Real tp", func():
				_send("slayer settask %s 20 %s" % [task.replace(" ", "_"), who])
				_send("slayer tp", "Real Slayer teleport: " + task)))
		slayer_tps_list.add_child(line)




func _items_tab() -> Control:
	var v: = VBoxContainer.new()
	v.name = "Items"
	var top: = HBoxContainer.new()
	item_search = LineEdit.new()
	item_search.placeholder_text = "search item name or id"
	item_search.custom_minimum_size = Vector2(190, 0)
	item_search.text_changed.connect( func(_t): _refresh_items())
	top.add_child(item_search)
	item_cat = OptionButton.new()
	for c in CATEGORIES:
		item_cat.add_item(c)
	item_cat.item_selected.connect( func(_i): _refresh_items())
	top.add_child(item_cat)
	item_qty = OptionButton.new()
	for q in ["x1", "x10", "x100", "x1000", "x100k"]:
		item_qty.add_item(q)
	top.add_child(item_qty)
	v.add_child(top)
	var body: = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	item_list = Tree.new()
	item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_list.custom_minimum_size = Vector2(0, 120)
	item_list.columns = 2
	item_list.hide_root = true
	item_list.select_mode = Tree.SELECT_ROW
	item_list.set_column_expand(0, true)
	item_list.set_column_expand(1, false)
	item_list.set_column_custom_minimum_width(1, 150)
	item_list.item_selected.connect( func(): _on_item_chosen(item_list.get_selected()))
	body.add_child(item_list)
	var side: = VBoxContainer.new()
	side.custom_minimum_size = Vector2(150, 0)
	body.add_child(side)
	var kl: = Label.new()
	kl.text = "Kits"
	side.add_child(kl)
	var kit_scroll: = ScrollContainer.new()
	kit_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kit_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(kit_scroll)
	var kits: = VBoxContainer.new()
	kits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit_scroll.add_child(kits)
	for k in KITS:
		var name: String = k
		var kb: = _button(name, func(): _give_kit(name))
		kits.add_child(kb)
	side.add_child(_button("+100k coins", func(): _send("devgive 995 100000", "100k coins")))
	return v


func _qty() -> int:
	return [1, 10, 100, 1000, 100000][item_qty.selected]


func open_items() -> void :
	if item_list.get_root() == null or item_list.get_root().get_child_count() == 0:
		_refresh_items()


func _refresh_items() -> void :
	if items_ui == null:
		return
	item_list.clear()
	var root: = item_list.create_item()
	item_ids.clear()
	var q: = item_search.text.strip_edges().to_lower()
	var name_query: = q.trim_suffix("s") if q.length() > 3 else q
	var cat: int = CATEGORIES[item_cat.get_item_text(item_cat.selected)]
	if _hidden_items.is_empty():
		var hf: = FileAccess.open("res://hidden_items.txt", FileAccess.READ)
		if hf != null:
			for line in hf.get_as_text().split("\n"):
				if line.strip_edges().is_valid_int():
					_hidden_items[line.strip_edges().to_int()] = true
	var shown: = 0
	var ids: Array = items_ui.meta.keys()

	ids.sort_custom( func(a, b): return (a >= 60000 and b < 60000) or ((a >= 60000) == (b >= 60000) and a < b))
	for id in ids:
		var m: Dictionary = items_ui.meta[id]
		var nm: String = str(m.get("n", ""))
		if nm == "" or nm.to_lower() == "null":
			continue
		if _hidden_items.has(id):
			continue
		if q != "" and not (name_query in nm.to_lower() or q == str(id) or q in str(weapon_types.get(nm.to_lower(), "")).to_lower()):
			continue
		if cat >= 0 and int(m.get("w", -1)) != cat and not (cat == 13 and "cannonball" in nm.to_lower()):
			continue
		if cat == -3 and not m.has("m"):
			continue
		if cat == -4 and not _is_food(m):
			continue
		var row: = item_list.create_item(root)
		row.set_text(0, "%s   (%d)" % [nm, id])
		row.set_icon(0, items_ui.icon_for(id, 1))
		row.set_icon_max_width(0, 36)
		row.set_metadata(0, id)
		var kind: = str(weapon_types.get(nm.to_lower(), ""))
		if kind != "":
			row.set_text(1, "(%s)" % kind)
			row.set_custom_color(1, Color(0.98, 0.82, 0.3))
		item_ids.append(id)
		shown += 1
		if shown >= 250:
			break
	status.text = "%d shown%s" % [shown, " (first 250, narrow the search)" if shown >= 250 else ""]


func _is_food(m: Dictionary) -> bool:
	for o in m.get("i", []):
		if o == "Eat" or o == "Drink":
			return true
	return false



func on_kinds(m: Dictionary) -> void :
	var labels: = {}
	for k in m.get("k", []):
		labels[str(k[0])] = str(k[1])
	weapon_types.clear()
	for a in m.get("a", []):
		if labels.has(str(a[2])):
			weapon_types[str(a[1]).to_lower()] = labels[str(a[2])]
	if item_list != null and item_list.get_root() != null:
		_refresh_items()


func _on_item_chosen(row: TreeItem) -> void :
	if row == null:
		return
	var id: int = int(row.get_metadata(0))
	var stackable: = int(items_ui.meta[id].get("s", 0)) == 1
	var n: = _qty()
	if not stackable and n > 28:
		n = 28
	_send("devgive %d %d" % [id, n], "Gave %d x %s" % [n, items_ui.item_name(id)])
	item_list.deselect_all()


func _give_kit(kit: String) -> void :
	for id in KITS[kit]:
		_send("devgive %d %d" % [id, STACKED.get(id, 1)])
	status.text = "Gave kit: " + kit




func _teleport_tab() -> Control:
	var v: = VBoxContainer.new()
	v.name = "Teleport"
	var top: = HBoxContainer.new()
	tp_search = LineEdit.new()
	tp_search.placeholder_text = "search every destination, method or code (ring of dueling, AIQ, varrock ...)"
	tp_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tp_search.clear_button_enabled = true
	tp_search.text_changed.connect( func(_t): _tp_fill())
	top.add_child(tp_search)
	for spec in [["x", 0, 12800, 3222], ["y", 0, 13000, 3218], ["lvl", 0, 3, 0]]:
		var l: = Label.new()
		l.text = " " + String(spec[0])
		top.add_child(l)
		var sb: = SpinBox.new()
		sb.min_value = spec[1]
		sb.max_value = spec[2]
		sb.value = spec[3]
		sb.custom_minimum_size = Vector2(86 if spec[0] != "lvl" else 60, 0)
		top.add_child(sb)
		match spec[0]:
			"x": x_box = sb
			"y": z_box = sb
			_: lvl_box = sb
	top.add_child(_button("Go", func(): _tp_go("Tile %d, %d" % [int(x_box.value), int(z_box.value)], int(x_box.value), int(z_box.value), int(lvl_box.value))))
	v.add_child(top)
	var split: = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(split)
	var left: = ScrollContainer.new()
	left.custom_minimum_size = Vector2(176, 0)
	left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tp_cats = VBoxContainer.new()
	tp_cats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(tp_cats)
	split.add_child(left)
	var right: = ScrollContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tp_body = VBoxContainer.new()
	tp_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(tp_body)
	split.add_child(right)
	_tp_load_recent()
	var group: = ButtonGroup.new()
	var entries: Array = [["Recent", -1], ["Everything", -2]]
	for gi in TELEPORTS.GROUPS.size():
		entries.append([str(TELEPORTS.GROUPS[gi]["name"]), gi])
	for e in entries:
		var b: = Button.new()
		var count: = 0
		if e[1] == -2 or e[1] >= 0:
			var gs: Array = TELEPORTS.GROUPS if e[1] == -2 else [TELEPORTS.GROUPS[e[1]]]
			for g in gs:
				for m in g["methods"]:
					count += (m["dests"] as Array).size()
		b.text = "%s%s" % [e[0], "  (%d)" % count if count > 0 else ""]
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.button_pressed = e[1] == tp_selected
		var sel: int = e[1]
		b.pressed.connect( func():
			tp_selected = sel
			tp_search.text = ""
			_tp_fill())
		tp_cats.add_child(b)
	_tp_fill()
	return v


func _tp_flow() -> HFlowContainer:
	var f: = HFlowContainer.new()
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return f


func _tp_button(label: String, x: int, y: int, level: int, hint: String) -> Button:
	var b: = Button.new()
	b.text = label
	b.clip_text = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(214, 28)
	b.tooltip_text = "%s\n(%d, %d%s)" % [hint, x, y, ", level %d" % level if level > 0 else ""]
	b.pressed.connect( func(): _tp_go(label, x, y, level))
	return b


func _tp_header(text: String, give: Array = []) -> Control:
	var row: = HBoxContainer.new()
	var l: = Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if not give.is_empty():
		row.add_child(_button("Give items", func(): _give_names(give)))
	return row


func _tp_fill() -> void :
	for c in tp_body.get_children():
		c.queue_free()
	var q: = tp_search.text.strip_edges().to_lower()
	if q != "":
		tp_body.add_child(_tp_header("Search: " + q))
		var flow: = _tp_flow()
		tp_body.add_child(flow)
		var found: = 0
		for g in TELEPORTS.GROUPS:
			for m in g["methods"]:
				for d in m["dests"]:
					if q in str(d[0]).to_lower() or q in str(m["name"]).to_lower() or q in str(g["name"]).to_lower():
						flow.add_child(_tp_button(str(d[0]), d[1], d[2], d[3] if d.size() > 3 else 0, str(m["name"])))
						found += 1
		if status != null:
			status.text = "%d destinations match" % found
		return
	if tp_selected == -1:
		tp_body.add_child(_tp_header("Recently used" if not tp_recent.is_empty() else "Nothing teleported to yet: pick a category"))
		var rf: = _tp_flow()
		tp_body.add_child(rf)
		for r in tp_recent:
			rf.add_child(_tp_button(str(r[0]), int(r[1]), int(r[2]), int(r[3]), "recent"))
		return
	var groups: Array = TELEPORTS.GROUPS if tp_selected == -2 else [TELEPORTS.GROUPS[tp_selected]]
	for g in groups:
		if tp_selected == -2:
			var gl: = Label.new()
			gl.text = str(g["name"]).to_upper()
			gl.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
			tp_body.add_child(gl)
		for m in g["methods"]:
			tp_body.add_child(_tp_header(str(m["name"]), m.get("give", [])))
			var flow: = _tp_flow()
			tp_body.add_child(flow)
			for d in m["dests"]:
				flow.add_child(_tp_button(str(d[0]), d[1], d[2], d[3] if d.size() > 3 else 0, str(m["name"])))
			var gap: = Control.new()
			gap.custom_minimum_size = Vector2(0, 8)
			tp_body.add_child(gap)
	if status != null:
		status.text = "Click a destination to teleport (coordinates are approximate; the server finds the nearest free tile)"


func _tp_go(label: String, x: int, y: int, level: int) -> void :
	_send("devtp %d %d %d" % [x, y, level], "Teleported to %s (%d, %d)" % [label, x, y])
	x_box.value = x
	z_box.value = y
	lvl_box.value = level
	for i in tp_recent.size():
		if tp_recent[i][1] == x and tp_recent[i][2] == y:
			tp_recent.remove_at(i)
			break
	tp_recent.push_front([label, x, y, level])
	if tp_recent.size() > 16:
		tp_recent.resize(16)
	var f: = FileAccess.open(RECENT_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(tp_recent))


func _tp_load_recent() -> void :
	var f: = FileAccess.open(RECENT_FILE, FileAccess.READ)
	if f == null:
		return
	var raw = JSON.parse_string(f.get_as_text())
	if typeof(raw) == TYPE_ARRAY:
		tp_recent = raw



func _item_id(prefix: String) -> int:
	var p: = prefix.to_lower()
	if _item_cache.has(p):
		return _item_cache[p]
	var best: = -1
	var best_charge: = -1
	if items_ui != null:
		for id in items_ui.meta:
			var nm: = str(items_ui.meta[id].get("n", "")).to_lower()
			if nm == "" or not nm.begins_with(p):
				continue
			var open: = nm.rfind("(")
			var charge: = int(nm.substr(open + 1)) if open >= 0 else -1
			if best < 0 or charge > best_charge or (charge == best_charge and int(id) < best):
				best = int(id)
				best_charge = charge
	_item_cache[p] = best
	return best


func _give_names(names: Array) -> void :
	var gave: Array = []
	for n in names:
		var id: = _item_id(str(n))
		if id < 0:
			continue
		var stack: = int(items_ui.meta[id].get("s", 0)) == 1
		_send("devgive %d %d" % [id, 1000 if stack else 1])
		gave.append(items_ui.item_name(id))
	if status != null:
		status.text = ("Gave: " + ", ".join(gave)) if not gave.is_empty() else "No matching items in the item list"




func _npc_tab() -> Control:
	var v: = VBoxContainer.new()
	v.name = "NPCs"
	npc_search = LineEdit.new()
	npc_search.placeholder_text = "search npc name (click to spawn next to you)"
	npc_search.text_changed.connect( func(_t): _refresh_npcs())
	v.add_child(npc_search)
	npc_list = ItemList.new()
	npc_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	npc_list.custom_minimum_size = Vector2(0, 120)
	npc_list.item_selected.connect( func(i):
		_send("devnpc %d" % npc_ids[i], "Spawned %s" % npc_names[npc_ids[i]])
		npc_list.deselect_all())
	v.add_child(npc_list)
	v.add_child(_button("Despawn the last one I spawned", func(): _send("devundo")))
	return v


func _refresh_npcs() -> void :
	npc_list.clear()
	npc_ids.clear()
	var q: = npc_search.text.strip_edges().to_lower()
	var ids: Array = npc_names.keys()
	ids.sort()
	var shown: = 0
	for id in ids:
		var nm: String = npc_names[id]
		if q != "" and not (q in nm.to_lower() or q == str(id)):
			continue
		npc_list.add_item("%s   (%d)" % [nm, id])
		npc_ids.append(id)
		shown += 1
		if shown >= 300:
			break
	status.text = "%d npcs shown" % shown



func toggle_fly() -> void :
	if fly_check != null:
		fly_check.button_pressed = not fly_check.button_pressed


func toggle() -> void :
	if window != null:
		window.toggle()



func on_shown() -> void :
	open_items()
	if npc_list.item_count == 0:
		_refresh_npcs()




func _spawner_tab() -> Control:
	var t = preload("res://spawner_tab.gd").new()
	t.crowd = crowd
	t.npc_names = npc_names
	t.send = Callable(self, "_send")
	return t





func _camera_tab() -> Control:
	var d: = director
	var scroll: = ScrollContainer.new()
	scroll.name = "Camera"
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var hint: = Label.new()
	hint.text = "F2 mode  " + ("%s hide UI  " % preload("res://binds.gd").key_name("hide_ui") if preload("res://binds.gd").code("hide_ui") != 0 else "") + "F4 add path key (Shift clears)  F5 free fly / path / game camera  F6 letterbox  F7 slow motion  F8 9:16 guide  F9 depth of field"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)

	var top: = HBoxContainer.new()
	var mode_opt: = OptionButton.new()
	for n in d.MODE_NAMES:
		mode_opt.add_item(n)
	mode_opt.item_selected.connect( func(i): d.set_mode(i))
	top.add_child(mode_opt)
	var lb: = OptionButton.new()
	for n in d.LETTERBOX_NAMES:
		lb.add_item(n)
	lb.item_selected.connect( func(i): d.set_letterbox(i))
	top.add_child(lb)
	var ts: = OptionButton.new()
	for t in d.TIME_SCALES:
		ts.add_item("Time x%s" % str(t))
	ts.item_selected.connect( func(i): d.set_time_index(i))
	top.add_child(ts)
	v.add_child(top)

	var checks: = HBoxContainer.new()
	var ui: = CheckButton.new()
	ui.text = "Hide UI"
	ui.toggled.connect( func(on):
		if on != d.ui_hidden:
			d.set_ui_hidden(on))
	checks.add_child(ui)
	var sg: = CheckButton.new()
	sg.text = "9:16 guide"
	sg.toggled.connect( func(on): d.shorts_guide = on)
	checks.add_child(sg)
	var dof: = CheckButton.new()
	dof.text = "Depth of field"
	dof.toggled.connect( func(on):
		if on != d.dof_on:
			d.set_dof(on))
	checks.add_child(dof)
	v.add_child(checks)


	var path_head: = Label.new()
	path_head.text = "Path"
	v.add_child(path_head)
	var path_row: = HBoxContainer.new()
	var key_label: = Label.new()
	path_row.add_child(key_label)
	path_row.add_child(_button("Add key here", func(): d.add_key()))
	path_row.add_child(_button("Remove last", func(): d.remove_key()))
	path_row.add_child(_button("Clear", func(): d.clear_keys()))
	path_row.add_child(_button("Play / stop", func(): d.toggle_path()))
	v.add_child(path_row)
	var save_row: = HBoxContainer.new()
	var name_edit: = LineEdit.new()
	name_edit.placeholder_text = "path name"
	name_edit.custom_minimum_size = Vector2(160, 0)
	save_row.add_child(name_edit)
	var saved: = OptionButton.new()
	save_row.add_child(_button("Save", func(): d.save_path(name_edit.text.strip_edges())))
	save_row.add_child(saved)
	save_row.add_child(_button("Load", func():
		if saved.selected >= 0:
			d.load_path(saved.get_item_text(saved.selected))))
	v.add_child(save_row)


	var shown: = {}
	var value_labels: = {}
	var sliders: = {}
	for key in d.PARAMS:
		var group: String = key.get_slice("_", 0)
		if not shown.has(group):
			shown[group] = true
			var h: = Label.new()
			h.text = "\n" + String(d.GROUP_TITLES.get(group, group))
			v.add_child(h)
		var spec: Array = d.PARAMS[key]
		var row: = HBoxContainer.new()
		var l: = Label.new()
		l.text = String(spec[0])
		l.custom_minimum_size = Vector2(330, 0)
		row.add_child(l)
		var s: = HSlider.new()
		s.min_value = spec[1]
		s.max_value = spec[2]
		s.step = spec[3]
		s.value = d.p[key]
		s.custom_minimum_size = Vector2(240, 0)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vl: = Label.new()
		vl.text = "%.2f" % float(d.p[key])
		vl.custom_minimum_size = Vector2(60, 0)
		s.value_changed.connect( func(val):
			d.set_param(key, val)
			vl.text = "%.2f" % val)
		row.add_child(s)
		row.add_child(vl)
		v.add_child(row)
		sliders[key] = s
		value_labels[key] = vl

	var refresh: = func():
		mode_opt.selected = int(d.mode)
		lb.selected = d.letterbox
		ts.selected = d.time_index
		ui.set_pressed_no_signal(d.ui_hidden)
		sg.set_pressed_no_signal(d.shorts_guide)
		dof.set_pressed_no_signal(d.dof_on)
		key_label.text = "%d keys   " % d.keys.size()
		var cur: = saved.get_item_text(saved.selected) if saved.selected >= 0 else ""
		saved.clear()
		for n in d.path_names():
			saved.add_item(n)
		for i in saved.item_count:
			if saved.get_item_text(i) == cur:
				saved.selected = i
		for key in sliders:
			(sliders[key] as HSlider).set_value_no_signal(d.p[key])
			(value_labels[key] as Label).text = "%.2f" % float(d.p[key])
	d.changed.connect(refresh)
	refresh.call()
	return scroll





func _graphics_tab() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.name = "Graphics"
	var v: = VBoxContainer.new()
	scroll.add_child(v)
	var sliders: = {}
	var qrow: = HBoxContainer.new()
	var ql: = Label.new()
	ql.text = "Quality"
	qrow.add_child(ql)
	var quality: = OptionButton.new()
	for n in gfx.QUALITY_NAMES:
		quality.add_item(n)
	quality.selected = gfx.quality
	qrow.add_child(quality)
	var atl: = Label.new()
	atl.text = "   Atmosphere"
	qrow.add_child(atl)
	var atmos: = OptionButton.new()
	for n in gfx.ATMOSPHERE_NAMES:
		atmos.add_item(n)
	atmos.selected = gfx.atmosphere
	qrow.add_child(atmos)
	v.add_child(qrow)

	var aa: = HBoxContainer.new()
	var al: = Label.new()
	al.text = "MSAA"
	aa.add_child(al)
	var msaa: = OptionButton.new()
	for n in (["Off", "2x"] if OS.has_feature("web") else ["Off", "2x", "4x", "8x"]):
		msaa.add_item(n)
	msaa.selected = int(gfx.p["msaa"])
	msaa.item_selected.connect( func(i): gfx.set_param("msaa", i))
	aa.add_child(msaa)
	var toggles: = {}
	for t in [["smaa", "SMAA"], ["fxaa", "FXAA"], ["taa", "TAA"], ["pcss", "Soft sun"], ["clouds", "Clouds"], ["ssil", "Bounce light"], ["shadows", "Shadows"], ["ssao", "AO"], ["glow", "Bloom"]]:
		var key: String = t[0]
		var cb: = CheckBox.new()
		cb.text = t[1]
		cb.button_pressed = bool(gfx.p[key])
		cb.toggled.connect( func(on): gfx.set_param(key, on))
		toggles[key] = cb
		aa.add_child(cb)
	v.add_child(aa)

	for key in gfx.PARAM_INFO:
		var info: Array = gfx.PARAM_INFO[key]
		var row: = HBoxContainer.new()
		var lab: = Label.new()
		lab.text = info[0]
		lab.custom_minimum_size = Vector2(210, 0)
		row.add_child(lab)
		var sl: = HSlider.new()
		sl.min_value = info[1]
		sl.max_value = info[2]
		sl.step = info[3]
		sl.value = float(gfx.p[key])
		sl.custom_minimum_size = Vector2(170, 20)
		var val: = Label.new()
		val.text = "%.2f" % sl.value
		var k: String = key
		sl.value_changed.connect( func(x):
			val.text = "%.2f" % x
			gfx.set_param(k, x))
		sliders[key] = sl
		row.add_child(sl)
		row.add_child(val)
		v.add_child(row)

	quality.item_selected.connect( func(i):
		gfx.apply_preset(i)
		msaa.selected = int(gfx.p["msaa"])
		for key in toggles:
			(toggles[key] as CheckBox).set_pressed_no_signal(bool(gfx.p[key]))
		(sliders["shadow_distance"] as HSlider).set_value_no_signal(float(gfx.p["shadow_distance"])))
	atmos.item_selected.connect( func(i):
		gfx.set_atmosphere(i)
		for key in sliders:
			(sliders[key] as HSlider).set_value_no_signal(float(gfx.p[key])))
	v.add_child(_button("Save these settings", func():
		gfx.save()
		status.text = "Graphics saved to user://graphics.cfg"))
	return scroll

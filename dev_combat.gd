extends VBoxContainer













signal command(line: String)
signal note(text: String)

const Menu: = preload("res://dev_menu.gd")
const TUNE_PATH: = "user://combat_tuning.json"
const SWAP_PATH: = "user://anim_swaps.json"
const PRESET_DIR: = "user://presets"


const BUILTIN_DIR: = "res://presets"
const BUILTIN_FILES: = ["original.json", "heavy_punishing.json"]
const AB: = ["Original", "Heavy & Punishing"]
const GOLD: = Color(0.86, 0.72, 0.44)
const DIM: = Color(0.62, 0.66, 0.74)


const WEAPONS: = [
	["unarmed", "Unarmed", "Melee", "Fists and kicks. No reach, no weight.", 4], 
	["dagger", "Dagger", "Melee", "Light and fast. Cheap to swing, the dragon dagger's double special.", 4], 
	["sword", "1h sword / scimitar", "Melee", "The baseline: every other class is measured against it.", 4], 
	["axe", "Axe", "Melee", "A little slower and heavier than a sword.", 5], 
	["blunt", "Mace / hammer", "Melee", "Crush weapons. A little slower and heavier than a sword.", 5], 
	["whip", "Whip", "Melee", "Fast, long, one handed.", 4], 
	["spear", "Spear / halberd", "Melee", "Long reach, narrow arc.", 5], 
	["twohand", "2h sword / godsword", "Melee", "Heavy and punchy: slow wind up, big blows, the roll and the charged power attack.", 7], 
	["maul", "Maul", "Melee", "Heavy crush. The granite maul's special lands without a swing.", 7], 
	["bow", "Bow / crossbow", "Ranged", "Arrows, bolts and thrown weapons.", 4], 
	["staff", "Staff / wand", "Magic", "Spell casts (the staff's own melee swing too).", 5]]


const CLASS_CARDS: = [
	["Pace", "How long a swing takes. A swing is the weapon's ticks x 0.15 s, times these.", [
		["speed", "Swing time (x)", 0.3, 2.5, 0.05, "Times the weapon's own swing time. Lower is faster."], 
		["heavyspeed", "Heavy time (x)", 0.1, 3.0, 0.05, "Hold-left-click heavy duration, on top of Swing time. Applies to built-in chains, packs and legacy charged attacks."], 
		["t0", "Opener: time (x)", 0.4, 2.0, 0.05, "The first swing of a chain."], 
		["t1", "Middle hits: time (x)", 0.4, 2.0, 0.05, "The swings between the opener and the finisher."], 
		["t2", "Finisher: time (x)", 0.4, 2.5, 0.05, "The last swing of the chain."], 
		["hit", "Hit lands at (share of the swing)", 0.05, 0.6, 0.01, "The wind up. 0.20 = the hit lands a fifth of the way in; a heavy weapon's 0.34 can be read and dodged."], 
		["window", "Combo window (s)", 0.1, 2.0, 0.05, "Seconds after a swing in which the next click continues the chain."], 
		["spec", "Special attack speed (x)", 0.3, 3.0, 0.05, "Plays the special's animation this much faster (1 = as in the cache)."]]], 
	["Damage", "Live multipliers for this type or single weapon, in PvE and PvP. All damage multiplies the matching normal, heavy or special value. Chain attack damage is additional in PvE. Changes apply to the next attack.", [
		["damage", "All damage (x)", 0.01, 10.0, 0.05, "Melee, arrows and spells, including specials."], 
		["lightdamage", "Normal damage (x)", 0.01, 10.0, 0.05, "Ordinary swings, light chains, finishers, arrows and spells."], 
		["heavydamage", "Heavy damage (x)", 0.01, 10.0, 0.05, "Hold left mouse: every heavy, charged heavy and jumping attack."], 
		["specdamage", "Special damage (x)", 0.01, 10.0, 0.05, "On top of the special attack's own damage rules."], 
		["pd0", "Opener (x)", 0.01, 10.0, 0.05, "The first hit of the chain or combo, on top of Normal damage."], 
		["pd1", "Middle hits (x)", 0.01, 10.0, 0.05, "Every hit between the opener and the finisher, on top of Normal damage."], 
		["pd2", "Finisher (x)", 0.01, 10.0, 0.05, "The last hit of the chain or combo, on top of Normal damage."], 
		["pdx", "Roll / run attacks (x)", 0.01, 10.0, 0.05, "The attacks out of a dodge, a backstep or a run, light and heavy, on top of Normal or Heavy damage. Only a weapon that swings a chain has them."]]], 
	["Hitbox: reach and arc", "Times the weapon's own reach and swing arc: lower the arc for a narrow hit (a spear), raise it for a wide sweep. It scales every attack, a pack's and a moveset's too.", [
		["reach", "Reach (x)", 0.5, 2.5, 0.05, ""], 
		["arc", "Arc (x)", 0.3, 2.5, 0.05, ""], 
		["fr", "Finisher: reach (x)", 1.0, 2.5, 0.05, "The finisher reaches this much further."], 
		["ma", "Middle hits: arc (x)", 1.0, 2.5, 0.05, "The middle hits sweep this much wider."], 
		["fa", "Finisher: arc (x)", 1.0, 3.0, 0.05, "The finisher sweeps this much wider."]]], 
	["Weight", "What carrying and swinging it costs. The buttons set a whole profile at once.", [
		["cost", "Stamina: swings (x)", 0.2, 4.0, 0.05, "Times the stamina cost of a swing, a finisher and a power attack."], 
		["dodgecost", "Stamina: dodge (x)", 0.2, 4.0, 0.05, "Times the stamina cost of a dash or roll with this in hand."], 
		["blockcost", "Stamina: blocked hit (x)", 0.2, 4.0, 0.05, "Times the stamina a blocked hit costs with this in hand."], 
		["move", "Movement speed (x)", 0.5, 1.5, 0.01, "How fast you walk and run with this in hand. The server allows the same."], 
		["swingmove", "... while swinging (x)", 0.0, 1.2, 0.05, "Movement speed during a swing: 0 roots you, 1 lets you run through it."], 
		["blockmove", "... behind the guard (x)", 0.0, 1.2, 0.05, "Movement speed while blocking."]]], 
	["Lunge", "Tiles the fighter steps forward with each swing. For a chain (a pack or a moveset) only the first row counts; the global step is on the Chain rules card.", [
		["lungex", "Chain attacks: step (x)", 0.0, 3.0, 0.05, "Times the step forward of every chain attack of this type (each attack's own step is in the Animation pack card). 0 = no step."], 
		["l0", "Opener (tiles)", 0.0, 3.0, 0.05, ""], 
		["l1", "Middle hits (tiles)", 0.0, 3.0, 0.05, ""], 
		["l2", "Finisher (tiles)", 0.0, 4.0, 0.05, ""]]], 
	["Shots", "Ranged only: the attack styles and the arrow.", [
		["rapid", "Rapid takes off (ticks)", 0.01, 3.0, 0.05, "Game ticks the Rapid style takes off a shot (OSRS: 1). A tick is 0.15 s before the shot time above."], 
		["lrange", "Longrange adds (tiles)", 0.01, 6.0, 0.25, "Tiles the Longrange style adds to the range (OSRS: 2)."], 
		["range", "Range (x)", 0.3, 2.5, 0.05, "Times the weapon's own range (a shortbow 7 tiles, a longbow 9, darts 3.5 ...)."], 
		["flight", "Arrow speed (tiles a second)", 4.0, 40.0, 0.5, "How fast an arrow, bolt or thrown weapon flies: a slower one is easier to dodge."]]]]




const UNUSED: = {
	"ranged": ["t1", "t2", "window", "pd0", "pd1", "pd2", "pdx", "reach", "arc", "fr", "ma", "fa", "l1", "l2"], 
	"moveset": ["t0", "t1", "t2", "hit", "window", "fr", "ma", "fa", "l0", "l1", "l2", "swingmove", "rapid", "lrange", "range", "flight"], 
	"": ["rapid", "lrange", "range", "flight"], 
	"both": ["rapid", "lrange", "range", "flight"]}
const UNUSED_NOTE: = {
	"ranged": "Not shown for ranged types, because a shot ignores them: damage steps, reach and arc, the chain (middle and finisher times, combo window, finisher reach and arc, later steps forward) and the Attack and Strength requirements.", 
	"moveset": "Not shown while this type swings a chain (its pack, or our own chain of its class), because each attack sets its own: opener, middle and finisher times, hit point, combo window, finisher reach and arc, steps forward and movement while swinging."}


const PROFILES: = [
	["Light", {"speed": 0.85, "hit": 0.16, "cost": 0.6, "dodgecost": 0.85, "blockcost": 1.2, "move": 1.04, "swingmove": 0.6}], 
	["Medium", {"speed": 1.0, "hit": 0.2, "cost": 1.0, "dodgecost": 1.0, "blockcost": 1.0, "move": 1.0, "swingmove": 0.45}], 
	["Heavy", {"speed": 1.2, "hit": 0.34, "cost": 2.0, "dodgecost": 1.2, "blockcost": 0.8, "move": 0.94, "swingmove": 0.3}]]

const SOUND_SLOTS: = [["snd0", "Swing"], ["snd2", "Finisher"], ["sndspec", "Special"]]
const Preview: = preload("res://dev_preview.gd")
const PackCard: = preload("res://dev_packs.gd")

const ANIM_SLOTS: = [["attack", "Default attack"], ["alt", "Alternate attack"], ["stand", "Idle"], ["walk", "Walk"], ["run", "Run"], ["spec", "Special"], ["block", "Block / hit"]]

const TUNE_POISE: = [
	["unarmed", "Unarmed", 0.0, 100.0, 1.0], ["dagger", "Dagger", 0.0, 100.0, 1.0], ["sword", "One-handed sword", 0.0, 100.0, 1.0], 
	["whip", "Whip", 0.0, 100.0, 1.0], ["axe", "Axe", 0.0, 100.0, 1.0], ["blunt", "Mace / blunt", 0.0, 100.0, 1.0], 
	["spear", "Spear / halberd", 0.0, 100.0, 1.0], ["staff", "Staff (melee)", 0.0, 100.0, 1.0], ["twohand", "Two-handed / godsword", 0.0, 100.0, 1.0], 
	["maul", "Maul", 0.0, 100.0, 1.0], ["heavy", "A heavy attack (at least)", 0.0, 100.0, 1.0], ["ranged", "Arrow / bolt / thrown", 0.0, 100.0, 1.0], 
	["magic", "Spell", 0.0, 100.0, 1.0], ["npc", "Monster", 0.0, 100.0, 1.0], ["specx", "A special attack (x)", 0.5, 4.0, 0.1]]
const TUNE_RANGED: = [
	["homing", "Turn rate (degrees/s; 0 = straight)", 0.0, 200.0, 5.0], 
	["homet", "Homing duration (s)", 0.0, 2.0, 0.05], 
	["homecone", "Target cone (degrees either side)", 0.0, 90.0, 1.0]]
const TUNE_MAGIC: = [
	["windup", "Cast time (s): the wind-up before the spell leaves (the hands come up, a charge glows)", 0.05, 1.5, 0.05], 
	["cooldown", "Cooldown (s): from one cast to the next (below 0.3 = the staff's own: 0.75 s, the trident 0.6 s)", 0.0, 3.0, 0.05], 
	["flight", "Spell speed (tiles a second)", 3.0, 30.0, 0.5], 
	["range", "Spell range (tiles)", 2.0, 16.0, 0.5], 
	["homing", "Homing: how fast a spell curves toward its target (degrees a second, 0 = flies straight)", 0.0, 200.0, 5.0], 
	["homet", "Homing lasts this long after the spell leaves (s)", 0.0, 2.0, 0.05], 
	["homecone", "Homing picks the enemy nearest your aim within this many degrees either side", 0.0, 90.0, 1.0], 
	["exp", "Magic rules: 0 Original, 1 Experimental (cast poise, interruption, the barrage preset)", 0.0, 1.0, 1.0], 
	["expwindup", "Experimental: freezing spell wind-up, the spell leaves as it ends (s)", 0.1, 2.0, 0.05], 
	["exprecover", "Experimental: recovery after the release (s)", 0.0, 1.0, 0.05], 
	["recast", "Experimental: at most one freezing cast every (s, from its start)", 0.5, 5.0, 0.1], 
	["expstam", "Experimental: stamina a freezing cast costs", 0.0, 60.0, 1.0], 
	["expmove", "Experimental: movement while it winds up (x)", 0.0, 1.0, 0.05], 
	["poise", "Experimental: cast poise (what the hits below take off)", 1.0, 200.0, 1.0], 
	["interrupt", "Experimental: hits can interrupt a cast (1 on, 0 off)", 0.0, 1.0, 1.0], 
	["intrecover", "Experimental: an interrupted cast's recovery (s)", 0.0, 1.0, 0.05], 
	["intcd", "Experimental: no cast for this long after an interruption (s)", 0.0, 3.0, 0.05], 
	["freeze", "A freeze lasts this share of the real time (barrage 19.2 s)", 0.05, 1.0, 0.05], 
	["immune", "Seconds before the target can be frozen again", 0.0, 10.0, 0.5], 
	["lead", "Bots and monsters aim this far ahead of a moving player (0 = where you are)", 0.0, 1.5, 0.05], 
	["move", "Movement while casting, until the spell has left (x)", 0.0, 1.0, 0.05], 
	["lock", "Frozen fighters can not attack until the freeze ends (1 on, 0 off = as in OSRS: frozen fighters can still attack)", 0.0, 1.0, 0.0], 
	["frozenturn", "Frozen: how far a swing can turn toward your aim, and how fast the guard turns (x of normal; 1 = no slowdown)", 0.05, 1.0, 0.5], 
	["freezewindup", "A freezing spell winds up this much longer (x)", 1.0, 3.0, 0.05], 
	["castdmg", "A hit during a freezing spell's wind-up deals (x); no dodging out of it", 1.0, 2.0, 0.05]]

var table: = {}
var defaults: = {}
var saved: = {}
var swaps: = {}
var my_swaps: = {}
var cls: = "unarmed"
var info_cb: Callable

var _rows: = {}
var _stack: Control
var _tab_buttons: Array = []
var _class_buttons: = {}
var _class_search: LineEdit
var wtable: = {}
var _kinds: = {}
var _others: = {}
var _singles: = {}
var _single_box: VBoxContainer
var _kind_box: VBoxContainer
var _other_pick: OptionButton
var _head_title: Label
var _head_note: Label
var _unused_note: Label
var _class_rows: Array = []
var _chain_box: Control
var _cards_box: GridContainer
var _cards_scroll: ScrollContainer
var _stats: VBoxContainer
var _copy_from: OptionButton
var _preset_pick: OptionButton
var _preset_name: LineEdit
var _preset_state: Label
var _builtin: = {}
var _live: = ""
var _ab: Button
var _anim_picks: = {}
var _sound_picks: = {}
var _sound_filter: LineEdit
var preview: Control
var _packs
var _anim_filter: LineEdit
var _anim_pack: OptionButton
var _base_ticks: SpinBox
var _stat_timer: = 0.0
var _shown_worn: Array = []
var admin: = true
var _admin_only: Array = []



var defer_controls: = false
var _pending_kinds: = {}
var _pending_packs: = {}


func _ready() -> void :
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_load_files()
	_load_builtin()
	if defer_controls:
		visibility_changed.connect(_ensure_controls)
	_ensure_controls()


func _ensure_controls() -> void :
	if defer_controls and not is_visible_in_tree():
		return
	if defer_controls:
		visibility_changed.disconnect(_ensure_controls)
		defer_controls = false
	add_child(_preset_bar())
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	add_child(tabs)
	_stack = MarginContainer.new()
	_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_stack)
	var pages: Array = [
		["Weapons", _weapons_page()], 
		["Movement and stamina", group_panel([["sprint", "Sprint (hold Shift)", Menu.TUNE_SPRINT], ["dash", "Dodge: dash", Menu.TUNE_DASH], ["roll", "Dodge: two handed roll", Menu.TUNE_DASH], ["power", "Power attack (the 2h charge)", Menu.TUNE_POWER], ["stam", "Stamina (0 - 100)", Menu.TUNE_STAM], ["sailing", "Sailing: boats", Menu.TUNE_SAILING]])], 
		["Projectiles", group_panel([["ranged", "Ranged homing: arrows, bolts and thrown weapons", TUNE_RANGED], ["magic", "Spells and freezes", TUNE_MAGIC], ["poise", "Cast poise: what a landed hit takes off (Experimental magic)", TUNE_POISE]])], 
		["Duels and stacking", group_panel([["duel", "Risk: the eat lock and the special attack bar", Menu.TUNE_DUEL], ["stack", "Stacking, the switch rules and special attacks", Menu.TUNE_STACK]])], 
		["Free for all", group_panel([["ffapick", "Free for all pickups and the Unstuck button", Menu.TUNE_FFAPICK]])], 
		["Knockback", group_panel([["impact", "A finisher or heavy counts one weight up. The look of it: Settings > Impact", Menu.TUNE_IMPACT]])], 
		["Deadlier npcs", group_panel([["deadly", "Ordinary world npcs from a combat level up", Menu.TUNE_DEADLY]])]]
	var group: = ButtonGroup.new()
	for i in pages.size():
		var b: = Button.new()
		b.text = str(pages[i][0])
		b.toggle_mode = true
		b.button_group = group
		b.theme_type_variation = "SubTab"
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect( func(): _select(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
		_stack.add_child(pages[i][1])
	_select(0)
	_show_class(cls)
	if not _pending_kinds.is_empty():
		on_kinds(_pending_kinds)
		_pending_kinds = {}
	if not _pending_packs.is_empty():
		on_animpacks(_pending_packs)
		_pending_packs = {}


func _select(i: int) -> void :
	for k in _stack.get_child_count():
		(_stack.get_child(k) as Control).visible = k == i
	for k in _tab_buttons.size():
		(_tab_buttons[k] as Button).set_pressed_no_signal(k == i)


func _process(delta: float) -> void :
	if not is_visible_in_tree():
		return
	_stat_timer -= delta
	if _stat_timer <= 0.0:
		_stat_timer = 0.5
		_refresh_stats()
		var worn: Array = _info().get("worn", [])
		if worn != _shown_worn:
			_shown_worn = worn.duplicate()
			_preview_idle()



func test(arg: String) -> void :
	if arg.begins_with("class="):
		_select(0)
		_show_class(arg.get_slice("=", 1))
	elif arg.begins_with("tab="):
		_select(int(arg.get_slice("=", 1)))
	elif arg == "bottom" and _cards_scroll != null:
		_cards_scroll.scroll_vertical = 100000
	elif arg.begins_with("set="):
		var p: = arg.get_slice("=", 1).split("/")
		_put(p[0], p[1], float(p[2]))
	elif arg.begins_with("swap="):
		var p: = arg.get_slice("=", 1).split("/")
		_pick_anim(p[0], p[1])
	elif arg.begins_with("save="):
		_save_preset(arg.get_slice("=", 1))
	elif arg.begins_with("load="):
		_refresh_presets(arg.get_slice("=", 1))
		_load_selected()
	elif arg.begins_with("delete="):
		_refresh_presets(arg.get_slice("=", 1))
		_delete_selected()
	elif arg == "resetall":
		_reset_everything()
	elif arg.begins_with("print="):
		var p: = arg.get_slice("=", 1).split("/")
		print("DEVVALUE %s/%s = %s  saved %d  swaps %s" % [p[0], p[1], _num(_value(p[0], p[1])), _count(saved), JSON.stringify(swaps)])




func _card(parent: Control, title_text: String, sub: = "") -> VBoxContainer:
	var card: = PanelContainer.new()
	card.theme_type_variation = "Card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m: = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	var body: = VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	var h: = Label.new()
	h.text = title_text
	h.add_theme_font_size_override("font_size", 16)
	h.add_theme_color_override("font_color", GOLD)
	body.add_child(h)
	if sub != "":
		var s: = Label.new()
		s.text = sub
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.add_theme_font_size_override("font_size", 12)
		s.add_theme_color_override("font_color", DIM)
		body.add_child(s)
	m.add_child(body)
	card.add_child(m)
	parent.add_child(card)
	return body


func _button(text: String, cb: Callable) -> Button:
	var b: = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _value(group: String, key: String, fallback: = 1.0) -> float:
	if _is_weapon_group(group):
		var w: Dictionary = wtable.get(group, {})
		return float(w[key]) if w.has(key) else _value(_base_class(group), key, fallback)
	var g: Dictionary = table.get(group, {})
	if g.has(key):
		return float(g[key])
	var d: Dictionary = defaults.get(group, {})
	return float(d.get(key, fallback))


func _default(group: String, key: String) -> float:
	if _is_weapon_group(group):
		return _value(_base_class(group), key, NAN)
	var d: Dictionary = defaults.get(group, {})
	return float(d.get(key, NAN))



func _row(parent: Control, group_cb: Callable, key: String, label: String, mn: float, mx: float, step: float, tip: = "", label_share: = 1.15) -> void :
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var lab: = Label.new()
	lab.text = label
	lab.custom_minimum_size = Vector2(150, 0)
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.size_flags_stretch_ratio = label_share
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.mouse_filter = Control.MOUSE_FILTER_STOP
	lab.tooltip_text = (label + "\n" + tip if tip != "" else label) + "\n(" + key + ")"
	row.add_child(lab)
	var sl: = HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step
	sl.custom_minimum_size = Vector2(90, 18)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.focus_mode = Control.FOCUS_NONE
	sl.scrollable = false
	row.add_child(sl)
	var sp: = SpinBox.new()
	sp.min_value = 0.0
	sp.max_value = maxf(200.0, mx)
	sp.step = 0.001 if step < 0.05 else 0.01
	sp.allow_greater = false
	sp.custom_minimum_size = Vector2(88, 0)
	sp.select_all_on_focus = true
	row.add_child(sp)
	var chip: = Label.new()
	chip.custom_minimum_size = Vector2(46, 0)
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_theme_font_size_override("font_size", 10)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(chip)
	var rs: = Button.new()
	rs.text = "x"
	rs.flat = true
	rs.focus_mode = Control.FOCUS_NONE
	rs.custom_minimum_size = Vector2(22, 0)
	row.add_child(rs)
	parent.add_child(row)
	var id: = "%s/%s" % [str(group_cb.call()), key] if not group_cb.is_null() else key
	var entry: = {"slider": sl, "spin": sp, "reset": rs, "label": lab, "group": group_cb, "key": key, "chip": chip}
	_rows[id] = entry
	sl.value_changed.connect( func(x: float):
		sp.set_value_no_signal(x)
		_put(str(group_cb.call()), key, x))
	sp.value_changed.connect( func(x: float):
		sl.set_value_no_signal(x)
		_put(str(group_cb.call()), key, x))
	rs.pressed.connect( func():
		var g: = str(group_cb.call())
		if _is_weapon_group(g):
			_unset(g, key)
			return
		var d: = _default(g, key)
		if not is_nan(d):
			sl.set_value_no_signal(d)
			sp.set_value_no_signal(d)
			_put(g, key, d))
	_refresh_row(entry)


func _refresh_row(entry: Dictionary) -> void :
	var g: = str((entry["group"] as Callable).call())
	var key: String = entry["key"]
	var v: = _value(g, key)
	(entry["slider"] as HSlider).set_value_no_signal(v)
	(entry["spin"] as SpinBox).set_value_no_signal(v)
	var d: = _default(g, key)
	var changed: = not is_nan(d) and absf(v - d) > 0.0005
	(entry["reset"] as Button).modulate.a = 1.0 if changed else 0.0
	(entry["reset"] as Button).disabled = not changed
	(entry["reset"] as Button).tooltip_text = ("Back to the default (%s)" % _num(d)) if changed else ""
	(entry["label"] as Label).add_theme_color_override("font_color", GOLD if changed else Color(0.88, 0.9, 0.95))
	var chip: Label = entry["chip"]
	var from: = _source(g, key)
	chip.visible = from != ""
	chip.text = from.to_upper()
	chip.add_theme_color_override("font_color", GOLD if from == "weapon" else (Color(0.95, 0.8, 0.42) if from == "type" else DIM))
	chip.tooltip_text = {"weapon": "Set on this weapon alone", "type": "Set on the weapon type", "class": "Not set on the type: the old class number shows through"}.get(from, "")




func _source(g: String, key: String) -> String:
	if not _is_weapon_group(g):
		return ""
	if (wtable.get(g, {}) as Dictionary).has(key):
		return "weapon" if g.begins_with("item_") else "type"
	if g.begins_with("item_") and _singles.has(g):
		var t: = str((_singles[g] as Array)[1])
		if (wtable.get(t, {}) as Dictionary).has(key):
			return "type"
	return "class"


func _refresh_rows() -> void :
	for id in _rows:
		_refresh_row(_rows[id])
	_show_unused()
	_show_boss_note()
	_refresh_stats()
	_refresh_preset_state()


func _num(v: float) -> String:
	if is_nan(v):
		return "-"
	var s: = "%.3f" % v
	while s.ends_with("0") and not s.ends_with(".0"):
		s = s.substr(0, s.length() - 1)
	return s



func _put(group: String, key: String, v: float) -> void :
	if _is_weapon_group(group):
		if not wtable.has(group):
			wtable[group] = {}
		wtable[group][key] = v
		command.emit("tune %s %s %.3f" % [group, key, v])
		_refresh_rows()
		return
	if not table.has(group):
		table[group] = {}
	table[group][key] = v
	_remember(group, key, v)
	_save_files()
	command.emit("tune %s %s %.3f" % [group, key, v])
	for id in _rows:
		var e: Dictionary = _rows[id]
		if e["key"] == key and str((e["group"] as Callable).call()) == group:
			_refresh_row(e)
	_refresh_stats()
	_refresh_preset_state()

	if group == "profiles" and key == "on" and _packs != null:
		_packs.refresh()
		_refresh_anims()


func _remember(group: String, key: String, v: float) -> void :
	var d: = _default(group, key)
	if not is_nan(d) and absf(v - d) <= 0.0005:
		if saved.has(group):
			(saved[group] as Dictionary).erase(key)
			if (saved[group] as Dictionary).is_empty():
				saved.erase(group)
		return
	if not saved.has(group):
		saved[group] = {}
	saved[group][key] = v



func _set_many(group: String, values: Dictionary) -> void :
	if values.is_empty():
		return
	var parts: Array = []
	if _is_weapon_group(group):
		if not wtable.has(group):
			wtable[group] = {}
		for k in values:
			wtable[group][k] = float(values[k])
			parts.append("%s=%.3f" % [str(k), float(values[k])])
		command.emit("tunebulk %s %s" % [group, ",".join(parts)])
		_refresh_rows()
		return
	for k in values:
		if not table.has(group):
			table[group] = {}
		table[group][k] = float(values[k])
		_remember(group, str(k), float(values[k]))
		parts.append("%s=%.3f" % [str(k), float(values[k])])
	_save_files()
	command.emit("tunebulk %s %s" % [group, ",".join(parts)])
	_refresh_rows()





func group_panel(groups: Array) -> Control:
	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	for g in groups:
		var group: = str(g[0])
		var body: = _card(v, str(g[1]), str(g[3]) if g.size() > 3 else "")
		for prm in g[2]:
			_row(body, func(): return group, str(prm[0]), str(prm[1]), float(prm[2]), float(prm[3]), float(prm[4]), "", 1.7)
		var foot: = HBoxContainer.new()
		foot.alignment = BoxContainer.ALIGNMENT_END
		foot.add_child(_button("Reset this group", func(): _reset_group(group)))
		body.add_child(foot)
	return scroll




const PROFILE_TOGGLES: = [
	["on", "Experimental weapon profiles (1 = on)", 0.0, 1.0, 1.0, "For types with no pack: on, they swing our own chain of their class (1h and 2h swords, godswords); off, the OSRS swing. A picked pack plays either way."], 
	["chain", "Combo branching (1 = on)", 0.0, 1.0, 1.0, "Off: every click is the opener."], 
	["heavy", "Heavy branching (1 = on)", 0.0, 1.0, 1.0, "Off: a heavy only from idle, not inside a chain."], 
	["hold", "Heavy: hold the click this long (s)", 0.05, 0.6, 0.01, "A click released sooner is a light. The light starts at once either way."], 
	["roll", "Attack out of a dodge: within (s)", 0.0, 1.5, 0.05, "A pack with a roll attack: a click this soon after a dodge ends is its roll attack, and the chain goes on from light 2. 0 = never."], 
	["run", "Running attack: after sprinting for (s)", 0.0, 3.0, 0.1, "A pack with a running attack: after sprinting this long, a click is its running attack and a hold its running heavy. 0 = never."], 
	["lunge", "Step forward on every chain attack (x)", 0.0, 2.0, 0.05, "Times how far every chain attack (and a charged heavy) steps forward, for every type. 0 = no step, 1 = the packs' own steps."]]

var hitbox_cb: Callable
var _prof_data: = {}
var _prof_sets: = [{}, {}]




func _chain_card(parent: Control) -> void :
	var top: = _card(parent, "Chain rules", "For every type that swings a chain (a moveset or an animation pack). Click = light, hold = heavy.")
	_chain_box = top.get_parent().get_parent()
	for prm in PROFILE_TOGGLES:
		_row(top, func(): return "profiles", str(prm[0]), str(prm[1]), float(prm[2]), float(prm[3]), float(prm[4]), str(prm[5]), 1.7)
	var brow: = HFlowContainer.new()
	var hb: = CheckButton.new()
	hb.text = "Debug hitbox"
	hb.focus_mode = Control.FOCUS_NONE
	hb.tooltip_text = "Draws the hit cone of each of your swings on the ground (the same switch as in the bottom bar)."
	hb.toggled.connect( func(on: bool):
		if hitbox_cb.is_valid():
			hitbox_cb.call(on))
	brow.add_child(hb)
	top.add_child(brow)



func on_profiles(ours: Dictionary, theirs: = {}) -> void :
	_prof_sets = [ours, theirs]
	_prof_data = ours
	_show_unused()
	_refresh_anims()
	if _packs != null:
		_packs.refresh()


func _reset_group(group: String) -> void :
	saved.erase(group)
	wtable.erase(group)
	_save_files()
	command.emit("tunereset %s" % group)
	note.emit("Reset: " + group)



func _is_weapon_group(g: String) -> bool:
	return _kinds.has(g) or g.begins_with("item_")




func _base_class(g: String) -> String:
	if _kinds.has(g):
		return str((_kinds[g] as Array)[2])
	if _singles.has(g) and _kinds.has(str((_singles[g] as Array)[1])):
		return str((_singles[g] as Array)[1])
	var info: = _info()
	if g == "item_%d" % int(info.get("wid", -2)):
		return str(info.get("cls", "sword"))
	return "sword"




func _family() -> String:
	var base: = _class_of(cls)
	if base == "bow":
		return "ranged"


	var info: = _info()
	if info.has("pcls") and str(info["pcls"]) == "":
		if cls == "item_%d" % int(info.get("wid", -2)):
			return ""
		if cls == str(info.get("kind", "")):
			return "both"
	if _pack_of(cls) != "":
		return "moveset"
	if _value("profiles", "on", 0.0) >= 0.5 and _prof_data.has(base):
		return "moveset"
	return ""



func _pack_of(g: String) -> String:
	var own: = str((swaps.get(g, {}) as Dictionary).get("pack", ""))
	if own != "" or not g.begins_with("item_"):
		return own
	return _pack_of(str((_singles.get(g, ["", ""]) as Array)[1])) if _singles.has(g) else ""



func _class_of(g: String) -> String:
	for i in 3:
		if _is_weapon_group(g):
			g = _base_class(g)
	return g



func _use_of(g: String) -> String:
	var c: = _class_of(g)
	return "Ranged" if c == "bow" else ("Magic" if c == "staff" else "Melee")



func _show_unused() -> void :
	if _unused_note == null:
		return
	var fam: = _family()
	var off: Array = UNUSED.get(fam, [])
	var cards: = {}
	for r in _class_rows:
		var shown: = not off.has(str(r[0]))
		(r[1] as Control).visible = shown
		cards[r[2]] = bool(cards.get(r[2], false)) or shown
	for card in cards:
		(card as Control).visible = cards[card]
	if _chain_box != null:
		_chain_box.visible = fam != "ranged"
	_unused_note.text = str(UNUSED_NOTE.get(fam, ""))
	_unused_note.visible = _unused_note.text != ""



func _unset(g: String, key: String) -> void :
	if wtable.has(g):
		(wtable[g] as Dictionary).erase(key)
		if (wtable[g] as Dictionary).is_empty():
			wtable.erase(g)
	command.emit("tunereset %s %s" % [g, key])
	_refresh_rows()



func on_weapon_tune(w: Dictionary) -> void :
	wtable = w.duplicate(true)
	_refresh_rows()
	_refresh_singles()



func _refresh_singles() -> void :
	if _single_box == null:
		return
	for c in _single_box.get_children():
		c.queue_free()
	var shown: = {}
	var own: Array = []
	for g in wtable.keys() + swaps.keys():
		if str(g).begins_with("item_") and not shown.has(g):
			shown[g] = true
			own.append(str(g))
	var q: = _class_search.text.strip_edges().to_lower() if _class_search != null else ""
	var found: Array = []
	if q.length() >= 2:
		for g in _singles:
			if found.size() >= 12:
				break
			if not shown.has(g) and str((_singles[g] as Array)[0]).to_lower().contains(q):
				shown[g] = true
				found.append(str(g))
	for g in own + found:
		var s: Array = _singles.get(g, [str(_others.get(g, g)), ""])
		var b: = Button.new()
		b.text = ("* " if g in own else "") + str(s[0])
		b.tooltip_text = ("Has values of its own. " if g in own else "") + ("Type: " + str((_kinds[str(s[1])] as Array)[0]) if _kinds.has(str(s[1])) else "No type")
		b.toggle_mode = true
		b.button_group = _single_box.get_meta("group")
		b.set_pressed_no_signal(g == cls)
		b.theme_type_variation = "NavButton"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.pressed.connect( func(): _show_class(g))
		_single_box.add_child(b)


func _side_label(text: String, tip: String) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_color_override("font_color", GOLD)
	l.add_theme_font_size_override("font_size", 13)
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	return l



func on_kinds(m: Dictionary) -> void :
	if defer_controls:
		_pending_kinds = m
		return
	if _kind_box == null:
		return
	for c in _kind_box.get_children():
		_class_buttons.erase(str(c.get_meta("kind", "")))
		c.queue_free()
	_kinds.clear()
	_others.clear()
	var group: ButtonGroup = _kind_box.get_meta("group")
	for k in m.get("k", []):
		_kinds[str(k[0])] = [str(k[1]), int(k[2]), str(k[3]), k[4]]

	var by_use: = {"Melee": [], "Ranged": [], "Magic": []}
	for k in m.get("k", []):
		(by_use[_use_of(str(k[0]))] as Array).append(k)
	for use in by_use:
		if (by_use[use] as Array).is_empty():
			continue
		var h: = Label.new()
		h.text = str(use).to_upper()
		h.add_theme_font_size_override("font_size", 11)
		h.add_theme_color_override("font_color", DIM)
		_kind_box.add_child(h)
		for k in by_use[use]:
			_kind_button(k, group)
	_singles.clear()
	for a in m.get("a", []):
		_singles["item_%d" % int(a[0])] = [str(a[1]), str(a[2])]
	_other_pick.clear()
	_other_pick.add_item("No type (%d)" % (m.get("o", []) as Array).size())
	_other_pick.set_item_metadata(0, "")
	for o in m.get("o", []):
		var g: = "item_%d" % int(o[0])
		_others[g] = str(o[1])
		_other_pick.add_item(str(o[1]))
		_other_pick.set_item_metadata(_other_pick.item_count - 1, g)
	_filter_classes()
	if not _class_buttons.has(cls) and not _singles.has(cls) and not _others.has(cls):
		_show_class("unarmed")
	_refresh_rows()



func _kind_button(k: Array, group: ButtonGroup) -> void :
	var id: = str(k[0])
	var b: = Button.new()
	b.text = "%s (%d)" % [str(k[1]), int(k[2])]
	b.tooltip_text = ", ".join(k[4])
	b.toggle_mode = true
	b.button_group = group
	b.theme_type_variation = "NavButton"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.set_meta("kind", id)
	b.pressed.connect( func(): _show_class(id))
	_kind_box.add_child(b)
	_class_buttons[id] = b




func _weapons_page() -> Control:
	var split: = HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL


	var left_card: = PanelContainer.new()
	left_card.theme_type_variation = "Card"
	left_card.custom_minimum_size = Vector2(196, 0)
	var lm: = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		lm.add_theme_constant_override("margin_" + side, 8)
	left_card.add_child(lm)
	var lscroll: = ScrollContainer.new()
	lscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lm.add_child(lscroll)
	var left: = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 3)
	lscroll.add_child(left)
	_class_search = LineEdit.new()
	_class_search.placeholder_text = "Search weapons..."
	_class_search.text_changed.connect( func(_t): _filter_classes())
	left.add_child(_class_search)
	var group: = ButtonGroup.new()
	left.add_child(_side_label("Weapon types", "Every weapon by its sort (the server's weapon category, the hands and the name). A value a type has not set yet starts from the old class numbers."))
	for w in WEAPONS:
		if str(w[0]) != "unarmed":
			continue
		var ub: = Button.new()
		ub.text = str(w[1])
		ub.toggle_mode = true
		ub.button_group = group
		ub.theme_type_variation = "NavButton"
		ub.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ub.focus_mode = Control.FOCUS_NONE
		ub.pressed.connect( func(): _show_class("unarmed"))
		left.add_child(ub)
		_class_buttons["unarmed"] = ub
	_kind_box = VBoxContainer.new()
	_kind_box.add_theme_constant_override("separation", 3)
	_kind_box.set_meta("group", group)
	left.add_child(_kind_box)
	left.add_child(_side_label("Single weapons", "One weapon's own values and animations, on top of its type's. The dropdown: weapons that fit no type. Below it: the weapons that have values of their own, and what the search finds."))
	_other_pick = OptionButton.new()
	_other_pick.focus_mode = Control.FOCUS_NONE
	_other_pick.clip_text = true
	_other_pick.item_selected.connect( func(i: int):
		var g: = str(_other_pick.get_item_metadata(i))
		if g != "":
			_show_class(g))
	left.add_child(_other_pick)
	_single_box = VBoxContainer.new()
	_single_box.add_theme_constant_override("separation", 3)
	_single_box.set_meta("group", group)
	left.add_child(_single_box)
	split.add_child(left_card)


	var mid: = VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 8)
	var head: = HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var names: = VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	_head_title = Label.new()
	_head_title.add_theme_font_size_override("font_size", 22)
	names.add_child(_head_title)
	_head_note = Label.new()
	_head_note.add_theme_color_override("font_color", DIM)
	_head_note.add_theme_font_size_override("font_size", 13)
	_head_note.clip_text = true
	names.add_child(_head_note)
	head.add_child(names)
	head.add_child(_button("My weapon", func():
		var info: = _info()
		var own: = "item_%d" % int(info.get("wid", -1))
		var kind: = str(info.get("kind", ""))
		_show_class(own if _others.has(own) else (kind if _kinds.has(kind) else str(info.get("cls", cls))))))
	head.add_child(_button("Only this one", func():
		var info: = _info()
		var own: = "item_%d" % int(info.get("wid", -1))
		if int(info.get("wid", -1)) <= 0:
			return
		if not _singles.has(own):
			_singles[own] = [str(info.get("weapon", own)), str(info.get("kind", ""))]
		_show_class(own)))
	_copy_from = OptionButton.new()
	_copy_from.focus_mode = Control.FOCUS_NONE
	_copy_from.tooltip_text = "Copy every value of another weapon type of the same use (melee, ranged, magic) into this one"
	head.add_child(_copy_from)
	head.add_child(_button("Copy", func(): _copy_class()))
	var reset_class: = _button("Reset", func():
		_reset_group(cls)
		my_swaps.erase(cls)
		_save_files()
		command.emit("animreset %s" % cls))
	reset_class.theme_type_variation = "Danger"
	head.add_child(reset_class)
	mid.add_child(head)
	_unused_note = Label.new()
	_unused_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_unused_note.add_theme_font_size_override("font_size", 12)
	_unused_note.add_theme_color_override("font_color", DIM)
	mid.add_child(_unused_note)
	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(scroll)
	_cards_box = GridContainer.new()
	_cards_box.columns = 1
	_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_box.add_theme_constant_override("h_separation", 10)
	_cards_box.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_cards_box)
	scroll.resized.connect( func(): _cards_box.columns = 2 if scroll.size.x > 1000.0 else 1)
	_cards_scroll = scroll
	var cls_cb: = func(): return cls
	for c in CLASS_CARDS:
		var body: = _card(_cards_box, str(c[0]), str(c[1]))
		for prm in c[2]:
			_row(body, cls_cb, str(prm[0]), str(prm[1]), float(prm[2]), float(prm[3]), float(prm[4]), str(prm[5]))
			_class_rows.append([str(prm[0]), body.get_child(body.get_child_count() - 1), body.get_parent().get_parent()])
		if str(c[0]) == "Weight":
			var prow: = HBoxContainer.new()
			var pl: = Label.new()
			pl.text = "Profile"
			pl.add_theme_color_override("font_color", DIM)
			prow.add_child(pl)
			for p in PROFILES:
				var values: Dictionary = p[1]
				var pname: = str(p[0])
				prow.add_child(_button(pname, func():
					_set_many(cls, values)
					note.emit("%s: %s weight profile" % [_class_name(cls), pname.to_lower()])))
			body.add_child(prow)
	_packs = PackCard.new(self, _cards_box)
	_chain_card(_cards_box)
	_animation_card(_cards_box)
	_sound_card(_cards_box)
	split.add_child(mid)


	var right_card: = PanelContainer.new()
	right_card.theme_type_variation = "Card"
	right_card.custom_minimum_size = Vector2(250, 0)
	var rm: = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		rm.add_theme_constant_override("margin_" + side, 12)
	right_card.add_child(rm)
	var rscroll: = ScrollContainer.new()
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rm.add_child(rscroll)
	var right: = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	rscroll.add_child(right)
	preview = Preview.new()
	preview.custom_minimum_size = Vector2(0, 230)
	right.add_child(preview)
	var rt: = Label.new()
	rt.text = "Live stats"
	rt.add_theme_font_size_override("font_size", 16)
	rt.add_theme_color_override("font_color", GOLD)
	right.add_child(rt)
	var trow: = HBoxContainer.new()
	var tl: = Label.new()
	tl.text = "Preview ticks"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.tooltip_text = "Preview only. To change actual attack speed, edit Swing time on the Pace card."
	tl.mouse_filter = Control.MOUSE_FILTER_STOP
	trow.add_child(tl)
	_base_ticks = SpinBox.new()
	_base_ticks.min_value = 2
	_base_ticks.max_value = 9
	_base_ticks.step = 1
	_base_ticks.custom_minimum_size = Vector2(76, 0)
	_base_ticks.value_changed.connect( func(_x): _refresh_stats())
	trow.add_child(_base_ticks)
	right.add_child(trow)
	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override("separation", 3)
	right.add_child(_stats)
	split.add_child(right_card)
	return split


func _class_name(id: String) -> String:
	for w in WEAPONS:
		if str(w[0]) == id:
			return str(w[1])
	return id


func _filter_classes() -> void :
	var q: = _class_search.text.strip_edges().to_lower()
	for id in _kinds:
		var k: Array = _kinds[id]
		if _class_buttons.has(id):
			(_class_buttons[id] as Button).visible = q == "" or str(k[0]).to_lower().contains(q) or str(id).contains(q) or ", ".join(k[3]).to_lower().contains(q)
	_refresh_singles()
	if _class_buttons.has("unarmed"):
		(_class_buttons["unarmed"] as Button).visible = q == "" or "unarmed".contains(q)


func _show_class(id: String) -> void :
	if not _class_buttons.has(id) and not _singles.has(id) and not _others.has(id):
		return
	cls = id
	for k in _class_buttons:
		(_class_buttons[k] as Button).set_pressed_no_signal(k == id)
	if _other_pick != null and _other_pick.item_count > 0 and not _others.has(id):
		_other_pick.select(0)
	for w in WEAPONS:
		if str(w[0]) == id:
			_head_title.text = str(w[1])
			_head_note.text = str(w[3])
			_base_ticks.set_value_no_signal(float(w[4]))
	if _kinds.has(id):
		var k: Array = _kinds[id]
		_head_title.text = str(k[0])
		_head_note.text = "%d weapons (%s). Values not set yet start from the old %s numbers." % [int(k[1]), ", ".join(k[3]), _class_name(str(k[2]))]
		for w in WEAPONS:
			if str(w[0]) == str(k[2]):
				_base_ticks.set_value_no_signal(float(w[4]))
	elif _singles.has(id) or _others.has(id):
		var s: Array = _singles.get(id, [str(_others.get(id, id)), "other"])
		_head_title.text = str(s[0])
		var t: = str(s[1])
		_head_note.text = ("Its own values and animations, on top of the %s type's: what is not set here comes from there." % str((_kinds[t] as Array)[0])) if _kinds.has(t) else "A weapon of no type, tuned on its own. Values not set yet start from the old class numbers."
	_refresh_singles()
	_head_note.tooltip_text = _head_note.text
	_copy_from.clear()
	_copy_from.add_item("Copy from...")
	_copy_from.set_item_metadata(0, "")
	var use: = _use_of(id)
	for k in _kinds:
		if str(k) != id and _use_of(str(k)) == use:
			_copy_from.add_item(str((_kinds[k] as Array)[0]))
			_copy_from.set_item_metadata(_copy_from.item_count - 1, str(k))
	_copy_from.select(0)
	var info: = _info()
	if str(info.get("cls", "")) == id and float(info.get("swing", 0.0)) > 0.0:
		_base_ticks.set_value_no_signal(roundf(float(info["swing"]) / 0.15))
	_refresh_rows()
	_refresh_anims()
	_refresh_sounds()
	if _packs != null:
		_packs.refresh()
	_preview_idle()



func _preview_idle() -> void :
	if preview == null:
		return
	var info: = _info()
	preview.set_worn(info.get("worn", []))
	var chosen: Dictionary = swaps.get(cls, {})
	var mine: = cls in [str(info.get("cls", "")), str(info.get("kind", "")), "item_%d" % int(info.get("wid", -1))]
	var own: Dictionary = info.get("anims", {}) if mine else {}
	var idle: = str(chosen.get("stand", own.get("stand", "")))
	if idle != "":
		preview.show_anim(idle)


func _copy_class() -> void :
	if _copy_from.selected < 0:
		return
	var other: = str(_copy_from.get_item_metadata(_copy_from.selected))
	if other == "":
		note.emit("Pick a type to copy from first")
		return
	var src: = {}
	for key in table.get("sword", {}):
		src[key] = _value(other, str(key))
	if src.is_empty():
		return
	_set_many(cls, src)
	note.emit("%s now has %s's values" % [_head_title.text, _copy_from.get_item_text(_copy_from.selected)])


func _info() -> Dictionary:
	if info_cb.is_valid():
		var d = info_cb.call()
		if typeof(d) == TYPE_DICTIONARY:
			return d
	return {}




func _stat(label: String, value: String, tip: = "", strong: = false) -> void :
	var row: = HBoxContainer.new()
	var l: = Label.new()
	l.text = label
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", DIM)
	l.add_theme_font_size_override("font_size", 13)
	if tip != "":
		l.tooltip_text = tip
		l.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(l)
	var v: = Label.new()
	v.text = value
	v.add_theme_font_size_override("font_size", 13)
	if strong:
		v.add_theme_color_override("font_color", GOLD)
	row.add_child(v)
	_stats.add_child(row)




func _timeline(label: String, secs: float, hit: float, longest: float, tip: = "") -> void :
	const W: = 120.0
	var row: = HBoxContainer.new()
	var l: = Label.new()
	l.text = label
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", DIM)
	l.add_theme_font_size_override("font_size", 13)
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(l)
	var bar: = Control.new()
	bar.custom_minimum_size = Vector2(W, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.tooltip_text = tip
	var w: = W * (secs / longest if longest > 0.0 else 0.0)
	var wind: = clampf(hit, 0.02, 0.7)
	var x: = 0.0
	for part in [[wind, Color(0.8, 0.64, 0.28)], [minf(0.28, 1.0 - wind), Color(0.88, 0.48, 0.42)], [maxf(0.0, 1.0 - wind - 0.28), Color(0.33, 0.3, 0.27)]]:
		var r: = ColorRect.new()
		r.color = part[1]
		r.position = Vector2(x, 0)
		r.size = Vector2(w * float(part[0]), 12)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(r)
		x += w * float(part[0])
	row.add_child(bar)
	var v: = Label.new()
	v.text = "%.2f s" % secs
	v.custom_minimum_size = Vector2(52, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_theme_font_size_override("font_size", 13)
	row.add_child(v)
	_stats.add_child(row)


func _stat_head(text: String) -> void :
	var l: = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(0.55, 0.75, 1.0))
	_stats.add_child(l)


func _refresh_stats() -> void :
	if _stats == null or not is_visible_in_tree():
		return
	for c in _stats.get_children():
		c.queue_free()
	var info: = _info()
	var mine: = cls in [str(info.get("cls", "")), str(info.get("kind", "")), "item_%d" % int(info.get("wid", -1))]
	if mine:
		_stat("In hand", str(info.get("weapon", "")), "", true)
	var base: = clampf(float(_base_ticks.value) * 0.15, 0.45, 1.3)
	var speed: = _value(cls, "speed")
	_stat("Normal damage", "x %.2f" % (_value(cls, "damage") * _value(cls, "lightdamage")))
	_stat("Heavy damage", "x %.2f" % (_value(cls, "damage") * _value(cls, "heavydamage")))
	_stat("Special damage", "x %.2f" % (_value(cls, "damage") * _value(cls, "specdamage")))
	var t: = [base * speed * _value(cls, "t0"), base * speed * _value(cls, "t1", 0.9), base * speed * _value(cls, "t2", 1.3)]
	var hit: = _value(cls, "hit", 0.2)
	var fam: = _family()
	if fam != "":
		_refresh_family_stats(fam, t[0], hit)
		return
	_stat_head("Pace: the chain, click by click")
	var longest: float = maxf(t[0], maxf(t[1], t[2]))
	_timeline("Opener", t[0], hit, longest, "Hit lands %.2f s in" % (t[0] * hit))
	_timeline("Middle hit", t[1], hit, longest, "Hit lands %.2f s in" % (t[1] * hit))
	_timeline("Finisher", t[2], hit, longest, "Hit lands %.2f s in" % (t[2] * hit))
	_stat("Wind up (opener)", "%.2f s" % (t[0] * hit), "How long the enemy has to react to the first swing")
	var chain: float = t[0] + t[1] + t[2]
	_stat("3 swing chain", "%.2f s" % chain, "Opener, one middle hit, finisher", true)
	_stat("Swings a second", "%.2f" % (3.0 / chain if chain > 0.0 else 0.0))
	_stat_head("Damage")
	var dsum: = _value(cls, "pd0") + _value(cls, "pd1") + _value(cls, "pd2")
	_stat("Chain total", "x %.2f" % dsum, "Times the weapon's max hit (before the server's damage slider)")
	_stat("Per second", "x %.2f" % (dsum / chain if chain > 0.0 else 0.0), "Max hits a second through a chain: compare classes with this", true)
	_stat("Biggest blow", "x %.2f" % maxf(_value(cls, "pd2"), maxf(_value(cls, "pd0"), _value(cls, "pd1"))))
	_stat_head("Stamina (of 100)")
	var cost: = _value(cls, "cost")
	var swing: = _value("stam", "swing", 4.0) * cost
	var fin: = _value("stam", "finisher", 8.0) * cost
	var back: float = _value("stam", "regen", 40.0) * _value("energy", "combatregen", 1.0) * _value("stam", "swingregen", 0.1) * chain
	var net: = maxf(swing * 2.0 + fin - back, 0.0)
	_stat("Swing / finisher", "%.1f / %.1f" % [swing, fin])
	_stat("3 swing chain", "%.1f" % net, "Two swings and a finisher, less what trickles back during them (%.1f)" % back, true)
	_stat("Chains to empty", ("%.0f" % floorf(100.0 / net)) if net > 0.05 else "never", "Chains back to back, without a pause, before the bar is empty")
	_stat("Dash / roll", "%.1f / %.1f" % [_value("stam", "dodge", 20.0) * _value(cls, "dodgecost"), _value("stam", "roll", 25.0) * _value(cls, "dodgecost")])
	_stat("Blocked hit", "%.1f" % (_value("stam", "block", 12.0) * _value(cls, "blockcost")))
	_stat_head("Movement (tiles a second)")
	var run: = 3.6 * _value(cls, "move")
	_stat("Running", "%.2f" % run)
	_stat("While swinging", "%.2f" % (run * _value(cls, "swingmove", 0.45)))
	_stat("Behind the guard", "%.2f" % (run * _value(cls, "blockmove", 0.4)))
	_stat_head("Reach")
	_stat("Reach / arc", "x %.2f / x %.2f" % [_value(cls, "reach"), _value(cls, "arc")])
	_stat("Finisher", "x %.2f / x %.2f" % [_value(cls, "reach") * _value(cls, "fr", 1.25), _value(cls, "arc") * _value(cls, "fa", 1.7)])




func _refresh_family_stats(fam: String, t0: float, hit: float) -> void :
	var swing: = _value("stam", "swing", 4.0) * _value(cls, "cost")
	var run: = 3.6 * _value(cls, "move")
	if fam == "ranged":

		var ticks: = float(_base_ticks.value)
		var t_rapid: = clampf((ticks - _value(cls, "rapid")) * 0.15, 0.45, 1.3) * _value(cls, "speed") * _value(cls, "t0")
		var longest: = maxf(t0, t_rapid)
		_stat_head("Pace: one shot per style")
		_timeline("Accurate", t0, hit, longest, "+3 Ranged level for accuracy and max hit. The arrow leaves %.2f s in" % (t0 * hit))
		_timeline("Rapid", t_rapid, hit, longest, "%s ticks faster. The arrow leaves %.2f s in" % [_num(_value(cls, "rapid")), t_rapid * hit])
		_timeline("Longrange", t0, hit, longest, "+%s tiles of range and +3 Defence" % _num(_value(cls, "lrange")))
		_stat("Shots a second (accurate / rapid)", "%.2f / %.2f" % [1.0 / t0 if t0 > 0.0 else 0.0, 1.0 / t_rapid if t_rapid > 0.0 else 0.0], "", true)
		var info: = _info()
		if str(info.get("kind", "")) == cls or "item_%d" % int(info.get("wid", -1)) == cls:
			_stat("Range in hand (this style)", "%.1f tiles" % float(info.get("reach", 0.0)), "The weapon you hold, with the style you have picked")
		_stat("Arrow speed", "%s tiles a second" % _num(_value(cls, "flight", 16.0)))
		_stat_head("Stamina (of 100)")
		var back: float = _value("stam", "regen", 40.0) * _value("energy", "combatregen", 1.0) * _value("stam", "swingregen", 0.1) * t0
		var net: = maxf(swing - back, 0.0)
		_stat("Per shot", "%.1f" % swing, "Less what trickles back during it (%.1f)" % back)
		_stat("Shots to empty", ("%.0f" % floorf(100.0 / net)) if net > 0.05 else "never", "Shots back to back, without a pause, before the bar is empty", true)
	else:
		_stat_head("Pace")
		_stat("Swing time", "%.2f s" % t0, "Each attack's wind-up, hit and recovery are shares of this: Weapon Profiles", true)
	_stat("Dash / roll", "%.1f / %.1f" % [_value("stam", "dodge", 20.0) * _value(cls, "dodgecost"), _value("stam", "roll", 25.0) * _value(cls, "dodgecost")])
	_stat("Blocked hit", "%.1f" % (_value("stam", "block", 12.0) * _value(cls, "blockcost")))
	_stat_head("Movement (tiles a second)")
	_stat("Running", "%.2f" % run)
	if fam == "ranged":
		_stat("While shooting", "%.2f" % (run * _value(cls, "swingmove", 0.45)))
	_stat("Behind the guard", "%.2f" % (run * _value(cls, "blockmove", 0.4)))
	if fam == "moveset":
		_stat("Hitbox: reach / arc", "x %.2f / x %.2f" % [_value(cls, "reach"), _value(cls, "arc")], "Times every attack's own reach and arc")





static func pack_of(anim: String) -> String:
	if anim.length() > 1 and anim.begins_with("a") and anim.substr(1).is_valid_int():
		return "OSRS cache"
	var i: = anim.find("_")
	if i > 0:
		var p: = anim.substr(0, i)
		return "Universal library (u_)" if p == "u" else p + "_ pack"
	return "Other"


func _animation_card(parent: Control) -> void :
	var body: = _card(parent, "Animations", "Default attack changes ordinary attacks and unmodified chain attacks. Individual chain rows override that default. Block / hit changes the reaction to being hit. The play button previews a clip.")
	_admin_card(body)
	_anim_body = body
	var frow: = HBoxContainer.new()
	_anim_pack = OptionButton.new()
	_anim_pack.focus_mode = Control.FOCUS_NONE
	_anim_pack.item_selected.connect( func(_i): _refresh_anims())
	frow.add_child(_anim_pack)
	_anim_filter = LineEdit.new()
	_anim_filter.placeholder_text = "Filter the lists..."
	_anim_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anim_filter.text_changed.connect( func(_t): _refresh_anims())
	frow.add_child(_anim_filter)
	body.add_child(frow)
	for entry in ANIM_SLOTS:
		_animation_row(body, str(entry[0]), str(entry[1]))
	var foot: = HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_child(_button("Clear this class's swaps", func():
		my_swaps.erase(cls)
		_save_files()
		command.emit("animreset %s" % cls)))
	body.add_child(foot)


func _animation_row(body: VBoxContainer, slot: String, label: String) -> HBoxContainer:
	var row: = HBoxContainer.new()
	var l: = Label.new()
	l.text = label
	l.tooltip_text = "Only used by weapons with alternating attacks." if slot == "alt" else ("Reaction to an incoming hit; this does not change your attack." if slot == "block" else label)
	l.custom_minimum_size = Vector2(112, 0)
	row.add_child(l)
	var pick: = OptionButton.new()
	pick.focus_mode = Control.FOCUS_NONE
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.clip_text = true
	pick.fit_to_longest_item = false
	pick.item_selected.connect( func(i: int): _pick_anim(slot, str(pick.get_item_metadata(i))))
	row.add_child(pick)
	row.add_child(_button(">", func(): _play_slot(slot)))
	body.add_child(row)
	_anim_picks[slot] = pick
	return row



func _refresh_attack_rows() -> void :
	if _anim_body == null:
		return
	var attacks: Array = []
	var pack: = _pack_of(cls)
	if pack != "" and _packs != null:
		attacks = _packs._attacks(pack)
	elif _family() == "moveset":
		attacks = _prof_data.get(_class_of(cls), [])
	var wanted: = {}
	_profile_own.clear()
	var heavy_index: = 0
	for attack in attacks:
		var slot: = "attack." + str(attack.id)
		wanted[slot] = true
		_profile_own[slot] = _attack_clip(attack)
		if str(attack.get("type", "")) == "heavy":
			heavy_index += 1
		if not _profile_anim_rows.has(slot):
			var label: = "Heavy %d" % heavy_index if str(attack.get("type", "")) == "heavy" else "Light %d" % (int(attack.get("stage", 0)) + 1)
			if str(attack.get("from", "")) != "":
				label = str(attack.from).capitalize() + (" heavy" if str(attack.get("type", "")) == "heavy" else " attack")
			var row: = _animation_row(_anim_body, slot, label)
			row.tooltip_text = str(attack.id)
			_anim_body.move_child(row, _anim_body.get_child_count() - 2)
			_profile_anim_rows[slot] = row
	for slot in _profile_anim_rows.keys():
		if not wanted.has(slot):
			_anim_picks.erase(slot)
			var row: Control = _profile_anim_rows[slot]
			_anim_body.remove_child(row)
			row.queue_free()
			_profile_anim_rows.erase(slot)


func _attack_clip(attack: Dictionary) -> String:
	var group: = cls
	for i in 3:
		var row: Dictionary = swaps.get(group, {})
		for slot in ["attack." + str(attack.id), "a%d" % int(attack.get("slot", -1)), "attack"]:
			if row.has(slot):
				return str(row[slot])
		if not _is_weapon_group(group):
			break
		group = _base_class(group)
	return str(attack.get("anim", ""))


const ANIM_LABELS_FILE: = "res://anim_labels.json"
var _anim_labels: Dictionary = {}
var _anim_body: VBoxContainer
var _profile_anim_rows: = {}
var _profile_own: = {}



func _anim_text(n: String) -> String:
	if _anim_labels.is_empty() and FileAccess.file_exists(ANIM_LABELS_FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ANIM_LABELS_FILE))
		_anim_labels = d if typeof(d) == TYPE_DICTIONARY else {"": ""}
	var e = _anim_labels.get(n)
	if typeof(e) != TYPE_DICTIONARY:
		return n
	var label: = str(e.get("l", e.get("s", "")))
	return "%s - %s" % [n, label] if label != "" else n


func _refresh_anims() -> void :
	_refresh_attack_rows()
	if _anim_picks.is_empty():
		return
	_anim_text("")
	var info: = _info()
	var names: Array = info.get("names", [])
	names = names.duplicate()
	names.sort_custom( func(a, b): return str(a).naturalnocasecmp_to(str(b)) < 0)

	var packs: = {}
	for n in names:
		packs[pack_of(str(n))] = true
	var want_pack: = ""
	if _anim_pack.selected > 0:
		want_pack = _anim_pack.get_item_text(_anim_pack.selected)
	var pack_names: Array = packs.keys()
	pack_names.sort()
	_anim_pack.clear()
	_anim_pack.add_item("All packs (%d)" % names.size())
	for p in pack_names:
		_anim_pack.add_item(str(p))
		if str(p) == want_pack:
			_anim_pack.selected = _anim_pack.item_count - 1
	var q: = _anim_filter.text.strip_edges().to_lower()
	var mine: = cls in [str(info.get("cls", "")), str(info.get("kind", "")), "item_%d" % int(info.get("wid", -1))]
	var own: Dictionary = info.get("anims", {}) if mine else {}
	var chosen: Dictionary = swaps.get(cls, {})
	for slot in _anim_picks:
		var pick: OptionButton = _anim_picks[slot]
		pick.clear()
		var cur: = str(chosen.get(slot, ""))
		var own_name: = str(_profile_own.get(slot, own.get(slot, "")))
		pick.add_item("The weapon's own" + ((" (%s)" % _anim_text(own_name)) if own_name != "" and cur == "" else ""))
		pick.set_item_metadata(0, "")
		var sel: = 0
		for n in names:
			var s: = str(n)
			if s != cur:
				if want_pack != "" and pack_of(s) != want_pack:
					continue
				if q != "" and not (s.to_lower().contains(q) or _anim_text(s).to_lower().contains(q) or str(_anim_labels.get(s, {}).get("s", "")).contains(q)):
					continue
			pick.add_item(_anim_text(s))
			pick.set_item_metadata(pick.item_count - 1, s)
			if s == cur:
				sel = pick.item_count - 1
		if cur != "" and sel == 0:
			pick.add_item(cur + "  (not in the library)")
			pick.set_item_metadata(pick.item_count - 1, cur)
			sel = pick.item_count - 1
		pick.selected = sel




func _sound_card(parent: Control) -> void :
	var body: = _card(parent, "Sounds", "Swap the sound of this class's swing, finisher and special for any sound of the game. You hear your own; the play button tries one.")
	_sound_filter = LineEdit.new()
	_sound_filter.placeholder_text = "Filter the lists (hit, slash, whip ...)"
	_sound_filter.text_changed.connect( func(_t): _refresh_sounds())
	body.add_child(_sound_filter)
	for s in SOUND_SLOTS:
		var slot: = str(s[0])
		var row: = HBoxContainer.new()
		var l: = Label.new()
		l.text = str(s[1])
		l.custom_minimum_size = Vector2(92, 0)
		row.add_child(l)
		var pick: = OptionButton.new()
		pick.focus_mode = Control.FOCUS_NONE
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.clip_text = true
		pick.fit_to_longest_item = false
		pick.item_selected.connect( func(i: int):
			var ref: = str(pick.get_item_metadata(i))
			_pick_anim(slot, ref)
			_play_sound(ref))
		row.add_child(pick)
		row.add_child(_button(">", func():
			if pick.selected >= 0:
				_play_sound(str(pick.get_item_metadata(pick.selected)))))
		body.add_child(row)
		_sound_picks[slot] = pick


func _refresh_sounds() -> void :
	if _sound_picks.is_empty():
		return
	var info: = _info()
	var sounds: Array = info.get("sounds", [])
	var q: = _sound_filter.text.strip_edges().to_lower()
	var chosen: Dictionary = swaps.get(cls, {})
	for slot in _sound_picks:
		var pick: OptionButton = _sound_picks[slot]
		pick.clear()
		var cur: = str(chosen.get(slot, ""))
		pick.add_item("The weapon's own")
		pick.set_item_metadata(0, "")
		var sel: = 0
		for s in sounds:
			var ref: = str(s[0])
			if ref != cur and q != "" and not str(s[1]).to_lower().contains(q):
				continue
			pick.add_item(str(s[1]))
			pick.set_item_metadata(pick.item_count - 1, ref)
			if ref == cur:
				sel = pick.item_count - 1
		pick.selected = sel


func _play_sound(ref: String) -> void :
	var info: = _info()
	if ref != "" and info.has("playsound"):
		(info["playsound"] as Callable).call(ref)
		note.emit("Sound " + ref)



func _spec_length(slot: String, anim: String) -> String:
	if slot != "spec" or anim == "":
		return ""
	var info: = _info()
	var secs: = float((info["length"] as Callable).call(anim)) if info.has("length") else 0.0
	return (" %.2f" % secs) if secs > 0.0 else ""


func _pick_anim(slot: String, anim: String) -> void :
	if anim == "":
		if my_swaps.has(cls):
			(my_swaps[cls] as Dictionary).erase(slot)
			if (my_swaps[cls] as Dictionary).is_empty():
				my_swaps.erase(cls)
	else:
		if not my_swaps.has(cls):
			my_swaps[cls] = {}
		my_swaps[cls][slot] = anim
	_save_files()
	command.emit("animset %s %s %s%s" % [cls, slot, anim if anim != "" else "-", _spec_length(slot, anim)])
	if anim != "" and not slot.begins_with("snd"):
		_play(anim)
	_refresh_preset_state()


func _play_slot(slot: String) -> void :
	var pick: OptionButton = _anim_picks[slot]
	var anim: = str(pick.get_item_metadata(pick.selected)) if pick.selected >= 0 else ""
	if anim == "":
		var info: = _info()
		var own: Dictionary = info.get("anims", {})
		anim = str(_profile_own.get(slot, own.get(slot, "")))
	_play(anim)


func _play(anim: String) -> void :
	var info: = _info()
	if anim == "" or not info.has("play"):
		return
	(info["play"] as Callable).call(anim, 1.0)
	if preview != null:
		preview.show_anim(anim)
	var length: = 0.0
	if info.has("length"):
		length = float((info["length"] as Callable).call(anim))
	note.emit("Playing %s (%.2f s)" % [anim, length])




func on_tune(t: Dictionary) -> void :
	var chains_changed: bool = (table.get("profiles", {}) as Dictionary).get("on", 0.0) != (t.get("profiles", {}) as Dictionary).get("on", 0.0)
	table = t
	_refresh_rows()
	if chains_changed and _packs != null:
		_packs.refresh()
		_refresh_anims()


func on_defaults(t: Dictionary) -> void :
	defaults = t

	for g in saved.keys():
		var d: Dictionary = defaults.get(g, {})
		for k in (saved[g] as Dictionary).keys():
			if d.has(k) and absf(float(saved[g][k]) - float(d[k])) <= 0.0005:
				(saved[g] as Dictionary).erase(k)
		if (saved[g] as Dictionary).is_empty():
			saved.erase(g)
	_save_files()
	_refresh_rows()
	_name_what_is_live()




func _name_what_is_live() -> void :
	if defaults.is_empty() or not my_swaps.is_empty():
		return
	for n in _builtin:
		var tune: Dictionary = (_builtin[n] as Dictionary).get("tune", {})
		var same: = true
		for g in tune:
			for k in tune[g]:
				var want: = float(tune[g][k])
				var have: = float(saved[g][k]) if saved.has(g) and (saved[g] as Dictionary).has(k) else float((defaults.get(g, {}) as Dictionary).get(k, want))
				if absf(want - have) > 0.0005:
					same = false
					break
			if not same:
				break
		if same:
			command.emit("tunename " + str(n))
			return



func on_animpacks(m: Dictionary) -> void :
	if defer_controls:
		_pending_packs = m
		return
	if _packs != null:
		_packs.on_packs(m)


func on_anims(t: Dictionary) -> void :
	swaps = t
	if _packs != null:
		_packs.refresh()
	_show_unused()
	_refresh_stats()
	_refresh_singles()
	_refresh_anims()
	_refresh_sounds()



func login_lines() -> Array:
	return _lines(saved, my_swaps)



func set_admin(on: bool) -> void :
	admin = on
	_admin_only = _admin_only.filter( func(c): return is_instance_valid(c))
	for c in _admin_only:
		(c as Control).visible = on


func _admin_card(body: Control) -> void :
	var card: Control = body.get_parent().get_parent()
	_admin_only.append(card)
	card.visible = admin


func _lines(tune: Dictionary, anims: Dictionary) -> Array:
	var out: Array = []
	for g in tune:
		var parts: Array = []
		for k in tune[g]:
			parts.append("%s=%.3f" % [str(k), float(tune[g][k])])
		if not parts.is_empty():
			out.append("tunebulk %s %s" % [str(g), ",".join(parts)])
	for c in anims:
		for slot in anims[c]:
			out.append("animset %s %s %s%s" % [str(c), str(slot), str(anims[c][slot]), _spec_length(str(slot), str(anims[c][slot]))])
	return out




func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _write_json(path: String, data: Variant) -> void :
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "  "))


func _load_files() -> void :
	var t = _read_json(TUNE_PATH)
	if typeof(t) == TYPE_DICTIONARY:
		saved = t
	var s = _read_json(SWAP_PATH)
	if typeof(s) == TYPE_DICTIONARY:
		my_swaps = s


func _save_files() -> void :
	_write_json(TUNE_PATH, saved)
	_write_json(SWAP_PATH, my_swaps)




func _preset_bar() -> Control:
	var card: = PanelContainer.new()
	card.theme_type_variation = "Card"
	var m: = MarginContainer.new()
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 12)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 8)
	card.add_child(m)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	m.add_child(row)
	var l: = Label.new()
	l.text = "Preset"
	l.add_theme_color_override("font_color", GOLD)
	row.add_child(l)
	_preset_pick = OptionButton.new()
	_preset_pick.focus_mode = Control.FOCUS_NONE
	_preset_pick.custom_minimum_size = Vector2(190, 0)
	_preset_pick.item_selected.connect( func(i: int): _preset_name.text = _preset_pick.get_item_text(i) if i > 0 else "")
	row.add_child(_preset_pick)
	row.add_child(_button("Load", func(): _load_selected()))
	_ab = _button("A / B", func(): _swap_ab())
	_ab.theme_type_variation = "Accent"
	_ab.tooltip_text = "Switch between the two presets being compared: Original and Heavy & Punishing. Everyone on the server gets the same table at once."
	row.add_child(_ab)
	_preset_name = LineEdit.new()
	_preset_name.placeholder_text = "Name to save as..."
	_preset_name.custom_minimum_size = Vector2(170, 0)
	_preset_name.max_length = 40
	row.add_child(_preset_name)
	var save_b: = _button("Save", func(): _save_preset(_preset_name.text))
	save_b.theme_type_variation = "Accent"
	row.add_child(save_b)
	row.add_child(_button("Delete", func(): _delete_selected()))
	_preset_state = Label.new()
	_preset_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preset_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preset_state.add_theme_color_override("font_color", DIM)
	_preset_state.add_theme_font_size_override("font_size", 13)
	_preset_state.clip_text = true
	_preset_state.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(_preset_state)
	var cp: = _button("Copy", func(): _export_clipboard())
	cp.tooltip_text = "Copy the current values (as text) to the clipboard: send it to a tester"
	row.add_child(cp)
	var ps: = _button("Paste", func(): _import_clipboard())
	ps.tooltip_text = "Load values someone copied for you"
	row.add_child(ps)
	var folder: = _button("Folder", func(): OS.shell_open(preload("res://asset_path.gd").of(PRESET_DIR)))
	folder.tooltip_text = "Open the folder the presets are saved in"
	folder.visible = not OS.has_feature("web")
	row.add_child(folder)
	var reset_all: = _button("Reset everything", func(): _reset_everything())
	reset_all.theme_type_variation = "Danger"
	row.add_child(reset_all)
	_refresh_presets("")
	return card


func _preset_path(preset: String) -> String:
	return PRESET_DIR + "/" + preset.validate_filename().strip_edges() + ".json"


func _preset_names() -> Array:
	var out: Array = []
	var d: = DirAccess.open(PRESET_DIR)
	if d != null:
		for f in d.get_files():
			if f.ends_with(".json"):
				out.append(f.get_basename())
	out.sort_custom( func(a, b): return str(a).naturalnocasecmp_to(str(b)) < 0)
	return out


func _load_builtin() -> void :
	var files: Array = BUILTIN_FILES.duplicate()
	var d: = DirAccess.open(BUILTIN_DIR)
	if d != null:
		for f in d.get_files():
			if f.ends_with(".json") and not files.has(f):
				files.append(f)
	for f in files:
		var data = _read_json(BUILTIN_DIR + "/" + str(f))
		if typeof(data) == TYPE_DICTIONARY and (data as Dictionary).has("tune"):
			_builtin[str((data as Dictionary).get("name", str(f).get_basename()))] = data



func _swap_ab() -> void :
	var to: String = AB[0] if _live.begins_with(AB[1]) else AB[1]
	if not _builtin.has(to):
		note.emit("The preset %s is not there" % to)
		return
	_apply(_builtin[to])
	_refresh_presets(to)
	note.emit("Live now: " + to)



func on_name(live: String) -> void :
	_live = live
	_refresh_preset_state()


func _refresh_presets(select: String) -> void :
	_preset_pick.clear()
	_preset_pick.add_item("Server defaults")
	for n in _builtin:
		_preset_pick.add_item(str(n))
		_preset_pick.set_item_metadata(_preset_pick.item_count - 1, "builtin")
		_preset_pick.set_item_tooltip(_preset_pick.item_count - 1, str((_builtin[n] as Dictionary).get("about", "")))
		if str(n) == select:
			_preset_pick.selected = _preset_pick.item_count - 1
	for n in _preset_names():
		_preset_pick.add_item(str(n))
		if str(n) == select:
			_preset_pick.selected = _preset_pick.item_count - 1
	_refresh_preset_state()


func _count(d: Dictionary) -> int:
	var n: = 0
	for g in d:
		n += (d[g] as Dictionary).size()
	return n


func _refresh_preset_state() -> void :
	if _preset_state == null:
		return
	var n: = _count(saved)
	var a: = _count(my_swaps)
	var live: = ("Live: %s   " % _live) if _live != "" else ""
	if n == 0 and a == 0:
		_preset_state.text = live + "(at the defaults)"
	else:
		_preset_state.text = live + "(%d value%s, %d swap%s off the defaults)" % [n, "" if n == 1 else "s", a, "" if a == 1 else "s"]
	if _ab != null:
		_ab.text = "A / B  ->  " + (AB[0] if _live.begins_with(AB[1]) else AB[1])
	_preset_state.tooltip_text = "How many values and animation swaps differ from the server's defaults. That is what a preset holds, what is sent again after a login, and what Copy puts on the clipboard."


func _snapshot(preset: String) -> Dictionary:

	return {"skullscape_preset": 1, "name": preset, "saved": Time.get_datetime_string_from_system(false, true), "tune": saved.duplicate(true), 
		"weapons": wtable.duplicate(true), "anims": swaps.duplicate(true)}


func _save_preset(preset: String) -> void :
	preset = preset.validate_filename().strip_edges()
	if preset == "":
		note.emit("Type a name for the preset first")
		return
	DirAccess.make_dir_recursive_absolute(PRESET_DIR)
	_write_json(_preset_path(preset), _snapshot(preset))
	_refresh_presets(preset)
	note.emit("Preset saved: " + preset)


func _load_selected() -> void :
	if _preset_pick.selected <= 0:
		_reset_everything()
		return
	var preset: = _preset_pick.get_item_text(_preset_pick.selected)
	if str(_preset_pick.get_item_metadata(_preset_pick.selected)) == "builtin" and _builtin.has(preset):
		_apply(_builtin[preset])
		note.emit("Preset loaded: " + preset)
		return
	var data = _read_json(_preset_path(preset))
	if typeof(data) != TYPE_DICTIONARY:
		note.emit("Could not read the preset " + preset)
		return
	_apply(data)
	note.emit("Preset loaded: " + preset)


func _delete_selected() -> void :
	if _preset_pick.selected <= 0:
		return
	if str(_preset_pick.get_item_metadata(_preset_pick.selected)) == "builtin":
		note.emit("That preset comes with the game: it cannot be deleted")
		return
	var preset: = _preset_pick.get_item_text(_preset_pick.selected)
	DirAccess.remove_absolute(_preset_path(preset))
	_refresh_presets("")
	note.emit("Preset deleted: " + preset)






func _apply(data: Dictionary, full: = false) -> void :
	var tune: Dictionary = (data.get("tune", {}) as Dictionary).duplicate(true)
	var weapons: Dictionary = data.get("weapons", {})
	var anims: Dictionary = data.get("anims", {})

	if not defaults.is_empty():
		for g in tune.keys():
			var dg: Dictionary = defaults.get(g, {})
			for k in (tune[g] as Dictionary).keys():
				if dg.has(k) and absf(float(tune[g][k]) - float(dg[k])) <= 0.0005:
					(tune[g] as Dictionary).erase(k)
	if full:
		saved = {}
		my_swaps = {}
		command.emit("tunereset")
		command.emit("animreset")
	for g in tune:
		saved.erase(g)
		if not (tune[g] as Dictionary).is_empty():
			saved[g] = tune[g]
		if not full:
			command.emit("tunereset %s" % g)
	for g in weapons:
		if not full:
			command.emit("tunereset %s" % g)
	for c in anims:
		my_swaps[c] = (anims[c] as Dictionary).duplicate()
		if not full:
			command.emit("animreset %s" % c)
	_save_files()
	var sent: = {}
	for g in tune:
		sent[g] = tune[g]
	for g in weapons:
		sent[g] = weapons[g]
	for line in _lines(sent, anims):
		command.emit(str(line))
	if str(data.get("name", "")) != "":
		command.emit("tunename " + str(data.get("name", "")))
	command.emit("tuneget")
	command.emit("animget")
	_refresh_preset_state()


func _reset_everything() -> void :
	_apply({}, true)
	note.emit("Everything is back at the server's defaults")


func _export_clipboard() -> void :
	DisplayServer.clipboard_set(JSON.stringify(_snapshot(_preset_name.text if _preset_name.text != "" else "shared")))
	note.emit("Copied %d values, %d weapon type values and %d animation swaps to the clipboard" % [_count(saved), _count(wtable), _count(swaps)])


func _import_clipboard() -> void :
	var data = JSON.parse_string(DisplayServer.clipboard_get())
	if typeof(data) != TYPE_DICTIONARY or not (data as Dictionary).has("tune"):
		note.emit("The clipboard does not hold a preset")
		return
	_apply(data)
	var preset: = str((data as Dictionary).get("name", ""))
	_preset_name.text = preset
	note.emit("Loaded from the clipboard: %d values, %d animation swaps (save it to keep it as a preset)" % [_count(saved), _count(my_swaps)])





const BOSS_ROWS: = [
	["hp", "Hit points (x)", 0.05, 5.0, 0.05, "Its minions' too. Read when the boss appears."], 
	["groupHp", "Each extra player adds (x its hit points)", 0.0, 1.0, 0.05, "A group's boss: 1 + this x (players - 1). 1 = a whole boss per player (the old rule)."], 
	["groupCap", "A group's hit points at most (x)", 1.0, 100.0, 0.5, "However many players. 100 = no cap."], 
	["dmg", "Damage (x its max hits)", 0.05, 5.0, 0.05, "Every attack of the boss, and its minions' max hits."], 
	["acc", "Accuracy (x its attack level)", 0.05, 5.0, 0.05, "Read when the boss appears."], 
	["def", "Defence (x its defence level)", 0.05, 5.0, 0.05, "How often your hits land. Read when the boss appears."], 
	["speed", "Time between attacks (x; lower is faster)", 0.2, 3.0, 0.05, "Its minions' too."], 
	["windup", "Wind-up before a hit (x)", 0.2, 3.0, 0.05, "The telegraph: how long you have to dodge, block or step out."], 
	["move", "Movement speed (x)", 0.1, 3.0, 0.05, "How fast it walks after you. Read when the boss appears."], 
	["minions", "Minions (x how many; the lowest = none)", 0.01, 3.0, 0.01, "Read when they come out."], 
	["lead", "Shot lead (x how far ahead of you its shots land)", 0.05, 3.0, 0.05, "1.4 on every boss: a shot lands about where you are running to."], 
	["aoe", "Impact circles (x their size)", 0.2, 3.0, 0.05, "Its shots' circles and its ground attacks."], 
	["track", "Swing tracking (x how long it turns toward you)", 0.2, 1.6, 0.05, "Before a melee swing or a charge locks its direction (at most 85 % of the wind-up)."], 
	["combo", "Combos (x the chance a swing chains)", 0.05, 2.2, 0.05, "The quicker second hit and the heavy finisher."], 
	["charge", "Time between charges (x; lower is more often)", 0.2, 3.0, 0.05, "The lunge across the gap when you keep your distance."], 
	["followup", "After a sloppy dodge (seconds to its next attack; 5 and up = off)", 0.05, 10.0, 0.05, "Every boss: the base in seconds; one boss: x the base. A perfect dodge is never answered."], 
	["taken", "Damage it takes from a normal hit (x; specials are full)", 0.05, 2.0, 0.01, "Our swings come about four times as often as the real weapons: 0.25 on every boss gives about the OSRS damage a second."], 
	["exposed", "Damage while it is exposed (x; 1 = no bonus)", 0.2, 3.0, 0.05, "Hits on a boss in its opening after a whiffed heavy attack or a stagger. Every boss: the base (1.5); one boss: x the base."]]
var bosses: Array = []
var _boss_pick: OptionButton
var _attack_box: VBoxContainer
var _boss_sel: = 0
var _boss_note: Label



func on_bosses(list: Array) -> void :
	bosses = list
	_fill_boss_pick()
	_fill_attack_rows()
	_refresh_rows()


func _boss_key() -> String:
	return str(bosses[_boss_sel].get("k", "")) if _boss_sel < bosses.size() else ""


func _boss_group() -> String:
	return "boss_" + _boss_key()




func boss_panel() -> Control:
	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	var one: = _card(v, "One boss", "Multipliers on this boss's own numbers (1 = as it is). Hit points, accuracy, defence and movement count from the next time it appears; damage, attack speed and wind-up at once. A Timed run records with whatever is set.")
	var prow: = HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	var pl: = Label.new()
	pl.text = "Boss"
	prow.add_child(pl)
	_boss_pick = OptionButton.new()
	_boss_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_pick.item_selected.connect( func(i: int):
		_boss_sel = i
		_show_boss_note()
		_fill_attack_rows()
		_refresh_rows())
	prow.add_child(_boss_pick)
	one.add_child(prow)
	_boss_note = Label.new()
	_boss_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_note.custom_minimum_size = Vector2(380, 0)
	_boss_note.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78))
	one.add_child(_boss_note)
	for prm in BOSS_ROWS:
		_row(one, func(): return _boss_group(), str(prm[0]), str(prm[1]), float(prm[2]), float(prm[3]), float(prm[4]), str(prm[5]), 1.7)
	_attack_box = VBoxContainer.new()
	_attack_box.add_theme_constant_override("separation", 4)
	one.add_child(_attack_box)
	_fill_attack_rows()
	var foot: = HFlowContainer.new()
	foot.add_child(_button("Fight it (Boss Arena, Casual, your own gear)", func():
		if _boss_key() != "":
			command.emit("arena go " + _boss_key())
			note.emit("Boss Arena: " + str(bosses[_boss_sel].get("n", "")) + " (Casual). B twice leaves.")))
	foot.add_child(_button("Leave the fight", func():
		command.emit("arena leave")
		note.emit("Left the Boss Arena")))
	foot.add_child(_button("Reset this boss", func(): _reset_group(_boss_group())))
	one.add_child(foot)
	var all: = _card(v, "Every boss", "The base every boss shares, times its own above. 1 = the OSRS numbers; the defaults are tougher (players run, dash and block out of what the OSRS numbers expect them to stand in): Reset puts those back.")
	for prm in BOSS_ROWS:
		_row(all, func(): return "bosses", str(prm[0]), str(prm[1]), float(prm[2]), float(prm[3]), float(prm[4]), str(prm[5]), 1.7)
	var afoot: = HBoxContainer.new()
	afoot.alignment = BoxContainer.ALIGNMENT_END
	afoot.add_child(_button("Reset every boss", func():
		_reset_group("bosses")
		for b in bosses:
			if saved.has("boss_" + str(b.get("k", ""))):
				_reset_group("boss_" + str(b.get("k", "")))))
	all.add_child(afoot)
	_fill_boss_pick()
	return scroll




const ATTACK_ROWS: = [
	["w", "how often (x; 0 = never)", 0.0, 5.0, 0.05, "Its weight when the boss picks an attack."], 
	["dmg", "damage (x its max hit)", 0.05, 5.0, 0.05, "Times the boss's damage above."], 
	["wu", "wind-up (x)", 0.2, 3.0, 0.05, "Times the boss's wind-up above: how long you have to get out of the way."], 
	["n", "how many (x; rounded, at least 1)", 0.2, 4.0, 0.05, "Impacts, lanes or spores."]]


func _fill_attack_rows() -> void :
	if _attack_box == null:
		return
	for c in _attack_box.get_children():
		c.queue_free()
	for id in _rows.keys():
		if str(id).contains("/") and str(_rows[id].get("attack", "")) != "":
			_rows.erase(id)
	if _boss_sel >= bosses.size():
		return
	var ab: Array = bosses[_boss_sel].get("ab", [])
	if ab.is_empty():
		return
	var head: = Label.new()
	head.text = "Its attacks"
	head.add_theme_color_override("font_color", GOLD)
	_attack_box.add_child(head)
	for a in ab:
		var sub: = Label.new()
		sub.text = str(a.get("n", "?")).capitalize()
		sub.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78))
		_attack_box.add_child(sub)
		for prm in ATTACK_ROWS:
			if str(prm[0]) == "n" and int(a.get("c", 0)) == 0:
				continue
			var key: = "%s_%s" % [str(a.get("k", "")), str(prm[0])]
			_row(_attack_box, func(): return _boss_group(), key, "  " + str(prm[1]), float(prm[2]), float(prm[3]), float(prm[4]), str(prm[5]), 1.7)
			var id: = "%s/%s" % [_boss_group(), key]
			if _rows.has(id):
				_rows[id]["attack"] = key


func _fill_boss_pick() -> void :
	if _boss_pick == null:
		return
	_boss_pick.clear()
	for b in bosses:
		_boss_pick.add_item("%s (level %d)" % [str(b.get("n", "?")), int(b.get("lv", 0))])
	if bosses.is_empty():
		_boss_pick.add_item("(no boss list yet: log in again)")
	_boss_sel = clampi(_boss_sel, 0, maxi(0, bosses.size() - 1))
	_boss_pick.select(_boss_sel)
	_show_boss_note()


func _show_boss_note() -> void :
	if _boss_note == null:
		return
	if _boss_sel >= bosses.size():
		_boss_note.text = ""
		return
	var b: Dictionary = bosses[_boss_sel]

	var hp: = float(b.get("hp", 0)) * _value(_boss_group(), "hp") * (1.0 if bool(b.get("cave", false)) else _value("bosses", "hp"))
	_boss_note.text = "%d hit points. %s" % [maxi(1, roundi(hp)), str(b.get("tip", ""))]

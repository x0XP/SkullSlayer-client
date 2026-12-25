extends Control












signal closed
signal back_requested

const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Store: = preload("res://cosmetics_ui.gd")
const Binds: = preload("res://binds.gd")
const RQ: = preload("res://render_quality.gd")
const CS: = preload("res://client_session.gd")
const Mods: = preload("res://mods.gd")
const ChatColours: = preload("res://chat_colours.gd")
const US: = preload("res://ui_scale.gd")
const RP: = preload("res://render_pick.gd")
const PadBinds: = preload("res://pad_binds.gd")
const PadPage: = preload("res://pad_page.gd")
const SIZE: = Vector2(720, 480)
const COSMETICS_ICON: = "res://assets/menu/settings_cosmetics.png"
static var _own_art: Texture2D
const EDGE: = 16.0
const TOP: = 38.0
const FOOT_Y: = SIZE.y - 8 - 56
const SIDE_W: = 156.0
const LIST_X: = EDGE + SIDE_W + 10.0
const LIST: = Rect2(LIST_X, TOP + 34, SIZE.x - EDGE - LIST_X, FOOT_Y - TOP - 38)
const BAR_W: = 16.0
const ROW_H: = 24.0
const HEAD_H: = 26.0
const SEG_MIN: = 40.0
const HOTKEY_TEXT_W: = 330.0
const WHITE: = Color(1, 1, 1)
const GREY: = Color8(150, 142, 128)
const RED_X: = Color("e54b23")
const RED_PLATE: = Color(0.42, 0.07, 0.05, 0.85)
const QUALITY: = ["Low", "Medium", "High", "Ultra"]
const QUALITY_NOTE: = [
	"The most frames, for older PCs and laptops. No shadows.", 
	"Shadows and smoothed edges, still light on the graphics card.", 
	"Soft shadows and torch shadows. The default.", 
	"Everything at its best. Needs a strong graphics card.", 
]
const PRESET: = ["Preset"]

const KEY_GROUPS: = [
	["Movement", ["forward", "back", "left", "right", "sprint", "walk", "dodge", "jump"]], 
	["Combat", ["attack", "block", "special", "lock_on", "cycle_target", "auto_attack"]], 
	["Camera", ["zoom_in", "zoom_out", "cam_left", "cam_right", "cam_up", "cam_down", "camera_style", "freecam", "hide_ui"]], 
	["Hotbar", ["hotbar", "hotbar_1", "hotbar_2", "hotbar_3", "hotbar_4", "hotbar_5", "hotbar_6", "hotbar_7", "hotbar_8", "hotbar_9", "hotbar_10"]], 
	["Side panel tabs", ["tab_combat", "tab_skills", "tab_quests", "tab_inventory", "tab_equipment", "tab_prayer", "tab_magic", "tab_options"]], 
	["General", ["menu", "chat", "reply", "mouse", "use", "take", "use_take", "home", "map", "ground_items", "mark_tile", "loot_window", "loot_tracker", "bug_report", "inv_setups", "xp_tracker", "bossing_info", "bank_memory", "item_find", "boss_guide", "setup_filter", "setups_back", "setup_sections", "bank_search", "mount", "practice"]], 
	["Challenges and watching", ["yes", "no", "spec_prev", "spec_next", "spec_hide"]], 
	["Minigames and house", ["unstuck", "house_build", "house_snap", "house_grid"]], 
]
const ADMIN_KEYS: = ["fly", "link", "link_add", "link_drop", "link_free", "link_block", "stow_test"]

const KEY_TIPS: = {
	"mark_tile": "Marks or unmarks the tile you aim at.", 
	"freecam": "Fly the camera: W A S D, Shift fast, E up, Q down.", 
	"hide_ui": "Esc, chat or a tab key brings it back.", 
	"cam_left": "Turns the camera with the mouse free too, e.g. over Remote Desktop.", 
	"use": "Talk, trade or use: what the pointer is on, else the nearest.", 
	"take": "Also opens the arena panel.", 
	"use_take": "Interact and Pick up on one key: what the pointer is on, item or not, else the nearest thing.", 
	"reply": "Opens the chat line to whoever last sent you a private message.", 
	"home": "Press twice to leave a run.", 
	"practice": "The dev tools (admins).", 
	"unstuck": "Moves you a few tiles.", 
	"stow_test": "Hip, back; again to draw.", 
	"menu": "Esc opens the menu as well unless another action has it; Menu always keeps a key.", 
}


const KEY_OLD: = {"auto_attack": "Auto-attack the locked target (on / off)", "zoom_in": "Camera zoom in", "zoom_out": "Camera zoom out", 
	"hotbar": "Toggle the hotbar", "tab_options": "Options (Esc menu)", "menu": "Menu, settings and keys", "use": "Talk, trade, use", 
	"take": "Pick up, or open the arena panel", "home": "Home, or leave a run", "no": "Decline it"}

var menu
var is_admin: Callable
var cat: = "graphics"
var search: = ""
var back_shown: = true
var labels: Array = []
var scroll: ScrollContainer
var grid: Control
var CELL: = Vector2(0, 48)
var capture: = ""
var pad_page: = false
var pad_set: = "play"
var capture_note: = ""
var _open: = {}
var _side: Control
var _page: Control
var _search: LineEdit
var _back: Button
var _cat_btn: = {}
var _foot_name: Label
var _foot_tip: Array = []
var _row_lit: = {}
var _cats_cache: = []
var _party_loot_blocked: = false
var lazy: = OS.has_feature("web")
var _unbuilt: Array = []
const LAZY_MARGIN: = 96.0


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "Settings", func(): close(true), FOOT_Y)
	_back = Button.new()
	_back.position = Vector2(9, 7)
	_back.size = Vector2(84, 23)
	_back.focus_mode = Control.FOCUS_NONE
	_back.text = "< Menu"
	Polished.button(_back)
	_back.add_theme_font_override("font", Win.UiFont.get_font("p12"))
	_back.pressed.connect( func():
		close(false)
		back_requested.emit())
	add_child(_back)
	_side = Control.new()
	_side.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_side)
	_search = LineEdit.new()
	_search.position = Vector2(EDGE, TOP + 2)
	_search.size = Vector2(SIDE_W, 26)
	_search.placeholder_text = "Search settings"
	_search.clear_button_enabled = true
	_search.add_theme_font_override("font", Win.UiFont.get_font("p12"))
	_search.add_theme_font_size_override("font_size", 16)
	_search.add_theme_color_override("font_color", WHITE)
	_search.add_theme_color_override("font_placeholder_color", GREY)
	_search.add_theme_color_override("caret_color", Polished.GOLD)
	for st in ["normal", "focus", "read_only"]:
		var b: = Polished.box(false, true)
		b.content_margin_left = 8
		b.content_margin_top = 0
		b.content_margin_bottom = 0
		_search.add_theme_stylebox_override(st, b)
	_search.size = Vector2(SIDE_W, 26)
	_search.text_changed.connect( func(t: String):
		search = t.strip_edges()
		_rebuild())
	add_child(_search)
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_page)
	get_viewport().size_changed.connect( func():
		if visible:
			place(get_viewport_rect().size))


func is_open() -> bool:
	return visible



func open(category: = "", with_back: = true) -> void :
	if category != "":
		cat = category
	back_shown = with_back
	_back.visible = with_back
	capture = ""
	search = ""
	_search.text = ""
	_cats_cache = []
	place(get_viewport_rect().size)
	visible = true
	_rebuild()



func close(all: = true) -> void :
	if not visible:
		return
	capture = ""
	_search.release_focus()
	visible = false
	if all:
		closed.emit()



func place(vp: Vector2) -> void :
	var s: = scale_at(vp)
	scale = Vector2(s, s)
	var pos: Vector2 = preload("res://window_fit.gd").fit(SIZE, vp)["pos"]
	pos.y = clampf((vp.y - SIZE.y * s) * 0.5, 24.0, maxf(24.0, vp.y - SIZE.y * s - 24.0))
	pos.x = clampf(pos.x, 0.0, maxf(0.0, vp.x - SIZE.x * s))
	position = pos.round()




static func scale_at(vp: Vector2) -> float:
	var s: float = preload("res://window_fit.gd").fit(SIZE, vp)["scale"]
	var room: = (vp.y - 48.0) / SIZE.y
	if s > room:
		s = preload("res://ui_scale.gd").whole_down(room)
	return s




func _val(key: String) -> Variant:
	return menu._val(key) if menu != null else null


func _auto_loot_blocked() -> bool:
	return Mods.auto_loot_blocked(menu.main) if menu != null and "main" in menu else false


func _process(_delta: float) -> void :
	if not visible:
		return
	var blocked: = _auto_loot_blocked()
	if blocked != _party_loot_blocked:
		_party_loot_blocked = blocked
		_cats_cache = []
		_rebuild()


func _put(key: String, value: Variant) -> void :
	if key in ["mod_auto_loot", "al_items"] and _auto_loot_blocked():
		return
	if menu != null:
		menu._put(key, value)
	if key == "chat_style":
		_cats_cache = []


func _default(key: String) -> Variant:
	var side = menu.side if menu != null else null
	return side.defaults.get(key) if side != null and "defaults" in side else null




func cats() -> Array:
	if not _cats_cache.is_empty():
		return _cats_cache
	var fps_caps: Array = ["Screen refresh"] + Array(CS.FPS_CAPS.slice(1)).map( func(f): return "Unlimited" if f < 0 else "%d fps" % f)
	var keys: = []
	var placed: = []
	var by_id: = {}
	for a in Binds.all():
		by_id[a[0]] = a
	for g in KEY_GROUPS:
		var rows: = []
		for id in g[1]:
			if by_id.has(id) and not (id == "block" and not Binds.BLOCK_ENABLED):
				rows.append(_key_row(by_id[id]))
			placed.append(id)
		keys.append([g[0], rows])
	var hk: = [{"kind": "hotkeys"}]
	keys.append(["Hotkeys", hk])
	var fixed: = []
	for k in Binds.FIXED:
		fixed.append({"kind": "fixed", "key": "fixed:" + str(k[0]), "name": str(k[1]), "value": str(k[0]), "tip": "Esc also opens the menu, unless another action has it." if str(k[0]) == "Esc" else ""})
	keys.append(["Fixed keys", fixed])
	var other: = []
	for a in Binds.all():
		if not a[0] in placed and not a[0] in ADMIN_KEYS:
			other.append(_key_row(a))
	if not other.is_empty():
		keys.append(["Other keys", other])
	if is_admin.is_valid() and bool(is_admin.call()):
		var admin: = []
		for id in ADMIN_KEYS:
			if by_id.has(id):
				admin.append(_key_row(by_id[id]))
		keys.append(["Admin", admin])
	var plugins: = []
	var list: Array = Mods.LIST.duplicate()
	list.sort_custom( func(x, y): return str(x[1]).naturalnocasecmp_to(str(y[1])) < 0)
	for m in list:
		if m[0] == "mod_auto_loot" and _auto_loot_blocked():
			plugins.append({"kind": "fixed", "key": m[0], "name": m[1], "value": "Unavailable", "tip": "Auto-loot is unavailable in the Falador Party Room. Pick up balloon drops by hand."})
		else:
			plugins.append({"kind": "plugin", "key": m[0], "name": m[1], "tip": m[2], "kids": _plugin_rows(m[0])})
	_cats_cache = [
		["graphics", "Graphics", "options_icons_22", "Quality, screen and detail", [
			["Quality", [{"kind": "quality", "key": "gq", "name": "Quality preset", "tip": "Pick a preset. The detail settings follow it unless you change one."}, 
				{"kind": "preset_table"}, {"kind": "preset_only"}]], 
			["Screen", [
				_t("fullscreen", "Fullscreen"), 
				_y("fps_cap", "Frame rate limit", fps_caps, "A limit keeps a laptop cooler and quieter: the game stops drawing frames you would not see. Unlimited turns v-sync off (screen tearing is possible)."), 
				_y("g_scale", "Render scale", RQ.scale_choices().map( func(x): return "%d %%" % int(round(x * 100.0))), "Draws the world smaller and sharpens it up to the window (the interface stays crisp): the biggest saving for a weak graphics card."), 
				{"kind": "api", "key": "api", "name": "Graphics API", "tip": "What the game draws with. Vulkan is the default and the fastest; DirectX 12 is the other choice if Vulkan gives trouble. Changing it needs the game to start again."}, 
				{"kind": "rthread", "key": "rthread", "name": "Render thread (experimental)", "tip": "Draws the game on its own CPU thread: often many more frames per second (about 60% more in Lumbridge on one PC). It is on at first, but it is experimental: two unexpected exits in a row turn it off. Changing it needs the game to start again."}, 
				_s("bright", "Brightness")] + ([_t("crash_send", "Send crash reports", "If the game ever closes by itself, the next login sends the team the crash details so it can be fixed: what Windows recorded, the game's version, graphics card, settings and last log lines.")] if OS.get_name() == "Windows" else [])], 
			["Detail", [
				_y("g_aa", "Smooth edges", PRESET + ["Off", "SMAA", "MSAA 2x", "MSAA 4x", "MSAA 8x"]), 
				_y("g_shadow", "Shadows", PRESET + ["Off", "Low", "Medium", "High", "Ultra"]), 
				_y("g_ao", "Ambient shading", PRESET + ["Off", "On"]), 
				_y("g_bloom", "Bloom", PRESET + ["Off", "On"]), 
				_y("g_haze", "Distance haze", ["On", "Off"]), 
				_y("g_mist", "Ground mist", ["On", "Off"], "The low mist that lies on the ground in fog and rain, and at dawn and dusk."), 
				_y("g_veg", "Grass and plants", PRESET + ["Off", "Low", "Medium", "High"]), 
				_y("g_trees", "Detailed trees", PRESET + ["Off", "On"], "Draws the plain trees near you with real branches and leaves. Costs some frames in a forest."), 
				_y("g_water", "Water", PRESET + ["Classic", "Stylised", "High"]), 
				_y("g_view", "View distance", PRESET + RQ.VIEW_CHOICES.map( func(t): return "%d tiles" % int(t))), 
				_t("enhanced_fx", "Enhanced Effects", "New attack effects at bosses that have them (Nex): the floor cracks open, spells break up into spikes, soft light. Off: the plain marks and the classic spell graphics, a little lighter on the graphics card.")]], 
			["World", [
				_t("weather_auto", "Auto weather", "Mostly sunny, and about every half hour the clouds come over and it rains for a few minutes. Everyone sees the same sky. Picking a weather turns it off."), 
				_y("atmos", "Weather", ["Clear day", "Overcast", "Sunset", "Foggy", "Rain", "Night", "Dusk", "Snow", "Night snow", "Dawn"], "", "", "weather_auto"), 
				_t("weather_fx", "Falling rain and snow", "Draws the rain and snowflakes falling around you. Off saves frames on a weak phone or graphics card; the sky, the wet and the snow on the ground stay."), 
				_c("roofs", "Roofs", ["Auto", "Always hide", "Always show"])]], 
		]], 
		["interface", "Interface", "options_icons_25", "Size, layout and what is on screen", [
			["Size", [
				_c("hud_size", "UI size", ["Tiny", "Small", "Medium", "Large"], "How big the whole interface is. Each size takes the same share of the screen at every resolution."), 
				_c("text_size", "Text size", ["Normal", "Large"]), 
				_t("smooth_text", "Smooth text", "Off: text and icons are drawn with hard, crisp pixels. On: their strokes are evened out at sizes between whole steps, a little softer.", "Pixel AA")]], 
			["Layout", [
				_c("sidebar_layout", "Side panel tabs", ["Bottom row", "Top and bottom"], "", "Inventory tabs, Layout"), 
				_t("hide_closed_tabs", "Hide closed tabs", "Hides the side panel's tab stones while no tab is open. The tab keys open them again."), 
				_c("cursor", "Mouse cursor", ["Golden", "System"])]], 
			["On screen", [
				_lo(_s("ui_opacity", "Interface opacity", "How solid the side panel, tabs, minimap and orbs, hotbar, XP globes and the chat buttons are. Lower it to dim the fixed parts of the screen (OLED screens). Windows you open stay solid."), 0.2), 
				_t("fps", "Show FPS")] + ([_t("frame_stats", "Show frame stats", "With Show FPS: GPU and CPU time, draws and memory beside it.")] if OS.has_feature("android") else []) + [
				_t("key_hints", "Show key hints"), 
				_t("hotbar", "Show hotbar", "Ten slots on the keys 1 to 0: drag an item from the inventory onto one, then press its key to use it. Right click a slot to empty it. Empty slots stay hidden until you drag something.", "Hotbar"), 
	_c("hotbar_layout", "Hotbar layout", ["Horizontal", "Vertical", "Custom"], "Horizontal: one row. Vertical: one column. Custom: pick the columns and rows below."), 
	_c("hotbar_cols", "Columns", ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"], "Hotbar columns. Custom layout only."), 
	_c("hotbar_rows", "Rows", ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"], "Hotbar rows. Custom layout only. The bar shows only columns x rows slots (the first ones)."), 
				_t("crosshair", "Crosshair", "", "Show crosshair"), 
				_t("aim_hints", "Target hints", "A faint glow on what you can target, and the Tab prompt."), 
				_c("target_mode", "Target health", ["Target frame", "Overhead bars", "Off"], "", "Target health display"), 
				_c("hp_bar_style", "Health bar style", ["Skull Slayer", "OSRS"], "The bars over npcs. Skull Slayer: the framed bar with its number. OSRS: the game's plain green and red bar."), 
				_c("npc_levels", "NPC levels", ["Stronger only", "All"], "The level over an npc's head. Stronger only: npcs above your combat level. All: every npc you can fight."), 
				_t("npc_timers", "NPC attack timers"), 
					_t("tb_party", "Party Room drop countdown", "A line in the Timers & Buffs list with the time left until a called Falador Party Room drop starts. Needs the Timers & Buffs mod on."), 
					_t("tb_worldboss", "World boss countdown", "A line in the Timers & Buffs list with the time left until the next world boss spawns. Needs the Timers & Buffs mod on."), 
				_t("tb_pktourney", "PK tournament countdown", "A line in the Timers & Buffs list with the time left until the next PK tournament's sign-ups open, then until it starts. Needs the Timers & Buffs mod on.")]], 
			["Names", [
				_c("tag_mode", "Player name tags", ["All", "Mouse over", "Off"], "The names and levels over other players. They also shrink the further away a player is. Duels and free for alls always show them.", "Name tags"), 
				_s("tag_size", "Name tag size"), 
				_t("hub_names", "Bastion name plates", "The names over the Bastion's shopkeepers, Slayer masters, clerks, the altar and the pool.")]], 
			["Chat", [
				_c("chat_style", "Interface style", ["Classic", "Smoked glass", "Ember parchment"], "The look of the chat box, side panels and windows. Classic: the parchment. Smoked glass: a dark see-through panel. Ember parchment: the parchment darkened and see-through. The see-through two show the Bastion's tree faintly.", "Chat box"), 
				_s("chat_bg", "Chat background", "How solid the Smoked glass and Ember parchment backgrounds are: 0% clear, 100% solid. The Classic parchment stays solid."), 
				_t("mod_emojis", "Emojis", "Text faces such as :) <3 and :skull: in chat become small pictures. The Emojis plugin's switch."), 
				_t("chat_tips", "Gameplay tips", "A short tip in chat every 10 minutes played, about a command or feature you may not know."), 
				_t("clog_chat", "Collection log chat line", "Says \"New item collected: ...\" in the chat box when an item goes into your Collection log for the first time."), 
				_t("clog_popup", "Collection log popup", "Shows the new item's picture on screen when it goes into your Collection log for the first time."), 
				_t("mod_chat_commands", "Chat commands", "Answers to !kc, !lvl, !price and the other ! commands in public chat. Which ones: Plugins > Chat Commands.")]], 
			["Chat colours (%s)" % ("Classic" if _chat_look() == "box" else "Smoked glass and Ember"), _chat_colour_rows()], 
			["Chat FX", [
				_c("chat_rank_fx", "Chat window Rank FX", ["On", "Basic", "Off"], "Supporter and Founder names and titles in chat and every window. On: their animated effects. Basic: the badge and the name in the rank's colour, still. Off: the badge, the name in the normal colour."), 
				_c("tag_rank_fx", "Overhead Name Rank FX", ["On", "Basic", "Off"], "The names over players' heads. On: the rank's animated effect. Basic: the badge and the name in the rank's colour, still. Off: the badge, the name in the normal colour.")]], 
			["Warnings", [
				_t("alch_warn", "High alchemy warning", "Asks before a High or Low Level Alchemy on an untradeable item or one worth the amount below or more. Off: the spell is cast straight away.", "Alchemy warning"), 
				{"kind": "num", "key": "alch_warn_gp", "name": "Warn from (coins)", "tip": "The Grand Exchange value an item needs for the alchemy warning to ask first. OSRS's own: 20,000.", "len": 10}, 
				_t("drop_warn", "Item drop warning", "Asks before you drop an item (right-click, Shift-click or drag) that is untradeable or whose whole stack is worth more than the amount below. Off: it drops straight away.", "Drop warning"), 
				{"kind": "num", "key": "drop_warn_gp", "name": "Item value above (coins)", "tip": "The drop warning asks when the whole stack you drop, of any item, has a Grand Exchange value above this many coins.", "len": 10}]], 
		]], 
		["camera", "Camera", "options_icons_33", "View, mouse and the lock-on camera", [
			["View", [
				_t("first_person", "Enable first person", "Zoom fully in to enter first person. Off disables first person, including the camera style and cycle key."), 
				_c("camera_style", "Camera style", ["Classic", "Over the shoulder", "First person"], "Look down to see your body and equipped weapons.", "Camera view"), 
				_s("camera_offset", "Shoulder offset", "Over the shoulder only: 0% centres the camera; 100% moves it furthest to the side."), 
				_s("fov", "Field of view"), 
				_t("cam_collision", "Pull in at walls", "", "Camera pulls in at walls"), 
				_s("shake", "Screen shake", "How hard the camera shakes on hits, spells and bosses. 0% turns every camera shake off.")]], 
			["Mouse", [
				_t("middle_mouse_camera", "Right Click Camera", "Hold right mouse for 50 ms, then move it to rotate. A quick right-click keeps its bound action, if any. Attack clicks keep the cursor free."), 
				_s("sens", "Camera sensitivity")]], 
			["Loot window", [
				_t("loot_popup", "Pop up near loot", "The Loot window comes up by itself when you walk up to loot. It leaves your mouse and camera alone: press the mouse key to click it, or the Loot window key to take it over."), 
				_t("loot_hold", "Hold key to keep it open", "On: the Loot window is open for as long as you hold its key. Off: one press opens it, the next closes it, and it closes itself after 20 seconds. The key is set in Keybinds.")]], 
			["Lock-on camera", [_s("lock_cam", "Follow the locked target", "How closely the camera turns to keep your locked target in view.", "Camera tracking")]], 
		]], 
		["combat", "Combat", "options_icons_9", "Lock-on, attacking and feedback", [
			["Lock-on", [
				_c("lock_mode", "Lock-on mode", ["Off", "Manual", "On hit"], "Off: no lock at all. Manual: %s locks on and %s switches target. On hit: the same keys, and your own hit locks on to the enemy you aimed at." % [Binds.key_name("lock_on"), Binds.key_name("cycle_target")], "Lock-on"), 
				_t("lock_nearest", "Auto-switch target", "While locked on, the lock moves to the closest living enemy in lock-on range when your target dies or leaves range, or when you walk clearly closer to another enemy.", "Switch to closest enemy"), 
				_c("lock_priority", "Wilderness lock-on", ["Players first", "NPCs first"], "In the Wilderness: Players first locks on to a player you can attack before any NPC, bosses included, and Auto-switch target moves to them. NPCs first keeps the usual order.", "Lock-on priority in the Wilderness"), 
				_t("lock_face", "Face the target while locked on")]], 
			["Attacking", [
				_t("hold_fire", "Hold click to keep firing", "Ranged weapons keep firing while the attack button is held.", "Hold click to keep firing ranged weapons"), 
				_t("auto_retaliate", "Auto retaliate", "The same switch as the Combat tab's Auto Retaliate button.")]], 
			["Feedback", [
				_t("hit_flash", "Hit flash"), 
				_s("warn_open", "Ground warnings", "", "Attack warnings on the ground"), 
				_s("warn_cave", "Ground warnings in the Fight Cave", "", "Attack warnings in the fight cave")]], 
		]], 
		["audio", "Audio", "options_icons_58", "Volume and music", [
			["Volume", [
				_t("mute_all", "Mute everything"), 
				_s("master", "Main volume", "", "Master volume"), 
				_s("sfx", "Sound effects"), 
				_s("ambience", "Ambience", "Water, the sea, rain and thunder: the background sounds, on top of Sound effects.", "Area sounds"), 
				_s("music", "Music")]], 
			["Music", [_t("music_mute", "Mute music"), _t("music_auto", "Music follows where you are")]], 
		]], 
		["cosmetics", "Cosmetics", COSMETICS_ICON, "Your wings, and what you see on others", [
			["My looks", [
				_t("hide_wings", "Hide my wings when not flying", "Nobody sees your wings until you jump off the Bastion.")]], 
			["Other players", [
				_t("cos_all", "Show other players' cosmetics", "Off: everyone else looks plain OSRS: no store looks, skins, wings, pets, teleport looks or rank colours. Your own always show.")]], 
			["Show on other players", [
				_t("cos_gear", "Gear looks", "Outfits from the Cosmetics tab. Off: the gear they really wear, with its stance and swings."), 
				_t("cos_skins", "Weapon and armour skins", "Off: the plain item, with no glow, flames or sparkles."), 
				_t("cos_hair", "Hairstyles and hair effects", "Off: the hair they picked at the Makeover Mage."), 
				_t("cos_eyes", "Eye colours"), 
				_t("cos_glow", "Weapon glows and auras"), 
				_t("cos_wings", "Wings", "Gliding over the Bastion they still show the plain glider."), 
				_t("cos_pets", "Store pets", "Pets from the Cosmetics Store, following and as orbs. Pets from bosses and skilling still show."), 
				_t("cos_tele", "Teleport looks", "Off: the standard teleport spell instead of a store teleport."), 
				_t("cos_ranks", "Supporter ranks and titles", "Rank badges, name colours, name effects and titles over heads and in chat. Staff crowns still show.")]], 
		]], 
		["keybinds", "Keybinds", "options_icons_32", "Click a key, then press a new key or mouse button", keys], 
		["plugins", "Plugins", "options_icons_51", "RuneLite-style extras", [["Plugins", plugins]]], 
	]
	if OS.get_name() != "Windows" or OS.has_feature("web"):
		for section in _cats_cache[0][4]:
			section[1] = section[1].filter( func(r): return r.get("kind") not in ["api", "rthread"])
	if OS.has_feature("web"):
		_web_rows(_cats_cache[0][4])
	return _cats_cache



func _web_rows(sections: Array) -> void :
	for sec in sections:
		var rows: Array = sec[1]
		for i in range(rows.size() - 1, -1, -1):
			var key: = str(rows[i].get("key", ""))
			if key in ["g_ao", "g_mist"]:
				rows.remove_at(i)
			elif key == "g_aa":

				rows[i] = _y("g_aa", "Smooth edges", PRESET + ["Off", "MSAA 2x"], "Preset: off on Low, edge smoothing on Medium and High. MSAA uses more graphics power.")
			elif key == "g_scale":
				rows.insert(i + 1, _t("g_hidpi", "Sharp 3D on high-DPI screens", "Off: on a high-DPI screen (a laptop at 150 %) the world uses the browser's pixels: far less work for the graphics card. On: every screen pixel."))


func _t(key: String, name: String, tip: = "", old: = "") -> Dictionary:
	return {"kind": "toggle", "key": key, "name": name, "tip": tip, "old": old}


func _c(key: String, name: String, opts: Array, tip: = "", old: = "") -> Dictionary:
	return {"kind": "choice", "key": key, "name": name, "opts": opts, "tip": tip, "old": old}


func _y(key: String, name: String, opts: Array, tip: = "", old: = "", auto: = "") -> Dictionary:
	return {"kind": "cycle", "key": key, "name": name, "opts": opts, "tip": tip, "old": old, "auto": auto}


func _s(key: String, name: String, tip: = "", old: = "") -> Dictionary:
	return {"kind": "slider", "key": key, "name": name, "tip": tip, "old": old}



func _chat_look() -> String:
	return "box" if int(_val("chat_style") if _val("chat_style") != null else 0) == 0 else "see"



func _chat_colour_rows() -> Array:
	var look: = _chat_look()
	var rows: = []
	for kind in ChatColours.KINDS:
		rows.append({"kind": "colour", "key": ChatColours.key(look, kind), "name": ChatColours.NAMES[kind], "colours": ChatColours.LISTS[look], 
			"tip": "The colour of these lines in the chat box%s. The Classic style and the see-through styles each keep their own." % ("" if look == "box" else " and over the game")})
	rows.append({"kind": "button", "key": "chat_ink_reset", "name": "Standard chat colours", "text": "Reset", "tip": "Puts the colours above back to the game's own.", 
		"keys": ChatColours.defaults().keys(), "do": func():
			for kind in ChatColours.KINDS:
				_put(ChatColours.key(look, kind), ChatColours.DEFAULTS[look][kind])
			_refresh()})
	return rows



func _lo(row: Dictionary, lo: float) -> Dictionary:
	row["lo"] = lo
	return row


func _key_row(a: Array) -> Dictionary:
	return {"kind": "key", "key": "bind:" + str(a[0]), "act": str(a[0]), "name": str(a[1]), "def": int(a[2]), "tip": KEY_TIPS.get(a[0], ""), "old": KEY_OLD.get(a[0], "")}



func _plugin_rows(key: String) -> Array:
	var rows: = []
	if key == "mod_loot_tracker":
		rows.append({"kind": "button", "key": "lt_open", "name": "The Loot Tracker window", "text": "Open", "tip": "The list of what your kills and rewards were worth."})
	for m in Mods.page(key):
		var name: = str(m[2]).strip_edges()
		var r: Dictionary
		match str(m[0]):
			"button":
				r = {"kind": "button", "key": m[1], "name": name, "text": "Open", "tip": m[3]}
			"check":
				r = _t(m[1], name, m[3])
			"choice":
				r = _c(m[1], name, m[4], m[3]) if (m[4] as Array).size() <= 2 else _y(m[1], name, m[4], m[3])
			"num":
				r = {"kind": "num", "key": m[1], "name": name, "tip": m[3]}
			"col":
				r = {"kind": "colour", "key": m[1], "name": name, "tip": m[3]}
			_:
				r = {"kind": "text", "key": m[1], "name": name, "tip": m[3]}
		r["deep"] = str(m[2]).begins_with("  ")
		rows.append(r)
	return rows



func items_of(c: Array) -> Array:
	var out: = []
	for sec in c[4]:
		if c[0] != "plugins":
			out.append({"head": sec[0]})
		for r in sec[1]:
			out.append({"row": r})
			if r.get("kind") == "plugin" and _open.get(r["key"], false):
				for k in r["kids"]:
					out.append({"row": k.merged({"parent": r["key"]})})
	return out


func _search_items() -> Array:
	var words: = search.to_lower().split(" ", false)
	var out: = []
	for c in cats():
		for sec in c[4]:
			var where: String = "%s > %s" % [c[1], sec[0]] if c[0] != "plugins" else str(c[1])
			var first: = true
			for r0 in sec[1]:
				var group: Array = [r0] + (r0.get("kids", []) as Array).map( func(k): return k.merged({"parent": r0["key"]}))
				for r in group:
					if r.get("name", "") == "" and r.get("kind") != "hotkeys":
						continue
					var hay: = " ".join([r.get("name", ""), r.get("old", ""), r.get("tip", ""), sec[0], c[1]]).to_lower()
					var key_label: = _key_label(r)
					var all: = true
					for w in words:
						all = all and (hay.contains(w) or (key_label != "" and (key_label == search.to_lower() or w in key_label.split(" "))))
					if all:
						if first:
							out.append({"head": where})
							first = false
						out.append({"row": r})
	return out



func _key_label(r: Dictionary) -> String:
	match r.get("kind"):
		"key":
			var c: = Binds.code(r["act"])
			return Binds.label(c).to_lower() if c != 0 else ""
		"fixed":
			return str(r["value"]).to_lower()
		"hotkeys":
			var hk = menu.hotkeys if menu != null else null
			return " ".join(hk.bindings.map( func(b): return hk.key_name(int(b["key"]))) if hk != null else []).to_lower()
	return ""


func count_of(c: Array) -> int:
	var n: = 0
	for sec in c[4]:
		for r in sec[1]:
			if r.get("name", "") != "" and r.get("kind") != "fixed":
				n += 1
	return n


func _cat(id: String) -> Array:
	for c in cats():
		if c[0] == id:
			return c
	return cats()[0]




func _rebuild() -> void :
	var keep: = scroll.scroll_vertical if scroll != null and is_instance_valid(scroll) else 0
	labels.clear()
	_row_lit.clear()
	for parent in [_side, _page]:
		for ch in parent.get_children():
			parent.remove_child(ch)
			ch.queue_free()
	_build_side()
	var c: = _cat(cat)
	var items: Array
	if search != "":
		items = _search_items()
		var n: = items.filter( func(i): return i.has("row")).size()
		_label(_page, ("%d settings match \"%s\"" % [n, search]) if n > 0 else "Nothing matches \"%s\"" % search, Rect2(LIST_X + 2, TOP + 4, LIST.size.x - 4, 22), Polished.GOLD, "b12")
	else:
		var head_w: = LIST.size.x - 4
		if c[0] == "keybinds":
			head_w -= _pad_switch() + 8
			if pad_page:
				c = pad_cat()
		items = items_of(c)
		_label(_page, c[1], Rect2(LIST_X + 2, TOP + 2, head_w, 16), Polished.GOLD, "b12")
		_label(_page, c[3], Rect2(LIST_X + 2, TOP + 17, head_w, 13), GREY, "p11")
	_build_list(items)
	if keep > 0:
		scroll.scroll_vertical = keep
		scroll.sort_children.connect( func(): scroll.scroll_vertical = keep, CONNECT_ONE_SHOT)
	_build_footer(c)



func _pad_switch() -> float:
	var sw: = 92.0
	var sx: = LIST.end.x - 2 * sw - 2
	for i in 2:
		var b: = _plate(_page, Rect2(sx + i * (sw + 2), TOP + 6, sw, 22), false, pad_page == (i == 1))
		b.text = ["Keyboard", "Controller"][i]
		_small_font(b)
		b.set_meta("pad_switch", i)
		var want: = i == 1
		b.pressed.connect( func():
			pad_page = want
			capture = ""
			capture_note = ""
			if scroll != null:
				scroll.scroll_vertical = 0
			_rebuild())
	return 2 * sw + 2



func pad_cat() -> Array:
	var speed: = func(row: Dictionary) -> Dictionary:
		row["pct"] = 200.0
		row["lo"] = 0.05
		return row
	return ["keybinds", "Keybinds", "options_icons_32", "Click a button, or its box, to choose what it does", [
		["Pad layout", [{"kind": "pad", "key": "pad_layout", "name": ""}]], 
		["Sticks", [
			_s("pad_dead", "Stick dead zone", "How far a stick moves before it counts. Raise it if you drift while not touching the stick."), 
			_lo(_s("pad_trig", "Trigger press point", "How far LT and RT go down before they count as pressed."), 0.1)]], 
		["Camera", [
			speed.call(_s("pad_camx", "Turn speed, left and right", "How fast the right stick turns the camera sideways.")), 
			speed.call(_s("pad_camy", "Turn speed, up and down", "How fast the right stick tilts the camera.")), 
			_t("pad_inv", "Invert up and down", "Push up to look down, as in a flight game."), 
			_c("pad_curve", "Stick response", ["Linear", "Curved"], "Curved: small pushes turn slowly for aiming, a full push turns fast.")]], 
		["Pointer in menus", [
			speed.call(_s("pad_ptr", "Pointer speed", "How fast the right stick moves the pointer in windows.")), 
			_t("pad_auto", "Swap sets when a window opens", "Opening a window switches to the In menus set; closing it goes back. View swaps by hand either way.")]], 
		["Buttons", [
			_c("pad_lock", "Lock on", ["Hold", "Toggle"], "Hold: locked while the button is down. Toggle: one press locks, the next lets go."), 
			_c("pad_sprint", "Sprint", ["Click stick", "Hold stick"], "Click stick: one click sprints until you stop walking. Hold stick: sprint while it is held in."), 
			_c("pad_prompts", "Button pictures", ["Auto", "Xbox", "PlayStation", "Nintendo"], "The names shown on this page and the hotbar. Auto follows the pad in use.")]], 
		["Feedback", [
			_t("pad_rumble", "Vibration", "The pad rumbles on hits you take and on your special attacks."), 
			_s("pad_rumble_s", "Vibration strength")]], 
	]]



func pad_pressed(slot: String) -> void :
	var from: = capture.trim_prefix("pad:")
	capture = ""
	capture_note = ""
	if from != "" and slot != from:
		if PadBinds.is_fixed(pad_set, slot) or (slot in PadBinds.STICKS) != (from in PadBinds.STICKS):
			capture_note = "%s stays as it is." % PadBinds.slot_name(slot, PadPage.style(self))
		else:
			PadBinds.swap(pad_set, from, slot)
	_refresh()


func _build_side() -> void :
	_cat_btn.clear()
	var i: = 0
	for c in cats():
		var r: = Rect2(EDGE, TOP + 36 + i * 42, SIDE_W, 38)
		var sel: bool = search == "" and c[0] == cat
		var b: = _plate(_side, r, false, sel)
		b.set_meta("cat", c[0])
		var id: String = c[0]
		b.pressed.connect( func():
			cat = id
			search = ""
			_search.text = ""
			_search.release_focus()
			if scroll != null:
				scroll.scroll_vertical = 0
			_rebuild())
		_cat_btn[id] = b
		_icon(b, _cat_picture(c[2]), Rect2(7, 6, 26, 26))
		_label(b, c[1], Rect2(40, 3, SIDE_W - 46, 16), Polished.GOLD if sel else Polished.ORANGE, "b12")
		var n: = count_of(c)
		_label(b, ("%d plugins" if id == "plugins" else "%d settings") % n, Rect2(40, 19, SIDE_W - 46, 14), GREY, "p11")
		i += 1



func _cat_picture(icon: String) -> Texture2D:
	if not icon.begins_with("res://"):
		return Win.sprite(icon)
	if _own_art == null:
		_own_art = ImageTexture.create_from_image(Image.load_from_file(preload("res://asset_path.gd").of(icon)))
	return _own_art


func _build_list(items: Array) -> void :
	var heights: = items.map( func(it): return HEAD_H if it.has("head") else _row_h(it["row"]))
	var total: = 4.0
	for h in heights:
		total += h
	var long: = total > LIST.size.y
	var w: = LIST.size.x - (BAR_W + 4 if long else 0.0)
	scroll = ScrollContainer.new()
	scroll.position = LIST.position
	scroll.size = Vector2(w, LIST.size.y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_page.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.custom_minimum_size = Vector2(w, total)
	scroll.add_child(grid)
	if long:
		var bar = preload("res://bank_ui.gd").Bar.new()
		bar.ui = self
		bar.position = Vector2(LIST.end.x - BAR_W, LIST.position.y)
		bar.size = Vector2(BAR_W, LIST.size.y)
		_page.add_child(bar)
	var y: = 0.0
	_unbuilt = []
	if lazy:
		for i in items.size():
			_unbuilt.append([items[i], y, heights[i], i])
			y += heights[i]
		_build_rows(scroll, w)
		scroll.get_v_scroll_bar().value_changed.connect( func(_v): _build_rows(scroll, w))
		return
	for i in items.size():
		var it: Dictionary = items[i]
		if it.has("head"):
			_head(it["head"], y, w)
		else:
			_row(it["row"], y, w, heights[i], i)
		y += heights[i]




func _build_rows(of: ScrollContainer, w: float) -> void :
	if of != scroll or not is_instance_valid(of):
		return
	var top: = float(of.scroll_vertical) - LAZY_MARGIN
	var bottom: = float(of.scroll_vertical) + LIST.size.y + LAZY_MARGIN
	var left: = []
	for u in _unbuilt:
		if u[1] + u[2] < top or u[1] > bottom:
			left.append(u)
		elif u[0].has("head"):
			_head(u[0]["head"], u[1], w)
		else:
			_row(u[0]["row"], u[1], w, u[2], u[3])
	_unbuilt = left


func _row_h(r: Dictionary) -> float:
	match r.get("kind"):
		"text", "num":
			return 34.0
		"quality":
			return 30.0
		"preset_table":
			return 16.0 * _quality_rows().size() + 4.0
		"preset_only":
			return 0.0 if _preset_overrides() == 0 else 26.0
		"api":
			return ROW_H + (24.0 if _api_note() != "" else 0.0)
		"rthread":
			return ROW_H + (24.0 if _thread_note() != "" else 0.0)
		"pad":
			return PadPage.HEIGHT
		"hotkeys":
			var hk = menu.hotkeys if menu != null else null
			if hk == null or hk.bindings.is_empty():
				return 20.0
			var total: = 0.0
			for bd in hk.bindings:
				total += _hotkey_h(hk.describe(bd))
			return total
	return ROW_H


func _head(text: String, y: float, w: float) -> void :
	var strip: = ColorRect.new()
	strip.color = Color(0, 0, 0, 0.38)
	strip.position = Vector2(0, y + 3)
	strip.size = Vector2(w, 21)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(strip)
	var edge: = ColorRect.new()
	edge.color = Color(0.83, 0.68, 0.25, 0.55)
	edge.position = Vector2(0, y + 3)
	edge.size = Vector2(2, 21)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(edge)
	_label(grid, text, Rect2(10, y + 3, w - 20, 21), Polished.GOLD, "b12")



func _row(r: Dictionary, y: float, w: float, h: float, index: int) -> void :
	var kind: String = r.get("kind", "")
	if h <= 0.0:
		return
	var box: = Control.new()
	box.position = Vector2(0, y)
	box.size = Vector2(w, h)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.set_meta("row", r.get("key", kind))
	grid.add_child(box)
	var lit: = ColorRect.new()
	lit.color = Color(1, 1, 1, 0.05)
	lit.size = box.size
	lit.visible = false
	lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lit)
	_row_lit[index] = lit
	box.mouse_entered.connect( func(): _hover(r, index))
	if kind == "preset_table":
		var q: = _quality()
		var ty: = 2.0
		for line in _quality_rows():
			_label(box, str(line[0]), Rect2(30, ty, 150, 16), Polished.ORANGE, "p11")
			_label(box, str(line[1][q]), Rect2(186, ty, 120, 16), WHITE, "p11")
			ty += 16.0
		return
	if kind == "hotkeys":
		_hotkey_rows(box, w)
		return
	if kind == "pad":
		var pad: = PadPage.new()
		box.add_child(pad)
		pad.setup(self, w)
		return
	var indent: = 22.0 if r.has("parent") else 0.0
	indent += 12.0 if r.get("deep", false) else 0.0
	var cw: = _ctl_w(r)
	var lx: = 8.0 + indent
	if kind == "plugin":
		_checkbox(box, Vector2(lx, (h - 16) / 2.0), bool(_val(r["key"])), func():
			_put(r["key"], not bool(_val(r["key"])))
			_refresh())
		lx += 24.0
	elif _changed(r):
		var pip: = ColorRect.new()
		pip.color = Polished.GOLD
		pip.position = Vector2(2 + indent, minf(h, ROW_H) / 2.0 - 2)
		pip.size = Vector2(3, 4)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pip)
	var title: String = r.get("name", "")
	if kind == "preset_only":
		title = "%d detail settings differ from this preset." % _preset_overrides()
	_label(box, title, Rect2(lx, 0, w - cw - 10 - lx - 8, (h if kind in ["text", "num"] else minf(h, ROW_H))), GREY if kind == "fixed" else Polished.ORANGE, "p12")
	_control(box, r, Vector2(w - cw - 6, 0), minf(h, ROW_H))
	if kind == "api" and _api_note() != "":
		var note: = _api_note()
		_label(box, note, Rect2(lx, ROW_H, w - lx - 96, 22), Polished.GOLD if not note.contains("did not start") else GREY, "p11")
		if not note.contains("did not start"):
			var go: = _plate(box, Rect2(w - 6 - 84, ROW_H, 84, 22))
			go.text = "Restart now"
			_small_font(go)
			go.pressed.connect( func():
				RP.choose(RP.wanted())
				if RP.relaunch(RP.wanted()):
					get_tree().quit())
	if kind == "rthread" and _thread_note() != "":
		_label(box, _thread_note(), Rect2(lx, ROW_H, w - lx - 96, 22), Polished.GOLD, "p11")
		if RP.thread_wanted() == RP.thread_running() or RP.running() == "opengl3":
			return
		var go2: = _plate(box, Rect2(w - 6 - 84, ROW_H, 84, 22))
		go2.text = "Restart now"
		_small_font(go2)
		go2.pressed.connect( func():
			if RP.relaunch_thread(RP.thread_wanted()):
				get_tree().quit())


func _ctl_w(r: Dictionary) -> float:
	match r.get("kind"):
		"toggle", "rthread":
			return SEG_MIN * 2 + 2
		"choice":
			var w: = -2.0
			for o in r["opts"]:
				w += _seg_w(str(o)) + 2
			return w
		"api":
			var w2: = -2.0
			for d in RP.CHOICES:
				w2 += _seg_w(RP.name_of(d)) + 2
			return w2
		"cycle":
			return 22 + 2 + _cycle_mid(r) + 2 + 22
		"slider":
			return 164.0
		"key":
			return 240.0
		"fixed":
			return 134.0
		"quality":
			return (3 if OS.has_feature("web") else 4) * 64 - 2
		"text":
			return 200.0
		"num":
			return 54.0 if int(r.get("len", 4)) <= 4 else 104.0
		"colour":
			return 22 + 2 + 96 + 2 + 22
		"plugin":
			return 78.0 if not (r["kids"] as Array).is_empty() else 0.0
		"button":
			return 84.0
		"preset_only":
			return 140.0
	return 0.0


func _seg_w(text: String) -> float:
	return maxf(SEG_MIN, _text_w(text, "p12") + 14)


func _cycle_mid(r: Dictionary) -> float:
	var w: = 106.0
	for o in r["opts"]:
		w = maxf(w, _text_w(str(o), "p12") + 14)
	return w


func _text_w(text: String, font: String) -> float:
	return Win.UiFont.get_font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x



static func _next_option(key: String, current: int, step: int, count: int) -> int:
	if key == "g_scale":
		var scales: = RQ.scale_choices()
		var pct: = roundi(float(scales[current]) * 100)

		var target: = pct + step * 5 if pct % 5 == 0 else (65 if step < 0 else 70)
		var idx: = scales.find(target / 100.0)
		return current if idx < 0 else idx
	if key == "atmos":
		return posmod(current + step, count)
	return clampi(current + step, 0, count - 1)



func _control(box: Control, r: Dictionary, at: Vector2, h: float) -> void :
	var key: String = r.get("key", "")
	var cy: = at.y + (h - 22) / 2.0
	match r.get("kind"):
		"toggle":
			var on: = bool(_val(key)) if _val(key) != null else false
			for i in 2:
				var seg: = _plate(box, Rect2(at.x + i * (SEG_MIN + 2), cy, SEG_MIN, 22), false, on == (i == 0))
				seg.text = ["On", "Off"][i]
				_small_font(seg)
				var want: = i == 0
				seg.pressed.connect( func():
					_put(key, want)
					_refresh())
		"choice":
			var cur: = int(_val(key)) if _val(key) != null else 0
			var x: = at.x
			for i in r["opts"].size():
				var sw: = _seg_w(str(r["opts"][i]))
				var seg: = _plate(box, Rect2(x, cy, sw, 22), false, cur == i)
				seg.text = str(r["opts"][i])
				_small_font(seg)
				var idx: int = i
				seg.pressed.connect( func():
					_put(key, idx)
					_refresh())
				x += sw + 2
		"rthread":
			for i in 2:
				var seg3: = _plate(box, Rect2(at.x + i * (SEG_MIN + 2), cy, SEG_MIN, 22), false, RP.thread_wanted() == (i == 0))
				seg3.text = ["On", "Off"][i]
				_small_font(seg3)
				var on3: = i == 0
				seg3.pressed.connect( func():
					RP.choose_thread(on3)
					_refresh())
		"api":
			var want_api: = RP.wanted() if RP.wanted() != "" else RP.running()
			var x2: = at.x
			for d in RP.CHOICES:
				var sw2: = _seg_w(RP.name_of(d))
				var seg2: = _plate(box, Rect2(x2, cy, sw2, 22), false, d == want_api)
				seg2.text = RP.name_of(d)
				_small_font(seg2)
				var pick: String = d
				seg2.pressed.connect( func():
					RP.choose(pick)
					_refresh())
				x2 += sw2 + 2
		"cycle":
			var n: int = r["opts"].size()
			var cur2: = clampi(int(_val(key)) if _val(key) != null else 0, 0, n - 1)
			var auto: String = r.get("auto", "")
			var mid: = _cycle_mid(r)
			for step in [-1, 1]:
				var arrow: = _plate(box, Rect2(at.x if step < 0 else at.x + 26 + mid, cy, 22, 22))
				arrow.text = "<" if step < 0 else ">"
				_small_font(arrow)
				var target: = _next_option(key, cur2, step, n)
				arrow.disabled = target == cur2
				arrow.pressed.connect( func():

					_put(key, cur2 if auto != "" and bool(_val(auto)) else target)
					_refresh())
			_well(box, Rect2(at.x + 24, cy, mid, 22))
			var preset_step: bool = str(r["opts"][0]) == "Preset" and cur2 == 0
			_label(box, str(r["opts"][cur2]), Rect2(at.x + 28, cy, mid - 8, 22), GREY if preset_step else WHITE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		"slider":
			var v: = float(_val(key)) if _val(key) != null else 0.5
			var pct: = float(r.get("pct", 100.0))
			var val: = _label(box, "%d%%" % int(round(v * pct)), Rect2(at.x + 126, at.y, 38, h), WHITE, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
			var sl: = _slider(box, Rect2(at.x, at.y + h / 2.0 - 8, 120, 16), float(r.get("lo", 0.0)), 1.0, 0.01, v)
			sl.value_changed.connect( func(x: float):
				val.text = "%d%%" % int(round(x * pct))
				_put(key, x))
		"key":
			var act: String = r["act"]
			var waiting: = capture == "bind:" + act
			var c: = Binds.code(act)
			var cap: = _plate(box, Rect2(at.x, cy, 96, 22), false, waiting)
			cap.text = "Press a key..." if waiting else (Binds.label(c) if c != 0 else "Not set")
			_small_font(cap)
			cap.add_theme_color_override("font_color", Polished.GOLD if waiting else (WHITE if c != 0 else GREY))
			cap.pressed.connect( func():
				capture = "bind:" + act
				capture_note = ""
				_refresh())
			if c != 0 and act != "menu":
				var x3: = _plate(box, Rect2(at.x + 98, cy, 20, 22))
				x3.text = "x"
				x3.tooltip_text = "Remove this key"
				_small_font(x3)
				x3.add_theme_color_override("font_color", RED_X)
				x3.pressed.connect( func():
					capture_note = Binds.clear(act)
					capture = ""
					_refresh())

			var alt_waiting: = capture == "alt:" + act
			var ac: = Binds.alt(act)
			var acap: = _plate(box, Rect2(at.x + 122, cy, 96, 22), false, alt_waiting)
			acap.text = "Press keys..." if alt_waiting else (Binds.label(ac) if ac != 0 else "Alternate")
			acap.tooltip_text = ("%s. " % Binds.label(ac) if ac != 0 else "") + "A second key for this action. Hold Shift, Ctrl or Alt while you press it for a combination (Shift + W). Esc cancels."
			_small_font(acap)
			acap.add_theme_color_override("font_color", Polished.GOLD if alt_waiting else (WHITE if ac != 0 else GREY))
			acap.pressed.connect( func():
				capture = "alt:" + act
				capture_note = ""
				_refresh())
			if ac != 0:
				var ax: = _plate(box, Rect2(at.x + 220, cy, 20, 22))
				ax.text = "x"
				ax.tooltip_text = "Remove the alternate key"
				_small_font(ax)
				ax.add_theme_color_override("font_color", RED_X)
				ax.pressed.connect( func():
					Binds.clear_alt(act)
					capture = ""
					capture_note = ""
					_refresh())
		"fixed":
			var f: = _plate(box, Rect2(at.x, cy, 112, 22))
			f.text = r["value"]
			f.disabled = true
			_small_font(f)
			f.add_theme_color_override("font_disabled_color", GREY)
		"quality":
			var q: = _quality()
			for i in (3 if OS.has_feature("web") else 4):
				var p: = _plate(box, Rect2(at.x + i * 64, at.y + 2, 62, 26), false, i == q)
				p.text = QUALITY[i]
				var qi: int = i
				p.pressed.connect( func():
					_put("gq", qi)
					_refresh())
		"preset_only":
			var drop: = _plate(box, Rect2(at.x, cy, 140, 22))
			drop.text = "Use the preset only"
			_small_font(drop)
			drop.pressed.connect( func():
				for k in RQ.OPTION_KEYS:
					if _val("g_" + k) != null and int(_val("g_" + k)) != 0:
						_put("g_" + k, 0)
				_refresh())
		"text":
			var edit: = _field(box, Rect2(at.x, 1, 200, 32), str(_val(key)) if _val(key) != null else "", r)
			edit.placeholder_text = "Names, separated by commas"
			edit.text_changed.connect( func(t: String): _put(key, t))
		"num":
			var nw: = 50.0 if int(r.get("len", 4)) <= 4 else 100.0
			var num: = _field(box, Rect2(at.x + 4, 1, nw, 32), str(int(_val(key))) if _val(key) != null else "0", r)
			num.max_length = int(r.get("len", 4))
			var nm: = num.get_combined_minimum_size()
			num.size = Vector2(maxf(nw, nm.x), maxf(32.0, nm.y))
			num.position = Vector2(at.x + nw + 4.0 - num.size.x, at.y + (box.size.y - num.size.y) / 2.0)
			num.text_changed.connect( func(t: String):
				if t.is_valid_int():
					_put(key, int(t)))
		"colour":

			var list: Array = r.get("colours", Mods.COLOURS)
			var have: = Color.from_string(str(_val(key)) if _val(key) != null else "#ffffff", WHITE)
			var at_i: = -1
			for i in list.size():
				var c: = Color.from_string(list[i][1], WHITE)
				if c.to_html(false) == have.to_html(false):
					at_i = i
			var n_col: int = list.size()
			for step in [-1, 1]:
				var arrow: = _plate(box, Rect2(at.x if step < 0 else at.x + 26 + 96, cy, 22, 22))
				arrow.text = "<" if step < 0 else ">"
				_small_font(arrow)
				var s: int = step
				arrow.pressed.connect( func():
					var next: = Color.from_string(list[(at_i + s + n_col) % n_col if at_i >= 0 else 0][1], WHITE)
					next.a = have.a
					_put(key, "#" + next.to_html(have.a < 1.0))
					_refresh())
			_well(box, Rect2(at.x + 24, cy, 96, 22))
			var sw: = ColorRect.new()
			sw.color = Color(have, maxf(have.a, 0.6))
			sw.position = Vector2(at.x + 29, cy + 5)
			sw.size = Vector2(12, 12)
			sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(sw)
			_label(box, str(list[at_i][0]) if at_i >= 0 else "Custom", Rect2(at.x + 44, cy, 72, 22), WHITE, "p12")
		"button":
			var go: = _plate(box, Rect2(at.x, cy, 84, 22))
			go.text = r["text"]
			_small_font(go)
			go.pressed.connect( func():
				if r.has("do"):
					r["do"].call()
				if key == "isk_open" and menu != null and menu.open_immersive_skilling.is_valid():
					menu.close()
					menu.open_immersive_skilling.call()
				if key == "lt_open" and menu != null and menu.open_loot_tracker.is_valid():
					menu.close()
					menu.open_loot_tracker.call())
		"plugin":
			if not (r["kids"] as Array).is_empty():
				var open: bool = _open.get(key, false)
				var more: = _plate(box, Rect2(at.x, cy, 78, 22), false, open)
				more.text = "Settings -" if open else "Settings +"
				_small_font(more)
				more.pressed.connect( func():
					_open[key] = not open
					_refresh())



func _hotkey_h(text: String) -> float:
	if _text_w(text, "p12") <= HOTKEY_TEXT_W:
		return ROW_H
	return maxf(ROW_H, Store.wrap_words(text, HOTKEY_TEXT_W, "p11").size() * 13.0 + 8.0)



func _hotkey_rows(box: Control, w: float) -> void :
	var hk = menu.hotkeys if menu != null else null
	if hk == null or hk.bindings.is_empty():
		_label(box, "No hotkeys yet. Gear switches, spells and prayers go on keys in the dev tools: %s > Hotkeys." % Binds.key_name("practice"), Rect2(8, 2, w - 16, 16), GREY, "p11")
		return
	var y: = 0.0
	for i in hk.bindings.size():
		var bd: Dictionary = hk.bindings[i]
		var waiting: = capture == "hk:%d" % i
		var kn: String = hk.key_name(int(bd["key"]))
		var text: String = hk.describe(bd)
		var lines: Array = Store.wrap_words(text, HOTKEY_TEXT_W, "p11") if _text_w(text, "p12") > HOTKEY_TEXT_W else [text]
		var row_h: = _hotkey_h(text)
		for j in lines.size():
			_label(box, str(lines[j]), Rect2(8, y + 4 + j * 13 if lines.size() > 1 else y, HOTKEY_TEXT_W, 13 if lines.size() > 1 else ROW_H), Polished.ORANGE, "p11" if lines.size() > 1 else "p12")
		var ky: = y + (row_h - 22) / 2.0
		var cap: = _plate(box, Rect2(w - 140, ky, 112, 22), false, waiting)
		cap.text = "Press a key..." if waiting else (kn if kn != "" else "Not set")
		_small_font(cap)
		cap.add_theme_color_override("font_color", Polished.GOLD if waiting else (WHITE if kn != "" else GREY))
		var idx: int = i
		cap.pressed.connect( func():
			capture = "hk:%d" % idx
			capture_note = ""
			_refresh())
		if kn != "":
			var x: = _plate(box, Rect2(w - 26, ky, 20, 22))
			x.text = "x"
			_small_font(x)
			x.add_theme_color_override("font_color", RED_X)
			x.pressed.connect( func():
				hk.bindings[idx]["key"] = 0
				hk.save_bindings()
				capture = ""
				_refresh())
		y += row_h


func _build_footer(c: Array) -> void :
	var top: = FOOT_Y + 4
	var h: = SIZE.y - 8 - top
	var by: = top + (h - 28) / 2.0
	if c[0] == "keybinds" and pad_page and search == "":
		c = pad_cat()
	var reset: = _plate(_page, Rect2(SIZE.x - EDGE - 84 - 8 - 116, by, 116, 28))
	reset.text = "Reset results" if search != "" else ("Reset controller" if c[0] == "keybinds" and pad_page else "Reset " + str(c[1]))
	_small_font(reset)
	reset.set_meta("reset", true)
	reset.pressed.connect( func(): _reset(c))
	var done: = _plate(_page, Rect2(SIZE.x - EDGE - 84, by, 84, 28), true)
	_label(done, "Done", Rect2(Vector2.ZERO, done.size), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	done.set_meta("done", true)
	done.pressed.connect( func(): close(true))
	var tw: = SIZE.x - EDGE - 84 - 8 - 116 - 12 - EDGE - 4
	_foot_name = _label(_page, "", Rect2(EDGE + 4, FOOT_Y + 8, tw, 16), Polished.GOLD, "b12")
	_foot_tip = [_label(_page, "", Rect2(EDGE + 4, FOOT_Y + 25, tw, 13), WHITE, "p11"), _label(_page, "", Rect2(EDGE + 4, FOOT_Y + 38, tw, 13), WHITE, "p11")]
	if capture_note != "":
		_foot_name.text = capture_note
	_hover({}, -1)



func _hover(r: Dictionary, index: int) -> void :
	for i in _row_lit:
		if is_instance_valid(_row_lit[i]):
			_row_lit[i].visible = i == index
	if _foot_name == null or not is_instance_valid(_foot_name):
		return
	var name: String = r.get("name", "")
	var w: float = _foot_name.size.x
	if capture != "":
		_foot_name.text = capture_note if capture_note != "" else "Press a key or mouse button (Esc too). Its own key again keeps it."
		_foot_tip[0].text = "Click anywhere else to stop waiting."
		_foot_tip[1].text = ""
		return
	if name == "":
		_foot_name.text = capture_note
		_foot_tip[0].text = "Point at a setting to see what it does. A gold mark: not the default."
		_foot_tip[1].text = ""
		return
	var old: String = r.get("old", "")
	var full: = "%s   (was: %s)" % [name, old] if old != "" else name
	var fits: = _text_w(full, "b12") <= w
	_foot_name.text = full if fits else name
	var tip: String = r.get("tip", "")
	if r.get("kind") == "quality":
		tip = "%s: %s %s" % [QUALITY[_quality()], QUALITY_NOTE[_quality()], tip]
	if not fits and old != "":
		tip = ("Was: %s. " % old) + tip
	var lines: Array = Store.wrap_words(tip, w, "p11")
	_foot_tip[0].text = lines[0] if lines.size() > 0 else ""
	_foot_tip[1].text = lines[1] if lines.size() > 1 else ""
	if lines.size() > 2:
		var shortened: = Store.wrap_words(str(lines[1]), w - _text_w("...", "p11"), "p11")
		_foot_tip[1].text = str(shortened[0]) + "..." if not shortened.is_empty() else ""



func _reset(c: Array) -> void :
	var rows: = []
	for it in (_search_items() if search != "" else items_of(c)):
		if it.has("row"):
			rows.append(it["row"])
			for k in it["row"].get("kids", []):
				rows.append(k)
	var keys_reset: = false
	for r in rows:
		match r.get("kind"):
			"pad":
				PadBinds.reset()
			"key":
				if search == "":
					keys_reset = true
				elif Binds.code(r["act"]) != int(r["def"]):
					Binds.set_code(r["act"], int(r["def"]))
			"quality":
				for k in RQ.OPTION_KEYS:
					if _default("g_" + k) != null:
						_put("g_" + k, _default("g_" + k))
				if _default("gq") != null:
					_put("gq", _default("gq"))
			_:
				for key: String in r.get("keys", [r.get("key", "")]):
					if key != "" and _default(key) != null and _val(key) != _default(key):
						_put(key, _default(key))
	if keys_reset:
		Binds.reset()
	capture = ""
	capture_note = ""
	_refresh()


func _changed(r: Dictionary) -> bool:
	match r.get("kind"):
		"key":
			return Binds.code(r["act"]) != int(r["def"])
		"toggle", "choice", "cycle", "slider", "quality", "text", "num", "colour":
			var d = _default(r["key"])
			var v = _val(r["key"])
			if d == null or v == null:
				return false
			if d is float or v is float:
				return absf(float(v) - float(d)) > 0.004
			return v != d
	return false


func _quality() -> int:
	return clampi(int(_val("gq") if _val("gq") != null else 2), 0, 3)


func _preset_overrides() -> int:
	var own: = 0
	for k in RQ.OPTION_KEYS:
		if _val("g_" + k) != null and int(_val("g_" + k)) != 0:
			own += 1
	return own



func _thread_note() -> String:
	if not RP.available():
		return ""
	if RP.thread_guarded() and not RP.thread_running():
		match RP.thread_reason():
			"graphics": return "Off after a graphics crash."
			"exits": return "Off after two unexpected exits."
			_: return "Off after an earlier interrupted session."
	if RP.thread_wanted() == RP.thread_running():
		return ""
	if RP.running() == "opengl3":
		return "Works with Vulkan or DirectX 12 only."
	return "Start the game again to turn it %s." % ("on" if RP.thread_wanted() else "off")


func _api_note() -> String:
	if not RP.available():
		return ""
	var running: = RP.running()
	var want: = RP.wanted() if RP.wanted() != "" else running
	if want == running:
		return ""
	if RP.failed() == want:
		return "%s did not start on this PC, so the game is using %s." % [RP.name_of(want), RP.name_of(running)]
	return "Start the game again to use %s (now: %s)." % [RP.name_of(want), RP.name_of(running)]



func _quality_rows() -> Array:
	var web: = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var rows: = []
	var cols: = func(f: Callable) -> Array:
		var out: = []
		for i in 4:
			out.append(f.call(RQ.preset_values(i), i))
		return out
	rows.append(["View distance", cols.call( func(p, _i): return "%d tiles" % int(p["view_distance"]))])
	rows.append(["Smooth edges", cols.call( func(p, i):
		if web:
			return ["Off", "Edge smoothing", "Edge smoothing", "Edge smoothing"][i]
		if int(p["msaa"]) > 0:
			return "SMAA + %dx" % (2 << (int(p["msaa"]) - 1))
		return "SMAA" if p["smaa"] else ("FXAA" if p["fxaa"] else "Off"))])
	rows.append(["Shadows", cols.call( func(p, _i):
		if not p["shadows"]:
			return "Off"
		return ("Soft, %d tiles" if p["pcss"] else "%d tiles") % int(p["shadow_distance"]))])
	rows.append(["Torch shadows", cols.call( func(p, _i): return "Off" if int(p["light_shadows"]) == 0 or web else "%d torches" % int(p["light_shadows"]))])
	rows.append(["Lights at once", cols.call( func(_p, i): return str(RQ.preset_lights(i)))])
	rows.append(["Ambient shading", cols.call( func(p, _i): return "Off" if not p["ssao"] or web else ["Low", "Medium", "High"][int(p["ssao_quality"])])])
	rows.append(["Bounce light", cols.call( func(p, _i): return "On" if p.get("ssil", false) and not web else "Off")])
	rows.append(["Grass and plants", cols.call( func(p, _i): return ["Off", "Sparse", "Normal", "Dense"][int(p["vegetation"])])])
	rows.append(["Detailed trees", cols.call( func(p, _i): return "Off" if float(p.get("trees", 0.0)) <= 0.0 else "%d tiles" % int(p["trees"]))])
	rows.append(["Water", cols.call( func(p, _i): return ["Classic", "Stylised", "With depth"][int(p["water"])])])
	rows.append(["Mist", cols.call( func(p, _i): return "On" if p["volumetric"] and not web else "Off")])
	return rows



func _refresh() -> void :
	_rebuild()





func _hotkey_using(c: int) -> String:
	var hk = menu.hotkeys if menu != null else null
	if hk == null or c == 0:
		return ""
	for bd in hk.bindings:
		if int(bd["key"]) == c:
			return "A hotkey (%s) already has %s" % [hk.describe(bd), Binds.label(c)]
	return ""



func take_capture(event: InputEvent) -> void :
	var esc: bool = event is InputEventKey and event.keycode == KEY_ESCAPE
	if capture.begins_with("pad:"):
		if event is InputEventKey:
			capture = ""
			capture_note = ""
			_refresh()
		return
	if capture.begins_with("alt:"):
		var aact: = capture.substr(4)
		var ch: int = Binds.chord_of(event)
		if ch == 0:
			return
		if event is InputEventKey and (event.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META] or event.physical_keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]):
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and Binds.of_interface(aact):
			capture = ""
			_refresh()
			return
		if not esc:
			capture_note = _hotkey_using(ch) if Binds.of_interface(aact) else ""
			if capture_note == "":
				capture_note = Binds.set_alt(aact, ch)
			if capture_note != "":
				_refresh()
				return
	elif capture.begins_with("bind:"):
		var act: = capture.substr(5)
		var c: int = Binds.code_of(event)
		if c == 0:
			return

		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and Binds.of_interface(act):
			capture = ""
			_refresh()
			return
		capture_note = _hotkey_using(c) if Binds.of_interface(act) else ""
		if capture_note == "":
			capture_note = Binds.set_code(act, c)
		if capture_note != "":
			_refresh()
			return
	elif capture.begins_with("hk:") and menu != null and menu.hotkeys != null:
		var hk = menu.hotkeys
		var i: = int(capture.substr(3))
		var code: = 0
		if event is InputEventKey:
			code = event.keycode
		elif event.button_index in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2, MOUSE_BUTTON_MIDDLE]:
			code = - event.button_index
		if code == 0:
			capture = ""
			_refresh()
			return
		if not esc and i < hk.bindings.size():
			var tab_name: = Binds.tab_name_of(code)
			if tab_name != "":
				capture_note = "%s is on that key" % tab_name
				_refresh()
				return
			hk.bindings[i]["key"] = 0 if code == KEY_BACKSPACE else code
			hk.save_bindings()
	capture = ""
	capture_note = ""
	_refresh()




func _label(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Win.label(text, rect, colour, font)
	l.horizontal_alignment = align
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.size = rect.size
	labels.append(l)
	return l


func _plate(parent: Control, rect: Rect2, red: = false, selected: = false) -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Polished.button(b, selected)

	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var style: = b.get_theme_stylebox(state).duplicate() as StyleBox
		style.set_content_margin_all(0)
		style.content_margin_left = 3
		style.content_margin_right = 3
		b.add_theme_stylebox_override(state, style)
	b.size = rect.size
	parent.add_child(b)
	if red:
		var fill: = ColorRect.new()
		fill.color = RED_PLATE
		fill.position = Vector2(2, 2)
		fill.size = rect.size - Vector2(4, 4)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(fill)
	return b



func _field(parent: Control, rect: Rect2, text: String, r: Dictionary) -> LineEdit:
	var edit: = LineEdit.new()
	edit.position = rect.position
	edit.size = rect.size
	edit.text = text
	edit.add_theme_font_override("font", Win.UiFont.get_font("p12"))
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", WHITE)
	edit.add_theme_color_override("font_placeholder_color", GREY)
	edit.add_theme_color_override("caret_color", Polished.GOLD)
	for st in ["normal", "focus", "read_only"]:
		var b: = Polished.box(false, true)
		b.content_margin_left = 6
		b.content_margin_right = 6
		b.content_margin_top = 0
		b.content_margin_bottom = 0
		edit.add_theme_stylebox_override(st, b)
	edit.size = rect.size
	edit.mouse_entered.connect( func(): _hover(r, -1))
	parent.add_child(edit)
	return edit


func _small_font(b: Button) -> void :
	b.add_theme_font_override("font", Win.UiFont.get_font("p12"))


func _well(parent: Control, rect: Rect2) -> Panel:
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(false, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _icon(parent: Control, tex: Texture2D, rect: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = rect.position
	t.size = rect.size
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t



func _checkbox(parent: Control, at: Vector2, on: bool, toggle: Callable) -> TextureButton:
	var b: = TextureButton.new()
	b.position = at
	b.size = Vector2(16, 16)
	b.focus_mode = Control.FOCUS_NONE
	b.texture_normal = Win.sprite("checkbox_2" if on else "checkbox_0")
	b.texture_hover = Win.sprite("checkbox_5" if on else "checkbox_3")
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.pressed.connect(toggle)
	parent.add_child(b)
	return b



func _slider(parent: Control, rect: Rect2, lo: float, hi: float, step: float, value: float) -> HSlider:
	var sl: = HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = value
	sl.position = rect.position
	sl.size = rect.size
	sl.focus_mode = Control.FOCUS_NONE
	sl.scrollable = false
	var track: = Polished.box(false, true)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill: = StyleBoxFlat.new()
	fill.bg_color = Color("c99a2e")
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	var lit: = fill.duplicate()
	lit.bg_color = Color("e8c050")
	sl.add_theme_stylebox_override("grabber_area_highlight", lit)
	sl.add_theme_icon_override("grabber", _knob(false))
	sl.add_theme_icon_override("grabber_highlight", _knob(true))
	parent.add_child(sl)
	return sl


static var _knobs: = {}



static func _knob(hot: bool) -> Texture2D:
	if not _knobs.has(hot):
		var img: = Image.create_empty(10, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color("5e5240"))
		for x in 10:
			for y in 16:
				var edge: = x == 0 or y == 0 or x == 9 or y == 15
				var inner: = x == 1 or y == 1
				var shade: = x == 8 or y == 14
				if edge:
					img.set_pixel(x, y, Color("d4ad40") if hot else Color("1d1913"))
				elif inner:
					img.set_pixel(x, y, Color("82745c"))
				elif shade:
					img.set_pixel(x, y, Color("282119"))
		_knobs[hot] = ImageTexture.create_from_image(img)
	return _knobs[hot]

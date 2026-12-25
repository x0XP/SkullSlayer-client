extends CanvasLayer




















signal closed
signal controls_requested
signal bug_requested

const MainMenu: = preload("res://main_menu.gd")
const UiFont: = preload("res://ui_font.gd")
const Binds: = preload("res://binds.gd")
const Net: = preload("res://net.gd")
const Emojis: = preload("res://emojis.gd")
const NOTES: = "res://whats_new.json"
const SAVE: = "user://welcome.cfg"
const GOLD: = Color(0.95, 0.8, 0.42)
const HEAD: = Color(0.92, 0.88, 0.74)
const TEXT: = Color(0.86, 0.84, 0.76)
const MUTED: = Color(0.66, 0.64, 0.57)
const FIX_RED: = Color(0.88, 0.48, 0.42)

const KINDS: = [["new", "NEW FEATURES", GOLD], ["change", "CHANGES", HEAD], ["fix", "BUG FIXES", FIX_RED]]
const NOUNS: = {"new": ["new", "new"], "change": ["change", "changes"], "fix": ["fix", "fixes"]}
const MONTHS: = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

const KEYS: = [
	[["forward", "left", "back", "right"], "Move"], [["attack"], "Attack"], [["special"], "Special attack"], 
	[["sprint"], "Sprint (hold)"], 
	[["dodge"], "Dodge"], [["jump"], "Jump"], 
	[["cycle_target"], "Target lock + Next Target"], [["auto_attack"], "Auto-attack on or off"], 
	[["i:mouse"], "Free or lock the mouse"], [["i:use"], "Talk, trade or use"], [["i:take"], "Pick up"], 
	[["i:home"], "Home (twice to leave a run)"], [["i:map"], "World map"], [["i:chat"], "Chat"], 
	[["tab_inventory", "tab_equipment", "tab_combat", "tab_skills"], "Inventory, Equipment, Combat, Skills"], 
	[["tab_quests", "tab_prayer", "tab_magic"], "Quests, Prayer, Magic"], 
	[["hotbar_1", "hotbar_10"], "Hotbar slots"], 
	[["yes", "no"], "Accept or decline an invite"], [["i:freecam"], "Free camera"], 
	[["i:menu"], "Menu, settings and keys"], 
]

const GUIDE: = "res://how_to_play.json"
const Polished: = preload("res://polished_ui.gd")
const UiStyle: = preload("res://ui_style.gd")
const Classic: = preload("res://osrs_window.gd")
const US: = preload("res://ui_scale.gd")


const W: = 650.0
const W_LARGE: = 750.0
const COLS: = 4
const CARD_GAP: = 8.0
const BAR_W: = 16.0
const PIC: = 70.0
const PILLS: = 4
const MARGIN_Y: = 24.0
const FILL_OVER: = 1.15
const MIN_VIEW: = 120.0
const BANNER: = "res://assets/ui/places/bastion.png"
const WELCOME_TEXT: = "Thanks for testing the alpha. Things are rough and change fast, so expect bugs and the odd wipe."


const TAG_ART: = {
	"BOSSES": "ui/activities/zulrah.png", "MINIGAMES": "ui/activities/tempoross.png", "RAIDS": "ui/activities/tombs_of_amascut.png", "LMS": "ui/activities/lms.png", 
	"BARROWS": "ui/activities/barrows.png", "WORLD": "ui/places/bastion.png", "HUB": "ui/places/bastion.png", "BASTION": "ui/places/bastion.png", 
	"NPCS": "ui/places/varrock.png", "WILDERNESS": "ui/places/wilderness.png", "SPECTATE": "ui/places/duel_arena.png", "TRADE": "ui/places/grand_exchange.png", 
	"GRAPHICS": "ui/places/prifddinas.png", "FIX": "ui/items/2347.png", "PERFORMANCE": "ui/items/12625.png", "CLUES": "ui/items/23182.png", 
	"ITEMS": "ui/items/4151.png", "GEAR": "ui/items/1127.png", "DUELS": "ui/items/2552.png", "LOOT": "ui/items/405.png", 
	"SHOPS": "ui/items/995.png", "TELEPORTS": "ui/items/8007.png", "TRAVEL": "ui/items/1712.png", "ACHIEVE": "ui/items/19476.png", 
	"BOARDS": "ui/items/19476.png", "WEATHER": "ui/items/23357.png", "MUSIC": "ui/items/3689.png", "KEYS": "ui/items/989.png", 
	"CONTROLS": "ui/items/989.png", "PRACTICE": "ui/items/9703.png", "SAFETY": "ui/items/2570.png", "PLUGINS": "ui/items/6713.png", 
	"MAP": "ui/items/4277.png", "CAMERA": "ui/items/31803.png", "CHAT": "ui/items/552.png", "SOCIAL": "ui/items/1038.png", 
	"RACING": "ui/skill_agility.png", "SKINS": "ui/tab_equipment.png", "LOOK": "ui/tab_equipment.png", "CHARACTER": "ui/tab_equipment.png", 
	"INTERFACE": "ui/tab_inventory.png", "UI": "ui/tab_inventory.png", "HUD": "ui/tab_inventory.png", "MENU": "ui/tab_inventory.png", 
	"COMBAT": "ui/tab_combat.png", "QUESTS": "ui/tab_quests.png", "SKILLS": "ui/total_level.png", "PVP": "ui/sprites/headicons_pk_0.png", 
	"ADMIN": "menu/rank_admin.png", "ALPHA": "menu/logo_skull.png", "UPDATES": "menu/logo_skull.png", "LOBBY": "menu/logo_skull.png", 
	"LOGIN": "menu/logo_skull.png", "ACCOUNTS": "menu/logo_skull.png", "AGILITY": "ui/skill_agility.png", "SLAYER": "ui/skill_slayer.png", 
	"THIEVING": "ui/skill_thieving.png", "FARMING": "ui/skill_farming.png", "HERBLORE": "ui/skill_herblore.png", "HUNTER": "ui/skill_hunter.png", 
	"CONSTRUCTION": "ui/skill_construction.png", "PRAYER": "ui/skill_prayer.png", "MAGIC": "ui/skill_magic.png", "SAILING": "ui/skill_sailing.png", 
	"CHRISTMAS": "ui/items/60081.png", "SETTINGS": "ui/sprites/side_icons_11.png", 
}
const KIND_ART: = {"new": "ui/places/bastion.png", "change": "ui/places/bastion.png", "fix": "ui/items/2347.png"}


const HELP_ART: = {
	"Getting started": "ui/sprites/side_icons_37.png", "Controls": "ui/sprites/side_icons_40.png", "Commands": "ui/sprites/options_icons_34.png", 
	"The Bastion": "ui/sprites/side_icons_14.png", "Gielinor": "ui/sprites/worldmap_icon_0.png", "Skills": "ui/sprites/side_icons_1.png", 
	"Quests": "ui/sprites/side_icons_2.png", "Making gold": "ui/sprites/options_icons_28.png", "PvP": "ui/sprites/side_icons_61.png", 
	"Bosses": "ui/sprites/side_icons_31.png", "Looks and ranks": "menu/settings_cosmetics.png", "Roles": "menu/rank_admin.png", "Settings": "ui/sprites/side_icons_11.png", 
	"Plugins": "ui/sprites/side_icons_65.png", "Emojis": "ui/sprites/side_icons_8.png", "Help and bugs": "ui/sprites/options_icons_23.png", 
}



const NEW_HEAD: = "A whole new experience awaits you"
const NEW_SUB: = "Gielinor, but with smooth movement and combat. Let's get you started!"
const NEW_CHIPS: = ["x3 XP multiplier", "Start from lvl 1 skills"]
const NEW_CARDS: = [
	["SHOPS", "Vendors around the bonfire", "Stock up on food, gear, potions and more.", ["ui/items/1333.png", "ui/items/1127.png", "ui/items/379.png"]], 
	["SLAYER", "Next to the red portal", "Get a task and get slaying some monsters.", ["ui/slayer/turael.png", "ui/slayer/vannaka.png", "ui/slayer/duradel.png"]], 
	["TRAVEL", "Type /tele", "Or speak to the Drunken Dwarf for boss teles.", ["ui/items/8007.png", "ui/items/1712.png", "ui/items/4277.png"]], 
	["PORTAL", "Step through", "Instanced timed boss and PvP.", ["ui/places/duel_arena.png", "ui/activities/jad.png", "ui/activities/zulrah.png"]], 
]
const NEW_STEPS: = [["Gear up", "Stock up at the vendors around the bonfire."], ["Get a task", "Ask a Slayer master next to the red portal."], 
	["Look around", "Type /tele for places, bosses and minigames."], ["Go and fight", "Step through a portal and fight."]]
const NEW_HELP: = [["/help", "Every command"], ["/hub", "Back to the Bastion"], ["/bug", "Report a problem"], ["Discord", "#playtest-bugs"]]
const NEW_STRIP: = 64.0
const TAB_GAP: = 2.0
const TREE: = "res://assets/menu/chat_tree.png"
const TREE_TINT: = Color(1.0, 0.596, 0.122, 0.18)

var _root: Control
var _page: = "welcome"
var _tab: = 0
var _guide: = []
var _cmds: = []
var _bold_re: = RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
var _notes: = {}
var _missed_n: = -1
var _win: Control
var labels: Array = []
var rich: Array = []
var scroll: ScrollContainer
var grid: Control
var CELL: = Vector2.ZERO
var _nav: = {}
var _tick: TextureButton
var _bp: = 16
var _pp: = 12
var _tp: = 12
var _rel: = 0
var _big: = false
var _trim: = 0.0
var _strip_at: = 0
var _texs: = {}
var _key_re: = RegEx.create_from_string("\\{(\\w+)\\}")
var _logo: Texture2D


func _ready() -> void :
	layer = 112
	visible = false
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = Theme.new()
	_root.theme.default_font = UiFont.get_scaled("p12")
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_root)
	var dim: = ColorRect.new()
	var sh: = Shader.new()
	sh.code = preload("res://esc_menu.gd").BLUR_SHADER
	var mat: = ShaderMaterial.new()
	mat.shader = sh
	dim.material = mat
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	_win = Control.new()
	_win.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_win)
	var t: = FileAccess.get_file_as_string(NOTES)
	var d = JSON.parse_string(t) if t != "" else null
	_notes = d if d is Dictionary else {}
	var g = JSON.parse_string(FileAccess.get_file_as_string(GUIDE))
	_guide = g.get("sections", []) if g is Dictionary else []
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/logo_skull.png"))
	_logo = ImageTexture.create_from_image(img) if img != null else null
	get_viewport().size_changed.connect(_layout)


func is_open() -> bool:
	return visible



func should_show() -> bool:
	return not _releases().is_empty() and _seen() != _notes_version()



func open(page: = "welcome", tab: = "") -> void :
	_page = page if page in ["welcome", "help", "new"] else "welcome"
	if _page == "new":
		_set_hidden(true)
		_cfg_set("last_seen", _notes_version())
	for i in _guide.size():
		if tab != "" and str(_guide[i].get("title", "")) == tab:
			_tab = i
	if not visible:
		_rel = 0
		_strip_at = 0
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_layout()


func close() -> void :
	if not visible:
		return
	visible = false
	closed.emit()




func _releases() -> Array:
	var out: = []
	var r = _notes.get("releases", [])
	for x in (r if r is Array else []):
		if x is Dictionary:
			out.append(x)
	return out


func _items(r: Dictionary) -> Array:
	var out: = []
	var it = r.get("items", [])
	for x in (it if it is Array else []):
		if x is Dictionary:
			out.append(x)
	return out


func _kind(it: Dictionary) -> String:
	var k: = str(it.get("kind", ""))
	return k if k in ["new", "change", "fix"] else ("fix" if str(it.get("tag", "")) == "FIX" else "new")



func _top() -> Dictionary:
	var rel: = _releases()
	return rel[0] if not rel.is_empty() else {}


func _notes_version() -> String:
	return str(_top().get("version", ""))




func _missed() -> int:
	if _missed_n < 0:
		var rel: = _releases()
		var last: = _cfg("last_seen")
		if last == "":
			last = _seen()
		_missed_n = mini(1, rel.size())
		for i in range(1, rel.size()):
			if str(rel[i].get("version", "")) == last:
				_missed_n = i
				break
		if not rel.is_empty():
			_cfg_set("last_seen", _notes_version())
	return _missed_n



func _version() -> String:
	var v: = Net.client_version()
	return v if v != "dev" else _notes_version()


func _seen() -> String:
	return _cfg("hidden_for")


func _set_hidden(on: bool) -> void :
	_cfg_set("hidden_for", _notes_version() if on else "")


func _cfg(key: String) -> String:
	var cf: = ConfigFile.new()
	return str(cf.get_value("welcome", key, "")) if cf.load(SAVE) == OK else ""


func _cfg_set(key: String, value: String) -> void :
	var cf: = ConfigFile.new()
	cf.load(SAVE)
	cf.set_value("welcome", key, value)
	cf.save(SAVE)



func _short(v: String) -> String:
	return v.get_slice("-", v.get_slice_count("-") - 1) if "-" in v else v



func _date(d: String) -> String:
	var p: = d.split("-")
	return "%d %s" % [int(p[2]), MONTHS[clampi(int(p[1]) - 1, 0, 11)]] if p.size() == 3 else d



func _keys(t: String) -> String:
	for m in _key_re.search_all(t):
		var n: = Binds.key_name(m.get_string(1))
		t = t.replace(m.get_string(), n if n != "" else m.get_string(1))
	return t


func _report_bug() -> void :
	if bug_requested.get_connections().is_empty():
		_open_url("bugs_url")
		return
	close()
	bug_requested.emit()


func _open_url(key: String) -> void :
	var url: = str(_notes.get(key, ""))
	if url.begins_with("https://"):
		OS.shell_open(url)




func _layout() -> void :
	if not visible:
		return
	var vp: = get_viewport().get_visible_rect().size
	(_root.get_child(0).material as ShaderMaterial).set_shader_parameter("lod", 3.0 + log(maxf(vp.y, 270.0) / 1080.0) / log(2.0))
	if _page == "welcome":
		_trim = 0.0
		_big = UiFont.large
		_build_win()
		if not _big and _scale_for(_win.get_meta("design_size"), vp) < 1.5:
			var small: = _scale_for(_win.get_meta("design_size"), vp)
			_big = true
			_build_win()
			if 16.0 * _scale_for(_win.get_meta("design_size"), vp) <= 12.0 * small:
				_big = false
				_build_win()

		var want: = minf(US.fit(vp), (vp.x - 16.0) / _win.get_meta("design_size").x)
		if want >= 1.0 and _scale_for(_win.get_meta("design_size"), vp) <= floorf(want):
			var over: float = _win.get_meta("design_size").y * floorf(want) - (vp.y - MARGIN_Y)
			if over > 0.0:
				_trim = ceilf(over / floorf(want))
				_build_win()
	else:
		var build: Callable = _build_help if _page == "help" else _build_new
		_big = UiFont.large
		build.call()
		if not _big and _scale_for(_win.get_meta("design_size"), vp) < 1.5:
			var small: = _scale_for(_win.get_meta("design_size"), vp)
			_big = true
			build.call()
			if 16.0 * _scale_for(_win.get_meta("design_size"), vp) <= 12.0 * small:
				_big = false
				build.call()
	_place()



func _rebuild() -> void :
	_layout()



func _clear_win() -> void :
	for c in _win.get_children():
		_win.remove_child(c)
		c.queue_free()
	labels.clear()
	rich.clear()
	_nav.clear()
	_bp = 20 if _big else 16
	_pp = 16 if _big else 12
	_tp = 16 if _big else 12





func _build_win() -> void :
	_clear_win()
	var w: = W_LARGE if _big else W
	var x0: = 15.0
	var iw: = w - 30.0
	var rel: = _releases()
	var n_missed: = _missed()
	_rel = clampi(_rel, 0, maxi(rel.size() - 1, 0))

	var tw: = 250.0 if not _big else 300.0
	var hello: = _wrap(WELCOME_TEXT, tw, _pp, "p12")
	var by: = 42.0
	var bh: = maxf(95.0, 12.0 + _tp + 8.0 + 10.0 + hello.size() * (_pp + 2.0) + 12.0)
	var well: = Panel.new()
	well.position = Vector2(x0, by)
	well.size = Vector2(iw, bh)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(well)
	var clip: = Control.new()
	clip.position = Vector2(x0 + 2.0, by + 2.0)
	clip.size = Vector2(iw - 4.0, bh - 4.0)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(clip)
	var art: = _pic(clip, _tex(BANNER), Rect2(Vector2.ZERO, clip.size), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var shade: = TextureRect.new()
	var g: = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.45, 0.58, 1.0])
	g.colors = PackedColorArray([Color(0.055, 0.043, 0.03, 0.85), Color(0.055, 0.043, 0.03, 0.25), Color(0.055, 0.043, 0.03, 0.25), Color(0.055, 0.043, 0.03, 0.8), Color(0.055, 0.043, 0.03, 0.9)])
	var gt: = GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.size = clip.size
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(shade)
	var tx: = x0 + iw - tw - 12.0
	if _logo != null:
		var lh: = bh - 10.0
		var lw: = minf(lh * _logo.get_width() / maxf(_logo.get_height(), 1.0), tx - x0 - 24.0)
		_pic(_win, _logo, Rect2(x0 + 10.0, by + 5.0, lw, lh), TextureRect.STRETCH_KEEP_ASPECT_CENTERED).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var ty: = by + 12.0
	var aw: = _badge("ALPHA", Rect2(tx, ty, 0, _tp + 8.0), true)
	var date: = str(_top().get("date", ""))
	_wtext(_version() + ("  ·  " + _date(date) if date != "" else ""), Rect2(tx + aw + 8.0, ty, tw - aw - 8.0, _tp + 8.0), UiStyle.HEAD, "p12", _pp)
	var hy: = ty + _tp + 8.0 + 10.0
	for line in hello:
		_wtext(str(line), Rect2(tx, hy, tw, _pp + 2.0), Color(1, 1, 1), "p12", _pp)
		hy += _pp + 2.0

	var r: Dictionary = rel[_rel] if not rel.is_empty() else {}
	var its: = _items(r)
	var hy2: = by + bh + 8.0
	var head: = "What's new" if _rel == 0 else _short(str(r.get("version", "")))
	var hw: = _wtext(head, Rect2(x0 + 2.0, hy2, 0, _bp + 4.0), Polished.GOLD.lerp(UiStyle.HEAD, 0.35), "b12", _bp).size.x
	var right: = ""
	if _rel == 0 and n_missed > 1 and n_missed < rel.size():
		right = "You missed %d updates since %s" % [n_missed, _short(str(rel[n_missed].get("version", "")))]
	else:
		var counts: = []
		for k in KINDS:
			var c: = 0
			for it in its:
				c += 1 if _kind(it) == k[0] else 0
			if c > 0:
				counts.append("%d %s" % [c, NOUNS[k[0]][0 if c == 1 else 1]])
		if _rel > 0 and str(r.get("date", "")) != "":
			counts.append(_date(str(r.get("date", ""))))
		right = "  ·  ".join(counts)
	_wtext(right, Rect2(x0 + hw + 16.0, hy2 + 2.0, iw - hw - 18.0, _bp + 2.0), UiStyle.MUTED, "p12", _pp, HORIZONTAL_ALIGNMENT_RIGHT)


	var gy: = hy2 + _bp + 10.0
	var cw_all: = floorf((iw - BAR_W - 4.0 - (COLS - 1) * CARD_GAP) / COLS)
	var view_h: = 180.0
	for i in mini(maxi(n_missed, 1), rel.size()):
		for it in _items(rel[i]):
			view_h = maxf(view_h, _card_h(it, cw_all))
	var ch: = view_h
	view_h = maxf(view_h - _trim, MIN_VIEW)
	for it in its:
		ch = maxf(ch, _card_h(it, cw_all))
	var long: = ceili(its.size() / float(COLS)) * (ch + CARD_GAP) - CARD_GAP > view_h + 0.5
	var sw: = iw - (BAR_W + 4.0 if long else 0.0)
	var cw: = floorf((sw - (COLS - 1) * CARD_GAP) / COLS)
	CELL = Vector2(cw + CARD_GAP, ch + CARD_GAP)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(x0, gy)
	scroll.size = Vector2(sw, view_h)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_win.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	var rows: = ceili(its.size() / float(COLS))
	grid.custom_minimum_size = Vector2(sw, maxf(view_h, rows * CELL.y - CARD_GAP))
	scroll.add_child(grid)
	if long:
		var bar = preload("res://bank_ui.gd").Bar.new()
		bar.ui = self
		bar.position = Vector2(x0 + iw - BAR_W, gy)
		bar.size = Vector2(BAR_W, view_h)
		_win.add_child(bar)
	for i in its.size():
		_card(its[i], Rect2((i % COLS) * CELL.x, (i / COLS) * CELL.y, cw, ch))

	var sy: = gy + view_h + 8.0
	var ph: = _tp + 12.0
	var lw2: = _wtext("Updates", Rect2(x0 + 2.0, sy, 0, ph), UiStyle.MUTED, "b12", _tp).size.x
	var aw2: = ph
	var avail: = iw - lw2 - 10.0 - 2.0 * (aw2 + 6.0)
	var bold: = UiFont.get_scaled("b12")
	var plain: = UiFont.get_scaled("p12")
	var need: = 0.0
	for rr in rel:
		need = maxf(need, ph * 0.8 + bold.get_string_size(_short(str(rr.get("version", ""))), HORIZONTAL_ALIGNMENT_LEFT, -1, _tp).x + plain.get_string_size(_date(str(rr.get("date", ""))), HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x + 10.0)
	var per: = clampi(int((avail + 6.0) / (need + 6.0)), 1, PILLS)
	_strip_at = clampi(_strip_at, 0, maxi(rel.size() - per, 0))
	if _rel < _strip_at or _rel >= _strip_at + per:
		_strip_at = clampi(_rel - per + 1 if _rel >= _strip_at + per else _rel, 0, maxi(rel.size() - per, 0))
	var pw: = floorf((avail - (per - 1) * 6.0) / per)
	var px: = x0 + lw2 + 10.0
	var newer: = _small_plate("newer", "<", Rect2(px, sy, aw2, ph))
	newer.enabled = _strip_at > 0
	newer.pressed.connect( func():
		_strip_at = maxi(_strip_at - per, 0)
		_build_win()
		_place())
	px += aw2 + 6.0
	for j in per:
		var i: = _strip_at + j
		if i >= rel.size():
			break
		var p: = MainMenu.Plate.new()
		p.polished = true
		p.title = _short(str(rel[i].get("version", "")))
		p.sub = _date(str(rel[i].get("date", "")))
		p.s = 0.5
		p.row_px = Vector2i(_tp, _pp)
		p.selected = i == _rel
		p.position = Vector2(px + j * (pw + 6.0), sy)
		p.size = Vector2(pw, ph)
		p.pressed.connect( func():
			_rel = i
			_build_win()
			_place())
		_win.add_child(p)
		_nav["release_%d" % i] = p
	var older: = _small_plate("older", ">", Rect2(x0 + iw - aw2, sy, aw2, ph))
	older.enabled = _strip_at + per < rel.size()
	older.pressed.connect( func():
		_strip_at = mini(_strip_at + per, maxi(rel.size() - per, 0))
		_build_win()
		_place())

	var foot_y: = sy + ph + 9.0
	var fy: = foot_y + 11.0
	var bh2: = _bp + _pp + 14.0
	var bx: = x0 + 2.0
	var bug_where: = str(_notes.get("bugs_where", "#playtest-bugs on Discord"))
	for d in [["help", "How to play", "A guide to the game", "help"], ["bug", "Report a bug", bug_where, "bug"]]:
		var tw2: = maxf(bold.get_string_size(str(d[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x, plain.get_string_size(str(d[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x)
		var bw: = ceilf(bh2 * 1.3 + tw2 + 12.0)
		_side_plate(str(d[0]), str(d[1]), str(d[2]), str(d[3]), Rect2(bx, fy, bw, bh2))
		bx += bw + 7.0
	var go: = MainMenu.Plate.new()
	go.polished = true
	go.go = true
	go.title = "Enter the Bastion"
	go.s = 0.5
	go.title_cap = _bp
	var gw: = maxf(150.0, ceilf(bold.get_string_size(go.title, HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x + 40.0))
	go.position = Vector2(x0 + iw - 2.0 - gw, fy)
	go.size = Vector2(gw, bh2)
	go.pressed.connect(close)
	_win.add_child(go)
	_nav["go"] = go
	var cy: = fy + bh2 + 9.0
	var on: = _seen() == _notes_version() and _notes_version() != ""
	var tick: = TextureButton.new()
	tick.position = Vector2(x0 + 2.0, cy + floorf((_pp + 4.0 - 16.0) * 0.5))
	tick.size = Vector2(16, 16)
	tick.focus_mode = Control.FOCUS_NONE
	tick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var look: = func(v: bool):
		tick.texture_normal = Classic.sprite("checkbox_2" if v else "checkbox_0")
		tick.texture_hover = Classic.sprite("checkbox_5" if v else "checkbox_3")
	look.call(on)
	tick.pressed.connect( func():
		var v: = _seen() != _notes_version()
		_set_hidden(v)
		look.call(v))
	_win.add_child(tick)
	_tick = tick
	var hint: = "Esc or Enter also closes this"
	var hint_w: = plain.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x + 1.0
	_wtext("Don't show this again until the next update", Rect2(x0 + 24.0, cy, iw - 24.0 - hint_w - 14.0, _pp + 4.0), UiStyle.TEXT, "p12", _pp)
	_wtext(hint, Rect2(x0 + iw - 2.0 - hint_w, cy, hint_w, _pp + 4.0), UiStyle.MUTED, "p12", _pp, HORIZONTAL_ALIGNMENT_RIGHT)
	var size: = Vector2(w, cy + _pp + 4.0 + 14.0)
	_win.size = size
	_win.set_meta("design_size", size)
	var cap: = Polished.frame(_win, size, "Welcome to Skull Slayer", close, foot_y)
	labels.append(cap)
	_win.move_child(_win.get_child(_win.get_child_count() - 3), 0)






func _build_new() -> void :
	_clear_win()
	var w: = W_LARGE if _big else W
	var x0: = 15.0
	var iw: = w - 30.0
	var bold: = UiFont.get_scaled("b12")
	var plain: = UiFont.get_scaled("p12")
	var head_col: = Polished.GOLD.lerp(UiStyle.HEAD, 0.35)

	var hp: = 32 if _big else 24
	var by: = 42.0
	var sub: = _wrap(NEW_SUB, iw - 24.0, _pp, "p12")
	var chip_h: = _tp + 8.0
	var bh: = 10.0 + hp + 6.0 + sub.size() * (_pp + 2.0) + 8.0 + chip_h + 10.0
	var well: = Panel.new()
	well.position = Vector2(x0, by)
	well.size = Vector2(iw, bh)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(well)
	var clip: = Control.new()
	clip.position = Vector2(x0 + 2.0, by + 2.0)
	clip.size = Vector2(iw - 4.0, bh - 4.0)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(clip)
	_pic(clip, _tex(BANNER), Rect2(Vector2.ZERO, clip.size), TextureRect.STRETCH_KEEP_ASPECT_COVERED).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var shade: = TextureRect.new()
	var g: = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color(0.055, 0.043, 0.03, 0.92), Color(0.055, 0.043, 0.03, 0.6), Color(0.055, 0.043, 0.03, 0.05)])
	var gt: = GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.size = clip.size
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(shade)
	var ty: = by + 10.0
	_wtext(NEW_HEAD, Rect2(x0 + 12.0, ty, iw - 24.0, hp + 2.0), Color(1, 1, 1), "b12", hp)
	ty += hp + 6.0
	for line in sub:
		_wtext(str(line), Rect2(x0 + 12.0, ty, iw - 24.0, _pp + 2.0), UiStyle.HEAD, "p12", _pp)
		ty += _pp + 2.0
	var cx: = x0 + 12.0
	for c in NEW_CHIPS:
		cx += _badge(str(c), Rect2(cx, ty + 8.0, 0, chip_h), false) + 6.0

	var hy: = by + bh + 8.0
	var hw: = _wtext("Where to go", Rect2(x0 + 2.0, hy, 0, _bp + 4.0), head_col, "b12", _bp).size.x
	_wtext("You start in the Floating Bastion, up in the sky", Rect2(x0 + hw + 16.0, hy + 2.0, iw - hw - 18.0, _bp + 2.0), UiStyle.MUTED, "p12", _pp, HORIZONTAL_ALIGNMENT_RIGHT)
	var gy: = hy + _bp + 10.0
	var cw: = floorf((iw - 3.0 * CARD_GAP) / 4.0)
	var inner: = cw - 16.0
	var ch: = 0.0
	for c in NEW_CARDS:
		var t: = _wrap(str(c[1]), inner, _tp, "b12").size()
		var d: = _wrap(str(c[2]), inner, _pp, "p12").size()
		ch = maxf(ch, NEW_STRIP + 6.0 + 7.0 + _tp + 4.0 + 8.0 + t * (_tp + 2.0) + 3.0 + d * (_pp + 2.0) + 8.0)
	for i in NEW_CARDS.size():
		_new_card(NEW_CARDS[i], Rect2(x0 + i * (cw + CARD_GAP), gy, cw, ch))

	var ry: = gy + ch + 8.0
	var row_h: = _pp + 4.0
	var cmd_w: = 0.0
	var txt_w: = 0.0
	for h in NEW_HELP:
		cmd_w = maxf(cmd_w, bold.get_string_size(str(h[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, _tp).x)
		txt_w = maxf(txt_w, plain.get_string_size(str(h[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x)
	var help_w: = ceilf(maxf(12.0 + cmd_w + 12.0 + txt_w + 12.0, 24.0 + bold.get_string_size("Need help?", HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x))
	var lw: = iw - help_w - CARD_GAP
	var steps: = []
	var lines_n: = 0
	for st in NEW_STEPS:
		var head: = str(st[0]) + ":"
		var head_w: = ceilf(bold.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, _tp).x)
		var words: = _wrap(str(st[1]), lw - 10.0 - 22.0 - head_w - 6.0 - 10.0, _pp, "p12")
		steps.append([head, head_w, words])
		lines_n += maxi(words.size(), 1)
	var box_h: = maxf(6.0 + _bp + 4.0 + 6.0 + lines_n * row_h + 8.0, 6.0 + _bp + 4.0 + 6.0 + NEW_HELP.size() * row_h + 8.0)
	for b in [[x0, lw], [x0 + lw + CARD_GAP, help_w]]:
		var p: = Panel.new()
		p.position = Vector2(b[0], ry)
		p.size = Vector2(b[1], box_h)
		p.add_theme_stylebox_override("panel", Polished.box(false, true))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_win.add_child(p)
	_wtext("First steps", Rect2(x0 + 10.0, ry + 6.0, lw - 20.0, _bp + 4.0), head_col, "b12", _bp)
	var sy: = ry + 6.0 + _bp + 4.0 + 6.0
	for st in steps:
		var box: = TextureRect.new()
		box.texture = Classic.sprite("checkbox_0")
		box.position = Vector2(x0 + 10.0, sy + floorf((row_h - 16.0) * 0.5))
		box.size = Vector2(16, 16)
		box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_win.add_child(box)
		var hx: = x0 + 10.0 + 22.0
		_wtext(str(st[0]), Rect2(hx, sy, float(st[1]) + 1.0, row_h), Polished.ORANGE, "b12", _tp)
		var wx: = hx + float(st[1]) + 6.0
		for line in st[2]:
			_wtext(str(line), Rect2(wx, sy, x0 + lw - 10.0 - wx, row_h), UiStyle.TEXT, "p12", _pp)
			sy += row_h
	var px: = x0 + lw + CARD_GAP
	_wtext("Need help?", Rect2(px + 10.0, ry + 6.0, help_w - 20.0, _bp + 4.0), head_col, "b12", _bp)
	var qy: = ry + 6.0 + _bp + 4.0 + 6.0
	for h in NEW_HELP:
		_wtext(str(h[0]), Rect2(px + 12.0, qy, cmd_w + 1.0, row_h), Polished.ORANGE, "b12", _tp)
		_wtext(str(h[1]), Rect2(px + 12.0 + cmd_w + 12.0, qy, help_w - cmd_w - 36.0, row_h), UiStyle.TEXT, "p12", _pp)
		qy += row_h

	var foot_y: = ry + box_h + 9.0
	var fy: = foot_y + 11.0
	var bh2: = _bp + _pp + 14.0
	var sub2: = "Controls and guides"
	var tw2: = maxf(bold.get_string_size("How to play", HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x, plain.get_string_size(sub2, HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x)
	var pw: = ceilf(bh2 * 1.3 + tw2 + 12.0)
	_side_plate("help", "How to play", sub2, "help", Rect2(x0 + 2.0, fy, pw, bh2))
	var go: = MainMenu.Plate.new()
	go.polished = true
	go.go = true
	go.title = "Let's go"
	go.s = 0.5
	go.title_cap = _bp
	var gw: = maxf(150.0, ceilf(bold.get_string_size(go.title, HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x + 40.0))
	go.position = Vector2(x0 + iw - 2.0 - gw, fy)
	go.size = Vector2(gw, bh2)
	go.pressed.connect(close)
	_win.add_child(go)
	_nav["go"] = go
	var hint: = "Esc or Enter also closes this"
	var hx2: = x0 + 2.0 + pw + 12.0
	_wtext(hint, Rect2(hx2, fy, go.position.x - 12.0 - hx2, bh2), UiStyle.MUTED, "p12", _pp)
	var size: = Vector2(w, fy + bh2 + 14.0)
	_win.size = size
	_win.set_meta("design_size", size)
	var cap: = Polished.frame(_win, size, "Welcome to Skull Slayer", close, foot_y)
	labels.append(cap)
	_win.move_child(_win.get_child(_win.get_child_count() - 3), 0)



func _new_card(c: Array, r: Rect2) -> void :
	var card: = Panel.new()
	card.position = r.position
	card.size = r.size
	card.add_theme_stylebox_override("panel", Polished.box(false, true))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(card)
	var strip: = Panel.new()
	strip.position = Vector2(4, 4)
	strip.size = Vector2(r.size.x - 8.0, NEW_STRIP)
	strip.add_theme_stylebox_override("panel", Polished.box(false, true))
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	var pics: Array = c[3]
	var gap: = 3.0
	var sw: = floorf((strip.size.x - 8.0 - (pics.size() - 1) * gap) / pics.size())
	for i in pics.size():
		var path: = "res://assets/" + str(pics[i])
		var tex: = _tex(path)
		if tex == null:
			continue
		var slot: = Rect2(Vector2(4.0 + i * (sw + gap), 4.0), Vector2(sw, NEW_STRIP - 8.0))
		if path.contains("/items/"):
			var k: = maxf(1.0, floorf(minf(slot.size.x / tex.get_width(), slot.size.y / tex.get_height())))
			var sz: = Vector2(tex.get_width(), tex.get_height()) * k
			_pic(strip, tex, Rect2((slot.position + (slot.size - sz) * 0.5).floor(), sz), TextureRect.STRETCH_SCALE)
		elif path.contains("/slayer/"):
			_pic(strip, tex, slot, TextureRect.STRETCH_KEEP_ASPECT_CENTERED).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		else:
			var hold: = Control.new()
			hold.position = slot.position
			hold.size = slot.size
			hold.clip_contents = true
			hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strip.add_child(hold)
			_pic(hold, tex, Rect2(Vector2.ZERO, slot.size), TextureRect.STRETCH_KEEP_ASPECT_COVERED).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var inner: = r.size.x - 16.0
	var y: = NEW_STRIP + 6.0 + 7.0
	_badge(str(c[0]), Rect2(8, y, 0, _tp + 4.0), false, card, inner)
	y += _tp + 4.0 + 8.0
	for line in _wrap(str(c[1]), inner, _tp, "b12"):
		_wtext(str(line), Rect2(8, y, inner, _tp + 2.0), UiStyle.HEAD, "b12", _tp, HORIZONTAL_ALIGNMENT_LEFT, card)
		y += _tp + 2.0
	y += 3.0
	for line in _wrap(str(c[2]), inner, _pp, "p12"):
		_wtext(str(line), Rect2(8, y, inner, _pp + 2.0), UiStyle.MUTED, "p12", _pp, HORIZONTAL_ALIGNMENT_LEFT, card)
		y += _pp + 2.0



func _card(it: Dictionary, r: Rect2) -> void :
	var kind: = _kind(it)
	var card: = Panel.new()
	card.position = r.position
	card.size = r.size
	card.add_theme_stylebox_override("panel", Polished.box(false, true))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(card)
	var tag: = str(it.get("tag", ""))
	var well: = Control.new()
	well.position = Vector2(3, 3)
	well.size = Vector2(r.size.x - 6.0, PIC)
	well.clip_contents = true
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(well)
	var path: = _art_path(tag, kind)
	var tex: = _tex(path)
	if tex != null:
		if path.contains("/places/"):
			_pic(well, tex, Rect2(Vector2.ZERO, well.size), TextureRect.STRETCH_KEEP_ASPECT_COVERED).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		elif tex.get_height() <= 64:
			var k: = maxf(1.0, floorf(minf((PIC - 6.0) / tex.get_height(), 2.0)))
			var sz: = Vector2(tex.get_width(), tex.get_height()) * k
			_pic(well, tex, Rect2(((well.size - sz) * 0.5).floor(), sz), TextureRect.STRETCH_SCALE)
		else:
			_pic(well, tex, Rect2(Vector2(4, 3), well.size - Vector2(8, 6)), TextureRect.STRETCH_KEEP_ASPECT_CENTERED).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var inner: = r.size.x - 16.0
	var y: = PIC + 7.0
	var tagw: = _badge(tag, Rect2(8, y, 0, _tp + 4.0), kind == "fix", card, inner - 4.0)
	var word: String = {"new": "New", "change": "Change", "fix": "Fix"}[kind]
	if UiFont.get_scaled("p12").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x + 8.0 <= inner - tagw:
		_wtext(word, Rect2(8.0 + tagw + 4.0, y, inner - tagw - 4.0, _tp + 4.0), _kind_col(kind), "p12", _pp, HORIZONTAL_ALIGNMENT_RIGHT, card)
	y += _tp + 4.0 + 8.0
	for line in _wrap(_keys(str(it.get("title", ""))), inner, _tp, "b12"):
		_wtext(str(line), Rect2(8, y, inner, _tp + 2.0), UiStyle.HEAD, "b12", _tp, HORIZONTAL_ALIGNMENT_LEFT, card)
		y += _tp + 2.0
	y += 3.0
	for line in _wrap(_keys(str(it.get("detail", ""))), inner, _pp, "p12"):
		_wtext(str(line), Rect2(8, y, inner, _pp + 2.0), UiStyle.MUTED, "p12", _pp, HORIZONTAL_ALIGNMENT_LEFT, card)
		y += _pp + 2.0



func _card_h(it: Dictionary, cw: float) -> float:
	var inner: = cw - 16.0
	var t: = _wrap(_keys(str(it.get("title", ""))), inner, _tp, "b12").size()
	var d: = _wrap(_keys(str(it.get("detail", ""))), inner, _pp, "p12").size()
	return PIC + 7.0 + _tp + 4.0 + 8.0 + t * (_tp + 2.0) + 3.0 + d * (_pp + 2.0) + 8.0


func _kind_col(kind: String) -> Color:
	return {"new": Polished.GOLD.lerp(UiStyle.HEAD, 0.35), "change": UiStyle.HEAD, "fix": FIX_RED}.get(kind, UiStyle.HEAD)



func _art_path(tag: String, kind: String) -> String:
	return "res://assets/" + str(TAG_ART.get(tag, KIND_ART.get(kind, KIND_ART["new"])))


func _tex(path: String) -> Texture2D:
	if not _texs.has(path):

		var later: ImageTexture = preload("res://web_files.gd").picture(path) if OS.has_feature("web") else null
		var img: = preload("res://asset_bundle.gd").image(path) if later == null else null
		_texs[path] = later if later != null else (ImageTexture.create_from_image(img) if img != null else null)
	return _texs[path]


func _pic(parent: Control, tex: Texture2D, r: Rect2, stretch: TextureRect.StretchMode) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = stretch
	t.position = r.position
	t.size = r.size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t




func _badge(text: String, r: Rect2, red: bool, parent: Control = null, most: = 0.0) -> float:
	var f: = UiFont.get_scaled("b12")
	var bw: = maxf(r.size.x, ceilf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tp).x) + 12.0)
	if most > 0.0:
		bw = minf(bw, most)
	var p: = Panel.new()
	p.position = r.position
	p.size = Vector2(bw, r.size.y)
	p.add_theme_stylebox_override("panel", Polished.box())
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent != null else _win).add_child(p)
	if red:
		var t: = ColorRect.new()
		t.color = Color(0.42, 0.07, 0.05, 0.85)
		t.position = Vector2(2, 2)
		t.size = p.size - Vector2(4, 4)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(t)
	_wtext(text, Rect2(r.position.x + 5.0, r.position.y, bw - 10.0, r.size.y), Color(1, 0.97, 0.92) if red else Polished.GOLD, "b12", _tp, HORIZONTAL_ALIGNMENT_CENTER, parent)
	return bw




func _side_plate(kind: String, title: String, sub: String, icon: String, r: Rect2, on: = Callable()) -> MainMenu.Plate:
	var p: = MainMenu.Plate.new()
	p.polished = true
	p.kind = icon
	p.s = 0.5
	p.row_px = Vector2i(_bp, _pp)
	p.position = r.position
	p.size = r.size
	_win.add_child(p)
	_nav[kind] = p
	var x: = r.size.y * 1.3
	var top: = floorf((r.size.y - (_bp + _pp + 4.0)) * 0.5)
	var t: = _wtext(title, Rect2(x, top, r.size.x - x - 6.0, _bp + 2.0), Polished.ORANGE, "b12", _bp, HORIZONTAL_ALIGNMENT_LEFT, p)
	_wtext(sub, Rect2(x, top + _bp + 2.0, r.size.x - x - 6.0, _pp + 2.0), UiStyle.TEXT, "p12", _pp, HORIZONTAL_ALIGNMENT_LEFT, p)
	p.mouse_entered.connect( func(): t.label_settings.font_color = Polished.GOLD)
	p.mouse_exited.connect( func(): t.label_settings.font_color = Polished.ORANGE)
	if on.is_valid():
		p.pressed.connect(on)
	elif kind == "help":
		p.pressed.connect( func():
			_page = "help"
			_layout())
	else:
		p.pressed.connect(_report_bug)
	return p


func _small_plate(kind: String, text: String, r: Rect2) -> MainMenu.Plate:
	var p: = MainMenu.Plate.new()
	p.polished = true
	p.title = text
	p.s = 0.5
	p.title_cap = _bp
	p.position = r.position
	p.size = r.size
	_win.add_child(p)
	_nav[kind] = p
	return p



func _wtext(text: String, r: Rect2, col: Color, kind: String, px: int, align: = HORIZONTAL_ALIGNMENT_LEFT, parent: Control = null) -> Label:
	var l: = Label.new()
	var ls: = LabelSettings.new()
	ls.font = UiFont.get_scaled(kind)
	ls.font_size = px
	ls.font_color = col
	ls.shadow_color = Color(0, 0, 0)
	ls.shadow_offset = Vector2(1, 1)
	l.label_settings = ls
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("px", px)
	l.position = r.position
	l.size = Vector2(r.size.x if r.size.x > 0.0 else ceilf(ls.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 1.0, r.size.y)
	(parent if parent != null else _win).add_child(l)
	labels.append(l)
	return l



func _wrap(text: String, width: float, px: int, kind: String) -> Array:
	var f: = UiFont.get_scaled(kind)
	var out: Array = []
	var cur: = ""
	for word in text.split(" ", false):
		var t: = word if cur == "" else cur + " " + word
		if cur != "" and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out




func _scale_for(size: Vector2, vp: Vector2) -> float:
	var wide: = (vp.x - 16.0) / size.x
	var room: = minf((vp.y - MARGIN_Y) / size.y, wide)
	var whole: = minf(US.fit(vp), wide)
	if whole <= room and (room < whole * FILL_OVER or whole >= 2.0):
		return whole
	return floorf(room * 20.0) / 20.0



func _place() -> void :
	var vp: = get_viewport().get_visible_rect().size
	var size: Vector2 = _win.get_meta("design_size", Vector2(W, 460))
	var s: = _scale_for(size, vp)
	_win.scale = Vector2(s, s)
	_win.position = ((vp - size * s) * 0.5).round()
	for l in labels:
		if is_instance_valid(l):
			var k: = s * int(l.get_meta("px", 16)) / 16.0
			(l as Label).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if absf(k - roundf(k)) < 0.01 else CanvasItem.TEXTURE_FILTER_LINEAR
	for r in rich:
		if is_instance_valid(r):
			var k2: = s * _pp / 16.0
			(r as RichTextLabel).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if absf(k2 - roundf(k2)) < 0.01 else CanvasItem.TEXTURE_FILTER_LINEAR
	for kind in _nav:
		var p: MainMenu.Plate = _nav[kind]
		var k2: = s * _bp / 16.0
		p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if absf(k2 - roundf(k2)) < 0.01 else CanvasItem.TEXTURE_FILTER_LINEAR
		p.sub_filter = CanvasItem.TEXTURE_FILTER_LINEAR







func _build_help() -> void :
	_clear_win()
	var w: = W_LARGE if _big else W
	var x0: = 15.0
	var iw: = w - 30.0
	var top: = 42.0
	var bold: = UiFont.get_scaled("b12")
	var plain: = UiFont.get_scaled("p12")
	_tab = clampi(_tab, 0, maxi(_guide.size() - 1, 0))

	var th: = _tp + 9.0
	var tw: = 120.0
	for sec in _guide:
		tw = maxf(tw, ceilf(th + 14.0 + bold.get_string_size(str(sec.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, _tp).x))
	for i in _guide.size():
		_help_tab(i, Rect2(x0, top + i * (th + TAB_GAP), tw, th))
	var col_h: = maxf(_guide.size() * (th + TAB_GAP) - TAB_GAP, 300.0)

	var px: = x0 + tw + 8.0
	var pw: = x0 + iw - px
	var well: = Panel.new()
	well.position = Vector2(px, top)
	well.size = Vector2(pw, col_h)
	well.add_theme_stylebox_override("panel", Polished.box(false, true))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(well)
	var tree: = _tex(TREE)
	if tree != null:
		var trh: = roundf(minf(col_h * 0.34, 120.0))
		var trw: = roundf(trh * tree.get_width() / float(tree.get_height()))
		var t: = _pic(_win, tree, Rect2(px + pw - BAR_W - 16.0 - trw, top + col_h - trh - 6.0, trw, trh), TextureRect.STRETCH_SCALE)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		t.modulate = TREE_TINT
	var sec: Dictionary = _guide[_tab] if not _guide.is_empty() else {}
	var title: = str(sec.get("title", "How to play"))
	var hh: = _bp + 6.0
	var tx: = px + 10.0
	var ic: = _tex(_help_art(title))
	if ic != null:
		_icon(_win, ic, Rect2(tx, top + 6.0, hh, hh))
		tx += hh + 6.0
	_wtext(title, Rect2(tx, top + 6.0, px + pw - 10.0 - tx, hh), Polished.GOLD.lerp(UiStyle.HEAD, 0.35), "b12", _bp)
	var rule: = ColorRect.new()
	rule.color = Color(0.8, 0.64, 0.28, 0.35)
	rule.position = Vector2(px + 6.0, top + hh + 10.0)
	rule.size = Vector2(pw - 12.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(rule)

	var sy: = top + hh + 16.0
	var sh: = top + col_h - 6.0 - sy
	var sw: = pw - 10.0 - BAR_W - 8.0
	scroll = ScrollContainer.new()
	scroll.position = Vector2(px + 10.0, sy)
	scroll.size = Vector2(sw, sh)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_win.add_child(scroll)
	grid = Control.new()
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.custom_minimum_size = Vector2(sw, sh)
	scroll.add_child(grid)
	var c: = VBoxContainer.new()
	c.add_theme_constant_override("separation", 4)
	c.custom_minimum_size = Vector2(sw - 4.0, 0)
	c.size = Vector2(sw - 4.0, 0)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(c)
	c.resized.connect( func(): grid.custom_minimum_size = Vector2(sw, maxf(sh, c.size.y + 4.0)))
	CELL = Vector2(0, 3.0 * (_pp + 4.0))
	var bar = preload("res://bank_ui.gd").Bar.new()
	bar.ui = self
	bar.position = Vector2(px + pw - BAR_W - 6.0, sy)
	bar.size = Vector2(BAR_W, sh)
	_win.add_child(bar)
	if _guide.is_empty():
		c.add_child(_rich("The guide is missing (how_to_play.json)."))
	else:
		_section_body(c, sec, sw - 4.0)

	var foot_y: = top + col_h + 9.0
	var fy: = foot_y + 11.0
	var bh2: = _bp + _pp + 14.0
	var bx: = x0 + 2.0
	var go_back: = func():
		_page = "welcome"
		_layout()
	var to_keys: = func():
		close()
		controls_requested.emit()
	for d in [["back", "What's new", "The welcome page", "notes", go_back], ["controls", "All controls", "Settings > Keybinds", "controls", to_keys]]:
		var tw2: = maxf(bold.get_string_size(str(d[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, _bp).x, plain.get_string_size(str(d[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x)
		var bw: = ceilf(bh2 * 1.3 + tw2 + 12.0)
		_side_plate(str(d[0]), str(d[1]), str(d[2]), str(d[3]), Rect2(bx, fy, bw, bh2), d[4])
		bx += bw + 7.0
	var hint: = "Esc or Enter also closes this"
	var hint_w: = plain.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, _pp).x + 1.0
	_wtext(hint, Rect2(x0 + iw - 2.0 - hint_w, fy, hint_w, bh2), UiStyle.MUTED, "p12", _pp, HORIZONTAL_ALIGNMENT_RIGHT)
	var size: = Vector2(w, fy + bh2 + 14.0)
	_win.size = size
	_win.set_meta("design_size", size)
	var cap: = Polished.frame(_win, size, "How to play", close, foot_y)
	labels.append(cap)
	_win.move_child(_win.get_child(_win.get_child_count() - 3), 0)



func _help_tab(i: int, r: Rect2) -> void :
	var p: = MainMenu.Plate.new()
	p.polished = true
	p.s = 0.5
	p.row_px = Vector2i(_tp, _pp)
	p.selected = i == _tab
	p.position = r.position
	p.size = r.size
	_win.add_child(p)
	_nav["tab_%d" % i] = p
	var title: = str(_guide[i].get("title", ""))
	var ih: = r.size.y - 4.0
	var ic: = _tex(_help_art(title))
	if ic != null:
		_icon(p, ic, Rect2(5.0, 2.0, ih, ih))
	var col: = Polished.GOLD if p.selected else Polished.ORANGE
	var l: = _wtext(title, Rect2(ih + 9.0, 0, r.size.x - ih - 13.0, r.size.y), col, "b12", _tp, HORIZONTAL_ALIGNMENT_LEFT, p)
	p.mouse_entered.connect( func(): l.label_settings.font_color = Polished.GOLD)
	p.mouse_exited.connect( func(): l.label_settings.font_color = col)
	p.pressed.connect( func():
		_tab = i
		_rebuild())



func _help_art(title: String) -> String:
	return "res://assets/" + str(HELP_ART.get(title, HELP_ART["Getting started"]))



func _icon(parent: Control, tex: Texture2D, r: Rect2) -> TextureRect:
	var k: = minf(1.0, minf(r.size.x / tex.get_width(), r.size.y / tex.get_height()))
	var sz: = (Vector2(tex.get_width(), tex.get_height()) * k).round()
	var t: = _pic(parent, tex, Rect2((r.position + (r.size - sz) * 0.5).round(), sz), TextureRect.STRETCH_SCALE)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return t



func _section_body(c: VBoxContainer, sec: Dictionary, width: float) -> void :
	var first: = true
	for blk in sec.get("blocks", []):
		if not (blk is Dictionary):
			continue
		if blk.has("h"):
			if not first:
				_gap(c, 4.0)
			c.add_child(_line(str(blk["h"]), Polished.GOLD.lerp(UiStyle.HEAD, 0.35), "b12", _tp))
		elif blk.has("p"):
			c.add_child(_rich(str(blk["p"])))
		elif blk.has("b"):
			for t in blk["b"]:
				c.add_child(_bullet(str(t)))
		elif blk.has("keys"):
			c.add_child(_key_list())
		elif blk.has("commands"):
			_command_list(c)
		elif blk.has("emojis"):
			c.add_child(_emoji_grid(str(blk["emojis"]), width))
		first = false


func _gap(c: Container, h: float) -> void :
	var g: = Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(g)



func _line(text: String, col: Color, kind: String, px: int) -> Label:
	var l: = Label.new()
	var ls: = LabelSettings.new()
	ls.font = UiFont.get_scaled(kind)
	ls.font_size = px
	ls.font_color = col
	ls.shadow_color = Color(0, 0, 0)
	ls.shadow_offset = Vector2(1, 1)
	l.label_settings = ls
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(0, px + 4.0)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("px", px)
	labels.append(l)
	return l



func _bullet(text: String) -> HBoxContainer:
	var line: = HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	var hold: = Control.new()
	hold.custom_minimum_size = Vector2(6, 0)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot_y: = floorf((_pp + 2.0) * 0.5) - 1.0
	for d in [[Vector2(1, dot_y + 1.0), Color(0, 0, 0, 0.9)], [Vector2(0, dot_y), Polished.GOLD]]:
		var dot: = ColorRect.new()
		dot.color = d[1]
		dot.position = d[0]
		dot.size = Vector2(3, 3)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.add_child(dot)
	line.add_child(hold)
	line.add_child(_rich(text))
	return line



func _rich(text: String, col: = UiStyle.TEXT) -> RichTextLabel:
	var r: = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_theme_font_override("normal_font", UiFont.get_scaled("p12"))
	r.add_theme_font_override("bold_font", UiFont.get_scaled("b12"))
	r.add_theme_font_size_override("normal_font_size", _pp)
	r.add_theme_font_size_override("bold_font_size", _pp)
	r.add_theme_color_override("default_color", col)
	r.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	r.add_theme_constant_override("shadow_offset_x", 1)
	r.add_theme_constant_override("shadow_offset_y", 1)
	r.add_theme_constant_override("line_separation", 2)
	var t: = _keys(text).replace("[", "[lb]")
	r.text = _bold_re.sub(t, "[b][color=#%s]$1[/color][/b]" % Polished.GOLD.to_html(false), true)
	r.set_meta("px", _pp)
	rich.append(r)
	return r



func set_commands(rows: Array) -> void :
	_cmds = rows
	if visible and _page == "help":
		_rebuild()



func _command_list(c: VBoxContainer) -> void :
	if _cmds.is_empty():
		c.add_child(_rich("Not loaded yet: type /help in the chat box.", UiStyle.MUTED))
		return
	var group: = ""
	for row in _cmds:
		if not (row is Array) or row.size() < 3:
			continue
		if str(row[0]) != group:
			group = str(row[0])
			_gap(c, 4.0)
			c.add_child(_line(group, Polished.GOLD.lerp(UiStyle.HEAD, 0.35), "b12", _tp))
		c.add_child(_bullet("**%s**  %s" % [str(row[1]).replace("*", ""), str(row[2])]))




func _emoji_grid(kind: String, width: float) -> GridContainer:
	var words: = []
	if kind == "custom":
		var raw = JSON.parse_string(FileAccess.get_file_as_string("res://emojis_custom.json"))
		words = (raw as Dictionary).keys() if raw is Dictionary else []
	else:
		words = Emojis.CODES.keys()
	var f: = UiFont.get_scaled("b12")
	var cell_w: = 0.0
	for w in words:
		cell_w = maxf(cell_w, 26.0 + f.get_string_size(str(w), HORIZONTAL_ALIGNMENT_LEFT, -1, _tp).x + 2.0)
	var grid2: = GridContainer.new()
	grid2.columns = maxi(1, int((width + 8.0) / (cell_w + 8.0)))
	grid2.add_theme_constant_override("h_separation", 8)
	grid2.add_theme_constant_override("v_separation", 4)
	for w in words:
		var key: = Emojis.key_for(str(w))
		var tex: = Emojis.texture(key) if key != "" else null
		if tex == null:
			continue
		var cell: = HBoxContainer.new()
		cell.custom_minimum_size = Vector2(cell_w, 0)
		cell.add_theme_constant_override("separation", 6)
		var pic: = TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(18, 18)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(pic)
		var l: = _line(str(w), Polished.GOLD, "b12", _tp)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(l)
		grid2.add_child(cell)
	return grid2



func _key_list() -> Control:
	var list: = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	var caps_w: = 0.0
	var rows: = []
	for k in KEYS:
		var names: = []
		for id in k[0]:
			var n: = Binds.key_name(str(id))
			if n != "":
				names.append(n)
		if names.is_empty():
			continue
		var w: = 0.0
		for n in names:
			w += _keycap_w(str(n)) + 3.0
		caps_w = maxf(caps_w, w)
		rows.append([names, str(k[1])])
	for row in rows:
		var cell: = HBoxContainer.new()
		cell.add_theme_constant_override("separation", 8)
		var caps: = HBoxContainer.new()
		caps.custom_minimum_size = Vector2(caps_w, 0)
		caps.add_theme_constant_override("separation", 3)
		for n in row[0]:
			caps.add_child(_keycap(str(n)))
		cell.add_child(caps)
		var what: = _rich(str(row[1]))
		what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(what)
		list.add_child(cell)
	return list


func _keycap_w(text: String) -> float:
	return maxf(_tp + 8.0, ceilf(UiFont.get_scaled("b12").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tp).x) + 10.0)



func _keycap(text: String) -> Panel:
	var p: = Panel.new()
	p.add_theme_stylebox_override("panel", Polished.box(false, true))
	p.custom_minimum_size = Vector2(_keycap_w(text), _tp + 8.0)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: = _line(text, Color(0.95, 0.9, 0.7), "b12", _tp)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(1, 0)
	l.size = p.custom_minimum_size - Vector2(2, 0)
	l.custom_minimum_size = Vector2.ZERO
	p.add_child(l)
	return p





func _input(event: InputEvent) -> void :
	if not visible or not (event is InputEventKey):
		return
	if event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
		close()
	get_viewport().set_input_as_handled()

extends Control





signal closed

const MOD: = "mod_boss_guide"
const Mods: = preload("res://mods.gd")
const Win: = preload("res://osrs_window.gd")
const Polished: = preload("res://polished_ui.gd")
const Bundle: = preload("res://asset_bundle.gd")
const Art: = preload("res://activity_art.gd")
const Find: = preload("res://item_find_ui.gd")
const Prices: = preload("res://item_prices.gd")
const Tracker: = preload("res://loot_tracker_ui.gd")
const Beam: = preload("res://loot_beam.gd")
const Tags: = preload("res://inventory_extras.gd")
const SIZE: = Vector2(704, 452)
const PICK: = Rect2(16, 41, 226, 31)
const FACTS: = Rect2(16, 78, 226, 358)
const SORT: = Rect2(548, 41, 140, 31)
const TABS: = [["Drops", Rect2(248, 41, 142, 31)], ["Loot simulator", Rect2(394, 41, 142, 31)]]
const KILLS: = [1, 10, 100, 1000]
const KILL_BAR: = 37.0
const SIM_WAIT: = 400
const SLOT: = Vector2(46, 38)
const SLOT_STEP: = Vector2(52, 44)
const SLOTS: = 8
const DROPS: = Rect2(248, 78, 440, 358)
const SEARCH: = Rect2(16, 41, 672, 31)
const CARDS: = Rect2(16, 78, 672, 358)
const CARD: = Vector2(104, 102)
const STEP: = Vector2(107, 106)
const ACROSS: = 6
const ROW_H: = 35.0
const ODDS_W: = 92.0
const BAR: = 16.0
const THUMB: = Vector2i(282, 180)
const PORTRAIT: = Vector2i(600, 336)
const COINS: = 995
const WHITE: = Color(1, 1, 1)
const YELLOW: = Color(1, 1, 0)
const GREY: = Color("b9ad98")
const NOTE: = Color("d99a6c")
const RARE: = [[1.0 / 500, Color("ff5fd2")], [1.0 / 99, Color("ffb83f")], [1.0 / 20, YELLOW]]

const PICTURES: = {"dagannoth_prime": "activities/dagannoth_kings", "dagannoth_rex": "activities/dagannoth_kings", "dagannoth_supreme": "activities/dagannoth_kings", 
	"revenant_maledictus": "places/revenant_caves"}
const WEAK: = ["None", "Wind", "Water", "Earth", "Fire"]

const GRIDS: = [
	["Combat stats", [[["attack", "skill_attack", "Attack level"], ["strength", "skill_strength", "Strength level"], ["defence", "skill_defence", "Defence level"], 
		["magic", "skill_magic", "Magic level"], ["ranged", "skill_ranged", "Ranged level"]]]], 
	["Attack bonuses", [[["b_attack", "skill_attack", "Attack bonus"], ["b_strength", "skill_strength", "Strength bonus"], ["b_magic", "skill_magic", "Magic attack bonus"], 
		["b_magicdmg", "items/1381", "Magic damage bonus"], ["b_ranged", "skill_ranged", "Ranged attack bonus"], ["b_rangedstr", "items/892", "Ranged strength bonus"]]]], 
	["Defence bonuses", [[["d_stab", "items/1205", "Stab defence"], ["d_slash", "items/1333", "Slash defence"], ["d_crush", "items/1434", "Crush defence"], ["d_magic", "skill_magic", "Magic defence"]], 
		[["d_light", "items/11230", "Light ranged defence"], ["d_standard", "items/892", "Standard ranged defence"], ["d_heavy", "items/9144", "Heavy ranged defence"]]]]]

var items_ui: Control
var prices: Node
var side: Node
var ask: = Callable()
var boss: = ""
var rarest: = true
var sim: = false
var kills: = 0
var _sim: = {}
var _sim_asked: = 0
var _sim_due: = false
var _worth: Label
var search: LineEdit
var labels: Array = []
var pages: = {}
var _names: = {}
var _order: Array = []
var _top: Control
var _body: Control
var _later: Array = []
var _next: = 0
var _into: Control
var _scroll: ScrollContainer
var _right: = DROPS
var _pics: = {}
var _want: Array = []
var _task: = -1
var _task_for: = ""
var _task_image: Image
var _priced: Array = []
var _outlined: Array = []
static var _outlines: = {}
var _asked_at: = 0


func _ready() -> void :
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 80
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	Polished.frame(self, SIZE, "Boss Guide", close)
	search = LineEdit.new()
	search.position = SEARCH.position
	search.size = SEARCH.size
	search.placeholder_text = "Type a boss's name..."
	search.max_length = 40
	search.clear_button_enabled = true
	search.add_theme_font_override("font", Win.UiFont.get_font("p12"))
	search.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "focus"]:
		search.add_theme_stylebox_override(state, Polished.box(state == "focus", true))
	search.text_changed.connect( func(_t): _build())
	search.text_submitted.connect( func(_t):
		if not found().is_empty():
			pick(found()[0]))
	add_child(search)
	_top = _holder()
	_body = _holder()


func is_open() -> bool:
	return visible


func toggle() -> void :
	if visible:
		close()
	else:
		open()


func open() -> void :
	if visible:
		return
	place(get_viewport_rect().size)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_free_mouse.call_deferred()
	if _names.is_empty():
		_send("bossbook")
	if boss != "":
		_send("bossbook " + boss)
	search.text = ""
	_build()


func close() -> void :
	if visible:
		search.release_focus()
		visible = false
		_no_sim()
		pages.clear()
		closed.emit()


func on_setting(key: String, value) -> void :
	if key == MOD and not bool(value):
		close()
	elif key == "bg_wiki" and visible:
		_build()



func on_book(m: Dictionary) -> void :
	if m.has("open"):
		open()
		if str(m["open"]) != "":
			pick(str(m["open"]))
		else:
			boss = ""
			search.text = str(m["find"])
			_build()
	elif m.has("list"):
		for r in m["list"]:
			_names[str(r[0])] = str(r[1])
		_order = _names.keys()
		_order.sort_custom( func(a, b): return _sort_name(a) < _sort_name(b))
		if visible and boss == "":
			_build()
	elif m.has("loot"):
		if visible and boss == str(m["k"]) and kills == int(m["n"]):
			_sim = m
			_sim_asked = 0
			if sim:
				_build()
	else:
		pages[str(m["k"])] = m
		if visible and boss == str(m["k"]):
			_build()


func place(vp: Vector2) -> void :
	var f: = preload("res://window_fit.gd").fit(SIZE, vp)
	var s: float = minf(f["scale"], (vp.y - 48.0) / SIZE.y)
	scale = Vector2(s, s)
	var pos: Vector2 = f["pos"]
	pos.y = clampf((vp.y - SIZE.y * s) * 0.5, 24.0, maxf(24.0, vp.y - SIZE.y * s - 24.0))
	pos.x = clampf(pos.x, 0.0, maxf(0.0, vp.x - SIZE.x * s))
	position = pos.round()


func _send(line: String) -> void :
	_asked_at = Time.get_ticks_msec()
	if ask.is_valid():
		ask.call(line)


func _free_mouse() -> void :
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_d: float) -> void :
	_take_picture()
	if not visible:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not _later.is_empty():
		_more(_later.size(), true)
	_next_picture()
	if _sim_due and Time.get_ticks_msec() - _asked_at >= SIM_WAIT:
		_sim_due = false
		_sim_asked = Time.get_ticks_msec()
		_send("bossbook %s %d" % [boss, kills])
	if _sim_asked > 0 and Time.get_ticks_msec() - _sim_asked > 5000:
		_sim_asked = 0
		_sim = {}
		if sim:
			_build(true)
	if _asked_at > 0 and Time.get_ticks_msec() - _asked_at > 5000:
		_asked_at = 0
		if _waiting():
			_build(true)


func _input(event: InputEvent) -> void :
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func pick(key: String) -> void :
	boss = key
	_no_sim()
	search.release_focus()
	if not pages.has(key):
		_send("bossbook " + key)
	_build()



func roll(n: int) -> void :
	if n == kills and (_sim_due or _sim_asked > 0):
		return
	kills = n
	_sim_due = true
	_sim_asked = 0
	if not sim or _sim.is_empty():
		sim = true
		_build()


func _no_sim() -> void :
	sim = false
	kills = 0
	_sim = {}
	_sim_asked = 0
	_sim_due = false



func found() -> Array:
	var q: = search.text.strip_edges().to_lower()
	return _order.filter( func(k): return q == "" or String(_names[k]).to_lower().contains(q))


func _sort_name(key: String) -> String:
	return String(_names[key]).to_lower().trim_prefix("the ")


func _waiting() -> bool:
	return _names.is_empty() if boss == "" else not pages.has(boss)


func _build(gone: = false) -> void :
	for c in _top.get_children() + _body.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	labels.clear()
	_later.clear()
	_want.clear()
	_priced.clear()
	_outlined.clear()
	_scroll = null
	_worth = null
	search.visible = boss == ""
	var wait: = "The server did not answer. Close this window and try again in a moment." if gone else "Asking the server..."
	if boss == "":
		_well(CARDS)
		if _names.is_empty():
			_para(_body, wait, CARDS.position.x + 20, 226, CARDS.size.x - 40, GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_cards()
		search.grab_focus.call_deferred()
		return
	_boss_button()
	_well(FACTS)
	var can: bool = pages.has(boss) and pages[boss].has("sim")
	_right = Rect2(DROPS.position, DROPS.size - Vector2(0, KILL_BAR if can else 0.0))
	_well(_right)
	if not pages.has(boss):
		_para(_body, wait, DROPS.position.x + 20, 226, DROPS.size.x - 40, GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		return
	_facts(pages[boss])
	_tabs()
	if can:
		_kill_buttons()
	if sim:
		_simulator(can, gone)
	else:
		_drops(pages[boss])




func _cards() -> void :
	_scroll = _scroller(CARDS)
	_into = _inner(_scroll)
	_later = found()
	_next = 0
	if _later.is_empty():
		_para(_into, "No boss has that name.", 8, 6, CARDS.size.x - 40, GREY)
	_into.custom_minimum_size = Vector2(_scroll.size.x - BAR, maxf(30, ceilf(_later.size() / float(ACROSS)) * STEP.y))
	_more(ACROSS * 4)


func _card(key: String, n: int) -> void :
	var b: = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.position = Vector2(4 + n % ACROSS * STEP.x, 4 + n / ACROSS * STEP.y)
	b.size = CARD
	Polished.button(b)
	b.pressed.connect(pick.bind(key))
	_into.add_child(b)
	_art(b, Rect2(5, 5, 94, 60), key, THUMB)
	var from: = labels.size()
	var h: = _para(b, _names[key], 4, 66, 96, Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	labels[from].position.y = 66 + floorf((33 - h) * 0.5)





func _boss_button() -> void :
	var b: = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.position = PICK.position
	b.size = PICK.size
	b.tooltip_text = "Choose another boss"
	Polished.button(b)
	b.pressed.connect( func():
		boss = ""
		search.text = ""
		_build())
	_top.add_child(b)
	_art(b, Rect2(6, 2, 28, 27), boss, THUMB)
	var nm: = String(_names.get(boss, ""))
	var bold: bool = Win.UiFont.get_font("b12").get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= 164
	_line(b, nm, Rect2(38, 7, 164, 17), Polished.GOLD, "b12" if bold else "p12")
	_picture(b, Rect2(204, 7, 16, 16), Win.sprite("group_scroll_down"))


func _facts(m: Dictionary) -> void :
	var s: = _scroller(FACTS)
	var box: = _inner(s)
	var w: = s.size.x - BAR - 2
	_art(box, Rect2(2, 0, w - 4, 112), boss, PORTRAIT)
	var y: = 117.0
	var f: Dictionary = m.get("facts", {})
	if f.is_empty():
		y += _para(box, "This is a chest, not one monster, so it has no stats of its own.", 4, y, w - 8, GREY)
		box.custom_minimum_size = Vector2(w, y + 4)
		return
	var hp: = int(m["hp"])
	var wiki_s: float = f["ticks"].to_int() * 0.6
	var speed: = "%s s" % _short(m["sec"]) if float(m["sec"]) > 0.0 else "Varies"
	var poison: String = "Venom" if f["venomous"] == "1" else _yes(f["poisonous"])
	var weak: String = WEAK[clampi(f["weak"].to_int(), 0, 4)]
	for r in [["Level", f["level"]], ["Hitpoints", _ours(Find.commas(hp) if hp > 0 else "", Find.commas(f["hp"].to_int()) if f["hp"] != "" else "")], 
			["Size", "%s x %s" % [f["size"], f["size"]] if f["size"] != "" else ""], ["Attacks", ", ".join(Array(f["styles"].split(",", false)).map( func(t): return t.capitalize()))], 
			["Speed", speed if not _wiki() or wiki_s <= 0.0 or speed == "%s s" % _short(wiki_s) else "%s (wiki %s)" % [speed, _short(wiki_s)]], ["Max hit", f["max"]], ["Aggressive", _yes(f["aggressive"])], 
			["Poisonous", poison], ["Weakness", weak if f["weakpct"].to_int() <= 0 or weak == "None" else "%s, %s%%" % [weak, f["weakpct"]]]]:
		y += _fact(box, r[0], r[1], y, w)
	for g in GRIDS:
		y += _head(box, g[0], y, w)
		for row in g[1]:
			_grid(box, row, f, y, w, g[0] != "Combat stats")
			y += 46
	if f["slayer"] != "" or f["masters"] != "":
		y += _head(box, "Slayer", y, w)
		for r in [["Level", f["slayer"]], ["XP", _thousands(f["slayerxp"])], ["Assigned by", ", ".join(Array(f["masters"].split(",", false)).map( func(t): return t.capitalize()))]]:
			y += _fact(box, r[0], r[1], y, w)
	y += _head(box, "About", y, w)
	for r in [["Released", f["released"]], ["Members", _yes(f["members"])], ["Examine", f["examine"]]]:
		y += _fact(box, r[0], r[1], y, w)
	box.custom_minimum_size = Vector2(w, y + 4)


func _yes(v: String) -> String:
	return "" if v == "" else ("Yes" if v == "1" else "No")



func _thousands(v: String) -> String:
	return v if v == "" else Find.commas(v.to_int()) + (v.substr(v.find(".")) if v.contains(".") else "")


func _short(v) -> String:
	return ("%.2f" % float(v)).trim_suffix("0").trim_suffix("0").trim_suffix(".")



func _ours(here: String, wiki: String) -> String:
	if here == "":
		return "" if wiki == "" else wiki + " (wiki)"
	return here if here == wiki or wiki == "" or not _wiki() else "%s (wiki %s)" % [here, wiki]


func _wiki() -> bool:
	return side == null or bool(side.settings.get("bg_wiki", true))


func _fact(box: Control, title: String, value: String, y: float, w: float) -> float:
	_line(box, title, Rect2(4, y, 82, 17), Polished.ORANGE)
	return maxf(17, _para(box, value if value != "" else "Not known", 88, y, w - 92, WHITE if value != "" else GREY)) + 1


func _head(box: Control, title: String, y: float, w: float) -> float:
	var back: = ColorRect.new()
	back.color = Color("2f281c")
	back.position = Vector2(0, y + 2)
	back.size = Vector2(w, 19)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(back)
	_line(box, title, Rect2(4, y + 3, w - 8, 17), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	return 25.0


func _grid(box: Control, row: Array, f: Dictionary, y: float, w: float, signed: bool) -> void :
	var cw: = floorf(w / row.size())
	for i in row.size():
		var c: = Control.new()
		c.position = Vector2(i * cw, y)
		c.size = Vector2(cw, 44)
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.tooltip_text = row[i][2]
		box.add_child(c)
		var icon: String = row[i][1]
		_picture(c, Rect2(floorf((cw - 24) * 0.5), 0, 24, 24), items_ui.icon_for(icon.trim_prefix("items/").to_int(), 1) if icon.begins_with("items/") else _file(icon))
		var v: String = f[row[i][0]]
		_line(c, "?" if v == "" else ("+" if signed and v.to_int() >= 0 else "") + v, Rect2(0, 26, cw, 17), WHITE, "p12", HORIZONTAL_ALIGNMENT_CENTER)




func _drops(m: Dictionary) -> void :
	var rows: Array = m["rows"].duplicate()
	if rows.is_empty():
		_para(_body, str(m.get("note", "")), DROPS.position.x + 40, 226, DROPS.size.x - 80, NOTE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		return
	_stone("Rarest first" if rarest else "Common first", SORT, false, "Click for the other way round", func():
		rarest = not rarest
		_build())
	rows.sort_custom( func(x, y): return x[1] < y[1] if rarest else x[1] > y[1])
	if prices != null:
		prices.want(rows.map( func(r): return r[0]))
	_scroll = _scroller(_right)
	_into = _inner(_scroll)
	_later = rows
	_next = 0
	var tall: = 0.0
	for r in rows:
		tall += _row_height(r)
	_into.custom_minimum_size = Vector2(_scroll.size.x - BAR, tall)


func _row_height(r: Array) -> float:
	return ROW_H if r[4] == "" else ROW_H + 15



func _drop(r: Array, y: float, dark: bool) -> void :
	var id: = int(r[0])
	var w: = _scroll.size.x - BAR
	var row: = Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.position = Vector2(0, y)
	row.size = Vector2(w, _row_height(r))
	row.tooltip_text = items_ui.item_name(id)
	_into.add_child(row)
	if dark:
		var back: = ColorRect.new()
		back.color = Color("2c261b")
		back.size = row.size
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(back)
	var lo: = int(r[2])
	var hi: = int(r[3])
	_item(row, Rect2(6, floorf((row.size.y - 32) * 0.5), 36, 32), id, hi)
	var name_w: = w - 50 - ODDS_W - 10
	_line(row, items_ui.item_name(id), Rect2(50, 1, name_w, 17), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_LEFT, true)
	var amount: = Find.commas(lo) if lo == hi else "%s to %s" % [Find.commas(lo), Find.commas(hi)]
	var l: = _line(row, amount, Rect2(50, 17, name_w, 17), GREY)
	if id != COINS:
		_priced.append([l, id, amount])
		_price(_priced.back())
	if r[4] != "":
		_line(row, String(r[4]).left(1).to_upper() + String(r[4]).substr(1), Rect2(50, 32, name_w, 17), NOTE, "p12", HORIZONTAL_ALIGNMENT_LEFT, true)
	var p: = float(r[1])
	var colour: = WHITE
	for c in RARE:
		if p < c[0]:
			colour = c[1]
			break
	_line(row, Find.odds(p), Rect2(w - ODDS_W - 6, floorf((row.size.y - 17) * 0.5), ODDS_W, 17), colour, "p12", HORIZONTAL_ALIGNMENT_RIGHT)




func _tabs() -> void :
	for i in 2:
		_stone(TABS[i][0], TABS[i][1], sim == (i == 1), "", func():
			if sim != (i == 1):
				sim = i == 1
				_build())


func _kill_buttons() -> void :
	_line(_top, "Simulate kills", Rect2(250, 412, 92, 17), Polished.GOLD)
	for i in KILLS.size():
		_stone(Find.commas(KILLS[i]), Rect2(348 + i * 86, 405, 82, 31), sim and kills == KILLS[i], "Roll the loot of this many kills. Click again for another go.", roll.bind(KILLS[i]))


func _simulator(can: bool, gone: bool) -> void :
	var x: = _right.position.x
	var w: = _right.size.x
	if not can or _sim.is_empty():
		var say: = "This boss has its own way of rolling loot, so its kills can't be simulated yet."
		if can:
			say = "Pick a number of kills below to see what they could drop. It is only for fun: nothing is given." if kills == 0 else\
			"The server did not answer. Click the number again." if gone else "Killing..."
		_para(_body, say, x + 40, 214, w - 80, NOTE if not can else GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		return
	var n: = int(_sim["n"])
	var many: = "%s kill%s" % [Find.commas(n), "" if n == 1 else "s"]
	var odds: = {}
	for r in pages[boss]["rows"]:
		odds[int(r[0])] = float(r[1])
	var loot: Array = _sim["loot"].duplicate()
	loot.sort_custom( func(a, b):
		var p: float = odds.get(int(a[0]), 1.0)
		var q: float = odds.get(int(b[0]), 1.0)
		return int(a[0]) < int(b[0]) if p == q else p < q)
	_line(_body, "Loot from " + many, Rect2(x + 8, 85, 170, 17), Polished.GOLD, "b12")
	_worth = _line(_body, "", Rect2(x + 178, 85, w - 186, 17), WHITE, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
	if prices != null:
		prices.want(loot.map( func(r): return int(r[0])))
	_total()
	_scroll = _scroller(Rect2(x, 103, w, 229))
	_into = _inner(_scroll)
	_later = loot.map( func(r): return [int(r[0]), int(r[1]), int(r[2]), odds.get(int(r[0]), 1.0)])
	_next = 0
	_into.custom_minimum_size = Vector2(_scroll.size.x - BAR, ceilf(loot.size() / float(SLOTS)) * SLOT_STEP.y + 2)
	var rule: = ColorRect.new()
	rule.color = Color("5a4f3d")
	rule.position = Vector2(x + 8, 334)
	rule.size = Vector2(w - 16, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(rule)
	if not loot.is_empty():
		var best: = int(loot[0][0])
		var p: float = odds.get(best, 1.0)
		_item(_body, Rect2(x + 10, 340, 36, 32), best, 1, int(loot[0][1]) / int(loot[0][2]))
		_line(_body, "Rarest drop: " + items_ui.item_name(best), Rect2(x + 54, 339, w - 62, 17), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_LEFT, true)
		_line(_body, "%s a kill. The average for %s is %s." % [Find.odds(p), many, _average(p * n)]
			if p < 0.995 else "Every kill gives this.", Rect2(x + 54, 356, w - 62, 17), GREY)
	_line(_body, "Killed alone, off task, with no boosts. Nothing is given.", Rect2(x + 8, 376, w - 16, 17), GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)


func _average(n: float) -> String:
	return "under 0.01" if n < 0.01 else _short(n) if n < 10.0 else Find.commas(roundi(n))



func _slot(r: Array, n: int) -> void :
	var s: = Panel.new()
	s.position = Vector2(4 + n % SLOTS * SLOT_STEP.x, 3 + n / SLOTS * SLOT_STEP.y)
	s.size = SLOT
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	s.add_theme_stylebox_override("panel", Polished.box(r[3] < RARE[1][0], true))
	s.tooltip_text = "%s x %s\n%s a kill, dropped %s time%s" % [items_ui.item_name(r[0]), Find.commas(r[1]), Find.odds(r[3]), Find.commas(r[2]), "" if r[2] == 1 else "s"]
	_into.add_child(s)
	_item(s, Rect2(5, 4, 36, 32), r[0], r[1], r[1] / r[2])
	if r[1] > 1:
		_line(s, Tracker._stack(r[1]), Rect2(3, 1, 42, 14), Tracker._stack_colour(r[1]), "p11")



func _total() -> void :
	var sum: = 0
	for r in _sim["loot"]:
		var id: = int(r[0])
		sum += int(r[1]) * (1 if id == COINS else prices.prices[id][0] if prices != null and prices.prices.has(id) else 0)
	_worth.text = "Worth %s" % _money(sum) + ("" if int(_sim["n"]) == 1 else " (%s a kill)" % _money(sum / int(_sim["n"])))


static func _money(n: int) -> String:
	return "%.2fB" % (n / 1000000000.0) if n >= 1000000000 else "%.2fM" % (n / 1000000.0) if n >= 1000000 else Find.commas(n)


func _price(line: Array) -> void :
	if prices == null or not prices.prices.has(line[1]):
		return
	var each: int = prices.prices[line[1]][0]
	line[0].text = line[2] + ("  -  %s gp each" % Prices.stack(each) if each > 0 else "  -  no G.E. price")



func on_prices() -> void :
	if visible:
		for line in _priced:
			_price(line)
		for o in _outlined:
			_outline(o)
		if _worth != null:
			_total()



func _more(most: int, hurry: = false) -> void :
	var began: = Time.get_ticks_usec()
	for n in mini(most, _later.size()):
		if hurry and Time.get_ticks_usec() - began > 4000:
			return
		var it = _later.pop_front()
		if boss == "":
			_card(it, _next)
		elif sim:
			_slot(it, _next)
		else:
			var last: Control = _into.get_child(-1) if _next > 0 else null
			_drop(it, last.position.y + last.size.y if last != null else 0.0, _next % 2 == 1)
		_next += 1




func _art(parent: Control, rect: Rect2, key: String, px: Vector2i) -> void :
	var r: = _picture(parent, rect, null)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var id: = "%s %d" % [key, px.x]
	if _pics.has(id):
		r.texture = _pics[id]
	elif OS.has_feature("web"):
		var at: = _picture_path(key)
		r.texture = Art.texture(at.get_file(), at.begins_with("places/"))
		_pics[id] = r.texture
	else:
		_want.append([key, px, r])


static func _picture_path(key: String) -> String:
	return PICTURES.get(key, "activities/" + key)


func _next_picture() -> void :
	if _task != -1 or _want.is_empty():
		return
	var seen: = get_global_rect()
	for i in _want.size():
		var w: Array = _want[i]
		var r: TextureRect = w[2]
		var id: = "%s %d" % [w[0], w[1].x]
		if _pics.has(id):
			r.texture = _pics[id]
			_want.remove_at(i)
			return
		if r.get_global_rect().intersects(seen):
			_task_for = id
			_task = WorkerThreadPool.add_task(_read_picture.bind("res://assets/ui/%s.png" % _picture_path(w[0]), w[1]), false, "Boss Guide picture")
			return



func _read_picture(path: String, px: Vector2i) -> void :
	var image: = Bundle.image(path)
	if image != null:
		var k: = minf(1.0, minf(px.x / float(image.get_width()), px.y / float(image.get_height())))
		if k < 1.0:
			image.resize(maxi(1, int(image.get_width() * k)), maxi(1, int(image.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
	_task_image = image


func _take_picture() -> void :
	if _task == -1 or not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var t: ImageTexture = ImageTexture.create_from_image(_task_image) if _task_image != null else null
	if t != null:
		t.set_meta("art", true)
	_pics[_task_for] = t
	_task_image = null


func _exit_tree() -> void :
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static var _files: = {}


func _file(icon: String) -> Texture2D:
	if not _files.has(icon):
		var image: = Bundle.image("res://assets/ui/%s.png" % icon)
		_files[icon] = ImageTexture.create_from_image(image) if image != null else null
	return _files[icon]




func _stone(text: String, rect: Rect2, selected: bool, tip: String, then: Callable) -> void :
	var b: = Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.position = rect.position
	b.size = rect.size
	Polished.button(b, selected)
	b.pressed.connect(then)
	_top.add_child(b)


func _holder() -> Control:
	var c: = Control.new()
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c



func _line(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT, cut: = false) -> Label:
	var l: = Win.label(text, rect, colour, font)
	l.horizontal_alignment = align
	if cut:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	l.size = rect.size
	labels.append(l)
	return l



func _para(parent: Control, text: String, x: float, y: float, w: float, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var l: = Win.label("", Rect2(x, y, w, 10), colour, font)
	l.label_settings.line_spacing = 0
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = text
	var h: = ceilf(Win.UiFont.get_font(font).get_multiline_string_size(text, align, w, 16, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y)
	parent.add_child(l)
	l.size = Vector2(w, h)
	labels.append(l)
	return h



func _item(parent: Control, rect: Rect2, id: int, shown: int, count: = 0) -> void :
	var icon: Texture2D = items_ui.icon_for(id, shown)
	_picture(parent, rect, icon)
	_outlined.append([_picture(parent, rect, icon), id, count if count > 0 else shown])
	_outline(_outlined.back())


func _outline(o: Array) -> void :
	var tier: = _beam_tier(o[1], o[2])
	o[0].visible = tier >= 0
	if tier < 0:
		return
	if not _outlines.has(tier):
		_outlines[tier] = ShaderMaterial.new()
		_outlines[tier].shader = Tags._shader()
		_outlines[tier].set_shader_parameter("tint", Beam.TIERS[tier][1])
	o[0].material = _outlines[tier]



func _beam_tier(id: int, count: int) -> int:
	if pages[boss]["rows"].any( func(r): return int(r[0]) == id and r.size() > 5) and not Beam.is_junk(id, items_ui.first_option(id)):
		return Beam.SPECIAL
	return Beam.tier_of(count * (1 if id == COINS else prices.prices[id][0] if prices != null and prices.prices.has(id) else 0))


func _picture(parent: Control, rect: Rect2, texture: Texture2D) -> TextureRect:
	var t: = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = rect.position
	t.size = rect.size
	t.texture = texture
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t



func _well(rect: Rect2) -> void :
	var p: = Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Polished.box(false, true))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(p)
	var back: = ColorRect.new()
	back.color = Color(0.055, 0.047, 0.035, 0.9)
	back.set_meta("glass_skip", true)
	back.position = rect.position + Vector2(2, 2)
	back.size = rect.size - Vector2(4, 4)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(back)


func _scroller(well: Rect2) -> ScrollContainer:
	var s: = ScrollContainer.new()
	s.position = well.position + Vector2(3, 3)
	s.size = well.size - Vector2(6, 6)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://groups_ui.gd").style_scroll(s)
	_body.add_child(s)
	return s


func _inner(s: ScrollContainer) -> Control:
	var c: = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	s.add_child(c)
	return c

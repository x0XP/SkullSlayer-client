extends "res://cosmetics_ui.gd"



















signal store_requested(id: int)
signal achievements_requested
signal ranks_requested
signal equipment_requested

const Sup: = preload("res://supporter_ranks.gd")
const Chat: = preload("res://chat.gd")
const RankFx: = preload("res://rank_fx.gd")
var _tag_fx: TextureRect

const WTABS: = [["weapon", "Skins", "skin", false], ["tele", "Teleport", "teleport look", false], ["hair", "Hair", "hairstyle", true], 
	["eyes", "Eyes", "eye colour", true], ["aura", "Aura", "aura", false], ["pet", "Pet", "pet", false], ["mount", "Mount", "mount", false], 
	["emote", "Emote", "emote", false], 
	["title", "Title", "title", false], ["badge", "Badge", "chat badge", false], ["colour", "Name colour", "name colour", false]]
const SLOTS: = 8
const CHAT_SLOTS: = ["title", "badge", "colour"]

const BACK: = {"support": "< My perks", "store": "< Store", "ach": "< Achievements"}
const TOP: = 40.0
const SOC_H: = 46.0
const MAIN_B: = BODY_B - SOC_H - 6
const SLOT_W: = 66.0
const SLOT_GAP: = 6.0
const SLOT_COL_GAP: = 10.0
const SLOT_ROWS: = 5
const SLOT_H: = (MAIN_B - TOP - SLOT_GAP * (SLOT_ROWS - 1)) / SLOT_ROWS
const STAGE_X: = EDGE + SLOT_W * 2 + SLOT_COL_GAP + 8
const STAGE_W: = 224.0
const STAGE: = Rect2(STAGE_X, TOP, STAGE_W, MAIN_B - TOP)
const PICK_X: = STAGE_X + STAGE_W + 8
const PICK: = Rect2(PICK_X, TOP, SIZE.x - EDGE - PICK_X, MAIN_B - TOP)
const SOCIAL: = Rect2(EDGE, MAIN_B + 6, SIZE.x - EDGE * 2, SOC_H)
const STATUS_H: = 20.0
const TILE_H: = 72.0
const PET_SLOT_H: = 40.0
const TILE_GAP: = 6.0
const SOC_BW: = 82.0
const SAMPLE: = "gz on the kill!"

const SHOW_TICKS: = {"title": ["title"], "badge": ["rank", "badge"]}
const SHOW_TEXT: = {"title": "Show my title in chat", "rank": "Show my achievement rank icon", "badge": "Show my donator badge"}
const TITLE_GAME: = Color("ffdf00")
const OFF_HINT: = "Chat FX is Off: rank names show plain"
const PIN: = Color("3ddc84")
const DASH: = Color("5a4f40")

const K: = 0
const TAB: = 1
const SUB: = 2
const NAME: = 3
const SRC: = 4
const OWN: = 5
const WORN: = 6
const HOW: = 7
const DESC: = 8
const ASSET: = 9
const FROM: = 10
const ICON: = 11
const FITS: = 12
const N: = 13
const PAIRS: = 14

var show_all: = false
var family: = ""
var _hair_try: = -1
var hair_sub: = "hair"
var _badge_tag: TextureRect
var _status_box: Control
var _social: RichTextLabel
var _fmt



class Dashed extends Button:
	var hot: = false

	func _ready() -> void :
		mouse_entered.connect( func():
			hot = true
			queue_redraw())
		mouse_exited.connect( func():
			hot = false
			queue_redraw())

	func _draw() -> void :
		var c: = Color("ffe04a") if hot else Color("5a4f40")
		var a: = Vector2(1.5, 1.5)
		var b: = size - Vector2(1.5, 1.5)
		for seg in [[a, Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [b, Vector2(a.x, b.y)], [Vector2(a.x, b.y), a]]:
			draw_dashed_line(seg[0], seg[1], c, 1.0, 4.0)



class Lock extends Control:
	func _draw() -> void :
		var s: = size
		var col: = Color8(150, 142, 128, 220)
		var dark: = Color(0.1, 0.1, 0.12, 0.9)
		var cx: = s.x * 0.5
		var r: = s.x * 0.24
		var top: = s.y * 0.46
		var w: = maxf(1.5, s.x * 0.12)
		draw_arc(Vector2(cx, top), r, PI, TAU, 12, col, w, true)
		draw_line(Vector2(cx + r, top), Vector2(cx + r, top + s.y * 0.06), col, w)
		draw_line(Vector2(cx - r, top), Vector2(cx - r, top + s.y * 0.06), col, w)
		var body: = StyleBoxFlat.new()
		body.bg_color = col
		body.set_corner_radius_all(1)
		body.border_color = dark
		body.set_border_width_all(1)
		draw_style_box(body, Rect2(s.x * 0.1, top, s.x * 0.8, s.y * 0.5))
		draw_rect(Rect2(cx - 1, top + s.y * 0.16, 2, s.y * 0.18), dark)


func _init() -> void :
	tabs = WTABS
	tab_row = false
	view_rect = STAGE
	caption = "Wardrobe"
	back_text = "< Back"
	loading_text = "Opening your Wardrobe..."


func _ready() -> void :
	super._ready()
	_badge_tag = TextureRect.new()
	_badge_tag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_badge_tag.stretch_mode = TextureRect.STRETCH_SCALE
	_badge_tag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_badge_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_tag.size = Vector2(13, 11)
	add_child(_badge_tag)


func _notification(what: int) -> void :
	if what == NOTIFICATION_PREDELETE and _fmt != null and is_instance_valid(_fmt) and (main == null or _fmt != main.get("chat")):
		_fmt.free()



func on_wardrobe(msg: Dictionary) -> void :
	data = msg
	if int(msg.get("open", 0)) == 1:
		var from: = str(msg.get("from", ""))
		_back.visible = BACK.has(from)
		_back.text = BACK.get(from, back_text)
		_back.size = Vector2(112 if from == "ach" else 84, 23)
		var want: = str(msg.get("tab", ""))
		if want == "chat":
			want = "title"
		tab = 0
		for i in tabs.size():
			if tabs[i][0] == want and want not in closed_slots():
				tab = i
		family = ""
		_to_front()
		if not visible:
			place(get_viewport_rect().size)
			visible = true
			sel = {}
			_free_mouse()
			_free_mouse.call_deferred()
	confirm = false
	if visible:
		_rebuild()


func close() -> void :
	if visible:
		command.emit("wardrobe close")
	super.close()





static func slot_of(r: Array) -> String:
	return String(r[SUB]) if String(r[TAB]) == "chat" or String(r[SUB]) == "hairfx" else String(r[TAB])



func rows_in(slot: String) -> Array:
	return (data.get("items", []) as Array).filter( func(r): return slot_of(r) == slot)



func items_of(slot: String) -> Array:
	var rows: = _pool(slot)
	var mine: = rows.filter( func(r): return int(r[OWN]) == 1)
	return mine + (rows.filter( func(r): return int(r[OWN]) == 0) if show_all else [])



func _pool(slot: String) -> Array:
	var rows: = rows_in(slot)
	if slot != "weapon":
		return rows
	if family == "":
		return rows.filter( func(r): return _is_card(r))
	return rows.filter( func(r): return not _is_card(r) and _fits_of(r) == family)



static func _is_card(r: Array) -> bool:
	return String(r[K]).begins_with("family:")


static func _fits_of(r: Array) -> String:
	return String(r[FITS]) if r.size() > FITS else ""


func row(key: String) -> Array:
	for r in data.get("items", []):
		if String(r[K]) == key:
			return r
	return []


func worn_key(sub: String) -> String:
	return str((data.get("worn", {}) as Dictionary).get(sub, ""))



func picked(slot: String) -> Array:
	var p: = row(str(sel.get(slot, "")))
	if not p.is_empty() and slot_of(p) == slot and (slot != "weapon" or _fits_of(p) == family):
		return p
	if slot == "weapon" and family != "":
		for x in _pool(slot):
			if int(x[WORN]) == 1:
				return x
	var w: = row(worn_key(slot))
	if not w.is_empty():
		return w
	var all: = rows_in(slot)
	return all[0] if not all.is_empty() else []


func asset_of(r: Array) -> String:
	return String(r[ASSET]) if r.size() > ASSET else ""


func _n(r: Array) -> int:
	return int(r[N]) if r.size() > N else 0



func counts() -> Array:
	var c: Array = data.get("count", [0, 0])
	return c if c.size() >= 2 else [0, 0]



func _name(parent: Control, text: String, rect: Rect2, colour: Color, font: = "p12", align: = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	if font == "p12" and Win.UiFont.get_font("p12").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > rect.size.x:
		font = "p11"
	var l: = _label(parent, text, rect, colour, font, align)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size = rect.size
	return l




func _show_tab(i: int) -> void :
	family = ""
	hair_sub = "hair"
	_tele_left = 0.0
	super._show_tab(i)




func _click(r: Array) -> void :
	var key: = String(r[K])
	var slot: = slot_of(r)
	var owned: = int(r[OWN]) == 1
	_stop_preview()
	_reset_zoom()
	_tele_left = 0.0
	if _is_card(r):
		family = _fits_of(r)
		_rebuild()
		return
	sel[slot] = key
	if slot != "emote" and owned and int(r[WORN]) == 0:
		command.emit("wardrobe wear %s" % key)
	_rebuild()
	if slot == "emote":
		_play_emote(asset_of(r))




func _build_grid() -> void :
	_build_slots()
	_build_picker()


func _build_info() -> void :
	_build_status()
	_build_social()



func _build_slots() -> void :
	for i in SLOTS:
		var rect: = Rect2(EDGE + (i % 2) * (SLOT_W + SLOT_COL_GAP), TOP + (i / 2) * (SLOT_H + SLOT_GAP), SLOT_W, SLOT_H)
		var b: = Button.new()
		b.position = rect.position
		b.size = rect.size
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, Polished.box(i == tab, true))
		b.set_meta("slot", i)
		b.pressed.connect( func(): _show_tab(i))
		_page.add_child(b)
		if WTABS[i][0] in closed_slots():
			b.disabled = true
			var soon: = _placeholder(String(WTABS[i][0]))
			if soon != null:
				var ss: = _fit(soon.get_size(), Vector2(SLOT_W - 8, SLOT_H - 32))
				_icon(b, soon, Rect2(Vector2(4, 2) + (Vector2(SLOT_W - 8, SLOT_H - 32) - ss) / 2.0, ss).abs(), Color(1, 1, 1, 0.5))
			_label(b, "Soon", Rect2(3, SLOT_H - 31, SLOT_W - 6, 13), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)
			_label(b, WTABS[i][1], Rect2(3, SLOT_H - 17, SLOT_W - 6, 14), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var r: = picked(WTABS[i][0])
		if i == 0:
			var skinned: = rows_in("weapon").filter( func(x): return _is_card(x) and _n(x) == 1 and String(x[FROM]) not in ["Default", "None"])
			r = skinned[0] if not skinned.is_empty() else row("family:glow")
			if not r.is_empty() and String(r[FROM]) == "None":
				r = []
		elif not r.is_empty() and String(r[SRC]) in ["Default", "Makeover"]:
			r = []
		if not r.is_empty():
			_wthumb(b, r, Rect2(4, 4, SLOT_W - 8, SLOT_H - 22), true)
		else:
			var ph: = _placeholder(String(WTABS[i][0]))
			if ph != null:
				var s: = _fit(ph.get_size(), Vector2(SLOT_W - 8, SLOT_H - 22))
				_icon(b, ph, Rect2(Vector2(4, 4) + (Vector2(SLOT_W - 8, SLOT_H - 22) - s) / 2.0, s).abs())
		_label(b, WTABS[i][1], Rect2(3, SLOT_H - 17, SLOT_W - 6, 14), Polished.GOLD if i == tab else Polished.ORANGE, "p11", HORIZONTAL_ALIGNMENT_CENTER)
	var g: = Dashed.new()
	g.position = Vector2(EDGE + SLOT_W + SLOT_COL_GAP, TOP + (SLOT_ROWS - 1) * (SLOT_H + SLOT_GAP))
	g.size = Vector2(SLOT_W, SLOT_H)
	g.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		g.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	g.set_meta("gear", true)
	g.pressed.connect( func():
		close()
		equipment_requested.emit())
	_page.add_child(g)
	var mid: = SLOT_H / 2.0
	_label(g, "Gear", Rect2(3, mid - 22, SLOT_W - 6, 14), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	_label(g, "looks", Rect2(3, mid - 8, SLOT_W - 6, 14), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	_label(g, "Equip tab", Rect2(3, mid + 10, SLOT_W - 6, 12), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)



static func _fit(size: Vector2, room: Vector2) -> Vector2:
	var k: = minf(1.0, minf(room.x / maxf(size.x, 1.0), room.y / maxf(size.y, 1.0)))
	return (size * k).floor()




func _own_look() -> Array:
	return main.player.look if main != null and main.get("player") != null else []




func _hair_colours(rect: Rect2) -> void :
	var n: = Body.palette_size(0)
	var per: = ceili(n / 2.0)
	var pitch: = floorf((rect.size.x - FX_LABEL_W) / per)
	var side: = minf(pitch - 1.0, rect.size.y / 2.0 - 1.0)
	var chosen: = _hair_try if _hair_try >= 0 else int(_own_look()[8])
	_label(_page, "Colour", Rect2(rect.position.x, rect.position.y + (side - 14.0) / 2.0, FX_LABEL_W - 4, 14), Polished.ORANGE, "p11")
	for i in n:
		var s = preload("res://makeover_ui.gd").Swatch.new()
		s.colour = Body.palette_colour(0, i)
		s.chosen = i == chosen
		s.position = Vector2(rect.position.x + FX_LABEL_W + (i % per) * pitch, rect.position.y + (i / per) * (rect.size.y / 2.0))
		s.size = Vector2(side, side)
		s.set_meta("hair_swatch", i)
		s.picked.connect( func():
			_hair_try = i
			command.emit("wardrobe haircol %d" % i)
			_rebuild())
		_page.add_child(s)



func picker_slot() -> String:
	return hair_sub if slot_key() == "hair" and not rows_in("hairfx").is_empty() else slot_key()


func _build_picker() -> void :
	var slot: = picker_slot()
	var all: = _pool(slot)
	var counted: = all
	if slot == "weapon":
		counted = rows_in(slot).filter( func(r): return not _is_card(r) and String(r[SRC]) != "Default" and (family == "" or _fits_of(r) == family))
	var own: = counted.filter( func(r): return int(r[OWN]) == 1).size()
	var hx: = PICK.position.x + 2
	if slot == "weapon" and family != "":
		var back: = _plate(_page, Rect2(PICK.position.x, PICK.position.y - 2, 80, 20))
		back.set_meta("all_skins", true)
		_label(back, "< All skins", Rect2(0, 0, 80, 20), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		back.pressed.connect( func():
			family = ""
			_rebuild())
		hx += 86
	var split: = slot_key() == "hair" and not rows_in("hairfx").is_empty()
	if split:
		for k in 2:
			var sub: String = ["hair", "hairfx"][k]
			var plate: = _plate(_page, Rect2(PICK.position.x + k * 66, PICK.position.y - 2, 62, 20))
			plate.set_meta("hair_sub", sub)
			_label(plate, ["Styles", "Hair FX"][k], Rect2(0, 0, 62, 20), Polished.GOLD if hair_sub == sub else Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
			plate.pressed.connect( func():
				hair_sub = sub
				_rebuild())
	else:
		_name(_page, family if slot == "weapon" and family != "" else String(tabs[tab][1]), Rect2(hx, PICK.position.y, PICK.position.x + 186 - hx, 18), Polished.GOLD, "b12")
	_label(_page, "%d of %d owned" % [own, counted.size()], Rect2(PICK.position.x + 192, PICK.position.y + 2, PICK.size.x - 194, 14), GREY, "p11", HORIZONTAL_ALIGNMENT_RIGHT)
	var y: = PICK.position.y + 22
	for what in (SHOW_TICKS.get(slot, []) as Array):
		_build_show_tick(what, Rect2(PICK.position.x, y, PICK.size.x, 22))
		y += 25
	if Sup.plain and (slot == "colour" or slot == "title"):
		_name(_page, OFF_HINT, Rect2(PICK.position.x + 2, y, PICK.size.x - 4, 14), GREY, "p11")
		y += 18
	if slot == "pet" and data.has("pool"):
		_build_pet_slots(Rect2(PICK.position.x, y, PICK.size.x, PET_SLOT_H))
		y += PET_SLOT_H + 6
	var area: = Rect2(PICK.position.x, y, PICK.size.x, PICK.end.y - STATUS_H - 4 - y)
	var fx_row: = picked(slot) if slot == "hairfx" or slot == "aura" else []
	if not fx_row.is_empty() and fx_kind(asset_of(fx_row)) != "":
		area.size.y -= 40
		_fx_colours(_page, Rect2(area.position.x, area.end.y + 4, area.size.x, 34), fx_row, int(String(fx_row[K]).get_slice(":", 1)), int(fx_row[OWN]) == 1)
	if slot == "hair" and _own_look().size() >= Body.LOOK_SIZE:
		area.size.y -= 40
		_hair_colours(Rect2(area.position.x, area.end.y + 4, area.size.x, 34))
	var rows: = items_of(slot)
	var extra: = 0 if show_all else all.size() - rows.size()
	if rows.is_empty() and extra == 0:
		_label(_page, "Nothing here yet.", Rect2(area.position.x, area.position.y + 8, area.size.x, 20), GREY)
		return
	var list: = slot == "weapon" or slot in CHAT_SLOTS
	var cols: = 1 if list else 3
	var rh: = (34.0 if slot == "weapon" else 24.0) if list else TILE_H
	var gap: = 2.0 if list else TILE_GAP
	var n: = rows.size() + (1 if extra > 0 else 0)
	var content_h: = ceilf(float(n) / cols) * (rh + gap) - gap
	var long: = content_h > area.size.y
	var inner_w: = area.size.x - (BAR_W + 4 if long else 0.0)
	var cw: = (inner_w - gap * (cols - 1)) / cols
	CELL = Vector2(0, rh + gap)
	var parent: Control = _page
	var origin: = area.position
	if long:
		scroll = ScrollContainer.new()
		scroll.position = area.position
		scroll.size = Vector2(inner_w, area.size.y)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_page.add_child(scroll)
		grid = Control.new()
		grid.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.custom_minimum_size = Vector2(inner_w, content_h)
		scroll.add_child(grid)
		scroll.gui_input.connect(_wheel)
		var bar = preload("res://bank_ui.gd").Bar.new()
		bar.ui = self
		bar.position = Vector2(area.end.x - BAR_W, area.position.y)
		bar.size = Vector2(BAR_W, area.size.y)
		_page.add_child(bar)
		parent = grid
		origin = Vector2.ZERO
	for i in n:
		var rect: = Rect2(origin + Vector2((i % cols) * (cw + gap), (i / cols) * (rh + gap)), Vector2(cw, rh))
		if i == rows.size():
			_more(parent, rect, extra, list)
		elif list:
			_list_row(parent, rect, rows[i])
		else:
			_tile(parent, rect, rows[i])




func _build_pet_slots(rect: Rect2) -> void :
	var pool: Array = data.get("pool", [])
	var ps: Dictionary = data.get("petslots", {})
	var side: = rect.size.y
	for k in pool.size() + (1 if int(ps.get("have", 1)) < int(ps.get("max", 5)) else 0):
		var at: = Rect2(rect.position.x + k * (side + 4), rect.position.y, side, side)
		if k == pool.size():
			var plus: = _plate(_page, at, true)
			plus.set_meta("buy_slots", true)
			plus.tooltip_text = "Buy pet slots"
			_label(plus, "+", Rect2(0, 0, side, side), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
			plus.pressed.connect( func(): command.emit("cosmetics slots 0"))
			continue
		var key: = String(pool[k])
		var b: = Button.new()
		b.position = at.position
		b.size = at.size
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, Polished.box(key != "", true))
		b.set_meta("pet_slot", k)
		_page.add_child(b)
		var r: = row(key)
		if key == "" or r.is_empty():
			_label(b, "Free", Rect2(0, 0, side, side), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)
			continue
		_wthumb(b, r, Rect2(3, 3, side - 6, side - 6), true)
		b.tooltip_text = "%s: click to send it home" % String(r[NAME])
		b.pressed.connect( func(): command.emit("wardrobe off %s" % key))
	var tx: = rect.position.x + (pool.size() + 1) * (side + 4) + 2
	if tx < rect.end.x - 40:
		_name(_page, "%d of %d used" % [pool.filter( func(v): return String(v) != "").size(), pool.size()], Rect2(tx, rect.position.y + 4, rect.end.x - tx, 14), WHITE, "p11")
		_name(_page, "Click one to send it home", Rect2(tx, rect.position.y + 20, rect.end.x - tx, 14), GREY, "p11")



func _look_button(parent: Control, rect: Rect2, r: Array) -> Button:
	var key: = String(r[K])
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, Polished.box(int(r[WORN]) == 1, true))
	b.set_meta("card", key)
	b.pressed.connect( func(): _click(r))
	parent.add_child(b)
	return b


func _pinned(r: Array) -> bool:
	return str(sel.get(slot_of(r), "")) == String(r[K]) and int(r[WORN]) == 0 and slot_of(r) != "emote"



func _tile(parent: Control, rect: Rect2, r: Array) -> void :
	var b: = _look_button(parent, rect, r)
	var owned: = int(r[OWN]) == 1
	_wthumb(b, r, Rect2(5, 5, rect.size.x - 10, rect.size.y - 26))
	_name(b, String(r[NAME]), Rect2(5, rect.size.y - 20, rect.size.x - 10, 16), Polished.ORANGE if owned else GREY, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	if int(r[WORN]) == 1 and slot_of(r) != "emote":
		_icon(b, Win.sprite("bt_tick"), Rect2(rect.size.x - 20, 4, 15, 15))
	elif not owned:
		_lock(b, Rect2(rect.size.x - 15, 5, 10, 12))
	if _pinned(r):
		_edge(b, rect.size, PIN)



func _list_row(parent: Control, rect: Rect2, r: Array) -> void :
	var b: = _look_button(parent, rect, r)
	var slot: = slot_of(r)
	var owned: = int(r[OWN]) == 1
	var worn: = int(r[WORN]) == 1
	var h: = rect.size.y
	var iw: = 0.0 if slot == "title" else 34.0
	var tint: = Color.WHITE if owned else Color(0.6, 0.6, 0.6, 0.6)
	if slot == "weapon":
		_wthumb(b, r, Rect2(3, 3, iw - 4, h - 6), true)
	elif slot == "badge":
		var tex: = Chat.rank_texture(_n(r))
		if tex != null:
			_icon(b, tex, Rect2((iw - 13) / 2.0 + 2, (h - 11) / 2.0, 13, 11), tint)
	elif slot == "colour":
		var tex: = Chat.rank_texture(_n(r)) if (_n(r) >= 4 and _n(r) <= 12) or _n(r) == 2 or _n(r) == 3 else null
		if tex != null:
			_icon(b, tex, Rect2((iw - 13) / 2.0 + 2, (h - 11) / 2.0, 13, 11), tint)

	var sw_w: = 50.0
	var right: = Rect2(rect.size.x - sw_w - 6, (h - 14) / 2.0, sw_w, 14)
	var how: = String(r[HOW])
	var card: = _is_card(r)
	if card:
		_label(b, ">", right, Polished.ORANGE if owned else GREY, "p12", HORIZONTAL_ALIGNMENT_RIGHT)
	elif worn and slot != "emote":
		_label(b, "On" if slot == "weapon" else "Worn", right, Polished.GOLD, "p11", HORIZONTAL_ALIGNMENT_RIGHT)
	elif not owned and how.begins_with("store:"):
		_small_price(b, _price_of(r), right)
	elif not owned:
		var what: = "Rank" if how == "ranks" else ("Earn" if how.begins_with("ach:") else "Locked")
		var tw: = Win.UiFont.get_font("p11").get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_label(b, what, Rect2(right.end.x - tw - 1, right.position.y, tw + 1, 14), GREY, "p11")
		_lock(b, Rect2(right.end.x - tw - 14, right.position.y + 1, 10, 12))
	var nx: = iw + 4
	var nw: = rect.size.x - nx - sw_w - 10
	var colour: Color = Polished.ORANGE
	if not owned:
		colour = GREY
	elif slot == "title" and asset_of(r) != "":
		colour = TITLE_GAME
	elif slot == "colour":
		colour = _name_colour(_n(r))
	if card and _n(r) == 0:
		colour = GREY
	if card:
		_name(b, String(r[NAME]), Rect2(nx, 2, nw, 16), colour, "p12")
		var now: = String(r[FROM]) if _n(r) == 1 or String(r[K]) == "family:glow" else ("You don't have one" if owned else "No skin yet")
		_name(b, now, Rect2(nx, h - 16, nw, 13), Polished.GOLD if owned and now != "Default" and now != "None" and _n(r) == 1 else GREY, "p11")
	elif slot == "colour":
		_styled_name(b, r, Rect2(nx, (h - 16) / 2.0, nw, 16), owned)
	elif not _rank_text(b, String(r[NAME]), r, Rect2(nx, (h - 16) / 2.0, nw, 16), Polished.ORANGE if owned else GREY, owned):
		_name(b, String(r[NAME]), Rect2(nx, (h - 16) / 2.0, nw, 16), colour, "p12")
	if worn and slot != "emote":
		_bar(b, Vector2(2, h), Polished.GOLD)
	elif _pinned(r):
		_bar(b, Vector2(2, h), PIN)



func _more(parent: Control, rect: Rect2, n: int, compact: bool) -> void :
	var d: = Dashed.new()
	d.position = rect.position
	d.size = rect.size
	d.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		d.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	d.set_meta("more", true)
	d.pressed.connect( func():
		show_all = true
		_rebuild())
	parent.add_child(d)
	if compact:
		_label(d, "+%d more you can get" % n, Rect2(4, (rect.size.y - 14) / 2.0, rect.size.x - 8, 14), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_label(d, "+%d more" % n, Rect2(4, rect.size.y / 2.0 - 16, rect.size.x - 8, 16), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		_label(d, "you can get", Rect2(4, rect.size.y / 2.0 + 1, rect.size.x - 8, 13), GREY, "p11", HORIZONTAL_ALIGNMENT_CENTER)



func _build_show_tick(what: String, rect: Rect2) -> void :
	var on: = _shows(what)
	var b: = _plate(_page, rect)
	b.set_meta("show", what)
	b.pressed.connect( func(): command.emit("wardrobe show %s %d" % [what, 0 if on else 1]))
	_icon(b, Win.sprite("checkbox_2" if on else "checkbox_0"), Rect2(8, (rect.size.y - 16) / 2.0, 16, 16))
	_label(b, String(SHOW_TEXT[what]), Rect2(30, 0, rect.size.x - 38, rect.size.y), Polished.ORANGE, "p12")



func _shows(what: String) -> bool:
	return bool((data.get("show", {}) as Dictionary).get(what, true))



func _badge_shown() -> int:
	var n: = _n(picked("badge"))
	return n if _shows("badge") or n == 2 or n == 3 else 0



func _build_status() -> void :
	if _status_box != null and is_instance_valid(_status_box) and _status_box.get_parent() == _page:
		labels = labels.filter( func(l): return is_instance_valid(l) and not _status_box.is_ancestor_of(l))
		_page.remove_child(_status_box)
		_status_box.queue_free()
	var rect: = Rect2(PICK.position.x, PICK.end.y - STATUS_H, PICK.size.x, STATUS_H)
	_status_box = _well(_page, rect)
	var r: = picked(picker_slot())
	if slot_key() == "weapon" and family == "" and (r.is_empty() or not _is_card(r)):
		_label(_status_box, "Pick an item to choose its skin", Rect2(6, (STATUS_H - 13) / 2.0, rect.size.x - 12, 13), GREY, "p11")
		return
	if r.is_empty():
		return
	var slot: = slot_of(r)
	var owned: = int(r[OWN]) == 1
	var how: = String(r[HOW])
	var text: = ""
	var colour: = GREY
	var rw: = 0.0
	if not owned and how.begins_with("store:"):
		rw = 104.0
		var id: = int(how.get_slice(":", 1))
		var buy: = _plate(_status_box, Rect2(rect.size.x - rw, 0, rw, STATUS_H), true)
		buy.set_meta("buy", id)
		_label(buy, "Buy %s" % commas(_price_of(r)), Rect2(0, 0, rw, STATUS_H), Polished.GOLD, "p12", HORIZONTAL_ALIGNMENT_CENTER)
		buy.pressed.connect( func():
			close()
			store_requested.emit(id))
	elif _is_card(r):
		text = "Click to choose" if _n(r) == 1 else "You don't have one"
		colour = Polished.ORANGE if _n(r) == 1 else GREY
	elif not owned:
		text = ("Needs %s" % String(r[SRC])) if how == "ranks" else ("Achievement reward" if how.begins_with("ach:") else "Not yours yet")
		colour = Polished.ORANGE
	elif int(r[WORN]) == 1 and slot != "emote":
		text = "On" if slot == "weapon" else "Worn"
		colour = Polished.GOLD
	elif how == "makeover":
		text = "From the Makeover Mage"
	else:
		text = String(r[FROM]) if String(r[FROM]) != "" else String(r[SRC])
		colour = _source_colour(r)
	if text != "":
		var tw: = minf(Win.UiFont.get_font("p11").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 1, rect.size.x * 0.6)
		rw = tw + 8
		_name(_status_box, text, Rect2(rect.size.x - rw, (STATUS_H - 13) / 2.0, tw, 13), colour, "p11")
	if not _rank_text(_status_box, String(r[NAME]), r, Rect2(6, (STATUS_H - 16) / 2.0, rect.size.x - rw - 14, 16), Polished.GOLD if owned else GREY, owned):
		_name(_status_box, String(r[NAME]), Rect2(6, (STATUS_H - 16) / 2.0, rect.size.x - rw - 14, 16), Polished.GOLD if owned else GREY, "p12")



func _fx_picture(parent: Control, fx: Texture2D, at: Vector2, owned: bool) -> TextureRect:
	var tr: = TextureRect.new()
	tr.texture = fx
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.material = RankFx.material()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = at - Vector2(RankFx.PAD, 0)
	tr.size = Vector2(fx.get_width(), fx.get_height() / 2)
	if not owned:
		tr.modulate = Color(1, 1, 1, 0.55)
	parent.add_child(tr)
	return tr



func _player_name() -> String:
	var name: = str(data.get("chat", {}).get("name", ""))
	if name == "" and main != null and main.get("player_name") != null:
		name = str(main.player_name)
	return name if name != "" else "You"






func _styled_name(parent: Control, r: Array, rect: Rect2, owned: bool) -> void :
	var name: = _player_name()
	var nc: = _n(r) if String(r[K]) != "colour:normal" else 0
	var rk: = RankFx.name_rank(0, nc) if nc >= 4 and nc <= 12 else 0
	var fx: Texture2D = RankFx.piece(null, null, "", 0, name, rk, false) if rk > 0 else null
	if fx != null and fx.get_width() - RankFx.PAD * 2 <= rect.size.x:
		_fx_picture(parent, fx, rect.position, owned)
		return
	if nc >= 4 and nc <= 12 and _still_text(parent, Sup.name_bb(name.replace("[", "[lb]"), nc, false), _rich_width(name, Sup.bold(nc)), rect, owned):
		return
	var staff: Dictionary = Chat.STAFF_NAME_GAME
	_name(parent, name, rect, (Color(staff[_n(r)]) if staff.has(_n(r)) else Color.WHITE) if owned else GREY, "p12")





func _rank_text(parent: Control, text: String, r: Array, rect: Rect2, rest_colour: Color, owned: bool) -> bool:
	var slot: = slot_of(r)
	if not Sup.plain and not Sup.effects:
		var still: = ""
		var w: = ""
		if slot == "colour" and _n(r) >= 4 and _n(r) <= 12:
			w = "Founder" if _n(r) == 4 else String(Sup.NAMES.get(Sup.IDS[_n(r) - 5], ""))
			still = Sup.name_bb(w, _n(r), false)
		elif slot == "title" and (Sup.title_badge(asset_of(r).trim_prefix("title:")) > 0 or Sup.CUSTOM_GAME.has(asset_of(r).trim_prefix("title:"))):
			w = asset_of(r).trim_prefix("title:")
			still = "[color=#%s]%s[/color]" % [Sup.title_colour(w, TITLE_GAME).to_html(false), w]
		if w == "" or still == "" or not text.begins_with(w):
			return false
		var rest: = text.substr(w.length())
		var bold: = slot == "colour" and Sup.bold(_n(r))
		return _still_text(parent, still + ("[color=#%s]%s[/color]" % [rest_colour.to_html(false), rest] if rest != "" else ""), 
			_rich_width(w, bold) + _rich_width(rest, false), rect, owned)
	var rank: = 0
	if slot == "colour" and _n(r) >= 4 and _n(r) <= 12:
		rank = RankFx.name_rank(0, _n(r))
	elif slot == "title":
		rank = RankFx.title_rank(asset_of(r).trim_prefix("title:"))
	if rank <= 0:
		return false
	var word: = "Founder" if rank == RankFx.FOUNDER else (asset_of(r).trim_prefix("title:") if rank >= RankFx.STORE else String(Sup.NAMES.get(Sup.IDS[rank - 1], "")))
	if word == "" or not text.begins_with(word):
		return false
	var lite: = slot == "title"
	var fx: = RankFx.piece(null, null, word if lite else "", rank if lite else 0, "" if lite else word, 0 if lite else rank, false, "p12", true)
	if fx == null:
		return false
	var fw: = float(fx.get_width() - RankFx.PAD * 2)
	var rest: = text.substr(word.length())
	var rest_w: = Win.UiFont.get_font("p12").get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if rest != "" else 0.0
	if fw + rest_w > rect.size.x:
		return false
	_fx_picture(parent, fx, rect.position, owned)
	if rest != "":
		_label(parent, rest, Rect2(rect.position.x + fw, rect.position.y, rect.size.x - fw, rect.size.y), rest_colour, "p12")
	return true




func _still_text(parent: Control, bb: String, width: float, rect: Rect2, owned: bool) -> bool:
	if bb == "" or width > rect.size.x:
		return false
	var t: = RichTextLabel.new()
	t.bbcode_enabled = true
	t.scroll_active = false
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.clip_contents = true
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_theme_font_override("normal_font", Win.UiFont.get_font("p12"))
	Sup.use_bold(t)
	t.add_theme_font_size_override("normal_font_size", 16)
	t.add_theme_color_override("default_color", Color.WHITE)
	t.add_theme_constant_override("shadow_offset_x", 1)
	t.add_theme_constant_override("shadow_offset_y", 1)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	t.position = rect.position
	t.size = Vector2(rect.size.x, maxf(rect.size.y, 18))
	t.append_text(bb)
	if not owned:
		t.modulate = Color(1, 1, 1, 0.55)
	parent.add_child(t)
	return true



func _rich_width(text: String, bold: bool) -> float:
	return Win.UiFont.get_font("b12" if bold else "p12").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if text != "" else 0.0



func _build_social() -> void :
	_label(_page, "Social preview", Rect2(SOCIAL.position.x + 2, SOCIAL.position.y, 120, 16), Polished.GOLD, "b12")
	_label(_page, "What other players see in chat", Rect2(SOCIAL.position.x + 128, SOCIAL.position.y + 2, 220, 13), GREY, "p11")
	var y: = SOCIAL.position.y + 19
	var h: = SOCIAL.size.y - 19
	var line: = Rect2(SOCIAL.position.x, y, SOCIAL.size.x - 3 * (SOC_BW + 6), h)
	_well(_page, line)
	_social = RichTextLabel.new()
	_social.bbcode_enabled = true
	_social.fit_content = false
	_social.scroll_active = false
	_social.autowrap_mode = TextServer.AUTOWRAP_OFF
	_social.clip_contents = true
	_social.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_social.add_theme_font_override("normal_font", Win.UiFont.get_font("p12"))
	Sup.use_bold(_social)
	_social.add_theme_font_size_override("normal_font_size", 16)
	_social.add_theme_color_override("default_color", Color(1, 1, 1))
	_social.add_theme_constant_override("shadow_offset_x", 1)
	_social.add_theme_constant_override("shadow_offset_y", 1)
	_social.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_social.position = line.position + Vector2(8, (h - 18) / 2.0)
	_social.size = Vector2(line.size.x - 14, 18)
	_social.set_meta("social", true)
	_social.material = RankFx.material()
	_page.add_child(_social)
	_build_social_line()
	for i in CHAT_SLOTS.size():
		var at: = SLOTS + i
		var b: = _plate(_page, Rect2(line.end.x + 6 + i * (SOC_BW + 6), y, SOC_BW, h), false, tab == at)
		b.set_meta("slot", at)
		b.pressed.connect( func(): _show_tab(at))
		_label(b, String(WTABS[at][1]), Rect2(0, 0, SOC_BW, h), Polished.GOLD if tab == at else Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)



func _chat_fmt():
	if main != null and main.get("chat") != null:
		return main.chat
	if _fmt == null:
		_fmt = Chat.new()
	return _fmt



func _build_social_line() -> void :
	if _social == null or not is_instance_valid(_social):
		return
	var show: Dictionary = data.get("show", {})
	var chat: Dictionary = data.get("chat", {})
	var badge_n: = _badge_shown()
	var nc: = _n(picked("colour"))
	var title: = asset_of(picked("title")).trim_prefix("title:") if bool(show.get("title", true)) else ""
	var tag: = str(chat.get("tag", "")) if bool(show.get("rank", true)) else ""
	var name: = str(chat.get("name", ""))
	if name == "" and main != null and main.get("player_name") != null:
		name = str(main.player_name)
	if name == "":
		name = "You"
	var f = _chat_fmt()
	_social.clear()

	var nf: = RankFx.name_rank(badge_n, nc)
	var tf: = RankFx.title_rank(title)
	if nf > 0 or tf > 0:
		var fx: = RankFx.piece(Chat.rank_texture(badge_n), Chat.rank_icon(tag), title, tf, name if nf > 0 else "", nf, false)
		if fx != null:
			_social.add_image(fx, fx.get_width(), fx.get_height() / 2)
			var rest: String = "[color=#ffffff]:[/color]" if nf > 0 else " " + f._name_mark(name.replace("[", "[lb]"), badge_n, nc, false)
			_social.append_text("%s [color=#ffff00]%s[/color]" % [rest, SAMPLE])
			return
	var crown: = Chat.rank_texture(badge_n)
	if crown != null:
		_social.add_image(crown)
		_social.append_text(" ")
	var helm: = Chat.rank_icon(tag)
	if helm != null:
		_social.add_image(helm)
		_social.append_text(" ")
	_social.append_text("%s%s [color=#ffff00]%s[/color]" % [f._title_mark(title, false), f._name_mark(name.replace("[", "[lb]"), badge_n, nc, false), SAMPLE])


func _build_footer() -> void :
	var top: = FOOT_Y + 4
	var h: = SIZE.y - 8 - top
	var c: = counts()
	_icon(_page, _item_icon(WARDROBE_ICON), Rect2(EDGE + 2, top + (h - 28) / 2.0, 30, 28))
	_label(_page, "You own %d of %d looks" % [int(c[0]), int(c[1])], Rect2(EDGE + 40, top + 6, 210, 18), WHITE, "b12")
	_label(_page, "Wear anything you own, free", Rect2(EDGE + 40, top + 24, 210, 14), GREY, "p11")
	var tick: = _plate(_page, Rect2(EDGE + 258, top + (h - 30) / 2.0, 186, 30))
	tick.set_meta("show_all", true)
	tick.pressed.connect( func():
		show_all = not show_all
		_rebuild())
	_icon(tick, Win.sprite("checkbox_2" if show_all else "checkbox_0"), Rect2(8, 7, 16, 16))
	_label(tick, "Show what I don't own", Rect2(30, 0, 150, 30), Polished.ORANGE, "p12")
	var ach: = _plate(_page, Rect2(SIZE.x - EDGE - 112 - 8 - 120, top + (h - 30) / 2.0, 120, 30))
	ach.set_meta("achievements", true)
	_label(ach, "Achievements", Rect2(0, 0, 120, 30), Polished.ORANGE, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	ach.pressed.connect( func():
		close()
		achievements_requested.emit())
	var store: = _plate(_page, Rect2(SIZE.x - EDGE - 112, top + (h - 30) / 2.0, 112, 30), true)
	store.set_meta("store", true)
	_label(store, "Store", Rect2(0, 0, 112, 30), Polished.GOLD, "b12", HORIZONTAL_ALIGNMENT_CENTER)
	store.pressed.connect( func():
		close()
		store_requested.emit(0))



func _build_view_buttons() -> void :
	super._build_view_buttons()
	var slot: = slot_key()
	if slot != "emote" and slot != "tele":
		return
	var b: = _plate(_page, Rect2(view_rect.position.x + 6, view_rect.position.y + 6, 60, 22))
	b.set_meta("play", true)
	_label(b, "Play" if slot == "emote" else "Replay", Rect2(0, 0, 60, 22), Polished.ORANGE, "p12", HORIZONTAL_ALIGNMENT_CENTER)
	b.pressed.connect( func():
		if slot == "tele":
			_tele_left = 0.0
			return
		var r: = picked("emote")
		_play_emote(asset_of(r))
		if not r.is_empty() and int(r[OWN]) == 1 and asset_of(r).begins_with("emote:"):
			command.emit("emote slot %d" % int(asset_of(r).get_slice(":", 1))))




func _source_colour(r: Array) -> Color:
	var src: = String(r[SRC])
	if src.ends_with(" rank") or src == "Founder" or src == "Custom":
		return RARITY["Perk"]
	return {"Store": RARITY["Rare"], "Achievement": RARITY["Legendary"], "Skin Bazaar": RARITY["Epic"], "Makeover": RARITY["Common"]}.get(src, GREY)



func _price_of(r: Array) -> int:
	var from: = String(r[FROM])
	var digits: = ""
	for ch in from:
		if ch >= "0" and ch <= "9":
			digits += ch
	return int(digits) if digits != "" else 0



func _small_price(parent: Control, n: int, rect: Rect2) -> void :
	var text: = commas(n)
	var tw: = Win.UiFont.get_font("p11").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_label(parent, text, Rect2(rect.end.x - tw - 1, rect.position.y, tw + 1, rect.size.y), GREY, "p11")
	_icon(parent, _token_icon(n), Rect2(rect.end.x - tw - 18, rect.position.y - 1, 15, 14))



static func _name_colour(nc: int) -> Color:
	var letters: Array = Sup.letters(nc, false)
	if not letters.is_empty():
		return Color(letters[0])
	return Color(Sup.GAME.get(nc, "#ffffff"))





var _placeholders: = {}


func _placeholder(slot: String) -> Texture2D:
	if not _placeholders.has(slot):
		var tex: Texture2D = null
		if slot == "weapon":
			tex = Win.sprite("wornicons_3")
		elif slot == "emote":
			tex = _outline(Win.sprite("emote_5"))
		elif slot == "mount":
			tex = _outline(preload("res://cosmetics_fx.gd").pet_card("mount:2849"))
		else:
			var img: = preload("res://asset_bundle.gd").image("res://assets/original/wardrobe/slot_%s.png" % slot)
			tex = ImageTexture.create_from_image(img) if img != null else null
		_placeholders[slot] = tex
	return _placeholders[slot]



static func _outline(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var src: = tex.get_image()
	src.decompress()
	var w: = src.get_width()
	var h: = src.get_height()
	var inside: = func(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < w and y < h and src.get_pixel(x, y).a > 0.5
	var out: = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			if not inside.call(x, y):
				continue
			var edge: = false
			for d in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				if not inside.call(x + d.x, y + d.y):
					edge = true
			if edge:
				out.set_pixel(x, y, Color8(46, 43, 35))
	return ImageTexture.create_from_image(out)


func _lock(parent: Control, rect: Rect2) -> void :
	var l: = Lock.new()
	l.position = rect.position
	l.size = rect.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)



func _edge(parent: Control, extent: Vector2, colour: Color) -> void :
	for r in [Rect2(0, 0, extent.x, 2), Rect2(0, extent.y - 2, extent.x, 2), Rect2(0, 0, 2, extent.y), Rect2(extent.x - 2, 0, 2, extent.y)]:
		var c: = ColorRect.new()
		c.color = colour
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(c)


func _bar(parent: Control, extent: Vector2, colour: Color) -> void :
	var c: = ColorRect.new()
	c.color = colour
	c.size = extent
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)




func _wthumb(card: Control, r: Array, th: Rect2, small: = false) -> void :
	var owned: = int(r[OWN]) == 1
	var tint: = Color.WHITE if owned else Color(0.55, 0.55, 0.55, 0.8)
	_icon(card, SkinFx._soft(), th, Color(_source_colour(r), 0.22)).stretch_mode = TextureRect.STRETCH_SCALE
	var asset: = asset_of(r)
	var icon: = int(r[ICON]) if r.size() > ICON else 0
	var mid: = th.position + th.size / 2.0
	var iw: = minf(40.0, th.size.x)
	var ih: = minf(36.0, th.size.y)
	var font: = "p11" if small else "p12"
	if icon > 0 and _item_icon(icon) != null:
		_icon(card, _item_icon(icon), Rect2(mid - Vector2(iw, ih) / 2.0, Vector2(iw, ih)), tint)
	elif asset.begins_with("emote:"):
		var s: = minf(32.0, minf(th.size.x, th.size.y))
		_icon(card, Win.sprite("emote_%d" % int(asset.get_slice(":", 1))), Rect2(mid - Vector2(s, s) / 2.0, Vector2(s, s)), tint)
	elif asset.begins_with("eyes:"):
		_eye_thumb(card, asset, th, tint)
	elif _hair_thumb(card, asset, th, tint):
		pass
	elif _pet_thumb(card, asset, th, tint):
		pass
	elif asset == "" and th.size.x < 40:
		pass
	elif asset == "":
		_label(card, "Default" if String(r[SRC]) in ["Default", "Makeover"] else "None", Rect2(th.position.x + 1, mid.y - 7, th.size.x - 2, 14), GREY, font, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var c: = _asset_colour(asset, _source_colour(r))
		if not owned:
			c = c.darkened(0.5)
		var g: = minf(44.0, minf(th.size.x, th.size.y))
		_icon(card, SkinFx._soft(), Rect2(mid - Vector2(g, g) / 2.0, Vector2(g, g)), c).stretch_mode = TextureRect.STRETCH_SCALE
		_icon(card, SkinFx._soft(), Rect2(mid - Vector2(8, 8), Vector2(16, 16)), c.lightened(0.6)).stretch_mode = TextureRect.STRETCH_SCALE





func try_on() -> Dictionary:
	var ids: Array = []
	var look: Array = []
	if main != null and main.get("items_ui") != null:
		for it in main.items_ui.worn_items:
			ids.append(int(it[0]))
	if main != null and main.get("player") != null:
		look = main.player.look
	if _hair_try >= 0 and look.size() >= Body.LOOK_SIZE:
		look = look.duplicate()
		look[8] = _hair_try
	var cs: = {}
	var glow: = asset_of(row(worn_key("weapon")))
	if glow.begins_with("glow:"):
		cs["weapon"] = glow
	var wing: = int(main.items_ui.wing_item) if main != null and main.get("items_ui") != null and main.items_ui.get("wing_item") != null else 0
	if wing > 0 and main.items_ui.is_skin(wing):
		cs["wings"] = "wings:%d" % wing
	for t in ["weapon", "hair", "hairfx", "eyes", "aura", "pet"]:
		var r: = picked(t)
		if r.is_empty():
			continue
		var asset: = asset_of(r)
		if String(r[K]) == "plain:glider":
			cs.erase("wings")
		elif asset.begins_with("skin:glider.") and r.size() > PAIRS and not (r[PAIRS] as Array).is_empty():
			cs["wings"] = "wings:%d" % int(r[PAIRS][0][1])
		elif asset.begins_with("skin:"):
			for pair in (r[PAIRS] if r.size() > PAIRS else []):
				var at: = ids.find(int(pair[0]))
				if at >= 0:
					ids[at] = int(pair[1])
		elif asset.begins_with("glow:") or asset.begins_with("hair") or asset.begins_with("eyes:") or asset.begins_with("aura:") or asset.begins_with("pet:") or asset.begins_with("npc:"):
			cs[t] = fx_coloured(asset, int(String(r[K]).get_slice(":", 1)))
	var keep: Array = []
	if slot_key() == "weapon" and family != "":
		for x in rows_in("weapon"):
			if _fits_of(x) == family and x.size() > PAIRS:
				for pair in x[PAIRS]:
					keep.append_array([int(pair[0]), int(pair[1])])
	bare_head(ids, keep)
	var mount: = -1
	if slot_key() == "mount" and asset_of(picked("mount")).begins_with("mount:"):
		mount = int(asset_of(picked("mount")).get_slice(":", 1))
	return {"worn": ids, "look": look, "cs": cs, "mount": mount}




func _tag(_t: Dictionary, name: String) -> void :
	var shown: = name if name != "" else "You"
	var title: = asset_of(picked("title")).trim_prefix("title:")
	_title_tag.text = ("[%s] %s" % [title, shown]) if title != "" else shown
	var badge_n: = _badge_shown()
	var staff: Dictionary = Chat.STAFF_NAME_GAME
	var nc_now: = _n(picked("colour"))
	_title_tag.label_settings.font_color = Color(staff[nc_now]) if staff.has(nc_now) else (Color.WHITE if nc_now == 1 else (Color(staff[badge_n]) if nc_now == 0 and staff.has(badge_n) else _name_colour(nc_now)))
	var tex: = Chat.rank_texture(badge_n) if badge_n == 2 or badge_n == 3 else null
	var bw: = 17.0 if tex != null else 0.0
	var tw: = Win.UiFont.get_font("b12").get_string_size(_title_tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var left: = view_rect.position.x + (72.0 if slot_key() in ["emote", "tele"] else 6.0)
	var room: = view_rect.end.x - 6 - left - bw
	var nf: = RankFx.name_rank(badge_n, _n(picked("colour")))
	var tf: = RankFx.title_rank(title)
	var fx: Texture2D = RankFx.piece(null, null, title, tf, shown if nf > 0 else "", nf, false, "b12") if nf > 0 or tf > 0 else null
	var fw: = 0.0
	if fx != null and nf > 0 and fx.get_width() - RankFx.PAD * 2 + 2 > room:
		fx = RankFx.piece(null, null, title, tf, shown, nf, false, "p12")
	if fx != null:
		fw = float(fx.get_width() - RankFx.PAD * 2)
		_title_tag.text = "" if nf > 0 else " " + shown
		tw = fw + (Win.UiFont.get_font("b12").get_string_size(_title_tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if nf == 0 else 0.0)
		if tw + 2 > room:
			fx = null
			fw = 0.0
			_title_tag.text = ("[%s] %s" % [title, shown]) if title != "" else shown
			tw = Win.UiFont.get_font("b12").get_string_size(_title_tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var lw: = minf(tw + 2, room)
	var x0: = left + maxf(0.0, (room - lw) / 2.0)
	if _tag_fx == null or not is_instance_valid(_tag_fx):
		_tag_fx = TextureRect.new()
		_tag_fx.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tag_fx.stretch_mode = TextureRect.STRETCH_SCALE
		_tag_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tag_fx.material = RankFx.material()
		_tag_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_tag_fx)
	_tag_fx.visible = fx != null
	_tag_fx.texture = fx
	if fx != null:
		_tag_fx.position = Vector2(x0 + bw - RankFx.PAD, view_rect.position.y + 6)
		_tag_fx.size = Vector2(fx.get_width(), fx.get_height() / 2)
	_badge_tag.texture = tex
	_badge_tag.visible = tex != null
	_badge_tag.position = Vector2(x0, view_rect.position.y + 6 + 3.5)
	_title_tag.position = Vector2(x0 + bw + fw, view_rect.position.y + 6)
	_title_tag.size = Vector2(maxf(lw - fw, 1.0), 18)
	_title_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_tag.clip_text = true
	_title_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if not labels.has(_title_tag):
		labels.append(_title_tag)
